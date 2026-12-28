#!/usr/bin/env bash
# ABOUTME: Decides whether Desktop CI runs macOS and Windows builds alongside Linux.
# ABOUTME: Runs the full 3-OS matrix on schedule, dispatch, ci:desktop label, desktop paths, or API uncertainty.

set -euo pipefail

changed_files="$(mktemp)"
trap 'rm -f "$changed_files"' EXIT

LINUX_ONLY_MATRIX='{"include":[{"platform":"linux","architecture":"x64","runner":"ubuntu-24.04","bundle":"build/linux/x64/release/bundle"}]}'
# windows-2022 is pinned because the locked C++/WinRT plugins require Visual
# Studio 2022; MSVC 18 rejects their experimental coroutine headers.
FULL_MATRIX='{"include":[{"platform":"linux","architecture":"x64","runner":"ubuntu-24.04","bundle":"build/linux/x64/release/bundle"},{"platform":"windows","architecture":"x64","runner":"windows-2022","bundle":"build/windows/x64/runner/Release"},{"platform":"macos","architecture":"arm64","runner":"macos-15","bundle":"build/macos/Build/Products/Release/Divine.app"}]}'

emit_scope() {
  local run_macos_windows="$1"
  local message="$2"
  echo "run_macos_windows=${run_macos_windows}" >> "$GITHUB_OUTPUT"
  if [ "$run_macos_windows" = "true" ]; then
    echo "matrix=${FULL_MATRIX}" >> "$GITHUB_OUTPUT"
  else
    echo "matrix=${LINUX_ONLY_MATRIX}" >> "$GITHUB_OUTPUT"
  fi
  echo "$message"
  exit 0
}

matches_desktop_path() {
  local path="$1"
  case "$path" in
    mobile/macos/*|\
    mobile/ios/Runner/*.swift|\
    mobile/windows/*|\
    mobile/linux/*|\
    mobile/scripts/desktop/*|\
    mobile/pubspec.yaml|\
    mobile/pubspec.lock|\
    mobile/packages/divine_video_player/*|\
    mobile/packages/divine_camera/*|\
    mobile/lib/services/file_storage_transaction.dart|\
    mobile/lib/services/windows_secure_storage.dart|\
    mobile/lib/services/pending_verification_service.dart|\
    mobile/lib/ui/macos_menu_bar.dart|\
    mobile/test/tools/unsigned_macos_build_test.dart|\
    mobile/test/tools/macos_distribution_validation_test.dart|\
    mobile/test/services/file_storage_transaction_test.dart|\
    mobile/test/services/windows_secure_storage_*|\
    .github/workflows/desktop_ci.yaml|\
    mobile/scripts/ci/detect_desktop_ci_scope.sh)
      return 0
      ;;
    mobile/packages/*/example/*)
      return 1
      ;;
    mobile/packages/*/macos/*|\
    mobile/packages/*/windows/*|\
    mobile/packages/*/linux/*|\
    mobile/packages/*/darwin/*|\
    mobile/packages/*/pubspec.yaml)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

classify_changed_files() {
  local label="$1"
  local file_count="$2"
  echo "Changed ${label} files (${file_count}):"
  while IFS=$'\t' read -r current_path previous_path || [ -n "${current_path:-}" ]; do
    echo "  ${current_path}${previous_path:+ (from ${previous_path})}"
    if matches_desktop_path "$current_path"; then
      emit_scope "true" "Matched desktop-affecting path (${current_path}); running full desktop matrix."
    fi
    if [ -n "$previous_path" ] && matches_desktop_path "$previous_path"; then
      emit_scope "true" "Matched renamed desktop-affecting path (${previous_path}); running full desktop matrix."
    fi
  done < "$changed_files"
  emit_scope "false" "No desktop-affecting paths changed; running Linux desktop build only."
}

case "${GITHUB_EVENT_NAME:-}" in
  schedule)
    emit_scope "true" "Scheduled run; running full desktop matrix (Linux, Windows, macOS)."
    ;;
  workflow_dispatch)
    emit_scope "true" "Manual dispatch; running full desktop matrix (Linux, Windows, macOS)."
    ;;
  push)
    if [ -z "${PUSH_BEFORE_SHA:-}" ] || [ -z "${PUSH_AFTER_SHA:-}" ] || [[ "${PUSH_BEFORE_SHA}" =~ ^0+$ ]]; then
      emit_scope "true" "Push is missing a comparable before/after SHA; failing closed to full desktop matrix."
    fi
    if ! gh api --method GET --paginate -F per_page=100 \
      "/repos/${GITHUB_REPOSITORY}/compare/${PUSH_BEFORE_SHA}...${PUSH_AFTER_SHA}" \
      --jq '.files[]? | [.filename, (.previous_filename // "")] | @tsv' > "$changed_files"; then
      emit_scope "true" "Push compare API call failed; failing closed to full desktop matrix."
    fi
    file_count=$(( $(wc -l < "$changed_files") ))
    if [ "$file_count" -eq 0 ] || [ "$file_count" -ge 300 ]; then
      emit_scope "true" "Push compare returned ${file_count} files (empty or >= 300 API cap); failing closed to full desktop matrix."
    fi
    classify_changed_files "push" "$file_count"
    ;;
  pull_request)
    if [ "${PR_HAS_DESKTOP_LABEL:-false}" = "true" ]; then
      emit_scope "true" "PR carries ci:desktop label; running full desktop matrix (Linux, Windows, macOS)."
    fi
    if ! [[ "${PR_NUMBER:-}" =~ ^[0-9]+$ ]]; then
      emit_scope "true" "PR number is missing or non-numeric; failing closed to full desktop matrix."
    fi
    if ! pr_meta=$(gh api "/repos/${GITHUB_REPOSITORY}/pulls/${PR_NUMBER}" \
      --jq '[.changed_files, ([.labels[]?.name] | index("ci:desktop") != null)] | @tsv'); then
      emit_scope "true" "PR metadata API call failed; failing closed to full desktop matrix."
    fi
    IFS=$'\t' read -r changed_total api_has_label <<< "$pr_meta"
    if [ "${api_has_label:-false}" = "true" ]; then
      emit_scope "true" "PR carries ci:desktop label; running full desktop matrix (Linux, Windows, macOS)."
    fi
    if ! [[ "${changed_total:-}" =~ ^[0-9]+$ ]]; then
      emit_scope "true" "PR reported a non-numeric changed-file count; failing closed to full desktop matrix."
    fi
    if [ "$changed_total" -eq 0 ] || [ "$changed_total" -ge 300 ]; then
      emit_scope "true" "PR reports ${changed_total} changed files (empty or >= 300 API/cap limit); failing closed to full desktop matrix."
    fi
    if ! gh api --method GET --paginate -F per_page=100 \
      "/repos/${GITHUB_REPOSITORY}/pulls/${PR_NUMBER}/files" \
      --jq '.[] | [.filename, (.previous_filename // "")] | @tsv' > "$changed_files"; then
      emit_scope "true" "PR files API call failed; failing closed to full desktop matrix."
    fi
    file_count=$(( $(wc -l < "$changed_files") ))
    if [ "$file_count" -eq 0 ] || [ "$file_count" -ne "$changed_total" ] || [ "$file_count" -ge 300 ]; then
      emit_scope "true" "PR files list returned ${file_count} entries (expected ${changed_total}, cap 300); failing closed to full desktop matrix."
    fi
    classify_changed_files "PR" "$file_count"
    ;;
  *)
    emit_scope "true" "Unsupported event ${GITHUB_EVENT_NAME:-<empty>}; failing closed to full desktop matrix."
    ;;
esac
