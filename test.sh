#!/bin/sh
# Takes about 10 seconds and opens the panel briefly. `sh test.sh Previews` also redraws the screenshots.
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sources=$(ls Sources/*.swift | grep -v '/main.swift')
flags=""
if [ "${HEADLESS:-0}" = 1 ]; then flags="-DHEADLESS"; fi
swiftc $flags -target arm64-apple-macosx14.0 $sources Tests/main.swift -o "$tmp/gazefar-tests"
"$tmp/gazefar-tests" "$@" > "$tmp/checks" || { cat "$tmp/checks"; exit 1; }
cat "$tmp/checks"
grep -qx 'All checks passed' "$tmp/checks" || { echo "AppKit exited early. Use HEADLESS=1 sh test.sh without a menu bar." >&2; exit 1; }
