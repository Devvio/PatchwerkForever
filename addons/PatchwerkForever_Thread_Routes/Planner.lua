-- Routes (Thread): the planner.
--
-- Finds the quickest way over the ground (and, if asked, by flight path) between two places on a
-- map. It uses no game function, so the same file is run outside the game against the Python
-- prototype it was written from (tools: lua_trips.py).
--
-- The ground is a grid of cells of about 4.17 yards, cut into blocks of 32 x 32. Each block has
-- gates on its edges and the cost of walking between them (the map data, see pack.py). A route is:
-- from the start to its block's gates, from gate to gate across the map, from the goal's block's
-- gates to the goal. Costs are seconds at running speed.
--
-- Cells are (x, y) counted east and south from the map's north-west corner. A gate's number is
-- block * gates + its place in the block; a block's is y * row + x (the map data says what `gates` and
-- `row` are: 64 and 1024, and 32 and 256 in data packed before levels). A flight point in the air is
-- minus its id.
--
-- Levels: the ground is level 0. What lies over or under it (an upper floor, a cellar, a mine under a
-- hill, a city under a ruin) is on levels 1 and up, each a copy of the map's grid `wide` cells (8192)
-- further east than the one under it: cell (x, y) of level n is (x + n * wide, y). The levels are joined
-- by links, where a stair, a ramp or a cave's mouth leads from one to the other; nothing else here
-- knows of them, but WorldOf, the search's guess, and Level and OnLevel below.
--
-- Two search options change what a route costs (not the time it really takes, which is kept beside it):
--   roads    ground off the roads costs D.road.off times as much (the map data says how much), so a route
--            joins the nearest road and keeps to it, leaving it only near its ends or where the road goes
--            far out of the way. The roads' own cost is the plain one, so the guess below stays a true least.
--   penalty  function(map, world x, world y) giving 1 or more: what entering a gate there costs is
--            multiplied by it (asked once a gate a search). It only raises costs, so the guess stays true.

local ADDON, ns = ...
local P = {}
ns.Planner = P

local byte, rep, char, concat = string.byte, string.rep, string.char, table.concat
local floor, sqrt, huge, abs, min, max = math.floor, math.sqrt, math.huge, math.abs, math.min, math.max
local BLOCK = 32
local SQ2 = sqrt(2)
local TILES_KEPT = 48                -- decoded tiles kept (16 KB each)

-- Set by the game side so a long search gives way to the next frame; left unset outside the game.
P.clock, P.budget, P.deadline = nil, 4, 0

local function breathe()
	if P.clock and P.clock() > P.deadline then
		coroutine.yield()
	end
end

---------------------------------------------------------------------------
-- A map's data, decoded as needed
---------------------------------------------------------------------------
local maps = {}

function P.Use(id)
	local s = maps[id]
	if s then return s end
	local D = PatchwerkForever_Thread_RoutesData and PatchwerkForever_Thread_RoutesData[id]
	if not (D and D.links and D.cells and D.graph) then return nil end
	s = {
		id = id, D = D,
		cell = D.cell, edge = 32 * D.tile,
		step = D.cell / D.speed, tick = D.tick,
		factor = { [0] = 0, D.factor[1], D.factor[2], D.factor[3] },
		tiles = {}, tileCount = 0, blocks = {}, far = {},
		-- the roads, where the data has them: off the road a cell costs `off` times as much
		off = D.road and D.roads and D.roadgraph and D.road.off or nil,
		rtiles = {}, rtileCount = 0,
		-- how the data numbers things (pack.py): blocks in a row, gates a block at most, tiles in a row; and
		-- the levels: how many, and how many cells east each lies of the one under it
		row = D.row or 256, gates = D.gates or 32, trow = D.trow or 64,
		wide = D.wide or 8192, levels = D.levels or 1,
		spots = {}, spotCount = 0,
	}
	s.across = s.wide / BLOCK            -- blocks across a level
	for _, l in ipairs(D.links) do
		local a, b = l[1] * s.gates + l[2], l[3] * s.gates + l[4]
		local t = s.far[a]; if not t then t = {}; s.far[a] = t end
		t[#t + 1] = b; t[#t + 1] = l[5]
		if not l[6] then                 -- (a 1 here: one way only, a drop)
			t = s.far[b]; if not t then t = {}; s.far[b] = t end
			t[#t + 1] = a; t[#t + 1] = l[5]
		end
	end
	maps[id] = s
	return s
end

function P.Forget()                  -- lets go of everything decoded (after a search, to give memory back)
	for _, s in pairs(maps) do
		s.tiles, s.tileCount, s.blocks = {}, 0, {}
		s.rtiles, s.rtileCount = {}, 0
		s.spots, s.spotCount = {}, 0
	end
end

P.HasRoads = function(id) local s = P.Use(id); return s and s.off ~= nil or false end

local KIND = { [0] = char(0), char(1), char(2), char(3) }

local function tileOf(s, key)        -- a tile's 128 x 128 cells as a string of kinds, or false
	local t = s.tiles[key]
	if t ~= nil then return t end
	local text = s.D.cells[key]
	if not text then
		s.tiles[key] = false
		return false
	end
	if s.tileCount >= TILES_KEPT then
		s.tiles, s.tileCount = {}, 0
	end
	local out, n, i, len = {}, 0, 1, #text
	while i <= len do
		local v = byte(text, i) - 62
		local k = v % 4
		local run = (v - k) / 4
		if run == 0 then
			run = (byte(text, i + 1) - 62) + (byte(text, i + 2) - 62) * 64 + 1
			i = i + 3
		else
			i = i + 1
		end
		n = n + 1
		out[n] = rep(KIND[k], run)
	end
	t = concat(out)
	s.tiles[key] = t
	s.tileCount = s.tileCount + 1
	return t
end

local function kindAt(s, x, y)       -- 0 no way, 1 walk, 2 wade, 3 swim
	if x < 0 or y < 0 or x >= s.wide * s.levels or y >= 8192 then return 0 end
	local t = tileOf(s, floor(y / 128) * s.trow + floor(x / 128))
	if not t then return 0 end
	return byte(t, (y % 128) * 128 + x % 128 + 1)
end
P.KindAt = function(id, x, y) local s = P.Use(id); return s and kindAt(s, x, y) or 0 end

-- A tile's road marks: a string of 128 x 128 bytes, 1 on a road, else 0; false for a tile with no road.
-- Packed as runs, off the road and on it by turns, starting off it: a run is one character (0 to 62),
-- or the character for 63 and then the length in two (low six bits first).
local ROADS = { [false] = char(0), [true] = char(1) }

local function roadTileOf(s, key)
	local t = s.rtiles[key]
	if t ~= nil then return t end
	local text = s.D.roads and s.D.roads[key]
	if not text then
		s.rtiles[key] = false
		return false
	end
	if s.rtileCount >= TILES_KEPT then
		s.rtiles, s.rtileCount = {}, 0
	end
	local out, n, i, len, on = {}, 0, 1, #text, false
	while i <= len do
		local v = byte(text, i) - 62
		if v == 63 then
			v = (byte(text, i + 1) - 62) + (byte(text, i + 2) - 62) * 64
			i = i + 3
		else
			i = i + 1
		end
		if v > 0 then
			n = n + 1
			out[n] = rep(ROADS[on], v)
		end
		on = not on
	end
	t = concat(out)
	s.rtiles[key] = t
	s.rtileCount = s.rtileCount + 1
	return t
end

local function roadAt(s, x, y)       -- 1 on a road, else 0
	if x < 0 or y < 0 or x >= s.wide * s.levels or y >= 8192 then return 0 end
	local t = roadTileOf(s, floor(y / 128) * s.trow + floor(x / 128))
	if not t then return 0 end
	return byte(t, (y % 128) * 128 + x % 128 + 1)
end
P.RoadAt = function(id, x, y) local s = P.Use(id); return s and s.off and roadAt(s, x, y) or 0 end

-- What a cell costs to cross, as a share of a plain walk (0: no way). roads: the off-road multiplier, or nil.
local function priceAt(s, x, y, roads)
	local k = kindAt(s, x, y)
	if k == 0 then return 0, 0 end
	local f = s.factor[k]
	if roads and roadAt(s, x, y) ~= 1 then f = f * roads end
	return f, k
end

local function blockOf(s, key)       -- a block's gates and the walks between them, or false
	local b = s.blocks[key]
	if b ~= nil then return b end
	local text = s.D.graph[key]
	if not text then
		s.blocks[key] = false
		return false
	end
	local n = byte(text, 1) - 62
	-- adj[gate]: { other gate, seconds, seconds with roads, seconds really taken on the way roads choose, ... }
	b = { n = n, r = {}, c = {}, k = {}, at = {}, adj = {}, rd = {} }
	local p = 2
	for i = 0, n - 1 do
		local v = byte(text, p) - 62 + (byte(text, p + 1) - 62) * 64
		p = p + 2
		local r = v % 32
		local c = ((v - r) / 32) % 32
		b.r[i], b.c[i], b.k[i] = r, c, floor(v / 1024)
		b.at[r * 32 + c] = i
		b.adj[i] = {}
	end
	local walks = byte(text, p) - 62 + (byte(text, p + 1) - 62) * 64
	p = p + 2
	local tick = s.tick
	-- with roads: each walk's cost with roads (three characters) and the time the way it then takes really
	-- takes (two), in the same order; a block with no road has none (off the road all through: the plain
	-- walk, costing `off` times as much)
	local road, q, off = s.off and s.D.roadgraph[key], 1, s.off or 1
	for _ = 1, walks do
		local i, j = byte(text, p) - 62, byte(text, p + 1) - 62
		local cost = (byte(text, p + 2) - 62 + (byte(text, p + 3) - 62) * 64) * tick
		p = p + 4
		local rcost, real = cost * off, cost
		if road then
			rcost = (byte(road, q) - 62 + (byte(road, q + 1) - 62) * 64 + (byte(road, q + 2) - 62) * 4096) * tick
			real = (byte(road, q + 3) - 62 + (byte(road, q + 4) - 62) * 64) * tick
			q = q + 5
		end
		local a = b.adj[i]; a[#a + 1] = j; a[#a + 1] = cost; a[#a + 1] = rcost; a[#a + 1] = real
		a = b.adj[j]; a[#a + 1] = i; a[#a + 1] = cost; a[#a + 1] = rcost; a[#a + 1] = real
	end
	s.blocks[key] = b
	return b
end

local function gateRoad(s, key, b, i)  -- whether a gate's cell is on a road (1) or not (0)
	local v = b.rd[i]
	if v == nil then
		v = roadAt(s, (key % s.row) * BLOCK + b.c[i], floor(key / s.row) * BLOCK + b.r[i])
		b.rd[i] = v
	end
	return v
end

---------------------------------------------------------------------------
-- A small heap: the cheapest first
---------------------------------------------------------------------------
local function push(h, key, a, b)
	local n = h.n + 1
	h.n = n
	local keys, as, bs = h.k, h.a, h.b
	while n > 1 do
		local up = floor(n / 2)
		if keys[up] <= key then break end
		keys[n], as[n], bs[n] = keys[up], as[up], bs[up]
		n = up
	end
	keys[n], as[n], bs[n] = key, a, b
end

local function pop(h)
	local keys, as, bs = h.k, h.a, h.b
	local n = h.n
	local key, a, b = keys[1], as[1], bs[1]
	local lk, la, lb = keys[n], as[n], bs[n]
	keys[n], as[n], bs[n] = nil, nil, nil
	n = n - 1
	h.n = n
	if n > 0 then
		local i = 1
		while true do
			local child = i * 2
			if child > n then break end
			if child < n and keys[child + 1] < keys[child] then child = child + 1 end
			if keys[child] >= lk then break end
			keys[i], as[i], bs[i] = keys[child], as[child], bs[child]
			i = child
		end
		keys[i], as[i], bs[i] = lk, la, lb
	end
	return key, a, b
end

local function heap()
	return { n = 0, k = {}, a = {}, b = {} }
end

---------------------------------------------------------------------------
-- Inside one block: the cheapest walk from a cell to every cell it can reach
---------------------------------------------------------------------------
local MOVES = { 1, 0, 1, -1, 0, 1, 0, 1, 1, 0, -1, 1, 1, 1, SQ2, 1, -1, SQ2, -1, 1, SQ2, -1, -1, SQ2 }

-- Returns cost, parent and the time really taken, all indexed by row * 32 + column + 1. With `target` it stops
-- once that is reached. roads: the off-road multiplier (cost is then the cost with roads), or nil.
local function spread(s, bx, by, r0, c0, target, roads)
	local f, factor = {}, s.factor
	local g = roads and {} or f              -- (the plain shares, for the time really taken)
	local x0, y0 = bx * BLOCK, by * BLOCK
	local tkey = floor(y0 / 128) * s.trow + floor(x0 / 128)
	local t = tileOf(s, tkey)
	local cost, parent = {}, {}
	local real = roads and {} or cost
	if not t then return cost, parent, real end
	local rt = roads and roadTileOf(s, tkey)
	local base = (y0 % 128) * 128 + x0 % 128
	for r = 0, 31 do
		local at = base + r * 128
		for c = 0, 31 do
			local v = factor[byte(t, at + c + 1)]
			if roads then
				g[r * 32 + c + 1] = v
				if not (rt and byte(rt, at + c + 1) == 1) then v = v * roads end
			end
			f[r * 32 + c + 1] = v
		end
	end
	local start = r0 * 32 + c0 + 1
	if f[start] == 0 then return cost, parent, real end
	local step = s.step
	cost[start] = 0
	real[start] = 0
	local h = heap()
	push(h, 0, start, 0)
	while h.n > 0 do
		local d, at = pop(h)
		if d <= cost[at] then
			if at == target then break end
			local r = floor((at - 1) / 32)
			local c = (at - 1) % 32
			local here = f[at]
			for m = 1, 24, 3 do
				local dr, dc = MOVES[m], MOVES[m + 1]
				local rr, cc = r + dr, c + dc
				if rr >= 0 and cc >= 0 and rr < 32 and cc < 32 then
					local to = rr * 32 + cc + 1
					local there = f[to]
					-- no cutting a corner the ground does not allow
					if there ~= 0 and (dr == 0 or dc == 0 or (f[r * 32 + cc + 1] ~= 0 and f[rr * 32 + c + 1] ~= 0)) then
						local nd = d + step * MOVES[m + 2] * (here + there) / 2
						if nd < (cost[to] or huge) then
							cost[to] = nd
							parent[to] = at
							if roads then real[to] = real[at] + step * MOVES[m + 2] * (g[at] + g[to]) / 2 end
							push(h, nd, to, 0)
						end
					end
				end
			end
		end
	end
	return cost, parent, real
end

---------------------------------------------------------------------------
-- Places
---------------------------------------------------------------------------
function P.CellOf(id, worldX, worldY)
	local s = P.Use(id)
	if not s then return nil end
	return floor((s.edge - worldY) / s.cell), floor((s.edge - worldX) / s.cell)
end

function P.WorldOf(id, x, y)          -- the middle of a cell (on whatever level it is)
	local s = P.Use(id)
	return s.edge - (y + 0.5) * s.cell, s.edge - (x % s.wide + 0.5) * s.cell
end

-- Levels (see the top of this file). Levels: how many the map's data has (1: the ground alone). Level: the
-- level a cell is on. OnLevel: the cell over or under a cell, on another level (it may be no way there).
function P.Levels(id)
	local s = P.Use(id)
	return s and s.levels or 1
end

function P.Level(id, x)
	local s = P.Use(id)
	return s and floor(x / s.wide) or 0
end

function P.OnLevel(id, x, level)
	local s = P.Use(id)
	return s and (x % s.wide + level * s.wide) or x
end

-- A spot of the map that has more than one level (Spots<n>.lua; the tools' pack_spots): its levels from the
-- lowest floor to the highest, and which of them is the lowest that is walked (water under a deck is a
-- level too, but not one to be on). Nothing where the data has one level there at most, or was packed
-- without this.
local SPOTS_KEPT = 24
local spotLists = {}                 -- by a cell's number: { levels = { lowest, ..., highest }, walked = index }
local function spotsOf(s, key)       -- a ground tile's spots: { [cell's index] = its number }, or false
	local t = s.spots[key]
	if t ~= nil then return t end
	local text = s.D.spots and s.D.spots[key]
	if not text then
		s.spots[key] = false
		return false
	end
	if s.spotCount >= SPOTS_KEPT then
		s.spots, s.spotCount = {}, 0
	end
	t = {}
	local at = 0
	for i = 1, #text, 5 do
		at = at + (byte(text, i) - 62) + (byte(text, i + 1) - 62) * 64
		local code = (byte(text, i + 3) - 62) + (byte(text, i + 4) - 62) * 64
		for _ = 1, byte(text, i + 2) - 62 do
			t[at] = code
			at = at + 1
		end
	end
	s.spots[key] = t
	s.spotCount = s.spotCount + 1
	return t
end

-- The levels at cell (x, y), whatever level x is given on: { lowest, ..., highest } and the index of the
-- lowest walked one; nil where there is one level or none. (The table is shared: not to be changed.)
function P.Spot(id, x, y)
	local s = P.Use(id)
	if not s or y < 0 or y >= 8192 then return nil end
	x = x % s.wide
	local t = spotsOf(s, floor(y / 128) * s.trow + floor(x / 128))
	local code = t and t[(y % 128) * 128 + x % 128]
	if not code then return nil end
	local list = spotLists[code]
	if not list then
		list = { levels = {}, walked = floor(code / 625) + 1 }
		local order = code % 625
		while order > 0 do
			list.levels[#list.levels + 1] = order % 5 - 1
			order = floor(order / 5)
		end
		spotLists[code] = list
	end
	return list.levels, list.walked
end

function P.Nearest(id, x, y, reach)   -- the nearest cell a character can stand on, or nil
	local s = P.Use(id)
	if not s then return nil end
	if kindAt(s, x, y) ~= 0 then return x, y end
	for radius = 1, reach or 12 do
		local best, bx, by
		for d = -radius, radius do
			for side = 1, 4 do
				local cx, cy
				if side == 1 then cx, cy = x + d, y - radius
				elseif side == 2 then cx, cy = x + d, y + radius
				elseif side == 3 then cx, cy = x - radius, y + d
				else cx, cy = x + radius, y + d end
				if kindAt(s, cx, cy) ~= 0 then
					local far = (cx - x) * (cx - x) + (cy - y) * (cy - y)
					if not best or far < best then best, bx, by = far, cx, cy end
				end
			end
		end
		if best then return bx, by end
	end
	return nil
end

---------------------------------------------------------------------------
-- The search
---------------------------------------------------------------------------
local function position(s, air, node)
	if node < 0 then
		local p = air.pos[node]
		return p[1], p[2]
	end
	local key = floor(node / s.gates)
	local b = blockOf(s, key)
	local i = node % s.gates
	return (key % s.row) * BLOCK + b.c[i], floor(key / s.row) * BLOCK + b.r[i]
end

-- The links (the ways the ground does not show, and the joins between levels) with an end within `reach`
-- cells of cell (x, y), on that cell's level: a list of { that end's x, y, the other end's x, y }.
function P.LinksNear(id, x, y, reach)
	local s = P.Use(id)
	local list = {}
	if not s then return list end
	local level = floor(x / s.wide)
	local west, east = max(level * s.wide, x - reach), min((level + 1) * s.wide - 1, x + reach)
	for by = floor(max(0, y - reach) / BLOCK), floor(min(8191, y + reach) / BLOCK) do
		for bx = floor(west / BLOCK), floor(east / BLOCK) do
			local key = by * s.row + bx
			local b = blockOf(s, key)
			if b then
				for i = 0, b.n - 1 do
					local far = s.far[key * s.gates + i]
					if far then
						local ax, ay = bx * BLOCK + b.c[i], by * BLOCK + b.r[i]
						if abs(ax - x) <= reach and abs(ay - y) <= reach then
							for k = 1, #far, 2 do
								local ox, oy = position(s, nil, far[k])
								list[#list + 1] = { ax, ay, ox, oy }
							end
						end
					end
				end
			end
		end
	end
	return list
end

-- The flight points of one side that the character knows, ready for a search. Each way out of a node is
-- { node, cost, seconds really taken }; roads: the off-road multiplier (the walks to the flight master then
-- cost as roads have them), or nil.
local function flights(s, side, known, roads)
	local D = s.D
	if not side or not D.points then return nil end
	local air = { pos = {}, out = {}, fromGate = {}, cells = {}, point = {} }
	local board, land = D.air.board, D.air.land
	local any = false
	local function add(t, node, cost, real)
		t[#t + 1] = node; t[#t + 1] = cost; t[#t + 1] = real
	end
	for _, p in ipairs(D.points) do
		local id = p[1]
		if p[5]:find(side, 1, true) and (not known or known[id]) then
			-- (p[3], p[4]: its place, a cell of the ground; p[10]: the level it stands on, where not the ground)
			local x, y, climb = p[3] + (p[10] or 0) * s.wide, p[4], p[7]
			air.pos[-id] = { x, y }
			air.point[-id] = p
			local out = {}
			air.out[-id] = out
			if p[6] then
				local key = floor(y / BLOCK) * s.row + floor(x / BLOCK)
				local legs, stride = p[8], 2
				if roads and p[9] then legs, stride = p[9], 3 end      -- { gate, cost with roads, seconds, ... }
				for n = 1, #legs, stride do
					local gate = key * s.gates + legs[n]
					local cost = legs[n + 1]
					local real = stride == 3 and legs[n + 2] or cost
					if roads and stride == 2 then cost = cost * roads end
					local from = air.fromGate[gate]
					if not from then from = {}; air.fromGate[gate] = from end
					add(from, -id, cost + board + climb, real + board + climb)
					add(out, gate, cost + land + climb, real + land + climb)
				end
				air.cells[#air.cells + 1] = -id
				any = true
			end
		end
	end
	if not any then return nil end
	for _, f in ipairs(D.flights) do
		local out = air.out[-f[1]]
		if out and air.out[-f[2]] then
			add(out, -f[2], f[3], f[3])
		end
	end
	return air
end

-- From cell (sx, sy) to cell (gx, gy), both ones a character can stand on.
-- opts.side "A" or "H" to use that side's flight paths; opts.known { [flight point id] = true } to use only those.
-- opts.roads true to keep to the roads (where the map's data has them); opts.penalty function(map, world x,
-- world y) -> a multiplier of 1 or more on what entering a gate there costs (see the top of this file).
-- Returns nil where there is no way, or { cost = what the search weighs it at, real = seconds it really takes,
-- nodes = { gate or flight point, ... }, expanded = n, air =, roads = the off-road multiplier used or nil }.
function P.Route(id, sx, sy, gx, gy, opts)
	local s = P.Use(id)
	if not s then return nil end
	opts = opts or {}
	local roads = opts.roads and s.off or nil
	local pen = type(opts.penalty) == 'function' and opts.penalty or nil
	local step, factor = s.step, s.factor
	local sbx, sby, gbx, gby = floor(sx / BLOCK), floor(sy / BLOCK), floor(gx / BLOCK), floor(gy / BLOCK)
	local row, gates, wide, span = s.row, s.gates, s.wide, s.across
	local skey, gkey = sby * row + sbx, gby * row + gbx
	local scost, _, sreal = spread(s, sbx, sby, sy % BLOCK, sx % BLOCK, nil, roads)
	local gcost, _, greal = spread(s, gbx, gby, gy % BLOCK, gx % BLOCK, nil, roads)
	local air = flights(s, opts.side, opts.known, roads)

	local goalLeg, goalReal = {}, {}
	local gb = blockOf(s, gkey)
	if gb then
		for i = 0, gb.n - 1 do
			local at = gb.r[i] * 32 + gb.c[i] + 1
			if gcost[at] then
				goalLeg[gkey * gates + i], goalReal[gkey * gates + i] = gcost[at], greal[at]
			end
		end
	end
	local best, bestReal, bestNode = huge, huge, nil
	if skey == gkey then
		local at = (gy % BLOCK) * 32 + gx % BLOCK + 1
		best, bestReal = scost[at] or huge, sreal[at] or huge
	end

	-- the least a route can still cost from a node: on foot straight to the goal, or, with flights, flying
	-- straight there and then walking from the flight point nearest the goal. (A road costs a plain walk, and
	-- the rest more, so this stays the least with roads; a penalty only adds.)
	-- (As the crow flies whatever levels the two are on: a level's cells lie `wide` east of those under them.)
	local lastWalk, fly = 0, s.cell / (s.D.air and s.D.air.speed or 32)
	local ggx = gx % wide
	if air then
		lastWalk = huge
		for _, node in ipairs(air.cells) do
			local p = air.pos[node]
			local px = p[1] % wide
			local d = sqrt((px - ggx) * (px - ggx) + (p[2] - gy) * (p[2] - gy)) * step
			if d < lastWalk then lastWalk = d end
		end
	end
	local function guess(node)
		local x, y = position(s, air, node)
		x = x % wide
		local d = sqrt((x - ggx) * (x - ggx) + (y - gy) * (y - gy))
		if air then
			return min(d * step, max(lastWalk, d * fly))
		end
		return d * step
	end

	-- the penalty for entering a gate, asked once a gate (a flight point in the air has none: landing does)
	local weights = {}
	local function weigh(node)
		local m = weights[node]
		if m then return m end
		m = 1
		if node >= 0 then
			local x, y = position(s, air, node)
			local ok, v = pcall(pen, id, s.edge - (y + 0.5) * s.cell, s.edge - (x % wide + 0.5) * s.cell)
			if ok and type(v) == 'number' and v > 1 then m = v end
		end
		weights[node] = m
		return m
	end

	local dist, real, parent, h = {}, {}, {}, heap()
	-- cost: what the step to the node costs as the search weighs it (before a penalty); took: the seconds it takes
	local function reach(node, d, cost, from, took)
		local nd = d + (pen and cost * weigh(node) or cost)
		if nd < (dist[node] or huge) then
			dist[node] = nd
			real[node] = took
			parent[node] = from
			push(h, nd + guess(node), node, nd)
		end
	end

	local sb = blockOf(s, skey)
	if sb then
		for i = 0, sb.n - 1 do
			local at = sb.r[i] * 32 + sb.c[i] + 1
			if scost[at] then reach(skey * gates + i, 0, scost[at], false, sreal[at]) end
		end
	end
	-- a flight master in the start's own block is walked to directly, and one in the goal's block walked from
	if air then
		local board, land = s.D.air.board, s.D.air.land
		for _, node in ipairs(air.cells) do
			local p = air.pos[node]
			local key = floor(p[2] / BLOCK) * row + floor(p[1] / BLOCK)
			local at = (p[2] % BLOCK) * 32 + p[1] % BLOCK + 1
			local climb = air.point[node][7]
			if key == skey and scost[at] then
				reach(node, 0, scost[at] + board + climb, false, sreal[at] + board + climb)
			end
			if key == gkey and gcost[at] then
				goalLeg[node], goalReal[node] = gcost[at] + land + climb, greal[at] + land + climb
			end
		end
	end

	-- across a block's edge, from gate i of block b (key) to gate j of block nb (nkey): its cost and its seconds
	local function across(key, b, i, nkey, nb, j)
		local fa, fb = factor[b.k[i]], factor[nb.k[j]]
		local took = step * (fa + fb) / 2
		if not roads then return took, took end
		if gateRoad(s, key, b, i) ~= 1 then fa = fa * roads end
		if gateRoad(s, nkey, nb, j) ~= 1 then fb = fb * roads end
		return step * (fa + fb) / 2, took
	end

	local expanded = 0
	while h.n > 0 do
		local f, at, d = pop(h)
		if d <= dist[at] then
			if f >= best then break end
			expanded = expanded + 1
			if expanded % 64 == 0 then breathe() end
			local rd = real[at]
			local leg = goalLeg[at]
			if leg and d + leg < best then
				best, bestReal, bestNode = d + leg, rd + goalReal[at], at
			end
			if at < 0 then
				local out = air.out[at]
				for n = 1, #out, 3 do
					reach(out[n], d, out[n + 1], at, rd + out[n + 2])
				end
			else
				local key = floor(at / gates)
				local i = at % gates
				local b = blockOf(s, key)
				local adj = b.adj[i]
				local base = key * gates
				if roads then
					for n = 1, #adj, 4 do
						reach(base + adj[n], d, adj[n + 2], at, rd + adj[n + 3])
					end
				else
					for n = 1, #adj, 4 do
						reach(base + adj[n], d, adj[n + 1], at, rd + adj[n + 1])
					end
				end
				-- across the block's edge
				local r, c = b.r[i], b.c[i]
				-- (not from a level's east edge onto the west edge of the level beside it in the numbering)
				local bx = key % row
				local nkey, j
				if c == 31 and (bx + 1) % span ~= 0 then
					nkey = key + 1
					local nb = blockOf(s, nkey)
					j = nb and nb.at[r * 32]
					if j then
						local cost, took = across(key, b, i, nkey, nb, j)
						reach(nkey * gates + j, d, cost, at, rd + took)
					end
				elseif c == 0 and bx % span ~= 0 then
					nkey = key - 1
					local nb = blockOf(s, nkey)
					j = nb and nb.at[r * 32 + 31]
					if j then
						local cost, took = across(key, b, i, nkey, nb, j)
						reach(nkey * gates + j, d, cost, at, rd + took)
					end
				end
				if r == 31 then
					nkey = key + row
					local nb = blockOf(s, nkey)
					j = nb and nb.at[c]
					if j then
						local cost, took = across(key, b, i, nkey, nb, j)
						reach(nkey * gates + j, d, cost, at, rd + took)
					end
				elseif r == 0 and key >= row then
					nkey = key - row
					local nb = blockOf(s, nkey)
					j = nb and nb.at[31 * 32 + c]
					if j then
						local cost, took = across(key, b, i, nkey, nb, j)
						reach(nkey * gates + j, d, cost, at, rd + took)
					end
				end
				-- tunnels, bridges and lifts: as built, so a road's cost (a plain walk) with roads too
				local far = s.far[at]
				if far then
					for n = 1, #far, 2 do
						reach(far[n], d, far[n + 1], at, rd + far[n + 1])
					end
				end
				local up = air and air.fromGate[at]
				if up then
					for n = 1, #up, 3 do
						reach(up[n], d, up[n + 1], at, rd + up[n + 2])
					end
				end
			end
		end
	end

	if best == huge then return nil end
	local nodes, at = {}, bestNode
	while at do
		nodes[#nodes + 1] = at
		at = parent[at]
	end
	for i = 1, floor(#nodes / 2) do
		nodes[i], nodes[#nodes + 1 - i] = nodes[#nodes + 1 - i], nodes[i]
	end
	return { cost = best, real = bestReal, nodes = nodes, expanded = expanded, air = air, roads = roads }
end

---------------------------------------------------------------------------
-- A smoother line: detours cut out, then corners rounded
---------------------------------------------------------------------------
-- The search walks from cell to cell in eight directions, so its path zig-zags. Here a stretch of it is
-- replaced by the straight line between its ends wherever that line stays on ground, costs no more than
-- the stretch did and swims no more of it; then the corners left are rounded. Links and flights, and the
-- points at their ends, are left alone.
P.smooth = true                      -- false: the line as the search walked it; "straight": corners not rounded
local MARGIN = 0.25                  -- cells kept clear on each side of a straight stretch (about a yard)
local SLACK = 1e-6
local ROUND = 6                      -- a corner's rounding starts this many cells before it, at most (25 yards)
local SHARP = 3.0                    -- a corner turning more than this (all but back on itself) is left as it is
-- How finely corners are rounded: the most the line turns at one point of a rounded corner, and the turn below
-- which a corner is left as it is (radians: 0.35 is 20 degrees). The first that keeps the line under POINTS is used.
local FINE = { { 0.35, 0.12 }, { 0.45, 0.26 }, { 0.6, 0.4 }, { 0.8, 0.55 }, { 4, 0.7 } }
local PIECE = 1.5                    -- cells between two points of a rounded corner, at least
local POINTS = 300                   -- about the most points a line is given
local worked = 0

-- The straight line from (x0, y0) to (x1, y1), here with the cells' corners at whole numbers. Returns what
-- walking it is priced at (cells, weighted as the search weights them) and how much of it is deep water;
-- or nil where it leaves the ground or slips between two cells that are no way.
local function ray(s, x0, y0, x1, y1, roads)
	if kindAt(s, floor(x1), floor(y1)) == 0 then return nil end
	local dx, dy = x1 - x0, y1 - y0
	local len = sqrt(dx * dx + dy * dy)
	local cx, cy = floor(x0), floor(y0)
	local sx, sy = dx > 0 and 1 or -1, dy > 0 and 1 or -1
	local tx, ty, px, py = huge, huge, huge, huge      -- when the next edge of a cell is met, and how far apart they come
	if dx ~= 0 then
		px = abs(1 / dx)
		tx = ((dx > 0 and cx + 1 or cx) - x0) / dx
	end
	if dy ~= 0 then
		py = abs(1 / dy)
		ty = ((dy > 0 and cy + 1 or cy) - y0) / dy
	end
	local t, price, swum = 0, 0, 0
	while true do
		local f, k = priceAt(s, cx, cy, roads)
		if k == 0 then return nil end
		worked = worked + 1
		if worked % 256 == 0 then breathe() end
		local nt = min(tx, ty)
		if nt > 1 then nt = 1 end
		local part = (nt - t) * len
		price = price + part * f
		if k == 3 then swum = swum + part end
		if nt >= 1 then return price, swum end
		if tx < ty - 1e-9 then
			cx, tx = cx + sx, tx + px
		elseif ty < tx - 1e-9 then
			cy, ty = cy + sy, ty + py
		else                                              -- through a corner: not between two cells that are no way
			if kindAt(s, cx + sx, cy) == 0 or kindAt(s, cx, cy + sy) == 0 then return nil end
			cx, cy, tx, ty = cx + sx, cy + sy, tx + px, ty + py
		end
		t = nt
	end
end

-- The same between two points of a line (a cell's middle at whole numbers), with room on both sides.
-- `middle`: also along the line itself, for points that are not the middles of cells.
local function sight(s, ax, ay, bx, by, middle, roads)
	local dx, dy = bx - ax, by - ay
	local len = sqrt(dx * dx + dy * dy)
	if len == 0 then return 0, 0 end
	if middle and not ray(s, ax + 0.5, ay + 0.5, bx + 0.5, by + 0.5, roads) then return nil end
	local ox, oy = -dy / len * MARGIN, dx / len * MARGIN
	local p1, w1 = ray(s, ax + 0.5 + ox, ay + 0.5 + oy, bx + 0.5 + ox, by + 0.5 + oy, roads)
	if not p1 then return nil end
	local p2, w2 = ray(s, ax + 0.5 - ox, ay + 0.5 - oy, bx + 0.5 - ox, by + 0.5 - oy, roads)
	if not p2 then return nil end
	return (p1 + p2) / 2, (w1 + w2) / 2
end

-- The cell-by-cell points with the detours cut out: each point kept is the farthest one seen from the one before.
local function straighten(s, points, roads)
	local count = #points
	-- what the path is priced at up to each point, and how much of it is deep water
	local price, wet = { 0 }, { 0 }
	local f0, k0 = priceAt(s, points[1][1], points[1][2], roads)
	for n = 2, count do
		local a, b = points[n - 1], points[n]
		local f1, k1 = priceAt(s, b[1], b[2], roads)
		if b[3] == "walk" then
			local d = sqrt((a[1] - b[1]) * (a[1] - b[1]) + (a[2] - b[2]) * (a[2] - b[2]))
			price[n] = price[n - 1] + d * (f0 + f1) / 2
			wet[n] = wet[n - 1] + d * ((k0 == 3 and 0.5 or 0) + (k1 == 3 and 0.5 or 0))
		else
			price[n], wet[n] = price[n - 1], wet[n - 1]
		end
		f0, k0 = f1, k1
	end
	-- the last point of the dead straight run of cells that each walked step begins
	local run = {}
	for n = count - 1, 1, -1 do
		local a, b, c = points[n], points[n + 1], points[n + 2]
		if c and b[3] == "walk" and c[3] == "walk" and b[1] - a[1] == c[1] - b[1] and b[2] - a[2] == c[2] - b[2] then
			run[n] = run[n + 1]
		else
			run[n] = n + 1
		end
	end
	local function seen(i, j)
		if j <= run[i] then return true end
		local a, b = points[i], points[j]
		local cost, swum = sight(s, a[1], a[2], b[1], b[2], nil, roads)
		return cost and cost <= price[j] - price[i] + SLACK and swum <= wet[j] - wet[i] + SLACK
	end

	local kept, n = { 1 }, 1
	while n < count do
		if points[n + 1][3] ~= "walk" then
			n = n + 1
			kept[#kept + 1] = n
		else
			local last = n + 1
			while last < count and points[last + 1][3] == "walk" do last = last + 1 end
			while n < last do
				-- further and further in doubling strides until one is not seen, then between the last two
				local good, bad, stride = run[n], nil, 1
				while good < last and not bad do
					local j = min(good + stride, last)
					if seen(n, j) then good, stride = j, stride * 2 else bad = j end
				end
				while bad and bad - good > 1 do
					local mid = floor((good + bad) / 2)
					if seen(n, mid) then good = mid else bad = mid end
				end
				n = good
				kept[#kept + 1] = n
			end
		end
	end
	-- once more over the points kept: one that the points on both sides of it see past is dropped
	local line, at = { points[1] }, 1
	for k = 2, #kept - 1 do
		local here, after = points[kept[k]], points[kept[k + 1]]
		if not (here[3] == "walk" and after[3] == "walk" and seen(at, kept[k + 1])) then
			at = kept[k]
			line[#line + 1] = here
		end
	end
	if count > 1 then line[#line + 1] = points[count] end
	return line
end

-- The line with its corners rounded: each becomes a few points on an arc that touches both its sides.
-- `fine` is the most the line turns at one of those points; a corner turning less than `gentle` is left. A
-- corner whose arc would leave the ground, or cost or swim more than the corner does, is tried smaller and
-- then left as it is.
local function rounded(s, line, fine, gentle, roads)
	local out, count = { line[1] }, #line
	local function add(x, y)
		local z = out[#out]
		if abs(z[1] - x) > 0.01 or abs(z[2] - y) > 0.01 then out[#out + 1] = { x, y, "walk" } end
	end
	for k = 2, count do
		local b = line[k]
		local done = false
		if k < count and b[3] == "walk" and line[k + 1][3] == "walk" then
			local a, c = line[k - 1], line[k + 1]
			local bx, by = b[1], b[2]
			local ux, uy, vx, vy = bx - a[1], by - a[2], c[1] - bx, c[2] - by
			local la, lb = sqrt(ux * ux + uy * uy), sqrt(vx * vx + vy * vy)
			local turn = 0
			if la > 0 and lb > 0 then
				ux, uy, vx, vy = ux / la, uy / la, vx / lb, vy / lb
				turn = math.acos(max(-1, min(1, ux * vx + uy * vy)))
			end
			if turn > gentle and turn < SHARP then
				local side = ux * vy - uy * vx > 0 and 1 or -1
				local d = min(ROUND, la / 2, lb / 2)
				while d >= 0.5 and not done do
					-- from d before the corner to d after it, on a circle that touches both sides there
					local x1, y1, x2, y2 = bx - ux * d, by - uy * d, bx + vx * d, by + vy * d
					local c1, w1 = sight(s, x1, y1, bx, by, true, roads)
					local c2, w2 = sight(s, bx, by, x2, y2, true, roads)
					if not (c1 and c2) then break end
					local radius = d / math.tan(turn / 2)
					local pieces = max(1, min(math.ceil(turn / fine), floor(radius * turn / PIECE)))
					local mx, my = x1 - uy * side * radius, y1 + ux * side * radius      -- the circle's middle
					local arc = { x1, y1 }
					for m = 1, pieces - 1 do
						local angle = side * turn * m / pieces
						local cos, sin = math.cos(angle), math.sin(angle)
						local rx, ry = x1 - mx, y1 - my
						arc[#arc + 1] = mx + rx * cos - ry * sin
						arc[#arc + 1] = my + rx * sin + ry * cos
					end
					arc[#arc + 1] = x2; arc[#arc + 1] = y2
					local cost, swum = 0, 0
					for m = 3, #arc, 2 do
						local c3, w3 = sight(s, arc[m - 2], arc[m - 1], arc[m], arc[m + 1], true, roads)
						if not c3 then cost = nil; break end
						cost, swum = cost + c3, swum + w3
					end
					if cost and cost <= c1 + c2 + SLACK and swum <= w1 + w2 + SLACK then
						for m = 1, #arc, 2 do add(arc[m], arc[m + 1]) end
						done = true
					end
					d = d / 2
				end
			end
		end
		if not done then
			local z = out[#out]
			if b[3] ~= "walk" or k == count or z[1] ~= b[1] or z[2] ~= b[2] then out[#out + 1] = b end
		end
	end
	-- points that came to lie in one straight line (a zig-zag's corners, each cut) are its two ends
	local slim = { out[1] }
	for k = 2, #out - 1 do
		local a, b, c = slim[#slim], out[k], out[k + 1]
		local ux, uy, vx, vy = b[1] - a[1], b[2] - a[2], c[1] - b[1], c[2] - b[2]
		local straight = b[3] == "walk" and c[3] == "walk" and abs(ux * vy - uy * vx) < 1e-9
			and ux * vx + uy * vy > 0
		if not straight then slim[#slim + 1] = b end
	end
	if #out > 1 then slim[#slim + 1] = out[#out] end
	return slim
end

local function smoothed(s, points, roads)
	local line = straighten(s, points, roads)
	if P.smooth == "straight" then return line end
	local best
	for _, fine in ipairs(FINE) do
		local try = rounded(s, line, fine[1], fine[2], roads)
		if not best or #try < #best then best = try end
		if #best <= POINTS then break end
	end
	return best
end

---------------------------------------------------------------------------
-- The route as a line to draw, and what it is made of
---------------------------------------------------------------------------
-- Returns { points = { { x, y, how }, ... }, yards =, swum =, flown = { { id, id, ... }, ... }, seconds = }.
-- x and y are cells; `how` says how a point is reached from the one before: "walk", "link" (a tunnel, bridge
-- or lift) or "fly". The walked stretches are smoothed (above), so x and y may fall between cells; the yards
-- and the time are those of the path as the search walked it.
function P.Line(id, sx, sy, gx, gy, found)
	local s = P.Use(id)
	local air = found.air
	local stops = { { sx, sy, false } }
	for _, node in ipairs(found.nodes) do
		local x, y = position(s, air, node)
		stops[#stops + 1] = { x, y, node < 0, node }
	end
	stops[#stops + 1] = { gx, gy, false }
	local points = { { sx, sy, "walk" } }
	local flown, flight = {}, nil
	for n = 2, #stops do
		local a, b = stops[n - 1], stops[n]
		local ax, ay, bx, by = a[1], a[2], b[1], b[2]
		if a[3] and b[3] then
			if not flight then flight = { -a[4] }; flown[#flown + 1] = flight end
			flight[#flight + 1] = -b[4]
			points[#points + 1] = { bx, by, "fly" }
		else
			flight = nil
			local abx, aby = floor(ax / BLOCK), floor(ay / BLOCK)
			if ax == bx and ay == by then
				-- the same cell: boarding or landing beside the flight master
			elseif abx == floor(bx / BLOCK) and aby == floor(by / BLOCK) then
				local target = (by % BLOCK) * 32 + bx % BLOCK + 1
				local cost, parent = spread(s, abx, aby, ay % BLOCK, ax % BLOCK, target, found.roads)
				-- (a link between two gates of one block, quicker than the walk round: the search took it.
				-- A join between two parts of one level, where a walkway lies across a ramp's cell)
				local far, short = a[4] and b[4] and s.far[a[4]], nil
				if far then
					for k = 1, #far, 2 do
						if far[k] == b[4] and (not short or far[k + 1] < short) then short = far[k + 1] end
					end
				end
				if cost[target] and not (short and short < cost[target]) then
					local back, at = {}, target
					while at do
						back[#back + 1] = at
						at = parent[at]
					end
					for k = #back - 1, 1, -1 do
						local cell = back[k] - 1
						points[#points + 1] = { abx * BLOCK + cell % 32, aby * BLOCK + floor(cell / 32), "walk" }
					end
				else
					points[#points + 1] = { bx, by, "link" }
				end
				breathe()
			elseif abs(ax - bx) <= 1 and abs(ay - by) <= 1 then
				points[#points + 1] = { bx, by, "walk" }
			else
				points[#points + 1] = { bx, by, "link" }
			end
		end
	end
	-- lengths, and the time it really takes (swimming is priced above its real slowness; the search's cost may
	-- also hold the roads' preference and a penalty, which `real` leaves out)
	local yards, swum = 0, 0
	for n = 2, #points do
		local a, b = points[n - 1], points[n]
		if b[3] == "walk" then
			local d = sqrt((a[1] - b[1]) * (a[1] - b[1]) + (a[2] - b[2]) * (a[2] - b[2])) * s.cell
			yards = yards + d
			if kindAt(s, a[1], a[2]) == 3 and kindAt(s, b[1], b[2]) == 3 then swum = swum + d end
		end
	end
	local seconds = (found.real or found.cost) - swum * (s.factor[3] - 1.5) / s.D.speed
	if P.smooth then
		return { points = smoothed(s, points, found.roads), yards = yards, swum = swum, flown = flown, seconds = seconds }
	end
	-- not smoothed: a straight run of cells is its two ends
	local slim = { points[1] }
	for n = 2, #points - 1 do
		local a, b, c = slim[#slim], points[n], points[n + 1]
		local straight = b[3] == "walk" and c[3] == "walk"
			and (b[1] - a[1]) * (c[2] - b[2]) == (b[2] - a[2]) * (c[1] - b[1])
			and (b[1] - a[1]) * (c[1] - b[1]) >= 0 and (b[2] - a[2]) * (c[2] - b[2]) >= 0
		if not straight then slim[#slim + 1] = b end
	end
	if #points > 1 then slim[#slim + 1] = points[#points] end
	return { points = slim, yards = yards, swum = swum, flown = flown, seconds = seconds }
end

function P.PointName(id, pointID)
	local s = P.Use(id)
	if s and s.D.points then
		for _, p in ipairs(s.D.points) do
			if p[1] == pointID then return p[2] end
		end
	end
	return tostring(pointID)
end
