#!/bin/bash
# PreToolUse hook (Bash, Monitor, dart MCP): subagents stay off devices.
#
# A review agent once ran `flutter test integration_test/...` with no `-d` while
# another session held the attached phone (#10535). The rule is
# .claude/skills/validate-issue/flutter-lens.md §0; this enforces it.
#
# Claude Code puts `agent_id` on calls made inside a subagent only (checked on
# 2.1.354), so the main session is never blocked. To let subagents drive devices
# for a whole session, start it with DIVINE_ALLOW_AGENT_DEVICES=1.
set -uo pipefail
[ "${DIVINE_ALLOW_AGENT_DEVICES:-}" != 1 ] || exit 0

INPUT=$(cat)
field() { printf '%s' "$INPUT" | jq -r "$1 // empty" 2>/dev/null; }
[ -n "$(field '.agent_id')" ] || exit 0

HOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SIM_TEST="$(cd "$HOOK_DIR/../.." && pwd)/mobile/scripts/agent_sim_test.sh"
TOOL=$(field '.tool_name')
case "$TOOL" in
  mcp__dart__*)
    case "${TOOL#mcp__dart__}" in
      vm_service|dtd|get_runtime_errors|hot_reload|hot_restart|widget_inspector|flutter_driver_command|launch_app|stop_app) HIT="$TOOL" ;;
      *) exit 0 ;;
    esac ;;
  *)
    HIT=$(field '.tool_input.command' | GUARD_CWD="$(field '.cwd')" python3 "$HOOK_DIR/lib/agent_device_guard.py" 2>/dev/null) || exit 0
    [ -n "$HIT" ] || exit 0 ;;
esac

jq -n --arg reason "Blocked for subagents: \`$HIT\` reaches a device, a running app or the shared local stack, which another session may be using (validate-issue flutter-lens.md §0). Stay on the host: analyze, format, code generation, and tests under test/. To run an integration_test/ suite, use the one sanctioned command from your worktree, with a 10-minute timeout: $SIM_TEST integration_test/<suite>. It makes and deletes its own iOS simulator, and refuses suites that need the local stack, production or Patrol. For anything else, do not look for another way: put the exact command and what it should prove in your final report, and the main session will run it." '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: $reason
  }
}'
