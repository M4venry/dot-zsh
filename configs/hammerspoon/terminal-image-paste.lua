-- Terminal pastes only text on Cmd+V (which Karabiner also sends for Fn+V).
-- CLIs such as Claude Code read clipboard images on Ctrl+V, so swap the two
-- when the clipboard holds an image and no text.
local V_KEY = 9

local terminals = {
    ["com.apple.Terminal"] = true,
    ["com.googlecode.iterm2"] = true,
    ["net.kovidgoyal.kitty"] = true,
}

local M = {}

function M.isImageOnly(pasteboard)
    local types = hs.pasteboard.typesAvailable(pasteboard)
    return types.image == true and hs.pasteboard.readString(pasteboard) == nil
end

M.tap = hs.eventtap.new({ hs.eventtap.event.types.keyDown }, function(event)
    if event:getKeyCode() ~= V_KEY or not event:getFlags():containExactly({ "cmd" }) then
        return false
    end

    local app = hs.application.frontmostApplication()
    if not app or not terminals[app:bundleID()] or not M.isImageOnly() then
        return false
    end

    return true, {
        hs.eventtap.event.newKeyEvent({ "ctrl" }, V_KEY, true),
        hs.eventtap.event.newKeyEvent({ "ctrl" }, V_KEY, false),
    }
end):start()

function M.stop()
    M.tap:stop()
end

return M
