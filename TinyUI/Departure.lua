local addonName = ...
local db, inWorld, visit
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

local function readBags()
    local slots, freeSlots = {}, 0
    for bag = 0, bagCount do
        local size = C_Container.GetContainerNumSlots(bag) or 0
        if size == 0 then
            if bag == 0 then return nil end
            local equippedSlot = C_Container.ContainerIDToInventoryID(bag)
            if equippedSlot and GetInventoryItemID("player", equippedSlot) then return nil end
        end
        slots[bag] = size
        if size > 0 and freeSlots then
            local free, family = C_Container.GetContainerNumFreeSlots(bag)
            if free == nil or family == nil then
                freeSlots = nil
            elseif family == 0 then
                freeSlots = freeSlots + free
            end
        end
    end
    return slots, freeSlots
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

local function usableAmmoCount(kind, slots)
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
        for slot = 1, slots[bag] do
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

-- An absent result is pending. False marks a completed check with no shortage.
local function shortages(results)
    if db.durability == 0 then
        results.durability = false
    elseif results.durability == nil then
        local lowest = lowestDurability()
        results.durability = lowest and lowest < db.durability
            and string.format("最低装备耐久 %d%%", math.floor(lowest)) or false
    end
    if db.space == 0 then results.space = false end
    if db.ammo == 0 or not hunter() then results.ammo = false end

    if results.space == nil or results.ammo == nil then
        local slots, free = readBags()
        if results.space == nil and free then
            results.space = free <= db.space and string.format("普通背包仅余 %d 格", free) or false
        end
        if results.ammo == nil and slots then
            local kind, weaponPending = ammoType()
            if kind then
                local count, waiting = usableAmmoCount(kind, slots)
                if count and count >= db.ammo then
                    results.ammo = false
                elseif not waiting then
                    results.ammo = string.format(ammoDescription[kind], count)
                end
            elseif not weaponPending then
                results.ammo = false
            end
        end
    end

    local issues = {}
    for _, field in ipairs(thresholds) do
        if results[field.key] then issues[#issues + 1] = results[field.key] end
    end
    return issues, results.space == nil or results.ammo == nil
end

local events = CreateFrame("Frame")
local readinessEvents = {
    BAG_UPDATE_DELAYED = true,
    GET_ITEM_INFO_RECEIVED = true,
    PLAYER_EQUIPMENT_CHANGED = true,
}
for _, event in ipairs({ "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD",
    "PLAYER_UPDATE_RESTING", "PLAYER_REGEN_ENABLED" }) do
    events:RegisterEvent(event)
end

local function stopWaiting(current)
    if not current or not current.waiting then return end
    current.waiting = nil
    for event in pairs(readinessEvents) do events:UnregisterEvent(event) end
end

local function endVisit()
    stopWaiting(visit)
    visit = nil
end

local function checkVisit(current)
    if current ~= visit or not inWorld then return end
    if not IsResting() then
        endVisit()
        return
    end
    if current.checked or InCombatLockdown() then return end

    local issues, pending
    if db.enabled then issues, pending = shortages(current.results) end
    if pending and not current.expired then
        if not current.retried then
            current.retried = true
            C_Timer.After(1.5, function() checkVisit(current) end)
        elseif not current.waiting then
            current.waiting = true
            for event in pairs(readinessEvents) do events:RegisterEvent(event) end
            C_Timer.After(5, function()
                if current ~= visit or not current.waiting then return end
                stopWaiting(current)
                current.expired = true
                checkVisit(current)
            end)
        end
        return
    end

    stopWaiting(current)
    current.checked = true
    if issues and #issues > 0 then
        DEFAULT_CHAT_FRAME:AddMessage("|cff63cfbaTinyUI|r 出发前清单：" .. table.concat(issues, "，"))
    end
end

local function queueCheck(delay)
    visit = visit or { results = {} }
    local current = visit
    if current.queued or current.checked then return end
    current.queued = true
    C_Timer.After(delay, function()
        current.queued = nil
        checkVisit(current)
    end)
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
        if not visit or not visit.checked then endVisit() end
    elseif event == "PLAYER_ENTERING_WORLD" then
        if not inWorld and not reloading then endVisit() end
        inWorld = true
        queueCheck(0.5)
    elseif inWorld then
        if not IsResting() then
            endVisit()
        elseif readinessEvents[event] then
            if visit and visit.waiting then queueCheck(0.1) end
        else
            queueCheck(0.5)
        end
    end
end)

TinyUI.RegisterPage("departure", "出发前清单", function(parent)
    local ui = TinyUI.UI
    local isHunter = hunter()
    ui.Header(parent, "出发前清单", "账号共享", "进入主城或旅店等休息区时，在聊天窗口提示缺项。")
    local enabled = ui.Check(parent, "启用出发前提醒", 540, 6, function(self)
        if db then db.enabled = not not self:GetChecked() end
    end)

    local preview = ui.Panel(parent, 12, 74, 680, 122)
    ui.Label(preview, "本次检查", 14, 16, nil, "section")
    local summary = ui.Label(preview, "", 14, 55, 652, "accent")
    ui.Label(preview, "按当前阈值检查，不发送聊天消息，也不占用到访提醒次数。", 14, 90, 654, "muted")
    local function inspect()
        if not db then return end
        if InCombatLockdown() then
            summary:SetText("请在脱战后再检查。")
            return
        end
        if db.durability == 0 and db.space == 0 and (not isHunter or db.ammo == 0) then
            summary:SetText("所有单项提醒均已关闭。")
            return
        end
        local issues, pending = shortages({})
        if pending then issues[#issues + 1] = "部分数据尚未就绪，请稍后重试" end
        summary:SetText(#issues > 0 and table.concat(issues, "，") or "未发现低于提醒阈值的项目。")
    end
    ui.Button(preview, "重新检查", 540, 10, 126, inspect)

    local panel = ui.Panel(parent, 12, 209, 680, isHunter and 212 or 166)
    ui.Label(panel, "提醒阈值", 14, 12, nil, "section")
    ui.Label(panel, "设为 0 可关闭单项提醒", 455, 14, 210, "muted")
    ui.Rule(panel, 14, 38, 652)
    local inputs = {}
    for index, field in ipairs(thresholds) do
        if field.key ~= "ammo" or isHunter then
            local y = 48 + (index - 1) * 46
            ui.Label(panel, field.label, 14, y + 7, 110)
            local input = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
            input:SetPoint("TOPLEFT", 143, -y)
            input:SetSize(78, 28)
            input:SetAutoFocus(false)
            input:SetNumeric(true)
            input:SetMaxLetters(#tostring(field.max))
            inputs[field.key] = input

            input:SetScript("OnTextChanged", function(self, userInput)
                if userInput then self.dirty = true end
            end)
            local function restore()
                input.dirty = nil
                input:SetText(db and tostring(db[field.key]) or "")
            end
            local function apply()
                if not input.dirty then return end
                if db then db[field.key] = thresholdValue(input:GetText(), field, db[field.key]) end
                restore()
                if parent:IsVisible() then inspect() end
            end
            input:SetScript("OnEnterPressed", function()
                apply()
                input:ClearFocus()
            end)
            input:SetScript("OnEscapePressed", function()
                restore()
                input:ClearFocus()
            end)
            input:SetScript("OnEditFocusLost", apply)
            input:SetScript("OnHide", apply)
            ui.Label(panel, field.hint, 247, y + 8, 408, "muted")
        end
    end
    ui.Label(parent, "每次到访最多提醒一次。普通背包空格不含箭袋和专业包。", 26,
        isHunter and 443 or 397, 650, "muted")

    return function()
        inspect()
        enabled:SetChecked(db and db.enabled or false)
        for key, input in pairs(inputs) do
            if not input.dirty then input:SetText(db and tostring(db[key]) or "") end
        end
    end
end)
