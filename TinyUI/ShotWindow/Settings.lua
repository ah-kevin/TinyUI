-- TinyUI's embedded controls for Shot Window. The preview and combat display
-- share the renderer, but the preview never changes the live swing state.
local _, private = ...
local ns = private.ShotWindow
local WIDTH, HEIGHT = 672, 578
local LEFT, RIGHT = 10, 350
local styles = { "blizzard", "tiny", "dark" }
local styleNames = { blizzard = "暴雪原生", tiny = "TinyUI 极简", dark = "深色" }
local function Print(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cff64cfba攻击计时|r  " .. text)
end

local function NextValue(list, current)
    for i, value in ipairs(list) do
        if current == value then return list[i % #list + 1] end
    end
    return list[1]
end

function ns.Command(input)
    local cmd, arg = (input or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    local db = ns.DB()
    if cmd == "" or cmd == "options" or cmd == "config" then
        TinyUI.OpenPage("shotwindow")
        return
    elseif cmd == "on" or cmd == "off" then
        ns.SetEnabled(cmd == "on")
        Print(db.enabled and "已启用。" or "已停用。")
        return
    elseif cmd == "debug" then
        if not db.enabled then Print("本角色已停用。") return end
        Print("计时条外观 · " .. styleNames[db.style])
        if ns.HasShot() then
            Print(("技能 %d，提前 %.2f 秒停步。%s"):format(ns.spellID, ns.Lead(), ns.DisplayReport()))
        else
            Print("本职业仅使用计时条外观。")
        end
        return
    elseif cmd == "style" then
        if arg == "auto" or arg == "automatic" then arg = "blizzard" end
        if arg == "" then arg = NextValue(styles, db.style) end
        if not styleNames[arg] then Print("外观可选 blizzard、tiny、dark。") return end
        db.style = arg
        Print("计时条外观 · " .. styleNames[arg])
    elseif cmd == "help" or not ns.HasShot() then
        Print("/shotwin 打开设置，on 或 off 开关，style 切换外观，debug 查看状态。")
        if ns.HasShot() then
            Print("window 秒数、latency 延迟补偿、flash 高亮、display 样式、lock 锁定、unlock 解锁。")
        end
        return
    elseif cmd == "display" then
        if arg == "" then arg = NextValue(ns.DISPLAYS, db.display) end
        if not ns.DISPLAY_NAMES[arg] then Print("可选样式 · " .. table.concat(ns.DISPLAYS, "、")) return end
        db.display = arg
        Print(ns.DISPLAY_NAMES[arg])
    elseif cmd == "window" then
        local value = tonumber(arg)
        if not value or value < 0 or value > 1 then Print("请输入 0 至 1 秒之间的前摇时间。") return end
        db.window = value
        Print(("射击前摇 %.2f 秒。"):format(value))
    elseif cmd == "latency" or cmd == "flash" or cmd == "flipart" then
        local key = cmd == "flipart" and "artFlip" or cmd
        local labels = { artFlip = "圆形材质翻转", latency = "延迟补偿", flash = "停步区高亮" }
        db[key] = not db[key]
        Print(labels[key] .. (db[key] and "已开启。" or "已关闭。"))
    elseif cmd == "lock" or cmd == "unlock" then
        db.dispLocked = cmd == "lock"
        Print(db.dispLocked and "已锁定位置。" or "已解锁，可拖动独立计时条。")
    else
        Print("输入 /shotwin help 查看命令。")
        return
    end
    ns.ApplySettings()
end

local function Label(parent, text, x, y, font, width)
    local line = parent:CreateFontString(nil, "ARTWORK", font or "GameFontHighlight")
    line:SetPoint("TOPLEFT", x, -y)
    line:SetJustifyH("LEFT")
    if width then line:SetWidth(width) end
    line:SetText(text)
    return line
end

local function Fill(parent, layer, r, g, b, a)
    local region = parent:CreateTexture(nil, layer)
    region:SetAllPoints()
    region:SetColorTexture(r, g, b, a)
    return region
end

local function Button(parent, text, x, y, width, click)
    local button = CreateFrame("Button", nil, parent)
    button:SetPoint("TOPLEFT", x, -y)
    button:SetSize(width, 27)
    local bg = Fill(button, "BACKGROUND", 0.10, 0.16, 0.18, 1)
    Fill(button, "HIGHLIGHT", 0.22, 0.48, 0.50, 0.35)
    local title = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("CENTER")
    button:SetFontString(title)
    button:SetText(text)
    button:SetScript("OnClick", click)
    function button:Select(active)
        if active then
            bg:SetColorTexture(0.10, 0.32, 0.32, 1)
            title:SetTextColor(0.86, 1, 0.96)
        else
            bg:SetColorTexture(0.10, 0.16, 0.18, 1)
            title:SetTextColor(0.72, 0.81, 0.84)
        end
    end
    return button
end

local function Build(parent)
    local db = ns.DB()
    local page = CreateFrame("Frame", nil, parent)
    page:SetSize(WIDTH, HEIGHT)
    page:SetPoint("TOP", 0, -6)
    local function fit()
        local width, height = parent:GetWidth(), parent:GetHeight()
        if width > 0 and height > 8 then page:SetScale(math.min(1, width / WIDTH, (height - 8) / HEIGHT)) end
    end
    fit()
    parent:SetScript("OnSizeChanged", fit)
    Label(page, "攻击计时", 10, 9, "GameFontNormalLarge")
    if ns.conflict or not db then
        Label(page, "检测到独立版 Shot Window，内置计时已暂停。停用独立版并重载界面后即可使用。", 10, 48, nil, 640)
        return
    end

    local controls, updating = {}, false
    local function bind(update) controls[#controls + 1] = update end
    local function set(key, value)
        if updating or db[key] == value then return end
        db[key] = value
        ns.ApplySettings()
    end
    local function check(panel, key, text, x, y, available)
        local box = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        box:SetPoint("TOPLEFT", x - 4, -y)
        box:SetSize(26, 26)
        local caption = box:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        caption:SetPoint("LEFT", box, "RIGHT", 1, 0)
        caption:SetText(text)
        box:SetHitRectInsets(0, -caption:GetStringWidth() - 3, 0, 0)
        box:SetScript("OnClick", function(self)
            local enabled = not not self:GetChecked()
            if key == "enabled" then ns.SetEnabled(enabled) else set(key, enabled) end
        end)
        bind(function()
            box:SetChecked(db[key])
            local usable = not available or available()
            box:SetEnabled(usable)
            box:SetAlpha(usable and 1 or 0.45)
        end)
    end
    local function choice(panel, key, value, name, x, y, width)
        local button = Button(panel, name, x, y, width, function()
            set(key, value)
            if key == "soundKit" then ns.PlayKit(value) end
        end)
        bind(function() button:Select(db[key] == value) end)
    end
    local function slider(panel, key, title, x, y, min, max, step, suffix, factor)
        factor = factor or 1
        Label(panel, title, x, y)
        local value = Label(panel, "", x + 201, y, "GameFontHighlightSmall", 96)
        value:SetJustifyH("RIGHT")
        value:SetTextColor(0.56, 0.91, 0.82)
        local bar = CreateFrame("Slider", nil, panel)
        bar:SetPoint("TOPLEFT", x, -y - 18)
        bar:SetSize(298, 18)
        bar:SetOrientation("HORIZONTAL")
        bar:SetMinMaxValues(min, max)
        bar:SetValueStep(step)
        bar:SetObeyStepOnDrag(true)
        local line = bar:CreateTexture(nil, "BACKGROUND")
        line:SetPoint("LEFT")
        line:SetPoint("RIGHT")
        line:SetHeight(4)
        line:SetColorTexture(0.16, 0.27, 0.29, 1)
        local thumb = bar:CreateTexture(nil, "OVERLAY")
        thumb:SetSize(9, 14)
        thumb:SetColorTexture(0.39, 0.81, 0.73, 1)
        bar:SetThumbTexture(thumb)
        bar:SetScript("OnValueChanged", function(_, v)
            local n = min + math.floor((v - min) / step + 0.5) * step
            set(key, n / factor)
        end)
        bind(function()
            local n = math.floor(db[key] * factor + 0.5)
            value:SetText(n .. suffix)
            bar:SetValue(n)
        end)
    end
    local function color(panel, key, label, x, y, available)
        local button = Button(panel, label, x, y, 143, function()
            local picker, before = ColorPickerFrame, db[key]
            if not picker or not picker.SetupColorPickerAndShow then Print("无法打开颜色选择器。") return end
            if picker:IsShown() then picker:Hide() end
            picker:SetupColorPickerAndShow({
                r = before[1], g = before[2], b = before[3], hasOpacity = false,
                swatchFunc = function() set(key, { picker:GetColorRGB() }) end,
                cancelFunc = function() set(key, before) end,
            })
        end)
        local sample = button:CreateTexture(nil, "ARTWORK")
        sample:SetPoint("LEFT", 9, 0)
        sample:SetSize(12, 12)
        bind(function()
            local usable = not available or available()
            sample:SetColorTexture(unpack(db[key]))
            button:SetEnabled(usable)
            button:SetAlpha(usable and 1 or 0.45)
        end)
    end
    local function section(panel, text, x, y)
        Label(panel, text, x, y, "GameFontNormal")
    end
    local function note(panel, text, x, y, width)
        local label = Label(panel, text, x, y, "GameFontHighlightSmall", width or 300)
        label:SetTextColor(0.64, 0.76, 0.79)
        label:SetSpacing(3)
        return label
    end
    local function subgroup(panel, visible)
        local group = CreateFrame("Frame", nil, panel)
        group:SetAllPoints()
        group:Hide()
        bind(function() group:SetShown(not not visible()) end)
        return group
    end

    local skill = ns.spellID == 75 and "自动射击" or (ns.spellID and "魔杖射击" or "计时条外观")
    note(page, skill .. "  ·  按角色保存", 116, 13, 224)
    check(page, "enabled", "启用攻击计时", 393, 4)
    Button(page, "恢复默认", 550, 4, 112, ns.Reset)
    local off = note(page, "当前角色已停用攻击计时，重新启用后会沿用已有设置。", LEFT, 53, 645)
    bind(function() off:SetShown(not db.enabled) end)
    local body = subgroup(page, function() return db.enabled end)
    local function styleOptions(panel, y)
        section(panel, "计时条外观", LEFT, y)
        for i, style in ipairs(styles) do
            choice(panel, "style", style, styleNames[style], LEFT + (i - 1) * 130, y + 25, 120)
        end
        note(panel, "外观应用于系统的主手、副手和远程计时条，以及独立显示。切回暴雪原生可立即还原。", LEFT, y + 64, 648)
    end

    local function refresh()
        updating = true
        for _, update in ipairs(controls) do update() end
        updating = false
    end
    ns.RefreshOptions = refresh
    if not ns.spellID then
        note(body, "停步提醒适用于猎人的自动射击，以及法师、牧师和术士的魔杖射击。当前职业可以调整计时条外观。", LEFT, 52, 646)
        styleOptions(body, 107)
        refresh()
        return refresh
    end

    local hint = note(body, "", LEFT, 39, 652)
    bind(function()
        if db.display == "none" then
            hint:SetText("先在高级选项开启攻击计时，再在编辑模式显示远程计时条。下方为模拟预览。")
        elseif not db.dispLocked and not db.dispOnBar then
            hint:SetText("拖动游戏画面中的独立计时条调整位置，完成后勾选「锁定位置」。")
        else
            hint:SetText(ns.DISPLAY_NOTES[db.display])
        end
    end)
    local preview = CreateFrame("Frame", nil, body)
    preview:SetPoint("TOPLEFT", 8, -62)
    preview:SetSize(656, 132)
    Fill(preview, "BACKGROUND", 0.025, 0.049, 0.058, 1)
    ns.NewPreview(preview, 656, 132)

    local current = "timing"
    local function tab(id, name, index)
        local pane = CreateFrame("Frame", nil, body)
        pane:SetPoint("TOPLEFT", 0, -246)
        pane:SetSize(WIDTH, 330)
        local button = Button(body, name, 8 + (index - 1) * 165, 204, 161, function()
            current = id
            refresh()
        end)
        bind(function()
            button:Select(id == current)
            pane:SetShown(id == current)
        end)
        return pane
    end
    local timing = tab("timing", "射击时机", 1)
    local display = tab("display", "计时样式", 2)
    local alerts = tab("alerts", "战斗提醒", 3)
    local appearance = tab("appearance", "外观与颜色", 4)

    section(timing, "停步时机", LEFT, 0)
    slider(timing, "window", "射击前摇", LEFT, 31, 0, 1000, 10, " 毫秒", 1000)
    check(timing, "latency", "计入世界延迟", LEFT, 74)
    slider(timing, "extraLead", "额外提前量", LEFT, 113, 0, 300, 5, " 毫秒")
    local total = note(timing, "", LEFT, 164)
    local function leadText()
        total:SetText(("射击前 %.2f 秒进入停步区。"):format(ns.Lead()))
    end
    bind(leadText)
    local elapsed = 0
    timing:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed >= 1 then
            elapsed = 0
            leadText()
        end
    end)
    check(timing, "hold", "射击延迟时保持高亮，直到射出", LEFT, 197)
    check(timing, "pulse", "等待时闪动提示", LEFT, 229, function() return db.hold and db.band end)
    note(timing, ns.spellID == 75 and "进入停步区时站定，射出后再移动。若提示偏早，可以逐步调低前摇时间。"
        or "使用魔杖时移动会中断射击。建议在射出后立刻移动，到位后重新开始射击。", LEFT, 274)

    section(timing, "原生计时条", RIGHT, 0)
    check(timing, "band", "显示停步区", RIGHT, 24)
    slider(timing, "idleAlpha", "平时不透明度", RIGHT, 61, 0, 100, 5, "%", 100)
    check(timing, "flash", "进入停步区时加亮", RIGHT, 104, function() return db.band end)
    slider(timing, "activeAlpha", "高亮不透明度", RIGHT, 141, 0, 100, 5, "%", 100)
    check(timing, "line", "显示停步分界线", RIGHT, 186)
    slider(timing, "lineWidth", "分界线宽度", RIGHT, 225, 1, 6, 1, " 像素")
    check(timing, "fillTint", "停步时改变进度条填充色", RIGHT, 273)

    for i, design in ipairs(ns.DISPLAYS) do
        local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
        choice(display, "display", design, ns.DISPLAY_NAMES[design], 8 + col * 165, row * 33, 161)
    end
    note(subgroup(display, function() return db.display == "none" end),
        "当前只在原生远程计时条上显示停步提示。选择上方任一样式即可增加独立显示，调整大小和位置。", LEFT, 120, 644)
    local custom = subgroup(display, function() return db.display ~= "none" end)
    check(custom, "dispLocked", "锁定位置", LEFT, 114, function() return not db.dispOnBar end)
    check(custom, "dispOnBar", "附着到原生条", 160, 114)
    check(custom, "dispAlways", "脱战后仍显示", 342, 114)
    local reset = Button(custom, "重置位置", 530, 114, 132, function() set("dispPos", nil) end)
    bind(function()
        reset:SetEnabled(not db.dispOnBar)
        reset:SetAlpha(db.dispOnBar and 0.45 or 1)
    end)
    local straight = subgroup(custom, function() return not ns.ROUND_DISPLAYS[db.display] end)
    slider(straight, "dispWidth", "长度", LEFT, 164, 80, 600, 10, " 像素")
    slider(straight, "dispHeight", "粗细", RIGHT, 164, 4, 60, 1, " 像素")
    local round = subgroup(custom, function() return ns.ROUND_DISPLAYS[db.display] end)
    slider(round, "dispSize", "直径", LEFT, 164, 60, 400, 5, " 像素")
    slider(round, "dispThick", "线条粗细", RIGHT, 164, 2, 30, 1, " 像素")
    check(round, "dispWords", "显示状态文字", LEFT, 218, function() return db.display ~= "reticle" end)
    check(round, "dispCount", "显示圆环倒计时", RIGHT, 218, function() return db.display == "ring" end)
    slider(subgroup(custom, function() return db.display == "pips" end), "pipCount", "节拍点数量", LEFT, 222, 5, 21, 2, " 个")
    slider(subgroup(custom, function() return db.display == "track" end), "trackSeconds", "预览时长", LEFT, 222, 2, 12, 1, " 秒")
    local scan = subgroup(custom, function() return db.display == "scanner" end)
    choice(scan, "scanMode", "pingpong", "往返扫描", LEFT, 222, 142)
    choice(scan, "scanMode", "wrap", "从左到右", 162, 222, 142)
    note(custom, "取消锁定后可拖动独立显示。附着到原生条时，位置跟随系统计时条。", LEFT, 286, 640)

    section(alerts, "移动与延迟", LEFT, 0)
    check(alerts, "warnMove", "停步区内移动时变色", LEFT, 26)
    check(alerts, "lateText", "显示射击延迟秒数", LEFT, 58)
    check(alerts, "callout", "显示大字提示", LEFT, 90)
    slider(alerts, "calloutSize", "提示字号", LEFT, 130, 14, 60, 2, " 点")
    section(alerts, "屏幕边缘", LEFT, 188)
    check(alerts, "edge", "停步时点亮屏幕边缘", LEFT, 209)
    slider(alerts, "edgeSize", "边缘宽度", LEFT, 248, 20, 300, 10, " 像素")
    section(alerts, "声音", RIGHT, 0)
    check(alerts, "sound", "进入停步区时播放提示音", RIGHT, 26)
    local sounds = subgroup(alerts, function() return db.sound end)
    for i, sound in ipairs(ns.SOUNDS) do
        choice(sounds, "soundKit", i, sound.name, RIGHT + ((i - 1) % 2) * 152, 65 + math.floor((i - 1) / 2) * 34, 143)
    end
    note(sounds, "点击音效名称即可试听。", RIGHT, 140)
    section(alerts, "提示说明", RIGHT, 188)
    note(alerts, "「停步」亮起时站定。若此时仍在移动，会显示「正在移动」。延迟读数表示比预定射击时间晚了多少秒。", RIGHT, 220)

    styleOptions(appearance, 0)
    section(appearance, "停步区与分界线", LEFT, 110)
    color(appearance, "color", "停步区", LEFT, 139)
    color(appearance, "lineColor", "分界线", LEFT + 153, 139)
    color(appearance, "fillColor", "填充色", LEFT, 178)
    slider(appearance, "fillAlpha", "填充不透明度", LEFT, 225, 0, 100, 5, "%", 100)
    section(appearance, "移动与提醒", RIGHT, 110)
    color(appearance, "moveColor", "可移动", RIGHT, 139, function() return not ns.activeStyle or not db.moveAccent end)
    color(appearance, "clipColor", "移动警告", RIGHT + 153, 139)
    check(appearance, "moveAccent", "可移动时使用主题色", RIGHT, 178, function() return ns.activeStyle ~= nil end)
    color(appearance, "edgeColor", "边缘颜色", RIGHT, 219, function() return not db.edgeZoneColor end)
    check(appearance, "edgeZoneColor", "与停步区同色", RIGHT + 156, 219)
    note(appearance, "「恢复默认」仅作用于当前角色，保留独立显示的位置。", LEFT, 295, 645)
    refresh()
    return refresh
end

TinyUI.RegisterPage("shotwindow", "攻击计时", Build)
