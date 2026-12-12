#!/bin/sh

MEMSIZE_CACHE="/tmp/sketchybar_memsize"
VAL_CACHE="/tmp/sketchybar_mem"

if [ -f "$MEMSIZE_CACHE" ]; then
  read -r total_mem < "$MEMSIZE_CACHE"
else
  total_mem="$(sysctl -n hw.memsize)"
  printf '%s\n' "$total_mem" > "$MEMSIZE_CACHE"
fi

val="$(vm_stat | awk -v tm="$total_mem" '
  NR == 1 {
    for (i = 1; i <= NF; i++) if ($i ~ /^[0-9]+$/) { ps = $i + 0; break }
  }
  /Pages active/     { active = int($NF) * ps }
  /Pages wired/      { wired  = int($NF) * ps }
  /Pages compressed/ { comp   = int($NF) * ps }
  END {
    used = active + wired + comp
    pct  = int(used * 100 / tm)
    clr  = (pct >= 90) ? "0xAAFF0000" : ((pct >= 70) ? "0xAAFFAA00" : "0xFFFFFFFF")
    printf "%.1f/%.0fG|%s", used / 1073741824, tm / 1073741824, clr
  }
')"

if [ -f "$VAL_CACHE" ]; then
  read -r prev < "$VAL_CACHE"
  [ "$prev" = "$val" ] && exit 0
fi

printf '%s\n' "$val" > "$VAL_CACHE"
icon="${val%|*}"
clr="${val#*|}"
sketchybar --set "$NAME" icon="$icon" icon.color="$clr"
