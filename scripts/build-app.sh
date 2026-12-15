#!/bin/bash
# Builds build/DisplayToggle.app (menu bar only, ad-hoc signed for local use).
#   ./scripts/build-app.sh            build only
#   ./scripts/build-app.sh --install  also copy it to /Applications (needed for
#                                     a dependable "Launch at login")
set -euo pipefail
INSTALL=0
[ "${1:-}" = "--install" ] && INSTALL=1
cd "$(dirname "$0")/.."

# xcode-select may point at the Command Line Tools; prefer the full Xcode if it exists.
if [ -z "${DEVELOPER_DIR:-}" ] && [ -d /Applications/Xcode.app ]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

swift build -c release --product DisplayToggle
BIN="$(swift build -c release --show-bin-path)/DisplayToggle"

APP=build/DisplayToggle.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/DisplayToggle"
cp Assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>DisplayToggle</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleIdentifier</key><string>com.mrnh.displaytoggle</string>
  <key>CFBundleName</key><string>DisplayToggle</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>26.0</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$APP"
echo "Built $APP"

if [ "$INSTALL" = 1 ]; then
  # Quit a running copy first; quitting turns every display back on.
  pkill -TERM -x DisplayToggle 2>/dev/null && sleep 1 || true
  rm -rf /Applications/DisplayToggle.app
  cp -R "$APP" /Applications/
  echo "Installed /Applications/DisplayToggle.app (start it with: open /Applications/DisplayToggle.app)"
fi
