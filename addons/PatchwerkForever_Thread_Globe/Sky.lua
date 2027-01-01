-- Globe (Thread): the sky over the globe, and the ships on its seas.
--
--   night side    with Night Side (on as it comes), the half of the world where it is night by the game's
--                 clock lies in shadow, with a soft band of dusk at its edge; it moves round as the hours
--                 pass, a little north or south by the time of year, and by the game's own dawn and dusk
--                 once those were seen (Weather.lua: ns.SunHour). On the night side the places
--                 that have light of their own are lit: the capitals and the towns in lamplight, lava and
--                 burning places in red, demon fire in green, magic in violet (Lights.lua), and a small
--                 lamp at each flight point and dock. With Quest Lights At Night and QuestieDB, the
--                 lamplight is the quests' instead of the towns': a glow where quests are left for you,
--                 by how many and of what kind (QuestLights.lua); what shines of itself stays lit.
--                 While the world or a continent is in view; it all fades as you zoom in.
--   ships         a small ink ship or zeppelin sails each boat's and zeppelin's way (Show Ships Under Way,
--                 with Show Boats And Zeppelins). The game does not say where its ships are: each is shown
--                 where it might be by the times Routes (Thread) knows, and its tooltip says so.
--   dock board    standing at a dock or a zeppelin tower, a brass plate in the picture's upper right says
--                 where the ship goes, how long the ride is, and when the next one leaves (Dock Board).
--                 Guessed until you have seen one leave: then learned, and the ships sail by it too.
--
-- The night's picture and the lamp's are our own (tools/globe_more.py); the ships are the boat's and
-- zeppelin's marks, in ink.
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
local DARK = pi / 2 - 0.12            -- a place nearer than this to the middle of the night is lit
local TILT = 0.36                     -- the sun's furthest north and south over the year (radians)
local MOVE = 0.01                     -- the night is drawn again once its middle has moved this far
local INK = { 0.30, 0.22, 0.14 }

local function On(key) return ns.Get(key) and true or false end
local function HasTrails() return type(Trails) == 'table' and Trails.Has and Trails:Has() end

---------------------------------------------------------------------------
-- The night side
---------------------------------------------------------------------------
-- The middle of the night: the point of the sphere the sun is furthest from, by the game's clock (the sun
-- over the middle of the Great Sea at noon, going west) and by the day of the year. The clock is the sun's:
-- its dawn and dusk the game's own, where they are known (Weather.lua).
local function NightMiddle()
	local h, m = 12, 0
	if ns.SunHour then
		h = ns.SunHour()
	elseif GetGameTime then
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

-- The night is drawn flat over the globe, not laid on the sphere in pieces (pieces across the globe's edge
-- came and went as it turned, and flickered there). How dark a point is goes only by how far it is from the
-- middle of the night; so the globe as the eye sees it, shaded so, is the same disc turned to face the
-- night's middle, and differs only by how far that middle is tipped away from the eye. tools/globe_more.py
-- draws the disc for 64 tips, 0 (facing the eye) to pi, in a sheet 8 by 8; the two nearest are drawn,
-- blended, the size of the globe as seen, turned by their corners.
local DISC = { frames = 64, grid = 8, file = FX .. 'nightdisc' }
local LIMB = G.EYE / sqrt(G.EYE * G.EYE - 1)
local discs                            -- the two textures
local nightAt                         -- the middle of the night drawn round now
local nightShown = 0
local drawnThis = false               -- (the night was drawn at this drawing)

local function Disc(t, frame, side, c, s, alpha)
	local col, row = frame % DISC.grid, floor(frame / DISC.grid)
	local inset = 0.5 / (128 * DISC.grid)           -- (half a pixel in from the edge of its square)
	t:SetTexCoord(col / DISC.grid + inset, (col + 1) / DISC.grid - inset, row / DISC.grid + inset, (row + 1) / DISC.grid - inset)
	if t.side ~= side then
		t.side = side
		t:SetSize(side, side)
	end
	-- (turned about its middle by its corners: upper left, lower left, upper right, lower right)
	local h = side / 2
	local function Off(i, x, y) t:SetVertexOffset(i, x * c - y * s - x, x * s + y * c - y) end
	Off(1, -h, h); Off(2, -h, -h); Off(3, h, h); Off(4, h, -h)
	t:SetAlpha(alpha)
	if not t:IsShown() then t:Show() end
end

local function HideDiscs()
	if discs then
		discs[1]:Hide()
		discs[2]:Hide()
	end
end

ns.GlobeOn('pictures', function(r)
	nightShown = 0
	if not On('globeNight') then return end
	local alpha = NIGHT * (1 - G.Smooth(NIGHT_GONE[1], NIGHT_GONE[2], r))
	if alpha < 0.02 then return end
	if not nightAt then nightAt = NightMiddle() end
	if not discs then
		local _, _, canvas = G.Frames()
		discs = {}
		for i = 1, 2 do
			local t = canvas:CreateTexture(nil, 'ARTWORK')
			t:SetDrawLayer('ARTWORK', 6)
			if t.SetSnapToPixelGrid then
				t:SetSnapToPixelGrid(false)
				t:SetTexelSnappingBias(0)
			end
			t:SetTexture(DISC.file)
			t:SetPoint('CENTER', canvas, 'CENTER', 0, 0)
			t:Hide()
			discs[i] = t
		end
	end
	-- (where the night's middle is, as the eye sees it: how far tipped away, and which way round)
	local x, y, z = G.SeenPlain(nightAt, 1)
	local k = (G.EYE - z) / G.EYE
	local turn = math.atan2(y * k, x * k)
	local f = acos(max(-1, min(1, z))) / pi * (DISC.frames - 1)
	local i = min(DISC.frames - 2, floor(f))
	local t = f - i
	-- (the two blended so that where both are dark it is as dark as one: the far one shows t of the way,
	-- the near one what makes it up)
	local far = alpha * t
	local near = 1 - (1 - alpha) / (1 - far)
	local side, c, s = 2 * r * LIMB, cos(turn), sin(turn)
	if near > 0.004 then Disc(discs[1], i, side, c, s, near) else discs[1]:Hide() end
	if far > 0.004 then Disc(discs[2], i + 1, side, c, s, far) else discs[2]:Hide() end
	nightShown, drawnThis = alpha, true
end)

-- (not drawn at a drawing, it is put away: turned off, zoomed in, a flat map up)
ns.GlobeOn('paint', function()
	if not drawnThis then HideDiscs() end
	drawnThis = false
end)

-- (turned on, it is drawn where the night is now)
ns.OnSetting(function(key)
	if key == 'globeNight' and On('globeNight') then
		nightAt = nil
		Marks.Changed('lamps')
	end
end)

-- (the night moves on: drawn again once its middle has moved far enough to see)
local since = 0
ns.GlobeOn('frame', function(elapsed)
	since = since + (elapsed or 0)
	if since < 5 or not On('globeNight') then return end
	since = 0
	local p = NightMiddle()
	if not nightAt or acos(max(-1, min(1, G.Dot(p, nightAt)))) > MOVE then
		nightAt = p
		Marks.Changed('lamps')
		G.Changed()
	end
end)

-- The lights on the night side. The places of ns.LIGHTS (Lights.lua: the capitals, the towns, and what
-- shines of itself: lava, demon fire, magic) each have a glow in their kind's colour, as wide as the place
-- and never smaller than a lamp seen from far off; every flight point (of either side) and every dock has
-- a small lamp besides. A light is lit once its place is past the dusk, brighter the deeper into the night
-- it is, and all of them fade with the night as you zoom in.
local LAMP = FX .. 'lamp'
local SPREAD = 1.7                    -- a glow is drawn this many times as wide as its place (it is faint toward its edge)
local GLOW_MOST = 300                 -- the widest a glow is drawn (points)
local LIGHT = {                       -- by kind: its colour, how bright it is, the smallest it is drawn (points)
	city = { tint = { 1, 0.88, 0.60 }, alpha = 1, least = 24 },
	town = { tint = { 1, 0.76, 0.38 }, alpha = 0.85, least = 11 },
	fire = { tint = { 1, 0.38, 0.08 }, alpha = 0.95, least = 14 },
	fel = { tint = { 0.52, 1, 0.20 }, alpha = 0.8, least = 13 },
	arcane = { tint = { 0.66, 0.52, 1 }, alpha = 0.85, least = 13 },
	dream = { tint = { 0.30, 1, 0.60 }, alpha = 0.75, least = 12 },
	lamp = { tint = { 1, 0.78, 0.36 }, alpha = 0.7, size = 9 },
	-- (the quests' lights, QuestLights.lua: an ordinary quest, a group's, PvP, your class's or a profession's)
	-- (clear: its colour For Color Blindness)
	quest = { tint = { 1, 0.82, 0.42 }, clear = { 1, 0.85, 0.20 }, alpha = 1 },
	group = { tint = { 0.36, 0.60, 1 }, clear = { 0.15, 0.42, 1 }, alpha = 1 },
	pvp = { tint = { 1, 0.28, 0.40 }, clear = { 0.80, 0.15, 0.35 }, alpha = 1 },
	own = { tint = { 0.28, 0.95, 0.88 }, clear = { 0.80, 1, 1 }, alpha = 1 },
}
local OF_ITSELF = { fire = true, fel = true, arcane = true, dream = true }     -- (lit whatever the lamplight is)
-- (for the legend, Legend.lua: the kinds' colors, the lamp's picture, and the kinds lit this night)
ns.NightLights = { lamp = LAMP, lit = nil }
function ns.NightLights.Tint(kind)
	local look = LIGHT[kind]
	return look.clear and ns.Get('globeLevelColors') == 'clear' and look.clear or look.tint
end
local LAMPS_EVERY = 300               -- seconds the flight points and docks are good for (they may come late)

local function XY(position)
	if type(position) ~= 'table' then return nil end
	if position.GetXY then return position:GetXY() end
	return position.x, position.y
end

-- (how much of the night shows at this zoom: 1 far out, 0 zoomed in)
local function NightFade(r) return 1 - G.Smooth(NIGHT_GONE[1], NIGHT_GONE[2], r) end

local places                          -- the places lit, made once: { p, kind, yards }
local lamps, lampsAt                  -- the flight points and docks: { p }, and when they were listed
local function Places()
	if places then return places end
	places = {}
	for map, list in pairs(ns.LIGHTS or {}) do
		for _, l in ipairs(list) do
			local p = LIGHT[l[4]] and Marks.Where(map, l[1], l[2])
			if p then places[#places + 1] = { p = p, kind = l[4], yards = l[3] } end
		end
	end
	return places
end
local function Lamps()
	local now = GetTime()
	if lamps and now - lampsAt < LAMPS_EVERY then return lamps end
	lamps, lampsAt = {}, now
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
					if p then lamps[#lamps + 1] = p end
				end
			end
		end
	end
	if HasTrails() then
		for _, c in ipairs(Trails:Crossings()) do
			for _, stop in ipairs(c.stops or {}) do
				local p = Marks.Where(stop.map, stop.x, stop.y)
				if p then lamps[#lamps + 1] = p end
			end
		end
	end
	return lamps
end

Marks.Source('lamps', {
	order = 2,
	plain = true,
	every = LAMPS_EVERY,
	-- (the night is not laid on a flat map, so nothing is lit there)
	Shown = function() return On('globeNight') and not (ns.FlatOn and ns.FlatOn()) end,
	-- (made again as the night fades, zooming in: in ten steps)
	Key = function(r) return floor(NightFade(r) * 10 + 0.5) end,
	Fill = function(mark)
		local fade = floor(NightFade(G.look.r) * 10 + 0.5) / 10
		local lit = {}
		ns.NightLights.lit = lit
		if fade <= 0 then return end
		local middle = nightAt or NightMiddle()
		local cosDark = cos(DARK)
		local function Lit(p, kind, yards, least, bright, count)
			local d = G.Dot(p, middle)
			if d <= cosDark then return end
			local look = LIGHT[kind]
			local deep = min(1, (d - cosDark) / 0.25)
			lit[kind] = true
			mark({ p = p, icon = LAMP, glow = true, tint = ns.NightLights.Tint(kind),
				alpha = look.alpha * (bright or 1) * (0.3 + 0.7 * deep) * fade,
				size = look.size, yards = yards and yards * SPREAD, least = least or look.least, most = GLOW_MOST,
				under = true, light = kind, quests = count })
		end
		-- (by quests where they are known: then the towns' lamplight is theirs, and only what shines of
		-- itself is lit besides)
		local quests = ns.QuestLights and ns.QuestLights()
		for _, l in ipairs(Places()) do
			if not quests or OF_ITSELF[l.kind] then Lit(l.p, l.kind, l.yards) end
		end
		if quests then
			for _, l in ipairs(quests) do Lit(l.p, l.kind, l.yards, l.least, l.bright, l.count) end
		else
			for _, p in ipairs(Lamps()) do Lit(p, 'lamp') end
		end
	end,
})

ns.OnSetting(function(key) if key == 'globeLevelColors' then Marks.Changed('lamps') end end)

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
	-- (those kept before 1.17.0 were reckoned with too long a wait)
	if type(db.departures) ~= 'table' or db.departures.as ~= 2 then db.departures = { as = 2 } end
	return db.departures
end

-- Where a crossing's ship is in its round now: seconds since it last left its first stop, the whole round,
-- the ride there and back, the wait; and whether that is learned (seen) or guessed.
local function Round(c)
	local ride, back = c.rides and c.rides[1], c.rides and c.rides[2]
	if not (ride and type(ride.secs) == 'number' and ride.secs > 0) then return nil end
	local there, home = ride.secs, back and type(back.secs) == 'number' and back.secs or ride.secs
	-- (c.wait is how long one waits for it on the whole: half of its round. At each stop it lies for half of what the rides leave of that)
	local wait = type(c.wait) == 'number' and max(0, c.wait - (there + home) / 2) or 60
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
		for _, c in ipairs(ns.Crossings()) do
			local ride = c.rides and c.rides[1]
			if c.kind ~= 'tram' and ride and type(ride.secs) == 'number' and ride.secs > 0 then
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
						mark({ p = Along(way, f), icon = Marks.Icon(look), tint = INK, alpha = 0.85, size = 15, rank = 3, minor = true,
							name = (look == 'zeppelin' and 'Zeppelin to %s' or 'Boat to %s'):format(to.name or '?'), nofar = true,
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
local BOARD = { 200, 100 }            -- the board at Text Size 100 (2:1, as its picture is drawn)
local BOARD_RIM = { 20, 24, 18 }      -- and the plate's rim there: at each side, at the top and at the foot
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
	board:SetSize(BOARD[1], BOARD[2])
	board:SetPoint('TOPRIGHT', view, 'TOPRIGHT', -8, -8)
	-- (its home is the right side of the board, over the night lights' legend; its old place the upper right
	-- corner. Dragged and put back: Panels.lua)
	ns.GlobePanel(board, 'dock', { side = 'right', rank = 1, name = 'Dock Board',
		corner = function(w, h, vw, vh) return vw - 8 - w / 2, 8 + h / 2 end })
	board:SetFrameLevel(view:GetFrameLevel() + 6)
	ns.GlobeKeepClear(board)
	local back = board:CreateTexture(nil, 'BACKGROUND')
	back:SetAllPoints(board)
	back:SetTexture(FX .. 'plaque')
	board.title = board:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	ns.PanelWords(board.title, 'title', 'paper')
	board.title:SetJustifyH('LEFT')
	board.lines = board:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	ns.PanelWords(board.lines, 'line', 'paper')
	board.lines:SetJustifyH('LEFT')
	return board
end

-- The board as large as its words are (Text Size): its plate, the plate's rim and the room for the words all
-- larger by as much as the text is; and wider or higher still where a title or the lines under it are
-- measured to need it (a long harbour's name).
local function LayBoard(b, title, lines)
	local _, view = G.Frames()
	local s = ns.TextScale()
	local side, top, foot = floor(BOARD_RIM[1] * s + 0.5), floor(BOARD_RIM[2] * s + 0.5), floor(BOARD_RIM[3] * s + 0.5)
	b.title:SetWidth(2000)                 -- (measured whole)
	b.lines:SetWidth(2000)
	b.title:SetText(title)
	b.lines:SetText(lines)
	local most = max(BOARD[1], (view:GetWidth() or 600) - 16)
	local wide = min(most, max(floor(BOARD[1] * s + 0.5), math.ceil(max(ns.TextWide(b.title, title), ns.TextWide(b.lines, lines)) + 2 * side + 2)))
	local room = wide - 2 * side
	b.title:SetWidth(room)
	b.lines:SetWidth(room)
	local head = ns.TextHigh(b.title, title, room)
	local high = max(floor(BOARD[2] * s + 0.5), math.ceil(top + head + 3 + ns.TextHigh(b.lines, lines, room) + foot))
	b.title:ClearAllPoints()
	b.title:SetPoint('TOPLEFT', b, 'TOPLEFT', side, -top)
	b.lines:ClearAllPoints()
	b.lines:SetPoint('TOPLEFT', b, 'TOPLEFT', side, -(top + head + 3))
	b:SetSize(wide, high)
	return wide, high
end

-- When the next boat or zeppelin of a crossing leaves its stop of that number: seconds, and whether that is known
-- (one was seen to leave) and not a guess.
function ns.Sails(c, index)
	if c.kind == 'tram' then return nil end
	local t, cycle, there, _, wait, learned = Round(c)
	local ride = c.rides and c.rides[1]
	if not (t and ride) then return nil end
	return ((index == ride.from and 0 or there + wait) - t) % cycle, learned
end

-- The stop of your side's crossings you are standing at: { c, index, stop, p }.
local function AtDock(me)
	for _, c in ipairs(ns.Crossings()) do
		if c.kind ~= 'tram' then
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
	local t, cycle, there, home = Round(c)
	local ride = c.rides and c.rides[1]
	if not (t and ride) then return end
	local to = c.stops[i == ride.from and ride.to or ride.from]
	local kind = c.kind == 'zeppelin' and 'Zeppelin to %s' or 'Boat to %s'
	local lines = { ('Ride: %s'):format(Minutes(i == ride.from and there or home)) }
	local after, learned = ns.Sails(c, i)
	lines[2] = learned and ('Next leaves in %s'):format(Minutes(after)) or ('Next leaves within %s (guessed)'):format(Minutes(cycle))
	local b = Board()
	local wide, high = LayBoard(b, kind:format(to and to.name or '?'), table.concat(lines, '\n'))
	b:Show()
	ns.GlobePanelsPlace()
	boardShown = { title = b.title:GetText(), lines = lines, learned = learned, wide = wide, high = high }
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
	return { night = nightShown, discs = discs and { discs[1]:IsShown(), discs[2]:IsShown() } or nil, middle = nightAt, board = boardShown, near = near, voyage = voyage }
end
