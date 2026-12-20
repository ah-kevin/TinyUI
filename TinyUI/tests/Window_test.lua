-- The selected background must never put a child frame above the sidebar text.
local widgets, methods = {}, {}
local function widget(kind, parent, name, layer)
    local result = setmetatable({
        kind = kind, parent = parent, name = name, layer = layer, shown = true, scripts = {}, children = {},
    }, { __index = methods })
    if parent then table.insert(parent.children, result) end
    table.insert(widgets, result)
    return result
end
function CreateFrame(kind, name, parent) return widget(kind, parent, name) end
function methods:CreateTexture(_, layer) return widget("Texture", self, nil, layer) end
function methods:CreateFontString(_, layer) return widget("FontString", self, nil, layer) end
function methods:SetText(value) self.text = value end
function methods:SetScript(event, callback) self.scripts[event] = callback end
function methods:SetShown(value) self.shown = value end
function methods:Show()
    local wasShown = self.shown
    self.shown = true
    if not wasShown and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function methods:Hide() self.shown = false end
function methods:IsShown() return self.shown end
function methods:GetName() return self.name end
function methods:GetWidth() return 1100 end
function methods:GetHeight() return 800 end
for _, method in ipairs({ "SetAllPoints", "SetColorTexture", "SetPoint", "SetHeight", "SetWidth", "SetScale",
    "SetTextColor", "SetJustifyH", "SetSize", "SetFrameStrata", "SetClampedToScreen", "SetMovable",
    "EnableMouse", "RegisterForDrag", "RegisterEvent" }) do
    methods[method] = function() end
end

UIParent = CreateFrame("Frame", "UIParent")
UISpecialFrames, SlashCmdList = {}, {}
C_AddOns = { GetAddOnMetadata = function() return "0.6.2" end }
assert(loadfile("Core.lua"))("TinyUI")
local builds = 0
local function build() builds = builds + 1 end
TinyUI.RegisterPage("overview", "插件总览", build)
TinyUI.RegisterPage("trinkets", "饰品条", build)
assert(TinyUI.OpenPage("overview"))

local function selection(title)
    for _, widget in ipairs(widgets) do
        if widget.text == title then
            assert(widget.shown and widget.layer == "OVERLAY")
            local marker, accent
            for _, sibling in ipairs(widget.parent.children) do
                assert(sibling.kind ~= "Frame", "selected background above button label")
                if sibling.layer == "BACKGROUND" then marker = sibling end
                if sibling.layer == "ARTWORK" then accent = sibling end
            end
            assert(marker and accent)
            return marker.shown and accent.shown
        end
    end
end
assert(selection("插件总览") and not selection("饰品条"))
assert(TinyUI.OpenPage("trinkets"))
assert(not selection("插件总览") and selection("饰品条"))
assert(TinyUI.OpenPage("overview") and builds == 2)
assert(UISpecialFrames[1] == "TinyUISettingsWindow")
TinyUI.Close()
print("PASS sidebar selected label, layer order, page switching and lazy creation")
