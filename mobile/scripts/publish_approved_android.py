#!/usr/bin/env python3
"""Publish original gated Android downloads before the existing Zapstore signer."""
from __future__ import annotations

import hashlib
import json
import os
import re
import sys
import tempfile
import time
import urllib.request
from pathlib import Path

from publish_github_release import GitHub, ReleaseValidationError, publish, record_stable_claim
from release_train.android_distribution import (
    APK_NAMES, APPROVAL_GATES, manifest_digest, receipt_matches, trusted_arm64,
    validate_downloads)
from release_train.ledger import GhLedgerStore, LedgerError
from release_train.providers import ArtifactRedirect, ProviderError, request_json, validate_artifact_url
from release_train.update_prompt import minimum_version, same_notes, with_marker

PROOF = Path("build/distribution/github.json")
SIGNED_PROOF = Path("build/distribution/zapstore-succeeded")


def approved_identity(env):
    number = env.get("APPROVED_BUILD_NUMBER", "")
    if not number:
        return None
    if (env.get("CM_BRANCH") != "main" or not re.fullmatch(r"[1-9][0-9]*", number)
            or not re.fullmatch(r"[1-9][0-9]*", env.get("DISTRIBUTION_ATTEMPT", ""))
            or not re.fullmatch(r"[1-9][0-9]*", env.get("APPROVAL_OBSERVED_AT", ""))
            or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", env.get("APPROVED_VERSION", ""))
            or not re.fullmatch(r"[0-9a-f]{40}", env.get("APPROVED_SOURCE_SHA", ""))):
        raise ProviderError("Approved Android publication requires an exact main-only identity")
    return {"number": int(number), "version": env["APPROVED_VERSION"],
            "sha": env["APPROVED_SOURCE_SHA"]}


def load_manifest(env, ledger):
    build = approved_identity(env)
    record = ledger.read_json(f"artifacts/android-downloads/{build['number']}.json")
    notes = validate_downloads(record, build)
    return build, record, notes


def artifact_url(artifact):
    url = artifact.get("short_lived_download_url")
    validate_artifact_url(url)
    return url


def download_artifact(url, destination):
    # Short-lived signed URLs carry their own authorization; never attach the API key.
    opener = urllib.request.build_opener(ArtifactRedirect())
    try:
        with opener.open(urllib.request.Request(url), timeout=60) as response, destination.open("wb") as out:
            count = 0
            while chunk := response.read(1024 * 1024):
                count += len(chunk)
                if count > 512 * 1024 * 1024:
                    raise ProviderError("Original APK exceeds the download size limit")
                out.write(chunk)
    except (OSError, ValueError):
        raise ProviderError("Original APK download failed; reuse the retained candidate") from None


def github_notes(build, bundle):
    english = next(n["text"] for n in bundle["google_play"] if n["language"] == "en-US")
    body = (f"# Divine {build['version']} for Android\n\n{english}\n\n"
            "Android downloads of the original signed candidate, built with the "
            "Google Play bundle of the same version.\n\n"
            f"Changes since Android {bundle['baseline']['version']}.\n")
    return with_marker(body, build["version"], minimum_version())


def verify_release(github, build, record, body, *, allow_partial=False):
    saved = github.get_release(build["version"])
    expected_body = body.rstrip() + f"\n\nBuild source: `{build['sha']}`.\n"
    commit = github.tag_commit(build["version"])
    partial = bool(saved and saved.get("draft") and allow_partial)
    source_matches = commit == build["sha"] or (
        partial and commit is None and saved.get("target_commitish") == build["sha"])
    if (not saved or (saved.get("draft") and not partial) or saved.get("prerelease")
            or not source_matches
            or not same_notes(saved.get("body", ""), expected_body)):
        raise ProviderError("Stable GitHub release identity or notes could not be verified")
    assets = {a["name"]: a.get("digest") for a in saved.get("assets", [])}
    expected = {a["name"]: "sha256:" + a["sha256"] for a in record["apks"]}
    if any(name.lower().endswith(".apk") and name not in expected for name in assets):
        raise ProviderError("GitHub release contains an unexpected APK")
    if any((name in assets or not partial) and assets.get(name) != value
           for name, value in expected.items()):
        raise ProviderError("Stable GitHub APK hashes differ from original candidate")


def publish_approved(env, ledger, cm, github, *, download=download_artifact, now=None):
    if approved_identity(env) is None:
        return None
    SIGNED_PROOF.unlink(missing_ok=True)
    build, record, bundle = load_manifest(env, ledger)
    approval = ledger.read_json(
        f"distributions/approvals/android/{build['number']}/"
        f"{env['DISTRIBUTION_ATTEMPT']}-{env['APPROVAL_OBSERVED_AT']}.json")
    now = time.time() if now is None else now
    observed = approval.get("observed_at")
    if (approval.get("schema") != 2 or approval.get("gates") != APPROVAL_GATES
            or approval.get("ci_verified") is not True
            or any(approval.get(k) != build[k] for k in build)
            or approval.get("manifest_sha256") != manifest_digest(record)
            or not isinstance(observed, (int, float))
            or observed != int(env["APPROVAL_OBSERVED_AT"])
            or not 0 <= now - observed <= 3600):
        raise ProviderError("Candidate approval is stale, incomplete or differs from original APK identity")
    provenance = ledger.read_json(f"releases/android/{build['version']}+{build['number']}.json")
    if (provenance.get("platform") != "android"
            or provenance.get("release_version") != f"{build['version']}+{build['number']}"
            or provenance.get("build_source_commit") != build["sha"]
            or provenance.get("patchable") is not True or not provenance.get("record_hmac")):
        raise ProviderError("Original Android source provenance is incomplete")
    body = github_notes(build, bundle)
    existing = github.get_release(build["version"])
    if existing:
        verify_release(github, build, record, body, allow_partial=bool(existing.get("draft")))
    if not existing or existing.get("draft"):
        provider = cm("GET", "/builds/" + record["build_id"])["data"]
        if (provider.get("id") != record["build_id"] or provider.get("status") != "finished"
                or (provider.get("commit") or {}).get("hash") != build["sha"]):
            raise ProviderError("Original Codemagic source or build identity differs")
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            files = []
            for apk in record["apks"]:
                matches = [a for a in provider.get("artifacts", []) if a.get("name") == apk["name"]]
                if len(matches) != 1:
                    raise ProviderError("Original APK artifact is missing or ambiguous; do not rebuild")
                path = root / apk["name"]
                download(artifact_url(matches[0]), path)
                if hashlib.sha256(path.read_bytes()).hexdigest() != apk["sha256"]:
                    raise ProviderError("Downloaded APK hash differs from retained original")
                files.append(path)
            notes = root / "notes.md"
            notes.write_text(body)
            publish(github, build["version"], build["sha"], "PRODUCTION", "PRODUCTION", notes, files,
                    preserve_existing=True)
    verify_release(github, build, record, body)
    record_stable_claim(ledger, build["version"], build["sha"])
    proof = build | {"manifest_sha256": manifest_digest(record), "publication_build_id": env["CM_BUILD_ID"]}
    PROOF.parent.mkdir(parents=True, exist_ok=True)
    PROOF.write_text(json.dumps(proof) + "\n")
    complete = f"distributions/android/{build['number']}.json" in ledger.paths()
    if complete:
        prior = ledger.read_json(f"distributions/android/{build['number']}.json")
        if not receipt_matches(prior, proof) or prior.get("apks") != record["apks"]:
            raise ProviderError("Existing Zapstore publication receipt has another identity")
    with Path(env["CM_ENV"]).open("a") as out:
        out.write(f"ANDROID_DISTRIBUTION_VERSION={build['version']}\n")
        out.write(f"ANDROID_DISTRIBUTION_COMPLETE={'true' if complete else 'false'}\n")
    return proof


def record_published(env, ledger, github):
    if approved_identity(env) is None:
        return None
    build, record, bundle = load_manifest(env, ledger)
    if (not SIGNED_PROOF.is_file() or SIGNED_PROOF.read_text().splitlines()
            != [build["version"], env["CM_BUILD_ID"]]):
        raise ProviderError("Zapstore signing did not record successful publication for this job")
    proof = json.loads(PROOF.read_text())
    if (any(proof.get(k) != v for k, v in build.items())
            or proof.get("manifest_sha256") != manifest_digest(record)
            or proof.get("publication_build_id") != env["CM_BUILD_ID"]):
        raise ProviderError("GitHub verification proof differs from the signing job")
    verify_release(github, build, record, github_notes(build, bundle))
    receipt = proof | {"schema": 1, "apks": record["apks"], "zapstore_cli_succeeded": True}
    path = f"distributions/android/{build['number']}.json"
    if not ledger.create_json(path, receipt, f"Record Android distribution {build['number']}"):
        prior = ledger.read_json(path)
        if any(prior.get(k) != v for k, v in receipt.items() if k != "publication_build_id"):
            raise ProviderError("Existing distribution receipt differs from original candidate")
    return receipt


def catch_up_identity(env):
    version = env.get("ZAPSTORE_CATCH_UP_VERSION", "")
    if not version:
        return None
    if (env.get("APPROVED_BUILD_NUMBER") or env.get("CM_BRANCH") != "main"
            or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version)
            or not re.fullmatch(r"[0-9a-f]{40}", env.get("ZAPSTORE_CATCH_UP_SHA", ""))
            or not re.fullmatch(r"[0-9a-f]{64}", env.get("ZAPSTORE_CATCH_UP_ARM64_SHA256", ""))):
        raise ProviderError("Zapstore catch-up requires an exact main-only stable identity")
    return {"version": version, "sha": env["ZAPSTORE_CATCH_UP_SHA"],
            "arm64_sha256": env["ZAPSTORE_CATCH_UP_ARM64_SHA256"]}


def verify_catch_up(env, github, ledger):
    """Hand the shared signer an existing stable release the train verified.

    The signing step uses the existing GitHub APK when its tag, Latest status,
    and arm64 digest match the dispatch and the retained or reviewed digest.
    """
    identity = catch_up_identity(env)
    if identity is None:
        return None
    if trusted_arm64(ledger, identity["version"], identity["sha"]) != identity["arm64_sha256"]:
        raise ProviderError("Zapstore catch-up digest is not the retained or reviewed digest")
    version = identity["version"]
    release = github.get_release(version)
    assets = {a.get("name"): a.get("digest") for a in (release or {}).get("assets", [])}
    if (not release or release.get("draft") or release.get("prerelease")
            or github.tag_commit(version) != identity["sha"]
            or github.latest_tag() != version
            or {n for n in assets if n and n.lower().endswith(".apk")} != set(APK_NAMES)
            or assets.get(APK_NAMES[0]) != "sha256:" + identity["arm64_sha256"]
            or not re.fullmatch(r"sha256:[0-9a-f]{64}", assets.get(APK_NAMES[1]) or "")):
        raise ProviderError("Stable GitHub release differs from the Zapstore catch-up identity")
    with Path(env["CM_ENV"]).open("a") as out:
        out.write(f"ANDROID_DISTRIBUTION_VERSION={version}\n")
        out.write("ANDROID_DISTRIBUTION_COMPLETE=false\n")
    return identity


def main():
    if os.environ.get("ZAPSTORE_CATCH_UP_VERSION"):
        # The coordinator checks job success and the relay for catch-up.
        if not sys.argv[1:]:
            ledger = GhLedgerStore(os.environ.get("SHOREBIRD_PROVENANCE_REPOSITORY")
                                   or "divinevideo/divine-release-provenance")
            verify_catch_up(os.environ, GitHub(os.environ["CM_REPO_SLUG"]), ledger)
        elif sys.argv[1:] != ["record"]:
            raise ProviderError("Unknown Android distribution command")
        return
    if not os.environ.get("APPROVED_BUILD_NUMBER"):
        return
    ledger = GhLedgerStore(os.environ.get("SHOREBIRD_PROVENANCE_REPOSITORY")
                           or "divinevideo/divine-release-provenance")
    github = GitHub(os.environ["CM_REPO_SLUG"])
    if sys.argv[1:] == ["record"]:
        record_published(os.environ, ledger, github)
    elif not sys.argv[1:]:
        def cm(method, path):
            return request_json(method, "https://codemagic.io/api/v3" + path,
                                {"x-auth-token": os.environ["CODEMAGIC_API_TOKEN"]})
        publish_approved(os.environ, ledger, cm, github)
    else:
        raise ProviderError("Unknown Android distribution command")


def _sanitize_error_detail(error):
    detail = re.sub(r"https?://\S+", "<redacted-url>", str(error), flags=re.IGNORECASE).strip()
    return re.sub(
        r"(?:gh[pousr]_|github_pat_|nsec1|ncryptsec1)\S*", "<redacted-token>",
        detail, flags=re.IGNORECASE,
    )


def safe_error_summary(error):
    """Log project-raised diagnostics with URLs and tokens redacted.

    Other exceptions may echo arbitrary input, so only their type is logged.
    """
    if isinstance(error, ProviderError):
        detail = _sanitize_error_detail(error)
        if detail:
            return f"Approved Android distribution stopped: {detail}"
    if isinstance(error, ReleaseValidationError):
        detail = _sanitize_error_detail(error)
        if detail:
            return f"Approved Android distribution stopped (ValueError): {detail}"
    if isinstance(error, LedgerError):
        return "Approved Android distribution stopped: private provenance ledger read/write failed"
    return (
        f"Approved Android distribution stopped ({type(error).__name__}); "
        "inspect the retained identity before retrying"
    )


if __name__ == "__main__":
    try:
        main()
    except (ProviderError, LedgerError, OSError, ValueError, KeyError) as error:
        sys.exit(safe_error_summary(error))
