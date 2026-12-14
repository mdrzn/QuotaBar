#!/bin/bash
# SPDX-License-Identifier: AGPL-3.0-only
set -eu
cd "$(dirname "$0")"
app=build/QuotaBar.app
mkdir -p "$app/Contents/"{MacOS,Resources}
MACOSX_DEPLOYMENT_TARGET=14.0 swiftc -O main.swift -o "$app/Contents/MacOS/QuotaBar"
cp read.py usage.json "$app/Contents/Resources/"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleName</key><string>QuotaBar</string>
<key>CFBundleIdentifier</key><string>io.github.mdrzn.QuotaBar</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleExecutable</key><string>QuotaBar</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force -s - "$app"
