"""Release-train stalls: finish half-done submissions, and never stay stuck quietly."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "mobile/scripts"))

from release_train.coordinator import DAY, HOUR, plan_tick, resolve_store_submission_target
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
        [{"id": "v", "version": version, "state": "READY_FOR_REVIEW", "build_id": build_id}],
        [{
            "id": "rs",
            "attributes": {"state": "UNRESOLVED_ISSUES", "submittedDate": NOW - 30 * DAY},
            "items": [{"id": "item", "state": "READY_FOR_REVIEW", "version_id": "v"}],
        }],
    )


class HalfFinishedSubmissionTest(unittest.TestCase):
    def test_newer_build_takes_over_the_half_finished_version(self):
        versions, reviews = half_finished()
        plan = plan_tick(
            snapshot(build(1087, "1.0.47", public=True), versions=versions, reviews=reviews),
            {}, MAC_ONLY,
        )
        self.assertEqual(
            [(a["kind"], a["build"]["number"]) for a in plan["actions"]], [("app-store", 1087)]
        )
        self.assertNotIn("store_ownership_blockers", plan)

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
        self.assertEqual(plan["store_ownership_blockers"][0]["key"], "macos-review-info")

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
        self.assertEqual(title, "fix(macos): Mac App Store has had no new release for 5 days")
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
            "name": "Mac App Store", "live": None, "newest": "1.0.47 (1087)", "days": 5, "now": now,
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
            "platform": "macos", "key": "macos-review-info", "kind": "review-info", "reason": "r",
        }
        self.audit(snapshot(), store_ownership_blockers=[blocker])
        self.audit(snapshot())
        self.assertEqual(self.gh.issues[1]["state"], "closed")
        self.audit(snapshot(), store_ownership_blockers=[blocker])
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
