#!/usr/bin/env python3
"""Print what App Store Connect currently holds for Divine. Reads only.

For people and agents diagnosing a stuck release without the web app. Set
APP_STORE_CONNECT_ISSUER_ID and APP_STORE_CONNECT_KEY_ID. The private key comes
from APP_STORE_CONNECT_PRIVATE_KEY, or from Apple's default location,
~/.appstoreconnect/private_keys/AuthKey_<key id>.p8.
"""

from __future__ import annotations

import os
import sys
import urllib.parse
from pathlib import Path

from release_train.providers import APP_ID, Apple, ProviderError, apple_token
from release_train.runner import review_info_complete

PLATFORMS = {"iOS": "IOS", "macOS": "MAC_OS"}
UNFINISHED = {"READY_FOR_REVIEW", "WAITING_FOR_REVIEW", "IN_REVIEW", "UNRESOLVED_ISSUES"}
EXTERNAL_ACTIVE = {
    "WAITING_FOR_BETA_REVIEW",
    "IN_BETA_REVIEW",
    "BETA_APPROVED",
    "READY_FOR_BETA_TESTING",
    "IN_BETA_TESTING",
}


def _related(resource, name, included):
    link = resource.get("relationships", {}).get(name, {}).get("data")
    found = included.get((link["type"], link["id"])) if link else None
    return found["attributes"] if found else {}


def _attached_group_ids(apple, build, external_groups, membership_cache):
    rel = build.get("relationships", {}).get("betaGroups") or {}
    links = rel.get("data") or []
    total = (rel.get("meta") or {}).get("paging", {}).get("total")
    if (isinstance(total, int) and total > len(links)) or len(links) >= 50:
        if not membership_cache:
            for gid in external_groups:
                membership_cache[gid] = {
                    item["id"]
                    for item in apple.pages(f"/betaGroups/{gid}/relationships/builds?limit=200")
                }
        return {gid for gid, build_ids in membership_cache.items() if build["id"] in build_ids}
    return {
        link["id"]
        for link in links
        if isinstance(link, dict) and link.get("id") in external_groups
    }


def report(apple):
    """Yield status lines. Sign-in details and contacts are never included."""
    info = apple.call("GET", f"/apps/{APP_ID}/betaAppReviewDetail")["data"]["attributes"]
    ready = "complete" if review_info_complete(info) else "MISSING the demo sign-in or notes"
    yield f"TestFlight review details: {ready}"
    external_groups = {
        group["id"]: group.get("attributes", {}).get("name") or group["id"]
        for group in apple.pages(f"/apps/{APP_ID}/betaGroups?limit=200")
        if group.get("attributes", {}).get("isInternalGroup") is False
    }
    membership_cache = {}
    for name, platform in PLATFORMS.items():
        yield f"\n{name}"
        versions, included = apple.pages_including(
            f"/apps/{APP_ID}/appStoreVersions?filter[platform]={platform}&include=build&limit=50"
        )
        for version in versions[:4]:
            attrs = version["attributes"]
            state = attrs.get("appVersionState") or attrs.get("appStoreState")
            number = _related(version, "build", included).get("version", "none")
            yield f"  version {attrs['versionString']} build {number}: {state}"
        for review in apple.pages(f"/apps/{APP_ID}/reviewSubmissions?filter[platform]={platform}"):
            state = review["attributes"]["state"]
            if state in UNFINISHED:
                items = apple.pages(f"/reviewSubmissions/{review['id']}/items")
                states = ", ".join(i["attributes"]["state"] for i in items) or "empty"
                yield f"  submission {review['id']}: {state} (items: {states})"
        query = urllib.parse.urlencode({
            "filter[app]": APP_ID,
            "filter[preReleaseVersion.platform]": platform,
            "include": "preReleaseVersion,buildBetaDetail,betaGroups",
            "limit[betaGroups]": 50,
            "sort": "-uploadedDate",
            "limit": 6,
        })
        page = apple.call("GET", "/builds?" + query)
        related = {(r["type"], r["id"]): r for r in page.get("included", [])}
        for build in page["data"]:
            version = _related(build, "preReleaseVersion", related).get("version", "?")
            beta_detail = _related(build, "buildBetaDetail", related)
            beta = beta_detail.get("externalBuildState", "?")
            line = f"  TestFlight {version} ({build['attributes']['version']}): {beta}"
            if external_groups:
                attached_ids = _attached_group_ids(apple, build, external_groups, membership_cache)
                if attached_ids or beta in EXTERNAL_ACTIVE:
                    attached = [
                        gname for gid, gname in external_groups.items() if gid in attached_ids
                    ]
                    missing = [
                        gname for gid, gname in external_groups.items() if gid not in attached_ids
                    ]
                    if missing:
                        line += (
                            f" [groups: {', '.join(attached) or 'none'}"
                            f" | MISSING: {', '.join(missing)}]"
                        )
                    else:
                        line += f" [all {len(external_groups)} external groups]"
                    if beta_detail.get("autoNotifyEnabled") is False:
                        line += " [autoNotify: OFF]"
            yield line


def main(env=os.environ):
    settings = {name: env.get(name, "") for name in (
        "APP_STORE_CONNECT_ISSUER_ID", "APP_STORE_CONNECT_KEY_ID", "APP_STORE_CONNECT_PRIVATE_KEY",
    )}
    key_id = settings["APP_STORE_CONNECT_KEY_ID"]
    if not key_id or not settings["APP_STORE_CONNECT_ISSUER_ID"]:
        print("Set APP_STORE_CONNECT_ISSUER_ID and APP_STORE_CONNECT_KEY_ID.", file=sys.stderr)
        return 2
    if not settings["APP_STORE_CONNECT_PRIVATE_KEY"]:
        path = Path.home() / ".appstoreconnect/private_keys" / f"AuthKey_{key_id}.p8"
        if not path.is_file():
            print(f"No private key at {path}.", file=sys.stderr)
            return 2
        settings["APP_STORE_CONNECT_PRIVATE_KEY"] = path.read_text()
    try:
        for line in report(Apple(apple_token(settings), group="")):
            print(line)
    except ProviderError as error:
        print(f"App Store Connect could not be read: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
