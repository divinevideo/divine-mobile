#!/usr/bin/env bash
# This job only requests a release. The protected driver verifies the launcher
# against Codemagic and reads its build inputs directly before starting a worker.
set -euo pipefail

if [[ "${CM_BRANCH:-}" != main || -n "${CM_TAG:-}" ]]; then
  echo 'Start a new release request on the main branch without a tag.' >&2
  exit 1
fi
case "${1:-}" in
  ios) workflow=ios_testflight_release ;;
  android) workflow=android_store_release ;;
  macos) workflow=macos_testflight_release ;;
  *) echo 'Unknown release platform.' >&2; exit 1 ;;
esac
[[ "${CM_BUILD_ID:-}" =~ ^[0-9a-f]{24}$ ]] || { echo 'Missing Codemagic build ID.' >&2; exit 1; }

repo=divinevideo/divine-mobile
echo "Follow the release in https://github.com/$repo/actions/workflows/$workflow.yml"
# Never retry an ambiguous POST automatically.
gh api --hostname github.com --method POST "repos/$repo/dispatches" \
  -f "event_type=codemagic-$1-release" -f "client_payload[build_id]=$CM_BUILD_ID"
echo 'GitHub accepted the request. Check Actions for the signed build and upload result.'
