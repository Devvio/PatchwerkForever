-- Globe (Thread): where you go next, said once.
--
--   ns.Next()       the one place you are going to now, or nil:
--                   { kind =, name =, map =, x =, y =, p =, quest =, travel = }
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

local function Made(kind, name, map, x, y, more)
	local p = Number(x) and Number(y) and Marks.Where(map, x, y)
	if not p then return nil end
	local out = more or {}
	out.kind, out.name, out.map, out.x, out.y, out.p = kind, name, map, x, y, p
	return out
end

local function Quest(id, more)
	if not (type(id) == 'number' and Guides and Guides.QuestPlace) then return nil end
	local map, x, y = Guides.QuestPlace(id)
	more = more or {}
	more.quest = id
	return map and Made('quest', QuestName(id), map, x, y, more) or nil
end

local function Step(source)
	local info = Guides and Guides.Read and Guides:Read(0, source)
	if type(info) ~= 'table' or not info.map then return nil end
	local name = info.reader or 'Guide'
	for _, line in ipairs(type(info.lines) == 'table' and info.lines or {}) do
		if type(line) == 'table' and not line.done and type(line.text) == 'string' and line.text ~= '' then
			name = line.text:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')
			break
		end
	end
	return Made('guide', name, info.map, info.x, info.y)
end

local function Stops() return type(MyRoute) == 'table' and MyRoute.Entries and MyRoute:Entries() or {} end

local function Followed()
	local info = type(Following) == 'table' and Following.Get and Following:Get()
	if type(info) ~= 'table' or info.kind == 'none' then return nil end
	local more = { travel = type(info.travel) == 'string' and info.travel or nil }
	-- (where the planner says itself where it goes, that is the place: its key ends with it)
	local map, x, y = tostring(info.key or ''):match('@(%-?%d+):(%-?%d+):(%-?%d+)$')
	map, x, y = tonumber(map), tonumber(x), tonumber(y)
	if type(info.quest) == 'number' then
		return map and Made('quest', QuestName(info.quest), map, x, y, { travel = more.travel, quest = info.quest }) or Quest(info.quest, more)
	elseif info.kind == 'guide' then
		local step = Step(info.source)
		if step then step.travel = more.travel end
		return step
	elseif map then
		local name = info.kind == 'pin' and 'Map Pin' or info.kind == 'gather' and 'Gathering' or 'Your Next Stop'
		for _, e in ipairs(Stops()) do
			if e.map == map and Number(e.x) and abs(e.x - x) < 3 and abs(e.y - y) < 3 then name = e.name or e.label or name break end
		end
		return Made(info.kind, name, map, x, y, more)
	end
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
			if map then return Made('pin', 'Map Pin', map, x, y) end
		end
		local choice = type(Choice) == 'table' and Choice.Get and Choice:Get()
		if type(choice) == 'table' and choice.kind == 'quest' then at = Quest(choice.id) end
		if at then return at end
		local first = Stops()[1]
		if first then at = Made('stop', first.name or first.label or 'Your Next Stop', first.map, first.x, first.y) end
		return at or Step() or Quest(ns.QuestPicked and ns.QuestPicked())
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
function ns.Away(map, x, y)
	local c, _, wx, wy = G.MyPlace()
	if not c or c ~= G.continents[map] then return '', nil end
	local yards = sqrt((x - wx) ^ 2 + (y - wy) ^ 2)
	if yards < 20 then return 'you are there', yards end
	local n = yards < 1000 and floor(yards / 10 + 0.5) * 10 or floor(yards / 100 + 0.5) * 100
	local s = tostring(n):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')
	return s .. ' yards', yards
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
ns.InView = InView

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
	b.text:SetText(words and words ~= '' and (name .. '\n' .. words) or name)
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
	return true, x, y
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
local SIDES = { { 'under', 0, -1 }, { 'over', 0, 1 }, { 'right', 1, 0 }, { 'left', -1, 0 },
	{ 'right over', 0.9, 1 }, { 'left over', -0.9, 1 }, { 'right under', 0.9, -1 }, { 'left under', -0.9, -1 }, { 'far under', 0, -1.7 }, { 'far over', 0, 1.7 } }
ns.GlobeOn('paint', function()
	local at = ns.Get('globeRoute') and ns.Next() or nil
	state.at, state.seen, state.box, state.round = at, nil, nil, nil
	local words = at and ns.Away(at.map, at.x, at.y) or ''
	state.pointing = ns.WayPointer('next', at and at.p, at and ('Next: ' .. at.name), words) and true or false
	local ring
	if at and not state.pointing then
		for _, m in ipairs(Marks.Placed()) do if m.source == 'next' then ring = m end end
	end
	if not ring then
		if label then label:Hide() end
		return
	end
	if not label then
		local _, _, canvas = G.Frames()
		label = canvas:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		ns.GlobeText(label, 'Fonts\\FRIZQT__.TTF', 13, 'always')
		label:SetJustifyH('CENTER')
		label:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	end
	label:SetText(words ~= '' and (at.name .. '\n|cffffffff' .. words .. '|r') or at.name)
	-- (under the ring, or on whichever side of it the fewest marks lie: the nearest sides first)
	local wide, high = ns.TextWide(label, label:GetText()), ns.TextHigh(label)
	local out, x, y = (ring.shown or RING) / 2 + 2, ring.sx, ring.sy
	local best, least
	for _, side in ipairs(SIDES) do
		local l = x + side[2] * (out + wide / 2) - wide / 2
		local b = y + side[3] * (out + high / 2) - high / 2
		local under = side[1] == state.side and -0.5 or 0          -- (it stays where it is while there is nothing to choose)
		for _, m in ipairs(Marks.Placed()) do
			local half = (m.shown or 16) / 2
			if not m.under and m.sx + half > l and m.sx - half < l + wide and m.sy + half > b and m.sy - half < b + high then under = under + 1 end
		end
		if not least or under < least then best, least, state.box = side, under, { l, l + wide, b, b + high } end
	end
	state.side = best[1]
	label:SetJustifyH(best[2] > 0 and 'LEFT' or best[2] < 0 and 'RIGHT' or 'CENTER')
	label:ClearAllPoints()
	local _, _, canvas = G.Frames()
	label:SetPoint('CENTER', canvas, 'CENTER', x + best[2] * (out + wide / 2), y + best[3] * (out + high / 2))
	label:Show()
	state.seen, state.round = { x, y }, { x - out, x + out, y - out, y + out }
end)

-- For Names.lua: the room its words take, and its ring: each left, right, bottom, top (points from the
-- globe's middle); nil with neither in view.
function ns.NextBox() return state.box, state.round end

-- For the checks outside the game.
function ns.NextState()
	return { at = state.at, seen = state.seen, pointing = state.pointing, label = label and label:IsShown() and label:GetText() or nil,
		pointer = pointers.next and pointers.next:IsShown() and pointers.next or nil }
end
