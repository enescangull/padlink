#!/bin/sh
# Takes real App Store screenshots of the iOS app in a simulator, connected to the
# PadLink Mac app running on this Mac (start it first).
#
# Usage: tools/store_screenshots.sh "<simulator name>" <en|tr> <output dir>
#   e.g. tools/store_screenshots.sh "iPhone 17 Pro Max" en build/shots/iphone-en
#
# Driven by mobile/integration_test/store_screenshots_test.dart, which prints
# "PADLINK_SHOT <name>" whenever the app is ready for a capture.
set -eu

NAME="${1:?simulator name}"
LANG_CODE="${2:?language: en or tr}"
OUT="${3:?output dir}"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"

UDID="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
name = sys.argv[1]
devs = [d for rt, ds in json.load(sys.stdin)["devices"].items() if "iOS" in rt for d in ds if d["name"] == name]
print(devs[-1]["udid"] if devs else "")' "$NAME")"
[ -n "$UDID" ] || { echo "simulator not found: $NAME" >&2; exit 1; }

PIN="$(defaults read com.padlink.mac pin)"

# Language is read at boot: write it, then (re)boot.
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" >/dev/null
xcrun simctl spawn "$UDID" defaults write -g AppleLanguages -array "$LANG_CODE"
xcrun simctl spawn "$UDID" defaults write -g AppleLocale "$([ "$LANG_CODE" = tr ] && echo tr_TR || echo en_US)"
xcrun simctl shutdown "$UDID"
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" >/dev/null
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 \
  --wifiBars 3 --cellularMode active --cellularBars 4 --dataNetwork wifi

cd "$ROOT/mobile"
flutter drive -d "$UDID" \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/store_screenshots_test.dart \
  --dart-define=MAC_PIN="$PIN" 2>&1 |
while IFS= read -r line; do
  case "$line" in
    *PADLINK_SHOT\ *)
      shot="${line##*PADLINK_SHOT }"
      xcrun simctl io "$UDID" screenshot "$OUT/$shot.png" >/dev/null 2>&1
      echo "captured $OUT/$shot.png" ;;
    *"All tests passed"*|*"Some tests failed"*|*Error*|*EXCEPTION*) echo "$line" ;;
  esac
done
