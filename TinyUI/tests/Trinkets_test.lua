-- Run from TinyUI with Lua 5.1. Exercise trinket display, settings, and mount equipment handlers.
local frames, page = {}, nil
local combat, cursorX, cursorY, heldButton = false, 720, 420
local textures, cooldowns, bindings = { [13] = 12345 }, {}, {}
local timers, cooldownReads, cooldownWrites = {}, 0, 0
local shiftDown, bagCooldowns, bagReads = false, {}, 0
local playerClass, swimming, now = "HUNTER", false, 100
local casting, channeling, dead
local auras, tickers = {}, {}
function IsShiftKeyDown() return shiftDown end
function GetTime() return now end
function UnitClass() return playerClass, playerClass end
function IsSwimming() return swimming end
function UnitIsDeadOrGhost() return dead end
function UnitCastingInfo() return casting end
function UnitChannelInfo() return channeling end
C_UnitAuras = { GetPlayerAuraBySpellID = function(id) return auras[id] end }
function strsplit(separator, text)
    assert(separator == ":")
    local result = {}
    for field in (text .. ":"):gmatch("(.-):") do result[#result + 1] = field end
    return unpack(result)
end
C_Timer = { After = function(delay, callback)
    assert(type(delay) == "number" and delay >= 0)
    timers[#timers + 1] = callback
end }
function C_Timer.NewTicker(interval, callback)
    assert(interval == 0.5, "poll swimming twice a second")
    local ticker = { callback = callback }
    function ticker:Cancel() self.cancelled = true end
    function ticker:IsCancelled() return self.cancelled == true end
    tickers[#tickers + 1] = ticker
    return ticker
end
local function flushTimers()
    while #timers > 0 do table.remove(timers, 1)() end
end
local methods = {}
function methods:SetCheckedTexture(icon) self.checkedIcon = icon end
function methods:SetDisabledCheckedTexture(icon) self.inactiveIcon = icon end
function methods:SetVertexColor(...) self.tint = {...} end
function methods:SetMinMaxValues(low, high) self.low, self.high = low, high end
function methods:GetMinMaxValues() return self.low, self.high end
function methods:SetScript(name, fn) self.scripts[name] = fn end
function methods:HookScript(name, fn)
    local previous = self.scripts[name]
    self.scripts[name] = function(...)
        if previous then previous(...) end
        fn(...)
    end
end
function methods:RegisterEvent(name) self.events[name] = true end
function methods:RegisterUnitEvent(name, unit) self.events[name] = unit end
function methods:UnregisterEvent(name) self.events[name] = nil end
function methods:SetPoint(point, relative, relativePoint, x, y)
    if self == TinyUITrinketBar then assert(not combat, "protected movement in combat") end
    self.anchor = { point, relative, relativePoint, x, y }
end
function methods:GetCenter() return 360 + (self.anchor and self.anchor[4] or 0), 210 end
function methods:GetBottom() return self.anchor and self.anchor[5] or 0 end
function methods:GetEffectiveScale() return 2 end
function methods:IsMouseOver() return self.mouseOver ~= false end
function methods:SetAttribute(key, value)
    assert(not combat, "protected attribute change in combat")
    self.attributes[key] = value
end
function methods:RegisterForClicks(...) self.clicks = { ... } end
function methods:SetTexture(value) self.texture = value end
function methods:SetDesaturated(value) self.desaturated = value end
function methods:SetCooldown(start, duration)
    cooldownWrites = cooldownWrites + 1
    self.cooldown = { start, duration }
end
function methods:Clear()
    cooldownWrites = cooldownWrites + 1
    self.cooldown = nil
end
function methods:SetShown(shown)
    if self == TinyUITrinketBar or self.template == "SecureActionButtonTemplate" then
        assert(not combat, "protected visibility change in combat")
    end
    self.shown = shown
end
function methods:Show() self.shown = true end
function methods:Hide() self.shown = false end
function methods:SetSize(width, height) self.width, self.height = width, height end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:SetText(text) self.text = text end
function methods:GetText() return self.text end
function methods:IsTruncated() return self.truncated end
function methods:SetHeight(value) self.height = value end
function methods:SetWidth(value) self.width = value end
function methods:SetChecked(value) self.checked = value end
function methods:GetChecked() return self.checked end
function methods:SetEnabled(value) self.enabled = value end
function methods:GetStringWidth() return 80 end
function methods:ClearAllPoints() self.anchor = nil end
function methods:IsVisible()
    return self.shown ~= false and (not self.parent or self.parent:IsVisible())
end
function methods:SetValue(value)
    if self.value == value then return end
    self.value = value
    if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, value) end
end
for _, method in ipairs({ "SetFrameStrata", "SetClampedToScreen", "SetHighlightTexture", "SetHitRectInsets",
    "SetFontString", "SetOrientation", "SetThumbTexture", "SetTextColor", "SetAlpha", "EnableMouse",
    "SetJustifyV", "SetJustifyH", "SetWordWrap",  "SetValueStep", "SetObeyStepOnDrag",
    "SetAllPoints", "SetColorTexture", "SetTexCoord", "SetHideCountdownNumbers" }) do
    methods[method] = function() end
end

function CreateFrame(kind, name, parent, template)
    local frame = setmetatable({
        kind = kind, template = template, parent = parent, children = {}, events = {}, scripts = {}, attributes = {},
    }, { __index = methods })
    frames[#frames + 1] = frame
    if parent then table.insert(parent.children, frame) end
    if name then _G[name] = frame end
    return frame
end
function methods:CreateTexture() return CreateFrame("Texture", nil, self) end
function methods:CreateFontString() return CreateFrame("FontString", nil, self) end
function InCombatLockdown() return combat end
function GetCursorPosition() return cursorX, cursorY end
function IsMouseButtonDown(button) return button == heldButton end
function GetInventoryItemTexture(_, slot) return textures[slot] end
function GetInventoryItemCooldown(_, slot)
    cooldownReads = cooldownReads + 1
    return unpack(cooldowns[slot] or { 0, 0, 1 })
end
function GetBindingKey(binding) return bindings[binding] end
function GetBindingText(key) return key end
local menuOptions, menuButtons, menuTitles, menuOwner, menuAnchor
local function createMenu()
    menuOptions, menuButtons, menuTitles = {}, {}, {}
    return {
        CreateTitle = function(_, title) table.insert(menuTitles, title) end,
        CreateButton = function(_, text, choose)
            local button = { text = text, choose = choose }
            function button:SetTooltip(tooltip) self.tooltip = tooltip end
            table.insert(menuButtons, button)
            return button
        end,
        SetScrollMode = function() end,
        CreateRadio = function(_, label, selected, choose)
            menuOptions[label] = { selected = selected, choose = choose }
        end,
    }
end
MenuUtil = {
    CreateContextMenu = function(owner, generate)
        menuOwner, menuAnchor = owner, nil
        generate(owner, createMenu())
    end,
    CreateRootMenuDescription = createMenu,
}
MenuVariants = { GetDefaultContextMenuMixin = function() return {} end }
function CreateAnchor(...) return { ... } end
local menuManager = { OpenMenu = function(_, owner, menu, anchor)
    assert(menu.CreateButton and anchor[2] == owner)
    menuOwner, menuAnchor = owner, anchor
    return menu
end }
Menu = { GetManager = function() return menuManager end }
SOUNDKIT = { IG_MAINMENU_OPTION_CHECKBOX_ON = 1 }
function PlaySound(sound) assert(sound == SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
local lastError
UIErrorsFrame = { AddMessage = function(_, message) lastError = message end }
local keyCategory, closed
Settings = { KEYBINDINGS_CATEGORY_ID = 7, OpenToCategory = function(...) keyCategory = {...} end }
TinyUI = {
    Close = function() closed = true end,
    RegisterPage = function(id, title, build)
        assert(id == "trinkets" and title == "饰品条")
        page = build
    end,
}
assert(loadfile("Widgets.lua"))("TinyUI", {})
UIParent = CreateFrame("Frame")
UIParent:SetSize(720, 420)
TinyUIDB = { chatChannels = { enabled = false }, trinkets = { x = 190, y = 95 } }
assert(loadfile("Trinkets.lua"))("TinyUI")
local events
for _, frame in ipairs(frames) do
    if frame.events.ADDON_LOADED then events = frame end
end
assert(events)
local function fire(event, ...)
    for _, frame in ipairs(frames) do
        local unit = frame.events[event]
        if unit == true or (unit and unit == select(1, ...)) then frame.scripts.OnEvent(frame, event, ...) end
    end
end
local carrot = { id = 11122, link = "|Hitem:11122|h[Carrot on a Stick]|h" }
local postal = { id = 260308, link = "|Hitem:260308|h[海加尔邮政扣环]|h" }
local upper = { id = 11815, link = "|Hitem:11815|h[Hand of Justice]|h" }
local lower = { id = 13965, link = "|Hitem:13965|h[Blackhand's Breadth]|h" }
local manual = { id = 28034, link = "|Hitem:28034|h[Hourglass of the Unraveller]|h" }
local originalGloves = { id = 10018, link = "|Hitem:10018:856:0:0|h[Red Mageweave Gloves]|h" }
local otherGloves = { id = 10018, link = "|Hitem:10018:464:0:0|h[Red Mageweave Gloves]|h" }
local ridingGloves = { id = 10018, link = "|Hitem:10018:930:0:0|h[Red Mageweave Gloves]|h" }
local originalBoots = { id = 10026, link = "|Hitem:10026:911:0:0|h[Black Mageweave Boots]|h" }
local spurBoots = { id = 10026, link = "|Hitem:10026:464:0:0|h[Black Mageweave Boots]|h" }
local character = "Player-1-00000001"
local equipment, bags, cursorItem = { [13] = upper, [14] = lower }, { [0] = { carrot } }, nil
local mounted, taxi, cursorKind = false, false, nil
local pickupCalls = 0
local delayEquipmentUpdate, applyEquipmentUpdate, rejectEquipment
NUM_BAG_SLOTS = 4
function IsMounted() return mounted end
function UnitOnTaxi() return taxi end
function UnitGUID() return character end
function GetInventoryItemID(_, slot) return equipment[slot] and equipment[slot].id end
function GetInventoryItemLink(_, slot) return equipment[slot] and equipment[slot].link end
function CursorHasItem() return cursorItem ~= nil end
function GetCursorInfo()
    if cursorItem then return "item", cursorItem.id, cursorItem.link end
    return cursorKind
end
function ClearCursor()
    assert(not cursorItem, "equipment swap must return the displaced item to a bag")
    cursorKind = nil
end
function PickupInventoryItem(slot)
    assert(not combat, "protected equipment change in combat")
    pickupCalls = pickupCalls + 1
    if rejectEquipment then return end
    local replacement = cursorItem
    cursorItem = equipment[slot]
    local function apply()
        equipment[slot] = replacement
        C_Timer.After(0, function() fire("PLAYER_EQUIPMENT_CHANGED", slot, replacement ~= nil) end)
    end
    if delayEquipmentUpdate == true or delayEquipmentUpdate == slot then
        applyEquipmentUpdate = apply
    else
        apply()
    end
end
local inventoryTypes = {
    [carrot.id] = "INVTYPE_TRINKET", [postal.id] = "INVTYPE_TRINKET",
    [upper.id] = "INVTYPE_TRINKET", [lower.id] = "INVTYPE_TRINKET",
    [manual.id] = "INVTYPE_TRINKET", [originalGloves.id] = "INVTYPE_HAND", [originalBoots.id] = "INVTYPE_FEET",
}
local function itemAt(location)
    if location.equipmentSlotIndex then return equipment[location.equipmentSlotIndex] end
    return bags[location.bagID] and bags[location.bagID][location.slotIndex]
end
local onUse = { [manual.id] = true }
C_Item = {
    GetItemInfoInstant = function(id) return id, "Armor", "Cloth", inventoryTypes[id], id end,
    GetItemNameByID = function(link)
        if type(link) == "number" then return "装备" .. link end
        return link:match("|h%[(.-)%]|h")
    end,
    DoesItemExist = function(location) return itemAt(location) ~= nil end,
    GetItemGUID = function(location) return itemAt(location).guid end,
    IsItemDataCachedByID = function() return true end,
    GetItemSpell = function(id)
        if onUse[id] then return "使用饰品", id end
    end,
    GetItemCount = function(id)
        local count = 0
        for _, item in pairs(equipment) do
            if item.id == id then count = count + 1 end
        end
        for _, bag in pairs(bags) do
            for _, item in pairs(bag) do
                if item.id == id then count = count + 1 end
            end
        end
        return count
    end,
}
C_Container = {
    GetContainerItemCooldown = function(bag, index) return unpack(bagCooldowns[index] or { 0, 0, 1 }) end,
    GetContainerNumSlots = function(bag) return bags[bag] and 4 or 0 end,
    GetContainerNumFreeSlots = function(bag)
        if not bags[bag] then return 0, 0 end
        local free = 0
        for slot = 1, 4 do
            if not bags[bag][slot] then free = free + 1 end
        end
        return free, 0
    end,
    GetContainerItemID = function(bag, slot)
        bagReads = bagReads + 1
        local item = bags[bag] and bags[bag][slot]
        return item and item.id
    end,
    GetContainerItemLink = function(bag, slot)
        local item = bags[bag] and bags[bag][slot]
        return item and item.link
    end,
    GetContainerItemInfo = function(bag, slot)
        local item = bags[bag] and bags[bag][slot]
        return item and { itemID = item.id, hyperlink = item.link, isLocked = item.locked }
    end,
    PickupContainerItem = function(bag, slot)
        assert(not combat, "protected bag pickup in combat")
        pickupCalls = pickupCalls + 1
        bags[bag][slot], cursorItem = cursorItem, bags[bag][slot]
    end,
}
local function ride(value)
    mounted = value
    fire("PLAYER_MOUNT_DISPLAY_CHANGED")
    flushTimers()
end
local function setCombat(value)
    combat = value
    fire(value and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
    flushTimers()
end
local function findText(text, kind)
    for _, frame in ipairs(frames) do
        if frame.text == text and (not kind or frame.kind == kind) then return frame end
    end
end

fire("ADDON_LOADED", "TinyUI")
combat = true
fire("PLAYER_ENTERING_WORLD")
assert(not TinyUITrinketBar, "secure buttons were built during combat")
combat = false
fire("PLAYER_REGEN_ENABLED")
flushTimers()

local bar, top, bottom = TinyUITrinketBar, TinyUITrinketTop, TinyUITrinketBottom
assert(bar.shown and bar.anchor[4] == 190 and bar.anchor[5] == 95)
assert(TinyUIDB.chatChannels.enabled == false)
assert(top.template == "SecureActionButtonTemplate" and bottom.template == top.template)
assert(top.attributes.type1 == "macro" and top.attributes.macrotext1 == "/use 13")
assert(bottom.attributes.type1 == "macro" and bottom.attributes.macrotext1 == "/use 14")
assert(top.clicks[1] == "LeftButtonDown" and top.clicks[2] == "LeftButtonUp")
assert(top.icon.texture == 12345 and not top.icon.desaturated and bottom.icon.desaturated)

local settings = CreateFrame("Frame")
local refresh = page(settings)
refresh()
local checkbox = assert(findText("启用饰品条")).parent
assert(checkbox.kind == "CheckButton")
local keyButton = assert(findText("打开快捷键设置"))
local barTab, mountTab, postalTab = assert(findText("饰品条设置")), assert(findText("骑乘换装")), assert(findText("海加尔扣环"))
assert(keyButton:IsVisible() and not findText("恢复原装备"):IsVisible() and not findText("游泳时"):IsVisible())
assert(findText("装备11815"):IsVisible() and findText("装备13965"):IsVisible())
do
    local label = findText("装备11815")
    local cell = label.parent
    local fullName = "名字很长的饰品，用于确认两行文字仍然无法显示完整时能读到全部内容"
    GameTooltip = {
        SetOwner = function(self, owner) self.owner = owner end,
        IsOwned = function(self, owner) return self.owner == owner end,
        SetText = function(self, value) self.text = value end,
        Show = function(self) self.shown = true end,
        Hide = function(self) self.shown = false end,
    }
    label.truncated = true
    label:SetText(fullName)
    cell.scripts.OnEnter(cell)
    assert(GameTooltip.shown and GameTooltip.text == fullName)
    cell.scripts.OnLeave(cell)
    assert(not GameTooltip.shown)
    label.truncated = false
    refresh()
end
keyButton.scripts.OnClick()
assert(keyCategory[1] == Settings.KEYBINDINGS_CATEGORY_ID and keyCategory[2] == BINDING_HEADER_TINYUITRINKETS)
bindings["CLICK TinyUITrinketTop:LeftButton"] = "SHIFT-Q"
fire("UPDATE_BINDINGS")
assert(findText("SHIFT-Q"))

heldButton = "RightButton"
top.scripts.OnMouseDown(top, heldButton)
cursorX, cursorY = 744, 446
events.scripts.OnUpdate()
assert(TinyUIDB.trinkets.x == 202 and TinyUIDB.trinkets.y == 108)
combat = true
fire("PLAYER_REGEN_DISABLED")
local moveButton, handle = assert(findText("移动位置")), assert(findText("按住拖动"))
assert(not events.scripts.OnUpdate and not checkbox.enabled and not keyButton.enabled and not moveButton.enabled)
assert(keyButton.unavailableReason:find("脱战") and moveButton.unavailableReason:find("脱战"))
top.scripts.OnMouseDown(top, "RightButton")
assert(not events.scripts.OnUpdate)
cooldownReads, cooldownWrites = 0, 0
cooldowns[13] = { 10, 90, 1 }
fire("BAG_UPDATE_COOLDOWN")
fire("ACTIONBAR_UPDATE_COOLDOWN")
fire("SPELL_UPDATE_COOLDOWN")
textures[14] = 54321
fire("PLAYER_EQUIPMENT_CHANGED", 14)
assert(bottom.icon.texture == 54321 and not bottom.icon.desaturated)
assert(#timers == 1 and cooldownReads == 0 and cooldownWrites == 0)
flushTimers()
assert(cooldownReads == 2 and cooldownWrites == 1)
assert(top.cooldown.cooldown[1] == 10 and top.cooldown.cooldown[2] == 90)
fire("BAG_UPDATE_COOLDOWN")
fire("SPELL_UPDATE_COOLDOWN")
flushTimers()
assert(cooldownReads == 4 and cooldownWrites == 1, "unchanged cooldown should not redraw")
checkbox.checked = false
checkbox.scripts.OnClick(checkbox)
assert(bar.shown and checkbox.checked and top.attributes.type1 == "macro")

combat = false
fire("PLAYER_REGEN_ENABLED")
closed, heldButton = false, nil
moveButton.scripts.OnClick()
assert(closed and handle.shown and handle ~= top and handle ~= bottom)
heldButton = "LeftButton"
handle.scripts.OnMouseDown(handle, heldButton)
cursorX, cursorY = 782, 480
heldButton = nil
events.scripts.OnUpdate()
assert(TinyUIDB.trinkets.x == 221 and TinyUIDB.trinkets.y == 125)
assert(not handle.shown and not events.scripts.OnUpdate)

-- A release delivered by the button saves the last pointer position and clamps to the screen.
moveButton.scripts.OnClick()
heldButton = "LeftButton"
handle.scripts.OnMouseDown(handle, heldButton)
cursorX, cursorY = 2000, 2000
handle.scripts.OnMouseUp(handle, "LeftButton")
assert(TinyUIDB.trinkets.x == 320 and TinyUIDB.trinkets.y == 382)
assert(not handle.shown and not events.scripts.OnUpdate)
heldButton = nil
checkbox.checked = false
checkbox.scripts.OnClick(checkbox)
assert(not bar.shown and not top.attributes.type1 and not bottom.attributes.type1)
local beforeHide = cooldownReads
fire("ACTIONBAR_UPDATE_COOLDOWN")
flushTimers()
assert(cooldownReads == beforeHide, "a queued refresh must stop when the bar is disabled")
checkbox.checked = true
checkbox.scripts.OnClick(checkbox)
assert(bar.shown and top.attributes.type1 == "macro")
cooldowns[13] = nil
fire("ACTIONBAR_UPDATE_COOLDOWN")
flushTimers()
assert(not top.cooldown.cooldown)
assert(findText("重置位置")).scripts.OnClick()
assert(TinyUIDB.trinkets.x == 0 and TinyUIDB.trinkets.y == 110)

local trinkets = TinyUIDB.trinkets
assert(not trinkets.mountEnabled and trinkets.mountSlot == 14)
ride(true)
assert(pickupCalls == 0 and equipment[14] == lower, "automatic equip is opt-in")
ride(false)

local function rightClick(button)
    heldButton = "RightButton"
    button.scripts.OnMouseDown(button, heldButton)
    heldButton = nil
    button.scripts.OnMouseUp(button, "RightButton")
end

local function chooseTrinket(button, name)
    rightClick(button)
    for _, option in ipairs(menuButtons) do
        if option.text:find(name, 1, true) and not option.text:find("取消待换") then
            option.choose()
            return
        end
    end
    error("missing trinket " .. name)
end

local lockedTrinket = { id = manual.id, link = manual.link, locked = true }
bags[0][2], bags[0][3], bags[0][4] = originalGloves, lockedTrinket, manual
cursorX, cursorY = 720, 420
heldButton = "RightButton"
top.scripts.OnMouseDown(top, heldButton)
cursorX = 724
events.scripts.OnUpdate()
assert(trinkets.x == 0 and not menuOwner, "pointer jitter should neither move the bar nor open the menu on press")
heldButton = nil
top.scripts.OnMouseUp(top, "RightButton")
assert(menuOwner == top and menuTitles[1] == "更换上方饰品" and #menuButtons == 2)
assert(menuAnchor[1] == "BOTTOM" and menuAnchor[3] == "TOP" and menuAnchor[5] == 4)
assert(menuButtons[2].text:find("Hourglass of the Unraveller", 1, true))
local tooltipLink
menuButtons[2].tooltip({ SetHyperlink = function(_, link) tooltipLink = link end, AddLine = function() end })
assert(tooltipLink == manual.link)
menuButtons[2].choose()
flushTimers()
assert(equipment[13] == manual and equipment[14] == lower and bags[0][4] == upper and not cursorItem)

rightClick(bottom)
assert(menuOwner == bottom and menuTitles[1] == "更换下方饰品" and #menuButtons == 2)
assert(menuAnchor[1] == "BOTTOM" and menuAnchor[3] == "TOP")
menuButtons[1].choose()
flushTimers()
assert(equipment[13] == manual and equipment[14] == carrot and bags[0][1] == lower and not cursorItem)

rightClick(bottom)
bags[0][1] = originalBoots
local beforeInvalidChoice = pickupCalls
menuButtons[1].choose()
assert(lastError:find("已移动") and pickupCalls == beforeInvalidChoice)

rightClick(bottom)
local choice = menuButtons[1]
setCombat(true)
rightClick(top)
assert(menuOwner == top and menuTitles[1] == "脱战后更换上方饰品")
choice.choose()
assert(bottom.queued.text == "待换" and pickupCalls == beforeInvalidChoice)
rightClick(bottom)
assert(menuButtons[1].text:find("取消待换"))
menuButtons[1].choose()
assert(bottom.queued.text == "")
setCombat(false)
assert(equipment[14] == carrot, "a cancelled choice must not happen on leaving combat")

equipment[14] = nil
rightClick(bottom)
menuButtons[1].choose()
flushTimers()
assert(equipment[14] == upper and bags[0][4] == nil and not cursorItem)

bags[0] = { originalGloves, lockedTrinket }
rightClick(top)
assert(#menuButtons == 0 and menuTitles[2] == "背包里没有可换的饰品")
local lastMenu = menuButtons
heldButton = "RightButton"
top.scripts.OnMouseDown(top, heldButton)
cursorX = 744
events.scripts.OnUpdate()
cursorX = 724
heldButton = nil
top.scripts.OnMouseUp(top, "RightButton")
assert(menuButtons == lastMenu and trinkets.x == 0, "a drag can end at its starting point without opening a menu")

local positionButton = assert(findText("上方"))
for _, placement in ipairs({
    { "下方", "below", "TOP", "BOTTOM", 0, -4 },
    { "左侧", "left", "RIGHT", "LEFT", -4, 0 },
    { "右侧", "right", "LEFT", "RIGHT", 4, 0 },
}) do
    positionButton.scripts.OnClick(positionButton)
    assert(menuOptions[positionButton.text].selected())
    menuOptions[placement[1]].choose()
    assert(positionButton.text == placement[1] and trinkets.menuPosition == placement[2])
    rightClick(bottom)
    assert(menuOwner == bottom and menuAnchor[2] == bottom)
    assert(menuAnchor[1] == placement[3] and menuAnchor[3] == placement[4])
    assert(menuAnchor[4] == placement[5] and menuAnchor[5] == placement[6])
end
bags[0], equipment[13], equipment[14] = { carrot }, upper, lower

do
    local lock = assert(findText("锁定位置")).parent
    local vertical = assert(findText("竖向排列")).parent
    local size
    for _, control in ipairs(frames) do
        if control.kind == "Slider" and control:IsVisible() then size = control end
    end
    assert(size.value == 38 and bar.width == 80 and bar.height == 38)
    local preview
    for _, frame in ipairs(frames) do
        if frame.kind == "Texture" and frame.texture == 12345 and frame ~= top.icon then preview = frame end
    end
    assert(preview and preview.width == 38 and preview.anchor[4] == 69)
    size:SetValue(52)
    vertical.checked = true
    vertical.scripts.OnClick(vertical)
    assert(bar.width == 52 and bar.height == 108 and bottom.anchor[1] == "TOP" and bottom.anchor[5] == -56)
    assert(preview.width == 52 and preview.anchor[4] == 90 and preview.anchor[5] == -54,
        "the settings preview follows trinket size and orientation")
    lock.checked = true
    lock.scripts.OnClick(lock)
    assert(not moveButton.enabled and not findText("重置位置").enabled)
    assert(moveButton.unavailableReason:find("锁定位置"))
    heldButton = "RightButton"
    top.scripts.OnMouseDown(top, heldButton)
    assert(not events.scripts.OnUpdate)
    heldButton = nil
    top.scripts.OnMouseUp(top, "RightButton")
    assert(menuOwner == top, "locking the bar must not disable the menu")
    lock.checked = false
    lock.scripts.OnClick(lock)
    vertical.checked = false
    vertical.scripts.OnClick(vertical)
    size:SetValue(38)
    assert(bar.width == 80 and bar.height == 38 and moveButton.enabled)
end

do
    bags[0] = { manual, carrot }
    bagCooldowns[1] = { 80, 45, 1 }
    rightClick(top)
    assert(menuButtons[1].text:find("Carrot") and menuButtons[2].text:find("25 秒"))
    local hiddenValue = {}
    issecretvalue = function(value) return value == hiddenValue end
    bagCooldowns[1] = { hiddenValue, hiddenValue, hiddenValue }
    rightClick(top)
    assert(menuButtons[2].text:find("冷却未知"))
    bagCooldowns = {}
    issecretvalue = nil
    local calls = pickupCalls
    shiftDown = true
    menuButtons[2].choose()
    shiftDown = false
    bags[0] = { carrot, manual }
    rightClick(top)
    assert(menuButtons[1].text:find("★") and menuButtons[1].text:find("Hourglass"))
    shiftDown = true
    menuButtons[1].choose()
    shiftDown = false
    assert(pickupCalls == calls and not trinkets.favorites[manual.id])

    setCombat(true)
    chooseTrinket(top, "Carrot")
    chooseTrinket(top, "Hourglass")
    chooseTrinket(bottom, "Carrot")
    assert(pickupCalls == calls and top.queued.text == "待换" and bottom.queued.text == "待换")
    assert(top.attributes.macrotext1 == "/use 13" and bottom.attributes.macrotext1 == "/use 14")
    bags[0] = { manual, carrot }
    cursorKind = "spell"
    setCombat(false)
    assert(pickupCalls == calls and cursorKind == "spell", "do not clear a busy cursor on leaving combat")
    cursorKind = nil
    fire("CURSOR_CHANGED")
    flushTimers()
    assert(equipment[13] == manual and equipment[14] == carrot and not cursorItem)
    assert(top.queued.text == "" and bottom.queued.text == "")

    setCombat(true)
    chooseTrinket(top, "Hand of Justice")
    upper.locked = true
    setCombat(false)
    assert(equipment[13] == manual and top.queued.text == "待换")
    upper.locked = false
    fire("ITEM_LOCK_CHANGED")
    flushTimers()
    assert(equipment[13] == upper and top.queued.text == "")

    setCombat(true)
    chooseTrinket(top, "Hourglass")
    chooseTrinket(bottom, "Hourglass")
    assert(top.queued.text == "" and bottom.queued.text == "待换")
    bags[0][1] = nil
    lastError = nil
    setCombat(false)
    assert(equipment[14] == carrot and lastError:find("找不到") and bottom.queued.text == "")
    lastError = nil
    rejectEquipment = true
    chooseTrinket(bottom, "Blackhand")
    flushTimers()
    assert(equipment[14] == carrot and not cursorItem and lastError:find("未确认"))
    rejectEquipment = false
    bags[0], equipment[13], equipment[14] = { carrot }, upper, lower

    bags[0][2] = manual
    setCombat(true)
    chooseTrinket(top, "Hourglass")
    chooseTrinket(bottom, "Carrot")
    delayEquipmentUpdate = 13
    combat = false
    fire("PLAYER_REGEN_ENABLED")
    table.remove(timers, 1)()
    assert(applyEquipmentUpdate and equipment[13] == upper and equipment[14] == lower)
    assert(bottom.queued.text == "待换", "the second pickup must wait for the first to finish")
    delayEquipmentUpdate = false
    applyEquipmentUpdate()
    flushTimers()
    assert(equipment[13] == manual and equipment[14] == carrot and bottom.queued.text == "")
    bags[0], equipment[13], equipment[14] = { carrot }, upper, lower
end

mountTab.scripts.OnClick(mountTab)
assert(not keyButton:IsVisible() and findText("恢复原装备"):IsVisible() and not findText("游泳时"):IsVisible())
local mountCheckbox = assert(findText("上马换胡萝卜")).parent
assert(mountCheckbox.kind == "CheckButton" and not mountCheckbox.checked)
mountCheckbox.checked = true
mountCheckbox.scripts.OnClick(mountCheckbox)
assert(trinkets.mountEnabled)
ride(true)
assert(equipment[13] == upper and equipment[14] == carrot and bags[0][1] == lower)
ride(false)
assert(equipment[13] == upper and equipment[14] == lower and bags[0][1] == carrot and not cursorItem)

local function chooseSlot(current, next)
    local button = assert(findText(current, "Button"))
    assert(button.kind == "Button" and button.enabled)
    button.scripts.OnClick(button)
    assert(menuOptions[current].selected() and not menuOptions[next].selected())
    menuOptions[next].choose()
end

chooseSlot("下方饰品", "上方饰品")
assert(trinkets.mountSlot == 13)
do
    local restore = assert(findText("恢复原装备"))
    ride(true)
    assert(restore.enabled and findText("装备11815") and findText("装备11122"))
    restore.scripts.OnClick()
    flushTimers()
    assert(equipment[13] == upper and not restore.enabled)
    fire("BAG_UPDATE_DELAYED")
    flushTimers()
    assert(equipment[13] == upper, "manual restore must last for the rest of the ride")
    ride(false)

    ride(true)
    bags[0][2] = manual
    setCombat(true)
    assert(not restore.enabled and restore.unavailableReason:find("脱战"))
    chooseTrinket(top, "Hourglass")
    ride(false)
    setCombat(false)
    assert(equipment[13] == manual and not trinkets.mountSwaps[character], "queued selection beats dismount")
    bags[0], equipment[13] = { carrot }, upper

    local rune = { id = 19120, link = "|Hitem:19120::::::::56:1485::11:::::::|h[卫兵队长符文]|h" }
    equipment[13] = rune
    ride(true)
    rune.link = "|Hitem:19120::::::::57:1485::11:::::::|h[卫兵队长符文]|h"
    ride(false)
    assert(equipment[13] == rune and bags[0][1] == carrot, "the viewer level must not break restoration")

    upper.guid = "item-A"
    local other = { id = upper.id, link = upper.link, guid = "item-B" }
    equipment[13], bags[0] = upper, { other, carrot }
    ride(true)
    ride(false)
    assert(equipment[13] == upper and bags[0][1] == other, "restore the exact copy, not just the same item ID")
    upper.guid = nil
    bags[0] = { carrot }

    delayEquipmentUpdate, mounted = true, true
    fire("PLAYER_MOUNT_DISPLAY_CHANGED")
    table.remove(timers, 1)()
    assert(applyEquipmentUpdate and equipment[13] == upper)
    ride(false)
    assert(trinkets.mountSwaps[character].mountEnabled.original == "item:11815",
        "a timeout cannot discard the original item while the request is in flight")
    delayEquipmentUpdate = false
    applyEquipmentUpdate()
    flushTimers()
    assert(equipment[13] == upper and bags[0][1] == carrot and not trinkets.mountSwaps[character])

    ride(true)
    bags[0] = {}
    lastError = nil
    ride(false)
    assert(lastError:find("找不到") and trinkets.mountSwaps[character] and restore.enabled)
    settings:Hide()
    bagReads = 0
    for _ = 1, 10 do
        fire("CURSOR_CHANGED")
        fire("ITEM_LOCK_CHANGED")
        flushTimers()
    end
    assert(bagReads == 0, "unrelated cursor events should not rescan missing equipment")
    bags[0][1] = upper
    fire("BAG_UPDATE_DELAYED")
    flushTimers()
    assert(equipment[13] == upper and not trinkets.mountSwaps[character])
    settings:Show()
end
setCombat(true)
local beforeRide = pickupCalls
ride(true)
assert(equipment[13] == upper and pickupCalls == beforeRide)
setCombat(false)
assert(equipment[13] == carrot and equipment[14] == lower)

setCombat(true)
local beforeDismount = pickupCalls
ride(false)
assert(equipment[13] == carrot and pickupCalls == beforeDismount)
setCombat(false)
assert(equipment[13] == upper and equipment[14] == lower)

setCombat(true)
local beforeRideInCombat = pickupCalls
ride(true)
ride(false)
setCombat(false)
assert(pickupCalls == beforeRideInCombat, "a ride completed in combat needs no swap")
assert(equipment[13] == upper and equipment[14] == lower)

delayEquipmentUpdate, mounted = true, true
fire("PLAYER_MOUNT_DISPLAY_CHANGED")
table.remove(timers, 1)()
assert(equipment[13] == upper and applyEquipmentUpdate)
mounted = false
fire("PLAYER_MOUNT_DISPLAY_CHANGED")
delayEquipmentUpdate = false
applyEquipmentUpdate()
flushTimers()
assert(equipment[13] == upper and bags[0][1] == carrot,
    "dismount while equipping must restore as soon as the delayed equipment update arrives")

setCombat(true)
ride(true)
equipment[13] = manual
fire("PLAYER_EQUIPMENT_CHANGED", 13, true)
setCombat(false)
assert(equipment[13] == manual, "a manual change before the deferred swap must be preserved")
ride(false)
equipment[13] = upper

ride(true)
assert(equipment[13] == carrot)
equipment[14] = manual
fire("PLAYER_EQUIPMENT_CHANGED", 14, true)
flushTimers()
ride(false)
assert(equipment[13] == upper and equipment[14] == manual, "changing the other slot leaves restoration intact")
equipment[14] = lower

ride(true)
assert(equipment[13] == carrot)
bags[0][2] = manual
rightClick(top)
assert(#menuButtons == 2)
menuButtons[2].choose()
flushTimers()
assert(equipment[13] == manual and bags[0][2] == carrot)
local afterManual = pickupCalls
ride(true)
setCombat(true)
setCombat(false)
ride(false)
assert(equipment[13] == manual and pickupCalls == afterManual, "manual replacement wins for the rest of the ride")
ride(true)
assert(equipment[13] == carrot)
ride(false)
assert(equipment[13] == manual, "a later ride saves and restores the new trinket")

taxi = true
ride(true)
assert(equipment[13] == manual, "a taxi does not use the mount item")
ride(false)
taxi = false

cursorKind = "spell"
ride(true)
assert(equipment[13] == manual and cursorKind == "spell", "a held cursor action is left in place")
ride(false)
cursorKind = nil

equipment[13] = nil
ride(true)
assert(equipment[13] == carrot)
ride(false)
assert(equipment[13] == nil and not cursorItem, "an originally empty slot is restored to empty")

mountCheckbox.checked = false
mountCheckbox.scripts.OnClick(mountCheckbox)
assert(not trinkets.mountEnabled)
local afterDisable = pickupCalls
ride(true)
ride(false)
assert(equipment[13] == nil and pickupCalls == afterDisable)

local glovesCheckbox = assert(findText("上马换骑乘手套")).parent
local bootsCheckbox = assert(findText("上马换马刺靴")).parent
assert(glovesCheckbox.kind == "CheckButton" and glovesCheckbox.enabled and not glovesCheckbox.checked)
assert(bootsCheckbox.kind == "CheckButton" and bootsCheckbox.enabled and not bootsCheckbox.checked)
assert(not trinkets.mountGloves and not trinkets.mountBoots)

equipment[10], equipment[8] = originalGloves, originalBoots
bags[0] = { carrot }
glovesCheckbox.checked = true
glovesCheckbox.scripts.OnClick(glovesCheckbox)
assert(trinkets.mountGloves and not trinkets.mountBoots and not trinkets.mountEnabled)
ride(true)
assert(pickupCalls == afterDisable and equipment[10] == originalGloves and equipment[8] == originalBoots,
    "the preference is saved even if the riding gloves are missing")
ride(false)

bags[0][2], bags[0][3], bags[0][4] = otherGloves, ridingGloves, spurBoots
ride(true)
assert(equipment[10] == ridingGloves and equipment[8] == originalBoots and equipment[13] == nil,
    "only enabled slots swap, and gloves are selected by their riding enchant")
ride(false)
assert(equipment[10] == originalGloves and bags[0][2] == otherGloves and bags[0][3] == ridingGloves,
    "restoration uses the original item link even when another copy of the item is earlier in the bag")

bags[0][4] = nil
bootsCheckbox.checked = true
bootsCheckbox.scripts.OnClick(bootsCheckbox)
assert(trinkets.mountBoots and trinkets.mountGloves and not trinkets.mountEnabled)
ride(true)
assert(equipment[10] == ridingGloves and equipment[8] == originalBoots,
    "a missing item only prevents the swap for its own slot")
ride(false)

bags[0][4] = spurBoots
mountCheckbox.checked = true
mountCheckbox.scripts.OnClick(mountCheckbox)
setCombat(true)
local beforeGearRide = pickupCalls
ride(true)
assert(pickupCalls == beforeGearRide and equipment[10] == originalGloves and equipment[8] == originalBoots)
setCombat(false)
assert(equipment[10] == ridingGloves and equipment[8] == spurBoots and equipment[13] == carrot)

setCombat(true)
local beforeGearDismount = pickupCalls
ride(false)
assert(pickupCalls == beforeGearDismount and equipment[10] == ridingGloves and equipment[8] == spurBoots)
setCombat(false)
assert(equipment[10] == originalGloves and equipment[8] == originalBoots and equipment[13] == nil)

ride(true)
equipment[10], bags[0][2] = otherGloves, ridingGloves
fire("PLAYER_EQUIPMENT_CHANGED", 10, true)
flushTimers()
ride(true)
assert(equipment[10] == otherGloves and equipment[8] == spurBoots)
ride(false)
assert(equipment[10] == otherGloves and equipment[8] == originalBoots and equipment[13] == nil,
    "a manual replacement wins in its slot while the other slots restore")

delayEquipmentUpdate, applyEquipmentUpdate, mounted = 10, nil, true
fire("PLAYER_MOUNT_DISPLAY_CHANGED")
while #timers > 0 and not applyEquipmentUpdate do table.remove(timers, 1)() end
assert(equipment[10] == otherGloves and applyEquipmentUpdate)
mounted = false
fire("PLAYER_MOUNT_DISPLAY_CHANGED")
delayEquipmentUpdate = false
applyEquipmentUpdate()
flushTimers()
assert(equipment[10] == otherGloves and equipment[8] == originalBoots and equipment[13] == nil and not cursorItem,
    "dismount restores all slots when the riding gloves finish equipping asynchronously")

mountCheckbox.checked = false
mountCheckbox.scripts.OnClick(mountCheckbox)
glovesCheckbox.checked = false
glovesCheckbox.scripts.OnClick(glovesCheckbox)
ride(true)
assert(equipment[10] == otherGloves and equipment[8] == spurBoots and equipment[13] == nil)
ride(false)
assert(equipment[8] == originalBoots and not cursorItem)
bootsCheckbox.checked = false
bootsCheckbox.scripts.OnClick(bootsCheckbox)

do
    local savedBag, savedUpper, savedLower = bags[0], equipment[13], equipment[14]
    local cheetah, pack = 5118, 13159
    local function aura(id, unit)
        auras = id and { [id] = { spellId = id } } or {}
        fire("UNIT_AURA", unit or "player")
        flushTimers()
    end
    local function poll(count)
        for _ = 1, count do
            now = now + 0.5
            for index = 1, #tickers do
                local ticker = tickers[index]
                if not ticker.cancelled then ticker.callback(ticker) end
            end
            flushTimers()
        end
    end
    local function setChecked(control, value)
        control.checked = value
        control.scripts.OnClick(control)
        flushTimers()
    end

    postalTab.scripts.OnClick(postalTab)
    assert(not keyButton:IsVisible() and not findText("恢复原装备"):IsVisible() and findText("游泳时"):IsVisible())
    local swimOption = assert(findText("游泳时")).parent
    local cheetahOption = assert(findText("猎豹守护")).parent
    local packOption = assert(findText("豹群守护")).parent
    assert(trinkets.postalSwim and trinkets.postalCheetah and trinkets.postalPack)
    assert(swimOption.checked and cheetahOption.checked and packOption.checked)

    assert(#tickers == 0, "do not poll before the buckle is acquired")
    bags[0], equipment[13], equipment[14] = { carrot, postal, manual }, upper, lower
    fire("BAG_UPDATE_DELAYED")
    flushTimers()
    assert(#tickers == 1 and events.events.UNIT_AURA == "player")

    swimming = true
    poll(2)
    assert(equipment[13] == upper, "brief water contact must not change trinkets")
    poll(1)
    assert(equipment[13] == postal and equipment[14] == lower, "three swim samples use the preferred passive slot")
    swimming = false
    poll(5)
    assert(equipment[13] == postal, "keep the buckle during short interruptions in swimming")
    poll(1)
    assert(equipment[13] == upper, "six dry samples restore the previous trinket")

    setChecked(swimOption, false)
    assert(tickers[1].cancelled)
    swimming = true
    poll(3)
    assert(not trinkets.postalSwim and equipment[13] == upper, "the swimming preference can be disabled")
    swimming = false
    poll(6)
    setChecked(swimOption, true)

    setChecked(cheetahOption, false)
    aura(cheetah)
    assert(not trinkets.postalCheetah and equipment[13] == upper)
    aura(nil)
    setChecked(cheetahOption, true)
    aura(cheetah, "party1")
    assert(equipment[13] == upper, "another unit's aura event must not drive a swap")
    aura(cheetah)
    assert(equipment[13] == postal)
    local calls = pickupCalls
    aura(pack)
    assert(equipment[13] == postal and pickupCalls == calls, "changing aspects must not cycle the equipment")
    setChecked(packOption, false)
    assert(not trinkets.postalPack and equipment[13] == upper)
    aura(nil)
    setChecked(packOption, true)

    setCombat(true)
    aura(cheetah)
    assert(equipment[13] == upper and not swimOption.enabled and not cheetahOption.enabled and not packOption.enabled)
    aura(nil)
    setCombat(false)
    assert(equipment[13] == upper, "leaving combat reevaluates a vanished aspect")
    setCombat(true)
    aura(pack)
    setCombat(false)
    assert(equipment[13] == postal, "a still-active aspect applies after combat")
    aura(nil)

    equipment[14] = nil
    aura(cheetah)
    assert(equipment[13] == upper and equipment[14] == postal, "an empty slot wins over the preferred slot")
    aura(nil)
    assert(equipment[14] == nil, "restoring an empty slot leaves it empty")
    equipment[14] = lower
    onUse[upper.id] = true
    aura(cheetah)
    assert(equipment[13] == upper and equipment[14] == postal, "preserve a preferred-slot on-use trinket")
    aura(nil)
    onUse[lower.id] = true
    aura(cheetah)
    assert(equipment[13] == upper and equipment[14] == lower, "preserve both on-use trinkets")
    assert(findText("两个槽位都是主动饰品，本次保留原装备。"))
    aura(nil)
    onUse[upper.id], onUse[lower.id] = nil, nil

    casting = "cast"
    aura(pack)
    assert(equipment[13] == upper)
    casting, channeling = nil, "channel"
    fire("UNIT_SPELLCAST_STOP", "player")
    flushTimers()
    assert(equipment[13] == upper)
    channeling = nil
    fire("UNIT_SPELLCAST_CHANNEL_STOP", "player")
    flushTimers()
    assert(equipment[13] == postal)
    dead = true
    aura(nil)
    assert(equipment[13] == postal)
    dead = false
    fire("PLAYER_UNGHOST")
    flushTimers()
    assert(equipment[13] == upper, "a delayed restore resumes after resurrection")

    setCombat(true)
    aura(cheetah)
    chooseTrinket(top, "Hourglass")
    setCombat(false)
    assert(equipment[13] == manual and equipment[14] == lower, "a queued choice wins over an aspect")
    aura(nil)
    bags[0], equipment[13] = { carrot, postal, manual }, upper

    aura(cheetah)
    chooseTrinket(top, "Hourglass")
    flushTimers()
    aura(cheetah)
    assert(equipment[13] == manual and equipment[14] == lower, "keep a manual replacement during the active aspect")
    aura(nil)
    assert(equipment[13] == manual, "ending the aspect must not overwrite the manual replacement")
    bags[0], equipment[13] = { carrot, postal, manual }, upper

    setChecked(mountCheckbox, true)
    do
        local passive = { id = 90001, link = "|Hitem:90001|h[Compass]|h" }
        inventoryTypes[passive.id] = "INVTYPE_TRINKET"
        bags[0] = { carrot, postal, passive }
        ride(true)
        assert(equipment[13] == carrot)
        chooseTrinket(top, "Compass")
        flushTimers()
        assert(equipment[13] == passive)
        swimming = true
        poll(3)
        assert(equipment[13] == passive and equipment[14] == postal,
            "swimming on the same ride must use the other passive slot after a manual replacement")
        swimming = false
        poll(6)
        assert(equipment[13] == passive and equipment[14] == lower,
            "leaving the water must restore only the buckle slot and keep the manual selection")
        onUse[lower.id] = true
        swimming = true
        poll(3)
        assert(equipment[13] == passive and equipment[14] == lower,
            "skip the buckle when the only unprotected slot has an on-use item")
        swimming = false
        poll(6)
        onUse[lower.id] = nil
        ride(false)
        assert(not trinkets.mountSwaps[character])
        ride(true)
        assert(equipment[13] == carrot and equipment[14] == lower)
        ride(false)
        assert(equipment[13] == passive, "the next ride must restore the item chosen manually")
        ride(true)
        chooseTrinket(top, "Compass")
        flushTimers()
        setCombat(true)
        ride(false)
        ride(true)
        setCombat(false)
        assert(equipment[13] == carrot, "a new ride in combat clears the previous ride's slot protection")
        ride(false)
        assert(equipment[13] == passive)
        bags[0], equipment[13] = { carrot, postal, manual }, upper
    end
    aura(cheetah)
    ride(true)
    assert(equipment[13] == carrot, "ordinary riding takes precedence over an aspect")
    ride(false)
    assert(equipment[13] == postal, "dismount reapplies the still-active aspect")
    ride(true)
    swimming = true
    poll(3)
    assert(equipment[13] == postal, "stable swimming takes precedence over the riding trinket")
    swimming = false
    poll(6)
    assert(equipment[13] == carrot)
    ride(false)
    aura(nil)
    assert(equipment[13] == upper and not cursorItem, "ending all movement conditions restores the original trinket")

    onUse[upper.id] = true
    ride(true)
    assert(equipment[13] == carrot)
    swimming = true
    poll(3)
    assert(equipment[13] == upper and equipment[14] == postal,
        "return the active trinket under the carrot before equipping the buckle in the other slot")
    swimming = false
    poll(6)
    assert(equipment[13] == carrot and equipment[14] == lower)
    ride(false)
    assert(equipment[13] == upper and equipment[14] == lower and not trinkets.mountSwaps[character])
    onUse[upper.id] = nil

    aura(cheetah)
    ride(true)
    delayEquipmentUpdate, mounted = true, false
    fire("PLAYER_MOUNT_DISPLAY_CHANGED")
    table.remove(timers, 1)()
    assert(equipment[13] == carrot and applyEquipmentUpdate)
    aura(nil)
    delayEquipmentUpdate = false
    applyEquipmentUpdate()
    flushTimers()
    assert(equipment[13] == upper and not trinkets.mountSwaps[character],
        "a late buckle after dismount must still restore the original, not the carrot")
    setChecked(mountCheckbox, false)

    bags[0], equipment[13], equipment[14] = savedBag, savedUpper, savedLower
    fire("BAG_UPDATE_DELAYED")
    flushTimers()
    assert(tickers[#tickers].cancelled and not events.events.UNIT_AURA, "stop tracking when the buckle leaves the bags")

    local savedPage = page
    playerClass = "MAGE"
    TinyUIDB.trinkets = { postalSwim = false }
    assert(loadfile("Trinkets.lua"))("TinyUI")
    local guestEvents = frames[#frames]
    guestEvents.scripts.OnEvent(guestEvents, "ADDON_LOADED", "TinyUI")
    local guestSettings = CreateFrame("Frame")
    page(guestSettings)()
    local function hasLabel(frame, label)
        if frame.text == label and frame:IsVisible() then return true end
        for _, child in ipairs(frame.children) do
            if hasLabel(child, label) then return true end
        end
        return false
    end
    for _, control in ipairs(guestSettings.children) do
        if control.kind == "Button" and control.text == "海加尔扣环" then control.scripts.OnClick(control) end
    end
    assert(hasLabel(guestSettings, "游泳时") and not hasLabel(guestSettings, "猎豹守护")
        and not hasLabel(guestSettings, "豹群守护"), "non-hunters only see the swimming preference")
    assert(TinyUIDB.trinkets.postalSwim == false, "the saved disabled preference survives reload")
    barTab.scripts.OnClick(barTab)
    assert(keyButton:IsVisible() and not findText("恢复原装备"):IsVisible() and not findText("游泳时"):IsVisible())
    guestEvents.events = {}
    TinyUIDB.trinkets, page, playerClass = trinkets, savedPage, "HUNTER"
end

local function loadedPosition(saved)
    TinyUIDB.trinkets = saved
    assert(loadfile("Trinkets.lua"))("TinyUI")
    local newEvents = frames[#frames]
    newEvents.scripts.OnEvent(newEvents, "ADDON_LOADED", "TinyUI")
    return TinyUIDB.trinkets, newEvents
end
local default = loadedPosition(nil)
assert(default.x == 0 and default.y == 110 and default.menuPosition == "above")
local migrated = loadedPosition({ x = 270, y = 110 })
assert(migrated.x == 0 and migrated.y == 110 and migrated.positionVersion == 1)
local preserved = loadedPosition({ x = 270, y = 110, positionVersion = 1 })
assert(preserved.x == 270 and preserved.y == 110)
local custom = loadedPosition({ x = -128, y = 230, enabled = false, menuPosition = trinkets.menuPosition })
assert(custom.x == -128 and custom.y == 230 and not custom.enabled and custom.menuPosition == "right")
local configured = loadedPosition({ vertical = true, locked = true, iconSize = 52, favorites = { [manual.id] = true } })
assert(configured.vertical and configured.locked and configured.iconSize == 52 and configured.favorites[manual.id])
assert(loadedPosition({ iconSize = -1 }).iconSize == 24 and loadedPosition({ iconSize = 99 }).iconSize == 64)
assert(loadedPosition({ menuPosition = "diagonal" }).menuPosition == "above")

local function enterWorld(frame)
    frame.scripts.OnEvent(frame, "PLAYER_ENTERING_WORLD")
    flushTimers()
end

local savedRide, rideEvents = loadedPosition({
    mountEnabled = true, mountSlot = 14, mountGloves = true, mountBoots = true,
})
enterWorld(rideEvents)
ride(true)
assert(equipment[14] == carrot and equipment[10] == ridingGloves and equipment[8] == spurBoots)
rideEvents.events = {}
mounted = false
local reloaded, reloadEvents = loadedPosition(savedRide)
enterWorld(reloadEvents)
assert(reloaded.mountEnabled and reloaded.mountSlot == 14 and reloaded.mountGloves and reloaded.mountBoots)
assert(equipment[14] == lower and equipment[10] == otherGloves and equipment[8] == originalBoots,
    "logging in off the mount restores all active swaps")
reloadEvents.events = {}

equipment[14], bags[0][1] = carrot, lower
local _, legacyRestore = loadedPosition({
    mountEnabled = true, mountSlot = 14,
    mountSwaps = { [character] = { slot = 14, original = lower.link } },
})
enterWorld(legacyRestore)
assert(equipment[14] == lower and bags[0][1] == carrot,
    "logging in restores the trinket from an older saved swap")
legacyRestore.events = {}

mounted = true
local _, legacyOverride = loadedPosition({
    mountEnabled = true, mountSlot = 14,
    mountSwaps = { [character] = { overridden = true } },
})
enterWorld(legacyOverride)
assert(equipment[14] == lower, "an older saved manual override is honored until dismount")
ride(false)
ride(true)
assert(equipment[14] == carrot)
ride(false)
assert(equipment[14] == lower)

legacyOverride.events = {}
equipment[13], bags[0], swimming = postal, { upper }, true
local savedSwim, swimEvents = loadedPosition({
    mountSwaps = { [character] = { mountEnabled = { slot = 13, original = "item:11815", equipped = postal.id } } },
})
local pickupsBeforeReload = pickupCalls
enterWorld(swimEvents)
assert(equipment[13] == postal and pickupCalls == pickupsBeforeReload, "do not unequip during a swimming reload")
swimming = false
for _ = 1, 6 do
    local timer = tickers[#tickers]
    timer.callback(timer)
    flushTimers()
end
assert(equipment[13] == upper and not savedSwim.mountSwaps[character], "restore after leaving the water across reload")

print("PASS TinyUI trinkets: combat queue, favorites, cooldowns, layout, bindings, mount recovery, postal buckle and migration")
