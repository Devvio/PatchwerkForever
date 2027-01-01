-- Globe (Thread): your hearthstone, and the places the globe knows by name.
--
--   your hearthstone   a hearth mark at the inn your hearthstone is set to; its tooltip says whether the
--                      hearthstone is ready, or how long until it is (Show Your Hearthstone). The game names
--                      the place only (a town, a city): the mark is at the middle of that place
--   places by name     every town, camp and landmark of the globe's own map data (Zones.lua), with where its
--                      middle is: for the hearthstone, and for Find A Place (Find.lua)
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks

local floor = math.floor
local FX = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\'
local HEARTHSTONE = 6948

local function On(key) return ns.Get(key) and true or false end

---------------------------------------------------------------------------
-- Places by name
---------------------------------------------------------------------------
-- Every area of the globe's map data: by its number, { map (the continent), p (its middle on the sphere),
-- n (how many 33-yard chunks it has) }. Made once, when first asked for.
local places
local function Places()
	if places then return places end
	places = {}
	local sums = {}
	for map, data in pairs(ns.ZONES or {}) do
		local c = G.continents[map]
		if c and type(data.areas) == 'table' then
			for i, runs in pairs(data.areas) do
				local row = (data.row0 or 0) + i - 1
				local column = 0
				local list = runs
				if type(runs) == 'string' then
					list = {}
					for count, value in runs:gmatch('(%d+),(%d+)') do
						list[#list + 1] = tonumber(count)
						list[#list + 1] = tonumber(value)
					end
				end
				for k = 1, #list, 2 do
					local count, area = list[k], list[k + 1]
					if area and area > 0 then
						local key = map * 100000 + area
						local s = sums[key]
						if not s then
							s = { map = map, area = area, x = 0, y = 0, n = 0 }
							sums[key] = s
						end
						s.x = s.x + (column + count / 2) * count
						s.y = s.y + (row + 0.5) * count
						s.n = s.n + count
					end
					column = column + count
				end
			end
		end
	end
	for _, s in pairs(sums) do
		local c = G.continents[s.map]
		local was = places[s.area]
		if not was or s.n > was.n then
			places[s.area] = { map = s.map, n = s.n, p = { G.OnGlobe(c, s.x / s.n / 16, s.y / s.n / 16) } }
		end
	end
	return places
end

-- An area's name: the game's own, else the one written with the globe's map data (English).
local function AreaName(id)
	local ok, name = pcall(C_Map.GetAreaInfo, id)
	if ok and type(name) == 'string' and name ~= '' then return name end
	return ns.AREAS and ns.AREAS[id] or nil
end
ns.AreaName = AreaName
-- The smaller place that is the ground at p (nil: none): its name, its number, and the zone it is in.
function ns.AreaAt(p)
	if not p then return nil end
	local _, zone, area = G.ZoneAt(p)
	return area and AreaName(area), area, zone
end

-- Every place by name: { { name, p, map, n }, ... }, the largest of a name kept. The same table for all who ask.
local byNames
function ns.NamedPlaces()
	if byNames then return byNames end
	local byName, out = {}, {}
	for id, place in pairs(Places()) do
		local name = AreaName(id)
		if name then
			local was = byName[name]
			if not was or place.n > was.n then
				byName[name] = { id = id, name = name, p = place.p, map = place.map, n = place.n }
			end
		end
	end
	for _, one in pairs(byName) do out[#out + 1] = one end
	table.sort(out, function(a, b) return a.name < b.name end)
	if #out > 0 then byNames = out end
	return out
end

-- The place of that name (the largest, where there are several).
function ns.PlaceNamed(name)
	if type(name) ~= 'string' or name == '' then return nil end
	local best
	for id, place in pairs(Places()) do
		if (not best or place.n > best.n) and AreaName(id) == name then best = place end
	end
	return best
end

---------------------------------------------------------------------------
-- Your hearthstone
---------------------------------------------------------------------------
local function Cooldown()
	local container = rawget(_G, 'C_Container')
	local fn = type(container) == 'table' and container.GetItemCooldown or rawget(_G, 'GetItemCooldown')
	if type(fn) ~= 'function' then return nil end
	local ok, start, duration = pcall(fn, HEARTHSTONE)
	if not (ok and type(start) == 'number' and type(duration) == 'number') then return nil end
	if (issecretvalue and (issecretvalue(start) or issecretvalue(duration))) then return nil end
	if start <= 0 or duration <= 1.5 then return 0 end
	return math.max(0, start + duration - GetTime())
end

local function Bound()
	if not GetBindLocation then return nil end
	local ok, name = pcall(GetBindLocation)
	if ok and type(name) == 'string' and name ~= '' and not (issecretvalue and issecretvalue(name)) then return name end
end

-- The inn your hearthstone is set to: its name, and where it is on the sphere (nil where it is not known).
local innOf = {}                       -- (the last inn asked for, and its place: { name, place })
function ns.HearthPlace()
	local inn = Bound()
	-- (where you stood when you were bound there: the inn itself, in a city too)
	local stood = inn and ns.Mine().inn
	if type(stood) == 'table' and stood.name == inn then return inn, Marks.Where(stood.map, stood.x, stood.y) end
	if inn and innOf.name ~= inn then innOf.name, innOf.place = inn, ns.PlaceNamed(inn) end
	if inn and innOf.place then return inn, innOf.place.p end
end

ns.HearthName = Bound
-- When your hearthstone is ready, in words, and whether it is now; nil where that is not known.
function ns.HearthReady()
	local left = Cooldown()
	if not left then return nil end
	return left <= 0 and 'Ready' or ('Ready in %d min'):format(math.ceil(left / 60)), left <= 0
end

Marks.Source('hearth', {
	order = 55,
	every = 30,
	Shown = function() return On('globeHearth') end,
	Fill = function(mark)
		local inn, p = ns.HearthPlace()
		if not inn then return end
		mark({ p = p, icon = FX .. 'hearth', size = 20, rank = 60, name = inn, what = 'Your Hearthstone',
			lines = function()
				local words = ns.HearthReady()
				return words and { words } or nil
			end })
	end,
})
Marks.On('HEARTHSTONE_BOUND', function()
	local inn, map, x, y = Bound(), ns.UnitGround('player')
	ns.Mine().inn = inn and map and G.continents[map] and { name = inn, map = map, x = x, y = y } or nil
	Marks.Changed('hearth')
end)
Marks.On('PLAYER_ENTERING_WORLD', function() Marks.Changed('hearth') end)
