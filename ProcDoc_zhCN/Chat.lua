local _, patch = ...
if GetLocale() ~= "zhCN" then return end

local chat = DEFAULT_CHAT_FRAME
if not (chat and chat.TransformMessages) then return end

local prefix = "|cff00ff96ProcDoc|r "
local pending = {}
local function flush()
    chat:TransformMessages(function(message)
        return type(message) == "string" and not (issecretvalue and issecretvalue(message)) and pending[message] ~= nil
    end, function(message, ...) return pending[message], ... end)
    wipe(pending)
end

hooksecurefunc(chat, "AddMessage", function(_, message)
    if type(message) ~= "string" or (issecretvalue and issecretvalue(message))
        or message:sub(1, #prefix) ~= prefix then return end
    local translated = patch.TranslateChat(message:sub(#prefix + 1))
    if not translated then return end
    if not next(pending) then C_Timer.After(0, flush) end
    pending[message] = prefix .. translated
end)
