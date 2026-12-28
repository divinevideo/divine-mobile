#!/usr/bin/env python3
"""Archive, fetch, backfill, and symbolicate Apple TestFlight dSYMs.

Every iOS and macOS TestFlight build packages its ``Runner.xcarchive/dSYMs``
directory into a deterministic ``.tar.gz`` archive, validates that
``App.framework.dSYM`` and the app bundle dSYM are present, uploads the archive
to a private GitHub Release in ``divinevideo/divine-release-provenance``, and
records a create-only JSON index at ``symbols/<platform>/<build_number>.json``.

Engineers and agents can then fetch dSYMs or symbolicate exported ``AppHang``
logs directly by build number without hunting through expired Codemagic build
artifacts:

    python3 mobile/scripts/apple_dsyms.py fetch 1102
    python3 mobile/scripts/apple_dsyms.py symbolicate --log openvine_logs.txt
"""

from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import os
import plistlib
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import time
import urllib.error
import urllib.request
import zlib
from datetime import UTC, datetime
from pathlib import Path
from typing import Callable, Mapping, Sequence

# Ensure sibling release_train package is importable regardless of cwd.
_SCRIPTS_DIR = Path(__file__).resolve().parent
if str(_SCRIPTS_DIR) not in sys.path:
    sys.path.insert(0, str(_SCRIPTS_DIR))

from release_train.ledger import GhLedgerStore, LedgerError
from release_train.providers import (
    ArtifactRedirect,
    NoRedirect,
    ProviderError,
    validate_artifact_url,
)

DEFAULT_REPOSITORY = "divinevideo/divine-release-provenance"
SUPPORTED_PLATFORMS = ("ios", "macos")
DEFAULT_CACHE_ROOT = Path.home() / ".cache" / "divine" / "dsyms"
SCHEMA_VERSION = 1
_UPLOAD_MAX_ATTEMPTS = 3

_VERSION_RE = re.compile(r"^([0-9]+\.[0-9]+\.[0-9]+)\+([1-9][0-9]*)$")
_BUILD_NUMBER_RE = re.compile(r"^[1-9][0-9]*$")
_BUILD_ID_RE = re.compile(r"^[A-Za-z0-9_-]+$")
_SHA40_RE = re.compile(r"^[0-9a-f]{40}$")
_SHA64_RE = re.compile(r"^[0-9a-f]{64}$")
_SAFE_TOKEN_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]*$")
_SAFE_BINARY_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]*$")
_UUID_LINE_RE = re.compile(r"^UUID:\s+([0-9A-Fa-f-]+)\s+\(([^)]+)\)\s+(.+)$")
_FRAME_RE = re.compile(r"\b([A-Za-z0-9_.-]+)\+(0x[0-9a-fA-F]+)\b")
_OFFSET_RE = re.compile(r"^0x[0-9a-fA-F]+$")
_LOG_VERSION_PATTERNS = (
    re.compile(r"^App Version:\s*([0-9]+\.[0-9]+\.[0-9]+\+[1-9][0-9]*)\b"),
    re.compile(r"\[BUILD\][^\n]*?\b([0-9]+\.[0-9]+\.[0-9]+\+[1-9][0-9]*)\b"),
    re.compile(r"^Build:\s*([0-9]+\.[0-9]+\.[0-9]+\+[1-9][0-9]*)\b"),
)
_LOG_PLATFORM_RE = re.compile(r"^Platform:\s*(ios|macos)\b", re.IGNORECASE)


class DsymError(RuntimeError):
    """Raised when dSYM validation, archival, retrieval, or symbolication fails."""


def symbol_index_path(platform: str, build_number: int) -> str:
    _validate_platform(platform)
    return f"symbols/{platform}/{build_number}.json"


def release_tag_for(platform: str, build_number: int) -> str:
    _validate_platform(platform)
    return f"{platform}-dsyms-{build_number}"


def asset_name_for(platform: str, build_name: str, build_number: int) -> str:
    _validate_platform(platform)
    # Avoid '+' because GitHub Releases rewrites '+' to '.' in asset filenames.
    return f"{platform}-{build_name}-b{build_number}-dSYMs.tar.gz"


def manifest_name_for(platform: str, build_number: int) -> str:
    _validate_platform(platform)
    return f"{platform}-{build_number}-symbols.json"


def _validate_platform(platform: str) -> str:
    if platform not in SUPPORTED_PLATFORMS:
        raise DsymError(
            f"unsupported platform {platform!r}; expected one of {', '.join(SUPPORTED_PLATFORMS)}"
        )
    return platform


def parse_build_spec(spec: str) -> tuple[str | None, int]:
    """Parse '1101' or '1.0.50+1101' into (optional release_version, build_number)."""
    cleaned = spec.strip()
    version_match = _VERSION_RE.fullmatch(cleaned)
    if version_match:
        return cleaned, int(version_match.group(2))
    if _BUILD_NUMBER_RE.fullmatch(cleaned):
        return None, int(cleaned)
    raise DsymError(
        f"invalid build specifier {spec!r}; expected a build number (e.g. 1101) "
        "or version+build (e.g. 1.0.50+1101)"
    )


def _read_env_file(path: Path) -> dict[str, str]:
    if not path.is_file():
        raise DsymError(f"release env file not found: {path}")
    values: dict[str, str] = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        values[key.strip()] = value.strip()
    return values


def _sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _gh_subprocess_env(env: Mapping[str, str]) -> dict[str, str]:
    """Use PROVENANCE_TOKEN exclusively when set; never leak public GITHUB_TOKEN."""
    merged = dict(env)
    provenance_token = (merged.get("PROVENANCE_TOKEN") or "").strip()
    if provenance_token:
        merged["GH_TOKEN"] = provenance_token
        merged.pop("GITHUB_TOKEN", None)
    return merged


def _run_gh(
    args: Sequence[str],
    *,
    env: Mapping[str, str],
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
) -> subprocess.CompletedProcess:
    return run(
        ["gh", *args],
        capture_output=True,
        text=True,
        check=False,
        env=_gh_subprocess_env(env),
    )


def _retry_gh(
    args: Sequence[str],
    *,
    env: Mapping[str, str],
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
    sleep: Callable[[float], None] = time.sleep,
    attempts: int = _UPLOAD_MAX_ATTEMPTS,
) -> subprocess.CompletedProcess:
    last_result: subprocess.CompletedProcess | None = None
    for attempt in range(1, attempts + 1):
        result = _run_gh(args, env=env, run=run)
        if result.returncode == 0:
            return result
        last_result = result
        stderr = (result.stderr or "").strip()
        # Do not retry client-side 4xx validation/permission/conflict errors.
        if any(code in stderr for code in ("HTTP 400", "HTTP 401", "HTTP 403", "HTTP 404", "HTTP 422")):
            break
        if attempt < attempts:
            sleep(min(1.0 * (2 ** (attempt - 1)), 4.0))
    assert last_result is not None
    return last_result


def _find_dwarf_binaries(bundle_dir: Path) -> list[Path]:
    dwarf_dir = bundle_dir / "Contents" / "Resources" / "DWARF"
    if not dwarf_dir.is_dir():
        return []
    return sorted(
        entry
        for entry in dwarf_dir.iterdir()
        if entry.is_file() and not entry.is_symlink() and entry.stat().st_size > 0
    )


def validate_dsyms_dir(dsyms_dir: Path, platform: str) -> list[str]:
    """Validate that required dSYM bundles exist and return sorted bundle names."""
    _validate_platform(platform)
    if not dsyms_dir.is_dir():
        raise DsymError(f"dSYM directory not found: {dsyms_dir}")

    bundles = sorted(
        entry
        for entry in dsyms_dir.iterdir()
        if entry.is_dir() and not entry.is_symlink() and entry.name.endswith(".dSYM")
    )
    if not bundles:
        raise DsymError(f"no *.dSYM bundles found in {dsyms_dir}")

    # Reject symlinks inside dSYM bundles so archive extraction stays strictly regular files/dirs.
    for bundle in bundles:
        for root, dirnames, filenames in os.walk(bundle):
            for name in list(dirnames) + list(filenames):
                candidate = Path(root) / name
                if candidate.is_symlink():
                    raise DsymError(
                        f"refusing symlink inside dSYM bundle: {candidate}"
                    )

    app_framework_dwarf = dsyms_dir / "App.framework.dSYM" / "Contents" / "Resources" / "DWARF" / "App"
    if (
        not app_framework_dwarf.is_file()
        or app_framework_dwarf.is_symlink()
        or app_framework_dwarf.stat().st_size == 0
    ):
        raise DsymError(
            f"missing or empty App.framework.dSYM DWARF binary at {app_framework_dwarf}"
        )

    if platform == "ios":
        runner_dwarf = dsyms_dir / "Runner.app.dSYM" / "Contents" / "Resources" / "DWARF" / "Runner"
        if (
            not runner_dwarf.is_file()
            or runner_dwarf.is_symlink()
            or runner_dwarf.stat().st_size == 0
        ):
            raise DsymError(
                f"missing or empty Runner.app.dSYM DWARF binary at {runner_dwarf}"
            )
    else:
        app_bundles = [b for b in bundles if b.name.endswith(".app.dSYM")]
        if not any(_find_dwarf_binaries(bundle) for bundle in app_bundles):
            raise DsymError(
                f"missing macOS *.app.dSYM DWARF binary in {dsyms_dir}"
            )

    return [bundle.name for bundle in bundles]


def extract_uuids(
    dsyms_dir: Path,
    *,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
    which: Callable[[str], str | None] = shutil.which,
) -> dict[str, list[dict[str, str]]]:
    """Return Mach-O UUIDs per DWARF binary when dwarfdump is available."""
    if not which("dwarfdump"):
        return {}
    uuids: dict[str, list[dict[str, str]]] = {}
    bundles = sorted(
        entry
        for entry in dsyms_dir.iterdir()
        if entry.is_dir() and not entry.is_symlink() and entry.name.endswith(".dSYM")
    )
    for bundle in bundles:
        for dwarf in _find_dwarf_binaries(bundle):
            result = run(
                ["dwarfdump", "--uuid", str(dwarf)],
                capture_output=True,
                text=True,
                check=False,
            )
            if result.returncode != 0:
                continue
            entries: list[dict[str, str]] = []
            for line in result.stdout.splitlines():
                match = _UUID_LINE_RE.match(line.strip())
                if match:
                    entries.append(
                        {"arch": match.group(2).strip(), "uuid": match.group(1).upper()}
                    )
            if entries:
                entries.sort(key=lambda item: (item["arch"], item["uuid"]))
                uuids[f"{bundle.name}/{dwarf.name}"] = entries
    return uuids


def read_xcode_build_from_archive(archive_dir: Path | None, platform: str) -> str:
    """Read DTXcodeBuild from Runner.xcarchive if present."""
    if archive_dir is None:
        return ""
    apps_dir = archive_dir / "Products" / "Applications"
    if not apps_dir.is_dir():
        return ""
    for app in sorted(apps_dir.glob("*.app")):
        plist_candidates = (
            [app / "Info.plist"]
            if platform == "ios"
            else [app / "Contents" / "Info.plist", app / "Info.plist"]
        )
        for plist_path in plist_candidates:
            if plist_path.is_file():
                try:
                    data = plistlib.loads(plist_path.read_bytes())
                except (OSError, plistlib.InvalidFileException, ValueError):
                    continue
                xcode_build = data.get("DTXcodeBuild")
                if isinstance(xcode_build, str) and xcode_build.strip():
                    return xcode_build.strip()
    return ""


def create_deterministic_tarball(dsyms_dir: Path, output_path: Path) -> tuple[str, int]:
    """Package all *.dSYM bundles deterministically and return (sha256, size_bytes)."""
    output_path.parent.mkdir(parents=True, exist_ok=True)
    bundles = sorted(
        entry
        for entry in dsyms_dir.iterdir()
        if entry.is_dir() and not entry.is_symlink() and entry.name.endswith(".dSYM")
    )
    if not bundles:
        raise DsymError(f"no *.dSYM bundles found in {dsyms_dir}")

    entries: list[tuple[str, Path]] = []
    for bundle in bundles:
        entries.append((bundle.name, bundle))
        for root, dirnames, filenames in os.walk(bundle):
            dirnames.sort()
            filenames.sort()
            root_path = Path(root)
            for name in dirnames:
                full = root_path / name
                rel = full.relative_to(dsyms_dir).as_posix()
                entries.append((rel, full))
            for name in filenames:
                full = root_path / name
                rel = full.relative_to(dsyms_dir).as_posix()
                entries.append((rel, full))

    entries.sort(key=lambda item: item[0])

    tmp_path = output_path.with_suffix(output_path.suffix + ".tmp")
    try:
        with tmp_path.open("wb") as raw_handle:
            with gzip.GzipFile(filename="", mode="wb", fileobj=raw_handle, mtime=0) as gz_handle:
                with tarfile.open(fileobj=gz_handle, mode="w", format=tarfile.PAX_FORMAT) as tar:
                    for arcname, source_path in entries:
                        if source_path.is_symlink():
                            raise DsymError(f"refusing symlink inside dSYM bundle: {source_path}")
                        if not (source_path.is_dir() or source_path.is_file()):
                            raise DsymError(f"refusing non-regular file inside dSYM bundle: {source_path}")
                        tarinfo = tar.gettarinfo(str(source_path), arcname=arcname)
                        tarinfo.mtime = 0
                        tarinfo.uid = 0
                        tarinfo.gid = 0
                        tarinfo.uname = ""
                        tarinfo.gname = ""
                        if source_path.is_dir():
                            tarinfo.mode = 0o755
                            tar.addfile(tarinfo)
                        else:
                            tarinfo.mode = 0o755 if (tarinfo.mode & 0o111) else 0o644
                            with source_path.open("rb") as file_handle:
                                tar.addfile(tarinfo, file_handle)
        tmp_path.replace(output_path)
    finally:
        if tmp_path.exists():
            tmp_path.unlink()

    return _sha256_file(output_path), output_path.stat().st_size


def _safe_extract_tarball(tarball_path: Path, dest_dir: Path) -> None:
    dest_dir.mkdir(parents=True, exist_ok=True)
    resolved_dest = dest_dir.resolve()
    try:
        with tarfile.open(tarball_path, mode="r:gz") as tar:
            members = tar.getmembers()
            if not members:
                raise DsymError(f"dSYM tarball is empty: {tarball_path}")
            for member in members:
                name = member.name
                if not name or name.startswith("/") or "\\" in name:
                    raise DsymError(f"unsafe tar entry path: {name!r}")
                parts = Path(name).parts
                if any(part in ("", ".", "..") for part in parts):
                    raise DsymError(f"unsafe tar entry path component: {name!r}")
                if not (len(parts[0]) > len(".dSYM") and parts[0].endswith(".dSYM")):
                    raise DsymError(f"unexpected top-level tar entry outside *.dSYM: {name!r}")
                if not (member.isdir() or member.isfile()):
                    raise DsymError(f"refusing non-file/non-dir tar entry: {name!r}")
                target = (resolved_dest / name).resolve()
                if not target.is_relative_to(resolved_dest):
                    raise DsymError(f"tar entry escapes destination directory: {name!r}")
                if member.isdir():
                    target.mkdir(parents=True, exist_ok=True)
                else:
                    target.parent.mkdir(parents=True, exist_ok=True)
                    extracted = tar.extractfile(member)
                    if extracted is None:
                        raise DsymError(f"could not read tar entry: {name!r}")
                    with extracted, target.open("wb") as out_handle:
                        shutil.copyfileobj(extracted, out_handle)
                    if member.mode & 0o111:
                        target.chmod(0o755)
                    else:
                        target.chmod(0o644)
    except (tarfile.TarError, EOFError, zlib.error) as error:
        raise DsymError(f"corrupt dSYM tarball {tarball_path}: {error}") from error


def _records_compatible(existing: dict, expected: dict) -> bool:
    keys = (
        "platform",
        "release_version",
        "build_name",
        "build_number",
        "release_tag",
        "asset_name",
        "asset_sha256",
        "asset_size_bytes",
    )
    return all(existing.get(key) == expected.get(key) for key in keys)


def _fetch_release_metadata(
    repo: str,
    tag: str,
    *,
    env: Mapping[str, str],
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
) -> dict | None:
    result = _run_gh(["api", f"repos/{repo}/releases/tags/{tag}"], env=env, run=run)
    if result.returncode == 0:
        try:
            payload = json.loads(result.stdout)
        except ValueError as error:
            raise DsymError(f"unreadable GitHub release payload for {tag}: {error}") from error
        if not isinstance(payload, dict):
            raise DsymError(f"unexpected GitHub release payload for {tag}")
        return payload
    stderr = (result.stderr or "").strip()
    if "HTTP 404" in stderr or "Not Found" in stderr:
        return None
    raise DsymError(f"could not inspect GitHub release {tag} in {repo}: {stderr}")


def _verify_existing_asset(asset: dict, local_path: Path, expected_sha256: str, expected_size: int) -> None:
    state = asset.get("state")
    if state is not None and state != "uploaded":
        raise DsymError(
            f"release asset {local_path.name} is not uploaded (state={state!r}); refusing to reuse"
        )
    remote_size = asset.get("size")
    if remote_size is not None and remote_size != expected_size:
        raise DsymError(
            f"release asset {local_path.name} already exists with different size "
            f"(remote={remote_size}, local={expected_size}); refusing to overwrite"
        )
    digest = asset.get("digest")
    if isinstance(digest, str) and digest:
        expected_digest = f"sha256:{expected_sha256}"
        if digest.lower() != expected_digest.lower():
            raise DsymError(
                f"release asset {local_path.name} already exists with different sha256 "
                f"(remote={digest}, local={expected_digest}); refusing to overwrite"
            )


def _publish_to_provenance(
    *,
    record: dict,
    tarball_path: Path,
    repo: str,
    env: Mapping[str, str],
    ledger=None,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
    sleep: Callable[[float], None] = time.sleep,
) -> None:
    platform = record["platform"]
    build_number = record["build_number"]
    release_version = record["release_version"]
    tag = record["release_tag"]
    index_path = symbol_index_path(platform, build_number)

    store = ledger or GhLedgerStore(
        repo, run=run, sleep=sleep, token=(env.get("PROVENANCE_TOKEN") or None)
    )

    # Check if an immutable index record already exists before mutating releases.
    existing_paths = store.paths()
    if index_path in existing_paths:
        existing_record = store.read_json(index_path)
        if not _records_compatible(existing_record, record):
            raise DsymError(
                f"conflicting symbol index already exists at {index_path}; refusing to overwrite"
            )

    release = _fetch_release_metadata(repo, tag, env=env, run=run)
    if release is None:
        platform_label = "iOS" if platform == "ios" else "macOS"
        notes = (
            f"Archived {platform_label} dSYMs for `{release_version}`.\n\n"
            f"- Source commit: `{record['source_commit']}`\n"
            f"- Asset: `{record['asset_name']}`\n"
            f"- SHA-256: `{record['asset_sha256']}`\n"
        )
        create = _retry_gh(
            [
                "release",
                "create",
                tag,
                "--repo",
                repo,
                "--target",
                "main",
                "--prerelease",
                "--latest=false",
                "--title",
                f"{platform_label} dSYMs {release_version}",
                "--notes",
                notes,
            ],
            env=env,
            run=run,
            sleep=sleep,
        )
        if create.returncode != 0:
            # Handle race where another attempt created the release concurrently.
            release = _fetch_release_metadata(repo, tag, env=env, run=run)
            if release is None:
                raise DsymError(
                    f"failed to create GitHub release {tag} in {repo}: {create.stderr.strip()}"
                )
        else:
            release = _fetch_release_metadata(repo, tag, env=env, run=run) or {"assets": []}

    existing_assets = {
        asset.get("name"): asset
        for asset in (release.get("assets") or [])
        if isinstance(asset, dict) and asset.get("name")
    }

    tarball_sha = record["asset_sha256"]
    tarball_size = record["asset_size_bytes"]

    if tarball_path.name in existing_assets:
        _verify_existing_asset(
            existing_assets[tarball_path.name], tarball_path, tarball_sha, tarball_size
        )
    else:
        upload = _retry_gh(
            ["release", "upload", tag, str(tarball_path), "--repo", repo],
            env=env,
            run=run,
            sleep=sleep,
        )
        if upload.returncode != 0:
            refreshed = _fetch_release_metadata(repo, tag, env=env, run=run) or {}
            refreshed_assets = {
                asset.get("name"): asset
                for asset in (refreshed.get("assets") or [])
                if isinstance(asset, dict) and asset.get("name")
            }
            if tarball_path.name in refreshed_assets:
                _verify_existing_asset(
                    refreshed_assets[tarball_path.name],
                    tarball_path,
                    tarball_sha,
                    tarball_size,
                )
            else:
                raise DsymError(
                    f"failed to upload {tarball_path.name} to {repo}@{tag}: {upload.stderr.strip()}"
                )

    if index_path not in existing_paths:
        created = store.create_json(
            index_path,
            record,
            f"Record {platform} dSYMs for {release_version}",
        )
        if not created:
            raced = store.read_json(index_path)
            if not _records_compatible(raced, record):
                raise DsymError(
                    f"conflicting symbol index was created concurrently at {index_path}"
                )


def archive_dsyms(
    *,
    platform: str,
    release_version: str,
    dsyms_dir: Path,
    output_dir: Path,
    source_commit: str,
    xcode_build: str = "",
    codemagic_build_id: str = "",
    workflow_id: str = "",
    repo: str = DEFAULT_REPOSITORY,
    dry_run: bool = False,
    env: Mapping[str, str] = os.environ,
    ledger=None,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
    sleep: Callable[[float], None] = time.sleep,
    which: Callable[[str], str | None] = shutil.which,
    now: datetime | None = None,
) -> dict:
    """Validate, package, and optionally publish dSYMs to divine-release-provenance."""
    _validate_platform(platform)
    match = _VERSION_RE.fullmatch(release_version.strip())
    if not match:
        raise DsymError(f"invalid release version {release_version!r}; expected X.Y.Z+N")
    build_name = match.group(1)
    build_number = int(match.group(2))

    if source_commit and not _SHA40_RE.fullmatch(source_commit):
        raise DsymError(f"invalid source commit SHA: {source_commit!r}")

    bundles = validate_dsyms_dir(dsyms_dir, platform)
    uuids = extract_uuids(dsyms_dir, run=run, which=which)

    asset_name = asset_name_for(platform, build_name, build_number)
    manifest_name = manifest_name_for(platform, build_number)
    tarball_path = output_dir / asset_name
    manifest_path = output_dir / manifest_name

    asset_sha256, asset_size_bytes = create_deterministic_tarball(dsyms_dir, tarball_path)

    record = {
        "schema": SCHEMA_VERSION,
        "platform": platform,
        "release_version": release_version,
        "build_name": build_name,
        "build_number": build_number,
        "source_commit": source_commit,
        "xcode_build": xcode_build,
        "codemagic_build_id": codemagic_build_id,
        "workflow_id": workflow_id,
        "repository": repo,
        "release_tag": release_tag_for(platform, build_number),
        "asset_name": asset_name,
        "asset_sha256": asset_sha256,
        "asset_size_bytes": asset_size_bytes,
        "dsym_bundles": bundles,
        "uuids": uuids,
        "recorded_at": (now or datetime.now(UTC)).isoformat(),
    }

    output_dir.mkdir(parents=True, exist_ok=True)
    manifest_path.write_text(
        json.dumps(record, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )

    if not dry_run:
        _publish_to_provenance(
            record=record,
            tarball_path=tarball_path,
            repo=repo,
            env=env,
            ledger=ledger,
            run=run,
            sleep=sleep,
        )

    return record


def archive_from_ci(
    *,
    platform: str,
    dsyms_dir: Path | None = None,
    archive_dir: Path | None = None,
    release_env_path: Path | None = None,
    output_dir: Path | None = None,
    repo: str | None = None,
    dry_run: bool = False,
    env: Mapping[str, str] = os.environ,
    ledger=None,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
    sleep: Callable[[float], None] = time.sleep,
    which: Callable[[str], str | None] = shutil.which,
    now: datetime | None = None,
) -> dict:
    """CI entry point reading build/shorebird/<platform>_release.env and Runner.xcarchive."""
    _validate_platform(platform)
    resolved_archive = archive_dir or Path(f"build/{platform}/archive/Runner.xcarchive")
    resolved_dsyms = dsyms_dir or (resolved_archive / "dSYMs")
    resolved_env = release_env_path or Path(f"build/shorebird/{platform}_release.env")
    resolved_output = output_dir or Path(f"build/{platform}/dsyms")
    resolved_repo = repo or env.get("SHOREBIRD_PROVENANCE_REPOSITORY") or DEFAULT_REPOSITORY

    values = _read_env_file(resolved_env)
    release_version = values.get("SHOREBIRD_RELEASE_VERSION", "")
    if not _VERSION_RE.fullmatch(release_version):
        raise DsymError(
            f"invalid SHOREBIRD_RELEASE_VERSION in {resolved_env}: {release_version!r}"
        )

    git_head = run(
        ["git", "rev-parse", "HEAD"], capture_output=True, text=True, check=False
    )
    if git_head.returncode != 0:
        raise DsymError(f"could not resolve git HEAD: {git_head.stderr.strip()}")
    source_commit = git_head.stdout.strip()
    if not _SHA40_RE.fullmatch(source_commit):
        raise DsymError(f"invalid git HEAD SHA: {source_commit!r}")

    expected_sha = values.get("RELEASE_SOURCE_SHA", "")
    if expected_sha and expected_sha != source_commit:
        raise DsymError(
            f"allocated RELEASE_SOURCE_SHA ({expected_sha}) does not match HEAD ({source_commit})"
        )

    xcode_build = read_xcode_build_from_archive(resolved_archive, platform)
    return archive_dsyms(
        platform=platform,
        release_version=release_version,
        dsyms_dir=resolved_dsyms,
        output_dir=resolved_output,
        source_commit=source_commit,
        xcode_build=xcode_build,
        codemagic_build_id=(env.get("CM_BUILD_ID") or "").strip(),
        workflow_id=(env.get("CM_WORKFLOW_ID") or "").strip(),
        repo=resolved_repo,
        dry_run=dry_run,
        env=env,
        ledger=ledger,
        run=run,
        sleep=sleep,
        which=which,
        now=now,
    )


def _lookup_historical_build(
    *,
    platform: str,
    build_number: int,
    expected_release_version: str | None,
    ledger,
) -> dict[str, str]:
    """Best-effort provenance lookup for builds cut before dSYM archival existed."""
    info: dict[str, str] = {}
    try:
        paths = ledger.paths()
    except LedgerError:
        return info

    suffix = f"+{build_number}.json"
    prefix = f"releases/{platform}/"
    release_matches = sorted(
        path for path in paths if path.startswith(prefix) and path.endswith(suffix)
    )
    if expected_release_version:
        exact = f"releases/{platform}/{expected_release_version}.json"
        if exact in paths:
            release_matches = [exact]

    if release_matches:
        try:
            rel = ledger.read_json(release_matches[0])
        except LedgerError:
            rel = {}
        if isinstance(rel.get("release_version"), str):
            info["release_version"] = rel["release_version"]
        commit = rel.get("source_commit") or rel.get("build_source_commit")
        if isinstance(commit, str) and _SHA40_RE.fullmatch(commit):
            info["source_commit"] = commit
        if isinstance(rel.get("xcode_build"), str) and rel["xcode_build"]:
            info["xcode_build"] = rel["xcode_build"]
        if isinstance(rel.get("codemagic_build_id"), str) and rel["codemagic_build_id"]:
            info["codemagic_build_id"] = rel["codemagic_build_id"]

    alloc_path = f"allocations/builds/{platform}/{build_number}.json"
    if alloc_path in paths:
        try:
            alloc = ledger.read_json(alloc_path)
        except LedgerError:
            alloc = {}
        if "source_commit" not in info and isinstance(alloc.get("source_sha"), str):
            if _SHA40_RE.fullmatch(alloc["source_sha"]):
                info["source_commit"] = alloc["source_sha"]
        if "release_version" not in info and isinstance(alloc.get("version"), str):
            info["release_version"] = f"{alloc['version']}+{build_number}"

    if "codemagic_build_id" not in info and "coordinator/state-v1.json" in paths:
        try:
            state = ledger.read_json("coordinator/state-v1.json")
        except LedgerError:
            state = {}
        target_sha = info.get("source_commit")
        operations = state.get("operations") if isinstance(state, dict) else None
        if isinstance(operations, dict) and target_sha:
            for op in operations.values():
                if not isinstance(op, dict):
                    continue
                action = op.get("action") or {}
                if action.get("kind") != "build" or action.get("platform") != platform:
                    continue
                if action.get("sha") != target_sha:
                    continue
                build_id = (op.get("result") or {}).get("build_id") or op.get("build_id")
                if isinstance(build_id, str) and build_id:
                    info["codemagic_build_id"] = build_id
                    break

    return info


def _ensure_safe_target_dir(
    dest_dir: Path,
    record: dict | None = None,
    *,
    is_managed_cache: bool = False,
) -> None:
    """Refuse to overwrite a symlink or an arbitrary non-empty directory."""
    if dest_dir.is_symlink():
        raise DsymError(f"destination path is a symlink: {dest_dir}")
    if not dest_dir.exists():
        return
    if not dest_dir.is_dir():
        raise DsymError(f"destination path is not a directory: {dest_dir}")
    entries = list(dest_dir.iterdir())
    if not entries:
        return
    marker = dest_dir / ".manifest.json"
    if record and marker.is_file() and not marker.is_symlink():
        try:
            cached = json.loads(marker.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            cached = None
        bundles = record.get("dsym_bundles")
        if cached == record and isinstance(bundles, list) and all(
            entry == marker or (
                entry.name in bundles
                and len(entry.name) > len(".dSYM")
                and entry.name.endswith(".dSYM")
                and entry.is_dir()
                and not entry.is_symlink()
            )
            for entry in entries
        ):
            return
    # A managed cache directory may contain a corrupt manifest or bundles
    # recovered from Codemagic (no manifest yet). Allow refreshing it only if
    # every entry is strictly a non-symlink *.dSYM directory or .manifest.json.
    if is_managed_cache and all(
        (entry == marker and entry.is_file() and not entry.is_symlink())
        or (
            len(entry.name) > len(".dSYM")
            and entry.name.endswith(".dSYM")
            and entry.is_dir()
            and not entry.is_symlink()
        )
        for entry in entries
    ):
        return
    raise DsymError(
        f"refusing to overwrite non-empty directory that does not look like a dSYM cache: {dest_dir}"
    )


def _download_from_codemagic(
    *,
    build_id: str,
    platform: str,
    dest_dir: Path,
    token: str,
    is_managed_cache: bool = False,
    urlopen: Callable[..., object] | None = None,
) -> Path | None:
    """Attempt to recover dSYMs for a historical build via Codemagic API."""
    if not isinstance(build_id, str) or not _BUILD_ID_RE.fullmatch(build_id):
        raise DsymError(f"invalid Codemagic build id: {build_id!r}")
    _ensure_safe_target_dir(dest_dir, is_managed_cache=is_managed_cache)

    if urlopen is None:
        metadata_open = urllib.request.build_opener(NoRedirect).open
        artifact_open = urllib.request.build_opener(ArtifactRedirect).open
    else:
        metadata_open = urlopen
        artifact_open = urlopen

    def artifact_request(url: str) -> urllib.request.Request:
        try:
            validate_artifact_url(url, authenticated=True)
        except ProviderError as error:
            raise DsymError("Unexpected artifact origin") from error
        request = urllib.request.Request(url)
        request.add_unredirected_header("x-auth-token", token)
        return request

    req = urllib.request.Request(
        f"https://api.codemagic.io/builds/{build_id}",
        headers={"x-auth-token": token, "Accept": "application/json"},
    )
    try:
        with metadata_open(req, timeout=30) as response:
            payload = json.loads(response.read().decode("utf-8"))
    except ProviderError as error:
        raise DsymError("Unexpected Codemagic API response") from error
    except (urllib.error.URLError, TimeoutError, ValueError, OSError):
        return None

    build = payload.get("build") if isinstance(payload, dict) else None
    artefacts = build.get("artefacts") if isinstance(build, dict) else None
    if not isinstance(artefacts, list) or not artefacts:
        return None

    # Prefer a packaged dSYMs tarball if present.
    tarball_artefact = next(
        (
            item
            for item in artefacts
            if isinstance(item, dict)
            and isinstance(item.get("name"), str)
            and item["name"].endswith("-dSYMs.tar.gz")
            and isinstance(item.get("url"), str)
        ),
        None,
    )

    with tempfile.TemporaryDirectory(prefix="divine-dsym-cm-") as tmp:
        tmp_path = Path(tmp)
        extract_dir = tmp_path / "extracted"
        extract_dir.mkdir()

        if tarball_artefact is not None:
            tar_file = tmp_path / "dsyms.tar.gz"
            dl_req = artifact_request(tarball_artefact["url"])
            try:
                with artifact_open(dl_req, timeout=120) as resp, tar_file.open("wb") as out:
                    shutil.copyfileobj(resp, out)
            except ProviderError as error:
                raise DsymError("Unexpected artifact origin") from error
            except (urllib.error.URLError, TimeoutError, OSError):
                return None
            _safe_extract_tarball(tar_file, extract_dir)
        else:
            # Exploded Codemagic artifacts from Runner.xcarchive/dSYMs/**.
            dsym_items = []
            for item in artefacts:
                if not isinstance(item, dict):
                    continue
                url = item.get("url")
                rel_name = item.get("name")
                if not isinstance(url, str) or not isinstance(rel_name, str):
                    continue
                if "\\" in rel_name or ".dSYM/" not in rel_name or rel_name.endswith("/"):
                    continue
                idx = rel_name.find(".dSYM/")
                prefix_start = rel_name.rfind("/", 0, idx)
                rel_subpath = rel_name[prefix_start + 1 :]
                parts = Path(rel_subpath).parts
                if (
                    len(parts) < 2
                    or not (len(parts[0]) > len(".dSYM") and parts[0].endswith(".dSYM"))
                    or any(p in ("", ".", "..") for p in parts)
                ):
                    continue
                dsym_items.append((rel_subpath, url))

            if not dsym_items:
                return None

            resolved_extract = extract_dir.resolve()
            for rel_subpath, url in dsym_items:
                target = (resolved_extract / rel_subpath).resolve()
                if not target.is_relative_to(resolved_extract):
                    continue
                target.parent.mkdir(parents=True, exist_ok=True)
                dl_req = artifact_request(url)
                try:
                    with artifact_open(dl_req, timeout=120) as resp, target.open("wb") as out:
                        shutil.copyfileobj(resp, out)
                except ProviderError as error:
                    raise DsymError("Unexpected artifact origin") from error
                except (urllib.error.URLError, TimeoutError, OSError):
                    return None

        validate_dsyms_dir(extract_dir, platform)
        _ensure_safe_target_dir(dest_dir, is_managed_cache=is_managed_cache)
        dest_dir.parent.mkdir(parents=True, exist_ok=True)
        if dest_dir.exists():
            shutil.rmtree(dest_dir)
        shutil.move(str(extract_dir), str(dest_dir))
        return dest_dir


def fetch_dsyms(
    build_spec: str,
    *,
    platform: str = "ios",
    out_dir: Path | None = None,
    cache_root: Path = DEFAULT_CACHE_ROOT,
    repo: str | None = None,
    no_cache: bool = False,
    env: Mapping[str, str] = os.environ,
    ledger=None,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
    sleep: Callable[[float], None] = time.sleep,
    urlopen: Callable[..., object] | None = None,
) -> Path:
    """Fetch and verify dSYMs for a TestFlight build, returning the extracted directory."""
    _validate_platform(platform)
    expected_version, build_number = parse_build_spec(build_spec)
    resolved_repo = repo or env.get("SHOREBIRD_PROVENANCE_REPOSITORY") or DEFAULT_REPOSITORY
    store = ledger or GhLedgerStore(
        resolved_repo, run=run, sleep=sleep, token=(env.get("PROVENANCE_TOKEN") or None)
    )

    index_path = symbol_index_path(platform, build_number)
    try:
        record = store.read_json(index_path)
    except LedgerError:
        record = None

    if record is None:
        historical = _lookup_historical_build(
            platform=platform,
            build_number=build_number,
            expected_release_version=expected_version,
            ledger=store,
        )
        cm_build_id = historical.get("codemagic_build_id", "")
        cm_token = (env.get("CODEMAGIC_API_TOKEN") or "").strip()
        rel_ver = historical.get("release_version") or expected_version or f"build-{build_number}"
        if historical.get("release_version"):
            if not _VERSION_RE.fullmatch(rel_ver) or parse_build_spec(rel_ver)[1] != build_number:
                raise DsymError("Invalid historical release version")
            if expected_version and rel_ver != expected_version:
                raise DsymError(f"build {build_number} is {rel_ver}, not {expected_version}")
        target_dir = out_dir or (cache_root / platform / rel_ver)

        if cm_build_id and cm_token:
            recovered = _download_from_codemagic(
                build_id=cm_build_id,
                platform=platform,
                dest_dir=target_dir,
                token=cm_token,
                is_managed_cache=(out_dir is None),
                urlopen=urlopen,
            )
            if recovered is not None:
                print(
                    f"Recovered historical {platform} dSYMs for {rel_ver} from Codemagic build {cm_build_id}.\n"
                    f"Archive permanently with:\n"
                    f"  python3 mobile/scripts/apple_dsyms.py backfill --platform {platform} "
                    f"--release-version {rel_ver} --dsyms-dir {recovered}",
                    file=sys.stderr,
                )
                return recovered

        details = [f"no archived {platform} dSYMs found at {resolved_repo}:{index_path}"]
        if historical.get("release_version"):
            details.append(f"  Release version: {historical['release_version']}")
        if historical.get("source_commit"):
            details.append(f"  Source commit:   {historical['source_commit']}")
        if cm_build_id:
            details.append(f"  Codemagic build: {cm_build_id}")
            if not cm_token:
                details.append(
                    "  Tip: set CODEMAGIC_API_TOKEN to auto-fetch from Codemagic (if not expired), "
                    "or download dSYMs from that build in Codemagic UI."
                )
            else:
                details.append(
                    "  Codemagic API lookup did not return usable dSYMs (artifacts may have expired)."
                )
        details.append(
            "  If you have the dSYMs locally, archive them permanently with:\n"
            f"    python3 mobile/scripts/apple_dsyms.py backfill --platform {platform} "
            f"--release-version {rel_ver} --dsyms-dir /path/to/dSYMs"
        )
        raise DsymError("\n".join(details))

    release_version = record.get("release_version")
    release_tag = record.get("release_tag")
    asset_name = record.get("asset_name")
    expected_sha256 = record.get("asset_sha256")
    expected_tag = release_tag_for(platform, build_number)
    if (
        record.get("platform") != platform
        or type(record.get("build_number")) is not int
        or record.get("build_number") != build_number
        or not isinstance(release_version, str)
        or not _VERSION_RE.fullmatch(release_version)
        or parse_build_spec(release_version)[1] != build_number
        or not isinstance(release_tag, str)
        or release_tag != expected_tag
        or not isinstance(asset_name, str)
        or not _SAFE_TOKEN_RE.fullmatch(asset_name)
        or not isinstance(expected_sha256, str)
        or not _SHA64_RE.fullmatch(expected_sha256)
    ):
        raise DsymError(f"malformed symbol index record at {index_path}")

    if expected_version and expected_version != release_version:
        raise DsymError(
            f"build {build_number} is {release_version}, not {expected_version}"
        )

    dest_dir = out_dir or (cache_root / platform / release_version)
    is_managed_cache = out_dir is None
    sentinel = dest_dir / ".manifest.json"
    if not no_cache and not dest_dir.is_symlink() and sentinel.is_file() and not sentinel.is_symlink():
        try:
            cached = json.loads(sentinel.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            cached = {}
        if isinstance(cached, dict) and cached.get("asset_sha256") == expected_sha256:
            try:
                validate_dsyms_dir(dest_dir, platform)
                return dest_dir
            except DsymError:
                pass

    _ensure_safe_target_dir(dest_dir, record if is_managed_cache else None, is_managed_cache=is_managed_cache)
    dest_dir.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="divine-dsym-fetch-", dir=str(dest_dir.parent)) as tmp:
        tmp_path = Path(tmp)
        dl_dir = tmp_path / "download"
        dl_dir.mkdir()
        download = _retry_gh(
            [
                "release",
                "download",
                release_tag,
                "--repo",
                resolved_repo,
                "--pattern",
                asset_name,
                "--dir",
                str(dl_dir),
            ],
            env=env,
            run=run,
            sleep=sleep,
        )
        if download.returncode != 0:
            raise DsymError(
                f"failed to download {asset_name} from {resolved_repo}@{release_tag}: "
                f"{download.stderr.strip()}"
            )

        tarball = dl_dir / asset_name
        if not tarball.is_file():
            raise DsymError(f"downloaded archive missing at {tarball}")

        actual_sha = _sha256_file(tarball)
        if actual_sha != expected_sha256:
            raise DsymError(
                f"sha256 mismatch for {asset_name}: expected {expected_sha256}, got {actual_sha}"
            )

        stage_dir = tmp_path / "extracted"
        _safe_extract_tarball(tarball, stage_dir)
        validate_dsyms_dir(stage_dir, platform)
        (stage_dir / ".manifest.json").write_text(
            json.dumps(record, indent=2, sort_keys=True) + "\n", encoding="utf-8"
        )

        _ensure_safe_target_dir(
            dest_dir, record if is_managed_cache else None, is_managed_cache=is_managed_cache
        )
        if dest_dir.exists():
            shutil.rmtree(dest_dir)
        shutil.move(str(stage_dir), str(dest_dir))

    return dest_dir


def resolve_dwarf_binary(dsyms_dir: Path, binary_name: str) -> Path | None:
    """Resolve a stack binary name (e.g. 'App', 'Runner', 'Divine') to its DWARF file."""
    if not isinstance(binary_name, str) or not _SAFE_BINARY_RE.fullmatch(binary_name):
        return None
    resolved_root = dsyms_dir.resolve()
    candidates = [
        dsyms_dir / f"{binary_name}.framework.dSYM" / "Contents" / "Resources" / "DWARF" / binary_name,
        dsyms_dir / f"{binary_name}.app.dSYM" / "Contents" / "Resources" / "DWARF" / binary_name,
        dsyms_dir / f"{binary_name}.dSYM" / "Contents" / "Resources" / "DWARF" / binary_name,
    ]
    for candidate in candidates:
        if candidate.is_symlink() or not candidate.is_file():
            continue
        resolved_candidate = candidate.resolve()
        if resolved_candidate.is_relative_to(resolved_root):
            return candidate
    return None


def _detect_arch(
    dwarf_path: Path,
    requested_arch: str | None,
    *,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
    which: Callable[[str], str | None] = shutil.which,
) -> str:
    if requested_arch:
        return requested_arch
    if which("lipo"):
        result = run(
            ["lipo", "-archs", str(dwarf_path)],
            capture_output=True,
            text=True,
            check=False,
        )
        if result.returncode == 0:
            archs = result.stdout.split()
            if "arm64" in archs:
                return "arm64"
            if archs:
                return archs[0]
    return "arm64"


def parse_log_metadata(log_text: str) -> tuple[str | None, str]:
    """Extract (release_version, platform) from an exported Divine app log."""
    release_version: str | None = None
    platform = "ios"
    for line in log_text.splitlines():
        if release_version is None:
            for pattern in _LOG_VERSION_PATTERNS:
                match = pattern.search(line)
                if match:
                    release_version = match.group(1)
                    break
        plat_match = _LOG_PLATFORM_RE.match(line.strip())
        if plat_match:
            platform = plat_match.group(1).lower()
    return release_version, platform


def symbolicate_frames(
    frames: Sequence[tuple[str, str]],
    *,
    dsyms_dir: Path,
    arch: str | None = None,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
    which: Callable[[str], str | None] = shutil.which,
) -> dict[tuple[str, str], str]:
    """Run atos in batches per binary and return {(binary, offset): resolved_symbol}."""
    if not which("atos"):
        raise DsymError("atos not found on PATH (Xcode command line tools on macOS are required)")

    by_binary: dict[str, list[str]] = {}
    for binary, offset in frames:
        offsets = by_binary.setdefault(binary, [])
        if offset not in offsets:
            offsets.append(offset)

    resolved: dict[tuple[str, str], str] = {}
    for binary, offsets in by_binary.items():
        dwarf = resolve_dwarf_binary(dsyms_dir, binary)
        if dwarf is None:
            for offset in offsets:
                resolved[(binary, offset)] = f"{binary}+{offset} (no matching dSYM in archive)"
            continue

        binary_arch = _detect_arch(dwarf, arch, run=run, which=which)
        result = run(
            ["atos", "-arch", binary_arch, "-o", str(dwarf), "-offset", *offsets],
            capture_output=True,
            text=True,
            check=False,
        )
        if result.returncode != 0:
            raise DsymError(
                f"atos failed for {binary} ({dwarf}, arch={binary_arch}): {result.stderr.strip()}"
            )
        lines = result.stdout.splitlines()
        if len(lines) != len(offsets):
            raise DsymError(
                f"atos returned {len(lines)} lines for {len(offsets)} offsets on {binary}"
            )
        for offset, symbol in zip(offsets, lines):
            resolved[(binary, offset)] = symbol.strip()
    return resolved


def symbolicate_log(
    log_text: str,
    *,
    dsyms_dir: Path,
    arch: str | None = None,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
    which: Callable[[str], str | None] = shutil.which,
) -> list[str]:
    """Extract AppHang lines from an exported log and return symbolicated lines."""
    hang_lines: list[str] = []
    frames: list[tuple[str, str]] = []
    for line in log_text.splitlines():
        if "[AppHang]" in line or "Main thread blocked" in line or "Blocked in," in line:
            hang_lines.append(line)
            for match in _FRAME_RE.finditer(line):
                frames.append((match.group(1), match.group(2)))

    if not hang_lines:
        return []

    mapping = symbolicate_frames(frames, dsyms_dir=dsyms_dir, arch=arch, run=run, which=which)
    output: list[str] = []
    for line in hang_lines:
        output.append(line)
        line_frames = [(m.group(1), m.group(2)) for m in _FRAME_RE.finditer(line)]
        for binary, offset in line_frames:
            symbol = mapping.get((binary, offset), f"{binary}+{offset}")
            output.append(f"    {binary}+{offset}  ->  {symbol}")
    return output


def parse_frame_tokens(tokens: Sequence[str], default_binary: str = "App") -> list[tuple[str, str]]:
    """Parse CLI tokens like 'App+0x8aecd4' or bare '0x8aecd4' into (binary, offset)."""
    if not isinstance(default_binary, str) or not _SAFE_BINARY_RE.fullmatch(default_binary):
        raise DsymError(f"invalid binary name {default_binary!r}")
    frames: list[tuple[str, str]] = []
    for token in tokens:
        cleaned = token.strip()
        if not cleaned:
            continue
        if "+" in cleaned:
            binary, offset = cleaned.split("+", 1)
            if not _SAFE_BINARY_RE.fullmatch(binary) or not _OFFSET_RE.fullmatch(offset):
                raise DsymError(f"invalid frame token {token!r}; expected Binary+0xHEX or 0xHEX")
            frames.append((binary, offset))
        elif _OFFSET_RE.fullmatch(cleaned):
            frames.append((default_binary, cleaned))
        else:
            raise DsymError(f"invalid frame token {token!r}; expected Binary+0xHEX or 0xHEX")
    return frames


def backfill_dsyms(
    *,
    platform: str,
    release_version: str,
    dsyms_dir: Path,
    source_commit: str = "",
    xcode_build: str = "",
    codemagic_build_id: str = "",
    output_dir: Path | None = None,
    repo: str | None = None,
    dry_run: bool = False,
    env: Mapping[str, str] = os.environ,
    ledger=None,
    run: Callable[..., subprocess.CompletedProcess] = subprocess.run,
    sleep: Callable[[float], None] = time.sleep,
    which: Callable[[str], str | None] = shutil.which,
    now: datetime | None = None,
) -> dict:
    """Backfill dSYMs for a previously built TestFlight release."""
    _validate_platform(platform)
    match = _VERSION_RE.fullmatch(release_version.strip())
    if not match:
        raise DsymError(f"invalid release version {release_version!r}; expected X.Y.Z+N")
    build_number = int(match.group(2))
    resolved_repo = repo or env.get("SHOREBIRD_PROVENANCE_REPOSITORY") or DEFAULT_REPOSITORY
    store = ledger or GhLedgerStore(
        resolved_repo, run=run, sleep=sleep, token=(env.get("PROVENANCE_TOKEN") or None)
    )

    if not (source_commit and xcode_build and codemagic_build_id):
        historical = _lookup_historical_build(
            platform=platform,
            build_number=build_number,
            expected_release_version=release_version,
            ledger=store,
        )
        source_commit = source_commit or historical.get("source_commit", "")
        xcode_build = xcode_build or historical.get("xcode_build", "")
        codemagic_build_id = codemagic_build_id or historical.get("codemagic_build_id", "")

    if output_dir is not None:
        return archive_dsyms(
            platform=platform,
            release_version=release_version,
            dsyms_dir=dsyms_dir,
            output_dir=output_dir,
            source_commit=source_commit,
            xcode_build=xcode_build,
            codemagic_build_id=codemagic_build_id,
            workflow_id="manual-backfill",
            repo=resolved_repo,
            dry_run=dry_run,
            env=env,
            ledger=store,
            run=run,
            sleep=sleep,
            which=which,
            now=now,
        )

    with tempfile.TemporaryDirectory(prefix="divine-dsym-backfill-") as tmp:
        return archive_dsyms(
            platform=platform,
            release_version=release_version,
            dsyms_dir=dsyms_dir,
            output_dir=Path(tmp),
            source_commit=source_commit,
            xcode_build=xcode_build,
            codemagic_build_id=codemagic_build_id,
            workflow_id="manual-backfill",
            repo=resolved_repo,
            dry_run=dry_run,
            env=env,
            ledger=store,
            run=run,
            sleep=sleep,
            which=which,
            now=now,
        )


def _build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Archive, fetch, backfill, and symbolicate Apple TestFlight dSYMs."
    )
    sub = parser.add_subparsers(dest="command", required=True)

    p_archive = sub.add_parser(
        "archive",
        help="Validate, package, and upload dSYMs from a Codemagic Apple release build.",
    )
    p_archive.add_argument("--platform", choices=SUPPORTED_PLATFORMS, required=True)
    p_archive.add_argument("--dsyms-dir", type=Path, default=None)
    p_archive.add_argument("--archive-dir", type=Path, default=None)
    p_archive.add_argument("--release-env", type=Path, default=None)
    p_archive.add_argument("--output-dir", type=Path, default=None)
    p_archive.add_argument("--repo", default=None)
    p_archive.add_argument("--dry-run", action="store_true")

    p_backfill = sub.add_parser(
        "backfill",
        help="Archive dSYMs from an existing local directory for an earlier TestFlight build.",
    )
    p_backfill.add_argument("--platform", choices=SUPPORTED_PLATFORMS, required=True)
    p_backfill.add_argument("--release-version", required=True, help="e.g. 1.0.50+1101")
    p_backfill.add_argument("--dsyms-dir", type=Path, required=True)
    p_backfill.add_argument("--source-commit", default="")
    p_backfill.add_argument("--xcode-build", default="")
    p_backfill.add_argument("--codemagic-build-id", default="")
    p_backfill.add_argument("--output-dir", type=Path, default=None)
    p_backfill.add_argument("--repo", default=None)
    p_backfill.add_argument("--dry-run", action="store_true")

    p_fetch = sub.add_parser(
        "fetch",
        help="Download and verify dSYMs for a TestFlight build number or version+build.",
    )
    p_fetch.add_argument("build", help="Build number (e.g. 1102) or version+build (e.g. 1.0.50+1102)")
    p_fetch.add_argument("--platform", choices=SUPPORTED_PLATFORMS, default="ios")
    p_fetch.add_argument("--out", type=Path, default=None)
    p_fetch.add_argument("--repo", default=None)
    p_fetch.add_argument("--no-cache", action="store_true")

    p_sym = sub.add_parser(
        "symbolicate",
        help="Symbolicate AppHang logs or raw frame offsets (auto-fetches dSYMs).",
    )
    p_sym.add_argument("--log", type=str, default=None, help="Path to exported Divine log (or '-' for stdin)")
    p_sym.add_argument("--build", default=None, help="Build number or version+build (auto-detected from --log)")
    p_sym.add_argument("--platform", choices=SUPPORTED_PLATFORMS, default=None)
    p_sym.add_argument("--dsyms-dir", type=Path, default=None, help="Use a local dSYMs directory instead of fetching")
    p_sym.add_argument("--arch", default=None, help="Override Mach-O architecture (default: auto/arm64)")
    p_sym.add_argument("--binary", default="App", help="Default binary for bare 0x... offsets (default: App)")
    p_sym.add_argument("--repo", default=None)
    p_sym.add_argument("frames", nargs="*", help="Frames like App+0x8aecd4, Runner+0x1234, or 0x8aecd4")

    return parser


def main(argv: Sequence[str] | None = None) -> int:
    args = _build_parser().parse_args(argv)
    try:
        if args.command == "archive":
            record = archive_from_ci(
                platform=args.platform,
                dsyms_dir=args.dsyms_dir,
                archive_dir=args.archive_dir,
                release_env_path=args.release_env,
                output_dir=args.output_dir,
                repo=args.repo,
                dry_run=args.dry_run,
            )
            mode = "Packaged (dry-run)" if args.dry_run else "Archived"
            print(
                f"{mode} {record['platform']} dSYMs for {record['release_version']}: "
                f"{record['asset_name']} ({record['asset_sha256'][:12]}, "
                f"{record['asset_size_bytes']} bytes, {len(record['dsym_bundles'])} bundles)"
            )
            return 0

        if args.command == "backfill":
            record = backfill_dsyms(
                platform=args.platform,
                release_version=args.release_version,
                dsyms_dir=args.dsyms_dir,
                source_commit=args.source_commit,
                xcode_build=args.xcode_build,
                codemagic_build_id=args.codemagic_build_id,
                output_dir=args.output_dir,
                repo=args.repo,
                dry_run=args.dry_run,
            )
            mode = "Packaged (dry-run)" if args.dry_run else "Backfilled"
            print(
                f"{mode} {record['platform']} dSYMs for {record['release_version']}: "
                f"{record['asset_name']} ({record['asset_sha256'][:12]})"
            )
            return 0

        if args.command == "fetch":
            dest = fetch_dsyms(
                args.build,
                platform=args.platform,
                out_dir=args.out,
                repo=args.repo,
                no_cache=args.no_cache,
            )
            print(str(dest))
            return 0

        if args.command == "symbolicate":
            if args.log:
                log_text = (
                    sys.stdin.read()
                    if args.log == "-"
                    else Path(args.log).read_text(encoding="utf-8", errors="replace")
                )
                detected_version, detected_platform = parse_log_metadata(log_text)
                build_spec = args.build or detected_version
                platform = args.platform or detected_platform
                dsyms_dir = args.dsyms_dir
                if dsyms_dir is None:
                    if not build_spec:
                        raise DsymError(
                            "could not determine app build version from log; pass --build <version+build>"
                        )
                    dsyms_dir = fetch_dsyms(build_spec, platform=platform, repo=args.repo)
                lines = symbolicate_log(log_text, dsyms_dir=dsyms_dir, arch=args.arch)
                if not lines:
                    print("No AppHang stack lines found in log.", file=sys.stderr)
                    return 0
                for line in lines:
                    print(line)
                return 0

            if not args.frames:
                raise DsymError("provide --log <path> or one or more frame offsets (e.g. App+0x8aecd4)")
            frames = parse_frame_tokens(args.frames, default_binary=args.binary)
            dsyms_dir = args.dsyms_dir
            if dsyms_dir is None:
                if not args.build:
                    raise DsymError("provide --build <build_number> or --dsyms-dir <path>")
                dsyms_dir = fetch_dsyms(
                    args.build, platform=args.platform or "ios", repo=args.repo
                )
            resolved = symbolicate_frames(frames, dsyms_dir=dsyms_dir, arch=args.arch)
            for binary, offset in frames:
                print(f"{binary}+{offset}  ->  {resolved[(binary, offset)]}")
            return 0

    except (DsymError, LedgerError, ValueError, OSError) as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1
    return 1


if __name__ == "__main__":
    sys.exit(main())
