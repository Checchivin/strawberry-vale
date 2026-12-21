#!/bin/sh
# Build from a disposable source copy, with matching local templates.
set -eu

if [ "$#" -ne 1 ]; then
  printf 'Usage: sh tools/build-macos.sh /absolute/output-directory\n' >&2
  exit 2
fi
engine=${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}
project=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd -P)
case "$1" in
  /*) ;;
  *) printf 'Use an absolute output directory.\n' >&2; exit 2 ;;
esac
mkdir -p "$1"
output=$(CDPATH='' cd -- "$1" && pwd -P)
case "$output/" in
  "$project/"*) printf 'Choose a folder outside the source project.\n' >&2; exit 2 ;;
esac
archive="$output/Starberry Vale.zip"
if [ -e "$archive" ]; then
  printf 'Choose an output directory without a Starberry Vale.zip.\n' >&2
  exit 2
fi
version=$("$engine" --version | sed 's/\.official.*$//')
templates=${STARBERRY_TEMPLATES:-"$HOME/Library/Application Support/Godot/export_templates/$version"}
if [ ! -f "$templates/macos.zip" ] || [ ! -f "$templates/version.txt" ] || [ "$(cat "$templates/version.txt")" != "$version" ]; then
  printf 'Install the matching macOS export template for %s and try again.\n' "$version" >&2
  exit 1
fi

scratch=$(mktemp -d /private/tmp/vale-export.XXXXXX)
mkdir -p "$scratch/project" "$scratch/home/Library/Application Support/Godot/export_templates" "$scratch/xdg/godot/export_templates"
ln -s "$templates" "$scratch/home/Library/Application Support/Godot/export_templates/$version"
ln -s "$templates" "$scratch/xdg/godot/export_templates/$version"
rsync -a --exclude .git --exclude .godot --exclude state "$project/" "$scratch/project/"
export HOME="$scratch/home" XDG_DATA_HOME="$scratch/xdg"
cd "$scratch/project"
"$engine" --headless --import > "$output/import.log" 2>&1
"$engine" --headless --export-release "Private macOS" "$archive" > "$output/export.log" 2>&1
test -s "$archive"
printf 'Private build: %s\nIsolated source and engine cache: %s\n' "$archive" "$scratch"
