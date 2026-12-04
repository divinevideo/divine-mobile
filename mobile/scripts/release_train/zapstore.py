"""Read Divine's newest published Zapstore release from the Zapstore relay.

The tick runs on a plain runner image, so this is a minimal read-only
WebSocket client: one REQ, collect until EOSE, then close. It never signs or
publishes; signing stays in Codemagic.
"""
from __future__ import annotations

import base64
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
TIMEOUT_SECONDS = 20
MAX_MESSAGE_BYTES = 4 * 1024 * 1024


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


def newest_release(events):
    newest = None
    for event in events:
        tags = [t for t in event.get("tags", []) if isinstance(t, list) and len(t) >= 2]
        versions = [t[1] for t in tags if t[0] == "version"]
        if (event.get("kind") != RELEASE_KIND or event.get("pubkey") != PUBLISHER
                or ["i", APP_ID] not in [t[:2] for t in tags] or len(versions) != 1):
            continue
        try:
            version = parse_version(versions[0])
        except ValueError:
            continue
        if ["d", f"{APP_ID}@{versions[0]}"] not in [t[:2] for t in tags]:
            continue
        if newest is None or version > newest[0]:
            newest = (version, versions[0], event.get("created_at"))
    if newest is None:
        return {"version": None, "created_at": None}
    return {"version": newest[1], "created_at": newest[2]}


def latest_release(connect=_connect):
    """Return Divine's newest Zapstore release, or raise ProviderError."""
    try:
        sock = connect()
    except OSError:
        raise ProviderError("Zapstore relay could not be reached") from None
    try:
        ws = _WebSocket(sock, time.monotonic() + TIMEOUT_SECONDS)
        ws.handshake()
        subscription = "divine"
        ws.send(0x1, json.dumps(["REQ", subscription, {
            "kinds": [RELEASE_KIND], "authors": [PUBLISHER], "#i": [APP_ID]}]).encode())
        events = []
        while True:
            message = json.loads(ws.receive())
            if not isinstance(message, list) or not message:
                continue
            if message[0] == "EVENT" and len(message) == 3 and message[1] == subscription:
                events.append(message[2])
            elif message[0] == "EOSE" and message[1:2] == [subscription]:
                break
            elif message[0] == "CLOSED":
                raise ProviderError("Zapstore relay refused the release query")
        try:
            ws.send(0x1, json.dumps(["CLOSE", subscription]).encode())
        except OSError:
            pass  # The answer is complete; a failed courtesy CLOSE changes nothing.
        return newest_release(events)
    except (OSError, ValueError, UnicodeDecodeError):
        raise ProviderError("Zapstore relay answer could not be read") from None
    finally:
        try:
            sock.close()
        except OSError:
            pass  # Closing a broken socket has nothing left to report.
