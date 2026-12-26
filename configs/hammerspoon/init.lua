-- Local CLI support for maintaining the window-management configuration.
require("hs.ipc")

if sketchybarScroll then sketchybarScroll.stop() end
sketchybarScroll = dofile(hs.configdir .. "/sketchybar-scroll.lua")

if palmierScrollZoom then palmierScrollZoom.stop() end
palmierScrollZoom = dofile(hs.configdir .. "/palmier-scroll-zoom.lua")

if terminalImagePaste then terminalImagePaste.stop() end
terminalImagePaste = dofile(hs.configdir .. "/terminal-image-paste.lua")

if palmierUnlink then palmierUnlink.stop() end
palmierUnlink = dofile(hs.configdir .. "/palmier-unlink.lua")
