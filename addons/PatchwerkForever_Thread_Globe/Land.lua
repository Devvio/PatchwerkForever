-- Globe (Thread): the levels of the land. With Zones Colored By Level on, a zone that fills the picture is no longer one
-- colour: its ground is tinted by the creatures that live there, as you see them. Stretches beside each other that are the
-- same to you are one area, of one colour, with its levels written on it once (31-33; 39-41+ where they are elite: too
-- much for one alone). The areas are told apart more finely the closer you are.
--
--     ns.LandAreas(zone, size)     { { cells = { { x, y, real }, ... }, map, low, high, elite, colour }, ... }, made of:
--     ns.LandCells(zone, size)     { { map, x, y, n, level, elite, kinds = { { one, n }, ... } }, ... } for squares of size yards
--     ns.LandAt(map, x, y, zone)   who lives round a spot: { { one, n }, ... }, the most first
-- Who lives where is QuestieDB's (Wild.lua).
local _, ns = ...
if not (ns.linked and ns.Marks and ns.WildIn) then return end
local G, Marks = ns.G, ns.Marks

local floor, max, min = math.floor, math.max, math.min
local APART = 64                      -- points between two of them on the screen, about
local SIZES = { 90, 130, 180, 260, 360, 520, 740 }        -- yards
local LEAST = 2                       -- creatures that make a stretch of ground theirs
local FEW = 3                         -- an area of fewer stretches than this is lost in the one beside it, unless it is a danger
local SPAN = 6                        -- levels told apart where the colour no longer does (far below you, far above)
local WIDE, TINT, FAINT = 1.15, 0.33, 0.26      -- a stretch's reach, in stretches; how strong an area's colour is, and a grey one's

-- The level in the middle of a list of { level, how many }.
local function Middle(list, n)
	table.sort(list, function(a, b) return a[1] < b[1] end)
	for _, one in ipairs(list) do
		n = n - 2 * one[2]
		if n <= 0 then return one[1] end
	end
	return 0
end

local function Level(cell)
	local all = {}
	for i, kind in ipairs(cell.kinds) do all[i] = { kind[1].high, kind[2] } end
	return Middle(all, cell.n)
end

local kept = {}                       -- the cells of a zone at a size
function ns.LandCells(zone, size)
	local list = ns.WildIn(zone)
	if not list then return nil end
	if kept.list ~= list then
		-- (what stands far off the level of the zone and lets you be is a mount, a pet, a guest)
		local all, n = {}, 0
		for _, one in ipairs(list) do
			if ns.WildGame(one) then all[#all + 1], n = { one.high, one.n }, n + one.n end
		end
		kept = { list = list, middle = Middle(all, n) }
	end
	if kept[size] then return kept[size] end
	local at, out = {}, {}
	local function Key(spot) return ('%d %d %d'):format(spot[1], floor(spot[2] / size), floor(spot[3] / size)) end
	-- (where more of your side's people stand than others do is a town, whatever turns up there now and then)
	local ours = {}
	for _, one in ipairs(list) do
		if one.how == 'ours' then
			for _, spot in ipairs(one.spots) do
				local key = Key(spot)
				ours[key] = (ours[key] or 0) + 1
			end
		end
	end
	for _, one in ipairs(list) do
		-- (a kind, not somebody: those would make a stretch of a road theirs)
		if ns.WildGame(one) and one.n > 4 and one.high - one.low <= 8 and not (one.how == 'calm' and one.high > kept.middle + 15) then
			for _, spot in ipairs(one.spots) do
				local key = Key(spot)
				local cell = at[key]
				if not cell then
					cell = { key = key, map = spot[1], x = 0, y = 0, n = 0, big = 0, by = {}, kinds = {} }
					at[key], out[#out + 1] = cell, cell
				end
				cell.n, cell.x, cell.y = cell.n + 1, cell.x + spot[2], cell.y + spot[3]
				if one.rank and one.rank ~= 'rare' then cell.big = cell.big + 1 end
				local kind = cell.by[one]
				if not kind then
					kind = { one, 0 }
					cell.by[one], cell.kinds[#cell.kinds + 1] = kind, kind
				end
				kind[2] = kind[2] + 1
			end
		end
	end
	for i = #out, 1, -1 do
		local cell = out[i]
		cell.x, cell.y = cell.x / cell.n, cell.y / cell.n
		-- (and what has strayed over the border, or is in a city of its own, is not this zone's)
		local p = Marks.Where(cell.map, cell.x, cell.y)
		local town = (ours[cell.key] or 0) >= cell.n
		if town then out.towns = out.towns or {} out.towns[cell.key] = true end
		if town or not p or select(2, G.ZoneAt(p)) ~= zone then table.remove(out, i) end
		cell.level, cell.elite = Level(cell), cell.big * 2 >= cell.n
		cell.by = nil
		table.sort(cell.kinds, function(a, b) return a[2] > b[2] end)
	end
	kept[size] = out
	return out
end

-- What a level is to you: its colour, by which of the game's five it is (1 far above you .. 5 far below).
local function Band(level)
	local r, g, b = ns.LevelColourPlain(level, level)
	return ns.LevelBand(r, g, b)
end

local AROUND = { { -1, -1 }, { -1, 0 }, { -1, 1 }, { 0, -1 }, { 0, 1 }, { 1, -1 }, { 1, 0 }, { 1, 1 } }
local areasOf = {}                    -- the areas of the cells they were made of: { me =, colours =, list = }
function ns.LandAreas(zone, size)
	local cells = ns.LandCells(zone, size)
	if not cells then return nil end
	local me, colours = ns.MyLevel(), ns.Get('globeLevelColors')
	local was = areasOf[1]
	if was and was.cells == cells and was.me == me and was.colours == colours then return was.list end
	-- the stretches as squares of a grid, each with what makes it one with its neighbours
	local at, all = {}, {}
	local function Key(map, i, j) return ('%d %d %d'):format(map, i, j) end
	for _, cell in ipairs(cells) do
		if cell.n >= LEAST then
			local map, i, j = cell.key:match('^(%S+) (%S+) (%S+)$')
			local band = Band(cell.level)
			local one = { map = tonumber(map), i = tonumber(i), j = tonumber(j), cell = cell, band = band, danger = cell.elite or band <= 2 }
			one.kind = band .. (cell.elite and '+' or '') .. ((band == 1 or band == 5) and ' ' .. floor(cell.level / SPAN) or '')
			one.own = one.kind
			at[cell.key], all[#all + 1] = one, one
		end
	end
	local function Beside(one, fn)
		for _, by in ipairs(AROUND) do
			local other = at[Key(one.map, one.i + by[1], one.j + by[2])]
			if other then fn(other) end
		end
	end
	-- (the kind most of those beside it are, and how many)
	local function Most(one)
		local n, most, best = {}, nil, 0
		Beside(one, function(other) n[other.kind] = (n[other.kind] or 0) + 1 end)
		for kind, k in pairs(n) do if k > best or k == best and kind < most then most, best = kind, k end end
		return most, best, n
	end
	local like = {}                   -- [a kind] = one that is of it from the start: what to become
	for _, one in ipairs(all) do like[one.kind] = like[one.kind] or { band = one.band, danger = one.danger } end
	local function Become(one, kind) one.kind, one.band, one.danger = kind, like[kind].band, like[kind].danger end
	-- an odd one among others is as they are; not one that is a danger where they are none
	for _ = 1, 2 do
		local turn = {}
		for _, one in ipairs(all) do
			local most, best, n = Most(one)
			if most and most ~= one.kind and best >= 4 and (n[one.kind] or 0) <= 1 and not one.danger then turn[#turn + 1] = { one, most } end
		end
		for _, t in ipairs(turn) do Become(t[1], t[2]) end
	end
	-- a gap with one kind on most sides of it is filled (not a town of yours)
	local gaps = {}
	for _, one in ipairs(all) do
		for _, by in ipairs(AROUND) do
			local i, j = one.i + by[1], one.j + by[2]
			local key = Key(one.map, i, j)
			if not (at[key] or gaps[key] or cells.towns and cells.towns[key]) then
				local gap = { map = one.map, i = i, j = j, fill = true }
				local most, best = Most(gap)
				if best >= 5 then
					local p = Marks.Where(gap.map, (i + 0.5) * size, (j + 0.5) * size)
					if p and select(2, G.ZoneAt(p)) == zone then
						Become(gap, most)
						gaps[key] = gap
					end
				end
			end
		end
	end
	for key, gap in pairs(gaps) do at[key], all[#all + 1] = gap, gap end
	table.sort(all, function(a, b)
		if a.map ~= b.map then return a.map < b.map end
		if a.i ~= b.i then return a.i < b.i end
		return a.j < b.j
	end)
	-- those of a kind that touch are one area
	local function Gather()
		local list = {}
		for _, one in ipairs(all) do one.area = nil end
		for _, first in ipairs(all) do
			if not first.area then
				local area = { kind = first.kind, map = first.map, danger = first.danger, band = first.band, squares = { first } }
				first.area, list[#list + 1] = area, area
				local i = 1
				while area.squares[i] do
					Beside(area.squares[i], function(other)
						if not other.area and other.kind == area.kind then
							other.area, area.squares[#area.squares + 1] = area, other
						end
					end)
					i = i + 1
				end
			end
		end
		return list
	end
	local list = Gather()
	-- a small one is lost in the one it touches most; a danger never is, and one that stands alone stays
	local lost = false
	for _, area in ipairs(list) do
		if #area.squares < FEW and not area.danger then
			local n, most, best = {}, nil, 0
			for _, one in ipairs(area.squares) do
				Beside(one, function(other) if other.area ~= area and not other.danger then n[other.kind] = (n[other.kind] or 0) + 1 end end)
			end
			for kind, k in pairs(n) do if k > best or k == best and kind < most then most, best = kind, k end end
			if most then
				lost = true
				for _, one in ipairs(area.squares) do Become(one, most) end
			end
		end
	end
	if lost then list = Gather() end
	-- their levels: those of the stretches that were of this kind from the start, not of the odd ones they took in
	for a = #list, 1, -1 do
		local area = list[a]
		local levels, n, big, own = {}, 0, 0, false
		for _, one in ipairs(area.squares) do own = own or one.own == area.kind end
		area.cells = {}
		for i, one in ipairs(area.squares) do
			local c = { i = one.i, j = one.j, x = (one.i + 0.5) * size, y = (one.j + 0.5) * size, real = not one.fill }
			area.cells[i] = c
			-- (inside an area its stretches stand evenly, for an even colour; at its edge nearer to who lives there, and
			-- where the middle of one is over the border, right there: the colour stays in its zone)
			if one.cell then
				local n = 0
				Beside(one, function(other) if other.area == area then n = n + 1 end end)
				if n < 6 then
					local p = Marks.Where(one.map, c.x, c.y)
					local lean = p and select(2, G.ZoneAt(p)) == zone and 0.5 or 1
					c.x, c.y = c.x + (one.cell.x - c.x) * lean, c.y + (one.cell.y - c.y) * lean
				end
			end
			if one.cell and (one.own == area.kind or not own) then
				levels[#levels + 1], n = { one.cell.level, one.cell.n }, n + one.cell.n
				if one.cell.elite then big = big + one.cell.n end
			end
		end
		table.sort(levels, function(a, b) return a[1] < b[1] end)
		if #levels == 0 then
			table.remove(list, a)         -- (nothing but filled gaps)
		else
			area.low, area.high = levels[1][1], levels[#levels][1]
			area.elite = big * 2 >= n
			local mid = Middle(levels, n)
			area.colour = { ns.LevelColour(mid, mid) }
			area.squares = nil
		end
	end
	areasOf[1] = { cells = cells, me = me, colours = colours, list = list }
	return list
end

-- Where an area's levels are written: on a stretch of it that is in the picture, as far inside it as can be, clear of the
-- marks that stand there, and near the middle of what is seen of it; where all of it is taken, a little below.
local ROOM, LETTERS = 20, 24          -- points a mark keeps them off, up and down; and half as wide as they are
local standing, rest = {}, ''         -- the marks in the picture when it last came to rest, { x, y, half as wide }; and which rest that was
local function Spot(area, size, r)
	local across, low, high = G.Edges()
	local seen, x, y = {}, 0, 0
	for _, c in ipairs(area.cells) do
		local p = Marks.Where(area.map, c.x, c.y)
		local sx, sy, sz = G.Seen(p, r)
		if sz > G.SEEN + 0.1 and math.abs(sx) < across - 30 and sy > low + 24 and sy < high - 24 then
			seen[#seen + 1] = { c, sx, sy }
			x, y = x + sx, y + sy
		end
	end
	if #seen == 0 then return nil end
	x, y = x / #seen, y / #seen
	local stretch = size * Marks.PointsAYard(r)
	local inside = {}
	for _, c in ipairs(area.cells) do inside[c.i .. ' ' .. c.j] = true end
	local best, least, under
	for _, s in ipairs(seen) do
		local i, j, n = s[1].i, s[1].j, 0
		for _, by in ipairs(AROUND) do if inside[(i + by[1]) .. ' ' .. (j + by[2])] then n = n + 1 end end
		local bad = math.sqrt((s[2] - x) ^ 2 + (s[3] - y) ^ 2) / stretch + (8 - n) * 0.35
		local taken = false
		for _, m in ipairs(standing) do
			if math.abs(m[1] - s[2]) < LETTERS + m[3] and math.abs(m[2] - s[3]) < ROOM then taken = true break end
		end
		if taken then bad = bad + 2 end
		if not least or bad < least then best, least, under = s[1], bad, taken end
	end
	return best, under
end

local function SizeAt(r)
	local want = APART / max(1e-6, Marks.PointsAYard(r))
	for i, size in ipairs(SIZES) do if size >= want then return i end end
	return #SIZES
end

local now                             -- the zone that fills the picture
local function On() return ns.Get('globeLevels') and ns.LoreKnown() end
Marks.Source('land', {
	order = 1,
	plain = true,
	Shown = function() return On() and now ~= nil end,
	Key = function(r) return now and ('%d %s %d %d %d %d %s'):format(now.id or 0, rest, SizeAt(r), ns.MyLevel() or 0, G.look.lat * r / 300, G.look.lon * r / 300, ns.Get('globeLevelColors')) or '' end,
	Fill = function(mark)
		local r = G.look.r
		local size = SIZES[SizeAt(r)]
		local areas = now and ns.LandAreas(now, size)
		if not areas then return end
		for _, area in ipairs(areas) do
			local on, taken = Spot(area, size, r)
			for _, c in ipairs(area.cells) do
				mark({ map = area.map, x = c.x, y = c.y, icon = Marks.Icon('dot'), tint = area.colour, alpha = area.band == 5 and FAINT or TINT, yards = size * WIDE, most = 400, under = true, outlined = true, levels = area,
					text = c == on and ('L%s%s'):format(area.low < area.high and area.low .. '-' .. area.high or area.high, area.elite and '+' or '') or nil, letters = 13, solid = true, drop = taken and ROOM or nil })
			end
		end
	end,
})
-- The zone whose ground tells its own levels: the wash over whole zones leaves that one out (Wash.lua).
function ns.LandZone() return now and ns.WildIn(now) and now or nil end
local last                            -- where the globe looked at the last drawing
ns.GlobeOn('paint', function(r)
	local zone = On() and ns.ZoneInView(r) or nil
	if zone ~= now then
		now = zone
		Marks.Changed('land')
	end
	-- (at rest: as the last drawing left it. What is written is then moved clear of the marks that stand there.)
	local look = now and ('%.4f %.4f %.1f'):format(G.look.lat, G.look.lon, r) or ''
	if now and look == last then
		local n = 0
		for _, m in ipairs(Marks.Shown()) do if m.sx and not (m.under or m.glow) then n = n + 1 end end
		local this = look .. ' ' .. n
		if this ~= rest then
			rest, standing = this, {}
			for _, m in ipairs(Marks.Shown()) do
				if m.sx and not (m.under or m.glow) then standing[#standing + 1] = { m.sx, m.sy, (m.shown or 16) / 2 } end
			end
		end
	end
	last = look
end)
ns.WildNew(function() if now then Marks.Changed('land') end end)
