#!/usr/bin/env python3
"""Positive native launch tests; uses only synthetic URI arguments and events."""
import os
import pathlib
import pwd
import subprocess
import sys
import tempfile
import time

binary = sys.argv[1]
application_id = os.environ["DIVINE_LAUNCH_TEST_APPLICATION_ID"]

def wait_for(predicate):
    deadline = time.monotonic() + 10
    while not predicate():
        if time.monotonic() >= deadline:
            raise AssertionError("native launch condition was not reached")
        time.sleep(0.01)

with tempfile.TemporaryDirectory(prefix="divine-launch-") as temporary:
    directory = pathlib.Path(temporary)
    events = directory / "events"
    quit_file = directory / "quit"
    environment = dict(os.environ, DIVINE_LAUNCH_TEST_LOG=str(events),
                       DIVINE_LAUNCH_TEST_QUIT=str(quit_file))
    def lines():
        return events.read_text().splitlines() if events.exists() else []
    def engine_count():
        return lines().count("engine|")
    def launch(*args, env=environment):
        return subprocess.run([binary, *args], env=env, capture_output=True,
                              text=True, timeout=10)
    primary = subprocess.Popen([binary, "divine://test/cold"], env=environment,
                               stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
    try:
        wait_for(lambda: engine_count() == 1)
        wait_for(lambda: "command-line|divine://test/cold" in lines())
        assert launch().returncode == 0
        assert launch("divine://test/warm").returncode == 0
        wait_for(lambda: "command-line|divine://test/warm" in lines())
        assert engine_count() == 1, "repeated activation created another engine"
        assert lines().count("present|") >= 2, "existing window was not presented"
        print("PASS: one engine, cold/warm URI handoff and window activation")

        # Another D-Bus session still shares this Linux user's keyring namespace.
        isolated = subprocess.run(["dbus-run-session", "--", binary,
                                   "divine://test/other-session"],
                                  env=dict(environment, HOME=str(directory / "other-home"),
                                           XDG_DATA_HOME=str(directory / "other-data")),
                                  capture_output=True, text=True, timeout=10)
        assert isolated.returncode != 0, "another session acquired a writer"
        assert "already running in another desktop session" in isolated.stderr
        assert engine_count() == 1
        print("PASS: a separate D-Bus session cannot create a second writer")

        no_bus = dict(environment, DBUS_SESSION_BUS_ADDRESS="unix:path=/nonexistent")
        assert launch("divine://test/no-bus", env=no_bus).returncode != 0
        assert engine_count() == 1
        print("PASS: missing session bus fails closed before a second engine")
    finally:
        quit_file.touch()
        try:
            primary.communicate(timeout=10)
        except subprocess.TimeoutExpired:
            primary.kill()
            primary.communicate()
    assert primary.returncode == 0
    quit_file.unlink()
    restarted = subprocess.Popen([binary, "divine://test/restart"], env=environment,
                                 stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
    try:
        wait_for(lambda: engine_count() == 2)
        wait_for(lambda: "command-line|divine://test/restart" in lines())
        print("PASS: process exit releases the writer lock for restart")
    finally:
        quit_file.touch()
        try:
            restarted.communicate(timeout=10)
        except subprocess.TimeoutExpired:
            restarted.kill()
            restarted.communicate()
    assert restarted.returncode == 0

    # Also exercise a cold launch with no usable session bus. GLib may refuse
    # registration, or operate locally; either outcome must preserve one writer.
    quit_file.unlink()
    no_bus_primary = subprocess.Popen([binary, "divine://test/cold-no-bus"],
                                     env=no_bus, stdout=subprocess.DEVNULL,
                                     stderr=subprocess.PIPE)
    try:
        wait_for(lambda: engine_count() == 3 or no_bus_primary.poll() is not None)
        if no_bus_primary.poll() is None:
            assert engine_count() == 3
            assert launch("divine://test/second-no-bus", env=no_bus).returncode != 0
            assert engine_count() == 3
        else:
            assert no_bus_primary.returncode != 0
            assert engine_count() == 2
        print("PASS: cold launches without D-Bus never admit two writers")
    finally:
        quit_file.touch()
        try:
            no_bus_primary.communicate(timeout=10)
        except subprocess.TimeoutExpired:
            no_bus_primary.kill()
            no_bus_primary.communicate()

    # An unusable lock path must prevent engine startup. Only this disposable
    # container user's synthetic lock is changed, after all owners exited.
    lock = pathlib.Path(pwd.getpwuid(os.geteuid()).pw_dir) / \
        ".local" / "share" / application_id / "storage-writer.lock"
    saved_lock = lock.with_suffix(".saved")
    lock.rename(saved_lock)
    try:
        lock.mkdir()
        before = engine_count()
        refused = launch("divine://test/unavailable-lock")
        assert refused.returncode != 0
        assert "Could not open the Linux storage lock" in refused.stderr
        assert engine_count() == before
        print("PASS: unavailable storage lock prevents engine startup")
    finally:
        lock.rmdir()
        saved_lock.rename(lock)

    lock.unlink()
    lock.parent.rmdir()
