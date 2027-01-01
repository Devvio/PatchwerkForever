-- Globe (Thread): the floor you are on, in a building or a dungeon.
--
-- The game does not say how high you stand. But most rooms lie over no other, and where the pictures over your place are all
-- of one floor, you are on that. From there you are followed: where floors lie over each other you are taken to be on the one
-- you were on. That is kept up while the globe is closed too, so the map of a building opens on the floor you came in at,
-- and goes with you as you find a place that is certain. A floor picked by hand stays, until the globe is closed.
-- Where nothing is known yet all floors are shown, as before.
--
-- The column of floors (Floors.lua) marks the one you are on only while it is certain.
local _, ns = ...
if not (ns.linked and ns.FloorsOf and ns.InsideMapOf and ns.UnitGround) then return end
local G, Marks = ns.G, ns.Marks

local MOVED = 1.5                     -- yards: moved by less than this, you are where you were
local LOOK = 0.5                      -- seconds between two looks
local here = {}                       -- id, index (which of the map's models), many, floor, sure, n, w

local function Indoors()
	if IsInInstance and IsInInstance() then return true end
	return IsIndoors and IsIndoors() and true or false
end

-- The floors with a picture over a place of a model: { [floor] = true }, how many.
local one = { list = {} }
local function Over(place, n, w)
	local set, count = {}, 0
	local steps = ns.FloorsOf(place.model)
	one.list[1] = place
	ns.InsideEachOver(one, n, w, function(_, _, i)
		if not set[steps[i]] then set[steps[i]], count = true, count + 1 end
	end)
	return set, count
end

-- Looks where you are: true where the floor, or how sure it is, is another than before.
local function Look()
	local id, n, w
	if Indoors() then id, n, w = ns.UnitGround('player') end
	local mp = id and ns.InsideMapOf(id)
	if not mp then
		local was = here.index
		if here.id then here = {} end
		return was ~= nil
	end
	if here.id == id and here.n and (here.n - n) ^ 2 + (here.w - w) ^ 2 < MOVED ^ 2 then return false end
	local was, sure = here.floor, here.sure
	local place = here.id == id and here.index and mp.list[here.index] or nil
	local set, count
	if place then set, count = Over(place, n, w) end
	if not place or count == 0 then
		local at, index = ns.InsideRoomAt(mp, n, w, 2)
		if not at then
			here.n, here.w, here.sure = n, w, false
			return sure == true
		end
		if at ~= place then here = { id = id, index = index } end
		place = at
		set, count = Over(at, n, w)
		here.many = select(2, ns.FloorsOf(at.model))
	end
	here.id, here.n, here.w, here.sure = id, n, w, count == 1
	if count == 1 then
		here.floor = next(set)
	elseif here.floor and not set[here.floor] then
		-- (none of it here: the nearest one that has)
		local best
		for floor in pairs(set) do if not best or math.abs(floor - here.floor) < math.abs(best - here.floor) then best = floor end end
		here.floor = best or here.floor
	end
	return here.floor ~= was or here.sure ~= sure
end

-- The floor you are on of the map that is up, and whether that is certain; nil where it is not known.
function ns.FloorNow(d)
	if not (d and d.inside and here.floor and d.inside.id == here.id and (d.floors or 1) > 1) then return nil end
	if d.index and d.index ~= here.index or not d.index and here.many ~= d.floors then return nil end
	return here.floor, here.sure
end
-- The building of a land you are inside (its number on the land's map); nil out in the open.
function ns.HouseNow(land) return here.id == land and here.index or nil end
local function Follow()
	local d = ns.FlatNow()
	-- (a dungeon's map stays as it is, with all its floors: there they tell where you have been. Only the number is marked)
	if not (d and (d.auto or d.follow) and d.inside and d.map) or d.floorPicked then return end
	local floor = ns.FloorNow(d)
	if floor and d.floor ~= floor then
		d.floor = floor                -- (before it is laid out for the first time, too)
		ns.InsideFloorTo(floor, true)
	end
end

local looker, since = CreateFrame('Frame'), 0
looker:SetScript('OnUpdate', function(_, elapsed)
	since = since + (elapsed or 0)
	if since < LOOK then return end
	since = 0
	local from = here.index
	local other = ns.Try('the globe', Look)
	if ns.WentThrough and not (IsInInstance and IsInInstance()) then ns.Try('the globe', ns.WentThrough, from, here.index) end
	if other and ns.GlobeShown() then
		Follow()
		G.Changed()
	end
end)
ns.GlobeOn('show', function()
	ns.Try('the globe', Look)
	Follow()
end)
ns.GlobeOn('hide', function()
	local d = ns.FlatNow()
	if d then d.floorPicked = nil end
end)
Marks.On('PLAYER_ENTERING_WORLD', function() here = {} end)
