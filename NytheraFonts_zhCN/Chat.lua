local _, patch = ...
if GetLocale() ~= "zhCN" then return end

local chat = DEFAULT_CHAT_FRAME
if not (chat and chat.TransformMessages) then return end

local pending = {}
local function flush()
    chat:TransformMessages(function(message)
        return type(message) == "string" and not (issecretvalue and issecretvalue(message)) and pending[message] ~= nil
    end, function(message, ...) return pending[message], ... end)
    wipe(pending)
end

hooksecurefunc(chat, "AddMessage", function(_, message)
    if type(message) ~= "string" or (issecretvalue and issecretvalue(message)) then return end
    local prefix, separator, body = message:match("^(|c%x+Nythera|r |c%x+)Fonts(|r|c%x+:|r )(.+)$")
    if not body then return end
    local translated = patch.TranslateMessage(body)
    if not translated then return end
    if not next(pending) then C_Timer.After(0, flush) end
    pending[message] = prefix .. "战斗字体" .. separator .. translated
end)
