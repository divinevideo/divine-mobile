#!/usr/bin/env bash
# ABOUTME: Starts (or reuses) the local Docker stack, boots this run's own iOS simulator, and installs a LOCAL debug build.
# ABOUTME: Usage: bash sim_up.sh <worktree-root> [device type]; prints UDID=, BUNDLE_ID=, STACK_STARTED= and MASTER_KEY_CREATED=.
set -euo pipefail

ROOT="$(cd "${1:?usage: sim_up.sh <worktree-root> [device type]}" && pwd)"
# Whether this run wrote local_stack/master.key: no, copied or generated.
# SKILL.md step 9 removes a copied one once the stack is down.
MASTER_KEY_CREATED=no
DEVICE_TYPE="${2:-iPhone 16 Pro}"
SIM_NAME="pr-screenshots-$(basename "$ROOT")"
LOG_DIR="${SCRATCH:?set SCRATCH to the scratch folder for this run, see SKILL.md}"

# The seeder bakes this into the media URLs it mints; the iOS simulator reaches
# the stack on localhost.
export BLOSSOM_PUBLIC_URL=http://localhost:43003
COMPOSE_FILE="$ROOT/local_stack/docker-compose.yml"

command -v python3 > /dev/null || { echo "error: sim_up.sh needs python3 on PATH" >&2; exit 1; }

# A hung Docker Desktop answers no API call, so every docker command below,
# including those run while holding the stack lock, would wait forever. The
# docker CLI is a Go program, and Go ignores SIGALRM, so an alarm cannot stop
# it; Python's subprocess timeout kills it instead.
docker_rc=0
python3 -I -c 'import subprocess, sys
with open(sys.argv[1], "w") as log:
    try: rc = subprocess.run(["docker", "info"], stdout=subprocess.DEVNULL, stderr=log, timeout=20).returncode
    except FileNotFoundError: rc = 127
    except subprocess.TimeoutExpired: rc = 124
sys.exit(rc)' "$LOG_DIR/docker-info.log" || docker_rc=$?
case "$docker_rc" in
  0) ;;
  124)
    echo "error: Docker is not answering within 20s. Restart Docker Desktop (quit it; if com.docker.backend lingers, pkill -TERM -f com.docker.backend; then open -a Docker) and run sim_up.sh again" >&2
    exit 1 ;;
  127)
    echo "error: sim_up.sh needs docker on PATH" >&2
    exit 1 ;;
  *)
    echo "error: docker info failed. If Docker Desktop is not running, start it (open -a Docker), wait for it, and run sim_up.sh again. docker info said:" >&2
    tail -n 3 "$LOG_DIR/docker-info.log" >&2 || true
    exit 1 ;;
esac

# Two runs that both find no stack would both start one, each recreating the
# other's containers, so the check and the start hold a machine-wide lock.
# It is a kernel flock on fd 9, released when every holder of the fd has closed
# it or died. up.sh and the tuning run inherit the fd, so killing this script
# mid-start does not free the lock while the start it began is still running.
STACK_LOCK=/tmp/pr-screenshots-stack.lock
exec 9>> "$STACK_LOCK" \
  || { echo "error: cannot open $STACK_LOCK; if it is a directory or another user's file, remove it" >&2; exit 1; }
# Exit 75 means another run holds the lock; anything else is a real failure.
lock_rc=0
python3 -I -c 'import fcntl, sys
try: fcntl.flock(9, fcntl.LOCK_EX | fcntl.LOCK_NB)
except BlockingIOError: sys.exit(75)' || lock_rc=$?
if [ "$lock_rc" -eq 75 ]; then
  echo "Waiting for another sim_up.sh to finish starting the stack..."
  python3 -I -c 'import fcntl; fcntl.flock(9, fcntl.LOCK_EX)'
elif [ "$lock_rc" -ne 0 ]; then
  echo "error: could not lock $STACK_LOCK" >&2
  exit 1
fi

# Every worktree's local_stack is the same compose project, so a stack another
# session started is shared: reuse it rather than recreate its containers.
# Docker answered above, so a failing `ps` falls through to up.sh, which
# reports it.
RUNNING_SERVICES=$(docker compose -f "$COMPOSE_FILE" ps --status running --services 2>/dev/null 9>&- || true)
if grep -qx funnelcake-proxy <<<"$RUNNING_SERVICES"; then
  STACK_STARTED=no
  echo "Reusing the local stack that is already running; leave it up at cleanup."
  PAUSED_SERVICES=$(docker compose -f "$COMPOSE_FILE" ps --status paused --services 2>/dev/null 9>&- || true)
  [ -z "$PAUSED_SERVICES" ] \
    || echo "warning: paused in the shared stack: $(paste -sd " " - <<<"$PAUSED_SERVICES"); another run may be mid-shot" >&2
  # A reused stack runs the local_stack of the checkout that started it, so
  # compare that checkout's committed local_stack with this branch's.
  PROXY_ID=$(docker compose -f "$COMPOSE_FILE" ps -q funnelcake-proxy 2>/dev/null 9>&- || true)
  RUNNING_DIR=$(docker inspect --format '{{ index .Config.Labels "com.docker.compose.project.working_dir" }}' "$PROXY_ID" 2>/dev/null 9>&- || true)
  if [ -n "$RUNNING_DIR" ]; then
    RUNNING_TREE=$(git -C "$RUNNING_DIR" rev-parse HEAD:local_stack 2>/dev/null || true)
    OUR_TREE=$(git -C "$ROOT" rev-parse HEAD:local_stack 2>/dev/null || true)
    [ -z "$RUNNING_TREE" ] || [ "$RUNNING_TREE" = "$OUR_TREE" ] \
      || echo "warning: the running stack was started from $RUNNING_DIR, whose local_stack/ differs from this branch's. If the screenshots depend on local_stack/, stop the stack only when nobody else is using it (SKILL.md step 9), then run sim_up.sh again" >&2
  fi
else
  STACK_STARTED=yes
  # Keycast mounts the gitignored local_stack/master.key, which only setup.sh
  # writes, and setup.sh also insists on adb. Without the file Docker mounts a
  # directory, Keycast dies and up.sh exits before its tuning and seed steps.
  # Prefer the main checkout's key: every worktree shares one Keycast database.
  KEY="$ROOT/local_stack/master.key"
  if [ ! -f "$KEY" ]; then
    [ ! -d "$KEY" ] || rmdir "$KEY"
    MAIN_KEY="$(git -C "$ROOT" worktree list --porcelain | sed -n '1s/^worktree //p')/local_stack/master.key"
    # Decided before the write: in the main checkout KEY and MAIN_KEY are one file.
    if [ -f "$MAIN_KEY" ]; then MASTER_KEY_CREATED=copied; else MASTER_KEY_CREATED=generated; fi
    # The key encrypts Keycast's data, so only this user may read it.
    (umask 077; if [ "$MASTER_KEY_CREATED" = copied ]; then cp "$MAIN_KEY" "$KEY"; else openssl rand 32 | base64 > "$KEY"; fi)
    # Printed now as well as at the end, so a run that fails below still
    # reports the key it left behind.
    echo "MASTER_KEY_CREATED=$MASTER_KEY_CREATED"
    if [ "$MASTER_KEY_CREATED" = generated ] && docker volume inspect local_stack_keycast-pg-data > /dev/null 2>&1 9>&-; then
      echo "warning: generated a new Keycast master.key, but the existing Keycast database volume was made with another key, so Keycast may fail to read it. Device-only accounts never call Keycast; email sign-in does" >&2
    fi
  fi

  echo "Starting local stack (log: $LOG_DIR/stack.log)..."
  if ! bash "$ROOT/local_stack/up.sh" > "$LOG_DIR/stack.log" 2>&1; then
    echo "warning: local_stack/up.sh failed; the end of $LOG_DIR/stack.log:" >&2
    tail -n 15 "$LOG_DIR/stack.log" >&2
  fi
  # Untuned, a video published now stays out of the REST feeds for up to
  # 15 minutes, so a failed up.sh must not skip this step.
  if ! grep -q 'refresh-interval tuning: applied=' "$LOG_DIR/stack.log"; then
    docker compose -f "$COMPOSE_FILE" run --rm funnelcake-local-tuning >> "$LOG_DIR/stack.log" 2>&1 \
      || { echo "error: refresh-interval tuning failed; see $LOG_DIR/stack.log" >&2; exit 1; }
  fi
fi
# :47777 is an nginx proxy that answers 502 while the relay behind it is down,
# so require a 2xx (-f), and retry while the services are still starting. A
# paused container accepts the connection and never answers, hence --max-time.
CURL_READY=(curl -sf --max-time 5 --retry 15 --retry-delay 2 --retry-connrefused -o /dev/null)
STACK_LOG_HINT="see $LOG_DIR/stack.log"
[ "$STACK_STARTED" = yes ] || STACK_LOG_HINT="the stack was already running, so check it with docker compose ps"
"${CURL_READY[@]}" http://localhost:43003/ || { echo "error: Blossom is not answering on :43003; $STACK_LOG_HINT" >&2; exit 1; }
"${CURL_READY[@]}" http://localhost:47777/ || { echo "error: the relay is not answering on :47777; $STACK_LOG_HINT" >&2; exit 1; }
# The stack is up, so a waiting run will now find it and reuse it.
exec 9>&-

# A simulator of this run's own, so clearKeychain, the reinstall and the
# status-bar override never land on a device someone else is using.
UDID=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
name = sys.argv[1]
devices = json.load(sys.stdin)["devices"]
print(next((d["udid"] for runtime in devices.values() for d in runtime if d["name"] == name), ""))
' "$SIM_NAME")
if [ -z "$UDID" ]; then
  UDID=$(xcrun simctl create "$SIM_NAME" "$DEVICE_TYPE") \
    || { echo "error: could not create a '$DEVICE_TYPE' simulator; pass a type from 'xcrun simctl list devicetypes'" >&2; exit 1; }
fi
xcrun simctl bootstatus "$UDID" -b > /dev/null
# Only a person watching needs the window. Xcode 27 replaced Simulator with Device Hub.
open -a DeviceHub 2> /dev/null || open -a Simulator 2> /dev/null || true
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3

echo "Building a LOCAL debug app (log: $LOG_DIR/build.log)..."
cd "$ROOT/mobile"
# A fresh worktree's plugin copy step fails without these directories.
mkdir -p build/ios/SourcePackages build/macos/SourcePackages
mise exec -- flutter pub get > "$LOG_DIR/build.log" 2>&1 \
  || { echo "error: flutter pub get failed; see $LOG_DIR/build.log" >&2; exit 1; }
# The app embeds a Watch app, so Flutter builds only for a named simulator.
build_app() {
  mise exec -- flutter -d "$UDID" build ios --simulator --debug --no-pub --dart-define=DEFAULT_ENV=LOCAL >> "$LOG_DIR/build.log" 2>&1
}
if ! build_app; then
  # On a cold machine or fresh worktree Flutter can leave the generated Swift
  # package below iOS 16. The failed build's scheme pre-action repairs it, so
  # one retry succeeds (.claude/rules/ios_build_troubleshooting.md, cause 3).
  if grep -q 'requires minimum platform version' "$LOG_DIR/build.log"; then
    echo "Build hit the Swift package floor; building again..."
    build_app || { echo "error: build failed twice; see $LOG_DIR/build.log" >&2; exit 1; }
  else
    echo "error: build failed; see $LOG_DIR/build.log" >&2
    exit 1
  fi
fi
xcrun simctl install "$UDID" build/ios/iphonesimulator/Runner.app
BUNDLE_ID=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" build/ios/iphonesimulator/Runner.app/Info.plist)

echo "UDID=$UDID"
echo "BUNDLE_ID=$BUNDLE_ID"
echo "STACK_STARTED=$STACK_STARTED"
echo "MASTER_KEY_CREATED=$MASTER_KEY_CREATED"
