#!/usr/bin/env bash
# macOS system settings this setup relies on — mostly what yabai, SketchyBar, and AltTab
# expect (separate Spaces per display, no auto-rearranging, hidden menu bar and Dock,
# Stage Manager and native tiling off). Captured from the current machine; safe to re-run.
#
# Not scriptable, do by hand on a new machine:
#   - Partially disable SIP for yabai's scripting addition (Recovery: `csrutil enable --without fs --without debug --without nvram`)
#   - Grant Accessibility / Screen Recording to yabai, skhd, SketchyBar, Hammerspoon, AltTab, Karabiner
set -euo pipefail

# Dock
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock tilesize -int 53
defaults write com.apple.dock magnification -bool false
defaults write com.apple.dock mineffect -string scale
defaults write com.apple.dock minimize-to-application -bool true
defaults write com.apple.dock wvous-br-corner -int 1 # no bottom-right hot corner (Quick Note)

# Spaces — yabai needs fixed order and one set of Spaces per display
defaults write com.apple.dock mru-spaces -bool false
defaults write com.apple.spaces spans-displays -bool false

# Stage Manager, click-wallpaper-to-show-desktop, and native window tiling off (yabai tiles)
defaults write com.apple.WindowManager GloballyEnabled -bool false
defaults write com.apple.WindowManager EnableStandardClickToShowDesktop -bool false
defaults write com.apple.WindowManager EnableTilingByEdgeDrag -bool false
defaults write com.apple.WindowManager EnableTopTilingByEdgeDrag -bool false
defaults write com.apple.WindowManager EnableTiledWindowMargins -bool false

# Appearance — SketchyBar replaces the menu bar
defaults write NSGlobalDomain _HIHideMenuBar -bool true
defaults write NSGlobalDomain AppleInterfaceStyle -string Dark
defaults write NSGlobalDomain NSAutomaticWindowAnimationsEnabled -bool false

# Trackpad — tap to click, three-finger drag (which frees three-finger swipes), no natural scrolling
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
defaults write com.apple.AppleMultitouchTrackpad TrackpadThreeFingerDrag -bool true
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadThreeFingerDrag -bool true
defaults write com.apple.AppleMultitouchTrackpad TrackpadThreeFingerHorizSwipeGesture -int 0
defaults write com.apple.AppleMultitouchTrackpad TrackpadThreeFingerVertSwipeGesture -int 0
defaults write NSGlobalDomain com.apple.swipescrolldirection -bool false

# Finder
defaults write com.apple.finder FXPreferredViewStyle -string Nlsv
defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder ShowExternalHardDrivesOnDesktop -bool true
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true

killall Dock Finder SystemUIServer 2>/dev/null || true
echo "Done. Trackpad changes apply after logging out and back in."
