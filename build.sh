#!/bin/bash
# SPDX-License-Identifier: AGPL-3.0-only
set -eu
cd "$(dirname "$0")"
app=build/QuotaBar.app
if [ -L "$app" ]; then exit 1; fi
rm -rf "$app"
mkdir -p "$app/Contents/"{MacOS,Resources}
for arch in arm64 x86_64; do
  swiftc -target "${arch}-apple-macosx14.0" -O main.swift Providers.swift -o "build/QuotaBar-$arch"
done
lipo -create build/QuotaBar-{arm64,x86_64} -output "$app/Contents/MacOS/QuotaBar"
cp LICENSE usage.json "$app/Contents/Resources/"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleName</key><string>QuotaBar</string>
<key>CFBundleIdentifier</key><string>io.github.mdrzn.QuotaBar</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0.0</string>
<key>CFBundleExecutable</key><string>QuotaBar</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force -s - "$app"
