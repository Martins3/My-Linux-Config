-- Cycle standard, visible windows in the focused macOS Space without a picker.
-- Ctrl+L intentionally replaces the application shortcut (including shell clear).

local log = hs.logger.new("space-window-cycle", "warning")

local cycleSpace = nil
local cycleIds = {}
local cycleIndex = nil
local lastFocusedId = nil

local function sameWindowSet(windows)
    if #windows ~= #cycleIds then
        return false
    end
    local ids = {}
    for _, window in ipairs(windows) do
        ids[window:id()] = true
    end
    for _, id in ipairs(cycleIds) do
        if not ids[id] then
            return false
        end
    end
    return true
end

local function windowsInFocusedSpace(spaceId)
    local ids, err = hs.spaces.windowsForSpace(spaceId)
    if not ids then
        log.e("Cannot read focused Space windows: " .. tostring(err))
        return nil
    end

    local inSpace = {}
    for _, id in ipairs(ids) do
        inSpace[id] = true
    end

    local windows = {}
    -- Query live windows: window.filter's currentSpace cache can become stale
    -- and reject a visible window even when windowsForSpace includes its ID.
    for _, window in ipairs(hs.window.orderedWindows()) do
        local id = window:id()
        if id and inSpace[id] and window:isVisible() and window:isStandard() then
            table.insert(windows, window)
        end
    end
    return windows
end

local function cycleCurrentSpace()
    local spaceId = hs.spaces.focusedSpace()
    if not spaceId then
        return
    end

    local windows = windowsInFocusedSpace(spaceId)
    if not windows or #windows < 2 then
        return
    end

    local focused = hs.window.focusedWindow()
    local focusedId = focused and focused:id() or nil
    if cycleSpace ~= spaceId or not sameWindowSet(windows) or focusedId ~= lastFocusedId then
        cycleSpace = spaceId
        cycleIds = {}
        cycleIndex = 0
        for index, window in ipairs(windows) do
            local id = window:id()
            cycleIds[index] = id
            if id == focusedId then
                cycleIndex = index
            end
        end
    end

    cycleIndex = cycleIndex % #cycleIds + 1
    local targetId = cycleIds[cycleIndex]
    for _, window in ipairs(windows) do
        if window:id() == targetId then
            window:focus()
            lastFocusedId = targetId
            return
        end
    end
end

hs.hotkey.bind({ "ctrl" }, "l", cycleCurrentSpace)


-- Linux copy/paste/cut/find shortcuts in GUI apps; terminal Control keys pass through.
local terminalApps = {
    ["com.mitchellh.ghostty"] = true,
    ["com.apple.Terminal"] = true,
    ["com.googlecode.iterm2"] = true,
    ["net.kovidgoyal.kitty"] = true,
    ["org.alacritty"] = true,
    ["com.github.wez.wezterm"] = true,
}

-- Edge already binds Ctrl+W natively via scripts/macos-edge-shortcuts.sh.
-- Only WeChat needs Ctrl+W translated to Command+W.
local closeShortcutApps = {
    ["com.tencent.xinWeChat"] = true,
}

-- Keep the tap alive and remap both down/up events, including key repeats.
linuxClipboardKeys = hs.eventtap.new({
    hs.eventtap.event.types.keyDown,
    hs.eventtap.event.types.keyUp,
}, function(event)
    local flags = event:getFlags()
    if not flags.ctrl or flags.cmd or flags.alt or flags.shift then
        return false
    end
    local key = event:getKeyCode()
    local isClipboardKey = key == hs.keycodes.map.c or key == hs.keycodes.map.v
        or key == hs.keycodes.map.x or key == hs.keycodes.map.f
    if not isClipboardKey and key ~= hs.keycodes.map.w then
        return false
    end
    local app = hs.application.frontmostApplication()
    if not app or terminalApps[app:bundleID()] then
        return false
    end
    if not isClipboardKey and not closeShortcutApps[app:bundleID()] then
        return false
    end
    flags.ctrl = nil
    flags.cmd = true
    event:setFlags(flags)
    return false
end):start()


-- Windows-style Ctrl+wheel page zoom in Edge.
-- Undo macOS natural scrolling so physically rolling up always zooms in.
local edgeNaturalScroll = hs.settings.get("com.apple.swipescrolldirection") ~= false
local edgeLastZoomTime = 0
edgeControlScroll = hs.eventtap.new({
    hs.eventtap.event.types.scrollWheel,
}, function(event)
    local flags = event:getFlags()
    if not flags.ctrl or flags.cmd or flags.alt or flags.shift then
        return false
    end
    local app = hs.application.frontmostApplication()
    if not app or app:bundleID() ~= "com.microsoft.edgemac" then
        return false
    end

    local properties = hs.eventtap.event.properties
    -- Consume inertial scrolling without producing extra zoom steps.
    if event:getProperty(properties.scrollWheelEventMomentumPhase) ~= 0 then
        return true
    end
    local delta = event:getProperty(properties.scrollWheelEventFixedPtDeltaAxis1)
    if delta == 0 then
        return false
    end
    if edgeNaturalScroll then
        delta = -delta
    end

    -- Smooth wheels/trackpads emit many events for a single movement.
    local now = hs.timer.absoluteTime() / 1e9
    if event:getProperty(properties.scrollWheelEventIsContinuous) ~= 0
        and now - edgeLastZoomTime < 0.12 then
        return true
    end
    edgeLastZoomTime = now
    hs.eventtap.keyStroke({ "cmd" }, delta > 0 and "=" or "-", 0, app)
    return true
end):start()


-- Linux-style Ctrl+click in Edge: send Command+click to open links in tabs.
-- Track the whole gesture so releasing Control before mouse-up is safe.
local edgeClickActive = false
edgeControlClick = hs.eventtap.new({
    hs.eventtap.event.types.leftMouseDown,
    hs.eventtap.event.types.leftMouseDragged,
    hs.eventtap.event.types.leftMouseUp,
}, function(event)
    local eventType = event:getType()
    local flags = event:getFlags()
    if eventType == hs.eventtap.event.types.leftMouseDown then
        local app = hs.application.frontmostApplication()
        edgeClickActive = app ~= nil
            and app:bundleID() == "com.microsoft.edgemac"
            and flags.ctrl == true
            and not flags.cmd
            and not flags.alt
    end
    if not edgeClickActive then
        return false
    end
    flags.ctrl = nil
    flags.cmd = true
    event:setFlags(flags)
    if eventType == hs.eventtap.event.types.leftMouseUp then
        edgeClickActive = false
    end
    return false
end):start()
