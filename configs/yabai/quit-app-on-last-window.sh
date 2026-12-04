#!/bin/bash
set -u

YABAI=${YABAI:-/opt/homebrew/bin/yabai}
JQ=${JQ:-/usr/bin/jq}
OSASCRIPT=${OSASCRIPT:-/usr/bin/osascript}

# Registered only for Helium's window_destroyed signal. Allow a replacement
# window to register before deciding that the browser has no windows left.
sleep 0.25
windows=$("$YABAI" -m query --windows 2>/dev/null) || exit 0
"$JQ" -e 'type == "array" and all(.[]; .app != "Helium")' \
  <<< "$windows" >/dev/null || exit 0

# Check in the application too, immediately before quitting. This includes
# windows on other spaces and minimized windows, and does not launch Helium.
"$OSASCRIPT" \
  -e 'with timeout of 2 seconds' \
  -e 'if application "Helium" is running then' \
  -e 'tell application "Helium" to if (count of windows) is 0 then quit' \
  -e 'end if' \
  -e 'end timeout' >/dev/null 2>&1
