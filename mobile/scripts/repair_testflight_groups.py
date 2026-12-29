#!/usr/bin/env python3
"""Attach missing external TestFlight groups to an already-submitted build.

Dry-run by default (reads only). Pass --apply to attach missing groups via the
App Store Connect API without re-creating a Beta App Review submission.

Why this exists: once a build enters WAITING_FOR_BETA_REVIEW (for example after
adding one external group manually), the App Store Connect iOS app's "What to
Test" submit flow can fail with a generic Validation Error when adding more
groups. Calling POST /v1/betaGroups/{id}/relationships/builds directly attaches
the remaining external groups cleanly and verifies the live state afterward.

Credentials come from APP_STORE_CONNECT_ISSUER_ID and APP_STORE_CONNECT_KEY_ID,
plus APP_STORE_CONNECT_PRIVATE_KEY or
~/.appstoreconnect/private_keys/AuthKey_<key id>.p8. Never prints credentials,
sign-in details, or contacts.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.parse
from pathlib import Path

from release_train.providers import APP_ID, Apple, ProviderError, apple_token
from release_train.runner import DEFAULT_GROUPS

PLATFORMS = {"ios": "IOS", "macos": "MAC_OS"}
REPAIRABLE_STATES = {
    "WAITING_FOR_BETA_REVIEW",
    "IN_BETA_REVIEW",
    "BETA_APPROVED",
    "READY_FOR_BETA_TESTING",
    "IN_BETA_TESTING",
}


def _related(resource, name, included):
    link = resource.get("relationships", {}).get(name, {}).get("data")
    return included.get((link["type"], link["id"])) if link else None


def _related_many(resource, name, included):
    links = resource.get("relationships", {}).get(name, {}).get("data") or []
    return [
        included[(link["type"], link["id"])]
        for link in links
        if (link["type"], link["id"]) in included
    ]


def _configured_group_ids(env):
    raw = env.get("TESTFLIGHT_GROUP_IDS", "").strip()
    if not raw:
        return list(DEFAULT_GROUPS)
    parsed = json.loads(raw)
    if not isinstance(parsed, list) or not parsed or not all(isinstance(x, str) and x for x in parsed):
        raise ProviderError("TESTFLIGHT_GROUP_IDS must be a non-empty JSON list of group IDs")
    return parsed


def _load_target_groups(apple, target_ids):
    """Verify every target group exists and is external (never internal)."""
    groups = {}
    for gid in target_ids:
        data = apple.call("GET", f"/betaGroups/{gid}")["data"]
        attrs = data.get("attributes") or {}
        if attrs.get("isInternalGroup") is not False:
            raise ProviderError(
                f"Refusing to attach internal or non-external TestFlight group {gid}"
            )
        groups[gid] = attrs.get("name") or gid
    return groups


def _fetch_build(apple, platform, build_number=None, target_ids=()):
    """Find the target build (explicit build number or newest partially-attached repairable build)."""
    params = {
        "filter[app]": APP_ID,
        "filter[preReleaseVersion.platform]": PLATFORMS[platform],
        "include": "preReleaseVersion,buildBetaDetail,betaGroups",
        "sort": "-uploadedDate",
        "limit": 20,
    }
    if build_number is not None:
        params["filter[version]"] = str(build_number)
    page = apple.call("GET", "/builds?" + urllib.parse.urlencode(params))
    related = {(r["type"], r["id"]): r for r in page.get("included", [])}
    builds = []
    for item in page.get("data", []):
        pre = _related(item, "preReleaseVersion", related) or {}
        detail = _related(item, "buildBetaDetail", related) or {}
        attached = {
            g["id"] for g in _related_many(item, "betaGroups", related)
        }
        builds.append({
            "id": item["id"],
            "number": str(item.get("attributes", {}).get("version", "")),
            "version": (pre.get("attributes") or {}).get("version", "?"),
            "processing": (item.get("attributes") or {}).get("processingState"),
            "expired": bool((item.get("attributes") or {}).get("expired")),
            "beta_detail_id": detail.get("id"),
            "external": (detail.get("attributes") or {}).get("externalBuildState"),
            "auto_notify": (detail.get("attributes") or {}).get("autoNotifyEnabled"),
            "attached_groups": attached,
        })
    if build_number is not None:
        if not builds:
            raise ProviderError(f"No {platform} build {build_number} found in App Store Connect")
        return builds[0]
    target_set = set(target_ids)
    for b in builds:
        if (
            b["processing"] == "VALID"
            and not b["expired"]
            and b["external"] in REPAIRABLE_STATES
            and not target_set.issubset(b["attached_groups"])
        ):
            return b
    for b in builds:
        if (
            b["processing"] == "VALID"
            and not b["expired"]
            and b["external"] in REPAIRABLE_STATES
        ):
            return b
    raise ProviderError(
        f"No repairable {platform} TestFlight build found in states {', '.join(sorted(REPAIRABLE_STATES))}"
    )


def repair_groups(apple, *, platform="ios", build_number=None, apply=False, target_ids=None):
    """Inspect and optionally attach missing external TestFlight groups.

    Never posts to /betaAppReviewSubmissions and refuses to touch unsubmitted,
    rejected, expired, or invalid builds.
    """
    if platform not in PLATFORMS:
        raise ProviderError(f"Unsupported platform: {platform}")
    target_ids = list(target_ids or DEFAULT_GROUPS)
    target_groups = _load_target_groups(apple, target_ids)
    build = _fetch_build(apple, platform, build_number=build_number, target_ids=target_ids)
    label = f"{platform} {build['version']} ({build['number']})"

    if build["expired"] or build["processing"] != "VALID":
        raise ProviderError(
            f"{label} is not a valid active build (processing={build['processing']}, expired={build['expired']})"
        )
    if build["external"] not in REPAIRABLE_STATES:
        raise ProviderError(
            f"{label} is in state {build['external']}; only already-submitted or approved "
            f"builds ({', '.join(sorted(REPAIRABLE_STATES))}) can be repaired without creating a new review submission"
        )

    attached_names = [
        target_groups[gid] for gid in target_ids if gid in build["attached_groups"]
    ]
    missing_ids = [gid for gid in target_ids if gid not in build["attached_groups"]]
    missing_names = [target_groups[gid] for gid in missing_ids]
    needs_auto_notify = build["auto_notify"] is False and bool(build["beta_detail_id"])

    lines = [
        f"Build: {label} ({build['external']})",
        f"Attached external groups ({len(attached_names)}/{len(target_ids)}): {', '.join(attached_names) or 'none'}",
        f"Missing external groups ({len(missing_names)}): {', '.join(missing_names) or 'none'}",
    ]
    if not missing_ids and not needs_auto_notify:
        lines.append("Already attached to all configured external groups with auto-notify enabled; nothing to change.")
        return lines

    if not apply:
        if missing_names:
            lines.append(f"Dry run: would attach {', '.join(missing_names)} via /betaGroups/{{id}}/relationships/builds.")
        if needs_auto_notify:
            lines.append("Dry run: would enable autoNotifyEnabled on buildBetaDetails.")
        lines.append("Re-run with --apply to execute these updates.")
        return lines

    if needs_auto_notify:
        apple.call(
            "PATCH",
            f"/buildBetaDetails/{build['beta_detail_id']}",
            apple.resource("buildBetaDetails", build["beta_detail_id"], {"autoNotifyEnabled": True}),
        )
        lines.append("Enabled autoNotifyEnabled on buildBetaDetails.")

    apple.groups = list(target_ids)
    apple.attach_groups({"id": build["id"], "groups": sorted(build["attached_groups"])})
    lines.append(f"Attached {len(missing_ids)} missing external group(s): {', '.join(missing_names)}.")

    # Verify post-write state directly against App Store Connect.
    verified = _fetch_build(apple, platform, build_number=build["number"], target_ids=target_ids)
    still_missing = [target_groups[gid] for gid in target_ids if gid not in verified["attached_groups"]]
    if still_missing:
        raise ProviderError(
            f"Post-write verification failed for {label}; still missing: {', '.join(still_missing)}"
        )
    if needs_auto_notify and verified["auto_notify"] is not True:
        raise ProviderError(
            f"Post-write verification failed for {label}; autoNotifyEnabled is still {verified['auto_notify']}"
        )
    lines.append(f"Verified live: {label} is attached to all {len(target_ids)} external groups.")
    return lines


def _load_apple_credentials(env):
    settings = {
        name: env.get(name, "")
        for name in (
            "APP_STORE_CONNECT_ISSUER_ID",
            "APP_STORE_CONNECT_KEY_ID",
            "APP_STORE_CONNECT_PRIVATE_KEY",
        )
    }
    key_id = settings["APP_STORE_CONNECT_KEY_ID"]
    if not key_id or not settings["APP_STORE_CONNECT_ISSUER_ID"]:
        raise ValueError("Set APP_STORE_CONNECT_ISSUER_ID and APP_STORE_CONNECT_KEY_ID.")
    if not settings["APP_STORE_CONNECT_PRIVATE_KEY"]:
        path = Path.home() / ".appstoreconnect/private_keys" / f"AuthKey_{key_id}.p8"
        if not path.is_file():
            raise ValueError(f"No private key at {path}.")
        settings["APP_STORE_CONNECT_PRIVATE_KEY"] = path.read_text()
    return settings


def main(argv=None, env=os.environ):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--platform", choices=sorted(PLATFORMS), default="ios")
    parser.add_argument("--build", dest="build_number", help="Specific build number (e.g. 1114)")
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Attach missing external groups in App Store Connect (default is dry-run)",
    )
    args = parser.parse_args(argv)
    try:
        settings = _load_apple_credentials(env)
    except ValueError as error:
        print(str(error), file=sys.stderr)
        return 2
    try:
        target_ids = _configured_group_ids(env)
        apple = Apple(apple_token(settings), group=target_ids[0])
        apple.groups = target_ids
        for line in repair_groups(
            apple,
            platform=args.platform,
            build_number=args.build_number,
            apply=args.apply,
            target_ids=target_ids,
        ):
            print(line)
    except (ProviderError, ValueError) as error:
        print(f"TestFlight group repair failed: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
