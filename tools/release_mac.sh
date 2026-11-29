#!/bin/sh
# Builds a Developer ID–signed, notarized and stapled PadLink.app from the committed
# sources (HEAD) and writes PadLink-macOS.zip to the given output directory.
#
# One-time setup:
#   1. Xcode → Settings → Accounts → Manage Certificates → + → "Developer ID Application"
#   2. xcrun notarytool store-credentials padlink-notary \
#        --apple-id <apple id> --team-id <team id> --password <app-specific password>
#
# Usage: TEAM_ID=<team id> tools/release_mac.sh <output dir>
#   NOTARY_PROFILE (default: padlink-notary) selects the stored notarytool credentials.
set -eu

: "${TEAM_ID:?set TEAM_ID to your Apple Developer team id}"
NOTARY_PROFILE="${NOTARY_PROFILE:-padlink-notary}"
OUT="${1:?usage: TEAM_ID=... $0 <output dir>}"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"

git -C "$ROOT" archive HEAD mac | tar -x -C "$WORK"
cd "$WORK/mac"
xcodegen --quiet
xcodebuild -project PadLink.xcodeproj -scheme PadLink -configuration Release \
  -derivedDataPath build -destination 'generic/platform=macOS' -quiet \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="Developer ID Application" \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  ENABLE_HARDENED_RUNTIME=YES \
  CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
  OTHER_CODE_SIGN_FLAGS="--timestamp" \
  build

APP="$WORK/mac/build/Build/Products/Release/PadLink.app"
codesign --verify --deep --strict "$APP"

ditto -c -k --keepParent "$APP" "$WORK/notarize.zip"
xcrun notarytool submit "$WORK/notarize.zip" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$APP"
spctl --assess --type execute --verbose "$APP"

rm -f "$OUT/PadLink-macOS.zip"
ditto -c -k --keepParent "$APP" "$OUT/PadLink-macOS.zip"
shasum -a 256 "$OUT/PadLink-macOS.zip"
