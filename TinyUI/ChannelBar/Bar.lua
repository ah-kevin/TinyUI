-- Adapted from QuickChannels v1.1.1 (MIT). See LICENSE in this directory.
local addonName, ns = ...
local themes = ns.ChannelBarThemes
local channels = {}
ns.ChannelBar = channels

local defaults = {
    theme = "classic", enabled = true, locked = false, vertical = false, onlyAvailable = true, keepText = true,
    fade = false, background = true, channelColors = true, channelNames = false,
    chatFont = false, outline = false, size = 26, scale = 1, spacing = 3,
    fontSize = 0, backgroundOpacity = 72, backgroundColor = {0.05, 0.055, 0.07},
    textColor = {1, 1, 1}, point = {"BOTTOMLEFT", "ChatFrame1", "TOPLEFT", -2, 30},
    labels = {}, hidden = {},
}
local ranges = {
    size = {16, 40}, scale = {0.5, 2}, spacing = {0, 12}, fontSize = {0, 32},
    backgroundOpacity = {0, 100},
}
local anchors = {TOPLEFT=true, TOP=true, TOPRIGHT=true, LEFT=true, CENTER=true, RIGHT=true,
    BOTTOMLEFT=true, BOTTOM=true, BOTTOMRIGHT=true}

local function loadSettings(saved)
    local result = {}
    for key, default in pairs(defaults) do
        local value = saved[key]
        if type(default) == "boolean" then
            if type(value) ~= "boolean" then value = default end
        elseif key == "theme" then
            if type(value) ~= "string" or not themes.names[value] then value = default end
        elseif ranges[key] then
            value = tonumber(value) or default
            value = math.min(ranges[key][2], math.max(ranges[key][1], value))
        elseif key == "point" then
            if type(value) ~= "table" or not anchors[value[1]] or not anchors[value[3]]
                or type(value[2]) ~= "string" or type(value[4]) ~= "number" or type(value[5]) ~= "number" then
                value = default
            end
            value = CopyTable(value)
        elseif key == "labels" or key == "hidden" then
            local entries = {}
            if type(value) == "table" then
                for id, entry in pairs(value) do
                    if type(id) == "string" and (type(entry) == "string" or (key == "hidden" and entry == true)) then
                        entries[id] = entry
                    end
                end
            end
            value = entries
        else
            -- RGB components, independent of the backdrop's opacity.
            local color = {}
            for i = 1, 3 do
                local component = type(value) == "table" and tonumber(value[i]) or default[i]
                color[i] = math.max(0, math.min(1, component or default[i]))
            end
            value = color
        end
        result[key] = value
    end
    return result
end

local function isParty() return IsInGroup(LE_PARTY_CATEGORY_HOME or 1) end
local function isInstance() return IsInGroup(LE_PARTY_CATEGORY_INSTANCE or 2) end
local function isOfficer()
    if not IsInGuild() then return false end
    if C_GuildInfo and C_GuildInfo.IsGuildOfficer then return C_GuildInfo.IsGuildOfficer() end
    if C_GuildInfo and C_GuildInfo.CanEditOfficerNote then return C_GuildInfo.CanEditOfficerNote() end
    if CanEditOfficerNote then return CanEditOfficerNote() end
    return true
end
local function canWarn() return IsInRaid() and (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")) end

local fixed = {
    {key="SAY", family="local", name="说话", short="说", command="/s "},
    {key="YELL", family="local", name="喊话", short="喊", command="/y "},
    {key="EMOTE", family="local", name="表情", short="表", command="/e "},
    {key="PARTY", family="group", name="队伍", short="队", command="/p ", available=isParty, always=true},
    {key="INSTANCE_CHAT", family="group", id="INSTANCE", name="副本", short="副", command="/i ", available=isInstance},
    {key="RAID", family="group", name="团队", short="团", command="/ra ", available=IsInRaid},
    {key="RAID_WARNING", family="group", name="团队警报", short="警", command="/rw ", available=canWarn},
    {key="GUILD", family="group", name="公会", short="会", command="/g ", available=IsInGuild},
    {key="OFFICER", family="group", name="公会官员", short="官", command="/o ", available=isOfficer},
    {key="WHISPER", family="private", name="密语", short="密", command="/w "},
    {key="REPLY", family="private", name="回复密语", short="回", command="/r ", color="WHISPER"},
}

local db
local bar = CreateFrame("Frame", "TinyUIChannelBar", UIParent)
bar:SetMovable(true)
bar:SetClampedToScreen(true)
bar:SetFrameStrata("LOW")
bar:EnableMouse(true)
bar:Hide()
bar.background = bar:CreateTexture(nil, "BACKGROUND")
bar.background:SetAllPoints()
local edges = {}
local function edge(first, last, width, height)
    local line = bar:CreateTexture(nil, "BORDER")
    line:SetColorTexture(1, 1, 1, 0.07)
    line:SetPoint(first)
    line:SetPoint(last)
    if width then line:SetWidth(width) else line:SetHeight(height) end
    edges[#edges + 1] = line
end
edge("TOPLEFT", "TOPRIGHT", nil, 1)
edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
edge("TOPLEFT", "BOTTOMLEFT", 1)
edge("TOPRIGHT", "BOTTOMRIGHT", 1)

local buttons, entries = {}, {}
local activeType, activeChannel
local running, pending, fadeTarget = false, false, 1
local pendingWork = {}
local PAD = 4

local function updateJoined(...)
    local count = select("#", ...)
    local third = select(3, ...)
    local stride = type(third) == "number" and 2 or 3
    local index, changed = #fixed, false
    for i = 1, count, stride do
        local number, name, disabled = select(i, ...)
        if not (issecretvalue and (issecretvalue(name) or issecretvalue(number) or issecretvalue(disabled)))
            and type(number) == "number" and type(name) == "string" then
            index = index + 1
            local previous = entries[index]
            local usable = stride == 2 or not disabled
            if not previous or previous.number ~= number or previous.name ~= name or previous.usable ~= usable then
                entries[index] = {id="CH:" .. name, key="CHANNEL", family="numbered", name=name, number=number,
                    short=tostring(number), color="CHANNEL" .. number, usable=usable}
                changed = true
            end
        end
    end
    for i = #entries, index + 1, -1 do
        entries[i] = nil
        changed = true
    end
    return changed
end

local function updateGroups()
    local changed = false
    for i, entry in ipairs(fixed) do
        local usable = not entry.available or not not entry.available()
        if entry.usable ~= usable then changed = true end
        entry.id, entry.usable = entry.id or entry.key, usable
        entries[i] = entry
    end
    return changed
end

local function collect()
    updateGroups()
    updateJoined(GetChannelList())
end

function channels.Label(entry)
    return db.labels[entry.id] or (entry.number and db.channelNames and entry.name) or entry.short
end

local function getColor(entry)
    local info = ChatTypeInfo[entry.color or entry.key]
    if info then return info.r, info.g, info.b end
    return 0.9, 0.9, 0.9
end

local function activeEditBox()
    local getter = ChatFrameUtil and ChatFrameUtil.GetActiveWindow or ChatEdit_GetActiveWindow
    if getter then return getter() end
    for i = 1, NUM_CHAT_WINDOWS or 10 do
        local box = _G["ChatFrame" .. i .. "EditBox"]
        if box and box:IsShown() and box:HasFocus() then return box end
    end
end

local function openChannel(entry)
    local prefix = entry.command
    if entry.number then
        -- A renumber/leave event may have arrived since the last layout.
        local number = GetChannelName(entry.name)
        if (issecretvalue and issecretvalue(number)) or not number or number <= 0 then return end
        prefix = "/" .. number .. " "
    end
    local box = activeEditBox()
    if box and db.keepText and entry.key ~= "WHISPER" then
        local draft = box:GetText()
        if not (issecretvalue and issecretvalue(draft)) and draft and draft ~= "" and not draft:match("^/") then
            prefix = prefix .. draft
        end
    end
    local open = ChatFrameUtil and ChatFrameUtil.OpenChat or ChatFrame_OpenChat
    open(prefix, SELECTED_CHAT_FRAME or DEFAULT_CHAT_FRAME)
end

local function paint(button)
    local entry = button.entry
    local r, g, b = getColor(entry)
    local active = entry.key == activeType and (not entry.number or entry.number == activeChannel)
    themes.PaintButton(button, active, r, g, b)
    if not db.channelColors then
        button.text:SetTextColor(unpack(db.textColor))
    elseif active and db.theme == "gold" then
        button.text:SetTextColor(1, 0.93, 0.75)
    elseif active or button.hover then
        button.text:SetTextColor(1, 1, 1)
    else
        button.text:SetTextColor(r, g, b)
    end
    button:SetAlpha(entry.usable and 1 or (db.theme == "classic" and 0.35 or 0.43))
end

local function paintVisible()
    for _, button in ipairs(buttons) do
        if button.entry then paint(button) end
    end
end

local function refreshActive(box)
    if not running then return end
    box = box or activeEditBox() or (DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox)
    if not box then return end
    local kind, number = box:GetAttribute("chatType"), box:GetAttribute("channelTarget")
    if issecretvalue and (issecretvalue(kind) or issecretvalue(number)) then kind, number = nil, nil end
    number = tonumber(number)
    if activeType == kind and activeChannel == number then return end
    activeType, activeChannel = kind, number
    paintVisible()
end

local function animateFade(self, elapsed)
    local current = self:GetAlpha()
    current = current + (fadeTarget - current) * math.min(1, elapsed * 14)
    if math.abs(current - fadeTarget) < 0.01 then
        current = fadeTarget
        self:SetScript("OnUpdate", nil)
    end
    self:SetAlpha(current)
end

local function refreshFade()
    if not running or not db.fade or not bar:IsShown() then
        bar:SetScript("OnUpdate", nil)
        bar:SetAlpha(1)
        return
    end
    local box = activeEditBox()
    fadeTarget = (bar:IsMouseOver() or (box and box:IsShown())) and 1 or 0.2
    if bar:GetAlpha() ~= fadeTarget then bar:SetScript("OnUpdate", animateFade) end
end

local function dragStart()
    if not db.locked or IsAltKeyDown() then
        bar:StartMoving()
        bar.moving = true
    end
end
local function dragStop()
    if not bar.moving then return end
    bar:StopMovingOrSizing()
    bar.moving = false
    local point, _, relativePoint, x, y = bar:GetPoint(1)
    db.point = {point, "UIParent", relativePoint, x, y}
    bar:SetUserPlaced(false)
end
local function place()
    local p = db.point
    bar:ClearAllPoints()
    bar:SetPoint(p[1], _G[p[2]] or UIParent, p[3], p[4], p[5])
end
bar:RegisterForDrag("LeftButton")
bar:SetScript("OnDragStart", dragStart)
bar:SetScript("OnDragStop", dragStop)
bar:SetScript("OnEnter", refreshFade)
bar:SetScript("OnLeave", refreshFade)

function channels.AddThemeChoices(menu)
    for _, theme in ipairs(themes.order) do
        local choice = theme
        menu:CreateRadio(themes.names[choice], function() return db.theme == choice end, function()
            if db.theme ~= choice then
                db.theme = choice
                channels.Apply()
            end
        end)
    end
end

local function contextMenu(owner)
    local entry = owner.entry
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateTitle(entry.name)
        channels.AddThemeChoices(menu:CreateButton("主题"))
        menu:CreateButton("编辑按钮文字和外观", function()
            channels.selected = entry.id
            TinyUI.OpenPage("channels")
        end)
        menu:CreateButton("隐藏此按钮", function()
            db.hidden[entry.id] = entry.name
            channels.Apply()
        end)
        if next(db.hidden) then
            local submenu = menu:CreateButton("恢复隐藏的按钮")
            for id, name in pairs(db.hidden) do
                local key = id
                submenu:CreateButton(type(name) == "string" and name or key, function()
                    db.hidden[key] = nil
                    channels.Apply()
                end)
            end
        end
        menu:CreateButton("显示全部按钮", function()
            wipe(db.hidden)
            channels.Apply()
        end)
        for _, item in ipairs({{"locked","锁定位置"},{"vertical","竖排"},{"onlyAvailable","仅显示可用频道"},
            {"fade","鼠标移开时淡出"},{"background","显示背景"},{"keepText","切换频道时保留草稿"}}) do
            local key = item[1]
            menu:CreateCheckbox(item[2], function() return db[key] end, function()
                db[key] = not db[key]
                channels.Apply()
            end)
        end
    end)
end

local function buttonAt(index)
    if buttons[index] then return buttons[index] end
    local button = CreateFrame("Button", nil, bar)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart", dragStart)
    button:SetScript("OnDragStop", dragStop)
    button.base = button:CreateTexture(nil, "BACKGROUND")
    button.base:SetAllPoints()
    button.fill = button:CreateTexture(nil, "BORDER")
    button.fill:SetAllPoints()
    button.accent = button:CreateTexture(nil, "ARTWORK")
    button.text = button:CreateFontString(nil, "OVERLAY")
    button.text:SetPoint("CENTER", 0, 1)
    button.text:SetShadowOffset(1, -1)
    button.text:SetShadowColor(0, 0, 0, 0.9)
    button:SetScript("OnEnter", function(self)
        self.hover = true
        paint(self)
        refreshFade()
        local entry = self.entry
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine((entry.number and entry.number .. ". " or "") .. entry.name, getColor(entry))
        if not entry.usable then GameTooltip:AddLine("当前不可用", 1, 0.35, 0.35) end
        GameTooltip:AddLine("左键发言，右键设置", 0.75, 0.75, 0.75)
        GameTooltip:AddLine(db.locked and "按住 Alt 拖动" or "拖动以移动", 0.55, 0.55, 0.55)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function(self)
        self.hover = false
        if self.entry then paint(self) end
        GameTooltip:Hide()
        refreshFade()
    end)
    button:SetScript("OnClick", function(self, mouseButton)
        if not self.entry then return end
        if mouseButton == "RightButton" then contextMenu(self)
        elseif self.entry.usable then openChannel(self.entry) end
    end)
    buttons[index] = button
    return button
end

local function layout()
    local count, offset, cross, thickness, longest = 0, PAD, PAD, 0, 1
    local grouped = db.theme == "groups"
    local hasSegments = grouped or db.theme == "gold"
    local previousFamily, segment
    local segmentCount = 0
    local screenSpan = (db.vertical and UIParent:GetHeight() or UIParent:GetWidth()) / db.scale
    local font = (db.chatFont and ChatFontNormal and ChatFontNormal:GetFont()) or STANDARD_TEXT_FONT
    local fontSize = db.fontSize > 0 and db.fontSize or math.floor(db.size * 0.52 + 0.5)
    local height = math.max(db.size, fontSize + 6)
    for _, entry in ipairs(entries) do
        if not db.hidden[entry.id] and (entry.usable or entry.always or not db.onlyAvailable) then
            count = count + 1
            local button = buttonAt(count)
            button.entry = entry
            button.text:SetFont(font, fontSize, db.outline and "OUTLINE" or "")
            local text = channels.Label(entry):gsub("|", "||")
            button.text:SetText(text)
            local width = math.max(db.size, math.ceil(button.text:GetStringWidth()) + 8)
            local span = db.vertical and height or width
            local newGroup = grouped and previousFamily and previousFamily ~= entry.family
            local groupGap = newGroup and 5 or 0
            if offset > PAD and screenSpan > 0 and offset + groupGap + span + PAD > screenSpan then
                cross = cross + thickness + db.spacing
                offset, thickness, segment = PAD, 0, nil
            else
                offset = offset + groupGap
            end
            local x, y = db.vertical and cross or offset, db.vertical and offset or cross
            if hasSegments then
                if not segment or newGroup then
                    segmentCount = segmentCount + 1
                    segment = themes.BeginSegment(bar, segmentCount, x, y)
                end
                segment.spanWidth = math.max(segment.spanWidth, x + width - segment.startX)
                segment.spanHeight = math.max(segment.spanHeight, y + height - segment.startY)
            end
            previousFamily = entry.family
            thickness = math.max(thickness, db.vertical and width or height)
            longest = math.max(longest, offset + span + PAD)
            button:SetSize(width, height)
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", x, -y)
            themes.ArrangeButton(button, db.theme, width)
            offset = offset + span + db.spacing
            button:Show()
            paint(button)
        end
    end
    for i = count + 1, #buttons do
        buttons[i].entry = nil
        buttons[i]:Hide()
    end
    local breadth = cross + thickness + PAD
    bar:SetSize(db.vertical and breadth or longest, db.vertical and longest or breadth)
    bar:SetScale(db.scale)
    themes.FinishSegments(bar, segmentCount, db.theme, db.vertical)
    local rgb = db.backgroundColor
    bar.background:SetColorTexture(rgb[1], rgb[2], rgb[3], db.backgroundOpacity / 100)
    bar.background:SetShown(db.background)
    for _, line in ipairs(edges) do line:SetShown(db.background and db.backgroundOpacity > 0) end
    bar:SetShown(count > 0)
    refreshFade()
end

local events = CreateFrame("Frame")
local updates = {
    PLAYER_ENTERING_WORLD = "all",
    GROUP_ROSTER_UPDATE = "groups", PARTY_LEADER_CHANGED = "groups",
    PLAYER_GUILD_UPDATE = "groups", GUILD_ROSTER_UPDATE = "groups",
    CHANNEL_UI_UPDATE = "channels", CHAT_MSG_CHANNEL_NOTICE = "channels",
    DISPLAY_SIZE_CHANGED = "layout", UI_SCALE_CHANGED = "layout",
    UPDATE_CHAT_COLOR = "color",
}
local hookedBoxes = {}
local function hookEditBoxes()
    for i = 1, NUM_CHAT_WINDOWS or 10 do
        local box = _G["ChatFrame" .. i .. "EditBox"]
        if box and not hookedBoxes[box] then
            hookedBoxes[box] = true
            box:HookScript("OnAttributeChanged", function(self, key)
                if key == "chattype" or key == "chatType" or key == "channeltarget" or key == "channelTarget" then
                    refreshActive(self)
                end
            end)
            box:HookScript("OnShow", function(self)
                refreshActive(self)
                if running then refreshFade() end
            end)
            box:HookScript("OnHide", function() if running then refreshFade() end end)
        end
    end
end

function channels.Apply()
    local enable = db.enabled and not channels.legacyActive
    if enable ~= running then
        running = enable
        for name in pairs(updates) do
            if running then events:RegisterEvent(name) else events:UnregisterEvent(name) end
        end
        if running then
            collect()
            hookEditBoxes()
        end
    end
    if running then
        layout()
        refreshActive()
    else
        bar:Hide()
        refreshFade()
    end
    if channels.RefreshSettings then channels.RefreshSettings() end
end

function channels.GetEntries()
    if not running then collect() end
    return entries
end

local function queueLayout(kind)
    if not running then return end
    pendingWork[kind] = true
    if pending then return end
    pending = true
    C_Timer.After(0.05, function()
        pending = false
        local all, groups, joined, force = pendingWork.all, pendingWork.groups, pendingWork.channels, pendingWork.layout
        wipe(pendingWork)
        if not running then return end
        local changed = (all or groups) and updateGroups()
        if (all or joined) and updateJoined(GetChannelList()) then changed = true end
        if changed or all or force then channels.Apply() end
    end)
end

local function reset()
    db = loadSettings({})
    TinyUIDB.chatChannels, channels.db = db, db
    place()
    if running then collect() end
    channels.Apply()
end

function channels.ResetPosition()
    db.point = CopyTable(defaults.point)
    place()
end

local function slash(message)
    local cmd, arg = (message or ""):lower():match("^(%S*)%s*(.-)$")
    local n = tonumber(arg)
    if cmd == "" or cmd == "settings" then TinyUI.OpenPage("channels"); return
    elseif cmd == "lock" or cmd == "unlock" then db.locked = cmd == "lock"
    elseif cmd == "horizontal" or cmd == "vertical" then db.vertical = cmd == "vertical"
    elseif (cmd == "size" or cmd == "scale") and n then
        db[cmd] = math.max(ranges[cmd][1], math.min(ranges[cmd][2], cmd == "size" and math.floor(n) or n))
    elseif cmd == "bg" then db.background = not db.background
    elseif cmd == "fade" then db.fade = not db.fade
    elseif cmd == "avail" then db.onlyAvailable = not db.onlyAvailable
    elseif cmd == "showall" then wipe(db.hidden)
    elseif cmd == "reset" then reset(); return
    else print("TinyUI 频道快捷条  /qch 打开设置。支持 lock、unlock、vertical、horizontal、size、scale、bg、fade、avail、showall、reset"); return end
    channels.Apply()
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= addonName then return end
        self:UnregisterEvent(event)
        TinyUIDB = type(TinyUIDB) == "table" and TinyUIDB or {}
        local saved = TinyUIDB.chatChannels
        db = loadSettings(type(saved) == "table" and saved or {})
        TinyUIDB.chatChannels, channels.db = db, db
        self:RegisterEvent("PLAYER_LOGIN")
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent(event)
        local _, legacyLoaded = C_AddOns.IsAddOnLoaded("QuickChannels")
        channels.legacyActive = legacyLoaded and _G.QuickChannelsBar ~= nil
        if not channels.legacyActive then
            SLASH_TINYUICHANNELS1, SLASH_TINYUICHANNELS2 = "/qch", "/quickchannels"
            SlashCmdList.TINYUICHANNELS = slash
        end
        place()
        channels.Apply()
    elseif event == "UPDATE_CHAT_COLOR" then paintVisible()
    else queueLayout(updates[event]) end
end)
