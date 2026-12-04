# Window management

Karabiner invokes yabai directly for Fn+Option+Left/Right. Fn+Command+Left/Right
uses `yabai/move-window.sh`, which serializes moves and fixes the window ID and
numeric destination before changing focus. skhd has only commented examples and
is not running. Hammerspoon handles only scrolling over SketchyBar.

## SketchyBar

The running daemon is a small, locally patched **SketchyBar 2.24.0**, built from
upstream commit `6284ee816601486ace33ca48a0271832eec6de35`.
The Homebrew installation remains intact and provides the compatible command-line
client. The daemon lives at `~/.local/opt/sketchybar/bin/sketchybar` and runs through
the `local.sketchybar` LaunchAgent. The Homebrew service is stopped to avoid two
daemons competing for the same socket.

The patch in `sketchybar/native/sketchybar.patch` adds two opt-in properties:

- `click_through=on` on a bar or item sets WindowServer's ignore-mouse-events tag.
  The background, separators, brackets, and read-only widgets use this setting.
  App launchers and workspace buttons explicitly use `click_through=off`.
  The window underneath receives the original clicks, drags, and double-clicks.
  No click simulation or click/drag event tap is involved.
- `space_highlight=on` on a native space component draws the icon highlight and
  selected background during SketchyBar's own space-change transaction. It
  removes that item's shell subscription to `space_change`; the item script
  remains available for scroll events. Nonexistent spaces are hidden by native
  space/display association, without polling yabai.

The patch also exposes `scroll_state` in `sketchybar --query bar` and publishes
`local.sketchybar.scroll-regions` notifications when actual bar geometry or
visibility changes. The state contains the daemon PID and visible rectangles;
hidden/fullscreen-suppressed bars are excluded. Ordinary space changes and widget
updates do not publish unchanged geometry.

### Whole-bar scrolling

`hammerspoon/sketchybar-scroll.lua` installs a **scroll-wheel-only** event tap using
Hammerspoon's existing Accessibility permission. It switches spaces anywhere on
the visible bar: buttons, widgets, separators, empty space, and both outer edges.
It consumes handled scroll events so they neither scroll the application below
nor trigger a button's script twice. Scrolling outside the bar is untouched.
Clicks, double-clicks, drags, and keyboard events are not part of its event mask.

When the module loads, and whenever `sketchybarScroll.refresh()` runs, it asks
SketchyBar for the bar geometry. SketchyBar can still be starting when Hammerspoon
launches at login, so a failed, empty, or unreadable answer is retried a little
later each time (0.5 s steps capped at 5 s, at most 60 tries, about 4.5 minutes)
until a visible bar is known; a geometry notification from SketchyBar ends the wait
too. A newer `refresh()` supersedes an older one. Once the bar is known, geometry
changes are event-driven and nothing polls. The wheel callback performs an in-memory
rectangle check and a daemon-liveness check, with no shell, window enumeration,
sleeps, or polling. If the liveness check finds SketchyBar gone, it clears the
regions and re-syncs after the callback returns. It dispatches yabai directly after
returning to WindowServer, preserves the 150 ms scroll repeat limiter, and never
queues a backlog of workspace changes.

On this machine, `~/.hammerspoon/init.lua` matches `hammerspoon/init.lua`, and
`~/.hammerspoon/sketchybar-scroll.lua` links to the repository module. On another
installation, link that module and merge the small init snippet into any existing
Hammerspoon configuration; do not overwrite unrelated configuration. Hammerspoon
must be running with Accessibility permission. To reload its configuration:

```sh
/Applications/Hammerspoon.app/Contents/Frameworks/hs/hs -c 'hs.reload()'
```

The CLI may report its port closing during a successful reload. For a read-only
health check:

```sh
/Applications/Hammerspoon.app/Contents/Frameworks/hs/hs -c \
  'return sketchybarScroll.tap:isEnabled(), #sketchybarScroll.regions'
```

The expected result with a visible bar on one display is `true` and `1`. Right after
login it can read `true 0` for a few seconds while the startup retry runs. If it is
still `0` after about 5 minutes, Hammerspoon's console says why; once the bar is
visible, re-sync with:

```sh
/Applications/Hammerspoon.app/Contents/Frameworks/hs/hs -c 'sketchybarScroll.refresh()'
```

Hammerspoon's launch-at-login setting is enabled on this machine.

### Native build

To rebuild and restart, from this repository:

```sh
bash configs/sketchybar/native/build.sh
launchctl kickstart -k "gui/$(id -u)/local.sketchybar"
```

The builder verifies the pinned revision, checks/applies the patch, compiles for
the local architecture, signs the result, and atomically replaces the local
binary. A future upstream upgrade needs the patch reviewed against that version.
For ordinary config edits, `sketchybar --reload` also works.

For a new installation after building:

```sh
brew services stop sketchybar
ln -s "$PWD/configs/sketchybar/native/local.sketchybar.plist" \
  "$HOME/Library/LaunchAgents/local.sketchybar.plist"
launchctl enable "gui/$(id -u)/local.sketchybar"
launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/local.sketchybar.plist"
```

The plist and Karabiner commands resolve `$HOME` at runtime, so they do not
contain an account-specific home directory. To roll back to the stock daemon:

```sh
launchctl disable "gui/$(id -u)/local.sketchybar"
launchctl bootout "gui/$(id -u)/local.sketchybar"
brew services start sketchybar
```

The config detects stock SketchyBar and falls back to its standard space scripts.
Selective click-through requires the patched daemon. Use the LaunchAgent restart
command above instead of `brew services restart sketchybar` for the native build.

## Workspace stability and event work

`yabairc` disables macOS's automatic desktop reordering (`mru-spaces`), which was
previously unset. Application-driven space switching retains the original macOS
preference so normal Dock/app switching continues to work. The
scripting addition is loaded without an interactive sudo prompt, including after
Dock restarts, and window animations are explicitly set to `0.0`.

Live testing also showed that `window --space next --focus` does not reliably
follow a moved window if macOS's automatic app-driven jumps are disabled. The helper
captures the original window and destination, moves that exact window, verifies
its PID and destination, explicitly focuses the destination, and focuses the
same window ID. Closing that window aborts the remaining work. Boundary and
native-fullscreen destinations are no-ops.

The old normalization handler ran on **every focus event**, slept, queried up to
twelve times, then mutated an implicit focused window instead of the inspected
window. It now runs only on window creation, makes at most three attempts, and
targets the original ID in every mutation. Layout/restore shortcuts also use
explicit IDs, avoid toggling an already-floating window back to tiled, and never
restore a minimized window from another space. Maximize/center detection accounts
for the 30-pixel bar.

The close handler now runs only for Helium windows. It requires a successful
global window query with no remaining Helium windows (including minimized ones
and other spaces), then checks Helium's own window count before quitting. Query
failures and an unresponsive browser fail closed; the AppleScript has a two-second
timeout. Other apps keep their own quit-on-last-window behaviour.

The workspace application summary uses a single worker and a pending-refresh
marker. Bursts are coalesced, stale snapshots are discarded, and locks from dead
processes are recovered. It no longer relies on `date +%s%N` tokens (not a reliable
unique nanosecond token with macOS `date`). Window focus/movement no longer fans
out into number refreshes and repeated full window queries.

These changes remove avoidable work and race conditions, but macOS's scheduler,
WindowServer, memory pressure, and unresponsive apps prevent an absolute
zero-latency guarantee under all loads. The original intermittent report did not
include a deterministic reproduction; the fixes address confirmed races and
workspace settings, with both simulated and live closure coverage.

## Verification

```sh
node --test tests/window-stack.test.mjs
```

The regression suite covers destroyed/stale windows, focus changes, minimized
windows on other spaces, fullscreen exclusions, numeric move targets, failed
queries, and overlapping summary updates. It substitutes test commands and does
not move or close real windows.

The separate live smoke test deliberately switches between four existing
desktops, creates/closes disposable windows, checks WindowServer mouse targets,
and measures switching with two short-lived CPU workers. It restores the original
space/focus and checks that the original windows retained their spaces:

The move-shortcut checks also use `tests/fixtures/window-stack-live-command.mjs`
as a safety guard: the helper cannot mutate any window except the disposable test
window, even if focus changes while another window closes.

```sh
probe_dir=$(mktemp -d /tmp/window-stack-probe.XXXXXX)
clang -fobjc-arc -O2 tests/window-stack-probe.m -o "$probe_dir/WindowStackTest" \
  -framework AppKit -framework ApplicationServices \
  -F/System/Library/PrivateFrameworks -framework SkyLight
node tests/window-stack-live.mjs "$probe_dir/WindowStackTest"
node tests/sketchybar-scroll-live.mjs "$probe_dir/WindowStackTest"
```

The scroll test posts real wheel input into disposable windows and across eight
bar regions in both directions. It verifies exactly one workspace change per
event, native highlights, preserved click-through targets, no app-scroll leakage,
and no interception below the bar or while it is hidden. It also inspects the
installed event tap's mask to confirm that only scroll events are intercepted.

Verified on macOS 26.5.2, yabai 7.1.25, and the patched SketchyBar 2.24.0.
The latest six switches with two CPU workers took **29.0–47.7 ms**, including the diagnostic
queries that verified the active workspace and both button highlights. This is
modest CPU contention, not a memory-pressure or fully saturated-system benchmark.

References: [SketchyBar space components](https://felixkratz.github.io/SketchyBar/config/components),
[yabai commands](https://github.com/asmvik/yabai/wiki/Commands),
[Apple's desktop/workspace settings](https://support.apple.com/en-nz/guide/mac-help/mchlp1119/mac),
the [WindowServer event-tag definitions](https://github.com/NUIKit/CGSInternal/blob/master/CGSWindow.h),
and [Hammerspoon's scroll-only event taps](https://www.hammerspoon.org/docs/hs.eventtap.html#new).
