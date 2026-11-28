local _, patch = ...
if GetLocale() ~= "zhCN" then return end

local chat = DEFAULT_CHAT_FRAME
if not (chat and chat.TransformMessages) then return end

local prefix = "|cff66ccffGood Range|r "
local translatedPrefix = "|cff66ccffGood Range · 目标距离|r "
local fixed = {
    ["no measured crossings yet. Run at a target until its bracket changes twice."] = "尚未记录到跨越距离区间。请朝目标移动，直到所在区间改变两次。",
    ["stats cleared"] = "距离统计已清空。",
    ["/goodrange (or /grange) opens the options.  /grange stats | reset | list"] = "/goodrange 或 /grange 打开设置。/grange stats 查看统计，/grange reset 清空统计，/grange list 列出距离检测项。",
}
local kinds = { primary = "主要范围", secondary = "次要范围", dead = "盲区", far = "超出范围" }
local function translateSummary(body)
    if fixed[body] then return fixed[body] end
    local n, mid, a, b, worstA, worstB = body:match("^(%d+) crossings%. Mean error: middle of bracket ([%d.]+), A ([%d.]+), B ([%d.]+) yd%. Worst: A ([%d.]+), B ([%d.]+)%.$")
    if n then
        return ("%s 次区间变化。平均误差（码）　区间中点 %s，A %s，B %s。最大误差（码）　A %s，B %s。"):format(n, mid, a, b, worstA, worstB)
    end
    local steps, spells, items, speed, position = body:match("^(%d+) range steps%. Secret results so far: spell (%d+), item (%d+), speed (%d+)%. Own position: (%a+)%.$")
    if steps then
        return ("距离检测点 %s 个。至今受限的结果　法术 %s，物品 %s，速度 %s。自身位置　%s。"):format(
            steps, spells, items, speed, position == "yes" and "可读" or "隐藏")
    end
    local class, profile, count, target, zones = body:match("^(.-), zones of (.-), (%d+) spells in the spellbook, (%a+) target%. Zones: (.+)$")
    if class then
        class = class:gsub("^([A-Z]+)", function(key) return LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[key] or key end)
        local forms = { cat = "猎豹", bear = "熊", moonkin = "枭兽", caster = "施法者" }
        class = class:gsub(" in (%a+) form", function(form) return "（" .. (forms[form] or form) .. "形态）" end):gsub(", talent tree ", "，天赋树 ")
        profile = profile:gsub(" %(Auto%)$", "（自动）"):gsub(" %(own%)$", "（自定义）")
        zones = zones:gsub("([A-Z ]+) ([%d.]+)%-([%d.]+) %((%a+)%)", function(badge, low, high, kind)
            local clean = badge:match("^%s*(.-)%s*$")
            return (patch.Translate(clean) or clean) .. " " .. low .. "–" .. high .. " 码（" .. (kinds[kind] or kind) .. "）"
        end)
        return ("%s，范围配置 %s，法术书中有 %s 个法术，目标为%s。技能范围　%s"):format(
            class, profile, count, target == "enemy" and "敌对" or "友方", zones == "none" and "无" or zones)
    end
    local list = body:match("^Class spells: (.*)$")
    if list then
        list = list:gsub(" %(default%)", "（默认）"):gsub(" %(not usable now%)", "（当前不可用）")
        return "职业法术　" .. (list == "none found" and "未找到" or list)
    end
end

local results = {
    ["|cff4dff59in|r"] = "|cff4dff59范围内|r",
    ["|cffff4433out|r"] = "|cffff4433范围外|r",
    ["-"] = "未知",
}
local reasons = { item = "物品", interact = "交互", spell = "法术", min = "最小射程" }
local function translateStep(message)
    local range, result, probes, reason = message:match("^%s+(%d+) yd  (%S+)  (.-)  (.-)$")
    if not (range and results[result]) then return end
    probes = probes:gsub("harm item ", "敌对物品 "):gsub("friend item ", "友方物品 ")
        :gsub("interact ", "交互 "):gsub("(%d+) spells", "%1 个法术")
    reason = reason:gsub("^(%a+)", reasons)
    return ("%s 码　%s　%s　%s"):format(range, results[result], probes, reason)
end

-- /grange list prints its detail rows without a prefix, immediately after "Class spells".
-- Accept those rows only as part of that listing. Batch its lines into one history update.
local pending, inList = {}, false
local function readable(message)
    return type(message) == "string" and not (issecretvalue and issecretvalue(message))
end
local function flush()
    chat:TransformMessages(function(message) return readable(message) and pending[message] ~= nil end,
        function(message, ...) return pending[message], ... end)
    wipe(pending)
    inList = false
end

hooksecurefunc(chat, "AddMessage", function(_, message)
    if not readable(message) then return end
    local translated
    if message:sub(1, #prefix) == prefix then
        local body = message:sub(#prefix + 1)
        inList = body:sub(1, 13) == "Class spells:"
        local summary = translateSummary(body)
        if summary then translated = translatedPrefix .. summary end
    elseif inList then
        translated = translateStep(message)
        inList = translated ~= nil
    else
        local version, who = message:match("^|cffffd100Good Range (%S+) is out %(seen with (.-)%)%. Update it in the CurseForge app or on Wago%.|r$")
        if version then translated = ("|cffffd100Good Range 有新版本 %s（%s 正在使用）。可在 CurseForge 或 Wago 更新。|r"):format(version, who) end
    end
    if translated then
        if not next(pending) then C_Timer.After(0, flush) end
        pending[message] = translated
    end
end)
