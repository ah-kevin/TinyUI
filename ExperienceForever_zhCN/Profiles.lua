local pageName, patch = ...
local sharedSource = "shared"

local function characterName()
    local name, surname = UnitNameUnmodified("player")
    if surname and surname ~= "" then return name .. " " .. surname end
    return name .. " - " .. GetRealmName()
end

-- AceDB removes default values at logout, including entries inside colors and slots.
-- Copy the saved overrides, then let the same defaults fill the gaps in our own DB.
local learned = { xpPerKill = true, repLearned = true, repSamples = true }
local function copySettings(target, source)
    local settings = target.global
    for key in pairs(settings) do
        if not learned[key] then settings[key] = nil end
    end
    for key, value in pairs(source) do
        if not learned[key] then
            settings[key] = type(value) == "table" and CopyTable(value) or value
        end
    end
    target:RegisterDefaults(target.defaults)
end

local function applySettings(addon)
    local settings = addon.db.global
    local frame, location = addon.MainFrame, settings.location
    frame:SetWidth(settings.barWidth)
    if settings.frameStrata then frame:SetFrameStrata(settings.frameStrata) end
    frame:ClearAllPoints()
    frame:SetPoint(location[1], UIParent, location[3], location[4], location[5])
    addon:ApplyFontSettings()
    addon:UpdateBarTextures()
    addon:UpdateBarColors()
    addon:UpdateMinimapButtonPosition()
    addon.MinimapButton:SetShown(not settings.minimap.hide)
    addon:UpdateDefaultBarState()
    addon:Update()
end

local function setup(addon, options, registry, guid)
    local shared = addon.db
    local name = characterName()
    ExperienceForeverZhCNProfiles = ExperienceForeverZhCNProfiles or {}
    local profiles = ExperienceForeverZhCNProfiles
    local record = profiles[guid]
    local personal, selected, confirmedSource
    if record then record.name = name end

    local function independent()
        return addon.db == personal
    end

    local function refresh()
        selected, confirmedSource = nil, nil
        applySettings(addon)
        registry:NotifyChange("ExperienceForever")
    end

    local function setIndependent(_, enabled)
        if enabled and not personal then
            local firstUse = not record
            record = record or { name = name }
            profiles[guid] = record
            -- Give each database its own global table. Never rebind the shared DB's
            -- global pointer, which AceDB also uses during PLAYER_LOGOUT.
            personal = LibStub("AceDB-3.0"):New(record, shared.defaults, true)
            if firstUse then copySettings(personal, shared.global) end
        end
        if record then record.enabled = enabled end
        addon.db = enabled and personal or shared
        refresh()
    end

    if record and record.enabled then setIndependent(nil, true) end

    local function sources()
        local values = { [sharedSource] = "共享配置" }
        for id, profile in pairs(profiles) do
            if id ~= guid then values[id] = profile.name end
        end
        return values
    end

    local function confirmCopy()
        confirmedSource = selected
        return "用「" .. sources()[selected] .. "」覆盖「" .. name
            .. "」的独立设置？当前角色的击杀经验和声望记录会保留。"
    end

    local function copyToCharacter()
        if not independent() or not selected or selected ~= confirmedSource or selected == guid then return end
        local source = selected == sharedSource and shared or profiles[selected]
        if not source then return end
        copySettings(personal, source.global or {})
        refresh()
        addon:Print("已将设置复制到「" .. name .. "」的独立配置。")
    end

    local function status()
        if independent() then return name .. " 正在使用独立配置。切回共享后，这份设置会保留。" end
        if record then return name .. " 正在使用共享配置。勾选后将恢复上次的独立配置。" end
        return name .. " 正在使用共享配置。首次开启会复制共享设置，之后可从其他角色复制。"
    end

    registry:RegisterOptionsTable(pageName, {
        type = "group", name = "配置管理",
        args = {
            mode = {
                type = "toggle", name = "使用角色独立配置", width = "full", order = 1,
                get = independent, set = setIndependent,
            },
            status = { type = "description", name = status, order = 2 },
            copy = {
                type = "group", name = "复制配置", inline = true, order = 3,
                hidden = function() return not independent() end,
                args = {
                    source = {
                        type = "select", name = "复制来源", width = 1.5, order = 1,
                        values = sources, get = function() return selected end,
                        set = function(_, id) selected = id end,
                    },
                    apply = {
                        type = "execute", name = "复制到当前角色", order = 2,
                        disabled = function() return not selected end,
                        confirm = confirmCopy, func = copyToCharacter,
                    },
                    note = {
                        type = "description", order = 3,
                        name = "可选共享配置或其他角色保存的独立配置。复制后各自修改，互不影响。",
                    },
                },
            },
            back = {
                type = "execute", name = "返回经验条设置", order = 4,
                func = function() Settings.OpenToCategory(addon.optionsPage) end,
            },
        },
    })
    local dialog = LibStub("AceConfigDialog-3.0")
    local _, category = dialog:AddToBlizOptions(pageName, "配置管理", addon.optionsPage)
    options.args.manageProfiles = {
        type = "execute", order = 0,
        name = function() return independent() and "配置管理（角色独立）" or "配置管理（共享）" end,
        func = function() Settings.OpenToCategory(category) end,
    }
end

function patch.RegisterProfiles(addon, options, registry)
    if not (options and addon.optionsPage and addon.db and addon.db.defaults and addon.db.defaults.global) then return end
    local login = CreateFrame("Frame")
    login:RegisterEvent("PLAYER_LOGIN")
    login:RegisterEvent("PLAYER_ENTERING_WORLD")
    login:SetScript("OnEvent", function(self)
        local guid = UnitGUID("player")
        if (issecretvalue and issecretvalue(guid)) or not guid then return end
        self:UnregisterAllEvents()
        setup(addon, options, registry, guid)
    end)
end
