#!/bin/bash
# shellcheck disable=SC2016 # jq variables are intentionally single-quoted.
set -u
umask 077

YABAI=${YABAI:-/opt/homebrew/bin/yabai}
JQ=${JQ:-/usr/bin/jq}

# Serialize repeat key presses. lockf releases the lock even after a crash;
# -k keeps the same inode so waiting invocations cannot acquire two locks.
if [[ "${1:-}" != --locked ]]; then
  case "${1:-}" in prev|next) ;; *) exit 2 ;; esac
  exec /usr/bin/lockf -ks -t 1 "${TMPDIR:-/tmp/}yabai-space-move-$UID.lock" \
    /bin/bash "$0" --locked "$1"
fi
direction=${2:-}
case "$direction" in prev|next) ;; *) exit 2 ;; esac

window=$("$YABAI" -m query --windows --window 2>/dev/null) || exit 0
spaces=$("$YABAI" -m query --spaces 2>/dev/null) || exit 0
selection=$("$JQ" -er --argjson window "$window" --arg direction "$direction" '
  select($window.id > 0 and $window."has-focus" == true)
  | select($window."is-native-fullscreen" != true and $window."is-sticky" != true)
  | sort_by(.index)
  | map(.index) as $indices
  | ($indices | index($window.space)) as $source
  | select($source != null)
  | ($source + (if $direction == "next" then 1 else -1 end)) as $destination
  | select($destination >= 0 and $destination < length)
  | .[$destination] | select(."is-native-fullscreen" != true)
  | [$window.id, $window.pid, .index] | @tsv
' <<< "$spaces") || exit 0
read -r window_id window_pid target <<< "$selection"

# Both identities are fixed before changing focus. Relative selectors here
# could resolve against a different space after another window closes.
"$YABAI" -m window "$window_id" --space "$target" || exit 1
moved=$("$YABAI" -m query --windows --window "$window_id" 2>/dev/null) || exit 0
"$JQ" -e --argjson pid "$window_pid" --argjson space "$target" \
  '.pid == $pid and .space == $space' <<< "$moved" >/dev/null || exit 0

# Explicit space focus works with workspaces-auto-swoosh disabled. The
# shorter `window --space next --focus` depends on that macOS preference.
if ! "$YABAI" -m space --focus "$target" 2>/dev/null; then
  current=$("$YABAI" -m query --spaces --space 2>/dev/null) || exit 1
  "$JQ" -e --argjson target "$target" '.index == $target' \
    <<< "$current" >/dev/null || exit 1
fi
exec "$YABAI" -m window --focus "$window_id"
