-- Questie builds the tracker after PLAYER_LOGIN. OptionalDeps lets us hook its
-- tooltip functions before the row pool captures Hide for each row's OnHide.
if not QuestieLoader or not QuestieLoader.ImportModule then return end

local tracker = QuestieLoader:ImportModule("TrackerQuestTooltip")
local data = QuestieLoader:ImportModule("TrackerData")
local links = QuestieLoader:ImportModule("QuestieLink")
local database = QuestieLoader:ImportModule("QuestieDB")
if not (tracker.Show and tracker.Hide and data.GetQuest and links.CreateQuestTooltip) then return end

local activeLine

-- Questie also calls Hide() without a line before reusing rows on a redraw.
local function hideDetails(line)
    if not activeLine or (line and line ~= activeLine) then return end
    if not GameTooltip:IsForbidden() and GameTooltip:IsOwned(activeLine) then
        GameTooltip:Hide()
    end
    activeLine = nil
end

local function enabled()
    return not TinyUIDB or TinyUIDB.questieTooltip ~= false
end

local function showDetails(line)
    if not enabled() then return end
    if not Questie.started or line.mode ~= "quest" or not line:IsVisible() then return end
    local quest = line.Quest
    if not quest or type(quest.Id) ~= "number" or data.GetQuest(quest.Id) ~= quest then return end
    if GameTooltip:IsForbidden() then return end

    activeLine = line
    if IsInGroup() then
        -- Questie keeps its own live party progress above the title.
        GameTooltip:SetOwner(line, "ANCHOR_NONE")
        GameTooltip:ClearAllPoints()
        GameTooltip:SetPoint("TOPRIGHT", line, "TOPLEFT", -8, 0)
    else
        GameTooltip:SetOwner(line, "ANCHOR_CURSOR")
    end
    GameTooltip:ClearLines()

    -- Match Questie's chat filter and hover renderer. Some Forever quests
    -- have missing database entries or incomplete NPC data. Use their native link.
    local rendered = false
    if database.QuestPointers and database.QuestPointers[quest.Id] then
        rendered = pcall(links.CreateQuestTooltip, links, "questie:" .. quest.Id .. ":0", GameTooltip)
    end
    if not rendered or GameTooltip:NumLines() == 0 then
        GameTooltip:ClearLines()
        GameTooltip:SetHyperlink("quest:" .. quest.Id .. ":0")
    end
    GameTooltip:Show()
end

hooksecurefunc(tracker, "Hide", hideDetails)
hooksecurefunc(tracker, "Show", showDetails)

function TinyUI.CreateQuestieTooltipToggle(parent, label)
    local toggle = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    toggle:SetSize(24, 24)
    local caption = toggle:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    caption:SetPoint("LEFT", toggle, "RIGHT", 2, 0)
    caption:SetText(label)
    toggle:SetHitRectInsets(0, -caption:GetStringWidth() - 2, 0, 0)
    toggle:SetChecked(enabled())
    toggle:SetScript("OnClick", function(self)
        TinyUIDB = TinyUIDB or {}
        TinyUIDB.questieTooltip = not not self:GetChecked()
        if not TinyUIDB.questieTooltip then hideDetails() end
    end)
    return toggle
end
