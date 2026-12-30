"""Main-only coordinator IO and durable mutation journal."""

from __future__ import annotations

import base64
import http.client
import json
import math
import os
import re
import shutil
import subprocess
import tempfile
import time
import traceback
import urllib.error
import urllib.parse
import urllib.request
import uuid
from datetime import UTC, datetime
from itertools import islice
from pathlib import Path

from start_ios_release import APP_ID as CM_APP_ID
from start_ios_release import TEAM_ID as CM_TEAM_ID

from release_train.allocator import derive_version, ios_claimed_versions, reconcile
from release_train.campaign_drafts import publish_release_drafts
from release_train.social_announcements import publish_social_announcements
from release_train.coordinator import (
    ACTIVE,
    APPLE_PLATFORMS,
    STORE_REJECTED,
    TESTFLIGHT_DAILY_LIMIT,
    affects_app,
    consecutive_build_failures,
    consume_version_acknowledgements,
    current_acknowledgements,
    is_public_beta_release,
    observe,
    open_beta_rejections,
    plan_tick,
    store_ownership_issue_key,
    version_ack_key,
)
from release_train.ledger import (
    ANDROID_IDENTITY_FIELDS,
    GhLedgerStore,
    LedgerError,
    claim_path,
    record_android_rejection,
    validate_android_rejection,
    validate_macos_provenance,
)
from release_train.providers import (
    APP_ID,
    Apple,
    ArtifactRedirect,
    BeforeStoreMutationError,
    DeferredReview,
    InvalidAndroidBundleError,
    NotFound,
    Play,
    ProviderError,
    apple_token,
    play_token,
    request_json,
    validate_artifact_url,
    verify_bundle,
    verify_flutter_libraries,
)
from release_train.android_distribution import (
    CATCH_UP, SIGNING_KINDS, TERMINAL_JOBS, VERIFIED_UPLOAD_SUFFIX, abandoned,
    confirm_catch_up_upload,
)
from release_train.stalls import REMIND_EVERY, find_stalls, stall_issue, stall_status
from release_train.store_review import (
    STORE_ACTIONS,
    STORE_REVIEW_MODES,
    screen as screen_store_review,
)
from release_train.versions import parse_version, pubspec_version

STATE_PATH = "coordinator/state-v1.json"
# Recent scheduled candidates read per tick; older evidence is superseded.
DISTRIBUTION_WINDOW = 8
DEFAULT_GROUPS = [
    "95678954-19fc-4e4d-aa56-f400d6a1b5d0",
    "20032be3-e9da-445b-a695-dbc9f6e1455b",
    "ddb77cbf-9fb9-4553-8363-b11572f2909c",
    "245e738b-b2d3-478e-9786-98511d085990",
]
WORKFLOWS = {
    "ios": "ios-scheduled-build",
    "macos": "macos-scheduled-build",
    "android": "android-build",
}


def beta_attributes(attributes, detail, legacy):
    if detail is not None:
        return detail["attributes"]
    if attributes.get("expired") or legacy:
        return {"externalBuildState": "EXPIRED"}
    processing = attributes.get("processingState")
    if processing == "PROCESSING":
        return {"externalBuildState": "PROCESSING"}
    if processing in {"FAILED", "INVALID"}:
        return {"externalBuildState": "PROCESSING_EXCEPTION"}
    raise ProviderError("Processed Apple build has no verifiable beta state")


def operation_key(action):
    identity = (
        action["sha"]
        if action["kind"] == "build"
        else str(action.get("build", {}).get("number") or action.get("number")
                 or action.get("version"))
    )
    return ":".join(
        [action["kind"], action["platform"], identity]
        + ([str(action["attempt"])] if action["kind"] == "build" else [])
    )


def observed_android_uploads(android):
    """A version on a track proves upload, even while publication is pending."""
    numbers = {b["number"] for track in ("internal", "production") for b in android.get(track, [])}
    numbers.update(b["number"] for release in android.get("releases", []) for b in release["builds"])
    return numbers


def reconcile_operations(state, snapshot, *, apple_only=False):
    for key, operation in state.get("operations", {}).items():
        action = operation["action"]
        platform = action["platform"]
        if apple_only and platform not in APPLE_PLATFORMS:
            continue
        kind = action["kind"]
        if kind == "android-distribution":
            from release_train.android_distribution import reconcile_distribution
            reconcile_distribution(key, operation, state, snapshot)
            continue
        if kind == "zapstore-catch-up":
            from release_train.android_distribution import reconcile_catch_up
            reconcile_catch_up(key, operation, state, snapshot)
            continue
        if kind == "build":
            matches = [
                b
                for b in snapshot.get("cm", [])
                if b.get("platform") == platform
                and b.get("sha") == action["sha"]
                and b.get("attempt") == action["attempt"]
            ]
            if len(matches) > 1:
                state.setdefault("holds", {})[platform] = key
                continue
            if matches:
                build = matches[0]
                status = build["status"]
                operation["status"] = "done"
                operation["build_id"] = build["id"]
                operation["build_status"] = status
                state.setdefault("attempts", {}).setdefault(platform, {})[
                    action["sha"]
                ] = {
                    "count": action["attempt"],
                    "status": "active" if status in ACTIVE else status,
                    "build_id": build["id"],
                }
                if state.get("holds", {}).get(platform) == key:
                    state["holds"].pop(platform)
                if status == "finished":
                    started = operation.get("started_at", 0)
                    if started >= state.setdefault("last_built_source_started", {}).get(
                        platform, -1
                    ):
                        state["last_built_source_started"][platform] = started
                        state.setdefault("last_built_source", {})[platform] = action[
                            "sha"
                        ]
            elif operation["status"] in {"started", "ambiguous"}:
                state.setdefault("holds", {})[platform] = key
        elif operation["status"] in {"started", "ambiguous", "deferred"} or (
            (kind == "app-store" or is_public_beta_release(action))
            and operation["status"] == "acknowledged"
        ) or (
            is_public_beta_release(action)
            and operation["status"] == "done"
            and "cadence_at" not in operation
        ):
            build = action.get("build", action)
            observed = False
            if kind in {"public-beta", "attach-beta-groups"}:
                matches = [
                    b
                    for b in snapshot.get(platform, {}).get("builds", [])
                    if b["id"] == build["id"]
                ]
                if matches:
                    current = matches[0]
                    if is_public_beta_release(action) and current.get("public"):
                        confirmed_at = operation.setdefault(
                            "public_observed_at",
                            snapshot.get(platform, {}).get("observed_at", snapshot["now"]),
                        )
                        operation["cadence_at"] = max(
                            operation.get("cadence_at", 0), confirmed_at
                        )
                    observed = current.get("public_complete", current.get("public"))
                    if not observed and (
                        current.get("groups")
                        or current.get("external")
                        in {
                            "WAITING_FOR_BETA_REVIEW",
                            "IN_BETA_REVIEW",
                            "BETA_APPROVED",
                            "IN_BETA_TESTING",
                        }
                    ):
                        operation["status"] = "deferred"
                        if is_public_beta_release(action):
                            operation.setdefault(
                                "cadence_at",
                                snapshot.get(platform, {}).get("observed_at", snapshot["now"]),
                            )
                        if state.get("holds", {}).get(platform) == key:
                            state["holds"].pop(platform)
            elif kind == "app-store":
                matching = [
                    v
                    for v in snapshot.get(platform, {}).get("versions", [])
                    if v.get("build_id") == build["id"]
                ]
                accepted_states = {
                    "WAITING_FOR_REVIEW",
                    "IN_REVIEW",
                    "ACCEPTED",
                    "PENDING_DEVELOPER_RELEASE",
                    "PENDING_APPLE_RELEASE",
                    "PROCESSING_FOR_DISTRIBUTION",
                    "WAITING_FOR_EXPORT_COMPLIANCE",
                    "READY_FOR_SALE",
                    "READY_FOR_DISTRIBUTION",
                }
                superseded = any(
                    v["state"] in accepted_states
                    and v.get("build_id")
                    and v["build_id"] != build["id"]
                    and parse_version(v["version"]) >= parse_version(build["version"])
                    for v in snapshot.get(platform, {}).get("versions", [])
                )
                if superseded:
                    consume_version_acknowledgements(
                        state,
                        {
                            v["id"]
                            for v in snapshot.get(platform, {}).get("versions", [])
                            if v["state"] in accepted_states
                        },
                        platform,
                    )
                    operation["status"] = "superseded"
                    if state.get("holds", {}).get(platform) == key:
                        state["holds"].pop(platform)
                    continue
                observed = any(v["state"] in accepted_states for v in matching)
                ids = {v["id"] for v in matching}
                observed = observed or any(
                    (r["attributes"].get("submittedDate") or 0)
                    >= operation.get("started_at", snapshot.get("now", 0))
                    and any(i.get("version_id") in ids for i in r.get("items", []))
                    for r in snapshot.get(platform, {}).get("review_submissions", [])
                )
            elif kind == "retry-android-upload":
                android = snapshot.get("android", {})
                if not _play_healthy(android):
                    continue
                observed = build["number"] in observed_android_uploads(android)
            elif kind == "play-production":
                observed = any(
                    b["number"] == build["number"] for b in snapshot.get("android", {}).get("production", [])
                )
            if observed:
                if is_public_beta_release(action):
                    operation.setdefault(
                        "cadence_at",
                        snapshot.get(platform, {}).get("observed_at", snapshot["now"]),
                    )
                if kind == "app-store":
                    consume_version_acknowledgements(
                        state, {v["id"] for v in matching}, platform
                    )
                operation["status"] = "done"
                if kind == "retry-android-upload":
                    resolve_android_upload(state, build["number"])
                if state.get("holds", {}).get(platform) == key:
                    state["holds"].pop(platform)
            elif operation["status"] in {"started", "ambiguous"}:
                state.setdefault("holds", {})[platform] = key

    if not apple_only:
        restore_invalid_android_hold(state)


def restore_invalid_android_hold(state):
    """A direct build's dispatch hold may temporarily mask a rejected AAB."""
    if state.get("holds", {}).get("android") is not None:
        return
    for number in state.get("invalid_android_uploads", []):
        if number < state.get("healthy_android_production", 0):
            continue
        hold = f"android-upload:{number}"
        if hold not in state.get("acknowledged", []):
            state.setdefault("holds", {})["android"] = hold
            return


def exclude_android_upload(state, number):
    resolved = state.setdefault("resolved_android_uploads", [])
    if number not in resolved:
        resolved.append(number)
    if state.get("deferred_android", {}).get("number") == number:
        state.pop("deferred_android")


def resolve_android_upload(state, number):
    exclude_android_upload(state, number)
    if state.get("holds", {}).get("android") == f"android-upload:{number}":
        state["holds"].pop("android")
    key = operation_key({"kind": "retry-android-upload", "platform": "android", "number": number})
    operation = state.get("operations", {}).get(key, {})
    if operation.get("status") == "invalid-bundle":
        operation["status"] = "superseded"


def reject_android_upload(state, number):
    invalid = state.setdefault("invalid_android_uploads", [])
    if number not in invalid:
        invalid.append(number)
    exclude_android_upload(state, number)
    key = operation_key({"kind": "retry-android-upload", "platform": "android", "number": number})
    if key in state.get("operations", {}):
        state["operations"][key]["status"] = "invalid-bundle"
    if state.get("holds", {}).get("android") == key:
        state["holds"].pop("android")


def finish_android_rejection(state, number):
    """A verified ledger record completes an interrupted write, even in a preview."""
    if state.get("holds", {}).get("android") == f"android-recording:{number}":
        state["holds"].pop("android")
    restore_invalid_android_hold(state)


def _play_healthy(android):
    return (
        bool(android.get("lifecycle_complete"))
        and not android.get("play_rejected")
        and not android.get("error")
    )


def has_bundle_error(ledger, paths, number):
    # An interrupted publisher may have written only the identity. Older
    # direct builds can carry their rejection on the artifact alone.
    return any(
        path in paths and ledger.read_json(path).get("play_bundle_error")
        for path in (f"artifacts/android-identities/{number}.json", f"artifacts/android/{number}.json")
    )


def reconcile_android_uploads(state, snapshot, ledger):
    """Retire, defer or hold private Android upload records against Play tracks.

    A record retires only on a healthy Play read, when its build is on internal
    or numbered at or below the newest production build. Raises ProviderError
    when two different deferred uploads are pending.
    """
    android = snapshot.get("android", {})
    healthy = _play_healthy(android)
    uploaded = observed_android_uploads(android)
    internal = {b["number"] for b in android.get("internal", [])}
    highest_published = max(
        (b["number"] for b in android.get("production", [])), default=0
    )
    if healthy and highest_published > state.get("healthy_android_production", 0):
        state["healthy_android_production"] = highest_published
    # Retire uploaded or superseded records before checking for conflicting deferrals.
    # Ledger paths sort lexically, so build 1000 can precede build 950.
    pending = []
    interrupted = []
    ledger_paths = ledger.paths()
    paths = [p for p in ledger_paths if p.startswith("uploads/android/")]
    # Restore rejection records first, even if an original deferral is unreadable.
    for path in sorted(paths, key=lambda p: (not p.endswith(".invalid.json"), p)):
        try:
            record = ledger.read_json(path)
        except LedgerError:
            raise LedgerError(f"could not verify {path}") from None
        number = record.get("number")
        if type(number) is not int or number <= 0:
            raise LedgerError(f"Invalid upload number in {path}")
        rejected = path.endswith(".invalid.json")
        if rejected:
            if path != f"uploads/android/{number}.invalid.json":
                raise LedgerError(f"Inconsistent bundle rejection in {path}")
            validate_android_rejection(record, number)
            reject_android_upload(state, number)
            finish_android_rejection(state, number)
        elif (number not in state.get("invalid_android_uploads", [])
              and (record.get("status") == "deferred"
                   or number >= state.get("healthy_android_production", 0))):
            # An interrupted rejection may exist only on the identity. Retire
            # it before Play observations or another deferral can mask it.
            identity_path = f"artifacts/android-identities/{number}.json"
            if identity_path in ledger_paths:
                identity = ledger.read_json(identity_path)
                if any(field not in identity or identity[field] != record.get(field)
                       for field in ANDROID_IDENTITY_FIELDS):
                    raise LedgerError("Android upload receipt conflicts with retained identity")
                if identity.get("play_bundle_error"):
                    reject_android_upload(state, number)
                    interrupted.append(number)
        # Observing an upload proves delivery, not that the bundle is safe.
        # A newer production build retires the hold, never the exclusion.
        if number in state.get("invalid_android_uploads", []):
            if number < state.get("healthy_android_production", 0):
                resolve_android_upload(state, number)
            continue
        # A draft proves binary delivery but cannot clear an ordinary
        # failure hold. It may disappear without ever reaching testers.
        delivered = internal if record.get("status") == "failed" else uploaded
        if healthy and (number in delivered or number <= highest_published):
            resolve_android_upload(state, number)
        elif number not in state.get("resolved_android_uploads", []):
            pending.append(record)

    # An initial publisher can stop after binding a rejected identity, before
    # either upload record exists. Inspect only outstanding builds: older
    # numbers cannot hold dispatch after a newer healthy production release.
    for path in sorted(ledger_paths):
        match = re.fullmatch(r"artifacts/android-identities/([1-9][0-9]*)\.json", path)
        if match is None:
            continue
        number = int(match[1])
        if (number < state.get("healthy_android_production", 0)
                or number in state.get("invalid_android_uploads", [])
                or f"uploads/android/{number}.json" in ledger_paths):
            continue
        identity = ledger.read_json(path)
        if type(identity.get("number")) is not int or identity["number"] != number:
            raise LedgerError("Inconsistent Android build identity")
        if identity.get("play_bundle_error"):
            reject_android_upload(state, number)
            interrupted.append(number)

    for build in android.get("internal", []):
        try:
            if has_bundle_error(ledger, ledger_paths, build["number"]):
                build["play_bundle_rejected"] = True
        except LedgerError:
            # The missing evidence affects promotion of this build only.
            build["play_bundle_unreadable"] = True

    # A build Play already lists on internal is never retried or newly held,
    # even while an unhealthy read keeps its record unresolved.
    if state.get("deferred_android", {}).get("number") in uploaded:
        state.pop("deferred_android")
    deferred = state.get("deferred_android")
    for record in pending:
        if record["number"] in internal or (
            record.get("status") == "deferred" and record["number"] in uploaded
        ):
            continue
        if record.get("status") == "deferred":
            if deferred and deferred["number"] != record["number"]:
                raise ProviderError(
                    "Multiple deferred Android artifacts require operator reconciliation"
                )
            deferred = {
                name: value for name, value in record.items() if name != "release_notes"
            }
        elif record.get("status") == "failed" and "android-upload:" + str(
            record["number"]
        ) not in state.get("acknowledged", []):
            existing_hold = state.get("holds", {}).get("android")
            if existing_hold is None or (
                isinstance(existing_hold, str)
                and existing_hold.startswith("android-upload:")
            ):
                state.setdefault("holds", {})["android"] = "android-upload:" + str(
                    record["number"]
                )
    if deferred:
        state["deferred_android"] = deferred
    # A later record may have retired the hold masking a newer rejection.
    restore_invalid_android_hold(state)
    for number in interrupted:
        if state.get("holds", {}).get("android") == f"android-upload:{number}":
            state["holds"]["android"] = f"android-recording:{number}"
    return interrupted


def record_invalid_android_upload(ledger, state, number, errors):
    holds = state.setdefault("holds", {})
    retired = (f"android-upload:{number}" in state.get("acknowledged", [])
               or number < state.get("healthy_android_production", 0))
    try:
        # Discovery validates existing records. Retired builds need no new hold.
        record_android_rejection(ledger, number, verified_existing=retired)
    except LedgerError:
        # The recording hold blocks dispatch on both runner versions. Keep
        # unrelated platforms moving if the coordinator state is writable.
        if not retired and holds.get("android") in {None, f"android-upload:{number}"}:
            holds["android"] = f"android-recording:{number}"
        errors.append(f"android: could not record rejected bundle {number}")
        return
    finish_android_rejection(state, number)


def _submitted_apple_versions(data):
    return [
        parse_version(item["version"]) for item in data.get("versions", [])
        if item["state"] not in {"PREPARE_FOR_SUBMISSION", "READY_FOR_REVIEW"}
    ]


def _store_versions(platform, data, actions):
    if platform == "macos":
        kind = "app-store"
        yield from _submitted_apple_versions(data)
    else:
        kind = "play-production"
        for build in data.get("production", []):
            yield parse_version(build["version"])
        for release in data.get("releases", []):
            if release["track"] == "production" and release["state"] in {
                "IN_REVIEW", "APPROVED_NOT_PUBLISHED"
            }:
                for build in release["builds"]:
                    yield parse_version(build["version"])

    # A queued build can start after this tick submits to the store.
    for action in actions:
        if action["platform"] == platform and action["kind"] == kind:
            yield parse_version(action["build"]["version"])


def screen_build_versions(plan, snapshot, ledger, *, projected_ios=()):
    """Defer builds that the allocator would refuse until iOS advances."""
    for key in ("actions", "proposed"):
        for action in list(plan.get(key, [])):
            platform = action["platform"]
            if action["kind"] != "build" or platform not in {"macos", "android"}:
                continue
            try:
                highest = max(_store_versions(platform, snapshot[platform], plan[key]), default=None)
                if highest is None:
                    continue
                source = subprocess.check_output(
                    ["git", "show", f"{action['sha']}:mobile/pubspec.yaml"], text=True
                )
                claims = ios_claimed_versions(ledger.paths())
                version = derive_version(pubspec_version(source), [*claims, *projected_ios])
            except (OSError, subprocess.CalledProcessError, KeyError, ValueError, LedgerError):
                plan[key].remove(action)
                plan["errors"].append(f"{platform}: could not verify the shared marketing version")
                continue
            # Play accepts a new versionCode under an existing versionName.
            if version < highest or (platform == "macos" and version == highest):
                plan[key].remove(action)
                plan["reasons"].append(
                    f"{platform}: {highest} is submitted or scheduled for submission. "
                    "Waiting for iOS to open the next shared version"
                )


def screen_android_build_preview(plan, runtime, dry):
    """Check proposed source revisions without preparing credentials or notes."""
    for key in (("actions", "proposed") if dry else ("proposed",)):
        for action in list(plan.get(key, [])):
            if action["kind"] == "build" and action["platform"] == "android":
                try:
                    runtime.check_android_publisher(action)
                except ProviderError as error:
                    plan[key].remove(action)
                    plan["errors"].append(f"android: {error}")


class UploadIntentSaveError(BeforeStoreMutationError):
    """The intent write may have committed, but the Play request never ran."""


def execute_plan(plan, state, snapshot, store, provider):
    for raw in list(plan["actions"]):
        action = dict(raw)
        key = operation_key(action)
        action["key"] = key
        old = state.get("operations", {}).get(key)
        if old and old["status"] not in {"deferred", "acknowledged"}:
            continue
        # Each signing kind has its own hold; a Play upload hold blocks only Play
        # operations, not a scheduled direct-distribution build with skip_play_upload.
        scope = action["kind"] if action["kind"] in SIGNING_KINDS else action["platform"]
        if scope in SIGNING_KINDS and old and abandoned(old):
            continue
        hold = state.get("holds", {}).get(scope)
        bypass_upload_hold = (
            action["kind"] == "build"
            and action.get("platform") == "android"
            and bool(action.get("skip_play_upload"))
            and isinstance(hold, str)
            and hold.startswith("android-upload:")
        )
        if hold is not None and not bypass_upload_hold:
            continue
        try:
            if hasattr(provider, "prepare_action"):
                provider.prepare_action(action, snapshot)
            elif action["kind"] == "build" and hasattr(provider, "prepare_build"):
                provider.prepare_build(action, snapshot)
        except ProviderError as error:
            plan.setdefault("errors", []).append(action["platform"] + ": " + str(error))
            plan["actions"].remove(raw)
            continue
        if scope in SIGNING_KINDS and state.get("holds", {}).get(scope) is not None:
            continue
        public_beta_release = is_public_beta_release(action)
        operation = state.setdefault("operations", {})[key] = {
            # Notes already live in the immutable source/artifact ledger. Keep
            # only operation identity here, not another full copy on every save.
            "action": {name: value for name, value in action.items() if name != "release_notes"},
            "status": "started",
            "started_at": (
                int(time.time()) if public_beta_release or action["kind"] == "app-store"
                else snapshot.get("now", int(time.time()))
            ),
        }
        if old and "cadence_at" in old:
            # Retrying missing groups can replace the first attachment's entry.
            operation["cadence_at"] = old["cadence_at"]
        if action["kind"] == "build":
            state.setdefault("attempts", {}).setdefault(action["platform"], {})[
                action["sha"]
            ] = {"count": action["attempt"], "status": "starting"}
            state.setdefault("last_build_started", {})[action["platform"]] = (
                snapshot.get("now", int(time.time()))
            )
        retry = action["kind"] == "retry-android-upload"
        if retry:
            # Distinguish this attempt from another runner at the same second.
            operation["intent_id"] = uuid.uuid4().hex
        else:
            store.save(state)
        try:
            if retry:
                # Local validation can be repeated safely after a crash. Only
                # journal this attempt once the verified file is ready to send.
                result = provider.execute(action, state, snapshot, store.save)
            else:
                result = provider.execute(action, state, snapshot)
            state["operations"][key]["status"] = (
                "deferred" if action["kind"] in SIGNING_KINDS else "done")
            state["operations"][key]["result"] = result
            if action["kind"] in STORE_ACTIONS:
                # The store took this build, so its review confirmation is spent.
                state.get("store_review_confirmations", {}).pop(action["platform"], None)
        except InvalidAndroidBundleError as error:
            # The retained digest matched, so retrying cannot repair these bytes.
            number = action["number"]
            reject_android_upload(state, number)
            operation["error"] = str(error)
            # Until the failure record exists, even older runners must block
            # direct builds. Their dispatch timeout could erase an upload hold.
            state.setdefault("holds", {})["android"] = f"android-recording:{number}"
            errors = plan.setdefault("errors", [])
            try:
                store.save(state)
            finally:
                # Preserve the immutable exclusion even if the coordinator
                # write failed. The state error still aborts this tick.
                record_invalid_android_upload(provider.ledger, state, number, errors)
            errors.append(f"android: build {number}: {error}")
            plan["actions"].remove(raw)
        except BeforeStoreMutationError as error:
            if isinstance(error, UploadIntentSaveError) and isinstance(store, StateStore):
                # A lost PUT response leaves the cached revision stale. Re-read
                # before undoing our own intent, preserving unrelated writes.
                latest = store.load()
                persisted = latest.get("operations", {}).get(key)
                if persisted != operation and persisted != old:
                    raise ProviderError("Android retry changed concurrently. Reload before retrying") from None
                state.clear()
                state.update(latest)
            # Nothing was submitted or published, so preserve the prior retryable
            # intent rather than manufacturing an ambiguous submission hold.
            if old is None:
                state.setdefault("operations", {}).pop(key, None)
            else:
                state["operations"][key] = old
            plan.setdefault("errors", []).append(action["platform"] + ": " + str(error))
            plan["actions"].remove(raw)
        except DeferredReview:
            state["operations"][key]["status"] = "deferred"
            state.setdefault("messages", []).append(
                action["platform"] + ": waiting on previous Play review"
            )
        except ProviderError as error:
            state["operations"][key]["error"] = str(error)
            state["operations"][key]["status"] = "ambiguous"
            state.setdefault("holds", {})[scope] = key
        if public_beta_release and state.get("operations", {}).get(key) is operation:
            # A request's duration can vary; its return is the safe clock bound.
            operation["cadence_at"] = max(operation.get("cadence_at", 0), math.ceil(time.time()))
        store.save(state)


def acknowledge(state, item, snapshot, *, apple_only=False):
    upload_verified = item.endswith(VERIFIED_UPLOAD_SUFFIX)
    target = item.removesuffix(VERIFIED_UPLOAD_SUFFIX)
    if upload_verified:
        confirm_catch_up_upload(state, target, snapshot)
    known = set(state.get("holds", {}).values())
    for platform in APPLE_PLATFORMS:
        known |= {
            f"{platform}-build:" + b["id"]
            for b in snapshot.get(platform, {}).get("builds", [])
            if b.get("external") in {"BETA_REJECTED", "REJECTED"}
        }
        known |= {
            f"{platform}-version:" + v["id"]
            for v in snapshot.get(platform, {}).get("versions", [])
            if v["state"]
            in {"REJECTED", "METADATA_REJECTED", "INVALID_BINARY", "DEVELOPER_REJECTED"}
        }
    if item not in known and not upload_verified:
        raise ProviderError(
            "Acknowledgement must identify an observed rejection or current failure hold"
        )
    acknowledged_item = item
    for platform in APPLE_PLATFORMS:
        versions = snapshot.get(platform, {}).get("versions", [])
        matched = next(
            (
                version_ack_key(v, platform)
                for v in versions
                if item == f"{platform}-version:" + v["id"]
            ),
            None,
        )
        if matched is not None:
            acknowledged_item = matched
            break
    state.setdefault("acknowledged", []).append(acknowledged_item)
    state.setdefault("acknowledgement_events", []).append(
        {
            "item": acknowledged_item,
            "observed_at": snapshot.get("now", int(time.time())),
        }
    )
    state["holds"] = {
        p: key for p, key in state.get("holds", {}).items() if key != target
    }
    if not upload_verified and item in state.get("operations", {}):
        operation = state["operations"][item]
        operation["status"] = "acknowledged"
        action = operation["action"]
        if action["kind"] == "build":
            attempt = (
                state.setdefault("attempts", {})
                .setdefault(action["platform"], {})
                .setdefault(action["sha"], {"count": action["attempt"]})
            )
            attempt["status"] = "failed"
    if not apple_only:
        restore_invalid_android_hold(state)


REJECTION_ISSUE_LABEL = "release-train-rejection"
# The workflow token files these issues. Anyone can edit the body of an issue
# they opened, so only an issue this account filed counts as a duplicate.
REJECTION_ISSUE_AUTHOR = "github-actions[bot]"


def issue_platform(key):
    """Return the platform a tracked blocker key belongs to, or None."""
    return next(
        (part for part in re.split("[:-]", key) if part in {"ios", "macos", "android"}), None
    )


def blocker_cleared(key, snapshot):
    """Whether a complete provider read shows that `key` no longer applies.

    The planner can stop before it checks the App Store listing or the review
    details, so those two are judged on the store's own answer.
    """
    if key == "apple-review-info":
        return any(
            (snapshot.get(p) or {}).get("beta_review_info") is True for p in APPLE_PLATFORMS
        )
    platform = issue_platform(key)
    data = snapshot.get(platform)
    if not data or data.get("error"):
        return False
    if platform == "android":
        return bool(data.get("lifecycle_complete"))
    if key.startswith(f"{platform}-review-ownership"):
        return key != store_ownership_issue_key(
            platform, data.get("versions"), data.get("review_submissions")
        )
    return True


def review_info_complete(attributes):
    """Whether a reviewer can sign in and find what to check. Values are never logged."""
    return attributes.get("demoAccountRequired") is True and all(
        (attributes.get(field) or "").strip()
        for field in ("demoAccountName", "demoAccountPassword", "notes")
    )


def review_info_issue(_platform, reason, marker):
    title = "fix(release): add the reviewer sign-in and notes before the next TestFlight review"
    body = f"""{marker}
The Store release train is holding public TestFlight builds. {reason}.

Fill in the TestFlight **Test Information** review details in [App Store Connect](https://appstoreconnect.apple.com/apps/{APP_ID}/testflight/test-info), or through the App Store Connect API (`betaAppReviewDetails`). Never put the sign-in details in this public issue.

The next tick sends the build once they are there, and closes this issue.
"""
    return title, body


def rejection_issue(platform, build, marker, streak=1):
    name = {"ios": "iOS", "macos": "macOS"}[platform]
    number = build.get("number", "?")
    label = f"{build.get('version', '?')} ({number})"
    key = f"{platform}-build:{build['id']}"
    sha = build.get("sha")
    source = f" from `{sha}`" if sha else ""
    rebuilds = (
        f" Rebuilds of `{sha}` stay out of beta and App Store review until someone"
        f" acknowledges `{key}` and any other beta rejection of that commit."
        " When the train sees a rebuild, the run summary lists the outstanding acknowledgements."
        if sha
        else ""
    )
    repeated = (
        f"\n**This is rejection {streak} in a row for {name}.** Earlier builds did not fix the "
        "cause. Read Apple's reason and check that the fix is in the next build.\n"
        if streak > 1
        else ""
    )
    title = f"fix({platform}): Apple rejected {name} TestFlight build {label}"
    body = f"""{marker}
Apple's TestFlight beta review rejected Divine {label} for {name}{source}.
{repeated}
**Find the reason.** Open the build in [App Store Connect TestFlight](https://appstoreconnect.apple.com/apps/{APP_ID}/testflight), or the App Review message linked from Apple's "was not approved for beta testing" email. Keep Apple's wording out of this public issue.

**Fix it on `main`.** While `RELEASE_TRAIN_{platform.upper()}` is `testflight` or `app-store`, the release train sends the next build from new source to beta review, at most {TESTFLIGHT_DAILY_LIMIT} public TestFlight releases per rolling day. Once Apple passes any {name} build newer than {number}, this rejection stops holding App Store submission on its own.{rebuilds}

**If Apple got it wrong,** reply to App Review using [APPLE_REVIEW_RESPONSE.md](https://github.com/divinevideo/divine-mobile/blob/main/mobile/docs/APPLE_REVIEW_RESPONSE.md), then run the Store release train workflow with `acknowledge` set to `{key}` and `dry_run` off to clear this rejection's hold without waiting for a newer build.

The release train closes this issue once it no longer sees this blocker.
"""
    return title, body


def rejection_issue_failure(platform, key, reason):
    note = (
        f"{platform}: could not file the GitHub issue for {key} ({reason}); "
        "the next tick tries again"
    )
    # A workflow command, so the failure shows on the run page too.
    print("::warning::" + note)
    return note


def store_version_rejection_issue(platform, version, marker):
    name = {"ios": "iOS", "macos": "macOS"}[platform]
    ver = version.get("version", "?")
    key = f"{platform}-version:{version['id']}"
    status = version["state"]
    title = f"fix({platform}): App Store submission blocked for {name} {ver}"
    instructions = (
        "Open **App Review → Resolve** for this version and reply using "
        "[APPLE_REVIEW_RESPONSE.md](https://github.com/divinevideo/divine-mobile/blob/main/mobile/docs/APPLE_REVIEW_RESPONSE.md#replying-to-a-rejection). "
        "Keep Apple's wording out of this public issue."
        if status in {"REJECTED", "METADATA_REJECTED"}
        else "Check the build and submission state for this version."
    )
    body = f"""{marker}
App Store Connect reports `{status}` for Divine {ver} on {name}.

Open [App Store Connect](https://appstoreconnect.apple.com/apps/{APP_ID}/appstore). {instructions}

After resolving the cause, run the Store release train workflow with `acknowledge` set to `{key}` and `dry_run` off to resume App Store submissions.

The release train closes this issue once it no longer sees this blocker.
"""
    return title, body


def store_ownership_issue(platform, reason, marker):
    name = {"ios": "iOS", "macos": "macOS"}[platform]
    title = f"fix({platform}): reconcile {name} App Store review submission ownership"
    body = f"""{marker}
The Store release train paused {name} App Store submissions because App Store Connect has unfinished submission state that does not match the editable version for the planned candidate build:

> {reason}

Open [App Store Connect](https://appstoreconnect.apple.com/apps/{APP_ID}/appstore) and reconcile the unfinished {name} review submission or editable App Store version (for example, cancel or update the stale `UNRESOLVED_ISSUES` or draft submission so its version matches the build to submit). Keep Apple's wording out of this public issue.

Once reconciled in App Store Connect, the next Store release train tick will resume {name} App Store submissions automatically (unless the run summary asks for an explicit acknowledgement).

The release train closes this issue once it no longer sees this blocker.
"""
    return title, body


def play_rejection_issue(track, builds, marker):
    labels = [
        f"{b.get('version', '?')} ({b['number']})"
        for b in sorted(builds, key=lambda item: item.get("number", 0))
    ]
    summary = ", ".join(labels) if labels else track
    title = f"fix(android): Google Play rejected {track} release {summary}"
    body = f"""{marker}
Google Play reported `NOT_APPROVED` for the Android `{track}` release ({summary}).

**Find the reason.** Open **Policy status** and **Publishing overview** in Google Play Console and resolve the policy or declaration issue. Keep Google's private correspondence out of this public issue.

**Direct distribution continues.** While Google Play is blocked, the release train stops Google Play uploads and promotions but continues building and shipping CI-verified APKs to GitHub Releases and Zapstore.

The release train closes this issue once it no longer sees this blocker.
"""
    return title, body


def build_failure_streak_issue(platform, failures, marker):
    name = {"ios": "iOS", "macos": "macOS", "android": "Android"}[platform]
    count = len(failures)
    latest = failures[0]
    title = f"fix({platform}): {count} consecutive scheduled {name} release builds failed"
    lines = []
    for entry in failures[:5]:
        bid = entry.get("build_id")
        link = f"https://codemagic.io/app/{CM_APP_ID}/build/{bid}" if bid else "unknown build"
        lines.append(f"- `{entry['sha']}` ({entry.get('status', 'failed')}): {link}")
    bullet_list = "\n".join(lines)
    body = f"""{marker}
The Store release train observed {count} consecutive failed scheduled {name} builds on `main` (most recent commit: `{latest['sha']}`).

**Failing builds:**
{bullet_list}

Inspect the Codemagic build log above to find the failing step and land a fix on `main`. The release train will resume shipping {name} builds once a newer commit builds cleanly.

The release train closes this issue once it no longer sees this blocker.
"""
    return title, body


def queue_hold_issue(scope, hold_key, state, marker):
    operation = state.get("operations", {}).get(hold_key, {})
    build_id = operation.get("build_id") or (operation.get("result") or {}).get("build_id")
    build_line = (
        f"\n**Last Codemagic job:** https://codemagic.io/app/{CM_APP_ID}/build/{build_id}\n"
        if build_id
        else ""
    )
    title = f"fix(release): release train queue held ({hold_key})"
    if scope == "android" and hold_key.startswith("android-recording:"):
        number = hold_key.split(":", 1)[1]
        return title, f"""{marker}
The Store release train could not verify the rejection record for Android build {number}.

Restore ledger access and check for a conflicting record. Run the current Store release train with Android enabled, `dry_run` off and `acknowledge` empty. The train retries the write automatically.

Inspect the rejected bundle. Once the train shows the upload hold, run it with `acknowledge` set to `android-upload:{number}` and `dry_run` off. The rejected build remains excluded.

The release train closes this issue once it no longer sees this blocker.
"""
    body = f"""{marker}
The Store release train placed a hold on queue `{scope}` for `{hold_key}`.
{build_line}
Inspect the failing job or provider state, resolve the underlying cause, and then dispatch the Store release train workflow with `acknowledge` set to `{hold_key}` and `dry_run` off to clear the hold.

The release train closes this issue once it no longer sees this blocker.
"""
    return title, body


class GitHub:
    def __init__(self, repository, token, request=request_json):
        self.base = "https://api.github.com/repos/" + repository
        self.token = token
        self.request = request

    def call(self, method, path, body=None):
        return self.request(
            method,
            self.base + path,
            {
                "Authorization": "Bearer " + self.token,
                "Accept": "application/vnd.github+json",
                "X-GitHub-Api-Version": "2022-11-28",
            },
            body,
        )

    def pages(self, path, field=None):
        found = []
        page = 1
        while True:
            result = self.call(
                "GET",
                path + ("&" if "?" in path else "?") + f"per_page=100&page={page}",
            )
            entries = result[field] if field else result
            if not isinstance(entries, list):
                raise ProviderError("Incomplete GitHub listing")
            found.extend(entries)
            if len(entries) < 100:
                return found
            page += 1
            if page > 1000:
                raise ProviderError("GitHub listing exceeded safe pagination bound")


class UnmappedBuild(ProviderError):
    """The provider build has no allocation or release provenance record."""


class IncompleteCandidate(ProviderError):
    """A scheduled build has not completed all provenance records yet."""


class StateStore:
    def __init__(self, github):
        self.github = github
        self.sha = None

    def load(self):
        try:
            result = self.github.call("GET", "/contents/" + STATE_PATH + "?ref=main")
        except NotFound:
            return {}
        self.sha = result["sha"]
        if result.get("encoding") == "none":
            result = self.github.call("GET", "/git/blobs/" + self.sha)
        if result.get("encoding", "base64") != "base64":
            raise ProviderError("Private coordinator state encoding is unsupported")
        state = json.loads(base64.b64decode(result["content"]))
        if not isinstance(state, dict):
            raise ProviderError("Private coordinator state is invalid")
        return state

    def save(self, state):
        content = base64.b64encode(
            (json.dumps(state, sort_keys=True, indent=2) + "\n").encode()
        ).decode()
        payload = {
            "message": "Update release coordinator state",
            "content": content,
            "branch": "main",
        }
        if self.sha:
            payload["sha"] = self.sha
        result = self.github.call("PUT", "/contents/" + STATE_PATH, payload)
        self.sha = result["content"]["sha"]


class Runtime:
    def __init__(self, env):
        self.env = env
        self.gh = GitHub(env["GITHUB_REPOSITORY"], env["GH_TOKEN"])
        if not env.get("CANDIDATE_TAG_TOKEN"):
            raise ProviderError("Missing repository-scoped candidate tag App token")
        if not env.get("PUBLIC_PEOPLE_LIST_POLICY"):
            raise ProviderError("Missing PUBLIC_PEOPLE_LIST_POLICY repository configuration")
        self.tags = GitHub(env["GITHUB_REPOSITORY"], env["CANDIDATE_TAG_TOKEN"])
        private_token = env["PROVENANCE_TOKEN"]
        repository = env.get(
            "SHOREBIRD_PROVENANCE_REPOSITORY", "divinevideo/divine-release-provenance"
        )
        self.private = GitHub(repository, private_token)
        self.ledger = GhLedgerStore(
            repository,
            token=private_token,
        )
        self.store = StateStore(self.private)
        self.apple = None
        self.play = None

    def cm(self, method, path, body=None):
        return request_json(
            method,
            "https://codemagic.io/api/v3" + path,
            {"x-auth-token": self.env["CODEMAGIC_API_TOKEN"]},
            body,
        )

    def list_workflow_builds(self, workflows):
        entries = []
        for workflow in workflows:
            cursor = None
            seen = set()
            while True:
                query = {"app_id": CM_APP_ID, "workflow_id": workflow, "page_size": 100}
                if cursor is not None:
                    query["cursor"] = cursor
                page = self.cm(
                    "GET",
                    "/teams/" + CM_TEAM_ID + "/builds?" + urllib.parse.urlencode(query),
                )
                for item in page["data"]:
                    if (
                        item.get("app_id") != CM_APP_ID
                        or item.get("workflow", {}).get("id") != workflow
                    ):
                        raise ProviderError(
                            "Codemagic returned another app or workflow"
                        )
                    status = item["status"]
                    if status not in ACTIVE | {
                        "finished",
                        "failed",
                        "canceled",
                        "timeout",
                        "skipped",
                    }:
                        raise ProviderError("Unknown Codemagic build state")
                    if workflow == "android-build":
                        platform = "android"
                    elif workflow in {"macos-build", "macos-scheduled-build"}:
                        platform = "macos"
                    else:
                        platform = "ios"
                    labels = item.get("labels", [])
                    match = next(
                        (
                            re.fullmatch(
                                r"release-train:(ios|macos|android):([0-9a-f]{40}):([12])",
                                label,
                            )
                            for label in labels
                            if label.startswith("release-train:")
                        ),
                        None,
                    )
                    sha = (item.get("commit") or {}).get("hash")
                    if workflow == "zapstore-publish":
                        catch_ups = [re.fullmatch(
                            r"release-zapstore:android:([0-9]+\.[0-9]+\.[0-9]+):([0-9a-f]{40}):([1-9][0-9]*)",
                            label) for label in labels if label.startswith("release-zapstore:")]
                        if catch_ups:
                            if (len(catch_ups) > 1 or catch_ups[0] is None
                                    or any(label.startswith("release-distribution:") for label in labels)):
                                raise ProviderError("Ambiguous Zapstore catch-up job label")
                            entries.append({"id": item["id"], "platform": "zapstore-catch-up",
                                "status": status, "version": catch_ups[0].group(1),
                                "sha": catch_ups[0].group(2), "attempt": int(catch_ups[0].group(3))})
                            continue
                        matches = [re.fullmatch(
                            r"release-distribution:android:([1-9][0-9]*):([0-9a-f]{40}):([1-9][0-9]*)", label)
                            for label in labels if label.startswith("release-distribution:")]
                        if len(matches) > 1 or (matches and matches[0] is None):
                            raise ProviderError("Ambiguous Android distribution job label")
                        distribution = matches[0] if matches else None
                        entries.append({"id": item["id"], "platform": "android-distribution",
                            "status": status, "sha": distribution.group(2) if distribution else sha,
                            "number": int(distribution.group(1)) if distribution else None,
                            "attempt": int(distribution.group(3)) if distribution else None})
                        continue
                    if match and sha and sha != match.group(2):
                        raise ProviderError(
                            "Scheduled Codemagic build fetched a different candidate"
                        )
                    entries.append(
                        {
                            "id": item["id"],
                            "platform": platform,
                            "status": status,
                            "sha": sha or (match.group(2) if match else None),
                            "attempt": int(match.group(3)) if match else None,
                        }
                    )
                cursor = page.get("cursor")
                if cursor is None:
                    break
                text = json.dumps(cursor, sort_keys=True)
                if text in seen or len(seen) > 1000:
                    raise ProviderError("Codemagic pagination did not finish")
                seen.add(text)
        return entries

    def list_builds(self):
        return self.list_workflow_builds(
            ["ios-build", "ios-scheduled-build", "android-build", "zapstore-publish"]
        )

    def list_macos_builds(self):
        return self.list_workflow_builds(["macos-build", "macos-scheduled-build"])

    def candidate(self):
        shas = subprocess.check_output(
            ["git", "rev-list", "--first-parent", "origin/main", "--max-count=100"],
            text=True,
        ).splitlines()
        for sha in shas:
            if self.source_ci(sha):
                return sha
        return None

    def source_ci(self, sha):
        if not hasattr(self, "_ci_cache"):
            self._ci_cache = {}
        if sha in self._ci_cache:
            return self._ci_cache[sha]
        if (
            not re.fullmatch("[0-9a-f]{40}", sha or "")
            or subprocess.run(
                ["git", "merge-base", "--is-ancestor", sha, "origin/main"],
                capture_output=True,
                check=False,
            ).returncode
        ):
            self._ci_cache[sha] = False
            return False
        query = urllib.parse.urlencode({"head_sha": sha, "status": "completed"})
        runs = self.gh.pages(
            "/actions/workflows/mobile_ci.yaml/runs?" + query, "workflow_runs"
        )
        passed = {
            str(r["id"])
            for r in runs
            if r["head_sha"] == sha
            and r["conclusion"] == "success"
            and r["status"] == "completed"
            and (
                r["event"] == "merge_group"
                or (r["event"] == "push" and r["head_branch"] == "main")
            )
        }
        if not passed:
            self._ci_cache[sha] = False
            return False
        checks = self.gh.pages(
            "/commits/" + sha + "/check-runs?check_name=Mobile%20CI", "check_runs"
        )
        result = any(
            c["name"] == "Mobile CI"
            and c["head_sha"] == sha
            and c["status"] == "completed"
            and c["conclusion"] == "success"
            and c.get("app", {}).get("id") == 15368
            and any(
                c.get("details_url", "").startswith(
                    "https://github.com/"
                    + self.env["GITHUB_REPOSITORY"]
                    + "/actions/runs/"
                    + run
                    + "/"
                )
                for run in passed
            )
            for c in checks
        )
        self._ci_cache[sha] = result
        return result

    def identity(self, platform, number, version=None, *, allow_historical=False):
        path = f"allocations/builds/{platform}/{number}.json"
        if path not in self.ledger.paths():
            matches = [
                p
                for p in self.ledger.paths()
                if re.fullmatch(
                    r"releases/"
                    + platform
                    + r"/[0-9]+\.[0-9]+\.[0-9]+\+"
                    + str(number)
                    + r"\.json",
                    p,
                )
            ]
            if not matches and allow_historical and platform in APPLE_PLATFORMS:
                if platform == "macos":
                    allocated = [
                        int(m.group(1))
                        for p in self.ledger.paths()
                        if (
                            m := re.fullmatch(
                                r"allocations/builds/macos/([0-9]+)\.json",
                                p,
                            )
                        )
                    ]
                    if not allocated or int(number) < min(allocated):
                        return {
                            "number": int(number),
                            "version": version,
                            "sha": None,
                            "legacy": True,
                        }
                else:
                    recorded = [
                        int(m.group(1))
                        for p in self.ledger.paths()
                        if (
                            m := re.fullmatch(
                                r"releases/" + platform + r"/[0-9]+\.[0-9]+\.[0-9]+\+([0-9]+)\.json",
                                p,
                            )
                        )
                    ]
                    if recorded and int(number) < min(recorded):
                        return {
                            "number": int(number),
                            "version": version,
                            "sha": None,
                            "legacy": True,
                        }
            if len(matches) != 1:
                error_type = ProviderError if matches else UnmappedBuild
                raise error_type(
                    f"Unreconciled {platform} build {number}; repair private provenance mapping"
                )
            path = matches[0]
        record = self.ledger.read_json(path)
        source = (
            record.get("source_sha")
            or record.get("build_source_commit")
            or record.get("source_commit")
            or record.get("git_commit")
        )
        name = (
            record.get("version")
            or record.get("build_name")
            or record.get("release_version", "").split("+")[0]
        )
        if version and name and name != version:
            raise ProviderError(
                "Provider marketing version conflicts with private build identity"
            )
        if not re.fullmatch("[0-9a-f]{40}", source or ""):
            raise ProviderError(f"{platform} build {number} has no verified source")
        if record.get("reservation_key"):
            # Allocation precedes the native build. It is not evidence that
            # native packaging and the provenance write both completed.
            completed = f"releases/{platform}/{name or version}+{number}.json"
            if completed not in self.ledger.paths():
                return {"number": int(number), "version": name or version,
                        "sha": None, "legacy": True, "provenance_incomplete": True}
            provenance = self.ledger.read_json(completed)
            if platform == "macos":
                try:
                    default_env = validate_macos_provenance(
                        provenance,
                        expected_version=name or version,
                        expected_number=int(number),
                        expected_source=source,
                    )
                except ValueError:
                    raise ProviderError(
                        f"{platform} build {number} has no matching completed provenance; "
                        "reconcile the partial native release before promotion"
                    ) from None
                return {
                    "number": int(number),
                    "version": name or version,
                    "sha": source,
                    "default_env": default_env,
                }
            if (provenance.get("platform") != platform
                    or provenance.get("release_version") != f"{name or version}+{number}"
                    or provenance.get("build_source_commit") != source
                    or provenance.get("patchable") is not True):
                raise ProviderError(f"{platform} build {number} has no matching completed provenance; reconcile the partial native release before promotion")
        elif platform == "macos":
            try:
                default_env = validate_macos_provenance(
                    record,
                    expected_version=name or version,
                    expected_number=int(number),
                    expected_source=source,
                )
            except ValueError:
                raise ProviderError(
                    f"{platform} build {number} has invalid macOS provenance; "
                    "repair private provenance mapping"
                ) from None
            return {
                "number": int(number),
                "version": name or version,
                "sha": source,
                "default_env": default_env,
            }
        return {"number": int(number), "version": name or version, "sha": source}

    def apple_snapshot(self, platform="ios"):
        apple = self.apple
        asc_platform = "MAC_OS" if platform == "macos" else "IOS"
        memberships = {}
        for identifier in apple.groups:
            group = apple.call("GET", "/betaGroups/" + identifier)["data"]["attributes"]
            if group.get("isInternalGroup") is not False:
                raise ProviderError(
                    "Configured TestFlight distribution group is no longer external"
                )
            if identifier == apple.group and not (
                group.get("publicLinkEnabled") is True and group.get("publicLink")
            ):
                raise ProviderError(
                    "Designated public TestFlight group no longer has its public link"
                )
            memberships[identifier] = {
                b["id"] for b in apple.pages("/betaGroups/" + identifier + "/builds")
            }
        builds, included = apple.pages_including(
            "/builds?"
            + urllib.parse.urlencode(
                {
                    "filter[app]": APP_ID,
                    "filter[preReleaseVersion.platform]": asc_platform,
                    "include": "preReleaseVersion,buildBetaDetail,betaAppReviewSubmission",
                    "limit": 200,
                }
            )
        )
        # Preserve included resources across every page; incomplete relations fail closed.
        normalized = []
        submitted = []
        for b in builds:
            attrs = b["attributes"]
            number = int(attrs["version"])

            def related(name, optional=False, build=b):
                relationship = build.get("relationships", {}).get(name, {}).get("data")
                if relationship is None:
                    if optional:
                        return None
                    raise ProviderError(
                        "Apple build is missing required included " + name
                    )
                value = included.get((relationship["type"], relationship["id"]))
                if value is None:
                    raise ProviderError("Apple pagination omitted related " + name)
                return value

            version = related("preReleaseVersion")["attributes"]["version"]
            identity = self.identity(platform, number, version, allow_historical=True)
            beta_detail = related("buildBetaDetail", optional=True)
            if (
                beta_detail is None
                and not identity.get("legacy")
                and attrs.get("processingState") == "VALID"
                and not attrs.get("expired")
            ):
                beta_detail = apple.beta_detail(b["id"], beta_detail)
            detail = beta_attributes(attrs, beta_detail, identity.get("legacy", False))
            review = related("betaAppReviewSubmission", optional=True)
            submitted_at = (
                epoch(review["attributes"]["submittedDate"])
                if review and review["attributes"].get("submittedDate")
                else None
            )
            if submitted_at is not None:
                submitted.append(submitted_at)
            external = detail.get("externalBuildState")
            normalized.append(
                identity
                | {
                    "id": b["id"],
                    "beta_detail_id": beta_detail["id"] if beta_detail else None,
                    "valid": not identity.get("legacy")
                    and attrs["processingState"] == "VALID"
                    and not attrs.get("expired", False),
                    "internal_available": detail.get("internalBuildState")
                    == "IN_BETA_TESTING",
                    "external": external,
                    "submitted_at": submitted_at,
                    "public": b["id"] in memberships[apple.group],
                    "groups": [
                        group for group in apple.groups if b["id"] in memberships[group]
                    ],
                    "public_complete": all(
                        b["id"] in memberships[group] for group in apple.groups
                    ),
                }
            )
        reviews = apple.pages(
            "/apps/" + APP_ID + "/reviewSubmissions?filter[platform]=" + asc_platform
        )
        versions = []
        for v in apple.pages(
            "/apps/" + APP_ID + "/appStoreVersions?filter[platform]=" + asc_platform
        ):
            attrs = v["attributes"]
            build = apple.call("GET", "/appStoreVersions/" + v["id"] + "/build").get(
                "data"
            )
            versions.append(
                {
                    "id": v["id"],
                    "version": attrs["versionString"],
                    "state": attrs.get("appVersionState") or attrs.get("appStoreState"),
                    "build_id": build["id"] if build else None,
                    "build_number": int(build["attributes"]["version"]) if build else None,
                }
            )
        states = {
            "READY_FOR_REVIEW",
            "WAITING_FOR_REVIEW",
            "IN_REVIEW",
            "UNRESOLVED_ISSUES",
            "CANCELING",
            "COMPLETING",
            "COMPLETE",
        }
        for r in reviews:
            attrs = r["attributes"]
            if attrs["state"] not in states:
                raise ProviderError("Unknown Apple review submission state")
            if attrs.get("submittedDate"):
                attrs["submittedDate"] = epoch(attrs["submittedDate"])
            if attrs["state"] in {"UNRESOLVED_ISSUES", "READY_FOR_REVIEW"}:
                r["items"] = []
                for item in apple.pages(
                    "/reviewSubmissions/" + r["id"] + "/items?include=appStoreVersion"
                ):
                    version = (
                        item.get("relationships", {})
                        .get("appStoreVersion", {})
                        .get("data")
                    )
                    r["items"].append(
                        {
                            "id": item["id"],
                            "state": item["attributes"]["state"],
                            "version_id": version["id"] if version else None,
                        }
                    )
        return {
            "builds": normalized,
            "versions": versions,
            "submissions": submitted,
            "group_valid": True,
            "review_submissions": reviews,
            "beta_review_info": self.beta_review_info(),
        }

    def beta_review_info(self):
        """Whether TestFlight reviewers can sign in; None when Apple did not say."""
        try:
            detail = self.apple.call("GET", f"/apps/{APP_ID}/betaAppReviewDetail")["data"]
            return review_info_complete(detail["attributes"])
        except (ProviderError, KeyError, TypeError, AttributeError):
            return None

    def play_snapshot(self):
        tracks, errors = self.play.release_statuses()
        found = {"internal": [], "production": [], "releases": []}
        play_rejected = []
        for track, releases in tracks.items():
            published = sorted({n for r in releases if r["state"] == "PUBLISHED"
                                for n in r["numbers"]})
            identities = {n: self.identity("android", n) for n in published}
            found[track] = list(identities.values())
            newest = max(published, default=0)
            for release in releases:
                current = not release["numbers"] or max(release["numbers"]) >= newest
                status = release["state"]
                builds = []
                for number in release["numbers"]:
                    try:
                        builds.append(identities.get(number) or self.identity("android", number))
                    except UnmappedBuild:
                        # An obsolete rejection without a recorded identity has no audit
                        # target. Current releases and inconsistent provenance fail closed.
                        if status != "NOT_APPROVED" or current:
                            raise
                found["releases"].append({"track": track, "state": status, "builds": builds})
                if current and status == "NOT_APPROVED":
                    found["error"] = "Google Play release rejected; resolve the provider rejection"
                    play_rejected.append({"track": track, "builds": builds})
                elif status not in {"PUBLISHED", "NOT_APPROVED"}:
                    found[track + "_pending"] = True
        if play_rejected:
            found["play_rejected"] = play_rejected
        complete = not errors and {"internal", "production"} <= tracks.keys()
        if not complete:
            found["release_state_errors"] = errors
            found["error"] = "Google Play release lifecycle read incomplete; publication stopped"
        elif not found["production"]:
            found["error"] = "Play published production state is empty"
        found["lifecycle_complete"] = complete and bool(found["production"])
        setting = self.env.get("PLAY_MANAGED_PUBLISHING")
        found["managed_publishing"] = (
            False if setting == "off" else True if setting == "on" else None
        )
        return found

    def snapshot(self, state, levels):
        snapshot = {
            "now": int(time.time()),
            "ci_passed": False,
            "changes": {},
            "cm": list(self.list_builds()),
        }
        snapshot["candidate"] = self.candidate()
        snapshot["ci_passed"] = bool(snapshot["candidate"])
        for platform in ["ios", "macos", "android"]:
            baseline = state.get("last_built_source", {}).get(platform)
            if baseline and snapshot["candidate"]:
                paths = subprocess.check_output(
                    ["git", "diff", "--name-only", baseline, snapshot["candidate"]],
                    text=True,
                ).splitlines()
                snapshot["changes"][platform] = any(affects_app(p) for p in paths)
            else:
                snapshot["changes"][platform] = True
            if levels.get(platform, "off") == "off":
                snapshot[platform] = {}
                continue
            try:
                if platform in APPLE_PLATFORMS:
                    if getattr(self, "apple", None) is None:
                        # Assign only once the groups validate, so a failed
                        # iOS pass cannot leave macOS an unvalidated client.
                        group = (
                            self.env.get("TESTFLIGHT_PUBLIC_GROUP_ID") or DEFAULT_GROUPS[0]
                        )
                        apple = Apple(apple_token(self.env), group)
                        apple.groups = json.loads(
                            self.env.get("TESTFLIGHT_GROUP_IDS")
                            or json.dumps(DEFAULT_GROUPS)
                        )
                        if (
                            not isinstance(apple.groups, list)
                            or len(apple.groups) != 4
                            or set(apple.groups) != set(DEFAULT_GROUPS)
                            or group not in apple.groups
                        ):
                            raise ProviderError(
                                "TestFlight groups must preserve the four existing external audiences"
                            )
                        self.apple = apple
                    if platform == "macos":
                        snapshot["cm"].extend(self.list_macos_builds())
                    snapshot[platform] = self.apple_snapshot(platform)
                    snapshot[platform]["observed_at"] = math.ceil(time.time())
                else:
                    self.play = Play(
                        play_token(self.env["GOOGLE_PLAY_SERVICE_ACCOUNT_JSON"])
                    )
                    snapshot["android"] = self.play_snapshot()
                    snapshot["android"]["observed_at"] = int(time.time())
            except (ProviderError, KeyError, ValueError) as error:
                snapshot[platform] = {
                    "error": str(error)
                    if isinstance(error, ProviderError)
                    else "Missing credential, configuration, or malformed provider response"
                }
        for platform in ["ios", "macos", "android"]:
            data = snapshot.get(platform, {})
            if data.get("error"):
                continue
            try:
                builds = (data.get("builds", []) if platform in APPLE_PLATFORMS else
                          data.get("internal", []) + data.get("production", []))
                for b in builds:
                    b["ci_verified"] = bool(b.get("sha")) and self.source_ci(b["sha"])
            except ProviderError as error:
                snapshot[platform] = {"error": str(error)}
        if levels.get("android") in {"production", "dry-run"}:
            self.collect_missing_catch_up_jobs(snapshot, state)
            self.collect_distribution(snapshot, state)
            self.collect_direct(snapshot)
        return snapshot

    def collect_missing_catch_up_jobs(self, snapshot, state):
        """Recover a journaled catch-up job missing from the labelled inventory."""
        from release_train.android_distribution import KIND

        builds = snapshot["cm"]
        listed = {build["id"]: build for build in builds}
        for operation in state.get("operations", {}).values():
            action = operation["action"]
            job_id = operation.get("build_id") or operation.get("result", {}).get("build_id")
            if (action["kind"] != CATCH_UP or operation.get("status") != "deferred"
                    or operation.get("job_status") in TERMINAL_JOBS
                    or not job_id):
                continue
            observed = listed.get(job_id)
            if observed and (observed["platform"] != KIND or observed.get("number") is not None):
                continue
            try:
                build = self.cm("GET", "/builds/" + urllib.parse.quote(job_id, safe=""))["data"]
                status = build["status"]
                if (build.get("id") != job_id or build.get("app_id") != CM_APP_ID
                        or build.get("workflow", {}).get("id") != "zapstore-publish"
                        or status not in ACTIVE | TERMINAL_JOBS):
                    raise ValueError("Unexpected Codemagic catch-up job")
            except NotFound:
                continue
            except ProviderError:
                snapshot.setdefault("unreadable_catch_up_jobs", {})[job_id] = "Codemagic request failed"
                continue
            except (AttributeError, KeyError, TypeError, ValueError):
                snapshot.setdefault("unreadable_catch_up_jobs", {})[job_id] = "unexpected Codemagic build data"
                continue
            recovered = {"id": job_id, "platform": CATCH_UP, "status": status,
                         "version": action["version"], "sha": action["sha"],
                         "attempt": action["attempt"]}
            if observed is None:
                builds.append(recovered)
            else:
                observed.update(recovered)

    def collect_distribution(self, snapshot, state):
        """Read scheduled candidates from the ledger; Play state is not consulted."""
        from release_train.android_distribution import KIND, abandoned, receipt_matches

        data = snapshot["distribution"] = {"downloads": [], "receipts": {}}
        try:
            paths = self.ledger.paths()
            numbers = sorted({int(m.group(1)) for p in paths if (m := re.fullmatch(
                r"artifacts/android-downloads/([1-9][0-9]*)\.json", p))}, reverse=True)
            # A rejected AAB can still have valid APKs. Keep its place in
            # the APK window without crowding out an older Play retry.
            rejected = set(state.get("invalid_android_uploads", []))
            play_numbers = (n for n in numbers if n not in rejected
                            and f"uploads/android/{n}.invalid.json" not in paths)
            play_window = set(islice(play_numbers, DISTRIBUTION_WINDOW))
            wanted = set(numbers[:DISTRIBUTION_WINDOW]) | {
                operation["action"]["build"]["number"]
                for operation in state.get("operations", {}).values()
                if operation["action"]["kind"] == KIND
                and operation.get("status") not in {"done", "superseded"}
                and not abandoned(operation)}
            finished = {b["id"] for b in snapshot.get("cm", [])
                        if b.get("platform") == "android" and b.get("status") == "finished"}
        except (ProviderError, LedgerError, KeyError, ValueError, TypeError):
            data["error"] = "Original Android download evidence could not be verified"
            return
        for number in sorted(wanted | play_window, reverse=True):
            path = f"artifacts/android-downloads/{number}.json"
            if path not in paths:
                continue
            checking_play = number in play_window
            try:
                evidence, record, artifact = self.candidate_evidence(number, path, finished, paths)
                # Descending order: an unreadable newer record must not
                # silently authorize an older Play upload.
                if (checking_play and not data.get("unreadable_play")
                        and artifact.get("play_upload_skipped") is True
                        and f"uploads/android/{number}.json" not in paths
                        and evidence["ci_verified"] and evidence["build_finished"]):
                    try:
                        identity_path = f"artifacts/android-identities/{number}.json"
                        identity = self.ledger.read_json(identity_path) if identity_path in paths else None
                        candidate = {field: artifact[field] for field in ANDROID_IDENTITY_FIELDS}
                        if identity is not None and any(
                            identity.get(field) != value for field, value in candidate.items()
                        ):
                            raise ProviderError("Retained Android artifact conflicts with build-recorded identity")
                    except (LedgerError, ProviderError, KeyError, TypeError, ValueError):
                        # The AAB identity gates Play alone. The APK manifest and
                        # original build evidence were verified independently.
                        data.setdefault("unreadable_play", []).append(number)
                    else:
                        if identity is None or (
                            identity.get("play_upload_skipped") is True
                            and not identity.get("play_bundle_error")
                        ):
                            # Preserve the reason for retrying even if records change after planning.
                            candidate["play_upload_skipped"] = True
                            candidate["skip_identity_required"] = identity is not None
                            candidate["manifest_sha256"] = evidence["manifest_sha256"]
                            data.setdefault("play_upload_candidates", []).append(candidate)
                checking_play = False  # APK receipts do not affect Play eligibility.
                if number not in wanted:
                    continue
                receipt = None
                receipt_path = f"distributions/android/{number}.json"
                if receipt_path in paths:
                    receipt = self.ledger.read_json(receipt_path)
                    if not receipt_matches(receipt, evidence) or receipt.get("apks") != record["apks"]:
                        raise ProviderError("Android distribution receipt identity differs")
            except IncompleteCandidate:
                # A build that died after retaining its APKs has no
                # complete identity; it alone is not a candidate.
                if number in wanted:
                    data.setdefault("skipped", []).append(number)
                continue
            except (ProviderError, LedgerError, KeyError, ValueError, TypeError):
                # Scoped to this build: planning fails closed only when it could
                # change what ships, and reconciliation waits for it.
                if number in wanted:
                    data.setdefault("unreadable", []).append(number)
                if checking_play:
                    data.setdefault("unreadable_play", []).append(number)
                continue
            data["downloads"].append(evidence)
            if receipt is not None:
                data["receipts"][str(number)] = receipt

    def candidate_evidence(self, number, path, finished, paths=None):
        from release_train.android_distribution import manifest_digest, validate_downloads

        paths = self.ledger.paths() if paths is None else paths
        try:
            build = self.identity("android", number)
        except UnmappedBuild:
            raise IncompleteCandidate("Scheduled Android candidate has incomplete provenance") from None
        if build.get("legacy") or not build.get("sha"):
            raise IncompleteCandidate("Scheduled Android candidate has incomplete provenance")
        build = {k: build[k] for k in ("number", "version", "sha")}
        record = self.ledger.read_json(path)
        validate_downloads(record, build)
        # The signed AAB record is written by the same scheduled build.
        artifact_path = f"artifacts/android/{number}.json"
        if artifact_path not in paths:
            raise IncompleteCandidate("Scheduled Android candidate has no retained AAB record")
        artifact = self.ledger.read_json(artifact_path)
        if any(artifact.get(k) != record[k] for k in ("number", "version", "sha", "build_id")):
            raise ProviderError("Retained Android artifact identity differs")
        return build | {
            "ci_verified": bool(self.source_ci(build["sha"])),
            # The publisher downloads APKs only from a finished original build.
            "build_finished": record["build_id"] in finished,
            "manifest_sha256": manifest_digest(record),
            "recorded_at": epoch(artifact["recorded_at"]),
        }, record, artifact

    def collect_direct(self, snapshot):
        """Observe the direct-download channels the train publishes to."""
        direct = snapshot["direct"] = {}
        try:
            direct["github"] = self.github_latest()
        except (ProviderError, LedgerError, KeyError, ValueError, TypeError):
            direct["github"] = {"error": "GitHub latest stable release could not be read"}
        from release_train import zapstore
        versions = {b["version"] for b in snapshot.get("distribution", {}).get("downloads", [])}
        if direct["github"].get("version"):
            versions.add(direct["github"]["version"])
        try:
            direct["zapstore"] = zapstore.observe(versions)
        except ProviderError as error:
            # An unreadable or empty answer is surfaced, never read as "not published".
            direct["zapstore"] = {"error": str(error)}
        except (KeyError, ValueError, TypeError, RecursionError):
            direct["zapstore"] = {"error": "Zapstore relay answer could not be read"}

    def github_latest(self):
        from release_train.android_distribution import APK_NAMES, trusted_arm64

        try:
            release = self.gh.call("GET", "/releases/latest")
        except NotFound:
            return {"version": None}
        tag = release["tag_name"]
        if (release.get("draft") or release.get("prerelease")
                or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", tag)):
            raise ProviderError("GitHub Latest is not a stable version release")
        target = self.gh.call("GET", "/git/ref/tags/" + tag)["object"]
        for _ in range(5):
            if target["type"] != "tag":
                break
            target = self.gh.call("GET", "/git/tags/" + target["sha"])["object"]
        if target["type"] != "commit" or not re.fullmatch("[0-9a-f]{40}", target["sha"]):
            raise ProviderError("GitHub Latest tag does not point to a commit")
        sha = target["sha"]
        assets = {a["name"]: a.get("digest") for a in release.get("assets", [])}
        problems = []
        if ({n for n in assets if n.lower().endswith(".apk")} != set(APK_NAMES)
                or any(not re.fullmatch(r"sha256:[0-9a-f]{64}", assets.get(n) or "")
                       for n in APK_NAMES)):
            problems.append("its original ARM APKs or their digests are missing")
        if subprocess.run(["git", "merge-base", "--is-ancestor", sha, "origin/main"],
                          capture_output=True, check=False).returncode:
            problems.append("its tag is not on main")
        trusted = ""
        try:
            trusted = trusted_arm64(self.ledger, tag, sha)
            if assets.get(APK_NAMES[0]) != "sha256:" + trusted:
                problems.append("its arm64 APK differs from the trusted digest")
        except LedgerError:
            problems.append("its retained APK evidence could not be read")
        except ProviderError as error:
            problems.append(str(error))
        # Catch-up dispatches the trusted digest, never GitHub's own metadata.
        return {"version": tag, "sha": sha, "published_at": epoch(release["published_at"]),
                "arm64_sha256": trusted,
                "verified": not problems, "problem": "; ".join(problems)}

    def deploy(self, environment, build, status, state, stage=None):
        key = environment + ":" + str(build["number"])
        deployments = state.setdefault("deployments", {})
        if key not in deployments:
            # Public payload is an explicit allowlist. Artifact handles stay private.
            payload = {
                k: build[k] for k in ["version", "number", "sha", "id"] if k in build
            }
            existing = [
                d
                for d in self.gh.pages(
                    "/deployments?"
                    + urllib.parse.urlencode(
                        {"environment": environment, "sha": build["sha"]}
                    )
                )
                if isinstance(d.get("payload"), dict)
                and d["payload"].get("number") == build["number"]
            ]
            if len(existing) > 1:
                raise ProviderError(
                    "Duplicate build deployments require reconciliation"
                )
            result = (
                existing[0]
                if existing
                else self.gh.call(
                    "POST",
                    "/deployments",
                    {
                        "ref": build["sha"],
                        "environment": environment,
                        "auto_merge": False,
                        "required_contexts": [],
                        "payload": payload,
                        "transient_environment": False,
                        "production_environment": environment
                        in {"ios-app-store", "macos-app-store", "android-play-production"},
                    },
                )
            )
            deployments[key] = result["id"]
        marker = status + ":" + (stage or status)
        if state.setdefault("deployment_stages", {}).get(key) == marker:
            return
        self.gh.call(
            "POST",
            "/deployments/" + str(deployments[key]) + "/statuses",
            {
                "state": status,
                "description": (stage or status)[:140],
                "auto_inactive": False,
            },
        )

        state["deployment_stages"][key] = marker

    def track_issue(self, platform, key, title, body, state):
        """File one marker-deduplicated issue per release blocker; best effort."""
        issues = state.setdefault("rejection_issues", {})
        self.active_issue_keys = getattr(self, "active_issue_keys", set()) | {key}
        if key not in issues:
            marker = f"<!-- release-train:{key} -->"
            try:
                existing = [
                    issue["number"]
                    for issue in self.gh.pages(
                        "/issues?state=all&labels=" + REJECTION_ISSUE_LABEL
                    )
                    if "pull_request" not in issue
                    and (issue.get("user") or {}).get("login") == REJECTION_ISSUE_AUTHOR
                    and marker in (issue.get("body") or "")
                ]
                if existing:
                    issues[key] = existing[0]
                else:
                    created = self.gh.call(
                        "POST",
                        "/issues",
                        {"title": title, "body": body, "labels": [REJECTION_ISSUE_LABEL]},
                    )
                    issues[key] = created["number"]
                    state.setdefault("unassigned_issues", []).append(key)
            except ProviderError as error:
                return rejection_issue_failure(platform, key, str(error))
            except Exception as error:
                # Most likely a bug in this method or a response it did not
                # expect: report it with a traceback, but keep the queues going.
                traceback.print_exc()
                return rejection_issue_failure(
                    platform, key, f"unexpected {type(error).__name__}: {error}"
                )
        self.follow_up(key, state)
        return f"{platform}: {key} is tracked in issue #{issues[key]}"

    def follow_up(self, key, state):
        """Assign a new issue and reopen one whose blocker came back; best effort."""
        path = f"/issues/{state['rejection_issues'][key]}"
        owner = getattr(self, "env", {}).get("RELEASE_TRAIN_OWNER")
        # Assigned separately, so a bad owner setting cannot stop filing or reopening.
        for pending, method, target, body in (
            ("closed_issues", "PATCH", path, {"state": "open"}),
            ("unassigned_issues", "POST", path + "/assignees", {"assignees": [owner]}),
        ):
            if key not in state.get(pending, []) or (pending == "unassigned_issues" and not owner):
                continue
            try:
                self.gh.call(method, target, body)
                state[pending].remove(key)
            except Exception as error:
                print(f"::warning::Could not update {path} for {key} ({type(error).__name__})")

    def close_cleared_issues(self, snapshot, state):
        """Close issues whose blocker a complete provider read no longer shows."""
        active = getattr(self, "active_issue_keys", set())
        closed = state.setdefault("closed_issues", [])
        for key, number in state.get("rejection_issues", {}).items():
            if key in active or key in closed or not blocker_cleared(key, snapshot):
                continue
            try:
                if self.gh.call("GET", f"/issues/{number}")["state"] == "open":
                    self.gh.call(
                        "PATCH", f"/issues/{number}", {"state": "closed", "state_reason": "completed"}
                    )
                    self.gh.call(
                        "POST", f"/issues/{number}/comments",
                        {"body": "The release train no longer sees this blocker, so it closed this issue."},
                    )
                closed.append(key)
            except Exception as error:
                print(f"::warning::Could not close issue #{number} for {key} ({type(error).__name__})")

    def track_stall(self, stall, blockers, state):
        """File one issue per stall, then comment on a schedule until it ends."""
        key = stall["key"]
        title, body = stall_issue(stall, blockers, f"<!-- release-train:{key} -->")
        note = self.track_issue(stall["platform"], key, title, body, state)
        reminders = state.setdefault("stall_reminders", {})
        reminded = reminders.setdefault(key, stall["now"])
        number = state["rejection_issues"].get(key)
        if number is not None and stall["now"] - reminded >= REMIND_EVERY:
            try:
                self.gh.call(
                    "POST", f"/issues/{number}/comments", {"body": stall_status(stall, blockers)}
                )
                reminders[key] = stall["now"]
                self.gh.call("PATCH", f"/issues/{number}", {"state": "open"})
            except Exception as error:
                print(f"::warning::Could not send the reminder for {key} ({type(error).__name__})")
        return f"{stall['platform']}: {stall['name']} stalled for {stall['days']} days; {note}"

    def track_rejection(self, platform, build, state, streak=1):
        """Open one issue per open beta rejection so the cause gets fixed.

        Returns the run-summary line for it. Filing is best effort: a GitHub
        outage must not stop the store queues.
        """
        key = f"{platform}-build:{build['id']}"
        marker = f"<!-- release-train:{key} -->"
        title, body = rejection_issue(platform, build, marker, streak)
        return self.track_issue(platform, key, title, body, state)

    def audit_observations(
        self, snapshot, state, *, store_ownership_blockers=None, stalls=(), blockers=()
    ):
        """Record store outcomes as deployments; returns run-summary lines."""
        notes = []
        self.active_issue_keys = set()
        acknowledged_items = current_acknowledgements(snapshot, state)
        for platform in APPLE_PLATFORMS:
            apple_data = snapshot.get(platform, {})
            open_rejections = sorted(
                open_beta_rejections(apple_data.get("builds", []), acknowledged_items, platform),
                key=lambda b: b["number"],
            )
            open_ids = [b["id"] for b in open_rejections]
            for build in apple_data.get("builds", []):
                if build["id"] in open_ids:
                    streak = open_ids.index(build["id"]) + 1
                    notes.append(self.track_rejection(platform, build, state, streak))
                if not build.get("sha"):
                    continue
                if build.get("valid") and build.get("internal_available"):
                    self.deploy(
                        f"{platform}-testflight-internal", build, "success", state, "available"
                    )
                if build.get("public") and build.get("external") in {
                    "READY_FOR_BETA_TESTING",
                    "IN_BETA_TESTING",
                }:
                    self.deploy(
                        f"{platform}-testflight-public", build, "success", state, "available"
                    )
                elif build.get("external") in {"BETA_REJECTED", "REJECTED"}:
                    acknowledged = f"{platform}-build:" + build["id"] in acknowledged_items
                    if acknowledged or build["id"] not in open_ids:
                        self.deploy(
                            f"{platform}-testflight-public",
                            build,
                            "inactive",
                            state,
                            "acknowledged" if acknowledged else "superseded",
                        )
                    else:
                        self.deploy(
                            f"{platform}-testflight-public", build, "failure", state, "rejected"
                        )
            for version in apple_data.get("versions", []):
                status = version["state"]
                acknowledged = version_ack_key(version, platform) in acknowledged_items
                if (
                    status in STORE_REJECTED
                    and not acknowledged
                    and getattr(self, "gh", None) is not None
                ):
                    key = version_ack_key(version, platform)
                    title, body = store_version_rejection_issue(
                        platform, version, f"<!-- release-train:{key} -->"
                    )
                    notes.append(self.track_issue(platform, key, title, body, state))
                matches = [
                    b for b in apple_data.get("builds", []) if b["id"] == version.get("build_id")
                ]
                if not matches or not matches[0].get("sha"):
                    continue
                if acknowledged and status in STORE_REJECTED:
                    self.deploy(
                        f"{platform}-app-store", matches[0], "inactive", state, "acknowledged"
                    )
                elif status in STORE_REJECTED:
                    self.deploy(f"{platform}-app-store", matches[0], "failure", state, "rejected")
                elif status in {"READY_FOR_SALE", "READY_FOR_DISTRIBUTION"}:
                    self.deploy(f"{platform}-app-store", matches[0], "success", state, "available")
                elif status not in {"PREPARE_FOR_SUBMISSION", "READY_FOR_REVIEW"}:
                    self.deploy(
                        f"{platform}-app-store",
                        matches[0],
                        "in_progress",
                        state,
                        "in review or pending availability",
                    )
        for track in ["internal", "production"]:
            for build in snapshot.get("android", {}).get(track, []):
                if build.get("sha"):
                    self.deploy("android-play-" + track, build, "success", state, "available")
        for release in snapshot.get("android", {}).get("releases", []):
            status = release["state"]
            if status == "PUBLISHED":
                continue
            published = {b["number"] for b in snapshot["android"].get(release["track"], [])}
            for build in release["builds"]:
                # A metadata review does not remove an already published binary.
                if not build.get("sha") or build["number"] in published:
                    continue
                self.deploy(
                    "android-play-" + release["track"], build,
                    "failure" if status == "NOT_APPROVED" else "in_progress",
                    state,
                    "rejected" if status == "NOT_APPROVED" else status.lower().replace("_", " "),
                )
        for key in state.get("acknowledged", []):
            operation = state.get("operations", {}).get(key)
            if (
                operation
                and operation.get("status") == "acknowledged"
                and operation["action"].get("build")
            ):
                action = operation["action"]
                action_platform = action.get("platform", "ios")
                # Paused platforms have an empty audit snapshot. Leave
                # previously saved acknowledgements for their next live tick.
                if snapshot.get(action_platform) == {}:
                    continue
                environment = {
                    "public-beta": f"{action_platform}-testflight-public",
                    "app-store": f"{action_platform}-app-store",
                    "play-production": "android-play-production",
                }.get(action["kind"])
                if environment:
                    self.deploy(
                        environment, action["build"], "inactive", state, "acknowledged"
                    )
        if getattr(self, "gh", None) is not None:
            for rejected in snapshot.get("android", {}).get("play_rejected", []):
                track = rejected["track"]
                builds = rejected.get("builds", [])
                nums = ",".join(
                    str(b["number"]) for b in sorted(builds, key=lambda item: item.get("number", 0))
                ) or "unknown"
                key = f"android-play-rejection:{track}:{nums}"
                title, body = play_rejection_issue(
                    track, builds, f"<!-- release-train:{key} -->"
                )
                notes.append(self.track_issue("android", key, title, body, state))
            for platform in ("ios", "macos", "android"):
                if not snapshot.get(platform):
                    continue
                failures = consecutive_build_failures(state, platform)
                if len(failures) >= 2:
                    first_failed_build = failures[-1]["key"]
                    key = f"build-streak:{first_failed_build}"
                    title, body = build_failure_streak_issue(
                        platform, failures, f"<!-- release-train:{key} -->"
                    )
                    notes.append(self.track_issue(platform, key, title, body, state))
            for scope, hold_key in state.get("holds", {}).items():
                owner = "android" if scope in SIGNING_KINDS else scope
                if not snapshot.get(owner):
                    continue
                key = f"hold:{hold_key}"
                title, body = queue_hold_issue(
                    scope, hold_key, state, f"<!-- release-train:{key} -->"
                )
                notes.append(self.track_issue(scope, key, title, body, state))
            for blocker in store_ownership_blockers or []:
                platform = blocker["platform"]
                if not snapshot.get(platform):
                    continue
                key = blocker["key"]
                describe = (
                    review_info_issue
                    if blocker.get("kind") == "review-info"
                    else store_ownership_issue
                )
                title, body = describe(
                    platform, blocker["reason"], f"<!-- release-train:{key} -->"
                )
                notes.append(self.track_issue(platform, key, title, body, state))
            for stall in stalls:
                notes.append(self.track_stall(stall, blockers, state))
            self.close_cleared_issues(snapshot, state)
        return notes

    def release_bundle(self, platform, source, snapshot, retained=None):
        from release_train.release_notes import (
            bundle_for_native,
            bundle_from_env,
            ensure_bundle,
        )

        if retained is not None:
            return bundle_from_env(
                {"RELEASE_NOTES_BUNDLE": json.dumps(retained)}, source, platform
            )
        return bundle_for_native(ensure_bundle(
            platform, source, snapshot.get(platform), env=self.env, ledger=self.ledger
        ))

    def refresh_store_authorization(self, platform):
        """Renew snapshot credentials after slow generation or artifact downloads."""
        try:
            if platform in APPLE_PLATFORMS and isinstance(self.apple, Apple):
                self.apple.headers["Authorization"] = "Bearer " + apple_token(self.env)
            elif platform == "android" and isinstance(self.play, Play):
                self.play.headers["Authorization"] = "Bearer " + play_token(
                    self.env["GOOGLE_PLAY_SERVICE_ACCOUNT_JSON"]
                )
        except (ProviderError, KeyError, ValueError, OSError):
            # Only token creation/refresh belongs to this safe-to-retry boundary.
            # Provider calls below must keep their conservative ambiguity guard.
            raise BeforeStoreMutationError(
                "Store authorization unavailable before any store mutation; retry remains enabled"
            ) from None

    def retry_artifact_record(self, action):
        from release_train.android_distribution import manifest_digest

        number = action["number"]
        try:
            record = self.ledger.read_json(f"artifacts/android/{number}.json")
            identity_path = f"artifacts/android-identities/{number}.json"
            paths = self.ledger.paths(refresh=True)
            identity = self.ledger.read_json(identity_path) if identity_path in paths else None
            receipt_path = f"uploads/android/{number}.json"
            manifest_path = f"artifacts/android-downloads/{number}.json"
            receipt = self.ledger.read_json(receipt_path) if receipt_path in paths else None
            manifest = self.ledger.read_json(manifest_path) if manifest_path in paths else None
        except LedgerError:
            raise BeforeStoreMutationError(
                f"Cannot read retained Android artifact {number}. Google Play was not contacted"
            ) from None
        for field in ANDROID_IDENTITY_FIELDS:
            if record.get(field) != action.get(field):
                raise BeforeStoreMutationError(
                    "Deferred AAB identity conflicts with build-recorded signed artifact"
                )
        if f"uploads/android/{number}.invalid.json" in paths or record.get("play_bundle_error"):
            raise BeforeStoreMutationError(f"Cannot publish rejected Android build {number}")
        if action.get("play_upload_skipped") and (
            record.get("play_upload_skipped") is not True or manifest is None
            or (action.get("skip_identity_required") and identity is None)
            or receipt is not None
        ):
            raise BeforeStoreMutationError("Cannot verify original Play skip decision for retained AAB")
        if action.get("play_upload_skipped") and manifest_digest(manifest) != action.get("manifest_sha256"):
            raise BeforeStoreMutationError("Scheduled APK manifest changed after Play retry selection")
        if action.get("status") == "deferred" or receipt is not None:
            if (receipt is None or receipt.get("status") != "deferred"
                    or any(receipt.get(k) != action.get(k) for k in ANDROID_IDENTITY_FIELDS)):
                raise BeforeStoreMutationError("Cannot verify original Android deferral receipt")
        if manifest is not None and any(
            manifest.get(k) != action.get(k) for k in ("number", "version", "sha", "build_id")
        ):
            raise BeforeStoreMutationError("Retained Android APK manifest conflicts with queued retry")
        if identity is not None:
            if identity.get("play_bundle_error"):
                raise BeforeStoreMutationError(f"Cannot publish rejected Android build {number}")
            if record.get("play_upload_skipped") is True and identity.get("play_upload_skipped") is not True:
                raise BeforeStoreMutationError("Cannot verify original Play skip decision for retained AAB")
            for field in ANDROID_IDENTITY_FIELDS:
                if field not in identity or identity[field] != action.get(field):
                    raise BeforeStoreMutationError(
                        "Deferred AAB identity conflicts with build-recorded identity"
                    )
        return record

    def prepared_bundle(self, action):
        from release_train.release_notes import bundle_from_env

        if action.get("release_notes") is None:
            raise ProviderError("Operation requires prepared source-bound release notes")
        source = action.get("build", action)["sha"]
        return bundle_from_env(
            {"RELEASE_NOTES_BUNDLE": json.dumps(action["release_notes"])},
            source, action["platform"],
        )

    def prepare_action(self, action, snapshot):
        """Finish fallible note preparation before journaling a store mutation."""
        from release_train.release_notes import bundle_for_native, notes_for

        if action["kind"] == "zapstore-catch-up":
            from release_train.setup import configure_build_credentials
            # Read again: the snapshot is the one this action was planned from.
            try:
                github = self.github_latest()
            except (ProviderError, LedgerError, KeyError, ValueError, TypeError):
                raise BeforeStoreMutationError("GitHub Latest could not be re-read before "
                                               "Zapstore catch-up") from None
            if not github.get("verified") or any(
                    github.get(k) != action.get(k)
                    for k in ("version", "sha", "arm64_sha256")):
                raise BeforeStoreMutationError("GitHub Latest changed before Zapstore catch-up")
            try:
                configure_build_credentials(self.cm, self.env["PROVENANCE_TOKEN"],
                                            self.env["PUBLIC_PEOPLE_LIST_POLICY"])
            except (ProviderError, KeyError, ValueError, TypeError):
                raise BeforeStoreMutationError("Zapstore catch-up could not be prepared") from None
            return

        if action["kind"] == "android-distribution":
            from release_train.android_distribution import (
                APPROVAL_GATES, manifest_digest, validate_downloads)
            from release_train.setup import configure_build_credentials
            try:
                build = action["build"]
                # The candidate's own gates, re-read this tick. Play review is not one.
                if not build.get("ci_verified") or not any(
                        all(b.get(k) == build.get(k) for k in
                            ("number", "version", "sha", "manifest_sha256"))
                        and b.get("ci_verified") and b.get("build_finished")
                        for b in snapshot.get("distribution", {}).get("downloads", [])):
                    raise ProviderError("Scheduled Android candidate gates are not verified")
                record = self.ledger.read_json(f"artifacts/android-downloads/{build['number']}.json")
                validate_downloads(record, build)
                if manifest_digest(record) != build.get("manifest_sha256"):
                    raise ProviderError("Original APK evidence differs from the planned release")
                configure_build_credentials(self.cm, self.env["PROVENANCE_TOKEN"],
                                            self.env["PUBLIC_PEOPLE_LIST_POLICY"])
                action["approval_epoch"] = snapshot["now"]
                approval = {"schema": 2, "number": build["number"], "version": build["version"],
                            "sha": build["sha"], "manifest_sha256": build["manifest_sha256"],
                            "observed_at": snapshot["now"], "gates": APPROVAL_GATES,
                            "ci_verified": True}
                path = (f"distributions/approvals/android/{build['number']}/"
                        f"{action['attempt']}-{action['approval_epoch']}.json")
                if not self.ledger.create_json(path, approval, f"Approve Android distribution {build['number']}"):
                    if self.ledger.read_json(path) != approval:
                        raise ProviderError("Existing Android approval evidence differs")
            except (ProviderError, LedgerError, KeyError, ValueError, TypeError):
                raise BeforeStoreMutationError("Android distribution could not be prepared") from None
            return

        if action["kind"] == "build":
            self.prepare_build(action, snapshot)
            return
        channel = {
            "public-beta": "testflight",
            "app-store": "app_store",
            "play-production": "google_play",
            "retry-android-upload": "google_play",
        }.get(action["kind"])
        if channel is None:
            return
        retained = action.get("release_notes")
        if action["kind"] == "retry-android-upload":
            record = self.retry_artifact_record(action)
            retained = record.get("release_notes")
        source = action.get("build", action)["sha"]
        action["release_notes"] = self.release_bundle(
            action["platform"], source, snapshot, retained
        )
        bundle = self.prepared_bundle(action)
        notes_for(bundle, channel)
        action["release_notes"] = bundle_for_native(bundle)

    def check_play_rejection(self, number):
        """Recheck the selected number after slow preparation and before store writes."""
        try:
            paths = self.ledger.paths(refresh=True)
            if f"uploads/android/{number}.invalid.json" in paths or has_bundle_error(self.ledger, paths, number):
                raise BeforeStoreMutationError(f"Cannot publish rejected Android build {number}")
        except LedgerError:
            raise BeforeStoreMutationError(
                f"Cannot verify Android build {number} before publication"
            ) from None

    def check_android_publisher(self, action):
        # Codemagic runs the publisher from the CI-verified candidate tag,
        # which can predate the coordinator while a rollout awaits CI.
        def require_publisher(pattern, capability):
            check = subprocess.run(
                ["git", "grep", "-G", "-q", "-e", pattern,
                 action["sha"], "--", "mobile/scripts/publish_play_bundle.py"],
                capture_output=True,
                check=False,
            )
            if check.returncode:
                raise ProviderError(
                    f"Waiting until the CI-verified Android candidate supports {capability}"
                )

        if action.get("skip_play_upload"):
            require_publisher('^PLAY_UPLOAD_SKIP_ENV = "SKIP_PLAY_UPLOAD"$',
                              "skipping Play uploads")
        # A direct build can later be offered to Play, even after rollback.
        require_publisher("^[[:space:]]*verify_flutter_libraries(payload)$",
                          "Flutter library validation")

    def prepare_build(self, action, snapshot):
        from release_train.setup import configure_build_credentials

        if action["platform"] == "android":
            self.check_android_publisher(action)

        # Generation is fallible and must finish before recording a native attempt.
        action["release_notes"] = self.release_bundle(
            action["platform"], action["sha"], snapshot
        )
        self.prepared_bundle(action)
        configure_build_credentials(self.cm, self.env["PROVENANCE_TOKEN"],
                                    self.env["PUBLIC_PEOPLE_LIST_POLICY"])

    def execute(self, action, state, snapshot, save_upload_intent=None):
        kind = action["kind"]
        platform = action["platform"]
        build = action.get("build")
        if kind == "zapstore-catch-up":
            # Signs the existing stable GitHub release; nothing is rebuilt.
            result = self.cm("POST", "/apps/" + CM_APP_ID + "/builds", {
                "workflow_id": "zapstore-publish", "branch": "main",
                "inputs": {"PUBLISH_TO_GITHUB": "YES", "RELEASE_CHANNEL": "PRODUCTION"},
                "environment": {"variables": {
                    "ZAPSTORE_CATCH_UP_VERSION": action["version"],
                    "ZAPSTORE_CATCH_UP_SHA": action["sha"],
                    "ZAPSTORE_CATCH_UP_ARM64_SHA256": action["arm64_sha256"]}},
                "labels": [f"release-zapstore:android:{action['version']}:{action['sha']}:{action['attempt']}"]})
            return {"build_id": result["data"]["id"]}
        if kind == "android-distribution":
            result = self.cm("POST", "/apps/" + CM_APP_ID + "/builds", {
                "workflow_id": "zapstore-publish", "branch": "main",
                "inputs": {"PUBLISH_TO_GITHUB": "YES", "RELEASE_CHANNEL": "PRODUCTION"},
                "environment": {"variables": {
                    "APPROVED_BUILD_NUMBER": str(build["number"]),
                    "APPROVED_VERSION": build["version"], "APPROVED_SOURCE_SHA": build["sha"],
                    "DISTRIBUTION_ATTEMPT": str(action["attempt"]),
                    "APPROVAL_OBSERVED_AT": str(action["approval_epoch"])}},
                "labels": [f"release-distribution:android:{build['number']}:{build['sha']}:{action['attempt']}"]})
            return {"build_id": result["data"]["id"]}
        if kind == "build":
            sha = action["sha"]
            bundle = self.prepared_bundle(action)
            tag = "release-candidate/" + sha
            try:
                existing = self.tags.call("GET", "/git/ref/tags/" + tag)
                if (
                    existing["object"]["type"] != "commit"
                    or existing["object"]["sha"] != sha
                ):
                    raise ProviderError(
                        "Candidate tag already targets different source"
                    )
            except NotFound:
                self.tags.call(
                    "POST", "/git/refs", {"ref": "refs/tags/" + tag, "sha": sha}
                )
            build_inputs = (
                {"DEFAULT_ENV": "PRODUCTION"}
                if platform == "macos"
                else {
                    "DEFAULT_ENV": "PRODUCTION",
                    "RELEASE_CHANNEL": "BETA",
                    "PUBLISH_TO_GITHUB": "NO",
                }
            )
            build_vars = {
                "RELEASE_EXPECTED_SHA": sha,
                "RELEASE_NOTES_BUNDLE": json.dumps(bundle, separators=(",", ":"), ensure_ascii=False),
                "RELEASE_TRAIN_SCHEDULED": "true",
                "RELEASE_TRAIN_RESERVATION_KEY": f"scheduled/{platform}/{sha}",
            }
            if platform == "android" and action.get("skip_play_upload"):
                build_vars["SKIP_PLAY_UPLOAD"] = "true"
            result = self.cm(
                "POST",
                "/apps/" + CM_APP_ID + "/builds",
                {
                    "workflow_id": WORKFLOWS[platform],
                    "tag": tag,
                    "inputs": build_inputs,
                    "environment": {
                        "variables": build_vars,
                    },
                    "labels": [f"release-train:{platform}:{sha}:{action['attempt']}"],
                },
            )
            return {"build_id": result["data"]["id"]}
        if kind == "attach-beta-groups":
            self.refresh_store_authorization(platform)
            self.apple.attach_groups(build)
            return {}
        if kind == "public-beta":
            from release_train.release_notes import notes_for

            bundle = self.prepared_bundle(action)
            notes = notes_for(bundle, "testflight")
            self.refresh_store_authorization(platform)
            self.apple.submit_beta(build, notes)
            self.deploy(f"{platform}-testflight-public", build, "in_progress", state)
            return {}
        if kind == "app-store":
            from release_train.release_notes import notes_for

            bundle = self.prepared_bundle(action)
            notes = notes_for(bundle, "app_store")
            self.refresh_store_authorization(platform)
            submit_kwargs = {"platform": platform} if platform != "ios" else {}
            identifier = self.apple.submit_store(
                build,
                snapshot[platform]["versions"],
                state.get("acknowledged", []),
                reviews=snapshot[platform].get("review_submissions", []),
                notes=notes,
                **submit_kwargs,
            )
            submissions_key = (
                "app_store_submissions"
                if platform == "ios"
                else f"{platform}_app_store_submissions"
            )
            state.setdefault(submissions_key, []).append(math.ceil(time.time()))
            consume_version_acknowledgements(state, {identifier}, platform)
            self.claim(build, "app-store" if platform == "ios" else "mac-app-store")
            self.deploy(f"{platform}-app-store", build, "in_progress", state)
            return {"store_id": identifier}
        if kind == "play-production":
            from release_train.release_notes import notes_for

            bundle = self.prepared_bundle(action)
            notes = notes_for(bundle, "google_play")
            self.refresh_store_authorization(platform)
            number = build["number"]
            self.check_play_rejection(number)
            self.play.promote(number, notes=notes)
            self.claim(build, "play-production")
            state["last_play_promotion"] = snapshot["now"]
            self.deploy("android-play-production", build, "in_progress", state)
            return {}
        if kind == "retry-android-upload":
            record = self.retry_artifact_record(action)
            bundle = self.prepared_bundle(action)
            try:
                workspace = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
            except OSError:
                raise BeforeStoreMutationError(
                    "Cannot prepare Android retry storage. Google Play was not contacted"
                ) from None
            with workspace as directory:
                path = Path(directory) / "original.aab"
                try:
                    self.download_retry_bundle(record, path)
                    # Validate and submit the same bytes. Once the upload
                    # intent is saved, no local file access should be needed.
                    payload = path.read_bytes()
                    verify_bundle(payload, record["digest"])
                except ProviderError:
                    if record.get("play_upload_skipped") is True:
                        raise BeforeStoreMutationError(
                            "Direct build AAB is unavailable or unverified; "
                            "Google Play was not contacted"
                        ) from None
                    raise
                except (
                    http.client.HTTPException, OSError, KeyError, TypeError,
                    AttributeError, IndexError, ValueError,
                ) as error:
                    # Incomplete build responses and local download failures
                    # happen before the upload intent or any Play request.
                    raise BeforeStoreMutationError(
                        f"Cannot retrieve retained Android bundle ({type(error).__name__}). "
                        "Google Play was not contacted"
                    ) from None
                # The ledger can change during the download. Check it again
                # before either a permanent rejection or an upload intent.
                try:
                    verify_flutter_libraries(payload)
                except InvalidAndroidBundleError:
                    self.retry_artifact_record(action)
                    raise
                from release_train.release_notes import notes_for

                notes = notes_for(bundle, "google_play")
                self.refresh_store_authorization(platform)
                self.retry_artifact_record(action)
                if save_upload_intent is not None:
                    try:
                        save_upload_intent(state)
                    except (ProviderError, LedgerError, OSError, KeyError, ValueError, TypeError):
                        raise UploadIntentSaveError(
                            "Cannot save Android upload intent. Google Play was not contacted"
                        ) from None
                self.play.upload(
                    payload, record["number"], record["digest"], notes=notes,
                )
            resolve_android_upload(state, record["number"])
            return {}
        raise ProviderError("Unknown release operation")

    def download_retry_bundle(self, record, path):
        try:
            provider = self.cm("GET", "/builds/" + record["build_id"])["data"]
        except NotFound:
            raise
        except ProviderError as error:
            if (error.diagnostic or {}).get("code") == 410:
                raise
            raise BeforeStoreMutationError(
                "Cannot retrieve Android build metadata. Google Play was not contacted"
            ) from None
        source = (provider.get("commit") or {}).get("hash")
        if not source:
            raise BeforeStoreMutationError(
                "Android build source is unavailable. Google Play was not contacted"
            )
        if source != record["sha"]:
            raise ProviderError("Deferred Codemagic source differs")
        matches = [
            a for a in provider["artifacts"] if a["name"] == record["artifact_name"]
        ]
        if len(matches) != 1:
            raise ProviderError(
                "Retained signed AAB is missing or ambiguous; do not rebuild spent identity"
            )
        artifact = matches[0]
        if artifact.get("short_lived_download_url"):
            self.download(artifact["short_lived_download_url"], path, authenticated=False)
        elif artifact.get("url"):
            self.download(artifact["url"], path)
        else:
            raise ProviderError(
                "Retained signed AAB has no downloadable artifact URL"
            )

    def claim(self, build, channel):
        self.ledger.create_json(
            claim_path(build["version"], channel),
            {
                "schema": 1,
                "version": build["version"],
                "channel": channel,
                "source_sha": build["sha"],
                "build_number": build["number"],
                "observed_at": datetime.now(UTC).isoformat(),
            },
            "Claim " + build["version"] + " " + channel,
        )

    def download(self, url, path, *, authenticated=True):
        validate_artifact_url(url, authenticated=authenticated)
        headers = {"x-auth-token": self.env["CODEMAGIC_API_TOKEN"]} if authenticated else {}
        req = urllib.request.Request(url, headers=headers)
        try:
            with (
                urllib.request.build_opener(ArtifactRedirect).open(
                    req, timeout=120
                ) as response,
                path.open("wb") as stream,
            ):
                shutil.copyfileobj(response, stream)
                # Fixed-size reads can return EOF without raising IncompleteRead.
                # Check for a short transfer before comparing the digest.
                length = response.headers.get("Content-Length")
                if length is not None and stream.tell() < int(length):
                    raise BeforeStoreMutationError(
                        "Android bundle download ended early. Google Play was not contacted"
                    )
        except urllib.error.HTTPError as error:
            # Keep the hold for a missing artifact. Transport failures reach
            # the caller's pre-upload handler and retry the original build.
            if error.code not in {404, 410}:
                raise
            raise ProviderError(
                "Retained signed artifact unavailable; queue stopped, never rebuild this identity"
            ) from None


def epoch(value):
    return int(datetime.fromisoformat(value).timestamp())


def diagnose_android_upload(runtime, number):
    """Store private Play validation evidence without changing release state."""
    if not re.fullmatch(r"[1-9][0-9]{0,9}", number) or int(number) > 2100000000:
        raise ProviderError("Diagnostic build number must be a positive Android version code")
    from release_train.release_notes import bundle_from_env, notes_for

    env = runtime.env
    record = runtime.ledger.read_json(f"uploads/android/{number}.json")
    if record.get("number") != int(number) or record.get("status") != "failed":
        raise ProviderError("Diagnostic requires the exact retained failed upload")
    if runtime.store.load().get("holds", {}).get("android") != f"android-upload:{number}":
        raise ProviderError("Diagnostic requires the exact Android upload hold")
    if any(build["platform"] == "android" and build["status"] in ACTIVE
           for build in runtime.list_builds()):
        raise ProviderError("Wait for active Android builds before opening a diagnostic edit")
    bundle = bundle_from_env({"RELEASE_NOTES_BUNDLE": json.dumps(record["release_notes"])},
                             record["sha"], "android")
    play = Play(play_token(env["GOOGLE_PLAY_SERVICE_ACCOUNT_JSON"]))
    report = play.diagnose_upload(notes=notes_for(bundle, "google_play"))
    path = f"diagnostics/android/{number}/{env['GITHUB_RUN_ID']}-{env['GITHUB_RUN_ATTEMPT']}.json"
    if not runtime.ledger.create_json(path, report | {"number": int(number), "sha": record["sha"]},
                                       f"Record Android upload diagnostic {number}"):
        raise ProviderError("Diagnostic report path already exists; inspect the retained report")
    # Provider messages may contain private metadata. Only the ledger gets them.
    print("Android upload diagnostic recorded privately at " + path)
    print("No binary upload, edit commit, release acknowledgement or build dispatch performed.")
    return 1 if any(report.get(key) for key in [
        "error", "cleanup_error", "release_state_errors"
    ]) else 0


def main(env=os.environ):
    expected = (
        env.get("GITHUB_REPOSITORY", "")
        + "/.github/workflows/release_train.yml@refs/heads/main"
    )
    if (
        env.get("GITHUB_REF") != "refs/heads/main"
        or env.get("GITHUB_EVENT_NAME") not in {"schedule", "workflow_dispatch"}
        or env.get("GITHUB_WORKFLOW_REF") != expected
    ):
        raise ProviderError(
            "Release coordinator requires trusted main schedule or dispatch"
        )
    source = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()
    if source != env.get("GITHUB_SHA") or source != env.get("GITHUB_WORKFLOW_SHA"):
        raise ProviderError("Coordinator source differs from trusted main workflow")
    levels = {
        "ios": env.get("RELEASE_TRAIN_IOS") or "off",
        "macos": env.get("RELEASE_TRAIN_MACOS") or "off",
        "android": env.get("RELEASE_TRAIN_ANDROID") or "off",
    }
    store_review_mode = (env.get("RELEASE_STORE_REVIEW_MODE") or "advisory").strip()
    if store_review_mode not in STORE_REVIEW_MODES:
        raise ProviderError(
            "Invalid RELEASE_STORE_REVIEW_MODE (expected advisory or strict)"
        )
    runtime = Runtime(env)
    if env.get("RELEASE_SETUP_ROOMS") == "true":
        from release_train.setup import configure_rooms

        if (env.get("GITHUB_EVENT_NAME") != "workflow_dispatch"
                or any(env.get(key) for key in ("RELEASE_ACKNOWLEDGE", "RELEASE_APPROVE_STORE_REVIEW",
                                                "RELEASE_DIAGNOSE_ANDROID_UPLOAD"))
                or any(env.get(key) == "true" for key in ("RELEASE_BOOTSTRAP", "RELEASE_SETUP_CODEMAGIC"))):
            raise ProviderError("Rooms setup requires a standalone manual dispatch")
        if env.get("RELEASE_DRY_RUN") != "false":
            print("Would configure the encrypted Rooms invite and relay in Codemagic.")
            return 0
        configure_rooms(runtime.cm, env.get("CONCORD_INVITE_URL", ""), env.get("CONCORD_RELAY_URL", ""))
        print("Verified both encrypted Rooms settings in Codemagic.")
        return 0
    if env.get("RELEASE_DIAGNOSE_ANDROID_UPLOAD"):
        if env.get("GITHUB_EVENT_NAME") != "workflow_dispatch" or any(
            env.get(name) for name in ["RELEASE_ACKNOWLEDGE"]
        ) or any(env.get(name) == "true" for name in ["RELEASE_SETUP_CODEMAGIC", "RELEASE_BOOTSTRAP"]):
            raise ProviderError("Upload diagnostics require a standalone manual dispatch")
        return diagnose_android_upload(runtime, env["RELEASE_DIAGNOSE_ANDROID_UPLOAD"])
    dry = env.get("RELEASE_DRY_RUN") == "true" or all(
        level in {"off", "dry-run"} for level in levels.values()
    )
    if (
        env.get("RELEASE_SETUP_CODEMAGIC") == "true"
        or env.get("RELEASE_BOOTSTRAP") == "true"
    ):
        from release_train.setup import (
            bootstrap_live,
            capacity_metadata,
            configure_codemagic,
        )

        messages = []
        if env.get("RELEASE_SETUP_CODEMAGIC") == "true":
            messages.append(
                "Would configure encrypted Codemagic allocator credential."
                if env.get("RELEASE_DRY_RUN") == "true"
                else configure_codemagic(runtime.cm, env["CODEMAGIC_API_TOKEN"])
            )
        if env.get("RELEASE_BOOTSTRAP") == "true":
            messages.append(
                bootstrap_live(runtime, env.get("RELEASE_DRY_RUN") == "true")
            )
        messages.append(json.dumps(capacity_metadata(runtime.cm), sort_keys=True))
        report = "\n\n".join(messages) + "\n"
        print(report)
        if env.get("GITHUB_STEP_SUMMARY"):
            Path(env["GITHUB_STEP_SUMMARY"]).write_text(report)
        return 0
    state = runtime.store.load()
    snapshot = runtime.snapshot(state, levels)
    # Reconciliation can replace a dispatch hold when a timed-out job appears.
    # In a mixed tick, retain passive track observations but keep Android
    # operation recovery and acknowledgements in the preview.
    android_preview = dry or levels["android"] in {"dry-run", "off"}
    planning_state = observe(snapshot, state)
    reconcile_operations(planning_state, snapshot)
    acknowledgement = env.get("RELEASE_ACKNOWLEDGE", "")
    acknowledgement_note = None
    scopes = ("android", *SIGNING_KINDS)
    saved = {state.get("holds", {}).get(p) for p in scopes}
    projected = {planning_state.get("holds", {}).get(p) for p in scopes}
    target = acknowledgement.removesuffix(VERIFIED_UPLOAD_SUFFIX)
    operation = planning_state.get("operations", {}).get(target, {})
    completed = operation.get("status") == "done"
    recovered_upload = target == state.get("holds", {}).get(CATCH_UP)
    action = operation.get("action", {})
    if (target and target == acknowledgement and action.get("platform") == "android"
            and target not in saved and target not in projected):
        # An acknowledgement belongs to one hold, regardless of which
        # operation status replaced it while the dispatch was queued.
        acknowledgement_note = "The requested Android hold already recovered or changed. No acknowledgement saved."
        acknowledgement = ""
    elif target and target in saved - projected and (target == acknowledgement or recovered_upload):
        # The visible hold can change without the original failure resolving.
        # Never transfer an acknowledgement to the replacement hold.
        if completed:
            acknowledgement_note = (
                "The requested hold already recovered in the Android preview. Saved state is unchanged."
                if android_preview else "The requested Android hold already recovered."
            )
        elif recovered_upload and target != acknowledgement:
            status = planning_state.get("operations", {}).get(target, {}).get("job_status", "unknown")
            acknowledgement_note = f"Zapstore job status is {status}. Upload confirmation not applied."
        elif target.startswith("android-upload:"):
            acknowledgement_note = (
                "No acknowledgement saved. Resolve the current hold and "
                "acknowledge the upload hold after dispatch recovery if it returns."
            )
        else:
            acknowledgement_note = "No acknowledgement saved. Check the current Android hold."
        acknowledgement = ""
    if levels["android"] == "off" and acknowledgement and (
        target in saved or target in projected or acknowledgement.startswith("android-upload:")
        or acknowledgement.endswith(VERIFIED_UPLOAD_SUFFIX)
    ):
        acknowledgement_note = "Android is off. No Android acknowledgement saved."
        acknowledgement = ""
    if acknowledgement.startswith("android-upload:") and (
        acknowledgement != state.get("holds", {}).get("android")
        or acknowledgement != planning_state.get("holds", {}).get("android")
    ):
        # A preview can discover a ledger-only rejection later in the tick.
        # Do not acknowledge a hold before a live tick has recorded it.
        acknowledgement_note = (
            "Android acknowledgement not applied. Run an active Android tick to "
            "observe the hold, then check its exact key before acknowledging."
        )
        acknowledgement = ""
    if not android_preview:
        state = planning_state
    else:
        # A build leaving internal interrupts its six-hour test period.
        # A global dry run never saves this state.
        state = observe(snapshot, state)
        reconcile_operations(state, snapshot, apple_only=True)
        if acknowledgement:
            if acknowledgement in projected or acknowledgement.endswith(VERIFIED_UPLOAD_SUFFIX):
                acknowledgement_note = "Android acknowledgement is preview-only. Saved state is unchanged."
            else:
                acknowledge(state, acknowledgement, snapshot, apple_only=True)
    confirmation_error = None
    if acknowledgement:
        try:
            acknowledge(planning_state, acknowledgement, snapshot)
        except ProviderError as error:
            if not acknowledgement.endswith(VERIFIED_UPLOAD_SUFFIX):
                raise
            # Confirmation checks fail before changing the hold. Preserve it
            # and report the failure without aborting independent releases.
            confirmation_error = str(error)
    # Repair claims after an accepted store mutation, including manual releases.
    projected_ios = ()
    if dry:
        # A live run would record manual iOS submissions before planning builds.
        ios = snapshot.get("ios", {})
        if levels["ios"] not in {"off", "dry-run"} and not ios.get("error"):
            projected_ios = _submitted_apple_versions(ios)
    else:
        for platform in ["ios", "macos", "android"]:
            data = snapshot.get(platform, {})
            if levels[platform] in {"off", "dry-run"} or data.get("error"):
                continue
            if platform in APPLE_PLATFORMS:
                reconcile(
                    platform,
                    ledger=runtime.ledger,
                    store_versions=_submitted_apple_versions(data),
                    now=datetime.now(UTC),
                )
            else:
                reconcile(
                    "android",
                    ledger=runtime.ledger,
                    store_version_codes=[
                        b["number"] for b in data.get("production", [])
                    ],
                    now=datetime.now(UTC),
                )
    repair_errors, backfill_errors = [], []
    android_active = not dry and levels["android"] in {"build", "production"}
    if levels["android"] != "off":
        for number in planning_state.get("invalid_android_uploads", []):
            # Backfill the terminal disposition for older states, even if
            # someone already acknowledged the upload hold.
            exclude_android_upload(planning_state, number)
            # Repair an interrupted ledger write before a direct build can
            # temporarily replace the upload hold with its own dispatch hold.
            if android_active:
                # Legacy acknowledgements release the hold, but the ledger
                # must still remember the rejection across a state restore.
                acknowledged = f"android-upload:{number}" in planning_state.get("acknowledged", [])
                record_invalid_android_upload(
                    runtime.ledger, planning_state, number,
                    backfill_errors if acknowledged else repair_errors,
                )
    if levels["android"] != "off" and not repair_errors:
        try:
            interrupted = reconcile_android_uploads(planning_state, snapshot, runtime.ledger)
            if android_active:
                for number in interrupted:
                    acknowledged = f"android-upload:{number}" in planning_state.get("acknowledged", [])
                    record_invalid_android_upload(
                        runtime.ledger, planning_state, number,
                        backfill_errors if acknowledged else repair_errors,
                    )
        except LedgerError as error:
            repair_errors.append(f"android: {error}" if str(error).startswith("could not verify uploads/android/")
                                 else "android: could not verify the upload ledger")
        except ProviderError:
            repair_errors.append("android: multiple deferred artifacts require operator reconciliation")
    if repair_errors:
        snapshot = snapshot | {"android_upload_errors": repair_errors}
    if android_preview:
        snapshot = snapshot | {"android_preview": True}
    # An older green source cannot displace a retained Play candidate.
    # The retry validates the original bytes independently of that source.
    if (levels["android"] in {"production", "dry-run"} and snapshot.get("candidate")
            and snapshot.get("distribution", {}).get("play_upload_candidates")):
        try:
            runtime.check_android_publisher({"sha": snapshot["candidate"]})
        except ProviderError:
            snapshot = snapshot | {"android_publisher_unavailable": True}
    plan = plan_tick(snapshot, planning_state, levels)
    if confirmation_error:
        plan["errors"].append(f"android: {confirmation_error}")
    elif acknowledgement_note:
        plan["reasons"].append(acknowledgement_note)
    plan["errors"].extend(backfill_errors)
    screen_android_build_preview(plan, runtime, dry)
    store_review_approval = (
        env.get("RELEASE_APPROVE_STORE_REVIEW", "")
        if env.get("GITHUB_EVENT_NAME") == "workflow_dispatch" else ""
    )
    confirmations = screen_store_review(
        plan, snapshot, store_review_approval, dry=dry,
        confirmed=state.get("store_review_confirmations", {}),
        mode=store_review_mode,
    )
    screen_build_versions(plan, snapshot, runtime.ledger, projected_ios=projected_ios)
    rejection_notes = []
    if not dry:
        if confirmations:
            state.setdefault("store_review_confirmations", {}).update(confirmations)
        runtime.store.save(state)
        audit_snapshot = dict(snapshot)
        for platform in ["ios", "macos", "android"]:
            if levels[platform] in {"off", "dry-run"}:
                audit_snapshot[platform] = {}
        rejection_notes = runtime.audit_observations(
            audit_snapshot,
            state,
            store_ownership_blockers=plan.get("store_ownership_blockers"),
            stalls=find_stalls(snapshot, state, levels),
            blockers=[*plan["errors"], *plan["reasons"]],
        )
        runtime.store.save(state)
        execute_plan(plan, state, snapshot, runtime.store, runtime)
    draft_messages = publish_release_drafts(snapshot, env, levels, dry_run=dry)
    social_messages = publish_social_announcements(
        snapshot, env, levels, ledger=runtime.ledger, dry_run=dry
    )
    summary = [
        "Release train " + ("dry run" if dry else "tick"),
        *plan["reasons"],
        *rejection_notes,
        *plan["errors"],
        *draft_messages,
        *social_messages,
    ]
    summary += [a["platform"] + ": " + a["kind"] for a in plan["actions"]]
    summary += [
        "Would " + a["platform"] + ": " + a["kind"] for a in plan.get("proposed", [])
    ]
    summary += [
        operation["error"]
        for operation in state.get("operations", {}).values()
        if operation.get("status") == "ambiguous" and operation.get("error")
    ]
    summary += [
        "Queue held: " + p + " (" + key + ")"
        for p, key in state.get("holds", {}).items()
    ]
    summary += [
        "Lowering a level stops new submissions; accepted store reviews still need console action to stop release."
    ]
    text = "\n\n".join(summary) + "\n"
    print(text)
    if env.get("GITHUB_STEP_SUMMARY"):
        Path(env["GITHUB_STEP_SUMMARY"]).write_text(text)
    active_holds = any(
        levels.get("android" if p in SIGNING_KINDS else p) not in {"off", "dry-run"}
        for p in state.get("holds", {})
    )
    return 1 if plan["errors"] or active_holds else 0
