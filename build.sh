#!/bin/bash
# SPDX-License-Identifier: AGPL-3.0-only
set -eu
cd "$(dirname "$0")"
sdk=$(./sparkle.sh)
VERSION=$(cat VERSION)
app=build/QuotaBar.app
if [ -L "$app" ]; then exit 1; fi
rm -rf "$app"
mkdir -p "$app/Contents/"{MacOS,Resources}
for arch in arm64 x86_64; do
  swiftc -F "$sdk" -framework Sparkle -Xlinker -rpath -Xlinker '@executable_path/../Frameworks' -target "${arch}-apple-macosx14.0" -O main.swift Providers.swift Updates.swift IdleRestart.swift -o "build/QuotaBar-$arch"
done
lipo -create build/QuotaBar-{arm64,x86_64} -output "$app/Contents/MacOS/QuotaBar"
cp LICENSE usage.json "$app/Contents/Resources/"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleName</key><string>QuotaBar</string>
<key>CFBundleIdentifier</key><string>io.github.mdrzn.QuotaBar</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleExecutable</key><string>QuotaBar</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>SUFeedURL</key><string>https://github.com/mdrzn/QuotaBar/releases/latest/download/appcast.xml</string>
  <key>SUPublicEDKey</key><string>P60sWxgRT9UMiCOBeI/eNfizz/OTcHpTAHsIoiwvTNs=</string>
  <key>SURequireSignedFeed</key><true/>
  <key>SUVerifyUpdateBeforeExtraction</key><true/>
  <key>SUEnableAutomaticChecks</key><true/>
  <key>SUAutomaticallyUpdate</key><true/>
  <key>SUScheduledCheckInterval</key><integer>86400</integer>
</dict></plist>
PLIST
mkdir -p "$app/Contents/Frameworks"
ditto --noextattr --noqtn "$sdk/Sparkle.framework" "$app/Contents/Frameworks/Sparkle.framework"
cp "$sdk/LICENSE" "$app/Contents/Resources/Sparkle-LICENSE.txt"
codesign --force -s - "$app"
codesign --verify --deep --strict "$app"
