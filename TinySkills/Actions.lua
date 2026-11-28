local _, ns = ...
local Actions = {}
ns.Actions = Actions

local BANK = Enum.SpellBookSpellBank.Player
local SPELL = Enum.SpellBookItemType.Spell
local GENERAL = Enum.SpellBookSkillLineIndex.General
local MAX_SLOTS = 180 -- Forever: normal, bonus, and additional action pages.
local previous, pending, lastChanges = {}, {}, {}
local scheduled, initialized, enabled = false, false, false

-- Profession spells live in General; pet spells use a separate spell bank.
-- Native low-rank information avoids depending on localized rank text or spell-ID order.
local function ReadSpellbook()
    local families, byID = {}, {}
    for lineIndex = 1, C_SpellBook.GetNumSpellBookSkillLines() do
        local line = C_SpellBook.GetSpellBookSkillLineInfo(lineIndex)
        if line and lineIndex ~= GENERAL and not line.isGuild and not line.shouldHide and not line.offSpecID then
            for index = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
                local spell = C_SpellBook.GetSpellBookItemInfo(index, BANK)
                if spell and spell.itemType == SPELL and spell.spellID and spell.name
                    and not spell.isPassive and not spell.isOffSpec then
                    local key = spell.name
                    byID[spell.spellID] = key
                    if not C_SpellBook.IsSpellBookItemLowRank(index, BANK) then
                        families[key] = spell.spellID
                    end
                end
            end
        end
    end
    return families, byID
end

local function CursorEmpty()
    return GetCursorInfo() == nil
end

local function SpellAt(slot)
    local kind, id = GetActionInfo(slot)
    if kind == "spell" then return id end
end

local function Protected(slot)
    return ns.db.protectedSlots[slot] == true
end

-- Every call starts with an empty cursor and rechecks the destination immediately.
-- ClearCursor only disposes of the spell picked up by this operation, never a user's item.
local function PutSpell(slot, spellID, expected)
    if InCombatLockdown() or not CursorEmpty() or Protected(slot) then return false end
    if expected then
        if SpellAt(slot) ~= expected then return false end
    elseif HasAction(slot) then
        return false
    end
    C_Spell.PickupSpell(spellID)
    if GetCursorInfo() ~= "spell" then return false end
    PlaceAction(slot)
    if GetCursorInfo() == "spell" then ClearCursor() end
    return SpellAt(slot) == spellID
end

local additionalBars = {
    { "MultiBarBottomLeft", "MultiBar1_IsVisible" },
    { "MultiBarBottomRight", "MultiBar2_IsVisible" },
    { "MultiBarRight", "MultiBar3_IsVisible" },
    { "MultiBarLeft", "MultiBar4_IsVisible" },
    { "MultiBar5", "MultiBar5_IsVisible" },
    { "MultiBar6", "MultiBar6_IsVisible" },
    { "MultiBar7", "MultiBar7_IsVisible" },
}

local function Visible(bar)
    return bar and bar:IsVisible() and bar:GetEffectiveAlpha() > 0
end

local function VisibleSlots()
    local slots, seen = {}, {}
    local function AddBar(bar, main)
        if not Visible(bar) then return end
        for index = 1, 12 do
            local button = bar.actionButtons and bar.actionButtons[index]
                or (main and _G["ActionButton" .. index])
            if button then
                local slot = button.action
                if not slot and button.CalculateAction then slot = button:CalculateAction() end
                -- Main-bar bonus/stance/vehicle pages must never receive a new spell.
                if slot and slot >= 1 and slot <= MAX_SLOTS and (not main or slot <= 72) and not seen[slot] then
                    seen[slot] = true
                    slots[#slots + 1] = slot
                end
            end
        end
    end
    AddBar(_G.MainActionBar, true)
    for _, entry in ipairs(additionalBars) do
        local isEnabled = _G[entry[2]]
        if isEnabled and isEnabled() then AddBar(_G[entry[1]], false) end
    end
    return slots
end

local function HasFamily(name, byID)
    for slot = 1, MAX_SLOTS do
        local id = SpellAt(slot)
        if id and (byID[id] or C_Spell.GetSpellName(id)) == name then return true end
    end
    return false
end

local function Upgrade(families, byID, learned, changes, manual)
    local count = 0
    for slot = 1, MAX_SLOTS do
        local old = SpellAt(slot)
        local name = old and (byID[old] or C_Spell.GetSpellName(old))
        local best = name and families[name]
        if best and old ~= best and (manual or learned[name])
            and (manual or not ns.db.preserveLowerRanks or previous[name] == old)
            and PutSpell(slot, best, old) then
            changes[#changes + 1] = { slot = slot, before = old, after = best }
            count = count + 1
        end
    end
    return count
end

local function SaveChanges(changes)
    if #changes > 0 then lastChanges = changes end
end

local function Process()
    if not enabled or InCombatLockdown() or not CursorEmpty() then return end
    local families, byID = ReadSpellbook()
    local learned = {}
    for id in pairs(pending) do
        local name = byID[id]
        if name then learned[name] = true end
    end
    pending = {}
    local changes = {}
    local upgraded = ns.db.upgradeRanks and Upgrade(families, byID, learned, changes, false) or 0
    local placed, missing = 0, {}
    if ns.db.placeNewSpells then
        local slots = VisibleSlots()
        local names = {}
        for name in pairs(learned) do names[#names + 1] = name end
        table.sort(names)
        for _, name in ipairs(names) do
            -- Only a newly learned spell family is added. A removed old skill stays removed.
            if not previous[name] and not HasFamily(name, byID) then
                local destination
                for _, slot in ipairs(slots) do
                    if not Protected(slot) and not HasAction(slot) then
                        destination = slot
                        break
                    end
                end
                if destination and PutSpell(destination, families[name], nil) then
                    changes[#changes + 1] = { slot = destination, after = families[name] }
                    placed = placed + 1
                else
                    missing[#missing + 1] = name
                end
            end
        end
    end
    previous = families
    SaveChanges(changes)
    if ns.db.messages ~= false then
        if upgraded > 0 then ns.Print(("已将 %d 个动作条技能升到已学最高等级。"):format(upgraded)) end
        if placed > 0 then ns.Print(("已将 %d 个新技能放入当前可见动作条空位。"):format(placed)) end
        if #missing > 0 then ns.Print("可见动作条没有可用空位，请手动放置：" .. table.concat(missing, "、")) end
    end
end

local function Schedule()
    if scheduled then return end
    scheduled = true
    C_Timer.After(0.5, function()
        scheduled = false
        Process()
    end)
end

function Actions:Initialize()
    if initialized then return end
    initialized = true
    enabled = ns.db.upgradeRanks or ns.db.placeNewSpells
    if enabled then previous = ReadSpellbook() end
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("LEARNED_SPELL_IN_SKILL_LINE")
    frame:RegisterEvent("SPELLS_CHANGED")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("CURSOR_CHANGED")
    frame:SetScript("OnEvent", function(_, event, spellID, skillLineIndex, isGuild)
        if not enabled then return end
        if event == "LEARNED_SPELL_IN_SKILL_LINE" then
            if not isGuild then pending[spellID] = true end
            Schedule()
        elseif event == "SPELLS_CHANGED" then
            Schedule()
        elseif next(pending) and not InCombatLockdown() and CursorEmpty() then
            Schedule()
        end
    end)
    self.frame = frame
end

function Actions:RefreshSettings()
    if not initialized then return end
    local wasEnabled = enabled
    enabled = ns.db.upgradeRanks or ns.db.placeNewSpells
    if not enabled then
        pending = {}
    elseif not wasEnabled then
        -- Re-enabling starts from the current book; disabled-time learns aren't backfilled.
        previous = ReadSpellbook()
    elseif next(pending) then
        Schedule()
    end
end

-- Explicit manual action: upgrades existing spell buttons, still respecting protected slots.
-- It never fills gaps with skills learned before installation.
function Actions:UpgradeNow()
    if InCombatLockdown() then ns.Print("请脱战后再扫描升级。"); return false end
    if not CursorEmpty() then ns.Print("请先放下鼠标上的物品或技能。"); return false end
    local families, byID = ReadSpellbook()
    local changes = {}
    local upgraded = Upgrade(families, byID, nil, changes, true)
    SaveChanges(changes)
    ns.Print(upgraded > 0 and ("已升级 %d 个技能按钮；受保护槽位保持不变。"):format(upgraded)
        or "没有需要升级的技能按钮（受保护槽位已跳过）。")
    return true
end

function Actions:Undo()
    if InCombatLockdown() then ns.Print("请脱战后再撤销。"); return false end
    if not CursorEmpty() then ns.Print("请先放下鼠标上的物品或技能。"); return false end
    if #lastChanges == 0 then ns.Print("没有可以撤销的动作条改动。"); return false end
    local restored = 0
    for index = #lastChanges, 1, -1 do
        local change = lastChanges[index]
        if SpellAt(change.slot) == change.after and not Protected(change.slot) then
            if change.before then
                if PutSpell(change.slot, change.before, change.after) then restored = restored + 1 end
            else
                PickupAction(change.slot)
                if GetCursorInfo() == "spell" then ClearCursor() end
                if not HasAction(change.slot) then restored = restored + 1 end
            end
        end
    end
    lastChanges = {}
    ns.Print(("已撤销 %d 个技能按钮的改动；当前内容不同的槽位已跳过。"):format(restored))
    return true
end

function Actions:SetProtectedSlot(slot, protected)
    ns.db.protectedSlots[slot] = protected and true or nil
end

function Actions:IsProtectedSlot(slot)
    return Protected(slot)
end

-- Read-only helpers and a batch entry point for the isolated WoW API mock tests.
Actions.ReadSpellbook = ReadSpellbook
Actions.VisibleSlots = VisibleSlots
Actions.ProcessPending = Process
