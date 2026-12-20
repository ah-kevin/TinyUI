local _, private = ...
local buttons = {}
private.MinimapButtons = buttons

local function Icons()
    return LibStub and LibStub("LibDBIcon-1.0", true)
end
buttons.Icons = Icons

local function Unavailable(name)
    if not C_AddOns.DoesAddOnExist(name) then return "未安装" end
    local guid = UnitGUID("player")
    if issecretvalue and issecretvalue(guid) then return "角色信息暂不可用" end
    if C_AddOns.GetAddOnEnableState(name, guid) == Enum.AddOnEnableState.None then
        return "已禁用"
    end
    local _, loaded = C_AddOns.IsAddOnLoaded(name)
    if not loaded then return "未加载" end
end

-- Resolve the active database on every action. In particular, the zhCN
-- Experience Forever patch can switch AceDB instances without a reload.
local function Experience()
    local ace = LibStub and LibStub("AceAddon-3.0", true)
    return ace and ace:GetAddon("ExperienceForever", true)
end

local function Registered(name)
    local icons = Icons()
    return icons and icons:IsRegistered(name)
end

local function TipProfile()
    local lib = LibStub and LibStub("LibFroznFunctions-1.0", true)
    local db = lib and lib.GetDbFromLibAceDB and lib:GetDbFromLibAceDB("TipTac_Config")
    return db and db.profile
end

local function WorldMap()
    local mod = OpenMap and OpenMap.GetModule and OpenMap:GetModule("worldmap")
    if mod and mod.enabled and mod.db and mod.RefreshLauncher then return mod end
end

-- These adapters use the owning addon's current profile or toggle. The broker
-- key is the registration name, which can differ from the addon directory.
local entries = {
    {
        name = "TinyUI", icon = 10, title = "TinyUI", detail = "设置中心 · /tui · 账号共享",
        read = function()
            if TinyUIMinimapButton then return not TinyUIDB.minimapHidden end
        end,
        write = function(show)
            TinyUIDB.minimapHidden = not show or nil
            TinyUIMinimapButton:SetShown(show)
        end,
        open = function() TinyUI.OpenPage("overview") end,
    },
    {
        name = "QuestItemCleaner", icon = 7, title = "QuestItemCleaner", detail = "任务物品清理 · /qi · 账号共享",
        command = "QUESTITEMCLEANER", dialog = "QuestItemCleanerFrame",
        read = function()
            if QuestItemCleanerMinimapButton and QuestItemCleanerDB and SlashCmdList.QUESTITEMCLEANER then
                return not QuestItemCleanerDB.minimapHidden
            end
        end,
        write = function() SlashCmdList.QUESTITEMCLEANER("minimap") end,
    },
    {
        name = "ExperienceForever", icon = 8, title = "Experience Forever", detail = "经验条 · /ef · 当前配置",
        command = "ACECONSOLE_EF",
        read = function()
            local addon = Experience()
            if addon and addon.MinimapButton and addon.db and addon.db.global.minimap then
                return not addon.db.global.minimap.hide
            end
        end,
        write = function(show)
            local addon = Experience()
            addon.db.global.minimap.hide = not show
            addon.MinimapButton:SetShown(show)
        end,
    },
    {
        name = "ForeverBestiaryPetHunter", icon = 3, title = "Forever Bestiary (Pet Hunter)",
        detail = "猎人宠物图鉴 · /bestiary · 账号共享",
        command = "FBPETHUNTER", dialog = "FBPetHunterFrame",
        read = function()
            local opts = ForeverBestiaryPetHunterDB and ForeverBestiaryPetHunterDB.opts
            if opts and FBPetHunterMinimapButton and SlashCmdList.FBPETHUNTER then
                return not not opts.minimap
            end
        end,
        write = function() SlashCmdList.FBPETHUNTER("minimap") end,
    },
    {
        name = "DBM-Core", icon = 2, broker = "DBM", title = "DBM", detail = "首领提醒 · /dbm · 账号共享",
        command = "DEADLYBOSSMODS", dialog = "DBM_GUI_OptionsFrame",
        read = function()
            if DBM and DBM.ToggleMinimapButton and DBM_MinimapIcon and Registered("DBM") then
                return not DBM_MinimapIcon.hide
            end
        end,
        write = function() DBM:ToggleMinimapButton() end,
    },
    {
        name = "Questie", icon = 9, broker = "Questie", title = "Questie", detail = "任务追踪 · /questie · 当前配置",
        command = "ACECONSOLE_QUESTIE",
        read = function()
            local profile = Questie and Questie.db and Questie.db.profile
            local icon = QuestieLoader and QuestieLoader:ImportModule("MinimapIcon")
            if profile and profile.minimap and Registered("Questie") and icon and icon.Toggle then
                return not profile.minimap.hide
            end
        end,
        write = function(show) QuestieLoader:ImportModule("MinimapIcon").Toggle(show) end,
    },
    {
        name = "GoodRange", broker = "GoodRange", icon = 2, title = "Good Range",
        detail = "距离标尺 · /grange · 角色独立", command = "GOODRANGE",
    },
    {
        name = "TipTac", broker = "TipTac", icon = 6, title = "TipTac",
        detail = "鼠标提示 · /tip · 当前配置", command = "TIPTAC",
        read = function()
            local profile = TipProfile()
            if profile and TipTac and TipTac.ApplyConfig and Registered("TipTac") then
                return profile.showMinimapIcon ~= false
            end
        end,
        write = function(show)
            TipProfile().showMinimapIcon = show
            TipTac:ApplyConfig()
        end,
    },
    {
        name = "Lueur", broker = "Lueur", icon = 5, title = "Lueur",
        detail = "采集高亮 · /lueur · 账号共享", command = "LUEUR", argument = "menu", dialog = "LueurMenu",
        read = function()
            if LueurDB and LueurDB.minimap and SlashCmdList.LUEUR
                and (LueurMinimapButton or Registered("Lueur")) then
                return not LueurDB.minimap.hide
            end
        end,
        write = function() SlashCmdList.LUEUR("minimap") end,
    },
    {
        name = "ProcDoc", icon = 4, title = "ProcDoc",
        detail = "技能触发提醒 · /procdoc · 账号共享", command = "PROCDOC", dialog = "ProcDocOptionsFrame",
        read = function()
            if ProcDocDB and ProcDocDB.globalVars and SlashCmdList.PROCDOC then
                return not ProcDocDB.globalVars.minimapHide
            end
        end,
        write = function() SlashCmdList.PROCDOC("minimap") end,
    },
    {
        name = "DungeonsForever", broker = "DungeonsForever", icon = 7, title = "无限副本手册",
        detail = "副本资料 · /df · 账号共享", command = "DUNGEONSFOREVER",
    },
    {
        name = "GearInsight_Forever", broker = "GearInsight_Forever", icon = 1, title = "GearInsight 无限版",
        detail = "装备与组队 · /gif · 账号共享", command = "GEARINSIGHTFOREVER", dialog = "GearInsightForeverMain",
        read = function()
            local gi = GearInsightForever
            if gi and gi.SetMinimapShown and gi.MinimapButton and gi.db and gi.db.minimap then
                return not gi.db.minimap.hide
            end
        end,
        write = function(show) GearInsightForever.SetMinimapShown(show) end,
    },
    {
        -- The live ShowMinimapIcon switch is private and overwrites the saved
        -- value at logout. The broker's hide bit alone would not survive login.
        name = "Leatrix_Plus", broker = "Leatrix_Plus", icon = 10, title = "Leatrix Plus",
        detail = "界面增强 · /ltp → 设置 → 显示小地图按钮", command = "Leatrix_Plus",
        read = function()
            if LeaPlusDB and Registered("Leatrix_Plus") then return not LeaPlusDB.hide end
        end,
    },
    {
        name = "NytheraFonts", broker = "NytheraFonts", icon = 5, title = "Nythera Fonts",
        detail = "战斗字体 · /nfont · 账号共享", command = "NYTHERAFONTS",
        read = function()
            if NytheraFontsDB and NytheraFontsDB.minimap and SlashCmdList.NYTHERAFONTS
                and (NytheraFontsMinimapButton or Registered("NytheraFonts")) then
                return not NytheraFontsDB.minimap.hide
            end
        end,
        write = function() SlashCmdList.NYTHERAFONTS("minimap") end,
    },
    {
        name = "DungeonMaps", icon = 9, title = "Dungeon Maps",
        detail = "副本地图 · /dmaps options · 账号共享", command = "DUNGEONMAPS", argument = "options",
        -- /dmaps minimap changes the dungeon overlay, not its launcher.
        read = function()
            if DungeonMapsDB and DungeonMapsDB.minimapButton and DungeonMapsMinimapButton then
                return not DungeonMapsDB.minimapButton.hide
            end
        end,
        write = function(show)
            DungeonMapsDB.minimapButton.hide = not show
            DungeonMapsMinimapButton:SetShown(show)
        end,
    },
    {
        name = "OpenMap", icon = 9, title = "OpenMap",
        detail = "世界地图 · /openmap · 账号共享", command = "OPENMAP",
        read = function()
            local mod = WorldMap()
            if mod then return not not mod.db.minimapButton end
        end,
        write = function(show)
            local mod = WorldMap()
            mod.db.minimapButton = show
            mod.RefreshLauncher()
        end,
    },
    {
        name = "Polestar", icon = 4, title = "Polestar",
        detail = "练级导航 · /polestar options · 账号共享", command = "POLESTAR", argument = "options",
        read = function()
            if Polestar and Polestar.Get and Polestar.Set then return Polestar.Get("maps.minimapButton") end
        end,
        write = function(show) Polestar.Set("maps.minimapButton", show) end,
    },
    {
        name = "PostaForever", icon = 7, title = "PostaForever",
        detail = "邮箱增强 · /pf options · 小地图按钮", command = "POSTAFOREVER", argument = "options",
        read = function()
            local settings = PostaForeverDB and PostaForeverDB.settings
            if settings then return settings.minimapButton, PostaForeverMinimapButton == nil end
        end,
        -- Only PostaForever can build its launcher if it was hidden at login.
        write = function(show)
            PostaForeverDB.settings.minimapButton = show
            PostaForeverMinimapButton:SetShown(show)
        end,
    },
    {
        name = "Grid2", broker = "Grid2", icon = 0, title = "Grid2",
        detail = "团队框架 · /grid2 · 需启用 Grid2LDB", command = "ACECONSOLE_GRID2",
        read = function()
            if Grid2 and Grid2.SetMinimapIcon and Registered("Grid2") then
                return Grid2:SetMinimapIcon("query")
            end
        end,
        write = function(show) Grid2:SetMinimapIcon(show) end,
    },
}

local function brokerButton(entry)
    local icons = Icons()
    if icons and icons.GetMinimapButton then return icons:GetMinimapButton(entry.broker), icons end
end

-- LibDBIcon Show/Hide only changes the frame. A normal registered db holds
-- the owner's hide preference. Do not invent an account override for icons
-- without a settings table, or infer visibility from alpha (hover fading).
local function readBroker(entry)
    local button, icons = brokerButton(entry)
    if not button then return end
    local db = button.db
    if type(db) == "table" and (db.hide == nil or type(db.hide) == "boolean") then
        return not db.hide, not (icons.Show and icons.Hide)
    end
    return button:IsShown(), true
end

local function writeBroker(show, entry)
    local button, icons = brokerButton(entry)
    local db, old = button.db, button.db.hide
    db.hide = not show
    local method = show and icons.Show or icons.Hide
    local ok, err = pcall(method, icons, entry.broker)
    if not ok then
        db.hide = old
        error(err)
    end
end

local handled = {}
for _, entry in ipairs(entries) do
    handled[entry.broker or entry.name] = true
    if entry.broker and not entry.read then entry.read, entry.write = readBroker, writeBroker end
end

-- Addons can use arbitrary broker identifiers, independent of their folder name.
-- Never execute a foreign launcher click to guess which action opens settings.
local function discovered(name)
    local entry = { broker = name, title = name, icon = 0, read = readBroker, write = writeBroker }
    local ok, button = pcall(brokerButton, entry)
    local data = ok and button and button.dataObject
    local label = type(data) == "table" and data.label
    if type(label) == "string" and not (issecretvalue and issecretvalue(label)) and label ~= "" then
        entry.title = label
    end
    entry.detail = "自动识别 · " .. name
    return entry
end

function buttons.List()
    local list = {}
    for _, entry in ipairs(entries) do
        if C_AddOns.DoesAddOnExist(entry.name) then list[#list + 1] = entry end
    end
    local icons = Icons()
    if icons and icons.GetButtonList then
        local names = {}
        for _, name in ipairs(icons:GetButtonList()) do
            if type(name) == "string" and not (issecretvalue and issecretvalue(name))
                and name ~= "" and not handled[name] then
                names[#names + 1] = name
            end
        end
        table.sort(names)
        for _, name in ipairs(names) do list[#list + 1] = discovered(name) end
    end
    return list
end

-- A bad registration or an incompatible addon update must only affect its row.
function buttons.State(entry)
    local reason = entry.name and Unavailable(entry.name)
    if reason then return nil, reason end
    local ok, shown, readOnly = pcall(entry.read, entry)
    if not ok or type(shown) ~= "boolean" then return nil, "按钮未就绪" end
    if readOnly or not entry.write then return shown, "原插件管理" end
    return shown
end

function buttons.SetShown(entry, desired)
    local shown, reason = buttons.State(entry)
    if reason then return false end
    if shown == desired then return true end
    local ok = pcall(entry.write, desired, entry)
    return ok and buttons.State(entry) == desired
end

function buttons.CanOpen(entry)
    if entry.name and Unavailable(entry.name) then return false end
    if entry.open then return true end
    if entry.command then return type(SlashCmdList[entry.command]) == "function" end
    if not (Settings and Settings.GetCategory and Settings.OpenToCategory) then return false end
    local ok, category = pcall(Settings.GetCategory, entry.broker)
    return ok and not not category
end

function buttons.Open(entry)
    if not buttons.CanOpen(entry) then return end
    if entry.open then return entry.open() end
    local dialog = entry.dialog and _G[entry.dialog]
    TinyUI.Close()
    if dialog and dialog:IsVisible() then dialog:Raise()
    elseif entry.command then SlashCmdList[entry.command](entry.argument or "")
    else Settings.OpenToCategory(entry.broker) end
end
