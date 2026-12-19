-- Run from ExperienceForever_zhCN with the path to the upstream addon as argument 1.
local upstream = arg[1] or "../ExperienceForever"
local guid, login, opened
function UnitGUID() return guid end
function UnitNameUnmodified() return "同名", guid == "A" and "猎人" or "法师" end
function UnitName() return "同名" end
function GetRealmName() return "测试服" end
function GetLocale() return "zhCN" end
function GetCurrentRegion() return 5 end
function UnitClass() return "猎人", "HUNTER" end
function UnitRace() return "兽人", "Orc" end
function UnitFactionGroup() return "Horde" end
function CopyTable(t)
    local copy = {}
    for k, v in pairs(t) do copy[k] = type(v) == "table" and CopyTable(v) or v end
    return copy
end
local function noop() end
function CreateFrame()
    return {
        RegisterEvent = function(self, event) if event == "PLAYER_LOGIN" then login = self end end,
        SetScript = function(self, event, callback) self[event] = callback end,
        UnregisterAllEvents = noop,
    }
end
Settings = { OpenToCategory = function(id) opened = id end }
UIParent = {}
local defaults = { global = {
    barWidth = 600, location = { "TOP", "UIParent", "TOP", 0, -70 },
    slots = { left = { "time", "level", "none" } }, minimap = { hide = false },
    xpPerKill = 0, repLearned = {}, repSamples = {}, showPetBar = true,
} }
local saved = {global = {barWidth = 630, xpPerKill = 65, showPetBar = false}}
local addon, registry, db, mode, copy, shared
local function loadLibrary(path)
    dofile(upstream .. "/Libs/" .. path .. ".lua")
end
local function start(id)
    guid = id
    LibStub = nil
    loadLibrary("LibStub/LibStub")
    loadLibrary("CallbackHandler-1.0/CallbackHandler-1.0")
    loadLibrary("AceDB-3.0/AceDB-3.0")
    loadLibrary("AceConfigRegistry-3.0/AceConfigRegistry-3.0")
    db, registry = LibStub("AceDB-3.0"), LibStub("AceConfigRegistry-3.0")
    local dialog = LibStub:NewLibrary("AceConfigDialog-3.0", 1)
    function dialog:AddToBlizOptions(app, name, parent)
        assert(parent == 10 and name == "配置管理")
        return {}, 11
    end
    shared = db:New(saved, defaults, true)
    local frame = {
        SetWidth = function(self, value) self.width = value end, ClearAllPoints = noop,
        SetPoint = function(self, point, parent, relative, x, y)
            assert(parent == UIParent and point == relative)
            self.point, self.x, self.y = point, x, y
        end,
    }
    addon = {
        db = shared, optionsPage = 10, MainFrame = frame, MinimapButton = { SetShown = noop },
        ApplyFontSettings = noop, UpdateBarTextures = noop, UpdateBarColors = noop,
        UpdateMinimapButtonPosition = noop, UpdateDefaultBarState = noop, Update = noop, Print = noop,
    }
    local patch, options = {}, {args = {}}
    assert(loadfile("Profiles.lua"))("ExperienceForever_zhCN", patch)
    patch.RegisterProfiles(addon, options, registry)
    login:OnEvent("PLAYER_LOGIN")
    if not guid then
        assert(not options.args.manageProfiles)
        guid = "A"
        login:OnEvent("PLAYER_ENTERING_WORLD")
    end
    options.args.manageProfiles.func()
    assert(opened == 11)
    local page = registry:GetOptionsTable("ExperienceForever_zhCN", "dialog", "AceConfigDialog-3.0")
    page.args.back.func()
    assert(opened == 10)
    mode, copy = page.args.mode, page.args.copy.args
end
local function logout()
    db.frame:OnEvent("PLAYER_LOGOUT")
    saved, ExperienceForeverZhCNProfiles = CopyTable(saved), CopyTable(ExperienceForeverZhCNProfiles)
end

start(nil)
assert(not mode.get() and addon.db == shared and not next(ExperienceForeverZhCNProfiles))
mode.set(nil, true)
local a = addon.db.global
assert(a.barWidth == 630 and not a.showPetBar and a.xpPerKill == 0)
a.barWidth, a.slots.left[2], a.minimap.hide = 710, "xp", true
a.location = { "CENTER", "UIParent", "CENTER", 3, 4 }
a.repLearned.foo = 9
mode.set(nil, false)
assert(addon.db == shared and shared.global.slots.left[2] == "level" and not shared.global.minimap.hide)
assert(addon.MainFrame.point == "TOP" and addon.MainFrame.width == 630)
shared.global.barWidth = 650
mode.set(nil, true)
assert(addon.db.global == a and addon.MainFrame.x == 3 and addon.MainFrame.width == 710)
logout()
assert(saved.global.barWidth == 650 and saved.global.xpPerKill == 65)
assert(ExperienceForeverZhCNProfiles.A.global.slots.left[1] == nil)
start("B")
assert(not mode.get() and addon.db.global.barWidth == 650)
mode.set(nil, true)
local b = addon.db.global
b.xpPerKill, b.repLearned.foo, b.repSamples.foo = 42, 5, { 5 }
assert(copy.source.values().A == "同名 猎人" and not copy.source.values().B and copy.apply.disabled())
copy.source.set(nil, "A")
assert(copy.apply.confirm():find("同名 猎人") and b.barWidth == 650)
copy.apply.func()
assert(b.barWidth == 710 and b.slots.left[1] == "time" and b.slots.left[2] == "xp")
assert(b.xpPerKill == 42 and b.repLearned.foo == 5 and b.repSamples.foo[1] == 5)
b.slots.left[2] = "other"
mode.set(nil, false)
logout()
start("A")
assert(mode.get() and addon.db.global.slots.left[2] == "xp" and addon.db.global.repLearned.foo == 9)
assert(addon.MainFrame.point == "CENTER" and addon.MainFrame.y == 4)
copy.source.set(nil, "shared")
assert(copy.apply.confirm():find("共享配置"))
copy.source.set(nil, "B")
copy.apply.func()
assert(addon.db.global.barWidth == 710)
copy.source.set(nil, "shared")
copy.apply.confirm()
copy.apply.func()
assert(addon.db.global.barWidth == 650 and addon.db.global.repLearned.foo == 9)
logout()
start("B")
assert(not mode.get() and addon.db.global.slots.left[2] == "level")
mode.set(nil, true)
assert(addon.db.global.slots.left[2] == "other" and addon.db.global.xpPerKill == 42)
print("PASS shared and personal settings, copy isolation, AceDB logout and character changes")
