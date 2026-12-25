-- Globe (Thread): the ways out of a city, and where each leads. For What Is Here in a city (City.lua).
--
--   gates      those the game's own map tells of; and each one you have gone out by, kept for all your characters: the
--              place you were at as the city ended, and the zone that began there
--   portals    a step that takes you a good way out of the city at once, with nothing cast (Darnassus's, to the harbour)
--   boats, zeppelins, the tram, lifts   as Routes (Thread) has them (Travel.lua)
--
-- gates[the city's map] = { { to, x, y, portal }, ... }: yards north and west.
local _, ns = ...
if not (ns.linked and ns.Marks and ns.UnitGround and ns.FlatCity) then return end
local G, Marks = ns.G, ns.Marks
local Plain = ns.Plain

local LATE = 4                        -- seconds since you were last seen in it: longer, and it is not known where you left
local STRIDE, JUMP = 60, 1500         -- yards from there that are still a walk; and a portal of the city's own, at most
local SAME = 60                       -- yards between two ways out to the same place: nearer, they are one gate
local CAST = 3                        -- seconds after a spell of yours that a jump is taken for its work (a hearthstone)

local cast = 0
Marks.On('UNIT_SPELLCAST_SUCCEEDED', function(unit) if Plain(unit) and unit == 'player' then cast = GetTime() end end)

local function Name(ui)
	local ok, info = pcall(C_Map.GetMapInfo, ui)
	return ok and type(info) == 'table' and Plain(info.name) and type(info.name) == 'string' and info.name ~= '' and info.name or nil
end

-- You are out of the city you were in: at = { ui, land, x, y, when } where you were last in it (Quarters.lua).
function ns.CityLeft(at)
	if GetTime() - at.when > LATE or UnitOnTaxi and UnitOnTaxi('player') or UnitIsDeadOrGhost and UnitIsDeadOrGhost('player') then return end
	local ok, ui = pcall(C_Map.GetBestMapForUnit, 'player')
	local to = ok and Plain(ui) and ui and Name(ui)
	local land, x, y = ns.UnitGround('player')
	if not to or land ~= at.land then return end
	local far = math.sqrt((x - at.x) ^ 2 + (y - at.y) ^ 2)
	local portal = far > STRIDE
	if portal and (far > JUMP or GetTime() - cast < CAST) then return end
	local list = ns.KeptFor('gates', at.ui, true)
	for _, one in ipairs(list) do
		if one.to == to and (one.x - at.x) ^ 2 + (one.y - at.y) ^ 2 < SAME * SAME then return end
	end
	list[#list + 1] = { to = to, x = at.x, y = at.y, portal = portal or nil }
	ns.WorkersNew()
end

-- The ways out of the city whose map d is (Flat.lua): { { name, icon, x, y, tip (lines), marked (another file marks it) }, ... }.
function ns.WaysOut(d)
	local out = {}
	local function On(x, y) return x <= d.wx0 and x >= d.wx1 and y <= d.wy0 and y >= d.wy1 end
	local function Add(name, icon, x, y, tip, marked)
		for _, one in ipairs(out) do
			if one.name == name and (one.x - x) ^ 2 + (one.y - y) ^ 2 < SAME * SAME then return end
		end
		out[#out + 1] = { name = name, icon = icon, x = x, y = y, tip = tip, marked = marked }
	end
	local ok, links = pcall(C_Map.GetMapLinksForMap or error, d.ui)
	for _, link in ipairs(ok and type(links) == 'table' and links or {}) do
		local at, to = link.position, link.linkedUiMapID and Name(link.linkedUiMapID)
		local u, v = nil, nil
		if type(at) == 'table' then
			if at.GetXY then u, v = at:GetXY() else u, v = at.x, at.y end
		end
		if to and to ~= d.name and type(u) == 'number' and type(v) == 'number' then
			local _, x, y = ns.FlatGround(u, v)
			Add('To ' .. to, 'door', x, y)
		end
	end
	for _, one in ipairs(ns.KeptFor('gates', d.ui)) do
		Add((one.portal and 'Portal to ' or 'To ') .. one.to, 'door', one.x, one.y)
	end
	for _, stop in ipairs(ns.Docks and ns.Docks() or {}) do
		if stop.map == d.map and On(stop.x, stop.y) then
			Add(stop.look.words:format(table.concat(stop.to, ', ')), stop.look.icon, stop.x, stop.y, { stop.waits }, true)
		end
	end
	local trails = ns.Base and ns.Base.Trails
	for _, lift in ipairs(type(trails) == 'table' and trails.Lifts and trails:Lifts() or {}) do
		if lift.map == d.map and On(lift.x, lift.y) then Add(lift.name or 'Lift', 'lift', lift.x, lift.y, nil, true) end
	end
	return out
end
