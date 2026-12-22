#!/bin/sh
# Asks Finder to arrange the installer window and saves the result as app/dmg/DS_Store.
# Run by hand after ./build.sh; macOS may ask to let the terminal control Finder.
set -e
here=$(cd "$(dirname "$0")" && pwd)
name="Kryptic Blackwall"
work=$(mktemp -d)
rm -f "$here/DS_Store"
FORMAT=UDRW "$here/make.sh" "$here/../../dist/$name.app" "$work/rw.dmg"
hdiutil attach -quiet -noautoopen "$work/rw.dmg"
osascript <<APPLESCRIPT
tell application "Finder"
    tell disk "$name"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set bounds of container window to {200, 120, 860, 588}
        set opts to the icon view options of container window
        set arrangement of opts to not arranged
        set icon size of opts to 112
        set text size of opts to 12
        set background picture of opts to file ".background:background.tiff"
        set position of item "$name.app" of container window to {170, 230}
        set position of item "Applications" of container window to {490, 230}
        update without registering applications
        delay 2
        close
    end tell
end tell
APPLESCRIPT
sync; sleep 2
cp "/Volumes/$name/.DS_Store" "$here/DS_Store"
hdiutil detach -quiet "/Volumes/$name"
rm -rf "$work"
echo "Saved $here/DS_Store"
