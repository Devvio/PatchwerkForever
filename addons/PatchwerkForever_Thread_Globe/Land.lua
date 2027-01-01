-- Globe (Thread): the levels of the land. With Zones Colored By Level on, a zone that fills the picture is no longer one
-- colour: each stretch of its ground is tinted by the creatures that live there, as you see them, with their level written
-- on it (15+ where they are elite: too much for one alone). The stretches are smaller the closer you are.
--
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
		if (ours[cell.key] or 0) >= cell.n or not p or select(2, G.ZoneAt(p)) ~= zone then table.remove(out, i) end
		cell.level, cell.elite = Level(cell), cell.big * 2 >= cell.n
		cell.by = nil
		table.sort(cell.kinds, function(a, b) return a[2] > b[2] end)
	end
	kept[size] = out
	return out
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
	Key = function(r) return now and ('%d %d %d %d %d %s'):format(now.id or 0, SizeAt(r), ns.MyLevel() or 0, G.look.lat * r / 300, G.look.lon * r / 300, ns.Get('globeLevelColors')) or '' end,
	Fill = function(mark)
		local r = G.look.r
		local size = SIZES[SizeAt(r)]
		local cells = now and ns.LandCells(now, size)
		if not cells then return end
		for _, cell in ipairs(cells) do
			if cell.n >= LEAST then
				local red, green, blue = ns.LevelColour(cell.level, cell.level)
				mark({ map = cell.map, x = cell.x, y = cell.y, icon = Marks.Icon('dot'), tint = { red, green, blue }, alpha = 0.55, yards = size * 0.72, most = 200, under = true, outlined = true,
					text = 'L' .. cell.level .. (cell.elite and '+' or '') })
			end
		end
	end,
})
-- The zone whose ground tells its own levels: the wash over whole zones leaves that one out (Wash.lua).
function ns.LandZone() return now and ns.WildIn(now) and now or nil end
ns.GlobeOn('paint', function(r)
	local zone = On() and ns.ZoneInView(r) or nil
	if zone ~= now then
		now = zone
		Marks.Changed('land')
	end
end)
ns.WildNew(function() if now then Marks.Changed('land') end end)
