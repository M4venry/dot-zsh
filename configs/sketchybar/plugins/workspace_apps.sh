#!/bin/bash
# shellcheck disable=SC2016 # jq variables are intentionally single-quoted.
set -u
umask 077

YABAI=${YABAI:-/opt/homebrew/bin/yabai}
SKETCHYBAR=${SKETCHYBAR:-/opt/homebrew/bin/sketchybar}
JQ=${JQ:-/usr/bin/jq}
state_dir="${TMPDIR:-/tmp/}sketchybar-workspace-apps-$UID"
mkdir -p "$state_dir" || exit 1
pending="$state_dir/pending"
lock="$state_dir/lock"

# Many simultaneous notifications become one pending refresh. shlock uses
# an atomic link and automatically recovers a lock left by a dead process.
# Only its owner queries/draws, so older scripts cannot overwrite a new label.
mkdir "$pending" 2>/dev/null || true
/usr/bin/shlock -p $$ -f "$lock" || exit 0

cleanup() {
  # A signal during hand-off must not remove a successor's lock.
  if [[ -f "$lock" && $(< "$lock") == "$$" ]]; then
    rm -f "$lock"
  fi
}
trap cleanup EXIT
trap 'exit 0' HUP INT TERM

while :; do
  while rmdir "$pending" 2>/dev/null; do
    # Give yabai a chance to consume the same macOS event; coalesce bursts.
    sleep 0.04
    json=$("$YABAI" -m query --windows --space 2>/dev/null) || continue
    label=$("$JQ" -er '
      if type != "array" then error("expected a window array") else . end
      | map(
          select(.role == null or .role == "" or .role == "AXWindow")
          | select(.subrole == null or .subrole == "" or .subrole == "AXStandardWindow" or (.subrole == "AXDialog" and ((.title // "") | length) > 0))
          | select(."is-visible" == true and ."is-minimized" != true and ."is-hidden" != true)
          | select(."is-sticky" != true)
          | .app | select(type == "string" and length > 0)
        )
      | reduce .[] as $app ({order: [], counts: {}};
          if .counts[$app] == null then .order += [$app] else . end
          | .counts[$app] = ((.counts[$app] // 0) + 1))
      | . as $apps
      | [.order[] | . as $app | if $apps.counts[$app] > 1
          then "\($app) (\($apps.counts[$app]))" else $app end]
      | if length == 0 then "No open windows" else join("  |  ") end
    ' <<< "$json") || continue

    # A newer event arrived during the query. Draw only the next snapshot.
    [[ -d "$pending" ]] && continue
    "$SKETCHYBAR" --set workspace_apps label="$label"
  done

  # Release before checking again: an event in this hand-off either gets
  # this worker or acquires the lock itself, so the final event is not lost.
  cleanup
  trap - EXIT
  [[ -d "$pending" ]] || exit 0
  /usr/bin/shlock -p $$ -f "$lock" || exit 0
  trap cleanup EXIT
done
