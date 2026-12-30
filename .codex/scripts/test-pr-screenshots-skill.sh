#!/bin/bash
# Regression checks for the pr-screenshots skill's scripts (#12836). Stand-ins
# replace every outside command, so no Docker, simulator, build or relay is
# needed. Run from test-config.sh (CI job `Codex Configuration`) or on its own.

set -e
trap 'echo "test-pr-screenshots-skill.sh failed at line $LINENO: $BASH_COMMAND" >&2' ERR

REPO_ROOT=$(git rev-parse --show-toplevel)
SCRIPTS="$REPO_ROOT/.claude/skills/pr-screenshots/scripts"
TEST_DIR=$(mktemp -d "${TMPDIR:-/tmp}/pr-screenshots-skill.XXXXXX")
trap 'rm -rf "$TEST_DIR"' EXIT

fail() {
  echo "$1" >&2
  exit 1
}

for script in "$SCRIPTS"/*.sh; do
  bash -n "$script"
done

BIN="$TEST_DIR/bin"
mkdir -p "$BIN" "$TEST_DIR/root/mobile" "$TEST_DIR/scratch"
export PATH="$BIN:$PATH" SCRATCH="$TEST_DIR/scratch" TEST_DIR

# 1. sim_up.sh builds for, and installs on, the simulator it created.
cat > "$BIN/docker" <<'STUB'
#!/bin/bash
case "$*" in *"ps --status running"*) echo funnelcake-proxy ;; esac
STUB
cat > "$BIN/xcrun" <<'STUB'
#!/bin/bash
case "$*" in
  "simctl list devices available -j") echo '{"devices": {}}' ;;
  "simctl create "*) echo NEW-SIMULATOR ;;
  "simctl install "*) echo "$3" > "$TEST_DIR/installed-on" ;;
esac
STUB
# Flutter refuses a simulator build without a device id once the project embeds
# a Watch app (flutter_tools lib/src/ios/mac.dart, containsWatchCompanion). The
# app defaults to PRODUCTION, so the build must also ask for LOCAL.
cat > "$BIN/mise" <<'STUB'
#!/bin/bash
case "$*" in
  "exec -- flutter pub get") ;;
  "exec -- flutter -d NEW-SIMULATOR build ios --simulator "*" --dart-define=DEFAULT_ENV=LOCAL"*) ;;
  *) echo "Not a LOCAL build for the new simulator: $*"; exit 1 ;;
esac
STUB
printf '#!/bin/bash\necho test.bundle.id\n' > "$BIN/PlistBuddy"
printf '#!/bin/bash\n' > "$BIN/curl"
# Xcode 27 has no Simulator.app, and the captures need no window.
printf '#!/bin/bash\nexit 1\n' > "$BIN/open"
chmod +x "$BIN"/*

# The copy differs only in the machine-wide lock, which a real run may hold for
# minutes, and in PlistBuddy's absolute path, which exists only on macOS.
sed -e 's#^STACK_LOCK=.*#STACK_LOCK="$TEST_DIR/stack.lock"#' \
  -e 's#/usr/libexec/PlistBuddy#PlistBuddy#' \
  "$SCRIPTS/sim_up.sh" > "$TEST_DIR/sim_up.sh"
grep -qxF 'STACK_LOCK="$TEST_DIR/stack.lock"' "$TEST_DIR/sim_up.sh" \
  || fail "sim_up.sh no longer sets STACK_LOCK on its own line; update this test."

if ! bash "$TEST_DIR/sim_up.sh" "$TEST_DIR/root" > "$TEST_DIR/sim_up.log" 2>&1; then
  cat "$TEST_DIR/sim_up.log" >&2
  if [ -f "$SCRATCH/build.log" ]; then cat "$SCRATCH/build.log" >&2; fi
  fail "sim_up.sh did not build and install the app on the simulator it created."
fi
grep -qx 'UDID=NEW-SIMULATOR' "$TEST_DIR/sim_up.log" \
  || fail "sim_up.sh did not report the simulator it created."
[ "$(cat "$TEST_DIR/installed-on")" = NEW-SIMULATOR ] \
  || fail "sim_up.sh installed the app on another simulator."

# 2. make_account.sh publishes to the relay it is given, but only on this machine.
# An empty relay, such as an unset variable, must not fall back to the default.
cat > "$BIN/nak" <<'STUB'
#!/bin/bash
case "$1 $2" in
  "key generate") echo test-secret ;;
  "key public") echo test-pubkey ;;
  "encode npub") echo test-npub ;;
  "event "*) echo "${@: -1}" >> "$TEST_DIR/published-to" ;;
esac
STUB
chmod +x "$BIN/nak"

# Prints the relay the profile went to, or nothing when none was published.
published_to() {
  rm -rf "$TEST_DIR/published-to" "$SCRATCH/keys"
  bash "$SCRIPTS/make_account.sh" "$@" > /dev/null 2>&1 || true
  if [ -f "$TEST_DIR/published-to" ]; then cat "$TEST_DIR/published-to"; fi
}

[ "$(published_to "Sam Tester")" = ws://localhost:47777 ] \
  || fail "make_account.sh no longer defaults to the local stack's relay."
for relay in ws://localhost:47797 ws://127.0.0.1:47797/; do
  [ "$(published_to "Sam Tester" "$relay")" = "$relay" ] \
    || fail "make_account.sh did not publish to the relay it was given: $relay"
done
for relay in "" wss://relay.example.com ws://localhost.example.com:47777 ws://127x0x0x1:47777 \
  ws://localhost:47777@relay.example.com ws://relay.example.com/ws://localhost:47777; do
  [ -z "$(published_to "Sam Tester" "$relay")" ] \
    || fail "make_account.sh published a test account to a relay that is not on this machine: $relay"
  [ ! -d "$SCRATCH/keys" ] \
    || fail "make_account.sh wrote a key for an account it refused to publish: $relay"
done

echo "pr-screenshots skill checks passed."
