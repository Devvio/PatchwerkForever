-- Globe (Thread): maps of dungeons, and of the insides of buildings, in the globe's window.
--
-- The game has no map of a dungeon, but it has a minimap picture of every room of every building model
-- that has an inside: an inn, a mine, a keep, a whole dungeon. Rooms.lua (tools/globe_rooms.py) says
-- where each picture goes in its model, and where each model stands in the world. Laid out, they are a
-- map: of a dungeon, and of the inside of any building out in the world, over the ground it stands on.
--
-- Such a map is one of Flat.lua's flat maps (it opens, closes and carries the marks the same way), but
-- it is not one picture fitted in the window: it is a piece of the world looked straight down on, that
-- can be dragged about and zoomed.
--
--   it opens     when the globe is opened, or Where I Am is pressed, while you are in a dungeon or
--                inside a building (the Dungeon And Building Maps setting); from Go To; by a click on
--                a dungeon's entrance; and by zooming in on a building once the globe is as close as
--                it goes
--   it moves     by dragging; the wheel (or the zoom keys, or a stick) zooms on what is under the pointer
--   the ground   zoomed in on where no building is, the land itself is such a map: its ground, and every house on it
--   it closes    as any flat map does, and by zooming out past all there is to see
--   floors       the game does not say how high you are, so every floor is drawn, the higher over the
--                lower, until you pick one: that is then drawn over the others, which are faint (Floors.lua)
--
-- Out in the world it is a place on the globe, so the route, quests and other marks are drawn on it. A
-- dungeon is no part of that world: there you and your group are drawn, where the game says where you
-- are (many game clients do not, inside a dungeon).
--
--   in a dungeon  where the game does say where you are, a large dungeon's map opens round you, and the
--                map keeps you in its middle as you walk until it is dragged (Where I Am takes it back
--                to you); where it does not, the map opens on the dungeon's middle and says so in words
--   its look     a dungeon's map follows Map Style: with Parchment its pictures are drawn in brown ink
--                on paper, with Minimap Pictures in the game's own colours on a dark ground. The ground round
--                its rooms is faint and thins out at its ends; where the dungeon lies under the open sky and is
--                that ground, it is as strong as rooms are. A building's map is of the house you are in: it is
--                clear, and the ground it stands on and the houses round it are quieter. That map and the open
--                land's keep the land's own colours with either Map Style: the globe shows it in them.
local ADDON, ns = ...
if not (ns.linked and ns.Marks and ns.ROOMS and ns.FlatShow) then return end
local G, Marks = ns.G, ns.Marks
local ROOMS = ns.ROOMS
local TILE, EDGE, RW, VIEW = G.TILE, G.EDGE, G.RW, G.VIEW
local FRONT = G.EYE / (G.EYE - 1)
local half = VIEW / 2
local floor, min, max, abs, sqrt, huge = math.floor, math.min, math.max, math.abs, math.sqrt, math.huge

local PER = 7                         -- numbers a picture in a model's list (Rooms.lua)
local STEP = 1.25                     -- one notch of the wheel
local BYME = 60                       -- points: you this near the picture's middle are what is zoomed in on
local NEAREST = 6                     -- points a yard at the closest
local FARTHEST = 0.6                  -- and, out in the world, at the farthest: further out is the globe's to show
local OPENS = 2.5                     -- points a yard a building's map opens at from the globe (about the globe's own closest)
local ROOMY = 4                       -- a small building is not opened closer than this
local FILLS = 0.9                     -- what is opened on takes up this much of the picture
local LARGE = 200                     -- a model reaching further than this (yards), and no cave, is a town of its own (place.town): opened round you, not whole
local NEAR = 8                        -- yards from a building's rooms that still count as at it, zooming in on the globe
local KEY_PAN, KEY_ZOOM = 420, 1.6    -- points a second, and how fast the keys zoom
local BACK = { 0.06, 0.055, 0.07 }    -- what is behind a map with nothing under it
local PAPER = { 0.80, 0.72, 0.55 }    -- and behind a dungeon's map on parchment
-- How a picture of the map is drawn (red, green, blue, how much of it shows, without its own colours): by name, a room's and
-- the ground's under it. On parchment a dungeon's are brown ink, the paper showing through; else as the minimap has them. A
-- dungeon's ground is faint, so that its rooms are what is read; as strong as they are where the dungeon is the ground
-- itself (OPEN), and between the two where it is some of it.
local LOOKS = {
	ink = { 1, 0.85, 0.62, 0.92, true }, plain = { 1, 1, 1, 1 },
	['light ink'] = { 1, 0.85, 0.62, 0.5, true }, dark = { 0.5, 0.5, 0.5, 1 },          -- a room you have not been in yet
	['faint ink'] = { 1, 0.85, 0.62, 0.2, true }, faint = { 0.55, 0.55, 0.55, 0.45 },   -- on a floor that is not the one picked
	['ground ink'] = { 1, 0.85, 0.62, 0.26, true }, ground = { 0.52, 0.52, 0.56, 1 },
	['half ground ink'] = { 1, 0.85, 0.62, 0.5, true }, ['half ground'] = { 0.75, 0.75, 0.77, 1 },
	beside = { 0.55, 0.55, 0.58, 1 }, lit = { 0.85, 0.85, 0.86, 1 },          -- another house than the one the map is of, and with the pointer on it
	['open ground ink'] = { 1, 0.85, 0.62, 0.92, true }, ['open ground'] = { 1, 1, 1, 1 },
}
local COLUMN = 48                     -- points at the picture's left that the floors' buttons take
local EDGE_IN = 110                   -- yards over which that ground thins out at its ends
local OPEN = 0.4                      -- a dungeon whose rooms cover less than this share of what its map opens on is one under the sky
local WORDS = { 0.24, 0.15, 0.08 }    -- words on that paper
local AROUND = 420                    -- a dungeon wider than this (yards) is opened round you, where the game says where you are
local EDGES = 60                      -- a place this far (yards) outside all a dungeon's map has is not taken for a place in it
local NO_PLACE = 'The game does not give your position in this instance.'

local Plain = ns.Plain

---------------------------------------------------------------------------
-- What Rooms.lua holds, made ready as it is first asked for
---------------------------------------------------------------------------
local function Model(id)
	local m = ROOMS.models[id]
	if not m or m.n then return m end
	m.n = #m / PER
	local x0, y0, x1, y1 = huge, huge, -huge, -huge
	for i = 0, m.n - 1 do
		local x, y, w, h = m[i * PER + 2], m[i * PER + 3], m[i * PER + 4], m[i * PER + 5]
		x0, y0, x1, y1 = min(x0, x), min(y0, y), max(x1, x + w), max(y1, y + h)
	end
	m.cx, m.cy = (x0 + x1) / 2, (y0 + y1) / 2
	m.reach = sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) / 2
	return m
end

-- The box (least and most north, least and most west) of a map's rooms that Has takes by their middle (none: all) and
-- that are of one of `models` (none: any), and how much ground they cover; nil with none.
local function Box(mp, Has, models)
	local n0, n1, w0, w1, area = huge, -huge, huge, -huge, 0
	for _, place in ipairs(mp.list) do
		local m = place.model
		if not models or models[place.id] then
			for i = 0, m.n - 1 do
				local at = i * PER
				local x, y, hw, hh = m[at + 2] + m[at + 4] / 2, m[at + 3] + m[at + 5] / 2, m[at + 4] / 2, m[at + 5] / 2
				local n, w = place.n + place.c * x - place.s * y, place.w + place.s * x + place.c * y
				if not Has or Has(n, w) then
					local rn, rw = abs(place.c) * hw + abs(place.s) * hh, abs(place.s) * hw + abs(place.c) * hh
					n0, n1, w0, w1 = min(n0, n - rn), max(n1, n + rn), min(w0, w - rw), max(w1, w + rw)
					area = area + 4 * hw * hh * place.scale ^ 2
				end
			end
		end
	end
	if n0 > n1 then return nil, 0 end
	return { n0, n1, w0, w1 }, area
end
-- That box as a map is opened on it: its middle, its longer side, and half its sides (north, west).
local function Fits(box)
	local hn, hw = (box[2] - box[1]) / 2, (box[4] - box[3]) / 2
	return { box[1] + hn, box[3] + hw, 2 * max(hn, hw), hn, hw }
end

-- A map's models, each where it stands: n, w (its own middle in the world: north, west), c, s (a step
-- along its own x is c north and s west, and along its own y is -s north and c west), mn, mw and reach
-- (the middle of its pictures in the world, and how far they go from it).
local function Map(id)
	local mp = ROOMS.maps[id]
	if not mp or mp.list then return mp end
	mp.id, mp.list = id, {}
	local raw = mp.places
	local n0, n1, w0, w1 = huge, -huge, huge, -huge
	for i = 1, #raw, 5 do
		local m = Model(raw[i])
		if m then
			local a, scale = math.rad(raw[i + 3]), raw[i + 4]
			local place = { id = raw[i], model = m, n = raw[i + 1], w = raw[i + 2], c = math.cos(a) * scale, s = math.sin(a) * scale, scale = scale }
			place.mn = place.n + place.c * m.cx - place.s * m.cy
			place.mw = place.w + place.s * m.cx + place.c * m.cy
			place.reach = m.reach * scale
			place.kind = ns.KINDS and ns.KINDS[raw[i]]
			place.town = place.reach > LARGE and not place.kind
			mp.list[#mp.list + 1] = place
			n0, n1 = min(n0, place.mn - place.reach), max(n1, place.mn + place.reach)
			w0, w1 = min(w0, place.mw - place.reach), max(w1, place.mw + place.reach)
		end
	end
	for index in pairs(mp.tiles or {}) do
		local tx, ty = index % 64, floor(index / 64)
		n0, n1 = min(n0, EDGE - (ty + 1) * TILE), max(n1, EDGE - ty * TILE)
		w0, w1 = min(w0, EDGE - (tx + 1) * TILE), max(w1, EDGE - tx * TILE)
	end
	mp.n0, mp.n1, mp.w0, mp.w1 = n0, n1, w0, w1
	if mp.fit then
		local n, w, reach = mp.fit[1], mp.fit[2], mp.fit[3] / 2
		local function Near(rn, rw) return abs(rn - n) < reach and abs(rw - w) < reach end
		local own, parts = ns.DUNGEON_OPENS[id], ns.DUNGEON_PARTS[id]
		mp.half = own and own.ground == 'half' or nil
		if parts then
			mp.parts = {}
			local all = { huge, -huge, huge, -huge }
			for _, one in ipairs(parts) do
				local box = Box(mp, one.Has, one.model and { [one.model] = true })
				if box then
					mp.parts[#mp.parts + 1] = { name = one.name, side = one.side, least = one.least, most = one.most, model = one.model, Has = one.Has, fit = Fits(box), box = box }
					all = { min(all[1], box[1]), max(all[2], box[2]), min(all[3], box[3]), max(all[4], box[4]) }
				end
			end
			mp.fit = Fits(all)
		else
			local box, area = Box(mp, not own and Near or nil, own and own.models)
			mp.open = not own and mp.tiles ~= nil and area < OPEN * mp.fit[3] ^ 2
			mp.fit = box and not mp.open and Fits(box) or { n, w, 2 * reach, reach, reach }
		end
	end
	mp.places = nil
	return mp
end

-- The ground under a map: a dungeon's own, or the continent's (Tiles.lua).
local grounds
local function Ground(mp)
	if mp.tiles then return mp.tiles end
	if not grounds then
		grounds = {}
		for _, c in ipairs(ns.TILES or {}) do grounds[c.map] = c.tiles end
	end
	return grounds[mp.id]
end

-- The model standing at a place of a map (north, west), and its number there: the one with a picture
-- over that place, or within `slack` yards of it; the smallest such, where a house stands in a town.
-- (looked for among those near only: a continent has some thousands. Each square of it knows the numbers of those that come
-- within ROOM yards of it, in order)
local SQUARE, ROOM = 400, 40
local NOBODY = {}
local function NearTo(mp, north, west)
	local grid = mp.grid
	if not grid then
		grid = {}
		mp.grid = grid
		for index, place in ipairs(mp.list) do
			local far = place.reach + ROOM
			for i = floor((place.mn - far) / SQUARE), floor((place.mn + far) / SQUARE) do
				for j = floor((place.mw - far) / SQUARE), floor((place.mw + far) / SQUARE) do
					local key = i * 4096 + j
					local cell = grid[key] or {}
					grid[key] = cell
					cell[#cell + 1] = index
				end
			end
		end
	end
	return grid[floor(north / SQUARE) * 4096 + floor(west / SQUARE)] or NOBODY
end
local function At(mp, north, west, slack)
	local best, bestIndex
	slack = min(slack, ROOM)
	for _, index in ipairs(NearTo(mp, north, west)) do
		local place = mp.list[index]
		local dn, dw = north - place.mn, west - place.mw
		local far = place.reach + slack
		if dn * dn + dw * dw <= far * far and not (best and best.reach <= place.reach) then
			local m, s2 = place.model, place.scale * place.scale
			dn, dw = north - place.n, west - place.w
			local x, y = (place.c * dn + place.s * dw) / s2, (place.c * dw - place.s * dn) / s2
			for i = 0, m.n - 1 do
				local px, py = m[i * PER + 2], m[i * PER + 3]
				if x >= px - slack and x <= px + m[i * PER + 4] + slack and y >= py - slack and y <= py + m[i * PER + 5] + slack then
					best, bestIndex = place, index
					break
				end
			end
		end
	end
	return best, bestIndex
end

-- The pictures of a map that lie over a place (north, west), by the key they are drawn under: fn(key, the model's place,
-- the picture's number, its layer).
local function EachOver(mp, north, west, fn)
	for index, place in ipairs(mp.list) do
		local dn, dw = north - place.mn, west - place.mw
		if dn * dn + dw * dw <= place.reach ^ 2 then
			local m, s2 = place.model, place.scale * place.scale
			dn, dw = north - place.n, west - place.w
			local x, y = (place.c * dn + place.s * dw) / s2, (place.c * dw - place.s * dn) / s2
			for i = 0, m.n - 1 do
				local px, py = m[i * PER + 2], m[i * PER + 3]
				if x >= px and x <= px + m[i * PER + 4] and y >= py and y <= py + m[i * PER + 5] then fn(index * 4096 + i, place, i, m[i * PER + 7]) end
			end
		end
	end
end

-- How many floors a map has: those of the building it is of, or of the model with most. (Of a dungeon in parts, each
-- its own model: those of the part it is on, and none for the whole.)
local function Many(mp, place, part)
	local most = 1
	for _, one in ipairs(place and { place } or mp.list) do
		if not (mp.parts and mp.parts[1].model) or part and one.id == part.model then most = max(most, (select(2, ns.FloorsOf(one.model)))) end
	end
	return most
end

---------------------------------------------------------------------------
-- A map to show (what Flat.lua is given: ns.FlatShow)
---------------------------------------------------------------------------
-- inside: the map's models and ground; cn, cw: the place at the middle of the picture (north, west);
-- k: points a yard (worked out from span, the yards to fit, when it is first laid out); floor: the
-- one drawn over the others (nil: all alike); floors: how many there are. For a place out in the
-- world, map is its continent, and Flat.lua's wx0 to wy1 are kept as the picture's edges, so the marks
-- are laid on it as on a city's map.
-- Whether a place the game gives is one of this dungeon's map (and not somewhere its rooms are not,
-- should the game count its places another way than the map does).
local function Within(mp, north, west)
	return north >= mp.n0 - EDGES and north <= mp.n1 + EDGES and west >= mp.w0 - EDGES and west <= mp.w1 + EDGES
end

local function InPart(part, north, west)
	local box = part.box
	return north > box[1] and north < box[2] and west > box[3] and west < box[4] and (not part.Has or part.Has(north, west))
end

-- Where the game says you are, when that is in this map's dungeon: north, west, true. Nil, nil, false
-- while you are in that dungeon and the game does not say where; nothing while you are somewhere else.
local function Here(mp)
	local land, north, west = ns.UnitGround('player')
	if land == mp.id then return north, west, true end
	if IsInInstance and IsInInstance() and GetInstanceInfo then
		local got = select(8, GetInstanceInfo())
		if Plain(got) and got == mp.id then return nil, nil, false end
	end
	return nil
end

-- A dungeon's, with where you are in it (north, west) where the game says: the map then keeps you in
-- its middle (d.follow), and a large dungeon is opened round you and not whole.
local function Dungeon(id, north, west)
	local mp = Map(id)
	if not (mp and mp.fit) or G.continents[id] then return nil end
	local d = { ui = 'inside:' .. id, inside = mp, name = mp.name, parts = mp.parts, fit = mp.fit }
	d.unplaced = select(3, Here(mp)) == false
	if north and Within(mp, north, west) then
		d.follow, d.north, d.west = true, north, west
	else
		-- (not said, but you showed the map which room you are in: opened round it)
		north, west = nil, nil
		if ns.RoomNow then north, west = ns.RoomNow(mp) end
		d.near = north ~= nil
	end
	if north then
		-- (in a part of it: that part's map, as large as it would be were it all there is)
		for _, part in ipairs(mp.parts or {}) do
			if not d.part and InPart(part, north, west) then d.part = part end
		end
		if (d.part or d).fit[3] > AROUND then d.cn, d.cw, d.k, d.span = north, west, nil, AROUND end
	end
	d.floors = Many(mp, nil, d.part)
	return d
end

-- A building's map is of this one of the models.
local function Of(d, place, index)
	d.kind = place.town and 'town' or 'house'
	d.ui, d.index, d.floors, d.floor = 'inside:' .. d.inside.id .. ':' .. index, index, Many(d.inside, place), nil
	d.fit, d.most = { place.mn, place.mw, place.reach * 2.4, place.reach * 1.2, place.reach * 1.2 }, ROOMY
end
local function Building(mp, place, index, name, north, west)
	local d = { inside = mp, map = mp.id, name = name }
	Of(d, place, index)
	if d.kind == 'town' and north then d.cn, d.cw, d.k, d.fit, d.most = north, west, OPENS, nil, nil end
	return d
end
-- The land's map that is up is of this one of its buildings from now on (none: of the ground).
local function Enter(d, index)
	if index then
		Of(d, d.inside.list[index], index)
	else
		d.kind, d.ui, d.index, d.floors, d.floor, d.fit, d.most = 'ground', 'ground:' .. d.map, nil, 1, nil, nil, nil
	end
	d.over, d.floorPicked, d.fitted = nil, nil, nil
	Marks.AllChanged()
end

local function ZoneWords()
	local words = GetMinimapZoneText and GetMinimapZoneText()
	if Plain(words) and type(words) == 'string' and words ~= '' then return words end
	return 'Inside'
end

-- The map for where you are: of the dungeon you are in, or of the building you are inside. Nil out in
-- the open, and where the game has no pictures.
function ns.InsideMine()
	local id, north, west = ns.UnitGround('player')
	if not id and IsInInstance and IsInInstance() and GetInstanceInfo then
		-- (inside a dungeon many game clients do not say where you are, only which it is)
		local got = select(8, GetInstanceInfo())
		if Plain(got) and type(got) == 'number' then id = got end
	end
	if not id then return nil end
	if not G.continents[id] then return Dungeon(id, north, west) end
	if not (north and IsIndoors and IsIndoors()) then return nil end
	local mp = Map(id)
	local place, index = nil, nil
	if mp then place, index = At(mp, north, west, 2) end
	if not place then return nil end
	local d = Building(mp, place, index, ZoneWords(), north, west)
	d.follow = true
	return d
end

-- How many points a yard is at the middle of the globe.
local function Same() return G.look.r * FRONT / RW end
-- Zooming in on the globe past as close as it goes: the ground there from closer, with the place under the pointer (p; x, y
-- in the picture) left where it is. Over a building with rooms it is that building's map; else the land's own, with all the
-- houses on it alike. False where there is no picture of the ground (the open sea).
function ns.InsideAt(p, x, y)
	if not p then return false end
	local map, north, west = Marks.Place(p)
	local mp = map and Map(map)
	local place, index = nil, nil
	if mp then place, index = At(mp, north, west, NEAR) end
	local _, zone = G.ZoneAt(p)
	local name = zone and G.ZoneName(zone) or mp and mp.name
	local d
	if place then
		d = Building(mp, place, index, name)
	elseif mp and Ground(mp) and Ground(mp)[floor((EDGE - north) / TILE) * 64 + floor((EDGE - west) / TILE)] then
		d = { inside = mp, map = map, name = name, least = Same() / STEP * 1.001 }
		Enter(d)
	else
		return false
	end
	-- (as large as the globe has it, and one notch closer from there, on the same place)
	d.k, d.fit, d.most = Same(), nil, nil
	d.cn, d.cw = north - (y or 0) / d.k, west + (x or 0) / d.k
	-- (you in the middle of the globe are kept in the middle here, as you walk; not where it is a house you are not in)
	local land, n, w = ns.UnitGround('player')
	d.follow = land == map and index == (ns.HouseNow and ns.HouseNow(map)) and max(abs(n - d.cn), abs(w - d.cw)) * d.k < BYME or nil
	if not ns.FlatShow(d, false) then return false end
	ns.FlatOn()                        -- (laid out)
	ns.FlatWheel(1, x or 0, y or 0)
	return true
end

-- The map of one of a land's buildings, by its number there: from the globe, or gone on to from the one that is up.
function ns.InsideShow(land, index)
	local d = ns.FlatNow()
	if d and d.map == land and d.inside then return ns.InsideHouse(index) end
	local mp = Map(land)
	local place = mp and mp.list[index]
	if not place then return false end
	local p = Marks.Where(land, place.mn, place.mw)
	local _, zone = G.ZoneAt(p)
	return ns.FlatShow(Building(mp, place, index, zone and G.ZoneName(zone) or mp.name), false)
end

-- A dungeon's map by the game's number for it.
function ns.InsideOpen(id)
	local d = Dungeon(id)
	return d and ns.FlatShow(d, false) or false
end

-- A dungeon by its name, as the journal or a mark on the map has it ("The Deadmines" for "Deadmines",
-- "The Stockade" for "Stormwind Stockade"): its number, or nil.
local named
local ALSO = { templeofatalhakkar = 109, templeofahnqiraj = 531 }
local Bare = ns.BareName
ns.InsideMapOf, ns.InsideRoomAt, ns.InsideEachOver, ns.InsideHere = Map, At, EachOver, Here
function ns.InsideNamed(name)
	if type(name) ~= 'string' or name == '' then return nil end
	if not named then
		named = {}
		for id, mp in pairs(ROOMS.maps) do
			-- (two of a name, Naxxramas the raid and the dungeon: the lower number, the one the old world has)
			local key = Bare(mp.name)
			if mp.fit and (not named[key] or id < named[key]) then named[key] = id end
		end
		for key, id in pairs(ALSO) do
			if ROOMS.maps[id] then named[key] = id end
		end
	end
	local key = Bare(name)
	if named[key] then return named[key] end
	if #key < 6 then return nil end
	local found
	for other, id in pairs(named) do
		if #other >= 6 and (other:find(key, 1, true) or key:find(other, 1, true)) and (not found or id < found) then found = id end
	end
	return found
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------
local back, note
local ground, groundUsed = {}, 0
local rooms, spare, pass, roomsShown, faint = {}, {}, 0, 0, 0

-- A picture of the map in one of LOOKS.
local function Dress(t, name)
	if t.globeInk == name then return end
	t.globeInk = name
	local c = LOOKS[name]
	if t.SetDesaturated then t:SetDesaturated(c[5] or false) end
	t:SetVertexColor(c[1], c[2], c[3], c[4])
end

-- Where a dungeon's own ground ends, what is behind the map comes up over it, so that it has no hard edge: along
-- a side with no ground past it, a strip going from all of that colour at the edge to none, EDGE_IN yards in.
local strips, stripsUsed = {}, 0
local SIDES = { { 0, -1, 'TOP', 'BOTTOM' }, { 0, 1, 'BOTTOM', 'TOP' }, { -1, 0, 'LEFT', 'RIGHT' }, { 1, 0, 'RIGHT', 'LEFT' } }
local function Ends(view, tiles, tx, ty, over, k, ink)
	local c = ink and PAPER or BACK
	for i, side in ipairs(SIDES) do
		local on = tiles[(ty + side[2]) * 64 + tx + side[1]]
		if not on and CreateColor then
			stripsUsed = stripsUsed + 1
			local t = strips[stripsUsed]
			if not t then
				t = ns.FlatFloor():CreateTexture(nil, 'BACKGROUND')
				t:SetDrawLayer('BACKGROUND', -6)
				t:SetTexture('Interface\\Buttons\\WHITE8x8')
				strips[stripsUsed] = t
			end
			local key = (ink and 4 or 0) + i
			if t.globeInk ~= key then
				t.globeInk = key
				-- (a gradient's first colour is its left, or its bottom)
				local all, none = CreateColor(c[1], c[2], c[3], 1), CreateColor(c[1], c[2], c[3], 0)
				local first = i == 2 or i == 3
				t:SetGradient(i <= 2 and 'VERTICAL' or 'HORIZONTAL', first and all or none, first and none or all)
			end
			t:ClearAllPoints()
			local wide = i <= 2
			t:SetPoint(side[3] .. (wide and 'LEFT' or ''), over, side[3] .. (wide and 'LEFT' or ''), 0, 0)
			if wide then t:SetSize(TILE * k, EDGE_IN * k) else t:SetSize(EDGE_IN * k, TILE * k) end
			t:Show()
		end
	end
end

-- A box (Fits) laid in the picture of vw by vh: what is at the picture's middle then (north, west), and how many points a
-- yard. In the free part of the picture: where it would lie under the scroll in the corner, beside that or below it.
local function Fit(d, fit, vw, vh)
	local most = d.most or NEAREST
	local function Yard(w, h) return max(d.map and FARTHEST or 0, min(most, w * FILLS / (2 * fit[5]), h * FILLS / (2 * fit[4]))) end
	local k, ox, oy = Yard(vw, vh), 0, 0
	local wide, high = 0, 0
	if ns.CornerBox then wide, high = ns.CornerBox() end
	if fit[5] * k > vw / 2 - wide and fit[4] * k > vh / 2 - high then
		local beside, below = Yard(vw - wide, vh), Yard(vw - COLUMN, vh - high)
		if beside >= below then
			k, ox = beside, wide / 2
		else
			k, ox, oy = below, COLUMN / 2, -high / 2
		end
	elseif (d.floors or 1) > 1 and fit[5] * k > vw / 2 - COLUMN then
		k, ox = Yard(vw - COLUMN, vh), COLUMN / 2
	end
	return fit[1] - oy / k, fit[2] + ox / k, k
end

-- The map laid in the picture (vw by vh): the ground's pictures as they lie, then each room's picture
-- with its four corners moved to where they are seen, as the globe moves its own (a model stands turned).
function ns.InsideLay(d, view, canvas, vw, vh)
	local mp = d.inside
	-- (the picture made larger or smaller: fitted to it again, unless you have moved or zoomed it)
	-- (or What Is Here opened or closed beside it)
	local wide, high = 0, 0
	if ns.CornerBox then wide, high = ns.CornerBox() end
	if d.fitted and d.w and (d.w ~= vw or d.h ~= vh or d.cornerWide ~= wide or d.cornerHigh ~= high) then d.k, d.least, d.go = nil, nil, nil end
	d.cornerWide, d.cornerHigh = wide, high
	if not d.k then
		d.fitted = true
		if d.span then
			d.k = max(FARTHEST, min(NEAREST, min(vw, vh) * FILLS / d.span))
		else
			d.cn, d.cw, d.k = Fit(d, (d.part or d).fit, vw, vh)
		end
	end
	if not d.least then
		-- (how far out it goes: to all the map has, for a dungeon; then, one step further, back to the globe)
		local all = d.map and FARTHEST or min(vw, vh) * FILLS / max(mp.n1 - mp.n0, mp.w1 - mp.w0, 1)
		if not d.map then all = min(all, (select(3, Fit(d, mp.fit, vw, vh)))) end
		d.least = min(all, d.k) / STEP * 1.001
	end
	local k = d.k
	local hn, hw = vh / 2 / k, vw / 2 / k
	d.w, d.h, d.cu, d.cv, d.moved = vw, vh, 0.5, 0.5, nil     -- (as Flat.lua has it: this map is as large as the picture)
	d.wx0, d.wy0, d.wx1, d.wy1 = d.cn + hn, d.cw + hw, d.cn - hn, d.cw - hw
	d.r = k * RW / FRONT
	if d.map then
		-- (the globe is kept turned to the same place: what asks for the zone at its middle is answered
		-- for here, and the globe is there already when the map is left)
		local p = Marks.Where(d.map, d.cn, d.cw)
		if p then ns.LookToward(p) end
	end
	ns.RoomsLay(d, view, canvas, vw, vh)
end

-- The ground and the houses of a land in the picture. d: inside (the land's map), cn, cw (what is at the picture's middle),
-- k (points a yard), wx0, wy0, wx1, wy1 (what is at its edges); of a dungeon or a house also floor, index and over. A
-- city's own map is laid so as well, seen from above (Flat.lua).
function ns.RoomsLay(d, view, canvas, vw, vh)
	local mp, k = d.inside, d.k
	local hn, hw = vh / 2 / k, vw / 2 / k
	-- (only a dungeon's map is ink: the land and its houses keep the colours the globe has them in, which
	-- this map goes on from as you zoom in)
	local paper = ns.Get('globeStyle') ~= 'minimap'
	local ink = paper and not d.map
	d.ink = ink
	local under = ns.FlatFloor()
	if not back then
		back = under:CreateTexture(nil, 'BACKGROUND')
		back:SetDrawLayer('BACKGROUND', -8)
		back:SetAllPoints(view)
	end
	if back.globeInk ~= paper then
		back.globeInk = paper
		local colour = paper and PAPER or BACK
		back:SetColorTexture(colour[1], colour[2], colour[3], 1)
	end
	back:Show()

	local before, stripsBefore = groundUsed, stripsUsed
	groundUsed, stripsUsed = 0, 0
	local tiles = Ground(mp)
	-- (the open land is as clear as on the globe; round a house, and in a city, quieter)
	local lies = ((mp.open or d.map and not d.index and not d.across) and 'open ground' or (mp.half or d.map) and 'half ground' or 'ground') .. (ink and ' ink' or '')
	local tx0, tx1 = floor((EDGE - d.wy0) / TILE), floor((EDGE - d.wy1) / TILE)
	local ty0, ty1 = floor((EDGE - d.wx0) / TILE), floor((EDGE - d.wx1) / TILE)
	if tiles and (tx1 - tx0 + 1) * (ty1 - ty0 + 1) <= 144 then
		for ty = max(0, ty0), min(63, ty1) do
			for tx = max(0, tx0), min(63, tx1) do
				local fdid = tiles[ty * 64 + tx]
				if fdid then
					groundUsed = groundUsed + 1
					local t = ground[groundUsed]
					if not t then
						t = under:CreateTexture(nil, 'BACKGROUND')
						t:SetDrawLayer('BACKGROUND', -7)
						ground[groundUsed] = t
					end
					if t.globeFile ~= fdid then
						t.globeFile = fdid
						t:SetTexture(fdid)
					end
					t:SetSize(TILE * k, TILE * k)
					t:ClearAllPoints()
					t:SetPoint('TOPLEFT', view, 'CENTER', (d.cw - (EDGE - tx * TILE)) * k, ((EDGE - ty * TILE) - d.cn) * k)
					Dress(t, lies)
					if not d.map then Ends(view, tiles, tx, ty, t, k, ink) end
					t:Show()
				end
			end
		end
	end
	for i = groundUsed + 1, before do ground[i]:Hide() end
	for i = stripsUsed + 1, stripsBefore do strips[i]:Hide() end

	pass = pass + 1
	roomsShown, faint = 0, 0
	local been = not d.map and ns.Been and ns.Been(mp.id) or nil
	local seen, unseen, other = ink and 'ink' or 'plain', ink and 'light ink' or 'dark', ink and 'faint ink' or 'faint'
	local right, top = vw / 2, vh / 2
	for index, place in ipairs(mp.list) do
		if abs(place.mn - d.cn) <= hn + place.reach and abs(place.mw - d.cw) <= hw + place.reach then
			local m = place.model
			local c, s = place.c * k, place.s * k
			local ox, oy = (d.cw - place.w) * k, (place.n - d.cn) * k
			-- (a floor picked: the others are under it, faint. Out in the world that is the building's own)
			local steps, stories = nil, 1
			if d.floor and (not d.index or d.index == index) then steps, stories = ns.FloorsOf(m) end
			local mine = steps and min(d.floor, stories)
			for i = 0, m.n - 1 do
				local at = i * PER
				local x, y, w, h = m[at + 2], m[at + 3], m[at + 4], m[at + 5]
				-- (its lower left corner, then along its width and up its height)
				local x2, y2 = ox - (s * x + c * y), oy + (c * x - s * y)
				local x4, y4 = x2 - s * w, y2 + c * w
				local x1, y1 = x2 - c * h, y2 - s * h
				local x3, y3 = x4 - c * h, y4 - s * h
				if max(x1, x2, x3, x4) >= -right and min(x1, x2, x3, x4) <= right
					and max(y1, y2, y3, y4) >= -top and min(y1, y2, y3, y4) <= top then
					local key = index * 4096 + i
					local t = rooms[key]
					if not t then
						t = spare[#spare]
						if t then
							spare[#spare] = nil
						else
							t = canvas:CreateTexture(nil, 'BACKGROUND')
							if t.SetSnapToPixelGrid then
								t:SetSnapToPixelGrid(false)
								t:SetTexelSnappingBias(0)
							end
							-- (it rests on the whole picture; only its corners are moved)
							t:SetPoint('TOPLEFT', canvas, 'TOPLEFT', 0, 0)
							t:SetSize(VIEW, VIEW)
							t:SetBlendMode('BLEND')             -- (a room's picture is see-through where the room is not)
						end
						rooms[key] = t
						t:SetTexture(m[at + 1])
						t.globeLayer = nil
						t:Show()
					end
					t.globePass = pass
					local under = steps and steps[i] ~= mine or false
					local layer = steps and not under and 'BORDER' or 'BACKGROUND'
					if t.globeLayer ~= layer then
						t.globeLayer = layer
						t:SetDrawLayer(layer, min(7, m[at + 7] - 8))        -- (the higher room over the lower)
					end
					Dress(t, under and other or d.index and d.index ~= index and (d.over == index and 'lit' or 'beside') or been and not been[key] and unseen or seen)
					if under then faint = faint + 1 end
					t:SetVertexOffset(1, x1 + half, y1 - half)
					t:SetVertexOffset(2, x2 + half, y2 + half)
					t:SetVertexOffset(3, x3 - half, y3 - half)
					t:SetVertexOffset(4, x4 - half, y4 + half)
					roomsShown = roomsShown + 1
				end
			end
		end
	end
	for key, t in pairs(rooms) do
		if t.globePass ~= pass then
			t:Hide()
			rooms[key] = nil
			spare[#spare + 1] = t
		end
	end
end

function ns.InsideClear()
	if back then back:Hide() end
	for i = 1, groundUsed do ground[i]:Hide() end
	for i = 1, stripsUsed do strips[i]:Hide() end
	groundUsed, stripsUsed = 0, 0
	for key, t in pairs(rooms) do
		t:Hide()
		rooms[key] = nil
		spare[#spare + 1] = t
	end
	roomsShown = 0
	ns.FloorsHide()
	if note then note:Hide() end
end

-- A place in the map's dungeon (north, west) as a point of the picture; nil off it.
function ns.InsidePoint(d, north, west, any)
	if not (d.w and d.k) then return nil end
	local x, y = (d.cw - west) * d.k, (north - d.cn) * d.k
	if not any and (abs(x) > d.w / 2 or abs(y) > d.h / 2) then return nil end
	return x, y
end

-- The place at x, y of the picture (north, west), and where you are, on such a map.
function ns.InsidePlace(x, y)
	local d = ns.FlatNow()
	if not (d and d.inside and d.k) then return nil end
	return d.cn + y / d.k, d.cw - x / d.k
end
-- (the same, where something can be put or stood on: in a room or at its walls, or anywhere under an open sky; else nil)
local SLACK = 6
function ns.InsideSpot(x, y)
	local north, west = ns.InsidePlace(x, y)
	local mp = north and ns.FlatNow().inside
	if mp and (mp.open or At(mp, north, west, SLACK)) then return north, west end
	return nil
end
function ns.InsideMe()
	local d = ns.FlatNow()
	if not (d and d.inside) then return nil end
	return Here(d.inside)
end

-- What the game gave in the dungeon you were last in is kept with the saved data (instancePlace: the
-- map, whether it gave a place, the place to the yard, and whether a room's picture is there), so it
-- can be read afterwards whether this game gives a place inside a dungeon, and whether the rooms lie
-- where it says you stand.
local function Keep(mp, north, west, given)
	local kept = ns.Kept()
	local was = kept.instancePlace
	if type(was) ~= 'table' then
		was = {}
		kept.instancePlace = was
	end
	local n, w = north and floor(north + 0.5) or nil, west and floor(west + 0.5) or nil
	if was.map == mp.id and was.given == given and was.north == n and was.west == w then return end
	was.map, was.given, was.north, was.west = mp.id, given, n, w
	was.on = nil
	if north then was.on = At(mp, north, west, 3) ~= nil end
end

-- The words under a dungeon's name while you are in it and the game does not say where.
local function Say(d, given, view)
	d.unplaced = given == false
	-- (with the scroll there, it says so: ns.FlatWord)
	if given ~= false or ns.CartoucheHigh() then
		if note then note:Hide() end
		return
	end
	if not note then
		if not view then return end
		note = view:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		note:SetPoint('TOP', G.ZoneText(), 'BOTTOM', 0, -4)
		note:SetText(NO_PLACE)
	end
	if note.globeInk ~= d.ink then
		note.globeInk = d.ink
		if d.ink then
			note:SetTextColor(WORDS[1], WORDS[2], WORDS[3])
			note:SetShadowColor(0, 0, 0, 0)
		else
			note:SetTextColor(1, 1, 1)
			note:SetShadowColor(0, 0, 0, 1)
		end
	end
	note:Show()
end

-- The last line on the scroll of such a map (Chart.lua).
function ns.FlatWord(d) return d.unplaced and (ns.RoomName(d.inside) or 'Your place is not given') or '' end

-- You, in the dungeon whose map is up: the words where the game gives no place, and what it gave kept.
local function Look(d, view)
	if d.map then return nil end
	local north, west, given = Here(d.inside)
	Say(d, given, view)
	if given ~= nil then Keep(d.inside, north, west, given) end
	return north, west
end

function ns.InsidePaint(d, view)
	Look(d, view)
	ns.FloorsPaint(d.floors, d.floor)
end

---------------------------------------------------------------------------
-- Moving about it
---------------------------------------------------------------------------
local function Now()
	local d = ns.FlatNow()
	return d and d.inside and d.w and d or nil
end

local function Changed(d)
	local mp = d.inside
	if not d.map then
		-- (a dungeon's map is not dragged away from the dungeon)
		d.cn, d.cw = max(mp.n0, min(mp.n1, d.cn)), max(mp.w0, min(mp.w1, d.cw))
	end
	d.moved = true
	G.Changed()
end

-- The map is to stay where it is put now (moved by hand, or brought to a place): it goes with you no more.
local function Stay(d) d.follow, d.near, d.guessed, d.go, d.fitted, d.aim = nil, nil, nil, nil, nil, nil end

-- The floor drawn over the others (nil: all alike). By a step up (1) or down (-1): from all to the lowest and up to
-- the highest, then all again; or the other way.
-- by: not picked by hand, but as you go (FloorNow.lua).
function ns.InsideFloorTo(floor, by)
	local d = Now()
	if not d or d.floors < 2 then return false end
	d.floor = floor
	if not by then d.floorPicked = true end
	Changed(d)
	ns.FloorsPaint(d.floors, floor)
	return true
end
function ns.InsideFloor(step)
	local d = Now()
	if not d or d.floors < 2 then return false end
	local to = ((d.floor or 0) + step) % (d.floors + 1)
	return ns.InsideFloorTo(to > 0 and to or nil)
end

-- The map brought to a box of the dungeon (Fits), in a moment; at once with Reduce Motion.
local GOES = 0.35                     -- seconds
local SMALLEST = 0.4                  -- a house gone to from next door takes up at least this much of what it would, opened by itself
-- spot: a place and not a box: it comes to the picture's very middle, where the cross of keys and gamepad is. as: so many
-- points a yard, whatever the box would need.
local function Go(d, fit, spot, as)
	local north, west, k = Fit(d, fit, d.w, d.h)
	k = as or k
	if spot then north, west = fit[1], fit[2] end
	Stay(d)
	d.span, d.fitted = nil, true
	if ns.Still() then
		d.cn, d.cw, d.k = north, west, k
	else
		d.go = { t = 0, d.cn, d.cw, d.k, north, west, k }
	end
	Changed(d)
end
ns.GlobeOn('frame', function(elapsed)
	local d = Now()
	local go = d and d.go
	if not go then return end
	go.t = min(1, go.t + (elapsed or 0) / GOES)
	if d.follow then
		-- (to you, who walk on meanwhile)
		local land, north, west = ns.UnitGround('player')
		if land == d.inside.id then go[4], go[5] = north, west end
	end
	local s = G.Smooth(0, 1, go.t)
	-- (the zoom grows by the same share each moment, and the place goes with it, so that it is one move)
	local k = go[3] * (go[6] / go[3]) ^ s
	local far = abs(go[6] / go[3] - 1) > 0.01 and (1 / go[3] - 1 / k) / (1 / go[3] - 1 / go[6]) or s
	d.k, d.cn, d.cw = k, go[1] + (go[4] - go[1]) * far, go[2] + (go[5] - go[2]) * far
	if go.t >= 1 then d.go = nil end
	Changed(d)
end)

-- The map brought to a place in the dungeon, with so many yards round it (none: as much as is in the picture now).
function ns.InsideGo(north, west, round)
	local d = Now()
	if not d then return false end
	round = round and min(round, d.inside.fit and d.inside.fit[3] or round) or min(d.w, d.h) * FILLS / d.k
	Go(d, { north, west, round, round / 2, round / 2 }, true)
	d.fitted = nil
	return true
end

-- A part of a dungeon (nil: the whole of it).
function ns.InsidePart(part)
	local d = Now()
	if not (d and d.parts) or d.part == part then return false end
	d.part, d.floor = part, nil
	d.floors = Many(d.inside, nil, part)
	Marks.AllChanged()                 -- (another map, for what is marked on it)
	Go(d, (part or d).fit)
	return true
end
-- Next door: the building's map that is up is another's from now on. As close as before, where that house is all in the
-- picture then and not lost in it.
function ns.InsideHouse(index)
	local d = Now()
	local place = d and d.map and d.inside.list[index]
	if not place or index == d.index or place.town then return false end
	Enter(d, index)
	d.least = nil
	local k = select(3, Fit(d, d.fit, d.w, d.h))
	Go(d, d.fit, true, max(k * SMALLEST, min(k, d.k)))
	return true
end
-- The house the pointer is on, on the map of another: it is lit.
function ns.InsideOver(index)
	local d = Now()
	if not d or d.over == index then return end
	local look = { 'lit', 'beside' }
	for i, one in pairs({ index or false, d.over or false }) do
		local place = one and d.inside.list[one]
		for n = 0, place and place.model.n - 1 or -1 do
			local t = rooms[one * 4096 + n]
			if t then Dress(t, look[i]) end
		end
	end
	d.over = index
end
-- Going back, from a part: the whole dungeon. False where there is nothing on this map to go back to.
function ns.InsideOut() return Now() ~= nil and Now().part ~= nil and ns.InsidePart(nil) end

-- The parts of a dungeon, named on the map of the whole of it: a press on one, its rooms too, goes to it.
local function PartAt(d, north, west)
	for _, part in ipairs(d.parts) do if InPart(part, north, west) then return part end end
end
local function InParts()
	local d = Now()
	return d and d.parts and not d.part and d or nil
end
Marks.Source('parts', {
	order = 30, plain = true,
	Key = function() return InParts() and InParts().ui end,
	Shown = function() return InParts() ~= nil end,
	Fill = function(mark)
		local d = InParts()
		for _, part in ipairs(d and d.parts or {}) do
			mark({ on = d.ui, u = part.fit[1], v = part.fit[2], icon = Marks.Icon('place'), size = 22, rank = 90, keep = true, nofar = true,
				name = part.side and part.name .. ' (' .. part.side .. ')' or part.name, words = part.side and part.side .. ': ' .. part.name or part.name,
				keepWords = true, what = ('Part of %s, about levels %d-%d'):format(d.name, part.least, part.most),
				does = 'open its map', click = function() ns.InsidePart(part) end })
		end
	end,
	Press = function(button, x, y, byKey)
		local d = InParts()
		if button ~= 'LeftButton' or not d then return false end
		if byKey then x, y = 0, 0 end
		local part = PartAt(d, ns.InsidePlace(x, y))
		return part and ns.InsidePart(part) or false
	end,
})

-- Whether the part of the dungeon its map opens on is all in the picture: it is then left lying still.
local function Whole(d)
	local fit = (d.part or d).fit
	return fit ~= nil and d.k <= select(3, Fit(d, fit, d.w, d.h)) + 1e-6
end

-- The map that goes with you comes to where you are, as close as it is.
local function To(d, north, west)
	Go(d, { north, west, 1, 1, 1 }, true, d.k)
	d.fitted, d.follow = nil, true
end

-- Closer to what the wheel asks for, by this share of what is left.
local function Zoom(d, share)
	local aim = d.aim
	local left = math.log(aim.k / d.k)
	d.k = d.k * math.exp(left * share)
	if abs(left * (1 - share)) < 0.002 then d.k, d.aim = aim.k, nil end
	d.cn, d.cw = aim.north - aim.y / d.k, aim.west + aim.x / d.k
	Changed(d)
end

-- The wheel: closer or further, with what is under the pointer (x, y) left there. Zoomed out past all
-- there is, the map is left. False while no such map is up (the wheel is then Flat.lua's, or the globe's).
function ns.InsideWheel(delta, x, y)
	local d = Now()
	if not d then return false end
	if d.floors > 1 and IsControlKeyDown and IsControlKeyDown() then return ns.InsideFloor(delta > 0 and 1 or -1) end
	local k = (d.aim and d.aim.k or d.k) * (delta > 0 and STEP or 1 / STEP)
	if k < d.least then
		ns.FlatClose()
		return true
	end
	k = min(NEAREST, k)
	-- (a map that goes with you is zoomed about you, wherever the pointer is)
	if d.follow and (d.map or not Whole(d)) then
		local land, north, west = ns.UnitGround('player')
		if land == d.inside.id then x, y = (d.cw - west) * d.k, (north - d.cn) * d.k end
	end
	-- (eased, as the globe's own zoom is; at once with Reduce Motion)
	d.go, d.fitted = nil, nil
	d.aim = { k = k, north = d.cn + y / d.k, west = d.cw - x / d.k, x = x, y = y }
	if ns.Still() then Zoom(d, 1) end
	return true
end
ns.GlobeOn('frame', function(elapsed)
	local d = Now()
	if d and d.aim then Zoom(d, min(1, (elapsed or 0) * 12)) end
end)

-- A drag: the map goes with the pointer.
function ns.InsideDrag(dx, dy)
	local d = Now()
	if not d or (dx == 0 and dy == 0) then return false end
	d.cw, d.cn = d.cw + dx / d.k, d.cn - dy / d.k
	Stay(d)
	Changed(d)
	return true
end

-- The keys or a stick held (each -1 to 1: across, up, closer), for this long.
function ns.InsideKeys(tx, ty, tz, elapsed)
	local d = Now()
	if not d then return false end
	if tx == 0 and ty == 0 and tz == 0 then return true end
	d.go, d.fitted, d.aim = nil, nil, nil
	if tz ~= 0 then
		local k = d.k * math.exp(tz * KEY_ZOOM * elapsed)
		if k < d.least then
			if tz < -0.5 then ns.FlatClose() end
			return true
		end
		d.k = min(NEAREST, k)
	end
	d.cw, d.cn = d.cw - tx * KEY_PAN * elapsed / d.k, d.cn + ty * KEY_PAN * elapsed / d.k
	if tx ~= 0 or ty ~= 0 then Stay(d) end
	Changed(d)
	return true
end

---------------------------------------------------------------------------
-- Following you
---------------------------------------------------------------------------
-- While the map of the dungeon you are in is up and has not been moved by hand, you are kept in its middle, unless the whole
-- dungeon is in the picture anyway. So with the land from close up: in and out of its houses, whose map it is while you are
-- in one; but a house's own map, as it opened, lies still until you leave the house.
local HOP = 40                        -- points: further off than this, the map glides to you
local sinceLook = 0
ns.GlobeOn('frame', function(elapsed)
	local d = Now()
	if not d then return end
	sinceLook = sinceLook + (elapsed or 0)
	if sinceLook < 0.05 then return end
	sinceLook = 0
	local north, west
	if d.map then
		if not d.follow or d.aim or d.go then return end
		local land
		land, north, west = ns.UnitGround('player')
		if land ~= d.map then return end
		local index = ns.HouseNow and ns.HouseNow(land)
		if index ~= d.index then
			Enter(d, index)
			G.Changed()
		end
		if d.index and d.fitted then return end
	else
		local _, view = G.Frames()
		local was = d.unplaced
		north, west = Look(d, view)
		if was ~= d.unplaced then G.Changed() end    -- (the scroll says so, or no longer)
		if not (north and d.follow and Within(d.inside, north, west)) or Whole(d) or d.go then return end
	end
	local off = max(abs(north - d.cn), abs(west - d.cw)) * d.k
	if off < 0.5 then return end
	if off > HOP and off < 3 * d.w and not ns.Still() then return To(d, north, west) end
	d.cn, d.cw, d.fitted = north, west, nil
	Changed(d)
end)
-- (Where I Am is lit while the map goes with you)
ns.GlobeOn('paint', function()
	local d = Now()
	ns.GlobeButtonLit('me', d ~= nil and d.follow == true and (d.map ~= nil or not Whole(d)) or ns.FlatFollows())
end)
-- Where I Am, with the land from close up in the picture: it comes back to you, as close as it is, and goes with you again.
-- False where you are on another land, and where it is with you already (then the button does what it does elsewhere).
function ns.InsideToMe()
	local d = Now()
	local land, north, west = ns.UnitGround('player')
	if not (d and d.map and d.map == land) or d.follow then return false end
	Enter(d, ns.HouseNow and ns.HouseNow(land))
	if max(abs(north - d.cn), abs(west - d.cw)) * d.k > 3 * d.w then d.cn, d.cw = north, west end
	To(d, north, west)
	return true
end

-- The globe opened, or Where I Am, while the map of the dungeon you are in is up already (Flat.lua; d
-- is that map as it would open now): back to you, or to the dungeon's middle where the game does not
-- say where you are. The zoom is left as it was. asked: by Where I Am. Where the game does not say, that goes to where
-- you most likely are (the way in, or a room you showed it: ns.InsideGuess), and pressed again to the whole.
local ROUND = 260                     -- yards of the dungeon shown round such a place
function ns.InsideBack(flat, d, asked)
	if flat.map or not (flat.w and d and d.inside == flat.inside) then return false end
	if asked and not d.follow then
		local north, west, words = nil, nil, nil
		if not flat.guessed then north, west, words = ns.InsideGuess(flat.inside.id) end
		if north then
			ns.InsideGo(north, west, ROUND)
			flat.guessed, flat.near = true, true
			ns.Say('The game does not give your place here. This is ' .. words .. '.')
		else
			if not ns.InsidePart(nil) then Go(flat, flat.inside.fit) end
		end
		return true
	end
	flat.follow = d.follow
	if d.follow and not Whole(flat) then
		flat.cn, flat.cw = d.north, d.west
	else
		-- (its middle, at the zoom it has)
		local north, west, k = Fit(flat, (flat.part or flat).fit, flat.w, flat.h)
		local fit = (flat.part or flat).fit
		flat.cn, flat.cw = fit[1] + (north - fit[1]) * k / flat.k, fit[2] + (west - fit[2]) * k / flat.k
	end
	Changed(flat)
	return true
end

-- The rooms drawn again as they lie: something about them is another now.
function ns.InsideAgain()
	local d = Now()
	if d and not d.map then Changed(d) end
end
-- Map Style changed while a dungeon's map is up: it is drawn again in the other look.
ns.OnSetting(function(key)
	if key == 'globeStyle' then
		ns.InsideAgain()
		ns.FlatAgain()
	end
end)

-- For the checks outside the game.
function ns.InsideLooks(light)
	local out = {}
	for _, t in pairs(rooms) do
		if not light then out[#out + 1] = t.globeInk elseif t.globeInk == 'light ink' then out[#out + 1] = t end
	end
	return out
end
function ns.InsideState()
	local d = Now()
	if not d then return nil end
	local inked = 0
	for _, t in pairs(rooms) do
		if (t.globeInk == 'ink' or t.globeInk == 'faint ink' or t.globeInk == 'light ink') and (t.desaturated == nil or t.desaturated) then inked = inked + 1 end
	end
	return { id = d.inside.id, inked = inked, rooms = roomsShown, ground = groundUsed, groundLook = groundUsed > 0 and ground[1].globeInk or nil, k = d.k, north = d.cn, west = d.cw, floor = d.floor, faint = faint,
		floors = d.floors, least = d.least,
		spare = #spare, strips = stripsUsed, open = d.inside.open or false, follow = d.follow or false, ink = d.ink or false, paper = back and back.globeInk or false,
		note = d.unplaced and NO_PLACE or nil }
end
