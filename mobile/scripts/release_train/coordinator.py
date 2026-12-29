"""Deterministic release policy. Provider reads and writes live in runner.py.

Timestamps are UTC epoch seconds. Absence of evidence never grants eligibility.
"""

from __future__ import annotations

import copy
import math

from release_train.versions import parse_version

HOUR = 3600
DAY = 24 * HOUR
TESTFLIGHT_INTERVAL = 12 * HOUR
TESTFLIGHT_DAILY_LIMIT = 2
PRODUCTION_INTERVAL = 2 * DAY
# How long a person has to finish an App Store listing before the train sends it.
LISTING_GRACE = DAY
PLAY_PUBLICATION_VERSION = 1
ACTIVE = {
    "initializing",
    "queued",
    "waiting",
    "preparing",
    "fetching",
    "testing",
    "building",
    "publishing",
    "finishing",
}
BETA_WAITING = {"WAITING_FOR_BETA_REVIEW", "IN_BETA_REVIEW"}
BETA_REJECTED = {"BETA_REJECTED", "REJECTED"}
# Apple has cleared the build for external testers.
BETA_PASSED = {"BETA_APPROVED", "READY_FOR_BETA_TESTING", "IN_BETA_TESTING"}
BETA_STATES = (
    BETA_WAITING
    | BETA_REJECTED
    | {
        "PROCESSING",
        "READY_FOR_BETA_TESTING",
        "READY_FOR_BETA_SUBMISSION",
        "IN_BETA_TESTING",
        "EXPIRED",
        "MISSING_EXPORT_COMPLIANCE",
        "INVALID_BINARY",
        "NOT_APPLICABLE",
        "BETA_APPROVED",
        "IN_EXPORT_COMPLIANCE_REVIEW",
        "PROCESSING_EXCEPTION",
    }
)
STORE_WAITING = {
    "WAITING_FOR_REVIEW",
    "IN_REVIEW",
    "ACCEPTED",
    "PENDING_DEVELOPER_RELEASE",
    "PENDING_APPLE_RELEASE",
    "PROCESSING_FOR_DISTRIBUTION",
    "WAITING_FOR_EXPORT_COMPLIANCE",
}
STORE_REJECTED = {
    "REJECTED",
    "METADATA_REJECTED",
    "INVALID_BINARY",
    "DEVELOPER_REJECTED",
}
STORE_STATES = (
    STORE_WAITING
    | STORE_REJECTED
    | {
        "PREPARE_FOR_SUBMISSION",
        "READY_FOR_REVIEW",
        "READY_FOR_SALE",
        "READY_FOR_DISTRIBUTION",
        "REMOVED_FROM_SALE",
        "DEVELOPER_REMOVED_FROM_SALE",
        "REPLACED_WITH_NEW_VERSION",
    }
)
APPLE_PLATFORMS = ("ios", "macos")
LEVELS = {
    "ios": ["off", "dry-run", "build", "testflight", "app-store"],
    "macos": ["off", "dry-run", "build", "testflight", "app-store"],
    "android": ["off", "dry-run", "build", "production"],
}


def version_ack_key(version, platform="ios"):
    return platform + "-version:" + version["id"] + ":" + version["version"]


def unresolved_review_is_acknowledged(review, versions, acknowledged, platform="ios"):
    items = review.get("items", [])
    if len(items) != 1:
        return False
    item = items[0]
    if item.get("state") not in {"REJECTED", "READY_FOR_REVIEW"}:
        return False
    matching = [v for v in versions if v["id"] == item.get("version_id")]
    return len(matching) == 1 and (
        version_ack_key(matching[0], platform) in acknowledged
        or (
            item.get("state") == "READY_FOR_REVIEW"
            and matching[0]["state"] in {"PREPARE_FOR_SUBMISSION", "READY_FOR_REVIEW"}
        )
    )


def resolve_store_submission_target(
    build, versions, reviews, acknowledged, platform="ios"
):
    """Validate editable version and unfinished review ownership for `build`.

    Returns ``(editable_version_or_none, existing_review_or_none, block_reason_or_none)``.
    Shared by ``plan_tick()`` and ``Apple.submit_store()`` so any App Store Connect
    ownership or reconciliation blocker stops during planning instead of throwing
    ``BeforeStoreMutationError`` on every tick.

    A ``READY_FOR_REVIEW`` version was prepared, or edited after a rejection, but
    never sent. A newer build of the same or a later version takes it over;
    `plan_tick` first gives a person `LISTING_GRACE` to finish it.
    """
    editable = [
        v
        for v in versions
        if v["state"] == "PREPARE_FOR_SUBMISSION"
        or (
            v["state"] == "READY_FOR_REVIEW"
            and parse_version(v["version"]) <= parse_version(build["version"])
            and (
                v.get("build_id") in {None, build["id"]}
                or (v.get("build_number") or math.inf) < build["number"]
            )
        )
        or (
            v["state"] in STORE_REJECTED
            and version_ack_key(v, platform) in acknowledged
        )
    ]
    if len(editable) > 1:
        return (
            None,
            None,
            "Multiple editable App Store versions; reconcile in console",
        )
    reviews = reviews or []
    unresolved = [
        r for r in reviews if r["attributes"]["state"] == "UNRESOLVED_ISSUES"
    ]
    if len(unresolved) > 1 or any(
        not unresolved_review_is_acknowledged(r, versions, acknowledged, platform)
        for r in unresolved
    ):
        return (
            None,
            None,
            "Resolve unrelated or unacknowledged review items in App Store Connect before resubmitting",
        )
    existing_review = unresolved[0] if unresolved else None
    if existing_review and (
        not editable
        or existing_review["items"][0].get("version_id") != editable[0]["id"]
    ):
        return (
            None,
            None,
            "Rejected review ownership does not match the editable App Store version",
        )
    drafts = [r for r in reviews if r["attributes"]["state"] == "READY_FOR_REVIEW"]
    if len(drafts) + len(unresolved) > 1:
        return (
            None,
            None,
            "Multiple unfinished App Store submissions; reconcile their ownership in console",
        )
    if drafts:
        draft = drafts[0]
        items = draft.get("items")
        if (
            items is None
            or len(items) > 1
            or (
                items
                and (
                    not editable
                    or items[0].get("version_id") != editable[0]["id"]
                    or items[0].get("state") != "READY_FOR_REVIEW"
                )
            )
        ):
            return (
                None,
                None,
                "Unrelated draft review items require App Store Connect reconciliation",
            )
        existing_review = draft
    return (editable[0] if editable else None, existing_review, None)


def listing_key(version):
    """Identify a listing by version and build, so changing either restarts its grace period."""
    return f"{version['id']}:{version['version']}:{version.get('build_id')}"


def store_ownership_issue_key(platform, versions, reviews):
    """Return a stable dedup key for an Apple submission ownership blocker.

    Keyed on the stuck review submission or editable version IDs rather than
    the moving candidate build so repeated ticks track one GitHub issue.
    """
    unfinished_ids = sorted(
        r["id"]
        for r in (reviews or [])
        if r.get("attributes", {}).get("state")
        in {"UNRESOLVED_ISSUES", "READY_FOR_REVIEW"}
        and r.get("id")
    )
    if unfinished_ids:
        return f"{platform}-review-ownership:{','.join(unfinished_ids)}"
    editable_ids = sorted(
        v["id"]
        for v in (versions or [])
        if v.get("state") in {"PREPARE_FOR_SUBMISSION", "READY_FOR_REVIEW"} | STORE_REJECTED
        and v.get("id")
    )
    if editable_ids:
        return f"{platform}-review-ownership:versions:{','.join(editable_ids)}"
    return f"{platform}-review-ownership"


def current_acknowledgements(snapshot, state):
    acknowledged = set(state.get("acknowledged", []))
    latest = {}
    for event in state.get("acknowledgement_events", []):
        latest[event["item"]] = max(latest.get(event["item"], 0), event["observed_at"])
    for platform in APPLE_PLATFORMS:
        versions = {v["id"]: v for v in snapshot.get(platform, {}).get("versions", [])}
        for review in snapshot.get(platform, {}).get("review_submissions", []):
            submitted = review["attributes"].get("submittedDate") or 0
            for item in review.get("items", []):
                version = versions.get(item.get("version_id"))
                if version is not None:
                    key = version_ack_key(version, platform)
                    if submitted >= latest.get(key, 0):
                        acknowledged.discard(key)
    return acknowledged


def open_beta_rejections(builds, ack, platform):
    """Beta-review rejections that still need a fix.

    A rejection stops holding once a person acknowledges it or Apple passes a
    newer build of the same platform for external testing: that approval is
    the evidence the cause is gone. Its source stays out of review until
    someone acknowledges it (`rejected_sources` in `plan_tick`). Build numbers
    increase monotonically per platform, as the public-beta checks assume.
    """
    passed = [b["number"] for b in builds if b.get("external") in BETA_PASSED]
    return [
        b
        for b in builds
        if b.get("external") in BETA_REJECTED
        and platform + "-build:" + b["id"] not in ack
        and not any(number > b["number"] for number in passed)
    ]


def consume_version_acknowledgements(state, version_ids, platform="ios"):
    prefixes = tuple(platform + "-version:" + identifier + ":" for identifier in version_ids)
    if prefixes:
        state["acknowledged"] = [
            key for key in state.get("acknowledged", []) if not key.startswith(prefixes)
        ]


def affects_app(path):
    if (
        path.endswith(".md")
        or "/test/" in path
        or "/tests/" in path
        or "/integration_test/" in path
    ):
        return False
    return path == "codemagic.yaml" or (
        path.startswith("mobile/") and not path.startswith("mobile/docs/")
    )


def observe(snapshot, previous):
    """Reconcile first observations, preserving completed continuous exposure only."""
    state = copy.deepcopy(previous)
    for platform in APPLE_PLATFORMS:
        consume_version_acknowledgements(
            state,
            {
                v["id"]
                for v in snapshot.get(platform, {}).get("versions", [])
                if v["state"]
                in STORE_WAITING | {"READY_FOR_SALE", "READY_FOR_DISTRIBUTION"}
            },
            platform,
        )
        apple = snapshot.get(platform) or {}
        if "versions" in apple and not apple.get("error"):
            clocks = state.pop("listings_ready_since", {})
            seen = clocks.pop(platform, {})
            ready = {
                listing_key(v): seen.get(listing_key(v), snapshot["now"])
                for v in apple["versions"]
                if v["state"] == "READY_FOR_REVIEW"
            }
            if ready:
                clocks[platform] = ready
            if clocks:
                state["listings_ready_since"] = clocks
    android = snapshot.get("android", {})
    if not android.get("lifecycle_complete"):
        return state
    now = android.get("observed_at", snapshot["now"])

    publication = state.get("play_publication", {})
    if publication.get("version") != PLAY_PUBLICATION_VERSION:
        publication = {
            "version": PLAY_PUBLICATION_VERSION,
            "internal_periods": {},
            "highest_production_build": 0,
        }
        state["play_publication"] = publication

    internal = android.get("internal", [])
    offered = {str(b["number"]) for b in internal}
    periods = publication["internal_periods"]
    for number, period in periods.items():
        if number not in offered and not period.get("completed"):
            period["interrupted"] = True
    for b in internal:
        number = str(b["number"])
        if number not in periods or periods[number].get("interrupted"):
            periods[number] = {"since": now, "completed": False}
        period = periods[number]
        if now - period["since"] >= 6 * HOUR:
            period["completed"] = True
    highest = max((b["number"] for b in android.get("production", [])), default=0)
    if highest > publication["highest_production_build"]:
        publication["highest_production_build"] = highest
        state["last_play_promotion"] = max(now, state.get("last_play_promotion", 0))
    return state


def last_operation_started(state, kind, platform=None):
    """Accepted writes may precede provider visibility or a saved success clock."""
    return max(
        (
            o.get("started_at", 0)
            for o in state.get("operations", {}).values()
            if o["action"]["kind"] == kind
            and (platform is None or o["action"].get("platform", "ios") == platform)
        ),
        default=0,
    )


def is_production_build(platform, build):
    return platform != "macos" or build.get("default_env") == "PRODUCTION"


def is_public_beta_release(action):
    return action["kind"] == "public-beta" or (
        action["kind"] == "attach-beta-groups"
        and not action["build"].get("public")
    )


def last_public_beta_release(state, platform="ios"):
    """Completion or recovery observation bounds the actual public attachment."""
    return max(
        (
            max(
                o.get("cadence_at", 0),
                o.get("started_at", 0) if is_public_beta_release(o["action"]) else 0,
            )
            for o in state.get("operations", {}).values()
            if o["action"].get("platform", "ios") == platform
        ),
        default=0,
    )


def consecutive_build_failures(state, platform):
    """Return the unbroken streak of newest terminal failed builds for `platform`."""
    failed_states = {"failed", "canceled", "timeout", "skipped"}
    attempts = state.get("attempts", {}).get(platform, {})
    build_ops = [
        (key, operation)
        for key, operation in state.get("operations", {}).items()
        if operation["action"]["kind"] == "build"
        and operation["action"].get("platform") == platform
    ]
    build_ops.sort(
        key=lambda entry: (
            entry[1].get("started_at", 0),
            entry[1]["action"].get("attempt", 0),
        ),
        reverse=True,
    )
    streak = []
    for key, operation in build_ops:
        action = operation["action"]
        sha = action.get("sha")
        if not sha:
            continue
        status = operation.get("build_status")
        build_id = operation.get("build_id")
        if status is None:
            # Older journals recorded status only for the latest attempt of a SHA.
            record = attempts.get(sha, {})
            attempt = action.get("attempt")
            if attempt == record.get("count") or (
                build_id and build_id == record.get("build_id")
            ):
                status = record.get("status")
                build_id = build_id or record.get("build_id")
            elif (
                build_id and attempt is not None and attempt < record.get("count", 0)
                and record.get("status") in failed_states
            ):
                # A later failed retry implies this earlier build did not succeed.
                status = "failed"
        if status == "finished":
            break
        if status in failed_states:
            streak.append(
                {"key": key, "sha": sha, "status": status, "build_id": build_id}
            )
    return streak


def _format_wait(seconds):
    minutes = max(1, (int(seconds) + 59) // 60)
    hours, rem = divmod(minutes, 60)
    if hours and rem:
        return f"{hours}h {rem}m"
    if hours:
        return f"{hours}h"
    return f"{rem}m"


def _build_skip_reasons(
    *,
    platform,
    candidate,
    ci_passed,
    changed,
    active,
    already_built,
    can_replace,
    last_started,
    interval,
    now,
    attempt,
):
    why = []
    if not candidate or not ci_passed:
        why.append("no CI-verified candidate on main")
    elif not changed:
        why.append("no app-affecting changes since last build")
    if active:
        why.append("active build in progress")
    if already_built:
        why.append("candidate already built")
    if not can_replace:
        why.append("internal soak or pending Play release")
    remaining = interval - (now - last_started)
    if remaining > 0:
        why.append(f"cadence wait ({_format_wait(remaining)} remaining)")
    status = attempt.get("status")
    count = attempt.get("count", 0)
    if status in {"starting", "active"}:
        why.append(f"attempt {count} in progress")
    elif status == "finished":
        if "candidate already built" not in why:
            why.append("candidate build already finished")
    elif count >= 2:
        why.append(f"attempt limit reached ({count}/2)")
    return why or ["build checks not met"]


def _has_testflight_budget(dates, last_release, now, *, exclude_submission=None):
    """Check rolling 2/day and 12h spacing, optionally excluding one build's own submission."""
    effective_dates = list(dates)
    if exclude_submission is not None and exclude_submission in effective_dates:
        effective_dates.remove(exclude_submission)
    return (
        len([d for d in effective_dates if now - d < DAY]) < TESTFLIGHT_DAILY_LIMIT
        and now - max(max(effective_dates, default=0), last_release) >= TESTFLIGHT_INTERVAL
    )


def plan_tick(snapshot, state, levels):
    actions = []
    reasons = []
    errors = []
    proposed = []
    store_ownership_blockers = []
    dry_platforms = {p for p, level in levels.items() if level == "dry-run"}
    now = snapshot["now"]
    ack = current_acknowledgements(snapshot, state)
    publication = state.get("play_publication", {})
    periods = (
        publication.get("internal_periods", {})
        if publication.get("version") == PLAY_PUBLICATION_VERSION
        else {}
    )

    def action(kind, platform, **values):
        (proposed if platform in dry_platforms else actions).append(
            dict(kind=kind, platform=platform, **values)
        )

    for platform in ["ios", "macos", "android"]:
        level = levels.get(platform, "off")
        if level not in LEVELS[platform]:
            errors.append(f"{platform}: unknown release level")
            continue
        if level == "dry-run":
            level = LEVELS[platform][-1]
        if level == "off":
            reasons.append(f"{platform}: {level}")
            continue
        if platform == "android" and snapshot.get("android_upload_errors"):
            # Hold native builds and Play operations. Independently verified
            # APKs still go through plan_distribution below.
            errors.extend(snapshot["android_upload_errors"])
            continue
        data = snapshot.get(platform, {})
        active = any(
            b.get("platform") == platform and b.get("status") in ACTIVE
            for b in snapshot.get("cm", [])
        )
        candidate = snapshot.get("candidate")
        attempt = state.get("attempts", {}).get(platform, {}).get(candidate, {})
        failures = consecutive_build_failures(state, platform)
        if len(failures) >= 2:
            latest = failures[0]
            build_ref = latest.get("build_id") or "unknown"
            errors.append(
                f"{platform}: {len(failures)} consecutive scheduled builds failed "
                f"(latest build {build_ref} for {latest['sha'][:12]})"
            )
        elif len(failures) == 1:
            latest = failures[0]
            build_ref = latest.get("build_id") or "unknown"
            reasons.append(
                f"{platform}: latest scheduled build failed "
                f"(build {build_ref} for {latest['sha'][:12]})"
            )

        play_hold = state.get("holds", {}).get(platform)
        if (
            platform == "android"
            and isinstance(play_hold, str)
            and play_hold.startswith("android-recording:")
        ):
            errors.append("android: waiting for the current release train to record the rejection")
            continue
        play_upload_hold = (
            platform == "android"
            and level == "production"
            and isinstance(play_hold, str)
            and play_hold.startswith("android-upload:")
        )
        play_rejected_only = (
            platform == "android"
            and level == "production"
            and bool(data.get("play_rejected"))
            and bool(data.get("lifecycle_complete"))
        )
        play_upload_hold_only = play_upload_hold and not data.get("error")
        if data.get("error"):
            errors.append(f"{platform}: " + data["error"])
            if not play_rejected_only:
                continue
        if play_hold:
            if platform == "android" and (platform in dry_platforms or snapshot.get("android_preview")):
                errors.append(
                    f"android: projected queue hold {play_hold}. Run the current train with "
                    "dry_run off, Android enabled and acknowledge empty to confirm the saved hold."
                )
            else:
                errors.append(
                    f"{platform}: acknowledge {play_hold} after resolving the provider failure"
                )
            if not play_upload_hold:
                continue
        if play_rejected_only or play_upload_hold_only:
            # Google Play is blocked, so never upload to or promote on Play.
            # Keep building fresh direct-distribution candidates on a 12-hour
            # cadence so GitHub Releases and Zapstore stay current.
            retained_shas = {
                b.get("sha")
                for b in snapshot.get("distribution", {}).get("downloads", [])
                if b.get("build_finished")
            }
            last_started = state.get("last_build_started", {}).get("android", 0)
            already_built = bool(candidate and candidate in retained_shas)
            if (
                candidate
                and snapshot.get("ci_passed")
                and snapshot.get("changes", {}).get("android")
                and not active
                and not already_built
                and now - last_started >= TESTFLIGHT_INTERVAL
                and attempt.get("status") not in {"starting", "finished", "active"}
                and attempt.get("count", 0) < 2
            ):
                action(
                    "build",
                    "android",
                    sha=candidate,
                    attempt=attempt.get("count", 0) + 1,
                    skip_play_upload=True,
                )
                reasons.append("android: skipping Google Play upload while Play is blocked")
            else:
                why = _build_skip_reasons(
                    platform="android",
                    candidate=candidate,
                    ci_passed=bool(snapshot.get("ci_passed")),
                    changed=bool(snapshot.get("changes", {}).get("android")),
                    active=active,
                    already_built=already_built,
                    can_replace=True,
                    last_started=last_started,
                    interval=TESTFLIGHT_INTERVAL,
                    now=now,
                    attempt=attempt,
                )
                reasons.append(
                    "android: no direct-distribution build (" + "; ".join(why) + ")"
                )
            continue
        # Unknown provider states hold this platform, including its builds.
        if platform in APPLE_PLATFORMS and (
            any(b.get("external") not in BETA_STATES for b in data.get("builds", []))
            or any(v.get("state") not in STORE_STATES for v in data.get("versions", []))
        ):
            errors.append(f"{platform}: unknown Apple state; inspect App Store Connect")
            continue
        interval = TESTFLIGHT_INTERVAL if platform in APPLE_PLATFORMS else 4 * HOUR
        can_replace = not (platform == "android" and data.get("internal_pending"))
        if not can_replace:
            reasons.append(
                "android: preserve the pending Google Play internal release (draft or review)"
            )
        if platform == "android":
            for b in data.get("internal", []):
                period = periods.get(str(b["number"]), {})
                if not period.get("completed"):
                    can_replace = False
        last_started = state.get("last_build_started", {}).get(platform, 0)
        already_built = any(
            b.get("sha") == candidate and is_production_build(platform, b)
            for b in data.get("builds" if platform in APPLE_PLATFORMS else "internal", [])
        )
        can_build = (
            candidate
            and snapshot.get("ci_passed")
            and snapshot.get("changes", {}).get(platform)
            and not active
            and not already_built
            and can_replace
            and now - last_started >= interval
            and attempt.get("status") != "starting"
            and attempt.get("count", 0) < 2
            and attempt.get("status") not in {"finished", "active"}
        )
        if platform == "android":
            retry_upload = state.get("deferred_android")
            if (not retry_upload and (not can_build or snapshot.get("android_publisher_unavailable"))
                    and level == "production" and data.get("lifecycle_complete")):
                observed_builds = data.get("internal", []) + data.get("production", [])
                observed_builds += [
                    b for release in data.get("releases", []) for b in release["builds"]
                ]
                # A rejected upload is terminal for older runners, but it
                # cannot supersede a valid build that has yet to reach Play.
                invalid_uploads = set(state.get("invalid_android_uploads", []))
                uploaded = set(state.get("resolved_android_uploads", [])) - invalid_uploads
                uploaded.update(b["number"] for b in observed_builds)
                highest_uploaded = max(uploaded, default=0)
                retry_upload = max(
                    (b for b in snapshot.get("distribution", {}).get("play_upload_candidates", [])
                     if b["number"] > highest_uploaded and b["number"] not in invalid_uploads),
                    key=lambda b: b["number"],
                    default=None,
                )
                floor = retry_upload["number"] if retry_upload else highest_uploaded
                for number in snapshot.get("distribution", {}).get("unreadable_play", []):
                    if number > floor and number not in invalid_uploads:
                        errors.append(f"android: could not verify Play retry evidence for build {number}")
            if retry_upload:
                if can_replace and not active:
                    action("retry-android-upload", platform, **retry_upload)
                continue
        if can_build:
            action(
                "build", platform, sha=candidate, attempt=attempt.get("count", 0) + 1
            )
        if not any(
            a["kind"] == "build" and a["platform"] == platform
            for a in actions + proposed
        ):
            why = _build_skip_reasons(
                platform=platform,
                candidate=candidate,
                ci_passed=bool(snapshot.get("ci_passed")),
                changed=bool(snapshot.get("changes", {}).get(platform)),
                active=active,
                already_built=already_built,
                can_replace=can_replace,
                last_started=last_started,
                interval=interval,
                now=now,
                attempt=attempt,
            )
            reasons.append(f"{platform}: no new build (" + "; ".join(why) + ")")
        if platform in APPLE_PLATFORMS and level in {"testflight", "app-store"}:
            builds = data.get("builds", [])
            dates = data.get("submissions", [])
            last_public = last_public_beta_release(state, platform)
            budget = _has_testflight_budget(dates, last_public, now)
            budget_used_for_public_attachment = False
            operations = [
                o
                for o in state.get("operations", {}).values()
                if o["action"].get("platform", "ios") == platform
            ]
            known_beta_ids = {
                o["action"]["build"]["id"]
                for o in operations
                if o["action"]["kind"] == "public-beta"
            }
            completed_attachment_ids = {
                o["action"]["build"]["id"]
                for o in operations
                if o["action"]["kind"] == "attach-beta-groups" and o["status"] == "done"
            }
            partial_waiting_builds = []
            for b in builds:
                if (
                    b.get("valid")
                    and b.get("ci_verified")
                    and is_production_build(platform, b)
                    and not b.get("public_complete", b.get("public"))
                    and b["id"] not in completed_attachment_ids
                    and (b.get("groups") or b["id"] in known_beta_ids)
                    and b.get("external") in BETA_WAITING | BETA_PASSED
                ):
                    # Completing an already-public build's missing audiences is
                    # resumable; its first public attachment consumes a release.
                    # A manual partial external submission (e.g. friends-of-rabble)
                    # carries its own betaAppReviewSubmission timestamp, which
                    # must not block completing this same build's remaining groups
                    # once prior public releases clear the 12h/2-per-day budget.
                    can_complete_first_public = not budget_used_for_public_attachment and (
                        budget
                        or (
                            bool(b.get("groups"))
                            and b.get("submitted_at") is not None
                            and _has_testflight_budget(
                                dates,
                                last_public,
                                now,
                                exclude_submission=b["submitted_at"],
                            )
                        )
                    )
                    if b.get("public") or can_complete_first_public:
                        action("attach-beta-groups", platform, build=b)
                        if not b.get("public"):
                            budget = False
                            budget_used_for_public_attachment = True
                    else:
                        partial_waiting_builds.append(b)
            if not budget and not budget_used_for_public_attachment:
                reasons.append(
                    f"{platform} public: wait twelve hours; at most two releases per rolling day"
                )
            for b in sorted(partial_waiting_builds, key=lambda item: item["number"]):
                reasons.append(
                    f"{platform} public: {b.get('version', '?')} ({b['number']}) is in "
                    f"{b.get('external')} with partial external groups "
                    f"({len(b.get('groups', []))} attached); waiting on cadence to attach the rest"
                )
            open_rejections = open_beta_rejections(builds, ack, platform)
            for b in open_rejections:
                reasons.append(
                    f"{platform} public: beta review rejected {b.get('version', '?')} ({b['number']}). "
                    f"Builds up to it wait until Apple passes a newer {platform} build "
                    f"or someone acknowledges {platform}-build:{b['id']}"
                    + ("" if b.get("sha") else
                       "; its source commit is unknown, so rebuilds of it cannot be held back")
                )
            rejected = bool(open_rejections)
            # Only a build from new source can carry a fix, so an open rejection
            # still lets the next such build go to beta review. Source Apple has
            # rejected is not resubmitted, to beta or App Store review, even
            # after a newer build passes, until a person acknowledges every
            # beta rejection of it.
            rejected_sources = {}
            for b in builds:
                if (
                    b.get("external") in BETA_REJECTED
                    and b.get("sha")
                    and platform + "-build:" + b["id"] not in ack
                ):
                    rejected_sources.setdefault(b["sha"], []).append(b)
            rejected_shas = set(rejected_sources)
            for sha, rejected_builds in rejected_sources.items():
                if any(
                    b.get("sha") == sha and b.get("external") not in BETA_REJECTED
                    for b in builds
                ):
                    keys = [
                        f"{platform}-build:{rejected['id']}"
                        for rejected in sorted(
                            rejected_builds, key=lambda build: build["number"]
                        )
                    ]
                    reasons.append(
                        f"{platform}: builds from {sha} stay out of beta and App Store "
                        f"review until someone acknowledges {' and '.join(keys)}"
                    )
            newest_rejected = max((b["number"] for b in open_rejections), default=0)
            waiting = any(b.get("external") in BETA_WAITING for b in builds)
            newest_public = max(
                (b["number"] for b in builds if b.get("public")), default=0
            )
            candidates = [
                b
                for b in builds
                if b.get("valid")
                and b.get("ci_verified")
                and is_production_build(platform, b)
                and not b.get("public")
                and b["id"] not in completed_attachment_ids
                and b["number"] > newest_public
                and b["number"] > newest_rejected
                and b.get("sha") not in rejected_shas
                and b.get("external")
                in {
                    "BETA_APPROVED",
                    "READY_FOR_BETA_SUBMISSION",
                    "READY_FOR_BETA_TESTING",
                    "IN_BETA_TESTING",
                }
            ]
            if not data.get("group_valid"):
                errors.append(
                    f"{platform}: configured public group must remain external with its public link"
                )
            elif candidates and waiting:
                waiting_labels = [
                    f"{b.get('version', '?')} ({b['number']})"
                    for b in sorted(builds, key=lambda b: b["number"])
                    if b.get("external") in BETA_WAITING
                ]
                reasons.append(
                    f"{platform} public: waiting on Apple beta review for {', '.join(waiting_labels)}"
                )
            elif (
                candidates
                and not waiting
                and data.get("beta_review_info") is False
                and max(candidates, key=lambda b: b["number"])["external"]
                == "READY_FOR_BETA_SUBMISSION"
            ):
                reason = (
                    "TestFlight review details are missing the demo sign-in or review notes, "
                    "so a reviewer could not check the build"
                )
                reasons.append(f"{platform} public: {reason}; add them in App Store Connect")
                store_ownership_blockers.append(
                    {
                        "platform": platform,
                        # One setting covers every platform's TestFlight builds.
                        "key": "apple-review-info",
                        "kind": "review-info",
                        "reason": reason,
                    }
                )
            elif candidates and not waiting and budget:
                action(
                    "public-beta",
                    platform,
                    build=max(candidates, key=lambda b: b["number"]),
                )
            if level == "app-store":
                versions = data.get("versions", [])
                blocked = any(
                    v["state"] in STORE_WAITING
                    or (v["state"] in STORE_REJECTED and version_ack_key(v, platform) not in ack)
                    for v in versions
                )
                for version in versions:
                    if (
                        version["state"] in STORE_REJECTED
                        and version_ack_key(version, platform) not in ack
                    ):
                        hold = f"{platform} app-store: rejection hold for {version['version']}"
                        item = f"{platform}-version:{version['id']}"
                        if version["state"] in {"REJECTED", "METADATA_REJECTED"}:
                            reasons.append(
                                f"{hold}. Verify the fix and reply to App Review before "
                                f"acknowledging {item}. "
                                "[App Review reply template](https://github.com/divinevideo/divine-mobile/blob/main/mobile/docs/APPLE_REVIEW_RESPONSE.md#replying-to-a-rejection)"
                            )
                        else:
                            reasons.append(f"{hold}; resolve the issue then acknowledge {item}")
                reviews = data.get("review_submissions", [])
                blocked = blocked or any(
                    r["attributes"]["state"]
                    in {
                        "WAITING_FOR_REVIEW",
                        "IN_REVIEW",
                        "CANCELING",
                        "COMPLETING",
                    }
                    for r in reviews
                )
                blocked = blocked or any(
                    r["attributes"]["state"] == "UNRESOLVED_ISSUES"
                    and not unresolved_review_is_acknowledged(r, versions, ack, platform)
                    for r in reviews
                )
                if rejected:
                    reasons.append(
                        f"{platform} app-store: held until every beta rejection above is "
                        f"acknowledged or superseded by a newer {platform} build that Apple passes"
                    )
                # A replacement build can carry a later marketing version
                # than its listing. Never submit it or an older build again,
                # even when an earlier operation was acknowledged for retry.
                live_ids = {
                    v["build_id"] for v in versions
                    if v["state"] in {"READY_FOR_SALE", "READY_FOR_DISTRIBUTION"}
                    and v.get("build_id")
                }
                live_number = max(
                    (b["number"] for b in builds if b["id"] in live_ids), default=0
                )
                resumable = {
                    o["action"]["build"]["number"]
                    for o in state.get("operations", {}).values()
                    if o.get("status") == "acknowledged"
                    and o["action"]["kind"] == "app-store"
                    and o["action"].get("platform", "ios") == platform
                    and o["action"]["build"]["number"] > live_number
                }
                submitted = [
                    r["attributes"]["submittedDate"]
                    for r in reviews
                    if r["attributes"].get("submittedDate")
                ]
                submitted += [
                    v["submitted_at"] for v in versions if v.get("submitted_at")
                ]
                submissions_key = (
                    "app_store_submissions"
                    if platform == "ios"
                    else f"{platform}_app_store_submissions"
                )
                submitted += state.get(submissions_key, [])
                submitted.append(last_operation_started(state, "app-store", platform))
                highest = max(
                    (
                        parse_version(v["version"])
                        for v in versions
                        if v["state"]
                        not in {"PREPARE_FOR_SUBMISSION", "READY_FOR_REVIEW"}
                    ),
                    default=parse_version("0.0.0"),
                )
                eligible = [
                    b
                    for b in builds
                    if not (
                        platform == "ios"
                        and b.get("version") == "1.0.30"
                        and str(b.get("number")) == "916"
                    )
                    and b["number"] > live_number
                    and b.get("valid")
                    and b.get("ci_verified")
                    and is_production_build(platform, b)
                    and b.get("external") not in BETA_REJECTED
                    and b.get("sha") not in rejected_shas
                    and (
                        parse_version(b["version"]) > highest
                        or b["number"] in resumable
                    )
                ]
                if resumable:
                    eligible = [b for b in eligible if b["number"] in resumable]
                store_budget = now - max(submitted, default=0) >= PRODUCTION_INTERVAL
                if not store_budget:
                    reasons.append(
                        f"{platform} app-store: wait 48 hours after the last submission"
                    )
                selected = max(eligible, key=lambda b: b["number"], default=None)
                # A build older than an open beta rejection is never the one sent.
                if not blocked and selected and selected["number"] > newest_rejected:
                    listing, _, ownership_blocker = resolve_store_submission_target(
                        selected, versions, reviews, ack, platform
                    )
                    if ownership_blocker:
                        reason = (
                            f"{platform} app-store: {ownership_blocker}"
                            if "console" in ownership_blocker.lower()
                            or "app store connect" in ownership_blocker.lower()
                            else f"{platform} app-store: {ownership_blocker}; reconcile in App Store Connect"
                        )
                        reasons.append(reason)
                        store_ownership_blockers.append(
                            {
                                "platform": platform,
                                "key": store_ownership_issue_key(
                                    platform, versions, reviews
                                ),
                                "reason": ownership_blocker,
                            }
                        )
                    elif (
                        listing
                        and listing["state"] == "READY_FOR_REVIEW"
                        and listing.get("build_id") != selected["id"]
                        and now
                        - state.get("listings_ready_since", {})
                        .get(platform, {})
                        .get(listing_key(listing), now)
                        < LISTING_GRACE
                    ):
                        reasons.append(
                            f"{platform} app-store: {listing['version']} was prepared in App Store "
                            "Connect but not sent. The train replaces it with the newest build "
                            "24 hours after its version or build last changed"
                        )
                    elif store_budget and not rejected:
                        action(
                            "app-store",
                            platform,
                            build=selected,
                        )
        if platform == "android" and level == "production":
            if data.get("production_pending"):
                reasons.append("android: preserve pending Google Play production review/publication")
                continue
            if data.get("managed_publishing") is not False:
                errors.append(
                    "android: managed publishing is enabled or unknown; publish approved changes in Play Console or verify the setting"
                )
                continue
            highest = max(
                (parse_version(b["version"]) for b in data.get("production", [])),
                default=parse_version("0.0.0"),
            )
            eligible = [
                b
                for b in data.get("internal", [])
                if b.get("ci_verified")
                and not b.get("play_bundle_rejected")
                and b["number"] not in state.get("invalid_android_uploads", [])
                and periods.get(str(b["number"]), {}).get("completed")
                and parse_version(b["version"]) > highest
            ]
            play_budget = (
                now
                - max(
                    state.get("last_play_promotion", 0),
                    last_operation_started(state, "play-production", "android"),
                )
                >= PRODUCTION_INTERVAL
            )
            if not play_budget:
                reasons.append(
                    "android production: wait 48 hours after the last promotion or observed publication"
                )
            if eligible and play_budget:
                selected = max(eligible, key=lambda b: b["number"])
                if selected.get("play_bundle_unreadable"):
                    errors.append(f"android: could not verify Play promotion for build {selected['number']}")
                else:
                    action("play-production", platform, build=selected)
    from release_train.android_distribution import plan_distribution
    distribution = plan_distribution(snapshot, state, levels)
    actions.extend(distribution["actions"])
    proposed.extend(distribution["proposed"])
    reasons.extend(distribution["reasons"])
    errors.extend(distribution["errors"])
    result = {
        "actions": actions,
        "proposed": proposed,
        "reasons": reasons,
        "errors": errors,
    }
    if store_ownership_blockers:
        result["store_ownership_blockers"] = store_ownership_blockers
    return result
