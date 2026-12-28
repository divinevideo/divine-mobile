"""Runs the Node provenance tests from the Python CI configuration suite.

`ci-config-tests` only runs `python3 -m unittest discover`, so without this
wrapper the Node tests for the preview deploy helper never run in CI.
"""

import json
import os
import shutil
import subprocess
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[3]
NODE_TEST_PATH = (
    Path(__file__).resolve().parent / "mobile_preview_provenance.test.cjs"
)
PREVIEW_BUILD_WORKFLOW_PATH = (
    ROOT / ".github/workflows/mobile_pr_preview_build.yml"
)
MERGEABILITY_WORKFLOW_PATH = (
    ROOT / ".github/workflows/mergeability_check.yml"
)


def _load_yaml(path: Path) -> dict:
    rendered = subprocess.check_output(
        [
            "ruby",
            "-ryaml",
            "-rjson",
            "-e",
            "puts JSON.generate(YAML.safe_load_file(ARGV[0], aliases: true))",
            str(path),
        ],
        text=True,
    )
    return json.loads(rendered)


class MobilePreviewProvenanceNodeTest(unittest.TestCase):
    def test_node_provenance_suite_passes(self) -> None:
        node = shutil.which("node")
        if node is None:
            if os.environ.get("CI"):
                self.fail("node is required in CI to run the provenance tests")
            self.skipTest("node is not installed")

        result = subprocess.run(
            [node, "--test", str(NODE_TEST_PATH)],
            check=False,
            capture_output=True,
            text=True,
        )

        self.assertEqual(
            result.returncode,
            0,
            msg=f"node --test failed:\n{result.stdout}\n{result.stderr}",
        )


class MobilePrPreviewBuildContractTest(unittest.TestCase):
    def test_preview_build_excludes_non_web_mobile_paths(self) -> None:
        wf = _load_yaml(PREVIEW_BUILD_WORKFLOW_PATH)
        triggers = wf.get("on") or wf.get("true")
        paths = triggers["pull_request"]["paths"]
        self.assertEqual(paths[0], "mobile/**")
        self.assertIn(".github/workflows/mobile_pr_preview_build.yml", paths)
        for excluded in (
            "!mobile/test/**",
            "!mobile/integration_test/**",
            "!mobile/e2e/**",
            "!mobile/docs/**",
            "!mobile/ios/**",
            "!mobile/android/**",
            "!mobile/macos/**",
            "!mobile/windows/**",
            "!mobile/linux/**",
            "!mobile/packages/*/test/**",
            "!mobile/packages/*/example/**",
            "!mobile/**/*.md",
        ):
            self.assertIn(excluded, paths)

    def test_mergeability_workflow_cancels_superseded_runs(self) -> None:
        wf = _load_yaml(MERGEABILITY_WORKFLOW_PATH)
        self.assertEqual(
            wf["concurrency"],
            {
                "group": "${{ github.workflow }}-${{ github.ref }}",
                "cancel-in-progress": True,
            },
        )


if __name__ == "__main__":
    unittest.main()
