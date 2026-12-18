#!/usr/bin/env python3
"""Dispatch and monitor main-only native store builds from GitHub Actions.

Provider contract: https://codemagic.io/api/v3/schema/openapi.json
This driver does not verify Apple Beta App Review or external tester availability.
"""
import base64
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

APP_ID = '69370e59eac15e6c367b661b'
TEAM_ID = '692de5e382bd4a97332896df'
ASC_REQUIRED_ENV = (
    'APP_STORE_CONNECT_ISSUER_ID',
    'APP_STORE_CONNECT_KEY_ID',
    'APP_STORE_CONNECT_PRIVATE_KEY',
)
ASC_TOKEN_REFRESH_SECONDS = 900
ASC_POLL_INTERVAL_SECONDS = 30
ASC_BUILD_REJECTED_STATES = {'INVALID', 'FAILED'}
ASC_EXTERNAL_REJECTED_STATES = {
    'PROCESSING_EXCEPTION', 'BETA_REJECTED', 'EXPIRED', 'MISSING_BETA_ENTITLEMENT',
    'INVALID_BINARY', 'REJECTED',
}
ASC_EXTERNAL_ACTIONABLE_STATES = {
    'READY_FOR_BETA_SUBMISSION', 'WAITING_FOR_BETA_REVIEW', 'IN_BETA_REVIEW',
    'BETA_APPROVED', 'READY_FOR_BETA_TESTING', 'IN_BETA_TESTING',
}
INPUTS = {'DEFAULT_ENV': 'PRODUCTION', 'RELEASE_CHANNEL': 'BETA', 'PUBLISH_TO_GITHUB': 'NO'}
ACTIVE = {'initializing', 'queued', 'waiting', 'preparing', 'fetching', 'testing',
          'building', 'publishing', 'finishing'}
SOURCE_PENDING = {'initializing', 'queued', 'waiting', 'preparing', 'fetching'}
TERMINAL = {'finished', 'failed', 'canceled', 'timeout', 'skipped'}
ASC_PENDING = {'initiated', 'pending', 'processing'}
ASC_TERMINAL = {'finished', 'timeout', 'failed'}
SHA_PATTERN = re.compile(r'[0-9a-f]{40}')
ID_PATTERN = re.compile(r'[0-9a-f]{24}')


class ReleaseError(Exception):
    """Safe operator-facing error, without response bodies or credentials."""


class APIError(ReleaseError):
    def __init__(self, status):
        self.status = status
        super().__init__('API request failed' + (f' (HTTP {status})' if status else ' (transport or response error)'))


def request_json(method, url, token, payload=None):
    headers = {'Accept': 'application/json', 'Content-Type': 'application/json'}
    if url.startswith('https://api.github.com/'):
        headers.update({'Authorization': 'Bearer ' + token, 'X-GitHub-Api-Version': '2022-11-28'})
    elif url.startswith('https://codemagic.io/api/v3/'):
        headers['x-auth-token'] = token
    else:
        raise ReleaseError('Refusing an unexpected API origin.')
    request = urllib.request.Request(url, headers=headers, method=method,
                                     data=None if payload is None else json.dumps(payload).encode())
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            expected = 202 if method == 'POST' else 200
            if '/variable-groups' in url and url.startswith('https://codemagic.io/api/v3/'):
                expected = {'POST': 201, 'PATCH': 204, 'DELETE': 204}.get(method, 200)
            if response.status != expected:
                raise APIError(response.status)
            if response.status in {201, 204}:
                return {}
            result = json.load(response)
            if not isinstance(result, dict):
                raise APIError(None)
            return result
    except urllib.error.HTTPError as error:
        status = error.code
        error.close()
        raise APIError(status) from None
    except (urllib.error.URLError, TimeoutError, OSError, ValueError):
        raise APIError(None) from None


def sha(value):
    return isinstance(value, str) and SHA_PATTERN.fullmatch(value) is not None


def build_id(value):
    if not isinstance(value, str) or ID_PATTERN.fullmatch(value) is None:
        raise ReleaseError('Provider returned an invalid build id; reconcile in Codemagic before dispatching again.')
    return value


def record(env, message, outputs=None):
    print(message, flush=True)
    if env.get('GITHUB_STEP_SUMMARY'):
        with open(env['GITHUB_STEP_SUMMARY'], 'a', encoding='utf-8') as stream:
            stream.write(message + '\n\n')
    if outputs and env.get('GITHUB_OUTPUT'):
        with open(env['GITHUB_OUTPUT'], 'a', encoding='utf-8') as stream:
            stream.writelines(f'{key}={value}\n' for key, value in outputs.items())


def validate_build(build, expected_sha, *, require_main=True, platform='ios'):
    # Codemagic can expose an accepted build before it has fetched the branch.
    # Only a pre-fetch build without a commit may defer the main-branch check.
    source_pending = (isinstance(build, dict) and build.get('status') in SOURCE_PENDING
                      and build.get('branch') is None and build.get('commit') is None)
    if (not isinstance(build, dict) or build.get('app_id') != APP_ID
            or (build.get('workflow') or {}).get('id') not in
               ({'ios-build', 'ios-scheduled-build'} if platform == 'ios' else {'android-build'})
            or (require_main and ((build.get('branch') != 'main' and not source_pending)
                                  or build.get('tag')))):
        raise ReleaseError('Codemagic build identity does not match the requested main native release.')
    build_id(build.get('id'))
    status = build.get('status')
    asc = build.get('app_store_connect_status')
    if status not in ACTIVE | TERMINAL or (asc is not None and asc not in ASC_PENDING | ASC_TERMINAL):
        raise ReleaseError('Unrecognized Codemagic status; inspect the build before continuing.')
    commit = (build.get('commit') or {}).get('hash')
    if commit is not None and commit != expected_sha:
        raise ReleaseError('Codemagic fetched a different source commit; release refused. Inspect the build immediately.')
    return status, asc, commit


def has_asc_credentials(env):
    return all(isinstance(env.get(name), str) and env.get(name).strip() for name in ASC_REQUIRED_ENV)


def load_ios_publishing_config(gh, commit, workflow_id, cache):
    cache_key = (commit, workflow_id)
    if cache_key not in cache:
        contents = gh('/contents/codemagic.yaml?' + urllib.parse.urlencode({'ref': commit}))
        if contents.get('encoding') != 'base64' or len(contents['content']) > 1_000_000:
            raise ValueError('Unavailable source')
        source_yaml = base64.b64decode(contents['content'])
        ruby = (
            "require 'yaml'; require 'json'; "
            "p=YAML.safe_load(STDIN.read, aliases: true).fetch('workflows')"
            ".fetch(ARGV.fetch(0)).fetch('publishing').fetch('app_store_connect'); "
            "puts JSON.generate(p)"
        )
        parsed = subprocess.run(['ruby', '-e', ruby, workflow_id], input=source_yaml,
                                capture_output=True, check=True, timeout=10)
        config = json.loads(parsed.stdout)
        if not isinstance(config, dict):
            raise ValueError('Invalid publishing config')
        cache[cache_key] = config
    return cache[cache_key]


def resolve_allocated_ios_build(ledger, selected, source):
    from release_train.ledger import LedgerError, key_path, provenance_path, reservation_path

    reservation_key = f'manual/{selected}'
    try:
        if hasattr(ledger, 'refresh'):
            ledger.refresh()
        prefix = key_path('ios', reservation_key, 0).removesuffix('0.json')
        matches = sorted(path for path in ledger.paths() if path.startswith(prefix) and path.endswith('.json'))
        if len(matches) != 1:
            raise ReleaseError(
                'Could not uniquely identify the allocated iOS build number for this Codemagic build; '
                'inspect the recorded build URL and App Store Connect.'
            )
        index = ledger.read_json(matches[0])
        number = index.get('build_number')
        if (
            type(number) is not int
            or number <= 0
            or index.get('reservation_key') != reservation_key
            or matches[0] != key_path('ios', reservation_key, number)
        ):
            raise ReleaseError('iOS build allocation key index does not match the finished Codemagic build.')
        # The key index identifies the build number; identity lives in the reservation.
        allocation = ledger.read_json(reservation_path('ios', number))
    except LedgerError:
        raise ReleaseError('Could not read iOS build allocation from provenance ledger.') from None
    version = allocation.get('version')
    if (
        allocation.get('platform') != 'ios'
        or allocation.get('reservation_key') != reservation_key
        or type(allocation.get('build_number')) is not int
        or allocation.get('build_number') != number
        or allocation.get('codemagic_build_id') != selected
        or allocation.get('source_sha') != source
        or not isinstance(version, str)
        or not version.strip()
    ):
        raise ReleaseError('Allocated iOS build record does not match the finished Codemagic build.')
    completed_path = provenance_path('ios', version, number)
    if completed_path not in ledger.paths():
        raise ReleaseError(
            f'Completed Shorebird provenance for iOS {version} ({number}) is missing; '
            'inspect the recorded build URL before continuing.'
        )
    try:
        provenance = ledger.read_json(completed_path)
    except LedgerError:
        raise ReleaseError('Could not read completed iOS Shorebird provenance from ledger.') from None
    if (
        provenance.get('platform') != 'ios'
        or provenance.get('release_version') != f'{version}+{number}'
        or provenance.get('build_source_commit') != source
        or provenance.get('patchable') is not True
    ):
        raise ReleaseError('Completed iOS Shorebird provenance does not match the finished build.')
    return version, number


def recover_ios_testflight(
    env,
    *,
    selected,
    source,
    asc_status,
    ledger,
    bundle,
    publishing_config,
    started,
    timeout,
    monotonic,
    sleep,
    apple_request=None,
    apple_token_factory=None,
):
    from release_train.providers import (
        APP_ID as ASC_APP_ID,
        Apple,
        ProviderError,
        apple_token,
        request_json as provider_request_json,
    )
    from release_train.release_notes import notes_for

    version, number = resolve_allocated_ios_build(ledger, selected, source)
    if publishing_config.get('submit_to_app_store') is True:
        raise ReleaseError('Direct recovery does not support submit_to_app_store: true; inspect App Store Connect.')
    submit_to_testflight = publishing_config.get('submit_to_testflight') is True
    configured_groups = publishing_config.get('beta_groups') or []
    if (
        not isinstance(configured_groups, list)
        or any(not isinstance(name, str) or not name.strip() for name in configured_groups)
        or len(configured_groups) != len(set(configured_groups))
    ):
        raise ReleaseError('Invalid iOS beta_groups configuration in codemagic.yaml.')

    record(
        env,
        f'Codemagic App Store Connect post-processing reported {asc_status} after finished build; '
        f'verifying iOS {version} ({number}) directly in App Store Connect.',
    )

    asc_request = apple_request or provider_request_json
    token_factory = apple_token_factory or apple_token
    try:
        token_issued = monotonic()
        apple = Apple(token_factory(env), '', request=asc_request)
    except ProviderError as error:
        raise ReleaseError(f'Could not authenticate with App Store Connect for recovery: {error}.') from None

    query_path = '/builds?' + urllib.parse.urlencode(
        {
            'filter[app]': ASC_APP_ID,
            'filter[preReleaseVersion.platform]': 'IOS',
            'filter[preReleaseVersion.version]': version,
            'filter[version]': str(number),
            'include': 'preReleaseVersion,buildBetaDetail',
            'limit': 10,
        }
    )
    last_asc_state = None
    while monotonic() - started < timeout:
        if monotonic() - token_issued >= ASC_TOKEN_REFRESH_SECONDS:
            try:
                token_issued = monotonic()
                apple.headers = {'Authorization': 'Bearer ' + token_factory(env)}
            except ProviderError as error:
                raise ReleaseError(f'Could not refresh App Store Connect token during recovery: {error}.') from None
        try:
            builds, included = apple.pages_including(query_path)
        except ProviderError as error:
            raise ReleaseError(f'App Store Connect build check failed during recovery: {error}.') from None

        exact = []
        for candidate in builds:
            attrs = candidate.get('attributes') or {}
            if str(attrs.get('version')) != str(number):
                continue
            rel = (candidate.get('relationships') or {}).get('preReleaseVersion', {}).get('data')
            pre = included.get((rel['type'], rel['id'])) if isinstance(rel, dict) else None
            if (pre or {}).get('attributes', {}).get('version') == version:
                exact.append((candidate, attrs))
        if len(exact) > 1:
            raise ReleaseError(f'App Store Connect returned multiple builds for iOS {version} ({number}).')

        if not exact:
            obs = 'not_found'
            if obs != last_asc_state:
                record(env, f'App Store Connect recovery: iOS {version} ({number}) not visible yet; waiting for Apple processing.')
                last_asc_state = obs
            sleep(ASC_POLL_INTERVAL_SECONDS)
            continue

        candidate, attrs = exact[0]
        asc_build_id = candidate['id']
        processing_state = attrs.get('processingState')
        if processing_state in ASC_BUILD_REJECTED_STATES:
            raise ReleaseError(
                f'App Store Connect rejected iOS {version} ({number}) during processing ({processing_state}); '
                'check Apple Developer email for ITMS feedback.'
            )
        if attrs.get('expired') is True:
            raise ReleaseError(f'App Store Connect build iOS {version} ({number}) is expired.')
        if processing_state == 'PROCESSING':
            obs = f'processing:{processing_state}'
            if obs != last_asc_state:
                record(env, f'App Store Connect recovery: iOS {version} ({number}) state is {processing_state}.')
                last_asc_state = obs
            sleep(ASC_POLL_INTERVAL_SECONDS)
            continue
        if processing_state != 'VALID':
            raise ReleaseError(
                f'App Store Connect returned unexpected processing state for iOS {version} ({number}) '
                f'({processing_state}); inspect App Store Connect.'
            )

        beta_rel = (candidate.get('relationships') or {}).get('buildBetaDetail', {}).get('data')
        beta_detail = included.get((beta_rel['type'], beta_rel['id'])) if isinstance(beta_rel, dict) else None
        if beta_detail is None:
            try:
                beta_detail = apple.beta_detail(asc_build_id, None)
            except ProviderError as error:
                raise ReleaseError(f'Could not read TestFlight detail for iOS {version} ({number}): {error}.') from None
        external = (beta_detail or {}).get('attributes', {}).get('externalBuildState')
        if not isinstance(external, str) or not external:
            raise ReleaseError(
                f'App Store Connect build iOS {version} ({number}) has no verified TestFlight state; '
                'inspect App Store Connect.'
            )
        if external == 'PROCESSING':
            obs = 'external:PROCESSING'
            if obs != last_asc_state:
                record(env, f'App Store Connect recovery: iOS {version} ({number}) TestFlight state is PROCESSING.')
                last_asc_state = obs
            sleep(ASC_POLL_INTERVAL_SECONDS)
            continue
        if external in ASC_EXTERNAL_REJECTED_STATES:
            raise ReleaseError(
                f'App Store Connect build iOS {version} ({number}) cannot be submitted to TestFlight ({external}); '
                'inspect App Store Connect.'
            )

        if submit_to_testflight or configured_groups:
            if external not in ASC_EXTERNAL_ACTIONABLE_STATES:
                raise ReleaseError(
                    f'App Store Connect build iOS {version} ({number}) is not ready for TestFlight ({external}); '
                    'inspect App Store Connect.'
                )
            try:
                group_ids = []
                if configured_groups:
                    all_groups = apple.pages(f'/apps/{ASC_APP_ID}/betaGroups?limit=200')
                    external_by_name = {}
                    duplicate_names = set()
                    for group in all_groups:
                        g_attrs = group.get('attributes') or {}
                        if g_attrs.get('isInternalGroup') is not False:
                            continue
                        name = g_attrs.get('name')
                        if name in external_by_name:
                            duplicate_names.add(name)
                        elif isinstance(name, str):
                            external_by_name[name] = group['id']
                    ambiguous = [name for name in configured_groups if name in duplicate_names]
                    if ambiguous:
                        raise ReleaseError(
                            'Multiple external TestFlight groups share a configured name: ' + ', '.join(ambiguous)
                        )
                    missing = [name for name in configured_groups if name not in external_by_name]
                    if missing:
                        raise ReleaseError(
                            'Configured external TestFlight group(s) not found in App Store Connect: ' + ', '.join(missing)
                        )
                    group_ids = [external_by_name[name] for name in configured_groups]
                attached = {
                    group_id
                    for group_id in group_ids
                    if any(
                        item.get('id') == asc_build_id
                        for item in apple.pages(f'/betaGroups/{group_id}/relationships/builds?limit=200')
                    )
                }
                apple.groups = group_ids
                notes = notes_for(bundle, 'testflight')
                asc_build = {
                    'id': asc_build_id,
                    'version': version,
                    'number': number,
                    'beta_detail_id': beta_detail['id'] if beta_detail else None,
                    'external': external,
                    'groups': sorted(attached),
                }
                if submit_to_testflight:
                    apple.submit_beta(asc_build, notes)
                else:
                    apple.set_beta_notes(asc_build, notes)
                    apple.attach_groups(asc_build)
            except ProviderError as error:
                raise ReleaseError(
                    f'App Store Connect TestFlight recovery failed for iOS {version} ({number}): {error}.'
                ) from None

        record(
            env,
            f'App Store Connect processing finished via direct recovery for iOS {version} ({number}). '
            'Upload/submission completed; verify Beta App Review and group availability in App Store Connect separately.',
            {'result': 'uploaded'},
        )
        return

    raise ReleaseError(
        f'Timed out waiting for App Store Connect to process iOS {version} ({number}) after Codemagic '
        f'post-processing {asc_status}; inspect App Store Connect and Apple Developer email before retrying.'
    )


def native_request(env, platform, source, request):
    """Only the launcher ID crosses the dispatch boundary. Read intent from Codemagic."""
    defaults = {'DEFAULT_ENV': 'PRODUCTION'} if platform == 'macos' else INPUTS
    if env.get('GITHUB_EVENT_NAME') != 'repository_dispatch':
        inputs = {key: env.get('NATIVE_' + key) or default for key, default in defaults.items()}
        identity = env['GITHUB_RUN_ID']
    else:
        launcher = build_id(env.get('CODEMAGIC_REQUEST_ID'))
        build = request('GET', 'https://codemagic.io/api/v3/builds/' + launcher,
                        env['CODEMAGIC_API_TOKEN'])['data']
        if (build.get('id') != launcher or build.get('app_id') != APP_ID
                or (build.get('workflow') or {}).get('id') != platform + '-release-request'
                or build.get('branch') != 'main' or build.get('tag')
                or (build.get('commit') or {}).get('hash') != source
                or build.get('status') not in {'building', 'publishing', 'finishing', 'finished'}):
            raise ReleaseError('Codemagic request does not match this main release. No build started.')
        inputs = build.get('build_inputs')
        if not isinstance(inputs, dict) or set(inputs) != set(defaults):
            raise ReleaseError('Incomplete Codemagic release inputs. No build started.')
        # Repeated delivery must follow the same build even across GitHub run IDs.
        identity = 'cm-' + launcher
    for key, choices in {'DEFAULT_ENV': {'PRODUCTION', 'STAGING', 'POC'},
                         'RELEASE_CHANNEL': {'BETA', 'PRODUCTION'},
                         'PUBLISH_TO_GITHUB': {'NO', 'YES'}}.items():
        if key in defaults and inputs[key] not in choices:
            raise ReleaseError('Invalid ' + key + '; no build started.')
    if inputs['DEFAULT_ENV'] != 'PRODUCTION' and inputs.get('RELEASE_CHANNEL') == 'PRODUCTION':
        raise ReleaseError('Production publishing requires the production backend.')
    return inputs, identity


def run_release(env, *, request=request_json, checked_out_sha=None, sleep=time.sleep,
                monotonic=time.monotonic, timeout=4800, notes_generator=None, ledger=None,
                apple_request=None, apple_token_factory=None):
    platform = env.get('RELEASE_PLATFORM', 'ios')
    if platform not in {'ios', 'android'}:
        raise ReleaseError('RELEASE_PLATFORM must be ios or android.')
    for name in ['CODEMAGIC_API_TOKEN', 'GH_TOKEN', 'GITHUB_REPOSITORY', 'GITHUB_RUN_ID',
                 'PROVENANCE_TOKEN', 'PUBLIC_PEOPLE_LIST_POLICY']:
        if not env.get(name):
            raise ReleaseError(f'Missing {name}; configure the GitHub Actions secret/environment before dispatching. No build started.')
    repo = env['GITHUB_REPOSITORY']
    if not re.fullmatch(r'[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+', repo) or not env['GITHUB_RUN_ID'].isdigit():
        raise ReleaseError('Invalid GitHub run identity.')
    workflow = 'ios_testflight_release.yml' if platform == 'ios' else 'android_store_release.yml'
    workflow_ref = repo + '/.github/workflows/' + workflow + '@refs/heads/main'
    if env.get('GITHUB_REF') != 'refs/heads/main' or env.get('GITHUB_WORKFLOW_REF') != workflow_ref:
        raise ReleaseError('Release workflow must run from trusted main.')
    checked_out_sha = checked_out_sha or subprocess.check_output(
        ['git', 'rev-parse', 'HEAD'], text=True).strip()
    if (not sha(checked_out_sha) or checked_out_sha != env.get('GITHUB_SHA')
            or checked_out_sha != env.get('GITHUB_WORKFLOW_SHA')):
        raise ReleaseError('Checked-out script and workflow must be the dispatched main commit.')
    inputs, identity = native_request(env, platform, checked_out_sha, request)
    requested = env.get('SOURCE_SHA', '')
    if requested and not sha(requested):
        raise ReleaseError('source_sha must be a full 40-character lowercase hexadecimal commit SHA.')
    gh_base = 'https://api.github.com/repos/' + repo
    def gh(path):
        return request('GET', gh_base + path, env['GH_TOKEN'])
    current = gh('/git/ref/heads/main').get('object', {}).get('sha')
    source = requested or current
    if not sha(source) or source != current or source != checked_out_sha:
        raise ReleaseError('Release source must equal current main and the dispatched workflow commit; dispatch again from current main.')

    query = urllib.parse.urlencode({'head_sha': source, 'status': 'completed', 'per_page': 100})
    runs = gh('/actions/workflows/mobile_ci.yaml/runs?' + query).get('workflow_runs', [])
    passed = {str(run.get('id')) for run in runs
              if run.get('head_sha') == source
              and (run.get('event') == 'merge_group' or
                   (run.get('event') == 'push' and run.get('head_branch') == 'main'))
              and run.get('status') == 'completed'
              and run.get('conclusion') == 'success'}
    query = urllib.parse.urlencode({'check_name': 'Mobile CI', 'filter': 'latest', 'per_page': 100})
    checks = gh('/commits/' + source + '/check-runs?' + query).get('check_runs', [])
    ci_ok = any(check.get('name') == 'Mobile CI' and check.get('head_sha') == source
                and check.get('status') == 'completed' and check.get('conclusion') == 'success'
                and (check.get('app') or {}).get('slug') == 'github-actions'
                and (check.get('app') or {}).get('id') == 15368
                and any(check.get('details_url', '').startswith(
                    f'https://github.com/{repo}/actions/runs/{run_id}/') for run_id in passed)
                for check in checks)
    if not ci_ok:
        raise ReleaseError('Current main source needs its own successful main push or merge queue Mobile CI workflow and Mobile CI check. No build started.')

    def cm(method, path, payload=None):
        return request(method, 'https://codemagic.io/api/v3' + path, env['CODEMAGIC_API_TOKEN'], payload)

    upload_only_sources = {}
    publishing_configs = {}

    def verified_upload_only(build):
        # Legacy upload-only builds have a null ASC task status even after a
        # successful upload. Verify their exact publishing policy rather than
        # treating null as either completed or pending for every release.
        commit = (build.get('commit') or {}).get('hash')
        workflow_id = (build.get('workflow') or {}).get('id')
        cache_key = (commit, workflow_id)
        if not sha(commit) or 'release_notes' not in build or build['release_notes'] not in (None, []):
            return False
        if cache_key not in upload_only_sources:
            try:
                config = load_ios_publishing_config(gh, commit, workflow_id, publishing_configs)
                upload_only_sources[cache_key] = (
                    config.get('submit_to_testflight') is False
                    and config.get('submit_to_app_store') is False
                    and (config.get('beta_groups') is None or config.get('beta_groups') == [])
                    and not config.get('expire_build_submitted_for_review')
                    and not config.get('cancel_previous_submissions')
                )
            except (APIError, KeyError, TypeError, ValueError, OSError, subprocess.SubprocessError):
                upload_only_sources[cache_key] = False
        return upload_only_sources[cache_key]

    lane = 'ios-testflight' if platform == 'ios' else 'android-store'
    label = f'github:{repo}:{identity}:{lane}:{source}'
    # Scan all statuses: the API's status filter omits some active states.
    cursor = None
    seen_cursors = set()
    matches = []
    blockers = []
    while True:
        query = {'app_id': APP_ID, 'page_size': 100}
        if cursor is not None:
            query['cursor'] = cursor
        page = cm('GET', '/teams/' + TEAM_ID + '/builds?' + urllib.parse.urlencode(query))
        for item in page['data']:
            workflows = {'ios-build', 'ios-scheduled-build'} if platform == 'ios' else {'android-build'}
            if (item.get('workflow') or {}).get('id') not in workflows:
                if label in item.get('labels', []):
                    raise ReleaseError('Matching build label has an unexpected workflow.')
                continue
            # Historical releases may target older commits; validate source only for reuse.
            expected = source if label in item.get('labels', []) else (item.get('commit') or {}).get('hash')
            status, asc, _ = validate_build(item, expected, require_main=label in item.get('labels', []), platform=platform)
            if label in item.get('labels', []):
                matches.append(item)
            elif (status in ACTIVE or (platform == 'ios' and (asc in ASC_PENDING
                  or (status == 'finished' and asc is None and not verified_upload_only(item))))):
                blockers.append(build_id(item['id']))
        cursor = page.get('cursor')
        if cursor is None:
            break
        serialized = json.dumps(cursor, sort_keys=True)
        if serialized in seen_cursors or len(seen_cursors) >= 1000:
            raise ReleaseError('Could not finish Codemagic build pagination; refusing a new submission.')
        seen_cursors.add(serialized)
    if blockers:
        raise ReleaseError('Another native build has active or unverified store processing: ' + ', '.join(blockers))
    if len(matches) > 1:
        raise ReleaseError('Multiple builds match this GitHub run; reconcile in Codemagic before continuing.')
    bundle = None
    if matches:
        selected = build_id(matches[0]['id'])
    else:
        if env.get('GITHUB_RUN_ATTEMPT', '1') != '1':
            raise ReleaseError('Retry has no discoverable matching build; reconcile the previous request in Codemagic before a new dispatch.')
        from release_train.ledger import GhLedgerStore
        from release_train.providers import ProviderError
        from release_train.release_notes import (
            bundle_for_native,
            bundle_from_env,
            ensure_bundle,
        )
        from release_train.setup import configure_build_credentials
        if notes_generator is None:
            notes_generator = ensure_bundle
        ledger = ledger or GhLedgerStore(
            env.get('SHOREBIRD_PROVENANCE_REPOSITORY', 'divinevideo/divine-release-provenance'),
            token=env['PROVENANCE_TOKEN'])
        try:
            generated = notes_generator(platform, source, env=env, ledger=ledger)
            bundle = bundle_for_native(bundle_from_env(
                {"RELEASE_NOTES_BUNDLE": json.dumps(generated, ensure_ascii=False)}, source, platform))
        except ProviderError as error:
            raise ReleaseError(f'Could not prepare release notes: {error}. No build started.') from None
        try:
            configure_build_credentials(cm, env['PROVENANCE_TOKEN'], env['PUBLIC_PEOPLE_LIST_POLICY'])
        except (ProviderError, ReleaseError) as error:
            raise ReleaseError(f'Could not prepare secure build credentials: {error}. No build started.') from None
        payload = {'workflow_id': platform + '-build', 'branch': 'main', 'inputs': inputs,
                   'environment': {'variables': {'RELEASE_EXPECTED_SHA': source,
                                                 'RELEASE_NOTES_BUNDLE': json.dumps(bundle, sort_keys=True, ensure_ascii=False)}}, 'labels': [label]}
        try:
            accepted = cm('POST', '/apps/' + APP_ID + '/builds', payload)
            selected = build_id(accepted.get('data', {}).get('id'))
        except ReleaseError:
            raise ReleaseError('Codemagic submission was not confirmed. Do not retry blindly: reconcile builds with label '
                               + label + ' before dispatching again. The driver did not retry POST.') from None
    url = f'https://codemagic.io/app/{APP_ID}/build/{selected}'
    record(env, f'Codemagic build `{selected}`: {url}\n\nSource: `{source}`',
           {'build_id': selected, 'build_url': url, 'source_sha': source})
    started = monotonic()
    last_state = None
    while monotonic() - started < timeout:
        try:
            build = cm('GET', '/builds/' + selected)['data']
        except APIError as error:
            # Accepted builds can briefly be invisible while Codemagic initializes them.
            if error.status != 404 or monotonic() - started >= 120:
                raise
            sleep(15)
            continue
        status, asc, commit = validate_build(build, source, platform=platform)
        if build['id'] != selected:
            raise ReleaseError('Provider returned a different build id.')
        if (build.get('workflow') or {}).get('id') != platform + '-build':
            raise ReleaseError('Provider returned a different native workflow.')
        actual_inputs = build.get('build_inputs')
        if actual_inputs is not None and any(actual_inputs.get(key) != value for key, value in inputs.items()):
            raise ReleaseError('Codemagic release inputs differ from the requested native release.')
        state = (status, asc, commit)
        if state != last_state:
            record(env, f'Build `{selected}`: {status}; App Store Connect: {asc or "not reported"}; '
                       f'commit: {commit or "not fetched yet"}.')
            last_state = state
        if status in TERMINAL - {'finished'}:
            raise ReleaseError('Codemagic build or App Store Connect publishing failed; inspect the recorded build URL.')
        if status == 'finished':
            if commit != source:
                raise ReleaseError('Finished build has no verified source commit.')
            if platform == 'android':
                if asc in {'failed', 'timeout'}:
                    raise ReleaseError('Codemagic build or App Store Connect publishing failed; inspect the recorded build URL.')
                record(env, 'Android native workflow finished. Verify the observed Play track and review state separately.', {'result': 'built'})
                return selected
            if asc == 'finished':
                record(env, 'App Store Connect processing finished. Upload/submission completed in Codemagic; '
                           'verify Beta App Review and group availability in App Store Connect separately.', {'result': 'uploaded'})
                return selected
            if asc in {'failed', 'timeout'}:
                if not has_asc_credentials(env):
                    raise ReleaseError('Codemagic build or App Store Connect publishing failed; inspect the recorded build URL.')
                from release_train.ledger import GhLedgerStore
                from release_train.providers import ProviderError
                from release_train.release_notes import (
                    bundle_for_native,
                    bundle_from_env,
                    ensure_bundle,
                )
                ledger = ledger or GhLedgerStore(
                    env.get('SHOREBIRD_PROVENANCE_REPOSITORY', 'divinevideo/divine-release-provenance'),
                    token=env['PROVENANCE_TOKEN'])
                try:
                    publishing_config = load_ios_publishing_config(gh, source, 'ios-build', publishing_configs)
                except (APIError, KeyError, TypeError, ValueError, OSError, subprocess.SubprocessError):
                    raise ReleaseError('Could not read iOS publishing configuration for App Store Connect recovery.') from None
                if bundle is None and (publishing_config.get('submit_to_testflight') is True or publishing_config.get('beta_groups')):
                    generator = notes_generator or ensure_bundle
                    try:
                        generated = generator(platform, source, env=env, ledger=ledger)
                        bundle = bundle_for_native(bundle_from_env(
                            {"RELEASE_NOTES_BUNDLE": json.dumps(generated, ensure_ascii=False)}, source, platform))
                    except ProviderError as error:
                        raise ReleaseError(f'Could not prepare release notes for App Store Connect recovery: {error}.') from None
                recover_ios_testflight(
                    env,
                    selected=selected,
                    source=source,
                    asc_status=asc,
                    ledger=ledger,
                    bundle=bundle,
                    publishing_config=publishing_config,
                    started=started,
                    timeout=timeout,
                    monotonic=monotonic,
                    sleep=sleep,
                    apple_request=apple_request,
                    apple_token_factory=apple_token_factory,
                )
                return selected
        elif asc in {'failed', 'timeout'}:
            raise ReleaseError('Codemagic build or App Store Connect publishing failed; inspect the recorded build URL.')
        sleep(15)
    raise ReleaseError('Timed out monitoring Codemagic; the build may still be running. Use the recorded build URL; do not start a duplicate.')


def main():
    try:
        run_release(os.environ)
        return 0
    except ReleaseError as error:
        record(os.environ, 'Release stopped: ' + str(error))
        return 1
    except (KeyError, TypeError, AttributeError, ValueError):
        record(os.environ, 'Release stopped: unexpected API response; inspect the known build/run before retrying.')
        return 1


if __name__ == '__main__':
    sys.exit(main())
