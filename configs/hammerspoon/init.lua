-- Local CLI support for maintaining the window-management configuration.
require("hs.ipc")

if sketchybarScroll then sketchybarScroll.stop() end
sketchybarScroll = dofile(hs.configdir .. "/sketchybar-scroll.lua")
