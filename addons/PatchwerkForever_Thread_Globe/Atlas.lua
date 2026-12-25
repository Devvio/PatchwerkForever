-- Globe (Thread): every map in one list, in the stone panel (Here.lua):
--
--     All Maps
--     Looked At Last        the last five, whatever they were
--     Near You              the houses with a name round you
--     Dungeons              by level, each with its levels; those in parts with their parts under them
--     Raids, Cities, Battlegrounds, Others
--
-- A press opens the map. In Go To, by the mouse, keys and a gamepad alike.
--
-- atlas = { { kind, id, index, name }, ... }, the last looked at first (kind: 'dungeon', 'map' of the game's, 'house')
local _, ns = ...
if not (ns.linked and ns.FIELDS and ns.InsideOpen and ns.HereShow and ns.CITY_SIDES) then return end
local G = ns.G

local KEPT, SHOWN = 8, 5              -- maps remembered, and shown (the one that is up is left out)
local NEAR, HOUSES = 300, 5           -- houses this near (yards), so many of them
local SIDE = { Alliance = 'ally', Horde = 'horde' }

-- What map d (Flat.lua) is, for the list of the last; nil for the land from close up, which is none.
local function What(d)
	if not d.inside then return { kind = 'map', id = d.ui, name = d.name } end
	if not d.map then return { kind = 'dungeon', id = d.inside.id, name = d.name } end
	if d.index then return { kind = 'house', id = d.map, index = d.index, name = (ns.HousePage(d)) } end
	return nil
end
local function Same(a, b) return a.kind == b.kind and a.id == b.id and a.index == b.index end
local function List()
	local kept = ns.Kept()
	if type(kept.atlas) ~= 'table' then kept.atlas = {} end
	return kept.atlas
end
local up                              -- the map that is up, as it was noted
ns.GlobeOn('frame', function()
	local d = ns.FlatNow()
	if d == up then return end
	up = d
	local one = d and What(d)
	if not one or type(one.name) ~= 'string' or one.name == '' then return end
	local list = List()
	for i = #list, 1, -1 do if Same(list[i], one) then table.remove(list, i) end end
	table.insert(list, 1, one)
	list[KEPT + 1] = nil
end)

local function Open(one)
	ns.HereShow(nil)
	if one.kind == 'dungeon' then
		ns.InsideOpen(one.id)
		ns.FlatOn()                    -- (laid out, so there is something to go about on)
		for _, part in ipairs(one.part and ns.InsideMapOf(one.id).parts or {}) do if part.name == one.part then ns.InsidePart(part) end end
	elseif one.kind == 'house' then
		ns.InsideShow(one.id, one.index)
	else
		ns.FlatOpen(one.id)
	end
end
local function Line(one, icon, text, far, tip)
	return { icon = icon, text = text or one.name, far = far or '', tip = tip, does = 'open its map', click = function() Open(one) end }
end
local function Levelled(name, least, most) return least and name .. '  ' .. ns.LevelsText(least, most) or name end
local function DungeonLine(id, name)
	local kind, least, most = ns.DungeonKind(id), ns.DungeonLevels(id)
	local raid = ns.ROOMS.maps[id].kind == 2
	return Line({ kind = 'dungeon', id = id, name = name }, ns.SavedTo and ns.SavedTo(id) and 'fallen' or raid and 'boss' or 'door', Levelled(name, least, most), raid and kind or '', kind and { kind } or nil)
end
local function MapName(ui)
	local ok, info = pcall(C_Map.GetMapInfo, ui)
	return ok and type(info) == 'table' and type(info.name) == 'string' and info.name ~= '' and info.name or nil
end
local function MapLine(ui)
	local name, side, size = MapName(ui), ns.CITY_SIDES[ui], ns.FIELDS[ui]
	if not (name and ns.FlatDescribe(ui)) then return nil end
	return Line({ kind = 'map', id = ui, name = name }, SIDE[side] or 'flag', name, size and ('%d a side'):format(size) or '')
end

-- The houses with a name round you, the nearest first.
local function Near()
	local land, x, y = ns.UnitGround('player')
	local mp = land and G.continents[land] and ns.InsideMapOf(land)
	local out = {}
	for index, place in ipairs(mp and mp.list or {}) do
		local far = (place.mn - x) ^ 2 + (place.mw - y) ^ 2
		if far < NEAR * NEAR then
			local name, icon = ns.HouseName(land, index)
			if name then out[#out + 1] = { kind = 'house', id = land, index = index, name = name, icon = icon, yards = far, far = ns.Away(land, place.mn, place.mw) } end
		end
	end
	table.sort(out, function(a, b)
		if a.yards ~= b.yards then return a.yards < b.yards end
		return a.index < b.index
	end)
	return out
end

local LIST = { title = 'All Maps', flat = true }
function LIST.Lines()
	local out = {}
	-- (a head and its lines; none without any)
	local function Group(head, lines)
		if #lines == 0 then return end
		out[#out + 1] = { head = true, text = head }
		for _, line in ipairs(lines) do out[#out + 1] = line end
	end
	local last, now = {}, ns.FlatNow() and What(ns.FlatNow())
	for _, one in ipairs(List()) do
		if #last < SHOWN and not (now and Same(now, one)) then
			last[#last + 1] = one.kind == 'dungeon' and ns.ROOMS.maps[one.id] and DungeonLine(one.id, one.name) or one.kind == 'map' and MapLine(one.id) or one.kind == 'house' and Line(one, 'inn') or nil
		end
	end
	Group('Looked At Last', last)
	local near = {}
	for i, one in ipairs(Near()) do if i <= HOUSES then near[i] = Line(one, one.icon or 'inn', nil, one.far) end end
	Group('Near You', near)

	local kinds = { [1] = {}, [2] = {}, [0] = {} }
	for id, mp in pairs(ns.ROOMS.maps) do
		if mp.fit and kinds[mp.kind] then table.insert(kinds[mp.kind], { id = id, name = mp.name, least = ns.DungeonLevels(id) or 99 }) end
	end
	for _, one in ipairs({ { 1, 'Dungeons' }, { 2, 'Raids' } }) do
		local lines = {}
		table.sort(kinds[one[1]], function(a, b)
			if a.least ~= b.least then return a.least < b.least end
			if a.name ~= b.name then return a.name < b.name end
			return a.id < b.id
		end)
		for _, dungeon in ipairs(kinds[one[1]]) do
			lines[#lines + 1] = DungeonLine(dungeon.id, dungeon.name)
			for _, part in ipairs(ns.DUNGEON_PARTS[dungeon.id] or {}) do
				local line = Line({ kind = 'dungeon', id = dungeon.id, part = part.name }, nil, Levelled(part.name, part.least, part.most), '', { 'Part of ' .. dungeon.name })
				line.inset = true
				lines[#lines + 1] = line
			end
		end
		Group(one[2], lines)
	end
	for _, one in ipairs({ { ns.CITY_SIDES, 'Cities' }, { ns.FIELDS, 'Battlegrounds' } }) do
		local lines = {}
		for ui in pairs(one[1]) do lines[#lines + 1] = MapLine(ui) end
		local mine = SIDE[ns.MySide()]
		table.sort(lines, function(a, b)
			if a.icon ~= b.icon then return a.icon == mine end
			return a.text < b.text
		end)
		Group(one[2], lines)
	end
	local others = {}
	table.sort(kinds[0], function(a, b) return a.name < b.name end)
	for _, one in ipairs(kinds[0]) do others[#others + 1] = DungeonLine(one.id, one.name) end
	Group('Others', others)
	return out
end
function ns.AllMaps() ns.HereShow(LIST, ns.Using() ~= 'mouse' or nil) end
