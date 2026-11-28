-- Run from TinyUI: lua tests/Overview_test.lua
local widgets, methods = {}, {}
local function widget(kind, parent)
    local w = setmetatable({kind = kind, parent = parent, shown = true, points = {}, scripts = {}, children = {}}, {__index = methods})
    widgets[#widgets + 1] = w
    if parent then parent.children[#parent.children + 1] = w end
    return w
end
function CreateFrame(kind, _, parent) return widget(kind, parent) end
function methods:CreateTexture() return widget("Texture", self) end
function methods:CreateFontString() return widget("FontString", self) end
function methods:SetText(v) self.text = v end
function methods:SetPoint(point, ...) self.points[point] = {...} end
function methods:GetWidth() return 600 end
function methods:SetHeight(h) self.height = h end
function methods:SetScript(key, fn) self.scripts[key] = fn end
function methods:SetEnabled(v) self.enabled = v end
function methods:Hide() self.shown = false end
function methods:Show() self.shown = true end
for _, key in ipairs({"SetSize", "SetWidth", "SetJustifyH", "SetWordWrap", "SetTextColor",
    "SetAllPoints", "SetColorTexture", "SetScrollChild", "HookScript"}) do methods[key] = function() end end

local installed, enabled, loaded = {}, {}, {}
local player = "Player-TEST"
function UnitGUID(unit) assert(unit == "player"); return player end
Enum = {AddOnEnableState = {None = 0, All = 2}}
C_AddOns = {
    DoesAddOnExist = function(name) return installed[name] end,
    IsAddOnLoaded = function(name) return installed[name], loaded[name] end,
    GetAddOnEnableState = function(name, character)
        assert(character == player)
        return enabled[name] and 2 or 0
    end,
    GetAddOnMetadata = function() return "test" end,
    IsAddOnLoadable = function() return true end,
}
local build, opened, closed
TinyUI = {
    RegisterPage = function(_, _, builder) build = builder end,
    HasPage = function() return false end,
    Close = function() closed = true end,
}
UISpecialFrames = {}
QuickChannelsDB = {locked = false, vertical = false}
local recover
MenuUtil = {CreateContextMenu = function(_, builder)
    builder(nil, {CreateTitle = function() end, CreateCheckbox = function() end,
        CreateButton = function(_, _, fn) recover = fn end})
end}
SlashCmdList = {
    Chattynator = function(arg) opened = {"Chattynator", arg} end,
    CHATFOREVER = function(arg) opened = {"ChatForever", arg} end,
    QUICKCHANNELS = function(arg) opened = {"QuickChannels", arg} end,
}
assert(loadfile("Overview.lua"))()
local refresh = build(widget("Frame"))
local function row(title)
    for _, w in ipairs(widgets) do if w.kind == "FontString" and w.text == title then return w.parent end end
end
local function click(title)
    for _, w in ipairs(assert(row(title)).children) do
        if w.kind == "Button" then w.scripts.OnClick(w); return end
    end
    error("Missing settings button for " .. title)
end

local names = {"Chattynator", "QuickChannels", "ChatForever"}
refresh()
for _, name in ipairs(names) do assert(row(name) == nil) end
local firstY = row("TipTac").points.TOPLEFT[4]
local spacing = row("Grid2").points.TOPLEFT[4] - row("Platynator").points.TOPLEFT[4]
for mask = 0, 7 do
    local count = 0
    for i, name in ipairs(names) do
        installed[name], loaded[name] = true, true
        enabled[name] = math.floor(mask / 2^(i-1)) % 2 == 1
        if enabled[name] then count = count + 1 end
    end
    refresh()
    for _, name in ipairs(names) do assert((row(name) and row(name).shown or false) == enabled[name]) end
    assert(row("TipTac").points.TOPLEFT[4] == firstY - spacing * count)
end
click("Chattynator"); assert(closed and opened[1] == "Chattynator" and opened[2] == "")
click("ChatForever"); assert(opened[1] == "ChatForever" and opened[2] == "options")
opened = nil
click("QuickChannels"); assert(recover and not opened)
recover(); assert(opened[1] == "QuickChannels" and opened[2] == "showall")
opened = nil
enabled.Chattynator = false
click("Chattynator"); assert(not opened)
installed.ChatForever, loaded.ChatForever = nil, nil
loaded.QuickChannels = nil
refresh()
for _, name in ipairs(names) do assert(not row(name).shown) end
assert(row("TipTac").points.TOPLEFT[4] == firstY)
print("PASS optional chat entries, settings routing, hidden toolbar recovery and compact layout")
