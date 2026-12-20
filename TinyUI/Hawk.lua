-- Adapted locally from Summon Hawk Timer 0.2.3 by Rollock (svartkopp).
-- https://www.curseforge.com/wow/addons/summon-hawk-timer/files/9777590
-- All rights reserved by the original author.
local _, class = UnitClass("player")
if class ~= "HUNTER" then return end

local ADDON_TITLE = "召唤雄鹰计时"
local HAWK_DURATION = 18
local MAX_HAWKS = 2
local HAWK_ICON = 132158
local HAWK_SPELL = 1293241
local HAWK_RANKS = { HAWK_SPELL, 1293525, 1293526, 1293527 }
local castSpells = {}
for _, spell in ipairs(HAWK_RANKS) do castSpells[spell] = true end
local summonSpells = { [1293248] = true, [1312639] = true }
local PREVIEW_TIMERS = { { remaining = 6, duration = 18 }, { remaining = 14, duration = 18 } }
local PANEL_WIDTH, HEADER_HEIGHT, ROW_HEIGHT = 206, 34, 24
local PREVIEW_HEIGHT = HEADER_HEIGHT + MAX_HAWKS * ROW_HEIGHT
local ICON_LEFT, ICON_TOP, ICON_SIZE = 6, -5, 24
local MIN_SIZE, MAX_SIZE, DEFAULT_SIZE = 60, 160, 100
local DEFAULT_X, DEFAULT_TOP = 250, -26

local function IsSecret(value)
    return issecretvalue and issecretvalue(value)
end

local function ReadSummons(now)
    local results = {}
    local count = GetNumTotemSlots and GetNumTotemSlots() or MAX_TOTEMS or 4
    if IsSecret(count) or count < 1 then return nil end
    local name = C_Spell.GetSpellName(HAWK_SPELL)
    for slot = 1, count do
        local active, slotName, startTime, duration, icon, _, spell = GetTotemInfo(slot)
        if IsSecret(active) then return nil end
        if active then
            local isHawk = not IsSecret(spell) and (castSpells[spell] or summonSpells[spell])
            if not isHawk then
                if IsSecret(slotName) or IsSecret(icon) or IsSecret(duration) then return nil end
                -- Some builds do not return the summon's spell ID.
                isHawk = (name and slotName == name)
                    or (icon == HAWK_ICON and duration and math.abs(duration - HAWK_DURATION) < 1)
            end
            if isHawk then
                if IsSecret(startTime) or IsSecret(duration) then return nil end
                if startTime and duration and duration > 0 and startTime + duration > now then
                    results[#results + 1] = { expires = startTime + duration, duration = duration }
                end
            end
        end
    end
    return results
end

local panel = CreateFrame("Frame", "TinyUIHawkFrame", UIParent)
panel:SetSize(PANEL_WIDTH, HEADER_HEIGHT)
panel:SetClampedToScreen(true)
panel:SetMovable(true)
panel:RegisterForDrag("LeftButton")
panel:EnableMouse(false)
panel:Hide()

local backdrop = panel:CreateTexture(nil, "BACKGROUND")
backdrop:SetAllPoints()
backdrop:SetColorTexture(0.055, 0.075, 0.09, 0.95)

local icon = panel:CreateTexture(nil, "ARTWORK")
icon:SetPoint("TOPLEFT", ICON_LEFT, ICON_TOP)
icon:SetSize(ICON_SIZE, ICON_SIZE)
icon:SetTexture(HAWK_ICON)

local cooldown = CreateFrame("Cooldown", "TinyUIHawkCooldown", panel, "CooldownFrameTemplate")
cooldown:SetAllPoints(icon)
cooldown:EnableMouse(false)
cooldown:SetDrawEdge(false)
cooldown:SetDrawSwipe(true)
cooldown:SetHideCountdownNumbers(false)
if cooldown.SetMinimumCountdownDuration then cooldown:SetMinimumCountdownDuration(0) end

local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("LEFT", icon, "RIGHT", 6, 0)
title:SetText("召唤雄鹰")

local counter = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
counter:SetPoint("TOPRIGHT", -7, -11)

local bars = {}
for index = 1, MAX_HAWKS do
    local bar = CreateFrame("StatusBar", nil, panel)
    bar:SetSize(192, 20)
    bar:SetPoint("TOPLEFT", 7, -HEADER_HEIGHT - (index - 1) * ROW_HEIGHT)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    local background = bar:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.12, 0.16, 0.20, 1)
    local label = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", 5, 0)
    label:SetText("雄鹰 " .. index)
    bar.time = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    bar.time:SetPoint("RIGHT", -5, 0)
    bars[index] = bar
end

local timers = {}
local knownSummonSlots = false
local db, moving, dragging, inCombat, settingsOpen
local castButton, castSpell
local syncSettings, displayedCount
local accumulated = 0

local function CanMove()
    return not inCombat and not InCombatLockdown()
end

local function IsPreview()
    return moving or dragging or (settingsOpen and CanMove())
end

local function UpdateControls()
    local movable = panel:IsShown() and CanMove()
    local shiftHeld = IsShiftKeyDown()
    panel:EnableMouse(movable and (moving or dragging or shiftHeld) and true or false)
    if castButton and CanMove() and castButton:IsShown() then
        castButton:Hide()
    end
end

local function RefreshCooldown()
    if castSpell and C_Spell.GetSpellCooldownDuration then
        -- The native cooldown widget can display restricted durations without reading them in Lua.
        local duration = C_Spell.GetSpellCooldownDuration(castSpell, true)
        if IsSecret(duration) or duration then
            cooldown:SetCooldownFromDurationObject(duration, true)
            return
        end
    end
    cooldown:Clear()
end

local function TrimTimers(now)
    table.sort(timers, function(a, b) return a.expires < b.expires end)
    while timers[1] and (timers[1].expires <= now or #timers > MAX_HAWKS) do
        table.remove(timers, 1)
    end
end

local function SyncSummons(now)
    if not castSpell then return false end
    local ok, summons = pcall(ReadSummons, now)
    if not ok or not summons or (#summons == 0 and not knownSummonSlots) then return false end
    knownSummonSlots = true
    timers = summons
    TrimTimers(now)
    return true
end

local function Render(now)
    if not castSpell then
        panel:Hide()
        UpdateControls()
        return
    end
    TrimTimers(now)
    local preview = IsPreview()
    local displayed = preview and PREVIEW_TIMERS or timers
    local count = #displayed
    local countLabel = preview and "预览" or count
    if countLabel ~= displayedCount then
        displayedCount = countLabel
        counter:SetText(preview and "预览" or ("在场 %d/%d"):format(count, MAX_HAWKS))
        panel:SetHeight(HEADER_HEIGHT + count * ROW_HEIGHT)
    end
    for index, bar in ipairs(bars) do
        local timer = displayed[index]
        if timer then
            local remaining = timer.remaining or timer.expires - now
            bar:SetMinMaxValues(0, timer.duration)
            bar:SetValue(remaining)
            if remaining <= 3 then
                bar:SetStatusBarColor(0.83, 0.49, 0.17)
            else
                bar:SetStatusBarColor(0.14, 0.54, 0.59)
            end
            local seconds = math.ceil(remaining)
            if bar.seconds ~= seconds then
                bar.seconds = seconds
                bar.time:SetText(("%d 秒"):format(seconds))
            end
        end
        bar:SetShown(timer ~= nil)
    end
    local shown = preview or (inCombat and not UnitIsDeadOrGhost("player"))
    panel:SetShown(shown)
    UpdateControls()
end

panel:SetScript("OnUpdate", function(_, elapsed)
    if #timers == 0 or IsPreview() then return end
    accumulated = accumulated + elapsed
    if accumulated < 0.10 then return end
    accumulated = 0
    Render(GetTime())
end)

local function GetLayoutBounds()
    local scale = db.size / DEFAULT_SIZE
    local halfWidth, halfHeight = UIParent:GetWidth() / 2, UIParent:GetHeight() / 2
    local maxX = math.max(0, math.floor(halfWidth - PANEL_WIDTH * scale / 2))
    local maxTop = math.floor(halfHeight)
    local minTop = math.min(maxTop, math.ceil(-halfHeight + PREVIEW_HEIGHT * scale))
    return scale, maxX, minTop, maxTop
end

local function PositionPanel()
    local scale, maxX, minTop, maxTop = GetLayoutBounds()
    local left = math.max(-maxX, math.min(maxX, db.x or DEFAULT_X)) / scale - PANEL_WIDTH / 2
    local top = math.max(minTop, math.min(maxTop, db.top)) / scale
    panel:SetScale(scale)
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", UIParent, "CENTER", left, top)
    if castButton and not InCombatLockdown() then
        castButton:SetScale(scale)
        castButton:ClearAllPoints()
        castButton:SetPoint("TOPLEFT", UIParent, "CENTER", left + ICON_LEFT, top + ICON_TOP)
    end
end

local function ConfigureCastButton()
    if InCombatLockdown() then return end
    if not castButton and castSpell then
        -- An independent secure button leaves the timer panel free to resize in combat.
        castButton = CreateFrame("Button", "TinyUIHawkCastButton", UIParent,
            "SecureActionButtonTemplate,SecureHandlerStateTemplate")
        castButton:SetFrameStrata("HIGH")
        castButton:SetSize(ICON_SIZE, ICON_SIZE)
        castButton:EnableMouse(true)
        castButton:RegisterForClicks("LeftButtonUp")
        castButton:SetAttribute("useOnKeyDown", false)
        castButton:SetAttribute("type1", "spell")
        castButton:SetAttribute("shift-type1", "none")
        castButton:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight")
        castButton:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText("召唤雄鹰")
            GameTooltip:AddLine("左键施放")
            GameTooltip:Show()
        end)
        castButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
        castButton:SetAttribute("_onstate-hawkcombat", [[
            if newstate == "fight" and self:GetAttribute("spell") then
                self:Show()
            else
                self:Hide()
            end
        ]])
        RegisterStateDriver(castButton, "hawkcombat", "[combat,@player,nodead] fight; idle")
    end
    if castButton then
        castButton:SetAttribute("spell", castSpell)
        if not castSpell then castButton:Hide() end
    end
    PositionPanel()
end

local function FinishDrag(save)
    if not dragging then return end
    panel:StopMovingOrSizing()
    panel:SetUserPlaced(false)
    dragging = false
    if save then
        local left, top = panel:GetLeft(), panel:GetTop()
        local parentX, parentY = UIParent:GetCenter()
        if left and top and parentX and parentY then
            local scale = panel:GetScale()
            db.x = (left + PANEL_WIDTH / 2) * scale - parentX
            db.top = top * scale - parentY
        end
    end
    PositionPanel()
    if syncSettings then syncSettings() end
    Render(GetTime())
end

local function RefreshHawkSpell()
    castSpell = nil
    if db.enabled then
        for index = #HAWK_RANKS, 1, -1 do
            local spell = HAWK_RANKS[index]
            if C_SpellBook.IsSpellKnown(spell, Enum.SpellBookSpellBank.Player) then
                castSpell = spell
                break
            end
        end
    end
    if not castSpell then
        timers = {}
        knownSummonSlots = false
        moving = false
        FinishDrag(false)
    end
    ConfigureCastButton()
    RefreshCooldown()
end

panel:SetScript("OnDragStart", function()
    if not CanMove() or not (moving or IsShiftKeyDown()) then return end
    dragging = true
    Render(GetTime())
    panel:StartMoving()
end)
panel:SetScript("OnDragStop", function() FinishDrag(true) end)

local events = CreateFrame("Frame")

local function ApplyEnabled()
    events:UnregisterAllEvents()
    -- The toggle must also lock and unlock while the tracker is disabled.
    events:RegisterEvent("PLAYER_REGEN_DISABLED")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    if db.enabled then
        events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
        events:RegisterEvent("PLAYER_TOTEM_UPDATE")
        events:RegisterEvent("PLAYER_ENTERING_WORLD")
        events:RegisterEvent("PLAYER_DEAD")
        events:RegisterEvent("PLAYER_ALIVE")
        events:RegisterEvent("PLAYER_UNGHOST")
        events:RegisterEvent("SPELLS_CHANGED")
        events:RegisterEvent("PLAYER_TALENT_UPDATE")
        events:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
        events:RegisterEvent("DISPLAY_SIZE_CHANGED")
        events:RegisterEvent("MODIFIER_STATE_CHANGED")
        events:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    end
    RefreshHawkSpell()
    local now = GetTime()
    SyncSummons(now)
    Render(now)
    if syncSettings then syncSettings() end
end

local function BuildSettings(options)
    local function Label(text, y, font)
        local line = options:CreateFontString(nil, "ARTWORK", font or "GameFontHighlight")
        line:SetPoint("TOPLEFT", 20, y)
        line:SetText(text)
        return line
    end

    Label(ADDON_TITLE, -16, "GameFontNormalLarge")
    Label("战斗中左键点击技能图标施放召唤雄鹰。每只雄鹰单独倒计时。", -48, "GameFontHighlightSmall")
    local enabled = CreateFrame("CheckButton", nil, options, "UICheckButtonTemplate")
    enabled:SetPoint("TOPLEFT", 16, -74)
    local caption = enabled:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    caption:SetPoint("LEFT", enabled, "RIGHT", 2, 0)
    caption:SetText("启用召唤雄鹰计时")
    enabled:SetHitRectInsets(0, -caption:GetStringWidth() - 2, 0, 0)
    enabled:SetScript("OnClick", function(self)
        if not CanMove() then
            syncSettings()
            return
        end
        db.enabled = not not self:GetChecked()
        ApplyEnabled()
    end)

    local reset = CreateFrame("Button", nil, options, "UIPanelButtonTemplate")
    reset:SetPoint("TOPLEFT", 210, -76)
    reset:SetSize(130, 26)
    reset:SetText("重置位置和大小")
    reset:SetScript("OnClick", function()
        if not CanMove() or not db.enabled then return end
        FinishDrag(false)
        db.size, db.x, db.top = DEFAULT_SIZE, DEFAULT_X, DEFAULT_TOP
        PositionPanel()
        syncSettings()
    end)
    local hint = Label("", -117, "GameFontHighlightSmall")

    local syncing = false
    local function AddSlider(title, key, y, valueFormat)
        local label = Label("", y)
        local slider = CreateFrame("Slider", nil, options)
        slider:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -4)
        slider:SetSize(320, 22)
        slider:SetOrientation("HORIZONTAL")
        slider:SetValueStep(1)
        slider:SetObeyStepOnDrag(true)
        slider:EnableMouse(true)

        local track = slider:CreateTexture(nil, "BACKGROUND")
        track:SetPoint("LEFT", 6, 0)
        track:SetPoint("RIGHT", -6, 0)
        track:SetHeight(4)
        track:SetColorTexture(0.30, 0.55, 0.57, 1)
        local thumb = slider:CreateTexture(nil, "ARTWORK")
        thumb:SetTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
        thumb:SetSize(22, 22)
        slider:SetThumbTexture(thumb)

        local function UpdateLabel(value)
            label:SetText(title .. "  " .. valueFormat:format(value))
        end
        slider:SetScript("OnValueChanged", function(_, value)
            if syncing or not CanMove() or not db.enabled then return end
            UpdateLabel(value)
            db[key] = value
            PositionPanel()
            if key == "size" then syncSettings() end
        end)
        return slider, UpdateLabel
    end

    local size, sizeLabel = AddSlider("计时框大小", "size", -158, "%.0f%%")
    local horizontal, horizontalLabel = AddSlider("水平位置", "x", -222, "%+.0f")
    local vertical, verticalLabel = AddSlider("垂直位置", "top", -286, "%+.0f")

    syncSettings = function()
        if not settingsOpen or not db then return end
        syncing = true
        local editable = CanMove() and db.enabled
        enabled:SetChecked(db.enabled)
        enabled:SetEnabled(CanMove())
        reset:SetEnabled(editable)
        if not CanMove() then
            hint:SetText("战斗中无法修改设置，请在脱战后调整。")
        elseif not db.enabled then
            hint:SetText("计时已关闭。重新启用后会保留当前位置和大小。")
        elseif not castSpell then
            hint:SetText("当前天赋未学会召唤雄鹰，学会后自动显示计时框。")
        else
            hint:SetText("按住 Shift 拖动预览框可调整位置。关闭设置后，仅在战斗中显示。")
        end
        panel:SetFrameStrata(editable and "TOOLTIP" or "MEDIUM")
        local _, maxX, minTop, maxTop = GetLayoutBounds()
        size:SetEnabled(editable)
        horizontal:SetEnabled(editable)
        vertical:SetEnabled(editable)
        size:SetMinMaxValues(MIN_SIZE, MAX_SIZE)
        horizontal:SetMinMaxValues(-maxX, maxX)
        vertical:SetMinMaxValues(minTop, maxTop)
        size:SetValue(db.size)
        horizontal:SetValue(math.max(-maxX, math.min(maxX, db.x or DEFAULT_X)))
        vertical:SetValue(math.max(minTop, math.min(maxTop, db.top)))
        sizeLabel(size:GetValue())
        horizontalLabel(horizontal:GetValue())
        verticalLabel(vertical:GetValue())
        syncing = false
    end
    options:SetScript("OnHide", function()
        settingsOpen = false
        FinishDrag(true)
        panel:SetFrameStrata("MEDIUM")
        Render(GetTime())
    end)
    return function()
        settingsOpen = true
        moving = false
        syncSettings()
        Render(GetTime())
    end
end

local function HawkCommand(command)
    command = (command or ""):lower():match("^%s*(.-)%s*$")
    if command == "" then
        TinyUI.OpenPage("hawk")
    elseif command ~= "move" and command ~= "lock" then
        print("召唤雄鹰计时  /hawk 打开设置，/hawk move 移动计时框，/hawk lock 锁定位置。")
    elseif not CanMove() then
        print("召唤雄鹰计时  请在脱战后移动或锁定计时框。")
    elseif not db.enabled then
        print("召唤雄鹰计时  输入 /hawk 打开设置并启用计时。")
    elseif not castSpell then
        print("召唤雄鹰计时  当前天赋未学会召唤雄鹰。")
    else
        moving = command == "move"
        if not moving then FinishDrag(true) end
        Render(GetTime())
    end
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, _, _, spell)
    local now = GetTime()
    if event == "PLAYER_LOGIN" then
        db = type(TinyUIHawkDB) == "table" and TinyUIHawkDB or {}
        TinyUIHawkDB = db
        db.enabled = db.enabled ~= false
        db.size = math.max(MIN_SIZE, math.min(MAX_SIZE, tonumber(db.size) or DEFAULT_SIZE))
        db.x = tonumber(db.x) or DEFAULT_X
        db.top = tonumber(db.top) or DEFAULT_TOP
        inCombat = UnitAffectingCombat("player")
        PositionPanel()
        TinyUI.RegisterPage("hawk", ADDON_TITLE, BuildSettings)
        SLASH_TINYUIHAWK1 = "/hawk"
        SlashCmdList.TINYUIHAWK = HawkCommand
        ApplyEnabled()
        return
    elseif event == "MODIFIER_STATE_CHANGED" then
        UpdateControls()
        return
    elseif event == "SPELL_UPDATE_COOLDOWN" then
        RefreshCooldown()
        return
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if not castSpell or IsSecret(spell) or not castSpells[spell] then return end
        -- Prefer the actual summon and its arrival time. Use the cast if summon data is unavailable.
        if not SyncSummons(now) then
            timers[#timers + 1] = { expires = now + HAWK_DURATION, duration = HAWK_DURATION }
        end
    elseif event == "PLAYER_DEAD" then
        timers = {}
    elseif event == "PLAYER_ENTERING_WORLD" then
        timers = {}
        knownSummonSlots = false
        inCombat = UnitAffectingCombat("player")
        RefreshHawkSpell()
        SyncSummons(now)
    else
        if event == "PLAYER_REGEN_DISABLED" then
            inCombat = true
            moving = false
            FinishDrag(false)
            if syncSettings then syncSettings() end
        elseif event == "PLAYER_REGEN_ENABLED" then
            inCombat = false
            RefreshHawkSpell()
            if syncSettings then syncSettings() end
        elseif event == "SPELLS_CHANGED" or event == "PLAYER_TALENT_UPDATE" or event == "ACTIVE_TALENT_GROUP_CHANGED" then
            RefreshHawkSpell()
            if syncSettings then syncSettings() end
        elseif event == "DISPLAY_SIZE_CHANGED" and not InCombatLockdown() and not dragging then
            PositionPanel()
            if syncSettings then syncSettings() end
        end
        SyncSummons(now)
    end
    Render(now)
end)
