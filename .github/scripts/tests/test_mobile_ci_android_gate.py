"""Runs the Mobile CI gate against each Android App Unit Tests outcome."""

import json
import os
import re
import subprocess
import unittest
from pathlib import Path


WORKFLOW_PATH = (
    Path(__file__).resolve().parents[3] / ".github/workflows/mobile_ci.yaml"
)
JOB = "android-app-unit-tests"
NEEDS_EXPRESSION = re.compile(
    r"\$\{\{ needs\.([\w-]+)\.(?:(result)|outputs\.(\w+)) \}\}"
)


class MobileCiAndroidGateTest(unittest.TestCase):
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
        jobs = json.loads(result.stdout)["jobs"]
        cls.gate = jobs["mobile-ci"]
        cls.scope_outputs = jobs["changes"]["outputs"]
        (cls.step,) = [
            step
            for step in cls.gate["steps"]
            if step.get("name") == "Verify upstream jobs"
        ]

    def _resolve(self, value: str, android_result: str, scopes: dict) -> str:
        """Resolves a step's env value the way GitHub does for the gate."""
        match = NEEDS_EXPRESSION.fullmatch(value)
        # A job missing from the gate's `needs` resolves to an empty string.
        if match is None or match[1] not in self.gate["needs"]:
            return ""
        if match[2]:
            return android_result if match[1] == JOB else "success"
        # So does a scope that `changes` does not pass on from the detector.
        scope = match[3]
        published = "${{ steps.scope.outputs.%s }}" % scope
        if self.scope_outputs.get(scope) != published:
            return ""
        return scopes[scope]

    def _run_gate(
        self, android_result: str, *, android_native: str, app: str = "true"
    ) -> "subprocess.CompletedProcess[str]":
        scopes = {
            "app": app,
            "ios_native": "true",
            "android_native": android_native,
        }
        env = {
            name: self._resolve(value, android_result, scopes)
            for name, value in self.step["env"].items()
        }
        # GitHub runs a step without `shell:` as `bash -e {0}`.
        return subprocess.run(
            ["bash", "-e", "-c", self.step["run"]],
            env={"PATH": os.environ["PATH"], **env},
            check=False,
            text=True,
            capture_output=True,
        )

    def test_android_change_needs_the_tests_to_pass(self) -> None:
        for outcome, passes in (
            ("success", True),
            ("failure", False),
            ("cancelled", False),
            ("skipped", False),
        ):
            with self.subTest(outcome=outcome):
                gate = self._run_gate(outcome, android_native="true")
                self.assertEqual(passes, gate.returncode == 0, gate.stdout)

    def test_other_changes_pass_with_the_tests_skipped(self) -> None:
        for app in ("true", "false"):
            with self.subTest(app=app):
                gate = self._run_gate("skipped", android_native="false", app=app)
                self.assertEqual(0, gate.returncode, gate.stdout)

    def test_a_lost_scope_does_not_excuse_a_skip(self) -> None:
        gate = self._run_gate("skipped", android_native="")
        self.assertEqual(1, gate.returncode, gate.stdout)

    def test_an_unrequired_run_still_blocks_when_it_fails(self) -> None:
        for outcome in ("failure", "cancelled"):
            with self.subTest(outcome=outcome):
                gate = self._run_gate(outcome, android_native="false")
                self.assertEqual(1, gate.returncode, gate.stdout)


if __name__ == "__main__":
    unittest.main()
