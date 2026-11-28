local _, patch = ...
if GetLocale() ~= "zhCN" then return end

local chineseFont = GameFontNormal:GetFont()

-- Change the face only while rendering translated text. The numeric display continues to
-- use the player's selected font, size and outline, including after a "no data" reading.
local function localizeFontString(region)
    local setText, setFont, setFontObject = region.SetText, region.SetFont, region.SetFontObject
    local sourceFace, sourceSize, sourceFlags
    local usingChinese = false
    function region:SetFont(face, size, flags)
        -- SetLayout re-applies the same face before it measures each preview's badge labels.
        if usingChinese and face == sourceFace and size == sourceSize and flags == sourceFlags then return true end
        local success = setFont(self, face, size, flags)
        if success then
            sourceFace, sourceSize, sourceFlags = face, size, flags
            usingChinese = false
        end
        return success
    end
    function region:SetFontObject(...)
        sourceFace, usingChinese = nil, false
        return setFontObject(self, ...)
    end
    function region:SetText(value, ...)
        local translated = patch.Translate(value)
        if translated and not usingChinese and chineseFont then
            if not sourceFace then sourceFace, sourceSize, sourceFlags = self:GetFont() end
            if sourceFace and sourceSize then
                usingChinese = sourceFace == chineseFont or setFont(self, chineseFont, sourceSize, sourceFlags)
            end
        elseif not translated and usingChinese then
            if sourceFace ~= chineseFont then
                setFont(self, sourceFace, sourceSize, sourceFlags)
            end
            usingChinese = false
        end
        return setText(self, translated or value, ...)
    end
    local value = region:GetText()
    if patch.Translate(value) then region:SetText(value) end
end

local function translateTooltip(tip)
    local name = tip:GetName()
    if not name then return end
    for i = 1, tip:NumLines() do
        for _, side in ipairs({ "Left", "Right" }) do
            local line = _G[name .. "Text" .. side .. i]
            local translated = line and patch.Translate(line:GetText())
            if translated then line:SetText(translated) end
        end
    end
end

local function onEnter(frame)
    if GameTooltip:GetOwner() == frame then translateTooltip(GameTooltip) end
end

local function localizeFrame(frame, withTooltips)
    if frame:IsObjectType("EditBox") then return end
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:IsObjectType("FontString") then localizeFontString(region) end
    end
    -- Good Range sizes its checkbox hit areas from their captions during construction.
    if frame.tick and frame.box and frame.text and frame.GetChecked then
        frame:SetWidth(22 + math.max(20, frame.text:GetStringWidth()))
    end
    -- Disabled checkboxes can become interactive when the player changes the display style.
    if withTooltips and (frame:IsMouseEnabled() or frame.GetChecked) and frame:HasScript("OnEnter") then
        frame:HookScript("OnEnter", onEnter)
    end
    for _, child in ipairs({ frame:GetChildren() }) do localizeFrame(child, withTooltips) end
end

for _, name in ipairs({ "GoodRangeTape", "GoodRangePlate", "GoodRangeFocus", "GoodRangeMouseover" }) do
    if _G[name] then localizeFrame(_G[name], false) end
end

local function translatePopup(key)
    local popup = StaticPopupDialogs[key]
    if popup then popup.text = patch.Translate(popup.text) or popup.text end
end
translatePopup("GOODRANGE_WHISPER")

-- Translate the prefilled whisper only after Good Range has chosen the recipient and link.
local function translateShareDraft()
    local edit = ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow()
        or (ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow())
    local value = edit and edit:GetText()
    if type(value) ~= "string" or (issecretvalue and issecretvalue(value)) then return end
    local before, link = value:match("^(.-)Good Range shows the exact distance to your target in yards: (https?://%S+)$")
    if link then edit:SetText(before .. "Good Range 可以显示你与目标的距离（码）。" .. link) end
end
local whisper = StaticPopupDialogs.GOODRANGE_WHISPER
if whisper then
    if whisper.OnAccept then hooksecurefunc(whisper, "OnAccept", translateShareDraft) end
    if whisper.EditBoxOnEnterPressed then hooksecurefunc(whisper, "EditBoxOnEnterPressed", translateShareDraft) end
end

-- All four settings entry points build the same window, then unlock the named tape in OnShow.
-- At that point every page and preview exists. No polling or global frame-creation hook.
local localizedWindow
local function localizeOptions()
    if GoodRangeOptions and GoodRangeOptions ~= localizedWindow then
        localizedWindow = GoodRangeOptions
        localizeFrame(localizedWindow, true)
        translatePopup("GOODRANGE_RESET")
    end
end
if GoodRangeTape then
    hooksecurefunc(GoodRangeTape, "EnableMouse", function(_, unlocked)
        if unlocked then localizeOptions() end
    end)
end
localizeOptions()

-- The small Blizzard settings canvas is anonymous. Its registration identifies its owner.
if Settings and Settings.RegisterCanvasLayoutCategory then
    hooksecurefunc(Settings, "RegisterCanvasLayoutCategory", function(panel, name)
        if name == "Good Range" then localizeFrame(panel, false) end
    end)
end

local function localizeMinimap()
    local broker = LibStub and LibStub("LibDataBroker-1.1", true)
    local launcher = broker and broker:GetDataObjectByName("GoodRange")
    if not launcher then return end
    launcher.label = patch.Translate(launcher.label) or launcher.label
    local show = launcher.OnTooltipShow
    if type(show) == "function" then
        launcher.OnTooltipShow = function(tip, ...)
            show(tip, ...)
            translateTooltip(tip)
        end
    end
end
if IsLoggedIn() then
    localizeMinimap()
else
    local login = CreateFrame("Frame")
    login:RegisterEvent("PLAYER_LOGIN")
    login:SetScript("OnEvent", function(self)
        self:UnregisterEvent("PLAYER_LOGIN")
        C_Timer.After(0, localizeMinimap)
    end)
end
