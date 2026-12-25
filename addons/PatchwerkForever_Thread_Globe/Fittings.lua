-- Globe (Thread): the window's fittings (GLOBE-TABLE-BLUEPRINT.md, milestone T2).
--
-- The buttons stay the buttons they are, with their words, their scripts and their places; they stop
-- looking like the game's red ones (Gold Buttons, on as it comes). They are of the board's materials
-- (Things.lua): the bright gold of its scenes' rims, and its dusky purple-grey stone.
--
--   a button     a plate of gold: a left end, a middle drawn out to the button's width, a right end. Its
--                word is dark, as if engraved. Pointed at, it lights and a glint crosses it once (not with
--                Reduce Motion); pressed, it darkens
--   close        a round gold knob with a cross: the window's, and the Explorer's Ledger's
--   the corner   the window is sized by: gold ridges
--   a panel      the quest log, the night lights' legend, the level colors' key, the search box and the
--                rim of the Explorer's Ledger: a tablet of the board's stone, a raised rim round a dark
--                sunken field, its corners kept and its sides drawn out
--   scroll bar   the quest log's: a thin gold rail and a gold thumb, where the game's is the kind with a
--                thumb picture (another kind is left as it is)
--   the frame    a window out of full screen has a frame of the board's stone: four corners, and four
--                sides whose pictures repeat along them
--   the title    "Globe" is put away: the cartouche says where you are
--   coordinates  on a small gold plate at the foot of the picture
--   by night     the gold and the stone take half of the tint the board's scenes take (Life.lua tells how
--                much of day there is), so they do not glare beside a darkened table; their words stay
--
-- Every one is told to ns.GlobeFit as it is made (Core.lua). Nothing of the game's is changed but how
-- see-through it is and which font a button's word is in, and Gold Buttons off puts both back: for those
-- whose interface addon skins the game's buttons. Menus and tooltips are the game's own.
-- The pictures are ours (tools/globe_table.py, which writes TableArt.lua).
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.TABLE and ns.TABLE.fit) then return end
local G = ns.G
local FIT = ns.TABLE.fit

local max, min, floor = math.max, math.min, math.floor
local NIGHT = { 0.68, 0.70, 0.74 }            -- a scene's colour by night, against its colour by day (Things.lua)
local SHARE = 0.5                             -- how much of that the fittings take
local tone = { 1, 1, 1 }                      -- their colour now
local RAIL = { 0.62, 0.42, 0.10, 0.9 }        -- the scroll bar's rail
local INK = { 0.22, 0.11, 0.02 }              -- a word on gold
local LIGHT = { 1, 0.93, 0.62, 0.55 }         -- the light edge under it, which makes it look cut in
local GLINT = 0.45                            -- seconds a glint takes to cross a button
local PLATE = 18                              -- the coordinates' plate: its height

local function On() return ns.Get('globeBrass') and true or false end
local function Dim(region, on)
	if region and region.SetAlpha then region:SetAlpha(on and 0 or 1) end
end

local state = { on = nil, tabs = 0, panels = 0 }
local sweep                                   -- the glint crossing now: { entry, t }

---------------------------------------------------------------------------
-- A word on gold
---------------------------------------------------------------------------
-- The font a gold button's word is in: the game's, dark, with a light edge. False where a font cannot
-- be made (the words then stay the game's gold, which reads on gold less well).
-- A dark word on gold: with Bolder Text heavier by its own shadow, else with a light edge under it.
local function Weigh(f)
	if not (f and f.SetShadowColor and f.SetShadowOffset) then return end
	if ns.Get('globeBold') then
		f:SetShadowColor(INK[1], INK[2], INK[3], 1)
		f:SetShadowOffset(0.75, 0)
	else
		f:SetShadowColor(LIGHT[1], LIGHT[2], LIGHT[3], LIGHT[4])
		f:SetShadowOffset(1, -1)
	end
end

-- One for each size its words are drawn at (`k`: against the game's own; Text Size, as far as a button's height allows).
local fonts = {}
local function ButtonScale() return max(0.85, min(1.3, ns.TextScale())) end
local function Font(k)
	k = floor((k or ButtonScale()) * 20 + 0.5) / 20
	local font = fonts[k]
	if font ~= nil then return font end
	font = false
	fonts[k] = font
	local make, base = rawget(_G, 'CreateFont'), rawget(_G, 'GameFontNormal')
	if type(make) ~= 'function' or not base then return font end
	local ok, made = pcall(function()
		local f = make('PatchwerkForever_Thread_GlobeBrassFont' .. floor(k * 100 + 0.5))
		f:CopyFontObject(base)
		local file, size, flags
		if k ~= 1 and f.GetFont then file, size, flags = f:GetFont() end
		if file and size then f:SetFont(file, floor(size * k + 0.5), flags or '') end
		f:SetTextColor(INK[1], INK[2], INK[3])
		Weigh(f)
		return f
	end)
	if ok and made then font = made end
	fonts[k] = font
	return font
end

local function Words(button, on, k)
	local mine = Font(k)
	if not mine then return end
	button.fits = nil
	if button.worn == (on and mine or false) then return end
	button.worn = on and mine or false
	for how, theirs in pairs({ SetNormalFontObject = 'GameFontNormal', SetHighlightFontObject = 'GameFontHighlight',
		SetDisabledFontObject = 'GameFontDisable' }) do
		local to = on and mine or rawget(_G, theirs)
		if button[how] and to then pcall(button[how], button, to) end
	end
end

---------------------------------------------------------------------------
-- Three pieces: a plate drawn out to any width
---------------------------------------------------------------------------
local function Plate(frame, layer, sub)
	local e = FIT.tab.ends
	local p = {}
	for i = 1, 3 do
		p[i] = frame:CreateTexture(nil, layer, nil, sub)
		p[i]:SetTexture(FIT.tab.file)
		p[i]:Hide()
	end
	p[1]:SetTexCoord(0, e, 0, 1)
	p[2]:SetTexCoord(e, 1 - e, 0, 1)
	p[3]:SetTexCoord(1 - e, 1, 0, 1)
	return p
end

-- (an end is as wide as the picture's end is, at the height the plate is drawn)
local function PlateLaid(p, frame, height)
	local wide = max(1, FIT.tab.ends * FIT.tab.shape * height)
	p[1]:ClearAllPoints()
	p[1]:SetPoint('TOPLEFT', frame, 'TOPLEFT', 0, 0)
	p[1]:SetSize(wide, height)
	p[3]:ClearAllPoints()
	p[3]:SetPoint('TOPRIGHT', frame, 'TOPRIGHT', 0, 0)
	p[3]:SetSize(wide, height)
	p[2]:ClearAllPoints()
	p[2]:SetPoint('TOPLEFT', frame, 'TOPLEFT', wide, 0)
	p[2]:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', -wide, 0)
end

local function Shown(list, on)
	for _, t in ipairs(list) do
		if on then t:Show() else t:Hide() end
	end
end

-- Pictures of ours at the colour of the hour, darker by `v` (a button held down).
local function Tint(list, v)
	for _, t in ipairs(list) do t:SetVertexColor(v * tone[1], v * tone[2], v * tone[3]) end
end

-- A fitting's own pictures at the colour of the hour.
local function Tone(e)
	local v = e.held and 0.78 or 1
	if e.plate then Tint(e.plate, v) end
	if e.knob then e.knob:SetVertexColor(v * tone[1], v * tone[2], v * tone[3]) end
	if e.slab then Tint(e.slab, 1) end
	if e.thumb then
		e.thumb:SetVertexColor(tone[1], tone[2], tone[3])
		e.rail:SetColorTexture(RAIL[1] * tone[1], RAIL[2] * tone[2], RAIL[3] * tone[3], RAIL[4])
	end
end

---------------------------------------------------------------------------
-- Each kind
---------------------------------------------------------------------------
local kinds = {}

function kinds.tab(e, on)
	local b = e.frame
	if not e.plate then
		if not on then return end
		e.plate = Plate(b, 'BACKGROUND', 1)
		PlateLaid(e.plate, b, b:GetHeight())
		e.lit = b:CreateTexture(nil, 'HIGHLIGHT')
		e.lit:SetAllPoints(b)
		e.lit:SetTexture(FIT.tab.file)
		if e.lit.SetBlendMode then e.lit:SetBlendMode('ADD') end
		e.lit:SetAlpha(0.2)
		e.glint = b:CreateTexture(nil, 'ARTWORK')
		e.glint:SetTexture(FIT.glint.file)
		if e.glint.SetBlendMode then e.glint:SetBlendMode('ADD') end
		e.glint:Hide()
		b:HookScript('OnMouseDown', function() if e.on then e.held = true; Tone(e) end end)
		b:HookScript('OnMouseUp', function() e.held = nil; Tone(e) end)
		b:HookScript('OnEnter', function()
			if e.on and not ns.Still() then sweep = { e = e, t = 0 } end
		end)
		state.tabs = state.tabs + 1
	end
	e.on = on
	-- (the game's own three pieces and its light: there still, seen through)
	Dim(b.Left, on); Dim(b.Middle, on); Dim(b.Right, on)
	if b.GetHighlightTexture then Dim(b:GetHighlightTexture(), on) end
	Shown(e.plate, on)
	e.lit:SetAlpha(on and 0.2 or 0)
	if not on then e.glint:Hide() end
	Words(b, on)
end

-- A gold button's words at `k` times the game's size: as Text Size says without one. Gives that size, or nil
-- where the words are the game's own.
function ns.ButtonWords(b, k)
	if not (state.on and Font()) then return nil end
	k = k or ButtonScale()
	Words(b, true, k)
	return k
end
-- A button of a width that is not its words': their size is Text Size's, or as much smaller as fits.
function ns.ButtonFit(b)
	local wide, text, scale = b:GetWidth() or 0, b:GetText(), ns.TextScale()
	local was = b.fits
	if was and was[1] == wide and was[2] == text and was[3] == scale then return end
	local k = ns.ButtonWords(b)
	while k and k > 0.75 and ns.ButtonWide(b, 0, 0) > wide - 14 do k = ns.ButtonWords(b, k - 0.1) end
	b.fits = { wide, text, scale }
end

function kinds.knob(e, on)
	local b = e.frame
	if not e.knob then
		if not on then return end
		e.knob = b:CreateTexture(nil, 'ARTWORK')
		e.knob:SetAllPoints(b)
		e.knob:SetTexture(FIT.knob.file)
		e.lit = b:CreateTexture(nil, 'HIGHLIGHT')
		e.lit:SetAllPoints(b)
		e.lit:SetTexture(FIT.knob.file)
		if e.lit.SetBlendMode then e.lit:SetBlendMode('ADD') end
		b:HookScript('OnMouseDown', function() if e.on then e.held = true; Tone(e) end end)
		b:HookScript('OnMouseUp', function() e.held = nil; Tone(e) end)
	end
	e.on = on
	for _, get in ipairs({ 'GetNormalTexture', 'GetPushedTexture', 'GetHighlightTexture', 'GetDisabledTexture' }) do
		if b[get] then Dim(b[get](b), on) end
	end
	if on then e.knob:Show() else e.knob:Hide() end
	e.lit:SetAlpha(on and 0.3 or 0)
end

-- (the corner's pictures are ours to set: Globe.lua gave it the chat window's)
local GRIP = 'Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-'
function kinds.grip(e, on)
	local b = e.frame
	if on == e.on or (e.on == nil and not on) then return end
	e.on = on
	local ours = FIT.grip.file
	b:SetNormalTexture(on and ours or GRIP .. 'Up')
	b:SetHighlightTexture(on and ours or GRIP .. 'Highlight')
	b:SetPushedTexture(on and ours or GRIP .. 'Down')
end

-- A panel's tablet of stone: nine pieces laid where the panel's own background is, its corners kept at
-- their size. (`e.hide[1]` is where it is laid; a panel with none has it laid over the whole of itself.)
-- A painted tablet has a wide rim: the tool then gives one size for every panel's corners, small, so the
-- rim is thin, and how far outside the panel's edge the tablet begins, so words near the edge lie on its
-- field and not on its rim.
function kinds.panel(e, on)
	local frame, hide = e.frame, e.hide or {}
	if not e.slab then
		if not on then return end
		local at = hide[1] or frame
		local c, u, v = FIT.folio.corner or e.corner or 24, FIT.folio.u, FIT.folio.v
		local out = FIT.folio.out or 0
		local us, vs = { 0, u, 1 - u, 1 }, { 0, v, 1 - v, 1 }
		e.slab = {}
		-- (three across by three down; each laid from the corners of where the background is)
		local xs = { { 'LEFT', -out }, { 'LEFT', c - out }, { 'RIGHT', out - c }, { 'RIGHT', out } }
		local ys = { { 'TOP', out }, { 'TOP', out - c }, { 'BOTTOM', c - out }, { 'BOTTOM', -out } }
		for j = 1, 3 do
			for i = 1, 3 do
				local t = frame:CreateTexture(nil, 'BACKGROUND', nil, 1)
				t:SetTexture(FIT.folio.file)
				t:SetTexCoord(us[i], us[i + 1], vs[j], vs[j + 1])
				t:SetPoint('TOPLEFT', at, ys[j][1] .. xs[i][1], xs[i][2], ys[j][2])
				t:SetPoint('BOTTOMRIGHT', at, ys[j + 1][1] .. xs[i + 1][1], xs[i + 1][2], ys[j + 1][2])
				t:Hide()
				e.slab[#e.slab + 1] = t
			end
		end
		state.panels = state.panels + 1
	end
	e.on = on
	for _, t in ipairs(hide) do Dim(t, on) end
	Shown(e.slab, on)
end

-- The quest log's scroll bar, where it is a slider with a thumb picture and a button at each end: those
-- stay and work, seen through, under a thin rail and a gold thumb of ours.
function kinds.scroll(e, on)
	local bar = e.frame.ScrollBar
	if type(bar) ~= 'table' or type(bar.GetThumbTexture) ~= 'function' or type(bar.GetRegions) ~= 'function' then return end
	local theirs = bar:GetThumbTexture()
	if not theirs then return end
	if not e.thumb then
		if not on then return end
		e.rail = bar:CreateTexture(nil, 'BACKGROUND')
		e.rail:SetColorTexture(RAIL[1], RAIL[2], RAIL[3], RAIL[4])
		e.rail:SetPoint('TOP', bar, 'TOP', 0, 0)
		e.rail:SetPoint('BOTTOM', bar, 'BOTTOM', 0, 0)
		e.rail:SetWidth(2)
		e.thumb = bar:CreateTexture(nil, 'OVERLAY')
		e.thumb:SetTexture(FIT.thumb.file)
		e.thumb:SetSize(10, 24)
		e.thumb:SetPoint('CENTER', theirs, 'CENTER', 0, 0)
	end
	e.on = on
	for _, region in ipairs({ bar:GetRegions() }) do
		if region ~= e.rail and region ~= e.thumb then Dim(region, on) end
	end
	Dim(bar.ScrollUpButton, on)
	Dim(bar.ScrollDownButton, on)
	if on then e.rail:Show(); e.thumb:Show() else e.rail:Hide(); e.thumb:Hide() end
end

-- One fitting dressed or undressed, as the setting says (Core.lua's ns.GlobeFit calls it for each new one).
function ns.Fit(entry)
	local kind = kinds[entry.kind]
	if kind then
		kind(entry, On())
		Tone(entry)
	end
end

---------------------------------------------------------------------------
-- The window's frame, its title, and the coordinates' plate
---------------------------------------------------------------------------
local frame, plate

local function Frame()
	if frame then return frame end
	local window = G.Frames()
	local F = FIT.frame
	frame = { corners = {}, sides = {} }
	local h = 0.5 / 128                       -- (half a pixel of the corners' picture: nothing of the next corner is drawn)
	for i, c in ipairs({ { 'TOPLEFT', 0, 0 }, { 'TOPRIGHT', 0.5, 0 }, { 'BOTTOMLEFT', 0, 0.5 }, { 'BOTTOMRIGHT', 0.5, 0.5 } }) do
		local t = window:CreateTexture(nil, 'BORDER', nil, 2)
		t:SetTexture(F.corners)
		t:SetTexCoord(c[2] + h, c[2] + 0.5 - h, c[3] + h, c[3] + 0.5 - h)
		t:SetSize(2 * F.mould, 2 * F.mould)
		t:SetPoint(c[1], window, c[1], 0, 0)
		t:Hide()
		frame.corners[i] = t
	end
	for i, file in ipairs({ F.across, F.across, F.down, F.down }) do
		local t = window:CreateTexture(nil, 'BORDER', nil, 1)
		t:SetTexture(file, 'REPEAT', 'REPEAT')
		t:Hide()
		frame.sides[i] = t
	end
	Tint(frame.corners, 1)
	Tint(frame.sides, 1)
	return frame
end

-- The frame laid round the window as it is now: a side's picture repeats along it, as often as it is long.
local function FrameLaid()
	local window = G.Frames()
	if not window then return end
	local show = state.on and not G.Full()
	if not (show or frame) then return end
	local f = Frame()
	local w, h = window:GetWidth(), window:GetHeight()
	local F = FIT.frame
	local m, e = F.mould, F.half
	local across, down = w - 4 * m, h - 4 * m
	show = show and across > 1 and down > 1
	state.frame = show and true or false
	Shown(f.corners, show)
	Shown(f.sides, show)
	if not show or (w == f.w and h == f.h) then return end
	f.w, f.h = w, h
	local top, low, left, right = f.sides[1], f.sides[2], f.sides[3], f.sides[4]
	for _, t in ipairs(f.sides) do t:ClearAllPoints() end
	top:SetPoint('TOPLEFT', window, 'TOPLEFT', 2 * m, 0)
	top:SetSize(across, m)
	top:SetTexCoord(0, across / F.run, e, 0.5 - e)
	low:SetPoint('BOTTOMLEFT', window, 'BOTTOMLEFT', 2 * m, 0)
	low:SetSize(across, m)
	low:SetTexCoord(0, across / F.run, 0.5 + e, 1 - e)
	left:SetPoint('TOPLEFT', window, 'TOPLEFT', 0, -2 * m)
	left:SetSize(m, down)
	left:SetTexCoord(e, 0.5 - e, 0, down / F.run)
	right:SetPoint('TOPRIGHT', window, 'TOPRIGHT', 0, -2 * m)
	right:SetSize(m, down)
	right:SetTexCoord(0.5 + e, 1 - e, 0, down / F.run)
end

-- A small thing to press, pressed from `by` points round it too.
function ns.Reach(b, by) if b.SetHitRectInsets then b:SetHitRectInsets(-by, -by, -by, -by) end end

-- The button that a gamepad or keys have stepped to: a white frame round it, dark at its outer edge, so it is told
-- by its shape and not by a shine alone.
local FRAME, RIM = 3, 2               -- points: the white, and the dark round it
function ns.ButtonLit(b, on)
	if on and not b.framed then
		b.framed = {}
		for i, side in ipairs({ { 'TOPLEFT', 'TOPRIGHT', 'BOTTOM' }, { 'BOTTOMLEFT', 'BOTTOMRIGHT', 'TOP' }, { 'TOPLEFT', 'BOTTOMLEFT', 'RIGHT' }, { 'TOPRIGHT', 'BOTTOMRIGHT', 'LEFT' } }) do
			for n, wide in ipairs({ FRAME + RIM, FRAME }) do
				local t = b:CreateTexture(nil, 'OVERLAY', nil, n)
				local out = n == 1 and FRAME + RIM or FRAME
				for corner = 1, 2 do
					local at = side[corner]
					t:SetPoint(at, b, at, at:find('LEFT') and -out or out, at:find('TOP') and out or -out)
				end
				if i <= 2 then t:SetHeight(wide) else t:SetWidth(wide) end
				if n == 1 then t:SetColorTexture(0.05, 0.03, 0.02, 1) else t:SetColorTexture(1, 1, 0.95, 1) end
				b.framed[#b.framed + 1] = t
			end
		end
	end
	for _, t in ipairs(b.framed or {}) do t:SetShown(on) end
	b.isLit = on
	if on and b.LockHighlight then b:LockHighlight() elseif not on and b.UnlockHighlight then b:UnlockHighlight() end
end

-- The coordinates on their plate: the globe's own text is kept, seen through, and its words are copied
-- onto a plate of ours over it.
local function Coordinates()
	local theirs = ns.GlobeCoordsText and ns.GlobeCoordsText()
	if not theirs then return end
	local words = state.on and theirs:IsShown() and theirs:GetText() or ''
	local s = ns.TextScale()
	if words == state.coords and s == state.coordsScale then return end
	state.coords, state.coordsScale = words, s
	Dim(theirs, state.on)
	if words == '' then
		if plate then plate:Hide() end
		return
	end
	if not plate then
		local _, view = G.Frames()
		plate = CreateFrame('Frame', nil, view)
		plate:SetPoint('BOTTOM', view, 'BOTTOM', 0, 5)
		plate:SetFrameLevel(view:GetFrameLevel() + 5)
		if plate.EnableMouse then plate:EnableMouse(false) end
		plate:SetSize(100, PLATE)
		plate.brass = Plate(plate, 'BACKGROUND', 1)
		Shown(plate.brass, true)
		Tint(plate.brass, 1)
		plate.text = plate:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
		ns.GlobeText(plate.text, 'Fonts\\FRIZQT__.TTF', 11, 'plain')
		plate.text:SetPoint('CENTER', plate, 'CENTER', 0, 0)
		plate.text:SetTextColor(INK[1], INK[2], INK[3])
	end
	Weigh(plate.text)
	-- (as large as its words are: Text Size)
	local high = max(PLATE, floor(PLATE * s + 0.5))
	plate.text:SetText(words)
	local wide = plate.text.GetStringWidth and plate.text:GetStringWidth() or 8 * #words
	plate:SetSize(max(60, wide + 28), high)
	PlateLaid(plate.brass, plate, high)
	plate:Show()
end
-- How wide the coordinates are at the foot of the picture, and how high (nothing: 0, 0).
function ns.CoordsBox()
	if plate and plate:IsShown() then return plate:GetWidth(), plate:GetHeight() end
	local theirs = ns.GlobeCoordsText and ns.GlobeCoordsText()
	if theirs and theirs:IsShown() and (theirs:GetText() or '') ~= '' then return ns.TextWide(theirs), ns.TextHigh(theirs) + 4 end
	return 0, 0
end

---------------------------------------------------------------------------
-- When
---------------------------------------------------------------------------
local function All()
	local on = On()
	if on ~= state.on then
		state.on, state.coords = on, nil
		for _, entry in ipairs(ns.fitted) do ns.Try('the globe', ns.Fit, entry) end
		local _, title = G.Back()
		Dim(title, on)
		if ns.BarLay then ns.BarLay() end
	end
	FrameLaid()
end

ns.GlobeOn('show', All)
ns.GlobeOn('place', All)

-- For Life.lua: how much of day there is (1 by day, 0 by night). Everything of gold and of stone takes its
-- share of the night's tint.
function ns.FittingsLight(day)
	local night = floor((1 - max(0, min(1, day))) * SHARE * 50 + 0.5) / 50
	if night == state.night then return end
	state.night = night
	for i = 1, 3 do tone[i] = 1 - night * (1 - NIGHT[i]) end
	for _, e in ipairs(ns.fitted) do Tone(e) end
	if frame then
		Tint(frame.corners, 1)
		Tint(frame.sides, 1)
	end
	if plate then Tint(plate.brass, 1) end
end
ns.OnSetting(function(key)
	if key == 'globeBrass' and G.Frames() then All() end
	if key == 'globeTextSize' then
		for _, e in ipairs(ns.fitted) do
			if e.kind == 'tab' and e.on then Words(e.frame, true) end
		end
	end
	if key == 'globeBold' then
		for _, font in pairs(fonts) do Weigh(font) end
		if plate then Weigh(plate.text) end
	end
end)

ns.GlobeOn('frame', function(elapsed)
	if state.on == nil then return end
	-- (full screen and back does not always lay the picture out again)
	local window = G.Frames()
	if (state.on and not G.Full()) ~= (state.frame or false)
		-- (and it goes with the window as its corner is dragged)
		or state.frame and (frame.w ~= window:GetWidth() or frame.h ~= window:GetHeight()) then FrameLaid() end
	Coordinates()
	if not sweep then return end
	-- the glint: a slanted band as high as the button, from before its left end to past its right, drawn
	-- only where it is over the button
	local e = sweep.e
	local b = e.frame
	sweep.t = sweep.t + (elapsed or 0) / GLINT
	local w, h = b:GetWidth(), b:GetHeight()
	local x = -h + (w + h) * sweep.t
	local x0, x1 = max(0, x), min(w, x + h)
	if sweep.t >= 1 or not e.on or x1 - x0 < 0.5 then
		e.glint:Hide()
		if sweep.t >= 1 or not e.on then sweep = nil end
		return
	end
	e.glint:ClearAllPoints()
	e.glint:SetPoint('TOPLEFT', b, 'TOPLEFT', x0, 0)
	e.glint:SetSize(x1 - x0, h)
	e.glint:SetTexCoord((x0 - x) / h, (x1 - x) / h, 0, 1)
	e.glint:SetAlpha(0.55 * (1 - sweep.t))
	e.glint:Show()
end)

-- For the checks outside the game.
function ns.FitState()
	local kindsOn, button, slab = {}, nil, nil
	for _, e in ipairs(ns.fitted) do
		if e.on then kindsOn[e.kind] = (kindsOn[e.kind] or 0) + 1 end
		button = button or (e.plate and { e.plate[1]:GetVertexColor() })
		slab = slab or (e.slab and { e.slab[1]:GetVertexColor() })
	end
	return { on = state.on, tabs = state.tabs, panels = state.panels, dressed = kindsOn, frame = state.frame or false,
		night = state.night or 0, tone = { tone[1], tone[2], tone[3] }, button = button, slab = slab,
		sides = state.frame and frame and frame.sides or nil, edge = frame and { frame.corners[1]:GetVertexColor() },
		plate = plate and plate:IsShown() and plate or nil, coords = plate and plate:IsShown() and plate.text:GetText() or nil, glint = sweep ~= nil }
end
