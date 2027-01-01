-- Routes (Thread): the quests of one zone.
--
-- Everything QuestieDB knows of a zone's quests, sorted by whether you can do them now, and the
-- chains among them. This is the first part of the zone quest route (ZONE-ROUTE-BLUEPRINT.md): no
-- route is made of it yet. /thread zone says what it finds.
--
-- A quest belongs to a zone when the zone it is filed under is that zone, or it is given, done or
-- handed in there (an item to collect: when half or more of what drops it is there). Quests of
-- another race, class or side, and ones that can no longer be taken, are left out altogether.
--
--     ns.ZoneList.Build(uiMap)   { map, name, level, entries = { [quest] = entry },
--                                  groups = { [group] = { entry, ... } }, chains = { { entry, ... } } }
--     an entry                   { id, name, level, need, xp, group, why = words, away = true,
--                                  hard = 'group', 'raid', 'elite' or 'dungeon' }
--
-- Groups: 'carried' (in your log), 'now', 'later' (once a quest in this list before it is done),
-- 'high' and 'low' (above and below your level range), 'hard' (group, raid, elite, dungeon),
-- 'locked' (why says what it waits for), 'repeat' (repeatable) and 'done'.
local ADDON, ns = ...
if not ns.linked then return end

local ABOVE = 3               -- levels above yours a quest may be and still be in your range
local DROPPERS = 25           -- creatures and objects looked at for one item, at most
local SHOWN = 30              -- quests listed by /thread zone <group>
local CHAINS = 8              -- chains said by /thread zone
local ZONE_MAP = 3            -- the game's map type of a zone

-- QuestieDB's quest sorts for holidays and world events (zoneOrSort below zero)
local EVENT = {
	[-21] = true, [-22] = true, [-41] = true, [-364] = true, [-365] = true, [-366] = true, [-368] = true,
	[-369] = true, [-370] = true, [-374] = true, [-375] = true, [-376] = true, [-378] = true, [-402] = true,
	[-404] = true, [-641] = true, [-644] = true,
}
local BATTLEGROUND = { [2597] = true, [3277] = true, [3358] = true }  -- the battlegrounds' areas
local BATTLEGROUNDS = -25                                             -- and QuestieDB's sort for them

local Z = {}
ns.ZoneList = Z

local function QuestDB()
	local db = ns.Base.QuestDB
	if db and db:Ready() then return db end
	return nil
end

local function List(value) return type(value) == 'table' and value or {} end

-- Whether one (a race or a class as its bit) is among those a mask names. Counted, not asked of bit.band,
-- which looks at 32 bits only: the Skyborne's are the 33rd and the 34th.
local function Has(mask, one)
	return math.floor(mask / one) % 2 == 1
end

---------------------------------------------------------------------------
-- Where things stand, by map
---------------------------------------------------------------------------
-- What one reading keeps: maps of each NPC and object looked at, and the dungeons.
local function Reader(db)
	local get = db.Get
	local reader = {}
	local kept = { Npc = {}, Object = {} }

	-- The maps an NPC or object stands on: { maps = { [uiMap] = true }, found, inside }.
	function reader.Stands(kind, id)
		local known = kept[kind][id]
		if known then return known end
		local out = { maps = {} }
		local function Area(area, x)
			if type(x) ~= 'number' then return end
			if x < 0 then out.inside = true return end          -- (-1, -1: inside an instance)
			local map = db.MapOfArea(area)
			if map then out.maps[map] = true; out.found = true end
		end
		for area, points in pairs(List(get(kind, id, 'spawns'))) do
			for _, point in ipairs(List(points)) do Area(area, point[1]) end
		end
		if not out.found then
			for area, paths in pairs(List(get(kind, id, 'waypoints'))) do
				for _, path in ipairs(List(paths)) do
					local first = List(path)[1]
					if first then Area(area, first[1]) end
				end
			end
		end
		kept[kind][id] = out
		return out
	end

	-- What gives an item: a list of { kind, id }.
	function reader.Sources(item)
		local out = {}
		for _, kind in ipairs({ { 'Npc', 'npcDrops' }, { 'Object', 'objectDrops' } }) do
			for _, id in ipairs(List(get('Item', item, kind[2]))) do
				if #out >= DROPPERS then return out end
				out[#out + 1] = { kind[1], id }
			end
		end
		return out
	end

	local dungeons
	-- The dungeon a quest is filed under: its entry ({ name, other areas, zone, entrances }), or nil.
	function reader.Dungeon(area)
		if not dungeons then
			dungeons = {}
			local support = db.Support('ZoneDB')
			local all = List(support and support.private and support.private.dungeons)
			for id, entry in pairs(all) do
				if type(entry) == 'table' then
					dungeons[id] = entry
					for _, other in ipairs(List(entry[2])) do dungeons[other] = entry end
				end
			end
			for id, other in pairs(all) do
				if type(other) == 'number' then dungeons[id] = all[other] end
			end
		end
		return dungeons[area]
	end

	return reader
end

-- Whether a list of NPCs and objects stands on a map: here, and somewhere else.
local function Among(reader, kind, ids, map)
	local here, away = false, false
	for _, id in ipairs(List(ids)) do
		local stands = reader.Stands(kind, id)
		if stands.maps[map] then here = true elseif stands.found then away = true end
	end
	return here, away
end

-- Whether a quest belongs to a map; and whether some of it is done or handed in elsewhere.
local function Belongs(db, reader, id, map)
	local get = db.Get
	local area = get('Quest', id, 'zoneOrSort')
	local dungeon = type(area) == 'number' and area > 0 and reader.Dungeon(area) or nil
	if dungeon then
		for _, entrance in ipairs(List(dungeon[4])) do
			if db.MapOfArea(entrance[1]) == map then return true, false, dungeon end
		end
		return false
	end
	local belongs = type(area) == 'number' and area > 0 and db.MapOfArea(area) == map or false
	local away = false
	for _, field in ipairs({ 'startedBy', 'finishedBy' }) do
		local by = List(get('Quest', id, field))
		local a, x = Among(reader, 'Npc', by[1], map)
		local b, y = Among(reader, 'Object', by[2], map)
		if a or b then belongs = true elseif field == 'finishedBy' and (x or y) then away = true end
	end
	local objectives = List(get('Quest', id, 'objectives'))
	for slot, kind in ipairs({ 'Npc', 'Object' }) do
		for _, o in ipairs(List(objectives[slot])) do
			local here, there = Among(reader, kind, { o[1] }, map)
			if here then belongs = true elseif there then away = true end
		end
	end
	for _, o in ipairs(List(objectives[3])) do
		local here, all = 0, 0
		for _, source in ipairs(reader.Sources(o[1])) do
			local stands = reader.Stands(source[1], source[2])
			if stands.found then
				all = all + 1
				if stands.maps[map] then here = here + 1 end
			end
		end
		if here > 0 and here * 2 >= all then belongs = true elseif all > 0 and here == 0 then away = true end
	end
	for area in pairs(List(List(get('Quest', id, 'triggerEnd'))[2])) do
		if db.MapOfArea(area) == map then belongs = true else away = true end
	end
	return belongs, away
end

---------------------------------------------------------------------------
-- What a quest is to you
---------------------------------------------------------------------------
-- Whether your character could ever take a quest: race, class, side, and a giver that is somewhere.
local function Yours(db, id, race, class)
	local get = db.Get
	local races = get('Quest', id, 'requiredRaces')
	if type(races) == 'number' and races > 0 and race and not Has(races, race) then return false end
	local classes = get('Quest', id, 'requiredClasses')
	if type(classes) == 'number' and classes > 0 and class and not Has(classes, class) then return false end
	return true
end

-- An item you can come by: dropped, held in something, sold, or in your bags already. (A voucher
-- that came with a bought copy of the game is none of these.)
local function Findable(db, item)
	for _, field in ipairs({ 'npcDrops', 'objectDrops', 'itemDrops', 'vendors' }) do
		if List(db.Get('Item', item, field))[1] then return true end
	end
	local count = (C_Item and C_Item.GetItemCount) or GetItemCount
	if type(count) ~= 'function' then return false end
	local ok, held = pcall(count, item)
	return ok and type(held) == 'number' and held > 0
end

local function Obtainable(db, reader, id)
	local by = List(db.Get('Quest', id, 'startedBy'))
	for _, item in ipairs(List(by[3])) do
		if Findable(db, item) then return true end
	end
	for _, npc in ipairs(List(by[1])) do
		local stands = reader.Stands('Npc', npc)
		if (stands.found or stands.inside) and db.Friendly(npc) then return true end
	end
	for _, object in ipairs(List(by[2])) do
		local stands = reader.Stands('Object', object)
		if stands.found or stands.inside then return true end
	end
	return false
end

-- 'pvp', 'raid', 'group', 'dungeon', 'elite' or nil.
local function Hardness(db, reader, id, dungeon)
	local get = db.Get
	local area = get('Quest', id, 'zoneOrSort')
	if area == BATTLEGROUNDS or BATTLEGROUND[area] then return 'pvp' end
	local tag
	local info = C_QuestLog and C_QuestLog.GetQuestTagInfo
	if type(info) == 'function' then
		local ok, value = pcall(info, id)
		tag = ok and type(value) == 'table' and value.tagID or nil
	end
	local flags = get('Quest', id, 'questFlags')
	if tag == 62 or (type(flags) == 'number' and bit and bit.band and bit.band(flags, 64) ~= 0) then return 'raid' end
	if dungeon or tag == 81 then return 'dungeon' end
	if tag == 1 then return 'group' end
	-- a creature to kill, or every creature that drops an item, is an elite or a boss
	local function Elite(npc)
		local rank = get('Npc', npc, 'rank')
		return rank == 1 or rank == 2 or rank == 3
	end
	local objectives = List(get('Quest', id, 'objectives'))
	for _, o in ipairs(List(objectives[1])) do
		if Elite(o[1]) then return 'elite' end
	end
	for _, o in ipairs(List(objectives[3])) do
		local any, all = false, true
		for _, source in ipairs(reader.Sources(o[1])) do
			any = true
			if not (source[1] == 'Npc' and Elite(source[2])) then all = false break end
		end
		if any and all then return 'elite' end
	end
	return nil
end

local function Name(db, id)
	return tostring(db.Get('Quest', id, 'name') or ('quest ' .. id))
end

-- The quests before a quest that are not done: a list of ids, and whether any one of them will do.
-- Nil when nothing is waited for.
local function Waits(db, id)
	local get = db.Get
	local missing = {}
	for _, q in ipairs(List(get('Quest', id, 'preQuestGroup'))) do
		q = math.abs(q)
		if not db.Done(q) then missing[#missing + 1] = q end
	end
	if #missing > 0 then return missing, false end
	local single = List(get('Quest', id, 'preQuestSingle'))
	for _, q in ipairs(single) do
		if db.Done(q) then return nil end
	end
	if #single > 0 then return single, true end
	local parent = get('Quest', id, 'parentQuest')
	if type(parent) == 'number' and parent > 0 and not db.InLog(parent) then return { parent }, false end
	return nil
end

-- Whether a quest can never be taken again by you (another took its place).
local function Gone(db, id)
	local get = db.Get
	for _, other in ipairs(List(get('Quest', id, 'exclusiveTo'))) do
		if db.Done(other) or db.InLog(other) then return true end
	end
	for _, field in ipairs({ 'nextQuestInChain', 'breadcrumbForQuestId' }) do
		local other = get('Quest', id, field)
		if type(other) == 'number' and other > 0 and (db.Done(other) or db.InLog(other)) then return true end
	end
	local ends = get('Quest', id, 'availableUntilCompleted')
	return type(ends) == 'number' and ends > 0 and db.Done(ends) or false
end

-- The group of an entry, before the chains are looked at. Nil: not to be listed.
local function Sort(db, id, entry, level, doable, above, grey)
	local get = db.Get
	if db.Done(id) then return 'done' end
	if db.InLog(id) then return 'carried' end
	if Gone(db, id) then return nil end
	local most = get('Quest', id, 'requiredMaxLevel')
	if type(most) == 'number' and most > 0 and most < level then return nil end
	-- a holiday or world event quest is listed only when Questie says it can be taken now
	if EVENT[get('Quest', id, 'zoneOrSort') or 0] then
		local ok, yes = false, false
		if doable then ok, yes = pcall(doable, id) end
		if not (ok and yes) then return nil end
	end
	-- (a spell below zero: only for one who does not know it)
	local spell = get('Quest', id, 'requiredSpell')
	if type(spell) == 'number' and spell < 0 and IsSpellKnown and IsSpellKnown(-spell) then return nil end
	local special = get('Quest', id, 'specialFlags')
	if type(special) == 'number' and special % 2 == 1 then return 'repeat' end
	if entry.hard then return 'hard' end
	local green = (GetQuestGreenRange and GetQuestGreenRange()) or 8
	if not grey and entry.level < level - green then return 'low' end
	if entry.need > level or entry.level > level + above then return 'high' end
	local can
	if doable then
		local ok, yes = pcall(doable, id)
		can = ok and yes and true or false
		if can then return 'now' end
	end
	if not doable then
		if get('Quest', id, 'requiredSkill') then entry.why = 'needs a profession skill' return 'locked' end
		if get('Quest', id, 'requiredMinRep') or get('Quest', id, 'requiredMaxRep') then entry.why = 'needs a reputation' return 'locked' end
		if type(spell) == 'number' and spell > 0 then entry.why = 'needs a spell or skill' return 'locked' end
	end
	local starts = get('Quest', id, 'availableStartingWith')
	if type(starts) == 'number' and starts > 0 and not (db.Done(starts) or db.InLog(starts)) then
		entry.waits, entry.any = { starts }, false
		return 'locked'
	end
	entry.waits, entry.any = Waits(db, id)
	if entry.waits then return 'locked' end
	if can == false then entry.why = 'Questie has it as not available' return 'locked' end
	return 'now'
end

-- A locked quest whose quests before it are all in this list and to be done is for later.
local function Unlock(db, entries)
	local REACHABLE = { now = true, carried = true, later = true }
	local changed = true
	while changed do
		changed = false
		for _, entry in pairs(entries) do
			if entry.group == 'locked' and entry.waits then
				local ready = not entry.any
				for _, q in ipairs(entry.waits) do
					local before = entries[q]
					local can = before and REACHABLE[before.group] or false
					if entry.any then
						ready = ready or can
					else
						ready = ready and (can or db.Done(q))
					end
				end
				if ready then entry.group, changed = 'later', true end
			end
		end
	end
	for _, entry in pairs(entries) do
		if entry.group == 'locked' and entry.waits then
			local first = entry.waits[1]
			local before = entries[first]
			local where = not before and ' (not of this zone)'
				or before.group == 'hard' and (' (%s)'):format(before.hard)
				or before.group == 'high' and ' (above your range)'
				or ''
			entry.why = ('after %s%s'):format(Name(db, first), where)
		end
	end
end

-- The same quest offered by several (one name, and taking one rules out the others) is listed once:
-- the one listed says how many there are (choices), the others which one stands for them (twin).
local RANK = { done = 1, carried = 2, now = 3, later = 4, hard = 5, high = 6, locked = 7, low = 8, ['repeat'] = 9 }
local function Merge(db, entries)
	local named = {}
	for _, entry in pairs(entries) do
		named[entry.name] = named[entry.name] or {}
		table.insert(named[entry.name], entry)
	end
	for _, same in pairs(named) do
		table.sort(same, function(a, b)
			if RANK[a.group] ~= RANK[b.group] then return RANK[a.group] < RANK[b.group] end
			if (not a.away) ~= (not b.away) then return not a.away end
			return a.id < b.id
		end)
		for i, first in ipairs(same) do
			if not first.twin then
				local others = {}
				for _, other in ipairs(List(db.Get('Quest', first.id, 'exclusiveTo'))) do others[other] = true end
				for j = i + 1, #same do
					local entry = same[j]
					if not entry.twin and others[entry.id] and entry.hard == first.hard then
						entry.twin = first.id
						first.choices = (first.choices or 1) + 1
					end
				end
			end
		end
	end
end

-- The chains: quests of the list joined by one leading to another, each chain in the order done.
local function Chains(db, entries)
	local before, joined = {}, {}
	local function Link(first, second)
		first = entries[first] and entries[first].twin or first
		second = entries[second] and entries[second].twin or second
		if first == second or not (entries[first] and entries[second]) then return end
		before[second] = before[second] or {}
		before[second][first] = true
		joined[first] = joined[first] or {}
		joined[second] = joined[second] or {}
		joined[first][second], joined[second][first] = true, true
	end
	for id in pairs(entries) do
		for _, field in ipairs({ 'preQuestSingle', 'preQuestGroup' }) do
			for _, q in ipairs(List(db.Get('Quest', id, field))) do Link(math.abs(q), id) end
		end
		local follows = db.Get('Quest', id, 'nextQuestInChain')
		if type(follows) == 'number' then Link(id, follows) end
	end
	local depths = {}
	local function Depth(id, seen)
		if depths[id] then return depths[id] end
		if seen[id] then return 0 end                       -- (a loop in the data)
		seen[id] = true
		local deepest = 0
		for q in pairs(before[id] or {}) do deepest = math.max(deepest, Depth(q, seen) + 1) end
		seen[id] = nil
		depths[id] = deepest
		return deepest
	end
	local chains, taken = {}, {}
	for id in pairs(joined) do
		if not taken[id] then
			local chain, queue = {}, { id }
			taken[id] = true
			while #queue > 0 do
				local q = table.remove(queue)
				chain[#chain + 1] = entries[q]
				for other in pairs(joined[q]) do
					if not taken[other] then taken[other] = true; queue[#queue + 1] = other end
				end
			end
			for _, entry in ipairs(chain) do entry.depth = Depth(entry.id, {}) end
			table.sort(chain, function(a, b)
				if a.depth ~= b.depth then return a.depth < b.depth end
				return a.id < b.id
			end)
			chains[#chains + 1] = chain
		end
	end
	return chains
end

---------------------------------------------------------------------------
-- The list
---------------------------------------------------------------------------
local function MapName(map)
	local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
	return info and info.name or ('map ' .. tostring(map))
end

-- opts: above = how many levels above yours are in range (3), grey = take grey quests as in range.
function Z.Build(map, opts)
	opts = opts or {}
	local db = QuestDB()
	if not (db and db.MapOfArea and map) then return nil end
	local reader = Reader(db)
	local level = UnitLevel and UnitLevel('player') or 1
	local race, class = db.Me()
	local doable = db.Doable()
	local support = db.Support('QuestXP')
	local xp = List(support and support.db)
	local entries = {}
	for _, id in ipairs(db.AllIds()) do
		if Yours(db, id, race, class) then
			local belongs, away, dungeon = Belongs(db, reader, id, map)
			if belongs and (db.Done(id) or db.InLog(id) or Obtainable(db, reader, id)) then
				local own = db.Get('Quest', id, 'questLevel')
				local entry = {
					id = id, name = Name(db, id), away = away or nil,
					level = (type(own) == 'number' and own > 0) and own or level,
					need = db.Get('Quest', id, 'requiredLevel') or 0,
					xp = List(xp[id])[2],
					hard = Hardness(db, reader, id, dungeon),
				}
				entry.group = Sort(db, id, entry, level, doable, opts.above or ABOVE, opts.grey)
				if entry.group then entries[id] = entry end
			end
		end
	end
	Unlock(db, entries)
	Merge(db, entries)
	local groups = {}
	for _, group in ipairs({ 'carried', 'now', 'later', 'high', 'low', 'hard', 'locked', 'repeat', 'done' }) do
		groups[group] = {}
	end
	for _, entry in pairs(entries) do
		local into = groups[entry.group]
		if not entry.twin then into[#into + 1] = entry end
	end
	for _, into in pairs(groups) do
		table.sort(into, function(a, b)
			if a.level ~= b.level then return a.level < b.level end
			return a.id < b.id
		end)
	end
	return { map = map, name = MapName(map), level = level, entries = entries, groups = groups, chains = Chains(db, entries) }
end

---------------------------------------------------------------------------
-- Which zone
---------------------------------------------------------------------------
-- The zone you are in (a cave or a town's own map counts as the zone around it).
function Z.Here()
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit('player')
	local at = map
	for _ = 1, 4 do
		local info = at and C_Map.GetMapInfo and C_Map.GetMapInfo(at)
		if not info then break end
		if info.mapType == ZONE_MAP then return at end
		at = info.parentMapID
	end
	return map
end

local function Plain(text)
	return (text:lower():gsub('^the ', ''):gsub('[^%a%d]', ''))
end

-- A zone by its name, or the start of it: its map, or nil.
function Z.Find(text)
	local db = QuestDB()
	if not (db and db.Maps) then return nil end
	local want = Plain(text or '')
	if want == '' then return nil end
	local maps = {}
	for map in pairs(db.Maps()) do maps[#maps + 1] = map end
	table.sort(maps)
	local start
	for _, map in ipairs(maps) do
		local name = Plain(MapName(map))
		if name == want then return map end
		if not start and name:sub(1, #want) == want then start = map end
	end
	return start
end

---------------------------------------------------------------------------
-- /thread zone
---------------------------------------------------------------------------
local WORDS = {
	carried = 'in your log', now = 'to take now', later = 'later in a chain', high = 'above your range',
	low = 'below your range', hard = 'group, elite or dungeon', locked = 'locked', ['repeat'] = 'repeatable', done = 'done',
}
Z.WORDS = WORDS
local ORDER = { 'now', 'carried', 'later', 'high', 'hard', 'locked', 'low', 'repeat', 'done' }

local function Line(entry)
	local line = ('[%d] %s (#%d)'):format(entry.level, entry.name, entry.id)
	if entry.xp then line = line .. (' %d XP'):format(entry.xp) end
	if entry.hard then line = line .. ', ' .. entry.hard end
	if entry.choices then line = line .. (', any 1 of %d'):format(entry.choices) end
	if entry.away then line = line .. ', leads elsewhere' end
	if entry.group == 'locked' and entry.why then line = line .. ', ' .. entry.why end
	return line
end

local function Summary(list)
	local parts = {}
	for _, group in ipairs(ORDER) do
		local count = #list.groups[group]
		if count > 0 then parts[#parts + 1] = ('%d %s'):format(count, WORDS[group]) end
	end
	if #parts == 0 then
		ns.Print(('%s: no quests found for you.'):format(list.name))
		return
	end
	ns.Print(('%s, at level %d: %s.'):format(list.name, list.level, table.concat(parts, ', ')))
	local xp = 0
	for _, group in ipairs({ 'now', 'carried', 'later' }) do
		for _, entry in ipairs(list.groups[group]) do xp = xp + (entry.xp or 0) end
	end
	if xp > 0 then ns.Print(('  quest XP in the quests to take, carried and later: %d'):format(xp)) end
	-- the chains with the most still to do
	local open = {}
	for _, chain in ipairs(list.chains) do
		local names, count = {}, 0
		for _, entry in ipairs(chain) do
			if entry.group == 'now' or entry.group == 'carried' or entry.group == 'later' then
				count = count + 1
				names[#names + 1] = ('%s (%d)'):format(entry.name, entry.level)
			end
		end
		if count > 1 then open[#open + 1] = { count = count, text = table.concat(names, ' > '), first = chain[1].id } end
	end
	table.sort(open, function(a, b)
		if a.count ~= b.count then return a.count > b.count end
		return a.first < b.first
	end)
	for i = 1, math.min(#open, CHAINS) do ns.Print('  chain: ' .. open[i].text) end
	if #open > CHAINS then ns.Print(('  and %d more chains'):format(#open - CHAINS)) end
	ns.Print('  /thread zone now, carried, later, high, low, hard, locked or done lists them.')
end

-- /thread zone [zone name] opens the window; /thread zone text [zone name] says the summary,
-- /thread zone <group> [zone name] the quests of one group; /thread zone start [zone name] and
-- /thread zone stop the zone route (ZoneRoute.lua).
function ns.ZoneSay(rest)
	rest = (rest or ''):lower():gsub('^%s+', ''):gsub('%s+$', '')
	if not QuestDB() then
		ns.Print('QuestieDB is not installed or Use QuestieDB is off: a zone\'s quests cannot be listed.')
		return
	end
	if not QuestDB().MapOfArea then
		ns.Print('Zone quest lists need a newer Patchwerk Forever. Update Patchwerk Forever.')
		return
	end
	local word, others = rest:match('^(%S*)%s*(.-)$')
	if word == 'stop' and ns.ZoneRoute then ns.ZoneRoute.Stop() return end
	if word == 'start' and ns.ZoneRoute then
		local map
		if others == '' then map = Z.Here() else map = Z.Find(others) end
		if not map then ns.Print(('No zone called "%s".'):format(others)) return end
		ns.ZoneRoute.Start(map)
		return
	end
	local group = WORDS[word] and word or nil
	local said = group ~= nil or word == 'text'
	local name = rest
	if said then name = others end
	local map
	if name == '' then
		map = Z.Here()
		if not map then ns.Print('Your zone is not known here. Try /thread zone <zone name>.') return end
	else
		map = Z.Find(name)
		if not map then ns.Print(('No zone called "%s".'):format(name)) return end
	end
	if not said and ns.ZoneOpen then
		ns.ZoneOpen(map)
		return
	end
	local list = Z.Build(map, ns.ZoneOptions and ns.ZoneOptions() or nil)
	if not list then return end
	if not group then Summary(list) return end
	local quests = list.groups[group]
	ns.Print(('%s, %s: %d'):format(list.name, WORDS[group], #quests))
	for i = 1, math.min(#quests, SHOWN) do ns.Print('  ' .. Line(quests[i])) end
	if #quests > SHOWN then ns.Print(('  and %d more'):format(#quests - SHOWN)) end
end
