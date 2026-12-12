#!/bin/bash

VAL_CACHE="/tmp/sketchybar_batt"
BATT_INFO="$(pmset -g batt)"

[[ "$BATT_INFO" =~ ([0-9]+)% ]] || exit 0
PERCENTAGE="${BASH_REMATCH[1]}"

if [[ "$BATT_INFO" == *"AC Power"* ]]; then
  ICON=""
else
  case "$PERCENTAGE" in
    9[0-9]|100) ICON="" ;;
    [6-8][0-9]) ICON="" ;;
    [3-5][0-9]) ICON="" ;;
    [1-2][0-9]) ICON="" ;;
    *)          ICON="" ;;
  esac
fi

val="${ICON}|${PERCENTAGE}%"
if [ -f "$VAL_CACHE" ]; then
  read -r prev < "$VAL_CACHE"
  [ "$prev" = "$val" ] && exit 0
fi

printf '%s\n' "$val" > "$VAL_CACHE"
sketchybar --set "$NAME" icon="$ICON" label="${PERCENTAGE}%"
