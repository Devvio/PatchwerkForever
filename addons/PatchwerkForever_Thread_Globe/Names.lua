-- Globe (Thread): the names on the globe kept clear of what lies on it.
--
-- Globe.lua writes each name at its own place. Here, once the marks are laid, a name that lies on a mark,
-- on you, on your next stop's words or on another name is moved a little to where there is room:
--   a zone's name     up, down or aside, at the most two lines away. Where there is no room at all, it gives
--                     way to another name, never to a mark
--   a continent's or a sea's, written along the globe: north or south by a step or two, clear of the
--                     ships' and the routes' lines too. It is moved only while the globe rests, and only
--                     to where less is in its way, so it does not wander as you turn
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks

local abs, max, min = math.abs, math.max, math.min
-- where a zone's name is tried, in its own heights and widths from its place: the nearest first
local TRIES = { { 0, 0 }, { 0, 1.3 }, { 0, -1.3 }, { 0, 2.4 }, { 0, -2.4 }, { 0.6, 0 }, { -0.6, 0 }, { 0.6, 1.5 }, { -0.6, 1.5 },
	{ 0.6, -1.5 }, { -0.6, -1.5 }, { 0, 3.6 }, { 0, -3.6 } }
-- where a name along the globe is tried: this far north of its place (radians)
local NORTH = { 0, 0.10, -0.10, 0.20, -0.20, 0.30, -0.30, 0.40, -0.40 }
local GAP = 2                         -- points kept clear round a name
local YOU = 15                        -- half of what your own arrow takes

local boxes, n = {}, 0                -- what is in the way: left, right, bottom, top
local function Box(l, r, b, t)
	n = n + 1
	local x = boxes[n]
	if not x then
		x = {}
		boxes[n] = x
	end
	x[1], x[2], x[3], x[4] = l, r, b, t
end

-- How much of a box is under what is in the way (points squared).
local function Under(l, r, b, t)
	local sum = 0
	for i = 1, n do
		local x = boxes[i]
		local w, h = min(r, x[2]) - max(l, x[1]), min(t, x[4]) - max(b, x[3])
		if w > 0 and h > 0 then sum = sum + w * h end
	end
	return sum
end

local function Gather()
	n = 0
	for _, m in ipairs(Marks.Placed()) do
		if not (m.under or m.glow) and (m.rank or 1) > 5 then
			local half = (m.shown or 16) / 2
			Box(m.sx - half, m.sx + half, m.sy - half, m.sy + half)
		end
	end
	local _, me = G.MyPlace()
	if me then
		local x, y, z = G.Seen(me, G.look.r, G.FLOAT)
		if z > G.SEEN then Box(x - YOU, x + YOU, y - YOU, y + YOU) end
	end
	if ns.NextBox then
		local words, ring = ns.NextBox()
		if words then Box(words[1], words[2], words[3], words[4]) end
		if ring then Box(ring[1], ring[2], ring[3], ring[4]) end
	end
end

-- The zones' names: the one nearest the middle of the picture first.
local list = {}
local function Zones()
	for i = #list, 1, -1 do list[i] = nil end
	for _, label in ipairs(G.Labels()) do
		if label.kind == 'zone' and label.shown then list[#list + 1] = label end
	end
	table.sort(list, function(a, b) return a.x * a.x + a.y * a.y < b.x * b.x + b.y * b.y end)
	local _, _, canvas = G.Frames()
	for _, label in ipairs(list) do
		local w, h = ns.TextWide(label.fs, label.text) / 2 + GAP, (select(2, label.fs:GetFont()) or 13) / 2 + GAP
		local best, least
		for i = 0, #TRIES do
			-- (where it was moved to last comes first, so it stays there while there is room)
			local k = i == 0 and (label.tried or 1) or i
			local x, y = label.x + TRIES[k][1] * 2 * w, label.y + TRIES[k][2] * 2 * h
			local under = Under(x - w, x + w, y - h, y + h)
			if not least or under < least - 1 then best, least = k, under end
			if under == 0 then break end
		end
		local t = TRIES[best]
		label.tried, label.dx, label.dy = best, t[1] * 2 * w, t[2] * 2 * h
		local x, y = label.x + label.dx, label.y + label.dy
		label.crowded = least > 0.5 * (4 * w * h)
		if label.crowded then
			label.fs:Hide()
			if label.back then label.back:Hide() end
			label.shown = false
		else
			if best ~= 1 then
				label.fs:ClearAllPoints()
				label.fs:SetPoint('CENTER', canvas, 'CENTER', x, y)
				if label.back and label.back:IsShown() then
					label.back:ClearAllPoints()
					label.back:SetPoint('CENTER', canvas, 'CENTER', x, y)
				end
			end
			Box(x - w, x + w, y - h, y + h)
		end
	end
end

-- The names along the globe: how much lies under one, were it `dy` points further up.
local strokes, used = {}, 0
local function Along(label, dy)
	local sum = 0
	for _, l in ipairs(label.letters) do
		if l.x and l.ch ~= ' ' then
			local w, h = (l.w or 10) / 2 + GAP, (select(2, l.fs:GetFont()) or 15) / 2
			local x, y = l.x, l.y + dy
			sum = sum + Under(x - w, x + w, y - h, y + h)
			for i = 1, used, 2 do
				if abs(strokes[i] - x) < w and abs(strokes[i + 1] - y) < h then sum = sum + 30 end
			end
		end
	end
	return sum
end

local rested
local function Bent()
	local look = G.look
	local key = ('%.3f %.3f %.0f'):format(look.lat, look.lon, look.r)
	if key == rested or G.Moving() or G.Gliding() then return end
	rested = key
	used = 0
	-- (a line's stretches, by points along them)
	Marks.EachStroke(function(x1, y1, x2, y2)
		local steps = max(1, math.floor((abs(x2 - x1) + abs(y2 - y1)) / 8))
		for i = 0, steps do
			strokes[used + 1], strokes[used + 2] = x1 + (x2 - x1) * i / steps, y1 + (y2 - y1) * i / steps
			used = used + 2
		end
	end)
	local moved = false
	for _, label in ipairs(G.Labels()) do
		if label.shown and label.letters and label.lettersShown then
			local now = label.north or 0
			local best, least = now, Along(label, 0)
			if least > 0 then
				for _, north in ipairs(NORTH) do
					local under = Along(label, (north - now) * (label.k or 0))
					if under < least * 0.7 then best, least = north, under end
					if least == 0 then break end
				end
			end
			if best ~= now then
				label.north = best
				moved = true
			end
			-- (the next one keeps clear of this one)
			local dy = (best - now) * (label.k or 0)
			for _, l in ipairs(label.letters) do
				if l.x then Box(l.x - 8, l.x + 8, l.y + dy - 8, l.y + dy + 8) end
			end
		end
	end
	if moved then G.Changed() end
end

ns.GlobeOn('paint', function()
	if not ns.Get('globeNames') or (ns.FlatOn and ns.FlatOn()) then return end
	Gather()
	Zones()
	Bent()
end)

-- For the checks outside the game: how much of a shown name lies on a mark, by name.
function ns.NamesState()
	Gather()
	local out = {}
	for _, label in ipairs(G.Labels()) do
		if label.shown and label.kind == 'zone' then
			local w, h = ns.TextWide(label.fs, label.text) / 2, (select(2, label.fs:GetFont()) or 13) / 2
			local x, y = label.x + (label.dx or 0), label.y + (label.dy or 0)
			out[label.text] = { under = Under(x - w, x + w, y - h, y + h), x = x, y = y, w = w, h = h }
		elseif label.shown and label.lettersShown then
			out[label.text] = { under = Along(label, 0), north = label.north or 0 }
		end
	end
	return out
end
