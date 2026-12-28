#!/bin/bash
# Checks for the two tools that keep delegated agents off shared devices:
#   .claude/hooks/agent-device-guard.sh   blocks device commands in subagents
#   mobile/scripts/agent_sim_test.sh      runs one suite on its own simulator
# Run from test-config.sh (CI job `Codex Configuration`) or on its own. simctl
# and flutter are stand-ins, so nothing here needs a Mac or boots a simulator.
set -uo pipefail
REPO_ROOT=$(git rev-parse --show-toplevel)
GUARD="$REPO_ROOT/.claude/hooks/agent-device-guard.sh"
SIM_TEST="$REPO_ROOT/mobile/scripts/agent_sim_test.sh"
SCRATCH=$(mktemp -d "${TMPDIR:-/tmp}/agent-device-tools.XXXXXX")
SCRATCH=$(cd "$SCRATCH" && pwd -P)
trap 'rm -rf "$SCRATCH"' EXIT
unset DIVINE_ALLOW_AGENT_DEVICES

pass=0; fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $1" >&2; [ -z "${2:-}" ] || printf '      %s\n' "$2" >&2; }
check() { if eval "$2"; then ok; else bad "$1" "${3:-}"; fi; }

if command -v shellcheck >/dev/null 2>&1; then
  check "shellcheck" 'shellcheck -S warning "$GUARD" "$SIM_TEST"'
else
  echo "skip: shellcheck is not installed; the device tools were not linted."
fi

# The guard only reads these commands; none of them is run.
check "the guard is registered for shell commands and the dart MCP" \
  'jq -e ".hooks.PreToolUse[] | select(.matcher == \"Bash|Monitor|mcp__dart__.*\") | .hooks[] | select(.command | endswith(\"/agent-device-guard.sh\"))" "$REPO_ROOT/.claude/settings.json" >/dev/null'

payload() { # tool command [agent]
  jq -n --arg t "$1" --arg c "$2" --arg a "${3:-}" \
    '{tool_name: $t, cwd: "/repo", tool_input: {command: $c}} + (if $a == "" then {} else {agent_id: $a, agent_type: "general-purpose"} end)'
}
# An exit status is printed, because Claude Code blocks a call on exit 2 alone.
guard() { "$GUARD" <<<"$(payload "$@")" 2>/dev/null || echo "exit status $?"; }
is_deny() {
  printf '%s' "$1" | jq -e '.hookSpecificOutput | .hookEventName == "PreToolUse" and .permissionDecision == "deny"
    and (.permissionDecisionReason | length > 0)' >/dev/null 2>&1
}

device_cmds=(
  'flutter run' 'flutter run -d macos' 'cd mobile && mise exec -- flutter run -d ABC' 'flutter -d ABC run'
  'flutter drive --driver=a.dart' 'flutter install' 'flutter attach' 'flutter logs' 'flutter screenshot'
  'flutter emulators --launch Pixel' '/opt/flutter/bin/flutter run'
  'flutter test integration_test/e2e/dm_test.dart' 'cd mobile && flutter test integration_test --no-pub'
  '(cd mobile && mise exec -- flutter test integration_test/auth/x_test.dart)'
  'cd mobile/integration_test && flutter test e2e/x_test.dart' 'flutter test test/manual/nip98_relay_acceptance_test.dart'
  'flutter test --tags integration' 'dart test integration_test/x_test.dart'
  'bash -c "flutter run -d ABC"' 'nohup flutter run > log 2>&1 &' 'timeout 600 flutter run' 'env A=b flutter run'
  'FOO=1 flutter run' 'out=$(flutter run -d ABC)' 'echo `adb install app.apk`' 'if true; then flutter run; fi'
  'for f in a b; do flutter test integration_test/$f.dart; done' 'F="mise exec -- flutter"; $F run -d ABC'
  'ls | xargs flutter test integration_test' $'flutter \\\n  run -d ABC' $'bash <<EOS\nflutter run\nEOS'
  "perl -e 'alarm 10; exec @ARGV' adb logcat"
  'patrol test' 'maestro test flow.yaml' 'idb ui tap 1 2' 'dart run patrol_cli test' 'scrcpy'
  'websocat ws://127.0.0.1:51234/AbC=/ws' 'ios-deploy --bundle x' 'idevicesyslog'
  'adb install app.apk' 'adb -s emulator-5554 shell pm clear x' 'adb logcat' 'adb devices && adb uninstall x'
  'emulator -avd Pixel' 'open -a Simulator' 'open -a DeviceHub'
  'xcrun simctl boot ABC' 'xcrun simctl create a b' 'xcrun simctl io ABC screenshot x.png' 'simctl erase all'
  'xcrun simctl runtime delete X' 'xcrun devicectl device install app --device A x.app' 'xcrun devicectl device info processes --device A'
  'xcrun xctrace record --template x' 'xcodebuild test -scheme Runner' 'cd ios && xcodebuild -scheme Runner test-without-building'
  'mise run e2e_test' 'mise run emulator_headless' 'mise r local_up' 'mise local_down' 'cd mobile && mise run local_reset'
  'mise run local_install' 'mise run test_local_name_server' 'mise run local_status ::: local_up'
  'local_stack/up.sh' 'bash local_stack/profile.sh integration_test/x.dart' './local_stack/emulator.sh --wipe' 'cd local_stack && ./up.sh'
  '.claude/skills/validate-issue/scripts/flutter-machine.sh start r p d'
  'FM=.claude/skills/validate-issue/scripts/flutter-machine.sh; $FM start r p d'
  'bash .claude/skills/pr-screenshots/scripts/sim_up.sh' 'bash mobile/run_dev.sh' 'bash e2e/maestro/scripts/ui_smoke_ios.sh'
  'bash scripts/agent_sim_test.sh --make-template ABC'
  'docker compose -f local_stack/docker-compose.yml up -d' 'docker compose down' 'docker-compose restart relay'
  'docker pause local_stack-funnelcake-relay-1' 'docker stop x' 'docker exec x ls' 'docker volume rm x'
  'docker --context desktop compose down -v' 'docker system prune' 'open -b com.apple.iphonesimulator'
  'SUITE=integration_test/x_test.dart; flutter test "$SUITE"' 'git ls-files integration_test | xargs flutter test'
  'for f in test/a_test.dart integration_test/b_test.dart; do flutter test "$f"; done'
  'for f in $(git diff --name-only origin/main -- mobile/integration_test); do flutter test "$f"; done'
  'git diff --name-only -- test/manual | while read -r f; do mise exec -- flutter test "$f"; done'
  'find integration_test -name "*_test.dart" -exec flutter test {} \;'
  'FL=$(mise which flutter); $FL run -d ABC' 'FL="$(which flutter)" && "$FL" install'
  'export FL=$(command -v flutter || echo flutter); $FL drive' 'FL=$(mise which flutter 2>/dev/null)'$'\n''"$FL" attach'
  $'cat <<EOS | bash\nflutter run\nEOS' 'flutter test integration_test_manual/upload_publish_real_e2e_test.dart'
  $'echo $((1 << 4))\nflutter run' $'echo "a << b"\nflutter run' $'cat <<< hello\nflutter run'
  $'cat > a.md <<\'EOS\'\nhi\nEOS\nflutter run' $'cat <<A <<-B\none\nA\n\ttwo\n\tB\nflutter run' $'# don\'t stop here\nflutter run'
  $'bash <<\'END-OF\'\nflutter run\nEND-OF' $'bash <<\\EOS\nflutter run\nEOS' $'cat <<"END OF" | sh\nflutter run\nEND OF' $'cat <<EOS.md > a.md\nhi\nEOS.md\nflutter run'
  'flutter test 2>&1 integration_test/x_test.dart' 'flutter test &>log integration_test/x_test.dart' 'flutter test >|log integration_test/x_test.dart'
  'flutter 2>&1 run' 'flutter 2>/dev/null run' '2>&1 flutter run' '>log flutter run' '> "my log" flutter run' '>$(mktemp) flutter run' '>log$(date +%s).txt flutter run' 'flutter run >log$(date | tr -d " ").txt' 'flutter >log$(date | tr -d " ").txt run' 'bash >log local_stack/up.sh'
  'flutter analyze 2>&1 & flutter run' 'flutter analyze &>log& flutter run' 'flutter analyze >log&&flutter run' 'echo \>& flutter run' "env A='x>y' flutter run -d 'b c'" $'bash 2>&1 <<EOS\nflutter run\nEOS'
  'while read -r f; do flutter test "$f"; done < <(git ls-files integration_test)' 'while read -r f; do flutter test "$f"; done <integration_test/list'
  "bash -euo pipefail -c 'cd mobile && flutter run'" "bash -o pipefail -c 'flutter run'" 'bash -lc "flutter run"' $'bash -s x <<EOS\nflutter run\nEOS'
  '(flutter run)' '! flutter run' 'time flutter run' 'while ! adb get-state; do sleep 1; done' 'eval "flutter run"' 'sudo adb install x'
  'mise x -- flutter run' 'mise -C mobile run e2e_test' 'xcrun -sdk iphonesimulator simctl boot A' 'echo "$(adb install x)"'
  'flutter test --tags=integration' 'flutter test -t integration' 'very_good test integration_test' 'source local_stack/up.sh'
  './gradlew installDebug' 'cd mobile/android && ./gradlew :app:connectedDebugAndroidTest' 'gradle uninstallAll'
  'bundle exec fastlane ios capture' 'fastlane screenshots' 'bash mobile/clear_cache.sh' 'cd mobile && ./clear_cache.sh --full'
  'bash test/scripts/run_comprehensive_camera_tests.sh' 'python3 local_stack/seed/seed.py' 'node local_stack/name-server/smoke.mjs'
)
host_cmds=(
  'flutter analyze lib test integration_test' 'dart format lib' 'flutter pub get' 'flutter devices' 'flutter emulators'
  'flutter test test/services/x_test.dart' 'cd mobile && mise exec -- flutter test --no-pub test/a_test.dart' 'flutter test'
  'flutter test --exclude-tags integration' 'flutter test --exclude-tags "integration || golden" test' 'flutter --version'
  'flutter build apk --debug' 'dart run build_runner build --delete-conflicting-outputs' 'dart test test/x_test.dart'
  'dart run scripts/lib/skipped_test_detector.dart test integration_test packages --path-prefix . --detail'
  'grep -rn "flutter run" mobile' "rg 'adb install' docs" 'cat local_stack/up.sh' 'sed -n 1,20p local_stack/profile.sh'
  'ls mobile/integration_test' 'git log --oneline -- mobile/integration_test' 'git commit -m "docs: flutter run needs -d"'
  $'cat > notes.md <<\'EOS\'\nflutter run\nadb install x\nEOS' 'echo "flutter run"' '# flutter run' 'which adb emulator patrol'
  'adb devices' 'adb devices -l' 'adb version' 'emulator -list-avds' 'maestro --version' 'patrol --version'
  'xcrun simctl list devices' 'xcrun simctl list runtimes -j | jq .' 'xcrun devicectl list devices' 'xcrun xctrace list devices'
  'xcodebuild -showBuildSettings -scheme Runner' 'xcodebuild build -scheme test'
  'mise run local_status' 'mise run local_build' 'mise run test_local_stack_scripts' 'mise run test' 'mise run gen_l10n' 'mise tasks ls'
  'bash local_stack/test_android_scripts.sh' 'bash -n local_stack/up.sh' 'bash mobile/scripts/golden.sh verify'
  'bash mobile/scripts/check_maestro_copy_drift.sh' '.codex/scripts/test-validate-issue-skill.sh'
  'bash scripts/agent_sim_test.sh integration_test/e2e/x_test.dart' '/repo/mobile/scripts/agent_sim_test.sh --check integration_test/e2e/x_test.dart'
  'docker compose -f local_stack/docker-compose.yml ps' 'docker compose -f local_stack/docker-compose.yml logs --tail=20' 'docker ps -a'
  'docker compose -p x build minio' 'docker compose pull blossom' "perl -e 'alarm 10; exec @ARGV' websocat -n1 ws://127.0.0.1:47777" "perl -ne 'print if /adb/' f.txt"
  'websocat wss://relay.divine.video' 'nak req -k 0 -l 1 wss://relay.divine.video' 'gh pr view 1' 'ls -la' 'echo "unterminated'
  $'cat > a.md <<\'END-OF\'\nflutter run\nEND-OF' $'cat > a.md <<\\EOS\nflutter run\nEOS' $'cat > a.md <<"END OF"\nflutter run\nEND OF' $'cat > a.md <<EOS.md\nflutter run\nEOS.md'
  'flutter test test/a_test.dart 2>&1 | tail -5' 'flutter analyze &>log &' 'flutter test test/a_test.dart > integration_test/run.log' 'adb 2>/dev/null devices'
  'docker compose 2>&1 ps' 'echo "a > b"; flutter test test/a_test.dart' "grep '=>' a.dart | head" 'flutter 2>&1 analyze integration_test; flutter test "$T"'
  $'cat <<-EOS > a.sh\n\tflutter run\n\tEOS' $'bash check.sh <<EOS\nflutter run\nEOS' $'cat > a.sh <<EOS && bash b.sh\nflutter run\nEOS' "echo '\$(flutter run)'" 'command -v emulator adb' 'command -V patrol'
  'for f in test/a_test.dart test/b_test.dart; do flutter test "$f"; done' 'T=test/a_test.dart; flutter test "$T"'
  'flutter analyze lib test integration_test && flutter test "$T"' 'dart format integration_test; flutter test $T'
  'git diff --name-only origin/main | grep -v integration_test | xargs flutter test'
  'for f in $(git ls-files "*_test.dart" ":!mobile/integration_test"); do flutter test "$f"; done'
  'find test -name "*_test.dart" -exec flutter test {} \;' 'find integration_test -name "*.dart" -exec wc -l {} \;'
  'FL=$(mise which flutter); $FL test test/a_test.dart' './gradlew assembleDebug' './gradlew testDebugUnitTest' 'gradle installation'
  'bundle exec fastlane ios frame' 'bundle exec pod install' 'python3 local_stack/merge_logs.py a.log b.log' 'echo $((1 << 4)); flutter analyze'
)
# One decision starts several programs, so eight of them run at a time.
decide() {
  local n=0 cmd
  for cmd in "$@"; do
    guard Bash "$cmd" a1 > "$SCRATCH/decision.$n" &
    n=$((n + 1)); [ $((n % 8)) -ne 0 ] || wait
  done
  wait
}
decide "${device_cmds[@]}"
for n in "${!device_cmds[@]}"; do
  out=$(<"$SCRATCH/decision.$n")
  check "deny in a subagent: ${device_cmds[$n]}" 'is_deny "$out"' "$out"
done
decide "${host_cmds[@]}"
for n in "${!host_cmds[@]}"; do
  out=$(<"$SCRATCH/decision.$n")
  check "allow in a subagent: ${host_cmds[$n]}" '[ -z "$out" ]' "$out"
done
for c in 'flutter run' 'adb install app.apk' 'mise run local_up' 'xcrun simctl boot ABC'; do
  out=$(guard Bash "$c")
  check "main session untouched: $c" '[ -z "$out" ]' "$out"
done
out=$(jq -n '{tool_name: "Bash", cwd: "/repo", tool_input: {command: "flutter run", agent_id: "a1"}}' | "$GUARD")
check "an agent_id in the tool's own input is not a subagent" '[ -z "$out" ]' "$out"
out=$(guard Monitor 'flutter run' a1)
check "Monitor runs shell commands too" 'is_deny "$out"' "$out"
for t in vm_service dtd get_runtime_errors hot_reload hot_restart widget_inspector flutter_driver_command launch_app stop_app; do
  out=$(guard "mcp__dart__$t" '' a1)
  check "deny dart MCP $t in a subagent" 'is_deny "$out"' "$out"
done
out=$(guard mcp__dart__vm_service '')
check "dart MCP untouched in the main session" '[ -z "$out" ]' "$out"
for t in analyze_files pub_dev_search rip_grep_packages lsp; do
  out=$(guard "mcp__dart__$t" '' a1)
  check "allow dart MCP $t in a subagent" '[ -z "$out" ]' "$out"
done
out=$(guard Bash 'cd mobile && flutter run -d ABC' a1)
check "the denial names the command, the simulator route and who else can run it" \
  '[[ "$out" == *"flutter run -d ABC"* && "$out" == *"$SIM_TEST"* && "$out" == *"main session"* ]]' "$out"
out=$(DIVINE_ALLOW_AGENT_DEVICES=1 guard Bash 'flutter run' a1)
check "DIVINE_ALLOW_AGENT_DEVICES=1 lifts the block" '[ -z "$out" ]' "$out"
out=$(DIVINE_ALLOW_AGENT_DEVICES=0 guard Bash 'flutter run' a1)
check "any other value does not" 'is_deny "$out"' "$out"
out=$(jq -n '{tool_name: "Bash", agent_id: "a1", cwd: "/repo/mobile/integration_test", tool_input: {command: "flutter test"}}' | "$GUARD")
check "the call's own directory counts" 'is_deny "$out"' "$out"

# A call that cannot be checked is blocked in a subagent, never in the main session.
for d in no-jq no-python bad-python; do
  mkdir -p "$SCRATCH/$d"
  for tool in cat dirname jq python3; do ln -s "$(command -v $tool)" "$SCRATCH/$d/$tool"; done
done
rm "$SCRATCH/no-jq/jq" "$SCRATCH"/{no,bad}-python/python3
printf '#!/bin/bash\nexit 1\n' > "$SCRATCH/bad-python/python3"; chmod +x "$SCRATCH/bad-python/python3"
for d in no-jq no-python bad-python; do
  input=$(payload Bash 'flutter analyze' a1); out=$(PATH="$SCRATCH/$d" "$GUARD" <<<"$input" 2>"$SCRATCH/reason"); rc=$?
  check "blocks a subagent's call it cannot check, and says why: $d" 'is_deny "$out" || { [ "$rc" -eq 2 ] && [ -s "$SCRATCH/reason" ]; }' "rc=$rc $out"
  input=$(payload Bash 'echo "agent_id"'); out=$(PATH="$SCRATCH/$d" "$GUARD" <<<"$input" 2>&1); rc=$?
  check "and leaves the main session alone: $d" '[ "$rc" -eq 0 ] && [ -z "$out" ]' "rc=$rc $out"
done
# jq refuses these. The first is half an emoji, which some versions let through.
for c in '\ud83d' '\x41' 'cut off'; do
  input='"tool_name":"Bash","tool_input":{"command":"flutter run '"$c\"}"; [ "$c" = 'cut off' ] || input="$input}"
  out=$("$GUARD" <<<"{$input" 2>&1); rc=$?
  check "leaves the main session alone when jq refuses its call: $c" '[ "$rc" -eq 0 ] && [ -z "$out" ]' "rc=$rc $out"
  out=$("$GUARD" <<<"{\"agent_id\":\"a1\",$input" 2>"$SCRATCH/reason"); rc=$?
  check "and blocks a subagent's, and says why: $c" 'is_deny "$out" || { [ "$rc" -eq 2 ] && [ -s "$SCRATCH/reason" ]; }' "rc=$rc $out"
done

# The simulator command, in a stand-in worktree with stand-in tools.
MAIN="$SCRATCH/main"; WT="$SCRATCH/wt"
export SIMS="$SCRATCH/sims" EVENTS="$SCRATCH/events" HOLD="$SCRATCH/hold" XCODE="$SCRATCH/xcode" STUBBORN="$SCRATCH/stubborn"
export LOCK1=mobile/ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved
export LOCK2=mobile/ios/Runner.xcworkspace/xcshareddata/swiftpm/Package.resolved
suites="$WT/mobile/integration_test"
mkdir -p "$suites/e2e" "$suites/helpers" "$WT/mobile/test" "$WT/${LOCK1%/*}" "$WT/${LOCK2%/*}" "$SIMS" "$SCRATCH/bin"
touch "$EVENTS" "$HOLD"
for f in "$LOCK1" "$LOCK2"; do echo pinned > "$WT/$f"; done
echo "import 'fake_relay.dart';" > "$suites/e2e/ok_test.dart"
echo "import 'fake_relay.dart';" > "$suites/e2e/ok2_test.dart"
echo "import 'package:patrol/patrol.dart';" > "$suites/e2e/patrol_test.dart"
echo "final u = 'ws://\$localHost:\$localRelayPort';" > "$suites/e2e/stack_test.dart"
echo "import '../helpers/relay_helpers.dart';" > "$suites/e2e/helper_test.dart"
echo "import 'harness.dart';" > "$suites/e2e/indirect_test.dart"
echo "import '../helpers/ports.dart';" > "$suites/e2e/harness.dart"
printf "import '../e2e/harness.dart';\nfinal u = localRelayPort;\n" > "$suites/helpers/ports.dart"
echo "import 'package:openvine/main.dart' as app;" > "$suites/e2e/app_test.dart"
echo "import 'package:openvine/startup/app_bootstrap.dart';" > "$suites/e2e/bootstrap_test.dart"
echo "const u = String.fromEnvironment('FEED_TTFF_BASE_URL');" > "$suites/e2e/video_test.dart"
echo "final link = AppLinks().uriLinkStream.first;" > "$suites/e2e/link_test.dart"
echo "" > "$WT/mobile/test/unit_test.dart"
cp -R "$WT" "$MAIN"
git init -q "$MAIN"
# A linked worktree is told apart by its .git file, which this produces too.
git init -q --separate-git-dir="$SCRATCH/gitdir" "$WT"
git -C "$WT" add -A

# simctl: one file per device, holding its name. FAKE_SIMCTL='delete fails'
# breaks a call; it can also be slow, or hang. A late clone turns up although
# its caller is gone, as a real one does.
cat > "$SCRATCH/bin/xcrun" <<'EOS'
#!/bin/bash
shift; c="$1"; shift
case "$c" in list|get_app_container) ;; *) echo "$c $*" >> "$EVENTS" ;; esac
case "${FAKE_SIMCTL:-}" in "$c fails") exit 1 ;; "$c is slow") sleep 1.5 ;; "$c hangs") exec sleep 60 ;; esac
case "$c" in
  clone) u="SIM-$RANDOM-$$"
    if [ "${FAKE_SIMCTL:-}" = "clone is late" ]; then set -m; (sleep 1.5; echo "$2" > "$SIMS/$u") & wait; else echo "$2" > "$SIMS/$u"; fi
    echo "$u" ;;
  rename) echo "$2" > "$SIMS/$1" ;;
  delete) rm -f "$SIMS/$1" "$SIMS/$1.app" ;;
  get_app_container) [ -f "$SIMS/$1.app" ] ;;
  listapps) echo '{"com.apple.mobilesafari":{},"co.openvine.app":{}}' ;;
  list) for f in "$SIMS"/*; do [ "${f%.app}" != "$f" ] || printf '{"udid":"%s","name":"%s"}\n' "${f##*/}" "$(cat "$f")"; done | jq -s '{devices: {r: .}}' ;;
esac
EOS
# flutter: rewrites the lockfiles, "builds", installs, "tests". FAKE_HOLD keeps
# it in one phase for as long as $HOLD exists.
cat > "$SCRATCH/bin/fake-flutter" <<'EOS'
#!/bin/bash
stay() { while [ "${FAKE_HOLD:-}" = "$1" ] && [ -f "$HOLD" ]; do sleep 0.1; done; }
echo "flutter $*" >> "$EVENTS"
while [ "$1" != -d ]; do shift || exit 2; done; u="$2"
echo "build-start $u" >> "$EVENTS"
for f in "$LOCK1" "$LOCK2"; do echo rewritten > "../$f"; done
if [ -n "${FAKE_STUBBORN:-}" ]; then (trap '' TERM; exec sleep 60) & echo $! > "$STUBBORN"; fi
sleep "${FAKE_BUILD:-0.2}"; stay building; echo "build-end $u" >> "$EVENTS"; touch "$SIMS/$u.app"
sleep 0.3; stay testing; echo "test-end $u" >> "$EVENTS"
echo "flutter says hello"; exit "${FAKE_EXIT:-0}"
EOS
printf '#!/bin/bash\ncat\n' > "$SCRATCH/bin/plutil"
# cp: a full disk under the folder that FAKE_DISK_FULL names.
cat > "$SCRATCH/bin/cp" <<'EOS'
#!/bin/bash
case "${!#}" in "${FAKE_DISK_FULL:-/nowhere}"/*) echo "cut sh" > "${!#}"; exit 1 ;; esac
exec /bin/cp "$@"
EOS
# git and find: FAKE_LISTING=fails breaks the two calls that list lockfiles.
for tool in git find; do
  printf '#!/bin/bash\ncase "${FAKE_LISTING:-} $*" in "fails "*ls-files*|"fails "*/saved/*) exit 1 ;; esac\nexec %s "$@"\n' "$(command -v $tool)" > "$SCRATCH/bin/$tool"
done
# printf: FAKE_LISTING='is slow' keeps a run waiting for the names of the files
# it restores. A builtin is replaced by a function, which bash passes on.
# shellcheck disable=SC2329  # the run calls it
printf() {
  case "${FAKE_LISTING:-} ${2:-}" in "is slow "*/saved/*) echo listing >> "$EVENTS"; sleep 0.5 ;; esac
  builtin printf "$@"
}
export -f printf
# pgrep: another session's xcodebuild runs for as long as $XCODE exists.
cat > "$SCRATCH/bin/pgrep" <<'EOS'
#!/bin/bash
[ "$*" != "-x xcodebuild" ] || { [ -f "$XCODE" ]; exit; }
exec /usr/bin/pgrep "$@"
EOS
chmod +x "$SCRATCH/bin/"*
export PATH="$SCRATCH/bin:$PATH" FLUTTER=fake-flutter AGENT_SIM_HOME="$SCRATCH/home" AGENT_SIM_POLL=0.1 AGENT_SIM_WAIT=60
unset AGENT_SIM_MAX AGENT_SIM_TIMEOUT AGENT_SIM_CALL_TIMEOUT

OK=integration_test/e2e/ok_test.dart; OK2=integration_test/e2e/ok2_test.dart
sims() { cat "$SIMS"/SIM-* 2>/dev/null | grep -c '^divine-agent-run-'; }
made() { grep -rqx divine-agent-template "$SIMS"; }
clean() { git -C "$WT" diff --quiet; }
records() { find "$AGENT_SIM_HOME/runs" -mindepth 1 -maxdepth 1 2>/dev/null | wc -l | tr -d ' '; }
flutters() { /usr/bin/pgrep -f "$SCRATCH/bin/fake-flutter" >/dev/null; }
event() { grep -qE "^$1" "$EVENTS"; }
count() { grep -cE "^$1" "$EVENTS"; }
steps() { cut -d' ' -f1 "$EVENTS" | tr '\n' ' '; }
fresh() { cat "$EVENTS" >> "$EVENTS.all"; : > "$EVENTS"; }
await() { local _; for _ in $(seq 200); do eval "$1" && return 0; sleep 0.1; done; return 1; }
in_wt() { ( cd "$WT/mobile" && exec perl -e 'alarm shift; exec @ARGV' 60 bash "$SIM_TEST" "$@" 2>&1 ); }
# In the background and in a process group of its own, as Claude Code runs it.
start() { set -m; ( cd "$WT/mobile" && exec bash "$SIM_TEST" "$@" ) >"$SCRATCH/started" 2>&1 & run_pid=$!; set +m; }
ended() { wait "$run_pid" 2>/dev/null; }

# Other people's simulators, with names that are close on purpose.
for n in "iPhone 17" divine-agent-template-old "my divine-agent-template" divine-agent-run-mine divine-agent-run-20260101-120000-99999; do echo "$n" > "$SIMS/THEIRS-${n// /-}"; done
# shellcheck disable=SC2034  # read inside check's eval, like the ones below
theirs=$(cat "$SIMS"/THEIRS-*)

out=$(in_wt $OK); rc=$?
check "a missing template says how to make one" '[ "$rc" -eq 69 ] && [[ "$out" == *--make-template* ]]' "rc=$rc $out"
out=$(FAKE_SIMCTL='list fails' in_wt $OK); rc=$?
check "a failed simulator list is not a missing template" '[ "$rc" -eq 69 ] && [[ "$out" == *"could not list"* ]] && [[ "$out" != *--make-template* ]]' "rc=$rc $out"
for step in clone boot bootstatus listapps uninstall keychain rename; do
  out=$(FAKE_SIMCTL="$step fails" in_wt --make-template SOURCE); rc=$?
  check "keeps no template it could not finish: $step" '[ "$rc" -eq 69 ] && [ "$(sims)" -eq 0 ] && ! made && [[ "$out" != *"is ready"* ]]' "rc=$rc $out"
done
for signal in TERM KILL; do
  fresh; FAKE_SIMCTL='bootstatus hangs' start --make-template SOURCE
  await 'event bootstatus'; kill -s $signal -- "-$run_pid"; ended
  check "an interrupted template cannot be used: SIG$signal" '! made' "$(ls "$SIMS")"
  [ $signal = KILL ] || check "and is deleted: SIG$signal" 'await "[ \"\$(sims)\" -eq 0 ]"' "$(ls "$SIMS")"
done
fresh; FAKE_SIMCTL='clone is late' start --make-template SOURCE
await 'event clone'; kill -KILL -- "-$run_pid"; ended; await '[ "$(sims)" -eq 1 ]'
fresh; out=$(in_wt --make-template SOURCE); rc=$?
check "makes the template and removes the interrupted ones" '[ "$rc" -eq 0 ] && made && [ "$(sims)" -eq 0 ]' "rc=$rc $out"
check "without third-party apps or keychain items, shut down, and named last" \
  '[[ "$(steps)" == *"clone boot bootstatus listapps uninstall keychain shutdown rename " ]] && event "uninstall .* co.openvine.app$" && event "keychain .* reset$"' "$(cat "$EVENTS")"
out=$(in_wt --make-template SOURCE); rc=$?
check "makes only one" '[ "$rc" -eq 64 ] && [[ "$out" == *"already exists"* ]]' "rc=$rc $out"
mv "$SIMS"/SIM-* "$SIMS/TEMPLATE"; fresh

for c in "integration_test/e2e/patrol_test.dart|Patrol" "integration_test/e2e/stack_test.dart|local stack" \
  "integration_test/e2e/helper_test.dart|local stack" "integration_test/e2e/indirect_test.dart|local stack" \
  "integration_test/e2e/app_test.dart|production" "integration_test/e2e/bootstrap_test.dart|production" \
  "integration_test/e2e/video_test.dart|video server" "integration_test/e2e/link_test.dart|opened by hand" \
  "test/unit_test.dart|integration_test/" "integration_test/nope_test.dart|not found" \
  "$OK integration_test/e2e/app_test.dart|only one suite" "--check $OK integration_test/e2e/app_test.dart|only one suite" \
  "$OK -- --name integration_test/e2e/app_test.dart|only one suite" "$OK --plain-name x test|only one suite" "$OK --no-pub x|only one suite" "$OK --plain-name|needs a value" \
  "$OK --dart-define=DEFAULT_ENV=LOCAL|local stack" "$OK -D DEFAULT_ENV=LOCAL|local stack" \
  "$OK -d PHONE|picks the device" "$OK -dPHONE|picks the device" "$OK --device-id=PHONE|picks the device" "--check integration_test/e2e/app_test.dart|production"; do
  # shellcheck disable=SC2086
  out=$(in_wt ${c%%|*}); rc=$?
  check "refuse: ${c%%|*}" '[ "$rc" -eq 64 ] && [[ "$out" == *"${c##*|}"* ]]' "rc=$rc $out"
done
out=$(cd "$MAIN/mobile" && bash "$SIM_TEST" $OK 2>&1); rc=$?
check "refuse the main checkout" '[ "$rc" -eq 64 ] && [[ "$out" == *worktree* ]]' "rc=$rc $out"
out=$(in_wt --check $OK); rc=$?
check "--check only answers" '[ "$rc" -eq 0 ] && [[ "$out" == *"can run here"* ]]' "rc=$rc $out"
check "none of these creates a simulator" '[ ! -s "$EVENTS" ]' "$(cat "$EVENTS")"

out=$(in_wt $OK --plain-name x -r expanded --no-pub -D A=b); rc=$?
check "passes the test's success through" '[ "$rc" -eq 0 ]' "rc=$rc $out"
check "gives flutter its own simulator, the suite and the extra arguments" 'event "flutter test -d SIM-[0-9-]+ $OK --plain-name x -r expanded --no-pub -D A=b$"' "$(cat "$EVENTS")"
check "on a booted clone of the template" '[[ "$(steps)" == "clone boot flutter "* ]] && event "clone TEMPLATE divine-agent-run-[0-9-]+$"' "$(cat "$EVENTS")"
check "shows what flutter printed" '[[ "$out" == *"flutter says hello"* ]]' "$out"
check "names the worktree it builds and the one it tested" '[[ "$out" == *building*"$WT"*"flutter exited"*"$WT"* ]]' "$out"
check "deletes its simulator and keeps the template" '[ "$(count delete)" -eq 1 ] && [ "$(sims)" -eq 0 ] && [ -f "$SIMS/TEMPLATE" ]' "$(ls "$SIMS")"
check "restores both lockfiles" clean "$(git -C "$WT" status --porcelain)"
check "and leaves no record of itself" '[ "$(records)" -eq 0 ]' "$(find "$AGENT_SIM_HOME/runs")"
out=$(FAKE_EXIT=1 in_wt $OK); rc=$?
check "passes the test's failure through" '[ "$rc" -eq 1 ] && [ "$(sims)" -eq 0 ]' "rc=$rc"

edit() { echo mine > "$WT/$LOCK1"; echo "mine too" > "$WT/$LOCK2"; }
edited() { [ "$(cat "$WT/$LOCK1" "$WT/$LOCK2")" = $'mine\nmine too' ]; }
edit; in_wt $OK >/dev/null
check "keeps lockfile edits that were there before" edited "$(cat "$WT/$LOCK1" "$WT/$LOCK2")"
fresh; out=$(FAKE_DISK_FULL="$AGENT_SIM_HOME" in_wt $OK); rc=$?
check "does not build when it cannot save the lockfiles" '[ "$rc" -eq 69 ] && [[ "$out" == *"could not save"* ]] && [ ! -s "$EVENTS" ] && edited && [ "$(records)" -eq 0 ]' "rc=$rc $out"
fresh; out=$(FAKE_LISTING=fails in_wt $OK); rc=$?
check "nor when git cannot list them" '[ "$rc" -eq 69 ] && [[ "$out" == *"could not save"* ]] && [ ! -s "$EVENTS" ] && edited && [ "$(records)" -eq 0 ]' "rc=$rc $out"
out=$(FAKE_DISK_FULL="$WT/mobile/ios" in_wt $OK)
# shellcheck disable=SC2034
kept=$(sed -n 's/.*originals are in \([^ ]*\).*/\1/p' <<<"$out" | head -1)
check "says where the lockfiles are when it cannot restore them" '[ -n "$kept" ] && [ "$(cat "$kept$WT/$LOCK1")" = mine ]' "$out"
out=$(FAKE_DISK_FULL="$AGENT_SIM_HOME/logs" in_wt $OK); rc=$?
check "changes nothing when it cannot keep a copy of what it replaces" '[ "$rc" -eq 69 ] && [[ "$out" == *"could not restore"* ]] && [ "$(cat "$kept$WT/$LOCK1")" = mine ] && ! edited' "rc=$rc $out"
out=$(FAKE_LISTING=fails in_wt $OK); rc=$?
check "keeps the originals when it cannot list them" '[ "$rc" -eq 69 ] && [[ "$out" == *"could not restore"* ]] && [ "$(cat "$kept$WT/$LOCK1")" = mine ]' "rc=$rc $out"
in_wt $OK >/dev/null
check "and the next run restores them" edited "$(cat "$WT/$LOCK1" "$WT/$LOCK2")"
git -C "$WT" checkout -q -- .
touch -t 202601010000 "$AGENT_SIM_HOME/runs"/*; in_wt $OK >/dev/null
check "forgets a run that left nothing, after a week" '[ "$(records)" -eq 0 ]' "$(find "$AGENT_SIM_HOME/runs")"

for c in "clone fails" "boot fails" "clone hangs" "boot hangs"; do
  fresh; out=$(AGENT_SIM_CALL_TIMEOUT=1 FAKE_SIMCTL="$c" in_wt $OK); rc=$?
  check "stops before the build when simctl $c" '[ "$rc" -eq 69 ] && ! event flutter && [ "$(sims)" -eq 0 ]' "rc=$rc $out"
done
check "remembers only the one whose clone may still turn up" '[ "$(records)" -eq 1 ]' "$(find "$AGENT_SIM_HOME/runs")"
rm -rf "$AGENT_SIM_HOME/runs"/*
out=$(FAKE_SIMCTL='delete fails' in_wt $OK); rc=$?
check "says which simulator it could not delete" '[ "$rc" -eq 0 ] && [[ "$out" == *"could not delete"*SIM-* ]]' "rc=$rc $out"
in_wt $OK >/dev/null
check "and the next run deletes it" '[ "$(sims)" -eq 0 ]' "$(ls "$SIMS")"
# With a reader that leaves after one line, as `| head -1` does.
mkfifo "$SCRATCH/pipe"
start_unread() {
  head -1 <"$SCRATCH/pipe" >"$SCRATCH/line" &
  set -m; ( trap '' PIPE; cd "$WT/mobile" && exec bash "$SIM_TEST" "$@" ) >"$SCRATCH/pipe" 2>/dev/null & run_pid=$!; set +m
}
AGENT_SIM_TIMEOUT=1 FAKE_HOLD=testing start_unread $OK
check "still ends a hung test when nobody reads its output" 'await "! kill -0 $run_pid 2>/dev/null" && [ "$(sims)" -eq 0 ]' "$(ls "$SIMS")"
kill -KILL -- "-$run_pid" 2>/dev/null; ended
fresh; FAKE_HOLD=building start $OK; first=$run_pid; await 'event build-start'
rm -f "$SCRATCH/line"; start_unread $OK2; await '[ -s "$SCRATCH/line" ]'
touch "$XCODE"; rm "$HOLD"; wait "$first"; sleep 1; rm "$XCODE"; ended; rc=$?; touch "$HOLD"
check "and still deletes its simulator after queueing twice" '[ "$rc" -eq 0 ] && [ "$(sims)" -eq 0 ]' "rc=$rc $(ls "$SIMS")"

fresh
for s in $OK $OK2 $OK; do FAKE_BUILD=0.6 FAKE_HOLD=testing in_wt "$s" >/dev/null & done
await '[ "$(count build-end)" -eq 3 ]'
check "tests run side by side, each on its own simulator" '[ "$(sims)" -eq 3 ] && [ "$(count test-end)" -eq 0 ]' "$(cat "$EVENTS")"
rm "$HOLD"; wait; touch "$HOLD"
# shellcheck disable=SC2034
overlap=$(awk '/^build-start/{b++; if (b>1) o=1} /^build-end/{b--} END{print o+0}' "$EVENTS")
check "never builds two at once" '[ "$(count build-start)" -eq 3 ] && [ "$overlap" -eq 0 ]' "$(cat "$EVENTS")"
fresh
for s in $OK $OK2 $OK; do AGENT_SIM_MAX=1 in_wt "$s" >/dev/null & done; wait
# shellcheck disable=SC2034
most=$(awk '/^clone/{n++; if (n>m) m=n} /^delete/{n--} END{print m+0}' "$EVENTS")
check "AGENT_SIM_MAX caps the simulators" '[ "$most" -eq 1 ] && [ "$(count clone)" -eq 3 ]' "$(cat "$EVENTS")"

fresh; FAKE_HOLD=testing start $OK; await 'event build-end'
in_wt $OK2 >/dev/null
check "a new run leaves a running one alone" '[ "$(sims)" -eq 1 ] && flutters' "$(ls "$SIMS")"
rm "$HOLD"; ended; rc=$?; touch "$HOLD"
check "and that one still passes" '[ "$rc" -eq 0 ]' "rc=$rc $(cat "$SCRATCH/started")"
fresh; FAKE_HOLD=building start $OK; await 'event build-start'
out=$(AGENT_SIM_WAIT=1 in_wt $OK2); rc=$?
check "gives up on a queue that does not move" '[ "$rc" -eq 75 ] && [[ "$out" == *"gave up waiting"* ]] && [ "$(count clone)" -eq 1 ]' "rc=$rc $out"
rm "$HOLD"; ended; touch "$HOLD" "$XCODE"
fresh; start $OK; await 'grep -q "Xcode build" "$SCRATCH/started"'
check "waits for another session's Xcode build" '[ ! -s "$EVENTS" ]' "$(cat "$EVENTS")"
rm "$XCODE"; ended; rc=$?
check "and builds after it" '[ "$rc" -eq 0 ] && event flutter' "rc=$rc $(cat "$SCRATCH/started")"

# Claude Code stops a command with TERM to its process group, then KILL.
fresh; FAKE_SIMCTL='delete is slow' FAKE_HOLD=building start $OK; await 'event build-start'
kill -TERM -- "-$run_pid"; sleep 0.7; kill -KILL -- "-$run_pid" 2>/dev/null; ended
check "a stopped run still deletes its simulator" 'await "[ \"\$(sims)\" -eq 0 ]"' "$(ls "$SIMS")"
check "restores the lockfiles and ends flutter" 'clean && ! flutters' "$(git -C "$WT" status --porcelain)"
FAKE_HOLD=testing start $OK; await 'event "build-end" && [ "$(sims)" -eq 1 ]'; kill -TERM "$run_pid"; ended; rc=$?
check "a stopped run says so in its exit code" '[ "$rc" -eq 143 ] && [ "$(sims)" -eq 0 ] && ! flutters' "rc=$rc $(ls "$SIMS")"
fresh; FAKE_LISTING='is slow' FAKE_HOLD=testing start $OK; await 'event listing'; kill -TERM "$run_pid"; ended; rc=$?
check "ends flutter when stopped while it restores the lockfiles" '[ "$rc" -eq 143 ] && [ "$(sims)" -eq 0 ] && clean && ! flutters' "rc=$rc $(cat "$EVENTS")"
fresh; FAKE_HOLD=building start $OK; await 'event build-start && ! clean'; kill -KILL "$run_pid"; ended
check "a killed run leaves its simulator, flutter and lockfiles behind" '[ "$(sims)" -eq 1 ] && flutters && ! clean'
# Another worktree has a killed build too.
OTHER="$AGENT_SIM_HOME/runs/divine-agent-run-other"; mkdir -p "$OTHER/saved$MAIN/${LOCK1%/*}"; echo old > "$OTHER/saved$MAIN/$LOCK1"
out=$(FAKE_SIMCTL='delete fails' in_wt $OK2)
check "a simulator that cannot be deleted stays on record" '[ "$(sims)" -eq 2 ] && [ "$(records)" -eq 3 ] && ! flutters' "$out $(find "$AGENT_SIM_HOME/runs")"
check "the next run restores the lockfiles" clean "$(git -C "$WT" status --porcelain)"
kept=$(sed -n 's/.*previous contents saved at //p' <<<"$out")
# shellcheck disable=SC2086  # two paths
held() { [ "$(cat $kept)" = $'rewritten\nrewritten' ]; }
check "and says where it keeps what they held" 'held && [[ "$out" == *"restoring $LOCK1 "* && "$out" == *"restoring $LOCK2 "* ]]' "$out"
out=$(FAKE_SIMCTL='list fails' in_wt $OK2); rc=$?
check "a failed list forgets nothing" '[ "$rc" -eq 69 ] && [ "$(sims)" -eq 2 ] && [ "$(records)" -eq 3 ]' "rc=$rc $out"
out=$(in_wt $OK2); rc=$?
check "the run after that deletes the simulators" '[ "$rc" -eq 0 ] && [ "$(sims)" -eq 0 ] && [ "$(records)" -eq 1 ]' "rc=$rc $(ls "$SIMS") $out"
check "and never touches another worktree's lockfiles" '[ "$(cat "$MAIN/$LOCK1")" = pinned ] && [ -f "$OTHER/saved$MAIN/$LOCK1" ]'
fresh; FAKE_SIMCTL='clone is late' start $OK; await 'event clone'; kill -TERM -- "-$run_pid"; sleep 0.7; kill -KILL -- "-$run_pid" 2>/dev/null; ended
in_wt $OK2 >/dev/null; await '[ "$(sims)" -eq 1 ]'
out=$(in_wt $OK2)
check "deletes a clone that turned up after its run was stopped" '[ "$(sims)" -eq 0 ] && [ "$(records)" -eq 1 ]' "$out $(ls "$SIMS")"
rm -rf "$OTHER"
out=$(AGENT_SIM_TIMEOUT=1 FAKE_HOLD=testing FAKE_STUBBORN=1 in_wt $OK); rc=$?
check "a hung test times out and cleans up" '[ "$rc" -eq 124 ] && [ "$(sims)" -eq 0 ] && clean' "rc=$rc $out"
check "with a process that ignores SIGTERM" '! kill -0 "$(cat "$STUBBORN")" 2>/dev/null'

fresh
check "other simulators are never touched" '[ "$(cat "$SIMS"/THEIRS-*)" = "$theirs" ] && ! grep -q THEIRS "$EVENTS.all"' "$(grep THEIRS "$EVENTS.all")"
check "no run is left on record" '[ "$(records)" -eq 0 ]' "$(find "$AGENT_SIM_HOME/runs")"

echo "Agent device tools: $pass passed, $fail failed."
[ "$fail" -eq 0 ]
