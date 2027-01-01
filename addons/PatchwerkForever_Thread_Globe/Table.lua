-- Globe (Thread): the table the globe sits on (GLOBE-TABLE-BLUEPRINT.md).
--
--   the table    one painting of a bare table top, laid to cover the window whatever its shape (cut at its
--                sides, or at its top and bottom): in full screen and in a window alike
--   the mat      a square cloth mat under the globe's ring, with its own shadow on the table. It is laid by
--                the ring, a little wider than the ring's points reach, and grows with it as you zoom in
--                (only the part of it within the window is drawn)
--   its room     zoomed right out, the ring takes no more than a part of the window's height (ROOM), so the
--                mat shows round it (Globe.lua asks ns.GlobeRoom)
--   the shadow   the ring's own shadow on the mat, slid to the lower right: the light is from the upper left
--   the shade    the candle darkens the corners of the picture (Effects.lua), and the picture is a little
--                smaller than the window: eight pictures carry that shade on from the picture's edges to the
--                window's, so the table is one table and not a picture with a paler rim
--   leaning in   zooming in from the whole globe, the table's painting grows a little and darkens, as it
--                would if you leaned over the globe; what lies on the table slides away (Things.lua)
--   the light    the candle's pool, the window's light and the ring's shadow swaying are Life.lua's
--
-- Zooming in, the mat and the shadow fade out as the ring leaves the picture. Under a flat map (a city, a
-- dungeon) the table stays and the mat is put away. The pictures are our own (tools/globe_table.py, which
-- also writes TableArt.lua: how each is laid).
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks and ns.TABLE) then return end
local G = ns.G
local ART = ns.TABLE

local max, min, floor = math.max, math.min, math.floor
local FX = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\'
local ROOM = 0.95                     -- zoomed right out, the ring takes this much of the window's height at most
local MAT = 1.03                      -- the mat's side, against what the ring's picture draws from top to bottom
local GONE = { 0.5, 0.75 }            -- the mat fades out as the ring's hole grows from this to this much of the picture's longer side
local WING = 150                      -- the things lie on the table only where this much of it (points) shows beside the mat
local LEAN = { 1.05, 1.6 }            -- leaning in: from the globe this many times its smallest, to this many
local GROW, DARK = 0.15, 0.22         -- leant right in, the table's painting is this much larger and this much darker
local EDGE = 0.5 / 256                -- half of the outermost pixel of the candle's shade (parts of its picture): all one shade
local QUIET = { 0.60, 0.58, 0.66 }      -- the mat is laid this much darker than it is painted: its gold cord must not outshine the globe
local PLAIN = { 0.02, 0.02, 0.04, 0.92 }      -- the window's background without the table

local function On(key) return ns.Get(key) and true or false end

local mat, shadow, rim
local state = { on = false, painted = false }

---------------------------------------------------------------------------
-- The ring's room
---------------------------------------------------------------------------
-- How many points the ring's picture may take from top to bottom, or nothing: asked by Globe.lua whenever
-- the picture's size is worked out.
function ns.GlobeRoom()
	if not On('globeTable') then return nil end
	local window = G.Frames()
	local h = window and window:GetHeight()
	return h and ROOM * h or nil
end

---------------------------------------------------------------------------
-- The pictures
---------------------------------------------------------------------------
local function Build()
	if mat then return true end
	local window = G.Frames()
	if not window then return false end
	mat = window:CreateTexture(nil, 'BACKGROUND', nil, 2)
	mat:SetTexture(ART.mat.file)
	mat:SetVertexColor(QUIET[1], QUIET[2], QUIET[3])
	mat:Hide()
	if ART.ring then
		shadow = window:CreateTexture(nil, 'BACKGROUND', nil, 3)
		shadow:SetTexture(ART.ring.file)
		shadow:Hide()
	end
	rim = {}
	for i = 1, 8 do
		local t = window:CreateTexture(nil, 'BACKGROUND', nil, 7)          -- (over the lights on the table: Life.lua)
		t:SetTexture(FX .. 'light')
		t:Hide()
		rim[i] = t
	end
	return true
end

-- The table's painting on the window's background, cut to the window's shape about its middle; or the
-- plain dark background again.
local function Cover()
	local back = G.Back()
	local window = G.Frames()
	if not back then return end
	if state.on then
		if not state.painted then
			state.painted = true
			back:SetTexture(ART.table.file)
			back:SetVertexColor(1, 1, 1, 1)
		end
		local w, h = window:GetWidth(), window:GetHeight()
		local lean = floor((state.lean or 0) * 40 + 0.5) / 40
		if w == state.w and h == state.h and lean == state.leant then return end
		state.w, state.h, state.leant = w, h, lean
		local shape, u, v = ART.table.shape, 1, 1
		if w / h >= shape then v = shape * h / w else u = w / (shape * h) end
		state.u, state.v = u, v
		-- (leaning in: less of the painting is shown, about its middle, and it is darker)
		local k = 1 / (1 + GROW * lean)
		back:SetTexCoord((1 - u * k) / 2, (1 + u * k) / 2, (1 - v * k) / 2, (1 + v * k) / 2)
		local light = 1 - DARK * lean
		back:SetVertexColor(light, light, light, 1)
	elseif state.painted then
		state.painted, state.w, state.h, state.leant = false, nil, nil, nil
		back:SetVertexColor(1, 1, 1, 1)
		back:SetColorTexture(PLAIN[1], PLAIN[2], PLAIN[3], PLAIN[4])
		back:SetTexCoord(0, 1, 0, 1)
	end
end

-- The candle's shade carried on to the window's edges: the window less the picture is eight boxes (three
-- across by three down, without the middle one), each showing the shade's outermost pixels beside it,
-- drawn out as far as the window goes.
local function Rim()
	local window = G.Frames()
	local ww, wh = window:GetWidth(), window:GetHeight()
	local vw, vh = G.Size()
	if ww == state.rimW and wh == state.rimH and vw == state.rimVW and vh == state.rimVH then return end
	state.rimW, state.rimH, state.rimVW, state.rimVH = ww, wh, vw, vh
	state.rimAlpha = nil              -- (shown again by the next frame, with the candle as it is then)
	local l, t = G.EDGE_LEFT, G.EDGE_TOP
	-- (each: where it begins, how long it is, and the part of the shade's picture across it)
	local across = { { 0, l, 0, EDGE }, { l, vw, 0, 1 }, { l + vw, ww - l - vw, 1 - EDGE, 1 } }
	local down = { { 0, t, 0, EDGE }, { t, vh, 0, 1 }, { t + vh, wh - t - vh, 1 - EDGE, 1 } }
	local n = 0
	for i = 1, 3 do
		for j = 1, 3 do
			if not (i == 2 and j == 2) then
				n = n + 1
				local tex, x, y = rim[n], across[i], down[j]
				tex.fits = x[2] > 0.5 and y[2] > 0.5
				if tex.fits then
					tex:ClearAllPoints()
					tex:SetPoint('TOPLEFT', window, 'TOPLEFT', x[1], -y[1])
					tex:SetSize(x[2], y[2])
					tex:SetTexCoord(x[3], x[4], y[3], y[4])
				else
					tex:Hide()
				end
			end
		end
	end
end

---------------------------------------------------------------------------
-- Laying it out
---------------------------------------------------------------------------
-- A square picture laid with its middle x to the right of and y above the globe's middle, `size` points on
-- a side: only as much of it as lies within the window is drawn (zoomed in, the mat is far larger than the
-- window, and a picture is not cut off at its window's edge by itself). False when none of it does.
local function Laid(tex, x, y, size, alpha)
	local window = G.Frames()
	local ww, wh = window:GetWidth(), window:GetHeight()
	local vw, vh = G.Size()
	-- (in the window, from its upper left corner, down being more: the globe's middle is the picture's, lifted)
	local left = G.EDGE_LEFT + vw / 2 + x - size / 2
	local top = G.EDGE_TOP + vh / 2 - G.Lift() - y - size / 2
	local x0, x1 = max(0, left), min(ww, left + size)
	local y0, y1 = max(0, top), min(wh, top + size)
	if x1 - x0 < 0.5 or y1 - y0 < 0.5 then
		tex:Hide()
		return false
	end
	tex:ClearAllPoints()
	tex:SetPoint('TOPLEFT', window, 'TOPLEFT', x0, -y0)
	tex:SetSize(x1 - x0, y1 - y0)
	tex:SetTexCoord((x0 - left) / size, (x1 - left) / size, (y0 - top) / size, (y1 - top) / size)
	tex:SetAlpha(alpha)
	tex:Show()
	tex.w, tex.h = x1 - x0, y1 - y0
	return true
end

local function Lay()
	if not Build() then return end
	local on = On('globeTable')
	if on ~= state.on then
		state.on = on
		state.rimAlpha = nil
	end
	state.lean = on and G.Smooth(LEAN[1], LEAN[2], G.look.r / G.Least()) or 0
	Cover()
	if on then Rim() end
	local flat = ns.FlatOn and ns.FlatOn()
	local side, R = G.RingSide()
	local vw, vh = G.Size()
	-- the mat and the ring's shadow, while the ring is in the picture
	local show = 0
	if on and not flat and side and R then
		local most = max(vw, vh)
		show = 1 - G.Smooth(most * GONE[1], most * GONE[2], R.inner * side)
	end
	state.mat, state.show, state.box = nil, show, nil
	local laid = false
	if show > 0.01 then
		-- (the middle of what the ring's picture draws: across, its picture's middle; down, between its top and bottom)
		local m = (R.bottom - R.top) * side * MAT / ART.mat.part
		laid = Laid(mat, (0.5 - R.cx) * side, (R.cy - (R.top + R.bottom) / 2) * side, m, show)
		state.mat, state.box = m * ART.mat.part, laid and { mat.w, mat.h } or nil
		if shadow then
			local s = ART.ring
			local sway = state.sway
			state.shade = { (0.5 - R.cx + s.slide[1]) * side, (R.cy - 0.5 + s.slide[2]) * side, side * s.scale, show }
			Laid(shadow, state.shade[1] + (sway and sway[1] or 0), state.shade[2] + (sway and sway[2] or 0), side * s.scale, show)
		end
	end
	if not laid then
		mat:Hide()
		if shadow then shadow:Hide() end
		state.shade = nil
	end
	-- how much of the table shows at each side of the mat with the whole globe in view (the things lie there)
	local wing = 0
	if on and not flat and side and R then
		local least = side * G.Least() / G.look.r
		wing = (vw - (R.bottom - R.top) * least * MAT) / 2
	end
	state.wing = wing
end

-- For Things.lua: how wide the table is at each side of the mat (nothing with the table off or under a flat
-- map), the least that holds anything, and how far you have leant in (0 with the whole globe in view, to 1).
function ns.TableWing() return state.wing or 0, WING, state.lean or 0 end

-- For Life.lua: the ring's shadow sways with the candle's flame, so many points right and up of where it lies.
function ns.TableSway(x, y)
	local was = state.sway
	if (was and was[1] or 0) == x and (was and was[2] or 0) == y then return end
	state.sway = (x ~= 0 or y ~= 0) and { x, y } or nil
	local s = state.shade
	if s and shadow then Laid(shadow, s[1] + x, s[2] + y, s[3], s[4]) end
end

ns.GlobeOn('place', Lay)
ns.GlobeOn('show', Lay)
ns.GlobeOn('paint', Lay)

-- The shade follows the candle: as dark as it is now, and in its colour.
ns.GlobeOn('frame', function()
	if not rim then return end
	local a, r, g, b
	if state.on and ns.CandleLight then a, r, g, b = ns.CandleLight() end
	a = a or 0
	if a == state.rimAlpha and r == state.rimR and g == state.rimG and b == state.rimB then return end
	state.rimAlpha, state.rimR, state.rimG, state.rimB = a, r, g, b
	for i = 1, 8 do
		local t = rim[i]
		if a > 0 and t.fits then
			t:SetAlpha(a)
			t:SetVertexColor(r or 1, g or 1, b or 1)
			if not t:IsShown() then t:Show() end
		elseif t:IsShown() then
			t:Hide()
		end
	end
end)

-- The table on or off: the ring's room changes with it.
ns.OnSetting(function(key)
	if key == 'globeTable' then G.Resized() end
end)

-- Who had Desk In Full Screen off (the setting before 1.6.0) keeps the table off.
function ns.TableCarry()
	local kept = ns.Kept().settings
	if type(kept) == 'table' and kept.globeDesk ~= nil then
		if kept.globeDesk == false and kept.globeTable == nil then kept.globeTable = false end
		kept.globeDesk = nil
	end
end
ns.On('ADDON_LOADED', function(loaded)
	if loaded == ADDON then ns.TableCarry() end
end)

-- For the checks outside the game.
function ns.TableState()
	local lit = 0
	for i = 1, 8 do
		if rim and rim[i]:IsShown() then lit = lit + 1 end
	end
	return { on = state.on, painted = state.painted, u = state.u, v = state.v, mat = state.mat, box = state.box, show = state.show,
		shadow = shadow and shadow:IsShown() or false, wing = state.wing, lean = state.lean, rim = lit, rimAlpha = state.rimAlpha,
		sway = state.sway,
		room = ns.GlobeRoom() }
end
