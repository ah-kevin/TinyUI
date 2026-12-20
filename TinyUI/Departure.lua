local addonName = ...
local db, inWorld, visit, checkQueued
local bagCount = NUM_BAG_SLOTS or 4

local thresholds = {
    { key = "durability", label = "最低装备耐久", default = 25, max = 100, hint = "低于此百分比时提醒" },
    { key = "space", label = "普通背包空格", default = 4, max = 999, hint = "剩余格数小于或等于此值时提醒" },
    { key = "ammo", label = "可用弹药", default = 400, max = 99999, hint = "低于此数量时提醒（与远程武器匹配）" },
}

local function hunter()
    local _, class = UnitClass("player")
    return class == "HUNTER"
end

local function thresholdValue(value, field, fallback)
    local number = tonumber(value)
    if not number or number ~= number or number < 0 or number > field.max then return fallback end
    return math.floor(number)
end

local function lowestDurability()
    local lowest
    for slot = 1, 18 do
        local current, maximum = GetInventoryItemDurability(slot)
        if current and maximum and maximum > 0 then
            local percent = current * 100 / maximum
            if not lowest or percent < lowest then lowest = percent end
        end
    end
    return lowest
end

local function freeBagSlots()
    local total = 0
    for bag = 0, bagCount do
        local free, family = C_Container.GetContainerNumFreeSlots(bag)
        if free and family == 0 then total = total + free end
    end
    return total
end

local arrow, bullet = 2, 3
local weaponToAmmo = { [2] = arrow, [3] = bullet, [18] = arrow }
local ammoDescription = { [arrow] = "可用箭矢仅余 %d 支", [bullet] = "可用子弹仅余 %d 发" }

local function equippedItem(slotName)
    local slot = GetInventorySlotInfo(slotName)
    return slot and GetInventoryItemID("player", slot), slot
end

local function ammoType()
    for _, slotName in ipairs({ "RangedSlot", "MainHandSlot" }) do
        local id = equippedItem(slotName)
        if id then
            local _, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(id)
            if not class then return nil, true end
            if class == 2 and weaponToAmmo[subclass] then return weaponToAmmo[subclass] end
        end
    end
end

local function usableAmmoCount(kind)
    local count, pending = 0, false
    local level = UnitLevel("player")
    if not level or level < 1 then return nil, true end
    local eligible = {}
    local function usable(id)
        if eligible[id] ~= nil then return eligible[id] end
        local _, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(id)
        if class == 6 and subclass == kind then
            local _, _, _, _, requiredLevel = C_Item.GetItemInfo(id)
            if not requiredLevel then pending = true; return false end
            eligible[id] = requiredLevel <= level
        elseif class then
            eligible[id] = false
        else
            pending = true
        end
        return eligible[id]
    end

    for bag = 0, bagCount do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemID and usable(info.itemID) then
                count = count + (info.stackCount or 0)
            end
        end
    end
    local id, slot = equippedItem("AmmoSlot")
    if id and usable(id) then
        -- The equipped count can mirror ammunition still in the bags.
        count = math.max(count, GetInventoryItemCount("player", slot) or 0)
    end
    return count, pending
end

local function shortages()
    local issues = {}
    if db.durability > 0 then
        local lowest = lowestDurability()
        if lowest and lowest < db.durability then
            issues[#issues + 1] = string.format("最低装备耐久 %d%%", math.floor(lowest))
        end
    end
    local checkAmmo = db.ammo > 0 and hunter()
    if db.space == 0 and not checkAmmo then return issues end
    if (C_Container.GetContainerNumSlots(0) or 0) == 0 then return issues, true end
    if db.space > 0 then
        local free = freeBagSlots()
        if free <= db.space then issues[#issues + 1] = string.format("普通背包仅余 %d 格", free) end
    end
    if checkAmmo then
        local kind, pending = ammoType()
        if pending then return issues, true end
        if kind then
            local count, waiting = usableAmmoCount(kind)
            if waiting and (not count or count < db.ammo) then return issues, true end
            if count and count < db.ammo then
                issues[#issues + 1] = string.format(ammoDescription[kind], count)
            end
        end
    end
    return issues
end

local function queueCheck(delay)
    if checkQueued then return end
    checkQueued = true
    C_Timer.After(delay, function()
        checkQueued = false
        if not inWorld then return end
        if not IsResting() then visit = nil; return end
        visit = visit or {}
        if visit.checked or InCombatLockdown() then return end
        if not db.enabled then visit.checked = true; return end

        local issues, pending = shortages()
        if pending and not visit.retried then
            visit.retried = true
            queueCheck(1.5)
            return
        end
        visit.checked = true
        if #issues > 0 then
            DEFAULT_CHAT_FRAME:AddMessage("|cff63cfbaTinyUI|r 出发前清单：" .. table.concat(issues, "，"))
        end
    end)
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD",
    "PLAYER_UPDATE_RESTING", "PLAYER_REGEN_ENABLED" }) do
    events:RegisterEvent(event)
end

events:SetScript("OnEvent", function(self, event, argument, reloading)
    if event == "ADDON_LOADED" then
        if argument ~= addonName then return end
        self:UnregisterEvent(event)
        TinyUIDB = TinyUIDB or {}
        db = type(TinyUIDB.departure) == "table" and TinyUIDB.departure or {}
        TinyUIDB.departure = db
        db.enabled = db.enabled ~= false
        for _, field in ipairs(thresholds) do
            db[field.key] = thresholdValue(db[field.key], field, field.default)
        end
    elseif not db then
        return
    elseif event == "PLAYER_LEAVING_WORLD" then
        inWorld = false
    elseif event == "PLAYER_ENTERING_WORLD" then
        if not inWorld and not reloading then visit = nil end
        inWorld = true
        queueCheck(0.5)
    elseif inWorld then
        if not IsResting() then
            visit = nil
        elseif not visit or not visit.checked then
            queueCheck(0.5)
        end
    end
end)

TinyUI.RegisterPage("departure", "出发前清单", function(parent)
    local isHunter = hunter()
    local function label(text, x, y, font)
        local line = parent:CreateFontString(nil, "ARTWORK", font or "GameFontHighlight")
        line:SetPoint("TOPLEFT", x, y)
        line:SetText(text)
        return line
    end

    label("出发前清单", 20, -16, "GameFontNormalLarge")
    label("进入主城、旅店等休息区时，聊天窗口只提示一次缺项。", 20, -48, "GameFontHighlightSmall")
    local enabled = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    enabled:SetPoint("TOPLEFT", 16, -72)
    local caption = enabled:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    caption:SetPoint("LEFT", enabled, "RIGHT", 2, 0)
    caption:SetText("启用出发前提醒")
    enabled:SetHitRectInsets(0, -caption:GetStringWidth() - 2, 0, 0)
    enabled:SetScript("OnClick", function(self)
        if db then db.enabled = not not self:GetChecked() end
    end)

    local inputs = {}
    for index, field in ipairs(thresholds) do
        if field.key ~= "ammo" or isHunter then
            local y = -122 - (index - 1) * 39
            label(field.label, 20, y - 6)
            local input = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
            input:SetPoint("TOPLEFT", 148, y)
            input:SetSize(72, 24)
            input:SetAutoFocus(false)
            input:SetNumeric(true)
            input:SetMaxLetters(#tostring(field.max))
            inputs[field.key] = input

            local function restore()
                input:ClearFocus()
                input:SetText(db and tostring(db[field.key]) or "")
            end
            local function apply()
                if db then db[field.key] = thresholdValue(input:GetText(), field, db[field.key]) end
                restore()
            end
            input:SetScript("OnEnterPressed", apply)
            input:SetScript("OnEscapePressed", restore)
            local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
            button:SetPoint("TOPLEFT", 232, y)
            button:SetSize(62, 24)
            button:SetText("应用")
            button:SetScript("OnClick", apply)
            label(field.hint, 307, y - 6, "GameFontHighlightSmall")
        end
    end
    label("填 0 关闭该项。普通背包空格不含箭袋和专业包。", 20, isHunter and -250 or -211, "GameFontHighlightSmall")

    return function()
        enabled:SetChecked(db and db.enabled or false)
        for key, input in pairs(inputs) do input:SetText(db and tostring(db[key]) or "") end
    end
end)
