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
from release_train.ledger import (
    ANDROID_IDENTITY_FIELDS, GhLedgerStore, LedgerError, record_android_rejection,
)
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

    claim = f"artifacts/android-identities/{number}.json"
    receipt = f"uploads/android/{number}.json"
    binding = {key: record[key] for key in ANDROID_IDENTITY_FIELDS}

    def check_identity(prior, keys=ANDROID_IDENTITY_FIELDS):
        if any(prior.get(k) != binding[k] for k in keys):
            raise ProviderError("Artifact identity is already spent; do not rebuild it")

    paths = ledger.paths(refresh=True)
    prior = ledger.read_json(remote) if remote in paths else None
    # Older builds wrote the APK manifest first. Either it or the upload
    # receipt can be the only surviving evidence after an interruption.
    downloads = f"artifacts/android-downloads/{number}.json"
    manifest = ledger.read_json(downloads) if downloads in paths else None
    if manifest is not None:
        check_identity(manifest, ("number", "version", "sha", "build_id"))
    upload = ledger.read_json(receipt) if receipt in paths else None
    if upload is not None:
        check_identity(upload)

    def claim_identity(*, rejection=None):
        # Save the verdict with the identity so even an interrupted rejection
        # cannot leave a known bad bundle eligible for production.
        if rejection is not None:
            evidence = binding | {"play_bundle_error": str(rejection)}
        elif skip_play_upload:
            evidence = binding | {"play_upload_skipped": True}
        else:
            evidence = binding
        if claim not in paths and ledger.create_json(claim, evidence, f"Bind Android build {number}"):
            return True
        existing = ledger.read_json(claim)
        check_identity(existing)
        if rejection is None and existing.get("play_bundle_error"):
            raise ProviderError("Android build number already rejected; use a new build number")
        if rejection is None and bool(existing.get("play_upload_skipped")) != skip_play_upload:
            raise ProviderError("Artifact identity is already spent; do not rebuild it")
        return False

    bundle_error = None
    try:
        # The release coordinator checks this exact call in the tagged source.
        verify_flutter_libraries(payload)
    except InvalidAndroidBundleError as error:
        # The APK manifest does not bind the original AAB bytes.
        if manifest is not None and prior is None and upload is None and claim not in paths:
            raise ProviderError("APK manifest alone cannot establish the original bundle identity") from error
        # A replacement must never invalidate an already retained AAB.
        if prior is not None:
            check_identity(prior)
        # Provenance already exists. Exclude this build from promotion
        # even if the separate APK retention step below fails.
        claim_identity(rejection=error)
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
    elif upload is not None:
        record["release_notes"] = retained_record(upload)["release_notes"]
        # Distribution soak and lag are measured from the original build.
        stamp = upload.get("recorded_at")
        try:
            if not isinstance(stamp, str) or datetime.fromisoformat(stamp).tzinfo is None:
                raise ValueError
        except ValueError:
            raise ProviderError("Invalid original Android recording time") from None
        record["recorded_at"] = stamp
    elif manifest is not None:
        if not skip_play_upload:
            raise ProviderError("APK manifest alone cannot establish upload status. Reconcile with Play")
        # Only the bound identity can prove the original job skipped Play.
        if not bundle_error:
            existing_claim = ledger.read_json(claim) if claim in paths else None
            if existing_claim is None or existing_claim.get("play_upload_skipped") is not True:
                raise ProviderError(
                    "APK manifest alone cannot establish original Play skip decision. Reconcile with Play"
                )
        record["release_notes"] = bundle_from_env(
            {"RELEASE_NOTES_BUNDLE": json.dumps(manifest.get("release_notes"))}, source, "android"
        )
    else:
        record["release_notes"] = bundle_from_env(env, source, "android")
    initial_submission = not skip_play_upload and prior is None and upload is None
    if initial_submission and claim not in paths:
        # Authorize before binding an identity so a token failure leaves no
        # record that could be mistaken for an interrupted submission.
        play = play or Play(play_token(env["GCLOUD_SERVICE_ACCOUNT_CREDENTIALS"]))
    if not bundle_error:
        claimed = claim_identity()
        if initial_submission and not claimed:
            raise ProviderError("Android submission pending or interrupted. Reconcile with Play before retrying")
    retain_downloads(
        {**env, "RELEASE_NOTES_BUNDLE": json.dumps(record["release_notes"])},
        ledger, source, version, number,
    )
    # Only the creator of both records owns the initial submission. The train owns retries
    # after a deferral and reconciles them against Play before sending.
    created = prior is None and ledger.create_json(remote, record, f"Record signed Android artifact {number}")
    if prior is None and not created:
        record = retained_record(ledger.read_json(remote))
    notes = notes_for(record["release_notes"], "google_play")
    if skip_play_upload:
        status = "invalid_play_bundle" if bundle_error else "skipped_play_blocked"
        Path("build/shorebird/android_upload.json").write_text(
            json.dumps(record | {"status": status}, sort_keys=True) + "\n"
        )
        if bundle_error:
            print(f"Play bundle excluded from upload: {bundle_error}")
        else:
            print("Google Play upload skipped while Play is blocked.")
        print("Signed APKs and artifact identity retained for direct distribution.")
        return
    # Retention and authorization can outlive the initial ledger snapshot.
    paths = ledger.paths(refresh=True)
    if f"uploads/android/{number}.invalid.json" in paths:
        raise ProviderError("Android build number already rejected; use a new build number")
    if not created or upload is not None or receipt in paths:
        if receipt not in paths:
            raise ProviderError("Android submission pending or interrupted. Reconcile with Play before retrying")
        upload = retained_record(ledger.read_json(receipt))
        if upload.get("status") not in {"uploaded", "deferred"}:
            raise ProviderError("Android upload did not complete. Check the original upload record")
        Path("build/shorebird/android_upload.json").write_text(json.dumps(upload, sort_keys=True) + "\n")
        print(f"Android upload already recorded as {upload['status']}. Skipping duplicate submission.")
        return
    try:
        # A manual build has an operator who can submit the pending edit.
        # The train must keep recording this error as a Play upload failure.
        play.upload(payload, number, digest, notes=notes, allow_console_review=not scheduled)
        result = "uploaded"
    except DeferredReview:
        result = "deferred"
    except ProviderError as error:
        ledger.create_json(
            receipt,
            record | {"status": "failed", "error": str(error), "diagnostic": error.diagnostic},
            f"Record Android upload failure {number}",
        )
        raise
    ledger.create_json(
        receipt,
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
