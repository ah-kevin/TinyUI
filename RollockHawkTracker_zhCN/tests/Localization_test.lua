-- From this addon directory: lua tests/Localization_test.lua path/to/RollockHawkTracker.lua
local upstream = assert(arg[1], "Specify the installed RollockHawkTracker 0.2.3 Lua file")
local frameMethods = {}
local frames, timers, categories, messages
local locale, class, combat, loggedIn, now, opened, summon, secondSummon

local function object(kind, name, parent, region)
    local self = setmetatable({kind=kind, name=name, parent=parent, regions={}, children={}, scripts={},
        hooks={}, events={}, attributes={}, shown=true, point={}, writes=0}, {__index=frameMethods})
    if parent then
        local list=region and parent.regions or parent.children
        list[#list+1]=self
    end
    if not region then frames[#frames+1]=self end
    if name then _G[name]=self end
    return self
end
function CreateFrame(kind,name,parent) return object(kind,name,parent) end
function frameMethods:CreateFontString() return object("FontString",nil,self,true) end
function frameMethods:CreateTexture() return object("Texture",nil,self,true) end
function frameMethods:GetChildren() return unpack(self.children) end
function frameMethods:GetRegions() return unpack(self.regions) end
function frameMethods:IsObjectType(kind) return self.kind==kind end
function frameMethods:GetName() return self.name end
function frameMethods:SetText(s) self.text=s; self.writes=self.writes+1 end
function frameMethods:GetText() return self.text end
function frameMethods:SetPoint(...) self.point={...} end
function frameMethods:GetPoint() return unpack(self.point) end
function frameMethods:SetScript(k,f) self.scripts[k]=f end
function frameMethods:HookScript(k,f) self.hooks[k]=f end
function frameMethods:SetAttribute(k,v) self.attributes[k]=v end
function frameMethods:GetAttribute(k) return self.attributes[k] end
function frameMethods:RegisterEvent(e) self.events[e]=true end
frameMethods.RegisterUnitEvent=frameMethods.RegisterEvent
function frameMethods:UnregisterEvent(e) self.events[e]=nil end
function frameMethods:SetShown(v) self.shown=v end
function frameMethods:IsShown() return self.shown end
function frameMethods:Show() self.shown=true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
function frameMethods:Hide() self.shown=false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
function frameMethods:GetWidth() return 1600 end
function frameMethods:GetHeight() return 900 end
function frameMethods:SetScale(v) self.scale=v end
function frameMethods:GetScale() return self.scale end
function frameMethods:SetValue(v) self.value=v; if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v) end end
function frameMethods:GetValue() return self.value end
function frameMethods:SetOwner(owner) self.owner=owner end
function frameMethods:GetOwner() return self.owner end
for _,fn in ipairs({"SetSize","SetClampedToScreen","SetMovable","RegisterForDrag","EnableMouse","SetAllPoints",
    "SetColorTexture","SetTexture","SetDrawEdge","SetDrawSwipe","SetHideCountdownNumbers","SetStatusBarTexture",
    "SetMinMaxValues","SetStatusBarColor","SetHeight","SetFrameStrata","RegisterForClicks","SetHighlightTexture",
    "Clear","ClearAllPoints","SetOrientation","SetValueStep","SetObeyStepOnDrag","SetThumbTexture","SetEnabled"}) do
    frameMethods[fn]=function() end
end
function GetLocale() return locale end
function UnitClass() return class,class end
function IsLoggedIn() return loggedIn end
function InCombatLockdown() return combat end
UnitAffectingCombat=InCombatLockdown
function UnitIsDeadOrGhost() return false end
function IsShiftKeyDown() return false end
function GetTime() return now end
function GetNumTotemSlots() return 2 end
function GetTotemInfo(slot)
    local started = slot==1 and summon or secondSummon
    if started then return true,"召唤雄鹰",started,18,132158,nil,1293248 end
    return false
end
function RegisterStateDriver() end
C_Spell={GetSpellName=function() return locale=="zhCN" and "召唤雄鹰" or "Summon Hawk" end}
Enum={SpellBookSpellBank={Player=1}}
C_SpellBook={IsSpellKnown=function(id) return id==1293527 end}
C_AddOns={GetAddOnMetadata=function() return "0.2.3" end}
C_Timer={After=function(_,f) timers[#timers+1]=f end}
SettingsPanel={GetAllCategories=function() return categories end,GetLayout=function(_,c)
    return {GetFrame=function() return c.canvas end}
end}
Settings={RegisterCanvasLayoutCategory=function(canvas,name)
    return {canvas=canvas,title=name,GetID=function() return 71 end,GetName=function(c) return c.title end,
        SetName=function(c,n) c.title=n end}
end,RegisterAddOnCategory=function(c) categories[#categories+1]=c end,OpenToCategory=function(id) opened=id end}
local realPrint=print
print=function(s) messages[#messages+1]=s end
local function fire(event,...)
    for _,f in ipairs(frames) do if f.events[event] then f.scripts.OnEvent(f,event,...) end end
    while #timers>0 do table.remove(timers,1)() end
end
local function boot(lang,toon,inFight)
    frames,timers,categories,messages,SlashCmdList={},{},{},{},{}
    locale,class,combat,loggedIn,now,opened,summon,secondSummon=lang,toon,inFight,false,100,nil,nil,nil
    RollockHawkTrackerFrame,RollockHawkTrackerCastButton,RollockHawkTrackerDB=nil,nil,{size=112}
    UIParent=CreateFrame("Frame")
    GameTooltip=CreateFrame("Tooltip","GameTooltip")
    GameTooltipTextLeft1=GameTooltip:CreateFontString(); GameTooltipTextLeft2=GameTooltip:CreateFontString()
    GameTooltip.SetText=function(_,v) GameTooltipTextLeft1:SetText(v) end
    GameTooltip.AddLine=function(_,v) GameTooltipTextLeft2:SetText(v) end
    assert(loadfile(upstream))()
    assert(loadfile("Main.lua"))("RollockHawkTracker_zhCN",{})
    loggedIn=true; fire("PLAYER_LOGIN")
end
local function text(frame,want)
    for _,r in ipairs(frame.regions) do if r.text==want then return r end end
    error("Missing '"..want.."' on "..(frame.name or frame.kind))
end

boot("zhCN","HUNTER",false)
local panel=RollockHawkTrackerFrame
text(panel,"召唤雄鹰"); local counter=text(panel,"在场 0/2")
local rows={}
for _,f in ipairs(panel.children) do if f.kind=="StatusBar" then rows[#rows+1]=f end end
text(rows[1],"雄鹰 1"); text(rows[2],"雄鹰 2")
local category=categories[1]; assert(category:GetID()==71 and category.title=="召唤雄鹰计时")
SlashCmdList.ROLLOCKHAWKTRACKER(""); assert(opened==71)
category.canvas:Show()
text(panel,"预览"); text(rows[1],"6 秒"); text(rows[2],"14 秒")
text(category.canvas,"召唤雄鹰计时"); text(category.canvas,"计时框大小  112%")
text(category.canvas,"水平位置  +250"); text(category.canvas,"垂直位置  -26")
category.canvas.children[2]:SetValue(-10); text(category.canvas,"水平位置  -10"); assert(RollockHawkTrackerDB.x==-10)
category.canvas:Hide()
local button=RollockHawkTrackerCastButton; assert(button:GetAttribute("spell")==1293527)
button.scripts.OnEnter(button); button.hooks.OnEnter(button)
assert(GameTooltipTextLeft1.text=="召唤雄鹰" and GameTooltipTextLeft2.text=="左键施放" and button:GetAttribute("type1")=="spell")
SlashCmdList.ROLLOCKHAWKTRACKER("move"); assert(panel.shown); text(panel,"预览")
SlashCmdList.ROLLOCKHAWKTRACKER("lock"); assert(not panel.shown)
combat=true; fire("PLAYER_REGEN_DISABLED")
SlashCmdList.ROLLOCKHAWKTRACKER("move"); assert(messages[#messages]:find("脱战"))
SlashCmdList.ROLLOCKHAWKTRACKER("help"); assert(messages[#messages]:find("/hawk lock",1,true))
summon=now; fire("PLAYER_TOTEM_UPDATE"); text(panel,"在场 1/2"); local timer=text(rows[1],"18 秒")
local countWrites,timeWrites=counter.writes,timer.writes
for i=1,8 do now=100+i/10; panel.scripts.OnUpdate(panel,0.11) end
assert(counter.writes==countWrites and timer.writes==timeWrites)
secondSummon=101; now=101; fire("PLAYER_TOTEM_UPDATE"); text(panel,"在场 2/2"); text(rows[1],"17 秒"); text(rows[2],"18 秒")
now=115.2; panel.scripts.OnUpdate(panel,0.11); text(rows[1],"3 秒")
now=119; panel.scripts.OnUpdate(panel,0.11); text(panel,"在场 0/2")
boot("enUS","HUNTER",false); text(RollockHawkTrackerFrame,"Summon Hawk"); assert(categories[1].title=="Summon Hawk Timer" and not RollockHawkTrackerCastButton.hooks.OnEnter)
boot("zhCN","MAGE",false); assert(not RollockHawkTrackerFrame and not SlashCmdList.ROLLOCKHAWKTRACKER)
boot("zhCN","HUNTER",true); assert(not RollockHawkTrackerCastButton)
combat=false; fire("PLAYER_REGEN_ENABLED"); assert(RollockHawkTrackerCastButton.hooks.OnEnter and RollockHawkTrackerCastButton:GetAttribute("spell")==1293527)
realPrint("PASS upstream hunter panel, timers, preview, sliders, slash commands, secure spell and tooltip, combat login, non-hunter and non-Chinese clients")
