local rowInset, rowPadding = 18, 10
local rowHeight, rowGap = 44, 4
local versionOffset, statusOffset = 300, 184

local function openChattynator(_, command)
    TinyUI.Close()
    -- /chatty toggles the dialog. Bring up an existing one when the hub was opened over it.
    for _, name in ipairs(UISpecialFrames) do
        if type(name) == "string" and name:match("^ChattynatorCustomiseDialog") then
            local dialog = _G[name]
            if dialog and dialog:IsVisible() then
                dialog:Raise()
                return
            end
        end
    end
    command("")
end

local function quickChannelsReady()
    return type(QuickChannelsDB) == "table" and MenuUtil and type(MenuUtil.CreateContextMenu) == "function"
end

local function openQuickChannelsMenu(owner, command)
    -- QuickChannels exposes settings on the right-click handler of its channel buttons.
    if QuickChannelsBar and QuickChannelsBar:IsVisible() then
        for _, channel in ipairs({ QuickChannelsBar:GetChildren() }) do
            if channel:IsObjectType("Button") and channel:IsVisible() and type(channel.entry) == "table" then
                local onClick = channel:GetScript("OnClick")
                if type(onClick) == "function" then
                    TinyUI.Close()
                    onClick(channel, "RightButton")
                    return
                end
            end
        end
    end

    -- A user can hide every channel. Keep the overview button as the menu owner in this case.
    local db = QuickChannelsDB
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateTitle("QuickChannels")
        menu:CreateCheckbox("锁定频道条", function() return db.locked end,
            function() command(db.locked and "unlock" or "lock") end)
        menu:CreateCheckbox("竖排", function() return db.vertical end,
            function() command(db.vertical and "horizontal" or "vertical") end)
        menu:CreateButton("显示全部频道按钮", function() command("showall") end)
    end)
end

local addons = {
    { name = "ShadowedUnitFrames", title = "Shadowed Unit Frames", detail = "玩家、目标和宠物框体", command = "SHADOWEDUF" },
    { name = "Grid2", title = "Grid2", detail = "小队与团队框体", command = "ACECONSOLE_GRID2" },
    { name = "Platynator", title = "Platynator", detail = "姓名板", command = "Platynator" },
    { name = "Chattynator", title = "Chattynator", detail = "主聊天窗口、标签与外观", command = "Chattynator", activeOnly = true,
        openSettings = openChattynator },
    { name = "QuickChannels", title = "QuickChannels", detail = "发言频道快捷条", command = "QUICKCHANNELS", activeOnly = true,
        openSettings = openQuickChannelsMenu, ready = quickChannelsReady },
    { name = "ChatForever", title = "ChatForever", detail = "密语窗口与角色资料", command = "CHATFOREVER", argument = "options", activeOnly = true },
    { name = "TipTac", title = "TipTac", detail = "鼠标提示", command = "TIPTAC" },
    { name = "ExperienceForever", title = "Experience Forever", detail = "经验条与升级统计", command = "ACECONSOLE_EF" },
    { name = "GoodRange", title = "Good Range", detail = "目标距离、姓名板标尺与技能范围", command = "GOODRANGE" },
    { name = "EasyMarksForever", title = "EasyMarks Forever", detail = "团队目标标记与世界标记轮盘", page = "easymarks" },
    { name = "TinyPerf", title = "TinyPerf", detail = "帧数、延迟和本地时间", page = "tinyperf", command = "TINYPERF" },
    { name = "TinySkills", title = "TinySkills", detail = "技能与动作条管理", command = "TINYSKILLS" },
}

local companions = {
    { name = "TipTac_zhCN", title = "TipTac 简体中文补丁", detail = "适配 TipTacOptions 11.27.26" },
    { name = "ExperienceForever_zhCN", title = "Experience Forever 简体中文补丁", detail = "经验条与设置的中文翻译" },
    { name = "GoodRange_zhCN", title = "Good Range 简体中文补丁", detail = "距离标尺、范围标签与设置" },
    { name = "EasyMarksForever_zhCN", title = "EasyMarks Forever 简体中文补丁", detail = "快捷键、操作提示与命令反馈" },
}

local statuses = {
    missing = { label = "未安装", r = 0.64, g = 0.67, b = 0.72 },
    disabled = { label = "未启用", r = 0.91, g = 0.72, b = 0.42 },
    unavailable = { label = "无法加载", r = 0.94, g = 0.56, b = 0.52 },
    ready = { label = "可用 · 未加载", r = 0.79, g = 0.83, b = 0.89 },
    loaded = { label = "已加载", r = 0.53, g = 0.83, b = 0.67 },
}

local function getAddonStatus(name, character)
    if not C_AddOns.DoesAddOnExist(name) then return statuses.missing, "—" end

    local version = C_AddOns.GetAddOnMetadata(name, "Version") or "—"
    local _, loaded = C_AddOns.IsAddOnLoaded(name)
    if loaded then return statuses.loaded, version end
    if C_AddOns.GetAddOnEnableState(name, character) == Enum.AddOnEnableState.None then
        return statuses.disabled, version
    end
    if not C_AddOns.IsAddOnLoadable(name, character, true) then
        return statuses.unavailable, version
    end
    return statuses.ready, version
end

local function currentCharacter()
    local guid = UnitGUID("player")
    if issecretvalue and issecretvalue(guid) then return end
    return guid
end

local function usable(spec, loaded, character)
    if not spec.activeOnly then return loaded end
    return loaded and character ~= nil
        and C_AddOns.GetAddOnEnableState(spec.name, character) > Enum.AddOnEnableState.None
end

local function settingsCommand(spec)
    if spec.ready and not spec.ready() then return end
    local command = spec.command and SlashCmdList[spec.command]
    if type(command) == "function" then return command end
end

local function makeRow(parent, spec)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(rowHeight)

    local background = row:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(1, 1, 1, 0.035)

    local name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    name:SetPoint("TOPLEFT", row, "TOPLEFT", rowPadding, -5)
    name:SetPoint("TOPRIGHT", row, "TOPRIGHT", -versionOffset - rowPadding, -5)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    name:SetText(spec.title)

    local detail = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    detail:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -3)
    detail:SetPoint("TOPRIGHT", name, "BOTTOMRIGHT", 0, -3)
    detail:SetJustifyH("LEFT")
    detail:SetWordWrap(false)
    detail:SetTextColor(0.63, 0.68, 0.74)
    detail:SetText(spec.detail)

    local version = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    version:SetPoint("LEFT", row, "RIGHT", -versionOffset, 0)
    version:SetWidth(versionOffset - statusOffset - rowPadding)
    version:SetJustifyH("LEFT")
    version:SetWordWrap(false)
    version:SetTextColor(0.76, 0.79, 0.84)

    local status = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    status:SetPoint("LEFT", row, "RIGHT", -statusOffset, 0)

    local button
    if spec.command or spec.page then
        button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        button:SetPoint("RIGHT", -rowPadding, 0)
        button:SetSize(80, 23)
        button:SetText("打开设置")
        button:SetScript("OnClick", function(self)
            if not C_AddOns.DoesAddOnExist(spec.name) then return end
            local _, loaded = C_AddOns.IsAddOnLoaded(spec.name)
            if not usable(spec, loaded, currentCharacter()) then return end
            if spec.page and TinyUI.OpenPage(spec.page) then return end
            local handler = settingsCommand(spec)
            if not handler then return end
            if spec.openSettings then
                spec.openSettings(self, handler)
            else
                TinyUI.Close()
                handler(spec.argument or "")
            end
        end)
    end

    return { frame = row, version = version, status = status, button = button }
end

local function refreshRows(list, specs, rows, y, character)
    for _, spec in ipairs(specs) do
        local status, version = getAddonStatus(spec.name, character)
        local active = usable(spec, status == statuses.loaded, character)
        local row = rows[spec.name]
        if spec.activeOnly and not active then
            if row then row.frame:Hide() end
        else
            if not row then
                row = makeRow(list, spec)
                rows[spec.name] = row
            end
            if row.y ~= y then
                row.frame:SetPoint("TOPLEFT", list, "TOPLEFT", rowInset, y)
                row.frame:SetPoint("TOPRIGHT", list, "TOPRIGHT", -rowInset, y)
                row.y = y
            end
            row.frame:Show()
            row.version:SetText(version)
            row.status:SetText(status.label)
            row.status:SetTextColor(status.r, status.g, status.b)
            if row.button then
                local available = (spec.page and TinyUI.HasPage(spec.page)) or settingsCommand(spec) ~= nil
                row.button:SetEnabled(active and available)
            end
            y = y - rowHeight - rowGap
        end
    end
    return y
end

TinyUI.RegisterPage("overview", "插件总览", function(parent)
    local title = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", rowInset, -14)
    title:SetText("插件总览")

    local intro = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    intro:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -7)
    intro:SetTextColor(0.68, 0.73, 0.79)
    intro:SetText("查看当前角色的插件状态，打开已加载插件的设置。")

    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 0, -64)
    scroll:SetPoint("BOTTOMRIGHT", -28, 12)
    local list = CreateFrame("Frame", nil, scroll)
    list:SetSize(math.max(1, scroll:GetWidth()), 1)
    scroll:SetScrollChild(list)
    scroll:HookScript("OnSizeChanged", function(_, width) list:SetWidth(math.max(1, width)) end)

    local toolsLabel = list:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    toolsLabel:SetPoint("TOPLEFT", rowInset + rowPadding, 0)
    toolsLabel:SetText("界面与工具")

    local versionLabel = list:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    versionLabel:SetPoint("TOPLEFT", list, "TOPRIGHT", -rowInset - versionOffset, 0)
    versionLabel:SetText("版本")

    local statusLabel = list:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    statusLabel:SetPoint("TOPLEFT", list, "TOPRIGHT", -rowInset - statusOffset, 0)
    statusLabel:SetText("加载状态")

    local localeLabel = list:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    localeLabel:SetText("简体中文补丁")

    local localeNote = list:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    localeNote:SetTextColor(0.68, 0.73, 0.79)
    localeNote:SetText("补丁在简体中文客户端应用。加载状态只反映补丁是否已加载。")

    local rows, sectionY = {}, nil
    return function()
        local character = currentCharacter()
        local nextY = refreshRows(list, addons, rows, -20, character)
        local bottomY = refreshRows(list, companions, rows, nextY - 32, character)
        if sectionY ~= nextY then
            sectionY = nextY
            localeLabel:SetPoint("TOPLEFT", rowInset + rowPadding, nextY - 12)
            localeNote:SetPoint("TOPLEFT", rowInset + rowPadding, bottomY - 8)
            list:SetHeight(-bottomY + 32)
        end
    end
end)
