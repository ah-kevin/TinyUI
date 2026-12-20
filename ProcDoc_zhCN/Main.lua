local _, patch = ...
if GetLocale() ~= "zhCN" then return end

local chineseFace = GameFontNormal:GetFont()
local localizedFrames = setmetatable({}, { __mode = "k" })
local localizedRegions = setmetatable({}, { __mode = "k" })
local roots = { "ProcDocOptionsFrame", "ProcDocSetupFrame", "ProcDocUnlockBar", "ProcDocMinimapButton" }
local refreshQueued = false
local scanFrame

local function localizeRegion(region)
    if localizedRegions[region] then return end
    localizedRegions[region] = true
    local setText = region.SetText
    local baseFace
    function region:SetText(value, ...)
        local translated = patch.Translate(value)
        if translated or baseFace then
            local face, size, flags = self:GetFont()
            if translated and chineseFace and size and face ~= chineseFace then
                baseFace = face
                self:SetFont(chineseFace, size, flags)
            elseif not translated and baseFace then
                if face == chineseFace then self:SetFont(baseFace, size, flags) end
                baseFace = nil
            end
        end
        return setText(self, translated or value, ...)
    end
    local value = region:GetText()
    if patch.Translate(value) then region:SetText(value) end
end

local function localizeTooltip(owner)
    local tooltip = GameTooltip
    if not tooltip or tooltip:GetOwner() ~= owner then return end
    local name = tooltip:GetName()
    if not name then return end
    for index = 1, tooltip:NumLines() do
        for _, side in ipairs({ "Left", "Right" }) do
            local line = _G[name .. "Text" .. side .. index]
            local translated = line and patch.Translate(line:GetText())
            if translated then line:SetText(translated) end
        end
    end
end

local function scanRoots()
    refreshQueued = false
    for _, name in ipairs(roots) do
        local frame = _G[name]
        if frame and frame:IsShown() then scanFrame(frame) end
    end
end

local function requestScan()
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(0, scanRoots)
end

local function onClick(owner)
    if owner.Refresh and owner.text then
        -- ProcDoc's shared dropdown is outside the settings window, anchored to its opener.
        for _, menu in ipairs({ UIParent:GetChildren() }) do
            if menu:IsShown() and menu:GetFrameStrata() == "FULLSCREEN_DIALOG" then
                local _, relative = menu:GetPoint(1)
                if relative == owner then scanFrame(menu); break end
            end
        end
    end
    localizeTooltip(owner)
    requestScan()
end

function scanFrame(frame)
    if frame:IsObjectType("EditBox") then return end
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:IsObjectType("FontString") then localizeRegion(region) end
    end
    if not localizedFrames[frame] then
        localizedFrames[frame] = true
        -- ProcDoc adds some tooltips via HookScript without an original OnEnter handler.
        if frame:HasScript("OnEnter") and frame:IsMouseEnabled() then
            frame:HookScript("OnEnter", localizeTooltip)
        end
        if frame:HasScript("OnClick") and frame:GetScript("OnClick") then
            frame:HookScript("OnClick", onClick)
        end
        if frame:HasScript("OnShow") then
            frame:HookScript("OnShow", requestScan)
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do scanFrame(child) end
end

if SlashCmdList.PROCDOC then hooksecurefunc(SlashCmdList, "PROCDOC", requestScan) end
if ProcDoc_OnAddonCompartmentClick then hooksecurefunc("ProcDoc_OnAddonCompartmentClick", requestScan) end
if Settings and Settings.RegisterCanvasLayoutCategory then
    hooksecurefunc(Settings, "RegisterCanvasLayoutCategory", function(panel, name)
        if name == "ProcDoc" then scanFrame(panel) end
    end)
end

local startup = CreateFrame("Frame")
startup:RegisterEvent("PLAYER_LOGIN")
startup:RegisterEvent("PLAYER_ENTERING_WORLD")
startup:SetScript("OnEvent", function(self, event)
    self:UnregisterEvent(event)
    if event == "PLAYER_LOGIN" then
        requestScan()
    elseif ProcDocDB and (not ProcDocDB.wizardSeen or ProcDocDB.wizardStep) then
        -- ProcDoc schedules its first-run wizard six seconds after entering the world.
        C_Timer.After(7, requestScan)
    end
end)
if IsLoggedIn() then requestScan() end
