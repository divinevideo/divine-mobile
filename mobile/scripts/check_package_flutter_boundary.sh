#!/usr/bin/env bash
# Package Flutter-reach ratchet (#3338). Freezes how each package under
# mobile/packages reaches the Flutter SDK through its RUNTIME dependencies, as
# resolved in mobile/.dart_tool/package_graph.json. Each baseline key is
# `package:kind`, strongest kind first:
#   sdk     the package declares flutter, flutter_web_plugins, or sky_engine;
#   plugin  a direct dependency from outside the workspace pulls Flutter in,
#           usually a Flutter plugin such as shared_preferences;
#   via     the package reaches Flutter only through other workspace packages.
# A package that is not listed does not reach Flutter at all. dev_dependencies,
# such as flutter_test, are not counted.
#
# Entries may only disappear or weaken. CI fails when an existing package
# starts reaching Flutter or moves to a stronger kind, and when a new package
# arrives as `plugin`, or as `sdk` without its own `flutter: plugin:` block.
# A new package may join as `via`, and a newly created first-party native
# plugin as `sdk`. Known gap: the key records only a package's strongest kind,
# so a listed package can add dependencies of that kind or a weaker one
# unnoticed (an `sdk` package anything; a `plugin` package another plugin or a
# Flutter-bound workspace package; a `via` package another Flutter-bound
# workspace package). Baseline reasons are not re-checked; `--detail` below
# lists the live carriers.
# See lib/list_ratchet.sh for NEW/STALE/GROWTH semantics and docs/ARCHITECTURE.md
# ("Which packages may depend on Flutter") for the policy this enforces.
#
# Why the resolved graph. This guard used to match only a `flutter: sdk:
# flutter` pair in a package's own pubspec, so a repository adding
# shared_preferences, which imports package:flutter, stayed green although its
# library, and every library importing it, could no longer load under plain
# `dart test`. The detector fails closed when the graph is missing or a
# package's declared dependencies no longer match it. It does not compare the
# graph with pubspec.lock, so run `flutter pub get` after pulling; CI runs it
# before the guards.
#
# Inspect the carriers (from mobile/, after `flutter pub get`):
#   dart scripts/lib/package_flutter_reach_detector.dart . --detail
# Regenerate after a package stops reaching Flutter or weakens its kind, or to
# add a new package the rules above allow:
#   UPDATE_BASELINE=1 bash mobile/scripts/check_package_flutter_boundary.sh
# Usage (from the repo root or mobile/):
#   bash mobile/scripts/check_package_flutter_boundary.sh

set -euo pipefail
export LC_ALL=C

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOBILE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

RATCHET_LABEL="package_flutter_boundary"
BASELINE_FILE="$SCRIPT_DIR/baseline/package_flutter_reach.txt"
BASELINE_REPO_PATH="mobile/scripts/baseline/package_flutter_reach.txt"
BASE_REF="${PACKAGE_FLUTTER_BASELINE_BASE_REF:-origin/main}"
ALLOW_NO_BASE="${PACKAGE_FLUTTER_ALLOW_NO_BASE:-0}"
ALLOW_NO_BASE_VAR="PACKAGE_FLUTTER_ALLOW_NO_BASE"
DART_BIN="${PACKAGE_FLUTTER_BOUNDARY_DART:-dart}"
NEW_HINT="A package under mobile/packages reaches the Flutter SDK in a way the baseline does not allow. List what pulls it in with 'dart scripts/lib/package_flutter_reach_detector.dart . --detail' from mobile/, then remove that dependency: put a Flutter plugin such as shared_preferences behind an interface the app implements, and keep the package off workspace packages that need Flutter. A package that exists on ${BASE_REF} may not start reaching Flutter or move to a stronger kind than its entry there (sdk > plugin > via). A new package may be added with UPDATE_BASELINE=1 and a trailing '# reason' only as 'via', or as 'sdk' when it ships its own flutter: plugin: block. Anything else is a policy change to review in docs/ARCHITECTURE.md; regenerating the baseline alone keeps failing. The exception is a listed package whose new kind is no stronger than its entry on ${BASE_REF}: regenerate, and give the entry a new '# reason'."
STALE_HINT="A baseline entry no longer matches: its package stopped reaching Flutter, or now reaches it as the kind reported as NEW. For a package that exists on ${BASE_REF}, regenerating passes only when the new kind is no stronger than its entry there (sdk > plugin > via); otherwise remove the dependency. A new package follows the rules for NEW entries. When regenerating, give any entry whose kind changed a new '# reason'."
FOOTER="How the packages under mobile/packages reach the Flutter SDK is frozen:
an entry may only disappear or weaken (sdk > plugin > via). The policy and
the current groups are in docs/ARCHITECTURE.md ('Which packages may depend on
Flutter'); keep that page in step with this baseline. dev_dependencies are not
counted. See #3338."

# Plain `dart <file>` uses the package config without running native asset hooks.
emit_current() {
  if [[ ! -f "$MOBILE_DIR/.dart_tool/package_config.json" ]]; then
    echo "FAIL [$RATCHET_LABEL]: package config is missing. Run flutter pub get in mobile/." >&2
    return 2
  fi
  (cd "$MOBILE_DIR" && "$DART_BIN" scripts/lib/package_flutter_reach_detector.dart .) |
    LC_ALL=C sort -u
}

print_baseline_header() {
  cat <<'EOF'
# Frozen baseline (#3338): how each package under mobile/packages reaches the
# Flutter SDK through its RUNTIME dependencies, as `package:kind`, read from
# mobile/.dart_tool/package_graph.json:
#   sdk     declares flutter, flutter_web_plugins, or sky_engine
#   plugin  a direct dependency from outside the workspace pulls Flutter in
#   via     reaches Flutter only through other workspace packages
# A package that is not listed does not reach Flutter; dev_dependencies are not
# counted. Generated by scripts/check_package_flutter_boundary.sh. An entry may
# only disappear or weaken; a new package may join only as `via`, or as `sdk`
# when it ships its own `flutter: plugin:` block. Policy and per-package
# rationale live in docs/ARCHITECTURE.md ("Which packages may depend on
# Flutter").
#
# Each reason says what pulls the package in: for `sdk`, the Flutter surface it
# uses; for `plugin`, the dependency from outside the workspace that pulls
# Flutter in; for `via`, the workspace packages it reaches Flutter through.
# Reasons are not re-checked, and regenerating drops the reason of an entry
# whose kind changed. List the live carriers from mobile/ with:
#   dart scripts/lib/package_flutter_reach_detector.dart . --detail
EOF
}

_kind_rank() {
  case "$1" in
    sdk) echo 3 ;;
    plugin) echo 2 ;;
    via) echo 1 ;;
    *) echo 0 ;;
  esac
}

_ships_own_plugin() {
  [[ -f "$1" ]] && awk '
    /^flutter:[[:space:]]*(#.*)?$/ { flutter = 1; next }
    /^[^[:space:]#]/ { flutter = 0 }
    flutter && /^  plugin:[[:space:]]*(#.*)?$/ { found = 1 }
    END { exit(found ? 0 : 1) }
  ' "$1"
}

# The growth the policy allows: an existing package moving to a weaker kind, a
# new package reaching Flutter only through listed packages, and a newly
# created first-party native plugin, which cannot avoid the Flutter SDK.
filter_baseline_growth() {
  local entry name kind base_kind
  while IFS= read -r entry; do
    [[ -z "$entry" ]] && continue
    name="${entry%%:*}"
    kind="${entry#*:}"
    if git -C "$MOBILE_DIR/.." cat-file -e "$BASE_REF:mobile/packages/$name/pubspec.yaml" 2>/dev/null; then
      base_kind="$(printf '%s\n' "$LR_MAIN_BASELINE" | awk -F: -v name="$name" '$1 == name { print $2; exit }')"
      if (( $(_kind_rank "$base_kind") > $(_kind_rank "$kind") )); then
        continue
      fi
    elif [[ "$kind" == via ]] ||
      { [[ "$kind" == sdk ]] && _ships_own_plugin "$MOBILE_DIR/packages/$name/pubspec.yaml"; }; then
      continue
    fi
    printf '%s\n' "$entry"
  done
}

# shellcheck source=lib/list_ratchet.sh
source "$SCRIPT_DIR/lib/list_ratchet.sh"
run_list_ratchet
