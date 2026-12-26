#!/usr/bin/env bash
# Apps Hush must never quit when their last window closes. Replaces the current whitelist.
# Hush overwrites its preferences while running, so this quits and reopens it.
set -euo pipefail

DOMAIN="com.hush.app"

osascript -e 'quit app "Hush"' 2>/dev/null || true
sleep 1

defaults write "$DOMAIN" hushEnabled -bool true
defaults write "$DOMAIN" hushWhitelist -array \
  net.imput.helium \
  com.onlook.studio \
  com.tdesktop.Telegram \
  com.stablyai.orca \
  dev.kdrag0n.MacVirt \
  com.raycast.macos \
  com.sw33tlie.macshot.macshot

open -g -a Hush
