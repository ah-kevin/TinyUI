local panel = RollockHawkTrackerFrame
if GetLocale() ~= "zhCN" or not panel then return end

local title = "召唤雄鹰计时"
local spellName = C_Spell.GetSpellName(1293241)
if (issecretvalue and issecretvalue(spellName)) or not spellName or spellName == "Summon Hawk" then spellName = "召唤雄鹰" end
local words = {
    ["Summon Hawk Timer"] = title, ["Summon Hawk"] = spellName, ["Hawk 1"] = "雄鹰 1",
    ["Hawk 2"] = "雄鹰 2", Preview = "预览", ["Left-click to cast."] = "左键施放",
    ["0 / 2 active"] = "在场 0/2", ["1 / 2 active"] = "在场 1/2", ["2 / 2 active"] = "在场 2/2",
}
local sliders = {["Tracker size"]="计时框大小", ["Horizontal position"]="水平位置", ["Vertical position"]="垂直位置"}

local function timerText(text)
    local seconds = text:match("^(%d+) s$")
    if seconds then return seconds .. " 秒" end
end

local function optionText(text)
    local key, value = text:match("^([^:]+): (.+)$")
    if sliders[key] then return sliders[key] .. "  " .. value end
end

-- The original renders ten times a second. Only touch these owned font strings
-- when their displayed count, second or slider value actually changes.
local function translateUpdates(region, translate)
    local setText, previous = region.SetText, nil
    region.SetText = function(self, value, ...)
        if issecretvalue and issecretvalue(value) then
            previous = nil
            return setText(self, value, ...)
        end
        if type(value) ~= "string" then
            previous = nil
            return setText(self, value, ...)
        end
        if value == previous then return end
        previous = value
        return setText(self, words[value] or (translate and translate(value)) or value, ...)
    end
    local current = region:GetText()
    if not (issecretvalue and issecretvalue(current)) and current then region:SetText(current) end
end

local function translateStatic(region)
    if not region:IsObjectType("FontString") then return end
    local current = region:GetText()
    if not (issecretvalue and issecretvalue(current)) and words[current] then region:SetText(words[current]) end
end

for _, region in ipairs({panel:GetRegions()}) do
    if region:IsObjectType("FontString") and region:GetPoint(1) == "TOPRIGHT" then
        translateUpdates(region)
    else
        translateStatic(region)
    end
end
for _, bar in ipairs({panel:GetChildren()}) do
    if bar:IsObjectType("StatusBar") and bar.time then
        for _, region in ipairs({bar:GetRegions()}) do translateStatic(region) end
        translateUpdates(bar.time, timerText)
    end
end

local function translateSettings()
    if not (SettingsPanel and SettingsPanel.GetAllCategories) then return end
    for _, category in ipairs(SettingsPanel:GetAllCategories()) do
        if category:GetName() == "Summon Hawk Timer" then
            -- Keep the original numeric ID. The author's /hawk opens this same canvas.
            category:SetName(title)
            local layout = SettingsPanel:GetLayout(category)
            local canvas = layout and layout.GetFrame and layout:GetFrame()
            if canvas then
                for _, region in ipairs({canvas:GetRegions()}) do translateStatic(region) end
                for _, slider in ipairs({canvas:GetChildren()}) do
                    if slider:IsObjectType("Slider") then
                        local _, caption = slider:GetPoint(1)
                        if caption and caption:IsObjectType("FontString") then translateUpdates(caption, optionText) end
                    end
                end
            end
            return category
        end
    end
end

local events = CreateFrame("Frame")
local function bindTooltip()
    local button = RollockHawkTrackerCastButton
    if not button or InCombatLockdown() then
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    events:UnregisterEvent("PLAYER_REGEN_ENABLED")
    button:HookScript("OnEnter", function(owner)
        if GameTooltip:GetOwner() ~= owner then return end
        local prefix = GameTooltip:GetName() .. "TextLeft"
        for i = 1, 2 do
            local line = _G[prefix .. i]
            if line then translateStatic(line) end
        end
    end)
end

local function initialize()
    local category = translateSettings()
    local original = SlashCmdList.ROLLOCKHAWKTRACKER
    if original and C_AddOns.GetAddOnMetadata("RollockHawkTracker", "Version") == "0.2.3" then
        SlashCmdList.ROLLOCKHAWKTRACKER = function(message, ...)
            local cmd = (message or ""):lower():match("^%s*(.-)%s*$")
            if cmd == "" and (category or (Settings and Settings.RegisterCanvasLayoutCategory)) then
                return original(message or "", ...)
            end
            if cmd ~= "move" and cmd ~= "lock" then
                print(title .. "  /hawk 打开设置，/hawk move 移动计时框，/hawk lock 锁定位置。")
            elseif InCombatLockdown() or UnitAffectingCombat("player") then
                print(title .. "  请在脱战后移动或锁定计时框。")
            else
                return original(message, ...)
            end
        end
    end
    bindTooltip()
end

events:SetScript("OnEvent", function(self, event)
    self:UnregisterEvent(event)
    C_Timer.After(0, event == "PLAYER_LOGIN" and initialize or bindTooltip)
end)
if IsLoggedIn() then C_Timer.After(0, initialize) else events:RegisterEvent("PLAYER_LOGIN") end
