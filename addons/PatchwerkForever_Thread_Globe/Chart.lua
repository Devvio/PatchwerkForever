-- Globe (Thread): the furniture of a chart.
--
--   chart lines   the parallels and meridians every 15 degrees in faint ink, the equator dashed, and from
--                 the compass rose a fan of rhumb lines across the open sea, as on an old sea chart; gone
--                 as you zoom in to a zone (Chart Lines)
--   the tide      a second set of ripple lines off every coast, breathing slowly in and out while the
--                 world or a continent is in view (with Moving Sea, Sky And Candle)
--   scale bar     a checkered bar at the lower left, as long as a round number of yards, with how long it
--                 takes on foot (Scale Bar); not while the whole globe is in view, where it would not hold
--   cartouche     once a zone or a continent fills the picture, an ink frame in its upper left corner holds
--                 its name, its levels, how much of it you have discovered, and an arrow to the north. With
--                 Spoken Places installed, its lore too: the first lines in the frame, the whole of it when
--                 you point at the frame, and Read Aloud where Spoken has a voice for it. The lore is Spoken
--                 Places' own (from warcraft.wiki.gg, CC BY-SA 4.0), read from it where it is installed: none
--                 of it is in this addon
--   hour circle   a small brass dial at the top of the ring, its hand at the game's time (Clock On The Ring);
--                 point at it for the time, day or night as the game has it, and the weather where you are
--
-- The pictures are our own (tools/globe_more.py).
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks

local sin, cos, floor, min, max, abs, pi = math.sin, math.cos, math.floor, math.min, math.max, math.abs, math.pi
local asin, atan2 = math.asin, math.atan2 or math.atan
local FX = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\'
local VIEW, SEEN = G.VIEW, G.SEEN
local CHART = 0.9                     -- how much of the chart's lines shows at most
-- zooming in, they fade out between these: their picture is the whole world in 1024 pixels, and closer in it
-- would show as broad blurred bands (the tide as a dark shadow round the coasts)
local CHART_GONE = { VIEW * 0.8, VIEW * 1.4 }
-- The tide's ripples breathe between these. They are a soft dark band round every coast, and at their
-- strongest read as the shadow of the raised land on the sea. Each piece shows as much as its colour's
-- alpha says and no other way (how far in you are, times the breath): before 1.11.1 the breath was the
-- texture's own alpha (SetAlpha) over the colour's. A client that keeps one alpha for a picture then
-- showed a piece at full strength when it was coloured (as the globe moved) and at the breath alone, a
-- fifth to a half, once the globe had come to rest and the tide breathed again: the band came with every
-- move and was gone after it. TIDE_ONE is for such a client: what was seen there while the globe moved,
-- all the time. Elsewhere the breath is what it always was.
local TIDE, TIDE_ONE = { 0.20, 0.50 }, { 0.80, 1.00 }
local TIDE_GONE = { VIEW * 0.45, VIEW * 0.8 }     -- (gone as each continent's own pictures, with their own ripples, come in)
local BREATH = 9                      -- seconds the tide takes to come in and go out
local WALK = 7                        -- yards a second on foot
local NICE = { 1, 2, 5 }              -- the scale bar is as long as one of these times a power of ten (yards)
local BAR_MOST = 130                  -- and at most this long (points)
-- the ring's band, in radii of its hole (measured on the ring's picture, from border.png): its middle, and how
-- wide it is. The hour circle sits on the band at the top, over the north point's foot.
local BAND_OUT = 1.155    -- (and its outer edge, where the north point stands on it)

local function On(key) return ns.Get(key) and true or false end

---------------------------------------------------------------------------
-- The chart's lines and the tide
---------------------------------------------------------------------------
-- (the sphere in four pieces round and two down, as the paper's age is laid)
local chart, tide
local function Sphere(file, layer)
	local list = {}
	for j = 0, 1 do
		for i = 0, 3 do
			local l0, l1 = -pi + pi / 2 * i, -pi + pi / 2 * (i + 1)
			local a0, a1 = pi / 2 - pi / 2 * j, pi / 2 - pi / 2 * (j + 1)
			list[#list + 1] = { fdid = FX .. file, layer = layer, coords = { i / 4, (i + 1) / 4, j / 2, (j + 1) / 2 },
				At = function(fu, fv)
					local lon, lat = l0 + (l1 - l0) * fu, a0 + (a1 - a0) * fv
					return { cos(lat) * cos(lon), cos(lat) * sin(lon), sin(lat) }
				end }
		end
	end
	return list
end

local state = { clock = 0, breath = TIDE[1], chart = 0, tide = 0 }

-- Does this client keep one alpha for a picture, so that the alpha given with a colour and the one given
-- by SetAlpha are the same figure? Asked of the game once, with a picture of its own that is never shown,
-- and kept with the saved data (oneAlpha), to be read afterwards.
local function OneAlpha()
	if state.one ~= nil then return state.one end
	local _, _, canvas = G.Frames()
	local t = state.asked or canvas:CreateTexture(nil, 'BACKGROUND')
	state.asked = t
	t:Hide()
	local one = false
	if type(t.GetAlpha) == 'function' then
		t:SetAlpha(0.5)
		t:SetVertexColor(1, 1, 1, 1)
		local a = t:GetAlpha()
		one = type(a) == 'number' and a > 0.75
	end
	state.one = one
	ns.Kept().oneAlpha = one
	state.breath = (one and TIDE_ONE or TIDE)[1]
	return one
end

-- Which parts of the tide's picture have a ripple in them: the picture in cells of 16 pixels, a row of
-- them to a line, four cells to a hex digit (the leftmost the highest). Written with the picture by
-- tools/globe_more.py. Most of the picture is open sea or land with nothing drawn: a piece of it with no
-- ripple in it is not drawn, so the pieces that are can be cut as finely as the land's (the ripples must
-- lie on the coasts) and are still fewer than the whole picture cut coarsely.
-- (the tide's cells)
local TIDE_CELLS = {
	'0000000000000000',
	'0000000000000000',
	'0000000000000000',
	'0000000000000000',
	'0000000000000000',
	'0000000000000000',
	'0000000000000000',
	'0000000000000000',
	'0000380000000000',
	'00003f00003c0000',
	'00007f8001fe0000',
	'00003dc001c60000',
	'000019c001ce0000',
	'000039c001fc0000',
	'000031c000ec0000',
	'0000318000cc0000',
	'0000338000ce0000',
	'0000738000cc0000',
	'0000718000cc0000',
	'0000718001fc0000',
	'00003f8001f80000',
	'00003f8100600000',
	'00001b83c0000000',
	'00000003c0000000',
	'00000003c0000000',
	'0000000180000000',
	'0000000000000000',
	'0000000000000000',
	'0000000000000000',
	'0000000000000000',
	'0000000000000000',
	'0000000000000000',
}
-- (the end of the tide's cells)
local rippled                         -- [row * cells across + column] = true
local function Rippled(u0, u1, v0, v1)
	local across, down = #(TIDE_CELLS[1] or '') * 4, #TIDE_CELLS
	if down == 0 then return true end
	if not rippled then
		rippled = {}
		for row, line in ipairs(TIDE_CELLS) do
			for i = 1, #line do
				local n = tonumber(line:sub(i, i), 16) or 15
				for bit = 0, 3 do
					if floor(n / 2 ^ (3 - bit)) % 2 == 1 then rippled[(row - 1) * across + (i - 1) * 4 + bit] = true end
				end
			end
		end
	end
	for row = floor(v0 * down + 0.001), math.ceil(v1 * down - 0.001) - 1 do
		for column = floor(u0 * across + 0.001), math.ceil(u1 * across - 0.001) - 1 do
			if rippled[row * across + column] then return true end
		end
	end
	return false
end

local function Breath()
	local tide = state.one and TIDE_ONE or TIDE
	if not (On('globeFxMove') and not ns.Still()) then return (tide[1] + tide[2]) / 2 end
	local k = 0.5 - 0.5 * cos(state.clock / BREATH * 2 * pi)
	return tide[1] + (tide[2] - tide[1]) * k
end

ns.GlobeOn('pictures', function(r, _, style)
	state.chart, state.tide = 0, 0
	if style ~= 'parchment' then return end
	if not chart then
		chart, tide = Sphere('chart', 'chart'), Sphere('tide', 'tide')
		OneAlpha()
		for _, pic in ipairs(tide) do
			-- (a piece with no ripple in it: none of it shows, 0)
			local c = pic.coords
			pic.Cut = function(fu0, fu1, fv0, fv1)
				local du, dv = c[2] - c[1], c[4] - c[3]
				return not Rippled(c[1] + du * fu0, c[1] + du * fu1, c[3] + dv * fv0, c[3] + dv * fv1) and 0 or nil
			end
		end
	end
	if On('globeChart') then
		local a = CHART * (1 - G.Smooth(CHART_GONE[1], CHART_GONE[2], r))
		if a >= 0.02 then
			state.chart = a
			for _, pic in ipairs(chart) do G.Draw(pic, r, a, false) end
		end
	end
	local a = On('globeTide') and (1 - G.Smooth(TIDE_GONE[1], TIDE_GONE[2], r)) or 0
	if a >= 0.02 then
		state.tide = a
		-- (each piece at the breath the tide is at: in its colour, as all of how much it shows is)
		for _, pic in ipairs(tide) do G.Draw(pic, r, a * state.breath, false) end
	end
end)

-- (the tide breathes by its pieces' colour: nothing is drawn again for it)
local function Breathe(p, alpha)
	if p.tex then G.Shade(p, alpha) end
	if p.kids then
		for i = 1, 4 do Breathe(p.kids[i], alpha) end
	end
end

---------------------------------------------------------------------------
-- The scale bar
---------------------------------------------------------------------------
local bar
local function Bar()
	if bar then return bar end
	local _, view = G.Frames()
	bar = CreateFrame('Frame', nil, view)
	bar:SetSize(BAR_MOST + 4, 30)
	bar:SetPoint('BOTTOMLEFT', view, 'BOTTOMLEFT', 10, 8)
	bar:SetFrameLevel(view:GetFrameLevel() + 6)
	bar.cells = {}
	for i = 1, 4 do
		local t = bar:CreateTexture(nil, 'OVERLAY')
		t:SetHeight(5)
		bar.cells[i] = t
	end
	bar.edge = bar:CreateTexture(nil, 'ARTWORK')
	bar.edge:SetColorTexture(0.12, 0.08, 0.04, 0.9)
	bar.text = bar:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	ns.GlobeText(bar.text, 'Fonts\\FRIZQT__.TTF', 10)
	bar.text:SetPoint('BOTTOMLEFT', bar, 'BOTTOMLEFT', 0, 9)
	bar.text:SetJustifyH('LEFT')
	return bar
end

-- A round number of yards that is about as long as most points at the middle of the picture.
local function Round(perYard)
	local best = 1
	local power = 1
	while power < 1e6 do
		for _, n in ipairs(NICE) do
			if n * power * perYard <= BAR_MOST then best = n * power end
		end
		power = power * 10
	end
	return best
end

local function PaintBar(r)
	local flat = ns.FlatOn and ns.FlatOn()
	-- (a flat map says its own scale, where it is known)
	local perYard = flat and ns.FlatYard()
	local show = On('globeScale') and (perYard or not flat and G.Basis() and r > G.Least() * 1.6)
	if not show then
		if bar then bar:Hide() end
		state.bar = nil
		return
	end
	local b = Bar()
	perYard = perYard or Marks.PointsAYard(r)
	local yards = Round(perYard)
	local length = yards * perYard
	for i, t in ipairs(b.cells) do
		t:ClearAllPoints()
		t:SetPoint('BOTTOMLEFT', b, 'BOTTOMLEFT', 2 + (i - 1) * length / 4, 2)
		t:SetWidth(max(1, length / 4))
		if i % 2 == 1 then t:SetColorTexture(0.16, 0.10, 0.05, 0.95) else t:SetColorTexture(0.92, 0.85, 0.66, 0.95) end
	end
	b.edge:ClearAllPoints()
	b.edge:SetPoint('BOTTOMLEFT', b, 'BOTTOMLEFT', 1, 1)
	b.edge:SetSize(length + 2, 7)
	local minutes = yards / WALK / 60
	local walk
	if minutes < 1 then
		walk = ('%d sec on foot'):format(max(1, floor(yards / WALK + 0.5)))
	elseif minutes < 90 then
		walk = ('%d min on foot'):format(floor(minutes + 0.5))
	else
		walk = ('%.1f hours on foot'):format(minutes / 60)
	end
	local _, view = G.Frames()
	-- (its words measured only when they, or the room for them, are others)
	local vw, scale, said = view:GetWidth(), ns.TextScale(), b.said or {}
	if said[1] ~= yards or said[2] ~= vw or said[3] ~= scale then
		b.text:SetText(('%s yards, %s'):format(ns.Grouped(yards), walk))
		if ns.TextWide(b.text) > 0.4 * vw then b.text:SetText(ns.Grouped(yards) .. ' yards') end
		b.said = { yards, vw, scale, ns.TextWide(b.text) }
	end
	-- (over the coordinates where it would run into them)
	local wide, high = ns.CoordsBox()
	local up = max(length, b.said[4]) + 22 > (vw - wide) / 2 and high or 0
	if up ~= b.up then
		b.up = up
		b:ClearAllPoints()
		b:SetPoint('BOTTOMLEFT', view, 'BOTTOMLEFT', 10, 8 + up)
	end
	b:Show()
	state.bar = { yards = yards, length = length, text = b.text:GetText() }
end

---------------------------------------------------------------------------
-- The cartouche
---------------------------------------------------------------------------
local frame
local SMALL, LARGE = { 240, 120 }, { 380, 190 }   -- the frame without lore and with it (2:1, as its picture is drawn)
-- the plain paper inside the frame's picture, in parts of its width and height (measured on cartouche.png: the
-- scrolls and the ornaments are round it), a little inside it; and the share of it the north arrow stands in
local PAPER_L, PAPER_R, PAPER_T, PAPER_B = 0.18, 0.82, 0.30, 0.69
local ARROW_AT = 0.76
local LINE = 13                       -- a line of lore (points), at Text Size 100
-- The frame is larger by as much as the text is (Text Size), all of it: its picture, its paper and what is
-- laid on the paper keep their places in it, so what fitted fits. No wider than the picture it stands in has room
-- for beside the map: about half of it, its words then smaller too; nil where they could not be read any more
-- (the name of the zone pointed at stands at the top of the picture then, as without a scroll).
local HALF, LEAST = { [SMALL] = 0.48, [LARGE] = 0.64 }, 0.85
local function FrameScale(size)
	local _, view = G.Frames()
	local most = min(HALF[size] * (view:GetWidth() or 600) / size[1], 0.4 * (view:GetHeight() or 600) / size[2])
	if most < LEAST and most < ns.TextScale() then return nil end
	return min(ns.TextScale(), most)
end

-- A place's lore, from Spoken Places where it is installed: the entry ({ short, full, source }) for one of
-- the game's maps, falling back to the map it is part of.
local function Lore(ui)
	local spoken = rawget(_G, 'SpokenPlaces')
	if not (ui and type(spoken) == 'table') then return nil end
	local fn = spoken.GetLoreWithFallback or spoken.GetLore
	if type(fn) ~= 'function' then return nil end
	local ok, entry, at = pcall(fn, spoken, ui)
	if ok and type(entry) == 'table' and type(entry.short) == 'string' and entry.short ~= '' then return entry, at or ui end
	return nil
end

local function Voiced(ui)
	local spoken = rawget(_G, 'SpokenPlaces')
	if not (type(spoken) == 'table' and type(spoken.PlayLore) == 'function') then return false end
	if type(spoken.IsVoiceEnabled) == 'function' then
		local ok, on = pcall(spoken.IsVoiceEnabled, spoken)
		if not (ok and on) then return false end
	end
	if type(spoken.GetAudioClip) == 'function' then
		local ok, clip = pcall(spoken.GetAudioClip, spoken, ui)
		if ok and not clip then return false end
	end
	return true
end

-- Everything laid inside the frame's plain paper, at its size now: the name, the line under it and the lore
-- left of the north arrow, the lore as many lines as there is room for, Read Aloud at the paper's foot.
local function Lay(f, w, h, lore, voiced, s)
	local left, right, top, bottom = w * PAPER_L, w * PAPER_R, h * PAPER_T, h * PAPER_B
	local text = w * ARROW_AT - 18 * s     -- (the words' right edge, clear of the arrow)
	f.name:ClearAllPoints()
	f.name:SetPoint('TOPLEFT', f, 'TOPLEFT', left, -top)
	f.nameWide = text - left
	f.name:SetWidth(f.nameWide)
	f.more:ClearAllPoints()
	f.more:SetPoint('TOPLEFT', f, 'TOPLEFT', left, -(top + 19 * s))
	f.more:SetWidth(text - left)
	local arrow = math.max(16, math.min(28, (bottom - top) / s * 0.55)) * s
	f.north:SetSize(arrow, arrow)
	f.arrow = arrow
	f.north:ClearAllPoints()
	f.north:SetPoint('CENTER', f, 'TOPLEFT', w * ARROW_AT + 4 * s, -(top + bottom) / 2 + 4 * s)
	f.here:ClearAllPoints()
	f.here:SetPoint('BOTTOMLEFT', f, 'TOPLEFT', left, -(bottom + 1))
	if lore then
		local from = top + 33 * s
		local room = bottom - from - 14 * s
		local lines = math.max(1, math.floor(room / (LINE * s) + 0.01))
		f.lines:ClearAllPoints()
		f.lines:SetPoint('TOPLEFT', f, 'TOPLEFT', left, -from)
		f.lines:SetWidth(text - left)
		f.lines:SetHeight(lines * LINE * s)
		f.lines:SetMaxLines(lines)
		f.read:SetSize(76 * s, 14 * s)
		f.read:ClearAllPoints()
		f.read:SetPoint('BOTTOMRIGHT', f, 'TOPLEFT', right, -bottom)
	end
end

local function Frame()
	if frame then return frame end
	local _, view = G.Frames()
	frame = CreateFrame('Frame', nil, view)
	frame:SetSize(SMALL[1], SMALL[2])
	frame:SetPoint('TOPLEFT', view, 'TOPLEFT', 6, -6)
	frame:SetFrameLevel(view:GetFrameLevel() + 6)
	frame:EnableMouse(true)
	frame:SetScript('OnEnter', function(self)
		ns.Tip(self, 'ANCHOR_BOTTOMRIGHT', { name = self.name:GetText(), lines = self.lore and { self.lore.full or self.lore.short } or nil,
			far = self.lore and 'From Spoken Places (warcraft.wiki.gg, CC BY-SA 4.0)' or nil,
			does = not self.page and { ns.HereOn() and 'close the list' or self.zone and 'what is here for you' or 'the zones for your level' } or nil })
	end)
	frame:SetScript('OnLeave', ns.TipOff)
	frame:SetScript('OnMouseUp', function(self, button)
		ns.TipOff()
		if button == 'LeftButton' and not self.page and ns.HereToggle then ns.HereToggle() end
	end)
	local back = frame:CreateTexture(nil, 'BACKGROUND')
	back:SetAllPoints(frame)
	back:SetTexture(FX .. 'cartouche')
	frame.name = frame:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	ns.GlobeText(frame.name, 'Fonts\\MORPHEUS.TTF', 16, 'plain', 14)
	frame.name:SetTextColor(0.22, 0.13, 0.06)
	frame.name:SetJustifyH('LEFT')
	frame.name:SetWordWrap(false)
	frame.more = frame:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	ns.PanelWords(frame.more, 'small', 'paper')
	frame.more:SetJustifyH('LEFT')
	frame.more:SetWordWrap(false)
	frame.lines = frame:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	ns.PanelWords(frame.lines, 'small', 'paper')
	frame.lines:SetJustifyH('LEFT')
	frame.lines:SetJustifyV('TOP')
	frame.lines:SetMaxLines(4)
	frame.read = CreateFrame('Button', nil, frame)
	frame.read:SetSize(70, 12)
	frame.read.text = frame.read:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	ns.PanelWords(frame.read.text, 'small', 'paper')
	frame.read.text:SetTextColor(0.55, 0.12, 0.06)
	frame.read.text:SetPoint('RIGHT', frame.read, 'RIGHT', 0, 0)
	frame.read.text:SetJustifyH('RIGHT')
	frame.read.text:SetText('Read Aloud')
	frame.read:SetScript('OnClick', function()
		local spoken = rawget(_G, 'SpokenPlaces')
		if frame.loreAt and type(spoken) == 'table' then pcall(spoken.PlayLore, spoken, frame.loreAt) end
	end)
	-- (the way into the list of what is here: Here.lua)
	frame.here = frame:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	ns.PanelWords(frame.here, 'small', 'paper')
	frame.here:SetTextColor(0.55, 0.12, 0.06)
	frame.here:SetJustifyH('LEFT')
	-- the arrow to the north, larger, with an N at its point (turned with it)
	frame.north = frame:CreateTexture(nil, 'OVERLAY')
	frame.north:SetTexture(FX .. 'north')
	frame.n = frame:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	ns.GlobeText(frame.n, 'Fonts\\MORPHEUS.TTF', 13, 'plain', 12)
	frame.n:SetTextColor(0.55, 0.12, 0.06)
	frame.n:SetText('N')
	return frame
end

-- What fills the picture: the zone at its middle once it is about fitted, else the continent once it is.
local function Fills(r)
	local basis = G.Basis()
	if not basis then return nil end
	local p = G.Under(0, -G.Lift())
	if not p then return nil end
	local c, zone = G.ZoneAt(p)
	if zone then
		G.Outline(c, zone)
		if r >= G.FitRadius(zone.reach) * 0.6 then return { c = c, zone = zone, p = p } end
	end
	if c and r >= G.Least() * 1.6 then return { c = c, p = p } end
	-- (over the sea near a continent: the continent nearest the middle)
	local best, most
	for _, one in pairs(G.continents) do
		local d = G.Dot(p, one.basis)
		if not most or d > most then best, most = one, d end
	end
	if best and most > 0.9 and r >= G.Least() * 1.6 then return { c = best, p = p } end
	return nil
end

-- (kept while the globe lies as it did: more than one asks at each drawing)
local lay = {}
local function Filling(r)
	local look, lift = G.look, G.Lift()
	if lay.lat ~= look.lat or lay.lon ~= look.lon or lay.r ~= r or lay.lift ~= lift then
		lay.lat, lay.lon, lay.r, lay.lift, lay.what = look.lat, look.lon, r, lift, Fills(r)
	end
	return lay.what
end

-- The zone that fills the picture: nil further out.
function ns.ZoneInView(r)
	local what = Filling(r)
	return what and what.zone
end

local function ContinentName(c)
	if c.shownName then return c.shownName end
	local ui = G.UiMap(c.map)
	local ok, info = pcall(C_Map.GetMapInfo, ui or 0)
	c.shownName = ui and ok and type(info) == 'table' and type(info.name) == 'string' and info.name or c.name or ''
	return c.shownName
end

-- What the scroll takes of the picture's top left corner over a flat map, with its button: how wide, how high
-- (points; 0 without it). Known before it is first drawn.
function ns.CornerBox()
	local s = On('globeCartouche') and FrameScale(SMALL)
	local w, h = 0, 0
	if s then w, h = SMALL[1] * s + 14, SMALL[2] * s + 38 end
	if ns.HereBox then                    -- (What Is Here under it)
		local wide, down = ns.HereBox()
		w, h = max(w, wide), max(h, down)
	end
	return w, h
end
-- What lies over the picture and hides what is under it: the scroll, the scale and its words, the panels. fn is given each
-- one's box (left, right, bottom, top; points from the globe's middle), as they were last laid.
function ns.EachOver(fn)
	local _, _, canvas = G.Frames()
	local mx, my = canvas:GetCenter()
	if not mx then return end
	local function One(f, high, wide)
		if not (f and f:IsShown()) then return end
		local l, t, b = f:GetLeft(), f:GetTop(), f:GetBottom()
		if l and t and b then fn(l - mx, l + (wide or f:GetWidth()) - mx, b - my, (high and b + high or t) - my) end
	end
	One(frame)
	One(bar, 24 * ns.TextScale(), bar and bar.said and state.bar and max(state.bar.length, bar.said[4]) + 4)
	ns.EachPanel(One)
end
-- How far down the picture the scroll reaches (points), or nil with none.
function ns.CartoucheHigh() return frame and frame:IsShown() and 6 + (frame:GetHeight() or 0) or nil end
-- The same with a flat map's buttons under it: where the corner is free again.
function ns.CornerHigh() return (ns.CartoucheHigh() or 0) + (ns.FlatButtonsHigh and ns.FlatButtonsHigh() or 0) end

local function PaintCartouche(r)
	local flat = ns.FlatOn and ns.FlatOn()
	-- (over a flat map: that map's name and what it is, in Dungeons.lua's words)
	local page = flat and ns.FlatPage and ns.FlatNow()
	local what = On('globeCartouche') and (page and { page = page } or not flat and Filling(r)) or nil
	state.cartouche = nil
	if not what then
		if frame then frame:Hide() end
		return
	end
	local f = Frame()
	if not FrameScale(SMALL) then
		f:Hide()
		return
	end
	local name, more = nil, {}
	local ui
	if what.page then
		name, more[1] = ns.FlatPage(what.page)
		ui = ns.FlatMap()
	elseif what.zone then
		name = G.ZoneName(what.zone)
		ui = ns.MapOfZone(what.zone) or Marks.ZoneMap(what.p)
		local range = ui and ns.MapLevels and ns.MapLevels(ui)
		more[1] = ns.CityWords and ns.CityWords(name)
		if not more[1] and type(range) == 'table' then
			more[#more + 1] = range[1] == range[2] and ('Level %d'):format(range[1]) or ('Levels %d-%d'):format(range[1], range[2])
		end
		local found, total = nil, nil
		if ui and ns.ExploreCount then found, total = ns.ExploreCount(ui) end
		-- (short, or it does not fit beside the levels; What Is Here has the rest)
		if total and total > found then more[#more + 1] = ('%d%% found'):format(floor(found / total * 100)) end
	else
		name = ContinentName(what.c)
		ui = G.UiMap(what.c.map)
		local found, total = nil, nil
		if ns.ExploreCount then found, total = ns.ExploreCount(nil, what.c.map) end
		if total and total > 0 then more[#more + 1] = ('%d%% discovered'):format(floor(found / total * 100 + 0.5)) end
	end
	f.name:SetText(name or '')
	f.more:SetText(table.concat(more, ', '))
	-- the lore, where Spoken Places has it
	local lore, at = Lore(ui)
	-- (some flat maps have a list of their own: Here.lua)
	local own = what.page and ns.HereFlat and ns.HereFlat() ~= nil
	f.lore, f.loreAt, f.zone, f.page = lore, at, what.zone or own or nil, what.page and not own
	local list = (what.zone or own) and 'What Is Here' or 'Zones For You'
	local word = what.page and ns.FlatWord(what.page) or ''
	f.here:SetText((word ~= '' or f.page) and word or ns.HereOn and (ns.HereOn() and not ns.HereShowing() and 'Hide ' .. list or list) or '')
	if lore and not FrameScale(LARGE) then lore = nil end
	local size = lore and LARGE or SMALL
	local s = FrameScale(size)
	for _, fs in ipairs({ f.more, f.here, f.n, f.lines, f.read.text }) do ns.TextMost(fs, s) end
	local w, h = floor(size[1] * s + 0.5), floor(size[2] * s + 0.5)
	f:SetSize(w, h)
	local voiced = lore and Voiced(at) or false
	Lay(f, w, h, lore, voiced, s)
	-- (a long name is written smaller, as far as it is still read well, before it is cut short)
	local fitted = ('%s %.3f %.2f %s'):format(name or '', s, ns.TextScale(), tostring(voiced))
	if f.fitted ~= fitted then
		f.fitted = fitted
		ns.TextMost(f.name, s)
		local fits = f.nameWide / max(1, ns.TextWide(f.name))
		if fits < 1 then ns.TextMost(f.name, s * max(0.72, fits * 0.96)) end      -- (sizes are whole numbers: a little under)
	end
	if lore then
		f.lines:SetText(lore.short)
		f.lines:Show()
		f.read:SetShown(voiced)
	else
		f.lines:Hide()
		f.read:Hide()
	end
	-- the arrow to the north, as the north is seen at the middle of the picture (on a flat map, straight up)
	local turn = 0
	if what.p then
		local p = what.p
		local lat, lon = asin(max(-1, min(1, p[3]))), atan2(p[2], p[1])
		local up = min(1.5, lat + 0.01)
		local x0, y0 = G.Seen(p, r)
		local x1, y1 = G.Seen({ cos(up) * cos(lon), cos(up) * sin(lon), sin(up) }, r)
		turn = atan2(y1 - y0, x1 - x0) - pi / 2
	end
	f.north:SetRotation(turn)
	f.n:ClearAllPoints()
	local reach = (f.arrow or 24) * 0.5 + 7 * s
	f.n:SetPoint('CENTER', f.north, 'CENTER', -sin(turn) * reach, cos(turn) * reach)
	f:Show()
	state.cartouche = { name = name, more = f.more:GetText(), lore = lore and lore.short or nil, wide = w, high = h, scale = s }
	-- (the plain name at the top says the same of the same zone: the cartouche stands in for it)
	local hover = G.Hover()
	if what.page or what.zone and hover and hover.zone == what.zone then
		local text = G.ZoneText()
		if text then text:Hide() end
	end
end

---------------------------------------------------------------------------
-- The hour circle
---------------------------------------------------------------------------
local dial
local function Time()
	local h, m = 12, 0
	if GetGameTime then
		local ok, hh, mm = pcall(GetGameTime)
		if ok and type(hh) == 'number' then h, m = hh, type(mm) == 'number' and mm or 0 end
	end
	return h, m
end

local function Dial()
	if dial then return dial end
	local _, _, canvas = G.Frames()
	dial = CreateFrame('Frame', nil, canvas)
	dial:SetSize(40, 40)
	dial:EnableMouse(true)
	dial.face = dial:CreateTexture(nil, 'ARTWORK')
	dial.face:SetAllPoints(dial)
	dial.face:SetTexture(FX .. 'dial')
	dial.hand = dial:CreateTexture(nil, 'OVERLAY')
	dial.hand:SetAllPoints(dial)
	dial.hand:SetTexture(FX .. 'hand')
	dial:SetScript('OnEnter', function(self)
		local h, m = Time()
		-- (day or night in the game's own word, and the weather where you are: Weather.lua)
		local day = h >= 6 and h < 20
		if ns.DayTime then day = ns.DayTime() end
		local weather = ns.WeatherWords and ns.WeatherWords()
		ns.Tip(self, 'ANCHOR_BOTTOM', { name = ('Game Time: %02d:%02d'):format(h, m), what = day and 'Day' or 'Night', lines = { weather and ('Weather here: ' .. weather) or nil } })
	end)
	dial:SetScript('OnLeave', ns.TipOff)
	return dial
end

local function PaintDial()
	local ring = G.Ring()
	local side, R = G.RingSide()
	local show = On('globeDial') and ring and ring:IsShown() and side and R and not (ns.FlatOn and ns.FlatOn())
	if not show then
		if dial then dial:Hide() end
		state.dial = nil
		return
	end
	local d = Dial()
	local _, _, canvas = G.Frames()
	-- (on the north point, where it stands on the band: as a desk globe's hour circle sits over its north pole,
	-- clear of the globe in the hole. The ring's hole is round the globe's middle, which is the canvas's)
	local hole = R.inner * side
	local size = max(22, hole * 0.18)
	d:SetSize(size, size)
	d:ClearAllPoints()
	d:SetPoint('CENTER', canvas, 'CENTER', 0, hole * BAND_OUT)
	local h, m = Time()
	local angle = -((h + m / 60) - 12) / 24 * 2 * pi
	d.hand:SetRotation(angle)
	d:Show()
	state.dial = { hour = h, minute = m, angle = angle }
end

---------------------------------------------------------------------------
-- Each drawing, each frame
---------------------------------------------------------------------------
ns.GlobeOn('paint', function(r)
	PaintBar(r)
	PaintCartouche(r)
	if ns.FlatPlace then ns.FlatPlace() end      -- (a flat map's buttons go under the scroll)
	PaintDial()
end)

local tick = 0
ns.GlobeOn('frame', function(elapsed)
	state.clock = state.clock + (elapsed or 0)
	tick = tick + (elapsed or 0)
	if tick < 0.1 then return end
	tick = 0
	-- the tide, breathing (held while the globe is turned or zoomed: its pieces are being cut afresh then)
	local k = Breath()
	if abs(k - state.breath) > 0.004 and tide and not (G.Turning() or G.Gliding() or G.Moving()) then
		state.breath = k
		if state.tide > 0 then
			for _, pic in ipairs(tide) do
				if pic.root then Breathe(pic.root, state.tide * k) end
			end
		end
	end
	-- the hand of the hour circle, now and then
	if dial and dial:IsShown() then
		local h, m = Time()
		if not state.dial or state.dial.minute ~= m or state.dial.hour ~= h then PaintDial() end
	end
end)

-- For the checks outside the game.
function ns.ChartState()
	return { chart = state.chart, tide = state.tide, breath = state.breath, bar = state.bar, cartouche = state.cartouche,
		dial = state.dial, one = state.one, scroll = frame and frame:IsShown() and frame or nil, scale = bar and bar:IsShown() and bar.text or nil }
end
-- For the checks outside the game: the client is asked again whether it keeps one alpha for a picture.
function ns.TideAgain()
	state.one = nil
	local one = OneAlpha()
	G.Changed()
	return one
end
