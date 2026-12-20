-- Run from TinyUI with Lua 5.1. Exercise the actual event handlers and settings controls.
local widgets, timers, pages = {}, {}, {}
local methods = {}
local function widget(kind, name, parent)
    local item = setmetatable({kind=kind, name=name, parent=parent, children={}, shown=true, enabled=true,
        scripts={}, events={}, hooks={}, alpha=1, point={}, attributes={}}, {__index=methods})
    widgets[#widgets + 1] = item
    if parent then parent.children[#parent.children + 1] = item end
    if name then _G[name] = item end
    return item
end
CreateFrame = widget
function methods:SetCheckedTexture(icon) self.checkedIcon = icon end
function methods:SetDisabledCheckedTexture(icon) self.inactiveIcon = icon end
function methods:SetMinMaxValues(low, high) self.low, self.high = low, high end
function methods:GetMinMaxValues() return self.low, self.high end
function methods:CreateTexture() return widget("Texture", nil, self) end
function methods:CreateFontString() return widget("FontString", nil, self) end
function methods:SetText(text) self.text = text; if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self, false) end end
function methods:GetText() return self.text end
function methods:SetFont(font, size, style) self.font, self.fontSize, self.style = font, size, style end
function methods:GetStringWidth() local _, n = (self.text or ""):gsub("[^\128-\191]", ""); return n * (self.fontSize or 12) end
function methods:SetSize(w,h) self.w, self.h, self.sizeCalls = w,h,(self.sizeCalls or 0)+1 end
function methods:SetHeight(v) self.h = v end
function methods:GetWidth() return self.w end
function methods:GetHeight() return self.h end
function methods:SetWidth(v) self.w = v end
function methods:SetPoint(...) self.point = {...} end
function methods:GetPoint() return unpack(self.point) end
function methods:ClearAllPoints() self.point = {} end
function methods:SetScale(v) self.scale = v end
function methods:SetAlpha(v) self.alpha = v end
function methods:GetAlpha() return self.alpha end
function methods:GetFrameLevel() return self.level or (self.parent and self.parent:GetFrameLevel() + 1) or 0 end
function methods:SetFrameLevel(v) self.level=v end
function methods:SetTexture(file) self.texture=file end
function methods:SetTexCoord(...) self.uv={...} end
function methods:SetVertexColor(...) self.tint={...} end
function methods:SetColorTexture(...) self.color = {...} end
function methods:SetFontString(font) self.fontString = font end
function methods:GetFontString() return self.fontString end
function methods:ClearFocus()
    if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
end
function methods:SetTextColor(...) self.color = {...} end
function methods:SetEnabled(v) self.enabled = v end
function methods:SetShown(v) self.shown = v end
function methods:Show() self.shown = true end
function methods:Hide()
    self.shown = false
    local function hide(w)
        if w.scripts.OnHide then w.scripts.OnHide(w) end
        for _, child in ipairs(w.children) do if child.shown then hide(child) end end
    end
    hide(self)
end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:IsMouseOver() return self.hover end
function methods:SetScript(k,fn) self.scripts[k] = fn end
function methods:RegisterEvent(k) self.events[k] = true end
function methods:UnregisterEvent(k) self.events[k] = nil end
function methods:HookScript(k, fn) self.hooks[k] = fn end
function methods:GetAttribute(k) return self.attributes[k] end
function methods:SetChecked(v) self.checked = v end
function methods:GetChecked() return self.checked end
function methods:SetValue(v) self.value = v; if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, v) end end
function methods:GetValue() return self.value end
function methods:StartMoving() self.moving = true end
function methods:StopMovingOrSizing() self.moving = false end
for _, method in ipairs({"SetMovable","SetClampedToScreen","SetFrameStrata","EnableMouse","SetAllPoints",
    "RegisterForDrag","RegisterForClicks","SetShadowOffset","SetShadowColor","SetUserPlaced","SetHitRectInsets",
    "SetValueStep","SetObeyStepOnDrag","SetAutoFocus","SetMaxLetters","SetCursorPosition",
    "SetOwner","AddLine","SetWordWrap","SetJustifyH","SetOrientation","SetThumbTexture"}) do methods[method] = function() end end

function wipe(t) for k in pairs(t) do t[k]=nil end; return t end
function CopyTable(t) local r = {}; for k,v in pairs(t) do r[k]=type(v)=="table" and CopyTable(v) or v end; return r end
local activeBox, group, guild, legacy, opened, page, picker
local worldID, canWorld, channelReads = 3, true, 0
function GetChannelList()
    channelReads = channelReads + 1
    if canWorld then return 1,"综合",false,worldID,"世界",false end
    return 1,"综合",false
end
function GetChannelName(name) if name=="世界" then return canWorld and worldID or 0 end; return 1 end
LE_PARTY_CATEGORY_HOME, LE_PARTY_CATEGORY_INSTANCE = 1, 2
function IsInGroup(kind) return kind == 1 and group end
function IsInGuild() return guild or false end
function IsInRaid() return false end
function IsAltKeyDown() return false end
C_GuildInfo = {IsGuildOfficer=function() return false end}
C_AddOns = {IsAddOnLoaded=function() return legacy,legacy end}
C_Timer = {After=function(_,fn) timers[#timers+1]=fn end}
ChatFrameUtil = {GetActiveWindow=function() return activeBox end, OpenChat=function(text, frame) opened={text,frame} end}
ChatTypeInfo = {PARTY={r=0.4,g=0.5,b=1}}
STANDARD_TEXT_FONT = "game-font"
ChatFontNormal = {GetFont=function() return "chat-font",14 end}
SlashCmdList = {}
ColorPickerFrame = {SetupColorPickerAndShow=function(_,info) picker=info end, GetColorRGB=function() return 0.2,0.4,0.6 end}
local menuItems, shownMenu
local function menu()
    local m={submenus={},radios={}}
    function m:CreateTitle() end
    function m:CreateButton(text, callback)
        menuItems[text]=callback; self.submenus[text]=menu(); return self.submenus[text]
    end
    function m:CreateCheckbox(text,_,callback) menuItems[text]=callback end
    function m:CreateRadio(text,checked,callback)
        self.radios[text]=checked; menuItems[text]=callback
    end
    return m
end
MenuUtil = {CreateContextMenu=function(owner, builder)
    menuItems={}; shownMenu=menu(); builder(owner,shownMenu)
end}

local ns={}
local function fire(event, ...)
    for _, w in ipairs(widgets) do if w.events[event] then w.scripts.OnEvent(w,event,...) end end
end
local function flush() while #timers>0 do table.remove(timers,1)() end end
local function boot()
    widgets, pages, page, ns, timers = {}, {}, nil, {}, {}
    UIParent = widget("Frame")
    UIParent:SetSize(1800,900)
    DEFAULT_CHAT_FRAME = widget("Frame","ChatFrame1",UIParent)
    DEFAULT_CHAT_FRAME.editBox = widget("EditBox","ChatFrame1EditBox",DEFAULT_CHAT_FRAME)
    GameTooltip = widget("Tooltip")
    NUM_CHAT_WINDOWS=1
    TinyUI={RegisterPage=function(id,_,build) pages[id]=build end, OpenPage=function(id)
        assert(id=="channels")
        if not page then page=widget("Frame",nil,UIParent); page.refresh=pages[id](page) end
        page:Show(); page.refresh(); return true
    end}
    assert(loadfile("Widgets.lua"))("TinyUI",ns)
    assert(loadfile("ChannelBar/Themes.lua"))("TinyUI",ns)
    assert(loadfile("ChannelBar/Bar.lua"))("TinyUI",ns)
    assert(loadfile("ChannelBar/Settings.lua"))("TinyUI",ns)
    fire("ADDON_LOADED","TinyUI")
    fire("PLAYER_LOGIN")
end
local function findButton(key)
    for _,b in ipairs(TinyUIChannelBar.children) do if b.entry and b.entry.id==key then return b end end
end
local function control(title)
    for _,w in ipairs(widgets) do
        if w.kind=="Button" and w.text==title then return w end
        if w.kind=="FontString" and w.text==title and w.parent.kind=="CheckButton" then return w.parent end
    end
    error("missing control "..title)
end
local function click(w,mouse)
    assert(w.enabled,"disabled control")
    w.scripts.OnClick(w, mouse or "LeftButton")
end
local function check(title,v) local w=control(title); w:SetChecked(v); click(w) end
local function editBox()
    for _, w in ipairs(widgets) do
        if w.kind == "EditBox" and w.parent and w.parent.parent == page then return w end
    end
end
local function typeText(w,text) w.text=text; w.scripts.OnTextChanged(w,true) end
local function sliderAfter(title)
    for i, w in ipairs(widgets) do
        if w.kind == "FontString" and w.text == title then
            assert(widgets[i + 2].kind == "Slider")
            return widgets[i + 2]
        end
    end
    error("missing slider " .. title)
end

TinyUIDB={minimapAngle=123, channelBar={size=39}}
QuickChannelsDB={size=39,hidden={PARTY=true}}
group=true
boot()
local db=TinyUIDB.chatChannels
assert(db.size==26 and not db.hidden.PARTY and QuickChannelsDB.size==39 and TinyUIDB.minimapAngle==123)
assert(TinyUIChannelBar.shown and SLASH_TINYUICHANNELS1=="/qch")
local party,world=findButton("PARTY"),findButton("CH:世界")
assert(party.text.text=="队" and world.text.text=="3" and not findButton("RAID"))

activeBox=ChatFrame1EditBox; activeBox:SetText("找一位治疗")
click(party); assert(opened[1]=="/p 找一位治疗" and opened[2]==DEFAULT_CHAT_FRAME)
click(findButton("WHISPER")); assert(opened[1]=="/w ")
click(findButton("REPLY")); assert(opened[1]=="/r 找一位治疗")
worldID=7; click(world); assert(opened[1]=="/7 找一位治疗")
canWorld=false; opened=nil; click(world); assert(not opened); canWorld=true
local reads=channelReads
for i=1,20 do fire("GROUP_ROSTER_UPDATE"); fire("CHANNEL_UI_UPDATE") end
assert(#timers==1); flush(); assert(channelReads==reads+1)
assert(findButton("CH:世界").text.text=="7")
local layouts = TinyUIChannelBar.sizeCalls
reads=channelReads
for i=1,20 do fire("GROUP_ROSTER_UPDATE"); flush() end
assert(TinyUIChannelBar.sizeCalls==layouts and channelReads==reads)
for i=1,20 do fire("CHANNEL_UI_UPDATE"); flush() end
assert(TinyUIChannelBar.sizeCalls==layouts and channelReads==reads+20)
canWorld=false; fire("CHANNEL_UI_UPDATE"); flush(); assert(not findButton("CH:世界"))
canWorld=true; fire("CHANNEL_UI_UPDATE"); flush(); assert(findButton("CH:世界"))

click(findButton("CH:世界"),"RightButton"); menuItems["编辑按钮文字和外观"]()
assert(page and control("7. 世界") and editBox().text=="7")
typeText(editBox(),"世界招募"); fire("CHANNEL_UI_UPDATE"); flush(); assert(editBox().text=="世界招募")
editBox().scripts.OnEnterPressed(editBox())
world=findButton("CH:世界"); assert(world.text.text=="世界招募" and world.w>=world.text:GetStringWidth()+8)
local edit = editBox()
local previousLayouts = TinyUIChannelBar.sizeCalls
typeText(edit, "  键盘失焦  ")
edit:ClearFocus()
assert(db.labels["CH:世界"]=="键盘失焦" and world.text.text=="键盘失焦")
assert(TinyUIChannelBar.sizeCalls == previousLayouts + 1, "one layout for a focus save")
edit:ClearFocus()
assert(TinyUIChannelBar.sizeCalls == previousLayouts + 1, "repeated notification does not resave")
typeText(edit, "放弃的别名")
edit.scripts.OnEscapePressed(edit)
assert(db.labels["CH:世界"]=="键盘失焦" and edit.text=="键盘失焦")
typeText(edit, "切页保存")
page:Hide()
assert(db.labels["CH:世界"]=="切页保存" and world.text.text=="切页保存")
TinyUI.OpenPage("channels")
assert(edit.text=="切页保存")
typeText(edit, "频道切换")
click(control("7. 世界")); menuItems["队伍"]()
assert(db.labels["CH:世界"]=="频道切换" and edit.text=="队", "save under the previous channel id")
click(control("队伍")); menuItems["7. 世界"]()
worldID=4; fire("CHANNEL_UI_UPDATE"); flush(); click(findButton("CH:世界")); assert(opened[1]=="/4 找一位治疗")
check("显示这个按钮",false); assert(not findButton("CH:世界"))
check("显示这个按钮",true); assert(findButton("CH:世界"))
click(control("恢复默认文字")); assert(findButton("CH:世界").text.text=="4")
check("编号频道默认显示名称",true); assert(findButton("CH:世界").text.text=="世界")
typeText(editBox(),"世界"); click(control("保存文字"))
click(control("4. 世界")); menuItems["队伍"](); typeText(editBox(),"队伍"); click(control("保存文字"))
assert(party.text.text=="队伍")
click(control("随按钮高度")); menuItems["18 像素"](); assert(party.text.fontSize==18 and party.w>=44)
check("使用游戏聊天字体",true); check("文字描边",true); assert(party.text.font=="chat-font" and party.text.style=="OUTLINE")
check("文字跟随频道色",false); click(control("文字颜色")); picker.swatchFunc()
assert(party.text.color[1]==0.2 and party.text.color[3]==0.6); picker.cancelFunc(); assert(db.textColor[1]==1)
click(control("背景颜色")); picker.swatchFunc(); assert(TinyUIChannelBar.background.color[2]==0.4)
sliderAfter("背景不透明度"):SetValue(37); assert(TinyUIChannelBar.background.color[4]==0.37)
check("显示整条背景",false); assert(not TinyUIChannelBar.background.shown)
UIParent:SetSize(150,900); fire("DISPLAY_SIZE_CHANGED"); flush()
assert(TinyUIChannelBar.w<=150 and TinyUIChannelBar.h>40)
UIParent:SetSize(1800,900); fire("DISPLAY_SIZE_CHANGED"); flush()
check("竖排",true); assert(party.point[2]==4)
check("切换时保留草稿",false); click(party); assert(opened[1]=="/p ")
group=false; fire("GROUP_ROSTER_UPDATE"); flush(); party=findButton("PARTY"); assert(party.alpha==0.35)
opened=nil; click(party); assert(not opened)
check("仅显示可用频道",false); assert(findButton("RAID"))

activeBox=nil; check("鼠标移开时淡出",true)
assert(TinyUIChannelBar.scripts.OnUpdate)
for i=1,60 do local fn=TinyUIChannelBar.scripts.OnUpdate; if fn then fn(TinyUIChannelBar,1/60) end end
assert(TinyUIChannelBar.alpha==0.2 and not TinyUIChannelBar.scripts.OnUpdate)
TinyUIChannelBar.hover=true; TinyUIChannelBar.scripts.OnEnter(TinyUIChannelBar)
for i=1,60 do local fn=TinyUIChannelBar.scripts.OnUpdate; if fn then fn(TinyUIChannelBar,1/60) end end
assert(TinyUIChannelBar.alpha==1 and not TinyUIChannelBar.scripts.OnUpdate)
check("启用频道快捷条",false); assert(not TinyUIChannelBar.shown)
reads=channelReads; fire("CHANNEL_UI_UPDATE"); assert(#timers==0 and channelReads==reads)
check("启用频道快捷条",true); assert(TinyUIChannelBar.shown)
for _,e in ipairs(ns.ChannelBar.GetEntries()) do db.hidden[e.id]=e.name end
ns.ChannelBar.Apply(); assert(not TinyUIChannelBar.shown)
SlashCmdList.TINYUICHANNELS(""); click(control("显示全部按钮")); assert(TinyUIChannelBar.shown)
TinyUIChannelBar.scripts.OnDragStart(); TinyUIChannelBar:SetPoint("CENTER",UIParent,"CENTER",51,67)
TinyUIChannelBar.scripts.OnDragStop(); assert(db.point[4]==51 and db.point[5]==67)
db.scale=1.2
boot()
assert(TinyUIDB.chatChannels.labels.PARTY=="队伍" and findButton("CH:世界").text.text=="世界")
assert(TinyUIChannelBar.scale==1.2 and TinyUIChannelBar.point[4]==51)
SlashCmdList.TINYUICHANNELS("reset"); assert(TinyUIDB.chatChannels.size==26 and TinyUIChannelBar.scale==1)
legacy=true; QuickChannelsBar={}; SlashCmdList.TINYUICHANNELS=nil; boot()
assert(not TinyUIChannelBar.shown and not SlashCmdList.TINYUICHANNELS and pages.channels)
print("PASS channel routing, drafts, renumbering, Chinese aliases, settings, visibility, idle fade, persistence and coexistence")

-- Upgrade from the previous release. Selecting a theme must not reset any other setting.
legacy, QuickChannelsBar, group, guild, activeBox = false, nil, true, true, nil
TinyUIDB={minimapAngle=125,chatChannels={size=26,scale=1,spacing=3,fontSize=14,locked=true,background=false,
    point={"BOTTOMLEFT","UIParent","BOTTOMLEFT",35,250},labels={PARTY="队伍",GUILD="公会",["CH:世界"]="世界"},
    hidden={EMOTE="表情"},textColor={0.85,0.7,0.25}}}
boot()
local bar=TinyUIChannelBar
db=TinyUIDB.chatChannels
party,world=findButton("PARTY"),findButton("CH:世界")
local yell,whisper,reply=findButton("YELL"),findButton("WHISPER"),findButton("REPLY")
assert(db.theme=="classic" and not bar.themeSegments and not party.channelArt)
assert(party.base.shown and party.fill.shown and party.accent.shown)
local function settingsTheme(title)
    SlashCmdList.TINYUICHANNELS("")
    click(control(ns.ChannelBarThemes.names[db.theme]))
    assert(shownMenu.radios[ns.ChannelBarThemes.names[db.theme]]())
    menuItems[title]()
    assert(control(title))
end
local function menuTheme(title)
    click(party,"RightButton")
    local radio=assert(shownMenu.submenus["主题"]).radios
    for _,id in ipairs(ns.ChannelBarThemes.order) do assert(radio[ns.ChannelBarThemes.names[id]]() == (db.theme==id)) end
    menuItems[title]()
end
local function active(kind,n)
    activeBox=ChatFrame1EditBox
    activeBox.attributes={chatType=kind,channelTarget=n}
    activeBox.hooks.OnAttributeChanged(activeBox,"chatType")
end
local function segments()
    local count=0
    for _,segment in ipairs(bar.themeSegments or {}) do if segment.shown then count=count+1 end end
    return count
end
local function checkSettings()
    assert(db.labels.PARTY=="队伍" and db.labels["CH:世界"]=="世界" and db.hidden.EMOTE=="表情")
    assert(db.locked and not db.background and db.fontSize==14 and db.spacing==3 and db.textColor[2]==0.7)
    assert(db.point[4]==35 and db.point[5]==250 and TinyUIDB.minimapAngle==125)
end
local baseX=party.point[2]
active("PARTY")
settingsTheme("细线文字")
assert(db.theme=="line" and party.accent.shown and not yell.accent.shown and not world.accent.shown)
assert(not party.base.shown and party.accent.w<party.w and party.point[2]==baseX and not bar.themeSegments)
active("CHANNEL",worldID); assert(world.accent.shown and not party.accent.shown)
world.scripts.OnEnter(world); world.scripts.OnLeave(world); assert(world.accent.shown)
checkSettings()

menuTheme("分组按钮")
assert(db.theme=="groups" and segments()==4 and not world.accent.shown)
assert(world.channelArt.shown and world.channelArt.cell==1 and not party.channelArt)
assert(party.point[2]-yell.point[2]-yell.w==db.spacing+5)
assert(reply.point[2]-whisper.point[2]-whisper.w==db.spacing)
local cluster=bar.themeSegments[2]
assert(cluster.channelArt.shown and cluster.channelArt.cell==0 and cluster.startX==party.point[2])
assert(cluster.spanWidth==party.w+db.spacing+findButton("GUILD").w and cluster.spanHeight==party.h)
assert(cluster:GetFrameLevel()<party:GetFrameLevel())
active("PARTY"); assert(party.channelArt.shown and not world.channelArt.shown)
world.scripts.OnEnter(world); assert(world.channelArt.shown and world.channelArt.alpha<1)
world.scripts.OnLeave(world); assert(not world.channelArt.shown)
local noGroupTint=bar.sizeCalls
menuTheme("分组按钮"); assert(bar.sizeCalls==noGroupTint)
checkSettings()

settingsTheme("金边页签")
assert(db.theme=="gold" and segments()==1 and bar.themeSegments[1].rail.shown)
assert(not cluster.shown and not bar.themeSegments[1].channelArt.shown)
assert(party.channelArt.cell==4 and world.channelArt.cell==2 and party.point[2]==baseX)
world.scripts.OnEnter(world); assert(world.channelArt.cell==3)
world.scripts.OnLeave(world); assert(world.channelArt.cell==2)
activeBox:SetText("等一个治疗"); click(world); assert(opened[1]=="/"..worldID.." 等一个治疗")
check("文字跟随频道色",false); assert(party.text.color[1]==0.85 and party.channelArt.cell==4)
checkSettings()
local totalWidgets=#widgets
for i=1,4 do
    for _,id in ipairs(ns.ChannelBarThemes.order) do
        menuTheme(ns.ChannelBarThemes.names[id])
        local n=bar.sizeCalls
        fire("GROUP_ROSTER_UPDATE"); fire("CHANNEL_UI_UPDATE"); flush()
        assert(bar.sizeCalls==n and not bar.scripts.OnUpdate)
    end
end
assert(#widgets==totalWidgets)
menuTheme("分组按钮")
UIParent:SetSize(56,600); fire("DISPLAY_SIZE_CHANGED"); flush()
assert(segments()>4 and bar.w<=56)
for _,s in ipairs(bar.themeSegments) do
    if s.shown then assert(s.startX>=4 and s.startX+s.w<=bar.w and s.startY+s.h<=bar.h) end
end
UIParent:SetSize(1800,900); fire("DISPLAY_SIZE_CHANGED"); flush()
check("竖排",true)
assert(cluster.shown and cluster.spanWidth==math.max(party.w,findButton("GUILD").w))
assert(cluster.spanHeight==party.h+db.spacing+findButton("GUILD").h)
UIParent:SetSize(600,55); fire("DISPLAY_SIZE_CHANGED"); flush()
assert(segments()>4 and bar.h<=55)
for _,s in ipairs(bar.themeSegments) do
    if s.shown then assert(s.startX>=4 and s.startX+s.w<=bar.w and s.startY+s.h<=bar.h) end
end
menuTheme("金边页签"); assert(segments()>1)
for _,s in ipairs(bar.themeSegments) do if s.shown then assert(s.rail.w==1 and s.rail.h==s.h) end end
activeBox=nil; boot()
bar=TinyUIChannelBar; db=TinyUIDB.chatChannels; party=findButton("PARTY")
assert(db.theme=="gold" and db.vertical and not db.channelColors);checkSettings()
settingsTheme("经典彩线")
assert(segments()==0 and party.base.shown and party.fill.shown and party.accent.shown and not party.channelArt.shown)
assert(party.accent.point[1]=="BOTTOMRIGHT")
typeText(editBox(),"暂存的别名")
settingsTheme("分组按钮"); assert(editBox().dirty and editBox().text=="暂存的别名")
check("启用频道快捷条",false); settingsTheme("金边页签")
assert(not bar.shown and db.theme=="gold" and not bar.scripts.OnUpdate)
check("启用频道快捷条",true); assert(bar.shown and party.channelArt.cell==2)
for _,entry in ipairs(ns.ChannelBar.GetEntries()) do db.hidden[entry.id]=entry.name end
ns.ChannelBar.Apply(); assert(not bar.shown and segments()==0)
settingsTheme("细线文字"); click(control("显示全部按钮")); assert(bar.shown and segments()==0)
db.theme="removed"; activeBox=nil; boot()
assert(TinyUIDB.chatChannels.theme=="classic" and findButton("PARTY").text.text=="队伍")
print("PASS four themes through both menus, old and unknown themes, preserved settings, active/hover colors, wrapping, texture reuse and idle events")
