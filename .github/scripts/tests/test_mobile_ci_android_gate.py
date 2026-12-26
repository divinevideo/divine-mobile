"""Runs the Mobile CI gate against upstream outcomes, scopes and events."""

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
# The non-`needs` contexts the gate reads. Anything else resolves to "".
CONTEXT_EXPRESSIONS = {
    "${{ github.event_name }}": "event_name",
    "${{ github.event.pull_request.draft }}": "draft",
    "${{ inputs.update_goldens }}": "update_goldens",
}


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

    def _resolve(
        self,
        value: str,
        android_result: str,
        scopes: dict,
        results: dict,
        context: dict,
    ) -> str:
        """Resolves a step's env value the way GitHub does for the gate."""
        if value in CONTEXT_EXPRESSIONS:
            return context.get(CONTEXT_EXPRESSIONS[value], "")
        match = NEEDS_EXPRESSION.fullmatch(value)
        # A job missing from the gate's `needs` resolves to an empty string.
        if match is None or match[1] not in self.gate["needs"]:
            return ""
        if match[2]:
            if match[1] == JOB:
                return android_result
            return results.get(match[1], "success")
        # So does a scope that `changes` does not pass on from the detector.
        scope = match[3]
        published = "${{ steps.scope.outputs.%s }}" % scope
        if self.scope_outputs.get(scope) != published:
            return ""
        return scopes[scope]

    def _run_gate(
        self,
        android_result: str,
        *,
        android_native: str,
        app: str = "true",
        ios_native: str = "true",
        results: "dict | None" = None,
        event_name: str = "pull_request",
        draft: str = "false",
    ) -> "subprocess.CompletedProcess[str]":
        scopes = {
            "app": app,
            "ios_native": ios_native,
            "android_native": android_native,
        }
        # A pull request never runs the web bundle job; the queue does.
        defaults = {} if event_name == "merge_group" else {"web-bundle-size": "skipped"}
        context = {"event_name": event_name, "draft": draft}
        env = {
            name: self._resolve(
                value,
                android_result,
                scopes,
                {**defaults, **(results or {})},
                context,
            )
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


    def test_static_checks_are_required_with_app_scope(self) -> None:
        for outcome, passes in (
            ("success", True),
            ("failure", False),
            ("skipped", False),
        ):
            with self.subTest(outcome=outcome):
                gate = self._run_gate(
                    "success",
                    android_native="true",
                    results={"static-checks": outcome},
                )
                self.assertEqual(passes, gate.returncode == 0, gate.stdout)

    def test_a_required_ios_skip_fails_even_without_app_scope(self) -> None:
        # The native jobs start only behind Static Checks, which follows the
        # app scope. A skip must never read as a pass.
        gate = self._run_gate(
            "skipped",
            android_native="false",
            app="false",
            ios_native="true",
            results={"ios-native-tests": "skipped"},
        )
        self.assertEqual(1, gate.returncode, gate.stdout)

    def test_web_bundle_is_required_in_the_merge_queue_only(self) -> None:
        for event_name, outcome, passes in (
            ("merge_group", "success", True),
            ("merge_group", "skipped", False),
            ("merge_group", "failure", False),
            ("pull_request", "skipped", True),
            ("pull_request", "failure", False),
        ):
            with self.subTest(event=event_name, outcome=outcome):
                gate = self._run_gate(
                    "success",
                    android_native="true",
                    event_name=event_name,
                    results={"web-bundle-size": outcome},
                )
                self.assertEqual(passes, gate.returncode == 0, gate.stdout)

    def test_a_draft_run_is_never_a_merge_verdict(self) -> None:
        # Even when every job it ran passed: the heavy jobs did not run.
        gate = self._run_gate("success", android_native="true", draft="true")
        self.assertEqual(1, gate.returncode, gate.stdout)
        self.assertIn("Draft pull request", gate.stdout)


class MobileCiTriggerTest(unittest.TestCase):
    """Pins the triggers and job conditions the gate's rules rely on."""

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
        workflow = json.loads(result.stdout)
        # YAML 1.1 loads bare `on:` as boolean true.
        cls.triggers = workflow.get("on") or workflow.get("true")
        cls.jobs = workflow["jobs"]

    def test_no_push_trigger(self) -> None:
        # The merge queue's run is each main commit's verdict.
        self.assertNotIn("push", self.triggers)
        self.assertIn("merge_group", self.triggers)

    def test_ready_for_review_starts_a_drafts_full_run(self) -> None:
        self.assertIn("ready_for_review", self.triggers["pull_request"]["types"])

    def test_heavy_jobs_skip_drafts(self) -> None:
        for job in (
            "tests",
            "goldens",
            "ios-native-tests",
            "android-app-unit-tests",
        ):
            with self.subTest(job=job):
                self.assertIn(
                    "!github.event.pull_request.draft", self.jobs[job]["if"]
                )

    def test_native_jobs_wait_for_static_checks(self) -> None:
        for job in ("ios-native-tests", "android-app-unit-tests"):
            with self.subTest(job=job):
                self.assertIn("static-checks", self.jobs[job]["needs"])
                self.assertIn(
                    "needs.static-checks.result == 'success'",
                    self.jobs[job]["if"],
                )
        self.assertEqual("changes", self.jobs["static-checks"]["needs"])
        for removed in ("format", "analyze", "vgv-tag-gate"):
            with self.subTest(removed=removed):
                self.assertNotIn(removed, self.jobs)
                self.assertNotIn(removed, self.jobs["mobile-ci"]["needs"])
        step_runs = "\n".join(
            step.get("run", "") for step in self.jobs["static-checks"]["steps"]
        )
        self.assertIn("skip_very_good_optimization", step_runs)
        self.assertIn("dart format", step_runs)
        self.assertIn("flutter analyze", step_runs)

    def test_test_shards_fail_fast_in_the_merge_queue_only(self) -> None:
        self.assertEqual(
            "${{ github.event_name == 'merge_group' }}",
            self.jobs["tests"]["strategy"]["fail-fast"],
        )

    def test_timing_budget_is_advisory_in_the_merge_queue(self) -> None:
        (step,) = [
            step
            for step in self.jobs["mobile-ci"]["steps"]
            if step.get("name") == "⏱️ Check CI timing budget"
        ]
        self.assertEqual(
            "${{ github.event_name == 'merge_group' }}",
            step["continue-on-error"],
        )


if __name__ == "__main__":
    unittest.main()
