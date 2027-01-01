-- Sparkle (Thread): an alert when a sparkle appears, a sound and a rumble of the gamepad (1.5.0).
--
-- Each kind of object has an Alert Sound (Sparkle: Appearance), None to begin with. When a sparkle
-- appears on an object it is played, once: the same object again (by its name) only after half a
-- minute, so walking back and forth past an herb does not ring each time. The sounds are the game's
-- own, played by the game's names for them (SOUNDKIT); none is copied into the addon.
--
-- Rumble On Gamepad (Sparkle: Alerts, off to begin with) shakes the gamepad a moment, through the game's
-- C_GamePad.SetVibration (in Forever's API documentation), and only while a gamepad is in use. Which
-- kinds of rumble a gamepad has, and whether Console Port leaves them to an addon, is for the game to
-- show: anything it refuses is left alone without a word.
local ADDON, ns = ...
if not ns.linked then return end

local AGAIN = 30              -- seconds before the same object alerts again (Alert Again After)
local RUMBLE = 0.18           -- seconds the gamepad rumbles
-- the game's name for each sound (SOUNDKIT), and its number where the game has no such table
local KITS = { ping = { 'MAP_PING', 3175 }, chime = { 'TELL_MESSAGE', 3081 }, coins = { 'LOOT_WINDOW_COIN_SOUND', 120 },
	page = { 'IG_QUEST_LIST_OPEN', 875 }, chain = { 'PUT_DOWN_SMALL_CHAIN', 1212 },
	ready = { 'READY_CHECK', 8960 }, warning = { 'RAID_WARNING', 8959 }, quest = { 'IG_QUEST_LIST_COMPLETE', 878 },
	clock = { 'ALARM_CLOCK_WARNING_3', 12889 }, toast = { 'UI_BNET_TOAST', 18019 } }

local rang                    -- when the Rare Find Sound was last played
local GAP = 0.6               -- seconds in which a second object does not alert again
local latest                  -- when the last alert was
local heard = {}              -- [name] = when it last alerted

-- Plays one of the sounds by its key ('none' plays nothing). True when the game took it.
function ns.CuePlay(sound)
	local kit = KITS[sound]
	if not (kit and PlaySound) then return false end
	local kits = rawget(_G, 'SOUNDKIT')
	local id = type(kits) == 'table' and tonumber(kits[kit[1]]) or kit[2]
	local loud = (tonumber(ns.Get('cueVolume')) or 100) / 100
	if loud >= 1 then return (pcall(PlaySound, id)) end
	return (pcall(PlaySound, id, nil, nil, nil, nil, loud))      -- (its sixth argument: a volume of its own)
end

-- Is a gamepad in use? Asked of the game; where it cannot be asked, no.
local function Gamepad()
	local pad = rawget(_G, 'C_GamePad')
	if type(pad) ~= 'table' or type(pad.SetVibration) ~= 'function' then return false end
	if type(pad.IsEnabled) == 'function' then
		local ok, on = pcall(pad.IsEnabled)
		if ok and on == false then return false end
	end
	if type(pad.GetActiveDeviceID) == 'function' then
		local ok, id = pcall(pad.GetActiveDeviceID)
		if ok and id == nil then return false end
	end
	return true
end

local rumbles = 0
-- Rumbles the gamepad a moment, as strong as Rumble Strength says (or `strength`, 0 to 1, for
-- seconds `long`). True when the game took it.
function ns.Rumble(strength, long)
	if not Gamepad() then return false end
	local pad = C_GamePad
	strength = strength or (ns.Get('cueRumbleStrength') or 50) / 100
	if not pcall(pad.SetVibration, 'Low', strength) then return false end
	rumbles = rumbles + 1
	local mine = rumbles
	C_Timer.After(long or RUMBLE, function()
		if mine == rumbles and type(pad.StopVibration) == 'function' then pcall(pad.StopVibration) end
	end)
	return true
end

-- Different Rumble For Each Type: { { after how many seconds, for how long, how strong of Rumble Strength }, ... }.
local PATTERNS = { herb = { { 0, 0.35, 0.6 } }, ore = { { 0, 0.1, 1 }, { 0.22, 0.1, 1 } }, quest = { { 0, 0.5, 1 } },
	loot = { { 0, 0.1, 1 }, { 0.22, 0.1, 1 }, { 0.44, 0.1, 1 } } }
PATTERNS.questcorpse = PATTERNS.quest
function ns.RumbleFor(kind)
	local pattern = ns.Get('cuePattern') and PATTERNS[kind]
	if not pattern then return ns.Rumble() end
	local strength = (ns.Get('cueRumbleStrength') or 50) / 100
	for _, one in ipairs(pattern) do
		local function Go() return ns.Rumble(strength * one[3], one[2]) end
		if one[1] == 0 then
			if not Go() then return false end
		else
			C_Timer.After(one[1], Go)
		end
	end
	return true
end

-- A soft light at the edges of the screen, once: no blinking.
local FLASH = 0.9             -- seconds
local flash
function ns.Flash(r, g, b)
	if not flash then
		flash = CreateFrame('Frame', nil, UIParent)
		flash:SetAllPoints(UIParent)
		flash:SetFrameStrata('BACKGROUND')
		flash:EnableMouse(false)
		flash.light = flash:CreateTexture(nil, 'BACKGROUND')
		flash.light:SetTexture('Interface\\AddOns\\' .. ADDON .. '\\Media\\edge')
		flash.light:SetBlendMode('ADD')
		flash.light:SetAllPoints(flash)
		flash:SetScript('OnUpdate', function(self, elapsed)
			self.age = self.age + elapsed
			if self.age >= FLASH then return self:Hide() end
			self:SetAlpha(ns.Fade(0.75 * math.sin(self.age / FLASH * math.pi)))
		end)
		ns.ScreenFlash = flash                            -- (for the checks)
	end
	flash.light:SetVertexColor(r, g, b)
	-- (one while another is still there goes on from where it is)
	flash.age = flash:IsShown() and flash.age and math.min(flash.age, FLASH / 2) or 0
	if flash.age == 0 then flash:SetAlpha(0) end
	flash:Show()
end

-- A line of words over the middle of the screen, for a moment.
local SHOUT = 1.8             -- seconds
local shout
function ns.Shout(words, r, g, b)
	if not shout then
		shout = CreateFrame('Frame', nil, UIParent)
		shout:SetSize(400, 30)
		shout:SetPoint('CENTER', UIParent, 'CENTER', 0, 190)
		shout:SetFrameStrata('HIGH')
		shout:EnableMouse(false)
		shout.words = shout:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
		shout.words:SetPoint('CENTER', shout, 'CENTER', 0, 0)
		shout:SetScript('OnUpdate', function(self, elapsed)
			self.age = self.age + elapsed
			if self.age >= SHOUT then return self:Hide() end
			self:SetAlpha(ns.Fade(math.min(self.age * 8, (SHOUT - self.age) * 2)))
		end)
		ns.ScreenShout = shout                            -- (for the checks)
	end
	shout.words:SetText(words)
	shout.words:SetTextColor(r, g, b)
	shout.age = 0
	shout:SetAlpha(0)
	shout:Show()
end

-- Says a few words with the game's text to speech: in the voice chosen in the game's options, else the first there is.
function ns.Speak(words)
	local chat, tts, enum = rawget(_G, 'C_VoiceChat'), rawget(_G, 'C_TTSSettings'), rawget(_G, 'Enum')
	if type(chat) ~= 'table' or type(chat.SpeakText) ~= 'function' then return false end
	local voice
	if type(tts) == 'table' and tts.GetVoiceOptionID and type(enum) == 'table' and enum.TtsVoiceType then
		local ok, id = pcall(tts.GetVoiceOptionID, enum.TtsVoiceType.Standard)
		voice = ok and type(id) == 'number' and id or nil
	end
	if not voice and chat.GetTtsVoices then
		local ok, voices = pcall(chat.GetTtsVoices)
		voice = ok and type(voices) == 'table' and voices[1] and voices[1].voiceID
	end
	if not voice then return false end
	return (pcall(chat.SpeakText, voice, words, 0, tonumber(ns.Get('cueVolume')) or 100, false))
end

-- A sparkle has just appeared on an object (Sparkle.lua): alert, unless this one did a moment ago.
function ns.Cue(kind, name, look, was)
	local now = GetTime()
	-- (a seldom one: always)
	local find = ns.Get('cueRare')
	if find ~= 'none' and was and ns.IsSeldom(was.number, name) then
		if not (rang and now - rang < 2) then ns.CuePlay(find) end
		rang = now
		return
	end
	local key = (name or '?') .. ':' .. tostring(kind)
	-- (two things at once are one alert: the second may ring when it is next come upon)
	if latest and now > latest and now - latest < GAP then return end
	if heard[key] and now - heard[key] < (tonumber(ns.Get('cueAgain')) or AGAIN) then return end
	if ns.Get('cueCombat') and InCombatLockdown and InCombatLockdown() then return end
	if ns.Get('cueTake') and was and (was.low or was.lacks or was.locked) then return end
	local sound = look and look.sound or 'none'
	local rumble = ns.Get('cueRumble') and (ns.Get('cueRumbleFor') == 'all' or sound ~= 'none')
	local speak = name and (ns.Get('cueSpeak') == 'all' or ns.Get('cueSpeak') == 'alert' and sound ~= 'none')
	local light = ns.Get('cueFlash') == 'all' or ns.Get('cueFlash') == 'alert' and sound ~= 'none'
	if sound == 'none' and not (rumble or speak or light) then return end
	heard[key], latest = now, now
	if sound ~= 'none' then ns.CuePlay(sound) end
	if rumble then ns.RumbleFor(kind) end
	if speak then ns.Speak(name) end
	if light and look then ns.Flash(look.r, look.g, look.b) end
end

-- The Preview Rumble button.
function ns.CueTest()
	if not ns.Rumble() then
		ns.Print('No gamepad in use, or the game did not let the gamepad rumble.')
	elseif not ns.Get('cueRumble') then
		ns.Print('Preview only: Rumble On Gamepad is disabled.')
	end
end
