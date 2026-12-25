"""Runs the iOS Native Tests job's project-generation step against stubs.

The step retries `flutter build ios --config-only` only on the two errors a
failing CocoaPods CDN produced: an out-of-date spec repository, when the CDN
served an empty version list for a pod, and the trunk source that could not be
added, when the CDN did not answer at all. The first retry uses the spec index
the last main run saved, the last one a fresh index. Every other failure fails
the step at once.
"""

import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path


WORKFLOW_PATH = (
    Path(__file__).resolve().parents[3] / ".github/workflows/mobile_ci.yaml"
)
STEP_NAME = "Generate the iOS project and install pods"
FLUTTER_CALL = "flutter build ios --config-only --simulator"

STALE_SPECS = (
    "Error: CocoaPods's specs repository is too out-of-date to satisfy "
    "dependencies.\nTo update the CocoaPods specs, run:\n  pod repo update"
)
# What pod install printed in runs 49164437107 and 49164763102, when the CDN
# did not answer and CocoaPods tried to clone its URL as a git repository.
CDN_UNREACHABLE = (
    "    [!] Unable to add a source with url `https://cdn.cocoapods.org/` "
    "named `trunk`.\n"
    "    (/opt/homebrew/bin/git clone https://cdn.cocoapods.org/ -- trunk\n"
    "    fatal: repository 'https://cdn.cocoapods.org/' not found"
)
OTHER_SOURCE = (
    "    [!] Unable to add a source with url "
    "`https://github.com/example/specs.git` named `example-specs`."
)

# Each call takes the next outcome from FLUTTER_OUTCOMES: `stale` and
# `unreachable` print what Flutter printed when the CocoaPods CDN failed,
# `othersource` is a failing spec repository that is not the CDN, `broken` is
# any other failure, `ok` succeeds. Every call also records which spec index
# CocoaPods would read: the marker file of the trunk it finds, or `none`.
FLUTTER_STUB = f"""#!/bin/bash
index=$(cat "$HOME/.cocoapods/repos/trunk/source" 2>/dev/null || echo none)
echo "flutter $* [index: $index]" >> "$CALLS"
count=$(grep -c '^flutter ' "$CALLS")
outcome=$(echo "$FLUTTER_OUTCOMES" | cut -d, -f"$count")
case "$outcome" in
  ok) exit 0 ;;
  stale) cat <<'OUT'
{STALE_SPECS}
OUT
    exit 1 ;;
  unreachable) cat <<'OUT'
{CDN_UNREACHABLE}
OUT
    exit 1 ;;
  othersource) cat <<'OUT'
{OTHER_SOURCE}
OUT
    exit 1 ;;
  broken) echo "Error: Xcode build settings could not be read"; exit 66 ;;
esac
echo "unexpected call $count" >&2
exit 99
"""

RECORDING_STUB = """#!/bin/bash
echo "$(basename "$0") $*" >> "$CALLS"
"""


class MobileCiIosPodRetryTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        result = subprocess.run(
            [
                "ruby",
                "-rjson",
                "-ryaml",
                "-e",
                "puts JSON.generate(YAML.safe_load(File.read(ARGV[0])))",
                str(WORKFLOW_PATH),
            ],
            check=True,
            text=True,
            capture_output=True,
        )
        steps = json.loads(result.stdout)["jobs"]["ios-native-tests"]["steps"]
        (step,) = [step for step in steps if step.get("name") == STEP_NAME]
        cls.script = step["run"]

    def _run(
        self, *outcomes: str, main_index: bool
    ) -> "tuple[subprocess.CompletedProcess, list[str]]":
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            bin_dir = root / "bin"
            bin_dir.mkdir()
            stubs = {"flutter": FLUTTER_STUB}
            stubs.update({name: RECORDING_STUB for name in ("ruby", "sleep")})
            for name, body in stubs.items():
                stub = bin_dir / name
                stub.write_text(body)
                stub.chmod(0o755)
            home = root / "home"
            trunk = home / ".cocoapods/repos/trunk"
            trunk.mkdir(parents=True)
            (trunk / "source").write_text("cdn")
            if main_index:
                fallback = home / "cocoapods-trunk-fallback"
                fallback.mkdir()
                (fallback / "source").write_text("main")
            runner_temp = root / "runner-temp"
            runner_temp.mkdir()
            calls = root / "calls"
            calls.touch()
            # GitHub runs a step without `shell:` as `bash -e {0}`.
            result = subprocess.run(
                ["bash", "-e", "-c", self.script],
                cwd=root,
                env={
                    "PATH": f"{bin_dir}:{os.environ['PATH']}",
                    "HOME": str(home),
                    "RUNNER_TEMP": str(runner_temp),
                    "CALLS": str(calls),
                    "FLUTTER_OUTCOMES": ",".join(outcomes),
                },
                check=False,
                text=True,
                capture_output=True,
            )
            return result, calls.read_text().splitlines()

    def test_succeeds_without_retrying_when_pods_resolve(self) -> None:
        result, calls = self._run("ok", main_index=True)

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertEqual(
            [
                f"{FLUTTER_CALL} [index: cdn]",
                "ruby scripts/ensure_ios_swift_package_floor.rb "
                "ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/"
                "Package.swift",
            ],
            calls,
        )

    def test_retries_with_the_main_index_after_an_out_of_date_error(
        self,
    ) -> None:
        result, calls = self._run("stale", "ok", main_index=True)

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertEqual(
            [f"{FLUTTER_CALL} [index: cdn]", f"{FLUTTER_CALL} [index: main]"],
            calls[:2],
        )
        self.assertTrue(calls[2].startswith("ruby "), calls)
        self.assertEqual(3, len(calls), calls)
        self.assertIn("spec index of the last main run", result.stdout)

    def test_retries_with_the_main_index_when_the_cdn_does_not_answer(
        self,
    ) -> None:
        result, calls = self._run("unreachable", "ok", main_index=True)

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertEqual(
            [f"{FLUTTER_CALL} [index: cdn]", f"{FLUTTER_CALL} [index: main]"],
            calls[:2],
        )
        self.assertTrue(calls[2].startswith("ruby "), calls)

    def test_fails_at_once_when_another_spec_source_cannot_be_added(
        self,
    ) -> None:
        result, calls = self._run("othersource", main_index=True)

        self.assertEqual(1, result.returncode)
        self.assertEqual([f"{FLUTTER_CALL} [index: cdn]"], calls)

    def test_retries_with_a_fresh_index_when_main_saved_none(self) -> None:
        result, calls = self._run("stale", "ok", main_index=False)

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertEqual(
            [
                f"{FLUTTER_CALL} [index: cdn]",
                "sleep 30",
                f"{FLUTTER_CALL} [index: none]",
            ],
            calls[:3],
        )
        self.assertTrue(calls[3].startswith("ruby "), calls)

    def test_fails_at_once_on_any_other_error(self) -> None:
        result, calls = self._run("broken", main_index=True)

        self.assertEqual(66, result.returncode)
        self.assertEqual([f"{FLUTTER_CALL} [index: cdn]"], calls)

    def test_gives_up_after_three_out_of_date_errors(self) -> None:
        result, calls = self._run("stale", "stale", "stale", main_index=True)

        self.assertEqual(1, result.returncode)
        self.assertEqual(
            [
                f"{FLUTTER_CALL} [index: cdn]",
                f"{FLUTTER_CALL} [index: main]",
                "sleep 30",
                f"{FLUTTER_CALL} [index: none]",
            ],
            calls,
        )


if __name__ == "__main__":
    unittest.main()
