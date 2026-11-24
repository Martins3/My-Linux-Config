-- Cycle standard, visible windows in the focused macOS Space without a picker.
-- Ctrl+L intentionally replaces the application shortcut (including shell clear).

-- Allow the local `hs` CLI to inspect and validate the running configuration.
require("hs.ipc")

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


-- Select or cycle VS Code projects using the native window tab order.
local vscodeTabIndex = {}
for index = 1, 9 do
    vscodeTabIndex[hs.keycodes.map[tostring(index)]] = index
end
vscodeTabIndex[hs.keycodes.map["0"]] = 10

vscodeTabNumbers = require("vscode-tab-numbers").start()

vscodeWindowTabs = hs.eventtap.new({
    hs.eventtap.event.types.keyDown,
    hs.eventtap.event.types.keyUp,
}, function(event)
    local flags = event:getFlags()
    if flags.cmd or flags.shift then
        return false
    end
    local key = event:getKeyCode()
    local index, step
    if flags.alt and not flags.ctrl then
        index = vscodeTabIndex[key]
    elseif flags.ctrl and not flags.alt then
        if key == hs.keycodes.map.j then step = 1
        elseif key == hs.keycodes.map.k then step = -1 end
    end
    local app = hs.application.frontmostApplication()
    if (not index and not step) or not app or app:bundleID() ~= "com.microsoft.VSCode" then
        return false
    end
    if event:getType() == hs.eventtap.event.types.keyDown then
        local window = app:focusedWindow()
        if step then
            vscodeTabNumbers.focusRelative(window, step)
            return true
        end
        local count = window and window:tabCount()
        if count and index <= count then
            window:focusTab(index)
        end
    end
    return true
end):start()

-- New VS Code project windows (clab, `code -n`, Open Recent Cmd+Enter) join the native tabs.
-- This also re-merges a tab moved out with "Move Tab to New Window".
-- Watch VS Code alone instead of using hs.window.filter: a subscribed filter
-- queries every running app over Accessibility on (re)load, and helpers that
-- never answer (QQ Music WebContent) cost about 1.5 s each, stalling Reload Config.
local vscodeBundleID = "com.microsoft.VSCode"

local function mergeVSCodeWindows()
    hs.timer.doAfter(0.5, function()
        local current = hs.application.get(vscodeBundleID)
        if current then
            current:selectMenuItem({ "Window", "Merge All Windows" })
        end
    end)
end

local function watchVSCodeWindows(app)
    if vscodeWindowMerge then
        vscodeWindowMerge:stop()
    end
    vscodeWindowMerge = app:newWatcher(function(window)
        if window.subrole and window:subrole() == "AXStandardWindow" then
            mergeVSCodeWindows()
        end
    end)
    vscodeWindowMerge:start({ hs.uielement.watcher.windowCreated })
end

-- An observer attached before VS Code finishes launching never receives events;
-- wait for its first focused window, as hs.window.filter does.
local function watchVSCodeWhenReady(app, attempt)
    if app:focusedWindow() or attempt >= 30 then
        watchVSCodeWindows(app)
        -- Windows restored at launch appeared before the observer existed.
        mergeVSCodeWindows()
        return
    end
    hs.timer.doAfter(0.5, function()
        watchVSCodeWhenReady(app, attempt + 1)
    end)
end

vscodeAppWatcher = hs.application.watcher.new(function(_, event, app)
    if not app or app:bundleID() ~= vscodeBundleID then
        return
    end
    if event == hs.application.watcher.launched then
        watchVSCodeWhenReady(app, 1)
    elseif event == hs.application.watcher.terminated and vscodeWindowMerge then
        vscodeWindowMerge:stop()
        vscodeWindowMerge = nil
    end
end):start()

local runningVSCode = hs.application.get(vscodeBundleID)
if runningVSCode then
    watchVSCodeWindows(runningVSCode)
end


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
-- WeChat and Outlook need Ctrl+W translated to Command+W.
local closeShortcutApps = {
    ["com.tencent.xinWeChat"] = true,
    ["com.microsoft.Outlook"] = true,
}

local browserApps = {
    ["com.microsoft.edgemac"] = true,
    ["org.mozilla.firefox"] = true,
}

-- Share browser shortcuts while retaining Edge's native App Shortcuts.
-- Translating those Edge shortcuts would bypass their configured Control binding.
local browserKeys = {
    [hs.keycodes.map.t] = true,
    [hs.keycodes.map.w] = true,
    [hs.keycodes.map.r] = true,
    [hs.keycodes.map.s] = true,
}
local edgeNativeKeys = {
    [hs.keycodes.map.t] = true,
    [hs.keycodes.map.w] = true,
    [hs.keycodes.map.r] = true,
}

-- Keep the tap alive and remap both down/up events, including key repeats.
linuxClipboardKeys = hs.eventtap.new({
    hs.eventtap.event.types.keyDown,
    hs.eventtap.event.types.keyUp,
}, function(event)
    local flags = event:getFlags()
    if not flags.ctrl or flags.cmd or flags.alt then
        return false
    end
    local key = event:getKeyCode()
    -- Doubao needs an actual Backspace event while composing Chinese.
    -- Run before browser history remapping and terminal exclusions so this
    -- also works in browsers, terminal apps and VS Code's integrated terminal.
    if key == hs.keycodes.map.h and not flags.shift
        and hs.keycodes.currentSourceID() == "com.bytedance.inputmethod.doubaoime.pinyin" then
        flags.ctrl = nil
        event:setFlags(flags)
        event:setKeyCode(hs.keycodes.map.delete)
        return false
    end
    local app = hs.application.frontmostApplication()
    if not app or terminalApps[app:bundleID()] then
        return false
    end
    local bundleID = app:bundleID()
    -- FIXME 这个我没看懂
    if bundleID == "com.microsoft.VSCode"
        and (key == hs.keycodes.map.c or key == hs.keycodes.map.v
            or key == hs.keycodes.map.f) then
        -- Preserve Neovim mode controls, page motions and terminal Control keys.
        return false
    end
    if browserApps[bundleID] and flags.shift
        and (key == hs.keycodes.map.c or key == hs.keycodes.map.v) then
        -- Browser copy/paste aliases must drop Shift (plain Command+C/V).
        flags.ctrl = nil
        flags.shift = nil
        flags.cmd = true
        event:setFlags(flags)
        return false
    end
    if browserApps[bundleID] and flags.shift and key == hs.keycodes.map.h then
        -- Keep Ctrl+H available for deletion; Ctrl+Shift+H opens history.
        flags.ctrl = nil
        flags.cmd = true
        if bundleID == "com.microsoft.edgemac" then
            flags.shift = nil
            event:setKeyCode(hs.keycodes.map.y)
        end
        event:setFlags(flags)
        return false
    end
    if browserApps[bundleID] and browserKeys[key] then
        -- Ctrl+Shift+T reopens a tab; leave other Shift combinations alone.
        if flags.shift and key ~= hs.keycodes.map.t then
            return false
        end
        if bundleID == "com.microsoft.edgemac" and edgeNativeKeys[key] then
            return false
        end
        flags.ctrl = nil
        flags.cmd = true
        event:setFlags(flags)
        return false
    end
    if flags.shift then
        return false
    end
    local isClipboardKey = key == hs.keycodes.map.c or key == hs.keycodes.map.v
        or key == hs.keycodes.map.x or key == hs.keycodes.map.f
    if not isClipboardKey and key ~= hs.keycodes.map.w then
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


-- Ctrl+wheel page zoom in Edge and Firefox, with reversed direction.
-- Undo macOS natural scrolling so physically rolling up zooms out.
local browserNaturalScroll = hs.settings.get("com.apple.swipescrolldirection") ~= false
-- LinearMouse (config/linearmouse/linearmouse.json) reverses mouse wheels at the
-- HID tap, before this tap sees them, so their delta is no longer natural.
local mouseWheelReversed = true
local browserLastZoomTime = 0
browserControlScroll = hs.eventtap.new({
    hs.eventtap.event.types.scrollWheel,
}, function(event)
    local flags = event:getFlags()
    if not flags.ctrl or flags.cmd or flags.alt or flags.shift then
        return false
    end
    local app = hs.application.frontmostApplication()
    if not app or not browserApps[app:bundleID()] then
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
    -- Trackpad gestures carry a scroll phase; plain mouse wheels do not.
    local naturalScroll = browserNaturalScroll
    if mouseWheelReversed
        and event:getProperty(properties.scrollWheelEventScrollPhase) == 0 then
        naturalScroll = not naturalScroll
    end
    if naturalScroll then
        delta = -delta
    end

    -- Smooth wheels/trackpads emit many events for a single movement.
    local now = hs.timer.absoluteTime() / 1e9
    if event:getProperty(properties.scrollWheelEventIsContinuous) ~= 0
        and now - browserLastZoomTime < 0.12 then
        return true
    end
    browserLastZoomTime = now
    hs.eventtap.keyStroke({ "cmd" }, delta > 0 and "-" or "=", 0, app)
    return true
end):start()


-- Linux-style Ctrl+click: browser tabs and VS Code links/definitions.
-- Track the whole gesture so releasing Control before mouse-up is safe.
local controlClickApps = {
    ["com.microsoft.edgemac"] = true,
    ["org.mozilla.firefox"] = true,
    ["com.microsoft.VSCode"] = true,
}
local controlClickActive = false
linkControlClick = hs.eventtap.new({
    hs.eventtap.event.types.mouseMoved,
    hs.eventtap.event.types.leftMouseDown,
    hs.eventtap.event.types.leftMouseDragged,
    hs.eventtap.event.types.leftMouseUp,
}, function(event)
    local eventType = event:getType()
    local flags = event:getFlags()
    if eventType == hs.eventtap.event.types.mouseMoved then
        -- VS Code also checks modifiers while hovering links and symbols.
        local app = hs.application.frontmostApplication()
        if app and app:bundleID() == "com.microsoft.VSCode"
            and flags.ctrl and not flags.cmd and not flags.alt then
            flags.ctrl = nil
            flags.cmd = true
            event:setFlags(flags)
        end
        return false
    end
    if eventType == hs.eventtap.event.types.leftMouseDown then
        local app = hs.application.frontmostApplication()
        controlClickActive = app ~= nil
            and controlClickApps[app:bundleID()] == true
            and flags.ctrl == true
            and not flags.cmd
            and not flags.alt
    end
    if not controlClickActive then
        return false
    end
    flags.ctrl = nil
    flags.cmd = true
    event:setFlags(flags)
    if eventType == hs.eventtap.event.types.leftMouseUp then
        controlClickActive = false
    end
    return false
end):start()
