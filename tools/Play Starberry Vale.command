#!/bin/sh
# Opens only the isolated playtest profiles, with their own persistent slots.
set -eu
here=$(CDPATH='' cd -- "$(dirname "$0")" && pwd -P)
binary="$here/Starberry Vale.app/Contents/MacOS/Starberry Vale"
backup="$HOME/Library/Application Support/Godot/app_userdata/Starberry Vale/Playtest/Backups"

printf '%s\n' 'Starberry Vale · Family playtest' '' \
  '1. Start sample adventure' \
  '2. Resume sample' \
  '3. Controller check · all five friends home' \
  '4. Open backup folder' \
  '5. Close' '' \
  'Start and Resume reopen your saved sample if it already exists.' \
  'To reset it, choose Reset sample in Parent settings.' ''
printf 'Choose 1–5: '
IFS= read -r choice || exit 0
case "$choice" in
  1|2) mode=--sample-adventure ;;
  3) mode=--controller-check ;;
  4) mkdir -p "$backup"; open "$backup"; exit ;;
  5|'') exit ;;
  *) printf 'Choose a number from 1 to 5.\n' >&2; exit 2 ;;
esac
if [ ! -x "$binary" ]; then
  printf 'Keep this launcher beside Starberry Vale.app from the private build.\n' >&2
  exit 1
fi
exec "$binary" -- "$mode"
