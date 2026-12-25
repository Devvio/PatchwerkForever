-- Globe (Thread): a city's quarters, by name.
--
-- The game says the name of the part of a city you are in, but tells no addon where each of them lies. For two cities
-- the globe's own map data has them; the others are learned as you walk, a square of ground at a time, for all your
-- characters: each square is known by the name heard there. From that,
--
--   the names     are written on the city's map once it is closer than whole (the game's own picture of the whole city
--                 may have some of them drawn in), the larger first (Towns.lua does the writing); a press goes closer
--   the scroll    says the one you are in, and the plate at the foot the one pointed at
--   Find A Place  has them, once known
--
-- Kept with the saved data: quarters[the city's map] = { names = { name, ... }, at = { [square] = its name's number } }.
local _, ns = ...
if not (ns.linked and ns.G and ns.Marks and ns.FlatNow) then return end
local G, Marks = ns.G, ns.Marks
local floor, abs, sqrt = math.floor, math.abs, math.sqrt
local Plain = ns.Plain

local CELL = 20                       -- yards a square is wide
local ROW = 10000
local LEAST = 6                       -- squares a quarter has at least: fewer is an inn or a shop, or not yet much of it
local STEP = 1                        -- seconds between two looks at where you are
local REACH = 2                       -- squares from one that is known still counted to it, when pointed at
local CLOSER = 1.5                    -- so many times larger than the whole of it, and the names are written
local SHOWN = 2.5                     -- how close a press on one, or finding it, goes

local function Square(n, w) return floor(n / CELL) * ROW + floor(w / CELL) end
local function Of(square)
	local row = floor((square + ROW / 2) / ROW)
	return (row + 0.5) * CELL, (square - row * ROW + 0.5) * CELL
end
local function Known(ui, make)
	local one = ns.KeptFor('quarters', ui, make)
	if type(one.names) ~= 'table' or type(one.at) ~= 'table' then one.names, one.at = {}, {} end
	return one
end

-- The city you are in: its map, its name; and the name the game has for where you are in it, nil where that is the city's own.
local function Mine()
	local ok, ui = pcall(C_Map.GetBestMapForUnit, 'player')
	if not (ok and Plain(ui) and ui and ns.FlatCity(ui)) then return nil end
	return ui, ns.FlatCity(ui)
end
local function Heard(city)
	for _, ask in ipairs({ 'GetSubZoneText', 'GetMinimapZoneText' }) do
		local ok, words = pcall(rawget(_G, ask) or error)
		if ok and Plain(words) and type(words) == 'string' and words ~= '' then return words ~= city and words or nil end
	end
	return nil
end

local made = {}                       -- by city: its quarters, as Quarters gives them
-- (in the globe's own data: { name, p, map, x, y, squares })
local fixed
local function Fixed(city)
	if not fixed then
		fixed = {}
		for _, one in ipairs(ns.NamedPlaces()) do
			local _, zone = G.ZoneAt(one.p)
			local name = zone and G.ZoneName(zone)
			if name and one.name ~= name then
				fixed[name] = fixed[name] or {}
				table.insert(fixed[name], one)
			end
		end
	end
	return fixed[city] or {}
end

-- A city's quarters, the largest first: { name, p, map, wide (yards), x, y }.
function ns.Quarters(ui)
	if made[ui] then return made[ui] end
	local city, out, has = ns.FlatCity(ui), {}, {}
	made[ui] = out
	local land = ns.FlatLand(ui)
	if not (city and land) then return out end
	local kept = Known(ui)
	local sums = {}
	for square, i in pairs(kept.at) do
		local s = sums[i] or { n = 0, x = 0, y = 0 }
		sums[i] = s
		local x, y = Of(square)
		s.n, s.x, s.y = s.n + 1, s.x + x, s.y + y
	end
	-- (written in the square of its own nearest to its middle: a ring's middle is another's ground)
	for square, i in pairs(kept.at) do
		local s = sums[i]
		local x, y = Of(square)
		local far = (x - s.x / s.n) ^ 2 + (y - s.y / s.n) ^ 2
		if not s.far or far < s.far or far == s.far and square < s.square then s.far, s.square, s.bx, s.by = far, square, x, y end
	end
	local function Add(name, p, x, y, wide)
		if p and not has[name] then
			has[name] = true
			-- (from: Towns.lua's zoom for it to come in; here it is by how large the map is)
			out[#out + 1] = { name = name, p = p, map = land, x = x, y = y, wide = wide, town = true, from = 0 }
		end
	end
	for i, s in pairs(sums) do
		if s.n >= LEAST and kept.names[i] then Add(kept.names[i], Marks.Where(land, s.bx, s.by), s.bx, s.by, CELL * sqrt(s.n) * 2) end
	end
	for _, one in ipairs(Fixed(city)) do
		local _, x, y = Marks.Place(one.p)
		Add(one.name, one.p, x, y, 100 / 3 * sqrt(one.n) * 2)
	end
	table.sort(out, function(a, b)
		if a.wide ~= b.wide then return a.wide > b.wide end
		return a.name < b.name
	end)
	return out
end
-- All that are known, for Find A Place: { name, p, kind, city }.
function ns.QuartersKnown()
	local out = {}
	for _, ui in ipairs(ns.FLAT_CITIES) do
		for _, one in ipairs(ns.FlatCity(ui) and ns.Quarters(ui) or {}) do
			out[#out + 1] = { name = one.name, p = one.p, kind = 'Part of ' .. ns.FlatCity(ui), city = ui }
		end
	end
	return out
end
-- The names to write on the map that is up; nil where there are none to write (Towns.lua).
function ns.QuartersUp()
	local d = ns.FlatNow()
	if d and d.z and d.z >= CLOSER and d.map and ns.FlatCity(d.ui) then return ns.Quarters(d.ui) end
	return nil
end

-- The quarter at a place of the city whose map is up (yards north and west): its name, or nil.
function ns.QuarterAt(n, w)
	local d = ns.FlatNow()
	local city = d and ns.FlatCity(d.ui)
	if not city then return nil end
	local kept, best, least = Known(d.ui), nil, nil
	for i = -REACH, REACH do
		for j = -REACH, REACH do
			local x, y = n + i * CELL, w + j * CELL
			local name = kept.at[Square(x, y)]
			local far = i * i + j * j
			if name and (not least or far < least) then best, least = kept.names[name], far end
		end
	end
	if best then return best end
	local name, _, zone = ns.AreaAt(d.map and Marks.Where(d.map, n, w))
	return name and zone and G.ZoneName(zone) == city and name ~= city and name or nil
end
-- The one you are in, where the city whose map this is is the one you are in.
function ns.QuarterNow(ui)
	local mine, city = Mine()
	return mine == ui and mine and Heard(city) or nil
end
-- Closer to one, on the map that is up. False where it is not known.
function ns.QuarterGo(name)
	local d = ns.FlatNow()
	for _, one in ipairs(d and ns.FlatCity(d.ui) and ns.Quarters(d.ui) or {}) do
		if one.name == name then
			return ns.FlatGoTo(one.x, one.y, SHOWN)
		end
	end
	return false
end
-- A press on the map that is on no mark: on a quarter's name, closer to it.
function ns.QuarterPress(x, y, byKey)
	local name = ns.QuartersUp() and ns.TownNameAt(x, y, byKey and 10 or 0)
	return name and ns.QuarterGo(name) or false
end

-- Walking through a city, the globe open or not.
local watch, inIt, city = CreateFrame('Frame'), nil, nil
local at                              -- where you were last in it, for the gate you leave by (Gates.lua)
local function Look()
	local name = Heard(city)
	local land, n, w = ns.UnitGround('player')
	at = land and { ui = inIt, land = land, x = n, y = w, when = GetTime() } or nil
	if not (name and land and land == ns.FlatLand(inIt)) then return end
	local kept, number = Known(inIt, true), nil
	for i, one in ipairs(kept.names) do if one == name then number = i break end end
	if not number then
		number = #kept.names + 1
		kept.names[number] = name
	end
	local square = Square(n, w)
	if kept.at[square] ~= number then
		kept.at[square] = number
		made[inIt] = nil
		if ns.FlatNow() then G.Changed() end
	end
end
watch:SetScript('OnUpdate', function(self, elapsed)
	self.t = (self.t or 0) + elapsed
	if self.t < STEP then return end
	self.t = 0
	if inIt then ns.Try('the globe', Look) end
end)
watch:Hide()
local function Set()
	inIt, city = Mine()
	if at and inIt ~= at.ui then
		if ns.CityLeft then ns.CityLeft(at) end
		at = nil
	end
	watch:SetShown(inIt ~= nil)
	if ns.FlatNow() then G.Changed() end           -- (the scroll says the one you are in)
end
for _, event in ipairs({ 'PLAYER_ENTERING_WORLD', 'ZONE_CHANGED_NEW_AREA', 'ZONE_CHANGED', 'ZONE_CHANGED_INDOORS' }) do Marks.On(event, function() ns.Try('the globe', Set) end) end
