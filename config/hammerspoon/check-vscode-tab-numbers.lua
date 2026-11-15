-- nvim --headless -u NONE -l config/hammerspoon/check-vscode-tab-numbers.lua
local function element(values)
    return { attributeValue = function(_, key) return values[key] end }
end
local tabs = {}
for index = 1, 11 do
    tabs[index] = element({
        AXPosition = { x = (index - 1) * 100, y = 30 },
        AXSize = { w = 100, h = 24 }, AXValue = index == 2,
    })
end
local group = element({ AXRole = "AXTabGroup", AXTabs = tabs })
local windowAX = element({ AXChildren = { group } })
local window = {
    frame = function() return { x = 0, y = 0, w = 1100, h = 800 } end,
    isStandard = function() return true end,
}
local focusedTab
window.focusTab = function(_, index) focusedTab = index; return true end
local frontmost = true
local dragging = false
local created = {}
hs = {
    axuielement = { windowElement = function() return windowAX end },
    application = { frontmostApplication = function()
        return {
            bundleID = function() return frontmost and "com.microsoft.VSCode" or "other" end,
            focusedWindow = function() return window end,
        }
    end },
    eventtap = { checkMouseButtons = function() return { left = dragging } end },
    canvas = { windowLevels = { floating = 3 }, new = function(frame)
        local c = { geometry = frame }
        for _, name in ipairs({ "level", "behavior", "canvasMouseEvents", "show" }) do
            c[name] = function(self) return self end
        end
        c.appendElements = function(self, ...) for i, v in ipairs({ ... }) do self[i] = v end; return self end
        c.frame = function(self, value) self.geometry = value; return self end
        c.delete = function(self) self.deleted = true end
        created[#created + 1] = c
        return c
    end },
}
local module = dofile("config/hammerspoon/vscode-tab-numbers.lua")
module.focusRelative(window, 1)
assert(focusedTab == 3)
module.focusRelative(window, -1)
assert(focusedTab == 1)
-- Wrap at both ends; overflow geometry must not affect tab cycling.
tabs[2] = element({ AXValue = false })
tabs[1] = element({ AXValue = 1 })
module.focusRelative(window, -1)
assert(focusedTab == 11)
tabs[1] = element({ AXValue = false })
tabs[11] = element({ AXValue = true })
module.focusRelative(window, 1)
assert(focusedTab == 1)
-- Restore the geometry used by the overlay checks below.
for index = 1, 11 do
    tabs[index] = element({
        AXPosition = { x = (index - 1) * 100, y = 30 },
        AXSize = { w = 100, h = 24 }, AXValue = index == 2,
    })
end
local layout = module.layout(window)
assert(#layout == 11 and layout[10].label == "0" and layout[11].label == "11")
assert(layout[2].selected and layout[1].frame.x == 74)
module.update()
assert(#created == 11)
-- Reordering uses the native array, preserving focusTab's indices.
tabs[1], tabs[2] = tabs[2], tabs[1]
module.update()
assert(created[1].geometry.x == 174 and created[2].geometry.x == 74)
table.remove(tabs)
module.update()
assert(created[11].deleted)
-- Overflow tabs keep their original index; missing geometry fails closed.
tabs[1] = element({ AXPosition = { x = -100, y = 30 }, AXSize = { w = 100, h = 24 } })
layout = module.layout(window)
assert(#layout == 9 and layout[1].label == "2")
frontmost = false
module.update()
assert(created[1].deleted)
frontmost = true
module.update()
dragging = true
module.update()
assert(created[#created].deleted)
-- The AXGroup fallback also supports AXTabs, as Hammerspoon does.
group = element({ AXRole = "AXGroup", AXTabs = tabs })
windowAX = element({ AXChildren = { group } })
assert(#module.layout(window) == 9)
windowAX = element({ AXChildren = {} })
assert(#module.layout(window) == 0)
focusedTab = nil
module.focusRelative(window, 1)
module.focusRelative(nil, -1)
assert(focusedTab == nil)
print("PASS: native tab order, previous/next with wrap, reorder, close, overflow, Alt+0, app switch, drag, AX fallback")
