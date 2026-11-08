local addons = {
    { name = "ShadowedUnitFrames", title = "Shadowed Unit Frames", detail = "玩家、目标和宠物框体", command = "SHADOWEDUF" },
    { name = "Grid2", title = "Grid2", detail = "小队与团队框体", command = "ACECONSOLE_GRID2" },
    { name = "Platynator", title = "Platynator", detail = "姓名板", command = "Platynator" },
    { name = "TipTac", title = "TipTac", detail = "鼠标提示", command = "TIPTAC" },
    { name = "ExperienceForever", title = "Experience Forever", detail = "经验条与升级统计", command = "ACECONSOLE_EF" },
    { name = "TinyPerf", title = "TinyPerf", detail = "帧数、延迟和本地时间", command = "TINYPERF" },
    { name = "TinySkills", title = "TinySkills", detail = "技能与动作条管理", command = "TINYSKILLS" },
}

local companions = {
    { name = "TipTac_zhCN", title = "TipTac 简体中文补丁", detail = "词表基于 TipTacOptions 10.20.26" },
    { name = "ExperienceForever_zhCN", title = "Experience Forever 简体中文补丁", detail = "适用于 Experience Forever 1.2.1" },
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

local function makeRow(parent, spec, y)
    local row = CreateFrame("Frame", nil, parent)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, y)
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -18, y)
    row:SetHeight(35)

    local background = row:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(1, 1, 1, 0.035)

    local name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    name:SetPoint("TOPLEFT", 9, -4)
    name:SetText(spec.title)

    local detail = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    detail:SetPoint("BOTTOMLEFT", 9, 4)
    detail:SetTextColor(0.63, 0.68, 0.74)
    detail:SetText(spec.detail)

    local version = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    version:SetPoint("LEFT", 232, 0)
    version:SetTextColor(0.76, 0.79, 0.84)

    local status = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    status:SetPoint("LEFT", 350, 0)

    local button
    if spec.command then
        button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        button:SetPoint("RIGHT", -8, 0)
        button:SetSize(80, 23)
        button:SetText("打开设置")
        button:SetScript("OnClick", function()
            local _, loaded = C_AddOns.IsAddOnLoaded(spec.name)
            local handler = SlashCmdList[spec.command]
            if not loaded or type(handler) ~= "function" then return end
            if spec.name ~= "TinyPerf" or not TinyUI.HasPage("tinyperf") then TinyUI.Close() end
            handler("")
        end)
    end

    return { spec = spec, version = version, status = status, button = button }
end

TinyUI.RegisterPage("overview", "插件总览", function(parent)
    local title = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 18, -14)
    title:SetText("插件总览")

    local intro = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    intro:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -7)
    intro:SetTextColor(0.68, 0.73, 0.79)
    intro:SetText("查看当前角色的插件状态，打开已加载插件的设置。")

    local toolsLabel = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    toolsLabel:SetPoint("TOPLEFT", 27, -69)
    toolsLabel:SetText("界面与工具")

    local versionLabel = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    versionLabel:SetPoint("TOPLEFT", 250, -69)
    versionLabel:SetText("版本")

    local statusLabel = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    statusLabel:SetPoint("TOPLEFT", 368, -69)
    statusLabel:SetText("加载状态")

    local rows = {}
    for index, spec in ipairs(addons) do
        rows[#rows + 1] = makeRow(parent, spec, -91 - (index - 1) * 39)
    end

    local localeLabel = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    localeLabel:SetPoint("TOPLEFT", 27, -380)
    localeLabel:SetText("简体中文补丁")

    for index, spec in ipairs(companions) do
        rows[#rows + 1] = makeRow(parent, spec, -401 - (index - 1) * 39)
    end

    local localeNote = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    localeNote:SetPoint("TOPLEFT", 27, -487)
    localeNote:SetTextColor(0.68, 0.73, 0.79)
    localeNote:SetText("补丁在简体中文客户端应用。加载状态只反映补丁是否已加载。")

    return function()
        local character = UnitName("player") or "0"
        for _, row in ipairs(rows) do
            local status, version = getAddonStatus(row.spec.name, character)
            row.version:SetText(version)
            row.status:SetText(status.label)
            row.status:SetTextColor(status.r, status.g, status.b)
            if row.button then
                row.button:SetEnabled(status == statuses.loaded and type(SlashCmdList[row.spec.command]) == "function")
            end
        end
    end
end)
