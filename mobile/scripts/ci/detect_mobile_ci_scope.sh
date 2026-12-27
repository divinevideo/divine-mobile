#!/usr/bin/env bash
# ABOUTME: Classifies changed files for Mobile CI and automated QA workflows.
# ABOUTME: Uses one fail-open contract across pull requests, merge groups, and pushes.

set -euo pipefail

changed_files="$(mktemp)"
trap 'rm -f "$changed_files"' EXIT

scope_names=(docs_only app native ios_native android_native android ios service maestro_static smoke performance ci_config)

write_all_true() {
  for scope in "${scope_names[@]}"; do
    if [ "$scope" = "docs_only" ]; then
      echo "$scope=false" >> "$GITHUB_OUTPUT"
    else
      echo "$scope=true" >> "$GITHUB_OUTPUT"
    fi
  done
}

fall_open() {
  write_all_true
  echo "$1"
  exit 0
}

fetch_compare_files() {
  local base_sha="$1"
  local head_sha="$2"
  local label="$3"
  if [ -z "$base_sha" ] || [ -z "$head_sha" ]; then
    fall_open "$label is missing a base or head SHA; running all mobile QA."
  fi

  if ! gh api --method GET --paginate -F per_page=100 \
    "/repos/${GITHUB_REPOSITORY}/compare/${base_sha}...${head_sha}" \
    --jq '.files[]?.filename' > "$changed_files"; then
    fall_open "$label compare API call failed; running all mobile QA."
  fi

  local file_count
  file_count=$(( $(wc -l < "$changed_files") ))
  if [ "$file_count" -eq 0 ] || [ "$file_count" -ge 300 ]; then
    fall_open "$label returned $file_count files (empty or at the 300-file compare API cap); running all mobile QA."
  fi
}

case "${GITHUB_EVENT_NAME}" in
  pull_request)
    if ! changed_total=$(gh api "/repos/${GITHUB_REPOSITORY}/pulls/${PR_NUMBER}" --jq '.changed_files'); then
      fall_open "PR metadata API call failed; running all mobile QA."
    fi
    if ! [[ "$changed_total" =~ ^[0-9]+$ ]]; then
      fall_open "PR reported a non-numeric changed-file count; running all mobile QA."
    fi
    if [ "$changed_total" -gt 3000 ]; then
      fall_open "PR touches $changed_total files (> 3000 API cap); running all mobile QA."
    fi
    if ! gh api --method GET --paginate -F per_page=100 \
      "/repos/${GITHUB_REPOSITORY}/pulls/${PR_NUMBER}/files" \
      --jq '.[].filename' > "$changed_files"; then
      fall_open "PR files API call failed; running all mobile QA."
    fi
    file_count=$(( $(wc -l < "$changed_files") ))
    if [ "$file_count" -eq 0 ] || [ "$file_count" -ne "$changed_total" ]; then
      fall_open "PR returned $file_count files but reported $changed_total changed files; running all mobile QA."
    fi
    ;;
  merge_group)
    fetch_compare_files "${QUEUE_BASE_SHA:-}" "${QUEUE_HEAD_SHA:-}" "Merge group"
    ;;
  push)
    if [[ "${PUSH_BEFORE_SHA:-}" =~ ^0+$ ]]; then
      fall_open "Push has no comparable before SHA; running all mobile QA."
    fi
    fetch_compare_files "${PUSH_BEFORE_SHA:-}" "${PUSH_AFTER_SHA:-}" "Push"
    ;;
  workflow_dispatch)
    fall_open "Manual dispatch requested; running all mobile QA."
    ;;
  *)
    fall_open "Unsupported event ${GITHUB_EVENT_NAME}; running all mobile QA."
    ;;
esac

echo "Changed files:"
cat "$changed_files"

docs_only=true
app=false
native=false
ios_native=false
android_native=false
android=false
ios=false
service=false
maestro_static=false
smoke=false
performance=false
ci_config=false

while IFS= read -r path; do
  case "$path" in
    # A markdown file renders no pixel, builds no binary and exercises no
    # service suite, wherever it sits. Skipping the scope blocks outright
    # keeps a README inside a code directory from turning them on.
    *.md|docs/*|brand-guidelines/*|mobile/docs/*) continue ;;
    *) docs_only=false ;;
  esac

  case "$path" in
    .gitattributes|analytics-contract.lock|analytics-contract.manifest.json|.github/ci-timing-budgets.json)
      app=true ;;
    .github/workflows/mobile_ci.yaml|mobile/scripts/ci/detect_mobile_ci_scope.sh)
      app=true; native=true; ios_native=true; android=true; ios=true
      service=true; maestro_static=true; smoke=true; performance=true
      android_native=true
      ci_config=true ;;
    .github/workflows/*)
      # Four `guards`-job guards read workflow files as their only input
      # (package coverage floor, package CI floor, backend host defaults,
      # service suite coverage), and `mobile/test/tools/` holds the contract
      # tests that pin these workflows. Both live behind `app`, so a workflow
      # edit has to keep running it.
      app=true; ci_config=true ;;
    codemagic.yaml)
      ci_config=true ;;
    mobile/scripts/ci/*)
      app=true; ci_config=true ;;
    mobile/lib/*|mobile/test/*|mobile/integration_test/*|mobile/scripts/*|scripts/*)
      app=true ;;
    mobile/android/*|mobile/ios/*|mobile/macos/*|mobile/web/*|mobile/assets/*|mobile/fonts/*|mobile/overrides/*|mobile/l10n/*)
      app=true ;;
    mobile/pubspec.yaml|mobile/pubspec.lock|mobile/dart_test.yaml|mobile/analysis_options.yaml|mobile/build.yaml|mobile/l10n.yaml|mobile/*)
      app=true ;;
  esac

  case "$path" in
    # The guard manifest and its driver decide which native-gated guards run
    # and how, so editing either must schedule them the same way editing the
    # gated scripts does.
    .gitattributes|mobile/android/*|mobile/ios/*|mobile/macos/*|mobile/scripts/check_native_transport_security.sh|mobile/scripts/check_ios_shipping_versions.sh|mobile/scripts/check_ios_package_resolved_sync.sh|mobile/scripts/check_macos_app_store_config.sh|mobile/scripts/check_gradle_wrapper_checksum.sh|mobile/scripts/ci/detect_mobile_ci_scope.sh|mobile/scripts/ci/guards.tsv|mobile/scripts/ci/run_guards.sh)
      native=true ;;
  esac

  case "$path" in
    # The iOS Native Tests job compiles the Runner target together with every
    # plugin's Darwin sources and links whatever pods and Swift packages
    # pubspec.lock resolves, so each of those inputs can break it while the
    # Dart jobs stay green (#9381). `mobile/lib` is deliberately absent: the
    # XCTests never run Dart, and a macOS runner costs ten Linux minutes per
    # minute.
    #
    # `*` spans `/` in a case glob, so a package's example app would match
    # the arms below; nothing in the Runner target ever compiles one.
    mobile/packages/*/example/*) ;;
    mobile/ios/*|mobile/packages/*/ios/*|mobile/packages/*/darwin/*)
      ios_native=true ;;
    # Plugin registration and the generated Swift package are decided by the
    # pubspecs, and a pub workspace member never appears in pubspec.lock, so
    # each plugin's own pubspec has to be named here.
    mobile/pubspec.lock|mobile/pubspec.yaml|mobile/packages/*/pubspec.yaml)
      ios_native=true ;;
    # Both of these run inside the job itself: the ruby script as its own
    # step, and pre_build_ios.sh as the shared Runner scheme's BuildAction
    # pre-action. Same rule as check_gradle_wrapper_checksum.sh in the native
    # arm (#7201) — a change to the script must still schedule the job.
    mobile/scripts/ensure_ios_swift_package_floor.rb|mobile/pre_build_ios.sh)
      ios_native=true ;;
  esac

  case "$path" in
    # The Android App Unit Tests job compiles the app's Kotlin together with
    # every plugin's Android sources (#12359). The `android` scope below also
    # follows mobile/lib, which that job never compiles. A package's example
    # app is excluded for the same reason as in the iOS arm above.
    mobile/packages/*/example/*) ;;
    mobile/android/*|mobile/packages/*/android/*)
      android_native=true ;;
    # The pubspecs decide which plugins, at which versions, join the build.
    mobile/pubspec.lock|mobile/pubspec.yaml|mobile/packages/*/pubspec.yaml)
      android_native=true ;;
  esac

  case "$path" in
    mobile/android/*) android=true; smoke=true ;;
    mobile/ios/*) ios=true; smoke=true ;;
    mobile/lib/*|mobile/assets/*|mobile/fonts/*|mobile/integration_test/*|mobile/pubspec.yaml|mobile/pubspec.lock)
      android=true; ios=true; smoke=true ;;
  esac

  case "$path" in
    # Keep this in lockstep with detect_service_suite_scope.sh. That
    # detector decides which suites run; this one decides whether a merge
    # to main schedules them at all, so anything it treats as a service
    # dependency has to be here too — including the runner-level inputs
    # (pubspec, dart_test.yaml, the Linux embedder the suites build on).
    mobile/lib/*|\
    mobile/packages/*|\
    mobile/integration_test/e2e/*|\
    mobile/integration_test/helpers/*|\
    mobile/pubspec.yaml|\
    mobile/pubspec.lock|\
    mobile/dart_test.yaml|\
    mobile/linux/*|\
    .github/workflows/mobile_service_integration_tests.yaml|\
    .github/scripts/install_apt_packages.sh|\
    .github/scripts/use_ubuntu_archive_mirror.py|\
    mobile/scripts/ci/detect_service_suite_scope.sh|\
    mobile/scripts/ci/write_service_suite_bundle.sh|\
    mobile/scripts/check_service_suite_coverage.sh)
      service=true ;;
  esac

  case "$path" in
    mobile/e2e/maestro/*|mobile/scripts/check_maestro_copy_drift.sh|mobile/lib/l10n/app_*.arb|codemagic.yaml)
      maestro_static=true ;;
  esac

  case "$path" in
    mobile/lib/screens/feed/*|mobile/lib/widgets/video_feed*|mobile/lib/widgets/video_feed_item/*|mobile/lib/blocs/video_feed/*|mobile/lib/repositories/feed*|mobile/packages/feed_repository/*|mobile/packages/infinite_video_feed/*|mobile/test/screens/feed/*|mobile/test/widgets/video_feed*|mobile/test/blocs/video_feed/*|mobile/test/repositories/feed*|mobile/integration_test/*feed*|mobile/e2e/maestro/*feed*|mobile/e2e/maestro/*performance*)
      performance=true ;;
  esac
done < "$changed_files"

for scope in "${scope_names[@]}"; do
  echo "$scope=${!scope}" >> "$GITHUB_OUTPUT"
done

echo "Mobile QA scope:"
for scope in "${scope_names[@]}"; do
  echo "  $scope=${!scope}"
done
