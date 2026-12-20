local _, patch = ...
if GetLocale() ~= "zhCN" then return end

local chineseFace = GameFontNormal:GetFont()
local visited = setmetatable({}, { __mode = "k" })
local regions = setmetatable({}, { __mode = "k" })
local mainName = "Nythera Fonts"
local pageNames = { ["Combat text"] = true, Motion = true, Preview = true, Profiles = true }
local bundledFacePrefix = "interface\\addons\\nytherafonts\\fonts\\"

local function localizeRegion(region, allow, literalPreview)
    if regions[region] then return end
    regions[region] = true
    local setText = region.SetText
    local previousFace
    function region:SetText(value, ...)
        local face, size, flags = self:GetFont()
        local translated, needsChinese
        if literalPreview then
            -- Keep literal sample text. The bundled faces lack Chinese glyphs.
            local bundled = face and face:lower():gsub("/", "\\"):sub(1, #bundledFacePrefix) == bundledFacePrefix
            if (bundled or (previousFace and face == chineseFace))
                and type(value) == "string" and not (issecretvalue and issecretvalue(value)) then
                needsChinese = value:find("[\227-\233][\128-\191][\128-\191]")
                    or value:find("\239[\188-\191][\128-\191]")
            end
        elseif not allow or allow() then
            translated = patch.Translate(value)
            needsChinese = translated ~= nil
        end
        if needsChinese and chineseFace and face and size and face ~= chineseFace then
            previousFace = face
            self:SetFont(chineseFace, size, flags)
        elseif not needsChinese and previousFace then
            if face == chineseFace then self:SetFont(previousFace, size, flags) end
            previousFace = nil
        end
        return setText(self, translated or value, ...)
    end
    local value = region:GetText()
    if (literalPreview and type(value) == "string") or patch.Translate(value) then
        region:SetText(value)
    end
end

local function localizeTooltip(tip)
    local name = tip:GetName()
    if not name then return end
    for i = 1, tip:NumLines() do
        for _, side in ipairs({ "Left", "Right" }) do
            local region = _G[name .. "Text" .. side .. i]
            local value = region and patch.Translate(region:GetText())
            if value then region:SetText(value) end
        end
    end
end

local function onEnter(frame)
    if GameTooltip and GameTooltip:GetOwner() == frame then localizeTooltip(GameTooltip) end
end

local localizeFrame
local function localizeDeleteDialog(row)
    if type(row.id) ~= "string" or row.id == "" then return end
    local prompt = 'Delete profile "' .. row.id .. '"?'
    for _, frame in ipairs({ UIParent:GetChildren() }) do
        if frame.yes and frame.no and frame.text and frame:IsShown() then
            local value = frame.text:GetText()
            if type(value) == "string" and not (issecretvalue and issecretvalue(value))
                and value:sub(1, #prompt) == prompt then
                localizeFrame(frame)
                return
            end
        end
    end
end

function localizeFrame(frame, page)
    if frame:IsObjectType("EditBox") then return end
    -- The Preview page's 200px sample frame draws the user's literal preview text.
    local literalPreview = page == "Preview" and frame:GetHeight() == 200
    for _, region in ipairs({ frame:GetRegions() }) do
        if region:IsObjectType("FontString") then
            if literalPreview then
                localizeRegion(region, nil, true)
            elseif page == "Profiles" and frame.text == region and (frame.list or frame.sw) then
                -- Profile labels can be arbitrary user text. Translate only the empty choice.
                if frame.sw then localizeRegion(region, function() return frame.id == "" end) end
            else
                localizeRegion(region)
            end
        end
    end
    if not visited[frame] then
        visited[frame] = true
        if frame:HasScript("OnEnter") and frame:GetScript("OnEnter") then
            frame:HookScript("OnEnter", onEnter)
        end
        if frame.list then
            -- Rows can be created on demand, after the list is reparented to UIParent.
            frame.list:HookScript("OnShow", function(list) localizeFrame(list, page) end)
        elseif page == "Profiles" and frame.sw and frame:HasScript("OnClick") then
            frame:HookScript("OnClick", localizeDeleteDialog)
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do localizeFrame(child, page) end
    if frame.list and frame.list:GetParent() ~= frame then localizeFrame(frame.list, page) end
end

if Settings and Settings.RegisterCanvasLayoutCategory then
    hooksecurefunc(Settings, "RegisterCanvasLayoutCategory", function(panel, name)
        if name == mainName then localizeFrame(panel) end
    end)
end
if Settings and Settings.RegisterCanvasLayoutSubcategory then
    hooksecurefunc(Settings, "RegisterCanvasLayoutSubcategory", function(_, panel, name)
        if panel.parent == mainName and pageNames[name] then localizeFrame(panel, name) end
    end)
end

local function localizeMinimap()
    local broker = LibStub and LibStub("LibDataBroker-1.1", true)
    local launcher = broker and broker:GetDataObjectByName("NytheraFonts")
    if launcher and type(launcher.OnTooltipShow) == "function" then
        hooksecurefunc(launcher, "OnTooltipShow", localizeTooltip)
    elseif NytheraFontsMinimapButton then
        NytheraFontsMinimapButton:HookScript("OnEnter", onEnter)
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
