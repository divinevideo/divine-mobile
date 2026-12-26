"""Read Divine's published Zapstore releases from the Zapstore relay.

The tick runs on a plain runner image, so this is a minimal read-only
WebSocket client and BIP-340 verifier. Only events whose NIP-01 id and
Schnorr signature check out for Divine's key count, so a relay can withhold
releases but cannot invent one. It never signs or publishes; signing stays
in Codemagic.
"""
from __future__ import annotations

import base64
import hashlib
import json
import os
import socket
import ssl
import struct
import time

from release_train.providers import ProviderError
from release_train.versions import parse_version

RELAY_HOST = "relay.zapstore.dev"
APP_ID = "co.openvine.app"
# Divine's Zapstore signing key, as published on every release since 1.0.15.
# Only its events count: anyone can publish a release event naming our app.
PUBLISHER = "c4a39f1291291d452405cd8ddd798c4a29a3858c52cd0d843f1f6852cf17682e"
RELEASE_KIND = 30063
# Far above the releases published so far; the exact-version query below
# does not depend on it.
LATEST_LIMIT = 500
TIMEOUT_SECONDS = 20
# Bounds on one answer. An answer past either bound is unreadable, never
# truncated: a short list would read as "release not published" and re-sign.
MAX_EVENTS = 1000
# Pure-Python verification takes about 25 ms per event.
VERIFY_SECONDS = 40
MAX_MESSAGE_BYTES = 4 * 1024 * 1024

P = 2**256 - 2**32 - 977
N = 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141
G = (0x79BE667EF9DCBBAC55A06295CE870B07029BFCDB2DCE28D959F2815B16F81798,
     0x483ADA7726A3C4655DA4FBFC0E1108A8FD17B448A68554199C47D08FFB10D4B8)


def _add(a, b):
    if a is None:
        return b
    if b is None:
        return a
    if a[0] == b[0] and (a[1] + b[1]) % P == 0:
        return None
    if a == b:
        slope = 3 * a[0] * a[0] * pow(2 * a[1], -1, P) % P
    else:
        slope = (b[1] - a[1]) * pow(b[0] - a[0], -1, P) % P
    x = (slope * slope - a[0] - b[0]) % P
    return x, (slope * (a[0] - x) - a[1]) % P


def _mul(point, scalar):
    result = None
    while scalar:
        if scalar & 1:
            result = _add(result, point)
        point = _add(point, point)
        scalar >>= 1
    return result


def _tagged(tag, message):
    digest = hashlib.sha256(tag.encode()).digest()
    return hashlib.sha256(digest + digest + message).digest()


def schnorr_verify(pubkey, message, signature):
    """BIP-340 verification of a 64-byte signature over a 32-byte message."""
    if len(pubkey) != 32 or len(message) != 32 or len(signature) != 64:
        return False
    x = int.from_bytes(pubkey, "big")
    r = int.from_bytes(signature[:32], "big")
    s = int.from_bytes(signature[32:], "big")
    if x >= P or r >= P or s >= N:
        return False
    y = pow((pow(x, 3, P) + 7) % P, (P + 1) // 4, P)
    if (y * y - x ** 3 - 7) % P:
        return False
    point = (x, y if y % 2 == 0 else P - y)
    e = int.from_bytes(_tagged("BIP0340/challenge", signature[:32] + pubkey + message), "big") % N
    rr = _add(_mul(G, s), _mul(point, N - e))
    return rr is not None and rr[1] % 2 == 0 and rr[0] == r


def event_id(event):
    """NIP-01 id: sha256 of the canonical serialization."""
    data = json.dumps([0, event["pubkey"], event["created_at"], event["kind"],
                       event["tags"], event["content"]],
                      separators=(",", ":"), ensure_ascii=False)
    return hashlib.sha256(data.encode()).hexdigest()


def verified(event, publisher):
    try:
        return (event.get("pubkey") == publisher and event.get("id") == event_id(event)
                and schnorr_verify(bytes.fromhex(publisher), bytes.fromhex(event["id"]),
                                   bytes.fromhex(event.get("sig") or "")))
    except (KeyError, TypeError, ValueError, RecursionError):
        return False


def _connect():
    context = ssl.create_default_context()
    raw = socket.create_connection((RELAY_HOST, 443), timeout=TIMEOUT_SECONDS)
    return context.wrap_socket(raw, server_hostname=RELAY_HOST)


class _WebSocket:
    def __init__(self, sock, deadline):
        self.sock = sock
        self.deadline = deadline
        self.buffer = b""

    def _fill(self, size):
        while len(self.buffer) < size:
            if time.monotonic() > self.deadline:
                raise ProviderError("Zapstore relay did not answer in time")
            chunk = self.sock.recv(65536)
            if not chunk:
                raise ProviderError("Zapstore relay closed the connection")
            self.buffer += chunk
        data, self.buffer = self.buffer[:size], self.buffer[size:]
        return data

    def handshake(self):
        key = base64.b64encode(os.urandom(16)).decode()
        self.sock.sendall((
            f"GET / HTTP/1.1\r\nHost: {RELAY_HOST}\r\nUpgrade: websocket\r\n"
            f"Connection: Upgrade\r\nSec-WebSocket-Key: {key}\r\n"
            "Sec-WebSocket-Version: 13\r\n\r\n").encode())
        while b"\r\n\r\n" not in self.buffer:
            if len(self.buffer) > 65536 or time.monotonic() > self.deadline:
                raise ProviderError("Zapstore relay handshake was malformed")
            chunk = self.sock.recv(4096)
            if not chunk:
                raise ProviderError("Zapstore relay closed the connection")
            self.buffer += chunk
        head, self.buffer = self.buffer.split(b"\r\n\r\n", 1)
        if not head.startswith(b"HTTP/1.1 101"):
            raise ProviderError("Zapstore relay refused the connection")

    def send(self, opcode, data):
        mask = os.urandom(4)
        length = len(data)
        if length < 126:
            head = bytes([0x80 | opcode, 0x80 | length])
        elif length < 65536:
            head = bytes([0x80 | opcode, 0x80 | 126]) + struct.pack(">H", length)
        else:
            head = bytes([0x80 | opcode, 0x80 | 127]) + struct.pack(">Q", length)
        self.sock.sendall(head + mask + bytes(b ^ mask[i % 4] for i, b in enumerate(data)))

    def receive(self):
        """Return the next complete text message, answering control frames."""
        message = b""
        while True:
            first, second = self._fill(2)
            opcode, length = first & 0x0F, second & 0x7F
            if length == 126:
                length = struct.unpack(">H", self._fill(2))[0]
            elif length == 127:
                length = struct.unpack(">Q", self._fill(8))[0]
            if length > MAX_MESSAGE_BYTES or len(message) + length > MAX_MESSAGE_BYTES:
                raise ProviderError("Zapstore relay message exceeded the size limit")
            mask = self._fill(4) if second & 0x80 else b""
            data = self._fill(length)
            if mask:
                data = bytes(b ^ mask[i % 4] for i, b in enumerate(data))
            if opcode == 0x8:
                raise ProviderError("Zapstore relay closed the connection")
            if opcode == 0x9:
                self.send(0xA, data)
                continue
            if opcode == 0xA:
                continue
            message += data
            if first & 0x80:
                return message.decode()


def _release(event, publisher):
    """The (Version, text) this signed Divine release event announces, or None."""
    if not isinstance(event, dict) or event.get("kind") != RELEASE_KIND:
        return None
    raw_tags = event.get("tags")
    if not isinstance(raw_tags, list):
        return None
    tags = [t for t in raw_tags if isinstance(t, list) and len(t) >= 2]
    versions = [t[1] for t in tags if t[0] == "version"]
    if (["i", APP_ID] not in [t[:2] for t in tags] or len(versions) != 1
            or not isinstance(versions[0], str)
            or ["d", f"{APP_ID}@{versions[0]}"] not in [t[:2] for t in tags]):
        return None
    try:
        version = parse_version(versions[0])
    except (ValueError, TypeError):
        return None
    return (version, versions[0]) if verified(event, publisher) else None


def _query(ws, subscription, filters):
    ws.send(0x1, json.dumps(["REQ", subscription, filters]).encode())
    events, seen = [], set()
    while True:
        message = json.loads(ws.receive())
        if not isinstance(message, list) or not message:
            continue
        if message[0] == "EVENT" and len(message) == 3 and message[1] == subscription:
            # The whole event, not its claimed id, so a forged copy reusing a
            # real id cannot displace the real event.
            identity = json.dumps(message[2], sort_keys=True)
            if identity in seen:
                continue
            seen.add(identity)
            events.append(message[2])
            if len(events) > MAX_EVENTS:
                raise ProviderError("Zapstore relay answer exceeded the event limit")
        elif message[0] == "EOSE" and message[1:2] == [subscription]:
            ws.send(0x1, json.dumps(["CLOSE", subscription]).encode())
            return events
        elif message[0] == "CLOSED":
            raise ProviderError("Zapstore relay refused the release query")


def observe(versions=(), connect=_connect, publisher=PUBLISHER):
    """Return Divine's newest signed Zapstore release and which `versions` exist.

    Raises ProviderError when the relay cannot be read. Divine has published
    releases before, so an answer with no valid release is a misread, never
    "nothing published".
    """
    try:
        sock = connect()
    except OSError:
        raise ProviderError("Zapstore relay could not be reached") from None
    started = time.monotonic()
    checked = {}

    def release_of(event):
        if time.monotonic() > started + TIMEOUT_SECONDS + VERIFY_SECONDS:
            raise ProviderError("Zapstore relay answer took too long to verify")
        identity = json.dumps(event, sort_keys=True)
        if identity not in checked:
            checked[identity] = _release(event, publisher)
        return checked[identity]

    try:
        ws = _WebSocket(sock, started + TIMEOUT_SECONDS)
        ws.handshake()
        found = {}
        for event in _query(ws, "divine-latest", {
                "kinds": [RELEASE_KIND], "authors": [publisher], "#i": [APP_ID],
                "limit": LATEST_LIMIT}):
            if release := release_of(event):
                found[release] = event.get("created_at")
        if not found:
            raise ProviderError("Zapstore relay returned no signed Divine release")
        wanted = sorted(set(versions))
        if wanted:
            # Exact lookups do not depend on the relay's newest-first limit.
            for event in _query(ws, "divine-exact", {
                "kinds": [RELEASE_KIND], "authors": [publisher],
                "#d": [f"{APP_ID}@{v}" for v in wanted]}):
                if release := release_of(event):
                    found.setdefault(release, event.get("created_at"))
        newest = max(found)
        present = {text for _, text in found}
        return {"version": newest[1], "created_at": found[newest],
                "has": {v: v in present for v in wanted}}
    except (OSError, ValueError, UnicodeDecodeError, TypeError, RecursionError):
        raise ProviderError("Zapstore relay answer could not be read") from None
    finally:
        try:
            sock.close()
        except OSError:
            pass  # Closing a broken socket has nothing left to report.
