-- Run from TinyUI with Lua 5.1.
local frames, timers, messages, buildPage, time
local resting, combat, class, durability, bags, equipped, ammoCount
local metadata = {
    [10] = { 2, 2 }, [11] = { 2, 3 }, [12] = { 2, 18 }, [13] = { 2, 19 },
    [20] = { 6, 2, 1 }, [21] = { 6, 3, 1 }, [22] = { 6, 2, 45 },
    [23] = { 6, 2, 20 }, [24] = { 0, 5, 1 },
}
local methods = {}
function methods:SetCheckedTexture(icon) self.checkedIcon = icon end
function methods:SetDisabledCheckedTexture(icon) self.inactiveIcon = icon end
function methods:SetVertexColor(...) self.tint = {...} end
function methods:RegisterEvent(event) self.events[event] = true end
function methods:UnregisterEvent(event) self.events[event] = nil end
function methods:SetScript(name, callback) self.scripts[name] = callback end
function methods:SetText(text) self.text = text end
function methods:ClearFocus()
    if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
end
function methods:HookScript(name, callback) self:SetScript(name, callback) end
function methods:IsVisible() return true end
function methods:IsEnabled() return true end
function methods:GetText() return self.text end
function methods:SetChecked(checked) self.checked = checked end
function methods:GetChecked() return self.checked end
function methods:GetStringWidth() return 100 end
for _, method in ipairs({ "SetPoint", "SetSize", "SetHitRectInsets", "SetAutoFocus", "SetNumeric",
    "SetMaxLetters", "SetAlpha", "SetAllPoints", "SetColorTexture", "SetTextColor", "SetFontString",
    "EnableMouse", "SetEnabled", "SetWidth", "SetHeight", "SetJustifyH", "SetJustifyV", "SetWordWrap",
    "SetShown", "SetTexture", "SetTexCoord" }) do
    methods[method] = function() end
end
function CreateFrame(kind, _, parent)
    local frame = setmetatable({ kind = kind, children = {}, events = {}, scripts = {} }, { __index = methods })
    frames[#frames + 1] = frame
    if parent then parent.children[#parent.children + 1] = frame end
    return frame
end
function methods:CreateFontString() return CreateFrame("FontString", nil, self) end
function methods:CreateTexture() return CreateFrame("Texture", nil, self) end
function UnitClass() return nil, class end
function UnitLevel() return 20 end
function IsResting() return resting end
function InCombatLockdown() return combat end
function GetInventoryItemDurability(slot)
    assert(not combat)
    return unpack(durability[slot] or {})
end
function GetInventorySlotInfo(name) return ({ MainHandSlot = 16, RangedSlot = 18, AmmoSlot = 0 })[name] end
function GetInventoryItemID(_, slot) return equipped[slot] end
function GetInventoryItemCount(_, slot) assert(slot == 0); return ammoCount end
NUM_BAG_SLOTS = 4
C_Container = {
    ContainerIDToInventoryID = function(bag) return 19 + bag end,
    GetContainerNumSlots = function(bag) return bags[bag] and bags[bag].size or 0 end,
    GetContainerNumFreeSlots = function(bag)
        local data = bags[bag]
        if data then return data.free, data.family end
    end,
    GetContainerItemInfo = function(bag, slot) return bags[bag][slot] end,
}
C_Item = {
    GetItemInfoInstant = function(id)
        local data = metadata[id]
        return nil, nil, nil, nil, nil, data[1], data[2]
    end,
    GetItemInfo = function(id) return nil, nil, nil, nil, metadata[id][3] end,
}
C_Timer = { After = function(delay, callback)
    assert(delay > 0)
    timers[#timers + 1] = { time = time + delay, callback = callback }
    table.sort(timers, function(a, b) return a.time < b.time end)
end }
DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) messages[#messages + 1] = text end }
TinyUI = { RegisterPage = function(id, title, build)
    assert(id == "departure" and title == "出发前清单")
    buildPage = build
end }
local function fire(event, ...)
    for _, frame in ipairs(frames) do
        if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
end
local function tick()
    local timer = table.remove(timers, 1)
    time = timer.time
    timer.callback()
end
local function flush()
    while #timers > 0 do tick() end
end
local function setRest(value)
    resting = value
    fire("PLAYER_UPDATE_RESTING")
end
local function newSession(saved, playerClass)
    frames, timers, messages, time = {}, {}, {}, 0
    resting, combat, class = false, false, playerClass or "HUNTER"
    TinyUIDB = { departure = saved, trinkets = { x = 124 } }
    durability = { [5] = { 25, 100 }, [18] = { 2, 10 }, [13] = { 0, 0 } }
    equipped, ammoCount = { [18] = 10, [0] = 20 }, 100
    bags = {
        [0] = { size = 16, free = 2, family = 0, [1] = { itemID = 21, stackCount = 999 } },
        [1] = { size = 16, free = 2, family = 0, [1] = { itemID = 22, stackCount = 999 },
            [2] = { itemID = 24, stackCount = 999 } },
        [2] = { size = 16, free = 14, family = 1, [1] = { itemID = 20, stackCount = 100 },
            [2] = { itemID = 23, stackCount = 150 } },
        [3] = { size = 16, free = 16, family = 32 },
    }
    assert(loadfile("Widgets.lua"))("TinyUI", {})
    assert(loadfile("Departure.lua"))("TinyUI")
    fire("ADDON_LOADED", "AnotherAddon")
    assert(TinyUIDB.departure == saved)
    fire("ADDON_LOADED", "TinyUI")
    assert(TinyUIDB.trinkets.x == 124)
end
local function contains(text, substring) return text:find(substring, 1, true) end

newSession()
assert(TinyUIDB.departure.enabled and TinyUIDB.departure.durability == 25
    and TinyUIDB.departure.space == 4 and TinyUIDB.departure.ammo == 400)
fire("PLAYER_ENTERING_WORLD", true, false)
flush()
assert(#messages == 0, "field login must be quiet")
setRest(true)
fire("PLAYER_ENTERING_WORLD", false, false)
setRest(true)
assert(#timers == 1, "rest and world-entry signals coalesce")
flush()
assert(#messages == 1 and contains(messages[1], "最低装备耐久 20%")
    and contains(messages[1], "普通背包仅余 4 格") and contains(messages[1], "可用箭矢仅余 250 支"),
    "warn with the lowest durability, general bag space and level-eligible matching ammunition")
setRest(true)
fire("PLAYER_LEAVING_WORLD")
fire("PLAYER_ENTERING_WORLD", false, true)
flush()
assert(#messages == 1, "staying in the same rest area must not warn again")
setRest(false)
setRest(true)
flush()
assert(#messages == 2, "leaving and returning starts a new visit")
fire("PLAYER_LEAVING_WORLD")
fire("PLAYER_ENTERING_WORLD", false, false)
flush()
assert(#messages == 3, "arriving from another world area starts a visit even if both areas are rested")

newSession()
resting, combat = true, true
fire("PLAYER_ENTERING_WORLD", true, false)
flush()
assert(#messages == 0, "city login in combat waits")
combat = false
fire("PLAYER_REGEN_ENABLED")
flush()
assert(#messages == 1, "city login warns after combat ends")
setRest(false)
combat = true
setRest(true)
flush()
setRest(false)
combat = false
fire("PLAYER_REGEN_ENABLED")
flush()
assert(#messages == 1, "leaving the rest area cancels the deferred reminder")

newSession({ durability = 0, space = 0, ammo = 400 })
equipped = { [16] = 11, [0] = 20 }
resting = true
fire("PLAYER_ENTERING_WORLD", true, false)
flush()
assert(#messages == 0, "gun ammunition can be read for a main-hand weapon")
bags[0][1].stackCount = 150
setRest(false)
setRest(true)
flush()
assert(#messages == 1 and contains(messages[1], "可用子弹仅余 150 发"), "equipped arrows are ignored for guns")
equipped[16] = 13
setRest(false)
setRest(true)
flush()
assert(#messages == 1, "weapons that do not take ammunition are ignored")

newSession({ space = 0, durability = 0 })
equipped[18] = 12
metadata[23][3] = nil
resting = true
fire("PLAYER_ENTERING_WORLD", true, false)
tick()
assert(#messages == 0 and #timers == 1, "give cold matching ammunition metadata time to load")
metadata[23][3] = 20
flush()
assert(#messages == 1 and contains(messages[1], "可用箭矢仅余 250 支"), "crossbows use arrows")
setRest(false)
setRest(true)
metadata[23][3] = nil
flush()
assert(#messages == 1, "unknown matching ammunition must not create a false low warning")
metadata[23][3] = 20

newSession()
resting = true
local backpack = bags[0]
bags[0] = nil
fire("PLAYER_ENTERING_WORLD", true, false)
tick()
tick()
assert(#messages == 0, "cold bags stay pending beyond the initial retry")
assert(frames[1].events.BAG_UPDATE_DELAYED and frames[1].events.GET_ITEM_INFO_RECEIVED)
bags[0] = backpack
metadata[23][3] = nil
fire("BAG_UPDATE_DELAYED")
tick()
assert(#messages == 0, "matching cold ammunition keeps only its own result pending")
metadata[23][3] = 20
fire("GET_ITEM_INFO_RECEIVED", 23, true)
fire("GET_ITEM_INFO_RECEIVED", 23, true)
tick()
assert(#messages == 1 and contains(messages[1], "普通背包仅余 4 格") and
    contains(messages[1], "可用箭矢仅余 250 支"))
assert(not frames[1].events.BAG_UPDATE_DELAYED and not frames[1].events.GET_ITEM_INFO_RECEIVED)
flush()
assert(#messages == 1, "successful late checks do not duplicate the visit reminder")

newSession()
resting = true
equipped[20] = 30
bags[1] = nil
fire("PLAYER_ENTERING_WORLD", true, false)
tick()
tick()
assert(#messages == 0 and frames[1].events.BAG_UPDATE_DELAYED, "a cold equipped bag is not treated as absent")
combat = true
flush()
assert(#messages == 0 and not frames[1].events.BAG_UPDATE_DELAYED, "timeout drops data listeners even in combat")
combat = false
fire("PLAYER_REGEN_ENABLED")
flush()
assert(#messages == 1 and contains(messages[1], "最低装备耐久 20%") and
    not contains(messages[1], "背包") and not contains(messages[1], "箭矢"), "only known issues warn at timeout")

newSession()
resting = true
backpack = bags[0]
bags[0] = nil
fire("PLAYER_ENTERING_WORLD", true, false)
tick()
tick()
fire("PLAYER_LEAVING_WORLD")
bags[0] = backpack
resting = false
fire("PLAYER_ENTERING_WORLD", true, false)
fire("BAG_UPDATE_DELAYED")
flush()
assert(#messages == 0 and not frames[1].events.BAG_UPDATE_DELAYED, "old callbacks cannot check a new world entry")

newSession({ enabled = false, durability = -1, space = "8", ammo = 0 }, "MAGE")
local saved = TinyUIDB.departure
assert(not saved.enabled and saved.durability == 25 and saved.space == 8 and saved.ammo == 0)
resting = true
fire("PLAYER_ENTERING_WORLD", true, false)
flush()
assert(#messages == 0, "disabled arrival must be quiet")
local page = CreateFrame("Frame")
buildPage(page)()
local preview, recheck
for _, widget in ipairs(frames) do
    if widget.kind == "FontString" and contains(widget.text or "", "最低装备耐久 20%") then preview = widget end
    if widget.kind == "Button" and widget.text == "重新检查" then recheck = widget end
end
assert(preview and recheck and #messages == 0)
combat = true
recheck.scripts.OnClick()
assert(contains(preview.text, "脱战") and #messages == 0)
combat = false
local fields, toggle = {}, nil
for _, widget in ipairs(frames) do
    if widget.kind == "EditBox" then fields[#fields + 1] = widget end
    if widget.kind == "CheckButton" then toggle = widget end
end
local function typeText(widget, text)
    widget:SetText(text)
    widget.scripts.OnTextChanged(widget, true)
end
assert(#fields == 2 and fields[1]:GetText() == "25" and fields[2]:GetText() == "8", "show only applicable settings")
typeText(fields[1], "101")
fields[1].scripts.OnEnterPressed()
assert(saved.durability == 25 and fields[1]:GetText() == "25", "reject an out-of-range threshold")
typeText(fields[1], "21")
fields[1].scripts.OnEnterPressed()
assert(saved.durability == 21, "enter saves a valid threshold")
typeText(fields[1], "20")
fields[1]:ClearFocus()
typeText(fields[1], "18")
fields[1].scripts.OnEscapePressed()
assert(saved.durability == 20 and fields[1]:GetText() == "20", "escape restores the saved threshold")
typeText(fields[2], "0")
fields[2].scripts.OnHide()
toggle:SetChecked(true)
toggle.scripts.OnClick(toggle)
assert(saved.enabled and saved.durability == 20 and saved.space == 0, "save and disable individual thresholds")
setRest(true)
flush()
assert(#messages == 0, "enabling in the same visit is quiet")
setRest(false)
setRest(true)
flush()
assert(#messages == 0, "durability exactly at the threshold is quiet")
durability[18] = { 0, 10 }
setRest(false)
setRest(true)
flush()
assert(#messages == 1 and contains(messages[1], "最低装备耐久 0%") and not contains(messages[1], "背包"),
    "broken equipped items still count and saved space=0 disables the space warning")

print("Departure_test passed")
