local iconTexture = "Interface\\Icons\\INV_Misc_Gear_01"

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon then
        AddonCompartmentFrame:RegisterAddon({
            text = "TinyUI 设置中心",
            icon = iconTexture,
            func = TinyUI.Toggle,
        })
        return
    end

    local minimap = Minimap
    if not minimap then return end

    TinyUIDB = type(TinyUIDB) == "table" and TinyUIDB or {}
    local angle = type(TinyUIDB.minimapAngle) == "number" and TinyUIDB.minimapAngle or 200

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

    local function Place()
        local radians = math.rad(angle)
        local x, y = math.cos(radians), math.sin(radians)
        if GetMinimapShape and GetMinimapShape() == "SQUARE" then
            local edge = math.max(math.abs(x), math.abs(y))
            x, y = x / edge, y / edge
        end
        button:SetPoint("CENTER", minimap, "CENTER",
            x * (minimap:GetWidth() / 2 + 4), y * (minimap:GetHeight() / 2 + 4))
    end

    local function Drag()
        local mx, my = minimap:GetCenter()
        if not mx then return end
        local x, y = GetCursorPosition()
        local scale = minimap:GetEffectiveScale()
        angle = math.deg(math.atan2(y / scale - my, x / scale - mx)) % 360
        TinyUIDB.minimapAngle = angle
        Place()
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

    minimap:HookScript("OnSizeChanged", Place)
    hooksecurefunc(minimap, "SetMaskTexture", function()
        -- BasicMinimap publishes its new shape after changing the mask.
        C_Timer.After(0, Place)
    end)
    Place()
end)
