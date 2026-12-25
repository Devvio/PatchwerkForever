-- Globe (Thread): whose is it, on a battleground.
--
-- On a battleground's own map each of its places has its name, and a sign that tells whose it is by shape as well as by
-- color: a blue shield for the Alliance, a red diamond for the Horde, a grey round for nobody; with an empty middle while
-- that side is taking it. What Is Here has them by side, those being taken first.
--
-- All of it is what the game says itself: the places it draws on its own map (C_AreaPoiInfo), which of its pictures each
-- has, and the words under it.
local _, ns = ...
if not (ns.linked and ns.FIELDS and ns.HereFlat and ns.WalkTo and ns.FlatGround) then return end
local G, Marks = ns.G, ns.Marks
local Plain = ns.Plain
local GREY = ns.SOFT

local SHOWN = 1.6                     -- how close a line pressed goes
local ASKED = 1                       -- seconds what the game said is taken for true

-- Whose a place is by the game's picture for it (Interface\Minimap\POIIcons), and whether it is being taken: graveyards,
-- towers and bunkers, then Arathi Basin's mine, mill, smithy, farm and stables, five pictures each.
local PICTURE = {
	[8] = { nil, false }, [15] = { 'Alliance', false }, [13] = { 'Horde', false }, [4] = { 'Alliance', true }, [14] = { 'Horde', true },
	[11] = { 'Alliance', false }, [10] = { 'Horde', false }, [9] = { 'Alliance', true }, [12] = { 'Horde', true },
}
for first = 16, 36, 5 do
	PICTURE[first] = { nil, false }
	PICTURE[first + 1], PICTURE[first + 2] = { 'Alliance', true }, { 'Alliance', false }
	PICTURE[first + 3], PICTURE[first + 4] = { 'Horde', true }, { 'Horde', false }
end
local SIGN, TAKES = { Alliance = 'ally', Horde = 'horde' }, { Alliance = 'allytake', Horde = 'hordetake' }

local function Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a, b = pcall(fn, ...)
	if ok and Plain(a) then return a, b end
	return nil
end
local function Text(v) return Plain(v) and type(v) == 'string' and v ~= '' and v or nil end

-- The battleground whose map is up (Flat.lua).
local function Field()
	local d = ns.FlatNow and ns.FlatNow()
	return d and not d.inside and ns.FIELDS[d.ui] and d or nil
end
ns.FieldUp = Field

-- A side's word as this game has it, and yours.
function ns.SideName(side) return Text(rawget(_G, side == 'Horde' and 'FACTION_HORDE' or 'FACTION_ALLIANCE')) or side end
function ns.MySide()
	local side = Ask(UnitFactionGroup, 'player')
	return side == 'Horde' and 'Horde' or 'Alliance'
end

-- Whose a place is, by its picture and its words: 'Alliance', 'Horde' or nil; whether that side is only taking it; and
-- whether it is one that is held at all (a flag's room is not).
local function Whose(info)
	local by = PICTURE[Plain(info.textureIndex) and info.textureIndex or 0]
	local side, taking = by and by[1], by ~= nil and by[2]
	local words = Text(info.description)
	if not by and words then
		-- (a picture not known here: the side the words name, where they name one)
		local a, h = words:find(ns.SideName('Alliance'), 1, true), words:find(ns.SideName('Horde'), 1, true)
		side = a and not h and 'Alliance' or h and not a and 'Horde' or nil
		taking = side ~= nil and (words:lower():find('conflict', 1, true) or words:lower():find('assault', 1, true)) ~= nil
	end
	return side, taking, by ~= nil or side ~= nil
end

-- The places of the battleground of that map, as the game has them: { { id, name, side, taking, held, words, info, u, v (across and down its map) }, ... }.
-- (those of the map that is up have land, x, y too: ns.FieldPlaces)
local poi = rawget(_G, 'C_AreaPoiInfo') or {}
local read = {}                       -- { ui, at, list }
function ns.FieldRead(ui)
	if read.ui == ui and GetTime() - read.at < ASKED then return read.list end
	local list = {}
	local ids = Ask(poi.GetAreaPOIForMap, ui)
	for _, id in ipairs(type(ids) == 'table' and ids or {}) do
		local info = Ask(poi.GetAreaPOIInfo, ui, id)
		local at = type(info) == 'table' and info.position
		local name = at and Text(info.name)
		local u, v
		if type(at) == 'table' then
			if at.GetXY then u, v = at:GetXY() else u, v = at.x, at.y end
		end
		if name and Plain(u) and Plain(v) and type(u) == 'number' and type(v) == 'number' then
			local side, taking, held = Whose(info)
			list[#list + 1] = { id = id, name = name, side = side, taking = taking, held = held, info = info, words = Text(info.description), u = u, v = v }
		end
	end
	read.ui, read.at, read.list = ui, GetTime(), list
	return list
end
function ns.FieldPlaces(d)
	local list = ns.FieldRead(d.ui)
	-- (from outside the game tells of none: those it had when you were last in it, Before.lua)
	if #list == 0 and ns.FieldRemembered then list = ns.FieldRemembered(d.ui) end
	for _, one in ipairs(list) do
		if not one.land then one.land, one.x, one.y = ns.FlatGround(one.u, one.v) end
	end
	return list
end

-- Whose it is, in words; and its sign.
function ns.HeldWords(one)
	if one.taking then
		local left = ns.TurnsWords and ns.TurnsWords(one)
		return (left and 'The %s holds it in %s' or 'The %s is taking it'):format(ns.SideName(one.side), left)
	end
	if one.side then return ('Held by the %s'):format(ns.SideName(one.side)) end
	return one.words or one.held and 'Held by nobody' or 'Place'
end
-- Its name, with the time until it turns.
local function Named(one)
	local left = ns.TurnsWords and ns.TurnsWords(one)
	return left and one.name .. ' ' .. left or one.name
end
local function Sign(one) return (one.taking and TAKES or SIGN)[one.side] or 'nobody' end

---------------------------------------------------------------------------
-- On the map
---------------------------------------------------------------------------
Marks.Source('held', {
	order = 26, plain = true,
	every = 1,
	Shown = function() return ns.Get('globePlaces') and Field() ~= nil end,
	Key = function() return Field() and Field().ui or nil end,
	Fill = function(mark)
		local d = Field()
		for _, one in ipairs(d and ns.FieldPlaces(d) or {}) do
			local m = { on = d.ui, u = one.u, v = one.v, icon = Marks.Icon(Sign(one)), size = one.taking and 26 or 22, rank = one.taking and 72 or 70, keep = true,
				name = one.name, what = ns.HeldWords(one), words = Named(one) }
			mark(one.held and m or ns.PlacePicture(m, one.info, 'place'))
		end
	end,
})
Marks.On('AREA_POIS_UPDATED', function()
	read.ui = nil                       -- (before Turn.lua looks)
	Marks.Changed('held')
	if Field() then ns.HereStale() end
end)

---------------------------------------------------------------------------
-- What Is Here
---------------------------------------------------------------------------
local function Go(one)
	ns.FlatGoTo(one.x, one.y, SHOWN)
	ns.WalkTo({ map = one.land, x = one.x, y = one.y, name = one.name })
end

local HEADS = { taking = 'Being Taken', none = 'Nobody', other = 'Places' }
local function Lines(d)
	local out = {}
	local function add(line) out[#out + 1] = line end
	if ns.BeforeLines then ns.BeforeLines(d, add) end
	if ns.ScoreLines then ns.ScoreLines(d.ui, add) end
	if ns.FlagLines then ns.FlagLines(d.ui, add) end
	local groups = { taking = {}, Alliance = {}, Horde = {}, none = {}, other = {} }
	for _, one in ipairs(ns.FieldPlaces(d)) do table.insert(groups[one.taking and 'taking' or one.side or one.held and 'none' or 'other'], one) end
	local mine = ns.MySide()
	for _, key in ipairs({ 'taking', mine, mine == 'Horde' and 'Alliance' or 'Horde', 'none', 'other' }) do
		local list = groups[key]
		for _, one in ipairs(list) do
			local far, yards = ns.Away(one.land, one.x, one.y)
			one.far, one.yards = far, yards or 0
		end
		table.sort(list, function(a, b)
			if a.yards ~= b.yards then return a.yards < b.yards end
			return a.name < b.name
		end)
		if #list > 0 then
			add({ head = true, text = ('%s (%d)'):format(HEADS[key] or ns.SideName(key), #list) })
			for _, one in ipairs(list) do
				add({ icon = one.held and Sign(one) or 'place', text = Named(one), far = one.far, tip = { ns.HeldWords(one) }, does = 'show the way there', click = function() Go(one) end })
			end
		end
	end
	return out
end
local lists = {}
ns.HereFlat(function()
	local d = Field()
	if not d then return nil end
	lists[d.ui] = lists[d.ui] or { Lines = function() return Lines(Field() or d) end }
	return lists[d.ui]
end)
