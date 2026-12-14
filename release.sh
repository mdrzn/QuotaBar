#!/bin/bash
# SPDX-License-Identifier: AGPL-3.0-only
set -euo pipefail
cd "$(dirname "$0")"
./build.sh
swiftc Providers.swift tests/main.swift -o build/tests
build/tests
app=build/QuotaBar.app
codesign --verify --strict --deep "$app"
archs=$(lipo -archs "$app/Contents/MacOS/QuotaBar")
[[ "$archs" == *arm64* && "$archs" == *x86_64* ]]
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
pkgbuild --component "$app" --identifier io.github.mdrzn.QuotaBar --version 1.0.0 --install-location /Applications \
  "$stage/QuotaBar-component.pkg"
name=QuotaBar-1.0.0-macOS-universal.pkg
productbuild --distribution installer/distribution.xml --resources installer/resources \
  --package-path "$stage" "build/$name"
pkgutil --expand-full "build/$name" "$stage/check"
installed="$stage/check/QuotaBar-component.pkg/Payload/QuotaBar.app"
codesign --verify --strict --deep "$installed"
diff -r "$installed" "$app"
installer -showChoicesXML -pkg "build/$name" -target / >/dev/null
(cd build && shasum -a 256 "$name" > "$name.sha256")
