-- Globe (Thread): the way to a place on a flat map.
--
-- In a dungeon and on a battleground the game shows no arrow to a place. A mark pressed there (a boss, a chest, one of your
-- group, a flag, the way out) or a room can be gone to: it has a ring, with how far it is and which way, a dashed line runs to
-- it from you, and while it is out of the picture an arrow at the edge points to it, as on the globe. One of your group is
-- followed as they walk. It is straight: the walls are not in it. It goes when you are there, when it is pressed again, or
-- when you leave.
--
-- Out in the world, and in its cities, that is Take Me There on a place's card (Card.lua): it is the same land as the globe's.
local _, ns = ...
if not (ns.linked and ns.UnitGround and ns.PointTo) then return end
local G, Marks = ns.G, ns.Marks

local THERE = 12                      -- yards: this near, you are there
local GOLD, EDGE = { 1, 0.84, 0.35, 0.95 }, { 0.09, 0.05, 0.02, 0.7 }
local at                              -- { map, x, y, name, unit (one of your group, whose place it then is) }

local function Place()
	if not at then return nil end
	if at.unit then
		-- (the game's word for where they are; the last one, while it says nothing)
		local map, x, y = ns.UnitGround(at.unit)
		if map == at.map then at.x, at.y = x, y end
	end
	return at.map, at.x, at.y
end
local function Changed()
	Marks.Changed('walk')
	ns.HereStale()
	G.Changed()
end
function ns.WalkStop()
	at = nil
	Changed()
end
function ns.Walking() return at end
-- How far what is walked to is, in short words ('' where the game does not give your place).
function ns.WalkSays()
	local map, x, y = Place()
	if not map then return nil end
	return select(3, ns.Away(map, x, y)) or ''
end

-- The way shown to a place: one = { map, x, y, name, unit }.
function ns.WalkTo(one)
	if G.continents[one.map] then return false end
	at = one
	local mine = ns.UnitGround('player')
	ns.Say(mine == one.map and ('The map shows the way to %s.'):format(one.name) or mine == nil and ('%s is ringed. The game does not say where you are in here, so there is no way to show.'):format(one.name)
		or ('%s is ringed: the way there is shown once you are in %s.'):format(one.name, ns.LandName(one.map) or 'there'))
	Changed()
	return true
end
-- A mark on a flat map as such a place; nil for one of the globe's own land.
local function OfMark(m)
	if not m.on then return nil end
	local map, x, y = ns.FlatGround(m.u, m.v)
	return map and { map = map, x = x, y = y, name = m.way or m.name, unit = m.unit } or nil
end
local function Same(one) return at and at.map == one.map and (at.unit or at.name) == (one.unit or one.name) and (at.unit ~= nil or (at.x - one.x) ^ 2 + (at.y - one.y) ^ 2 < 9) end
-- A mark with nothing of its own to do, pressed (Marks.lua): the way to it, or no longer.
function ns.WalkMark(m)
	local one = m.name and OfMark(m)
	if not one then return false end
	if Same(one) then ns.WalkStop() else ns.WalkTo(one) end
	return true
end
function ns.WalkFits(m) return m.on ~= nil and m.name ~= nil and not m.click end
-- The same as a menu's line.
function ns.WalkLine(root, map, x, y, name)
	local one = { map = map, x = x, y = y, name = name }
	if Same(one) then
		root:CreateButton('No Way To It Any More', ns.WalkStop)
	else
		root:CreateButton('Show Me The Way', function() ns.WalkTo(one) end)
	end
end

Marks.Source('walk', {
	order = 96, plain = true,
	Shown = function() return at ~= nil end,
	Fill = function(mark, line)
		local map, x, y = Place()
		if not map or not ns.FlatFrom(map, x, y) then return end
		local land, mx, my = ns.UnitGround('player')
		if land == map then
			line({ land = map, at = { { mx, my }, { x, y } }, colour = EDGE, width = 6 })
			line({ land = map, at = { { mx, my }, { x, y } }, colour = GOLD, width = 3, dashed = true })
		end
		local far = ns.Away(map, x, y)
		mark({ map = map, x = x, y = y, icon = Marks.Icon('next'), size = 44, rank = 99, under = true, keep = true, words = far ~= '' and far or nil, keepWords = true })
	end,
})
ns.PointTo(1, function(add)
	local map, x, y = Place()
	if map then add('walk', { land = map, x = x, y = y }, at.name, (ns.Away(map, x, y))) end
end)

-- There, or gone from that land.
local since = 0
local function Moved(a, b) return a ~= b and (not a or not b or math.abs(a - b) > 1) end
ns.GlobeOn('frame', function(elapsed)
	since = since + (elapsed or 0)
	if since < 0.5 or not at then return end
	since = 0
	local map, x, y = Place()
	local land, mx, my = ns.UnitGround('player')
	if land and land ~= map and at.been then return ns.WalkStop() end
	-- (drawn again once you, or who is walked to, have moved)
	if land ~= map then mx, my = nil, nil end
	if Moved(x, at.x0) or Moved(y, at.y0) or Moved(mx, at.mx) or Moved(my, at.my) then
		at.x0, at.y0, at.mx, at.my = x, y, mx, my
		Marks.Changed('walk')
	end
	if land ~= map then return end
	at.been = true
	if not at.unit and (mx - x) ^ 2 + (my - y) ^ 2 < THERE ^ 2 then
		ns.Say(('You are here: %s.'):format(at.name))
		ns.WalkStop()
	end
end)
Marks.On('GROUP_ROSTER_UPDATE', function()
	-- (the game counts its members anew: whose place it was is looked for by name)
	if not (at and at.unit) then return end
	for _, one in ipairs(ns.GroupPeople()) do
		if one.name == at.name then at.unit = one.unit return end
	end
	ns.WalkStop()
end)
