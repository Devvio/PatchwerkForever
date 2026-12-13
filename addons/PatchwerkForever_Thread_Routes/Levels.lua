-- Routes (Thread): levels. Which level you are on, and which level a spot of the map is on.
--
-- The ground is level 0 of a map. What lies over or under it (the inside of a cave under a hill, an upper
-- floor, a city under a ruin) is on levels 1 and up, joined to the ground and to each other where a
-- stair, a ramp or a cave's mouth leads from one to the other (Planner.lua). The planner routes over all
-- of them; what it cannot know is which one a place on the map means. The game gives no height: a
-- position is a place on the map, and no more.
--
-- You: followed from place to place. The level you are on is the one you can have walked to from where
-- you were a moment ago: the same level, or the far end of a join or lift close by. With nothing to go
-- on (logging in, a hearthstone, a flight) a place with one level is that level; with more it is a
-- guess: indoors the inside (as for a spot, below), outdoors the highest. A guess is put right by
-- walking on, by the trail of a route (it knows which level it is on), or by /thread level here.
--
-- A spot: the level it is known to be on (a flight master's, from the game's tables); else the one you
-- chose for it with Switch Level, which is remembered for the spot; else the inside: the ground where
-- something lies over it (the floor of an inn, not its cellar), and where the ground is the top (a hill
-- over a cave) the lowest floor that is walked. Where that level has no way near the spot, the nearest
-- way on any level.
--
-- Kept in PatchwerkForever_Thread_RoutesDB.levels: { [map] = { [cell] = level } }, the choices made
-- with Switch Level (cell: the spot's cell on the ground, y * 8192 + x).
local ADDON, ns = ...
if not ns.linked then return end

local P = ns.Planner
local L = {}
ns.Levels = L

local abs, floor, sqrt = math.abs, math.floor, math.sqrt

local NEAR = 1                -- cells: a level is at a place where it has a way within this of it
local STEP = 14               -- cells (about 60 yards): further than this from the place read last,
local STALE = 12              -- or longer ago than this in seconds, and you are not followed from it
local JOIN = 8                -- cells round the place read last within which a join can have been crossed
local MARGIN = 3              -- cells round two places within which the walk between them is looked for
local SLACK = 3               -- cells a spot's own level may be further off than the nearest way on another
local AROUND = 2              -- cells round a spot within which its levels are looked for (Switch Level)

---------------------------------------------------------------------------
-- The data
---------------------------------------------------------------------------
-- The way on a level nearest a ground cell, within `reach` cells (0: in that cell itself): its cell, or nil.
local function On(map, cx, cy, level, reach)
	if reach == 0 then
		local x = P.OnLevel(map, cx, level)
		if P.KindAt(map, x, cy) ~= 0 then return x, cy end
		return nil
	end
	local x, y = P.Nearest(map, P.OnLevel(map, cx, level), cy, reach)
	if x and P.Level(map, x) == level then return x, y end
	return nil
end

-- Whether cell b can be walked to from cell a (both on one level) without leaving the cells round the two.
local function Walked(map, ax, ay, bx, by)
	if ax == bx and ay == by then return true end
	local west, east = math.min(ax, bx) - MARGIN, math.max(ax, bx) + MARGIN
	local north, south = math.min(ay, by) - MARGIN, math.max(ay, by) + MARGIN
	local wide = east - west + 1
	local seen, list, at = { [(ay - north) * wide + ax - west] = true }, { ax, ay }, 1
	while list[at] do
		local x, y = list[at], list[at + 1]
		at = at + 2
		for dy = -1, 1 do
			for dx = -1, 1 do
				local nx, ny = x + dx, y + dy
				if (dx ~= 0 or dy ~= 0) and nx >= west and nx <= east and ny >= north and ny <= south then
					local key = (ny - north) * wide + nx - west
					if not seen[key] then
						if P.KindAt(map, nx, ny) == 0 then
							seen[key] = true
						-- (round a corner only where both cells beside it are ways, as the planner walks;
						-- a cell not reached that way may still be reached straight from another)
						elseif dx == 0 or dy == 0 or (P.KindAt(map, nx, y) ~= 0 and P.KindAt(map, x, ny) ~= 0) then
							seen[key] = true
							if nx == bx and ny == by then return true end
							list[#list + 1] = nx
							list[#list + 1] = ny
						end
					end
				end
			end
		end
	end
	return false
end

-- The levels at a spot, the lowest floor first, and which of them is the lowest walked: at its own cell,
-- or at the nearest cell within `reach` that has more than one. Nothing where there is one level or none.
local function LevelsAt(map, cx, cy, reach)
	local list, walked = P.Spot(map, cx, cy)
	if list then return list, walked end
	local best, bestList, bestWalked
	for dy = -(reach or 0), reach or 0 do
		for dx = -(reach or 0), reach or 0 do
			local far = dx * dx + dy * dy
			if far > 0 and (not best or far < best) then
				list, walked = P.Spot(map, cx + dx, cy + dy)
				if list then best, bestList, bestWalked = far, list, walked end
			end
		end
	end
	return bestList, bestWalked
end

-- The inside, of a spot's levels (the lowest first; walked: the lowest that is walked): the ground where
-- something lies over it, else the lowest walked.
local function Inside(list, walked)
	for i = walked, #list - 1 do
		if list[i] == 0 then return 0 end
	end
	return list[walked]
end

local function Saved(make)
	local db = rawget(_G, 'PatchwerkForever_Thread_RoutesDB')
	if type(db) ~= 'table' then
		if not make then return nil end
		db = {}
		_G.PatchwerkForever_Thread_RoutesDB = db
	end
	if type(db.levels) ~= 'table' then
		if not make then return nil end
		db.levels = {}
	end
	return db.levels
end

-- The level chosen for a spot with Switch Level (at its cell, or the cell beside it), or nil.
local function Chosen(map, cx, cy)
	local saved = Saved()
	local of = saved and saved[map]
	if type(of) ~= 'table' then return nil end
	local level = of[cy * 8192 + cx]
	if level then return level end
	for dy = -1, 1 do
		for dx = -1, 1 do
			level = of[(cy + dy) * 8192 + cx + dx]
			if level then return level end
		end
	end
	return nil
end

local function Choose(map, cx, cy, level)
	local saved = Saved(true)
	if type(saved[map]) ~= 'table' then saved[map] = {} end
	local of = saved[map]
	for dy = -1, 1 do                             -- (one choice a spot: not a second beside the first)
		for dx = -1, 1 do
			of[(cy + dy) * 8192 + cx + dx] = nil
		end
	end
	of[cy * 8192 + cx] = level
	if not next(of) then saved[map] = nil end
end

---------------------------------------------------------------------------
-- A spot's level
---------------------------------------------------------------------------
-- The cell a route to (or from) a spot ends in: the nearest way within `reach` cells, on the spot's
-- level where that has a way about as near as any. level: the level it is known to be on, if any.
-- Returns the cell (x on its level) and the spot's own cell on the ground; no cell where there is no
-- way within reach.
function L.Cell(map, wx, wy, level, reach)
	local cx, cy = P.CellOf(map, wx, wy)
	local levels = P.Levels(map)
	if levels < 2 then
		local x, y = P.Nearest(map, cx, cy, reach)
		return x, y, cx, cy
	end
	local want = level or Chosen(map, cx, cy)
	if not want then
		local list, walked = P.Spot(map, cx, cy)
		if list then want = Inside(list, walked) end
	end
	local bx, by, best, ox, oy, own
	for n = 0, levels - 1 do
		local x, y = On(map, cx, cy, n, reach)
		if x then
			local gx = P.OnLevel(map, x, 0)
			local far = sqrt((gx - cx) * (gx - cx) + (y - cy) * (y - cy))
			if n == want then ox, oy, own = x, y, far end
			if not best or far < best then bx, by, best = x, y, far end
		end
	end
	if own and own <= best + SLACK then return ox, oy, cx, cy end
	return bx, by, cx, cy
end

---------------------------------------------------------------------------
-- Your level
---------------------------------------------------------------------------
-- The place read last: { map, x, y: its cell on the ground; fx, fy: the way stood on, on its level;
-- level; sure: known, not guessed; at: when }.
local here

local function Aloft()
	return UnitOnTaxi and UnitOnTaxi('player') and true or false
end

-- With nothing to go on: indoors the inside (as a spot's), outdoors the highest; of the levels that have
-- a way here (can). Where the data does not tell them apart, the ground or the lowest numbered.
local function Guess(map, cx, cy, can)
	local list, walked = LevelsAt(map, cx, cy, NEAR)
	if list then
		if IsIndoors and IsIndoors() then
			local inside = Inside(list, walked)
			if can[inside] then return inside end
			for i = walked, #list do
				if can[list[i]] then return list[i] end
			end
		else
			for i = #list, 1, -1 do
				if can[list[i]] then return list[i] end
			end
		end
	end
	for n = 0, P.Levels(map) - 1 do
		if can[n] then return n end
	end
end

-- The level you are on at a place of a map whose data is loaded, and whether that is known (false: a
-- guess, or a place the data has no way at). Reading it is what follows you: Route.lua asks each time
-- it reads your place, and a ticker below asks meanwhile.
--
-- While you are on the trail of a route, the trail says which level it is on there (ns.TrailLevel,
-- Route.lua), and that settles what the map alone cannot: at the foot of a ramp the floor may go on
-- under it, and both are ways from where you were. It is taken only where it is a level you can have
-- walked to, so walking over a hill does not put you in the cave the trail runs through under it.
function L.Here(map, wx, wy)
	if not P.Use(map) then return 0, false end
	local levels = P.Levels(map)
	if levels < 2 then return 0, true end
	local cx, cy = P.CellOf(map, wx, wy)
	local now = GetTime()
	local last = here
	local fresh = last and last.map == map and now - last.at <= STALE
		and abs(cx - last.x) <= STEP and abs(cy - last.y) <= STEP and not Aloft()
	if fresh and cx == last.x and cy == last.y then       -- (not moved: as it was)
		last.at = now
		return last.level, last.sure
	end
	-- the trail's word: a level, false on a link of it (between two levels, or carried), nil off it
	local on = ns.TrailLevel and ns.TrailLevel(map, wx, wy)
	if fresh and on == false then
		last.at = now
		return last.level, last.sure
	end
	-- the levels that have a way here: in your own cell, or beside it where that has none
	local can, count, only = {}, 0, nil
	for reach = 0, NEAR do
		for n = 0, levels - 1 do
			local x, y = On(map, cx, cy, n, reach)
			if x then
				can[n] = { x, y }
				count, only = count + 1, n
			end
		end
		if count > 0 then break end
	end
	local level, sure
	if fresh then
		if count > 0 then
			-- where you can have walked to: on along your level, or the far end of a link close by
			local same = can[last.level]
			local stay = same and Walked(map, last.fx, last.fy, same[1], same[2])
			local over, took = {}, nil
			if not (stay and (on == nil or on == last.level)) then
				for _, link in ipairs(P.LinksNear(map, last.fx, last.fy, JOIN)) do
					local n = P.Level(map, link[3])
					local to = can[n]
					if to and not over[n] and abs(link[3] - to[1]) <= STEP and abs(link[4] - to[2]) <= STEP
						and Walked(map, link[3], link[4], to[1], to[2]) then
						over[n] = true
						took = took or n
					end
				end
			end
			if on and (over[on] or (stay and on == last.level)) then
				level = on
			elseif stay then
				level = last.level
			else
				level = took
			end
		end
		if not level then
			-- on nothing the data knows on a level you can have walked to (a lift, a boat, a roof, a
			-- floor the data has on no level): the level is kept, and so is the place you were followed
			-- to, to be followed on from
			last.at = now
			return last.level, false
		end
		sure = last.sure
	elseif count == 0 then
		here = nil
		return 0, false
	elseif count == 1 then
		level, sure = only, true
	elseif on and can[on] then
		level, sure = on, false
	else
		level, sure = Guess(map, cx, cy, can), false
	end
	here = { map = map, x = cx, y = cy, fx = can[level][1], fy = can[level][2], level = level, sure = sure, at = now }
	-- (the trail is drawn fainter where it is on another level than you: drawn again when yours changes)
	if last and last.map == map and last.level ~= level and ns.route and ns.RouteChanged then
		ns.Try('drawing', ns.RouteChanged)
	end
	return level, sure
end

-- The level you were last followed to on a map, without looking again: for drawing. nil: not known.
function L.Now(map)
	if here and here.map == map then return here.level end
	return nil
end

-- Where a route's last cell lies by the ground at its place, for the route's words: 'to an upper level'
-- (over the ground), 'to a lower level' (under it), or nil (on the ground, or the data does not say).
function L.Where(map, x, y)
	local level = P.Level(map, x)
	if level == 0 then return nil end
	local list = P.Spot(map, x, y)
	if not list then return nil end
	local mine, ground
	for i, n in ipairs(list) do
		if n == level then mine = i elseif n == 0 then ground = i end
	end
	if not (mine and ground) then return nil end
	return mine > ground and 'to an upper level' or 'to a lower level'
end

-- Whether you have arrived at a destination you stand at: on its level, where yours is known.
-- (dest.onLevel: the level its route ends on, set when the route is found.)
function L.Arrived(dest, map, wx, wy)
	local want = dest.onLevel
	if not want or not P.Use(map) or P.Levels(map) < 2 then return true end
	local level, sure = L.Here(map, wx, wy)
	return not sure or level == want
end

-- Followed also while no route is: once a second, on a map whose data a route has loaded.
local ticker
local function Tick()
	local x, y, map = ns.Place()
	if x and P.Use(map) and P.Levels(map) > 1 then L.Here(map, x, y) end
end
function L.Watch()
	if not ticker and C_Timer and C_Timer.NewTicker then
		ticker = C_Timer.NewTicker(1, function() ns.Try('following your level', Tick) end)
	end
end

---------------------------------------------------------------------------
-- Switch Level, /thread level
---------------------------------------------------------------------------
-- The levels of a list that can be gone to (the walked ones: from the lowest walked up), and where
-- `level` is among them (nil: not).
local function Walkable(list, walked, level)
	local out, at = {}, nil
	for i = walked, #list do
		out[#out + 1] = list[i]
		if list[i] == level then at = #out end
	end
	return out, at
end

-- The next level up of those at a place, round to the lowest after the highest. Returns the level and
-- 'above', 'below' or 'lowest'; nothing where there is one level to be on.
local function Next(map, cx, cy, level)
	local list, walked = LevelsAt(map, cx, cy, AROUND)
	if not list then return nil end
	local can, at = Walkable(list, walked, level)
	if #can < 2 then return nil end
	if not at then return can[1], 'lowest' end
	if at < #can then return can[at + 1], 'above' end
	return can[1], #can == 2 and 'below' or 'lowest'
end

local TO = { above = 'the level above', below = 'the level below', lowest = 'the lowest level' }

-- The destination goes to the next level at its spot, and the choice is kept for the spot.
local function SwitchDestination()
	local dest = ns.dest
	if not dest then
		ns.Print('No route to switch. Set a destination first; /thread level here switches the level you are on.')
		return
	end
	if not ns.Data(dest.map, true) then return end
	local cx, cy = P.CellOf(dest.map, dest.x, dest.y)
	local now = dest.onLevel
	if not now then
		local x = L.Cell(dest.map, dest.x, dest.y, dest.level, 24)
		now = x and P.Level(dest.map, x) or 0
	end
	local level, how = Next(dest.map, cx, cy, now)
	if not level then
		ns.Print('Your destination has one level only.')
		return
	end
	local list, walked = P.Spot(dest.map, cx, cy)
	-- (the choice the rule would make anyway is not kept: the spot is then as any other)
	Choose(dest.map, cx, cy, not (list and Inside(list, walked) == level) and level or nil)
	dest.level, dest.onLevel = level, nil
	ns.Print(('Routing to %s.'):format(TO[how]))
	ns.Plan(false)
end

-- The level you are taken to be on goes to the next one at your place.
local function SwitchHere()
	local x, y, map = ns.Place()
	if not x then
		ns.Print('Your position is not available here.')
		return
	end
	if not ns.Data(map, true) then return end
	local cx, cy = P.CellOf(map, x, y)
	local now = L.Here(map, x, y)
	local level, how = Next(map, cx, cy, now)
	local fx, fy
	if level then fx, fy = On(map, cx, cy, level, AROUND) end
	if not fx then
		ns.Print('Your location has one level only.')
		return
	end
	here = { map = map, x = cx, y = cy, fx = fx, fy = fy, level = level, sure = true, at = GetTime() }
	ns.Print(('You are now on %s.'):format(TO[how]))
	if ns.dest then
		ns.Plan(false)
	elseif ns.RouteChanged then
		ns.RouteChanged()
	end
end

function ns.LevelSay(rest)
	if rest == 'here' then
		SwitchHere()
	elseif rest == nil or rest == '' then
		SwitchDestination()
	else
		ns.Print('Usage: /thread level (your destination goes to the next level at its location), /thread level here (the level you are on)')
	end
end

-- For /thread where: the levels at your place and the one you are taken to be on, or nil where there
-- is one. counted from the lowest floor.
function L.Say(map, wx, wy)
	if not P.Use(map) or P.Levels(map) < 2 then return nil end
	local cx, cy = P.CellOf(map, wx, wy)
	local list, walked = LevelsAt(map, cx, cy, NEAR)
	if not list then return nil end
	local level, sure = L.Here(map, wx, wy)
	local can, at = Walkable(list, walked, level)
	if #can < 2 or not at then return nil end
	return ('Levels here: %d. You are on level %d, counted from the lowest%s.'):format(#can, at,
		sure and '' or ' (a guess; /thread level here switches it)')
end

BINDING_NAME_PATCHWERKFOREVER_THREAD_LEVEL = 'Switch Level'
function PatchwerkForever_Thread_Routes_Level() ns.Try('level', ns.LevelSay, '') end

L.Watch()
