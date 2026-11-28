local _, ns = ...
local channels = ns.ChannelBar

TinyUI.RegisterPage("channels", "频道快捷条", function(parent)
    local updating, selectedEntry
    local checks, sliders, swatches = {}, {}, {}

    local function label(text, x, y, font)
        local line = parent:CreateFontString(nil, "ARTWORK", font or "GameFontHighlight")
        line:SetPoint("TOPLEFT", x, y)
        line:SetText(text)
        return line
    end

    local function button(text, x, y, width, click)
        local control = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
        control:SetPoint("TOPLEFT", x, y)
        control:SetSize(width, 26)
        control:SetText(text)
        control:SetScript("OnClick", click)
        return control
    end

    local function checkbox(text, x, y, click)
        local control = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
        control:SetSize(26, 26)
        control:SetPoint("TOPLEFT", x, y)
        local caption = control:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        caption:SetPoint("LEFT", control, "RIGHT", 2, 0)
        caption:SetText(text)
        control:SetHitRectInsets(0, -caption:GetStringWidth() - 2, 0, 0)
        control:SetScript("OnClick", click)
        return control
    end

    local function toggle(key, text, x, y)
        checks[key] = checkbox(text, x, y, function(self)
            channels.db[key] = not not self:GetChecked()
            channels.Apply()
        end)
    end

    local function slider(key, text, x, y, minimum, maximum, step, format)
        label(text, x, y)
        local amount = label("", x + 164, y, "GameFontHighlightSmall")
        local control = CreateFrame("Slider", nil, parent, "OptionsSliderTemplate")
        control:SetPoint("TOPLEFT", x + 4, y - 22)
        control:SetSize(230, 17)
        control:SetMinMaxValues(minimum, maximum)
        control:SetValueStep(step)
        control:SetObeyStepOnDrag(true)
        for _, name in ipairs({"Low", "High", "Text"}) do
            if control[name] then control[name]:SetText("") end
        end
        control:SetScript("OnValueChanged", function(_, value)
            value = math.floor(value / step + 0.5) * step
            amount:SetText(format(value))
            if updating or channels.db[key] == value then return end
            channels.db[key] = value
            channels.Apply()
        end)
        sliders[key] = {control = control, display = amount, format = format}
    end

    local function colorButton(key, text, x, y)
        local control = button(text, x, y, 125, function()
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
        sample:SetPoint("LEFT", 7, 0)
        sample:SetSize(12, 12)
        swatches[key] = sample
        return control
    end

    label("频道快捷条", 20, -16, "GameFontNormalLarge")
    local status = label("", 150, -19, "GameFontHighlightSmall")
    status:SetTextColor(0.90, 0.75, 0.46)
    toggle("enabled", "启用频道快捷条", 16, -46)
    toggle("locked", "锁定位置", 222, -46)
    toggle("vertical", "竖排", 426, -46)
    toggle("onlyAvailable", "仅显示可用频道", 16, -79)
    toggle("keepText", "切换时保留草稿", 222, -79)
    toggle("fade", "鼠标移开时淡出", 426, -79)

    label("文字和背景", 20, -124, "GameFontNormal")
    label("主题", 320, -124)
    local themeButton = button("", 375, -115, 162, function(owner)
        MenuUtil.CreateContextMenu(owner, function(_, menu)
            menu:CreateTitle("主题")
            channels.AddThemeChoices(menu)
        end)
    end)
    local function pixels(v) return ("%d 像素"):format(v) end
    local function percent(v) return ("%d%%"):format(v) end
    slider("size", "按钮高度", 24, -157, 16, 40, 1, pixels)
    slider("scale", "整体缩放", 320, -157, 0.5, 2, 0.05, function(v) return percent(math.floor(v * 100 + 0.5)) end)
    slider("spacing", "按钮间距", 24, -210, 0, 12, 1, pixels)
    slider("backgroundOpacity", "背景不透明度", 320, -210, 0, 100, 1, percent)

    label("字号", 24, -278)
    local fontSize = button("", 75, -269, 151, function(owner)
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
    toggle("chatFont", "使用游戏聊天字体", 306, -269)
    toggle("outline", "文字描边", 478, -269)

    toggle("background", "显示整条背景", 16, -312)
    local backgroundButton = colorButton("backgroundColor", "背景颜色", 158, -312)
    toggle("channelColors", "文字跟随频道色", 306, -312)
    local textButton = colorButton("textColor", "文字颜色", 466, -312)

    label("频道按钮", 20, -369, "GameFontNormal")
    toggle("channelNames", "编号频道默认显示名称", 306, -359)
    local selector = button("选择频道", 20, -401, 247, function(owner)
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
    local visible = checkbox("显示这个按钮", 277, -401, function(self)
        if not selectedEntry then return end
        if self:GetChecked() then channels.db.hidden[selectedEntry.id] = nil
        else channels.db.hidden[selectedEntry.id] = selectedEntry.name end
        channels.Apply()
    end)
    button("显示全部按钮", 466, -401, 125, function()
        wipe(channels.db.hidden)
        channels.Apply()
    end)

    label("按钮文字", 24, -453)
    local edit = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    edit:SetPoint("TOPLEFT", 106, -445)
    edit:SetSize(230, 26)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(12)
    edit:SetScript("OnTextChanged", function(_, userInput)
        if userInput then edit.dirty = true end
    end)
    local function save()
        if not selectedEntry then return end
        local text = edit:GetText():match("^%s*(.-)%s*$")
        -- Button text is plain text, including names containing WoW's markup character.
        channels.db.labels[selectedEntry.id] = text ~= "" and text or nil
        edit.dirty = nil
        edit:ClearFocus()
        channels.Apply()
    end
    edit:SetScript("OnEnterPressed", save)
    edit:SetScript("OnEscapePressed", function()
        edit.dirty = nil
        edit:ClearFocus()
        channels.RefreshSettings()
    end)
    button("保存文字", 357, -445, 103, save)
    button("恢复默认文字", 469, -445, 122, function()
        if not selectedEntry then return end
        channels.db.labels[selectedEntry.id] = nil
        edit.dirty = nil
        edit:ClearFocus()
        channels.Apply()
    end)
    local hint = label("", 24, -489, "GameFontHighlightSmall")
    hint:SetTextColor(0.68, 0.72, 0.76)
    button("恢复默认位置", 20, -533, 138, channels.ResetPosition)

    local function refresh()
        if not parent:IsVisible() or not channels.db then return end
        local db = channels.db
        updating = true
        for key, control in pairs(checks) do control:SetChecked(db[key]) end
        for key, item in pairs(sliders) do
            item.control:SetValue(db[key])
            item.display:SetText(item.format(db[key]))
        end
        for key, sample in pairs(swatches) do sample:SetColorTexture(unpack(db[key])) end
        themeButton:SetText(ns.ChannelBarThemes.names[db.theme])
        fontSize:SetText(db.fontSize == 0 and "随按钮高度" or pixels(db.fontSize))
        backgroundButton:SetEnabled(db.background)
        textButton:SetEnabled(not db.channelColors)
        status:SetText(channels.legacyActive and "请停用独立 QuickChannels 并重载，以启用内置频道条。" or "")

        local all = channels.GetEntries()
        selectedEntry = all[1]
        for _, entry in ipairs(all) do
            if entry.id == channels.selected then selectedEntry = entry; break end
        end
        if selectedEntry then
            local id = selectedEntry.id
            channels.selected = id
            selector:SetText((selectedEntry.number and selectedEntry.number .. ". " or "") .. selectedEntry.name)
            visible:SetChecked(not db.hidden[id])
            if edit.entryID ~= id or not edit.dirty then
                edit.entryID, edit.dirty = id, nil
                edit:SetText(channels.Label(selectedEntry))
                edit:SetCursorPosition(0)
            end
            hint:SetText(selectedEntry.number and "别名跟随频道名称。游戏更换频道号后仍会发到同一频道。"
                or "输入按钮上要显示的文字，按回车保存。")
        end
        updating = false
    end
    channels.RefreshSettings = refresh
    return refresh
end)
