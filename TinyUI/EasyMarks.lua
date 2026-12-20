if type(SlashCmdList.EASYMARKSFOREVER) ~= "function" then return end

local bindings = {
    { "EasyMarksForeverToggle", "打开目标标记轮盘" },
    { "EasyMarksForeverMouseover", "选中鼠标指向的单位并打开轮盘" },
    { "EasyMarksForeverWorldToggle", "打开世界标记轮盘" },
}

local function Ready()
    return type(EasyMarksForeverDB) == "table" and EasyMarksForeverWorldToggle ~= nil
end

TinyUI.RegisterPage("easymarks", "标记轮盘", function(parent)
    local ui = TinyUI.UI
    local state = ui.Header(parent, "标记轮盘", "账号共享", "设置目标标记与世界标记轮盘。")
    local refresh
    local function run(command)
        SlashCmdList.EASYMARKSFOREVER(command)
        refresh()
    end
    local function canEdit()
        return Ready() and not InCombatLockdown()
    end

    local enabled = ui.Check(parent, "启用轮盘", 370, 6, function(self)
        if canEdit() then run(self:GetChecked() and "on" or "off") else refresh() end
    end)
    ui.Button(parent, "查看状态", 482, 5, 98, function() run("status") end)

    local appearance = ui.Panel(parent, 12, 74, 680, 154)
    ui.Label(appearance, "轮盘参数", 14, 12, 290, "section")
    ui.Label(appearance, "回车或移开焦点保存，Esc 取消。", 358, 13, 302, "muted")
    ui.Rule(appearance, 14, 39, 652)
    local function numberField(title, command, range, x)
        ui.Label(appearance, title, x, 54, 300)
        local input = CreateFrame("EditBox", nil, appearance, "InputBoxTemplate")
        input:SetSize(92, 28)
        input:SetPoint("TOPLEFT", x + 5, -79)
        input:SetAutoFocus(false)
        input:HookScript("OnTextChanged", function(self, userInput)
            if userInput then self.edited = true end
        end)
        local function apply()
            if not input.edited then return end
            input.edited = nil
            if canEdit() then run(command .. " " .. input:GetText()) end
        end
        input:SetScript("OnEnterPressed", function()
            apply()
            input:ClearFocus()
        end)
        input:SetScript("OnEditFocusLost", apply)
        input:SetScript("OnHide", apply)
        input:SetScript("OnEscapePressed", function()
            input.edited = nil
            input:ClearFocus()
            refresh()
        end)
        ui.Label(appearance, range, x + 115, 86, 180, "muted")
        return input
    end
    local scale = numberField("轮盘缩放", "scale", "0.6–1.8 倍", 14)
    local speed = numberField("双击间隔上限", "speed", "0.15–0.8 秒", 358)
    local reset = ui.Button(parent, "恢复默认", 594, 5, 98, function()
        if not canEdit() then return end
        scale.edited, speed.edited = nil, nil
        run("reset")
    end)

    local shortcuts = ui.Panel(parent, 12, 240, 680, 184)
    ui.Label(shortcuts, "快捷键", 14, 17, 300, "section")
    local keySettings = ui.Button(shortcuts, "打开快捷键设置", 524, 10, 142, function()
        if InCombatLockdown() or not (Settings and Settings.OpenToCategory
            and Settings.KEYBINDINGS_CATEGORY_ID ~= nil) then return end
        TinyUI.Close()
        Settings.OpenToCategory(Settings.KEYBINDINGS_CATEGORY_ID, BINDING_HEADER_EASYMARKSFOREVER)
    end)
    local keys = {}
    for i, entry in ipairs(bindings) do
        local y = 53 + (i - 1) * 42
        ui.Rule(shortcuts, 14, y - 11, 652)
        ui.Label(shortcuts, entry[2], 14, y, 344)
        keys[i] = ui.Label(shortcuts, "", 374, y, 292, "accent")
        keys[i]:SetJustifyH("RIGHT")
    end

    local help = ui.Panel(parent, 12, 436, 680, 117)
    ui.Label(help, "打开方式", 14, 12, 652, "section")
    ui.Label(help, "脱战", 14, 44, 55, "accent")
    ui.Label(help, "双击目标打开目标轮盘，Ctrl + 双击地面打开世界轮盘。", 79, 44, 587)
    ui.Label(help, "战斗", 14, 78, 55, "accent")
    ui.Label(help, "用快捷键打开轮盘。目标标记作用于当前选中的目标。", 79, 78, 587)

    refresh = function()
        local db = EasyMarksForeverDB
        local ready = Ready()
        local combat = InCombatLockdown()
        local editable = ready and not combat
        local reason = combat and "脱战后可修改。" or "EasyMarks Forever 尚未就绪。"
        if combat then
            state:SetText("战斗中可查看设置，脱战后可修改。")
        elseif not ready then
            state:SetText("插件尚未就绪，可点击「查看状态」检查加载情况。")
        else
            state:SetText("设置目标标记与世界标记轮盘。")
        end
        enabled:SetChecked(ready and db.enabled)
        enabled:SetEnabled(editable)
        if combat then
            scale:ClearFocus()
            speed:ClearFocus()
        end
        if not scale.edited then scale:SetText(ready and tostring(db.scale) or "") end
        if not speed.edited then speed:SetText(ready and tostring(db.interval) or "") end
        scale:SetEnabled(editable)
        speed:SetEnabled(editable)
        reset:SetAvailable(editable, reason)
        local canOpenBindings = not combat and Settings and Settings.OpenToCategory
            and Settings.KEYBINDINGS_CATEGORY_ID ~= nil
        keySettings:SetAvailable(not not canOpenBindings, combat and "脱战后可修改快捷键。"
            or "当前无法打开快捷键设置。")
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
    parent:HookScript("OnHide", function()
        scale:ClearFocus()
        speed:ClearFocus()
    end)
    return function()
        refresh()
        refreshBindings()
    end
end)
