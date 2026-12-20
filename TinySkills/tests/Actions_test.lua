-- Run from the TinySkills directory: lua tests/Actions_test.lua
-- These tests exercise real Actions.lua with a minimal stateful WoW API mock.
local cases, passed = {}, 0
local unpack = table.unpack or unpack

local function Equal(actual, expected, message)
    assert(actual == expected, (message or "unexpected value") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

local function World()
    local world = { book = {}, names = {}, bars = {}, timers = {}, messages = {}, scans = 0, frames = {}, changes = 0 }
    Enum = { SpellBookSpellBank = { Player = 0 }, SpellBookItemType = { Spell = 1, FutureSpell = 2 }, SpellBookSkillLineIndex = { General = 1 } }
    C_Timer = { After = function(_, callback) world.timers[#world.timers + 1] = callback end }
    C_SpellBook = {
        GetNumSpellBookSkillLines = function() world.scans = world.scans + 1; return 2 end,
        GetSpellBookSkillLineInfo = function(index)
            return { itemIndexOffset = index == 1 and 0 or #world.general, numSpellBookItems = index == 1 and #world.general or #world.book }
        end,
        GetSpellBookItemInfo = function(index)
            local entry = index <= #world.general and world.general[index] or world.book[index - #world.general]
            return { spellID = entry.id, name = entry.name, itemType = entry.itemType or 1, isPassive = entry.passive, isOffSpec = entry.offspec }
        end,
        IsSpellBookItemLowRank = function(index)
            local entry = index <= #world.general and world.general[index] or world.book[index - #world.general]
            return entry.low == true
        end,
    }
    world.general = {}
    C_Spell = {
        GetSpellName = function(id) return world.names[id] end,
        PickupSpell = function(id) world.cursor = { "spell", id }; world:Fire("CURSOR_CHANGED") end,
    }
    function CreateFrame()
        local frame = { events = {} }
        function frame:RegisterEvent(event) self.events[event] = true end
        function frame:UnregisterEvent(event) self.events[event] = nil end
        function frame:SetScript(_, callback) self.callback = callback end
        world.frames[#world.frames + 1] = frame
        return frame
    end
    function InCombatLockdown() return world.combat == true end
    function GetCursorInfo() if world.cursor then return unpack(world.cursor) end end
    function ClearCursor() world.cursor = nil; world:Fire("CURSOR_CHANGED") end
    function GetActionInfo(slot)
        local action = world.bars[slot]
        if action then return unpack(action) end
    end
    function HasAction(slot) return world.bars[slot] ~= nil end
    function PlaceAction(slot)
        local previous = world.bars[slot]
        world.bars[slot], world.cursor = world.cursor, previous
        world.changes = world.changes + 1
        world:Fire("CURSOR_CHANGED")
    end
    function PickupAction(slot)
        world.cursor, world.bars[slot] = world.bars[slot], nil
        world.changes = world.changes + 1
        world:Fire("CURSOR_CHANGED")
    end
    local function Bar(start)
        local bar = { visible = true, actionButtons = {} }
        function bar:IsVisible() return self.visible end
        function bar:GetEffectiveAlpha() return 1 end
        for index = 1, 12 do bar.actionButtons[index] = { action = start + index - 1 } end
        return bar
    end
    MainActionBar = Bar(1)
    local starts = { 61, 49, 25, 37, 145, 157, 169 }
    local names = { "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft", "MultiBar5", "MultiBar6", "MultiBar7" }
    world.extra = {}
    for index, name in ipairs(names) do
        local bar = Bar(starts[index])
        bar.enabled = false
        _G[name] = bar
        world.extra[index] = bar
        _G["MultiBar" .. index .. "_IsVisible"] = function() return bar.enabled end
    end
    function world:Fire(event, ...)
        for _, frame in ipairs(self.frames) do
            if frame.events[event] then frame.callback(frame, event, ...) end
        end
    end
    function world:Flush()
        local rounds = 0
        while #self.timers > 0 do
            rounds = rounds + 1
            assert(rounds < 20, "timer loop")
            local batch = self.timers
            self.timers = {}
            for _, callback in ipairs(batch) do callback() end
        end
    end
    function world:Spell(id, name, low, passive, offspec)
        self.names[id] = name
        self.book[#self.book + 1] = { id = id, name = name, low = low, passive = passive, offspec = offspec }
    end
    function world:Start()
        self.ns = { db = { upgradeRanks = true, placeNewSpells = true, preserveLowerRanks = true, messages = true, protectedSlots = {} },
            Print = function(message) self.messages[#self.messages + 1] = message end }
        assert(loadfile("Actions.lua"))("TinySkills", self.ns)
        self.ns.Actions:Initialize()
    end
    function world:Learn(id, line, isGuild) self:Fire("LEARNED_SPELL_IN_SKILL_LINE", id, line or 2, isGuild or false) end
    function world:ID(slot) return self.bars[slot] and self.bars[slot][2] end
    function world:FillMain()
        for slot = 1, 12 do self.bars[slot] = { "macro", 900 + slot } end
    end
    return world
end

local function Case(name, run) cases[#cases + 1] = { name = name, run = run } end

Case("automatic upgrades preserve deliberate lower ranks", function()
    local w = World()
    w:Spell(100, "奥术射击", true); w:Spell(101, "奥术射击")
    w.bars[1], w.bars[2] = { "spell", 101 }, { "spell", 100 }
    w:Start()
    w.book[2].low = true; w:Spell(50, "奥术射击")
    w:Learn(50); w:Flush()
    Equal(w:ID(1), 50); Equal(w:ID(2), 100); Equal(w.cursor, nil)
end)

Case("manual upgrade respects protected slots, macros and items", function()
    local w = World()
    w:Spell(101, "射击", true); w:Spell(102, "射击")
    w.bars[1], w.bars[2], w.bars[3], w.bars[4] = { "spell", 101 }, { "spell", 101 }, { "macro", 3 }, { "item", 42 }
    w:Start(); w.ns.Actions:SetProtectedSlot(2, true)
    w.ns.Actions:UpgradeNow()
    Equal(w:ID(1), 102); Equal(w:ID(2), 101); Equal(w:ID(3), 3); Equal(w:ID(4), 42)
end)

Case("manual upgrade skips explicitly excluded spell IDs but resolves unknown ranks by name", function()
    local w = World()
    w:Spell(101, "射击", nil, false, true)
    w:Spell(102, "射击")
    w.names[100] = "射击"
    w.bars[1], w.bars[2] = { "spell", 101 }, { "spell", 100 }
    w:Start()
    w.ns.Actions:UpgradeNow()
    Equal(w:ID(1), 101)
    Equal(w:ID(2), 102)
end)

Case("a same-name off-spec button does not suppress placement of a newly learned skill", function()
    local w = World()
    w:Spell(101, "射击", nil, false, true)
    w.bars[1] = { "spell", 101 }
    w:Start()
    w:Spell(102, "射击"); w:Learn(102); w:Flush()
    Equal(w:ID(1), 101)
    Equal(w:ID(2), 102)
end)

Case("new spells use primary empty slot without moving existing actions", function()
    local w = World(); w.bars[1] = { "item", 42 }; w:Start()
    w:Spell(201, "震荡射击"); w:Learn(201); w:Flush()
    Equal(w:ID(1), 42); Equal(w:ID(2), 201)
end)

Case("full main bar falls through to enabled side bar", function()
    local w = World(); w:FillMain(); w.extra[1].enabled = true; w:Start()
    w:Spell(201, "震荡射击"); w:Learn(201); w:Flush()
    Equal(w:ID(61), 201); Equal(w:ID(1), 901)
end)

Case("hidden, disabled and protected destinations are skipped", function()
    local w = World(); w:FillMain()
    w.extra[1].enabled, w.extra[1].visible = true, false
    w.extra[3].enabled = true
    w:Start(); w.ns.Actions:SetProtectedSlot(25, true)
    w:Spell(201, "震荡射击"); w:Learn(201); w:Flush()
    Equal(w:ID(61), nil); Equal(w:ID(49), nil); Equal(w:ID(25), nil); Equal(w:ID(26), 201)
end)

Case("current primary page is respected, bonus page is excluded", function()
    local w = World()
    for i, button in ipairs(MainActionBar.actionButtons) do button.action = i + 12 end
    w:Start(); w:Spell(201, "震荡射击"); w:Learn(201); w:Flush()
    Equal(w:ID(13), 201); Equal(w:ID(1), nil)
    for i, button in ipairs(MainActionBar.actionButtons) do button.action = i + 72 end
    w:Spell(202, "多重射击"); w:Learn(202); w:Flush()
    Equal(w:ID(73), nil)
end)

Case("combat defers work until leaving combat", function()
    local w = World(); w:Start(); local scans = w.scans
    w.combat = true; w:Spell(201, "震荡射击"); w:Learn(201); w:Flush()
    Equal(w.changes, 0); Equal(w.scans, scans)
    w.combat = false; w:Fire("PLAYER_REGEN_ENABLED"); w:Flush()
    Equal(w:ID(1), 201)
end)

Case("held item survives processing and work resumes when cursor clears", function()
    local w = World(); w:Start(); w.cursor = { "item", 9001 }
    w:Spell(201, "震荡射击"); w:Learn(201); w:Flush()
    Equal(w.cursor[2], 9001); Equal(w.changes, 0)
    w.cursor = nil; w:Fire("CURSOR_CHANGED"); w:Flush()
    Equal(w:ID(1), 201); Equal(w.cursor, nil)
end)

Case("undo restores upgraded buttons and removes only new placements", function()
    local w = World(); w:Spell(101, "射击"); w.bars[1] = { "spell", 101 }; w:Start()
    w.book[1].low = true; w:Spell(102, "射击"); w:Spell(201, "震荡射击")
    w:Learn(102); w:Learn(201); w:Flush()
    Equal(w:ID(1), 102); Equal(w:ID(2), 201)
    w.ns.Actions:Undo()
    Equal(w:ID(1), 101); Equal(w:ID(2), nil); Equal(w.cursor, nil)
end)

Case("undo skips destinations edited after automatic placement", function()
    local w = World(); w:Start(); w:Spell(201, "震荡射击"); w:Learn(201); w:Flush()
    w.bars[1] = { "macro", 99 }
    w.ns.Actions:Undo()
    Equal(w:ID(1), 99); Equal(w.bars[1][1], "macro")
end)

Case("passive, General and off-spec entries do not become action buttons", function()
    local w = World(); w:Start()
    w:Spell(201, "被动", nil, true); w:Spell(202, "非当前专精", nil, false, true)
    w.general[1] = { id = 203, name = "炼金术" }; w.names[203] = "炼金术"
    w:Learn(201); w:Learn(202); w:Learn(203, 1); w:Flush()
    Equal(w.changes, 0)
end)

Case("learning event bursts are merged into one scan and leave no timer", function()
    local w = World(); w:Start(); local scans = w.scans
    w:Spell(201, "震荡射击"); w:Spell(202, "多重射击")
    for _ = 1, 20 do w:Learn(201); w:Fire("SPELLS_CHANGED") end
    w:Learn(202)
    Equal(#w.timers, 1); w:Flush()
    Equal(w.scans, scans + 1); Equal(w.changes, 2); Equal(#w.timers, 0)
end)

Case("spellbook changes without a learn never scan action slots", function()
    local w = World(); w:Start()
    local get, reads = GetActionInfo, 0
    GetActionInfo = function(slot) reads = reads + 1; return get(slot) end
    local scans = w.scans
    w:Fire("SPELLS_CHANGED"); w:Flush()
    Equal(w.scans, scans + 1); Equal(reads, 0); Equal(w.changes, 0)
end)

Case("a delayed book entry waits for a book event without polling the cursor", function()
    local w = World(); w:Start()
    w:Learn(201); w:Flush()
    w:Fire("SPELLS_CHANGED"); w:Flush()
    w:Fire("CURSOR_CHANGED"); w:Fire("PLAYER_REGEN_ENABLED")
    Equal(#w.timers, 0); Equal(w.changes, 0)
    w:Spell(201, "震荡射击"); w:Fire("SPELLS_CHANGED"); w:Flush()
    Equal(w:ID(1), 201)
    w:Fire("SPELLS_CHANGED"); w:Flush()
    Equal(w.changes, 1)
end)

Case("a temporarily future rank keeps the pre-learn rank and preserves lower buttons", function()
    local w = World(); w:Spell(100, "射击", true); w:Spell(101, "射击")
    w.bars[1], w.bars[2] = { "spell", 101 }, { "spell", 100 }
    w:Start(); w:Learn(102)
    local oldBook = w.book
    w.book = { { id = 102, name = "射击", itemType = Enum.SpellBookItemType.FutureSpell } }
    w:Flush(); Equal(w.changes, 0)
    w.book = oldBook; w.book[2].low = true; w:Spell(102, "射击")
    w:Fire("SPELLS_CHANGED"); w:Flush()
    Equal(w:ID(1), 102); Equal(w:ID(2), 100); Equal(w.changes, 1)
end)

Case("one batch of distinct new skills scans the bars once", function()
    local w = World(); w:Start()
    local get, reads = GetActionInfo, 0
    GetActionInfo = function(slot) reads = reads + 1; return get(slot) end
    for id = 201, 203 do w:Spell(id, "技能" .. id); w:Learn(id) end
    w:Flush()
    Equal(w.changes, 3); Equal(reads, 183) -- 180 slots, plus verification of three placements.
end)

Case("successive book updates advance the intermediate rank without touching a deliberate lower rank", function()
    local w = World(); w:Spell(100, "射击", true); w:Spell(101, "射击")
    w.bars[1], w.bars[2] = { "spell", 101 }, { "spell", 100 }; w:Start()
    w:Learn(102); w:Learn(103); w.book[2].low = true; w:Spell(102, "射击"); w:Flush()
    Equal(w:ID(1), 102)
    w.bars[3] = { "spell", 101 }
    w.book[3].low = true; w:Spell(103, "射击"); w:Fire("SPELLS_CHANGED"); w:Flush()
    Equal(w:ID(1), 103); Equal(w:ID(2), 100); Equal(w:ID(3), 101)
end)

Case("a delayed second rank does not re-add a newly placed spell the player removed", function()
    local w = World(); w:Start(); w:Learn(201); w:Learn(202)
    w:Spell(201, "震荡射击"); w:Flush(); Equal(w:ID(1), 201)
    w.bars[1] = nil; w.book[1].low = true
    w:Spell(202, "震荡射击"); w:Fire("SPELLS_CHANGED"); w:Flush()
    Equal(w.changes, 1); Equal(w:ID(1), nil)
end)

Case("excluded and disabled-time notices do not later backfill the bar", function()
    local w = World(); w:Start()
    w:Spell(201, "被动", nil, true); w:Spell(202, "其他专精", nil, false, true)
    w:Learn(201); w:Learn(202); w:Learn(203, 1); w:Learn(204, 2, true); w:Flush()
    w.book[1].passive, w.book[2].offspec = false, false
    w:Spell(203, "专业"); w:Spell(204, "公会"); w:Fire("SPELLS_CHANGED"); w:Flush()
    Equal(w.changes, 0)
    w:Learn(205); w:Flush()
    w.ns.db.upgradeRanks, w.ns.db.placeNewSpells = false, false
    w.ns.Actions:RefreshSettings()
    w.ns.db.placeNewSpells = true; w.ns.Actions:RefreshSettings()
    w:Spell(205, "关闭前通知"); w:Fire("SPELLS_CHANGED"); w:Flush()
    Equal(w.changes, 0)
end)

Case("full bars report missing space without overwriting actions", function()
    local w = World(); w:FillMain(); w:Start()
    w:Spell(201, "震荡射击"); w:Learn(201); w:Flush()
    Equal(w.changes, 0); assert(w.messages[#w.messages]:find("没有可用空位", 1, true))
end)

Case("rank upgrades do not re-add a deliberately removed spell family", function()
    local w = World(); w:Spell(101, "射击"); w:Start()
    w.book[1].low = true; w:Spell(102, "射击"); w:Learn(102); w:Flush()
    Equal(w.changes, 0)
end)

Case("disabled automation performs no scans and does not backfill later", function()
    local w = World(); w:Start()
    w.ns.db.upgradeRanks, w.ns.db.placeNewSpells = false, false
    w.ns.Actions:RefreshSettings(); w:Flush(); local scans = w.scans
    w:Spell(201, "震荡射击"); w:Learn(201); w:Fire("SPELLS_CHANGED"); w:Flush()
    Equal(w.scans, scans); Equal(w.changes, 0)
    w.ns.db.placeNewSpells = true; w.ns.Actions:RefreshSettings(); w:Flush()
    Equal(w.changes, 0)
end)

Case("automatic messages can be disabled without muting manual feedback", function()
    local w = World(); w:Start(); w.ns.db.messages = false
    w:Spell(201, "震荡射击"); w:Learn(201); w:Flush()
    Equal(#w.messages, 0); Equal(w:ID(1), 201)
    w.ns.Actions:UpgradeNow(); assert(#w.messages > 0)
end)

Case("addon startup keeps saved preferences and does not rewrite existing actions", function()
    local w = World()
    TinySkillsDB = { upgradeRanks = false }
    SlashCmdList = {}
    DEFAULT_CHAT_FRAME = { AddMessage = function(_, message) w.messages[#w.messages + 1] = message end }
    local ns = {}
    assert(loadfile("Core.lua"))("TinySkills", ns)
    assert(loadfile("Actions.lua"))("TinySkills", ns)
    assert(loadfile("Settings.lua"))("TinySkills", ns)
    w:Fire("PLAYER_LOGIN")
    Equal(ns.db.upgradeRanks, false)
    Equal(ns.db.placeNewSpells, true)
    Equal(ns.db.preserveLowerRanks, true)
    Equal(w.changes, 0)
    SlashCmdList.TINYSKILLS("protect 7")
    Equal(ns.db.protectedSlots[7], true)
    SlashCmdList.TINYSKILLS("unprotect 7")
    Equal(ns.db.protectedSlots[7], nil)
end)

for _, test in ipairs(cases) do
    local ok, message = pcall(test.run)
    if not ok then error(test.name .. ": " .. tostring(message), 0) end
    passed = passed + 1
    print("PASS " .. test.name)
end
print(string.format("%d behavior tests passed", passed))
