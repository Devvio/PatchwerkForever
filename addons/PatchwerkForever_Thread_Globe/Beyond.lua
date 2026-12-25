-- Globe (Thread): what is over there. With a zone in the picture, the zones that lie across its edges are pointed to from
-- there (Next.lua's pointers): their name and their levels, in the colour those have for you. Pressed, the globe turns to
-- that zone and fits it in the picture. A zone whose own name is in the picture is not pointed to.
local _, ns = ...
if not (ns.linked and ns.G and ns.PointTo and ns.ZonePlace and ns.ZoneInView) then return end
local G = ns.G

local FROM = G.VIEW * 2.6             -- the globe's zoom from which there are any
local ACROSS, DOWN = 7, 5             -- places looked at along the picture's edges: across, and up and down
local MOST = 6
local INK = { 1, 0.95, 0.85 }

local around, count = {}, 0           -- the zones at the edges, in the order they are found: { c, zone, times (looked at and found) }
local function Look(x, y)
	local p = G.Under(x, y)
	if not p then return end
	local c, zone = G.ZoneAt(p)
	if not zone then return end
	for i = 1, count do
		if around[i].zone == zone then
			around[i].times = around[i].times + 1
			return
		end
	end
	count = count + 1
	local one = around[count] or {}
	around[count] = one
	one.c, one.zone, one.times = c, zone, 1
end
local function More(a, b)
	if a.times ~= b.times then return a.times > b.times end
	return a.zone.id < b.zone.id
end
-- The zones across the picture's edges, those with the most of them there first.
local function Around()
	count = 0
	local right, low, high = G.Edges()
	for i = 0, ACROSS - 1 do
		local x = right * (2 * i / (ACROSS - 1) - 1) * 0.98
		Look(x, high * 0.98)
		Look(x, low * 0.98)
	end
	for i = 1, DOWN - 2 do
		local y = low + (high - low) * i / (DOWN - 1)
		Look(right * 0.98, y)
		Look(-right * 0.98, y)
	end
	for i = #around, count + 1, -1 do around[i] = nil end
	table.sort(around, More)
	return around
end

-- Where a zone's name is written on the globe: with that in the picture, it needs no pointing to.
local function Named(name)
	for _, label in ipairs(G.Labels()) do
		if label.kind == 'zone' and label.text == name then return label.at end
	end
end

ns.PointTo(5, function(add)
	if not ns.Get('globeNames') or ns.FlatOn and ns.FlatOn() or G.look.r < FROM then return end
	local _, here = nil, nil
	local mid = G.Under(0, 0)
	if mid then _, here = G.ZoneAt(mid) end
	if not here then return end
	local n = 0
	for _, one in ipairs(Around()) do
		if one.zone ~= here and n < MOST then
			local zone = one.zone
			local at = ns.ZonePlace(one.c, zone)
			zone.named = zone.named or Named(at.name) or at.p
			local least, most = ns.ZoneLevels(zone)
			zone.goes = zone.goes or function() ns.GoToPlace(at, true) end
			if add('zone' .. zone.id, zone.named, at.name, least and ns.LevelsText(least, most, 'Levels ') or '', INK, zone.goes) then n = n + 1 end
		end
	end
end)
