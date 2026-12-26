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


def _related(resource, name, included):
    link = resource.get("relationships", {}).get(name, {}).get("data")
    found = included.get((link["type"], link["id"])) if link else None
    return found["attributes"] if found else {}


def report(apple):
    """Yield status lines. Sign-in details and contacts are never included."""
    info = apple.call("GET", f"/apps/{APP_ID}/betaAppReviewDetail")["data"]["attributes"]
    ready = "complete" if review_info_complete(info) else "MISSING the demo sign-in or notes"
    yield f"TestFlight review details: {ready}"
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
            "include": "preReleaseVersion,buildBetaDetail",
            "sort": "-uploadedDate",
            "limit": 6,
        })
        page = apple.call("GET", "/builds?" + query)
        related = {(r["type"], r["id"]): r for r in page.get("included", [])}
        for build in page["data"]:
            version = _related(build, "preReleaseVersion", related).get("version", "?")
            beta = _related(build, "buildBetaDetail", related).get("externalBuildState", "?")
            yield f"  TestFlight {version} ({build['attributes']['version']}): {beta}"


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
