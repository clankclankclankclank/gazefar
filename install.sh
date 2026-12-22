#!/bin/sh
# Installs or updates GazeFar. https://github.com/clankclankclankclank/gazefar
#   curl -fsSL https://projects.deeronmohapatra.com/gazefar.sh | sh
# Set GAZEFAR_DIR to install somewhere other than /Applications.
set -eu

main() {
  url=https://github.com/clankclankclankclank/gazefar/releases/latest/download
  dir=${GAZEFAR_DIR:-/Applications}
  dim= blue= off=
  if [ -t 1 ]; then dim=$(printf '\033[2m') blue=$(printf '\033[96m') off=$(printf '\033[0m'); fi

  [ "$(uname -s)" = Darwin ] || fail "GazeFar is a Mac app."
  # Rosetta shells report x86_64, so ask the hardware.
  [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = 1 ] || fail "GazeFar needs a Mac with Apple silicon (M1 or newer)."
  [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 14 ] || fail "GazeFar needs macOS 14 or later."
  if [ ! -w "$dir" ]; then
    [ -z "${GAZEFAR_DIR:-}" ] || fail "Cannot write to $dir."
    dir=$HOME/Applications
    mkdir -p "$dir"
  fi

  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  fetch GazeFar.zip
  fetch GazeFar.zip.sha256
  (cd "$tmp" && shasum -a 256 -c GazeFar.zip.sha256 >/dev/null 2>&1) || fail "The download is damaged. Nothing was installed."
  ditto -x -k "$tmp/GazeFar.zip" "$tmp"
  codesign --verify --strict "$tmp/GazeFar.app" 2>/dev/null || fail "The app's signature does not match. Nothing was installed."
  version=$(plutil -extract CFBundleShortVersionString raw "$tmp/GazeFar.app/Contents/Info.plist")

  printf '\n%sGazeFar%s %s\n' "$blue" "$off" "$version"
  printf '%sVerified%s   sha256 and signature\n' "$dim" "$off"
  pkill -x GazeFar 2>/dev/null || true
  # A second copy quits by itself, so wait for the old one to close.
  for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -x GazeFar >/dev/null || break; sleep 0.5; done
  rm -rf "$dir/GazeFar.app"
  ditto "$tmp/GazeFar.app" "$dir/GazeFar.app"
  printf '%sInstalled%s  %s\n' "$dim" "$off" "$dir/GazeFar.app"
  open "$dir/GazeFar.app"
  printf '\n%s✓%s Ready. Click the eye in your menu bar.\n\n' "$blue" "$off"
}
fetch() {
  # Gives up on a stalled connection and tries again instead of hanging.
  curl -fsSL --connect-timeout 20 --speed-limit 1 --speed-time 15 --retry 3 --retry-all-errors "$url/$1" -o "$tmp/$1" ||
    fail "The download failed. Check your connection and try again."
}
fail() { echo "GazeFar: $1" >&2; exit 1; }

# Runs only once the whole script has arrived.
main
