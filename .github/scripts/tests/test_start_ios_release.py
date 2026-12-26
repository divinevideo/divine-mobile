"""Release driver boundary tests; network calls are the only fake dependency."""
import base64
import contextlib
import importlib.util
import io
import json
import subprocess
import tempfile
import unittest
from datetime import datetime, timezone
from pathlib import Path
from unittest.mock import patch
from urllib.error import HTTPError, URLError

import release_train_fakes
from release_train.allocator import reserve_build_number
from release_train.ledger import key_path, provenance_path, reservation_path

ROOT = Path(__file__).resolve().parents[3]
SCRIPT = ROOT / 'mobile/scripts/start_ios_release.py'
SHA = 'a' * 40
OTHER = 'b' * 40
BUNDLE = release_train_fakes.release_notes_bundle('ios', SHA)
BUILD_ID = '0123456789abcdef01234567'
APP_ID = '69370e59eac15e6c367b661b'
LABEL = 'github:example/repo:123:ios-testflight:' + SHA


def load_driver():
    spec = importlib.util.spec_from_file_location('start_ios_release', SCRIPT)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def environment():
    return {'CODEMAGIC_API_TOKEN': 'private-codemagic-token', 'GH_TOKEN': 'private-gh-token',
            'PROVENANCE_TOKEN': 'private-ledger-token', 'PUBLIC_PEOPLE_LIST_POLICY': '[]',
            'GITHUB_REPOSITORY': 'example/repo', 'GITHUB_RUN_ID': '123',
            'GITHUB_RUN_ATTEMPT': '1', 'GITHUB_REF': 'refs/heads/main',
            'GITHUB_SHA': SHA, 'GITHUB_WORKFLOW_SHA': SHA,
            'GITHUB_WORKFLOW_REF': 'example/repo/.github/workflows/ios_testflight_release.yml@refs/heads/main'}


def build(status='finished', asc='finished', commit=SHA, labels=None):
    return {'id': BUILD_ID, 'app_id': APP_ID, 'workflow': {'id': 'ios-build', 'source': 'yaml'},
            'status': status, 'index': 1, 'artifacts': [], 'labels': labels or [],
            'release_notes': [], 'created_at': '2026-11-16T00:00:00Z', 'priority': 0,
            'commit': {'hash': commit}, 'branch': 'main', 'tag': None,
            'app_store_connect_status': asc, 'instance_type': 'mac_mini_m2',
            'config': {}, 'remote_access_enabled': False,
            'build_inputs': {'DEFAULT_ENV': 'PRODUCTION', 'RELEASE_CHANNEL': 'BETA', 'PUBLISH_TO_GITHUB': 'NO'}}


class FakeAPI:
    def __init__(self, builds=None, polls=None, ci=True):
        self.builds = builds or []
        self.polls = list(polls or [build()])
        self.ci = ci
        self.calls = []
        self.pages = []
        self.variables = [{'id': 'id-' + name, 'name': name, 'secure': True, 'value': None}
                          for name in ['PROVENANCE_TOKEN', 'DIVINE_PUBLIC_PEOPLE_LIST_EXCLUDED_D_TAGS']]
        self.source_config = (
            'workflows:\n  ios-build:\n    publishing:\n'
            '      app_store_connect:\n'
            '        submit_to_testflight: false\n'
            '        submit_to_app_store: false\n'
        )

    def __call__(self, method, url, token, payload=None):
        self.calls.append((method, url, token, payload))
        if '/apps/' in url and '/variable-groups' in url:
            return {'data': [{'id': 'g', 'name': 'store_release_credentials'}]}
        if '/variable-groups/' in url:
            return {'data': self.variables} if method == 'GET' else {}
        if '/git/ref/heads/main' in url:
            return {'object': {'sha': SHA}}
        if '/actions/workflows/mobile_ci.yaml/runs?' in url:
            return {'workflow_runs': [{'id': 1, 'head_sha': SHA, 'head_branch': 'main',
                                      'event': 'push', 'status': 'completed', 'conclusion': 'success'}] if self.ci else []}
        if '/check-runs?' in url:
            return {'check_runs': [{'name': 'Mobile CI', 'head_sha': SHA, 'status': 'completed',
                                   'conclusion': 'success', 'app': {'slug': 'github-actions', 'id': 15368},
                                   'details_url': 'https://github.com/example/repo/actions/runs/1/job/2'}]}
        if '/contents/codemagic.yaml?' in url:
            return {'encoding': 'base64', 'content': base64.b64encode(self.source_config.encode()).decode()}
        if '/teams/' in url:
            return self.pages.pop(0) if self.pages else {'data': self.builds, 'cursor': None, 'page_size': 100}
        if method == 'POST':
            return {'data': {'id': BUILD_ID}}
        if '/api/v3/builds/' in url:
            value = self.polls.pop(0) if len(self.polls) > 1 else self.polls[0]
            if isinstance(value, Exception):
                raise value
            return {'data': value}
        raise AssertionError('unexpected request: ' + url)

    @property
    def posts(self):
        return [c for c in self.calls if c[0] == 'POST']


class IOSReleaseTest(unittest.TestCase):
    def test_generates_source_bound_bundle_before_build_without_model_key(self):
        self.env['RELEASE_NOTES_LUNAROUTE_API_KEY'] = 'private-model-key'
        self.run_driver()
        self.assertEqual([(platform, source) for platform, source, _ in self.notes_calls], [('ios', SHA)])
        variables = self.api.posts[0][3]['environment']['variables']
        self.assertEqual(json.loads(variables['RELEASE_NOTES_BUNDLE']), BUNDLE)
        self.assertNotIn('private-model-key', json.dumps(self.api.posts[0][3]))
        self.assertNotIn('internal-inventory-marker', json.dumps(self.api.posts[0][3]))
        self.assertEqual(json.loads(variables['RELEASE_NOTES_BUNDLE'])['changes'], [])

    def test_generator_source_or_platform_mismatch_starts_no_native_build(self):
        for platform, source in [('ios', OTHER), ('android', SHA)]:
            def mismatched(*args, platform=platform, source=source, **kwargs):
                return release_train_fakes.release_notes_bundle(platform, source)
            with self.subTest(platform=platform, source=source), self.assertRaises(self.driver.ReleaseError):
                self.run_driver(notes_generator=mismatched)
            self.assertFalse(self.api.posts)
            self.assertFalse([c for c in self.api.calls if c[0] == 'PATCH'])

    def test_native_environment_preserves_unicode_without_expanding_escapes(self):
        bundle = release_train_fakes.release_notes_bundle('ios', SHA)
        bundle['testflight'][0]['text'] = 'Essayez une boucle épatante.'
        self.run_driver(notes_generator=lambda *args, **kwargs: bundle)
        serialized = self.api.posts[0][3]['environment']['variables']['RELEASE_NOTES_BUNDLE']
        self.assertIn('épatante', serialized)
        self.assertEqual(json.loads(serialized), bundle)

    def test_generation_failure_starts_no_build_or_credential_rotation(self):
        from release_train.providers import ProviderError
        def failed(*args, **kwargs):
            raise ProviderError('Notes could not be validated')
        with self.assertRaisesRegex(self.driver.ReleaseError, 'Notes could not be validated'):
            self.run_driver(notes_generator=failed)
        self.assertFalse(self.api.posts)
        self.assertFalse([c for c in self.api.calls if c[0] == 'PATCH'])

    def test_codemagic_request_binds_inputs_and_reuses_the_label_across_runs(self):
        launcher = 'c' * 24
        inputs = dict(DEFAULT_ENV='STAGING', RELEASE_CHANNEL='BETA', PUBLISH_TO_GITHUB='YES')
        self.env.update(GITHUB_EVENT_NAME='repository_dispatch', CODEMAGIC_REQUEST_ID=launcher)
        intent = build() | {'id': launcher, 'workflow': {'id': 'ios-release-request'},
                            'build_inputs': inputs}
        final = build() | {'build_inputs': inputs}
        self.api.polls = [intent, final]
        self.run_driver()
        payload = self.api.posts[0][3]
        self.assertEqual(payload['inputs'], inputs)
        self.assertEqual(payload['environment']['variables']['RELEASE_EXPECTED_SHA'], SHA)
        self.assertIn(launcher, payload['labels'][0])
        self.env['GITHUB_RUN_ID'] = '456'
        self.api.builds = [final | {'labels': payload['labels']}]
        self.api.polls = [intent, final]
        self.run_driver()
        self.assertEqual(len(self.api.posts), 1)

    def test_codemagic_request_requires_verified_launcher_before_mutations(self):
        launcher = 'c' * 24
        self.env.update(GITHUB_EVENT_NAME='repository_dispatch', CODEMAGIC_REQUEST_ID=launcher)
        intent = build() | {'id': launcher, 'workflow': {'id': 'ios-release-request'}}
        for change in [
            {'id': BUILD_ID}, {'app_id': 'd' * 24}, {'workflow': {'id': 'android-release-request'}},
            {'branch': 'feature'}, {'tag': 'tag'}, {'commit': {'hash': OTHER}},
            {'status': 'failed'}, {'build_inputs': None}, {'build_inputs': {}},
            {'build_inputs': intent['build_inputs'] | {'DEFAULT_ENV': 'STAGING', 'RELEASE_CHANNEL': 'PRODUCTION'}},
        ]:
            self.api.polls = [intent | change]
            with self.subTest(change=change), self.assertRaises(self.driver.ReleaseError):
                self.run_driver()
        for bad in ['', '../invalid']:
            self.env['CODEMAGIC_REQUEST_ID'] = bad
            with self.assertRaises(self.driver.ReleaseError):
                self.run_driver()
        self.assertFalse([c for c in self.api.calls if c[0] != 'GET'])

    def test_android_request_uses_its_own_worker(self):
        launcher = 'c' * 24
        self.env.update(GITHUB_EVENT_NAME='repository_dispatch', CODEMAGIC_REQUEST_ID=launcher,
                        RELEASE_PLATFORM='android',
                        GITHUB_WORKFLOW_REF='example/repo/.github/workflows/android_store_release.yml@refs/heads/main')
        self.api.polls = [
            build() | {'id': launcher, 'workflow': {'id': 'android-release-request'}},
            build(asc=None) | {'workflow': {'id': 'android-build'}},
        ]
        self.run_driver()
        payload = self.api.posts[0][3]
        self.assertEqual(payload['workflow_id'], 'android-build')
        self.assertIn(launcher, payload['labels'][0])

    def test_manual_inputs_are_forwarded_and_validated(self):
        inputs = {'DEFAULT_ENV': 'STAGING', 'RELEASE_CHANNEL': 'BETA', 'PUBLISH_TO_GITHUB': 'YES'}
        self.env.update({'NATIVE_' + key: value for key, value in inputs.items()})
        self.api.polls = [build() | {'build_inputs': inputs}]
        self.run_driver()
        self.assertEqual(self.api.posts[0][3]['inputs'], inputs)

    def test_invalid_manual_input_is_rejected_before_network(self):
        self.env['NATIVE_DEFAULT_ENV'] = 'invalid'
        with self.assertRaisesRegex(self.driver.ReleaseError, 'DEFAULT_ENV'):
            self.run_driver()
        self.assertEqual(self.api.calls, [])

    def test_android_manual_dispatch_refreshes_credentials_and_observes_completion(self):
        self.env.update(RELEASE_PLATFORM='android', GITHUB_WORKFLOW_REF='example/repo/.github/workflows/android_store_release.yml@refs/heads/main')
        self.api.polls = [build(asc=None) | {'workflow': {'id': 'android-build'}}]
        self.run_driver()
        self.assertEqual(self.api.posts[0][3]['workflow_id'], 'android-build')
        self.assertIn('Android native workflow finished', self.output.getvalue())

    def test_scheduled_ios_build_blocks_manual_dispatch(self):
        self.api.builds = [build(status='building') | {'workflow': {'id': 'ios-scheduled-build'}}]
        with self.assertRaisesRegex(self.driver.ReleaseError, 'Another'):
            self.run_driver()
        self.assertFalse(self.api.posts)

    def test_completed_scheduled_upload_does_not_block_manual_dispatch(self):
        self.api.builds = [build(asc=None) | {'workflow': {'id': 'ios-scheduled-build'}}]
        self.api.source_config = ('workflows:\n  ios-build:\n    publishing:\n'
                                 '      app_store_connect:\n        submit_to_testflight: true\n'
                                 '  ios-scheduled-build:\n    publishing:\n'
                                 '      app_store_connect:\n        submit_to_testflight: false\n'
                                 '        submit_to_app_store: false\n')
        self.run_driver()
        self.assertEqual(len(self.api.posts), 1)

    def test_other_platform_build_does_not_block_android(self):
        self.env.update(RELEASE_PLATFORM='android', GITHUB_WORKFLOW_REF='example/repo/.github/workflows/android_store_release.yml@refs/heads/main')
        self.api.builds = [build(status='building')]
        self.api.polls = [build(asc=None) | {'workflow': {'id': 'android-build'}}]
        self.run_driver()
        self.assertEqual(len(self.api.posts), 1)

    def test_nonproduction_backend_cannot_publish_a_production_release(self):
        self.env.update(NATIVE_DEFAULT_ENV='STAGING', NATIVE_RELEASE_CHANNEL='PRODUCTION')
        with self.assertRaisesRegex(self.driver.ReleaseError, 'production backend'):
            self.run_driver()
        self.assertEqual(self.api.calls, [])

    def test_rotates_scoped_credentials_securely_before_build_without_exposing_them(self):
        self.run_driver()
        patches = [c for c in self.api.calls if c[0] == 'PATCH']
        self.assertEqual({c[1].rsplit('/', 1)[-1].removeprefix('id-'): c[3] for c in patches}, {
            'PROVENANCE_TOKEN': {'value': 'private-ledger-token', 'secure': True},
            'DIVINE_PUBLIC_PEOPLE_LIST_EXCLUDED_D_TAGS': {'value': '[]', 'secure': True},
        })
        self.assertLess(self.api.calls.index(patches[-1]), self.api.calls.index(self.api.posts[0]))
        for token in ['mobile-release-token', 'private-ledger-token']:
            self.assertNotIn(token, json.dumps(self.api.posts[0][3]))
            self.assertNotIn(token, self.output.getvalue())

    def test_missing_scoped_credentials_prevents_network_or_build(self):
        for name in ['PROVENANCE_TOKEN', 'PUBLIC_PEOPLE_LIST_POLICY']:
            env = self.env.copy()
            del env[name]
            with self.subTest(name=name), self.assertRaisesRegex(self.driver.ReleaseError, name):
                self.driver.run_release(env, request=self.api, checked_out_sha=SHA)
        self.assertFalse(self.api.calls)

    def test_secure_variable_transport_accepts_created_and_empty_update_responses(self):
        for method, status, body, expected in [('POST', 201, b'', {}),
                                               ('PATCH', 204, b'', {}),
                                               ('DELETE', 204, b'', {})]:
            response = io.BytesIO(body)
            response.status = status
            url = 'https://codemagic.io/api/v3/variable-groups/g/variables' + ('/v' if method in {'PATCH', 'DELETE'} else '')
            with self.subTest(method=method), patch('urllib.request.urlopen', return_value=response):
                self.assertEqual(self.driver.request_json(method, url, 'synthetic-token', {}), expected)

    def setUp(self):
        self.assertTrue(SCRIPT.is_file(), "headless release driver is missing")
        self.driver = load_driver()
        self.env = environment()
        self.api = FakeAPI()
        self.notes_calls = []
        def generate(platform, source, *, env, ledger):
            self.notes_calls.append((platform, source, env))
            bundle = release_train_fakes.release_notes_bundle(platform, source)
            bundle["changes"] = [{"summary": "internal-inventory-marker"}]
            return bundle
        self.generate = generate
        self.output = io.StringIO()
        self.stdout = contextlib.redirect_stdout(self.output)
        self.stdout.__enter__()
        self.addCleanup(self.stdout.__exit__, None, None, None)

    def run_driver(self, **kwargs):
        env = kwargs.pop("env", self.env)
        return self.driver.run_release(env, request=self.api, checked_out_sha=SHA,
                                       sleep=lambda _: None, notes_generator=kwargs.pop("notes_generator", self.generate), **kwargs)

    def test_missing_secret_rejects_before_network_or_mutation(self):
        del self.env['CODEMAGIC_API_TOKEN']
        with self.assertRaisesRegex(self.driver.ReleaseError, 'CODEMAGIC_API_TOKEN'):
            self.run_driver()
        self.assertEqual([], self.api.calls)

    def test_untrusted_workflow_or_checkout_never_submits(self):
        for field, value in [('GITHUB_REF', 'refs/heads/feature'),
                             ('GITHUB_WORKFLOW_REF', 'example/repo/.github/workflows/ios_testflight_release.yml@refs/heads/feature'),
                             ('GITHUB_WORKFLOW_SHA', OTHER), ('GITHUB_SHA', OTHER)]:
            with self.subTest(field=field):
                self.env = environment()
                self.env[field] = value
                with self.assertRaises(self.driver.ReleaseError):
                    self.run_driver()
                self.assertFalse(self.api.posts)

    def test_bad_or_stale_sha_never_submits(self):
        for value in ['abcd', 'A' * 40, OTHER, 'a' * 40 + '\n']:
            with self.subTest(value=value):
                self.env['SOURCE_SHA'] = value
                with self.assertRaises(self.driver.ReleaseError):
                    self.run_driver()
                self.assertFalse(self.api.posts)

    def test_missing_exact_main_ci_never_submits(self):
        self.api.ci = False
        with self.assertRaisesRegex(self.driver.ReleaseError, 'Mobile CI'):
            self.run_driver()
        self.assertFalse(self.api.posts)

    def test_wrong_or_skipped_check_never_submits(self):
        original = self.api
        for override in [{'head_sha': OTHER}, {'conclusion': 'skipped'},
                         {'app': {'slug': 'other-app'}},
                         {'details_url': 'https://github.com/example/repo/actions/runs/99/job/2'}]:
            def changed(method, url, token, payload=None, override=override):
                data = original(method, url, token, payload)
                if '/check-runs?' in url:
                    data['check_runs'][0].update(override)
                return data
            with self.subTest(override=override):
                with self.assertRaises(self.driver.ReleaseError):
                    self.driver.run_release(self.env, request=changed, checked_out_sha=SHA)
                self.assertFalse(original.posts)

    def test_exact_merge_queue_ci_is_accepted(self):
        original = self.api
        def queue_run(method, url, token, payload=None):
            data = original(method, url, token, payload)
            if '/actions/workflows/mobile_ci.yaml/runs?' in url:
                data['workflow_runs'][0].update(event='merge_group', head_branch='gh-readonly-queue/main/pr-123')
            return data
        self.driver.run_release(self.env, request=queue_run, checked_out_sha=SHA, notes_generator=self.generate)
        self.assertEqual(1, len(self.api.posts))

    def test_feature_branch_push_or_wrong_check_app_id_is_rejected(self):
        original = self.api
        for target in ['workflow_runs', 'check_runs']:
            def bad_ci(method, url, token, payload=None, target=target):
                data = original(method, url, token, payload)
                if target == 'workflow_runs' and target in data:
                    data[target][0]['head_branch'] = 'feature'
                if target == 'check_runs' and target in data:
                    data[target][0]['app']['id'] = 999
                return data
            with self.subTest(target=target), self.assertRaises(self.driver.ReleaseError):
                self.driver.run_release(self.env, request=bad_ci, checked_out_sha=SHA)
            self.assertFalse(original.posts)

    def test_start_payload_and_real_outputs_identify_source(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.env['GITHUB_OUTPUT'] = str(Path(tmp) / 'output')
            self.env['GITHUB_STEP_SUMMARY'] = str(Path(tmp) / 'summary')
            self.run_driver()
            output = Path(self.env['GITHUB_OUTPUT']).read_text()
            summary = Path(self.env['GITHUB_STEP_SUMMARY']).read_text()
        self.assertIn('build_id=' + BUILD_ID, output)
        self.assertIn(SHA, summary)
        self.assertIn('App Store Connect processing finished', summary)
        self.assertNotIn('available to external testers', summary)
        method, url, token, payload = self.api.posts[0]
        self.assertEqual(method, 'POST')
        self.assertEqual(token, self.env['CODEMAGIC_API_TOKEN'])
        self.assertEqual('https://codemagic.io/api/v3/apps/' + APP_ID + '/builds', url)
        self.assertEqual({'workflow_id': 'ios-build', 'branch': 'main',
                          'inputs': {'DEFAULT_ENV': 'PRODUCTION', 'RELEASE_CHANNEL': 'BETA', 'PUBLISH_TO_GITHUB': 'NO'},
                          'environment': {'variables': {'RELEASE_EXPECTED_SHA': SHA,
                                                       'RELEASE_NOTES_BUNDLE': json.dumps(BUNDLE, sort_keys=True)}},
                          'labels': [LABEL]}, payload)

    def test_active_manual_or_unknown_build_refuses_new_submission(self):
        for status in ['initializing', 'queued', 'waiting', 'preparing', 'fetching', 'testing',
                       'building', 'publishing', 'finishing', 'unexpected']:
            self.api = FakeAPI(builds=[build(status=status)])
            with self.subTest(status=status), self.assertRaises(self.driver.ReleaseError):
                self.run_driver()
            self.assertFalse(self.api.posts)

    def test_finished_build_still_processing_blocks_new_submission(self):
        self.api.builds = [build(asc='processing')]
        with self.assertRaises(self.driver.ReleaseError):
            self.run_driver()
        self.assertFalse(self.api.posts)

    def test_pending_store_processing_blocks_even_after_build_failure(self):
        for status in ['failed', 'canceled', 'timeout', 'skipped']:
            with self.subTest(status=status):
                self.api = FakeAPI(builds=[build(status=status, asc='processing')])
                with self.assertRaises(self.driver.ReleaseError):
                    self.run_driver()
                self.assertFalse(self.api.posts)

    def test_unreported_store_state_needs_verified_upload_only_source(self):
        for config in [
            self.api.source_config.replace('submit_to_testflight: false', 'submit_to_testflight: true'),
            self.api.source_config.replace('submit_to_app_store: false', 'submit_to_app_store: true'),
            self.api.source_config + '        beta_groups: [External]\n',
            'workflows: {}\n',
        ]:
            with self.subTest(config=config):
                self.api = FakeAPI(builds=[build(asc=None)])
                self.api.source_config = config
                with self.assertRaises(self.driver.ReleaseError):
                    self.run_driver()
                self.assertFalse(self.api.posts)

    def test_completed_historical_branch_or_nonpublished_build_does_not_block(self):
        historical = build(commit=OTHER, asc=None)
        historical['branch'] = 'old-feature'
        self.api.builds = [historical]
        self.api.source_config += '        beta_groups: []\n'
        self.run_driver()
        self.assertEqual(1, len(self.api.posts))

    def test_unreported_store_state_with_notes_or_missing_source_stays_blocked(self):
        for missing_source in [False, True]:
            with self.subTest(missing_source=missing_source):
                historical = build(asc=None)
                if missing_source:
                    historical['commit'] = None
                else:
                    historical['release_notes'] = [{'language': 'en-US', 'text': 'Try this build.'}]
                self.api = FakeAPI(builds=[historical])
                with self.assertRaises(self.driver.ReleaseError):
                    self.run_driver()
                self.assertFalse(self.api.posts)

    def test_same_run_reuses_build_without_post(self):
        self.api.builds = [build(labels=[LABEL])]
        self.run_driver()
        self.assertFalse(self.api.posts)

    def test_same_run_incompatible_commit_is_not_reused(self):
        self.api.builds = [build(commit=OTHER, labels=[LABEL])]
        with self.assertRaises(self.driver.ReleaseError):
            self.run_driver()
        self.assertFalse(self.api.posts)

    def test_retry_with_no_visible_build_fails_closed(self):
        self.env['GITHUB_RUN_ATTEMPT'] = '2'
        with self.assertRaisesRegex(self.driver.ReleaseError, 'reconcil'):
            self.run_driver()
        self.assertFalse(self.api.posts)

    def test_paginated_active_build_is_detected(self):
        self.api.pages = [{'data': [], 'cursor': 'opaque+cursor', 'page_size': 100},
                          {'data': [build(status='building')], 'cursor': None, 'page_size': 100}]
        with self.assertRaises(self.driver.ReleaseError):
            self.run_driver()
        self.assertTrue(any('cursor=opaque%2Bcursor' in c[1] for c in self.api.calls))
        self.assertFalse(self.api.posts)

    def test_eventual_404_and_commit_then_asc_processing_are_monitored(self):
        self.api.polls = [self.driver.APIError(404), build('fetching', None, None),
                          build(asc='processing'), build()]
        self.run_driver()
        self.assertEqual(1, len(self.api.posts))
        self.assertFalse(self.api.polls[:-1])

    def test_initial_build_without_fetched_branch_is_monitored(self):
        initial = build(status='initializing', asc=None, commit=None)
        initial['branch'] = None
        initial['commit'] = None
        self.api.polls = [initial, build(status='fetching', asc=None), build()]
        self.run_driver()
        self.assertEqual(1, len(self.api.posts))
        self.assertFalse(self.api.polls[:-1])

    def test_retry_reattaches_before_branch_is_fetched_without_submitting(self):
        initial = build(status='queued', asc=None, commit=None, labels=[LABEL])
        initial['branch'] = None
        initial['commit'] = None
        self.env['GITHUB_RUN_ATTEMPT'] = '2'
        self.api.builds = [initial]
        self.api.polls = [initial, build()]
        self.run_driver()
        self.assertFalse(self.api.posts)

    def test_missing_branch_outside_source_fetch_is_rejected(self):
        for status in ['building', 'publishing', 'finished']:
            with self.subTest(status=status):
                missing = build(status=status, commit=None)
                missing['branch'] = None
                missing['commit'] = None
                self.api = FakeAPI(polls=[missing])
                with self.assertRaises(self.driver.ReleaseError):
                    self.run_driver()

    def test_unfetched_branch_does_not_hide_wrong_identity_or_source(self):
        for field, value in [('branch', 'other'), ('app_id', 'other'),
                             ('workflow', {'id': 'other'}), ('tag', 'release'),
                             ('commit', {'hash': OTHER})]:
            with self.subTest(field=field):
                initial = build(status='initializing', asc=None, commit=None)
                initial['branch'] = None
                initial['commit'] = None
                initial[field] = value
                self.api = FakeAPI(polls=[initial])
                with self.assertRaises(self.driver.ReleaseError):
                    self.run_driver()

    def test_failed_unknown_wrong_identity_and_wrong_commit_fail(self):
        cases = [build(status=s) for s in ['failed', 'canceled', 'timeout', 'skipped', 'future-status']]
        cases += [build(asc=s) for s in ['failed', 'timeout', 'future-status']]
        cases += [build(commit=OTHER), build(commit=None)]
        for field, value in [('app_id', 'other'), ('workflow', {'id': 'other'}), ('branch', 'other')]:
            wrong = build()
            wrong[field] = value
            cases.append(wrong)
        for value in cases:
            self.api = FakeAPI(polls=[value])
            with self.subTest(value=value), self.assertRaises(self.driver.ReleaseError):
                self.run_driver()

    def test_monitor_timeout_is_failure_with_known_build_output(self):
        self.api.polls = [build(status='queued', asc=None, commit=None)]
        clock = iter([0, 0, 10])
        with self.assertRaisesRegex(self.driver.ReleaseError, 'Timed out'):
            self.run_driver(timeout=5, monotonic=lambda: next(clock))

    def test_ambiguous_post_is_never_retried_or_leaks_token(self):
        calls = []
        def failed(method, url, token, payload=None):
            calls.append(method)
            if method == 'POST':
                raise self.driver.APIError(None)
            return self.api(method, url, token, payload)
        with self.assertRaisesRegex(self.driver.ReleaseError, 'reconcil') as error:
            self.driver.run_release(self.env, request=failed, checked_out_sha=SHA, notes_generator=self.generate)
        self.assertEqual(1, calls.count('POST'))
        self.assertNotIn(self.env['CODEMAGIC_API_TOKEN'], str(error.exception))

    def test_http_client_does_not_print_provider_body_or_credentials(self):
        for failure in [HTTPError('https://codemagic.io', 500, 'private-codemagic-token', {},
                                  io.BytesIO(b'private-codemagic-token')), URLError('private-codemagic-token')]:
            with patch('urllib.request.urlopen', side_effect=failure), self.assertRaises(self.driver.APIError) as error:
                self.driver.request_json('POST', 'https://codemagic.io/api/v3/apps/x/builds', 'secret', {})
            self.assertNotIn('private-codemagic-token', str(error.exception))
            if isinstance(failure, HTTPError):
                self.assertTrue(failure.fp.closed, 'HTTP error response must be closed')

    def test_parsed_workflow_is_manual_serial_and_checks_out_main_source(self):
        for workflow in ['ios_testflight_release.yml', 'android_store_release.yml']:
            with self.subTest(workflow=workflow):
                self.check_manual_workflow(workflow)

    def check_manual_workflow(self, workflow):
        path = ROOT / '.github/workflows' / workflow
        data = json.loads(subprocess.check_output(['ruby', '-ryaml', '-rjson', '-e',
            'print JSON.generate(YAML.load_file(ARGV[0]))', str(path)], text=True))
        trigger = data.get('on', data.get('true'))
        self.assertEqual(set(trigger), {'workflow_dispatch', 'repository_dispatch'})
        platform = ('ios' if workflow.startswith('ios') else 'android')
        self.assertEqual(trigger['repository_dispatch']['types'], [f'codemagic-{platform}-release'])
        self.assertEqual(data['jobs']['release']['steps'][-1]['env']['CODEMAGIC_REQUEST_ID'],
                         '${{ github.event.client_payload.build_id }}')
        self.assertEqual('store-release-train', data['concurrency']['group'])
        self.assertEqual(False, data['concurrency']['cancel-in-progress'])
        self.assertEqual('max', data['concurrency']['queue'])
        self.assertEqual({'contents': 'read', 'checks': 'read', 'actions': 'read'}, data['permissions'])
        job = data['jobs']['release']
        self.assertEqual(job['environment'], 'store-release')
        tokens = [step for step in job['steps'] if step.get('uses', '').startswith('actions/create-github-app-token@')]
        self.assertEqual(len(tokens), 1)
        self.assertEqual({step['with']['repositories'] for step in tokens}, {'divine-release-provenance'})
        self.assertTrue(all(step['with']['skip-token-revoke'] for step in tokens))
        self.assertGreaterEqual(job['timeout-minutes'], 90)
        checkout = next(step for step in job['steps'] if step.get('uses', '').startswith('actions/checkout@'))
        self.assertEqual('${{ github.sha }}', checkout['with']['ref'])
        self.assertEqual(False, checkout['with']['persist-credentials'])
        self.assertEqual(0, checkout['with']['fetch-depth'])
        self.assertIn('refs/heads/main', job['if'])
        inputs = trigger['workflow_dispatch']['inputs']
        step = job['steps'][-1]
        self.assertEqual(step['env']['PROVENANCE_TOKEN'], '${{ steps.' + tokens[0]['id'] + '.outputs.token }}')
        self.assertNotIn('RELEASE_GITHUB_TOKEN', step['env'])
        self.assertEqual('${{ secrets.RELEASE_NOTES_LUNAROUTE_API_KEY }}', step['env']['RELEASE_NOTES_LUNAROUTE_API_KEY'])
        self.assertEqual('${{ vars.RELEASE_NOTES_MODEL }}', step['env']['RELEASE_NOTES_MODEL'])
        self.assertTrue(all('RELEASE_NOTES_LUNAROUTE_API_KEY' not in other.get('env', {})
                            for other in job['steps'][:-1]))
        for name in ['default_env', 'release_channel', 'publish_to_github']:
            self.assertEqual('choice', inputs[name]['type'])
            self.assertEqual('${{ inputs.' + name + ' }}', step['env']['NATIVE_' + name.upper()])
        if workflow == 'android_store_release.yml':
            self.assertEqual('android', step['env']['RELEASE_PLATFORM'])
            self.assertIn('GOOGLE_PLAY_SERVICE_ACCOUNT_JSON', step['env'])
        else:
            for name in ['APP_STORE_CONNECT_ISSUER_ID', 'APP_STORE_CONNECT_KEY_ID', 'APP_STORE_CONNECT_PRIVATE_KEY']:
                self.assertIn(name, step['env'])

    def _asc_recovery_env(self):
        return self.env | {
            'APP_STORE_CONNECT_ISSUER_ID': 'issuer-id',
            'APP_STORE_CONNECT_KEY_ID': 'key-id',
            'APP_STORE_CONNECT_PRIVATE_KEY': 'private-asc-key',
        }

    def _recovery_ledger(self, *, version='1.0.39', number=979, build_id=BUILD_ID,
                         source=SHA, include_provenance=True, patchable=True):
        ledger = release_train_fakes.MemoryLedgerStore()
        reserve_build_number(
            'ios', version, ledger=ledger, source_sha=source,
            reservation_key=f'manual/{build_id}', codemagic_build_id=build_id,
            store_latest=number - 1, shorebird_versions=frozenset(),
            now=datetime(2026, 1, 1, tzinfo=timezone.utc),
        )
        if include_provenance:
            ledger.files[provenance_path('ios', version, number)] = {
                'schema_version': 1,
                'platform': 'ios',
                'release_version': f'{version}+{number}',
                'build_source_commit': source,
                'patchable': patchable,
            }
        return ledger

    def test_ios_recovery_rejects_inconsistent_allocation_records(self):
        reservation_key = f'manual/{BUILD_ID}'
        cases = (
            (key_path('ios', reservation_key, 979), {'build_number': 980}, 'key index'),
            (key_path('ios', reservation_key, 979), {'reservation_key': 'manual/other'}, 'key index'),
            (reservation_path('ios', 979), {'build_number': 980}, 'does not match'),
            (reservation_path('ios', 979), {'reservation_key': 'manual/other'}, 'does not match'),
        )
        for path, fields, pattern in cases:
            with self.subTest(path=path, fields=fields):
                ledger = self._recovery_ledger()
                ledger.files[path].update(fields)
                with self.assertRaisesRegex(self.driver.ReleaseError, pattern):
                    self.driver.resolve_allocated_ios_build(ledger, BUILD_ID, SHA)

    def _ios_publishing_yaml(self, *, submit=True, groups=None):
        group_lines = ''
        if groups:
            group_lines = '        beta_groups:\n' + ''.join(f'          - {g}\n' for g in groups)
        return (
            'workflows:\n'
            '  ios-build:\n'
            '    publishing:\n'
            '      app_store_connect:\n'
            f'        submit_to_testflight: {"true" if submit else "false"}\n'
            '        submit_to_app_store: false\n'
            + group_lines
        )

    def _asc_build_page(self, *, asc_build_id='asc-build-979', version='1.0.39', number=979,
                        processing='VALID', external='READY_FOR_BETA_SUBMISSION', expired=False):
        return {
            'data': [{
                'type': 'builds',
                'id': asc_build_id,
                'attributes': {
                    'version': str(number),
                    'processingState': processing,
                    'expired': expired,
                },
                'relationships': {
                    'preReleaseVersion': {'data': {'type': 'preReleaseVersions', 'id': 'prv-1'}},
                    'buildBetaDetail': {'data': {'type': 'buildBetaDetails', 'id': 'bbd-1'}},
                },
            }],
            'included': [
                {'type': 'preReleaseVersions', 'id': 'prv-1', 'attributes': {'version': version}},
                {'type': 'buildBetaDetails', 'id': 'bbd-1', 'attributes': {'externalBuildState': external}},
            ],
        }

    def test_ios_recovers_after_codemagic_asc_timeout_and_completes_testflight_submission(self):
        groups = ['OpenVineTesters', 'VIP Testers']
        for asc_status in ['failed', 'timeout']:
            with self.subTest(asc_status=asc_status):
                self.api = FakeAPI(polls=[build(status='finished', asc=asc_status)])
                self.api.source_config = self._ios_publishing_yaml(submit=True, groups=groups)
                ledger = self._recovery_ledger()
                build_pages = [
                    {'data': [], 'included': []},
                    self._asc_build_page(processing='PROCESSING', external='PROCESSING'),
                    self._asc_build_page(processing='VALID', external='PROCESSING'),
                    self._asc_build_page(processing='VALID', external='READY_FOR_BETA_SUBMISSION'),
                ]
                asc_calls = []
                tokens_minted = []

                def fake_token(env):
                    tokens_minted.append(len(tokens_minted) + 1)
                    return f'jwt-{len(tokens_minted)}'

                def fake_asc(method, url, headers=None, body=None, **kwargs):
                    asc_calls.append((method, url, dict(headers or {}), body))
                    if method == 'GET' and '/v1/builds?' in url:
                        return build_pages.pop(0)
                    if method == 'GET' and '/apps/6747959501/betaGroups' in url:
                        return {'data': [
                            {'id': 'grp-internal', 'attributes': {'name': 'OpenVineTesters', 'isInternalGroup': True}},
                            {'id': 'grp-1', 'attributes': {'name': 'OpenVineTesters', 'isInternalGroup': False}},
                            {'id': 'grp-2', 'attributes': {'name': 'VIP Testers', 'isInternalGroup': False}},
                        ]}
                    if method == 'GET' and '/betaGroups/' in url and '/relationships/builds' in url:
                        return {'data': []}
                    if method == 'GET' and '/builds/asc-build-979/betaBuildLocalizations' in url:
                        return {'data': []}
                    return {'data': {}}

                # Advance clock past ASC_TOKEN_REFRESH_SECONDS between polls to exercise JWT refresh.
                clock = iter([0, 10, 10, 20, 20, 950, 950, 960, 960, 970, 970, 980])
                selected = self.run_driver(
                    env=self._asc_recovery_env(),
                    ledger=ledger,
                    monotonic=lambda: next(clock),
                    apple_request=fake_asc,
                    apple_token_factory=fake_token,
                )
                self.assertEqual(selected, BUILD_ID)
                self.assertGreaterEqual(len(tokens_minted), 2)
                mutations = [(m, u.split('/v1', 1)[1], b) for m, u, _, b in asc_calls if m != 'GET']
                self.assertEqual(
                    [(m, p) for m, p, _ in mutations],
                    [
                        ('POST', '/betaBuildLocalizations'),
                        ('PATCH', '/buildBetaDetails/bbd-1'),
                        ('POST', '/betaAppReviewSubmissions'),
                        ('POST', '/betaGroups/grp-1/relationships/builds'),
                        ('POST', '/betaGroups/grp-2/relationships/builds'),
                    ],
                )
                self.assertEqual(mutations[1][2]['data']['attributes'], {'autoNotifyEnabled': True})
                self.assertIn('direct recovery for iOS 1.0.39 (979)', self.output.getvalue())

    def test_ios_recovery_on_retry_loads_bundle_and_skips_duplicate_beta_submission(self):
        env = self._asc_recovery_env() | {'GITHUB_RUN_ATTEMPT': '2'}
        existing = build(status='finished', asc='failed', labels=[LABEL])
        self.api = FakeAPI(builds=[existing], polls=[existing])
        self.api.source_config = self._ios_publishing_yaml(submit=True, groups=['OpenVineTesters', 'VIP Testers'])
        ledger = self._recovery_ledger()
        asc_calls = []

        def fake_asc(method, url, headers=None, body=None, **kwargs):
            asc_calls.append((method, url, body))
            if method == 'GET' and '/v1/builds?' in url:
                return self._asc_build_page(processing='VALID', external='WAITING_FOR_BETA_REVIEW')
            if method == 'GET' and '/apps/6747959501/betaGroups' in url:
                return {'data': [
                    {'id': 'grp-1', 'attributes': {'name': 'OpenVineTesters', 'isInternalGroup': False}},
                    {'id': 'grp-2', 'attributes': {'name': 'VIP Testers', 'isInternalGroup': False}},
                ]}
            if method == 'GET' and '/betaGroups/grp-1/relationships/builds' in url:
                return {'data': [{'type': 'builds', 'id': 'asc-build-979'}]}
            if method == 'GET' and '/betaGroups/grp-2/relationships/builds' in url:
                return {'data': []}
            if method == 'GET' and '/builds/asc-build-979/betaBuildLocalizations' in url:
                return {'data': [{'id': 'loc-1', 'attributes': {'locale': 'en-US'}}]}
            return {'data': {}}

        selected = self.run_driver(
            env=env,
            ledger=ledger,
            apple_request=fake_asc,
            apple_token_factory=lambda _: 'jwt-1',
        )
        self.assertEqual(selected, BUILD_ID)
        self.assertFalse(self.api.posts)
        mutations = [(m, u.split('/v1', 1)[1]) for m, u, _ in asc_calls if m != 'GET']
        self.assertEqual(
            mutations,
            [
                ('PATCH', '/betaBuildLocalizations/loc-1'),
                ('PATCH', '/buildBetaDetails/bbd-1'),
                ('POST', '/betaGroups/grp-2/relationships/builds'),
            ],
        )

    def test_ios_recovery_stops_before_writes_when_apple_state_is_not_actionable(self):
        cases = [
            ('INVALID', 'READY_FOR_BETA_SUBMISSION', False, 'rejected iOS 1.0.39 \\(979\\)'),
            ('FAILED', 'READY_FOR_BETA_SUBMISSION', False, 'rejected iOS 1.0.39 \\(979\\)'),
            ('MYSTERY', 'READY_FOR_BETA_SUBMISSION', False, 'unexpected processing state'),
            ('VALID', 'READY_FOR_BETA_SUBMISSION', True, 'expired'),
            ('VALID', 'BETA_REJECTED', False, 'BETA_REJECTED'),
            ('VALID', 'PROCESSING_EXCEPTION', False, 'PROCESSING_EXCEPTION'),
            ('VALID', 'MISSING_EXPORT_COMPLIANCE', False, 'MISSING_EXPORT_COMPLIANCE'),
            ('VALID', 'IN_EXPORT_COMPLIANCE_REVIEW', False, 'IN_EXPORT_COMPLIANCE_REVIEW'),
            ('VALID', 'INVALID_BINARY', False, 'INVALID_BINARY'),
            ('VALID', 'UNKNOWN_STATE', False, 'UNKNOWN_STATE'),
            ('VALID', None, False, 'no verified TestFlight state'),
        ]
        for processing, external, expired, pattern in cases:
            with self.subTest(processing=processing, external=external, expired=expired):
                self.api = FakeAPI(polls=[build(status='finished', asc='failed')])
                self.api.source_config = self._ios_publishing_yaml(submit=True, groups=['OpenVineTesters'])
                ledger = self._recovery_ledger()
                mutations = []

                def fake_asc(method, url, headers=None, body=None, **kwargs):
                    if method != 'GET':
                        mutations.append((method, url))
                    if '/builds?' in url:
                        return self._asc_build_page(processing=processing, external=external, expired=expired)
                    if '/apps/6747959501/betaGroups' in url:
                        return {'data': [
                            {'id': 'grp-1', 'attributes': {'name': 'OpenVineTesters', 'isInternalGroup': False}},
                        ]}
                    return {'data': []}

                with self.assertRaisesRegex(self.driver.ReleaseError, pattern):
                    self.run_driver(
                        env=self._asc_recovery_env(),
                        ledger=ledger,
                        apple_request=fake_asc,
                        apple_token_factory=lambda _: 'jwt-1',
                    )
                self.assertEqual(mutations, [])

    def test_ios_recovery_fails_closed_on_invalid_provenance_groups_or_failed_build(self):
        cases = [
            ('missing_allocation', build(status='finished', asc='failed'),
             release_train_fakes.MemoryLedgerStore({}), 'allocated iOS build number', None),
            ('mismatched_source', build(status='finished', asc='failed'),
             self._recovery_ledger(source=OTHER), 'does not match', None),
            ('missing_provenance', build(status='finished', asc='failed'),
             self._recovery_ledger(include_provenance=False), 'Completed Shorebird provenance', None),
            ('non_patchable', build(status='finished', asc='failed'),
             self._recovery_ledger(patchable=False), 'does not match', None),
            ('failed_codemagic_build', build(status='failed', asc='failed'),
             self._recovery_ledger(), 'Codemagic build or App Store Connect publishing failed', None),
            ('missing_group', build(status='finished', asc='failed'),
             self._recovery_ledger(), 'not found in App Store Connect: VIP Testers',
             [{'id': 'grp-1', 'attributes': {'name': 'OpenVineTesters', 'isInternalGroup': False}}]),
            ('duplicate_group', build(status='finished', asc='failed'),
             self._recovery_ledger(), 'Multiple external TestFlight groups share a configured name: OpenVineTesters',
             [
                 {'id': 'grp-1', 'attributes': {'name': 'OpenVineTesters', 'isInternalGroup': False}},
                 {'id': 'grp-2', 'attributes': {'name': 'OpenVineTesters', 'isInternalGroup': False}},
                 {'id': 'grp-3', 'attributes': {'name': 'VIP Testers', 'isInternalGroup': False}},
             ]),
        ]
        for label_name, cm_build, ledger, pattern, group_list in cases:
            with self.subTest(case=label_name):
                self.api = FakeAPI(polls=[cm_build])
                self.api.source_config = self._ios_publishing_yaml(submit=True, groups=['OpenVineTesters', 'VIP Testers'])
                asc_calls = []

                def fake_asc(method, url, headers=None, body=None, **kwargs):
                    asc_calls.append((method, url))
                    if '/builds?' in url:
                        return self._asc_build_page()
                    if '/apps/6747959501/betaGroups' in url:
                        return {'data': group_list or []}
                    raise AssertionError('unexpected ASC call: ' + url)

                with self.assertRaisesRegex(self.driver.ReleaseError, pattern):
                    self.run_driver(
                        env=self._asc_recovery_env(),
                        ledger=ledger,
                        apple_request=fake_asc,
                        apple_token_factory=lambda _: 'jwt-1',
                    )
                if label_name == 'failed_codemagic_build':
                    self.assertEqual(asc_calls, [])

    def test_ios_recovery_times_out_cleanly_when_build_never_appears_in_asc(self):
        self.api = FakeAPI(polls=[build(status='finished', asc='failed')])
        self.api.source_config = self._ios_publishing_yaml(submit=True, groups=['OpenVineTesters'])
        ledger = self._recovery_ledger()
        clock = iter([0, 1, 1, 1, 2, 2, 10])
        with self.assertRaisesRegex(self.driver.ReleaseError, 'Timed out waiting for App Store Connect to process iOS 1.0.39 \\(979\\)'):
            self.run_driver(
                env=self._asc_recovery_env(),
                ledger=ledger,
                timeout=5,
                monotonic=lambda: next(clock, 10),
                apple_request=lambda method, url, headers=None, body=None, **kwargs: {'data': [], 'included': []},
                apple_token_factory=lambda _: 'jwt-1',
            )

    def test_ios_recovery_rejects_partial_credentials_and_submit_to_app_store(self):
        self.api = FakeAPI(polls=[build(status='finished', asc='failed')])
        self.api.source_config = self._ios_publishing_yaml(submit=True, groups=['OpenVineTesters'])
        ledger = self._recovery_ledger()
        asc_called = []

        partial_env = self._asc_recovery_env() | {'APP_STORE_CONNECT_PRIVATE_KEY': '   '}
        with self.assertRaisesRegex(self.driver.ReleaseError, 'Codemagic build or App Store Connect publishing failed'):
            self.run_driver(
                env=partial_env,
                ledger=ledger,
                apple_request=lambda *a, **kw: asc_called.append(a) or {},
                apple_token_factory=lambda _: asc_called.append('token') or 'jwt-1',
            )
        self.assertEqual(asc_called, [])

        self.api = FakeAPI(polls=[build(status='finished', asc='failed')])
        self.api.source_config = (
            'workflows:\n'
            '  ios-build:\n'
            '    publishing:\n'
            '      app_store_connect:\n'
            '        submit_to_app_store: true\n'
        )
        with self.assertRaisesRegex(self.driver.ReleaseError, 'submit_to_app_store: true'):
            self.run_driver(
                env=self._asc_recovery_env(),
                ledger=ledger,
                apple_request=lambda *a, **kw: asc_called.append(a) or {},
                apple_token_factory=lambda _: asc_called.append('token') or 'jwt-1',
            )
        self.assertEqual(asc_called, [])

    def test_ios_recovery_never_leaks_asc_secrets_on_failure(self):
        from release_train.providers import ProviderError

        self.api = FakeAPI(polls=[build(status='finished', asc='failed')])
        self.api.source_config = self._ios_publishing_yaml(submit=True, groups=['OpenVineTesters'])
        ledger = self._recovery_ledger()
        secret_key = 'SUPER-SECRET-PRIVATE-KEY-VALUE'
        secret_jwt = 'SUPER-SECRET-JWT-TOKEN'
        env = self._asc_recovery_env() | {
            'APP_STORE_CONNECT_PRIVATE_KEY': secret_key,
            'APP_STORE_CONNECT_KEY_ID': 'SECRETKEYID99',
            'APP_STORE_CONNECT_ISSUER_ID': 'SECRET-ISSUER-UUID-99',
        }

        def fail_asc(*args, **kwargs):
            raise ProviderError('Apple API returned HTTP 401')

        with self.assertRaises(self.driver.ReleaseError) as ctx:
            self.run_driver(
                env=env,
                ledger=ledger,
                apple_request=fail_asc,
                apple_token_factory=lambda _: secret_jwt,
            )
        combined = f'{ctx.exception}\n{self.output.getvalue()}'
        for secret in (secret_key, secret_jwt, 'SECRETKEYID99', 'SECRET-ISSUER-UUID-99'):
            self.assertNotIn(secret, combined)


if __name__ == '__main__':
    unittest.main()
