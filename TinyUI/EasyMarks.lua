if type(SlashCmdList.EASYMARKSFOREVER) ~= "function" then return end

local bindings = {
    { "EasyMarksForeverToggle", "目标标记轮盘" },
    { "EasyMarksForeverMouseover", "选中鼠标指向的单位并打开轮盘" },
    { "EasyMarksForeverWorldToggle", "世界标记轮盘" },
}

TinyUI.RegisterPage("easymarks", "标记轮盘", function(parent)
    local function label(text, x, y, font)
        local line = parent:CreateFontString(nil, "ARTWORK", font or "GameFontHighlight")
        line:SetPoint("TOPLEFT", x, y)
        line:SetText(text)
        return line
    end

    local function button(text, x, y, width, click)
        local control = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
        control:SetSize(width, 25)
        control:SetPoint("TOPLEFT", x, y)
        control:SetText(text)
        control:SetScript("OnClick", click)
        return control
    end

    label("EasyMarks Forever · 标记轮盘", 18, -14, "GameFontNormalLarge")
    local state = label("", 18, -44, "GameFontHighlightSmall")
    local enabled = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    enabled:SetSize(26, 26)
    enabled:SetPoint("TOPLEFT", 18, -70)
    label("启用标记轮盘", 49, -76)

    local refresh
    local function run(command)
        SlashCmdList.EASYMARKSFOREVER(command)
        refresh()
    end
    enabled:SetScript("OnClick", function(self) run(self:GetChecked() and "on" or "off") end)

    local function numberField(title, command, range, y)
        label(title, 22, y - 6)
        local input = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
        input:SetSize(68, 24)
        input:SetPoint("TOPLEFT", 136, y)
        input:SetAutoFocus(false)
        input:HookScript("OnTextChanged", function(self, userInput)
            if userInput then self.edited = true end
        end)
        local function apply()
            input:ClearFocus()
            input.edited = nil
            run(command .. " " .. input:GetText())
        end
        input:SetScript("OnEnterPressed", apply)
        input:SetScript("OnEscapePressed", function()
            input:ClearFocus()
            input.edited = nil
            refresh()
        end)
        local applyButton = button("应用", 217, y, 62, apply)
        label(range, 291, y - 6, "GameFontHighlightSmall")
        return input, applyButton
    end
    local scale, applyScale = numberField("轮盘缩放", "scale", "0.6 至 1.8 倍", -115)
    local speed, applySpeed = numberField("双击间隔上限", "speed", "0.15 至 0.8 秒", -154)

    label("快捷键", 18, -223, "GameFontNormal")
    local keys = {}
    for i, entry in ipairs(bindings) do
        local y = -251 - (i - 1) * 26
        label(entry[2], 22, y)
        keys[i] = label("", 312, y)
    end
    local keySettings = button("打开快捷键设置", 22, -338, 126, function()
        TinyUI.Close()
        Settings.OpenToCategory(Settings.KEYBINDINGS_CATEGORY_ID, BINDING_HEADER_EASYMARKSFOREVER)
    end)

    local help = label("脱战后双击目标可打开目标标记轮盘。按住 Ctrl 双击地面可打开世界标记轮盘。战斗中可用快捷键打开轮盘，目标标记作用于当前选中的目标。", 22, -395, "GameFontHighlightSmall")
    help:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -24, -395)
    help:SetJustifyH("LEFT")
    help:SetWordWrap(true)
    button("查看状态", 22, -459, 100, function() run("status") end)
    local reset = button("恢复默认", 134, -459, 100, function()
        scale.edited, speed.edited = nil, nil
        run("reset")
    end)

    refresh = function()
        local db = EasyMarksForeverDB
        local ready = type(db) == "table" and EasyMarksForeverWorldToggle ~= nil
        local combat = InCombatLockdown()
        local editable = ready and not combat
        if combat then state:SetText("战斗中可查看设置。脱战后可修改。")
        elseif not ready then state:SetText("插件尚未就绪，可点击「查看状态」检查加载情况。")
        else state:SetText("数值输入后按回车或点击「应用」。") end
        enabled:SetChecked(ready and db.enabled)
        enabled:SetEnabled(editable)
        if not scale.edited then scale:SetText(ready and tostring(db.scale) or "") end
        if not speed.edited then speed:SetText(ready and tostring(db.interval) or "") end
        for _, control in ipairs({ scale, speed, applyScale, applySpeed, reset }) do control:SetEnabled(editable) end
        keySettings:SetEnabled(not combat and Settings and Settings.OpenToCategory and Settings.KEYBINDINGS_CATEGORY_ID ~= nil)
    end
    local function refreshBindings()
        for i, entry in ipairs(bindings) do
            local first, second = GetBindingKey("CLICK " .. entry[1] .. ":LeftButton")
            local text = first and GetBindingText(first, "KEY_") or "未绑定"
            if second then text = text .. " / " .. GetBindingText(second, "KEY_") end
            keys[i]:SetText(text)
        end
    end
    parent:RegisterEvent("PLAYER_REGEN_DISABLED")
    parent:RegisterEvent("PLAYER_REGEN_ENABLED")
    parent:RegisterEvent("UPDATE_BINDINGS")
    parent:SetScript("OnEvent", function(_, event)
        if not parent:IsVisible() then return end
        if event == "UPDATE_BINDINGS" then refreshBindings() else refresh() end
    end)
    parent:HookScript("OnHide", function() scale.edited, speed.edited = nil, nil end)
    return function()
        refresh()
        refreshBindings()
    end
end)
