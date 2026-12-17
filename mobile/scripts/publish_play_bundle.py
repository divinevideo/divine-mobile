#!/usr/bin/env python3
"""Retain authenticated artifact identity before a guarded manual/scheduled upload."""

import hashlib
import json
import os
import subprocess
import sys
import zipfile
from datetime import UTC, datetime
from pathlib import Path

from publish_github_release import effective_version
from release_train.android_distribution import retain_downloads
from release_train.ledger import GhLedgerStore
from release_train.providers import DeferredReview, Play, ProviderError, play_token
from release_train.release_notes import bundle_from_env, notes_for


# The release coordinator checks this declaration in the tagged build source.
PLAY_UPLOAD_SKIP_ENV = "SKIP_PLAY_UPLOAD"


def verify_flutter_libraries(path):
    """Check the signed phone AAB before retaining it for immediate or later upload."""
    # ELF class and e_machine. A directory can exist solely for a native plugin.
    targets = {"armeabi-v7a": (1, 40), "arm64-v8a": (2, 183), "x86_64": (2, 62)}
    try:
        with zipfile.ZipFile(path) as bundle:
            for abi, (elf_class, machine) in targets.items():
                for library in ("libflutter.so", "libapp.so"):
                    name = f"base/lib/{abi}/{library}"
                    try:
                        with bundle.open(name) as stream:
                            header = stream.read(64)
                    except KeyError:
                        raise ProviderError(f"Missing Android library: {name}") from None
                    if (
                        len(header) < (52 if elf_class == 1 else 64)
                        or header[:6] != b"\x7fELF" + bytes([elf_class, 1])
                        or int.from_bytes(header[16:18], "little") != 3  # ET_DYN
                        or int.from_bytes(header[18:20], "little") != machine
                    ):
                        raise ProviderError(f"Invalid Android library for {abi}: {name}")
    except zipfile.BadZipFile:
        raise ProviderError("Unreadable Android app bundle") from None


def publish_bundle(env=os.environ, *, ledger=None, play=None):
    scheduled = env.get("RELEASE_TRAIN_SCHEDULED") == "true"
    skip_play_upload = env.get(PLAY_UPLOAD_SKIP_ENV) == "true"
    if skip_play_upload and not scheduled:
        raise ProviderError("SKIP_PLAY_UPLOAD requires a scheduled release train build")
    identity = dict(
        line.split("=", 1)
        for line in Path("build/shorebird/android_release.env").read_text().splitlines()
        if "=" in line
    )
    source = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()
    version = effective_version("build/shorebird/android_release.env", source)
    artifacts = list(Path("build/app/outputs/bundle/release").glob("*.aab"))
    if len(artifacts) != 1:
        raise ProviderError("Expected exactly one signed AAB")
    path = artifacts[0]
    verify_flutter_libraries(path)
    number = int(identity["SHOREBIRD_BUILD_NUMBER"])
    ledger = ledger or GhLedgerStore(
        env.get(
            "SHOREBIRD_PROVENANCE_REPOSITORY", "divinevideo/divine-release-provenance"
        )
    )
    with path.open("rb") as stream:
        digest = hashlib.file_digest(stream, "sha256").hexdigest()
    record = {
        "schema": 1,
        "number": number,
        "version": version,
        "sha": source,
        "digest": digest,
        "build_id": env["CM_BUILD_ID"],
        "artifact_name": path.name,
        "recorded_at": datetime.now(UTC).isoformat(),
    }
    if skip_play_upload:
        record["play_upload_skipped"] = True
    remote = f"artifacts/android/{number}.json"
    retain_downloads(env, ledger, source, version, number)

    def retained_record(prior):
        if (
            any(prior.get(k) != record[k]
                for k in ["number", "version", "sha", "digest", "build_id", "artifact_name"])
            or prior.get("play_upload_skipped", False) != skip_play_upload
        ):
            raise ProviderError("Artifact identity is already spent; do not rebuild it")
        if not prior.get("release_notes"):
            raise ProviderError("Retained Android artifact has no release notes bundle; reconcile before retrying")
        bundle_from_env(
            {"RELEASE_NOTES_BUNDLE": json.dumps(prior["release_notes"])}, source, "android"
        )
        return prior

    if remote in ledger.paths():
        # A later production release cannot change notes on the retained AAB.
        record = retained_record(ledger.read_json(remote))
    else:
        record["release_notes"] = bundle_from_env(env, source, "android")
        if not ledger.create_json(remote, record, f"Record signed Android artifact {number}"):
            record = retained_record(ledger.read_json(remote))
    notes = notes_for(record["release_notes"], "google_play")
    if skip_play_upload:
        Path("build/shorebird/android_upload.json").write_text(
            json.dumps(record | {"status": "skipped_play_blocked"}, sort_keys=True) + "\n"
        )
        print(
            "Google Play upload skipped while Play is blocked; "
            "signed APKs and artifact identity retained for direct distribution."
        )
        return
    play = play or Play(play_token(env["GCLOUD_SERVICE_ACCOUNT_CREDENTIALS"]))
    try:
        # A manual build has an operator who can submit the pending edit.
        # The train must keep recording this error as a Play upload failure.
        play.upload(path, number, digest, notes=notes, allow_console_review=not scheduled)
        result = "uploaded"
    except DeferredReview:
        result = "deferred"
    except ProviderError as error:
        ledger.create_json(
            f"uploads/android/{number}.json",
            record | {"status": "failed", "error": str(error), "diagnostic": error.diagnostic},
            f"Record Android upload failure {number}",
        )
        raise
    ledger.create_json(
        f"uploads/android/{number}.json",
        record | {"status": result},
        f"Record Android upload {result} {number}",
    )
    Path("build/shorebird/android_upload.json").write_text(
        json.dumps(record | {"status": result}, sort_keys=True) + "\n"
    )
    print(
        "Android upload "
        + result
        + "; signed artifact identity retained in private ledger."
    )


if __name__ == "__main__":
    try:
        publish_bundle()
    except (ProviderError, ValueError, KeyError, OSError) as error:
        print("Android publishing stopped: " + str(error))
        sys.exit(1)
