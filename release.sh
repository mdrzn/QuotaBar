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
version=$(cat VERSION)
cp -R installer "$stage/"
sed -i '' "s/@VERSION@/$version/g" "$stage/installer/distribution.xml" "$stage/installer/resources/welcome.txt"
pkgbuild --component "$app" --identifier io.github.mdrzn.QuotaBar --version "$version" --install-location /Applications \
  "$stage/QuotaBar-component.pkg"
name=QuotaBar-$version-macOS-universal.pkg
productbuild --distribution "$stage/installer/distribution.xml" --resources "$stage/installer/resources" \
  --package-path "$stage" "build/$name"
pkgutil --expand-full "build/$name" "$stage/check"
installed="$stage/check/QuotaBar-component.pkg/Payload/QuotaBar.app"
codesign --verify --strict --deep "$installed"
# Compare the payload without traversing Sparkle framework symlinks.
changes=$(rsync -nrlci --delete "$installed/" "$app/")
if [[ -n "$changes" ]]; then echo "$changes" >&2; exit 1; fi
installer -showChoicesXML -pkg "build/$name" -target / >/dev/null
(cd build && shasum -a 256 "$name" > "$name.sha256")
