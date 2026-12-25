-- Globe (Thread): the ways in. Caves, mines, barrows, crypts and towers have a sign on the globe from about where a zone
-- fills the picture, at their mouth; pressed, it opens their map (Inside.lua).
--
-- Where the mouth is, no list says. But the models of caves and mines run into the hill from their own middle, so that is
-- where it is taken to be (Kinds.lua). And where you walk in or out of a building or a cave yourself, that place is kept with
-- the saved data: from then on it is known, and is on that building's own map as well, whatever building it is.
local _, ns = ...
if not (ns.linked and ns.KINDS and ns.InsideMapOf and ns.InsideShow) then return end
local G, Marks = ns.G, ns.Marks
local floor, max = math.floor, math.max

local VIEW = G.VIEW
local FROM, TOWERS = VIEW * 5, VIEW * 14     -- the globe's zoom (points) from which they are shown; towers stand in towns, and wait
local AROUND = 1100                   -- points from the picture's middle that are looked over
local NEXT = 12                       -- yards: two ways in nearer than this are one; and in half a second nobody walks further
local MOST = 4                        -- ways in kept for one building
-- a place's own name is the cave's where it says so (looked for in English, whatever the game speaks)
local SAYS = { 'Mine', 'Cave', 'Den', 'Barrow', 'Crypt', 'Tomb', 'Tower', 'Burrow', 'Lair', 'Chasm', 'Hive', 'Path', 'Pass', 'Hollow', 'Scar', 'Rock', 'Naze', 'Mazthoril' }

local function Kept()
	local kept = ns.Kept()
	if type(kept.ways) ~= 'table' then kept.ways = {} end
	return kept.ways
end
local function Key(land, index) return land .. ':' .. index end

-- The mouth of one of a land's buildings: north, west, and whether you have been through it.
local function Mouth(land, index, place)
	local known = Kept()[Key(land, index)]
	if known and known[1] then return known[1][1], known[1][2], true end
	local words = ns.KIND_WORDS[place.kind]
	if words and words[3] then return place.n, place.w, false end
	return place.mn, place.mw, false
end

-- What a cave is called: the name of the place it is in, where that is a cave's; else what it is. And the smaller place, or
-- the zone, it is in.
local function Named(land, place)
	for i = 1, 2 do
		local p = Marks.Where(land, i == 1 and place.mn or place.n, i == 1 and place.mw or place.w)
		local _, _, area = nil, nil, nil
		if p then _, _, area = G.ZoneAt(p) end
		local english = area and ns.AREAS and ns.AREAS[area]
		for _, word in ipairs(english and SAYS or {}) do
			if english:find(word, 1, true) then return ns.AreaName(area) end
		end
	end
	return ns.KIND_WORDS[place.kind][1]
end
function ns.KindName(land, place)
	place.name = place.name or Named(land, place)
	return place.name
end

local caves = {}                      -- by land: { index, ... }
local function Caves(land)
	if not caves[land] then
		caves[land] = {}
		local mp = ns.InsideMapOf(land)
		for index, place in ipairs(mp and mp.list or {}) do
			if place.kind then table.insert(caves[land], index) end
		end
	end
	return caves[land]
end

local function Up()
	local d = ns.FlatNow()
	if not d then return nil end
	return d.map and d.inside and d.cn and d or false
end
-- The land in the picture, its middle, and how many yards from there are looked over; nil on another map, and from too far.
local function Looked()
	local d = Up()
	if d == false then return nil end
	if d then return d.map, d.cn, d.cw, AROUND / max(d.k or 1, 0.2) end
	local r = G.look.r
	if r < FROM then return nil end
	local land, n, w = Marks.Place(G.Under(0, 0))
	return land, n, w, AROUND / (r * G.EYE / (G.EYE - 1) / G.RW)
end
Marks.Source('ways', {
	order = 27, plain = true,
	Shown = function() return ns.Get('globePlaces') and Looked() ~= nil end,
	Key = function()
		local land, n, w, far = Looked()
		if not land then return nil end
		local step = 2 ^ floor(math.log(far) / math.log(2)) / 4
		local d = Up()
		return ('%d:%d:%d:%d:%s'):format(land, step, floor(n / step), floor(w / step), d and d.index or '')
	end,
	Fill = function(mark)
		local land, n, w, far = Looked()
		if not land then return end
		local d = Up()
		local list = ns.InsideMapOf(land).list
		far = far * 1.5
		for _, index in ipairs(Caves(land)) do
			local place = list[index]
			local x, y = Mouth(land, index, place)
			if (x - n) ^ 2 + (y - w) ^ 2 < far ^ 2 and not (d and d.index == index) then
				local words = ns.KIND_WORDS[place.kind]
				local name = ns.HouseName(land, index)
				mark({ map = land, x = x, y = y, icon = Marks.Icon(words[2]), size = 26, rank = 16, minor = true, from = not d and (place.kind == 'tower' and TOWERS or FROM) or nil,
					name = name, what = name ~= words[1] and words[1] or nil, words = name, does = 'open its map', click = function() ns.InsideShow(land, index) end })
			end
		end
		-- (on a building's own map: the ways into it)
		local place = d and d.index and list[d.index]
		if not place then return end
		local known = Kept()[Key(land, d.index)] or {}
		for _, at in ipairs(known) do
			mark({ map = land, x = at[1], y = at[2], icon = Marks.Icon('door'), size = 22, rank = 40, keep = true, name = 'The Way In', words = 'Way in' })
		end
		local x, y, sure = Mouth(land, d.index, place)
		if not sure and place.kind and ns.KIND_WORDS[place.kind][3] then
			mark({ map = land, x = x, y = y, icon = Marks.Icon('door'), size = 22, rank = 40, keep = true, name = 'The Way In', words = 'Way in',
				lines = { 'About here. Once you have walked through it, the map knows.' } })
		end
	end,
})

-- You walk in or out (FloorNow.lua, twice a second): from the one building you were in, to the one you are in now.
local last = {}                       -- the land, and where you were, half a second ago
function ns.WentThrough(from, to)
	local land, n, w = ns.UnitGround('player')
	local was = last
	last = { land, n, w }
	if from == to or from and to or not (land and was[1] == land and G.continents[land]) then return end
	if (n - was[2]) ^ 2 + (w - was[3]) ^ 2 > NEXT ^ 2 then return end      -- (a hearthstone, not a door)
	local index = from or to
	local place = ns.InsideMapOf(land).list[index]
	if not place or place.town then return end
	local key = Key(land, index)
	local list = Kept()[key] or {}
	local x, y = (n + was[2]) / 2, (w + was[3]) / 2
	for _, at in ipairs(list) do
		if (at[1] - x) ^ 2 + (at[2] - y) ^ 2 < NEXT ^ 2 then return end
	end
	if #list >= MOST then return end
	list[#list + 1] = { floor(x * 10 + 0.5) / 10, floor(y * 10 + 0.5) / 10 }
	Kept()[key] = list
	Marks.Changed('ways')
	if ns.GlobeShown() then G.Changed() end
end
