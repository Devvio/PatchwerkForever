-- Globe (Thread): the floors of a dungeon or a building, one at a time.
--
-- A model's pictures come with their height, in more steps than anyone would call floors (Gnomeregan has 21): those
-- that hardly lie over each other are one floor here. A column of small buttons under the Globe button has them, the
-- highest at the top as they lie, with All over them. The floor picked is drawn in full over the others, which are
-- faint under it: the way on is still seen where it leaves the floor.
--
-- By mouse a press on one, or the wheel with Ctrl; by keys Ctrl with the arrows up and down; by gamepad the D-pad up,
-- from one to the next.
local ADDON, ns = ...
if not (ns.linked and ns.InsideFloor) then return end
local G = ns.G

local min, max, floor = math.min, math.max, math.floor
local PER = 7                         -- numbers a picture in a model's list (Rooms.lua)
local MOST = 8                        -- floors a model is made into at most
local OVER = { 0.3, 0.45, 0.6, 0.8, 2 }      -- the share of a step that lies over the floor under it, for it to be a floor of its own
local WIDE, HIGH, GAP = 34, 22, 3     -- points: a button and what is between two

-- The floor of each of a model's pictures (from 1, the lowest), and how many there are.
local function Steps(m, share)
	local out, now, list, from = {}, 1, {}, 0
	local step
	local function Area(a, b)
		local sum = 0
		for i = a, b do sum = sum + m[list[i] * PER + 4] * m[list[i] * PER + 5] end
		return sum
	end
	for i = 0, m.n - 1 do list[#list + 1] = i end
	table.sort(list, function(a, b)
		local fa, fb = m[a * PER + 6], m[b * PER + 6]
		if fa ~= fb then return fa < fb end
		return a < b
	end)
	local first = 1                   -- (the floor being made: pictures first to last of the list; the next step after them)
	local at = 1
	while at <= #list do
		step = m[list[at] * PER + 6]
		local to = at
		while list[to + 1] and m[list[to + 1] * PER + 6] == step do to = to + 1 end
		if at > first then
			local over = 0
			for i = at, to do
				local a = list[i] * PER
				for j = first, at - 1 do
					local b = list[j] * PER
					local w = min(m[a + 2] + m[a + 4], m[b + 2] + m[b + 4]) - max(m[a + 2], m[b + 2])
					local h = min(m[a + 3] + m[a + 5], m[b + 3] + m[b + 5]) - max(m[a + 3], m[b + 3])
					if w > 0 and h > 0 then over = over + w * h end
				end
			end
			if over > share * min(Area(at, to), Area(first, at - 1)) then now, first = now + 1, at end
		end
		for i = at, to do out[list[i]] = now end
		at = to + 1
	end
	return out, now
end
function ns.FloorsOf(m)
	if not m.steps then
		for _, share in ipairs(OVER) do
			m.steps, m.stories = Steps(m, share)
			if m.stories <= MOST then break end
		end
	end
	return m.steps, m.stories
end

---------------------------------------------------------------------------
-- The column
---------------------------------------------------------------------------
local column
local function Words(n) return n and tostring(n) or 'All' end

local function Button(i)
	local b = column.list[i]
	if b then return b end
	local _, view = G.Frames()
	b = CreateFrame('Button', nil, column, 'UIPanelButtonTemplate')
	b:SetSize(WIDE, HIGH)
	b:SetFrameLevel(view:GetFrameLevel() + 6)
	b:SetScript('OnClick', function() ns.Try('the globe', ns.InsideFloorTo, b.floor) end)
	b:SetScript('OnEnter', function(self)
		local many = column.many
		ns.Tip(self, 'ANCHOR_RIGHT', self.floor
			and { name = 'Floor ' .. self.floor .. ' of ' .. many, does = 'show this floor over the others',
				lines = { column.you == self.floor and 'You are on this floor.' or self.floor == 1 and 'The lowest.' or self.floor == many and 'The highest.' or 'Counted from the lowest.' } }
			or { name = 'All Floors', does = 'show them all, the higher over the lower' })
	end)
	b:SetScript('OnLeave', ns.TipOff)
	b.you = b:CreateTexture(nil, 'OVERLAY')
	b.you:SetTexture(ns.Marks.Icon('you'))
	b.you:SetSize(20, 20)
	b.you:SetPoint('CENTER', b, 'TOPRIGHT', -3, -3)
	ns.GlobeFit(b, 'tab')
	column.list[i] = b
	return b
end

-- Painted with the map (Inside.lua): its buttons from x, y of the picture's corner down.
function ns.FloorsPaint(many, picked)
	if many < 2 then return ns.FloorsHide() end
	if not column then
		local _, view = G.Frames()
		column = CreateFrame('Frame', nil, view)
		column.list = {}
		ns.GlobeKeepClear(column)
	end
	local scale = ns.TextScale()
	-- (the one you are on, where that is certain: FloorNow.lua)
	local you, sure = nil, nil
	if ns.FloorNow then you, sure = ns.FloorNow(ns.FlatNow()) end
	if not sure then you = nil end
	if column:IsShown() and column.many == many and column.picked == picked and column.scale == scale and column.you == you then return end
	column.many, column.picked, column.scale, column.you = many, picked, scale, you
	for i = 1, many + 1 do
		local b = Button(i)
		b.floor = i > 1 and many + 2 - i or nil
		b:SetText(Words(b.floor))
		ns.ButtonFit(b)
		ns.RowLit(b, b.floor == picked and 'lit' or nil)
		b:SetAlpha(b.floor == picked and 1 or 0.82)
		b.you:SetShown(you ~= nil and b.floor == you)
		b:Show()
	end
	for i = many + 2, #column.list do column.list[i]:Hide() end
	column:Show()
end
function ns.FloorsHide() if column then column:Hide() end end

-- Laid under the row of buttons (Flat.lua): x, y from the picture's top left corner. Where the picture is too low for
-- one column there are two.
function ns.FloorsPlace(x, y)
	if not (column and column:IsShown()) then return end
	local _, view = G.Frames()
	local n = column.many + 1
	local rows = max(2, min(n, floor((view:GetHeight() - y - 30) / (HIGH + GAP))))
	if column.x == x and column.y == y and column.rows == rows and column.n == n then return end
	column.x, column.y, column.rows, column.n = x, y, rows, n
	column:ClearAllPoints()
	column:SetPoint('TOPLEFT', view, 'TOPLEFT', x, -y)
	column:SetSize(math.ceil(n / rows) * (WIDE + GAP) - GAP, rows * (HIGH + GAP) - GAP)
	for i = 1, n do
		local b = column.list[i]
		b:ClearAllPoints()
		b:SetPoint('TOPLEFT', column, 'TOPLEFT', floor((i - 1) / rows) * (WIDE + GAP), -((i - 1) % rows) * (HIGH + GAP))
	end
end
-- How much of the picture's left side it takes (points).
function ns.FloorsWide() return column and column:IsShown() and column:GetWidth() + 6 or 0 end

-- Whether the map that is up has floors to go through.
function ns.FloorsHere()
	local d = ns.FlatNow and ns.FlatNow()
	return d and d.inside and (d.floors or 1) > 1 or false
end

ns.GlobeOn('key', function(what)
	if what ~= 'floorup' and what ~= 'floordown' then return false end
	if not ns.FlatOn() and ns.NextZone then
		-- (on the globe the same keys go to the zone to the north and to the south: Beyond.lua)
		ns.NextZone(what)
	elseif ns.InsideFloor(what == 'floorup' and 1 or -1) then
		ns.AloudSay(column.picked and 'Floor ' .. column.picked .. ' of ' .. column.many .. '.' or 'All floors.')
	else
		ns.Say('This map has one floor.')
	end
	return true
end)

-- For the checks outside the game.
function ns.FloorsState()
	if not (column and column:IsShown()) then return nil end
	return { many = column.many, picked = column.picked, list = column.list, frame = column }
end
