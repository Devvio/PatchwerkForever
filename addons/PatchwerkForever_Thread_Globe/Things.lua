-- Globe (Thread): the board round the mat, and the scenes set into its corners (GLOBE-TABLE-BLUEPRINT.md,
-- milestone T5 and "The diorama"; before that the things lay on the table one by one).
--
-- Each icon in a scene is a shortcut to what a button or a menu does: nothing is done by an icon alone.
--
--   the board     at each side of the mat, where the table showed, lies a side of the board: a slab of stone
--                 with a raised rim round a sunken field, its lip a little over the mat's edge. It is at most
--                 0.40 of the picture's height wide; past it, on a wider screen, the table shows. Its
--                 picture is drawn in three blocks, one above the other: its upper and its lower corner at
--                 their own shape, and what is between them drawn out to the picture's height. The right
--                 side is the left one's picture mirrored.
--   the scenes    a small place set into each corner of the board, each one painting with its icons in it:
--                   upper left   the study: an atlas (Go To), a map (the game's World Map), the candle
--                   lower left   the post: a letter (Quest Log), a spool of thread (Route), pins (Show)
--                   upper right  the lookout: a spyglass (Find), a pocket compass (Where I Am), a ledger with
--                                its inkpot and quill (the Explorer's Ledger)
--                   lower right  the workshop: a roll of tools (Tools), dividers (Measure)
--                 A scene sits in the field's corner, against the rim. TableArt.lua (written by
--                 tools/globe_table.py) says where in a side a scene sits and how large, and where each icon
--                 is in its scene's picture.
--   pointing      the icon pointed at swells toward you and lights, and says what it does; pressed, it goes
--                 back and darkens. It is a piece cut from the scene's own picture along the icon's outline,
--                 drawn over the scene only while it is pointed at or pressed.
--   its box       for the mouse is smaller than the icon: a near miss still turns the globe.
--   by room       less than 150 points beside the mat holds no scenes and no board. A panel in the picture (the
--                 legend, the level colors' key, the dock board) lies over a scene.
--   leaning in    zooming in from the whole globe, each side of the board slides away and fades.
--   the candle    stands in the study; the candle itself, its flame and its light are Life.lua's, which
--                 dresses the scene through ns.SceneDress and lights the scenes through ns.ScenesLight.
--   opening       with Animate Opening And Closing, the scenes settle one after another as the window opens.
--   sounds        pressed, an icon makes a sound of its own stuff (Map Sounds).
--
-- Things On The Table turns the scenes and the board off. A photo, and a city's or a dungeon's map, put
-- them away.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.TABLE and ns.TABLE.scenes and ns.TABLE.side and ns.TableWing) then return end
local G = ns.G
local ART = ns.TABLE
local SIDE = ART.side

local max, min, abs, floor = math.max, math.min, math.abs, math.floor
local SWELL = 0.05                    -- an icon pointed at is drawn this much larger
local PRESSED = 0.4                   -- and pressed, this much darker for each step it goes down
local AWAY = 80                       -- leant right in, a side of the board has slid this far outward (points on a 1080 screen)
local WARM = { 1, 0.86, 0.62 }        -- the light on an icon pointed at
local DAY = 0.80                      -- by day the board and its scenes are drawn this much of their full light: the globe is brighter
local NIGHT = { 0.68, 0.70, 0.74 }    -- a scene's colour by night, against its colour by day
local CANDLE = { 0.6, 0.22 }          -- the candle's own scene: this much of the night is taken back as it burns, and this much of the scene's picture is added to it, warm
local SETTLE = { 6, 0.15, 0.09, 0.25 }        -- opening: a scene comes down this far (points), the first after this long, each this long after the one before, in this long (seconds)
-- The game's own sounds, by what an icon is made of: the first of each that this game client has.
local SOUNDS = {
	paper = { 'IG_ABILITY_PAGE_TURN' },
	book = { 'IG_SPELLBOOK_OPEN', 'IG_ABILITY_PAGE_TURN' },
	brass = { 'IG_MAINMENU_OPTION_CHECKBOX_ON' },
	leather = { 'IG_BACKPACK_OPEN', 'IG_MAINMENU_OPTION_CHECKBOX_ON' },
	wood = { 'IG_CHARACTER_INFO_TAB', 'IG_MAINMENU_OPTION_CHECKBOX_ON' },
	light = { 'IG_MAINMENU_OPTION_CHECKBOX_ON' },
	snuff = { 'IG_MAINMENU_OPTION_CHECKBOX_OFF', 'IG_MAINMENU_OPTION_CHECKBOX_ON' },
}

---------------------------------------------------------------------------
-- What each does
---------------------------------------------------------------------------
-- (each: its name, what it says under that (words, or a function that gives them), what a click does, and
-- what it is made of, for its sound; none: it makes its own)
local DOES = {
	letter = { 'Quest Log', 'Open or close the quest log.',
		function() ns.Set('globeQuestLog', not ns.Get('globeQuestLog')) end, 'paper' },
	ledger = { "Explorer's Ledger", 'What you have discovered, and when.',
		function() if ns.ShowLedger then ns.ShowLedger() end end, 'book' },
	dividers = { 'Measure', 'Drag on the globe from one place to another to measure the way between them.',
		function()
			if ns.MeasureArm then
				ns.Print('Drag on the globe from one place to another to measure the way between them.')
				ns.MeasureArm()
			end
		end, 'brass' },
	atlas = { 'Go To', 'Turn the globe to a continent, a zone or a place.',
		function(self) G.GoTo(self) end, 'book' },
	pocket_compass = { 'Where I Am', 'Turn the globe to where you are.',
		function() ns.CenterOnMe() end, 'brass' },
	spyglass = { 'Find A Place', 'Search for a place by its name.',
		function() if ns.FindAPlace then ns.FindAPlace() end end, 'brass' },
	toolroll = { 'Tools', 'Measure, take a photo, saved views and more.',
		function(self) ns.GlobeTools(self) end, 'leather' },
	pins = { 'Show', 'What is shown on the globe.',
		function(self) if ns.GlobeShowMenu then ns.GlobeShowMenu(self) end end, 'wood' },
	spool = { 'Route', 'Your route, and the stops on it.',
		function(self) if ns.GlobeRouteMenu then ns.GlobeRouteMenu(self) end end, 'wood' },
	folded_map = { 'World Map', "Open the game's world map.",
		function() if ns.GlobeGameMap then ns.GlobeGameMap() end end, 'paper' },
	candlestick = { 'Candle', function() return ns.CandleWords and ns.CandleWords() or nil end,
		function() if ns.CandleClick then ns.CandleClick() end end },
}

-- An icon's sound, by what it is made of. Under Map Sounds.
function ns.TableSound(stuff)
	local kit = rawget(_G, 'SOUNDKIT')
	if not (stuff and ns.Get('globeFxSound') and type(kit) == 'table' and PlaySound) then return end
	for _, name in ipairs(SOUNDS[stuff] or {}) do
		if kit[name] then
			pcall(PlaySound, kit[name])
			return
		end
	end
end

-- What more a scene is dressed with, by its name: called as the scene is laid, with the scene (its frame,
-- the frame over its icons, its size: Life.lua stands the candle in the study).
ns.SceneDress = {}

local scenes                          -- by name: { name, art, frame, pic, glow, top, icons, left, upper, x, y, size, placed, drop, tint }
local icons                           -- by name: { name, scene, art, does, button, piece, lit, up, over, down }
local wings                           -- the board's sides: left and right, each three blocks of the one picture (upper corner, middle, lower corner)
local state = { n = 0, day = 1, lit = 0 }

---------------------------------------------------------------------------
-- An icon
---------------------------------------------------------------------------
-- Its piece drawn over the scene as it is now: `up` is 1 pointed at (swollen and lit), 0 at rest (not drawn
-- at all: the scene's own picture shows it), below 0 pressed.
local function Put(i)
	local up, s = i.up, i.scene
	if up == 0 or not s.size then
		i.piece:Hide()
		i.lit:Hide()
		return
	end
	local box, S = i.art.box, s.size
	local k = 1 + SWELL * max(0, up)
	local w, h = (box[3] - box[1]) * S * k, (box[4] - box[2]) * S * k
	local x, y = (box[1] + box[3]) / 2 * S, (box[2] + box[4]) / 2 * S
	local tint = s.tint
	local dark = 1 + PRESSED * min(0, up)
	i.piece:ClearAllPoints()
	i.piece:SetPoint('CENTER', s.frame, 'TOPLEFT', x, -y)
	i.piece:SetSize(w, h)
	i.piece:SetVertexColor(tint[1] * dark, tint[2] * dark, tint[3] * dark)
	i.piece:Show()
	if up > 0 then
		i.lit:ClearAllPoints()
		i.lit:SetPoint('CENTER', s.frame, 'TOPLEFT', x, -y)
		i.lit:SetSize(w, h)
		i.lit:SetAlpha(0.3 * up)
		i.lit:Show()
	else
		i.lit:Hide()
	end
end

local function Tip(self, i)
	local tip = rawget(_G, 'GameTooltip')
	if type(tip) ~= 'table' then return end
	tip:SetOwner(self, 'ANCHOR_TOP')
	tip:SetText(i.does[1], 1, 0.82, 0)
	local words = i.does[2]
	if type(words) == 'function' then words = words() end
	if words and tip.AddLine then tip:AddLine(words, 1, 1, 1, true) end
	tip:Show()
end

local function Icon(s, art)
	local does = DOES[art.name]
	local b = CreateFrame('Button', nil, s.frame)
	b:SetFrameLevel(s.frame:GetFrameLevel() + 1)
	local i = { name = art.name, scene = s, art = art, does = does, button = b, up = 0, over = false, down = false }
	i.piece = b:CreateTexture(nil, 'ARTWORK', nil, 0)
	i.piece:SetTexture(art.file)
	i.piece:Hide()
	i.lit = b:CreateTexture(nil, 'ARTWORK', nil, 1)
	i.lit:SetTexture(art.file)
	if i.lit.SetBlendMode then i.lit:SetBlendMode('ADD') end
	i.lit:SetVertexColor(WARM[1], WARM[2], WARM[3])
	i.lit:Hide()
	b:SetScript('OnClick', function(self)
		ns.TableSound(does[4])
		ns.Try('the globe', does[3], self)
	end)
	b:SetScript('OnEnter', function(self)
		i.over = true
		Tip(self, i)
	end)
	b:SetScript('OnLeave', function()
		i.over = false
		local tip = rawget(_G, 'GameTooltip')
		if type(tip) == 'table' then tip:Hide() end
	end)
	b:SetScript('OnMouseDown', function() i.down = true end)
	b:SetScript('OnMouseUp', function() i.down = false end)
	b:SetScript('OnHide', function()
		i.over, i.down, i.up = false, false, 0
		Put(i)
	end)
	return i
end

---------------------------------------------------------------------------
-- A scene
---------------------------------------------------------------------------
local function Scene(name)
	local _, view = G.Frames()
	local art = ART.scenes[name]
	local f = CreateFrame('Frame', nil, view)
	-- (under the panels that show in the picture, which are six above it)
	f:SetFrameLevel(view:GetFrameLevel() + 3)
	local s = { name = name, art = art, frame = f, icons = {}, tint = { 1, 1, 1 }, drop = 0,
		upper = art.corner:sub(1, 1) == 'T', left = art.corner:sub(2, 2) == 'L' }
	-- (its shadow on the board's stone: under its picture, wider than it, and going where it goes)
	if art.shade then
		s.shade = f:CreateTexture(nil, 'BACKGROUND', nil, 0)
		s.shade:SetTexture(art.shade.file)
	end
	s.pic = f:CreateTexture(nil, 'ARTWORK', nil, 0)
	s.pic:SetTexture(art.file)
	s.pic:SetAllPoints(f)
	-- (the scene's own picture added to itself, warm: the candle's light on it)
	s.glow = f:CreateTexture(nil, 'ARTWORK', nil, 1)
	s.glow:SetTexture(art.file)
	s.glow:SetAllPoints(f)
	if s.glow.SetBlendMode then s.glow:SetBlendMode('ADD') end
	s.glow:SetVertexColor(WARM[1], WARM[2] * 0.93, WARM[3] * 0.8)
	s.glow:Hide()
	for _, a in ipairs(art.icons) do
		if DOES[a.name] then
			local i = Icon(s, a)
			s.icons[#s.icons + 1] = i
			icons[a.name] = i
		end
	end
	-- (what stands on the painting, over its icons: the candle)
	s.top = CreateFrame('Frame', nil, f)
	s.top:SetAllPoints(f)
	s.top:SetFrameLevel(f:GetFrameLevel() + 2)
	f:Hide()
	return s
end

local function Scenes()
	if scenes then return scenes end
	local window = G.Frames()
	scenes, icons, wings = {}, {}, {}
	for _, name in ipairs(ART.sceneOrder) do
		if ART.scenes[name] then scenes[name] = Scene(name) end
	end
	-- (the board's sides: over the table and the mat's edge, under the night's dark and the lights on the table)
	-- (each side's shadow under it, on the table and on the mat's edge: blocks 4 to 6)
	for i = 1, 2 do
		wings[i] = {}
		for j = 1, 6 do
			local shade = j > 3
			if not shade or SIDE.shade then
				local t = window:CreateTexture(nil, 'BACKGROUND', nil, shade and 3 or 4)
				t:SetTexture(shade and SIDE.shade.file or SIDE.file)
				if not shade then t:SetVertexColor(DAY, DAY, DAY) end
				t:Hide()
				wings[i][j] = t
			end
		end
	end
	return scenes
end

-- A scene's frame where it is now: its corner, slid away as far as you have leant in, and lifted as far as
-- it has yet to settle.
local function Place(s)
	local _, view = G.Frames()
	s.frame:ClearAllPoints()
	s.frame:SetPoint('TOPLEFT', view, 'TOPLEFT', s.x + (state.away or 0) * (s.left and -1 or 1), -s.y + s.drop)
end

-- A scene's colour: darker by night, the candle's own less so and warmed as the candle burns.
local function Tint(s)
	local dark = 1 - state.day
	local lit = s.name == state.candle and state.lit or 0
	dark = dark * (1 - CANDLE[1] * lit)
	local t = s.tint
	for i = 1, 3 do t[i] = DAY - max(0, DAY - NIGHT[i]) * dark end
	s.pic:SetVertexColor(t[1], t[2], t[3])
	local glow = CANDLE[2] * lit * (1 - state.day) * (1 + 0.08 * (state.flicker or 0))
	if glow > 0.004 then
		s.glow:SetAlpha(min(1, glow))
		s.glow:Show()
	else
		s.glow:Hide()
	end
	for _, i in ipairs(s.icons) do
		if i.up ~= 0 then Put(i) end
	end
end

-- For Life.lua: how much of day there is (1 by day, 0 by night), how far the candle is lit, how its flame
-- flickers just now, and the scene the candle stands in.
function ns.ScenesLight(day, lit, flicker, candle)
	day, lit, flicker = floor(day * 100 + 0.5) / 100, floor(lit * 100 + 0.5) / 100, floor((flicker or 0) * 20 + 0.5) / 20
	if day == state.day and lit == state.lit and flicker == state.flicker and candle == state.candle then return end
	local all = day ~= state.day or candle ~= state.candle
	state.day, state.lit, state.flicker, state.candle = day, lit, flicker, candle
	for name, s in pairs(scenes or {}) do
		if all or name == candle then Tint(s) end
	end
end

---------------------------------------------------------------------------
-- Laying it out
---------------------------------------------------------------------------
-- The board as the picture is now: how wide a side of it is, where the left side's outer edge is (points
-- from the picture's left; the right side is the same from the picture's right), a scene's size, and how far
-- a scene lies in from its side's outer edge, an upper one from the picture's top, a lower one from its foot.
local function Board()
	local window = G.Frames()
	local wing = ns.TableWing()
	local _, vh = G.Size()
	local lap = SIDE.over * window:GetHeight()
	local w = min(wing, SIDE.most * vh) + lap
	return w, wing + lap - w, SIDE.scene[4] * w, SIDE.scene[1] * w, SIDE.scene[2] * w, SIDE.scene[3] * w
end

-- A block of the side's picture (u0 to u1 across it, v0 to v1 down it), drawn from x0 to x1 and from y0 to
-- y1 in the globe's picture (points from its left and from its top): only what lies in the window is drawn.
local function Block(tex, x0, x1, y0, y1, u0, u1, v0, v1, alpha)
	local window = G.Frames()
	x0, x1 = x0 + G.EDGE_LEFT, x1 + G.EDGE_LEFT
	local a, b = max(0, x0), min(window:GetWidth(), x1)
	if alpha < 0.004 or b - a < 0.5 or y1 - y0 < 0.5 then
		tex:Hide()
		return
	end
	local k = (u1 - u0) / (x1 - x0)
	tex:ClearAllPoints()
	tex:SetPoint('TOPLEFT', window, 'TOPLEFT', a, -(G.EDGE_TOP + y0))
	tex:SetSize(b - a, y1 - y0)
	tex:SetTexCoord(u0 + (a - x0) * k, u0 + (b - x0) * k, v0, v1)
	tex:SetAlpha(alpha)
	tex:Show()
end

-- One side of the board, from x to x + w in the globe's picture and as high as the picture: the left one's
-- picture, or for the right side the same picture mirrored. Its two corners are as high as the picture has
-- them at this width; what is between them fills the rest.
local function Side(set, left, x, w, vh, alpha)
	local corner = min(SIDE.cut / SIDE.shape * w, vh / 2)
	local u0, u1 = left and 0 or 1, left and 1 or 0
	Block(set[1], x, x + w, 0, corner, u0, u1, 0, SIDE.cut, alpha)
	Block(set[2], x, x + w, corner, vh - corner, u0, u1, SIDE.cut, 1 - SIDE.cut, alpha)
	Block(set[3], x, x + w, vh - corner, vh, u0, u1, 1 - SIDE.cut, 1, alpha)
	-- its shadow: the same three blocks of a picture with room round the side, no further up or down than
	-- the window reaches
	local A = SIDE.shade
	if not (A and set[4]) then return end
	local window = G.Frames()
	local pad = A.pad * w
	local top = -min(pad, G.EDGE_TOP)
	local foot = vh + max(0, min(pad, window:GetHeight() - G.EDGE_TOP - vh))
	Block(set[4], x - pad, x + w + pad, top, corner, u0, u1, A.cut * (top + pad) / (corner + pad), A.cut, alpha)
	Block(set[5], x - pad, x + w + pad, corner, vh - corner, u0, u1, A.cut, 1 - A.cut, alpha)
	Block(set[6], x - pad, x + w + pad, vh - corner, foot, u0, u1, 1 - A.cut, 1 - A.cut * (vh + pad - foot) / (corner + pad), alpha)
end

local function Lay()
	local window, view = G.Frames()
	if not view then return end
	local wing, least, lean = ns.TableWing()
	lean = floor(lean * 50 + 0.5) / 50
	local on = ns.Get('globeTable') and ns.Get('globeThings') and wing >= least and lean < 0.98
		and not (ns.FlatOn and ns.FlatOn()) and not (ns.PhotoOn and ns.PhotoOn()) and true or false
	if not (on or scenes) then return end
	local vw, vh = G.Size()
	local wh = window:GetHeight()
	local sign = table.concat({ on and 1 or 0, vw, vh, wh, floor(wing * 10 + 0.5), lean }, ',')
	if sign == state.sign then return end
	state.sign = sign
	local all = Scenes()
	local w, x0, S, inX, inTop, inFoot = Board()
	local scale = max(0.7, min(1.3, wh / 1080))
	state.side, state.slab, state.n, state.on = S, w, 0, on
	state.away = AWAY * scale * lean
	local alpha = max(0, min(1, 1 - lean))
	for _, name in ipairs(ART.sceneOrder) do
		local s = all[name]
		if s then
			s.placed = on
			if on then
				s.size = S
				s.x, s.y = s.left and x0 + inX or vw - x0 - inX - S, s.upper and inTop or vh - inFoot - S
				s.frame:SetSize(S, S)
				if s.shade then
					local more = (s.art.shade.size - 1) / 2 * S
					s.shade:ClearAllPoints()
					s.shade:SetPoint('TOPLEFT', s.frame, 'TOPLEFT', -more, more)
					s.shade:SetPoint('BOTTOMRIGHT', s.frame, 'BOTTOMRIGHT', more, -more)
				end
				s.frame:SetAlpha(alpha)
				s.alpha = alpha
				Place(s)
				for _, i in ipairs(s.icons) do
					local hit = i.art.hit
					i.button:ClearAllPoints()
					i.button:SetPoint('TOPLEFT', s.frame, 'TOPLEFT', hit[1] * S, -hit[2] * S)
					i.button:SetSize((hit[3] - hit[1]) * S, (hit[4] - hit[2]) * S)
					Put(i)
					state.n = state.n + 1
				end
				Tint(s)
				s.frame:Show()
				local dress = ns.SceneDress[name]
				if dress then dress(s) end
			else
				s.frame:Hide()
			end
		end
	end
	-- the board's two sides, each one's lip a little over the mat's edge
	if on then
		Side(wings[1], true, x0 - state.away, w, vh, alpha)
		Side(wings[2], false, vw - x0 - w + state.away, w, vh, alpha)
	else
		for i = 1, 2 do
			for _, t in pairs(wings[i]) do t:Hide() end
		end
	end
end

ns.GlobeOn('place', Lay)
ns.GlobeOn('show', Lay)
ns.GlobeOn('paint', Lay)
-- Opening: the scenes settle one after another (not with Reduce Motion).
ns.GlobeOn('show', function()
	state.opened = (ns.Get('globeFxOpen') and not ns.Still()) and 0 or nil
end)
ns.OnSetting(function(key)
	if (key == 'globeThings' or key == 'globeTable') and G.Frames() then Lay() end
end)

-- An icon swells as it is pointed at and goes down as it is pressed, quickly but not at once (at once with
-- Reduce Motion).
ns.GlobeOn('frame', function(elapsed)
	if not (scenes and state.on) then return end
	elapsed = elapsed or 0
	local still = ns.Still()
	local opened = state.opened
	if opened then
		opened = opened + elapsed
		state.opened = opened < SETTLE[2] + SETTLE[3] * #ART.sceneOrder + SETTLE[4] and opened or nil
	end
	for n, name in ipairs(ART.sceneOrder) do
		local s = scenes[name]
		if s and s.placed then
			-- (settling: from a few points up, down to its place)
			local left = state.opened and max(0, min(1, 1 - (opened - SETTLE[2] - SETTLE[3] * n) / SETTLE[4])) or 0
			local drop = SETTLE[1] * left * left
			if drop ~= s.drop then
				s.drop = drop
				Place(s)
			end
			for _, i in ipairs(s.icons) do
				local to = i.down and -0.5 or (i.over and 1 or 0)
				if i.up ~= to then
					local step = still and 1 or min(1, elapsed * 16)
					i.up = i.up + (to - i.up) * step
					if abs(to - i.up) < 0.02 then i.up = to end
					Put(i)
				end
			end
		end
	end
end)

-- For Life.lua. A scene as it is kept here (its frame, the frame over its icons, its size, whether it is
-- laid now), or nothing.
function ns.SceneOf(name) return scenes and scenes[name] or nil end
-- Where a point of a scene's picture (u from its left, v from its top) is in the globe's picture now, from
-- the left and from the top, slid as far toward its side as leaning in has slid the scene; the scene's
-- size; and whether the scene is laid. Worked out whether or not it is laid.
function ns.SceneSpot(name, u, v)
	local a = ART.scenes[name]
	local window, view = G.Frames()
	if not (a and view) then return nil end
	local wing, least, lean = ns.TableWing()
	lean = floor(lean * 50 + 0.5) / 50
	local vw, vh = G.Size()
	local _, x0, S, inX, inTop, inFoot = Board()
	local left, upper = a.corner:sub(2, 2) == 'L', a.corner:sub(1, 1) == 'T'
	local x = left and x0 + inX or vw - x0 - inX - S
	if wing < least then
		-- (no room for scenes: as a smaller one would lie in the picture's own corner)
		S, inTop, inFoot = 0.3 * vh, 0, 0
		x = left and 0 or vw - S
	end
	local away = AWAY * max(0.7, min(1.3, window:GetHeight() / 1080)) * lean * (left and -1 or 1)
	local s = scenes and scenes[name]
	return x + away + u * S, (upper and inTop or vh - inFoot - S) + v * S, S, s and s.placed or false
end

-- For the checks outside the game.
function ns.ThingsState()
	local shown, at, swollen, placed = {}, {}, {}, {}
	for name, i in pairs(icons or {}) do
		shown[name] = i.scene.placed and true or false
		swollen[name] = i.up
		at[name] = i.scene.name
	end
	local n = 0
	for name, s in pairs(scenes or {}) do
		if s.placed then
			n = n + 1
			placed[name] = { s.x, s.y, s.size, s.alpha, s.tint[1], s.glow:IsShown() and true or false }
		end
	end
	return { shown = shown, at = at, swollen = swollen, scenes = placed, n = scenes and state.on and state.n or 0, s = n,
		side = state.side, slab = state.slab, away = state.away, opening = state.opened ~= nil,
		wings = wings and ((wings[1][3]:IsShown() and 1 or 0) + (wings[2][3]:IsShown() and 1 or 0)) or 0 }
end

-- An icon's button (the checks press it).
function ns.ThingButton(name) return icons and icons[name] and icons[name].button or nil end
