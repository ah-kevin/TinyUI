-- Run from NytheraFonts_zhCN with Lua 5.1.
local locale, timers = "zhCN", {}
function GetLocale() return locale end
function IsLoggedIn() return true end
function wipe(t) for k in pairs(t) do t[k] = nil end end
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
function hooksecurefunc(owner, name, after)
    local before = owner[name]
    owner[name] = function(...)
        local result = before(...)
        after(...)
        return result
    end
end
local methods = {}
local function object(kind, parent, text, height)
    local frame = setmetatable({
        kind = kind, children = {}, regions = {}, scripts = {}, parent = parent,
        textValue = text, height = height, face = "English.ttf", shown = true,
    }, { __index = methods })
    if parent then
        local list = kind == "FontString" and parent.regions or parent.children
        list[#list + 1] = frame
    end
    return frame
end
function methods:IsObjectType(name) return self.kind == name end
function methods:GetFont() return self.face, 13, "" end
function methods:SetFont(face) self.face = face end
function methods:SetText(text) self.textValue = text end
function methods:GetText() return self.textValue end
function methods:GetHeight() return self.height or 0 end
function methods:GetRegions() return unpack(self.regions) end
function methods:GetChildren() return unpack(self.children) end
function methods:GetParent() return self.parent end
function methods:HasScript(name) return self.scripts[name] ~= nil end
function methods:GetScript(name) return self.scripts[name] end
function methods:HookScript(name, callback)
    local before = self.scripts[name]
    self.scripts[name] = function(...)
        if before then before(...) end
        callback(...)
    end
end
function methods:IsShown() return self.shown end

UIParent = object("Frame")
GameFontNormal = object("FontString")
GameFontNormal.face = "GameChinese.ttf"
Settings = { RegisterCanvasLayoutCategory = function() end, RegisterCanvasLayoutSubcategory = function() end }
local history = {}
DEFAULT_CHAT_FRAME = {
    AddMessage = function(_, text) history[#history + 1] = text end,
    TransformMessages = function(_, predicate, transform)
        for i, message in ipairs(history) do
            if predicate(message) then history[i] = transform(message) end
        end
    end,
}
local patch = {}
for _, path in ipairs({ "Translations.lua", "Main.lua", "Chat.lua" }) do
    assert(loadfile(path))("NytheraFonts_zhCN", patch)
end

local panel = object("Frame")
local caption = object("FontString", panel, "Combat text font")
local faceName = object("FontString", panel, "Bangers")
local status = object("FontString", panel, "2 of 19 (1 hidden: missing on this client)  -  Nythera")
local dropdown = object("Button", panel)
local menu = object("Frame", dropdown)
dropdown.list = menu
Settings.RegisterCanvasLayoutCategory(panel, "Nythera Fonts")
assert(caption:GetText() == "战斗飘字字体" and caption:GetFont() == "GameChinese.ttf")
assert(faceName:GetText() == "Bangers" and faceName:GetFont() == "English.ttf")
assert(status:GetText() == "2 / 19 · 插件内置（隐藏 1 个不可用字体）")
status:SetText("3 of 19  -  SharedMedia")
assert(status:GetText() == "3 / 19 · 共享字体")
status:SetText("42")
assert(status:GetFont() == "English.ttf")
local dynamic = object("FontString", menu, "Thick outline")
menu.scripts.OnShow(menu)
assert(dynamic:GetText() == "粗描边")

local preview = object("Frame")
preview.parent = "Nythera Fonts"
local edit = object("EditBox", preview, "Preview")
local stage = object("Frame", preview, nil, 200)
local sample = object("FontString", stage, "Preview")
local header = object("FontString", preview, "Preview")
Settings.RegisterCanvasLayoutSubcategory({}, preview, "Preview")
assert(edit:GetText() == "Preview" and sample:GetText() == "Preview")
local andika = "Interface\\AddOns\\NytheraFonts\\Fonts\\Andika-Bold.ttf"
sample:SetFont(andika)
sample:SetText("12345")
assert(sample:GetFont() == andika)
sample:SetText("中文伤害 123")
assert(sample:GetText() == "中文伤害 123" and sample:GetFont() == "GameChinese.ttf")
sample:SetText("12345")
assert(sample:GetText() == "12345" and sample:GetFont() == andika)
sample:SetText("躲闪")
sample:SetFont("Fonts\\FRIZQT__.TTF")
sample:SetText("普通攻击")
assert(sample:GetText() == "普通攻击" and sample:GetFont() == "Fonts\\FRIZQT__.TTF")
assert(header:GetText() == "预览")
header:SetText("|cffaaffffNythera|r |cffffffffFonts|r - Preview")
assert(header:GetText() == "|cffaaffffNythera|r |cffffffff战斗字体|r - 预览")

local profile = object("Frame")
profile.parent = "Nythera Fonts"
local row = object("Button", profile)
row.sw, row.id = {}, "Appearance"
row.text = object("FontString", row, "Appearance")
local modal = object("Frame", UIParent)
modal.yes = object("Button", modal)
modal.no = object("Button", modal)
modal.text = object("FontString", modal)
local confirm = object("FontString", modal.yes, "Delete")
row.scripts.OnClick = function() modal.text:SetText('Delete profile "Appearance"?') end
Settings.RegisterCanvasLayoutSubcategory({}, profile, "Profiles")
assert(row.text:GetText() == "Appearance")
row.scripts.OnClick(row)
assert(modal.text:GetText() == "删除方案「Appearance」？" and confirm:GetText() == "删除")

local original = "|cffaaffffNythera|r |cffffffffFonts|r|cffffffff:|r Font: Orbitron"
DEFAULT_CHAT_FRAME:AddMessage(original)
DEFAULT_CHAT_FRAME:AddMessage("Other addon: Font: Orbitron")
assert(#timers == 1)
timers[1]()
assert(history[1] == "|cffaaffffNythera|r |cffffffff战斗字体|r|cffffffff:|r 字体：Orbitron")
assert(history[2] == "Other addon: Font: Orbitron")

locale = "enUS"
local english = {}
for _, path in ipairs({ "Translations.lua", "Main.lua", "Chat.lua" }) do
    assert(loadfile(path))("NytheraFonts_zhCN", english)
end
assert(english.Translate == nil)
print("NytheraFonts zhCN: options, font names, dynamic menus, profiles, previews and chat scope passed")
