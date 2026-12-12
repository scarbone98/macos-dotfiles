#!/usr/bin/env bash

if [ "$1" = "$FOCUSED_WORKSPACE" ]; then
  sketchybar --set $NAME background.color=0x88FF0000 background.border_color=0xFFFF0000 label.shadow.drawing=on icon.shadow.drawing=on background.border_width=2
else
  sketchybar --set $NAME background.color=0x44FFFFFF background.border_color=0xAAFFFFFF label.shadow.drawing=off icon.shadow.drawing=off background.border_width=0
fi
