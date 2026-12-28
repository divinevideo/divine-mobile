"""Unit tests for mobile/scripts/apple_dsyms.py."""

from __future__ import annotations

import hashlib
import io
import json
import os
import plistlib
import shutil
import subprocess
import sys
import tarfile
import tempfile
import unittest
from datetime import UTC, datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SCRIPTS = ROOT / "mobile/scripts"
if str(SCRIPTS) not in sys.path:
    sys.path.insert(0, str(SCRIPTS))

import apple_dsyms
from apple_dsyms import (
    DsymError,
    archive_dsyms,
    archive_from_ci,
    asset_name_for,
    backfill_dsyms,
    create_deterministic_tarball,
    fetch_dsyms,
    parse_build_spec,
    parse_frame_tokens,
    parse_log_metadata,
    release_tag_for,
    resolve_dwarf_binary,
    symbol_index_path,
    symbolicate_frames,
    symbolicate_log,
    validate_dsyms_dir,
)
from release_train.ledger import LedgerError
from release_train.providers import ProviderError

SHA_COMMIT = "a" * 40


class MemoryLedger:
    def __init__(self, files: dict[str, dict] | None = None):
        self.files = dict(files or {})

    def paths(self, *, refresh: bool = False) -> frozenset[str]:
        return frozenset(self.files)

    def read_json(self, path: str) -> dict:
        if path not in self.files:
            raise LedgerError(f"not found: {path}")
        return json.loads(json.dumps(self.files[path]))

    def create_json(self, path: str, record: dict, message: str) -> bool:
        if path in self.files:
            return False
        self.files[path] = json.loads(json.dumps(record))
        return True


def _make_dsym_bundle(root: Path, bundle_name: str, binary_name: str, content: bytes = b"DWARF") -> Path:
    dwarf = root / bundle_name / "Contents" / "Resources" / "DWARF" / binary_name
    dwarf.parent.mkdir(parents=True, exist_ok=True)
    dwarf.write_bytes(content)
    info = root / bundle_name / "Contents" / "Info.plist"
    info.write_bytes(plistlib.dumps({"CFBundleIdentifier": f"com.apple.xcode.dsym.{binary_name}"}))
    return dwarf


def _make_ios_archive(root: Path, *, include_app: bool = True, include_runner: bool = True, xcode_build: str = "18C52") -> Path:
    archive = root / "Runner.xcarchive"
    dsyms = archive / "dSYMs"
    dsyms.mkdir(parents=True, exist_ok=True)
    if include_app:
        _make_dsym_bundle(dsyms, "App.framework.dSYM", "App", b"APP-DWARF-BYTES")
    if include_runner:
        _make_dsym_bundle(dsyms, "Runner.app.dSYM", "Runner", b"RUNNER-DWARF-BYTES")
    _make_dsym_bundle(dsyms, "Flutter.framework.dSYM", "Flutter", b"FLUTTER-DWARF-BYTES")
    app_plist = archive / "Products" / "Applications" / "Runner.app" / "Info.plist"
    app_plist.parent.mkdir(parents=True, exist_ok=True)
    app_plist.write_bytes(plistlib.dumps({"DTXcodeBuild": xcode_build}))
    return archive


def _make_macos_archive(root: Path, *, app_bundle: str = "Divine.app.dSYM", xcode_build: str = "18C52") -> Path:
    archive = root / "Runner.xcarchive"
    dsyms = archive / "dSYMs"
    dsyms.mkdir(parents=True, exist_ok=True)
    _make_dsym_bundle(dsyms, "App.framework.dSYM", "App", b"MACOS-APP-DWARF")
    binary = app_bundle.removesuffix(".app.dSYM")
    _make_dsym_bundle(dsyms, app_bundle, binary, b"MACOS-DIVINE-DWARF")
    app_plist = archive / "Products" / "Applications" / f"{binary}.app" / "Contents" / "Info.plist"
    app_plist.parent.mkdir(parents=True, exist_ok=True)
    app_plist.write_bytes(plistlib.dumps({"DTXcodeBuild": xcode_build}))
    return archive


class FakeGhReleases:
    """In-memory fake for `gh` release & API calls."""

    def __init__(self, *, fail_upload_times: int = 0, omit_digest: bool = False):
        self.releases: dict[str, dict[str, bytes]] = {}
        self.commands: list[tuple[list[str], dict[str, str]]] = []
        self.fail_upload_times = fail_upload_times
        self.omit_digest = omit_digest

    def run(self, cmd, capture_output=False, text=False, check=False, env=None):
        self.commands.append((list(cmd), dict(env or {})))
        if cmd[0] == "dwarfdump":
            binary = Path(cmd[2]).name
            return subprocess.CompletedProcess(
                cmd,
                0,
                stdout=f"UUID: 11111111-2222-3333-4444-555555555555 (arm64) {cmd[2]}\n",
                stderr="",
            )
        if cmd[:2] == ["git", "rev-parse"]:
            return subprocess.CompletedProcess(cmd, 0, stdout=SHA_COMMIT + "\n", stderr="")
        if cmd[0] != "gh":
            raise AssertionError(f"Unexpected command: {cmd}")

        if cmd[1] == "api" and "/releases/tags/" in cmd[2]:
            tag = cmd[2].rsplit("/releases/tags/", 1)[1]
            if tag not in self.releases:
                return subprocess.CompletedProcess(cmd, 1, stdout="", stderr="gh: Not Found (HTTP 404)")
            assets = []
            for name, data in self.releases[tag].items():
                entry = {"name": name, "size": len(data)}
                if not self.omit_digest:
                    entry["digest"] = "sha256:" + hashlib.sha256(data).hexdigest()
                assets.append(entry)
            return subprocess.CompletedProcess(
                cmd, 0, stdout=json.dumps({"tag_name": tag, "assets": assets}), stderr=""
            )

        if cmd[1:3] == ["release", "create"]:
            tag = cmd[3]
            self.releases.setdefault(tag, {})
            return subprocess.CompletedProcess(cmd, 0, stdout="", stderr="")

        if cmd[1:3] == ["release", "upload"]:
            tag = cmd[3]
            file_path = Path(cmd[4])
            if self.fail_upload_times > 0:
                self.fail_upload_times -= 1
                return subprocess.CompletedProcess(cmd, 1, stdout="", stderr="HTTP 502 Bad Gateway")
            if tag not in self.releases:
                return subprocess.CompletedProcess(cmd, 1, stdout="", stderr="release not found")
            if file_path.name in self.releases[tag]:
                return subprocess.CompletedProcess(cmd, 1, stdout="", stderr="asset already exists (HTTP 422)")
            self.releases[tag][file_path.name] = file_path.read_bytes()
            return subprocess.CompletedProcess(cmd, 0, stdout="", stderr="")

        if cmd[1:3] == ["release", "download"]:
            tag = cmd[3]
            pattern = cmd[cmd.index("--pattern") + 1]
            out_dir = Path(cmd[cmd.index("--dir") + 1])
            if tag not in self.releases or pattern not in self.releases[tag]:
                return subprocess.CompletedProcess(cmd, 1, stdout="", stderr="asset not found")
            (out_dir / pattern).write_bytes(self.releases[tag][pattern])
            return subprocess.CompletedProcess(cmd, 0, stdout="", stderr="")

        raise AssertionError(f"Unhandled gh command: {cmd}")


class AppleDsymsTest(unittest.TestCase):
    def test_parse_build_spec_and_names(self) -> None:
        self.assertEqual((None, 1101), parse_build_spec("1101"))
        self.assertEqual(("1.0.50+1101", 1101), parse_build_spec("1.0.50+1101"))
        with self.assertRaises(DsymError):
            parse_build_spec("not-a-build")
        with self.assertRaises(DsymError):
            parse_build_spec("0")
        self.assertEqual("ios-1.0.50-b1101-dSYMs.tar.gz", asset_name_for("ios", "1.0.50", 1101))
        self.assertNotIn("+", asset_name_for("ios", "1.0.50", 1101))
        self.assertEqual("ios-dsyms-1101", release_tag_for("ios", 1101))
        self.assertEqual("symbols/macos/912.json", symbol_index_path("macos", 912))

    def test_validate_dsyms_dir_fails_closed_when_required_bundles_missing(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            no_app = _make_ios_archive(root / "no_app", include_app=False, include_runner=True)
            with self.assertRaisesRegex(DsymError, "App.framework.dSYM"):
                validate_dsyms_dir(no_app / "dSYMs", "ios")

            no_runner = _make_ios_archive(root / "no_runner", include_app=True, include_runner=False)
            with self.assertRaisesRegex(DsymError, "Runner.app.dSYM"):
                validate_dsyms_dir(no_runner / "dSYMs", "ios")

            mac_only_app = root / "mac_only_app"
            _make_dsym_bundle(mac_only_app, "App.framework.dSYM", "App")
            with self.assertRaisesRegex(DsymError, r"macOS \*\.app\.dSYM"):
                validate_dsyms_dir(mac_only_app, "macos")

            valid_mac = _make_macos_archive(root / "valid_mac", app_bundle="Divine.app.dSYM")
            self.assertEqual(
                ["App.framework.dSYM", "Divine.app.dSYM"],
                validate_dsyms_dir(valid_mac / "dSYMs", "macos"),
            )

    def test_deterministic_tarball_produces_identical_sha256(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            a = _make_ios_archive(root / "a")
            b = _make_ios_archive(root / "b")
            # Perturb mtimes on second archive to prove normalization.
            for p in (b / "dSYMs").rglob("*"):
                os.utime(p, (1_700_000_000, 1_700_000_000))
            sha_a, size_a = create_deterministic_tarball(a / "dSYMs", root / "a.tar.gz")
            sha_b, size_b = create_deterministic_tarball(b / "dSYMs", root / "b.tar.gz")
            self.assertEqual(sha_a, sha_b)
            self.assertEqual(size_a, size_b)

    def test_archive_from_ci_uploads_with_provenance_token_and_is_idempotent(self) -> None:
        ledger = MemoryLedger()
        fake_gh = FakeGhReleases(fail_upload_times=1)
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            archive = _make_ios_archive(root, xcode_build="18C52")
            env_file = root / "ios_release.env"
            env_file.write_text(
                f"SHOREBIRD_BUILD_NAME=1.0.50\n"
                f"SHOREBIRD_BUILD_NUMBER=1102\n"
                f"SHOREBIRD_RELEASE_VERSION=1.0.50+1102\n"
                f"RELEASE_SOURCE_SHA={SHA_COMMIT}\n",
                encoding="utf-8",
            )
            out_dir = root / "out"
            env = {
                "CM_BUILD_ID": "cm-build-1102",
                "CM_WORKFLOW_ID": "ios-scheduled-build",
                "PROVENANCE_TOKEN": "private-prov-token",
                "GITHUB_TOKEN": "public-mobile-token",
            }
            record = archive_from_ci(
                platform="ios",
                archive_dir=archive,
                release_env_path=env_file,
                output_dir=out_dir,
                env=env,
                ledger=ledger,
                run=fake_gh.run,
                sleep=lambda _: None,
                which=lambda name: "/usr/bin/dwarfdump" if name == "dwarfdump" else None,
                now=datetime(2026, 12, 28, tzinfo=UTC),
            )
            self.assertEqual("1.0.50+1102", record["release_version"])
            self.assertEqual("18C52", record["xcode_build"])
            self.assertEqual("cm-build-1102", record["codemagic_build_id"])
            self.assertEqual("ios-dsyms-1102", record["release_tag"])
            self.assertIn("App.framework.dSYM/App", record["uuids"])
            self.assertIn("symbols/ios/1102.json", ledger.files)
            self.assertIn("ios-dsyms-1102", fake_gh.releases)
            self.assertIn("ios-1.0.50-b1102-dSYMs.tar.gz", fake_gh.releases["ios-dsyms-1102"])

            # Verify every gh call used PROVENANCE_TOKEN and stripped GITHUB_TOKEN.
            gh_calls = [(cmd, call_env) for cmd, call_env in fake_gh.commands if cmd[0] == "gh"]
            self.assertTrue(gh_calls)
            for _, call_env in gh_calls:
                self.assertEqual("private-prov-token", call_env.get("GH_TOKEN"))
                self.assertNotIn("GITHUB_TOKEN", call_env)

            # Verify release create used --target main --prerelease --latest=false.
            create_cmd = next(cmd for cmd, _ in gh_calls if cmd[1:3] == ["release", "create"])
            self.assertIn("--target", create_cmd)
            self.assertEqual("main", create_cmd[create_cmd.index("--target") + 1])
            self.assertIn("--prerelease", create_cmd)
            self.assertIn("--latest=false", create_cmd)

            # Re-running with identical dSYMs succeeds idempotently (even with a new timestamp).
            record2 = archive_from_ci(
                platform="ios",
                archive_dir=archive,
                release_env_path=env_file,
                output_dir=out_dir,
                env=env,
                ledger=ledger,
                run=fake_gh.run,
                sleep=lambda _: None,
                which=lambda _: None,
                now=datetime(2026, 12, 29, tzinfo=UTC),
            )
            self.assertEqual(record["asset_sha256"], record2["asset_sha256"])

            # Mutating dSYM bytes for the same build number must fail closed.
            _make_dsym_bundle(archive / "dSYMs", "App.framework.dSYM", "App", b"DIFFERENT-BYTES")
            with self.assertRaisesRegex(DsymError, "conflicting symbol index"):
                archive_from_ci(
                    platform="ios",
                    archive_dir=archive,
                    release_env_path=env_file,
                    output_dir=out_dir,
                    env=env,
                    ledger=ledger,
                    run=fake_gh.run,
                    sleep=lambda _: None,
                    which=lambda _: None,
                )

    def test_archive_refuses_to_overwrite_mismatched_existing_release_asset(self) -> None:
        ledger = MemoryLedger()
        fake_gh = FakeGhReleases()
        fake_gh.releases["ios-dsyms-1103"] = {
            "ios-1.0.50-b1103-dSYMs.tar.gz": b"unrelated-existing-bytes"
        }
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            archive = _make_ios_archive(root)
            with self.assertRaisesRegex(DsymError, "refusing to overwrite"):
                archive_dsyms(
                    platform="ios",
                    release_version="1.0.50+1103",
                    dsyms_dir=archive / "dSYMs",
                    output_dir=root / "out",
                    source_commit=SHA_COMMIT,
                    ledger=ledger,
                    run=fake_gh.run,
                    sleep=lambda _: None,
                    which=lambda _: None,
                )

    def test_fetch_downloads_verifies_caches_and_rejects_corruption(self) -> None:
        ledger = MemoryLedger()
        fake_gh = FakeGhReleases()
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            archive = _make_ios_archive(root)
            record = archive_dsyms(
                platform="ios",
                release_version="1.0.50+1104",
                dsyms_dir=archive / "dSYMs",
                output_dir=root / "out",
                source_commit=SHA_COMMIT,
                ledger=ledger,
                run=fake_gh.run,
                sleep=lambda _: None,
                which=lambda _: None,
            )

            cache_root = root / "cache"
            fake_gh.commands.clear()
            extracted = fetch_dsyms(
                "1104",
                platform="ios",
                cache_root=cache_root,
                ledger=ledger,
                run=fake_gh.run,
                sleep=lambda _: None,
            )
            self.assertEqual(cache_root / "ios" / "1.0.50+1104", extracted)
            self.assertTrue(
                (extracted / "App.framework.dSYM" / "Contents" / "Resources" / "DWARF" / "App").is_file()
            )
            self.assertEqual(1, sum(1 for cmd, _ in fake_gh.commands if cmd[1:3] == ["release", "download"]))

            # Second fetch hits cache and performs zero downloads.
            fake_gh.commands.clear()
            cached = fetch_dsyms(
                "1.0.50+1104",
                platform="ios",
                cache_root=cache_root,
                ledger=ledger,
                run=fake_gh.run,
                sleep=lambda _: None,
            )
            self.assertEqual(extracted, cached)
            self.assertEqual(0, len(fake_gh.commands))

            # Mismatched version+build fails loudly.
            with self.assertRaisesRegex(DsymError, "is 1.0.50\\+1104, not 1.0.99\\+1104"):
                fetch_dsyms(
                    "1.0.99+1104",
                    platform="ios",
                    cache_root=cache_root,
                    ledger=ledger,
                    run=fake_gh.run,
                    sleep=lambda _: None,
                )

            # Force a legitimate refresh of a cache owned by this command.
            self.assertEqual(extracted, fetch_dsyms(
                "1104", cache_root=cache_root, no_cache=True, ledger=ledger, run=fake_gh.run,
            ))

            # Tampered tarball bytes fail sha256 verification.
            fake_gh.releases[record["release_tag"]][record["asset_name"]] = b"corrupted"
            with self.assertRaisesRegex(DsymError, "sha256 mismatch"):
                fetch_dsyms(
                    "1104",
                    platform="ios",
                    cache_root=cache_root,
                    no_cache=True,
                    ledger=ledger,
                    run=fake_gh.run,
                    sleep=lambda _: None,
                )

    def test_fetch_rejects_tar_path_traversal_and_unsafe_out_dir(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            # Build a malicious tar.gz containing '..' traversal.
            bad_tar = root / "ios-1.0.50-b1105-dSYMs.tar.gz"
            with tarfile.open(bad_tar, "w:gz") as tar:
                info = tarfile.TarInfo("App.framework.dSYM/../../escape.txt")
                payload = b"pwned"
                info.size = len(payload)
                tar.addfile(info, io.BytesIO(payload))
            bad_bytes = bad_tar.read_bytes()
            bad_sha = hashlib.sha256(bad_bytes).hexdigest()

            ledger = MemoryLedger(
                {
                    "symbols/ios/1105.json": {
                        "schema": 1,
                        "platform": "ios",
                        "release_version": "1.0.50+1105",
                        "build_name": "1.0.50",
                        "build_number": 1105,
                        "release_tag": "ios-dsyms-1105",
                        "asset_name": bad_tar.name,
                        "asset_sha256": bad_sha,
                        "asset_size_bytes": len(bad_bytes),
                    }
                }
            )
            fake_gh = FakeGhReleases()
            fake_gh.releases["ios-dsyms-1105"] = {bad_tar.name: bad_bytes}

            with self.assertRaisesRegex(DsymError, "unsafe tar entry"):
                fetch_dsyms(
                    "1105",
                    platform="ios",
                    cache_root=root / "cache",
                    ledger=ledger,
                    run=fake_gh.run,
                    sleep=lambda _: None,
                )

            # Refuse overwriting a non-empty user directory that isn't a dSYM cache.
            user_dir = root / "desktop"
            user_dir.mkdir()
            (user_dir / "notes.txt").write_text("important", encoding="utf-8")
            archive = _make_ios_archive(root / "good")
            good_ledger = MemoryLedger()
            archive_dsyms(
                platform="ios",
                release_version="1.0.50+1106",
                dsyms_dir=archive / "dSYMs",
                output_dir=root / "out",
                source_commit=SHA_COMMIT,
                ledger=good_ledger,
                run=fake_gh.run,
                sleep=lambda _: None,
                which=lambda _: None,
            )
            with self.assertRaisesRegex(DsymError, "refusing to overwrite non-empty directory"):
                fetch_dsyms(
                    "1106",
                    platform="ios",
                    out_dir=user_dir,
                    ledger=good_ledger,
                    run=fake_gh.run,
                    sleep=lambda _: None,
                )
            self.assertTrue((user_dir / "notes.txt").is_file())

            # A generic manifest is not proof this command owns the directory.
            (user_dir / ".manifest.json").write_text("{}", encoding="utf-8")
            with self.assertRaisesRegex(DsymError, "refusing to overwrite"):
                fetch_dsyms("1106", out_dir=user_dir, ledger=good_ledger, run=fake_gh.run)
            self.assertEqual("important", (user_dir / "notes.txt").read_text())

    def test_recovery_checks_artifact_before_downloading(self) -> None:
        requests = []

        def fake_open(request, **kwargs):
            requests.append(request.full_url)
            return io.BytesIO(json.dumps({"build": {"artefacts": [{
                "name": "ios-dSYMs.tar.gz", "url": "https://unrelated.invalid/example",
            }]}}).encode())

        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaisesRegex(DsymError, "artifact origin"):
                apple_dsyms._download_from_codemagic(
                    build_id="build-1", platform="ios", dest_dir=Path(tmp) / "symbols",
                    token="fixture", urlopen=fake_open,
                )
        self.assertEqual(["https://api.codemagic.io/builds/build-1"], requests)

    def test_recovery_requires_the_requested_version(self) -> None:
        ledger = MemoryLedger({"releases/ios/1.0.50+1101.json": {"release_version": "1.0.50+1101"}})
        with self.assertRaisesRegex(DsymError, "is 1.0.50"):
            fetch_dsyms("2.0.0+1101", ledger=ledger, env={})

    def test_fetch_historical_build_reports_codemagic_id_and_backfill_command(self) -> None:
        ledger = MemoryLedger(
            {
                "releases/ios/1.0.50+1101.json": {
                    "release_version": "1.0.50+1101",
                    "source_commit": SHA_COMMIT,
                    "xcode_build": "18C52",
                },
                "coordinator/state-v1.json": {
                    "operations": {
                        f"build:ios:{SHA_COMMIT}": {
                            "action": {"kind": "build", "platform": "ios", "sha": SHA_COMMIT},
                            "result": {"build_id": "6b31591a2ec2fb6a1d461ad7"},
                        }
                    }
                },
            }
        )
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaises(DsymError) as ctx:
                fetch_dsyms(
                    "1.0.50+1101",
                    platform="ios",
                    cache_root=Path(tmp),
                    env={},
                    ledger=ledger,
                )
            msg = str(ctx.exception)
            self.assertIn("6b31591a2ec2fb6a1d461ad7", msg)
            self.assertIn(SHA_COMMIT, msg)
            self.assertIn("backfill --platform ios --release-version 1.0.50+1101", msg)

    def test_backfill_populates_metadata_from_existing_provenance(self) -> None:
        ledger = MemoryLedger(
            {
                "releases/ios/1.0.50+1101.json": {
                    "release_version": "1.0.50+1101",
                    "source_commit": SHA_COMMIT,
                    "xcode_build": "18C52",
                },
                "coordinator/state-v1.json": {
                    "operations": {
                        f"build:ios:{SHA_COMMIT}": {
                            "action": {"kind": "build", "platform": "ios", "sha": SHA_COMMIT},
                            "result": {"build_id": "6b31591a2ec2fb6a1d461ad7"},
                        }
                    }
                },
            }
        )
        fake_gh = FakeGhReleases()
        with tempfile.TemporaryDirectory() as tmp:
            archive = _make_ios_archive(Path(tmp))
            record = backfill_dsyms(
                platform="ios",
                release_version="1.0.50+1101",
                dsyms_dir=archive / "dSYMs",
                ledger=ledger,
                run=fake_gh.run,
                sleep=lambda _: None,
                which=lambda _: None,
            )
            self.assertEqual(SHA_COMMIT, record["source_commit"])
            self.assertEqual("18C52", record["xcode_build"])
            self.assertEqual("6b31591a2ec2fb6a1d461ad7", record["codemagic_build_id"])
            self.assertIn("symbols/ios/1101.json", ledger.files)

    def test_symbolicate_log_and_frames_batch_atos_per_binary(self) -> None:
        sample_log = (
            "OpenVine Comprehensive Log Export\n"
            "App Version: 1.0.50+1101\n"
            "Platform: ios Version 27.2.1 (Build 24B156)\n"
            "[2026-12-27T19:00:22.102548Z] [WARNING] [AppHang] system: "
            "Main thread blocked for 3948 ms from 2026-12-27T19:00:18.153551Z on explore\n"
            "[2026-12-27T19:00:22.106319Z] [WARNING] [AppHang] system: "
            "Blocked in, at 1046 ms: App+0x8aecd4 < App+0x8aec50 < Runner+0x1234 < UIKitCore+0x9999\n"
        )
        self.assertEqual(("1.0.50+1101", "ios"), parse_log_metadata(sample_log))
        self.assertEqual(
            [("App", "0x8aecd4"), ("Runner", "0x1234")],
            parse_frame_tokens(["0x8aecd4", "Runner+0x1234"]),
        )

        atos_calls = []

        def fake_run(cmd, capture_output=False, text=False, check=False):
            if cmd[0] == "lipo":
                return subprocess.CompletedProcess(cmd, 0, stdout="arm64\n", stderr="")
            if cmd[0] == "atos":
                atos_calls.append(list(cmd))
                offsets = cmd[cmd.index("-offset") + 1 :]
                binary = Path(cmd[cmd.index("-o") + 1]).name
                out = "\n".join(f"{binary}_fn_{off} (in {binary})" for off in offsets) + "\n"
                return subprocess.CompletedProcess(cmd, 0, stdout=out, stderr="")
            raise AssertionError(f"Unexpected command: {cmd}")

        with tempfile.TemporaryDirectory() as tmp:
            archive = _make_ios_archive(Path(tmp))
            lines = symbolicate_log(
                sample_log,
                dsyms_dir=archive / "dSYMs",
                run=fake_run,
                which=lambda name: f"/usr/bin/{name}" if name in ("atos", "lipo") else None,
            )
            # Two atos invocations: one batched call for App (2 offsets), one for Runner (1 offset).
            self.assertEqual(2, len(atos_calls))
            joined = "\n".join(lines)
            self.assertIn("App+0x8aecd4  ->  App_fn_0x8aecd4 (in App)", joined)
            self.assertIn("App+0x8aec50  ->  App_fn_0x8aec50 (in App)", joined)
            self.assertIn("Runner+0x1234  ->  Runner_fn_0x1234 (in Runner)", joined)
            self.assertIn("UIKitCore+0x9999  ->  UIKitCore+0x9999 (no matching dSYM in archive)", joined)

            direct = symbolicate_frames(
                [("App", "0x8aecd4")],
                dsyms_dir=archive / "dSYMs",
                arch="arm64",
                run=fake_run,
                which=lambda name: "/usr/bin/atos" if name == "atos" else None,
            )
            self.assertEqual("App_fn_0x8aecd4 (in App)", direct[("App", "0x8aecd4")])

    def test_parse_frame_tokens_and_resolve_dwarf_reject_path_traversal(self) -> None:
        for bad in ("/usr/bin/true+0x10", "../App+0x10", "a/b+0x10", r"a\b+0x10", "-flag+0x10", ".+0x10", "..+0x10"):
            with self.subTest(token=bad), self.assertRaises(DsymError):
                parse_frame_tokens([bad])
        for bad_default in ("/usr/bin/true", "../App", "-flag", ".."):
            with self.subTest(default_binary=bad_default), self.assertRaises(DsymError):
                parse_frame_tokens(["0x10"], default_binary=bad_default)

        with tempfile.TemporaryDirectory() as tmp:
            archive = _make_ios_archive(Path(tmp))
            outside = Path(tmp) / "outside_bin"
            outside.write_bytes(b"macho")
            self.assertIsNone(resolve_dwarf_binary(archive / "dSYMs", str(outside)))
            self.assertIsNone(resolve_dwarf_binary(archive / "dSYMs", "../outside_bin"))
            self.assertIsNone(resolve_dwarf_binary(archive / "dSYMs", "-flag"))
            self.assertIsNotNone(resolve_dwarf_binary(archive / "dSYMs", "App"))

    def test_codemagic_recovery_rejects_bad_build_id_and_untrusted_redirects(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            dest = Path(tmp) / "out"
            for bad_id in ("../other", "abc?foo=1", "abc#frag", "abc/def", ""):
                with self.subTest(build_id=bad_id), self.assertRaises(DsymError):
                    apple_dsyms._download_from_codemagic(
                        build_id=bad_id,
                        platform="ios",
                        dest_dir=dest,
                        token="secret",
                    )

            # Untrusted redirect during artifact download must raise DsymError, not return None.
            class _Resp:
                def __init__(self, data: bytes):
                    self._buf = io.BytesIO(data)

                def read(self, n: int = -1) -> bytes:
                    return self._buf.read(n)

                def __enter__(self):
                    return self

                def __exit__(self, *args):
                    return False

            def fake_urlopen(req, timeout=30):
                url = req.full_url if hasattr(req, "full_url") else str(req)
                if url.startswith("https://api.codemagic.io/builds/"):
                    payload = {
                        "build": {
                            "artefacts": [
                                {
                                    "name": "ios-1.0.50-b1101-dSYMs.tar.gz",
                                    "url": "https://api.codemagic.io/artifacts/1/dsyms.tar.gz",
                                }
                            ]
                        }
                    }
                    return _Resp(json.dumps(payload).encode("utf-8"))
                raise ProviderError("Unexpected signed artifact origin")

            with self.assertRaises(DsymError):
                apple_dsyms._download_from_codemagic(
                    build_id="6b31591a2ec2fb6a1d461ad7",
                    platform="ios",
                    dest_dir=dest,
                    token="secret",
                    urlopen=fake_urlopen,
                )

    def test_codemagic_recovery_exploded_artifacts_and_corrupt_tarball(self) -> None:
        class _Resp:
            def __init__(self, data: bytes):
                self._buf = io.BytesIO(data)

            def read(self, n: int = -1) -> bytes:
                return self._buf.read(n)

            def __enter__(self):
                return self

            def __exit__(self, *args):
                return False

        plist_bytes = plistlib.dumps({"CFBundleIdentifier": "io.flutter.app"})
        runner_plist = plistlib.dumps({"CFBundleIdentifier": "co.openvine.app"})

        def fake_urlopen(req, timeout=30):
            url = req.full_url if hasattr(req, "full_url") else str(req)
            if url.startswith("https://api.codemagic.io/builds/"):
                payload = {
                    "build": {
                        "artefacts": [
                            {"name": 123, "url": "https://api.codemagic.io/artifacts/0/bad"},
                            {"name": "Runner.xcarchive/dSYMs/.dSYM/Contents/Info.plist", "url": "https://api.codemagic.io/artifacts/1/bad"},
                            {"name": "Runner.xcarchive/dSYMs/App.framework.dSYM/", "url": "https://api.codemagic.io/artifacts/2/dir"},
                            {"name": r"Runner.xcarchive\dSYMs\App.framework.dSYM/Contents/Info.plist", "url": "https://api.codemagic.io/artifacts/3/bs"},
                            {"name": "Runner.xcarchive/dSYMs/App.framework.dSYM/Contents/Info.plist", "url": "https://api.codemagic.io/artifacts/4/app_plist"},
                            {"name": "Runner.xcarchive/dSYMs/App.framework.dSYM/Contents/Resources/DWARF/App", "url": "https://api.codemagic.io/artifacts/5/app_dwarf"},
                            {"name": "Runner.xcarchive/dSYMs/Runner.app.dSYM/Contents/Info.plist", "url": "https://api.codemagic.io/artifacts/6/runner_plist"},
                            {"name": "Runner.xcarchive/dSYMs/Runner.app.dSYM/Contents/Resources/DWARF/Runner", "url": "https://api.codemagic.io/artifacts/7/runner_dwarf"},
                        ]
                    }
                }
                return _Resp(json.dumps(payload).encode("utf-8"))
            if url.endswith("app_plist"):
                return _Resp(plist_bytes)
            if url.endswith("runner_plist"):
                return _Resp(runner_plist)
            return _Resp(b"fake-macho")

        with tempfile.TemporaryDirectory() as tmp:
            dest = Path(tmp) / "recovered"
            out = apple_dsyms._download_from_codemagic(
                build_id="6b31591a2ec2fb6a1d461ad7",
                platform="ios",
                dest_dir=dest,
                token="secret",
                urlopen=fake_urlopen,
            )
            self.assertEqual(dest, out)
            self.assertTrue((dest / "App.framework.dSYM/Contents/Resources/DWARF/App").is_file())
            self.assertTrue((dest / "Runner.app.dSYM/Contents/Resources/DWARF/Runner").is_file())

            # Corrupt tarball must raise DsymError (not unhandled TarError/EOFError/zlib.error).
            bad_tar = Path(tmp) / "corrupt.tar.gz"
            bad_tar.write_bytes(b"not a valid gzip tarball")
            with self.assertRaises(DsymError):
                apple_dsyms._safe_extract_tarball(bad_tar, Path(tmp) / "extract_bad")

            # Symlink member and bare .dSYM top-level entry must be rejected.
            sym_tar = Path(tmp) / "sym.tar.gz"
            with tarfile.open(sym_tar, "w:gz") as tar:
                info = tarfile.TarInfo("App.framework.dSYM/link")
                info.type = tarfile.SYMTYPE
                info.linkname = "/etc/passwd"
                tar.addfile(info)
            with self.assertRaises(DsymError):
                apple_dsyms._safe_extract_tarball(sym_tar, Path(tmp) / "extract_sym")

            bare_tar = Path(tmp) / "bare.tar.gz"
            with tarfile.open(bare_tar, "w:gz") as tar:
                info = tarfile.TarInfo(".dSYM/Contents/Info.plist")
                info.size = 1
                tar.addfile(info, io.BytesIO(b"x"))
            with self.assertRaises(DsymError):
                apple_dsyms._safe_extract_tarball(bare_tar, Path(tmp) / "extract_bare")

    def test_fetch_rejects_option_injection_dangling_symlink_and_refreshes_managed_cache(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tmp_path = Path(tmp)
            archive = _make_ios_archive(tmp_path)
            fake_gh = FakeGhReleases()
            ledger = MemoryLedger()
            record = archive_dsyms(
                platform="ios",
                release_version="1.0.50+1102",
                dsyms_dir=archive / "dSYMs",
                output_dir=tmp_path / "pkg",
                source_commit=SHA_COMMIT,
                xcode_build="18C52",
                codemagic_build_id="cm123",
                workflow_id="ios-build",
                ledger=ledger,
                run=fake_gh.run,
                sleep=lambda _: None,
                which=lambda _: None,
            )

            # Mismatched release_tag, flag-like asset_name, and bool build_number=True are rejected.
            for mutated in (
                {**record, "release_tag": "--clobber"},
                {**record, "release_tag": "ios-dsyms-9999"},
                {**record, "asset_name": "--pattern-flag.tar.gz"},
                {**record, "build_number": True, "release_version": "1.0.50+1", "release_tag": "ios-dsyms-1"},
            ):
                bad_ledger = MemoryLedger({symbol_index_path("ios", 1 if mutated["build_number"] is True else 1102): mutated})
                with self.assertRaises(DsymError):
                    fetch_dsyms(
                        "1" if mutated["build_number"] is True else "1102",
                        platform="ios",
                        cache_root=tmp_path / "cache_bad",
                        ledger=bad_ledger,
                        run=fake_gh.run,
                        sleep=lambda _: None,
                    )

            # Dangling symlink at out_dir must fail before invoking gh release download.
            dangling = tmp_path / "dangling_out"
            dangling.symlink_to(tmp_path / "does_not_exist")
            calls_before = len(fake_gh.commands)
            with self.assertRaises(DsymError):
                fetch_dsyms(
                    "1102",
                    platform="ios",
                    out_dir=dangling,
                    ledger=ledger,
                    run=fake_gh.run,
                    sleep=lambda _: None,
                )
            self.assertEqual(calls_before, len(fake_gh.commands))

            # Managed cache with corrupt manifest or no manifest refreshes cleanly with no_cache=True.
            cache_root = tmp_path / "cache"
            managed = cache_root / "ios" / "1.0.50+1102"
            (managed / "App.framework.dSYM").mkdir(parents=True)
            (managed / ".manifest.json").write_text("{corrupt", encoding="utf-8")
            refreshed = fetch_dsyms(
                "1102",
                platform="ios",
                cache_root=cache_root,
                no_cache=True,
                ledger=ledger,
                run=fake_gh.run,
                sleep=lambda _: None,
            )
            self.assertEqual(managed, refreshed)
            self.assertTrue((managed / "Runner.app.dSYM/Contents/Resources/DWARF/Runner").is_file())


if __name__ == "__main__":
    unittest.main()
