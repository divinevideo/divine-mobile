import copy
import http.client
import io
import json
import tempfile
import unittest
import urllib.error
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path
from unittest.mock import Mock, patch
from urllib.parse import parse_qs, urlparse

import release_train_fakes  # adds repository scripts to sys.path
from release_train.providers import ProviderError
from release_train import runner
from release_train.runner import execute_plan, reconcile_operations


class Store:
    def __init__(self):
        self.saves = []

    def save(self, state):
        self.saves.append(copy.deepcopy(state))


class Provider:
    def __init__(self, store):
        self.store = store
        self.calls = []

    def execute(self, action, state, snapshot):
        self.calls.append(action)
        assert self.store.saves[-1]["operations"][action["key"]]["status"] == "started"
        raise ProviderError("ambiguous")


class RunnerTest(unittest.TestCase):
    @patch("release_train.runner.subprocess.check_output", return_value="version: 1.0.30+820")
    def test_play_ahead_waits_for_ios_but_equal_version_allows_new_codes(self, _):
        ledger = release_train_fakes.MemoryLedgerStore({"allocations/claims/1.0.42/app-store.json": {}})
        android = {"kind": "build", "platform": "android", "sha": "a" * 40}
        ios = {"kind": "build", "platform": "ios", "sha": "a" * 40}
        ahead = {"version": "1.0.47"}
        promotion = {"kind": "play-production", "platform": "android", "build": ahead}
        for key in ("actions", "proposed"):
            for case in ("published", "pending", "same tick", "equal"):
                with self.subTest(key=key, case=case):
                    data = {"production": [ahead if case == "published" else {"version": "1.0.43"}]}
                    if case == "pending":
                        data["releases"] = [{"track": "production", "state": "IN_REVIEW", "builds": [ahead]}]
                    others = [ios, promotion] if case == "same tick" else [ios]
                    plan = {key: [android, *others], "reasons": [], "errors": []}
                    runner.screen_build_versions(plan, {"android": data}, ledger)
                    self.assertEqual(plan[key], [android, ios] if case == "equal" else others)
                    self.assertEqual(plan["errors"], [])

    def test_credential_refresh_failure_does_not_consume_attempt_or_hold_queue(self):
        class PreparationFailure(Provider):
            def prepare_build(self, action, snapshot):
                raise ProviderError('credential storage unavailable')
        store = Store()
        provider = PreparationFailure(store)
        state = {}
        plan = {'actions': [{'kind': 'build', 'platform': 'ios', 'sha': 'a' * 40, 'attempt': 1}]}
        execute_plan(plan, state, {}, store, provider)
        self.assertFalse(state.get('operations'))
        self.assertFalse(state.get('attempts'))
        self.assertFalse(state.get('holds'))
        self.assertFalse(state.get('last_build_started'))
        self.assertFalse(provider.calls)
        self.assertIn('credential storage unavailable', plan['errors'][0])

    def test_intent_is_durable_before_call_and_ambiguous_is_not_retried(self):
        store = Store()
        provider = Provider(store)
        state = {}
        action = {"kind": "build", "platform": "ios", "sha": "a" * 40, "attempt": 1}
        execute_plan({"actions": [action]}, state, {}, store, provider)
        self.assertEqual(len(provider.calls), 1)
        execute_plan({"actions": [action]}, state, {}, store, provider)
        self.assertEqual(len(provider.calls), 1)
        self.assertTrue(state["holds"]["ios"])

    def test_direct_build_timeout_cannot_clear_invalid_bundle_hold(self):
        for recovery in ("discovered", "acknowledged"):
            with self.subTest(recovery=recovery):
                store = Store()
                provider = Provider(store)  # Dispatch times out after intent is saved.
                upload_hold = "android-upload:10"
                state = {"invalid_android_uploads": [10], "resolved_android_uploads": [10],
                         "holds": {"android": upload_hold}}
                action = {"kind": "build", "platform": "android", "sha": "b" * 40,
                          "attempt": 1, "skip_play_upload": True}
                execute_plan({"actions": [action]}, state, {}, store, provider)
                state = store.saves[-1]
                build_hold = runner.operation_key(action)
                self.assertEqual(state["holds"]["android"], build_hold)
                if recovery == "discovered":
                    reconcile_operations(state, {"cm": [action | {"id": "123", "status": "finished"}]})
                else:
                    runner.acknowledge(state, build_hold, {})
                self.assertEqual(state["holds"].get("android"), upload_hold)
                ordinary = {"kind": "build", "platform": "android", "sha": "c" * 40, "attempt": 1}
                execute_plan({"actions": [ordinary]}, state, {}, store, provider)
                self.assertEqual(len(provider.calls), 1)
                runner.acknowledge(state, upload_hold, {})
                reconcile_operations(state, {})
                self.assertNotIn("android", state["holds"])

    def test_build_start_reconciles_by_durable_label(self):
        state = {
            "operations": {
                "build:ios:" + ("a" * 40) + ":1": {
                    "status": "started",
                    "action": {
                        "kind": "build",
                        "platform": "ios",
                        "sha": "a" * 40,
                        "attempt": 1,
                    },
                }
            }
        }
        snapshot = {
            "cm": [
                {
                    "platform": "ios",
                    "sha": "a" * 40,
                    "attempt": 1,
                    "status": "finished",
                    "id": "123",
                }
            ]
        }
        reconcile_operations(state, snapshot)
        self.assertEqual(next(iter(state["operations"].values()))["status"], "done")
        self.assertEqual(state["attempts"]["ios"]["a" * 40]["status"], "finished")


    def test_two_failed_attempts_of_same_source_count_as_two_builds(self):
        sha = "a" * 40
        state = {"operations": {
            f"build:ios:{sha}:{attempt}": {
                "status": "done",
                "action": {"kind": "build", "platform": "ios", "sha": sha, "attempt": attempt},
                "started_at": attempt * 3600,
            }
            for attempt in (1, 2)
        }}
        builds = [
            {"platform": "ios", "sha": sha, "attempt": attempt,
             "status": status, "id": f"cm-{attempt}"}
            for attempt, status in enumerate(("timeout", "failed"), start=1)
        ]
        reconcile_operations(state, {"cm": builds})
        failures = runner.consecutive_build_failures(state, "ios")
        self.assertEqual(
            [(failure["build_id"], failure["status"]) for failure in failures],
            [("cm-2", "failed"), ("cm-1", "timeout")],
        )

        builds[1]["status"] = "finished"
        reconcile_operations(state, {"cm": builds})
        self.assertEqual(runner.consecutive_build_failures(state, "ios"), [])


class RuntimeBoundaryTest(unittest.TestCase):
    def test_missing_tag_token_fails_closed(self):
        from release_train.runner import Runtime

        with self.assertRaisesRegex(ProviderError, "candidate tag"):
            Runtime(
                {
                    "GITHUB_REPOSITORY": "owner/repo",
                    "GH_TOKEN": "public-token",
                    "PROVENANCE_TOKEN": "private-token",
                }
            )

    def test_candidate_tag_creation_uses_only_mobile_scoped_app_token(self):
        from release_train.providers import NotFound
        from release_train.runner import Runtime

        class GH:
            def __init__(self):
                self.calls = []

            def call(self, method, path, payload=None):
                self.calls.append((method, path, payload))
                if method == "GET":
                    raise NotFound("missing")
                return {}

        runtime = Runtime.__new__(Runtime)
        runtime.tags = GH()
        runtime.gh = GH()
        runtime.env = {"PROVENANCE_TOKEN": "private-ledger-token", "CANDIDATE_TAG_TOKEN": "mobile-release-token", "PUBLIC_PEOPLE_LIST_POLICY": "[]"}
        cm_calls = []

        def cm(method, path, payload=None):
            cm_calls.append((method, path, payload))
            if '/apps/' in path and '/variable-groups' in path:
                return {"data": [{"id": "g", "name": "store_release_credentials"}]}
            if '/variable-groups/' in path:
                return {"data": [{"id": 'id-' + name, "name": name, "secure": True, "value": None}
                                  for name in ['PROVENANCE_TOKEN', 'DIVINE_PUBLIC_PEOPLE_LIST_EXCLUDED_D_TAGS']]} if method == 'GET' else {}
            return {"data": {"id": "123"}}

        runtime.cm = cm
        from unittest.mock import patch

        from release_train_fakes import MemoryLedgerStore, release_notes_bundle
        runtime.ledger = MemoryLedgerStore()
        runtime.env['OPENAI_API_KEY'] = 'model-secret-must-stay-in-github'
        action = {"kind": "build", "platform": "ios", "sha": "a" * 40, "attempt": 1}
        with patch('release_train.release_notes.ensure_bundle', return_value=release_notes_bundle()):
            runtime.prepare_build(action, {})
        runtime.execute(action, {}, {})
        self.assertEqual(len(runtime.tags.calls), 2)
        self.assertFalse(runtime.gh.calls)
        patches = [c for c in cm_calls if c[0] == 'PATCH']
        self.assertEqual({c[1].rsplit('/', 1)[-1].removeprefix('id-'): c[2] for c in patches}, {
            'PROVENANCE_TOKEN': {'value': 'private-ledger-token', 'secure': True},
            'DIVINE_PUBLIC_PEOPLE_LIST_EXCLUDED_D_TAGS': {'value': '[]', 'secure': True},
        })
        build_call = next(c for c in cm_calls if c[0] == 'POST')
        self.assertLess(cm_calls.index(patches[-1]), cm_calls.index(build_call))
        self.assertNotIn('private-ledger-token', str(build_call))
        self.assertNotIn('mobile-release-token', str(cm_calls))
        self.assertNotIn('model-secret-must-stay-in-github', str(cm_calls))
        variables = build_call[2]['environment']['variables']
        forwarded = json.loads(variables['RELEASE_NOTES_BUNDLE'])
        self.assertEqual(forwarded['source_sha'], 'a' * 40)
        self.assertEqual(forwarded['testflight'], [{'language': 'en-US', 'text': 'Try recording a loop.'}])


class AuditTest(unittest.TestCase):
    def test_incomplete_android_observations_do_not_publish_null_deployment_refs(self):
        from release_train.runner import Runtime

        class GH:
            def __init__(self):
                self.calls = []
            def pages(self, path):
                return []
            def call(self, method, path, payload=None):
                self.calls.append((method, path, payload))
                if path == '/deployments':
                    if not payload.get('ref'):
                        raise ProviderError('invalid null deployment ref')
                    return {'id': len(self.calls)}
                return {}

        runtime = Runtime.__new__(Runtime)
        runtime.gh = GH()
        complete = {'number': 10, 'version': '1.0.31', 'sha': 'a' * 40}
        incomplete = complete | {'number': 11, 'sha': None, 'provenance_incomplete': True}
        runtime.audit_observations({'android': {
            'internal': [incomplete, complete], 'production': [incomplete, complete],
        }}, {})
        writes = [payload for _, path, payload in runtime.gh.calls if path == '/deployments']
        self.assertEqual(len(writes), 2)
        self.assertTrue(all(payload['ref'] == 'a' * 40 for payload in writes))

    def test_public_deployment_payload_is_allowlisted_and_existing_reused(self):
        from release_train.runner import Runtime

        class GH:
            def __init__(self):
                self.calls = []

            def pages(self, path):
                return []

            def call(self, method, path, payload=None):
                self.calls.append((method, path, payload))
                return {"id": 42}

        runtime = Runtime.__new__(Runtime)
        runtime.gh = GH()
        state = {}
        build = {
            "number": 10,
            "version": "1.0.31",
            "sha": "a" * 40,
            "id": "store",
            "digest": "a" * 64,
            "url": "private",
            "build_id": "private",
        }
        runtime.deploy("ios-testflight-public", build, "success", state)
        runtime.deploy("ios-testflight-public", build, "success", state)
        created = [c for c in runtime.gh.calls if c[1] == "/deployments"]
        self.assertEqual(len(created), 1)
        self.assertEqual(
            set(created[0][2]["payload"]), {"number", "version", "sha", "id"}
        )


class RetryIdentityTest(unittest.TestCase):
    def test_different_spent_android_identities_on_same_source_do_not_collide(self):
        from release_train.runner import operation_key

        one = {
            "kind": "retry-android-upload",
            "platform": "android",
            "sha": "a" * 40,
            "number": 10,
        }
        two = one | {"number": 11}
        self.assertNotEqual(operation_key(one), operation_key(two))

    def test_retry_rejects_digest_matching_legacy_bundle_before_play_authorization(self):
        import hashlib

        missing = "base/lib/armeabi-v7a/libapp.so"
        data = release_train_fakes.android_bundle_bytes(omit=missing)
        record = {
            "number": 10, "version": "1.0.31", "sha": "a" * 40,
            "digest": hashlib.sha256(data).hexdigest(),
            "build_id": "123", "artifact_name": "app.aab",
            "release_notes": release_train_fakes.release_notes_bundle("android"),
        }
        runtime = runner.Runtime.__new__(runner.Runtime)
        runtime.cm = lambda *args: {"data": {
            "commit": {"hash": record["sha"]},
            "artifacts": [{"name": record["artifact_name"], "url": "private"}],
        }}
        runtime.download = lambda url, path: path.write_bytes(data)
        runtime.refresh_store_authorization = Mock()
        runtime.play = Mock()
        action = record | {"kind": "retry-android-upload", "platform": "android"}
        for play_upload_skipped in (False, True):
            with self.subTest(play_upload_skipped=play_upload_skipped):
                runtime.ledger = release_train_fakes.MemoryLedgerStore({
                    "artifacts/android/10.json": record | {"play_upload_skipped": play_upload_skipped},
                })
                state = {}
                with self.assertRaisesRegex(runner.BeforeStoreMutationError, missing):
                    runtime.execute(action, state, {})
                self.assertNotIn("resolved_android_uploads", state)
        runtime.refresh_store_authorization.assert_not_called()
        runtime.play.upload.assert_not_called()

    def test_retry_rejects_mismatched_identity_before_validation_or_upload(self):
        import hashlib

        for bad_bytes in (False, True):
            data = (
                release_train_fakes.android_bundle_bytes(omit="base/lib/x86_64/libflutter.so")
                if bad_bytes
                else release_train_fakes.android_bundle_bytes()
            )
            record = {
                "number": 10, "version": "1.0.1", "sha": "a" * 40,
                "digest": hashlib.sha256(data).hexdigest(),
                "build_id": "cm-1", "artifact_name": "app-release.aab",
                "release_notes": release_train_fakes.release_notes_bundle("android"),
            }
            identity_base = {
                k: record[k] for k in ("number", "version", "sha", "digest", "build_id", "artifact_name")
            }
            for field, bad_value in (
                ("number", 11),
                ("version", "1.0.2"),
                ("sha", "b" * 40),
                ("digest", "0" * 64),
                ("build_id", "cm-other"),
                ("artifact_name", "other.aab"),
            ):
                with self.subTest(bad_bytes=bad_bytes, field=field):
                    runtime = runner.Runtime.__new__(runner.Runtime)
                    runtime.cm = lambda method, path: {"data": {
                        "artefacts": [{"name": "app-release.aab", "url": "https://example.test/app.aab"}],
                    }}
                    runtime.download = lambda url, path: path.write_bytes(data)
                    runtime.refresh_store_authorization = Mock()
                    runtime.play = Mock()
                    runtime.ledger = release_train_fakes.MemoryLedgerStore({
                        "artifacts/android/10.json": record,
                        "artifacts/android-identities/10.json": identity_base | {field: bad_value},
                    })
                    action = record | {"kind": "retry-android-upload", "platform": "android"}
                    state = {}
                    with self.assertRaisesRegex(runner.BeforeStoreMutationError, "build-recorded identity"):
                        runtime.execute(action, state, {})
                    self.assertNotIn("uploads/android/10.invalid.json", runtime.ledger.files)
                    self.assertNotIn("invalid_android_uploads", state)
                    runtime.refresh_store_authorization.assert_not_called()
                    runtime.play.upload.assert_not_called()

    def test_retry_allows_legacy_build_without_identity_binding(self):
        import hashlib

        data = release_train_fakes.android_bundle_bytes()
        record = {
            "number": 10, "version": "1.0.1", "sha": "a" * 40,
            "digest": hashlib.sha256(data).hexdigest(),
            "build_id": "cm-1", "artifact_name": "app-release.aab",
            "release_notes": release_train_fakes.release_notes_bundle("android"),
        }
        runtime = runner.Runtime.__new__(runner.Runtime)
        runtime.ledger = release_train_fakes.MemoryLedgerStore({"artifacts/android/10.json": record})
        action = record | {"kind": "retry-android-upload", "platform": "android"}
        self.assertEqual(runtime.retry_artifact_record(action), record)

    def test_collect_distribution_withholds_play_retry_when_identity_lacks_skip_evidence(self):
        from release_train.android_distribution import APK_NAMES

        sha = "a" * 40
        manifest = {
            "schema": 1, "scheduled": True, "number": 10, "version": "1.0.1", "sha": sha, "build_id": "cm-1",
            "apks": [{"name": n, "sha256": "1" * 64, "size": 10} for n in APK_NAMES],
            "release_notes": release_train_fakes.release_notes_bundle("android"),
        }
        artifact = {
            "schema": 1, "number": 10, "version": "1.0.1", "sha": sha,
            "digest": "2" * 64, "build_id": "cm-1", "artifact_name": "app.aab",
            "recorded_at": "2026-12-01T00:00:00+00:00",
            "play_upload_skipped": True,
        }
        identity = {k: artifact[k] for k in ("number", "version", "sha", "digest", "build_id", "artifact_name")}
        runtime = runner.Runtime.__new__(runner.Runtime)
        runtime.identity = lambda platform, number: {"number": number, "version": "1.0.1", "sha": sha}
        runtime.source_ci = lambda commit: True
        runtime.ledger = release_train_fakes.MemoryLedgerStore({
            "artifacts/android-downloads/10.json": manifest,
            "artifacts/android/10.json": artifact,
            "artifacts/android-identities/10.json": identity,
        })
        snapshot = {"cm": [{"id": "cm-1", "platform": "android", "status": "finished"}]}
        runtime.collect_distribution(snapshot, {})
        self.assertEqual([d["number"] for d in snapshot["distribution"]["downloads"]], [10])
        self.assertFalse(snapshot["distribution"].get("play_upload_candidates"))

        # A retry queued before the restore must also recheck the skip decision.
        action = identity | {"kind": "retry-android-upload", "platform": "android"}
        with self.assertRaisesRegex(runner.BeforeStoreMutationError, "skip decision"):
            runtime.retry_artifact_record(action)

        # With explicit skip evidence on the identity, Play retry is eligible.
        runtime.ledger.files["artifacts/android-identities/10.json"] = identity | {"play_upload_skipped": True}
        snapshot2 = {"cm": [{"id": "cm-1", "platform": "android", "status": "finished"}]}
        runtime.collect_distribution(snapshot2, {})
        self.assertEqual([c["number"] for c in snapshot2["distribution"]["play_upload_candidates"]], [10])
        self.assertEqual(runtime.retry_artifact_record(action), artifact)

        # Once queued, loss of both flags cannot reclassify this as deferred.
        from test_release_train_coordinator import snapshot as train_snapshot
        snap = train_snapshot()
        snap["changes"]["android"] = False
        snap["android"].update(internal=[], releases=[], production=[], lifecycle_complete=True)
        snap["distribution"] = snapshot2["distribution"]
        plan = runner.plan_tick(snap, {}, {"android": "production"})
        queued, = [a for a in plan["actions"] if a["kind"] == "retry-android-upload"]
        self.assertEqual(runtime.retry_artifact_record(queued), artifact)
        runtime.ledger.files["artifacts/android-downloads/10.json"] = manifest | {"scheduled": False}
        with self.assertRaisesRegex(runner.BeforeStoreMutationError, "manifest"):
            runtime.retry_artifact_record(queued)
        runtime.ledger.files["artifacts/android-downloads/10.json"] = manifest
        runtime.ledger.files["uploads/android/10.json"] = identity | {"status": "uploaded"}
        runtime.collect_distribution(snapshot2, {})
        self.assertFalse(snapshot2["distribution"].get("play_upload_candidates"))
        self.assertEqual([d["number"] for d in snapshot2["distribution"]["downloads"]], [10])
        with self.assertRaisesRegex(runner.BeforeStoreMutationError, "skip decision"):
            runtime.retry_artifact_record(queued)
        del runtime.ledger.files["uploads/android/10.json"]
        del runtime.ledger.files["artifacts/android-identities/10.json"]
        with self.assertRaisesRegex(runner.BeforeStoreMutationError, "skip decision"):
            runtime.retry_artifact_record(queued)
        runtime.ledger.files["artifacts/android-identities/10.json"] = identity
        runtime.ledger.files["artifacts/android/10.json"].pop("play_upload_skipped")
        with self.assertRaisesRegex(runner.BeforeStoreMutationError, "skip decision"):
            runtime.retry_artifact_record(queued)

    def test_identity_restored_during_download_prevents_upload_and_rejection(self):
        for data in (release_train_fakes.android_bundle_bytes(), b"broken"):
            with self.subTest(malformed=data == b"broken"):
                runtime, action = self.bundle_retry(data, retained=True)

                def restore(record, path):
                    path.write_bytes(data)
                    runtime.ledger.files["artifacts/android-identities/10.json"] = record | {"digest": "b" * 64}

                runtime.download_retry_bundle.side_effect = restore
                state = {}
                plan = {"actions": [action]}
                execute_plan(plan, state, {}, Store(), runtime)
                runtime.play.upload.assert_not_called()
                self.assertFalse(runtime.ledger.creates)
                self.assertFalse(state.get("invalid_android_uploads"))
                self.assertFalse(state.get("resolved_android_uploads"))
                self.assertIn("identity conflicts", " ".join(plan.get("errors", [])))

    def test_retry_rechecks_its_authorizing_record_after_download(self):
        from release_train.android_distribution import manifest_digest

        for skipped in (False, True):
            for data in (release_train_fakes.android_bundle_bytes(), b"broken"):
                for change in (["missing", "conflicting"] + (["unscheduled"] if skipped else [])):
                    with self.subTest(skipped=skipped, change=change, malformed=data == b"broken"):
                        runtime, action = self.bundle_retry(data, retained=True)
                        artifact = runtime.ledger.files["artifacts/android/10.json"]
                        if skipped:
                            action["play_upload_skipped"] = artifact["play_upload_skipped"] = True
                            path = "artifacts/android-downloads/10.json"
                        else:
                            action["status"] = "deferred"
                            path = "uploads/android/10.json"
                        runtime.ledger.files[path] = action.copy()
                        if skipped:
                            runtime.ledger.files[path]["scheduled"] = True
                            action["manifest_sha256"] = manifest_digest(runtime.ledger.files[path])

                        def restore(record, destination):
                            destination.write_bytes(data)
                            if change == "missing":
                                del runtime.ledger.files[path]
                            elif change == "unscheduled":
                                runtime.ledger.files[path]["scheduled"] = False
                            else:
                                runtime.ledger.files[path]["build_id"] = "other"

                        runtime.download_retry_bundle.side_effect = restore
                        state = {}
                        plan = {"actions": [action]}
                        execute_plan(plan, state, {}, Store(), runtime)
                        runtime.download_retry_bundle.assert_called_once()
                        runtime.play.upload.assert_not_called()
                        self.assertFalse(runtime.ledger.creates)
                        self.assertFalse(state.get("invalid_android_uploads"))
                        self.assertTrue(plan.get("errors"))

    def test_interrupted_rejection_supersedes_a_matching_deferred_receipt(self):
        identity = {"number": 10, "sha": "a" * 40, "version": "1.0.1", "build_id": "original",
                    "artifact_name": "app.aab", "digest": "b" * 64}
        receipt = identity | {"status": "deferred"}
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/10.json": receipt,
            "artifacts/android-identities/10.json": identity | {"play_bundle_error": "missing library"},
        })
        for production in (None, 9, 10, 11):
            with self.subTest(production=production):
                state = {"deferred_android": receipt}
                snapshot = {} if production is None else {"android": {
                    "internal": [{"number": 10}], "production": [{"number": production}],
                    "lifecycle_complete": True,
                }}
                runner.reconcile_android_uploads(state, snapshot, ledger)
                self.assertNotIn("deferred_android", state)
                self.assertEqual(state["invalid_android_uploads"], [10])
                self.assertEqual(state.get("holds", {}).get("android"),
                                 None if production == 11 else "android-recording:10")
        state = {"deferred_android": receipt}
        runner.reconcile_android_uploads(state, {}, ledger)
        errors = []
        runner.record_invalid_android_upload(ledger, state, 10, errors)
        self.assertFalse(errors)
        actions, saved, _ = self.mixed_tick("production", state, ledger, acknowledge="android-upload:10")
        self.assertEqual([a["kind"] for a in actions], ["build"])
        self.assertFalse(actions[0].get("skip_play_upload"))
        self.assertIn("uploads/android/10.invalid.json", ledger.files)
        self.assertNotIn("deferred_android", saved)

    def test_rejected_cached_deferral_retires_before_lexically_earlier_successor(self):
        old = {"number": 99, "sha": "a" * 40, "version": "1.0.1", "build_id": "original",
               "artifact_name": "app.aab", "digest": "b" * 64, "status": "deferred"}
        new = old | {"number": 100, "build_id": "next"}
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/100.json": new,
            "uploads/android/99.json": old,
            "artifacts/android-identities/99.json": old | {"play_bundle_error": "missing library"},
        })
        state = {"deferred_android": old}
        for _ in range(2):
            runner.reconcile_android_uploads(state, {}, ledger)
            self.assertEqual(state["deferred_android"], new)
            self.assertEqual(state["invalid_android_uploads"], [99])
            self.assertEqual(state["holds"]["android"], "android-recording:99")

    def bundle_retry(self, contents=None, *, retained=False):
        import hashlib

        runtime = runner.Runtime.__new__(runner.Runtime)
        runtime.ledger = release_train_fakes.MemoryLedgerStore()
        runtime.prepare_action = Mock()
        runtime.download_retry_bundle = Mock()
        runtime.refresh_store_authorization = Mock()
        runtime.play = Mock()
        action = {
            "kind": "retry-android-upload", "platform": "android", "number": 10,
            "sha": "a" * 40, "release_notes": release_train_fakes.release_notes_bundle("android"),
        }
        if contents is not None:
            action["digest"] = hashlib.sha256(contents).hexdigest()
            runtime.download_retry_bundle.side_effect = lambda record, path: path.write_bytes(contents)
        if retained:
            action.update(version="1.0.1", build_id="original", artifact_name="app.aab")
            runtime.ledger.files["artifacts/android/10.json"] = action.copy()
        else:
            runtime.retry_artifact_record = Mock(return_value=action)
        return runtime, action

    def test_library_read_failure_retries_without_an_ambiguous_upload_hold(self):
        class FailedRead(io.BytesIO):
            def read(self, *args):
                raise OSError(5, "local read failed")

        runtime, action = self.bundle_retry()
        for skipped in (False, True):
            with self.subTest(skipped=skipped):
                runtime.retry_artifact_record = Mock(return_value=action | {"play_upload_skipped": skipped})
                prior = {"status": "deferred", "action": action}
                state = {"operations": {runner.operation_key(action): prior}}
                plan = {"actions": [action]}
                with patch("io.open", return_value=FailedRead(release_train_fakes.android_bundle_bytes())):
                    execute_plan(plan, state, {}, Store(), runtime)
                reconcile_operations(state, {})
                self.assertEqual(state["operations"][runner.operation_key(action)], prior)
                self.assertFalse(state.get("holds"))
                self.assertFalse(state.get("resolved_android_uploads"))
                self.assertIn("Google Play was not contacted", plan["errors"][0])
        runtime.refresh_store_authorization.assert_not_called()
        runtime.play.upload.assert_not_called()

    def test_malformed_zip_directory_permanently_excludes_retained_build(self):
        data = bytearray(release_train_fakes.android_bundle_bytes())
        entry = data.index(b"PK\x01\x02")
        data[entry + 9] |= 8  # Central directory marks this filename as UTF-8.
        data[entry + 46] = 0xff
        for reason, contents in (("filename", data), ("version", release_train_fakes.unsupported_android_bundle())):
            with self.subTest(reason=reason):
                runtime, action = self.bundle_retry(contents)
                state = {}
                execute_plan({"actions": [action]}, state, {}, Store(), runtime)
                self.assertEqual(state["invalid_android_uploads"], [10])
                self.assertEqual(state["holds"]["android"], "android-upload:10")
                runtime.refresh_store_authorization.assert_not_called()
                runtime.play.upload.assert_not_called()

    def test_interrupted_rejection_blocks_even_direct_builds_until_recorded(self):
        runtime, action = self.bundle_retry(b"bad zip")
        store = Store()
        plan = {"actions": [action]}

        def failed_write(*args):
            self.assertEqual(store.saves[-1]["holds"]["android"], "android-recording:10")
            self.assertEqual(store.saves[-1]["resolved_android_uploads"], [10])
            raise runner.LedgerError("outage")

        with patch.object(runtime.ledger, "create_json", side_effect=failed_write):
            execute_plan(plan, {}, {}, store, runtime)
        self.assertIn("could not record rejected bundle", " ".join(plan["errors"]))
        saved = store.saves[-1]
        self.assertEqual(saved["resolved_android_uploads"], [10])
        direct = {"kind": "build", "platform": "android", "sha": "c" * 40,
                  "attempt": 1, "skip_play_upload": True}
        provider = Provider(store)
        execute_plan({"actions": [direct]}, saved, {}, store, provider)
        self.assertFalse(provider.calls)
        runner.record_invalid_android_upload(runtime.ledger, saved, 10, [])
        self.assertEqual(saved["holds"]["android"], "android-upload:10")

    def test_failed_rejection_save_leaves_no_ambiguous_play_intent(self):
        from test_release_train_coordinator import snapshot

        runtime, action = self.bundle_retry(b"bad zip")
        store = Store()
        store.save({})
        save = store.save

        def fail_on_rejection(state):
            if state.get("invalid_android_uploads"):
                raise runner.ProviderError("state write failed")
            save(state)

        with patch.object(store, "save", side_effect=fail_on_rejection), self.assertRaisesRegex(
            runner.ProviderError, "state write failed"
        ):
            execute_plan({"actions": [action]}, {}, {}, store, runtime)
        restarted = copy.deepcopy(store.saves[-1])
        reconcile_operations(restarted, {})
        self.assertFalse(restarted.get("holds"))
        snap = snapshot()
        snap["changes"]["android"] = False
        snap["android"].update(production=[], internal=[
            {"number": 10, "version": "1.0.31", "sha": "a" * 40, "ci_verified": True},
        ])
        restarted = runner.observe(snap, restarted)
        runner.reconcile_android_uploads(restarted, snap, runtime.ledger)
        self.assertEqual(restarted["holds"]["android"], "android-upload:10")
        runner.acknowledge(restarted, "android-upload:10", snap)
        snap["now"] += 72 * 3600
        restarted = runner.observe(snap, restarted)
        plan = runner.plan_tick(snap, restarted, {"android": "production"})
        self.assertFalse(plan["actions"])
        with self.assertRaisesRegex(runner.BeforeStoreMutationError, "rejected"):
            runtime.check_play_rejection(10)
        runtime.play.upload.assert_not_called()

    def test_rejection_restored_during_download_prevents_retry_intent(self):
        data = release_train_fakes.android_bundle_bytes()
        runtime, action = self.bundle_retry(data, retained=True)

        def download(record, path):
            path.write_bytes(data)
            runner.record_android_rejection(runtime.ledger, record["number"])

        runtime.download_retry_bundle.side_effect = download
        store = Store()
        plan = {"actions": [action]}
        execute_plan(plan, {}, {}, store, runtime)
        runtime.play.upload.assert_not_called()
        self.assertIn("rejected", plan["errors"][0])
        self.assertTrue(all(not saved.get("operations") for saved in store.saves))

    def test_retry_upload_uses_verified_bytes_even_if_file_disappears_after_intent(self):
        data = release_train_fakes.android_bundle_bytes()
        runtime, action = self.bundle_retry(data)
        request = Mock(side_effect=[{"id": "edit"}, {"versionCode": 10}, {}, {}])
        runtime.play = runner.Play("fixture", request=request)

        def save_intent(state):
            runtime.download_retry_bundle.call_args.args[1].unlink()

        runtime.execute(action, {}, {}, save_intent)
        self.assertEqual(request.call_args_list[1].args[3], data)

    def test_verified_retry_is_journaled_before_play_and_reconciles_while_in_review(self):
        data = release_train_fakes.android_bundle_bytes()
        runtime, action = self.bundle_retry(data)
        store = Store()
        key = runner.operation_key(action)

        def timeout(payload, *args, **kwargs):
            self.assertEqual(payload, data)
            self.assertEqual(store.saves[-1]["operations"][key]["status"], "started")
            raise ProviderError("timeout")

        runtime.play.upload.side_effect = timeout
        state = {"deferred_android": action}
        execute_plan({"actions": [action]}, state, {}, store, runtime)
        self.assertEqual(state["holds"]["android"], key)
        snapshot = {"android": {"lifecycle_complete": True, "releases": [
            {"track": "internal", "status": "IN_REVIEW", "builds": [{"number": 10}]},
        ]}}
        reconcile_operations(state, snapshot)
        self.assertEqual(state["operations"][key]["status"], "done")
        self.assertFalse(state["holds"])
        self.assertNotIn("deferred_android", state)
        promotion = {"kind": "play-production", "platform": "android", "build": {"number": 10}}
        key = runner.operation_key(promotion)
        state["operations"][key] = {"action": promotion, "status": "ambiguous"}
        reconcile_operations(state, snapshot)
        self.assertEqual(state["holds"]["android"], key)

    def test_upload_does_not_begin_if_saving_verified_intent_fails(self):
        data = release_train_fakes.android_bundle_bytes()
        runtime, action = self.bundle_retry(data)
        store = Mock()
        store.save.side_effect = [runner.ProviderError("outage"), None]
        state = {}
        plan = {"actions": [action]}
        execute_plan(plan, state, {}, store, runtime)
        runtime.play.upload.assert_not_called()
        self.assertIn("Cannot save Android upload intent", plan["errors"][0])
        self.assertFalse(state.get("operations"))
        self.assertFalse(state.get("holds"))

    def test_lost_intent_save_response_restores_only_our_retry_with_fresh_revision(self):
        import base64

        data = release_train_fakes.android_bundle_bytes()
        runtime, action = self.bundle_retry(data)
        key = runner.operation_key(action)
        prior = {"status": "deferred", "action": action}
        persisted = {"operations": {key: prior}}
        revision = 1

        def call(method, path, payload=None):
            nonlocal persisted, revision
            if method == "GET":
                return {"content": base64.b64encode(json.dumps(persisted).encode()), "sha": str(revision)}
            if payload["sha"] != str(revision):
                raise ProviderError("stale state revision")
            persisted = json.loads(base64.b64decode(payload["content"]))
            revision += 1
            if revision == 2:
                self.assertEqual(persisted["operations"][key]["status"], "started")
                persisted["unrelated"] = "preserve"
                revision += 1
                raise ProviderError("response lost")
            return {"content": {"sha": str(revision)}}

        store = runner.StateStore(Mock(call=call))
        execute_plan({"actions": [action]}, store.load(), {}, store, runtime)
        restarted = store.load()
        reconcile_operations(restarted, {})
        self.assertEqual(restarted["operations"][key], prior)
        self.assertEqual(restarted["unrelated"], "preserve")
        self.assertFalse(restarted.get("holds"))
        runtime.play.upload.assert_not_called()

    def mixed_tick(self, level, state, ledger, *, candidate="b" * 40, extra=None, dry=False,
                   publisher_error=None, acknowledge=""):
        env = {
            "GITHUB_REF": "refs/heads/main", "GITHUB_EVENT_NAME": "schedule",
            "GITHUB_REPOSITORY": "owner/repo",
            "GITHUB_WORKFLOW_REF": "owner/repo/.github/workflows/release_train.yml@refs/heads/main",
            "GITHUB_SHA": candidate, "GITHUB_WORKFLOW_SHA": candidate,
            "RELEASE_TRAIN_IOS": "build", "RELEASE_TRAIN_ANDROID": level,
            "RELEASE_ACKNOWLEDGE": acknowledge,
            "RELEASE_DRY_RUN": "true" if dry else "false",
        }
        runtime = Mock()
        runtime.check_android_publisher.side_effect = publisher_error
        runtime.snapshot.return_value = {
            "now": 2000000000, "candidate": candidate, "ci_passed": True,
            "changes": {"ios": True, "android": True}, "cm": [],
            "ios": {"builds": [], "versions": []}, "android": {"lifecycle_complete": True},
            **(extra or {}),
        }
        runtime.store.load.return_value = state
        runtime.ledger = ledger
        runtime.audit_observations.return_value = []
        output = io.StringIO()
        with (
            patch.object(runner, "Runtime", return_value=runtime),
            patch.object(runner.subprocess, "check_output", side_effect=lambda cmd, **_:
                         "version: 1.0.30+820" if cmd[:2] == ["git", "show"] else candidate),
            patch.object(runner, "reconcile"),
            patch.object(runner, "publish_release_drafts", return_value=[]),
            redirect_stdout(output),
        ):
            runner.main(env)
        if dry:
            runtime.store.save.assert_not_called()
            runtime.execute.assert_not_called()
            return output.getvalue()
        calls = [call.args[0] for call in runtime.execute.call_args_list]
        self.assertEqual([a["kind"] for a in calls if a["platform"] == "ios"], ["build"])
        android = [a for a in calls if a["platform"] == "android"]
        return android, runtime.store.save.call_args.args[0], output.getvalue()

    def test_global_preview_projects_manual_ios_submission_without_writes(self):
        ledger = release_train_fakes.MemoryLedgerStore({"allocations/claims/1.0.52/app-store.json": {}})
        for state in ("READY_FOR_REVIEW", "WAITING_FOR_REVIEW"):
            with self.subTest(state=state):
                output = self.mixed_tick("build", {}, ledger, dry=True, extra={
                    "ios": {"builds": [], "versions": [{"id": "v", "version": "1.0.53", "state": state}]},
                    "android": {"production": [{"number": 42, "version": "1.0.54"}]},
                })
                self.assertEqual("android: build" in output, state == "WAITING_FOR_REVIEW")
                self.assertEqual(ledger.creates, [])

    def test_mixed_preview_preserves_an_interruption_in_internal_testing(self):
        from test_release_train_coordinator import snapshot

        snap = snapshot()
        snap["changes"]["android"] = False
        snap["android"]["production"] = []
        snap["android"]["internal"] = [
            {"number": 10, "version": "1.0.31", "sha": "a" * 40, "ci_verified": True},
        ]
        state = runner.observe(snap, {})
        snap["now"] += 5 * 3600
        preview = snap | {"android": snap["android"] | {"internal": []}}
        _, saved, _ = self.mixed_tick(
            "dry-run", state, release_train_fakes.MemoryLedgerStore(), extra=preview,
        )
        snap["now"] += 3600
        state = runner.observe(snap, saved)
        levels = {"android": "production"}
        self.assertFalse(runner.plan_tick(snap, state, levels)["actions"])
        snap["now"] += 6 * 3600
        state = runner.observe(snap, state)
        self.assertEqual(runner.plan_tick(snap, state, levels)["actions"][0]["kind"], "play-production")

    def test_android_preview_and_production_both_discover_manual_deferred_upload(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/10.json": {"number": 10, "status": "deferred", "sha": "a" * 40},
        })
        android, saved, preview = self.mixed_tick("dry-run", {}, ledger)
        self.assertEqual(android, [])
        self.assertNotIn("deferred_android", saved)
        self.assertEqual(ledger.creates, [])
        live, _, _ = self.mixed_tick("production", {}, ledger)
        self.assertEqual([(a["kind"], a["number"]) for a in live], [("retry-android-upload", 10)])
        self.assertIn("Would android: " + live[0]["kind"], preview)
        self.assertNotIn("Would android: build", preview)

    def test_global_dry_run_distinguishes_a_projected_upload_hold_from_a_saved_one(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/10.invalid.json": {
                "number": 10, "status": "failed", "reason": "invalid-bundle",
            },
        })
        output = self.mixed_tick("production", {}, ledger, dry=True)
        self.assertIn("projected queue hold android-upload:10", output)
        self.assertIn("acknowledge empty", output)
        self.assertNotIn("acknowledge android-upload:10", output)
        self.assertNotIn("Queue held: android", output)
        self.assertEqual(ledger.creates, [])

    def test_unguarded_source_does_not_starve_a_retained_play_candidate(self):
        extra = {"distribution": {"play_upload_candidates": [{"number": 950, "sha": "a" * 40}]}}
        ledger = release_train_fakes.MemoryLedgerStore()
        for level in ("production", "dry-run"):
            actions, saved, report = self.mixed_tick(
                level, {}, ledger, extra=extra, publisher_error=ProviderError("old publisher"),
            )
            self.assertNotIn("android", saved.get("attempts", {}))
            if level == "production":
                self.assertEqual([(a["kind"], a["number"]) for a in actions], [("retry-android-upload", 950)])
            else:
                self.assertIn("Would android: retry-android-upload", report)
        live, _, _ = self.mixed_tick("production", {}, ledger, extra=extra)
        self.assertEqual([a["kind"] for a in live], ["build"])

    def test_dry_run_reports_recovered_apple_dispatch(self):
        action = {"kind": "build", "platform": "ios", "sha": "b" * 40, "attempt": 1}
        key = runner.operation_key(action)
        state = {"holds": {"ios": key}, "operations": {
            key: {"action": action, "status": "ambiguous", "error": "dispatch timeout"},
        }}
        extra = {"cm": [action | {"id": "123", "status": "finished"}]}
        output = self.mixed_tick("off", state, release_train_fakes.MemoryLedgerStore(), extra=extra, dry=True)
        self.assertNotIn("Queue held: ios", output)
        self.assertNotIn("dispatch timeout", output)

    def test_queued_ack_for_an_already_recovered_dispatch_preserves_the_new_hold(self):
        action = {"kind": "build", "platform": "android", "sha": "a" * 40,
                  "attempt": 1, "skip_play_upload": True}
        retry = {"kind": "retry-android-upload", "platform": "android", "number": 9}
        signing = {"kind": "android-distribution", "platform": "android",
                   "build": {"number": 9, "sha": "a" * 40}}
        for job, status in (
            (action, "done"), (retry, "superseded"), (retry, "invalid-bundle"), (signing, "deferred"),
        ):
            dispatch = runner.operation_key(job)
            for level in ("off", "dry-run", "production"):
                with self.subTest(level=level, status=status):
                    state = {
                        "holds": {"android": "android-upload:10"},
                        "operations": {dispatch: {"action": job, "status": status}},
                    }
                    _, saved, report = self.mixed_tick(
                        level, state, release_train_fakes.MemoryLedgerStore(), acknowledge=dispatch,
                    )
                    self.assertIn("already recovered", report)
                    self.assertEqual(saved["holds"]["android"], "android-upload:10")
                    self.assertEqual(saved["operations"][dispatch]["status"], status)
                    self.assertNotIn(dispatch, saved.get("acknowledged", []))

    def test_dispatch_recovery_is_only_saved_on_an_active_android_tick(self):
        action = {"kind": "build", "platform": "android", "sha": "a" * 40,
                  "attempt": 1, "skip_play_upload": True}
        dispatch = runner.operation_key(action)
        state = {
            "holds": {"android": dispatch},
            "operations": {dispatch: {"action": action, "status": "ambiguous"}},
            "invalid_android_uploads": [10], "resolved_android_uploads": [10],
        }
        extra = {"cm": [action | {"id": "123", "status": "finished"}]}
        ledger = release_train_fakes.MemoryLedgerStore()
        # The runner could stop after journaling dispatch but before replacing
        # the previous upload hold. A missing job masks the rejection.
        interrupted = copy.deepcopy(state)
        interrupted["holds"]["android"] = "android-upload:10"
        interrupted["operations"][dispatch]["status"] = "started"
        _, waiting, report = self.mixed_tick(
            "production", interrupted, ledger, acknowledge="android-upload:10",
        )
        self.assertEqual(waiting["holds"]["android"], dispatch)
        self.assertNotIn("android-upload:10", waiting.get("acknowledged", []))
        self.assertNotIn("already recovered", report)
        self.assertIn("acknowledge the upload hold after dispatch recovery", report)
        reconcile_operations(waiting, extra)
        self.assertEqual(waiting["holds"]["android"], "android-upload:10")
        dry = self.mixed_tick("production", state, ledger, extra=extra, dry=True)
        _, saved, mixed = self.mixed_tick("dry-run", state, ledger, extra=extra)
        for report in (dry, mixed):
            self.assertIn("projected queue hold android-upload:10", report)
            self.assertIn(f"Queue held: android ({dispatch})", report)
            self.assertNotIn("Queue held: android (android-upload:10)", report)
        self.assertEqual(saved["holds"]["android"], dispatch)
        self.assertEqual(saved["operations"][dispatch]["status"], "ambiguous")
        self.assertNotIn("android", saved.get("attempts", {}))
        self.assertEqual(saved["play_publication"]["internal_periods"], {})
        _, saved, report = self.mixed_tick("dry-run", state, ledger, extra=extra, acknowledge=dispatch)
        self.assertEqual(saved["holds"]["android"], dispatch)
        self.assertEqual(saved["operations"][dispatch]["status"], "ambiguous")
        self.assertIn("already recovered in the Android preview", report)
        _, recovered, _ = self.mixed_tick(
            "production", state, ledger, extra=extra, acknowledge="android-upload:10",
        )
        self.assertEqual(recovered["holds"]["android"], "android-upload:10")
        self.assertNotIn("android-upload:10", recovered.get("acknowledged", []))
        _, live, _ = self.mixed_tick("production", state, ledger, extra=extra, acknowledge=dispatch)
        self.assertEqual(live["holds"]["android"], "android-upload:10")
        self.assertEqual(live["operations"][dispatch]["status"], "done")
        self.assertNotIn("android-upload:10", live.get("acknowledged", []))

    def test_reappearing_verified_upload_does_not_interrupt_live_apple_builds(self):
        from test_zapstore_catch_up import KEY, LEVELS, behind_snapshot, catch_ups

        snapshot = behind_snapshot()
        action, = catch_ups(runner.plan_tick(snapshot, {}, LEVELS))
        state = {"operations": {KEY: {"action": action, "status": "done", "job_status": "finished"}}}
        reconcile_operations(state, snapshot)
        self.assertEqual(state["holds"][runner.CATCH_UP], KEY)
        snapshot["direct"]["zapstore"]["has"][action["version"]] = True
        for level in ("dry-run", "production"):
            _, saved, _ = self.mixed_tick(
                level, state, release_train_fakes.MemoryLedgerStore(), extra={"direct": snapshot["direct"]},
                acknowledge=KEY + runner.VERIFIED_UPLOAD_SUFFIX,
            )
            self.assertEqual(runner.CATCH_UP in saved["holds"], level == "dry-run")
            self.assertNotIn("manual_upload_verified", saved["operations"][KEY])

    def test_paused_platform_defers_a_saved_promotion_audit(self):
        runtime = runner.Runtime.__new__(runner.Runtime)
        runtime.deploy = Mock()
        action = {"kind": "play-production", "platform": "android", "build": {"number": 10}}
        key = runner.operation_key(action)
        state = {"acknowledged": [key], "operations": {key: {"action": action, "status": "acknowledged"}}}
        runtime.audit_observations({"ios": {"builds": []}, "android": {}}, state)
        runtime.deploy.assert_not_called()
        runtime.audit_observations({"android": {"lifecycle_complete": True}}, state)
        runtime.deploy.assert_called_once_with("android-play-production", action["build"], "inactive",
                                               state, "acknowledged")

    def test_disabled_android_does_not_apply_an_upload_acknowledgement(self):
        hold = "android-upload:10"
        state = {"holds": {"android": hold}, "invalid_android_uploads": [10]}
        ledger = release_train_fakes.MemoryLedgerStore()
        actions, saved, report = self.mixed_tick("off", state, ledger, acknowledge=hold)
        self.assertFalse(actions)
        self.assertEqual(saved["holds"]["android"], hold)
        self.assertNotIn(hold, saved.get("acknowledged", []))
        self.assertIn("Android is off", report)
        self.assertFalse(ledger.creates)

    def test_ledger_only_hold_cannot_be_acknowledged_before_live_observation(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/10.invalid.json": {
                "number": 10, "status": "failed", "reason": "invalid-bundle",
            },
        })
        for level in ("dry-run", "production"):
            _, saved, report = self.mixed_tick(
                level, {}, ledger, acknowledge="android-upload:10",
            )
            self.assertIn("observe the hold", report)
            self.assertNotIn("android-upload:10", saved.get("acknowledged", []))
            self.assertEqual("android" in saved.get("holds", {}), level == "production")

    def test_unverifiable_android_confirmation_does_not_interrupt_ios(self):
        from test_zapstore_catch_up import KEY, LEVELS, behind_snapshot, catch_ups

        snap = behind_snapshot()
        action, = catch_ups(runner.plan_tick(snap, {}, LEVELS))
        state = {"holds": {runner.CATCH_UP: KEY},
                 "operations": {KEY: {"action": action, "status": "deferred"}}}
        snap["direct"]["zapstore"]["error"] = "unavailable"
        for level in ("dry-run", "production"):
            _, saved, report = self.mixed_tick(
                level, state, release_train_fakes.MemoryLedgerStore(),
                extra={"direct": snap["direct"]}, acknowledge=KEY + runner.VERIFIED_UPLOAD_SUFFIX,
            )
            self.assertIn("Upload verification requires", report)
            self.assertEqual(saved["holds"][runner.CATCH_UP], KEY)
            self.assertNotIn("manual_upload_verified", saved["operations"][KEY])

    def test_stale_confirmation_after_signing_job_failure_does_not_stop_ios(self):
        from test_zapstore_catch_up import KEY, LEVELS, behind_snapshot, catch_ups

        snap = behind_snapshot()
        action, = catch_ups(runner.plan_tick(snap, {}, LEVELS))
        state = {"holds": {runner.CATCH_UP: KEY},
                 "operations": {KEY: {"action": action, "status": "deferred"}}}
        job = action | {"id": "job", "platform": runner.CATCH_UP, "status": "failed"}
        for level in ("dry-run", "production"):
            _, saved, report = self.mixed_tick(
                level, state, release_train_fakes.MemoryLedgerStore(),
                extra={"direct": snap["direct"], "cm": [job]},
                acknowledge=KEY + runner.VERIFIED_UPLOAD_SUFFIX,
            )
            self.assertIn("confirmation not applied", report)
            self.assertNotIn("manual_upload_verified", saved["operations"][KEY])

    def test_preview_recovers_written_rejection_before_proposing_direct_build(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/10.invalid.json": {
                "number": 10, "status": "failed", "reason": "invalid-bundle",
            },
        })
        state = {
            "holds": {"android": "android-recording:10"},
            "resolved_android_uploads": [10], "invalid_android_uploads": [10],
        }
        android, saved, preview = self.mixed_tick("dry-run", copy.deepcopy(state), ledger)
        self.assertEqual(android, [])
        self.assertIn("Would android: build", preview)
        self.assertIn("projected queue hold android-upload:10", preview)
        self.assertEqual(saved["holds"], state["holds"])
        self.assertEqual(ledger.creates, [])
        live, saved, _ = self.mixed_tick("production", state, ledger)
        self.assertTrue(live[0]["skip_play_upload"])
        self.assertEqual(saved["holds"]["android"], "android-upload:10")

    def test_recording_hold_guidance_waits_for_the_upload_hold(self):
        hold = "android-recording:10"
        _, body = runner.queue_hold_issue("android", hold, {}, "marker")
        self.assertIn("Restore", body)
        self.assertIn("ledger", body)
        self.assertIn("current", body)
        self.assertIn("`acknowledge` set to `android-upload:10`", body)
        self.assertNotIn("`acknowledge` set to `android-recording:10`", body)
        state = {"holds": {"android": hold}, "invalid_android_uploads": [10]}
        _, _, preview = self.mixed_tick("dry-run", state, release_train_fakes.MemoryLedgerStore())
        self.assertNotIn("acknowledge android-recording:10", preview)
        self.assertNotIn("Would android: build", preview)

    def test_ledger_recovery_excludes_rejected_build_before_selecting_deferrals(self):
        rejected = {"number": 9, "status": "deferred", "sha": "a" * 40}
        for newer in (False, True):
            with self.subTest(newer=newer):
                ledger = release_train_fakes.MemoryLedgerStore({
                    "uploads/android/9.json": rejected,
                    "uploads/android/9.invalid.json": {
                        "number": 9, "status": "failed", "reason": "invalid-bundle",
                    },
                })
                if newer:
                    ledger.files["uploads/android/10.json"] = rejected | {"number": 10}
                state = {}
                if newer:
                    action = rejected | {"kind": "retry-android-upload", "platform": "android"}
                    state = {
                        "deferred_android": rejected,
                        "operations": {runner.operation_key(action): {"action": action, "status": "started"}},
                    }
                android, saved, _ = self.mixed_tick("build", state, ledger)
                self.assertEqual(android, [])
                self.assertEqual(saved["invalid_android_uploads"], [9])
                self.assertEqual(saved["resolved_android_uploads"], [9])
                self.assertEqual(saved.get("deferred_android", {}).get("number"), 10 if newer else None)
                # Only roll back after the current runner has saved the
                # exclusion. The old scanner knows only the resolved list.
                saved.pop("invalid_android_uploads")
                runner.acknowledge(saved, "android-upload:9", {})
                old_retries = [
                    record["number"] for record in ledger.files.values()
                    if record["status"] == "deferred"
                    and record["number"] not in saved["resolved_android_uploads"]
                ]
                self.assertEqual(old_retries, [10] if newer else [])
                saved["last_build_started"]["ios"] = 0
                android, _, _ = self.mixed_tick("production", saved, ledger, candidate="c" * 40)
                self.assertEqual(len(android), 1)
                if newer:
                    self.assertEqual((android[0]["kind"], android[0]["number"]), ("retry-android-upload", 10))
                else:
                    self.assertEqual(android[0]["kind"], "build")

    def test_a_rejected_bundle_on_internal_is_never_promoted(self):
        from test_release_train_coordinator import snapshot

        snap = snapshot()
        snap["changes"]["android"] = False
        snap["android"]["production"] = [{"number": 940, "version": "1.0.39"}]
        snap["android"]["internal"] = [
            {"number": 950, "version": "1.0.40", "sha": "a" * 40, "ci_verified": True},
        ]
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/950.invalid.json": {
                "number": 950, "status": "failed", "reason": "invalid-bundle",
            },
        })
        state = runner.observe(snap, {})
        runner.reconcile_android_uploads(state, snap, ledger)
        self.assertEqual(state["holds"]["android"], "android-upload:950")
        runner.acknowledge(state, "android-upload:950", snap)
        snap["now"] += 72 * 3600
        state = runner.observe(snap, state)
        runner.reconcile_android_uploads(state, snap, ledger)
        levels = {"android": "production"}
        self.assertFalse(runner.plan_tick(snap, state, levels)["actions"])
        # Positive control: the same fully soaked build would otherwise qualify.
        clean = state | {"invalid_android_uploads": []}
        self.assertEqual(runner.plan_tick(snap, clean, levels)["actions"][0]["kind"], "play-production")
        direct = release_train_fakes.MemoryLedgerStore({
            "artifacts/android/950.json": {"play_bundle_error": "Missing Android library"},
        })
        runner.reconcile_android_uploads(clean, snap, direct)
        self.assertFalse(runner.plan_tick(snap, clean, levels)["actions"])

    def test_only_strictly_newer_production_retires_a_rejection_during_backfill(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/9.invalid.json": {"number": 9, "status": "failed", "reason": "invalid-bundle"},
        })
        state = {"invalid_android_uploads": [9], "healthy_android_production": 9}
        runner.restore_invalid_android_hold(state)
        self.assertEqual(state["holds"]["android"], "android-upload:9")
        state["healthy_android_production"] = 10
        runner.resolve_android_upload(state, 9)
        with patch.object(ledger, "read_json", side_effect=runner.LedgerError("offline")):
            runner.record_invalid_android_upload(ledger, state, 9, [])
        self.assertNotIn("android", state["holds"])

    def test_only_healthy_play_supersession_retires_a_bundle_rejection(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/9.invalid.json": {"number": 9, "status": "failed", "reason": "invalid-bundle"},
            "uploads/android/9.json": {"number": 9, "status": "deferred"},
        })
        action = {"kind": "retry-android-upload", "platform": "android", "number": 9}
        operation = {"action": action, "status": "invalid-bundle"}
        state = {"operations": {runner.operation_key(action): operation}}
        production = {"production": [{"number": 10}]}
        runner.reconcile_android_uploads(state, {"android": production}, ledger)
        self.assertEqual(state["holds"]["android"], "android-upload:9")
        runner.reconcile_android_uploads(state, {"android": production | {"lifecycle_complete": True}}, ledger)
        runner.reconcile_operations(state, {})
        runner.reconcile_android_uploads(state, {}, ledger)
        self.assertNotIn("android", state["holds"])
        self.assertEqual(operation["status"], "superseded")
        self.assertEqual(state["resolved_android_uploads"], [9])
        self.assertNotIn("deferred_android", state)

        # A backup taken before the rejection can still show an in-flight retry.
        snapshot = {"android": production | {"lifecycle_complete": True}}
        for status in ("started", "ambiguous"):
            operation = {"action": action, "status": status}
            restored = {"operations": {runner.operation_key(action): operation}}
            for _ in range(2):
                runner.reconcile_operations(restored, snapshot)
                runner.reconcile_android_uploads(restored, snapshot, ledger)
                self.assertNotIn("android", restored["holds"])
                self.assertEqual(operation["status"], "superseded")

    def test_retiring_an_older_upload_hold_keeps_a_newer_rejection_on_hold(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/98.json": {"number": 98, "status": "failed"},
            "uploads/android/100.invalid.json": {
                "number": 100, "status": "failed", "reason": "invalid-bundle",
            },
        })
        state = {}
        for production, expected in ((97, 98), (99, 100)):
            android = {"lifecycle_complete": True, "production": [{"number": production, "version": "1.0.30"}]}
            actions, state, _ = self.mixed_tick(
                "production", state, ledger, candidate=str(expected).zfill(40), extra={"android": android},
            )
            self.assertEqual(state["holds"].get("android"), f"android-upload:{expected}")
            self.assertTrue(actions[0]["skip_play_upload"])
            state["last_build_started"] = {}

    def test_promotion_refreshes_the_ledger_after_planning(self):
        runtime = runner.Runtime.__new__(runner.Runtime)
        runtime.refresh_store_authorization = Mock()
        runtime.play, runtime.claim, runtime.deploy = Mock(), Mock(), Mock()
        action = {"kind": "play-production", "platform": "android",
                  "build": {"number": 10, "sha": "a" * 40},
                  "release_notes": release_train_fakes.release_notes_bundle("android")}
        rejected = {"tree": [{"path": "uploads/android/10.invalid.json"}]}
        for result in (Mock(returncode=0, stdout=json.dumps(rejected)), runner.LedgerError("unavailable")):
            with self.subTest(result=result):
                runtime.ledger = runner.GhLedgerStore("fixture")
                runtime.ledger._paths = frozenset()
                runtime.ledger._gh = Mock(side_effect=[result])
                plan = {"actions": [action]}
                state = {}
                execute_plan(plan, state, {"now": 3600}, Store(), runtime)
                runtime.play.promote.assert_not_called()
                self.assertTrue(plan["errors"])
                self.assertFalse(state.get("holds"))
                self.assertFalse(state.get("operations"))

    def test_production_draft_cannot_clear_an_ordinary_upload_failure(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/10.json": {"number": 10, "status": "failed"},
        })
        android = {"lifecycle_complete": True, "internal": [], "production": [{"number": 9}]}
        hold = {"android": "android-upload:10"}
        state = {"holds": hold.copy()}
        for releases in ([{"status": "draft", "builds": [{"number": 10}]}], []):
            android["releases"] = releases
            runner.reconcile_android_uploads(state, {"android": android}, ledger)
            self.assertEqual(state["holds"], hold)
            self.assertNotIn(10, state.get("resolved_android_uploads", []))
        android["internal"] = [{"number": 10}]
        runner.reconcile_android_uploads(state, {"android": android}, ledger)
        self.assertNotIn("android", state["holds"])

    def test_unreadable_internal_artifact_blocks_promotion_but_not_direct_builds(self):
        from test_release_train_coordinator import snapshot

        ledger = Mock()
        ledger.paths.return_value = ["artifacts/android/123.json"]
        ledger.read_json.side_effect = runner.LedgerError("private diagnostic")
        snap = snapshot()
        snap["android"].update(internal=[{
            "number": 123, "version": "1.0.40", "sha": "a" * 40, "ci_verified": True,
        }], production=[], play_rejected=True)
        actions, _, _ = self.mixed_tick("production", {}, ledger, extra={"android": snap["android"]})
        self.assertEqual([a["kind"] for a in actions if a.get("skip_play_upload")], ["build"])
        snap["android"]["play_rejected"] = False
        snap["changes"]["android"] = False
        state = runner.observe(snap, {})
        snap["now"] += 6 * 3600
        state = runner.observe(snap, state)
        runner.reconcile_android_uploads(state, snap, ledger)
        plan = runner.plan_tick(snap, state, {"android": "production"})
        self.assertFalse(plan["actions"])
        self.assertTrue(any("123" in error for error in plan["errors"]))

    def test_interrupted_rejection_holds_dispatch_until_ledger_repair(self):
        identity = {"number": 10, "sha": "a" * 40, "version": "1.0.1", "build_id": "original",
                    "artifact_name": "app.aab", "digest": "b" * 64}
        for status in (None, "deferred", "failed", "uploaded"):
            with self.subTest(status=status):
                files = {"artifacts/android-identities/10.json": identity | {
                    "play_bundle_error": "missing library",
                }}
                if status:
                    files["uploads/android/10.json"] = identity | {"status": status}
                ledger = release_train_fakes.MemoryLedgerStore(files)
                with patch.object(ledger, "create_json", side_effect=runner.LedgerError("outage")):
                    android, saved, output = self.mixed_tick("production", {}, ledger)
                self.assertFalse(android)
                self.assertIn("could not record rejected bundle 10", output)
                self.assertEqual(saved["holds"]["android"], "android-recording:10")
                self.assertEqual(saved["resolved_android_uploads"], [10])
                self.assertFalse(ledger.creates)

                saved["last_build_started"]["ios"] = 0
                android, saved, _ = self.mixed_tick("production", saved, ledger, candidate="c" * 40)
                self.assertEqual(saved["holds"]["android"], "android-upload:10")
                self.assertEqual(ledger.creates, ["uploads/android/10.invalid.json"])
                self.assertTrue(android[0]["skip_play_upload"])

    def test_rejection_discovery_and_backfill_agree_on_immutable_evidence(self):
        path = "uploads/android/10.invalid.json"
        record = {"schema": 1, "number": 10, "status": "failed", "reason": "invalid-bundle"}
        ledger = release_train_fakes.MemoryLedgerStore({path: record})
        state = {}
        for candidate in ("a" * 40, "b" * 40):
            actions, state, _ = self.mixed_tick("production", state, ledger, candidate=candidate)
            self.assertEqual(state["holds"]["android"], "android-upload:10")
            self.assertTrue(actions[0]["skip_play_upload"])
            state["last_build_started"] = {}
        self.assertFalse(ledger.creates)
        conflict = release_train_fakes.MemoryLedgerStore({path: record | {"reason": "other"}})
        actions, _, report = self.mixed_tick("production", {}, conflict)
        self.assertFalse(actions)
        self.assertIn("could not verify the upload ledger", report)

    def test_unreadable_rejection_stops_only_android_even_after_acknowledgement(self):
        path = "uploads/android/10.invalid.json"
        for level in ("production", "dry-run"):
            with self.subTest(level=level):
                ledger = Mock()
                ledger.paths.return_value = [path]
                ledger.read_json.side_effect = runner.LedgerError("private diagnostic")
                state = {"acknowledged": ["android-upload:10"], "invalid_android_uploads": [10]}
                android, _, output = self.mixed_tick(level, state, ledger)
                self.assertEqual(android, [])
                self.assertIn(path, output)
                self.assertNotIn("private diagnostic", output)
                self.assertNotIn("Would android:", output)
                ledger.create_json.assert_not_called()

    def test_scan_resolves_cached_upload_before_selecting_new_deferral(self):
        old = {"number": 9, "status": "deferred", "sha": "a" * 40}
        ledger = release_train_fakes.MemoryLedgerStore({"uploads/android/9.json": old})
        with patch.object(ledger, "paths", return_value=["uploads/android/9.json", "uploads/android/99.json"]):
            android, saved, _ = self.mixed_tick("production", {}, ledger)
        self.assertFalse(android)
        self.assertNotIn("deferred_android", saved)
        ledger.files["uploads/android/10.json"] = old | {"number": 10}
        # A previous runner could save the first record of an interrupted scan.
        state = {"deferred_android": old}
        runner.reconcile_android_uploads(
            state, {"android": {"lifecycle_complete": True, "internal": [old]}}, ledger,
        )
        self.assertEqual(state["resolved_android_uploads"], [9])
        self.assertEqual(state["deferred_android"]["number"], 10)
        android, _, _ = self.mixed_tick("production", state, ledger)
        self.assertEqual([(a["kind"], a["number"]) for a in android], [("retry-android-upload", 10)])

    def test_multiple_unresolved_uploads_hold_only_android_without_choosing_one(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            f"uploads/android/{n}.json": {"number": n, "status": "deferred"} for n in (9, 10)
        })
        android, saved, output = self.mixed_tick("production", {}, ledger)
        self.assertFalse(android)
        self.assertNotIn("deferred_android", saved)
        self.assertIn("multiple deferred artifacts", output)

    def test_incomplete_scan_restores_known_rejection_before_reading_deferrals(self):
        rejection = "uploads/android/9.invalid.json"
        ledger = release_train_fakes.MemoryLedgerStore({
            rejection: {"number": 9, "status": "failed", "reason": "invalid-bundle"},
        })
        # The unreadable deferral sorts first lexically.
        with patch.object(ledger, "paths", return_value=["uploads/android/10.json", rejection]):
            android, saved, _ = self.mixed_tick("production", {"deferred_android": {"number": 9}}, ledger)
        self.assertFalse(android)
        self.assertEqual(saved["resolved_android_uploads"], [9])
        self.assertNotIn("deferred_android", saved)

    def test_android_rejection_repair_respects_platform_level_and_allows_ios_build(self):
        for level in ("off", "dry-run", "build", "production"):
            with self.subTest(level=level):
                state = {
                    "invalid_android_uploads": [10], "resolved_android_uploads": [10],
                    "holds": {"android": "android-recording:10"},
                }
                ledger = Mock()
                ledger.paths.return_value = []
                ledger.create_json.side_effect = runner.LedgerError("outage")
                android, saved, output = self.mixed_tick(level, state, ledger)
                self.assertEqual(android, [])
                self.assertEqual(saved["holds"]["android"], "android-recording:10")
                if level in {"off", "dry-run"}:
                    ledger.create_json.assert_not_called()
                else:
                    ledger.create_json.assert_called_once()
                    self.assertIn("android: could not record rejected bundle 10", output)

    def test_conflicting_rejection_record_blocks_dispatch_without_overwriting_it(self):
        path = "uploads/android/10.invalid.json"
        conflict = {"number": 11, "status": "failed"}
        ledger = release_train_fakes.MemoryLedgerStore({path: conflict})
        state = {"holds": {"android": "android-upload:10"}}
        errors = []
        runner.record_invalid_android_upload(ledger, state, 10, errors)
        self.assertEqual(state["holds"]["android"], "android-recording:10")
        self.assertTrue(errors)
        self.assertEqual(ledger.read_json(path), conflict)

    def test_ledger_outage_cannot_replace_an_ambiguous_direct_dispatch_hold(self):
        dispatch = "build:android:" + "c" * 40 + ":1"
        state = {"invalid_android_uploads": [10], "holds": {"android": dispatch}}
        ledger = Mock()
        ledger.paths.side_effect = runner.LedgerError("outage")
        android, saved, _ = self.mixed_tick("production", state, ledger)
        ledger.paths.assert_called_once()
        self.assertEqual(android, [])
        self.assertEqual(saved["holds"]["android"], dispatch)

    def test_play_ledger_failure_does_not_pause_eligible_apks_or_lag_alerts(self):
        from test_android_distribution import approved_snapshot

        snapshot = approved_snapshot()
        snapshot["distribution"]["downloads"][0]["recorded_at"] -= 7 * 86400
        extra = {k: snapshot[k] for k in ("distribution", "direct")}
        for failure in ("read", "write"):
            with self.subTest(failure=failure):
                ledger = Mock()
                ledger.paths.return_value = ["uploads/android/10.invalid.json"] if failure == "read" else []
                ledger.read_json.side_effect = runner.LedgerError("outage")
                ledger.create_json.side_effect = runner.LedgerError("outage")
                state = {"invalid_android_uploads": [10]} if failure == "write" else {}
                android, _, output = self.mixed_tick("production", state, ledger, extra=extra)
                self.assertEqual([action["kind"] for action in android], ["android-distribution"])
                self.assertEqual(android[0]["build"]["number"], 123)
                self.assertIn("Android direct distribution lags", output)

    def test_acknowledged_rejection_backfill_retries_without_blocking_new_builds(self):
        state = {"invalid_android_uploads": [10], "acknowledged": ["android-upload:10"]}
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/10.json": {"number": 10, "status": "deferred", "sha": "a" * 40},
        })
        with patch.object(ledger, "create_json", side_effect=runner.LedgerError("outage")):
            android, saved, output = self.mixed_tick("production", state, ledger, extra={
                "android": {"lifecycle_complete": True, "production": [{"number": 11, "version": "1.0.30"}]},
            })
        self.assertIn("could not record rejected bundle 10", output)
        self.assertEqual(saved["resolved_android_uploads"], [10])
        self.assertEqual([action["kind"] for action in android], ["build"])
        self.assertFalse(android[0].get("skip_play_upload"))
        saved["last_build_started"]["ios"] = 0
        self.mixed_tick("production", saved, ledger, candidate="c" * 40)
        self.assertEqual(ledger.creates, ["uploads/android/10.invalid.json"])
        android, recovered, _ = self.mixed_tick("build", {}, ledger)
        self.assertEqual(android, [])
        self.assertEqual(recovered["resolved_android_uploads"], [10])
        self.assertNotIn("deferred_android", recovered)

    def test_acknowledging_invalid_deferred_bundle_allows_new_android_build(self):
        import hashlib

        missing = "base/lib/armeabi-v7a/libapp.so"
        data = release_train_fakes.android_bundle_bytes(omit=missing)
        record = {
            "number": 10, "version": "1.0.31", "sha": "a" * 40,
            "digest": hashlib.sha256(data).hexdigest(),
            "build_id": "123", "artifact_name": "app.aab",
            "release_notes": release_train_fakes.release_notes_bundle("android"),
        }
        candidate = "b" * 40
        runtime = runner.Runtime.__new__(runner.Runtime)
        runtime.ledger = release_train_fakes.MemoryLedgerStore({
            "artifacts/android/10.json": record,
            "uploads/android/10.json": record | {"status": "deferred"},
        })
        runtime.cm = Mock(return_value={"data": {
            "commit": {"hash": record["sha"]},
            "artifacts": [{"name": record["artifact_name"], "url": "private"}],
        }})
        runtime.download = lambda url, path: path.write_bytes(data)
        runtime.prepare_action = lambda action, snapshot: action.update(
            release_notes=record["release_notes"],
        )
        runtime.refresh_store_authorization = Mock()
        runtime.play = Mock()
        runtime.audit_observations = Mock(return_value=[])
        runtime.snapshot = Mock(return_value={
            "now": 2000000000, "candidate": candidate, "ci_passed": True,
            "changes": {"android": True}, "cm": [],
            "android": {"internal": [], "production": [], "lifecycle_complete": True},
        })
        runtime.store = Store()
        runtime.store.save({})
        runtime.store.load = lambda: copy.deepcopy(runtime.store.saves[-1])
        env = {
            "GITHUB_REF": "refs/heads/main", "GITHUB_EVENT_NAME": "schedule",
            "GITHUB_REPOSITORY": "owner/repo",
            "GITHUB_WORKFLOW_REF": "owner/repo/.github/workflows/release_train.yml@refs/heads/main",
            "GITHUB_SHA": candidate, "GITHUB_WORKFLOW_SHA": candidate,
            "RELEASE_TRAIN_ANDROID": "build",
        }
        output = io.StringIO()
        with (
            patch.object(runner, "Runtime", return_value=runtime),
            patch.object(runner.subprocess, "check_output", return_value=candidate),
            patch.object(runner, "reconcile"),
            patch.object(runner, "publish_release_drafts", return_value=[]),
            patch.object(runner, "screen_store_review", return_value={}),
            redirect_stdout(output),
        ):
            self.assertEqual(runner.main(env), 1)
            self.assertIn(missing, output.getvalue())
            held = runtime.store.load()
            self.assertEqual(held.get("holds", {}).get("android"), "android-upload:10")
            # A rolled-back scanner consults only resolved_android_uploads.
            self.assertEqual(held["resolved_android_uploads"], [10])
            self.assertEqual(held["invalid_android_uploads"], [10])
            runtime.execute = Mock(return_value={})
            # Recover the dispatch on the current runner before rollback, even
            # if a restored state has lost the invalid upload list.
            direct = {"kind": "build", "platform": "android", "sha": "c" * 40,
                      "attempt": 1, "skip_play_upload": True}
            legacy = copy.deepcopy(held)
            execute_plan({"actions": [direct]}, legacy, {}, runtime.store, Provider(runtime.store))
            legacy.pop("invalid_android_uploads")
            runtime.store.save(legacy)
            runtime.snapshot.return_value["cm"] = [direct | {"id": "123", "status": "finished"}]
            self.assertEqual(runner.main(env), 1)
            self.assertEqual(runtime.store.load()["holds"]["android"], "android-upload:10")
            self.assertEqual(runtime.ledger.read_json("uploads/android/10.json")["status"], "deferred")
            runtime.snapshot.return_value["cm"] = []
            # An interruption after the state save leaves the failure record
            # missing. Repair it before any new direct build is dispatched.
            runtime.ledger.files.pop("uploads/android/10.invalid.json")
            runtime.store.save(held)
            self.assertEqual(runner.main(env), 1)
            self.assertEqual(runtime.ledger.read_json("uploads/android/10.invalid.json")["status"], "failed")
            runtime.execute.assert_not_called()
            # A state written by the first guard knows only the invalid list.
            runtime.store.save({k: v for k, v in held.items() if k != "resolved_android_uploads"})
            self.assertEqual(runner.main(env), 1)
            repaired = runtime.store.load()
            self.assertNotIn("deferred_android", repaired)
            self.assertEqual(repaired["resolved_android_uploads"], [10])
            # Simulate rollback by dropping fields unknown to the old scanner.
            repaired.pop("invalid_android_uploads")
            runtime.store.save(repaired)
            self.assertEqual(runner.main(env | {
                "GITHUB_EVENT_NAME": "workflow_dispatch",
                "RELEASE_ACKNOWLEDGE": "android-upload:10",
            }), 0)

        self.assertEqual(runtime.execute.call_count, 1)
        next_action = runtime.execute.call_args.args[0]
        self.assertEqual((next_action["kind"], next_action["sha"]), ("build", candidate))
        self.assertNotIn("deferred_android", runtime.store.load())
        runtime.refresh_store_authorization.assert_not_called()
        runtime.play.upload.assert_not_called()

    def test_deferred_digest_is_checked_before_upload(self):
        from release_train.runner import Runtime

        class Play:
            def upload(self, *args):
                raise AssertionError("mismatched bytes must not be uploaded")

        runtime = Runtime.__new__(Runtime)
        runtime.play = Play()
        record = {
            "number": 10,
            "version": "1.0.31",
            "sha": "a" * 40,
            "digest": "a" * 64,
            "build_id": "123",
            "artifact_name": "app.aab",
            "release_notes": release_train_fakes.release_notes_bundle('android'),
        }
        runtime.ledger = release_train_fakes.MemoryLedgerStore({"artifacts/android/10.json": record})
        runtime.cm = lambda *args: {
            "data": {
                "commit": {"hash": "a" * 40},
                "artifacts": [{"name": "app.aab", "url": "private"}],
            }
        }
        runtime.download = lambda url, path: path.write_bytes(b"tampered")
        with self.assertRaisesRegex(ProviderError, "digest"):
            runtime.execute(
                record | {"kind": "retry-android-upload", "platform": "android"}, {}, {}
            )


if __name__ == "__main__":
    unittest.main()


class HistoricalBuildTest(unittest.TestCase):
    def test_allocated_build_without_completed_provenance_is_not_promotable(self):
        from release_train.runner import Runtime
        from release_train_fakes import MemoryLedgerStore

        runtime = Runtime.__new__(Runtime)
        runtime.ledger = MemoryLedgerStore({'allocations/builds/ios/999.json': {
            'version': '1.0.31', 'source_sha': 'a' * 40,
            'reservation_key': 'manual/first',
        }})
        incomplete = runtime.identity('ios', 999, '1.0.31')
        self.assertIsNone(incomplete['sha'])
        self.assertTrue(incomplete['legacy'])
        self.assertTrue(incomplete['provenance_incomplete'])
        runtime.ledger.files['releases/ios/1.0.31+999.json'] = {
            'platform': 'ios', 'release_version': '1.0.31+999',
            'build_source_commit': 'a' * 40, 'patchable': True,
        }
        self.assertEqual(runtime.identity('ios', 999, '1.0.31')['sha'], 'a' * 40)
        runtime.ledger.files['releases/ios/1.0.31+999.json']['build_source_commit'] = 'b' * 40
        with self.assertRaisesRegex(ProviderError, 'completed provenance'):
            runtime.identity('ios', 999, '1.0.31')

    def test_pre_provenance_ios_builds_are_observation_only(self):
        from release_train.runner import Runtime

        class Ledger:
            def paths(self):
                return frozenset({"releases/ios/1.0.30+900.json"})

        runtime = Runtime.__new__(Runtime)
        runtime.ledger = Ledger()
        old = runtime.identity("ios", 100, "1.0.1", allow_historical=True)
        self.assertTrue(old["legacy"])
        self.assertIsNone(old["sha"])
        with self.assertRaises(ProviderError):
            runtime.identity("ios", 901, "1.0.31", allow_historical=True)


class MissingRetainedArtifactTest(unittest.TestCase):
    def test_missing_or_expired_artifact_still_stops_the_queue(self):
        runtime = runner.Runtime.__new__(runner.Runtime)
        url = "https://storage.googleapis.com/fixture/app.aab"
        for status in (404, 410):
            with self.subTest(status=status), patch("urllib.request.build_opener") as opener:
                opener.return_value.open.side_effect = urllib.error.HTTPError(
                    url, status, "missing", {}, None,
                )
                with self.assertRaisesRegex(ProviderError, "queue stopped") as caught:
                    runtime.download(url, Path("unused"), authenticated=False)
                self.assertNotIsInstance(caught.exception, runner.BeforeStoreMutationError)

    def test_auth_and_service_errors_do_not_prove_the_artifact_is_missing(self):
        runtime = runner.Runtime.__new__(runner.Runtime)
        url = "https://storage.googleapis.com/fixture/app.aab"
        for status in (401, 403, 503):
            with self.subTest(status=status), patch("urllib.request.build_opener") as opener:
                opener.return_value.open.side_effect = urllib.error.HTTPError(
                    url, status, "unavailable", {}, None,
                )
                with self.assertRaises(urllib.error.HTTPError):
                    runtime.download(url, Path("unused"), authenticated=False)

    def test_expired_build_metadata_stops_the_deferred_retry(self):
        runtime = runner.Runtime.__new__(runner.Runtime)
        runtime.env = {"CODEMAGIC_API_TOKEN": "fixture"}
        for status in (404, 410, 503):
            with self.subTest(status=status), patch("urllib.request.build_opener") as opener:
                opener.return_value.open.side_effect = urllib.error.HTTPError(
                    "https://codemagic.io/api/v3/builds/123", status, "unavailable", {}, io.BytesIO(),
                )
                with self.assertRaises(ProviderError) as caught:
                    runtime.download_retry_bundle({"build_id": "123"}, Path("unused"))
                self.assertEqual(isinstance(caught.exception, runner.BeforeStoreMutationError), status == 503)

    def test_missing_retained_artifact_stops_queue_without_rebuild(self):
        from release_train.runner import Runtime

        record = {
            "number": 10,
            "version": "1.0.31",
            "sha": "a" * 40,
            "digest": "a" * 64,
            "build_id": "123",
            "artifact_name": "app.aab",
            "release_notes": release_train_fakes.release_notes_bundle('android'),
        }

        runtime = Runtime.__new__(Runtime)
        runtime.ledger = release_train_fakes.MemoryLedgerStore({"artifacts/android/10.json": record})
        runtime.cm = lambda *args: {
            "data": {"commit": {"hash": "a" * 40}, "artifacts": []}
        }
        with self.assertRaisesRegex(ProviderError, "missing"):
            runtime.execute(
                record | {"kind": "retry-android-upload", "platform": "android"}, {}, {}
            )


class ReleaseNotesConsumerTest(unittest.TestCase):
    def test_note_generation_failure_does_not_spend_build_attempt(self):
        from unittest.mock import patch

        from release_train.runner import Runtime
        from release_train_fakes import MemoryLedgerStore

        runtime = Runtime.__new__(Runtime)
        runtime.env = {'PROVENANCE_TOKEN': 'private', 'PUBLIC_PEOPLE_LIST_POLICY': '[]'}
        runtime.ledger = MemoryLedgerStore()
        runtime.cm = lambda *args: (_ for _ in ()).throw(AssertionError('No Codemagic call before notes'))
        state = {}
        plan = {'actions': [{'kind': 'build', 'platform': 'ios', 'sha': 'a' * 40, 'attempt': 1}]}
        with patch('release_train.release_notes.ensure_bundle', side_effect=ProviderError('Notes unavailable')):
            execute_plan(plan, state, {}, Store(), runtime)
        self.assertFalse(state.get('operations'))
        self.assertFalse(state.get('attempts'))
        self.assertFalse(state.get('holds'))
        self.assertIn('Notes unavailable', plan['errors'][0])

    def test_public_beta_uses_source_bundle_without_git_log_copy(self):
        from unittest.mock import patch

        from release_train.runner import Runtime
        from release_train_fakes import MemoryLedgerStore, release_notes_bundle

        runtime = Runtime.__new__(Runtime)
        runtime.env = {}
        runtime.ledger = MemoryLedgerStore()
        submitted = []
        class Apple:
            def submit_beta(self, build, notes):
                submitted.append((build, notes))
        runtime.apple = Apple()
        runtime.deploy = lambda *args: None
        build = {'id': '10', 'sha': 'a' * 40, 'number': 10}
        bundle = release_notes_bundle()
        with patch('release_train.release_notes.ensure_bundle', return_value=bundle) as ensure, patch('release_train.runner.subprocess.check_output', side_effect=AssertionError('Raw git titles must not become release copy')):
            action = {'kind': 'public-beta', 'platform': 'ios', 'build': build}
            snapshot = {'ios': {'builds': []}}
            runtime.prepare_action(action, snapshot)
            runtime.execute(action, {}, snapshot)
        self.assertEqual(submitted[0][1], [{'language': 'en-US', 'text': 'Try recording a loop.'}])
        self.assertEqual(ensure.call_args.args[:2], ('ios', 'a' * 40))

    def test_android_retry_keeps_retained_bundle_when_production_changes(self):
        import hashlib
        from unittest.mock import patch

        from release_train.runner import Runtime
        from release_train_fakes import MemoryLedgerStore, release_notes_bundle

        aab_bytes = release_train_fakes.android_bundle_bytes()

        bundle = release_notes_bundle('android')
        record = {'number': 10, 'version': '1.0.31', 'sha': 'a' * 40,
                  'digest': hashlib.sha256(aab_bytes).hexdigest(),
                  'build_id': '123', 'artifact_name': 'app.aab', 'release_notes': bundle}
        runtime = Runtime.__new__(Runtime)
        runtime.env = {}
        runtime.ledger = MemoryLedgerStore({'artifacts/android/10.json': record})
        runtime.cm = lambda *args: {'data': {'commit': {'hash': 'a' * 40}, 'artifacts': [{'name': 'app.aab', 'url': 'private'}]}}
        runtime.download = lambda url, path: path.write_bytes(aab_bytes)
        uploaded = []
        class Play:
            def upload(self, path, number, digest, *, notes):
                uploaded.append((number, notes))
        runtime.play = Play()
        for bound in (False, True):
            with self.subTest(bound=bound), patch(
                'release_train.release_notes.ensure_bundle',
                side_effect=AssertionError('Retained notes must not regenerate'),
            ):
                if bound:
                    runtime.ledger.files["artifacts/android-identities/10.json"] = {
                        key: record[key] for key in runner.ANDROID_IDENTITY_FIELDS
                    }
                uploaded.clear()
                runtime.execute(record | {'kind': 'retry-android-upload', 'platform': 'android'}, {},
                                {'android': {'production': [{'number': 11, 'sha': 'd' * 40}]}})
                self.assertEqual(uploaded, [(10, bundle['google_play'])])

    def test_android_retry_rejects_notes_from_other_source_before_upload(self):
        import hashlib

        from release_train.runner import Runtime
        from release_train_fakes import MemoryLedgerStore, release_notes_bundle

        record = {'number': 10, 'version': '1.0.31', 'sha': 'a' * 40,
                  'digest': hashlib.sha256(b'original signed aab').hexdigest(),
                  'build_id': '123', 'artifact_name': 'app.aab',
                  'release_notes': release_notes_bundle('android', 'd' * 40)}
        runtime = Runtime.__new__(Runtime)
        runtime.env = {}
        runtime.ledger = MemoryLedgerStore({'artifacts/android/10.json': record})
        runtime.cm = lambda *args: {'data': {'commit': {'hash': 'a' * 40}, 'artifacts': [{'name': 'app.aab', 'url': 'private'}]}}
        runtime.download = lambda url, path: (_ for _ in ()).throw(AssertionError('Wrong-source notes must fail first'))
        with self.assertRaises(ProviderError):
            runtime.execute(record | {'kind': 'retry-android-upload', 'platform': 'android'}, {}, {})

    def test_promotion_reuses_source_notes_after_live_baseline_advances(self):
        from unittest.mock import patch

        from release_train.runner import Runtime
        from release_train_fakes import MemoryLedgerStore, release_notes_bundle
        bundle = release_notes_bundle('android')
        runtime = Runtime.__new__(Runtime)
        runtime.env = {}
        from release_train.release_notes import policy_digest
        bundle['policy_sha256'] = policy_digest()
        runtime.ledger = MemoryLedgerStore({'release-notes/android/' + 'a' * 40 + '/' + 'b' * 40 + '-' + policy_digest() + '.json': bundle})
        promoted = []
        class Play:
            def promote(self, number, *, notes):
                promoted.append((number, notes))
        runtime.play = Play()
        runtime.claim = lambda *args: None
        runtime.deploy = lambda *args: None
        with patch('release_train.release_notes.production_baseline', side_effect=AssertionError('Original bundle must survive newer production')):
            action = {'kind': 'play-production', 'platform': 'android', 'build': {'number': 10, 'sha': 'a' * 40}}
            snapshot = {'now': 123, 'android': {'production': [{'number': 11, 'sha': 'd' * 40}]}}
            runtime.prepare_action(action, snapshot)
            runtime.execute(action, {}, snapshot)
        self.assertEqual(promoted, [(10, bundle['google_play'])])

class SnapshotChangesTest(unittest.TestCase):
    def test_existing_build_baselines_still_detect_app_changes(self):
        from unittest.mock import patch

        from release_train.runner import Runtime

        runtime = Runtime.__new__(Runtime)
        runtime.list_builds = list
        runtime.candidate = lambda: 'b' * 40
        state = {'last_built_source': {'ios': 'a' * 40, 'android': 'a' * 40}}
        with patch('release_train.runner.subprocess.check_output', return_value='mobile/lib/main.dart\n'):
            snapshot = runtime.snapshot(state, {'ios': 'off', 'android': 'off'})
        self.assertEqual(snapshot['changes'], {'ios': True, 'macos': True, 'android': True})


class StoreAuthorizationRefreshTest(unittest.TestCase):
    def test_apple_mutations_refresh_authorization_after_note_generation(self):
        from unittest.mock import patch

        from release_train.providers import Apple
        from release_train.runner import Runtime
        from release_train_fakes import release_notes_bundle

        for kind in ['public-beta', 'app-store']:
            with self.subTest(kind=kind):
                clock = {'now': 0}
                requests = []

                def http(method, url, headers=None, body=None, *, clock=clock, requests=requests):
                    # The snapshot token was minted at t=0 and expires at t=1190.
                    if clock['now'] > 1190 and headers['Authorization'] != 'Bearer fresh-apple':
                        raise ProviderError('Apple authorization expired before store mutation')
                    requests.append((method, url, body))
                    if url.endswith(('/betaBuildLocalizations', '/appStoreVersionLocalizations')):
                        return {'data': [{'id': 'english', 'attributes': {'locale': 'en-US'}}]}
                    return {'data': None if method == 'GET' else {'id': 'review'}}

                runtime = Runtime.__new__(Runtime)
                runtime.env = {}
                runtime.apple = Apple('snapshot-apple', 'primary-group', request=http)
                runtime.apple.groups = ['primary-group', 'secondary-group']
                original_client = runtime.apple
                runtime.claim = lambda *args: None
                runtime.deploy = lambda *args: None
                bundle = release_notes_bundle()

                def generate(*args, clock=clock, bundle=bundle):
                    clock['now'] = 1200
                    return bundle

                def fresh_token(env, clock=clock):
                    self.assertEqual(clock['now'], 1200)
                    return 'fresh-apple'

                runtime.release_bundle = generate
                build = {'id': '10', 'number': 10, 'version': '1.0.31', 'sha': 'a' * 40,
                         'external': 'BETA_APPROVED', 'groups': ['primary-group']}
                snapshot = {'now': 1200, 'ios': {'versions': [
                    {'id': 'v', 'version': '1.0.31', 'state': 'PREPARE_FOR_SUBMISSION'}]}}
                with patch('release_train.runner.apple_token', side_effect=fresh_token):
                    action = {'kind': kind, 'platform': 'ios', 'build': build}
                    runtime.prepare_action(action, snapshot)
                    runtime.execute(action, {}, snapshot)
                self.assertIs(runtime.apple, original_client)
                self.assertIs(runtime.apple.request, http)
                self.assertEqual(runtime.apple.groups, ['primary-group', 'secondary-group'])
                self.assertTrue(any(method != 'GET' for method, _, _ in requests))
                if kind == 'public-beta':
                    self.assertTrue(any('/betaGroups/secondary-group/' in url for _, url, _ in requests))

    def test_play_promotion_refreshes_authorization_after_note_generation(self):
        from unittest.mock import patch

        from release_train.providers import Play
        from release_train.runner import Runtime
        from release_train_fakes import release_notes_bundle

        clock = {'now': 0}
        requests = []

        def http(method, url, headers=None, body=None):
            if clock['now'] > 3500 and headers['Authorization'] != 'Bearer fresh-play':
                raise ProviderError('Play authorization expired before store mutation')
            requests.append((method, url, body))
            return {'id': 'edit'}

        runtime = Runtime.__new__(Runtime)
        runtime.ledger = release_train_fakes.MemoryLedgerStore()
        runtime.env = {'GOOGLE_PLAY_SERVICE_ACCOUNT_JSON': 'protected-credentials'}
        runtime.play = Play('snapshot-play', request=http)
        original_client = runtime.play
        runtime.claim = lambda *args: None
        runtime.deploy = lambda *args: None
        bundle = release_notes_bundle('android')

        def generate(*args):
            clock['now'] = 3600
            return bundle

        def fresh_token(credentials):
            self.assertEqual(credentials, 'protected-credentials')
            self.assertEqual(clock['now'], 3600)
            return 'fresh-play'

        runtime.release_bundle = generate
        with patch('release_train.runner.play_token', side_effect=fresh_token):
            action = {'kind': 'play-production', 'platform': 'android',
                      'build': {'number': 10, 'sha': 'a' * 40}}
            runtime.prepare_action(action, {'now': 3600})
            runtime.execute(action, {}, {'now': 3600})
        self.assertIs(runtime.play, original_client)
        self.assertIs(runtime.play.request, http)
        self.assertEqual(next(body for method, _, body in requests if method == 'PUT')['releases'][0]['releaseNotes'], bundle['google_play'])

    def test_android_retry_refreshes_authorization_after_slow_artifact_download(self):
        import hashlib
        from unittest.mock import patch

        from release_train.providers import Play
        from release_train.runner import Runtime
        from release_train_fakes import MemoryLedgerStore, release_notes_bundle

        aab_bytes = release_train_fakes.android_bundle_bytes()

        clock = {'now': 0}
        requests = []

        def http(method, url, headers=None, body=None, *, timeout=60):
            if clock['now'] > 3500 and headers['Authorization'] != 'Bearer fresh-play':
                raise ProviderError('Play authorization expired during artifact download')
            requests.append((method, url, body))
            return {'versionCode': 10} if '/bundles?' in url else {'id': 'edit'}

        bundle = release_notes_bundle('android')
        record = {'number': 10, 'version': '1.0.31', 'sha': 'a' * 40,
                  'digest': hashlib.sha256(aab_bytes).hexdigest(),
                  'build_id': '123', 'artifact_name': 'app.aab', 'release_notes': bundle}
        runtime = Runtime.__new__(Runtime)
        runtime.env = {'GOOGLE_PLAY_SERVICE_ACCOUNT_JSON': 'protected-credentials'}
        runtime.ledger = MemoryLedgerStore({'artifacts/android/10.json': record})
        runtime.play = Play('snapshot-play', request=http)
        runtime.cm = lambda *args: {'data': {'commit': {'hash': 'a' * 40}, 'artifacts': [{'name': 'app.aab', 'url': 'private'}]}}

        def download(url, path):
            path.write_bytes(aab_bytes)
            clock['now'] = 3600

        def fresh_token(credentials):
            self.assertEqual(clock['now'], 3600)
            return 'fresh-play'

        runtime.download = download
        state = {}
        with patch('release_train.runner.play_token', side_effect=fresh_token):
            runtime.execute(record | {'kind': 'retry-android-upload', 'platform': 'android'}, state, {})
        self.assertEqual(state['resolved_android_uploads'], [10])
        self.assertTrue(any('/bundles?' in url for _, url, _ in requests))


class NotesPreparationJournalTest(unittest.TestCase):
    def test_ledger_preparation_failure_leaves_other_actions_runnable(self):
        from release_train.ledger import LedgerError
        from release_train.runner import Runtime

        class Ledger:
            def paths(self):
                raise LedgerError('Ledger unavailable')

        class Apple:
            def __init__(self):
                self.attached = []

            def attach_groups(self, build):
                self.attached.append(build['id'])

        runtime = Runtime.__new__(Runtime)
        runtime.env = {}
        runtime.ledger = Ledger()
        runtime.apple = Apple()
        state = {}
        build = {'id': '10', 'number': 10, 'sha': 'a' * 40}
        plan = {'actions': [{'kind': 'public-beta', 'platform': 'ios', 'build': build},
                            {'kind': 'attach-beta-groups', 'platform': 'ios', 'build': build}]}
        execute_plan(plan, state, {}, Store(), runtime)
        self.assertIn('ledger', plan['errors'][0])
        self.assertFalse(state.get('holds'))
        self.assertFalse(state.get('attempts'))
        self.assertEqual(runtime.apple.attached, ['10'])
        self.assertEqual(list(state['operations']), ['attach-beta-groups:ios:10'])
        self.assertEqual(state['operations']['attach-beta-groups:ios:10']['status'], 'done')

    def test_journal_does_not_duplicate_retained_localized_copy(self):
        from release_train_fakes import release_notes_bundle

        bundle = release_notes_bundle('android')
        state = {}
        store = Store()
        provider = Provider(store)
        action = {'kind': 'play-production', 'platform': 'android',
                  'build': {'number': 10, 'sha': 'a' * 40}, 'release_notes': bundle}
        execute_plan({'actions': [action]}, state, {}, store, provider)
        self.assertEqual(provider.calls[0]['release_notes'], bundle)
        self.assertNotIn('release_notes', state['operations']['play-production:android:10']['action'])
        self.assertTrue(all('release_notes' not in saved['operations']['play-production:android:10']['action']
                            for saved in store.saves))

    def test_generation_failure_for_every_store_action_does_not_create_operation_or_hold(self):
        import hashlib
        from unittest.mock import patch

        from release_train.runner import Runtime
        from release_train_fakes import MemoryLedgerStore

        record = {'number': 10, 'version': '1.0.31', 'sha': 'a' * 40,
                  'digest': hashlib.sha256(b'original signed aab').hexdigest(),
                  'build_id': '123', 'artifact_name': 'app.aab'}
        for kind, platform in [('public-beta', 'ios'), ('app-store', 'ios'),
                               ('play-production', 'android'), ('retry-android-upload', 'android')]:
            with self.subTest(kind=kind):
                runtime = Runtime.__new__(Runtime)
                runtime.env = {}
                runtime.ledger = MemoryLedgerStore({'artifacts/android/10.json': record})
                runtime.cm = lambda *args: {'data': {'commit': {'hash': 'a' * 40}, 'artifacts': [{'name': 'app.aab', 'url': 'private'}]}}
                runtime.download = lambda url, path: path.write_bytes(b'original signed aab')
                state = {}
                action = {'kind': kind, 'platform': platform}
                if kind == 'retry-android-upload':
                    action.update(record)
                else:
                    action['build'] = {'id': '10', 'number': 10, 'version': '1.0.31', 'sha': 'a' * 40}
                plan = {'actions': [action]}
                with patch('release_train.release_notes.ensure_bundle', side_effect=ProviderError('Model timed out')):
                    execute_plan(plan, state, {}, Store(), runtime)
                self.assertFalse(state.get('operations'))
                self.assertFalse(state.get('holds'))
                self.assertFalse(state.get('attempts'))
                self.assertIn('Model timed out', plan['errors'][0])

    def test_wrong_source_notes_fail_before_store_journal(self):
        from unittest.mock import patch

        from release_train.runner import Runtime
        from release_train_fakes import MemoryLedgerStore, release_notes_bundle

        runtime = Runtime.__new__(Runtime)
        runtime.env = {}
        runtime.ledger = MemoryLedgerStore()
        state = {}
        action = {'kind': 'public-beta', 'platform': 'ios', 'build': {'id': '10', 'number': 10, 'sha': 'a' * 40}}
        with patch('release_train.release_notes.ensure_bundle', return_value=release_notes_bundle(source='d' * 40)):
            execute_plan({'actions': [action]}, state, {}, Store(), runtime)
        self.assertFalse(state.get('operations'))
        self.assertFalse(state.get('holds'))

    def test_retry_artifact_identity_conflict_fails_before_store_journal(self):
        from release_train.runner import Runtime
        from release_train_fakes import MemoryLedgerStore, release_notes_bundle

        record = {'number': 10, 'version': '1.0.31', 'sha': 'a' * 40, 'digest': 'b' * 64,
                  'build_id': '123', 'artifact_name': 'app.aab', 'release_notes': release_notes_bundle('android')}
        runtime = Runtime.__new__(Runtime)
        runtime.env = {}
        runtime.ledger = MemoryLedgerStore({'artifacts/android/10.json': record})
        state = {}
        action = record | {'kind': 'retry-android-upload', 'platform': 'android', 'digest': 'c' * 64}
        plan = {'actions': [action]}
        execute_plan(plan, state, {}, Store(), runtime)
        self.assertFalse(state.get('operations'))
        self.assertFalse(state.get('holds'))
        self.assertIn('identity conflicts', plan['errors'][0])

    def test_unreadable_retry_artifact_keeps_apk_distribution_and_retry_eligible(self):
        record = {
            "number": 10, "sha": "a" * 40, "version": "1.0.1", "digest": "b" * 64,
            "build_id": "123", "artifact_name": "app.aab",
            "release_notes": release_train_fakes.release_notes_bundle("android"),
        }
        retry = record | {"kind": "retry-android-upload", "platform": "android"}
        direct = {"kind": "android-distribution", "platform": "android", "build": {"number": 11}}
        transfer_faults = {"short response", "early EOF", "download timeout"}
        for fault in (
            "first read", "second read", "missing artifacts", "temporary directory",
            "metadata timeout", "missing commit", *sorted(transfer_faults),
        ):
            with self.subTest(fault=fault), patch("urllib.request.build_opener") as opener:
                runtime = runner.Runtime.__new__(runner.Runtime)
                runtime.env = {"CODEMAGIC_API_TOKEN": "fixture"}
                runtime.ledger = Mock()
                runtime.ledger.paths.return_value = {"artifacts/android/10.json"}
                reads = 1 if fault == "first read" else 2
                if fault.endswith("read"):
                    runtime.ledger.read_json.side_effect = (
                        [record] * (reads - 1) + [runner.LedgerError("private diagnostic")]
                    )
                else:
                    runtime.ledger.read_json.return_value = record
                    if fault != "metadata timeout":
                        runtime.cm = Mock(return_value={"data": {"commit": {"hash": record["sha"]}}})
                    if fault == "missing commit":
                        runtime.cm.return_value["data"].pop("commit")
                    if fault in transfer_faults or fault == "missing commit":
                        runtime.cm.return_value["data"]["artifacts"] = [
                            {"name": record["artifact_name"], "url": "https://codemagic.io/artifacts/123"},
                        ]
                    if fault == "early EOF":
                        sock = Mock()
                        sock.makefile.return_value = io.BytesIO(
                            b"HTTP/1.1 200 OK\r\nContent-Length: 128\r\n\r\npartial"
                        )
                        response = http.client.HTTPResponse(sock)
                        response.begin()
                        opener.return_value.open.return_value = response
                    else:
                        opener.return_value.open.side_effect = (
                            http.client.IncompleteRead(b"private diagnostic")
                            if fault == "short response" else TimeoutError("private diagnostic")
                        )
                runtime.refresh_store_authorization = Mock()
                runtime.play = Mock()
                sign = Mock(return_value={})

                class ProviderWithSigning:
                    def prepare_action(self, action, snapshot):
                        if action["kind"] != "android-distribution":
                            runtime.prepare_action(action, snapshot)

                    def execute(self, action, state, snapshot, save_upload_intent=None):
                        if action["kind"] == "android-distribution":
                            return sign(action["build"]["number"])
                        return runtime.execute(action, state, snapshot, save_upload_intent)

                state = {}
                plan = {"actions": [retry, direct]}
                if fault == "temporary directory":
                    with patch.object(tempfile, "TemporaryDirectory", side_effect=OSError("private diagnostic")):
                        execute_plan(plan, state, {}, Store(), ProviderWithSigning())
                else:
                    execute_plan(plan, state, {}, Store(), ProviderWithSigning())
                sign.assert_called_once_with(11)
                if fault in transfer_faults or fault == "metadata timeout":
                    opener.return_value.open.assert_called_once()
                self.assertEqual(runtime.ledger.read_json.call_count, reads)
                self.assertNotIn(runner.operation_key(retry), state["operations"])
                self.assertFalse(state.get("holds"))
                if fault.endswith("read"):
                    self.assertIn("Cannot read retained Android artifact", plan["errors"][0])
                else:
                    self.assertIn("Google Play was not contacted", plan["errors"][0])
                self.assertNotIn("private diagnostic", str(plan))
                runtime.refresh_store_authorization.assert_not_called()
                runtime.play.upload.assert_not_called()

    def test_store_failure_still_holds_after_notes_are_prepared(self):
        from unittest.mock import patch

        from release_train.runner import Runtime, operation_key
        from release_train_fakes import MemoryLedgerStore, release_notes_bundle

        runtime = Runtime.__new__(Runtime)
        runtime.env = {}
        runtime.ledger = MemoryLedgerStore()
        state = {}
        store = Store()
        action = {'kind': 'public-beta', 'platform': 'ios',
                  'build': {'id': '10', 'number': 10, 'sha': 'a' * 40}}
        key = operation_key(action)

        class Apple:
            def submit_beta(self, build, notes):
                self_status = store.saves[-1]['operations'][key]
                if self_status['status'] != 'started' or notes != release_notes_bundle()['testflight']:
                    raise AssertionError('Store mutation must have durable intent and prepared notes')
                raise ProviderError('Store response unavailable')

        runtime.apple = Apple()

        def generate(*args, **kwargs):
            self.assertFalse(state.get('operations'))
            return release_notes_bundle()

        with patch('release_train.release_notes.ensure_bundle', side_effect=generate):
            execute_plan({'actions': [action]}, state, {}, store, runtime)
        self.assertEqual(state['operations'][key]['status'], 'ambiguous')
        self.assertEqual(state['holds'], {'ios': key})
        self.assertEqual(state['operations'][key]['action']['build']['sha'], 'a' * 40)


class BeforeStoreMutationFailureTest(unittest.TestCase):
    def test_oauth_transport_failure_reverts_intent_without_hold_or_budget(self):
        import hashlib
        from unittest.mock import patch

        from release_train.providers import Play, play_token
        from release_train.runner import Runtime, operation_key
        from release_train_fakes import MemoryLedgerStore, release_notes_bundle

        aab_bytes = release_train_fakes.android_bundle_bytes()

        for kind in ['play-production', 'retry-android-upload']:
            for prior_status in [None, 'deferred']:
                with self.subTest(kind=kind, prior_status=prior_status):
                    bundle = release_notes_bundle('android')
                    record = {'number': 10, 'version': '1.0.31', 'sha': 'a' * 40,
                              'digest': hashlib.sha256(aab_bytes).hexdigest(),
                              'build_id': '123', 'artifact_name': 'app.aab', 'release_notes': bundle}
                    action = {'kind': kind, 'platform': 'android', 'release_notes': bundle}
                    action.update(record if kind == 'retry-android-upload' else {'build': record})
                    key = operation_key(action)
                    previous = {'status': prior_status, 'action': copy.deepcopy(action), 'started_at': 1}
                    state = {'last_play_promotion': 222, 'app_store_submissions': [111]}
                    if prior_status:
                        state['operations'] = {key: copy.deepcopy(previous)}
                    store = Store()
                    runtime = Runtime.__new__(Runtime)
                    runtime.env = {'GOOGLE_PLAY_SERVICE_ACCOUNT_JSON': json.dumps({
                        'private_key': 'unused-in-test', 'client_email': 'test@example.invalid'})}
                    runtime.ledger = MemoryLedgerStore({'artifacts/android/10.json': record})
                    store_calls = []
                    runtime.play = Play('snapshot-token', request=lambda *args, store_calls=store_calls: store_calls.append(args))
                    runtime.cm = lambda *args: {'data': {'commit': {'hash': 'a' * 40}, 'artifacts': [{'name': 'app.aab', 'url': 'private'}]}}
                    runtime.download = lambda url, path: path.write_bytes(aab_bytes)
                    oauth_calls = []

                    def oauth_request(method, url, headers=None, body=None, *, oauth_calls=oauth_calls):
                        oauth_calls.append((method, url))
                        raise ProviderError('OAuth transport unavailable')

                    def refresh(credentials):
                        return play_token(credentials, request=oauth_request)

                    plan = {'actions': [action]}
                    with patch('release_train.providers.signed_jwt', return_value='test-assertion'), patch('release_train.runner.play_token', side_effect=refresh):
                        execute_plan(plan, state, {'now': 3600}, store, runtime)
                    self.assertEqual(oauth_calls, [('POST', 'https://oauth2.googleapis.com/token')])
                    self.assertEqual(store_calls, [])
                    self.assertFalse(state.get('holds'))
                    self.assertFalse(state.get('attempts'))
                    if prior_status:
                        self.assertEqual(state['operations'][key], previous)
                    else:
                        self.assertFalse(state.get('operations'))
                    self.assertEqual(state['last_play_promotion'], 222)
                    self.assertEqual(state['app_store_submissions'], [111])
                    self.assertIn('authorization', plan['errors'][0].lower())
                    self.assertEqual(store.saves[-1], state)

    def test_store_request_failure_after_authorization_still_holds(self):
        from unittest.mock import patch

        from release_train.providers import Play
        from release_train.runner import Runtime, operation_key
        from release_train_fakes import release_notes_bundle

        action = {'kind': 'play-production', 'platform': 'android',
                  'build': {'id': '10', 'number': 10, 'sha': 'a' * 40},
                  'release_notes': release_notes_bundle('android')}
        runtime = Runtime.__new__(Runtime)
        runtime.ledger = release_train_fakes.MemoryLedgerStore()
        runtime.env = {'GOOGLE_PLAY_SERVICE_ACCOUNT_JSON': 'test-credentials'}
        store_calls = []

        def store_http(method, url, headers=None, body=None):
            store_calls.append((method, url))
            raise ProviderError('Provider request failed (HTTP 401)')

        runtime.play = Play('snapshot-token', request=store_http)
        state = {}
        with patch('release_train.runner.play_token', return_value='fresh-token'):
            execute_plan({'actions': [action]}, state, {'now': 3600}, Store(), runtime)
        key = operation_key(action)
        self.assertEqual(len(store_calls), 1)
        self.assertEqual(state['operations'][key]['status'], 'ambiguous')
        self.assertEqual(state['holds'], {'android': key})

class AppleLocalePreflightJournalTest(unittest.TestCase):
    def test_new_live_locale_does_not_create_a_hold_without_store_writes(self):
        from release_train.providers import Apple
        from release_train.runner import Runtime

        for kind in ('app-store', 'public-beta'):
            with self.subTest(kind=kind):
                calls = []
                def http(method, url, headers=None, body=None, *, calls=calls):
                    calls.append((method, url))
                    return {'data': [{'id': 'french', 'attributes': {'locale': 'fr-FR'}}]}
                runtime = Runtime.__new__(Runtime)
                runtime.apple = Apple('token', 'group', request=http)
                runtime.release_bundle = lambda *args: release_train_fakes.release_notes_bundle('ios')
                runtime.refresh_store_authorization = lambda platform: None
                action = {'kind': kind, 'platform': 'ios', 'build': {
                    'id': 'build', 'number': 917, 'version': '1.0.31', 'sha': 'a' * 40}}
                snapshot = {'now': 100, 'ios': {'versions': [{
                    'id': 'version', 'version': '1.0.31', 'state': 'PREPARE_FOR_SUBMISSION'}]}}
                state = {}
                plan = {'actions': [action], 'errors': []}
                execute_plan(plan, state, snapshot, Store(), runtime)
                self.assertTrue(calls)
                self.assertTrue(all(method == 'GET' for method, _ in calls))
                self.assertFalse(state.get('holds'))
                self.assertFalse(state.get('operations'))
                self.assertEqual(plan['actions'], [])
                self.assertIn('fr-FR', plan['errors'][0])

    def test_failure_after_an_apple_write_still_holds_for_reconciliation(self):
        from release_train.providers import Apple
        from release_train.runner import Runtime

        for kind in ('app-store', 'public-beta'):
            with self.subTest(kind=kind):
                calls = []
                def http(method, url, headers=None, body=None, *, calls=calls):
                    calls.append((method, url))
                    if method != 'GET':
                        raise ProviderError('Store write response unavailable')
                    return {'data': [{'id': 'english', 'attributes': {'locale': 'en-US'}}]}
                runtime = Runtime.__new__(Runtime)
                runtime.apple = Apple('token', 'group', request=http)
                runtime.release_bundle = lambda *args: release_train_fakes.release_notes_bundle('ios')
                runtime.refresh_store_authorization = lambda platform: None
                action = {'kind': kind, 'platform': 'ios', 'build': {
                    'id': 'build', 'number': 917, 'version': '1.0.31', 'sha': 'a' * 40}}
                snapshot = {'now': 100, 'ios': {'versions': [{
                    'id': 'version', 'version': '1.0.31', 'state': 'PREPARE_FOR_SUBMISSION'}]}}
                state = {}
                execute_plan({'actions': [action], 'errors': []}, state, snapshot, Store(), runtime)
                self.assertTrue(any(method == 'PATCH' for method, _ in calls))
                key = kind + ':ios:917'
                self.assertEqual(state['holds'], {'ios': key})
                self.assertEqual(state['operations'][key]['status'], 'ambiguous')

    def test_apple_snapshot_filters_builds_to_ios_platform(self):
        from urllib.parse import parse_qs, urlparse

        from release_train.providers import Apple
        from release_train.runner import Runtime

        calls = []

        def http(method, url, headers=None, body=None):
            calls.append((method, url))
            if '/betaGroups/public-group/builds' in url:
                return {'data': []}
            if '/betaGroups/public-group' in url:
                return {
                    'data': {
                        'attributes': {
                            'isInternalGroup': False,
                            'publicLinkEnabled': True,
                            'publicLink': 'https://testflight.apple.com/join/example',
                        }
                    }
                }
            if '/builds?' in url:
                return {'data': [], 'included': []}
            if '/reviewSubmissions' in url:
                return {'data': []}
            if '/appStoreVersions?' in url:
                return {'data': [
                    {'id': i, 'attributes': {'versionString': '1.0.39', 'appVersionState': 'READY_FOR_REVIEW'}}
                    for i in ('attached', 'empty')
                ]}
            if url.endswith('/appStoreVersions/attached/build'):
                return {'data': {'id': 'b974', 'attributes': {'version': '974'}}}
            if url.endswith('/appStoreVersions/empty/build'):
                return {'data': None}
            if url.endswith('/betaAppReviewDetail'):
                return {'data': {'attributes': {'demoAccountRequired': False, 'notes': None}}}
            raise AssertionError(f'unexpected Apple API call: {method} {url}')

        runtime = Runtime.__new__(Runtime)
        runtime.apple = Apple('token', 'public-group', request=http)
        runtime.ledger = release_train_fakes.MemoryLedgerStore()

        snap = runtime.apple_snapshot()
        self.assertIs(snap['beta_review_info'], False)
        # Without the attached number, the train can never take over a listing.
        self.assertEqual(
            [(v['build_id'], v['build_number']) for v in snap['versions']],
            [('b974', 974), (None, None)],
        )

        builds_urls = [url for _, url in calls if '/builds?' in url]
        self.assertEqual(len(builds_urls), 1)
        params = parse_qs(urlparse(builds_urls[0]).query)
        self.assertEqual(params.get('filter[preReleaseVersion.platform]'), ['IOS'])

        review_urls = [url for _, url in calls if '/reviewSubmissions' in url]
        self.assertEqual(len(review_urls), 1)
        review_params = parse_qs(urlparse(review_urls[0]).query)
        self.assertEqual(review_params.get('filter[platform]'), ['IOS'])


class _IssueGitHub:
    """Lists issues the way GitHub filters them, and can drop labels on create."""

    def __init__(self, issues=(), fail=False, fail_create=False, drop_labels=False):
        self.issues = list(issues)
        self.fail = fail
        self.fail_create = fail_create
        self.drop_labels = drop_labels
        self.created = []
        self.listings = []

    def pages(self, path, field=None):
        if self.fail:
            raise self.fail
        if not path.startswith("/issues?"):
            raise AssertionError(path)
        self.listings.append(path)
        query = parse_qs(urlparse(path).query)
        state = query.get("state", ["open"])[0]
        labels = set(query["labels"][0].split(",")) if "labels" in query else set()
        return [
            issue for issue in self.issues
            if labels <= set(issue.get("labels", []))
            and state in ("all", issue.get("state", "open"))
        ]

    def call(self, method, path, body=None):
        if (method, path) != ("POST", "/issues"):
            raise AssertionError((method, path))
        if self.fail_create:
            raise self.fail_create
        number = 100 + len(self.created)
        self.created.append(body)
        self.issues.append(_train_issue(
            number, body["body"], labels=[] if self.drop_labels else body["labels"]))
        return {"number": number}


def _train_issue(number, body, **fields):
    return {"number": number, "body": body, "state": "open",
            "labels": [runner.REJECTION_ISSUE_LABEL],
            "user": {"login": runner.REJECTION_ISSUE_AUTHOR}} | fields


def _rejection_snapshot(*builds):
    return {"macos": {"builds": list(builds), "versions": []}, "ios": {}}


def _mac_build(number, external, sha="a" * 40):
    return {"id": f"mb{number}", "number": number, "version": "1.0.37",
            "sha": sha, "external": external, "valid": True}


class RejectionIssueTest(unittest.TestCase):
    def runtime(self, gh):
        runtime = runner.Runtime.__new__(runner.Runtime)
        runtime.gh = gh
        runtime.deployed = []
        runtime.deploy = lambda env, build, status, state, stage=None: (
            runtime.deployed.append((env, build["number"], status, stage)))
        return runtime

    def test_open_rejection_files_one_issue_across_ticks(self):
        gh = _IssueGitHub()
        runtime = self.runtime(gh)
        state = {}
        snap = _rejection_snapshot(_mac_build(911, "BETA_REJECTED"))
        notes = [runtime.audit_observations(snap, state) for _ in range(2)]
        self.assertEqual(len(gh.created), 1)
        self.assertEqual(
            notes, [["macos: macos-build:mb911 is tracked in issue #100"]] * 2)
        issue = gh.created[0]
        self.assertEqual(issue["title"], "fix(macos): Apple rejected macOS TestFlight build 1.0.37 (911)")
        self.assertIn("<!-- release-train:macos-build:mb911 -->", issue["body"])
        self.assertIn("rejected Divine 1.0.37 (911) for macOS from `" + "a" * 40 + "`.",
                      issue["body"])
        self.assertIn("While `RELEASE_TRAIN_MACOS` is `testflight` or `app-store`", issue["body"])
        self.assertIn("Once Apple passes any macOS build newer than 911,", issue["body"])
        self.assertIn("Rebuilds of `" + "a" * 40 + "` stay out of beta and App Store review "
                      "until someone acknowledges `macos-build:mb911` and any other beta "
                      "rejection of that commit. When the train sees a rebuild, the run summary "
                      "lists the outstanding acknowledgements.",
                      issue["body"])
        self.assertIn(
            "`acknowledge` set to `macos-build:mb911` and `dry_run` off", issue["body"]
        )
        self.assertEqual(issue["labels"], [runner.REJECTION_ISSUE_LABEL])
        self.assertEqual(state["rejection_issues"], {"macos-build:mb911": 100})
        self.assertIn(("macos-testflight-public", 911, "failure", "rejected"), runtime.deployed)

    def test_ios_issue_names_the_platform_in_its_hold_sentence(self):
        title, body = runner.rejection_issue(
            "ios",
            {"id": "ib965", "number": 965, "version": "1.0.39", "sha": "a" * 40},
            "<!-- release-train:ios-build:ib965 -->",
        )
        self.assertEqual(title, "fix(ios): Apple rejected iOS TestFlight build 1.0.39 (965)")
        self.assertIn("While `RELEASE_TRAIN_IOS` is `testflight` or `app-store`", body)
        self.assertIn("Once Apple passes any iOS build newer than 965,", body)

    def test_rejection_with_no_known_source_still_files_an_issue(self):
        gh = _IssueGitHub()
        state = {}
        self.runtime(gh).audit_observations(
            _rejection_snapshot(_mac_build(911, "BETA_REJECTED", sha=None)), state)
        self.assertEqual(len(gh.created), 1)
        self.assertIn("rejected Divine 1.0.37 (911) for macOS.", gh.created[0]["body"])
        self.assertNotIn("Rebuilds of", gh.created[0]["body"])

    def test_issue_survives_lost_state_without_a_duplicate(self):
        marker = "<!-- release-train:macos-build:mb911 -->"
        gh = _IssueGitHub(issues=[_train_issue(7, marker + "\nbody")])
        state = {}
        self.runtime(gh).audit_observations(
            _rejection_snapshot(_mac_build(911, "BETA_REJECTED")), state)
        self.assertEqual(gh.created, [])
        self.assertEqual(state["rejection_issues"], {"macos-build:mb911": 7})

    def test_closed_issue_is_found_after_lost_state(self):
        marker = "<!-- release-train:macos-build:mb911 -->"
        gh = _IssueGitHub(issues=[_train_issue(7, marker, state="closed")])
        state = {}
        self.runtime(gh).audit_observations(
            _rejection_snapshot(_mac_build(911, "BETA_REJECTED")), state)
        self.assertEqual(gh.created, [])
        self.assertEqual(state["rejection_issues"], {"macos-build:mb911": 7})

    def test_issue_someone_else_wrote_is_not_taken_as_the_train_issue(self):
        marker = "<!-- release-train:macos-build:mb911 -->"
        for item in [
            _train_issue(7, marker, user={"login": "someone-else"}),
            _train_issue(8, marker, pull_request={"url": "pr"}),
        ]:
            with self.subTest(number=item["number"]):
                gh = _IssueGitHub(issues=[item])
                state = {}
                self.runtime(gh).audit_observations(
                    _rejection_snapshot(_mac_build(911, "BETA_REJECTED")), state)
                self.assertEqual(len(gh.created), 1)
                self.assertEqual(state["rejection_issues"], {"macos-build:mb911": 100})

    def test_state_alone_prevents_a_duplicate_when_the_label_is_dropped(self):
        gh = _IssueGitHub(drop_labels=True)
        runtime = self.runtime(gh)
        state = {}
        snap = _rejection_snapshot(_mac_build(911, "BETA_REJECTED"))
        runtime.audit_observations(snap, state)
        runtime.audit_observations(snap, state)
        self.assertEqual(len(gh.created), 1)
        self.assertEqual(len(gh.listings), 1)

    def test_listing_asks_only_for_labelled_issues_in_any_state(self):
        gh = _IssueGitHub()
        self.runtime(gh).audit_observations(
            _rejection_snapshot(_mac_build(911, "BETA_REJECTED")), {})
        query = parse_qs(urlparse(gh.listings[0]).query)
        self.assertEqual(query.get("labels"), [runner.REJECTION_ISSUE_LABEL])
        self.assertEqual(query.get("state"), ["all"])

    def test_labelled_issue_with_no_body_does_not_block_filing(self):
        gh = _IssueGitHub(issues=[_train_issue(3, None)])
        state = {}
        self.runtime(gh).audit_observations(
            _rejection_snapshot(_mac_build(911, "BETA_REJECTED")), state)
        self.assertEqual(len(gh.created), 1)

    def test_superseded_rejection_is_inactive_and_files_nothing(self):
        gh = _IssueGitHub()
        runtime = self.runtime(gh)
        runtime.audit_observations(_rejection_snapshot(
            _mac_build(911, "BETA_REJECTED"),
            _mac_build(954, "READY_FOR_BETA_TESTING", sha="b" * 40),
        ), {})
        self.assertEqual(gh.created, [])
        self.assertIn(("macos-testflight-public", 911, "inactive", "superseded"), runtime.deployed)

    def test_issue_create_failure_does_not_stop_the_tick(self):
        runtime = self.runtime(
            _IssueGitHub(fail_create=http.client.IncompleteRead(b"{", 10)))
        state = {}
        with redirect_stdout(io.StringIO()) as output, redirect_stderr(io.StringIO()):
            notes = runtime.audit_observations(
                _rejection_snapshot(_mac_build(911, "BETA_REJECTED")), state)
        self.assertEqual(len(notes), 1)
        self.assertIn("could not file the GitHub issue for macos-build:mb911", notes[0])
        self.assertIn("::warning::" + notes[0], output.getvalue())
        self.assertEqual(state.get("rejection_issues"), {})
        self.assertIn(("macos-testflight-public", 911, "failure", "rejected"),
                      runtime.deployed)

    def test_github_failure_does_not_stop_the_tick(self):
        runtime = self.runtime(_IssueGitHub(fail=runner.ProviderError("GitHub unavailable")))
        state = {}
        with redirect_stdout(io.StringIO()), redirect_stderr(io.StringIO()) as errors:
            notes = runtime.audit_observations(
                _rejection_snapshot(_mac_build(911, "BETA_REJECTED")), state)
        self.assertEqual(notes, [
            "macos: could not file the GitHub issue for macos-build:mb911 "
            "(GitHub unavailable); the next tick tries again"])
        self.assertEqual(errors.getvalue(), "")
        self.assertEqual(state.get("rejection_issues"), {})
        self.assertIn(("macos-testflight-public", 911, "failure", "rejected"),
                      runtime.deployed)

    def test_unexpected_error_is_reported_with_its_type_and_does_not_stop_the_tick(self):
        class _OddListing(_IssueGitHub):
            def pages(self, path, field=None):
                return ["not an issue"]

        for name, gh in [
            ("KeyError", _IssueGitHub(fail=KeyError("number"))),
            ("IncompleteRead", _IssueGitHub(fail=http.client.IncompleteRead(b"{", 10))),
            ("AttributeError", _OddListing()),
        ]:
            with self.subTest(error=name):
                runtime = self.runtime(gh)
                state = {}
                with redirect_stdout(io.StringIO()), redirect_stderr(io.StringIO()) as errors:
                    notes = runtime.audit_observations(
                        _rejection_snapshot(_mac_build(911, "BETA_REJECTED")), state)
                self.assertEqual(len(notes), 1)
                self.assertIn(f"(unexpected {name}: ", notes[0])
                self.assertIn("Traceback", errors.getvalue())
                self.assertEqual(state.get("rejection_issues"), {})
                self.assertIn(("macos-testflight-public", 911, "failure", "rejected"),
                              runtime.deployed)


class RejectionSummaryTest(unittest.TestCase):
    def test_tick_summary_reports_the_rejection_issue_outcome(self):
        note = "macos: could not file the GitHub issue for macos-build:mb911 (x)"
        source = {
            "now": 100, "candidate": None, "ci_passed": False, "changes": {},
            "cm": [], "ios": {}, "android": {},
            "macos": {"builds": [], "versions": [], "submissions": [],
                      "group_valid": True, "review_submissions": []},
        }
        runtime = Mock()
        runtime.snapshot.return_value = source
        runtime.store.load.return_value = {}
        runtime.ledger.paths.return_value = []
        runtime.audit_observations.return_value = [note]
        with tempfile.TemporaryDirectory() as directory:
            summary = Path(directory) / "summary"
            env = {
                "GITHUB_REF": "refs/heads/main",
                "GITHUB_EVENT_NAME": "schedule",
                "GITHUB_REPOSITORY": "synthetic/repository",
                "GITHUB_WORKFLOW_REF": "synthetic/repository/.github/workflows/release_train.yml@refs/heads/main",
                "GITHUB_SHA": "a" * 40,
                "GITHUB_WORKFLOW_SHA": "a" * 40,
                "GITHUB_STEP_SUMMARY": str(summary),
                "RELEASE_TRAIN_MACOS": "testflight",
            }
            with (
                patch.object(runner, "Runtime", return_value=runtime),
                patch.object(runner.subprocess, "check_output", return_value="a" * 40),
                patch.object(runner, "reconcile"),
                patch.object(runner, "publish_release_drafts", return_value=[]),
                redirect_stdout(io.StringIO()),
            ):
                runner.main(env)
            self.assertIn(note, summary.read_text().split("\n\n"))


class ReleaseTrainResilienceRunnerTest(unittest.TestCase):
    def test_retry_android_upload_supports_codemagic_v3_short_lived_download_url(self):
        import hashlib
        from unittest.mock import patch

        from release_train.runner import Runtime
        from release_train_fakes import MemoryLedgerStore, release_notes_bundle

        aab_bytes = release_train_fakes.android_bundle_bytes()
        digest = hashlib.sha256(aab_bytes).hexdigest()
        bundle = release_notes_bundle("android")
        record = {
            "number": 941,
            "version": "1.0.38",
            "sha": "a" * 40,
            "digest": digest,
            "build_id": "cm-941",
            "artifact_name": "app-release.aab",
            "release_notes": bundle,
        }
        runtime = Runtime.__new__(Runtime)
        runtime.env = {"CODEMAGIC_API_TOKEN": "secret-cm-token"}
        runtime.ledger = MemoryLedgerStore({"artifacts/android/941.json": record})
        runtime.refresh_store_authorization = lambda platform: None
        runtime.cm = lambda method, path: {
            "data": {
                "commit": {"hash": "a" * 40},
                "artifacts": [{
                    "name": "app-release.aab",
                    "short_lived_download_url": "https://storage.googleapis.com/cm-signed/app-release.aab?Sig=1",
                }],
            }
        }
        uploaded = []

        class FakePlay:
            def upload(self, payload, number, file_digest, *, notes):
                uploaded.append((payload, number, file_digest, notes))

        runtime.play = FakePlay()
        fetched_requests = []

        class Transport:
            def open(self, request, timeout):
                fetched_requests.append((request.full_url, dict(request.header_items())))
                response = io.BytesIO(aab_bytes)
                response.headers = {"Content-Length": str(len(aab_bytes))}
                return response

        action = record | {"kind": "retry-android-upload", "platform": "android"}
        with patch("release_train.runner.urllib.request.build_opener", return_value=Transport()):
            runtime.execute(action, {}, {"now": 100})
        self.assertEqual(len(fetched_requests), 1)
        self.assertEqual(fetched_requests[0][0], "https://storage.googleapis.com/cm-signed/app-release.aab?Sig=1")
        # Must NOT send Codemagic x-auth-token to GCS signed download URL.
        self.assertFalse(any(k.lower() == "x-auth-token" for k in fetched_requests[0][1]))
        self.assertEqual(len(uploaded), 1)
        self.assertEqual(uploaded[0][1], 941)

        # Untrusted host in short_lived_download_url fails closed before download.
        runtime.cm = lambda method, path: {
            "data": {
                "commit": {"hash": "a" * 40},
                "artifacts": [{
                    "name": "app-release.aab",
                    "short_lived_download_url": "https://evil.example/app-release.aab",
                }],
            }
        }
        with self.assertRaisesRegex(ProviderError, "Unexpected signed artifact origin"):
            runtime.execute(action, {}, {"now": 100})

    def test_direct_android_build_requires_skip_support_in_tagged_source(self):
        runtime = runner.Runtime.__new__(runner.Runtime)
        runtime.release_bundle = Mock()
        action = {"kind": "build", "platform": "android", "sha": "a" * 40,
                  "skip_play_upload": True}

        with (
            patch.object(runner.subprocess, "run", return_value=Mock(returncode=1)) as git,
            self.assertRaisesRegex(ProviderError, "candidate supports skipping Play uploads"),
        ):
            runtime.prepare_build(action, {})

        self.assertIn(action["sha"], git.call_args.args[0])
        runtime.release_bundle.assert_not_called()

    def test_missing_direct_build_aab_leaves_android_queue_open(self):
        from release_train.release_notes import bundle_for_native
        from release_train_fakes import release_notes_bundle

        runtime = runner.Runtime.__new__(runner.Runtime)
        record = {"sha": "a" * 40, "number": 950, "play_upload_skipped": True}
        runtime.retry_artifact_record = Mock(return_value=record)
        runtime.prepare_action = Mock()
        runtime.download_retry_bundle = Mock(side_effect=ProviderError("artifact expired"))
        runtime.play = Mock()
        action = {
            "kind": "retry-android-upload", "platform": "android", "number": 950,
            "sha": record["sha"],
            "release_notes": bundle_for_native(release_notes_bundle("android")),
        }
        state = {}
        plan = {"actions": [action], "errors": []}
        execute_plan(plan, state, {"now": 123}, Store(), runtime)
        runtime.play.upload.assert_not_called()
        self.assertEqual(state.get("holds", {}), {})
        self.assertEqual(state["operations"], {})
        self.assertIn("Google Play was not contacted", plan["errors"][0])

    def test_execute_forwards_skip_play_upload_variable_to_codemagic(self):
        from release_train.runner import Runtime
        from release_train_fakes import release_notes_bundle

        runtime = Runtime.__new__(Runtime)
        runtime.env = {"GITHUB_REPOSITORY": "owner/repo"}
        runtime.tags = Mock()
        runtime.tags.call.return_value = {"object": {"type": "commit", "sha": "a" * 40}}
        cm_calls = []

        def fake_cm(method, path, body=None):
            cm_calls.append((method, path, body))
            return {"data": {"id": "cm-direct-1"}}

        runtime.cm = fake_cm
        action = {
            "kind": "build",
            "platform": "android",
            "sha": "a" * 40,
            "attempt": 1,
            "skip_play_upload": True,
            "release_notes": release_notes_bundle("android", "a" * 40),
        }
        result = runtime.execute(action, {}, {"now": 100})
        self.assertEqual(result, {"build_id": "cm-direct-1"})
        variables = cm_calls[0][2]["environment"]["variables"]
        self.assertEqual(variables.get("SKIP_PLAY_UPLOAD"), "true")
        self.assertEqual(variables.get("RELEASE_TRAIN_SCHEDULED"), "true")

    def test_audit_observations_files_deduplicated_issues_for_store_rejections_holds_and_streaks(self):
        gh = _IssueGitHub()
        runtime = runner.Runtime.__new__(runner.Runtime)
        runtime.gh = gh
        runtime.deployed = []
        runtime.deploy = lambda env, build, status, state, stage=None: None

        snap = {
            "ios": {
                "builds": [],
                "versions": [{
                    "id": "v-rej-1",
                    "version": "1.0.38",
                    "state": "REJECTED",
                    "build_id": "b-964",
                }],
            },
            "macos": {"builds": [], "versions": []},
            "android": {
                "production": [{"number": 855, "version": "1.0.29", "sha": "a" * 40}],
                "internal": [],
                "play_rejected": [
                    {"track": "production", "builds": [{"number": 876, "version": "1.0.30", "sha": "b" * 40}]}
                ],
                "error": "Google Play rejected production release(s) 876",
            },
        }
        state = {
            "holds": {"android": "android-upload:950"},
            "attempts": {
                "ios": {
                    "b" * 40: {"count": 1, "status": "failed", "build_id": "cm-1"},
                    "c" * 40: {"count": 1, "status": "failed", "build_id": "cm-2"},
                }
            },
            "operations": {
                "build:ios:" + "b" * 40 + ":1": {
                    "action": {"kind": "build", "platform": "ios", "sha": "b" * 40},
                    "started_at": 100,
                    "build_id": "cm-1",
                },
                "build:ios:" + "c" * 40 + ":1": {
                    "action": {"kind": "build", "platform": "ios", "sha": "c" * 40},
                    "started_at": 200,
                    "build_id": "cm-2",
                },
            },
        }
        notes_first = runtime.audit_observations(snap, state)
        notes_second = runtime.audit_observations(snap, state)
        self.assertEqual(len(gh.created), 4)
        self.assertEqual(notes_first, notes_second)
        titles = [item["title"] for item in gh.created]
        self.assertTrue(any("1.0.38" in t and "App Store" in t for t in titles), titles)
        self.assertTrue(any("Google Play" in t and "876" in t for t in titles), titles)
        self.assertTrue(any("2 consecutive" in t and "iOS" in t for t in titles), titles)
        self.assertTrue(any("android-upload:950" in t for t in titles), titles)
        self.assertEqual(
            set(state["rejection_issues"].keys()),
            {
                "ios-version:v-rej-1:1.0.38",
                "android-play-rejection:production:876",
                "build-streak:build:ios:" + "b" * 40 + ":1",
                "hold:android-upload:950",
            },
        )

    def test_execute_plan_runs_skip_play_upload_build_under_upload_hold(self):
        snap = {
            "now": 1_800_000_000,
            "candidate": "a" * 40,
            "ci_passed": True,
            "changes": {"ios": False, "macos": False, "android": True},
            "cm": [],
            "ios": {"builds": [], "versions": []},
            "macos": {"builds": [], "versions": []},
            "android": {"lifecycle_complete": True, "play_rejected": [], "tracks": {}},
            "distribution": {"downloads": []},
        }
        state = {"holds": {"android": "android-upload:950"}}
        plan = runner.plan_tick(snap, state, {"ios": "off", "macos": "off", "android": "production"})
        self.assertEqual(len(plan["actions"]), 1)
        self.assertTrue(plan["actions"][0]["skip_play_upload"])

        executed = []

        class FakeStore:
            def save(self, _state):
                pass

        class FakeProvider:
            def execute(self, action, _state, _snapshot):
                executed.append(action)
                return {"build_id": "cm-direct-1"}

        runner.execute_plan(plan, state, snap, FakeStore(), FakeProvider())
        self.assertEqual(len(executed), 1)
        self.assertTrue(executed[0]["skip_play_upload"])
        self.assertEqual(state["holds"]["android"], "android-upload:950")

    def test_app_store_issue_only_asks_for_a_reply_to_app_review_rejections(self):
        version = {"id": "v1", "version": "1.0.38", "state": "REJECTED"}
        _, rejection = runner.store_version_rejection_issue("ios", version, "marker")
        _, withdrawal = runner.store_version_rejection_issue(
            "ios", version | {"state": "DEVELOPER_REJECTED"}, "marker"
        )
        self.assertIn("reply using", rejection)
        self.assertIn("`DEVELOPER_REJECTED`", withdrawal)
        self.assertNotIn("reply using", withdrawal)

    def test_reused_editable_app_store_version_id_files_new_issue_for_new_version(self):
        gh = _IssueGitHub()
        runtime = runner.Runtime.__new__(runner.Runtime)
        runtime.gh = gh
        runtime.deploy = lambda env, build, status, state, stage=None: None
        state = {"rejection_issues": {"ios-version:v-rej-1:1.0.37": 42}}
        snap = {
            "ios": {
                "builds": [],
                "versions": [
                    {
                        "id": "v-rej-1",
                        "version": "1.0.38",
                        "state": "REJECTED",
                        "build_id": "b-38",
                    }
                ],
            },
            "macos": {"builds": [], "versions": []},
            "android": {"play_rejected": []},
        }
        runtime.audit_observations(snap, state)
        self.assertEqual(len(gh.created), 1)
        self.assertIn("1.0.38", gh.created[0]["title"])
        self.assertIn("ios-version:v-rej-1:1.0.38", state["rejection_issues"])

    def test_resolve_android_upload_clears_matching_upload_hold(self):
        state = {
            "holds": {"android": "android-upload:950"},
            "deferred_android": {"number": 950},
            "resolved_android_uploads": [],
        }
        runner.resolve_android_upload(state, 950)
        self.assertIn(950, state["resolved_android_uploads"])
        self.assertNotIn("deferred_android", state)
        self.assertNotIn("android", state["holds"])

        other = {"holds": {"android": "play-production:android:993"}}
        runner.resolve_android_upload(other, 950)
        self.assertEqual(other["holds"]["android"], "play-production:android:993")

    def test_superseded_android_upload_hold_clears_when_newer_play_production_publishes(self):
        from release_train_fakes import MemoryLedgerStore

        ledger = MemoryLedgerStore(
            {
                "uploads/android/950.json": {
                    "number": 950,
                    "version": "1.0.38",
                    "sha": "a" * 40,
                    "status": "failed",
                }
            }
        )
        base_snap = {
            "android": {
                "lifecycle_complete": True,
                "play_rejected": [],
                "internal": [],
                "production": [{"number": 993, "version": "1.0.40", "sha": "b" * 40}],
            }
        }
        # While Play still has a rejection, the hold must stay in place.
        rejected_state = {"holds": {"android": "android-upload:950"}}
        rejected_snap = copy.deepcopy(base_snap)
        rejected_snap["android"]["play_rejected"] = [{"track": "production", "number": 941}]
        runner.reconcile_android_uploads(rejected_state, rejected_snap, ledger)
        self.assertEqual(rejected_state["holds"]["android"], "android-upload:950")
        self.assertNotIn(950, rejected_state.get("resolved_android_uploads", []))

        # While lifecycle is incomplete, the hold must stay in place.
        incomplete_state = {"holds": {"android": "android-upload:950"}}
        incomplete_snap = copy.deepcopy(base_snap)
        incomplete_snap["android"]["lifecycle_complete"] = False
        runner.reconcile_android_uploads(incomplete_state, incomplete_snap, ledger)
        self.assertEqual(incomplete_state["holds"]["android"], "android-upload:950")

        # Once Play is healthy and a newer build (993 > 950) is published, 950 auto-resolves.
        healthy_state = {"holds": {"android": "android-upload:950"}}
        runner.reconcile_android_uploads(healthy_state, base_snap, ledger)
        self.assertNotIn("android", healthy_state.get("holds", {}))
        self.assertIn(950, healthy_state.get("resolved_android_uploads", []))

    def test_partial_or_rejected_play_read_cannot_clear_upload_hold_via_internal(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/950.json": {"number": 950, "status": "failed"},
        })
        for problem in ({"lifecycle_complete": False}, {"play_rejected": [{}]}, {"error": "unavailable"}):
            with self.subTest(problem=problem):
                snap = {"android": {
                    "internal": [{"number": 950}], "production": [{"number": 940}],
                    "lifecycle_complete": True, **problem,
                }}
                state = {"holds": {"android": "android-upload:950"}}
                runner.reconcile_android_uploads(state, snap, ledger)
                self.assertEqual(state["holds"].get("android"), "android-upload:950")
                self.assertNotIn(950, state.get("resolved_android_uploads", []))

    def test_resolved_failure_does_not_reappear_after_internal_rolls_forward(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/950.json": {"number": 950, "status": "failed"},
        })
        state = {"holds": {"android": "android-upload:950"}}
        for number in (950, 951):
            snap = {"android": {
                "internal": [{"number": number}], "production": [{"number": 940}],
                "lifecycle_complete": True,
            }}
            runner.reconcile_android_uploads(state, snap, ledger)
            self.assertNotIn("android", state["holds"])
            self.assertEqual(state["resolved_android_uploads"], [950])

    def test_superseded_deferral_is_removed_before_checking_other_deferrals(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            f"uploads/android/{n}.json": {"number": n, "status": "deferred"}
            for n in (950, 1000)
        })
        state = {"deferred_android": {"number": 950}}
        snap = {"android": {"lifecycle_complete": True, "production": [{"number": 993}]}}
        runner.reconcile_android_uploads(state, snap, ledger)
        self.assertEqual(state["deferred_android"]["number"], 1000)
        self.assertEqual(state["resolved_android_uploads"], [950])

        snap["android"]["production"] = [{"number": 940}]
        with self.assertRaisesRegex(ProviderError, "Multiple deferred"):
            runner.reconcile_android_uploads({}, snap, ledger)

    def test_failed_upload_hold_clears_when_play_production_publishes_that_build(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/950.json": {"number": 950, "status": "failed"},
        })
        state = {"holds": {"android": "android-upload:950"}}
        snap = {"android": {"lifecycle_complete": True, "production": [{"number": 950}]}}
        runner.reconcile_android_uploads(state, snap, ledger)
        self.assertNotIn("android", state["holds"])
        self.assertEqual(state["resolved_android_uploads"], [950])

    def test_deferral_already_on_internal_is_not_retried_during_a_play_rejection(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            f"uploads/android/{n}.json": {"number": n, "status": "deferred"}
            for n in (950, 1000)
        })
        snap = {"android": {
            "lifecycle_complete": True, "play_rejected": [{"track": "production", "builds": []}],
            "error": "Google Play release rejected; resolve the provider rejection",
            "internal": [{"number": 950}], "production": [{"number": 940}],
        }}
        for prior in ({}, {"deferred_android": {"number": 950}}):
            with self.subTest(prior=prior):
                state = copy.deepcopy(prior)
                runner.reconcile_android_uploads(state, snap, ledger)
                self.assertEqual(state["deferred_android"]["number"], 1000)
                self.assertNotIn(950, state.get("resolved_android_uploads", []))

    def test_failed_upload_already_on_internal_raises_no_new_hold_during_a_play_rejection(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/950.json": {"number": 950, "status": "failed"},
        })
        snap = {"android": {
            "lifecycle_complete": True, "play_rejected": [{"track": "production", "builds": []}],
            "error": "Google Play release rejected; resolve the provider rejection",
            "internal": [{"number": 950}], "production": [{"number": 940}],
        }}
        state = {}
        runner.reconcile_android_uploads(state, snap, ledger)
        self.assertNotIn("android", state.get("holds", {}))
        self.assertNotIn(950, state.get("resolved_android_uploads", []))

    def test_acknowledged_failed_upload_is_not_held_again(self):
        ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/950.json": {"number": 950, "status": "failed"},
        })
        snap = {"android": {"lifecycle_complete": True, "production": [{"number": 940}]}}
        state = {"acknowledged": ["android-upload:950"]}
        runner.reconcile_android_uploads(state, snap, ledger)
        self.assertNotIn("android", state.get("holds", {}))
        unacknowledged = {}
        runner.reconcile_android_uploads(unacknowledged, snap, ledger)
        self.assertEqual(unacknowledged["holds"]["android"], "android-upload:950")

    def test_scheduled_tick_retires_a_superseded_upload_hold(self):
        source = {
            "now": 100, "candidate": None, "ci_passed": False, "changes": {},
            "cm": [], "ios": {}, "macos": {},
            "android": {"lifecycle_complete": True, "production": [{"number": 993}]},
        }
        state = {"holds": {"android": "android-upload:950"}}
        runtime = Mock()
        runtime.snapshot.return_value = source
        runtime.store.load.return_value = state
        runtime.ledger = release_train_fakes.MemoryLedgerStore({
            "uploads/android/950.json": {"number": 950, "status": "failed"},
        })
        runtime.audit_observations.return_value = []
        env = {
            "GITHUB_REF": "refs/heads/main",
            "GITHUB_EVENT_NAME": "schedule",
            "GITHUB_REPOSITORY": "synthetic/repository",
            "GITHUB_WORKFLOW_REF": "synthetic/repository/.github/workflows/release_train.yml@refs/heads/main",
            "GITHUB_SHA": "a" * 40,
            "GITHUB_WORKFLOW_SHA": "a" * 40,
            "RELEASE_TRAIN_ANDROID": "production",
        }
        output = io.StringIO()
        with (
            patch.object(runner, "Runtime", return_value=runtime),
            patch.object(runner.subprocess, "check_output", return_value="a" * 40),
            patch.object(runner, "reconcile"),
            patch.object(runner, "publish_release_drafts", return_value=[]),
            redirect_stdout(output),
        ):
            runner.main(env)
        saved = runtime.store.save.call_args_list[-1].args[0]
        self.assertNotIn("android", saved.get("holds", {}))
        self.assertEqual(saved["resolved_android_uploads"], [950])
        # The hold clears before planning, so this tick does not ask for it.
        self.assertNotIn("acknowledge android-upload:950", output.getvalue())

    def test_retry_observation_cannot_clear_a_hold_on_incomplete_play_read(self):
        action = {"kind": "retry-android-upload", "platform": "android", "number": 950}
        state = {
            "holds": {"android": "android-upload:950"},
            "operations": {runner.operation_key(action): {"status": "started", "action": action}},
        }
        snap = {"android": {"internal": [{"number": 950}], "lifecycle_complete": False}}
        runner.reconcile_operations(state, snap)
        self.assertEqual(state["holds"].get("android"), "android-upload:950")
        self.assertNotIn(950, state.get("resolved_android_uploads", []))
