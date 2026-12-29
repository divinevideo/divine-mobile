#!/usr/bin/env python3
"""Attach missing external TestFlight groups to an already-submitted build.

Dry-run by default (reads only). Pass --build NUMBER --apply to attach missing groups via the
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


def _relationship_ids(resource, name):
    links = resource.get("relationships", {}).get(name, {}).get("data") or []
    return {link["id"] for link in links if isinstance(link, dict) and link.get("id")}


def _validate_group_ids(group_ids):
    if (
        not isinstance(group_ids, list)
        or not group_ids
        or any(not isinstance(x, str) or not x for x in group_ids)
    ):
        raise ProviderError("Target TestFlight group IDs must be a non-empty list of strings")
    if len(set(group_ids)) != len(group_ids):
        raise ProviderError("Target TestFlight group IDs must not contain duplicates")
    return list(group_ids)


def _configured_group_ids(env):
    raw = env.get("TESTFLIGHT_GROUP_IDS", "").strip()
    if not raw:
        return list(DEFAULT_GROUPS)
    try:
        parsed = json.loads(raw)
    except ValueError as error:
        raise ProviderError("TESTFLIGHT_GROUP_IDS must be valid JSON") from error
    return _validate_group_ids(parsed)


def _load_target_groups(apple, target_ids):
    """Verify every target group belongs to APP_ID and is external (never internal)."""
    app_groups = {
        group["id"]: group.get("attributes") or {}
        for group in apple.pages(f"/apps/{APP_ID}/betaGroups?limit=200")
    }
    groups = {}
    for gid in target_ids:
        if gid not in app_groups:
            raise ProviderError(
                f"Configured TestFlight group {gid} was not found for app {APP_ID}"
            )
        attrs = app_groups[gid]
        if attrs.get("isInternalGroup") is not False:
            raise ProviderError(
                f"Refusing to attach internal or non-external TestFlight group {gid}"
            )
        groups[gid] = attrs.get("name") or gid
    return groups


def _fetch_group_memberships(apple, target_ids):
    """Authoritative paginated lookup of build IDs in each target beta group."""
    return {
        gid: {
            item["id"]
            for item in apple.pages(f"/betaGroups/{gid}/relationships/builds?limit=200")
        }
        for gid in target_ids
    }


def _attached_from_memberships(build_id, memberships):
    return {gid for gid, build_ids in memberships.items() if build_id in build_ids}


def _normalize_build(item, related, *, attached_groups=None):
    pre = _related(item, "preReleaseVersion", related) or {}
    detail = _related(item, "buildBetaDetail", related) or {}
    attached = (
        set(attached_groups)
        if attached_groups is not None
        else _relationship_ids(item, "betaGroups")
    )
    return {
        "id": item["id"],
        "number": str(item.get("attributes", {}).get("version", "")),
        "version": (pre.get("attributes") or {}).get("version", "?"),
        "processing": (item.get("attributes") or {}).get("processingState"),
        "expired": bool((item.get("attributes") or {}).get("expired")),
        "beta_detail_id": detail.get("id"),
        "external": (detail.get("attributes") or {}).get("externalBuildState"),
        "auto_notify": (detail.get("attributes") or {}).get("autoNotifyEnabled"),
        "attached_groups": attached,
    }


def _fetch_build_by_id(apple, build_id, target_ids):
    """Fetch one exact build resource and its authoritative attached target groups."""
    query = urllib.parse.urlencode({"include": "preReleaseVersion,buildBetaDetail"})
    page = apple.call("GET", f"/builds/{build_id}?" + query)
    item = page.get("data")
    if not isinstance(item, dict) or item.get("id") != build_id:
        raise ProviderError(f"Could not verify build {build_id} in App Store Connect")
    related = {(r["type"], r["id"]): r for r in page.get("included", [])}
    memberships = _fetch_group_memberships(apple, target_ids)
    return _normalize_build(
        item,
        related,
        attached_groups=_attached_from_memberships(build_id, memberships),
    )


def _fetch_build(apple, platform, build_number=None, marketing_version=None, target_ids=()):
    """Find a unique numbered build or preview the newest eligible build."""
    params = {
        "filter[app]": APP_ID,
        "filter[preReleaseVersion.platform]": PLATFORMS[platform],
        "include": "preReleaseVersion,buildBetaDetail",
        "sort": "-uploadedDate",
        "limit": 20,
    }
    if build_number is not None:
        params["filter[version]"] = str(build_number)
    if marketing_version is not None:
        params["filter[preReleaseVersion.version]"] = str(marketing_version)
    page = apple.call("GET", "/builds?" + urllib.parse.urlencode(params))
    related = {(r["type"], r["id"]): r for r in page.get("included", [])}
    builds = [_normalize_build(item, related) for item in page.get("data", [])]
    if build_number is not None:
        if not builds:
            raise ProviderError(f"No {platform} build {build_number} found in App Store Connect")
        if len(builds) > 1:
            matches = ", ".join(
                f"{b['version']} ({b['number']}) [{b['id']}]" for b in builds
            )
            raise ProviderError(
                f"Multiple {platform} builds match build number {build_number}: {matches}. "
                "Pass --version to disambiguate."
            )
        selected = builds[0]
        if (
            selected["number"] != str(build_number)
            or (marketing_version is not None and selected["version"] != marketing_version)
            or (page.get("links") or {}).get("next")
        ):
            raise ProviderError(f"Expected a unique {platform} build matching the requested version and number")
    else:
        # A complete newest build ends the search. Do not walk back to an
        # earlier release just because it has fewer groups.
        selected = next((
            b for b in builds
            if b["processing"] == "VALID"
            and not b["expired"]
            and b["external"] in REPAIRABLE_STATES
        ), None)
        if selected is None:
            raise ProviderError(f"No repairable {platform} TestFlight build found")
    memberships = _fetch_group_memberships(apple, target_ids)
    selected["attached_groups"] = _attached_from_memberships(selected["id"], memberships)
    return selected


def repair_groups(
    apple,
    *,
    platform="ios",
    build_number=None,
    marketing_version=None,
    apply=False,
    target_ids=None,
):
    """Inspect and optionally attach missing external TestFlight groups.

    Never posts to /betaAppReviewSubmissions and refuses to touch unsubmitted,
    rejected, expired, or invalid builds.
    """
    if platform not in PLATFORMS:
        raise ProviderError(f"Unsupported platform: {platform}")
    if apply and not build_number:
        raise ProviderError("--apply requires --build NUMBER from the preview")
    target_ids = _validate_group_ids(
        list(DEFAULT_GROUPS) if target_ids is None else list(target_ids)
    )
    target_groups = _load_target_groups(apple, target_ids)
    build = _fetch_build(
        apple,
        platform,
        build_number=build_number,
        marketing_version=marketing_version,
        target_ids=target_ids,
    )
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
    if not attached_names:
        raise ProviderError(
            f"{label} has no configured external group. Refusing first distribution."
        )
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
        version = f" --version {build['version']}" if build["version"] != "?" else ""
        lines.append(
            f"To apply to this build, use --platform {platform} --build {build['number']}{version} --apply."
        )
        return lines

    if needs_auto_notify:
        apple.call(
            "PATCH",
            f"/buildBetaDetails/{build['beta_detail_id']}",
            apple.resource("buildBetaDetails", build["beta_detail_id"], {"autoNotifyEnabled": True}),
        )
        lines.append("Enabled autoNotifyEnabled on buildBetaDetails.")

    if missing_ids:
        apple.groups = list(target_ids)
        apple.attach_groups({"id": build["id"], "groups": sorted(build["attached_groups"])})
        lines.append(f"Attached {len(missing_ids)} missing external group(s): {', '.join(missing_names)}.")

    # Verify post-write state against the exact mutated build ID.
    verified = _fetch_build_by_id(apple, build["id"], target_ids)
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
    parser.add_argument("--version", dest="marketing_version", help="Marketing version to disambiguate --build (e.g. 1.0.51)")
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Attach missing external groups in App Store Connect (default is dry-run)",
    )
    args = parser.parse_args(argv)
    if args.apply and not args.build_number:
        parser.error("--apply requires --build NUMBER from the preview")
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
            marketing_version=args.marketing_version,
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
