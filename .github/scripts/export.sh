#!/bin/bash
set -euo pipefail

GODOT="$RUNNER_TEMP/godot/Godot.app/Contents/MacOS/Godot"
STAGE=$(mktemp -d "$RUNNER_TEMP/aften.XXXXXXXX")
OUTPUT="$PWD/build/releases"
TEST="$PWD/tests/playthrough.gd"

run_playthrough() {
  "$GODOT" --headless --fixed-fps 120 "$@" --script "$TEST"
}

"$GODOT" --headless --import
run_playthrough

mkdir -p "$OUTPUT" "$STAGE/Licences"
cp artwork/font/OFL.txt "$STAGE/Licences/Jersey 10.txt"
"$GODOT" --headless --script "$PWD/.github/scripts/licences.gd" -- "$STAGE/Licences/Godot.txt"

for preset in Windows macOS Linux "Steam Deck"; do
  platform=${preset// /-}
  folder="$STAGE/$platform/Aften"
  mkdir -p "$folder"
  cp -R "$STAGE/Licences" "$folder/"

  case "$preset" in
    Windows) executable="$folder/Aften.exe" ;;
    macOS) executable="$folder/Aften.app" ;;
    *) executable="$folder/Aften.x86_64" ;;
  esac

  "$GODOT" --headless --export-release "$preset" "$executable"

  if [[ "$preset" == "Steam Deck" ]]; then
    cp docs/steam-deck.txt "$folder/Play on Steam Deck.txt"
  fi

  if [[ "$preset" == macOS ]]; then
    plutil -lint "$executable/Contents/Info.plist"
    codesign --verify --deep --strict "$executable"
    binary="$executable/Contents/MacOS/Aften"

    for architecture in arm64 x86_64; do
      lipo "$binary" -verify_arch "$architecture"
    done

    "$binary" --headless --fixed-fps 60 --quit-after 60
    run_playthrough --main-pack "$executable/Contents/Resources/Aften.pck"
  else
    run_playthrough --main-pack "$executable"
  fi

  case "$preset" in
    Windows|macOS)
      ditto -c -k --norsrc --keepParent "$folder" "$OUTPUT/Aften-$platform.zip"
      ;;
    *)
      COPYFILE_DISABLE=1 tar -czf "$OUTPUT/Aften-$platform.tar.gz" -C "$STAGE/$platform" Aften
      ;;
  esac
done
