local _, patch = ...
if GetLocale() ~= "zhCN" then return end

local text = {
    ["Nythera Fonts"] = "Nythera 战斗字体",
    ["Appearance"] = "外观",
    ["Follow NytheraUI theme"] = "跟随 NytheraUI 主题",
    ["Uses the NytheraUI theme live; turn off to pick your own."] = "实时跟随 NytheraUI 的主题。关闭后可自行选择。",
    ["NytheraUI not loaded; using the preset below."] = "当前使用下方的主题预设。",
    ["Theme preset"] = "主题预设",
    ["Dark Arcane"] = "暗黑奥术",
    ["Dark Mode"] = "深色模式",
    ["Void Purple"] = "虚空紫",
    ["Midnight Prism"] = "午夜棱镜",
    ["Glacier Blue"] = "冰川蓝",
    ["Electric Yellow"] = "亮黄",
    ["Crimson Ember"] = "绯红余烬",
    ["Emerald Eclipse"] = "翡翠日蚀",
    ["Custom accent"] = "自定义强调色",
    ["Background opacity"] = "背景不透明度",
    ["Bar opacity"] = "栏不透明度",
    ["Reset"] = "重置",
    ["Reset to defaults"] = "恢复默认设置",
    ["Colour picker unavailable on this client."] = "当前客户端无法打开颜色选择器。",

    ["Combat text font"] = "战斗飘字字体",
    ["Manage the combat text font"] = "使用插件设置战斗飘字字体",
    ["Off: the game (or another UI addon) keeps its own combat text font, size and outline."] =
        "关闭时，由游戏或其他界面插件设置战斗飘字的字体、字号和描边。",
    ["Damage text font"] = "伤害数字字体",
    ["Damage number size"] = "伤害数字大小",
    ["Damage number size: the numbers over enemies. Changes at once (out of combat)."] =
        "调整敌人头顶伤害数字的大小。脱战时立即生效。",
    ["Text size (about you)"] = "自身飘字字号",
    ['Combat text size: the floating text over your own character (heals, dodges, mana gains). Not the numbers over enemies (use Damage number size) and not menus or chat; for UI text use ElvUI > General > Fonts.'] =
        "调整自己角色头顶的治疗、躲闪和法力恢复等飘字。敌人头顶数字请调「伤害数字大小」。",
    ["Outline"] = "描边",
    ["Game default"] = "游戏默认",
    ["Game damage (default)"] = "游戏默认伤害字体",
    ["None"] = "无描边",
    ["Thick outline"] = "粗描边",
    ["Monochrome outline"] = "单色描边",
    ["Override ElvUI / NytheraUI"] = "覆盖 ElvUI / NytheraUI 的字体设置",
    ["ElvUI (General > Fonts > Replace combat font) and NytheraUI set the combat font themselves. By default Nythera Fonts steps aside when either is loaded; tick this to use the font chosen here instead."] =
        "ElvUI 和 NytheraUI 加载后会接管战斗飘字字体。勾选此项可使用在这里选定的字体。",
    ["Not managing the combat font (turned off)."] = "已关闭插件的战斗飘字字体设置。",
    ["Managing the combat font."] = "已启用插件的战斗飘字字体设置。",
    ["Enemy damage: fully quit and relaunch.\nCustom files need NytheraUI_CustomFonts 1.2.2+ enabled."] =
        "更换敌人头顶数字字体后，请完全退出游戏再打开。\n自定义字体需要启用 NytheraUI_CustomFonts 1.2.2 或更新版本。",
    ["Enemy damage numbers change after you fully quit and relaunch the game."] =
        "完全退出并重新打开游戏后，敌人头顶的伤害数字会使用新字体。",
    ["Pick a face, then quit to desktop and relaunch (not /reload). Bundled files preload at startup without the Suite. For your custom files, enable NytheraUI_CustomFonts 1.2.2+. The saved pick is applied as soon as saved variables are ready. A manual Fonts.lua damage override still wins. About-you text updates live. /nfont status shows a short startup status; /nfont custom lists your files."] =
        "选择字体后，请完全退出游戏再打开。内置字体会随插件载入。自定义字体需要启用 NytheraUI_CustomFonts 1.2.2 或更新版本，Fonts.lua 中手动指定的伤害字体优先。自身飘字即时更新。/nfont status 查看状态，/nfont custom 查看自定义字体。",
    ["Reset font"] = "重置字体",

    ["Combat text"] = "战斗飘字",
    ["On targets"] = "目标头顶",
    ["About me"] = "自身飘字",
    ["Damage numbers"] = "伤害数字",
    ["Periodic damage (DoTs)"] = "持续伤害",
    ["Pet melee damage"] = "宠物近战伤害",
    ["Pet spell damage"] = "宠物法术伤害",
    ["Healing numbers"] = "治疗数字",
    ["Directional damage numbers"] = "伤害数字按方向飘动",
    ["Combat text about me"] = "自身战斗飘字",
    ["Dodge, parry, miss"] = "躲闪、招架和未命中",
    ["Resists and blocks"] = "抵抗和格挡",
    ["Auras gained and lost"] = "获得和失去光环",
    ["Entering / leaving combat"] = "进入和离开战斗",
    ["Mana, rage, energy gains"] = "法力、怒气和能量恢复",
    ["Low health / mana"] = "生命值或法力不足",
    ["Reputation"] = "声望",
    ["Honor"] = "荣誉",
    ["Spell alerts (reactives)"] = "技能触发提示",
    ["Names of friendly healers"] = "友方治疗者的名字",
    ["Combo points"] = "连击点",
    ["Effects (stun, root ...)"] = "昏迷、定身等效果",
    ["Others' effects"] = "其他单位的效果",
    ["Skill-up text"] = "技能提升飘字",
    ["Purple floating text when a skill rank increases, or when you gain a skill. Uses the combat text font, size and outline. Does not need the game's combat text to be on."] =
        "技能等级提高或学会新技能时显示紫色飘字，使用这里选定的字体、字号和描边。可以独立于游戏的战斗飘字开启。",
    ["None of these options exist on this client (yet)."] = "当前客户端尚未提供这些选项。",

    ["Motion"] = "飘动效果",
    ["Gravity (fall speed)"] = "重力（下落速度）",
    ["Fade time (seconds)"] = "淡出时间（秒）",
    ["Direction"] = "飘动方向",
    ["Scroll up"] = "向上",
    ["Scroll down"] = "向下",
    ["Arc"] = "弧形",
    ["Damage number size is on the main page, under the font."] = "伤害数字大小在主设置页的字体选择下方。",
    ["These are game settings (CVars). They change only out of combat; in combat they wait until it ends. Options this client lacks are greyed out."] =
        "这些是游戏设置。战斗中的改动会在脱战后应用。灰色选项在当前客户端不可用。",
    ["Reset combat text"] = "重置战斗飘字",
    ["Preview"] = "预览",
    ["Your preview text"] = "预览文字",
    ["Font"] = "字体",

    ["Profiles"] = "配置方案",
    ["Profile"] = "配置方案",
    ["Current profile"] = "当前方案",
    ["New profile"] = "新建方案",
    ["Create"] = "创建",
    ["New characters get their own profile"] = "为新角色创建独立方案",
    ['Off: new characters start on "Default". On: each new character gets a profile named after it.'] =
        "开启后，新角色使用以角色名命名的方案。关闭时使用 Default 方案。",
    ["Manage"] = "管理方案",
    ["Choose..."] = "请选择…",
    ["Copy from"] = "从其他方案复制",
    ["Reset profile"] = "重置当前方案",
    ["Delete profile"] = "删除方案",
    ["Cancel"] = "取消",
    ["Delete"] = "删除",
    ["Profile change queued until combat ends."] = "方案将在脱战后切换。",
    ["Profile names need 1-48 characters."] = "方案名须为 1 至 48 个字符。",
    ["You can't delete the active profile."] = "请切换方案后再删除当前方案。",

    ["Size / outline"] = "字号 / 描边",
    ["Relog to apply the new damage-number font."] = "完全退出并重新打开游戏后应用新的伤害数字字体。",
    ["|cffccccccLeft-click:|r options"] = "|cffcccccc左键|r 打开设置",
    ["|cffccccccRight-click:|r next font"] = "|cffcccccc右键|r 切换到下一个字体",
    ["|cffccccccDrag:|r move around the minimap"] = "|cffcccccc拖动|r 沿小地图移动",
    ["Font reset."] = "字体设置已重置。",
    ["Combat text options reset to the game defaults."] = "战斗飘字已恢复为游戏默认设置。",
    ["Everything in this profile reset."] = "当前方案已恢复默认。",
    ["Options panel unavailable on this client."] = "当前客户端无法打开设置面板。",
    ["Disable NytheraUI_Fonts before using standalone NytheraFonts."] =
        "请先停用 NytheraUI_Fonts，再使用独立版 NytheraFonts。",
}

local groups = { Game = "游戏内置", Custom = "自定义", SharedMedia = "共享字体", Nythera = "插件内置" }
local relog = " CombatTextFont is not on the chosen face yet (see /nfont status). World damage numbers need a full quit-to-desktop after a face change; /reload is not enough."

local function outline(value)
    return text[value] or value
end

function patch.Translate(value)
    if type(value) ~= "string" or (issecretvalue and issecretvalue(value)) then return end
    if text[value] then return text[value] end

    local title, suffix = value:match("^(|c%x+Nythera|r |c%x+)Fonts|r(.*)$")
    if title and (suffix == "" or text[suffix:sub(4)]) then
        return title .. "战斗字体|r" .. (suffix == "" and "" or " - " .. text[suffix:sub(4)])
    end

    local current, count, group = value:match("^(%d+) of (%d+)  %-  (%S+)$")
    if current then return ("%s / %s · %s"):format(current, count, groups[group] or group) end
    local hidden
    current, count, hidden, group = value:match("^(%d+) of (%d+) %((%d+) hidden: missing on this client%)  %-  (%S+)$")
    if current then return ("%s / %s · %s（隐藏 %s 个不可用字体）"):format(current, count, groups[group] or group, hidden) end
    local cvar = value:match("^(%w+) %(or _v2%)\nChanged only out of combat %(queued otherwise%)%. Greyed out if this client lacks it%.$")
    if cvar then return cvar .. "（或 _v2）\n脱战后应用。灰色选项在当前客户端不可用。" end

    local name, size, mode = value:match('^(.-), size (.-), (.-)%. Lines: hit, crit %(x1%.5%), heal%. In the world, size also follows "Damage number size" on the main page%.$')
    if name then
        size = size:gsub("^game ", "游戏默认 ")
        return ("%s · 字号 %s · %s。三行依次为命中、暴击（×1.5）和治疗。游戏中还会应用主设置页的「伤害数字大小」。"):format(
            name, size, outline(mode))
    end
    local character, profile = value:match('^This character %((.-)%) uses "(.-)"%. A profile holds .+%.$')
    if character then return ("角色 %s 正在使用「%s」方案。方案保存字体、字号、描边、覆盖选项、预览文字和飘字设置。"):format(character, profile) end
    local deleted, users = value:match('^Delete profile "(.-)"%?\n(%d+) character%(s%) use it and will go back to Default%.$')
    if deleted then return ("删除方案「%s」？\n使用它的 %s 个角色将切回 Default。"):format(deleted, users) end
    deleted = value:match('^Delete profile "(.-)"%?$')
    if deleted then return ("删除方案「%s」？"):format(deleted) end

    local status, ending = value, ""
    if value:sub(-#relog) == relog then
        status = value:sub(1, -#relog - 1)
        ending = " 敌人头顶数字需要完全退出游戏再打开。可用 /nfont status 查看状态。"
    end
    if text[status] then return text[status] .. ending end
    local owner = status:match("^(%S+) is loaded, so it keeps the combat font %(Override is off%)%.$")
    if owner then return owner .. " 正在设置战斗飘字字体。当前覆盖选项已关闭。" .. ending end
    owner = status:match("^Overriding (%S+) for the combat font%.$")
    if owner then return "已覆盖 " .. owner .. " 的战斗飘字字体设置。" .. ending end

    local display, item = value:match("^(game) / (.+)$")
    if display then return "游戏默认 / " .. outline(item) end
    display, item = value:match("^(%d+) / (.+)$")
    if display and text[item] then return display .. " / " .. text[item] end
end

function patch.TranslateMessage(value)
    local localized = patch.Translate(value)
    if localized then return localized end
    local example = value:match("^Usage: (.+)$")
    if example then return "用法：" .. example end
    local name = value:match("^Font: (.+)$")
    if name then return "字体：" .. (text[name] or name) end
    name = value:match('^No font matching "(.-)"%. /nfont font list$')
    if name then return ("未找到字体「%s」。输入 /nfont font list 查看列表。"):format(name) end
    local name2, target = value:match('^Copied "(.-)" into "(.-)"%.$')
    if name2 then return ("已将「%s」复制到「%s」。"):format(name2, target) end
    name = value:match('^Profile "(.-)" reset to defaults%.$')
    if name then return ("方案「%s」已恢复默认。"):format(name) end
    name = value:match('^Deleted profile "(.-)"%.$')
    if name then return ("已删除方案「%s」。"):format(name) end
    name = value:match('^Created and switched to profile "(.-)"%.$')
    if name then return ("已创建并切换到方案「%s」。"):format(name) end
    name = value:match('^Switched to profile "(.-)"%.$')
    if name then return ("已切换到方案「%s」。"):format(name) end
    local state = value:match("^Minimap button (%a+)%. /nfont minimap to toggle%.$")
    if state then return (state == "hidden" and "已隐藏" or "已显示") .. "小地图按钮。输入 /nfont minimap 切换。" end
    local selected, font, source = value:match("^([* ] )(.-)  |cff8a8f99(%S+)|r$")
    if selected and groups[source] then return selected .. font .. "  |cff8a8f99" .. groups[source] .. "|r" end
end
