"""Tests for mobile/scripts/repair_testflight_groups.py."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "mobile/scripts"))

import repair_testflight_groups
from release_train.providers import Apple, ProviderError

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
    ):
        self.attached = set(attached)
        self.external = external
        self.auto_notify = auto_notify
        self.processing = processing
        self.expired = expired
        self.groups = dict(GROUPS if groups is None else groups)
        self.drop_write = drop_write
        self.calls = []

    def request(self, method, url, headers=None, body=None):
        path = url.split("/v1", 1)[1]
        self.calls.append((method, path, body))
        if method == "GET" and path.startswith("/betaGroups/"):
            gid = path.split("/betaGroups/", 1)[1]
            return {"data": {"id": gid, "attributes": self.groups[gid]}}
        if method == "GET" and path.startswith("/builds?"):
            return {
                "data": [
                    {
                        "id": "build-1114",
                        "attributes": {
                            "version": "1114",
                            "processingState": self.processing,
                            "expired": self.expired,
                        },
                        "relationships": {
                            "preReleaseVersion": {
                                "data": {"type": "preReleaseVersions", "id": "pre-51"}
                            },
                            "buildBetaDetail": {
                                "data": {"type": "buildBetaDetails", "id": "detail-1114"}
                            },
                            "betaGroups": {
                                "data": [
                                    {"type": "betaGroups", "id": gid}
                                    for gid in sorted(self.attached)
                                ]
                            },
                        },
                    }
                ],
                "included": [
                    {
                        "type": "preReleaseVersions",
                        "id": "pre-51",
                        "attributes": {"version": "1.0.51"},
                    },
                    {
                        "type": "buildBetaDetails",
                        "id": "detail-1114",
                        "attributes": {
                            "externalBuildState": self.external,
                            "autoNotifyEnabled": self.auto_notify,
                        },
                    },
                    *[
                        {
                            "type": "betaGroups",
                            "id": gid,
                            "attributes": self.groups[gid],
                        }
                        for gid in sorted(self.attached)
                        if gid in self.groups
                    ],
                ],
            }
        if method == "POST" and path.endswith("/relationships/builds"):
            gid = path.split("/betaGroups/", 1)[1].split("/", 1)[0]
            if not self.drop_write:
                self.attached.add(gid)
            return {}
        if method == "PATCH" and path == "/buildBetaDetails/detail-1114":
            if not self.drop_write:
                self.auto_notify = bool(body["data"]["attributes"]["autoNotifyEnabled"])
            return {"data": {"id": "detail-1114"}}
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
        self.assertIn("Missing external groups (3): OpenVineTesters, VIP Testers, Testflight Expansion from Waitlist", output)
        self.assertIn("Dry run: would enable autoNotifyEnabled", output)

    def test_apply_attaches_only_missing_groups_without_resubmitting_and_verifies(self):
        fake = FakeAppStore(attached=("g4",), auto_notify=False)
        apple = Apple("token", "g1", request=fake.request)
        output = "\n".join(
            repair_testflight_groups.repair_groups(
                apple, platform="ios", apply=True, target_ids=list(GROUPS)
            )
        )
        writes = [(m, p) for m, p, _ in fake.calls if m != "GET"]
        self.assertEqual(
            writes,
            [
                ("PATCH", "/buildBetaDetails/detail-1114"),
                ("POST", "/betaGroups/g1/relationships/builds"),
                ("POST", "/betaGroups/g2/relationships/builds"),
                ("POST", "/betaGroups/g3/relationships/builds"),
            ],
        )
        self.assertFalse(any("betaAppReviewSubmissions" in p for _, p, _ in fake.calls))
        self.assertEqual(fake.attached, set(GROUPS))
        self.assertTrue(fake.auto_notify)
        self.assertIn("Verified live: ios 1.0.51 (1114) is attached to all 4 external groups.", output)

    def test_apply_is_noop_when_all_groups_and_auto_notify_are_already_set(self):
        fake = FakeAppStore(attached=tuple(GROUPS), auto_notify=True)
        apple = Apple("token", "g1", request=fake.request)
        output = "\n".join(
            repair_testflight_groups.repair_groups(
                apple, platform="ios", apply=True, target_ids=list(GROUPS)
            )
        )
        self.assertEqual({m for m, _, _ in fake.calls}, {"GET"})
        self.assertIn("nothing to change", output)

    def test_refuses_internal_groups(self):
        groups = dict(GROUPS)
        groups["g2"] = {"name": "Divine Internal", "isInternalGroup": True}
        fake = FakeAppStore(groups=groups)
        apple = Apple("token", "g1", request=fake.request)
        with self.assertRaisesRegex(ProviderError, "internal"):
            repair_testflight_groups.repair_groups(
                apple, platform="ios", apply=True, target_ids=list(GROUPS)
            )
        self.assertEqual({m for m, _, _ in fake.calls}, {"GET"})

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
                apple, platform="ios", apply=True, target_ids=list(GROUPS)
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
