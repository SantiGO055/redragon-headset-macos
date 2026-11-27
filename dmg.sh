#!/bin/sh
# Genera SidetoneBar-<version>.dmg con la app y un acceso a /Applications.
# Arma todo en una carpeta temporal (fuera de iCloud/Escritorio) para no corromper el bundle.
set -e
cd "$(dirname "$0")"
VER=$(plutil -extract CFBundleShortVersionString raw SidetoneBar.app/Contents/Info.plist 2>/dev/null || echo 1.0)
./build.sh
codesign -v SidetoneBar.app
TMP=$(mktemp -d)
ditto SidetoneBar.app "$TMP/stage/SidetoneBar.app"
ln -s /Applications "$TMP/stage/Applications"
hdiutil create -volname "SidetoneBar" -srcfolder "$TMP/stage" -fs HFS+ -format UDZO -ov "$TMP/out.dmg" >/dev/null
mv "$TMP/out.dmg" "SidetoneBar-$VER.dmg"
rm -rf "$TMP"
echo "OK: $(pwd)/SidetoneBar-$VER.dmg"
