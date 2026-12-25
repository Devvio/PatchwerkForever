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

local BLUE, GREY = { 0.4, 0.76, 1 }, { 0.65, 0.65, 0.65 }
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
		local text = ns.KeyText('PAD1')
		return text ~= 'PAD1' and text or 'First button'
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
	local does = Call(t.does, about)
	for _, text in ipairs(type(does) == 'table' and Does(does, using or 'mouse') or {}) do
		tip:AddLine(text, BLUE[1], BLUE[2], BLUE[3], true)
	end
end

-- At a thing of the window's (a button, a row, a plate): the mouse is what points at those.
function ns.Tip(owner, anchor, t, using)
	local tip = rawget(_G, 'GameTooltip')
	if type(tip) ~= 'table' then return end
	tip:SetOwner(owner, anchor)
	ns.TipSay(tip, t, using)
	tip:Show()
end

-- The same for a thing in the picture: by the pointer, or with keys by the cross in the middle.
local told                            -- what was said last of a thing in the picture
function ns.TipHere(t)
	told = t
	local _, view, _, cross = G.Frames()
	if G.ByKeys() then ns.Tip(cross, 'ANCHOR_BOTTOMRIGHT', t, ns.Using()) else ns.Tip(view, 'ANCHOR_CURSOR', t) end
end

-- What a press does with it, in words; nil where nothing in the picture is told of.
function ns.TipDoes()
	local does = told and Call(told.does, told.about or told)
	return type(does) == 'table' and does[1] or nil
end

function ns.TipOff()
	told = nil
	local tip = rawget(_G, 'GameTooltip')
	if type(tip) == 'table' then tip:Hide() end
end
