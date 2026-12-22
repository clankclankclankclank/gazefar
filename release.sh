#!/bin/sh
# Tests, builds and packs dist/GazeFar.zip with its checksum. Nothing is uploaded.
set -eu
cd "$(dirname "$0")"
sh test.sh
sh build.sh
rm -rf dist
mkdir dist
ditto -c -k --keepParent GazeFar.app dist/GazeFar.zip
cd dist
shasum -a 256 GazeFar.zip | tee GazeFar.zip.sha256
