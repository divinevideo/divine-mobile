import json
import subprocess
import unittest
from pathlib import Path


WORKFLOW_PATH = (
    Path(__file__).resolve().parents[3] / ".github/workflows/mobile_ci.yaml"
)


class MobileCiNativeDiagnosticsTest(unittest.TestCase):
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
        cls.job = json.loads(result.stdout)["jobs"]["ios-native-tests"]

    def test_retains_native_diagnostics_when_tests_succeed(self) -> None:
        uploads = [
            step
            for step in self.job["steps"]
            if step.get("with", {}).get("name") == "runner-tests-results"
        ]
        self.assertEqual(1, len(uploads))
        upload = uploads[0]
        # A successful native job can still exceed the downstream timing
        # budget, so failure() would discard the evidence needed to diagnose it.
        self.assertEqual("${{ always() }}", upload["if"])
        self.assertTrue(upload["uses"].startswith("actions/upload-artifact@"))
        self.assertEqual(
            [
                "${{ runner.temp }}/RunnerTests.xcresult",
                "${{ runner.temp }}/xcodebuild-test-*.log",
            ],
            upload["with"]["path"].splitlines(),
        )
        self.assertEqual("ignore", upload["with"]["if-no-files-found"])
        self.assertNotIn("continue-on-error", upload)


if __name__ == "__main__":
    unittest.main()
