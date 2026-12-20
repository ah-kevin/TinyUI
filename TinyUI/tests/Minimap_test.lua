-- Run from TinyUI with Lua 5.1
local methods, checks, buttons = {}, {}, {}
local search, scroll, page, private, tabs, registry, profile
local login, build, menu, opened, toggles
function CreateFrame(kind, name, parent)
    local frame = setmetatable({shown = true, enabled = true, parent = parent}, {__index = methods})
    if name then _G[name] = frame end
    if kind == "CheckButton" then checks[#checks + 1] = frame end
    if kind == "EditBox" then search = frame end
    if kind == "ScrollFrame" then scroll = frame end
    if kind == "Button" and not name and parent then
        local bucket = parent == page and tabs or buttons
        bucket[#bucket + 1] = frame
    end
    return frame
end
function methods:SetScrollChild(child) self.child = child end
function methods:SetVerticalScroll(v) self.scroll = v end
function methods:GetVerticalScroll() return self.scroll or 0 end
function methods:SetAutoFocus() end
function methods:SetText(text) self.text = text end
function methods:GetText() return self.text end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:SetHeight(h) self.height = h end
function methods:SetCheckedTexture(icon) self.checkedIcon = icon end
function methods:SetDisabledCheckedTexture(icon) self.inactiveIcon = icon end
function methods:SetVertexColor(...) self.tint = {...} end
function methods:RegisterEvent(event) if event == "PLAYER_LOGIN" then login = self end end
function methods:SetScript(key, fn) self[key] = fn end
function methods:HookScript(key, fn)
    local previous = self[key]
    self[key] = function(...)
        if previous then previous(...) end
        fn(...)
    end
end
function methods:SetSize(w,h) self.width, self.height = w,h end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:SetPoint(point, _, _, x, y) self[point] = {x,y} end
function methods:GetPoint() if self.TOPLEFT then return "TOPLEFT" end end
function methods:GetFrameLevel() return 5 end
function methods:GetStringWidth() return 32 end
function methods:SetShown(v) self.shown = v end
function methods:Hide() self.shown = false end
function methods:Show() self.shown = true end
function methods:SetEnabled(v) self.enabled = v end
function methods:IsEnabled() return self.enabled end
function methods:SetChecked(v) self.checked = v end
function methods:GetChecked() return self.checked end
function methods:CreateTexture() return CreateFrame("Texture") end
function methods:CreateFontString() return CreateFrame("FontString") end
for _, method in ipairs({"SetTexture","SetAllPoints","SetColorTexture","SetTexCoord","ClearAllPoints",
    "UnregisterEvent","SetFrameStrata","SetFrameLevel","RegisterForClicks","RegisterForDrag",
    "SetHighlightTexture","SetHitRectInsets","SetTextColor","SetFontString",
    "SetJustifyH","SetJustifyV","SetWordWrap","SetAlpha","SetWidth"}) do
    methods[method] = function() end
end
local missing, version, shape = {}, "1.4.14", "SQUARE"
local disabled, absent = {}, {}
function UnitGUID(unit) assert(unit == "player"); return "Player-TEST" end
Enum = {AddOnEnableState = {None = 0}}
C_AddOns = {
    DoesAddOnExist = function(name) return not absent[name] end,
    GetAddOnEnableState = function(name, guid)
        assert(guid == "Player-TEST")
        return disabled[name] and 0 or 2
    end,
    IsAddOnLoaded = function(name) return true, not missing[name] end,
    GetAddOnMetadata = function() return version end,
}
AddonCompartmentFrame = {RegisterAddon = function(_, entry) menu = entry end}
function GetMinimapShape() return shape end
function hooksecurefunc(frame, key, fn) frame:HookScript(key, fn) end
C_Timer = {After = function(delay, fn) assert(delay == 0); fn() end}
TinyUI = {
    RegisterPage = function(id, title, fn)
        assert(id == "minimap" and title == "小地图按钮")
        build = fn
    end,
    OpenPage = function(id) opened = id end,
    Close = function() end,
    Toggle = function() opened = "tiny" end,
}
assert(loadfile("Widgets.lua"))("TinyUI", {})
local experience = {db = {global = {minimap = {hide = true}}}, MinimapButton = CreateFrame("Button","ExperienceForeverMinimapButton")}
function LibStub(lib)
    if lib == "AceAddon-3.0" then
        return {GetAddon = function(_, name) assert(name == "ExperienceForever"); return experience end}
    end
    if lib == "LibFroznFunctions-1.0" and profile then
        return { GetDbFromLibAceDB = function(_, key)
            assert(key == "TipTac_Config")
            return {profile = profile}
        end }
    end
    if lib == "LibDBIcon-1.0" then return registry end
end
local function newRegistry()
    local lib = { icons = {}, enumerations = 0 }
    function lib:GetButtonList()
        self.enumerations = self.enumerations + 1
        local names = {}
        for k in pairs(self.icons) do table.insert(names, k) end
        return names
    end
    function lib:IsRegistered(name) return self.icons[name] ~= nil end
    function lib:GetMinimapButton(name) return self.icons[name] end
    function lib:Show(name) self.icons[name]:Show() end
    function lib:Hide(name) self.icons[name]:Hide() end
    function lib.RegisterCallback(owner, event, fn)
        assert(event == "LibDBIcon_IconCreated" and not lib.callback)
        lib.callback, lib.owner = fn, owner
    end
    function lib.UnregisterCallback(owner, event)
        assert(owner == lib.owner and event == "LibDBIcon_IconCreated")
        lib.callback = nil
    end
    function lib:add(name, db)
        local button = CreateFrame("Button", "LibDBIcon10_" .. name)
        button.db = db
        button:SetShown(not (db and db.hide))
        self.icons[name] = button
        if self.callback then self.callback("LibDBIcon_IconCreated", button, name) end
        return button
    end
    lib:add("DBM", {})
    lib:add("Questie", {})
    return lib
end
registry = newRegistry()
DBM_MinimapIcon = {hide = false, showInCompartment = true}
DBM = {ToggleMinimapButton = function() DBM_MinimapIcon.hide = not DBM_MinimapIcon.hide end}
Questie = {db = {profile = {minimap = {hide = true}, enableMiniMapIcons = true}}}
QuestieLoader = {ImportModule = function(_, name)
    assert(name == "MinimapIcon")
    return {Toggle = function(show) Questie.db.profile.minimap.hide = not show end}
end}
ForeverBestiaryPetHunterDB = {opts = {minimap = true}}
ForeverBestiaryDB = {opts = {minimap = true}}
CreateFrame("Button","FBPetHunterMinimapButton")
toggles = 0
SlashCmdList = {
    QUESTITEMCLEANER = function(arg)
        if arg == "" then opened = "qi"; return end
        assert(arg == "minimap")
        toggles = toggles + 1
        QuestItemCleanerDB.minimapHidden = not QuestItemCleanerDB.minimapHidden
        QuestItemCleanerMinimapButton:SetShown(not QuestItemCleanerDB.minimapHidden)
    end,
    FBPETHUNTER = function(arg)
        assert(arg == "minimap")
        local opts = ForeverBestiaryPetHunterDB.opts
        opts.minimap = not opts.minimap
    end,
}
QIC_L = {btn_minimap_size_med = "中", btn_minimap_size_hidden = "隐藏", btn_minimap_size_small = "小"}
local sizeControl = {GetText = function(self) return self.text end, SetText = function(self, text) self.text = text end}
QuestItemCleanerFrame = {GetChildren = function() return {}, sizeControl end, IsVisible = function() return false end}
local function reload()
    if page then page:OnHide() end
    sizeControl.text = "中"
    checks, buttons, tabs, private = {}, {}, {}, {}
    page = CreateFrame("Frame")
    Minimap = CreateFrame("Frame")
    Minimap:SetSize(160,160)
    local button = CreateFrame("Button","QuestItemCleanerMinimapButton")
    button.bgMask = button:CreateTexture()
    local icon, bg = button:CreateTexture(), button:CreateTexture()
    function button:GetRegions() return icon, bg end
    function icon:GetDrawLayer() return "ARTWORK" end
    function bg:GetDrawLayer() return "BACKGROUND" end
    function icon:GetNumMaskTextures() return 1 end
    bg.GetNumMaskTextures = icon.GetNumMaskTextures
    bg:SetPoint("TOPLEFT")
    function button:OnDragStop() QuestItemCleanerDB.minimapAngle = 90 end
    for _, file in ipairs({"Minimap.lua", "MinimapButtons.lua", "MinimapSettings.lua"}) do
        assert(loadfile(file))("TinyUI", private)
    end
    login:OnEvent("PLAYER_LOGIN")
    local refresh = build(page)
    refresh()
    assert(#checks >= 6 and #buttons == #checks)
    return button, icon, bg, refresh
end
local function set(index, show)
    local check = checks[index]
    assert(check.enabled)
    check:SetChecked(show)
    check:OnClick("LeftButton")
    assert(check.checked == show)
end
TinyUIDB = {minimapAngle = 45}
QuestItemCleanerDB = {minimapAngle = 45, minimapSize = "large", minimapHidden = true}
local button, icon, bg, refresh = reload()
assert(sizeControl.text == "隐藏")
assert(not button.shown and toggles == 0 and button.width == 38 and icon.width == 32)
assert(bg.TOPLEFT[1] == 4 and button.bgMask.TOPLEFT[1] == 4)
assert(math.abs(button.CENTER[1]-80) < .01 and math.abs(TinyUIMinimapButton.CENTER[1]-84) < .01)
Minimap:SetSize(200,200)
Minimap:OnSizeChanged()
assert(math.abs(button.CENTER[1]-100) < .01)
shape = "ROUND"
Minimap:SetMaskTexture()
assert(math.abs(button.CENTER[1]-70.71) < .01)
set(2,true)
set(2,true)
assert(toggles == 1 and button.shown)
button:OnDragStop()
assert(button.CENTER[2] == 100)
buttons[2]:OnClick()
assert(opened == "qi")
set(1,false)
set(2,false)
set(4,false)
assert(not ForeverBestiaryPetHunterDB.opts.minimap and ForeverBestiaryDB.opts.minimap)
local shared = experience.db
experience.db = {global = {minimap = {hide = true}}}
set(3,true)
assert(shared.global.minimap.hide and experience.MinimapButton.shown)
set(5,false)
assert(DBM_MinimapIcon.hide and DBM_MinimapIcon.showInCompartment)
set(6,true)
assert(not Questie.db.profile.minimap.hide and Questie.db.profile.enableMiniMapIcons)
disabled.QuestItemCleaner = true
absent.Questie = true
missing.ForeverBestiaryPetHunter = true
refresh()
assert(not checks[4].enabled and not buttons[4].enabled and buttons[4].unavailableReason == "未加载")
assert(not checks[2].enabled and buttons[2].unavailableReason == "已禁用")
assert(not checks[6]:IsVisible() and not buttons[6]:IsVisible(), "removed addons leave the list")
local _, reason = private.MinimapButtons.State(checks[6].parent.entry)
assert(reason == "未安装", "stale buttons cannot operate on an uninstalled addon")
absent.Questie = nil
disabled.QuestItemCleaner = nil
QuestItemCleanerDB.minimapSize = "small"
button, icon = reload()
assert(not button.shown and not TinyUIMinimapButton.shown and toggles == 2)
assert(button.width == 24 and icon.width == 18 and button.CENTER[2] == 80)
menu.func()
assert(opened == "tiny")
set(1,true)
assert(TinyUIMinimapButton.shown and TinyUIDB.minimapAngle == 45)
buttons[1]:OnClick()
assert(opened == "overview")
version = "1.5.0"
button = reload()
assert(button.shown and not button.width and sizeControl.text == "中")

-- Entries discovered by LibDBIcon are keyed by the registration, not folder,
-- label or list position. A known dual-path launcher must have just one row.
local function find(id)
    local found
    for _, check in ipairs(checks) do
        local row = check.parent
        if row:IsVisible() and (row.entry.name == id or row.entry.broker == id) then
            assert(not found, "duplicate row: " .. id)
            found = row
        end
    end
    return found
end
local function change(id, show)
    local row = assert(find(id), id)
    assert(row.check:IsVisible() and row.check.enabled, "disabled: " .. id)
    row.check:SetChecked(show)
    row.check:OnClick()
    assert(private.MinimapButtons.State(row.entry) == show, "write: " .. id)
end
local function query(value)
    search:SetText(value)
    search:OnTextChanged()
end
local function selectTab(text)
    for _, tab in ipairs(tabs) do
        if tab.text == text then tab:OnClick(); return end
    end
    error(text)
end
assert(find("DBM") == find("DBM-Core"))
local saved = {hide = false, minimapPos = 83, lock = true, showInCompartment = true}
local extra = registry:add("UnrelatedRegistration", saved)
assert(find("UnrelatedRegistration") and scroll.child.height > scroll.height)
local total = #checks
change("UnrelatedRegistration", false)
assert(saved.hide and not extra.shown and saved.minimapPos == 83 and saved.lock and saved.showInCompartment)
assert(#checks == total, "do not allocate more rows on each change")
local calls = registry.enumerations
scroll:SetVerticalScroll(200)
query("unrelated")
assert(scroll.scroll == 0 and find("UnrelatedRegistration") and not find("TinyUI"))
selectTab("已显示")
assert(not find("UnrelatedRegistration"))
selectTab("已隐藏")
assert(find("UnrelatedRegistration"))
assert(calls == registry.enumerations, "filtering must not re-enumerate the library")
change("UnrelatedRegistration", true)
assert(not find("UnrelatedRegistration") and extra.shown and not saved.hide)
selectTab("全部")
query("任务 清理")
assert(find("QuestItemCleaner") and not find("TinyUI"))
query("")
local noDB = registry:add("NoSettings")
noDB.dataObject = { OnClick = function() error("must never fire unknown launchers") end }
local readOnly = find("NoSettings")
assert(not readOnly.check:IsVisible() and not readOnly.open:IsVisible())
assert(not private.MinimapButtons.SetShown(readOnly.entry, false) and noDB.shown)
Settings = {
    GetCategory = function(name) if name == "NoSettings" then return {} end end,
    OpenToCategory = function(name) opened = name end,
}
selectTab("全部")
assert(readOnly.open:IsVisible())
readOnly.open:OnClick()
assert(opened == "NoSettings")
local broken = registry:add("Broken", { hide = false })
local hide = registry.Hide
function registry:Hide(name) error("storage unavailable") end
assert(not private.MinimapButtons.SetShown(find("Broken").entry, false))
assert(broken.shown and not broken.db.hide, "a failed operation keeps the previous preference")
registry.Hide = hide
page:OnHide()
assert(not registry.callback)
registry:add("WhileHidden", {hide = true})
assert(not find("WhileHidden"))
local _, _, _, refreshPage = reload()
assert(find("WhileHidden") and find("UnrelatedRegistration"))
local old = registry
page:OnHide()
registry = nil
reload()
assert(not find("WhileHidden") and find("TinyUI"))
registry = old
page:OnEvent("ADDON_LOADED", "OtherAddon")
assert(find("WhileHidden") and registry.callback)
registry:add("GoodRange", {hide = false})
registry:add("DungeonsForever", {hide = true})
local rangeDB = registry.icons.GoodRange.db
change("GoodRange", false)
change("DungeonsForever", true)
assert(rangeDB.hide and not registry.icons.DungeonsForever.db.hide)
registry.icons.GoodRange.db = {hide = false}
refreshPage = select(4, reload())
assert(find("GoodRange").check.checked and rangeDB.hide, "read the current database after profile switches")

local function nativeToggle(name, owner, field)
    SlashCmdList[name] = function(arg)
        assert(arg == "minimap")
        owner[field] = not owner[field]
    end
end
ProcDocDB = {globalVars = {minimapHide = true}}
nativeToggle("PROCDOC", ProcDocDB.globalVars, "minimapHide")
LueurDB = {minimap = {hide = false}}
nativeToggle("LUEUR", LueurDB.minimap, "hide")
NytheraFontsDB = {minimap = {hide = false}}
nativeToggle("NYTHERAFONTS", NytheraFontsDB.minimap, "hide")
LueurMinimapButton = {}
NytheraFontsMinimapButton = {}
GearInsightForever = {db = {minimap = {hide = true}}, MinimapButton = {}}
function GearInsightForever.SetMinimapShown(on) GearInsightForever.db.minimap.hide = not on end
profile = {showMinimapIcon = false}
local oldProfile = profile
TipTac = {ApplyConfig = function() registry.icons.TipTac.db.hide = not profile.showMinimapIcon end}
LeaPlusDB = {hide = true, ShowMinimapIcon = "Off"}
SlashCmdList.Leatrix_Plus = function(arg) assert(arg == ""); opened = "ltp" end
for _, key in ipairs({"TipTac", "Leatrix_Plus", "GearInsight_Forever"}) do registry:add(key, {}) end
change("ProcDoc", true)
assert(not ProcDocDB.globalVars.minimapHide)
change("NytheraFonts", false)
change("Lueur", false)
registry:add("Lueur", LueurDB.minimap)
change("Lueur", true)
change("GearInsight_Forever", true)
assert(not GearInsightForever.db.minimap.hide)
profile = {showMinimapIcon = false}
change("TipTac", true)
assert(profile.showMinimapIcon and not oldProfile.showMinimapIcon and not registry.icons.TipTac.db.hide)
local ltp = find("Leatrix_Plus")
assert(not ltp.check:IsVisible() and not private.MinimapButtons.SetShown(ltp.entry, true))
ltp.open:OnClick()
assert(opened == "ltp" and LeaPlusDB.hide and LeaPlusDB.ShowMinimapIcon == "Off")
local world = {enabled = true, db = {minimapButton = false}}
world.RefreshLauncher = function() world.applied = world.db.minimapButton end
OpenMap = {GetModule = function(_, name) assert(name == "worldmap"); return world end}
local polar = true
Polestar = {
    Get = function(path) assert(path == "maps.minimapButton"); return polar end,
    Set = function(path, value) assert(path == "maps.minimapButton"); polar = value end,
}
DungeonMapsDB = {minimap = true, minimapButton = {hide = false, angle = 127}}
DungeonMapsMinimapButton = CreateFrame("Button", "DungeonMapsMinimapButton")
PostaForeverDB = {settings = {minimapButton = false}}
SlashCmdList.POSTAFOREVER = function(arg) assert(arg == "options"); opened = "mail" end
Grid2 = {SetMinimapIcon = function(_, v)
    if v ~= "query" then registry.icons.Grid2.db.hide = not v end
    return not registry.icons.Grid2.db.hide
end}
registry:add("Grid2", {})
change("Grid2", false)
change("DungeonMaps", false)
assert(DungeonMapsDB.minimap and DungeonMapsDB.minimapButton.angle == 127 and not DungeonMapsMinimapButton.shown)
change("Polestar", false)
change("OpenMap", true)
assert(world.applied and not polar)
local postal = find("PostaForever")
assert(not postal.check:IsVisible())
postal.open:OnClick()
assert(opened == "mail")
PostaForeverMinimapButton = CreateFrame("Button", "PostaForeverMinimapButton")
PostaForeverDB.settings.minimapButton = true
refreshPage()
change("PostaForever", false)
assert(not PostaForeverMinimapButton.shown and PostaForeverDB.settings.minimapButton == false)
print("PASS minimap: original buttons, LibDBIcon discovery, profiles, lazy loading, filters, native adapters and read-only fallback")
