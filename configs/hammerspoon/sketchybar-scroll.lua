-- Catch only vertical wheel events over the actual, visible SketchyBar bounds.
-- Clicks, drags, double-clicks and keyboard events never enter this event tap.
local eventtap = require("hs.eventtap")
local timer = require("hs.timer")
local task = require("hs.task")
local json = require("hs.json")
local application = require("hs.application")
local notifications = require("hs.distributednotifications")
local properties = eventtap.event.properties
local M = { regions = {}, pid = nil, revision = 0, lastSwitch = 0, generation = 0 }

local function accept(state)
    if type(state) ~= "table" or type(state.pid) ~= "number"
        or type(state.regions) ~= "table" then return end
    local regions = {}
    for _, rect in ipairs(state.regions) do
        if type(rect.x) == "number" and type(rect.y) == "number"
            and type(rect.w) == "number" and type(rect.h) == "number"
            and rect.w > 0 and rect.h > 0 then
            regions[#regions + 1] = rect
        end
    end
    M.pid, M.regions = state.pid, regions
    M.revision = M.revision + 1
end

-- SketchyBar can still be starting when Hammerspoon loads at login. The single
-- startup query then came back unreadable, nothing asked again, and the tap
-- stayed blind. So ask again, a little later each time (0.5 s steps capped at
-- 5 s, 60 tries, about 4.5 minutes: a slow first boot after an update can keep
-- the machine busy that long), until a visible bar is known; a pushed state ends
-- the wait too. After that SketchyBar pushes its own geometry/visibility
-- changes: no steady polling, and no window query in the wheel path.
local RETRY_LIMIT = 60

function M.refresh()
    -- Each call supersedes the previous one; stale callbacks and timers see a
    -- newer generation and do nothing.
    M.generation = M.generation + 1
    local generation = M.generation
    if M.retry then M.retry:stop(); M.retry = nil end
    if M.query then M.query:terminate(); M.query = nil end

    local function attempt(n)
        if generation ~= M.generation then return end

        local function again()
            if n >= RETRY_LIMIT then
                print("sketchybar-scroll: no visible bar reported after " .. n
                    .. " tries; run sketchybarScroll.refresh() once the bar is up")
                return
            end
            M.retry = timer.doAfter(math.min(n * 0.5, 5), function()
                M.retry = nil
                if #M.regions == 0 then attempt(n + 1) end
            end)
        end

        local revision = M.revision
        local query
        query = task.new("/opt/homebrew/bin/sketchybar", function(code, output)
            if M.query == query then M.query = nil end
            if generation ~= M.generation then return end
            -- Skip an answer that a newer pushed state has overtaken, and an empty
            -- one (decoding it would only log an error).
            if code == 0 and M.revision == revision and (output or ""):match("%S") then
                local ok, config = pcall(json.decode, output)
                if ok and type(config) == "table" then
                    if config.scroll_state == nil then
                        print("sketchybar-scroll: this SketchyBar build does not report scroll_state")
                        return
                    end
                    accept(config.scroll_state)
                end
            end
            if #M.regions == 0 then return again() end
            if n > 1 then print("sketchybar-scroll: bar found on try " .. n) end
        end, { "--query", "bar" })
        M.query = query
        if not query:start() then
            M.query = nil
            again()
        end
    end
    attempt(1)
end

M.listener = notifications.new(function(_, _, info)
    if type(info) ~= "table" or type(info.state) ~= "string" then return end
    local ok, state = pcall(json.decode, info.state)
    if ok then accept(state) end
end, "local.sketchybar.scroll-regions"):start()

M.tap = eventtap.new({ eventtap.event.types.scrollWheel }, function(event)
    local point = event:location()
    local inside = false
    for _, rect in ipairs(M.regions) do
        if point.x >= rect.x and point.x < rect.x + rect.w
            and point.y >= rect.y and point.y < rect.y + rect.h then
            inside = true
            break
        end
    end
    if not inside then return false end
    -- A crashed/stopped daemon must never leave an invisible scroll catcher.
    if not M.pid or not application.applicationForPID(M.pid) then
        M.regions = {}
        -- It may be restarting: ask again once this callback has returned.
        M.recover = timer.doAfter(0, M.refresh)
        return false
    end

    local delta = event:getProperty(properties.scrollWheelEventDeltaAxis1)
    if delta == 0 then delta = event:getProperty(properties.scrollWheelEventPointDeltaAxis1) end
    if delta == 0 then delta = event:getProperty(properties.scrollWheelEventFixedPtDeltaAxis1) end
    if delta == 0 then return false end

    local now = timer.absoluteTime()
    if now - M.lastSwitch >= 150000000 and not M.dispatch and not M.switch then
        M.lastSwitch = now
        local direction = delta < 0 and "next" or "prev"
        -- Return to WindowServer first. No shell, waits, or queued switches.
        M.dispatch = timer.doAfter(0, function()
            M.dispatch = nil
            M.switch = task.new("/opt/homebrew/bin/yabai", function()
                M.switch = nil
            end, { "-m", "space", "--focus", direction })
            if not M.switch:start() then M.switch = nil end
        end)
    end
    -- Consume even rate-limited events: scrolling the bar must not also scroll
    -- the application underneath or run a button's scroll script a second time.
    return true
end):start()

function M.stop()
    M.generation = M.generation + 1
    M.tap:stop()
    M.listener:stop()
    if M.retry then M.retry:stop() end
    if M.recover then M.recover:stop() end
    if M.dispatch then M.dispatch:stop() end
    if M.switch then M.switch:terminate() end
    if M.query then M.query:terminate() end
    M.regions = {}
end

M.refresh()
return M
