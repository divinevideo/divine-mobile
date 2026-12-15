"""Matching a relay's OK reply to the event it answers.

Standard library only, so the CI configuration tests can import it without the
seeder's dependencies.
"""

import json
import sys
import time
from typing import Callable

Recv = Callable[..., str]


def wait_for_ok(recv: Recv, event_id: str, timeout: float) -> tuple[bool, str]:
    """Read frames until the relay's OK for `event_id`.

    A relay can send other frames first: the NIP-42 challenge it sends on
    connect when sign-in is on, a NOTICE, or an OK for another event. Those
    are skipped rather than taken as this event's reply.

    Returns whether the relay accepted the event, and its message.

    Raises TimeoutError if no OK for `event_id` arrives within `timeout`
    seconds.
    """
    deadline = time.monotonic() + timeout
    while True:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise TimeoutError(f"no OK for event {event_id} within {timeout}s")
        raw = recv(timeout=remaining)
        frame = json.loads(raw)
        if not isinstance(frame, list) or not frame:
            print(f"  Ignoring malformed frame: {raw}", file=sys.stderr)
            continue
        if frame[0] == "OK" and len(frame) >= 3 and frame[1] == event_id:
            message = frame[3] if len(frame) > 3 else ""
            return bool(frame[2]), message
        if frame[0] != "AUTH":
            print(f"  Ignoring frame: {raw}", file=sys.stderr)
