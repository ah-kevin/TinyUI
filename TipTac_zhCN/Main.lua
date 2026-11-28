local _, ns = ...
if GetLocale() ~= "zhCN" then return end
local D = ns.translations
local missing = {}
local installed = false
local translatedLists = setmetatable({}, {__mode = "k"})
local wrappedOptions = setmetatable({}, {__mode = "k"})

local priorityNames = {
    ["Anchor Overrides During Challenge Mode"] = "挑战模式定位覆盖",
    ["Anchor Overrides During An Instance"] = "副本内定位覆盖",
    ["Anchor Overrides During Skyriding"] = "驭空术定位覆盖",
    ["Anchor Overrides For In Combat"] = "战斗中定位覆盖",
    ["Hide Tips During Challenge Mode"] = "挑战模式隐藏提示",
    ["Hide Tips During An Instance"] = "副本内隐藏提示",
    ["Hide Tips During Skyriding"] = "驭空术期间隐藏提示",
    ["Hide Tips In Combat"] = "战斗中隐藏提示",
    ["Hide Tips Out Of Combat"] = "非战斗中隐藏提示",
}
local suffixes = {
    {"\nNOTE: Not available in combat.", "\n注意：战斗中不可用。"},
    {".\nNOTE: Not available in combat.", "\n注意：战斗中不可用。"},
    {".\nNOTE: Not available in combat. In this case auras are not filtered", "\n注意：战斗中不可用，此时不进行光环过滤。"},
    {".\nNOTE: Inspecting other players' talents isn't available in Classic Era. Only own talents (available at level 10) will be shown.", "\n注意：经典旧世不支持查看其他玩家天赋，仅显示自己的天赋（10 级解锁）。"},
}
local function Translate(value)
    if type(value) ~= "string" then return value end
    if D[value] then return D[value] end
    local plain = value:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    if D[plain] then
        local prefix = value:match("^(|c%x%x%x%x%x%x%x%x)") or ""
        return prefix .. D[plain] .. (value:sub(-2) == "|r" and "|r" or "")
    end
    local number, tail = plain:match("^Prio #(%d+): (.+)$")
    if number and priorityNames[tail] then return "优先级 " .. number .. "：" .. priorityNames[tail] end
    local category = value:match("^Category: (.+)$")
    if category then return "分类：" .. (D[category] or category) end
    local profile = value:match("^Current Profile: (.*)$")
    if profile then return "当前配置：" .. profile end
    for _, pair in ipairs(suffixes) do
        if value:sub(-#pair[1]) == pair[1] then
            local base = value:sub(1, #value - #pair[1])
            local result = D[base] or D[base .. "."]
            if result then return result .. pair[2] end
        end
    end
    -- Unknown text stays unchanged after future upstream updates.
    if value:find("[A-Za-z]") and not value:find("[\128-\255]") then missing[value] = true end
    return value
end

local function TranslateOption(option)
    if type(option) ~= "table" then return end
    local state = wrappedOptions[option]
    if option.label and (not state or state.label ~= option.label) then option.label = Translate(option.label) end
    if option.tip and (not state or state.tip ~= option.tip) then option.tip = Translate(option.tip) end
    if type(option.list) == "table" and not translatedLists[option.list] then
        translatedLists[option.list] = true
        local replacements = {}
        for label, choice in pairs(option.list) do
            if type(label) == "string" then
                local translated = Translate(label)
                if translated ~= label then replacements[#replacements + 1] = {label, translated, choice} end
                if type(choice) == "table" and choice.tip then choice.tip = Translate(choice.tip) end
            end
        end
        for _, replacement in ipairs(replacements) do
            option.list[replacement[1]] = nil
            option.list[replacement[2]] = replacement[3]
        end
    end
    if not state then
        state = {}
        wrappedOptions[option] = state
        if option.type == "TextOnly" and type(option.get) == "function" then
            local get = option.get
            option.get = function(...) return Translate(get(...)) end
        end
        -- Only translate the instruction on profile/layout selectors; never rename profiles,
        -- font registrations, option.var, choice.value, or callback arguments.
        if type(option.init) == "function" then
            local init = option.init
            option.init = function(dropDown, list, ...)
                init(dropDown, list, ...)
                if dropDown.label and dropDown.label.GetText and dropDown.SetText then
                    local current = dropDown.label:GetText()
                    if type(current) == "string" and
                        (current:find("Pick Profile...", 1, true) or current:find("Pick Layout...", 1, true) or
                         current:find("Delete Profile...", 1, true) or current:find("Delete Layout...", 1, true)) then
                        dropDown:SetText(Translate(current))
                    end
                end
            end
        end
    end
    state.label, state.tip = option.label, option.tip
end

local function SetTip(widget, title, description)
    if not widget then return end
    widget:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(title, 1, 1, 1)
        GameTooltip:AddLine(description, nil, nil, nil, true)
        GameTooltip:Show()
    end)
end

local function Apply()
    if installed then return end
    local options = _G.TipTacOptions
    if not options or type(options.options) ~= "table" or not options.factory or
        type(options.factory.BuildOptionsPage) ~= "function" then return end
    for _, category in ipairs(options.options) do
        category.category = Translate(category.category)
        TranslateOption(category.enabled)
        for _, option in ipairs(category.options or {}) do TranslateOption(option) end
    end
    local factory = options.factory
    local build = factory.BuildOptionsPage
    -- Wrap this factory instance only, including transient search-result headers.
    factory.BuildOptionsPage = function(self, list, ...)
        for _, option in ipairs(list or {}) do TranslateOption(option) end
        return build(self, list, ...)
    end
    if options.header then options.header:SetText("TipTac 设置 · 简体中文") end
    if options.searchBox and options.searchBox.Instructions then
        options.searchBox.Instructions:SetText("搜索全部分类")
        SetTip(options.searchBox, "搜索全部分类", "搜索选项名称和说明，支持中文。")
    end
    if options.btnAnchor then options.btnAnchor:SetText("定位框") end
    if options.btnReset then options.btnReset:SetText("默认设置") end
    if options.btnMisc then options.btnMisc:SetText("其他") end
    if options.btnClose then options.btnClose:SetText("关闭") end
    SetTip(options.btnAnchor, "定位框", "显示或隐藏 TipTac 定位框，用于调整固定位置的提示框。")
    SetTip(options.btnReset, "默认设置", "将当前页面的选项恢复默认设置。")
    SetTip(options.btnMisc, "其他", "报告问题或提出功能建议。")
    installed = true
    -- Clear load-time untranslated fragments from already translated labels.
    if options:IsShown() then options:BuildCategoryList(); options:BuildCategoryPage() end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, _, addon)
    if addon == "TipTacOptions" then Apply() end
end)
Apply()

SLASH_TIPTACZHCN1 = "/tipzh"
SlashCmdList.TIPTACZHCN = function(message)
    if message:lower():match("^%s*style%s*$") then
        if ns.ApplyStyle then ns.ApplyStyle() end
    elseif message:lower():match("^%s*missing%s*$") then
        local count = 0
        for value in pairs(missing) do
            count = count + 1
            if count <= 10 then print("TipTac 汉化待补充：" .. value) end
        end
        print("TipTac 汉化：待补充条目 " .. count .. " 个（每次最多显示 10 个）。")
    else
        print("TipTac 独立汉化：" .. (installed and "已应用；使用 /tip 打开设置。" or "已就绪；使用 /tip 加载设置模块后自动应用。"))
    end
end
