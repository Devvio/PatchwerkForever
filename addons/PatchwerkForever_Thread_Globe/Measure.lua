-- Globe (Thread): Measure.
--
-- Alt-drag on the globe (or pick Measure in the Tools menu, or the dividers on the desk, and drag) and a
-- brass pair of dividers is stretched between two places: how far it is between them, and how long that
-- takes on foot and riding. The way is straight; roads, hills and water are not counted. A click on the
-- dividers' middle, or Clear The Measure in the Tools menu, takes them away.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks

local floor, sqrt, acos, min, max = math.floor, math.sqrt, math.acos, math.min, math.max
local FX = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\'
local BRASS = { 0.90, 0.70, 0.34, 0.95 }
local WALK, RIDE = 7, 11.2            -- yards a second on foot, and riding

local measure                         -- { from, to (directions on the sphere) }
local armed = false                   -- the next drag measures, Alt or not (Tools menu, the desk)
local label

function ns.MeasureArmed() return armed end
function ns.MeasureArm() armed = true end

-- How far it is between two places (yards), and which way the second lies where that is over the ground of one continent.
local function Yards(a, b)
	local ma, xa, ya = Marks.Place(a)
	local mb, xb, yb = Marks.Place(b)
	if ma and ma == mb then return sqrt((xa - xb) ^ 2 + (ya - yb) ^ 2), ns.WhichWay(xb - xa, yb - ya) end
	return acos(max(-1, min(1, G.Dot(a, b)))) * G.RW, nil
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
	return ('%.1f hours'):format(secs / 3600)
end

ns.Took = Took
-- That many yards on foot and riding, in words; and the seconds riding, and on foot.
function ns.Walk(yards) return Took(yards / WALK), Took(yards / RIDE), yards / RIDE, yards / WALK end

local function Words()
	if not (measure and measure.to) then return nil end
	local yards, ground = Yards(measure.from, measure.to)
	return ('%s yards%s'):format(ns.Grouped(yards), ground and ' ' .. ground or ''),
		('%s on foot, %s riding%s'):format(Took(yards / WALK), Took(yards / RIDE), ground and '' or ' (across the sea)')
end

local function Clear()
	measure, armed = nil, false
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
		line({ at = { a, b }, colour = BRASS, width = 3 })
		local dot = Marks.Icon('dot')
		mark({ p = a, icon = dot, tint = BRASS, size = 9, rank = 97, keep = true, under = true })
		mark({ p = b, icon = dot, tint = BRASS, size = 9, rank = 97, keep = true, under = true })
		local mx, my, mz = a[1] + b[1], a[2] + b[2], a[3] + b[3]
		local l = sqrt(mx * mx + my * my + mz * mz)
		if l > 1e-6 then
			local first, second = Words()
			mark({ p = { mx / l, my / l, mz / l }, icon = FX .. 'dividers', size = 30, rank = 97, keep = true, name = first,
				nofar = true, lines = { second }, does = { 'take the dividers away' }, click = Clear, measureMiddle = true })
		end
	end,
})

ns.GlobeOn('drag', function(what, x, y)
	if what == 'start' then
		local p = G.Under(x, y)
		if not p or (ns.FlatOn and ns.FlatOn()) then return false end
		measure = { from = p }
		return true
	elseif what == 'move' or what == 'stop' then
		if not measure then return end
		local p = G.Under(x, y)
		if p then measure.to = p end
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
	if first then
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
	root:CreateButton('Measure', function()
		armed = true
		ns.Say('Drag on the globe from one place to another to measure the way between them. Alt-drag does it at any time.')
	end)
	if measure then root:CreateButton('Clear The Measure', Clear) end
end)

-- For the checks outside the game.
function ns.MeasureState()
	local first, second = Words()
	return { armed = armed, measuring = measure ~= nil, first = first, second = second }
end
