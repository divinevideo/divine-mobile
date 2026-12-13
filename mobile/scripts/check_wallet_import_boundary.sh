#!/usr/bin/env bash
# ABOUTME: Enforces Cashu wallet import isolation outside mobile/lib/features/wallet/.
# ABOUTME: Prevents iOS/macOS/Play core code from importing cashu_client or wallet_repository.

set -euo pipefail
export LC_ALL=C

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOBILE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

violations=()
while IFS= read -r file; do
  rel="${file#"$MOBILE_DIR"/}"
  case "$rel" in
    lib/features/wallet/*|lib/providers/wallet_providers.dart|lib/router/routes/wallet_routes.dart)
      continue
      ;;
  esac
  if grep -Eq "import[[:space:]]+['\"]package:(cashu_client|wallet_repository)/" "$file"; then
    violations+=("$rel")
  fi
done < <(find "$MOBILE_DIR/lib" -type f -name '*.dart' | sort)

if [ "${#violations[@]}" -gt 0 ]; then
  echo "FAIL [wallet_import_boundary]: cashu_client/wallet_repository imported outside wallet isolation boundary:" >&2
  for v in "${violations[@]}"; do
    echo "  $v" >&2
  done
  exit 1
fi

echo "OK [wallet_import_boundary]: all wallet package imports are isolated inside wallet boundary."
