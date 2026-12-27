"""Tests for Desktop CI workflow triggers and macOS/Windows scope gating."""

from __future__ import annotations

import json
import os
import re
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
WORKFLOW_PATH = ROOT / ".github/workflows/desktop_ci.yaml"
SCRIPT_PATH = ROOT / "mobile/scripts/ci/detect_desktop_ci_scope.sh"
MACOS_PBXPROJ_PATH = ROOT / "mobile/macos/Runner.xcodeproj/project.pbxproj"

FAKE_GH_SCRIPT = r"""#!/usr/bin/env bash
set -euo pipefail

if [ -n "${FAKE_GH_LOG:-}" ]; then
  printf '%s\n' "$*" >> "$FAKE_GH_LOG"
fi

case "$*" in
  *"/compare/"*)
    if [ "${FAKE_COMPARE_FAIL:-0}" = "1" ]; then
      echo "simulated compare api error" >&2
      exit 1
    fi
    if [ -n "${FAKE_CHANGED_FILES:-}" ]; then
      printf '%s\n' "$FAKE_CHANGED_FILES"
    fi
    ;;
  *"/files"*)
    if [ "${FAKE_FILES_FAIL:-0}" = "1" ]; then
      echo "simulated files api error" >&2
      exit 1
    fi
    if [ -n "${FAKE_CHANGED_FILES:-}" ]; then
      printf '%s\n' "$FAKE_CHANGED_FILES"
    fi
    ;;
  *"/pulls/"*)
    if [ "${FAKE_META_FAIL:-0}" = "1" ]; then
      echo "simulated meta api error" >&2
      exit 1
    fi
    printf '%s\t%s\n' "${FAKE_CHANGED_TOTAL:-0}" "${FAKE_API_HAS_LABEL:-false}"
    ;;
  *)
    echo "Unexpected gh invocation: $*" >&2
    exit 2
    ;;
esac
"""


class DesktopCiWorkflowContractTest(unittest.TestCase):
    def _load_workflow(self):
        rendered = subprocess.check_output(
            [
                "ruby",
                "-ryaml",
                "-rjson",
                "-e",
                "puts JSON.generate(YAML.safe_load_file(ARGV[0], aliases: true))",
                str(WORKFLOW_PATH),
            ],
            text=True,
        )
        return json.loads(rendered)

    def test_workflow_triggers_and_scope_job_wiring(self):
        wf = self._load_workflow()
        # YAML 1.1 loads bare `on:` as boolean True (`"true"` in JSON keys).
        triggers = wf.get("on") or wf.get("true")
        self.assertIsNotNone(triggers)
        pr = triggers["pull_request"]
        self.assertEqual(pr["branches"], ["main"])
        self.assertEqual(
            pr["types"],
            ["opened", "synchronize", "reopened", "labeled", "ready_for_review"],
        )
        self.assertIn("mobile/**", pr["paths"])
        self.assertIn(".github/workflows/desktop_ci.yaml", pr["paths"])

        push = triggers["push"]
        self.assertEqual(push["branches"], ["main"])
        self.assertIn("mobile/**", push["paths"])
        self.assertIn(".github/workflows/desktop_ci.yaml", push["paths"])
        for script in ("install_apt_packages.sh", "use_ubuntu_archive_mirror.py"):
            self.assertIn(f".github/scripts/{script}", pr["paths"])
            self.assertIn(f".github/scripts/{script}", push["paths"])
        self.assertIn("workflow_dispatch", triggers)
        self.assertEqual(triggers["schedule"], [{"cron": "47 7 * * *"}])
        self.assertEqual(
            wf["concurrency"],
            {
                "group": (
                    "${{ github.workflow }}-${{ github.event_name }}"
                    "-${{ github.ref }}-"
                    "${{ github.event_name == 'push' && github.sha || '' }}"
                ),
                "cancel-in-progress": True,
            },
        )

        scope_job = wf["jobs"]["scope"]
        self.assertEqual(scope_job["runs-on"], "ubuntu-24.04")
        self.assertEqual(
            scope_job["permissions"],
            {"contents": "read", "pull-requests": "read"},
        )
        self.assertIn("run_macos_windows", scope_job["outputs"])
        self.assertIn("matrix", scope_job["outputs"])
        (detect_step,) = [
            step for step in scope_job["steps"] if step.get("id") == "scope"
        ]
        self.assertEqual(
            detect_step["env"]["PUSH_BEFORE_SHA"],
            "${{ github.event.before }}",
        )
        self.assertEqual(
            detect_step["env"]["PUSH_AFTER_SHA"],
            "${{ github.sha }}",
        )

        build_job = wf["jobs"]["build"]
        self.assertEqual(build_job["needs"], "scope")
        self.assertEqual(build_job["if"], "${{ !github.event.pull_request.draft }}")
        self.assertEqual(
            build_job["strategy"]["matrix"],
            "${{ fromJSON(needs.scope.outputs.matrix) }}",
        )


class DesktopCiScopeDetectorTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory(prefix="desktop_ci_scope_")
        self.sandbox = Path(self._tmp.name)
        self.bin_dir = self.sandbox / "bin"
        self.bin_dir.mkdir(parents=True)
        fake_gh = self.bin_dir / "gh"
        fake_gh.write_text(FAKE_GH_SCRIPT, encoding="utf-8")
        fake_gh.chmod(fake_gh.stat().st_mode | stat.S_IXUSR)

    def tearDown(self):
        self._tmp.cleanup()

    def _run(
        self,
        *,
        event: str,
        pr_number: str = "12491",
        pr_has_label: str = "false",
        push_before_sha: str = "1111111111111111111111111111111111111111",
        push_after_sha: str = "2222222222222222222222222222222222222222",
        changed_files: list[str] | None = None,
        changed_total: str | int | None = None,
        api_has_label: str = "false",
        meta_fail: bool = False,
        files_fail: bool = False,
        compare_fail: bool = False,
    ):
        output_file = self.sandbox / "github-output"
        if output_file.exists():
            output_file.unlink()
        gh_log = self.sandbox / "gh-log"
        if gh_log.exists():
            gh_log.unlink()

        files = changed_files or []
        total = len(files) if changed_total is None else changed_total
        env = os.environ.copy()
        env.update(
            {
                "PATH": f"{self.bin_dir}:{env.get('PATH', '')}",
                "GITHUB_EVENT_NAME": event,
                "GITHUB_REPOSITORY": "divinevideo/divine-mobile",
                "GITHUB_OUTPUT": str(output_file),
                "PR_NUMBER": pr_number,
                "PR_HAS_DESKTOP_LABEL": pr_has_label,
                "PUSH_BEFORE_SHA": push_before_sha,
                "PUSH_AFTER_SHA": push_after_sha,
                "FAKE_GH_LOG": str(gh_log),
                "FAKE_CHANGED_FILES": "\n".join(files),
                "FAKE_CHANGED_TOTAL": str(total),
                "FAKE_API_HAS_LABEL": api_has_label,
                "FAKE_META_FAIL": "1" if meta_fail else "0",
                "FAKE_FILES_FAIL": "1" if files_fail else "0",
                "FAKE_COMPARE_FAIL": "1" if compare_fail else "0",
            }
        )
        proc = subprocess.run(
            ["bash", str(SCRIPT_PATH)],
            env=env,
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(proc.returncode, 0, f"stdout={proc.stdout}\nstderr={proc.stderr}")
        outputs = {}
        for line in output_file.read_text(encoding="utf-8").splitlines():
            key, val = line.split("=", 1)
            outputs[key] = val
        matrix = json.loads(outputs["matrix"])
        platforms = [entry["platform"] for entry in matrix["include"]]
        gh_calls = (
            gh_log.read_text(encoding="utf-8").splitlines() if gh_log.exists() else []
        )
        return outputs["run_macos_windows"], platforms, gh_calls, proc.stdout

    def test_schedule_and_workflow_dispatch_always_run_full_matrix(self):
        for event in ("schedule", "workflow_dispatch"):
            with self.subTest(event=event):
                run_mw, platforms, gh_calls, _ = self._run(event=event)
                self.assertEqual(run_mw, "true")
                self.assertEqual(platforms, ["linux", "windows", "macos"])
                self.assertEqual(gh_calls, [])

    def test_non_desktop_push_runs_linux_only(self):
        run_mw, platforms, gh_calls, _ = self._run(
            event="push",
            changed_files=[
                "mobile/lib/screens/feed/feed_screen.dart\t",
                "mobile/test/screens/feed/feed_screen_test.dart\t",
                "mobile/android/app/build.gradle.kts\t",
                "mobile/ios/Runner/Info.plist\t",
            ],
        )
        self.assertEqual(run_mw, "false")
        self.assertEqual(platforms, ["linux"])
        self.assertEqual(len(gh_calls), 1)
        self.assertIn("/compare/", gh_calls[0])

    def test_desktop_push_and_rename_run_full_matrix(self):
        for label, files in (
            ("direct_desktop_path", ["mobile/macos/Runner/Info.plist\t"]),
            ("renamed_desktop_path", ["docs/archived.txt\tmobile/windows/runner/main.cpp"]),
        ):
            with self.subTest(case=label):
                run_mw, platforms, gh_calls, _ = self._run(
                    event="push",
                    changed_files=files,
                )
                self.assertEqual(run_mw, "true")
                self.assertEqual(platforms, ["linux", "windows", "macos"])
                self.assertEqual(len(gh_calls), 1)

    def test_pr_with_ci_desktop_label_runs_full_matrix(self):
        run_mw, platforms, gh_calls, _ = self._run(
            event="pull_request",
            pr_has_label="true",
            changed_files=["mobile/lib/main.dart\t"],
        )
        self.assertEqual(run_mw, "true")
        self.assertEqual(platforms, ["linux", "windows", "macos"])
        self.assertEqual(gh_calls, [])

        # Defense in depth: API metadata also reports ci:desktop label.
        run_mw, platforms, _, _ = self._run(
            event="pull_request",
            pr_has_label="false",
            api_has_label="true",
            changed_files=["mobile/lib/main.dart\t"],
        )
        self.assertEqual(run_mw, "true")
        self.assertEqual(platforms, ["linux", "windows", "macos"])

    def test_non_desktop_pr_runs_linux_only(self):
        non_desktop_files = [
            "mobile/lib/screens/feed/feed_screen.dart\t",
            "mobile/test/screens/feed/feed_screen_test.dart\t",
            "mobile/android/app/build.gradle.kts\t",
            "mobile/ios/Runner/Info.plist\t",
            "mobile/packages/models/lib/video.dart\t",
            "mobile/packages/image_metadata_stripper/example/macos/Runner.swift\t",
            "mobile/lib/file with spaces.dart\t",
        ]
        run_mw, platforms, gh_calls, _ = self._run(
            event="pull_request",
            changed_files=non_desktop_files,
        )
        self.assertEqual(run_mw, "false")
        self.assertEqual(platforms, ["linux"])
        self.assertEqual(len(gh_calls), 2)

    def test_every_desktop_affecting_path_runs_full_matrix(self):
        desktop_paths = [
            "mobile/macos/Runner/Info.plist",
            "mobile/ios/Runner/ShaderVideoEffect.swift",
            "mobile/ios/Runner/NostrSandboxFilePanel.swift",
            "mobile/windows/runner/main.cpp",
            "mobile/linux/my_application.cc",
            "mobile/scripts/desktop/build_unsigned_macos.sh",
            "mobile/pubspec.yaml",
            "mobile/pubspec.lock",
            "mobile/packages/divine_video_player/lib/player.dart",
            "mobile/packages/divine_camera/lib/camera.dart",
            "mobile/lib/services/file_storage_transaction.dart",
            "mobile/lib/services/windows_secure_storage.dart",
            "mobile/lib/services/pending_verification_service.dart",
            "mobile/lib/ui/macos_menu_bar.dart",
            "mobile/test/tools/unsigned_macos_build_test.dart",
            "mobile/test/tools/macos_distribution_validation_test.dart",
            "mobile/test/services/file_storage_transaction_test.dart",
            "mobile/test/services/windows_secure_storage_pending_verification_test.dart",
            "mobile/test/services/windows_secure_storage_native_smoke.dart",
            ".github/workflows/desktop_ci.yaml",
            "mobile/scripts/ci/detect_desktop_ci_scope.sh",
            "mobile/packages/image_metadata_stripper/macos/Classes/Stripper.swift",
            "mobile/packages/background_uploader/darwin/Classes/Uploader.swift",
            "mobile/packages/models/pubspec.yaml",
        ]
        for path in desktop_paths:
            with self.subTest(path=path):
                run_mw, platforms, _, _ = self._run(
                    event="pull_request",
                    changed_files=["mobile/lib/main.dart\t", f"{path}\t"],
                )
                self.assertEqual(run_mw, "true")
                self.assertEqual(platforms, ["linux", "windows", "macos"])

    def test_all_macos_pbxproj_shared_ios_files_run_full_matrix(self):
        pbxproj = MACOS_PBXPROJ_PATH.read_text(encoding="utf-8")
        shared_paths = sorted(
            {
                "mobile/" + match.removeprefix("../")
                for match in re.findall(r'\.\./ios/[^";\s]+', pbxproj)
            }
        )
        self.assertGreater(
            len(shared_paths),
            0,
            "Expected macOS Runner project.pbxproj to reference shared ../ios/ files",
        )
        for path in shared_paths:
            with self.subTest(path=path):
                run_mw, platforms, _, _ = self._run(
                    event="pull_request",
                    changed_files=[f"{path}\t"],
                )
                self.assertEqual(run_mw, "true")
                self.assertEqual(platforms, ["linux", "windows", "macos"])

    def test_renaming_out_of_desktop_path_runs_full_matrix(self):
        run_mw, platforms, _, _ = self._run(
            event="pull_request",
            changed_files=["docs/archived.txt\tmobile/macos/Runner/Info.plist"],
        )
        self.assertEqual(run_mw, "true")
        self.assertEqual(platforms, ["linux", "windows", "macos"])

    def test_fail_closed_cases_run_full_matrix(self):
        cases = [
            ("missing_pr_number", {"event": "pull_request", "pr_number": ""}),
            ("non_numeric_pr_number", {"event": "pull_request", "pr_number": "abc"}),
            ("meta_api_failure", {"event": "pull_request", "meta_fail": True}),
            ("non_numeric_changed_total", {"event": "pull_request", "changed_total": "null"}),
            ("zero_changed_files", {"event": "pull_request", "changed_total": 0}),
            ("at_300_file_cap", {"event": "pull_request", "changed_total": 300}),
            ("over_3000_file_cap", {"event": "pull_request", "changed_total": 3500}),
            (
                "files_api_failure",
                {"event": "pull_request", "changed_total": 2, "files_fail": True},
            ),
            (
                "truncated_file_list",
                {
                    "event": "pull_request",
                    "changed_total": 5,
                    "changed_files": ["mobile/lib/a.dart\t", "mobile/lib/b.dart\t"],
                },
            ),
            ("unknown_event", {"event": "merge_group"}),
            (
                "push_missing_before_sha",
                {"event": "push", "push_before_sha": "", "changed_files": ["mobile/lib/a.dart\t"]},
            ),
            (
                "push_zero_before_sha",
                {
                    "event": "push",
                    "push_before_sha": "0" * 40,
                    "changed_files": ["mobile/lib/a.dart\t"],
                },
            ),
            (
                "push_missing_after_sha",
                {"event": "push", "push_after_sha": "", "changed_files": ["mobile/lib/a.dart\t"]},
            ),
            (
                "push_compare_api_failure",
                {"event": "push", "compare_fail": True, "changed_files": ["mobile/lib/a.dart\t"]},
            ),
            (
                "push_zero_changed_files",
                {"event": "push", "changed_files": []},
            ),
            (
                "push_at_300_file_cap",
                {
                    "event": "push",
                    "changed_files": [f"mobile/lib/f{i}.dart\t" for i in range(300)],
                },
            ),
        ]
        for label, kwargs in cases:
            with self.subTest(case=label):
                run_mw, platforms, _, _ = self._run(**kwargs)
                self.assertEqual(run_mw, "true")
                self.assertEqual(platforms, ["linux", "windows", "macos"])


if __name__ == "__main__":
    unittest.main()
