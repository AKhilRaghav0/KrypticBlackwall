#!/bin/sh
# Packs the built app into a drag-to-install disk image. Usage: app/dmg/make.sh "dist/Name.app" dist/out.dmg
# app/dmg/DS_Store holds the window layout; run app/dmg/layout.sh after changing it.
set -e
here=$(dirname "$0")
name="Kryptic Blackwall"
work=$(mktemp -d)
mkdir -p "$work/stage/.background"
cp -R "$1" "$work/stage/"
ln -s /Applications "$work/stage/Applications"
swift "$here/background.swift" "$work/1x.png" 1
swift "$here/background.swift" "$work/2x.png" 2
tiffutil -cathidpicheck "$work/1x.png" "$work/2x.png" -out "$work/stage/.background/background.tiff" >/dev/null 2>&1
if [ -f "$here/DS_Store" ]; then cp "$here/DS_Store" "$work/stage/.DS_Store"; fi
hdiutil create -quiet -ov -volname "$name" -srcfolder "$work/stage" -fs HFS+ -format "${FORMAT:-UDZO}" "$2"
rm -rf "$work"
