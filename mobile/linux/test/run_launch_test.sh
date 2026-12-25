#!/usr/bin/env bash
# Builds the actual runner against real GTK/GApplication and an engine double.
set -euo pipefail
NATIVE_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d)"
trap 'rm -rf "$BUILD_DIR"' EXIT
TEST_APPLICATION_ID="org.divinevideo.LaunchBoundaryTest.p$$"
sources=("$NATIVE_ROOT/runner/main.cc" "$NATIVE_ROOT/runner/my_application.cc"
         "$NATIVE_ROOT/runner/storage_writer_lock.cc"
         "$NATIVE_ROOT/test/flutter_engine_double.cc")
read -r -a gtk_flags <<< "$(pkg-config --cflags --libs gtk+-3.0)"
g++ -std=c++14 -Wall -Werror -DAPPLICATION_ID="\"$TEST_APPLICATION_ID\"" \
  -I"$NATIVE_ROOT/test/include" -I"$NATIVE_ROOT/runner" \
  "${sources[@]}" "${gtk_flags[@]}" \
  -Wl,--wrap=gtk_window_present -o "$BUILD_DIR/launch-test"
# Startup controls use real Xvfb, including delayed readiness and fatal startup.
PYTHONDONTWRITEBYTECODE=1 python3 "$NATIVE_ROOT/test/xvfb_display_test.py"
# Xvfb supplies only a display. D-Bus coordinates actual independent processes.
DIVINE_LAUNCH_TEST_APPLICATION_ID="$TEST_APPLICATION_ID" \
  python3 "$NATIVE_ROOT/test/xvfb_display.py" \
  dbus-run-session -- python3 "$NATIVE_ROOT/test/launch_test.py" \
  "$BUILD_DIR/launch-test"
