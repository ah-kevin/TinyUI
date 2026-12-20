local addonName, ns = ...

ns.name = addonName
ns.version = "1.1.0"

function ns.Print(message)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffb7d5a0TinySkills|r · " .. message)
    end
end

function ns.ParseSlot(text)
    local slot = tonumber(text)
    if slot and slot >= 1 and slot <= ns.maxSlots and slot == math.floor(slot) then return slot end
end

local function Initialize()
    TinySkillsDB = type(TinySkillsDB) == "table" and TinySkillsDB or {}
    local defaults = {
        upgradeRanks = true,
        placeNewSpells = true,
        preserveLowerRanks = true,
        messages = true,
    }
    for key, value in pairs(defaults) do
        if type(TinySkillsDB[key]) ~= "boolean" then TinySkillsDB[key] = value end
    end
    if type(TinySkillsDB.protectedSlots) ~= "table" then
        TinySkillsDB.protectedSlots = {}
    end
    ns.db = TinySkillsDB
    ns.Actions:Initialize()
    if not ns.db.initialized then
        ns.db.initialized = true
        ns.Print("已启用自动升阶和新技能上栏。输入 /tinyskills 打开设置；首次使用可点“升级已有技能”。")
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    Initialize()
end)

SLASH_TINYSKILLS1 = "/tinyskills"
SLASH_TINYSKILLS2 = "/tks"
SlashCmdList.TINYSKILLS = function(message)
    if not ns.db then return end
    local command, argument = message:lower():match("^%s*(%S*)%s*(.-)%s*$")
    if command == "upgrade" then
        ns.Actions:UpgradeNow()
    elseif command == "undo" then
        ns.Actions:Undo()
    elseif command == "protect" or command == "unprotect" then
        local slot = ns.ParseSlot(argument)
        if not slot then
            ns.Print("请输入有效格位编号，例如 /tinyskills protect 7。")
            return
        end
        ns.Actions:SetProtectedSlot(slot, command == "protect")
        ns.Print(string.format("格位 %d %s。", slot, command == "protect" and "已保护，整理时跳过" or "已取消保护"))
    elseif command == "" or command == "settings" then
        ns.OpenSettings()
    else
        ns.Print("/tinyskills 打开设置；upgrade 升级已有技能；undo 撤销上次整理；protect <格位> 保护格位；unprotect <格位> 取消保护。")
    end
end
