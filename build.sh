#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/deskcat.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
dest="${1:-$PWD/同桌猫.app}"
if [ -e "$dest" ]; then echo "目标已存在，请换一个输出路径"; exit 1; fi
app="$tmp/同桌猫.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources"
cp Info.plist "$app/"
cache="${DESKCAT_CACHE:-$tmp/swiftcache}"
swiftc -target "$(uname -m)-apple-macos13.0" -module-cache-path "$cache" Motion.swift Art.swift Keyboard.swift Snacks.swift Shape.swift Photo.swift PNG.swift Preview.swift -o "$tmp/previews"
"$tmp/previews" "$tmp" --icon
cp "$tmp/Cat.icns" "$app/Resources/Cat.icns"
for cpu in arm64 x86_64; do
    swiftc -target "$cpu-apple-macos13.0" -module-cache-path "$cache" -O App.swift Motion.swift Art.swift Keyboard.swift Snacks.swift Shape.swift Photo.swift PNG.swift Studio.swift -o "$tmp/DeskCat-$cpu"
done
lipo -create "$tmp/DeskCat-arm64" "$tmp/DeskCat-x86_64" -output "$app/MacOS/DeskCat"
codesign --force --sign - "$tmp/同桌猫.app"
codesign --verify --deep --strict --verbose=2 "$tmp/同桌猫.app"
mv "$tmp/同桌猫.app" "$dest"
echo "$dest"
