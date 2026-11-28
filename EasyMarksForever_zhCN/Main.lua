local _, patch = ...
if GetLocale() ~= "zhCN" then return end

BINDING_HEADER_EASYMARKSFOREVER = "EasyMarks Forever · 标记轮盘"
_G["BINDING_NAME_CLICK EasyMarksForeverToggle:LeftButton"] = "打开或关闭目标标记轮盘（战斗中可用）"
_G["BINDING_NAME_CLICK EasyMarksForeverMouseover:LeftButton"] = "选中鼠标指向的单位并打开轮盘（战斗中可用）"
_G["BINDING_NAME_CLICK EasyMarksForeverWorldToggle:LeftButton"] = "打开或关闭世界标记轮盘（战斗中可用）"

-- EasyMarks writes directly to the default chat frame. Use its public message transform
-- so direct writes, including the startup line emitted before this dependency loaded, localize.
local chat = DEFAULT_CHAT_FRAME
if not (chat and chat.TransformMessages) then return end
local prefix = "|cffffd100EasyMarks Forever:|r "
local function isOurs(message)
    return type(message) == "string" and not (issecretvalue and issecretvalue(message))
        and message:sub(1, #prefix) == prefix
end
local pending
local function translateMessages()
    pending = false
    chat:TransformMessages(isOurs, function(message, ...)
        local translated = patch.Translate(message:sub(#prefix + 1))
        if translated then return "|cffffd100EasyMarks Forever|r " .. translated, ... end
        return message, ...
    end)
end
translateMessages()
hooksecurefunc(chat, "AddMessage", function(_, message)
    if not pending and isOurs(message) then
        pending = true
        C_Timer.After(0, translateMessages)
    end
end)
