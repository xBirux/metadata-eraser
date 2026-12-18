#!/bin/zsh
# Builds build/MetadataEraser-<version>.dmg: branded background, app + Applications shortcut.
# Requires Finder (AppleScript) to lay out the window; run from a logged-in macOS session.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/build-app.sh
APP="build/Metadata Eraser.app"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$APP/Contents/Info.plist")
VOL="Metadata Eraser"
DMG="build/MetadataEraser-$VERSION.dmg"
WORK=$(mktemp -d)
STAGE="$WORK/stage"

mkdir -p "$STAGE/.background"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
swift scripts/make-dmg-background.swift "$WORK" >/dev/null
tiffutil -cathidpicheck "$WORK/background.png" "$WORK/background@2x.png" -out "$STAGE/.background/background.tiff" 2>/dev/null
cp Resources/AppIcon.icns "$STAGE/.VolumeIcon.icns"

# Detach any stale mount with the same name
for d in /Volumes/"$VOL"*(N); do hdiutil detach "$d" -force >/dev/null || true; done

hdiutil create -quiet -srcfolder "$STAGE" -volname "$VOL" -fs HFS+ -format UDRW -ov "$WORK/rw.dmg"
DEVICE=$(hdiutil attach -readwrite -noverify -noautoopen "$WORK/rw.dmg" | awk '/Apple_HFS/ {print $1}')
MOUNT="/Volumes/$VOL"
SetFile -a C "$MOUNT" 2>/dev/null || true   # use .VolumeIcon.icns
SetFile -a E "$MOUNT/Metadata Eraser.app" 2>/dev/null || true  # hide ".app"

osascript <<APPLESCRIPT
tell application "Finder"
  tell disk "$VOL"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {200, 120, 840, 548}
    set opts to the icon view options of container window
    set arrangement of opts to not arranged
    set icon size of opts to 112
    set text size of opts to 13
    set background picture of opts to file ".background:background.tiff"
    set position of item "Metadata Eraser.app" of container window to {170, 225}
    set position of item "Applications" of container window to {470, 225}
    update without registering applications
    delay 1
    close
  end tell
end tell
APPLESCRIPT

sync
hdiutil detach "$DEVICE" -quiet
rm -f "$DMG"
hdiutil convert "$WORK/rw.dmg" -quiet -format UDZO -imagekey zlib-level=9 -o "$DMG"
rm -rf "$WORK"
echo "Built $DMG"
