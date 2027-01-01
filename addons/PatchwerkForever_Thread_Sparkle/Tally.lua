-- Sparkle (Thread): what you gathered (1.7.0).
--
-- Every herb, vein, chest, quest object and skin is counted when the cast on it has succeeded, and a corpse when its
-- loot opens, once each (by the thing's GUID: a vein struck three times is one vein). Kept for each character:
--   PatchwerkForever_Thread_SparkleDB.tally[the character's GUID] = { [name] = { kind =, n = }, ... }
-- Corpses are one entry together, not one for each creature there is.
local ADDON, ns = ...
if not ns.linked then return end

local Plain = ns.Plain
local COUNTED = { herb = true, ore = true, loot = true, quest = true, skin = true, corpse = true, questcorpse = true }
local CORPSES, SKINS = 'Corpses', 'Skins'
local MANY = 200              -- GUIDs remembered, so nothing is counted twice; then begun anew

local seen, count = {}, 0
local listeners = {}          -- fn(was, entry, name): what else is done when something is taken

-- The character's own table.
local function Mine()
	local db = PatchwerkForever_Thread_SparkleDB
	if type(db) ~= 'table' then return {} end
	db.tally = type(db.tally) == 'table' and db.tally or {}
	local ok, who = pcall(UnitGUID, 'player')
	who = ok and Plain(who) and type(who) == 'string' and who or 'unknown'
	db.tally[who] = type(db.tally[who]) == 'table' and db.tally[who] or {}
	return db.tally[who]
end
ns.TallyOf = Mine

-- Something was taken (Sparkle.lua): `was` is its record.
function ns.Tally(was)
	if not (ns.Get('tally') and was and was.name and COUNTED[was.kind]) then return end
	local corpse = was.kind == 'corpse' or was.kind == 'questcorpse'
	local guid = was.guid or (was.name .. GetTime())
	local key = guid .. (corpse and ':corpse' or ':' .. was.kind)
	-- (skinned, and the window with the skin in it opens: that is not its loot)
	if seen[key] or corpse and seen[guid .. ':skin'] then return end
	if count >= MANY then seen, count = {}, 0 end
	seen[key], count = true, count + 1
	local name = corpse and CORPSES or was.kind == 'skin' and SKINS or was.name
	local mine = Mine()
	local entry = mine[name]
	if type(entry) ~= 'table' or type(entry.n) ~= 'number' then
		entry = { kind = corpse and 'corpse' or was.kind, n = 0 }
		mine[name] = entry
	end
	entry.n = entry.n + 1
	for _, fn in ipairs(listeners) do ns.Try('the tally', fn, was, entry, name) end
end
function ns.OnTally(fn) listeners[#listeners + 1] = fn end

---------------------------------------------------------------------------
-- Today: since you logged in
---------------------------------------------------------------------------
-- { [name] = { kind =, n = }, ... } in PatchwerkForever_Thread_SparkleDB.today, so a /reload does not lose it; a login begins it anew.
local GROUPS = { { 'herb', 'herb', 'herbs' }, { 'ore', 'vein', 'veins' }, { 'loot', 'chest', 'chests' }, { 'quest', 'quest object', 'quest objects' },
	{ 'fish', 'fished up', 'fished up' },
	{ 'skin', 'skin', 'skins' }, { 'corpse', 'corpse', 'corpses' } }

local function Today()
	local db = PatchwerkForever_Thread_SparkleDB
	db.today = type(db.today) == 'table' and type(db.today.things) == 'table' and db.today or { things = {} }
	return db.today
end
ns.TallyToday = Today

ns.OnTally(function(_, entry, name)
	local things = Today().things
	local one = things[name] or { kind = entry.kind, n = 0 }
	one.n, things[name] = one.n + 1, one
end)
ns.On('PLAYER_ENTERING_WORLD', function(login)
	if login then PatchwerkForever_Thread_SparkleDB.today = nil end
end)

-- A table's entries, the most first: { { name =, kind =, n = }, ... }, and how many they are together.
local function Most(things, kind)
	local out, all = {}, 0
	for name, one in pairs(things) do
		if type(one) == 'table' and type(one.n) == 'number' and (not kind or one.kind == kind) then
			out[#out + 1] = { name = name, kind = one.kind, n = one.n, entry = one }
			all = all + one.n
		end
	end
	table.sort(out, function(a, b) return a.n > b.n or a.n == b.n and a.name < b.name end)
	return out, all
end

-- /sparkle today
function ns.TallySay()
	local things, any = Today().things, false
	for _, group in ipairs(GROUPS) do
		local list, all = Most(things, group[1])
		if all > 0 then
			if not any then ns.Print('Gathered since you logged in:') end
			any = true
			local names = {}
			for i = 1, math.min(5, #list) do names[i] = ('%s %d'):format(list[i].name, list[i].n) end
			if #list > 5 then names[6] = ('%d more'):format(#list - 5) end
			ns.Print(('  %d %s%s'):format(all, all == 1 and group[2] or group[3],
				(group[1] == 'skin' or group[1] == 'corpse') and '' or ': ' .. table.concat(names, ', ')))
		end
	end
	if not any then ns.Print(ns.Get('tally') and 'Nothing gathered since you logged in.' or 'Count What I Gather is disabled (Sparkle: Gathered).') end
	return any
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------
local KINDS = { herb = 'Herb', ore = 'Ore', loot = 'Chest', quest = 'Quest Object', fish = 'Fishing' }
local describe = {}           -- fn(item) -> more words for a line
function ns.TallyRows()
	local rows = {}
	for i, item in ipairs((Most(Mine()))) do
		local kind = KINDS[item.kind]
		local text = ('%s%s: %d'):format(item.name, kind and (' (%s)'):format(kind) or '', item.n)
		for _, fn in ipairs(describe) do text = text .. (fn(item) or '') end
		rows[i] = { text = text }
	end
	return rows
end

function ns.TallyClear()
	local db = PatchwerkForever_Thread_SparkleDB
	local mine = Mine()
	for name in pairs(mine) do mine[name] = nil end
	db.today = nil
	ns.Print('This character\'s tally is empty again.')
end
-- The button: asks first with the game's own yes-or-no box, where the client has one.
function ns.TallyClearAsk()
	local show, dialogs = rawget(_G, 'StaticPopup_Show'), rawget(_G, 'StaticPopupDialogs')
	if not next(Mine()) or not (type(show) == 'function' and type(dialogs) == 'table') then return ns.TallyClear() end
	dialogs.PATCHWERKFOREVER_SPARKLE_TALLY = dialogs.PATCHWERKFOREVER_SPARKLE_TALLY or {
		text = 'Empty this character\'s Sparkle tally? This cannot be undone.',
		button1 = rawget(_G, 'YES') or 'Yes', button2 = rawget(_G, 'NO') or 'No',
		OnAccept = function() ns.Try('the tally', ns.TallyClear) end,
		timeout = 0, whileDead = true, hideOnEscape = true,
	}
	show('PATCHWERKFOREVER_SPARKLE_TALLY')
end

---------------------------------------------------------------------------
-- By the hour
---------------------------------------------------------------------------
-- The time spent gathering: from each thing taken to the next, where that is not more than REST seconds (longer, and you
-- did something else).
local REST, LEAST = 300, 600  -- (and the least of it, in seconds, before a number by the hour means anything)
ns.OnTally(function(was)
	if was.kind ~= 'herb' and was.kind ~= 'ore' and was.kind ~= 'skin' then return end
	local today, now = Today(), GetTime()
	local gap = now - (today.last or now)
	if gap > 0 and gap <= REST then today.worked = (today.worked or 0) + gap end
	today.taken, today.last = (today.taken or 0) + 1, now
end)
local Say = ns.TallySay
function ns.TallySay()
	if not Say() then return false end
	local today = Today()
	if (today.worked or 0) >= LEAST then
		ns.Print(('  About %d herbs, veins and skins an hour, over %d minutes of gathering.'):format(
			math.floor(today.taken / today.worked * 3600 + 0.5), math.floor(today.worked / 60 + 0.5)))
	end
	return true
end

---------------------------------------------------------------------------
-- Skill gained
---------------------------------------------------------------------------
-- A profession's rank is looked at whenever the game says the skills have changed. (A jump of more than a few
-- is a glove or a potion, not learning.)
local LEAP = 3
local ranks = {}
local function Learned()
	for _, kind in ipairs({ 'herb', 'ore', 'skin' }) do
		local rank, name = ns.SkillOf(kind)
		local was = ranks[kind]
		if rank and was and rank > was and rank - was <= LEAP then
			local today = Today()
			today.skill = today.skill or {}
			local one = today.skill[kind] or { n = 0 }
			one.n, one.rank, one.name = one.n + rank - was, rank, name or ns.CRAFTS[kind][1]
			today.skill[kind] = one
		end
		ranks[kind] = rank or was
	end
end
pcall(ns.On, 'SKILL_LINES_CHANGED', function() ns.Try('the skill gained', Learned) end)
ns.On('PLAYER_ENTERING_WORLD', function() ns.Try('the skill gained', Learned) end)
local SayRate = ns.TallySay
function ns.TallySay()
	local any = SayRate()
	for _, kind in ipairs({ 'herb', 'ore', 'skin' }) do
		local one = type(Today().skill) == 'table' and Today().skill[kind]
		if one then ns.Print(('  %s +%d, now %d.'):format(one.name, one.n, one.rank)) end
	end
	return any
end

---------------------------------------------------------------------------
-- The first of its kind
---------------------------------------------------------------------------
ns.OnTally(function(was, entry, name)
	if entry.n ~= 1 or not ns.Get('tallyFirst') or not KINDS[entry.kind] or entry.kind == 'quest' or entry.kind == 'fish' then return end
	was.first = true                                  -- (a larger burst: Moments.lua)
	ns.Print(('%s: the first in your tally.'):format(name))
end)

---------------------------------------------------------------------------
-- Where you found them
---------------------------------------------------------------------------
-- entry.zones = { [zone] = n }, for herbs, ore and chests.
ns.OnTally(function(_, entry)
	if not KINDS[entry.kind] or entry.kind == 'quest' then return end
	local ok, zone = pcall(rawget(_G, 'GetRealZoneText') or error)
	if not (ok and Plain(zone) and type(zone) == 'string' and zone ~= '') then return end
	entry.zones = type(entry.zones) == 'table' and entry.zones or {}
	entry.zones[zone] = (tonumber(entry.zones[zone]) or 0) + 1
end)
describe[#describe + 1] = function(item)
	local best, most, zones = nil, 0, 0
	for zone, n in pairs(type(item.entry.zones) == 'table' and item.entry.zones or {}) do
		zones = zones + 1
		if n > most or n == most and zone < (best or zone) then best, most = zone, n end
	end
	if not best then return nil end
	return zones == 1 and (', in ' .. best) or (', most in %s (%d)'):format(best, most)
end

---------------------------------------------------------------------------
-- Kept small, and kept right
---------------------------------------------------------------------------
-- At login: what is not a tally goes, and of more than NAMES entries the smallest.
local NAMES = 300
local function Tidy()
	local db = PatchwerkForever_Thread_SparkleDB
	for who, things in pairs(type(db.tally) == 'table' and db.tally or {}) do
		if type(things) ~= 'table' then
			db.tally[who] = nil
		else
			for name, one in pairs(things) do
				if type(name) ~= 'string' or type(one) ~= 'table' or type(one.n) ~= 'number' or one.n < 1 then things[name] = nil end
			end
			local list = Most(things)
			for i = NAMES + 1, #list do things[list[i].name] = nil end
			if not next(things) then db.tally[who] = nil end
		end
	end
end
ns.On('PLAYER_LOGIN', function() ns.Try('the tally', Tidy) end)

---------------------------------------------------------------------------
-- What you fished up
---------------------------------------------------------------------------
-- Fish.lua tells of each thing the line brought in. (Not celebrated as a first: a boot is a boot.)
-- (a cast of the line, and one that brought something)
function ns.TallyCast(caught)
	if not ns.Get('tally') then return end
	local today = Today()
	local key = caught and 'catches' or 'casts'
	today[key] = (tonumber(today[key]) or 0) + 1
end
local SaySkill = ns.TallySay
function ns.TallySay()
	local any, today = SaySkill(), Today()
	local casts = tonumber(today.casts) or 0
	if casts > 0 then ns.Print(('  %d %s, %d with a catch.'):format(casts, casts == 1 and 'cast' or 'casts', tonumber(today.catches) or 0)) end
	return any
end

function ns.TallyFish(name, n)
	if not ns.Get('tally') or type(name) ~= 'string' or name == '' then return end
	local mine, things = Mine(), Today().things
	for _, where in ipairs({ mine, things }) do
		local one = type(where[name]) == 'table' and where[name] or { kind = 'fish', n = 0 }
		one.n, where[name] = (tonumber(one.n) or 0) + n, one
	end
	local entry = mine[name]
	local ok, zone = pcall(rawget(_G, 'GetRealZoneText') or error)
	if ok and Plain(zone) and type(zone) == 'string' and zone ~= '' then
		entry.zones = type(entry.zones) == 'table' and entry.zones or {}
		entry.zones[zone] = (tonumber(entry.zones[zone]) or 0) + n
	end
end
