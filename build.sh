#!/bin/sh
set -e
cd "$(dirname "$0")"
APP=SidetoneBar.app
rm -rf build "$APP"; mkdir -p build "$APP/Contents/MacOS"
clang -c -O2 uac.c -o build/uac.o
swiftc -O -swift-version 5 -parse-as-library -import-objc-header uac.h App.swift build/uac.o \
  -framework IOKit -framework CoreFoundation -o "$APP/Contents/MacOS/SidetoneBar"
cat > "$APP/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleExecutable</key><string>SidetoneBar</string>
  <key>CFBundleIdentifier</key><string>local.sidetonebar</string>
  <key>CFBundleName</key><string>SidetoneBar</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PL
xattr -cr "$APP"
codesign -s - --force "$APP"
echo "OK: $(pwd)/$APP"
