#!/bin/zsh
# Builds FolderNotes.app and installs it to ~/Applications.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release
APP=build/FolderNotes.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/FolderNotes "$APP/Contents/MacOS/FolderNotes"
cp icon/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>FolderNotes</string>
  <key>CFBundleDisplayName</key><string>FolderNotes</string>
  <key>CFBundleIdentifier</key><string>com.semiquant.foldernotes</string>
  <key>CFBundleExecutable</key><string>FolderNotes</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST

# Sign with a real identity when one exists: macOS ties the Accessibility grant to the
# signature, and an ad-hoc signature changes on every build, which silently drops the grant.
IDENTITY=$(security find-identity -v -p codesigning | awk -F'"' '/Apple Development|Developer ID/ {print $2; exit}')
codesign --force --deep -s "${IDENTITY:--}" --identifier com.semiquant.foldernotes "$APP"
echo "Signed with: ${IDENTITY:-ad-hoc (Accessibility must be re-granted after each build)}"

mkdir -p ~/Applications
pkill -x FolderNotes 2>/dev/null || true
rm -rf ~/Applications/FolderNotes.app
cp -R "$APP" ~/Applications/
echo "Installed ~/Applications/FolderNotes.app"
