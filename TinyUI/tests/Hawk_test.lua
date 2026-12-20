-- Run from TinyUI with Lua 5.1: lua tests/Hawk_test.lua
local addon = assert(loadfile("Hawk.lua"))
local frames, drivers, playerClass, knownSpell, combat, now, summons
local core = assert(loadfile("Core.lua"))
local widgets = assert(loadfile("Widgets.lua"))
local methods = {}

function CreateFrame(kind, name, parent)
    local frame = setmetatable({
        kind = kind, parent = parent, name = name, children = {}, scripts = {},
        events = {}, attributes = {}, shown = true, enabled = true,
    }, { __index = methods })
    frames[#frames + 1] = frame
    if parent then parent.children[#parent.children + 1] = frame end
    if name then _G[name] = frame end
    return frame
end

local function runScript(frame, name, ...)
    if frame.scripts[name] then frame.scripts[name](frame, ...) end
end
function methods:SetCheckedTexture(icon) self.checkedIcon = icon end
function methods:SetDisabledCheckedTexture(icon) self.inactiveIcon = icon end
function methods:SetVertexColor(...) self.tint = {...} end
function methods:SetScript(name, callback) self.scripts[name] = callback end
function methods:GetName() return self.name end
function methods:RegisterEvent(event) self.events[event] = true end
methods.RegisterUnitEvent = methods.RegisterEvent
function methods:UnregisterAllEvents() self.events = {} end
function methods:CreateFontString() return CreateFrame("FontString", nil, self) end
function methods:CreateTexture() return CreateFrame("Texture", nil, self) end
function methods:SetFontString(label) self.label = label end
function methods:SetText(text)
    self.text = text
    if self.label then self.label:SetText(text) end
end
function methods:GetStringWidth() return 100 end
function methods:SetPoint(...) self.point = { ... } end
function methods:GetPoint() return unpack(self.point or {}) end
function methods:ClearAllPoints() self.point = nil end
function methods:SetScale(scale) self.scale = scale end
function methods:GetScale() return self.scale or 1 end
function methods:GetWidth() return self.width or 1600 end
function methods:GetHeight() return 900 end
function methods:GetCenter() return 800, 450 end
function methods:StartMoving() self.moving = true end
function methods:StopMovingOrSizing() self.moving = false end
function methods:SetUserPlaced(value) self.userPlaced = value end
function methods:GetLeft() return self.left end
function methods:GetTop() return self.top end
function methods:SetEnabled(enabled) self.enabled = not not enabled end
function methods:IsEnabled() return self.enabled end
function methods:SetChecked(checked) self.checked = not not checked end
function methods:GetChecked() return self.checked end
function methods:SetMinMaxValues(low, high)
    self.minimum, self.maximum = low, high
    if self.value then self:SetValue(self.value) end
end
function methods:GetMinMaxValues() return self.minimum, self.maximum end
function methods:SetValue(value)
    if self.minimum then value = math.max(self.minimum, math.min(self.maximum, value)) end
    if self.value ~= value then
        self.value = value
        runScript(self, "OnValueChanged", value)
    end
end
function methods:GetValue() return self.value end
function methods:SetAttribute(key, value)
    assert(not combat, "combat lockdown prevents changing the cast button")
    self.attributes[key] = value
end
function methods:GetAttribute(key) return self.attributes[key] end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end

local function notifyVisibility(frame, script)
    runScript(frame, script)
    for _, child in ipairs(frame.children) do
        if child.shown then notifyVisibility(child, script) end
    end
end
function methods:SetShown(shown)
    local wasVisible = self:IsVisible()
    self.shown = not not shown
    if wasVisible ~= self:IsVisible() then
        notifyVisibility(self, self.shown and "OnShow" or "OnHide")
    end
end
function methods:Show() self:SetShown(true) end
function methods:Hide() self:SetShown(false) end
for _, method in ipairs({
    "SetSize", "SetWidth", "SetHeight", "SetClampedToScreen", "SetMovable", "RegisterForDrag",
    "EnableMouse", "SetAllPoints", "SetColorTexture", "SetTexture", "SetTexCoord", "SetVertexColor", "SetDrawEdge", "SetDrawSwipe",
    "SetHideCountdownNumbers", "SetMinimumCountdownDuration", "SetStatusBarTexture", "SetStatusBarColor",
    "SetFrameStrata", "RegisterForClicks", "SetHighlightTexture", "Clear",
    "SetCooldownFromDurationObject", "SetOrientation", "SetValueStep", "SetObeyStepOnDrag",
    "SetThumbTexture", "SetTextColor", "SetJustifyH", "SetHitRectInsets", "SetWordWrap", "SetAlpha",
}) do
    methods[method] = function() end
end

-- Evaluate the combat condition and run the secure handler as the game would.
local function updateDriver(driver)
    local state = combat and "fight" or "idle"
    if driver.state == state then return end
    driver.state = state
    local run = assert(loadstring(driver.frame:GetAttribute("_onstate-" .. driver.id)))
    setfenv(run, { self = driver.frame, newstate = state })
    run()
end
function RegisterStateDriver(frame, id, condition)
    assert(condition == "[combat,@player,nodead] fight; idle")
    drivers[frame] = { frame = frame, id = id }
    updateDriver(drivers[frame])
end

function UnitClass() return playerClass, playerClass end
function InCombatLockdown() return combat end
UnitAffectingCombat = InCombatLockdown
function UnitIsDeadOrGhost() return false end
function IsShiftKeyDown() return false end
function GetTime() return now end
function GetNumTotemSlots() return 2 end
function GetTotemInfo(slot)
    local start = summons[slot]
    if start then return true, "召唤雄鹰", start, 18, 132158, nil, 1293248 end
    return false
end
Enum = { SpellBookSpellBank = { Player = 1 } }
C_SpellBook = { IsSpellKnown = function(id) return id == knownSpell end }
C_Spell = { GetSpellName = function() return "召唤雄鹰" end }
C_AddOns = { GetAddOnMetadata = function() return "test" end }

local function fire(event, ...)
    for _, frame in ipairs(frames) do
        if frame.events[event] then runScript(frame, "OnEvent", event, ...) end
    end
end

local function setCombat(value)
    combat = value
    for _, driver in pairs(drivers) do updateDriver(driver) end
    fire(value and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end

local function advance(time)
    local elapsed = time - now
    now = time
    for _, frame in ipairs(frames) do
        if frame:IsVisible() then runScript(frame, "OnUpdate", elapsed) end
    end
end

local function boot(class, spell, saved, inCombat)
    frames, drivers, summons, SlashCmdList = {}, {}, {}, {}
    playerClass, knownSpell, combat, now = class, spell, inCombat or false, 100
    UISpecialFrames, TinyUISettingsWindow = {}, nil
    TinyUIHawkDB = saved
    TinyUIHawkFrame, TinyUIHawkCooldown, TinyUIHawkCastButton, SLASH_TINYUIHAWK1 = nil, nil, nil, nil
    UIParent = CreateFrame("Frame")
    core("TinyUI")
    widgets("TinyUI")
    TinyUI.RegisterPage("overview", "插件总览", function() end)
    addon("TinyUI", TinyUI)
    fire("PLAYER_LOGIN")
end

local function hasText(frame, text)
    if not frame:IsVisible() then return false end
    if frame.text == text then return true end
    for _, child in ipairs(frame.children) do
        if hasText(child, text) then return true end
    end
    return false
end

local function collectControls(frame, checkboxes, sliders)
    if frame.kind == "CheckButton" then checkboxes[#checkboxes + 1] = frame end
    if frame.kind == "Slider" then sliders[#sliders + 1] = frame end
    for _, child in ipairs(frame.children) do collectControls(child, checkboxes, sliders) end
end

local function canCast()
    local button = TinyUIHawkCastButton
    return button and button:IsVisible() and button:GetAttribute("spell")
        and (button:GetAttribute("type1") or button:GetAttribute("type")) == "spell"
end

boot("HUNTER", 1293527)
assert(TinyUI.HasPage("hawk") and TinyUIHawkFrame and TinyUIHawkCooldown)
local panel = TinyUIHawkFrame
local db = TinyUIHawkDB
assert(db.enabled and db.size == 100 and db.x == 250 and db.top == -26, "new character defaults")
assert(not panel:IsVisible() and not canCast(), "field login keeps the display and casting hidden")
local slash = assert(SlashCmdList.TINYUIHAWK)
assert(SLASH_TINYUIHAWK1 == "/hawk")
slash("")
assert(hasText(TinyUISettingsWindow, "启用召唤雄鹰计时") and hasText(panel, "预览"))
local checkboxes, sliders = {}, {}
collectControls(TinyUISettingsWindow, checkboxes, sliders)
assert(#checkboxes == 1 and #sliders == 3, "settings have one toggle and three sliders")
local enable = checkboxes[1]
assert(enable:IsEnabled() and enable:GetChecked())
assert(sliders[1]:GetValue() == 100 and sliders[2]:GetValue() == 250 and sliders[3]:GetValue() == -26)
assert(hasText(TinyUISettingsWindow, "角色独立"), "settings identify their saved-variable scope")
UIParent.width = 400
fire("DISPLAY_SIZE_CHANGED")
assert(sliders[2]:GetValue() == 97 and db.x == 250, "temporary layout bounds do not overwrite the saved position")
UIParent.width = nil
fire("DISPLAY_SIZE_CHANGED")
assert(sliders[2]:GetValue() == 250 and db.x == 250, "saved position returns when layout bounds expand")
sliders[1]:SetValue(125)
assert(db.size == 125 and math.abs(panel:GetScale() - 1.25) < 0.001, "size slider rescales the tracker")
local _, _, _, beforeX, beforeY = panel:GetPoint()
assert(beforeX and beforeY, "tracker is anchored")
sliders[2]:SetValue(140)
sliders[3]:SetValue(-90)
local _, _, _, afterX, afterY = panel:GetPoint()
assert(db.x == 140 and db.top == -90 and afterX ~= beforeX and afterY ~= beforeY,
    "both position sliders move the tracker")
TinyUI.OpenPage("overview")
assert(not panel:IsVisible(), "leaving the settings hides the preview")
slash("move")
assert(hasText(panel, "预览"), "/hawk move shows the preview")
runScript(panel, "OnDragStart")
assert(panel.moving)
panel.left, panel.top = 697, 300
runScript(panel, "OnDragStop")
assert(not panel.moving and db.x == 200 and db.top == -75, "drag saves the scaled screen position")
slash("lock")
assert(not panel:IsVisible(), "/hawk lock closes the move preview")

slash("")
assert(sliders[2]:GetValue() == 200 and sliders[3]:GetValue() == -75)
local reset
for _, child in ipairs(enable.parent.children) do
    if child.kind == "Button" and child.text == "重置位置和大小" then reset = child end
end
runScript(assert(reset), "OnClick")
assert(db.x == 250 and db.top == -26 and db.size == 100 and panel:GetScale() == 1)
assert(sliders[1]:GetValue() == 100 and sliders[2]:GetValue() == 250 and sliders[3]:GetValue() == -26)
sliders[1]:SetValue(125)
sliders[2]:SetValue(140)
setCombat(true)
assert(not enable:IsEnabled(), "the feature toggle is restricted to out-of-combat settings")
for _, slider in ipairs(sliders) do assert(not slider:IsEnabled(), "layout is restricted to out of combat") end
sliders[2]:SetValue(80)
runScript(reset, "OnClick")
assert(sliders[2]:GetValue() == 140 and db.x == 140 and db.size == 125, "combat rejects layout edits")
assert(hasText(panel, "在场 0/2") and canCast(), "a trained hunter can click-cast in combat")
summons[1] = now
fire("PLAYER_TOTEM_UPDATE", 1)
assert(hasText(panel, "在场 1/2") and hasText(panel, "雄鹰 1") and hasText(panel, "18 秒"),
    "the first hawk starts its 18-second countdown")
advance(101)
summons[2] = now
fire("PLAYER_TOTEM_UPDATE", 2)
assert(hasText(panel, "在场 2/2") and hasText(panel, "雄鹰 2"), "both summons are displayed")
advance(118.1)
assert(hasText(panel, "在场 1/2") and not hasText(panel, "雄鹰 2"), "the first summon expires independently")
advance(119.1)
assert(hasText(panel, "在场 0/2"), "the second summon expires")
setCombat(false)
assert(enable:IsEnabled() and sliders[1]:IsEnabled(), "settings unlock on leaving combat")

enable:SetChecked(false)
runScript(enable, "OnClick")
assert(not db.enabled and not panel:IsVisible(), "turning the feature off hides the preview")
setCombat(true)
assert(not panel:IsVisible() and not canCast(), "disabled tracker stays hidden and cannot cast in combat")
setCombat(false)
enable:SetChecked(true)
runScript(enable, "OnClick")
assert(db.enabled and hasText(panel, "预览"), "enabling the feature restores the preview")

knownSpell = nil
fire("PLAYER_TALENT_UPDATE")
assert(not panel:IsVisible(), "removing the talent hides the tracker even in settings")
setCombat(true)
assert(not panel:IsVisible() and not canCast(), "hunters without the spell cannot track or cast it")
setCombat(false)
knownSpell = 1293241
fire("SPELLS_CHANGED")
assert(hasText(panel, "预览"), "learning the spell restores the preview")
TinyUI.Close()
setCombat(true)
assert(canCast(), "learning the spell restores click casting")
assert(TinyUIHawkCastButton:GetAttribute("spell") == 1293241)
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", 1293241)
assert(hasText(panel, "在场 1/2"), "a cast starts the fallback timer without summon data")

db.enabled = false
boot("HUNTER", 1293527, db)
assert(not TinyUIHawkDB.enabled and TinyUIHawkDB.x == 140 and TinyUIHawkDB.size == 125)
setCombat(true)
assert(not TinyUIHawkFrame:IsVisible() and not canCast(), "disabled setting survives reload")

boot("HUNTER", 1293527, nil, true)
assert(not TinyUIHawkCastButton, "secure cast button creation waits for combat to end")
setCombat(false)
setCombat(true)
assert(canCast(), "click casting recovers after a combat login")

boot("MAGE", nil)
assert(not TinyUI.HasPage("hawk") and not TinyUIHawkFrame and not TinyUIHawkCastButton and not SlashCmdList.TINYUIHAWK,
    "non-hunters do not load the hawk feature")
print("PASS TinyUI hawk settings, combat casting, talent changes, and two summon timers")
