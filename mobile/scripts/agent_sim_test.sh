#!/usr/bin/env bash
# Run one integration_test suite on a simulator made for this run, then delete it.
#
#   agent_sim_test.sh <integration_test/...> [flutter test args...]
#   agent_sim_test.sh --check <integration_test/...>    # would it be accepted?
#   agent_sim_test.sh --make-template <simulator-udid>  # once per Mac, main session
#
# This is the one way a delegated agent may use a device:
# .claude/hooks/agent-device-guard.sh blocks the rest for Claude Code subagents.
# Run it from the worktree that holds the change. A first build takes minutes,
# so give the call a 10-minute timeout.
#
# Each run clones `divine-agent-template`, a simulator with no Divine app and an
# empty keychain. Cloning also skips the ~1 GB of Apple assets that a new
# simulator downloads on first boot. Builds take turns, because concurrent Xcode
# builds corrupt their shared build database; the tests then run side by side.
#
# Exit: flutter's own code, or 64 refused, 69 no template, 75 still busy, 124 timed out.
set -uo pipefail

TEMPLATE="${AGENT_SIM_TEMPLATE:-divine-agent-template}"
PREFIX=divine-agent-run
BUNDLE=co.openvine.app.staging
STATE_DIR="${AGENT_SIM_HOME:-$HOME/.cache/divine-agent-sim}"
MAX="${AGENT_SIM_MAX:-4}"
POLL="${AGENT_SIM_POLL:-2}"
LIMIT="${AGENT_SIM_TIMEOUT:-1800}"     # one build and test, seconds
WAIT_LIMIT="${AGENT_SIM_WAIT:-3600}"   # queueing, seconds
STACK_RE='localHost|local[A-Z][A-Za-z]*Port|(relay|db|http)_helpers\.dart|DEFAULT_ENV=LOCAL|AppEnvironment\.local|localhost:4[0-9]{4}'
REAL_APP_RE='package:openvine/main\.dart'

say() { echo "[agent-sim] $*"; }
die() { local code="$1"; shift; say "$*" >&2; exit "$code"; }

simctl() { xcrun simctl "$@" 8>&- 9>&-; }
devices() { # name-prefix -> "udid name" lines
  simctl list devices -j | jq -r --arg p "$1" '.devices[][] | select(.isAvailable != false and (.name | startswith($p))) | "\(.udid) \(.name)"'
}

kill_tree() { # pid signal, children first
  local child
  for child in $(pgrep -P "$1" 2>/dev/null); do kill_tree "$child" "$2"; done
  kill "-$2" "$1" 2>/dev/null
}
end_tree() { # TERM, then KILL whatever is left after five seconds
  local i=0
  kill -0 "$1" 2>/dev/null || return 0
  kill_tree "$1" TERM
  while kill -0 "$1" 2>/dev/null && [ "$i" -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
  kill_tree "$1" KILL
}
drop_simulator() {
  simctl shutdown "$1" >/dev/null 2>&1
  simctl delete "$1" >/dev/null 2>&1
}

# A killed run cannot clean up after itself, so the next one does. The pid is in
# the simulator's name; its locks were released by the kernel.
reap() {
  local udid name pid orphan
  while read -r udid name; do
    pid="${name#"$PREFIX"-}"
    ps -o command= -p "$pid" 2>/dev/null | grep -q agent_sim_test && continue
    say "removing $name, left by a run that was killed"
    for orphan in $(pgrep -f -- "-d $udid"); do end_tree "$orphan"; done
    drop_simulator "$udid"
  done < <(devices "$PREFIX-")
}

# No third-party app, an empty keychain, and shut down so it can be cloned.
clear_simulator() {
  local apps app
  simctl boot "$1" && simctl bootstatus "$1" >/dev/null || return 1
  apps=$(simctl listapps "$1" | plutil -convert json -o - - | jq -r 'keys[] | select(startswith("com.apple") | not)') || return 1
  for app in $apps; do simctl uninstall "$1" "$app" || return 1; done
  simctl keychain "$1" reset && simctl shutdown "$1"
}
make_template() {
  local src="$1" udid
  [ -z "$(devices "$TEMPLATE")" ] || die 64 "$TEMPLATE already exists"
  udid=$(simctl clone "$src" "$TEMPLATE" | tail -1)
  [ -n "$udid" ] || die 69 "could not clone $src; it has to be shut down first"
  if ! clear_simulator "$udid"; then
    drop_simulator "$udid"
    die 69 "deleted the copy of $src: its apps or keychain could not be cleared"
  fi
  say "$TEMPLATE is ready ($udid)"
}

# The suite and every file it reaches through relative imports, one per line.
sources() {
  local queue="$1" seen="" file next
  while [ -n "$queue" ]; do
    file="${queue%%$'\n'*}"
    case "$queue" in *$'\n'*) queue="${queue#*$'\n'}" ;; *) queue="" ;; esac
    file="$(cd "$(dirname "$file")" 2>/dev/null && pwd)/$(basename "$file")"
    case $'\n'"$seen" in *$'\n'"$file"$'\n'*) continue ;; esac
    [ -f "$file" ] || continue
    seen="$seen$file"$'\n'
    while IFS= read -r next; do
      queue="${queue:+$queue$'\n'}$(dirname "$file")/$next"
    done < <(sed -nE "s/^(import|export|part) '([^':]+\.dart)'.*/\2/p" "$file")
  done
  printf '%s' "$seen"
}

usage() { awk 'NR > 1 { if (/^#/) print; else exit }' "$0"; exit 64; }

[ $# -gt 0 ] || usage
check_only=
case "$1" in
  --make-template) [ $# -eq 2 ] || usage; make_template "$2"; exit ;;
  --check) check_only=1; shift; [ $# -gt 0 ] || usage ;;
  -*) usage ;;
esac

ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || die 64 "run this from your worktree"
[ -f "$ROOT/.git" ] || die 64 "this is the main checkout; run it from the worktree that holds the change"
suite="${1#"$ROOT"/}"; suite="${suite#mobile/}"; shift
case "$suite" in integration_test/*) ;; *) die 64 "only integration_test/ suites need this; run host tests with flutter test" ;; esac
[ -f "$ROOT/mobile/$suite" ] || die 64 "$suite not found in $ROOT/mobile"
reached=()
while IFS= read -r file; do reached+=("$file"); done < <(sources "$ROOT/mobile/$suite")
grep -q 'package:patrol' "$ROOT/mobile/$suite" && die 64 "$suite is a Patrol suite, which this cannot drive; hand it to the main session"
hit=$(grep -lE "$STACK_RE" "${reached[@]}" | head -1)
[ -z "$hit" ] || die 64 "$suite needs the local stack, which every simulator would share (${hit#"$ROOT/mobile/"}); hand it to the main session"
hit=$(grep -lE "$REAL_APP_RE" "${reached[@]}" | head -1)
[ -z "$hit" ] || die 64 "$suite starts the real app against production servers (${hit#"$ROOT/mobile/"}); hand it to the main session"
for arg in "$@"; do
  case "$arg" in -d|-d?*|--device-id|--device-id=*) die 64 "this command picks the device; drop $arg" ;; esac
done
[ -z "$check_only" ] || { say "$suite can run here"; exit 0; }

mkdir -p "$STATE_DIR/logs"
find "$STATE_DIR/logs" -type f -mtime +7 -delete
RESOLVED="$ROOT/mobile/ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
LOG="$STATE_DIR/logs/$(date +%Y%m%d-%H%M%S)-$$.log"
SAVED="$STATE_DIR/logs/$$.resolved"
udid=; test_pid=; building=

end_build() { # Xcode rewrites the tracked Package.resolved; put it back
  [ -n "$building" ] || return 0
  [ -f "$SAVED" ] && { cmp -s "$SAVED" "$RESOLVED" || cp "$SAVED" "$RESOLVED"; rm -f "$SAVED"; }
  building=
  exec 9>&-
}
cleanup() {
  trap - EXIT; trap '' INT TERM HUP
  [ -z "$test_pid" ] || end_tree "$test_pid"
  end_build
  [ -z "$udid" ] || drop_simulator "$udid"
}
trap cleanup EXIT
trap 'exit 129' HUP; trap 'exit 130' INT; trap 'exit 143' TERM

# Wait for "$@" to succeed.
wait_for() {
  local what="$1" told="" until=$((SECONDS + WAIT_LIMIT)); shift
  until "$@"; do
    [ -n "$told" ] || { say "waiting for $what"; told=1; }
    [ "$SECONDS" -lt "$until" ] || die 75 "gave up waiting for $what"
    sleep "$POLL"
  done
}
# Lock an open file descriptor, or fail if another run holds it. The kernel
# drops the lock when the run ends, however it ends.
lock_fd() {
  python3 -c '
import fcntl, sys
try:
    fcntl.flock(int(sys.argv[1]), fcntl.LOCK_EX | fcntl.LOCK_NB)
except BlockingIOError:
    sys.exit(75)' "$1"
  case $? in 0) return 0 ;; 75) return 1 ;; *) die 69 "could not take a lock in $STATE_DIR" ;; esac
}
take_slot() {
  local n
  for n in $(seq "$MAX"); do
    exec 8>"$STATE_DIR/slot.$n"
    lock_fd 8 && return 0
  done
  exec 8>&-
  return 1
}
take_build() { exec 9>"$STATE_DIR/build"; lock_fd 9 && return 0; exec 9>&-; return 1; }
no_other_xcodebuild() { [ -n "${AGENT_SIM_IGNORE_XCODEBUILD:-}" ] || ! pgrep -x xcodebuild >/dev/null; }

reap
template=$(devices "$TEMPLATE" | awk 'NR == 1 { print $1 }')
[ -n "$template" ] || die 69 "no $TEMPLATE simulator; the main session makes one with: $0 --make-template <udid of a shut-down simulator that has finished its first-boot downloads>"

wait_for "a free simulator slot ($MAX at once)" take_slot
wait_for "another agent's build" take_build
wait_for "another session's Xcode build" no_other_xcodebuild
building=1
[ -f "$RESOLVED" ] && cp "$RESOLVED" "$SAVED"

udid=$(simctl clone "$template" "$PREFIX-$$" | tail -1)
[ -n "$udid" ] || die 69 "could not clone $TEMPLATE"
simctl boot "$udid" || die 69 "could not boot $udid"
say "building $suite on $PREFIX-$$ ($udid); full log: $LOG"

started=$SECONDS
# shellcheck disable=SC2086  # FLUTTER may be several words
( cd "$ROOT/mobile" && exec ${FLUTTER:-mise exec -- flutter} test -d "$udid" "$suite" "$@" ) >"$LOG" 2>&1 8>&- 9>&- </dev/null &
test_pid=$!
while kill -0 "$test_pid" 2>/dev/null; do
  if [ -n "$building" ] && simctl get_app_container "$udid" "$BUNDLE" >/dev/null 2>&1; then
    end_build
    say "installed after $((SECONDS - started))s; testing"
  fi
  if [ $((SECONDS - started)) -ge "$LIMIT" ]; then
    tail -40 "$LOG"
    die 124 "timed out after ${LIMIT}s"
  fi
  sleep "$POLL"
done
wait "$test_pid"; code=$?
test_pid=
tail -40 "$LOG"
say "flutter exited $code after $((SECONDS - started))s; full log: $LOG"
exit "$code"
