-- Globe (Thread): the book that opens over the globe: its boards and leaves, how it opens, shuts and turns a page, its inks.
--
-- What is written in it is the others': the list on its left page (QuestLog.lua), the quest on its right (BookPage.lua), with
-- where that is done (BookMap.lua). What they share is in ns.Book: its frames, and how it stands now.
local ADDON, ns = ...
if not (ns.linked and ns.Marks and ns.GlobeSide) then return end
local G, Marks = ns.G, ns.Marks
local Choice, Following = ns.Base.Choice, ns.Base.Following
local min, max, abs, floor, sin, cos, pi = math.min, math.max, math.abs, math.floor, math.sin, math.cos, math.pi

-- How it stands now, and its frames, for the files that write in it.
-- (Where two pages would be too narrow to be read it shows one at a time, as large as the picture allows: B.one. B.side is
-- then the page that lies open, 'list' or 'page'.)
local B = { side = 'list', rows = {}, list = {}, quests = {}, read = {}, laid = {}, phase = 0, target = 0, turn = 1, dirty = true, since = 0 }
--   dim, book, lid       the shade over the globe, the book, and its turning leaves
--   left, right          the two pages' words
--   rows, list           the left page's rows, used again for each drawing; what they show now, in order
--   quests               your quests as last read
--   folded               the headings folded (by their words), kept for this character
--   read                 how far down each quest's page was read
--   picked, asking       the quest selected (its id), or a journal stop's key; true while Abandon asks first
--   shown                what the right page shows now
--   phase, target        0 shut, 1 open; and which way it is going
--   turn                 the right page turning: 0 to 1, 1 at rest
--   laid                 the size the book was laid out for
ns.Book = B
-- What is kept of the book for this character: { at = the quest it lay open at, folded = { [heading] = true }, seen = { [quest] = how far
-- each of its objectives was, '4,0' } }. B.was: what was seen before it was opened, this time.
function B.Kept()
	local mine = ns.Mine()
	if type(mine.book) ~= 'table' then mine.book = {} end
	return mine.book
end
B.folded = setmetatable({}, {
	__index = function(_, heading) return (B.Kept().folded or {})[heading] end,
	__newindex = function(_, heading, on)
		local kept = B.Kept()
		kept.folded = kept.folded or {}
		kept.folded[heading] = on
	end,
})
local log = rawget(_G, 'C_QuestLog') or {}

local ART = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Journal\\'
local PLAIN = 'Interface\\Buttons\\WHITE8x8'
local ASPECT = 1.5                    -- the open book, its width to its height
local FILLS = 0.95                    -- of the picture the open book takes at most
local NARROW = 300                    -- a page whose words have less room than this (at Text Size 100) is shown alone
local WIDEST = 1.12                   -- a page alone, its width to its height at most
local RIM = 0.024                     -- the boards round the pages (parts of the book's width)
local OPEN, CLOSE, TURN = 0.6, 0.3, 0.3   -- seconds: the book opening, shutting, and a page turning
local LEAVES = 6                      -- leaves seen under the two pages together
local DIM = 0.5                       -- how dark the globe is behind the open book
local EVERY = 3                       -- the book is read again this often while it is open (seconds)
local INK = { 0.20, 0.12, 0.05 }
local INK_SOFT = { 0.27, 0.18, 0.09 }
local INK_FADED = { 0.42, 0.33, 0.23 }
local INK_RED = { 0.55, 0.08, 0.06 }
local INK_GREEN = { 0.08, 0.32, 0.05 }
local RUBRIC = { 0.42, 0.09, 0.04 }   -- headings, red-brown as a scribe's

local function Room(n) return floor(n * max(1, ns.TextScale()) + 0.5) end     -- room for words, with larger text more of it (Text Size)

local function Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if ok then return a, b, c end
	return nil
end

local function Smooth(x)
	if x <= 0 then return 0 elseif x >= 1 then return 1 end
	return x * x * (3 - 2 * x)
end

local function Shown() return B.dim ~= nil and B.dim:IsShown() end
local function Open() return Shown() and B.target == 1 end
local Still = ns.Still

-- The quest selected in the journal, while it is open: Quests.lua and QuestAreas.lua pick it out on the globe.
function ns.QuestLogPicked()
	if Open() and type(B.picked) == 'number' then return B.picked end
	return nil
end
-- Whether the journal lies over the globe (the globe then takes no pointing: Globe.lua, Marks.lua, Places.lua).
function ns.GlobeCovered() return Open() end

---------------------------------------------------------------------------
-- Ink
---------------------------------------------------------------------------
-- A font of the game's, where this client has it; scale: larger than the game's own by this much (the
-- book's words are read on paper, at length: a little larger than the game's quest log has them).
-- (the size is the font object's own, never the font string's: a size set on the font string stays after
-- SetFontObject in this client, and scaling that again at each drawing grew the words every few seconds)
local function Font(fs, name, fallback, scale)
	local key = rawget(_G, name) and name or fallback
	fs:SetFontObject(key)
	local object = rawget(_G, key)
	if type(object) == 'table' and object.GetFont and fs.SetFont then
		local file, size, flags = object:GetFont()
		if type(file) == 'string' and tonumber(size) then fs:SetFont(file, size * (scale or 1) * ns.TextScale(), flags or '') end
	end
end

-- Words in ink: no shadow under them (with Bolder Text, one in their own colour beside them: Globe.lua).
local function Ink(fs, c)
	fs:SetTextColor(c[1], c[2], c[3])
	if not ns.TextBold(fs, c[1], c[2], c[3]) and fs.SetShadowOffset then fs:SetShadowOffset(0, 0) end
end

local function Showing(region, on)
	if on then region:Show() else region:Hide() end
end

local function Word(name, fallback)
	local word = rawget(_G, name)
	return type(word) == 'string' and word ~= '' and word or fallback
end

-- One of the game's colors, darkened to read as ink on the page
-- (no lighter to the eye than DARKEST: the game's yellow and green are bright on dark, not on paper; so it has
-- 4.5 to 1 on the page, tools/globe_contrast.py).
local DARKEST = 0.062
local function OnPaper(r, g, b)
	local k = min(0.6, (DARKEST / max(ns.Light(r, g, b), 0.001)) ^ (1 / 2.2))
	return { r * k, g * k, b * k }
end
-- The color the game writes a quest of this level in, for your level: only the level is written in it.
local function LevelInk(level)
	local c = level and Ask(rawget(_G, 'GetQuestDifficultyColor'), level)
	return type(c) == 'table' and c.r and OnPaper(c.r, c.g, c.b) or INK_SOFT
end

local Coloured = ns.Coloured

---------------------------------------------------------------------------
-- The book
---------------------------------------------------------------------------
-- A leaf swinging over the spine: angle 0 lies over the right (its face up), pi over the left (its back
-- up). It narrows as it rises, its far edge a little taller (nearer you), and darker as it turns from
-- the light. x0: where the spine is; top: how far down the book it starts; width, height: the leaf's.
local function Swing(t, theta, face, back, x0, top, width, height)
	local c = cos(theta)
	local w = width * abs(c)
	if w < 1 then
		t:Hide()
		return
	end
	local k = height * 0.07 * sin(theta)
	local file = c >= 0 and face or back
	if t.file ~= file then
		t.file = file
		t:SetTexture(file)
	end
	t:ClearAllPoints()
	if c >= 0 then
		t:SetPoint('TOPLEFT', B.book, 'TOPLEFT', x0, -top)
		t:SetVertexOffset(1, 0, 0)
		t:SetVertexOffset(2, 0, 0)
		t:SetVertexOffset(3, 0, k)
		t:SetVertexOffset(4, 0, -k)
	else
		t:SetPoint('TOPRIGHT', B.book, 'TOPLEFT', x0, -top)
		t:SetVertexOffset(1, 0, k)
		t:SetVertexOffset(2, 0, -k)
		t:SetVertexOffset(3, 0, 0)
		t:SetVertexOffset(4, 0, 0)
	end
	t:SetSize(w, height)
	t.shade = 0.5 + 0.5 * abs(c)
	t:Show()
end

-- (how much a picture shows is in its colour's alpha alone: this client keeps one alpha for a picture)
local function Tint(t, b, a)
	t:SetVertexColor(b, b, b, a)
end

---------------------------------------------------------------------------
-- Depth: the shadows in and on the book
---------------------------------------------------------------------------
B.depth = {}                      -- the fold at the spine, the pages' corners, the ribbon's shadow, the leaves'

local function Shadow(parent, file, layer, sub)
	local t = parent:CreateTexture(nil, layer, nil, sub)
	t:SetTexture(ART .. file)
	t:Show()
	return t
end

-- A soft shadow under a frame on the page: down and to the right of it (the light is at the upper left). Nine
-- pieces of the soft picture, its corners kept square and its sides stretched, so it is as soft along a long
-- side as a short one; they follow the frame's size, and show and hide with it.
local NINE = {
	-- { a corner of the frame, the offset's sign across and down, the picture's piece }, then the sides', the middle
	{ 'TOPLEFT', 'TOPLEFT', 0, 0, 0, 0.5, 0, 0.5 }, { 'TOPRIGHT', 'TOPRIGHT', 0, 0, 0.5, 1, 0, 0.5 },
	{ 'BOTTOMLEFT', 'BOTTOMLEFT', 0, 0, 0, 0.5, 0.5, 1 }, { 'BOTTOMRIGHT', 'BOTTOMRIGHT', 0, 0, 0.5, 1, 0.5, 1 },
}
local function Under(frame, spread, dx, dy, strength)
	local c = 2 * spread
	local L, R, T, D = -spread + dx, spread + dx, spread + dy, -spread + dy
	local out = {}
	local function Piece(u0, u1, v0, v1)
		local t = Shadow(frame, 'soft', 'BACKGROUND', -8)
		t:SetTexCoord(u0, u1, v0, v1)
		t:SetVertexColor(0, 0, 0, strength)
		out[#out + 1] = t
		return t
	end
	for _, n in ipairs(NINE) do
		local t = Piece(n[5], n[6], n[7], n[8])
		t:SetSize(c, c)
		t:SetPoint(n[1], frame, n[2], n[1]:find('LEFT') and L or R, n[1]:find('TOP') and T or D)
	end
	local a, b = 0.49, 0.51                               -- (one line of the picture, stretched along a side)
	local t = Piece(a, b, 0, 0.5)                         -- top
	t:SetPoint('TOPLEFT', frame, 'TOPLEFT', L + c, T)
	t:SetPoint('BOTTOMRIGHT', frame, 'TOPRIGHT', R - c, T - c)
	t = Piece(a, b, 0.5, 1)                               -- bottom
	t:SetPoint('TOPLEFT', frame, 'BOTTOMLEFT', L + c, D + c)
	t:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', R - c, D)
	t = Piece(0, 0.5, a, b)                               -- left
	t:SetPoint('TOPLEFT', frame, 'TOPLEFT', L, T - c)
	t:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMLEFT', L + c, D + c)
	t = Piece(0.5, 1, a, b)                               -- right
	t:SetPoint('TOPLEFT', frame, 'TOPRIGHT', R - c, T - c)
	t:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', R, D + c)
	t = Piece(a, b, a, b)                                 -- the middle
	t:SetPoint('TOPLEFT', frame, 'TOPLEFT', L + c, T - c)
	t:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', R - c, D + c)
	return out
end

-- The shadow a rising leaf throws on the page beside it: widest and darkest as it stands up, at its free edge.
-- theta, x0, top, width, height: the leaf's, as Swing has them.
local function Cast(t, theta, x0, top, width, height)
	local c, up = cos(theta), sin(theta)
	local reach = min(width * 0.3 * up, width * (1 - abs(c)))
	if reach < 1 or up < 0.02 then
		t:Hide()
		return
	end
	t:ClearAllPoints()
	if c >= 0 then
		t:SetPoint('TOPLEFT', B.book, 'TOPLEFT', x0 + width * c, -top)
		t:SetTexCoord(0, 1, 0, 1)
	else
		t:SetPoint('TOPRIGHT', B.book, 'TOPLEFT', x0 + width * c, -top)
		t:SetTexCoord(1, 0, 0, 1)
	end
	t:SetSize(reach, height)
	t:SetVertexColor(0, 0, 0, 0.45 * up)
	t:Show()
end

local function BuildDepth()
	-- the fold: each page darker into the spine, over the painted shade (it reads as a page curving down)
	B.depth.foldL = Shadow(B.book, 'gutter', 'BORDER', 2)
	B.depth.foldL:SetTexCoord(1, 0, 0, 1)
	B.depth.foldR = Shadow(B.book, 'gutter', 'BORDER', 2)
	-- the pages' corners a little darker: the light falls on their middle
	B.depth.cornersL = Shadow(B.book, 'vignette', 'BORDER', 1)
	B.depth.cornersR = Shadow(B.book, 'vignette', 'BORDER', 1)
	-- the leaves under each page, a little of each seen at its outer edge
	B.depth.leaves = {}
	for side = -1, 1, 2 do
		for n = 1, LEAVES do
			local t = B.book:CreateTexture(nil, 'BACKGROUND', nil, 7 - n)
			t:SetTexture(PLAIN)
			t.side, t.n = side, n
			B.depth.leaves[#B.depth.leaves + 1] = t
		end
	end
	-- the leaves' shadows on the pages under them, as they turn
	B.depth.castCover = Shadow(B.lid, 'gutter', 'OVERLAY', 0)
	B.depth.castSheet = Shadow(B.lid, 'gutter', 'OVERLAY', 0)
	B.depth.castCover:Hide()
	B.depth.castSheet:Hide()
	-- the ribbon's shadow on the page it lies on
	B.depth.ribbon = Shadow(B.lid, 'ribbon', 'ARTWORK', -1)
	B.depth.ribbon:SetVertexColor(0, 0, 0, 0.4)
	B.depth.ribbon:SetPoint('TOPLEFT', B.ribbon, 'TOPLEFT', 2, -3)
	B.depth.ribbon:SetPoint('BOTTOMRIGHT', B.ribbon, 'BOTTOMRIGHT', 4, -5)
	-- the overview: lifted off the page on a soft shadow, its map's edges pressed in
	B.depth.overview = Under(B.overview, 7, 3, -4, 0.5)
	B.depth.press = Shadow(B.overview, 'press', 'ARTWORK', 0)
	B.depth.press:SetAllPoints(B.overview)
	B.depth.press:SetVertexColor(0, 0, 0, 0.35)
	-- (and a second line inside its edge, as a plate presses one into the paper)
	local plate = {}
	for i, at in ipairs({ { 'TOPLEFT', 4, -4, 'TOPRIGHT', -4, -4 }, { 'BOTTOMLEFT', 4, 4, 'BOTTOMRIGHT', -4, 4 },
		{ 'TOPLEFT', 4, -4, 'BOTTOMLEFT', 4, 4 }, { 'TOPRIGHT', -4, -4, 'BOTTOMRIGHT', -4, 4 } }) do
		local e = B.overview:CreateTexture(nil, 'OVERLAY')
		e:SetTexture(PLAIN)
		e:SetVertexColor(INK[1], INK[2], INK[3], 0.3)
		e:SetPoint(at[1], B.overview, at[1], at[2], at[3])
		e:SetPoint(at[4], B.overview, at[4], at[5], at[6])
		if i <= 2 then e:SetHeight(1) else e:SetWidth(1) end
		plate[i] = e
	end
	B.depth.plate = plate
	-- the portrait: its ring lifted on a round shadow, what is in it sunk in a well
	B.depth.ring = Shadow(B.portrait, 'round', 'BACKGROUND', -8)
	B.depth.ring:SetPoint('CENTER', B.portrait.ring, 'CENTER', 3, -4)
	B.depth.ring:SetVertexColor(0, 0, 0, 0.55)
	B.depth.well = Shadow(B.portrait.over, 'well', 'ARTWORK', 0)
	B.depth.well:SetPoint('CENTER', B.portrait.ring, 'CENTER', 0, 0)
	B.depth.well:SetVertexColor(0, 0, 0, 0.7)
	-- each button on a little shadow of its own
	B.depth.buttons = {}
	for _, b in ipairs({ B.routeButton, B.showButton, B.yesButton, B.noButton }) do
		B.depth.buttons[#B.depth.buttons + 1] = Under(b, 4, 2, -3, 0.5)
	end
end

-- The shadows laid out for the book's size (Layout's).
local function DepthLayout(W, rim, pw, ph)
	B.depth.foldL:SetSize(pw * 0.2, ph)
	B.depth.foldL:SetPoint('TOPRIGHT', B.pageL, 'TOPRIGHT', 0, 0)
	B.depth.foldR:SetSize(pw * 0.2, ph)
	B.depth.foldR:SetPoint('TOPLEFT', B.pageR, 'TOPLEFT', 0, 0)
	local step = max(1, rim * (B.one and 0.05 or 0.1))
	for _, t in ipairs(B.depth.leaves) do
		local page, edge = t.side < 0 and B.pageL or B.pageR, t.side < 0 and 'LEFT' or 'RIGHT'
		t:ClearAllPoints()
		t:SetPoint('TOP' .. edge, page, 'TOP' .. edge, t.side * step * t.n, -ph * 0.006 * t.n - 3)
		t:SetPoint('BOTTOM' .. edge, page, 'BOTTOM' .. edge, t.side * step * t.n, ph * 0.006 * t.n + 3)
		t:SetWidth(step * 3)
	end
	B.depth.cornersL:SetAllPoints(B.pageL)
	B.depth.cornersR:SetAllPoints(B.pageR)
end

-- The shadows as the book stands (Pose's): l and r, how much of the left and the right page is there; theta, the cover's.
local function DepthPose(W, H, rim, l, r, theta)
	B.depth.foldL:SetVertexColor(0, 0, 0, 0.38 * l)
	B.depth.foldR:SetVertexColor(0, 0, 0, 0.38 * r)
	B.depth.cornersL:SetVertexColor(0, 0, 0, 0.22 * l)
	B.depth.cornersR:SetVertexColor(0, 0, 0, 0.22 * r)
	B.depth.ribbon:SetShown(B.ribbon:IsShown())
	-- (the further down the list, the more of them lie at the left)
	local left = floor((B.through or 0) * (LEAVES - 2) + 0.5) + 1
	for _, t in ipairs(B.depth.leaves) do
		local there = t.n <= (B.one and (t.side < 0 and B.side == 'list' and 0 or LEAVES - left) or t.side < 0 and left or LEAVES - left)
		local light = 0.94 - 0.05 * t.n - (t.n % 2) * 0.16
		t:SetVertexColor(light, light * 0.77, light * 0.42, there and (t.side < 0 and l or r) or 0)
	end
	if l < 1 and not B.one and theta > 0 then Cast(B.depth.castCover, theta, W / 2, 0, W / 2, H) else B.depth.castCover:Hide() end
	if B.turn < 1 and not B.one then
		Cast(B.depth.castSheet, pi * Smooth(B.turn), W / 2, rim, W / 2 - rim, H - 2 * rim)
	else
		B.depth.castSheet:Hide()
	end
end

-- With Aged Paper off (so with Easy To Read) the pages are plain too: no stains behind the words, and lighter.
local SHEET = { 0.97, 0.90, 0.72, 0.85 }

-- The book as it stands at this moment of its opening (phase: 0 shut, 1 open) and of a page's turning.
local function Pose()
	local W, H = B.laid.W, B.laid.H
	if not W then return end
	local rim = W * RIM
	local p = B.phase
	local fade = Smooth(p / 0.15)
	local theta = pi * Smooth((p - 0.12) / 0.58)
	local land = Smooth((p - 0.68) / 0.1)
	-- (shut, the cover is in the middle of the picture; it slides left as it opens, as a book opened in the hand)
	B.book:ClearAllPoints()
	B.book:SetPoint('CENTER', B.dim, 'CENTER', B.one and 0 or -(W / 4) * (1 - Smooth(theta / pi)), 0)
	B.book:SetAlpha(fade)
	B.dim.shade:SetVertexColor(0, 0, 0, DIM * fade)
	-- the cover swinging over, its inside landing where the left board and page lie
	local one, list = B.one, B.side == 'list'
	if one and theta < pi / 2 then                          -- (a page alone: the cover is as wide as the book, and gone once it stands)
		Swing(B.cover, theta, ART .. 'cover', ART .. 'cover_in', 0, 0, W, H)
		Tint(B.cover, B.cover.shade or 1, 1)
	elseif land < 1 and not one then
		Swing(B.cover, theta, ART .. 'cover', ART .. 'cover_in', W / 2, 0, W / 2, H)
		Tint(B.cover, B.cover.shade or 1, 1 - land)
	else
		B.cover:Hide()
	end
	local l, r = one and (list and 1 or 0) or land, one and list and 0 or 1
	Tint(B.boardL, 1, one and 0 or land)
	Tint(B.pageL, 1, l)
	Tint(B.pageR, 1, r)
	local plain = not ns.Get('globeAge') and SHEET[4] or 0
	B.plain[1]:SetVertexColor(SHEET[1], SHEET[2], SHEET[3], plain * l)
	B.plain[2]:SetVertexColor(SHEET[1], SHEET[2], SHEET[3], plain * r)
	-- (the two pages of your quests, or those the other chapters share)
	local left, right = B.left, B.right
	if B.pages.left then
		-- (only those that do not lie open are hidden: a page hidden, were it for a moment, loses the press and the writing on it)
		local hideL, hideR = B.pages.left, B.pages.right
		if B.chapter then left, right, hideL, hideR = hideL, hideR, left, right end
		hideL:Hide()
		hideR:Hide()
	end
	left:SetShown(l > 0 and not (one and not list))
	right:SetShown(r > 0)
	B.PoseTabs(p > 0.9)
	B.ribbon:SetShown(one and not list or not one and land > 0.5)
	-- the right page: its words come as the cover lifts, and again as a page turns over them
	local words = Smooth((p - 0.4) / 0.3)
	if B.turn < 1 and one then
		-- (the leaf lifts off the page that comes; going back to the list it is laid down, and the list is on it)
		local up = pi / 2 * (list and 1 - Smooth(B.turn) or Smooth(B.turn))
		Swing(B.sheet, up, ART .. 'page_r', ART .. 'page_l', rim, rim, W - 2 * rim, H - 2 * rim)
		Tint(B.sheet, B.sheet.shade or 1, 1)
		words = words * Smooth((B.turn - (list and 0.7 or 0.15)) / (list and 0.3 or 0.5))
	elseif B.turn < 1 then
		Swing(B.sheet, pi * Smooth(B.turn), ART .. 'page_r', ART .. 'page_l', W / 2, rim, W / 2 - rim, H - 2 * rim)
		Tint(B.sheet, B.sheet.shade or 1, 1)
		words = words * Smooth((B.turn - 0.15) / 0.5)
	else
		B.sheet:Hide()
	end
	left:SetAlpha(one and words or Smooth((p - 0.72) / 0.2))
	right:SetAlpha(words)
	B.closeButton:SetShown(p > 0.9)
	DepthPose(W, H, rim, l, r, theta)
end

-- The book laid out for the picture's size now: as large as fits, two pages of 3:4, or one page where those would be too
-- narrow. True when it changed.
local function Layout()
	local _, view = G.Frames()
	local vw, vh = view:GetWidth(), view:GetHeight()
	local W = floor(min(vw * FILLS, vh * FILLS * ASPECT))
	local H = floor(W / ASPECT)
	-- (the words have 0.83 of a page's width)
	local one = (W / 2 - W * RIM) * 0.83 < NARROW * ns.TextScale()
	if one then
		H = floor(vh * FILLS)
		W = floor(min(vw * FILLS, H * WIDEST))
		H = floor(min(H, W * 1.5))
	end
	if B.laid.W == W and B.laid.H == H and B.one == one then return false end
	B.laid.W, B.laid.H, B.one = W, H, one
	local rim = W * (one and 2 or 1) * RIM
	local pw, ph = (one and W - rim or W / 2) - rim, H - 2 * rim
	local pageAt = one and rim or W / 2                      -- (where the right page begins)
	B.book:SetSize(W, H)
	B.shadow:ClearAllPoints()
	B.shadow:SetPoint('TOPLEFT', B.book, 'TOPLEFT', -W * 0.02, H * 0.01)
	B.shadow:SetPoint('BOTTOMRIGHT', B.book, 'BOTTOMRIGHT', W * 0.035, -H * 0.05)
	B.boardL:SetSize(W / 2, H)
	B.boardR:SetSize(one and W or W / 2, H)
	B.boardR:SetTexCoord(one and 0 or 0.5, 1, 0, 1)
	B.pageL:SetSize(pw, ph)
	B.pageR:SetSize(pw, ph)
	for _, t in ipairs(B.plain) do t.mask:SetSize(pw * 2.1, ph * 2.1) end      -- (the picture of it is soft at half its size)
	B.pageL:SetPoint('TOPLEFT', B.book, 'TOPLEFT', rim, -rim)
	B.pageR:SetPoint('TOPLEFT', B.book, 'TOPLEFT', pageAt, -rim)
	-- (the words keep off the pages' edges, and further off the spine, where the page curves down)
	-- (at the right of each page is room for its scroll bar)
	local outer, spine, top, foot = max(26, pw * 0.085), max(26, pw * 0.085), ph * 0.06, ph * 0.055
	local lw, lh = pw - outer - spine, ph - top - foot
	B.laid.rim, B.laid.top, B.laid.outer, B.laid.pageAt = rim, top, one and spine or outer, rim
	B.left:ClearAllPoints()
	B.left:SetPoint('TOPLEFT', B.book, 'TOPLEFT', rim + outer, -rim - top)
	B.left:SetSize(lw, lh)
	B.right:ClearAllPoints()
	local up = one and Room(20) or 0                         -- (the way back to the list, over the page)
	B.right:SetPoint('TOPLEFT', B.book, 'TOPLEFT', pageAt + spine, -rim - top - up)
	B.right:SetSize(lw, lh - up)
	-- (the ribbon lies in the fold of the right page, in the margin by the spine, clear of what is written)
	B.ribbon:ClearAllPoints()
	B.ribbon:SetSize(max(10, min(spine * 0.55, W * (one and 0.04 or 0.02))), H * 0.3)
	B.ribbon:SetPoint('TOP', B.book, 'TOPLEFT', pageAt + spine * 0.45, rim * 0.6)
	B.LayoutLeft(lw, lh)
	B.LayoutRight(lw, lh - up)
	DepthLayout(W, rim, pw, ph)
	return true
end

local function Build()
	local window, view = ns.GlobeWindow()
	B.dim = CreateFrame('Frame', nil, window)
	B.dim:SetAllPoints(view)
	B.dim:SetFrameLevel((view:GetFrameLevel() or 1) + 40)
	B.dim:EnableMouse(true)
	if B.dim.EnableMouseWheel then B.dim:EnableMouseWheel(true) end
	B.dim:SetScript('OnMouseWheel', function() end)         -- (the globe behind is not zoomed)
	B.dim:SetScript('OnMouseUp', function(_, mouse) if mouse ~= 'Button4' and mouse ~= 'Button5' then B.CloseBook() end end)  -- (a click beside the book closes it)
	B.dim.shade = B.dim:CreateTexture(nil, 'BACKGROUND')
	B.dim.shade:SetAllPoints(B.dim)
	B.dim.shade:SetTexture(PLAIN)
	B.book = CreateFrame('Frame', nil, B.dim)
	B.book:SetFrameLevel(B.dim:GetFrameLevel() + 2)
	B.book:EnableMouse(true)
	if B.book.EnableMouseWheel then B.book:EnableMouseWheel(true) end
	-- (anything done to it while it opens or a page turns: it is there at once)
	local function Hurry() if B.target == 1 then B.phase, B.turn = 1, 1 end end
	-- (and the wheel beside the lines, on a margin or a heading, scrolls the page it is over)
	B.book:SetScript('OnMouseWheel', function(self, by)
		Hurry()
		local s = B.ScrollAt((GetCursorPosition()) / self:GetEffectiveScale() < (self:GetLeft() + self:GetRight()) / 2)
		if not s then return end
		local turn = s:GetScript('OnMouseWheel')
		if turn then turn(s, by) else s:SetVerticalScroll(max(0, min(s:GetVerticalScrollRange(), s:GetVerticalScroll() - by * s:GetHeight() / 4))) end
	end)
	B.book:SetScript('OnMouseUp', function(_, mouse) if mouse == 'RightButton' then ns.QuestLogBack() else Hurry() end end)
	B.shadow = B.book:CreateTexture(nil, 'BACKGROUND', nil, -2)
	B.shadow:SetTexture(ART .. 'shadow')
	B.boardL = B.book:CreateTexture(nil, 'BACKGROUND', nil, 0)
	B.boardL:SetTexture(ART .. 'boards')
	B.boardL:SetTexCoord(0, 0.5, 0, 1)
	B.boardL:SetPoint('TOPLEFT', B.book, 'TOPLEFT', 0, 0)
	B.boardR = B.book:CreateTexture(nil, 'BACKGROUND', nil, 0)
	B.boardR:SetTexture(ART .. 'boards')
	B.boardR:SetTexCoord(0.5, 1, 0, 1)
	B.boardR:SetPoint('TOPRIGHT', B.book, 'TOPRIGHT', 0, 0)
	B.pageL = B.book:CreateTexture(nil, 'BORDER')
	B.pageL:SetTexture(ART .. 'page_l')
	B.pageR = B.book:CreateTexture(nil, 'BORDER')
	B.pageR:SetTexture(ART .. 'page_r')
	-- (a sheet of plain light paper over each, for words that are easier to read: Plainer)
	B.plain = {}
	for i, page in ipairs({ B.pageL, B.pageR }) do
		local t = B.book:CreateTexture(nil, 'BORDER', nil, 1)
		t:SetTexture(PLAIN)
		t:SetAllPoints(page)
		local m = B.book:CreateMaskTexture()
		m:SetTexture(ART .. 'soft', 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
		m:SetPoint('CENTER', page, 'CENTER', 0, 0)
		t:AddMaskTexture(m)
		t.mask = m
		B.plain[i] = t
	end
	B.BuildLeft()
	B.BuildRight()
	-- the ribbon, and the leaves that turn: over the pages
	B.lid = CreateFrame('Frame', nil, B.book)
	B.lid:SetAllPoints(B.book)
	B.lid:SetFrameLevel(B.book:GetFrameLevel() + 30)
	B.ribbon = B.lid:CreateTexture(nil, 'ARTWORK')
	B.ribbon:SetTexture(ART .. 'ribbon')
	B.cover = B.lid:CreateTexture(nil, 'OVERLAY', nil, 1)
	B.sheet = B.lid:CreateTexture(nil, 'OVERLAY', nil, 2)
	for _, t in ipairs({ B.cover, B.sheet }) do
		if t.SetSnapToPixelGrid then
			t:SetSnapToPixelGrid(false)
			t:SetTexelSnappingBias(0)
		end
	end
	B.closeButton = CreateFrame('Button', nil, B.lid, 'UIPanelCloseButton')
	B.closeButton:SetPoint('TOPRIGHT', B.book, 'TOPRIGHT', 2, 2)
	B.closeButton:SetScript('OnClick', function() B.CloseBook() end)
	ns.GlobeFit(B.closeButton, 'knob')
	BuildDepth()
	B.dim:Hide()
end

-- The button of the open book that keys or a gamepad have lit, or none.
local function Light(b)
	if B.book.lit == b then return end
	if B.book.lit then
		ns.ButtonLit(B.book.lit, false)
		ns.TipOff()
	end
	B.book.lit = b
	if b then ns.ButtonLit(b, true) end
end

-- A thing of the book that is pressed: the right button goes back a page, as it does on the paper beside it.
function B.Presses(b, fn)
	if b.RegisterForClicks then b:RegisterForClicks('LeftButtonUp', 'RightButtonUp') end
	b:SetScript('OnClick', function(self, mouse)
		if mouse ~= 'RightButton' then return fn(self, mouse) end
		ns.TipOff()
		ns.QuestLogBack()
	end)
end

local function Draw()
	B.dirty, B.since = false, 0
	if not Shown() then return end
	if B.DrawChapter() then return end
	B.DrawList()
	B.DrawDetails()
	-- (how far down the list the page is that lies open)
	local at
	for i, one in ipairs(B.order) do if one == B.picked then at = i end end
	B.through = at and #B.order > 1 and (at - 1) / (#B.order - 1) or 0
end

B.Refresh = function()
	B.dirty = true
	if Shown() then ns.Try('the quest log', Draw) end
end

---------------------------------------------------------------------------
-- Opening and closing
---------------------------------------------------------------------------
-- The book as the setting says: opening, or shutting. The globe's picture keeps its whole size.
local function Apply()
	local window = ns.GlobeWindow()
	if not window then return end
	if not B.dim then
		Build()
		B.Inks()
	end
	ns.GlobeSide(0)
	local on = ns.Get('globeQuestLog') and true or false
	if on then
		if not B.dim:IsShown() then
			B.phase, B.turn = 0, 1
			B.listed = B.side == 'list'
			ns.TableSound('open')
			B.was = B.Kept().seen
			-- (opened with nothing selected: the quest it lay open at when you left, the one your route leads to, or the first
			-- of the list)
			if B.picked == nil or (type(B.picked) == 'number' and not Ask(log.GetLogIndexForQuestID, B.picked)) then
				local at = B.Kept().at
				B.picked = at and Ask(log.GetLogIndexForQuestID, at) and at or ns.QuestPicked and ns.QuestPicked() or nil
				if not (B.picked and Ask(log.GetLogIndexForQuestID, B.picked)) then
					B.picked = nil
					for _, row in ipairs(B.Read()) do
						if row.kind == 'quest' then
							B.picked = row.id
							break
						end
					end
				end
			end
			Marks.Changed('quests')
		end
		B.target = 1
		B.dim:EnableMouse(true)
		B.book:EnableMouse(true)
		B.dim:Show()
		B.laid.W = nil
		Layout()
		if Still() then B.phase = 1 end
		Pose()
		B.Refresh()
		B.InView()
	elseif B.dim:IsShown() then
		if B.target == 1 then ns.TableSound('shut') end
		B.target, B.asking, B.trail = 0, false, {}
		B.NotesEnd()
		Light(nil)
		B.dim:EnableMouse(false)              -- (while it shuts, the globe can be used already)
		B.book:EnableMouse(false)
		if Still() then
			B.phase = 0
			B.dim:Hide()
			B.side, B.chapter = 'list', nil
		end
		Marks.Changed('quests')
	end
end

B.CloseBook = function()
	if ns.Get('globeQuestLog') then ns.Set('globeQuestLog', false) end
end

-- A leaf turns, where the book lies open and still; in haste the new page is there at once.
function B.Leaf()
	if not Open() then return end
	B.turn = (B.turn >= 1 and B.phase >= 1 and not Still()) and 0 or 1
	ns.TableSound('paper')
end

-- Where one page lies open at a time: the other, 'list' or 'page'; its leaf turns.
function B.Side(side)
	if B.side == side then return end
	B.side, B.asking = side, false
	if side == 'list' then B.listed = true end
	Light(nil)
	ns.TipOff()
	if B.one then B.Leaf() end
	B.Refresh()
end

-- Step Out (Globe.lua): the book shuts first; false when it was not open.
function ns.QuestLogClose()
	if not Open() then return false end
	B.CloseBook()
	return true
end
-- One step back: to the page that led to this one; from a page that lies alone to the list, if that is where it was opened; else the book shuts.
local function ToList() return B.one and B.side == 'page' and B.listed end
local function ToLast() return #B.trail > 0 and not (B.one and B.side == 'list') end
function ns.QuestLogBack()
	if not Open() then return false end
	if B.TurnBack() then return true end
	if ToLast() then B.Back() elseif ToList() then B.Side('list') else B.CloseBook() end
	return true
end
function ns.QuestBackSays() return (B.Turns() or ToLast()) and 'Back to the last page' or ToList() and 'Back to the list' or 'Close the book' end

---------------------------------------------------------------------------
-- When it is drawn again
---------------------------------------------------------------------------
ns.GlobeOn('show', function()
	B.button = B.button or ns.GlobeButton('questlog', 'Quest Log', function() ns.Set('globeQuestLog', not ns.Get('globeQuestLog')) end,
		'Your quests as a book: read one, see where it is done, and be led there.', 'QUESTLOG')
	Apply()
end)
-- (the globe's window closing shuts the book: it does not open by itself the next time)
ns.GlobeOn('hide', function()
	if ns.Get('globeQuestLog') then ns.Set('globeQuestLog', false) end
	if B.dim then
		B.phase, B.target = 0, 0
		B.dim:Hide()
		B.side, B.chapter = 'list', nil
	end
end)
ns.OnSetting(function(key)
	if key == 'globeQuestLog' then Apply() end
	if key == 'globeAge' and B.laid.W then Pose() end
	if (key == 'globeBold' or key == 'globeTextSize') and B.dim then
		B.dirty, B.laid.W = true, nil
		B.Inks()
	end
end)
ns.GlobeOn('frame', function(elapsed)
	if not Shown() then return end
	elapsed = elapsed or 0
	if Layout() then B.dirty = true end
	-- (the book opening or shutting, and a page turning)
	if B.phase ~= B.target then
		if B.target > B.phase then B.phase = min(1, B.phase + elapsed / OPEN) else B.phase = max(0, B.phase - elapsed / CLOSE) end
	end
	if B.turn < 1 then B.turn = min(1, B.turn + elapsed / TURN) end
	Pose()
	if B.phase <= 0 and B.target == 0 then
		B.dim:Hide()
		B.side, B.chapter = 'list', nil
		return
	end
	B.PortraitFrame(elapsed)
	B.NowFrame(elapsed)
	B.since = B.since + elapsed
	if B.dirty or B.since >= EVERY then ns.Try('the quest log', Draw) end
end)
local function Stale() B.dirty = true end
B.Stale = Stale
for _, event in ipairs({ 'QUEST_LOG_UPDATE', 'QUEST_WATCH_LIST_CHANGED', 'SUPER_TRACKING_CHANGED', 'QUEST_ACCEPTED', 'QUEST_REMOVED',
	'QUEST_TURNED_IN', 'UNIT_QUEST_LOG_CHANGED', 'PLAYER_LEVEL_UP', 'GROUP_ROSTER_UPDATE' }) do
	Marks.On(event, Stale)
end
if type(Choice) == 'table' and Choice.OnChange then Choice:OnChange(Stale) end
if type(Following) == 'table' and Following.OnChange then Following:OnChange(Stale) end

-- For the other parts of the book.
B.ART, B.Apply, B.Ask, B.Coloured, B.Font, B.INK, B.INK_FADED = ART, Apply, Ask, Coloured, Font, INK, INK_FADED
B.INK_GREEN, B.INK_RED, B.INK_SOFT, B.Ink, B.LevelInk, B.Light, B.OnPaper = INK_GREEN, INK_RED, INK_SOFT, Ink, LevelInk, Light, OnPaper
B.Open, B.PLAIN, B.RUBRIC, B.Room, B.Showing, B.Shown, B.Still = Open, PLAIN, RUBRIC, Room, Showing, Shown, Still
B.Word = Word
