-- Globe (Thread): the sky over the globe, and the ships on its seas.
--
--   night side    with Night Side (off as it comes), the half of the world where it is night by the game's
--                 clock lies in shadow, with a soft band of dusk at its edge; it moves round as the hours
--                 pass, a little north or south by the time of year. The towns on the night side show a
--                 warm lamp. While the world or a continent is in view; it fades as you zoom in.
--   ships         a small ink ship or zeppelin sails each boat's and zeppelin's way (Show Ships Under Way,
--                 with Show Boats And Zeppelins). The game does not say where its ships are: each is shown
--                 where it might be by the times Routes (Thread) knows, and its tooltip says so.
--   dock board    standing at a dock or a zeppelin tower, a brass plate in the picture's upper right says
--                 where the ship goes, how long the ride is, and when the next one leaves (Dock Board).
--                 Guessed until you have seen one leave: then learned, and the ships sail by it too.
--
-- The night's picture is our own (tools/globe_more.py); the ships are the boat's and zeppelin's marks, in ink.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks
local Trails = ns.Base and ns.Base.Trails

local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi
local acos = math.acos
local FX = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\'
local VIEW = G.VIEW
local NIGHT = 0.55                    -- how much of the night's picture shows at most
local NIGHT_GONE = { VIEW * 2.0, VIEW * 4.0 }     -- zooming in, it fades out between these
local NIGHT_REACH = pi / 2 + 0.26     -- the picture reaches this far from the middle of the night (radians): dusk past the half
local DARK = pi / 2 - 0.12            -- a town nearer than this to the middle of the night has its lamp lit
local TILT = 0.36                     -- the sun's furthest north and south over the year (radians)
local MOVE = 0.01                     -- the night's picture is laid again once its middle has moved this far
local SIDES = { Alliance = 'A', Horde = 'H' }
local INK = { 0.30, 0.22, 0.14 }

local function On(key) return ns.Get(key) and true or false end
local function HasTrails() return type(Trails) == 'table' and Trails.Has and Trails:Has() end

---------------------------------------------------------------------------
-- The night side
---------------------------------------------------------------------------
-- The middle of the night: the point of the sphere the sun is furthest from, by the game's clock (the sun
-- over the middle of the Great Sea at noon, going west) and by the day of the year.
local function NightMiddle()
	local h, m = 12, 0
	if GetGameTime then
		local ok, hh, mm = pcall(GetGameTime)
		if ok and type(hh) == 'number' then h, m = hh, type(mm) == 'number' and mm or 0 end
	end
	local day = 172                   -- (midsummer, where the date cannot be read)
	local dt = rawget(_G, 'C_DateAndTime')
	if type(dt) == 'table' and type(dt.GetCurrentCalendarTime) == 'function' then
		local ok, now = pcall(dt.GetCurrentCalendarTime)
		if ok and type(now) == 'table' and type(now.month) == 'number' then
			day = (now.month - 1) * 30.4 + (now.monthDay or 15)
		end
	end
	local sunLon = -((h + m / 60) - 12) / 24 * 2 * pi
	local sunLat = TILT * sin((day - 80) / 365 * 2 * pi)
	local lat, lon = -sunLat, sunLon + pi
	return { cos(lat) * cos(lon), cos(lat) * sin(lon), sin(lat) }, lat, lon
end

local function Basis(lat, lon)
	local cl, sl, co, so = cos(lat), sin(lat), cos(lon), sin(lon)
	return { cl * co, cl * so, sl, -so, co, 0, -sl * co, -sl * so, cl }
end

local night = { fdid = FX .. 'night', layer = 'night', coords = { 0, 1, 0, 1 } }
local nightAt                         -- the middle of the night the picture is laid round now
local nightShown = 0

local function Lay(p, lat, lon)
	nightAt = p
	local b = Basis(lat, lon)
	local size = 2 * NIGHT_REACH
	night.At = function(fu, fv)
		local e, n = (fu - 0.5) * size, (0.5 - fv) * size
		local d = sqrt(e * e + n * n)
		if d < 1e-9 then return { b[1], b[2], b[3] } end
		local cr, sr = cos(d), sin(d) / d
		return { cr * b[1] + sr * (e * b[4] + n * b[7]), cr * b[2] + sr * (e * b[5] + n * b[8]), cr * b[3] + sr * (e * b[6] + n * b[9]) }
	end
	G.Forget(night)
end

ns.GlobeOn('pictures', function(r)
	nightShown = 0
	if not On('globeNight') then return end
	local alpha = NIGHT * (1 - G.Smooth(NIGHT_GONE[1], NIGHT_GONE[2], r))
	if alpha < 0.02 then return end
	if not night.At then
		Lay(NightMiddle())
	end
	nightShown = alpha
	G.Draw(night, r, alpha, false)
end)

-- (the night moves on: laid again, between two drawings, once it has moved far enough to see)
local since = 0
ns.GlobeOn('frame', function(elapsed)
	since = since + (elapsed or 0)
	if since < 5 or not On('globeNight') then return end
	since = 0
	local p, lat, lon = NightMiddle()
	if not nightAt or acos(max(-1, min(1, G.Dot(p, nightAt)))) > MOVE then
		Lay(p, lat, lon)
		Marks.Changed('lamps')
	end
end)

-- The towns on the night side: a warm lamp at each flight point (of either side) and each dock.
local function XY(position)
	if type(position) ~= 'table' then return nil end
	if position.GetXY then return position:GetXY() end
	return position.x, position.y
end

Marks.Source('lamps', {
	order = 2,
	plain = true,
	every = 300,
	Shown = function() return On('globeNight') end,
	Fill = function(mark)
		local middle = nightAt or NightMiddle()
		local cosDark = cos(DARK)
		local function Lamp(p)
			local d = G.Dot(p, middle)
			if d > cosDark then
				local glow = min(1, (d - cosDark) / 0.25)
				mark({ p = p, icon = Marks.Icon('dot'), tint = { 1, 0.78, 0.36 }, alpha = 0.35 + 0.55 * glow, size = 6,
					under = true, upto = VIEW * 2.5 })
			end
		end
		local taxi = rawget(_G, 'C_TaxiMap')
		local Guides = ns.Base and ns.Base.Guides
		if type(taxi) == 'table' and taxi.GetTaxiNodesForMap and Guides and Guides.WorldOf then
			for map in pairs(G.continents) do
				local uiMap = G.UiMap(map)
				local ok, nodes = pcall(taxi.GetTaxiNodesForMap, uiMap or 0)
				for _, node in ipairs(uiMap and ok and type(nodes) == 'table' and nodes or {}) do
					local x, y = XY(node.position)
					if x then
						local m, wx, wy = Guides.WorldOf(uiMap, x, y)
						local p = m and Marks.Where(m, wx, wy)
						if p then Lamp(p) end
					end
				end
			end
		end
		if HasTrails() then
			for _, c in ipairs(Trails:Crossings()) do
				for _, stop in ipairs(c.stops or {}) do
					local p = Marks.Where(stop.map, stop.x, stop.y)
					if p then Lamp(p) end
				end
			end
		end
	end,
})

---------------------------------------------------------------------------
-- Ships under way
---------------------------------------------------------------------------
-- A way over the sea as points on the sphere, with how far along it each lies (radians).
local function Way(ride)
	local ps, along = {}, { 0 }
	for _, leg in ipairs(ride.legs or {}) do
		for _, pt in ipairs(leg.points or {}) do
			local w = Marks.Where(leg.map, pt[1], pt[2])
			if w then
				if #ps > 0 then along[#ps + 1] = along[#ps] + acos(max(-1, min(1, G.Dot(ps[#ps], w)))) end
				ps[#ps + 1] = w
			end
		end
	end
	if #ps < 2 then return nil end
	return { ps = ps, along = along, whole = along[#ps] }
end

-- The point a fraction f of the way along it.
local function Along(way, f)
	local goal = max(0, min(1, f)) * way.whole
	for i = 2, #way.ps do
		if way.along[i] >= goal then
			local span = way.along[i] - way.along[i - 1]
			local t = span > 0 and (goal - way.along[i - 1]) / span or 0
			local p, q = way.ps[i - 1], way.ps[i]
			local x, y, z = p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t, p[3] + (q[3] - p[3]) * t
			local l = sqrt(x * x + y * y + z * z)
			return { x / l, y / l, z / l }
		end
	end
	return way.ps[#way.ps]
end

local ways = {}                       -- by crossing: its way (made once)
local function Now()
	if GetServerTime then
		local ok, t = pcall(GetServerTime)
		if ok and type(t) == 'number' then return t end
	end
	return GetTime()
end

local function CrossingKey(c) return tostring(c.id) .. ':' .. tostring(c.kind) end

-- When each crossing's ships leave, as seen: by crossing, the time one left its first stop (server time).
local function Departures()
	local db = ns.Kept()
	if type(db.departures) ~= 'table' then db.departures = {} end
	return db.departures
end

-- Where a crossing's ship is in its round now: seconds since it last left its first stop, the whole round,
-- the ride there and back, the wait; and whether that is learned (seen) or guessed.
local function Round(c)
	local ride, back = c.rides and c.rides[1], c.rides and c.rides[2]
	if not (ride and type(ride.secs) == 'number' and ride.secs > 0) then return nil end
	local wait = type(c.wait) == 'number' and c.wait or 120
	local there, home = ride.secs, back and type(back.secs) == 'number' and back.secs or ride.secs
	local cycle = there + wait + home + wait
	local seen = Departures()[CrossingKey(c)]
	local now = Now()
	if type(seen) == 'number' then return (now - seen) % cycle, cycle, there, home, wait, true end
	return now % cycle, cycle, there, home, wait, false
end

Marks.Source('ships', {
	order = 21,
	plain = true,
	every = 1,
	Shown = function() return On('globeShips') and On('globeCrossings') and HasTrails() end,
	Fill = function(mark)
		local side = SIDES[UnitFactionGroup and UnitFactionGroup('player') or '']
		for _, c in ipairs(Trails:Crossings()) do
			local ride = c.rides and c.rides[1]
			local mine = not side or type(c.sides) ~= 'string' or c.sides:find(side, 1, true)
			if mine and c.kind ~= 'tram' and ride and type(ride.secs) == 'number' and ride.secs > 0 then
				local key = CrossingKey(c)
				if ways[key] == nil then ways[key] = Way(ride) or false end
				local way = ways[key]
				local t, _, there, home, wait, learned = Round(c)
				if way and t then
					local f, to
					if t < there then
						f, to = t / there, c.stops[ride.to]
					elseif t >= there + wait and t < there + wait + home then
						f, to = 1 - (t - there - wait) / home, c.stops[ride.from]
					end
					if f and to then
						local look = c.kind == 'zeppelin' and 'zeppelin' or 'boat'
						mark({ p = Along(way, f), icon = Marks.Icon(look), tint = INK, alpha = 0.85, size = 15, rank = 3,
							name = (look == 'zeppelin' and 'Zeppelin to %s' or 'Boat to %s'):format(to.name or '?'),
							lines = { learned and 'Where it should be now, by when one was seen to leave.'
								or 'Where it might be now: the game does not say where its ships are.' } })
					end
				end
			end
		end
	end,
})
if type(Trails) == 'table' and Trails.OnChange then
	Trails:OnChange(function() ways = {} end)
end

---------------------------------------------------------------------------
-- The dock board
---------------------------------------------------------------------------
local AT_DOCK = 60                    -- yards from a stop that count as standing at it
local LEFT = 150                      -- a ship has left with you once you are this far off and on its way
local ON_WAY = 140                    -- (this near its way, yards)
local board, boardShown
local near                            -- the stop you stood at last: { c, index, p, leftAt (server time) }
local voyage                          -- a boat or zeppelin you are on: { c, from, to (stops' indexes), leftAt, lost }

local function Yards(a, b) return acos(max(-1, min(1, G.Dot(a, b)))) * G.RW end

local function Minutes(secs)
	if secs < 60 then return 'under a minute' end
	local m = floor(secs / 60 + 0.5)
	return m == 1 and 'about 1 min' or ('about %d min'):format(m)
end

local function Board()
	if board then return board end
	local _, view = G.Frames()
	board = CreateFrame('Frame', nil, view)
	board:SetSize(200, 100)                -- (2:1, as its picture is drawn)
	board:SetPoint('TOPRIGHT', view, 'TOPRIGHT', -8, -8)
	board:SetFrameLevel(view:GetFrameLevel() + 6)
	local back = board:CreateTexture(nil, 'BACKGROUND')
	back:SetAllPoints(board)
	back:SetTexture(FX .. 'plaque')
	board.title = board:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	ns.GlobeText(board.title, 'Fonts\\MORPHEUS.TTF', 14, 'plain', 13)
	board.title:SetTextColor(0.20, 0.12, 0.04)
	board.title:SetPoint('TOPLEFT', board, 'TOPLEFT', 20, -24)
	board.title:SetPoint('RIGHT', board, 'RIGHT', -20, 0)
	board.title:SetJustifyH('LEFT')
	board.lines = board:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	ns.GlobeText(board.lines, 'Fonts\\FRIZQT__.TTF', 10, 'plain')
	board.lines:SetTextColor(0.16, 0.10, 0.04)
	board.lines:SetPoint('TOPLEFT', board.title, 'BOTTOMLEFT', 0, -3)
	board.lines:SetPoint('RIGHT', board, 'RIGHT', -20, 0)
	board.lines:SetJustifyH('LEFT')
	return board
end

-- The stop of your side's crossings you are standing at: { c, index, stop, p }.
local function AtDock(me)
	local side = SIDES[UnitFactionGroup and UnitFactionGroup('player') or '']
	for _, c in ipairs(Trails:Crossings()) do
		local mine = not side or type(c.sides) ~= 'string' or c.sides:find(side, 1, true)
		if mine and c.kind ~= 'tram' then
			for i, stop in ipairs(c.stops or {}) do
				local p = Marks.Where(stop.map, stop.x, stop.y)
				if p and Yards(p, me) < AT_DOCK then return { c = c, index = i, stop = stop, p = p } end
			end
		end
	end
end

local function Distance(way, me)
	local least = math.huge
	for _, p in ipairs(way.ps) do least = min(least, Yards(p, me)) end
	return least
end

local boardTick = 0
ns.GlobeOn('frame', function(elapsed)
	boardTick = boardTick + (elapsed or 0)
	if boardTick < 1 then return end
	boardTick = 0
	local _, me = G.MyPlace()
	local at = me and HasTrails() and AtDock(me) or nil
	-- (seeing a ship leave: you were at its stop, and now are well off it and on its way)
	-- (a voyage ends at the far stop, or once you are well off its way for a while)
	if voyage and me then
		local stop, home = voyage.c.stops[voyage.to], voyage.c.stops[voyage.from]
		local there = stop and Marks.Where(stop.map, stop.x, stop.y)
		local back = home and Marks.Where(home.map, home.x, home.y)
		local key = CrossingKey(voyage.c)
		local flying = UnitOnTaxi and select(2, pcall(UnitOnTaxi, 'player')) == true
		-- (arrived; or back where it was taken, so not on it after all; or on a flight instead)
		if (there and Yards(there, me) < AT_DOCK * 2) or (back and Yards(back, me) < AT_DOCK) or flying then
			voyage = nil
		elseif ways[key] and Distance(ways[key], me) > ON_WAY * 3 then
			voyage.lost = (voyage.lost or 0) + 1
			if voyage.lost > 15 then voyage = nil end
		elseif voyage then
			voyage.lost = 0
		end
	end
	if at and not voyage then
		near = { c = at.c, index = at.index, p = at.p }
	elseif near and me then
		local away = Yards(near.p, me)
		if away > AT_DOCK and not near.leftAt then near.leftAt = Now() end
		local key = CrossingKey(near.c)
		if ways[key] == nil then ways[key] = near.c.rides and near.c.rides[1] and Way(near.c.rides[1]) or false end
		if near.leftAt and away > LEFT and ways[key] and Distance(ways[key], me) < ON_WAY then
			local t, _, there, _, wait = Round(near.c)
			if t then
				-- (kept as when one left the first stop: leaving the second is a ride and a wait later)
				Departures()[key] = near.index == 1 and near.leftAt or near.leftAt - there - wait
			end
			local ride = near.c.rides[1]
			voyage = { c = near.c, from = near.index, to = near.index == ride.from and ride.to or ride.from, leftAt = near.leftAt }
			near = nil
			Marks.Changed('ships')
		elseif near.leftAt and Now() - near.leftAt > 60 then
			near = nil
		end
	end
	if not (at and On('globeDock')) then
		if board then board:Hide() end
		boardShown = nil
		return
	end
	local c, i = at.c, at.index
	local t, cycle, there, home, wait, learned = Round(c)
	local ride = c.rides and c.rides[1]
	if not (t and ride) then return end
	local to = c.stops[i == ride.from and ride.to or ride.from]
	local kind = c.kind == 'zeppelin' and 'Zeppelin to %s' or 'Boat to %s'
	local lines = { ('Ride: %s'):format(Minutes(i == ride.from and there or home)) }
	local leaves = i == ride.from and 0 or there + wait
	local after = (leaves - t) % cycle
	lines[2] = learned and ('Next leaves in %s'):format(Minutes(after)) or ('Next leaves within %s (guessed)'):format(Minutes(cycle))
	local b = Board()
	b.title:SetText(kind:format(to and to.name or '?'))
	b.lines:SetText(table.concat(lines, '\n'))
	b:Show()
	boardShown = { title = b.title:GetText(), lines = lines, learned = learned }
end)

-- The boat or zeppelin you are on: its kind, where it is going (a stop), the way ahead of you (directions on the
-- sphere, from the nearest point of its way to its end), and about how many seconds are left. Nil when on none.
function ns.Voyage()
	if not voyage then return nil end
	local _, me = G.MyPlace()
	local key = CrossingKey(voyage.c)
	if ways[key] == nil then ways[key] = Way(voyage.c.rides[1]) or false end
	local way = ways[key]
	if not (me and way) then return nil end
	local ride = voyage.c.rides[1]
	local forward = voyage.from == ride.from
	local ps = way.ps
	local nearest, least = 1, math.huge
	for i, p in ipairs(ps) do
		local d = Yards(p, me)
		if d < least then nearest, least = i, d end
	end
	local ahead = { me }
	if forward then
		for i = nearest + 1, #ps do ahead[#ahead + 1] = ps[i] end
	else
		for i = nearest - 1, 1, -1 do ahead[#ahead + 1] = ps[i] end
	end
	local _, _, there, home = Round(voyage.c)
	local secs = forward and there or home or 120
	return { kind = voyage.c.kind, to = voyage.c.stops[voyage.to], ahead = ahead,
		left = math.max(0, (secs or 120) - (Now() - voyage.leftAt)) }
end

-- For the checks outside the game.
function ns.SkyState()
	return { night = nightShown, middle = nightAt, board = boardShown, near = near, voyage = voyage }
end
