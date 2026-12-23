#!/bin/bash
set -euo pipefail

VERSION=4.8
RELEASE="Godot_v$VERSION-stable"
BASE_URL="https://github.com/godotengine/godot-builds/releases/download/$VERSION-stable"
EDITOR="${RELEASE}_macos.arm64.zip"
TEMPLATES="${RELEASE}_export_templates.tpz"
EDITOR_SHA512=3df1db4f3b3ecfaf9d759166e3129881a3cf88e3c2ad9190cbd6d7831c42826aa13aa468e71d83c27368c6fabd0f5689b6902ce3ce350e60a04ac081ae8991b5
TEMPLATES_SHA512=1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307
DESTINATION="godot/editor_data/export_templates/$VERSION.stable"

download_release_file() {
  local file="$1" digest="$2"

  if [[ ! -f "$file" ]]; then
    curl --fail --silent --show-error --location --retry 3 "$BASE_URL/$file" --output "$file"
  fi

  printf '%s  %s\n' "$digest" "$file" | shasum -a 512 --check -
}

cd "$RUNNER_TEMP"
download_release_file "$EDITOR" "$EDITOR_SHA512"
download_release_file "$TEMPLATES" "$TEMPLATES_SHA512"

mkdir -p "$DESTINATION"
ditto -x -k "$EDITOR" godot
codesign --verify --deep --strict godot/Godot.app
touch godot/_sc_
unzip -qjo "$TEMPLATES" templates/macos.zip templates/linux_release.x86_64 \
  'templates/windows_release_x86_64*.exe' -d "$DESTINATION"
