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

-- What is being used just now: 'mouse', 'keys' or 'pad'.
function ns.Using()
	if not G.ByKeys() then return 'mouse' end
	return ns.PadState and ns.PadState().by == 'pad' and 'pad' or 'keys'
end

-- The word for pressing what is at the middle of the picture: the key's name, or the gamepad button's.
local function PressWord(using)
	if using == 'pad' then
		local ok, text = pcall(rawget(_G, 'GetBindingText'), 'PAD1')
		return ok and type(text) == 'string' and text ~= '' and text ~= 'PAD1' and text or 'First button'
	end
	return ns.GlobeKeyName('FIT')
end

-- The lines that say what a click does: { 'open its map', ctrl = 'remove it', ... } put in words.
-- (byMouse: it is pointed at by the mouse whatever turned the globe last, as a button of the window is)
function ns.Does(does, byMouse)
	local out = {}
	local using = byMouse and 'mouse' or ns.Using()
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
-- above, or a function), byMouse, last (a function told the tooltip, to add to it) }.
function ns.Tip(owner, anchor, t)
	local tip = rawget(_G, 'GameTooltip')
	if type(tip) ~= 'table' then return end
	tip:SetOwner(owner, anchor)
	tip:SetText(t.name or '', 1, 0.82, 0)
	local what = Call(t.what, t)
	if what then tip:AddLine(what, GREY[1], GREY[2], GREY[3]) end
	local lines = Call(t.lines, t)
	for _, text in ipairs(type(lines) == 'table' and lines or { lines }) do
		if type(text) == 'string' and text ~= '' then tip:AddLine(text, 1, 1, 1, true) end
	end
	if t.far and t.far ~= '' then tip:AddLine(t.far, GREY[1], GREY[2], GREY[3]) end
	if t.last then t.last(tip) end
	local does = Call(t.does, t)
	for _, text in ipairs(type(does) == 'table' and ns.Does(does, t.byMouse) or {}) do
		tip:AddLine(text, BLUE[1], BLUE[2], BLUE[3], true)
	end
	tip:Show()
end

function ns.TipOff()
	local tip = rawget(_G, 'GameTooltip')
	if type(tip) == 'table' then tip:Hide() end
end
