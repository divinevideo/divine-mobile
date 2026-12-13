#!/usr/bin/env bash
# ABOUTME: Verifies Cashu wallet compile-time gating stays disabled on iOS/macOS/Play.
# ABOUTME: Guards wallet_build_config.dart default and codemagic.yaml defines separation.

set -euo pipefail
export LC_ALL=C

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOBILE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="$(cd "$MOBILE_DIR/.." && pwd)"

CONFIG_FILE="$MOBILE_DIR/lib/config/wallet_build_config.dart"
CODEMAGIC_FILE="$REPO_ROOT/codemagic.yaml"

if [ ! -f "$CONFIG_FILE" ]; then
  echo "FAIL [wallet_build_gating]: missing $CONFIG_FILE" >&2
  exit 1
fi

if ! grep -Fq "const bool kZapWalletCompiled = bool.fromEnvironment('ENABLE_ZAP_WALLET');" "$CONFIG_FILE"; then
  echo "FAIL [wallet_build_gating]: kZapWalletCompiled must default to false via bool.fromEnvironment('ENABLE_ZAP_WALLET')" >&2
  exit 1
fi

python3 - "$CODEMAGIC_FILE" <<'PY'
import sys

text = open(sys.argv[1], encoding='utf-8').read()

def extract_block(anchor: str) -> str:
    marker = f'- &{anchor}\n'
    idx = text.find(marker)
    if idx < 0:
        raise SystemExit(f'FAIL [wallet_build_gating]: anchor &{anchor} not found in codemagic.yaml')
    rest = text[idx + len(marker):]
    lines = []
    for line in rest.splitlines():
        if line.startswith('    - &') or (line and not line.startswith(' ')):
            break
        lines.append(line)
    return '\n'.join(lines)

shorebird_defines = extract_block('write_shorebird_dart_defines')
if 'ENABLE_ZAP_WALLET' in shorebird_defines:
    raise SystemExit('FAIL [wallet_build_gating]: write_shorebird_dart_defines must never set ENABLE_ZAP_WALLET')

build_aab = extract_block('build_aab')
if 'zapstore/dart_defines.json' in build_aab or 'ENABLE_ZAP_WALLET' in build_aab:
    raise SystemExit('FAIL [wallet_build_gating]: Play build_aab must not use Zapstore wallet defines')

for forbidden in ('ios-build', 'macos-build'):
    idx = text.find(f'  {forbidden}:\n')
    if idx < 0:
        continue
    rest = text[idx + len(forbidden) + 4:]
    section = []
    for line in rest.splitlines():
        if line.startswith('  ') and not line.startswith('    ') and line.strip().endswith(':'):
            break
        section.append(line)
    body = '\n'.join(section)
    if 'write_zapstore_dart_defines' in body or 'zapstore/dart_defines.json' in body or 'ENABLE_ZAP_WALLET' in body:
        raise SystemExit(f'FAIL [wallet_build_gating]: workflow {forbidden} must never enable ENABLE_ZAP_WALLET')
PY

echo "OK [wallet_build_gating]: kZapWalletCompiled defaults false and iOS/macOS/Play builds stay isolated."
