#!/bin/bash
# Swap all windows between two AeroSpace workspaces
# Usage: swap-workspaces.sh <workspace1> <workspace2>

WS1="$1"
WS2="$2"

if [ -z "$WS1" ] || [ -z "$WS2" ]; then
    echo "Usage: $0 <workspace1> <workspace2>"
    exit 1
fi

# Get window IDs in each workspace
WS1_WINDOWS=$(aerospace list-windows --workspace "$WS1" --format '%{window-id}')
WS2_WINDOWS=$(aerospace list-windows --workspace "$WS2" --format '%{window-id}')

# Move workspace 1 windows to workspace 2
while IFS= read -r wid; do
    [ -n "$wid" ] && aerospace move-node-to-workspace "$WS2" --window-id "$wid"
done <<< "$WS1_WINDOWS"

# Move workspace 2 windows (original) to workspace 1
while IFS= read -r wid; do
    [ -n "$wid" ] && aerospace move-node-to-workspace "$WS1" --window-id "$wid"
done <<< "$WS2_WINDOWS"

# Focus the target workspace
aerospace workspace "$WS2"

# Both workspaces' window sets changed — tell sketchybar to redraw the icons.
sketchybar --trigger aerospace_windows_change
