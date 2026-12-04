#!/bin/bash

if [[ "${SENDER:-}" == mouse.scrolled || "${SENDER:-}" == mouse.scrolled.global ]]; then
  if (( ${SCROLL_DELTA:-0} < 0 )); then
    exec /opt/homebrew/bin/yabai -m space --focus next
  elif (( ${SCROLL_DELTA:-0} > 0 )); then
    exec /opt/homebrew/bin/yabai -m space --focus prev
  fi
  exit 0
fi

# Fallback for stock SketchyBar; the native build draws this in-process.
[[ "${SELECTED:-}" == true || "${SELECTED:-}" == false ]] || exit 0
exec /opt/homebrew/bin/sketchybar --set "$NAME" \
  icon.highlight="$SELECTED" background.drawing="$SELECTED"
