-- Globe (Thread): the names on the globe kept clear of what lies on it.
--
-- Globe.lua writes each name at its own place. Here, once the marks are laid, a name that lies on a mark,
-- on you, on your next stop's words or on another name is moved a little to where there is room:
--   a zone's name     up, down or aside, at the most two lines away. Where there is no room at all, it gives
--                     way to another name, never to a mark
--   a continent's or a sea's, written along the globe: north or south by a step or two, clear of the
--                     ships' and the routes' lines too. It is moved only while the globe rests, and only
--                     to where less is in its way, so it does not wander as you turn. One that still lies on
--                     another such name (a small globe) gives way to it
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
local Room = Marks.Room               -- what is taken: the marks, you, your next stop's words

-- The zones' names: the one nearest the middle of the picture first.
local list = {}
local function Nearer(a, b) return a.x * a.x + a.y * a.y < b.x * b.x + b.y * b.y end
local function Half(label)                -- half a name's width and height, with the gap round it
	if not label.wide then
		label.wide, label.high = ns.TextWide(label.fs, label.text) / 2, (select(2, label.fs:GetFont()) or 13) / 2
	end
	return label.wide + GAP, label.high + GAP
end
local restLat, restLon, restR             -- how the globe lay when the names along it were last looked at
ns.OnSetting(function(key)
	if key == 'globeTextSize' or key == 'globeNameEdge' then
		for _, label in ipairs(G.Labels()) do
			label.wide = nil
			for _, l in ipairs(label.letters or {}) do l.w = nil end
		end
		restR = nil
	end
end)
local function Zones()
	for i = #list, 1, -1 do list[i] = nil end
	for _, label in ipairs(G.Labels()) do
		if label.kind == 'zone' and label.shown then list[#list + 1] = label end
	end
	table.sort(list, Nearer)
	local _, _, canvas = G.Frames()
	for _, label in ipairs(list) do
		local w, h = Half(label)
		-- (where it was moved to last comes first, so it stays there while there is room)
		local last = label.tried or 1
		local best, least, bx, by
		for i = 0, #TRIES do
			local k = i == 0 and last or i
			if i == 0 or i ~= last then
				local x, y = label.x + TRIES[k][1] * 2 * w, label.y + TRIES[k][2] * 2 * h
				local under = Room.Under(x - w, x + w, y - h, y + h, least)
				if not least or under < least - 1 then best, least, bx, by = k, under, x, y end
				if least == 0 then break end
			end
		end
		label.tried = best
		if least > 2 * w * h then                 -- (half of it on something, at the best place)
			label.fs:Hide()
			if label.back then label.back:Hide() end
			label.shown = false
		else
			if best ~= 1 then
				label.x, label.y = bx, by
				label.fs:ClearAllPoints()
				label.fs:SetPoint('CENTER', canvas, 'CENTER', bx, by)
				if label.back and label.back:IsShown() then
					label.back:ClearAllPoints()
					label.back:SetPoint('CENTER', canvas, 'CENTER', bx, by)
				end
			end
			Room.Take(bx - w, bx + w, by - h, by + h)
		end
	end
end

-- The names along the globe: how much lies under one, were it `dy` points further up; no further than `stop`.
local strokes, used = {}, 0               -- points along the lines, near the name looked at: x, y, x, y ...
local function Along(label, dy, stop)
	local sum, h = 0, (select(2, label.letters[1].fs:GetFont()) or 15) / 2
	for _, l in ipairs(label.letters) do
		if l.x and l.ch ~= ' ' then
			local w, x, y = (l.w or 10) / 2 + GAP, l.x, l.y + dy
			sum = sum + Room.Under(x - w, x + w, y - h, y + h)
			for i = 1, used, 2 do
				local sx, sy = strokes[i], strokes[i + 1]
				if sx > x - w and sx < x + w and sy > y - h and sy < y + h then sum = sum + 30 end
			end
			if stop and sum >= stop then return sum end
		end
	end
	return sum
end

-- The lines' points in the box a name may be moved in.
local function Strokes(label, reach)
	local l, r, b, t
	for _, one in ipairs(label.letters) do
		if one.x then
			l, r, b, t = min(l or one.x, one.x), max(r or one.x, one.x), min(b or one.y, one.y), max(t or one.y, one.y)
		end
	end
	used = 0
	if not l then return end
	l, r, b, t = l - 20, r + 20, b - reach - 20, t + reach + 20
	Marks.EachStroke(function(x1, y1, x2, y2)
		if max(x1, x2) < l or min(x1, x2) > r or max(y1, y2) < b or min(y1, y2) > t then return end
		local steps = max(1, math.floor((abs(x2 - x1) + abs(y2 - y1)) / 8))
		for i = 0, steps do
			strokes[used + 1], strokes[used + 2] = x1 + (x2 - x1) * i / steps, y1 + (y2 - y1) * i / steps
			used = used + 2
		end
	end)
end

-- (only once the globe rests: while it is turned or zoomed the names keep their places on it)
local waiting = false
local function Resting() return not (G.Turning() or G.Moving() or G.Gliding()) end
-- The letters of the names along the globe that were gone through: { left, right, low, high }.
local written = {}
local function OnAnother(label, dy, high)
	for _, l in ipairs(label.letters) do
		if l.x and l.ch ~= ' ' then
			local w, y = (l.w or 10) / 2, l.y + dy
			for _, box in ipairs(written) do
				if box[1] < l.x + w and box[2] > l.x - w and box[3] < y + high and box[4] > y - high then return true end
			end
		end
	end
	return false
end
local function Bent()
	local look = G.look
	if look.lat == restLat and look.lon == restLon and look.r == restR then return end
	-- (those that gave way are written again, and looked at anew)
	local back = false
	for _, label in ipairs(G.Labels()) do
		if label.away then label.away, back = nil, true end
	end
	if back or not Resting() then
		waiting = true
		return
	end
	for i = #written, 1, -1 do written[i] = nil end
	restLat, restLon, restR, waiting = look.lat, look.lon, look.r, false
	local moved = false
	for _, label in ipairs(G.Labels()) do
		if label.lettersShown then
			local now = label.north or 0
			-- (where its middle is seen that far north of its place, against where it is seen now)
			local at = label.at
			local lat, lon = math.asin(max(-1, min(1, at[3]))), math.atan2(at[2], at[1])
			local function Seen(north)
				local l = lat + north
				local _, y = G.Seen({ math.cos(l) * math.cos(lon), math.cos(l) * math.sin(lon), math.sin(l) }, look.r)
				return y
			end
			local here = Seen(now)
			Strokes(label, max(abs(Seen(NORTH[#NORTH]) - here), abs(Seen(NORTH[#NORTH - 1]) - here)))
			local best, least = now, Along(label, 0)
			for _, north in ipairs(NORTH) do
				if least == 0 then break end
				local under = Along(label, Seen(north) - here, least * 0.7)
				if under < least * 0.7 then best, least = north, under end
			end
			if best ~= now then
				label.north = best
				moved = true
			end
			-- (the next one keeps clear of this one)
			local dy, high = Seen(best) - here, max(8, (select(2, label.letters[1].fs:GetFont()) or 15) / 2)
			if OnAnother(label, dy, high * 0.8) then
				label.away, moved = true, true
			else
				for _, l in ipairs(label.letters) do
					if l.x then
						local w = (l.w or 10) / 2
						Room.Take(l.x - w - 4, l.x + w + 4, l.y + dy - high, l.y + dy + high)
						if l.ch ~= ' ' then written[#written + 1] = { l.x - w, l.x + w, l.y + dy - high * 0.8, l.y + dy + high * 0.8 } end
					end
				end
			end
		end
	end
	if moved then G.Changed() end
end

ns.GlobeOn('paint', function()
	if not ns.Get('globeNames') or (ns.FlatOn and ns.FlatOn()) then return end
	Zones()
	Bent()
end)
-- (come to rest without another drawing: one more)
ns.GlobeOn('frame', function()
	if waiting and Resting() then
		waiting = false
		G.Changed()
	end
end)

-- For the checks outside the game: where each shown name lies, and how far a curved one was moved.
function ns.NamesState()
	local out = {}
	for _, label in ipairs(G.Labels()) do
		if label.shown and label.kind == 'zone' then
			out[label.text] = { x = label.x, y = label.y, w = label.wide, h = label.high }
		elseif label.lettersShown then
			out[label.text] = { north = label.north or 0, letters = label.letters }
		end
	end
	return out
end
