#!/usr/bin/env bash
# Repository dependency ratchet (#12167). A repository must not depend on
# another repository (docs/ARCHITECTURE.md, "When a repository needs another
# one"). Each baseline key is `owner:target`:
#   badge_repository:likes_repository
#       a package named *_repository lists another under `dependencies`, or
#       its lib/ imports it. dev_dependencies are not counted.
#   lib/repositories/foo_repository.dart:LikesRepository
#       a class named *Repository in mobile/lib names another repository's
#       type in its body, or builds one. That includes the interface a
#       repository package declares for its own repository, such as
#       ProfileReader.
#
# Not counted: importing a repository library for a value type, a constant or
# a function signature; an interface declared outside the repository that
# implements it; and a repository that wraps another implementation of the
# interface it implements itself.
#
# Known gaps, left to review because the detector sees names, not types:
#   - a class whose name does not end in Repository or RepositoryImpl, a
#     repository in a package not named *_repository, and two repositories
#     inside one package
#   - extending or mixing in another repository, or two with the same base class
#   - a static member or a named constructor, such as LikesRepository.create(),
#     which looks like a constant or a static helper
#   - a provider read through a held Ref
#   - a typedef, an extension or a helper class that names the other repository
#
# Entries may only disappear. See lib/list_ratchet.sh for NEW/STALE/GROWTH.
#
# Inspect the sites (from mobile/, after `flutter pub get`):
#   dart scripts/lib/repository_dependency_detector.dart . --detail
# Regenerate after removing a dependency:
#   UPDATE_BASELINE=1 bash mobile/scripts/check_repository_dependencies.sh
# Usage (from the repo root or mobile/):
#   bash mobile/scripts/check_repository_dependencies.sh

set -euo pipefail
export LC_ALL=C

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOBILE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

RATCHET_LABEL="repository_dependencies"
BASELINE_FILE="$SCRIPT_DIR/baseline/repository_dependencies.txt"
BASELINE_REPO_PATH="mobile/scripts/baseline/repository_dependencies.txt"
BASE_REF="${REPOSITORY_DEPENDENCIES_BASELINE_BASE_REF:-origin/main}"
ALLOW_NO_BASE="${REPOSITORY_DEPENDENCIES_ALLOW_NO_BASE:-0}"
ALLOW_NO_BASE_VAR="REPOSITORY_DEPENDENCIES_ALLOW_NO_BASE"
DART_BIN="${REPOSITORY_DEPENDENCIES_DART:-dart}"
NEW_HINT="A repository depends on another repository. Pass in what it needs instead: a function for a single call, such as CuratedListVideosReader, or a small interface declared outside the other repository for several. Wire it in the provider. List the sites with 'dart scripts/lib/repository_dependency_detector.dart . --detail' from mobile/."
STALE_HINT="A baselined dependency is gone."
FOOTER="A repository must not depend on another repository; see 'When a repository
needs another one' in docs/ARCHITECTURE.md. The baseline may only shrink. See #12167."

# Plain `dart <file>` uses the package config without running native asset hooks.
emit_current() {
  if [[ ! -f "$MOBILE_DIR/.dart_tool/package_config.json" ]]; then
    echo "FAIL [$RATCHET_LABEL]: package config is missing. Run flutter pub get in mobile/." >&2
    return 2
  fi
  (cd "$MOBILE_DIR" && "$DART_BIN" scripts/lib/repository_dependency_detector.dart .) |
    LC_ALL=C sort -u
}

print_baseline_header() {
  cat <<'HEADER'
# Frozen baseline (#12167): repositories that depend on another repository, as
# `owner:target`. The owner is a package, or a file under mobile/lib. Generated
# by scripts/check_repository_dependencies.sh; entries may only disappear.
# docs/ARCHITECTURE.md says what removes each one. List the sites from mobile/
# with: dart scripts/lib/repository_dependency_detector.dart . --detail
HEADER
}

# shellcheck source=lib/list_ratchet.sh
source "$SCRIPT_DIR/lib/list_ratchet.sh"
run_list_ratchet
