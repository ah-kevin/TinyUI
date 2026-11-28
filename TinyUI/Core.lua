local addonName = ...
local pages, orderedPages = {}, {}
local panel, sidebar, content, activePage
local panelWidth, panelHeight = 840, 680
local windowInset, columnGap = 16, 16
local api = {}
TinyUI = api

local function Fill(parent, layer, r, g, b, a)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetAllPoints()
    texture:SetColorTexture(r, g, b, a)
    return texture
end

local function SelectPage(page)
    if activePage then
        activePage.view:Hide()
        activePage.marker:Hide()
        activePage.label:SetTextColor(0.72, 0.75, 0.79)
    end
    if not page.view then
        page.view = CreateFrame("Frame", nil, content)
        page.view:SetAllPoints()
        page.refresh = page.build(page.view)
    end
    activePage = page
    page.marker:Show()
    page.label:SetTextColor(1, 0.88, 0.64)
    page.view:Show()
end

local function AddSidebarButton(page, index)
    local button = CreateFrame("Button", nil, sidebar)
    local y = -34 - (index - 1) * 40
    button:SetPoint("TOPLEFT", 8, y)
    button:SetPoint("TOPRIGHT", -8, y)
    button:SetHeight(34)
    Fill(button, "HIGHLIGHT", 0.29, 0.32, 0.36, 0.45)

    local marker = Fill(button, "BACKGROUND", 0.29, 0.23, 0.16, 0.9)
    local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", 12, 0)
    label:SetTextColor(0.72, 0.75, 0.79)
    label:SetText(page.title)
    page.marker, page.label = marker, label
    marker:Hide()
    button:SetScript("OnClick", function() api.OpenPage(page.id) end)
end

local function FitPanel(self)
    local availableWidth = UIParent:GetWidth() - 2 * windowInset
    local availableHeight = UIParent:GetHeight() - 2 * windowInset
    if availableWidth > 0 and availableHeight > 0 then
        self:SetScale(math.min(1, availableWidth / panelWidth, availableHeight / panelHeight))
    end
end

local function BuildPanel()
    panel = CreateFrame("Frame", "TinyUISettingsWindow", UIParent)
    panel:Hide()
    panel:SetSize(panelWidth, panelHeight)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    Fill(panel, "BACKGROUND", 0.061, 0.068, 0.08, 0.99)
    table.insert(UISpecialFrames, panel:GetName())

    local header = CreateFrame("Frame", nil, panel)
    header:SetPoint("TOPLEFT")
    header:SetPoint("TOPRIGHT")
    header:SetHeight(60)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() panel:StartMoving() end)
    header:SetScript("OnDragStop", function() panel:StopMovingOrSizing() end)
    Fill(header, "BACKGROUND", 0.10, 0.11, 0.13, 1)

    local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 20, -14)
    title:SetText("TinyUI")
    local subtitle = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subtitle:SetPoint("BOTTOMLEFT", 21, 10)
    subtitle:SetTextColor(0.68, 0.72, 0.77)
    subtitle:SetText("无限服设置中心")
    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -10, -11)
    close:SetFrameLevel(header:GetFrameLevel() + 1)
    close:SetScript("OnClick", api.Close)

    sidebar = CreateFrame("Frame", nil, panel)
    sidebar:SetPoint("TOPLEFT", windowInset, -60 - windowInset)
    sidebar:SetPoint("BOTTOMLEFT", windowInset, windowInset)
    sidebar:SetWidth(178)
    Fill(sidebar, "BACKGROUND", 0.084, 0.094, 0.11, 1)
    local caption = sidebar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    caption:SetPoint("TOPLEFT", 18, -12)
    caption:SetText("设置")
    local version = sidebar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    version:SetPoint("BOTTOMLEFT", 18, 14)
    version:SetTextColor(0.55, 0.60, 0.66)
    version:SetText("v" .. C_AddOns.GetAddOnMetadata(addonName, "Version"))

    content = CreateFrame("Frame", nil, panel)
    content:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", columnGap, 0)
    content:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -windowInset, windowInset)
    for index, page in ipairs(orderedPages) do
        AddSidebarButton(page, index)
    end
    panel:SetScript("OnShow", function(self)
        FitPanel(self)
        if activePage and activePage.refresh then activePage.refresh() end
    end)
    panel:RegisterEvent("UI_SCALE_CHANGED")
    panel:RegisterEvent("DISPLAY_SIZE_CHANGED")
    panel:SetScript("OnEvent", function(self)
        if self:IsShown() then FitPanel(self) end
    end)
end

-- build(parent) creates the page and may return a refresh callback.
function api.RegisterPage(id, title, build)
    if pages[id] then return end
    local page = { id = id, title = title, build = build }
    pages[id] = page
    orderedPages[#orderedPages + 1] = page
    if panel then AddSidebarButton(page, #orderedPages) end
end

function api.HasPage(id)
    return pages[id] ~= nil
end

function api.OpenPage(id)
    local page = pages[id]
    if not page then return false end
    if not panel then BuildPanel() end
    if activePage ~= page then SelectPage(page) end
    if panel:IsShown() then
        if page.refresh then page.refresh() end
    else
        panel:Show()
    end
    return true
end

function api.Close()
    if panel then panel:Hide() end
end

function api.Toggle()
    if panel and panel:IsShown() then
        api.Close()
    else
        api.OpenPage(activePage and activePage.id or "overview")
    end
end

SLASH_TINYUI1 = "/tui"
SLASH_TINYUI2 = "/tinyui"
SlashCmdList.TINYUI = api.Toggle
