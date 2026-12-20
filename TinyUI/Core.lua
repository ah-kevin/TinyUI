local addonName = ...
local api = {}
TinyUI = api

local width, height, sidebarWidth = 948, 666, 196
local panel, sidebar, content, activePage
local pages, sectionLabels = {}, {}
local groups = {
    { ids = { "overview" } },
    { title = "战斗辅助", ids = { "trinkets", "shotwindow", "hawk", "easymarks", "skills" } },
    { title = "日常辅助", ids = { "channels", "departure", "tinyperf" } },
    { title = "系统设置", ids = { "minimap", "general" } },
}
local icons = { overview = 0, trinkets = 1, shotwindow = 2, hawk = 3, easymarks = 4, skills = 5,
    channels = 6, departure = 7, tinyperf = 8, minimap = 9, general = 10 }

local function settings()
    TinyUIDB = type(TinyUIDB) == "table" and TinyUIDB or {}
    if type(TinyUIDB.window) ~= "table" then TinyUIDB.window = {} end
    local window = TinyUIDB.window
    window.scale = math.max(80, math.min(125, tonumber(window.scale) or 100))
    return window
end
api.WindowSettings = settings

local function fitPanel()
    local requested = settings().scale / 100
    local available = math.min((UIParent:GetWidth() - 24) / width, (UIParent:GetHeight() - 24) / height)
    local actual = available > 0 and math.min(requested, available) or requested
    panel:SetScale(actual)
    return math.floor(actual * 100 + 0.5)
end
api.FitWindow = fitPanel

function api.CenterWindow()
    panel:ClearAllPoints()
    panel:SetPoint("CENTER")
end

local function selected(page, on)
    page.marker:SetShown(on)
    page.accent:SetShown(on)
    if on then
        page.label:SetTextColor(0.90, 1, 0.98)
        page.icon:SetVertexColor(0.49, 0.97, 0.87)
    else
        page.label:SetTextColor(0.73, 0.795, 0.85)
        page.icon:SetVertexColor(0.57, 0.685, 0.77)
    end
end

local function navButton(page)
    local ui = api.UI
    local button = CreateFrame("Button", nil, sidebar)
    button:SetSize(sidebarWidth - 20, 35)
    ui.Fill(button, "HIGHLIGHT", 0.29, 0.76, 0.75, 0.12)
    page.marker = ui.Fill(button, "BACKGROUND", 0.084, 0.239, 0.265, 0.98)
    local icon = ui.Icon(button, icons[page.id] or 0, 19)
    icon:SetPoint("LEFT", 12, 0)
    page.icon = icon
    local accent = button:CreateTexture(nil, "ARTWORK")
    accent:SetPoint("TOPLEFT", 0, -5)
    accent:SetPoint("BOTTOMLEFT", 0, 5)
    accent:SetWidth(3)
    accent:SetColorTexture(0.36, 0.90, 0.80, 1)
    page.accent = accent
    local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", 44, 0)
    label:SetPoint("RIGHT", -6, 0)
    label:SetJustifyH("LEFT")
    label:SetText(page.title)
    page.label = label
    page.button = button
    selected(page, false)
    button:SetScript("OnClick", function() api.OpenPage(page.id) end)
end

-- Modules register at different times, including PLAYER_LOGIN. Keep navigation
-- stable across classes and when optional modules arrive after the first open.
local function layoutNavigation()
    local y = 74
    for index, group in ipairs(groups) do
        local first = true
        for _, id in ipairs(group.ids) do
            local page = pages[id]
            if page then
                if first and group.title then
                    if not sectionLabels[index] then
                        local label = api.UI.Label(sidebar, group.title, 23, y + 10, nil, "muted")
                        label:SetTextColor(0.79, 0.70, 0.53)
                        sectionLabels[index] = label
                    end
                    local label = sectionLabels[index]
                    label:ClearAllPoints()
                    label:SetPoint("TOPLEFT", 23, -y - 10)
                    y = y + 33
                end
                first = false
                if not page.button then navButton(page) end
                page.button:ClearAllPoints()
                page.button:SetPoint("TOPLEFT", 10, -y)
                y = y + 38
            end
        end
    end
end

local function buildPanel()
    local ui = api.UI
    panel = CreateFrame("Frame", "TinyUISettingsWindow", UIParent)
    panel:Hide()
    panel:SetSize(width, height)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    api.CenterWindow()
    ui.Fill(panel, "BACKGROUND", 0.23, 0.34, 0.40)
    local field = panel:CreateTexture(nil, "BACKGROUND", nil, 1)
    field:SetPoint("TOPLEFT", 1, -1)
    field:SetPoint("BOTTOMRIGHT", -1, 1)
    field:SetColorTexture(0.047, 0.073, 0.107, 1)
    table.insert(UISpecialFrames, panel:GetName())

    sidebar = CreateFrame("Frame", nil, panel)
    sidebar:SetPoint("TOPLEFT", 1, -1)
    sidebar:SetSize(sidebarWidth, height - 2)
    ui.Fill(sidebar, "BACKGROUND", 0.035, 0.057, 0.088)
    local mountains = sidebar:CreateTexture(nil, "BACKGROUND", nil, 1)
    mountains:SetPoint("BOTTOMLEFT")
    mountains:SetSize(sidebarWidth, 96)
    mountains:SetTexture(ui.atlas)
    mountains:SetTexCoord(2/512, 510/512, 260/512, 508/512)
    local seam = sidebar:CreateTexture(nil, "BORDER")
    seam:SetPoint("TOPRIGHT")
    seam:SetPoint("BOTTOMRIGHT")
    seam:SetWidth(1)
    seam:SetColorTexture(0.155, 0.23, 0.294, 1)
    local badge = sidebar:CreateTexture(nil, "ARTWORK")
    badge:SetSize(44, 44)
    badge:SetPoint("TOPLEFT", 18, -12)
    badge:SetTexture(ui.atlas)
    badge:SetTexCoord(2/512, 126/512, 130/512, 254/512)
    local title = ui.Label(sidebar, "TinyUI", 73, 17, nil, "title")
    title:SetTextColor(0.94, 0.96, 0.99)
    ui.Label(sidebar, "无限服设置中心", 74, 39, nil, "muted")
    ui.Rule(sidebar, 18, 64, sidebarWidth - 36)
    ui.Label(sidebar, "v" .. C_AddOns.GetAddOnMetadata(addonName, "Version"), 21, height - 32, nil, "muted")
    local function dragHandle(parent, w, h)
        local drag = CreateFrame("Frame", nil, parent)
        drag:SetPoint("TOPLEFT")
        drag:SetSize(w, h)
        drag:EnableMouse(true)
        drag:RegisterForDrag("LeftButton")
        drag:SetScript("OnDragStart", function() panel:StartMoving() end)
        drag:SetScript("OnDragStop", function() panel:StopMovingOrSizing() end)
    end
    dragHandle(sidebar, sidebarWidth, 66)
    dragHandle(panel, width - 45, 36)
    local close = CreateFrame("Button", nil, panel)
    close:SetPoint("TOPRIGHT", -7, -5)
    close:SetSize(32, 30)
    local cross = ui.Icon(close, 11, 20)
    cross:SetPoint("CENTER")
    cross:SetVertexColor(0.75, 0.82, 0.88)
    ui.Fill(close, "HIGHLIGHT", 0.9, 0.45, 0.33, 0.26)
    close:SetScript("OnClick", api.Close)
    local grip = ui.Rule(panel, 554, 15, 34)
    grip:SetHeight(3)
    content = CreateFrame("Frame", nil, panel)
    content:SetPoint("TOPLEFT", 220, -36)
    content:SetSize(704, 606)
    layoutNavigation()
    panel:RegisterEvent("UI_SCALE_CHANGED")
    panel:RegisterEvent("DISPLAY_SIZE_CHANGED")
    panel:SetScript("OnEvent", function(self)
        if not self:IsShown() then return end
        fitPanel()
        if activePage and activePage.id == "general" then activePage.refresh() end
    end)
end

function api.RegisterPage(id, title, build)
    if pages[id] then return end
    pages[id] = { id = id, title = title, build = build }
    if not icons[id] then table.insert(groups[#groups].ids, id) end
    if panel then layoutNavigation() end
end

function api.HasPage(id)
    return pages[id] ~= nil
end

function api.OpenPage(id)
    local page = pages[id]
    if not page then return false end
    if not panel then buildPanel() end
    if activePage ~= page then
        if activePage then
            activePage.view:Hide()
            selected(activePage, false)
        end
        if not page.view then
            page.view = CreateFrame("Frame", nil, content)
            page.view:SetAllPoints()
            page.refresh = page.build(page.view)
        end
        activePage = page
        selected(page, true)
        page.view:Show()
    end
    if not panel:IsShown() then
        fitPanel()
        panel:Show()
    end
    if page.refresh then page.refresh() end
    return true
end

function api.Close()
    if panel then panel:Hide() end
end

function api.Toggle()
    if panel and panel:IsShown() then
        api.Close()
    else
        local useLast = activePage and not settings().startOverview
        api.OpenPage(useLast and activePage.id or "overview")
    end
end

SLASH_TINYUI1 = "/tui"
SLASH_TINYUI2 = "/tinyui"
SlashCmdList.TINYUI = api.Toggle
