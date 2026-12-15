#!/bin/bash
# Run on the maintainer Mac with the original QuotaBar signing key in Keychain.
set -euo pipefail
cd "$(dirname "$0")"
version=$(cat VERSION)
sdk=$(./sparkle.sh)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git archive HEAD | tar -x -C "$tmp"
swiftc "$tmp/IdleRestart.swift" "$tmp/tests/idle.swift" -o "$tmp/check-idle"
"$tmp/check-idle"
[[ $(cat "$tmp/VERSION") == "$version" ]]
(cd "$tmp"; ./release.sh)
mkdir "$tmp/feed"
(cd "$tmp/build"; zip -qryX "$tmp/feed/QuotaBar.zip" QuotaBar.app)
"$sdk/bin/generate_appcast" --account io.github.mdrzn.QuotaBar --maximum-deltas 0 \
  --download-url-prefix "https://github.com/mdrzn/QuotaBar/releases/download/v$version/" "$tmp/feed"
swift tests/verify-update.swift "$tmp/feed" "$tmp/build/QuotaBar.app"
out="dist/v$version"
mkdir -p "$out"
cp "$tmp/feed/"{QuotaBar.zip,appcast.xml} "$out/"
cp "$tmp/build/QuotaBar-$version-macOS-universal.pkg"{,.sha256} "$out/"
echo "Ready for GitHub Releases: $out"
