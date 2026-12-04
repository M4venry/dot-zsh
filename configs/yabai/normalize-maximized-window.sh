#!/bin/bash
# shellcheck disable=SC2016 # jq variables are intentionally single-quoted.
set -u

YABAI=${YABAI:-/opt/homebrew/bin/yabai}
JQ=${JQ:-/usr/bin/jq}

# Only the window which caused window_created may be touched. Never fall
# back to the focused window: this script runs after an asynchronous delay.
window_id=${YABAI_WINDOW_ID:-}
[[ "$window_id" =~ ^[1-9][0-9]*$ ]] || exit 0

# Chromium can finish its initial layout after window_created. Bound the
# work to three attempts, and stop if the original window disappears.
for delay in 0.15 0.30 0.60; do
  sleep "$delay"
  window_json=$("$YABAI" -m query --windows --window "$window_id" 2>/dev/null) || exit 0
  properties=$("$JQ" -er --argjson id "$window_id" '
    select(.id == $id)
    | select(."is-native-fullscreen" != true and ."is-minimized" != true and ."is-hidden" != true)
    | select(.role == null or .role == "" or .role == "AXWindow")
    | select(.subrole == null or .subrole == "" or .subrole == "AXStandardWindow")
    | [.display, ."is-floating"] | @tsv
  ' <<< "$window_json") || exit 0
  read -r display_index is_floating <<< "$properties"
  display_json=$("$YABAI" -m query --displays --display "$display_index" 2>/dev/null) || exit 0

  if "$JQ" -e --argjson window "$window_json" '
    .frame as $d | $window.frame as $w
    | $w.x == $d.x and $w.w == $d.w and $w.y == $d.y
      and $w.h >= $d.h - 30 and $w.h <= $d.h + 1
  ' <<< "$display_json" >/dev/null; then
    args=(-m window "$window_id")
    [[ "$is_floating" == true ]] || args+=(--toggle float)
    "$YABAI" "${args[@]}" --grid 1:1:0:0:1:1
    exit "$?"
  fi
done
