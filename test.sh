#!/bin/sh
# Takes about 10 seconds and opens the panel briefly. `sh test.sh Previews` also redraws the screenshots.
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sources=$(ls Sources/*.swift | grep -v '/main.swift')
swiftc -target arm64-apple-macosx14.0 $sources Tests/main.swift -o "$tmp/gazefar-tests"
"$tmp/gazefar-tests" "$@"
