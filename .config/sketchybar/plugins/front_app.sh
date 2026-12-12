#!/bin/sh
# icon.drawing=off in sketchybarrc, so skip expensive icon_map.sh lookup
[ "$SENDER" = "front_app_switched" ] && sketchybar --set "$NAME" label="$INFO"
