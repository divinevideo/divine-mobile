"""Source-bound evidence for publishing the original Android downloads."""
from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path

from release_train.providers import ProviderError
from release_train.release_notes import bundle_from_env

APK_NAMES = ("app-arm64-v8a-release.apk", "app-armeabi-v7a-release.apk")
KIND = "android-distribution"
# Codemagic jobs that sign for Zapstore. One may run at a time.
SIGNING_KINDS = (KIND,)
SIGNING_PLATFORMS = (KIND,)
HOUR = 3600
# Mirrors Play's internal soak and production cadence, without asking Play.
DISTRIBUTION_SOAK = 6 * HOUR
DISTRIBUTION_INTERVAL = 48 * HOUR
APPROVAL_GATES = ["source-ci", "retained-apks"]


def receipt_matches(receipt, build):
    return (isinstance(receipt, dict) and receipt.get("schema") == 1
            and receipt.get("zapstore_cli_succeeded") is True
            and all(receipt.get(k) == build.get(k) for k in
                    ("number", "version", "sha", "manifest_sha256")))


def _in_flight(operation):
    return operation.get("status") not in {"done", "superseded"} and not (
        operation.get("retryable") or operation.get("status") == "acknowledged")


def _newer(build, version):
    from release_train.versions import parse_version

    return version is None or parse_version(build["version"]) > parse_version(version)


def plan_distribution(snapshot, state, levels):
    """Distribute a scheduled candidate on its own gates, never on Play review.

    A candidate qualifies once its exact source passed Mobile CI on main and
    its original signed APKs were retained by the scheduled build. Play holds,
    rejections and unreadable Play state block only Play.
    """
    from release_train.coordinator import ACTIVE
    from release_train.versions import parse_version

    result = {"actions": [], "proposed": [], "reasons": [], "errors": []}
    if levels.get("android") not in {"production", "dry-run"}:
        return result
    if state.get("holds", {}).get(KIND):
        result["errors"].append("Android distribution held: acknowledge " +
                                str(state["holds"][KIND]) + " after inspecting the signing job")
        return result
    if any(b.get("platform") in SIGNING_PLATFORMS and b.get("status") in ACTIVE
           for b in snapshot.get("cm", [])):
        result["reasons"].append("Android distribution: signing job is active")
        return result
    operations = {key: op for key, op in state.get("operations", {}).items()
                  if op["action"]["kind"] in SIGNING_KINDS}
    if any(_in_flight(op) for op in operations.values()):
        result["reasons"].append("Android distribution: waiting for the dispatched signing job")
        return result
    data = snapshot.get("distribution", {})
    github = snapshot.get("direct", {}).get("github", {})
    if data.get("error"):
        result["errors"].append("Android distribution held: " + str(data["error"]))
        return result
    if github.get("error"):
        result["errors"].append("Android distribution: " + str(github["error"]))
        return result
    now = snapshot["now"]
    latest = github.get("version")
    receipts = data.get("receipts", {})
    gated = [b for b in data.get("downloads", []) if b.get("ci_verified")
             and str(b["number"]) not in receipts]

    def queue(build, attempt):
        action = {"kind": KIND, "platform": "android", "build": build, "attempt": attempt}
        result["proposed" if levels["android"] == "dry-run" else "actions"].append(action)

    # Finish a confirmed-failed attempt before starting another version.
    for op in operations.values():
        prior = op["action"]
        if prior["kind"] != KIND or _in_flight(op) or op.get("status") in {"done", "superseded"}:
            continue
        build = next((b for b in gated if all(b.get(k) == prior["build"].get(k)
                      for k in ("number", "version", "sha"))), None)
        if build and (latest is None or parse_version(build["version"]) >= parse_version(latest)):
            queue(build, prior.get("attempt", 0) + 1)
            return result
    fresh = [b for b in gated if _newer(b, latest)]
    soaked = [b for b in fresh if now - b.get("recorded_at", now) >= DISTRIBUTION_SOAK]
    if not soaked:
        result["reasons"].append(
            "Android distribution: waiting for a soaked CI-verified scheduled candidate "
            "with retained original APKs" if not fresh else
            "Android distribution: candidate soaks 6 hours after its build")
        return result
    build = max(soaked, key=lambda b: (parse_version(b["version"]), b["number"]))
    last = max((op.get("started_at", 0) for op in operations.values()
                if op["action"]["kind"] == KIND
                and op["action"]["build"]["number"] != build["number"]), default=0)
    if now - last < DISTRIBUTION_INTERVAL:
        result["reasons"].append(
            "Android distribution: wait 48 hours after the last direct release")
        return result
    queue(build, 1)
    return result


def reconcile_distribution(key, operation, state, snapshot):
    from release_train.coordinator import ACTIVE

    build = operation["action"]["build"]
    attempt = operation["action"].get("attempt", 1)
    jobs = [b for b in snapshot.get("cm", []) if b.get("platform") == KIND
            and b.get("sha") == build["sha"] and b.get("number") == build["number"]
            and b.get("attempt") == attempt]
    if len(jobs) == 1:
        job = jobs[0]
        operation["build_id"] = job["id"]
        receipt = snapshot.get("distribution", {}).get("receipts", {}).get(str(build["number"]))
        if job["status"] == "finished" and receipt_matches(receipt, build):
            operation["status"] = "done"
            operation.pop("retryable", None)
        elif job["status"] in ACTIVE:
            operation["status"] = "deferred"
            operation.pop("retryable", None)
        elif job["status"] in {"failed", "canceled", "timeout", "skipped"} and attempt < 3:
            operation["status"] = "deferred"
            operation["retryable"] = True
        else:
            state.setdefault("holds", {})[KIND] = key
            return
        if state.get("holds", {}).get(KIND) == key:
            state["holds"].pop(KIND)
    elif operation["status"] in {"started", "ambiguous"} or len(jobs) > 1:
        state.setdefault("holds", {})[KIND] = key


def manifest_digest(record):
    return hashlib.sha256(json.dumps(record, sort_keys=True,
                          separators=(",", ":")).encode()).hexdigest()


def validate_downloads(record, build):
    if (not isinstance(record, dict) or record.get("schema") != 1 or record.get("scheduled") is not True
            or type(record.get("number")) is not int
            or any(not isinstance(record.get(k), str) for k in ("version", "sha", "build_id"))
            or record["number"] <= 0 or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", record.get("version", ""))
            or not re.fullmatch(r"[0-9a-f]{40}", record.get("sha", ""))
            or not re.fullmatch(r"[A-Za-z0-9-]+", record.get("build_id", ""))
            or any(record.get(k) != build.get(k) for k in ("number", "version", "sha"))):
        raise ProviderError("Original Android download identity differs from approved build")
    apks = record.get("apks")
    if (not isinstance(apks, list) or len(apks) != 2
            or any(not isinstance(a, dict) or not isinstance(a.get("sha256"), str) for a in apks)
            or [a.get("name") for a in apks] != list(APK_NAMES)
            or any(not re.fullmatch(r"[0-9a-f]{64}", a.get("sha256", "")) for a in apks)):
        raise ProviderError("Original APK evidence is missing or malformed")
    return bundle_from_env({"RELEASE_NOTES_BUNDLE": json.dumps(record.get("release_notes"))},
                           record["sha"], "android")


def retain_downloads(env, ledger, source, version, number):
    root = Path("build/app/outputs/apk/release")
    files = [root / name for name in APK_NAMES]
    if env.get("RELEASE_TRAIN_SCHEDULED") != "true":
        return
    if any(not p.is_file() or p.is_symlink() or p.stat().st_size == 0 for p in files):
        raise ProviderError("Both original signed ARM APKs are required for distribution")
    record = {
        "schema": 1, "scheduled": True, "number": number, "version": version, "sha": source,
        "build_id": env["CM_BUILD_ID"],
        "apks": [{"name": p.name, "sha256": hashlib.sha256(p.read_bytes()).hexdigest()}
                 for p in files],
        "release_notes": bundle_from_env(env, source, "android"),
    }
    path = f"artifacts/android-downloads/{number}.json"
    if path not in ledger.paths() and ledger.create_json(
        path, record, f"Retain original Android downloads {number}"
    ):
        return
    prior = ledger.read_json(path)
    if any(prior.get(k) != record[k] for k in (
        "schema", "scheduled", "number", "version", "sha", "build_id", "apks"
    )):
        raise ProviderError("Retained original APK identity is immutable; refusing different bytes")
    # Production may have advanced since the build; its original notes remain bound.
    bundle_from_env({"RELEASE_NOTES_BUNDLE": json.dumps(prior.get("release_notes"))},
                    source, "android")
