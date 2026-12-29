"""Tests for mobile/scripts/repair_testflight_groups.py."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "mobile/scripts"))

import repair_testflight_groups
from release_train.providers import APP_ID, Apple, ProviderError

GROUPS = {
    "g1": {"name": "OpenVineTesters", "isInternalGroup": False},
    "g2": {"name": "VIP Testers", "isInternalGroup": False},
    "g3": {"name": "Testflight Expansion from Waitlist", "isInternalGroup": False},
    "g4": {"name": "friends-of-rabble", "isInternalGroup": False},
}


class FakeAppStore:
    def __init__(
        self,
        *,
        attached=("g4",),
        external="WAITING_FOR_BETA_REVIEW",
        auto_notify=True,
        processing="VALID",
        expired=False,
        groups=None,
        drop_write=False,
        extra_builds=(),
        omit_inline_beta_groups=False,
    ):
        self.attached = set(attached)
        self.external = external
        self.auto_notify = auto_notify
        self.processing = processing
        self.expired = expired
        self.groups = dict(GROUPS if groups is None else groups)
        self.drop_write = drop_write
        self.extra_builds = list(extra_builds)
        self.omit_inline_beta_groups = omit_inline_beta_groups
        self.calls = []

    def _build_resource(
        self,
        *,
        bid="build-1114",
        number="1114",
        version="1.0.51",
        attached=None,
        external=None,
        auto_notify=None,
        processing=None,
        expired=None,
    ):
        attached = self.attached if attached is None else set(attached)
        external = self.external if external is None else external
        auto_notify = self.auto_notify if auto_notify is None else auto_notify
        processing = self.processing if processing is None else processing
        expired = self.expired if expired is None else expired
        pre_id = f"pre-{bid}"
        detail_id = f"detail-{bid}"
        rel = {
            "preReleaseVersion": {"data": {"type": "preReleaseVersions", "id": pre_id}},
            "buildBetaDetail": {"data": {"type": "buildBetaDetails", "id": detail_id}},
        }
        if not self.omit_inline_beta_groups:
            rel["betaGroups"] = {
                "data": [{"type": "betaGroups", "id": gid} for gid in sorted(attached)]
            }
        item = {
            "id": bid,
            "attributes": {
                "version": number,
                "processingState": processing,
                "expired": expired,
            },
            "relationships": rel,
        }
        included = [
            {"type": "preReleaseVersions", "id": pre_id, "attributes": {"version": version}},
            {
                "type": "buildBetaDetails",
                "id": detail_id,
                "attributes": {
                    "externalBuildState": external,
                    "autoNotifyEnabled": auto_notify,
                },
            },
        ]
        return item, included

    def request(self, method, url, headers=None, body=None):
        path = url.split("/v1", 1)[1]
        self.calls.append((method, path, body))
        if method == "GET" and path.startswith(f"/apps/{APP_ID}/betaGroups"):
            return {
                "data": [
                    {"id": gid, "attributes": attrs}
                    for gid, attrs in self.groups.items()
                ]
            }
        if method == "GET" and "/relationships/builds" in path:
            gid = path.split("/betaGroups/", 1)[1].split("/", 1)[0]
            build_ids = []
            if gid in self.attached:
                build_ids.append("build-1114")
            for extra in self.extra_builds:
                if gid in set(extra.get("attached", ())):
                    build_ids.append(extra["bid"])
            return {"data": [{"type": "builds", "id": bid} for bid in build_ids]}
        if method == "GET" and path.startswith("/builds/build-1114?"):
            item, included = self._build_resource()
            return {"data": item, "included": included}
        if method == "GET" and path.startswith("/builds?"):
            primary_item, primary_inc = self._build_resource()
            items = [primary_item]
            included = list(primary_inc)
            for extra in self.extra_builds:
                e_item, e_inc = self._build_resource(**extra)
                items.append(e_item)
                included.extend(e_inc)
            return {"data": items, "included": included}
        if method == "POST" and path.endswith("/relationships/builds"):
            gid = path.split("/betaGroups/", 1)[1].split("/", 1)[0]
            if not self.drop_write:
                self.attached.add(gid)
            return {}
        if method == "PATCH" and path == "/buildBetaDetails/detail-build-1114":
            if not self.drop_write:
                self.auto_notify = bool(body["data"]["attributes"]["autoNotifyEnabled"])
            return {"data": {"id": "detail-build-1114"}}
        raise AssertionError(f"Unexpected request: {method} {path}")


class RepairTestFlightGroupsTest(unittest.TestCase):
    def test_dry_run_is_strictly_read_only_and_reports_missing_groups(self):
        fake = FakeAppStore(attached=("g4",), auto_notify=False)
        apple = Apple("token", "g1", request=fake.request)
        output = "\n".join(
            repair_testflight_groups.repair_groups(
                apple, platform="ios", apply=False, target_ids=list(GROUPS)
            )
        )
        self.assertEqual({m for m, _, _ in fake.calls}, {"GET"})
        self.assertIn(
            "Missing external groups (3): OpenVineTesters, VIP Testers, Testflight Expansion from Waitlist",
            output,
        )
        self.assertIn("Dry run: would enable autoNotifyEnabled", output)
        self.assertIn("--platform ios --build 1114 --version 1.0.51 --apply", output)

    def test_apply_attaches_only_missing_groups_without_resubmitting_and_verifies_by_id(self):
        fake = FakeAppStore(attached=("g4",), auto_notify=False, omit_inline_beta_groups=True)
        apple = Apple("token", "g1", request=fake.request)
        output = "\n".join(
            repair_testflight_groups.repair_groups(
                apple, platform="ios", build_number="1114", apply=True, target_ids=list(GROUPS)
            )
        )
        writes = [(m, p) for m, p, _ in fake.calls if m != "GET"]
        self.assertEqual(
            writes,
            [
                ("PATCH", "/buildBetaDetails/detail-build-1114"),
                ("POST", "/betaGroups/g1/relationships/builds"),
                ("POST", "/betaGroups/g2/relationships/builds"),
                ("POST", "/betaGroups/g3/relationships/builds"),
            ],
        )
        self.assertFalse(any("betaAppReviewSubmissions" in p for _, p, _ in fake.calls))
        self.assertTrue(
            any(m == "GET" and p.startswith("/builds/build-1114?") for m, p, _ in fake.calls)
        )
        self.assertEqual(fake.attached, set(GROUPS))
        self.assertTrue(fake.auto_notify)
        self.assertIn(
            "Verified live: ios 1.0.51 (1114) is attached to all 4 external groups.",
            output,
        )

        fake.calls.clear()
        repair_testflight_groups.repair_groups(
            apple, build_number="1114", apply=True, target_ids=list(GROUPS)
        )
        self.assertEqual({m for m, _, _ in fake.calls}, {"GET"})

    def test_complete_newest_build_does_not_select_an_older_unattached_build(self):
        fake = FakeAppStore(
            attached=tuple(GROUPS),
            external="IN_BETA_TESTING",
            extra_builds=[{"bid": "older", "number": "1113", "attached": ()}],
        )
        apple = Apple("token", "g1", request=fake.request)
        preview = repair_testflight_groups.repair_groups(apple, target_ids=list(GROUPS))
        self.assertIn("(1114)", preview[0])
        self.assertIn("nothing to change", preview[-1])
        self.assertEqual({m for m, _, _ in fake.calls}, {"GET"})

    def test_apply_requires_a_number_before_any_store_call(self):
        fake = FakeAppStore()
        apple = Apple("token", "g1", request=fake.request)
        with self.assertRaisesRegex(ProviderError, "--build"):
            repair_testflight_groups.repair_groups(apple, apply=True, target_ids=list(GROUPS))
        self.assertEqual(fake.calls, [])

    def test_no_first_distribution_or_notification_without_a_target_group(self):
        fake = FakeAppStore(attached=(), auto_notify=False)
        apple = Apple("token", "g1", request=fake.request)
        with self.assertRaisesRegex(ProviderError, "no configured external group"):
            repair_testflight_groups.repair_groups(
                apple, build_number="1114", apply=True, target_ids=list(GROUPS)
            )
        self.assertEqual({m for m, _, _ in fake.calls}, {"GET"})

    def test_mismatched_or_incomplete_lookup_fails_before_any_write(self):
        for case in ("wrong number", "wrong version", "more pages"):
            with self.subTest(case=case):
                fake = FakeAppStore()

                def request(method, url, headers, body):
                    page = fake.request(method, url, headers, body)
                    if method == "GET" and "/builds?" in url and case == "more pages":
                        page["links"] = {"next": "another-page"}
                    return page

                apple = Apple("token", "g1", request=request)
                with self.assertRaisesRegex(ProviderError, "unique"):
                    repair_testflight_groups.repair_groups(
                        apple,
                        build_number="1115" if case == "wrong number" else "1114",
                        marketing_version="1.0.52" if case == "wrong version" else "1.0.51",
                        apply=True,
                        target_ids=list(GROUPS),
                    )
                self.assertEqual({m for m, _, _ in fake.calls}, {"GET"})

    def test_post_write_verification_must_read_the_same_build_id(self):
        fake = FakeAppStore()

        def request(method, url, headers, body):
            page = fake.request(method, url, headers, body)
            if method == "GET" and "/builds/build-1114?" in url:
                page["data"]["id"] = "other-build"
            return page

        apple = Apple("token", "g1", request=request)
        with self.assertRaisesRegex(ProviderError, "Could not verify build"):
            repair_testflight_groups.repair_groups(
                apple, build_number="1114", apply=True, target_ids=list(GROUPS)
            )

    def test_apply_auto_notify_only_does_not_post_groups_or_log_zero_attached(self):
        fake = FakeAppStore(attached=tuple(GROUPS), auto_notify=False)
        apple = Apple("token", "g1", request=fake.request)
        output = "\n".join(
            repair_testflight_groups.repair_groups(
                apple, platform="ios", build_number="1114", apply=True, target_ids=list(GROUPS)
            )
        )
        writes = [(m, p) for m, p, _ in fake.calls if m != "GET"]
        self.assertEqual(writes, [("PATCH", "/buildBetaDetails/detail-build-1114")])
        self.assertNotIn("Attached 0", output)
        self.assertIn("Enabled autoNotifyEnabled", output)
        self.assertTrue(fake.auto_notify)

    def test_apply_is_noop_when_all_groups_and_auto_notify_are_already_set(self):
        fake = FakeAppStore(attached=tuple(GROUPS), auto_notify=True)
        apple = Apple("token", "g1", request=fake.request)
        output = "\n".join(
            repair_testflight_groups.repair_groups(
                apple, platform="ios", build_number="1114", apply=True, target_ids=list(GROUPS)
            )
        )
        self.assertEqual({m for m, _, _ in fake.calls}, {"GET"})
        self.assertIn("nothing to change", output)

    def test_refuses_ambiguous_build_number_matches(self):
        fake = FakeAppStore(
            attached=("g4",),
            extra_builds=[
                {"bid": "build-1114-old", "number": "1114", "version": "1.0.50", "attached": ("g1",)}
            ],
        )
        apple = Apple("token", "g1", request=fake.request)
        with self.assertRaisesRegex(ProviderError, "Multiple ios builds match build number 1114"):
            repair_testflight_groups.repair_groups(
                apple, platform="ios", build_number="1114", apply=True, target_ids=list(GROUPS)
            )
        self.assertEqual({m for m, _, _ in fake.calls}, {"GET"})

    def test_refuses_internal_missing_duplicate_or_empty_target_groups(self):
        internal = dict(GROUPS)
        internal["g2"] = {"name": "Divine Internal", "isInternalGroup": True}
        for target_ids, groups, pattern in [
            (list(GROUPS), internal, "internal"),
            (["g1", "unknown-group"], GROUPS, "not found"),
            (["g1", "g1"], GROUPS, "duplicates"),
            ([], GROUPS, "non-empty"),
        ]:
            with self.subTest(target_ids=target_ids, pattern=pattern):
                fake = FakeAppStore(groups=groups)
                apple = Apple("token", "g1", request=fake.request)
                with self.assertRaisesRegex(ProviderError, pattern):
                    repair_testflight_groups.repair_groups(
                        apple, platform="ios", build_number="1114", apply=True, target_ids=target_ids
                    )
                self.assertEqual({m for m, _, _ in fake.calls}, {"GET"} if fake.calls else set())

    def test_refuses_unsubmitted_rejected_or_invalid_builds(self):
        for state, extra in [
            ("READY_FOR_BETA_SUBMISSION", {}),
            ("BETA_REJECTED", {}),
            ("PROCESSING", {"processing": "PROCESSING"}),
            ("WAITING_FOR_BETA_REVIEW", {"expired": True}),
        ]:
            with self.subTest(state=state, extra=extra):
                fake = FakeAppStore(external=state, **extra)
                apple = Apple("token", "g1", request=fake.request)
                with self.assertRaises(ProviderError):
                    repair_testflight_groups.repair_groups(
                        apple,
                        platform="ios",
                        build_number="1114",
                        apply=True,
                        target_ids=list(GROUPS),
                    )
                self.assertEqual({m for m, _, _ in fake.calls}, {"GET"})

    def test_fails_closed_if_post_write_verification_sees_missing_groups(self):
        fake = FakeAppStore(attached=("g4",), drop_write=True)
        apple = Apple("token", "g1", request=fake.request)
        with self.assertRaisesRegex(ProviderError, "Post-write verification failed"):
            repair_testflight_groups.repair_groups(
                apple, platform="ios", build_number="1114", apply=True, target_ids=list(GROUPS)
            )

    def test_apple_snapshot_records_build_submitted_at(self):
        from release_train.runner import Runtime

        def request(method, url, headers=None, body=None):
            path = url.split("/v1", 1)[1]
            if path == "/betaGroups/g1":
                return {
                    "data": {
                        "id": "g1",
                        "attributes": {
                            "isInternalGroup": False,
                            "publicLinkEnabled": True,
                            "publicLink": "https://testflight.apple.com/join/abc",
                        },
                    }
                }
            if path == "/betaGroups/g1/builds":
                return {"data": []}
            if path.startswith("/builds?"):
                return {
                    "data": [
                        {
                            "id": "b1114",
                            "attributes": {
                                "version": "1114",
                                "processingState": "VALID",
                                "expired": False,
                            },
                            "relationships": {
                                "preReleaseVersion": {
                                    "data": {"type": "preReleaseVersions", "id": "p51"}
                                },
                                "buildBetaDetail": {
                                    "data": {"type": "buildBetaDetails", "id": "d1114"}
                                },
                                "betaAppReviewSubmission": {
                                    "data": {
                                        "type": "betaAppReviewSubmissions",
                                        "id": "r1114",
                                    }
                                },
                            },
                        }
                    ],
                    "included": [
                        {
                            "type": "preReleaseVersions",
                            "id": "p51",
                            "attributes": {"version": "1.0.51"},
                        },
                        {
                            "type": "buildBetaDetails",
                            "id": "d1114",
                            "attributes": {
                                "internalBuildState": "IN_BETA_TESTING",
                                "externalBuildState": "WAITING_FOR_BETA_REVIEW",
                            },
                        },
                        {
                            "type": "betaAppReviewSubmissions",
                            "id": "r1114",
                            "attributes": {
                                "betaReviewState": "WAITING_FOR_REVIEW",
                                "submittedDate": "2026-12-28T16:13:31-08:00",
                            },
                        },
                    ],
                }
            if path.endswith("/betaAppReviewDetail"):
                return {"data": {"attributes": {}}}
            return {"data": []}

        runtime = Runtime.__new__(Runtime)
        runtime.apple = Apple("token", "g1", request=request)
        runtime.apple.groups = ["g1"]
        runtime.identity = lambda platform, number, version, allow_historical=True: {
            "number": number,
            "version": version,
            "sha": "a" * 40,
        }
        snap = runtime.apple_snapshot("ios")
        self.assertEqual(len(snap["submissions"]), 1)
        self.assertEqual(snap["builds"][0]["submitted_at"], snap["submissions"][0])


if __name__ == "__main__":
    unittest.main()
