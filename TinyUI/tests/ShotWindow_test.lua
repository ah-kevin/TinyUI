-- Run from TinyUI with Lua 5.1: lua tests/ShotWindow_test.lua
local frames, now, spellRead
local methods = {}

function CreateFrame()
    local frame = setmetatable({ events = {}, scripts = {}, shown = true }, { __index = methods })
    frames[#frames + 1] = frame
    return frame
end

function methods:RegisterEvent(event) self.events[event] = true end
function methods:RegisterUnitEvent(event) self:RegisterEvent(event) end
function methods:UnregisterEvent(event) self.events[event] = nil end
function methods:UnregisterAllEvents() self.events = {} end
function methods:SetScript(script, handler) self.scripts[script] = handler end
function methods:HookScript(script, handler) self.scripts[script] = handler end
function methods:CreateTexture() return CreateFrame() end
function methods:CreateFontString() return CreateFrame() end
function methods:GetWidth() return self.width or 240 end
function methods:SetWidth(width) self.width = width end
function methods:SetShown(shown) self.shown = shown end
function methods:IsShown() return self.shown end
function methods:Show() self:SetShown(true) end
function methods:Hide() self:SetShown(false) end

for _, name in ipairs({
    "ClearAllPoints", "SetAllPoints", "SetAlpha", "SetColorTexture", "SetPoint", "SetText", "SetTextColor",
}) do
    methods[name] = function() end
end

local function fire(event, ...)
    for _, frame in ipairs(frames) do
        if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
end

local function registered(event)
    for _, frame in ipairs(frames) do
        if frame.events[event] then return true end
    end
    return false
end

local function advance(time)
    now = time
    for _, frame in ipairs(frames) do
        if frame:IsShown() and frame.scripts.OnUpdate then frame.scripts.OnUpdate(frame) end
    end
end

local function close(actual, expected, label)
    assert(type(actual) == "number" and math.abs(actual - expected) < 0.00001,
        label .. ": expected " .. expected .. ", got " .. tostring(actual))
end

DEFAULT_CHAT_FRAME = { AddMessage = function() end }
function GetTime() return now end
function GetNetStats() return 0, 0, 40, 100 end
function UnitAttackSpeed() return 2, nil, 2.8 end
function InCombatLockdown() return false end

local function loadShotWindow(class, saved, standaloneLoaded)
    frames, now, spellRead = {}, 10, nil
    TinyUIShotWindowDB = saved
    SlashCmdList = {}
    TinyUI = { RegisterPage = function() end }
    SwingTimerRangedFrame = { StatusBar = CreateFrame() }
    UnitClass = function() return class, class end
    C_AddOns = {
        IsAddOnLoaded = function(addon) return addon == "ShotWindow" and standaloneLoaded == true end,
    }
    C_Spell = {
        IsAutoRepeatSpell = function(spellID)
            spellRead = spellID
            return false
        end,
    }

    local private = {}
    for _, file in ipairs({ "Clock", "Styles", "Displays", "Settings" }) do
        assert(loadfile("ShotWindow/" .. file .. ".lua"))("TinyUI", private)
    end
    fire("PLAYER_LOGIN")
    fire("PLAYER_ENTERING_WORLD")
    return private.ShotWindow
end

for class, spellID in pairs({ HUNTER = 75, MAGE = 5019, PRIEST = 5019, WARLOCK = 5019 }) do
    local ns = loadShotWindow(class)
    assert(ns.HasShot(), class .. " must support the shot clock")
    assert(spellRead == spellID, class .. " must check the correct auto-repeat spell")
    assert(registered("PLAYER_SWING"), class .. " must listen for swings")
end

local ns = loadShotWindow("HUNTER")
assert(TinyUIShotWindowDB.enabled == true, "the character setting must default to enabled")
assert(ns.activeStyle == nil, "the active style must default to Blizzard")
close(ns.Lead(), 0.6, "aim window plus world latency")
ns.DB().latency = false
ns.DB().extraLead = 50
close(ns.Lead(), 0.55, "manual lead without latency")
ns.DB().latency = true
ns.DB().extraLead = 0

local state = {}
fire("PLAYER_SWING", 2.8, 1)
ns.ClockState(state)
assert(state.t == nil and state.parity == 0, "melee swing must not start a ranged clock")
fire("START_AUTOREPEAT_SPELL")
fire("PLAYER_SWING", 2.8, 2)
advance(11)
assert(ns.ClockState(state) == state)
close(state.t, 1, "ranged swing elapsed time")
assert(state.parity == 1 and not state.lit)
fire("PLAYER_STARTED_MOVING")
advance(12.4)
ns.ClockState(state)
assert(state.lit and state.clipping, "moving through the wind-up must show clipping")
advance(12.9)
ns.ClockState(state)
assert(state.waiting and state.waitKind == "late", "auto-repeat must keep the expired zone lit")
advance(13.3)
fire("PLAYER_SWING", 2.8, 2)
ns.ClockState(state)
assert(not state.waiting and state.parity == 0, "a new shot must restart the clock")
close(state.lateBy, 0.5, "delay measured from 12.8 instead of the first frame after expiration")
now = 16.42
fire("PLAYER_SWING", 2.8, 2)
close(ns.ClockState(state).lateBy, 0.32, "swing event before the first expired frame")
now = 19.25
fire("PLAYER_SWING", 2.8, 2)
assert(not ns.ClockState(state).lateBy, "ignore normal jitter")
advance(30)
assert(not ns.ClockState(state).waiting, "a long frame stall must respect the original wait cap")
fire("PLAYER_SWING", 2.8, 2)
assert(not ns.ClockState(state).lateBy)
fire("STOP_AUTOREPEAT_SPELL")
now = 33.2
fire("PLAYER_SWING", 2.8, 2)
assert(not ns.ClockState(state).lateBy, "stopped shots cannot create a late reading")

ns.SetEnabled(false)
assert(not registered("PLAYER_SWING") and not registered("START_AUTOREPEAT_SPELL"))
assert(TinyUIShotWindowDB.enabled == false and not ns.HasShot(), "disabling must take effect immediately")
ns.SetEnabled(true)
assert(TinyUIShotWindowDB.enabled == true and ns.HasShot(), "re-enabling must take effect immediately")

-- Exercise the aliases against two distinct per-character save tables.
local saved = TinyUIShotWindowDB
assert(SLASH_TINYUISHOTWINDOW1 == "/shotwindow" and SLASH_TINYUISHOTWINDOW2 == "/shotwin")
SlashCmdList.TINYUISHOTWINDOW("window 0.11")
SlashCmdList.TINYUISHOTWINDOW("window 2")
SlashCmdList.TINYUISHOTWINDOW("latency")
assert(saved.window == 0.11 and not saved.latency)
ns = loadShotWindow("MAGE")
assert(ns.DB().window == 0.5 and ns.DB().latency, "new character must start with clean defaults")
ns = loadShotWindow("HUNTER", saved)
assert(ns.DB().window == 0.11 and not ns.DB().latency)
saved.dispPos = { 23, 41 }
ns.Reset()
assert(saved.window == 0.5 and saved.latency and saved.dispPos[1] == 23)
fire("START_AUTOREPEAT_SPELL")
assert(ns.ClockState(state).waitKind == "first")
fire("STOP_AUTOREPEAT_SPELL")
assert(not ns.ClockState(state).waiting)
for _, frame in ipairs(frames) do assert(not frame.scripts.OnUpdate, "idle clock should stop") end
ns = loadShotWindow("HUNTER", { enabled = false })
assert(not ns.HasShot() and TinyUIShotWindowDB.enabled == false, "saved false must survive login")
ns = loadShotWindow("ROGUE")
assert(not ns.HasShot() and spellRead == nil, "classes without a ranged shot must remain inactive")
assert(not registered("PLAYER_SWING") and not registered("START_AUTOREPEAT_SPELL"),
    "classes without a ranged shot must not register shot events")

ns = loadShotWindow("HUNTER", nil, true)
assert(not ns.HasShot() and spellRead == nil, "the standalone addon must take precedence")
assert(not registered("PLAYER_SWING") and not registered("START_AUTOREPEAT_SPELL"),
    "the embedded clock must not start alongside the standalone addon")
assert(not SlashCmdList.TINYUISHOTWINDOW, "do not claim standalone commands")
ns.SetEnabled(true)
assert(not ns.HasShot() and not registered("PLAYER_SWING"), "enabling must respect the standalone addon")

ns.Simulate(state, 3.65, 0, 2, 0.5)
assert(state.lit and state.clipping and state.moving, "the preview must simulate clipping")
ns.Simulate(state, 4.3, 0, 2, 0.5)
assert(state.waiting and state.waitKind == "late" and not state.moving, "the preview must simulate a late shot")
ns.Simulate(state, 4.8, 0, 2, 0.5)
assert(not state.waiting and not state.clipping, "the preview must resume after the late shot")
close(state.lateBy, 0.6, "preview's late-shot delay")

print("ShotWindow tests passed")
