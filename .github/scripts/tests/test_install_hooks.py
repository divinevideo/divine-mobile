"""Behavioural tests for scripts/install-hooks.sh and the hooks it installs.

The installer puts a thin shim in the hooks directory every worktree shares.
At run time the shim execs the tracked scripts/hooks/<name> of the worktree git
invoked it from, so each worktree runs the checks its own branch carries and
no worktree rewrites the hooks another is using.
"""

import os
import shutil
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[3]
INSTALLER = REPO_ROOT / "scripts" / "install-hooks.sh"
TRACKED_HOOKS = REPO_ROOT / "scripts" / "hooks"
HOOKS = ("pre-commit", "pre-push")

COMMIT = ("-c", "user.name=Test", "-c", "user.email=test@example.invalid")


def run(cmd, cwd, env, **kwargs):
    return subprocess.run(cmd, cwd=cwd, env=env, capture_output=True, text=True, **kwargs)


def fake_hook(marker, status=0):
    # Records what the shim handed it: its own path, argv, stdin, cwd.
    return (
        "#!/bin/bash\n"
        f'echo "ran {marker} from $0 args=$* cwd=$PWD"\n'
        'if [ ! -t 0 ]; then echo "stdin=$(cat)"; fi\n'
        f"exit {status}\n"
    )


class InstallHooksTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.root = Path(self._tmp.name) / "repo"
        (self.root / "scripts" / "hooks").mkdir(parents=True)
        (self.root / "mobile").mkdir()
        (self.root / "mobile" / ".gitkeep").touch()
        filter_path = Path("mobile/scripts/lib/dart_code_only.awk")
        (self.root / filter_path).parent.mkdir(parents=True)
        shutil.copy(REPO_ROOT / filter_path, self.root / filter_path)
        shutil.copy(INSTALLER, self.root / "scripts" / "install-hooks.sh")
        for name in HOOKS:
            self.write_tracked_hook(name, fake_hook(f"main-{name}"))

        # The installer only checks that `mise` is on PATH; it never calls it.
        # A stub keeps this test runnable on runners that do not install mise.
        self.bin = Path(self._tmp.name) / "bin"
        self.bin.mkdir()
        mise = self.bin / "mise"
        mise.write_text("#!/bin/sh\nexit 0\n")
        mise.chmod(mise.stat().st_mode | stat.S_IEXEC)

        # Git exports GIT_DIR and friends to hooks, `git rebase -x` and
        # `git bisect run`. Inherited, they point `git init` and the installer
        # at the enclosing repository, which then gets its real hooks
        # overwritten, so drop them along with the caller's git config.
        env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        env["PATH"] = f"{self.bin}{os.pathsep}{env['PATH']}"
        env["GIT_CONFIG_GLOBAL"] = os.devnull
        env["GIT_CONFIG_NOSYSTEM"] = "1"
        # A commit starts a detached `git maintenance run --auto` that can still be
        # writing into .git/objects when the temporary directory is removed.
        env["GIT_CONFIG_COUNT"] = "1"
        env["GIT_CONFIG_KEY_0"] = "maintenance.auto"
        env["GIT_CONFIG_VALUE_0"] = "false"
        self.env = env

        self.git("init", "-q", "-b", "main")
        self.commit_all("init")

    def git(self, *args, cwd=None):
        return subprocess.run(
            ["git", *args],
            cwd=cwd or self.root,
            env=self.env,
            check=True,
            capture_output=True,
            text=True,
        )

    def commit_all(self, message, cwd=None):
        self.git("add", "-A", cwd=cwd)
        self.git(*COMMIT, "commit", "-q", "--allow-empty", "-m", message, cwd=cwd)

    def write_tracked_hook(self, name, body, root=None):
        path = (root or self.root) / "scripts" / "hooks" / name
        path.write_text(body)
        return path

    def hooks_dir(self):
        return self.root / ".git" / "hooks"

    def install(self, cwd=None, env=None):
        result = run(["bash", "scripts/install-hooks.sh"], cwd or self.root, env or self.env)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        return result

    def add_worktree(self, branch="feature"):
        linked = Path(self._tmp.name) / branch
        self.git("worktree", "add", "-q", "-b", branch, str(linked))
        return linked

    def run_hook(self, name, cwd=None, stdin=None):
        # Executed the way git runs it, so a hook that lost its executable bit
        # fails here rather than passing under an explicit `bash`.
        argv = [str(self.hooks_dir() / name)]
        if name == "pre-push":
            argv += ["origin", "https://example.invalid"]
        return subprocess.run(
            argv,
            cwd=cwd or self.root,
            env=self.env,
            input=stdin,
            stdin=None if stdin is not None else subprocess.DEVNULL,
            capture_output=True,
            text=True,
        )

    def test_installed_hooks_run_the_worktrees_tracked_script(self):
        self.install()

        for name in HOOKS:
            with self.subTest(hook=name):
                result = self.run_hook(name)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertIn(f"ran main-{name}", result.stdout)
                self.assertIn(str(self.root / "scripts" / "hooks" / name), result.stdout)

    def test_each_worktree_runs_its_own_branchs_hooks(self):
        self.install()
        linked = self.add_worktree()
        for name in HOOKS:
            self.write_tracked_hook(name, fake_hook(f"feature-{name}"), root=linked)
        self.commit_all("feature hooks", cwd=linked)

        for name in HOOKS:
            with self.subTest(hook=name):
                self.assertIn(f"ran main-{name}", self.run_hook(name).stdout)
                self.assertIn(f"ran feature-{name}", self.run_hook(name, cwd=linked).stdout)

    def test_an_edit_to_a_tracked_hook_applies_without_reinstalling(self):
        self.install()
        self.write_tracked_hook("pre-commit", fake_hook("edited"))

        self.assertIn("ran edited", self.run_hook("pre-commit").stdout)

    def test_hook_exit_status_reaches_git(self):
        self.install()
        for name in HOOKS:
            self.write_tracked_hook(name, fake_hook(name, status=7))

        for name in HOOKS:
            with self.subTest(hook=name):
                self.assertEqual(self.run_hook(name).returncode, 7)

    def test_arguments_and_stdin_reach_the_tracked_script(self):
        # git feeds pre-push the refs being pushed on stdin.
        self.install()

        result = self.run_hook("pre-push", stdin="refs/heads/x abc refs/heads/x def\n")

        self.assertIn("args=origin https://example.invalid", result.stdout)
        self.assertIn("stdin=refs/heads/x abc refs/heads/x def", result.stdout)

    def test_missing_tracked_script_warns_and_lets_git_continue(self):
        # A branch older than scripts/hooks/ has nothing to run.
        self.install()
        shutil.rmtree(self.root / "scripts" / "hooks")

        for name in HOOKS:
            with self.subTest(hook=name):
                result = self.run_hook(name)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertIn(f"no scripts/hooks/{name}", result.stderr)

    def test_installing_from_any_worktree_writes_identical_shims(self):
        # Worktrees on different branches must not keep re-writing each
        # other's hooks, so the shim may not depend on the installing tree.
        self.install()
        first = {name: (self.hooks_dir() / name).read_bytes() for name in HOOKS}
        linked = self.add_worktree()
        with (linked / "scripts" / "install-hooks.sh").open("a") as installer:
            installer.write("\n# a comment only this branch has\n")

        self.install(cwd=linked)

        for name in HOOKS:
            with self.subTest(hook=name):
                self.assertEqual((self.hooks_dir() / name).read_bytes(), first[name])

    def test_shims_carry_no_checks_of_their_own(self):
        self.install()

        for name in HOOKS:
            with self.subTest(hook=name):
                body = (self.hooks_dir() / name).read_text()
                self.assertIn(f'HOOK_SCRIPT="$REPO_ROOT/scripts/hooks/{name}"', body)
                self.assertIn('exec bash "$HOOK_SCRIPT" "$@"', body)
                self.assertNotIn("mise", body)
                self.assertNotIn("@HOOK_NAME@", body)

    def test_reinstall_leaves_a_running_hook_its_original_script(self):
        (self.hooks_dir() / "pre-push").write_text("#!/bin/bash\n# pre-shim hook\n")
        hook = self.hooks_dir() / "pre-push"

        # bash reads a hook it is running through an open descriptor like this.
        with hook.open("rb") as running:
            original = hook.read_bytes()
            self.install()

            self.assertNotEqual(hook.read_bytes(), original)
            self.assertEqual(running.read(), original)

    def test_installs_into_the_right_hooks_dir_under_an_exported_cdpath(self):
        # With CDPATH set, `cd .git` can land in a same-named directory
        # elsewhere and print where it went.
        decoy = Path(self._tmp.name) / "decoy"
        (decoy / ".git" / "hooks").mkdir(parents=True)
        linked = self.add_worktree()
        env = {**self.env, "CDPATH": str(decoy)}

        self.install(cwd=linked, env=env)

        self.assertEqual(list((decoy / ".git" / "hooks").iterdir()), [])
        self.assertIn("ran main-pre-commit", self.run_hook("pre-commit").stdout)

    def test_installed_hooks_are_readable_and_runnable_by_everyone(self):
        previous = os.umask(0o022)
        self.addCleanup(os.umask, previous)

        self.install()

        for name in HOOKS:
            with self.subTest(hook=name):
                mode = stat.S_IMODE((self.hooks_dir() / name).stat().st_mode)
                self.assertEqual(mode, 0o755, oct(mode))

    def test_install_leaves_nothing_behind_but_the_hooks(self):
        self.install()

        installed = sorted(
            p.name
            for p in self.hooks_dir().iterdir()
            if not p.name.endswith(".sample")
        )
        self.assertEqual(installed, sorted(HOOKS))

    def test_failed_install_leaves_no_staging_files(self):
        # A chmod that fails stops the install after staging has started.
        broken = Path(self._tmp.name) / "broken-bin"
        broken.mkdir()
        (broken / "chmod").write_text("#!/bin/sh\nexit 1\n")
        (broken / "chmod").chmod(0o755)
        env = {**self.env, "PATH": f"{broken}{os.pathsep}{self.env['PATH']}"}

        result = run(["bash", "scripts/install-hooks.sh"], self.root, env)

        self.assertNotEqual(result.returncode, 0, result.stdout + result.stderr)
        staged = [
            p.name
            for p in self.hooks_dir().iterdir()
            if p.name.startswith(".install-hooks.")
        ]
        self.assertEqual(staged, [])

    def test_real_tracked_hooks_pass_when_there_is_nothing_to_check(self):
        # The repo's actual hooks, through the shim: pre-commit with nothing
        # staged and pre-push with no Dart changes need no Flutter test cache.
        for name in HOOKS:
            shutil.copy(TRACKED_HOOKS / name, self.root / "scripts" / "hooks" / name)
        self.commit_all("real hooks")
        self.git("update-ref", "refs/remotes/origin/main", "HEAD")
        unavailable_cache = Path(self._tmp.name) / "unavailable-cache"
        unavailable_cache.touch()
        self.env["XDG_CACHE_HOME"] = str(unavailable_cache)
        self.install()

        for name in HOOKS:
            with self.subTest(hook=name):
                result = self.run_hook(name)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_pre_push_scopes_tmpdir_to_flutter_tests(self):
        shutil.copy(TRACKED_HOOKS / "pre-push", self.root / "scripts" / "hooks")
        self.git("update-ref", "refs/remotes/origin/main", "HEAD")
        for path in ("lib/l10n/app_en.arb", "test/example_test.dart"):
            fixture = self.root / "mobile" / path
            fixture.parent.mkdir(parents=True)
            fixture.touch()
        self.commit_all("changed ARB and Dart files")

        cache = Path(self._tmp.name) / "cache root"
        system_tmp = Path(self._tmp.name) / "system temp"
        system_tmp.mkdir()
        self.env.update(XDG_CACHE_HOME=str(cache), TMPDIR=str(system_tmp))
        mise = self.bin / "mise"
        mise.write_text(
            '#!/bin/sh\n'
            '[ -d "$TMPDIR" ] || exit 1\n'
            'printf "mise %s uses %s\\n" "$*" "$TMPDIR"\n'
        )
        self.install()

        result = self.run_hook("pre-push")

        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        calls = [line for line in result.stdout.splitlines() if line.startswith("mise ")]
        test_tmp = cache / "divine-flutter-tmp"
        self.assertEqual(
            calls,
            [
                f"mise exec -- flutter test test/l10n/arb_consistency_test.dart uses {test_tmp}",
                f"mise exec -- flutter analyze lib test integration_test uses {system_tmp}",
                "mise exec -- flutter test --exclude-tags integration "
                f"test/example_test.dart uses {test_tmp}",
            ],
        )

    def commit_test_files(self, *paths):
        shutil.copy(TRACKED_HOOKS / "pre-push", self.root / "scripts" / "hooks")
        self.git("update-ref", "refs/remotes/origin/main", "HEAD")
        for path in paths:
            fixture = self.root / "mobile" / path
            fixture.parent.mkdir(parents=True, exist_ok=True)
            fixture.touch()
        self.commit_all("changed test files")
        self.env["XDG_CACHE_HOME"] = str(Path(self._tmp.name) / "cache")
        self.install()

    def push_test_runs(self, failing_dir="", status=1):
        # Replaces `mise`: every call passes except `flutter test`, which prints
        # the directory it runs in and exits with status there when that is
        # failing_dir.
        (self.bin / "mise").write_text(
            "#!/bin/sh\n"
            'case "$*" in *"flutter test"*) ;; *) exit 0 ;; esac\n'
            'echo "tests in ${PWD##*/}: $*"\n'
            f'[ "${{PWD##*/}}" != "{failing_dir}" ] || exit {status}\n'
        )
        result = self.run_hook("pre-push")
        runs = [line for line in result.stdout.splitlines() if line.startswith("tests in ")]
        return result, runs

    def test_pre_push_runs_package_tests_from_inside_each_package(self):
        self.commit_test_files(
            "test/example_test.dart",
            "packages/alpha/test/a_test.dart",
            "packages/alpha/test/src/b_test.dart",
            "packages/alpha_beta/test/c_test.dart",
        )

        result, runs = self.push_test_runs()

        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        command = "exec -- flutter test --exclude-tags integration"
        self.assertEqual(
            runs,
            [
                f"tests in mobile: {command} test/example_test.dart",
                f"tests in alpha: {command} test/a_test.dart test/src/b_test.dart",
                f"tests in alpha_beta: {command} test/c_test.dart",
            ],
        )

    def test_pre_push_skips_the_app_run_when_only_a_package_changed(self):
        self.commit_test_files("packages/alpha/test/a_test.dart")

        result, runs = self.push_test_runs()

        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(
            runs,
            [
                "tests in alpha: exec -- flutter test --exclude-tags integration "
                "test/a_test.dart"
            ],
        )

    def test_pre_push_blocks_when_any_test_run_fails(self):
        self.commit_test_files(
            "test/example_test.dart",
            "packages/alpha/test/a_test.dart",
            "packages/beta/test/b_test.dart",
        )

        # A later run that passes must not hide an earlier failure.
        for failing_dir in ("mobile", "alpha", "beta"):
            with self.subTest(failing_dir=failing_dir):
                result, runs = self.push_test_runs(failing_dir)

                self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                self.assertEqual(len(runs), 3)

    def test_pre_push_leaves_out_integration_tagged_files(self):
        tagged = ("test/manual/a_test.dart", "packages/alpha/test/b_test.dart")
        self.commit_test_files(*tagged, "packages/alpha/test/c_test.dart")
        for path in tagged:
            (self.root / "mobile" / path).write_text("@Tags(['integration'])\nlibrary;\n")

        result, runs = self.push_test_runs()

        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(
            runs,
            [
                "tests in alpha: exec -- flutter test --exclude-tags integration "
                "test/c_test.dart"
            ],
        )
        for skipped in ("test/manual/a_test.dart", "test/b_test.dart"):
            self.assertIn(f"Skipping integration-tagged {skipped}", result.stdout)

    def test_pre_push_recognizes_multiline_integration_annotations(self):
        path = "packages/alpha/test/a_test.dart"
        self.commit_test_files(path)
        (self.root / "mobile" / path).write_text(
            '@Tags([\n  "skip_very_good_optimization",\n  "integration",\n])\nlibrary;\n'
        )

        result, runs = self.push_test_runs()

        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(runs, [])

    def test_pre_push_runs_files_tagged_without_integration(self):
        path = "test/schema_test.dart"
        self.commit_test_files(path)
        (self.root / "mobile" / path).write_text(
            "@Tags(['skip_very_good_optimization'])\nlibrary;\n"
        )

        result, runs = self.push_test_runs()

        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(
            runs,
            [
                "tests in mobile: exec -- flutter test --exclude-tags integration "
                "test/schema_test.dart"
            ],
        )

    def test_pre_push_runs_files_whose_tag_only_contains_integration(self):
        # Dart joins adjacent string literals, so these tags are
        # `integration_smoke` and `smoke_integration`.
        path = "test/example_test.dart"
        self.commit_test_files(path)
        for tags in ("'integration' '_smoke'", "'smoke_' 'integration'"):
            with self.subTest(tags=tags):
                (self.root / "mobile" / path).write_text(
                    f"@Tags([{tags}])\nlibrary;\n"
                )

                result, runs = self.push_test_runs()

                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertEqual(
                    runs,
                    [
                        "tests in mobile: exec -- flutter test --exclude-tags "
                        "integration test/example_test.dart"
                    ],
                )

    def test_pre_push_leaves_out_files_tagged_with_a_raw_integration_string(self):
        path = "test/example_test.dart"
        self.commit_test_files(path)
        (self.root / "mobile" / path).write_text(
            "@Tags(['skip_very_good_optimization', r'integration'])\nlibrary;\n"
        )

        result, runs = self.push_test_runs()

        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(runs, [])

    def test_pre_push_leaves_out_files_tagged_with_a_triple_quoted_integration_string(self):
        path = "test/example_test.dart"
        self.commit_test_files(path)
        for tag in (
            "'''integration'''",
            '"""integration"""',
            "r'''integration'''",
            'r"""integration"""',
        ):
            with self.subTest(tag=tag):
                (self.root / "mobile" / path).write_text(
                    f"@Tags(['skip_very_good_optimization', {tag}])\nlibrary;\n"
                )

                result, runs = self.push_test_runs()

                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertEqual(runs, [])

    def test_pre_push_runs_files_whose_integration_tag_is_not_on_the_first_directive(self):
        # package:test reads suite tags from the first directive only, so this
        # file's tests run under --exclude-tags integration.
        path = "test/example_test.dart"
        self.commit_test_files(path)
        (self.root / "mobile" / path).write_text(
            "import 'package:test/test.dart';\n"
            "@Tags(['integration'])\n"
            "import 'dart:io';\n"
        )

        result, runs = self.push_test_runs()

        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(
            runs,
            [
                "tests in mobile: exec -- flutter test --exclude-tags integration "
                "test/example_test.dart"
            ],
        )

    def test_pre_push_runs_tests_containing_integration_tag_examples(self):
        path = "test/example_test.dart"
        self.commit_test_files(path)
        (self.root / "mobile" / path).write_text(
            "const example = \"\"\"\n@Tags(['integration'])\nlibrary;\n\"\"\";\n"
        )

        result, runs = self.push_test_runs()

        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(
            runs,
            [
                "tests in mobile: exec -- flutter test --exclude-tags integration "
                "test/example_test.dart"
            ],
        )

    def test_pre_push_blocks_when_a_run_ends_without_finishing_a_test(self):
        # `flutter test` exits 79 both for "no tests ran" and for a crash.
        self.commit_test_files("test/example_test.dart", "packages/alpha/test/a_test.dart")

        for failing_dir in ("mobile", "alpha"):
            with self.subTest(failing_dir=failing_dir):
                result, _ = self.push_test_runs(failing_dir, status=79)

                self.assertEqual(result.returncode, 1, result.stdout + result.stderr)


if __name__ == "__main__":
    unittest.main()
