-- Run from TinyUI: lua tests/Overview_test.lua
local widgets, methods = {}, {}
local function widget(kind, parent)
    local w = setmetatable({kind = kind, parent = parent, shown = true, points = {}, scripts = {}, children = {}}, {__index = methods})
    widgets[#widgets + 1] = w
    if parent then parent.children[#parent.children + 1] = w end
    return w
end
function CreateFrame(kind, _, parent) return widget(kind, parent) end
function methods:SetCheckedTexture(icon) self.checkedIcon = icon end
function methods:SetDisabledCheckedTexture(icon) self.inactiveIcon = icon end
function methods:SetVertexColor(...) self.tint = {...} end
function methods:SetTexture(file) self.texture = file end
function methods:SetTexCoord(...) self.uv = {...} end
function methods:CreateTexture() return widget("Texture", self) end
function methods:CreateFontString() return widget("FontString", self) end
function methods:SetText(v)
    self.text = v
    if self.fontString then self.fontString:SetText(v) end
    if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
end
function methods:GetText() return self.text end
function methods:SetPoint(point, ...) self.points[point] = {...} end
function methods:GetWidth() return self.width or 600 end
function methods:SetHeight(h) self.height = h end
function methods:GetHeight() return self.height end
function methods:SetChecked(value) self.checked = value end
function methods:GetChecked() return self.checked end
function methods:SetHitRectInsets() end
function methods:SetWidth(w) self.width = w end
function methods:SetVerticalScroll(y) self.scrollPosition = y end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:SetFontString(label) self.fontString = label end
function methods:ClearAllPoints() self.points = {} end
function methods:SetWordWrap(wrap) self.wordWrap = wrap end
function methods:GetUnboundedStringWidth()
    local width = 0
    for firstByte in (self.text or ""):gmatch("[^\128-\191]") do
        width = width + (firstByte:byte() < 128 and 7 or 18)
    end
    return width
end
methods.GetStringWidth = methods.GetUnboundedStringWidth
function methods:GetStringHeight()
    local width = self:GetUnboundedStringWidth()
    if width == 0 then return 0 end
    return (self.wordWrap and self.width and math.ceil(width / self.width) or 1) * 18
end
function methods:SetScript(key, fn) self.scripts[key] = fn end
function methods:SetEnabled(v) self.enabled = v end
function methods:IsEnabled() return self.enabled ~= false end
function methods:IsShown() return self.shown end
function methods:Hide() self.shown = false end
function methods:Show() self.shown = true end
function methods:SetShown(shown) self.shown = shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:HookScript(key, fn)
    local previous = self.scripts[key]
    self.scripts[key] = function(...)
        if previous then previous(...) end
        fn(...)
    end
end
for _, key in ipairs({"SetJustifyH", "SetJustifyV", "SetNonSpaceWrap", "SetTextColor",
    "SetAllPoints", "SetColorTexture", "SetScrollChild", "SetAutoFocus", "SetAlpha",
    "SetMotionScriptsWhileDisabled", "SetMouseMotionEnabled", "EnableMouse", "SetBlendMode"}) do
    methods[key] = function() end
end

local installed, enabled, loaded, blocked = {}, {}, {}, {}
local player = "Player-TEST"
function UnitGUID(unit) assert(unit == "player"); return player end
Enum = {AddOnEnableState = {None = 0, All = 2}}
C_AddOns = {
    DoesAddOnExist = function(name) return installed[name] end,
    IsAddOnLoaded = function(name) return installed[name], loaded[name] end,
    GetAddOnEnableState = function(name, character)
        assert(character == player)
        return enabled[name] and 2 or 0
    end,
    GetAddOnMetadata = function() return "test" end,
    IsAddOnLoadable = function(name) return not blocked[name] end,
}
local build, opened, closed
local pages = {trinkets = true}
installed.TinyUI, loaded.TinyUI, enabled.TinyUI = true, true, true
TinyUI = {
    RegisterPage = function(_, _, builder) build = builder end,
    HasPage = function(id) return pages[id] end,
    OpenPage = function(id)
        if not pages[id] then return false end
        opened = {"TinyUI", id}
        return true
    end,
    Close = function() closed = true end,
}
UISpecialFrames = {}
SlashCmdList = {
    Chattynator = function(arg) opened = {"Chattynator", arg} end,
    CHATFOREVER = function(arg) opened = {"ChatForever", arg} end,
}
assert(loadfile("Widgets.lua"))("TinyUI", {})
assert(loadfile("Overview.lua"))("TinyUI")

-- Questie keeps party progress in a separate tooltip. The TinyUI switch only controls the extra one.
local quest, partyCalls = { Id = 123 }, 0
local tracker = { Show = function() partyCalls = partyCalls + 1 end, Hide = function() end }
local modules = {
    TrackerQuestTooltip = tracker,
    TrackerData = { GetQuest = function() return quest end },
    QuestieDB = { QuestPointers = { [123] = true } },
    QuestieLink = { CreateQuestTooltip = function(_, link, tip) tip.link = link end },
}
QuestieLoader = { ImportModule = function(_, name) return modules[name] end }
Questie = { started = true }
function hooksecurefunc(module, key, hook)
    local original = module[key]
    module[key] = function(...) original(...); hook(...) end
end
function IsInGroup() return true end
GameTooltip = widget("Tooltip")
function GameTooltip:IsForbidden() return false end
function GameTooltip:IsOwned(line) return self.owner == line end
function GameTooltip:SetOwner(line) self.owner = line end
function GameTooltip:ClearLines() self.link = nil end
function GameTooltip:NumLines() return self.link and 1 or 0 end
assert(loadfile("QuestieTooltip.lua"))("TinyUI")
local overview = widget("Frame")

local menuOptions
MenuUtil = { CreateContextMenu = function(owner, buildMenu)
    assert(owner.parent == overview)
    menuOptions = {}
    buildMenu(owner, { CreateRadio = function(_, label, selected, activate)
        menuOptions[label] = { selected = selected, activate = activate }
    end })
end }
local refresh = build(overview)
local function row(title)
    for _, w in ipairs(widgets) do if w.kind == "FontString" and w.text == title then return w.parent end end
end
local function click(title, action)
    for _, w in ipairs(assert(row(title)).children) do
        if w.kind == "Button" and w.text == (action or "打开设置") then w.scripts.OnClick(w); return end
    end
    error("Missing settings button for " .. title)
end

local names = {"Chattynator", "ChatForever"}
refresh()
for _, name in ipairs(names) do assert(row(name) == nil) end
local firstY = row("TipTac").points.TOPLEFT[4]
for mask = 0, 3 do
    for i, name in ipairs(names) do
        installed[name], loaded[name] = true, true
        enabled[name] = math.floor(mask / 2^(i-1)) % 2 == 1
    end
    refresh()
    local addedHeight = 0
    for _, name in ipairs(names) do
        assert((row(name) and row(name).shown or false) == enabled[name])
        if enabled[name] then addedHeight = addedHeight + row(name).height + 5 end
    end
    assert(row("TipTac").points.TOPLEFT[4] == firstY - addedHeight)
end
click("Chattynator"); assert(closed and opened[1] == "Chattynator" and opened[2] == "")
click("ChatForever"); assert(opened[1] == "ChatForever" and opened[2] == "options")
opened = nil
enabled.Chattynator = false
click("Chattynator"); assert(not opened)
installed.ChatForever, loaded.ChatForever = nil, nil
assert(not row("召唤雄鹰计时") and not row("召唤雄鹰计时简体中文补丁"))
pages.hawk = true
refresh()
assert(row("召唤雄鹰计时") ~= row("TinyUI 饰品条"))
closed = false
click("召唤雄鹰计时")
assert(not closed and opened[1] == "TinyUI" and opened[2] == "hawk")
click("TinyUI 饰品条")
assert(not closed and opened[1] == "TinyUI" and opened[2] == "trinkets")
pages.hawk = nil
installed.QuickChannels, loaded.QuickChannels, enabled.QuickChannels = true, true, true
assert(row("QuickChannels") == nil)
refresh()
for _, name in ipairs(names) do assert(not row(name).shown) end
assert(row("TipTac").points.TOPLEFT[4] == firstY)
assert(not row("召唤雄鹰计时").shown)
pages.channels, pages.departure = true, true
refresh()
click("频道快捷条")
assert(not closed and opened[2] == "channels")
click("出发前清单")
assert(not closed and opened[2] == "departure")
local commands = {
    {"ThreatClassic2", "ThreatClassic2", "TC2_SLASHCMD", ""},
    {"DBM-Core", "DBM", "DEADLYBOSSMODS", ""},
    {"GearInsight_Forever", "GearInsight 无限版", "GEARINSIGHTFOREVER", "set"},
    {"DungeonMaps", "Dungeon Maps", "DUNGEONMAPS", "options"},
    {"Lueur", "Lueur", "LUEUR", "menu"},
    {"QuestItemCleaner", "QuestItemCleaner", "QUESTITEMCLEANER", "", "打开面板"},
    {"Baganator", "Baganator", "Baganator", ""},
    {"BasicMinimap", "BasicMinimap", "BASICMINIMAP", ""},
    {"PostaForever", "PostaForever", "POSTAFOREVER", "options"},
    {"BlizzMove", "BlizzMove", "ACECONSOLE_BLIZZMOVE", ""},
    {"Details", "Details!", "DETAILS", "options"},
    {"DungeonsForever", "无限副本手册", "DUNGEONSFOREVERSETTINGS", ""},
    {"ForeverBestiaryPetHunter", "Forever Bestiary", "FBPETHUNTER", "options"},
    {"Leatrix_Plus", "Leatrix Plus", "Leatrix_Plus", ""},
    {"NytheraFonts", "NytheraFonts", "NYTHERAFONTS", ""},
    {"OpenMap", "OpenMap", "OPENMAP", ""},
    {"Polestar", "Polestar", "POLESTAR", "options"},
    {"ProcDoc", "ProcDoc", "PROCDOC", ""},
    {"Questie", "Questie", "ACECONSOLE_QUESTIE", ""},
    {"Syndicator", "Syndicator", "Syndicator", ""},
}
for _, entry in ipairs(commands) do
    local name, title, command = entry[1], entry[2], entry[3]
    assert(row(title) == nil, title)
    installed[name], loaded[name], enabled[name] = true, true, true
    SlashCmdList[command] = function(arg) opened = {name, arg} end
end

local function category(id) return {GetID = function() return id end} end
local categories = {QuestieTrace = category(42)}
Settings = {
    GetCategory = function(name) return categories[name] end,
    OpenToCategory = function(id) opened = {"category", id} end,
}
Auctionator = {State = {OptionsCategory = category(35)}}
DialogueUI_ShowSettingsFrame = function() opened = {"DialogueUI"} end
WaypointUIAPI = {OpenSettingsUI = function() opened = {"WaypointUI"} end}
for _, name in ipairs({"Auctionator", "DialogueUI", "WaypointUI", "QuestieTrace", "BulkGoods"}) do
    installed[name], loaded[name], enabled[name] = true, true, true
end
refresh()
for _, entry in ipairs(commands) do
    click(entry[2], entry[5])
    assert(opened[1] == entry[1] and opened[2] == entry[4], entry[2])
end
click("Auctionator"); assert(opened[1] == "category" and opened[2] == 35)
click("QuestieTrace"); assert(opened[1] == "category" and opened[2] == 42)
click("Dialogue UI"); assert(opened[1] == "DialogueUI")
click("Waypoint UI"); assert(opened[1] == "WaypointUI")
local raised
ProcDocOptionsFrame = {
    IsVisible = function() return true end,
    Raise = function() raised = true end,
}
opened = nil
click("ProcDoc")
assert(raised and not opened, "opening from TinyUI must not toggle a visible ProcDoc window off")

local function settingsButton(title)
    for _, w in ipairs(assert(row(title)).children) do
        if w.kind == "Button" and w.text == "打开设置" then return w end
    end
end
assert(not settingsButton("Bulk Goods"))
local toggle
for _, child in ipairs(row("Questie").children) do
    if child.kind == "CheckButton" then toggle = child end
end
assert(toggle and toggle:GetChecked())
local line = widget("Frame")
line.mode, line.Quest = "quest", quest
tracker.Show(line)
assert(GameTooltip.shown and GameTooltip.link == "questie:123:0")
toggle:SetChecked(false)
toggle.scripts.OnClick(toggle)
assert(TinyUIDB.questieTooltip == false and not GameTooltip.shown)
tracker.Show(line)
assert(not GameTooltip.shown and partyCalls == 2)
local reopened = TinyUI.CreateQuestieTooltipToggle(widget("Frame"), "任务悬浮提示")
assert(not reopened:GetChecked(), "saved false must survive rebuilding the settings")
toggle:SetChecked(true)
toggle.scripts.OnClick(toggle)
tracker.Show(line)
assert(TinyUIDB.questieTooltip and GameTooltip.shown and partyCalls == 3)
tracker.Hide(line)
assert(not GameTooltip.shown)
QuestItemCleanerFrame = ProcDocOptionsFrame
raised = false
click("QuestItemCleaner", "打开面板")
assert(raised and not opened, "do not close an already open item panel")
loaded["DBM-Core"], enabled["DBM-Core"] = nil, false
categories.QuestieTrace, loaded.NytheraFonts, enabled.NytheraFonts = nil, nil, false
refresh()
assert(not settingsButton("QuestieTrace").enabled)
assert(row("DBM").shown and not settingsButton("DBM").enabled)
click("DBM")
assert(not opened)
assert(row("NytheraFonts").shown and not settingsButton("NytheraFonts").enabled)
opened = nil
click("QuestieTrace")
click("NytheraFonts")
assert(opened == nil)
installed.Polestar, loaded.Polestar = nil, nil
refresh()
assert(not row("Polestar").shown)
local function hasText(title, text)
    for _, frame in ipairs(assert(row(title)).children) do
        if frame.kind == "FontString" and frame.text == text then return true end
    end
    return false
end
assert(hasText("ThreatClassic2", "/tc2") and hasText("DBM", "/dbm"))
assert(hasText("Dungeon Maps", "/dmaps options") and hasText("Lueur", "/lueur menu"))
assert(hasText("GearInsight 无限版", "/gif set") and hasText("QuestItemCleaner", "/qi"))
assert(hasText("BasicMinimap", "/bmm"))
assert(hasText("Questie", "/questie"))
assert(hasText("Details!", "/details options"))
assert(hasText("Forever Bestiary", "/bestiary options"))
assert(hasText("NytheraFonts", "/nfont"), "known command stays visible while the add-on is disabled")
assert(hasText("Dialogue UI", "—") and hasText("Bulk Goods", "—"))
assert(hasText("TipTac 简体中文补丁", "/tipzh"))

local filter, stateFilter
for _, frame in ipairs(overview.children) do
    if frame.kind == "Button" and frame.text == "全部分类" then filter = frame end
    if frame.kind == "Button" and frame.text == "全部状态" then stateFilter = frame end
end
assert(filter and filter.text == "全部分类")
for _, frame in ipairs(widgets) do
    if frame.kind == "Button" and frame ~= filter and frame ~= stateFilter and frame.text ~= "☆" then
        local expectedAction = frame.parent == row("QuestItemCleaner") and "打开面板" or "打开设置"
        assert(frame.text == expectedAction, "the command column must be static text")
    end
end
local function findText(container, text)
    for _, frame in ipairs(container.children) do
        if frame.kind == "FontString" and frame.text == text then return frame end
    end
end
local function assertLayout()
    local bagRow = assert(row("Baganator"))
    local status = assert(findText(bagRow, "已加载"))
    local version = assert(findText(bagRow, "test"))
    local slash = assert(findText(bagRow, "/baganator"))
    local action = assert(settingsButton("Baganator"))
    assert(status.width >= status:GetUnboundedStringWidth())
    assert(status.points.TOPLEFT[3] == version.points.TOPLEFT[3])
    assert(-version.points.TOPLEFT[4] >= -status.points.TOPLEFT[4] + status:GetStringHeight())
    assert(status.points.TOPLEFT[3] + status.width < slash.points.TOPLEFT[3])
    assert(slash.points.TOPLEFT[3] + slash.width < action.points.TOPLEFT[3])
    local questDescription = assert(findText(row("Questie"), "地图标记与任务追踪"))
    local toggleTop = row("Questie").height - toggle.points.BOTTOMLEFT[4] - toggle:GetHeight()
    assert(toggleTop > -questDescription.points.TOPLEFT[4] + questDescription:GetStringHeight())
    local last = assert(row("EasyMarks Forever 简体中文补丁"))
    assert(-last.points.TOPLEFT[4] + last.height <= last.parent.height, "bottom row fits in scroll child")
end
assertLayout()
local scroll = assert(row("Baganator").parent.parent)
scroll:SetWidth(430)
scroll.scripts.OnSizeChanged(scroll, 430)
assertLayout()
local wrappedRow = assert(row("无限副本手册"))
local detail = assert(findText(wrappedRow, "副本、任务、专业和各资料模块的设置"))
assert(detail:GetStringHeight() > 18 and detail.wordWrap, "long Chinese description must wrap")
assert(-detail.points.TOPLEFT[4] + detail:GetStringHeight() <= wrappedRow.height)
local headers
for _, frame in ipairs(overview.children) do
    if findText(frame, "状态 / 版本") then headers = frame end
end
assert(headers)
local metaHeader, slashHeader = findText(headers, "状态 / 版本"), findText(headers, "聊天命令")
assert(metaHeader.points.TOPLEFT[3] + metaHeader.width < slashHeader.points.TOPLEFT[3])

local search
for _, frame in ipairs(overview.children) do if frame.kind == "EditBox" then search = frame end end
assert(search)
search:SetText("任务悬浮提示")
assert(row("Questie").shown and toggle:IsVisible() and not row("QuestieTrace").shown)
search:SetText("/tc2")
assert(row("ThreatClassic2").shown and not toggle:IsVisible())
pages.hawk = true
search:SetText("/hawk")
assert(row("召唤雄鹰计时").shown and not row("TinyUI 饰品条").shown)
assert(hasText("召唤雄鹰计时", "/hawk") and settingsButton("召唤雄鹰计时").enabled)
search:SetText(" /BMM ")
assert(row("BasicMinimap").shown and not row("Details!").shown)
search:SetText("/details options")
assert(row("Details!").shown and not row("BasicMinimap").shown and opened == nil)
search:SetText(" BAGANATOR ")
assert(row("Baganator").shown and not row("Details!").shown)
search:SetText("简体中文补丁")
assert(not row("Baganator").shown and row("ProcDoc 简体中文补丁").shown)
search:SetText("unmatched-addon-name")
assert(not row("Baganator").shown and not row("ProcDoc 简体中文补丁").shown)
search:SetText("")
assert(row("Baganator").shown and row("Details!").shown)
local list = row("Baganator").parent
for _, label in ipairs({"战斗与团队", "任务与地图", "界面与聊天", "背包与交易", "简中补丁"}) do
    assert(findText(list, label).shown, label)
end
local function selectCategory(label)
    filter.scripts.OnClick(filter)
    menuOptions[label].activate()
    assert(menuOptions[label].selected() and filter.text == label)
end
scroll:SetVerticalScroll(320)
selectCategory("背包与交易")
assert(scroll.scrollPosition == 0)
assert(row("Baganator").shown and row("Bulk Goods").shown)
assert(not row("Questie").shown and not row("TipTac").shown and not row("TipTac 简体中文补丁").shown)
assert(findText(list, "背包与交易").shown and not findText(list, "简中补丁").shown)

search:SetText("/questie")
assert(not row("Questie").shown and findText(list, "此分类没有匹配的插件").shown)
assert(not findText(list, "背包与交易").shown, "empty categories must not leave headers")
selectCategory("任务与地图")
assert(search:GetText() == "/questie" and row("Questie").shown and not row("BasicMinimap").shown)
search:SetText("")
assert(row("BasicMinimap").shown and not row("Baganator").shown)
selectCategory("简中补丁")
assert(row("TipTac 简体中文补丁").shown and not row("TipTac").shown)
selectCategory("全部分类")
assert(row("TipTac 简体中文补丁").shown and row("TipTac").shown and row("Baganator").shown)
assertLayout()
local function selectState(label)
    stateFilter.scripts.OnClick(stateFilter)
    menuOptions[label].activate()
    assert(menuOptions[label].selected() and stateFilter.text == label)
end

search:SetText("任务清理")
assert(row("QuestItemCleaner").shown and not row("Questie").shown)
search:SetText("背包 整合")
assert(row("Baganator").shown and not row("Syndicator").shown)
search:SetText("仇恨表")
assert(row("ThreatClassic2").shown and not row("DBM").shown)
installed.ShadowedUnitFrames, loaded.ShadowedUnitFrames, enabled.ShadowedUnitFrames = true, true, true
search:SetText("目标头像")
assert(row("Shadowed Unit Frames").shown)
search:SetText("聊天增强")
enabled.Chattynator = true
refresh()
assert(row("Chattynator").shown and not row("ChatForever").shown)
search:SetText("")

loaded.OpenMap = nil
loaded.BlizzMove, blocked.BlizzMove = nil, true
selectState("已启用")
assert(row("Questie").shown and row("OpenMap").shown and not row("DBM").shown)
assert(not row("TinyUI 饰品条").shown)
selectState("已禁用")
assert(row("DBM").shown and not row("Questie").shown and not row("TinyUI 饰品条").shown)
selectState("未加载")
assert(row("DBM").shown and row("OpenMap").shown and row("BlizzMove").shown and not row("Questie").shown)
assert(not row("TipTac").shown, "uninstalled add-ons do not match installed status filters")
local disabledButton = settingsButton("DBM")
disabledButton.scripts.OnEnter(disabledButton)
assert(GameTooltip.text == "此插件在当前角色已禁用")
disabledButton.scripts.OnLeave(disabledButton)
selectState("全部状态")
selectCategory("任务与地图")
selectState("未加载")
assert(row("OpenMap").shown and not row("BlizzMove").shown)
selectState("全部状态")
selectCategory("全部分类")

local function favorite(title)
    for _, child in ipairs(assert(row(title)).children) do
        if child.kind == "Button" and (child.text == "☆" or child.text == "★") then return child end
    end
end
local function countSummary(frame)
    for _, child in ipairs(frame.children) do
        if child.kind == "FontString" and child.text and child.text:find("个独立插件", 1, true) then
            return child.text
        end
    end
end
local trinkets, bag = assert(row("TinyUI 饰品条")), assert(row("Baganator"))
local beforeFavorites = assert(countSummary(overview))
assert(beforeFavorites:find("4 项内置功能", 1, true))
scroll:SetVerticalScroll(320)
local trinketsFavorite, bagFavorite = assert(favorite("TinyUI 饰品条")), assert(favorite("Baganator"))
trinketsFavorite.scripts.OnClick(trinketsFavorite)
bagFavorite.scripts.OnClick(bagFavorite)
assert(TinyUIDB.favorites["page:trinkets"] and TinyUIDB.favorites["addon:Baganator"])
assert(trinketsFavorite.text == "★" and bagFavorite.text == "★")
assert(findText(list, "常用").shown)
assert(scroll.scrollPosition == 0 and countSummary(overview) == beforeFavorites)
assert(trinkets.points.TOPLEFT[4] > findText(list, "战斗与团队").points.TOPLEFT[4])
assert(bag.points.TOPLEFT[4] > findText(list, "战斗与团队").points.TOPLEFT[4])
assert(row("TinyUI 饰品条") == trinkets and row("Baganator") == bag)
local function labeledRow(listFrame, label)
    for _, candidate in ipairs(listFrame.children) do
        if candidate.kind == "Frame" and findText(candidate, label) then return candidate end
    end
end
local rebuilt = widget("Frame")
build(rebuilt)()
local rebuiltList
for _, child in ipairs(rebuilt.children) do
    if child.kind == "ScrollFrame" then rebuiltList = child.children[1] end
end
local rebuiltBag = assert(labeledRow(rebuiltList, "Baganator"))
assert(rebuiltBag.points.TOPLEFT[4] > findText(rebuiltList, "战斗与团队").points.TOPLEFT[4])
assert(countSummary(rebuilt) == beforeFavorites)
search:SetText("饰品")
assert(trinkets.shown and not bag.shown and findText(list, "常用").shown)
search:SetText("")
selectCategory("背包与交易")
assert(bag.shown and not trinkets.shown)
selectCategory("全部分类")
trinketsFavorite.scripts.OnClick(trinketsFavorite)
bagFavorite.scripts.OnClick(bagFavorite)
assert(not TinyUIDB.favorites["page:trinkets"] and not TinyUIDB.favorites["addon:Baganator"])
assert(not findText(list, "常用").shown and bagFavorite.text == "☆")

pages.minimap, pages.general, pages.skills, pages.tinyperf = true, true, true, true
installed.TinySkills, loaded.TinySkills, enabled.TinySkills = true, true, true
installed.TinyPerf, loaded.TinyPerf, enabled.TinyPerf = true, true, true
SlashCmdList.TINYSKILLS = function(arg) opened = {"TinySkills", arg} end
SlashCmdList.TINYPERF = function(arg) opened = {"TinyPerf", arg} end
refresh()
for _, spec in ipairs({
    {"小地图按钮", "minimap"}, {"通用设置", "general"}, {"TinySkills", "skills"}, {"TinyPerf", "tinyperf"}
}) do
    closed = false
    click(spec[1])
    assert(not closed and opened[1] == "TinyUI" and opened[2] == spec[2])
end
pages.skills, pages.tinyperf = nil, nil
click("TinySkills")
assert(closed and opened[1] == "TinySkills" and opened[2] == "")
click("TinyPerf")
assert(closed and opened[1] == "TinyPerf" and opened[2] == "")

print("PASS overview settings, Questie toggle, alias search, categories, statuses, favorites, CJK layout and scroll extent")
