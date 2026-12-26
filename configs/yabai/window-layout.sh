#!/bin/bash
# shellcheck disable=SC2016 # jq variables are intentionally single-quoted.
set -u
umask 077

YABAI=${YABAI:-/opt/homebrew/bin/yabai}
JQ=${JQ:-/usr/bin/jq}
state_dir="${TMPDIR:-/tmp/}yabai-window-layout-$UID"
mkdir -p "$state_dir" || exit 1
last_minimized="$state_dir/last-minimized"
action=${1:-}
case "$action" in maximize|toggle-down|snap-left|snap-right) ;; *) exit 2 ;; esac

# Restoring is local to the current space and only belongs to Option+Down.
# A stale record must never activate an unrelated window or another desktop.
if [[ "$action" == toggle-down && -s "$last_minimized" ]]; then
  read -r minimized_id minimized_pid < "$last_minimized"
  rm -f "$last_minimized"
  if [[ "$minimized_id" =~ ^[1-9][0-9]*$ && "$minimized_pid" =~ ^[1-9][0-9]*$ ]]; then
    saved=$("$YABAI" -m query --windows --window "$minimized_id" 2>/dev/null) || saved=null
    current=$("$YABAI" -m query --spaces --space 2>/dev/null) || current=null
    if "$JQ" -e --argjson pid "$minimized_pid" --argjson space "$current" '
      .pid == $pid and ."is-minimized" == true and .space == $space.index
    ' <<< "$saved" >/dev/null; then
      args=(-m window "$minimized_id" --deminimize --focus)
      [[ $("$JQ" -r '."is-floating"' <<< "$saved") == true ]] || args+=(--toggle float)
      exec "$YABAI" "${args[@]}" --grid 10:10:1:1:8:8
    fi
  fi
fi

window=$("$YABAI" -m query --windows --window 2>/dev/null) || exit 0

# yabai sometimes loses track of a window (seen with Telegram) and reports it
# as 0x0, so layouts do nothing. Restart it, wait for the real size, then go on.
# At most one restart per 30 seconds, in case a window really is empty.
lost='.id > 0 and (.frame.w <= 0 or .frame.h <= 0)'
if "$JQ" -e "$lost" <<< "$window" >/dev/null; then
  lost_id=$("$JQ" -r .id <<< "$window")
  last_restart="$state_dir/last-restart"
  now=$(date +%s)
  previous=$(cat "$last_restart" 2>/dev/null)
  [[ "$previous" =~ ^[0-9]+$ ]] || previous=0
  (( now - previous >= 30 )) || exit 0
  printf '%s\n' "$now" > "$last_restart"
  "$YABAI" --restart-service >/dev/null 2>&1 || exit 1
  for (( attempt = 0; attempt < 25; attempt++ )); do
    sleep 0.2
    window=$("$YABAI" -m query --windows --window 2>/dev/null) || window=
    [[ -n "$window" ]] || continue
    # Focus moved while waiting: leave the other window alone.
    [[ $("$JQ" -r .id <<< "$window") == "$lost_id" ]] || exit 0
    "$JQ" -e "$lost" <<< "$window" >/dev/null || break
    window=
  done
  [[ -n "$window" ]] || exit 1
fi

properties=$("$JQ" -er '
  select(.id > 0 and ."is-native-fullscreen" != true)
  | [.id, .pid, .display, ."is-floating"] | @tsv
' <<< "$window") || exit 0
read -r window_id window_pid display_index is_floating <<< "$properties"

args=(-m window "$window_id")
[[ "$is_floating" == true ]] || args+=(--toggle float)
case "$action" in
  maximize) exec "$YABAI" "${args[@]}" --grid 1:1:0:0:1:1 ;;
  snap-left) exec "$YABAI" "${args[@]}" --grid 1:2:0:0:1:1 ;;
  snap-right) exec "$YABAI" "${args[@]}" --grid 1:2:1:0:1:1 ;;
  toggle-down)
    display=$("$YABAI" -m query --displays --display "$display_index" 2>/dev/null) || exit 0
    # Both raw full-display and maximized-below-the-30px-bar count as full.
    if "$JQ" -e --argjson window "$window" '
      .frame as $d | $window.frame as $w
      | (($w.x - $d.x) | fabs) <= 1
        and (($w.w - $d.w) | fabs) <= 1
        and $w.y >= $d.y and $w.y <= $d.y + 31
        and (($w.y + $w.h - $d.y - $d.h) | fabs) <= 1
    ' <<< "$display" >/dev/null; then
      exec "$YABAI" "${args[@]}" --grid 10:10:1:1:8:8
    fi
    if "$YABAI" -m window "$window_id" --minimize; then
      printf '%s %s\n' "$window_id" "$window_pid" > "$last_minimized"
    fi
    ;;
esac
