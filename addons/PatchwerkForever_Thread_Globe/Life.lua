-- Globe (Thread): light and life on the table (GLOBE-TABLE-BLUEPRINT.md, milestone T4).
--
--   the candle    stands in the candlestick of the study, the scene in the board's upper left corner
--                 (Things.lua lays the scene and takes the clicks). It lights itself when night falls where you are
--                 and goes out when day breaks; a click lights it or puts it out until then. It burns down as
--                 you play today, three hours to its stub: its top and its foot are kept, and what is between
--                 them is pressed together.
--   its light     a warm pool on the table round the flame, in the season's colour, added to what is under
--                 it. It catches with a small flare and goes out with a wisp of smoke.
--   the window    by day the light of a leaded window lies slantwise on the table from the upper left; by
--                 night it is the moon's, faint and blue, and the table and the mat are darker, so the
--                 candle's pool shows; the scenes are darker too, the study less so by its candle. Dusk
--                 and dawn take twenty seconds.
--   what moves    twelve times a second: the flame's sixteen frames, the pool's flicker, the ring's shadow
--                 swaying with it, and a dozen specks of dust drifting in the light at the left of the
--                 mat. Not with Reduce Motion, nor with Moving Sea, Sky And Candle off, nor leant right in.
--   opening       with Animate Opening And Closing, the candle catches as the window opens
--
-- All of it is under Candlelight, with the table on. Nothing here is an animation of the game's: what moves
-- is given its next place or its next part of a picture on the one tick, which costs next to nothing (the
-- drawing numbers show it as `table`). The pictures are drawn by tools/globe_table.py (TableArt.lua:
-- ns.TABLE.light), all but the candle, which may be painted.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.TABLE and ns.TABLE.light and ns.TableWing and ns.SceneDress and ns.SceneSpot) then return end
local G = ns.G
local ART = ns.TABLE
local L = ART.light
local AT, SCENE = L.candle.at, L.candle.scene       -- where the candle's foot stands, and in which scene (Things.lua)
if not (AT and SCENE and ART.scenes and ART.scenes[SCENE]) then return end

local sin, cos, max, min, floor, pi, random = math.sin, math.cos, math.max, math.min, math.floor, math.pi, math.random
local TICK = 1 / 12                   -- seconds between two steps of what moves
local POOL = 2.4                      -- the candle's pool is this wide, against its scene's side
local POOL_ALPHA = 0.60               -- and this much of it is added at its middle (the shade at the corners lies over it)
local WARM = { 1, 0.80, 0.50 }        -- the candle's light
local DAY = { 0.20, 1, 0.96, 0.84 }   -- the window's light by day: how much is added, and its colour
local MOON = { 0.05, 0.55, 0.68, 1 }  -- and by night
local NIGHT = { 0.30, 0.02, 0.03, 0.08 }      -- by night the table and the mat are this much darker, toward this colour
local LEAN_DIM = 0.25                 -- leant right in, the lights on the table are this much fainter
local TURN = 20                       -- seconds dusk and dawn take
local CATCH = 0.5                     -- seconds the candle takes to catch or to go out
local FLARE = 0.8                     -- seconds its flare lasts as it catches
local BURN = 3 * 3600                 -- seconds of play today in which the candle burns down to its stub
local SWAY = 1.5                      -- the ring's shadow sways this far with the flame (points)
local GLOW = 0.40                     -- the glow round the flame
local DUST = 12                       -- specks of dust
local DUST_ALPHA = 0.35
local DUST_ROUND = 260                -- by night they drift within this far of the flame (points on a 1080 screen)
local SMOKE = 1.6                     -- seconds the wisp of a candle put out lasts
local EPS = 0.002                     -- a frame of the flame is shown a little within its edges

local state = { lit = 0, day = 1, flare = 0, frame = 0, flicker = 0, since = 0, looked = 0, clock = 0, cost = 0,
	stamp = GetTime and GetTime() or 0 }
local pool, daylight, dusk            -- the lights on the table and the night's dark (the window's pictures)
local air, specks                     -- the dust, over the picture
local candle                          -- on the frame over its scene's icons: the candle's three pieces, the flame, its glow, the smoke

local function On(key) return ns.Get(key) and true or false end
-- Whether there is light on the table at all, and whether what moves does.
local function Lit() return On('globeTable') and On('globeFxLight') end
local function Moves() return On('globeTableMove') and not ns.Still() end

---------------------------------------------------------------------------
-- Night and day, and the candle's height
---------------------------------------------------------------------------
local function Night()
	if not ns.DayTime then return false end
	local day = ns.DayTime()
	return not day
end

-- The hour looked at: when day turns to night or night to day, the candle follows the clock again.
local function Look()
	local night = Night()
	if state.night ~= nil and night ~= state.night then state.hand = nil end
	state.night = night
end

-- Whether the candle is to burn: by night, or as your click left it.
local function Wanted()
	if not Lit() then return false end
	if state.hand ~= nil then return state.hand end
	return state.night and true or false
end

-- The seconds you have played today, kept with the globe's other things (so a reload does not make the
-- candle whole again): counted on from the last look, in this session.
local function Burnt()
	local kept = ns.Kept()
	local say = rawget(_G, 'date')
	local today = type(say) == 'function' and say('%Y%m%d') or ''
	local c = kept.candle
	if type(c) ~= 'table' or c.day ~= today then
		c = { day = today, burnt = 0 }
		kept.candle = c
	end
	local now = GetTime and GetTime() or 0
	c.burnt = (tonumber(c.burnt) or 0) + max(0, now - state.stamp)
	state.stamp = now
	return c.burnt
end

-- How much of its whole height the candle has now.
local function Height()
	local least = L.candle.least
	local k = max(least, 1 - (1 - least) * Burnt() / BURN)
	return floor(k * 200 + 0.5) / 200
end

---------------------------------------------------------------------------
-- Where the candle stands
---------------------------------------------------------------------------
-- The candle in its scene, S points on a side: where its foot stands (from the scene's left and from its
-- top), its width, how high its top, its middle and its foot are drawn, and how high over its foot the
-- flame's foot is.
local function Candle(S)
	local c = L.candle
	local w = c.wide * S
	local whole = w / c.shape
	local top, foot = c.top * whole, c.foot * whole
	local mid = max(0.5, ((state.height or 1) - c.top - c.foot) * whole)
	return AT[1] * S, AT[2] * S, w, top, mid, foot, foot + mid + top - c.wick * whole
end

-- The flame's foot in the window, from its left and from its top, and its scene's size: where the scene
-- lies, or would lie (the light is there whether or not the scene is).
local function Spot()
	local x, y, S = ns.SceneSpot(SCENE, AT[1], AT[2])
	if not x then return nil end
	local _, _, _, _, _, _, tip = Candle(S)
	return G.EDGE_LEFT + x, G.EDGE_TOP + y - tip, S
end

---------------------------------------------------------------------------
-- The pictures
---------------------------------------------------------------------------
local function Added(tex, file)
	tex:SetTexture(file)
	if tex.SetBlendMode then tex:SetBlendMode('ADD') end
	tex:Hide()
	return tex
end

local function Build()
	if pool then return true end
	local window, view = G.Frames()
	if not view then return false end
	-- (over the table, the mat and the ring's shadow, the night's dark first; under the shade at the window's rim)
	dusk = window:CreateTexture(nil, 'BACKGROUND', nil, 5)
	dusk:SetColorTexture(NIGHT[2], NIGHT[3], NIGHT[4], 1)
	dusk:SetAllPoints(window)
	dusk:Hide()
	daylight = Added(window:CreateTexture(nil, 'BACKGROUND', nil, 6), L.day.file)
	pool = Added(window:CreateTexture(nil, 'BACKGROUND', nil, 6), L.pool.file)
	air = CreateFrame('Frame', nil, view)
	air:SetAllPoints(view)
	air:SetFrameLevel(view:GetFrameLevel() + 6)
	specks = {}
	for i = 1, DUST do
		specks[i] = { tex = Added(air:CreateTexture(nil, 'ARTWORK'), L.pool.file) }
	end
	return true
end

-- A light laid in the window with its upper left corner at left, top and w by h large: only as much of it
-- as lies within the window is drawn (a picture is not cut off at its window's edge by itself).
local function Cut(tex, left, top, w, h, alpha)
	local window = G.Frames()
	local ww, wh = window:GetWidth(), window:GetHeight()
	local x0, x1 = max(0, left), min(ww, left + w)
	local y0, y1 = max(0, top), min(wh, top + h)
	if alpha < 0.004 or x1 - x0 < 0.5 or y1 - y0 < 0.5 then
		tex:Hide()
		return false
	end
	tex:ClearAllPoints()
	tex:SetPoint('TOPLEFT', window, 'TOPLEFT', x0, -y0)
	tex:SetSize(x1 - x0, y1 - y0)
	tex:SetTexCoord((x0 - left) / w, (x1 - left) / w, (y0 - top) / h, (y1 - top) / h)
	tex:SetAlpha(alpha)
	tex:Show()
	return true
end

-- The candle's own pictures, on the frame over its scene's icons.
local function Dressed(t)
	if candle and candle.button == t.top then return candle end
	local b, c = t.top, L.candle
	candle = { button = b, wax = {} }
	for i = 1, 3 do
		local tex = b:CreateTexture(nil, 'ARTWORK', nil, 2)
		tex:SetTexture(c.file)
		candle.wax[i] = tex
	end
	candle.wax[1]:SetTexCoord(0, 1, 0, c.top)
	candle.wax[2]:SetTexCoord(0, 1, c.top, 1 - c.foot)
	candle.wax[3]:SetTexCoord(0, 1, 1 - c.foot, 1)
	candle.glow = Added(b:CreateTexture(nil, 'ARTWORK', nil, 3), L.pool.file)
	candle.flame = b:CreateTexture(nil, 'ARTWORK', nil, 4)
	candle.flame:SetTexture(L.flame.file)
	candle.flame:Hide()
	candle.smoke = b:CreateTexture(nil, 'ARTWORK', nil, 5)
	candle.smoke:SetTexture(L.smoke.file)
	candle.smoke:Hide()
	return candle
end

-- The candle stood in its stick as the stick lies now, as high as it has burnt down to.
local function Stand()
	local t = state.thing
	if not (t and t.size) then return end
	local c = Dressed(t)
	local b = t.top
	local fx, fy, w, top, mid, foot, tip = Candle(t.size)
	-- (from the scene's upper left corner: its foot is fy down, and what stands on it is so much less)
	local at = -fy
	tip = tip - fy
	state.wax = { top, mid, foot, w }
	for i, high in ipairs({ foot, mid, top }) do
		local tex = c.wax[4 - i]
		tex:ClearAllPoints()
		tex:SetPoint('BOTTOM', b, 'TOPLEFT', fx, at)
		tex:SetSize(w, high)
		at = at + high
	end
	local fw = L.flame.wide * t.size
	local fh = fw / L.flame.shape
	c.fx, c.tip, c.fw, c.fh = fx, tip, fw, fh
	c.flame:ClearAllPoints()
	c.flame:SetPoint('BOTTOM', b, 'TOPLEFT', fx, tip - (1 - L.flame.foot) * fh)
	c.flame:SetSize(fw, fh)
	c.glow:ClearAllPoints()
	c.glow:SetPoint('CENTER', b, 'TOPLEFT', fx, tip + 0.35 * fh)
	c.glow:SetSize(4 * fw, 4 * fw)
end

---------------------------------------------------------------------------
-- The lights as they are now
---------------------------------------------------------------------------
-- The season's colour (Effects.lua), or none.
local function Tint()
	if ns.CandleLight then
		local a, r, g, b = ns.CandleLight()
		if a and r then return r, g, b end
	end
	return 1, 1, 1
end

local function Flame()
	local c = candle
	if not c then return end
	local lit = state.lit
	if lit > 0.01 then
		local n = state.frame
		if n ~= c.shown then
			c.shown = n
			local f = L.flame
			local col, row = n % f.across, floor(n / f.across)
			c.flame:SetTexCoord(col / f.across + EPS, (col + 1) / f.across - EPS, row / f.down + EPS, (row + 1) / f.down - EPS)
		end
		c.flame:SetAlpha(min(1, lit * 1.5))
		c.flame:Show()
		local r, g, b = Tint()
		c.glow:SetVertexColor(WARM[1] * r, WARM[2] * g, WARM[3] * b)
		c.glow:SetAlpha(max(0, min(1, GLOW * lit * (1 + 0.15 * state.flicker) + 0.4 * state.flare * lit)))
		c.glow:Show()
	else
		c.flame:Hide()
		c.glow:Hide()
	end
end

local function Lights()
	if not Build() then return end
	local window = G.Frames()
	local on = Lit()
	local _, _, lean = ns.TableWing()
	local dim = 1 - LEAN_DIM * lean
	-- the window's light, from the window's upper left corner, as large as the window is high
	local wh = window:GetHeight()
	local day = state.day
	-- (and the night's dark over the whole table)
	state.dusk = on and NIGHT[1] * (1 - day) or 0
	if state.dusk > 0.004 then
		dusk:SetAlpha(state.dusk)
		dusk:Show()
	else
		dusk:Hide()
	end
	state.window = on and (DAY[1] * day + MOON[1] * (1 - day)) * dim or 0
	if Cut(daylight, 0, 0, wh, wh, state.window) then
		daylight:SetVertexColor(MOON[2] + (DAY[2] - MOON[2]) * day, MOON[3] + (DAY[3] - MOON[3]) * day, MOON[4] + (DAY[4] - MOON[4]) * day)
	end
	-- the candle's pool, round the flame
	state.pool = nil
	local x, y, S = Spot()
	local lit = on and x and state.lit or 0
	if lit > 0 then
		local size = POOL * S * (1 + 0.015 * state.flicker + 0.1 * state.flare)
		local alpha = min(1, POOL_ALPHA * lit * (1 + 0.08 * state.flicker + 0.6 * state.flare) * dim)
		if Cut(pool, x - size / 2, y - size / 2, size, size, alpha) then
			local r, g, b = Tint()
			pool:SetVertexColor(WARM[1] * r, WARM[2] * g, WARM[3] * b)
			state.pool = { x, y, size, alpha }
		end
	else
		pool:Hide()
	end
	-- (the scenes are darker by night, and the candle's own is lit by it)
	if ns.ScenesLight then ns.ScenesLight(on and day or 1, lit, state.flicker, SCENE) end
	-- (and so are the window's gold and stone, by less: Fittings.lua)
	if ns.FittingsLight then ns.FittingsLight(on and day or 1) end
end

-- Things.lua lays the candle's scene; the candle goes with it, and its light.
ns.SceneDress[SCENE] = function(t)
	state.thing = t
	if not state.height then state.height = Height() end
	Stand()
	Flame()
	Lights()
end

---------------------------------------------------------------------------
-- What moves
---------------------------------------------------------------------------
-- Dust in the light at the left of the mat: by day under the window's light, by night round the flame.
-- Each speck drifts down and to the right, comes up and fades, and begins again somewhere else.
local function Dust(dt)
	if not specks then return end
	local wing, least, lean = ns.TableWing()
	local light = max(state.day * 0.8, state.lit)
	local on = dt and Lit() and wing >= least and lean < 0.98 and light > 0.05
		and not (ns.FlatOn and ns.FlatOn()) and not (ns.PhotoOn and ns.PhotoOn())
	if not on then
		if state.dust then
			state.dust = nil
			for _, s in ipairs(specks) do
				s.tex:Hide()
				s.life = nil
			end
		end
		return
	end
	state.dust = 0
	local _, vh = G.Size()
	local fx, fy, S = Spot()
	local scale = S and S / 400 or 1
	local byCandle = fx and state.lit > state.day
	local r, g, b = 1, 0.96, 0.84
	if byCandle then r, g, b = WARM[1], WARM[2] + 0.08, WARM[3] + 0.15 end
	for i, s in ipairs(specks) do
		if not s.life or s.age >= s.life then
			local first = not s.life
			if byCandle then
				local a, d = random() * 2 * pi, (0.15 + 0.85 * random()) * DUST_ROUND * scale
				s.x, s.y = fx - G.EDGE_LEFT + d * cos(a), fy - G.EDGE_TOP + d * sin(a)
			else
				s.x, s.y = random() * wing, random() * vh * 0.7
			end
			s.vx, s.vy = (3 + 6 * random()) * scale, (2 + 5 * random()) * scale
			s.size = (2 + 3 * random()) * scale
			s.life = 5 + 7 * random()
			s.age = first and random() * s.life or 0     -- (the first time, each somewhere in its life: they do not all begin at once)
			s.tex:SetSize(s.size, s.size)
			s.tex:SetVertexColor(r, g, b)
		end
		s.age = s.age + dt
		s.x = s.x + s.vx * dt + 0.3 * sin(state.clock * 0.7 + i)
		s.y = s.y + s.vy * dt
		if s.x < 0 or s.x > wing or s.y < 0 or s.y > vh then
			-- (off the table beside the mat: it begins again)
			s.age = s.life
			s.tex:Hide()
		else
			s.tex:ClearAllPoints()
			s.tex:SetPoint('CENTER', air, 'TOPLEFT', s.x, -s.y)
			s.tex:SetAlpha(max(0, DUST_ALPHA * light * (1 - lean) * sin(pi * min(1, s.age / s.life))))
			s.tex:Show()
			state.dust = state.dust + 1
		end
	end
end

-- The wisp of a candle put out: it rises from the wick, widens and thins.
local function Smoke(dt)
	local c = candle
	if not (c and state.smoke) then return end
	state.smoke = state.smoke + dt / SMOKE
	local k = state.smoke
	if k >= 1 or not c.fx then
		state.smoke = nil
		c.smoke:Hide()
		return
	end
	local w = c.fw * (1.2 + 0.8 * k)
	c.smoke:ClearAllPoints()
	c.smoke:SetPoint('BOTTOM', c.button, 'TOPLEFT', c.fx, c.tip + c.fh * 0.5 * k)
	c.smoke:SetSize(w, 2 * w)
	c.smoke:SetAlpha(0.6 * (1 - k))
	c.smoke:Show()
end

local function Tick(dt)
	local t = state.clock
	state.frame = (state.frame + 1) % (L.flame.across * L.flame.down)
	local f = sin(t * 7.3) * 0.5 + sin(t * 13.1 + 1) * 0.3 + sin(t * 3.7 + 2) * 0.2
	state.flicker = f
	ns.TableSway(SWAY * f * state.lit, SWAY * 0.6 * sin(t * 5.1 + 0.7) * state.lit)
	Dust(dt)
	Smoke(dt)
end

-- Everything that moves put to rest: a steady flame, no dust.
local function Rest()
	state.frame, state.flicker = 0, 0
	ns.TableSway(0, 0)
	Dust(nil)
	state.smoke = nil
	if candle then candle.smoke:Hide() end
end

ns.GlobeOn('frame', function(elapsed)
	if not pool then return end
	local began = debugprofilestop and debugprofilestop()
	elapsed = elapsed or 0
	state.clock = state.clock + elapsed
	local changed = false
	-- the hour, and how far the candle has burnt down, once a second
	state.looked = state.looked + elapsed
	if state.looked >= 1 then
		state.looked = 0
		Look()
		local high = Height()
		if high ~= state.height then
			state.height = high
			Stand()
			changed = true
		end
	end
	local still = ns.Still()
	-- the candle catching, or going out
	local want = Wanted()
	if want ~= state.want then
		state.want = want
		if Moves() then
			if want then state.flare = 1 else state.smoke = 0 end
		end
	end
	local to = want and 1 or 0
	if state.lit ~= to then
		local step = still and 1 or elapsed / CATCH
		state.lit = to > state.lit and min(to, state.lit + step) or max(to, state.lit - step)
		changed = true
	end
	if state.flare > 0 then
		state.flare = max(0, state.flare - elapsed / FLARE)
		changed = true
	end
	-- dusk and dawn
	to = state.night and 0 or 1
	if state.day ~= to then
		local step = still and 1 or elapsed / TURN
		state.day = to > state.day and min(to, state.day + step) or max(to, state.day - step)
		changed = true
	end
	-- what moves, twelve times a second
	state.since = state.since + elapsed
	if state.since >= TICK then
		local dt = min(state.since, 0.25)
		state.since = 0
		local _, _, lean = ns.TableWing()
		local moving = Moves() and Lit() and lean < 0.98
		if moving then
			Tick(dt)
			changed = true
		elseif state.moving then
			Rest()
			changed = true
		end
		state.moving = moving
	end
	if changed then
		Lights()
		Flame()
	end
	if began then state.cost = state.cost + ((debugprofilestop() - began) - state.cost) * 0.05 end
end)

---------------------------------------------------------------------------
-- Opening, laying out, settings
---------------------------------------------------------------------------
ns.GlobeOn('show', function()
	if not Build() then return end
	state.night = Night()
	state.height = Height()
	local want = Wanted()
	state.want = want
	state.day = state.night and 0 or 1
	state.smoke, state.flare = nil, 0
	if candle then candle.smoke:Hide() end
	if want and On('globeFxOpen') and Moves() then
		-- (the candle catches as the window opens)
		state.lit, state.flare = 0, 1
	else
		state.lit = want and 1 or 0
	end
	Stand()
	Lights()
	Flame()
end)
ns.GlobeOn('place', Lights)
ns.GlobeOn('paint', Lights)

ns.OnSetting(function(key)
	if key == 'globeFxLight' and not On(key) then state.hand = nil end
	if (key == 'globeFxLight' or key == 'globeTable' or key == 'globeFxMove' or key == 'globeStill') and pool and G.Frames() then
		Lights()
		Flame()
	end
end)

-- The candle clicked: lit, or put out, until day next turns to night or night to day. With Candlelight
-- off there is no light on the table at all, so a click turns that on.
function ns.CandleClick()
	if not On('globeFxLight') then
		state.hand = true
		ns.Set('globeFxLight', true)
	else
		state.hand = not Wanted()
	end
	local burns = state.hand
	-- (as the clock would have it anyway: nothing of yours to keep)
	if state.hand == (state.night and true or false) then state.hand = nil end
	if ns.TableSound then ns.TableSound(burns and 'light' or 'snuff') end
end

-- What its tooltip says.
function ns.CandleWords()
	if Wanted() then return 'Click to put it out. It lights itself at night.' end
	return 'Click to light it. It lights itself at night.'
end

-- For Effects.lua: how much the candle burns (0 out, 1 lit), so nothing flickers while it is out; nothing
-- where there is no table, and the candlelight is as it was.
function ns.CandleFlame()
	if not On('globeTable') then return nil end
	return state.lit
end

-- For the drawing numbers: what a frame of this costs, in milliseconds.
function ns.TableCost() return state.cost end

if ns.On then
	ns.On('PLAYER_LOGOUT', function() Burnt() end)
end

-- For the checks outside the game.
function ns.LifeState()
	local c = candle
	return { lit = state.lit, want = state.want, day = state.day, night = state.night, hand = state.hand, height = state.height,
		frame = state.frame, flicker = state.flicker, flare = state.flare, moving = state.moving or false,
		pool = state.pool, poolShown = pool and pool:IsShown() or false,
		daylight = daylight and daylight:IsShown() and state.window or 0,
		dust = state.dust or 0, smoke = state.smoke ~= nil, dusk = dusk and dusk:IsShown() and state.dusk or 0,
		flame = c and c.flame:IsShown() or false, wax = state.wax,
		cost = state.cost }
end
