-- Window preferences apply to the hub only. Module settings remain independent.
TinyUI.RegisterPage("general", "通用设置", function(parent)
    local ui, db = TinyUI.UI, TinyUI.WindowSettings()
    ui.Header(parent, "通用设置", "账号共享", "这里只调整设置中心，不会改动游戏界面比例或各插件的位置。")

    local view = ui.Panel(parent, 12, 74, 680, 181)
    ui.Label(view, "窗口大小与位置", 18, 16, nil, "section")
    local actual = ui.Label(view, "", 382, 51, 274, "muted")
    local slider = ui.Slider(view, "界面缩放", 18, 49, 328, 80, 125, 5,
        function(value) return value .. "%" end,
        function(value) db.scale = value end)
    local function resize()
        local applied = TinyUI.FitWindow()
        local requested = db.scale or 100
        actual:SetText(applied < requested and ("受屏幕空间限制，当前为 %d%%。"):format(applied)
            or ("松开滑块后生效，当前为 %d%%。"):format(applied))
    end
    -- A moving track under the pointer makes dragging a scale slider erratic.
    slider:SetScript("OnMouseUp", resize)
    slider:SetScript("OnHide", function() TinyUI.FitWindow() end)
    ui.Rule(view, 18, 103, 644)
    ui.Label(view, "拖动窗口顶部或左上角标志可移动设置中心。", 18, 130, 380, "muted")
    ui.Button(view, "窗口居中", 421, 122, 108, TinyUI.CenterWindow)
    ui.Button(view, "还原比例", 540, 122, 118, function()
        db.scale = 100
        slider:SyncValue(100)
        resize()
    end)

    local start = ui.Panel(parent, 12, 269, 680, 127)
    ui.Label(start, "打开设置中心", 18, 16, nil, "section")
    local home = ui.Check(start, "每次从插件总览开始", 14, 47, function(self)
        db.startOverview = not not self:GetChecked()
    end)
    ui.Label(start, "不勾选时，重新打开会回到本次登录上次查看的页面。各功能的独立命令仍可直达。", 18, 88, 640, "muted")

    local shortcuts = ui.Panel(parent, 12, 410, 680, 180)
    ui.Label(shortcuts, "常用操作", 18, 16, nil, "section")
    ui.Label(shortcuts, "插件入口", 18, 54)
    ui.Label(shortcuts, "在插件总览点星标，将常用项置顶。", 18, 81, 298, "muted")
    ui.Button(shortcuts, "插件总览", 18, 117, 132, function() TinyUI.OpenPage("overview") end)
    ui.Label(shortcuts, "整理小地图", 350, 54)
    ui.Label(shortcuts, "隐藏齿轮后仍可输入 /tui 打开设置。", 350, 81, 302, "muted")
    ui.Button(shortcuts, "小地图按钮", 350, 117, 132, function() TinyUI.OpenPage("minimap") end)

    return function()
        slider:SyncValue(db.scale or 100)
        home:SetChecked(db.startOverview == true)
        resize()
    end
end)
