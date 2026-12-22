#!/bin/sh
# Builds dist/Blackwall.app (needs Xcode and the .NET 10 SDK).
set -e
cd "$(dirname "$0")"
swift build -c release --package-path app
rm -rf dist/Blackwall.app
APP=dist/Blackwall.app/Contents
mkdir -p "$APP/MacOS" "$APP/Resources"
cp app/.build/release/Blackwall "$APP/MacOS/"
dotnet publish src -c Release -r osx-arm64 --self-contained -p:PublishReadyToRun=true -o "$APP/Resources/engine" -p:DebugType=none -v quiet
cp LICENSE-* "$APP/Resources/"
cat > "$APP/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Blackwall</string>
<key>CFBundleIdentifier</key><string>local.blackwall.saveeditor</string>
<key>CFBundleExecutable</key><string>Blackwall</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --deep -s - dist/Blackwall.app
echo "Built dist/Blackwall.app"
