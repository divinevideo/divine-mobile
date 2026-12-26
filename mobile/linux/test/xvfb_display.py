#!/usr/bin/env python3
"""Own Xvfb until a command completes, awaiting its displayfd notification."""
import argparse
from contextlib import contextmanager
import os
import selectors
import signal
import subprocess
import sys
import tempfile
import time


class XvfbStartupError(RuntimeError):
    """The server never provided a usable readiness notification."""


def _stop_server(process):
    if process is None or process.poll() is not None:
        return
    try:
        os.killpg(process.pid, signal.SIGTERM)
    except ProcessLookupError:
        pass
    try:
        process.wait(timeout=5)
    except subprocess.TimeoutExpired:
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        process.wait()


def _wait_for_display(ready_fd, startup_timeout):
    deadline = time.monotonic() + startup_timeout
    notification = b""
    with selectors.DefaultSelector() as selector:
        selector.register(ready_fd, selectors.EVENT_READ)
        while True:
            remaining = deadline - time.monotonic()
            if remaining <= 0 or not selector.select(remaining):
                raise XvfbStartupError(
                    f"Xvfb did not announce a display before its "
                    f"{startup_timeout:g}s startup deadline"
                )
            chunk = os.read(ready_fd, 64)
            if not chunk:
                raise XvfbStartupError(
                    "Xvfb closed its readiness pipe before announcing a display"
                )
            notification += chunk
            if b"\n" in notification:
                number = notification.split(b"\n", 1)[0]
                if not number.isdigit():
                    raise XvfbStartupError("Xvfb announced an invalid display number")
                return ":" + number.decode("ascii")
            if len(notification) > 32:
                raise XvfbStartupError("Xvfb announced an invalid display number")


@contextmanager
def xvfb_display(*, command=None, startup_timeout=30):
    """Yield only after real Xvfb reports readiness, then always reap it.

    The deadline bounds a broken startup; it is not a delay or a retry. Server
    output is included in startup failures before temporary files are removed.
    """
    if startup_timeout <= 0:
        raise ValueError("Xvfb startup deadline must be positive")
    read_fd, write_fd = os.pipe()
    process = None
    with tempfile.TemporaryFile() as output:
        try:
            try:
                process = subprocess.Popen(
                    [*(command or ["Xvfb"]), "-displayfd", str(write_fd),
                     "-screen", "0", "1280x720x24"],
                    pass_fds=(write_fd,),
                    stdout=output,
                    stderr=subprocess.STDOUT,
                    start_new_session=True,
                )
            except OSError as error:
                raise XvfbStartupError(f"Could not start Xvfb: {error}") from error
            os.close(write_fd)
            write_fd = None
            display = _wait_for_display(read_fd, startup_timeout)
            os.close(read_fd)
            read_fd = None
            if process.poll() is not None:
                raise XvfbStartupError("Xvfb exited immediately after announcing a display")
            yield display
        except BaseException as error:
            _stop_server(process)
            output.seek(0)
            diagnostic = output.read().decode("utf-8", errors="replace").strip()
            if isinstance(error, XvfbStartupError):
                raise XvfbStartupError(
                    f"{error}\nXvfb output:\n{diagnostic or '(no output)'}"
                ) from error
            if diagnostic:
                print("Xvfb output:\n" + diagnostic, file=sys.stderr)
            raise
        finally:
            _stop_server(process)
            for descriptor in (read_fd, write_fd):
                if descriptor is not None:
                    os.close(descriptor)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", nargs=argparse.REMAINDER)
    arguments = parser.parse_args()
    if not arguments.command:
        parser.error("a command to run on the ready display is required")
    try:
        with xvfb_display() as display:
            subprocess.run(
                arguments.command,
                env=dict(os.environ, DISPLAY=display),
                check=True,
            )
    except XvfbStartupError as error:
        print(error, file=sys.stderr)
        return 1
    except subprocess.CalledProcessError as error:
        return error.returncode
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
