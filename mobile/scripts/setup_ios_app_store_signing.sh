#!/usr/bin/env bash
# Sets up iOS App Store code signing on a Codemagic macOS runner.
#
# Fetches (or creates) the unified Apple Distribution certificate and App Store
# provisioning profiles for the main iOS app plus every shipping app-extension
# and Watch app target using the workflow's App Store Connect API integration,
# imports the certificate into the build keychain, authorizes Apple signing
# tools on the key partition list, and wires Xcode's signing settings plus
# export_options.plist.
#
# Required environment variables:
#   BUNDLE_ID                 - Main iOS bundle identifier (e.g. co.openvine.app)
#   IOS_EXTENSION_BUNDLE_IDS  - Whitespace/comma-separated shipping app-extension
#                               and Watch app bundle identifiers
#   CERTIFICATE_PRIVATE_KEY   - RSA PEM private key from the app-level
#                               `macos_signing_credentials` group matching the
#                               team's unified Apple Distribution certificate.
#   App Store Connect API credentials (injected automatically by Codemagic's
#   `integrations: app_store_connect: API key for Codemagic`).
set -euo pipefail

BUNDLE_ID="${BUNDLE_ID:-co.openvine.app}"
IOS_EXTENSION_BUNDLE_IDS="${IOS_EXTENSION_BUNDLE_IDS:-}"
PROFILES_DIR="${PROFILES_DIR:-$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles}"
XCODE_PROJECT="${XCODE_PROJECT:-ios/Runner.xcodeproj}"
EXPORT_OPTIONS_PLIST="${EXPORT_OPTIONS_PLIST:-$HOME/export_options.plist}"

if [ -z "${CERTIFICATE_PRIVATE_KEY:-}" ]; then
  cat >&2 <<'EOF'
ERROR: CERTIFICATE_PRIVATE_KEY is not set in the Codemagic build environment.

iOS App Store signing uses the persistent RSA private key in PEM format from
the app-level `macos_signing_credentials` group so Codemagic can match the
team's unified Apple Distribution certificate and auto-renew App Store
provisioning profiles via the App Store Connect API without manual uploads.
EOF
  exit 1
fi

if [ -z "$IOS_EXTENSION_BUNDLE_IDS" ]; then
  echo "ERROR: IOS_EXTENSION_BUNDLE_IDS must list every signed iOS app-extension and Watch app bundle ID." >&2
  exit 1
fi

find_app_signing_identity() {
  security find-identity -v -p codesigning \
    | sed -En 's/.*"((Apple Distribution|iPhone Distribution):[^"]*)".*/\1/p' \
    | head -1
}

TARGET_BUNDLE_IDS=("$BUNDLE_ID")
for ext_id in $(printf '%s' "$IOS_EXTENSION_BUNDLE_IDS" | tr ',' ' '); do
  if [ -n "$ext_id" ] && [ "$ext_id" != "$BUNDLE_ID" ]; then
    TARGET_BUNDLE_IDS+=("$ext_id")
  fi
done

mkdir -p "$PROFILES_DIR"
keychain initialize

for target_bundle_id in "${TARGET_BUNDLE_IDS[@]}"; do
  echo "Fetching iOS App Store certificate and profile for $target_bundle_id..."
  app-store-connect fetch-signing-files "$target_bundle_id" \
    --platform IOS \
    --type IOS_APP_STORE \
    --strict-match-identifier \
    --profiles-dir "$PROFILES_DIR" \
    --certificate-key="@env:CERTIFICATE_PRIVATE_KEY" \
    --create
done

keychain add-certificates

APP_SIGNING_IDENTITY="$(find_app_signing_identity)"
if [ -z "$APP_SIGNING_IDENTITY" ]; then
  echo "ERROR: No Apple Distribution or iPhone Distribution certificate found in keychain." >&2
  security find-identity -v -p codesigning >&2 || true
  exit 1
fi

# Authorize Apple signing tools (`codesign`, `productsign`) to access the
# imported private key non-interactively (`keychain initialize` uses an empty
# password by default). `keychain get-default` prints the raw path on stdout
# without mangling paths that contain spaces.
BUILD_KEYCHAIN="$(keychain get-default)"
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "" "$BUILD_KEYCHAIN" >/dev/null

# Select the newest non-expired App Store provisioning profile for every
# required shipping bundle ID so stale/expired profiles can never be picked.
PROFILE_PATHS_JSON=$(python3 - "$PROFILES_DIR" "${TARGET_BUNDLE_IDS[@]}" <<'PY'
import datetime
import glob
import json
import os
import plistlib
import subprocess
import sys

profiles_dir = sys.argv[1]
target_bundle_ids = sys.argv[2:]
now = datetime.datetime.now(datetime.timezone.utc)

best_by_bundle = {}
for path in sorted(glob.glob(os.path.join(profiles_dir, "*.mobileprovision"))):
    raw = subprocess.check_output(["security", "cms", "-D", "-i", path])
    plist = plistlib.loads(raw)
    # Exclude development/ad-hoc profiles that carry ProvisionedDevices.
    if plist.get("ProvisionedDevices"):
        continue
    expiration = plist.get("ExpirationDate")
    if expiration is None:
        continue
    if expiration.tzinfo is None:
        expiration = expiration.replace(tzinfo=datetime.timezone.utc)
    if expiration <= now:
        continue
    entitlements = plist.get("Entitlements", {})
    app_id = entitlements.get("application-identifier", "")
    teams = plist.get("TeamIdentifier") or []
    team_id = teams[0] if teams else ""
    prefix = f"{team_id}." if team_id else ""
    if prefix and app_id.startswith(prefix):
        bundle_id = app_id[len(prefix):]
    else:
        bundle_id = app_id
    if bundle_id not in target_bundle_ids:
        continue
    current = best_by_bundle.get(bundle_id)
    if current is None or expiration > current[0]:
        best_by_bundle[bundle_id] = (
            expiration,
            path,
            plist.get("Name", ""),
            plist.get("UUID", ""),
        )

missing = [bid for bid in target_bundle_ids if bid not in best_by_bundle]
if missing:
    sys.stderr.write(
        "ERROR: Missing active iOS App Store provisioning profile(s) in "
        f"{profiles_dir}: {', '.join(missing)}\n"
    )
    sys.exit(1)

selected = []
for bid in target_bundle_ids:
    expiration, path, name, uuid = best_by_bundle[bid]
    sys.stderr.write(
        f"  {bid}: {name} ({uuid}, expires {expiration.date().isoformat()})\n"
    )
    selected.append(path)

print(json.dumps(selected))
PY
)

SELECTED_PROFILES=()
while IFS= read -r profile_path; do
  if [ -n "$profile_path" ]; then
    SELECTED_PROFILES+=("$profile_path")
  fi
done < <(python3 -c 'import json, sys
for path in json.loads(sys.argv[1]):
    print(path)
' "$PROFILE_PATHS_JSON")

echo "Configuring iOS Xcode signing with $APP_SIGNING_IDENTITY..."
xcode-project use-profiles \
  --project "$XCODE_PROJECT" \
  --profile "${SELECTED_PROFILES[@]}" \
  --export-options-plist "$EXPORT_OPTIONS_PLIST" \
  --archive-method app-store

if [ ! -f "$EXPORT_OPTIONS_PLIST" ]; then
  echo "ERROR: xcode-project use-profiles did not generate $EXPORT_OPTIONS_PLIST" >&2
  exit 1
fi

plutil -lint "$EXPORT_OPTIONS_PLIST"

python3 - "$EXPORT_OPTIONS_PLIST" "${TARGET_BUNDLE_IDS[@]}" <<'PY'
import plistlib
import sys

plist_path = sys.argv[1]
target_bundle_ids = sys.argv[2:]
with open(plist_path, "rb") as handle:
    data = plistlib.load(handle)

profiles = data.get("provisioningProfiles") or {}
missing = [bid for bid in target_bundle_ids if not profiles.get(bid)]
if missing:
    sys.stderr.write(
        f"ERROR: {plist_path} is missing provisioningProfiles entries for: {', '.join(missing)}\n"
    )
    sys.exit(1)
PY
