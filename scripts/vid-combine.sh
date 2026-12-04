#!/usr/bin/env bash
set -euo pipefail

[[ $# -lt 2 ]] && {
  echo "Usage: vid-combine <file1.mp4 ... | list.txt> <output.mp4>"
  exit 1
}

out="${!#}"
inputs=("${@:1:$#-1}")

tmp_list="$(mktemp "${TMPDIR:-/tmp/}vid-combine-list.XXXXXX")"
tmp_dir="$(mktemp -d "${TMPDIR:-/tmp/}vid-combine-files.XXXXXX")"
trap 'rm -f -- "$tmp_list"; rm -rf -- "$tmp_dir"' EXIT
index=0

add_file() {
  local src="$1"
  local fixed escaped

  # Numeric prefixes avoid collisions between equal basenames.
  index=$((index + 1))
  fixed="$tmp_dir/$index-$(basename "$src")"

  # Normalize timestamps without re-encoding
  ffmpeg -y -fflags +genpts -i "$src" \
    -map 0 -c copy \
    -avoid_negative_ts make_zero \
    "$fixed" >/dev/null 2>&1

  # FFmpeg concat syntax: close the quote, escape the quote, reopen it.
  escaped=${fixed//\'/\'\\\'\'}
  printf "file '%s'\n" "$escaped" >> "$tmp_list"
}

if [[ "${inputs[0]}" == *.txt ]]; then
  while IFS= read -r f; do
    [[ -n "$f" ]] && add_file "$(realpath "$f")"
  done < "${inputs[0]}"
else
  for f in "${inputs[@]}"; do
    add_file "$(realpath "$f")"
  done
fi

ffmpeg -f concat -safe 0 -i "$tmp_list" \
  -c copy \
  -movflags +faststart \
  "$out"
