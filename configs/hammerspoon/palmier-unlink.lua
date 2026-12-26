-- Palmier Pro: the ` key always UNLINKS the selected clips.
-- Karabiner turns ` into F17 while Palmier is frontmost; this module catches F17.
-- Palmier only has a Link/Unlink *toggle* (Cmd+L). With several linked clips selected
-- that toggle links (merges) them instead. So: press Cmd+L, read the Edit menu's Undo
-- title, and if Palmier just did "Link", press Cmd+L once more. The merged group is then
-- one group, so the second toggle dissolves it and everything selected ends up unlinked.
local M = {}
local BUNDLE = "io.palmier.pro"

local function undoState(app)
  local ok, menus = pcall(function() return app:getMenuItems() end)
  if not ok or not menus then return nil, nil end
  for _, m in ipairs(menus) do
    if m.AXTitle == "Edit" and m.AXChildren and m.AXChildren[1] then
      local items = m.AXChildren[1]
      return items[1] and items[1].AXTitle, items[2] and items[2].AXTitle
    end
  end
end

local busy = false
local function unlink()
  local app = hs.application.frontmostApplication()
  if busy or not app or app:bundleID() ~= BUNDLE then return end
  busy = true
  local u0, r0 = undoState(app)
  hs.eventtap.keyStroke({ "cmd" }, "l", 0)
  local tries = 0
  local timer
  timer = hs.timer.doEvery(0.05, function()
    tries = tries + 1
    local u1, r1 = undoState(app)
    local changed = (u1 ~= u0) or (r1 ~= r0)
    if changed or tries >= 20 then
      timer:stop()
      if changed and u1 == "Undo Link" then
        hs.eventtap.keyStroke({ "cmd" }, "l", 0)
      end
      busy = false
    end
  end)
end

M.hotkey = hs.hotkey.bind({}, "f17", unlink)

function M.stop()
  if M.hotkey then M.hotkey:delete() end
end

return M
