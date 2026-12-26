import release_train_fakes  # noqa: F401 - adds repository scripts to sys.path

"""Policy tests use snapshots; no store credentials or timing sleeps."""

import copy
import unittest

from release_train.coordinator import (
    PLAY_PUBLICATION_VERSION,
    affects_app,
    observe,
    plan_tick,
)

SHA = "a" * 40
NOW = 2000000000


def snapshot():
    return {
        "now": NOW,
        "candidate": SHA,
        "ci_passed": True,
        "changes": {"ios": True, "android": True},
        "cm": [],
        "ios": {"builds": [], "versions": [], "submissions": [], "group_valid": True},
        "android": {
            "internal": [],
            "production": [],
            "managed_publishing": False,
            "lifecycle_complete": True,
        },
    }


def build(**changes):
    return dict(
        id="10",
        number=10,
        version="1.0.31",
        sha=SHA,
        ci_verified=True,
        valid=True,
        external="READY_FOR_BETA_TESTING",
        public=True,
        **changes,
    )


class CoordinatorTest(unittest.TestCase):
    def test_unrecorded_rejection_explains_why_direct_builds_wait(self):
        state = {"holds": {"android": "android-recording:123"}}
        plan = plan_tick(snapshot(), state, {"android": "production"})
        self.assertIn("android: waiting for the current release train to record the rejection",
                      plan["errors"])
        self.assertFalse([a for a in plan["actions"] if a["platform"] == "android"])

    def test_off_and_dry_run_do_not_execute(self):
        for mode in ["off", "dry-run"]:
            result = plan_tick(snapshot(), {}, {"ios": mode, "android": mode})
            self.assertFalse(result["actions"])

    def test_main_candidate_exact_ci_required(self):
        s = snapshot()
        s["ci_passed"] = False
        self.assertFalse(
            plan_tick(s, {}, {"ios": "build", "android": "build"})["actions"]
        )

    def test_active_manual_build_stops_platform(self):
        s = snapshot()
        s["cm"] = [{"platform": "ios", "status": "building"}]
        actions = plan_tick(s, {}, {"ios": "build", "android": "off"})["actions"]
        self.assertFalse(actions)

    def test_changed_source_builds_both_platforms(self):
        actions = plan_tick(snapshot(), {}, {"ios": "build", "android": "build"})[
            "actions"
        ]
        self.assertEqual([a["kind"] for a in actions], ["build", "build"])
        self.assertEqual({a["platform"] for a in actions}, {"ios", "android"})

    def test_no_changes_does_not_build(self):
        s = snapshot()
        s["changes"] = {"ios": False, "android": False}
        self.assertFalse(
            plan_tick(s, {}, {"ios": "build", "android": "build"})["actions"]
        )

    def test_retry_once_and_ambiguous_start_hold(self):
        for attempts, status, expected in [
            (1, "failed", True),
            (2, "failed", False),
            (1, "starting", False),
        ]:
            state = {"attempts": {"ios": {SHA: {"count": attempts, "status": status}}}}
            actions = plan_tick(snapshot(), state, {"ios": "build", "android": "off"})[
                "actions"
            ]
            self.assertEqual(bool(actions), expected)

    def test_ios_builds_wait_twelve_hours_even_when_new_commits_arrive(self):
        state = {"last_build_started": {"ios": NOW}}
        for mode in ["build", "testflight", "app-store"]:
            for elapsed in [0, 21600, 43199, 43200]:
                with self.subTest(mode=mode, elapsed=elapsed):
                    s = snapshot()
                    s["now"] = NOW + elapsed
                    s["candidate"] = f"{elapsed + 1:040x}"
                    actions = plan_tick(s, state, {"ios": mode, "android": "off"})["actions"]
                    self.assertEqual(bool(actions), elapsed >= 43200)
                    if actions:
                        self.assertEqual(actions[0]["kind"], "build")

    def test_ios_automatic_retry_also_waits_twelve_hours(self):
        state = {
            "last_build_started": {"ios": NOW},
            "attempts": {"ios": {SHA: {"count": 1, "status": "failed"}}},
        }
        for elapsed in [21600, 43199, 43200]:
            with self.subTest(elapsed=elapsed):
                s = snapshot()
                s["now"] = NOW + elapsed
                actions = plan_tick(s, state, {"ios": "testflight", "android": "off"})["actions"]
                self.assertEqual(bool(actions), elapsed >= 43200)
                if actions:
                    self.assertEqual(actions[0]["attempt"], 2)

    def test_public_waiting_rejection_budget_and_spacing(self):
        for external, dates in [
            ("WAITING_FOR_BETA_REVIEW", []),
            ("BETA_REJECTED", []),
            ("READY_FOR_BETA_TESTING", [NOW - 100]),
            ("READY_FOR_BETA_TESTING", [NOW - 15000 - i for i in range(6)]),
        ]:
            s = snapshot()
            s["changes"]["ios"] = False
            s["ios"]["builds"] = [build() | {"external": external, "public": False}]
            s["ios"]["submissions"] = dates
            self.assertFalse(
                plan_tick(s, {}, {"ios": "testflight", "android": "off"})["actions"]
            )

    def test_public_selects_newest_valid_and_unsubmitted(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [build() | {"public": False}]
        self.assertEqual(
            plan_tick(s, {}, {"ios": "testflight", "android": "off"})["actions"][0][
                "kind"
            ],
            "public-beta",
        )

    def test_apple_unknown_stops_only_apple_queue(self):
        s = snapshot()
        s["ios"]["versions"] = [
            {"id": "v", "state": "NEW_UNKNOWN_STATE", "version": "1.0.30"}
        ]
        result = plan_tick(s, {}, {"ios": "app-store", "android": "build"})
        self.assertEqual([a["platform"] for a in result["actions"]], ["android"])
        self.assertTrue(result["errors"])

    def test_app_store_uses_newest_ready_build_without_a_testflight_wait(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [
            build(),
            build() | {"id": "20", "number": 20, "public": False,
                       "public_complete": False, "external": "WAITING_FOR_BETA_REVIEW"},
        ]
        state = {"public_available": {"10": NOW - 21600}}
        actions = plan_tick(s, state, {"ios": "app-store", "android": "off"})["actions"]
        self.assertEqual([a["build"]["number"] for a in actions if a["kind"] == "app-store"], [20])
        s["ios"]["builds"] = s["ios"]["builds"][1:]
        actions = plan_tick(s, {}, {"ios": "app-store", "android": "off"})["actions"]
        self.assertEqual([a["build"]["number"] for a in actions if a["kind"] == "app-store"], [20])

    def test_newer_beta_does_not_replace_an_app_store_submission_in_review(self):
        for status in ["WAITING_FOR_REVIEW", "IN_REVIEW"]:
            with self.subTest(status=status):
                s = snapshot()
                s["changes"]["ios"] = False
                s["ios"]["builds"] = [build() | {"id": "20", "number": 20,
                    "version": "1.0.32", "public": False,
                    "external": "WAITING_FOR_BETA_REVIEW"}]
                s["ios"]["versions"] = [{"id": "v", "version": "1.0.31",
                    "state": status, "build_id": "10"}]
                actions = plan_tick(s, {}, {"ios": "app-store", "android": "off"})["actions"]
                self.assertFalse(any(a["kind"] == "app-store" for a in actions))

    def test_app_store_skips_ineligible_builds_after_acknowledgement(self):
        for external, valid, ci_verified in [
            ("BETA_REJECTED", True, True), ("REJECTED", True, True),
            ("EXPIRED", False, True), ("PROCESSING", False, True),
            ("READY_FOR_BETA_TESTING", True, False),
        ]:
            with self.subTest(external=external, valid=valid, ci_verified=ci_verified):
                s = snapshot()
                s["changes"]["ios"] = False
                s["ios"]["builds"] = [
                    build() | {"id": "19", "number": 19, "public": False},
                    build() | {"id": "20", "number": 20, "public": False,
                               "external": external, "valid": valid,
                               "ci_verified": ci_verified},
                ]
                state = {"acknowledged": ["ios-build:20"]}
                actions = plan_tick(s, state, {"ios": "app-store", "android": "off"})["actions"]
                self.assertEqual([a["build"]["number"] for a in actions if a["kind"] == "app-store"], [19])

    def test_unacknowledged_beta_rejection_holds_sibling_app_store_submission(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [
            build() | {"id": "20", "number": 20, "public": False,
                       "external": "BETA_REJECTED"},
            build() | {"id": "21", "number": 21, "public": False,
                       "external": "WAITING_FOR_BETA_REVIEW"},
        ]
        result = plan_tick(s, {}, {"ios": "app-store", "android": "off"})
        self.assertFalse(any(a["kind"] == "app-store" for a in result["actions"]))
        self.assertTrue(any("ios app-store:" in r and "rejection" in r for r in result["reasons"]))
        actions = plan_tick(s, {"acknowledged": ["ios-build:20"]},
                            {"ios": "app-store", "android": "off"})["actions"]
        self.assertEqual([a["build"]["number"] for a in actions if a["kind"] == "app-store"], [21])

    def test_newer_beta_approved_build_clears_a_rejection_without_acknowledgement(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [
            build() | {"id": "20", "number": 20, "public": False,
                       "external": "BETA_REJECTED"},
            build() | {"id": "21", "number": 21, "public": False,
                       "external": "READY_FOR_BETA_TESTING", "sha": "b" * 40},
        ]
        result = plan_tick(s, {}, {"ios": "app-store", "android": "off"})
        self.assertEqual(
            [a["build"]["number"] for a in result["actions"] if a["kind"] == "app-store"],
            [21],
        )
        self.assertFalse(any("rejection" in r for r in result["reasons"]))

    def test_open_rejection_sends_a_newer_source_to_beta_review(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [
            build() | {"id": "20", "number": 20, "public": False,
                       "external": "BETA_REJECTED"},
            build() | {"id": "21", "number": 21, "public": False,
                       "external": "READY_FOR_BETA_SUBMISSION", "sha": "b" * 40},
        ]
        result = plan_tick(s, {}, {"ios": "app-store", "android": "off"})
        self.assertEqual(
            [(a["kind"], a["build"]["number"]) for a in result["actions"]],
            [("public-beta", 21)],
        )
        self.assertTrue(any("ios app-store:" in r and "rejection" in r for r in result["reasons"]))

    def test_open_rejection_does_not_resubmit_the_same_source(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [
            build() | {"id": "20", "number": 20, "public": False,
                       "external": "BETA_REJECTED"},
            build() | {"id": "21", "number": 21, "public": False,
                       "external": "READY_FOR_BETA_SUBMISSION"},
        ]
        result = plan_tick(s, {}, {"ios": "testflight", "android": "off"})
        self.assertFalse(result["actions"])

    def test_rejected_source_is_not_resubmitted_after_its_rejection_clears(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [
            build() | {"id": "20", "number": 20, "public": False,
                       "external": "BETA_REJECTED"},
            build() | {"id": "21", "number": 21, "sha": "b" * 40},
            build() | {"id": "22", "number": 22, "public": False,
                       "external": "READY_FOR_BETA_SUBMISSION"},
        ]
        result = plan_tick(s, {}, {"ios": "testflight", "android": "off"})
        self.assertFalse(any(a["kind"] == "public-beta" for a in result["actions"]))
        self.assertIn(
            f"ios: builds from {SHA} stay out of beta and App Store review until "
            "someone acknowledges ios-build:20",
            result["reasons"],
        )

    def test_source_hold_names_every_unacknowledged_rejection_of_that_source(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [
            build() | {"id": "21", "number": 21, "public": False,
                       "external": "BETA_REJECTED"},
            build() | {"id": "20", "number": 20, "public": False,
                       "external": "BETA_REJECTED"},
            build() | {"id": "22", "number": 22, "public": False,
                       "external": "READY_FOR_BETA_SUBMISSION"},
        ]
        levels = {"ios": "testflight", "android": "off"}
        result = plan_tick(s, {}, levels)
        self.assertIn(
            f"ios: builds from {SHA} stay out of beta and App Store review until "
            "someone acknowledges ios-build:20 and ios-build:21",
            result["reasons"],
        )
        result = plan_tick(s, {"acknowledged": ["ios-build:20"]}, levels)
        self.assertFalse(any(a["kind"] == "public-beta" for a in result["actions"]))
        self.assertIn(
            f"ios: builds from {SHA} stay out of beta and App Store review until "
            "someone acknowledges ios-build:21",
            result["reasons"],
        )

    def test_rejection_with_no_known_source_says_rebuilds_cannot_be_held(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [
            build() | {"id": "20", "number": 20, "public": False,
                       "external": "BETA_REJECTED", "sha": None},
        ]
        result = plan_tick(s, {}, {"ios": "testflight", "android": "off"})
        self.assertTrue(any(
            "ios-build:20; its source commit is unknown" in r for r in result["reasons"]))

    def test_app_store_skips_a_rebuild_of_rejected_source_after_the_rejection_clears(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [
            build() | {"id": "20", "number": 20, "public": False,
                       "external": "BETA_REJECTED"},
            build() | {"id": "21", "number": 21, "public": False,
                       "external": "READY_FOR_BETA_TESTING", "sha": "b" * 40},
            build() | {"id": "22", "number": 22, "public": False,
                       "external": "READY_FOR_BETA_SUBMISSION"},
        ]
        result = plan_tick(s, {}, {"ios": "app-store", "android": "off"})
        self.assertEqual(
            [a["build"]["number"] for a in result["actions"] if a["kind"] == "app-store"],
            [21],
        )
        actions = plan_tick(s, {"acknowledged": ["ios-build:20"]},
                            {"ios": "app-store", "android": "off"})["actions"]
        self.assertEqual([a["build"]["number"] for a in actions if a["kind"] == "app-store"], [22])

    def test_older_approved_build_does_not_clear_a_newer_rejection(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [
            build() | {"id": "19", "number": 19},
            build() | {"id": "20", "number": 20, "public": False,
                       "external": "BETA_REJECTED", "sha": "b" * 40},
        ]
        result = plan_tick(s, {}, {"ios": "app-store", "android": "off"})
        self.assertFalse(any(a["kind"] == "app-store" for a in result["actions"]))
        self.assertIn(
            "ios public: beta review rejected 1.0.31 (20). Builds up to it wait until "
            "Apple passes a newer ios build or someone acknowledges ios-build:20",
            result["reasons"],
        )
        self.assertIn(
            "ios app-store: held until every beta rejection above is acknowledged "
            "or superseded by a newer ios build that Apple passes",
            result["reasons"],
        )

    def test_open_rejection_holds_older_source_until_it_clears(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [
            build() | {"id": "18", "number": 18, "sha": "c" * 40},
            build() | {"id": "19", "number": 19, "public": False,
                       "external": "READY_FOR_BETA_SUBMISSION", "sha": "d" * 40},
            build() | {"id": "20", "number": 20, "public": False,
                       "external": "BETA_REJECTED"},
        ]
        result = plan_tick(s, {}, {"ios": "testflight", "android": "off"})
        self.assertFalse(any(a["kind"] == "public-beta" for a in result["actions"]))
        acked = plan_tick(s, {"acknowledged": ["ios-build:20"]},
                          {"ios": "testflight", "android": "off"})
        self.assertEqual(
            [a["build"]["number"] for a in acked["actions"] if a["kind"] == "public-beta"],
            [19],
        )

    def test_each_passing_state_of_a_newer_build_clears_a_rejection(self):
        for external in ["BETA_APPROVED", "READY_FOR_BETA_TESTING", "IN_BETA_TESTING"]:
            with self.subTest(external=external):
                result = self._plan_rejection_with_newer_build(external)
                self.assertFalse(any("ios-build:20" in r for r in result["reasons"]))
                self.assertEqual(
                    [a["build"]["number"] for a in result["actions"]
                     if a["kind"] == "app-store"],
                    [21],
                )

    def test_a_newer_build_apple_has_not_passed_leaves_a_rejection_open(self):
        for external in ["EXPIRED", "PROCESSING", "IN_BETA_REVIEW",
                         "WAITING_FOR_BETA_REVIEW", "READY_FOR_BETA_SUBMISSION",
                         "MISSING_EXPORT_COMPLIANCE"]:
            with self.subTest(external=external):
                result = self._plan_rejection_with_newer_build(external)
                self.assertTrue(any("ios-build:20" in r for r in result["reasons"]))
                self.assertFalse(any(a["kind"] == "app-store" for a in result["actions"]))

    def _plan_rejection_with_newer_build(self, external):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [
            build() | {"id": "20", "number": 20, "public": False,
                       "external": "BETA_REJECTED"},
            build() | {"id": "21", "number": 21, "public": False,
                       "external": external, "sha": "b" * 40},
        ]
        return plan_tick(s, {}, {"ios": "app-store", "android": "off"})

    def test_acknowledging_a_macos_beta_rejection_releases_app_store(self):
        s = snapshot()
        s["changes"] = {"ios": False, "macos": False, "android": False}
        s["macos"] = {
            "builds": [
                build() | {"id": "mb911", "number": 911, "public": False,
                           "external": "BETA_REJECTED", "default_env": "PRODUCTION"},
                build() | {"id": "mb943", "number": 943, "public": False,
                           "external": "READY_FOR_BETA_SUBMISSION", "sha": "b" * 40,
                           "default_env": "PRODUCTION"},
            ],
            "versions": [],
            "submissions": [],
            "group_valid": True,
        }
        levels = {"ios": "off", "macos": "app-store", "android": "off"}
        held = plan_tick(s, {}, levels)
        self.assertFalse(any(a["kind"] == "app-store" for a in held["actions"]))
        self.assertTrue(any("macos-build:mb911" in r for r in held["reasons"]))
        acked = plan_tick(s, {"acknowledged": ["macos-build:mb911"]}, levels)
        self.assertEqual(
            [a["build"]["number"] for a in acked["actions"] if a["kind"] == "app-store"],
            [943],
        )

    def test_observe_does_not_create_an_unused_ios_public_clock(self):
        s = snapshot()
        s["ios"]["builds"] = [build()]
        self.assertNotIn("public_available", observe(s, {}))

    def test_apple_replacement_build_cannot_be_submitted_again(self):
        for platform in ("ios", "macos"):
            for status in ("READY_FOR_SALE", "READY_FOR_DISTRIBUTION"):
                with self.subTest(platform=platform, status=status):
                    s = snapshot()
                    levels = {"ios": "off", "macos": "off", "android": "off"}
                    levels[platform] = "app-store"
                    s["changes"][platform] = False
                    live = build(default_env="PRODUCTION") | {
                        "version": "1.0.39", "number": 979, "id": "attached",
                    }
                    s[platform] = {
                        "versions": [{"version": "1.0.38", "state": status, "id": "listing",
                                      "build_id": live["id"]}],
                        "builds": [live, live | {"id": "older", "number": 978}],
                        "group_valid": True,
                    }
                    resume = {"operations": {"prior": {
                        "status": "acknowledged",
                        "action": {"kind": "app-store", "platform": platform, "build": live},
                    }}}

                    def candidates(state):
                        return [a["build"]["number"] for a in plan_tick(s, state, levels)["actions"]
                                if a["kind"] == "app-store"]

                    self.assertEqual(candidates({}), [])
                    self.assertEqual(candidates(resume), [])
                    s[platform]["builds"].append(live | {
                        "number": 980, "id": "next", "version": "1.0.40", "sha": "b" * 40,
                    })
                    self.assertEqual(candidates({}), [980])
                    self.assertEqual(candidates(resume), [980])

    def test_app_store_waiting_live_rejected_and_ack(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [build()]
        state = {"public_available": {"10": NOW - 21600}}
        self.assertEqual(
            plan_tick(s, state, {"ios": "app-store", "android": "off"})["actions"][0][
                "kind"
            ],
            "app-store",
        )
        for status in [
            "WAITING_FOR_REVIEW",
            "IN_REVIEW",
            "PENDING_DEVELOPER_RELEASE",
            "REJECTED",
        ]:
            s["ios"]["versions"] = [{"id": "v", "state": status, "version": "1.0.30"}]
            self.assertFalse(
                plan_tick(s, state, {"ios": "app-store", "android": "off"})["actions"]
            )
        state["acknowledged"] = ["ios-version:v:1.0.30"]
        self.assertEqual(
            plan_tick(s, state, {"ios": "app-store", "android": "off"})["actions"][0][
                "kind"
            ],
            "app-store",
        )

    def test_manual_promotion_starts_daily_wait(self):
        s = snapshot()
        s["android"]["production"] = [{"number": 8, "version": "1.0.30"}]
        state = observe(s, {})
        s["android"]["internal"] = [
            {"number": 10, "version": "1.0.31", "sha": SHA, "ci_verified": True}
        ]
        state["play_publication"]["internal_periods"] = {
            "10": {"since": NOW - 21600, "completed": True}
        }
        self.assertFalse(
            any(
                a["kind"] == "play-production"
                for a in plan_tick(s, state, {"ios": "off", "android": "production"})[
                    "actions"
                ]
            )
        )

    def test_android_six_hour_continuous_exposure_and_replacement(self):
        s = snapshot()
        s["android"]["internal"] = [
            {"number": 10, "version": "1.0.31", "sha": SHA, "ci_verified": True}
        ]
        state = observe(s, {})
        s["now"] += 14400
        self.assertFalse(
            plan_tick(s, state, {"ios": "off", "android": "build"})["actions"]
        )
        s["android"]["internal"] = [
            {"number": 11, "version": "1.0.31", "sha": SHA, "ci_verified": True}
        ]
        state = observe(s, state)
        s["now"] += 21600
        state = observe(s, state)
        periods = state["play_publication"]["internal_periods"]
        self.assertFalse(periods["10"]["completed"])
        self.assertTrue(periods["11"]["completed"])
        s["android"]["internal"] = [
            {"number": 10, "version": "1.0.31", "sha": SHA, "ci_verified": True}
        ]
        state = observe(s, state)
        period = state["play_publication"]["internal_periods"]["10"]
        self.assertEqual(period["since"], s["now"])
        self.assertFalse(period["completed"])

    def test_deferred_upload_survives_restart_pauses_builds(self):
        state = {
            "deferred_android": {"number": 10, "digest": "a" * 64, "build_id": "b"}
        }
        result = plan_tick(
            snapshot(), copy.deepcopy(state), {"ios": "off", "android": "build"}
        )
        self.assertEqual(
            [a["kind"] for a in result["actions"]], ["retry-android-upload"]
        )

    def test_production_kill_switch_and_managed_publish(self):
        s = snapshot()
        s["changes"]["android"] = False
        s["android"]["internal"] = [
            {"number": 10, "version": "1.0.31", "sha": SHA, "ci_verified": True}
        ]
        state = {
            "play_publication": {
                "version": PLAY_PUBLICATION_VERSION,
                "internal_periods": {"10": {"since": NOW - 21600, "completed": True}},
            },
        }
        self.assertFalse(
            plan_tick(s, state, {"ios": "off", "android": "build"})["actions"]
        )
        self.assertEqual(
            plan_tick(s, state, {"ios": "off", "android": "production"})["actions"][0][
                "kind"
            ],
            "play-production",
        )
        s["android"]["managed_publishing"] = True
        result = plan_tick(s, state, {"ios": "off", "android": "production"})
        self.assertFalse(result["actions"])
        self.assertTrue(result["errors"])

    def test_path_policy(self):
        for path in [
            "mobile/lib/main.dart",
            "mobile/android/build.gradle",
            "codemagic.yaml",
            "mobile/scripts/build.sh",
        ]:
            self.assertTrue(affects_app(path), path)
        for path in [
            "mobile/test/a.dart",
            "mobile/docs/setup.txt",
            "mobile/README.md",
            "README.md",
            "mobile/packages/x/test/a.dart",
        ]:
            self.assertFalse(affects_app(path), path)


class QueueRaceTest(unittest.TestCase):
    def test_deferred_upload_cannot_interrupt_manual_internal_soak(self):
        s = snapshot()
        s["android"]["internal"] = [
            {"number": 11, "version": "1.0.31", "sha": SHA, "ci_verified": True}
        ]
        state = {
            "deferred_android": {"number": 10},
            "play_publication": {
                "version": PLAY_PUBLICATION_VERSION,
                "internal_periods": {"11": {"since": NOW - 10, "completed": False}},
            },
        }
        self.assertFalse(
            plan_tick(s, state, {"ios": "off", "android": "build"})["actions"]
        )

    def test_review_submission_blocks_before_version_state_catches_up(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [build()]
        s["ios"]["review_submissions"] = [
            {"attributes": {"state": "WAITING_FOR_REVIEW", "submittedDate": None}}
        ]
        self.assertFalse(
            plan_tick(
                s,
                {"public_available": {"10": NOW - 21600}},
                {"ios": "app-store", "android": "off"},
            )["actions"]
        )

    def test_manual_app_store_submission_date_applies_trailing_day(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [build()]
        s["ios"]["review_submissions"] = [
            {"attributes": {"state": "COMPLETE", "submittedDate": NOW - 200}}
        ]
        self.assertFalse(
            plan_tick(
                s,
                {"public_available": {"10": NOW - 21600}},
                {"ios": "app-store", "android": "off"},
            )["actions"]
        )


class UploadedSourceTest(unittest.TestCase):
    def test_successful_upload_after_codemagic_timeout_resumes_store_state(self):
        s = snapshot()
        s["ios"]["builds"] = [build()]
        state = {"attempts": {"ios": {SHA: {"count": 1, "status": "timeout"}}}}
        actions = plan_tick(s, state, {"ios": "build", "android": "off"})["actions"]
        self.assertFalse(actions)

    def test_dry_run_shows_proposed_work_without_actions(self):
        result = plan_tick(snapshot(), {}, {"ios": "dry-run", "android": "dry-run"})
        self.assertFalse(result["actions"])
        self.assertEqual(len(result["proposed"]), 2)


if __name__ == "__main__":
    unittest.main()


class HeldStoreBuildTest(unittest.TestCase):
    def test_916_never_becomes_app_store_candidate(self):
        s = snapshot()
        s['changes'] = {'ios': False, 'android': False}
        s['ios']['builds'] = [build() | {'id': '916', 'number': 916, 'version': '1.0.30'}]
        state = {'public_available': {'916': NOW - 7 * 3600}}
        result = plan_tick(s, state, {'ios': 'app-store', 'android': 'off'})
        self.assertFalse([a for a in result['actions'] if a['kind'] == 'app-store'])
        s['ios']['builds'].append(build() | {'id': '917', 'number': 917, 'version': '1.0.31'})
        state['public_available']['917'] = NOW - 7 * 3600
        result = plan_tick(s, state, {'ios': 'app-store', 'android': 'off'})
        self.assertEqual([a['build']['number'] for a in result['actions'] if a['kind'] == 'app-store'], [917])


class VisibilityAndBuildFailureStreakTest(unittest.TestCase):
    def test_consecutive_build_failures_report_reason_at_one_and_error_at_two_plus(self):
        from release_train.coordinator import consecutive_build_failures

        s = snapshot()
        s["changes"]["ios"] = False
        one_fail = {
            "attempts": {
                "ios": {
                    "b" * 40: {"count": 1, "status": "failed", "build_id": "cm-1"},
                }
            },
            "operations": {
                "build:ios:" + "b" * 40 + ":1": {
                    "action": {"kind": "build", "platform": "ios", "sha": "b" * 40},
                    "started_at": NOW - 50000,
                    "build_id": "cm-1",
                }
            },
        }
        streak_one = consecutive_build_failures(one_fail, "ios")
        self.assertEqual(len(streak_one), 1)
        self.assertEqual(streak_one[0]["build_id"], "cm-1")
        plan_one = plan_tick(s, one_fail, {"ios": "app-store", "android": "off"})
        self.assertFalse(plan_one["errors"])
        self.assertTrue(any("latest scheduled build failed (build cm-1" in r for r in plan_one["reasons"]), plan_one["reasons"])

        two_fail = {
            "attempts": {
                "ios": {
                    "a" * 40: {"count": 1, "status": "finished", "build_id": "cm-0"},
                    "b" * 40: {"count": 1, "status": "failed", "build_id": "cm-1"},
                    "c" * 40: {"count": 1, "status": "failed", "build_id": "cm-2"},
                    "d" * 40: {"count": 1, "status": "active", "build_id": "cm-3"},
                }
            },
            "operations": {
                "build:ios:" + "a" * 40 + ":1": {
                    "action": {"kind": "build", "platform": "ios", "sha": "a" * 40},
                    "started_at": NOW - 90000,
                    "build_id": "cm-0",
                },
                "build:ios:" + "b" * 40 + ":1": {
                    "action": {"kind": "build", "platform": "ios", "sha": "b" * 40},
                    "started_at": NOW - 60000,
                    "build_id": "cm-1",
                },
                "build:ios:" + "c" * 40 + ":1": {
                    "action": {"kind": "build", "platform": "ios", "sha": "c" * 40},
                    "started_at": NOW - 50000,
                    "build_id": "cm-2",
                },
                "build:ios:" + "d" * 40 + ":1": {
                    "action": {"kind": "build", "platform": "ios", "sha": "d" * 40},
                    "started_at": NOW - 100,
                    "build_id": "cm-3",
                },
            },
        }
        streak_two = consecutive_build_failures(two_fail, "ios")
        self.assertEqual([item["build_id"] for item in streak_two], ["cm-2", "cm-1"])
        plan_two = plan_tick(s, two_fail, {"ios": "app-store", "android": "off"})
        self.assertTrue(any("2 consecutive scheduled builds failed" in e and "cm-2" in e for e in plan_two["errors"]),
                        plan_two["errors"])

        recovered = {
            "attempts": {
                "ios": {
                    "b" * 40: {"count": 1, "status": "failed", "build_id": "cm-1"},
                    "c" * 40: {"count": 1, "status": "finished", "build_id": "cm-2"},
                }
            },
            "operations": {
                "build:ios:" + "b" * 40 + ":1": {
                    "action": {"kind": "build", "platform": "ios", "sha": "b" * 40},
                    "started_at": NOW - 60000,
                    "build_id": "cm-1",
                },
                "build:ios:" + "c" * 40 + ":1": {
                    "action": {"kind": "build", "platform": "ios", "sha": "c" * 40},
                    "started_at": NOW - 50000,
                    "build_id": "cm-2",
                },
            },
        }
        self.assertEqual(consecutive_build_failures(recovered, "ios"), [])

    def test_specific_build_skip_reasons_and_beta_review_wait_reason(self):
        s = snapshot()
        s["changes"]["ios"] = False
        s["ios"]["builds"] = [
            build() | {"id": "10", "external": "WAITING_FOR_BETA_REVIEW", "number": 958, "version": "1.0.39"},
            build() | {"id": "11", "external": "READY_FOR_BETA_SUBMISSION", "number": 959, "version": "1.0.39", "public": False},
        ]
        plan = plan_tick(s, {}, {"ios": "testflight", "android": "off"})
        self.assertTrue(any("no app-affecting changes since last build" in r for r in plan["reasons"]), plan["reasons"])
        self.assertTrue(any("waiting on Apple beta review for 1.0.39 (958)" in r for r in plan["reasons"]), plan["reasons"])

        s2 = snapshot()
        s2["ci_passed"] = False
        plan_ci = plan_tick(s2, {}, {"ios": "build", "android": "off"})
        self.assertTrue(any("no CI-verified candidate on main" in r for r in plan_ci["reasons"]), plan_ci["reasons"])

        s3 = snapshot()
        cadence_state = {"last_build_started": {"ios": NOW - 3600}}
        plan_cadence = plan_tick(s3, cadence_state, {"ios": "build", "android": "off"})
        self.assertTrue(any("cadence wait" in r for r in plan_cadence["reasons"]), plan_cadence["reasons"])

    def test_play_recovery_retries_newest_skipped_upload_without_new_source(self):
        s = snapshot()
        s["changes"]["android"] = False
        older = {"number": 950, "sha": s["candidate"]}
        newest = older | {"number": 951}
        superseded = older | {"number": 940}
        s["distribution"] = {"play_upload_candidates": [older, newest, superseded]}
        state = {"attempts": {"android": {s["candidate"]: {"status": "finished"}}}}
        levels = {"ios": "off", "android": "production"}

        def uploads(state):
            return [a["number"] for a in plan_tick(s, state, levels)["actions"]
                    if a["kind"] == "retry-android-upload"]

        self.assertEqual(uploads(state), [951])
        self.assertEqual(uploads(state | {"holds": {"android": "android-upload:949"}}), [])
        self.assertEqual(uploads(state | {"deferred_android": older}), [950])
        self.assertEqual(uploads(state | {"resolved_android_uploads": [951]}), [])
        self.assertEqual(uploads(state | {"invalid_android_uploads": [951]}), [950])
        # A terminal rejection is resolved for rollback, but was never uploaded.
        self.assertEqual(uploads(state | {
            "resolved_android_uploads": [949, 951], "invalid_android_uploads": [951],
        }), [950])
        s["android"]["releases"] = [{"track": "production", "builds": [{"number": 952}]}]
        self.assertEqual(uploads(state), [])
        s["android"]["releases"] = []
        s["candidate"] = "b" * 40
        s["changes"]["android"] = True
        plan = plan_tick(s, state, levels)
        self.assertEqual([a["kind"] for a in plan["actions"]], ["build"])
        s["android"]["internal_pending"] = True
        self.assertEqual(uploads(state), [])

    def test_non_upload_android_hold_stops_builds_even_when_play_is_rejected(self):
        s = snapshot()
        s["android"] = {
            "lifecycle_complete": True,
            "play_rejected": [{"track": "production", "builds": [{"number": 900}]}],
            "tracks": {},
        }
        state = {"holds": {"android": "play-production:android:900"}}
        plan = plan_tick(s, state, {"ios": "off", "macos": "off", "android": "production"})
        self.assertEqual(plan["actions"], [])
        self.assertTrue(any("acknowledge play-production:android:900" in e for e in plan["errors"]), plan["errors"])

    def test_consecutive_build_failures_counts_exhausted_same_commit_retries(self):
        from release_train.coordinator import consecutive_build_failures

        s = snapshot()
        same_sha = "e" * 40
        exhausted = {
            "attempts": {
                "ios": {
                    same_sha: {"count": 2, "status": "failed", "build_id": "cm-retry-2"},
                }
            },
            "operations": {
                f"build:ios:{same_sha}:1": {
                    "action": {"kind": "build", "platform": "ios", "sha": same_sha, "attempt": 1},
                    "started_at": NOW - 2000,
                    "build_id": "cm-retry-1",
                },
                f"build:ios:{same_sha}:2": {
                    "action": {"kind": "build", "platform": "ios", "sha": same_sha, "attempt": 2},
                    "started_at": NOW - 1000,
                    "build_id": "cm-retry-2",
                },
            },
        }
        streak = consecutive_build_failures(exhausted, "ios")
        self.assertEqual([item["build_id"] for item in streak], ["cm-retry-2", "cm-retry-1"])
        plan = plan_tick(s, exhausted, {"ios": "app-store", "android": "off"})
        self.assertTrue(
            any("2 consecutive scheduled builds failed" in e and "cm-retry-2" in e for e in plan["errors"]),
            plan["errors"],
        )
