# Linux launch and storage ownership

Linux supports one Divine engine per OS user. Launching Divine again in the
same desktop session presents the existing window and forwards its URI through
the existing `gtk/application` and `app_links_linux` path. Starting another
desktop session does not start another writer; it reports that the existing
window should be used.

GApplication coordinates ordinary launches over D-Bus. A process-lifetime
advisory lock additionally covers independent or unavailable session buses.
Its location uses the OS account home and application ID, because the secure
storage namespace is shared by that user/application even when XDG profile
directories differ. Failure to acquire the lock stops engine construction.
The lock file is retained: deleting it while an owner runs could create a
second lock inode. The OS releases ownership when the process exits.

## Native launch regression

Desktop CI's Linux job runs `bash linux/test/run_launch_test.sh`. It compiles
the actual runner and writer-lock source against real GTK, GApplication and
D-Bus, with a Flutter view double that observes engine construction and the
native command-line handoff. A synthetic application ID isolates its lock
from a developer's running Divine app. It checks:

- One engine and an existing window presented on repeated launches.
- Cold and warm synthetic URI delivery to the signal used by `app_links_linux`.
- Refusal of another writer on a separate D-Bus session or without a usable bus.
- Restart after process exit and refusal when the lock cannot be opened.

The harness needs Linux, g++, pkg-config, GTK 3 development headers, Python 3,
Xvfb and dbus-run-session. It does not start Dart, read the user's keyring or
contact an account service. The ordinary desktop release build separately
compiles the runner with Flutter and the real plugins.

Xvfb startup waits for its complete `-displayfd` pipe notification. A monotonic
30-second deadline bounds a server that never becomes ready, and an early exit
reports the server's output before cleanup. The harness checks delayed startup
with a real X server, a fatal startup error and the deadline path before running
the six launch assertions. It does not retry or admit an unready display.
