local _, private = ...
local buttons = private.MinimapButtons
local ROW_HEIGHT, ROW_GAP = 59, 5
local VIEW_HEIGHT, WIDTH = 443, 656

local function matches(entry, query)
    if query == "" then return true end
    local text = table.concat({entry.title, entry.detail, entry.name or "", entry.broker or ""}, " "):lower()
    for word in query:gmatch("%S+") do
        if not text:find(word, 1, true) then return false end
    end
    return true
end

local function makeRow(list, entry, changed)
    local ui = TinyUI.UI
    local row = ui.Panel(list, 0, 0, WIDTH, ROW_HEIGHT)
    local icon = ui.Icon(row, entry.icon, 23)
    icon:SetPoint("LEFT", 14, 0)
    icon:SetVertexColor(0.44, 0.80, 0.78)
    row.title = ui.Label(row, "", 49, 10, 282)
    row.detail = ui.Label(row, "", 49, 34, 305, "muted")
    row.title:SetWordWrap(false)
    row.detail:SetWordWrap(false)
    row.status = ui.Label(row, "", 431, 22, 100, "muted")
    row.check = ui.Check(row, "", 399, 16, function(self)
        changed(row.entry, not not self:GetChecked())
    end)
    row.check:SetHitRectInsets(0, -68, 0, 0)
    row.open = ui.Button(row, "", 532, 15, 110, function() buttons.Open(row.entry) end)
    return row
end

local function arrange(row, entry, shown, reason, index)
    row.entry = entry
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 0, -(index - 1) * (ROW_HEIGHT + ROW_GAP))
    row.title:SetText(entry.title)
    row.detail:SetText(entry.detail)
    local canOpen = buttons.CanOpen(entry)
    row.check:SetShown(not reason)
    row.check:SetEnabled(not reason)
    row.check:SetChecked(shown == true)
    if shown == nil then
        row.status:SetText(reason)
        row.status:SetTextColor(0.80, 0.71, 0.57)
    else
        row.status:SetText(shown and "已显示" or "已隐藏")
        if shown then row.status:SetTextColor(0.46, 0.87, 0.78)
        else row.status:SetTextColor(0.63, 0.72, 0.79) end
    end
    local native = reason or not entry.name
    row.open:SetText(entry.open and "插件总览" or (native and "原插件设置" or "打开面板"))
    row.open:SetShown(not not (entry.name or canOpen))
    row.open:SetAvailable(canOpen, reason or "未提供设置入口")
    if not entry.name and not canOpen and reason then row.detail:SetText("由原插件管理 · " .. entry.broker) end
    row:Show()
end

TinyUI.RegisterPage("minimap", "小地图按钮", function(parent)
    local ui = TinyUI.UI
    local summary = ui.Header(parent, "小地图按钮", "沿用各插件配置", "")
    local search = CreateFrame("EditBox", nil, parent, "SearchBoxTemplate")
    search:SetPoint("TOPLEFT", 371, -78)
    search:SetSize(321, 24)
    search:SetAutoFocus(false)
    if search.Instructions then search.Instructions:SetText("搜索名称、功能或命令") end

    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -119)
    scroll:SetSize(WIDTH, VIEW_HEIGHT)
    local list = CreateFrame("Frame", nil, scroll)
    list:SetSize(WIDTH, VIEW_HEIGHT)
    scroll:SetScrollChild(list)
    local empty = ui.Label(list, "没有匹配的按钮，请更换筛选条件或搜索词。", 20, 40, WIDTH - 40, "muted")
    local hint = ui.Label(parent, "", 12, 581, 680, "muted")
    local rows, items, filter = {}, {}, 1
    local refresh

    local function changed(entry, desired)
        local applied = buttons.SetShown(entry, desired)
        refresh()
        if not applied then
            hint:SetText("未能更改「" .. entry.title .. "」，请检查原插件设置。")
        end
    end

    local function layout(fromTop)
        local query = (search:GetText() or ""):lower()
        local count = 0
        for _, item in ipairs(items) do
            local entry = item.entry
            local key = entry.name and "addon:" .. entry.name or "broker:" .. entry.broker
            local row = rows[key]
            if (filter == 1 or item.shown == (filter == 2)) and matches(entry, query) then
                count = count + 1
                if not row then
                    row = makeRow(list, entry, changed)
                    rows[key] = row
                end
                arrange(row, entry, item.shown, item.reason, count)
            elseif row then
                row:Hide()
            end
        end
        empty:SetShown(count == 0)
        local height = math.max(VIEW_HEIGHT, count * (ROW_HEIGHT + ROW_GAP) - ROW_GAP)
        list:SetHeight(height)
        scroll:SetVerticalScroll(fromTop and 0 or math.min(scroll:GetVerticalScroll(), height - VIEW_HEIGHT))
        hint:SetText(("当前列表 %d 项。隐藏图标不会停用插件，输入 /tui 可随时返回。"):format(count))
    end

    -- Only listen while this page is in use. Re-opening always enumerates the
    -- live registry, including icons loaded before TinyUI or while it was closed.
    local watching, pending
    local function queueRefresh()
        if pending or not parent:IsVisible() then return end
        pending = true
        C_Timer.After(0, function()
            pending = nil
            if parent:IsVisible() then refresh() end
        end)
    end
    local function stopWatching()
        if watching then
            watching.UnregisterCallback(parent, "LibDBIcon_IconCreated")
            watching = nil
        end
        parent:UnregisterEvent("ADDON_LOADED")
    end

    refresh = function()
        local icons = buttons.Icons()
        if icons and icons.RegisterCallback and icons.UnregisterCallback and icons ~= watching then
            stopWatching()
            icons.RegisterCallback(parent, "LibDBIcon_IconCreated", queueRefresh)
            watching = icons
        end
        parent:RegisterEvent("ADDON_LOADED")
        for _, row in pairs(rows) do row:Hide() end
        items = {}
        local visible, hidden = 0, 0
        for _, entry in ipairs(buttons.List()) do
            local shown, reason = buttons.State(entry)
            if shown then visible = visible + 1 elseif shown == false then hidden = hidden + 1 end
            items[#items + 1] = {entry = entry, shown = shown, reason = reason}
        end
        summary:SetText(("共 %d 项    ·    已显示 %d    ·    已隐藏 %d    ·    不可用 %d"):format(
            #items, visible, hidden, #items - visible - hidden))
        layout(false)
    end
    parent:SetScript("OnEvent", queueRefresh)
    parent:HookScript("OnHide", stopWatching)
    ui.Button(parent, "刷新列表", 582, 4, 110, function() refresh() end)
    local selectFilter = ui.Tabs(parent, { "全部", "已显示", "已隐藏" }, 12, 74, 332, function(index)
        filter = index
        layout(true)
    end)
    search:HookScript("OnTextChanged", function() layout(true) end)
    selectFilter(1)
    return refresh
end)
