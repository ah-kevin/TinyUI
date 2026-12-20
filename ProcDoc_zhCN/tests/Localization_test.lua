-- Run from ProcDoc_zhCN with Lua 5.1.
local locale, timers, regionReads = "zhCN", {}, 0
function GetLocale() return locale end
function IsLoggedIn() return false end
function wipe(t) for k in pairs(t) do t[k] = nil end end
C_Timer = { After = function(delay, fn) timers[#timers + 1] = {delay, fn} end }
function hooksecurefunc(owner, name, callback)
    if type(owner) == "string" then owner, name, callback = _G, owner, name end
    local original = owner[name]
    owner[name] = function(...)
        local result = original(...)
        callback(...)
        return result
    end
end

local methods = {}
local function object(kind, parent, text)
    local frame = setmetatable({
        kind = kind, parent = parent, children = {}, regions = {}, scripts = {}, events = {},
        text = text, shown = true, face = "English.ttf",
    }, { __index = methods })
    if parent then
        local children = kind == "FontString" and parent.regions or parent.children
        children[#children + 1] = frame
    end
    return frame
end
function methods:IsObjectType(kind) return self.kind == kind end
function methods:GetRegions()
    regionReads = regionReads + 1
    return unpack(self.regions)
end
function methods:GetChildren() return unpack(self.children) end
function methods:IsShown() return self.shown end
function methods:IsMouseEnabled() return self.kind == "Button" end
function methods:HasScript() return true end
function methods:GetScript(name) return self.scripts[name] end
function methods:SetScript(name, callback) self.scripts[name] = callback end
function methods:HookScript(name, after)
    local before = self.scripts[name]
    self.scripts[name] = function(...)
        if before then before(...) end
        after(...)
    end
end
function methods:RegisterEvent(name) self.events[name] = true end
function methods:UnregisterEvent(name) self.events[name] = nil end
function methods:GetText() return self.text end
function methods:SetText(value) self.text = value end
function methods:GetFont() return self.face, 13, "" end
function methods:SetFont(face) self.face = face end
function methods:GetPoint() return "TOPLEFT", self.anchor end
function methods:GetFrameStrata() return self.strata or "MEDIUM" end

UIParent = object("Frame")
GameFontNormal = object("FontString")
GameFontNormal.face = "Chinese.ttf"
Settings = { RegisterCanvasLayoutCategory = function() end }
local eventFrame
function CreateFrame(kind) eventFrame = object(kind); return eventFrame end
local history = {}
DEFAULT_CHAT_FRAME = {
    AddMessage = function(_, value) history[#history + 1] = value end,
    TransformMessages = function(_, predicate, translate)
        for i, line in ipairs(history) do
            if predicate(line) then history[i] = translate(line) end
        end
    end,
}

local panel, caption, entry, dropdown, outside, outsideLabel
SlashCmdList = { PROCDOC = function()
    panel = object("Frame", UIParent)
    ProcDocOptionsFrame = panel
    caption = object("FontString", panel, "Procs")
    entry = object("EditBox", panel, "Sound")
    dropdown = object("Button", panel)
    dropdown.Refresh = function() end
    dropdown.text = object("FontString", dropdown, "No sound")
    dropdown.scripts.OnClick = function(self)
        outside = object("Frame", UIParent)
        outside.anchor, outside.strata = self, "FULLSCREEN_DIALOG"
        outsideLabel = object("FontString", outside, "It's ready to use (a reaction ability)")
    end
end }
function ProcDoc_OnAddonCompartmentClick() SlashCmdList.PROCDOC("") end

local patch = {}
for _, file in ipairs({"Translations.lua", "Main.lua", "Chat.lua"}) do
    assert(loadfile(file))("ProcDoc_zhCN", patch)
end
local function flushTimers()
    while #timers > 0 do table.remove(timers, 1)[2]() end
end
local native = object("Frame")
local official = object("FontString", native, "Open ProcDoc")
Settings.RegisterCanvasLayoutCategory(native, "Another addon")
assert(official:GetText() == "Open ProcDoc")
Settings.RegisterCanvasLayoutCategory(native, "ProcDoc")
assert(official:GetText() == "打开 ProcDoc")

SlashCmdList.PROCDOC("")
flushTimers()
assert(caption:GetText() == "触发技能" and caption:GetFont() == "Chinese.ttf")
assert(entry:GetText() == "Sound")
assert(dropdown.text:GetText() == "无声")
local before = regionReads
panel.scripts.OnShow(panel)
dropdown.scripts.OnShow(dropdown)
assert(#timers == 1 and regionReads == before, "parent and child show should queue one scan")
flushTimers()
assert(regionReads - before == 2, "the settings tree should be scanned once")
dropdown.scripts.OnClick(dropdown)
assert(outsideLabel:GetText() == "反应技能可以使用时")
outsideLabel:SetText("Mongoose Bite")
assert(outsideLabel:GetText() == "猫鼬撕咬")
outsideLabel:SetText("user custom effect")
assert(outsideLabel:GetText() == "user custom effect" and outsideLabel:GetFont() == "English.ttf")
flushTimers()

ProcDocDB = {wizardSeen = false}
eventFrame.scripts.OnEvent(eventFrame, "PLAYER_ENTERING_WORLD")
assert(#timers == 1 and timers[1][1] == 7)
ProcDocSetupFrame = object("Frame", UIParent)
local step = object("FontString", ProcDocSetupFrame, "Step 2 of 5")
flushTimers()
assert(step:GetText() == "第 2 步 / 共 5 步")
assert(patch.Translate("Reaction ability: lights up when Counterattack becomes usable") == "反应技能「反击」可用时提醒")
assert(patch.Translate("While a custom buff works") == nil)

DEFAULT_CHAT_FRAME:AddMessage("|cff00ff96ProcDoc|r minimap button hidden.")
DEFAULT_CHAT_FRAME:AddMessage("|cff00ff96Other|r minimap button hidden.")
flushTimers()
assert(history[1] == "|cff00ff96ProcDoc|r 已隐藏小地图按钮。")
assert(history[2] == "|cff00ff96Other|r minimap button hidden.")
assert(ProcDocDB.wizardSeen == false)
locale = "enUS"
local english = {}
for _, file in ipairs({"Translations.lua", "Main.lua", "Chat.lua"}) do
    assert(loadfile(file))("ProcDoc_zhCN", english)
end
assert(english.Translate == nil)
print("ProcDoc zhCN: native entry, batched options and menu, wizard, scoped chat, locale gating passed")
