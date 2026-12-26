#!/usr/bin/env bash
# macshot's shortcuts and capture preferences, picked by hand: its full preferences also hold
# the save folder and window state, so the whole plist is never shared. Quits and reopens macshot.
set -euo pipefail

DOMAIN="com.sw33tlie.macshot.macshot"

osascript -e 'quit app "macshot"' 2>/dev/null || true
sleep 1

# Cmd+Shift+S captures, Cmd+Shift+T reads text (OCR); the other listed shortcuts are off.
defaults write "$DOMAIN" hotkeyKeyCode -int 1
defaults write "$DOMAIN" hotkeyModifiers -int 768
defaults write "$DOMAIN" hotkeyOCRKeyCode -int 17
defaults write "$DOMAIN" hotkeyOCRModifiers -int 768
for n in 2 3 5 7; do defaults write "$DOMAIN" "hotkeyDisabled_$n" -bool true; done

defaults write "$DOMAIN" quickCaptureMode -int 2
defaults write "$DOMAIN" ocrAction -int 0
defaults write "$DOMAIN" filenameTemplate -string 'Screenshot {date} at {time}'
defaults write "$DOMAIN" showFloatingThumbnail -bool false
defaults write "$DOMAIN" windowSnapEnabled -bool false
defaults write "$DOMAIN" launchAtLogin -bool true

open -g -a macshot
