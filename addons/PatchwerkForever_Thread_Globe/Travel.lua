-- Globe (Thread): travel on the globe.
--
--   your route        the trail Routes (Thread) leads you along, in its own colours (a flight is a
--                     dashed arc, a boat or zeppelin a dashed line over the sea), and the numbered
--                     stops of My Route; a click on a stop lists what can be done with it
--   boats, zeppelins  where each puts in and the way it sails (what Routes (Thread) knows of them);
--                     the tram likewise, and the lifts it knows, from zone level in
--   flight points     those the game shows your side, from zone level in; grey ones you have not found
--   herb and ore      the spots Routes (Thread) remembers, close in
--   the map pin       the game's own: Ctrl-click sets it; a click on it has it tracked or not,
--                     Ctrl-click on it clears it, Shift-click links it in chat. With keys or a gamepad,
--                     Set Or Clear The Map Pin does it at the middle of the picture.
--
-- The trail, the boats and the spots come through the base (PatchwerkForever.Trails): this addon does
-- not know Routes (Thread), and shows none of them without it.
local ADDON, ns = ...
if not (ns.linked and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks
local Base = ns.Base
local Trails, MyRoute, Guides = Base.Trails, Base.MyRoute, Base.Guides

local floor, ceil, log, sqrt = math.floor, math.ceil, math.log, math.sqrt
local VIEW = G.VIEW
local FLIGHTS_FROM = VIEW * 1.4       -- flight points are shown from this zoom in (the globe's radius, points)
local NODES_FROM = VIEW * 5           -- and herb and ore spots from this
local NEAR = 14                       -- with keys, the pin this near the middle of the picture is the one meant
local THERE, AWAY = 25, 60            -- yards: this near you are there; and from this far a pin leads you
local STOP_TINT = { 0.56, 0.80, 1.0 }
-- how each kind of crossing looks and reads (one this file does not know looks like a boat)
local KINDS = {
	boat = { icon = 'boat', colour = { 0.62, 0.86, 1.00, 1 }, words = 'Boat to %s', what = 'Dock' },
	zeppelin = { icon = 'zeppelin', colour = { 1.00, 0.74, 0.38, 1 }, words = 'Zeppelin to %s', what = 'Zeppelin Tower' },
	tram = { icon = 'tram', colour = { 0.82, 0.52, 0.40, 0.9 }, words = 'Tram to %s', what = 'Tram Station' },
}
local SIDES = { Alliance = 'A', Horde = 'H' }

local function World(uiMap, x, y)
	if Guides and Guides.WorldOf then return Guides.WorldOf(uiMap, x, y) end
end

local function XY(position)
	if type(position) ~= 'table' then return nil end
	if position.GetXY then return position:GetXY() end
	return position.x, position.y
end

local function Sound(name)
	local kit = rawget(_G, 'SOUNDKIT')
	if type(kit) == 'table' and kit[name] and PlaySound then pcall(PlaySound, kit[name]) end
end

local function HasTrails() return type(Trails) == 'table' and Trails.Has and Trails:Has() end

---------------------------------------------------------------------------
-- Boats, zeppelins and the tram
---------------------------------------------------------------------------
-- The crossings your side may take, as Routes (Thread) gives them (none without it).
function ns.Crossings()
	local side, out = SIDES[UnitFactionGroup and UnitFactionGroup('player') or ''], {}
	for _, c in ipairs(HasTrails() and Trails:Crossings() or {}) do
		if not side or type(c.sides) ~= 'string' or c.sides:find(side, 1, true) then out[#out + 1] = c end
	end
	return out
end

-- Where boats, zeppelins and trams your side may take put in: { { map, x, y, name, look, to (names), waits (words,
-- or nil), ways = { { c, index, to } } }, ... }.
function ns.Docks()
	local stops, seen, list = {}, {}, {}
	for _, c in ipairs(ns.Crossings()) do
		for _, ride in ipairs(c.rides or {}) do
			local from, to = c.stops[ride.from], c.stops[ride.to]
			if from and to then
				-- (a town's dock and its tram station are two stops, though both have the town's name)
				local key = from.map .. ':' .. tostring(c.kind) .. ':' .. from.name
				local stop = stops[key]
				if not stop then
					stop = { map = from.map, x = from.x, y = from.y, name = from.name, look = KINDS[c.kind] or KINDS.boat, to = {}, ways = {},
						waits = type(c.wait) == 'number' and c.wait > 0 and ('Wait: about %d min'):format(ceil(c.wait / 60)) or nil }
					stops[key] = stop
					list[#list + 1] = stop
				end
				if not seen[key .. '>' .. to.name] then
					seen[key .. '>' .. to.name] = true
					stop.to[#stop.to + 1] = to.name
					stop.ways[#stop.ways + 1] = { c = c, index = ride.from, to = to.name }
				end
			end
		end
	end
	for _, stop in ipairs(list) do table.sort(stop.to) end
	return list
end

Marks.Source('crossings', {
	order = 20,
	Shown = function() return ns.Get('globeCrossings') and HasTrails() end,
	Fill = function(mark, line)
		for _, c in ipairs(ns.Crossings()) do
			-- (one of its two ways is drawn: there and back are near enough the same)
			local ride = c.rides and c.rides[1]
			if ride then
				local at = {}
				for _, leg in ipairs(ride.legs or {}) do
					for _, p in ipairs(leg.points) do
						local w = Marks.Where(leg.map, p[1], p[2])
						if w then at[#at + 1] = w end
					end
				end
				line({ at = at, colour = (KINDS[c.kind] or KINDS.boat).colour, width = 7.75, dashed = true, dash = 12, gap = 15 })
			end
		end
		for _, lift in ipairs(Trails.Lifts and Trails:Lifts() or {}) do
			mark({ map = lift.map, x = lift.x, y = lift.y, icon = Marks.Icon('lift'), size = 16, rank = 32, minor = true, from = FLIGHTS_FROM,
				name = lift.name or 'Lift', what = lift.name and 'Lift' or nil })
		end
		for _, stop in ipairs(ns.Docks()) do
			local lines = { stop.look.words:format(table.concat(stop.to, ', ')), stop.waits }
			mark({ map = stop.map, x = stop.x, y = stop.y, icon = Marks.Icon(stop.look.icon), size = 18, rank = 40,
				name = stop.name, what = stop.look.what, lines = lines })
		end
	end,
})

---------------------------------------------------------------------------
-- Flight points
---------------------------------------------------------------------------
Marks.Source('flights', {
	order = 30,
	every = 120,
	Shown = function() return ns.Get('globeFlights') end,
	Fill = function(mark)
		local taxi = rawget(_G, 'C_TaxiMap')
		if not (type(taxi) == 'table' and taxi.GetTaxiNodesForMap) then return end
		local side = UnitFactionGroup and UnitFactionGroup('player')
		local sides = Enum and Enum.FlightPathFaction or {}
		local horde, alliance = sides.Horde or 1, sides.Alliance or 2
		for map in pairs(G.continents) do
			local uiMap = G.UiMap(map)
			local ok, nodes = pcall(taxi.GetTaxiNodesForMap, uiMap)
			for _, node in ipairs(uiMap and ok and type(nodes) == 'table' and nodes or {}) do
				local theirs = (node.faction == horde and side ~= 'Horde') or (node.faction == alliance and side ~= 'Alliance')
				local x, y = XY(node.position)
				if not theirs and x and type(node.name) == 'string' then
					local m, wx, wy = World(uiMap, x, y)
					local unknown = node.isUndiscovered and true or false
					mark({ map = m, x = wx, y = wy, atlas = type(node.atlasName) == 'string' and node.atlasName or nil,
						icon = Marks.Icon(unknown and 'flightoff' or 'flight'), size = 16, rank = unknown and 28 or 30,
						from = FLIGHTS_FROM, name = node.name, nodeID = node.nodeID,
						relight = ns.Get('globeNetwork') and true or nil,      -- (its flights are picked out: Flights.lua)
						what = 'Flight Point', lines = { unknown and 'Not discovered yet: speak to the flight master there.' or nil } })
				end
			end
		end
	end,
})
Marks.On('TAXI_NODE_STATUS_CHANGED', function() Marks.Changed('flights') end)

---------------------------------------------------------------------------
-- Herb and ore spots
---------------------------------------------------------------------------
-- How far the picture reaches from its middle (yards), in steps, so the spots are not asked for again
-- at every touch of the zoom.
local function Reach(r)
	local w, h = G.Size()
	local yards = sqrt(w * w + h * h) / 2 / Marks.PointsAYard(r)
	return 1.5 ^ ceil(log(yards) / log(1.5))
end

local function Middle()
	local p = G.Under(0, -G.Lift())
	if not p then return nil end
	return Marks.Place(p)
end

Marks.Source('nodes', {
	order = 10,
	Shown = function() return ns.Get('globeNodes') and (HasTrails() or ns.GrowAround ~= nil and ns.LoreKnown()) end,
	Key = function(r)
		if r < NODES_FROM then return 'far' end
		local map, x, y = Middle()
		if not map then return 'sea' end
		local reach = Reach(r)
		return ('%d:%d:%d:%d'):format(map, floor(x / reach * 2), floor(y / reach * 2), floor(reach))
	end,
	Fill = function(mark)
		local r = Marks.Zoom()
		if r < NODES_FROM then return end
		local map, x, y = Middle()
		if not map then return end
		local told = {}                     -- by name and the square of 30 yards
		local function Square(name, nx, ny, i, j) return ('%s %d %d'):format(name or '', floor(nx / 30) + i, floor(ny / 30) + j) end
		if HasTrails() then Trails:NodesAround(map, x, y, Reach(r) * 2, function(nx, ny, name, icon, kind)
			for i = -1, 1 do for j = -1, 1 do told[Square(name, nx, ny, i, j)] = true end end
			mark({ map = map, x = nx, y = ny, icon = icon, coords = icon and { 0.08, 0.92, 0.08, 0.92 } or nil, size = 14, rank = 5, minor = true,
				from = NODES_FROM, name = name or 'Node', lines = { kind == 'h' and 'Herb' or kind == 'o' and 'Ore' or nil } })
		end) end
		-- (and where QuestieDB knows of more that you can gather: Grow.lua)
		if ns.GrowAround then ns.GrowAround(map, x, y, Reach(r), function(nx, ny, one)
			if told[Square(one.name, nx, ny, 0, 0)] then return end
			local colour, words = ns.GrowSays(one)
			local icon = ns.GrowIcon(one)
			mark({ map = map, x = nx, y = ny, icon = icon or Marks.Icon('place'), coords = icon and { 0.08, 0.92, 0.08, 0.92 } or nil, size = 14, rank = 4, minor = true, from = NODES_FROM, name = one.name,
				lines = { one.what == 'herb' and 'Herb' or 'Ore', words and colour:format(words) or nil }, does = { 'its page' }, click = function() ns.LoreOpen('Object', one.ids, one.name) end })
		end) end
	end,
})

---------------------------------------------------------------------------
-- The trail
---------------------------------------------------------------------------
Marks.Source('trail', {
	order = 60,
	every = 1,                       -- (the trail starts where you stand)
	Shown = function() return ns.Get('globeRoute') and HasTrails() end,
	Fill = function(mark, line)
		for _, trail in ipairs(Trails:List()) do
			local before
			local colour
			for _, piece in ipairs(trail.pieces or {}) do
				local at = {}
				for _, p in ipairs(piece.points or {}) do
					local w = Marks.Where(piece.map, p[1], p[2])
					if w then at[#at + 1] = w end
				end
				colour = { piece.r or 1, piece.g or 1, piece.b or 1, piece.alpha or trail.alpha or 1 }
				local width = trail.follow and 5 or 3.5
				local ride = piece.how == 'ride'
				-- a boat or zeppelin to another continent: its two halves are joined over the sea
				if before and before.ride and ride and before.map ~= piece.map and before.last and at[1] then
					line({ at = { before.last, at[1] }, colour = colour, width = width, dashed = true })
				end
				line({ at = at, colour = colour, width = width, dashed = ride or piece.how == 'fly', arc = piece.how == 'fly' })
				before = { ride = ride, map = piece.map, last = at[#at] }
			end
			-- (each step after the one you are on ends in a dot)
			local last = trail.last
			if not trail.follow and last and colour then
				mark({ map = last.map, x = last.x, y = last.y, icon = Marks.Icon('dot'), tint = colour, size = 12, rank = 1, under = true })
			end
		end
	end,
})
if type(Trails) == 'table' and Trails.OnChange then
	Trails:OnChange(function()
		Marks.Changed('trail')
		Marks.Changed('crossings')
		Marks.Changed('nodes')
	end)
end

---------------------------------------------------------------------------
-- My Route's stops
---------------------------------------------------------------------------
local function StopMenu(_, m)
	local index, count = m.index, m.count
	local _, view = G.Frames()
	G.Menu(view, function(root)
		root:CreateTitle(m.name)
		root:CreateButton('Go Here First', function() MyRoute:Lead(index) end)
		if index > 1 then root:CreateButton('Move Earlier', function() ns.RouteMove(index, index - 1) end) end
		if index < count then root:CreateButton('Move Later', function() ns.RouteMove(index, index + 1) end) end
		root:CreateButton('Remove From My Route', function() ns.RouteRemove(index) end)
	end)
end

Marks.Source('stops', {
	order = 70,
	every = 5,                       -- (a quest's stop moves as its objectives are done)
	Shown = function() return ns.Get('globeRoute') and type(MyRoute) == 'table' and MyRoute.Entries ~= nil end,
	Fill = function(mark)
		local entries = MyRoute:Entries()
		for _, e in ipairs(entries) do
			if type(e.map) == 'number' and type(e.x) == 'number' and type(e.y) == 'number' then
				local name = e.name or e.label or 'Stop'
				mark({ map = e.map, x = e.x, y = e.y, icon = Marks.Icon('badge'), tint = STOP_TINT, size = e.index == 1 and 24 or 18,
					text = tostring(e.index), rank = 70 - math.min(e.index, 20), keep = e.index == 1,
					name = name, index = e.index, count = #entries,
					what = ('My Route: Stop %d of %d'):format(e.index, #entries), lines = { e.zone }, does = { 'go here first, move or remove it' },
					click = StopMenu })
			end
		end
	end,
})
if type(MyRoute) == 'table' and MyRoute.OnChange then
	MyRoute:OnChange(function() Marks.Changed('stops') end)
end

---------------------------------------------------------------------------
-- The map pin
---------------------------------------------------------------------------
-- (as the game has it: { uiMapID, position })
local function Point()
	-- (your own pin: kept by the base while the game's is lent to Routes to mark the way ahead)
	local marker = ns.Base and ns.Base.Marker
	local ok, point
	if marker and marker.Pin then
		ok, point = pcall(marker.Pin, marker)
	else
		if not (C_Map and C_Map.GetUserWaypoint) then return nil end
		ok, point = pcall(C_Map.GetUserWaypoint)
	end
	return ok and type(point) == 'table' and type(point.uiMapID) == 'number' and point or nil
end
local function Pin()
	local point = Point()
	if not point then return nil end
	local x, y = XY(point.position)
	if not x then return nil end
	return World(point.uiMapID, x, y)
end

local function Tracked()
	local track = rawget(_G, 'C_SuperTrack')
	if not (type(track) == 'table' and track.IsSuperTrackingUserWaypoint) then return false end
	local ok, on = pcall(track.IsSuperTrackingUserWaypoint)
	return ok and on and true or false
end

local function Track(on)
	local track = rawget(_G, 'C_SuperTrack')
	if type(track) == 'table' and track.SetSuperTrackedUserWaypoint then pcall(track.SetSuperTrackedUserWaypoint, on) end
end

local function NoPin()
	if C_Map and C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
	Track(false)
	Sound('UI_MAP_WAYPOINT_REMOVE')
	Marks.Changed('pin')
end
-- Puts the pin back as it was before it was set or cleared: a function, made before that.
local function PinBack()
	local was, tracked = Point(), Tracked()
	return function()
		if not was then return NoPin() end
		pcall(C_Map.SetUserWaypoint, was)
		Track(tracked)
		Marks.Changed('pin')
	end, was ~= nil
end
local function ClearPin()
	local back, was = PinBack()
	NoPin()
	if was then ns.Did('The map pin is removed.', 'the map pin where it was', back) end
end

local function CanSet(uiMap)
	if type(uiMap) ~= 'number' then return false end
	if not C_Map.CanSetUserWaypointOnMap then return true end
	local ok, can = pcall(C_Map.CanSetUserWaypointOnMap, uiMap)
	return ok and can and true or false
end

-- (for Next.lua: the pin's place, while it is the one tracked)
function ns.TrackedPin()
	if not Tracked() then return nil end
	return Pin()
end

-- The name of the place the pin was set for (Card.lua, TownPage.lua), while it lies there still.
function ns.PinName(map, x, y)
	local one = ns.Mine().pin
	return type(one) == 'table' and one.map == map and math.abs(one.x - x) < 5 and math.abs(one.y - y) < 5 and ns.TextOf(one.name) or nil
end

-- Set the pin at a place in the world: on the zone's own map where the game knows one there, else on the
-- continent's. Whether it was set: the game takes none in some places. name: of the place it is set for, if it has one.
local function PinAt(map, wx, wy, name)
	if not (map and C_Map and C_Map.SetUserWaypoint and C_Map.GetMapPosFromWorldPos) then return false end
	local uiMap, px, py
	local ok, found, pos = pcall(C_Map.GetMapPosFromWorldPos, map, CreateVector2D(wx, wy))
	if ok and type(found) == 'number' then
		uiMap, px, py = found, XY(pos)
		local okc, info = pcall(C_Map.GetMapInfoAtPosition, found, px, py)
		local zone = okc and type(info) == 'table' and info.mapID
		if type(zone) == 'number' and zone ~= found then
			local okz, onZone, zonePos = pcall(C_Map.GetMapPosFromWorldPos, map, CreateVector2D(wx, wy), zone)
			local zx, zy = XY(okz and zonePos or nil)
			if okz and onZone == zone and zx and zx >= 0 and zx <= 1 and zy >= 0 and zy <= 1 and CanSet(zone) then
				uiMap, px, py = zone, zx, zy
			end
		end
	end
	if not (uiMap and px and CanSet(uiMap)) then return false end
	local back, was = PinBack()
	if not pcall(C_Map.SetUserWaypoint, { uiMapID = uiMap, position = CreateVector2D(px, py) }) then return false end
	local _, off = ns.Away(map, wx, wy)
	ns.Mine().pin = { map = map, x = wx, y = wy, name = name, off = not off or off > AWAY }
	Track(false)
	Sound('UI_MAP_WAYPOINT_CONTROL_CLICK')
	Marks.Changed('pin')
	ns.Did(was and 'The map pin is moved here.' or 'The map pin is set.', was and 'the map pin where it was' or 'no map pin again', back)
	return true
end

-- The same at x, y of the picture (points from the globe's middle). True when there was a place there.
local function SetPin(x, y)
	if ns.OwnMarkAt and ns.OwnMarkAt(x, y) then return true end        -- (on a dungeon's map: a mark of your own)
	local p = G.Under(x, y)
	local map, wx, wy
	if p then map, wx, wy = Marks.Place(p) end
	if not map then return false end
	if not PinAt(map, wx, wy) then ns.Say('A map pin cannot be set there.') end
	return true
end

-- The pin's link put in the line of chat you are writing, or in a new one. words: what goes before it (a place's name and
-- numbers, for those whom the link tells nothing), and stands alone where the game gives no link.
local function Link(words)
	local ok, link = pcall(C_Map.GetUserWaypointHyperlink)
	link = ok and type(link) == 'string' and link or nil
	local text = words and link and words .. ' ' .. link or words or link
	if not text then return end
	local chat = rawget(_G, 'ChatFrameUtil')
	local Insert = type(chat) == 'table' and chat.InsertLink or rawget(_G, 'ChatEdit_InsertLink')
	local Open = type(chat) == 'table' and chat.OpenChat or rawget(_G, 'ChatFrame_OpenChat')
	if not (Insert and Insert(text)) and Open then Open(text) end
	Sound('UI_MAP_WAYPOINT_CHAT_SHARE')
end

local function Lead(on)
	Track(on)
	Sound(on and 'UI_MAP_WAYPOINT_SUPER_TRACK_ON' or 'UI_MAP_WAYPOINT_SUPER_TRACK_OFF')
	Marks.Changed('pin')
end

-- For a place's card (Card.lua): whether the pin lies there, and is tracked; and what is done with it.
function ns.PinIsAt(map, x, y)
	local on, px, py = Pin()
	local here = on == map and on ~= nil and math.abs(px - x) < 5 and math.abs(py - y) < 5
	return here, here and Tracked()
end
ns.PinAt, ns.PinTrack, ns.PinClear, ns.PinLink = PinAt, Lead, ClearPin, Link

-- Led to a place by name, and there: the pin has done its work and goes, as is said (and it can be had back). Only one that
-- was set from here, for a place, from some way off; the game's own pins and those set on the bare map stay.
local looked = 0
ns.GlobeOn('frame', function(elapsed)
	looked = looked + (elapsed or 0)
	if looked < 1 then return end
	looked = 0
	local one = ns.Mine().pin
	if type(one) ~= 'table' or not (one.name and one.off) or not Tracked() then return end
	local map, x, y = Pin()
	local name = map and ns.PinName(map, x, y)
	local _, off = ns.Away(map, x, y)
	if not (name and off and off < THERE) or UnitOnTaxi and ns.Ask(UnitOnTaxi, 'player') then return end
	local back = PinBack()
	one.off = false
	NoPin()
	ns.Did(('You have arrived: %s. The map pin is removed.'):format(name), 'the map pin where it was', back)
end)

local function PinClick(_, m)
	if IsModifiedClick and IsModifiedClick('CHATLINK') then
		Link()
	elseif IsControlKeyDown and IsControlKeyDown() then
		ClearPin()
	elseif ns.Card then
		ns.Card({ name = m.name, p = m.p, map = m.map, x = m.x, y = m.y, pin = true })
	end
end

Marks.Source('pin', {
	order = 90,
	every = 10,
	Fill = function(mark)
		local map, x, y = Pin()
		if not map then return end
		local tracked = Tracked()
		mark({ map = map, x = x, y = y, icon = Marks.Icon(tracked and 'pin' or 'pinoff'), size = 26, dy = 10, rank = 90, keep = true,
			name = ns.PinName(map, x, y) or 'Map Pin', what = ns.PinName(map, x, y) and 'Map Pin' or nil, tracked = tracked,
			lines = { tracked and 'You are being led to it.' or nil },
			does = { 'how to get there', ctrl = 'remove it', shift = 'link it in chat' },
			click = PinClick })
	end,
	Press = function(button, x, y, byKey)
		if button == 'LeftButton' and not byKey and IsControlKeyDown and IsControlKeyDown() then return SetPin(x, y) end
		return false
	end,
})
Marks.On('USER_WAYPOINT_UPDATED', function() Marks.Changed('pin') end)
Marks.On('SUPER_TRACKING_CHANGED', function() Marks.Changed('pin') end)

-- Whether the map pin lies at the middle of the picture.
function ns.PinMiddle()
	local m = Marks.At(0, -G.Lift(), NEAR)
	return m and m.source == 'pin' or false
end

-- Set Or Clear The Map Pin, by key or gamepad: at the middle of the picture.
ns.GlobeOn('key', function(what)
	if what ~= 'pin' then return false end
	if ns.PinMiddle() then ClearPin() else SetPin(0, -G.Lift()) end
	return true
end)
