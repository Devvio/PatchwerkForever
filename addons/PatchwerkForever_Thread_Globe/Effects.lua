-- Globe (Thread): light and movement, so the globe is a thing on a desk and not a diagram.
--
--   candlelight   the corners of the picture darkened and flickering a little, more so at night by the
--                 game's clock; a soft shine on the ball while the whole of it is in view
--   sea and sky   the Maelstrom turns in its place; clouds drift over the globe, zoomed out: heaped
--                 clouds, flat banks, flocks of small puffs and three storms, all one picture that goes
--                 once round the globe, and high wisps above them that go round faster. Each layer
--                 wanders a little north and south as it goes. The clouds lie on the map as shadows; with
--                 Floating Clouds And Marks they are seen themselves, pale, a little above their shadows
--   opening       the window fades in and the globe turns into place; the map's own sounds
--   your place    a ring spreads from where you are, every few seconds
--   closing       closed by hand, the globe turns on a little, the candle dims and the window fades (a
--                 fight, or anything done to it meanwhile, closes it at once)
--   the brass     a glint slides along the ring as the candle flickers, and the brass warms at night
--   seasons       frost at the corners in winter and at the Feast of Winter Veil; the candle burns orange
--                 at Hallow's End, red at the Lunar Festival, bright at Midsummer, amber in autumn
--   sounds        paper as a turn begins, a tick as a glide comes to rest
--   Reduce Motion the candle steady, nothing turning or drifting, no ring from your place, no closing
--   age           the paper of an old globe: stains, foxing, rubbed patches, and closer to, hairline
--                 cracks, specks and the seams between the paper's twelve strips. Laid over the map, the
--                 ink drawings and the fog alike; gone by the time the ground shows
--
-- Each has its setting. None of it is drawn again by the globe: a moving picture's pieces are given
-- new parts of their texture where they lie (the Maelstrom's turned about its middle, the clouds' slid
-- along), which costs far less than a drawing. The pictures are our own (tools/globe_fx.py).
--   The sky's pictures are soft ones: cut to an even grid of few, large pieces, and thinning out toward
-- the globe's edge (Globe.lua: Land.Soft). Cut as the map is, by what is seen, they were two fifths of all
-- the globe's pieces, most of them small ones crowded along its edge, and tore there as it turned.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks

local sin, cos, min, max, pi = math.sin, math.cos, math.min, math.max, math.pi
local FX = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\'
local VIEW, SEEN = G.VIEW, G.SEEN
local TURN = 48                       -- seconds the Maelstrom takes to turn once
-- the clouds are laid round the globe in this many pieces, and that many from north to south, a part of
-- their picture on each
local BANDS, ROWS = 6, 2
-- how finely the sky's pictures are cut: each in four up to this many times the whole globe's size, in
-- sixteen up to this many, beyond that in sixty-four (few and large: a cloud is soft, and a piece of it a
-- little off where the sphere would have it is not seen)
local GRID = { 1.6, 6 }
-- The clouds' layers, the lowest first. file: its picture (white, tinted here); round: seconds it takes to
-- drift once round the globe; sway, swayEvery: how far it wanders north and south (a part of its picture's
-- height) and the seconds there and back; high: how far above the globe it floats (a part of its radius);
-- show: how much of it shows, of CLOUDS; shadow: it lies on the map as a shadow too, this much of CLOUDS.
local LAYERS = {
	{ file = 'clouds', round = 1800, sway = 0.012, swayEvery = 410, high = 0.05, show = 0.75, shadow = 0.55,
		tint = { 0.99, 0.97, 0.93 } },
	{ file = 'cirrus', round = 1040, sway = 0.020, swayEvery = 290, high = 0.085, show = 0.9, tint = { 1, 0.99, 0.96 } },
}
local SHADOW = { 0.17, 0.13, 0.09 }   -- a cloud's shadow: the clouds' picture in this colour
local SHADOW_OFF = { 0.004, 0.014 }   -- and slid this far east and south (parts of the picture): the light is from the north-west
local SKY_TOP = 1.15                  -- and from this latitude south to the same north
local CLOUDS_GONE = { VIEW * 1.3, VIEW * 3.2 }    -- zooming in, the clouds thin out between these
local CLOUDS = 0.6                    -- how much of their picture shows at most
local TICK = 0.05                     -- seconds between two steps of what moves
local FADE = 0.25                     -- seconds the window takes to fade in
local PING = 2.6                      -- seconds between two rings from your place
local AGE, WEAR = 0.95, 0.85          -- how much of the aging's two pictures shows at most
local AGE_GONE = { VIEW * 3.5, VIEW * 6 }         -- zooming in to the ground, the stains fade out between these
local WEAR_GONE = { VIEW * 1.8, VIEW * 3.6 }      -- and the small things sooner (their picture would show its pixels)
-- the small things repeat twelve times round the globe: zoomed out, that would be seen, so they come in only as
-- you zoom in, between these
local WEAR_FROM = { VIEW * 0.7, VIEW * 1.2 }
local STRIPS = 12                     -- the paper's strips round the globe (the small things' picture has the seam at its edge)
local CLOSE = 0.35                    -- seconds the window takes to close, eased
local SEASON_EVERY = 60               -- seconds between two looks at the date and the calendar
-- the holidays the calendar is looked through for, by their names' beginnings, and what each does
local HOLIDAYS = {
	{ 'Feast of Winter Veil', 'winter' }, { 'Winter Veil', 'winter' }, { "Hallow's End", 'hallow' },
	{ 'Lunar Festival', 'lunar' }, { 'Midsummer', 'summer' },
}
-- the candle's colour (the light's picture is tinted by it), for each season
local TINTS = {
	none = { 1, 1, 1 }, winter = { 0.80, 0.88, 1 }, hallow = { 1, 0.62, 0.22 }, lunar = { 1, 0.40, 0.32 },
	summer = { 1, 0.95, 0.75 }, autumn = { 1, 0.80, 0.52 },
}

local state = { turn = 0, drift = 0, air = 0, clock = 0, since = 0, fade = nil, season = 'none', seasonAt = -SEASON_EVERY }
local light, sheen, ping, glint, frost
-- The frost's corners: where each sits, and the corner picture turned there (SetTexCoord's corners: upper
-- left, lower left, upper right, lower right), a quarter turn clockwise each; and how large, against the
-- window's shorter side.
local FROST_CORNERS = {
	{ 'TOPLEFT', { 0, 0, 0, 1, 1, 0, 1, 1 } },
	{ 'TOPRIGHT', { 0, 1, 1, 1, 0, 0, 1, 0 } },
	{ 'BOTTOMRIGHT', { 1, 1, 1, 0, 0, 1, 0, 0 } },
	{ 'BOTTOMLEFT', { 1, 0, 0, 0, 1, 1, 0, 1 } },
}
local FROST_SIZE = 0.48
local sky                             -- the clouds' pictures
local aged, worn                      -- the aging's: stains for the whole sphere, and the small things, repeating
local maelstrom                       -- the Maelstrom's picture (one of the globe's own ink pieces)

local function On(key) return ns.Get(key) and true or false end
local function Moves() return On('globeFxMove') and not ns.Still() end

---------------------------------------------------------------------------
-- What moves in its place
---------------------------------------------------------------------------
-- The Maelstrom's piece p shows the part of its picture that is under it once the picture is turned.
local function Turned(p, t)
	local ca, sa = cos(state.turn), sin(state.turn)
	local function At(fu, fv)
		local x, y = fu - 0.5, fv - 0.5
		return 0.5 + x * ca - y * sa, 0.5 + x * sa + y * ca
	end
	local a1, b1 = At(p.fu0, p.fv0)
	local a2, b2 = At(p.fu0, p.fv1)
	local a3, b3 = At(p.fu1, p.fv0)
	local a4, b4 = At(p.fu1, p.fv1)
	t:SetTexCoord(a1, b1, a2, b2, a3, b3, a4, b4)
end

-- A cloud piece shows its part of the picture, slid along by as far as its layer has drifted (and a
-- little north or south); a shadow a little further, to the side the light throws it.
local function Slid(p, t)
	local pic = p.pic
	local c, layer, off = pic.coords, pic.cloud, pic.off
	local du, dv = c[2] - c[1], c[4] - c[3]
	local s, v = layer.s or 0, layer.v or 0
	if off then s, v = s + off[1], v + off[2] end
	t:SetTexCoord(c[1] + du * p.fu0 + s, c[1] + du * p.fu1 + s, c[3] + dv * p.fv0 + v, c[3] + dv * p.fv1 + v)
end

-- Where each layer has drifted to, by the seconds the air has moved.
local function Drift()
	for _, layer in ipairs(LAYERS) do
		layer.s = (state.air / layer.round) % 1
		layer.v = layer.sway * sin(2 * pi * state.air / layer.swayEvery)
	end
	state.drift = LAYERS[1].s
end

-- (every piece that holds a texture, shown or not: one kept for a moment out of the picture comes back
-- as it should be)
local function Walk(p, Moved)
	if p.tex then Moved(p, p.tex) end
	if p.kids then
		for _, kid in ipairs(p.kids) do Walk(kid, Moved) end
	end
end

local function Prepare()
	if sky then return end
	sky = {}
	local top = SKY_TOP
	Drift()
	-- (level: laid on the bare ball, not raised with the land: their pieces are large, and a soft shadow or
	-- a stain a few points from where the land would carry it looks the same)
	-- (soft: every picture of the sky is cut to the same even grid, a sixth of the way round in two at the
	-- whole globe and finer as you zoom in, and thins out toward the globe's edge: Globe.lua, Land.Soft. All
	-- the sky's pictures are cut alike, so their pieces meet corner to corner all the way round.)
	local function Depth(r)
		local zoom = r / G.Least()
		return zoom <= GRID[1] and 1 or zoom <= GRID[2] and 2 or 3
	end
	local function Band(i, j, layer, more)
		local l0, l1 = -pi + 2 * pi * i / BANDS, -pi + 2 * pi * (i + 1) / BANDS
		local v0, v1 = j / ROWS, (j + 1) / ROWS       -- (how far down the whole picture this row begins and ends)
		local pic = { fdid = FX .. layer.file, layer = 'sky', wrap = 'REPEAT', coords = { i / BANDS, (i + 1) / BANDS, v0, v1 },
			Moved = Slid, level = true, cloud = layer, soft = true, Depth = Depth,
			At = function(fu, fv)
				local lon, lat = l0 + (l1 - l0) * fu, top - 2 * top * (v0 + (v1 - v0) * fv)
				return { cos(lat) * cos(lon), cos(lat) * sin(lon), sin(lat) }
			end,
			-- (thinning out toward the top and the bottom, where the picture is squeezed)
			Fade = function(_, fv) return max(0, sin(pi * (v0 + (v1 - v0) * fv))) ^ 0.6 end }
		for k, v in pairs(more) do pic[k] = v end
		sky[#sky + 1] = pic
	end
	local function Bands(layer, more)
		for j = 0, ROWS - 1 do
			for i = 0, BANDS - 1 do Band(i, j, layer, more) end
		end
	end
	-- the shadows on the map first, then the clouds themselves, pale, floating above the globe and level over
	-- land and sea: each drifts over its own shadow and shifts against it as the globe turns
	for _, layer in ipairs(LAYERS) do
		if layer.shadow then Bands(layer, { tint = SHADOW, off = SHADOW_OFF, show = layer.shadow }) end
	end
	for _, layer in ipairs(LAYERS) do
		Bands(layer, { tint = layer.tint, float = layer.high, top = true, show = layer.show })
	end
	for _, pic in ipairs(G.pictures.decor or {}) do
		if type(pic.fdid) == 'string' and pic.fdid:find('decor_maelstrom', 1, true) then maelstrom = pic end
	end
	-- the aging: the sphere in four pieces round and two down, as the world's own picture is laid
	aged, worn = {}, {}
	local across = STRIPS / 4
	for j = 0, 1 do
		for i = 0, 3 do
			local l0, l1 = -pi + pi / 2 * i, -pi + pi / 2 * (i + 1)
			local a0, a1 = pi / 2 - pi / 2 * j, pi / 2 - pi / 2 * (j + 1)
			local function At(fu, fv)
				local lon, lat = l0 + (l1 - l0) * fu, a0 + (a1 - a0) * fv
				return { cos(lat) * cos(lon), cos(lat) * sin(lon), sin(lat) }
			end
			aged[#aged + 1] = { fdid = FX .. 'age', layer = 'age', coords = { i / 4, (i + 1) / 4, j / 2, (j + 1) / 2 }, At = At, level = true }
			-- (half a strip along, so that no seam runs down the middle of a continent; thinning out toward
			-- the poles, where the strips narrow to nothing)
			worn[#worn + 1] = { fdid = FX .. 'wear', layer = 'wear', wrap = 'REPEAT', coords = { 0.5, across + 0.5, 0, across }, At = At, level = true,
				Fade = function(_, fv) return 1 - G.Smooth(1.1, 1.45, math.abs(a0 + (a1 - a0) * fv)) end }
		end
	end
end

local function Moving(on)
	if not maelstrom then return end
	maelstrom.Moved = on and Turned or nil
	if not on then
		state.turn = 0
		if maelstrom.root then Walk(maelstrom.root, Turned) end
	end
end

ns.GlobeOn('pictures', function(r, shade, style)
	Prepare()
	state.aged = 0
	if On('globeAge') and style == 'parchment' then
		local stains = AGE * (1 - G.Smooth(AGE_GONE[1], AGE_GONE[2], r))
		local small = WEAR * G.Smooth(WEAR_FROM[1], WEAR_FROM[2], r) * (1 - G.Smooth(WEAR_GONE[1], WEAR_GONE[2], r))
		if stains >= 0.02 then
			for _, pic in ipairs(aged) do G.Draw(pic, r, stains, false) end
		end
		if small >= 0.02 then
			for _, pic in ipairs(worn) do G.Draw(pic, r, small, false) end
		end
		state.aged = stains >= 0.02 and (small >= 0.02 and 2 or 1) or 0
	end
	local on = Moves()
	if (maelstrom and maelstrom.Moved ~= nil) ~= on then Moving(on) end
	state.clouds = false
	if not on or style ~= 'parchment' then return end
	local alpha = CLOUDS * (1 - G.Smooth(CLOUDS_GONE[1], CLOUDS_GONE[2], r))
	if alpha < 0.02 then return end
	state.clouds = true
	local tops = G.Floating()
	for _, pic in ipairs(sky) do
		-- (the clouds themselves, over their shadows, with Floating Clouds And Marks)
		if tops or not pic.top then G.Draw(pic, r, alpha * pic.show, false) end
	end
end)

---------------------------------------------------------------------------
-- Light
---------------------------------------------------------------------------
-- How much of the night it is by the game's clock: 0 by day, 1 in the dead of night. (The clock is the
-- sun's: its dawn and dusk the game's own, where they are known, Weather.lua.)
local function Night()
	local hour, minute = 12, 0
	if ns.SunHour then
		hour = ns.SunHour()
	elseif GetGameTime then
		local ok, h, m = pcall(GetGameTime)
		if ok and type(h) == 'number' then hour, minute = h, type(m) == 'number' and m or 0 end
	end
	local t = hour + minute / 60
	local fromNoon = math.abs(t - 12)             -- 0 at noon, 12 at midnight
	return G.Smooth(5.5, 8.5, fromNoon)
end

-- (The light lies over the map and the lines on it, and under the marks and the words: those stay clear.)
local function Build()
	if light then return true end
	local _, view, canvas = G.Frames()
	if not view then return false end
	light = canvas:CreateTexture(nil, 'ARTWORK')
	light:SetDrawLayer('ARTWORK', 7)
	light:SetAllPoints(view)
	light:SetTexture(FX .. 'light')
	light:Hide()
	sheen = canvas:CreateTexture(nil, 'ARTWORK')
	sheen:SetDrawLayer('ARTWORK', 7)
	sheen:SetTexture(FX .. 'sheen')
	if sheen.SetBlendMode then sheen:SetBlendMode('ADD') end
	sheen:Hide()
	ping = canvas:CreateTexture(nil, 'OVERLAY')
	ping:SetDrawLayer('OVERLAY', -4)
	ping:SetTexture(Marks.Icon('ring'))
	ping:Hide()
	glint = canvas:CreateTexture(nil, 'BACKGROUND', nil, 3)          -- (over the ring)
	glint:SetTexture(FX .. 'glint')
	if glint.SetBlendMode then glint:SetBlendMode('ADD') end
	glint:Hide()
	-- (the frost's picture is one corner, the top left: each of the four is a copy of it turned there, and
	-- square, so it is never stretched however the window is shaped)
	frost = { size = 0 }
	for i, at in ipairs(FROST_CORNERS) do
		local t = canvas:CreateTexture(nil, 'ARTWORK')
		t:SetDrawLayer('ARTWORK', 7)
		t:SetPoint(at[1], view, at[1], 0, 0)
		t:SetTexture(FX .. 'frost')
		t:SetTexCoord((unpack or table.unpack)(at[2]))
		t:Hide()
		frost[i] = t
	end
	function frost:IsShown() return self[1]:IsShown() end
	function frost:SetShown(on) for i = 1, 4 do self[i]:SetShown(on) end end
	function frost:SetAlpha(a) for i = 1, 4 do self[i]:SetAlpha(a) end end
	function frost:Fit()
		local w, h = view:GetWidth() or 0, view:GetHeight() or 0
		local size = math.floor(min(w, h) * FROST_SIZE + 0.5)
		if size ~= self.size and size > 0 then
			self.size = size
			for i = 1, 4 do self[i]:SetSize(size, size) end
		end
	end
	return true
end

---------------------------------------------------------------------------
-- Seasons and holidays
---------------------------------------------------------------------------
-- The season now: a holiday on the game's calendar today, else winter (December to February) or autumn
-- (September to November), else none. Looked at once a minute while the globe is open.
local calendarOpened = false
local function Season()
	local cal = rawget(_G, 'C_Calendar')
	local dt = rawget(_G, 'C_DateAndTime')
	local now
	if type(dt) == 'table' and type(dt.GetCurrentCalendarTime) == 'function' then
		local ok, got = pcall(dt.GetCurrentCalendarTime)
		if ok and type(got) == 'table' then now = got end
	end
	local month, day = now and now.month, now and (now.monthDay or now.day)
	if type(cal) == 'table' and type(cal.GetNumDayEvents) == 'function' and type(day) == 'number' then
		if not calendarOpened and type(cal.OpenCalendar) == 'function' then
			calendarOpened = true
			pcall(cal.OpenCalendar)
		end
		local ok, n = pcall(cal.GetNumDayEvents, 0, day)
		for i = 1, ok and type(n) == 'number' and n or 0 do
			local okE, event = pcall(cal.GetDayEvent, 0, day, i)
			local title = okE and type(event) == 'table' and event.title
			if type(title) == 'string' then
				for _, h in ipairs(HOLIDAYS) do
					if title:sub(1, #h[1]) == h[1] then return h[2] end
				end
			end
		end
	end
	if month == 12 or month == 1 or month == 2 then return 'winter' end
	if month == 9 or month == 10 or month == 11 then return 'autumn' end
	return 'none'
end


ns.GlobeOn('paint', function(r)
	if not Build() then return end
	local _, _, canvas = G.Frames()
	local flat = ns.FlatOn and ns.FlatOn()
	local least = G.Least()
	local shine = (On('globeFxLight') and not flat) and 0.17 * (1 - G.Smooth(least * 1.5, least * 3.5, r)) or 0
	if shine > 0.01 then
		sheen:SetSize(r * 1.25, r * 1.25)
		sheen:ClearAllPoints()
		sheen:SetPoint('CENTER', canvas, 'CENTER', -0.36 * r, 0.40 * r)
		sheen:SetAlpha(shine)
		sheen:Show()
	else
		sheen:Hide()
	end
end)

---------------------------------------------------------------------------
-- Each frame
---------------------------------------------------------------------------
ns.GlobeOn('frame', function(elapsed)
	if not Build() then return end
	local window, _, canvas = G.Frames()
	elapsed = elapsed or 0
	state.clock = state.clock + elapsed
	-- the window fading in
	if state.fade then
		state.fade = state.fade + elapsed / FADE
		if state.fade >= 1 then
			state.fade = nil
			window:SetAlpha(1)
		else
			window:SetAlpha(state.fade)
		end
	end
	-- the season, now and then
	if state.clock - state.seasonAt >= SEASON_EVERY then
		state.seasonAt = state.clock
		state.season = On('globeSeasons') and Season() or 'none'
	end
	local season = On('globeSeasons') and state.season or 'none'
	local tint = TINTS[season] or TINTS.none
	-- candlelight
	local night = Night()
	local flicker = 0
	if On('globeFxLight') then
		local t = state.clock
		if not ns.Still() then
			flicker = sin(t * 7.3) * 0.5 + sin(t * 13.1 + 1) * 0.3 + sin(t * 3.7 + 2) * 0.2
			-- (with the table, the candle stands on it and may be out, as by day: nothing flickers then. Life.lua)
			local flame = ns.CandleFlame and ns.CandleFlame()
			if flame then flicker = flicker * flame end
		end
		local alpha = 0.34 + 0.34 * night + (0.02 + 0.035 * night) * flicker
		if season == 'summer' then alpha = alpha * 0.75 end
		if state.closing then alpha = alpha + (1 - alpha) * 0.6 * state.closing end      -- (the candle dims as it closes)
		state.light, state.tint = max(0, min(1, alpha)), tint
		light:SetAlpha(state.light)
		light:SetVertexColor(tint[1], tint[2], tint[3])
		if not light:IsShown() then light:Show() end
	elseif light:IsShown() then
		light:Hide()
		state.light = nil
	end
	-- frost at the corners, in winter
	local frosty = season == 'winter' and not (ns.FlatOn and ns.FlatOn())
	if frosty ~= frost:IsShown() then frost:SetShown(frosty) end
	if frosty then
		frost:Fit()
		frost:SetAlpha(0.6)
	end
	-- the brass: warmer at night by candle, cooler in winter; a glint where the candle catches it
	local ring = G.Ring()
	state.glint = false
	if ring then
		local warm = On('globeFxLight') and night or 0
		local r, g, b = 1, 1 - 0.10 * warm, 1 - 0.22 * warm
		if season == 'winter' then r, g = r * 0.88, g * 0.94 end
		ring:SetVertexColor(r, g, b)
		local side, R = G.RingSide()
		if On('globeFxLight') and ring:IsShown() and side and R then
			-- (on the middle of the band, that far out in radii of the hole, at the upper left, swaying with
			-- the flame; the hole is round the globe's middle, which is the canvas's)
			local at = 2.35 + 0.12 * flicker
			local reach = R.inner * side * 1.076
			local size = R.inner * side * 0.35
			glint:SetSize(size, size)
			glint:ClearAllPoints()
			glint:SetPoint('CENTER', canvas, 'CENTER', reach * cos(at), reach * sin(at))
			glint:SetAlpha(max(0, min(1, 0.35 + 0.25 * flicker - 0.15 * night)))
			glint:Show()
			state.glint = true
		end
	end
	if not state.glint and glint:IsShown() then glint:Hide() end
	-- the ring from your place
	local shown = false
	if On('globeFxPing') and not ns.Still() and not (ns.FlatOn and ns.FlatOn()) and G.Basis() then
		local _, me = G.MyPlace()
		if me then
			local x, y, z = G.Seen(me, G.look.r)
			local xMost, yLow, yHigh = G.Edges()
			if z > SEEN + 0.05 and math.abs(x) < xMost and y > yLow and y < yHigh then
				local t = (state.clock % PING) / PING
				if t < 0.6 then
					local k = t / 0.6
					local size = 16 + 54 * k
					ping:SetSize(size, size)
					ping:ClearAllPoints()
					ping:SetPoint('CENTER', canvas, 'CENTER', x, y)
					ping:SetVertexColor(1, 0.86, 0.35, 0.75 * (1 - k))
					shown = true
				end
			end
		end
	end
	if shown ~= ping:IsShown() then
		if shown then ping:Show() else ping:Hide() end
	end
	-- what moves in its place, a few times a second
	state.since = state.since + elapsed
	if state.since >= TICK and Moves() and not (ns.FlatOn and ns.FlatOn()) then
		state.turn = (state.turn + state.since / TURN * 2 * pi) % (2 * pi)
		state.air = state.air + state.since
		Drift()
		state.since = 0
		if maelstrom and maelstrom.root then Walk(maelstrom.root, Turned) end
		-- (the clouds only while they are drawn: zoomed in past them there is nothing to slide)
		if state.clouds then
			for _, pic in ipairs(sky or {}) do
				if pic.root then Walk(pic.root, Slid) end
			end
		end
	elseif state.since >= TICK then
		state.since = 0
	end
end)

---------------------------------------------------------------------------
-- Opening and closing
---------------------------------------------------------------------------
local function Sound(name)
	local kit = rawget(_G, 'SOUNDKIT')
	if On('globeFxSound') and type(kit) == 'table' and kit[name] and PlaySound then pcall(PlaySound, kit[name]) end
end

-- Closing, eased (a close by hand: the close button, the key, /globe). False where it is to close at once:
-- Animate Opening And Closing off, Reduce Motion, or a fight.
function ns.CloseSlowly()
	if not On('globeFxOpen') or ns.Still() or (InCombatLockdown and InCombatLockdown()) or state.closing then return false end
	state.closing = 0
	Sound('IG_QUEST_LOG_CLOSE')
	state.closeSounded = true
	return true
end
function ns.Closing() return state.closing ~= nil end
function ns.CloseCancel()
	state.closing, state.closeSounded = nil, nil
	local window = G.Frames()
	if window then window:SetAlpha(1) end
end
local function CloseNow()
	local window = G.Frames()
	state.closing = nil
	if window then window:Hide() end
end
ns.GlobeOn('frame', function(elapsed)
	if not state.closing then return end
	local window = G.Frames()
	state.closing = state.closing + (elapsed or 0) / CLOSE
	if state.closing >= 1 or (InCombatLockdown and InCombatLockdown()) then
		CloseNow()
		return
	end
	local t = state.closing
	window:SetAlpha(1 - t * t)
	if not (ns.FlatOn and ns.FlatOn()) then
		local look = G.look
		look.lon = look.lon + (elapsed or 0) * 0.5 * (1 - t)            -- (turning on, slowing down)
		G.Changed()
	end
end)
-- (anything done to the globe meanwhile closes it at once)
ns.GlobeOn('input', function()
	state.byHand = true
	if state.closing then CloseNow() end
end)

-- Paper as a turn begins (no more than once a second or so), a tick as a glide comes to rest.
local turned, glided, rustled = false, false, -10
ns.GlobeOn('frame', function()
	local turning, gliding = G.Turning(), G.Gliding()
	if turning and not turned and state.clock - rustled > 1.2 then
		rustled = state.clock
		Sound('IG_ABILITY_PAGE_TURN')
	end
	-- (a glide begun by hand: a click on a zone, not the opening)
	if glided and not gliding and not state.closing and state.byHand then Sound('U_CHAT_SCROLL_BUTTON') end
	if not gliding then state.byHand = turning end
	turned, glided = turning, gliding
end)

ns.GlobeOn('show', function()
	Sound('IG_QUEST_LOG_OPEN')
	if not On('globeFxOpen') then return end
	local window = G.Frames()
	state.fade = 0
	window:SetAlpha(0)
	if ns.Still() or ns.FlatOn and ns.FlatOn() then return end
	-- the globe turns into place: from a little to one side and a little smaller, to where it was left
	local look = G.look
	local lat, lon, r = look.lat, look.lon, look.r
	look.lon, look.r = lon - 0.32, max(G.Least(), r * 0.9)
	G.GlideTo({ cos(lat) * cos(lon), cos(lat) * sin(lon), sin(lat) }, r)
end)

ns.GlobeOn('hide', function()
	if not state.closeSounded then Sound('IG_QUEST_LOG_CLOSE') end
	state.closeSounded, state.closing = nil, nil
	state.fade = nil
	local window = G.Frames()
	if window then window:SetAlpha(1) end
end)

-- For the checks outside the game: the season is looked at again at the next frame.
-- The candle's shade over the picture now: how dark it is (nothing while there is none) and its colour.
-- Table.lua carries it on to the window's edges.
function ns.CandleLight()
	local tint = state.tint
	if not (state.light and tint) then return nil end
	return state.light, tint[1], tint[2], tint[3]
end

function ns.SeasonAgain() state.seasonAt = state.clock - SEASON_EVERY end

-- For the checks outside the game.
function ns.EffectsState()
	local out = { turn = state.turn, drift = state.drift, light = state.light, fading = state.fade ~= nil,
		sheen = sheen and sheen:IsShown() or false, ping = ping and ping:IsShown() or false,
		maelstrom = maelstrom ~= nil, moving = maelstrom ~= nil and maelstrom.Moved ~= nil,
		sky = sky and BANDS * ROWS or 0, tops = sky and #sky - BANDS * ROWS or 0,
		layers = #LAYERS, air = state.air,
		aged = state.aged or 0, season = state.season, frost = frost and frost:IsShown() or false, glint = state.glint or false,
		closing = state.closing }
	return out
end
