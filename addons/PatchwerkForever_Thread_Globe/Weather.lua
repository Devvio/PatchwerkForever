-- Globe (Thread): the game's own day and night, the weather where you are, and the weather last seen
-- in other zones.
--
--   day and night   the game says whether it is day or night (the badge by the minimap), and tells when it
--                   turns. The hour circle's tooltip says Day or Night in the game's word. Each turn seen
--                   is kept, by the game's clock: once a dawn and a dusk are known, the sun goes over the
--                   globe by them (ns.SunHour: 6 at the game's dawn, 18 at its dusk), so the night side and
--                   the candle keep the game's day, where before they went by the clock alone, noon at 12.
--                   The game has one day for the whole world; the night going round the globe is ours.
--   weather         the game says the weather where you stand, and only there: rain, snow, a sandstorm or
--                   something else, and how hard. A small mark over your place shows it (Show The Weather),
--                   and the hour circle's tooltip names it. No other zone's weather can be asked for.
--   last seen       so each zone's weather is kept as it was last seen, by you as you pass through or by a
--                   player in your group or guild who has the globe (Share The Weather: each tells the
--                   others the weather where they stand, by addon messages, as it changes and now and then).
--                   A zone with weather has its mark under the zone's name, fainter as it gets older, with
--                   who saw it and how long ago; after half an hour it is forgotten. The game's files do not
--                   say which zone has which weather: the server picks it as it goes.
--   moving          Storms.lua draws a storm over each zone that has weather: clouds, and rain, snow or sand
--                   falling out of them (ns.WeatherStorms: which zones, as the marks were last listed).
--   others' reports the addon Forever Weather Forecast has its users tell each other the weather too, over
--                   the guild, the group and a chat channel of its own. What they tell is read here as well
--                   (its messages only: nothing is sent in its name, and nothing of the addon is used), so
--                   with it installed, or with its users in your guild or group, more zones are marked.
--
-- Some of how the weather is looked at was learned from that addon (by KodeMan): the game's answer is
-- taken as a table or as two numbers, from whichever of its functions is there; under a roof the game
-- says clear while it rains, so the weather seen outside is kept for a while; on a flight a zone's
-- weather is not believed until you have been over it a few seconds; and a zone just entered is looked
-- at once more a moment later.
--
-- A game client that says neither: day is 6 to 20 by the clock, as it was, and no weather is shown.
-- The weather's marks are our own (tools/globe_more.py).
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks

local FX = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\'
local SETTLED = 10                    -- seconds in the world before a turn of the day is believed (none is, coming in)
local DAY_LEAST, DAY_MOST = 6, 18     -- a day shorter or longer than this (hours) was not learned right
local LIGHT, HEAVY = 0.4, 0.7         -- weather less hard than the first is light, as hard as the second heavy
local ABOVE = 30                      -- the weather's mark is drawn this many points above your place
local BELOW = -17                     -- and a zone's this far under the zone's name
local PREFIX = 'PWFGlobe'             -- the globe's addon messages (Together.lua's)
local STALE = 30 * 60                 -- seconds a zone's weather is kept since it was last seen
local RETELL = 5 * 60                 -- seconds between two tellings of weather that has not changed
local TELL_EVERY = 10                 -- seconds at least between two tellings
local LOOK_EVERY = 30                 -- seconds between two looks at the weather where you are
local CHANGED = 0.15                  -- weather this much harder or softer is told again
local THEIRS = 'WTRF'                 -- Forever Weather Forecast's addon messages
local ROOF = 15 * 60                  -- seconds the weather seen outside is kept while you are under a roof
local SETTLE = 4                      -- seconds over a zone, on a flight, before its weather is believed
local AGAIN = 1.5                     -- seconds after a zone is entered that its weather is looked at once more
local BEGAN_MOST = 6 * 3600           -- a report's weather is not said to have begun longer ago than this

local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local function On(key) return ns.Get(key) and true or false end
local function Plain(v) return not (issecretvalue and issecretvalue(v)) end

---------------------------------------------------------------------------
-- Day and night
---------------------------------------------------------------------------
-- The game's clock, in hours (nil where it has none).
local function Clock()
	if GetGameTime then
		local ok, h, m = pcall(GetGameTime)
		if ok and type(h) == 'number' then return h + (type(m) == 'number' and m or 0) / 60 end
	end
	return nil
end

-- Day or night; and whether the game said so (false: by the clock, day from 6 to 20).
function ns.DayTime()
	local dt = rawget(_G, 'C_DateAndTime')
	if type(dt) == 'table' and type(dt.IsDayTime) == 'function' then
		local ok, day = pcall(dt.IsDayTime)
		if ok and Plain(day) and type(day) == 'boolean' then return day, true end
	end
	local t = Clock() or 12
	return t >= 6 and t < 20, false
end

-- The game's dawn (the clock's hour) and how long its day is (hours), as seen to turn; nil until both a
-- dawn and a dusk were seen.
local function Turns()
	local sun = ns.Kept().sun
	if type(sun) ~= 'table' or type(sun.dawn) ~= 'number' or type(sun.dusk) ~= 'number' then return nil end
	local day = (sun.dusk - sun.dawn) % 24
	if day < DAY_LEAST or day > DAY_MOST then return nil end
	return sun.dawn, day
end

-- When the day next turns: to night ('dusk') or to day ('dawn'), and in how many seconds; nil seconds until both were seen.
function ns.SunTurns()
	local day = ns.DayTime()
	local dawn, long = Turns()
	local t = Clock()
	if not (dawn and t) then return day and 'dusk' or 'dawn', nil end
	return day and 'dusk' or 'dawn', ((day and dawn + long or dawn) - t) % 24 * 3600
end

-- The hour by the sun: the game's clock, stretched so that 6 is the game's dawn and 18 its dusk. The
-- clock itself until those are known.
function ns.SunHour()
	local t = Clock() or 12
	local dawn, day = Turns()
	if not dawn then return t end
	local since = (t - dawn) % 24
	if since < day then return 6 + since / day * 12 end
	return (18 + (since - day) / (24 - day) * 12) % 24
end

-- A turn of the day is kept when it was seen: the game said the other before, and you have been in the
-- world a little while (what it says as you come in is not a turn).
local wasDay, cameIn
Marks.On('PLAYER_ENTERING_WORLD', function()
	local day, said = ns.DayTime()
	wasDay = nil
	if said then wasDay = day end
	cameIn = GetTime()
end)
Marks.On('DIEL_CYCLE_CHANGED', function(isDay)
	if type(isDay) ~= 'boolean' or not Plain(isDay) then
		local day, said = ns.DayTime()
		if not said then return end
		isDay = day
	end
	local t = Clock()
	if t and wasDay ~= nil and isDay ~= wasDay and cameIn and GetTime() - cameIn > SETTLED then
		local db = ns.Kept()
		if type(db.sun) ~= 'table' then db.sun = {} end
		db.sun[isDay and 'dawn' or 'dusk'] = t
	end
	wasDay = isDay
	G.Changed()
end)

---------------------------------------------------------------------------
-- The weather where you are
---------------------------------------------------------------------------
-- By the game's number for it (Enum.WeatherType; 0 is clear): its name, and which of the picture's four it is.
local KINDS = {
	[1] = { name = 'Rain', cell = 0, hard = true },
	[2] = { name = 'Snow', cell = 1, hard = true },
	[3] = { name = 'Sandstorm', cell = 2 },
	[4] = { name = 'Unusual Weather', cell = 3 },
}
for id, kind in pairs(KINDS) do kind.id, kind.coords = id, { kind.cell / 4, (kind.cell + 1) / 4, 0, 1 } end

-- What one of the game's weather functions answered: the kind's number and how hard. The answer is a table
-- { type, intensity } on this client, and the two numbers themselves on others.
local function Answer(a, b)
	if not (Plain(a) and Plain(b)) then return nil end
	local kind, much = a, b
	if type(a) == 'table' then
		kind, much = a.type, a.intensity
		if not (Plain(kind) and Plain(much)) then return nil end
	end
	if type(kind) ~= 'number' then return nil end
	return kind, type(much) == 'number' and much or 0
end

-- What WEATHER_CHANGED itself told, on a client where it carries the weather: kind, much (and fresh:
-- told since the last look, so it is of the zone you are in now).
local heard = {}

-- The weather where you are, as the game says it: its kind (one of KINDS; nil when it is clear), how hard,
-- and whether the game says the weather at all. Asked of whichever of the game's functions is there, the
-- first that says weather; where none says anything, what the event told. (A kind with no name here is
-- unusual weather.)
local function Weather()
	local api = rawget(_G, 'C_Weather')
	local one, two = type(api) == 'table' and api.GetCurrentWeather, type(api) == 'table' and api.GetWeatherInfo
	local three = rawget(_G, 'GetWeatherInfo')
	local kind, much, said = nil, 0, false
	for i = 1, 3 do
		local fn = (i == 1 and one) or (i == 2 and two) or (i == 3 and three)
		if type(fn) == 'function' then
			local ok, a, b = pcall(fn)
			local k, m
			if ok then k, m = Answer(a, b) end
			if k then
				said = true
				if k ~= 0 then
					kind, much = k, m
					break
				end
			end
		end
	end
	if not said and heard.kind then kind, much, said = heard.kind ~= 0 and heard.kind or nil, heard.much or 0, true end
	if not (said and kind) then return nil, 0, said end
	return KINDS[kind] or KINDS[4], much, true
end

-- The weather where you are, as it is outside: the same, but under a roof, where the game says clear
-- while it rains, the weather last seen in this zone is kept for a while. The fourth answer says that it
-- was kept; the fifth, that you are under a roof and the game says clear, so what is outside is not known.
local outside = {}                    -- the weather last seen where you are: kind (of KINDS), much, at
local function Mine()
	local kind, much, said = Weather()
	if not said then return nil, 0, false, false, false end
	if kind then
		outside.kind, outside.much, outside.at = kind, much, GetTime()
		return kind, much, true, false, false
	end
	local roofed = false
	if IsIndoors then
		local ok, inside = pcall(IsIndoors)
		roofed = ok and Plain(inside) and (inside == true or inside == 1)
	end
	if roofed and outside.kind and GetTime() - outside.at < ROOF then return outside.kind, outside.much, true, true, true end
	outside.kind = nil
	return nil, 0, true, false, roofed
end

local function Words(kind, much)
	if not kind then return 'Clear' end
	if kind.hard and much > 0 and much < LIGHT then return 'Light ' .. kind.name end
	if kind.hard and much >= HEAVY then return 'Heavy ' .. kind.name end
	return kind.name
end

-- The weather where you are, in words ('Clear', 'Light Rain'); nil where the game does not say.
function ns.WeatherWords()
	local kind, much, said = Mine()
	if not said then return nil end
	return Words(kind, much)
end

---------------------------------------------------------------------------
-- The weather last seen in each zone
---------------------------------------------------------------------------
local function Now()
	if GetServerTime then
		local ok, t = pcall(GetServerTime)
		if ok and type(t) == 'number' then return t end
	end
	return GetTime()
end

-- Each zone's weather as last seen, by the zone's number: { kind (0: clear), much, at (the server's time),
-- by (who told of it; none: you saw it) }. Kept with the globe's other things, and forgotten once stale.
local function Seen()
	local db = ns.Kept()
	if type(db.weather) ~= 'table' then db.weather = {} end
	return db.weather
end

-- A zone of the globe by its number: { c, zone }.
local byId
local function Zone(id)
	if not byId then
		if G.Prepare then G.Prepare() end
		byId = {}
		for map, data in pairs(ns.ZONES or {}) do
			local c = G.continents[map]
			for _, zone in ipairs(c and data.zones or {}) do byId[zone.id] = { c = c, zone = zone } end
		end
	end
	return byId[id]
end

local function Short(name)
	if type(name) ~= 'string' then return '?' end
	return (name:match('^([^%-]+)')) or name
end

local chat = rawget(_G, 'C_ChatInfo')
if type(chat) == 'table' and chat.RegisterAddonMessagePrefix then pcall(chat.RegisterAddonMessagePrefix, PREFIX) end
local here                            -- the zone you are in (its number), when the weather there was last looked at
local told = { at = -1e9 }            -- what was last told: zone, kind, much, and when

-- The weather of a zone, told to your group and your guild (those of them who have the globe).
local function Tell(zone, kind, much)
	told = { zone = zone, kind = kind, much = much, at = GetTime() }
	if not (type(chat) == 'table' and chat.SendAddonMessage) then return end
	local text = ('W:%d:%d:%d'):format(zone, kind, floor(max(0, min(1, much)) * 100 + 0.5))
	if IsInRaid and IsInRaid() then
		pcall(chat.SendAddonMessage, PREFIX, text, 'RAID')
	elseif IsInGroup and IsInGroup() then
		pcall(chat.SendAddonMessage, PREFIX, text, 'PARTY')
	end
	if IsInGuild and IsInGuild() then pcall(chat.SendAddonMessage, PREFIX, text, 'GUILD') end
end

-- How long a kind of weather lasts, learned where you saw it begin and end without leaving the zone: Kept().lasts[kind] =
-- { how often, seconds in all }.
local spell                           -- the weather you are in: { zone, kind, at }; kind 0: clear, so what comes next begins
local function Spell(zone, kind)
	if spell and spell.zone == zone and spell.kind == kind then return end
	local was = spell and spell.zone == zone and spell or nil
	if was and was.kind ~= 0 and was.whole then
		local db = ns.Kept()
		if type(db.lasts) ~= 'table' then db.lasts = {} end
		local one = db.lasts[was.kind] or { 0, 0 }
		db.lasts[was.kind] = { one[1] + 1, one[2] + GetTime() - was.at }
	end
	spell = { zone = zone, kind = kind, at = GetTime(), whole = was ~= nil }
end

-- A look at the weather where you are: kept for the zone you are in, and told when it has changed, or
-- now and then while it lasts. Clear weather is told only where it puts something right: weather you
-- told of here, or were told of.
local lastZone, zoneSince = nil, 0     -- the zone you were in at the last look, and since when
local unsettled = false               -- on a flight, just come over a zone: its weather is not believed yet
local function Look()
	local _, _, said = Weather()
	local zone
	if said then
		if G.Prepare then G.Prepare() end
		local _, me = G.MyPlace()
		if me then _, zone = G.ZoneAt(me) end
	end
	unsettled = false
	if not zone then
		here, lastZone, outside.kind, spell = nil, nil, nil, nil
		return
	end
	local seen, id = Seen(), zone.id
	here = id
	if id ~= lastZone then
		lastZone, zoneSince, outside.kind = id, GetTime(), nil
		if not heard.fresh then heard.kind = nil end
	end
	heard.fresh = nil
	-- (on a flight the game is a moment behind as you cross into a zone: not believed until you are well over it)
	if UnitOnTaxi and select(2, pcall(UnitOnTaxi, 'player')) == true and GetTime() - zoneSince < SETTLE then
		unsettled = true
		return
	end
	-- (what the event told in the zone before is gone by now: then nothing is known here yet. And under a
	-- roof with the game saying clear nothing is seen: what was seen outside stays as kept, with its own time)
	local kind, much, known, _, blind = Mine()
	if not known or blind then
		spell = nil                       -- (nor how long it goes on)
		return
	end
	local n = kind and kind.id or 0
	local was = seen[id]
	Spell(id, n)
	seen[id] = { kind = n, much = much, at = Now() }
	if not On('globeWeatherShare') or GetTime() - told.at < TELL_EVERY then return end
	if n == 0 then
		if (told.zone == id and told.kind ~= 0) or (type(was) == 'table' and was.by and was.kind ~= 0) then Tell(id, 0, 0) end
	elseif told.zone ~= id or told.kind ~= n or abs((told.much or 0) - much) >= CHANGED or GetTime() - told.at > RETELL then
		Tell(id, n, much)
	end
end

-- How long ago a zone's weather was seen, and by whom.
local function Ago(w, now)
	local mins = floor(max(0, now - w.at) / 60)
	local when = mins < 1 and 'just now' or mins == 1 and '1 min ago' or ('%d min ago'):format(mins)
	if w.by then return ('Seen by %s %s.'):format(w.by, when) end
	if w.from then return ('Reported %s (Forever Weather Forecast).'):format(when) end
	return ('Seen %s.'):format(when)
end

-- The zones with weather as the marks were last listed, by zone: { kind (the game's number), much, at (the
-- zone's middle), reach, alpha (fainter the older it is) }. The zone you are in among them. (Storms.lua)
local storms = {}
function ns.WeatherStorms() return storms end
local function Storm(id, kind, much, alpha)
	local hit = Zone(id)
	if not hit then return end
	G.Outline(hit.c, hit.zone)            -- (the zone's middle and reach)
	storms[id] = { kind = kind, much = much, at = hit.zone.mid, reach = hit.zone.reach, alpha = alpha }
	return hit
end

Marks.Source('weather', {
	order = 58,
	plain = true,
	every = 1,                        -- (it is over you, and you walk)
	Shown = function() return On('globeWeather') end,
	Fill = function(mark)
		Look()
		for id in pairs(storms) do storms[id] = nil end
		local kind, much, _, roofed = Mine()
		local _, me = G.MyPlace()
		if kind and here and not unsettled then Storm(here, kind.id, much, 1) end
		if kind and me and not unsettled then
			mark({ p = me, icon = FX .. 'weather', coords = kind.coords, size = 22, dy = ABOVE, keep = true, rank = 70, nofar = true,
				name = Words(kind, much), lines = { roofed and 'The weather outside: you are under a roof.' or 'The weather where you are.' } })
		end
		-- (the other zones': under each zone's name, fainter the older it is; the stale ones forgotten)
		local seen, now = Seen(), Now()
		for id, w in pairs(seen) do
			local age = type(w) == 'table' and type(w.at) == 'number' and now - w.at
			if not age or age > STALE or age < -STALE then
				seen[id] = nil
			elseif id ~= here and KINDS[w.kind] then
				local hit = Storm(id, w.kind, w.much or 0, 1 - 0.5 * max(0, age) / STALE)
				if hit then
					local name = G.ZoneName(hit.zone)
					local lines = { Ago(w, now) }
					if type(w.since) == 'number' and now - w.since >= 60 then
						lines[2] = ('It began about %d min ago.'):format(floor((now - w.since) / 60))
					end
					mark({ p = G.NameAt(name) or hit.zone.mid, icon = FX .. 'weather', coords = KINDS[w.kind].coords, size = 18,
						dy = BELOW, keep = true, rank = 44, alpha = 1 - 0.5 * max(0, age) / STALE, zone = id,
						name = ('%s: %s'):format(name, Words(KINDS[w.kind], w.much or 0)), lines = lines })
				end
			end
		end
	end,
})

-- For a list (Days.lua): the zones with weather now, yours first, then the last seen first: { { id, name, words, yours, ago,
-- lasts (seconds such weather usually takes, or nil), on (seconds it has gone on here, or nil), p }, ... }.
function ns.WeatherList()
	local out, now, lasts = {}, Now(), ns.Kept().lasts
	local function Lasts(kind)
		local one = type(lasts) == 'table' and lasts[kind]
		return type(one) == 'table' and one[1] > 0 and one[2] / one[1] or nil
	end
	for id, w in pairs(Seen()) do
		local hit = type(w) == 'table' and type(w.at) == 'number' and KINDS[w.kind] and math.abs(now - w.at) <= STALE and Zone(id)
		if hit then
			G.Outline(hit.c, hit.zone)
			out[#out + 1] = { id = id, name = G.ZoneName(hit.zone), words = Words(KINDS[w.kind], w.much or 0), yours = id == here, at = w.at, ago = Ago(w, now), lasts = Lasts(w.kind),
				on = id == here and spell and spell.zone == id and spell.whole and GetTime() - spell.at or nil, p = hit.zone.mid }
		end
	end
	table.sort(out, function(a, b)
		if a.yours ~= b.yours then return a.yours end
		if a.at ~= b.at then return a.at > b.at end
		return a.name < b.name
	end)
	return out
end

local function Changed()
	ns.Try('weather', Look)
	Marks.Changed('weather')
end
Marks.On('WEATHER_CHANGED', function(kind, much)
	-- (on a client whose event carries the weather, it is kept for where no function says it)
	local k, m = Answer(kind, much)
	heard.kind, heard.much, heard.fresh = k, m, k ~= nil or nil
	Changed()
end)
Marks.On('PLAYER_ENTERING_WORLD', Changed)
Marks.On('ZONE_CHANGED_INDOORS', Changed)
Marks.On('ZONE_CHANGED_NEW_AREA', function()
	Changed()
	-- (the game is a moment behind with a new zone's weather: looked at once more, and again once a
	-- flight has been over it long enough)
	local timer = rawget(_G, 'C_Timer')
	if type(timer) == 'table' and timer.After then
		pcall(timer.After, AGAIN, Changed)
		pcall(timer.After, SETTLE + 1, Changed)
	end
end)

-- (looked at now and then with the globe closed too, so that the weather is kept and told as you travel)
local looker, since = CreateFrame('Frame'), 0
looker:SetScript('OnUpdate', function(_, elapsed)
	since = since + (elapsed or 0)
	if since < LOOK_EVERY then return end
	since = 0
	ns.Try('weather', Look)
end)

-- A zone of the globe by the number of its map in the game (the zone of that map's name): { c, zone }.
local byName, ofMap = nil, {}
local function ZoneOfMap(uiMap)
	local hit = ofMap[uiMap]
	if hit == nil then
		hit = false
		local ok, info = pcall(C_Map.GetMapInfo, uiMap)
		local name = ok and type(info) == 'table' and info.name
		if type(name) == 'string' and Plain(name) then
			if not byName then
				Zone(0)
				byName = {}
				for _, one in pairs(byId) do
					byName[one.zone.name:lower()] = one
					byName[G.ZoneName(one.zone):lower()] = one
				end
			end
			hit = byName[name:lower()] or false
		end
		ofMap[uiMap] = hit
	end
	return hit or nil
end

-- The kind of realm this is, as Forever Weather Forecast names it in its messages (realms of another kind
-- have weather of their own); nil where the game does not say.
local RULES = { PVE = true, PVP = true, RP = true, RPPVP = true, HC = true }
local realm                           -- (asked once: it does not change while you play)
local function Rules()
	if realm then return realm end
	local rules, kinds = rawget(_G, 'C_GameRules'), Enum and Enum.GameRule
	if type(rules) ~= 'table' or type(rules.IsGameRuleActive) ~= 'function' or type(kinds) ~= 'table' then return nil end
	local function Active(rule)
		if rule == nil then return nil end
		local ok, on = pcall(rules.IsGameRuleActive, rule)
		if ok and Plain(on) then return on == true end
	end
	local pvp, rp, hc = Active(kinds.PvPRuleset), Active(kinds.RPRuleset), Active(kinds.HardcoreRuleset)
	if pvp == nil and rp == nil and hc == nil then return nil end
	realm = (pvp and rp and 'RPPVP') or (pvp and 'PVP') or (rp and 'RP') or (hc and 'HC') or 'PVE'
	return realm
end

-- One of Forever Weather Forecast's messages. Three of its kinds say a zone's weather: what a user sees
-- (WF1), the same in answer to being asked (WF_PONG), and what one passes on from another (WFR, with how
-- old it is). Each names the zone by its map's number, the kind (0 to 3), how hard (a hundredth; -1 where
-- unknown), when it began (the server's time) and the kind of realm. Who sent it is not kept: that addon
-- does not show its users' names either.
local function Theirs(text)
	local parts = {}
	for part in (text .. ':'):gmatch('(.-):') do parts[#parts + 1] = part end
	local map, kind, pct, began, rules, age
	if parts[1] == 'WF1' then
		map, kind, pct, began, rules = parts[2], parts[3], parts[4], parts[5], parts[8]
	elseif parts[1] == 'WF_PONG' then
		map, kind, pct, began, rules = parts[2], parts[3], parts[4], parts[5], parts[9]
	elseif parts[1] == 'WFR' then
		map, kind, pct, began, rules, age = parts[3], parts[4], parts[5], parts[6], parts[9], parts[11]
	else
		return
	end
	map, kind, pct, began, age = tonumber(map), tonumber(kind), tonumber(pct), tonumber(began), tonumber(age) or 0
	if not map or not kind or not (kind == 0 or KINDS[kind]) or kind > 3 or age < 0 or age >= STALE then return end
	local mine = Rules()
	rules = type(rules) == 'string' and rules:upper() or nil
	if mine and rules and RULES[rules] and rules ~= mine then return end
	local hit = ZoneOfMap(map)
	if not hit or hit.zone.id == here then return end
	local seen, id, now = Seen(), hit.zone.id, Now()
	local was = seen[id]
	if type(was) == 'table' and type(was.at) == 'number' and was.at > now - age then return end      -- (a newer one is kept)
	local w = { kind = kind, much = pct and pct >= 0 and min(100, pct) / 100 or 0, at = now - age, from = 'fwf' }
	if kind ~= 0 and began and began > 0 and now >= began and now - began < BEGAN_MOST then w.since = began end
	seen[id] = w
	if type(was) ~= 'table' or was.kind ~= kind then Marks.Changed('weather') end
end
if type(chat) == 'table' and chat.RegisterAddonMessagePrefix then pcall(chat.RegisterAddonMessagePrefix, THEIRS) end

-- What a player of your group or guild tells of the weather where they stand.
Marks.On('CHAT_MSG_ADDON', function(prefix, text, channel, sender)
	if not (Plain(prefix) and Plain(text) and Plain(channel) and Plain(sender)) then return end
	if prefix == THEIRS and type(text) == 'string' and On('globeWeatherShare') then return Theirs(text) end
	if prefix ~= PREFIX or type(text) ~= 'string' or text:sub(1, 2) ~= 'W:' or not On('globeWeatherShare') then return end
	if channel ~= 'PARTY' and channel ~= 'RAID' and channel ~= 'GUILD' then return end
	local ok, me = pcall(UnitName, 'player')
	if ok and Short(sender) == me then return end           -- (your own, come back)
	local zone, kind, much = text:match('^W:(%d+):(%d+):(%d+)$')
	zone, kind, much = tonumber(zone), tonumber(kind), tonumber(much)
	-- (a zone the globe has, a kind it knows, and not the zone you are in: you see that one yourself)
	if not zone or zone == here or not (kind == 0 or KINDS[kind]) or much > 100 or not Zone(zone) then return end
	Seen()[zone] = { kind = kind, much = much / 100, at = Now(), by = Short(sender) }
	Marks.Changed('weather')
end)

-- For the checks outside the game.
function ns.WeatherState()
	local kind, much, said = Weather()
	local dawn, day = Turns()
	return { kind = kind and kind.name or nil, much = much, said = said, words = ns.WeatherWords(),
		day = (ns.DayTime()), dawn = dawn, long = day, sun = ns.SunHour(), here = here, seen = Seen(), told = told,
		rules = Rules() }
end
