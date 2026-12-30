#!/bin/sh
set -e
# Edit these three before release
VERSION="1.0.0"
BUNDLE_ID="com.Yani.cardvault"
OWNER="© 2026 Yani"
for a in arm64 x86_64; do swift build -c release --triple $a-apple-macosx14.0; done
rm -rf CardVault.app
APP=CardVault.app/Contents
mkdir -p $APP/MacOS $APP/Resources AppIcon.iconset
lipo -create .build/arm64-apple-macosx/release/CardVault .build/x86_64-apple-macosx/release/CardVault -output $APP/MacOS/CardVault
swift icon.swift
for s in 16 32 128 256 512; do
  sips -z $s $s icon.png --out AppIcon.iconset/icon_${s}x${s}.png >/dev/null
  sips -z $((s*2)) $((s*2)) icon.png --out AppIcon.iconset/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns AppIcon.iconset -o $APP/Resources/AppIcon.icns
cat > $APP/Info.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>CardVault</string>
<key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHumanReadableCopyright</key><string>$OWNER</string>
<key>NSRemovableVolumesUsageDescription</key><string>CardVault reads your cards and writes backups to your drives.</string>
<key>CFBundleName</key><string>CardVault</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force -s - CardVault.app
rm -rf dmg && mkdir dmg
cp -R CardVault.app dmg/
ln -s /Applications dmg/Applications
hdiutil create -volname CardVault -srcfolder dmg -ov -format UDZO CardVault-$VERSION.dmg
rm -rf dmg
echo "Built CardVault.app and CardVault-$VERSION.dmg"
