"""Approved Android downloads keep the original candidate identity and bytes."""
import copy
import hashlib
import json
import os
import re
import subprocess
import tempfile
import unittest
import importlib
from pathlib import Path
from unittest.mock import patch

import release_train_fakes
import publish_play_bundle
from release_train.providers import ProviderError
from release_train_fakes import MemoryLedgerStore, release_notes_bundle
from test_publish_github_release import FakeGitHub
from release_train.coordinator import plan_tick
from release_train.runner import execute_plan, reconcile_operations

ROOT = Path(__file__).resolve().parents[3]
SOURCE = "a" * 40
APK_NAMES = ("app-arm64-v8a-release.apk", "app-armeabi-v7a-release.apk")


class OriginalDownloadsTest(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        previous = Path.cwd()
        os.chdir(self.directory.name)
        self.addCleanup(os.chdir, previous)
        Path("build/shorebird").mkdir(parents=True)
        Path("build/shorebird/android_release.env").write_text(
            "SHOREBIRD_BUILD_NAME=1.0.1\nSHOREBIRD_BUILD_NUMBER=123\n"
            "SHOREBIRD_RELEASE_VERSION=1.0.1+123\nRELEASE_SOURCE_SHA=" + SOURCE + "\n")
        aab = Path("build/app/outputs/bundle/release")
        aab.mkdir(parents=True)
        release_train_fakes.write_android_bundle(aab / "app.aab")
        self.apk_root = Path("build/app/outputs/apk/release")
        self.apk_root.mkdir(parents=True)
        for name in APK_NAMES:
            (self.apk_root / name).write_bytes(name.encode())
        self.ledger = MemoryLedgerStore()
        self.env = {"CM_BUILD_ID": "original-native-build", "RELEASE_TRAIN_SCHEDULED": "true",
                    "RELEASE_NOTES_BUNDLE": json.dumps(release_notes_bundle("android", SOURCE))}
        self.uploads = []
        outer = self

        class Play:
            def upload(self, path, number, digest, *, notes, allow_console_review=False):
                outer.uploads.append(number)

        self.play = Play()
        mocked = patch.object(publish_play_bundle.subprocess, "check_output", return_value=SOURCE)
        mocked.start()
        self.addCleanup(mocked.stop)

    def publish(self):
        publish_play_bundle.publish_bundle(self.env, ledger=self.ledger, play=self.play)

    def test_retains_both_original_apk_hashes_and_source_bound_notes_before_upload(self):
        self.publish()
        record = self.ledger.files.get("artifacts/android-downloads/123.json")
        self.assertIsNotNone(record, "Scheduled candidates need retained direct-download evidence")
        self.assertEqual(record["number"], 123)
        self.assertEqual(record["version"], "1.0.1")
        self.assertEqual(record["sha"], SOURCE)
        self.assertEqual(record["build_id"], "original-native-build")
        self.assertEqual(record["release_notes"], json.loads(self.env["RELEASE_NOTES_BUNDLE"]))
        self.assertEqual(record["apks"], [
            {"name": name, "sha256": hashlib.sha256(name.encode()).hexdigest()}
            for name in APK_NAMES])
        self.assertLess(self.ledger.creates.index("artifacts/android-downloads/123.json"),
                        self.ledger.creates.index("uploads/android/123.json"))
        self.assertEqual(self.uploads, [123])

    def test_scheduled_candidate_missing_one_apk_stops_before_play_upload(self):
        (self.apk_root / APK_NAMES[1]).unlink()
        with self.assertRaisesRegex(ProviderError, "APK"):
            self.publish()
        self.assertEqual(self.uploads, [])

    def test_retry_cannot_replace_original_apk_bytes(self):
        self.publish()
        original = copy.deepcopy(self.ledger.files["artifacts/android-downloads/123.json"])
        (self.apk_root / APK_NAMES[0]).write_bytes(b"rebuilt bytes")
        with self.assertRaisesRegex(ProviderError, "original|different|immutable"):
            self.publish()
        self.assertEqual(self.ledger.files["artifacts/android-downloads/123.json"], original)
        self.assertEqual(self.uploads, [123])

    def test_manual_counter_difference_is_not_retained_as_an_approved_download(self):
        self.env["RELEASE_TRAIN_SCHEDULED"] = "false"
        self.env["PROJECT_BUILD_NUMBER"] = "999"
        self.publish()
        self.assertNotIn("artifacts/android-downloads/123.json", self.ledger.files)
        self.assertEqual(self.uploads, [123])

    def approved_fixture(self):
        self.publish()
        self.assertTrue((ROOT / "mobile/scripts/publish_approved_android.py").exists(),
                        "The approved-candidate publisher is not implemented")
        publisher = importlib.import_module("publish_approved_android")
        manifest = self.ledger.files["artifacts/android-downloads/123.json"]
        manifest_hash = hashlib.sha256(json.dumps(manifest, sort_keys=True,
                                     separators=(",", ":")).encode()).hexdigest()
        self.ledger.files["distributions/approvals/android/123/1-2000000000.json"] = {
            "schema": 2, "number": 123, "version": "1.0.1", "sha": SOURCE,
            "manifest_sha256": manifest_hash, "observed_at": 2000000000,
            "gates": ["source-ci", "retained-apks"], "ci_verified": True}
        self.ledger.files["releases/android/1.0.1+123.json"] = {
            "platform": "android", "release_version": "1.0.1+123",
            "build_source_commit": SOURCE, "patchable": True, "record_hmac": "c" * 64}
        env = {"APPROVED_BUILD_NUMBER": "123", "DISTRIBUTION_ATTEMPT": "1",
               "APPROVAL_OBSERVED_AT": "2000000000",
               "APPROVED_VERSION": "1.0.1", "APPROVED_SOURCE_SHA": SOURCE,
               "CM_BRANCH": "main", "CM_BUILD_ID": "publication-job",
               "CM_REPO_SLUG": "owner/repo", "CM_ENV": str(Path.cwd() / "cm.env")}

        class GitHub(FakeGitHub):
            def latest_tag(self):
                return "1.0.1"

        self.github = GitHub()
        self.provider = {"id": "original-native-build", "status": "finished",
                         "commit": {"hash": SOURCE}, "artifacts": [
            {"name": name, "size_in_bytes": len(name.encode()),
             "short_lived_download_url": "https://api.codemagic.io/signed/" + name}
            for name in APK_NAMES]}

        def cm(method, path):
            self.assertEqual((method, path), ("GET", "/builds/original-native-build"))
            return {"data": self.provider}

        def download(url, path):
            path.write_bytes(path.name.encode())

        self.cm = cm
        self.download = download
        return publisher, env

    def test_approved_publisher_uses_original_apks_and_retained_notes(self):
        publisher, env = self.approved_fixture()
        publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                   download=self.download, now=2000000010)
        self.assertFalse(self.github.record["draft"])
        self.assertFalse(self.github.record["prerelease"])
        self.assertEqual(self.github.commit, SOURCE)
        self.assertEqual({a["name"] for a in self.github.record["assets"]}, set(APK_NAMES))
        self.assertIn("Search for a friend.", self.github.record["body"])
        self.assertIn("Android", self.github.record["body"])
        self.assertNotIn("available on iOS", self.github.record["body"])
        self.assertIn("ANDROID_DISTRIBUTION_VERSION=1.0.1", Path(env["CM_ENV"]).read_text())
        self.assertNotIn("distributions/android/123.json", self.ledger.files)
        with self.assertRaisesRegex(ProviderError, "sign|Zapstore"):
            publisher.record_published(env, self.ledger, self.github)
        Path("build/distribution/zapstore-succeeded").write_text("1.0.1\npublication-job\n")
        publisher.record_published(env, self.ledger, self.github)
        receipt = self.ledger.files["distributions/android/123.json"]
        self.assertEqual(receipt["sha"], SOURCE)
        self.assertEqual(receipt["number"], 123)
        self.assertEqual(receipt["version"], "1.0.1")
        self.assertEqual(receipt["apks"], self.ledger.files["artifacts/android-downloads/123.json"]["apks"])

    def test_changed_download_stops_before_github_or_signing_identity_is_written(self):
        publisher, env = self.approved_fixture()
        def changed(url, path):
            path.write_bytes(b"different bytes")
        with self.assertRaisesRegex(ProviderError, "digest|hash"):
            publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                       download=changed, now=2000000010)
        self.assertIsNone(self.github.record)
        self.assertFalse(Path(env["CM_ENV"]).exists())

    def test_incomplete_stale_or_conflicting_approval_cannot_publish(self):
        publisher, env = self.approved_fixture()
        original = copy.deepcopy(self.ledger.files["distributions/approvals/android/123/1-2000000000.json"])
        for field, value in [("gates", ["source-ci"]), ("schema", 1), ("sha", "b" * 40),
                             ("ci_verified", False), ("manifest_sha256", "0" * 64),
                             ("observed_at", 1999990000)]:
            with self.subTest(field=field):
                self.ledger.files["distributions/approvals/android/123/1-2000000000.json"] = {**original, field: value}
                with self.assertRaises(ProviderError):
                    publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                               download=self.download, now=2000000010)
                self.assertIsNone(self.github.record)

    def test_original_native_provider_source_must_match(self):
        publisher, env = self.approved_fixture()
        self.provider["commit"]["hash"] = "b" * 40
        with self.assertRaisesRegex(ProviderError, "source|identity"):
            publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                       download=self.download, now=2000000010)
        self.assertIsNone(self.github.record)

    def test_repeated_publication_preserves_assets_and_requires_verified_receipt(self):
        publisher, env = self.approved_fixture()
        publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                   download=self.download, now=2000000010)
        self.github.calls.clear()
        publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                   download=self.download, now=2000000010)
        self.assertNotIn("upload", [c[0] for c in self.github.calls])
        Path("build/distribution/zapstore-succeeded").write_text("1.0.1\npublication-job\n")
        self.github.record["assets"][0]["digest"] = "sha256:" + "0" * 64
        with self.assertRaises(ProviderError):
            publisher.record_published(env, self.ledger, self.github)
        self.assertNotIn("distributions/android/123.json", self.ledger.files)

    def test_zapstore_retry_uses_verified_github_assets_after_native_artifacts_expire(self):
        publisher, env = self.approved_fixture()
        publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                   download=self.download, now=2000000010)
        self.github.calls.clear()
        def unavailable(method, path):
            raise ProviderError("Original Codemagic artifacts expired")
        publisher.publish_approved(env, self.ledger, unavailable, self.github,
                                   download=self.download, now=2000000010)
        self.assertEqual(self.github.calls, [])
        self.assertIn("ANDROID_DISTRIBUTION_VERSION=1.0.1", Path(env["CM_ENV"]).read_text())

    def test_release_asks_older_apps_to_update_only_when_it_satisfies_the_minimum(self):
        for minimum, marker in ((None, False), ("1.0.1", True), ("1.0.2", False)):
            publisher, env = self.approved_fixture()
            with self.subTest(minimum=minimum), \
                    patch.object(publisher, "minimum_version", return_value=minimum):
                publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                           download=self.download, now=2000000010)
                self.assertFalse(self.github.record["draft"])
                self.assertEqual("<!-- minimum_version: 1.0.1 -->" in self.github.record["body"],
                                 marker)

    def test_marker_changed_since_publication_does_not_stop_the_signing_receipt(self):
        publisher, env = self.approved_fixture()
        publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                   download=self.download, now=2000000010)
        published = self.github.record["body"]
        Path("build/distribution/zapstore-succeeded").write_text("1.0.1\npublication-job\n")
        with patch.object(publisher, "minimum_version", return_value="1.0.1"):
            publisher.record_published(env, self.ledger, self.github)
        self.assertIn("distributions/android/123.json", self.ledger.files)
        self.assertEqual(self.github.record["body"], published)

    def test_existing_stable_release_notes_are_not_overwritten(self):
        publisher, env = self.approved_fixture()
        publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                   download=self.download, now=2000000010)
        self.github.record["body"] = "Previously reviewed release notes"
        self.github.calls.clear()
        with self.assertRaises(ProviderError):
            publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                       download=self.download, now=2000000010)
        self.assertEqual(self.github.calls, [])
        self.assertEqual(self.github.record["body"], "Previously reviewed release notes")

    def test_conflicting_draft_or_unexpected_apk_never_reaches_stable_publication(self):
        for conflict in ("notes", "draft-apk", "stable-apk"):
            publisher, env = self.approved_fixture()
            publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                       download=self.download, now=2000000010)
            self.github.record["draft"] = conflict != "stable-apk"
            if conflict == "notes":
                self.github.record["body"] = "Different reviewed draft notes"
            else:
                self.github.record["assets"].append({"name": "alternate-arm64-release.apk",
                                                     "digest": "sha256:" + "d" * 64})
            self.github.calls.clear()
            with self.subTest(conflict=conflict), self.assertRaises(ProviderError):
                publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                           download=self.download, now=2000000010)
            self.assertEqual(self.github.calls, [])

    def test_matching_partial_draft_resumes_without_replacing_its_original_asset(self):
        publisher, env = self.approved_fixture()
        publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                   download=self.download, now=2000000010)
        self.github.record["draft"] = True
        self.github.record["assets"] = self.github.record["assets"][:1]
        original = copy.deepcopy(self.github.record["assets"][0])
        self.github.calls.clear()
        publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                   download=self.download, now=2000000010)
        self.assertFalse(self.github.record["draft"])
        self.assertEqual(self.github.record["assets"][0], original)
        self.assertEqual(len(self.github.record["assets"]), 2)

    def test_release_appearing_during_download_is_not_overwritten(self):
        publisher, env = self.approved_fixture()
        def concurrent(url, path):
            self.download(url, path)
            self.github.commit = SOURCE
            self.github.record = {"draft": False, "prerelease": False,
                "body": "Independently published notes", "assets": [], "target_commitish": SOURCE}
        with self.assertRaises((ProviderError, ValueError)):
            publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                       download=concurrent, now=2000000010)
        self.assertEqual(self.github.calls, [])
        self.assertEqual(self.github.record["body"], "Independently published notes")

    def test_release_promoted_during_upload_keeps_its_independent_notes(self):
        publisher, env = self.approved_fixture()
        original = self.github.upload
        def concurrent(tag, paths):
            original(tag, paths)
            self.github.record.update(draft=False, body="Independently published notes")
        self.github.upload = concurrent
        with self.assertRaises((ProviderError, ValueError)):
            publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                       download=self.download, now=2000000010)
        self.assertEqual(self.github.record["body"], "Independently published notes")
        self.assertNotIn("edit", [c[0] for c in self.github.calls])

    def test_signed_artifact_urls_require_the_provider_origin(self):
        publisher, env = self.approved_fixture()
        for url in ("http://api.codemagic.io/file", "https://other.invalid/file",
                    "https://user:secret@api.codemagic.io/file"):
            self.provider["artifacts"][0]["short_lived_download_url"] = url
            with self.subTest(url=url), self.assertRaises(ProviderError):
                publisher.publish_approved(env, self.ledger, self.cm, self.github,
                                           download=self.download, now=2000000010)
            self.assertIsNone(self.github.record)

    def test_no_manual_workflow_inputs_preserves_legacy_publication(self):
        self.assertTrue((ROOT / "mobile/scripts/publish_approved_android.py").exists(),
                        "The approved-candidate publisher is not implemented")
        publisher = importlib.import_module("publish_approved_android")
        self.assertIsNone(publisher.publish_approved({}, self.ledger, None, None))
        self.assertIsNone(publisher.record_published({}, self.ledger, None))

    def test_runtime_observes_verified_original_evidence_and_dispatches_only_signing_job(self):
        from release_train.runner import Runtime
        publisher, _ = self.approved_fixture()
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger
        runtime.env = {"PROVENANCE_TOKEN": "private-synthetic-token",
                       "PUBLIC_PEOPLE_LIST_POLICY": "[]"}
        runtime.source_ci = lambda sha: sha == SOURCE
        snap = rejected_play_snapshot()
        snap["cm"] = [{"id": "original-native-build", "platform": "android", "status": "finished"}]
        runtime.collect_distribution(snap, {})
        evidence = snap["distribution"]["downloads"][0]
        self.assertEqual((evidence["number"], evidence["version"], evidence["sha"]), (123, "1.0.1", SOURCE))
        self.assertTrue(evidence["ci_verified"])
        self.assertTrue(evidence["build_finished"])
        self.assertIsInstance(evidence["recorded_at"], int)
        plan = plan_tick(snap, {}, {"ios": "off", "android": "production"})
        action = plan["actions"][0]
        calls = []
        def cm(method, path, body=None):
            calls.append((method, path, body))
            return {"data": {"id": "signing-job"}}
        runtime.cm = cm
        with patch("release_train.setup.configure_build_credentials"):
            runtime.prepare_action(action, snap)
        result = runtime.execute(action, {}, snap)
        self.assertEqual(result, {"build_id": "signing-job"})
        self.assertEqual(len(calls), 1)
        method, path, payload = calls[0]
        self.assertEqual(method, "POST")
        self.assertEqual(payload["workflow_id"], "zapstore-publish")
        self.assertEqual(payload["branch"], "main")
        variables = payload["environment"]["variables"]
        self.assertEqual(variables["APPROVED_BUILD_NUMBER"], "123")
        self.assertEqual(variables["APPROVED_SOURCE_SHA"], SOURCE)
        self.assertEqual(variables["APPROVED_VERSION"], "1.0.1")
        self.assertNotIn("private-synthetic-token", json.dumps(payload))
        self.assertEqual(payload["labels"], ["release-distribution:android:123:" + SOURCE + ":1"])

    def test_one_incomplete_candidate_does_not_hide_the_others(self):
        from release_train.runner import Runtime
        self.approved_fixture()
        # A later build died after retaining APKs: before allocation/provenance (130),
        # before completed provenance (131), or before the signed AAB record (132).
        base = self.ledger.files["artifacts/android-downloads/123.json"]
        self.ledger.files["artifacts/android-downloads/130.json"] = copy.deepcopy(base) | {"number": 130}
        self.ledger.files["allocations/builds/android/131.json"] = {
            "version": "1.0.2", "number": 131, "source_sha": "b" * 40,
            "reservation_key": "scheduled/android/" + "b" * 40}
        self.ledger.files["artifacts/android-downloads/131.json"] = copy.deepcopy(base) | {
            "number": 131, "version": "1.0.2", "sha": "b" * 40}
        self.ledger.files["releases/android/1.0.3+132.json"] = {
            "platform": "android", "release_version": "1.0.3+132",
            "build_source_commit": "c" * 40, "patchable": True, "record_hmac": "d" * 64}
        self.ledger.files["artifacts/android-downloads/132.json"] = copy.deepcopy(base) | {
            "number": 132, "version": "1.0.3", "sha": "c" * 40,
            "release_notes": release_notes_bundle("android", "c" * 40)}
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger
        runtime.source_ci = lambda sha: True
        snap = approved_snapshot()
        snap["cm"] = [{"id": "original-native-build", "platform": "android", "status": "failed"}]
        runtime.collect_distribution(snap, {})
        self.assertNotIn("error", snap["distribution"])
        self.assertEqual([b["number"] for b in snap["distribution"]["downloads"]], [123])
        self.assertFalse(snap["distribution"]["downloads"][0]["build_finished"])
        self.assertEqual(snap["distribution"]["skipped"], [132, 131, 130])

    def _add_newer_candidate(self, number=130, version="1.0.2", sha="b" * 40):
        notes = release_notes_bundle("android", sha)
        self.ledger.files[f"releases/android/{version}+{number}.json"] = {
            "platform": "android", "release_version": f"{version}+{number}",
            "build_source_commit": sha, "patchable": True, "record_hmac": "c" * 64}
        self.ledger.files[f"artifacts/android-downloads/{number}.json"] = copy.deepcopy(
            self.ledger.files["artifacts/android-downloads/123.json"]) | {
                "number": number, "version": version, "sha": sha, "build_id": "newer-native-build",
                "release_notes": notes}
        self.ledger.files[f"artifacts/android/{number}.json"] = copy.deepcopy(
            self.ledger.files["artifacts/android/123.json"]) | {
                "number": number, "version": version, "sha": sha, "build_id": "newer-native-build",
                "release_notes": notes}

    def test_transient_ci_error_on_newest_candidate_fails_tick_instead_of_shipping_older_build(self):
        from release_train.runner import Runtime
        self.approved_fixture()
        newer_sha = "b" * 40
        self._add_newer_candidate(130, "1.0.2", newer_sha)
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger

        def flaky_ci(sha):
            if sha == newer_sha:
                raise ProviderError("GitHub Actions API unavailable")
            return True

        runtime.source_ci = flaky_ci
        snap = approved_snapshot()
        snap["cm"] = [
            {"id": "original-native-build", "platform": "android", "status": "finished"},
            {"id": "newer-native-build", "platform": "android", "status": "finished"},
        ]
        runtime.collect_distribution(snap, {})
        self.assertEqual(snap["distribution"]["unreadable"], [130])
        self.assertNotIn("skipped", snap["distribution"])
        plan = plan_tick(snap, {}, {"ios": "off", "android": "production"})
        self.assertEqual(distribution_actions(plan), [])
        self.assertTrue(any("Original Android download evidence" in e for e in plan["errors"]))

    def test_aab_apk_identity_conflict_fails_tick_instead_of_shipping_older_build(self):
        from release_train.runner import Runtime
        self.approved_fixture()
        self._add_newer_candidate(130, "1.0.2", "b" * 40)
        self.ledger.files["artifacts/android/130.json"]["build_id"] = "different-build-id"
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger
        runtime.source_ci = lambda sha: True
        snap = approved_snapshot()
        snap["cm"] = [
            {"id": "original-native-build", "platform": "android", "status": "finished"},
            {"id": "newer-native-build", "platform": "android", "status": "finished"},
        ]
        runtime.collect_distribution(snap, {})
        self.assertEqual(snap["distribution"]["unreadable"], [130])
        self.assertNotIn("skipped", snap["distribution"])
        plan = plan_tick(snap, {}, {"ios": "off", "android": "production"})
        self.assertEqual(distribution_actions(plan), [])
        self.assertTrue(any("Original Android download evidence" in e for e in plan["errors"]))

    def test_ledger_read_error_on_candidate_fails_tick_instead_of_skipping(self):
        from release_train.ledger import LedgerError
        from release_train.runner import Runtime
        self.approved_fixture()
        self._add_newer_candidate(130, "1.0.2", "b" * 40)
        original_read = self.ledger.read_json

        def failing_read(path):
            if path == "artifacts/android/130.json":
                raise LedgerError("transient ledger read failure")
            return original_read(path)

        self.ledger.read_json = failing_read
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger
        runtime.source_ci = lambda sha: True
        snap = approved_snapshot()
        snap["cm"] = [{"id": "original-native-build", "platform": "android", "status": "finished"}]
        runtime.collect_distribution(snap, {})
        self.assertEqual(snap["distribution"]["unreadable"], [130])
        self.assertNotIn("skipped", snap["distribution"])
        plan = plan_tick(snap, {}, {"ios": "off", "android": "production"})
        self.assertEqual(distribution_actions(plan), [])
        self.assertTrue(any("Original Android download evidence" in e for e in plan["errors"]))

    def test_bad_record_is_scoped_to_its_build_and_older_receipts_are_still_read(self):
        from release_train.android_distribution import manifest_digest
        from release_train.runner import Runtime
        self.approved_fixture()
        self._add_newer_candidate(130, "1.0.2", "b" * 40)
        self.ledger.files["artifacts/android/130.json"]["build_id"] = "different-build-id"
        record = self.ledger.files["artifacts/android-downloads/123.json"]
        self.ledger.files["distributions/android/123.json"] = {
            "schema": 1, "number": 123, "version": "1.0.1", "sha": SOURCE,
            "manifest_sha256": manifest_digest(record), "zapstore_cli_succeeded": True,
            "apks": record["apks"]}
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger
        runtime.source_ci = lambda sha: True
        snap = approved_snapshot()
        snap["cm"] = [{"id": "original-native-build", "platform": "android", "status": "finished"}]
        runtime.collect_distribution(snap, {})
        self.assertEqual(snap["distribution"]["unreadable"], [130])
        self.assertEqual([b["number"] for b in snap["distribution"]["downloads"]], [123])
        self.assertIn("123", snap["distribution"]["receipts"])

    def test_only_unmapped_provenance_is_skipped_as_incomplete(self):
        from release_train.runner import Runtime
        self.approved_fixture()
        self._add_newer_candidate(130, "1.0.2", "b" * 40)
        for failure in (ProviderError("Build allocation differs"), KeyError("source_sha")):
            runtime = Runtime.__new__(Runtime)
            runtime.ledger = self.ledger
            runtime.source_ci = lambda sha: True
            real = Runtime.identity.__get__(runtime)

            def identity(platform, number, *args, failure=failure, real=real, **kwargs):
                if number == 130:
                    raise failure
                return real(platform, number, *args, **kwargs)

            runtime.identity = identity
            snap = approved_snapshot()
            snap["cm"] = [{"id": "original-native-build", "platform": "android",
                           "status": "finished"}]
            with self.subTest(failure=type(failure).__name__):
                runtime.collect_distribution(snap, {})
                self.assertNotIn(130, snap["distribution"].get("skipped", []))
                plan = plan_tick(snap, {}, {"ios": "off", "android": "production"})
                self.assertEqual(distribution_actions(plan), [])
                self.assertTrue(any("Original Android download evidence" in e
                                    for e in plan["errors"]), plan["errors"])

    def test_completed_distribution_whose_receipt_aged_out_of_window_never_holds_the_train(self):
        from release_train.android_distribution import manifest_digest
        from release_train.runner import DISTRIBUTION_WINDOW, Runtime
        self.approved_fixture()
        record_123 = self.ledger.files["artifacts/android-downloads/123.json"]
        self.ledger.files["distributions/android/123.json"] = {
            "schema": 1, "number": 123, "version": "1.0.1", "sha": SOURCE,
            "manifest_sha256": manifest_digest(record_123),
            "apks": record_123["apks"], "zapstore_cli_succeeded": True}
        for offset in range(1, DISTRIBUTION_WINDOW + 1):
            number = 123 + offset
            sha = f"{offset:040x}"
            self._add_newer_candidate(number, f"1.0.{1 + offset}", sha)
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger
        runtime.source_ci = lambda sha: True
        state = {"operations": {"android-distribution:android:123": {
            "status": "done", "started_at": 2000000000 - 49 * 3600,
            "action": {"kind": "android-distribution", "platform": "android", "attempt": 1,
                       "build": {"number": 123, "version": "1.0.1", "sha": SOURCE,
                                 "manifest_sha256": manifest_digest(record_123)}}}}}
        snap = approved_snapshot()
        snap["direct"]["github"]["version"] = "1.0.1"
        snap["cm"] = [
            {"id": "historical-signing-job", "platform": "android-distribution", "number": 123,
             "sha": SOURCE, "attempt": 1, "status": "finished"},
            {"id": "newer-native-build", "platform": "android", "status": "finished"},
        ]
        runtime.collect_distribution(snap, state)
        self.assertNotIn("123", snap["distribution"]["receipts"])
        reconcile_operations(state, snap)
        self.assertEqual(state["operations"]["android-distribution:android:123"]["status"], "done")
        self.assertNotIn("android-distribution", state.get("holds", {}))
        plan = plan_tick(snap, state, {"ios": "off", "android": "production"})
        actions = distribution_actions(plan)
        self.assertEqual(len(actions), 1)
        self.assertEqual(actions[0]["build"]["number"], 123 + DISTRIBUTION_WINDOW)
        self.assertEqual(actions[0]["build"]["version"], f"1.0.{1 + DISTRIBUTION_WINDOW}")

    def test_unsupported_zip_version_does_not_block_direct_apks(self):
        self.env["SKIP_PLAY_UPLOAD"] = "true"
        aab = Path("build/app/outputs/bundle/release/app.aab")
        aab.write_bytes(release_train_fakes.unsupported_android_bundle())
        self.publish()
        self.assertIn("artifacts/android-downloads/123.json", self.ledger.files)
        artifact = self.ledger.files["artifacts/android/123.json"]
        self.assertIn("play_bundle_error", artifact)
        self.assertNotIn("play_upload_skipped", artifact)
        self.assertFalse(self.uploads)

    def test_bad_play_bundle_preserves_direct_apks_without_offering_play_retry(self):
        from release_train.runner import Runtime

        self.env["SKIP_PLAY_UPLOAD"] = "true"
        aab = Path("build/app/outputs/bundle/release/app.aab")
        release_train_fakes.write_android_bundle(aab, omit="base/lib/x86_64/libflutter.so")
        self.approved_fixture()
        self.publish()  # idempotent with the same immutable identities
        self.assertFalse(self.uploads)
        self.assertNotIn("uploads/android/123.json", self.ledger.files)
        artifact = self.ledger.files["artifacts/android/123.json"]
        self.assertIn("uploads/android/123.invalid.json", self.ledger.files)
        self.assertIn("x86_64", artifact["play_bundle_error"])
        self.assertFalse(artifact.get("play_upload_skipped"))  # old runners use this as eligibility
        self.assertEqual(artifact["digest"], hashlib.sha256(aab.read_bytes()).hexdigest())
        receipt = json.loads(Path("build/shorebird/android_upload.json").read_text())
        self.assertEqual(receipt["status"], "invalid_play_bundle")

        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger
        runtime.source_ci = lambda sha: True
        snap = rejected_play_snapshot()
        snap["cm"] = [{"id": "original-native-build", "platform": "android", "status": "finished"}]
        runtime.collect_distribution(snap, {})
        self.assertFalse(snap["distribution"].get("play_upload_candidates"))
        plan = plan_tick(snap, {}, {"ios": "off", "android": "production"})
        self.assertEqual([a["build"]["number"] for a in distribution_actions(plan)], [123])
        artifact["play_bundle_error"] = "different validation result"
        with self.assertRaisesRegex(ProviderError, "identity is already spent"):
            self.publish()

    def test_unreadable_aab_identity_does_not_block_verified_apks(self):
        from release_train.ledger import LedgerError
        from release_train.runner import Runtime

        self.env["SKIP_PLAY_UPLOAD"] = "true"
        self.approved_fixture()
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger
        runtime.source_ci = lambda sha: True
        read_json = self.ledger.read_json

        def read(path):
            if path == "artifacts/android-identities/123.json":
                raise LedgerError("AAB identity unavailable")
            return read_json(path)

        for rejected in (False, True):
            with self.subTest(rejected=rejected):
                snap = approved_snapshot()
                snap["cm"] = [{"id": "original-native-build", "platform": "android", "status": "finished"}]
                state = {"invalid_android_uploads": [123]} if rejected else {}
                with patch.object(self.ledger, "read_json", side_effect=read):
                    runtime.collect_distribution(snap, state)
                data = snap["distribution"]
                self.assertEqual(data.get("unreadable_play", []), [] if rejected else [123])
                self.assertFalse(data.get("play_upload_candidates"))
                plan = plan_tick(snap, state, {"ios": "off", "android": "production"})
                self.assertEqual([a["build"]["number"] for a in distribution_actions(plan)], [123])

    def test_rejected_play_bundles_do_not_displace_a_valid_retry_from_the_apk_window(self):
        from release_train.runner import DISTRIBUTION_WINDOW, Runtime, reconcile_android_uploads

        self.env["SKIP_PLAY_UPLOAD"] = "true"
        self.approved_fixture()
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger
        runtime.source_ci = lambda sha: True
        snap = approved_snapshot()
        snap["android"].update(internal=[], production=[{"number": 122, "version": "1.0.0"}])
        snap["cm"] = [{"id": job, "platform": "android", "status": "finished"}
                      for job in ("original-native-build", "newer-native-build")]
        state = {"acknowledged": []}
        for offset in range(1, DISTRIBUTION_WINDOW + 1):
            number = 123 + offset
            self._add_newer_candidate(number, f"1.0.{1 + offset}", f"{offset:040x}")
            artifact = self.ledger.files[f"artifacts/android/{number}.json"]
            artifact.pop("play_upload_skipped")
            artifact["play_bundle_error"] = "Missing Android library"
            self.ledger.files[f"uploads/android/{number}.invalid.json"] = {
                "number": number, "status": "failed", "reason": "invalid-bundle",
            }
            state["acknowledged"].append(f"android-upload:{number}")
        reconcile_android_uploads(state, snap, self.ledger)
        runtime.collect_distribution(snap, state)
        self.assertNotIn(123, [b["number"] for b in snap["distribution"]["downloads"]])
        plan = plan_tick(snap, state, {"ios": "off", "android": "production"})
        self.assertEqual([a["number"] for a in plan["actions"]
                          if a["kind"] == "retry-android-upload"], [123])
        self.assertEqual(distribution_actions(plan)[0]["build"]["number"], 123 + DISTRIBUTION_WINDOW)

        # A read failure for 123 cannot authorize the older build 122.
        self._add_newer_candidate(122, "1.0.0", "f" * 40)
        snap["android"]["production"] = [{"number": 121, "version": "0.9.9"}]
        original = runtime.candidate_evidence

        def unavailable(n, *args):
            if n == 123:
                raise ProviderError("unavailable")
            return original(n, *args)

        with patch.object(runtime, "candidate_evidence", side_effect=unavailable):
            runtime.collect_distribution(snap, state)
        plan = plan_tick(snap, state, {"ios": "off", "android": "production"})
        self.assertFalse([a for a in plan["actions"] if a["kind"] == "retry-android-upload"])
        self.assertTrue(any("Play" in e and "123" in e for e in plan["errors"]), plan["errors"])
        self.assertEqual(distribution_actions(plan)[0]["build"]["number"], 123 + DISTRIBUTION_WINDOW)

        snap["android"]["production"] = [{"number": 124, "version": "1.0.2"}]
        plan = plan_tick(snap, state, {"ios": "off", "android": "production"})
        self.assertFalse(any("Play retry evidence" in e for e in plan["errors"]), plan["errors"])

    def test_outstanding_apk_operation_cannot_extend_the_play_retry_window(self):
        from release_train.runner import DISTRIBUTION_WINDOW, Runtime

        self.env["SKIP_PLAY_UPLOAD"] = "true"
        self.approved_fixture()
        for offset in range(1, DISTRIBUTION_WINDOW + 1):
            self.ledger.files[f"artifacts/android-downloads/{123 + offset}.json"] = {}
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger
        runtime.source_ci = lambda sha: True
        snap = approved_snapshot()
        snap["cm"] = [{"id": "original-native-build", "platform": "android", "status": "finished"}]
        state = {"operations": {"android-distribution:android:123": {
            "status": "started", "action": {"kind": "android-distribution", "platform": "android",
                                           "build": {"number": 123}},
        }}}
        runtime.collect_distribution(snap, state)
        self.assertIn(123, [b["number"] for b in snap["distribution"]["downloads"]])
        self.assertFalse(snap["distribution"].get("play_upload_candidates"))

    def test_only_finished_ci_verified_skipped_aabs_are_offered_to_play(self):
        from release_train.runner import Runtime

        self.env["SKIP_PLAY_UPLOAD"] = "true"
        self.approved_fixture()
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger
        for status, ci_passed in [("finished", True), ("failed", True), ("finished", False)]:
            with self.subTest(status=status, ci_passed=ci_passed):
                runtime.source_ci = lambda sha: ci_passed
                snap = approved_snapshot()
                snap["cm"] = [{"id": "original-native-build", "platform": "android", "status": status}]
                runtime.collect_distribution(snap, {})
                candidates = snap["distribution"].get("play_upload_candidates", [])
                self.assertEqual([a["number"] for a in candidates],
                                 [123] if status == "finished" and ci_passed else [])

    def test_collect_distribution_records_failed_source_ci_as_unverified(self):
        from release_train.runner import Runtime
        self.approved_fixture()
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger
        runtime.source_ci = lambda sha: False
        snap = rejected_play_snapshot()
        snap["cm"] = [{"id": "original-native-build", "platform": "android", "status": "finished"}]
        runtime.collect_distribution(snap, {})
        self.assertNotIn("error", snap["distribution"])
        self.assertEqual(len(snap["distribution"]["downloads"]), 1)
        self.assertFalse(snap["distribution"]["downloads"][0]["ci_verified"])
        plan = plan_tick(snap, {}, {"ios": "off", "android": "production"})
        self.assertEqual(distribution_actions(plan), [])

    def test_missing_historical_evidence_cannot_be_invented_by_collection(self):
        from release_train.runner import Runtime
        self.assertTrue(hasattr(Runtime, "collect_distribution"), "Coordinator does not collect APK evidence")
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger
        runtime.source_ci = lambda sha: True
        snap = approved_snapshot()
        runtime.collect_distribution(snap, {})
        self.assertEqual(snap["distribution"]["downloads"], [])
        self.assertEqual(self.ledger.creates, [])

    def test_publication_preparation_ignores_play_and_records_its_own_gates(self):
        from release_train.runner import Runtime
        self.approved_fixture()
        record = self.ledger.files["artifacts/android-downloads/123.json"]
        manifest = hashlib.sha256(json.dumps(record, sort_keys=True,
                                  separators=(",", ":")).encode()).hexdigest()
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = self.ledger
        runtime.env = {"PROVENANCE_TOKEN": "private-synthetic-token", "PUBLIC_PEOPLE_LIST_POLICY": "[]"}
        snap = rejected_play_snapshot()
        snap["distribution"]["downloads"][0]["manifest_sha256"] = manifest
        action = {"kind": "android-distribution", "platform": "android", "attempt": 1,
                  "build": snap["distribution"]["downloads"][0]}
        with patch("release_train.setup.configure_build_credentials"):
            runtime.prepare_action(action, snap)
        approval = self.ledger.files[
            f"distributions/approvals/android/123/1-{action['approval_epoch']}.json"]
        self.assertEqual(approval["gates"], ["source-ci", "retained-apks"])
        self.assertNotIn("play_state", approval)
        for broken in ("no-ci", "manifest"):
            bad = copy.deepcopy(action)
            if broken == "no-ci":
                bad["build"]["ci_verified"] = False
                bad_snap = copy.deepcopy(snap)
                bad_snap["distribution"]["downloads"][0]["ci_verified"] = False
            else:
                bad["build"]["manifest_sha256"] = "0" * 64
                bad_snap = snap
            with self.subTest(broken=broken), self.assertRaises(ProviderError):
                runtime.prepare_action(bad, bad_snap)


class ScheduledApkBuildTest(unittest.TestCase):
    def signing_script(self):
        config = json.loads(subprocess.check_output(
            ["ruby", "-ryaml", "-rjson", "-e",
             "print JSON.generate(YAML.safe_load(File.read(ARGV[0]), aliases: true))",
             str(ROOT / "codemagic.yaml")], text=True))
        return next(step["script"] for step in config["workflows"]["zapstore-publish"]["scripts"]
                    if step["name"] == "Publish to Zapstore")

    def test_signer_marker_requires_success_from_the_real_workflow_command(self):
        script = self.signing_script()
        tail = script[script.index('SIGN_WITH="$ZAPSTORE_NSEC"'):]
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            output = root / "mobile/build/distribution"
            output.mkdir(parents=True)
            executable = root / "zsp"
            executable.write_text('#!/bin/sh\nexit "$SIGNER_EXIT"\n')
            executable.chmod(0o755)
            env = {"PATH": os.environ["PATH"], "ZSP_BIN": str(executable),
                   "ZAPSTORE_NSEC": "synthetic-signing-value", "GITHUB_TOKEN": "synthetic-token",
                   "ZAPSTORE_CONFIG": str(root / "exact-tag.yaml"), "TAG": "1.0.1",
                   "CM_BUILD_ID": "signing-job", "CM_BUILD_DIR": str(root),
                   "APPROVED_BUILD_NUMBER": "123"}
            for code in (7, 0):
                result = subprocess.run(["bash", "-c", "set -euo pipefail\n" + tail],
                                        env=env | {"SIGNER_EXIT": str(code)}, capture_output=True, text=True)
                self.assertEqual(result.returncode, code, result.stderr)
                marker = output / "zapstore-succeeded"
                self.assertEqual(marker.exists(), code == 0)
                if code == 0:
                    self.assertEqual(marker.read_text(), "1.0.1\nsigning-job\n")
                self.assertNotIn("synthetic-signing-value", result.stdout + result.stderr)

    def test_signer_uses_the_approved_version_instead_of_checkout_version(self):
        script = self.signing_script().split("ZSP_VERSION=", 1)[0]
        script = script.replace("${{ inputs.PUBLISH_TO_GITHUB }}", "YES")
        script = script.replace("${{ inputs.RELEASE_CHANNEL }}", "PRODUCTION")
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "pubspec.yaml").write_text("version: 9.9.9+999\n")
            executable = root / "gh"
            executable.write_text('#!/bin/sh\nprintf "%s\\n" "$LATEST_TAG"\n')
            executable.chmod(0o755)
            env = {"PATH": str(root) + os.pathsep + os.environ["PATH"],
                   "ANDROID_DISTRIBUTION_VERSION": "1.0.1", "CM_REPO_SLUG": "owner/repo"}
            for latest in ("1.0.1", "1.0.2"):
                result = subprocess.run(["bash", "-c", script], cwd=root,
                                        env=env | {"LATEST_TAG": latest}, capture_output=True, text=True)
                self.assertEqual(result.returncode, 0 if latest == "1.0.1" else 1, result.stderr)
                if latest == "1.0.1":
                    self.assertIn("Publishing 1.0.1 to Zapstore", result.stdout)

    def test_automated_signer_matches_only_the_authorized_arm64_filename(self):
        preparation = self.signing_script().split('cd "$CM_BUILD_DIR"', 1)[1].split(
            '"$ZSP_BIN" publish --check', 1)[0]
        inspect = 'ruby -ryaml -rjson -e \'puts JSON.generate(YAML.safe_load_file(ARGV[0]))\' "$ZAPSTORE_CONFIG"'
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "zapstore.yaml").write_text('match: ".*arm64.*\\\\.apk$"\n')
            result = subprocess.run(["bash", "-c", "set -euo pipefail\n" + preparation + inspect],
                cwd=root, env={"PATH": os.environ["PATH"], "CM_BUILD_DIR": str(root),
                               "TAG": "1.0.1", "APPROVED_BUILD_NUMBER": "123"},
                capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            pattern = json.loads(result.stdout)["match"]
            self.assertIsNotNone(re.search(pattern, "app-arm64-v8a-release.apk"))
            self.assertIsNone(re.search(pattern, "alternate-arm64-release.apk"))
            self.assertIsNone(re.search(pattern, "prefix-app-arm64-v8a-release.apk"))

    def test_original_scheduled_build_produces_apks_with_allocated_number(self):
        config = json.loads(subprocess.check_output(
            ["ruby", "-ryaml", "-rjson", "-e",
             "print JSON.generate(YAML.safe_load(File.read(ARGV[0]), aliases: true))",
             str(ROOT / "codemagic.yaml")], text=True))
        script = next(step["script"] for step in config["workflows"]["android-build"]["scripts"]
                      if step["name"] == "Build Android APK")
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "build/shorebird").mkdir(parents=True)
            (root / "build/shorebird/android_release.env").write_text(
                "SHOREBIRD_BUILD_NAME=1.0.1\nSHOREBIRD_BUILD_NUMBER=123\n")
            (root / "build/shorebird/dart_defines.json").write_text("{}")
            executable = root / "flutter"
            executable.write_text('#!/bin/sh\nprintf "%s\\n" "$@" > "$CAPTURE_ARGS"\n')
            executable.chmod(0o755)
            capture = root / "args"
            result = subprocess.run(["bash", "-c", script], cwd=root, capture_output=True,
                                    text=True, env={"PATH": str(root) + os.pathsep + os.environ["PATH"],
                                    "RELEASE_TRAIN_SCHEDULED": "true", "PROJECT_BUILD_NUMBER": "999",
                                    "CAPTURE_ARGS": str(capture)})
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertTrue(capture.exists(), "Scheduled builds must retain the original APKs")
            arguments = capture.read_text().splitlines()
            self.assertIn("--build-number=123", arguments)
            self.assertIn("--build-name=1.0.1", arguments)
            self.assertIn("--split-per-abi", arguments)


def approved_snapshot():
    build = {"number": 123, "version": "1.0.1", "sha": SOURCE, "ci_verified": True,
             "build_finished": True}
    return {"now": 2000000000, "candidate": SOURCE, "ci_passed": True,
            "changes": {"ios": False, "android": False}, "cm": [],
            "android": {"internal": [build], "production": [build],
                        "managed_publishing": False, "lifecycle_complete": True},
            "distribution": {"downloads": [build | {"manifest_sha256": "c" * 64,
                                                    "recorded_at": 2000000000 - 7 * 3600}],
                             "receipts": {}},
            "direct": {"github": {"version": "1.0.0", "sha": "e" * 40, "verified": True,
                                  "published_at": 2000000000 - 30 * 86400,
                                  "arm64_sha256": "f" * 64},
                       "zapstore": {"version": "1.0.0", "created_at": 2000000000 - 30 * 86400}}}


def rejected_play_snapshot():
    """Play rejected the production update on a console form, not the APK."""
    snap = approved_snapshot()
    snap["android"] = {"error": "Google Play release rejected; resolve the provider rejection"}
    return snap


def distribution_actions(plan):
    return [a for a in plan["actions"] if a["kind"] == "android-distribution"]


class DistributionPolicyTest(unittest.TestCase):
    def test_gated_candidate_is_distributed_without_play_publication(self):
        result = plan_tick(approved_snapshot(), {}, {"ios": "off", "android": "production"})
        self.assertEqual([(a["kind"], a["build"]["number"]) for a in result["actions"]],
                         [("android-distribution", 123)])
        for play_state in ("pending", "partial", "rejected", "unreadable"):
            snap = approved_snapshot()
            if play_state == "pending":
                snap["android"]["production"] = []
                snap["android"]["production_pending"] = True
            elif play_state == "partial":
                snap["android"]["lifecycle_complete"] = False
            elif play_state == "rejected":
                snap = rejected_play_snapshot()
            else:
                snap["android"] = {"error": "Google Play release lifecycle read incomplete"}
            with self.subTest(play_state=play_state):
                result = plan_tick(snap, {}, {"ios": "off", "android": "production"})
                self.assertEqual([a["build"]["number"] for a in distribution_actions(result)], [123])

    def test_play_rejection_is_still_reported_as_a_failure(self):
        result = plan_tick(rejected_play_snapshot(), {}, {"ios": "off", "android": "production"})
        self.assertIn("android: Google Play release rejected; resolve the provider rejection",
                      result["errors"])
        self.assertEqual(len(distribution_actions(result)), 1)
        self.assertNotIn("play-production", [a["kind"] for a in result["actions"]])

    def test_candidate_without_its_own_gates_is_not_distributed(self):
        for invalid in ("no-ci", "failed-build", "no-evidence", "unverified-evidence", "fresh", "superseded",
                        "already-on-github", "level"):
            snap = approved_snapshot()
            levels = {"ios": "off", "android": "production"}
            download = snap["distribution"]["downloads"][0]
            if invalid == "no-ci":
                download["ci_verified"] = False
            elif invalid == "failed-build":
                download["build_finished"] = False
            elif invalid == "no-evidence":
                snap["distribution"]["downloads"] = []
            elif invalid == "unverified-evidence":
                snap["distribution"]["error"] = "Original Android download evidence could not be verified"
            elif invalid == "fresh":
                download["recorded_at"] = snap["now"] - 3600
            elif invalid == "superseded":
                snap["direct"]["github"]["version"] = "1.0.2"
            elif invalid == "already-on-github":
                snap["direct"]["github"]["version"] = "1.0.1"
            else:
                levels["android"] = "build"
            with self.subTest(invalid=invalid):
                result = plan_tick(snap, {}, levels)
                self.assertEqual(distribution_actions(result), [])

    def test_unreadable_github_state_stops_new_distribution(self):
        snap = approved_snapshot()
        snap["direct"]["github"] = {"error": "GitHub latest stable release could not be read"}
        result = plan_tick(snap, {}, {"ios": "off", "android": "production"})
        self.assertEqual(distribution_actions(result), [])
        self.assertTrue(any("GitHub" in e for e in result["errors"]))

    def test_new_versions_keep_the_production_interval(self):
        state = {"operations": {"android-distribution:android:120": {
            "action": {"kind": "android-distribution", "platform": "android", "attempt": 1,
                       "build": {"number": 120, "version": "1.0.0", "sha": "d" * 40}},
            "status": "done", "started_at": 2000000000 - 47 * 3600}}}
        result = plan_tick(approved_snapshot(), state, {"ios": "off", "android": "production"})
        self.assertEqual(distribution_actions(result), [])
        self.assertTrue(any("48 hours" in r for r in result["reasons"]))
        state["operations"]["android-distribution:android:120"]["started_at"] = 2000000000 - 48 * 3600
        result = plan_tick(approved_snapshot(), state, {"ios": "off", "android": "production"})
        self.assertEqual(len(distribution_actions(result)), 1)

    def test_dry_run_proposes_without_publishing_and_play_hold_does_not_block(self):
        result = plan_tick(approved_snapshot(), {}, {"ios": "off", "android": "dry-run"})
        self.assertEqual(result["actions"], [])
        self.assertEqual([a["kind"] for a in result["proposed"]], ["android-distribution"])
        state = {"holds": {"android": "android-upload:885"}}
        result = plan_tick(approved_snapshot(), state, {"ios": "off", "android": "production"})
        self.assertEqual(state["holds"], {"android": "android-upload:885"})
        self.assertEqual(len(distribution_actions(result)), 1)

    def test_newest_soaked_candidate_is_distributed(self):
        snap = approved_snapshot()
        newer = {"number": 124, "version": "1.0.2", "sha": "b" * 40, "ci_verified": True,
                 "build_finished": True, "manifest_sha256": "d" * 64, "recorded_at": snap["now"] - 8 * 3600}
        snap["distribution"]["downloads"].append(newer)
        actions = distribution_actions(plan_tick(snap, {}, {"ios": "off", "android": "production"}))
        self.assertEqual([a["build"]["number"] for a in actions], [124])
        newer["recorded_at"] = snap["now"] - 3600
        actions = distribution_actions(plan_tick(snap, {}, {"ios": "off", "android": "production"}))
        self.assertEqual([a["build"]["number"] for a in actions], [123])


class UnreadableEvidenceTest(unittest.TestCase):
    """An unreadable record blocks only what it could change."""

    def snap(self, unreadable, extra=()):
        snap = approved_snapshot()
        snap["distribution"]["downloads"] += list(extra)
        snap["distribution"]["unreadable"] = list(unreadable)
        return snap

    def old_build(self, number=110):
        return {"number": number, "version": "1.0.0", "sha": "9" * 40, "ci_verified": True,
                "build_finished": True, "manifest_sha256": "9" * 64,
                "recorded_at": 2000000000 - 90 * 3600}

    def test_older_unreadable_build_does_not_stop_the_newest_candidate(self):
        for unreadable, extra in (([105], [self.old_build()]), ([120], [])):
            with self.subTest(unreadable=unreadable):
                result = plan_tick(self.snap(unreadable, extra), {},
                                   {"ios": "off", "android": "production"})
                self.assertEqual([a["build"]["number"] for a in distribution_actions(result)], [123])
                self.assertFalse(any("evidence" in e for e in result["errors"]), result["errors"])
                self.assertTrue(any(str(unreadable[0]) in r for r in result["reasons"]))

    def test_unreadable_build_behind_github_latest_is_never_an_error(self):
        snap = self.snap([105], [self.old_build()])
        snap["distribution"]["downloads"][0]["recorded_at"] = snap["now"] - 3600
        result = plan_tick(snap, {}, {"ios": "off", "android": "production"})
        self.assertEqual(distribution_actions(result), [])
        self.assertFalse(any("evidence" in e for e in result["errors"]), result["errors"])

    def test_newer_unreadable_build_holds_distribution(self):
        result = plan_tick(self.snap([130]), {}, {"ios": "off", "android": "production"})
        self.assertEqual(distribution_actions(result), [])
        self.assertTrue(any("Original Android download evidence" in e and "130" in e
                            for e in result["errors"]), result["errors"])

    def test_unreadable_build_with_nothing_else_to_ship_is_an_error(self):
        snap = self.snap([130])
        snap["distribution"]["downloads"] = []
        result = plan_tick(snap, {}, {"ios": "off", "android": "production"})
        self.assertTrue(any("Original Android download evidence" in e for e in result["errors"]))

    def test_pending_retry_on_an_unreadable_build_holds_distribution(self):
        state = {"operations": {"android-distribution:android:125": {
            "action": {"kind": "android-distribution", "platform": "android", "attempt": 1,
                       "build": {"number": 125, "version": "1.0.1", "sha": "b" * 40}},
            "status": "deferred", "retryable": True, "started_at": 1}}}
        newer = {"number": 130, "version": "1.0.2", "sha": "c" * 40, "ci_verified": True,
                 "build_finished": True, "manifest_sha256": "e" * 64,
                 "recorded_at": 2000000000 - 7 * 3600}
        for extra in ((), (newer,)):
            with self.subTest(newer_ready=bool(extra)):
                result = plan_tick(self.snap([125], extra), state,
                                   {"ios": "off", "android": "production"})
                self.assertEqual(distribution_actions(result), [])
                self.assertTrue(any("125" in e for e in result["errors"]), result["errors"])

    def test_reconciliation_waits_for_a_build_it_could_not_read(self):
        key = "android-distribution:android:123"
        job = {"id": "signing-job", "platform": "android-distribution", "number": 123,
               "sha": SOURCE, "attempt": 1, "status": "finished"}
        for distribution in ({"downloads": [], "receipts": {}, "unreadable": [123]},
                             {"error": "Original Android download evidence could not be verified"}):
            state = {"operations": {key: {
                "action": {"kind": "android-distribution", "platform": "android", "attempt": 1,
                           "build": approved_snapshot()["distribution"]["downloads"][0]},
                "status": "deferred", "started_at": 1}}}
            snap = approved_snapshot()
            snap["cm"] = [job]
            snap["distribution"] = distribution
            with self.subTest(distribution=sorted(distribution)):
                reconcile_operations(state, snap)
                self.assertNotIn("android-distribution", state.get("holds", {}))
                self.assertEqual(state["operations"][key]["status"], "deferred")


class DistributionJournalTest(unittest.TestCase):
    def action(self):
        return {"kind": "android-distribution", "platform": "android", "attempt": 1,
                "build": approved_snapshot()["distribution"]["downloads"][0]}

    def state(self, status="deferred"):
        return {"operations": {"android-distribution:android:123": {
            "action": self.action(), "status": status, "started_at": 2000000000}}}

    def test_dispatch_intent_is_saved_and_dispatch_is_not_completion(self):
        from test_release_train_runner import Store
        store = Store()
        state = {}
        outer = self
        class Provider:
            def execute(self, action, current, snapshot):
                outer.assertEqual(store.saves[-1]["operations"][action["key"]]["status"], "started")
                return {"build_id": "signing-job"}
        execute_plan({"actions": [self.action()]}, state, approved_snapshot(), store, Provider())
        operation = state["operations"]["android-distribution:android:123"]
        self.assertEqual(operation["status"], "deferred")
        self.assertEqual(operation["result"]["build_id"], "signing-job")
        self.assertNotIn("last_build_started", state)
        self.assertNotIn("app_store_submissions", state)

    def test_play_failure_in_the_same_tick_does_not_stop_distribution(self):
        from test_release_train_runner import Store
        snap = approved_snapshot()
        snap["android"]["internal"] = [{"number": 124, "version": "1.0.2",
                                        "sha": "b" * 40, "ci_verified": True}]
        state = {"play_publication": {"version": 1, "internal_periods": {"124": {"completed": True}}}}
        plan = plan_tick(snap, state, {"ios": "off", "android": "production"})
        self.assertEqual([a["kind"] for a in plan["actions"]], ["play-production", "android-distribution"])
        executed = []
        class Provider:
            def execute(self, action, current, snapshot):
                executed.append(action["kind"])
                if action["kind"] == "play-production":
                    raise ProviderError("Promotion failed")
                return {"build_id": "signing-job"}
        execute_plan(plan, state, snap, Store(), Provider())
        self.assertEqual(executed, ["play-production", "android-distribution"])
        self.assertEqual(state["holds"], {"android": "play-production:android:124"})
        self.assertEqual(state["operations"]["android-distribution:android:123"]["status"], "deferred")

    def test_distribution_hold_raised_during_preparation_stops_dispatch(self):
        from test_release_train_runner import Store
        for scope, dispatched in (("android", True), ("android-distribution", False)):
            state, executed = {}, []
            class Provider:
                def prepare_action(self, action, snapshot):
                    state.setdefault("holds", {})[scope] = "observed-hold"
                def execute(self, action, current, snapshot):
                    executed.append(action["kind"])
                    return {"build_id": "signing-job"}
            with self.subTest(scope=scope):
                execute_plan({"actions": [self.action()]}, state, approved_snapshot(), Store(), Provider())
                self.assertEqual(executed, ["android-distribution"] if dispatched else [])

    def test_unknown_dispatch_is_held_separately_and_never_blindly_retried(self):
        state = self.state("ambiguous")
        reconcile_operations(state, approved_snapshot())
        self.assertEqual(state.get("holds", {}).get("android-distribution"),
                         "android-distribution:android:123")
        self.assertNotIn("android", state["holds"])
        result = plan_tick(approved_snapshot(), state, {"ios": "off", "android": "production"})
        self.assertNotIn("android-distribution", [a["kind"] for a in result["actions"]])

    def test_lost_dispatch_result_is_reconciled_by_label_and_exact_receipt(self):
        state = self.state("ambiguous")
        snap = approved_snapshot()
        snap["cm"] = [{"id": "signing-job", "platform": "android-distribution", "number": 123,
                       "sha": SOURCE, "attempt": 1, "status": "finished"}]
        reconcile_operations(state, snap)
        self.assertNotEqual(state["operations"]["android-distribution:android:123"]["status"], "done")
        snap["distribution"]["receipts"]["123"] = {
            "schema": 1, "number": 123, "version": "1.0.1", "sha": SOURCE,
            "manifest_sha256": "c" * 64, "zapstore_cli_succeeded": True}
        reconcile_operations(state, snap)
        self.assertEqual(state["operations"]["android-distribution:android:123"]["status"], "done")
        self.assertNotIn("android-distribution", state.get("holds", {}))

    def test_confirmed_failed_job_can_retry_original_identity_with_a_bounded_attempt(self):
        state = self.state()
        snap = approved_snapshot()
        snap["cm"] = [{"id": "failed-job", "platform": "android-distribution", "number": 123,
                       "sha": SOURCE, "attempt": 1, "status": "failed"}]
        reconcile_operations(state, snap)
        result = plan_tick(snap, state, {"ios": "off", "android": "production"})
        actions = [a for a in result["actions"] if a["kind"] == "android-distribution"]
        self.assertEqual(len(actions), 1)
        self.assertEqual(actions[0]["attempt"], 2)
        self.assertEqual(actions[0]["build"]["sha"], SOURCE)
        self.assertEqual(actions[0]["build"]["number"], 123)

    def test_third_confirmed_failure_holds_only_distribution(self):
        state = self.state()
        state["operations"]["android-distribution:android:123"]["action"]["attempt"] = 3
        snap = approved_snapshot()
        snap["cm"] = [{"id": "failed-job", "platform": "android-distribution", "number": 123,
                       "sha": SOURCE, "attempt": 3, "status": "failed"}]
        reconcile_operations(state, snap)
        self.assertEqual(state.get("holds"), {"android-distribution": "android-distribution:android:123"})
        result = plan_tick(snap, state, {"ios": "off", "android": "production"})
        self.assertNotIn("android-distribution", [a["kind"] for a in result["actions"]])

    def test_acknowledged_third_failure_is_not_reheld_by_historical_failed_job(self):
        from release_train.runner import acknowledge
        key = "android-distribution:android:123"
        state = self.state()
        state["operations"][key]["action"]["attempt"] = 3
        snap = approved_snapshot()
        snap["cm"] = [{"id": "failed-job", "platform": "android-distribution", "number": 123,
                       "sha": SOURCE, "attempt": 3, "status": "failed"}]
        reconcile_operations(state, snap)
        self.assertEqual(state.get("holds"), {"android-distribution": key})
        acknowledge(state, key, snap)
        reconcile_operations(state, snap)
        self.assertNotIn("android-distribution", state.get("holds", {}))
        self.assertEqual(state["operations"][key]["status"], "acknowledged")
        result = plan_tick(snap, state, {"ios": "off", "android": "production"})
        self.assertEqual(distribution_actions(result), [])

    def exhausted(self):
        from release_train.runner import acknowledge
        key = "android-distribution:android:123"
        state = self.state()
        state["operations"][key]["action"]["attempt"] = 3
        snap = approved_snapshot()
        snap["cm"] = [{"id": "failed-job", "platform": "android-distribution", "number": 123,
                       "sha": SOURCE, "attempt": 3, "status": "failed"}]
        reconcile_operations(state, snap)
        acknowledge(state, key, snap)
        return state, snap

    def test_acknowledged_exhausted_candidate_lets_a_newer_build_ship_at_once(self):
        state, snap = self.exhausted()
        snap["distribution"]["downloads"].append(
            {"number": 124, "version": "1.0.2", "sha": "b" * 40, "ci_verified": True,
             "build_finished": True, "manifest_sha256": "d" * 64,
             "recorded_at": snap["now"] - 7 * 3600})
        actions = distribution_actions(plan_tick(snap, state, {"ios": "off", "android": "production"}))
        self.assertEqual([(a["build"]["number"], a["attempt"]) for a in actions], [(124, 1)])

    def test_acknowledged_exhausted_candidate_still_drives_the_lag_alert(self):
        state, snap = self.exhausted()
        snap["distribution"]["downloads"][0]["recorded_at"] = snap["now"] - 90 * 3600
        errors = plan_tick(snap, state, {"ios": "off", "android": "production"})["errors"]
        self.assertTrue(any("GitHub Latest is" in e and "1.0.1+123" in e for e in errors), errors)

    def test_dropped_candidate_that_reached_github_still_starts_the_cadence(self):
        state, snap = self.exhausted()
        # Its zsp step failed after the GitHub release went live.
        snap["direct"]["github"].update(version="1.0.1", sha=SOURCE)
        state["operations"]["android-distribution:android:123"]["started_at"] = snap["now"] - 47 * 3600
        snap["distribution"]["downloads"].append(
            {"number": 124, "version": "1.0.2", "sha": "b" * 40, "ci_verified": True,
             "build_finished": True, "manifest_sha256": "d" * 64,
             "recorded_at": snap["now"] - 7 * 3600})
        result = plan_tick(snap, state, {"ios": "off", "android": "production"})
        self.assertEqual(distribution_actions(result), [])
        self.assertTrue(any("48 hours" in r for r in result["reasons"]), result["reasons"])
        state["operations"]["android-distribution:android:123"]["started_at"] = snap["now"] - 48 * 3600
        actions = distribution_actions(plan_tick(snap, state, {"ios": "off", "android": "production"}))
        self.assertEqual([a["build"]["number"] for a in actions], [124])

    def test_dropped_candidate_with_unreadable_evidence_does_not_hold_newer_builds(self):
        state, snap = self.exhausted()
        snap["distribution"]["downloads"] = [
            {"number": 124, "version": "1.0.2", "sha": "b" * 40, "ci_verified": True,
             "build_finished": True, "manifest_sha256": "d" * 64,
             "recorded_at": snap["now"] - 7 * 3600}]
        snap["distribution"]["unreadable"] = [123]
        result = plan_tick(snap, state, {"ios": "off", "android": "production"})
        self.assertEqual([a["build"]["number"] for a in distribution_actions(result)], [124])
        self.assertFalse(any("evidence" in e for e in result["errors"]), result["errors"])
        snap["distribution"]["downloads"][0]["recorded_at"] = snap["now"] - 3600
        result = plan_tick(snap, state, {"ios": "off", "android": "production"})
        self.assertEqual(distribution_actions(result), [])
        self.assertFalse(any("evidence" in e for e in result["errors"]), result["errors"])

    def test_acknowledged_earlier_attempt_retries_under_the_attempt_cap(self):
        from release_train.runner import acknowledge
        key = "android-distribution:android:123"
        state = self.state("ambiguous")
        reconcile_operations(state, approved_snapshot())
        acknowledge(state, key, approved_snapshot())
        actions = distribution_actions(
            plan_tick(approved_snapshot(), state, {"ios": "off", "android": "production"}))
        self.assertEqual([(a["build"]["number"], a["attempt"]) for a in actions], [(123, 2)])

    def test_execution_never_replaces_an_exhausted_acknowledged_signing_job(self):
        from test_release_train_runner import Store
        state, snap = self.exhausted()
        executed = []
        class Provider:
            def execute(self, action, current, snapshot):
                executed.append(action["attempt"])
                return {"build_id": "signing-job"}
        action = self.action() | {"attempt": 4}
        execute_plan({"actions": [action]}, state, snap, Store(), Provider())
        self.assertEqual(executed, [])
        self.assertEqual(state["operations"]["android-distribution:android:123"]["status"],
                         "acknowledged")


class DistributionInventoryTest(unittest.TestCase):
    def test_signing_jobs_are_not_native_builds_and_keep_the_original_artifact_source(self):
        from release_train.runner import Runtime, CM_APP_ID
        import urllib.parse
        runtime = Runtime.__new__(Runtime)
        def cm(method, path):
            workflow = urllib.parse.parse_qs(urllib.parse.urlsplit(path).query)["workflow_id"][0]
            if workflow != "zapstore-publish":
                return {"data": []}
            return {"data": [{"id": "signing-job", "app_id": CM_APP_ID,
                "workflow": {"id": "zapstore-publish"}, "status": "building",
                "commit": {"hash": "b" * 40},
                "labels": ["release-distribution:android:123:" + SOURCE + ":1"]}]}
        runtime.cm = cm
        entries = runtime.list_builds()
        self.assertEqual(len(entries), 1)
        self.assertEqual(entries[0]["platform"], "android-distribution")
        self.assertEqual(entries[0]["sha"], SOURCE)
        self.assertEqual(entries[0]["number"], 123)


class ArtifactDownloadHostAndPlayDecouplingTest(unittest.TestCase):
    def test_artifact_url_accepts_codemagic_and_gcs_hosts_and_rejects_untrusted(self):
        publisher = importlib.import_module("publish_approved_android")
        for url in [
            "https://api.codemagic.io/artifacts/1/app.apk",
            "https://codemagic.io/artifacts/1/app.apk",
            "https://builds.codemagic.io/artifacts/1/app.apk",
            "https://storage.googleapis.com/codemagic-bucket/app.apk?Expires=1",
            "https://bucket.storage.googleapis.com/app.apk?Signature=abc",
        ]:
            with self.subTest(allowed=url):
                artifact = {"name": "app.apk", "short_lived_download_url": url}
                self.assertEqual(publisher.artifact_url(artifact), url)

        for url in [
            "http://storage.googleapis.com/app.apk",
            "https://evil-codemagic.io/app.apk",
            "https://other.invalid/app.apk",
            "https://user@storage.googleapis.com/app.apk",
            "https://storage.googleapis.com:8443/app.apk",
            "https://storage.googleapis.com:invalid/app.apk",
        ]:
            with self.subTest(rejected=url):
                artifact = {"name": "app.apk", "short_lived_download_url": url}
                with self.assertRaisesRegex(ProviderError, "Unexpected signed artifact origin"):
                    publisher.artifact_url(artifact)

    def test_safe_error_summary_preserves_reason_and_redacts_urls(self):
        publisher = importlib.import_module("publish_approved_android")
        err = ProviderError(
            "Download failed for https://storage.googleapis.com/bucket/a.apk?Signature=secret123"
        )
        summary = publisher.safe_error_summary(err)
        self.assertIn("Download failed for <redacted-url>", summary)
        self.assertNotIn("secret123", summary)
        self.assertNotIn("storage.googleapis.com", summary)

        summary = publisher.safe_error_summary(ProviderError(
            "Download failed for HTTPS://example.invalid/file with ghp_synthetic"
        ))
        self.assertIn("Download failed for <redacted-url> with <redacted-token>", summary)

    def test_only_publisher_validation_reasons_are_logged_for_value_errors(self):
        publisher = importlib.import_module("publish_approved_android")
        summary = publisher.safe_error_summary(ValueError("untrusted provider data"))
        self.assertNotIn("untrusted provider data", summary)
        self.assertIn("(ValueError)", summary)
        reason = "Existing release artifacts differ; refusing modification"
        self.assertIn(reason, publisher.safe_error_summary(publisher.ReleaseValidationError(reason)))

    def test_play_rejection_or_upload_hold_schedules_direct_android_build_without_play_upload(self):
        from test_release_train_coordinator import NOW, snapshot

        # Case 1: Google Play rejected a configured release.
        snap = snapshot()
        snap["android"] = {
            "production": [{"number": 10, "version": "1.0.29", "sha": "b" * 40, "ci_verified": True}],
            "internal": [],
            "error": "Google Play rejected production release(s) 20",
            "play_rejected": [20],
            "lifecycle_complete": True,
            "managed_publishing": "off",
        }
        plan = plan_tick(snap, {}, {"ios": "off", "android": "production"})
        self.assertEqual(
            plan["actions"],
            [{"kind": "build", "platform": "android", "sha": SOURCE, "attempt": 1, "skip_play_upload": True}],
        )
        self.assertTrue(any("rejected" in e for e in plan["errors"]), plan["errors"])
        self.assertTrue(any("skipping Google Play upload" in r for r in plan["reasons"]), plan["reasons"])

        # Cadence is respected (12h spacing since previous build).
        recent_state = {"last_build_started": {"android": NOW - 3600}}
        spaced = plan_tick(snap, recent_state, {"ios": "off", "android": "production"})
        self.assertEqual(spaced["actions"], [])

        # Case 2: Play upload hold (android-upload:950) still allows direct builds at production.
        snap_ok = snapshot()
        held_state = {"holds": {"android": "android-upload:950"}}
        held_plan = plan_tick(snap_ok, held_state, {"ios": "off", "android": "production"})
        self.assertEqual(
            held_plan["actions"],
            [{"kind": "build", "platform": "android", "sha": SOURCE, "attempt": 1, "skip_play_upload": True}],
        )
        # Non-upload holds (e.g. play-production ambiguous) stay fully held.
        other_hold = plan_tick(snap_ok, {"holds": {"android": "play-production:android:941"}}, {"ios": "off", "android": "production"})
        self.assertEqual(other_hold["actions"], [])

        # Level below production does not trigger direct-distribution builds.
        build_level = plan_tick(snap_ok, held_state, {"ios": "off", "android": "build"})
        self.assertEqual(build_level["actions"], [])
