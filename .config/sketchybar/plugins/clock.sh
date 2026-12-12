#!/bin/sh

CACHE_FILE="/tmp/sketchybar_clock"
NOW="$(date '+%a %d %b   %H:%M')"

if [ -f "$CACHE_FILE" ] && [ "$(cat "$CACHE_FILE")" = "$NOW" ]; then
  exit 0
fi

printf '%s' "$NOW" > "$CACHE_FILE"
sketchybar --set "$NAME" label="$NOW"
