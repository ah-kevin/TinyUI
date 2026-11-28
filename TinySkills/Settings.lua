local _, ns = ...
local panel

local function Label(parent, text, x, y, width, normal)
    local label = parent:CreateFontString(nil, "OVERLAY", normal and "GameFontNormal" or "GameFontHighlight")
    label:SetPoint("TOPLEFT", x, y)
    label:SetJustifyH("LEFT")
    if width then label:SetWidth(width) end
    label:SetText(text)
    return label
end

local function Check(parent, key, title, description, y)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    check:SetPoint("TOPLEFT", 22, y)
    check:SetSize(26, 26)
    Label(parent, title, 54, y - 3)
    local help = Label(parent, description, 54, y - 28, 420)
    help:SetTextColor(0.66, 0.70, 0.75)
    check:SetScript("OnClick", function(self)
        ns.db[key] = self:GetChecked() and true or false
        ns.Actions:RefreshSettings()
    end)
    return check
end

local function Button(parent, text, x, y, width, callback)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetPoint("TOPLEFT", x, y)
    button:SetSize(width, 28)
    button:SetText(text)
    button:SetScript("OnClick", callback)
    return button
end

local function Build()
    panel = CreateFrame("Frame", "TinySkillsSettings", UIParent, "BasicFrameTemplateWithInset")
    panel:Hide()
    panel:SetSize(510, 490)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel.TitleText:SetText("TinySkills · 技能助手")
    table.insert(UISpecialFrames, "TinySkillsSettings")

    local subtitle = Label(panel, "学习后自动整理，保留原位置与快捷键", 26, -46)
    subtitle:SetTextColor(0.72, 0.82, 0.64)

    local checks = {}
    checks.upgradeRanks = Check(panel, "upgradeRanks", "已有技能自动升阶",
        "学到更高等级后，替换动作条上的原有技能按钮。", -80)
    checks.placeNewSpells = Check(panel, "placeNewSpells", "新主动技能自动上栏",
        "优先当前主动作条，再使用已开启的附加动作条空位。", -146)
    checks.preserveLowerRanks = Check(panel, "preserveLowerRanks", "保留刻意使用的低阶技能",
        "自动升阶仅更新学习前的最高等级，保留原有低阶按钮。", -212)
    checks.messages = Check(panel, "messages", "显示整理结果",
        "整理完成或没有可用空位时，在聊天窗口提示。", -278)

    Button(panel, "升级已有技能", 26, -350, 216, function() ns.Actions:UpgradeNow() end)
    Button(panel, "撤销上次整理", 258, -350, 226, function() ns.Actions:Undo() end)
    local manualHelp = Label(panel, "手动升级会将未保护的已有技能统一升到最高等级。", 28, -389, 454)
    manualHelp:SetTextColor(0.66, 0.70, 0.75)
    local help = Label(panel, "宏、物品与已有按钮不会被新技能覆盖。战斗中暂缓整理。", 28, -416, 454)
    help:SetTextColor(0.66, 0.70, 0.75)
    Label(panel, "v" .. ns.version .. "  ·  /tinyskills 或 /tks", 28, -460)
    Button(panel, "完成", 390, -450, 94, function() panel:Hide() end)
    panel:SetScript("OnShow", function()
        for key, check in pairs(checks) do check:SetChecked(ns.db[key]) end
    end)
end

function ns.OpenSettings()
    if not ns.db then return end
    if not panel then Build() end
    panel:Show()
end
