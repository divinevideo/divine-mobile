import contextlib
import io
import json
import sys
import unittest
from pathlib import Path


sys.path.insert(
    0, str(Path(__file__).resolve().parents[3] / "local_stack" / "seed")
)

from relay_reply import wait_for_ok


EVENT_A = "a" * 64
EVENT_B = "b" * 64


class _FakeConnection:
    """Replays relay frames in order, then times out like a silent relay."""

    def __init__(self, *frames: list) -> None:
        self._frames = [json.dumps(frame) for frame in frames]

    def recv(self, timeout: float) -> str:
        if not self._frames:
            raise TimeoutError("no frame within timeout")
        return self._frames.pop(0)


class WaitForOkTest(unittest.TestCase):
    def test_skips_the_sign_in_challenge_before_an_accepted_and_a_rejected_publish(
        self,
    ) -> None:
        connection = _FakeConnection(
            ["AUTH", "challenge"],
            ["OK", EVENT_A, True, ""],
            ["OK", EVENT_B, False, "blocked: rejected by policy"],
        )

        self.assertEqual(
            wait_for_ok(connection.recv, EVENT_A, timeout=10), (True, "")
        )
        self.assertEqual(
            wait_for_ok(connection.recv, EVENT_B, timeout=10),
            (False, "blocked: rejected by policy"),
        )

    def test_skips_a_notice_and_an_ok_for_another_event(self) -> None:
        connection = _FakeConnection(
            ["NOTICE", "slow down"],
            ["OK", EVENT_B, True, ""],
            ["OK", EVENT_A, True, "duplicate: already have this event"],
        )

        with contextlib.redirect_stderr(io.StringIO()) as stderr:
            result = wait_for_ok(connection.recv, EVENT_A, timeout=10)

        self.assertEqual(result, (True, "duplicate: already have this event"))
        self.assertIn("slow down", stderr.getvalue())

    def test_times_out_when_only_other_frames_arrive(self) -> None:
        connection = _FakeConnection(["AUTH", "challenge"], ["OK", EVENT_B, True, ""])

        with contextlib.redirect_stderr(io.StringIO()):
            with self.assertRaises(TimeoutError):
                wait_for_ok(connection.recv, EVENT_A, timeout=10)

    def test_times_out_once_the_deadline_passes_while_frames_keep_arriving(
        self,
    ) -> None:
        def endless_challenges(timeout: float) -> str:
            self.assertGreater(timeout, 0)
            return json.dumps(["AUTH", "challenge"])

        with self.assertRaises(TimeoutError):
            wait_for_ok(endless_challenges, EVENT_A, timeout=0.05)


if __name__ == "__main__":
    unittest.main()
