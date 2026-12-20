local addonName = ...
local events = CreateFrame("Frame")
local slots = {
    { id = 13, name = "TinyUITrinketTop", label = "上方饰品" },
    { id = 14, name = "TinyUITrinketBottom", label = "下方饰品" },
}
local previousDefaultX, defaultX, defaultY = 270, 0, 110
local defaultIconSize, minIconSize, maxIconSize, gap = 38, 24, 64, 4
local dragThreshold = 5
local emptyIcon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket"
local defaultMenuPosition = "above"
local menuPositionOrder = { "above", "below", "left", "right" }
local menuPositions = {
    above = { label = "上方", point = "BOTTOM", relativePoint = "TOP", x = 0, y = 4 },
    below = { label = "下方", point = "TOP", relativePoint = "BOTTOM", x = 0, y = -4 },
    left = { label = "左侧", point = "RIGHT", relativePoint = "LEFT", x = -4, y = 0 },
    right = { label = "右侧", point = "LEFT", relativePoint = "RIGHT", x = 4, y = 0 },
}
local db, bar, drag, dragHandle, refreshSettings, settingsPage, openTrinketMenu
local cooldownRefreshQueued = false
local carrotId = 11122
local postalId = 260308
local isHunter = select(2, UnitClass("player")) == "HUNTER"
local postalOptions = {
    { key = "postalSwim", label = "游泳时" },
    { key = "postalCheetah", label = "猎豹守护", spell = 5118 },
    { key = "postalPack", label = "豹群守护", spell = 13159 },
}
local postal = { swimming = false, samples = 0, loading = {} }
-- Keep the v0.8 saved key for the single travel-trinket slot and its original.
local travelGear = { option = "mountEnabled", item = carrotId }
local mountGear = {
    travelGear,
    { option = "mountGloves", slot = 10, enchant = 930, inventoryType = "INVTYPE_HAND", label = "上马换骑乘手套" },
    { option = "mountBoots", slot = 8, enchant = 464, inventoryType = "INVTYPE_FEET", label = "上马换马刺靴" },
}
local equipmentRefreshQueued, pendingSwap, waitingForCursor, waitingForUnlock, waitingForReady
local queueEquipmentRefresh

BINDING_HEADER_TINYUITRINKETS = "TinyUI 饰品条"
for _, slot in ipairs(slots) do
    slot.binding = "CLICK " .. slot.name .. ":LeftButton"
    _G["BINDING_NAME_" .. slot.binding] = "使用" .. slot.label
end

local function position(x, y)
    bar:SetPoint("BOTTOM", UIParent, "BOTTOM", x, y)
end

local function stopDrag()
    drag = nil
    events:SetScript("OnUpdate", nil)
    if dragHandle then dragHandle:Hide() end
end

local function updateDrag(released)
    if InCombatLockdown() then
        stopDrag()
        return
    end
    local x, y = GetCursorPosition()
    x, y = x / drag.scale, y / drag.scale
    released = released or not IsMouseButtonDown(drag.button)
    if drag.slot and not drag.moved then
        local dx, dy = x - drag.startX, y - drag.startY
        if dx * dx + dy * dy < dragThreshold * dragThreshold then
            if released then stopDrag() end
            return false
        end
        drag.moved = true
    end
    local maxX = math.max(0, (UIParent:GetWidth() - bar:GetWidth()) / 2)
    local maxY = math.max(0, UIParent:GetHeight() - bar:GetHeight())
    db.x = math.max(-maxX, math.min(maxX, x - drag.offsetX))
    db.y = math.max(0, math.min(maxY, y - drag.offsetY))
    position(db.x, db.y)
    if released then stopDrag() end
    return true
end

local function startDrag(mouseButton, slot)
    if InCombatLockdown() or drag then return end
    local scale = UIParent:GetEffectiveScale()
    local x, y = GetCursorPosition()
    x, y = x / scale, y / scale
    drag = {
        button = mouseButton,
        scale = scale,
        slot = slot,
        startX = x,
        startY = y,
        offsetX = x - (bar:GetCenter() - UIParent:GetCenter()),
        offsetY = y - (bar:GetBottom() - UIParent:GetBottom()),
    }
    events:SetScript("OnUpdate", function() updateDrag(false) end)
end

local function releaseDrag(_, mouseButton)
    if drag and drag.button == mouseButton then
        local slot = drag.slot
        if updateDrag(true) == false then return slot end
    end
end

local function refreshCooldowns()
    for _, slot in ipairs(slots) do
        local start, duration, enabled = GetInventoryItemCooldown("player", slot.id)
        local hidden = issecretvalue and (issecretvalue(start) or issecretvalue(duration) or issecretvalue(enabled))
        if hidden or enabled ~= 1 or not start or not duration or start <= 0 or duration <= 0 then
            start, duration = 0, 0
        end
        if slot.cooldownStart ~= start or slot.cooldownDuration ~= duration then
            slot.cooldownStart, slot.cooldownDuration = start, duration
            local cooldown = slot.button.cooldown
            if duration > 0 then cooldown:SetCooldown(start, duration) else cooldown:Clear() end
        end
    end
end

local function queueCooldownRefresh()
    if cooldownRefreshQueued then return end
    cooldownRefreshQueued = true
    C_Timer.After(0, function()
        cooldownRefreshQueued = false
        if db.enabled then refreshCooldowns() end
    end)
end

local function refreshItems()
    for _, slot in ipairs(slots) do
        local icon = GetInventoryItemTexture("player", slot.id)
        slot.button.icon:SetTexture(icon or emptyIcon)
        slot.button.icon:SetDesaturated(icon == nil)
    end
    queueCooldownRefresh()
end

local function setChoice(slot, item)
    slot.choice = item
    slot.button.queued:SetText(item and "待换" or "")
end

local function applyVisibility()
    stopDrag()
    for _, slot in ipairs(slots) do
        slot.button:SetAttribute("type1", db.enabled and "macro" or nil)
        if not db.enabled then setChoice(slot, nil) end
    end
    bar:SetShown(db.enabled)
    if db.enabled then refreshItems() end
end

local function clampIconSize(size)
    return math.max(minIconSize, math.min(maxIconSize, math.floor(size + 0.5)))
end

local function layoutBar()
    local size = db.iconSize
    local span = #slots * size + (#slots - 1) * gap
    bar:SetSize(db.vertical and size or span, db.vertical and span or size)
    for index, slot in ipairs(slots) do
        local button = slot.button
        local offset = (index - 1) * (size + gap)
        button:SetSize(size, size)
        button:ClearAllPoints()
        if db.vertical then
            button:SetPoint("TOP", bar, "TOP", 0, -offset)
        else
            button:SetPoint("LEFT", bar, "LEFT", offset, 0)
        end
    end
end

local function buildBar()
    bar = CreateFrame("Frame", "TinyUITrinketBar", UIParent)
    bar:SetClampedToScreen(true)
    position(db.x, db.y)

    for _, slot in ipairs(slots) do
        local button = CreateFrame("Button", slot.name, bar, "SecureActionButtonTemplate")
        slot.button = button
        button:SetAttribute("macrotext1", "/use " .. slot.id)
        button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
        button:HookScript("OnMouseDown", function(_, mouseButton)
            if mouseButton ~= "RightButton" then return end
            slot.menuPress = InCombatLockdown() or db.locked
            if not slot.menuPress then startDrag(mouseButton, slot) end
        end)
        button:HookScript("OnMouseUp", function(self, mouseButton)
            if mouseButton ~= "RightButton" then return end
            local clickedSlot = slot.menuPress and slot or releaseDrag(self, mouseButton)
            slot.menuPress = nil
            if clickedSlot == slot and self:IsMouseOver() and db.enabled then
                openTrinketMenu(self, slot)
            end
        end)
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if GetInventoryItemTexture("player", slot.id) then
                GameTooltip:SetInventoryItem("player", slot.id)
            else
                GameTooltip:SetText(slot.label)
            end
            if slot.choice then GameTooltip:AddLine("脱战后换上 " .. slot.choice.name, 1, 0.82, 0) end
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)

        local background = button:CreateTexture(nil, "BACKGROUND")
        background:SetAllPoints()
        background:SetColorTexture(0.10, 0.11, 0.13, 1)
        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", 2, -2)
        icon:SetPoint("BOTTOMRIGHT", -2, 2)
        icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        button.icon = icon
        button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
        cooldown:SetAllPoints(icon)
        cooldown:SetHideCountdownNumbers(false)
        button.cooldown = cooldown
        button.queued = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        button.queued:SetPoint("BOTTOM", button, "BOTTOM", 0, 2)
    end

    layoutBar()
    dragHandle = CreateFrame("Button", nil, UIParent, "UIPanelButtonTemplate")
    dragHandle:SetSize(100, 24)
    dragHandle:SetPoint("BOTTOM", bar, "TOP", 0, 4)
    dragHandle:SetClampedToScreen(true)
    dragHandle:SetFrameStrata("DIALOG")
    dragHandle:SetText("按住拖动")
    dragHandle:SetScript("OnMouseDown", function(_, mouseButton)
        if mouseButton == "LeftButton" then startDrag(mouseButton) end
    end)
    dragHandle:SetScript("OnMouseUp", releaseDrag)
    applyVisibility()
end

local function coordinate(value, fallback)
    return type(value) == "number" and math.abs(value) < math.huge and value or fallback
end

local function riding()
    return IsMounted() and not UnitOnTaxi("player")
end

local function travelItem(mounted)
    if UnitOnTaxi("player") then return nil end
    if postal.swimming then return postalId end
    if mounted then
        if db.mountEnabled then return carrotId end
    elseif postal.aspect then
        return postalId
    end
end

local function readAspect()
    if not postal.watchAspects then return false end
    for _, option in ipairs(postalOptions) do
        if option.spell and db[option.key] then
            local aura = C_UnitAuras.GetPlayerAuraBySpellID(option.spell)
            if issecretvalue and issecretvalue(aura) then return postal.aspect end
            if aura then return true end
        end
    end
    return false
end

local function sampleSwimming()
    local swimming = IsSwimming()
    if issecretvalue and issecretvalue(swimming) then return end
    swimming = not not swimming
    if swimming == postal.swimming then
        postal.samples = 0
        return
    end
    postal.samples = postal.samples + 1
    if postal.samples >= (swimming and 3 or 6) then
        postal.swimming, postal.samples = swimming, 0
        queueEquipmentRefresh()
    end
end

-- IsSwimming has no change event. Poll only while the buckle is available.
local function updatePostalWatch(entering)
    if entering then postal.entering = true end
    if InCombatLockdown() then return end
    local count = C_Item.GetItemCount(postalId)
    if issecretvalue and issecretvalue(count) then return end
    postal.available = (count or 0) > 0
    if postal.available and db.postalSwim then
        if not postal.ticker then
            postal.ticker = C_Timer.NewTicker(0.5, sampleSwimming)
        end
        if postal.entering then
            local swimming = IsSwimming()
            if not (issecretvalue and issecretvalue(swimming)) then
                -- Keep a previously equipped buckle in the water across /reload.
                postal.swimming = swimming and (GetInventoryItemID("player", 13) == postalId
                    or GetInventoryItemID("player", 14) == postalId) or false
                postal.samples = 0
            end
        end
    elseif postal.ticker then
        postal.ticker:Cancel()
        postal.ticker, postal.swimming, postal.samples = nil, false, 0
    end
    postal.entering = nil

    local watch = postal.available and isHunter and (db.postalCheetah or db.postalPack)
    if watch ~= postal.watchAspects then
        if watch then
            events:RegisterUnitEvent("UNIT_AURA", "player")
        else
            events:UnregisterEvent("UNIT_AURA")
        end
        postal.watchAspects = watch
    end
    postal.aspect = readAspect()
end

local function itemKey(link)
    if (issecretvalue and issecretvalue(link)) or not link then return nil end
    return link:match("item:[^|]+")
end

local function itemId(item)
    if type(item) == "number" then return item end
    if type(item) == "string" then return tonumber(item:match("^item:(%d+)")) end
end

-- Old saves only contain the link. Ignore the viewer's level and specialization,
-- but keep the item's enchant, suffix, unique ID and bonus data.
local function stableKey(key)
    if type(key) ~= "string" then return key end
    local fields = {strsplit(":", key)}
    if #fields >= 10 then fields[10] = "" end
    if #fields >= 11 then fields[11] = "" end
    return table.concat(fields, ":")
end

local function itemGUID(location)
    if not C_Item.GetItemGUID or not C_Item.DoesItemExist(location) then return end
    local guid = C_Item.GetItemGUID(location)
    if not issecretvalue or not issecretvalue(guid) then return guid end
end

local function enchantOf(item)
    return type(item) == "string" and tonumber(item:match("^item:%-?%d+:(%d+)")) or nil
end

local function equippedItem(slot)
    local id = GetInventoryItemID("player", slot)
    if not id then return false end
    return itemKey(GetInventoryItemLink("player", slot)), id, itemGUID({equipmentSlotIndex = slot})
end

local function matchesItem(item, id, target, guid, expectedGUID)
    if guid and expectedGUID then return guid == expectedGUID end
    if type(target) == "number" then return id == target end
    return item == target or stableKey(item) == stableKey(target)
end

local function findBagSlot(item, enchant, inventoryType, expectedGUID)
    local targetID = itemId(item)
    local locked = false
    for bag = 0, NUM_BAG_SLOTS or 4 do
        local useBag = true
        if item == false then
            local free, family = C_Container.GetContainerNumFreeSlots(bag)
            useBag = (free or 0) > 0 and family == 0
        end
        if useBag then
            for index = 1, C_Container.GetContainerNumSlots(bag) do
                local id = C_Container.GetContainerItemID(bag, index)
                if item == false and not id then return bag, index, false end
                if id and (id == targetID or (enchant and select(4, C_Item.GetItemInfoInstant(id)) == inventoryType)) then
                    local key = itemKey(C_Container.GetContainerItemLink(bag, index))
                    local guid = itemGUID({bagID = bag, slotIndex = index})
                    if (enchant and enchantOf(key) == enchant)
                        or (item and matchesItem(key, id, item, guid, expectedGUID)) then
                        local info = C_Container.GetContainerItemInfo(bag, index)
                        if info and not info.isLocked then return bag, index, item or key, guid end
                        locked = true
                    end
                end
            end
        end
    end
    return nil, nil, nil, nil, locked
end

local function moveEquipment(slot, bag, index, emptySlot)
    if emptySlot then
        PickupInventoryItem(slot)
    else
        C_Container.PickupContainerItem(bag, index)
    end
    if not CursorHasItem() then return false end
    if not emptySlot then PickupInventoryItem(slot) end
    if CursorHasItem() then C_Container.PickupContainerItem(bag, index) end
    if CursorHasItem() then ClearCursor() end
    return true
end

local function warn(message)
    UIErrorsFrame:AddMessage(message, 1, 0.35, 0.2)
end

local function itemName(item)
    if item == false then return "空槽" end
    if not item then return "读取中" end
    local id = itemId(item)
    if not id then return "未知物品" end
    if id == postalId then return "海加尔邮政扣环" end
    return C_Item.GetItemNameByID(id) or ("物品 #%d"):format(id)
end

local function bagCooldown(bag, index)
    local start, duration, enabled = C_Container.GetContainerItemCooldown(bag, index)
    if issecretvalue and (issecretvalue(start) or issecretvalue(duration) or issecretvalue(enabled)) then
        return "  |cffaaaaaa冷却未知|r"
    end
    if not start or not duration or duration <= 0 then return "" end
    if enabled == 0 or enabled == false then return "  |cffaaaaaa暂不可用|r" end
    local remaining = math.ceil(start + duration - GetTime())
    if start <= 0 or remaining <= 0 then return "" end
    return ("  |cffffcc66%d 秒|r"):format(remaining)
end

local function selectTrinket(slot, item)
    if not db.enabled then return end
    if IsShiftKeyDown() then
        if db.favorites[item.id] then
            db.favorites[item.id] = nil
        else
            db.favorites[item.id] = true
        end
        local action = db.favorites[item.id] and "已收藏" or "已取消收藏"
        print("TinyUI  " .. action .. " " .. item.name)
        return
    end
    local current = C_Container.GetContainerItemInfo(item.bag, item.index)
    local guid = current and itemGUID({bagID = item.bag, slotIndex = item.index})
    if not current or current.isLocked or current.itemID ~= item.id
        or not matchesItem(itemKey(current.hyperlink), current.itemID, item.key, guid, item.guid) then
        warn("饰品已移动或暂不可用，请重新打开列表。")
        return
    end
    if not InCombatLockdown() then
        if pendingSwap then
            warn("正在换装，请稍后再试。")
            return
        elseif GetCursorInfo() then
            warn("请先放下鼠标上的物品或技能。")
            return
        end
    end

    -- A single physical item cannot be queued for both slots.
    for _, other in ipairs(slots) do
        local choice = other.choice
        if other ~= slot and choice then
            local sameItem = item.guid and item.guid == choice.guid
            if not item.guid or not choice.guid then
                sameItem = item.bag == choice.bag and item.index == choice.index and item.id == choice.id
            end
            if sameItem then setChoice(other, nil) end
        end
    end
    setChoice(slot, item)
    if InCombatLockdown() then
        print(("TinyUI  脱战后将%s换为%s，右键可取消。"):format(slot.label, item.name))
    else
        queueEquipmentRefresh()
    end
end

local function compareTrinkets(a, b)
    if a.favorite ~= b.favorite then return a.favorite end
    if a.name ~= b.name then return a.name < b.name end
    if a.id ~= b.id then return a.id < b.id end
    if a.guid ~= b.guid then return (a.guid or "") < (b.guid or "") end
    if a.bag ~= b.bag then return a.bag < b.bag end
    return a.index < b.index
end

openTrinketMenu = function(owner, slot)
    local menu = MenuUtil.CreateRootMenuDescription(MenuVariants.GetDefaultContextMenuMixin())
    menu:CreateTitle((InCombatLockdown() and "脱战后更换" or "更换") .. slot.label)
    if slot.choice then
        local queued = slot.choice
        menu:CreateButton("取消待换  " .. queued.name, function()
            if slot.choice == queued then
                setChoice(slot, nil)
                queueEquipmentRefresh()
            end
        end)
    end
    local items = {}
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for index = 1, C_Container.GetContainerNumSlots(bag) do
            local item = C_Container.GetContainerItemInfo(bag, index)
            if item and item.itemID and not item.isLocked then
                local _, _, _, equipLoc, icon = C_Item.GetItemInfoInstant(item.itemID)
                if equipLoc == "INVTYPE_TRINKET" then
                    local link = item.hyperlink or "item:" .. item.itemID
                    items[#items + 1] = {
                        id = item.itemID, link = link, key = itemKey(item.hyperlink) or item.itemID,
                        guid = itemGUID({bagID = bag, slotIndex = index}), bag = bag, index = index,
                        icon = item.iconFileID or icon or emptyIcon,
                        name = C_Item.GetItemNameByID(link) or itemName(item.itemID),
                        favorite = db.favorites[item.itemID] == true,
                    }
                end
            end
        end
    end
    table.sort(items, compareTrinkets)
    for _, item in ipairs(items) do
        local star = item.favorite and "|cffffd466★|r " or ""
        local text = ("%s|T%s:16:16|t %s%s"):format(star, item.icon, item.name, bagCooldown(item.bag, item.index))
        menu:CreateButton(text, function() selectTrinket(slot, item) end):SetTooltip(function(tooltip)
            tooltip:SetHyperlink(item.link)
            tooltip:AddLine(item.favorite and "Shift + 左键取消收藏" or "Shift + 左键收藏", 0.6, 0.9, 0.8)
        end)
    end
    if #items == 0 then
        menu:CreateTitle("背包里没有可换的饰品")
    elseif #items > 10 then
        menu:SetScrollMode(240)
    end
    local placement = menuPositions[db.menuPosition]
    local anchor = CreateAnchor(placement.point, owner, placement.relativePoint, placement.x, placement.y)
    if Menu.GetManager():OpenMenu(owner, menu, anchor) then
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    end
end

local function saveMountSwap(character, option, swap)
    local swaps = db.mountSwaps[character]
    if not swaps then
        if not swap then return end
        swaps = {}
        db.mountSwaps[character] = swaps
    end
    swaps[option] = swap
    if not next(swaps) then db.mountSwaps[character] = nil end
end

-- A ride can alternate between the carrot and the buckle. Keep manually
-- selected slots separate from the current automatic swap, even across reload.
local function protectRideSlot(character, slot)
    local swaps = db.mountSwaps[character]
    local protected = swaps and swaps.rideSlots or {}
    protected[slot] = true
    saveMountSwap(character, "rideSlots", protected)
end

local function releaseMountSlot(character, option, overridden, selectedSlot)
    local keep
    if overridden then
        if option == "mountEnabled" then
            local mounted = riding()
            local target = travelItem(mounted)
            local swaps = db.mountSwaps[character]
            local swap = swaps and swaps.mountEnabled
            if mounted then protectRideSlot(character, selectedSlot or (swap and swap.slot) or db.mountSlot) end
            if target == postalId then keep = { overridden = true, overrideItem = target } end
        elseif riding() and db[option] then
            keep = { overridden = true }
        end
    end
    saveMountSwap(character, option, keep)
end

local function currentCharacter()
    local guid = UnitGUID("player")
    if not issecretvalue or not issecretvalue(guid) then return guid end
end

local function hasWork()
    return pendingSwap or slots[1].choice or slots[2].choice or db.mountEnabled
        or db.mountGloves or db.mountBoots or postal.swimming or postal.aspect or next(db.mountSwaps) ~= nil
end

local function manualOverride(character, slot)
    local swaps = db.mountSwaps[character]
    local travel = swaps and swaps.mountEnabled
    if slot == (travel and travel.slot or db.mountSlot) or (not travel and travelItem(riding()) == postalId) then
        releaseMountSlot(character, "mountEnabled", true, slot)
    elseif riding() then
        protectRideSlot(character, slot)
    end
end

local function confirmTravelItem(swap)
    swap.equipped, swap.equippedGUID = swap.incoming, swap.incomingGUID
    swap.incoming, swap.incomingGUID = nil, nil
end

-- Only an observed change to the equipment slot confirms a pickup. A late
-- mount equip must still have its original item available for restoration.
local function finishSwap(timedOut)
    local attempt = pendingSwap
    local current, id, guid = equippedItem(attempt.slot)
    local confirmed = current ~= nil and matchesItem(current, id, attempt.target, guid, attempt.targetGUID)
    local changed = current ~= nil and not matchesItem(current, id, attempt.before, guid, attempt.beforeGUID)
    if not confirmed and not changed and not timedOut then return false end
    pendingSwap = nil
    if attempt.manual then
        if confirmed then
            manualOverride(attempt.character, attempt.slot)
        else
            warn("未确认换上" .. attempt.manual.name .. "，请检查饰品槽。")
        end
    elseif confirmed then
        if attempt.restoring then
            releaseMountSlot(attempt.character, attempt.gear.option, attempt.swap.restoreRequested)
            if attempt.gear == travelGear and not attempt.swap.restoreRequested then queueEquipmentRefresh() end
        elseif attempt.swap.incoming then
            confirmTravelItem(attempt.swap)
        else
            attempt.swap.awaiting = nil
        end
    elseif changed then
        releaseMountSlot(attempt.character, attempt.gear.option, true)
    else
        attempt.gear.failed = true
        warn("换装尚未确认，已保留" .. itemName(attempt.swap.original) .. "的恢复记录。")
    end
    return true
end

local function startSwap(attempt, bag, index)
    pendingSwap = attempt
    local moved = moveEquipment(attempt.slot, bag, index, attempt.target == false)
    if pendingSwap ~= attempt then return end
    if not moved and attempt.gear and not attempt.restoring then
        if attempt.swap.incoming then
            attempt.swap.incoming, attempt.swap.incomingGUID = nil, nil
        else
            saveMountSwap(attempt.character, attempt.gear.option, nil)
        end
        pendingSwap = nil
        attempt.gear.failed = true
        warn("暂时无法换装，请检查装备和背包。")
        return
    end
    if finishSwap(not moved) then return end
    C_Timer.After(0.6, function()
        if pendingSwap ~= attempt then return end
        finishSwap(true)
        queueEquipmentRefresh()
    end)
end

local function applyChoice(character, slot)
    local choice = slot.choice
    local current, id, guid = equippedItem(slot.id)
    if matchesItem(current, id, choice.key, guid, choice.guid) then
        setChoice(slot, nil)
        manualOverride(character, slot.id)
        return
    end
    local bag, index, _, _, locked = findBagSlot(choice.key, nil, nil, choice.guid)
    if locked then
        waitingForUnlock = true
        return
    end
    setChoice(slot, nil)
    if not bag then
        warn("背包中找不到" .. choice.name .. "，已取消更换。")
        return
    end
    startSwap({
        character = character, slot = slot.id, manual = choice, before = current, beforeGUID = guid,
        target = choice.key, targetGUID = choice.guid,
    }, bag, index)
end

local function reconcileGear(character, mounted, changedSlot, travel)
    local swaps = db.mountSwaps[character] or {}
    if not mounted and swaps.rideSlots then saveMountSwap(character, "rideSlots", nil) end
    for _, gear in ipairs(mountGear) do
        local option = gear.option
        local swap = swaps[option]
        if swap and swap.overridden then
            if gear == travelGear then
                -- Older saves only remembered the overridden travel item.
                if mounted and (swap.overrideItem or carrotId) == carrotId then
                    protectRideSlot(character, swap.slot or db.mountSlot)
                end
                if swap.overrideItem ~= postalId or travel ~= postalId then saveMountSwap(character, option, nil) end
            elseif not mounted then
                saveMountSwap(character, option, nil)
            end
        elseif swap and not (pendingSwap and pendingSwap.slot == swap.slot) then
            local current, id, guid = equippedItem(swap.slot)
            if swap.incoming and current ~= nil and matchesItem(current, id, swap.incoming, guid, swap.incomingGUID) then
                confirmTravelItem(swap)
                gear.failed = nil
            elseif current ~= nil and matchesItem(current, id, swap.equipped, guid, swap.equippedGUID) then
                if swap.awaiting then
                    swap.awaiting = nil
                    gear.failed = nil
                end
            elseif current ~= nil then
                if swap.awaiting and matchesItem(current, id, swap.original, guid, swap.originalGUID) then
                    -- The request timed out with the old item still in place.
                    -- Re-arm it only on a new ride, never on every bag event.
                    if not gear.failed and ((gear == travelGear and travel) or (gear.slot and mounted)) then
                        saveMountSwap(character, option, nil)
                    end
                else
                    releaseMountSlot(character, option, true)
                end
            end
        elseif not swap and mounted and db[option] and changedSlot == (gear.slot or db.mountSlot)
            and (gear ~= travelGear or travel == carrotId) then
            -- Returning the carrot's original before using the other slot in
            -- water is not a manual override of the buckle.
            releaseMountSlot(character, option, true)
        end
    end
end

-- When switching from the carrot, protect what was originally under it.
-- A missing item description must not make an active trinket look passive.
local function postalSlot(swap, protected)
    local bestSlot, bestRank
    local activeCount = 0
    postal.bothActive = false
    for _, slot in ipairs(slots) do
        local id = GetInventoryItemID("player", slot.id)
        if id == postalId then return nil end
        if swap and swap.slot == slot.id then
            id = itemId(swap.original)
            if id == postalId then return nil end
        end
        local rank
        if not id then
            rank = 1
        elseif C_Item.IsItemDataCachedByID(id) then
            local spell = C_Item.GetItemSpell(id)
            if not (issecretvalue and issecretvalue(spell)) then
                if spell then activeCount = activeCount + 1 else rank = 2 end
            end
        elseif not postal.loading[id] then
            postal.loading[id] = true
            C_Item.RequestLoadItemDataByID(id)
        end
        if protected and protected[slot.id] then rank = nil end
        if rank and (not bestRank or rank < bestRank or (rank == bestRank and slot.id == db.mountSlot)) then
            bestSlot, bestRank = slot.id, rank
        end
    end
    postal.bothActive = activeCount == #slots
    return bestSlot
end

local function applyMountGear(character, mounted, gear, travel)
    local option = gear.option
    local swaps = db.mountSwaps[character]
    local swap = swaps and swaps[option]
    local isTrinket = gear == travelGear
    local wanted = mounted and db[option]
    local protected = isTrinket and swaps and swaps.rideSlots
    if isTrinket then
        wanted = travel ~= nil and not (travel == carrotId and protected and protected[db.mountSlot])
    end
    if gear.failed or (not swap and not wanted) then return end
    if swap and (swap.overridden or swap.awaiting) then return end
    if swap and wanted and not swap.restoreRequested and (not isTrinket or swap.equipped == travel) then return end

    local targetSlot = gear.slot or db.mountSlot
    if isTrinket and travel == postalId and not (swap and swap.restoreRequested) then
        targetSlot = postalSlot(swap, protected)
        if not targetSlot and not swap then return end
    end
    local slot = swap and swap.slot or targetSlot
    if isTrinket then
        local buttonSlot = slot == slots[1].id and slots[1] or slots[2]
        if buttonSlot.choice then return end
    end
    local current, id, guid = equippedItem(slot)
    if current == nil then return end
    local restoring = swap ~= nil and (not wanted or swap.restoreRequested or targetSlot ~= slot)
    local bag, index, target, targetGUID, locked
    if not restoring then
        if (isTrinket and id == travel) or (gear.enchant and enchantOf(current) == gear.enchant) then return end
        local item = isTrinket and travel or nil
        bag, index, target, targetGUID, locked = findBagSlot(item, gear.enchant, gear.inventoryType)
        -- If the other travel item is unavailable, put combat gear back first.
        if swap and (not bag or matchesItem(swap.original, itemId(swap.original), target, swap.originalGUID, targetGUID)) then
            restoring = true
        end
    end
    if restoring then
        bag, index, target, targetGUID, locked = findBagSlot(swap.original, nil, nil, swap.originalGUID)
    end
    if not bag then
        if locked then
            waitingForUnlock = true
        elseif restoring and not gear.missing then
            gear.missing = true
            warn(swap.original == false and "背包没有空格，暂时无法卸下骑乘装备。"
                or "找不到" .. itemName(swap.original) .. "，已保留恢复记录。")
        end
        return
    end
    gear.missing = nil
    if not swap then
        swap = { slot = slot, original = current, originalGUID = guid, equipped = target,
            equippedGUID = targetGUID, awaiting = true }
        saveMountSwap(character, option, swap)
    elseif not restoring then
        -- Keep the same original across carrot <-> buckle changes, including late acknowledgements.
        swap.incoming, swap.incomingGUID = target, targetGUID
    end
    startSwap({
        character = character, slot = slot, gear = gear, swap = swap, restoring = restoring,
        before = current, beforeGUID = guid, target = target, targetGUID = targetGUID,
    }, bag, index)
end

local function syncEquipment(changedSlot)
    if not hasWork() then return end
    local character = currentCharacter()
    if not character then return end
    local equipmentChanged = changedSlot ~= nil
    if pendingSwap then
        if changedSlot == pendingSwap.slot then changedSlot = nil end
        finishSwap(false)
    end
    local mounted = riding()
    local travel = travelItem(mounted)
    if travel ~= postal.lastTarget then
        postal.lastTarget = travel
        postal.bothActive = false
        travelGear.failed, travelGear.missing = nil, nil
    end
    reconcileGear(character, mounted, changedSlot, travel)
    if equipmentChanged or pendingSwap or InCombatLockdown() then return end

    waitingForCursor = GetCursorInfo() ~= nil
    if waitingForCursor then return end
    waitingForReady = UnitIsDeadOrGhost("player") or UnitOnTaxi("player")
        or UnitCastingInfo("player") ~= nil or UnitChannelInfo("player") ~= nil
    if waitingForReady then return end
    waitingForUnlock = false
    -- Manual choices take priority over both travel trinkets.
    for _, slot in ipairs(slots) do
        if slot.choice then
            applyChoice(character, slot)
            if pendingSwap then return end
        end
    end
    for _, gear in ipairs(mountGear) do
        applyMountGear(character, mounted, gear, travel)
        if pendingSwap then return end
    end
end

queueEquipmentRefresh = function()
    if equipmentRefreshQueued or InCombatLockdown() then return end
    if not hasWork() and not (settingsPage and settingsPage:IsVisible()) then return end
    equipmentRefreshQueued = true
    C_Timer.After(0, function()
        equipmentRefreshQueued = false
        syncEquipment()
        if settingsPage and settingsPage:IsVisible() then refreshSettings() end
    end)
end

local function restoreMountGear()
    local swaps = db.mountSwaps[currentCharacter()]
    if not swaps then return end
    for _, gear in ipairs(mountGear) do
        local swap = swaps[gear.option]
        if swap and not swap.overridden then
            swap.restoreRequested = true
            gear.failed, gear.missing = nil, nil
        end
    end
    queueEquipmentRefresh()
end

local function mountStatus(gear)
    local swaps = db.mountSwaps[currentCharacter()]
    local swap = swaps and swaps[gear.option]
    local slot = swap and swap.slot or gear.slot or db.mountSlot
    local current, id = equippedItem(slot)
    local ridingName
    if (gear.item and id == gear.item) or (gear.enchant and enchantOf(current) == gear.enchant) then
        ridingName = itemName(id)
    else
        local bag, _, target = findBagSlot(gear.item, gear.enchant, gear.inventoryType)
        ridingName = bag and itemName(target) or "未找到"
    end
    local restoreText = "—"
    if (swap and swap.overridden) or (not swap and swaps and swaps.rideSlots and swaps.rideSlots[slot]) then
        restoreText = "已手动更换"
    elseif swap and swap.awaiting then
        restoreText = "等待换装确认"
    elseif swap then
        restoreText = itemName(swap.original)
    end
    local canRestore = swap and not swap.overridden and not swap.awaiting and not pendingSwap
    return itemName(current), ridingName, restoreText, canRestore
end

events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_MOUNT_DISPLAY_CHANGED")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("CURSOR_CHANGED")
events:RegisterEvent("ITEM_LOCK_CHANGED")
events:RegisterEvent("BAG_UPDATE_COOLDOWN")
events:RegisterEvent("ACTIONBAR_UPDATE_COOLDOWN")
events:RegisterEvent("SPELL_UPDATE_COOLDOWN")
events:RegisterEvent("UPDATE_BINDINGS")
events:RegisterEvent("PLAYER_ALIVE")
events:RegisterEvent("PLAYER_UNGHOST")
events:RegisterEvent("PLAYER_CONTROL_GAINED")
events:RegisterEvent("ITEM_DATA_LOAD_RESULT")
events:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
events:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
events:SetScript("OnEvent", function(self, event, argument, success)
    if event == "ADDON_LOADED" then
        if argument ~= addonName then return end
        self:UnregisterEvent(event)
        TinyUIDB = TinyUIDB or {}
        local saved = type(TinyUIDB.trinkets) == "table" and TinyUIDB.trinkets or {}
        local x, y = coordinate(saved.x, defaultX), coordinate(saved.y, defaultY)
        if saved.positionVersion == nil and x == previousDefaultX and y == defaultY then
            x = defaultX
        end
        db = { enabled = saved.enabled ~= false, x = x, y = y, positionVersion = saved.positionVersion or 1 }
        db.locked = saved.locked == true
        db.vertical = saved.vertical == true
        db.iconSize = clampIconSize(coordinate(saved.iconSize, defaultIconSize))
        db.menuPosition = menuPositions[saved.menuPosition] and saved.menuPosition or defaultMenuPosition
        db.favorites = type(saved.favorites) == "table" and saved.favorites or {}
        for _, gear in ipairs(mountGear) do db[gear.option] = saved[gear.option] == true end
        for _, option in ipairs(postalOptions) do db[option.key] = saved[option.key] ~= false end
        db.mountSlot = saved.mountSlot == slots[1].id and slots[1].id or slots[2].id
        db.mountSwaps = type(saved.mountSwaps) == "table" and saved.mountSwaps or {}
        for character, swap in pairs(db.mountSwaps) do
            -- The original carrot feature stored one record directly per character.
            if swap.slot or swap.overridden then
                if type(swap.original) == "string" then swap.original = itemKey(swap.original) end
                swap.equipped = carrotId
                db.mountSwaps[character] = { mountEnabled = swap }
            end
        end
        TinyUIDB.trinkets = db
        return
    end
    if not db then return end

    if event == "UNIT_AURA" then
        if argument ~= "player" or InCombatLockdown() then return end
        local active = readAspect()
        if active ~= postal.aspect then
            postal.aspect = active
            queueEquipmentRefresh()
        end
        return
    elseif event == "ITEM_DATA_LOAD_RESULT" then
        if postal.loading[argument] then
            postal.loading[argument] = nil
            if success then queueEquipmentRefresh() end
        end
        return
    elseif event == "PLAYER_ENTERING_WORLD" or event == "BAG_UPDATE_DELAYED" or event == "PLAYER_REGEN_ENABLED" then
        updatePostalWatch(event == "PLAYER_ENTERING_WORLD")
    end

    if event == "PLAYER_EQUIPMENT_CHANGED" and (argument == 8 or argument == 10 or argument == 13 or argument == 14) then
        syncEquipment(argument)
        queueEquipmentRefresh()
    elseif event == "PLAYER_MOUNT_DISPLAY_CHANGED" or event == "PLAYER_ENTERING_WORLD" then
        -- Equipment work may be deferred across an entire dismount/remount.
        if not riding() then
            local character = currentCharacter()
            if character then saveMountSwap(character, "rideSlots", nil) end
        end
        for _, gear in ipairs(mountGear) do
            gear.failed, gear.missing = nil, nil
        end
        queueEquipmentRefresh()
    elseif event == "PLAYER_REGEN_ENABLED" or event == "BAG_UPDATE_DELAYED"
        or (event == "CURSOR_CHANGED" and waitingForCursor)
        or (event == "ITEM_LOCK_CHANGED" and waitingForUnlock)
        or (waitingForReady and (event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST"
            or event == "PLAYER_CONTROL_GAINED" or event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_CHANNEL_STOP")) then
        queueEquipmentRefresh()
    end

    if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED" then
        if not bar then
            if not InCombatLockdown() then buildBar() end
        elseif db.enabled then
            refreshItems()
        end
    elseif event == "PLAYER_REGEN_DISABLED" then
        stopDrag()
    elseif bar and db.enabled then
        if event == "PLAYER_EQUIPMENT_CHANGED" and (argument == 13 or argument == 14) then
            refreshItems()
        elseif event == "BAG_UPDATE_COOLDOWN" or event == "ACTIONBAR_UPDATE_COOLDOWN"
            or event == "SPELL_UPDATE_COOLDOWN" then
            queueCooldownRefresh()
        end
    end
    if refreshSettings and (event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED"
        or event == "PLAYER_REGEN_DISABLED" or event == "UPDATE_BINDINGS") then
        refreshSettings()
    end
end)

TinyUI.RegisterPage("trinkets", "饰品条", function(parent)
    settingsPage = parent
    local ui = TinyUI.UI
    local subtitle = ui.Header(parent, "饰品条", "账号共享", "")
    local enabled = ui.Check(parent, "启用饰品条", 566, 6, function(self)
        if not InCombatLockdown() and bar then
            db.enabled = not not self:GetChecked()
            applyVisibility()
        end
        refreshSettings()
    end)

    local pages, selected = {}, 1
    for index = 1, 3 do
        local frame = CreateFrame("Frame", nil, parent)
        frame:SetSize(680, 478)
        frame:SetPoint("TOPLEFT", 12, -118)
        pages[index] = frame
    end
    local selectTab = ui.Tabs(parent, { "饰品条设置", "骑乘换装", "海加尔扣环" }, 12, 74, 680, function(index)
        selected = index
        for i, frame in ipairs(pages) do frame:SetShown(i == index) end
        refreshSettings()
    end)

    -- Long item names can wrap to a second line. Keep the full text available on hover.
    local function itemCell(panel, x, y, width)
        local cell = CreateFrame("Frame", nil, panel)
        cell:SetPoint("TOPLEFT", x, -y)
        cell:SetSize(width, 38)
        cell:EnableMouse(true)
        local name = ui.Label(cell, "", 0, 0, width)
        name:SetHeight(38)
        name:SetJustifyV("TOP")
        cell:SetScript("OnEnter", function(self)
            local text = name:GetText()
            if not text or text == "—" or (name.IsTruncated and not name:IsTruncated()) then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(text)
            GameTooltip:Show()
        end)
        cell:SetScript("OnLeave", function(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        return name
    end

    local equipment = ui.Panel(pages[1], 0, 0, 680, 164)
    ui.Label(equipment, "当前装备", 186, 19, 180, "section")
    local keySettings = ui.Button(equipment, "打开快捷键设置", 520, 12, 144, function()
        if InCombatLockdown() then return end
        TinyUI.Close()
        Settings.OpenToCategory(Settings.KEYBINDINGS_CATEGORY_ID, BINDING_HEADER_TINYUITRINKETS)
    end)
    ui.Rule(equipment, 186, 50, 478)
    local icons, names, keys = {}, {}, {}
    for i, slot in ipairs(slots) do
        icons[i] = equipment:CreateTexture(nil, "ARTWORK")
        icons[i]:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        local y = 66 + (i - 1) * 46
        ui.Label(equipment, slot.label, 186, y, 76, "muted")
        names[i] = itemCell(equipment, 266, y, 228)
        keys[i] = ui.Label(equipment, "", 510, y, 154, "accent")
    end

    local function refreshPreview()
        local size = db.iconSize
        for i, slot in ipairs(slots) do
            local offset = (i - 1.5) * (size + gap)
            local icon = icons[i]
            icon:ClearAllPoints()
            icon:SetSize(size, size)
            icon:SetPoint("CENTER", equipment, "TOPLEFT", 90 + (db.vertical and 0 or offset),
                -82 - (db.vertical and offset or 0))
            local texture = GetInventoryItemTexture("player", slot.id)
            icon:SetTexture(texture or emptyIcon)
            icon:SetDesaturated(not texture or not db.enabled)
            names[i]:SetText(itemName(GetInventoryItemID("player", slot.id) or false))
            local first, second = GetBindingKey(slot.binding)
            local text = first and GetBindingText(first, "KEY_") or "未绑定"
            if second then text = text .. " / " .. GetBindingText(second, "KEY_") end
            keys[i]:SetText(text)
        end
    end

    local appearance = ui.Panel(pages[1], 0, 176, 680, 194)
    ui.Label(appearance, "外观与位置", 16, 16, 180, "section")
    local iconSize = ui.Slider(appearance, "图标大小", 16, 55, 262, minIconSize, maxIconSize, 1,
        function(value) return ("%d 像素"):format(value) end, function(value)
            if InCombatLockdown() or not bar then return end
            local size = clampIconSize(value)
            if db.iconSize == size then return end
            db.iconSize = size
            stopDrag()
            layoutBar()
            refreshPreview()
        end)
    local vertical = ui.Check(appearance, "竖向排列", 328, 62, function(self)
        if not InCombatLockdown() and bar then
            db.vertical = not not self:GetChecked()
            stopDrag()
            layoutBar()
        end
        refreshSettings()
    end)
    ui.Label(appearance, "列表弹出位置", 470, 68, 100)
    local menuPosition = ui.Button(appearance, "", 574, 61, 90, function(owner)
        if not db or InCombatLockdown() then return end
        MenuUtil.CreateContextMenu(owner, function(_, menu)
            for _, key in ipairs(menuPositionOrder) do
                local choice = key
                menu:CreateRadio(menuPositions[choice].label, function() return db.menuPosition == choice end, function()
                    if InCombatLockdown() then return end
                    db.menuPosition = choice
                    refreshSettings()
                end)
            end
        end)
    end)
    ui.Rule(appearance, 16, 115, 648)
    local locked = ui.Check(appearance, "锁定位置", 16, 137, function(self)
        if not InCombatLockdown() and bar then
            db.locked = not not self:GetChecked()
            if db.locked then stopDrag() end
        end
        refreshSettings()
    end)
    local moveHint = ui.Label(appearance, "", 148, 144, 268, "muted")
    local move = ui.Button(appearance, "移动位置", 432, 136, 110, function()
        if InCombatLockdown() or not (bar and db.enabled) or db.locked then return end
        dragHandle:Show()
        TinyUI.Close()
    end, "primary")
    local reset = ui.Button(appearance, "重置位置", 554, 136, 110, function()
        if InCombatLockdown() or not (bar and db.enabled) or db.locked then return end
        stopDrag()
        db.x, db.y = defaultX, defaultY
        position(defaultX, defaultY)
    end)
    ui.Label(pages[1], "使用与预选", 14, 393, 200, "section")
    ui.Label(pages[1], "左键使用，右键更换。战斗中可预选，脱战后换上。再次右键可取消预选。", 14, 422, 650, "muted")
    ui.Label(pages[1], "在更换列表中按住 Shift 左键点击饰品，可收藏或取消收藏。收藏的饰品排在最前。", 14, 447, 650, "muted")

    local ridingOptions = ui.Panel(pages[2], 0, 0, 680, 188)
    ui.Label(ridingOptions, "上马时自动换装", 16, 16, 220, "section")
    local mountChecks, mountRows = {}, {}
    for index, gear in ipairs(mountGear) do
        local option = gear.option
        local y = 49 + (index - 1) * 44
        mountChecks[option] = ui.Check(ridingOptions, gear.label or "上马换胡萝卜", 16, y, function(self)
            if not InCombatLockdown() and db then
                db[option] = not not self:GetChecked()
                queueEquipmentRefresh()
            end
            refreshSettings()
        end)
    end
    ui.Label(ridingOptions, "胡萝卜槽位", 228, 55, 120, "muted")
    local mountSlot = ui.Button(ridingOptions, "", 332, 48, 130, function(owner)
        if not db or InCombatLockdown() then return end
        MenuUtil.CreateContextMenu(owner, function(_, menu)
            for _, slot in ipairs(slots) do
                menu:CreateRadio(slot.label, function() return db.mountSlot == slot.id end, function()
                    if InCombatLockdown() then return end
                    db.mountSlot = slot.id
                    queueEquipmentRefresh()
                    refreshSettings()
                end)
            end
        end)
    end)
    ui.Label(ridingOptions, "需带骑乘附魔的手套", 228, 99, 420, "muted")
    ui.Label(ridingOptions, "需装有秘银马刺的靴子", 228, 143, 420, "muted")

    local summary = ui.Panel(pages[2], 0, 200, 680, 274)
    ui.Label(summary, "换装状态", 16, 17, 180, "section")
    local restore = ui.Button(summary, "恢复原装备", 532, 10, 132, function()
        if not db or InCombatLockdown() then return end
        restoreMountGear()
        refreshSettings()
    end, "primary")
    ui.Label(summary, "部位", 16, 58, 66, "muted")
    ui.Label(summary, "当前装备", 90, 58, 182, "muted")
    ui.Label(summary, "骑乘装备", 286, 58, 182, "muted")
    ui.Label(summary, "待恢复", 482, 58, 182, "muted")
    ui.Rule(summary, 16, 82, 648)
    for index, title in ipairs({ "饰品", "手套", "靴子" }) do
        local y = 97 + (index - 1) * 46
        ui.Label(summary, title, 16, y, 66, "muted")
        mountRows[index] = {
            current = itemCell(summary, 90, y, 182),
            riding = itemCell(summary, 286, y, 182),
            restore = itemCell(summary, 482, y, 182),
        }
    end
    local restoreHint = ui.Label(summary, "", 16, 240, 648, "muted")

    local buckle = ui.Panel(pages[3], 0, 0, 680, 108)
    local buckleIcon = buckle:CreateTexture(nil, "ARTWORK")
    buckleIcon:SetPoint("TOPLEFT", 18, -24)
    buckleIcon:SetSize(60, 60)
    buckleIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    ui.Label(buckle, "海加尔邮政扣环", 100, 20, 326, "section")
    local postalStatus = ui.Label(buckle, "", 100, 46, 554, "accent")
    local condition = ui.Label(buckle, "", 100, 73, 554, "muted")
    local conditions = ui.Panel(pages[3], 0, 120, 680, isHunter and 206 or 108)
    ui.Label(conditions, "自动换上扣环的条件", 16, 16, 340, "section")
    local postalChecks = {}
    local descriptions = {
        "持续游泳约 1.5 秒换上，离水约 3 秒后再判断是否换回。",
        "未骑乘时，开启猎豹守护就换上。",
        "未骑乘时，开启豹群守护就换上。",
    }
    for i, option in ipairs(postalOptions) do
        if not option.spell or isHunter then
            local y = 54 + (i - 1) * 50
            postalChecks[option.key] = ui.Check(conditions, option.label, 16, y, function(self)
                if db and not InCombatLockdown() then
                    db[option.key] = not not self:GetChecked()
                    updatePostalWatch()
                    queueEquipmentRefresh()
                end
                refreshSettings()
            end)
            ui.Label(conditions, descriptions[i], 186, y + 6, 472, "muted")
        end
    end
    local policyY = isHunter and 350 or 252
    ui.Label(pages[3], "槽位与恢复", 14, policyY, 300, "section")
    ui.Label(pages[3], "优先使用空槽，其次是被动饰品槽。两格都是主动饰品时保留原装备。", 14, policyY + 30, 648, "muted")
    ui.Label(pages[3], "条件结束后恢复原装备。手动换下扣环后，同一条件持续期间不会再换上。", 14, policyY + 56, 648, "muted")
    ui.Label(pages[3], "如需提前换回，请在「骑乘换装」中选择「恢复原装备」。", 14, policyY + 82, 648, "muted")

    local function refreshBuckle(combat)
        local _, _, _, _, icon = C_Item.GetItemInfoInstant(postalId)
        buckleIcon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        buckleIcon:SetDesaturated(not postal.available)
        for key, checkbox in pairs(postalChecks) do
            checkbox:SetChecked(db[key])
            checkbox:SetEnabled(not combat)
        end
        if combat then
            postalStatus:SetText("脱战后可修改设置。")
            condition:SetText("脱战后按当时的状态换装。")
            return
        end
        local swaps = db.mountSwaps[currentCharacter()]
        local travel = swaps and swaps.mountEnabled
        if not postal.available then
            postalStatus:SetText("未找到扣环，放入背包后自动识别。")
        elseif GetInventoryItemID("player", 13) == postalId then
            postalStatus:SetText("已装备在上方饰品槽")
        elseif GetInventoryItemID("player", 14) == postalId then
            postalStatus:SetText("已装备在下方饰品槽")
        elseif postal.bothActive and travelItem(riding()) == postalId then
            postalStatus:SetText("两个槽位都是主动饰品，本次保留原装备。")
        elseif travel and travel.overridden and travel.overrideItem == postalId then
            postalStatus:SetText("已手动更换，本次保留你的选择。")
        else
            postalStatus:SetText("在背包中")
        end
        if not db.postalSwim and not (isHunter and (db.postalCheetah or db.postalPack)) then
            condition:SetText("已关闭全部自动换装条件。")
        elseif not postal.available then
            condition:SetText("可提前选择换装条件。")
        elseif postal.swimming then
            condition:SetText("当前条件为游泳，优先于骑乘。")
        elseif riding() then
            condition:SetText("当前处于骑乘状态。")
        elseif postal.aspect then
            condition:SetText("当前已开启对应的猎人守护。")
        else
            condition:SetText("尚未满足换装条件。")
        end
    end

    refreshSettings = function()
        if not db then return end
        local combat = InCombatLockdown()
        local editable = bar ~= nil and not combat
        enabled:SetChecked(db.enabled)
        enabled:SetEnabled(editable)
        if combat then
            subtitle:SetText(db.enabled and bar and "战斗中暂停修改设置，仍可在饰品条上右键预选。"
                or "战斗中暂停修改设置，脱战后可启用饰品条。")
        elseif selected == 2 then
            subtitle:SetText("下马时换回原装备。骑乘中手动换过的槽位会保留到下次上马。")
        elseif selected == 3 then
            subtitle:SetText(isHunter and "游泳优先于骑乘，骑乘优先于猎人守护。" or "游泳时优先使用扣环，骑乘换装会在离水后恢复。")
        elseif not db.enabled then
            subtitle:SetText("饰品条和使用快捷键已停用。骑乘换装和扣环仍按各自设置生效。")
        else
            subtitle:SetText("查看当前装备和快捷键，调整饰品条的外观与位置。")
        end
        if selected == 1 then
            locked:SetChecked(db.locked)
            locked:SetEnabled(editable)
            vertical:SetChecked(db.vertical)
            vertical:SetEnabled(editable)
            iconSize:SetEnabled(editable)
            iconSize:SyncValue(db.iconSize)
            menuPosition:SetAvailable(not combat, "脱战后可修改列表方向。")
            menuPosition:SetText(menuPositions[db.menuPosition].label)
            keySettings:SetAvailable(not combat, "脱战后可修改快捷键。")
            local reason
            if combat then reason = "脱战后可移动。"
            elseif not bar or not db.enabled then reason = "请先启用饰品条。"
            elseif db.locked then reason = "请先取消锁定位置。" end
            move:SetAvailable(not reason, reason)
            reset:SetAvailable(not reason, reason)
            moveHint:SetText(reason or "也可按住右键直接拖动饰品条。")
            refreshPreview()
        elseif selected == 2 then
            for option, control in pairs(mountChecks) do
                control:SetChecked(db[option])
                control:SetEnabled(not combat)
            end
            mountSlot:SetAvailable(not combat, "脱战后可选择槽位。")
            mountSlot:SetText(db.mountSlot == slots[1].id and slots[1].label or slots[2].label)
            local canRestore, awaiting = false, false
            if parent:IsVisible() then
                local swaps = db.mountSwaps[currentCharacter()]
                for index, gear in ipairs(mountGear) do
                    local currentName, ridingItemName, restoreText, pending = "—", "—", "—", false
                    if not combat then
                        currentName, ridingItemName, restoreText, pending = mountStatus(gear)
                        local swap = swaps and swaps[gear.option]
                        if swap and swap.awaiting then awaiting = true end
                    end
                    local row = mountRows[index]
                    row.current:SetText(currentName)
                    row.riding:SetText(ridingItemName)
                    row.restore:SetText(restoreText)
                    canRestore = canRestore or pending == true
                end
            end
            local reason
            if combat then reason = "脱战后可查看并恢复装备。"
            elseif pendingSwap then reason = "正在换装，请稍后再试。"
            elseif not canRestore and awaiting then reason = "正在等待装备栏确认换装。"
            elseif not canRestore then reason = "当前没有可恢复的装备。" end
            restore:SetAvailable(canRestore, reason)
            restoreHint:SetText(reason or "恢复所有自动换装的部位，手动换过的装备会保留。")
        else
            refreshBuckle(combat)
        end
    end
    selectTab(1)
    return refreshSettings
end)
