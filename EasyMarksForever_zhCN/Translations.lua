local _, patch = ...
if GetLocale() ~= "zhCN" then return end

local messages = {
    ["Loaded. Ctrl+double-click the world for ground markers outside combat. Bind 'Toggle world marker wheel' for combat. /emf help."] = "已加载。脱战后按住 Ctrl 双击地面可打开世界标记轮盘。战斗中请使用「打开或关闭世界标记轮盘」快捷键。输入 /emf help 查看帮助。",
    ["Loading after combat ends. /emf status shows readiness."] = "将在脱战后加载。输入 /emf status 可查看就绪状态。",
    ["Waiting for combat to end before loading. Your saved settings are preserved."] = "正在等待脱战后加载，已有设置会保留。",
    ["Addon is not ready. Reload outside combat."] = "插件尚未就绪。请在脱战后重新加载界面。",
    ["Global mouse events unavailable. Use /emf or the wheel keybinding."] = "当前无法接收全局鼠标事件。请使用 /emf 或轮盘快捷键。",
    ["That unit changed or disappeared. Double-click it again."] = "原单位已变更或消失，请重新双击目标。",
    ["Click to target that mob first, then double-click it again."] = "请先单击选中该目标，再双击打开轮盘。",
    ["Select the mob, then double-click its model, nameplate or target frame."] = "请先选中目标，再双击它的模型、姓名板或目标框体。",
    ["World markers require a party or raid. Join a group and try again."] = "世界标记需要小队或团队。请先组队再试。",
    ["World markers are unavailable or disabled on this client."] = "当前客户端无法使用世界标记，或此功能已关闭。",
    ["Select a target first."] = "请先选择目标。",
    ["Right-click an icon or press the wheel key to close during combat."] = "战斗中右键点击图标，或再次按轮盘快捷键即可关闭。",
    ["Use your wheel keybinding during combat. Settings can be changed after combat."] = "战斗中请使用轮盘快捷键。脱战后即可修改设置。",
    ["Use /emf world to toggle the ground-marker wheel."] = "输入 /emf world 可打开或关闭世界标记轮盘。",
    ["Enabled."] = "已启用标记轮盘。",
    ["Disabled."] = "已停用标记轮盘。",
    ["Settings reset."] = "已恢复轮盘默认设置。",
    ["Unknown command. Use /emf help."] = "无法识别该命令。输入 /emf help 查看帮助。",
    ["Startup failed. /emf status shows the error; /emf hide closes any leftover panel."] = "启动失败。输入 /emf status 查看错误，输入 /emf hide 关闭残留的轮盘。",
    ["/emf opens target wheel; /emf world opens ground-marker wheel; /emf hide; /emf on|off; /emf scale 0.6-1.8; /emf speed 0.15-0.8; /emf reset; /emf status; /emf inputcheck."] = "/emf 打开目标轮盘，/emf world 打开世界标记轮盘。/emf hide 关闭轮盘，/emf on 或 /emf off 启停插件，/emf scale 0.6–1.8 调整缩放，/emf speed 0.15–0.8 调整双击间隔（秒）。/emf reset 恢复默认，/emf status 查看状态，/emf inputcheck 检查鼠标输入。",
    ["In combat: hover a model/nameplate and use the 'Target mouseover and open wheel' binding, or double-click the default target portrait. Bindings are under Options > Keybindings > EasyMarks Forever. The wheel marks CURRENT TARGET. Plain world double clicks work outside combat only."] = "战斗中，将鼠标指向模型或姓名板并按「选中鼠标指向的单位并打开轮盘」，或双击默认目标头像。快捷键在「选项 → 快捷键 → EasyMarks Forever · 标记轮盘」中设置。点击图标时会标记当前选中的目标。直接双击场景仅在脱战时生效。",
    ["Ground markers: Ctrl+double-click the world outside combat or use 'Toggle world marker wheel' in combat. Choose an icon, then click the ground with the reticle. The center clears ALL world markers. Right-click closes."] = "世界标记可在脱战时按住 Ctrl 双击地面打开，战斗中请使用世界标记轮盘快捷键。先选图标，再用准星点击地面放置。点击中央会清除全部世界标记，右键关闭轮盘。",
    ["Run /emf inputcheck outside combat so hidden test frames can be prepared."] = "请在脱战后输入 /emf inputcheck，插件需要创建隐藏的测试框体。",
    ["Check complete. All test frames remain hidden."] = "输入检查完成，所有测试框体均已隐藏。",
}

local values = {
    ["true"] = "是", ["false"] = "否", ["nil"] = "否", unknown = "未知",
    installed = "已安装", available = "可用", unavailable = "不可用", ready = "就绪",
    unassigned = "未绑定",
}
local function value(word) return values[word] or word end

local probes = {
    ["plain Frame"] = "普通框体", ["plain Button"] = "普通按钮",
    ["secure Frame"] = "安全框体", ["secure Button"] = "安全按钮",
    ["secure double-click Button"] = "安全双击按钮", ["secure click Button"] = "安全点击按钮",
}

function patch.Translate(message)
    if messages[message] then return messages[message] end

    local version, client, build, interface, enabled, combat, doubleClick, mouseover, world =
        message:match("^v(%S+) | client (%S+) build (%S+) interface (%S+) | enabled: (%S+) | combat: (%S+) | combat target%-frame double click: (%S+) | mouseover opener: (%S+) | world markers: (%S+) | combat model/nameplate double click: use mouseover binding | wheel marks current target, at cursor%.$")
    if version then
        return ("v%s　客户端 %s（构建 %s，接口 %s）　启用 %s　战斗中 %s　目标框体双击 %s　鼠标指向快捷键 %s　世界标记 %s。战斗中指向模型或姓名板时请用快捷键。轮盘在鼠标处打开，标记当前目标。"):format(
            version, client, build, interface, value(enabled), value(combat), value(doubleClick), value(mouseover), value(world))
    end

    local system, group, raid, leader, assistant, placing =
        message:match("^Ground%-marker state | system enabled: (%S+) | in group: (%S+) | in raid: (%S+) | leader: (%S+) | assistant: (%S+) | placement active: (%S+)$")
    if system then
        return ("世界标记　系统启用 %s　已组队 %s　团队中 %s　队长或团长 %s　团队助理 %s　正在放置 %s"):format(
            value(system), value(group), value(raid), value(leader), value(assistant), value(placing))
    end

    local key = message:match("^Mouseover binding: (.+)$")
    if key then return "鼠标指向快捷键　" .. value(key) end
    key = message:match("^World%-marker binding: (.+)$")
    if key then return "世界标记快捷键　" .. value(key) end
    local scale = message:match("^scale set to (.+)$")
    if scale then return "轮盘缩放已设为 " .. scale .. " 倍。" end
    local speed = message:match("^speed set to (.+)$")
    if speed then return "双击间隔上限已设为 " .. speed .. " 秒。" end
    local command, low, high = message:match("^Use /emf (%a+) ([%d.]+)%-([%d.]+)$")
    if command then return ("请输入 /emf %s 数值，范围为 %s 至 %s。"):format(command, low, high) end
    local marker = message:match("^Ground placement did not start%. Check marking permissions and test /wm (%d+) directly; /emf status shows diagnostics%.$")
    if marker then return "未进入放置状态。请检查标记权限，也可用 /wm " .. marker .. " 直接测试，或输入 /emf status 查看诊断信息。" end
    local err = message:match("^Startup failed: (.+)%. Use /emf status to report it%.$")
    if err then return "启动失败，请输入 /emf status 查看详情。原始错误　" .. err end
    err = message:match("^Startup error: (.+)$")
    if err then return "启动错误　" .. err end

    version, client, build = message:match("^Input check v(%S+) | client (%S+) build (%S+)$")
    if version then return ("输入检查 v%s　客户端 %s（构建 %s）"):format(version, client, build) end
    local kind, details = message:match("^([^:]+): (.*)$")
    if probes[kind] then
        local protected, clicks, motion, clicksOnly, double =
            details:match("^protected=(%S+) clicks=(%S+) motion=(%S+) clicks%(motion off%)=(%S+) double%-click=(%S+)$")
        if protected then
            return ("%s　受保护 %s　传递点击 %s　传递移动 %s　关闭移动时传递点击 %s　支持双击 %s"):format(
                probes[kind], value(protected), value(clicks), value(motion), value(clicksOnly), value(double))
        end
        if details == "propagation setters missing" then return probes[kind] .. "　缺少鼠标事件传递接口。" end
        err = details:match("^error: (.+)$")
        if err then return probes[kind] .. "　原始错误　" .. err end
    end
end
