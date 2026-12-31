"""Tests for opt-in social auto-posting of confirmed store releases."""

from __future__ import annotations

import base64
import copy
import hashlib
import hmac
import http.client
import io
import json
import socket
import struct
import subprocess
import threading
import unittest
import urllib.error
import urllib.parse
from pathlib import Path
from unittest.mock import Mock, patch

from release_train_fakes import MemoryLedgerStore, release_notes_bundle
from release_train.ledger import LedgerError
from release_train.social_announcements import (
    APP_STORE_URL,
    BECH32_CHARSET,
    GOOGLE_PLAY_URL,
    X_TWEETS_URL,
    _bech32_hrp_expand,
    _bech32_polymod,
    announcement_path,
    announcement_receipt_path,
    build_nostr_release_event,
    build_oauth1_header,
    decode_nostr_seckey,
    format_bluesky_record,
    format_discord_payload,
    format_x_post,
    nostr_pubkey,
    publish_social_announcements,
    schnorr_sign,
)
from release_train.zapstore import schnorr_verify, verified as verify_nostr_event

ROOT = Path(__file__).resolve().parents[3]
SYNTHETIC_SHA = "a" * 40
SYNTHETIC_WEBHOOK = "https://discord.com/api/webhooks/123456789012345678/synthetic-webhook-token"
SYNTHETIC_NSEC_HEX = "0000000000000000000000000000000000000000000000000000000000000003"


def _encode_bech32(hrp: str, raw: bytes) -> str:
    acc = 0
    bits = 0
    data = []
    for byte in raw:
        acc = (acc << 8) | byte
        bits += 8
        while bits >= 5:
            bits -= 5
            data.append((acc >> bits) & 31)
    if bits:
        data.append((acc << (5 - bits)) & 31)
    polymod = _bech32_polymod(_bech32_hrp_expand(hrp) + data + [0, 0, 0, 0, 0, 0]) ^ 1
    checksum = [(polymod >> 5 * (5 - i)) & 31 for i in range(6)]
    return hrp + "1" + "".join(BECH32_CHARSET[v] for v in data + checksum)


SYNTHETIC_NSEC_BECH32 = _encode_bech32("nsec", bytes.fromhex(SYNTHETIC_NSEC_HEX))

ALL_SOCIAL_ENV = {
    "DISCORD_RELEASE_WEBHOOK_URL": SYNTHETIC_WEBHOOK,
    "BLUESKY_HANDLE": "divine.video",
    "BLUESKY_APP_PASSWORD": "synthetic-bsky-password",
    "BLUESKY_PDS_URL": "https://pds.example",
    "X_API_KEY": "synthetic-x-key",
    "X_API_SECRET": "synthetic-x-secret",
    "X_ACCESS_TOKEN": "synthetic-x-token",
    "X_ACCESS_TOKEN_SECRET": "synthetic-x-token-secret",
    "NOSTR_RELEASE_NSEC": SYNTHETIC_NSEC_BECH32,
    "NOSTR_RELEASE_RELAYS": "wss://relay1.example,wss://relay2.example",
}

LEVELS = {"ios": "app-store", "macos": "off", "android": "production"}


def make_snapshot(state="READY_FOR_SALE", version="1.0.52", *, build_number=1052, sha=SYNTHETIC_SHA):
    return {
        "ios": {
            "versions": [
                {
                    "id": "ver-1",
                    "version": version,
                    "state": state,
                    "build_id": "build-1",
                    "build_number": build_number,
                }
            ],
            "builds": [
                {
                    "id": "build-1",
                    "version": version,
                    "number": build_number,
                    "sha": sha,
                }
            ],
        },
        "macos": {"versions": [], "builds": []},
        "android": {
            "production": [
                {"version": version, "number": build_number, "sha": sha}
            ]
        },
    }


def make_ledger(platform="ios", source_sha=SYNTHETIC_SHA, notes_text="Videos load faster and search feels snappier."):
    bundle = release_notes_bundle(platform=platform, source=source_sha)
    if platform in {"ios", "macos"}:
        bundle["app_store"] = [{"language": "en-US", "text": notes_text}]
    else:
        bundle["google_play"] = [
            entry if entry["language"] != "en-US" else {"language": "en-US", "text": notes_text}
            for entry in bundle["google_play"]
        ]
    return MemoryLedgerStore({
        f"release-notes/{platform}/{source_sha}/{'b' * 40}.json": bundle,
    })


class ConfirmedPlay:
    def __init__(self, version):
        self.version = version

    def confirmed_version(self):
        return self.version


class FakeHttpOpener:
    """Deterministic urllib opener that records every request and serves canned responses."""

    def __init__(self, handler=None):
        self.requests = []
        self.handler = handler

    def open(self, request, timeout=None):
        self.requests.append((request, timeout))
        if self.handler is not None:
            result = self.handler(request, timeout)
            if isinstance(result, BaseException):
                raise result
            return result
        url = request.full_url
        if "discord.com" in url:
            body = json.dumps({"id": "discord-msg-99"}).encode("utf-8")
            status = 200
        elif url.endswith("/xrpc/com.atproto.server.createSession"):
            body = json.dumps({"accessJwt": "synthetic-jwt", "did": "did:plc:divine123"}).encode("utf-8")
            status = 200
        elif url.endswith("/xrpc/com.atproto.repo.createRecord"):
            body = json.dumps({"uri": "at://did:plc:divine123/app.bsky.feed.post/abc"}).encode("utf-8")
            status = 200
        elif url == X_TWEETS_URL:
            body = json.dumps({"data": {"id": "tweet-456"}}).encode("utf-8")
            status = 201
        else:
            body = b"{}"
            status = 200
        response = io.BytesIO(body)
        response.status = status
        return response


def _ws_frame(opcode: int, payload: bytes) -> bytes:
    length = len(payload)
    if length < 126:
        head = bytes([0x80 | opcode, length])
    elif length < 65536:
        head = bytes([0x80 | opcode, 126]) + struct.pack(">H", length)
    else:
        head = bytes([0x80 | opcode, 127]) + struct.pack(">Q", length)
    return head + payload


def _read_exact(sock, size: int) -> bytes:
    buf = bytearray()
    while len(buf) < size:
        chunk = sock.recv(size - len(buf))
        if not chunk:
            raise EOFError("unexpected EOF")
        buf.extend(chunk)
    return bytes(buf)


def _read_client_ws_frame(sock) -> tuple[int, bytes]:
    first, second = _read_exact(sock, 2)
    opcode = first & 0x0F
    masked = bool(second & 0x80)
    length = second & 0x7F
    if length == 126:
        length = struct.unpack(">H", _read_exact(sock, 2))[0]
    elif length == 127:
        length = struct.unpack(">Q", _read_exact(sock, 8))[0]
    mask = _read_exact(sock, 4) if masked else b""
    data = _read_exact(sock, length)
    if masked:
        data = bytes(b ^ mask[i % 4] for i, b in enumerate(data))
    return opcode, data


class FakeNostrRelayCluster:
    """In-memory RFC 6455 WebSocket relay server over socket.socketpair()."""

    def __init__(self, behaviors=None):
        # behaviors maps host -> "ok" | "reject" | "drop" | "bad_accept" | "ping_then_ok"
        self.behaviors = behaviors or {}
        self.received_events = []
        self.pongs_received = []
        self._threads = []

    def connect(self, host: str, port: int, timeout: float):
        behavior = self.behaviors.get(host, "ok")
        if behavior == "drop":
            raise OSError("connection refused")
        client_sock, server_sock = socket.socketpair()
        client_sock.settimeout(timeout)
        server_sock.settimeout(timeout)
        thread = threading.Thread(
            target=self._serve, args=(server_sock, host, behavior), daemon=True
        )
        thread.start()
        self._threads.append(thread)
        return client_sock

    def _serve(self, sock, host: str, behavior: str):
        try:
            raw = b""
            while b"\r\n\r\n" not in raw:
                chunk = sock.recv(4096)
                if not chunk:
                    return
                raw += chunk
            headers = {}
            for line in raw.decode("latin-1").split("\r\n")[1:]:
                if ":" in line:
                    k, v = line.split(":", 1)
                    headers[k.strip().lower()] = v.strip()
            key = headers["sec-websocket-key"]
            accept = base64.b64encode(
                hashlib.sha1(
                    (key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").encode("ascii")
                ).digest()
            ).decode("ascii")
            if behavior == "bad_accept":
                accept = "wrong-accept-value"
            sock.sendall(
                (
                    "HTTP/1.1 101 Switching Protocols\r\n"
                    "Upgrade: websocket\r\n"
                    "Connection: Upgrade\r\n"
                    f"Sec-WebSocket-Accept: {accept}\r\n\r\n"
                ).encode("ascii")
            )
            if behavior == "bad_accept":
                return
            opcode, data = _read_client_ws_frame(sock)
            if opcode != 0x1:
                return
            msg = json.loads(data.decode("utf-8"))
            if msg[0] != "EVENT":
                return
            event = msg[1]
            self.received_events.append((host, event))
            if behavior == "ping_then_ok":
                sock.sendall(_ws_frame(0x9, b"hb"))
                pong_op, pong_payload = _read_client_ws_frame(sock)
                if pong_op == 0xA:
                    self.pongs_received.append((host, pong_payload))
                sock.sendall(
                    _ws_frame(0x1, json.dumps(["NOTICE", "processing"]).encode("utf-8"))
                )
            accepted = behavior in {"ok", "ping_then_ok"}
            reply = ["OK", event["id"], accepted, "" if accepted else "blocked"]
            sock.sendall(_ws_frame(0x1, json.dumps(reply).encode("utf-8")))
        except OSError:
            pass
        finally:
            try:
                sock.close()
            except OSError:
                pass

    def join(self):
        for thread in self._threads:
            thread.join(timeout=2)


class Bip340AndOAuthCryptoTest(unittest.TestCase):
    def test_bip340_official_test_vectors(self):
        # Official BIP-340 vectors #0 and #1 from bitcoin/bips bip-0340/test-vectors.csv
        vectors = [
            (
                "0000000000000000000000000000000000000000000000000000000000000003",
                "F9308A019258C31049344F85F89D5229B531C845836F99B08601F113BCE036F9",
                "0000000000000000000000000000000000000000000000000000000000000000",
                "0000000000000000000000000000000000000000000000000000000000000000",
                "E907831F80848D1069A5371B402410364BDF1C5F8307B0084C55F1CE2DCA8215"
                "25F66A4A85EA8B71E482A74F382D2CE5EBEEE8FDB2172F477DF4900D310536C0",
            ),
            (
                "B7E151628AED2A6ABF7158809CF4F3C762E7160F38B4DA56A784D9045190CFEF",
                "DFF1D77F2A671C5F36183726DB2341BE58FEAE1DA2DECED843240F7B502BA659",
                "0000000000000000000000000000000000000000000000000000000000000001",
                "243F6A8885A308D313198A2E03707344A4093822299F31D0082EFA98EC4E6C89",
                "6896BD60EEAE296DB48A229FF71DFE071BDE413E6D43F917DC8DCF8C78DE3341"
                "8906D11AC976ABCCB20B091292BFF4EA897EFCB639EA871CFA95F6DE339E4B0A",
            ),
        ]
        for sk_hex, expected_pk_hex, aux_hex, msg_hex, expected_sig_hex in vectors:
            sk = bytes.fromhex(sk_hex)
            aux = bytes.fromhex(aux_hex)
            msg = bytes.fromhex(msg_hex)
            pk = nostr_pubkey(sk)
            sig = schnorr_sign(sk, msg, aux_rand=aux)
            self.assertEqual(pk.hex().upper(), expected_pk_hex)
            self.assertEqual(sig.hex().upper(), expected_sig_hex)
            self.assertTrue(schnorr_verify(pk, msg, sig))

    def test_decode_nostr_seckey_bech32_and_hex_and_rejects_bad_inputs(self):
        self.assertEqual(
            decode_nostr_seckey(SYNTHETIC_NSEC_BECH32).hex(),
            SYNTHETIC_NSEC_HEX,
        )
        self.assertEqual(
            decode_nostr_seckey(SYNTHETIC_NSEC_HEX).hex(),
            SYNTHETIC_NSEC_HEX,
        )
        npub = _encode_bech32("npub", bytes.fromhex(SYNTHETIC_NSEC_HEX))
        bad_checksum = SYNTHETIC_NSEC_BECH32[:-1] + (
            "q" if SYNTHETIC_NSEC_BECH32[-1] != "q" else "p"
        )
        for bad in [
            "",
            "not-a-key",
            npub,
            bad_checksum,
            SYNTHETIC_NSEC_BECH32[:10].upper() + SYNTHETIC_NSEC_BECH32[10:],
            "0" * 64,
            "f" * 64,
        ]:
            with self.subTest(bad=bad), self.assertRaises(ValueError):
                decode_nostr_seckey(bad)

    def test_oauth1_header_matches_rfc5849_reference(self):
        header = build_oauth1_header(
            "POST",
            X_TWEETS_URL,
            api_key="ck+1",
            api_secret="cs&2",
            access_token="at/3",
            access_token_secret="ats=4",
            timestamp=1700000000,
            nonce="deadbeef1234",
        )
        self.assertTrue(header.startswith("OAuth "))
        params = dict(
            part.strip().split("=", 1) for part in header[len("OAuth "):].split(",")
        )
        params = {k: urllib.parse.unquote(v.strip('"')) for k, v in params.items()}
        self.assertEqual(params["oauth_consumer_key"], "ck+1")
        self.assertEqual(params["oauth_token"], "at/3")
        self.assertEqual(params["oauth_timestamp"], "1700000000")
        self.assertEqual(params["oauth_nonce"], "deadbeef1234")
        self.assertEqual(params["oauth_signature_method"], "HMAC-SHA1")
        self.assertEqual(params["oauth_version"], "1.0")
        enc = lambda s: urllib.parse.quote(s, safe="-._~")
        param_str = "&".join(
            f"{enc(k)}={enc(v)}"
            for k, v in sorted(
                (k, v) for k, v in params.items() if k != "oauth_signature"
            )
        )
        base = f"POST&{enc(X_TWEETS_URL)}&{enc(param_str)}"
        key = f"{enc('cs&2')}&{enc('ats=4')}"
        expected = base64.b64encode(
            hmac.new(key.encode("ascii"), base.encode("ascii"), hashlib.sha1).digest()
        ).decode("ascii")
        self.assertEqual(params["oauth_signature"], expected)


class FormattingAndLimitsTest(unittest.TestCase):
    def _release(self):
        from release_train.social_announcements import ConfirmedRelease

        return ConfirmedRelease(
            platform="ios",
            channel="app_store",
            version="1.0.52",
            platform_label="iOS",
            store_label="the App Store",
            store_phrase="on the App Store",
            store_url=APP_STORE_URL,
        )

    def test_bluesky_facets_use_exact_utf8_byte_offsets_with_multibyte_unicode(self):
        notes = "Café vibes — smoother loops 🎉 and faster search."
        record = format_bluesky_record(
            self._release(), notes, created_at_iso="2026-12-31T00:00:00Z"
        )
        text = record["text"]
        self.assertLessEqual(len(text), 300)
        encoded = text.encode("utf-8")
        self.assertEqual(len(record["facets"]), 2)
        link_facet, tag_facet = record["facets"]
        self.assertEqual(
            encoded[
                link_facet["index"]["byteStart"] : link_facet["index"]["byteEnd"]
            ].decode("utf-8"),
            APP_STORE_URL,
        )
        self.assertEqual(link_facet["features"][0]["uri"], APP_STORE_URL)
        self.assertEqual(
            encoded[
                tag_facet["index"]["byteStart"] : tag_facet["index"]["byteEnd"]
            ].decode("utf-8"),
            "#Divine",
        )
        self.assertEqual(tag_facet["features"][0]["tag"], "Divine")

    def test_x_post_fits_weighted_280_limit_with_long_emoji_notes(self):
        notes = "🎉 " + ("Smoother looping and better playback across feeds. " * 20)
        text = format_x_post(self._release(), notes)
        self.assertIn(APP_STORE_URL, text)
        self.assertIn("#Divine", text)
        self.assertLessEqual(len(text), 280)

    def test_discord_payload_disables_mentions_and_filters_disabled_features(self):
        payload = format_discord_payload(
            self._release(), "New LiveKit livestream support for everyone!"
        )
        self.assertEqual(payload["allowed_mentions"], {"parse": []})
        desc = payload["embeds"][0]["description"]
        self.assertNotIn("LiveKit", desc)
        self.assertNotIn("livestream", desc.lower())
        self.assertIn("App Store", desc)


class SocialAnnouncementPublisherTest(unittest.TestCase):
    def test_posts_all_four_channels_once_and_is_idempotent_across_ticks(self):
        ledger = make_ledger()
        opener = FakeHttpOpener()
        relays = FakeNostrRelayCluster({"relay1.example": "ping_then_ok", "relay2.example": "ok"})
        source = make_snapshot("READY_FOR_SALE", "1.0.52")
        original = copy.deepcopy(source)

        messages = publish_social_announcements(
            source,
            ALL_SOCIAL_ENV,
            LEVELS,
            ledger=ledger,
            now=1798700000,
            http_opener=opener,
            nostr_connect=relays.connect,
        )
        relays.join()

        self.assertEqual(source, original)
        self.assertEqual(len(messages), 4)
        for dest in ("discord", "bluesky", "x", "nostr"):
            claim_path = announcement_path("ios", "app_store", "1.0.52", dest)
            receipt_path = announcement_receipt_path("ios", "app_store", "1.0.52", dest)
            self.assertIn(claim_path, ledger.files)
            self.assertIn(receipt_path, ledger.files)
            self.assertLess(
                ledger.creates.index(claim_path),
                ledger.creates.index(receipt_path),
            )
            claim = ledger.files[claim_path]
            receipt = ledger.files[receipt_path]
            self.assertEqual(claim["status"], "claimed")
            self.assertEqual(receipt["platform"], "ios")
            self.assertEqual(receipt["version"], "1.0.52")
            self.assertEqual(receipt["destination"], dest)
            serialized = json.dumps({"claim": claim, "receipt": receipt})
            for secret in (
                SYNTHETIC_WEBHOOK,
                "synthetic-bsky-password",
                "synthetic-x-secret",
                "synthetic-x-token-secret",
                SYNTHETIC_NSEC_BECH32,
                SYNTHETIC_NSEC_HEX,
            ):
                self.assertNotIn(secret, serialized)

        # Discord (1) + Bluesky createSession & createRecord (2) + X (1) = 4 HTTP calls
        self.assertEqual(len(opener.requests), 4)
        discord_req = opener.requests[0][0]
        self.assertIn("wait=true", discord_req.full_url)
        self.assertIn("DivineReleaseTrain", discord_req.get_header("User-agent"))
        discord_body = json.loads(discord_req.data)
        self.assertIn("Videos load faster", discord_body["embeds"][0]["description"])

        # Nostr event verified with BIP-340 Schnorr + ping/pong handled
        self.assertEqual(len(relays.received_events), 2)
        self.assertEqual(relays.pongs_received, [("relay1.example", b"hb")])
        expected_pubkey = nostr_pubkey(bytes.fromhex(SYNTHETIC_NSEC_HEX)).hex()
        for _, event in relays.received_events:
            self.assertTrue(verify_nostr_event(event, expected_pubkey))
            self.assertEqual(event["kind"], 1)
            self.assertIn("1.0.52", event["content"])
            self.assertIn("Videos load faster", event["content"])
            self.assertIn(["r", APP_STORE_URL], event["tags"])
        self.assertEqual(
            ledger.files[announcement_receipt_path("ios", "app_store", "1.0.52", "nostr")]["relays_accepted"],
            2,
        )

        # Second hourly tick makes ZERO HTTP or Nostr calls
        second_opener = FakeHttpOpener()
        second_relays = FakeNostrRelayCluster()
        second_messages = publish_social_announcements(
            source,
            ALL_SOCIAL_ENV,
            LEVELS,
            ledger=ledger,
            now=1798703600,
            http_opener=second_opener,
            nostr_connect=second_relays.connect,
        )
        self.assertEqual(second_messages, [])
        self.assertEqual(second_opener.requests, [])
        self.assertEqual(second_relays.received_events, [])

    def test_claim_is_written_before_remote_send_and_ambiguous_outcomes_never_repost(self):
        ledger = make_ledger()
        observed_claim_before_send = []

        def fail_x_only(request, timeout):
            if "discord.com" in request.full_url:
                observed_claim_before_send.append(
                    announcement_path("ios", "app_store", "1.0.52", "discord") in ledger.files
                )
            elif request.full_url == X_TWEETS_URL:
                observed_claim_before_send.append(
                    announcement_path("ios", "app_store", "1.0.52", "x") in ledger.files
                )
                return urllib.error.HTTPError(
                    request.full_url, 503, "synthetic-x-secret", {}, io.BytesIO(b"private")
                )
            return FakeHttpOpener().open(request, timeout)

        opener1 = FakeHttpOpener(handler=fail_x_only)
        relays1 = FakeNostrRelayCluster({"relay1.example": "ok", "relay2.example": "reject"})
        messages1 = publish_social_announcements(
            make_snapshot(),
            ALL_SOCIAL_ENV,
            LEVELS,
            ledger=ledger,
            now=1798700000,
            http_opener=opener1,
            nostr_connect=relays1.connect,
        )
        relays1.join()

        self.assertEqual(observed_claim_before_send, [True, True])
        # Claims exist for all 4 destinations; receipts exist for the 3 that succeeded.
        for dest in ("discord", "bluesky", "x", "nostr"):
            self.assertIn(announcement_path("ios", "app_store", "1.0.52", dest), ledger.files)
        self.assertIn(announcement_receipt_path("ios", "app_store", "1.0.52", "discord"), ledger.files)
        self.assertIn(announcement_receipt_path("ios", "app_store", "1.0.52", "bluesky"), ledger.files)
        self.assertIn(announcement_receipt_path("ios", "app_store", "1.0.52", "nostr"), ledger.files)
        self.assertNotIn(announcement_receipt_path("ios", "app_store", "1.0.52", "x"), ledger.files)
        self.assertEqual(
            ledger.files[announcement_receipt_path("ios", "app_store", "1.0.52", "nostr")]["relays_accepted"],
            1,
        )
        joined = " ".join(messages1)
        self.assertIn("HTTP 503", joined)
        self.assertIn("claim recorded to prevent duplicate posts", joined)
        self.assertNotIn("will retry next tick", joined)
        self.assertNotIn("synthetic-x-secret", joined)

        # Second hourly tick makes ZERO calls (ambiguous X failure stays held by claim).
        opener2 = FakeHttpOpener()
        relays2 = FakeNostrRelayCluster()
        messages2 = publish_social_announcements(
            make_snapshot(),
            ALL_SOCIAL_ENV,
            LEVELS,
            ledger=ledger,
            now=1798703600,
            http_opener=opener2,
            nostr_connect=relays2.connect,
        )
        self.assertEqual(messages2, [])
        self.assertEqual(opener2.requests, [])
        self.assertEqual(relays2.received_events, [])

    def test_post_acceptance_read_timeout_does_not_duplicate_on_next_tick(self):
        ledger = make_ledger()

        class DropOnReadResponse:
            status = 200

            def __enter__(self):
                return self

            def __exit__(self, *exc):
                return False

            def read(self, size=-1):
                raise TimeoutError("read timed out after server accepted POST")

        opener1 = FakeHttpOpener(handler=lambda req, timeout: DropOnReadResponse())
        msgs1 = publish_social_announcements(
            make_snapshot(),
            {"DISCORD_RELEASE_WEBHOOK_URL": SYNTHETIC_WEBHOOK},
            LEVELS,
            ledger=ledger,
            now=1798700000,
            http_opener=opener1,
        )
        self.assertEqual(len(opener1.requests), 1)
        self.assertIn(announcement_path("ios", "app_store", "1.0.52", "discord"), ledger.files)
        self.assertNotIn(
            announcement_receipt_path("ios", "app_store", "1.0.52", "discord"), ledger.files
        )
        self.assertIn("claim recorded to prevent duplicate posts", " ".join(msgs1))

        # Next hourly tick sees the durable claim and makes ZERO requests.
        opener2 = FakeHttpOpener()
        msgs2 = publish_social_announcements(
            make_snapshot(),
            {"DISCORD_RELEASE_WEBHOOK_URL": SYNTHETIC_WEBHOOK},
            LEVELS,
            ledger=ledger,
            now=1798703600,
            http_opener=opener2,
        )
        self.assertEqual(msgs2, [])
        self.assertEqual(opener2.requests, [])

    def test_ledger_write_failure_or_concurrent_claim_blocks_posting_across_ticks(self):
        ledger = make_ledger()
        ledger.create_json = Mock(side_effect=LedgerError("read-only token"))
        opener = FakeHttpOpener()
        relays = FakeNostrRelayCluster()

        # Tick 1 and Tick 2 both fail closed before making ANY remote request.
        for ts in (1798700000, 1798703600):
            msgs = publish_social_announcements(
                make_snapshot(),
                ALL_SOCIAL_ENV,
                LEVELS,
                ledger=ledger,
                now=ts,
                http_opener=opener,
                nostr_connect=relays.connect,
            )
            self.assertEqual(len(msgs), 4)
            self.assertIn("could not record durable claim", " ".join(msgs))
        self.assertEqual(opener.requests, [])
        self.assertEqual(relays.received_events, [])

        # Concurrent claim collision (create_json returns False) also skips posting.
        racing_ledger = make_ledger()
        racing_ledger.create_json = Mock(return_value=False)
        msgs_race = publish_social_announcements(
            make_snapshot(),
            {"DISCORD_RELEASE_WEBHOOK_URL": SYNTHETIC_WEBHOOK},
            LEVELS,
            ledger=racing_ledger,
            http_opener=opener,
        )
        self.assertEqual(msgs_race, [])
        self.assertEqual(opener.requests, [])

    def test_fails_closed_when_ledger_missing_or_unreadable(self):
        opener = FakeHttpOpener()
        relays = FakeNostrRelayCluster()

        # Ledger is None
        msgs_none = publish_social_announcements(
            make_snapshot(),
            ALL_SOCIAL_ENV,
            LEVELS,
            ledger=None,
            http_opener=opener,
            nostr_connect=relays.connect,
        )
        self.assertEqual(opener.requests, [])
        self.assertEqual(relays.received_events, [])
        self.assertIn("provenance ledger unavailable", " ".join(msgs_none))

        # Ledger paths() raises LedgerError
        broken_ledger = Mock()
        broken_ledger.paths.side_effect = LedgerError("github api 500")
        msgs_err = publish_social_announcements(
            make_snapshot(),
            ALL_SOCIAL_ENV,
            LEVELS,
            ledger=broken_ledger,
            http_opener=opener,
            nostr_connect=relays.connect,
        )
        self.assertEqual(opener.requests, [])
        self.assertEqual(relays.received_events, [])
        self.assertIn("provenance ledger unavailable", " ".join(msgs_err))

    def test_secondary_receipt_save_failure_is_nonfatal_and_second_tick_does_not_repost(self):
        ledger = make_ledger()
        real_create = ledger.create_json

        def fail_only_receipt(path, record, message):
            if path.endswith(".receipt.json"):
                raise LedgerError("secondary receipt write failed")
            return real_create(path, record, message)

        ledger.create_json = fail_only_receipt
        opener1 = FakeHttpOpener()
        messages1 = publish_social_announcements(
            make_snapshot(),
            {"DISCORD_RELEASE_WEBHOOK_URL": SYNTHETIC_WEBHOOK},
            LEVELS,
            ledger=ledger,
            http_opener=opener1,
        )
        self.assertEqual(len(opener1.requests), 1)
        self.assertIn("outcome receipt could not be saved", " ".join(messages1))
        self.assertIn(announcement_path("ios", "app_store", "1.0.52", "discord"), ledger.files)

        # Second hourly tick sees the durable claim and makes ZERO network calls.
        opener2 = FakeHttpOpener()
        messages2 = publish_social_announcements(
            make_snapshot(),
            {"DISCORD_RELEASE_WEBHOOK_URL": SYNTHETIC_WEBHOOK},
            LEVELS,
            ledger=ledger,
            http_opener=opener2,
        )
        self.assertEqual(messages2, [])
        self.assertEqual(opener2.requests, [])

    def test_unconfirmed_states_dry_run_disabled_levels_and_unconfigured_never_post(self):
        ledger = Mock()
        opener = FakeHttpOpener()
        relays = FakeNostrRelayCluster()

        # Unconfigured env touches neither ledger nor network
        self.assertEqual(
            publish_social_announcements(
                make_snapshot(), {}, LEVELS, ledger=ledger, http_opener=opener, nostr_connect=relays.connect
            ),
            [],
        )
        ledger.paths.assert_not_called()

        # Dry run touches neither ledger nor network
        self.assertEqual(
            publish_social_announcements(
                make_snapshot(), ALL_SOCIAL_ENV, LEVELS, ledger=ledger, dry_run=True,
                http_opener=opener, nostr_connect=relays.connect,
            ),
            [],
        )
        ledger.paths.assert_not_called()

        # Unconfirmed Apple states never post
        for state in (
            "WAITING_FOR_REVIEW",
            "IN_REVIEW",
            "PENDING_APPLE_RELEASE",
            "PENDING_DEVELOPER_RELEASE",
            "PROCESSING_FOR_DISTRIBUTION",
            "REJECTED",
            "REMOVED_FROM_SALE",
            "IN_BETA_TESTING",
        ):
            with self.subTest(state=state):
                self.assertEqual(
                    publish_social_announcements(
                        make_snapshot(state=state),
                        ALL_SOCIAL_ENV,
                        LEVELS,
                        ledger=MemoryLedgerStore(),
                        http_opener=opener,
                        nostr_connect=relays.connect,
                    ),
                    [],
                )

        # Disabled levels & snapshot error never post
        self.assertEqual(
            publish_social_announcements(
                make_snapshot(),
                ALL_SOCIAL_ENV,
                {"ios": "testflight", "macos": "off", "android": "off"},
                ledger=MemoryLedgerStore(),
                http_opener=opener,
                nostr_connect=relays.connect,
            ),
            [],
        )
        errored = make_snapshot()
        errored["ios"]["error"] = "apple timeout"
        self.assertEqual(
            publish_social_announcements(
                errored,
                ALL_SOCIAL_ENV,
                LEVELS,
                ledger=MemoryLedgerStore(),
                http_opener=opener,
                nostr_connect=relays.connect,
            ),
            [],
        )
        self.assertEqual(opener.requests, [])
        self.assertEqual(relays.received_events, [])

    def test_android_and_macos_confirmed_releases_and_provenance_sha_lookup(self):
        # macOS release resolves SHA from provenance record + prelaunch release-notes bundle
        macos_bundle = release_notes_bundle(platform="macos", source=SYNTHETIC_SHA)
        macos_bundle["app_store"] = [{"language": "en-US", "text": "Mac desktop playback is smoother."}]
        android_bundle = release_notes_bundle(platform="android", source=SYNTHETIC_SHA)
        ledger = MemoryLedgerStore({
            "releases/macos/1.0.52+2052.json": {"build_source_commit": SYNTHETIC_SHA},
            f"release-notes/macos-prelaunch/{SYNTHETIC_SHA}/{'b' * 40}.json": macos_bundle,
            f"release-notes/android/{SYNTHETIC_SHA}/{'b' * 40}.json": android_bundle,
        })
        source = make_snapshot(state="WAITING_FOR_REVIEW", version="1.0.52")
        source["macos"]["versions"] = [
            {"id": "m1", "version": "1.0.52", "state": "READY_FOR_DISTRIBUTION", "build_number": 2052}
        ]
        opener = FakeHttpOpener()
        messages = publish_social_announcements(
            source,
            {"DISCORD_RELEASE_WEBHOOK_URL": SYNTHETIC_WEBHOOK},
            {"ios": "app-store", "macos": "app-store", "android": "production"},
            ledger=ledger,
            play_availability=ConfirmedPlay("1.0.52"),
            http_opener=opener,
        )
        self.assertEqual(len(opener.requests), 2)
        payloads = [json.loads(req.data) for req, _ in opener.requests]
        self.assertIn("macOS", payloads[0]["embeds"][0]["title"])
        self.assertIn("Mac desktop playback", payloads[0]["embeds"][0]["description"])
        self.assertEqual(payloads[0]["embeds"][0]["url"], APP_STORE_URL)
        self.assertIn("Android", payloads[1]["embeds"][0]["title"])
        self.assertIn("Search for a friend.", payloads[1]["embeds"][0]["description"])
        self.assertEqual(payloads[1]["embeds"][0]["url"], GOOGLE_PLAY_URL)
        self.assertEqual(len(messages), 2)

    def test_invalid_urls_and_partial_credentials_are_rejected_safely(self):
        opener = FakeHttpOpener()
        relays = FakeNostrRelayCluster()
        ledger = make_ledger()

        # Invalid Discord webhook hosts/schemes/queries never send requests
        for bad_webhook in (
            "http://discord.com/api/webhooks/123/abc",
            "https://evil.example/api/webhooks/123/abc",
            "https://user:pass@discord.com/api/webhooks/123/abc",
            "https://discord.com/api/webhooks/123/abc?foo=bar",
            "https://discord.com/api/other/123/abc",
        ):
            msgs = publish_social_announcements(
                make_snapshot(),
                {"DISCORD_RELEASE_WEBHOOK_URL": bad_webhook},
                LEVELS,
                ledger=ledger,
                http_opener=opener,
            )
            self.assertIn("invalid configuration", " ".join(msgs))
            self.assertNotIn(bad_webhook, " ".join(msgs))

        # Invalid Bluesky PDS URL
        msgs_bsky = publish_social_announcements(
            make_snapshot(),
            {
                "BLUESKY_HANDLE": "divine.bsky.social",
                "BLUESKY_APP_PASSWORD": "secret-bsky-password",
                "BLUESKY_PDS_URL": "http://insecure.example",
            },
            LEVELS,
            ledger=ledger,
            http_opener=opener,
        )
        self.assertIn("invalid configuration", " ".join(msgs_bsky))
        self.assertNotIn("secret-bsky-password", " ".join(msgs_bsky))

        # Invalid Nostr relay URL
        msgs_nostr = publish_social_announcements(
            make_snapshot(),
            {
                "NOSTR_RELEASE_NSEC": SYNTHETIC_NSEC_BECH32,
                "NOSTR_RELEASE_RELAYS": "ws://insecure.example",
            },
            LEVELS,
            ledger=ledger,
            nostr_connect=relays.connect,
        )
        self.assertIn("invalid configuration", " ".join(msgs_nostr))
        self.assertNotIn(SYNTHETIC_NSEC_BECH32, " ".join(msgs_nostr))

        # Partial credentials emit safe incomplete-config warning without touching network
        msgs_partial = publish_social_announcements(
            make_snapshot(),
            {"BLUESKY_HANDLE": "divine.bsky.social", "X_API_KEY": "secret-x-key"},
            LEVELS,
            ledger=ledger,
            http_opener=opener,
        )
        joined = " ".join(msgs_partial)
        self.assertIn("bluesky", joined)
        self.assertIn("x", joined)
        self.assertNotIn("secret-x-key", joined)
        self.assertEqual(opener.requests, [])
        self.assertEqual(relays.received_events, [])
        # Invalid local config never writes a durable claim, so fixing it later posts cleanly.
        self.assertEqual(ledger.creates, [])
        fixed_msgs = publish_social_announcements(
            make_snapshot(),
            {"DISCORD_RELEASE_WEBHOOK_URL": SYNTHETIC_WEBHOOK},
            LEVELS,
            ledger=ledger,
            http_opener=opener,
        )
        self.assertEqual(len(opener.requests), 1)
        self.assertIn("-> discord", " ".join(fixed_msgs))

    def test_discord_thread_id_is_preserved_and_nostr_all_reject_holds_claim(self):
        ledger = make_ledger()
        opener = FakeHttpOpener()
        relays = FakeNostrRelayCluster({"relay1.example": "reject", "relay2.example": "bad_accept"})
        msgs = publish_social_announcements(
            make_snapshot(),
            {
                "DISCORD_RELEASE_WEBHOOK_URL": SYNTHETIC_WEBHOOK + "?thread_id=987654321",
                "NOSTR_RELEASE_NSEC": SYNTHETIC_NSEC_HEX,
                "NOSTR_RELEASE_RELAYS": "wss://relay1.example,wss://relay2.example",
            },
            LEVELS,
            ledger=ledger,
            http_opener=opener,
            nostr_connect=relays.connect,
        )
        relays.join()
        self.assertIn("thread_id=987654321", opener.requests[0][0].full_url)
        self.assertIn("wait=true", opener.requests[0][0].full_url)
        self.assertIn(announcement_path("ios", "app_store", "1.0.52", "discord"), ledger.files)
        self.assertIn(announcement_receipt_path("ios", "app_store", "1.0.52", "discord"), ledger.files)
        self.assertIn(announcement_path("ios", "app_store", "1.0.52", "nostr"), ledger.files)
        self.assertNotIn(announcement_receipt_path("ios", "app_store", "1.0.52", "nostr"), ledger.files)
        self.assertIn("claim recorded to prevent duplicate posts", " ".join(msgs))

    def test_http_auth_failures_are_redacted_and_hold_claim(self):
        def auth_fail(request, timeout):
            return urllib.error.HTTPError(
                request.full_url, 401, "synthetic-bsky-password", {}, io.BytesIO(b"secret body")
            )

        msgs = publish_social_announcements(
            make_snapshot(),
            {
                "BLUESKY_HANDLE": "divine.video",
                "BLUESKY_APP_PASSWORD": "synthetic-bsky-password",
                "BLUESKY_PDS_URL": "https://pds.example",
            },
            LEVELS,
            ledger=make_ledger(),
            http_opener=FakeHttpOpener(handler=auth_fail),
        )
        joined = " ".join(msgs)
        self.assertIn("HTTP 401", joined)
        self.assertIn("check credentials", joined)
        self.assertIn("claim recorded to prevent duplicate posts", joined)
        self.assertNotIn("will retry", joined)
        self.assertNotIn("synthetic-bsky-password", joined)
        self.assertNotIn("secret body", joined)


class CoordinatorAndWorkflowIntegrationTest(unittest.TestCase):
    def test_runner_invokes_social_announcements_and_records_receipts(self):
        from release_train import runner

        source = make_snapshot("READY_FOR_SALE", "1.0.52")
        source.update(now=100, cm=[], changes={}, candidate=None)
        source["ios"].update(builds=[], group_valid=True, review_submissions=[])
        source["android"].update(internal=[], lifecycle_complete=True, managed_publishing=False)
        source["android"]["production"][0]["status"] = "completed"

        ledger = make_ledger()
        ledger.files["releases/ios/1.0.52+1052.json"] = {"source_sha": SYNTHETIC_SHA}
        runtime = Mock()
        runtime.snapshot.return_value = source
        runtime.store.load.return_value = {}
        runtime.ledger = ledger
        runtime.audit_observations.return_value = []

        env = {
            "DISCORD_RELEASE_WEBHOOK_URL": SYNTHETIC_WEBHOOK,
            "GITHUB_REF": "refs/heads/main",
            "GITHUB_EVENT_NAME": "schedule",
            "GITHUB_REPOSITORY": "synthetic/repository",
            "GITHUB_WORKFLOW_REF": "synthetic/repository/.github/workflows/release_train.yml@refs/heads/main",
            "GITHUB_SHA": SYNTHETIC_SHA,
            "GITHUB_WORKFLOW_SHA": SYNTHETIC_SHA,
            "RELEASE_TRAIN_IOS": "app-store",
            "RELEASE_TRAIN_ANDROID": "production",
            "RELEASE_DRY_RUN": "false",
        }
        opener = FakeHttpOpener()
        with (
            patch.object(runner, "Runtime", return_value=runtime),
            patch.object(runner.subprocess, "check_output", return_value=SYNTHETIC_SHA),
            patch.object(runner, "reconcile"),
            patch("urllib.request.build_opener", return_value=opener),
            patch("sys.stdout", new_callable=io.StringIO) as output,
        ):
            self.assertEqual(runner.main(env), 0, output.getvalue())
            self.assertIn(
                "Release announcement posted: ios:app_store 1.0.52 -> discord.",
                output.getvalue(),
            )
            self.assertNotIn(SYNTHETIC_WEBHOOK, output.getvalue())
            self.assertIn(
                announcement_path("ios", "app_store", "1.0.52", "discord"),
                ledger.files,
            )
            self.assertIn(
                announcement_receipt_path("ios", "app_store", "1.0.52", "discord"),
                ledger.files,
            )

    def test_release_train_workflow_wires_all_social_announcement_env_vars(self):
        workflow = json.loads(
            subprocess.check_output(
                [
                    "ruby",
                    "-ryaml",
                    "-rjson",
                    "-e",
                    "print JSON.generate(YAML.load_file(ARGV[0]))",
                    str(ROOT / ".github/workflows/release_train.yml"),
                ],
                text=True,
            )
        )
        step_env = workflow["jobs"]["tick"]["steps"][-1]["env"]
        expected = {
            "DISCORD_RELEASE_WEBHOOK_URL": "${{ secrets.DISCORD_RELEASE_WEBHOOK_URL }}",
            "BLUESKY_HANDLE": "${{ vars.BLUESKY_HANDLE }}",
            "BLUESKY_APP_PASSWORD": "${{ secrets.BLUESKY_APP_PASSWORD }}",
            "BLUESKY_PDS_URL": "${{ vars.BLUESKY_PDS_URL }}",
            "X_API_KEY": "${{ secrets.X_API_KEY }}",
            "X_API_SECRET": "${{ secrets.X_API_SECRET }}",
            "X_ACCESS_TOKEN": "${{ secrets.X_ACCESS_TOKEN }}",
            "X_ACCESS_TOKEN_SECRET": "${{ secrets.X_ACCESS_TOKEN_SECRET }}",
            "NOSTR_RELEASE_NSEC": "${{ secrets.NOSTR_RELEASE_NSEC }}",
            "NOSTR_RELEASE_RELAYS": "${{ vars.NOSTR_RELEASE_RELAYS }}",
        }
        for key, value in expected.items():
            self.assertEqual(step_env.get(key), value)


if __name__ == "__main__":
    unittest.main()
