#!/bin/bash
# Builds TelegramFloat.app in this folder. Needs Xcode Command Line Tools.
set -e
cd "$(dirname "$0")"

if ! command -v swiftc >/dev/null 2>&1; then
  echo "swiftc not found. Run this first, then run me again:"
  echo "  xcode-select --install"
  exit 1
fi

APP="TelegramFloat.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "Compiling..."
swiftc -O TelegramFloat.swift -o "$APP/Contents/MacOS/TelegramFloat"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>TelegramFloat</string>
    <key>CFBundleIdentifier</key><string>local.sanskar.telegramfloat</string>
    <key>CFBundleExecutable</key><string>TelegramFloat</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.1</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true

echo
echo "Built. Starting it now."
open "$APP"
echo
echo "⌥Space  show or hide     Esc  hide     menu bar icon for the rest"
echo "First launch asks you to sign in to Telegram once, same account as your phone."
