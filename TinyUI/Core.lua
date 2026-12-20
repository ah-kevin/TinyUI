local addonName = ...
local pages, orderedPages = {}, {}
local panel, sidebar, content, activePage
local panelWidth, panelHeight = 900, 690
local windowInset, columnGap, sidebarWidth = 14, 16, 152
local headerHeight = 56
local api = {}
TinyUI = api

local function Fill(parent, layer, r, g, b, a)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetAllPoints()
    texture:SetColorTexture(r, g, b, a)
    return texture
end

local function SetPageSelected(page, selected)
    page.marker:SetShown(selected)
    page.accent:SetShown(selected)
    if selected then
        page.label:SetTextColor(0.88, 0.99, 0.97)
    else
        page.label:SetTextColor(0.69, 0.77, 0.81)
    end
end

local function SelectPage(page)
    if activePage then
        activePage.view:Hide()
        SetPageSelected(activePage, false)
    end
    if not page.view then
        page.view = CreateFrame("Frame", nil, content)
        page.view:SetAllPoints()
        page.refresh = page.build(page.view)
    end
    activePage = page
    SetPageSelected(page, true)
    page.view:Show()
end

local function AddSidebarButton(page, index)
    local button = CreateFrame("Button", nil, sidebar)
    local y = -35 - (index - 1) * 38
    button:SetPoint("TOPLEFT", 8, y)
    button:SetPoint("TOPRIGHT", -8, y)
    button:SetHeight(33)
    Fill(button, "HIGHLIGHT", 0.27, 0.53, 0.57, 0.18)

    -- Keep the selection and its label on the same frame, on different draw layers.
    page.marker = Fill(button, "BACKGROUND", 0.104, 0.234, 0.251, 1)
    local accent = button:CreateTexture(nil, "ARTWORK")
    accent:SetPoint("TOPLEFT", 0, -5)
    accent:SetPoint("BOTTOMLEFT", 0, 5)
    accent:SetWidth(3)
    accent:SetColorTexture(0.39, 0.81, 0.73, 1)
    page.accent = accent
    local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", 13, 0)
    label:SetPoint("RIGHT", -8, 0)
    label:SetJustifyH("LEFT")
    label:SetText(page.title)
    page.label = label
    SetPageSelected(page, false)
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
    Fill(panel, "BACKGROUND", 0.039, 0.068, 0.081, 0.99)
    table.insert(UISpecialFrames, panel:GetName())

    local header = CreateFrame("Frame", nil, panel)
    header:SetPoint("TOPLEFT")
    header:SetPoint("TOPRIGHT")
    header:SetHeight(headerHeight)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() panel:StartMoving() end)
    header:SetScript("OnDragStop", function() panel:StopMovingOrSizing() end)
    Fill(header, "BACKGROUND", 0.066, 0.112, 0.127, 1)
    local divider = header:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("BOTTOMLEFT")
    divider:SetPoint("BOTTOMRIGHT")
    divider:SetHeight(1)
    divider:SetColorTexture(0.25, 0.52, 0.53, 0.64)

    local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 19, -11)
    title:SetText("TinyUI")
    title:SetTextColor(0.88, 0.99, 0.97)
    local subtitle = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subtitle:SetPoint("BOTTOMLEFT", 20, 8)
    subtitle:SetTextColor(0.65, 0.79, 0.81)
    subtitle:SetText("无限服设置中心")
    local close = CreateFrame("Button", nil, header)
    close:SetPoint("RIGHT", -12, 0)
    close:SetSize(30, 30)
    Fill(close, "BACKGROUND", 0.11, 0.17, 0.19, 1)
    Fill(close, "HIGHLIGHT", 0.28, 0.45, 0.47, 0.55)
    local closeLabel = close:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    closeLabel:SetPoint("CENTER", 0, 1)
    closeLabel:SetText("×")
    closeLabel:SetTextColor(0.80, 0.91, 0.91)
    close:SetScript("OnClick", api.Close)

    sidebar = CreateFrame("Frame", nil, panel)
    sidebar:SetPoint("TOPLEFT", windowInset, -headerHeight - windowInset)
    sidebar:SetPoint("BOTTOMLEFT", windowInset, windowInset)
    sidebar:SetWidth(sidebarWidth)
    Fill(sidebar, "BACKGROUND", 0.060, 0.099, 0.114, 1)
    local caption = sidebar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    caption:SetPoint("TOPLEFT", 18, -12)
    caption:SetText("设置")
    caption:SetTextColor(0.57, 0.73, 0.76)
    local version = sidebar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    version:SetPoint("BOTTOMLEFT", 18, 14)
    version:SetTextColor(0.56, 0.68, 0.72)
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
