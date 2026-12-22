-- Palmier Pro: Command + scroll zooms the timeline (to cursor).
-- Palmier's native zoom-to-cursor is Option + scroll; the keyboard layout in
-- Karabiner never sends Option, so a plain Command + scroll (no Shift/Ctrl/Option)
-- is rewritten to Option + scroll while Palmier is frontmost.
-- Shift + scroll is left untouched (horizontal sliding).
-- Needs the Karabiner rule "Palmier Pro: Command/Option send non-lazy Command ..."
-- so the Command flag is actually present on scroll events.
local eventtap = require("hs.eventtap")
local application = require("hs.application")

local BUNDLE = "io.palmier.pro"
local M = {}

local function isPalmier(app)
    return app ~= nil and app:bundleID() == BUNDLE
end

M.active = isPalmier(application.frontmostApplication())

M.watcher = application.watcher.new(function(_, kind, app)
    if kind == application.watcher.activated then
        M.active = isPalmier(app)
    end
end):start()

M.tap = eventtap.new({ eventtap.event.types.scrollWheel }, function(event)
    if not M.active then return false end
    local f = event:getFlags()
    if f.cmd and not f.shift and not f.alt and not f.ctrl then
        event:setFlags({ alt = true })
    end
    return false
end):start()

function M.stop()
    M.tap:stop()
    M.watcher:stop()
end

return M
