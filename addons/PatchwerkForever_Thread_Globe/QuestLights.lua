-- Globe (Thread): the night side lit by its quests.
--
-- With Quest Lights At Night (on as it comes) and QuestieDB installed, the lamplight on the night side is
-- not the towns' but the quests': every place with quests still to be had by you has a glow, wider the more
-- there are, bright where you can take them now and faint where they are for later (above your level, or
-- after a quest you have not done). Its colour is the kind of quest:
--
--     quest   an ordinary quest: lamplight gold
--     group   a group quest, a dungeon's or a raid's: blue
--     pvp     a PvP quest: red
--     own     a quest of your class or of a profession: teal
--
-- Left out: quests you have done or have in your log, quests far below you (grey), quests of the other
-- side, of another race or class, and repeatable ones and the holidays' (they would be lit for ever).
--
-- A quest is where its givers stand (QuestieDB says where; one inside a dungeon has no place in the world
-- and no light). Quests of one kind that start near each other make one light, at the middle of them. Every
-- quest QuestieDB knows is read for this, a few hundred a frame while the globe is open, so nothing stalls;
-- it is read again when a quest is taken, handed in or dropped, or you gain a level. Until the first
-- reading is done, and without QuestieDB, the cities and towns are lit instead (Sky.lua draws both).
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks
local db = ns.Base and ns.Base.QuestDB
local Guides = ns.Base and ns.Base.Guides

local floor, sqrt, min = math.floor, math.sqrt, math.min

local SLICE = 120                     -- quests read in one frame
local CELL = 350                      -- yards: quests of a kind that start in one square this wide are one light
local LATER = 0.35                    -- how much a quest for later counts toward a light's brightness (one for now: 1)
local BRIGHT = 5                      -- a light with this many quests to take now is as bright as it gets
local PER_GIVER, PER_QUEST = 3, 6     -- places counted for one giver, and for one quest, at most
local MOST = 260                      -- lights kept at most: the brightest
local TAG_PVP = { [41] = true }
local TAG_GROUP = { [1] = true, [62] = true, [81] = true, [85] = true, [88] = true, [89] = true }
local FLAG_RAID, FLAG_AGAIN = 64, 4096 + 32768 + 65536         -- (a raid's; daily, weekly, monthly)
local SORT_PVP = { [-25] = true, [2597] = true, [3277] = true, [3358] = true }     -- (battlegrounds, and the three themselves)
local SORT_OWN = {                    -- a class's quests, and a profession's
	[-61] = true, [-81] = true, [-82] = true, [-141] = true, [-161] = true, [-162] = true, [-261] = true,
	[-262] = true, [-263] = true, [-372] = true, [-395] = true,
	[-24] = true, [-101] = true, [-121] = true, [-181] = true, [-182] = true, [-201] = true, [-264] = true,
	[-304] = true, [-324] = true, [-371] = true, [-373] = true, [-377] = true,
}
local SORT_HOLIDAY = {                -- holidays and other things of a season: not lit
	[-21] = true, [-22] = true, [-41] = true, [-284] = true, [-364] = true, [-365] = true, [-366] = true,
	[-368] = true, [-369] = true, [-370] = true, [-374] = true, [-375] = true, [-376] = true, [-378] = true,
	[-379] = true, [-402] = true, [-404] = true, [-1000] = true,
}

local lights                          -- the lights as last read: { p, kind, count, yards, least, bright }
local stale = true                    -- they are to be read again
local scan                            -- a reading under way: { ids, at, me, cells }

local asked = false                   -- the quests left in each zone are wanted (ns.QuestsLeft), lights or not
local after                           -- which quests come after which: { [id] = { ids } }, read once
local every, tally                    -- all that are left for you, and how many of each zone's are done (ns.QuestsOf)
local left, leftInto, leftIn          -- those, as last read: by zone, { now, later }; by the dungeon they are done in; and by the smaller place they start in
local zoneOf = setmetatable({}, { __mode = 'k' })     -- the zone each spot lies in (false: none), kept: many quests share one

local function Can()
	return type(db) == 'table' and type(db.Ready) == 'function' and db:Ready()
		and type(db.Get) == 'function' and type(db.NpcSpots) == 'function' and Guides ~= nil
end
local function Ready() return ns.Get('globeQuestLights') and Can() end

local function Band(a, b)
	local band = bit and bit.band
	if not (band and type(a) == 'number' and type(b) == 'number') then return nil end
	return band(a, b)
end

local function Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
	return nil
end

local function Done(id)
	return Ask(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or rawget(_G, 'IsQuestFlaggedCompleted'), id) and true or false
end

local function InLog(id)
	local index = Ask(C_QuestLog and C_QuestLog.GetLogIndexForQuestID, id)
	return type(index) == 'number' and index > 0
end

-- Who you are, as the quests are asked about you.
local function Me()
	local lib = ns.QuestieLib()
	local raceID, classID
	if UnitRace then raceID = select(3, UnitRace('player')) end
	if UnitClass then classID = select(3, UnitClass('player')) end
	local masks = type(lib) == 'table' and type(lib.Enum) == 'table' and lib.Enum.raceMaskById
	return {
		level = ns.MyLevel() or 1,            -- (UnitLevel is a moment behind as you gain one)
		green = GetQuestGreenRange and GetQuestGreenRange() or 8,
		race = type(masks) == 'table' and type(raceID) == 'number' and masks[raceID] or nil,
		class = type(classID) == 'number' and 2 ^ (classID - 1) or nil,
		side = UnitFactionGroup and UnitFactionGroup('player') or nil,
	}
end

-- What a quest asks of you besides your level, where you have not got it: 'a trade' you have not learned, or in words what you
-- need; nil with nothing wanting.
local TRADES = { [129] = 'First Aid', [164] = 'Blacksmithing', [165] = 'Leatherworking', [171] = 'Alchemy', [182] = 'Herbalism', [185] = 'Cooking', [186] = 'Mining', [197] = 'Tailoring', [202] = 'Engineering', [333] = 'Enchanting', [356] = 'Fishing', [393] = 'Skinning' }
local NO_TRADE = 'a trade'
local function Standing(faction)
	local data = Ask((rawget(_G, 'C_Reputation') or {}).GetFactionDataByID, faction)
	return type(data) == 'table' and ns.NumberOf(data.currentStanding) or 0, type(data) == 'table' and ns.TextOf(data.name) or nil
end
function ns.FactionName(faction) return (select(2, Standing(faction))) end
function ns.QuestAsks(id)
	local skill = db.Get('Quest', id, 'requiredSkill')
	if type(skill) == 'table' and TRADES[skill[1]] then
		local mine = ns.MySkill and ns.MySkill(skill[1])
		if not mine then return NO_TRADE end
		if mine < (skill[2] or 1) then return ('from %s %d'):format(TRADES[skill[1]], skill[2]) end
	end
	local least, most = db.Get('Quest', id, 'requiredMinRep'), db.Get('Quest', id, 'requiredMaxRep')
	if type(least) == 'table' and least[1] then
		local have, name = Standing(least[1])
		if have < (least[2] or 0) then return name and 'for friends of ' .. name or 'for better friends' end
	end
	if type(most) == 'table' and most[1] and Standing(most[1]) >= (most[2] or math.huge) then return 'not with your standing' end
end

-- Whether a quest is one of yours to do, once: of your race and class, no daily one and none of a holiday's.
local function Yours(id, me)
	local races = db.Get('Quest', id, 'requiredRaces')
	if type(races) == 'number' and races > 0 and me.race and not ns.Fits(races, me.race) then return false end
	local classes = db.Get('Quest', id, 'requiredClasses')
	if type(classes) == 'number' and classes > 0 and me.class and not ns.Fits(classes, me.class) then return false end
	if (Band(db.Get('Quest', id, 'specialFlags'), 1) or 0) ~= 0 then return false end
	if (Band(db.Get('Quest', id, 'questFlags'), FLAG_AGAIN) or 0) ~= 0 then return false end
	return not SORT_HOLIDAY[db.Get('Quest', id, 'zoneOrSort') or 0] and ns.QuestAsks(id) ~= NO_TRADE
end

-- Whether one of those is left for you, and how much it counts: 1 to take now, LATER for later, nil not at all.
local function Left(id, me)
	if Done(id) or InLog(id) then return nil end
	local level = db.Get('Quest', id, 'questLevel')
	if type(level) == 'number' and level > 0 and level < me.level - me.green then return nil end
	local most = db.Get('Quest', id, 'requiredMaxLevel')
	if type(most) == 'number' and most > 0 and most < me.level then return nil end
	for _, other in ipairs(db.Get('Quest', id, 'exclusiveTo') or {}) do
		if Done(other) or InLog(other) then return nil end
	end
	local need = db.Get('Quest', id, 'requiredLevel')
	if type(need) == 'number' and need > me.level then return LATER end
	-- (what must be done before it: any one of the first list, all of the second)
	local single = db.Get('Quest', id, 'preQuestSingle')
	if type(single) == 'table' and #single > 0 then
		local any = false
		for _, q in ipairs(single) do any = any or Done(q) end
		if not any then return LATER end
	end
	for _, q in ipairs(db.Get('Quest', id, 'preQuestGroup') or {}) do
		if not Done(q) then return LATER end
	end
	if ns.QuestAsks(id) then return LATER end
	return 1
end

-- The areas that are dungeons and raids, by QuestieDB's list of them (the game's tag for a quest is not
-- always there to ask: it comes with the quest's text, which the game may not have fetched yet).
local dungeons                        -- by area: which dungeon of ours it is (Inside.lua's number for it), or true where it is none
local triedAt
local NONE = {}
local entries = {}                    -- (the list itself: { [area] = { name, other areas, its zone, { { area, across, down }, ... } } })
local function Dungeons()
	if dungeons then return dungeons end
	if triedAt and GetTime() - triedAt < 5 then return NONE end
	dungeons = {}
	local lib = ns.QuestieLib()
	local zones = type(lib) == 'table' and type(lib.Support) == 'table' and Ask(lib.Support.Get, 'ZoneDB')
	local list = type(zones) == 'table' and type(zones.private) == 'table' and zones.private.dungeons
	for area, entry in pairs(type(list) == 'table' and list or {}) do
		local id = type(entry) == 'table' and ns.InsideNamed and ns.InsideNamed(entry[1]) or nil
		dungeons[area] = id or true
		for _, other in ipairs(type(entry) == 'table' and type(entry[2]) == 'table' and entry[2] or {}) do
			dungeons[other] = id or true
		end
	end
	-- (QuestieDB has it a moment after it loads: asked again until then)
	if type(list) ~= 'table' then
		dungeons, triedAt = nil, GetTime()
		return NONE
	end
	entries = list
	return dungeons
end

-- The dungeon an area of QuestieDB's is, by the game's number for its map; nil for any other area.
function ns.DungeonOfArea(area)
	local id = Dungeons()[area or 0]
	return id ~= true and id or nil
end

-- A place as QuestieDB has it (an area, and percent across and down its map; below 0: none known), in the world: map, x, y.
local function Spot(area, x, y)
	if type(x) == 'number' and type(y) == 'number' and x >= 0 and y >= 0 then return Guides.WorldOf(db.MapOfArea(area), x / 100, y / 100) end
end
-- Where the dungeons' doors are by that list: { { name, map, x, y (yards) }, ... }; nil while it is not there to ask.
function ns.DungeonSpots()
	Dungeons()
	if not (dungeons and db and db.MapOfArea and Ready()) then return nil end
	local out = {}
	for _, entry in pairs(entries) do
		for _, at in ipairs(type(entry) == 'table' and type(entry[4]) == 'table' and entry[4] or {}) do
			local map, wx, wy = Spot(at[1], at[2], at[3])
			if map and type(entry[1]) == 'string' then out[#out + 1] = { name = entry[1], map = map, x = wx, y = wy } end
		end
	end
	return out
end

-- The kind of a quest: by the game's own tag for it where it has one, else by what QuestieDB says.
local function Kind(id)
	local tag, elite
	if C_QuestLog and C_QuestLog.GetQuestTagInfo then
		local info = Ask(C_QuestLog.GetQuestTagInfo, id)
		if type(info) == 'table' then tag, elite = info.tagID, info.isElite end
	else
		tag = Ask(rawget(_G, 'GetQuestTagInfo'), id)
	end
	if type(tag) ~= 'number' then tag = nil end
	local sort = db.Get('Quest', id, 'zoneOrSort')
	if (tag and TAG_PVP[tag]) or SORT_PVP[sort or 0] then return 'pvp' end
	if (tag and TAG_GROUP[tag]) or elite == true then return 'group' end
	if (Band(db.Get('Quest', id, 'questFlags'), FLAG_RAID) or 0) ~= 0 or Dungeons()[sort or 0] then return 'group' end
	local classes = db.Get('Quest', id, 'requiredClasses')
	if SORT_OWN[sort or 0] or (type(classes) == 'number' and classes > 0) or db.Get('Quest', id, 'requiredSkill') then
		return 'own'
	end
	return 'quest'
end

ns.QuestKind = Kind

local function Friendly(npc, me)
	local to = db.Get('Npc', npc, 'friendlyToFaction')
	if type(to) ~= 'string' then return true end
	if me.side == 'Alliance' then return to:find('A', 1, true) ~= nil end
	if me.side == 'Horde' then return to:find('H', 1, true) ~= nil end
	return true
end

-- Where an object stands (a wanted poster, a book): kept. Only with a base that turns QuestieDB's areas
-- into maps for us; without, a quest an object gives has no light of its own.
local objects = {}
local function ObjectSpots(id)
	local known = objects[id]
	if known then return known end
	local list = {}
	if type(db.MapOfArea) == 'function' then
		for area, points in pairs(db.Get('Object', id, 'spawns') or {}) do
			for _, point in ipairs(type(points) == 'table' and points or {}) do
				local map, wx, wy = Spot(area, point[1], point[2])
				if map then list[#list + 1] = { map, wx, wy } end
			end
		end
	end
	objects[id] = list
	return list
end

-- The places a quest starts at (its givers of your side), a few at most.
local function Starts(id, me)
	local by = db.Get('Quest', id, 'startedBy') or {}
	local out = {}
	local function Add(spots)
		for i = 1, min(PER_GIVER, #spots) do
			if #out < PER_QUEST then out[#out + 1] = spots[i] end
		end
	end
	for _, npc in ipairs(type(by[1]) == 'table' and by[1] or {}) do
		if Friendly(npc, me) then Add(db.NpcSpots(npc) or {}) end
	end
	for _, object in ipairs(type(by[2]) == 'table' and by[2] or {}) do Add(ObjectSpots(object)) end
	return out
end

local areaOf = setmetatable({}, { __mode = 'k' })     -- the smaller place each spot lies in (false: none), kept
local function ZoneOf(spot)
	local zone = zoneOf[spot]
	if zone == nil then
		local p = Marks.Where(spot[1], spot[2], spot[3])
		local _, area = nil, nil
		if p then _, zone, area = G.ZoneAt(p) end
		zone = zone or false
		zoneOf[spot], areaOf[spot] = zone, area or false
	end
	return zone
end
-- (what comes after what: the quests that must be done first say so, and the chain's next)
local function Follow(id)
	local function Add(from, to)
		local list = scan.after[from] or {}
		scan.after[from] = list
		for _, q in ipairs(list) do if q == to then return end end
		list[#list + 1] = to
	end
	for _, field in ipairs({ 'preQuestSingle', 'preQuestGroup' }) do
		for _, q in ipairs(db.Get('Quest', id, field) or {}) do Add(q, id) end
	end
	local to = db.Get('Quest', id, 'nextQuestInChain')
	if type(to) == 'number' and to > 0 then Add(id, to) end
end
local function Read(id, me, cells, zones)
	if not Yours(id, me) then return end
	if scan.after then Follow(id) end         -- (of those you may have: what another class's quests lead to is nothing to you)
	local spots = Starts(id, me)
	if #spots == 0 then return end
	local first = ZoneOf(spots[1])
	-- (one that another quest done in its place has closed for good is not left)
	local closed = false
	for _, other in ipairs(not Done(id) and db.Get('Quest', id, 'exclusiveTo') or {}) do closed = closed or Done(other) end
	if first and not closed then
		local n = scan.tally[first] or { done = 0, all = 0 }
		scan.tally[first] = n
		n.all, n.done = n.all + 1, n.done + (Done(id) and 1 or 0)
	end
	local counts = Left(id, me)
	if not counts then return end
	local into = ns.DungeonOfArea(db.Get('Quest', id, 'zoneOrSort'))
	if into then
		local list = scan.into[into] or {}
		scan.into[into] = list
		list[#list + 1] = { id = id, spot = spots[1], now = counts == 1 }
	end
	-- (counted once for each zone it starts in)
	local seen = {}
	for _, spot in ipairs(spots) do
		local zone = ZoneOf(spot)
		local area = areaOf[spot]
		if area and not seen[area] then
			seen[area] = true
			local there = scan.areas[area]
			if not there then
				there = { later = 0 }
				scan.areas[area] = there
			end
			if counts == 1 then there[#there + 1] = { id, spot } else there.later = there.later + 1 end
		end
		if zone and not seen[zone] then
			seen[zone] = spot
			local n = zones[zone]
			if not n then
				n = { now = 0, later = 0 }
				zones[zone] = n
			end
			if counts == 1 then n.now = n.now + 1 else n.later = n.later + 1 end
		end
	end
	local kind = Kind(id)
	scan.every[#scan.every + 1] = { id = id, spot = spots[1], spots = spots, zones = seen, now = counts == 1, kind = kind, area = areaOf[spots[1]] or nil }
	local part = 1 / #spots
	for _, spot in ipairs(spots) do
		local map, wx, wy = spot[1], spot[2], spot[3]
		local key = ('%s:%d:%d:%d'):format(kind, map, floor(wx / CELL), floor(wy / CELL))
		local cell = cells[key]
		if not cell then
			cell = { kind = kind, map = map, x = 0, y = 0, count = 0, bright = 0 }
			cells[key] = cell
		end
		cell.x, cell.y = cell.x + wx * part, cell.y + wy * part
		cell.count, cell.bright = cell.count + part, cell.bright + part * counts
	end
end

local function Finish(cells)
	local list = {}
	for _, cell in pairs(cells) do
		local p = Marks.Where(cell.map, cell.x / cell.count, cell.y / cell.count)
		if p then
			list[#list + 1] = { p = p, kind = cell.kind, count = cell.count, weight = cell.bright,
				yards = min(480, 110 + 60 * sqrt(cell.count)),
				least = min(24, 8 + 2.4 * sqrt(cell.count)),
				bright = 0.3 + 0.7 * min(1, cell.bright / BRIGHT) }
		end
	end
	table.sort(list, function(a, b)
		if a.weight ~= b.weight then return a.weight > b.weight end
		if a.p[1] ~= b.p[1] then return a.p[1] < b.p[1] end
		return a.p[2] < b.p[2]
	end)
	for i = #list, MOST + 1, -1 do list[i] = nil end
	return list
end

local function Start()
	local lib = ns.QuestieLib()
	local ids = type(lib) == 'table' and type(lib.Quest) == 'table' and Ask(lib.Quest.GetAllIds)
	stale, asked = false, false          -- (who shows them asks again)
	if type(ids) ~= 'table' then
		lights = {}
		return
	end
	triedAt = nil                         -- (the dungeons are asked for anew, should they be there by now)
	scan = { ids = ids, at = 0, me = Me(), cells = {}, zones = {}, into = {}, areas = {}, every = {}, tally = {}, after = not after and {} or nil }
end

ns.GlobeOn('frame', function()
	if not scan then
		if stale and (Ready() or asked and Can()) then Start() end
		return
	end
	local ids, me, cells = scan.ids, scan.me, scan.cells
	local upto = min(#ids, scan.at + SLICE)
	for i = scan.at + 1, upto do
		if type(ids[i]) == 'number' then ns.Try('the quest lights', Read, ids[i], me, cells, scan.zones) end
	end
	scan.at = upto
	if upto >= #ids then
		left, leftInto, leftIn, every, tally = scan.zones, scan.into, scan.areas, scan.every, scan.tally
		after = after or scan.after
		if ns.HereStale then ns.HereStale() end
		scan = nil
		lights = Finish(cells)
		Marks.Changed('lamps')
		Marks.Changed('places')           -- (the doors only QuestieDB has: Places.lua)
	end
end)

-- The night's lights by quests: a list of { p, kind, count, yards, least, bright }, or nil where the towns
-- are to be lit instead (turned off, no QuestieDB, or not read yet).
function ns.QuestLights()
	if not Ready() then return nil end
	return lights
end

-- The quests left for you in a zone: { now (to take now), later }, or nil until they are read (a second or two
-- after they are first asked for) or without QuestieDB.
function ns.QuestsLeft(zone)
	asked = true
	return left and (left[zone] or { now = 0, later = 0 }) or nil
end

-- All the quests left for you: { { id, spot (where it starts), spots, zones = { [zone] = true }, area, now (to take now), kind }, ... };
-- of a zone: those that start in it, with { done, all } of it. Nil until they are read, as above.
function ns.QuestsAll()
	asked = true
	return every
end
function ns.QuestsOf(zone)
	asked = true
	if not every then return nil end
	local out = {}
	for _, one in ipairs(every) do
		local spot = one.zones[zone]
		-- (one that several give: whoever does here)
		if spot and spot ~= one.spot then one = { id = one.id, spot = spot, spots = one.spots, zones = one.zones, now = one.now, kind = one.kind, area = areaOf[spot] or nil } end
		if spot then out[#out + 1] = one end
	end
	return out, tally[zone] or { done = 0, all = 0 }
end
-- The quests that come after one: their numbers. Nil until they are read.
function ns.QuestAfter(id)
	asked = true
	return after and (after[id] or {}) or nil
end

-- The quests left for you in one of the smaller places (its area's number): { { name, p (where it starts) }, ... } for those you
-- can take now, by name, and how many there are for later. None until they are read, as above.
function ns.QuestsFrom(area)
	asked = true
	local there = leftIn and leftIn[area]
	if not there then return {}, 0 end
	local out = {}
	for i, one in ipairs(there) do
		out[i] = { name = db.Get('Quest', one[1], 'name') or 'Quest', p = Marks.Where(one[2][1], one[2][2], one[2][3]) }
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out, there.later
end

-- The quests left for you that are done in a dungeon: { { id, spot = where it starts, now }, ... } and how many of them you
-- can take now; or nil as above.
function ns.QuestsInto(dungeon)
	asked = true
	if not leftInto then return nil end
	local list, now = leftInto[dungeon] or {}, 0
	for _, one in ipairs(list) do if one.now then now = now + 1 end end
	return list, now
end

local function Again()
	stale = true
end
for _, event in ipairs({ 'QUEST_ACCEPTED', 'QUEST_TURNED_IN', 'QUEST_REMOVED', 'PLAYER_LEVEL_UP' }) do
	Marks.On(event, Again)
end
-- (a trade learned, or its skill gone up: not for every other skill the game tells of)
local skilled
Marks.On('SKILL_LINES_CHANGED', function()
	local now = 0
	for line, one in pairs(ns.MySkills and ns.MySkills() or {}) do now = now + line * 1000 + one.rank end
	if skilled and skilled ~= now then Again() end
	skilled = now
end)

ns.OnSetting(function(key)
	if key == 'globeQuestLights' then Marks.Changed('lamps') end
end)

-- For the checks outside the game.
function ns.QuestLightsState()
	return { lights = lights, reading = scan ~= nil, stale = stale }
end
