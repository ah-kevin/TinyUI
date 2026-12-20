local iconTexture = "Interface\\Icons\\INV_Misc_Gear_01"

local function Loaded(name)
    local _, loaded = C_AddOns.IsAddOnLoaded(name)
    return loaded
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
