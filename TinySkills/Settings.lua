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
    if TinyUI and TinyUI.OpenPage and TinyUI.OpenPage("skills") then return end
    if not panel then Build() end
    panel:Show()
end

local function BuildEmbedded(parent)
    local ui = TinyUI.UI
    ui.Header(parent, "技能助手", "账号共享", "学习后自动整理动作条，保留原位置和快捷键。")

    local automatic = ui.Panel(parent, 12, 74, 680, 152)
    ui.Label(automatic, "自动整理", 14, 12, nil, "section")
    local checks = {}
    local function Option(key, title, help, x, y)
        checks[key] = ui.Check(automatic, title, x, y, function(self)
            ns.db[key] = self:GetChecked() and true or false
            ns.Actions:RefreshSettings()
        end)
        if help then ui.Label(automatic, help, x + 28, y + 27, 290, "muted") end
    end
    Option("upgradeRanks", "已有技能自动升阶", "学到更高等级时更新已有按钮。", 14, 39)
    Option("placeNewSpells", "新主动技能自动上栏", "优先当前主动作条，再使用可见附加条空位。", 344, 39)
    Option("preserveLowerRanks", "保留刻意使用的低阶技能", "自动升阶只替换学习前的最高等级。", 14, 94)
    Option("messages", "在聊天窗口提示整理结果", "自动整理完成或没有可用空位时提示。", 344, 94)

    local protection = ui.Panel(parent, 12, 238, 680, 237)
    ui.Label(protection, "保护槽位", 14, 12, nil, "section")
    ui.Label(protection, "受保护的格位会跳过升阶、上栏与撤销。点击列表中的格位可取消保护。", 14, 37, 650, "muted")
    ui.Label(protection, "格位编号（1–" .. ns.maxSlots .. "）", 14, 73)
    local entry = CreateFrame("EditBox", nil, protection, "InputBoxTemplate")
    entry:SetSize(69, 25)
    entry:SetPoint("TOPLEFT", 154, -68)
    entry:SetAutoFocus(false)
    entry:SetNumeric(true)
    entry:SetMaxLetters(3)
    local status = ui.Label(protection, "", 349, 73, 310, "muted")
    local function Protect()
        local slot = ns.ParseSlot(entry:GetText())
        if not slot then
            status:SetText("请输入有效的格位编号。")
            return
        end
        ns.Actions:SetProtectedSlot(slot, true)
        entry:SetText("")
        entry:ClearFocus()
        status:SetText(("已保护格位 %d。"):format(slot))
    end
    ui.Button(protection, "保护格位", 237, 67, 98, Protect)
    entry:SetScript("OnEnterPressed", Protect)
    entry:SetScript("OnEscapePressed", entry.ClearFocus)

    local perPage, page = 24, 1
    local slots, buttons = {}, {}
    local empty = ui.Label(protection, "暂无受保护的格位。", 14, 124, nil, "muted")
    local pageText = ui.Label(protection, "", 495, 207, 64, "muted")
    local previous = ui.Button(protection, "上一页", 404, 199, 76, function()
        page = page - 1
        ns.RefreshProtection()
    end)
    local following = ui.Button(protection, "下一页", 557, 199, 76, function()
        page = page + 1
        ns.RefreshProtection()
    end)
    for index = 1, perPage do
        buttons[index] = ui.Button(protection, "", 14 + ((index - 1) % 8) * 82,
            103 + math.floor((index - 1) / 8) * 30, 72, function()
                local slot = slots[(page - 1) * perPage + index]
                if not slot then return end
                ns.Actions:SetProtectedSlot(slot, false)
                status:SetText(("已取消保护格位 %d。"):format(slot))
            end)
    end
    function ns.RefreshProtection()
        slots = {}
        for slot = 1, ns.maxSlots do
            if ns.Actions:IsProtectedSlot(slot) then slots[#slots + 1] = slot end
        end
        local lastPage = math.max(1, math.ceil(#slots / perPage))
        page = math.min(math.max(1, page), lastPage)
        empty:SetText(#slots == 0 and "暂无受保护的格位。" or "")
        for index, button in ipairs(buttons) do
            local slot = slots[(page - 1) * perPage + index]
            button:SetShown(slot ~= nil)
            if slot then button:SetText(tostring(slot)) end
        end
        previous:SetShown(lastPage > 1)
        following:SetShown(lastPage > 1)
        previous:SetEnabled(page > 1)
        following:SetEnabled(page < lastPage)
        pageText:SetText(lastPage > 1 and ("%d / %d"):format(page, lastPage) or "")
    end

    local manual = ui.Panel(parent, 12, 487, 680, 105)
    ui.Label(manual, "手动整理", 14, 12, nil, "section")
    ui.Button(manual, "升级已有技能", 384, 10, 130, function() ns.Actions:UpgradeNow() end, "primary")
    ui.Button(manual, "撤销上次整理", 526, 10, 140, function() ns.Actions:Undo() end)
    ui.Label(manual, "手动升级将未保护的已有技能统一升到最高等级，包括刻意保留的低阶按钮。", 14, 47, 650, "muted")
    ui.Label(manual, "自动整理会在脱战且鼠标上没有物品或技能时继续。", 14, 72, 650, "muted")

    return function()
        if not ns.db then return end
        for key, check in pairs(checks) do check:SetChecked(ns.db[key]) end
        status:SetText("")
        ns.RefreshProtection()
    end
end

if TinyUI and TinyUI.UI and TinyUI.RegisterPage then
    TinyUI.RegisterPage("skills", "技能助手", BuildEmbedded)
end
