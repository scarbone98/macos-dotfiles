#!/bin/sh

VAL_CACHE="/tmp/sketchybar_disk"

val="$(df -H / | awk 'NR==2 {
  pct = int($5)
  clr = (pct >= 90) ? "0xAAFF0000" : ((pct >= 75) ? "0xAAFFAA00" : "0xFFFFFFFF")
  printf "%s/%s|%s", $4, $2, clr
}')"

if [ -f "$VAL_CACHE" ]; then
  read -r prev < "$VAL_CACHE"
  [ "$prev" = "$val" ] && exit 0
fi

printf '%s\n' "$val" > "$VAL_CACHE"
icon="${val%|*}"
clr="${val#*|}"
sketchybar --set "$NAME" icon="$icon" icon.color="$clr"
