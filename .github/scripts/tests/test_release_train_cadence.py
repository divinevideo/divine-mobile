"""Rolling release limits, including accepted writes recovered after a restart."""

import unittest
from unittest.mock import patch

import release_train_fakes  # noqa: F401 - scripts import path
from release_train.coordinator import PLAY_PUBLICATION_VERSION, observe, plan_tick
from release_train.providers import ProviderError
from release_train.runner import Runtime, execute_plan, reconcile_operations
from test_release_train_coordinator import NOW, build, snapshot
from test_release_train_runner import Store

HOUR = 3600
DAY = 24 * HOUR


def operation(kind, stamp, status="done"):
    return {
        "action": {
            "kind": kind,
            "platform": "android" if kind == "play-production" else "ios",
            "build": build(),
        },
        "started_at": stamp,
        "status": status,
    }


class ReleaseCadenceTest(unittest.TestCase):
    def public_snapshot(self):
        s = snapshot()
        s["changes"] = {"ios": False, "android": False}
        s["ios"]["builds"] = [build() | {"public": False}]
        return s

    def test_public_beta_limit_is_two_in_a_rolling_day(self):
        s = self.public_snapshot()
        s["ios"]["submissions"] = [NOW - 13 * HOUR, NOW - 14 * HOUR]
        self.assertFalse(plan_tick(s, {}, {"ios": "testflight"})["actions"])
        s["now"] = NOW + 10 * HOUR - 1
        self.assertFalse(plan_tick(s, {}, {"ios": "testflight"})["actions"])
        s["now"] = NOW + 10 * HOUR
        self.assertEqual(
            [a["kind"] for a in plan_tick(s, {}, {"ios": "testflight"})["actions"]],
            ["public-beta"],
        )

    def test_public_beta_waits_twelve_hours_across_midnight(self):
        s = self.public_snapshot()
        # The UTC date changes after one second; the rolling wait does not reset.
        last = (NOW // DAY) * DAY - 1
        s["ios"]["submissions"] = [last]
        for elapsed in [1, 4 * HOUR, 12 * HOUR - 1, 12 * HOUR]:
            with self.subTest(elapsed=elapsed):
                s["now"] = last + elapsed
                self.assertEqual(
                    bool(plan_tick(s, {}, {"ios": "testflight"})["actions"]),
                    elapsed >= 12 * HOUR,
                )

    def test_beta_journal_preserves_spacing_without_a_new_review_submission(self):
        s = self.public_snapshot()
        s["ios"]["builds"][0]["external"] = "BETA_APPROVED"
        for status in ["done", "deferred", "ambiguous", "acknowledged"]:
            for elapsed in [12 * HOUR - 1, 12 * HOUR]:
                with self.subTest(status=status, elapsed=elapsed):
                    state = {"operations": {"prior": operation("public-beta", NOW, status)}}
                    state["operations"]["prior"]["action"]["build"] = build() | {
                        "id": "9", "number": 9,
                    }
                    s["now"] = NOW + elapsed
                    self.assertEqual(
                        bool(plan_tick(s, state, {"ios": "testflight"})["actions"]),
                        elapsed >= 12 * HOUR,
                    )

    def test_first_public_group_recovery_obeys_the_release_budget(self):
        for dates, started, allowed in [
            ([], NOW - HOUR, False),
            ([NOW - 13 * HOUR, NOW - 14 * HOUR], NOW - DAY, False),
            ([], NOW - 12 * HOUR, True),
        ]:
            with self.subTest(dates=dates, started=started):
                s = self.public_snapshot()
                s["ios"]["submissions"] = dates
                state = {"operations": {"prior": operation("public-beta", started)}}
                self.assertEqual(
                    [a["kind"] for a in plan_tick(s, state, {"ios": "testflight"})["actions"]],
                    ["attach-beta-groups"] if allowed else [],
                )

    def test_first_public_recovery_reserves_the_tick_and_survives_restart(self):
        s = self.public_snapshot()
        first = s["ios"]["builds"][0]
        second = first | {"id": "11", "number": 11}
        third = first | {"id": "12", "number": 12}
        s["ios"]["builds"] = [first, second, third]
        state = {"operations": {"prior": operation("public-beta", NOW - DAY)}}
        state["operations"]["second"] = operation("public-beta", NOW - DAY)
        state["operations"]["second"]["action"]["build"] = second
        plan = plan_tick(s, state, {"ios": "testflight"})
        self.assertEqual(
            [(a["kind"], a["build"]["id"]) for a in plan["actions"]],
            [("attach-beta-groups", "10")],
        )

        class Attached:
            def execute(self, action, state, snapshot):
                return {}

        store = Store()
        with patch("release_train.runner.time.time", return_value=NOW):
            execute_plan(plan, state, s, store, Attached())
        state = store.saves[-1]
        first.update(public=True, public_complete=True)
        for elapsed in [12 * HOUR - 1, 12 * HOUR]:
            with self.subTest(elapsed=elapsed):
                s["now"] = NOW + elapsed
                actions = plan_tick(s, state, {"ios": "testflight"})["actions"]
                self.assertEqual(
                    [(a["kind"], a["build"]["id"]) for a in actions],
                    [("attach-beta-groups", "11")] if elapsed == 12 * HOUR else [],
                )

    def test_completed_attachment_cannot_reserve_another_release_slot(self):
        s = self.public_snapshot()
        earlier = s["ios"]["builds"][0]
        next_build = earlier | {"id": "11", "number": 11}
        # Apple can stop listing the older build in a group after it was removed.
        s["ios"]["builds"] = [earlier, next_build]
        first_submit = operation("public-beta", NOW - DAY)
        first_attachment = operation("attach-beta-groups", NOW - DAY)
        first_attachment["action"]["build"] = earlier
        first_attachment["cadence_at"] = NOW - DAY
        state = {"operations": {
            "public-beta:ios:10": first_submit,
            "attach-beta-groups:ios:10": first_attachment,
        }}

        levels = {"ios": "testflight"}
        actions = plan_tick(s, state, levels)["actions"]
        self.assertEqual(
            [(action["kind"], action["build"]["number"]) for action in actions],
            [("public-beta", 11)],
        )
        s["ios"]["builds"] = [earlier]
        self.assertEqual(plan_tick(s, state, levels)["actions"], [])

    def test_finishing_fanout_preserves_the_recovered_publication_clock(self):
        s = self.public_snapshot()
        recovering = s["ios"]["builds"][0]
        newer = recovering | {"id": "11", "number": 11}
        s["ios"]["builds"] = [recovering, newer]
        earlier = operation("public-beta", NOW - DAY)
        earlier["cadence_at"] = NOW - DAY
        state = {"operations": {"public-beta:ios:10": earlier}}
        levels = {"ios": "testflight"}
        store = Store()

        class PartialAttachment:
            def execute(self, action, state, snapshot):
                raise ProviderError("Fanout interrupted after the public group was added")

        with patch("release_train.runner.time.time", return_value=NOW):
            execute_plan(plan_tick(s, state, levels), state, s, store, PartialAttachment())
        state = store.saves[-1]
        recovering.update(public=True, public_complete=False, groups=["public"])
        s["now"] = NOW + HOUR
        reconcile_operations(state, s)

        class CompletedAttachment:
            def execute(self, action, state, snapshot):
                return {}

        plan = plan_tick(s, state, levels)
        self.assertEqual([a["kind"] for a in plan["actions"]], ["attach-beta-groups"])
        with patch("release_train.runner.time.time", return_value=s["now"]):
            execute_plan(plan, state, s, store, CompletedAttachment())
        state = store.saves[-1]
        recovering["public_complete"] = True

        s["now"] = NOW + 13 * HOUR - 1
        self.assertEqual(plan_tick(s, state, levels)["actions"], [])
        s["now"] += 1
        self.assertEqual(
            [a["kind"] for a in plan_tick(s, state, levels)["actions"]],
            ["public-beta"],
        )

    def test_already_public_group_recovery_does_not_consume_release_budget(self):
        for dates in [[], [NOW - HOUR]]:
            with self.subTest(dates=dates):
                s = self.public_snapshot()
                partial = build() | {"groups": ["public"], "public_complete": False}
                s["ios"]["builds"] = [partial, build() | {
                    "id": "11", "number": 11, "public": False,
                }]
                s["ios"]["submissions"] = dates
                self.assertEqual(
                    [a["kind"] for a in plan_tick(s, {}, {"ios": "testflight"})["actions"]],
                    ["attach-beta-groups"] + ([] if dates else ["public-beta"]),
                )

        s["ios"]["submissions"] = []
        s["ios"]["builds"] = s["ios"]["builds"][1:]
        state = {"operations": {"recovered": operation("attach-beta-groups", NOW)}}
        self.assertEqual(
            [a["kind"] for a in plan_tick(s, state, {"ios": "testflight"})["actions"]],
            ["public-beta"],
        )

    def test_approved_beta_spacing_uses_actual_execution_with_variable_delays(self):
        state = {}
        store = Store()
        published = []
        released_at = []
        clock = [NOW]

        class DelayedProvider:
            def execute(self, action, state, snapshot):
                clock[0] += 30
                released_at.append(clock[0])
                return {}

        for number, elapsed, preparation in [(10, 0, 90), (11, 12 * HOUR, 30), (12, DAY, 0)]:
            s = self.public_snapshot()
            s["now"] = NOW + elapsed
            current = build() | {
                "id": str(number), "number": number,
                "public": False, "external": "BETA_APPROVED",
            }
            s["ios"]["builds"] = published + [current]
            clock[0] = s["now"] + preparation
            plan = plan_tick(s, state, {"ios": "testflight"})
            with patch("release_train.runner.time.time", side_effect=lambda: clock[0]):
                execute_plan(plan, state, s, store, DelayedProvider())
            if plan["actions"]:
                current.update(public=True, public_complete=True)
                published.append(current)

        self.assertEqual(released_at, [NOW + 120, NOW + DAY + 30])
        self.assertTrue(all(b - a >= 12 * HOUR for a, b in zip(released_at, released_at[1:])))
        for end in released_at:
            self.assertLessEqual(sum(0 <= end - stamp < DAY for stamp in released_at), 2)

    def test_first_public_attachment_records_completion_after_the_mutation(self):
        s = self.public_snapshot()
        state = {"operations": {"prior": operation("public-beta", NOW - DAY)}}
        clock = [NOW]
        store = Store()

        class DelayedAttachment:
            def prepare_action(self, action, snapshot):
                clock[0] += 60

            def execute(self, action, state, snapshot):
                clock[0] += 120
                return {}

        plan = plan_tick(s, state, {"ios": "testflight"})
        with patch("release_train.runner.time.time", side_effect=lambda: clock[0]):
            execute_plan(plan, state, s, store, DelayedAttachment())
        saved = store.saves[-1]
        recovered = saved["operations"]["attach-beta-groups:ios:10"]
        self.assertEqual(recovered.get("cadence_at"), NOW + 180)
        self.assertEqual(store.saves[-2]["operations"]["attach-beta-groups:ios:10"]["status"], "started")
        s["ios"]["builds"] = [build() | {"id": "11", "number": 11, "public": False}]
        for elapsed in [12 * HOUR + 179, 12 * HOUR + 180]:
            with self.subTest(elapsed=elapsed):
                s["now"] = NOW + elapsed
                self.assertEqual(
                    bool(plan_tick(s, saved, {"ios": "testflight"})["actions"]),
                    elapsed == 12 * HOUR + 180,
                )

    def test_completion_clocks_round_up_subsecond_boundaries(self):
        state = {}
        action = {"kind": "public-beta", "platform": "ios", "build": build()}

        class Completed:
            def execute(self, action, state, snapshot):
                return {}

        with patch("release_train.runner.time.time", return_value=NOW + 0.75):
            execute_plan({"actions": [action]}, state, {"now": NOW}, Store(), Completed())
        self.assertEqual(state["operations"]["public-beta:ios:10"]["cadence_at"], NOW + 1)

    def test_interrupted_publication_uses_first_observed_public_clock(self):
        for kind in ["public-beta", "attach-beta-groups"]:
            for complete in [False, True]:
                with self.subTest(kind=kind, complete=complete):
                    s = self.public_snapshot()
                    first = s["ios"]["builds"][0]
                    action = {"kind": kind, "platform": "ios", "build": first}
                    clock = [NOW]
                    store = Store()

                    class Interrupted:
                        def execute(self, action, state, snapshot):
                            clock[0] += 120
                            raise KeyboardInterrupt("process stopped after accepted attachment")

                    with patch("release_train.runner.time.time", side_effect=lambda: clock[0]):
                        with self.assertRaises(KeyboardInterrupt):
                            execute_plan({"actions": [action]}, {}, s, store, Interrupted())
                    saved = store.saves[-1]
                    key = kind + ":ios:10"
                    self.assertEqual(saved["operations"][key]["status"], "started")
                    observed_at = NOW + HOUR + 60
                    first.update(public=True, public_complete=complete, groups=["public"])
                    s["ios"]["builds"].append(build() | {
                        "id": "11", "number": 11, "public": False,
                    })
                    s["now"] = NOW + HOUR
                    s["ios"]["observed_at"] = observed_at
                    reconcile_operations(saved, s)
                    self.assertEqual(saved["operations"][key].get("cadence_at"), observed_at)

                    # Missing audiences remain resumable without restarting this clock.
                    for elapsed in [12 * HOUR - 1, 12 * HOUR]:
                        s["now"] = observed_at + elapsed
                        s["ios"]["observed_at"] = s["now"]
                        reconcile_operations(saved, s)
                        actions = plan_tick(s, saved, {"ios": "testflight"})["actions"]
                        self.assertEqual(
                            [a["kind"] for a in actions],
                            ([] if complete else ["attach-beta-groups"])
                            + (["public-beta"] if elapsed == 12 * HOUR else []),
                        )

    def test_legacy_completed_beta_is_conservatively_observed_once(self):
        s = self.public_snapshot()
        s["ios"]["builds"].insert(0, build())
        s["ios"]["builds"][1].update(id="11", number=11)
        s["ios"]["observed_at"] = NOW + 60
        state = {"operations": {"prior": operation("public-beta", NOW - DAY)}}
        reconcile_operations(state, s)
        self.assertFalse(plan_tick(s, state, {"ios": "testflight"})["actions"])
        for elapsed in [12 * HOUR - 1, 12 * HOUR]:
            s["now"] = NOW + 60 + elapsed
            s["ios"]["observed_at"] = s["now"]
            reconcile_operations(state, s)
            self.assertEqual(
                bool(plan_tick(s, state, {"ios": "testflight"})["actions"]),
                elapsed == 12 * HOUR,
            )

    def test_later_public_observation_advances_an_unconfirmed_recovery_clock(self):
        s = self.public_snapshot()
        first = s["ios"]["builds"][0]
        first["external"] = "BETA_APPROVED"
        s["ios"]["builds"].append(build() | {
            "id": "11", "number": 11, "public": False,
        })
        state = {"operations": {"prior": operation("public-beta", NOW - DAY, "ambiguous")}}
        s["ios"]["observed_at"] = NOW + 60
        reconcile_operations(state, s)
        self.assertEqual(state["operations"]["prior"]["cadence_at"], NOW + 60)

        first.update(public=True, groups=["public"], public_complete=False)
        confirmed_at = NOW + HOUR + 60
        s["ios"]["observed_at"] = confirmed_at
        reconcile_operations(state, s)
        self.assertEqual(state["operations"]["prior"]["cadence_at"], confirmed_at)
        for elapsed in [12 * HOUR - 1, 12 * HOUR]:
            s["now"] = confirmed_at + elapsed
            s["ios"]["observed_at"] = s["now"]
            reconcile_operations(state, s)
            self.assertEqual(
                [a["kind"] for a in plan_tick(s, state, {"ios": "testflight"})["actions"]],
                ["attach-beta-groups"] + (["public-beta"] if elapsed == 12 * HOUR else []),
            )

    def test_app_store_waits_48_hours_for_provider_state_and_journal(self):
        for source in ["review", "version", "saved", "journal"]:
            for elapsed in [DAY, 2 * DAY - 1, 2 * DAY]:
                with self.subTest(source=source, elapsed=elapsed):
                    s = self.public_snapshot()
                    s["ios"]["builds"][0]["public"] = True
                    s["now"] = NOW + elapsed
                    state = {}
                    if source == "review":
                        s["ios"]["review_submissions"] = [
                            {"attributes": {"state": "COMPLETE", "submittedDate": NOW}}
                        ]
                    elif source == "version":
                        s["ios"]["versions"] = [
                            {"id": "old", "version": "1.0.30", "state": "READY_FOR_SALE", "submitted_at": NOW}
                        ]
                    elif source == "saved":
                        state["app_store_submissions"] = [NOW]
                    else:
                        state["operations"] = {"prior": operation("app-store", NOW, "acknowledged")}
                    self.assertEqual(
                        bool(plan_tick(s, state, {"ios": "app-store"})["actions"]),
                        elapsed >= 2 * DAY,
                    )

    def test_recovered_play_upload_starts_soak_at_first_internal_observation(self):
        s = snapshot()
        s["changes"]["android"] = False
        state = observe(s, {"last_build_started": {"android": NOW - DAY}})
        s["android"]["internal"] = [build()]
        state = observe(s, state)
        for elapsed in [6 * HOUR - 1, 6 * HOUR]:
            s["now"] = NOW + elapsed
            state = observe(s, state)
            actions = plan_tick(s, state, {"android": "production"})["actions"]
            self.assertEqual([a["kind"] for a in actions],
                             ["play-production"] if elapsed == 6 * HOUR else [])

    def test_play_waits_48_hours_for_saved_manual_and_recovered_promotions(self):
        for source in ["saved", "manual", "journal"]:
            for elapsed in [DAY, 2 * DAY - 1, 2 * DAY]:
                with self.subTest(source=source, elapsed=elapsed):
                    s = snapshot()
                    s["changes"]["android"] = False
                    s["android"]["internal"] = [build()]
                    state = {"play_publication": {
                        "version": PLAY_PUBLICATION_VERSION,
                        "highest_production_build": 0,
                        "internal_periods": {"10": {"since": NOW - DAY, "completed": True}},
                    }}
                    if source == "manual":
                        s["android"]["production"] = [{"number": 8, "version": "1.0.30"}]
                        state = observe(s, state)
                    elif source == "saved":
                        state["last_play_promotion"] = NOW
                    else:
                        state["operations"] = {"prior": operation("play-production", NOW, "acknowledged")}
                    s["now"] = NOW + elapsed
                    self.assertEqual(
                        bool(plan_tick(s, state, {"android": "production"})["actions"]),
                        elapsed >= 2 * DAY,
                    )

    def test_store_clearance_and_submission_interval_are_independent(self):
        levels = {"ios": "app-store"}
        for elapsed_hours in [24, 60]:
            with self.subTest(elapsed_hours=elapsed_hours):
                s = self.public_snapshot()
                s["ios"]["builds"][0]["public"] = True
                s["ios"]["review_submissions"] = [
                    {"attributes": {"state": "COMPLETE", "submittedDate": NOW}}
                ]
                previous = {
                    "id": "previous",
                    "version": "1.0.30",
                    "state": "IN_REVIEW",
                }
                s["ios"]["versions"] = [previous]
                s["now"] = NOW + elapsed_hours * HOUR
                state = {}
                for pending in ["IN_REVIEW", "PROCESSING_FOR_DISTRIBUTION"]:
                    previous["state"] = pending
                    self.assertEqual(plan_tick(s, state, levels)["actions"], [])

                previous["state"] = "READY_FOR_DISTRIBUTION"
                s["ios"]["observed_at"] = s["now"]
                state = observe(s, state)
                if elapsed_hours < 48:
                    self.assertEqual(plan_tick(s, state, levels)["actions"], [])
                    s["now"] = NOW + 48 * HOUR - 1
                    self.assertEqual(plan_tick(s, state, levels)["actions"], [])
                    s["now"] += 1
                self.assertEqual(
                    [a["kind"] for a in plan_tick(s, state, levels)["actions"]],
                    ["app-store"],
                )

    def test_legacy_publication_clock_cannot_extend_submission_interval(self):
        s = self.public_snapshot()
        s["ios"]["builds"][0]["public"] = True
        s["ios"]["versions"] = [
            {"id": "previous", "version": "1.0.30", "state": "READY_FOR_SALE"}
        ]
        state = {
            "app_store_submissions": [NOW - 60 * HOUR],
            "highest_app_store_version": "1.0.30",
            "last_app_store_publication": NOW,
        }
        self.assertEqual(
            [a["kind"] for a in plan_tick(s, state, {"ios": "app-store"})["actions"]],
            ["app-store"],
        )

    def test_ios_snapshot_records_when_the_apple_read_completes(self):
        runtime = Runtime.__new__(Runtime)
        runtime.env = {}
        runtime.list_builds = list
        runtime.candidate = lambda: None
        clock = [NOW]

        def apple_read(platform="ios"):
            clock[0] += HOUR + 0.25
            return self.public_snapshot()["ios"]

        runtime.apple_snapshot = apple_read
        runtime.source_ci = lambda sha: True
        with patch("release_train.runner.time.time", side_effect=lambda: clock[0]), patch(
            "release_train.runner.apple_token", return_value="test-token"
        ):
            s = runtime.snapshot({}, {"ios": "app-store", "android": "off"})

        self.assertEqual(s["now"], NOW)
        self.assertEqual(s["ios"].get("observed_at"), NOW + HOUR + 1)

    def test_confirmed_submission_uses_the_write_time_after_a_slow_tick(self):
        s = self.public_snapshot()
        s["ios"]["builds"][0]["public"] = True
        clock = [NOW + HOUR]

        class Apple:
            def submit_store(self, build, versions, acknowledged, *, notes, reviews):
                clock[0] += 60.25
                return "first-version"

        runtime = Runtime.__new__(Runtime)
        runtime.release_bundle = lambda *args: release_train_fakes.release_notes_bundle()
        runtime.apple = Apple()
        runtime.claim = lambda *args: None
        runtime.deploy = lambda *args: None
        levels = {"ios": "app-store"}
        state = {}
        store = Store()
        plan = plan_tick(s, state, levels)
        with patch("release_train.runner.time.time", side_effect=lambda: clock[0]):
            execute_plan(plan, state, s, store, runtime)

        state = store.saves[-1]
        s["ios"]["versions"] = [
            {"id": "first-version", "version": "1.0.31", "state": "READY_FOR_SALE"}
        ]
        s["ios"]["builds"] = [
            build() | {"id": "11", "version": "1.0.32", "number": 11}
        ]
        s["now"] = NOW + HOUR + 60 + 48 * HOUR
        self.assertEqual(plan_tick(s, state, levels)["actions"], [])
        s["now"] += 1
        self.assertEqual(
            [a["kind"] for a in plan_tick(s, state, levels)["actions"]],
            ["app-store"],
        )

    def test_manual_partial_external_submission_does_not_self_block_remaining_groups(self):
        s = self.public_snapshot()
        manual_submitted = NOW - 20 * 60
        s["ios"]["builds"] = [
            build()
            | {
                "id": "1114",
                "number": 1114,
                "version": "1.0.51",
                "public": False,
                "public_complete": False,
                "groups": ["245e738b-b2d3-478e-9786-98511d085990"],
                "external": "WAITING_FOR_BETA_REVIEW",
                "submitted_at": manual_submitted,
            }
        ]
        s["ios"]["submissions"] = [manual_submitted]
        state = {
            "operations": {
                "public-beta:ios:1103": operation("public-beta", NOW - 12 * HOUR)
            }
        }
        plan = plan_tick(s, state, {"ios": "testflight", "android": "off"})
        self.assertEqual(
            [(a["kind"], a["build"]["number"]) for a in plan["actions"]],
            [("attach-beta-groups", 1114)],
        )
        self.assertFalse(
            any("wait twelve hours" in reason for reason in plan["reasons"])
        )

    def test_invalid_partial_build_is_not_repaired_even_with_a_recent_submission(self):
        s = self.public_snapshot()
        submitted = NOW - 20 * 60
        s["ios"]["builds"] = [
            build() | {
                "valid": False,
                "public": False,
                "public_complete": False,
                "groups": ["external-group"],
                "external": "WAITING_FOR_BETA_REVIEW",
                "submitted_at": submitted,
            }
        ]
        s["ios"]["submissions"] = [submitted]
        plan = plan_tick(s, {}, {"ios": "testflight", "android": "off"})
        self.assertNotIn("attach-beta-groups", [a["kind"] for a in plan["actions"]])

    def test_manual_partial_external_submission_still_obeys_prior_public_cadence(self):
        manual_submitted = NOW - 20 * 60
        for label, prior_submissions, prior_public_at in [
            ("within 12h of prior public release", [manual_submitted], NOW - 6 * HOUR),
            (
                "two other submissions in rolling day",
                [NOW - 15 * HOUR, NOW - 14 * HOUR, manual_submitted],
                NOW - 14 * HOUR,
            ),
        ]:
            with self.subTest(label=label):
                s = self.public_snapshot()
                s["ios"]["builds"] = [
                    build()
                    | {
                        "id": "1114",
                        "number": 1114,
                        "version": "1.0.51",
                        "public": False,
                        "public_complete": False,
                        "groups": ["245e738b-b2d3-478e-9786-98511d085990"],
                        "external": "WAITING_FOR_BETA_REVIEW",
                        "submitted_at": manual_submitted,
                    }
                ]
                s["ios"]["submissions"] = prior_submissions
                state = {
                    "operations": {
                        "public-beta:ios:1103": operation("public-beta", prior_public_at)
                    }
                }
                plan = plan_tick(s, state, {"ios": "testflight", "android": "off"})
                self.assertEqual(plan["actions"], [])
                self.assertTrue(
                    any(
                        "1.0.51 (1114)" in reason and "partial external groups" in reason
                        for reason in plan["reasons"]
                    ),
                    plan["reasons"],
                )

    def test_manual_partial_external_submission_consumes_one_public_slot_per_tick(self):
        s = self.public_snapshot()
        first_submitted = NOW - 30 * 60
        second_submitted = NOW - 10 * 60
        s["ios"]["builds"] = [
            build()
            | {
                "id": "1114",
                "number": 1114,
                "version": "1.0.51",
                "public": False,
                "public_complete": False,
                "groups": ["friends-of-rabble"],
                "external": "WAITING_FOR_BETA_REVIEW",
                "submitted_at": first_submitted,
            },
            build()
            | {
                "id": "1115",
                "number": 1115,
                "version": "1.0.51",
                "public": False,
                "public_complete": False,
                "groups": ["friends-of-rabble"],
                "external": "WAITING_FOR_BETA_REVIEW",
                "submitted_at": second_submitted,
            },
        ]
        s["ios"]["submissions"] = [first_submitted, second_submitted]
        state = {
            "operations": {
                "public-beta:ios:1103": operation("public-beta", NOW - 13 * HOUR)
            }
        }
        plan = plan_tick(s, state, {"ios": "testflight", "android": "off"})
        # The other recent submission still blocks both from exceeding 12h spacing.
        self.assertEqual(plan["actions"], [])
        # When only one submission is recent and the older one is >12h ago, only one attaches.
        s["ios"]["builds"][0]["submitted_at"] = NOW - 13 * HOUR
        s["ios"]["submissions"] = [NOW - 13 * HOUR, second_submitted]
        plan = plan_tick(s, state, {"ios": "testflight", "android": "off"})
        self.assertEqual(
            [(a["kind"], a["build"]["number"]) for a in plan["actions"]],
            [("attach-beta-groups", 1115)],
        )
