#!/bin/sh
# Builds in a temporary folder and replaces GazeFar.app only when every step succeeds.
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
app="$tmp/GazeFar.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$tmp/AppIcon.iconset"
swiftc Sources/Mark.swift Artwork/main.swift -o "$tmp/art"
"$tmp/art" "$tmp/AppIcon.iconset"
cp "$tmp/AppIcon.iconset/icon_512x512@2x.png" Brand/Icon.png
python3 Artwork/pack.py "$tmp/AppIcon.iconset" "$app/Contents/Resources/AppIcon.icns"
python3 Artwork/sounds.py "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
swiftc -O -target arm64-apple-macosx14.0 Sources/*.swift -o "$app/Contents/MacOS/GazeFar"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
rm -rf GazeFar.app
mv "$app" GazeFar.app
echo "Built GazeFar.app"
