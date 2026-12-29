#!/bin/bash
# Builds a universal CalendarPrayerWidgets.app and a release zip in dist/.
# Pass --install to also install it to ~/Applications and open it.
set -euo pipefail
cd "$(dirname "$0")"

NAME="CalendarPrayerWidgets"
VERSION="$(cat VERSION)"
APP="dist/$NAME.app"
ARCHS=(--arch arm64 --arch x86_64)

swift build -c release "${ARCHS[@]}"
BIN="$(swift build -c release "${ARCHS[@]}" --show-bin-path)"

rm -rf "$APP" "dist/$NAME.zip"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/$NAME" "$APP/Contents/MacOS/$NAME"
cp "Sources/$NAME/Resources/"* THIRD-PARTY-NOTICES.md packaging/AppIcon.icns \
  "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>local.calendarprayerwidgets</string>
  <key>CFBundleName</key><string>$NAME</string>
  <key>CFBundleExecutable</key><string>$NAME</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$APP"
ditto -c -k --keepParent "$APP" "dist/$NAME.zip"
echo "Built $APP and dist/$NAME.zip"

if [[ "${1:-}" == "--install" ]]; then
  ./install.sh "dist/$NAME.zip"
fi
