#!/bin/sh

DEFCOLOR="0xFFFFFFFF"
WARNCOLOR="0xAAFFAA00"
ALERTCOLOR="0xAAFF0000"
NCPU_CACHE="/tmp/sketchybar_ncpu"
VAL_CACHE="/tmp/sketchybar_cpu"

if [ -f "$NCPU_CACHE" ]; then
  read -r cores < "$NCPU_CACHE"
else
  cores="$(sysctl -n hw.activecpu)"
  printf '%s\n' "$cores" > "$NCPU_CACHE"
fi

cpu_pct="$(ps -Ao %cpu= | awk -v c="$cores" '{s+=$1} END {printf "%.0f", s/c}')"

if [ "$cpu_pct" -ge 80 ]; then
  clr="$ALERTCOLOR"
elif [ "$cpu_pct" -ge 50 ]; then
  clr="$WARNCOLOR"
else
  clr="$DEFCOLOR"
fi

val="${cpu_pct}%|${clr}"
if [ -f "$VAL_CACHE" ]; then
  read -r prev < "$VAL_CACHE"
  [ "$prev" = "$val" ] && exit 0
fi

printf '%s\n' "$val" > "$VAL_CACHE"
sketchybar --set "$NAME" icon="${cpu_pct}%" icon.color="$clr"
