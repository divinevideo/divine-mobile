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
out=$("$GUARD" <<<'not-json' 2>/dev/null); rc=$?
check "malformed JSON payload fails closed" '[ "$rc" -eq 2 ]' "rc=$rc $out"

# The simulator command, in a stand-in worktree with stand-in simctl and flutter.
MAIN="$SCRATCH/main"; WT="$SCRATCH/wt"; SIMS="$SCRATCH/sims"; EVENTS="$SCRATCH/events"
RES=mobile/ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/swiftpm
mkdir -p "$WT/mobile/integration_test/e2e" "$WT/mobile/integration_test/helpers" "$WT/mobile/test" "$WT/$RES" "$SIMS" "$SCRATCH/bin"
: > "$EVENTS"
echo pinned > "$WT/$RES/Package.resolved"
suites="$WT/mobile/integration_test"
echo "import 'fake_relay.dart';" > "$suites/e2e/ok_test.dart"
echo "import 'fake_relay.dart';" > "$suites/e2e/ok2_test.dart"
echo "import 'package:patrol/patrol.dart';" > "$suites/e2e/patrol_test.dart"
echo "final u = 'ws://\$localHost:\$localRelayPort';" > "$suites/e2e/stack_test.dart"
echo "import '../helpers/relay_helpers.dart';" > "$suites/e2e/helper_test.dart"
echo "import 'harness.dart';" > "$suites/e2e/indirect_test.dart"
echo "import '../helpers/ports.dart';" > "$suites/e2e/harness.dart"
printf "import '../e2e/harness.dart';\nfinal u = localRelayPort;\n" > "$suites/helpers/ports.dart"
echo "import 'package:openvine/main.dart' as app;" > "$suites/e2e/app_test.dart"
echo "" > "$WT/mobile/test/unit_test.dart"
cp -R "$WT" "$MAIN"
git init -q "$MAIN"
# A linked worktree is told apart by its .git file, which this produces too.
git init -q --separate-git-dir="$SCRATCH/gitdir" "$WT"
git -C "$WT" add -A

# Stand-in simctl: one file per device, holding its name.
cat > "$SCRATCH/bin/xcrun" <<EOS
#!/bin/bash
S="$SIMS"; shift; c="\$1"; shift
fails_simctl() { case ",\${FAKE_SIMCTL_FAILS:-}," in *,"\$1",*) return 0 ;; *) return 1 ;; esac; }
case "\$c" in
  clone) u="SIM-\$RANDOM-\$\$"; echo "\$2" > "\$S/\$u"; echo "clone \$1 \$2" >> "$EVENTS"; echo "\$u" ;;
  rename) echo "\$2" > "\$S/\$1"; echo "rename \$1 \$2" >> "$EVENTS" ;;
  delete) ! fails_simctl "\$c" && { rm -f "\$S/\$1" "\$S/\$1.app"; echo "delete \$1" >> "$EVENTS"; } ;;
  get_app_container) [ -f "\$S/\$1.app" ] ;;
  uninstall|keychain) ! fails_simctl "\$c" && echo "\$c \$*" >> "$EVENTS" ;;
  listapps) ! fails_simctl "\$c" && echo '{"com.apple.mobilesafari":{},"co.openvine.app":{}}' ;;
  list) fails_simctl "\$c" && exit 1
        printf '{"devices":{"r":['; sep=; for f in "\$S"/*; do [ -f "\$f" ] || continue; case "\$f" in *.app) continue ;; esac
        printf '%s{"udid":"%s","name":"%s","state":"Shutdown"}' "\$sep" "\$(basename "\$f")" "\$(cat "\$f")"; sep=,; done; printf ']}}' ;;
  *) echo "\$c \$*" >> "$EVENTS" ;;
esac
EOS
printf '#!/bin/bash\ncat\n' > "$SCRATCH/bin/plutil"
# Stand-in flutter: builds for a moment, installs, then "tests".
cat > "$SCRATCH/bin/fake-flutter" <<EOS
#!/bin/bash
prev=; for a in "\$@"; do [ "\$prev" = "-d" ] && u="\$a"; prev="\$a"; done
echo "build-start \$u" >> "$EVENTS"
echo rewritten > "\$PWD/../$RES/Package.resolved"
sleep "\${FAKE_BUILD:-0.4}"; echo "build-end \$u" >> "$EVENTS"
touch "$SIMS/\$u.app"; echo "args \$*" >> "$EVENTS"
sleep "\${FAKE_RUN:-1.2}"; echo "test-end \$u" >> "$EVENTS"
exit "\${FAKE_EXIT:-0}"
EOS
chmod +x "$SCRATCH/bin/"*
export PATH="$SCRATCH/bin:$PATH" FLUTTER=fake-flutter AGENT_SIM_HOME="$SCRATCH/home" AGENT_SIM_POLL=0.1 AGENT_SIM_IGNORE_XCODEBUILD=1
unset AGENT_SIM_MAX AGENT_SIM_TIMEOUT AGENT_SIM_WAIT AGENT_SIM_TEMPLATE

sims() { find "$SIMS" -type f ! -name TEMPLATE | wc -l | tr -d ' '; }
in_wt() { ( cd "$WT/mobile" && bash "$SIM_TEST" "$@" 2>&1 ); }
orphans() { pgrep -f "$SCRATCH/bin/fake-flutter" >/dev/null; }
clean() { git -C "$WT" diff --quiet; }
start_long_run() {
  ( cd "$WT/mobile" && FAKE_RUN=30 exec bash "$SIM_TEST" integration_test/e2e/ok_test.dart >/dev/null 2>&1 ) & run_pid=$!
  for _ in $(seq 100); do [ "$(sims)" -ge 2 ] && break; sleep 0.1; done
}

out=$(in_wt integration_test/e2e/ok_test.dart); rc=$?
check "a missing template says how to make one" '[ "$rc" -eq 69 ] && [[ "$out" == *--make-template* ]]' "rc=$rc $out"
for step in listapps uninstall keychain; do
  out=$(FAKE_SIMCTL_FAILS=$step in_wt --make-template SOURCE); rc=$?
  check "deletes a template it could not clear: $step" '[ "$rc" -eq 69 ] && [ "$(sims)" -eq 0 ] && [[ "$out" != *"is ready"* ]]' "rc=$rc $out"
done
: > "$EVENTS"
out=$(in_wt --make-template SOURCE); rc=$?
check "makes the template via staging name then rename" \
  '[ "$rc" -eq 0 ] && grep -q "^clone SOURCE divine-agent-staging-" "$EVENTS" && grep -q "^rename SIM-.* divine-agent-template$" "$EVENTS"' "rc=$rc $(cat "$EVENTS")"
check "without third-party apps, keychain items or a running simulator" \
  'grep -q "^uninstall .* co.openvine.app$" "$EVENTS" && ! grep -q "com.apple.mobilesafari" "$EVENTS" && grep -q "^keychain .* reset$" "$EVENTS" && grep -q "^shutdown " "$EVENTS"' "$(cat "$EVENTS")"
out=$(in_wt --make-template SOURCE); rc=$?
check "makes only one" '[ "$rc" -eq 64 ] && [[ "$out" == *"already exists"* ]]' "rc=$rc $out"
mv "$SIMS"/SIM-* "$SIMS/TEMPLATE"; : > "$EVENTS"

for c in "integration_test/e2e/patrol_test.dart|Patrol" "integration_test/e2e/stack_test.dart|local stack" \
  "integration_test/e2e/helper_test.dart|local stack" "integration_test/e2e/indirect_test.dart|local stack" \
  "integration_test/e2e/app_test.dart|production" "test/unit_test.dart|integration_test/" "integration_test/nope_test.dart|not found" \
  "integration_test/e2e/ok_test.dart -d PHONE|picks the device" "integration_test/e2e/ok_test.dart --device-id=PHONE|picks the device" \
  "integration_test/e2e/ok_test.dart integration_test/e2e/stack_test.dart|only one suite" \
  "--check integration_test/e2e/ok_test.dart integration_test/e2e/stack_test.dart|only one suite" \
  "integration_test/e2e/ok_test.dart -- integration_test/e2e/stack_test.dart|only one suite"; do
  # shellcheck disable=SC2086
  out=$(in_wt ${c%%|*}); rc=$?
  check "refuse: ${c%%|*}" '[ "$rc" -eq 64 ] && [[ "$out" == *"${c##*|}"* ]]' "rc=$rc $out"
done
out=$(cd "$MAIN/mobile" && bash "$SIM_TEST" integration_test/e2e/ok_test.dart 2>&1); rc=$?
check "refuse the main checkout" '[ "$rc" -eq 64 ] && [[ "$out" == *worktree* ]]' "rc=$rc $out"
check "refusals create no simulator" '[ ! -s "$EVENTS" ]' "$(cat "$EVENTS")"

out=$(in_wt integration_test/e2e/ok_test.dart --plain-name x); rc=$?
check "passes the test's success through" '[ "$rc" -eq 0 ]' "rc=$rc $out"
check "forwards extra arguments" 'grep -q -- "--plain-name x" "$EVENTS"'
check "deletes its simulator" '[ "$(grep -c "^delete" "$EVENTS")" -eq 1 ] && [ "$(sims)" -eq 0 ]' "$(ls "$SIMS")"
check "keeps the template" '[ -f "$SIMS/TEMPLATE" ]'
check "restores Package.resolved" 'clean' "$(git -C "$WT" status --porcelain)"
out=$(FAKE_EXIT=1 in_wt integration_test/e2e/ok_test.dart); rc=$?
check "passes the test's failure through" '[ "$rc" -eq 1 ] && [ "$(sims)" -eq 0 ]' "rc=$rc"
echo mine > "$WT/$RES/Package.resolved"; in_wt integration_test/e2e/ok_test.dart >/dev/null
check "keeps an edit that was there before" '[ "$(cat "$WT/$RES/Package.resolved")" = mine ]' "$(cat "$WT/$RES/Package.resolved")"

: > "$EVENTS"
for s in ok ok2 ok; do FAKE_RUN=2 in_wt "integration_test/e2e/${s}_test.dart" >/dev/null & done; wait
# shellcheck disable=SC2034  # read inside check's eval
overlap=$(awk '/^build-start/{b++; if (b>1) o=1} /^build-end/{b--} END{print o+0}' "$EVENTS")
# shellcheck disable=SC2034
together=$(awk '/^build-end/{r++; if (r>m) m=r} /^test-end/{r--} END{print m+0}' "$EVENTS")
check "never builds two at once" '[ "$(grep -c ^build-start "$EVENTS")" -eq 3 ] && [ "$overlap" -eq 0 ]' "$(cat "$EVENTS")"
check "tests overlap" '[ "$together" -ge 2 ]' "$(cat "$EVENTS")"
check "each run has its own simulator" '[ "$(awk "/^build-start/{print \$2}" "$EVENTS" | sort -u | wc -l)" -eq 3 ]'
: > "$EVENTS"
for s in ok ok2 ok; do AGENT_SIM_MAX=1 FAKE_RUN=0.5 in_wt "integration_test/e2e/${s}_test.dart" >/dev/null & done; wait
# shellcheck disable=SC2034
most=$(awk '/^clone/{n++; if (n>m) m=n} /^delete/{n--} END{print m+0}' "$EVENTS")
check "AGENT_SIM_MAX caps the simulators" '[ "$most" -eq 1 ] && [ "$(grep -c ^clone "$EVENTS")" -eq 3 ]' "$(cat "$EVENTS")"

start_long_run
check "the long run is up" '[ "$(sims)" -ge 2 ] && orphans'
kill -TERM "$run_pid"; wait "$run_pid" 2>/dev/null
check "SIGTERM deletes the simulator" '[ "$(sims)" -eq 0 ]' "$(ls "$SIMS")"
check "SIGTERM ends flutter" '! orphans'
start_long_run
kill -KILL "$run_pid"; wait "$run_pid" 2>/dev/null
check "SIGKILL leaves a simulator behind" '[ "$(sims)" -ge 1 ]'
out=$(in_wt integration_test/e2e/ok_test.dart); rc=$?
check "the next run cleans it up and is not blocked" '[ "$rc" -eq 0 ] && [ "$(sims)" -eq 0 ]' "rc=$rc $(ls "$SIMS") $out"
check "and ends the orphaned flutter" '! orphans'

# SIGKILL during build (before app install) restores Package.resolved on the next run
# and preserves displaced contents in a backup file.
echo pinned > "$WT/$RES/Package.resolved"
( cd "$WT/mobile" && FAKE_BUILD=30 exec bash "$SIM_TEST" integration_test/e2e/ok_test.dart >/dev/null 2>&1 ) & build_pid=$!
for _ in $(seq 100); do [ "$(cat "$WT/$RES/Package.resolved")" = rewritten ] && break; sleep 0.1; done
kill -KILL "$build_pid"; wait "$build_pid" 2>/dev/null
check "SIGKILL during build left Package.resolved rewritten" '[ "$(cat "$WT/$RES/Package.resolved")" = rewritten ]'
out=$(in_wt integration_test/e2e/ok_test.dart); rc=$?
check "the next run restores Package.resolved from the killed build" '[ "$rc" -eq 0 ] && [ "$(cat "$WT/$RES/Package.resolved")" = pinned ]' "rc=$rc $(cat "$WT/$RES/Package.resolved")"
backup_file=$(printf '%s\n' "$out" | sed -n 's/.*previous contents saved at //p' | head -1)
check "displaced Package.resolved contents are backed up and reported" '[ -n "$backup_file" ] && [ -f "$backup_file" ] && [ "$(cat "$backup_file")" = rewritten ]' "$out"

# Recovery never touches another worktree's Package.resolved.
OTHER_RES="$SCRATCH/other-wt/Package.resolved"
mkdir -p "$(dirname "$OTHER_RES")"
echo "other-edit" > "$OTHER_RES"
echo "old-snap" > "$AGENT_SIM_HOME/runs/SIM-OTHER.resolved"
printf '%s\n' "$OTHER_RES" > "$AGENT_SIM_HOME/runs/SIM-OTHER.resolved_path"
out=$(in_wt integration_test/e2e/ok_test.dart); rc=$?
check "recovery does not overwrite another worktree's Package.resolved" '[ "$rc" -eq 0 ] && [ "$(cat "$OTHER_RES")" = "other-edit" ]' "rc=$rc $(cat "$OTHER_RES")"
rm -f "$AGENT_SIM_HOME/runs/SIM-OTHER.resolved" "$AGENT_SIM_HOME/runs/SIM-OTHER.resolved_path"

# Failed delete + failed simctl list keeps the ownership lockfile instead of discarding it.
echo "divine-agent-run-99999" > "$SIMS/SIM-STUCK"
: > "$AGENT_SIM_HOME/runs/SIM-STUCK.lock"
FAKE_SIMCTL_FAILS=delete,list in_wt integration_test/e2e/ok_test.dart >/dev/null 2>&1 || true
check "failed delete and list keeps the orphaned run lockfile" '[ -f "$AGENT_SIM_HOME/runs/SIM-STUCK.lock" ]'
out=$(in_wt integration_test/e2e/ok_test.dart); rc=$?
check "subsequent healthy run reaps the previously stuck simulator" '[ "$rc" -eq 0 ] && [ ! -f "$SIMS/SIM-STUCK" ] && [ ! -f "$AGENT_SIM_HOME/runs/SIM-STUCK.lock" ]' "rc=$rc $(ls "$SIMS")"

# Reaping never deletes an untracked simulator even if its name starts with divine-agent-run-.
echo "divine-agent-run-backup" > "$SIMS/MANUAL-BACKUP"
out=$(in_wt integration_test/e2e/ok_test.dart); rc=$?
check "reap preserves untracked simulators sharing the prefix" '[ "$rc" -eq 0 ] && [ -f "$SIMS/MANUAL-BACKUP" ]' "rc=$rc $(ls "$SIMS")"
rm -f "$SIMS/MANUAL-BACKUP"

out=$(AGENT_SIM_TIMEOUT=1 FAKE_RUN=30 in_wt integration_test/e2e/ok_test.dart); rc=$?
check "a hung test times out and cleans up" '[ "$rc" -eq 124 ] && [ "$(sims)" -eq 0 ]' "rc=$rc $out"

echo "Agent device tools: $pass passed, $fail failed."
[ "$fail" -eq 0 ]
