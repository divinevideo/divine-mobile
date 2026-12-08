"""Zapstore catches up to GitHub's latest stable release from its existing assets."""
import copy
import importlib
import json
import os
import re
import struct
import subprocess
import tempfile
import unittest
from pathlib import Path

import release_train_fakes  # noqa: F401  (puts mobile/scripts on sys.path)
from release_train.coordinator import plan_tick
from release_train.providers import ProviderError
from release_train.runner import execute_plan, reconcile_operations
from test_android_distribution import approved_snapshot, rejected_play_snapshot

ROOT = Path(__file__).resolve().parents[3]
TAG_SHA = "8" * 40
ARM64 = "d" * 64
LEVELS = {"ios": "off", "android": "production"}
KEY = "zapstore-catch-up:android:1.0.29"


def behind_snapshot():
    """GitHub Latest is 1.0.29; Zapstore stopped at 1.0.23; no new candidate."""
    snap = approved_snapshot()
    snap["distribution"] = {"downloads": [], "receipts": {}}
    snap["direct"] = {
        "github": {"version": "1.0.29", "sha": TAG_SHA, "verified": True, "problem": "",
                   "published_at": snap["now"] - 3600, "arm64_sha256": ARM64},
        "zapstore": {"version": "1.0.23", "created_at": snap["now"] - 60 * 86400,
                     "has": {"1.0.29": False}},
    }
    return snap


def catch_ups(plan, field="actions"):
    return [a for a in plan[field] if a["kind"] == "zapstore-catch-up"]


class Store:
    def __init__(self):
        self.saves = []

    def save(self, state):
        self.saves.append(copy.deepcopy(state))


class Dispatcher:
    def __init__(self):
        self.calls = []

    def execute(self, action, state, snapshot):
        self.calls.append(action)
        return {"build_id": "zapstore-job"}


class CatchUpPlanTest(unittest.TestCase):
    def test_zapstore_behind_github_dispatches_the_latest_stable_tag(self):
        actions = catch_ups(plan_tick(behind_snapshot(), {}, LEVELS))
        self.assertEqual(len(actions), 1)
        self.assertEqual((actions[0]["version"], actions[0]["sha"], actions[0]["arm64_sha256"],
                          actions[0]["attempt"]), ("1.0.29", TAG_SHA, ARM64, 1))

    def test_catch_up_runs_even_while_play_is_rejected(self):
        snap = behind_snapshot()
        snap["android"] = rejected_play_snapshot()["android"]
        plan = plan_tick(snap, {"holds": {"android": "play-production:android:901"}}, LEVELS)
        self.assertEqual(len(catch_ups(plan)), 1)

    def test_nothing_to_do_when_zapstore_has_the_latest_stable(self):
        for zapstore in ("1.0.29", "1.0.30", "truncated"):
            snap = behind_snapshot()
            if zapstore == "truncated":
                # The newest-first answer was cut short, but the exact query found it.
                snap["direct"]["zapstore"]["has"]["1.0.29"] = True
            else:
                snap["direct"]["zapstore"]["version"] = zapstore
            with self.subTest(zapstore=zapstore):
                plan = plan_tick(snap, {}, LEVELS)
                self.assertEqual(catch_ups(plan), [])
                self.assertFalse([e for e in plan["errors"] if "lags" in e])

    def test_unreadable_or_unverified_state_never_dispatches(self):
        for broken in ("relay", "github", "unverified", "level", "dry-run"):
            snap = behind_snapshot()
            levels = dict(LEVELS)
            if broken == "relay":
                snap["direct"]["zapstore"] = {"error": "Zapstore relay could not be read"}
            elif broken == "github":
                snap["direct"]["github"] = {"error": "GitHub latest stable release could not be read"}
            elif broken == "unverified":
                snap["direct"]["github"].update(verified=False, problem="its tag is not on main")
            elif broken == "level":
                levels["android"] = "build"
            else:
                levels["android"] = "dry-run"
            with self.subTest(broken=broken):
                plan = plan_tick(snap, {}, levels)
                self.assertEqual(catch_ups(plan), [])
                if broken == "dry-run":
                    self.assertEqual(len(catch_ups(plan, "proposed")), 1)
                elif broken != "level":
                    self.assertTrue(any("Zapstore" in e or "GitHub" in e for e in plan["errors"]))

    def test_new_candidate_distribution_takes_precedence_over_catch_up(self):
        snap = behind_snapshot()
        snap["distribution"] = approved_snapshot()["distribution"]
        snap["distribution"]["downloads"][0]["version"] = "1.0.30"
        plan = plan_tick(snap, {}, LEVELS)
        self.assertEqual([a["kind"] for a in plan["actions"]], ["android-distribution"])

    def test_a_distribution_hold_or_active_signing_job_blocks_catch_up(self):
        plan = plan_tick(behind_snapshot(), {"holds": {"android-distribution": "x"}}, LEVELS)
        self.assertEqual(catch_ups(plan), [])
        for platform in ("android-distribution", "zapstore-catch-up"):
            snap = behind_snapshot()
            snap["cm"] = [{"id": "job", "platform": platform, "status": "building"}]
            with self.subTest(platform=platform):
                self.assertEqual(catch_ups(plan_tick(snap, {}, LEVELS)), [])


class CatchUpCannotBlockGitHubTest(unittest.TestCase):
    """A Zapstore or relay problem must never hold GitHub candidate publishing."""

    def candidate_snapshot(self):
        snap = behind_snapshot()
        snap["distribution"] = approved_snapshot()["distribution"]
        snap["distribution"]["downloads"][0]["version"] = "1.0.30"
        return snap

    def held_catch_up(self, status="deferred"):
        return {"holds": {"zapstore-catch-up": KEY}, "operations": {KEY: {
            "status": status, "started_at": 1, "action": {
                "kind": "zapstore-catch-up", "platform": "android", "version": "1.0.29",
                "sha": TAG_SHA, "arm64_sha256": ARM64, "attempt": 3}}}}

    def test_catch_up_hold_does_not_block_candidate_publishing(self):
        for status in ("deferred", "ambiguous", "started"):
            state = self.held_catch_up(status)
            with self.subTest(status=status):
                plan = plan_tick(self.candidate_snapshot(), state, LEVELS)
                self.assertEqual([a["kind"] for a in plan["actions"]], ["android-distribution"])
                self.assertTrue(any("zapstore-catch-up" in e for e in plan["errors"]))

    def test_exhausted_relay_misreads_hold_only_catch_up(self):
        state = {}
        snap = behind_snapshot()
        execute_plan(plan_tick(snap, state, LEVELS), state, snap, Store(), Dispatcher())
        for attempt in (1, 2, 3):
            snap = behind_snapshot()
            snap["cm"] = [{"id": "zapstore-job", "platform": "zapstore-catch-up", "version": "1.0.29",
                           "sha": TAG_SHA, "attempt": attempt, "status": "finished"}]
            reconcile_operations(state, snap)
            execute_plan(plan_tick(snap, state, LEVELS), state, snap, Store(), Dispatcher())
        self.assertEqual(state["holds"], {"zapstore-catch-up": KEY})
        plan = plan_tick(self.candidate_snapshot(), state, LEVELS)
        self.assertEqual([a["kind"] for a in plan["actions"]], ["android-distribution"])

    def test_finished_unconfirmed_catch_up_job_does_not_block_candidates(self):
        state = {}
        snap = behind_snapshot()
        execute_plan(plan_tick(snap, state, LEVELS), state, snap, Store(), Dispatcher())
        snap = self.candidate_snapshot()
        snap["cm"] = [{"id": "zapstore-job", "platform": "zapstore-catch-up", "version": "1.0.29",
                       "sha": TAG_SHA, "attempt": 1, "status": "finished"}]
        snap["direct"]["zapstore"] = {"error": "Zapstore relay could not be read"}
        reconcile_operations(state, snap)
        plan = plan_tick(snap, state, LEVELS)
        self.assertEqual([a["kind"] for a in plan["actions"]], ["android-distribution"])
        self.assertTrue(any("Zapstore relay could not be read" in e for e in plan["errors"]))

    def test_running_catch_up_job_still_blocks_a_second_signing_job(self):
        state = {}
        snap = behind_snapshot()
        execute_plan(plan_tick(snap, state, LEVELS), state, snap, Store(), Dispatcher())
        snap = self.candidate_snapshot()
        plan = plan_tick(snap, state, LEVELS)
        self.assertEqual(plan["actions"], [])

    def test_unreadable_relay_is_an_error_and_candidates_still_publish(self):
        snap = self.candidate_snapshot()
        snap["direct"]["zapstore"] = {"error": "Zapstore relay returned no Divine release"}
        plan = plan_tick(snap, {}, LEVELS)
        self.assertEqual([a["kind"] for a in plan["actions"]], ["android-distribution"])
        self.assertIn("Zapstore: Zapstore relay returned no Divine release", plan["errors"])


class CatchUpJournalTest(unittest.TestCase):
    def dispatched(self):
        state, store, provider = {}, Store(), Dispatcher()
        snap = behind_snapshot()
        execute_plan(plan_tick(snap, state, LEVELS), state, snap, store, provider)
        self.assertEqual(len(provider.calls), 1)
        self.assertEqual(store.saves[0]["operations"][KEY]["status"], "started")
        return state

    def job(self, status, attempt=1):
        return {"id": "zapstore-job", "platform": "zapstore-catch-up", "version": "1.0.29",
                "sha": TAG_SHA, "attempt": attempt, "status": status}

    def test_dispatch_is_journaled_and_not_repeated_across_ticks(self):
        state = self.dispatched()
        self.assertEqual(state["operations"][KEY]["status"], "deferred")
        for cm in ([], [self.job("building")], [self.job("queued")]):
            snap = behind_snapshot()
            snap["cm"] = cm
            reconcile_operations(state, snap)
            with self.subTest(cm=cm):
                self.assertEqual(catch_ups(plan_tick(snap, state, LEVELS)), [])

    def test_lost_dispatch_without_a_job_is_held_not_retried(self):
        state = {"operations": {KEY: {"status": "ambiguous", "started_at": 1, "action": {
            "kind": "zapstore-catch-up", "platform": "android", "version": "1.0.29",
            "sha": TAG_SHA, "arm64_sha256": ARM64, "attempt": 1}}}}
        reconcile_operations(state, behind_snapshot())
        self.assertEqual(state["holds"], {"zapstore-catch-up": KEY})
        self.assertEqual(catch_ups(plan_tick(behind_snapshot(), state, LEVELS)), [])

    def test_missing_accepted_job_holds_only_catch_up_until_it_reappears(self):
        state = self.dispatched()
        snap = CatchUpCannotBlockGitHubTest().candidate_snapshot()
        reconcile_operations(state, snap)
        self.assertEqual(state["holds"], {"zapstore-catch-up": KEY})
        self.assertEqual([a["kind"] for a in plan_tick(snap, state, LEVELS)["actions"]],
                         ["android-distribution"])

        snap["cm"] = [self.job("building")]
        reconcile_operations(state, snap)
        self.assertNotIn("zapstore-catch-up", state.get("holds", {}))
        self.assertEqual(plan_tick(snap, state, LEVELS)["actions"], [])

    def test_relay_confirmation_completes_the_catch_up(self):
        state = self.dispatched()
        snap = behind_snapshot()
        snap["cm"] = [self.job("finished")]
        snap["direct"]["zapstore"]["has"]["1.0.29"] = True
        reconcile_operations(state, snap)
        self.assertEqual(state["operations"][KEY]["status"], "done")
        self.assertEqual(catch_ups(plan_tick(snap, state, LEVELS)), [])

    def test_published_release_retries_after_the_mirror_upload_fails(self):
        state = self.dispatched()
        snap = behind_snapshot()
        snap["direct"]["zapstore"]["version"] = "1.0.29"
        snap["cm"] = [self.job("failed")]
        reconcile_operations(state, snap)
        plan = plan_tick(snap, state, LEVELS)
        self.assertEqual([a["attempt"] for a in catch_ups(plan)], [2])
        execute_plan(plan, state, snap, Store(), Dispatcher())

        snap["cm"] = [self.job("finished", 2)]
        reconcile_operations(state, snap)
        self.assertEqual(state["operations"][KEY]["status"], "done")
        self.assertEqual(catch_ups(plan_tick(snap, state, LEVELS)), [])

    def test_newer_zapstore_release_supersedes_a_failed_upload(self):
        state = self.dispatched()
        snap = behind_snapshot()
        snap["direct"]["zapstore"]["version"] = "1.0.30"
        snap["cm"] = [self.job("failed")]
        reconcile_operations(state, snap)
        self.assertEqual(state["operations"][KEY]["status"], "done")
        self.assertEqual(catch_ups(plan_tick(snap, state, LEVELS)), [])

    def test_failed_upload_held_when_the_superseding_release_leaves_the_relay(self):
        from release_train.android_distribution import lag_alerts
        state = self.dispatched()
        snap = behind_snapshot()
        snap["direct"]["zapstore"]["version"] = "1.0.30"
        snap["cm"] = [self.job("failed")]
        reconcile_operations(state, snap)
        self.assertEqual(state["operations"][KEY]["status"], "done")

        # Only the failed upload's own event remains: it proves no download.
        only_failed = behind_snapshot()
        only_failed["direct"]["zapstore"].update(version="1.0.29", has={"1.0.29": True})
        only_failed["cm"] = [self.job("failed")]
        reconcile_operations(state, only_failed)
        self.assertEqual(state.get("holds"), {"zapstore-catch-up": KEY})
        plan = plan_tick(only_failed, state, LEVELS)
        self.assertEqual(catch_ups(plan), [])
        self.assertTrue(any("acknowledge " + KEY in e for e in plan["errors"]), plan["errors"])
        only_failed["direct"]["github"]["published_at"] = only_failed["now"] - 48 * 3600
        self.assertTrue(any("Zapstore availability for 1.0.29" in a
                            for a in lag_alerts(only_failed, state)))

    def test_completed_catch_up_stays_done_and_holds_when_relay_later_omits_version(self):
        state = self.dispatched()
        done_snap = behind_snapshot()
        done_snap["cm"] = [self.job("finished")]
        done_snap["direct"]["zapstore"]["has"]["1.0.29"] = True
        reconcile_operations(state, done_snap)
        self.assertEqual(state["operations"][KEY]["status"], "done")

        omitted = behind_snapshot()
        omitted["cm"] = [self.job("finished")]
        reconcile_operations(state, omitted)
        self.assertEqual(state["operations"][KEY]["status"], "done")
        self.assertNotIn("retryable", state["operations"][KEY])
        self.assertEqual(state.get("holds"), {"zapstore-catch-up": KEY})
        plan = plan_tick(omitted, state, LEVELS)
        self.assertEqual(catch_ups(plan), [])

        errored = behind_snapshot()
        errored["cm"] = [self.job("finished")]
        errored["direct"]["zapstore"] = {"error": "Zapstore relay could not be read"}
        reconcile_operations(state, errored)
        self.assertEqual(state["operations"][KEY]["status"], "done")
        self.assertEqual(state.get("holds"), {"zapstore-catch-up": KEY})

    def test_confirmed_catch_up_that_left_the_relay_is_an_acknowledgeable_hold(self):
        from release_train.runner import acknowledge
        state = self.dispatched()
        done = behind_snapshot()
        done["cm"] = [self.job("finished")]
        done["direct"]["zapstore"]["has"]["1.0.29"] = True
        reconcile_operations(state, done)
        missing = behind_snapshot()
        reconcile_operations(state, missing)
        self.assertEqual(state["operations"][KEY]["status"], "done")
        self.assertEqual(state.get("holds"), {"zapstore-catch-up": KEY})
        plan = plan_tick(missing, state, LEVELS)
        self.assertEqual(catch_ups(plan), [])
        self.assertTrue(any("acknowledge " + KEY in e for e in plan["errors"]), plan["errors"])
        acknowledge(state, KEY, missing)
        reconcile_operations(state, missing)
        self.assertNotIn("zapstore-catch-up", state.get("holds", {}))
        self.assertEqual([a["attempt"] for a in catch_ups(plan_tick(missing, state, LEVELS))], [2])

    def test_completed_catch_up_for_an_older_release_never_holds(self):
        state = self.dispatched()
        done = behind_snapshot()
        done["cm"] = [self.job("finished")]
        done["direct"]["zapstore"]["has"]["1.0.29"] = True
        reconcile_operations(state, done)
        later = behind_snapshot()
        later["direct"]["github"].update(version="1.0.40", sha="7" * 40)
        later["direct"]["zapstore"] = {"version": "1.0.40", "created_at": later["now"],
                                       "has": {"1.0.40": True}}
        reconcile_operations(state, later)
        self.assertEqual(state["operations"][KEY]["status"], "done")
        self.assertNotIn("zapstore-catch-up", state.get("holds", {}))

    def test_relay_showing_the_release_again_clears_its_hold(self):
        state = self.dispatched()
        done = behind_snapshot()
        done["cm"] = [self.job("finished")]
        done["direct"]["zapstore"]["has"]["1.0.29"] = True
        reconcile_operations(state, done)
        reconcile_operations(state, behind_snapshot())
        self.assertEqual(state.get("holds"), {"zapstore-catch-up": KEY})
        reconcile_operations(state, done)
        self.assertNotIn("zapstore-catch-up", state.get("holds", {}))

    def test_finished_job_waits_for_a_readable_relay(self):
        state = self.dispatched()
        snap = behind_snapshot()
        snap["cm"] = [self.job("finished")]
        snap["direct"]["zapstore"] = {"error": "Zapstore relay could not be read"}
        reconcile_operations(state, snap)
        self.assertEqual(state["operations"][KEY]["status"], "deferred")
        self.assertNotIn("retryable", state["operations"][KEY])

        # The terminal outcome still applies if the job left inventory.
        for visible in (False, True):
            with self.subTest(visible=visible):
                tracked = copy.deepcopy(state)
                recovered = behind_snapshot()
                recovered["direct"]["zapstore"]["has"]["1.0.29"] = visible
                reconcile_operations(tracked, recovered)
                plan = plan_tick(recovered, tracked, LEVELS)
                if visible:
                    self.assertEqual(tracked["operations"][KEY]["status"], "done")
                    self.assertFalse(catch_ups(plan))
                else:
                    self.assertEqual([a["attempt"] for a in catch_ups(plan)], [2])

    def test_failures_retry_the_same_tag_at_most_three_times(self):
        state = self.dispatched()
        for attempt in (1, 2, 3):
            snap = behind_snapshot()
            snap["cm"] = [self.job("failed", attempt)]
            reconcile_operations(state, snap)
            plan = plan_tick(snap, state, LEVELS)
            if attempt < 3:
                self.assertEqual([a["attempt"] for a in catch_ups(plan)], [attempt + 1])
                execute_plan(plan, state, snap, Store(), Dispatcher())
            else:
                self.assertEqual(catch_ups(plan), [])
                self.assertEqual(state["holds"], {"zapstore-catch-up": KEY})

    def test_acknowledged_hold_retries_the_same_tag(self):
        from release_train.runner import acknowledge
        state = {"holds": {"zapstore-catch-up": KEY}, "operations": {KEY: {
            "status": "ambiguous", "started_at": 1, "action": {
                "kind": "zapstore-catch-up", "platform": "android", "version": "1.0.29",
                "sha": TAG_SHA, "arm64_sha256": ARM64, "attempt": 1}}}}
        acknowledge(state, KEY, behind_snapshot())
        self.assertNotIn("zapstore-catch-up", state.get("holds", {}))
        self.assertEqual([a["attempt"] for a in catch_ups(plan_tick(behind_snapshot(), state, LEVELS))], [2])

    def test_finished_upload_that_reappears_after_acknowledgement_needs_no_retry(self):
        from release_train.runner import acknowledge

        state = self.dispatched()
        visible = behind_snapshot()
        visible["cm"] = [self.job("finished")]
        visible["direct"]["zapstore"].update(version="1.0.29", has={"1.0.29": True})
        reconcile_operations(state, visible)
        missing = behind_snapshot()
        reconcile_operations(state, missing)
        acknowledge(state, KEY, missing)

        visible["cm"] = []
        reconcile_operations(state, visible)
        self.assertEqual(catch_ups(plan_tick(visible, state, LEVELS)), [])

    def test_manually_verified_upload_clears_lag_after_the_attempt_cap(self):
        from release_train.runner import acknowledge

        state = self.dispatched()
        state["operations"][KEY]["action"]["attempt"] = 3
        snap = behind_snapshot()
        snap["direct"]["github"]["published_at"] = snap["now"] - 48 * 3600
        snap["direct"]["zapstore"].update(version="1.0.29", has={"1.0.29": True})
        snap["cm"] = [self.job("failed", 3)]
        reconcile_operations(state, snap)
        acknowledge(state, KEY, snap)
        self.assertTrue(any("Zapstore availability" in error
                            for error in plan_tick(snap, state, LEVELS)["errors"]))

        # A plain acknowledgement changed no upload evidence. Only an
        # explicit confirmation for the matching release clears the alert.
        confirmation = KEY + ":upload-verified"
        stale = copy.deepcopy(snap)
        stale["direct"]["github"]["arm64_sha256"] = "a" * 64
        with self.assertRaises(ProviderError):
            acknowledge(state, confirmation, stale)
        missing = copy.deepcopy(snap)
        missing["direct"]["zapstore"].update(version="1.0.23", has={"1.0.29": False})
        with self.assertRaises(ProviderError):
            acknowledge(state, confirmation, missing)
        acknowledge(state, confirmation, snap)
        reconcile_operations(state, snap)
        plan = plan_tick(snap, state, LEVELS)
        self.assertEqual(catch_ups(plan), [])
        self.assertFalse(any("Zapstore" in error for error in plan["errors"]), plan["errors"])
        self.assertEqual(state["operations"][KEY]["job_status"], "failed")

        reconcile_operations(state, missing)
        self.assertEqual(state["holds"]["zapstore-catch-up"], KEY)

    def test_acknowledged_third_failure_is_not_reheld_on_next_reconcile(self):
        from release_train.runner import acknowledge
        state = self.dispatched()
        state["operations"][KEY]["action"]["attempt"] = 3
        snap = behind_snapshot()
        snap["direct"]["zapstore"]["version"] = "1.0.29"
        snap["cm"] = [self.job("failed", 3)]
        reconcile_operations(state, snap)
        self.assertEqual(state["holds"], {"zapstore-catch-up": KEY})
        snap["cm"] = []
        reconcile_operations(state, snap)
        self.assertEqual(state["holds"], {"zapstore-catch-up": KEY})
        acknowledge(state, KEY, snap)
        reconcile_operations(state, snap)
        self.assertNotIn("zapstore-catch-up", state.get("holds", {}))
        self.assertEqual(state["operations"][KEY]["status"], "acknowledged")
        plan = plan_tick(snap, state, LEVELS)
        self.assertEqual(catch_ups(plan), [])
        self.assertEqual(catch_ups(plan, "proposed"), [])
        snap["direct"]["github"]["published_at"] = snap["now"] - 25 * 3600
        # Giving up on signing it never hides that Zapstore is behind.
        self.assertTrue(any("lags" in e for e in plan_tick(snap, state, LEVELS)["errors"]))
        state["operations"][KEY]["status"] = "acknowledged"
        execute_plan({"actions": [{"kind": "zapstore-catch-up", "platform": "android",
                                   "version": "1.0.29", "sha": TAG_SHA, "arm64_sha256": ARM64,
                                   "attempt": 4}]}, state, snap, Store(), Dispatcher())
        self.assertEqual(state["operations"][KEY]["action"]["attempt"], 3)

    def test_finished_job_that_did_not_reach_the_relay_counts_as_failed(self):
        state = self.dispatched()
        snap = behind_snapshot()
        snap["cm"] = [self.job("finished")]
        reconcile_operations(state, snap)
        self.assertTrue(state["operations"][KEY]["retryable"])

    def test_failed_job_remains_retryable_after_leaving_inventory(self):
        state = self.dispatched()
        snap = behind_snapshot()
        snap["cm"] = [self.job("failed")]
        reconcile_operations(state, snap)
        snap["cm"] = []
        reconcile_operations(state, snap)
        self.assertEqual([a["attempt"] for a in catch_ups(plan_tick(snap, state, LEVELS))], [2])


class CatchUpRuntimeTest(unittest.TestCase):
    def runtime(self):
        from release_train.runner import Runtime
        runtime = Runtime.__new__(Runtime)
        runtime.env = {"PROVENANCE_TOKEN": "private-synthetic-token",
                       "PUBLIC_PEOPLE_LIST_POLICY": "[]"}
        runtime.calls = []

        def cm(method, path, body=None):
            runtime.calls.append((method, path, body))
            return {"data": {"id": "zapstore-job"}}

        runtime.cm = cm
        runtime.github_latest = lambda: copy.deepcopy(behind_snapshot()["direct"]["github"])
        return runtime

    def action(self):
        return catch_ups(plan_tick(behind_snapshot(), {}, LEVELS))[0]

    def test_inventory_omission_checks_the_dispatched_id_before_allowing_another_job(self):
        from unittest.mock import Mock
        from release_train.providers import NotFound
        from release_train.runner import CM_APP_ID

        runtime = self.runtime()
        candidate = CatchUpCannotBlockGitHubTest().candidate_snapshot
        active = {"id": "zapstore-job", "status": "building", "app_id": CM_APP_ID,
                  "workflow": {"id": "zapstore-publish"}}

        for mode, failure in (("active", None), ("unreadable", ProviderError("unavailable")),
                              ("absent", NotFound("missing"))):
            with self.subTest(mode=mode):
                state = {"operations": {KEY: {"action": self.action(), "status": "deferred",
                                             "result": {"build_id": "zapstore-job"}}}}
                snap = candidate()
                if mode == "unreadable":
                    snap["direct"]["zapstore"]["version"] = "1.0.30"
                runtime.cm = Mock(return_value={"data": active}, side_effect=failure)
                runtime.collect_missing_catch_up_jobs(snap, state)
                runtime.cm.assert_called_once_with("GET", "/builds/zapstore-job")
                reconcile_operations(state, snap)
                plan = plan_tick(snap, state, LEVELS)
                self.assertEqual([action["kind"] for action in plan["actions"]],
                                 ["android-distribution"] if mode == "absent" else [])
                self.assertEqual(state.get("holds", {}),
                                 {"zapstore-catch-up": KEY} if mode == "absent" else {})
                if mode == "unreadable":
                    self.assertTrue(any("job status could not be verified" in error
                                        for error in plan["errors"]))

    def test_unlabelled_inventory_row_recovers_by_exact_build_id(self):
        from unittest.mock import Mock
        from release_train.runner import CM_APP_ID

        runtime = self.runtime()
        runtime.cm = Mock(return_value={"data": {"id": "zapstore-job", "app_id": CM_APP_ID,
                          "workflow": {"id": "zapstore-publish"}, "status": "finished"}})
        state = {"operations": {KEY: {"action": self.action(), "status": "deferred",
                                     "result": {"build_id": "zapstore-job"}}}}
        snap = behind_snapshot()
        snap["cm"] = [{"id": "zapstore-job", "platform": "android-distribution",
                       "number": None, "status": "building"}]
        snap["direct"]["zapstore"]["has"]["1.0.29"] = True
        runtime.collect_missing_catch_up_jobs(snap, state)
        reconcile_operations(state, snap)
        self.assertEqual(state["operations"][KEY]["status"], "done")
        self.assertEqual(len(snap["cm"]), 1)

    def test_exact_build_lookup_rejects_an_unrelated_response(self):
        from unittest.mock import Mock
        from release_train.runner import CM_APP_ID

        runtime = self.runtime()
        expected = {"id": "zapstore-job", "app_id": CM_APP_ID,
                    "workflow": {"id": "zapstore-publish"}, "status": "finished"}
        for mismatch in ({"id": "another-job"}, {"app_id": "another-app"},
                         {"workflow": {"id": "android-build"}}, {"status": "unknown"}):
            with self.subTest(mismatch=mismatch):
                state = {"operations": {KEY: {"action": self.action(), "status": "deferred",
                                             "result": {"build_id": "zapstore-job"}}}}
                snap = CatchUpCannotBlockGitHubTest().candidate_snapshot()
                snap["direct"]["zapstore"]["has"]["1.0.29"] = True
                runtime.cm = Mock(return_value={"data": expected | mismatch})
                runtime.collect_missing_catch_up_jobs(snap, state)
                reconcile_operations(state, snap)
                plan = plan_tick(snap, state, LEVELS)
                self.assertEqual(plan["actions"], [])
                self.assertTrue(any("zapstore-job" in error for error in plan["errors"]))
                self.assertNotIn("job_status", state["operations"][KEY])

    def test_dispatch_names_the_exact_tag_source_and_digest(self):
        from unittest.mock import patch
        runtime, action = self.runtime(), self.action()
        order = []

        def record_credentials(cm, token, policy):
            self.assertIs(cm, runtime.cm)
            self.assertEqual(token, "private-synthetic-token")
            self.assertEqual(policy, "[]")
            order.append("credentials")

        original_cm = runtime.cm

        def traced_cm(method, path, body=None):
            order.append(method)
            return original_cm(method, path, body)

        runtime.cm = traced_cm
        with patch("release_train.setup.configure_build_credentials", side_effect=record_credentials) as configure:
            runtime.prepare_action(action, behind_snapshot())
            self.assertEqual(runtime.execute(action, {}, behind_snapshot()), {"build_id": "zapstore-job"})
        self.assertEqual(configure.call_count, 1)
        self.assertEqual(order, ["credentials", "POST"])
        (method, _, payload), = runtime.calls
        self.assertEqual(method, "POST")
        self.assertEqual(payload["workflow_id"], "zapstore-publish")
        self.assertEqual(payload["branch"], "main")
        self.assertEqual(payload["inputs"], {"PUBLISH_TO_GITHUB": "YES", "RELEASE_CHANNEL": "PRODUCTION"})
        self.assertEqual(payload["environment"]["variables"], {
            "ZAPSTORE_CATCH_UP_VERSION": "1.0.29", "ZAPSTORE_CATCH_UP_SHA": TAG_SHA,
            "ZAPSTORE_CATCH_UP_ARM64_SHA256": ARM64})
        self.assertNotIn("private-synthetic-token", json.dumps(payload))
        self.assertEqual(payload["labels"], ["release-zapstore:android:1.0.29:" + TAG_SHA + ":1"])

    def test_preparation_fails_before_dispatch_when_credentials_cannot_be_configured(self):
        from unittest.mock import patch
        from release_train.providers import BeforeStoreMutationError
        runtime, action = self.runtime(), self.action()
        runtime.env = {}
        with self.assertRaises(BeforeStoreMutationError):
            runtime.prepare_action(action, behind_snapshot())
        self.assertEqual(runtime.calls, [])
        runtime = self.runtime()
        with patch("release_train.setup.configure_build_credentials",
                   side_effect=ProviderError("Codemagic credential update failed")):
            with self.assertRaises(BeforeStoreMutationError):
                runtime.prepare_action(action, behind_snapshot())
        self.assertEqual(runtime.calls, [])

    def test_preparation_rereads_github_latest_and_refuses_a_move(self):
        from unittest.mock import patch
        from release_train.providers import BeforeStoreMutationError
        moved = copy.deepcopy(behind_snapshot()["direct"]["github"]) | {"version": "1.0.30",
                                                                          "sha": "7" * 40}

        def unreadable():
            raise ProviderError("GitHub API unavailable")

        for live in (lambda: moved, lambda: moved | {"version": "1.0.29", "sha": TAG_SHA,
                                                     "verified": False}, unreadable):
            runtime, action = self.runtime(), self.action()
            runtime.github_latest = live
            with self.subTest(live=live), \
                    patch("release_train.setup.configure_build_credentials") as configure:
                # The snapshot the action was planned from still matches it.
                with self.assertRaises(BeforeStoreMutationError):
                    runtime.prepare_action(action, behind_snapshot())
                configure.assert_not_called()
                self.assertEqual(runtime.calls, [])

    def test_relay_is_asked_about_github_latest_and_candidates_exactly(self):
        from unittest.mock import patch
        from release_train import zapstore
        runtime = self.runtime()
        runtime.github_latest = lambda: {"version": "1.0.29", "sha": TAG_SHA, "verified": True}
        snap = {"distribution": {"downloads": [{"version": "1.0.38"}, {"version": "1.0.37"}]}}
        asked = []

        def observe(versions):
            asked.append(sorted(versions))
            return {"version": "1.0.23", "created_at": 1, "has": {v: False for v in versions}}

        with patch.object(zapstore, "observe", observe):
            runtime.collect_direct(snap)
        self.assertEqual(asked, [["1.0.29", "1.0.37", "1.0.38"]])
        self.assertEqual(snap["direct"]["zapstore"]["has"]["1.0.29"], False)

        def unreadable(versions):
            raise ProviderError("Zapstore relay returned no signed Divine release")

        with patch.object(zapstore, "observe", unreadable):
            runtime.collect_direct(snap)
        self.assertEqual(snap["direct"]["zapstore"],
                         {"error": "Zapstore relay returned no signed Divine release"})

    def test_catch_up_jobs_are_listed_by_their_label(self):
        from release_train.runner import Runtime, CM_APP_ID
        import urllib.parse
        for labels, expected in (
            (["release-zapstore:android:1.0.29:" + TAG_SHA + ":2"],
             {"platform": "zapstore-catch-up", "version": "1.0.29", "sha": TAG_SHA, "attempt": 2}),
            (["release-zapstore:android:1.0.29:short:2"], ProviderError),
            (["release-zapstore:android:1.0.29:" + TAG_SHA + ":1",
              "release-distribution:android:123:" + TAG_SHA + ":1"], ProviderError),
        ):
            runtime = Runtime.__new__(Runtime)

            def cm(method, path, labels=labels):
                workflow = urllib.parse.parse_qs(urllib.parse.urlsplit(path).query)["workflow_id"][0]
                if workflow != "zapstore-publish":
                    return {"data": []}
                return {"data": [{"id": "zapstore-job", "app_id": CM_APP_ID,
                                  "workflow": {"id": "zapstore-publish"}, "status": "building",
                                  "commit": {"hash": "b" * 40}, "labels": labels}]}

            runtime.cm = cm
            with self.subTest(labels=labels):
                if expected is ProviderError:
                    with self.assertRaises(ProviderError):
                        runtime.list_builds()
                else:
                    entry, = runtime.list_builds()
                    self.assertEqual({k: entry.get(k) for k in expected}, expected)


def frame(text, opcode=0x1, fin=True):
    data = text.encode() if isinstance(text, str) else text
    head = bytes([(0x80 if fin else 0) | opcode])
    if len(data) < 126:
        head += bytes([len(data)])
    elif len(data) < 65536:
        head += bytes([126]) + struct.pack(">H", len(data))
    else:
        head += bytes([127]) + struct.pack(">Q", len(data))
    return head + data


class FakeSocket:
    def __init__(self, frames):
        self.incoming = b"HTTP/1.1 101 Switching Protocols\r\n\r\n" + b"".join(frames)
        self.sent = b""

    def sendall(self, data):
        self.sent += data

    def recv(self, size):
        chunk, self.incoming = self.incoming[:7], self.incoming[7:]
        return chunk

    def close(self):
        pass

    def requests(self):
        """Decode the masked client frames after the handshake."""
        data, found = self.sent.split(b"\r\n\r\n", 1)[1], []
        while data:
            length, offset = data[1] & 0x7F, 2
            if length == 126:
                length, offset = struct.unpack(">H", data[2:4])[0], 4
            mask, body = data[offset:offset + 4], data[offset + 4:offset + 4 + length]
            found.append(json.loads(bytes(b ^ mask[i % 4] for i, b in enumerate(body))))
            data = data[offset + 4 + length:]
        return found


TEST_SECRET = 0xB7E151628AED2A6ABF7158809CF4F3C762E7160F38B4DA56A784D9045190CFEF


def sign(event, secret=TEST_SECRET):
    """BIP-340 signing, for fixtures only; the client only verifies."""
    import hashlib
    from release_train import zapstore as z
    point = z._mul(z.G, secret)
    d = secret if point[1] % 2 == 0 else z.N - secret
    pubkey = point[0].to_bytes(32, "big")
    event = dict(event, pubkey=pubkey.hex())
    event["id"] = z.event_id(event)
    message = bytes.fromhex(event["id"])
    aux = hashlib.sha256(b"aux" + message).digest()
    t = (d ^ int.from_bytes(z._tagged("BIP0340/aux", aux), "big")).to_bytes(32, "big")
    k0 = int.from_bytes(z._tagged("BIP0340/nonce", t + pubkey + message), "big") % z.N
    r_point = z._mul(z.G, k0)
    k = k0 if r_point[1] % 2 == 0 else z.N - k0
    r = r_point[0].to_bytes(32, "big")
    e = int.from_bytes(z._tagged("BIP0340/challenge", r + pubkey + message), "big") % z.N
    event["sig"] = (r + ((k + e * d) % z.N).to_bytes(32, "big")).hex()
    return event


def test_publisher():
    from release_train import zapstore as z
    return z._mul(z.G, TEST_SECRET)[0].to_bytes(32, "big").hex()


def release_event(version, app="co.openvine.app", created_at=1):
    return sign({"kind": 30063, "created_at": created_at, "content": "notes",
                 "tags": [["d", f"{app}@{version}"], ["i", app], ["version", version]]})


class ZapstoreRelayTest(unittest.TestCase):
    def read(self, latest, exact=(), versions=("1.0.29",)):
        from release_train import zapstore
        frames = [frame(json.dumps(["EVENT", "divine-latest", e])) for e in latest]
        frames.append(frame(json.dumps(["EOSE", "divine-latest"])))
        if versions:
            frames += [frame(json.dumps(["EVENT", "divine-exact", e])) for e in exact]
            frames.append(frame(json.dumps(["EOSE", "divine-exact"])))
        socket = FakeSocket(frames)
        result = zapstore.observe(versions, connect=lambda: socket, publisher=test_publisher())
        return result, socket

    def test_bip340_reference_vector_and_live_divine_event_verify(self):
        from release_train import zapstore
        # All 15 official BIP-340 32-byte test vectors (indices 0-14: 5 valid, 10 invalid)
        # from bitcoin/bips bip-0340/test-vectors.csv.
        vectors = [
            (0, True, "valid vector 0",
             "F9308A019258C31049344F85F89D5229B531C845836F99B08601F113BCE036F9",
             "0000000000000000000000000000000000000000000000000000000000000000",
             "E907831F80848D1069A5371B402410364BDF1C5F8307B0084C55F1CE2DCA8215"
             "25F66A4A85EA8B71E482A74F382D2CE5EBEEE8FDB2172F477DF4900D310536C0"),
            (1, True, "valid vector 1",
             "DFF1D77F2A671C5F36183726DB2341BE58FEAE1DA2DECED843240F7B502BA659",
             "243F6A8885A308D313198A2E03707344A4093822299F31D0082EFA98EC4E6C89",
             "6896BD60EEAE296DB48A229FF71DFE071BDE413E6D43F917DC8DCF8C78DE3341"
             "8906D11AC976ABCCB20B091292BFF4EA897EFCB639EA871CFA95F6DE339E4B0A"),
            (2, True, "valid vector 2",
             "DD308AFEC5777E13121FA72B9CC1B7CC0139715309B086C960E18FD969774EB8",
             "7E2D58D8B3BCDF1ABADEC7829054F90DDA9805AAB56C77333024B9D0A508B75C",
             "5831AAEED7B44BB74E5EAB94BA9D4294C49BCF2A60728D8B4C200F50DD313C1B"
             "AB745879A5AD954A72C45A91C3A51D3C7ADEA98D82F8481E0E1E03674A6F3FB7"),
            (3, True, "valid vector 3 (msg not reduced mod p or n)",
             "25D1DFF95105F5253C4022F628A996AD3A0D95FBF21D468A1B33F8C160D8F517",
             "FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF",
             "7EB0509757E246F19449885651611CB965ECC1A187DD51B64FDA1EDC9637D5EC"
             "97582B9CB13DB3933705B32BA982AF5AF25FD78881EBB32771FC5922EFC66EA3"),
            (4, True, "valid vector 4 (verification-only)",
             "D69C3509BB99E412E68B0FE8544E72837DFA30746D8BE2AA65975F29D22DC7B9",
             "4DF3C3F68FCC83B27E9D42C90431A72499F17875C81A599B566C9889B9696703",
             "00000000000000000000003B78CE563F89A0ED9414F5AA28AD0D96D6795F9C63"
             "76AFB1548AF603B3EB45C9F8207DEE1060CB71C04E80F593060B07D28308D7F4"),
            (5, False, "public key not on the curve",
             "EEFDEA4CDB677750A420FEE807EACF21EB9898AE79B9768766E4FAA04A2D4A34",
             "243F6A8885A308D313198A2E03707344A4093822299F31D0082EFA98EC4E6C89",
             "6CFF5C3BA86C69EA4B7376F31A9BCB4F74C1976089B2D9963DA2E5543E177769"
             "69E89B4C5564D00349106B8497785DD7D1D713A8AE82B32FA79D5F7FC407D39B"),
            (6, False, "has_even_y(R) is false",
             "DFF1D77F2A671C5F36183726DB2341BE58FEAE1DA2DECED843240F7B502BA659",
             "243F6A8885A308D313198A2E03707344A4093822299F31D0082EFA98EC4E6C89",
             "FFF97BD5755EEEA420453A14355235D382F6472F8568A18B2F057A1460297556"
             "3CC27944640AC607CD107AE10923D9EF7A73C643E166BE5EBEAFA34B1AC553E2"),
            (7, False, "negated message",
             "DFF1D77F2A671C5F36183726DB2341BE58FEAE1DA2DECED843240F7B502BA659",
             "243F6A8885A308D313198A2E03707344A4093822299F31D0082EFA98EC4E6C89",
             "1FA62E331EDBC21C394792D2AB1100A7B432B013DF3F6FF4F99FCB33E0E1515F"
             "28890B3EDB6E7189B630448B515CE4F8622A954CFE545735AAEA5134FCCDB2BD"),
            (8, False, "negated s value",
             "DFF1D77F2A671C5F36183726DB2341BE58FEAE1DA2DECED843240F7B502BA659",
             "243F6A8885A308D313198A2E03707344A4093822299F31D0082EFA98EC4E6C89",
             "6CFF5C3BA86C69EA4B7376F31A9BCB4F74C1976089B2D9963DA2E5543E177769"
             "961764B3AA9B2FFCB6EF947B6887A226E8D7C93E00C5ED0C1834FF0D0C2E6DA6"),
            (9, False, "sG - eP is infinite (x=0)",
             "DFF1D77F2A671C5F36183726DB2341BE58FEAE1DA2DECED843240F7B502BA659",
             "243F6A8885A308D313198A2E03707344A4093822299F31D0082EFA98EC4E6C89",
             "0000000000000000000000000000000000000000000000000000000000000000"
             "123DDA8328AF9C23A94C1FEECFD123BA4FB73476F0D594DCB65C6425BD186051"),
            (10, False, "sG - eP is infinite (x=1)",
             "DFF1D77F2A671C5F36183726DB2341BE58FEAE1DA2DECED843240F7B502BA659",
             "243F6A8885A308D313198A2E03707344A4093822299F31D0082EFA98EC4E6C89",
             "0000000000000000000000000000000000000000000000000000000000000001"
             "7615FBAF5AE28864013C099742DEADB4DBA87F11AC6754F93780D5A1837CF197"),
            (11, False, "sig[0:32] is not an X coordinate on the curve",
             "DFF1D77F2A671C5F36183726DB2341BE58FEAE1DA2DECED843240F7B502BA659",
             "243F6A8885A308D313198A2E03707344A4093822299F31D0082EFA98EC4E6C89",
             "4A298DACAE57395A15D0795DDBFD1DCB564DA82B0F269BC70A74F8220429BA1D"
             "69E89B4C5564D00349106B8497785DD7D1D713A8AE82B32FA79D5F7FC407D39B"),
            (12, False, "sig[0:32] is equal to field size",
             "DFF1D77F2A671C5F36183726DB2341BE58FEAE1DA2DECED843240F7B502BA659",
             "243F6A8885A308D313198A2E03707344A4093822299F31D0082EFA98EC4E6C89",
             "FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEFFFFFC2F"
             "69E89B4C5564D00349106B8497785DD7D1D713A8AE82B32FA79D5F7FC407D39B"),
            (13, False, "sig[32:64] is equal to curve order",
             "DFF1D77F2A671C5F36183726DB2341BE58FEAE1DA2DECED843240F7B502BA659",
             "243F6A8885A308D313198A2E03707344A4093822299F31D0082EFA98EC4E6C89",
             "6CFF5C3BA86C69EA4B7376F31A9BCB4F74C1976089B2D9963DA2E5543E177769"
             "FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141"),
            (14, False, "public key exceeds field size",
             "FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEFFFFFC30",
             "243F6A8885A308D313198A2E03707344A4093822299F31D0082EFA98EC4E6C89",
             "6CFF5C3BA86C69EA4B7376F31A9BCB4F74C1976089B2D9963DA2E5543E177769"
             "69E89B4C5564D00349106B8497785DD7D1D713A8AE82B32FA79D5F7FC407D39B"),
        ]
        for index, expected, comment, pubkey, msg, sig in vectors:
            with self.subTest(index=index, comment=comment):
                self.assertEqual(
                    zapstore.schnorr_verify(
                        bytes.fromhex(pubkey), bytes.fromhex(msg), bytes.fromhex(sig)
                    ),
                    expected,
                )
        live = json.loads((Path(__file__).parent / "fixtures/zapstore_release_1.0.15.json").read_text())
        self.assertEqual(live["pubkey"], zapstore.PUBLISHER)
        self.assertTrue(zapstore.verified(live, zapstore.PUBLISHER))
        tampered = dict(live, content=live["content"] + " ")
        self.assertFalse(zapstore.verified(tampered, zapstore.PUBLISHER))

    def test_newest_signed_version_from_the_publisher_only(self):
        other = sign({"kind": 30063, "created_at": 9, "content": "",
                      "tags": [["d", "co.openvine.app@1.0.99"], ["i", "co.openvine.app"],
                               ["version", "1.0.99"]]}, secret=12345)
        result, _ = self.read([release_event("1.0.20", created_at=5),
                               release_event("1.0.23", created_at=4),
                               release_event("1.0.98", app="other.app"), other])
        self.assertEqual((result["version"], result["created_at"]), ("1.0.23", 4))
        self.assertEqual(result["has"], {"1.0.29": False})

    def test_forged_or_unsigned_events_never_count(self):
        forged = release_event("1.0.29")
        forged["tags"] = [["d", "co.openvine.app@1.0.30"], ["i", "co.openvine.app"],
                          ["version", "1.0.30"]]
        unsigned = dict(release_event("1.0.29"), sig="")
        wrong_id = dict(release_event("1.0.29"), id="0" * 64)
        result, _ = self.read([release_event("1.0.23"), forged, unsigned, wrong_id],
                              exact=[forged, unsigned, wrong_id], versions=("1.0.29", "1.0.30"))
        self.assertEqual(result["version"], "1.0.23")
        self.assertEqual(result["has"], {"1.0.29": False, "1.0.30": False})

    def test_exact_version_query_survives_a_truncated_newest_first_answer(self):
        result, socket = self.read([release_event("1.0.15")],
                                   exact=[release_event("1.0.29", created_at=37)])
        self.assertEqual((result["version"], result["created_at"]), ("1.0.29", 37))
        self.assertEqual(result["has"], {"1.0.29": True})
        latest, exact = [r for r in socket.requests() if r[0] == "REQ"]
        self.assertEqual(latest[0:2], ["REQ", "divine-latest"])
        self.assertEqual(latest[2]["authors"], [test_publisher()])
        self.assertEqual(latest[2]["kinds"], [30063])
        self.assertEqual(latest[2]["#i"], ["co.openvine.app"])
        self.assertGreater(latest[2]["limit"], 0)
        self.assertEqual(exact[2]["#d"], ["co.openvine.app@1.0.29"])
        self.assertEqual(exact[2]["authors"], [test_publisher()])

    def test_empty_or_all_invalid_answer_is_unreadable_not_none(self):
        from release_train.providers import ProviderError
        for latest in ([], [dict(release_event("1.0.23"), sig="00" * 64)]):
            with self.subTest(latest=len(latest)), self.assertRaises(ProviderError):
                self.read(latest)

    def test_fragmented_and_control_frames(self):
        from release_train import zapstore
        message = json.dumps(["EVENT", "divine-latest", release_event("1.0.29")])
        frames = [frame(b"", opcode=0x9), frame(message[:10], fin=False),
                  frame(message[10:], opcode=0x0), frame(json.dumps(["EOSE", "divine-latest"]))]
        socket = FakeSocket(frames)
        result = zapstore.observe((), connect=lambda: socket, publisher=test_publisher())
        self.assertEqual(result["version"], "1.0.29")

    def test_relay_failures_raise(self):
        from release_train import zapstore
        for frames in ([frame(json.dumps(["CLOSED", "divine-latest", "error: blocked"]))],
                       [frame(b"", opcode=0x8)],
                       [frame("not valid json")],
                       []):
            socket = FakeSocket(frames)
            with self.subTest(frames=frames), self.assertRaises(ProviderError):
                zapstore.observe((), connect=lambda: socket, publisher=test_publisher())

    def test_oversized_answer_is_unreadable_not_truncated(self):
        from unittest.mock import patch
        from release_train import zapstore
        events = [release_event(f"1.0.{n}") for n in range(1, 5)]
        with patch.object(zapstore, "MAX_EVENTS", 3), self.assertRaises(ProviderError):
            self.read(events)
        with patch.object(zapstore, "MAX_EVENTS", 4):
            self.assertEqual(self.read(events)[0]["version"], "1.0.4")

    def test_repeated_events_are_verified_once(self):
        from unittest.mock import patch
        from release_train import zapstore
        event = release_event("1.0.29")
        calls = []
        real = zapstore.verified
        with patch.object(zapstore, "verified",
                          side_effect=lambda e, p: calls.append(1) or real(e, p)), \
                patch.object(zapstore, "MAX_EVENTS", 2):
            result, _ = self.read([event] * 5, exact=[event] * 5)
        self.assertEqual(result["has"], {"1.0.29": True})
        self.assertEqual(len(calls), 1)

    def test_forged_copy_reusing_a_real_id_cannot_hide_the_real_event(self):
        real = release_event("1.0.29")
        forged = dict(real, content="tampered")
        result, _ = self.read([forged, real], exact=[forged, real])
        self.assertEqual(result["version"], "1.0.29")
        self.assertEqual(result["has"], {"1.0.29": True})

    def test_verification_is_bounded_by_its_own_deadline(self):
        from unittest.mock import patch
        from release_train import zapstore
        with patch.object(zapstore, "VERIFY_SECONDS", -zapstore.TIMEOUT_SECONDS - 1), \
                self.assertRaises(ProviderError) as raised:
            self.read([release_event("1.0.29")])
        self.assertIn("verify", str(raised.exception))

    def test_malformed_relay_events_and_deep_json_never_crash_the_tick(self):
        from unittest.mock import patch
        from release_train import zapstore
        from release_train.runner import Runtime

        malformed_events = {
            "tags-null": {"kind": 30063, "tags": None},
            "tags-int": {"kind": 30063, "tags": 123},
            "non-list-tag-entry": {"kind": 30063, "tags": [None, 123, ["version", "1.0.29"]]},
            "non-string-version-int": {
                "kind": 30063,
                "tags": [["i", "co.openvine.app"], ["d", "co.openvine.app@123"], ["version", 123]],
            },
            "non-string-version-null": {
                "kind": 30063,
                "tags": [["i", "co.openvine.app"], ["d", "co.openvine.app@None"], ["version", None]],
            },
            "non-string-version-list": {
                "kind": 30063,
                "tags": [["i", "co.openvine.app"], ["d", "co.openvine.app@['1.0.29']"], ["version", ["1.0.29"]]],
            },
        }
        for name, event in malformed_events.items():
            with self.subTest(only=name):
                with self.assertRaises(ProviderError):
                    self.read([event])
            with self.subTest(alongside_valid=name):
                result, _ = self.read([event, release_event("1.0.23")])
                self.assertEqual(result["version"], "1.0.23")

        # Python 3.12 parses 5,000 levels, so force the RecursionError that a
        # deeper answer raises inside json.loads.
        deep_json = "[" * 5000 + "]" * 5000
        with patch.object(zapstore.json, "loads", side_effect=RecursionError), \
                self.assertRaises(ProviderError) as raised:
            zapstore.observe(
                (),
                connect=lambda: FakeSocket([frame(deep_json)]),
                publisher=test_publisher(),
            )
        self.assertIn("could not be read", str(raised.exception))

        # Even if a relay error occurs inside collect_direct, it is recorded on
        # snapshot["direct"]["zapstore"] rather than aborting the snapshot.
        runtime = Runtime.__new__(Runtime)
        runtime.github_latest = lambda: {"version": "1.0.29", "sha": TAG_SHA, "verified": True}
        snap = {"distribution": {"downloads": []}}
        real_observe = zapstore.observe
        with patch.object(
            zapstore,
            "observe",
            side_effect=lambda versions: real_observe(
                versions,
                connect=lambda: FakeSocket([frame(deep_json)]),
                publisher=test_publisher(),
            ),
        ):
            runtime.collect_direct(snap)
        self.assertIn("error", snap["direct"]["zapstore"])


class TrustedDigestTest(unittest.TestCase):
    """Catch-up signs only bytes the train retained or a reviewed legacy entry names."""

    LEGACY_TAG_SHA = "8cee8a9f4179bd8616c572a14c623b170222d15b"
    LEGACY_ARM64 = "dcbfba1f25984d3a3a079ad7b8e1c014e11137a425f187c0211445e6fc94c678"

    def ledger(self, version="1.0.29", claim=None, manifest=None):
        from release_train_fakes import MemoryLedgerStore
        files = {f"allocations/claims/{version}/github-stable.json":
                 claim if claim is not None else {"schema": 1, "version": version,
                                                  "channel": "github-stable", "source": "bootstrap"}}
        if manifest:
            number, sha, arm64 = manifest
            files[f"releases/android/{version}+{number}.json"] = {"release_version": f"{version}+{number}"}
            files[f"artifacts/android-downloads/{number}.json"] = {
                "schema": 1, "number": number, "version": version, "sha": sha,
                "apks": [{"name": "app-arm64-v8a-release.apk", "sha256": arm64},
                         {"name": "app-armeabi-v7a-release.apk", "sha256": "e" * 64}]}
        return MemoryLedgerStore(files)

    def latest(self, ledger, tag, sha, arm64):
        from unittest.mock import patch
        from release_train.runner import Runtime
        from release_train import runner
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = ledger

        class Gh:
            def call(self, method, path):
                if path == "/releases/latest":
                    return {"tag_name": tag, "draft": False, "prerelease": False,
                            "published_at": "2026-11-16T21:15:26Z", "assets": [
                                {"name": "app-arm64-v8a-release.apk", "digest": "sha256:" + arm64},
                                {"name": "app-armeabi-v7a-release.apk", "digest": "sha256:" + "e" * 64}]}
                return {"object": {"type": "commit", "sha": sha}}

        runtime.gh = Gh()
        on_main = subprocess.CompletedProcess([], 0)
        with patch.object(runner.subprocess, "run", return_value=on_main):
            return runtime.github_latest()

    def test_reviewed_legacy_release_is_trusted_by_its_committed_digest(self):
        from release_train.android_distribution import LEGACY_ZAPSTORE_RELEASES
        self.assertEqual(LEGACY_ZAPSTORE_RELEASES, {"1.0.29": self.LEGACY_ARM64})
        latest = self.latest(self.ledger(), "1.0.29", self.LEGACY_TAG_SHA, self.LEGACY_ARM64)
        self.assertTrue(latest["verified"], latest["problem"])
        self.assertEqual(latest["arm64_sha256"], self.LEGACY_ARM64)

    def test_a_new_latest_release_without_retained_apks_is_never_signed(self):
        for tag, arm64 in (("1.0.29", "0" * 64), ("1.0.40", self.LEGACY_ARM64)):
            with self.subTest(tag=tag):
                latest = self.latest(self.ledger(tag), tag, self.LEGACY_TAG_SHA, arm64)
                self.assertFalse(latest["verified"])
                self.assertEqual(catch_ups(plan_tick(
                    dict(behind_snapshot(), direct={"github": latest | {"published_at": 0},
                         "zapstore": {"version": "1.0.23", "has": {tag: False}}}), {}, LEVELS)), [])

    def test_train_built_release_must_match_its_retained_manifest_and_claim(self):
        sha, arm64 = "9" * 40, "a" * 64
        claim = {"schema": 1, "version": "1.0.40", "channel": "github-stable", "source_sha": sha}
        cases = {
            "trusted": (claim, arm64, True),
            "github-digest-differs": (claim, "b" * 64, False),
            "claim-without-source": ({k: v for k, v in claim.items() if k != "source_sha"}, arm64, False),
            "claim-other-source": (claim | {"source_sha": "7" * 40}, arm64, False),
        }
        for name, (stable_claim, github_arm64, trusted) in cases.items():
            ledger = self.ledger("1.0.40", stable_claim, (950, sha, arm64))
            with self.subTest(name=name):
                latest = self.latest(ledger, "1.0.40", sha, github_arm64)
                self.assertEqual(latest["verified"], trusted, latest["problem"])
                if trusted:
                    self.assertEqual(latest["arm64_sha256"], arm64)

    def test_manifest_for_another_source_is_not_replaced_by_the_allowlist(self):
        ledger = self.ledger("1.0.29", manifest=(860, "6" * 40, self.LEGACY_ARM64))
        latest = self.latest(ledger, "1.0.29", self.LEGACY_TAG_SHA, self.LEGACY_ARM64)
        self.assertFalse(latest["verified"])

    def assert_candidate_survives_failed_catch_up_evidence(self, ledger):
        latest = self.latest(ledger, "1.0.29", self.LEGACY_TAG_SHA, self.LEGACY_ARM64)
        self.assertEqual(latest["version"], "1.0.29")
        self.assertFalse(latest["verified"])
        snap = CatchUpCannotBlockGitHubTest().candidate_snapshot()
        latest["published_at"] = 0
        snap["direct"]["github"] = latest
        plan = plan_tick(snap, {}, LEVELS)
        self.assertEqual([a["kind"] for a in plan["actions"]], ["android-distribution"])
        self.assertEqual(catch_ups(plan), [])

    def test_unreadable_catch_up_ledger_does_not_block_a_github_candidate(self):
        from release_train.ledger import LedgerError
        from unittest.mock import patch

        ledger = self.ledger(manifest=(860, self.LEGACY_TAG_SHA, self.LEGACY_ARM64))
        with patch.object(ledger, "read_json", side_effect=LedgerError("unreadable record")):
            self.assert_candidate_survives_failed_catch_up_evidence(ledger)

    def test_malformed_catch_up_apk_entries_do_not_block_a_github_candidate(self):
        from unittest.mock import patch

        for malformed in (None, "apk", 42, []):
            ledger = self.ledger(manifest=(860, self.LEGACY_TAG_SHA, self.LEGACY_ARM64))
            original_read = ledger.read_json

            def read(path):
                record = original_read(path)
                return record | {"apks": [malformed]} if path.startswith("artifacts/") else record

            with self.subTest(entry=malformed), patch.object(ledger, "read_json", side_effect=read):
                self.assert_candidate_survives_failed_catch_up_evidence(ledger)

    def test_non_string_retained_digests_do_not_block_a_github_candidate(self):
        for digest in (None, int("1" * 64), ["d" * 64], {"sha256": "d" * 64}):
            ledger = self.ledger(
                claim={"source_sha": self.LEGACY_TAG_SHA},
                manifest=(860, self.LEGACY_TAG_SHA, digest),
            )
            with self.subTest(digest=digest):
                self.assert_candidate_survives_failed_catch_up_evidence(ledger)

    def test_github_latest_rejects_tag_not_on_main(self):
        from unittest.mock import patch
        from release_train import runner
        from release_train.runner import Runtime

        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger()

        class Gh:
            def call(inner_self, method, path):
                if path == "/releases/latest":
                    return {"tag_name": "1.0.29", "draft": False, "prerelease": False,
                            "published_at": "2026-11-16T21:15:26Z", "assets": [
                                {"name": "app-arm64-v8a-release.apk", "digest": "sha256:" + self.LEGACY_ARM64},
                                {"name": "app-armeabi-v7a-release.apk", "digest": "sha256:" + "e" * 64}]}
                return {"object": {"type": "commit", "sha": self.LEGACY_TAG_SHA}}

        runtime.gh = Gh()
        off_main = subprocess.CompletedProcess([], 1)
        with patch.object(runner.subprocess, "run", return_value=off_main) as run:
            latest = runtime.github_latest()
        run.assert_called_once_with(
            ["git", "merge-base", "--is-ancestor", self.LEGACY_TAG_SHA, "origin/main"],
            capture_output=True,
            check=False,
        )
        self.assertFalse(latest["verified"])
        self.assertIn("not on main", latest["problem"])

    def test_github_latest_rejects_prerelease_draft_or_non_semver(self):
        from release_train.runner import Runtime

        cases = {
            "prerelease": {"tag_name": "1.0.29", "draft": False, "prerelease": True},
            "draft": {"tag_name": "1.0.29", "draft": True, "prerelease": False},
            "non-semver": {"tag_name": "1.0.29-rc.1", "draft": False, "prerelease": False},
        }
        for name, release in cases.items():
            runtime = Runtime.__new__(Runtime)
            runtime.ledger = self.ledger()

            class Gh:
                def call(inner_self, method, path, release=release):
                    if path == "/releases/latest":
                        return release | {
                            "published_at": "2026-11-16T21:15:26Z",
                            "assets": [
                                {"name": "app-arm64-v8a-release.apk", "digest": "sha256:" + self.LEGACY_ARM64},
                                {"name": "app-armeabi-v7a-release.apk", "digest": "sha256:" + "e" * 64},
                            ],
                        }
                    return {"object": {"type": "commit", "sha": self.LEGACY_TAG_SHA}}

            runtime.gh = Gh()
            with self.subTest(case=name), self.assertRaises(ProviderError):
                runtime.github_latest()


class CatchUpPublisherTest(unittest.TestCase):
    """The Codemagic step verifies GitHub before the shared signer runs."""

    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.publisher = importlib.import_module("publish_approved_android")
        self.env = {"ZAPSTORE_CATCH_UP_VERSION": "1.0.29", "ZAPSTORE_CATCH_UP_SHA": TAG_SHA,
                    "ZAPSTORE_CATCH_UP_ARM64_SHA256": ARM64, "CM_BRANCH": "main",
                    "CM_ENV": str(Path(self.directory.name) / "cm.env")}
        outer = self

        class GitHub:
            def __init__(self):
                self.latest = "1.0.29"
                self.commit = TAG_SHA
                self.record = {"draft": False, "prerelease": False, "assets": [
                    {"name": "app-arm64-v8a-release.apk", "digest": "sha256:" + ARM64},
                    {"name": "app-armeabi-v7a-release.apk", "digest": "sha256:" + "e" * 64}]}

            def get_release(self, tag):
                outer.assertEqual(tag, "1.0.29")
                return self.record

            def tag_commit(self, tag):
                return self.commit

            def latest_tag(self):
                return self.latest

        self.github = GitHub()
        from release_train_fakes import MemoryLedgerStore
        self.ledger = MemoryLedgerStore({
            "allocations/claims/1.0.29/github-stable.json": {
                "schema": 1, "version": "1.0.29", "channel": "github-stable", "source_sha": TAG_SHA},
            "releases/android/1.0.29+855.json": {"release_version": "1.0.29+855"},
            "artifacts/android-downloads/855.json": {
                "schema": 1, "number": 855, "version": "1.0.29", "sha": TAG_SHA,
                "apks": [{"name": "app-arm64-v8a-release.apk", "sha256": ARM64},
                         {"name": "app-armeabi-v7a-release.apk", "sha256": "e" * 64}]},
        })

    def test_verified_release_hands_its_version_to_the_signer(self):
        self.publisher.verify_catch_up(self.env, self.github, self.ledger)
        self.assertEqual(Path(self.env["CM_ENV"]).read_text(),
                         "ANDROID_DISTRIBUTION_VERSION=1.0.29\nANDROID_DISTRIBUTION_COMPLETE=false\n")

    def test_mismatched_release_never_reaches_the_signer(self):
        cases = {
            "draft": lambda g: g.record.update(draft=True),
            "prerelease": lambda g: g.record.update(prerelease=True),
            "tag": lambda g: setattr(g, "commit", "9" * 40),
            "latest": lambda g: setattr(g, "latest", "1.0.30"),
            "digest": lambda g: g.record["assets"][0].update(digest="sha256:" + "0" * 64),
            "extra-apk": lambda g: g.record["assets"].append({"name": "x-arm64.apk", "digest": "sha256:" + "1" * 64}),
            "missing-apk": lambda g: g.record["assets"].pop(1),
        }
        for name, mutate in cases.items():
            github = copy.deepcopy(self.github)
            mutate(github)
            with self.subTest(name=name), self.assertRaises(ProviderError):
                self.publisher.verify_catch_up(self.env, github, self.ledger)
            self.assertFalse(Path(self.env["CM_ENV"]).exists())

    def test_identity_must_be_exact_and_exclusive(self):
        for field, value in (("CM_BRANCH", "feature"), ("ZAPSTORE_CATCH_UP_VERSION", "1.0.29-beta"),
                             ("ZAPSTORE_CATCH_UP_SHA", "short"), ("ZAPSTORE_CATCH_UP_ARM64_SHA256", "x"),
                             ("APPROVED_BUILD_NUMBER", "123")):
            with self.subTest(field=field), self.assertRaises(ProviderError):
                self.publisher.verify_catch_up(self.env | {field: value}, self.github, self.ledger)

    def test_no_catch_up_inputs_is_a_no_op(self):
        self.assertIsNone(self.publisher.verify_catch_up({}, self.github, self.ledger))

    def test_github_metadata_alone_cannot_authorize_signing(self):
        from release_train_fakes import MemoryLedgerStore
        # GitHub agrees with the dispatch, but nothing the train retained or
        # reviewed vouches for those bytes.
        for files in ({}, {"allocations/claims/1.0.29/github-stable.json": {
                "schema": 1, "version": "1.0.29", "channel": "github-stable"}}):
            with self.subTest(files=list(files)), self.assertRaises(ProviderError):
                self.publisher.verify_catch_up(self.env, self.github, MemoryLedgerStore(files))
            self.assertFalse(Path(self.env["CM_ENV"]).exists())

    def test_main_dispatches_catch_up_verification_and_handles_record_arg(self):
        import sys
        from unittest.mock import patch

        env = self.env | {"CM_REPO_SLUG": "divinevideo/divine-mobile"}
        with patch.dict(os.environ, env, clear=True), \
                patch.object(sys, "argv", ["publish_approved_android.py"]), \
                patch.object(self.publisher, "GitHub", return_value=self.github), \
                patch.object(self.publisher, "GhLedgerStore", return_value=self.ledger):
            self.publisher.main()
        self.assertEqual(
            Path(self.env["CM_ENV"]).read_text(),
            "ANDROID_DISTRIBUTION_VERSION=1.0.29\nANDROID_DISTRIBUTION_COMPLETE=false\n",
        )

        # Mismatched GitHub release must fail through main() without writing CM_ENV.
        Path(self.env["CM_ENV"]).unlink()
        bad_github = copy.deepcopy(self.github)
        bad_github.latest = "1.0.30"
        with patch.dict(os.environ, env, clear=True), \
                patch.object(sys, "argv", ["publish_approved_android.py"]), \
                patch.object(self.publisher, "GitHub", return_value=bad_github), \
                patch.object(self.publisher, "GhLedgerStore", return_value=self.ledger):
            with self.assertRaises(ProviderError):
                self.publisher.main()
        self.assertFalse(Path(self.env["CM_ENV"]).exists())

        # `record` is a clean no-op for catch-up; unknown commands raise.
        with patch.dict(os.environ, env, clear=True), \
                patch.object(sys, "argv", ["publish_approved_android.py", "record"]):
            self.publisher.main()
        self.assertFalse(Path(self.env["CM_ENV"]).exists())
        with patch.dict(os.environ, env, clear=True), \
                patch.object(sys, "argv", ["publish_approved_android.py", "bogus"]):
            with self.assertRaises(ProviderError):
                self.publisher.main()


class DirectDistributionLagTest(unittest.TestCase):
    """A lagging direct channel is a tick failure, whatever blocked it."""

    def lag_errors(self, snap, state=None):
        return [e for e in plan_tick(snap, state or {}, LEVELS)["errors"] if "lags" in e]

    def test_zapstore_behind_github_for_a_day_fails_the_tick(self):
        snap = behind_snapshot()
        snap["direct"]["github"]["published_at"] = snap["now"] - 25 * 3600
        errors = self.lag_errors(snap)
        self.assertEqual(len(errors), 1)
        self.assertIn("Zapstore", errors[0])
        self.assertIn("1.0.23", errors[0])
        self.assertIn("1.0.29", errors[0])

    def test_recent_github_release_is_not_yet_lag(self):
        snap = behind_snapshot()
        snap["direct"]["github"]["published_at"] = snap["now"] - 23 * 3600
        self.assertEqual(self.lag_errors(snap), [])

    def test_github_behind_the_newest_gated_build_fails_even_when_held(self):
        snap = approved_snapshot()
        snap["distribution"]["downloads"][0]["recorded_at"] = snap["now"] - 31 * 3600
        for state in ({}, {"holds": {"android-distribution": "x"}},
                      {"holds": {"android": "play-production:android:901"}}):
            with self.subTest(state=state):
                errors = self.lag_errors(snap, state)
                self.assertTrue(any("GitHub" in e and "1.0.1+123" in e for e in errors), errors)
                self.assertTrue(any("Zapstore" in e for e in errors), errors)

    def test_build_still_inside_its_soak_and_cadence_is_not_lag(self):
        snap = approved_snapshot()
        snap["distribution"]["downloads"][0]["recorded_at"] = snap["now"] - 29 * 3600
        self.assertEqual(self.lag_errors(snap), [])
        snap["distribution"]["downloads"][0]["recorded_at"] = snap["now"] - 40 * 3600
        state = {"operations": {"android-distribution:android:120": {
            "action": {"kind": "android-distribution", "platform": "android", "attempt": 1,
                       "build": {"number": 120, "version": "1.0.0", "sha": "d" * 40}},
            "status": "done", "started_at": snap["now"] - 47 * 3600}}}
        self.assertEqual(self.lag_errors(snap, state), [])

    def test_ungated_builds_are_not_lag(self):
        snap = approved_snapshot()
        snap["distribution"]["downloads"][0].update(recorded_at=snap["now"] - 90 * 3600,
                                                    ci_verified=False)
        self.assertEqual(self.lag_errors(snap), [])

    def test_lag_is_reported_in_dry_run_and_off_level_is_silent(self):
        snap = behind_snapshot()
        snap["direct"]["github"]["published_at"] = snap["now"] - 48 * 3600
        self.assertEqual(len([e for e in plan_tick(snap, {}, {"ios": "off", "android": "dry-run"})
                              ["errors"] if "lags" in e]), 1)
        self.assertEqual([e for e in plan_tick(snap, {}, {"ios": "off", "android": "build"})
                          ["errors"] if "lags" in e], [])


class CatchUpWorkflowTest(unittest.TestCase):
    def signing_script(self):
        config = json.loads(subprocess.check_output(
            ["ruby", "-ryaml", "-rjson", "-e",
             "print JSON.generate(YAML.safe_load(File.read(ARGV[0]), aliases: true))",
             str(ROOT / "codemagic.yaml")], text=True))
        return next(step["script"] for step in config["workflows"]["zapstore-publish"]["scripts"]
                    if step["name"] == "Publish to Zapstore")

    def test_candidate_signs_only_the_exact_arm64_asset_of_the_exact_tag(self):
        preparation = self.signing_script().split('cd "$CM_BUILD_DIR"', 1)[1].split(
            '"$ZSP_BIN" publish --check', 1)[0]
        inspect = 'ruby -ryaml -rjson -e \'puts JSON.generate(YAML.safe_load_file(ARGV[0]))\' "$ZAPSTORE_CONFIG"'
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "zapstore.yaml").write_text('match: ".*arm64.*\\\\.apk$"\n')
            result = subprocess.run(["bash", "-c", "set -euo pipefail\n" + preparation + inspect],
                cwd=root, env={"PATH": os.environ["PATH"], "CM_BUILD_DIR": str(root),
                               "TAG": "1.0.29", "APPROVED_BUILD_NUMBER": "123"},
                capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            config = json.loads(result.stdout)
            self.assertIsNone(re.search(config["match"], "alternate-arm64-release.apk"))
            self.assertIsNotNone(re.search(config["match"], "app-arm64-v8a-release.apk"))
            self.assertIsNotNone(re.fullmatch(config["release_filter"], "1.0.29"))
            self.assertIsNone(re.fullmatch(config["release_filter"], "1.0.290"))

    def test_signer_never_publishes_prereleases(self):
        self.assertNotIn("--pre-release", self.signing_script())


if __name__ == "__main__":
    unittest.main()
