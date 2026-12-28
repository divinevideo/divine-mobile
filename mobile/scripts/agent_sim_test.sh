#!/usr/bin/env bash
# Run one integration_test suite on a simulator made for this run, then delete it.
#
#   agent_sim_test.sh <integration_test/...> [flutter test args...]
#   agent_sim_test.sh --check <integration_test/...>    # would it be accepted?
#   agent_sim_test.sh --make-template <simulator-udid>  # once per Mac, main session
#
# A delegated agent may use a device only through this command. Run it from the
# worktree that holds the change, in the background, and wait for its result: a
# first build takes minutes, and it may have to queue.
#
# Each run clones `divine-agent-template`, a simulator with no third-party app
# and an empty keychain. Make it from one that nobody has signed in on, because
# Safari keeps its data. Cloning also skips the ~1 GB of Apple assets that a new
# simulator downloads on first boot. One build runs at a time: two in the same
# worktree clash over its Xcode build database, and others would only compete
# for the CPU. The tests then run side by side.
#
# Settings and their defaults:
#   AGENT_SIM_MAX=4              simulators at once
#   AGENT_SIM_TIMEOUT=1800       seconds to build and test
#   AGENT_SIM_WAIT=3600          seconds in a queue
#   AGENT_SIM_CALL_TIMEOUT=300   seconds for one simctl call
#   AGENT_SIM_POLL=2             seconds between two checks
#   AGENT_SIM_HOME=~/.cache/divine-agent-sim    locks, logs and run records
#   FLUTTER="mise exec -- flutter"
# Exit: flutter's own code, or 64 refused, 69 could not set the run up, 75 gave
# up waiting, 124 timed out, 129, 130 or 143 stopped by a signal.
set -uo pipefail

TEMPLATE=divine-agent-template
NAME="divine-agent-run-$(date +%Y%m%d-%H%M%S)-$$"
BUNDLE=co.openvine.app.staging
STATE_DIR="${AGENT_SIM_HOME:-$HOME/.cache/divine-agent-sim}"
RUN="$STATE_DIR/runs/$NAME"
LOG="$STATE_DIR/logs/$NAME.log"
MAX="${AGENT_SIM_MAX:-4}"
POLL="${AGENT_SIM_POLL:-2}"
LIMIT="${AGENT_SIM_TIMEOUT:-1800}"
WAIT_LIMIT="${AGENT_SIM_WAIT:-3600}"
CALL_LIMIT="${AGENT_SIM_CALL_TIMEOUT:-300}"
STACK_RE='localHost|local[A-Z][A-Za-z]*Port|(relay|db|http)_helpers\.dart|DEFAULT_ENV=LOCAL|AppEnvironment\.local|localhost:4[0-9]{4}'
REAL_APP_RE='package:openvine/(main|startup/app_bootstrap|app/divine_app)\.dart'
OUTSIDE_RE='FEED_TTFF_BASE_URL|uriLinkStream'

# In a subshell, because bash 3.2 keeps a line it could not write, as after
# `| head -1`, and adds it to whatever is printed or captured next.
say() ( echo "[agent-sim] $*" )
die() { local code="$1"; shift; say "$*" >&2; exit "$code"; }

# Without our locks, which a child would keep if it outlived the run: 6 for a
# run being cleaned up after, 7 for this run, 8 for its slot, 9 for the build.
unlocked() { "$@" 6>&- 7>&- 8>&- 9>&-; }
simctl() { unlocked perl -e 'alarm shift; exec @ARGV; exit 127' "$CALL_LIMIT" xcrun simctl "$@" </dev/null; }
devices() { # "udid name" lines
  simctl list devices -j | jq -r '.devices[][] | select(.isAvailable != false) | "\(.udid) \(.name)"' ||
    die 69 "could not list the simulators"
}
udid_of() { # exact name, output of devices
  awk -v name="$1" 'NF == 2 && $2 == name { print $1; exit }' <<<"$2"
}

tree() { # a process and everything it started
  local child
  echo "$1"
  for child in $(pgrep -P "$1"); do tree "$child"; done
}
end_tree() { # TERM, then KILL whatever is left after five seconds
  local pids i=0
  pids=$(tree "$1")
  # shellcheck disable=SC2086  # one pid per word
  {
    kill -TERM $pids
    while [ "$i" -lt 50 ] && kill -0 $pids; do sleep 0.1; i=$((i + 1)); done
    kill -KILL $pids
  } 2>/dev/null
}
drop_simulator() {
  simctl shutdown "$1" >/dev/null 2>&1
  simctl delete "$1" >/dev/null 2>&1 || { say "could not delete simulator $1; the next run tries again"; return 1; }
}

# Lock an open file descriptor, or fail if another run holds it. The kernel
# drops the lock when the run ends, however it ends.
lock_fd() {
  python3 -I -c '
import fcntl, sys
try:
    fcntl.flock(int(sys.argv[1]), fcntl.LOCK_EX | fcntl.LOCK_NB)
except BlockingIOError:
    sys.exit(75)' "$1"
  case $? in 0) return 0 ;; 75) return 1 ;; *) die 69 "could not take a lock in $STATE_DIR" ;; esac
}

# A run makes and locks a folder in runs/ before it asks for the simulator of
# that name, because macOS finishes a clone even if whoever asked is killed.
start_run() {
  mkdir -p "$RUN" && exec 7>"$RUN/lock" || die 69 "cannot write to $STATE_DIR"
  until lock_fd 7; do sleep 0.1; done  # reap may be looking at it
}
forget() { [ -d "$1/saved" ] || rm -rf "$1"; }  # run folder
# A killed run cannot clean up after itself, so the next one does. It deletes
# only simulators that are on record, by a run that no longer holds its lock.
reap() { # output of devices
  local run udid orphan
  for run in "$STATE_DIR/runs"/*; do
    [ -d "$run" ] && exec 6>"$run/lock" || continue
    if lock_fd 6; then
      udid=$(udid_of "${run##*/}" "$1")
      if [ -n "$udid" ]; then
        say "removing ${run##*/}, left by a run that was killed"
        for orphan in $(pgrep -f -- "-d $udid"); do end_tree "$orphan"; done
        drop_simulator "$udid" && forget "$run"
      elif [ -n "$(find "$run" -maxdepth 0 -mtime +7)" ]; then
        rm -rf "$run"
      fi
    fi
    exec 6>&-
  done
}

# Xcode rewrites the tracked Package.resolved files while it builds. Copies are
# kept in the run's folder, under their full paths, and put back afterwards.
save_lockfiles() {
  local file files to="$RUN/saving$ROOT"
  files=$(git -C "$ROOT" ls-files 'mobile/ios/*Package.resolved') && mkdir -p "$to" || return
  while IFS= read -r file; do
    [ -f "$ROOT/$file" ] || continue
    mkdir -p "$to/${file%/*}" && cp "$ROOT/$file" "$to/$file" || return
  done < <(printf '%s\n' "$files")
  mv "$RUN/saving" "$RUN/saved"  # in one step, so half a copy is never restored
}
restore_lockfiles() { # run folder
  local copy copies file name kept
  copies=$(find "$1/saved$ROOT" -type f) || return
  while IFS= read -r copy; do
    file="${copy#"$1/saved"}"
    [ -f "$file" ] && ! cmp -s "$copy" "$file" || continue
    if [ "$1" != "$RUN" ]; then  # somebody may have edited it since
      name="${file#"$ROOT/"}"
      kept="$STATE_DIR/logs/${1##*/}-${name//\//-}"
      cp "$file" "$kept" || return
      say "restoring $name after a killed build; previous contents saved at $kept"
    fi
    cp "$copy" "$file" || return
  done < <(printf '%s\n' "$copies")
  rm -rf "$1/saved"
}
recover_lockfiles() { # this worktree's only, and only under the build lock
  local run
  for run in "$STATE_DIR/runs"/*; do
    [ ! -d "$run/saved$ROOT" ] || restore_lockfiles "$run" ||
      die 69 "could not restore Package.resolved; the originals are in $run/saved"
  done
}

clone_from() { # sets udid, which cleanup deletes
  cloning=1
  udid=$(simctl clone "$1" "$NAME" | tail -1)
  [ $? -ge 128 ] || cloning=  # stopped, so it may still turn up
  [ -n "$udid" ] || die 69 "could not clone $1; it has to be shut down first"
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
  local list
  list=$(devices) || exit
  reap "$list"
  [ -z "$(udid_of "$TEMPLATE" "$list")" ] || die 64 "$TEMPLATE already exists"
  start_run
  clone_from "$1"
  clear_simulator "$udid" || die 69 "could not remove the apps and keychain items from the copy of $1, so it is not kept"
  # Named last, so that no run takes a half-cleared copy for the template.
  simctl rename "$udid" "$TEMPLATE" || die 69 "could not name the copy of $1, so it is not kept"
  udid=
  say "$TEMPLATE is ready"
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

udid=; cloning=; test_pid=; building=
end_build() {
  [ -n "$building" ] || return 0
  restore_lockfiles "$RUN" || say "could not restore Package.resolved; the originals are in $RUN/saved"
  building=
  exec 9>&-
}
finish() {
  [ -z "$test_pid" ] || end_tree "$test_pid"
  end_build
  if [ -n "$udid" ]; then
    drop_simulator "$udid" || return
  elif [ -n "$cloning" ]; then
    return
  fi
  forget "$RUN"
}
# Claude Code stops a command by sending its process group TERM and, about a
# second later, KILL. Cleaning up takes longer, so it gets a group of its own.
cleanup() {
  trap - EXIT; trap '' HUP INT TERM
  # A signal can land in an `IFS= read`, and that empty IFS would still apply
  # here: end_tree's pids would be one word, which kill refuses.
  local IFS=$' \t\n'
  set -m
  finish &
  wait $!
}
trap cleanup EXIT
trap 'exit 129' HUP; trap 'exit 130' INT; trap 'exit 143' TERM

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
refuse_if() { # pattern, reason
  local hit
  hit=$(grep -lE "$1" "${reached[@]}" | head -1)
  [ -z "$hit" ] || die 64 "$suite $2 (${hit#"$ROOT/mobile/"}); hand it to the main session"
}
refuse_if "$STACK_RE" "needs the local stack, which every simulator would share"
refuse_if "$REAL_APP_RE" "starts the real app against production servers"
refuse_if "$OUTSIDE_RE" "needs a video server, or a link opened by hand"
value_next=
for arg in "$@"; do
  [[ ! "$arg" =~ $STACK_RE ]] || die 64 "$arg needs the local stack, which every simulator would share; hand it to the main session"
  if [ -n "$value_next" ]; then value_next=; continue; fi
  case "$arg" in
    -d*|--device-id|--device-id=*) die 64 "this command picks the device; drop $arg" ;;
    -D|--dart-define|--dart-define-from-file|--flavor|--enable-experiment|--name|--plain-name|\
    -t|--tags|-x|--exclude-tags|-P|--preset|-r|--reporter|--file-reporter|--timeout|-j|--concurrency|\
    --total-shards|--shard-index|--test-randomize-ordering-seed|--coverage-path|--coverage-package) value_next=1 ;;
    --|[!-]*|'') die 64 "pass only one suite; drop '$arg', or join it to its option with =" ;;
  esac
done
[ -z "$value_next" ] || die 64 "$arg needs a value"
[ -z "$check_only" ] || { say "$suite can run here"; exit 0; }

mkdir -p "$STATE_DIR/logs" || die 69 "cannot write to $STATE_DIR"
find "$STATE_DIR/logs" -mindepth 1 -mtime +7 -delete

wait_for() { # what to say, then a command to repeat until it succeeds
  local what="$1" told="" until=$((SECONDS + WAIT_LIMIT)); shift
  until "$@"; do
    [ -n "$told" ] || { say "waiting for $what"; told=1; }
    [ "$SECONDS" -lt "$until" ] || die 75 "gave up waiting for $what"
    unlocked sleep "$POLL"
  done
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
no_other_xcodebuild() { ! pgrep -x xcodebuild >/dev/null; }

list=$(devices) || exit
reap "$list"
template=$(udid_of "$TEMPLATE" "$list")
[ -n "$template" ] || die 69 "no $TEMPLATE simulator; the main session makes one with: $0 --make-template <udid of a shut-down simulator that has finished its first-boot downloads and that nobody has signed in on>"

wait_for "a free simulator slot ($MAX at once)" take_slot
wait_for "another agent's build" take_build
wait_for "another session's Xcode build" no_other_xcodebuild
recover_lockfiles
start_run
save_lockfiles || die 69 "could not save Package.resolved in $STATE_DIR"
building=1

clone_from "$template"
simctl boot "$udid" || die 69 "could not boot $udid"
say "building $suite in $ROOT on $NAME ($udid); full log: $LOG"

started=$SECONDS
# shellcheck disable=SC2086  # FLUTTER may be several words
( cd "$ROOT/mobile" && exec ${FLUTTER:-mise exec -- flutter} test -d "$udid" "$suite" "$@" ) >"$LOG" 2>&1 6>&- 7>&- 8>&- 9>&- </dev/null &
test_pid=$!
while kill -0 "$test_pid" 2>/dev/null; do
  if [ -n "$building" ] && simctl get_app_container "$udid" "$BUNDLE" >/dev/null 2>&1; then
    end_build
    say "installed after $((SECONDS - started))s; testing"
  fi
  if [ $((SECONDS - started)) -ge "$LIMIT" ]; then
    tail -40 "$LOG"
    die 124 "timed out after ${LIMIT}s in $ROOT; full log: $LOG"
  fi
  unlocked sleep "$POLL"
done
wait "$test_pid"; code=$?
test_pid=
tail -40 "$LOG"
say "flutter exited $code after $((SECONDS - started))s in $ROOT; full log: $LOG"
exit "$code"
