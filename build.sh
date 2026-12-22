#!/bin/sh
# Builds the app and a shareable zip in dist/ (needs Xcode and the .NET 10 SDK).
set -e
cd "$(dirname "$0")"
swift build -c release --package-path app
NAME="Kryptic Blackwall"
rm -rf dist
APP="dist/$NAME.app/Contents"
mkdir -p "$APP/MacOS" "$APP/Resources"
cp app/.build/release/Blackwall "$APP/MacOS/"
strip -S "$APP/MacOS/Blackwall"   # drops build paths from the binary
# PathMap keeps the builder's home folder out of the shipped DLLs.
rm -rf src/bin src/obj vendor/WolvenKit/*/bin vendor/WolvenKit/*/obj
dotnet publish src -c Release "-p:PathMap=$PWD=/src%2c$HOME=/home" -r osx-arm64 --self-contained -p:PublishReadyToRun=true -o "$APP/Resources/engine" -p:DebugType=none -v quiet
cp LICENSE LICENSE-* "$APP/Resources/"
swift app/icon.swift dist/icon.png
cp app/art/banner.jpg app/art/ui/*.png "$APP/Resources/"
mkdir dist/AppIcon.iconset
for s in 16 32 128 256 512; do
  sips -z $s $s dist/icon.png --out dist/AppIcon.iconset/icon_${s}x${s}.png >/dev/null
  sips -z $((s*2)) $((s*2)) dist/icon.png --out dist/AppIcon.iconset/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns dist/AppIcon.iconset -o "$APP/Resources/AppIcon.icns"
rm -rf dist/AppIcon.iconset dist/icon.png
cat > "$APP/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>$NAME</string>
<key>CFBundleDisplayName</key><string>$NAME</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleIdentifier</key><string>local.krypticblackwall.saveeditor</string>
<key>CFBundleExecutable</key><string>Blackwall</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>${VERSION:-0.1.0}</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --deep -s - "dist/$NAME.app"
ditto -c -k --keepParent "dist/$NAME.app" "dist/KrypticBlackwall-arm64.zip"
app/dmg/make.sh "dist/$NAME.app" dist/KrypticBlackwall-arm64.dmg
echo "Built dist/KrypticBlackwall-arm64.dmg, dist/$NAME.app and dist/KrypticBlackwall-arm64.zip"
