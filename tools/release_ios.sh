#!/bin/sh
# Builds the PadLink iOS app with `flutter build ipa` and either exports an App Store
# .ipa or uploads it to App Store Connect (TestFlight). Signing is automatic via the
# Apple ID signed in to Xcode (Xcode → Settings → Accounts); TEAM_ID must be its team.
#
# Usage:
#   TEAM_ID=<team id> tools/release_ios.sh export <output dir>
#   TEAM_ID=<team id> tools/release_ios.sh upload
#
# BUILD_NUMBER defaults to a timestamp so every upload is unique.
set -eu

: "${TEAM_ID:?set TEAM_ID to your Apple Developer team id}"
MODE="${1:?usage: TEAM_ID=... $0 export <output dir> | upload}"
case "$MODE" in
  export) OUT="${2:?usage: TEAM_ID=... $0 export <output dir>}"; DESTINATION=export ;;
  upload) OUT=""; DESTINATION=upload ;;
  *) echo "unknown mode: $MODE" >&2; exit 64 ;;
esac
BUILD_NUMBER="${BUILD_NUMBER:-$(date +%Y%m%d%H%M)}"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

cat > "$WORK/ExportOptions.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>$DESTINATION</string>
  <key>teamID</key><string>$TEAM_ID</string>
  <key>signingStyle</key><string>automatic</string>
  <key>uploadSymbols</key><true/>
</dict>
</plist>
EOF

cd "$ROOT/mobile"
flutter build ipa --release --build-number "$BUILD_NUMBER" \
  --export-options-plist "$WORK/ExportOptions.plist"

if [ "$DESTINATION" = export ]; then
  mkdir -p "$OUT"
  cp build/ios/ipa/*.ipa "$OUT/"
  ls "$OUT"/*.ipa
fi
echo "build number: $BUILD_NUMBER"
