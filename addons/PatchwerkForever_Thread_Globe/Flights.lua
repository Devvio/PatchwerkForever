-- Globe (Thread): flights.
--
--   the network     at continent zoom, an ink arc joins each two flight points of your side that have a
--                   flight between them: dashed where you know both, dotted where you do not. Point at a
--                   flight point and its flights are picked out (Show The Flight Network; the flights come
--                   from Routes (Thread)'s map data, through the base, for the continents it has loaded)
--   under way       on a flight, a boat or a zeppelin, the journey is drawn as on an adventurer's map: a bold red
--                   line grows behind you as you go, the way ahead is red dashes marching on to where you are
--                   going, your gryphon, boat or zeppelin rides on it, and the globe follows you (unless you have
--                   turned it yourself in the last few seconds). Over the picture, where you are going and how
--                   long is left. The time of each flight is kept once you have flown it, so the next one on that
--                   way is right; until then it is Routes' time, or a guess from how far it is. A boat's or
--                   zeppelin's time is Routes'
--   at a flight     with Open At Flight Masters (off as it comes), the globe opens beside the game's flight
--     master        map, turned to your continent, the flight points you can fly to lit. Click one for its
--                   way and cost; click it again to fly there. It closes with the flight map.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks
local Base = ns.Base
local Trails, Guides = Base.Trails, Base.Guides

local floor, min, max, sqrt, acos = math.floor, math.min, math.max, math.sqrt, math.acos
local VIEW = G.VIEW
local NETWORK = { VIEW * 1.1, VIEW * 7 }          -- the network is shown between these zooms
local INK = { 0.26, 0.18, 0.10 }
local LIT = { 1, 0.80, 0.30, 0.95 }
local RED, RED_AHEAD = { 0.72, 0.10, 0.06, 0.95 }, { 0.80, 0.16, 0.08, 0.75 }
local CRUMB = 0.003                   -- a place you pass is kept for the line behind you once this far (radians) from the last
local FOLLOW = 6                      -- the globe follows you while it has been left alone this many seconds
local EASE = 1.5                      -- and turns toward you at this share of the way a second
local AIR = 30                        -- yards a second a flight goes, for a guess
local LANDED = 400                    -- a flight that ends this near (yards) where it was going is kept

local function On(key) return ns.Get(key) and true or false end
local function HasFlights() return type(Trails) == 'table' and Trails.Has and Trails:Has() and type(Trails.Flights) == 'function' end

local function XY(position)
	if type(position) ~= 'table' then return nil end
	if position.GetXY then return position:GetXY() end
	return position.x, position.y
end

-- Kept for KEEP seconds, or until something of it may have changed.
local KEEP = 20
local points, pointsAt, flights, flightsAt = nil, 0, nil, 0
local function Forget() points, flights = nil, nil end
ns.GlobeOn('show', Forget)
Marks.On('TAXIMAP_CLOSED', Forget)
if type(Trails) == 'table' and Trails.OnChange then Trails:OnChange(Forget) end

-- The flight points of your side the game shows on each continent's map: by their number, { p, known, name }.
local function Points()
	if points and GetTime() - pointsAt < KEEP then return points end
	local out = {}
	points, pointsAt = out, GetTime()
	local taxi = rawget(_G, 'C_TaxiMap')
	if not (type(taxi) == 'table' and taxi.GetTaxiNodesForMap and Guides and Guides.WorldOf) then return out end
	local side = UnitFactionGroup and UnitFactionGroup('player')
	local sides = Enum and Enum.FlightPathFaction or {}
	local horde, alliance = sides.Horde or 1, sides.Alliance or 2
	for map in pairs(G.continents) do
		local uiMap = G.UiMap(map)
		local ok, nodes = pcall(taxi.GetTaxiNodesForMap, uiMap or 0)
		for _, node in ipairs(uiMap and ok and type(nodes) == 'table' and nodes or {}) do
			local theirs = (node.faction == horde and side ~= 'Horde') or (node.faction == alliance and side ~= 'Alliance')
			local x, y = XY(node.position)
			if not theirs and x and type(node.nodeID) == 'number' then
				local m, wx, wy = Guides.WorldOf(uiMap, x, y)
				local p = m and Marks.Where(m, wx, wy)
				if p then out[node.nodeID] = { p = p, known = not node.isUndiscovered, name = node.name, map = m, x = wx, y = wy } end
			end
		end
	end
	return out
end

ns.FlightPoints = Points
-- A flight point's name without its zone's, which ends it.
function ns.FlightName(one) return one.name:match('^([^,]+)') or one.name end

-- The flights Routes (Thread) knows: { [from] = { [to] = seconds } }, both ways.
local function Flights()
	if flights and GetTime() - flightsAt < KEEP then return flights end
	local out = {}
	if not HasFlights() then return out end
	flights, flightsAt = out, GetTime()
	for _, list in pairs(Trails:Flights() or {}) do
		for _, f in ipairs(type(list) == 'table' and list or {}) do
			local a, b, secs = f[1], f[2], f[3]
			if type(a) == 'number' and type(b) == 'number' then
				out[a] = out[a] or {}
				out[a][b] = tonumber(secs) or out[a][b]
				out[b] = out[b] or {}
				out[b][a] = out[b][a] or tonumber(secs)
			end
		end
	end
	return out
end

-- How long the flights you have taken took: { ['from>to'] = seconds }.
local function Times()
	local db = ns.Kept()
	if type(db.flightTimes) ~= 'table' then db.flightTimes = {} end
	return db.flightTimes
end

-- The quickest way from one flight point to each other on its continent, over the points you know: { [id] = seconds };
-- only as far as `to`, where given.
local function Quickest(from, to)
	local flights, points, times = Flights(), Points(), Times()
	local map = points[from] and points[from].map
	local best, done = { [from] = 0 }, {}
	while true do
		local at
		for id, secs in pairs(best) do
			if not done[id] and (not at or secs < best[at]) then at = id end
		end
		if not at or at == to then return best end
		done[at] = true
		for id, secs in pairs(flights[at] or {}) do
			local b = points[id]
			if b and b.known and b.map == map then
				local took = times[at .. '>' .. id] or secs
				if not best[id] or best[at] + took < best[id] then best[id] = best[at] + took end
			end
		end
	end
end

-- The places it flies to, by their number, and how long each takes (seconds).
function ns.FlightsFrom(id)
	local out = Quickest(id)
	out[id] = nil
	return out
end

-- The flights that leave a flight point, and how long each takes: as you have flown it, else as Routes (Thread) has it.
function ns.FlightNet(id)
	local out, times = {}, Times()
	for to, secs in pairs(Flights()[id] or {}) do out[to] = times[id .. '>' .. to] or secs end
	return out
end

---------------------------------------------------------------------------
-- The network
---------------------------------------------------------------------------
local function Lit()
	local hot = Marks.Hot()
	return hot and hot.source == 'flights' and hot.nodeID or nil
end

Marks.Source('network', {
	order = 25,
	every = 120,
	Shown = function() return On('globeNetwork') and On('globeFlights') and HasFlights() end,
	Key = function(r) return (r >= NETWORK[1] and r <= NETWORK[2] and 'in' or 'out') .. ':' .. tostring(Lit()) end,
	Fill = function(_, line)
		local r = Marks.Zoom()
		if r < NETWORK[1] or r > NETWORK[2] then return end
		local points, lit = Points(), Lit()
		for a, tos in pairs(Flights()) do
			for b in pairs(tos) do
				local pa, pb = points[a], points[b]
				if a < b and pa and pb then
					local on = lit == a or lit == b
					local known = pa.known and pb.known
					-- (smooth, and in ink: picked out while its flight point is pointed at)
					line({ at = { pa.p, pb.p }, arc = true, step = 2, width = on and 5 or 4, dashed = true, dash = known and 10 or 3, gap = 7,
						colour = on and LIT or { INK[1], INK[2], INK[3], known and 0.9 or 0.75 } })
				end
			end
		end
	end,
})
if type(Trails) == 'table' and Trails.OnChange then Trails:OnChange(function() Marks.Changed('network') end) end

---------------------------------------------------------------------------
-- Under way
---------------------------------------------------------------------------
local flying                          -- { from, to (flight points), name, dest = { map, x, y, p }, origin = { p }, start, guess }
local wasOnTaxi = false

local function OnTaxi()
	if not UnitOnTaxi then return false end
	local ok, on = pcall(UnitOnTaxi, 'player')
	return ok and on == true
end

local function TaxiMap()
	local ok, id = pcall(rawget(_G, 'GetTaxiMapID') or function() end)
	return ok and type(id) == 'number' and id or nil
end

-- The flight points at the flight master's now: by slot, { node, name, state, uiMap, x, y }.
local function AtMaster()
	local taxi = rawget(_G, 'C_TaxiMap')
	local ui = TaxiMap()
	if not (ui and type(taxi) == 'table' and taxi.GetAllTaxiNodes) then return {} end
	local ok, nodes = pcall(taxi.GetAllTaxiNodes, ui)
	local out = {}
	for _, n in ipairs(ok and type(nodes) == 'table' and nodes or {}) do
		local x, y = XY(n.position)
		if type(n.slotIndex) == 'number' and x then
			out[n.slotIndex] = { node = n.nodeID, name = n.name, state = n.state, uiMap = ui, x = x, y = y }
		end
	end
	return out
end

local CURRENT = Enum and Enum.FlightPathState and Enum.FlightPathState.Current or 0
local REACHABLE = Enum and Enum.FlightPathState and Enum.FlightPathState.Reachable or 1

-- A flight is taken: where from, where to, and how long it should take.
local function Taken(slot)
	local nodes = AtMaster()
	local to = nodes[slot]
	if not (to and Guides and Guides.WorldOf) then return end
	local from
	for _, n in pairs(nodes) do
		if n.state == CURRENT then from = n end
	end
	local m, wx, wy = Guides.WorldOf(to.uiMap, to.x, to.y)
	local dest = m and Marks.Where(m, wx, wy)
	local _, me, mx, my = G.MyPlace()
	if not (dest and me) then return end
	local key = from and from.node and (from.node .. '>' .. tostring(to.node)) or nil
	local secs = key and Times()[key]
	local learned = secs ~= nil
	if not secs and from and from.node then
		local known = Flights()[from.node]
		secs = known and known[to.node]
	end
	if not secs then
		local yards = acos(max(-1, min(1, G.Dot(me, dest)))) * G.RW
		secs = yards / AIR + 20
	end
	flying = { from = from and from.node, to = to.node, name = to.name, key = key, start = GetTime(), secs = secs, learned = learned,
		dest = { map = m, x = wx, y = wy, p = dest }, origin = { p = me, x = mx, y = my } }
	Marks.Changed('underway')
end

if type(rawget(_G, 'TakeTaxiNode')) == 'function' and hooksecurefunc then
	hooksecurefunc('TakeTaxiNode', function(slot) ns.Try('the globe', Taken, slot) end)
end

local function Left()
	if not flying then return 0 end
	return max(0, flying.secs - (GetTime() - flying.start))
end

function ns.Clock(secs)
	secs = floor(secs + 0.5)
	return ('%d:%02d'):format(floor(secs / 60), secs % 60)
end
local Clock = ns.Clock

-- The journey you are on: a flight, or a boat or zeppelin (Sky.lua). { kind, name, ahead = { directions }, arc,
-- left (seconds), learned }; nil on none.
local drawnAt = 0                     -- when the globe was last drawn for it
local crumbs = {}                     -- where you have been this journey: directions on the sphere
local function Journey()
	if flying and OnTaxi() then
		local _, me = G.MyPlace()
		if not me then return nil end
		return { kind = 'flight', name = flying.name, ahead = { me, flying.dest.p }, arc = true, left = Left(), learned = flying.learned,
			dest = flying.dest.p, from = flying.origin.p }
	end
	local v = ns.Voyage and ns.Voyage()
	if v and v.to then
		return { kind = v.kind == 'zeppelin' and 'zeppelin' or 'boat', name = v.to.name, ahead = v.ahead, left = v.left,
			dest = v.ahead[#v.ahead] }
	end
	return nil
end

Marks.Source('underway', {
	order = 85,
	every = 0.5,
	plain = true,
	Shown = function() return Journey() ~= nil end,
	Fill = function(mark, line)
		local j = Journey()
		if not j then return end
		local me = j.ahead[1]
		-- behind you: a bold red line, grown from where you set out
		local behind = {}
		for i, p in ipairs(crumbs) do behind[i] = p end
		behind[#behind + 1] = me
		if #behind >= 2 then line({ at = behind, colour = RED, width = 6, step = 2 }) end
		-- ahead: red dashes, marching on
		line({ at = j.ahead, arc = j.arc, dashed = true, dash = 12, gap = 8, march = 26, colour = RED_AHEAD, width = 4, step = 2 })
		-- what you ride, on the line where you are
		mark({ p = me, icon = Marks.Icon(j.kind), size = 26, dy = 18, rank = 97, keep = true, name = j.name,
			lines = { ('About %s left'):format(Clock(j.left or 0)) } })
		mark({ p = j.dest, icon = Marks.Icon(j.kind == 'flight' and 'flight' or j.kind), size = 22, rank = 96, keep = true, name = j.name,
			lines = { ('Arriving in about %s'):format(Clock(j.left or 0)),
				j.kind ~= 'flight' and 'By the times Routes (Thread) knows.'
				or (j.learned and 'As long as it took before.' or 'A guess, until you have flown it once.') } })
	end,
})

-- the words over the picture while you fly
local banner
local function Banner()
	if banner then return banner end
	local _, view = G.Frames()
	banner = view:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	ns.GlobeText(banner, 'Fonts\\FRIZQT__.TTF', 13)
	banner:SetTextColor(1, 0.86, 0.45)
	banner:SetPoint('TOP', view, 'TOP', 0, -44)
	return banner
end

local tick = 0
ns.GlobeOn('frame', function(elapsed)
	tick = tick + (elapsed or 0)
	if tick < 0.5 then return end
	tick = 0
	local j = Journey()
	if j then
		local verb = j.kind == 'boat' and 'Sailing to %s: about %s left' or 'Flying to %s: about %s left'
		Banner():SetText(verb:format(j.name or '?', Clock(j.left or 0)))
		banner:Show()
	elseif banner then
		banner:Hide()
	end
end)

-- On a journey: the places passed are kept for the line behind you; the dashes march (the globe is drawn every
-- frame for them); and the globe follows you, unless it was turned by hand a moment ago.
local journeying = false
ns.GlobeOn('frame', function(elapsed)
	local j = Journey()
	if not j then
		if journeying then
			journeying = false
			crumbs = {}
			Marks.Changed('underway')
		end
		return
	end
	journeying = true
	local me = j.ahead[1]
	local last = crumbs[#crumbs]
	if not last then
		crumbs[1] = j.from or me
		last = crumbs[1]
	end
	if acos(max(-1, min(1, G.Dot(last, me)))) > CRUMB then crumbs[#crumbs + 1] = me end
	if ns.FlatOn and ns.FlatOn() then return end
	if not G.Turning() and not G.Gliding() and G.Idle() > FOLLOW then
		local look = G.look
		local lat, lon = math.asin(max(-1, min(1, me[3]))), math.atan2(me[2], me[1])
		local dlon = (lon - look.lon + math.pi) % (2 * math.pi) - math.pi
		local k = min(1, (elapsed or 0) * EASE)
		look.lat = look.lat + (lat - look.lat) * k
		look.lon = look.lon + dlon * k
	end
	-- (with Reduce Motion its dashes do not march: a few drawings a second are enough for the way itself)
	if not ns.Still() or GetTime() - drawnAt > 0.2 then
		drawnAt = GetTime()
		G.Changed()
	end
end)

-- (the flight ended: its time is kept when it came down where it was going)
local watch = CreateFrame('Frame')
watch:SetScript('OnUpdate', function(self, elapsed)
	self.t = (self.t or 0) + elapsed
	if self.t < 1 then return end
	self.t = 0
	local on = OnTaxi()
	if wasOnTaxi and not on and flying then
		local _, me = G.MyPlace()
		if me and flying.key and acos(max(-1, min(1, G.Dot(me, flying.dest.p)))) * G.RW < LANDED then
			Times()[flying.key] = floor(GetTime() - flying.start + 0.5)
			local mine = ns.Mine()
			mine.flights = (tonumber(mine.flights) or 0) + 1
		end
		flying = nil
		Marks.Changed('underway')
	elseif flying and not on and GetTime() - flying.start > 15 then
		flying = nil                  -- (taken, but never in the air)
	end
	wasOnTaxi = on
end)

---------------------------------------------------------------------------
-- At a flight master
---------------------------------------------------------------------------
local master = { open = false, byUs = false, picked = nil }

Marks.Source('taxi', {
	order = 95,
	Shown = function() return master.open end,
	Fill = function(mark, line)
		if not (Guides and Guides.WorldOf) then return end
		local here
		local list = {}
		for slot, n in pairs(AtMaster()) do
			local m, wx, wy = Guides.WorldOf(n.uiMap, n.x, n.y)
			local p = m and Marks.Where(m, wx, wy)
			if p then
				if n.state == CURRENT then here = p end
				list[#list + 1] = { slot = slot, n = n, p = p }
			end
		end
		for _, one in ipairs(list) do
			local n, slot = one.n, one.slot
			if n.state == REACHABLE then
				local picked = master.picked == slot
				local cost = rawget(_G, 'TaxiNodeCost') and select(2, pcall(TaxiNodeCost, slot)) or nil
				local money = type(cost) == 'number' and cost > 0 and rawget(_G, 'GetCoinTextureString') and GetCoinTextureString(cost) or nil
				mark({ p = one.p, icon = Marks.Icon('flight'), tint = picked and { 1, 0.86, 0.4 } or { 1, 1, 1 }, size = picked and 24 or 18,
					rank = picked and 99 or 94, keep = picked, name = n.name, what = 'Flight Point', lines = { type(money) == 'string' and money or nil },
					does = { picked and 'fly there' or 'see the way; click again to fly' },
					click = function()
						if master.picked == slot then
							if InCombatLockdown and InCombatLockdown() then return end
							pcall(TakeTaxiNode, slot)
						else
							master.picked = slot
							Marks.Changed('taxi')
						end
					end })
				if picked and here then
					line({ at = { here, one.p }, arc = true, dashed = true, colour = { 1, 0.86, 0.45, 0.95 }, width = 4 })
				end
			elseif n.state == CURRENT then
				mark({ p = one.p, icon = Marks.Icon('flight'), size = 20, rank = 98, keep = true, name = n.name, what = 'Flight Point' })
			end
		end
	end,
})

-- What each flight cost this character when last at its flight master: { ['from>to'] = copper }.
local function Fares()
	local mine = ns.Mine()
	if type(mine.fares) ~= 'table' then mine.fares = {} end
	return mine.fares
end
local function Ask()
	local nodes, from = AtMaster(), nil
	for _, n in pairs(nodes) do if n.state == CURRENT then from = n.node end end
	for slot, n in pairs(from and nodes or {}) do
		local cost = n.node and n.state == REACHABLE and ns.NumberOf(ns.Ask(rawget(_G, 'TaxiNodeCost'), slot))
		if cost then Fares()[from .. '>' .. n.node] = cost end
	end
end
function ns.Fare(from, to) return ns.NumberOf(Fares()[from .. '>' .. to]) end

Marks.On('TAXIMAP_OPENED', function()
	Ask()
	master.open, master.picked = true, nil
	Marks.Changed('taxi')
	if not On('globeTaxi') or (InCombatLockdown and InCombatLockdown()) then return end
	local window = G.Frames()
	master.byUs = not (window and window:IsShown())
	ns.Toggle(true)
	local _, me = G.MyPlace()
	if me then G.GlideTo(me, G.FitRadius(0.30)) end
end)
Marks.On('TAXIMAP_CLOSED', function()
	master.open, master.picked = false, nil
	Marks.Changed('taxi')
	if master.byUs then
		master.byUs = false
		ns.Toggle(false)
	end
end)

-- For the checks outside the game.
function ns.FlightsState()
	return { flying = flying, left = flying and Left() or nil, master = master, banner = banner and banner:IsShown() and banner:GetText() or nil }
end
