local _, patch = ...
if GetLocale() ~= "zhCN" then return end

local labels = {
    ["Procs"] = "触发技能",
    ["Settings"] = "设置",
    ["ProcDoc Setup"] = "ProcDoc 设置向导",
    ["Open ProcDoc"] = "打开 ProcDoc",
    ["Pulsing proc alerts. All options live in ProcDoc's own window."] = "在 ProcDoc 窗口设置触发提醒。",
    ["Dock to the other side"] = "停靠到另一侧",
    ["Snaps this window to the other edge of the screen. Drag the title bar to put it anywhere; it remembers the spot."] =
        "将窗口停靠到屏幕另一侧。拖动标题栏可移动窗口，位置会保存。",
    ["Preview all"] = "全部预览",
    ["Hide"] = "隐藏",
    ["Hide previews"] = "隐藏预览",
    ["Unlock"] = "解锁",
    ["Lock"] = "锁定",
    ["Unlock alerts"] = "解锁提醒",
    ["Shows every enabled alert so you can drag them into place. Right-click an alert to edit it."] =
        "显示所有已启用的提醒，以便拖动位置。右键点击提醒可编辑。",
    ["|cffffd100ProcDoc|r  Drag to move  ·  Shift + wheel to resize  ·  Right-click to edit"] =
        "|cffffd100ProcDoc|r  拖动移动 · Shift + 滚轮缩放 · 右键编辑",
    ["|cffffd100Left-click|r  Open / close options"] = "|cffffd100左键|r  打开或关闭设置",
    ["|cffffd100Right-click|r  Done arranging alerts"] = "|cffffd100右键|r  结束布置",
    ["|cffffd100Right-click|r  Arrange alerts on screen"] = "|cffffd100右键|r  布置提醒",
    ["|cffffd100Drag|r  Move this button"] = "|cffffd100拖动|r  移动按钮",

    ["None yet. Auto-detect will add them."] = "暂无触发项。自动识别后会加入此列表。",
    ["Tick a proc to turn it on. Click it to change how it\nalerts: its look, where it shows, its timer and sound."] =
        "勾选可启用。点击可调整外观、位置、计时和声音。",
    ["Track any buff or ability: type its exact name or\nspell ID, or pick a buff you have. On its page, pick\nwhen it alerts: shows up, goes missing, or ready to use."] =
        "输入准确的技能名或法术 ID 来追踪，也可从当前增益选择。在详情页设置提醒时机。",
    ["Tick the box to turn it on or off."] = "勾选或取消勾选即可启停。",
    ["Click to edit it: when it alerts, its look, where it shows, its timer and sound."] =
        "点击可调整提醒时机、外观、位置、倒计时和声音。",
    ["Add a proc"] = "添加触发项",
    ["Add"] = "添加",
    ["Pick from my current buffs..."] = "从当前增益中选择…",
    ["< All procs"] = "‹ 触发列表",
    ["Next proc"] = "下一个触发项",
    ["Previous proc"] = "上一个触发项",
    ["Enabled"] = "启用",
    ["Preview"] = "预览",
    ["Shows this alert on screen for 8 seconds."] = "在屏幕上预览此提醒 8 秒。",
    ["Alert"] = "提醒",
    ["Look"] = "外观",
    ["Place"] = "位置",
    ["Timer"] = "计时",
    ["Stacks"] = "层数",
    ["Alert me when"] = "提醒时机",
    ["It's ready to use (a reaction ability)"] = "反应技能可以使用时",
    ["It shows up (you have the buff)"] = "获得增益时",
    ["It's missing (a reminder to put it back)"] = "缺少增益时",
    ["It's available (ready to use)"] = "技能可用时",
    ["It's on cooldown (counts down until it's back)"] = "技能冷却时显示剩余时间",
    ["Show for (seconds; 0 = until you use it)"] = "显示时长（秒，0 表示持续到使用）",
    ["until used"] = "直到使用",
    ["Only in combat"] = "仅在战斗中",
    ["Only out of combat"] = "仅在脱战时",
    ["Also in other stances"] = "在其他姿态下也提醒",
    ["Sound"] = "声音",
    ["No sound"] = "无声",
    ["ProcDoc chime"] = "ProcDoc 提示音",
    ["ProcDoc chime 2"] = "ProcDoc 提示音 2",
    ["Raid warning"] = "团队警报",
    ["Ready check"] = "就位确认",
    ["Alarm clock"] = "闹钟",
    ["Map ping"] = "地图标记音",
    ["Play sound"] = "试听",
    ["This proc"] = "当前触发项",
    ["Reset to default"] = "恢复默认",
    ["Reset this proc"] = "重置当前触发项",
    ["Puts every setting for this proc back to ProcDoc's default."] = "将该触发项的设置恢复为 ProcDoc 默认值。",
    ["Remove from list"] = "从列表移除",
    ["For procs you added or that were auto-detected."] = "适用于手动添加或自动识别的触发项。",

    ["Image"] = "图像",
    ["Change image"] = "更换图像",
    ["Change image..."] = "更换图像…",
    ["Click to pick another image for this alert."] = "点击为此提醒选用其他图像。",
    ["Or click the picture at the top. Hover one in the\npicker to try it on the alert."] = "也可点击顶部图像。指向选项可预览效果。",
    ["Size and opacity"] = "大小和不透明度",
    ["Size: 1.00x = real image size (or Shift + wheel)"] = "大小（1.00 倍为原尺寸，也可用 Shift + 滚轮）",
    ["Opacity"] = "不透明度",
    ["Turn and flip"] = "旋转与翻转",
    ["Mirror image"] = "镜像翻转",
    ["Rotation"] = "旋转",
    ["Auto (face outward)"] = "自动朝外",
    ["90° clockwise"] = "顺时针 90°",
    ["90° counter-clockwise"] = "逆时针 90°",
    ["On screen"] = "屏幕位置",
    ["Snap to"] = "贴靠位置",
    ["Top"] = "上方",
    ["Bottom"] = "下方",
    ["Left"] = "左侧",
    ["Right"] = "右侧",
    ["Sides"] = "两侧",
    ["Both sides (mirrored left + right)"] = "两侧显示（左右镜像）",
    ["Show all to arrange"] = "布置所有提醒",
    ["Done arranging"] = "完成布置",
    ["Done arranging alerts"] = "结束布置",
    ["Show all alerts"] = "显示所有提醒",
    ["Reset position"] = "重置位置",
    ["Time left"] = "剩余时间",
    ["Show time left as"] = "剩余时间显示方式",
    ["Use global setting"] = "使用全局设置",
    ["The number counting down"] = "倒计时数字",
    ["The alert fading with a sweeping line"] = "渐隐扫线",
    ["The number and the sweeping line"] = "倒计时数字和渐隐扫线",
    ["Neither"] = "均不显示",
    ["Text size"] = "字号",
    ["Color"] = "颜色",
    ["On one side only (for pairs)"] = "两侧显示时只在一侧显示数字",
    ["Reset countdown"] = "重置倒计时",
    ["For buffs that stack. Dots show how many stacks you\nhave; drag them on screen, Shift + wheel to resize."] =
        "圆点显示增益层数。拖动可移动，Shift + 滚轮可缩放。",
    ["Show stack dots"] = "显示层数圆点",
    ["Dot size"] = "圆点大小",
    ["Dot color"] = "圆点颜色",
    ["Dot shape"] = "圆点形状",
    ["Dot layout"] = "圆点排列",
    ["Show the alert at (stacks)"] = "提醒所需层数",
    ["Play the sound at (stacks)"] = "播放声音所需层数",
    ["Number of dots (0 = most stacks seen)"] = "圆点数量（0 表示按观察到的最高层数）",
    ["One side per stack (for pairs)"] = "双侧显示时按层交替",
    ["Dots on one side only (for pairs)"] = "两侧显示时只在一侧显示圆点",
    ["Test stacks"] = "测试层数",
    ["Reset dots"] = "重置层数圆点",

    ["Alerts"] = "提醒",
    ["Timers"] = "计时器",
    ["Setup"] = "常规",
    ["Size and placing"] = "大小与位置",
    ["Scale of every alert"] = "全部提醒缩放",
    ["Centre point: left / right"] = "中心点左右偏移",
    ["Centre point: up / down"] = "中心点上下偏移",
    ["Pulse"] = "脉动效果",
    ["Faintest opacity"] = "最低不透明度",
    ["Brightest opacity"] = "最高不透明度",
    ["Smallest size"] = "最小尺寸",
    ["Largest size"] = "最大尺寸",
    ["Pulse speed"] = "脉动速度",
    ["When a proc starts and ends"] = "触发开始和结束时",
    ["Pop in when a proc starts"] = "触发时弹出",
    ["Pop strength"] = "弹出幅度",
    ["Shrink away when a proc ends"] = "触发结束时缩小消失",
    ["Replay animation"] = "重播动画",
    ["Countdown timers"] = "倒计时",
    ["Show countdown timers"] = "显示倒计时",
    ["Shows the seconds left on each proc. Individual procs can override this."] = "显示每个触发项的剩余秒数。可按触发项单独调整。",
    ["Fade alerts as their time runs out"] = "提醒随剩余时间渐隐",
    ["The fade's line"] = "渐隐扫线方向",
    ["From the top down"] = "从上到下",
    ["From top and bottom to the middle"] = "从两端向中间",
    ["Font"] = "字体",
    ["Outline"] = "描边",
    ["Text size (per proc: Shift + wheel over the number)"] = "字号（指向数字按 Shift + 滚轮可单独调整）",
    ["Color when time is running out"] = "即将结束时的颜色",
    ["Running out below (seconds)"] = "即将结束阈值（秒）",
    ["Show tenths of a second when running out"] = "即将结束时显示十分之一秒",
    ["Mute all proc sounds"] = "关闭所有触发声音",
    ["Default sound"] = "默认声音",
    ["Volume follows this game sound channel"] = "音量跟随此游戏声音频道",
    ["Getting started"] = "快速入门",
    ["Run the setup wizard"] = "运行设置向导",
    ["Setup wizard"] = "设置向导",
    ["Detection"] = "触发检测",
    ["Auto-detect other procs"] = "自动识别其他触发效果",
    ["Also alerts on any proc the game flags with its built-in spell overlay, even if ProcDoc doesn't know it yet. New ones are added to the Procs list so you can customise them."] =
        "识别使用游戏原生触发特效的技能，并加入触发列表供自定义。",
    ["Hide Blizzard's own proc overlay"] = "隐藏暴雪原生触发特效",
    ["Turns off the game's built-in proc art so only ProcDoc's alerts show."] = "开启后屏幕上使用 ProcDoc 的触发提醒。",
    ["Blizzard's Cooldown Manager"] = "暴雪冷却管理器",
    ["It can see your buffs in combat, so ProcDoc catches procs\nmid-fight through it. ProcDoc keeps it on and adds\nyour ticked procs to it at each /reload or logout."] =
        "通过冷却管理器检测战斗中的触发项。重载或退出角色时，ProcDoc 会把已勾选的触发项加入其中。",
    ["Hide its icons"] = "隐藏冷却管理器图标",
    ["Keep them on screen"] = "保留屏幕上的图标",
    ["Window & minimap"] = "窗口与小地图",
    ["Show minimap button"] = "显示小地图按钮",
    ["Left-click it for these options, right-click to arrange alerts, drag it around the minimap. Also: /procdoc minimap"] =
        "左键打开设置，右键布置提醒，拖动可移动按钮。也可用 /procdoc minimap。",
    ["Window scale"] = "窗口缩放",
    ["Drag the title bar to move this window; it remembers\nwhere you leave it. The dock button snaps it to an\nedge. Scale applies when you release the slider."] =
        "拖动标题栏可移动并保存窗口位置。停靠按钮将窗口贴到屏幕边缘。松开滑块后应用缩放。",
    ["Reset all settings"] = "重置全部设置",
    ["Click to confirm"] = "再点一次确认",

    ["< Back"] = "‹ 返回",
    ["Back"] = "返回",
    ["Next"] = "下一步",
    ["Finish"] = "完成",
    ["Use"] = "使用",
    ["Spell icon"] = "法术图标",
    ["Spell icon (recommended)"] = "法术图标（推荐）",
    ["Detected from Blizzard's proc overlay"] = "从暴雪的触发特效自动识别",
    ["Your own buff proc"] = "自定义增益提醒",
    ["Buff proc"] = "增益触发",
    ["Reminder when it's missing"] = "缺少增益时提醒",
    ["Counts down its cooldown"] = "显示剩余冷却",
    ["Lights up when available"] = "可使用时提醒",
    ["Reaction ability"] = "反应技能",
    ["Lights up while you have the buff"] = "获得增益时提醒",
    ["Out of combat only until your next /reload|r (ProcDoc then adds it to the Cooldown Manager's Tracked Buffs)"] =
        "重载界面后可在战斗中显示。|r ProcDoc 会把它加入冷却管理器的追踪增益栏。",
    ["/reload to see it mid-fight too"] = "重载后可在战斗中显示",
    ["No outline"] = "无描边",
    ["Thin outline"] = "细描边",
    ["Thick outline"] = "粗描边",
    ["Class color"] = "职业颜色",
    ["Gold"] = "金色",
    ["Auto"] = "自动",
    ["Automatic"] = "自动",
    ["Circle"] = "圆形",
    ["Square"] = "方形",
    ["Diamond"] = "菱形",
    ["Friz Quadrata (default)"] = "Friz Quadrata（默认）",
    ["Showing on your alert. Click to use it."] = "正在预览。点击即可使用。",
    ["Custom image: a full path, outside ProcDoc (updates replace it), or a file ID"] =
        "自定义图像可填写 ProcDoc 目录以外的完整路径，或填写文件 ID。",
    ["Welcome to ProcDoc"] = "欢迎使用 ProcDoc",
    ["Seeing procs in combat"] = "战斗中检测触发",
    ["On screen, or out of sight?"] = "冷却图标显示方式",
    ["Your alerts"] = "选择和布置提醒",
    ["If a proc doesn't show"] = "触发提醒未显示时",
    ["Show me my alerts"] = "预览我的提醒",
    ["Turn it on"] = "启用冷却管理器",
    ["Reload now"] = "立即重载",
    ["Open my proc list"] = "打开触发列表",
    ["Lock my alerts"] = "锁定提醒",
    ["Arrange my alerts"] = "布置提醒",
    ["Run the check now"] = "立即检查",
    ["The game draws your buff alerts in combat: nothing to set up."] = "游戏会在战斗中绘制增益提醒，无需额外配置。",
    ["The Cooldown Manager is on."] = "冷却管理器已启用。",
    ["Its Tracked Buffs row can see your buffs."] = "冷却管理器的追踪增益栏可读取你的增益。",
    ["Your procs are tracked."] = "触发项已加入追踪。",
    ["One thing left: reload, and ProcDoc finishes the setup for you."] = "重载界面后，ProcDoc 会完成设置。",
    ["All set.|r Your procs will show in the middle of a fight."] = "设置完成。|r 战斗中会显示触发提醒。",
    ["For their sound mid-fight too, the Cooldown Manager has to be on."] = "战斗中播放提醒声音需要开启冷却管理器。",
    ["Their sound plays mid-fight too, through the Cooldown Manager."] = "冷却管理器已提供战斗中的提醒声音。",
    ["Later: Settings > Setup, or /procdoc cdm hide and /procdoc cdm show.|r"] =
        "稍后可在「设置 → 常规」修改，或使用 /procdoc cdm hide 和 /procdoc cdm show。|r",

    ["buff"] = "增益",
    ["missing"] = "缺失",
    ["cooldown"] = "冷却",
    ["ready"] = "可用",
    ["react"] = "反应",
    ["Counterattack"] = "反击",
    ["Mongoose Bite"] = "猫鼬撕咬",
    ["Rapid Killing"] = "疾速杀戮",
    ["Clearcasting"] = "节能施法",
    ["Missile Barrage"] = "飞弹速射",
    ["Fingers of Frost"] = "寒冰指",
    ["Heating Up"] = "热能迸发",
    ["Shadow Trance"] = "暗影冥思",
    ["Decimation"] = "灭杀",
    ["Flurry"] = "乱舞",
    ["Maelstrom Weapon"] = "漩涡武器",
    ["Nature's Grace"] = "自然之赐",
    ["Eclipse"] = "日月之蚀",
    ["Enrage"] = "激怒",
    ["Overpower"] = "压制",
    ["Revenge"] = "复仇",
    ["Riposte"] = "还击",
    ["Remorseless Attacks"] = "冷酷攻击",
    ["Infusion of Light"] = "圣光灌注",
    ["White"] = "白色",
    ["Red"] = "红色",
    ["Orange"] = "橙色",
    ["Yellow"] = "黄色",
    ["Green"] = "绿色",
    ["Blue"] = "蓝色",
    ["Purple"] = "紫色",
    ["None"] = "无",
    ["Default"] = "默认",
    ["Thin"] = "细描边",
    ["Thick"] = "粗描边",
    ["Master"] = "主音量",
    ["Effects"] = "音效",
    ["Music"] = "音乐",
    ["Ambience"] = "环境音",
    ["Dialog"] = "对话",
}

local function lookup(value)
    return labels[value] or value
end

function patch.Translate(value)
    if type(value) ~= "string" or (issecretvalue and issecretvalue(value)) then return end
    if labels[value] then return labels[value] end

    local color, plain = value:match("^(|c%x%x%x%x%x%x%x%x)(.-)|r$")
    if color and labels[plain] then return color .. labels[plain] .. "|r" end
    local marker, body = value:match("^(|T.-|t )(.*)$")
    if not marker then marker, body = value:match("^(|c%x%x%x%x%x%x%x%x)(.*)$") end
    if marker then
        local translated = patch.Translate(body)
        if translated then return marker .. translated end
    end

    local item = value:match("^Image for (.+)$")
    if item then return "提醒图像 · " .. lookup(item) end
    item = value:match("^Snap: (.+)$")
    if item then return "贴靠到" .. lookup(item) end
    item = value:match("^Default %((.+)%)$")
    if item then return "默认（" .. lookup(item) .. "）" end
    item = value:match("^Right now its icons are (.+)|r%.$")
    if item then
        local color, state = item:match("^(|c%x+)(.+)$")
        if state == "hidden" then return "冷却管理器图标目前" .. color .. "已隐藏|r。" end
        if state == "on screen" then return "冷却管理器图标目前" .. color .. "显示在屏幕上|r。" end
    end
    item = value:match("^Not tracked yet: (.+)$")
    if item then return "仍待加入追踪 · " .. item end
    item = value:match("^For their sound mid%-fight too, reload once(.*)$")
    if item then return "重载一次后可在战斗中播放提醒声音" .. (item == "." and "。" or item) end
    local current, total = value:match("^Step (%d+) of (%d+)$")
    if current then return ("第 %s 步 / 共 %s 步"):format(current, total) end

    local name = value:match("^Reminder: shows when (.+) is missing$")
    if name then return "缺少「" .. lookup(name) .. "」时提醒" end
    name = value:match("^while (.+) is available %(off cooldown and usable%)$")
    if name then return "「" .. lookup(name) .. "」可以使用时提醒" end
    name = value:match("^while (.+) is on cooldown, counting down until it's back$")
    if name then return "显示「" .. lookup(name) .. "」的剩余冷却" end

    name = value:match("^Reaction ability: lights up when (.+) becomes usable$")
    if name then return "反应技能「" .. lookup(name) .. "」可用时提醒" end
    name = value:match("^Your own buff proc %(spell (%d+)%)$")
    if name then return "自定义增益提醒（法术 " .. name .. "）" end
    local stacks = value:match("^Buff proc %(at (%d+) stacks%)$") or value:match("^Lights up at (%d+) stacks$")
    if stacks then return "达到 " .. stacks .. " 层时提醒" end
    local when = value:match("^From Blizzard's Cooldown Manager: lights up (.+)$")
    if when then
        local buff = when:match("^while you have (.+)$")
        return "冷却管理器 · " .. (buff and ("获得「" .. lookup(buff) .. "」时提醒") or (patch.Translate(when) or when))
    end
    when = value:match("^Your own ability: lights up (.+)$")
    if when then return "自定义技能 · " .. (patch.Translate(when) or when) end

    if value:find("ProcDoc puts a big alert around your character", 1, true) == 1 then
        local watching = value:match("It's already watching these for you: (.-)|r%.")
        local status = watching and ("当前追踪 " .. watching .. "|r。")
            or "请在第 4 步选择要追踪的技能。"
        return "触发技能出现时，ProcDoc 会在角色附近显示醒目的提醒。\n\n"
            .. status .. "\n\n可随时从 /procdoc 的「设置 → 常规」重新打开。"
    end
    if value:find("In combat the game hides your buffs from addons", 1, true) == 1 then
        if value:find("has the game itself draw", 1, true) then
            return "战斗中由游戏绘制增益提醒。开启暴雪冷却管理器后，战斗中也可播放提醒声音。"
        end
        return "战斗中的增益由暴雪冷却管理器读取。ProcDoc 会协助配置追踪项。"
    end
    if value:find("The Cooldown Manager puts its own rows of icons", 1, true) == 1 then
        return "可在这里隐藏暴雪冷却管理器的图标，同时继续用它追踪触发。请保持冷却管理器开启，并保持编辑模式中的增益栏可用。"
    end
    if value:find("Your class procs are ticked already", 1, true) == 1 then
        return "在触发列表中勾选要提醒的技能。拖动提醒可移动位置，按住 Shift 滚动鼠标滚轮可缩放。右键点击可调整图像、声音和倒计时。"
    end
    if value:find("/procdoc check|r. It tells you", 1, true) then
        return "输入 /procdoc check 检查冷却管理器和战斗中触发项的状态。/procdoc 打开设置，/procdoc setup 重新打开向导。"
    end
end

function patch.TranslateChat(body)
    local translated = patch.Translate(body)
    if translated then return translated end
    local count, class = body:match("^loaded%. Tracking (%d+) procs? for (.-)|r%. Type .+$")
    if count then return ("已加载，正在为 %s|r 追踪 %s 个触发项。输入 |cff00ffff/procdoc|r 打开设置。"):format(class, count) end
    if body:find("commands: ", 1, true) == 1 then
        return "命令 · /procdoc 打开设置，setup 设置向导，unlock / lock 解锁与锁定，test / hide 预览与隐藏，stacktest [名称] 测试层数，minimap 切换小地图按钮，buffs 查看增益，cdm [hide | show] 设置冷却管理器，check 检查，trace / debug 诊断。"
    end
    local hidden = body:match("^minimap button (%a+)%.$")
    if hidden then return (hidden == "hidden" and "已隐藏" or "已显示") .. "小地图按钮。" end
    local name = body:match("^removed (.+) from your procs%.$")
    if name then return "已移除触发项「" .. lookup(name) .. "」。" end
    if body == "all settings reset to defaults." then return "全部设置已恢复默认。" end
    if body == "current buffs (name - spell ID - stacks):" then return "当前增益（名称 · 法术 ID · 层数）" end
    if body == "buffs seen earlier this session:" then return "本次登录中观察到的增益" end
end
