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
-- ns.WayPointer and ns.Away are for any other place that should be pointed to or told as far away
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
	local name = info.kind == 'pin' and 'Map Pin' or info.kind == 'gather' and 'Gathering' or 'Your Next Stop'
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
		local at = Followed()
		if at then return at end
		if ns.TrackedPin then
			local map, x, y = ns.TrackedPin()
			if map then return Made('Map Pin', map, x, y) end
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
for _, event in ipairs({ 'QUEST_LOG_UPDATE', 'SUPER_TRACKING_CHANGED', 'USER_WAYPOINT_UPDATED' }) do Marks.On(event, Stale) end

---------------------------------------------------------------------------
-- How far away
---------------------------------------------------------------------------
-- The way from you to a place in a straight line, in words, and in yards; '' and nil from another continent.
local said = {}                       -- the last distance put in words
function ns.Away(map, x, y)
	local c, _, wx, wy = G.MyPlace()
	if not c or c ~= G.continents[map] then return '', nil end
	local yards = sqrt((x - wx) ^ 2 + (y - wy) ^ 2)
	if yards < 20 then return 'you are there', yards end
	local n = yards < 1000 and floor(yards / 10 + 0.5) * 10 or floor(yards / 100 + 0.5) * 100
	if n ~= said.n then said.n, said.words = n, ns.Grouped(n) .. ' yards' end
	return said.words, yards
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
	b:SetScript('OnClick', function(self) if self.p then G.GlideTo(self.p, max(G.look.r, TURN_TO)) end end)
	b:SetScript('OnEnter', function(self)
		local tip = rawget(_G, 'GameTooltip')
		if type(tip) ~= 'table' then return end
		tip:SetOwner(self, 'ANCHOR_CURSOR')
		tip:SetText(self.name or '', 1, 0.82, 0)
		tip:AddLine('Click to turn the globe there.', 0.4, 0.76, 1, true)
		tip:Show()
	end)
	b:SetScript('OnLeave', function() local tip = rawget(_G, 'GameTooltip') if type(tip) == 'table' then tip:Hide() end end)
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

-- The pointer `id` set toward a place (put away where it is in view, or with no place). colour: { r, g, b }.
function ns.WayPointer(id, p, name, words, colour)
	local flat = ns.FlatOn and ns.FlatOn()
	if not p or flat or InView(p) then
		if pointers[id] then pointers[id]:Hide() end
		return false
	end
	local b = Pointer(id)
	local s = G.Basis()
	if not s then b:Hide() return false end
	local dx, dy = p[1] * s[4] + p[2] * s[5] + p[3] * s[6], p[1] * s[7] + p[2] * s[8] + p[3] * s[9]
	local d = sqrt(dx * dx + dy * dy)
	if d < 1e-6 then dx, d = 1, 1 end
	dx, dy = dx / d, dy / d
	-- (on the globe's edge while the whole of it is in view, else on the picture's)
	local xm, low, high = G.Edges()
	local reach = max(20, G.look.r * G.EYE / sqrt(G.EYE * G.EYE - 1) - 22)
	if dx ~= 0 then reach = min(reach, (xm - INSET) / abs(dx)) end
	if dy > 0 then reach = min(reach, (high - INSET) / dy) elseif dy < 0 then reach = min(reach, (low + INSET) / dy) end
	local x, y = dx * reach, dy * reach
	local _, _, canvas = G.Frames()
	b.p, b.name = p, name
	b:ClearAllPoints()
	b:SetPoint('CENTER', canvas, 'CENTER', x, y)
	b.tex:SetRotation(atan2(dy, dx) - math.pi / 2)
	colour = colour or GOLD
	b.tex:SetVertexColor(1, 1, 1)
	if colour ~= GOLD then
		if b.tex.SetDesaturated then b.tex:SetDesaturated(true) end
		b.tex:SetVertexColor(colour[1], colour[2], colour[3])
	end
	if b.said ~= words or b.of ~= name then
		b.said, b.of = words, name
		b.text:SetText(words and words ~= '' and (name .. '\n' .. words) or name)
	end
	b.text:SetTextColor(colour[1], colour[2], colour[3])
	b.text:ClearAllPoints()
	-- (its words on the side toward the picture's middle)
	if abs(dx) > 0.7 then
		b.text:SetPoint(dx > 0 and 'RIGHT' or 'LEFT', b, dx > 0 and 'LEFT' or 'RIGHT', dx > 0 and -4 or 4, 0)
		b.text:SetJustifyH(dx > 0 and 'RIGHT' or 'LEFT')
	else
		b.text:SetPoint(dy > 0 and 'TOP' or 'BOTTOM', b, dy > 0 and 'BOTTOM' or 'TOP', 0, dy > 0 and -2 or 2)
		b.text:SetJustifyH('CENTER')
	end
	b:Show()
	-- (the names keep off it and its words)
	local wide, high = ns.TextWide(b.text) + 6, ns.TextHigh(b.text)
	Marks.Room.Take(x - 15, x + 15, y - 15, y + 15)
	if abs(dx) > 0.7 then
		Marks.Room.Take(dx > 0 and x - 15 - wide or x + 15, dx > 0 and x - 15 or x + 15 + wide, y - high / 2, y + high / 2)
	else
		Marks.Room.Take(x - wide / 2, x + wide / 2, dy > 0 and y - 15 - high or y + 15, dy > 0 and y - 15 or y + 15 + high)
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
local state = {}
-- where its words are tried: under the ring, over it, beside it, at its corners, further off
local SIDES = { { 0, -1 }, { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0.9, 1 }, { -0.9, 1 }, { 0.9, -1 }, { -0.9, -1 }, { 0, -1.7 }, { 0, 1.7 } }
ns.GlobeOn('paint', function()
	local at = ns.Get('globeRoute') and ns.Next() or nil
	state.at, state.seen, state.box = at, nil, nil
	local words = at and ns.Away(at.map, at.x, at.y) or ''
	state.pointing = ns.WayPointer('next', at and at.p, at and ('Next: ' .. at.name), words)
	local ring
	if at and not state.pointing then
		for _, m in ipairs(Marks.Shown()) do if m.source == 'next' then ring = m end end
	end
	if not ring then
		if label then label:Hide() end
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
		label:SetText(words ~= '' and (at.name .. '\n|cffffffff' .. words .. '|r') or at.name)
		state.wide, state.high = ns.TextWide(label, label:GetText()), ns.TextHigh(label)
	end
	-- (on whichever side the least lies under them, the first of those: but not away from where they are for nothing)
	local w, h = state.wide / 2, state.high / 2
	local out, x, y = (ring.shown or RING) / 2 + 2, ring.sx, ring.sy
	local best, least, bx, by
	for _, side in ipairs(SIDES) do
		local cx, cy = x + side[1] * (out + w), y + side[2] * (out + h)
		local under = Marks.Room.Under(cx - w, cx + w, cy - h, cy + h, least)
		if side == state.side then under = under - 1 end
		if not least or under < least then best, least, bx, by = side, under, cx, cy end
	end
	state.side = best
	label:SetJustifyH(best[1] > 0 and 'LEFT' or best[1] < 0 and 'RIGHT' or 'CENTER')
	label:ClearAllPoints()
	label:SetPoint('CENTER', canvas, 'CENTER', bx, by)
	label:Show()
	Marks.Room.Take(bx - w, bx + w, by - h, by + h)
	Marks.Room.Take(x - out, x + out, y - out, y + out)
	state.seen, state.box = { x, y }, { bx - w, bx + w, by - h, by + h }
end)
-- (measured again at another size)
ns.OnSetting(function(key) if key == 'globeTextSize' then state.words = nil end end)

-- For the checks outside the game. box: the room its words take (left, right, bottom, top).
function ns.NextState()
	return { at = state.at, seen = state.seen, box = state.box, pointing = state.pointing, label = label and label:IsShown() and label:GetText() or nil,
		pointer = pointers.next and pointers.next:IsShown() and pointers.next or nil }
end
