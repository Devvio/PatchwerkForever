-- Globe (Thread): quest areas.
--
-- Where each objective of your quests is done, as a shaded area on the map with a line round it, as the
-- game's own map shades the area of the quest you track. With Show Quest Areas (on as it comes, under Show
-- Quests) and QuestieDB installed:
--
--   whose        every quest in your log that is not done yet (Quest Areas For: all of them, the ones you
--                track, or only the one selected), one area for each objective still to do
--   where        QuestieDB says where every creature and object of an objective stands (the base's QuestDB
--                gives those spots). Spots near each other are one area: a line drawn round the outermost of
--                them, a little way off, its corners rounded. An objective found in three places has three
--                areas; one creature that stands alone has a small round one
--   how strong   the quest picked out (the one the route follows, you chose, the game's arrow is on, or
--                picked in the quest log beside the globe) is shaded in gold, as its mark is; the one whose
--                mark or area you point at strongly in blue, all its areas together. The others are only a
--                thin line round the land while one is picked out or there are more than a FEW of them: laid
--                over each other, many shaded areas are one blue blur
--   its number   the quest's own (the one on its mark), in each area its mark is not in (gold ones need none)
--   pointing     at an area names its quest and its objective, as pointing at a mark does, and the other
--                quests whose areas lie there too
--   a click      on an area (or Fit by key with the area at the middle) opens its quest in the quest log
--                beside the globe, with its details (QuestLog.lua); where several lie over each other, it
--                asks which. A mark there takes the click first
--
-- The game draws these areas itself, but only inside its own map's frame, flat, and gives no addon their
-- shape: so they are worked out here. Without QuestieDB there are none, and the ring round where the quest
-- picked out is done (Quests.lua) stands in as before.
--
-- An area is no piece of the map: it is drawn with pictures of its own, each moved by its corners to where
-- its part of the area is seen (the middle of the area and three points of its outline), so it lies on the
-- land, raised as the land is, and turns and zooms with it. How strongly a picture shows is in its colour
-- alone, never SetAlpha as well: this client keeps one alpha for a picture (Chart.lua's tide).
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks
local db = ns.Base and ns.Base.QuestDB

local sin, cos, floor, ceil, min, max, abs, sqrt, pi = math.sin, math.cos, math.floor, math.ceil, math.min, math.max, math.abs, math.sqrt, math.pi
local atan2 = math.atan2 or math.atan

local VIEW, SEEN, half = G.VIEW, G.SEEN, G.half
local PLAIN = 'Interface\\Buttons\\WHITE8x8'
local LINE = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\line'      -- (across it: dark edges, a pale middle)
local LINK = 150                      -- yards: spots nearer each other than this are one area
local PAD = 45                        -- yards the line runs outside the outermost spots
local ARC = pi / 6                    -- its corners are rounded in steps of this
local ROUND = 12                      -- the points of the round area of a single spot
local PER_OBJECTIVE = 6               -- areas for one objective at most: the ones with the most spots
local MOST = 60                       -- areas in all at most
local MOST_FILLS, MOST_STROKES = 900, 1500     -- pictures at most
local FROM, FULL = VIEW * 0.7, VIEW * 1.1      -- zooming in, they come in between these (the globe's radius, points)
local STEP = 2.5                      -- an outline's points nearer than this on the screen (points) are passed over
local WEDGE = 2.6                     -- a part of an area's inside spans less than this of a turn round its middle (radians)
local COLOUR = { 0.30, 0.64, 1.00 }   -- the blue the game's own map shades a quest's area in
local GOLD = { 1.00, 0.76, 0.20 }     -- and the quest picked out: gold, as its mark is
local FEW = 12                        -- with more areas than this they are not all shaded
local NUMBERS, NUMBER_ROOM = 40, 11   -- numbers written in areas at most; and how far one must reach on the screen (points)
local FILL, FILL_PICKED, FILL_HOT = 0.20, 0.34, 0.42
local EDGE, EDGE_PICKED, EDGE_QUIET = 1.00, 1.00, 0.95
local WIDTH, WIDTH_PICKED = 4.8, 5.6    -- (its dark edges wide enough to be seen: tools/globe_contrast.py)

local log = rawget(_G, 'C_QuestLog') or {}

local function Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a, b = pcall(fn, ...)
	if ok then return a, b end
	return nil
end

local function Ready()
	return ns.Get('globeQuests') and ns.Get('globeQuestAreas') and type(db) == 'table' and type(db.Ready) == 'function'
		and db:Ready() and type(db.Spots) == 'function'
end

---------------------------------------------------------------------------
-- From spots to areas
---------------------------------------------------------------------------
-- A quest's spots ({ map, x, y }, world yards) in groups: two spots are in one group when a chain of spots,
-- each within LINK of the next, joins them. The largest PER_OBJECTIVE groups: each { map =, pts = { { x, y } } }.
local function Groups(spots)
	local parent, cells = {}, {}
	local function Root(i)
		while parent[i] ~= i do
			parent[i] = parent[parent[i]]
			i = parent[i]
		end
		return i
	end
	local good = {}
	for _, s in ipairs(spots) do
		if type(s) == 'table' and type(s[1]) == 'number' and type(s[2]) == 'number' and type(s[3]) == 'number' then good[#good + 1] = s end
	end
	for i, s in ipairs(good) do
		parent[i] = i
		local cx, cy = floor(s[2] / LINK), floor(s[3] / LINK)
		for ix = cx - 1, cx + 1 do
			for iy = cy - 1, cy + 1 do
				local cell = cells[s[1] * 1e8 + (ix + 5000) * 1e4 + iy + 5000]
				if cell then
					for _, j in ipairs(cell) do
						local o = good[j]
						if (o[2] - s[2]) ^ 2 + (o[3] - s[3]) ^ 2 <= LINK * LINK then
							local a, b = Root(i), Root(j)
							if a ~= b then parent[b] = a end
						end
					end
				end
			end
		end
		local key = s[1] * 1e8 + (cx + 5000) * 1e4 + cy + 5000
		local cell = cells[key]
		if not cell then
			cell = {}
			cells[key] = cell
		end
		cell[#cell + 1] = i
	end
	local by, list = {}, {}
	for i, s in ipairs(good) do
		local root = Root(i)
		local group = by[root]
		if not group then
			group = { map = s[1], pts = {} }
			by[root] = group
			list[#list + 1] = group
		end
		group.pts[#group.pts + 1] = { s[2], s[3] }
	end
	table.sort(list, function(a, b)
		if #a.pts ~= #b.pts then return #a.pts > #b.pts end
		if a.pts[1][1] ~= b.pts[1][1] then return a.pts[1][1] < b.pts[1][1] end
		return a.pts[1][2] < b.pts[1][2]
	end)
	for i = #list, PER_OBJECTIVE + 1, -1 do list[i] = nil end
	return list
end

-- The outermost of a group's points, in order round them (counter-clockwise as x and y are written).
local function Hull(pts)
	table.sort(pts, function(a, b)
		if a[1] ~= b[1] then return a[1] < b[1] end
		return a[2] < b[2]
	end)
	local own = {}
	for _, p in ipairs(pts) do
		local last = own[#own]
		if not (last and abs(last[1] - p[1]) < 0.5 and abs(last[2] - p[2]) < 0.5) then own[#own + 1] = p end
	end
	if #own < 3 then return own end
	local function Turn(o, a, b) return (a[1] - o[1]) * (b[2] - o[2]) - (a[2] - o[2]) * (b[1] - o[1]) end
	local hull = {}
	for i = 1, #own do
		while #hull >= 2 and Turn(hull[#hull - 1], hull[#hull], own[i]) <= 0 do hull[#hull] = nil end
		hull[#hull + 1] = own[i]
	end
	local lower = #hull + 1
	for i = #own - 1, 1, -1 do
		while #hull >= lower and Turn(hull[#hull - 1], hull[#hull], own[i]) <= 0 do hull[#hull] = nil end
		hull[#hull + 1] = own[i]
	end
	hull[#hull] = nil                 -- (the first again)
	return hull
end

-- The line round them: PAD outside each side, and round each corner in an arc.
local function Outline(hull)
	local out, n = {}, #hull
	if n == 1 then
		for k = 0, ROUND - 1 do
			local a = 2 * pi * k / ROUND
			out[#out + 1] = { hull[1][1] + PAD * cos(a), hull[1][2] + PAD * sin(a) }
		end
		return out
	end
	for i = 1, n do
		local p, q, s = hull[(i - 2) % n + 1], hull[i], hull[i % n + 1]
		-- (the way out from the side that comes to this corner, and from the one that leaves it)
		local a0 = atan2(-(q[1] - p[1]), q[2] - p[2])
		local a1 = atan2(-(s[1] - q[1]), s[2] - q[2])
		local sweep = (a1 - a0) % (2 * pi)
		if sweep > pi * 1.5 then sweep = 0 end       -- (all but straight on: no arc, not a whole turn the other way)
		local steps = max(1, ceil(sweep / ARC - 0.001))
		for k = 0, steps do
			local a = a0 + sweep * k / steps
			out[#out + 1] = { q[1] + PAD * cos(a), q[2] + PAD * sin(a) }
		end
	end
	return out
end

local areas = {}                      -- the areas as last worked out
local byQuest = {}                    -- [quest] = true: it has an area
local stale, builtKey = true, nil

-- An outline's inside, in parts: each from the middle to three points of the outline, one after the other
-- (i, j, l), or to two where three would span too much of a turn round the middle (l the same as j). A part
-- with four corners is drawn as two triangles, and which two is the game's choice: so no part may be hollow at
-- the middle, as one along the side of a long thin area would be.
local function Fan(outline, cx, cy)
	local n = #outline
	local turn, fan = {}, {}
	for i, o in ipairs(outline) do turn[i] = atan2(o[2] - cy, o[1] - cx) end
	local i = 1
	while i <= n do
		local j = i % n + 1
		local l = j % n + 1
		if i < n and (turn[j] - turn[i]) % (2 * pi) + (turn[l] - turn[j]) % (2 * pi) < WEDGE then
			fan[#fan + 1], fan[#fan + 2], fan[#fan + 3] = i, j, l
			i = i + 2
		else
			fan[#fan + 1], fan[#fan + 2], fan[#fan + 3] = i, j, j
			i = i + 1
		end
	end
	return fan
end

-- One group of spots as an area: its outline and its middle as directions on the sphere.
local function Area(group)
	local outline = Outline(Hull(group.pts))
	local n = #outline
	if n < 3 then return nil end
	local cx, cy = 0, 0
	for _, o in ipairs(outline) do cx, cy = cx + o[1], cy + o[2] end
	cx, cy = cx / n, cy / n
	local ring, reach = {}, 0
	for i, o in ipairs(outline) do
		local p = Marks.Where(group.map, o[1], o[2])
		if not p then return nil end
		ring[i] = p
		reach = max(reach, sqrt((o[1] - cx) ^ 2 + (o[2] - cy) ^ 2))
	end
	local mid = Marks.Where(group.map, cx, cy)
	if not mid then return nil end
	return { map = group.map, x = cx, y = cy, ring = ring, mid = mid, fan = Fan(outline, cx, cy), reach = reach, spots = #group.pts,
		sx = {}, sy = {}, texts = {} }
end

-- For the quest journal's overview of where a quest is done (QuestLog.lua): each of its objectives, with the
-- areas of those still to do in the world: { text =, done =, areas = { { map =, outline = { { x, y } }, x =, y =
-- (its middle), fan =, spots = { { x, y } } } } }. A quest the game lists no objectives for has one, of all
-- QuestieDB's spots for it. Nothing without QuestieDB; whether quest areas are shown on the globe or not.
function ns.QuestAreaShapes(id)
	local out = {}
	if not (type(db) == 'table' and type(db.Ready) == 'function' and db:Ready() and type(db.Spots) == 'function') then return out end
	local function Add(text, done, spots)
		local entry = { text = text, done = done, areas = {} }
		for _, group in ipairs(Groups(type(spots) == 'table' and spots or {})) do
			local pts = {}
			for i, p in ipairs(group.pts) do pts[i] = { p[1], p[2] } end
			local outline = Outline(Hull(group.pts))
			local n = #outline
			if n >= 3 then
				local cx, cy = 0, 0
				for _, o in ipairs(outline) do cx, cy = cx + o[1], cy + o[2] end
				cx, cy = cx / n, cy / n
				entry.areas[#entry.areas + 1] = { map = group.map, outline = outline, x = cx, y = cy, fan = Fan(outline, cx, cy), spots = pts }
			end
		end
		out[#out + 1] = entry
	end
	local any = false
	for n, o in ipairs(Ask(log.GetQuestObjectives, id) or {}) do
		if type(o) == 'table' then
			any = true
			Add(o.text, o.finished and true or false, not o.finished and (Ask(db.Spots, id, 'objective', n)) or nil)
		end
	end
	if not any then Add(nil, false, (Ask(db.Spots, id, 'objective'))) end
	return out
end

local function Done(id)
	return (Ask(log.IsComplete, id) or Ask(log.ReadyForTurnIn, id)) and true or false
end

local function Watched(id)
	if type(log.GetQuestWatchType) == 'function' then return Ask(log.GetQuestWatchType, id) ~= nil end
	for i = 1, Ask(log.GetNumQuestWatches) or 0 do
		if Ask(log.GetQuestIDForQuestWatchIndex, i) == id then return true end
	end
	return false
end

-- The quests picked out: the one the route follows, you chose or the game's arrow is on; the one picked in
-- the quest log beside the globe; and the one whose mark is pointed at.
local function Picked()
	local hot = Marks.Hot()
	return ns.QuestPicked and ns.QuestPicked() or nil, ns.QuestLogPicked and ns.QuestLogPicked() or nil,
		hot and type(hot.quest) == 'number' and hot.quest or nil
end

local function Build(first, second, third)
	areas, byQuest = {}, {}
	local of = ns.Get('globeQuestAreasOf')
	local function Add(id, title, text, spots)
		if type(spots) ~= 'table' or #spots == 0 then return end
		for _, group in ipairs(Groups(spots)) do
			if #areas >= MOST then return end
			local area = Area(group)
			if area then
				-- (two objectives done at the very same spots, as two things the same creatures drop: one area)
				local same
				for _, one in ipairs(areas) do
					if one.quest == id and one.map == area.map and one.spots == area.spots
						and abs(one.x - area.x) < 1 and abs(one.y - area.y) < 1 then
						same = one
						break
					end
				end
				if same then
					area = same
				else
					area.quest, area.title = id, title
					areas[#areas + 1] = area
					byQuest[id] = true
				end
				if type(text) == 'string' and text ~= '' then area.texts[#area.texts + 1] = text end
			end
		end
	end
	local function Quest(id, title)
		local any = false
		local objectives = Ask(log.GetQuestObjectives, id)
		for n, o in ipairs(type(objectives) == 'table' and objectives or {}) do
			if type(o) == 'table' then
				any = true
				if not o.finished then Add(id, title, o.text, (Ask(db.Spots, id, 'objective', n))) end
			end
		end
		-- (the game lists no objectives for it: all that QuestieDB has for the quest)
		if not any then Add(id, title, nil, (Ask(db.Spots, id, 'objective'))) end
	end
	-- (the quests picked out first: where there are more areas than are drawn, theirs are among them)
	for turn = 1, 2 do
		for i = 1, Ask(log.GetNumQuestLogEntries) or 0 do
			local info = Ask(log.GetInfo, i)
			if type(info) == 'table' and not info.isHeader and not info.isHidden and type(info.questID) == 'number' then
				local id = info.questID
				local mine = id == first or id == second or id == third
				local wanted = mine or of == 'all' or (of == 'tracked' and Watched(id))
				if wanted and mine == (turn == 1) and not Done(id) and #areas < MOST then
					Quest(id, type(info.title) == 'string' and info.title or Ask(log.GetTitleForQuestID, id) or 'Quest')
				end
			end
		end
	end
end

-- The areas, worked out again when your quests have changed (or which of them are wanted).
local function Areas()
	local first, second, third = Picked()
	local key = ns.Get('globeQuestAreasOf') == 'all' and 'all'
		or ('%s:%s:%s:%s'):format(tostring(ns.Get('globeQuestAreasOf')), tostring(first), tostring(second), tostring(third))
	if stale or key ~= builtKey then
		stale, builtKey = false, key
		Build(first, second, third)
	end
	return areas, first, second, third
end

-- Whether a quest's area is shown (Quests.lua: the ring round where the quest picked out is done stands in
-- for its area only where it has none).
function ns.QuestHasArea(id)
	if not Ready() then return false end
	Areas()
	return byQuest[id] == true
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------
local fills, strokes = {}, {}         -- the pictures the areas are shaded with, and their outlines drawn with
local fillsUsed, strokesUsed = 0, 0
local shown = {}                      -- the areas drawn at the last drawing
local xMost, yLow, yHigh = half, -half, half
local over                            -- the area pointed at
local others = {}                     -- and the other quests' areas that lie there too
local tipUp = false

local function Picture(list, i, file)
	local t = list[i]
	if not t then
		local _, _, canvas = G.Frames()
		t = canvas:CreateTexture(nil, 'ARTWORK')
		if t.SetSnapToPixelGrid then
			t:SetSnapToPixelGrid(false)
			t:SetTexelSnappingBias(0)
		end
		-- (it rests on the whole picture, once: after that only its corners are moved)
		t:SetPoint('TOPLEFT', canvas, 'TOPLEFT', 0, 0)
		t:SetSize(VIEW, VIEW)
		t:SetTexture(file)
		t:SetDrawLayer('ARTWORK', 7)      -- (over every map piece, with the other lines; under the marks and the names)
		list[i] = t
	end
	return t
end

-- (how much of it shows is in its colour's alpha, and nowhere else; set only when it changes enough to see)
local ink = COLOUR                    -- the colour of the area being drawn
local function Tint(t, alpha)
	local a = floor(alpha * 64 + 0.5)
	if t.areaAlpha ~= a or t.areaInk ~= ink then
		t.areaAlpha, t.areaInk = a, ink
		t:SetVertexColor(ink[1], ink[2], ink[3], a / 64)
	end
	if not t.areaOn then
		t.areaOn = true
		t:Show()
	end
end

-- A part of an area's inside: from its middle to three points of its outline, one after the other (or to
-- two, the third the same as the second).
local function Fill(mx, my, x1, y1, x2, y2, x3, y3, alpha)
	if fillsUsed >= MOST_FILLS then return end
	if max(mx, x1, x2, x3) < -xMost or min(mx, x1, x2, x3) > xMost or max(my, y1, y2, y3) < yLow or min(my, y1, y2, y3) > yHigh then return end
	fillsUsed = fillsUsed + 1
	local t = Picture(fills, fillsUsed, PLAIN)
	-- (its corners, the way round: upper left, lower left, lower right, upper right)
	t:SetVertexOffset(1, mx + half, my - half)
	t:SetVertexOffset(2, x1 + half, y1 + half)
	t:SetVertexOffset(4, x2 - half, y2 + half)
	t:SetVertexOffset(3, x3 - half, y3 - half)
	Tint(t, alpha)
end

local function Stroke(x1, y1, x2, y2, width, alpha)
	if strokesUsed >= MOST_STROKES then return end
	local dx, dy = x2 - x1, y2 - y1
	local length = sqrt(dx * dx + dy * dy)
	if length < 0.01 then return end
	if (x1 < -xMost and x2 < -xMost) or (x1 > xMost and x2 > xMost) or (y1 < yLow and y2 < yLow) or (y1 > yHigh and y2 > yHigh) then return end
	strokesUsed = strokesUsed + 1
	local t = Picture(strokes, strokesUsed, LINE)
	dx, dy = dx / length, dy / length
	-- (a little past its two ends, so the stretches join)
	x1, y1, x2, y2 = x1 - dx * 0.5, y1 - dy * 0.5, x2 + dx * 0.5, y2 + dy * 0.5
	local nx, ny = -dy * width / 2, dx * width / 2
	t:SetVertexOffset(1, x1 + nx + half, y1 + ny - half)
	t:SetVertexOffset(2, x1 - nx + half, y1 - ny + half)
	t:SetVertexOffset(3, x2 + nx - half, y2 + ny - half)
	t:SetVertexOffset(4, x2 - nx - half, y2 - ny + half)
	Tint(t, alpha)
end

-- One area: where its outline and its middle are seen, then its inside and the line round it. Nothing of
-- one that reaches behind the globe's edge (it has faded out by there), or off a flat map. hot: its quest is
-- pointed at; quiet: another stands out, or there are many: a thin line and no more.
local function Draw(area, r, b, Project, strength, picked, hot, quiet)
	local ring, sx, sy = area.ring, area.sx, area.sy
	local n = #ring
	local mx, my
	if Project then
		local on
		mx, my, on = Project(area.mid)
		if not (mx and on) then return end
		for i = 1, n do
			local x, y, there = Project(ring[i])
			if not (x and there) then return end
			sx[i], sy[i] = x, y
		end
	else
		local m = area.mid
		local z = m[1] * b[1] + m[2] * b[2] + m[3] * b[3]
		if z <= SEEN + 0.02 then return end
		strength = strength * G.Smooth(SEEN + 0.02, SEEN + 0.12, z)
		mx, my = G.Seen(m, r)
		-- (wholly out of the picture: told by its middle and how far it reaches from there)
		local reach = area.reach * Marks.PointsAYard(r) * 1.6 + 8
		if mx + reach < -xMost or mx - reach > xMost or my + reach < yLow or my - reach > yHigh then return end
		for i = 1, n do
			local x, y, vz = G.Seen(ring[i], r)
			if vz <= SEEN + 0.01 then return end
			sx[i], sy[i] = x, y
		end
	end
	if strength < 0.02 then return end
	ink = picked and GOLD or COLOUR
	quiet = quiet and not (picked or hot)
	local fill = (hot and FILL_HOT or picked and FILL_PICKED or quiet and 0 or FILL) * strength
	local fan = area.fan
	for k = 1, quiet and 0 or #fan, 3 do
		local i, j, l = fan[k], fan[k + 1], fan[k + 2]
		Fill(mx, my, sx[i], sy[i], sx[j], sy[j], sx[l], sy[l], fill)
	end
	local width = (picked or hot) and WIDTH_PICKED or WIDTH
	local edge = ((picked or hot) and EDGE_PICKED or quiet and EDGE_QUIET or EDGE) * strength
	local px, py = sx[1], sy[1]
	for i = 2, n + 1 do
		local x, y = sx[(i - 1) % n + 1], sy[(i - 1) % n + 1]
		if i > n or abs(x - px) + abs(y - py) >= STEP then
			Stroke(px, py, x, y, width, edge)
			px, py = x, y
		end
	end
	area.mx, area.my, area.alpha, area.picked, area.quiet, area.edge = mx, my, fill, picked, quiet, edge
	shown[#shown + 1] = area
end

-- The quests' numbers, each in the areas its mark is not in: where the area is large enough on the screen and
-- nothing lies at its middle.
local numbers, numbersUsed = {}, 0
local function Number(area, n)
	if numbersUsed >= NUMBERS then return end
	local s = ns.TextScale()
	local x, y, w, h = area.mx, area.my, 7 * s, 6 * s
	if Marks.Room.Under(x - w, x + w, y - h, y + h, 1) > 0 then return end
	numbersUsed = numbersUsed + 1
	local fs = numbers[numbersUsed]
	if not fs then
		local _, _, canvas = G.Frames()
		fs = canvas:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		ns.GlobeText(fs, 'Fonts\\FRIZQT__.TTF', 12, 'always')
		numbers[numbersUsed] = fs
	end
	if fs.n ~= n then
		fs.n = n
		fs:SetText(tostring(n))
	end
	fs:SetTextColor(0.93, 0.96, 1, min(1, area.edge * 1.2))
	local _, _, canvas = G.Frames()
	fs:SetPoint('CENTER', canvas, 'CENTER', x, y)
	fs:Show()
	area.number = n
	Marks.Room.Take(x - w, x + w, y - h, y + h)
end

-- Which of the areas drawn get one.
local nth, nthOf = {}, nil            -- each quest with its number and its place, by its id; and the list they are from
local function Numbers(r, Project)
	local places = ns.QuestPlaces and ns.QuestPlaces()
	if not places then return end
	if places ~= nthOf then
		nth, nthOf = {}, places
		for n, one in ipairs(places) do nth[one.id] = { n = n, one = one } end
	end
	local least = Project and 0 or NUMBER_ROOM / Marks.PointsAYard(r)
	for _, area in ipairs(shown) do
		area.number = nil
		local at = not area.picked and area.reach >= least and nth[area.quest]
		if at then
			local one = at.one
			local marked = one.map == area.map and (one.x - area.x) ^ 2 + (one.y - area.y) ^ 2 <= area.reach ^ 2
			if not marked then Number(area, at.n) end
		end
	end
end

-- How much of the drawn outlines' lines crosses a box of the picture (30 for each 8 points of line): for words laid near them.
function ns.AreaLinesUnder(l, r, b, t)
	local sum = 0
	for _, area in ipairs(shown) do
		local sx, sy, n = area.sx, area.sy, #area.ring
		local px, py = sx[n], sy[n]
		for i = 1, n do
			local x, y = sx[i], sy[i]
			if max(px, x) > l and min(px, x) < r and max(py, y) > b and min(py, y) < t then
				local steps = max(1, floor((abs(x - px) + abs(y - py)) / 8))
				for k = 1, steps do
					local ax, ay = px + (x - px) * k / steps, py + (y - py) * k / steps
					if ax > l and ax < r and ay > b and ay < t then sum = sum + 30 end
				end
			end
			px, py = x, y
		end
	end
	return sum
end

local function Paint(r)
	local beforeNumbers = numbersUsed
	numbersUsed = 0
	local beforeFills, beforeStrokes = fillsUsed, strokesUsed
	fillsUsed, strokesUsed = 0, 0
	for i = #shown, 1, -1 do shown[i] = nil end
	if Ready() then
		local Project = ns.FlatOn and ns.FlatOn() and ns.FlatProject or nil
		local b = G.Basis()
		local strength = Project and 1 or G.Smooth(FROM, FULL, r)
		if (b or Project) and strength >= 0.02 then
			xMost, yLow, yHigh = G.Edges()
			local list, first, second, third = Areas()
			local pointed = third or over and over.quest
			local quiet = #list > FEW or pointed ~= nil or byQuest[first or 0] or byQuest[second or 0]
			for _, area in ipairs(list) do
				local id = area.quest
				Draw(area, r, b, Project, strength, id == first or id == second, id == pointed, quiet)
			end
			if strength > 0.5 and #shown > 0 then Numbers(r, Project) end
		end
	end
	for i = fillsUsed + 1, beforeFills do
		fills[i]:Hide()
		fills[i].areaOn = false
	end
	for i = numbersUsed + 1, beforeNumbers do numbers[i]:Hide() end
	for i = strokesUsed + 1, beforeStrokes do
		strokes[i]:Hide()
		strokes[i].areaOn = false
	end
end
ns.GlobeOn('paint', Paint)

---------------------------------------------------------------------------
-- Pointing
---------------------------------------------------------------------------
-- The area drawn at x, y (points from the globe's middle): the smallest of those round that point; and the
-- others there, of other quests, one for each.
local NONE, there = {}, {}
local function At(x, y)
	local best
	for i = #there, 1, -1 do there[i] = nil end
	for _, area in ipairs(shown) do
		local sx, sy = area.sx, area.sy
		local n = #area.ring
		local inside = false
		local j = n
		for i = 1, n do
			if (sy[i] > y) ~= (sy[j] > y) and x < sx[i] + (y - sy[i]) / (sy[j] - sy[i]) * (sx[j] - sx[i]) then inside = not inside end
			j = i
		end
		if inside then
			there[#there + 1] = area
			if not best or area.reach < best.reach then best = area end
		end
	end
	if #there < 2 then return best, NONE end
	local rest, seen = {}, { [best.quest] = true }
	for _, area in ipairs(there) do
		if not seen[area.quest] then
			seen[area.quest] = true
			rest[#rest + 1] = area
		end
	end
	return best, rest
end

local function Tip(area)
	if not area then
		if tipUp then ns.TipOff() end
		tipUp = false
		return
	end
	local lines = area.texts
	if #others > 0 then
		lines = {}
		for i, text in ipairs(area.texts) do lines[i] = text end
		for i, other in ipairs(others) do
			if i > 5 then
				lines[#lines + 1] = ns.SOFT:format(('and %d more'):format(#others - 5))
				break
			end
			lines[#lines + 1] = ns.SOFT:format('Also here:') .. ' ' .. (other.title or 'Quest')
		end
	end
	ns.TipHere({ name = area.title or 'Quest', what = 'Quest Area', lines = lines,
		does = ns.QuestDetails and { #others > 0 and 'choose which quest to read' or "open the quest's page" } or nil })
	tipUp = true
end

local hotQuest, wasReady
ns.GlobeOn('frame', function()
	-- (QuestieDB there or not, and used or not, can change while the globe is open: drawn again when it does,
	-- and the ring round the quest picked out comes or goes with its area)
	local ready = Ready() and true or false
	if ready ~= wasReady then
		wasReady, stale = ready, true
		Marks.Changed('quests')
	end
	-- (the quest whose mark is pointed at has its areas picked out: drawn again when that changes)
	local hot = Marks.Hot()
	local quest = hot and type(hot.quest) == 'number' and hot.quest or nil
	if quest ~= hotQuest then
		hotQuest = quest
		if Ready() then G.Changed() end
	end
	local now, rest = nil, NONE
	if hot then
		tipUp = false                 -- (a mark is pointed at: the tooltip is its own now)
	elseif #shown > 0 and not G.Turning() and not (ns.GlobeCovered and ns.GlobeCovered()) then
		local _, view = G.Frames()
		local x, y
		if G.ByKeys() then
			x, y = 0, -G.Lift()           -- (with keys or a gamepad, the middle of the picture is the pointer)
		elseif view:IsMouseOver() then
			x, y = G.Pointer()
		end
		if x then now, rest = At(x, y) end
	end
	-- (worked out again, an area is another table: the one pointed at is then found anew, here)
	if now ~= over or #rest ~= #others then
		over, others = now, rest
		Tip(now)
		G.Changed()
	end
end)

ns.GlobeOn('hide', function()
	over, others = nil, NONE
	Tip(nil)
end)

-- A click on an area opens its quest's details beside the globe (Marks.lua asks here after its marks, so a
-- mark on an area takes the click first; a Shift-click is the zone's quests' own, ZoneQuests.lua).
-- Whether a quest's area is pointed at.
function ns.QuestAreaOver() return over ~= nil end
function ns.QuestAreaPress(button, x, y, byKey)
	if button ~= 'LeftButton' or not ns.QuestDetails or not Ready() then return false end
	if not byKey and IsShiftKeyDown and IsShiftKeyDown() then return false end
	if byKey then x, y = 0, -G.Lift() end
	local area, rest = At(x, y)
	if not area then return false end
	if #rest == 0 then
		ns.QuestDetails(area.quest)
		return true
	end
	local _, view = G.Frames()
	G.Menu(view, function(root)
		root:CreateTitle('Quests Here')
		table.insert(rest, 1, area)
		for _, one in ipairs(rest) do root:CreateButton(one.title or 'Quest', function() ns.QuestDetails(one.quest) end) end
	end)
	return true
end

---------------------------------------------------------------------------
-- When they are worked out again
---------------------------------------------------------------------------
local function Again()
	stale = true
	G.Changed()
end
for _, event in ipairs({ 'QUEST_LOG_UPDATE', 'QUEST_WATCH_LIST_CHANGED', 'QUEST_ACCEPTED', 'QUEST_REMOVED', 'QUEST_TURNED_IN' }) do
	Marks.On(event, Again)
end

-- Show Quests and Show Quest Areas are on as they come; switched off before 1.12.0, they are switched on
-- once now, and stay as you set them afterwards.
ns.On('ADDON_LOADED', function(loaded)
	if loaded ~= ADDON then return end
	local kept = ns.Kept()
	if kept.questAreasOn then return end
	kept.questAreasOn = true
	local settings = kept.settings
	if type(settings) == 'table' then
		if settings.globeQuests == false then settings.globeQuests = nil end
		if settings.globeQuestAreas == false then settings.globeQuestAreas = nil end
	end
end)

ns.OnSetting(function(key)
	if key == 'globeQuestAreas' or key == 'globeQuestAreasOf' or key == 'globeQuests' then
		stale = true
		Marks.Changed('quests')       -- (the ring round the quest picked out comes back where its area goes)
	end
end)

-- For the checks outside the game: the areas drawn at the last drawing, and the pictures they took.
function ns.QuestAreasState()
	local out = { areas = {}, fills = fillsUsed, strokes = strokesUsed, made = #areas, over = over and over.title or nil,
		pictures = {} }
	for i, area in ipairs(shown) do
		local xs, ys = {}, {}
		for k = 1, #area.ring do xs[k], ys[k] = area.sx[k], area.sy[k] end
		out.areas[i] = { quest = area.quest, title = area.title, texts = area.texts, picked = area.picked or false,
			hot = area == over, quiet = area.quiet or false, number = area.number, spots = area.spots, x = xs, y = ys, mx = area.mx, my = area.my, alpha = area.alpha,
			map = area.map, wx = area.x, wy = area.y, reach = area.reach, fan = area.fan }
	end
	for i = 1, fillsUsed do out.pictures[#out.pictures + 1] = fills[i] end
	for i = 1, strokesUsed do out.pictures[#out.pictures + 1] = strokes[i] end
	return out
end
