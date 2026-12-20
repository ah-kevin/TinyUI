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
function methods:SetCheckedTexture(icon) self.checkedIcon = icon end
function methods:SetDisabledCheckedTexture(icon) self.inactiveIcon = icon end
function methods:SetVertexColor(...) self.tint = {...} end
function methods:SetMinMaxValues(low, high) self.low, self.high = low, high end
function methods:GetMinMaxValues() return self.low, self.high end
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
function methods:SetScale(v) self.scale=v end
function methods:SetChecked(v) self.checked=v end
function methods:GetChecked() return self.checked end
function methods:GetStringWidth() return 116 end
function methods:SetValue(v) self.value=v; self.scripts.OnValueChanged(self,v) end
function methods:GetWidth() return self.width or 1100 end
function methods:GetHeight() return self.height or 800 end
for _, method in ipairs({ "SetAllPoints", "SetColorTexture", "SetPoint", "SetHeight", "SetWidth",
    "ClearAllPoints","SetTexture","SetTexCoord","SetTextColor", "SetJustifyH", "SetSize", "SetFrameStrata", "SetClampedToScreen", "SetMovable",
    "EnableMouse", "RegisterForDrag", "RegisterEvent", "SetHitRectInsets", "SetWordWrap",
    "SetOrientation", "SetValueStep", "SetObeyStepOnDrag", "SetThumbTexture", "SetFontString" }) do
    methods[method] = function() end
end

UIParent = CreateFrame("Frame", "UIParent")
UISpecialFrames, SlashCmdList = {}, {}
C_AddOns = { GetAddOnMetadata = function() return "0.6.2" end }
assert(loadfile("Core.lua"))("TinyUI")
assert(loadfile("Widgets.lua"))("TinyUI")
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


-- Late-loaded modules and window preferences must not disturb the current page.
assert(loadfile("General.lua"))("TinyUI")
TinyUI.RegisterPage("skills", "技能助手", build)
assert(TinyUI.OpenPage("general"))
local slider, check, shell
for _, item in ipairs(widgets) do
    if item.kind == "Slider" then slider = item end
    if item.kind == "CheckButton" then check = item end
    if item.name == "TinyUISettingsWindow" then shell = item end
end
assert(slider and check and shell)
slider:SetValue(90)
slider.scripts.OnMouseUp()
assert(shell.scale == 0.9 and TinyUIDB.window.scale == 90)
UIParent.height = 510
shell.scripts.OnEvent(shell, "DISPLAY_SIZE_CHANGED")
assert(shell.scale < 0.8 and TinyUIDB.window.scale == 90, "fit temporarily without replacing the chosen scale")
UIParent.height = 800
check:SetChecked(true)
check.scripts.OnClick(check)
TinyUI.Close()
TinyUI.Toggle()
assert(selection("插件总览") and shell.scale == 0.9)
assert(TinyUI.OpenPage("skills") and selection("技能助手") and builds == 3)
TinyUIDB.window.startOverview = false
TinyUI.Close()
TinyUI.Toggle()
assert(selection("技能助手") and builds == 3)
print("PASS grouped navigation, window scaling and home preference")
