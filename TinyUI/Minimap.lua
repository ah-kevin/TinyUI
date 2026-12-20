local iconTexture = "Interface\\Icons\\INV_Misc_Gear_01"

local function Loaded(name)
    local _, loaded = C_AddOns.IsAddOnLoaded(name)
    return loaded
end

local function Unavailable(name)
    if not C_AddOns.DoesAddOnExist(name) then return "未安装" end
    local guid = UnitGUID("player")
    if issecretvalue and issecretvalue(guid) then return "角色信息暂不可用" end
    if C_AddOns.GetAddOnEnableState(name, guid) == Enum.AddOnEnableState.None then
        return "已禁用"
    end
    if not Loaded(name) then return "未加载" end
end

local function Place(button, angle, offset)
    local radians = math.rad(tonumber(angle) or 200)
    local x, y = math.cos(radians), math.sin(radians)
    if GetMinimapShape and GetMinimapShape() == "SQUARE" then
        local edge = math.max(math.abs(x), math.abs(y))
        x, y = x / edge, y / edge
    end
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER",
        x * (Minimap:GetWidth() / 2 + offset), y * (Minimap:GetHeight() / 2 + offset))
end

-- 1.4.14 applies these before SavedVariables load. Its native size helper is
-- private. Restore the masked artwork as well as the hit box, without running
-- /qi minimap (which would invert the saved flag).
local cleaner
local function PlaceCleaner()
    if cleaner then Place(cleaner, QuestItemCleanerDB.minimapAngle, 0) end
end

local function Inset(region, amount)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", cleaner, "TOPLEFT", amount, -amount)
    region:SetPoint("BOTTOMRIGHT", cleaner, "BOTTOMRIGHT", -amount, amount)
end

-- 1.4.14 creates this unnamed toggle with the medium label before the
-- saved settings are available. Match only that button using its own locale.
local function RestoreCleanerLabel(key)
    if not QuestItemCleanerFrame or not QIC_L or not QIC_L.btn_minimap_size_med then return end
    local label = QuestItemCleanerDB.minimapHidden and QIC_L.btn_minimap_size_hidden
        or key == "large" and QIC_L.btn_minimap_size_large
        or key == "small" and QIC_L.btn_minimap_size_small
    if not label then return end
    for _, child in ipairs({ QuestItemCleanerFrame:GetChildren() }) do
        if child.GetText and child:GetText() == QIC_L.btn_minimap_size_med then
            child:SetText(label)
            return
        end
    end
end

local function RestoreCleaner()
    if cleaner or not Loaded("QuestItemCleaner") or not QuestItemCleanerMinimapButton
        or type(QuestItemCleanerDB) ~= "table"
        or C_AddOns.GetAddOnMetadata("QuestItemCleaner", "Version") ~= "1.4.14" then return end
    cleaner = QuestItemCleanerMinimapButton
    local key = QuestItemCleanerDB.minimapSize
    local size = key == "small" and 24 or key == "large" and 38 or 31
    local inset = key == "small" and 2 or key == "large" and 4 or 3
    cleaner:SetSize(size, size)
    if cleaner.bgMask and size ~= 31 then
        Inset(cleaner.bgMask, inset)
        for _, region in ipairs({ cleaner:GetRegions() }) do
            if region.GetNumMaskTextures and region:GetNumMaskTextures() > 0 then
                if region:GetDrawLayer() == "ARTWORK" then
                    region:SetSize(size - 6, size - 6)
                elseif region:GetPoint() == "TOPLEFT" then
                    Inset(region, inset)
                end
            end
        end
    end
    PlaceCleaner()
    cleaner:HookScript("OnDragStop", PlaceCleaner)
    cleaner:SetShown(not QuestItemCleanerDB.minimapHidden)
    RestoreCleanerLabel(key)
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name == "QuestItemCleaner" then
            self:UnregisterEvent(event)
            RestoreCleaner()
        end
        return
    end
    self:UnregisterEvent("PLAYER_LOGIN")
    if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon then
        AddonCompartmentFrame:RegisterAddon({
            text = "TinyUI 设置中心",
            icon = iconTexture,
            func = TinyUI.Toggle,
        })
    end

    local minimap = Minimap
    if not minimap then return end

    TinyUIDB = type(TinyUIDB) == "table" and TinyUIDB or {}
    if Loaded("QuestItemCleaner") then
        RestoreCleaner()
    elseif C_AddOns.DoesAddOnExist("QuestItemCleaner") then
        self:RegisterEvent("ADDON_LOADED")
    end

    local button = CreateFrame("Button", "TinyUIMinimapButton", minimap)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(minimap:GetFrameLevel() + 8)
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetSize(22, 22)
    background:SetPoint("CENTER")

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(iconTexture)
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER")
    icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(54, 54)
    border:SetPoint("TOPLEFT")

    local function Reposition()
        Place(button, TinyUIDB.minimapAngle, 4)
        PlaceCleaner()
    end

    local function Drag()
        local mx, my = minimap:GetCenter()
        if not mx then return end
        local x, y = GetCursorPosition()
        local scale = minimap:GetEffectiveScale()
        TinyUIDB.minimapAngle = math.deg(math.atan2(y / scale - my, x / scale - mx)) % 360
        Place(button, TinyUIDB.minimapAngle, 4)
    end

    button:SetScript("OnMouseDown", function(b)
        b.dragged = nil
    end)
    button:SetScript("OnClick", function(b)
        if not b.dragged then TinyUI.Toggle() end
    end)
    button:SetScript("OnDragStart", function(b)
        b.dragged = true
        GameTooltip:Hide()
        b:SetScript("OnUpdate", Drag)
    end)
    button:SetScript("OnDragStop", function(b)
        Drag()
        b:SetScript("OnUpdate", nil)
    end)
    button:SetScript("OnHide", function(b)
        b:SetScript("OnUpdate", nil)
    end)
    button:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_LEFT")
        GameTooltip:SetText("TinyUI 设置中心")
        GameTooltip:AddLine("左键打开或关闭（/tui）", 1, 1, 1)
        GameTooltip:AddLine("按住左键拖动图标", 0.7, 0.74, 0.78)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    minimap:HookScript("OnSizeChanged", Reposition)
    hooksecurefunc(minimap, "SetMaskTexture", function()
        -- BasicMinimap publishes its new shape after changing the mask.
        C_Timer.After(0, Reposition)
    end)
    Reposition()
    button:SetShown(not TinyUIDB.minimapHidden)
end)

-- Resolve the active database on every action. In particular, the zhCN
-- Experience Forever patch can switch AceDB instances without a reload.
local function Experience()
    local ace = LibStub and LibStub("AceAddon-3.0", true)
    return ace and ace:GetAddon("ExperienceForever", true)
end

local function Registered(name)
    local icons = LibStub and LibStub("LibDBIcon-1.0", true)
    return icons and icons:IsRegistered(name)
end

local entries = {
    {
        name = "TinyUI", title = "TinyUI", detail = "设置中心 · /tui · 账号共享",
        read = function()
            if TinyUIMinimapButton then return not TinyUIDB.minimapHidden end
        end,
        write = function(show)
            TinyUIDB.minimapHidden = not show or nil
            TinyUIMinimapButton:SetShown(show)
        end,
        open = function() TinyUI.OpenPage("overview") end,
    },
    {
        name = "QuestItemCleaner", title = "QuestItemCleaner", detail = "任务物品管理 · /qi · 账号共享",
        command = "QUESTITEMCLEANER", dialog = "QuestItemCleanerFrame",
        read = function()
            if QuestItemCleanerMinimapButton and QuestItemCleanerDB and SlashCmdList.QUESTITEMCLEANER then
                return not QuestItemCleanerDB.minimapHidden
            end
        end,
        write = function() SlashCmdList.QUESTITEMCLEANER("minimap") end,
    },
    {
        name = "ExperienceForever", title = "Experience Forever", detail = "经验条 · /ef · 当前配置",
        command = "ACECONSOLE_EF",
        read = function()
            local addon = Experience()
            if addon and addon.MinimapButton and addon.db and addon.db.global.minimap then
                return not addon.db.global.minimap.hide
            end
        end,
        write = function(show)
            local addon = Experience()
            addon.db.global.minimap.hide = not show
            addon.MinimapButton:SetShown(show)
        end,
    },
    {
        name = "ForeverBestiaryPetHunter", title = "Forever Bestiary (Pet Hunter)",
        detail = "猎人宠物图鉴 · /bestiary · 账号共享",
        command = "FBPETHUNTER", dialog = "FBPetHunterFrame",
        read = function()
            local opts = ForeverBestiaryPetHunterDB and ForeverBestiaryPetHunterDB.opts
            if opts and FBPetHunterMinimapButton and SlashCmdList.FBPETHUNTER then
                return not not opts.minimap
            end
        end,
        write = function() SlashCmdList.FBPETHUNTER("minimap") end,
    },
    {
        name = "DBM-Core", title = "DBM", detail = "首领提醒 · /dbm · 账号共享",
        command = "DEADLYBOSSMODS", dialog = "DBM_GUI_OptionsFrame",
        read = function()
            if DBM and DBM.ToggleMinimapButton and DBM_MinimapIcon and Registered("DBM") then
                return not DBM_MinimapIcon.hide
            end
        end,
        write = function() DBM:ToggleMinimapButton() end,
    },
    {
        name = "Questie", title = "Questie", detail = "任务追踪 · /questie · 当前配置",
        command = "ACECONSOLE_QUESTIE",
        read = function()
            local profile = Questie and Questie.db and Questie.db.profile
            local icon = QuestieLoader and QuestieLoader:ImportModule("MinimapIcon")
            if profile and profile.minimap and Registered("Questie") and icon and icon.Toggle then
                return not profile.minimap.hide
            end
        end,
        write = function(show) QuestieLoader:ImportModule("MinimapIcon").Toggle(show) end,
    },
}

local rowIcons = { 10, 7, 8, 3, 2, 9 }

TinyUI.RegisterPage("minimap", "小地图按钮", function(parent)
    local ui = TinyUI.UI
    ui.Header(parent, "小地图按钮", "沿用各插件配置", "隐藏按钮后仍可从这里打开插件。输入 /tui 可随时返回设置中心。")
    local rows = {}
    for index, entry in ipairs(entries) do
        local row = ui.Panel(parent, 12, 74 + (index - 1) * 87, 680, 78)
        local icon = ui.Icon(row, rowIcons[index], 25)
        icon:SetPoint("LEFT", 15, 0)
        icon:SetVertexColor(0.44, 0.80, 0.78)
        ui.Label(row, entry.title, 55, 16, 282)
        ui.Label(row, entry.detail, 55, 42, 282, "muted")
        local status = ui.Label(row, "", 345, 31, 98, "muted")
        local refresh
        local check = ui.Check(row, "显示", 445, 26, function(self)
            -- Native toggle-only handlers must never run against stale UI state.
            if not Unavailable(entry.name) then
                local current = entry.read()
                local desired = not not self:GetChecked()
                if current ~= nil and current ~= desired then entry.write(desired) end
            end
            refresh()
        end)
        local open = ui.Button(row, entry.open and "插件总览" or "打开面板", 552, 25, 112, function()
            if Unavailable(entry.name) then return end
            if entry.open then return entry.open() end
            local handler = SlashCmdList[entry.command]
            if not handler then return end
            TinyUI.Close()
            local dialog = entry.dialog and _G[entry.dialog]
            if dialog and dialog:IsVisible() then dialog:Raise() else handler("") end
        end)
        refresh = function()
            local reason = Unavailable(entry.name)
            local shown
            if not reason then shown = entry.read() end
            status:SetText(reason or (shown == nil and "按钮未就绪" or ""))
            check:SetEnabled(shown ~= nil)
            check:SetChecked(shown == true)
            open:SetAvailable(not reason and (entry.open ~= nil or type(SlashCmdList[entry.command]) == "function"),
                reason or "面板未就绪")
        end
        rows[index] = refresh
    end
    return function()
        for _, refresh in ipairs(rows) do refresh() end
    end
end)
