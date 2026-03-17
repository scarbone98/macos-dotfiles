#!/bin/bash

if [ "$SENDER" = "aerospace_workspace_change" ]; then
  # Update the workspace we just left
  if [ -n "$PREV_WORKSPACE" ]; then
    prevapps=$(aerospace list-windows --workspace "$PREV_WORKSPACE" | awk -F'|' '{gsub(/^ *| *$/, "", $2); print $2}')
    icon_strip=" "
    if [ -n "$prevapps" ]; then
      while read -r app; do
        icon_strip+=" $($CONFIG_DIR/plugins/icon_map_fn.sh "$app")"
      done <<< "$prevapps"
    else
      icon_strip=""
    fi
    sketchybar --set space.$PREV_WORKSPACE label="$icon_strip"
  fi
else
  FOCUSED_WORKSPACE="$(aerospace list-workspaces --focused)"
fi

# Update the focused workspace
apps=$(aerospace list-windows --workspace "$FOCUSED_WORKSPACE" | awk -F'|' '{gsub(/^ *| *$/, "", $2); print $2}')
icon_strip=" "
if [ -n "$apps" ]; then
  while read -r app; do
    icon_strip+=" $($CONFIG_DIR/plugins/icon_map_fn.sh "$app")"
  done <<< "$apps"
else
  icon_strip=""
fi
sketchybar --set space.$FOCUSED_WORKSPACE label="$icon_strip"
