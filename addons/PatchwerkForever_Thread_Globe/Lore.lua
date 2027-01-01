-- Globe (Thread): anything by its name: creatures, items, and what stands about. For Find A Place (Find.lua).
--
-- QuestieDB knows them all by number. Their names are read the first time three letters are typed, a few each frame while
-- the box is open, and kept as one long text a kind (so that looking through ten thousand of them is one look, and they take
-- little room). Only what is known to be somewhere, or to be had from somewhere, is offered: the game's own leftovers are not.
-- Of several of one name (every vein is a thing of its own) there is one line.
--
--     ns.LoreFor(want, most)     { { name, kind = 'Creature', about = 'level 10-11, 520 yards south-west', p, lore = { kind, ids }, rank }, ... }
--     ns.LoreSpots(kind, ids)    where they stand: { { map, x, y }, ... }
-- Without QuestieDB there is nothing here, and nothing is offered.
local _, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks
local db = ns.Base and ns.Base.QuestDB
function ns.LoreFor() return {} end
function ns.LoreKnown() return false end
function ns.LoreNext() end
function ns.LoreReading() return false end
function ns.LoreTarget() end
if type(db) ~= 'table' or type(db.Ids) ~= 'function' then return end

local min, sqrt = math.min, math.sqrt
local EACH = 1400                     -- names read in one frame
local LOOKED = 400                    -- names with the letters in them that are looked at, at most (of each kind)
local SPOT = 0.004                    -- how close to go to one (as a zone's reach)
local Get = db.Get

function ns.LoreKnown() return db:Ready() and true or false end

---------------------------------------------------------------------------
-- What there is of each kind
---------------------------------------------------------------------------
local RANKS = { [1] = 'elite', [2] = 'rare elite', [3] = 'boss', [4] = 'rare' }
function ns.CreatureRank(id) return RANKS[Get('Npc', id, 'rank') or 0] end

-- A name as the data has it, in English whatever language the game speaks: for what is told by its name here.
local other = type(GetLocale) == 'function' and not ({ enUS = true, enGB = true })[GetLocale() or 'enUS']
function ns.LoreRaw(kind, id, field)
	local lib = other and ns.QuestieLib()
	local raw = lib and lib[kind] and lib[kind].GetRaw
	if raw then return ns.Ask(raw, id, field) end
	return Get(kind, id, field)
end

local function Any(t) return type(t) == 'table' and next(t) ~= nil end

-- What a creature is, in a few words: its trade if you can go to it for that, or its levels and whether it is more than one can take on.
function ns.CreatureWords(id)
	local trade = Get('Npc', id, 'subName')
	if type(trade) == 'string' and trade ~= '' and (Get('Npc', id, 'npcFlags') or 0) > 0 then return trade end
	local low, high = Get('Npc', id, 'minLevel'), Get('Npc', id, 'maxLevel')
	local words = low and high and (low < high and ('level %d-%d'):format(low, high) or ('level %d'):format(low)) or 'creature'
	return RANKS[Get('Npc', id, 'rank') or 0] and words .. ' ' .. RANKS[Get('Npc', id, 'rank')] or words
end

-- The ways an item is had: { { 'vendors', n }, ... }, the surest first. (itemDrops: it is in another item, a chest or a
-- bag carried; what a smith or a tailor makes is not told by QuestieDB.)
local WAYS = { { 'vendors', 'sold' }, { 'questRewards', 'from a quest' }, { 'objectDrops', 'gathered' }, { 'npcDrops', 'dropped' }, { 'itemDrops', 'inside another' } }
function ns.ItemWays(id)
	local out = {}
	for _, way in ipairs(WAYS) do
		local list = Get('Item', id, way[1])
		if Any(list) then out[#out + 1] = { what = way[1], list = list, words = way[2] } end
	end
	return out
end
local function ItemWords(id)
	local words = {}
	for i, way in ipairs(ns.ItemWays(id)) do if i <= 2 then words[i] = way.words end end
	return 'item: ' .. table.concat(words, ', ')
end

-- (asked of every name with the letters in it that were typed: remembered, and no list is fetched that is not needed)
local has = {}
local function Had(id)
	if has[id] == nil then
		has[id] = false
		for _, way in ipairs(WAYS) do
			if Any(Get('Item', id, way[1])) then has[id] = true break end
		end
	end
	return has[id]
end

-- (what the makers left standing about, never meant to be read, and what has no level: nobody in the world)
local INNER = { '^AQ', '_', '%- MFF$', '%[PH%]', 'TEST', '^TEMP ', 'PVP HOLIDAY', '%d%.%d$' }
local function Real(name)
	for _, inner in ipairs(INNER) do if name:find(inner) then return false end end
	return true
end
local function Object(id)
	local name = ns.LoreRaw('Object', id, 'name') or ''
	return (name:find('Vein$') or name:find('Deposit$')) and 'vein' or 'object'
end

local KINDS = {
	{ kind = 'Npc', name = 'Creature', There = function(id) return Get('Npc', id, 'maxLevel') ~= 0 and (Any(Get('Npc', id, 'spawns')) or Any(Get('Npc', id, 'waypoints'))) end, Words = ns.CreatureWords },
	{ kind = 'Object', name = 'Object', There = function(id) return Any(Get('Object', id, 'spawns')) and Real(Get('Object', id, 'name') or '') end, Words = Object },
	{ kind = 'Item', name = 'Item', There = Had, Words = ItemWords },
}
ns.LoreKinds = KINDS

-- All the places of a few of a kind, those on your own continent first asked for with `here`.
function ns.LoreSpots(kind, ids, here)
	local out = {}
	if kind == 'Quest' then              -- (where its giver stands)
		for _, id in ipairs(ids) do
			local map, x, y = db.Place(id, 'giver')
			if map and (not here or map == here) then out[#out + 1] = { map, x, y } end
		end
		return out
	end
	local Of = kind == 'Npc' and db.NpcSpots or db.ObjectSpots
	for _, id in ipairs(ids) do
		for _, spot in ipairs(Of(id)) do
			if not here or spot[1] == here then out[#out + 1] = spot end
		end
	end
	return out
end
-- The nearest of them to you; of none on your continent the first there is. With how far (nil: on another).
function ns.LoreNearest(kind, ids)
	local c, _, x, y = G.MyPlace()
	local best, far, any
	for _, spot in ipairs(ns.LoreSpots(kind, ids)) do
		if G.continents[spot[1]] then
			any = any or spot
			if c and G.continents[spot[1]] == c then
				local d = (spot[2] - x) ^ 2 + (spot[3] - y) ^ 2
				if not far or d < far then best, far = spot, d end
			end
		end
	end
	return best or any, far and sqrt(far) or nil
end
-- The dungeon or raid they are in, of those with no place on the land: { name, dungeon (its map's number, where there is one),
-- p (its door, where somebody says) }, or nil.
function ns.LoreInside(kind, ids)
	for _, id in ipairs(ids) do
		for area, spots in pairs(type(Get(kind, id, 'spawns')) == 'table' and Get(kind, id, 'spawns') or {}) do
			-- (there a place is told as less than nothing)
			local within = type(spots) == 'table' and type(spots[1]) == 'table' and (spots[1][1] or 0) < 0
			local name = within and C_Map and ns.TextOf(ns.Ask(C_Map.GetAreaInfo, area))
			if name then
				local dungeon = ns.InsideNamed and ns.InsideNamed(name)
				local door = dungeon and ns.DungeonDoor(dungeon)
				return { name = name, dungeon = dungeon, p = door and door.p }
			end
		end
	end
end

-- Whether a quest is one your race and class may have, whatever your level.
local function For(mask, mine) return type(mask) ~= 'number' or mask == 0 or not mine or ns.Fits(mask, mine) end
function ns.QuestForMe(id)
	local race, class = db.Me()
	return For(Get('Quest', id, 'requiredRaces'), race) and For(Get('Quest', id, 'requiredClasses'), class)
end

---------------------------------------------------------------------------
-- The names, read a few each frame
---------------------------------------------------------------------------
local asked, done = false, false      -- whether anything was looked for yet; whether all is read
local function Read()
	local left = EACH
	for _, k in ipairs(KINDS) do
		if not k.text then
			if not k.ids then k.ids, k.at, k.names = db.Ids(k.kind), 0, {} end
			while left > 0 and k.at < #k.ids do
				k.at = k.at + 1
				left = left - 1
				local name = Get(k.kind, k.ids[k.at], 'name')
				k.names[k.at] = type(name) == 'string' and name:lower() or ''
			end
			if k.at < #k.ids then return end
			-- (one text, each name between two line ends, and where each begins)
			k.from, k.text = {}, '\n' .. table.concat(k.names, '\n') .. '\n'
			local at = 2
			for i, name in ipairs(k.names) do
				k.from[i] = at
				at = at + #name + 1
			end
			k.names = nil
			if left <= 0 then return end
		end
	end
	done = true
	ns.WorkersNew()                      -- (who shows what was found asks again)
end
function ns.LoreReading() return asked and not done end
ns.GlobeOn('frame', function()
	if asked and not done and db:Ready() and ns.FindShown() then Read() end
end)

-- Which name a place in the text is of.
local function NameAt(k, at)
	local low, high = 1, #k.from
	while low < high do
		local mid = math.floor((low + high + 1) / 2)
		if k.from[mid] <= at then low = mid else high = mid - 1 end
	end
	return low
end

-- Those of a kind with what was typed in their name: { { name, ids, rank }, ... }; rank 0 the name itself, 1 it begins so,
-- 2 a word in it does, 3 the rest.
local function Named(k, want)
	local byName, out, n, at = {}, {}, 0, 1
	while n < LOOKED do
		local from = k.text:find(want, at, true)
		if not from then break end
		local i = NameAt(k, from)
		local ends = k.from[i + 1] and k.from[i + 1] - 1 or #k.text
		local low = k.text:sub(k.from[i], ends - 1)
		local one = byName[low]
		if not one then
			local begins = from == k.from[i]
			one = { low = low, ids = {}, rank = low == want and 0 or begins and 1 or low:find('[%s%p]' .. want:gsub('%p', '%%%0')) and 2 or 3 }
			byName[low], out[#out + 1] = one, one
		end
		one.ids[#one.ids + 1] = k.ids[i]
		n, at = n + 1, ends
	end
	table.sort(out, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		if #a.low ~= #b.low then return #a.low < #b.low end
		return a.low < b.low
	end)
	return out
end

-- What a found one is, as it is listed; nil where it is nowhere. Where it is and how far is worked out as it is shown
-- (LoreFill): of the many found only a few are.
local function Listed(k, found)
	local ids = {}
	for _, id in ipairs(found.ids) do if k.There(id) then ids[#ids + 1] = id end end
	if #ids == 0 then return nil end
	return { name = Get(k.kind, ids[1], 'name'), kind = k.name, rank = found.rank, lore = { kind = k.kind, ids = ids }, reach = SPOT }
end
-- Of one listed (or kept from another day): the nearest place of it, and what it is in words.
function ns.LoreFill(one)
	local lore = one.lore
	local Words
	for _, k in ipairs(KINDS) do if k.kind == lore.kind then Words = k.Words end end
	if not (Words and db:Ready() and Get(lore.kind, lore.ids[1], 'name')) then return end
	local words = Words(lore.ids[1])
	if lore.kind ~= 'Item' then
		local spot, yards = ns.LoreNearest(lore.kind, lore.ids)
		if spot then
			one.p = Marks.Where(spot[1], spot[2], spot[3])
			local _, zone = G.ZoneAt(one.p)
			words = ('%s, %s'):format(words, yards and ns.AwayFrom(one.p) or zone and 'in ' .. G.ZoneName(zone) or 'far away')
		else
			local inside = ns.LoreInside(lore.kind, lore.ids)
			if inside then one.p, one.dungeon, words = inside.p, inside.dungeon, ('%s, in %s'):format(words, inside.name) end
		end
	end
	one.about, one.filled = words, GetTime()
end

local kept = {}                       -- the last thing typed, and what was found
function ns.LoreFor(want, most)
	if #want < 3 or not db:Ready() then return {} end
	asked = true
	if kept.want == want and kept.done == done and GetTime() - kept.at < 5 then return kept.out end
	local out = {}
	for _, k in ipairs(KINDS) do
		if k.text then
			local n = 0
			for _, found in ipairs(Named(k, want)) do
				local one = Listed(k, found)
				if one then
					n = n + 1
					out[#out + 1] = one
					if n >= most then break end
				end
			end
		end
	end
	-- (of all kinds together: the name itself, those that begin so, the rest; the shorter first)
	local place = {}
	for i, one in ipairs(out) do place[one] = i end
	table.sort(out, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		if #a.name ~= #b.name then return #a.name < #b.name end
		return place[a] < place[b]
	end)
	kept = { want = want, done = done, at = GetTime(), out = out }
	return out
end

-- For the letters pressed in place of a keyboard (Letters.lua): what may come next in some name with a word that begins so,
-- put into out; every letter while the names are not read yet.
function ns.LoreNext(want, out)
	if not db:Ready() then return end
	if #want >= 2 then asked = true end
	if not done then
		for i = 97, 122 do out[string.char(i)] = true end
		return
	end
	for _, k in ipairs(KINDS) do
		local at, n = 1, 0
		while n < 3000 do
			local s, e = k.text:find(want, at, true)
			if not s then break end
			if not k.text:sub(s - 1, s - 1):find('%w') then
				local c = k.text:sub(e + 1, e + 1)
				if c ~= '\n' then out[c] = true end
			end
			n, at = n + 1, s + 1
		end
	end
end

-- One looked up by its number: as it is listed in Find A Place, or nil.
function ns.LoreOf(kind, id, rank)
	if not db:Ready() or not Get(kind, id, 'name') then return nil end
	for _, k in ipairs(KINDS) do
		if k.kind == kind then return Listed(k, { ids = { id }, rank = rank or 0 }) end
	end
end
-- The creature you have targeted, if it is known to be anywhere (its number is in the game's own number for it).
function ns.LoreTarget()
	if ns.Ask(UnitIsPlayer, 'target') then return nil end
	local id = tonumber(((ns.TextOf(ns.Ask(UnitGUID, 'target')) or ''):match('^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)')))
	local one = id and ns.LoreOf('Npc', id)
	if one then
		ns.LoreFill(one)
		one.about = 'your target, ' .. one.about
	end
	return one
end
