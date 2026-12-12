#!/bin/bash
# Renders workspace app-icon strips with state caching and delta updates so
# unchanged polls/events trigger zero SketchyBar redraws.

WORKSPACES="1 2 3 q w e a"
CACHE_FOCUSED="/tmp/sketchybar_focused_ws"
CACHE_RAW="/tmp/sketchybar_windows_raw"
CACHE_STATE="/tmp/sketchybar_ws_state"
CACHE_WS_TS="/tmp/sketchybar_ws_switched"

ACTIVE_STYLE=(background.color=0x88FF0000 background.border_color=0xFFFF0000 background.border_width=2 label.shadow.drawing=on icon.shadow.drawing=on)
INACTIVE_STYLE=(background.color=0x44FFFFFF background.border_color=0xAAFFFFFF background.border_width=0 label.shadow.drawing=off icon.shadow.drawing=off)

if [ "$SENDER" = "display_change" ]; then
  wide_displays="$(sketchybar --query displays | /opt/homebrew/bin/jq -r '[.[] | select(.frame.w >= 1400) | ."arrangement-id"] | join(",")' 2>/dev/null)"
  if [ -n "$wide_displays" ]; then
    sketchybar --set cpu display="$wide_displays" \
               --set memory display="$wide_displays" \
               --set disk display="$wide_displays"
  fi
  exit 0
fi

# Fast path if aerospace_workspace_change is triggered directly: swap 2 pills only
if [ "$SENDER" = "aerospace_workspace_change" ] && [ -n "$FOCUSED_WORKSPACE" ]; then
  prev="$PREV_WORKSPACE"
  [ -n "$prev" ] || [ ! -f "$CACHE_FOCUSED" ] || read -r prev < "$CACHE_FOCUSED"
  if [ "$prev" != "$FOCUSED_WORKSPACE" ]; then
    args=()
    [ -n "$prev" ] && args+=(--set "space.$prev" "${INACTIVE_STYLE[@]}")
    args+=(--set "space.$FOCUSED_WORKSPACE" "${ACTIVE_STYLE[@]}")
    sketchybar "${args[@]}"
  fi
  printf '%s\n' "$FOCUSED_WORKSPACE" > "$CACHE_FOCUSED"
  date +%s > "$CACHE_WS_TS"
  exit 0
fi

# On macOS front_app_switched / native space_windows_change, skip if caused by a
# workspace switch within the last 2s (prevents aerospace IPC contention during
# rapid switching). Explicit aerospace_windows_change always runs immediately.
if [ "$SENDER" = "front_app_switched" ] || [ "$SENDER" = "space_windows_change" ]; then
  now="$(date +%s)"
  ws_ts=0
  [ -f "$CACHE_WS_TS" ] && read -r ws_ts < "$CACHE_WS_TS"
  if [ $((now - ws_ts)) -lt 2 ]; then
    exit 0
  fi
  ( sleep 0.25; sketchybar --trigger aerospace_windows_change ) &
fi

# Single aerospace call for all windows
raw_windows="$(aerospace list-windows --all --format '%{workspace}|%{app-name}')"

# Fast short-circuit BEFORE sourcing the 793-line icon_map_fn.sh if unchanged
if [ -f "$CACHE_RAW" ] && [ "$(< "$CACHE_RAW")" = "$raw_windows" ]; then
  exit 0
fi
printf '%s' "$raw_windows" > "$CACHE_RAW"

# Load previous per-workspace strips for delta updates
for sid in $WORKSPACES; do
  eval "prev_strip_$sid=__UNSET__"
  eval "strip_$sid="
done
if [ -f "$CACHE_STATE" ]; then
  while IFS='|' read -r key val; do
    case " $WORKSPACES " in *" $key "*) eval "prev_strip_$key=\$val" ;; esac
  done < "$CACHE_STATE"
fi

source "$CONFIG_DIR/plugins/icon_map_fn.sh"

while IFS='|' read -r ws app; do
  ws="${ws//[[:space:]]/}"
  case " $WORKSPACES " in *" $ws "*) ;; *) continue ;; esac
  app="${app#"${app%%[![:space:]]*}"}"
  app="${app%"${app##*[![:space:]]}"}"
  icon_result=""
  icon_map "$app"
  eval "strip_$ws+=\" \$icon_result\""
done <<< "$raw_windows"

args=()
state_out=""
for sid in $WORKSPACES; do
  eval "strip=\$strip_$sid"
  [ -n "$strip" ] && strip=" $strip"
  state_out+="${sid}|${strip}"$'\n'

  eval "old_strip=\$prev_strip_$sid"
  if [ "$strip" != "$old_strip" ]; then
    args+=(--set "space.$sid" label="$strip")
  fi
done

printf '%s' "$state_out" > "$CACHE_STATE"
[ "${#args[@]}" -gt 0 ] && sketchybar "${args[@]}"
