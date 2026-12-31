"""Optional social auto-posting for provider-confirmed store releases.

Posts release announcements to configured social destinations (Discord,
Bluesky, X, and Nostr) once a store confirms public availability.

Safety properties:
- Strictly opt-in per destination via environment variables in `store-release`.
  Unconfigured destinations make zero ledger or network calls.
- Only announces the latest canonical confirmed release per platform:
  Apple `READY_FOR_SALE` / `READY_FOR_DISTRIBUTION` when `ios`/`macos` is at
  `app-store`, and Android only when a trusted `PlayAvailability` adapter
  confirms a matching `production` version.
- Fail-closed at-most-once delivery via write-ahead create-only claims in the
  private provenance ledger (`announcements/{platform}/{channel}/{version}/{destination}.json`),
  written *before* any remote post is sent. If the claim cannot be created (or
  already exists), posting is skipped; ambiguous post outcomes (timeouts,
  dropped reads, 5xx) are held by the claim for operator verification rather
  than retried hourly, preventing duplicate public posts. Confirmed post
  metadata is stored separately in a best-effort `.receipt.json` file.
- Android announcements remain gated off in `runner.py` until a verified
  `PlayAvailability` reader exists (matching `campaign_drafts.py`).
- Non-fatal and secret-safe: errors never block store operations, HTTP uses
  `NoRedirect`, and credentials/webhook URLs/response bodies never appear in
  summaries or receipts.
"""

from __future__ import annotations

import base64
from dataclasses import dataclass
from datetime import datetime, timezone
import hashlib
import hmac
import http.client
import json
import os
import re
import secrets
import socket
import ssl
import struct
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request

from release_train.campaign_drafts import PlayAvailability, _version
from release_train.ledger import LedgerError, provenance_path
from release_train.providers import NoRedirect
from release_train.zapstore import (
    G,
    N,
    _mul,
    _tagged,
    event_id,
    schnorr_verify,
)

USER_AGENT = "DivineReleaseTrain/1.0 (+https://divine.video)"
HTTP_TIMEOUT_SECONDS = 10
NOSTR_TIMEOUT_SECONDS = 10
NOSTR_MAX_MESSAGE_BYTES = 256 * 1024

APP_STORE_URL = "https://apps.apple.com/app/divine-video/id6747959501"
GOOGLE_PLAY_URL = "https://play.google.com/store/apps/details?id=co.openvine.app"
X_TWEETS_URL = "https://api.x.com/2/tweets"
DEFAULT_BLUESKY_PDS_URL = "https://bsky.social"
DEFAULT_NOSTR_RELAYS = (
    "wss://relay.divine.video",
    "wss://relay.damus.io",
    "wss://nos.lol",
)
ALLOWED_DISCORD_HOSTS = frozenset({
    "discord.com",
    "discordapp.com",
    "canary.discord.com",
    "ptb.discord.com",
})
DISCORD_WEBHOOK_PATH_RE = re.compile(
    r"^/api/(?:v[0-9]+/)?webhooks/[0-9]+/[A-Za-z0-9._-]+/?$"
)
SHA40_RE = re.compile(r"^[0-9a-f]{40}$")
HEX64_RE = re.compile(r"^[0-9a-fA-F]{64}$")
BECH32_CHARSET = "qpzry9x8gf2tvdw0s3jn54khce6mua7l"
BECH32_GEN = (0x3B6A57B2, 0x26508E6D, 0x1EA119FA, 0x3D4233DD, 0x2A1462B3)
DISABLED_FEATURE_RE = re.compile(
    r"\b(?:livestreams?|livekit|live[\s-]+spaces?)\b", re.IGNORECASE
)
DISCORD_EMBED_COLOR = 0x00B488
DISCORD_NOTES_MAX_CHARS = 1500
BLUESKY_MAX_CHARS = 300
X_MAX_WEIGHTED_CHARS = 280
NOSTR_NOTES_MAX_CHARS = 1200


@dataclass(frozen=True)
class ConfirmedRelease:
    platform: str
    channel: str
    version: str
    platform_label: str
    store_label: str
    store_phrase: str
    store_url: str
    build_id: str | None = None
    build_number: int | None = None
    source_sha: str | None = None


@dataclass(frozen=True)
class PostResult:
    external_id: str | None = None
    relays_accepted: int | None = None


class AnnouncementConfigError(ValueError):
    """Non-retryable local configuration or credential formatting error."""


class AnnouncementHttpError(RuntimeError):
    """Redacted HTTP error distinguishing auth/config errors from transient ones."""

    def __init__(self, status: int):
        super().__init__(f"HTTP {status}")
        self.status = status

    @property
    def retryable(self) -> bool:
        return self.status in {408, 429} or self.status >= 500


class AnnouncementTransientError(RuntimeError):
    """Retryable network, timeout, or upstream availability failure."""


def announcement_path(platform: str, channel: str, version: str, destination: str) -> str:
    return f"announcements/{platform}/{channel}/{version}/{destination}.json"


def announcement_receipt_path(
    platform: str, channel: str, version: str, destination: str
) -> str:
    return f"announcements/{platform}/{channel}/{version}/{destination}.receipt.json"


def _has_control_chars(value: str) -> bool:
    return any(ord(ch) < 32 or ord(ch) == 127 for ch in value)


def _now_unix(now=None) -> int:
    if now is None:
        return int(time.time())
    return int(now)


def _now_iso(timestamp: int) -> str:
    return datetime.fromtimestamp(timestamp, tz=timezone.utc).strftime(
        "%Y-%m-%dT%H:%M:%SZ"
    )


def _validate_https_origin(url: str) -> str | None:
    try:
        parsed = urllib.parse.urlsplit(url)
        valid = (
            parsed.scheme == "https"
            and bool(parsed.hostname)
            and not parsed.username
            and not parsed.password
            and parsed.path in {"", "/"}
            and not parsed.query
            and not parsed.fragment
        )
        parsed.port
    except ValueError:
        return None
    return url.rstrip("/") if valid else None


def _validate_discord_webhook_url(url: str) -> str | None:
    try:
        parsed = urllib.parse.urlsplit(url)
        port = parsed.port
    except ValueError:
        return None
    if (
        parsed.scheme != "https"
        or parsed.hostname not in ALLOWED_DISCORD_HOSTS
        or port not in (None, 443)
        or parsed.username
        or parsed.password
        or parsed.fragment
        or not DISCORD_WEBHOOK_PATH_RE.fullmatch(parsed.path or "")
    ):
        return None
    params = urllib.parse.parse_qsl(parsed.query, keep_blank_values=True)
    clean_params: list[tuple[str, str]] = []
    for key, value in params:
        if key == "thread_id" and value.isdigit():
            clean_params.append((key, value))
        elif key == "wait" and value in {"true", "false"}:
            continue
        else:
            return None
    clean_params.append(("wait", "true"))
    query = urllib.parse.urlencode(clean_params)
    return urllib.parse.urlunsplit(
        (parsed.scheme, parsed.netloc, parsed.path.rstrip("/"), query, "")
    )


def _parse_nostr_relays(raw: str) -> tuple[str, ...]:
    if not raw.strip():
        return DEFAULT_NOSTR_RELAYS
    relays: list[str] = []
    for item in raw.split(","):
        candidate = item.strip()
        if not candidate:
            continue
        try:
            parsed = urllib.parse.urlsplit(candidate)
            parsed.port
        except ValueError as error:
            raise AnnouncementConfigError("invalid Nostr relay URL") from error
        if (
            parsed.scheme != "wss"
            or not parsed.hostname
            or parsed.username
            or parsed.password
            or parsed.fragment
        ):
            raise AnnouncementConfigError("invalid Nostr relay URL")
        if candidate not in relays:
            relays.append(candidate)
    if not relays:
        raise AnnouncementConfigError("no valid Nostr relays configured")
    return tuple(relays)


def _bech32_polymod(values: list[int]) -> int:
    chk = 1
    for value in values:
        top = chk >> 25
        chk = ((chk & 0x1FFFFFF) << 5) ^ value
        for i in range(5):
            if (top >> i) & 1:
                chk ^= BECH32_GEN[i]
    return chk


def _bech32_hrp_expand(hrp: str) -> list[int]:
    return [ord(ch) >> 5 for ch in hrp] + [0] + [ord(ch) & 31 for ch in hrp]


def _convert_bits(data: list[int], from_bits: int, to_bits: int) -> bytes:
    acc = 0
    bits = 0
    out = bytearray()
    maxv = (1 << to_bits) - 1
    for value in data:
        if value < 0 or (value >> from_bits):
            raise AnnouncementConfigError("invalid bech32 payload")
        acc = (acc << from_bits) | value
        bits += from_bits
        while bits >= to_bits:
            bits -= to_bits
            out.append((acc >> bits) & maxv)
    if bits >= from_bits or ((acc << (to_bits - bits)) & maxv):
        raise AnnouncementConfigError("invalid bech32 padding")
    return bytes(out)


def decode_nostr_seckey(raw: str) -> bytes:
    """Decode a NIP-19 `nsec1...` or 64-character hex secret key into 32 bytes."""
    value = raw.strip()
    if HEX64_RE.fullmatch(value):
        key_bytes = bytes.fromhex(value)
    else:
        if not value or (value.lower() != value and value.upper() != value):
            raise AnnouncementConfigError("invalid Nostr secret key format")
        lowered = value.lower()
        sep = lowered.rfind("1")
        if sep < 1 or sep + 7 > len(lowered):
            raise AnnouncementConfigError("invalid Nostr secret key format")
        hrp = lowered[:sep]
        data_part = lowered[sep + 1 :]
        if hrp != "nsec":
            raise AnnouncementConfigError("expected nsec Nostr secret key")
        try:
            values = [BECH32_CHARSET.index(ch) for ch in data_part]
        except ValueError as error:
            raise AnnouncementConfigError("invalid Nostr bech32 characters") from error
        if _bech32_polymod(_bech32_hrp_expand(hrp) + values) != 1:
            raise AnnouncementConfigError("invalid Nostr nsec checksum")
        key_bytes = _convert_bits(values[:-6], 5, 8)
    if len(key_bytes) != 32:
        raise AnnouncementConfigError("Nostr secret key must be 32 bytes")
    scalar = int.from_bytes(key_bytes, "big")
    if not 1 <= scalar < N:
        raise AnnouncementConfigError("Nostr secret key out of secp256k1 range")
    return key_bytes


def nostr_pubkey(seckey: bytes) -> bytes:
    """Return the 32-byte BIP-340 x-only public key for a 32-byte secret key."""
    if len(seckey) != 32:
        raise ValueError("secret key must be 32 bytes")
    scalar = int.from_bytes(seckey, "big")
    if not 1 <= scalar < N:
        raise ValueError("secret key out of range")
    point = _mul(G, scalar)
    if point is None:  # pragma: no cover
        raise ValueError("invalid secp256k1 public key")
    return point[0].to_bytes(32, "big")


def schnorr_sign(seckey: bytes, message: bytes, aux_rand: bytes | None = None) -> bytes:
    """Produce a 64-byte BIP-340 Schnorr signature over a 32-byte message."""
    if len(seckey) != 32 or len(message) != 32:
        raise ValueError("seckey and message must be 32 bytes")
    d_prime = int.from_bytes(seckey, "big")
    if not 1 <= d_prime < N:
        raise ValueError("secret key out of range")
    p_point = _mul(G, d_prime)
    if p_point is None:  # pragma: no cover
        raise ValueError("invalid secp256k1 point")
    d = d_prime if p_point[1] % 2 == 0 else N - d_prime
    px = p_point[0].to_bytes(32, "big")
    aux = os.urandom(32) if aux_rand is None else aux_rand
    if len(aux) != 32:
        raise ValueError("aux_rand must be 32 bytes")
    t = (d ^ int.from_bytes(_tagged("BIP0340/aux", aux), "big")).to_bytes(32, "big")
    rand = _tagged("BIP0340/nonce", t + px + message)
    k_prime = int.from_bytes(rand, "big") % N
    if k_prime == 0:
        raise ValueError("nonce generation failed")
    r_point = _mul(G, k_prime)
    if r_point is None:  # pragma: no cover
        raise ValueError("invalid nonce point")
    k = k_prime if r_point[1] % 2 == 0 else N - k_prime
    rx = r_point[0].to_bytes(32, "big")
    e = int.from_bytes(_tagged("BIP0340/challenge", rx + px + message), "big") % N
    s = (k + e * d) % N
    signature = rx + s.to_bytes(32, "big")
    if not schnorr_verify(px, message, signature):
        raise ValueError("BIP-340 signature self-check failed")
    return signature


def build_nostr_release_event(
    seckey: bytes,
    release: ConfirmedRelease,
    notes: str,
    *,
    created_at: int,
    aux_rand: bytes | None = None,
) -> dict:
    pubkey_hex = nostr_pubkey(seckey).hex()
    content = format_nostr_post(release, notes)
    event = {
        "pubkey": pubkey_hex,
        "created_at": int(created_at),
        "kind": 1,
        "tags": [
            ["t", "divine"],
            ["r", release.store_url],
        ],
        "content": content,
    }
    eid = event_id(event)
    event["id"] = eid
    event["sig"] = schnorr_sign(seckey, bytes.fromhex(eid), aux_rand=aux_rand).hex()
    return event


def _oauth_encode(value: str) -> str:
    return urllib.parse.quote(str(value), safe="-._~")


def build_oauth1_header(
    method: str,
    url: str,
    *,
    api_key: str,
    api_secret: str,
    access_token: str,
    access_token_secret: str,
    timestamp: int | None = None,
    nonce: str | None = None,
) -> str:
    """Build an RFC 5849 OAuth 1.0a HMAC-SHA1 Authorization header."""
    ts = str(_now_unix(timestamp))
    oauth_nonce = nonce if nonce is not None else secrets.token_hex(16)
    oauth_params = {
        "oauth_consumer_key": api_key,
        "oauth_nonce": oauth_nonce,
        "oauth_signature_method": "HMAC-SHA1",
        "oauth_timestamp": ts,
        "oauth_token": access_token,
        "oauth_version": "1.0",
    }
    parsed = urllib.parse.urlsplit(url)
    base_url = urllib.parse.urlunsplit(
        (parsed.scheme.lower(), parsed.netloc.lower(), parsed.path, "", "")
    )
    query_pairs = urllib.parse.parse_qsl(parsed.query, keep_blank_values=True)
    all_pairs = sorted(
        (_oauth_encode(k), _oauth_encode(v))
        for k, v in (*query_pairs, *oauth_params.items())
    )
    param_string = "&".join(f"{k}={v}" for k, v in all_pairs)
    base_string = "&".join(
        (_oauth_encode(method.upper()), _oauth_encode(base_url), _oauth_encode(param_string))
    )
    signing_key = f"{_oauth_encode(api_secret)}&{_oauth_encode(access_token_secret)}"
    digest = hmac.new(
        signing_key.encode("ascii"), base_string.encode("ascii"), hashlib.sha1
    ).digest()
    oauth_params["oauth_signature"] = base64.b64encode(digest).decode("ascii")
    header_parts = ", ".join(
        f'{_oauth_encode(k)}="{_oauth_encode(v)}"'
        for k, v in sorted(oauth_params.items())
    )
    return f"OAuth {header_parts}"


def _clean_notes(text: str | None) -> str:
    if not isinstance(text, str):
        return ""
    cleaned = unicodedata.normalize("NFC", text.replace("\r\n", "\n").replace("\r", "\n"))
    cleaned = "".join(
        ch for ch in cleaned if ch == "\n" or (ord(ch) >= 32 and ord(ch) != 127)
    )
    lines = [line.strip() for line in cleaned.split("\n")]
    compact_lines: list[str] = []
    previous_blank = False
    for line in lines:
        if not line:
            if compact_lines and not previous_blank:
                compact_lines.append("")
                previous_blank = True
        else:
            compact_lines.append(line)
            previous_blank = False
    result = "\n".join(compact_lines).strip()
    if not result or DISABLED_FEATURE_RE.search(result):
        return ""
    return result


def _truncate_text(text: str, max_length: int, *, length_fn=len) -> str:
    if length_fn(text) <= max_length:
        return text
    if max_length <= 1:
        return "…"[:max_length]
    ellipsis = "…"
    budget = max_length - length_fn(ellipsis)
    if budget <= 0:
        return ""
    # Build largest prefix that fits within budget, preferring word boundaries.
    prefix_chars: list[str] = []
    for ch in text:
        candidate = "".join(prefix_chars) + ch
        if length_fn(candidate) > budget:
            break
        prefix_chars.append(ch)
    trimmed = "".join(prefix_chars).rstrip()
    if " " in trimmed:
        word_cut = trimmed.rsplit(" ", 1)[0].rstrip(" ,;:-")
        if len(word_cut) >= max(10, len(trimmed) // 2):
            trimmed = word_cut
    trimmed = trimmed.rstrip(" ,;:-")
    return (trimmed + ellipsis) if trimmed else ""


def _x_weighted_length(text: str) -> int:
    """Conservative Twitter/X weighted character count (non-BMP/CJK weight 2)."""
    total = 0
    for ch in text:
        code = ord(ch)
        if code <= 0x10FF or (0x2000 <= code <= 0x200D) or (0x2010 <= code <= 0x201F) or (0x2032 <= code <= 0x2037):
            total += 1
        else:
            total += 2
    return total


def _headline(release: ConfirmedRelease) -> str:
    return (
        f"Divine {release.version} for {release.platform_label} "
        f"is out now {release.store_phrase}."
    )


def _format_bounded_post(
    release: ConfirmedRelease,
    notes: str,
    *,
    max_length: int,
    length_fn=len,
    include_hashtag: bool = True,
) -> str:
    head = _headline(release)
    footer = f"{release.store_url} #Divine" if include_hashtag else release.store_url
    cleaned_notes = _clean_notes(notes)
    base_only = f"{head}\n\n{footer}"
    if not cleaned_notes:
        return _truncate_text(base_only, max_length, length_fn=length_fn)
    overhead = length_fn(head) + length_fn(footer) + length_fn("\n\n\n\n")
    available = max_length - overhead
    if available < 24:
        return _truncate_text(base_only, max_length, length_fn=length_fn)
    body = _truncate_text(cleaned_notes, available, length_fn=length_fn)
    if not body:
        return _truncate_text(base_only, max_length, length_fn=length_fn)
    return f"{head}\n\n{body}\n\n{footer}"


def format_discord_payload(release: ConfirmedRelease, notes: str) -> dict:
    cleaned = _clean_notes(notes)
    description = (
        _truncate_text(cleaned, DISCORD_NOTES_MAX_CHARS)
        if cleaned
        else f"Update Divine from {release.store_label} to get the latest release."
    )
    return {
        "content": "",
        "allowed_mentions": {"parse": []},
        "embeds": [
            {
                "title": f"Divine {release.version} for {release.platform_label} is out now",
                "url": release.store_url,
                "description": description,
                "color": DISCORD_EMBED_COLOR,
                "footer": {"text": f"Available {release.store_phrase}"},
            }
        ],
    }


def format_bluesky_record(
    release: ConfirmedRelease, notes: str, *, created_at_iso: str
) -> dict:
    text = unicodedata.normalize(
        "NFC",
        _format_bounded_post(release, notes, max_length=BLUESKY_MAX_CHARS),
    )
    facets: list[dict] = []
    url_pos = text.rfind(release.store_url)
    if url_pos != -1:
        byte_start = len(text[:url_pos].encode("utf-8"))
        byte_end = byte_start + len(release.store_url.encode("utf-8"))
        facets.append({
            "index": {"byteStart": byte_start, "byteEnd": byte_end},
            "features": [
                {"$type": "app.bsky.richtext.facet#link", "uri": release.store_url}
            ],
        })
    tag = "#Divine"
    tag_pos = text.rfind(tag)
    if tag_pos != -1:
        byte_start = len(text[:tag_pos].encode("utf-8"))
        byte_end = byte_start + len(tag.encode("utf-8"))
        facets.append({
            "index": {"byteStart": byte_start, "byteEnd": byte_end},
            "features": [
                {"$type": "app.bsky.richtext.facet#tag", "tag": "Divine"}
            ],
        })
    record: dict = {
        "$type": "app.bsky.feed.post",
        "text": text,
        "createdAt": created_at_iso,
        "langs": ["en"],
    }
    if facets:
        record["facets"] = facets
    return record


def format_x_post(release: ConfirmedRelease, notes: str) -> str:
    return _format_bounded_post(
        release,
        notes,
        max_length=X_MAX_WEIGHTED_CHARS,
        length_fn=_x_weighted_length,
    )


def format_nostr_post(release: ConfirmedRelease, notes: str) -> str:
    return _format_bounded_post(
        release, notes, max_length=NOSTR_NOTES_MAX_CHARS + 160
    )


def _match_build_sha(builds, *, build_id=None, build_number=None, version=None) -> str | None:
    if not isinstance(builds, list):
        return None
    for build in builds:
        if not isinstance(build, dict):
            continue
        sha = build.get("sha")
        if not isinstance(sha, str) or not SHA40_RE.fullmatch(sha):
            continue
        if build_id is not None and build.get("id") == build_id:
            return sha
        if (
            build_number is not None
            and build.get("number") == build_number
            and (version is None or build.get("version") == version)
        ):
            return sha
    if version is not None:
        matched = [
            build
            for build in builds
            if isinstance(build, dict)
            and build.get("version") == version
            and isinstance(build.get("sha"), str)
            and SHA40_RE.fullmatch(build["sha"])
        ]
        if matched:
            matched.sort(key=lambda b: int(b.get("number") or 0))
            return matched[-1]["sha"]
    return None


def _confirmed_releases(
    snapshot: dict,
    levels: dict,
    play_availability: PlayAvailability | None,
) -> tuple[list[ConfirmedRelease], list[str]]:
    releases: list[ConfirmedRelease] = []
    warnings: list[str] = []

    apple_specs = (
        ("ios", "iOS", "the App Store", "on the App Store", APP_STORE_URL),
        ("macos", "macOS", "the Mac App Store", "on the Mac App Store", APP_STORE_URL),
    )
    for platform, platform_label, store_label, store_phrase, store_url in apple_specs:
        data = snapshot.get(platform, {})
        if levels.get(platform) != "app-store" or not isinstance(data, dict) or data.get("error"):
            continue
        available = [
            entry
            for entry in data.get("versions", [])
            if isinstance(entry, dict)
            and entry.get("state") in {"READY_FOR_SALE", "READY_FOR_DISTRIBUTION"}
            and _version(entry.get("version")) is not None
        ]
        if not available:
            continue
        newest = max(available, key=lambda entry: _version(entry["version"]))
        build_number = newest.get("build_number")
        if type(build_number) is not int:
            build_number = None
        build_id = newest.get("build_id") if isinstance(newest.get("build_id"), str) else None
        source_sha = _match_build_sha(
            data.get("builds", []),
            build_id=build_id,
            build_number=build_number,
            version=newest["version"],
        )
        releases.append(
            ConfirmedRelease(
                platform=platform,
                channel="app_store",
                version=newest["version"],
                platform_label=platform_label,
                store_label=store_label,
                store_phrase=store_phrase,
                store_url=store_url,
                build_id=build_id,
                build_number=build_number,
                source_sha=source_sha,
            )
        )

    android = snapshot.get("android", {})
    if (
        levels.get("android") == "production"
        and isinstance(android, dict)
        and not android.get("error")
        and play_availability is not None
    ):
        try:
            version = play_availability.confirmed_version()
            matching = [
                build
                for build in android.get("production", [])
                if isinstance(build, dict) and build.get("version") == version
            ]
            if _version(version) is not None and matching:
                newest_build = max(matching, key=lambda b: int(b.get("number") or 0))
                build_number = newest_build.get("number")
                if type(build_number) is not int:
                    build_number = None
                source_sha = _match_build_sha(
                    matching, build_number=build_number, version=version
                )
                releases.append(
                    ConfirmedRelease(
                        platform="android",
                        channel="google_play",
                        version=version,
                        platform_label="Android",
                        store_label="Google Play",
                        store_phrase="on Google Play",
                        store_url=GOOGLE_PLAY_URL,
                        build_number=build_number,
                        source_sha=source_sha,
                    )
                )
        except Exception:
            warnings.append(
                "Release announcements skipped for android: Play availability unconfirmed."
            )

    return releases, warnings


def _resolve_source_sha(
    release: ConfirmedRelease, ledger, existing_paths: frozenset[str]
) -> str | None:
    if release.source_sha and SHA40_RE.fullmatch(release.source_sha):
        return release.source_sha
    candidate_paths: list[str] = []
    if release.build_number is not None:
        direct = provenance_path(release.platform, release.version, release.build_number)
        if direct in existing_paths:
            candidate_paths.append(direct)
    if not candidate_paths:
        prefix = f"releases/{release.platform}/{release.version}+"
        matched: list[tuple[int, str]] = []
        for path in existing_paths:
            if path.startswith(prefix) and path.endswith(".json"):
                suffix = path[len(prefix) : -len(".json")]
                if suffix.isdigit():
                    matched.append((int(suffix), path))
        if matched:
            matched.sort()
            candidate_paths.append(matched[-1][1])
    for path in candidate_paths:
        try:
            record = ledger.read_json(path)
        except Exception:
            continue
        for key in ("source_sha", "build_source_commit", "sha"):
            value = record.get(key)
            if isinstance(value, str) and SHA40_RE.fullmatch(value):
                return value
    return None


def _load_release_notes(
    release: ConfirmedRelease, ledger, existing_paths: frozenset[str]
) -> str:
    source_sha = _resolve_source_sha(release, ledger, existing_paths)
    if not source_sha:
        return ""
    prefixes = [f"release-notes/{release.platform}/{source_sha}/"]
    if release.platform == "macos":
        prefixes.append(f"release-notes/macos-prelaunch/{source_sha}/")
    note_path = None
    for prefix in prefixes:
        candidates = [
            path
            for path in existing_paths
            if path.startswith(prefix) and path.endswith(".json")
        ]
        if len(candidates) == 1:
            note_path = candidates[0]
            break
    if note_path is None:
        return ""
    try:
        bundle = ledger.read_json(note_path)
    except Exception:
        return ""
    field = "app_store" if release.platform in {"ios", "macos"} else "google_play"
    entries = bundle.get(field)
    if not isinstance(entries, list):
        return ""
    for entry in entries:
        if isinstance(entry, dict) and entry.get("language") == "en-US":
            return _clean_notes(entry.get("text"))
    return ""


def _http_json(
    url: str,
    payload: dict,
    *,
    headers: dict[str, str],
    opener=None,
) -> dict | None:
    request = urllib.request.Request(
        url,
        method="POST",
        data=json.dumps(payload, ensure_ascii=False).encode("utf-8"),
        headers={
            "Content-Type": "application/json",
            "User-Agent": USER_AGENT,
            **headers,
        },
    )
    active_opener = (
        opener if opener is not None else urllib.request.build_opener(NoRedirect)
    )
    try:
        with active_opener.open(request, timeout=HTTP_TIMEOUT_SECONDS) as response:
            status = getattr(response, "status", 200)
            if not 200 <= status < 300:
                raise AnnouncementHttpError(int(status))
            raw = response.read(65536)
    except urllib.error.HTTPError as error:
        code = int(error.code)
        error.close()
        raise AnnouncementHttpError(code) from None
    except ValueError:
        raise AnnouncementConfigError("invalid HTTP request configuration") from None
    except (http.client.HTTPException, OSError):
        raise AnnouncementTransientError("HTTP request failed") from None
    if not raw:
        return None
    try:
        parsed = json.loads(raw.decode("utf-8"))
        return parsed if isinstance(parsed, dict) else None
    except (UnicodeDecodeError, ValueError):
        return None


def _post_discord(
    validated_webhook_url: str, release: ConfirmedRelease, notes: str, *, opener=None
) -> PostResult:
    data = _http_json(
        validated_webhook_url,
        format_discord_payload(release, notes),
        headers={},
        opener=opener,
    )
    message_id = data.get("id") if isinstance(data, dict) else None
    return PostResult(
        external_id=str(message_id) if isinstance(message_id, (str, int)) else None
    )


def _post_bluesky(
    handle: str,
    app_password: str,
    origin: str,
    release: ConfirmedRelease,
    notes: str,
    *,
    now_iso: str,
    opener=None,
) -> PostResult:
    session = _http_json(
        f"{origin}/xrpc/com.atproto.server.createSession",
        {"identifier": handle, "password": app_password},
        headers={},
        opener=opener,
    )
    if not isinstance(session, dict):
        raise AnnouncementTransientError("unexpected Bluesky session response")
    access_jwt = session.get("accessJwt")
    did = session.get("did")
    if not isinstance(access_jwt, str) or not access_jwt or not isinstance(did, str) or not did:
        raise AnnouncementTransientError("incomplete Bluesky session response")
    record = format_bluesky_record(release, notes, created_at_iso=now_iso)
    created = _http_json(
        f"{origin}/xrpc/com.atproto.repo.createRecord",
        {
            "repo": did,
            "collection": "app.bsky.feed.post",
            "record": record,
        },
        headers={"Authorization": f"Bearer {access_jwt}"},
        opener=opener,
    )
    uri = created.get("uri") if isinstance(created, dict) else None
    return PostResult(external_id=uri if isinstance(uri, str) else None)


def _post_x(
    api_key: str,
    api_secret: str,
    access_token: str,
    access_token_secret: str,
    release: ConfirmedRelease,
    notes: str,
    *,
    timestamp: int,
    opener=None,
) -> PostResult:
    auth_header = build_oauth1_header(
        "POST",
        X_TWEETS_URL,
        api_key=api_key,
        api_secret=api_secret,
        access_token=access_token,
        access_token_secret=access_token_secret,
        timestamp=timestamp,
    )
    response = _http_json(
        X_TWEETS_URL,
        {"text": format_x_post(release, notes)},
        headers={"Authorization": auth_header},
        opener=opener,
    )
    tweet_id = None
    if isinstance(response, dict) and isinstance(response.get("data"), dict):
        raw_id = response["data"].get("id")
        if isinstance(raw_id, str):
            tweet_id = raw_id
    return PostResult(external_id=tweet_id)


def _default_nostr_connect(host: str, port: int, timeout: float):
    context = ssl.create_default_context()
    raw = socket.create_connection((host, port), timeout=timeout)
    return context.wrap_socket(raw, server_hostname=host)


class _RelayWebSocket:
    def __init__(self, sock, host_header: str, target: str, deadline: float):
        self.sock = sock
        self.host_header = host_header
        self.target = target
        self.deadline = deadline
        self.buffer = b""

    def _fill(self, size: int) -> bytes:
        while len(self.buffer) < size:
            if time.monotonic() > self.deadline:
                raise AnnouncementTransientError("Nostr relay timed out")
            chunk = self.sock.recv(65536)
            if not chunk:
                raise AnnouncementTransientError("Nostr relay closed connection")
            self.buffer += chunk
        data, self.buffer = self.buffer[:size], self.buffer[size:]
        return data

    def handshake(self) -> None:
        key = base64.b64encode(os.urandom(16)).decode("ascii")
        expected_accept = base64.b64encode(
            hashlib.sha1(
                (key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").encode("ascii")
            ).digest()
        ).decode("ascii")
        self.sock.sendall(
            (
                f"GET {self.target} HTTP/1.1\r\n"
                f"Host: {self.host_header}\r\n"
                "Upgrade: websocket\r\n"
                "Connection: Upgrade\r\n"
                f"Sec-WebSocket-Key: {key}\r\n"
                "Sec-WebSocket-Version: 13\r\n"
                f"User-Agent: {USER_AGENT}\r\n\r\n"
            ).encode("ascii")
        )
        while b"\r\n\r\n" not in self.buffer:
            if len(self.buffer) > 65536 or time.monotonic() > self.deadline:
                raise AnnouncementTransientError("Nostr relay handshake timed out")
            chunk = self.sock.recv(4096)
            if not chunk:
                raise AnnouncementTransientError("Nostr relay closed during handshake")
            self.buffer += chunk
        head, self.buffer = self.buffer.split(b"\r\n\r\n", 1)
        lines = head.decode("latin-1", errors="replace").split("\r\n")
        if not lines or not lines[0].startswith("HTTP/1.1 101"):
            raise AnnouncementTransientError("Nostr relay refused websocket upgrade")
        headers = {}
        for line in lines[1:]:
            if ":" in line:
                name, value = line.split(":", 1)
                headers[name.strip().lower()] = value.strip()
        accept = headers.get("sec-websocket-accept")
        if accept != expected_accept:
            raise AnnouncementTransientError("Nostr relay returned invalid websocket accept")

    def send(self, opcode: int, data: bytes) -> None:
        mask = os.urandom(4)
        length = len(data)
        if length < 126:
            head = bytes([0x80 | opcode, 0x80 | length])
        elif length < 65536:
            head = bytes([0x80 | opcode, 0x80 | 126]) + struct.pack(">H", length)
        else:
            head = bytes([0x80 | opcode, 0x80 | 127]) + struct.pack(">Q", length)
        masked = bytes(byte ^ mask[idx % 4] for idx, byte in enumerate(data))
        self.sock.sendall(head + mask + masked)

    def receive_text(self) -> str:
        message = b""
        while True:
            first, second = self._fill(2)
            opcode, length = first & 0x0F, second & 0x7F
            if length == 126:
                length = struct.unpack(">H", self._fill(2))[0]
            elif length == 127:
                length = struct.unpack(">Q", self._fill(8))[0]
            if length > NOSTR_MAX_MESSAGE_BYTES or len(message) + length > NOSTR_MAX_MESSAGE_BYTES:
                raise AnnouncementTransientError("Nostr relay message too large")
            mask = self._fill(4) if second & 0x80 else b""
            data = self._fill(length)
            if mask:
                data = bytes(byte ^ mask[idx % 4] for idx, byte in enumerate(data))
            if opcode == 0x8:
                raise AnnouncementTransientError("Nostr relay closed connection")
            if opcode == 0x9:
                self.send(0xA, data)
                continue
            if opcode == 0xA:
                continue
            message += data
            if first & 0x80:
                return message.decode("utf-8")


def _publish_nostr_event_to_relay(
    relay_url: str,
    event: dict,
    *,
    connect=_default_nostr_connect,
) -> bool:
    parsed = urllib.parse.urlsplit(relay_url)
    host = parsed.hostname
    port = parsed.port or 443
    if not host:
        return False
    host_header = host if port == 443 else f"{host}:{port}"
    target = (parsed.path or "/") + (f"?{parsed.query}" if parsed.query else "")
    sock = None
    try:
        sock = connect(host, port, NOSTR_TIMEOUT_SECONDS)
        if hasattr(sock, "settimeout"):
            sock.settimeout(NOSTR_TIMEOUT_SECONDS)
        ws = _RelayWebSocket(
            sock, host_header, target, time.monotonic() + NOSTR_TIMEOUT_SECONDS
        )
        ws.handshake()
        payload = json.dumps(
            ["EVENT", event], separators=(",", ":"), ensure_ascii=False
        ).encode("utf-8")
        ws.send(0x1, payload)
        while time.monotonic() <= ws.deadline:
            frame = json.loads(ws.receive_text())
            if (
                isinstance(frame, list)
                and len(frame) >= 3
                and frame[0] == "OK"
                and frame[1] == event["id"]
            ):
                return frame[2] is True
        return False
    except (AnnouncementTransientError, OSError, ValueError, UnicodeDecodeError):
        return False
    finally:
        if sock is not None:
            try:
                sock.close()
            except OSError:
                pass


def _post_nostr(
    seckey: bytes,
    relays: tuple[str, ...],
    release: ConfirmedRelease,
    notes: str,
    *,
    timestamp: int,
    connect=None,
) -> PostResult:
    event = build_nostr_release_event(seckey, release, notes, created_at=timestamp)
    connector = connect if connect is not None else _default_nostr_connect
    accepted = 0
    for relay_url in relays:
        if _publish_nostr_event_to_relay(relay_url, event, connect=connector):
            accepted += 1
    if accepted == 0:
        raise AnnouncementTransientError("no Nostr relay accepted the release event")
    return PostResult(external_id=event["id"], relays_accepted=accepted)


def _validate_destination_config(destination: str, env: dict):
    """Validate local destination configuration before writing a durable claim."""
    if destination == "discord":
        validated = _validate_discord_webhook_url(
            (env.get("DISCORD_RELEASE_WEBHOOK_URL") or "").strip()
        )
        if validated is None:
            raise AnnouncementConfigError("invalid Discord webhook URL")
        return validated
    if destination == "bluesky":
        handle = (env.get("BLUESKY_HANDLE") or "").strip()
        app_password = (env.get("BLUESKY_APP_PASSWORD") or "").strip()
        pds_url = (env.get("BLUESKY_PDS_URL") or "").strip()
        origin = _validate_https_origin(pds_url or DEFAULT_BLUESKY_PDS_URL)
        if (
            origin is None
            or not handle
            or not app_password
            or _has_control_chars(handle)
            or _has_control_chars(app_password)
        ):
            raise AnnouncementConfigError("invalid Bluesky configuration")
        return (handle, app_password, origin)
    if destination == "x":
        creds = (
            (env.get("X_API_KEY") or "").strip(),
            (env.get("X_API_SECRET") or "").strip(),
            (env.get("X_ACCESS_TOKEN") or "").strip(),
            (env.get("X_ACCESS_TOKEN_SECRET") or "").strip(),
        )
        if not all(creds) or any(_has_control_chars(value) for value in creds):
            raise AnnouncementConfigError("invalid X credentials")
        return creds
    if destination == "nostr":
        seckey = decode_nostr_seckey((env.get("NOSTR_RELEASE_NSEC") or "").strip())
        relays = _parse_nostr_relays(env.get("NOSTR_RELEASE_RELAYS") or "")
        return (seckey, relays)
    raise AnnouncementConfigError("unknown announcement destination")


def _configured_destinations(env: dict) -> tuple[list[str], list[str]]:
    destinations: list[str] = []
    warnings: list[str] = []

    if (env.get("DISCORD_RELEASE_WEBHOOK_URL") or "").strip():
        destinations.append("discord")

    bsky_handle = (env.get("BLUESKY_HANDLE") or "").strip()
    bsky_password = (env.get("BLUESKY_APP_PASSWORD") or "").strip()
    if bsky_handle and bsky_password:
        destinations.append("bluesky")
    elif bsky_handle or bsky_password:
        warnings.append(
            "Release announcement (bluesky) skipped: incomplete credentials configuration."
        )

    x_keys = (
        (env.get("X_API_KEY") or "").strip(),
        (env.get("X_API_SECRET") or "").strip(),
        (env.get("X_ACCESS_TOKEN") or "").strip(),
        (env.get("X_ACCESS_TOKEN_SECRET") or "").strip(),
    )
    if all(x_keys):
        destinations.append("x")
    elif any(x_keys):
        warnings.append(
            "Release announcement (x) skipped: incomplete credentials configuration."
        )

    if (env.get("NOSTR_RELEASE_NSEC") or "").strip():
        destinations.append("nostr")

    return destinations, warnings


def publish_social_announcements(
    snapshot,
    env,
    levels,
    *,
    ledger=None,
    dry_run=False,
    play_availability: PlayAvailability | None = None,
    now=None,
    http_opener=None,
    nostr_connect=None,
) -> list[str]:
    """Post confirmed live releases to configured social channels.

    Returns safe, secret-free summary messages. Missing configuration or dry
    runs make no ledger or network calls.
    """
    if dry_run:
        return []
    destinations, messages = _configured_destinations(env)
    if not destinations:
        return messages

    releases, release_warnings = _confirmed_releases(snapshot, levels, play_availability)
    messages.extend(release_warnings)
    if not releases:
        return messages

    if ledger is None:
        messages.append(
            "Release announcements skipped: provenance ledger unavailable."
        )
        return messages
    try:
        existing_paths = frozenset(ledger.paths())
    except Exception:
        messages.append(
            "Release announcements skipped: provenance ledger unavailable."
        )
        return messages

    timestamp = _now_unix(now)
    now_iso = _now_iso(timestamp)

    for release in releases:
        pending = [
            destination
            for destination in destinations
            if announcement_path(
                release.platform, release.channel, release.version, destination
            )
            not in existing_paths
        ]
        if not pending:
            continue
        notes = _load_release_notes(release, ledger, existing_paths)
        for destination in pending:
            claim_path = announcement_path(
                release.platform, release.channel, release.version, destination
            )
            try:
                validated_config = _validate_destination_config(destination, env)
            except AnnouncementConfigError:
                messages.append(
                    f"Release announcement ({destination}) skipped for "
                    f"{release.platform}:{release.channel} {release.version}: "
                    "invalid configuration."
                )
                continue

            # Write a durable create-only claim BEFORE sending any remote post.
            # If the claim cannot be created (e.g., write permission failure) or
            # was already claimed concurrently, fail closed and do not post.
            claim = {
                "schema": 1,
                "status": "claimed",
                "platform": release.platform,
                "channel": release.channel,
                "version": release.version,
                "destination": destination,
                "claimed_at": now_iso,
                "created_at": timestamp,
            }
            try:
                claimed = ledger.create_json(
                    claim_path,
                    claim,
                    f"Claim {release.platform} {release.version} {destination} release announcement",
                )
            except (LedgerError, Exception):
                messages.append(
                    f"Release announcement ({destination}) skipped for "
                    f"{release.platform}:{release.channel} {release.version}: "
                    "could not record durable claim in provenance ledger."
                )
                continue
            existing_paths = existing_paths | {claim_path}
            if not claimed:
                continue

            try:
                if destination == "discord":
                    result = _post_discord(
                        validated_config,
                        release,
                        notes,
                        opener=http_opener,
                    )
                elif destination == "bluesky":
                    handle, app_password, origin = validated_config
                    result = _post_bluesky(
                        handle,
                        app_password,
                        origin,
                        release,
                        notes,
                        now_iso=now_iso,
                        opener=http_opener,
                    )
                elif destination == "x":
                    api_key, api_secret, access_token, access_token_secret = (
                        validated_config
                    )
                    result = _post_x(
                        api_key,
                        api_secret,
                        access_token,
                        access_token_secret,
                        release,
                        notes,
                        timestamp=timestamp,
                        opener=http_opener,
                    )
                elif destination == "nostr":
                    seckey, relays = validated_config
                    result = _post_nostr(
                        seckey,
                        relays,
                        release,
                        notes,
                        timestamp=timestamp,
                        connect=nostr_connect,
                    )
                else:  # pragma: no cover
                    continue
            except AnnouncementConfigError:
                messages.append(
                    f"Release announcement ({destination}) rejected for "
                    f"{release.platform}:{release.channel} {release.version}; "
                    "claim recorded to prevent duplicate posts—check configuration "
                    "and verify before manual re-post."
                )
                continue
            except AnnouncementHttpError as error:
                if error.retryable:
                    messages.append(
                        f"Release announcement ({destination}) outcome ambiguous or "
                        f"unavailable (HTTP {error.status}) for "
                        f"{release.platform}:{release.channel} {release.version}; "
                        f"claim recorded to prevent duplicate posts—verify {destination} "
                        "before manual re-post."
                    )
                else:
                    messages.append(
                        f"Release announcement ({destination}) rejected "
                        f"(HTTP {error.status}) for {release.platform}:{release.channel} "
                        f"{release.version}; claim recorded to prevent duplicate posts—"
                        "check credentials and verify before manual re-post."
                    )
                continue
            except AnnouncementTransientError:
                messages.append(
                    f"Release announcement ({destination}) outcome ambiguous or "
                    f"unavailable for {release.platform}:{release.channel} "
                    f"{release.version}; claim recorded to prevent duplicate posts—"
                    f"verify {destination} before manual re-post."
                )
                continue
            except Exception:
                messages.append(
                    f"Release announcement ({destination}) failed for "
                    f"{release.platform}:{release.channel} {release.version}; "
                    f"claim recorded to prevent duplicate posts—verify {destination} "
                    "before manual re-post."
                )
                continue

            receipt_path = announcement_receipt_path(
                release.platform, release.channel, release.version, destination
            )
            receipt: dict = {
                "schema": 1,
                "platform": release.platform,
                "channel": release.channel,
                "version": release.version,
                "destination": destination,
                "announced_at": now_iso,
                "external_id": result.external_id,
            }
            if result.relays_accepted is not None:
                receipt["relays_accepted"] = result.relays_accepted
            try:
                ledger.create_json(
                    receipt_path,
                    receipt,
                    f"Record {release.platform} {release.version} {destination} announcement receipt",
                )
                existing_paths = existing_paths | {receipt_path}
                messages.append(
                    f"Release announcement posted: {release.platform}:{release.channel} "
                    f"{release.version} -> {destination}."
                )
            except (LedgerError, Exception):
                messages.append(
                    f"Release announcement posted: {release.platform}:{release.channel} "
                    f"{release.version} -> {destination} "
                    "(claim recorded; outcome receipt could not be saved)."
                )

    return messages
