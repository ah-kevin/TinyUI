local _, ns = ...
local channels = ns.ChannelBar

TinyUI.RegisterPage("channels", "频道快捷条", function(parent)
    local ui = TinyUI.UI
    local checks, sliders, swatches = {}, {}, {}

    local function toggle(frame, key, text, x, y)
        checks[key] = ui.Check(frame, text, x, y, function(self)
            channels.db[key] = not not self:GetChecked()
            channels.Apply()
        end)
    end

    local function slider(frame, key, text, x, y, minimum, maximum, step, format)
        sliders[key] = ui.Slider(frame, text, x, y, 310, minimum, maximum, step, format, function(value)
            if channels.db[key] == value then return end
            channels.db[key] = value
            channels.Apply()
        end)
    end

    local function colorButton(frame, key, text, x, y)
        local control = ui.Button(frame, text, x, y, 132, function()
            local original = channels.db[key]
            ColorPickerFrame:SetupColorPickerAndShow({
                r = original[1], g = original[2], b = original[3], hasOpacity = false,
                swatchFunc = function()
                    channels.db[key] = {ColorPickerFrame:GetColorRGB()}
                    channels.Apply()
                end,
                cancelFunc = function()
                    channels.db[key] = original
                    channels.Apply()
                end,
            })
        end)
        local sample = control:CreateTexture(nil, "OVERLAY")
        sample:SetPoint("LEFT", 9, 0)
        sample:SetSize(12, 12)
        swatches[key] = sample
        return control
    end

    local description = ui.Header(parent, "频道快捷条", "账号共享", "切换聊天频道，设置即时应用到游戏中的频道条。")
    toggle(parent, "enabled", "启用频道快捷条", 540, 6)

    local behavior = ui.Panel(parent, 12, 74, 680, 112)
    ui.Label(behavior, "布局与切换", 14, 12, nil, "section")
    ui.Button(behavior, "恢复默认位置", 520, 7, 146, channels.ResetPosition)
    ui.Rule(behavior, 14, 40, 652)
    toggle(behavior, "locked", "锁定位置", 14, 47)
    toggle(behavior, "vertical", "竖排", 236, 47)
    toggle(behavior, "fade", "鼠标移开时淡出", 458, 47)
    toggle(behavior, "onlyAvailable", "仅显示可用频道", 14, 77)
    toggle(behavior, "keepText", "切换时保留草稿", 236, 77)

    local appearance = ui.Panel(parent, 12, 198, 680, 218)
    ui.Label(appearance, "外观", 14, 12, nil, "section")
    ui.Label(appearance, "主题", 466, 13, 50, "muted")
    local themeButton = ui.Button(appearance, "", 520, 7, 146, function(owner)
        MenuUtil.CreateContextMenu(owner, function(_, menu)
            menu:CreateTitle("主题")
            channels.AddThemeChoices(menu)
        end)
    end)
    ui.Rule(appearance, 14, 40, 652)
    local function pixels(v) return ("%d 像素"):format(v) end
    local function percent(v) return ("%d%%"):format(v) end
    slider(appearance, "size", "按钮高度", 14, 50, 16, 40, 1, pixels)
    slider(appearance, "scale", "整体缩放", 356, 50, 0.5, 2, 0.05, function(v)
        return percent(math.floor(v * 100 + 0.5))
    end)
    slider(appearance, "spacing", "按钮间距", 14, 100, 0, 12, 1, pixels)
    slider(appearance, "backgroundOpacity", "背景不透明度", 356, 100, 0, 100, 1, percent)

    ui.Label(appearance, "字号", 14, 158)
    local fontSize = ui.Button(appearance, "", 65, 151, 146, function(owner)
        MenuUtil.CreateContextMenu(owner, function(_, menu)
            menu:CreateTitle("按钮字号")
            local function add(value, title)
                menu:CreateRadio(title, function() return channels.db.fontSize == value end, function()
                    channels.db.fontSize = value
                    channels.Apply()
                end)
            end
            add(0, "随按钮高度")
            for size = 8, 24 do add(size, pixels(size)) end
            for size = 26, 32, 2 do add(size, pixels(size)) end
        end)
    end)
    toggle(appearance, "chatFont", "使用游戏聊天字体", 356, 152)
    toggle(appearance, "outline", "文字描边", 534, 152)
    toggle(appearance, "background", "显示整条背景", 14, 184)
    local backgroundButton = colorButton(appearance, "backgroundColor", "背景颜色", 178, 183)
    toggle(appearance, "channelColors", "文字跟随频道色", 356, 184)
    local textButton = colorButton(appearance, "textColor", "文字颜色", 534, 183)

    local buttons = ui.Panel(parent, 12, 428, 680, 154)
    ui.Label(buttons, "频道按钮", 14, 12, nil, "section")
    toggle(buttons, "channelNames", "编号频道默认显示名称", 356, 8)
    ui.Rule(buttons, 14, 40, 652)

    local selectedEntry
    local selector = ui.Button(buttons, "选择频道", 14, 48, 246, function(owner)
        MenuUtil.CreateContextMenu(owner, function(_, menu)
            menu:CreateTitle("选择要设置的频道")
            for _, entry in ipairs(channels.GetEntries()) do
                local id = entry.id
                local name = (entry.number and entry.number .. ". " or "") .. entry.name
                menu:CreateRadio(name, function() return channels.selected == id end, function()
                    channels.selected = id
                    channels.RefreshSettings()
                end)
            end
        end)
    end)
    selector:GetFontString():SetWidth(226)
    local visible = ui.Check(buttons, "显示这个按钮", 356, 49, function(self)
        if not selectedEntry then return end
        if self:GetChecked() then channels.db.hidden[selectedEntry.id] = nil
        else channels.db.hidden[selectedEntry.id] = selectedEntry.name end
        channels.Apply()
    end)
    ui.Button(buttons, "显示全部按钮", 534, 48, 132, function()
        wipe(channels.db.hidden)
        channels.Apply()
    end)

    ui.Label(buttons, "按钮文字", 14, 91)
    local edit = CreateFrame("EditBox", nil, buttons, "InputBoxTemplate")
    edit:SetPoint("TOPLEFT", 100, -84)
    edit:SetSize(242, 28)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(12)
    edit:SetScript("OnTextChanged", function(_, userInput)
        if userInput then edit.dirty = true end
    end)

    local function commit()
        if not edit.dirty or not edit.entryID then return false end
        edit.dirty = nil
        local text = edit:GetText():match("^%s*(.-)%s*$")
        -- Button text is plain text, including WoW's markup character.
        local label = text ~= "" and text or nil
        if channels.db.labels[edit.entryID] == label then return false end
        channels.db.labels[edit.entryID] = label
        return true
    end
    local function save()
        if not edit.dirty then return end
        if commit() then channels.Apply() else channels.RefreshSettings() end
    end
    local function finish()
        save()
        edit:ClearFocus()
    end
    edit:SetScript("OnEnterPressed", finish)
    edit:SetScript("OnEscapePressed", function()
        edit.dirty = nil
        edit:ClearFocus()
        channels.RefreshSettings()
    end)
    edit:SetScript("OnEditFocusLost", save)
    edit:SetScript("OnHide", save)
    local saveButton = ui.Button(buttons, "保存文字", 356, 84, 104, finish)
    local resetButton = ui.Button(buttons, "恢复默认文字", 534, 84, 132, function()
        if not selectedEntry then return end
        channels.db.labels[selectedEntry.id] = nil
        edit.dirty = nil
        edit:ClearFocus()
        channels.Apply()
    end)
    local hint = ui.Label(buttons, "", 14, 125, 652, "muted")

    local function refresh()
        if not parent:IsVisible() or not channels.db then return end
        local db = channels.db
        for key, control in pairs(checks) do control:SetChecked(db[key]) end
        for key, control in pairs(sliders) do control:SyncValue(db[key]) end
        for key, sample in pairs(swatches) do sample:SetColorTexture(unpack(db[key])) end
        themeButton:SetText(ns.ChannelBarThemes.names[db.theme])
        fontSize:SetText(db.fontSize == 0 and "随按钮高度" or pixels(db.fontSize))
        backgroundButton:SetAvailable(db.background, "开启整条背景后可调整。")
        textButton:SetAvailable(not db.channelColors, "关闭跟随频道色后可调整。")
        description:SetText(channels.legacyActive and "停用独立 QuickChannels 并重载后，即可使用内置频道条。"
            or "切换聊天频道，设置即时应用到游戏中的频道条。")

        local all = channels.GetEntries()
        selectedEntry = all[1]
        for _, entry in ipairs(all) do
            if entry.id == channels.selected then selectedEntry = entry; break end
        end
        local id = selectedEntry and selectedEntry.id
        local changed = edit.entryID ~= id and commit()
        if selectedEntry then
            channels.selected = id
            selector:SetText((selectedEntry.number and selectedEntry.number .. ". " or "") .. selectedEntry.name)
            visible:SetChecked(not db.hidden[id])
            if edit.entryID ~= id or not edit.dirty then
                edit:SetText(channels.Label(selectedEntry))
                edit:SetCursorPosition(0)
            end
            hint:SetText(selectedEntry.number and "别名跟随频道名称，更换频道号也保留。清空文字可恢复默认。"
                or "清空文字可恢复默认，按 Esc 放弃当前修改。")
        else
            selector:SetText("暂无频道")
            visible:SetChecked(false)
            edit:SetText("")
            hint:SetText("")
        end
        edit.entryID = id
        selector:SetAvailable(id ~= nil, "暂无可设置的频道。")
        saveButton:SetEnabled(id ~= nil)
        resetButton:SetEnabled(id ~= nil)
        visible:SetEnabled(id ~= nil)
        edit:SetEnabled(id ~= nil)
        if changed then channels.Apply() end
    end
    channels.RefreshSettings = refresh
    return refresh
end)
