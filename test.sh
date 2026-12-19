#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/deskcat-test.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
swiftc -O -module-cache-path "${DESKCAT_CACHE:-$tmp/cache}" -target "$(uname -m)-apple-macos13.0" Motion.swift Art.swift Keyboard.swift Snacks.swift Shape.swift Photo.swift PNG.swift Tests.swift -o "$tmp/test"
"$tmp/test" "$tmp"
