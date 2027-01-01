-- Globe (Thread): what is said of a thing pointed at, always in one shape:
--
--     its name                          gold
--     what it is                        grey     Flight Point, Quest, Boat ...
--     what there is to know             white
--     how far it is from you            grey
--     what a click does                 blue     Click: ...  Ctrl-click: ...  Right-click: ...
--
-- With keys or a gamepad there is no click: the line gives the key or the button that does the same, and
-- what only a mouse can do is left out.
local ADDON, ns = ...
if not (ns.linked and ns.G) then return end
local G = ns.G

local BLUE, GREY = { 0.50, 0.80, 1 }, ns.WORDS.stone.small
local WAYS = { { 1, 'Click' }, { 'ctrl', 'Ctrl-click' }, { 'shift', 'Shift-click' }, { 'right', 'Right-click' }, { 'drag', 'Drag' } }

-- Words in a colour of their own ({ r, g, b }).
function ns.Coloured(c, text)
	return ('|cff%02x%02x%02x%s|r'):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5), text)
end

-- What is being used just now: 'mouse', 'keys' or 'pad'.
function ns.Using()
	if not G.ByKeys() then return 'mouse' end
	return ns.PadBy and ns.PadBy() == 'pad' and 'pad' or 'keys'
end

-- The word for pressing what is at the middle of the picture: the key's name, or the gamepad button's.
local function PressWord(using)
	using = using or ns.Using()
	if using == 'pad' then
		return ns.PadName('PAD1')
	end
	return ns.GlobeKeyName('FIT')
end
ns.PressWord = PressWord

-- The lines that say what a click does: { 'open its map', ctrl = 'remove it', ... } put in words.
local function Does(does, using)
	local out = {}
	if using ~= 'mouse' then
		local word = does[1] and PressWord(using)
		if word then out[1] = ('%s: %s'):format(word, does[1]) end
		return out
	end
	for _, way in ipairs(WAYS) do
		if does[way[1]] then out[#out + 1] = ('%s: %s'):format(way[2], does[way[1]]) end
	end
	return out
end

local function Call(what, about)
	if type(what) == 'function' then return ns.Try('the globe', what, about) end
	return what
end
-- What a press does with it. (In a fight the button that would do it is your character's.)
local function Can(t, using)
	if using and using ~= 'mouse' and ns.Fighting() then return nil end
	return Call(t.does, t.about or t)
end

-- Say it. t: { name, what, lines (a list, or a function that gives one, told t), far (words), does (as
-- above, or a function), last (a function told the tooltip, to add to it), about (what the functions
-- are told, in place of t) }. TipSay writes it on a tooltip that is up already (a menu's).
function ns.TipSay(tip, t, using)
	local about = t.about or t
	tip:SetText(t.name or '', 1, 0.82, 0)
	local what = Call(t.what, about)
	if what then tip:AddLine(what, GREY[1], GREY[2], GREY[3]) end
	local lines = Call(t.lines, about)
	for _, text in ipairs(type(lines) == 'table' and lines or { lines }) do
		if type(text) == 'string' and text ~= '' then tip:AddLine(text, 1, 1, 1, true) end
	end
	if t.far and t.far ~= '' then tip:AddLine(t.far, GREY[1], GREY[2], GREY[3]) end
	if t.last then t.last(tip) end
	local does = Can(t, using)
	for _, text in ipairs(type(does) == 'table' and Does(does, using or 'mouse') or {}) do
		tip:AddLine(text, BLUE[1], BLUE[2], BLUE[3], true)
	end
end

---------------------------------------------------------------------------
-- The tooltip: the globe's own, not the game's one, so that its words are as large as Text Size says. It lies
-- beside what it tells of and never over it: on the side asked for where it fits, else on the next that has room.
---------------------------------------------------------------------------
local PAD, APART, AFTER = 10, 8, 5     -- round its words; from what it tells of; more before what a click does
local MOST = 300                       -- its lines are this wide at most (points, at the usual text size)
local POINTER = { 6, 22, 24, 6 }       -- the pointer's own picture round its tip: left, right, below, above
local SIDES = { ANCHOR_TOP = 'above', ANCHOR_BOTTOM = 'below', ANCHOR_LEFT = 'left' }       -- (all others: right)
local ORDER = { right = { 'right', 'left', 'below', 'above' }, left = { 'left', 'right', 'below', 'above' },
	above = { 'above', 'below', 'right', 'left' }, below = { 'below', 'above', 'right', 'left' } }
local max, min = math.max, math.min

local tip = CreateFrame('Frame', nil, UIParent)
tip:SetFrameStrata('TOOLTIP')
tip:Hide()
tip.lines, tip.n = {}, 0
do
	local edge = tip:CreateTexture(nil, 'BACKGROUND', nil, 1)
	edge:SetPoint('TOPLEFT', tip, 'TOPLEFT', 0, 0)
	edge:SetColorTexture(0.62, 0.47, 0.20, 1)
	local back = tip:CreateTexture(nil, 'BACKGROUND', nil, 2)
	back:SetPoint('TOPLEFT', edge, 'TOPLEFT', 1, -1)
	back:SetPoint('BOTTOMRIGHT', edge, 'BOTTOMRIGHT', -1, 1)
	back:SetColorTexture(0.07, 0.05, 0.04, 1)
	tip.edge = edge
end
local function Line(kind)
	tip.n = tip.n + 1
	local fs = tip.lines[tip.n]
	if not fs then
		fs = tip:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
		fs:SetJustifyH('LEFT')
		if fs.SetWordWrap then fs:SetWordWrap(true) end
		ns.PanelWords(fs, tip.n == 1 and 'title' or 'line', 'stone')
		tip.lines[tip.n] = fs
	end
	fs.kind = kind
	return fs
end
function tip:SetText(text, r, g, b)
	self.n = 0
	local fs = Line()
	fs:SetText(text)
	fs:SetTextColor(r, g, b)
end
function tip:AddLine(text, r, g, b)
	local fs = Line(r == BLUE[1] and 'does' or nil)
	fs:SetText(text)
	fs:SetTextColor(r or 1, g or 1, b or 1)
end
-- Its lines under each other, each hanging on the one before it and the ground on the last: however high the game draws
-- them, none runs into the next or out of the tooltip.
local function Hang(most)
	local wide, before, last = 0, nil, nil
	for i = 1, tip.n do
		local fs = tip.lines[i]
		fs:SetWidth(0)
		wide = max(wide, min(most, math.ceil(ns.TextWide(fs)) + 2))
	end
	for i, fs in ipairs(tip.lines) do
		fs:ClearAllPoints()
		if i > tip.n then
			fs:Hide()
		else
			fs:SetWidth(wide)
			fs.over = last and 3 + (fs.kind and not before and AFTER or 0) or PAD
			if last then fs:SetPoint('TOPLEFT', last, 'BOTTOMLEFT', 0, -fs.over) else fs:SetPoint('TOPLEFT', tip, 'TOPLEFT', PAD, -PAD) end
			fs:Show()
			before, last = fs.kind, fs
		end
	end
	tip.edge:SetPoint('BOTTOMRIGHT', last, 'BOTTOMRIGHT', PAD, -PAD)
	tip.wide = wide
end
-- How high that is, as the game says now; the tooltip's size with it. Whether it is another than before.
local function High()
	local y, was = PAD, tip.high
	for i = 1, tip.n do
		local fs = tip.lines[i]
		y = y + fs.over + ns.TextHigh(fs, nil, tip.wide)
	end
	tip.high = y
	tip:SetSize(tip.wide + 2 * PAD, y)
	-- (higher than the screen: smaller)
	tip.seen = tip.scale * min(1, UIParent:GetHeight() / tip.scale / y)
	tip:SetScale(tip.seen)
	return y ~= was
end
-- As wide as its lines need, up to MOST; wider where it would be higher than the screen, and where that is not enough smaller.
-- (At the scale it is seen at: the game measures words a little otherwise at each.)
local function Fold(scale)
	tip.scale = scale
	local W, H = UIParent:GetWidth() / scale, UIParent:GetHeight() / scale
	local most, widest = MOST * ns.TextScale(), W - 2 * PAD
	repeat
		tip:SetScale(scale)
		most = min(most, widest)
		Hang(most)
		High()
		local done = tip.high <= H or most >= widest
		most = most * 1.5
	until done
end

-- Where a frame is on the screen: its left, right, bottom and top, in the screen's points; nil where not known.
local function Box(frame)
	local l, b = frame.GetLeft and frame:GetLeft(), frame.GetBottom and frame:GetBottom()
	if not (l and b) then return end
	local s = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return l * s, (l + frame:GetWidth()) * s, b * s, (b + frame:GetHeight()) * s, s
end
-- What it tells of now, and how large the globe's points are there: { l, r, b, t, scale }.
local at                               -- { owner, pointer (by the pointer), mark, side }
local function Told()
	if at.pointer then
		local x, y = GetCursorPosition()
		local s = UIParent:GetEffectiveScale()
		x, y = x / s, y / s
		return x - POINTER[1], x + POINTER[2], y - POINTER[3], y + POINTER[4], at.owner:GetEffectiveScale() / s
	end
	local l, r, b, t, s = Box(at.owner)
	local m = at.mark
	if not (l and m) then return l, r, b, t, s end
	-- (a mark: where it is in the picture, from the canvas's middle)
	local x, y, half = (l + r) / 2 + m.sx * s, (b + t) / 2 + m.sy * s, max(m.shown or 20, at.cross and at.cross:GetWidth() or 0) / 2 * s
	return x - half, x + half, y - half, y + half, s
end
local laid = {}
local function Lay()
	local l, r, b, t, s = Told()
	if not l then return end
	if s ~= tip.scale then
		Fold(s)
		laid[1] = nil
	end
	if l == laid[1] and r == laid[2] and b == laid[3] and t == laid[4] then return end
	laid[1], laid[2], laid[3], laid[4] = l, r, b, t
	s = tip.seen
	local w, h = tip:GetWidth() * s, tip:GetHeight() * s
	local W, H = UIParent:GetWidth(), UIParent:GetHeight()
	local room = { right = W - r - APART - w, left = l - APART - w, above = H - t - APART - h, below = b - APART - h }
	local side
	for _, one in ipairs(ORDER[at.side]) do
		if room[one] >= 0 then side = one break end
		if not side or room[one] > room[side] then side = one end
	end
	local x, y
	if side == 'right' or side == 'left' then
		x, y = side == 'right' and r + APART or l - APART - w, t - h
	else
		x, y = (l + r - w) / 2, side == 'above' and t + APART or b - APART - h
	end
	-- (all of it on the screen, where no side has the room too)
	x, y = max(0, min(W - w, x)), max(0, min(H - h, y))
	tip:ClearAllPoints()
	tip:SetPoint('BOTTOMLEFT', UIParent, 'BOTTOMLEFT', x / s, y / s)
end
local function Up(t, using, where)
	at = where
	ns.TipSay(tip, t, using)
	local _, _, _, _, s = Told()
	Fold(s or tip.scale or 1)
	laid[1] = nil
	Lay()
	tip:Show()
	tip.new = 3
end

-- At a thing of the window's (a button, a row, a plate): the mouse is what points at those.
function ns.Tip(owner, anchor, t, using)
	Up(t, using, { owner = owner, side = SIDES[anchor] or 'right', pointer = anchor == 'ANCHOR_CURSOR' })
end

-- The same for a thing in the picture: a mark; or by the pointer, or with keys by the cross in the middle.
local told                            -- what was said last of a thing in the picture
local held = false                    -- the line of a list that is told of, stepped to: what is in the picture waits
function ns.TipHere(t)
	told = t
	if held then return end
	local _, view, canvas, cross = G.Frames()
	local mark = type(t.about) == 'table' and t.about.sx and t.about or nil
	local keys = G.ByKeys()
	Up(t, ns.Using(), { owner = mark and canvas or keys and cross or view, mark = mark, cross = keys and cross or nil, pointer = not mark and not keys, side = 'right' })
end
-- The line stepped to in a list (Here.lua), for as long as it is lit; nil: no more, and what is in the picture again.
function ns.TipLine(row, t)
	local was = held
	held = row or false
	if row then return ns.Tip(row, 'ANCHOR_RIGHT', t, ns.Using()) end
	-- (the mouse was taken up, and is on something else already: that stays)
	if not was or at.owner ~= was then return end
	if told then ns.TipHere(told) else tip:Hide() end
end
-- (it goes with what it tells of: a mark as the globe turns, the pointer as it moves; and it goes when that does)
local fought = false                  -- (a fight begun or over: what a press does with it is another thing)
ns.GlobeOn('frame', function()
	if ns.Fighting() ~= fought then
		fought = not fought
		if told and tip:IsShown() then ns.TipHere(told) end
	end
	if not tip:IsShown() then return end
	if at.owner.IsVisible and not at.owner:IsVisible() then return ns.TipOff() end
	-- (words not drawn before may be told higher once they have been)
	if tip.new > 0 then
		tip.new = tip.new - 1
		if High() then laid[1] = nil end
	end
	Lay()
end)

-- What a press does with it, in words; nil where nothing in the picture is told of.
function ns.TipDoes()
	local does = told and Can(told, ns.Using())
	return type(does) == 'table' and does[1] or nil
end

-- What is on the tooltip, to be read out: its first line, and all of it; nil with none.
function ns.TipWords()
	if not tip:IsShown() then return nil end
	local out = {}
	for i = 1, tip.n do out[i] = tip.lines[i]:GetText() or '' end
	return out[1], ns.Sentences(out)
end
-- Lines one after the other, each a sentence.
function ns.Sentences(lines)
	local out = ''
	for _, line in ipairs(lines) do
		if line ~= '' then out = out .. (out == '' and '' or out:find('[%.!%?:]$') and ' ' or '. ') .. line end
	end
	return out
end

function ns.TipOff()
	told = nil
	if not held then tip:Hide() end
end
ns.GlobeOn('hide', function()
	held = false
	ns.TipOff()
end)
-- For the checks outside the game.
function ns.TipState() return { frame = tip, at = at } end
