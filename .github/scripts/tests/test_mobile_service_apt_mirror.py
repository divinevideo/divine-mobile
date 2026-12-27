import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[3]
SCRIPT = ROOT / ".github/scripts/use_ubuntu_archive_mirror.py"


AZURE = "http://azure.archive.ubuntu.com/ubuntu/"
ARCHIVE = "https://archive.ubuntu.com/ubuntu/"

SOURCES_PATH = "/etc/apt/sources.list.d/ubuntu.sources"
MIRRORS_PATH = "/etc/apt/apt-mirrors.txt"

# Sends the runner's real paths to the sandbox, so a wrong path in the script
# finds no file.
FAKE_AWK = r"""#!/usr/bin/env python3
import json
import os
import sys

paths = json.loads(os.environ['FAKE_APT_PATHS'])
os.execv('/usr/bin/awk', ['awk'] + [paths.get(arg, arg) for arg in sys.argv[1:]])
"""

# Stands in for root, apt and `timeout`. It records each apt call with the
# mirror it would have used, and answers from FAKE_APT_RESULTS, which maps a
# mirror to the exit status of its `update` and `download` steps.
FAKE_SUDO = r"""#!/usr/bin/env python3
import json
import os
from pathlib import Path
import sys

args = sys.argv[1:]
paths = json.loads(os.environ['FAKE_APT_PATHS'])
if args[0] in ('python3', 'tee'):
    os.execvp(args[0], [paths.get(arg, arg) for arg in args])

limit = None
kill_after = None
if args[0] == 'timeout':
    kill_after, limit = args[1:3]
    args = args[3:]
if args[0] != 'apt-get':
    raise SystemExit('Unexpected privileged command: ' + repr(args))

sources = Path(paths['/etc/apt/sources.list.d/ubuntu.sources']).read_text()
uri = next(line.split()[1] for line in sources.splitlines() if line.startswith('URIs:'))
mirrors = Path(paths['/etc/apt/apt-mirrors.txt']).read_text()
mirror = uri
if uri.startswith('mirror+file:'):
    path = uri.removeprefix('mirror+file:')
    mirror = Path(paths.get(path, path)).read_text().split()[0]
if 'update' in args:
    step = 'update'
elif '--download-only' in args:
    step = 'download'
else:
    step = 'install'
with open(os.environ['FAKE_APT_LOG'], 'a') as log:
    log.write(json.dumps({
        'step': step, 'mirror': mirror, 'args': args,
        'limit': limit, 'kill_after': kill_after,
        'mirrors': mirrors,
        'sources': sources,
    }) + '\n')
results = json.loads(os.environ['FAKE_APT_RESULTS'])
raise SystemExit(results.get(mirror, {}).get(step, 0))
"""


class AptInstallTestCase(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.sandbox = Path(self.temporary.name)
        self.source = self.sandbox / "ubuntu.sources"
        self.mirrors = self.sandbox / "apt-mirrors.txt"
        self.log = self.sandbox / "apt.jsonl"
        self.bin_dir = self.sandbox / "bin"
        self.bin_dir.mkdir()
        self.write_tool("sudo", FAKE_SUDO)
        self.write_tool("awk", FAKE_AWK)
        self.write_tool("flutter", "#!/bin/sh\nexit 0\n")
        self.write_runner(first_mirror=AZURE)

    def write_tool(self, name, body):
        tool = self.bin_dir / name
        tool.write_text(body)
        tool.chmod(0o755)

    def write_runner(
        self, *, first_mirror, source_uri="mirror+file:/etc/apt/apt-mirrors.txt"
    ):
        """Matches runner-images/configure-apt-sources.sh for a hosted runner."""
        self.source.write_text(
            "Types: deb\n"
            f"URIs: {source_uri}\n"
            "Suites: noble noble-updates noble-backports\n"
            "Components: main restricted universe multiverse\n"
            "Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg\n"
        )
        self.mirrors.write_text(
            f"{first_mirror}\tpriority:1\n"
            "https://archive.ubuntu.com/ubuntu/\tpriority:2\n"
            "https://security.ubuntu.com/ubuntu/\tpriority:3\n"
        )

    def run_shell(self, command, *, results=None):
        """Runs `command` from mobile/ and returns it with the apt calls made."""
        run = subprocess.run(
            ["bash", "-euo", "pipefail", "-c", command],
            cwd=ROOT / "mobile",
            env={**os.environ, "PATH": f"{self.bin_dir}:{os.environ['PATH']}",
                 "FAKE_APT_PATHS": json.dumps({
                     SOURCES_PATH: str(self.source),
                     MIRRORS_PATH: str(self.mirrors)}),
                 "FAKE_APT_LOG": str(self.log),
                 "FAKE_APT_RESULTS": json.dumps(results or {})},
            capture_output=True, text=True, timeout=60,
        )
        calls = []
        if self.log.exists():
            calls = [json.loads(line) for line in self.log.read_text().splitlines()]
        return run, calls


class InstallAptPackagesTest(AptInstallTestCase):
    def install(self, *packages, results=None):
        return self.run_shell(
            f"bash ../.github/scripts/install_apt_packages.sh {' '.join(packages)}",
            results=results,
        )

    def test_healthy_mirror_installs_on_the_first_attempt(self):
        run, calls = self.install("clang", "cmake")

        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertEqual([(c["step"], c["mirror"]) for c in calls],
                         [("update", AZURE), ("download", AZURE), ("install", AZURE)])
        self.assertEqual(calls[-1]["args"][-2:], ["clang", "cmake"])
        self.assertNotIn("::warning", run.stdout)

    def test_only_the_network_steps_are_time_limited(self):
        # Killing dpkg halfway leaves a broken system, so the step that unpacks
        # must run unbounded and must not reach for the network.
        _, (update, download, install) = self.install("clang")

        self.assertEqual((update["limit"], download["limit"]), ("60s", "180s"))
        for call in (update, download):
            self.assertEqual(call["kill_after"], "--kill-after=10s")
        self.assertIsNone(install["limit"])
        self.assertIn("--no-download", install["args"])

    def test_mirror_too_slow_to_finish_is_replaced_by_the_public_archive(self):
        run, calls = self.install("clang", results={AZURE: {"download": 124}})

        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertEqual([(c["step"], c["mirror"]) for c in calls],
                         [("update", AZURE), ("download", AZURE),
                          ("update", ARCHIVE), ("download", ARCHIVE),
                          ("install", ARCHIVE)])
        # Left in the list, the slow mirror could serve the retry as well.
        self.assertNotIn("azure", calls[-1]["mirrors"])
        self.assertIn("::warning", run.stdout)
        self.assertIn(AZURE, run.stdout)

    def test_slow_public_archive_is_replaced_by_the_azure_mirror(self):
        self.write_runner(
            first_mirror="http://us-east-2.ec2.archive.ubuntu.com/ubuntu/")

        run, calls = self.install("clang", results={ARCHIVE: {"download": 124}})

        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertEqual([(c["step"], c["mirror"]) for c in calls],
                         [("update", ARCHIVE), ("download", ARCHIVE),
                          ("update", AZURE), ("download", AZURE),
                          ("install", AZURE)])

    def test_failed_index_update_changes_mirror_before_downloading(self):
        run, calls = self.install("clang", results={AZURE: {"update": 100}})

        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertEqual([(c["step"], c["mirror"]) for c in calls],
                         [("update", AZURE), ("update", ARCHIVE),
                          ("download", ARCHIVE), ("install", ARCHIVE)])
        # Without this, apt reports unreachable indexes as warnings, exits 0
        # and the install then asks for versions that no longer exist.
        self.assertIn("--error-on=any", calls[0]["args"])

    def test_gives_up_with_an_explanation_when_every_mirror_is_slow(self):
        run, calls = self.install("clang", results={
            AZURE: {"download": 124}, ARCHIVE: {"download": 124}})

        self.assertNotEqual(run.returncode, 0)
        self.assertEqual([c["mirror"] for c in calls if c["step"] == "download"],
                         [AZURE, ARCHIVE, AZURE, ARCHIVE])
        self.assertNotIn("install", [c["step"] for c in calls])
        self.assertIn("::error", run.stdout)

    def test_last_attempt_gets_more_time(self):
        # No other mirror is left by then, and a slow install beats none.
        _, calls = self.install("clang", results={
            AZURE: {"download": 124}, ARCHIVE: {"download": 124}})

        self.assertEqual([c["limit"] for c in calls],
                         ["60s", "180s"] * 3 + ["180s", "600s"])

    def test_messages_do_not_blame_the_mirror_for_an_apt_error(self):
        # A misspelled package exits 100 on every mirror, and re-running the
        # job never fixes it.
        run, _ = self.install("clnag", results={
            AZURE: {"download": 100}, ARCHIVE: {"download": 100}})

        annotations = [line for line in run.stdout.splitlines()
                       if line.startswith("::")]
        self.assertEqual(len(annotations), 5)
        for annotation in annotations:
            self.assertIn("apt error", annotation)

    def test_failed_install_is_reported_and_not_retried(self):
        run, calls = self.install("clang", results={AZURE: {"install": 100}})

        self.assertEqual(run.returncode, 100)
        self.assertEqual([c["step"] for c in calls],
                         ["update", "download", "install"])

    def test_reads_only_the_ubuntu_source(self):
        _, calls = self.install("clang")

        self.assertEqual(len(calls), 3)
        for call in calls:
            self.assertIn(f"Dir::Etc::sourcelist={SOURCES_PATH}", call["args"])
            self.assertIn("Dir::Etc::sourceparts=/dev/null", call["args"])

    def test_refuses_to_run_without_packages(self):
        run, calls = self.install()

        self.assertEqual(run.returncode, 64)
        self.assertIn("Usage:", run.stderr)
        self.assertEqual(calls, [])


class LinuxToolchainStepTest(AptInstallTestCase):
    """Runs the workflows' real install steps against the fake apt."""

    STEPS = {
        "mobile_service_integration_tests.yaml":
            ("service-tests", "🧰 Linux desktop toolchain"),
        "desktop_ci.yaml":
            ("build", "Install Linux native build dependencies"),
    }

    def step_script(self, workflow):
        job, name = self.STEPS[workflow]
        rendered = json.loads(subprocess.check_output([
            "ruby", "-ryaml", "-rjson", "-e",
            "print JSON.generate(YAML.load_file(ARGV[0]))",
            str(ROOT / ".github/workflows" / workflow),
        ], text=True))
        (step,) = [step for step in rendered["jobs"][job]["steps"]
                   if step.get("name") == name]
        return step["run"]

    def test_steps_survive_a_slow_mirror(self):
        for workflow in self.STEPS:
            with self.subTest(workflow=workflow):
                self.log.unlink(missing_ok=True)
                self.write_runner(first_mirror=AZURE)
                run, calls = self.run_shell(
                    self.step_script(workflow),
                    results={AZURE: {"download": 124}})

                self.assertEqual(run.returncode, 0, run.stderr)
                self.assertEqual((calls[-1]["step"], calls[-1]["mirror"]),
                                 ("install", ARCHIVE))
                for package in ("clang", "libwebkit2gtk-4.1-dev", "libsqlite3-dev"):
                    self.assertIn(package, calls[-1]["args"])


class MobileServiceAptMirrorTest(AptInstallTestCase):
    def first_update(self, **runner):
        self.write_runner(**runner)
        run, calls = self.run_shell(
            "bash ../.github/scripts/install_apt_packages.sh clang")
        self.assertEqual(run.returncode, 0, run.stderr)
        return calls[0]

    def test_direct_sources_switch_mirrors_after_timeout(self):
        ec2 = "http://us-east-2.ec2.archive.ubuntu.com/ubuntu/"
        for source, first, second in (
            (ec2, ARCHIVE, AZURE), (ARCHIVE, ARCHIVE, AZURE), (AZURE, AZURE, ARCHIVE)
        ):
            with self.subTest(source=source):
                self.log.unlink(missing_ok=True)
                self.write_runner(first_mirror=source, source_uri=source.rstrip("/"))
                run, calls = self.run_shell(
                    "bash ../.github/scripts/install_apt_packages.sh clang",
                    results={first: {"download": 124}})

                self.assertEqual(run.returncode, 0, run.stderr)
                self.assertEqual([c["mirror"] for c in calls if c["step"] == "download"],
                                 [first, second])
                self.assertEqual(calls[0]["sources"],
                                 "Types: deb\n"
                                 f"URIs: mirror+file:{self.mirrors}\n"
                                 "Suites: noble noble-updates noble-backports\n"
                                 "Components: main restricted universe multiverse\n"
                                 "Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg\n")

    def test_setup_routes_github_mirror_list_before_apt_update(self):
        update = self.first_update(
            first_mirror="http://us-east-2.ec2.archive.ubuntu.com/ubuntu/")

        self.assertEqual(update["sources"],
                         "Types: deb\n"
                         "URIs: mirror+file:/etc/apt/apt-mirrors.txt\n"
                         "Suites: noble noble-updates noble-backports\n"
                         "Components: main restricted universe multiverse\n"
                         "Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg\n")
        self.assertEqual(update["mirrors"],
                         "https://archive.ubuntu.com/ubuntu/\tpriority:1\n"
                         "https://archive.ubuntu.com/ubuntu/\tpriority:2\n"
                         "https://security.ubuntu.com/ubuntu/\tpriority:3\n")

    def test_changes_only_ec2_archive_uri_tokens_and_is_idempotent(self):
        original = (
            b"Types: deb deb-src\n"
            b"URIs: http://us-east-2.ec2.archive.ubuntu.com/ubuntu "
            b"https://eu-west-1.ec2.archive.ubuntu.com/ubuntu/\n"
            b"Suites: noble noble-updates noble-backports\n"
            b"Components: main restricted universe multiverse\n"
            b"Architectures: amd64\n"
            b"Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg\n\n"
            b"Types: deb\n"
            b"URIs: http://security.ubuntu.com/ubuntu/\n"
            b"Suites: noble-security\n"
            b"Components: main restricted universe multiverse\n"
            b"Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg\n\n"
            b"Types: deb\n"
            b"URIs: https://packages.microsoft.com/repos/azure-cli/ "
            b"https://us-east-2.ec2.archive.ubuntu.com.example.org/ubuntu "
            b"https://us-east-2.ec2.archive.ubuntu.com/ubuntu-extra\n"
            b"Suites: noble\nComponents: main\n"
            b"Signed-By: /usr/share/keyrings/microsoft.gpg\n"
        )
        expected = original.replace(
            b"http://us-east-2.ec2.archive.ubuntu.com/ubuntu ",
            b"https://archive.ubuntu.com/ubuntu/ ",
        ).replace(
            b"https://eu-west-1.ec2.archive.ubuntu.com/ubuntu/\n",
            b"https://archive.ubuntu.com/ubuntu/\n",
        )
        self.source.write_bytes(original)

        for _ in range(2):
            subprocess.run([sys.executable, str(SCRIPT), str(self.source)],
                           check=True, capture_output=True, text=True)
            self.assertEqual(self.source.read_bytes(), expected)

    def test_already_canonical_sources_are_unchanged(self):
        source = (
            b"Types: deb\nURIs: https://archive.ubuntu.com/ubuntu/\n"
            b"Suites: noble noble-updates\nComponents: main universe\n"
            b"Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg\n"
        )
        self.source.write_bytes(source)
        subprocess.run([sys.executable, str(SCRIPT), str(self.source)],
                       check=True, capture_output=True, text=True)
        self.assertEqual(self.source.read_bytes(), source)
