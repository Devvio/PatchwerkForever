-- Globe (Thread): what is over there. With a zone in the picture, the zones that lie across its edges are pointed to from
-- there (Next.lua's pointers): their name and their levels, in the colour those have for you. Pressed, the globe turns to
-- that zone and fits it in the picture. A zone whose own name is in the picture is not pointed to.
--
-- And from zone to zone: Ctrl with an arrow goes to the zone that borders this one on that side, and the zones around it are
-- a list, each with its levels and which way it is: What Is Here's last line, or the gamepad's D-pad up. The list goes along
-- to the zone that is chosen from it.
local _, ns = ...
if not (ns.linked and ns.G and ns.PointTo and ns.ZonePlace and ns.ZoneInView) then return end
local G = ns.G
local max, floor, sqrt = math.max, math.floor, math.sqrt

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
-- The zones across the picture's edges, those with the most of them there first. (Kept while the globe is not turned.)
local seen = {}
local function Around()
	local right, low, high = G.Edges()
	local look = G.look
	if seen.lat == look.lat and seen.lon == look.lon and seen.r == look.r and seen.right == right and seen.low == low and seen.high == high then return around end
	seen.lat, seen.lon, seen.r, seen.right, seen.low, seen.high = look.lat, look.lon, look.r, right, low, high
	count = 0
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

-- The zone at the middle of the picture: its continent, and it; or the one the globe is on its way to.
local bound                           -- { c, zone, r }: gone to from zone to zone, until the globe is turned from it
local function Here()
	if ns.FlatOn and ns.FlatOn() then return nil end
	if bound then
		local p = bound.zone.mid
		if G.Gliding() or p and G.Under(0, 0) and G.Dot(G.Under(0, 0), p) > 0.99999 then return bound.c, bound.zone end
		bound = nil
	end
	if G.look.r < G.VIEW * 1.4 then return nil end
	local mid = G.Under(0, 0)
	if mid then return G.ZoneAt(mid) end
end

ns.PointTo(5, function(add)
	if not ns.Get('globeNames') or G.look.r < FROM then return end
	local _, here = Here()
	if not here then return end
	local n = 0
	for _, one in ipairs(Around()) do
		if one.zone ~= here and n < MOST then
			local zone = one.zone
			zone.at = zone.at or ns.ZonePlace(one.c, zone)
			local at = zone.at
			zone.named = zone.named or G.NameAt(at.name) or at.p
			-- (its levels, in the colour they have for one of your level)
			local mine = ns.MyLevel()
			if not zone.says or zone.saysFor ~= mine then
				local least, most = ns.ZoneLevels(zone)
				zone.says, zone.saysFor = least and ns.LevelsText(least, most, 'Levels ') or nil, mine
			end
			zone.goes = zone.goes or function() ns.GoToPlace(at, true) end
			if add('zone' .. zone.id, zone.named, at.name, zone.says or '', INK, zone.goes) then n = n + 1 end
		end
	end
end)

---------------------------------------------------------------------------
-- From zone to zone
---------------------------------------------------------------------------
local LOOKS, OFF = 90, 0.3            -- places looked at along a zone's outline, and so far beyond it (terrain tiles)
local LEAST = 0.35                    -- a zone is that way if it lies no further from it than this tells (a cosine)
local SMALL = 0.6
local SIDES = { { OFF, 0 }, { -OFF, 0 }, { 0, OFF }, { 0, -OFF } }
local WAY = { floorup = { 1, 0, 'north' }, floordown = { -1, 0, 'south' }, zoneleft = { 0, 1, 'west' }, zoneright = { 0, -1, 'east' } }

local function Unit(north, west)
	local d = max(1e-6, sqrt(north * north + west * west))
	return north / d, west / d
end
-- The zones that border one: { c, zone, north, west (which way, a length of 1), times }, those with the longest border first.
-- Found by looking across its outline, once a zone.
local borders = {}
local function Borders(c, zone)
	if borders[zone] then return borders[zone] end
	local list, by, n = {}, {}, 0
	local lines = G.Outline(c, zone)
	for _, ring in ipairs(lines) do n = n + #ring end
	local mx, my = G.FromGlobe(c, zone.mid)
	local step, i = max(1, floor(n / LOOKS)), 0
	for _, ring in ipairs(lines) do
		for _, p in ipairs(ring) do
			i = i + 1
			if i % step == 0 then
				local gx, gy = G.FromGlobe(c, p)
				for _, side in ipairs(SIDES) do
					local c2, other = G.ZoneAt({ G.OnGlobe(c, gx + side[1], gy + side[2]) })
					if other and other ~= zone then
						local one = by[other]
						if not one then
							one = { c = c2, zone = other, north = 0, west = 0, times = 0 }
							by[other], list[#list + 1] = one, one
						end
						one.times, one.north, one.west = one.times + 1, one.north + my - gy, one.west + mx - gx
					end
				end
			end
		end
	end
	-- (which way it is: as much by where the border lies as by where its own middle does)
	for k = #list, 1, -1 do
		local one = list[k]
		if one.times < 2 then
			table.remove(list, k)
		else
			G.Outline(one.c, one.zone)
			local ox, oy = G.FromGlobe(c, one.zone.mid)
			local n1, w1 = Unit(one.north, one.west)
			local n2, w2 = Unit(my - oy, mx - ox)
			one.north, one.west = Unit(n1 + n2, w1 + w2)
		end
	end
	table.sort(list, More)
	borders[zone] = list
	return list
end

local function Go(one)
	bound = { c = one.c, zone = one.zone }
	ns.GoToPlace(ns.ZonePlace(one.c, one.zone), true)
end

-- The zones around one, listed; again for the one chosen.
local function List(c, zone)
	ns.HereShow({ title = 'Around ' .. G.ZoneName(zone), Lines = function()
		local out = {}
		for i, one in ipairs(Borders(c, zone)) do
			local least, most = ns.ZoneLevels(one.zone)
			local name = G.ZoneName(one.zone)
			out[i] = { icon = 'point', turn = math.atan2(one.north, -one.west) - math.pi / 2, text = least and name .. '  ' .. ns.LevelsText(least, most) or name,
				far = ns.WhichWay(one.north, one.west), does = 'show that zone', click = function()
					Go(one)
					List(one.c, one.zone)
				end }
		end
		if #out == 0 then out[1] = { text = ns.SOFT:format('Only the sea is around it.') } end
		return out
	end }, true)
end
function ns.ZonesAround()
	local c, zone = Here()
	if not zone then return false end
	List(c, zone)
	return true
end
-- Whether there is a zone here with others around it.
function ns.AroundHere() return select(2, Here()) ~= nil end

-- To the zone that borders this one on that side ('floorup' north, 'floordown' south: on the map of a dungeon the same keys are its floors').
local function NextZone(what)
	local way = WAY[what]
	local c, zone = Here()
	if not zone then
		ns.Say('Closer in, this goes from zone to zone.')
		return
	end
	local best, most
	for _, one in ipairs(Borders(c, zone)) do
		local toward = one.north * way[1] + one.west * way[2]
		if toward > LEAST then
			-- (a city, or another small one, gives way to a zone that lies nearly as much on that side)
			if one.zone.reach < zone.reach * SMALL then toward = toward * SMALL end
			if not most or toward > most then best, most = one, toward end
		end
	end
	if not best then
		ns.Say(('No zone borders %s on the %s.'):format(G.ZoneName(zone), way[3]))
		return
	end
	Go(best)
	ns.Say(G.ZoneName(best.zone))
end
ns.GlobeOn('key', function(what)
	if what == 'around' then return ns.ZonesAround() end
	-- (up and down are the floors' keys on a flat map: Floors.lua)
	if not WAY[what] or ns.FlatOn() then return false end
	NextZone(what)
	return true
end)
