#!/bin/bash
# Installs or updates CalendarPrayerWidgets in ~/Applications and opens it.
# Usage: install.sh [path-to-zip]   (downloads the latest release by default)
set -euo pipefail

NAME="CalendarPrayerWidgets"
URL="https://github.com/mhassanist/CalendarPrayerTimeWidgets/releases/latest/download/$NAME.zip"
DEST="$HOME/Applications/$NAME.app"

fail() {
  echo "Error: $1" >&2
  exit 1
}

# Everything runs from main, so a partly downloaded script does nothing.
main() {
  [[ "$(uname)" == "Darwin" ]] || fail "this app only runs on macOS."
  [[ "$(sw_vers -productVersion | cut -d. -f1)" -ge 14 ]] || fail "macOS 14 or later is needed."

  WORK="$(mktemp -d)"
  trap 'rm -rf "$WORK"' EXIT

  local zip="${1:-}"
  if [[ -z "$zip" ]]; then
    zip="$WORK/$NAME.zip"
    echo "Downloading $NAME..."
    curl -fsSL --retry 3 "$URL" -o "$zip" || fail "the download failed."
  fi
  ditto -x -k "$zip" "$WORK/app"
  codesign --verify --strict "$WORK/app/$NAME.app" || fail "the app is damaged."

  # Quit a running copy before replacing it.
  local binary="$DEST/Contents/MacOS/$NAME"
  if pkill -f "^$binary"; then
    for _ in {1..20}; do
      pgrep -f "^$binary" >/dev/null || break
      sleep 0.25
    done
  fi

  mkdir -p "$HOME/Applications"
  rm -rf "$DEST"
  mv "$WORK/app/$NAME.app" "$DEST"
  open "$DEST"
  echo "Installed $DEST"
  echo "Use the calendar icon in the menu bar to choose widgets, your city and Launch at Login."
}

main "$@"
