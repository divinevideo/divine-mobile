"""Notice when a release channel stops reaching people, whatever the cause.

The planner explains each blocker it knows about. This watches the outcome
instead: a channel with something new to ship whose live build has not changed
for `STALL_AFTER` seconds is stalled, even if every tick is green and no
blocker was recognized.
"""

from __future__ import annotations

import time

from release_train.coordinator import (
    APPLE_PLATFORMS,
    BETA_PASSED,
    DAY,
    LEVELS,
    is_production_build,
)

# Two days between production submissions, plus the slowest routine review seen
# by December 2026 (four days for a TestFlight build).
STALL_AFTER = 6 * DAY
REMIND_EVERY = 2 * DAY
UNREAD = "unknown, the store could not be read"
CHANNEL_NAMES = {
    "ios-testflight": "Public iOS TestFlight",
    "ios-app-store": "iOS App Store",
    "macos-testflight": "Public macOS TestFlight",
    "macos-app-store": "Mac App Store",
    "android-play-production": "Google Play production",
}


def _newest(builds):
    return max(builds, key=lambda b: b["number"], default=None)


def _label(build):
    return f"{build.get('version', '?')} ({build['number']})" if build else None


def _channels(platform, level, data):
    """Yield (channel, live build, newest build) for each channel `level` turns on."""
    if platform == "android":
        if level == "production":
            production = data.get("production", [])
            yield (
                "android-play-production",
                _newest(production),
                _newest(production + data.get("internal", [])),
            )
        return
    if level not in {"testflight", "app-store"}:
        return
    builds = data.get("builds", [])
    newest = _newest(
        b for b in builds
        if b.get("valid") and b.get("ci_verified") and is_production_build(platform, b)
    )
    yield (
        f"{platform}-testflight",
        _newest(
            b
            for b in builds
            if b.get("public_complete", b.get("public"))
            and b.get("external") in BETA_PASSED
        ),
        newest,
    )
    if level == "app-store":
        live = {
            v.get("build_id")
            for v in data.get("versions", [])
            if v["state"] in {"READY_FOR_SALE", "READY_FOR_DISTRIBUTION"}
        }
        yield f"{platform}-app-store", _newest(b for b in builds if b["id"] in live), newest


def find_stalls(snapshot, state, levels):
    """Update each channel's progress clock in `state` and return the stalled ones.

    A channel is behind while main has unbuilt app changes, or while a newer
    build, or the last one the train finished, is not live. The clock restarts
    when the live build changes and stops when the channel has caught up. A
    store that cannot be read leaves it running, since that is a way to be stuck.
    """
    now = snapshot.get("now", int(time.time()))
    progress = state.setdefault("channel_progress", {})
    watched = set()
    for platform in (*APPLE_PLATFORMS, "android"):
        level = levels.get(platform, "off")
        if level not in LEVELS[platform]:
            continue
        data = snapshot.get(platform) or {}
        source = state.get("last_built_source", {}).get(platform)
        finished = [
            b for b in (
                data.get("builds", []) + data.get("production", []) + data.get("internal", [])
            )
            if b.get("sha") == source
        ]
        for channel, live, newest in _channels(platform, level, data):
            watched.add(channel)
            readable = bool(data) and not data.get("error")
            behind = bool(snapshot.get("changes", {}).get(platform))
            entry = progress.get(channel)
            if readable:
                live_number = live["number"] if live else 0
                # An invalid or missing build is not in `newest`.
                unshipped = source is not None and all(b["number"] > live_number for b in finished)
                behind = (
                    behind
                    or (newest is not None and newest["number"] > live_number)
                    or unshipped
                )
                if not behind or (entry and entry["live"] not in {UNREAD, _label(live)}):
                    entry = None
            entry = progress[channel] = entry or {
                "since": now, "behind": False, "live": UNREAD, "newest": UNREAD,
            }
            if not entry["behind"]:
                entry.update(since=now, behind=behind)
            if readable:
                entry.update(live=_label(live), newest=_label(newest), unshipped=None)
                if unshipped:
                    entry["unshipped"] = (
                        _label(_newest(finished))
                        or f"commit {source} (no published or usable build found in the store)"
                    )
    for channel in set(progress) - watched:
        del progress[channel]
    return [
        {
            "platform": channel.split("-", 1)[0],
            "channel": channel,
            "key": f"stall:{channel}:{progress[channel]['since']}",
            "name": CHANNEL_NAMES[channel],
            "live": progress[channel]["live"],
            "newest": progress[channel]["newest"],
            "unshipped": progress[channel].get("unshipped"),
            "days": (now - progress[channel]["since"]) // DAY,
            "now": now,
        }
        for channel in CHANNEL_NAMES
        if channel in progress
        and progress[channel]["behind"]
        and now - progress[channel]["since"] >= STALL_AFTER
    ]


def stall_status(stall, blockers):
    """Describe a stall with every reason the current tick gave for its platform."""
    lines = [b for b in blockers if b.startswith(stall["platform"])]
    listed = "\n".join(f"- {line}" for line in lines) or (
        "- None. The release train reported nothing in the way, so suspect the train itself."
    )
    unshipped = (
        f"\n- **Last build the train finished, not live yet:** {stall['unshipped']}"
        if stall["unshipped"] not in {None, stall["newest"]} else ""
    )
    return f"""{stall["name"]} has had no new release for {stall["days"]} days.

- **Live now:** {stall["live"] or "nothing yet"}
- **Newest usable build:** {stall["newest"] or "none"}{unshipped}

**What the release train says is in the way:**
{listed}
"""


def stall_issue(stall, blockers, marker):
    title = f"fix({stall['platform']}): {stall['name']} has had no new release for {stall['days']} days"
    body = f"""{marker}
{stall_status(stall, blockers)}
Follow [the release-doctor runbook](https://github.com/divinevideo/divine-mobile/blob/main/.claude/skills/release-doctor/SKILL.md). Keep Apple's and Google's wording out of this public issue.

The release train adds a reminder here every {REMIND_EVERY // DAY} days and closes this issue once a new release is live or nothing is left to ship.
"""
    return title, body
