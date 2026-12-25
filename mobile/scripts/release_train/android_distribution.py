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
CATCH_UP = "zapstore-catch-up"
VERIFIED_UPLOAD_SUFFIX = ":upload-verified"
# Codemagic jobs that sign for Zapstore. One may run at a time. Each kind has
# its own hold. A catch-up hold or relay read error does not stop candidate
# publishing once no catch-up job may still be signing. A candidate job
# publishes to GitHub and then signs for Zapstore, so its Zapstore failures
# count against the candidate's attempts.
SIGNING_KINDS = (KIND, CATCH_UP)
SIGNING_PLATFORMS = (KIND, CATCH_UP)
FAILED_JOBS = {"failed", "canceled", "timeout", "skipped"}
TERMINAL_JOBS = FAILED_JOBS | {"finished"}
MAX_ATTEMPTS = 3
HOUR = 3600
# Mirrors Play's internal soak and production cadence, without asking Play.
DISTRIBUTION_SOAK = 6 * HOUR
DISTRIBUTION_INTERVAL = 48 * HOUR
# A direct channel this far behind fails the tick, the train's only alert.
LAG_ALERT = 24 * HOUR
APPROVAL_GATES = ["source-ci", "retained-apks"]
EVIDENCE_ERROR = "Original Android download evidence could not be verified"
# Stable GitHub releases published before scheduled builds retained their
# APK manifests, mapped to the arm64 SHA-256 read from the published release.
# This reviewed list is the only way catch-up signs bytes the train did not
# retain itself; a new GitHub Latest release cannot add itself here.
LEGACY_ZAPSTORE_RELEASES = {
    "1.0.29": "dcbfba1f25984d3a3a079ad7b8e1c014e11137a425f187c0211445e6fc94c678",
}


def trusted_arm64(ledger, version, sha):
    """Return the arm64 SHA-256 catch-up may sign for this stable tag.

    A release the train built must match its retained APK manifest, and its
    stable claim must name the same source. Otherwise only a reviewed legacy
    entry qualifies. Raises ProviderError when neither vouches for the tag.
    """
    from release_train.ledger import claim_path

    paths = ledger.paths()
    claim = claim_path(version, "github-stable")
    if claim not in paths:
        raise ProviderError("it has no stable version claim")
    numbers = sorted((int(m.group(1)) for p in paths if (m := re.fullmatch(
        r"releases/android/" + re.escape(version) + r"\+([1-9][0-9]*)\.json", p))), reverse=True)
    manifests = [ledger.read_json(f"artifacts/android-downloads/{n}.json") for n in numbers
                 if f"artifacts/android-downloads/{n}.json" in paths]
    if manifests:
        match = [m for m in manifests if m.get("version") == version and m.get("sha") == sha]
        if not match:
            raise ProviderError("its tag differs from the source the train retained")
        apks = match[0].get("apks")
        if (not isinstance(apks, list) or any(not isinstance(a, dict) for a in apks)
                or [a.get("name") for a in apks] != list(APK_NAMES)
                or not isinstance(apks[0].get("sha256"), str)
                or not re.fullmatch(r"[0-9a-f]{64}", apks[0]["sha256"])):
            raise ProviderError("its retained APK manifest is malformed")
        if ledger.read_json(claim).get("source_sha") != sha:
            raise ProviderError("its stable claim does not name the tagged source")
        return apks[0]["sha256"]
    if version in LEGACY_ZAPSTORE_RELEASES:
        return LEGACY_ZAPSTORE_RELEASES[version]
    raise ProviderError("it has no retained APK manifest or reviewed legacy entry")


def receipt_matches(receipt, build):
    return (isinstance(receipt, dict) and receipt.get("schema") == 1
            and receipt.get("zapstore_cli_succeeded") is True
            and all(receipt.get(k) == build.get(k) for k in
                    ("number", "version", "sha", "manifest_sha256")))


def is_gated(build):
    """Exact-source CI passed and the original build that retained the APKs finished."""
    return bool(build.get("ci_verified") and build.get("build_finished"))


def _in_flight(operation):
    return operation.get("status") not in {"done", "superseded"} and not (
        operation.get("retryable") or operation.get("status") == "acknowledged")


def abandoned(operation):
    """An acknowledged hold on the last allowed attempt: the train gives up on it.

    Acknowledging closes the held attempt. Under MAX_ATTEMPTS the identity is
    tried again; at the cap it is dropped so newer releases never wait on it.
    """
    return (operation.get("status") == "acknowledged"
            and operation["action"].get("attempt", 1) >= MAX_ATTEMPTS)


def _retry(operation):
    """A closed attempt the train repeats. Callers drop abandoned identities first."""
    return operation.get("status") == "acknowledged" or (
        operation.get("status") == "deferred" and bool(operation.get("retryable")))


def _last_release(operations, github, number):
    """When the last direct release other than build `number` started.

    A completed release counts, and so does the job behind GitHub Latest: a
    candidate can reach GitHub and then fail its Zapstore step.
    """
    return max((op.get("started_at", 0) for op in operations
                if op["action"]["kind"] == KIND and op["action"]["build"]["number"] != number
                and (op.get("status") == "done"
                     or op["action"]["build"].get("version") == github.get("version"))),
               default=0)


def _may_still_sign(key, operation, holds):
    """Could this journaled job still be signing? Held or finished jobs cannot."""
    if not _in_flight(operation) or key in holds.values():
        return False
    return not (operation["action"]["kind"] == CATCH_UP
                and operation.get("job_status") in TERMINAL_JOBS)


def zapstore_has(zapstore, version, *, exact_confirmed=True):
    """True or False once observed; None when the relay answer is unusable."""
    from release_train.versions import parse_version

    if zapstore.get("error") or "version" not in zapstore:
        return None
    if exact_confirmed and zapstore.get("has", {}).get(version):
        return True
    observed, target = parse_version(zapstore["version"]), parse_version(version)
    return observed > target or (exact_confirmed and observed == target)


def _upload_confirmed(operation):
    """Accept a successful upload or an operator's explicit verification."""
    return operation.get("job_status") == "finished" or operation.get("manual_upload_verified") is True


def _catch_up_available(zapstore, version, operation):
    return zapstore_has(zapstore, version,
                        exact_confirmed=operation is None or _upload_confirmed(operation))


def confirm_catch_up_upload(state, key, snapshot):
    """Accept a manually checked download of the exact journaled GitHub release."""
    operation = state.get("operations", {}).get(key, {})
    action = operation.get("action", {})
    if (action.get("kind") != CATCH_UP
            or (state.get("holds", {}).get(CATCH_UP) != key
                and operation.get("status") != "acknowledged"
                and operation.get("manual_upload_verified") is not True)):
        raise ProviderError("Upload verification requires a held or acknowledged Zapstore catch-up")
    direct = snapshot.get("direct", {})
    github, zapstore = direct.get("github", {}), direct.get("zapstore", {})
    version = action["version"]
    if (not github.get("verified")
            or any(github.get(k) != action[k] for k in ("version", "sha", "arm64_sha256"))
            or zapstore.get("error") or not zapstore.get("has", {}).get(version)):
        raise ProviderError("Upload verification requires the matching trusted GitHub Latest "
                            "release and its signed Zapstore event")
    operation["status"] = "done"
    operation["manual_upload_verified"] = True
    operation.pop("retryable", None)


def _newer(build, version):
    from release_train.versions import parse_version

    return version is None or parse_version(build["version"]) > parse_version(version)


def plan_distribution(snapshot, state, levels):
    """Distribute a scheduled candidate on its own gates, never on Play review.

    A candidate qualifies once its exact source passed Mobile CI on main and
    its original signed APKs were retained by the scheduled build. Play review
    state, holds and rejections never block it. A Play upload error that fails
    the scheduled build itself does: that build never finishes, so its APKs
    never qualify and, being ungated, raise no lag alert.
    """
    from release_train.coordinator import ACTIVE

    result = {"actions": [], "proposed": [], "reasons": [], "errors": []}
    if levels.get("android") not in {"production", "dry-run"}:
        return result
    result["errors"].extend(lag_alerts(snapshot, state))
    zapstore = snapshot.get("direct", {}).get("zapstore", {})
    if zapstore.get("error"):
        result["errors"].append("Zapstore: " + str(zapstore["error"]))
    for job_id, cause in snapshot.get("unreadable_catch_up_jobs", {}).items():
        result["errors"].append(f"Zapstore catch-up: Codemagic job status could not be verified "
                                f"for {job_id} ({cause})")
    holds = state.get("holds", {})
    if holds.get(CATCH_UP):
        result["errors"].append("Zapstore catch-up held: inspect the job and relay, then acknowledge "
                                + str(holds[CATCH_UP]) + "; GitHub publishing continues")
    if holds.get(KIND):
        result["errors"].append("Android distribution held: acknowledge " +
                                str(holds[KIND]) + " after inspecting the signing job")
        return result
    if any(b.get("platform") in SIGNING_PLATFORMS and b.get("status") in ACTIVE
           for b in snapshot.get("cm", [])):
        result["reasons"].append("Android distribution: signing job is active")
        return result
    operations = {key: op for key, op in state.get("operations", {}).items()
                  if op["action"]["kind"] in SIGNING_KINDS}
    if any(_may_still_sign(key, op, holds) for key, op in operations.items()):
        result["reasons"].append("Android distribution: waiting for the dispatched signing job")
        return result
    github = snapshot.get("direct", {}).get("github", {})
    if github.get("error"):
        result["errors"].append("Android distribution: " + str(github["error"]))
        return result
    if not _plan_candidate(snapshot, operations, github, levels, result) and not holds.get(CATCH_UP):
        _plan_catch_up(snapshot, operations, github, levels, result)
    return result


def lag_alerts(snapshot, state):
    """Name each direct channel behind its target for more than LAG_ALERT.

    The target is the newest gated candidate once its soak and cadence have
    passed, and, for Zapstore, also GitHub Latest from its publication time.
    """
    from release_train.versions import parse_version

    now = snapshot["now"]
    direct = snapshot.get("direct", {})
    github, zapstore = direct.get("github", {}), direct.get("zapstore", {})
    operations = state.get("operations", {})

    def ready_at(build):
        last = _last_release(operations.values(), github, build["number"])
        return max(build["recorded_at"] + DISTRIBUTION_SOAK, last + DISTRIBUTION_INTERVAL)

    overdue = [b for b in snapshot.get("distribution", {}).get("downloads", [])
               if is_gated(b) and "recorded_at" in b and now - ready_at(b) > LAG_ALERT]
    candidate = max(overdue, key=lambda b: (parse_version(b["version"]), b["number"]), default=None)

    def behind(channel, version):
        if channel is zapstore:
            catch_up = operations.get(f"{CATCH_UP}:android:{version}")
            return _catch_up_available(zapstore, version, catch_up) is False
        return "version" in channel and not channel.get("error") and (
            channel["version"] is None
            or parse_version(channel["version"]) < parse_version(version))

    def hours(since):
        return int((now - since) // HOUR)

    alerts = []
    if candidate and behind(github, candidate["version"]):
        alerts.append(
            f"Android direct distribution lags: GitHub Latest is {github['version']}, but gated "
            f"build {candidate['version']}+{candidate['number']} has been ready for "
            f"{hours(ready_at(candidate))}h")
    if candidate and behind(zapstore, candidate["version"]):
        target, since = candidate["version"], ready_at(candidate)
    elif (github.get("version") and github.get("published_at") is not None
          and behind(zapstore, github["version"])
          and now - github["published_at"] > LAG_ALERT):
        target, since = github["version"], github["published_at"]
    else:
        target = None
    if target:
        alerts.append(f"Android direct distribution lags: Zapstore availability for "
                      f"{target} is unconfirmed after {hours(since)}h "
                      f"(latest signed release: {zapstore['version']})")
    return alerts


def _queue(result, levels, action):
    result["proposed" if levels["android"] == "dry-run" else "actions"].append(action)
    return True


def _plan_candidate(snapshot, operations, github, levels, result):
    from release_train.versions import parse_version

    data = snapshot.get("distribution", {})
    if data.get("error"):
        result["errors"].append("Android distribution held: " + str(data["error"]))
        return False
    if data.get("skipped"):
        result["reasons"].append("Android distribution: not candidates (incomplete evidence): "
                                 + ", ".join(map(str, data["skipped"])))
    now = snapshot["now"]
    latest = github.get("version")
    # A record that cannot be read blocks only builds it could outrank. Older
    # than a readable build already behind GitHub Latest, it can never ship.
    floor = max((b["number"] for b in data.get("downloads", []) if not _newer(b, latest)),
                default=0)
    dropped = {op["action"]["build"]["number"] for op in operations.values()
               if op["action"]["kind"] == KIND and abandoned(op)}
    unreadable = sorted(n for n in data.get("unreadable", []) if n > floor and n not in dropped)
    if ignored := sorted(set(data.get("unreadable", [])) - set(unreadable) - dropped):
        result["reasons"].append("Android distribution: ignoring unreadable evidence for "
                                 "builds behind GitHub Latest: " + ", ".join(map(str, ignored)))

    def unreadable_hold(numbers):
        result["errors"].append(f"Android distribution held: {EVIDENCE_ERROR} for build "
                                + ", ".join(map(str, numbers)))
        return False

    receipts = data.get("receipts", {})
    gated = [b for b in data.get("downloads", []) if is_gated(b)
             and str(b["number"]) not in receipts and b["number"] not in dropped]

    def queue(build, attempt):
        return _queue(result, levels, {"kind": KIND, "platform": "android",
                                       "build": build, "attempt": attempt})

    # Finish a closed attempt before starting another version; the attempt
    # cap bounds how long a newer build can wait behind it.
    for op in operations.values():
        prior = op["action"]
        if prior["kind"] != KIND or not _retry(op):
            continue
        if prior["build"]["number"] in unreadable:
            return unreadable_hold([prior["build"]["number"]])
        build = next((b for b in gated if all(b.get(k) == prior["build"].get(k)
                      for k in ("number", "version", "sha"))), None)
        if build and (latest is None or parse_version(build["version"]) >= parse_version(latest)):
            return queue(build, prior.get("attempt", 0) + 1)
    fresh = [b for b in gated if _newer(b, latest)]
    soaked = [b for b in fresh if now - b.get("recorded_at", now) >= DISTRIBUTION_SOAK]
    newest = max((b["number"] for b in soaked), default=0)
    if outranking := [n for n in unreadable if n > newest]:
        return unreadable_hold(outranking)
    if outranked := [n for n in unreadable if n < newest]:
        result["reasons"].append("Android distribution: ignoring unreadable evidence for "
                                 "builds older than the candidate: "
                                 + ", ".join(map(str, outranked)))
    if not soaked:
        result["reasons"].append(
            "Android distribution: waiting for a soaked CI-verified scheduled candidate "
            "with retained original APKs" if not fresh else
            "Android distribution: candidate soaks 6 hours after its build")
        return False
    build = max(soaked, key=lambda b: (parse_version(b["version"]), b["number"]))
    last = _last_release(operations.values(), github, build["number"])
    if now - last < DISTRIBUTION_INTERVAL:
        result["reasons"].append(
            "Android distribution: wait 48 hours after the last direct release")
        return False
    return queue(build, 1)


def _plan_catch_up(snapshot, operations, github, levels, result):
    """Bring Zapstore up to GitHub Latest from its already-published APKs."""
    zapstore = snapshot.get("direct", {}).get("zapstore", {})
    latest = github.get("version")
    if latest is None:
        return
    prior = operations.get(f"{CATCH_UP}:android:{latest}")
    # An unreadable relay is already reported; it is never read as "missing".
    if _catch_up_available(zapstore, latest, prior) is not False:
        return
    if not github.get("verified"):
        result["errors"].append(f"Zapstore catch-up: GitHub Latest {latest} is not verified: "
                                + str(github.get("problem") or "unknown provenance"))
        return
    if prior and abandoned(prior):
        result["reasons"].append(f"Zapstore catch-up: {latest} was acknowledged after "
                                 f"{MAX_ATTEMPTS} attempts; waiting for a newer GitHub release")
        return
    if prior and not _retry(prior):
        # A confirmed release the relay lost is held by reconciliation.
        return
    _queue(result, levels, {"kind": CATCH_UP, "platform": "android", "version": latest,
                            "sha": github["sha"], "arm64_sha256": github["arm64_sha256"],
                            "attempt": (prior or {}).get("action", {}).get("attempt", 0) + 1})


def reconcile_catch_up(key, operation, state, snapshot):
    from release_train.coordinator import ACTIVE

    action = operation["action"]
    zapstore = snapshot.get("direct", {}).get("zapstore", {})
    has = zapstore_has(zapstore, action["version"])
    if operation.get("status") == "done":
        # Confirmed once; a relay that later lacks it needs a person, who can
        # acknowledge the hold to sign it again under the attempt cap. When a
        # newer release superseded a failed upload, only a newer one counts.
        has = _catch_up_available(zapstore, action["version"], operation)
        holds = state.setdefault("holds", {})
        if has is False:
            holds.setdefault(CATCH_UP, key)
        elif has and holds.get(CATCH_UP) == key:
            holds.pop(CATCH_UP)
        return
    if operation.get("status") in {"superseded", "acknowledged"}:
        return
    jobs = [b for b in snapshot.get("cm", []) if b.get("platform") == CATCH_UP
            and b.get("version") == action["version"] and b.get("sha") == action["sha"]
            and b.get("attempt") == action.get("attempt", 1)]
    if len(jobs) > 1:
        state.setdefault("holds", {})[CATCH_UP] = key
        return
    job = jobs[0] if jobs else None
    if job:
        operation["build_id"] = job["id"]
        operation["job_status"] = job["status"]
    # Reuse a terminal observation for this attempt after inventory forgets it.
    # A last-known active status alone cannot resolve an absent job.
    status = operation.get("job_status")
    if not job and status not in TERMINAL_JOBS:
        status = None
    job_id = operation.get("build_id") or operation.get("result", {}).get("build_id")
    if status is None and job_id in snapshot.get("unreadable_catch_up_jobs", ()):
        # Keep the last state while the lookup is unavailable.
        return
    # zsp publishes the relay event before uploading its only download. A
    # successful job confirms that upload; a newer release can supersede it.
    if status not in ACTIVE and zapstore_has(
            zapstore, action["version"], exact_confirmed=status == "finished"):
        operation["status"] = "done"
        operation.pop("retryable", None)
    elif status:
        failed = status in FAILED_JOBS or (status == "finished" and has is False)
        if not failed:
            # Running, or finished while the relay is unreadable: wait, but a
            # finished job no longer blocks GitHub candidates.
            operation["status"] = "deferred"
            operation.pop("retryable", None)
        elif action.get("attempt", 1) < MAX_ATTEMPTS:
            operation["status"] = "deferred"
            operation["retryable"] = True
        else:
            state.setdefault("holds", {})[CATCH_UP] = key
            return
    else:
        # A job missing from Codemagic's inventory has an unknown outcome.
        state.setdefault("holds", {})[CATCH_UP] = key
        return
    if state.get("holds", {}).get(CATCH_UP) == key:
        state["holds"].pop(CATCH_UP)


def reconcile_distribution(key, operation, state, snapshot):
    from release_train.coordinator import ACTIVE

    if operation.get("status") in {"done", "superseded", "acknowledged"}:
        return
    build = operation["action"]["build"]
    data = snapshot.get("distribution", {})
    if data.get("error") or build["number"] in data.get("unreadable", []):
        # Its receipt was not read this run; absence proves nothing.
        return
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
        elif job["status"] in FAILED_JOBS and attempt < MAX_ATTEMPTS:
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
