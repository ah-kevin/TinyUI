-- Run from TinyUI with Lua 5.1
local methods, checks, buttons = {}, {}, {}
local login, build, menu, opened, toggles
function CreateFrame(kind, name)
    local frame = setmetatable({shown = true, enabled = true}, {__index = methods})
    if name then _G[name] = frame end
    if kind == "CheckButton" then checks[#checks + 1] = frame end
    if kind == "Button" and not name then buttons[#buttons + 1] = frame end
    return frame
end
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
    "SetHighlightTexture","SetHitRectInsets","SetText","SetTextColor","SetFontString",
    "SetJustifyH","SetJustifyV","SetWordWrap","SetAlpha","SetWidth","SetHeight"}) do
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
    assert(lib == "LibDBIcon-1.0")
    return {IsRegistered = function(_, name) return name == "DBM" or name == "Questie" end}
end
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
    sizeControl.text = "中"
    checks, buttons = {}, {}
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
    assert(loadfile("Minimap.lua"))("TinyUI")
    login:OnEvent("PLAYER_LOGIN")
    local refresh = build(CreateFrame("Frame"))
    refresh()
    assert(#checks == 6 and #buttons == 6)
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
assert(not checks[6].enabled and buttons[6].unavailableReason == "未安装")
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
print("Minimap tests passed")
