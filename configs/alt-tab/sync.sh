#!/usr/bin/env bash
# AltTab keeps its settings in the macOS preferences system (cfprefsd), which replaces
# symlinked plists on write — so instead of a symlink, this copies the hand-picked keys
# between the live domain and settings.plist next to this script.
#
#   sync.sh export   live prefs -> settings.plist (run after changing AltTab's settings)
#   sync.sh import   settings.plist -> live prefs (new machine; quits and relaunches AltTab)
#
# AltTab only stores settings that differ from its defaults, so KEYS is the full set of
# customizations. Telemetry IDs, window frames, and Sparkle update state are left out.
set -euo pipefail

DOMAIN="com.lwouis.alt-tab-macos"
FILE="$(cd "$(dirname "$0")" && pwd)/settings.plist"
KEYS="preferencesVersion holdShortcut appearanceSize appearanceSizeOverride spacesToShow showWindowlessApps titleTruncation menubarIcon menubarIconShown updatePolicy"

case "${1:-}" in
  export)
    defaults export "$DOMAIN" - | python3 -c '
import plistlib, sys
live = plistlib.loads(sys.stdin.buffer.read())
keys = sys.argv[2].split()
with open(sys.argv[1], "wb") as f:
    plistlib.dump({k: live[k] for k in keys if k in live}, f, sort_keys=True)
' "$FILE" "$KEYS"
    echo "Exported to $FILE"
    ;;
  import)
    osascript -e 'quit app "AltTab"' 2>/dev/null || true
    sleep 1
    defaults export "$DOMAIN" - 2>/dev/null | python3 -c '
import plistlib, sys
raw = sys.stdin.buffer.read()
live = plistlib.loads(raw) if raw.strip() else {}
with open(sys.argv[1], "rb") as f:
    live.update(plistlib.load(f))
sys.stdout.buffer.write(plistlib.dumps(live))
' "$FILE" | defaults import "$DOMAIN" -
    open -a AltTab
    echo "Imported $FILE"
    ;;
  *)
    echo "Usage: $(basename "$0") export|import" >&2
    exit 1
    ;;
esac
