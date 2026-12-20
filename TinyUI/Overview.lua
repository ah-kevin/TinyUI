local innerPadding = 13
local rowGap, columnGap = 5, 18
local rowPaddingY, scrollInset = 8, 32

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
        { name = "TinyUI", slash = "/tui", title = "TinyUI 饰品条", detail = "饰品预选、骑乘和游泳换装", page = "trinkets" },
        { name = "ShadowedUnitFrames", slash = "/suf", title = "Shadowed Unit Frames", detail = "玩家、目标和宠物框体", command = "SHADOWEDUF" },
        { name = "Grid2", slash = "/grid2", title = "Grid2", detail = "小队与团队框体", command = "ACECONSOLE_GRID2" },
        { name = "Platynator", slash = "/platynator", title = "Platynator", detail = "姓名板", command = "Platynator" },
        { name = "TinyUI", slash = "/shotwin", title = "攻击计时", detail = "自动射击与魔杖停步提醒", page = "shotwindow" },
        { name = "TinyUI", slash = "/hawk", title = "召唤雄鹰计时", detail = "猎人双鹰倒计时与技能冷却", page = "hawk" },
        { name = "GoodRange", slash = "/grange", title = "Good Range", detail = "目标距离、姓名板标尺与技能范围", command = "GOODRANGE" },
        { name = "EasyMarksForever", slash = "/emf", title = "EasyMarks Forever", detail = "团队目标标记与世界标记轮盘", page = "easymarks" },
        { name = "TinySkills", slash = "/tinyskills", title = "TinySkills", detail = "技能与动作条管理", page = "skills", command = "TINYSKILLS" },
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
        { name = "TinyUI", title = "小地图按钮", detail = "整理小地图周围的插件按钮", page = "minimap" },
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
        { name = "TinyUI", title = "通用设置", detail = "设置窗口和通用选项", page = "general" },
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
        { name = "PostaForever", slash = "/pf", title = "PostaForever", detail = "邮箱管理与邮件设置",
            command = "POSTAFOREVER", argument = "options", installedOnly = true },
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
    disabled = { label = "已禁用", r = 0.91, g = 0.72, b = 0.42 },
    unavailable = { label = "无法加载", r = 0.94, g = 0.56, b = 0.52 },
    ready = { label = "未加载", r = 0.79, g = 0.83, b = 0.89 },
    loaded = { label = "已加载", r = 0.53, g = 0.83, b = 0.67 },
}

local function getAddonStatus(name, character)
    if not C_AddOns.DoesAddOnExist(name) then return statuses.missing, "—", false, false end

    local version = C_AddOns.GetAddOnMetadata(name, "Version") or "—"
    local _, loaded = C_AddOns.IsAddOnLoaded(name)
    local enabled = C_AddOns.GetAddOnEnableState(name, character) > Enum.AddOnEnableState.None
    if not enabled then return statuses.disabled, version, false, loaded end
    if loaded then return statuses.loaded, version, true, true end
    if not C_AddOns.IsAddOnLoadable(name, character, true) then
        return statuses.unavailable, version, true, false
    end
    return statuses.ready, version, true, false
end

local statusFilters = {
    { label = "全部状态" },
    { label = "已启用", matches = function(enabled) return enabled end },
    { label = "已禁用", matches = function(enabled) return not enabled end },
    { label = "未加载", matches = function(_, loaded) return not loaded end },
}
local builtinStatus = { label = "内置功能", r = 0.63, g = 0.82, b = 0.78 }
local unavailableReasons = {
    [statuses.missing] = "尚未安装此插件",
    [statuses.disabled] = "此插件在当前角色已禁用",
    [statuses.unavailable] = "此插件当前无法加载，请在游戏插件列表中查看原因",
    [statuses.ready] = "此插件尚未加载",
}

local aliases = {
    ShadowedUnitFrames = "SUF 头像 玩家头像 目标头像 宠物头像 单位框架",
    Grid2 = "团队框架 小队框架 治疗框体",
    ThreatClassic2 = "仇恨 仇恨监控 仇恨表 仇恨统计",
    Chattynator = "聊天 聊天框 聊天栏 聊天增强",
    ChatForever = "聊天 私聊 悄悄话 密聊",
    Baganator = "背包 背包整合 包裹 仓库 银行",
    Syndicator = "背包记录 物品查询 仓库",
    QuestItemCleaner = "任务清理 清理任务物品 清理任务道具 废弃任务物品",
    Questie = "任务助手 任务提示 任务地点",
    TinyPerf = "性能 FPS 网络延迟 时钟",
    TinySkills = "技能条 技能栏 快捷栏 动作条",
}

local function favoriteKey(spec)
    return spec.name == "TinyUI" and ("page:" .. spec.page) or ("addon:" .. spec.name)
end

local function isFavorite(spec)
    local saved = TinyUIDB and TinyUIDB.favorites
    return type(saved) == "table" and saved[favoriteKey(spec)] == true
end

local function toggleFavorite(spec)
    TinyUIDB = TinyUIDB or {}
    if type(TinyUIDB.favorites) ~= "table" then TinyUIDB.favorites = {} end
    TinyUIDB.favorites[favoriteKey(spec)] = not isFavorite(spec) and true or nil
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

local function makeRow(parent, spec, refresh)
    local ui = TinyUI.UI
    local frame = CreateFrame("Frame", nil, parent)

    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.063, 0.101, 0.128, 1)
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
    if spec.command or spec.page or spec.resolve then
        settingsButton = ui.Button(frame, spec.action or "打开设置", 0, 0, 80, function(self)
            openSettings(spec, self)
        end)
    end
    local favorite = ui.Button(frame, "☆", 0, 0, 32, function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        toggleFavorite(spec)
        refresh(isFavorite(spec))
    end)
    favorite:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(isFavorite(spec) and "取消置顶" or "添加到常用")
        GameTooltip:Show()
    end)
    favorite:HookScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    local toggle
    if spec.toggleLabel and TinyUI.CreateQuestieTooltipToggle then
        toggle = TinyUI.CreateQuestieTooltipToggle(frame, spec.toggleLabel)
        toggle:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", innerPadding - 3, rowPaddingY - 2)
    end
    return { frame = frame, indicator = indicator, name = name, detail = detail, status = status, toggle = toggle,
        version = version, slash = slash, settingsButton = settingsButton, favorite = favorite }
end

local function matches(spec, query)
    if query == "" then return true end
    local searchText = table.concat({ spec.name, spec.title, spec.detail, spec.toggleLabel or "",
        displayedCommand(spec) or "", aliases[spec.name] or "" }, " "):lower()
    for word in query:gmatch("%S+") do
        if not searchText:find(word, 1, true) then return false end
    end
    return true
end

local function rowStatus(spec, character, state)
    if spec.name == "TinyUI" then
        if not state.matches and TinyUI.HasPage(spec.page) then return builtinStatus, "", true end
        return
    end
    local status, version, enabled, loaded = getAddonStatus(spec.name, character)
    local active = usable(spec, loaded, character)
    if spec.activeOnly and not active then return end
    if spec.installedOnly and status == statuses.missing then return end
    if state.matches and (status == statuses.missing or not state.matches(enabled, loaded)) then return end
    return status, version, active, loaded
end

local function updateRows(list, section, favorites, rows, view, totals, refresh)
    local category = section.category
    section.rows = {}
    for _, spec in ipairs(category.entries) do
        local row = rows[spec]
        local status, version, active, loaded
        if (not view.category or view.category == category) and matches(spec, view.query) then
            status, version, active, loaded = rowStatus(spec, view.character, view.state)
        end
        if status then
            if not row then
                row = makeRow(list, spec, refresh)
                rows[spec] = row
            end
            local favorite = isFavorite(spec)
            row.frame:Show()
            row.version:SetText(version)
            row.status:SetText(status == statuses.disabled and loaded and "已禁用（待重载）" or status.label)
            row.status:SetTextColor(status.r, status.g, status.b)
            row.indicator:SetColorTexture(status.r, status.g, status.b, 0.8)
            row.favorite:SetText(favorite and "★" or "☆")
            row.favorite:SetSelected(favorite)
            if row.settingsButton then
                local available = (spec.page and TinyUI.HasPage(spec.page)) or settingsCommand(spec) ~= nil
                local reason = not active and unavailableReasons[status] or "当前没有可用的设置入口"
                row.settingsButton:SetAvailable(active and available or false, reason)
            end
            local destination = favorite and favorites.rows or section.rows
            destination[#destination + 1] = row
            local kind = spec.name == "TinyUI" and "pages" or (category.locale and "patches" or "addons")
            totals[kind] = totals[kind] + 1
        elseif row then
            row.frame:Hide()
        end
    end
    section.label:SetShown(#section.rows > 0)
end

local function placeText(label, parent, x, y, width)
    label:ClearAllPoints()
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    label:SetWidth(width)
    label:SetHeight(0)
    return math.ceil(label:GetStringHeight() or 0)
end

local function columnsFor(width)
    local available = width - 2 * innerPadding - 3 * columnGap
    local metadataWidth = math.min(116, math.floor(available * 0.25))
    local commandWidth = math.min(120, math.floor(available * 0.29))
    local actionWidth = width >= 560 and 120 or 80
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
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -y)
        frame:SetWidth(width)
        local info, metadata, command, action = columns.info, columns.metadata, columns.command, columns.action
        local textY = rowPaddingY
        local nameHeight = placeText(row.name, frame, info.x, textY, info.width)
        local detailHeight = placeText(row.detail, frame, info.x, textY + nameHeight + 3, info.width)
        local statusHeight = placeText(row.status, frame, metadata.x, textY, metadata.width)
        local versionHeight = placeText(row.version, frame, metadata.x, textY + statusHeight + 3, metadata.width)
        local metadataHeight = versionHeight == 0 and statusHeight or (statusHeight + versionHeight + 3)
        local slashHeight = placeText(row.slash, frame, command.x, textY, command.width)
        local button = row.settingsButton
        local buttonHeight = 28
        local favoriteWidth, favoriteX, favoriteY = 32, action.x + action.width - 32, textY
        if button then
            local inline = action.width >= 120
            button:SetWidth(inline and (action.width - favoriteWidth - 6) or action.width)
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", frame, "TOPLEFT", action.x, -textY)
            if not inline then
                favoriteY = textY + buttonHeight + 4
                buttonHeight = buttonHeight + 32
            end
        end
        row.favorite:ClearAllPoints()
        row.favorite:SetPoint("TOPLEFT", frame, "TOPLEFT", favoriteX, -favoriteY)
        local height = 2 * rowPaddingY + math.max(nameHeight + detailHeight + 3,
            metadataHeight, slashHeight, buttonHeight)
        if row.toggle then height = height + row.toggle:GetHeight() + 3 end
        frame:SetHeight(height)
        y = y + height + rowGap
    end
    return y
end

TinyUI.RegisterPage("overview", "插件总览", function(parent)
    local ui = TinyUI.UI
    local summary = ui.Header(parent, "插件总览", "收藏跨角色共享", "")
    local filter = ui.Button(parent, "全部分类", 12, 74, 118)
    local stateFilter = ui.Button(parent, "全部状态", 138, 74, 112)
    for _, button in ipairs({filter, stateFilter}) do
        local arrow = ui.Label(button, "▾", 0, 0, nil, "muted")
        arrow:ClearAllPoints()
        arrow:SetPoint("RIGHT", button, "RIGHT", -9, 0)
    end

    local search = CreateFrame("EditBox", nil, parent, "SearchBoxTemplate")
    search:SetPoint("TOPLEFT", parent, "TOPLEFT", 270, -76)
    search:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -12, -76)
    search:SetHeight(24)
    search:SetAutoFocus(false)
    if search.Instructions then search.Instructions:SetText("搜索插件、中文名称或聊天命令") end

    local header = ui.Panel(parent, 12, 112, 660, 28)
    header:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -scrollInset, -112)
    local headings = {
        info = textField(header, "插件与功能", "GameFontHighlightSmall", 0.69, 0.84, 0.84),
        metadata = textField(header, "状态 / 版本", "GameFontHighlightSmall", 0.69, 0.84, 0.84),
        command = textField(header, "聊天命令", "GameFontHighlightSmall", 0.69, 0.84, 0.84),
        action = textField(header, "操作", "GameFontHighlightSmall", 0.69, 0.84, 0.84),
    }

    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -7)
    scroll:SetPoint("BOTTOMRIGHT", -scrollInset, 12)
    local list = CreateFrame("Frame", nil, scroll)
    list:SetSize(math.max(1, scroll:GetWidth()), 1)
    scroll:SetScrollChild(list)

    local empty = textField(list, "没有匹配的插件", "GameFontHighlight", 0.69, 0.80, 0.83)
    local favorites = { label = ui.Label(list, "常用", 0, 0, nil, "accent"), rows = {} }
    local rows, sections = {}, {favorites}
    for _, category in ipairs(categories) do
        local label = textField(list, category.title, "GameFontNormal", 0.62, 0.85, 0.82)
        sections[#sections + 1] = { category = category, label = label, rows = {} }
    end

    local view = { state = statusFilters[1] }
    local viewportWidth
    local function relayout()
        local width = scroll:GetWidth()
        if width < 270 then return end
        viewportWidth = width
        list:SetWidth(width)
        local columns = columnsFor(width)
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
                y = y + placeText(section.label, list, innerPadding, y, width - 2 * innerPadding) + 7
                y = layoutRows(list, section.rows, columns, width, y)
            end
        end
        if y == 0 then placeText(empty, list, innerPadding, 12, width - 2 * innerPadding) end
        list:SetHeight(math.max(60, y + 4))
    end

    local function refresh(revealFavorite)
        if revealFavorite then scroll:SetVerticalScroll(0) end
        view.character = currentCharacter()
        view.query = (search:GetText() or ""):lower():match("^%s*(.-)%s*$")
        local totals = { pages = 0, addons = 0, patches = 0 }
        favorites.rows = {}
        for _, section in ipairs(sections) do
            if section.category then updateRows(list, section, favorites, rows, view, totals, refresh) end
        end
        favorites.label:SetShown(#favorites.rows > 0)
        empty:SetText(view.category and "此分类没有匹配的插件" or "没有匹配的插件")
        empty:SetShown(totals.pages + totals.addons + totals.patches == 0)
        summary:SetText(("%d 项内置功能 · %d 个独立插件 · %d 个简中补丁"):format(totals.pages, totals.addons, totals.patches))
        relayout()
    end

    local function refreshFromTop()
        scroll:SetVerticalScroll(0)
        refresh()
    end

    scroll:HookScript("OnSizeChanged", function(_, width)
        if width ~= viewportWidth then relayout() end
    end)
    filter:SetScript("OnClick", function(owner)
        MenuUtil.CreateContextMenu(owner, function(_, menu)
            local function addOption(title, category)
                menu:CreateRadio(title, function() return view.category == category end, function()
                    view.category = category
                    filter:SetText(title)
                    refreshFromTop()
                end)
            end
            addOption("全部分类", nil)
            for _, category in ipairs(categories) do addOption(category.title, category) end
        end)
    end)
    stateFilter:SetScript("OnClick", function(owner)
        MenuUtil.CreateContextMenu(owner, function(_, menu)
            for _, state in ipairs(statusFilters) do
                menu:CreateRadio(state.label, function() return view.state == state end, function()
                    view.state = state
                    stateFilter:SetText(state.label)
                    refreshFromTop()
                end)
            end
        end)
    end)
    search:HookScript("OnTextChanged", refreshFromTop)
    return refresh
end)
