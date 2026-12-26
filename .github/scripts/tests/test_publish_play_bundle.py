"""The native Android artifact retains one source-bound localized note bundle."""
import copy
import hashlib
import json
import os
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest.mock import Mock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "mobile" / "scripts"))

import publish_play_bundle
from release_train.providers import ConsoleReviewRequired, DeferredReview, Play, ProviderError
from release_train_fakes import TRANSLATED_SEARCH_NOTES, MemoryLedgerStore, write_android_bundle

SOURCE = 'a' * 40


def android_bundle():
    from release_train.release_notes import PLAY_LOCALES
    return {'schema': 1, 'platform': 'android', 'source_sha': SOURCE,
            'baseline': {'version': '1.0.0', 'sha': 'b' * 40}, 'locales': [],
            'testflight': [], 'app_store': [],
            'google_play': [{'language': lang, 'text': TRANSLATED_SEARCH_NOTES[lang]}
                            for lang in PLAY_LOCALES],
            'changes': [], 'policy_sha256': 'c' * 64}


class RecordingPlay:
    def __init__(self):
        self.calls = []
        self.deferred = False

    def upload(self, path, number, digest, *, notes=None, allow_console_review=False):
        self.calls.append((path, number, digest, notes))
        if self.deferred:
            raise DeferredReview('Review in progress')


class PublishBundleTest(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        old = Path.cwd()
        os.chdir(self.directory.name)
        self.addCleanup(os.chdir, old)
        Path('build/shorebird').mkdir(parents=True)
        Path('build/shorebird/android_release.env').write_text(
            'SHOREBIRD_BUILD_NAME=1.0.1\nSHOREBIRD_BUILD_NUMBER=123\n'
            'SHOREBIRD_RELEASE_VERSION=1.0.1+123\nRELEASE_SOURCE_SHA=' + SOURCE + '\n')
        artifacts = Path('build/app/outputs/bundle/release')
        artifacts.mkdir(parents=True)
        self.aab = artifacts / 'app.aab'
        write_android_bundle(self.aab)
        self.ledger = MemoryLedgerStore()
        self.play = RecordingPlay()
        self.env = {'CM_BUILD_ID': 'synthetic-build', 'RELEASE_NOTES_BUNDLE': json.dumps(android_bundle())}
        self.sha_patch = patch.object(publish_play_bundle.subprocess, 'check_output', return_value=SOURCE)
        self.sha_patch.start()
        self.addCleanup(self.sha_patch.stop)

    def publish(self):
        publish_play_bundle.publish_bundle(self.env, ledger=self.ledger, play=self.play)

    def play_requiring_console_submission(self):
        request = Mock(side_effect=[
            {"id": "edit-1"},
            {"versionCode": 123},
            {},
            ConsoleReviewRequired("Google Play requires submission from Play Console"),
            {"id": "edit-1"},
        ])
        self.play = Play("synthetic", request=request)
        return request

    def test_play_receives_the_checked_bytes_even_if_the_file_is_replaced(self):
        expected = self.aab.read_bytes()
        request = Mock(side_effect=[{"id": "edit"}, {"versionCode": 123}, {}, {}])
        self.play = Play("fixture", request=request)
        check = publish_play_bundle.verify_flutter_libraries

        def replace_after_check(source):
            check(source)
            write_android_bundle(self.aab, omit="base/lib/x86_64/libflutter.so")

        with patch.object(publish_play_bundle, "verify_flutter_libraries", replace_after_check):
            self.publish()
        self.assertEqual(request.call_args_list[1].args[3], expected)
        self.assertEqual(self.ledger.files["artifacts/android/123.json"]["digest"], hashlib.sha256(expected).hexdigest())

    def assert_only_rejection_recorded(self):
        claim = "artifacts/android-identities/123.json"
        self.assertEqual(self.ledger.files[claim]["number"], 123)
        self.assertEqual(set(self.ledger.files), {claim, "uploads/android/123.invalid.json"})
        self.assertEqual(self.ledger.files["uploads/android/123.invalid.json"], {
            "number": 123, "status": "failed", "reason": "invalid-bundle",
        })

    def test_overlapping_publishers_cannot_disagree_about_a_number(self):
        valid = self.aab.read_bytes()
        write_android_bundle(self.aab, omit="base/lib/x86_64/libflutter.so")
        invalid = self.aab.read_bytes()
        verify = publish_play_bundle.verify_flutter_libraries
        for winner, loser in ((valid, invalid), (invalid, valid)):
            with self.subTest(valid_wins=winner == valid):
                self.ledger = MemoryLedgerStore()
                self.play.calls.clear()
                self.aab.write_bytes(loser)

                def interleave(payload):
                    if payload == loser:
                        self.aab.write_bytes(winner)
                        if winner == valid:
                            self.publish()
                        else:
                            with self.assertRaisesRegex(ProviderError, "libflutter.so"):
                                self.publish()
                    verify(payload)

                with patch.object(publish_play_bundle, "verify_flutter_libraries", interleave):
                    with self.assertRaisesRegex(ProviderError, "identity is already spent|already rejected"):
                        self.publish()
                if winner == valid:
                    self.assertNotIn("uploads/android/123.invalid.json", self.ledger.files)
                    self.assertEqual(self.ledger.files["uploads/android/123.json"]["status"], "uploaded")
                    self.assertEqual(len(self.play.calls), 1)
                else:
                    self.assert_only_rejection_recorded()
                    self.assertFalse(self.play.calls)

    def test_legacy_upload_receipt_protects_a_partially_restored_ledger(self):
        self.publish()
        path = "uploads/android/123.json"
        receipt = self.ledger.read_json(path)
        self.ledger = MemoryLedgerStore({path: receipt})
        self.env["CM_BUILD_ID"] = "different-build"
        with self.assertRaisesRegex(ProviderError, "identity is already spent"):
            self.publish()
        self.env["CM_BUILD_ID"] = receipt["build_id"]
        write_android_bundle(self.aab, omit="base/lib/x86_64/libflutter.so")
        with self.assertRaisesRegex(ProviderError, "identity is already spent"):
            self.publish()
        self.assertFalse(self.ledger.creates)
        self.assertEqual(len(self.play.calls), 1)

    def test_overlapping_identical_publishers_do_not_repeat_a_completed_upload(self):
        retain = publish_play_bundle.retain_downloads

        def interleave(*args):
            with patch.object(publish_play_bundle, "retain_downloads", retain):
                with self.assertRaisesRegex(ProviderError, "pending or interrupted"):
                    self.publish()

        with patch.object(publish_play_bundle, "retain_downloads", interleave):
            self.publish()
        self.publish()  # A completed receipt can now be reused.
        self.assertEqual(len(self.play.calls), 1)

    def test_second_publisher_cannot_submit_while_the_first_is_in_flight(self):
        first_upload = self.play.upload

        def interleave(*args, **kwargs):
            with patch.object(self.play, "upload", first_upload):
                with self.assertRaisesRegex(ProviderError, "pending or interrupted"):
                    self.publish()
            first_upload(*args, **kwargs)

        with patch.object(self.play, "upload", interleave):
            self.publish()
        self.assertEqual(len(self.play.calls), 1)

    def test_receipt_with_unusable_time_cannot_reset_the_distribution_wait(self):
        self.publish()
        path = "uploads/android/123.json"
        receipt = self.ledger.read_json(path)
        for stamp in (None, "invalid", "2026-10-15"):
            with self.subTest(stamp=stamp):
                self.ledger = MemoryLedgerStore({path: receipt | {"recorded_at": stamp}})
                with self.assertRaisesRegex(ProviderError, "recording time"):
                    self.publish()
                self.assertFalse(self.ledger.creates)

    def test_manifest_alone_prevents_a_conflicting_claim_or_rejection(self):
        self.env["RELEASE_TRAIN_SCHEDULED"] = "true"
        path = "artifacts/android-downloads/123.json"
        manifest = {"number": 123, "sha": SOURCE, "version": "1.0.1", "build_id": "original"}
        for missing in (None, "base/lib/arm64-v8a/libflutter.so"):
            with self.subTest(missing=missing):
                self.ledger = MemoryLedgerStore({path: manifest})
                write_android_bundle(self.aab, omit=missing)
                with self.assertRaisesRegex(ProviderError, "identity is already spent"):
                    self.publish()
                self.assertFalse(self.ledger.creates)
                self.assertFalse(self.play.calls)

    def test_receipt_only_recovery_preserves_notes_and_never_repeats_success(self):
        original = android_bundle()
        updated = copy.deepcopy(original)
        updated["google_play"][0]["text"] = "Different release notes"
        path = "uploads/android/123.json"
        self.publish()
        receipt = self.ledger.read_json(path)
        receipt["recorded_at"] = "2026-10-15T00:00:00+00:00"
        self.env["RELEASE_NOTES_BUNDLE"] = json.dumps(updated)
        for status in ("deferred", "uploaded"):
            with self.subTest(status=status):
                self.ledger = MemoryLedgerStore({path: receipt | {"status": status}})
                self.play.calls.clear()
                self.publish()
                self.assertFalse(self.play.calls)
                self.assertEqual(json.loads(Path("build/shorebird/android_upload.json").read_text())["status"], status)
                restored = self.ledger.read_json("artifacts/android/123.json")
                self.assertEqual(restored["recorded_at"], receipt["recorded_at"])
                self.assertEqual(restored["release_notes"], original)
                self.assertNotIn("status", restored)

    def test_authorization_failure_leaves_the_original_build_retryable(self):
        self.env["GCLOUD_SERVICE_ACCOUNT_CREDENTIALS"] = "fixture"
        self.env["RELEASE_TRAIN_SCHEDULED"] = "true"
        root = Path("build/app/outputs/apk/release")
        root.mkdir(parents=True)
        for abi in ("armeabi-v7a", "arm64-v8a"):
            (root / f"app-{abi}-release.apk").write_bytes(b"standalone apk")
        with patch.object(publish_play_bundle, "play_token", side_effect=ProviderError("offline")):
            with self.assertRaisesRegex(ProviderError, "offline"):
                publish_play_bundle.publish_bundle(self.env, ledger=self.ledger)
        self.assertFalse(self.ledger.files)
        self.publish()
        self.assertEqual(len(self.play.calls), 1)

    def test_identity_only_replay_cannot_submit_to_play_again(self):
        self.publish()
        path = "artifacts/android-identities/123.json"
        self.ledger = MemoryLedgerStore({path: self.ledger.read_json(path)})

        with self.assertRaisesRegex(ProviderError, "Reconcile with Play"):
            self.publish()

        self.assertFalse(self.ledger.creates)
        self.assertEqual(len(self.play.calls), 1)

    def test_publisher_with_interrupted_retention_requires_reconciliation(self):
        with patch.object(publish_play_bundle, "retain_downloads", side_effect=OSError("offline")):
            with self.assertRaisesRegex(OSError, "offline"):
                self.publish()
        self.assertEqual(set(self.ledger.files), {"artifacts/android-identities/123.json"})
        with self.assertRaisesRegex(ProviderError, "Reconcile with Play"):
            self.publish()
        self.assertFalse(self.play.calls)

    def test_matching_manifest_alone_cannot_reject_replacement_bundle_bytes(self):
        self.env["RELEASE_TRAIN_SCHEDULED"] = "true"
        apk_root = Path("build/app/outputs/apk/release")
        apk_root.mkdir(parents=True)
        for abi in ("armeabi-v7a", "arm64-v8a"):
            (apk_root / f"app-{abi}-release.apk").write_bytes(b"standalone apk")
        self.publish()
        path = "artifacts/android-downloads/123.json"
        self.ledger = MemoryLedgerStore({path: self.ledger.read_json(path)})
        write_android_bundle(self.aab, omit="base/lib/x86_64/libflutter.so")

        for skip_play in ("false", "true"):
            with self.subTest(skip_play=skip_play):
                self.env["SKIP_PLAY_UPLOAD"] = skip_play
                with self.assertRaisesRegex(ProviderError, "original bundle identity"):
                    self.publish()
                self.assertFalse(self.ledger.creates)
        self.assertEqual(len(self.play.calls), 1)

    def test_legacy_artifact_alone_protects_the_original_bundle(self):
        self.publish()
        path = "artifacts/android/123.json"
        self.ledger = MemoryLedgerStore({path: self.ledger.read_json(path)})
        write_android_bundle(self.aab, omit="base/lib/arm64-v8a/libflutter.so")
        with self.assertRaisesRegex(ProviderError, "identity is already spent"):
            self.publish()
        self.assertFalse(self.ledger.creates)

    def test_matching_manifest_alone_does_not_authorize_a_second_upload(self):
        self.env["RELEASE_TRAIN_SCHEDULED"] = "true"
        apk_root = Path("build/app/outputs/apk/release")
        apk_root.mkdir(parents=True)
        for abi in ("armeabi-v7a", "arm64-v8a"):
            (apk_root / f"app-{abi}-release.apk").write_bytes(b"standalone apk")
        self.publish()
        path = "artifacts/android-downloads/123.json"
        manifest = self.ledger.read_json(path)
        self.ledger = MemoryLedgerStore({path: manifest})
        self.env.pop("RELEASE_NOTES_BUNDLE")
        with self.assertRaisesRegex(ProviderError, "manifest alone"):
            self.publish()
        self.assertFalse(self.ledger.creates)
        self.assertEqual(len(self.play.calls), 1)

    def test_interrupted_rejection_still_excludes_the_build_from_play(self):
        from release_train import runner
        from release_train.providers import BeforeStoreMutationError

        write_android_bundle(self.aab, omit="base/lib/x86_64/libflutter.so")
        error = publish_play_bundle.LedgerError("interrupted")
        with patch.object(publish_play_bundle, "record_android_rejection", side_effect=error):
            with self.assertRaises(publish_play_bundle.LedgerError):
                self.publish()
        self.assertEqual(set(self.ledger.files), {"artifacts/android-identities/123.json"})
        self.assertFalse(self.play.calls)
        self.assert_rejected_on_internal(interrupted=True)
        runtime = runner.Runtime.__new__(runner.Runtime)
        runtime.ledger = self.ledger
        with self.assertRaisesRegex(BeforeStoreMutationError, "rejected Android build"):
            runtime.check_play_rejection(123)

    def test_rejected_initial_upload_cannot_be_promoted_from_internal(self):
        write_android_bundle(self.aab, omit="base/lib/armeabi-v7a/libflutter.so")
        with self.assertRaisesRegex(ProviderError, "libflutter.so"):
            self.publish()
        self.assert_rejected_on_internal()

    def test_different_bytes_cannot_reject_an_already_published_number(self):
        self.publish()
        original = copy.deepcopy(self.ledger.files)
        write_android_bundle(self.aab, omit="base/lib/x86_64/libflutter.so")
        with self.assertRaisesRegex(ProviderError, "identity is already spent"):
            self.publish()
        self.assertEqual(self.ledger.files, original)
        self.assertEqual(len(self.play.calls), 1)

    def test_receipt_restored_during_retention_prevents_duplicate_submission(self):
        self.publish()
        path = "uploads/android/123.json"
        receipt = self.ledger.read_json(path)
        for restored in (receipt, receipt | {"build_id": "other"}):
            with self.subTest(build=restored["build_id"]):
                self.ledger = MemoryLedgerStore()

                def restore(*args):
                    self.ledger.files[path] = restored

                with patch.object(publish_play_bundle, "retain_downloads", restore):
                    if restored == receipt:
                        self.publish()
                    else:
                        with self.assertRaisesRegex(ProviderError, "identity is already spent"):
                            self.publish()
                self.assertEqual(len(self.play.calls), 1)

    def test_rejection_during_retention_blocks_the_first_play_upload(self):
        cached = self.ledger.paths()

        def paths(*, refresh=False):
            nonlocal cached
            if refresh:
                cached = frozenset(self.ledger.files)
            return cached

        def retain(*args):
            publish_play_bundle.record_android_rejection(self.ledger, 123)

        with (patch.object(self.ledger, "paths", paths),
              patch.object(publish_play_bundle, "retain_downloads", side_effect=retain)):
            with self.assertRaisesRegex(ProviderError, "already rejected"):
                self.publish()
        self.assertFalse(self.play.calls)
        self.assertNotIn("uploads/android/123.json", self.ledger.files)

    def test_valid_replacement_cannot_reuse_a_rejected_number(self):
        write_android_bundle(self.aab, omit="base/lib/x86_64/libflutter.so")
        with self.assertRaisesRegex(ProviderError, "libflutter.so"):
            self.publish()
        write_android_bundle(self.aab)
        with self.assertRaisesRegex(ProviderError, "already rejected"):
            self.publish()
        self.assert_only_rejection_recorded()
        self.assertFalse(self.play.calls)

    def test_direct_build_rejection_survives_missing_apk(self):
        self.env.update(RELEASE_TRAIN_SCHEDULED="true", SKIP_PLAY_UPLOAD="true")
        write_android_bundle(self.aab, omit="base/lib/x86_64/libflutter.so")
        with self.assertRaisesRegex(ProviderError, "Both original signed ARM APKs"):
            self.publish()
        self.assert_only_rejection_recorded()
        self.assert_rejected_on_internal()

    def assert_rejected_on_internal(self, *, interrupted=False):
        from release_train import runner
        from test_release_train_coordinator import snapshot

        snap = snapshot()
        snap["changes"]["android"] = False
        snap["android"]["production"] = [{"number": 122, "version": "1.0.0"}]
        snap["android"]["internal"] = [
            {"number": 123, "version": "1.0.1", "sha": SOURCE, "ci_verified": True},
        ]
        state = runner.observe(snap, {})
        runner.reconcile_android_uploads(state, snap, self.ledger)
        if not interrupted:
            runner.acknowledge(state, "android-upload:123", snap)
        snap["now"] += 72 * 3600
        state = runner.observe(snap, state)
        runner.reconcile_android_uploads(state, snap, self.ledger)
        levels = {"android": "production"}
        self.assertFalse(runner.plan_tick(snap, state, levels)["actions"])
        snap["android"]["internal"][0].pop("play_bundle_rejected", None)
        clean = state | {"invalid_android_uploads": [], "holds": {}}
        self.assertEqual(runner.plan_tick(snap, clean, levels)["actions"][0]["kind"], "play-production")

    def test_missing_engine_or_app_blocks_publication_before_retention(self):
        for abi in ("armeabi-v7a", "arm64-v8a", "x86_64"):
            for library in ("libflutter.so", "libapp.so"):
                name = f"base/lib/{abi}/{library}"
                with self.subTest(name=name):
                    self.ledger = MemoryLedgerStore()
                    write_android_bundle(self.aab, omit=name)
                    with self.assertRaisesRegex(ProviderError, name):
                        self.publish()
                    self.assert_only_rejection_recorded()
                    self.assertFalse(self.play.calls)

    def test_mislabeled_or_empty_library_cannot_satisfy_an_abi(self):
        with zipfile.ZipFile(self.aab) as bundle:
            arm32 = "base/lib/armeabi-v7a/libflutter.so"
            arm64 = "base/lib/arm64-v8a/libflutter.so"
            x86_64 = "base/lib/x86_64/libflutter.so"
            header = bundle.read(arm64)
            cases = (
                (arm64, header[:4] + b"\x01" + header[5:]),  # wrong class, same machine
                (arm64, header[:5] + b"\x02" + header[6:]),  # big-endian
                (arm64, header[:16] + b"\x02\x00" + header[18:]),  # ET_EXEC
                (arm64, b""),
                (arm64, header[:20]),
                (arm64, header[:63]),
                (arm32, bundle.read(arm32)[:51]),
                (arm64, bundle.read(arm32)),
                (arm32, bundle.read(arm64)),
                (arm64, bundle.read(x86_64)),
            )
        for name, data in cases:
            with self.subTest(name=name, header=data[:20]):
                self.ledger = MemoryLedgerStore()
                write_android_bundle(self.aab, replace={name: data})
                with self.assertRaisesRegex(ProviderError, name):
                    self.publish()
                self.assert_only_rejection_recorded()
                self.assertFalse(self.play.calls)

    def test_scheduled_build_rejects_incomplete_bundle_before_recording_downloads(self):
        self.env["RELEASE_TRAIN_SCHEDULED"] = "true"
        apk_root = Path("build/app/outputs/apk/release")
        apk_root.mkdir(parents=True)
        for abi in ("armeabi-v7a", "arm64-v8a"):
            (apk_root / f"app-{abi}-release.apk").write_bytes(b"standalone apk")
        write_android_bundle(self.aab, omit="base/lib/x86_64/libflutter.so")
        with self.assertRaisesRegex(ProviderError, "base/lib/x86_64/libflutter.so"):
            self.publish()
        self.assert_only_rejection_recorded()
        self.assertFalse(self.play.calls)

    def test_unreadable_compressed_library_stops_before_retention(self):
        import lzma
        import zlib

        for error in (zlib.error("deflate"), OSError("bzip2"), lzma.LZMAError("lzma")):
            with self.subTest(error=error), patch.object(zipfile.ZipExtFile, "read", side_effect=error):
                with self.assertRaisesRegex(ProviderError, "Unreadable Android library"):
                    self.publish()
        self.assert_only_rejection_recorded()
        self.assertFalse(self.play.calls)

    def test_corrupt_bundle_stops_before_retention(self):
        self.aab.write_bytes(b"invalid archive")
        with self.assertRaisesRegex(ProviderError, "Unreadable Android app bundle"):
            self.publish()
        self.assert_only_rejection_recorded()
        self.assertFalse(self.play.calls)

    def test_manual_upload_commits_without_sending_for_review(self):
        request = self.play_requiring_console_submission()
        with self.assertLogs("release_train.providers", level="WARNING") as logs:
            self.publish()
        commit_urls = [call.args[1] for call in request.call_args_list
                       if ":commit" in call.args[1]]
        self.assertEqual(len(commit_urls), 2)
        self.assertIn("changesNotSentForReview=true", commit_urls[1])
        self.assertIn("submit it for review in Play Console", logs.output[0])
        self.assertEqual(self.ledger.files["uploads/android/123.json"]["status"], "uploaded")

    def test_scheduled_upload_records_console_submission_error_without_retrying(self):
        apk_root = Path('build/app/outputs/apk/release')
        apk_root.mkdir(parents=True)
        for name in ('app-arm64-v8a-release.apk', 'app-armeabi-v7a-release.apk'):
            (apk_root / name).write_bytes(name.encode())
        self.env["RELEASE_TRAIN_SCHEDULED"] = "true"
        request = self.play_requiring_console_submission()
        with self.assertRaises(ConsoleReviewRequired):
            self.publish()
        commit_urls = [call.args[1] for call in request.call_args_list
                       if ":commit" in call.args[1]]
        self.assertEqual(len(commit_urls), 1)
        self.assertNotIn("changesNotSentForReview", commit_urls[0])
        self.assertEqual(self.ledger.files["uploads/android/123.json"]["status"], "failed")
        self.assertIn("artifacts/android-downloads/123.json", self.ledger.files)

    def test_provider_failure_retains_private_diagnostic_with_original_artifact(self):
        self.play.upload = Mock(side_effect=ProviderError(
            'Google Play internal track failed: HTTP 400',
            diagnostic={'code': 400, 'message': 'private provider detail'}))
        with self.assertRaises(ProviderError):
            self.publish()
        failure = self.ledger.files['uploads/android/123.json']
        self.assertEqual(failure['status'], 'failed')
        self.assertEqual(failure['diagnostic']['message'], 'private provider detail')
        self.assertEqual(failure['digest'], self.ledger.files['artifacts/android/123.json']['digest'])
        self.assertEqual(self.play.upload.call_count, 1)

    def test_native_upload_retains_complete_bundle_and_passes_every_locale(self):
        self.publish()
        bundle = json.loads(self.env['RELEASE_NOTES_BUNDLE'])
        self.assertEqual(self.ledger.files['artifacts/android/123.json'].get('release_notes'), bundle)
        self.assertEqual(self.play.calls[0][3], bundle['google_play'])
        self.assertEqual(self.ledger.files['uploads/android/123.json']['release_notes'], bundle)

    def test_different_source_or_missing_locale_fails_before_record_or_upload(self):
        for invalid in ['source', 'locale']:
            bundle = android_bundle()
            if invalid == 'source':
                bundle['source_sha'] = 'd' * 40
            else:
                bundle['google_play'].pop()
            self.env['RELEASE_NOTES_BUNDLE'] = json.dumps(bundle)
            with self.subTest(invalid=invalid), self.assertRaises(ProviderError):
                self.publish()
            self.assertFalse(self.ledger.creates)
            self.assertFalse(self.play.calls)

    def test_deferred_retry_keeps_original_notes_and_is_owned_by_the_train(self):
        from release_train import runner

        original = android_bundle()
        self.play.deferred = True
        self.publish()
        updated = copy.deepcopy(original)
        updated['baseline'] = {'version': '1.0.1', 'sha': 'e' * 40}
        updated['google_play'][0]['text'] = 'Different release notes'
        self.env['RELEASE_NOTES_BUNDLE'] = json.dumps(updated)
        self.play.deferred = False
        self.publish()
        self.assertEqual([call[3] for call in self.play.calls], [original['google_play']])
        state = {}
        runner.reconcile_android_uploads(state, {"android": {"lifecycle_complete": True}}, self.ledger)
        self.assertEqual(state["deferred_android"]["number"], 123)
        self.assertEqual(self.ledger.files['artifacts/android/123.json']['release_notes'], original)

    def test_legacy_retained_artifact_without_notes_stops_before_retry(self):
        self.publish()
        del self.ledger.files['artifacts/android/123.json']['release_notes']
        self.play.calls.clear()
        with self.assertRaises(ProviderError):
            self.publish()
        self.assertFalse(self.play.calls)

    def test_skip_play_upload_retains_apks_and_metadata_without_touching_google_play(self):
        apk_root = Path('build/app/outputs/apk/release')
        apk_root.mkdir(parents=True)
        for name in ('app-arm64-v8a-release.apk', 'app-armeabi-v7a-release.apk'):
            (apk_root / name).write_bytes(name.encode())
        self.env['RELEASE_TRAIN_SCHEDULED'] = 'true'
        self.env['SKIP_PLAY_UPLOAD'] = 'true'
        self.publish()
        self.assertEqual(self.play.calls, [])
        self.assertIn('artifacts/android-downloads/123.json', self.ledger.files)
        retained = self.ledger.read_json('artifacts/android/123.json')
        self.assertTrue(retained['play_upload_skipped'])
        self.assertNotIn('uploads/android/123.json', self.ledger.files)
        receipt = json.loads(Path('build/shorebird/android_upload.json').read_text())
        self.assertEqual(receipt['status'], 'skipped_play_blocked')
        self.assertEqual(receipt['number'], 123)

    def test_skip_play_upload_requires_scheduled_release_train(self):
        self.env['RELEASE_TRAIN_SCHEDULED'] = 'false'
        self.env['SKIP_PLAY_UPLOAD'] = 'true'
        with self.assertRaisesRegex(ProviderError, 'SKIP_PLAY_UPLOAD'):
            self.publish()
        self.assertEqual(self.play.calls, [])
        self.assertFalse(self.ledger.creates)

    def test_manifest_only_replay_with_skip_play_upload_cannot_grant_retry_eligibility(self):
        apk_root = Path('build/app/outputs/apk/release')
        apk_root.mkdir(parents=True)
        for name in ('app-arm64-v8a-release.apk', 'app-armeabi-v7a-release.apk'):
            (apk_root / name).write_bytes(name.encode())
        self.env['RELEASE_TRAIN_SCHEDULED'] = 'true'
        self.publish()
        downloads = 'artifacts/android-downloads/123.json'
        manifest = self.ledger.read_json(downloads)
        # Restore only the APK manifest from a completed upload, then replay
        # the same job with SKIP_PLAY_UPLOAD=true.
        self.env['SKIP_PLAY_UPLOAD'] = 'true'
        for restored in (manifest, manifest | {'play_upload_skipped': True}):
            self.ledger = MemoryLedgerStore({downloads: restored})
            with self.assertRaisesRegex(ProviderError, 'original Play skip decision'):
                self.publish()
            self.assertFalse(self.ledger.creates)
        self.assertEqual(len(self.play.calls), 1)

    def test_rejected_identity_alone_blocks_a_bundle_that_now_passes_verification(self):
        self.publish()
        claim = 'artifacts/android-identities/123.json'
        identity = self.ledger.read_json(claim) | {'play_bundle_error': 'missing library'}
        self.ledger = MemoryLedgerStore({claim: identity})
        with self.assertRaisesRegex(ProviderError, 'already rejected'):
            self.publish()
        self.assertFalse(self.ledger.creates)
        self.assertEqual(len(self.play.calls), 1)

    def test_non_skipped_identity_blocks_replay_with_skip_play_upload(self):
        apk_root = Path('build/app/outputs/apk/release')
        apk_root.mkdir(parents=True)
        for name in ('app-arm64-v8a-release.apk', 'app-armeabi-v7a-release.apk'):
            (apk_root / name).write_bytes(name.encode())
        self.env['RELEASE_TRAIN_SCHEDULED'] = 'true'
        self.publish()
        claim = 'artifacts/android-identities/123.json'
        downloads = 'artifacts/android-downloads/123.json'
        self.ledger = MemoryLedgerStore({
            claim: self.ledger.read_json(claim),
            downloads: self.ledger.read_json(downloads),
        })
        self.env['SKIP_PLAY_UPLOAD'] = 'true'
        with self.assertRaisesRegex(ProviderError, 'original Play skip decision'):
            self.publish()
        del self.ledger.files[downloads]
        with self.assertRaisesRegex(ProviderError, 'identity is already spent'):
            self.publish()
        self.assertNotIn('artifacts/android/123.json', self.ledger.files)

    def test_interrupted_skip_play_upload_recovers_with_skip_bound_identity(self):
        apk_root = Path('build/app/outputs/apk/release')
        apk_root.mkdir(parents=True)
        for name in ('app-arm64-v8a-release.apk', 'app-armeabi-v7a-release.apk'):
            (apk_root / name).write_bytes(name.encode())
        self.env['RELEASE_TRAIN_SCHEDULED'] = 'true'
        self.env['SKIP_PLAY_UPLOAD'] = 'true'
        self.publish()
        claim = 'artifacts/android-identities/123.json'
        downloads = 'artifacts/android-downloads/123.json'
        self.assertTrue(self.ledger.read_json(claim)['play_upload_skipped'])
        # Simulate crash after writing claim + APK manifest, before artifacts/android/123.json.
        self.ledger = MemoryLedgerStore({
            claim: self.ledger.read_json(claim),
            downloads: self.ledger.read_json(downloads),
        })
        self.publish()
        self.assertTrue(self.ledger.read_json('artifacts/android/123.json')['play_upload_skipped'])
        self.assertEqual(self.play.calls, [])
