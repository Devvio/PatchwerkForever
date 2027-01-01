-- Globe (Thread): Measure.
--
-- Alt-drag on the globe or on any map in it (or pick Measure in the Tools menu, or the dividers on the desk, and drag)
-- and a brass pair of dividers is stretched between two places: how far it is between them, and how long that
-- takes on foot and riding (in a dungeon or a building on foot only). The way is straight; roads, hills, walls and
-- water are not counted. By keys or a gamepad Measure takes two presses: the cross is the first place, and the
-- dividers follow it to the second. A click on the dividers' middle, or Clear The Measure in the Tools menu, takes
-- them away.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks

local floor, sqrt, acos, min, max = math.floor, math.sqrt, math.acos, math.min, math.max
local FX = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\'
local BRASS = { 0.90, 0.70, 0.34, 0.95 }
local DARK = { 0.09, 0.05, 0.02, 0.8 }
local WALK, RIDE = 7, 11.2            -- yards a second on foot, and riding

local measure                         -- { from, to: { map, x, y: the land and place there; p: that on the globe }, foot (indoors) }
local loose = false                   -- its second place goes with the cross, until the next press (keys, a gamepad)
local armed = false                   -- the next drag measures, Alt or not (Tools menu, the desk)
local label

function ns.MeasureArmed() return armed end

-- The place at x, y of the picture; nil where there is none.
local function At(x, y)
	local map, wx, wy = ns.PlaceUnder(x, y)
	local flat = ns.FlatNow()
	local p = not (flat and not flat.map) and G.Under(x, y) or nil          -- (over the open sea it has no land)
	if not (map or p) then return nil end
	return { map = map, x = wx, y = wy, p = p }
end
-- How far it is between two places (yards), and which way the second lies where that is over the ground of one land.
local function Yards(a, b)
	if a.map and a.map == b.map then return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2), ns.WhichWay(b.x - a.x, b.y - a.y) end
	if not (a.p and b.p) then return nil end
	return acos(max(-1, min(1, G.Dot(a.p, b.p)))) * G.RW, nil
end

function ns.Grouped(n)
	local s = tostring(floor(n + 0.5))
	while true do
		local done
		s, done = s:gsub('^(%d+)(%d%d%d)', '%1,%2')
		if done == 0 then return s end
	end
end

local function Took(secs)
	if secs < 60 then return ('%d sec'):format(max(1, floor(secs + 0.5))) end
	if secs < 5400 then return ('%d min'):format(floor(secs / 60 + 0.5)) end
	return (('%.1f hours'):format(secs / 3600):gsub('%.0 ', ' '))
end

ns.Took = Took
-- That many yards on foot and riding, in words; and the seconds riding, and on foot.
function ns.Walk(yards) return Took(yards / WALK), Took(yards / RIDE), yards / RIDE, yards / WALK end

local function Words()
	if not (measure and measure.to) then return nil end
	local yards, ground = Yards(measure.from, measure.to)
	if not yards then return nil end
	return ('%s yards%s'):format(ns.Grouped(yards), ground and ' ' .. ground or ''),
		measure.foot and Took(yards / WALK) .. ' on foot' or
		('%s on foot, %s riding%s'):format(Took(yards / WALK), Took(yards / RIDE), ground and '' or ' (across the sea)')
end

local function Clear()
	measure, armed, loose = nil, false, false
	Marks.Changed('measure')
end
ns.MeasureClear = Clear
-- Whether there is one, or one is about to be drawn.
function ns.MeasureOn() return armed or measure ~= nil end

Marks.Source('measure', {
	order = 97,
	plain = true,
	Shown = function() return measure ~= nil and measure.to ~= nil end,
	Fill = function(mark, line)
		local a, b = measure.from, measure.to
		local first, second = Words()
		if not first then return end
		local dot = Marks.Icon('dot')
		for _, one in ipairs({ a, b }) do mark({ p = one.p, map = one.map, x = one.x, y = one.y, icon = dot, tint = BRASS, size = one.p and 9 or 13, rank = 97, keep = true, under = true }) end
		local middle = { icon = FX .. 'dividers', size = 30, rank = 97, keep = true, name = first,
			nofar = true, lines = { second }, does = { 'take the dividers away' }, click = Clear, measureMiddle = true }
		if a.p and b.p then
			line({ at = { a.p, b.p }, colour = BRASS, width = 3 })
			local mx, my, mz = a.p[1] + b.p[1], a.p[2] + b.p[2], a.p[3] + b.p[3]
			local l = sqrt(mx * mx + my * my + mz * mz)
			if l > 1e-6 then
				middle.p = { mx / l, my / l, mz / l }
				mark(middle)
			end
		else
			-- (in a dungeon or on a battleground, a land of its own)
			line({ land = a.map, at = { { a.x, a.y }, { b.x, b.y } }, colour = DARK, width = 7 })       -- (an edge, on rooms as brown as it is)
			line({ land = a.map, at = { { a.x, a.y }, { b.x, b.y } }, colour = BRASS, width = 3 })
			middle.map, middle.x, middle.y, middle.words, middle.keepWords = a.map, (a.x + b.x) / 2, (a.y + b.y) / 2, first .. ', ' .. second, true
			mark(middle)
		end
	end,
})

-- Begun at a place: indoors it is walked, not ridden.
local function Begin(at)
	local flat = ns.FlatNow()
	measure = { from = at, foot = flat ~= nil and flat.inside ~= nil }
end
ns.GlobeOn('drag', function(what, x, y)
	if what == 'start' then
		local at = At(x, y)
		if not at then return false end
		loose = false
		Begin(at)
		return true
	elseif what == 'move' or what == 'stop' then
		if not measure then return end
		measure.to = At(x, y) or measure.to
		if what == 'stop' then armed = false end
		Marks.Changed('measure')
	elseif what == 'cancel' then
		-- (an Alt-click, not a measure: what was measured before stays)
		if measure and not measure.to then measure = nil end
		armed = false
	end
end)

-- the distance, written by the dividers
ns.GlobeOn('paint', function(r)
	local first = Words()
	local m
	if first and measure.from.p then
		for _, one in ipairs(Marks.State().marks) do
			if one.mark and one.mark.measureMiddle then m = one end
		end
	end
	if not m then
		if label then label:Hide() end
		return
	end
	if not label then
		local _, _, canvas = G.Frames()
		label = canvas:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
		ns.GlobeText(label, 'Fonts\\FRIZQT__.TTF', 12, 'always')
		label:SetTextColor(1, 0.9, 0.6)
	end
	label:SetText(first)
	label:ClearAllPoints()
	label:SetPoint('BOTTOM', select(3, G.Frames()), 'CENTER', m.x, m.y + 16)
	label:Show()
end)

ns.GlobeOn('tools', function(root)
	root:CreateButton('Measure', ns.MeasureArm)
	if measure then root:CreateButton('Clear The Measure', Clear) end
end)

-- By keys or a gamepad: a press at the cross, and another; between them the dividers go with it.
-- (the cross, or the pointer where the mouse has been taken up)
local function Cross()
	if G.ByKeys() then return 0, -G.Lift() end
	return G.Pointer()
end
local function Second(button)
	loose = false
	if button ~= 'LeftButton' then Clear() end
	return true
end
local function First(button)
	if button ~= 'LeftButton' then return true end
	local at = At(Cross())
	if not at then
		ns.Say('There is nothing to measure from at the cross.')
		ns.GlobeNextPress(First, 'Measure from here')
		return true
	end
	Begin(at)
	loose = true
	ns.GlobeNextPress(Second, 'To here')
	return true
end
-- Measure picked: the next drag does it, or the next two presses.
function ns.MeasureArm()
	if G.ByKeys() then
		ns.GlobeNextPress(First, 'Measure from here')
		return ns.Say('Press at the first place, go to the second, and press again.')
	end
	armed = true
	ns.Say('Drag on the map from one place to another to measure the way between them. Alt-drag does it at any time.')
end
local since = 0
ns.GlobeOn('frame', function(elapsed)
	if not loose then return end
	since = since + (elapsed or 0)
	if since < 0.05 then return end
	since = 0
	-- (never mind, by Escape: what is stretched so far stays)
	if not ns.NextPressWaits() then loose = false return end
	local at = At(Cross())
	if at and not (measure.to and measure.to.x == at.x and measure.to.y == at.y and measure.to.map == at.map) then
		measure.to = at
		Marks.Changed('measure')
	end
end)

-- For the checks outside the game.
function ns.MeasureState()
	local first, second = Words()
	return { armed = armed, measuring = measure ~= nil, first = first, second = second }
end
