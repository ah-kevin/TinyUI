local _, ns = ...
local function CreateDisplay(parent, name)
    local frame = CreateFrame("Frame", name, parent)
    frame:Hide()
    frame:SetSize(320, 30)

    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    local accent = frame:CreateTexture(nil, "BORDER")
    accent:SetPoint("TOPLEFT", 0, 0)
    accent:SetPoint("BOTTOMLEFT", 0, 0)
    accent:SetWidth(2)
    accent:SetColorTexture(0.7, 0.55, 0.3, 0.75)
    local text = frame:CreateFontString(nil, "OVERLAY")
    text:SetPoint("LEFT", 12, 0)
    text:SetJustifyH("LEFT")
    text:SetTextColor(1, 1, 1)

    return { frame = frame, background = background, accent = accent, text = text }
end

local display = CreateDisplay(UIParent, "TinyPerfDisplay")
local frame = display.frame
local preview
ns.frame = frame
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:RegisterForDrag("LeftButton")

local defaults = {
    fontSize = 16, background = 0.45, interval = 1,
    fps = true, home = true, world = true, clock = true, colors = true, locked = false,
    corner = "TOPLEFT", x = 50, y = -42,
}
ns.defaults = defaults

local function ValueColor(value, latency)
    if not TinyPerfDB.colors then return "fff1f0ec" end
    if (latency and value >= 200) or (not latency and value < 30) then return "ffff7777" end
    if (latency and value >= 100) or (not latency and value < 60) then return "ffffce75" end
    return "fff1f0ec"
end

local function ApplyAppearance(view, db)
    if view.fontSize ~= db.fontSize then
        local font = GetLocale() == "zhCN" and "Fonts\\ARKai_T.ttf" or STANDARD_TEXT_FONT
        if not view.text:SetFont(font or "Fonts\\FRIZQT__.TTF", db.fontSize, "OUTLINE") then
            view.text:SetFontObject(GameFontNormal)
        end
        view.frame:SetHeight(db.fontSize + 14)
        view.fontSize = db.fontSize
        view.lastText = nil
    end
    view.background:SetColorTexture(0.025, 0.03, 0.045, db.background)
    view.accent:SetAlpha(db.background > 0 and 1 or 0)
end

local function RenderText(view, value)
    if value == view.lastText then return end
    view.lastText = value
    view.text:SetText(value)
    view.frame:SetShown(value ~= "")
    if value == "" then return end
    local width = math.max(60, math.ceil(view.text:GetStringWidth()) + 24)
    if view.frame:GetWidth() ~= width then view.frame:SetWidth(width) end
end

function ns.CreatePreview(parent)
    preview = CreateDisplay(parent)
    preview.frame:SetScale(0.85)
    if TinyPerfDB then ApplyAppearance(preview, TinyPerfDB) end
    return preview.frame
end

function ns.Update()
    local parts = {}
    local function Add(label, value, latency)
        parts[#parts + 1] = string.format("|cffc9b78f%s|r |c%s%d|r%s", label, ValueColor(value, latency), value, latency and "|cff8e98a5 ms|r" or "")
    end
    if TinyPerfDB.fps then Add("FPS", math.floor(GetFramerate() + 0.5), false) end
    if TinyPerfDB.home or TinyPerfDB.world then
        local _, _, home, world = GetNetStats()
        if TinyPerfDB.home then Add("本地", home, true) end
        if TinyPerfDB.world then Add("世界", world, true) end
    end
    if TinyPerfDB.clock then
        parts[#parts + 1] = "|cffc9b78f时间|r |cfff1f0ec" .. date("%H:%M") .. "|r"
    end
    local value = table.concat(parts, "  |cff59616d│|r  ")
    RenderText(display, value)
    if preview and preview.frame:GetParent():IsVisible() then
        RenderText(preview, value ~= "" and value or "|cff8e98a5未开启任何显示内容|r")
    end
end

function ns.Apply(restartTimer)
    local db = TinyPerfDB
    if not db then return end
    ApplyAppearance(display, db)
    if preview then ApplyAppearance(preview, db) end
    frame:EnableMouse(not db.locked)
    frame:ClearAllPoints()
    frame:SetPoint(db.corner, UIParent, db.corner, db.x, db.y)
    ns.Update()
    local active = db.fps or db.home or db.world or db.clock
    if ns.ticker and (restartTimer or not active) then
        ns.ticker:Cancel()
        ns.ticker = nil
    end
    if active and not ns.ticker then ns.ticker = C_Timer.NewTicker(db.interval, ns.Update) end
end

function ns.Place(corner)
    TinyPerfDB.corner = corner
    TinyPerfDB.x = corner:find("LEFT") and 50 or -24
    TinyPerfDB.y = corner:find("TOP") and -42 or 24
    ns.Apply()
end

function ns.Reset()
    TinyPerfDB = {}
    for key, value in pairs(defaults) do TinyPerfDB[key] = value end
    TinyPerfDB.version = 2
    ns.Apply(true)
    if ns.RefreshSettings then ns.RefreshSettings() end
end

frame:SetScript("OnDragStart", function(self)
    if IsShiftKeyDown() and not TinyPerfDB.locked then
        self.dragging = true
        self:StartMoving()
    end
end)
frame:SetScript("OnDragStop", function(self)
    if not self.dragging then return end
    self:StopMovingOrSizing()
    self.dragging = nil
    local scale = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
    TinyPerfDB.corner = "TOPLEFT"
    TinyPerfDB.x = self:GetLeft() * scale
    TinyPerfDB.y = self:GetTop() * scale - UIParent:GetHeight()
    ns.Apply()
end)
frame:SetScript("OnEnter", function(self)
    if not IsShiftKeyDown() then return end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("TinyPerf", 0.79, 0.72, 0.56)
    GameTooltip:AddLine("Shift + 左键拖动；右键打开设置", 1, 1, 1)
    GameTooltip:Show()
end)
frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
frame:SetScript("OnMouseUp", function(_, button)
    if button == "RightButton" and ns.OpenSettings then ns.OpenSettings() end
end)

frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGOUT" then
        if ns.ticker then ns.ticker:Cancel() end
        ns.ticker = nil
        return
    end
    TinyPerfDB = type(TinyPerfDB) == "table" and TinyPerfDB or {}
    -- Move the first simple version into the aligned task-header preset once.
    if not TinyPerfDB.version then
        TinyPerfDB.corner, TinyPerfDB.x, TinyPerfDB.y = "TOPLEFT", 50, -42
    end
    for key, value in pairs(defaults) do
        if type(TinyPerfDB[key]) ~= type(value) then TinyPerfDB[key] = value end
    end
    TinyPerfDB.fontSize = math.max(12, math.min(28, TinyPerfDB.fontSize))
    TinyPerfDB.background = math.max(0, math.min(0.8, TinyPerfDB.background))
    TinyPerfDB.interval = math.max(0.5, math.min(5, TinyPerfDB.interval))
    TinyPerfDB.version = 2
    ns.Apply(true)
end)

SLASH_TINYPERF1 = "/tinyperf"
SlashCmdList.TINYPERF = function(message)
    if message:lower():match("^%s*reset%s*$") then ns.Reset()
    elseif ns.OpenSettings then ns.OpenSettings() end
end
