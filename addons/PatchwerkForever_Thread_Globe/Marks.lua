-- Globe (Thread): marks and lines on the globe.
--
-- Everything shown on the globe besides the map itself is a mark (an icon at a place, with a name and
-- what a click on it does) or a line (a trail from place to place, bent round the ball). They come from
-- sources: each is a function that lists its marks and lines when asked, and is asked again when it
-- says its list is stale (ns.Marks.Changed) or after a while (every).
--
--     ns.Marks.Source('flights', {
--         order = 20,                       -- sources are drawn in this order, the later over the earlier
--         every = 30,                       -- seconds its list is good for (none: until Changed)
--         Key = function(r) return 'x' end, -- (optional) its list is also made again when this changes
--         Shown = function() return ns.Get('globeFlights') end,
--         Fill = function(mark, line)
--             mark({ map =, x =, y =,       -- a place in the world (or p = a direction on the sphere)
--                 icon = / atlas =, coords = { l, r, t, b }, tint = { r, g, b }, size = 16, text = '3',
--                 name = 'Ratchet', what = 'Flight Point',      -- (its tooltip, with how far it is: Tip.lua)
--                 lines = { 'Not discovered yet' } or a function giving them,
--                 does = { 'open its map', ctrl = 'remove it' } or a function giving that: what a click does,
--                 nofar = true,             -- (optional) how far it is from you is not said
--                 rank = 30,                -- where marks crowd, the higher rank is kept
--                 minor = true,             -- (optional) small fry (a herb, a lift): crowded out without a count, and names may lie on it
--                 quiet = true,             -- (optional) crowded out without a count too, but names keep off it
--                 keep = true,              -- never left out for crowding
--                 free = true,              -- the same, and it leaves out no other (one of your group among a dungeon's marks)
--                 from =, upto =,           -- shown between these zooms (the globe's radius, points)
--                 yards = 120,              -- (in place of size) as wide as this many yards of the world, twice over
--                 outlined = true,          -- (optional) its text white with an outline, whatever its tint
--                 letters = 13,             -- (optional) the size of its text (11); solid = true: as plain as can be, however faint the mark; drop: written so far below it
--                 under = true,             -- drawn under the other marks, and not pointed at
--                 glow = true,              -- a light: added to what is under it (not laid over it), under the
--                                           -- other marks, not pointed at, smaller toward the globe's edge
--                 least = 12, most = 400,   -- (with yards) the smallest and the largest it is drawn, points
--                 dy = 10,                  -- drawn this many points above its place (a pin's point is at its foot)
--                 relight = true,           -- the globe is drawn again when the pointer comes to it or leaves it
--                 click = function(button, mark) end })
--                 words = 'Library',        -- (on a flat map) written under it: Plaques.lua (bare = true: at its place)
--             line({ at = { p, p, ... },    -- directions on the sphere (ns.Marks.Where(map, x, y))
--                 colour = { r, g, b, a }, width = 5, dashed = true, arc = true, from =, upto =,
--                 step = 3,                 -- (its points nearer than this on the screen are passed over)
--                 dash = 9, gap = 6,        -- (a dashed line's own dashes and gaps, points)
--                 march = 20 })             -- (its dashes move along it this many points a second, toward its end)
--         end,
--         plain = true,                     -- (optional) its marks and lines come in at once, not inked in
--         Press = function(button, x, y, byKey) end,   -- a click on the picture no mark took: true when dealt with
--     })
--
-- Marks are pictures on the globe's own canvas, not buttons: the picture under them still turns and
-- zooms. The one under the pointer (or, with keys or a gamepad, at the middle of the picture) shows its
-- tooltip and takes the click.
local ADDON, ns = ...
if not (ns.linked and ns.G) then return end
local G = ns.G

local sin, cos, sqrt, floor, ceil, min, max, abs = math.sin, math.cos, math.sqrt, math.floor, math.ceil, math.min, math.max, math.abs
local acos, pi = math.acos, math.pi

local SEEN, EYE, VIEW, half = G.SEEN, G.EYE, G.VIEW, G.half
local LINE = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\line'      -- (across it: dark edges, a pale middle)
local MEDIA = 'Interface\\AddOns\\' .. ADDON .. '\\Media\\mark_'  -- our own pictures (tools/globe_marks.py)
local DOT = MEDIA .. 'dot'                                        -- a mark with no picture of its own
local FRONT = EYE / (EYE - 1)         -- how much larger the point nearest the eye is seen
local CELL = 36                       -- marks are looked for in squares this large (points) when they crowd
local TOUCH = 0.90                    -- two marks crowd when nearer than this much of half their sizes together: one is kept
local LEAST = 18                      -- and always when nearer than this (points)
local FAN, FAN_MOST, FAN_WAIT = 34, 12, 0.12      -- pointed at, those under it open round it this far out (points), at most so many, after so long (seconds)
local BESIDE = 26                     -- a mark lying under your own arrow stands this far beside it
local STEP = 3                        -- a line's points nearer than this on the screen (points) are passed over
local BEND = 0.02                     -- a line's stretch longer than this (radians) is bent round the globe
local BEND_ARC, ARC_MOST = 0.003, 256 -- an arc finer, so it stays a smooth curve close in (and in this many points at most)
local BOW, BOW_MOST = 0.18, 0.05      -- an arc bows out this much of its length to one side (radians at most)
local DASH, GAP = 9, 6                -- a dashed line's dashes and gaps (points)
local MOST_LINES, MOST_MARKS, MOST_GLOWS = 2500, 400, 400
local LIMB = EYE / sqrt(EYE * EYE - 1)                            -- how far out the globe's edge is seen (of its radius)
local LEAST_HIT = 13                  -- with the mouse, a mark is pointed at from this near at least, however small it is drawn (the nearest of several)
local NEAR = 14                       -- with keys, the mark this near the middle of the picture is the one meant
local INK, INK_LINE = 0.35, 0.5       -- seconds a new mark takes to be inked in, and a new line to be drawn along its length
local SHADE = 0.32                    -- how dark a floating mark's shadow on the land is
local BLOT = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\blot'

local Marks = {}
ns.Marks = Marks

-- One of our own pictures: badge, pin, pinoff, boat, zeppelin, tram, lift, flight, flightoff, bang, ask,
-- person, grave, place, ring, dot.
function Marks.Icon(name) return MEDIA .. name end

local sources, order = {}, {}
local placed = {}                     -- the marks shown at the last drawing
local widgets, lineTex = {}, {}       -- the pictures marks and lines are drawn with
local marksUsed, linesUsed = 0, 0
local glows, glowsUsed = {}, 0        -- and the lights (marks that glow): pictures of their own, Shine
local counts = {}                     -- lines drawn for each source at the last drawing
local hot                             -- the mark under the pointer
local tipUp = false
local fan                             -- the stack opened: { key =, x =, y =, reach = }
local aimed                           -- the mark the globe was last turned to by Next Mark (its StepKey)
local trail = {}                      -- the marks before that one, the last at the end: { key, p, way (it was left by) }
local pickedKey, crossMoved           -- on a flat map, by keys: the mark stepped to, and the cross put on it
-- Marks and lines that come in while the globe is open are inked in: a mark grows out of a blot of ink, a
-- line is drawn along its length. Not those there when it opens, nor a source's first list after that.
local born = {}                       -- by a mark's or a line's key: when it first came (0: it was there already)
local inking = false                  -- something was being inked in at the last drawing
local function MarkKey(source, m)
	local p = m.p
	if m.on then return ('%s:%s:%s:%d:%d'):format(source, tostring(m.name or m.text or ''), tostring(m.on), math.floor(p[1] * 1e4), math.floor(p[2] * 1e4)) end
	return ('%s:%s:%d:%d:%d'):format(source, tostring(m.name or m.text or ''), math.floor(p[1] * 2e4), math.floor(p[2] * 2e4), math.floor(p[3] * 2e4))
end
-- (each mark's own is kept with it: Refresh; those of a flat map have none)
local function StepKey(m) return m.key or MarkKey(m.source, m) end
local function Opened(m) return fan and fan.key == StepKey(m) end

function Marks.Source(name, spec)
	spec.name, spec.order, spec.stale = name, spec.order or 50, true
	sources[name] = spec
	order[#order + 1] = spec
	table.sort(order, function(a, b) return a.order < b.order end)
end

-- A game event (one this game client may not have: then nothing is watched).
local watcher, watched = nil, {}
function Marks.On(event, fn)
	if not watcher then
		watcher = CreateFrame('Frame')
		watcher:SetScript('OnEvent', function(_, name, ...)
			for _, one in ipairs(watched[name] or {}) do ns.Try(name, one, ...) end
		end)
	end
	if not watched[event] then
		if not pcall(watcher.RegisterEvent, watcher, event) then return false end
		watched[event] = {}
	end
	watched[event][#watched[event] + 1] = fn
	return true
end

function Marks.Changed(name)
	local s = sources[name]
	if s then s.stale = true end
	G.Changed()
end

-- Every list is made again (the map under the marks is another: a flat map came up, or went).
function Marks.AllChanged()
	for _, s in ipairs(order) do s.stale = true end
	pickedKey = nil
	G.Changed()
end

-- The zoom the marks are shown for: the globe's radius (points), or what a flat map counts as.
function Marks.Zoom() return ns.FlatOn and ns.FlatOn() or G.look.r end

-- A place in the world (a continent's map number, world x, y) as a direction on the sphere; nil for a
-- continent the globe does not have.
function Marks.Where(map, x, y)
	local c = map and G.continents[map]
	if not (c and x and y) then return nil end
	return G.WorldOnGlobe(c, x, y)
end

local function Dot(p, q) return p[1] * q[1] + p[2] * q[2] + p[3] * q[3] end

-- The other way round: the continent a direction on the sphere is over (its map number), and the
-- world x, y there; nil over the open sea far from any.
function Marks.Place(p)
	local best, bx, by
	for map, c in pairs(G.continents) do
		if Dot(p, c.basis) > 0 then
			local gx, gy = G.FromGlobe(c, p)
			if gx >= 0 and gx <= 64 and gy >= 0 and gy <= 64 then
				local d = Dot(p, c.basis)
				if not best or d > best.d then best, bx, by = { map = map, d = d }, gx, gy end
			end
		end
	end
	if not best then return nil end
	return best.map, G.EDGE - by * G.TILE, G.EDGE - bx * G.TILE
end

-- The game's own maps at a direction on the sphere (the middle of the picture when none is given):
-- the zone's map there (nil where the game has none of its own there), the continent's map, the
-- continent (its map number), and the world x, y. Nothing over the open sea far from any continent.
local midAt, mid = {}, {}
local function ZoneMapAt(p)
	local map, wx, wy = Marks.Place(p)
	local continent = map and G.UiMap(map)
	if not continent then return nil end
	local zone
	if C_Map.GetMapPosFromWorldPos and C_Map.GetMapInfoAtPosition then
		local ok, found, pos = pcall(C_Map.GetMapPosFromWorldPos, map, CreateVector2D(wx, wy), continent)
		if ok and found and type(pos) == 'table' then
			local x, y = pos.x, pos.y
			if pos.GetXY then x, y = pos:GetXY() end
			local oki, info = pcall(C_Map.GetMapInfoAtPosition, found, x, y)
			zone = oki and type(info) == 'table' and info.mapID
			if type(zone) ~= 'number' or zone == found then zone = nil end
		end
	end
	return zone, continent, map, wx, wy
end
Marks.ZoneMapAt = ZoneMapAt            -- (the zone at a place, whatever flat map is up: the quest journal's overview)
function Marks.ZoneMap(p)
	local flat = ns.FlatMap and ns.FlatMap()
	if flat then
		-- (a flat map is up: it is the zone's map, everywhere on it)
		p = p or G.Under(0, 0)
		local map, wx, wy
		if p then map, wx, wy = Marks.Place(p) end
		return flat, map and G.UiMap(map) or nil, map, wx, wy
	end
	if p then return ZoneMapAt(p) end
	local look, lift = G.look, G.Lift()
	if midAt[1] ~= look.lat or midAt[2] ~= look.lon or midAt[3] ~= look.r or midAt[4] ~= lift then
		midAt[1], midAt[2], midAt[3], midAt[4] = look.lat, look.lon, look.r, lift
		p = G.Under(0, -lift)
		if p then
			mid[1], mid[2], mid[3], mid[4], mid[5] = ZoneMapAt(p)
		else
			mid[1], mid[2], mid[3], mid[4], mid[5] = nil, nil, nil, nil, nil
		end
	end
	return mid[1], mid[2], mid[3], mid[4], mid[5]
end

-- How many points a yard of the world is, at the middle of the picture, at radius r.
function Marks.PointsAYard(r) return r * FRONT / G.RW end

-- A line's points, with those of each long stretch put in so that it follows the ball. An arc bows
-- out to one side between its first point and its last, as a flight is drawn on a map.
local function Bent(at, arc)
	local out = { { at[1][1], at[1][2], at[1][3] } }
	local whole = 0
	for i = 2, #at do whole = whole + acos(max(-1, min(1, Dot(at[i - 1], at[i])))) end
	local bow, nx, ny, nz = 0, 0, 0, 0
	if arc and whole > 0 then
		local a, z = at[1], at[#at]
		nx, ny, nz = a[2] * z[3] - a[3] * z[2], a[3] * z[1] - a[1] * z[3], a[1] * z[2] - a[2] * z[1]
		local n = sqrt(nx * nx + ny * ny + nz * nz)
		if n > 1e-9 then
			nx, ny, nz, bow = nx / n, ny / n, nz / n, min(BOW_MOST, whole * BOW)
		end
	end
	local gone = 0
	for i = 2, #at do
		local p, q = at[i - 1], at[i]
		local angle = acos(max(-1, min(1, Dot(p, q))))
		local n = arc and max(1, min(ARC_MOST, ceil(angle / BEND_ARC))) or max(1, min(64, ceil(angle / BEND)))
		local s = sin(angle)
		for k = 1, n do
			local t = k / n
			local x, y, z
			if s < 1e-6 then
				x, y, z = q[1], q[2], q[3]
			else
				local a, b = sin((1 - t) * angle) / s, sin(t * angle) / s
				x, y, z = a * p[1] + b * q[1], a * p[2] + b * q[2], a * p[3] + b * q[3]
			end
			if bow > 0 then
				local side = bow * sin(pi * (gone + angle * t) / whole)
				x, y, z = x + nx * side, y + ny * side, z + nz * side
				local l = sqrt(x * x + y * y + z * z)
				x, y, z = x / l, y / l, z / l
			end
			out[#out + 1] = { x, y, z }
		end
		gone = gone + angle
	end
	return out
end

local function Refresh(s)
	s.stale, s.at = false, GetTime()
	s.key = s.Key and ns.Try('the globe', s.Key, G.look.r) or nil
	local marks, lines = {}, {}
	local function mark(m)
		if not (m.on or m.p) then
			m.p = Marks.Where(m.map, m.x, m.y)
			-- (a place in a dungeon or on a battleground, whose map is up: as one on that map itself)
			if not m.p and ns.FlatFrom then m.on, m.u, m.v = ns.FlatFrom(m.map, m.x, m.y) end
		end
		if m.on then
			-- (a place on one of the game's flat maps itself, on = the map and u, v across and down it: shown
			-- only while that map is up, Flat.lua. A battleground's marks: it is no part of the globe's world. In a
			-- dungeon on is 'inside:' and its number, and u, v are yards north and west, as the game counts there.)
			m.p = { m.u, m.v, m.on }
		end
		if m.p then
			m.source = s.name
			if m.glow then m.under = true end
			marks[#marks + 1] = m
		end
	end
	-- (l.at: directions on the sphere; or with l.land, that land's own places, { x, y } each)
	local function line(l)
		if type(l.at) == 'table' and #l.at >= 2 then
			if l.land and G.continents[l.land] then
				for i, at in ipairs(l.at) do l.at[i] = Marks.Where(l.land, at[1], at[2]) end
			elseif l.land then
				for i, at in ipairs(l.at) do
					local on, u, v = ns.FlatFrom(l.land, at[1], at[2])
					if not on then return end
					l.on, l.at[i] = on, { u, v, 0 }
				end
			end
			l.ps = l.on and l.at or Bent(l.at, l.arc)
			lines[#lines + 1] = l
		end
	end
	ns.Try('the globe', s.Fill, mark, line)
	s.marks, s.lines = marks, lines
	-- (what is new since the source's first list is inked in)
	local now = s.plain and 0 or (s.filled and not ns.Still()) and GetTime() or 0
	for _, m in ipairs(marks) do
		m.key = MarkKey(s.name, m)
		if not m.on and not born[m.key] then born[m.key] = now end
	end
	for _, l in ipairs(lines) do
		local first = l.ps[1]
		l.key = l.on and s.name or ('%s:%d:%d:%d'):format(s.name, #l.ps, math.floor(first[1] * 2e4), math.floor(first[2] * 2e4))
		if not l.on and not born[l.key] then born[l.key] = now end
	end
	s.filled = true
end

-- The mark under the pointer now (or at the middle of the picture, by keys).
function Marks.Hot() return hot end
-- The marks shown at the last drawing (a list to read, not to change; each: source, sx, sy, shown: how large).
function Marks.Shown() return placed end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------
local xMost, yLow, yHigh = half, -half, half

-- Whether a stretch is all to one side of the picture.
local function Aside(x1, y1, x2, y2)
	return (x1 < -xMost and x2 < -xMost) or (x1 > xMost and x2 > xMost) or (y1 < yLow and y2 < yLow) or (y1 > yHigh and y2 > yHigh)
end
local function Quad(x1, y1, x2, y2, l)
	if linesUsed >= MOST_LINES then return end
	local dx, dy = x2 - x1, y2 - y1
	local length = sqrt(dx * dx + dy * dy)
	if length < 0.01 then return end
	if Aside(x1, y1, x2, y2) then return end
	linesUsed = linesUsed + 1
	local t = lineTex[linesUsed]
	local _, _, canvas = G.Frames()
	if not t then
		t = canvas:CreateTexture(nil, 'ARTWORK')
		if t.SetSnapToPixelGrid then
			t:SetSnapToPixelGrid(false)
			t:SetTexelSnappingBias(0)
		end
		t:SetPoint('TOPLEFT', canvas, 'TOPLEFT', 0, 0)
		t:SetSize(VIEW, VIEW)
		t:SetTexture(LINE)
		t:SetDrawLayer('ARTWORK', 7)
		lineTex[linesUsed] = t
	end
	dx, dy = dx / length, dy / length
	local w = (l.width or 4) / 2
	local nx, ny = -dy * w, dx * w
	t:SetVertexOffset(1, x1 + nx + half, y1 + ny - half)
	t:SetVertexOffset(2, x1 - nx + half, y1 - ny + half)
	t:SetVertexOffset(3, x2 + nx - half, y2 + ny - half)
	t:SetVertexOffset(4, x2 - nx - half, y2 - ny + half)
	local c = l.colour
	t:SetVertexColor(c and c[1] or 1, c and c[2] or 1, c and c[3] or 1, c and c[4] or 1)
	t.x1, t.y1, t.x2, t.y2, t.source = x1, y1, x2, y2, l.source
	t:Show()
	counts[l.source] = (counts[l.source] or 0) + 1
end

local function Stroke(l, x1, y1, x2, y2)
	if not l.dashed then return Quad(x1, y1, x2, y2, l) end
	local dx, dy = x2 - x1, y2 - y1
	local length = sqrt(dx * dx + dy * dy)
	local dash = l.dash or DASH
	local t, turn = 0, dash + (l.gap or GAP)
	-- (one that is not in the picture is not gone along dash by dash: over a city a ship's way is thousands of them)
	if Aside(x1, y1, x2, y2) then
		l.phase = l.phase + length
		return
	end
	while t < length do
		local at = l.phase % turn
		local on = at < dash
		local e = min(length, t + (on and dash - at or turn - at))
		if on then Quad(x1 + dx * t / length, y1 + dy * t / length, x1 + dx * e / length, y1 + dy * e / length, l) end
		l.phase, t = l.phase + (e - t), e
	end
end

local function PaintLine(l, r, b, now)
	-- (marching: the dashes begin a little further back each moment, so they move along toward its end)
	l.phase = l.march and not ns.Still() and (-(now * l.march)) % ((l.dash or DASH) + (l.gap or GAP)) or 0
	local px, py
	local ps = l.ps
	local n = #ps
	local step = l.step or STEP
	-- (a new line is drawn along its length)
	local since = l.key and born[l.key] or 0
	if since > 0 and now - since < INK_LINE then
		local t = (now - since) / INK_LINE
		n = math.max(2, math.floor(n * t * (2 - t)))
		inking = true
	end
	for i = 1, n do
		local p = ps[i]
		local z = p[1] * b[1] + p[2] * b[2] + p[3] * b[3]
		if z <= SEEN + 0.01 then
			px = nil                                -- (behind the globe's edge: the line breaks off)
		else
			local x, y = G.Seen(p, r)                 -- (on the land, raised as it is there)
			if not px then
				px, py = x, y
			elseif i == n or abs(x - px) + abs(y - py) >= step then
				Stroke(l, px, py, x, y)
				px, py = x, y
			end
		end
	end
end

-- A line on a flat map: its points laid by the map (Flat.lua), a stretch broken off where one of them
-- is not on the map's continent.
local function OnFlat(at) return ns.FlatPoints(at[1], at[2], true) end          -- (one of a dungeon's or a battleground's own)
local function PaintFlat(l, own)
	l.phase = 0
	local px, py
	local ps = l.ps
	local n = #ps
	-- (one of the world's: where it lies on the map is worked out once, and one that is all to one side of the picture is
	-- not gone along at all. Over a city that is nearly every ship's and flight's way there is)
	local laid
	if not own then
		laid = l.laid
		if not laid or laid.map ~= ns.FlatNow().map then
			laid = ns.FlatLine(ps, ns.FlatNow().map)
			l.laid = laid
		end
		if laid.north < laid.south then return end
		local x0, y0 = ns.FlatYards(laid.north, laid.west)
		local x1, y1 = ns.FlatYards(laid.south, laid.east)
		if x1 < -xMost or x0 > xMost or y0 < yLow or y1 > yHigh then return end
	end
	for i = 1, n do
		local x, y
		if own then
			x, y = own(ps[i])
		elseif laid.xs[i] then
			x, y = ns.FlatYards(laid.xs[i], laid.ys[i])
		end
		if not x then
			px = nil
		elseif not px then
			px, py = x, y
		elseif i == n or abs(x - px) + abs(y - py) >= STEP then
			Stroke(l, px, py, x, y)
			px, py = x, y
		end
	end
end

local function Widget(i)
	local w = widgets[i]
	if not w then
		local _, _, canvas = G.Frames()
		w = { tex = canvas:CreateTexture(nil, 'OVERLAY', nil, -2), under = false }
		widgets[i] = w
	end
	return w
end

local function Look(w, m)
	-- (what picture it is, written once for a mark: not at every drawing)
	local key = m.look
	if not key then
		key = (m.atlas or '') .. '|' .. tostring(m.icon or '') .. '|' .. (m.coords and table.concat(m.coords, ',') or '')
		m.look = key
	end
	if w.key ~= key then
		w.key = key
		local t = w.tex
		local info = m.atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(m.atlas)
		w.atlas = info and t.SetAtlas and true or false
		if w.atlas then
			t:SetAtlas(m.atlas)
		else
			t:SetTexture(m.icon or DOT)
			local c = m.icon and m.coords
			t:SetTexCoord(c and c[1] or 0, c and c[2] or 1, c and c[3] or 0, c and c[4] or 1)
		end
	end
	if w.glow ~= (m.glow or false) then
		w.glow = m.glow or false
		if w.tex.SetBlendMode then w.tex:SetBlendMode(w.glow and 'ADD' or 'BLEND') end
	end
end

-- A light (a mark that glows) at x, y, as deep as z: drawn at once, in a picture kept for lights alone.
-- The other marks are sorted by rank at every drawing, thinned where they crowd, and each takes whichever
-- picture comes next, set to its own look and put in its place; a few hundred lights among them were most
-- of that work, and need none of it: a light is never crowded out, all of them are one look, and each is
-- moved by its picture's corners, as the map's pieces are (far cheaper for the game than placing it).
--   Toward the globe's edge a light is drawn smaller, as much as there is room for: none of it falls
-- outside the globe.
local function Shine(m, r, x, y, z, scale)
	if glowsUsed >= MOST_GLOWS then return end
	local size = m.yards and max(m.least or 12, min(m.most or 400, 2 * m.yards * Marks.PointsAYard(r))) or (m.size or 16) * scale
	local h = min(size / 2, (LIMB * r - sqrt(x * x + y * y)) * 1.1)
	if h < 2 or abs(x) - h > xMost or y + h < yLow or y - h > yHigh then return end
	glowsUsed = glowsUsed + 1
	local w = glows[glowsUsed]
	if not w then
		local _, _, canvas = G.Frames()
		local t = canvas:CreateTexture(nil, 'OVERLAY', nil, -3)
		if t.SetSnapToPixelGrid then
			t:SetSnapToPixelGrid(false)
			t:SetTexelSnappingBias(0)
		end
		-- (it rests on the whole picture, once: after that only its corners are moved)
		t:SetPoint('TOPLEFT', canvas, 'TOPLEFT', 0, 0)
		t:SetSize(VIEW, VIEW)
		if t.SetBlendMode then t:SetBlendMode('ADD') end
		w = { tex = t, glow = true, under = true, atlas = false }
		glows[glowsUsed] = w
	end
	local t = w.tex
	local icon = m.icon or DOT
	if w.icon ~= icon then
		w.icon = icon
		t:SetTexture(icon)
	end
	t:SetVertexOffset(1, x - h + half, y + h - half)
	t:SetVertexOffset(2, x - h + half, y - h + half)
	t:SetVertexOffset(3, x + h - half, y + h - half)
	t:SetVertexOffset(4, x + h - half, y - h + half)
	-- (its colour is set only when it changes enough to see)
	local tint = m.tint
	local alpha = floor(G.Smooth(SEEN + 0.02, SEEN + 0.12, z) * (m.alpha or 1) * 128 + 0.5)
	if w.tint ~= tint or w.alpha ~= alpha then
		w.tint, w.alpha = tint, alpha
		t:SetVertexColor(tint and tint[1] or 1, tint and tint[2] or 1, tint and tint[3] or 1, alpha / 128)
	end
	if not w.on then
		w.on = true
		t:Show()
	end
	m.sx, m.sy, m.sz, m.shown, m.widget = x, y, z, 2 * h, w
	placed[#placed + 1] = m
end

-- How large a mark is drawn (points).
local function Size(m, r, scale)
	return m.yards and max(m.least or 12, min(m.most or 400, 2 * m.yards * Marks.PointsAYard(r))) or (m.size or 16) * scale
end

-- One mark drawn where its sx, sy say, in the next picture kept for marks.
local function Draw(m, now, floating, canvas)
	if marksUsed >= MOST_MARKS then return end
	marksUsed = marksUsed + 1
	local w = Widget(marksUsed)
	Look(w, m)
	local t = w.tex
	local size = m.wide                   -- (worked out where the crowding is: Paint)
	-- (a new mark grows out of a blot of ink)
	local since = m.key and born[m.key] or 0
	local inked = 1
	if since > 0 and now - since < INK then
		inked = (now - since) / INK
		inking = true
	end
	if inked < 1 then
		if not w.blot then
			w.blot = canvas:CreateTexture(nil, 'OVERLAY', nil, -4)
			w.blot:SetTexture(BLOT)
		end
		local spread = size * (1.2 + 0.8 * inked)
		w.blot:SetSize(spread, spread)
		w.blot:ClearAllPoints()
		w.blot:SetPoint('CENTER', canvas, 'CENTER', m.sx, m.sy)
		w.blot:SetAlpha(0.7 * (1 - inked))
		w.blot:Show()
		size = size * (0.45 + 0.55 * inked)
	elseif w.blot then
		w.blot:Hide()
	end
	m.shown, m.widget = size, w
	if w.under ~= (m.under or false) then
		w.under = m.under or false
		t:SetDrawLayer('OVERLAY', m.under and -3 or -2)
	end
	t:SetSize(size, size)
	t:ClearAllPoints()
	t:SetPoint('CENTER', canvas, 'CENTER', m.sx, m.sy)
	local tint = m.tint
	local alpha = G.Smooth(SEEN + 0.02, SEEN + 0.12, m.sz) * (m.alpha or 1) * inked
	t:SetVertexColor(tint and tint[1] or 1, tint and tint[2] or 1, tint and tint[3] or 1, alpha)
	t:Show()
	-- (its shadow on the land: a soft dark spot, a little down and to the right of where it stands)
	if floating and m.gx and not m.on then
		if not w.shade then
			w.shade = canvas:CreateTexture(nil, 'OVERLAY', nil, -5)
			w.shade:SetTexture(DOT)
			w.shade:SetVertexColor(0.08, 0.05, 0.02)
		end
		local wide = size * 0.72
		w.shade:SetSize(wide, wide * 0.6)
		w.shade:ClearAllPoints()
		w.shade:SetPoint('CENTER', canvas, 'CENTER', m.gx + size * 0.10, m.gy + (m.dy or 0) - size * 0.36)
		w.shade:SetAlpha(min(1, alpha) * SHADE)
		w.shade:Show()
	elseif w.shade then
		w.shade:Hide()
	end
	if m.text then
		if not w.fs then
			w.fs = canvas:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
			w.fs:SetJustifyH('CENTER')
		end
		-- (dark ink on a pale mark; on a dark one white with an outline and no shadow: with both, the number
		-- looks pushed off the middle of its mark)
		local pale = not m.outlined and (not m.tint or 0.3 * m.tint[1] + 0.59 * m.tint[2] + 0.11 * m.tint[3] > 0.5)
		if w.pale ~= pale or w.letters ~= (m.letters or 11) then
			w.pale, w.letters = pale, m.letters or 11
			ns.GlobeText(w.fs, 'Fonts\\FRIZQT__.TTF', w.letters, pale and 'plain' or 'always')
			if pale then w.fs:SetTextColor(0.13, 0.07, 0.02) else w.fs:SetTextColor(1, 1, 1) end
		end
		w.fs:SetText(m.text)
		w.fs:ClearAllPoints()
		w.fs:SetPoint('CENTER', canvas, 'CENTER', m.sx, m.sy - (m.drop or 0))
		w.fs:SetAlpha(m.solid and min(1, alpha / (m.alpha or 1)) or min(1, m.outlined and 1.8 * alpha or alpha))
		w.fs:Show()
	elseif w.fs then
		w.fs:Hide()
	end
	placed[#placed + 1] = m
	-- (how many lie under it)
	local more = m.more and #m.more or 0
	if more > 0 and not Opened(m) then
		if not w.more then
			w.more = canvas:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
			ns.GlobeText(w.more, 'Fonts\\FRIZQT__.TTF', 11, 'always')
			w.more:SetTextColor(1, 0.86, 0.35)
		end
		if w.moreN ~= more then
			w.moreN = more
			w.more:SetText('+' .. more)
		end
		w.more:ClearAllPoints()
		w.more:SetPoint('LEFT', canvas, 'CENTER', m.sx + size * 0.36, m.sy + size * 0.42)
		w.more:SetAlpha(min(1, alpha))
		w.more:Show()
	elseif w.more then
		w.more:Hide()
	end
end

-- The stack pointed at, opened: those that lay under the mark kept stand round it, on a soft dark ground.
local fanBack
local function Fan(kept, now, scale, canvas)
	local n = min(#kept.more, FAN_MOST)
	local reach = max(FAN, 26 * n / 6.28) * scale
	fan.x, fan.y, fan.reach, fan.n = kept.sx, kept.sy, reach, n
	if not fanBack then
		fanBack = canvas:CreateTexture(nil, 'OVERLAY', nil, -3)
		fanBack:SetTexture(DOT)
		fanBack:SetVertexColor(0.05, 0.04, 0.03)
	end
	fanBack:SetSize(3.5 * reach, 3.5 * reach)
	fanBack:ClearAllPoints()
	fanBack:SetPoint('CENTER', canvas, 'CENTER', kept.sx, kept.sy)
	fanBack:SetAlpha(0.55)
	fanBack:Show()
	for i = 1, n do
		local m = kept.more[i]
		local a = (i - 1) / max(n, 3) * 2 * pi
		m.sx, m.sy, m.sz, m.gx = kept.sx + reach * sin(a), kept.sy + reach * cos(a), max(m.sz, SEEN + 0.2), nil
		Draw(m, now, false, canvas)
	end
end

-- What is taken in the picture: boxes (left, right, bottom, top; points from the globe's middle) of the marks,
-- your arrow, and the words laid since. Each file that lays words looks here for room, then takes it.
-- (Marks.NewRoom: such a store of its own)
function Marks.NewRoom()
	local Room, boxes, n = {}, {}, 0
	function Room.Clear() n = 0 end
	function Room.Take(l, r, b, t)
		n = n + 1
		local x = boxes[n]
		if not x then
			x = {}
			boxes[n] = x
		end
		x[1], x[2], x[3], x[4] = l, r, b, t
	end
	-- How much of a box lies on what is taken (points squared); no further than `stop`, where given.
	function Room.Under(l, r, b, t, stop)
		local sum = 0
		for i = 1, n do
			local x = boxes[i]
			if x[1] < r and x[2] > l and x[3] < t and x[4] > b then
				sum = sum + (min(r, x[2]) - max(l, x[1])) * (min(t, x[4]) - max(b, x[3]))
				if stop and sum >= stop then return sum end
			end
		end
		return sum
	end
	return Room
end
local Room = Marks.NewRoom()
Marks.Room = Room

local PLATE_W, PLATE_H = 90, 32       -- points at the foot of the picture that the coordinates have
local cand, taken, kept = {}, {}, {}
local function Paint(r)
	local b = G.Basis()
	local flat = ns.FlatOn and ns.FlatOn()
	if not (b or flat) then return end
	xMost, yLow, yHigh = G.Edges()
	local now = GetTime()
	local scale = ns.MarkScale and ns.MarkScale() or 1
	local worded = max(scale, ns.TextScale())       -- (one with a number on it grows with the number too)
	inking = false
	local floating = not flat and G.Floating()
	local beforeLines, beforeMarks, beforeGlows = linesUsed, marksUsed, glowsUsed
	linesUsed, marksUsed, glowsUsed = 0, 0, 0
	for k in pairs(counts) do counts[k] = nil end
	for i = #cand, 1, -1 do cand[i] = nil end
	for k in pairs(taken) do taken[k] = nil end
	for i = #placed, 1, -1 do placed[i] = nil end
	for _, s in ipairs(order) do
		if not s.Shown or s.Shown() then
			if s.stale or (s.every and now - (s.at or 0) > s.every)
				or (s.Key and ns.Try('the globe', s.Key, r) ~= s.key) then
				Refresh(s)
			end
			for _, l in ipairs(s.lines) do
				if r >= (l.from or 0) and r <= (l.upto or math.huge) then
					l.source = s.name
					if l.on then
						if l.on == ns.FlatKey() then PaintFlat(l, OnFlat) end
					elseif flat then
						PaintFlat(l)
					else
						PaintLine(l, r, b, now)
					end
				end
			end
			for _, m in ipairs(s.marks) do
				if r >= (m.from or 0) and r <= (m.upto or math.huge) then
					local p = m.p
					local z = not flat and not m.on and p[1] * b[1] + p[2] * b[2] + p[3] * b[3]      -- (one on a flat map has no place on the sphere)
					if flat then
						local x, y, on
						if m.on then
							if m.on == ns.FlatKey() then x, y = ns.FlatPoints(m.u, m.v) end
							on = x ~= nil
						else
							-- (the place in yards too is worked out once)
							if m.of ~= p then
								m.of = p
								m.land, m.wx, m.wy = Marks.Place(p)
							end
							if m.land and m.land == ns.FlatNow().map then x, y, on = ns.FlatYards(m.wx, m.wy) end
						end
						if on then
							m.sx, m.sy, m.sz = x, y + (m.dy or 0), 1
							cand[#cand + 1] = m
						end
					elseif not m.on and z > SEEN + 0.02 then
						-- (a mark floats a little over the land, its shadow on it where it truly is; one
						-- that lies under the others is on the land itself)
						local x, y = G.Seen(p, r, not m.under and G.FLOAT or nil)
						if m.glow then
							Shine(m, r, x, y + (m.dy or 0), z, scale)
						elseif abs(x) < xMost + 8 and y > yLow - 8 and y < yHigh + 8 then
							m.sx, m.sy, m.sz = x, y + (m.dy or 0), z
							if floating and not m.under then m.gx, m.gy = G.Seen(p, r) else m.gx = nil end
							cand[#cand + 1] = m
						end
					end
				end
			end
		end
	end
	-- where marks crowd, the higher rank is kept (and any that must always show)
	table.sort(cand, function(a, c)
		local ra, rc = (a.keep and 1000 or 0) + (a.rank or 1), (c.keep and 1000 or 0) + (c.rank or 1)
		if ra ~= rc then return ra > rc end
		return a.sx < c.sx
	end)
	local _, _, canvas = G.Frames()
	for i = #kept, 1, -1 do kept[i] = nil end
	-- (what lies under your own arrow stands beside it; not the place you are going to, which has its ring)
	local mex, mey, mez
	local me = not flat and select(2, G.MyPlace())
	if me then mex, mey, mez = G.Seen(me, r, G.FLOAT) end
	for _, m in ipairs(cand) do
		m.more, m.wide = nil, Size(m, r, m.text and worded or scale)
		if mez and mez > SEEN and not (m.under or m.picked) then
			local dx, dy = m.sx - mex, m.sy - mey
			local d = sqrt(dx * dx + dy * dy)
			if d < BESIDE then
				if d < 1 then dx, dy, d = 1, 0.6, 1.166 end
				m.sx, m.sy = mex + dx / d * BESIDE, mey + dy / d * BESIDE
				m.gx = nil
			end
		end
	end
	for _, m in ipairs(cand) do
		-- (crowded: one already kept is nearer than half their sizes together; looked for in the squares round this one)
		local cx, cy = floor(m.sx / CELL), floor(m.sy / CELL)
		local crowded = false
		if not (m.keep or m.under or m.free) then
			for ix = cx - 1, cx + 1 do
				for iy = cy - 1, cy + 1 do
					local other = taken[(ix + 4096) * 8192 + iy + 4096]
					while other and not crowded do
						local need = max(LEAST, min(CELL, (other.wide + m.wide) / 2 * TOUCH))
						if abs(other.sx - m.sx) < need and abs(other.sy - m.sy) < need then crowded = other end
						other = other.nextKept
					end
				end
			end
		end
		if crowded then
			if m.name and crowded.name and not (m.minor or crowded.minor or m.quiet or crowded.quiet) then
				crowded.more = crowded.more or {}
				crowded.more[#crowded.more + 1] = m
			end
		else
			if not (m.under or m.free) then
				local cell = (cx + 4096) * 8192 + cy + 4096
				m.nextKept = taken[cell]
				taken[cell] = m
			end
			kept[#kept + 1] = m
		end
	end
	-- (drawn once it is known what lies under each; the stack that is open last, over the others)
	local open
	for _, m in ipairs(kept) do
		if m.more and Opened(m) then open = m else Draw(m, now, floating, canvas) end
	end
	if fanBack then fanBack:Hide() end
	if open then
		Draw(open, now, floating, canvas)
		Fan(open, now, scale, canvas)
	elseif fan then
		fan = nil
	end
	-- (the room they take, for the names and words laid after them; and what lies over the picture)
	Room.Clear()
	if ns.EachOver then ns.EachOver(Room.Take) end
	local words = ns.TextScale()
	if not flat then Room.Take(-PLATE_W * words, PLATE_W * words, yLow, yLow + PLATE_H * words) end
	for _, m in ipairs(placed) do
		if not (m.under or m.glow or m.minor) then
			local half = m.shown / 2
			Room.Take(m.sx - half, m.sx + half, m.sy - half, m.sy + half)
			if m.more and not Opened(m) then Room.Take(m.sx + half * 0.7, m.sx + half * 0.7 + 16 * ns.TextScale(), m.sy + half * 0.8 - 7 * ns.TextScale(), m.sy + half * 0.8 + 7 * ns.TextScale()) end
		elseif m.outlined then
			local wide = m.text and max(9, #m.text * 3.6) or 0
			if m.text then Room.Take(m.sx - wide, m.sx + wide, m.sy - 7 - (m.drop or 0), m.sy + 7 - (m.drop or 0)) end      -- (only what is written on it)
		elseif m.minor and not (m.under or m.glow) then
			local half = m.shown / 2 - 1          -- (a sign has its name beside it, not across it)
			Room.Take(m.sx - half, m.sx + half, m.sy - half, m.sy + half)
		end
	end
	if mez and mez > SEEN then Room.Take(mex - G.YOU / 2, mex + G.YOU / 2, mey - G.YOU / 2, mey + G.YOU / 2) end
	for i = marksUsed + 1, beforeMarks do
		widgets[i].tex:Hide()
		if widgets[i].fs then widgets[i].fs:Hide() end
		if widgets[i].blot then widgets[i].blot:Hide() end
		if widgets[i].shade then widgets[i].shade:Hide() end
		if widgets[i].more then widgets[i].more:Hide() end
	end
	for i = glowsUsed + 1, beforeGlows do
		glows[i].tex:Hide()
		glows[i].on = false
	end
	for i = linesUsed + 1, beforeLines do lineTex[i]:Hide() end
end

---------------------------------------------------------------------------
-- Pointing and pressing
---------------------------------------------------------------------------
-- The mark shown at x, y (points from the globe's middle), or within `reach` of there; the nearest.
function Marks.At(x, y, reach)
	local best, least
	for _, m in ipairs(placed) do
		local d = sqrt((m.sx - x) ^ 2 + (m.sy - y) ^ 2)
		if not m.under and d <= (reach or max(LEAST_HIT, (m.shown or 16) / 2 + 3)) and (not least or d < least) then
			best, least = m, d
		end
	end
	return best
end

-- The lines drawn at the last drawing: fn(x1, y1, x2, y2) for each stretch.
function Marks.EachStroke(fn)
	for i = 1, linesUsed do
		local t = lineTex[i]
		fn(t.x1, t.y1, t.x2, t.y2)
	end
end

-- How far a mark is from you, in words. (Not one that stands for a whole zone, nor one that is over you.)
local function Far(m)
	if m.zone or m.nofar or not ns.Away then return nil end
	if type(m.on) == 'string' and not m.map then
		local north, west = ns.InsideMe()
		return north and (ns.AwayBy(m.u - north, m.v - west)) or nil
	end
	local map, x, y = m.map, m.x, m.y
	if not map and m.p then map, x, y = Marks.Place(m.p) end
	local words, yards = '', nil
	if map then words, yards = ns.Away(map, x, y) end
	return yards and yards >= 20 and words or yards and 'You are here' or nil
end

-- The tooltip of the mark pointed at (was: the one pointed at before). A mark may put up one of its
-- own (tip: a function told the mark and whether the pointer came or went), as another addon's pin does.
local CARD, WALK = { 'how to get there' }, { 'show the way there' }
local function Tip(was)
	if was and was.tip then ns.Try('the globe', was.tip, was, false) end
	local own = hot and hot.tip
	if tipUp and (own or not (hot and hot.name)) then
		ns.TipOff()
		tipUp = false
	end
	if own then
		ns.Try('the globe', hot.tip, hot, true)
		return
	end
	if not (hot and hot.name) then return end
	local m = hot
	ns.TipHere({ name = m.name, what = m.what, far = Far(m), about = m, lines = m.lines, does = m.does or ns.WalkFits and ns.WalkFits(m) and WALK or (ns.CardFits and ns.CardFits(m) and CARD) or nil,
		last = m.more and not Opened(m) and function(own)      -- (what lies under it, while the stack is shut)
			own:AddLine('Also here:', unpack(ns.WORDS.stone.small))
			for i = 1, min(#m.more, 5) do own:AddLine(tostring(m.more[i].name), 1, 0.82, 0) end
			if #m.more > 5 then own:AddLine(('and %d more'):format(#m.more - 5), unpack(ns.WORDS.stone.small)) end
		end or nil })
	tipUp = true
end

ns.GlobeOn('paint', Paint)

-- With keys or a gamepad the pointer is the middle of the picture (the cross); zoomed right out, where
-- the globe sits above that, a mark the globe was turned to is at the globe's own middle.
local function Keyed(key)
	if not key then return nil end
	for _, m in ipairs(placed) do
		if not m.under and StepKey(m) == key then return m end
	end
end
local function Picked() return Keyed(pickedKey) end
local function AtCross()
	-- (a flat map does not turn: the mark stepped to; or, on one that is moved about, the one at its middle)
	if ns.FlatOn and ns.FlatOn() then return Picked() or ns.FlatNow().inside and Marks.At(0, 0, NEAR) or nil end
	local lift = G.Lift()
	-- (the mark Next Mark turned the globe to, though it stands a little aside: beside your arrow, or out of a stack)
	local m = Keyed(aimed)
	if m then
		local d = min(sqrt(m.sx * m.sx + (m.sy + lift) ^ 2), sqrt(m.sx * m.sx + m.sy * m.sy))
		if d <= BESIDE + (fan and fan.reach or 0) + 6 then return m end
	end
	return Marks.At(0, -lift, NEAR) or (lift ~= 0 and Marks.At(0, 0, NEAR)) or nil
end

-- Turned by a stick or by keys, the cross goes slower over a mark, and let go of it comes to rest on the one it is
-- all but on. Not on the one it was on when it set out: a little to the side of that is a place too.
local SLOW, SLOW_AT, DRAWN = 0.5, 20, 30      -- how fast over a mark, how near (points), and what it is drawn to (points)
local setOut                          -- the mark it set out from (its StepKey)
-- The mark in the picture that pick(m, dx, dy) finds nearest, and how far off it says that is; it says nil of one that
-- will not do. dx, dy: from the middle.
local function Best(pick)
	local best, least
	local my = -G.Lift()
	for _, m in ipairs(placed) do
		if not m.under then
			local d = pick(m, m.sx, m.sy - my)
			if d and (not least or d < least) then best, least = m, d end
		end
	end
	return best, least
end
local function Off(m, dx, dy) return (m.name or m.tip) and sqrt(dx * dx + dy * dy) or nil end
-- (first: it begins to turn now)
function Marks.Pace(first)
	if first then
		local on = AtCross()
		setOut = on and StepKey(on)
	end
	local m, d = Best(Off)
	return m and d < SLOW_AT and StepKey(m) ~= setOut and SLOW or 1
end
function Marks.Settle()
	local m, d = Best(Off)
	if not m or d > DRAWN or d < 1 or StepKey(m) == setOut then return end
	aimed = StepKey(m)
	G.GlideTo(m.p, G.look.r)
end

local checked, fanWait = 0, 0
ns.GlobeOn('frame', function(elapsed)
	local _, view = G.Frames()
	-- (a list good only for a while is made again when its time is up, though nothing else has changed)
	checked = checked + (elapsed or 0)
	if checked > 0.5 then
		checked = 0
		local now = GetTime()
		for _, s in ipairs(order) do
			if s.every and s.at and now - s.at > s.every and (not s.Shown or s.Shown()) then
				G.Changed()
				break
			end
		end
	end
	local m
	if not G.Turning() and not (ns.GlobeCovered and ns.GlobeCovered()) then          -- (nothing is pointed at under the quest journal)
		if G.ByKeys() then
			m = AtCross()
		elseif view:IsMouseOver() then
			local x, y = G.Pointer()
			m = Marks.At(x, y)
		end
	end
	-- (on a flat map, with keys, the cross sits on the mark stepped to)
	local at = G.ByKeys() and ns.FlatOn and ns.FlatOn() and Picked() or nil
	if at or crossMoved then
		local _, _, canvas, cross = G.Frames()
		cross:ClearAllPoints()
		if at then
			cross:SetPoint('CENTER', canvas, 'CENTER', at.sx, at.sy)
		else
			cross:SetPoint('CENTER', view, 'CENTER', 0, 0)
		end
		crossMoved = at ~= nil
	end
	-- (a stack pointed at opens after a moment, and shuts once the pointer is away from all of it)
	if fan and fan.x then
		local px, py = 0, -G.Lift()
		if not G.ByKeys() then px, py = G.Pointer() end
		if G.Turning() or sqrt((px - fan.x) ^ 2 + (py - fan.y) ^ 2) > fan.reach + 24 or not (m or G.ByKeys() or view:IsMouseOver()) then
			fan = nil
			G.Changed()
		end
	elseif m and m.more and m == hot then
		fanWait = fanWait + (elapsed or 0)
		if fanWait >= FAN_WAIT then
			fan = { key = StepKey(m) }
			G.Changed()
		end
	else
		fanWait = 0
	end
	if m ~= hot then
		local was = hot
		hot = m
		Tip(was)
		if (m and m.relight) or (was and was.relight) then G.Changed() end
	end
	-- (while something is being inked in, the globe is drawn again)
	if inking then G.Changed() end
end)

ns.GlobeOn('hide', function()
	local was = hot
	hot, pickedKey, fan, aimed = nil, nil, nil, nil
	trail = {}
	Tip(was)
	-- (opened again, what is there then is there already: nothing is inked in)
	born = {}
	for _, s in ipairs(order) do s.filled, s.stale = false, true end
end)

ns.GlobeOn('press', function(button, x, y, byKey)
	local flat = ns.FlatOn and ns.FlatOn()
	-- (a right-click, or its like by key, wheel or stick, takes a flat map down)
	if flat and button == 'RightButton' then return ns.FlatPress(button) end
	-- (Alt-click pings, on a mark and in a dungeon's room as well: Together.lua)
	if ns.PingPress and ns.Try('the globe', ns.PingPress, button, x, y, byKey) then return true end
	local m
	if byKey then m = AtCross() else m = Marks.At(x, y) end
	if m and m.click and button == 'LeftButton' then
		ns.Try('the globe', m.click, button, m)
		return true
	end
	-- (a mark with nothing of its own to do: the card of its place, Card.lua)
	if m and flat and button == 'LeftButton' and ns.WalkMark and ns.Try('the globe', ns.WalkMark, m) then return true end
	if m and button == 'LeftButton' and ns.CardMark and ns.Try('the globe', ns.CardMark, m, byKey) then return true end
	for i = #order, 1, -1 do
		local s = order[i]
		if s.Press and (not s.Shown or s.Shown()) and ns.Try('the globe', s.Press, button, x, y, byKey) then return true end
	end
	-- (no mark there: a quest's area, QuestAreas.lua)
	if ns.QuestAreaPress and ns.Try('the globe', ns.QuestAreaPress, button, x, y, byKey) then return true end
	if flat and button == 'LeftButton' and ns.QuarterPress then ns.Try('the globe', ns.QuarterPress, x, y, byKey) end
	return flat and true or false       -- (nothing of the globe is under a flat map to take the press)
end)

-- From mark to mark, by key or gamepad. 'next': the globe turns to the named mark nearest the middle of the picture
-- that it has not been turned to yet (and round again once it has been to all in the picture). 'markleft' and
-- 'markright': to the nearest that way (a little up or down counts for more than a little further on); where there is
-- none, the globe turns on that way. 'markback': to the one before; so does left after right, and right after left.
local ASIDE, TRAIL, ON = 2.2, 30, 0.42       -- what up or down counts for; so many are remembered; so much of the picture is turned on
local WAY = { markleft = -1, markright = 1 }
local stepped, steppedAt = {}, 0
local been = {}                       -- those gone to one way without a pause: { way, at, [key] }

local function GoTo(m, way)
	local on = AtCross()
	if on and on.p then
		trail[#trail + 1] = { key = StepKey(on), p = on.p, way = way }
		if #trail > TRAIL then table.remove(trail, 1) end
	end
	aimed = StepKey(m)
	stepped[aimed] = true
	G.GlideTo(m.p, G.look.r)
end
local function GoBack()
	local last = table.remove(trail)
	if not last then return end
	aimed = last.key
	G.GlideTo(last.p, G.look.r)
end

-- (a flat map does not turn: the cross goes from mark to mark, left to right and down the map)
local function OnFlat(by)
	local list = {}
	for _, m in ipairs(placed) do
		if not m.under and (m.name or m.tip) then list[#list + 1] = m end
	end
	table.sort(list, function(a, c)
		if a.sy ~= c.sy then return a.sy > c.sy end
		return a.sx < c.sx
	end)
	local at
	for i, m in ipairs(list) do if StepKey(m) == pickedKey then at = i end end
	local pick = list[at and (at - 1 + by) % #list + 1 or by > 0 and 1 or #list]
	pickedKey = pick and StepKey(pick) or nil
end

ns.GlobeOn('key', function(what)
	local way = WAY[what]
	if not (way or what == 'next' or what == 'markback') then return false end
	if ns.FlatOn and ns.FlatOn() then
		OnFlat((way == -1 or what == 'markback') and -1 or 1)
		return true
	end
	local on = AtCross()
	if what == 'markback' or way and #trail > 0 and trail[#trail].way == -way and on and StepKey(on) == aimed then
		GoBack()
		return true
	end
	local m
	if way then
		-- (none it has been to on the way here: of those that stand on one spot, spread out, each lies right of another)
		local now = GetTime()
		if been.way ~= way or now - been.at > 10 then been = { way = way } end
		been.at = now
		if on then been[StepKey(on)] = true end
		m = Best(function(one, dx, dy)
			return dx * way > 4 and not been[StepKey(one)] and one.name and dx * way + ASIDE * abs(dy) or nil
		end)
		if not m then
			local p = G.Under(way * min(ON * G.Size(), 0.8 * G.look.r), -G.Lift())
			if p then G.GlideTo(p, G.look.r) end
		end
	else
		local now = GetTime()
		if now - steppedAt > 10 then stepped = {} end
		steppedAt = now
		local function Fresh(one, dx, dy) return one.name and not stepped[StepKey(one)] and dx * dx + dy * dy or nil end
		m = Best(Fresh)
		if not m and next(stepped) then
			stepped = {}
			m = Best(Fresh)
		end
	end
	if m then
		been[StepKey(m)] = true
		GoTo(m, way)
	end
	return true
end)

-- For the checks outside the game: the marks shown at the last drawing, the lines drawn for each
-- source, and the mark under the pointer.
function Marks.State()
	local out = { marks = {}, lines = {}, strokes = {}, hot = hot and hot.name or nil, fan = fan and fan.n or nil }
	for i, m in ipairs(placed) do
		local w = m.widget
		out.marks[i] = { source = m.source, name = m.name, text = m.text, x = m.sx, y = m.sy, size = m.shown, more = m.more and #m.more or 0,
			icon = w.atlas and m.atlas or m.icon or DOT, atlas = w.atlas, mark = m, under = m.under or false, glow = w.glow or false,
			shade = w.shade ~= nil and w.shade:IsShown() }
	end
	for i = 1, linesUsed do
		local t = lineTex[i]
		out.strokes[i] = { t.x1, t.y1, t.x2, t.y2, t.source }
	end
	for name, n in pairs(counts) do out.lines[name] = n end
	return out
end
