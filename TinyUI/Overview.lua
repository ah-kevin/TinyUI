local rowInset, innerPadding = 4, 13
local rowGap, columnGap = 5, 18
local rowPaddingY, scrollInset = 8, 23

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

local function categoryHandler(category)
    if category and Settings and Settings.OpenToCategory then
        return function() Settings.OpenToCategory(category:GetID()) end
    end
end

local categories = {
    { title = "战斗与团队", entries = {
        { name = "TinyUI", slash = "/tui", title = "TinyUI 饰品条", detail = "上方和下方饰品的使用与冷却", page = "trinkets" },
        { name = "ShadowedUnitFrames", slash = "/suf", title = "Shadowed Unit Frames", detail = "玩家、目标和宠物框体", command = "SHADOWEDUF" },
        { name = "Grid2", slash = "/grid2", title = "Grid2", detail = "小队与团队框体", command = "ACECONSOLE_GRID2" },
        { name = "Platynator", slash = "/platynator", title = "Platynator", detail = "姓名板", command = "Platynator" },
        { name = "TinyUI", slash = "/shotwin", title = "攻击计时", detail = "自动射击、魔杖停步提醒与计时条外观", page = "shotwindow" },
        { name = "TinyUI", slash = "/hawk", title = "召唤雄鹰计时", detail = "猎人双鹰倒计时与技能冷却", page = "hawk" },
        { name = "GoodRange", slash = "/grange", title = "Good Range", detail = "目标距离、姓名板标尺与技能范围", command = "GOODRANGE" },
        { name = "EasyMarksForever", slash = "/emf", title = "EasyMarks Forever", detail = "团队目标标记与世界标记轮盘", page = "easymarks" },
        { name = "TinySkills", slash = "/tinyskills", title = "TinySkills", detail = "技能与动作条管理", command = "TINYSKILLS" },
        { name = "ThreatClassic2", slash = "/tc2", title = "ThreatClassic2", detail = "仇恨排名和 OT 警报",
            command = "TC2_SLASHCMD", installedOnly = true },
        { name = "DBM-Core", slash = "/dbm", title = "DBM", detail = "首领技能提醒和倒计时",
            command = "DEADLYBOSSMODS", dialog = "DBM_GUI_OptionsFrame", installedOnly = true },
        { name = "GearInsight_Forever", slash = "/gif", title = "GearInsight 无限版", detail = "装备推荐、天赋与功能设置",
            command = "GEARINSIGHTFOREVER", argument = "set", installedOnly = true },
        { name = "Details", slash = "/details", title = "Details!", detail = "伤害统计及其扩展", command = "DETAILS", argument = "options", installedOnly = true },
        { name = "NytheraFonts", slash = "/nfont", title = "NytheraFonts", detail = "战斗飘字、字体和描边", command = "NYTHERAFONTS", installedOnly = true },
        { name = "ProcDoc", slash = "/procdoc", title = "ProcDoc", detail = "职业触发提醒和倒计时", command = "PROCDOC",
            installedOnly = true, dialog = "ProcDocOptionsFrame" },
    } },
    { title = "任务与地图", entries = {
        { name = "ExperienceForever", slash = "/ef", title = "Experience Forever", detail = "经验条与升级统计", command = "ACECONSOLE_EF" },
        { name = "BasicMinimap", slash = "/bmm", title = "BasicMinimap", detail = "小地图尺寸、布局和按钮", command = "BASICMINIMAP", installedOnly = true },
        { name = "DungeonMaps", slash = "/dmaps", title = "Dungeon Maps", detail = "副本地图、首领和路线",
            command = "DUNGEONMAPS", argument = "options", installedOnly = true },
        { name = "DungeonsForever", slash = "/dfset", title = "无限副本手册", detail = "副本、任务、专业和各资料模块的设置",
            command = "DUNGEONSFOREVERSETTINGS", installedOnly = true },
        { name = "ForeverBestiaryPetHunter", slash = "/bestiary", title = "Forever Bestiary", detail = "猎人宠物图鉴与地图", command = "FBPETHUNTER",
            argument = "options", installedOnly = true },
        { name = "Lueur", slash = "/lueur", title = "Lueur", detail = "任务物品、宝箱和采集点高亮",
            command = "LUEUR", argument = "menu", dialog = "LueurMenu", installedOnly = true },
        { name = "OpenMap", slash = "/openmap", title = "OpenMap", detail = "世界地图、标记和图层", command = "OPENMAP", installedOnly = true },
        { name = "Polestar", slash = "/polestar", title = "Polestar", detail = "练级指南、导航和任务辅助", command = "POLESTAR", argument = "options", installedOnly = true },
        { name = "Questie", slash = "/questie", title = "Questie", detail = "地图标记与任务追踪",
            toggleLabel = "任务悬浮提示", command = "ACECONSOLE_QUESTIE", installedOnly = true },
        { name = "QuestieTrace", slash = "/qlt", title = "QuestieTrace", detail = "任务数据记录与导出设置", installedOnly = true,
            resolve = function()
                return categoryHandler(Settings and Settings.GetCategory and Settings.GetCategory("QuestieTrace"))
            end },
        { name = "WaypointUI", slash = "/waypoint", title = "Waypoint UI", detail = "导航光柱和目标标记", installedOnly = true,
            resolve = function() return WaypointUIAPI and WaypointUIAPI.OpenSettingsUI end },
    } },
    { title = "界面与聊天", entries = {
        { name = "TinyUI", slash = "/qch", title = "频道快捷条", detail = "聊天频道切换与外观", page = "channels" },
        { name = "Chattynator", slash = "/chatty", title = "Chattynator", detail = "主聊天窗口、标签与外观", command = "Chattynator", activeOnly = true,
            openSettings = openChattynator },
        { name = "ChatForever", slash = "/cf", title = "ChatForever", detail = "密语窗口与角色资料", command = "CHATFOREVER", argument = "options", activeOnly = true },
        { name = "TipTac", slash = "/tip", title = "TipTac", detail = "鼠标提示", command = "TIPTAC" },
        { name = "TinyPerf", slash = "/tinyperf", title = "TinyPerf", detail = "帧数、延迟和本地时间", page = "tinyperf", command = "TINYPERF" },
        { name = "BlizzMove", slash = "/blizzmove", title = "BlizzMove", detail = "暴雪窗口位置和缩放", command = "ACECONSOLE_BLIZZMOVE", installedOnly = true },
        { name = "DialogueUI", title = "Dialogue UI", detail = "NPC 对话和任务窗口", installedOnly = true,
            resolve = function() return DialogueUI_ShowSettingsFrame end },
        { name = "Leatrix_Plus", slash = "/ltp", title = "Leatrix Plus", detail = "界面增强和便捷功能", command = "Leatrix_Plus", installedOnly = true },
    } },
    { title = "背包与交易", entries = {
        { name = "TinyUI", title = "出发前清单", detail = "装备耐久、背包空格和弹药提醒", page = "departure" },
        { name = "QuestItemCleaner", slash = "/qi", title = "QuestItemCleaner", detail = "任务物品管理与清理",
            command = "QUESTITEMCLEANER", action = "打开面板", dialog = "QuestItemCleanerFrame", installedOnly = true },
        { name = "Auctionator", slash = "/atr", title = "Auctionator", detail = "拍卖行、购物清单和价格提示", installedOnly = true,
            resolve = function() return categoryHandler(Auctionator and Auctionator.State and Auctionator.State.OptionsCategory) end },
        { name = "Baganator", slash = "/baganator", title = "Baganator", detail = "背包、银行和物品分类", command = "Baganator", installedOnly = true },
        { name = "BulkGoods", title = "Bulk Goods", detail = "按住 Shift 点击商人物品可批量购买", installedOnly = true },
        { name = "Syndicator", slash = "/syndicator", title = "Syndicator", detail = "跨角色物品记录和提示", command = "Syndicator", installedOnly = true },
    } },
    { title = "简中补丁", locale = true, entries = {
        { name = "ProcDoc_zhCN", title = "ProcDoc 简体中文补丁", detail = "触发提醒、设置向导和操作提示" },
        { name = "NytheraFonts_zhCN", title = "NytheraFonts 简体中文补丁", detail = "战斗字体、预览、配置方案和操作反馈" },
        { name = "DF_CNLocale", title = "无限副本手册中文语言开关", detail = "语言选项在无限副本手册中", installedOnly = true },
        { name = "TipTac_zhCN", slash = "/tipzh", title = "TipTac 简体中文补丁", detail = "适配 TipTacOptions 11.27.26" },
        { name = "ExperienceForever_zhCN", title = "Experience Forever 简体中文补丁", detail = "经验条与设置的中文翻译" },
        { name = "GoodRange_zhCN", title = "Good Range 简体中文补丁", detail = "距离标尺、范围标签与设置" },
        { name = "EasyMarksForever_zhCN", title = "EasyMarks Forever 简体中文补丁", detail = "快捷键、操作提示与命令反馈" },
    } },
}

local statuses = {
    missing = { label = "未安装", r = 0.64, g = 0.67, b = 0.72 },
    disabled = { label = "未启用", r = 0.91, g = 0.72, b = 0.42 },
    unavailable = { label = "无法加载", r = 0.94, g = 0.56, b = 0.52 },
    ready = { label = "未加载", r = 0.79, g = 0.83, b = 0.89 },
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
    local command = spec.resolve and spec.resolve() or (spec.command and SlashCmdList[spec.command])
    if type(command) == "function" then return command end
end

local function openSettings(spec, button)
    if not C_AddOns.DoesAddOnExist(spec.name) then return end
    local _, loaded = C_AddOns.IsAddOnLoaded(spec.name)
    if not usable(spec, loaded, currentCharacter()) then return end
    if spec.page and TinyUI.OpenPage(spec.page) then return end
    local handler = settingsCommand(spec)
    if not handler then return end
    if spec.openSettings then
        spec.openSettings(button, handler)
    else
        TinyUI.Close()
        -- Some slash commands toggle a window. Keep an already open dialog visible.
        local dialog = spec.dialog and _G[spec.dialog]
        if dialog and dialog:IsVisible() then
            dialog:Raise()
        else
            handler(spec.argument or "")
        end
    end
end

local function displayedCommand(spec)
    if not spec.slash then return end
    return spec.argument and (spec.slash .. " " .. spec.argument) or spec.slash
end

local function makeSettingsButton(row, spec)
    local button = CreateFrame("Button", nil, row)
    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    local glow = button:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints()
    glow:SetColorTexture(0.48, 0.81, 0.77, 0.20)
    local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("CENTER")
    button:SetFontString(label)
    button:SetText(spec.action or "打开设置")
    button.label = label
    button:SetScript("OnClick", function(self) openSettings(spec, self) end)
    button.UpdateAvailability = function(self, enabled)
        if self.available == enabled then return end
        self.available = enabled
        self:SetEnabled(enabled)
        if enabled then
            background:SetColorTexture(0.113, 0.287, 0.289, 1)
            label:SetTextColor(0.86, 0.98, 0.95)
        else
            background:SetColorTexture(0.091, 0.13, 0.15, 1)
            label:SetTextColor(0.48, 0.59, 0.63)
        end
    end
    return button
end

local function textField(parent, text, font, r, g, b)
    local label = parent:CreateFontString(nil, "ARTWORK", font)
    label:SetJustifyH("LEFT")
    label:SetJustifyV("TOP")
    label:SetWordWrap(true)
    label:SetNonSpaceWrap(true)
    label:SetTextColor(r, g, b)
    label:SetText(text)
    return label
end

local function makeRow(parent, spec)
    local frame = CreateFrame("Frame", nil, parent)

    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.069, 0.122, 0.140, 1)
    local indicator = frame:CreateTexture(nil, "ARTWORK")
    indicator:SetPoint("TOPLEFT", 0, -9)
    indicator:SetPoint("BOTTOMLEFT", 0, 9)
    indicator:SetWidth(2)

    local name = textField(frame, spec.title, "GameFontHighlight", 0.91, 0.96, 0.96)
    local detail = textField(frame, spec.detail, "GameFontHighlightSmall", 0.67, 0.77, 0.81)
    local status = textField(frame, "", "GameFontHighlightSmall", 0.82, 0.91, 0.92)
    local version = textField(frame, "", "GameFontHighlightSmall", 0.62, 0.74, 0.78)
    local command = displayedCommand(spec)
    local slash = textField(frame, command or "—", "GameFontHighlightSmall",
        command and 0.55 or 0.48, command and 0.87 or 0.61, command and 0.84 or 0.65)

    local settingsButton
    if spec.command or spec.page or spec.resolve then settingsButton = makeSettingsButton(frame, spec) end
    local toggle
    if spec.toggleLabel and TinyUI.CreateQuestieTooltipToggle then
        toggle = TinyUI.CreateQuestieTooltipToggle(frame, spec.toggleLabel)
        toggle:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", innerPadding - 3, rowPaddingY - 2)
    end
    return { frame = frame, indicator = indicator, name = name, detail = detail, status = status, toggle = toggle,
        version = version, slash = slash, settingsButton = settingsButton }
end

local function matches(spec, query)
    if query == "" then return true end
    return (spec.name .. " " .. spec.title .. " " .. spec.detail .. " " .. (spec.toggleLabel or "") .. " " .. (displayedCommand(spec) or ""))
        :lower():find(query, 1, true) ~= nil
end

local function updateRows(list, specs, rows, character, query, included)
    local visible = {}
    for _, spec in ipairs(specs) do
        -- Built-in pages share the TinyUI addon name, but each needs its own row.
        local row = rows[spec]
        local status, version
        if included and (spec.name ~= "TinyUI" or TinyUI.HasPage(spec.page)) and matches(spec, query) then
            status, version = getAddonStatus(spec.name, character)
        end
        local active = usable(spec, status == statuses.loaded, character)
        if not status or (spec.activeOnly and not active) or (spec.installedOnly and status == statuses.missing) then
            if row then row.frame:Hide() end
        else
            if not row then
                row = makeRow(list, spec)
                rows[spec] = row
            end
            row.frame:Show()
            row.version:SetText(version)
            row.status:SetText(status.label)
            row.status:SetTextColor(status.r, status.g, status.b)
            row.indicator:SetColorTexture(status.r, status.g, status.b, 0.9)
            if row.settingsButton then
                local available = (spec.page and TinyUI.HasPage(spec.page)) or settingsCommand(spec) ~= nil
                row.settingsButton:UpdateAvailability(active and available or false)
            end
            visible[#visible + 1] = row
        end
    end
    return visible
end

local function textWidth(label)
    return math.ceil(label:GetUnboundedStringWidth() or 0)
end

local function placeText(label, parent, x, y, width)
    label:ClearAllPoints()
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    label:SetWidth(width)
    label:SetHeight(0)
    return math.ceil(label:GetStringHeight() or 0)
end

local function columnsFor(width, headings, sections)
    local metadataWidth = math.max(98, textWidth(headings.metadata))
    local commandWidth = math.max(116, textWidth(headings.command))
    local actionWidth = 80
    for _, section in ipairs(sections) do
        for _, row in ipairs(section.rows) do
            metadataWidth = math.max(metadataWidth, textWidth(row.status), math.min(138, textWidth(row.version)))
            commandWidth = math.max(commandWidth, textWidth(row.slash))
            if row.settingsButton then actionWidth = math.max(actionWidth, textWidth(row.settingsButton.label) + 18) end
        end
    end
    local available = width - 2 * innerPadding - 3 * columnGap
    metadataWidth = math.min(metadataWidth, math.floor(available * 0.25))
    commandWidth = math.min(commandWidth, math.floor(available * 0.29))
    actionWidth = math.min(actionWidth, math.floor(available * 0.22))
    local infoWidth = available - metadataWidth - commandWidth - actionWidth
    local metadataX = innerPadding + infoWidth + columnGap
    local commandX = metadataX + metadataWidth + columnGap
    return {
        info = { x = innerPadding, width = infoWidth },
        metadata = { x = metadataX, width = metadataWidth },
        command = { x = commandX, width = commandWidth },
        action = { x = commandX + commandWidth + columnGap, width = actionWidth },
    }
end

local function layoutRows(list, rows, columns, width, y)
    for _, row in ipairs(rows) do
        local frame = row.frame
        frame:SetPoint("TOPLEFT", list, "TOPLEFT", rowInset, -y)
        frame:SetWidth(width)
        local info, metadata, command, action = columns.info, columns.metadata, columns.command, columns.action
        local textY = rowPaddingY
        local nameHeight = placeText(row.name, frame, info.x, textY, info.width)
        local detailHeight = placeText(row.detail, frame, info.x, textY + nameHeight + 3, info.width)
        local statusHeight = placeText(row.status, frame, metadata.x, textY, metadata.width)
        local versionHeight = placeText(row.version, frame, metadata.x, textY + statusHeight + 3, metadata.width)
        local slashHeight = placeText(row.slash, frame, command.x, textY, command.width)
        local button = row.settingsButton
        local buttonHeight = button and math.max(25, math.ceil(button.label:GetStringHeight() or 0) + 8) or 0
        if button then
            button:SetSize(action.width, buttonHeight)
            button:SetPoint("TOPLEFT", frame, "TOPLEFT", action.x, -textY)
        end
        local height = 2 * rowPaddingY + math.max(nameHeight + detailHeight + 3,
            statusHeight + versionHeight + 3, slashHeight, buttonHeight)
        if row.toggle then height = height + row.toggle:GetHeight() + 3 end
        frame:SetHeight(height)
        y = y + height + rowGap
    end
    return y
end

TinyUI.RegisterPage("overview", "插件总览", function(parent)
    local title = textField(parent, "插件总览", "GameFontNormalLarge", 0.87, 0.97, 0.96)
    title:SetPoint("TOPLEFT", innerPadding, -10)

    local summary = textField(parent, "", "GameFontHighlightSmall", 0.64, 0.76, 0.80)
    summary:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -7)

    local search = CreateFrame("EditBox", nil, parent, "SearchBoxTemplate")
    search:SetPoint("TOPRIGHT", -scrollInset, -13)
    search:SetSize(182, 25)
    search:SetAutoFocus(false)
    if search.Instructions then search.Instructions:SetText("搜索插件") end

    local filter = CreateFrame("Button", nil, parent)
    filter:SetPoint("RIGHT", search, "LEFT", -10, 0)
    filter:SetSize(122, 25)
    local filterBackground = filter:CreateTexture(nil, "BACKGROUND")
    filterBackground:SetAllPoints()
    filterBackground:SetColorTexture(0.105, 0.204, 0.219, 1)
    local filterHighlight = filter:CreateTexture(nil, "HIGHLIGHT")
    filterHighlight:SetAllPoints()
    filterHighlight:SetColorTexture(0.44, 0.73, 0.71, 0.21)
    local filterLabel = textField(filter, "全部分类", "GameFontHighlightSmall", 0.86, 0.95, 0.94)
    filterLabel:SetPoint("LEFT", 10, 0)
    filterLabel:SetPoint("RIGHT", -20, 0)
    filterLabel:SetWordWrap(false)
    filter:SetFontString(filterLabel)
    filter:SetText("全部分类")
    local arrow = filter:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    arrow:SetPoint("RIGHT", -7, 0)
    arrow:SetTextColor(0.63, 0.84, 0.82)
    arrow:SetText("▾")

    local header = CreateFrame("Frame", nil, parent)
    header:SetPoint("TOPLEFT", rowInset, -63)
    header:SetPoint("TOPRIGHT", -scrollInset - rowInset, -63)
    header:SetHeight(24)
    local headerSurface = header:CreateTexture(nil, "BACKGROUND")
    headerSurface:SetAllPoints()
    headerSurface:SetColorTexture(0.090, 0.170, 0.185, 1)
    local headings = {
        info = textField(header, "插件与功能", "GameFontHighlightSmall", 0.69, 0.84, 0.84),
        metadata = textField(header, "状态 / 版本", "GameFontHighlightSmall", 0.69, 0.84, 0.84),
        command = textField(header, "聊天命令", "GameFontHighlightSmall", 0.69, 0.84, 0.84),
    }

    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT", -rowInset, -7)
    scroll:SetPoint("BOTTOMRIGHT", -scrollInset, 12)
    local list = CreateFrame("Frame", nil, scroll)
    list:SetSize(math.max(1, scroll:GetWidth()), 1)
    scroll:SetScrollChild(list)

    local empty = textField(list, "没有匹配的插件", "GameFontHighlight", 0.69, 0.80, 0.83)
    local rows, sections = {}, {}
    for _, category in ipairs(categories) do
        local label = textField(list, category.title, "GameFontNormal", 0.62, 0.85, 0.82)
        sections[#sections + 1] = { category = category, label = label, rows = {} }
    end

    local selectedCategory
    local viewportWidth
    local function relayout()
        local width = scroll:GetWidth()
        local rowWidth = width - 2 * rowInset
        if rowWidth < 100 then return end
        viewportWidth = width
        list:SetWidth(width)
        local columns = columnsFor(rowWidth, headings, sections)
        local headerHeight = 0
        for name, label in pairs(headings) do
            local column = columns[name]
            headerHeight = math.max(headerHeight, placeText(label, header, column.x, 5, column.width))
        end
        header:SetHeight(headerHeight + 10)
        local y = 0
        for _, section in ipairs(sections) do
            if #section.rows > 0 then
                if y > 0 then y = y + 10 end
                y = y + placeText(section.label, list, rowInset + innerPadding, y, rowWidth - 2 * innerPadding) + 7
                y = layoutRows(list, section.rows, columns, rowWidth, y)
            end
        end
        if y == 0 then placeText(empty, list, rowInset + innerPadding, 12, rowWidth - 2 * innerPadding) end
        list:SetHeight(math.max(60, y + 4))
    end

    local function refresh()
        local character = currentCharacter()
        local query = (search:GetText() or ""):lower():match("^%s*(.-)%s*$")
        local addons, companions = 0, 0
        for _, section in ipairs(sections) do
            local category = section.category
            local included = not selectedCategory or selectedCategory == category
            section.rows = updateRows(list, category.entries, rows, character, query, included)
            local count = #section.rows
            section.label:SetShown(count > 0)
            if category.locale then companions = companions + count else addons = addons + count end
        end
        empty:SetText(selectedCategory and "此分类没有匹配的插件" or "没有匹配的插件")
        empty:SetShown(addons + companions == 0)
        summary:SetText(("%d 个插件 · %d 个简中补丁"):format(addons, companions))
        relayout()
    end
    scroll:HookScript("OnSizeChanged", function(_, width)
        if width ~= viewportWidth then relayout() end
    end)
    filter:SetScript("OnClick", function(owner)
        MenuUtil.CreateContextMenu(owner, function(_, menu)
            local function addOption(title, category)
                menu:CreateRadio(title, function() return selectedCategory == category end, function()
                    selectedCategory = category
                    filter:SetText(title)
                    scroll:SetVerticalScroll(0)
                    refresh()
                end)
            end
            addOption("全部分类", nil)
            for _, category in ipairs(categories) do addOption(category.title, category) end
        end)
    end)
    search:HookScript("OnTextChanged", function()
        scroll:SetVerticalScroll(0)
        refresh()
    end)
    return refresh
end)
