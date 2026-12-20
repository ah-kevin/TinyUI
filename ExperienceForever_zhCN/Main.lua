local patchName, patch = ...
local addonName = "ExperienceForever"
if GetLocale() ~= "zhCN" then return end

local aceAddon = LibStub("AceAddon-3.0", true)
local addon = aceAddon and aceAddon:GetAddon(addonName, true)
if not addon then return end

local function TranslateOptions(option)
    option.name = patch.options[option.name] or option.name
    option.desc = patch.options[option.desc] or option.desc
    if type(option.values) == "table" then
        for key, label in pairs(option.values) do
            option.values[key] = patch.options[label] or label
        end
    end
    if option.args then
        for _, child in pairs(option.args) do TranslateOptions(child) end
    end
end

local registry = LibStub("AceConfigRegistry-3.0", true)
local options = registry and registry:GetOptionsTable(addonName, "dialog", "AceConfigDialog-3.0")
if options then
    TranslateOptions(options)
    local repFaction = options.args and options.args.repFaction
    if repFaction and type(repFaction.values) == "function" then
        local repFactionValues = repFaction.values
        repFaction.values = function(...)
            local values = repFactionValues(...)
            if type(values) ~= "table" then return values end
            for id, label in pairs(values) do
                if label == "- none available -" then
                    values[id] = patch.options[label]
                elseif label == "Faction " .. id then
                    values[id] = "阵营 " .. id
                end
            end
            return values
        end
    end
end

local timeUnits = { d = "天", h = "小时", m = "分钟" }
local separators = { pipe = "  |  ", dash = "  -  ", space = "   " }

local function TranslateItem(item)
    local label, value = item:match("^([^:]+): (.+)$")
    value = value or item
    local level = value:match("^Level (%d+)$")
    if level then
        value = level .. " 级"
    elseif value == "Max Level" then
        value = patch.labels[value]
    elseif value == "< 1m" then
        value = "不到 1 分钟"
    elseif value:match("^%d+[dhm]") then
        value = value:gsub("(%d+)([dhm]) ?", function(number, unit)
            return number .. timeUnits[unit]
        end)
    end
    return label and ((patch.labels[label] or label) .. "：" .. value) or value
end

local buildSlotText = addon.BuildSlotText
if type(buildSlotText) == "function" and addon.db and addon.db.global then
    function addon:BuildSlotText(slot, context)
        local text = buildSlotText(self, slot, context)
        if type(text) ~= "string" then return text end
        local separator = separators[self.db.global.separator] or separators.pipe
        local start = 1
        local first, last = text:find(separator, start, true)
        if not first then return TranslateItem(text) end

        local parts = {}
        while first do
            parts[#parts + 1] = TranslateItem(text:sub(start, first - 1))
            start = last + 1
            first, last = text:find(separator, start, true)
        end
        parts[#parts + 1] = TranslateItem(text:sub(start))
        return table.concat(parts, separator)
    end
end

local repSetText = addon.RepText and addon.RepText.SetText
if type(repSetText) == "function" then
    function addon.RepText:SetText(text)
        if type(text) == "string" then
            text = text:gsub(" %(Max%)$", "（已满）")
            text = text:gsub(" | (.-) kills to (.+)$", " | 距%2还需击杀 %1 只")
        end
        return repSetText(self, text)
    end
end

local function TranslateTooltipText(tooltip, translations)
    local name = tooltip:GetName()
    for i = 1, tooltip:NumLines() do
        for _, side in ipairs({ "Left", "Right" }) do
            local line = _G[name .. "Text" .. side .. i]
            local text = line and line:GetText()
            if text then
                local translated = translations[text] or text:gsub(" %(auto%)$", "（自动）")
                if translated ~= text then line:SetText(translated) end
            end
        end
    end
end

if type(addon.ShowRepTooltip) == "function" then
    hooksecurefunc(addon, "ShowRepTooltip", function(self)
        if self.RepBar and GameTooltip:GetOwner() == self.RepBar then
            TranslateTooltipText(GameTooltip, patch.reputationTooltip)
        end
    end)
end

local minimapButton = addon.MinimapButton
if minimapButton then
    minimapButton:HookScript("OnEnter", function(button)
        if GameTooltip:GetOwner() == button then
            TranslateTooltipText(GameTooltip, patch.minimapTooltip)
        end
    end)

    local compartment = AddonCompartmentFrame
    local onClick = minimapButton:GetScript("OnClick")
    if compartment and type(compartment.RegisterAddon) == "function" and onClick then
        compartment:RegisterAddon({
            text = "Experience Forever",
            icon = C_AddOns.GetAddOnMetadata(addonName, "IconTexture"),
            func = function(_, input)
                onClick(minimapButton, input and input.buttonName or "LeftButton")
            end,
        })

        local showMinimap = options and options.args and options.args.showMinimap
        if showMinimap and type(showMinimap.set) == "function" then
            -- The patch's saved marker is restored after its Lua files execute.
            local migration = CreateFrame("Frame")
            migration:RegisterEvent("ADDON_LOADED")
            migration:SetScript("OnEvent", function(self, _, loadedAddon)
                if loadedAddon ~= patchName then return end
                self:UnregisterEvent("ADDON_LOADED")
                if ExperienceForeverZhCNMinimapMigrated then return end
                showMinimap.set(nil, false)
                ExperienceForeverZhCNMinimapMigrated = true
            end)
        end
    end
end

local printMessage = addon.Print
if type(printMessage) == "function" then
    function addon:Print(message, ...)
        return printMessage(self, patch.chat[message] or message, ...)
    end
end

patch.RegisterProfiles(addon, options, registry)
