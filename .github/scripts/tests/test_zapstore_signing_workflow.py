"""Exercise the real catch-up shell step with downloads and signing stubbed."""
import hashlib
import json
import os
import subprocess
import sys
import tempfile
import textwrap
import unittest
from pathlib import Path

import test_zapstore_catch_up as catch_up_tests


class VerifiedCatchUpSigningTest(unittest.TestCase):
    APK = b"the retained release APK"

    def run_signing_step(self, downloaded=None, github_latest="1.0.29", candidate=False):
        script = catch_up_tests.CatchUpWorkflowTest().signing_script()
        # Use the real tag guard and signer invocation without downloading zsp.
        setup, publish = script.split('cd "$CM_BUILD_DIR"', 1)
        setup = setup[setup.index("set -euo pipefail"):setup.index('echo "Publishing')]
        setup = setup.replace("${{ inputs.RELEASE_CHANNEL }}", "PRODUCTION")
        script = setup + 'cd "$CM_BUILD_DIR"\n' + publish
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "zapstore.yaml").write_text(
                'repository: https://github.com/example/app\nmatch: ".*arm64.*"\n')
            downloaded_apk = root / "download.apk"
            downloaded_apk.write_bytes(self.APK if downloaded is None else downloaded)
            capture = root / "calls.json"
            gh = root / "gh"
            gh.write_text(f"#!{sys.executable}\n" + textwrap.dedent('''\
                import os, shutil, sys
                args = sys.argv[1:]
                if args[:3] == ['release', 'view', '--repo']:
                    assert args[-4:] == ['--json', 'tagName', '--jq', '.tagName'], args
                    print(os.environ['TEST_LATEST'])
                    sys.exit()
                if args[:2] == ['release', 'list']:
                    print(os.environ['TEST_LATEST'])
                    sys.exit()
                assert args[:3] in (['release', 'download', '1.0.29'],
                                    ['release', 'view', '1.0.29']), args
                if args[1] == 'download':
                    assert args[args.index('--pattern') + 1] == 'app-arm64-v8a-release.apk'
                    shutil.copyfile(os.environ['TEST_DOWNLOAD'], args[args.index('--output') + 1])
                else:
                    print('Verified release notes')
                '''))
            gh.chmod(0o755)
            zsp = root / "zsp"
            zsp.write_text(f"#!{sys.executable}\n" + textwrap.dedent('''\
                import hashlib, json, os, subprocess, sys
                from pathlib import Path
                args = sys.argv[1:]
                config_path = next(arg for arg in args if '.zapstore-publish.' in arg)
                config = json.loads(subprocess.check_output([
                    'ruby', '-ryaml', '-rjson', '-e',
                    'print JSON.generate(YAML.safe_load_file(ARGV[0]))', config_path], text=True))
                source = config.get('release_source')
                local = Path(source) if isinstance(source, str) else None
                digest = hashlib.sha256(local.read_bytes()).hexdigest() if local and local.is_file() else None
                notes = config.get('release_notes')
                capture = Path(os.environ['TEST_CAPTURE'])
                calls = json.loads(capture.read_text()) if capture.exists() else []
                calls.append({'args': args, 'config': config, 'digest': digest,
                              'notes': Path(notes).read_text() if notes else None})
                capture.write_text(json.dumps(calls))
                '''))
            zsp.chmod(0o755)
            env = {
                "PATH": str(root) + os.pathsep + os.environ["PATH"],
                "CM_BUILD_DIR": str(root), "CM_REPO_SLUG": "example/app",
                "ANDROID_DISTRIBUTION_VERSION": "1.0.29",
                "ZSP_BIN": str(zsp), "ZAPSTORE_NSEC": "stub", "GITHUB_TOKEN": "stub",
                "TEST_DOWNLOAD": str(downloaded_apk), "TEST_CAPTURE": str(capture),
                "TEST_LATEST": github_latest,
            }
            if candidate:
                env.update(APPROVED_BUILD_NUMBER="123", CM_BUILD_ID="candidate-retry")
                (root / "mobile/build/distribution").mkdir(parents=True)
            else:
                env.update(ZAPSTORE_CATCH_UP_VERSION="1.0.29",
                           ZAPSTORE_CATCH_UP_ARM64_SHA256=hashlib.sha256(self.APK).hexdigest())
            result = subprocess.run(["bash", "-c", "set -euo pipefail\n" + script],
                                    cwd=root, env=env, capture_output=True, text=True)
            calls = json.loads(capture.read_text()) if capture.exists() else []
            leftovers = list(root.glob(".zapstore-publish.*"))
            marker = root / "mobile/build/distribution/zapstore-succeeded"
            return result, calls, leftovers, marker.read_text() if marker.exists() else None

    def test_signer_reads_the_same_local_bytes_that_match_the_trusted_digest(self):
        result, calls, leftovers, _ = self.run_signing_step()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(calls), 2)
        self.assertEqual([call["digest"] for call in calls],
                         [hashlib.sha256(self.APK).hexdigest()] * 2)
        for call in calls:
            self.assertEqual(Path(call["config"]["release_source"]).name,
                             "app-arm64-v8a-release.apk")
            self.assertEqual(call["notes"], "Verified release notes\n")
            self.assertNotIn("match", call["config"])
            self.assertNotIn("release_filter", call["config"])
        self.assertEqual(leftovers, [])

    def test_replaced_apk_is_rejected_before_any_publisher_invocation(self):
        result, calls, leftovers, _ = self.run_signing_step(downloaded=b"replacement APK")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(calls, [])
        self.assertEqual(leftovers, [])

    def test_github_latest_change_stops_before_signing(self):
        result, calls, leftovers, _ = self.run_signing_step(github_latest="1.0.30")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("expected '1.0.29'", result.stdout)
        self.assertEqual(calls, [])
        self.assertEqual(leftovers, [])

    def test_existing_asset_does_not_prevent_catch_up_republishing_the_release(self):
        result, calls, _, _ = self.run_signing_step()
        self.assertEqual(result.returncode, 0, result.stderr)
        signing = next(call for call in calls if "--check" not in call["args"])
        # zsp v0.4.17 otherwise exits when only the kind-3063 asset exists,
        # even though the kind-30063 release still needs publishing.
        self.assertIn("--overwrite-release", signing["args"])

    def test_candidate_retry_republishes_before_recording_success(self):
        result, calls, _, marker = self.run_signing_step(candidate=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        signing = next(call for call in calls if "--check" not in call["args"])
        self.assertIn("--overwrite-release", signing["args"])
        self.assertEqual(marker, "1.0.29\ncandidate-retry\n")


if __name__ == "__main__":
    unittest.main()
