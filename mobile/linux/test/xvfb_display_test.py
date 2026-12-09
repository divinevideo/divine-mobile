#!/usr/bin/env python3
"""Startup coordination controls using a real Linux Xvfb server."""
import ctypes
import ctypes.util
from pathlib import Path
import shutil
import sys
import tempfile
import unittest

from xvfb_display import XvfbStartupError, xvfb_display


class XvfbDisplayTest(unittest.TestCase):
    def delayed_server(self, directory):
        wrapper = Path(directory) / "delayed_xvfb.py"
        wrapper.write_text(
            "import os, sys, time\n"
            "time.sleep(1.5)\n"
            f"os.execv({shutil.which('Xvfb')!r}, "
            f"[{shutil.which('Xvfb')!r}, *sys.argv[1:]])\n"
        )
        return [sys.executable, str(wrapper)]

    def test_delayed_real_server_waits_for_its_ready_notification(self):
        # 1.5s exceeds the removed shell loop's ~1s fall-through boundary.
        with tempfile.TemporaryDirectory() as directory:
            with xvfb_display(command=self.delayed_server(directory)) as display:
                x11 = ctypes.CDLL(ctypes.util.find_library("X11"))
                x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
                x11.XOpenDisplay.restype = ctypes.c_void_p
                x11.XCloseDisplay.argtypes = [ctypes.c_void_p]
                connection = x11.XOpenDisplay(display.encode("ascii"))
                self.assertTrue(connection, "real Xvfb was not ready for a client")
                x11.XCloseDisplay(connection)

    def test_failed_real_server_keeps_its_startup_diagnostic(self):
        with self.assertRaises(XvfbStartupError) as failure:
            with xvfb_display(command=["Xvfb", "--divine-invalid-startup-option"]):
                self.fail("a failed server was admitted as ready")
        self.assertIn("readiness pipe", str(failure.exception))
        self.assertIn("Unrecognized option", str(failure.exception))
        self.assertIn("--divine-invalid-startup-option", str(failure.exception))

    def test_startup_deadline_stops_a_server_that_never_announced_readiness(self):
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaisesRegex(XvfbStartupError, "startup deadline"):
                with xvfb_display(
                    command=self.delayed_server(directory), startup_timeout=0.1
                ):
                    self.fail("a server without a ready notification was admitted")


if __name__ == "__main__":
    unittest.main(verbosity=2)
