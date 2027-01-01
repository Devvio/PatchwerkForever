-- Globe (Thread): where you go next, said once.
--
--   ns.Next()       the one place you are going to now, or nil:
--                   { name =, map =, x =, y =, p =, quest = }
--                   what Routes (Thread) follows; else the pin you track, the quest you chose, the first
--                   stop of My Route, the step your guide is on, the quest the game's arrow is on
--   on the globe    a gold ring round that place, its name under it, and how far it is
--   out of view     a gold arrowhead at the picture's edge, pointing the way to it, with the same words.
--                   A click on it turns the globe there
--
-- ns.PointTo and ns.Away are for any other place that should be pointed to or told as far away
-- (your group: Together.lua).
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks
local Base = ns.Base
local Guides, Choice, Following, MyRoute = Base.Guides, Base.Choice, Base.Following, Base.MyRoute

local max, min, abs, sqrt, floor, atan2 = math.max, math.min, math.abs, math.sqrt, math.floor, math.atan2
local RING = 44                       -- the ring round the place (points)
local INSET = 34                      -- a pointer stands this far inside the picture's edge
local TURN_TO = G.VIEW * 2.4          -- a click on the pointer turns the globe there, at least this close
local GOLD = { 1, 0.86, 0.35 }

---------------------------------------------------------------------------
-- What is next
---------------------------------------------------------------------------
local function Number(v) return type(v) == 'number' and v or nil end

local function QuestName(id)
	local log = rawget(_G, 'C_QuestLog')
	local ok, name = pcall(log and log.GetTitleForQuestID or error, id)
	return ok and type(name) == 'string' and name or 'Quest'
end

local function Made(name, map, x, y)
	local p = Number(x) and Number(y) and Marks.Where(map, x, y)
	return p and { name = name, map = map, x = x, y = y, p = p } or nil
end

-- (map, x, y: where it is done, if that is known; else as the base's quest data has it)
local function Quest(id, map, x, y)
	if type(id) ~= 'number' then return nil end
	if not map and Guides and Guides.QuestPlace then map, x, y = Guides.QuestPlace(id) end
	local at = map and Made(QuestName(id), map, x, y) or nil
	if at then at.quest = id end
	return at
end

local function Stops() return type(MyRoute) == 'table' and MyRoute.Entries and MyRoute:Entries() or {} end

-- The step a guide is on; 'route' is My Route's own reader, which knows of stops skipped or put first.
local function Step(source)
	local info = Guides and Guides.Read and Guides:Read(0, source)
	if type(info) ~= 'table' or not info.map then return nil end
	local stop = source == 'route' and Stops()[info.index]
	local word = not stop and Guides.Words and Guides.Words(info, 1)[1]
	local name = stop and (stop.name or stop.label) or word and word:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')
	return Made(name or source == 'route' and 'Your Next Stop' or info.reader or 'Guide', info.map, info.x, info.y)
end

local function Followed()
	local info = type(Following) == 'table' and Following.Get and Following:Get()
	if type(info) ~= 'table' or info.kind == 'none' then return nil end
	-- (where the planner says itself where it goes, that is the place: its key ends with it)
	local map, x, y = tostring(info.key or ''):match('@(%-?%d+):(%-?%d+):(%-?%d+)$')
	map, x, y = tonumber(map), tonumber(x), tonumber(y)
	if type(info.quest) == 'number' then return Quest(info.quest, map, x, y) end
	if info.kind == 'guide' then return Step(info.source) end
	if not map then return nil end
	local name = info.kind == 'pin' and (ns.PinName and ns.PinName(map, x, y) or 'Map Pin') or info.kind == 'gather' and 'Gathering' or 'Your Next Stop'
	for _, e in ipairs(Stops()) do
		if e.map == map and Number(e.x) and abs(e.x - x) < 3 and abs(e.y - y) < 3 then name = e.name or e.label or name break end
	end
	return Made(name, map, x, y)
end

local kept, keptAt
function ns.Next()
	local now = GetTime()
	if keptAt and now - keptAt < 0.5 then return kept or nil end
	keptAt = now
	kept = ns.Try('the globe', function()
		-- (a ghost has one way to go)
		local body = ns.DeadPlaces and UnitIsGhost and ns.Ask(UnitIsGhost, 'player') and ns.DeadPlaces()
		if body then return Made('Your Body', body[1], body[2], body[3]) end
		local at = Followed()
		if at then return at end
		if ns.TrackedPin then
			local map, x, y = ns.TrackedPin()
			if map then return Made(ns.PinName(map, x, y) or 'Map Pin', map, x, y) end
		end
		local choice = type(Choice) == 'table' and Choice.Get and Choice:Get()
		if type(choice) == 'table' and choice.kind == 'quest' then at = Quest(choice.id) end
		return at or Step('route') or Step() or Quest(ns.QuestPicked and ns.QuestPicked())
	end) or false
	return kept or nil
end
local function Stale()
	keptAt = nil
	G.Changed()
end
for _, one in ipairs({ Following, Choice, MyRoute }) do
	if type(one) == 'table' and one.OnChange then one:OnChange(Stale) end
end
for _, event in ipairs({ 'QUEST_LOG_UPDATE', 'SUPER_TRACKING_CHANGED', 'USER_WAYPOINT_UPDATED', 'PLAYER_ALIVE', 'PLAYER_UNGHOST', 'CORPSE_POSITION_UPDATE' }) do Marks.On(event, Stale) end

---------------------------------------------------------------------------
-- How far away
---------------------------------------------------------------------------
-- Which of the eight ways a step (north, west, in yards) goes, from the north round by the east.
local WAYS = { 'north', 'north-east', 'east', 'south-east', 'south', 'south-west', 'west', 'north-west' }
local LETTERS = { 'N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW' }
local function Which(north, west) return floor(atan2(-west, north) / (math.pi / 4) + 0.5) % 8 + 1 end
function ns.WhichWay(north, west) return WAYS[Which(north, west)] end

-- The way from you to a place in a straight line, in words ('520 yards south-west'), in yards, and in short words
-- ('520 yards SW': where a column is narrow); '' and nil from another land.
local said, short = {}, {}            -- distances put in words, by the number and the way
function ns.Away(map, x, y)
	local c, _, wx, wy = G.MyPlace()
	if c then
		if c ~= G.continents[map] then return '', nil end
	elseif map and not G.continents[map] and ns.UnitGround then
		-- (in a dungeon or on a battleground: a land of its own)
		local land, north, west = ns.UnitGround('player')
		if land ~= map then return '', nil end
		wx, wy = north, west
	else
		return '', nil
	end
	return ns.AwayBy(x - wx, y - wy)
end
-- The same for so many yards north and west of you.
function ns.AwayBy(north, west)
	local yards = sqrt(north ^ 2 + west ^ 2)
	if yards < 20 then return 'you are here', yards, 'here' end
	local n = yards < 1000 and floor(yards / 10 + 0.5) * 10 or floor(yards / 100 + 0.5) * 100
	local way = Which(north, west)
	local key = n * 8 + way
	if not said[key] then
		said[key] = ('%s yards %s'):format(ns.Grouped(n), WAYS[way])
		short[key] = ('%s yards %s'):format(ns.Grouped(n), LETTERS[way])
	end
	return said[key], yards, short[key]
end
-- The same for a point of the sphere.
function ns.AwayFrom(p)
	local map, x, y = Marks.Place(p)
	if not map then return '', nil end
	return ns.Away(map, x, y)
end

---------------------------------------------------------------------------
-- A way pointer: at the picture's edge, toward a place out of view
---------------------------------------------------------------------------
local pointers = {}
local function Pointer(id)
	local b = pointers[id]
	if b then return b end
	local _, view, canvas = G.Frames()
	b = CreateFrame('Button', nil, view)
	b:SetSize(30, 30)
	b:SetFrameLevel(canvas:GetFrameLevel() + 2)
	b.tex = b:CreateTexture(nil, 'OVERLAY')
	b.tex:SetAllPoints(b)
	b.tex:SetTexture(Marks.Icon('point'))
	b.text = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	ns.GlobeText(b.text, 'Fonts\\FRIZQT__.TTF', 12, 'always')
	b:SetScript('OnClick', function(self)
		if not self.p then return end
		if self.go then return self.go() end
		if self.p.land then return ns.InsideGo(self.p.x, self.p.y, 200) end
		ns.UndoLook()
		G.GlideTo(self.p, max(G.look.r, TURN_TO))
	end)
	b:SetScript('OnEnter', function(self)
		ns.Tip(self, 'ANCHOR_CURSOR', { name = self.name, lines = self.words, does = { self.go and 'show that zone' or self.p and self.p.land and 'show it' or 'show it on the globe' } })
	end)
	b:SetScript('OnLeave', ns.TipOff)
	b:Hide()
	pointers[id] = b
	return b
end

-- Whether a place on the globe is in view, and where: x, y from the globe's middle.
local function InView(p)
	local x, y, z = G.Seen(p, G.look.r, G.FLOAT)
	local xm, low, high = G.Edges()
	return z > G.SEEN + 0.02 and abs(x) < xm - 6 and y > low + 6 and y < high - 6, x, y
end
ns.InPicture = InView

-- What is pointed to when it is out of the picture: fn is given a function to call with each place there is,
-- add(id, p, name, words, colour, go); p is a direction on the globe, or { land, x, y } for a place on a dungeon's own map. They are laid in the order of their rank (1 is the next stop), before the
-- names on the map: where two are side by side, the later one is its arrow alone.
local givers = {}
function ns.PointTo(rank, fn)
	givers[#givers + 1] = { rank = rank, fn = fn }
	table.sort(givers, function(a, b) return a.rank < b.rank end)
end
local laidOut = {}                    -- the room the words of this drawing's pointers take: { left, right, low, high }
local drawing = 0                     -- and the drawing's number

-- A pointer that would lie under the scroll, the scale or a panel is moved to beside it, the shortest way that stays in the
-- picture: its place, and whether it was moved aside.
local HALF = 17                       -- half a pointer, and a little
local cx, cy, moved
local function Clear(l, r, b, t)
	if cx + HALF <= l or cx - HALF >= r or cy + HALF <= b or cy - HALF >= t then return end
	local xm, low, high = G.Edges()
	local best, nx, ny, aside
	local function Try(x, y, side)
		local far = abs(x - cx) + abs(y - cy)
		if abs(x) <= xm - HALF and y >= low + HALF and y <= high - HALF and (not best or far < best) then best, nx, ny, aside = far, x, y, side end
	end
	Try(r + HALF, cy, true)
	Try(l - HALF, cy, true)
	Try(cx, b - HALF)
	Try(cx, t + HALF)
	if best then cx, cy, moved = nx, ny, aside or moved end
end
local function Beside(x, y)
	cx, cy, moved = x, y, false
	if ns.EachOver then for _ = 1, 2 do ns.EachOver(Clear) end end
	return cx, cy, moved
end

-- The pointer `id` set toward a place, if it is out of view. colour: { r, g, b }; go: what a press on it does, if not to
-- turn the globe there.
local function Point(id, p, name, words, colour, go)
	local flat = ns.FlatOn and ns.FlatOn()
	local dx, dy
	if flat then
		if not p.land or ns.PlaceSeen(p.land, p.x, p.y) then return false end
		local on, u, v = ns.FlatFrom(p.land, p.x, p.y)
		if not on then return false end
		dx, dy = ns.FlatPoints(u, v, true)
		if not dx then return false end
	else
		local s = not p.land and not InView(p) and G.Basis()
		if not s then return false end
		dx, dy = p[1] * s[4] + p[2] * s[5] + p[3] * s[6], p[1] * s[7] + p[2] * s[8] + p[3] * s[9]
	end
	local b = Pointer(id)
	b.drawn = drawing
	local d = sqrt(dx * dx + dy * dy)
	if d < 1e-6 then dx, d = 1, 1 end
	dx, dy = dx / d, dy / d
	-- (on the globe's edge while the whole of it is in view, else on the picture's)
	local xm, low, high = G.Edges()
	local reach = flat and 1e5 or max(20, G.look.r * G.EYE / sqrt(G.EYE * G.EYE - 1) - 22)
	if dx ~= 0 then reach = min(reach, (xm - INSET) / abs(dx)) end
	if dy > 0 then reach = min(reach, (high - INSET) / dy) elseif dy < 0 then reach = min(reach, (low + INSET) / dy) end
	local x, y, aside = Beside(dx * reach, dy * reach)
	aside = aside or abs(dx) > 0.7        -- (its words beside it: toward the picture's middle)
	local left = x > 0
	local _, _, canvas = G.Frames()
	b.p, b.name, b.go, b.x, b.y = p, name, go, x, y
	b:ClearAllPoints()
	b:SetPoint('CENTER', canvas, 'CENTER', x, y)
	b.tex:SetRotation(atan2(dy, dx) - math.pi / 2)
	colour = colour or GOLD
	if b.colour ~= colour then
		b.colour = colour
		if b.tex.SetDesaturated then b.tex:SetDesaturated(colour ~= GOLD) end
		if colour == GOLD then b.tex:SetVertexColor(1, 1, 1) else b.tex:SetVertexColor(colour[1], colour[2], colour[3]) end
		b.text:SetTextColor(colour[1], colour[2], colour[3])
	end
	if b.words ~= words or b.of ~= name or b.scale ~= ns.TextScale() then
		b.words, b.of, b.scale = words, name, ns.TextScale()
		b.text:SetText(words and words ~= '' and (name .. '\n' .. words) or name)
		b.wide, b.high = ns.TextWide(b.text) + 6, ns.TextHigh(b.text)
	end
	b.text:ClearAllPoints()
	-- (its words on the side toward the picture's middle)
	if aside then
		b.text:SetPoint(left and 'RIGHT' or 'LEFT', b, left and 'LEFT' or 'RIGHT', left and -4 or 4, 0)
		b.text:SetJustifyH(left and 'RIGHT' or 'LEFT')
	else
		b.text:SetPoint(dy > 0 and 'TOP' or 'BOTTOM', b, dy > 0 and 'BOTTOM' or 'TOP', 0, dy > 0 and -2 or 2)
		b.text:SetJustifyH('CENTER')
	end
	b:Show()
	-- (the names keep off it and its words)
	local wide, high = b.wide, b.high
	local l, r, low2, high2
	if aside then
		l, r, low2, high2 = left and x - 15 - wide or x + 15, left and x - 15 or x + 15 + wide, y - high / 2, y + high / 2
	else
		l, r, low2, high2 = x - wide / 2, x + wide / 2, dy > 0 and y - 15 - high or y + 15, dy > 0 and y - 15 or y + 15 + high
	end
	-- (where another's words are there already, the arrow alone: pointed at, it says whose it is)
	local room = true
	for _, box in ipairs(laidOut) do
		if box[1] < r and box[2] > l and box[3] < high2 and box[4] > low2 then room = false end
	end
	if room then b.text:Show() else b.text:Hide() end
	Marks.Room.Take(x - 15, x + 15, y - 15, y + 15)
	laidOut[#laidOut + 1] = { x - 15, x + 15, y - 15, y + 15 }
	if room then
		Marks.Room.Take(l, r, low2, high2)
		laidOut[#laidOut + 1] = { l, r, low2, high2 }
	end
	return true
end

---------------------------------------------------------------------------
-- On the globe
---------------------------------------------------------------------------
Marks.Source('next', {
	order = 96,
	every = 1,
	plain = true,
	Shown = function() return ns.Get('globeRoute') end,
	Fill = function(mark)
		local at = ns.Next()
		if not at then return end
		mark({ p = at.p, icon = Marks.Icon('next'), size = RING, under = true, name = at.name, rank = 99, keep = true })
	end,
})

local label
-- How long to the next place by the quickest way: 'about 4 min'; asked again every few seconds, since you walk.
local ASKED = 3
local longAt, longFor, long = -100, nil, ''
local function Long(at)
	if not ns.Way or not at.map then return '' end
	local key = at.map .. ':' .. floor(at.x) .. ':' .. floor(at.y)
	if longFor ~= key or GetTime() - longAt > ASKED then
		longAt, longFor = GetTime(), key
		local way = ns.Way(at)
		long = way and way.secs >= 20 and 'about ' .. ns.Took(way.secs) or ''
	end
	return long
end
local state = {}
local CROWDED = 0.15                  -- so much of its words may lie over something else
-- where its words are tried: under the ring, over it, beside it, at its corners, further off
local SIDES = { { 0, -1 }, { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0.9, 1 }, { -0.9, 1 }, { 0.9, -1 }, { -0.9, -1 }, { 0, -1.7 }, { 0, 1.7 }, { 0, -2.5 }, { 0, 2.5 } }
-- On whichever side of the ring the least lies under words of that half width and height, the first of those (but not away from
-- where they are for nothing): the side, how much does, and their middle.
local function Lay(x, y, out, w, h)
	local best, least, bx, by
	local xm, low, high = G.Edges()
	for _, side in ipairs(SIDES) do
		local cx, cy = x + side[1] * (out + w), y + side[2] * (out + h)
		local under = Marks.Room.Under(cx - w, cx + w, cy - h, cy + h, least)
		if ns.AreaLinesUnder and not (least and under >= least) then under = under + ns.AreaLinesUnder(cx - w, cx + w, cy - h, cy + h) end
		-- (and out of the picture it is cut off)
		under = under + 2 * h * (max(0, cx + w - xm) + max(0, -xm - cx + w)) + 2 * w * (max(0, cy + h - high) + max(0, low - cy + h))
		-- (further off they are not seen to be its words)
		if abs(side[2]) > 1 then under = under + w * h * 0.4 end
		if side == state.side then under = under - 1 end
		if not least or under < least then best, least, bx, by = side, under, cx, cy end
	end
	return best, least, bx, by
end
ns.GlobeOn('paint', function()
	local at = ns.Get('globeRoute') and ns.Next() or nil
	state.at, state.seen, state.box = at, nil, nil
	local words = at and ns.Away(at.map, at.x, at.y) or ''
	local took = at and Long(at) or ''
	if took ~= '' then words = words == '' and took or words .. ', ' .. took end
	-- (the pointers, all in one go)
	drawing = drawing + 1
	for i = #laidOut, 1, -1 do laidOut[i] = nil end
	state.pointing = false
	if at and not (ns.FlatOn and ns.FlatOn()) then state.pointing = Point('next', at.p, 'Next: ' .. at.name, words) end
	for _, giver in ipairs(givers) do ns.Try('the globe', giver.fn, Point) end
	for _, b in pairs(pointers) do
		if b.drawn ~= drawing then b:Hide() end
	end
	local ring
	if at and not state.pointing then
		for _, m in ipairs(Marks.Shown()) do if m.source == 'next' then ring = m end end
	end
	if not ring then
		if label then label:Hide() end
		if state.back then state.back:Hide() end
		return
	end
	local _, _, canvas = G.Frames()
	if not label then
		label = canvas:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		ns.GlobeText(label, 'Fonts\\FRIZQT__.TTF', 13, 'always')
		label:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	end
	if state.words ~= words or state.name ~= at.name then
		state.words, state.name = words, at.name
		state.full = words ~= '' and (at.name .. '\n|cffffffff' .. words .. '|r') or at.name
		label:SetText(at.name)
		state.nameWide, state.nameHigh = ns.TextWide(label, at.name), ns.TextHigh(label)
		label:SetText(state.full)
		state.fullWide, state.fullHigh, state.short = ns.TextWide(label, state.full), ns.TextHigh(label), false
	end
	local out, x, y = (ring.shown or RING) / 2 + 2, ring.sx, ring.sy
	-- (where there is no room for all of it, the name alone: what is written over other marks nobody reads)
	local w, h = state.fullWide / 2, state.fullHigh / 2
	local best, least, bx, by = Lay(x, y, out, w, h)
	local short = state.full ~= at.name and least > w * h * 4 * CROWDED
	if short then
		w, h = state.nameWide / 2, state.nameHigh / 2
		best, least, bx, by = Lay(x, y, out, w, h)
	end
	if short ~= state.short then
		state.short = short
		label:SetText(short and at.name or state.full)
	end
	state.wide, state.high = w * 2, h * 2
	state.side = best
	label:SetJustifyH(best[1] > 0 and 'LEFT' or best[1] < 0 and 'RIGHT' or 'CENTER')
	label:ClearAllPoints()
	label:SetPoint('CENTER', canvas, 'CENTER', bx, by)
	label:Show()
	if ns.Get('globeNameEdge') == 'plate' then
		state.back = state.back or ns.NameBack()
		state.back:Lie(bx, by, state.wide + 12, state.high + 8, 1)
	elseif state.back then
		state.back:Hide()
	end
	Marks.Room.Take(bx - w, bx + w, by - h, by + h)
	Marks.Room.Take(x - out, x + out, y - out, y + out)
	state.seen, state.box = { x, y }, { bx - w, bx + w, by - h, by + h }
end)
-- (measured again at another size)
ns.OnSetting(function(key) if key == 'globeTextSize' then state.words = nil end end)

-- For the checks outside the game. box: the room its words take (left, right, bottom, top).
function ns.NextState()
	return { at = state.at, seen = state.seen, box = state.box, pointing = state.pointing, label = label and label:IsShown() and label:GetText() or nil,
		pointer = pointers.next and pointers.next:IsShown() and pointers.next or nil, pointers = pointers }
end
