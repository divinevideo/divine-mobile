#!/bin/bash
# PreToolUse hook (Bash, Monitor, dart MCP): subagents stay off devices.
#
# A review agent once ran `flutter test integration_test/...` with no `-d` while
# a phone was attached (#10535). The rule is
# .claude/skills/validate-issue/flutter-lens.md §0; this catches the usual ways
# to break it.
#
# Claude Code puts `agent_id` on calls made inside a subagent only (checked on
# 2.1.354), so the main session is never blocked. A subagent's call that cannot
# be checked is. Starting Claude Code with DIVINE_ALLOW_AGENT_DEVICES=1 turns
# this off for the session, local stack included.
set -uo pipefail
[ "${DIVINE_ALLOW_AGENT_DEVICES:-}" != 1 ] || exit 0

INPUT=$(cat)

# Before anything that can fail, so that no failure blocks the main session.
# Quotes inside a JSON string are escaped, so this matches only the field itself.
case "$INPUT" in *'"agent_id"'*) ;; *) exit 0 ;; esac

if ! command -v jq >/dev/null 2>&1; then
  echo "agent-device-guard: jq is required to check a subagent's tool calls; install it" >&2
  exit 2
fi

if ! AGENT_ID=$(printf '%s' "$INPUT" | jq -er 'if has("agent_id") and .agent_id != null then (.agent_id | tostring) else "" end' 2>/dev/null); then
  echo "agent-device-guard: failed to parse hook payload with jq" >&2
  exit 2
fi
[ -n "$AGENT_ID" ] || exit 0

deny() {
  jq -n --arg reason "$1" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: $reason
    }
  }'
  exit 0
}

field() { printf '%s' "$INPUT" | jq -r "$1 // empty" 2>/dev/null; }

HOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SIM_TEST="$(cd "$HOOK_DIR/../.." && pwd)/mobile/scripts/agent_sim_test.sh"
TOOL=$(field '.tool_name') || deny "Blocked for subagents: agent-device-guard could not read tool_name from the hook payload."
case "$TOOL" in
  mcp__dart__*)
    case "${TOOL#mcp__dart__}" in
      vm_service|dtd|get_runtime_errors|hot_reload|hot_restart|widget_inspector|flutter_driver_command|launch_app|stop_app) HIT="$TOOL" ;;
      *) exit 0 ;;
    esac ;;
  *)
    if ! command -v python3 >/dev/null 2>&1; then
      deny "Blocked for subagents: python3 is unavailable, so agent-device-guard cannot verify whether this command reaches a device or the local stack."
    fi
    CMD=$(field '.tool_input.command') || deny "Blocked for subagents: agent-device-guard could not read tool_input.command from the hook payload."
    CWD=$(field '.cwd') || CWD=""
    if ! HIT=$(printf '%s' "$CMD" | GUARD_CWD="$CWD" python3 "$HOOK_DIR/lib/agent_device_guard.py" 2>/dev/null); then
      deny "Blocked for subagents: agent_device_guard.py failed while inspecting this command."
    fi
    [ -n "$HIT" ] || exit 0 ;;
esac

deny "Blocked for subagents: \`$HIT\` reaches a device, a running app or the shared local stack, which another session may be using (validate-issue flutter-lens.md §0). Stay on the host: analyze, format, code generation, and tests under test/. To run an integration_test/ suite, run this from your worktree, in the background, and wait for its result: $SIM_TEST integration_test/<suite>. It makes and deletes its own iOS simulator, and refuses suites that need the local stack, production or Patrol. For anything else, do not look for another way: put the exact command and what it should prove in your final report, so the main session can run it."
