-- Number macOS document tabs in the same AXTabs order used by focusTab().
-- Native titles are read-only; small click-through canvases label the tabs.
local M = {}
local badges = {}
local timer

local function clear()
    for _, badge in ipairs(badges) do badge:delete() end
    badges = {}
end

function M.tabs(window)
    local ax = hs.axuielement.windowElement(window)
    if not ax then return {} end
    local children = ax:attributeValue("AXChildren") or {}
    local group
    -- Match Hammerspoon's get_window_tabs: prefer a direct AXTabGroup.
    for _, child in ipairs(children) do
        if child:attributeValue("AXRole") == "AXTabGroup" then group = child; break end
    end
    if not group then
        for _, child in ipairs(children) do
            if child:attributeValue("AXRole") == "AXGroup" and child:attributeValue("AXTabs") then
                group = child; break
            end
        end
    end
    if not group then return {} end
    return group:attributeValue("AXTabs") or {}
end

function M.focusRelative(window, step)
    if not window then return end
    local tabs = M.tabs(window)
    for index, tab in ipairs(tabs) do
        local value = tab:attributeValue("AXValue")
        if value == true or value == 1 then
            return window:focusTab((index - 1 + step) % #tabs + 1)
        end
    end
end

function M.layout(window)
    local tabs = M.tabs(window)
    local frame = window:frame()
    local result = {}
    for index, tab in ipairs(tabs) do
        local p = tab:attributeValue("AXPosition")
        local s = tab:attributeValue("AXSize")
        -- Hidden/overflow tabs have no usable frame. Never renumber around them.
        if p and s and s.w >= 48 and s.h >= 18
            and p.x >= frame.x and p.x + s.w <= frame.x + frame.w + 1
            and p.y >= frame.y and p.y + s.h <= frame.y + frame.h then
            local value = tab:attributeValue("AXValue")
            result[#result + 1] = {
                label = index == 10 and "0" or tostring(index),
                selected = value == true or value == 1,
                frame = { x = p.x + s.w - 26, y = p.y + (s.h - 18) / 2, w = 20, h = 18 },
            }
        end
    end
    return result
end

function M.update()
    local app = hs.application.frontmostApplication()
    local window = app and app:bundleID() == "com.microsoft.VSCode" and app:focusedWindow()
    -- Hide during dragging, dialogs, and switches to other applications.
    if not window or not window:isStandard() or hs.eventtap.checkMouseButtons().left then
        clear(); return
    end
    local layout = M.layout(window)
    for index, item in ipairs(layout) do
        local badge = badges[index]
        if not badge then
            badge = hs.canvas.new(item.frame)
                :level(hs.canvas.windowLevels.floating)
                :behavior({ "canJoinAllSpaces", "fullScreenAuxiliary", "ignoresCycle" })
                :canvasMouseEvents(false, false, false, false)
            badge:appendElements({
                type = "rectangle", action = "fill", roundedRectRadii = { xRadius = 4, yRadius = 4 },
                fillColor = { white = 0.18, alpha = 0.95 },
            }, {
                type = "text", text = item.label, textSize = 12, textAlignment = "center",
                textColor = { white = 1 }, frame = { x = 0, y = 0, w = 20, h = 18 },
            })
            badges[index] = badge
        end
        badge:frame(item.frame)
        badge[1].fillColor = item.selected
            and { red = 0.16, green = 0.39, blue = 0.68, alpha = 0.95 }
            or { white = 0.18, alpha = 0.95 }
        badge[2].text = item.label
        badge:show()
    end
    for index = #badges, #layout + 1, -1 do
        badges[index]:delete(); badges[index] = nil
    end
end

function M.stop()
    if timer then timer:stop(); timer = nil end
    clear()
end

function M.start()
    M.stop()
    -- Poll only the focused app's native tab bar. This also catches reorders,
    -- which macOS does not consistently announce with an accessibility event.
    local function update()
        local ok, err = pcall(M.update)
        if not ok then
            clear() -- AX elements can vanish while tabs close.
            if M.lastError ~= err then hs.printf("VS Code tab numbers: %s", err) end
            M.lastError = err
        else
            M.lastError = nil
        end
    end
    timer = hs.timer.doEvery(0.25, update)
    update()
    return M
end

return M
