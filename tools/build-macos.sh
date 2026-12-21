#!/bin/sh
# Build and check a private archive from a disposable source copy.
set -eu

if [ "$#" -ne 1 ]; then
  printf 'Usage: sh tools/build-macos.sh /absolute/output-directory\n' >&2
  exit 2
fi
fail() {
  printf '%s\n' "$1" >&2
  exit 1
}
[ "$(uname -s)" = Darwin ] || fail "Build the private app on macOS with Godot 4.7 and matching export templates."
project=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd -P)
engine=${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}
case "$engine" in
  /*) ;;
  *) engine=$(command -v "$engine") || fail "Set GODOT_BIN to the installed Godot 4.7 editor executable." ;;
esac
[ -x "$engine" ] || fail "Install Godot 4.7 or set GODOT_BIN to the editor executable."
version=$("$engine" --version | sed 's/\.official.*$//')
case "$version" in
  4.7.stable|4.7.*.stable) ;;
  *) fail "The private preset requires Godot 4.7 stable. Found $version." ;;
esac
templates=${STARBERRY_TEMPLATES:-"$HOME/Library/Application Support/Godot/export_templates/$version"}
if [ ! -r "$templates/macos.zip" ] || [ ! -r "$templates/version.txt" ] || [ "$(cat "$templates/version.txt")" != "$version" ]; then
  fail "Install the matching macOS export template for $version or set STARBERRY_TEMPLATES."
fi
case "$1" in
  /*) ;;
  *) fail "Use an absolute output directory." ;;
esac
mkdir -p "$1"
output=$(CDPATH='' cd -- "$1" && pwd -P)
case "$output/" in
  "$project/"*) fail "Choose a folder outside the source project." ;;
esac
archive="$output/Starberry Vale.zip"
lock="$output/.starberry-build-lock"
mkdir "$lock" 2>/dev/null || fail "Another build is using this output folder. Choose a new folder if the previous build was interrupted."
trap 'rmdir "$lock"' EXIT
for existing in "$archive" "$output/Starberry Vale.app" "$output/Play Starberry Vale.command"; do
  [ ! -e "$existing" ] && [ ! -L "$existing" ] || fail "Choose a folder without an existing Starberry Vale build or launcher."
done

scratch=$(mktemp -d /private/tmp/vale-export.XXXXXX)
mkdir -p "$scratch/project" "$scratch/inspect" \
  "$scratch/home/Library/Application Support/Godot/export_templates" "$scratch/xdg/godot/export_templates"
ln -s "$templates" "$scratch/home/Library/Application Support/Godot/export_templates/$version"
ln -s "$templates" "$scratch/xdg/godot/export_templates/$version"
rsync -a --exclude .git --exclude .godot --exclude state "$project/" "$scratch/project/"
cd "$scratch/project"
mkdir -p content/playtest
for fixture in family-pickup-v9.json controller-home-v9.json; do
  cp "tests/fixtures/$fixture" "content/playtest/$fixture"
done
export HOME="$scratch/home" XDG_DATA_HOME="$scratch/xdg"
"$engine" --headless --import > "$output/import.log" 2>&1 || fail "Import failed. See $output/import.log."
"$engine" --headless --export-release "Private macOS" "$scratch/Starberry Vale.zip" > "$output/export.log" 2>&1 ||
  fail "Export failed. See $output/export.log."
if grep -q -e 'SCRIPT ERROR' -e 'Failed to load script' "$output/import.log" "$output/export.log"; then
  fail "Godot reported a script error. See the build logs in $output."
fi
unzip -tq "$scratch/Starberry Vale.zip" > "$output/verification.log" || fail "The ZIP archive failed its integrity check."
ditto -x -k "$scratch/Starberry Vale.zip" "$scratch/inspect" || fail "Could not unpack the built application."
bundle="$scratch/inspect/Starberry Vale.app"
binary="$bundle/Contents/MacOS/Starberry Vale"
pack="$bundle/Contents/Resources/Starberry Vale.pck"
plist="$bundle/Contents/Info.plist"
expected=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
[ -x "$binary" ] && [ -s "$pack" ] && [ -s "$plist" ] || fail "The app archive is missing its executable, project data or property list."
[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleName' "$plist")" = "Starberry Vale" ] ||
  fail "The exported app title does not match Starberry Vale."
for key in CFBundleShortVersionString CFBundleVersion; do
  [ "$(/usr/libexec/PlistBuddy -c "Print :$key" "$plist")" = "$expected" ] ||
    fail "The exported $key does not match project version $expected."
done
codesign --verify --deep --strict "$bundle" || fail "The private app's local signature could not be verified."
lipo -archs "$binary" >> "$output/verification.log"
strings "$pack" > "$scratch/pack-paths.txt"
{
  find assets -type f \( -name '*.svg' -o -name '*.webp' -o -name '*.ttf' \) -print | sed 's/$/.import/'
  find content -type f -name '*.json' -print
  find ui -type f -name '*.tscn' -print | sed 's/$/.remap/'
  printf '%s\n' LICENSE assets/OFL.txt main.tscn.remap
} > "$scratch/required-paths.txt"
while IFS= read -r resource; do
  grep -Fq "$resource" "$scratch/pack-paths.txt" || fail "The project data is missing $resource."
done < "$scratch/required-paths.txt"
if grep -q '^tests/fixtures/' "$scratch/pack-paths.txt"; then
  fail "Unexpected test fixtures in the export. Only the two curated playtest profiles should be included."
fi
printf 'Verified Starberry Vale %s, local signature, and %s packaged resource paths.\n' \
  "$expected" "$(wc -l < "$scratch/required-paths.txt" | tr -d ' ')" >> "$output/verification.log"

ditto "$bundle" "$output/Starberry Vale.app"
install -m 755 "$project/tools/Play Starberry Vale.command" "$output/Play Starberry Vale.command"
# The initial check protects existing products. The final hard link or exclusive
# copy also avoids replacing an archive if another build wins this output folder.
if ! ln "$scratch/Starberry Vale.zip" "$archive" 2>/dev/null; then
  (set -C; cat "$scratch/Starberry Vale.zip" > "$archive") ||
    fail "The archive already exists or could not be copied."
fi
printf 'Private build: %s\nPlaytest launcher: %s\nVerification: %s\n' \
  "$archive" "$output/Play Starberry Vale.command" "$output/verification.log"
