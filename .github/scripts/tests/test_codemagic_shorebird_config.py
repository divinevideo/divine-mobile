import ast
import json
import os
import re
import shutil
import subprocess
import shlex
import tempfile
import textwrap
import unittest
from pathlib import Path


CODEMAGIC_PATH = Path(__file__).resolve().parents[3] / "codemagic.yaml"
MISE_PATH = Path(__file__).resolve().parents[3] / "mobile" / "mise.toml"
MOBILE_CI_PATH = (
    Path(__file__).resolve().parents[3] / ".github" / "workflows" / "mobile_ci.yaml"
)
WORKFLOWS_PATH = Path(__file__).resolve().parents[2] / "workflows"
COORDINATOR_PROBE_WORKFLOW_PATH = WORKFLOWS_PATH / "coordinator_route_probe.yml"
SHOREBIRD_DOC_PATH = (
    Path(__file__).resolve().parents[3] / "mobile" / "docs" / "SHOREBIRD_CODE_PUSH.md"
)
SHOREBIRD_CONFIG_PATH = (
    Path(__file__).resolve().parents[3] / "mobile" / "shorebird.yaml"
)
PROVENANCE_STORE_PATH = (
    Path(__file__).resolve().parents[3]
    / "mobile"
    / "scripts"
    / "shorebird_provenance_store.sh"
)
PATCH_SOURCE_PATH = (
    Path(__file__).resolve().parents[3]
    / "mobile"
    / "scripts"
    / "shorebird_patch_source.rb"
)
APP_GRADLE_PATH = (
    Path(__file__).resolve().parents[3]
    / "mobile"
    / "android"
    / "app"
    / "build.gradle.kts"
)
WEAR_GRADLE_PATH = (
    Path(__file__).resolve().parents[3]
    / "mobile"
    / "android"
    / "wear"
    / "build.gradle.kts"
)
CAPTION_GENERATOR_GRADLE_PATH = (
    Path(__file__).resolve().parents[3]
    / "mobile"
    / "packages"
    / "caption_generator"
    / "android"
    / "build.gradle.kts"
)


class CodemagicShorebirdConfigTest(unittest.TestCase):
    def setUp(self) -> None:
        self.contents = CODEMAGIC_PATH.read_text()
        self.mobile_ci_contents = MOBILE_CI_PATH.read_text()
        self.coordinator_probe_workflow_contents = (
            COORDINATOR_PROBE_WORKFLOW_PATH.read_text()
        )
        self.mise_contents = MISE_PATH.read_text()
        self.shorebird_doc_contents = SHOREBIRD_DOC_PATH.read_text()
        self.shorebird_config_contents = SHOREBIRD_CONFIG_PATH.read_text()
        self.provenance_store_contents = PROVENANCE_STORE_PATH.read_text()
        self.patch_source_contents = PATCH_SOURCE_PATH.read_text()
        self.caption_generator_gradle_contents = CAPTION_GENERATOR_GRADLE_PATH.read_text()

    def test_codemagic_yaml_parses_with_aliases(self) -> None:
        result = subprocess.run(
            [
                "ruby",
                "-e",
                (
                    "require 'yaml'; "
                    "data = YAML.safe_load(File.read(ARGV[0]), aliases: true); "
                    "abort 'missing workflows' unless data.fetch('workflows').is_a?(Hash); "
                    "abort 'missing definitions' unless data.fetch('definitions').is_a?(Hash)"
                ),
                str(CODEMAGIC_PATH),
            ],
            check=False,
            text=True,
            capture_output=True,
        )

        self.assertEqual(result.returncode, 0, result.stderr)

    def test_ios_release_and_simulator_use_sdk_27(self) -> None:
        workflows = self._resolved_config()["workflows"]
        for name in ("ios-build", "ios-scheduled-build", "ios-simulator-build"):
            with self.subTest(workflow=name):
                self.assertEqual("27.2", workflows[name]["environment"]["xcode"])

        native = self.mobile_ci_contents.split("  ios-native-tests:\n", 1)[1]
        self.assertIn("    runs-on: xcode-27\n", native.split("    steps:", 1)[0])

    def test_archive_sdk_guard_accepts_only_the_ios_27_device_sdk(self) -> None:
        build = self._definition_block("build_ios")
        guard = "APP_PATH=" + build.split("        APP_PATH=", 1)[1]
        guard = guard.split("        esac\n", 1)[0] + "        esac\n"
        with tempfile.TemporaryDirectory() as directory:
            # The release runs on macOS; configuration CI runs on Linux, so a
            # stub answers for PlistBuddy and the guard's own case runs as is.
            plist_buddy = Path(directory) / "PlistBuddy"
            plist_buddy.write_text(
                "#!/bin/sh\n"
                '[ "$1" = -c ] && [ "$2" = "Print :DTSDKName" ] || exit 1\n'
                'printf "%s\\n" "$SDK_NAME"\n'
            )
            plist_buddy.chmod(0o755)
            guard = guard.replace("/usr/libexec/PlistBuddy", shlex.quote(str(plist_buddy)))
            for sdk, accepted in (
                ("iphoneos27.2", True),
                ("iphoneos26.5", False),
                ("iphonesimulator27.2", False),
                ("iphoneos270.0", False),
            ):
                with self.subTest(sdk=sdk):
                    result = subprocess.run(
                        ["bash", "-c", "set -euo pipefail\n" + guard],
                        env={"PATH": os.environ["PATH"], "SDK_NAME": sdk},
                        check=False,
                        text=True,
                        capture_output=True,
                    )
                    if accepted:
                        self.assertEqual(0, result.returncode, result.stderr)
                    else:
                        self.assertNotEqual(0, result.returncode)
                        self.assertIn("expected the iOS 27 SDK", result.stderr)

    def test_ios_patch_can_select_the_release_xcode(self) -> None:
        workflow = self._resolved_config()["workflows"]["ios-patch"]
        self.assertEqual("${{ inputs.XCODE_VERSION }}", workflow["environment"]["xcode"])
        self.assertEqual("27.2", workflow["inputs"]["XCODE_VERSION"]["default"])
        emit = self._definition_block("emit_shorebird_provenance")
        verify = self._definition_block("fetch_and_verify_shorebird_provenance")
        self.assertIn("Print :DTXcodeBuild", emit)
        self.assertIn("xcodebuild -version", verify)
        self.assertIn('--xcode-build "$XCODE_BUILD"', emit)
        self.assertIn('--xcode-build "$XCODE_BUILD"', verify)

    def test_ios_e2e_uses_one_simulator_for_boot_install_and_maestro(
        self,
    ) -> None:
        boot = self._definition_block("boot_ios_simulator")
        install = self._definition_block("install_app_ios_simulator")
        maestro = self._definition_block("run_maestro_smoke_tests")

        self.assertIn(
            'echo "MAESTRO_DEVICE_UDID=$DEVICE_UDID" >> "$CM_ENV"',
            boot,
        )
        self.assertIn(
            (
                ': "${MAESTRO_DEVICE_UDID:?The boot step did not export a '
                'simulator UDID}"'
            ),
            install,
        )
        self.assertNotIn("simctl list devices booted", install)
        self.assertIn(
            'simctl install "$MAESTRO_DEVICE_UDID" "$APP_PATH"',
            install,
        )
        self.assertIn(
            'simctl get_app_container "$MAESTRO_DEVICE_UDID" "$BUNDLE_ID"',
            install,
        )
        self.assertIn('if [ -n "${MAESTRO_DEVICE_UDID:-}" ]; then', maestro)
        self.assertIn('set -- --device "$MAESTRO_DEVICE_UDID"', maestro)
        self.assertIn('maestro "$@" test', maestro)
        self.assertIn('process == "Runner"', maestro)
        self.assertIn('subsystem CONTAINS[c] "xctest"', maestro)
        self.assertEqual(maestro.count("--timeout 20m"), 2)
        self.assertIn('kill -0 "$APP_LOG_PID"', maestro)
        self.assertIn('kill -0 "$XCTEST_LOG_PID"', maestro)

        workflow = self._resolved_config()["workflows"]["e2e-smoke-ios"]
        self.assertEqual(
            "co.openvine.app.staging",
            workflow["environment"]["vars"]["BUNDLE_ID"],
        )
        step_names = [step["name"] for step in workflow["scripts"]]
        self.assertLess(
            step_names.index("Boot iOS Simulator"),
            step_names.index("Install app on iOS Simulator"),
        )
        self.assertLess(
            step_names.index("Install app on iOS Simulator"),
            step_names.index("Run Maestro Smoke Tests"),
        )
        self.assertIn(
            "/tmp/maestro-diagnostics/*.log",
            workflow["artifacts"],
        )

    def test_ios_simulator_builds_name_a_simulator(self) -> None:
        # The app embeds a Watch app, and Flutter refuses to build such an app
        # for a simulator without a device id (#12848). Run the real steps
        # with a flutter that refuses the same way.
        workflows = self._resolved_config()["workflows"]
        simulator_build = re.compile(r"flutter build ios(?! --config-only).*--simulator")
        selected = [
            name
            for name, workflow in workflows.items()
            if any(
                simulator_build.search(step.get("script", ""))
                for step in workflow.get("scripts", [])
            )
        ]
        self.assertEqual(["ios-simulator-build", "e2e-smoke-ios"], selected)

        for name in selected:
            with self.subTest(workflow=name), tempfile.TemporaryDirectory() as directory:
                root = Path(directory)
                self._write_ios_simulator_build_stubs(root)
                steps = workflows[name]["scripts"]
                names = [step["name"] for step in steps]
                build = names.index("Build iOS Simulator app")
                env = {
                    "PATH": f"{root}:{os.environ['PATH']}",
                    "CM_ENV": str(root / "cm_env"),
                }
                if "Pick iOS Simulator" in names[:build]:
                    pick = steps[names.index("Pick iOS Simulator")]["script"]
                    self._run_step(pick, root, env)
                    # Codemagic hands CM_ENV lines to the steps that follow.
                    exported = (root / "cm_env").read_text().splitlines()
                    env.update(line.split("=", 1) for line in exported)

                self._run_step(steps[build]["script"], root, env)

                self.assertIn("-d PICKED-UDID", (root / "flutter.args").read_text())
                # Downloaded and run by hand, so it has to open on Intel too.
                # The E2E app only ever runs on the machine that built it.
                self.assertEqual(
                    "NO" if name == "ios-simulator-build" else "unset",
                    (root / "flutter.only_active_arch").read_text(),
                )

    def _run_step(self, script: str, root: Path, env: dict[str, str]) -> None:
        # Codemagic fills in ${{ inputs.NAME }} before the shell sees the step.
        filled = re.sub(r"\$\{\{.*?\}\}", "INPUT", script)
        result = subprocess.run(
            ["bash", "-e", "-c", filled],
            cwd=root,
            env=env,
            check=False,
            text=True,
            capture_output=True,
        )
        self.assertEqual(0, result.returncode, result.stdout + result.stderr)

    def _write_ios_simulator_build_stubs(self, root: Path) -> None:
        devices = {
            "devices": {
                "iOS": [
                    {"name": "iPad mini", "udid": "OTHER-UDID", "isAvailable": True},
                    {"name": "iPhone 17 Pro", "udid": "PICKED-UDID", "isAvailable": True},
                ]
            }
        }
        (root / "devices.json").write_text(json.dumps(devices))
        (root / "scripts").mkdir()
        (root / "scripts" / "check_ios_analytics_product.sh").write_text("exit 0\n")
        stubs = {
            "xcodebuild": "exit 0\n",
            "xcrun": f"cat {shlex.quote(str(root / 'devices.json'))}\n",
            "flutter": (
                'printf "%s" "$*" > flutter.args\n'
                'printf "%s" "${FLUTTER_XCODE_ONLY_ACTIVE_ARCH:-unset}"'
                " > flutter.only_active_arch\n"
                'while [ "$#" -gt 0 ]; do\n'
                '  if [ "$1" = -d ] && [ -n "$2" ]; then exit 0; fi\n'
                "  shift\n"
                "done\n"
                'echo "No simulator device ID has been set." >&2\n'
                "exit 1\n"
            ),
        }
        for name, body in stubs.items():
            (root / name).write_text("#!/bin/sh\n" + body)
            (root / name).chmod(0o755)

    def test_pod_install_only_targets_the_app_workspace(self) -> None:
        pod_install = self._definition_block("pod_install")

        self.assertIn("cd ios && pod install", pod_install)
        self.assertNotIn("--project-directory", pod_install)
        self.assertNotIn("find ", pod_install)

    def test_feed_ttff_workflow_is_selective_and_self_contained(self) -> None:
        workflow = self._resolved_config()["workflows"]["perf-feed-ttff"]
        includes = workflow["when"]["changeset"]["includes"]

        self.assertEqual(20, workflow["max_build_duration"])
        self.assertEqual(["pull_request"], workflow["triggering"]["events"])
        self.assertNotIn("groups", workflow["environment"])
        self.assertIn(
            "mobile/packages/infinite_video_feed/",
            includes,
        )
        self.assertIn("mobile/scripts/ci/serve_ttff_fixtures.py", includes)
        self.assertIn("mobile/assets/seed_media/videos/", includes)
        runner = next(
            step["script"]
            for step in workflow["scripts"]
            if step["name"] == "Run deterministic feed TTFF budget"
        )
        self.assertIn("serve_ttff_fixtures.py", runner)
        self.assertIn("adb reverse tcp:8765 tcp:8765", runner)
        self.assertIn("adb shell input keyevent KEYCODE_WAKEUP", runner)
        self.assertIn("adb shell wm dismiss-keyguard", runner)
        self.assertIn("feed_ttff_test.dart", runner)
        # The frame benchmark is its own lane; see the frame-lane test below.
        self.assertNotIn("feed_frame_test.dart", runner)
        self.assertIn("FIXTURE_PROBE_ATTEMPTS=0", runner)
        self.assertIn('"$FIXTURE_PROBE_ATTEMPTS" -ge 30', runner)
        self.assertIn("within 30 seconds", runner)
        self.assertIn("dumpsys SurfaceFlinger", runner)
        self.assertIn("dumpsys media.codec", runner)
        self.assertIn("test_reports/feed_ttff_emulator.txt", workflow["artifacts"])
        self.assertNotIn("local_stack", runner)
        self.assertNotIn("GHCR", runner)

    def test_feed_frame_workflow_is_selective_and_self_contained(self) -> None:
        workflow = self._resolved_config()["workflows"]["perf-feed-frame"]
        includes = workflow["when"]["changeset"]["includes"]

        self.assertEqual(20, workflow["max_build_duration"])
        self.assertEqual(["pull_request"], workflow["triggering"]["events"])
        self.assertNotIn("groups", workflow["environment"])
        self.assertIn("mobile/integration_test/perf/", includes)
        self.assertIn("mobile/packages/infinite_video_feed/", includes)
        self.assertIn("mobile/scripts/ci/serve_ttff_fixtures.py", includes)
        runner = next(
            step["script"]
            for step in workflow["scripts"]
            if step["name"] == "Run deterministic feed frame timing"
        )
        self.assertIn("serve_ttff_fixtures.py", runner)
        self.assertIn("adb reverse tcp:8765 tcp:8765", runner)
        self.assertIn("adb shell input keyevent KEYCODE_WAKEUP", runner)
        self.assertIn("adb shell wm dismiss-keyguard", runner)
        self.assertIn("feed_frame_test.dart", runner)
        self.assertIn("test_reports/feed_frame.jsonl", runner)
        self.assertIn("FIXTURE_PROBE_ATTEMPTS=0", runner)
        self.assertIn('"$FIXTURE_PROBE_ATTEMPTS" -ge 30', runner)
        self.assertIn("within 30 seconds", runner)
        self.assertIn("dumpsys SurfaceFlinger", runner)
        self.assertIn("dumpsys media.codec", runner)
        self.assertIn("test_reports/feed_frame.jsonl", workflow["artifacts"])
        self.assertIn(
            "test_reports/feed_frame_emulator.txt", workflow["artifacts"]
        )
        self.assertNotIn("feed_ttff_test.dart", runner)
        self.assertNotIn("local_stack", runner)
        self.assertNotIn("GHCR", runner)

    def test_android_emulator_lanes_build_with_the_impeller_opt_out(self) -> None:
        # Debug builds render with Impeller, which kills x86_64 Linux emulators
        # on a software GL stack (flutter/flutter#192736). Every lane that
        # boots one must build with the opt-out read by app/build.gradle.kts.
        self.assertIn(
            'gradleProperty("divineDisableImpeller")', APP_GRADLE_PATH.read_text()
        )
        workflows = self._resolved_config()["workflows"]
        emulator_lanes = [
            name
            for name, workflow in workflows.items()
            if any(
                isinstance(step, dict) and step.get("name") == "Launch Android emulator"
                for step in workflow.get("scripts", [])
            )
        ]
        for expected in ("perf-feed-ttff", "perf-feed-frame", "e2e-smoke-android"):
            self.assertIn(expected, emulator_lanes)
        for name in emulator_lanes:
            with self.subTest(workflow=name):
                variables = workflows[name]["environment"].get("vars", {})
                self.assertEqual(
                    "true",
                    variables.get("ORG_GRADLE_PROJECT_divineDisableImpeller"),
                )

    def test_android_e2e_excludes_unbounded_maestro_artifacts(self) -> None:
        workflow = self._resolved_config()["workflows"]["e2e-smoke-android"]

        self.assertEqual(
            "co.openvine.app.staging",
            workflow["environment"]["vars"]["BUNDLE_ID"],
        )
        self.assertEqual(
            [
                "build/app/outputs/flutter-apk/app-debug.apk",
                "~/.maestro/tests/**/screenshots/**",
                "~/.maestro/tests/**/screen-hierarchy/**",
                "~/.maestro/tests/**/logs/maestro.log",
                "~/.maestro/tests/**/commands.json",
            ],
            workflow["artifacts"],
        )

    def test_android_aab_build_uses_shared_allocator_and_effective_identity(self) -> None:
        config = self._resolved_config()["workflows"]
        for name, platform in (("ios-build", "ios"), ("ios-scheduled-build", "ios"), ("android-build", "android")):
            with self.subTest(workflow=name):
                steps = config[name]["scripts"]
                preflight = next(step["script"] for step in steps if step["name"] == "Preflight " + ("iOS" if platform == "ios" else "Android") + " Shorebird release")
                self.assertIn("python3 scripts/allocate_build_identity.py " + platform, preflight)
                self.assertIn(". build/shorebird/" + platform + "_release.env", preflight)
                self.assertLess(preflight.index("allocate_build_identity.py"), preflight.index("shorebird_release_preflight.rb"))
        apk = self._definition_block("build_apk")
        self.assertIn('--build-name=$SHOREBIRD_BUILD_NAME', apk)
        self.assertIn('--build-number=$PROJECT_BUILD_NUMBER', apk)
        self.assertIn('RELEASE_TRAIN_SCHEDULED', apk)
        publisher = self._definition_block("publish_github_release")
        self.assertIn('--release-env "build/shorebird/${SHOREBIRD_PLATFORM}_release.env"', publisher)
        macos = config['macos-build']['scripts']
        allocate = next(i for i, step in enumerate(macos) if 'allocate_build_identity.py macos' in step['script'])
        build = next(i for i, step in enumerate(macos) if step['name'] == 'Build macOS app')
        self.assertLess(allocate, build)

    def test_android_build_bundles_the_wear_remote_beside_the_phone_bundle(self) -> None:
        workflow = self._resolved_config()["workflows"]["android-build"]
        names = [step["name"] for step in workflow["scripts"]]
        wear = workflow["scripts"][names.index("Build Wear OS AAB")]
        self.assertLess(
            names.index("Build Android AAB (Shorebird release)"),
            names.index("Build Wear OS AAB"),
        )
        # The watch's version code is derived from the build number allocated
        # for the phone, so the watch build must read the same identity, under
        # the property names the watch's Gradle build reads.
        self.assertIn(". build/shorebird/android_release.env", wear["script"])
        self.assertIn('-PdivineBuildName="$SHOREBIRD_BUILD_NAME"', wear["script"])
        self.assertIn('-PdivineBuildNumber="$SHOREBIRD_BUILD_NUMBER"', wear["script"])
        wear_gradle = WEAR_GRADLE_PATH.read_text()
        self.assertIn('gradleProperty("divineBuildName")', wear_gradle)
        self.assertIn('gradleProperty("divineBuildNumber")', wear_gradle)
        # A broken watch build must not hold up the phone release.
        self.assertIs(wear.get("ignore_failure"), True)
        # The guarded Play upload expects exactly one bundle in the phone's
        # output directory; the watch's lands in its own.
        self.assertNotIn("build/app/outputs/bundle", wear["script"])
        self.assertIn(
            "android/wear/build/outputs/bundle/release/*.aab", workflow["artifacts"]
        )

    def test_android_release_uses_explicit_guarded_internal_publisher(self) -> None:
        workflow = self._resolved_config()['workflows']['android-build']
        # The implicit publisher cannot promise ERROR_IF_IN_REVIEW. All manual
        # and scheduled uploads must run through the guarded API client.
        self.assertNotIn('google_play', workflow.get('publishing', {}))
        steps = workflow['scripts']
        publish = next(i for i, step in enumerate(steps) if 'scripts/publish_play_bundle.py' in step['script'])
        provenance = next(i for i, step in enumerate(steps) if step['name'] == 'Record private Shorebird release provenance')
        self.assertGreater(publish, provenance)
        self.assertIn('build/app/outputs/bundle/release/*.aab', workflow['artifacts'])
        self.assertIn('build/shorebird/android_upload.json', workflow['artifacts'])
        provider = (CODEMAGIC_PATH.parent / 'mobile/scripts/release_train/providers.py').read_text()
        self.assertIn('changesInReviewBehavior=ERROR_IF_IN_REVIEW', provider)
        self.assertRegex(provider, r"self\.track\(edit,\s*['\"]internal['\"],\s*number,\s*notes=notes\)")
        self.assertNotIn('CANCEL_IN_REVIEW_AND_SUBMIT', provider)

    def test_android_build_publishes_to_zapstore_after_github_release(self) -> None:
        workflow = self._workflow_block("android-build")
        self.assertIn("- zapstore_credentials", workflow)
        self.assertLess(
            workflow.index("- *publish_github_release"),
            workflow.index("- *publish_zapstore"),
            "Zapstore publishes the release this build just cut, so that "
            "release step has to run first",
        )
        # Zapstore is the Android store; ios-build also publishes a GitHub
        # release but must not publish it to Zapstore.
        self.assertNotIn("- *publish_zapstore", self._workflow_block("ios-build"))

    def test_release_channel_is_explicit_and_defaults_to_beta(self) -> None:
        config = self._resolved_config()
        for name in ('ios-build', 'android-build'):
            channel = config['workflows'][name]['inputs']['RELEASE_CHANNEL']
            self.assertEqual(channel['default'], 'BETA')
            self.assertEqual(channel['options'], ['BETA', 'PRODUCTION'])

    def test_zapstore_publish_only_reuses_publisher_without_building(self) -> None:
        workflows = self._resolved_config()['workflows']
        self.assertIn('zapstore-publish', workflows)
        workflow = workflows['zapstore-publish']
        self.assertEqual(workflow['environment']['groups'],
                         ['github_credentials', 'zapstore_credentials', 'store_release_credentials'])
        self.assertEqual(workflow['triggering']['events'], [])
        self.assertNotIn('publishing', workflow)
        self.assertNotIn('android_signing', workflow['environment'])
        self.assertEqual(len(workflow['scripts']), 4)
        self.assertEqual(workflow['scripts'][2],
                         next(step for step in workflows['android-build']['scripts']
                              if step['name'] == 'Publish to Zapstore'))
        self.assertEqual(workflow['inputs']['PUBLISH_TO_GITHUB']['default'], 'YES')
        self.assertEqual(workflow['inputs']['RELEASE_CHANNEL']['default'], 'PRODUCTION')
        guard = workflow['scripts'][0]['script']
        for branch, allowed in [('main', True), ('feature/test', False), ('', False)]:
            with self.subTest(branch=branch):
                result = subprocess.run(['bash', '-c', guard], capture_output=True,
                                        text=True, env={'CM_BRANCH': branch})
                self.assertEqual(result.returncode == 0, allowed, result.stderr)

    def test_beta_zapstore_step_exits_before_credentials_or_network(self) -> None:
        scripts = self._resolved_config()['workflows']['android-build']['scripts']
        script = next(step['script'] for step in scripts if step['name'] == 'Publish to Zapstore')
        script = script.replace('${{ inputs.PUBLISH_TO_GITHUB }}', 'YES')
        script = script.replace('${{ inputs.RELEASE_CHANNEL }}', 'BETA')
        result = subprocess.run(['bash', '-c', script], capture_output=True, text=True, env={})
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('Skipping Zapstore', result.stdout)

    def test_zapstore_config_restricts_both_fetches_to_exact_release(self) -> None:
        scripts = self._resolved_config()['workflows']['android-build']['scripts']
        script = next(step['script'] for step in scripts if step['name'] == 'Publish to Zapstore')
        preparation = script.split('cd "$CM_BUILD_DIR"', 1)[1].split(
            '"$ZSP_BIN" publish --check', 1)[0]
        inspect = ('ruby -ryaml -rjson -e '
                   + shlex.quote('puts JSON.generate(YAML.safe_load_file(ARGV[0]))')
                   + ' "$ZAPSTORE_CONFIG"')
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'zapstore.yaml').write_text(
                'repository: https://github.com/divinevideo/divine-mobile\n'
                'icon: ./mobile/assets/icon/app_icon.png\n')
            result = subprocess.run(['bash', '-c', 'set -euo pipefail\n'
                                     'cd "$CM_BUILD_DIR"\n' + preparation + inspect],
                                    env={'PATH': os.environ['PATH'],
                                         'CM_BUILD_DIR': directory, 'TAG': '1.0.28'},
                                    capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            config = json.loads(result.stdout)
            self.assertEqual(config['icon'], './mobile/assets/icon/app_icon.png')
            pattern = config['release_filter']
            self.assertIsNotNone(re.search(pattern, '1.0.28'))
            for other in ('1.0.27', '1X0X28', '1.0.280', '1.0.28-beta.production.test'):
                self.assertIsNone(re.search(pattern, other), other)
            self.assertEqual(list(root.iterdir()), [root / 'zapstore.yaml'])

    def test_stable_publish_refuses_non_main_branches(self) -> None:
        scripts = self._resolved_config()['workflows']['ios-build']['scripts']
        original = next(step['script'] for step in scripts if step['name'] == 'Publish to GitHub Release')
        for channel, branch, allowed in [('PRODUCTION', 'main', True),
                                          ('PRODUCTION', 'feature/test', False),
                                          ('PRODUCTION', '', False),
                                          ('BETA', 'feature/test', True)]:
            with self.subTest(channel=channel, branch=branch):
                script = original.replace('${{ inputs.PUBLISH_TO_GITHUB }}', 'YES')
                script = script.replace('${{ inputs.RELEASE_CHANNEL }}', channel)
                script = script.split('python3 scripts/publish_github_release.py', 1)[0]
                result = subprocess.run(['bash', '-c', script], capture_output=True,
                                        text=True, env={'CM_BRANCH': branch})
                self.assertEqual(result.returncode == 0, allowed, result.stderr)

    def test_publish_step_forwards_original_platform_version_record(self) -> None:
        config = self._resolved_config()
        for platform in ('ios', 'android'):
            with self.subTest(platform=platform), tempfile.TemporaryDirectory() as directory:
                root = Path(directory)
                tool = root / 'python3'
                tool.write_text('#!/bin/sh\nprintf \'%s\\n\' "$@" > "$CAPTURE"\n')
                tool.chmod(0o755)
                workflow = config['workflows'][platform + '-build']
                script = next(step['script'] for step in workflow['scripts']
                              if step['name'] == 'Publish to GitHub Release')
                for name, value in dict(PUBLISH_TO_GITHUB='YES', RELEASE_CHANNEL='BETA',
                                        DEFAULT_ENV='PRODUCTION').items():
                    script = script.replace('${{ inputs.' + name + ' }}', value)
                env = dict(PATH=str(root) + ':/usr/bin:/bin', CAPTURE=str(root / 'args'),
                           CM_REPO_SLUG='owner/repo')
                env['SHOREBIRD_PLATFORM'] = platform
                result = subprocess.run(['bash', '-c', script], cwd=root, env=env,
                                        capture_output=True, text=True)
                self.assertEqual(0, result.returncode, result.stderr)
                args = (root / 'args').read_text().splitlines()
                self.assertEqual(args.count('--release-env'), 1)
                self.assertEqual('build/shorebird/' + platform + '_release.env',
                                 args[args.index('--release-env') + 1])
                record = Path('build/shorebird/' + platform + '_release.env')
                self.assertTrue(any(record.match(pattern) for pattern in workflow['artifacts']))

    def test_apk_build_uses_allocated_name_and_existing_direct_build_number(self) -> None:
        scripts = self._resolved_config()['workflows']['android-build']['scripts']
        script = next(step['script'] for step in scripts if step['name'] == 'Build Android APK')
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'build/shorebird').mkdir(parents=True)
            record = root / 'build/shorebird/android_release.env'
            record.write_text('SHOREBIRD_BUILD_NAME=1.2.3\nSHOREBIRD_BUILD_NUMBER=999\n')
            tool = root / 'flutter'
            tool.write_text('#!/bin/sh\nprintf \'%s\\n\' "$@" > "$CAPTURE"\n')
            tool.chmod(0o755)
            env = dict(PATH=str(root) + ':/usr/bin:/bin', CAPTURE=str(root / 'args'),
                       PROJECT_BUILD_NUMBER='855', SHOREBIRD_BUILD_NAME='1.0.28')
            result = subprocess.run(['bash', '-c', script], cwd=root, env=env,
                                    capture_output=True, text=True)
            self.assertEqual(0, result.returncode, result.stderr)
            args = (root / 'args').read_text().splitlines()
            self.assertIn('--build-name=1.2.3', args)
            self.assertIn('--build-number=855', args)
            (root / 'args').unlink()
            record.unlink()
            result = subprocess.run(['bash', '-c', script], cwd=root, env=env,
                                    capture_output=True, text=True)
            self.assertNotEqual(0, result.returncode)
            self.assertFalse((root / 'args').exists())

    def test_zapstore_docs_require_production_and_manual_command_excludes_betas(self) -> None:
        root = CODEMAGIC_PATH.parent
        agents = (root / 'AGENTS.md').read_text()
        section = agents.split('## Zapstore Publishing Notes\n', 1)[1].split('\n## ', 1)[0]
        self.assertIn('RELEASE_CHANNEL=PRODUCTION', section)
        command = re.search(r'`SIGN_WITH=\.\.\. zsp publish ([^`]+)`', section)
        self.assertIsNotNone(command)
        self.assertNotIn('--pre-release', command.group(1))
        self.assertIn('RELEASE_CHANNEL=PRODUCTION', (root / 'README.md').read_text())

    def test_store_candidates_use_beta_and_promote_without_rebuilding(self) -> None:
        workflows = self._resolved_config()['workflows']
        for name in ('ios-build', 'android-build'):
            with self.subTest(workflow=name):
                description = workflows[name]['inputs']['RELEASE_CHANNEL']['description']
                self.assertIn('Use BETA while testing', description)
                self.assertIn('independently of store rollout', description)
                self.assertIn('--promote-from', description)
                self.assertIn('Do not rebuild to promote', description)
        root = CODEMAGIC_PATH.parent
        checklist = (root / 'docs' / 'RELEASE_CHECKLIST.md').read_text()
        self.assertIn('GitHub Production publication does not wait for store review or rollout', checklist)
        self.assertIn('APK publication need not wait for iOS or macOS', checklist)
        self.assertIn('original artifacts without rebuilding', checklist)
        for path in ('AGENTS.md', 'README.md'):
            self.assertIn('manual Zapstore publication', (root / path).read_text())

    def test_zapstore_publish_is_pinned_and_fails_closed(self) -> None:
        definition = self._definition_block("publish_zapstore")
        release = self._definition_block("publish_github_release")

        # Same gate as the GitHub release step: a NO build must not publish,
        # and every command failure has to abort the step.
        self.assertIn(
            'if [ "${{ inputs.PUBLISH_TO_GITHUB }}" != "YES" ]; then', definition
        )
        self.assertIn("set -euo pipefail", definition)

        self.assertIn('python3 scripts/publish_github_release.py', release)
        self.assertIn('--channel "${{ inputs.RELEASE_CHANNEL }}"', release)
        self.assertIn('if [ "${{ inputs.RELEASE_CHANNEL }}" != "PRODUCTION" ]; then', definition)
        self.assertIn('--exclude-drafts --exclude-pre-releases', definition)
        self.assertIn('if [ "$REMOTE_TAG" != "$TAG" ]; then', definition)
        self.assertIn('"$ZSP_BIN" publish --check "$ZAPSTORE_CONFIG"', definition)
        self.assertRegex(
            definition,
            r'"\$ZSP_BIN" publish "\$ZAPSTORE_CONFIG" --quiet --skip-preview\s*\\\s*'
            r'--skip-certificate-linking',
        )
        self.assertNotIn('--pre-release', definition)

        # The release asset name drops the tag's leading "v"; deriving it from
        # ZSP_VERSION stops a version bump from downloading the previous asset
        # (or 404ing) when only one of the two literals is updated. The tag is
        # not a content pin, so the downloaded bytes are verified against
        # GitHub's published asset digest before zsp can run.
        self.assertIn("ZSP_VERSION=v0.4.17", definition)
        self.assertIn('ZSP_ASSET="zsp-${ZSP_VERSION#v}-darwin-arm64"', definition)
        self.assertIn(
            "https://github.com/zapstore/zsp/releases/download/"
            "${ZSP_VERSION}/${ZSP_ASSET}",
            definition,
        )
        self.assertNotRegex(definition, r"zsp-\d+\.\d+\.\d+-darwin-arm64")
        # Pin the exact digest, not just its shape: a version bump that forgets
        # to move ZSP_SHA256 with ZSP_VERSION must fail here, not on the
        # release runner after the APK and GitHub release are already cut.
        self.assertIn(
            "ZSP_SHA256="
            "7846ff44db5cd9e29a35370ad6503c06875f594eacb1ede60bd5685116f4b2d4",
            definition,
        )
        self.assertIn(
            'echo "${ZSP_SHA256}  ${ZSP_BIN}" | shasum -a 256 -c -', definition
        )

        # The nsec reaches zsp through the environment only: never an
        # argument, never echoed, and `set -x` would print it to the log.
        self.assertEqual(1, definition.count("ZAPSTORE_NSEC"))
        self.assertIn('SIGN_WITH="$ZAPSTORE_NSEC"', definition)
        self.assertNotIn("set -x", definition)

    def test_supporters_defines_are_not_passed_by_the_build(self) -> None:
        """The supporter client is configured in the app, not by the build.

        `supporterApiBaseUrl` carries a compiled default, so no workflow needs
        to pass it. Passing it back is actively harmful: both
        `--dart-define=SUPPORTERS_API_BASE_URL=$SUPPORTERS_API_BASE_URL` and the
        Shorebird `ENV.fetch(name, '')` path substitute an *empty string* when
        the variable is unset, and an empty base URL disables the supporter
        client entirely — the settings tile disappears and the route redirects,
        which looks exactly like the feature was never built.
        """
        self.assertNotIn("SUPPORTERS_API_BASE_URL", self.contents)
        self.assertNotIn("FF_DIVINE_SUPPORTERS", self.contents)
        self.assertNotIn("optional_names", self.contents)

    def test_store_gate_probes_only_the_selected_environment(self) -> None:
        self.assertRegex(
            self.contents,
            r'(?s)&check_coordinator_route.*?DEFAULT_ENV="\$\{\{ inputs\.DEFAULT_ENV \}\}"'
            r"\s+\\\n\s+\./scripts/check_coordinator_route_serving\.sh",
        )
        for workflow in ("ios-build", "android-build"):
            self.assertIn(
                "- *check_coordinator_route",
                self._workflow_block(workflow),
            )

    def test_scheduled_probe_maintains_one_incident_issue(self) -> None:
        workflow = self.coordinator_probe_workflow_contents
        self.assertIn("issues: write", workflow)
        self.assertIn("group: coordinator-route-probe", workflow)
        self.assertIn("cancel-in-progress: false", workflow)
        self.assertIn(
            "github.ref_name == github.event.repository.default_branch",
            workflow,
        )
        self.assertIn("coordinator-route-probe-incident", workflow)
        self.assertIn("state: 'all'", workflow)
        self.assertIn("state: 'open'", workflow)
        self.assertIn("state: 'closed'", workflow)
        self.assertEqual(1, workflow.count("github.rest.issues.create({"))

    def test_runtime_track_selection_disables_native_auto_update(self) -> None:
        self.assertRegex(
            self.shorebird_config_contents,
            r"(?m)^auto_update:\s*false\s*$",
        )

    def test_shorebird_required_defines_reject_empty_values(self) -> None:
        self.assertIn(
            "required_names.reject { |name| ENV.key?(name) && !ENV.fetch(name).empty? }",
            self.contents,
        )

    def test_shorebird_install_reuses_only_the_expected_cached_version(self) -> None:
        self.assertIn('EXPECTED_SHOREBIRD_VERSION="Shorebird 1.6.159"', self.contents)
        self.assertIn(
            'EXPECTED_SHOREBIRD_REVISION="4a9958649e6c997fdfe07ac296de44894446beb8"',
            self.contents,
        )
        self.assertIn('if [ -x "$SHOREBIRD_BIN" ]; then', self.contents)
        self.assertIn('git -C "$HOME/.shorebird" rev-parse HEAD', self.contents)
        self.assertRegex(
            self.contents,
            r"(?s)&shorebird_install.*?script: \|\n\s+set -euo pipefail\n",
        )

    def test_patch_toolchains_follow_the_selected_release(self) -> None:
        workflows = self._resolved_config()["workflows"]
        pins = {
            "3.50.3": ("Shorebird 1.6.159", "4a9958649e6c997fdfe07ac296de44894446beb8"),
            "3.47.9": ("Shorebird 1.6.138", "86b9685a87ba8945ddca2d1dfcd20b6828233f59"),
        }
        for platform in ("ios", "android"):
            release = workflows[f"{platform}-build"]["environment"]
            self.assertEqual("3.50.3", release["flutter"])
            self.assertEqual("3.50.3", release["vars"]["FLUTTER_VERSION"])
            patch = workflows[f"{platform}-patch"]
            choice = patch["inputs"]["PATCH_FLUTTER_VERSION"]
            self.assertEqual("choice", choice["type"])
            self.assertEqual(release["flutter"], choice["default"])
            self.assertCountEqual(pins, choice["options"])
            for value in (patch["environment"]["flutter"],
                          patch["environment"]["vars"]["FLUTTER_VERSION"]):
                self.assertEqual("${{ inputs.PATCH_FLUTTER_VERSION }}", value)

            steps = {step["name"]: step["script"] for step in patch["scripts"]}
            verify = steps["Verify private Shorebird release provenance"]
            self.assertIn('--flutter-version "$FLUTTER_VERSION"', verify)
            self.assertIn('--shorebird-cli-version "$SHOREBIRD_CLI_VERSION"', verify)
            self.assertIn('--shorebird-cli-revision "$SHOREBIRD_REVISION"', verify)
            # Exercise only pin selection. Never run the installer or fetch a CLI.
            installer = steps["Install Shorebird"]
            select, separator, _ = installer.partition('SHOREBIRD_VERSION_OUTPUT=""')
            self.assertTrue(separator)
            select += 'echo "$EXPECTED_SHOREBIRD_VERSION $EXPECTED_SHOREBIRD_REVISION"'
            for version in (*pins, "unsupported"):
                with self.subTest(platform=platform, flutter=version):
                    result = subprocess.run(
                        ["bash", "-c", select],
                        env={"HOME": "/unused", "FLUTTER_VERSION": version},
                        text=True, capture_output=True,
                    )
                    if version in pins:
                        self.assertEqual(0, result.returncode, result.stderr)
                        self.assertEqual(" ".join(pins[version]), result.stdout.strip())
                    else:
                        self.assertNotEqual(0, result.returncode)

    def test_patch_confirmation_refuses_unknown_toolchains_before_install(self) -> None:
        workflows = self._resolved_config()["workflows"]
        for platform in ("ios", "android"):
            first, installer, *_ = workflows[f"{platform}-patch"]["scripts"]
            self.assertEqual("Confirm patch to production", first["name"])
            self.assertEqual("Install Shorebird", installer["name"])
            script = first["script"].replace("${{ inputs.CONFIRM_PATCH }}", "YES")
            script = script.replace("${{ inputs.RELEASE_VERSION }}", "1.2.3+456")
            script = script.replace("${{ inputs.DEFAULT_ENV }}", "PRODUCTION")
            for version in ("3.47.9", "3.50.3", ""):
                with self.subTest(platform=platform, flutter=version):
                    result = subprocess.run(
                        ["bash", "-c", script],
                        env={"PATH": os.environ["PATH"], "FLUTTER_VERSION": version},
                        text=True, capture_output=True,
                    )
                    if version in ("3.47.9", "3.50.3"):
                        self.assertEqual(0, result.returncode, result.stderr)
                    else:
                        self.assertNotEqual(0, result.returncode)
                        self.assertIn("Unsupported patch toolchain", result.stderr)

    def test_shorebird_cli_install_is_pinned_to_a_full_commit(self) -> None:
        self.assertRegex(
            self.contents,
            r'EXPECTED_SHOREBIRD_REVISION="[0-9a-f]{40}"',
        )
        self.assertIn('checkout --quiet --detach FETCH_HEAD', self.contents)
        self.assertNotIn("raw.githubusercontent.com/shorebirdtech/install", self.contents)
        self.assertNotRegex(self.contents, r"git clone .* (?:stable|v[0-9])")

    def test_ios_spm_floor_uses_the_shared_version_aware_repair(self) -> None:
        definition = self._definition_block("prepare_ios_spm_packages")

        self.assertIn("ruby scripts/ensure_ios_swift_package_floor.rb", definition)
        self.assertIn("FlutterGeneratedPluginSwiftPackage/Package.swift", definition)
        self.assertIn("FlutterFramework/Package.swift", definition)
        self.assertNotIn('.gsub(\'.iOS("13.0")\'', definition)

    def test_shorebird_release_commands_are_signed_and_preflighted(self) -> None:
        self.assertIn("*preflight_shorebird_ios_release", self.contents)
        self.assertIn("*preflight_shorebird_android_release", self.contents)
        collector = (CODEMAGIC_PATH.parent / 'mobile/scripts/allocate_build_identity.py').read_text()
        expected_command = ast.dump(ast.parse("['shorebird', 'releases', 'list', '--platform=' + platform, '--json']", mode='eval').body)
        self.assertTrue(any(ast.dump(node) == expected_command for node in ast.walk(ast.parse(collector))))
        self.assertEqual(2, self.contents.count("shorebird_release_preflight.rb"))
        self.assertNotIn("shorebird releases info", self.contents)
        self.assertIn("--build-name=$BUILD_NAME", self.contents)
        commands = self._shorebird_release_commands()
        self.assertEqual(2, len(commands))
        for command in commands:
            self.assertIn("--public-key-path=build/shorebird/patch_public_key.pem", command)

    def test_ios_release_rejects_closed_app_store_version_before_shorebird(self) -> None:
        workflow = self._workflow_block("ios-build")
        self.assertIn(
            "app-store-connect apps app-store-versions",
            self.contents,
        )
        self.assertIn("--platform IOS --json", self.contents)
        self.assertNotIn(
            "app-store-connect get-latest-app-store-build-number",
            self.contents,
        )
        self.assertEqual(1, self.contents.count("ios_store_version_preflight.rb"))
        self.assertLess(
            workflow.index("- *preflight_shorebird_ios_release"),
            workflow.index("- *build_ios"),
        )

    def test_flutter_pins_match_current_shorebird_engine(self) -> None:
        mise_version = re.search(r'^flutter = "([^"]+)"$', self.mise_contents, re.MULTILINE)
        self.assertIsNotNone(mise_version)
        expected = mise_version.group(1)

        mobile_ci_versions = set(
            re.findall(r'flutter-version: "([^"]+)"', self.mobile_ci_contents)
        )
        workflows = self._resolved_config()["workflows"]
        build_environments = [
            workflow.get("environment", {})
            for name, workflow in workflows.items()
            if name not in ("ios-patch", "android-patch")
        ]
        codemagic_flutter_versions = {
            environment["flutter"] for environment in build_environments
            if "flutter" in environment
        }
        shorebird_release_versions = {
            workflows[f"{platform}-build"]["environment"]["vars"]["FLUTTER_VERSION"]
            for platform in ("ios", "android")
        }

        self.assertEqual({expected}, mobile_ci_versions)
        self.assertEqual({expected}, codemagic_flutter_versions)
        self.assertEqual({expected}, shorebird_release_versions)
        stale_workflows = []
        for workflow in WORKFLOWS_PATH.glob("*.y*ml"):
            workflow_contents = workflow.read_text()
            uses_flutter = re.search(
                r"flutter_package\.yml|subosito/flutter-action|"
                r"\bflutter\s+(?:analyze|build|drive|pub|test)\b",
                workflow_contents,
            )
            if uses_flutter is None:
                continue
            versions = re.findall(
                r"flutter(?:-|_)version:\s*[\"']?([^\"'\s]+)",
                workflow_contents,
            )
            if set(versions) != {expected}:
                stale_workflows.append(workflow.name)
        self.assertEqual([], stale_workflows)

    def test_signed_patch_requires_a_clean_asset_preview_on_current_sdk(self) -> None:
        workflows = self._resolved_config()["workflows"]
        helper = "shorebird_dart_only_patch.rb"
        for platform in ("ios", "android"):
            steps = {s["name"]: s["script"] for s in workflows[f"{platform}-patch"]["scripts"]}
            checkout = steps["Verify patch source"]
            self.assertLess(
                checkout.index(f"cp scripts/{helper} build/shorebird/{helper}"),
                checkout.index("git checkout --detach"),
            )
            step = next(s for s in steps.values() if f"shorebird patch {platform} " in s)
            # Exercise the actual command with a recording CLI, never Shorebird.
            command = step[step.index(f"ruby build/shorebird/{helper}"):]
            command = command.replace("${{ inputs.RELEASE_VERSION }}", "1.2.3+456")
            with tempfile.TemporaryDirectory() as tmp:
                root = Path(tmp)
                target = root / "build" / "shorebird" / helper
                target.parent.mkdir(parents=True)
                shutil.copy(SHOREBIRD_CONFIG_PATH.parent / "scripts" / helper, target)
                config = re.sub(r"(?m)^app_id:.*$", "app_id: fixture", SHOREBIRD_CONFIG_PATH.read_text())
                (root / "shorebird.yaml").write_text(config)
                cli = root / "shorebird"
                cli.write_text(
                    '#!/bin/sh\necho "$*" >> calls\n'
                    'case " $* " in *" --dry-run "*) echo "$PREVIEW"; exit "$PREVIEW_EXIT";; esac\n'
                )
                cli.chmod(0o755)
                clean = {"dry_run": True, "app_id": "fixture", "platform": platform,
                         "release_version": "1.2.3+456", "release_id": 1,
                         "link_percentage": None}
                calls = root / "calls"

                def run(version, report, *, preview_exit=0, raw=None, script=command):
                    calls.write_text("")
                    return subprocess.run(
                        ["bash", "-c", script], cwd=root, text=True, capture_output=True,
                        env={"PATH": f"{root}:{os.environ['PATH']}", "FLUTTER_VERSION": version,
                             "SHOREBIRD_PLATFORM": platform, "PREVIEW_EXIT": str(preview_exit),
                             "PREVIEW": json.dumps(report) if raw is None else raw},
                    )

                for change in (
                    {"ignored_assets": [{"key": "fonts/icons.ttf", "size": 1248}]},
                    {"assets": [{"key": "empty", "size": 0}], "asset_count": 1},
                    {"skipped_native_files": ["native"]}, {"release_version": "1.2.3+999"},
                    {"app_id": "different"}, {"platform": "other"}, {"dry_run": False},
                    {"unrecognized_preview_field": True},
                ):
                    with self.subTest(platform=platform, change=change):
                        result = run("3.50.3", {"status": "success", "data": {**clean, **change}})
                        self.assertNotEqual(0, result.returncode)
                        self.assertEqual(1, len(calls.read_text().splitlines()))
                        self.assertIn("--dry-run --json", calls.read_text())

                success = {"status": "success", "data": clean}
                for name, kwargs in (
                    ("failed preview", {"report": success, "preview_exit": 1}),
                    ("error status", {"report": {"status": "error", "data": clean}}),
                    ("invalid JSON", {"report": None, "raw": "not json"}),
                ):
                    with self.subTest(platform=platform, refused=name):
                        self.assertNotEqual(0, run("3.50.3", **kwargs).returncode)
                        self.assertEqual(1, len(calls.read_text().splitlines()))
                for track in ("", "--track=stable", "--track=staging --track=stable",
                              "--track=staging --track stable"):
                    with self.subTest(platform=platform, track=track):
                        script = command.replace("--track=staging", track)
                        self.assertNotEqual(0, run("3.50.3", success, script=script).returncode)
                        self.assertNotEqual(0, run("3.47.9", success, script=script).returncode)
                        self.assertEqual("", calls.read_text())

                result = run("3.50.3", success)
                self.assertEqual(0, result.returncode, result.stderr)
                preview, publish = calls.read_text().splitlines()
                self.assertEqual(publish + " --dry-run --json", preview)
                self.assertIn("--track=staging", publish)
                self.assertIn("--private-key-path=", publish)
                (root / "shorebird.yaml").write_text("app_id: fixture\n")
                self.assertNotEqual(0, run("3.50.3", {}).returncode)
                self.assertEqual("", calls.read_text())
                legacy = run("3.47.9", {})
                self.assertEqual(0, legacy.returncode, legacy.stderr)
                self.assertEqual([publish], calls.read_text().splitlines())

    def test_shorebird_patch_commands_publish_to_staging_and_are_signed(self) -> None:
        self.assertIn(
            "shorebird patch android --release-version=${{ inputs.RELEASE_VERSION }} --track=staging",
            self.contents,
        )
        self.assertIn(
            "shorebird patch ios --release-version=${{ inputs.RELEASE_VERSION }} --track=staging",
            self.contents,
        )
        self.assertNotIn("--track=stable", self.contents)
        # Per command, not whole-file: the release commands also carry these
        # flags, so a substring search over the file passes even when a patch
        # command is missing one. Shipping only --private-key-path is what
        # made every patch build die with "Both public and private keys must
        # be provided."
        commands = self._shorebird_patch_commands()
        self.assertEqual(2, len(commands))
        for command in commands:
            self.assertIn("--public-key-path=build/shorebird/patch_public_key.pem", command)
            self.assertIn("--private-key-path=build/shorebird/patch_private_key.pem", command)

    def test_patch_workflows_materialize_both_signing_keys(self) -> None:
        # A key path on the command line is inert unless some step wrote the
        # file it names.
        for workflow in ("ios-patch", "android-patch"):
            block = self._workflow_block(workflow)
            self.assertIn("*write_shorebird_public_key", block)
            self.assertIn("*write_shorebird_private_key", block)

    def test_shorebird_patch_workflows_use_private_provenance(self) -> None:
        self.assertIn('if [ "$CM_BRANCH" != "main" ]; then', self.contents)
        self.assertIn("PATCH_BRANCH:", self._workflow_block("ios-patch"))
        self.assertIn("PATCH_BRANCH:", self._workflow_block("android-patch"))
        self.assertIn("shorebird-patch/ios/<RELEASE_VERSION>", self.contents)
        self.assertIn("shorebird-patch/android/<RELEASE_VERSION>", self.contents)
        self.assertIn("RELEASE_COMMIT:", self.contents)
        self.assertIn("*fetch_and_verify_shorebird_provenance", self.contents)
        self.assertIn("shorebird_provenance_store.sh fetch", self.contents)
        self.assertIn("shorebird_provenance.rb verify", self.contents)
        self.assertIn("cp scripts/shorebird_patch_source.rb", self.contents)
        self.assertIn("--identity-only", self.contents)
        self.assertIn('git checkout --detach "refs/remotes/origin/${{ inputs.PATCH_BRANCH }}"', self.contents)
        self.assertIn("*prepare_patch_source", self.contents)

    def test_shorebird_policy_defines_follow_authenticated_release_shape(self) -> None:
        baseline = self._definition_block("write_shorebird_dart_defines")
        policy = self._definition_block("write_shorebird_people_list_defines")
        self.assertNotIn("write_public_people_list_defines.py", baseline)
        self.assertIn("write_public_people_list_defines.py", policy)
        patch = self._definition_block("fetch_and_verify_shorebird_provenance")
        self.assertIn("set -euo pipefail", patch)
        self.assertLess(patch.index("shorebird_provenance_store.sh fetch"), patch.index("policy-required"))
        self.assertLess(patch.index("policy-required"), patch.index("write_public_people_list_defines.py"))
        self.assertLess(patch.index("write_public_people_list_defines.py"), patch.index("shorebird_provenance.rb verify"))
        self.assertIn('if [ "$PUBLIC_PEOPLE_LIST_POLICY_REQUIRED" = "true" ]; then', patch)
        self.assertIn('elif [ "$PUBLIC_PEOPLE_LIST_POLICY_REQUIRED" != "false" ]; then', patch)

        for workflow_name in ("ios-build", "android-build"):
            workflow = self._workflow_block(workflow_name)
            self.assertLess(workflow.index("- *write_shorebird_dart_defines"), workflow.index("- *write_shorebird_people_list_defines"))
            build_step = "- *build_ios" if workflow_name == "ios-build" else "- *build_aab"
            self.assertLess(workflow.index("- *write_shorebird_people_list_defines"), workflow.index(build_step))
        for workflow_name in ("ios-patch", "android-patch"):
            workflow = self._workflow_block(workflow_name)
            self.assertNotIn("- *write_shorebird_people_list_defines", workflow)
            self.assertLess(workflow.index("- *write_shorebird_dart_defines"), workflow.index("- *fetch_and_verify_shorebird_provenance"))
            self.assertLess(workflow.index("- *fetch_and_verify_shorebird_provenance"), workflow.index("- *prepare_patch_source"))

    def test_configured_rooms_compile_contract_precedes_shard_file_removal(self) -> None:
        start = self.mobile_ci_contents.index("- name: Verify configured public Rooms entry")
        end = self.mobile_ci_contents.index("- name:", start + 1)
        contract = self.mobile_ci_contents[start:end]
        self.assertIn("matrix.shard == 0", contract)
        self.assertIn("--dart-define=CONCORD_INVITE_URL=https://synthetic.divine.video/", contract)
        self.assertIn("--dart-define=FF_CONCORD_CHAT=false", contract)
        self.assertIn("test/services/build_config_test.dart", contract)
        self.assertIn("test/router/chat_routes_test.dart", contract)
        self.assertIn("test/screens/inbox/messages/messages_home_page_test.dart", contract)
        self.assertIn("test/features/chat/concord_session_test.dart", contract)
        self.assertLess(start, self.mobile_ci_contents.index("- name: 🔪 Reduce test/"))

    def test_store_and_beta_release_scripts_forward_optional_invite_privately(self) -> None:
        workflows = self._resolved_config()["workflows"]
        required = ["ZENDESK_APP_ID", "ZENDESK_CLIENT_ID", "ZENDESK_URL",
                    "PROOFMODE_SIGNING_SERVER_ENDPOINT", "PROOFMODE_SIGNING_SERVER_TOKEN"]
        helper = CODEMAGIC_PATH.parent / "mobile/scripts/write_concord_release_defines.rb"
        for name in ("ios-build", "android-build"):
            for channel in ("BETA", "PRODUCTION"):
                for invite in (None, json.loads((CODEMAGIC_PATH.parent / "mobile/packages/concord_protocol/test/fixtures/community-interop.json").read_text())["inviteUrl"]):
                    with self.subTest(workflow=name, channel=channel, configured=invite is not None):
                        scripts = [step["script"] for step in workflows[name]["scripts"]
                                   if step["name"] in ("Write Shorebird dart-defines",
                                        "Write optional public community configuration")]
                        self.assertEqual(2, len(scripts))
                        script = "\n".join(scripts).replace("${{ inputs.DEFAULT_ENV }}", "PRODUCTION")
                        script = script.replace("ruby scripts/write_concord_release_defines.rb",
                                                "ruby " + shlex.quote(str(helper)))
                        environment = {"PATH": os.environ["PATH"], **{key: "synthetic-required-value" for key in required}}
                        environment["RELEASE_CHANNEL"] = channel
                        if invite is not None:
                            environment["CONCORD_INVITE_URL"] = invite
                            environment["CONCORD_RELAY_URL"] = "wss://synthetic.divine.video/relay"
                        with tempfile.TemporaryDirectory() as directory:
                            result = subprocess.run(["bash", "-c", "set -euo pipefail\n" + script],
                                cwd=directory, env=environment, text=True, capture_output=True, check=False)
                            self.assertEqual(0, result.returncode, result.stderr)
                            output = Path(directory) / "build/shorebird/dart_defines.json"
                            actual = json.loads(output.read_text())
                            self.assertEqual("PRODUCTION", actual["DEFAULT_ENV"])
                            self.assertEqual(set(required), set(actual) - {"DEFAULT_ENV", "CONCORD_INVITE_URL", "CONCORD_RELAY_URL"})
                            self.assertEqual(invite, actual.get("CONCORD_INVITE_URL"))
                            self.assertEqual("wss://synthetic.divine.video/relay" if invite else None, actual.get("CONCORD_RELAY_URL"))
                            self.assertEqual(0o600, output.stat().st_mode & 0o777)
                            self.assertNotIn("synthetic", result.stdout + result.stderr)

    def test_patch_validator_resolves_packages_outside_the_checkout(self) -> None:
        workflows = self._resolved_config()["workflows"]
        mobile = CODEMAGIC_PATH.parent / "mobile"
        invite = json.loads((mobile / "packages/concord_protocol/test/fixtures/community-interop.json").read_text())["inviteUrl"]
        for name in ("ios-patch", "android-patch"):
            with self.subTest(workflow=name), tempfile.TemporaryDirectory() as directory:
                root = Path(directory)
                (root / "scripts").mkdir()
                (root / "bin").mkdir()
                shutil.copy(mobile / "scripts/write_concord_release_defines.rb", root / "scripts")
                (root / "pubspec.lock").write_text("current")
                # The older SDK rewrites the current lock during resolution.
                (root / "bin/flutter").write_text(
                    '#!/bin/sh\n[ "$*" = "pub get" ] || exit 1\n'
                    'echo legacy > pubspec.lock\nmkdir -p .dart_tool\n'
                    'echo "{}" > .dart_tool/package_config.json\n'
                )
                (root / "bin/dart").write_text('#!/bin/sh\nmap=${1#--packages=}\ntest -f "$map"\n')
                for tool in ("flutter", "dart"):
                    (root / "bin" / tool).chmod(0o755)
                git_env = {"PATH": os.environ["PATH"], "GIT_CONFIG_GLOBAL": os.devnull,
                           "GIT_CONFIG_NOSYSTEM": "1"}
                for args in (["init", "-q"], ["add", "scripts", "pubspec.lock"],
                             ["-c", "user.name=fixture", "-c", "user.email=fixture@example.test",
                              "commit", "-qm", "fixture"]):
                    subprocess.run(["git", *args], cwd=root, env=git_env, check=True)
                output = root / "build/shorebird/dart_defines.json"
                output.parent.mkdir(parents=True)
                output.write_text('{"DEFAULT_ENV":"PRODUCTION"}')
                env = {**git_env, "PATH": str(root / "bin") + os.pathsep + os.environ["PATH"],
                       "CONCORD_INVITE_URL": invite,
                       "CONCORD_RELAY_URL": "wss://synthetic.divine.video/relay",
                       "CONCORD_INVITE_REQUIRED": "true"}
                steps = {step["name"]: step["script"] for step in workflows[name]["scripts"]}
                names = list(steps)
                self.assertGreater(names.index("Get Flutter dependencies"),
                                   names.index("Verify patch source"))
                self.assertEqual("flutter pub get --enforce-lockfile",
                                 steps["Get Flutter dependencies"].strip())
                verify = steps["Verify private Shorebird release provenance"]
                start = verify.index('if [ "$CONCORD_INVITE_REQUIRED"')
                end = verify.index('\nfi', start) + len('\nfi')
                command = ["bash", "-c", "set -euo pipefail\n" + verify[start:end]]
                result = subprocess.run(
                    command,
                    cwd=root, env=env, text=True, capture_output=True,
                )
                self.assertEqual(0, result.returncode, result.stderr)
                self.assertEqual(invite, json.loads(output.read_text())["CONCORD_INVITE_URL"])
                self.assertEqual("current", (root / "pubspec.lock").read_text())
                self.assertFalse((root / ".dart_tool").exists())

                # A prepared checkout should validate without network access.
                (root / ".dart_tool").mkdir()
                (root / ".dart_tool/package_config.json").write_text("{}")
                (root / "bin/flutter").write_text("#!/bin/sh\nexit 1\n")
                output.write_text('{"DEFAULT_ENV":"PRODUCTION"}')
                result = subprocess.run(
                    command,
                    cwd=root, env=env, text=True, capture_output=True,
                )
                self.assertEqual(0, result.returncode, result.stderr)
                self.assertEqual(invite, json.loads(output.read_text())["CONCORD_INVITE_URL"])

    def test_concord_release_and_patch_defines_follow_original_release_shape(self) -> None:
        base = self._definition_block("write_shorebird_dart_defines")
        self.assertNotIn("CONCORD_INVITE_URL", base)
        release = self._definition_block("write_shorebird_concord_defines")
        self.assertIn("ruby scripts/write_concord_release_defines.rb", release)
        self.assertIn("--output build/shorebird/dart_defines.json", release)
        patch = self._definition_block("fetch_and_verify_shorebird_provenance")
        self.assertLess(patch.index("shorebird_provenance_store.sh fetch"), patch.index("concord-required"))
        self.assertLess(patch.index("concord-required"), patch.index("write_concord_release_defines.rb"))
        self.assertLess(patch.index("write_concord_release_defines.rb"), patch.index("shorebird_provenance.rb verify"))
        self.assertIn('--required', patch)
        for name, build in [("ios-build", "build_ios"), ("android-build", "build_aab")]:
            workflow = self._workflow_block(name)
            self.assertLess(workflow.index("*write_shorebird_dart_defines"), workflow.index("*write_shorebird_concord_defines"))
            self.assertLess(workflow.index("*write_shorebird_concord_defines"), workflow.index("*" + build))
            self.assertLess(workflow.index("*" + build), workflow.index("*emit_shorebird_provenance"))
        for name in ("ios-patch", "android-patch"):
            self.assertNotIn("*write_shorebird_concord_defines", self._workflow_block(name))
        macos = self._definition_block("build_macos")
        self.assertIn("ruby scripts/write_concord_release_defines.rb", macos)
        self.assertIn("--output build/public_people_list_defines.json", macos)

    def test_prepare_patch_source_fails_closed(self) -> None:
        # Codemagic does not abort a multi-line script when a command fails, so
        # the step must set -e: a rejected identity check or a failed
        # fetch/checkout must never leave the build validating and patching the
        # main checkout it started on.
        start = self.contents.index("- &prepare_patch_source")
        end = self.contents.index("- &", start + 1)
        step = self.contents[start:end]
        self.assertIn("script: |\n        set -euo pipefail\n", step)

    def test_prepare_patch_source_fetches_main_ref_deterministically(self) -> None:
        # The validator rejects patch sources that contain commits already on
        # main; that check needs refs/remotes/origin/main to exist at
        # validation time, so the step fetches it explicitly rather than
        # relying on the provenance step's opportunistic ref update.
        start = self.contents.index("- &prepare_patch_source")
        end = self.contents.index("- &", start + 1)
        step = self.contents[start:end]
        self.assertIn('"refs/heads/main:refs/remotes/origin/main"', step)

    def test_shorebird_workflows_define_every_variable_their_scripts_read(self) -> None:
        resolved = self._resolved_config()

        for name in (
            "ios-build",
            "android-build",
            "ios-patch",
            "android-patch",
            "release-identity-bootstrap",
        ):
            workflow = resolved["workflows"][name]
            declared = set(workflow["environment"].get("vars") or {})
            scripts = "\n".join(
                step.get("script", "") for step in workflow["scripts"] if isinstance(step, dict)
            )
            # Every provenance step runs under `set -u`, so a workflow-local
            # variable its scripts read but never declare aborts the build.
            for variable in ("FLUTTER_VERSION", "SHOREBIRD_PLATFORM"):
                if re.search(rf"\${{?{variable}}}?\b", scripts):
                    self.assertIn(variable, declared, f"{name} reads ${variable} without declaring it")

    def _bootstrap_script(self) -> str:
        workflow = self._resolved_config()["workflows"]["release-identity-bootstrap"]
        return "\n".join(
            step.get("script", "") for step in workflow["scripts"] if isinstance(step, dict)
        )

    def test_bootstrap_workflow_is_manual_and_defaults_to_dry_run(self) -> None:
        workflow = self._resolved_config()["workflows"]["release-identity-bootstrap"]

        self.assertEqual(workflow["instance_type"], "mac_mini_m2")
        self.assertEqual(workflow["max_build_duration"], 15)
        self.assertEqual(workflow["working_directory"], "mobile")
        self.assertEqual(workflow["triggering"], {"events": []})
        self.assertEqual(
            workflow["integrations"]["app_store_connect"], "API key for Codemagic"
        )
        self.assertEqual(
            workflow["environment"]["groups"],
            ["google_play_credentials", "github_credentials"],
        )
        dry_run = workflow["inputs"]["DRY_RUN"]
        self.assertEqual(dry_run["type"], "choice")
        self.assertEqual(dry_run["default"], "YES")
        self.assertEqual(dry_run["options"], ["YES", "NO"])
        script = self._bootstrap_script()
        self.assertIn("set -euo pipefail", script)
        self.assertIn("${{ inputs.DRY_RUN }}", script)
        self.assertIn("release_identity.py", script)
        self.assertIn("bootstrap", script)
        self.assertIn("--dry-run", script)

    def test_bootstrap_fetches_both_stores_fail_closed(self) -> None:
        script = self._bootstrap_script()

        self.assertNotIn("|| true", script)
        self.assertNotIn("2>/dev/null", script)
        for lookup in (
            "app-store-connect apps app-store-versions",
            "google-play tracks get",
        ):
            self.assertIn(lookup, script)
            start = script.index(lookup)
            self.assertIn("if ! ", script[max(0, start - 10) : start])
        # Branch, DRY_RUN and lookup-failure behaviour is exercised by running
        # the step in test_release_identity_bootstrap_step.py.
        self.assertIn("6747959501", script)
        self.assertIn("--package-name co.openvine.app", script)
        self.assertIn("--track production", script)

    def test_ios_build_workflows_select_the_ads_measurement_free_product(self) -> None:
        # #7303: firebase_analytics links FirebaseAnalyticsCore — no IDFA
        # support, no Google ads-measurement SDK — only while
        # FIREBASE_ANALYTICS_WITHOUT_ADID is present as Xcode evaluates its
        # Package.swift. Xcode reads the variable, never a workflow script, so
        # no other check in this file sees it. Pin it on every workflow that
        # builds the iOS product; one that builds without it silently ships the
        # full FirebaseAnalytics product.
        resolved = self._resolved_config()
        real_ios_build = re.compile(
            r"(?:shorebird (?:release|patch) ios|flutter build ios(?! --config-only))"
        )

        selected = []
        missing = []
        for name, workflow in resolved["workflows"].items():
            scripts = "\n".join(
                step.get("script", "")
                for step in workflow.get("scripts", [])
                if isinstance(step, dict)
            )
            if not real_ios_build.search(scripts):
                continue
            selected.append(name)
            declared = set((workflow.get("environment") or {}).get("vars") or {})
            if "FIREBASE_ANALYTICS_WITHOUT_ADID" not in declared:
                missing.append(name)

        # Pin the selection itself. Without this the loop enforces nothing when
        # the build commands move behind a helper script and the match set
        # silently empties — and a new iOS lane must force a human to look.
        self.assertEqual(
            sorted(selected),
            ["e2e-smoke-ios", "ios-build", "ios-patch", "ios-scheduled-build", "ios-simulator-build"],
            "the set of iOS-building workflows changed; update this pin and "
            "confirm each lane still sets FIREBASE_ANALYTICS_WITHOUT_ADID (#7303)",
        )
        self.assertEqual(
            missing,
            [],
            "iOS-building workflows must set FIREBASE_ANALYTICS_WITHOUT_ADID so "
            "firebase_analytics links FirebaseAnalyticsCore (#7303): "
            f"{missing}",
        )

    def test_release_launchers_dispatch_only_the_build_id_from_main(self):
        workflows = self._resolved_config()["workflows"]
        with tempfile.TemporaryDirectory() as directory:
            gh = Path(directory) / "gh"
            gh.write_text('#!/bin/bash\nprintf "%s\\n" "$@"\n')
            gh.chmod(0o755)
            for platform in ("ios", "android", "macos"):
                with self.subTest(platform=platform):
                    launcher = workflows[platform + "-release-request"]
                    self.assertNotIn("publishing", launcher)
                    self.assertEqual(launcher["environment"]["groups"], ["github_credentials"])
                    self.assertEqual(launcher["triggering"]["events"], [])
                    self.assertEqual(len(launcher["scripts"]), 1)
                    worker = workflows[platform + "-build"]
                    self.assertEqual(set(launcher["inputs"]), set(worker["inputs"]))
                    for name, choice in launcher["inputs"].items():
                        self.assertEqual(choice["options"], worker["inputs"][name]["options"])
                        self.assertEqual(choice["default"], worker["inputs"][name]["default"])
                    script = launcher["scripts"][0]["script"]
                    for branch, tag, success in [("main", "", True), ("feature", "", False),
                                                  ("main", "candidate", False)]:
                        env = dict(PATH=directory + os.pathsep + os.environ["PATH"],
                                   CM_BRANCH=branch, CM_TAG=tag, CM_BUILD_ID="a" * 24,
                                   GITHUB_TOKEN="synthetic")
                        result = subprocess.run(["bash", "-c", script], env=env,
                                                cwd=CODEMAGIC_PATH.parent / launcher["working_directory"],
                                                capture_output=True, text=True)
                        self.assertEqual(result.returncode == 0, success, result.stderr)
                        if success:
                            self.assertIn("repos/divinevideo/divine-mobile/dispatches", result.stdout)
                            self.assertIn("event_type=codemagic-" + platform + "-release", result.stdout)
                            self.assertIn("client_payload[build_id]=" + "a" * 24, result.stdout)
                            self.assertNotIn("synthetic", result.stdout + result.stderr)
                        else:
                            self.assertNotIn("dispatches", result.stdout)

    def test_store_release_source_guard_requires_the_expected_checkout(self) -> None:
        steps = self._resolved_config()["workflows"]["ios-build"]["scripts"]
        guard = next(step["script"] for step in steps
                     if step.get("name") == "Verify Shorebird release source")
        head = subprocess.check_output(
            ["git", "rev-parse", "HEAD"], cwd=CODEMAGIC_PATH.parent, text=True,
        ).strip()
        for branch, expected, succeeds in [
            ("main", None, False), ("feature", None, False),
            ("main", head, True), ("main", "f" * 40, False),
            ("main", "short", False), ("main", "A" * 40, False),
            ("main", head + "\n", False),
        ]:
            env = dict(os.environ, CM_BRANCH=branch)
            env.pop("CM_TAG", None)
            env.pop("RELEASE_EXPECTED_SHA", None)
            if expected is not None:
                env["RELEASE_EXPECTED_SHA"] = expected
            with self.subTest(branch=branch, expected=expected):
                result = subprocess.run(["bash", "-c", guard], env=env,
                                        cwd=CODEMAGIC_PATH.parent / "mobile",
                                        text=True, capture_output=True)
                self.assertEqual(result.returncode == 0, succeeds, result.stdout + result.stderr)

    def test_release_candidate_guard_requires_exact_tag_and_main_ancestry(self) -> None:
        guard = CODEMAGIC_PATH.parent / 'mobile/scripts/verify_release_source.sh'
        configured = self._resolved_config()['workflows']['ios-scheduled-build']['scripts'][0]
        self.assertEqual(configured['script'].strip(), 'bash scripts/verify_release_source.sh')
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            origin, checkout = root / 'origin.git', root / 'checkout'
            subprocess.run(['git', 'init', '--quiet', '--bare', str(origin)], check=True)
            subprocess.run(['git', 'init', '--quiet', str(checkout)], check=True)
            def git(*args):
                return subprocess.check_output(['git', '-C', str(checkout), '-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', *args], text=True).strip()
            git('checkout', '--quiet', '-b', 'main')
            git('remote', 'add', 'origin', str(origin))
            git('commit', '--quiet', '--allow-empty', '-m', 'main fixture')
            git('push', '--quiet', 'origin', 'main')
            main_sha = git('rev-parse', 'HEAD')
            for tag, allowed in [('release-candidate/' + main_sha, True),
                                 ('release-candidate/' + 'f' * 40, False),
                                 ('release-candidate/short', False)]:
                with self.subTest(tag=tag):
                    result = subprocess.run(['bash', str(guard)], cwd=checkout,
                        env=dict(os.environ, CM_BRANCH='', CM_TAG=tag, RELEASE_EXPECTED_SHA=main_sha), capture_output=True, text=True)
                    self.assertEqual(result.returncode == 0, allowed, result.stderr)
            git('checkout', '--quiet', '-b', 'feature')
            git('commit', '--quiet', '--allow-empty', '-m', 'unmerged fixture')
            feature_sha = git('rev-parse', 'HEAD')
            result = subprocess.run(['bash', str(guard)], cwd=checkout,
                env=dict(os.environ, CM_BRANCH='', CM_TAG='release-candidate/' + feature_sha, RELEASE_EXPECTED_SHA=feature_sha), capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn('not reachable from main', result.stderr)

    def test_store_release_workflows_require_main_and_emit_provenance(self) -> None:
        for workflow_name in ("ios-build", "android-build"):
            workflow = self._workflow_block(workflow_name)
            self.assertIn("- *verify_shorebird_release_source", workflow)
            self.assertIn("- *emit_shorebird_provenance", workflow)
        self.assertIn("shorebird_provenance_store.sh create", self.contents)
        self.assertIn("refusing to overwrite it", self.provenance_store_contents.lower())

    def test_existing_ios_release_has_verified_main_tree_equivalence(self) -> None:
        baseline_commit = "2504f4d871a9c1790e3e39f8398027bdc5105d04"
        expected_tree = "a17e0660a782e439c5d405c2d06dd49e5b7fbc81"
        repo_root = CODEMAGIC_PATH.parent

        result = subprocess.run(
            ["git", "rev-parse", f"{baseline_commit}^{{tree}}"],
            cwd=repo_root,
            check=True,
            text=True,
            capture_output=True,
        )
        self.assertEqual(expected_tree, result.stdout.strip())

    def test_ci_config_job_bootstraps_real_invite_parser_before_tests(self) -> None:
        job = json.loads(subprocess.run(
            ["ruby", "-ryaml", "-rjson", "-e",
             "puts JSON.generate(YAML.safe_load_file(ARGV[0]).fetch('jobs').fetch('ci-config-tests'))",
             str(MOBILE_CI_PATH)],
            check=True, text=True, capture_output=True,
        ).stdout)
        self.assertNotIn("if", job)
        steps = job["steps"]
        setup_steps = [i for i, step in enumerate(steps)
                       if step.get("uses", "").startswith("subosito/flutter-action@")]
        pub_get_steps = [i for i, step in enumerate(steps)
                         if step.get("run") == "flutter pub get" and
                         step.get("working-directory") == "mobile"]
        test_steps = [i for i, step in enumerate(steps)
                      if step.get("run") == "python3 -m unittest discover -s .github/scripts/tests"]
        self.assertEqual(1, len(setup_steps), "Flutter must be installed on the clean runner")
        self.assertEqual(1, len(pub_get_steps), "The app package map must be generated")
        self.assertEqual(1, len(test_steps), "Configuration tests must run")
        setup, pub_get, tests = setup_steps[0], pub_get_steps[0], test_steps[0]
        self.assertLess(setup, pub_get)
        self.assertLess(pub_get, tests)
        self.assertNotIn("if", steps[setup])
        self.assertNotIn("if", steps[pub_get])
        self.assertNotIn("if", steps[tests])
        expected = re.search(r'^flutter = "([^"]+)"$', self.mise_contents, re.MULTILINE).group(1)
        self.assertEqual(expected, steps[setup]["with"]["flutter-version"])

    def test_ci_config_job_fetches_history_for_release_tree_verification(self) -> None:
        job_start = self.mobile_ci_contents.index("  ci-config-tests:")
        next_job = self.mobile_ci_contents.index("\n  generated-files:", job_start)
        job = self.mobile_ci_contents[job_start:next_job]

        self.assertIn("fetch-depth: 0", job)

    def test_web_bundle_size_is_part_of_required_mobile_ci(self) -> None:
        job_start = self.mobile_ci_contents.index("  web-bundle-size:")
        next_job = self.mobile_ci_contents.index("\n  mobile-ci:", job_start)
        job = self.mobile_ci_contents[job_start:next_job]

        self.assertIn("flutter build web", job)
        self.assertIn("check_web_bundle_file_size.sh build/web", job)
        # The queue's run is the verdict; Mobile PR Preview Build checks the
        # same limit on a pull request.
        self.assertIn("github.event_name == 'merge_group'", job)
        self.assertIn("      - web-bundle-size", self.mobile_ci_contents)
        self.assertIn(
            "WEB_BUNDLE_SIZE_RESULT: ${{ needs.web-bundle-size.result }}",
            self.mobile_ci_contents,
        )

    def test_caption_generator_names_missing_flutter_embedding_jar(self) -> None:
        self.assertIn("if (!flutterDebugEmbeddingJar.isFile)", self.caption_generator_gradle_contents)
        self.assertIn("Flutter debug embedding JAR not found at", self.caption_generator_gradle_contents)
        self.assertIn("flutterDebugEmbeddingJar.absolutePath", self.caption_generator_gradle_contents)

    def test_shorebird_patch_workflows_block_native_asset_and_dependency_changes(self) -> None:
        self.assertIn("BLOCKED_ROOTS = %w[android assets ios linux macos scripts shaders web windows]", self.patch_source_contents)
        self.assertIn("pubspec.yaml pubspec.lock shorebird.yaml", self.patch_source_contents)
        self.assertIn("android|assets|shaders|darwin|ios|linux|macos|windows", self.patch_source_contents)
        # overrides/ is a live dependency_overrides path root carrying Kotlin,
        # Swift and podspec sources, so it needs the same blocked surfaces
        # as packages/.
        self.assertIn("(?:packages|overrides)/", self.patch_source_contents)
        self.assertIn("BLOCKED_ROOT_SCRIPT", self.patch_source_contents)
        self.assertIn("cut a normal store release instead of a Shorebird patch", self.patch_source_contents)
        self.assertIn("no Dart changes found", self.patch_source_contents)
        self.assertIn("patch source contains merge commits", self.patch_source_contents)
        for command in self._shorebird_patch_commands():
            self.assertNotRegex(command, r"--allow-native-diffs|--allow-asset-diffs")

    def test_store_artifacts_are_built_by_shorebird_release(self) -> None:
        self.assertIn("*build_aab", self._workflow_block("android-build"))
        self.assertIn("*build_ios", self._workflow_block("ios-build"))
        self.assertRegex(self.contents, r"(?m)^\s+shorebird release android ")
        self.assertRegex(self.contents, r"(?m)^\s+shorebird release ios ")
        self.assertNotRegex(self.contents, r"(?m)^\s+flutter build appbundle ")
        self.assertNotRegex(self.contents, r"(?m)^\s+flutter build ipa ")

    def test_android_release_leaves_libapp_stripping_to_agp(self) -> None:
        # Shorebird's Flutter fork still runs gen_snapshot with --strip on
        # Android, so AGP finds libapp.so pre-stripped and never emits the
        # libapp.so.sym that Play Console needs to symbolicate Dart frames in
        # native crashes (#7990). Forwarding --no-strip past `--` moves the
        # stripping to AGP. The libapp.so that ships is byte-identical either
        # way, which is why only the release command carries the flag: a
        # patch's libapp.so comes out the same, and Play never symbolicates
        # patched code.
        android_release = [
            command
            for command in self._shorebird_release_commands()
            if command.lstrip().startswith("shorebird release android ")
        ]
        self.assertEqual(1, len(android_release))
        # Last, after every Shorebird flag: `--` ends Shorebird's own option
        # parsing, so anything placed after it would silently stop applying.
        self.assertRegex(
            android_release[0],
            r"\\\n\s+-- --extra-gen-snapshot-options=--no-strip$",
        )
        for command in self._shorebird_patch_commands():
            self.assertNotIn("--extra-gen-snapshot-options", command)

    def test_android_shorebird_builds_target_every_abi(self) -> None:
        # Flutter's Gradle plugin keeps abiFilters at armeabi-v7a, arm64-v8a
        # and x86_64 whatever --target-platform says; the flag only drops
        # libflutter.so and libapp.so for the omitted ABIs. Third-party native
        # libraries still list those devices, so Play shows no device-support
        # warning and the app crashes on launch there (mobile/docs/
        # ANDROID_DEVICE_SUPPORT.md). Asserted here rather than in
        # check_android_device_support.sh because this suite runs on every PR,
        # while the Guards job skips a codemagic.yaml-only change.
        android_commands = [
            command
            for command in self._shorebird_release_commands()
            + self._shorebird_patch_commands()
            if command.lstrip().startswith(
                ("shorebird release android ", "shorebird patch android ")
            )
        ]
        self.assertTrue(android_commands)
        for command in android_commands:
            self.assertNotIn("target-platform", command)

    def test_ios_release_submits_to_external_testflight_without_store_release(self) -> None:
        publishing = self._resolved_config()["workflows"]["ios-build"]["publishing"][
            "app_store_connect"
        ]

        self.assertIs(publishing["submit_to_testflight"], True)
        self.assertIs(publishing["submit_to_app_store"], False)
        groups = publishing["beta_groups"]
        self.assertIsInstance(groups, list)
        self.assertEqual(
            groups,
            [
                "OpenVineTesters",
                "VIP Testers",
                "Testflight Expansion from Waitlist",
                "friends-of-rabble",
            ],
        )
        self.assertFalse(publishing.get("expire_build_submitted_for_review", False))
        self.assertFalse(publishing.get("cancel_previous_submissions", False))

        self.assertRegex(
            self.shorebird_doc_contents,
            r"automatic internal TestFlight\s+distribution",
        )
        self.assertRegex(
            self.shorebird_doc_contents,
            r"automatic external TestFlight\s+distribution",
        )
        self.assertRegex(
            self.shorebird_doc_contents,
            r"manual\s+App Store promotion",
        )

    def test_scheduled_ios_lane_is_internal_only_and_shares_release_preflights(self) -> None:
        workflows = self._resolved_config()['workflows']
        scheduled = workflows['ios-scheduled-build']
        publishing = scheduled['publishing']['app_store_connect']
        self.assertIs(publishing['submit_to_testflight'], False)
        self.assertIs(publishing['submit_to_app_store'], False)
        self.assertFalse(publishing.get('beta_groups'))
        self.assertFalse(publishing.get('cancel_previous_submissions', False))
        self.assertFalse(publishing.get('expire_build_submitted_for_review', False))
        self.assertEqual(scheduled['scripts'], workflows['ios-build']['scripts'])
        self.assertEqual(scheduled['environment'], workflows['ios-build']['environment'])
        self.assertEqual(scheduled['triggering']['events'], [])

    def test_ios_testflight_notes_require_the_exact_source_bundle(self) -> None:
        steps = self._resolved_config()["workflows"]["ios-build"]["scripts"]
        matching = [step for step in steps if step["name"] == "Prepare TestFlight notes"]
        self.assertEqual(len(matching), 1)
        self.assertLess(next(i for i, step in enumerate(steps) if step['name'] == 'Preflight iOS Shorebird release'), steps.index(matching[0]))
        script = matching[0]['script'].replace('scripts/prepare_testflight_notes.py', str(CODEMAGIC_PATH.parent / 'mobile/scripts/prepare_testflight_notes.py'))
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            mobile = root / "mobile"
            (mobile / 'build/shorebird').mkdir(parents=True)
            subprocess.run(['git', 'init', '--quiet', str(root)], check=True)
            subprocess.run(['git', '-C', str(root), '-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', 'commit', '--quiet', '--allow-empty', '-m', 'fixture'], check=True)
            sha = subprocess.check_output(['git', '-C', str(root), 'rev-parse', 'HEAD'], text=True).strip()
            identity = 'SHOREBIRD_BUILD_NAME=9.8.7\nSHOREBIRD_BUILD_NUMBER=123\nSHOREBIRD_RELEASE_VERSION=9.8.7+123\nRELEASE_SOURCE_SHA=' + sha + '\n'
            (mobile / 'build/shorebird/ios_release.env').write_text(identity)
            expected = [{"language": "en-US", "text": "Try saving your list offline."}]
            bundle = {
                "schema": 1, "platform": "ios", "source_sha": sha,
                "baseline": {"version": "9.8.6", "sha": "b" * 40},
                "locales": ["en-US"], "testflight": expected,
                "app_store": [{"language": "en-US", "text": "Save your lists offline."}],
                "google_play": [], "changes": [], "policy_sha256": "c" * 64,
            }
            env = dict(os.environ, RELEASE_NOTES_BUNDLE=json.dumps(bundle))
            result = subprocess.run(["bash", "-c", script], cwd=mobile, env=env, capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(json.loads((mobile / "release_notes.json").read_text()), expected)
            (mobile / "release_notes.json").unlink()
            del env["RELEASE_NOTES_BUNDLE"]
            result = subprocess.run(["bash", "-c", script], cwd=mobile, env=env, capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertFalse((mobile / "release_notes.json").exists())

    def test_release_jobs_never_materialize_patch_private_key(self) -> None:
        self.assertIn("*write_shorebird_public_key", self._workflow_block("ios-build"))
        self.assertIn("*write_shorebird_public_key", self._workflow_block("android-build"))
        self.assertNotIn("*write_shorebird_private_key", self._workflow_block("ios-build"))
        self.assertNotIn("*write_shorebird_private_key", self._workflow_block("android-build"))

    def test_shorebird_cache_is_enabled_for_release_and_patch_workflows(self) -> None:
        for workflow in ("ios-build", "android-build", "ios-patch", "android-patch"):
            self.assertIn("- $HOME/.shorebird", self._workflow_block(workflow))

    def test_android_shorebird_builds_precache_android_engine_artifacts(self) -> None:
        # Shorebird's bundled Flutter precaches only host artifacts, and
        # shorebird_install rm -rf's ~/.shorebird on any pin change, so every
        # Shorebird Android build has to precache. Without it the Gradle build
        # dies on a missing flutter.jar (#7987).
        # Scoped to the definition, not the whole file: a whole-file search
        # passes on any occurrence anywhere, which is how the missing patch-key
        # wiring survived until #7936.
        definition = self._definition_block(
            "precache_shorebird_android_artifacts"
        )

        # The revision is parsed from the CLI rather than hardcoded, so it
        # cannot drift from EXPECTED_SHOREBIRD_REVISION.
        self.assertIn("FLUTTER_REVISION=$(shorebird --version", definition)
        self.assertNotRegex(
            definition,
            r"FLUTTER_REVISION=[\"']?[0-9a-f]{40}",
            "the Flutter revision must be derived, never a second hardcoded pin",
        )

        # The parsed revision has to reach a real executable path, and that
        # executable is what must run precache. Asserting the invocation is the
        # point: replacing this line with a no-op is the mutation that has to
        # turn this test red.
        self.assertIn(
            'SHOREBIRD_FLUTTER="$HOME/.shorebird/bin/cache/flutter/'
            '$FLUTTER_REVISION/bin/flutter"',
            definition,
        )
        self.assertIn('"$SHOREBIRD_FLUTTER" precache --android', definition)

        # A missing revision or binary must fail loudly, or Gradle reports the
        # original confusing "flutter.jar not found" instead.
        self.assertIn('if [ -z "$FLUTTER_REVISION" ]; then', definition)
        self.assertIn('if [ ! -x "$SHOREBIRD_FLUTTER" ]; then', definition)
        self.assertEqual(2, definition.count("exit 1"))

        # Ordering both ways: the CLI has to exist before its Flutter can be
        # precached, and the precache has to happen before the build that needs
        # the artifacts.
        for workflow_name, build_step in (
            ("android-build", "- *build_aab"),
            ("android-patch", "- *patch_android"),
        ):
            workflow = self._workflow_block(workflow_name)
            install_at = workflow.index("- *shorebird_install")
            precache_at = workflow.index(
                "- *precache_shorebird_android_artifacts"
            )
            self.assertLess(
                install_at,
                precache_at,
                f"{workflow_name} must install Shorebird before precaching it",
            )
            self.assertLess(
                precache_at,
                workflow.index(build_step),
                f"{workflow_name} must precache before {build_step}",
            )

        # The e2e workflow builds with Codemagic's own Flutter, not
        # Shorebird's, so it neither needs nor should pay for the download.
        self.assertNotIn(
            "- *precache_shorebird_android_artifacts",
            self._workflow_block("e2e-smoke-android"),
        )

    def test_precache_step_installs_shorebird_flutter_only_when_missing(self) -> None:
        # Runs the real step. Shorebird 1.6.159 no longer installs its Flutter
        # on `shorebird --version`, which failed every Android release build
        # after the upgrade (#12268). 1.6.138 does, but has no
        # `flutter precache`, so the step must not call it there.
        definition = self._definition_block(
            "precache_shorebird_android_artifacts"
        )
        script = textwrap.dedent(definition.split("script: |\n", 1)[1])
        revision = "a" * 40
        install = (
            'mkdir -p "$FLUTTER_BIN"\n'
            "printf '#!/bin/sh\\necho \"flutter $*\" >> \"$CALLS\"\\n' "
            '> "$FLUTTER_BIN/flutter"\n'
            'chmod +x "$FLUTTER_BIN/flutter"\n'
        )
        cases = {
            "missing": (False, install, 0,
                        ["shorebird flutter precache", "flutter precache --android"]),
            "already installed": (True, "exit 64\n", 0,
                                  ["flutter precache --android"]),
            "install fails": (False, "exit 70\n", 70,
                              ["shorebird flutter precache"]),
            "install leaves nothing": (False, "", 1,
                                       ["shorebird flutter precache"]),
        }
        for name, (preinstalled, on_precache, code, expected) in cases.items():
            with self.subTest(name), tempfile.TemporaryDirectory() as directory:
                home = Path(directory)
                calls = home / "calls"
                calls.touch()
                cli_bin = home / ".shorebird/bin"
                cli_bin.mkdir(parents=True)
                env = {
                    "HOME": str(home),
                    "PATH": f"{cli_bin}:/usr/bin:/bin",
                    "CALLS": str(calls),
                    "FLUTTER_BIN": str(cli_bin / f"cache/flutter/{revision}/bin"),
                }
                if preinstalled:
                    subprocess.run(["bash", "-c", install], env=env, check=True)
                cli = cli_bin / "shorebird"
                cli.write_text(
                    "#!/bin/bash\n"
                    'if [ "$1" = --version ]; then\n'
                    f'  echo "Flutter 3.50.3 • revision {revision}"\n'
                    "  exit 0\n"
                    "fi\n"
                    'echo "shorebird $*" >> "$CALLS"\n' + on_precache
                )
                cli.chmod(0o755)
                result = subprocess.run(["bash", "-c", script], env=env,
                                        capture_output=True, text=True)
                self.assertEqual(code, result.returncode,
                                 result.stdout + result.stderr)
                self.assertEqual(expected, calls.read_text().splitlines())

    def test_shorebird_install_runs_before_ios_dependency_resolution(self) -> None:
        for workflow_name in ("ios-build", "ios-patch"):
            workflow = self._workflow_block(workflow_name)
            self.assertLess(
                workflow.index("- *shorebird_install"),
                workflow.index("- *prepare_ios_spm_packages"),
            )
        for workflow_name in ("android-build", "android-patch"):
            workflow = self._workflow_block(workflow_name)
            self.assertLess(
                workflow.index("- *shorebird_install"),
                workflow.index("- *setup_local_properties"),
            )

    def test_shorebird_release_preflight_runs_before_store_build(self) -> None:
        for workflow_name, preflight, build in (
            ("ios-build", "- *preflight_shorebird_ios_release", "- *build_ios"),
            ("android-build", "- *preflight_shorebird_android_release", "- *build_aab"),
        ):
            workflow = self._workflow_block(workflow_name)
            self.assertLess(workflow.index(preflight), workflow.index(build))

    def test_shorebird_release_builds_fail_on_missing_preflight_output(self) -> None:
        for anchor in ("build_aab", "build_ios"):
            self.assertRegex(
                self.contents,
                rf"(?s)&{anchor}.*?script: \|\n\s+set -euo pipefail\n",
            )

    def test_runbook_uses_current_patch_promotion_and_reporting(self) -> None:
        set_track = (
            "shorebird patches set-track --release <version> --patch <n> "
            "--track stable"
        )
        self.assertIn(set_track, self.shorebird_doc_contents)
        self.assertLess(
            self.shorebird_doc_contents.index(set_track),
            self.shorebird_doc_contents.index("shorebird patches promote"),
        )
        self.assertIn("`shorebird_code_push` is a runtime dependency", self.shorebird_doc_contents)
        self.assertIn("Crashlytics", self.shorebird_doc_contents)

    def test_macos_build_signs_and_packages_for_mac_app_store(self) -> None:
        resolved = self._resolved_config()["workflows"]
        workflow = resolved["macos-build"]
        self.assertEqual(
            workflow["integrations"]["app_store_connect"],
            "API key for Codemagic",
        )
        groups = workflow["environment"]["groups"]
        self.assertIn("macos_signing_credentials", groups)
        self.assertEqual(groups[-1], "store_release_credentials")
        for other_name, other_workflow in resolved.items():
            if other_name in {
                "macos-build",
                "macos-scheduled-build",
                "ios-build",
                "ios-scheduled-build",
                "ios-patch",
            }:
                continue
            other_groups = (other_workflow.get("environment") or {}).get("groups") or []
            self.assertNotIn("macos_signing_credentials", other_groups)

        scheduled = resolved["macos-scheduled-build"]
        self.assertIs(scheduled["publishing"]["app_store_connect"]["submit_to_testflight"], False)
        self.assertIs(scheduled["publishing"]["app_store_connect"]["submit_to_app_store"], False)

        env_vars = workflow["environment"]["vars"]
        self.assertEqual(env_vars["BUNDLE_ID"], "co.openvine.app")
        self.assertNotIn("FIREBASE_ANALYTICS_WITHOUT_ADID", env_vars)

        step_names = [step["name"] for step in workflow["scripts"]]
        self.assertEqual(
            workflow["scripts"][0]["script"].strip(),
            "bash scripts/verify_release_source.sh",
        )
        self.assertIn("Check macOS App Store configuration", step_names)
        self.assertIn("Setup Mac App Store code signing", step_names)
        self.assertIn("Build macOS app", step_names)
        self.assertIn("Archive and export Mac App Store pkg", step_names)
        self.assertIn("Record macOS release provenance", step_names)
        provenance_step = next(
            step for step in workflow["scripts"] if step["name"] == "Record macOS release provenance"
        )
        self.assertIn('DEFAULT_ENV="${{ inputs.DEFAULT_ENV }}"', provenance_step["script"])
        self.assertNotIn("Package macOS DMG", step_names)
        self.assertNotIn("Publish to GitHub Release", step_names)
        self.assertLess(
            step_names.index("Setup Mac App Store code signing"),
            step_names.index("Build macOS app"),
        )
        self.assertLess(
            step_names.index("Build macOS app"),
            step_names.index("Archive and export Mac App Store pkg"),
        )
        self.assertLess(
            step_names.index("Archive and export Mac App Store pkg"),
            step_names.index("Record macOS release provenance"),
        )

        allocate_script = next(
            step["script"]
            for step in workflow["scripts"]
            if "allocate_build_identity.py macos" in step["script"]
        )
        self.assertIn("allocate_build_identity.py macos", allocate_script)

        build_macos = self._definition_block("build_macos")
        self.assertNotIn("CODE_SIGNING_ALLOWED=NO", build_macos)
        self.assertNotIn("CODE_SIGNING_REQUIRED=NO", build_macos)

        self.assertIn("build/macos/pkg/*.pkg", workflow["artifacts"])
        self.assertIn("build/shorebird/macos_provenance.json", workflow["artifacts"])
        self.assertNotIn("build/macos/Build/Products/Release/*.dmg", workflow["artifacts"])
        publishing = workflow["publishing"]["app_store_connect"]
        self.assertEqual(publishing["auth"], "integration")
        self.assertIs(publishing["submit_to_testflight"], True)
        self.assertIs(publishing["submit_to_app_store"], False)

    def test_macos_signing_script_identity_lookup_works_with_posix_ere_sed(self) -> None:
        script_path = CODEMAGIC_PATH.parent / "mobile/scripts/setup_macos_mas_signing.sh"
        script_text = script_path.read_text()
        self.assertNotIn(r"\|", script_text)
        self.assertIn("Library/Developer/Xcode/UserData/Provisioning Profiles", script_text)
        self.assertIn("--profiles-dir", script_text)

        sample = (
            '  1) AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA "Apple Development: Example (TEAM1)"\n'
            '  2) BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB "Apple Distribution: Verse Communications, Inc. (GZCZBKH7MY)"\n'
            '  3) CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC "3rd Party Mac Developer Installer: Verse Communications, Inc. (GZCZBKH7MY)"\n'
        )
        for fn_name, expected in (
            (
                "find_app_signing_identity",
                "Apple Distribution: Verse Communications, Inc. (GZCZBKH7MY)",
            ),
            (
                "find_installer_signing_identity",
                "3rd Party Mac Developer Installer: Verse Communications, Inc. (GZCZBKH7MY)",
            ),
        ):
            with self.subTest(fn=fn_name):
                sed_match = re.search(
                    rf"{fn_name}\(\)\s*\{{(.*?)\n\}}",
                    script_text,
                    re.DOTALL,
                )
                self.assertIsNotNone(sed_match)
                body = sed_match.group(1)
                cmd = (
                    f'security() {{ printf "%s" {shlex.quote(sample)}; }}\n'
                    f"{fn_name}() {{\n{body}\n}}\n"
                    f"{fn_name}\n"
                )
                result = subprocess.run(
                    ["bash", "-c", cmd],
                    check=True,
                    text=True,
                    capture_output=True,
                )
                self.assertEqual(expected, result.stdout.strip())

    def test_macos_signing_and_pkg_scripts_authorize_productbuild_and_log_failures(self) -> None:
        signing_text = (CODEMAGIC_PATH.parent / "mobile/scripts/setup_macos_mas_signing.sh").read_text()
        add_cert_lines = [
            line.strip()
            for line in signing_text.splitlines()
            if line.strip().startswith("keychain add-certificates")
        ]
        self.assertGreaterEqual(len(add_cert_lines), 2)
        for line in add_cert_lines:
            self.assertIn("--allow-app codesign productsign productbuild", line)
        self.assertIn('BUILD_KEYCHAIN="$(keychain get-default)"', signing_text)
        self.assertIn(
            'security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "" "$BUILD_KEYCHAIN"',
            signing_text,
        )

        pkg_script = CODEMAGIC_PATH.parent / "mobile/scripts/package_macos_mas_pkg.sh"
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            work_dir = root / "mobile"
            (work_dir / "macos").mkdir(parents=True)
            (work_dir / "scripts").mkdir(parents=True)
            (work_dir / "build/macos").mkdir(parents=True)
            (work_dir / "build/macos/ExportOptions.plist").write_text("<plist/>")
            (work_dir / "scripts/check_ios_analytics_product.sh").write_text("#!/usr/bin/env bash\nexit 0\n")

            bin_dir = root / "bin"
            bin_dir.mkdir()
            dist_logs = root / "Runner_test.xcdistributionlogs"
            dist_logs.mkdir()
            (dist_logs / "IDEDistribution.critical.log").write_text("CRITICAL_PRODUCTBUILD_ERR\n")
            (dist_logs / "IDEDistribution.standard.log").write_text("STANDARD_KEYCHAIN_ACL_ERR\n")

            codesign_stub = bin_dir / "codesign"
            codesign_stub.write_text(
                "#!/usr/bin/env bash\n"
                'if [ "${1:-}" = "-d" ]; then\n'
                '  printf "<key>com.apple.security.app-sandbox</key>\\n<key>keychain-access-groups</key>\\n"\n'
                "fi\n"
                "exit 0\n"
            )
            codesign_stub.chmod(0o755)

            xcodebuild_stub = bin_dir / "xcodebuild"
            xcodebuild_stub.write_text(
                "#!/usr/bin/env bash\n"
                "set -euo pipefail\n"
                'if [ "${1:-}" = "-exportArchive" ]; then\n'
                f'  echo \'[MT] IDEDistribution: Created bundle at path "{dist_logs}".\'\n'
                "  echo 'error: exportArchive productbuild failed' >&2\n"
                "  exit 70\n"
                "fi\n"
                'archive_path=""\n'
                'while [ "$#" -gt 0 ]; do\n'
                '  if [ "$1" = "-archivePath" ]; then\n'
                '    archive_path="$2"\n'
                "    shift 2\n"
                "  else\n"
                "    shift\n"
                "  fi\n"
                "done\n"
                'app="$archive_path/Products/Applications/Divine.app"\n'
                'mkdir -p "$app/Contents/Resources"\n'
                'touch "$app/Contents/embedded.provisionprofile" "$app/Contents/Resources/PrivacyInfo.xcprivacy"\n'
                "exit 0\n"
            )
            xcodebuild_stub.chmod(0o755)

            env = dict(os.environ, PATH=f"{bin_dir}:{os.environ['PATH']}")
            result = subprocess.run(
                ["bash", str(pkg_script)],
                cwd=work_dir,
                env=env,
                text=True,
                capture_output=True,
                check=False,
            )
            self.assertEqual(result.returncode, 70, result.stderr)
            self.assertIn("CRITICAL_PRODUCTBUILD_ERR", result.stderr)
            self.assertIn("STANDARD_KEYCHAIN_ACL_ERR", result.stderr)

    def _definition_block(self, anchor_name: str) -> str:
        start = self.contents.index(f"    - &{anchor_name}\n")
        next_definition = re.search(
            r"^    - &", self.contents[start + 1 :], re.MULTILINE
        )
        if next_definition is None:
            return self.contents[start:]
        return self.contents[start : start + 1 + next_definition.start()]

    def test_ios_workflows_use_app_store_connect_api_signing(self) -> None:
        resolved = self._resolved_config()["workflows"]
        for name in ("ios-build", "ios-scheduled-build", "ios-patch"):
            with self.subTest(workflow=name):
                workflow = resolved[name]
                self.assertEqual(
                    workflow["integrations"]["app_store_connect"],
                    "API key for Codemagic",
                )
                env = workflow["environment"]
                self.assertNotIn("ios_signing", env)
                groups = env["groups"]
                self.assertIn("macos_signing_credentials", groups)
                if name in {"ios-build", "ios-scheduled-build"}:
                    self.assertEqual(groups[-1], "store_release_credentials")

                step_names = [step["name"] for step in workflow["scripts"]]
                self.assertIn("Set up iOS App Store code signing", step_names)
                self.assertLess(
                    step_names.index("Check iOS extension signing contract"),
                    step_names.index("Set up iOS App Store code signing"),
                )
                self.assertLess(
                    step_names.index("Set up iOS App Store code signing"),
                    step_names.index("Clean stale Xcode/SPM workspace state"),
                )

        prepare_patch = self._definition_block("prepare_patch_source")
        self.assertIn(
            "cp scripts/setup_ios_app_store_signing.sh build/shorebird/setup_ios_app_store_signing.sh",
            prepare_patch,
        )
        self.assertLess(
            prepare_patch.index("cp scripts/setup_ios_app_store_signing.sh"),
            prepare_patch.index("git checkout --detach"),
        )

    def test_ios_signing_script_fetches_active_profiles_and_configures_xcode(self) -> None:
        script_path = CODEMAGIC_PATH.parent / "mobile/scripts/setup_ios_app_store_signing.sh"
        script_text = script_path.read_text()
        self.assertNotIn(r"\|", script_text)
        self.assertIn("Library/Developer/Xcode/UserData/Provisioning Profiles", script_text)
        self.assertIn("--strict-match-identifier", script_text)

        bundles = [
            "co.openvine.app",
            "co.openvine.app.NotificationServiceExtension",
            "co.openvine.app.CameraQuickActionWidget",
            "co.openvine.app.watchkitapp",
        ]

        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            profiles_dir = root / "Provisioning Profiles"
            profiles_dir.mkdir()
            export_plist = root / "export_options.plist"
            log_file = root / "calls.log"
            bin_dir = root / "bin"
            bin_dir.mkdir()

            def write_fake_profile(path: Path, bundle_id: str, name: str, uuid: str, exp_iso: str, devices: bool = False) -> None:
                devices_xml = "<key>ProvisionedDevices</key><array><string>DEV1</string></array>" if devices else ""
                path.write_text(
                    '<?xml version="1.0" encoding="UTF-8"?>\n'
                    '<plist version="1.0"><dict>'
                    f"<key>Name</key><string>{name}</string>"
                    f"<key>UUID</key><string>{uuid}</string>"
                    f"<key>ExpirationDate</key><date>{exp_iso}</date>"
                    "<key>TeamIdentifier</key><array><string>GZCZBKH7MY</string></array>"
                    f"{devices_xml}"
                    "<key>Entitlements</key><dict>"
                    f"<key>application-identifier</key><string>GZCZBKH7MY.{bundle_id}</string>"
                    "</dict></dict></plist>\n"
                )

            # Seed stale expired and ad-hoc profiles that must be ignored.
            write_fake_profile(
                profiles_dir / "expired_main.mobileprovision",
                "co.openvine.app",
                "CM co.openvine.app expired",
                "UUID-EXPIRED",
                "2026-12-08T00:00:00Z",
            )
            write_fake_profile(
                profiles_dir / "adhoc_main.mobileprovision",
                "co.openvine.app",
                "CM co.openvine.app adhoc",
                "UUID-ADHOC",
                "2028-12-08T00:00:00Z",
                devices=True,
            )

            asc_stub = bin_dir / "app-store-connect"
            asc_stub.write_text(
                "#!/usr/bin/env python3\n"
                "import os, pathlib, sys\n"
                f"log = pathlib.Path({str(log_file)!r})\n"
                "with log.open('a') as f:\n"
                "    f.write('ASC:' + ' '.join(sys.argv[1:]) + '\\n')\n"
                "bundle_id = sys.argv[2]\n"
                "pdir = pathlib.Path(sys.argv[sys.argv.index('--profiles-dir') + 1])\n"
                "if os.environ.get('SKIP_BUNDLE') == bundle_id:\n"
                "    sys.exit(0)\n"
                "(pdir / f'active_{bundle_id}.mobileprovision').write_text(\n"
                "    '<?xml version=\"1.0\" encoding=\"UTF-8\"?>\\n'\n"
                "    '<plist version=\"1.0\"><dict>'\n"
                "    f'<key>Name</key><string>CM {bundle_id} active</string>'\n"
                "    f'<key>UUID</key><string>UUID-{bundle_id}</string>'\n"
                "    '<key>ExpirationDate</key><date>2028-11-23T00:00:00Z</date>'\n"
                "    '<key>TeamIdentifier</key><array><string>GZCZBKH7MY</string></array>'\n"
                "    '<key>Entitlements</key><dict>'\n"
                "    f'<key>application-identifier</key><string>GZCZBKH7MY.{bundle_id}</string>'\n"
                "    '</dict></dict></plist>\\n'\n"
                ")\n"
            )
            asc_stub.chmod(0o755)

            keychain_stub = bin_dir / "keychain"
            keychain_stub.write_text(
                "#!/usr/bin/env bash\n"
                f"echo \"KEYCHAIN:$*\" >> {shlex.quote(str(log_file))}\n"
                'if [ "${1:-}" = "get-default" ]; then\n'
                '  echo "/Users/builder/Library/Keychains/build with spaces.keychain-db"\n'
                "fi\n"
            )
            keychain_stub.chmod(0o755)

            security_stub = bin_dir / "security"
            security_stub.write_text(
                "#!/usr/bin/env bash\n"
                'if [ "${1:-}" = "find-identity" ]; then\n'
                '  echo \'  1) BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB "Apple Distribution: Verse Communications, Inc. (GZCZBKH7MY)"\'\n'
                "  exit 0\n"
                "fi\n"
                'if [ "${1:-}" = "cms" ]; then\n'
                '  cat "${4}"\n'
                "  exit 0\n"
                "fi\n"
                f"echo \"SECURITY:$*\" >> {shlex.quote(str(log_file))}\n"
            )
            security_stub.chmod(0o755)

            xcode_project_stub = bin_dir / "xcode-project"
            xcode_project_stub.write_text(
                "#!/usr/bin/env python3\n"
                "import pathlib, plistlib, sys\n"
                f"log = pathlib.Path({str(log_file)!r})\n"
                "with log.open('a') as f:\n"
                "    f.write('XCODE_PROJECT:' + '|'.join(sys.argv[1:]) + '\\n')\n"
                "out = pathlib.Path(sys.argv[sys.argv.index('--export-options-plist') + 1])\n"
                "idx = sys.argv.index('--profile') + 1\n"
                "profiles = {}\n"
                "while idx < len(sys.argv) and not sys.argv[idx].startswith('--'):\n"
                "    p = pathlib.Path(sys.argv[idx])\n"
                "    data = plistlib.loads(p.read_bytes())\n"
                "    app_id = data['Entitlements']['application-identifier']\n"
                "    team_id = data['TeamIdentifier'][0]\n"
                "    bid = app_id[len(team_id) + 1:]\n"
                "    profiles[bid] = data['Name']\n"
                "    idx += 1\n"
                "out.write_bytes(plistlib.dumps({'method': 'app-store', 'provisioningProfiles': profiles}))\n"
            )
            xcode_project_stub.chmod(0o755)

            plutil_stub = bin_dir / "plutil"
            plutil_stub.write_text("#!/usr/bin/env bash\nexit 0\n")
            plutil_stub.chmod(0o755)

            base_env = {
                "PATH": f"{bin_dir}:{os.environ['PATH']}",
                "HOME": str(root),
                "BUNDLE_ID": bundles[0],
                "IOS_EXTENSION_BUNDLE_IDS": " ".join(bundles[1:]),
                "PROFILES_DIR": str(profiles_dir),
                "XCODE_PROJECT": "ios/Runner.xcodeproj",
                "EXPORT_OPTIONS_PLIST": str(export_plist),
                "CERTIFICATE_PRIVATE_KEY": "synthetic-pem-key",
            }

            result = subprocess.run(
                ["bash", str(script_path)],
                cwd=CODEMAGIC_PATH.parent / "mobile",
                env=base_env,
                text=True,
                capture_output=True,
                check=False,
            )
            self.assertEqual(0, result.returncode, result.stderr)

            calls = log_file.read_text().splitlines()
            asc_calls = [line for line in calls if line.startswith("ASC:")]
            self.assertEqual(len(bundles), len(asc_calls))
            for bundle_id in bundles:
                self.assertTrue(
                    any(
                        f"fetch-signing-files {bundle_id} --platform IOS --type IOS_APP_STORE --strict-match-identifier"
                        in line
                        and "--certificate-key=@env:CERTIFICATE_PRIVATE_KEY --create" in line
                        for line in asc_calls
                    ),
                    f"Missing fetch-signing-files call for {bundle_id}: {asc_calls}",
                )

            self.assertIn("KEYCHAIN:initialize", calls)
            self.assertIn("KEYCHAIN:add-certificates", calls)
            self.assertIn(
                "SECURITY:set-key-partition-list -S apple-tool:,apple:,codesign: -s -k  /Users/builder/Library/Keychains/build with spaces.keychain-db",
                calls,
            )

            xcode_calls = [line for line in calls if line.startswith("XCODE_PROJECT:")]
            self.assertEqual(1, len(xcode_calls))
            xcode_args = xcode_calls[0].removeprefix("XCODE_PROJECT:").split("|")
            self.assertIn("--archive-method", xcode_args)
            self.assertIn("app-store", xcode_args)
            self.assertNotIn(str(profiles_dir / "expired_main.mobileprovision"), xcode_args)
            self.assertNotIn(str(profiles_dir / "adhoc_main.mobileprovision"), xcode_args)
            for bundle_id in bundles:
                self.assertIn(str(profiles_dir / f"active_{bundle_id}.mobileprovision"), xcode_args)

            # Missing CERTIFICATE_PRIVATE_KEY must fail fast before calling Apple/keychain.
            no_key_env = dict(base_env)
            no_key_env.pop("CERTIFICATE_PRIVATE_KEY")
            fail_no_key = subprocess.run(
                ["bash", str(script_path)],
                cwd=CODEMAGIC_PATH.parent / "mobile",
                env=no_key_env,
                text=True,
                capture_output=True,
                check=False,
            )
            self.assertNotEqual(0, fail_no_key.returncode)
            self.assertIn("CERTIFICATE_PRIVATE_KEY", fail_no_key.stderr)

            # Missing active profile for a bundle ID (only expired present) must fail fast.
            (profiles_dir / "active_co.openvine.app.mobileprovision").unlink()
            expired_only_env = {**base_env, "SKIP_BUNDLE": "co.openvine.app"}
            fail_expired = subprocess.run(
                ["bash", str(script_path)],
                cwd=CODEMAGIC_PATH.parent / "mobile",
                env=expired_only_env,
                text=True,
                capture_output=True,
                check=False,
            )
            self.assertNotEqual(0, fail_expired.returncode)
            self.assertIn("Missing active iOS App Store provisioning profile(s)", fail_expired.stderr)
            self.assertIn("co.openvine.app", fail_expired.stderr)

    def test_apple_testflight_workflows_archive_dsyms_to_private_provenance(self) -> None:
        workflows = self._resolved_config()["workflows"]
        for name in ("ios-build", "ios-scheduled-build"):
            with self.subTest(workflow=name):
                wf = workflows[name]
                step_names = [step["name"] for step in wf["scripts"]]
                self.assertIn("Archive iOS dSYMs to private provenance", step_names)
                self.assertLess(
                    step_names.index("Record private Shorebird release provenance"),
                    step_names.index("Archive iOS dSYMs to private provenance"),
                )
                self.assertLess(
                    step_names.index("Upload dSYMs to Firebase Crashlytics"),
                    step_names.index("Archive iOS dSYMs to private provenance"),
                )
                archive_step = next(
                    step
                    for step in wf["scripts"]
                    if step["name"] == "Archive iOS dSYMs to private provenance"
                )
                self.assertTrue(archive_step.get("ignore_failure"))
                self.assertIn(
                    "python3 scripts/apple_dsyms.py archive --platform ios",
                    archive_step["script"],
                )
                self.assertIn("build/ios/dsyms/*", wf["artifacts"])
                self.assertEqual(
                    "store_release_credentials",
                    wf["environment"]["groups"][-1],
                )

        for name in ("macos-build", "macos-scheduled-build"):
            with self.subTest(workflow=name):
                wf = workflows[name]
                step_names = [step["name"] for step in wf["scripts"]]
                self.assertIn("Archive macOS dSYMs to private provenance", step_names)
                self.assertLess(
                    step_names.index("Record macOS release provenance"),
                    step_names.index("Archive macOS dSYMs to private provenance"),
                )
                archive_step = next(
                    step
                    for step in wf["scripts"]
                    if step["name"] == "Archive macOS dSYMs to private provenance"
                )
                self.assertTrue(archive_step.get("ignore_failure"))
                self.assertIn(
                    "python3 scripts/apple_dsyms.py archive --platform macos",
                    archive_step["script"],
                )
                self.assertIn("build/macos/dsyms/*", wf["artifacts"])
                self.assertEqual(
                    "store_release_credentials",
                    wf["environment"]["groups"][-1],
                )

    def _resolved_config(self) -> dict[str, object]:
        return json.loads(
            subprocess.run(
                [
                    "ruby",
                    "-ryaml",
                    "-rjson",
                    "-e",
                    "print JSON.generate(YAML.safe_load(File.read(ARGV[0]), aliases: true))",
                    str(CODEMAGIC_PATH),
                ],
                check=True,
                text=True,
                capture_output=True,
            ).stdout
        )

    def _workflow_block(self, workflow_name: str) -> str:
        start = self.contents.index(f"  {workflow_name}:")
        next_workflow = re.search(r"^  [a-z0-9-]+:", self.contents[start + 1 :], re.MULTILINE)
        if next_workflow is None:
            return self.contents[start:]
        return self.contents[start : start + 1 + next_workflow.start()]

    def _shorebird_commands(self, subcommand: str) -> list[str]:
        commands = []
        lines = self.contents.splitlines()
        command_pattern = re.compile(rf"^\s+shorebird {re.escape(subcommand)} ")
        for index, line in enumerate(lines):
            if command_pattern.match(line) is None:
                continue
            command_lines = [line]
            cursor = index
            while command_lines[-1].rstrip().endswith("\\"):
                cursor += 1
                command_lines.append(lines[cursor])
            commands.append("\n".join(command_lines))
        return commands

    def _shorebird_patch_commands(self) -> list[str]:
        return self._shorebird_commands("patch")

    def _shorebird_release_commands(self) -> list[str]:
        return self._shorebird_commands("release")


if __name__ == "__main__":
    unittest.main()
