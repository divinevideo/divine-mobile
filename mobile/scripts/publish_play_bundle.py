#!/usr/bin/env python3
"""Retain authenticated artifact identity before a guarded manual/scheduled upload."""

import hashlib
import json
import os
import subprocess
import sys
from datetime import UTC, datetime
from pathlib import Path

from publish_github_release import effective_version
from release_train.android_distribution import retain_downloads
from release_train.ledger import GhLedgerStore, LedgerError, record_android_rejection
from release_train.providers import (
    DeferredReview, InvalidAndroidBundleError, Play, ProviderError, play_token,
    verify_flutter_libraries,
)
from release_train.release_notes import bundle_from_env, notes_for


# The release coordinator checks this declaration in the tagged build source.
PLAY_UPLOAD_SKIP_ENV = "SKIP_PLAY_UPLOAD"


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
    payload = path.read_bytes()
    number = int(identity["SHOREBIRD_BUILD_NUMBER"])
    ledger = ledger or GhLedgerStore(
        env.get(
            "SHOREBIRD_PROVENANCE_REPOSITORY", "divinevideo/divine-release-provenance"
        )
    )
    digest = hashlib.sha256(payload).hexdigest()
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
    remote = f"artifacts/android/{number}.json"

    def check_identity(prior):
        if any(prior.get(k) != record[k]
               for k in ("number", "version", "sha", "digest", "build_id", "artifact_name")):
            raise ProviderError("Artifact identity is already spent; do not rebuild it")

    prior = ledger.read_json(remote) if remote in ledger.paths() else None
    bundle_error = None
    try:
        verify_flutter_libraries(payload)
    except InvalidAndroidBundleError as error:
        # A replacement must never invalidate an already retained AAB.
        if prior is not None:
            check_identity(prior)
        # Provenance already exists. Exclude this build from promotion
        # even if the separate APK retention step below fails.
        record_android_rejection(ledger, number)
        if not skip_play_upload:
            raise
        # Direct APKs are built separately. Preserve their matching release
        # identity without offering this AAB for a future Play upload.
        bundle_error = str(error)
    else:
        if f"uploads/android/{number}.invalid.json" in ledger.paths():
            raise ProviderError("Android build number already rejected; use a new build number")
    if bundle_error:
        record["play_bundle_error"] = bundle_error
    elif skip_play_upload:
        # Older coordinators treat this flag alone as Play retry eligibility.
        record["play_upload_skipped"] = True

    def retained_record(prior):
        check_identity(prior)
        if (
            prior.get("play_upload_skipped", False) != record.get("play_upload_skipped", False)
            or prior.get("play_bundle_error") != record.get("play_bundle_error")
        ):
            raise ProviderError("Artifact identity is already spent; do not rebuild it")
        if not prior.get("release_notes"):
            raise ProviderError("Retained Android artifact has no release notes bundle; reconcile before retrying")
        bundle_from_env(
            {"RELEASE_NOTES_BUNDLE": json.dumps(prior["release_notes"])}, source, "android"
        )
        return prior

    if prior is not None:
        # A later production release cannot change notes on the retained AAB.
        record = retained_record(prior)
    retain_downloads(env, ledger, source, version, number)
    if prior is None:
        record["release_notes"] = bundle_from_env(env, source, "android")
        if not ledger.create_json(remote, record, f"Record signed Android artifact {number}"):
            record = retained_record(ledger.read_json(remote))
    notes = notes_for(record["release_notes"], "google_play")
    if skip_play_upload:
        status = "invalid_play_bundle" if bundle_error else "skipped_play_blocked"
        Path("build/shorebird/android_upload.json").write_text(
            json.dumps(record | {"status": status}, sort_keys=True) + "\n"
        )
        if bundle_error:
            print(f"Play bundle excluded from upload: {bundle_error}")
        print(
            "Google Play upload skipped while Play is blocked; "
            "signed APKs and artifact identity retained for direct distribution."
        )
        return
    play = play or Play(play_token(env["GCLOUD_SERVICE_ACCOUNT_CREDENTIALS"]))
    # Retention and authorization can outlive the initial ledger snapshot.
    if f"uploads/android/{number}.invalid.json" in ledger.paths(refresh=True):
        raise ProviderError("Android build number already rejected; use a new build number")
    try:
        # A manual build has an operator who can submit the pending edit.
        # The train must keep recording this error as a Play upload failure.
        play.upload(payload, number, digest, notes=notes, allow_console_review=not scheduled)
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
    except (ProviderError, LedgerError, ValueError, KeyError, OSError) as error:
        print("Android publishing stopped: " + str(error))
        sys.exit(1)
