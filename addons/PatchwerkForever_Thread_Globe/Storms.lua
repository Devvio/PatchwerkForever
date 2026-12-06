-- Globe (Thread): the weather, moving over the zones that have it.
--
-- Weather.lua knows which zones have weather: where you are, and where it was last seen. Here each of
-- them gets a storm on the globe (Animate The Weather): two heaps of cloud floating over the zone, turning
-- slowly against each other, their shadow on the land under them; rain falling out of them, or snow
-- drifting down, or sand blown across; and in heavy rain, and in unusual weather, lightning now and then.
-- A storm seen a while ago is fainter, as its mark is; one that comes or goes fades in or out.
--
--   From far off a storm is a small cloud over its zone. Zoomed in, the cloud thins to a haze so that the
-- map under it can still be read, and what falls is spread over the zone; zoomed in closer than a zone, it
-- falls where you are looking within the zone.
--
--   A storm is a handful of pictures of its own on the globe's canvas, moved by their corners every frame
-- (as the lights at night are: far cheaper for the game than placing them), so they can turn and fall
-- while the globe itself is at rest and not drawn again. Where each storm is seen is worked out when the
-- globe is drawn; between drawings only the clock moves. Nothing is kept for a drop or a flake: where
-- each one is at a moment comes from the clock and its number alone.
--
--   /globe storm rain (snow, sand, other; light; off) puts a storm to look at over the zone in the middle
-- of the picture: weather comes when the server sends it, and each kind should be seen.
--
-- Reduce Motion: the clouds stand still, nothing falls and nothing flashes. The pictures are our own
-- (tools/globe_more.py: storm).
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks and ns.WeatherStorms) then return end
local G = ns.G

local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi
local SEEN, EYE, VIEW, half = G.SEEN, G.EYE, G.VIEW, G.half
local SHEET = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\storm'
local LIMB = EYE / sqrt(EYE * EYE - 1) -- how far out the globe's edge is seen (of its radius)
local HIGH = 3.2                      -- a storm's cloud floats this many times as high over the land as a mark does
local PART = 0.6                      -- a storm reaches this much of its zone's own reach
local LEAST, MOST = 15, 190           -- and no less and no more than this on the screen (points)
local THIN_FROM, THIN_TO = 60, 170    -- between these reaches the cloud thins to a haze
local HAZE, CLOUD = 0.14, 0.78        -- how much of the cloud shows as a haze, and at its fullest
local SHADOW = 0.34                   -- how dark the cloud's shadow on the land is
local FADE = 1.6                      -- seconds a storm takes to come or to go
local MOST_STORMS, MOST_BITS = 14, 320 -- storms drawn at once, and drops, flakes and gusts in all
local HEAVY = 0.7                     -- rain as hard as this has lightning in it
local FLASH = 0.4                     -- seconds a bolt of lightning flickers

-- The sheet's pieces: left, right, top, bottom.
local CELLS = {
	cloud = { 0, 0.5, 0, 0.5 }, cloud2 = { 0.5, 1, 0, 0.5 },
	drop = { 0, 0.25, 0.5, 0.75 }, flake = { 0.25, 0.5, 0.5, 0.75 }, gust = { 0.5, 0.75, 0.5, 0.75 }, bolt = { 0.75, 1, 0.5, 0.75 },
}
-- Each kind of weather (Weather.lua's KINDS, the game's numbers): the cloud's colour; what falls, its
-- colour, how wide and how long it is (points; long: along the way it goes), how many seconds one takes,
-- how far it goes (of the storm's reach; no less and no more than these points) and which way (x, y on the
-- screen); lying: its picture lies along its width (a gust), where a drop's stands with its head down; how
-- far a flake sways; how fast the clouds turn (radians a second); and whether it always has lightning.
local LOOKS = {
	[1] = { cloud = { 0.50, 0.55, 0.64 }, bit = 'drop', tint = { 0.66, 0.82, 1 }, wide = 3.2, long = 13, life = 0.55,
		far = 0.5, least = 12, most = 34, dx = -0.27, dy = -0.96, turn = 0.02 },
	[2] = { cloud = { 0.78, 0.83, 0.91 }, bit = 'flake', tint = { 1, 1, 1 }, wide = 6, long = 6, life = 3.4,
		far = 0.3, least = 10, most = 22, dx = 0.1, dy = -1, sway = 3.5, turn = 0.012 },
	[3] = { cloud = { 0.80, 0.62, 0.36 }, bit = 'gust', tint = { 0.55, 0.38, 0.18 }, wide = 5, long = 19, life = 1.0,
		far = 0.9, least = 18, most = 60, dx = 0.99, dy = -0.12, lying = true, turn = 0.16 },
	[4] = { cloud = { 0.47, 0.41, 0.58 }, bit = 'drop', tint = { 0.88, 0.82, 1 }, wide = 3.2, long = 13, life = 0.6,
		far = 0.5, least = 12, most = 34, dx = -0.27, dy = -0.96, turn = 0.03, storm = true },
}

local function On(key) return ns.Get(key) and true or false end
local function Shown() return On('globeWeather') and On('globeWeatherMove') end

-- A number from 0 to 1 that looks like chance, the same each time for the same n.
local function Chance(n)
	local x = sin(n * 12.9898) * 43758.5453
	return x - floor(x)
end

---------------------------------------------------------------------------
-- The pictures
---------------------------------------------------------------------------
local pics, used = {}, 0
-- The next picture, showing this piece of the sheet, in this colour, at this depth (under the marks: the
-- shadow lowest, the clouds over it, what falls over them); added to what is under it for lightning.
local function Next(cell, sub, r, g, b, a, add)
	used = used + 1
	local w = pics[used]
	if not w then
		local _, _, canvas = G.Frames()
		local t = canvas:CreateTexture(nil, 'OVERLAY', nil, sub)
		if t.SetSnapToPixelGrid then
			t:SetSnapToPixelGrid(false)
			t:SetTexelSnappingBias(0)
		end
		-- (it rests on the whole picture, once: after that only its corners are moved)
		t:SetPoint('TOPLEFT', canvas, 'TOPLEFT', 0, 0)
		t:SetSize(VIEW, VIEW)
		t:SetTexture(SHEET)
		w = { tex = t, sub = sub, add = false }
		pics[used] = w
	end
	local t = w.tex
	if w.cell ~= cell then
		w.cell = cell
		local c = CELLS[cell]
		t:SetTexCoord(c[1], c[2], c[3], c[4])
	end
	if w.sub ~= sub then
		w.sub = sub
		t:SetDrawLayer('OVERLAY', sub)
	end
	if w.add ~= (add or false) then
		w.add = add or false
		if t.SetBlendMode then t:SetBlendMode(add and 'ADD' or 'BLEND') end
	end
	t:SetVertexColor(r, g, b, max(0, min(1, a)))
	if not w.on then
		w.on = true
		t:Show()
	end
	return t
end
-- A picture put with its middle at x, y (points from the globe's middle), its half width along (ax, ay)
-- and its half height along (bx, by): so it can be turned any way.
local function Quad(t, x, y, ax, ay, bx, by)
	t:SetVertexOffset(1, x - ax + bx + half, y - ay + by - half)
	t:SetVertexOffset(2, x - ax - bx + half, y - ay - by + half)
	t:SetVertexOffset(3, x + ax + bx - half, y + ay + by - half)
	t:SetVertexOffset(4, x + ax - bx - half, y + ay - by + half)
end
local function Turned(t, x, y, size, angle)
	local c, s = cos(angle) * size, sin(angle) * size
	Quad(t, x, y, c, s, -s, c)
end

---------------------------------------------------------------------------
-- The storms
---------------------------------------------------------------------------
-- By zone: { kind, much, p (the zone's middle), reach, dim (fainter the older it is), a (how far it has
-- faded in), want (1 while the zone has weather); and from the last drawing: on (it is in the picture),
-- x, y (its place on the land), lx, ly (from there to the cloud over it), R (its reach, points), rim }.
local storms = {}
local clock = 0
local state = { storms = 0, bits = 0, flashes = 0 }

-- How bright a storm's lightning is at this moment (0: none).
local function Flash(id, s, look)
	if not (look.storm or (s.kind == 1 and s.much >= HEAVY)) then return 0, 0 end
	local every = 4 + Chance(id) * 5
	local at = clock + Chance(id + 3) * every
	local since = at % every
	if since >= FLASH then return 0, 0 end
	local f = sin(since * 47)
	return f * f * (1 - since / FLASH), floor(at / every)
end

-- Every storm's pictures put where they are at this moment.
local function Place()
	used = 0
	local bits, drawn, flashes = 0, 0, 0
	local still = ns.Still()
	for id, s in pairs(storms) do
		local look = LOOKS[s.kind]
		local a = s.a * s.dim * (s.rim or 0)
		if s.on and look and a > 0.01 and drawn < MOST_STORMS then
			drawn = drawn + 1
			local R, x, y = s.R, s.x, s.y
			local cx, cy = x + s.lx, y + s.ly
			local thick = HAZE + (CLOUD - HAZE) * (1 - G.Smooth(THIN_FROM, THIN_TO, R))
			local flash, which = 0, 0
			if not still then flash, which = Flash(id, s, look) end
			-- its shadow on the land
			local t = Next('cloud', -8, 0.07, 0.05, 0.04, a * thick * SHADOW)
			Turned(t, x + R * 0.06, y - R * 0.08, R * 1.75, clock * look.turn + id)
			-- two heaps of cloud, turning against each other and drifting a little about the middle
			local c = look.cloud
			local lit = flash * 0.75
			local r, g, b = c[1] + (1 - c[1]) * lit, c[2] + (1 - c[2]) * lit, c[3] + (1 - c[3]) * lit
			local ox, oy = cos(clock * 0.11 + id) * R * 0.08, sin(clock * 0.13 + id * 2) * R * 0.08
			t = Next('cloud', -7, r, g, b, a * thick)
			Turned(t, cx + ox, cy + oy, R * 1.8 * (1 + 0.03 * sin(clock * 0.5 + id)), clock * look.turn + id)
			t = Next('cloud2', -7, r, g, b, a * thick * 0.85)
			Turned(t, cx - ox, cy - oy, R * 1.55, 1 - clock * look.turn * 0.7 - id)
			-- what falls: each from a place in the cloud down to the land under it, and on the way it goes
			if not still then
				local much = s.much > 0 and s.much or 0.5
				local n = max(3, min(48, floor((0.35 + 0.65 * much) * (4 + R * R / 220))))
				local far = max(look.least, min(look.most, R * look.far))
				local size = max(0.7, min(1.25, R / 45))
				local long, wide = look.long * size / 2, look.wide * size / 2
				local tint = look.tint
				-- (a drop's head is at its picture's foot, so its height goes against the way it falls; a
				-- gust's is at its picture's right, so its width goes the way it is blown)
				local ax, ay, bx, by
				if look.lying then
					ax, ay, bx, by = look.dx * long, look.dy * long, -look.dy * wide, look.dx * wide
				else
					ax, ay, bx, by = -look.dy * wide, look.dx * wide, -look.dx * long, -look.dy * long
				end
				for i = 1, n do
					if bits >= MOST_BITS then break end
					bits = bits + 1
					local seed = id * 31.7 + i * 7.3
					local along = clock / look.life + Chance(seed)
					local turnNo = floor(along)
					local u = along - turnNo
					local from = seed + turnNo * 3.91
					local angle, out = Chance(from + 1) * 2 * pi, sqrt(Chance(from + 2)) * 0.82 * R
					local px = x + cos(angle) * out + s.lx * (1 - u) + look.dx * far * (u - 0.5)
					local py = y + sin(angle) * out * 0.85 + s.ly * (1 - u) + look.dy * far * (u - 0.5)
					if look.sway then px = px + sin(clock * 1.3 + seed) * look.sway end
					t = Next(look.bit, -6, tint[1], tint[2], tint[3], a * sin(pi * u) * (0.55 + 0.45 * much))
					Quad(t, px, py, ax, ay, bx, by)
				end
			end
			-- lightning: a bolt out of the cloud, somewhere else each time
			if flash > 0.04 then
				flashes = flashes + 1
				local angle, out = Chance(id + which * 5.3) * 2 * pi, Chance(id + which * 9.1) * 0.45 * R
				local tall = max(9, min(30, R * 0.55))
				t = Next('bolt', -6, 1, 0.95, 0.7, a * flash, true)
				Quad(t, x + cos(angle) * out + s.lx * 0.5, y + sin(angle) * out * 0.8 + s.ly * 0.5, tall * 0.62, 0, 0, tall)
			end
		end
	end
	for i = used + 1, #pics do
		local w = pics[i]
		if w.on then
			w.on = false
			w.tex:Hide()
		end
	end
	state.storms, state.bits, state.flashes = drawn, bits, flashes
end

-- A storm to look at (/globe storm rain): { id (its zone), kind, much, at, reach, alpha }. It is drawn
-- whatever the weather and the options are, in place of the zone's own, until it is taken away.
local test

-- At each drawing of the globe: which zones have weather, and where each storm is seen.
ns.GlobeOn('paint', function(r)
	local flat = type(r) ~= 'number' or (ns.FlatOn and ns.FlatOn())
	local list = not flat and Shown() and ns.WeatherStorms() or nil
	local function Take(id, w)
		local s = storms[id]
		if not s then
			s = { a = 0 }
			storms[id] = s
		end
		s.kind, s.much, s.p, s.reach, s.dim, s.want = w.kind, w.much or 0, w.at, w.reach or 0.01, w.alpha or 1, 1
	end
	for id, w in pairs(list or {}) do Take(id, w) end
	local shown = not flat and test or nil
	if shown then Take(shown.id, shown) end
	local xMost, yLow, yHigh = G.Edges()
	local high = G.Floating() and G.FLOAT * HIGH or nil
	for id, s in pairs(storms) do
		if not ((list and list[id]) or (shown and shown.id == id)) then s.want = 0 end
		s.on = false
		if not flat then
			local x, y, z = G.Seen(s.p, r)
			if z > SEEN + 0.02 then
				local lx, ly = 0, 0
				if high then
					local fx, fy = G.Seen(s.p, r, high)
					lx, ly = fx - x, fy - y
				end
				local reach = s.reach * r * EYE / (EYE - z) * PART
				local R = max(LEAST, min(MOST, reach))
				-- (closer in than a zone: the storm is where you are looking within it)
				if reach > MOST then
					local mx, my = -x, (yLow + yHigh) / 2 - y
					local d = sqrt(mx * mx + my * my)
					local go = min(d, reach - MOST)
					if d > 0 then x, y = x + mx / d * go, y + my / d * go end
				end
				-- (and by the globe's edge it is as small as there is room for)
				R = min(R, (LIMB * r - sqrt(x * x + y * y)) * 0.9)
				if R >= 6 and abs(x) - 2 * R < xMost and y + 2 * R > yLow and y - 2 * R < yHigh then
					s.on, s.x, s.y, s.lx, s.ly, s.R = true, x, y, lx, ly, R
					s.rim = G.Smooth(SEEN + 0.02, SEEN + 0.14, z)
				end
			end
		end
	end
	Place()
end)

-- Each frame: the clock moves, storms fade in and out, and everything is put where it now is.
ns.GlobeOn('frame', function(elapsed)
	if not next(storms) then return end
	elapsed = elapsed or 0
	if not ns.Still() then clock = clock + elapsed end
	for id, s in pairs(storms) do
		if s.a < s.want then
			s.a = min(s.want, s.a + elapsed / FADE)
		elseif s.a > s.want then
			s.a = max(s.want, s.a - elapsed / FADE)
			if s.a <= 0 then storms[id] = nil end
		end
	end
	Place()
end)

ns.GlobeOn('hide', function()
	-- (shut and opened again, the storms are there at once)
	for id, s in pairs(storms) do
		if s.want > 0 then s.a = 1 else storms[id] = nil end
	end
end)

ns.OnSetting(function(key)
	if key == 'globeWeatherMove' or key == 'globeWeather' then G.Changed() end
end)

---------------------------------------------------------------------------
-- A storm to look at: /globe storm rain
---------------------------------------------------------------------------
-- Weather comes when the server sends it, so a storm can be asked for, to see how each kind looks: over
-- the zone in the middle of the globe's picture, or over the zone you are in where the middle is at sea.
local TESTS = {
	rain = { 1, 'Rain', true }, snow = { 2, 'Snow', true }, blizzard = { 2, 'Snow', true },
	sand = { 3, 'Sandstorm' }, sandstorm = { 3, 'Sandstorm' }, dust = { 3, 'Sandstorm' },
	other = { 4, 'Unusual Weather' }, unusual = { 4, 'Unusual Weather' },
}
function ns.StormCommand(what, how)
	if what == 'off' or what == 'clear' or what == 'none' then
		ns.Print(test and 'The test storm is gone.' or 'There is no test storm.')
		test = nil
		G.Changed()
		return
	end
	local kind = TESTS[what or '']
	if not kind then
		ns.Print('Type /globe storm rain, snow, sand or other (add light for light weather), or /globe storm off.')
		return
	end
	local c, zone
	if G.Basis() and not (ns.FlatOn and ns.FlatOn()) then
		local _, yLow, yHigh = G.Edges()
		local ok, p = pcall(G.Under, 0, ((yLow or 0) + (yHigh or 0)) / 2)
		if ok and p then c, zone = G.ZoneAt(p) end
	end
	if not zone then
		local _, me = G.MyPlace()
		if me then c, zone = G.ZoneAt(me) end
	end
	if not zone then
		ns.Print('Turn the globe to a zone first: the test storm goes over the zone in the middle of the picture.')
		return
	end
	G.Outline(c, zone)                    -- (the zone's middle and reach)
	local light = how == 'light'
	test = { id = zone.id, kind = kind[1], much = light and 0.3 or 0.9, at = zone.mid, reach = zone.reach, alpha = 1 }
	G.Changed()
	ns.Print(('A test storm is over %s: %s%s. /globe storm off takes it away.')
		:format(G.ZoneName(zone), kind[3] and (light and 'Light ' or 'Heavy ') or '', kind[2]))
end

-- For the checks outside the game.
function ns.StormsState()
	local out = { storms = state.storms, bits = state.bits, flashes = state.flashes, clock = clock, pics = 0, list = {} }
	for _, w in ipairs(pics) do
		if w.on then out.pics = out.pics + 1 end
	end
	for id, s in pairs(storms) do
		out.list[id] = { kind = s.kind, much = s.much, a = s.a, want = s.want, on = s.on, x = s.x, y = s.y, lx = s.lx, ly = s.ly,
			R = s.R, dim = s.dim }
	end
	return out
end
