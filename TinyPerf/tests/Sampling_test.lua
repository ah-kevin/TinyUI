-- Run from TinyPerf: lua tests/Sampling_test.lua
local methods = {}
local function frame(parent)
    return setmetatable({ parent = parent, scripts = {}, shown = true }, { __index = methods })
end
function CreateFrame(_, _, parent) return frame(parent) end
function methods:CreateTexture() return frame(self) end
function methods:CreateFontString() return frame(self) end
function methods:SetScript(name, fn) self.scripts[name] = fn end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:SetWidth(w) self.width = w end
function methods:GetWidth() return self.width end
function methods:SetHeight(h) self.height = h end
function methods:SetFont(_, size) self.fontSize = size; return true end
function methods:SetText(text) self.text = text end
function methods:SetShown(shown) self.shown = shown end
function methods:Hide() self.shown = false end
function methods:IsVisible() return self.shown end
function methods:GetParent() return self.parent end
for _, name in ipairs({ "SetAllPoints", "SetColorTexture", "SetPoint", "SetJustifyH", "SetTextColor",
    "SetClampedToScreen", "SetMovable", "RegisterForDrag", "SetAlpha", "EnableMouse",
    "ClearAllPoints", "RegisterEvent", "SetScale" }) do methods[name] = function() end end

local fpsReads, netReads, widths = 0, 0, 0
function GetFramerate() fpsReads = fpsReads + 1; return 60 end
function GetNetStats() netReads = netReads + 1; return 0, 0, 20, 40 end
function methods:GetStringWidth() widths = widths + 1; return #self.text * self.fontSize end
function GetLocale() return "zhCN" end
local clock = "12:00"
function date() return clock end
C_Timer = { NewTicker = function(interval, update)
    return { interval = interval, update = update, Cancel = function(self) self.cancelled = true end }
end }
UIParent, SlashCmdList = frame(), {}
TinyPerfDB = { version = 2, fps = false, home = false, world = false, clock = false }

local ns = {}
assert(loadfile("TinyPerf.lua"))("TinyPerf", ns)
ns.frame.scripts.OnEvent(ns.frame, "PLAYER_LOGIN")
assert(not ns.ticker and not ns.frame.shown and fpsReads == 0 and netReads == 0 and widths == 0)

TinyPerfDB.fps = true
ns.Apply()
assert(ns.ticker and ns.frame.shown)
local initialWidth, measurements = ns.frame.width, widths
for _ = 1, 60 do ns.ticker.update() end
assert(fpsReads == 61 and netReads == 0 and widths == measurements)
TinyPerfDB.fontSize = 24; ns.Apply()
assert(ns.frame.width > initialWidth and widths == measurements + 1)

TinyPerfDB.fps, TinyPerfDB.home, TinyPerfDB.world = false, true, true
local beforeFPS = fpsReads
ns.Apply(); ns.ticker.update()
assert(fpsReads == beforeFPS and netReads == 2)

TinyPerfDB.home, TinyPerfDB.world, TinyPerfDB.clock = false, false, true
ns.Apply(); measurements = widths
for _ = 1, 59 do ns.ticker.update() end
assert(widths == measurements and fpsReads == beforeFPS and netReads == 2)
clock = "12:01"; ns.ticker.update()
assert(widths == measurements + 1)

local oldTicker = ns.ticker
TinyPerfDB.clock = false; ns.Apply()
assert(oldTicker.cancelled and not ns.ticker and not ns.frame.shown)
local preview = ns.CreatePreview(UIParent); ns.Update()
assert(preview.shown and fpsReads == beforeFPS and netReads == 2)
ns.Reset(); assert(ns.ticker and not ns.ticker.cancelled and ns.frame.shown)
oldTicker = ns.ticker; ns.frame.scripts.OnEvent(ns.frame, "PLAYER_LOGOUT")
assert(oldTicker.cancelled and ns.ticker == nil)
print("PASS TinyPerf sampling, font resizing, clock rollover, preview and ticker lifecycle")
