-- Adapted from Shot Window 0.3.1 by jonlipin, MIT (see LICENSE).
-- https://github.com/jonlipin/shot-window
-- Shot Window: marks when to stand still on the game's own ranged swing timer, for hunters' Auto
-- Shot and for wand users' Shoot (mages, priests, warlocks).
--
-- The game's bar (Blizzard_SwingTimer, frame SwingTimerRangedFrame) fills from 0 to 1 over the
-- ranged swing, restarted by PLAYER_SWING when the shot fires. The last part of the swing is the
-- shot's wind-up: moving then delays the shot. We listen to the same event, keep our own clock and
-- draw a red zone over that end of the bar's StatusBar, starting earlier by the round trip to the
-- server so a stop at the line reaches the server in time. When the shot is late the game's bar
-- empties anyway; we keep the zone lit until the shot is reported.
-- The clock and skins only add textures. The original swing bar still owns its layout.

local _, private = ...
local ns = {}
private.ShotWindow = ns

local RANGED = Enum and Enum.PlayerSwingType and Enum.PlayerSwingType.Ranged or 2
local RED = { 0.95, 0.20, 0.15 }

local DEFAULTS = {
	enabled = true,
	-- Timing
	window = 0.5,    -- seconds at the end of the swing when Auto Shot aims
	latency = true,  -- start the red zone earlier by world latency
	extraLead = 0,   -- milliseconds, on top of the latency
	hold = true,     -- keep the zone lit after the bar ends, until Auto Shot actually fires
	-- Red zone
	band = true,
	color = { RED[1], RED[2], RED[3] },
	idleAlpha = 0.35,
	flash = true,    -- brighten the red zone while the swing is inside it
	activeAlpha = 0.65,
	pulse = true,    -- pulse the zone while waiting for a late shot
	-- Marker line
	line = true,
	lineWidth = 2,
	lineColor = { RED[1], RED[2], RED[3] },
	-- Bar fill
	fillTint = false, -- turn the bar's fill red while the swing is inside the zone
	fillColor = { RED[1], RED[2], RED[3] },
	fillAlpha = 0.75,
	-- Alerts: the same on the game's bar and on every display
	warnMove = true,  -- the zone turns the clip color while you move inside it
	clipColor = { 1, 0.6, 0.1 },
	lateText = true,  -- "+0.42" after a shot that came late
	callout = false,  -- big "Stop" / "Moving" / "Late" / "Go" text
	calloutSize = 26,
	edge = false,     -- tint the screen's edges while you must stand still
	edgeSize = 90,
	edgeZoneColor = true, -- the edge in the zone's color; off: in edgeColor
	edgeColor = { RED[1], RED[2], RED[3] },
	sound = false,    -- a sound as the stand-still zone starts
	soundKit = 1,
	-- Display of our own (Displays.lua)
	display = "none",
	moveColor = { 0.39, 0.6, 0.13 },
	moveAccent = true, -- under the Dark and TinyUI styles, the move color is the style's accent
	dispWidth = 240,
	dispHeight = 16,
	dispSize = 140,
	dispThick = 12,
	artFlip = false, -- Blizzard art on the round designs drawn upside down (an in-game check; /shotwindow flipart)
	dispLocked = true,
	dispAlways = false,
	dispOnBar = false,
	scanMode = "pingpong", -- the scanner's spark: "pingpong" (out and back) or "wrap" (left to right)
	trackSeconds = 5,      -- seconds the rhythm track shows
	pipCount = 11,
	dispWords = true,      -- words on a display: the arc's Move, Stand still, Moving and Late, the ring's Late
	dispCount = true,      -- the ring's countdown
	style = "blizzard",
}

local db
function ns.DB() return db end
local bar            -- SwingTimerRangedFrame.StatusBar
local tex = {}       -- our textures on the bar
local swingDuration  -- seconds, from the last PLAYER_SWING
local swingStart     -- GetTime() at the last PLAYER_SWING, nil when idle
local standFrom      -- seconds into the swing where the red zone starts
local inside         -- whether the swing is inside the red zone, to change looks only on crossing
local autoRepeat     -- whether Auto Shot is on (START/STOP_AUTOREPEAT_SPELL)
local waitingSince   -- GetTime() when we began waiting for a shot the bar no longer shows, or nil
local waitUntil      -- GetTime() after which we stop waiting; pushed back while the shot keeps retrying
local moving = false -- PLAYER_STARTED_MOVING / PLAYER_STOPPED_MOVING
local lastShotAt     -- GetTime() of the last ranged PLAYER_SWING
local shotCount = 0  -- shots seen, for designs that alternate sides
local lastLateBy     -- how late the last shot was, in seconds, or nil
local waitKind       -- "late" when the bar ran out before the shot, "first" for the first shot's wind-up

-- The auto-repeating ranged attack each class has: Auto Shot for hunters, Shoot for wand users.
local SHOT_SPELL = { HUNTER = 75, MAGE = 5019, PRIEST = 5019, WARLOCK = 5019 }
local shotSpell -- active spell only, nil when disabled
local _, class = UnitClass("player")
ns.spellID = SHOT_SPELL[class]
local WAIT_GRACE = 0.15 -- a shot is reported up to ~0.1 s after the bar ends; pulse only after this
local WAIT_CAP = 5      -- stop waiting this long after the last sign of a pending shot

local function Secret(v)
	return issecretvalue and issecretvalue(v)
end

local function Copy(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = Copy(x) end
	return t
end

local function CopyDefaults(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" and type(dst[k]) == "table" then
			CopyDefaults(dst[k], v)
		elseif type(dst[k]) ~= type(v) then
			dst[k] = Copy(v)
		end
	end
	return dst
end

-- UnitAttackSpeed is secret while unit stats are restricted; check before touching the value.
local function WeaponSpeed()
	local ok, _, _, ranged = pcall(UnitAttackSpeed, "player")
	if not ok or Secret(ranged) or type(ranged) ~= "number" then return nil end
	if ranged > 0 then return ranged end
end

-- World latency is a round trip: the bar starts half of it late, and a stop takes the other half
-- to reach the server.
local function Latency()
	if not db.latency or not GetNetStats then return 0 end
	local _, _, home, world = GetNetStats()
	if Secret(world) or Secret(home) then return 0 end
	local ms = world or home
	if type(ms) ~= "number" or ms <= 0 then return 0 end
	return ms / 1000
end

local function Lead()
	return math.max(0, db.window + Latency() + (db.extraLead or 0) / 1000)
end

---------------------------------------------------------------------------
-- Drawing on the game's bar
---------------------------------------------------------------------------

local function CreateTextures()
	-- ARTWORK sits above Blizzard's fill (ARTWORK 0) and below its OVERLAY pip and labels.
	tex.stand = bar:CreateTexture(nil, "ARTWORK", nil, 6)
	tex.stand:Hide()
	tex.line = bar:CreateTexture(nil, "ARTWORK", nil, 7)
	tex.line:Hide()
	-- A red copy of the fill, laid exactly over Blizzard's fill texture so it follows the fill edge
	-- the way Blizzard's own pip does. Blizzard's fill itself is never touched.
	tex.fill = bar:CreateTexture(nil, "ARTWORK", nil, 5)
	tex.fill:Hide()
	local fill = bar.GetStatusBarTexture and bar:GetStatusBarTexture()
	if fill then tex.fill:SetAllPoints(fill) end
	-- "+0.42" above the bar's end after a late shot (only while no display of our own shows it).
	tex.late = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	tex.late:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, 2)
	tex.late:Hide()
end

local LATE_SHOWN = 1.5 -- seconds a late shot's delay stays up

local function LateTextOnBar(now)
	if not tex.late then return end
	local show = db.lateText and (db.display or "none") == "none" and lastLateBy and lastShotAt
		and now - lastShotAt < LATE_SHOWN
	if show then
		local c = db.clipColor
		tex.late:SetText(("+%.2f"):format(lastLateBy))
		tex.late:SetTextColor(c[1], c[2], c[3])
		tex.late:Show()
	else
		tex.late:Hide()
	end
end

-- The zone lights up only while Auto Shot is on. Unknown (no event seen and no way to ask)
-- counts as on, so the zone still brightens if the client never tells us.
local function Lit()
	return inside and autoRepeat ~= false
end

-- Moving during the wind-up delays the shot: the zone says so in the clip color.
local function Clipping()
	return Lit() and moving and db.warnMove and true or false
end

-- Colors follow the settings and whether the swing is inside the zone.
local function ApplyLook()
	if not tex.stand then return end
	local lit = Lit()
	local c = Clipping() and db.clipColor or db.color
	local a = (lit and db.flash) and db.activeAlpha or db.idleAlpha
	tex.stand:SetColorTexture(c[1], c[2], c[3], a)
	local l = db.lineColor
	tex.line:SetColorTexture(l[1], l[2], l[3], 0.95)
	local f = Clipping() and db.clipColor or db.fillColor
	tex.fill:SetColorTexture(f[1], f[2], f[3], db.fillAlpha)
	tex.fill:SetShown(lit and db.fillTint and true or false)
end

local function SetInside(on)
	if inside == on then return end
	inside = on
	ApplyLook()
end

local function HideZone()
	tex.stand:Hide()
	tex.line:Hide()
end

local function Layout()
	if not shotSpell or not bar or not tex.stand then return end
	local dur = swingDuration or WeaponSpeed()
	local width = bar:GetWidth()
	if not dur or Secret(width) or type(width) ~= "number" or width <= 0 then
		HideZone()
		return
	end

	local from = math.max(0, swingStart and standFrom or (dur - Lead()))
	if from >= dur then -- no zone at all
		HideZone()
		return
	end
	local x = from / dur * width

	local s = tex.stand
	if db.band then
		s:ClearAllPoints()
		s:SetPoint("TOPLEFT", bar, "TOPLEFT", x, 0)
		s:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x, 0)
		s:SetWidth(math.max(1, width - x))
		s:Show()
	else
		s:Hide()
	end

	local l = tex.line
	if db.line and x > 0 then
		-- Never thinner than one physical pixel when Edit Mode scales the bar down.
		local w = db.lineWidth
		if PixelUtil and PixelUtil.GetNearestPixelSize then
			w = PixelUtil.GetNearestPixelSize(w, bar:GetEffectiveScale(), 1)
		end
		l:ClearAllPoints()
		l:SetPoint("TOP", bar, "TOPLEFT", x, 0)
		l:SetPoint("BOTTOM", bar, "BOTTOMLEFT", x, 0)
		l:SetWidth(w)
		l:Show()
	else
		l:Hide()
	end
end

local driver = CreateFrame("Frame")

---------------------------------------------------------------------------
-- Our clock. The game's bar clears itself the moment its time runs out, even
-- when the shot is late (the hunter kept moving, or the server is retrying), so
-- after the bar ends we keep the zone lit until the shot is actually reported.
---------------------------------------------------------------------------

local OnUpdate

local function BeginWait(kind, due)
	waitKind = kind
	waitingSince = due or GetTime()
	waitUntil = waitingSince + WAIT_CAP
	Layout() -- the first shot's wait may come before anything drew the zone
	inside = nil -- force the lit look
	SetInside(true)
	driver:SetScript("OnUpdate", OnUpdate)
end

-- The clock stops ticking when nothing runs, unless a late readout still has to be taken down.
local function KeepTicking() return tex.late and tex.late:IsShown() end

local function StopWaiting()
	if not waitingSince then return end
	waitingSince, waitKind = nil, nil
	if tex.stand then tex.stand:SetAlpha(1) end
	SetInside(false)
	if not swingStart and not KeepTicking() then driver:SetScript("OnUpdate", nil) end
end

OnUpdate = function()
	local now = GetTime()
	if KeepTicking() then LateTextOnBar(now) end
	if swingStart then
		local elapsed = now - swingStart
		if elapsed < swingDuration then
			SetInside(elapsed >= standFrom)
			return
		end
		local due = swingStart + swingDuration
		swingStart = nil
		if db.hold and autoRepeat == true and now < due + WAIT_CAP then
			BeginWait("late", due)
			return
		end
		SetInside(false)
		if not KeepTicking() then driver:SetScript("OnUpdate", nil) end
		return
	end
	if waitingSince then
		local t = now - waitingSince
		if now >= waitUntil then
			StopWaiting()
		elseif tex.stand and db.pulse and t >= WAIT_GRACE then
			tex.stand:SetAlpha(0.6 + 0.4 * math.cos((t - WAIT_GRACE) * math.pi * 2.5))
		end
		return
	end
	if not KeepTicking() then driver:SetScript("OnUpdate", nil) end
end

local function StartSwing(duration)
	StopWaiting()
	swingDuration = duration
	swingStart = GetTime()
	standFrom = duration - Lead()
	Layout()
	SetInside(false)
	driver:SetScript("OnUpdate", OnUpdate)
end

local function AskSpell(fn)
	if not fn then return nil end
	local ok, v = pcall(fn, shotSpell)
	if not ok or Secret(v) or type(v) ~= "boolean" then return nil end
	return v
end

-- Auto Shot (or wand Shoot) on or off; nil means we cannot tell. C_Spell.IsAutoRepeatSpell is what
-- Blizzard's own Forever Shoot button reads as the live state (HostileTargetingActionBar.lua), so
-- its answer counts both ways. IsCurrentSpell only means cast or queued, so only its yes counts.
local function ReadAutoRepeat()
	local cs = C_Spell
	if not cs then return nil end
	local on = AskSpell(cs.IsAutoRepeatSpell)
	if on ~= nil then return on end
	if AskSpell(cs.IsCurrentSpell) == true then return true end
	return nil
end

-- false only when the game says the target is out of range of the shot; nil when it cannot tell.
local function ShotInRange()
	local inRange = C_Spell and C_Spell.IsSpellInRange
	if not inRange then return nil end
	local ok, v = pcall(inRange, shotSpell, "target")
	if not ok or Secret(v) or type(v) ~= "boolean" then return nil end
	return v
end

-- Signs that a shot is still due though no swing is running: the player stopped moving, or the
-- server retried the shot. Start a wait, or push back the end of the one that is running.
local function ShotPending()
	if autoRepeat ~= true or swingStart or not db.hold then return end
	if ShotInRange() == false then return end -- standing still will not bring this shot
	if waitingSince then
		waitUntil = GetTime() + WAIT_CAP
	else
		BeginWait("late")
	end
end

local function SetAutoRepeat(on)
	autoRepeat = on
	if on then
		-- No swing running: the first shot's wind-up comes next, so stand still now.
		if not swingStart and not waitingSince and db.hold then
			BeginWait("first")
			return
		end
	else
		StopWaiting()
	end
	ApplyLook()
end

-- After any settings change: zone start, looks and layout.
function ns.ApplySettings()
	ns.SkinSwingBars()
	if swingStart then
		standFrom = swingDuration - Lead()
		inside = GetTime() - swingStart >= standFrom
	end
	if waitingSince and not db.hold then StopWaiting() end
	if tex.stand and not (waitingSince and db.pulse) then tex.stand:SetAlpha(1) end
	ApplyLook()
	Layout()
	LateTextOnBar(GetTime())
	ns.ApplyDisplay()
	if ns.RefreshOptions then ns.RefreshOptions() end
end

local function OnSwing(duration, swingType)
	if Secret(duration) or Secret(swingType) then return end
	if swingType ~= RANGED or type(duration) ~= "number" or duration <= 0 then return end
	local now = GetTime()
	-- A shot event may arrive before the first frame past the deadline.
	-- Use the previous swing's deadline in both event orders.
	lastLateBy = nil
	if db.hold and autoRepeat == true then
		local due = swingStart and (swingStart + swingDuration)
		local deadline = due and (due + WAIT_CAP)
		if waitingSince and waitKind == "late" then
			due, deadline = waitingSince, waitUntil
		end
		if due and now < deadline and now - due >= 0.1 then lastLateBy = now - due end
	end
	lastShotAt = now
	shotCount = shotCount + 1
	StartSwing(duration)
	LateTextOnBar(now)
end

-- What the clock says, for the displays and the alerts (Displays.lua). s is reused.
ns.WeaponSpeed = WeaponSpeed
function ns.Lead() return db and Lead() or 0.5 end
function ns.HasShot() return shotSpell ~= nil end
function ns.ClockState(s)
	if not shotSpell then return nil end
	local now = GetTime()
	s.dur = swingDuration or WeaponSpeed()
	s.lead = swingStart and (swingDuration - standFrom) or Lead()
	s.autoRepeat = autoRepeat
	s.parity = shotCount % 2
	if swingStart then
		s.t = math.min(now - swingStart, swingDuration)
		s.waiting, s.waitAge, s.waitKind = false, nil, nil
	elseif waitingSince then
		s.t = nil
		s.waiting, s.waitAge, s.waitKind = true, now - waitingSince, waitKind
	else
		s.t, s.waiting, s.waitAge, s.waitKind = nil, false, nil, nil
	end
	s.lit = Lit() and true or false
	s.moving = moving
	s.clipping = Clipping()
	s.sinceShot = lastShotAt and (now - lastShotAt) or nil
	s.lateBy = (lastLateBy and s.sinceShot and s.sinceShot < LATE_SHOWN) and lastLateBy or nil
	return s
end

local function Attach()
	if bar then return true end
	local frame = _G.SwingTimerRangedFrame
	local statusBar = frame and frame.StatusBar
	if not statusBar then return false end
	bar = statusBar
	CreateTextures()
	bar:HookScript("OnSizeChanged", Layout)
	inside = false
	ApplyLook()
	Layout()
	return true
end

-- Only the four ranged classes need the swing clock. Keep settings and optional
-- styling available on all characters without registering combat events on alts.
local function Start()
	shotSpell = ns.spellID
	if not _G.SwingTimerRangedFrame or (shotSpell and not Attach()) then
		driver:RegisterEvent("ADDON_LOADED")
	end
	if not shotSpell then return end
	autoRepeat = ReadAutoRepeat()
	if IsPlayerMoving then
		local ok, value = pcall(IsPlayerMoving)
		if ok and not Secret(value) and type(value) == "boolean" then moving = value end
	end
	driver:RegisterEvent("PLAYER_SWING")
	driver:RegisterEvent("PLAYER_STARTED_MOVING")
	driver:RegisterEvent("PLAYER_STOPPED_MOVING")
	driver:RegisterEvent("START_AUTOREPEAT_SPELL")
	driver:RegisterEvent("STOP_AUTOREPEAT_SPELL")
	driver:RegisterEvent("PLAYER_ENTERING_WORLD")
	driver:RegisterUnitEvent("UNIT_SPELLCAST_FAILED_QUIET", "player")
	driver:RegisterEvent("WEAPON_SLOT_CHANGED")
	driver:RegisterUnitEvent("UNIT_ATTACK_SPEED", "player")
	driver:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
	driver:RegisterEvent("UI_SCALE_CHANGED")
	driver:RegisterEvent("DISPLAY_SIZE_CHANGED")
	driver:RegisterEvent("PLAYER_REGEN_ENABLED")
	driver:RegisterEvent("PLAYER_REGEN_DISABLED")
end

function ns.SetEnabled(enabled)
	if ns.conflict then return end
	db.enabled = enabled
	driver:UnregisterAllEvents()
	driver:SetScript("OnUpdate", nil)
	shotSpell, swingDuration, swingStart, standFrom = nil, nil, nil, nil
	waitingSince, waitUntil, waitKind, autoRepeat = nil, nil, nil, nil
	lastShotAt, lastLateBy, inside, moving = nil, nil, false, false
	if tex.stand then
		HideZone()
		tex.fill:Hide()
		tex.late:Hide()
	end
	if enabled then Start() end
	ns.ApplySettings()
end

function ns.Reset()
	-- dispPos lives outside DEFAULTS. Keep the current character's position and switch.
	for key, value in pairs(DEFAULTS) do
		if key ~= "enabled" then db[key] = Copy(value) end
	end
	ns.ApplySettings()
end

driver:RegisterEvent("PLAYER_LOGIN")
driver:SetScript("OnEvent", function(self, event, ...)
	if event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN")
		if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("ShotWindow") then
			ns.conflict = true
			return
		end
		db = type(TinyUIShotWindowDB) == "table" and TinyUIShotWindowDB or {}
		TinyUIShotWindowDB = CopyDefaults(db, DEFAULTS)
		if not ns.DISPLAY_NAMES[db.display] then db.display = "none" end
		if db.style ~= "tiny" and db.style ~= "dark" then db.style = "blizzard" end
		ns.SetEnabled(db.enabled)
		SLASH_TINYUISHOTWINDOW1 = "/shotwindow"
		SLASH_TINYUISHOTWINDOW2 = "/shotwin"
		SlashCmdList.TINYUISHOTWINDOW = ns.Command
		return
	elseif event == "ADDON_LOADED" then
		if not _G.SwingTimerRangedFrame or (shotSpell and not Attach()) then return end
		self:UnregisterEvent("ADDON_LOADED")
		ns.ApplySettings()
		return
	elseif event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_REGEN_DISABLED" then
		ns.WakeDisplay()
		return
	elseif event == "PLAYER_SWING" then
		OnSwing(...)
	elseif event == "START_AUTOREPEAT_SPELL" then
		SetAutoRepeat(true)
	elseif event == "STOP_AUTOREPEAT_SPELL" then
		SetAutoRepeat(false)
	elseif event == "PLAYER_ENTERING_WORLD" then
		-- A loading screen can swallow STOP_AUTOREPEAT_SPELL: ask again.
		autoRepeat = ReadAutoRepeat()
		if autoRepeat ~= true then StopWaiting() end
		ApplyLook()
	elseif event == "PLAYER_STARTED_MOVING" then
		moving = true
		ApplyLook()
	elseif event == "PLAYER_STOPPED_MOVING" then
		moving = false
		ApplyLook()
		ShotPending()
	elseif event == "UNIT_SPELLCAST_FAILED_QUIET" then
		local _, _, spellID = ...
		if not Secret(spellID) and spellID == shotSpell then ShotPending() end
	elseif event == "WEAPON_SLOT_CHANGED" and swingStart then
		-- Blizzard restarts its running bar from 0 over the equipped ranged speed here, with no
		-- PLAYER_SWING; follow it. If the speed cannot be read, keep the old duration.
		StartSwing(WeaponSpeed() or swingDuration)
	elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
		Layout()
	elseif not swingStart and not waitingSince then
		-- Weapon or speed changed while idle: preview with the new weapon speed. A secret speed (in
		-- combat) keeps the last swing, so the next first-shot wait still has a zone to light.
		local ok, _, _, ranged = pcall(UnitAttackSpeed, "player")
		if ok and not Secret(ranged) then
			swingDuration = nil -- readable: the new speed, or hidden when there is no ranged weapon
			Layout()
		elseif tex.stand then
			HideZone() -- unknown speed: no idle preview, but the last swing is kept
		end
	end
	ns.WakeDisplay()
end)
