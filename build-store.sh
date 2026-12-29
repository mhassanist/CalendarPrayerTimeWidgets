#!/bin/bash
# Builds the signed Mac App Store package in dist/store/.
# Usage: TEAM_ID=XXXXXXXXXX BUILD=1 ./build-store.sh [--upload]
# Each upload needs a higher BUILD number. Needs the Apple account signed in to Xcode.
set -euo pipefail
cd "$(dirname "$0")"

: "${TEAM_ID:?Set TEAM_ID to the Apple developer team ID}"
: "${BUILD:?Set BUILD to a number higher than the last upload}"
OUT="dist/store"
ARCHIVE="$OUT/CalendarPrayerWidgets.xcarchive"
DESTINATION="export"
[[ "${1:-}" == "--upload" ]] && DESTINATION="upload"

rm -rf "$OUT"
mkdir -p "$OUT"
xcodebuild archive -project AppStore.xcodeproj -scheme CalendarPrayerWidgets \
  -destination "generic/platform=macOS" -archivePath "$ARCHIVE" -allowProvisioningUpdates \
  DEVELOPMENT_TEAM="$TEAM_ID" MARKETING_VERSION="$(cat VERSION)" CURRENT_PROJECT_VERSION="$BUILD"

cat > "$OUT/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>$DESTINATION</string>
  <key>teamID</key><string>$TEAM_ID</string>
  <key>signingStyle</key><string>automatic</string>
</dict></plist>
PLIST
xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportPath "$OUT" \
  -exportOptionsPlist "$OUT/ExportOptions.plist" -allowProvisioningUpdates
echo "Finished: $DESTINATION"
