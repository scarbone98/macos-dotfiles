#!/bin/bash
# Swap all windows between two AeroSpace workspaces (optimized: 1 query + parallel moves)
# Usage: swap-workspaces.sh <target_workspace>
#    or: swap-workspaces.sh <workspace1> <workspace2>

if [ "$#" -eq 1 ]; then
  WS2="$1"
  if [ -f /tmp/sketchybar_focused_ws ]; then
    read -r WS1 < /tmp/sketchybar_focused_ws
  fi
  [ -n "$WS1" ] || WS1="$(aerospace list-workspaces --focused)"
elif [ "$#" -eq 2 ]; then
  WS1="$1"
  WS2="$2"
else
  echo "Usage: $0 [workspace1] <workspace2>"
  exit 1
fi

[ -z "$WS1" ] || [ -z "$WS2" ] || [ "$WS1" = "$WS2" ] && exit 0

# Single aerospace query for all windows in both workspaces
ws1_ids=()
ws2_ids=()
while IFS='|' read -r ws wid; do
  ws="${ws//[[:space:]]/}"
  wid="${wid//[[:space:]]/}"
  [ -z "$wid" ] && continue
  if [ "$ws" = "$WS1" ]; then
    ws1_ids+=("$wid")
  elif [ "$ws" = "$WS2" ]; then
    ws2_ids+=("$wid")
  fi
done <<< "$(aerospace list-windows --all --format '%{workspace}|%{window-id}')"

# Move all windows in parallel
for wid in "${ws1_ids[@]}"; do
  aerospace move-node-to-workspace "$WS2" --window-id "$wid" &
done
for wid in "${ws2_ids[@]}"; do
  aerospace move-node-to-workspace "$WS1" --window-id "$wid" &
done
wait

# Focus target workspace and notify SketchyBar
aerospace workspace "$WS2"
sketchybar --trigger aerospace_windows_change
