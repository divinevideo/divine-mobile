"""Release-train stalls: finish half-done submissions, and never stay stuck quietly."""

from __future__ import annotations

import io
import json
import sys
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "mobile/scripts"))

from release_train.coordinator import (
    DAY,
    HOUR,
    LISTING_GRACE,
    observe,
    plan_tick,
    resolve_store_submission_target,
)
from release_train import runner
from release_train.providers import Apple, ProviderError
from release_train.runner import (
    REJECTION_ISSUE_AUTHOR,
    REJECTION_ISSUE_LABEL,
    Runtime,
    issue_platform,
    review_info_complete,
)
from release_train.stalls import REMIND_EVERY, STALL_AFTER, find_stalls, stall_issue

NOW = 100 * DAY
MAC_ONLY = {"ios": "off", "macos": "app-store", "android": "off"}


def build(number, version, *, public=False, external=None, **extra):
    return {
        "id": f"b{number}",
        "number": number,
        "version": version,
        "sha": f"{number:040x}",
        "default_env": "PRODUCTION",
        "valid": True,
        "ci_verified": True,
        "public": public,
        "public_complete": public,
        "groups": ["g"] if public else [],
        "external": external or ("IN_BETA_TESTING" if public else "READY_FOR_BETA_SUBMISSION"),
    } | extra


def snapshot(*builds, versions=(), reviews=(), now=NOW, platform="macos", **extra):
    return {
        "now": now,
        "candidate": None,
        "ci_passed": False,
        "changes": {},
        "cm": [],
        platform: {
            "builds": list(builds),
            "versions": list(versions),
            "submissions": [],
            "review_submissions": list(reviews),
            "group_valid": True,
        } | extra,
    }


def half_finished(version="1.0.39", build_id="b974"):
    """The Mac listing from 2026-12-10 to 2026-12-25: edited after a rejection, never resubmitted."""
    return (
        [{"id": "v", "version": version, "state": "READY_FOR_REVIEW", "build_id": build_id,
          "build_number": int(build_id[1:])}],
        [{
            "id": "rs",
            "attributes": {"state": "UNRESOLVED_ISSUES", "submittedDate": NOW - 30 * DAY},
            "items": [{"id": "item", "state": "READY_FOR_REVIEW", "version_id": "v"}],
        }],
    )


class HalfFinishedSubmissionTest(unittest.TestCase):
    def plan(self, versions, reviews, state, now, platform="macos"):
        snap = snapshot(
            build(1087, "1.0.47", public=True), versions=versions, reviews=reviews,
            now=now, platform=platform,
        )
        observed = json.loads(json.dumps(observe(snap, state)))
        state.clear()
        state.update(observed)
        levels = {"ios": "off", "macos": "off", "android": "off", platform: "app-store"}
        plan = plan_tick(snap, state, levels)
        self.assertNotIn("store_ownership_blockers", plan)
        return [(a["kind"], a["build"]["number"]) for a in plan["actions"]]

    def test_newer_build_takes_over_after_the_grace_period(self):
        for platform in ("ios", "macos"):
            with self.subTest(platform=platform):
                listing, state = half_finished(), {}
                self.assertEqual(self.plan(*listing, state, NOW, platform), [])
                self.assertEqual(self.plan(*listing, state, NOW + LISTING_GRACE - 1, platform), [])
                self.assertEqual(
                    self.plan(*listing, state, NOW + LISTING_GRACE, platform), [("app-store", 1087)]
                )

    def test_another_edit_restarts_the_grace_period(self):
        state = {}
        self.plan(*half_finished(), state, NOW)
        edited = half_finished(build_id="b980")
        self.assertEqual(self.plan(*edited, state, NOW + LISTING_GRACE), [])

    def test_the_clock_is_dropped_once_the_listing_leaves_that_state(self):
        versions, reviews = half_finished()
        waiting = snapshot(versions=versions, reviews=reviews)
        state = observe(waiting, {"listings_ready_since": {"ios": {"other": NOW}}})
        self.assertEqual(set(state["listings_ready_since"]), {"ios", "macos"})

        submitted = snapshot(versions=[versions[0] | {"state": "WAITING_FOR_REVIEW"}], now=NOW + DAY)
        state = observe(submitted, state)
        self.assertEqual(state["listings_ready_since"], {"ios": {"other": NOW}})

    def test_the_build_someone_attached_needs_no_grace_period(self):
        listing = half_finished(version="1.0.47", build_id="b1087")
        self.assertEqual(self.plan(*listing, {}, NOW), [("app-store", 1087)])

    def test_a_newer_attached_build_is_never_replaced_by_an_older_one(self):
        for version in ("1.0.45", "1.0.47"):
            for number in (1088, None):
                with self.subTest(version=version, number=number):
                    versions, reviews = half_finished(version, "b1088")
                    versions[0]["build_number"] = number
                    editable, _, reason = resolve_store_submission_target(
                        build(1087, "1.0.47"), versions, reviews, set(), "macos"
                    )
                    self.assertIsNone(editable)
                    self.assertIn("does not match", reason)

    def test_provider_retargets_and_resubmits_the_same_review(self):
        versions, reviews = half_finished()
        calls = []

        def request(method, url, headers=None, body=None):
            path = url.split("/v1", 1)[1]
            calls.append((method, path, body))
            if path.endswith("/appStoreVersionLocalizations"):
                return {"data": [{"id": "loc", "attributes": {"locale": "en-US"}}]}
            return {"data": None}

        Apple("token", "g", request=request).submit_store(
            {"id": "b1087", "number": 1087, "version": "1.0.47"}, versions, [],
            notes=[{"language": "en-US", "text": "Faster startup on Mac."}],
            reviews=reviews, platform="macos",
        )
        writes = [(m, p) for m, p, _ in calls if m != "GET"]
        self.assertEqual(writes, [
            ("PATCH", "/appStoreVersions/v"),
            ("PATCH", "/appStoreVersions/v/relationships/build"),
            ("PATCH", "/reviewSubmissions/rs"),
        ])
        self.assertEqual(calls[-1][2]["data"]["attributes"], {"submitted": True})

    def test_a_listing_prepared_for_a_later_version_is_left_alone(self):
        versions, reviews = half_finished(version="1.0.48")
        editable, review, reason = resolve_store_submission_target(
            build(1087, "1.0.47"), versions, reviews, set(), "macos"
        )
        self.assertIsNone(editable)
        self.assertIsNone(review)
        self.assertIn("does not match", reason)

    def test_an_unanswered_rejection_is_never_resubmitted(self):
        versions, reviews = half_finished()
        versions[0]["state"] = "REJECTED"
        reviews[0]["items"][0]["state"] = "REJECTED"
        plan = plan_tick(
            snapshot(build(1087, "1.0.47", public=True), versions=versions, reviews=reviews),
            {}, MAC_ONLY,
        )
        self.assertEqual(plan["actions"], [])


class HiddenBlockerTest(unittest.TestCase):
    def test_beta_rejection_does_not_hide_an_app_store_blocker(self):
        versions = [
            {"id": "v1", "version": "1.0.44", "state": "PREPARE_FOR_SUBMISSION", "build_id": None},
            {"id": "v2", "version": "1.0.45", "state": "PREPARE_FOR_SUBMISSION", "build_id": None},
        ]
        plan = plan_tick(
            snapshot(
                build(970, "1.0.46", external="BETA_REJECTED"),
                build(980, "1.0.47", external="WAITING_FOR_BETA_REVIEW"),
                versions=versions,
            ),
            {}, MAC_ONLY,
        )
        self.assertEqual(plan["actions"], [])
        self.assertTrue(any("beta rejection" in r for r in plan["reasons"]))
        self.assertIn("Multiple editable", plan["store_ownership_blockers"][0]["reason"])


class ReviewInfoTest(unittest.TestCase):
    complete = {
        "demoAccountRequired": True, "demoAccountName": "n", "demoAccountPassword": "p", "notes": "x",
    }

    def test_every_field_the_reviewer_needs_is_required(self):
        self.assertTrue(review_info_complete(self.complete))
        for field, empty in [
            ("demoAccountRequired", False), ("demoAccountName", None),
            ("demoAccountPassword", ""), ("notes", "  "),
        ]:
            with self.subTest(field=field):
                self.assertFalse(review_info_complete(self.complete | {field: empty}))

    def test_beta_build_waits_until_the_reviewer_can_sign_in(self):
        snap = snapshot(build(1087, "1.0.47"), beta_review_info=False)
        plan = plan_tick(snap, {}, MAC_ONLY | {"macos": "testflight"})
        self.assertEqual(plan["actions"], [])
        self.assertEqual(plan["store_ownership_blockers"][0]["key"], "apple-review-info")

    def test_a_build_apple_already_approved_is_not_held(self):
        snap = snapshot(build(1087, "1.0.47", external="BETA_APPROVED"), beta_review_info=False)
        plan = plan_tick(snap, {}, MAC_ONLY | {"macos": "testflight"})
        self.assertEqual([a["kind"] for a in plan["actions"]], ["public-beta"])

    def test_unreadable_review_info_does_not_block(self):
        for value in (None, True):
            with self.subTest(value=value):
                snap = snapshot(build(1087, "1.0.47"), beta_review_info=value)
                plan = plan_tick(snap, {}, MAC_ONLY | {"macos": "testflight"})
                self.assertEqual([a["kind"] for a in plan["actions"]], ["public-beta"])


class ReleaseStatusTest(unittest.TestCase):
    def test_report_shows_state_without_sign_in_details(self):
        import release_status

        methods = set()

        def request(method, url, headers=None, body=None):
            methods.add(method)
            if url.endswith("/betaAppReviewDetail"):
                return {"data": {"attributes": ReviewInfoTest.complete | {
                    "demoAccountName": "SECRET-NAME", "demoAccountPassword": "SECRET-WORD",
                    "contactEmail": "SECRET-MAIL",
                }}}
            if "/items" in url:
                return {"data": [{"attributes": {"state": "READY_FOR_REVIEW"}}]}
            if "/reviewSubmissions" in url:
                return {"data": [{"id": "rs", "attributes": {"state": "UNRESOLVED_ISSUES"}}]}
            if "/appStoreVersions" in url:
                return {
                    "data": [{
                        "attributes": {"versionString": "1.0.39", "appVersionState": "READY_FOR_REVIEW"},
                        "relationships": {"build": {"data": {"type": "builds", "id": "b"}}},
                    }],
                    "included": [{"type": "builds", "id": "b", "attributes": {"version": "974"}}],
                }
            return {"data": []}

        text = "\n".join(release_status.report(Apple("token", "", request=request)))
        self.assertIn("TestFlight review details: complete", text)
        self.assertIn("version 1.0.39 build 974: READY_FOR_REVIEW", text)
        self.assertIn("submission rs: UNRESOLVED_ISSUES (items: READY_FOR_REVIEW)", text)
        self.assertNotIn("SECRET", text)
        self.assertEqual(methods, {"GET"})

    def test_report_surfaces_missing_external_groups_and_auto_notify_off(self):
        import release_status

        methods = set()

        def request(method, url, headers=None, body=None):
            methods.add(method)
            if url.endswith("/betaAppReviewDetail"):
                return {"data": {"attributes": ReviewInfoTest.complete}}
            if "/betaGroups?" in url:
                return {
                    "data": [
                        {"id": "int", "attributes": {"name": "Divine Internal", "isInternalGroup": True}},
                        {"id": "g1", "attributes": {"name": "OpenVineTesters", "isInternalGroup": False}},
                        {"id": "g2", "attributes": {"name": "VIP Testers", "isInternalGroup": False}},
                        {"id": "g3", "attributes": {"name": "friends-of-rabble", "isInternalGroup": False}},
                    ]
                }
            if "/builds?" in url and "IOS" in url:
                return {
                    "data": [
                        {
                            "id": "b1114",
                            "attributes": {"version": "1114"},
                            "relationships": {
                                "preReleaseVersion": {"data": {"type": "preReleaseVersions", "id": "v51"}},
                                "buildBetaDetail": {"data": {"type": "buildBetaDetails", "id": "d1114"}},
                                "betaGroups": {"data": [
                                    {"type": "betaGroups", "id": "int"},
                                    {"type": "betaGroups", "id": "g3"},
                                ]},
                            },
                        },
                        {
                            "id": "b1103",
                            "attributes": {"version": "1103"},
                            "relationships": {
                                "preReleaseVersion": {"data": {"type": "preReleaseVersions", "id": "v50"}},
                                "buildBetaDetail": {"data": {"type": "buildBetaDetails", "id": "d1103"}},
                                "betaGroups": {"data": [
                                    {"type": "betaGroups", "id": "g1"},
                                    {"type": "betaGroups", "id": "g2"},
                                    {"type": "betaGroups", "id": "g3"},
                                ]},
                            },
                        },
                    ],
                    "included": [
                        {"type": "preReleaseVersions", "id": "v51", "attributes": {"version": "1.0.51"}},
                        {"type": "preReleaseVersions", "id": "v50", "attributes": {"version": "1.0.50"}},
                        {
                            "type": "buildBetaDetails",
                            "id": "d1114",
                            "attributes": {"externalBuildState": "WAITING_FOR_BETA_REVIEW", "autoNotifyEnabled": False},
                        },
                        {
                            "type": "buildBetaDetails",
                            "id": "d1103",
                            "attributes": {"externalBuildState": "IN_BETA_TESTING", "autoNotifyEnabled": True},
                        },
                        {"type": "betaGroups", "id": "int", "attributes": {"name": "Divine Internal", "isInternalGroup": True}},
                        {"type": "betaGroups", "id": "g1", "attributes": {"name": "OpenVineTesters", "isInternalGroup": False}},
                        {"type": "betaGroups", "id": "g2", "attributes": {"name": "VIP Testers", "isInternalGroup": False}},
                        {"type": "betaGroups", "id": "g3", "attributes": {"name": "friends-of-rabble", "isInternalGroup": False}},
                    ],
                }
            return {"data": []}

        text = "\n".join(release_status.report(Apple("token", "", request=request)))
        self.assertIn(
            "TestFlight 1.0.51 (1114): WAITING_FOR_BETA_REVIEW "
            "[groups: friends-of-rabble | MISSING: OpenVineTesters, VIP Testers] [autoNotify: OFF]",
            text,
        )
        self.assertIn(
            "TestFlight 1.0.50 (1103): IN_BETA_TESTING [all 3 external groups]",
            text,
        )
        self.assertEqual(methods, {"GET"})

    def test_report_falls_back_to_paginated_beta_groups_when_inline_relationship_truncates(self):
        import release_status

        methods = set()
        fallback_called = []

        def request(method, url, headers=None, body=None):
            methods.add(method)
            if url.endswith("/betaAppReviewDetail"):
                return {"data": {"attributes": ReviewInfoTest.complete}}
            if "/apps/" in url and "/betaGroups?" in url:
                return {
                    "data": [
                        {"id": "g1", "attributes": {"name": "OpenVineTesters", "isInternalGroup": False}},
                        {"id": "g2", "attributes": {"name": "VIP Testers", "isInternalGroup": False}},
                    ]
                }
            if "/betaGroups/" in url and "/relationships/builds" in url:
                fallback_called.append(url)
                return {"data": [{"type": "builds", "id": "b1114"}]}
            if "/builds?" in url and "IOS" in url:
                return {
                    "data": [
                        {
                            "id": "b1114",
                            "attributes": {"version": "1114"},
                            "relationships": {
                                "preReleaseVersion": {"data": {"type": "preReleaseVersions", "id": "v51"}},
                                "buildBetaDetail": {"data": {"type": "buildBetaDetails", "id": "d1114"}},
                                "betaGroups": {
                                    "data": [{"type": "betaGroups", "id": "g1"}],
                                    "meta": {"paging": {"total": 12}},
                                },
                            },
                        }
                    ],
                    "included": [
                        {"type": "preReleaseVersions", "id": "v51", "attributes": {"version": "1.0.51"}},
                        {
                            "type": "buildBetaDetails",
                            "id": "d1114",
                            "attributes": {"externalBuildState": "WAITING_FOR_BETA_REVIEW", "autoNotifyEnabled": True},
                        },
                    ],
                }
            return {"data": []}

        text = "\n".join(release_status.report(Apple("token", "", request=request)))
        self.assertTrue(fallback_called)
        self.assertIn("TestFlight 1.0.51 (1114): WAITING_FOR_BETA_REVIEW [all 2 external groups]", text)
        self.assertEqual(methods, {"GET"})


class FindStallsTest(unittest.TestCase):
    live = [{"id": "v", "version": "1.0.40", "state": "READY_FOR_SALE", "build_id": "b10"}]

    def stalls(self, state, now, *, builds=None, versions=None, **extra):
        builds = builds or [build(10, "1.0.40", public=True), build(11, "1.0.41", public=True)]
        snap = snapshot(
            *builds, versions=self.live if versions is None else versions, now=now, **extra
        )
        return [s["channel"] for s in find_stalls(snap, state, MAC_ONLY)]

    def test_waiting_build_becomes_a_stall_only_after_the_limit(self):
        state = {}
        self.assertEqual(self.stalls(state, NOW), [])
        self.assertEqual(self.stalls(state, NOW + STALL_AFTER - 1), [])
        self.assertEqual(self.stalls(state, NOW + STALL_AFTER), ["macos-app-store"])

    def test_partial_external_testflight_groups_still_counts_as_behind(self):
        state = {}
        builds = [
            build(10, "1.0.40", public=True, public_complete=True),
            build(11, "1.0.41", public=True, public_complete=False),
        ]
        self.stalls(state, NOW, builds=builds)
        self.assertIn(
            "macos-testflight",
            self.stalls(state, NOW + STALL_AFTER, builds=builds),
        )

    def test_new_live_build_restarts_the_clock(self):
        state = {}
        self.stalls(state, NOW)
        moved = [dict(self.live[0], build_id="b11")]
        later = NOW + STALL_AFTER
        three = [build(10, "1.0.40", public=True), build(11, "1.0.41", public=True),
                 build(12, "1.0.42", public=True)]
        self.assertEqual(self.stalls(state, later, builds=three, versions=moved), [])

    def test_nothing_new_to_ship_is_not_a_stall(self):
        state = {}
        one = [build(10, "1.0.40", public=True)]
        self.stalls(state, NOW, builds=one)
        self.assertEqual(self.stalls(state, NOW + 9 * STALL_AFTER, builds=one), [])

    def test_never_released_channel_can_stall(self):
        state = {}
        self.stalls(state, NOW, versions=[])
        self.assertIn("macos-app-store", self.stalls(state, NOW + STALL_AFTER, versions=[]))

    def test_no_builds_at_all_stalls_when_main_has_app_changes(self):
        state = {}
        for now in (NOW, NOW + STALL_AFTER):
            snap = snapshot(build(10, "1.0.40", public=True), versions=self.live, now=now)
            snap["changes"] = {"macos": True}
            found = find_stalls(snap, state, MAC_ONLY)
        self.assertEqual(
            [s["channel"] for s in found], ["macos-testflight", "macos-app-store"]
        )

    def test_a_change_reverted_before_any_build_is_not_a_stall(self):
        state = {"last_built_source": {"macos": build(10, "1.0.40")["sha"]}}
        for day in range(8):
            snap = snapshot(build(10, "1.0.40", public=True), versions=self.live, now=NOW + day * DAY)
            snap["changes"] = {"macos": day < 2}
            found = find_stalls(snap, state, MAC_ONLY)
        self.assertEqual(found, [])

    def test_a_finished_build_that_never_reaches_the_store_still_stalls(self):
        state = {"last_built_source": {"macos": "a"}}
        for day in range(8):
            snap = snapshot(build(10, "1.0.40", public=True), versions=self.live, now=NOW + day * DAY)
            snap["changes"] = {"macos": day == 0}
            found = find_stalls(snap, state, MAC_ONLY)
            state["last_built_source"]["macos"] = "b"
        self.assertEqual([s["channel"] for s in found], ["macos-testflight", "macos-app-store"])

    def test_an_older_release_does_not_hide_a_newer_broken_build(self):
        ten = build(10, "1.0.40", public=True)
        eleven = build(11, "1.0.41", public=True)
        broken = build(12, "1.0.42", external="INVALID_BINARY", valid=False)
        for name, builds in (("invalid", [ten, eleven, broken]), ("never uploaded", [ten, eleven])):
            with self.subTest(name):
                state = {"last_built_source": {"macos": broken["sha"]}}
                self.stalls(state, NOW, builds=builds)
                moved = [dict(self.live[0], build_id="b11")]
                self.assertEqual(self.stalls(state, NOW + DAY, builds=builds, versions=moved), [])
                snap = snapshot(*builds, versions=moved, now=NOW + DAY + STALL_AFTER)
                found = {s["channel"]: s for s in find_stalls(snap, state, MAC_ONLY)}
                body = stall_issue(found["macos-app-store"], [], "")[1]
                self.assertIn("**Newest usable build:** 1.0.41 (11)", body)
                self.assertIn(
                    "not live yet:** " + ("1.0.42 (12)" if name == "invalid" else f"commit {broken['sha']}"),
                    body,
                )

    def test_a_second_build_of_a_live_commit_is_not_a_stall(self):
        ten = build(10, "1.0.40", public=True)
        again = build(11, "1.0.40", sha=ten["sha"], valid=False)
        state = {"last_built_source": {"macos": ten["sha"]}}
        for now in (NOW, NOW + STALL_AFTER):
            found = self.stalls(state, now, builds=[ten, again])
        self.assertEqual(found, [])

    def test_the_last_built_source_being_live_or_passed_is_not_a_stall(self):
        ten, eleven = build(10, "1.0.40", public=True), build(11, "1.0.41", public=True)
        moved = [dict(self.live[0], build_id="b11")]
        for source in (ten, eleven):
            with self.subTest(source=source["number"]):
                state = {"last_built_source": {"macos": source["sha"]}}
                for now in (NOW, NOW + STALL_AFTER):
                    found = self.stalls(state, now, builds=[ten, eleven], versions=moved)
                self.assertEqual(found, [])

    def test_an_unverified_manual_build_does_not_keep_a_reverted_change_running(self):
        ten = build(10, "1.0.40", public=True)
        state = {"last_built_source": {"macos": ten["sha"]}}
        for day in range(8):
            snap = snapshot(
                ten, build(11, "1.0.41", ci_verified=False), versions=self.live, now=NOW + day * DAY
            )
            snap["changes"] = {"macos": day < 2}
            found = find_stalls(snap, state, MAC_ONLY)
        self.assertEqual(found, [])

    def test_builds_that_never_become_valid_still_stall(self):
        state = {}
        for day in range(8):
            snap = snapshot(
                build(10, "1.0.40", public=True),
                build(11, "1.0.41", external="INVALID_BINARY", valid=False),
                versions=self.live, now=NOW + day * DAY,
            )
            # Only the first tick sees new source; a finished build clears it.
            snap["changes"] = {"macos": day == 0}
            found = find_stalls(snap, state, MAC_ONLY)
            state["last_built_source"] = {"macos": build(11, "1.0.41")["sha"]}
        self.assertIn("macos-app-store", [s["channel"] for s in found])

    def test_store_unreadable_from_the_start_stalls_when_main_has_changes(self):
        state = {}
        for now in (NOW, NOW + STALL_AFTER):
            found = find_stalls(
                {"now": now, "macos": {"error": "unavailable"}, "changes": {"macos": True}},
                state, MAC_ONLY,
            )
        self.assertIn("macos-app-store", [s["channel"] for s in found])

    def test_manual_build_the_train_will_not_ship_is_not_a_stall(self):
        state = {}
        builds = [build(10, "1.0.40", public=True), build(11, "1.0.41", ci_verified=False)]
        self.stalls(state, NOW, builds=builds)
        self.assertEqual(self.stalls(state, NOW + STALL_AFTER, builds=builds), [])

    def test_unreadable_store_keeps_the_clock_running(self):
        state = {}
        self.stalls(state, NOW)
        broken = {"now": NOW + STALL_AFTER, "macos": {"error": "unavailable"}, "changes": {}}
        self.assertIn(
            "macos-app-store", [s["channel"] for s in find_stalls(broken, state, MAC_ONLY)]
        )

    def test_channel_turned_off_is_forgotten(self):
        state = {}
        self.stalls(state, NOW)
        off = MAC_ONLY | {"macos": "off"}
        self.assertEqual(find_stalls({"now": NOW + STALL_AFTER, "changes": {}}, state, off), [])
        self.assertEqual(state["channel_progress"], {})

    def test_play_production_is_watched(self):
        levels = {"ios": "off", "macos": "off", "android": "production"}
        android = {
            "production": [{"number": 5, "version": "1.0.1"}],
            "internal": [{"number": 6, "version": "1.0.2"}],
        }
        state = {}
        find_stalls({"now": NOW, "android": android, "changes": {}}, state, levels)
        found = find_stalls(
            {"now": NOW + STALL_AFTER, "android": android, "changes": {}}, state, levels
        )
        self.assertEqual([s["channel"] for s in found], ["android-play-production"])

    def test_play_counts_the_last_finished_build_on_either_track(self):
        levels = {"ios": "off", "macos": "off", "android": "production"}
        five, six = ({"number": n, "version": f"1.0.{n}", "sha": f"{n:040x}"} for n in (5, 6))
        stalled = ["android-play-production"]
        for name, production, internal, expected in (
            ("live", [six], [six], []),
            ("live, gone from internal", [six], [], []),
            ("internal only", [five], [six], stalled),
            ("on neither track", [five], [five], stalled),
        ):
            with self.subTest(name):
                state = {"last_built_source": {"android": six["sha"]}}
                for now in (NOW, NOW + STALL_AFTER):
                    found = find_stalls(
                        {"now": now, "android": {"production": production, "internal": internal},
                         "changes": {}}, state, levels,
                    )
                self.assertEqual([s["channel"] for s in found], expected)
                if name == "internal only":
                    self.assertEqual(found[0]["unshipped"], "1.0.6 (6)")

    def test_issue_lists_every_blocker_for_that_platform_only(self):
        state = {}
        self.stalls(state, NOW)
        snap = snapshot(
            build(10, "1.0.40", public=True), build(11, "1.0.41", public=True),
            versions=self.live, now=NOW + STALL_AFTER,
        )
        stall = find_stalls(snap, state, MAC_ONLY)[0]
        title, body = stall_issue(
            stall, ["macos app-store: one", "ios app-store: other", "macos: two"], "<!-- m -->"
        )
        self.assertEqual(title, "fix(macos): Mac App Store has had no new release for 6 days")
        self.assertIn("macos app-store: one", body)
        self.assertIn("macos: two", body)
        self.assertNotIn("ios app-store", body)


class FakeGitHub:
    def __init__(self):
        self.issues = {}
        self.comments = []
        self.fail = None

    def pages(self, path, field=None):
        return [dict(i) for i in self.issues.values()]

    def call(self, method, path, body=None):
        if self.fail and self.fail(method, path):
            raise ProviderError("GitHub unavailable")
        parts = path.strip("/").split("/")
        if (method, path) == ("POST", "/issues"):
            number = len(self.issues) + 1
            self.issues[number] = dict(
                body, number=number, state="open", assignees=[],
                user={"login": REJECTION_ISSUE_AUTHOR},
            )
            return {"number": number}
        issue = self.issues[int(parts[1])]
        if parts[2:] == ["assignees"]:
            issue["assignees"] += body["assignees"]
        elif parts[2:] == ["comments"]:
            self.comments.append((issue["number"], body["body"]))
        elif method == "PATCH":
            issue.update(body)
        return dict(issue)


class MainWiringTest(unittest.TestCase):
    def test_a_stalled_channel_reaches_github_from_a_scheduled_run(self):
        """The Mac app from December 2026: every tick green, nothing sent, nobody told."""
        versions, reviews = half_finished(version="1.0.48")
        saved, gh, sha = {}, FakeGitHub(), "f" * 40

        class Store:
            def load(self):
                return json.loads(json.dumps(saved))

            def save(self, state):
                fresh = json.loads(json.dumps(state))
                saved.clear()
                saved.update(fresh)

        env = {
            "GITHUB_REPOSITORY": "o/r",
            "GITHUB_REF": "refs/heads/main",
            "GITHUB_EVENT_NAME": "schedule",
            "GITHUB_WORKFLOW_REF": "o/r/.github/workflows/release_train.yml@refs/heads/main",
            "GITHUB_SHA": sha,
            "GITHUB_WORKFLOW_SHA": sha,
            "RELEASE_TRAIN_MACOS": "app-store",
        }
        for now in (NOW, NOW + STALL_AFTER):
            runtime = Runtime.__new__(Runtime)
            runtime.env, runtime.gh, runtime.store = {"RELEASE_TRAIN_OWNER": "owner"}, gh, Store()
            runtime.ledger = None
            runtime.deploy = lambda *args, **kwargs: None
            runtime.snapshot = lambda state, levels, now=now: snapshot(
                build(1087, "1.0.47", public=True), versions=versions, reviews=reviews, now=now
            )
            with (
                patch("release_train.runner.subprocess.check_output", return_value=sha + "\n"),
                patch("release_train.runner.Runtime", return_value=runtime),
                patch("release_train.runner.reconcile"),
                patch("release_train.runner.publish_release_drafts", return_value=[]),
                redirect_stdout(io.StringIO()),
            ):
                self.assertEqual(runner.main(env), 0)
        stall = gh.issues[2]
        self.assertEqual(stall["title"], "fix(macos): Mac App Store has had no new release for 6 days")
        self.assertIn("Rejected review ownership does not match", stall["body"])
        self.assertEqual(stall["assignees"], ["owner"])


class IssueLifecycleTest(unittest.TestCase):
    def setUp(self):
        self.runtime = Runtime.__new__(Runtime)
        self.runtime.env = {"RELEASE_TRAIN_OWNER": "owner"}
        self.runtime.gh = self.gh = FakeGitHub()
        self.runtime.deploy = lambda *args, **kwargs: None
        self.state = {}

    def audit(self, snap, **kwargs):
        notes = self.runtime.audit_observations(snap, self.state, **kwargs)
        # State survives between hourly runs only as JSON.
        self.state = json.loads(json.dumps(self.state))
        return notes

    def rejected(self):
        return snapshot(build(971, "1.0.39", external="BETA_REJECTED"))

    def passed(self):
        return snapshot(
            build(971, "1.0.39", external="BETA_REJECTED"), build(1001, "1.0.41", public=True)
        )

    def stall(self, now=NOW):
        return {
            "platform": "macos", "channel": "macos-app-store", "key": "stall:macos-app-store:1",
            "name": "Mac App Store", "live": None, "newest": "1.0.47 (1087)", "unshipped": None, "days": 5, "now": now,
        }

    def test_new_issue_is_assigned_to_the_release_owner(self):
        self.audit(self.rejected())
        self.assertEqual(self.gh.issues[1]["assignees"], ["owner"])

    def test_failed_assignment_keeps_one_issue_and_retries(self):
        self.gh.fail = lambda method, path: path.endswith("/assignees")
        self.audit(self.rejected())
        self.assertEqual(self.gh.issues[1]["assignees"], [])
        self.gh.fail = None
        self.audit(self.rejected())
        self.audit(self.rejected())
        self.assertEqual(len(self.gh.issues), 1)
        self.assertEqual(self.gh.issues[1]["assignees"], ["owner"])

    def test_cleared_blocker_closes_its_issue_once(self):
        self.audit(self.rejected())
        for _ in range(2):
            self.audit(self.passed())
        self.assertEqual(self.gh.issues[1]["state"], "closed")
        self.assertEqual(len(self.gh.comments), 1)

    def test_unreadable_store_never_closes_an_issue(self):
        self.audit(self.rejected())
        for data in ({"error": "unavailable"}, {}):
            self.audit({"now": NOW, "macos": data})
        self.assertEqual(self.gh.issues[1]["state"], "open")

    def test_blocker_the_planner_did_not_reach_keeps_its_issue_open(self):
        versions, reviews = half_finished(version="1.0.48")
        ownership = {"platform": "macos", "key": "macos-review-ownership:rs", "reason": "r"}
        info = {
            "platform": "macos", "key": "apple-review-info", "kind": "review-info", "reason": "r",
        }
        stuck = snapshot(versions=versions, reviews=reviews, beta_review_info=False)
        self.audit(stuck, store_ownership_blockers=[ownership, info])
        self.audit(stuck)
        stuck["macos"]["beta_review_info"] = None
        self.audit(stuck)
        self.assertEqual({i["state"] for i in self.gh.issues.values()}, {"open"})
        reviews[0]["attributes"]["state"] = "WAITING_FOR_REVIEW"
        versions[0]["state"] = "WAITING_FOR_REVIEW"
        self.audit(snapshot(versions=versions, reviews=reviews, beta_review_info=True))
        self.assertEqual({i["state"] for i in self.gh.issues.values()}, {"closed"})

    def test_failed_close_is_retried(self):
        self.audit(self.rejected())
        self.gh.fail = lambda method, path: method == "PATCH"
        self.audit(self.passed())
        self.assertEqual(self.gh.issues[1]["state"], "open")
        self.gh.fail = None
        self.audit(self.passed())
        self.assertEqual(self.gh.issues[1]["state"], "closed")

    def test_returning_blocker_reopens_its_issue(self):
        blocker = {
            "platform": "macos", "key": "apple-review-info", "kind": "review-info", "reason": "r",
        }
        self.audit(snapshot(beta_review_info=False), store_ownership_blockers=[blocker])
        self.assertIn("reviewer sign-in", self.gh.issues[1]["title"])
        self.audit(snapshot(beta_review_info=True))
        self.assertEqual(self.gh.issues[1]["state"], "closed")
        # Assigning still fails, which must not stop the reopen.
        self.state["unassigned_issues"] = ["apple-review-info"]
        self.gh.fail = lambda method, path: path.endswith("/assignees")
        self.audit(snapshot(beta_review_info=False), store_ownership_blockers=[blocker])
        self.assertEqual(len(self.gh.issues), 1)
        self.assertEqual(self.gh.issues[1]["state"], "open")

    def test_repeated_rejections_are_called_out(self):
        self.audit(snapshot(
            build(954, "1.0.39", external="BETA_REJECTED"),
            build(958, "1.0.39", external="BETA_REJECTED"),
        ))
        bodies = [i["body"] for i in self.gh.issues.values()]
        self.assertNotIn("in a row", bodies[0])
        self.assertIn("rejection 2 in a row", bodies[1])

    def test_stall_reminds_on_schedule_and_reopens_if_someone_closed_it(self):
        lines = ["macos app-store: blocked"]
        self.audit(snapshot(), stalls=[self.stall()], blockers=lines)
        self.audit(snapshot(), stalls=[self.stall(NOW + REMIND_EVERY - HOUR)], blockers=lines)
        self.assertEqual(self.gh.comments, [])
        self.gh.issues[1]["state"] = "closed"
        for _ in range(2):
            self.audit(snapshot(), stalls=[self.stall(NOW + REMIND_EVERY)], blockers=lines)
        self.assertEqual(len(self.gh.comments), 1)
        self.assertIn("macos app-store: blocked", self.gh.comments[0][1])
        self.assertEqual(self.gh.issues[1]["state"], "open")
        self.assertEqual(self.gh.issues[1]["labels"], [REJECTION_ISSUE_LABEL])

    def test_every_issue_key_names_its_platform(self):
        for key, platform in {
            "macos-build:x": "macos",
            "ios-version:x:1.0.38": "ios",
            "macos-review-ownership:x": "macos",
            "android-play-rejection:production:941": "android",
            "hold:android-upload:950": "android",
            "hold:android-distribution:android:941": "android",
            "hold:public-beta:macos:911": "macos",
            "build-streak:build:ios:abc:1": "ios",
            "stall:macos-app-store:1": "macos",
            "something-else": None,
        }.items():
            with self.subTest(key=key):
                self.assertEqual(issue_platform(key), platform)


if __name__ == "__main__":
    unittest.main()
