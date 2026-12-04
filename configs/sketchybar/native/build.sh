#!/bin/bash
set -euo pipefail

native_dir=$(cd -- "$(dirname -- "$0")" && pwd)
revision=6284ee816601486ace33ca48a0271832eec6de35
build_dir=$(mktemp -d "${TMPDIR:-/tmp/}sketchybar-native.XXXXXX")
trap 'rm -rf -- "$build_dir"' EXIT

git -c advice.detachedHead=false clone --quiet --depth 1 --branch v2.24.0 \
  https://github.com/FelixKratz/SketchyBar.git "$build_dir/source"
[[ $(git -C "$build_dir/source" rev-parse HEAD) == "$revision" ]]
git -C "$build_dir/source" apply --check "$native_dir/sketchybar.patch"
git -C "$build_dir/source" apply "$native_dir/sketchybar.patch"

case $(uname -m) in
  arm64) target=arm64 ;;
  x86_64) target=x86 ;;
  *) printf 'Unsupported architecture\n' >&2; exit 1 ;;
esac
make -C "$build_dir/source" -j4 "$target"
/usr/bin/codesign --force --sign - "$build_dir/source/bin/sketchybar"

destination="$HOME/.local/opt/sketchybar/bin"
install -d "$destination"
install -m 755 "$build_dir/source/bin/sketchybar" "$destination/sketchybar.new"
"$destination/sketchybar.new" --version
mv -f "$destination/sketchybar.new" "$destination/sketchybar"
printf 'Installed %s/sketchybar\n' "$destination"
