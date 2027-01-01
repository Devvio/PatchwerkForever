-- Globe (Thread): the map on a day's page in the book (Diary.lua): the way you went in red ink over the game's own map in
-- sepia, where you began and where you stopped, and a mark where you reached a level, handed in a quest or died, each
-- named when it is pointed at. Of a day on two continents, the one you went farther on.
--
-- And the seven columns of a week: how long you played on each day, named over it, with the day under it; pressed, its page.
--
-- Made with the first day that has a way; drawn with its page only.
local ADDON, ns = ...
if not ns.Book then return end
local B, Marks = ns.Book, ns.Marks
local min, max = math.min, math.max
local RED = { 0.62, 0.08, 0.05 }
local WIDE = 2.4                      -- the line's width
local MOST, MANY = 150, 320           -- pieces of it at most, and of seven days in one; every second point is passed over while there are more
local AT_LEAST = 700                  -- yards across
local MARK = 15
local MARKS = 24                      -- marks at most
local KINDS = { quest = 'done', level = 'star', death = 'dead' }
local f, bars

local function Build()
	f = CreateFrame('Button', nil, B.pages.right.scroll.child)
	B.MapPaper(f)
	f.tiles, f.lines, f.marks = { {}, {}, {} }, {}, {}
	f.caption = f:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	f.strip = f:CreateTexture(nil, 'ARTWORK', nil, 6)
	f.strip:SetTexture(B.PLAIN)
	f.strip:SetVertexColor(0.86, 0.72, 0.48, 0.85)
	f.caption:SetPoint('TOPLEFT', f, 'TOPLEFT', 7, -5)
	f.strip:SetPoint('TOPLEFT', f, 'TOPLEFT', 0, 0)
	B.Presses(f, function() if f.go then f.go() end end)
	f:SetScript('OnEnter', function(self) ns.Tip(self, 'ANCHOR_RIGHT', { name = 'The Way You Went', does = { 'close the book and show it on the globe' } }) end)
	f:SetScript('OnLeave', ns.TipOff)
end
local function Mark(i)
	local m = f.marks[i]
	if m then return m end
	m = CreateFrame('Button', nil, f)
	m.icon = m:CreateTexture(nil, 'OVERLAY')
	m.icon:SetAllPoints(m)
	m:SetScript('OnEnter', function(self) ns.Tip(self, 'ANCHOR_RIGHT', { name = self.says }) end)
	m:SetScript('OnLeave', ns.TipOff)
	B.Presses(m, function() if f.go then f.go() end end)
	f.marks[i] = m
	return m
end

-- The day's map, so wide, with what a press of it does; nil where it has no way. Named(one): what one of its tale is called.
function B.DayMap(day, width, high, go, Named)
	-- (the continent most of the way is on)
	local on, map = {}, nil
	for _, p in ipairs(day.way) do
		on[p[1]] = (on[p[1]] or 0) + 1
		if not map or on[p[1]] > on[map] then map = p[1] end
	end
	if not map or on[map] < 2 then
		if f then f:Hide() end
		return nil
	end
	if not f then Build() end
	f.go = go
	f:SetSize(width, high)
	local X0, Y0, X1, Y1 = math.huge, math.huge, -math.huge, -math.huge
	for _, p in ipairs(day.way) do
		if p[1] == map then X0, Y0, X1, Y1 = min(X0, -p[3]), min(Y0, -p[2]), max(X1, -p[3]), max(Y1, -p[2]) end
	end
	local cx, cy, bw, bh = (X0 + X1) / 2, (Y0 + Y1) / 2, max(AT_LEAST, (X1 - X0) * 1.2), max(AT_LEAST * high / width, (Y1 - Y0) * 1.3)
	if bw / bh < width / high then bw = bh * width / high else bh = bw * high / width end
	f.box = { X0 = cx - bw / 2, Y0 = cy - bh / 2, bw = bw, bh = bh }
	local function At(wx, wy) return (-wy - f.box.X0) / bw * width, -(-wx - f.box.Y0) / bh * high end
	f.caption:SetText((B.InkGround(f, f.tiles, map, f.box)) or '')
	B.Font(f.caption, 'GameFontNormalSmall', 'GameFontNormalSmall', 1.1)
	B.Ink(f.caption, B.INK)
	f.strip:SetSize(ns.TextWide(f.caption) + 16, B.Room(13) + 8)
	-- the way
	local way, every = day.way, 1
	while #way / every > (day.many and MANY or MOST) do every = every * 2 end
	local n, last = 0, nil
	local first, final
	for i, p in ipairs(way) do
		if p[1] ~= map then
			last = nil
		elseif p[4] or not last or i % every == 0 or i == #way or way[i + 1][4] then
			first, final = first or p, p
			if last and not p[4] then
				n = n + 1
				local line = f.lines[n]
				if not line then
					line = f:CreateLine(nil, 'ARTWORK', nil, 2)
					line:SetThickness(WIDE)
					line:SetColorTexture(RED[1], RED[2], RED[3], 0.9)
					f.lines[n] = line
				end
				line:SetStartPoint('TOPLEFT', f, At(last[2], last[3]))
				line:SetEndPoint('TOPLEFT', f, At(p[2], p[3]))
				line:Show()
			end
			last = p
		end
	end
	for i = n + 1, #f.lines do f.lines[i]:Hide() end
	-- where it began and ended, and what happened on it (one over another of its kind is not drawn)
	local m, size, put = 0, max(MARK, B.Room(13)), {}
	local function Put(icon, says, wx, wy, once)
		local x, y = At(wx, wy)
		for _, one in ipairs(put) do
			if (one[1] - x) ^ 2 + (one[2] - y) ^ 2 < size * size * 0.8 then
				if one.icon == icon and not once then one.m.says = one.m.says .. '\n' .. says end
				return
			end
		end
		if m >= MARKS then return end
		m = m + 1
		local b = Mark(m)
		b.says = says
		b:SetSize(size, size)
		b:ClearAllPoints()
		b:SetPoint('CENTER', f, 'TOPLEFT', min(width - size / 2, max(size / 2, x)), max(size / 2 - high, min(-size / 2, y)))
		b.icon:SetTexture('Interface\\AddOns\\' .. ADDON .. '\\Media\\mark_' .. icon)
		local ink = icon == 'dot' and RED or { 1, 1, 1 }          -- (a soft dot, inked)
		b.icon:SetVertexColor(ink[1], ink[2], ink[3], 1)
		b:Show()
		put[#put + 1] = { x, y, icon = icon, m = b }
	end
	if not day.many then Put('flag', 'Where you stopped', final[2], final[3], true) end
	for _, kind in ipairs({ 'level', 'death', 'quest' }) do
		for _, one in ipairs(type(day.tale) == 'table' and day.tale or {}) do
			if one[2] == kind and one[4] == map then Put(KINDS[kind], Named(one), one[5], one[6]) end
		end
	end
	if not day.many then Put('dot', 'Where you began', first[2], first[3], true) end
	for i = m + 1, #f.marks do f.marks[i]:Hide() end
	f.counts = { lines = n, marks = m }
	B.dayMap = f                          -- (for the checks outside the game)
	return f
end

-- Columns on one line: list of { value, over = words over it, under = under it, name, says = of its tip, click }.
local THICK = 24                      -- a column at most
function B.DayBars(list, width, high)
	if not bars then
		bars = CreateFrame('Frame', nil, B.pages.right.scroll.child)
		bars.line = bars:CreateTexture(nil, 'ARTWORK')
		bars.line:SetTexture(B.PLAIN)
		bars.line:SetVertexColor(B.INK[1], B.INK[2], B.INK[3], 0.45)
		bars.line:SetHeight(1)
		bars.all = {}
		for i = 1, 7 do
			local c = CreateFrame('Button', nil, bars)
			c.bar = c:CreateTexture(nil, 'ARTWORK')
			c.bar:SetTexture(B.PLAIN)
			c.bar:SetVertexColor(RED[1], RED[2], RED[3], 0.85)
			c.over = c:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
			c.over:SetPoint('BOTTOM', c.bar, 'TOP', 0, 3)
			c.under = c:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
			c.under:SetPoint('BOTTOM', c, 'BOTTOM', 0, 1)
			c.lit = c:CreateTexture(nil, 'HIGHLIGHT')
			c.lit:SetAllPoints(c)
			c.lit:SetColorTexture(B.INK[1], B.INK[2], B.INK[3], 0.08)
			B.Presses(c, function(self) if self.one.click then self.one.click() end end)
			c:SetScript('OnEnter', function(self) ns.Tip(self, 'ANCHOR_TOP', { name = self.one.name, lines = { self.one.says }, does = self.one.click and { 'turn to its page' } or nil }) end)
			c:SetScript('OnLeave', ns.TipOff)
			bars.all[i] = c
		end
	end
	local most, foot = 1, B.Room(18)
	for _, one in ipairs(list) do most = max(most, one.value) end
	local room, wide = high - foot - B.Room(18), width / 7
	bars:SetSize(width, high)
	bars.line:SetPoint('BOTTOMLEFT', bars, 'BOTTOMLEFT', 0, foot)
	bars.line:SetPoint('BOTTOMRIGHT', bars, 'BOTTOMRIGHT', 0, foot)
	for i, c in ipairs(bars.all) do
		local one = list[i]
		c.one = one
		c:SetPoint('BOTTOMLEFT', bars, 'BOTTOMLEFT', (i - 1) * wide, 0)
		c:SetSize(wide, high)
		c:EnableMouse(one.value > 0 or one.click ~= nil)
		c.bar:SetPoint('BOTTOM', c, 'BOTTOM', 0, foot)
		c.bar:SetSize(min(THICK, wide - 8), max(1, room * one.value / most))
		c.bar:SetShown(one.value > 0)
		for _, fs in ipairs({ c.over, c.under }) do B.Font(fs, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1) end
		B.Ink(c.over, B.INK)
		B.Ink(c.under, B.INK_SOFT)
		c.over:SetText(one.over)
		c.over:SetShown(one.value > 0)
		c.under:SetText(one.under)
	end
	return bars
end
-- Away with both, but what is used.
function B.DayMapOff(used)
	if f and not (used and used[f]) then f:Hide() end
	if bars and not (used and used[bars]) then bars:Hide() end
end
function B.BarsState() return bars end
