-- Globe (Thread): the chapters of the book beside your quests: tabs at its head, a list on the left page, what is picked of it
-- on the right.
--
--     [ Quests ] [ Your Days ]
--     Your Days                        |   Yesterday
--     Today            3 quests        |   In The Barrens and Durotar
--     Yesterday       12 quests        |   ...
--
-- A chapter is a table (B.AddChapter):
--     key, tab, title, order           its name in the code, on its tab and over its list; where its tab stands
--     Rows()                           its list: { { key =, text =, right =, note = words under it in your ink }, ... } or { head = true, text = }; apart: some space over it. Its second value,
--                                      the words at the head's right
--     Page(key, P, within)             writes the page of the one picked, with P's functions below; not called with none picked.
--                                      within: what was turned to from that page (B.Turn), nil on the page itself
--     There()                          false: its tab is not there now
--     empty                            what the list says with nothing in it (words, or a function of none)
--     First()                          the one picked as it is opened (without it the first)
-- Its frames are made once and shared by all of them. Nothing of it runs while the book is shut.
local ADDON, ns = ...
if not ns.Book then return end
local B = ns.Book
local G = ns.G
local Ask, Font, Ink, Room, Showing = B.Ask, B.Font, B.Ink, B.Room, B.Showing
local ART, PLAIN, INK, INK_SOFT, INK_GREEN, INK_RED, RUBRIC = B.ART, B.PLAIN, B.INK, B.INK_SOFT, B.INK_GREEN, B.INK_RED, B.RUBRIC
local min, max, floor = math.min, math.max, math.floor
local ROW, HEAD, GAP = 22, 24, 8      -- a line of a list, a heading, and the space over one
local TAB, TAB_GAP = 22, 4            -- a tab's height at least, and between two
local BUTTON_H = 24
local INKS = { ink = INK, soft = INK_SOFT, green = INK_GREEN, red = INK_RED, rubric = RUBRIC }

local all = { { key = 'quests', tab = 'Quests', order = 1 } }
local picks = {}                      -- { [chapter's key] = the row picked }
local subs = {}                       -- the pages turned to from that one: { { within, from = the title it was turned to from }, ... }
local L, R                            -- its two pages, as frames; built with the first chapter opened
B.pages = {}

-- What is being written is done, wherever it is.
function B.NotesEnd()
	if B.note then B.note.End() end
	if B.notes then B.notes.End() end
end
function B.AddChapter(c)
	all[#all + 1] = c
	table.sort(all, function(a, b) return a.order < b.order end)
end

---------------------------------------------------------------------------
-- The tabs: small leaves that stand out of the book's head
---------------------------------------------------------------------------
B.tabs, B.tabsUsed = {}, 0
-- The chapters there are now.
local function Those()
	local out = {}
	for _, c in ipairs(all) do if not c.There or c.There() then out[#out + 1] = c end end
	return out
end
function B.OpenChapter(key, pick)
	local c
	for _, one in ipairs(all) do if one.key == key then c = one end end
	if not c then return false end
	B.NotesEnd()
	subs = {}
	if pick ~= nil then picks[key] = pick end
	local was = B.chapter
	B.chapter = c.key ~= 'quests' and c or nil
	B.asking, B.trail = false, {}
	B.Light(nil)
	ns.TipOff()
	if not B.Open() then
		B.side = pick ~= nil and 'page' or 'list'
		ns.Set('globeQuestLog', true)
		return true
	end
	if was ~= B.chapter then
		B.Leaf()
		B.side = pick ~= nil and 'page' or 'list'
		if pick == nil then B.listed = true end
	elseif pick ~= nil and B.side ~= 'page' then
		B.Side('page')
	end
	B.Refresh()
	return true
end

-- The chapter after the one that is open, or the one before it, round and round; false where there is but one.
function B.NextChapter(by)
	local those, at = Those(), 1
	if #those < 2 then return false end
	for i, c in ipairs(those) do if c.key == (B.chapter and B.chapter.key or 'quests') then at = i end end
	local to = those[(at - 1 + by) % #those + 1]
	B.OpenChapter(to.key)
	return true
end

local function Tab(i)
	local t = B.tabs[i]
	if t then return t end
	t = CreateFrame('Button', nil, B.book)
	t.shade = t:CreateTexture(nil, 'BACKGROUND', nil, 0)
	t.shade:SetTexture(ART .. 'soft')
	t.shade:SetVertexColor(0, 0, 0, 0.5)
	t.shade:SetPoint('TOPLEFT', t, 'TOPLEFT', -4, 3)
	t.shade:SetPoint('BOTTOMRIGHT', t, 'BOTTOMRIGHT', 6, -2)
	t.leaf = t:CreateTexture(nil, 'BORDER')
	t.leaf:SetAllPoints(t)
	t.leaf:SetTexture(ART .. 'page_r')
	local u = 0.06 + (i - 1) % 3 * 0.12
	t.leaf:SetTexCoord(u, u + 0.2, 0.004, 0.05)
	-- (its edges, inked; the foot of the open one is the page's own)
	t.edges = {}
	for n, e in ipairs({ { 'TOPLEFT', 'BOTTOMLEFT' }, { 'TOPRIGHT', 'BOTTOMRIGHT' }, { 'BOTTOMLEFT', 'BOTTOMRIGHT' } }) do
		local edge = t:CreateTexture(nil, 'ARTWORK')
		edge:SetTexture(PLAIN)
		edge:SetVertexColor(0.25, 0.12, 0.04, 0.55)
		edge:SetPoint(e[1], t, e[1], 0, 0)
		edge:SetPoint(e[2], t, e[2], 0, 0)
		if n == 3 then edge:SetHeight(1) else edge:SetWidth(1) end
		t.edges[n] = edge
	end
	t.lit = t:CreateTexture(nil, 'HIGHLIGHT')
	t.lit:SetAllPoints(t)
	t.lit:SetColorTexture(1, 1, 0.9, 0.16)
	t.text = t:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	t.text:SetPoint('CENTER', t, 'CENTER', 0, 0)
	B.Presses(t, function(self) B.OpenChapter(self.key) end)
	t:SetScript('OnEnter', function(self)
		if self.says then ns.Tip(self, 'ANCHOR_BOTTOM', { name = self.text:GetText(), lines = { self.says } }) end
	end)
	t:SetScript('OnLeave', ns.TipOff)
	B.tabs[i] = t
	return t
end
-- Laid along the head of the left page (of the one page), as large as they fit.
function B.LayoutTabs()
	local at = B.laid
	local rim, room = at.rim, B.left:GetWidth()
	local high = max(TAB, Room(18), rim * 0.75 + at.top * 0.25)
	local k, sum, all = 1.1, 0, Those()
	B.tabsUsed = #all
	repeat
		sum = 0
		for i, c in ipairs(all) do
			local t = Tab(i)
			t.key, t.says = c.key, c.says
			Font(t.text, 'GameFontNormalSmall', 'GameFontNormalSmall', k)
			t.text:SetText(c.tab)
			t.wide = ns.TextWide(t.text) + 20
			sum = sum + t.wide + TAB_GAP
		end
		k = k - 0.08
	until k < 0.45 or sum <= room
	local x = at.pageAt + at.outer
	for i in ipairs(all) do
		local t = B.tabs[i]
		t:ClearAllPoints()
		t:SetSize(t.wide, high)
		t:SetPoint('TOPLEFT', B.book, 'TOPLEFT', x, -rim * 0.25)
		x = x + t.wide + TAB_GAP
	end
end
local function DrawTabs()
	local now = B.chapter and B.chapter.key or 'quests'
	for _, t in ipairs(B.tabs) do
		local on = t.key == now
		t.on = on
		local v = on and 1 or 0.84
		t.leaf:SetVertexColor(v, v, v, 1)
		t.edges[3]:SetShown(not on)
		Ink(t.text, on and RUBRIC or INK)
	end
end
function B.PoseTabs(shown)
	for i, t in ipairs(B.tabs) do t:SetShown(shown and B.tabsUsed > 1 and i <= B.tabsUsed) end
end

---------------------------------------------------------------------------
-- Its two pages
---------------------------------------------------------------------------
local function Scrolled(parent, count)
	local s = CreateFrame('ScrollFrame', nil, parent, 'UIPanelScrollFrameTemplate')
	s.child = CreateFrame('Frame', nil, s)
	s.child:SetSize(200, 1)
	s:SetScrollChild(s.child)
	s:SetPoint('TOPLEFT', parent, 'TOPLEFT', 0, 0)
	s:SetPoint('BOTTOMRIGHT', parent, 'BOTTOMRIGHT', 0, 0)
	ns.GlobeFit(s, 'scroll')
	parent.scroll, parent.foot = s, ns.PageFoot(s, count or function() end)
end
local function Build()
	L, R = CreateFrame('Frame', nil, B.book), CreateFrame('Frame', nil, B.book)
	L:SetAllPoints(B.left)
	R:SetAllPoints(B.right)
	L.title = L:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
	L.title:SetPoint('TOPLEFT', L, 'TOPLEFT', 0, 0)
	L.count = L:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	L.count:SetPoint('TOPRIGHT', L, 'TOPRIGHT', -2, -4)
	L.rule = L:CreateTexture(nil, 'ARTWORK')
	L.rule:SetTexture(PLAIN)
	L.rule:SetVertexColor(INK[1], INK[2], INK[3], 0.45)
	L.rule:SetHeight(1)
	L.none = L:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
	L.none:SetJustifyH('LEFT')
	L.none:SetWordWrap(true)
	L.rows = {}
	Scrolled(L, function(foot)
		local n = 0
		for _, r in ipairs(L.rows) do if r:IsShown() and not r.row.head and r.top + r.high > foot + 2 then n = n + 1 end end
		return n > 0 and ('%d more below'):format(n) or nil
	end)
	function L.foot.Cut(top, foot) for _, r in ipairs(L.rows) do r:SetAlpha(B.Whole(r, top, foot) and 1 or 0) end end
	R.title = R:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
	R.title:SetPoint('TOPLEFT', R, 'TOPLEFT', 0, 0)
	R.title:SetJustifyH('LEFT')
	R.title:SetWordWrap(true)
	R.under = R:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	R.under:SetJustifyH('LEFT')
	R.under:SetWordWrap(true)
	R.back = CreateFrame('Button', nil, R)
	R.back.text = R.back:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	R.back.text:SetPoint('LEFT', R.back, 'LEFT', 0, 0)
	R.back:SetPoint('BOTTOMLEFT', R, 'TOPLEFT', 0, 2)
	B.Presses(R.back, function() if not B.TurnBack() then B.Side('list') end end)
	ns.Reach(R.back, 6)
	local read = CreateFrame('Button', nil, R)
	read.text = read:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	read.text:SetPoint('RIGHT', read, 'RIGHT', 0, 0)
	B.Presses(read, function() ns.ReadAloud() end)
	read:SetScript('OnEnter', function(self)
		ns.Tip(self, 'ANCHOR_LEFT', { name = 'Read Aloud', lines = { "The game's voice reads this page to you." }, does = { ns.Reading() and 'stop' or 'read it' } })
	end)
	read:SetScript('OnLeave', ns.TipOff)
	R.read = read
	ns.Reach(read, 4)
	R.rule = R:CreateTexture(nil, 'ARTWORK')
	R.rule:SetTexture(PLAIN)
	R.rule:SetVertexColor(RUBRIC[1], RUBRIC[2], RUBRIC[3], 0.5)
	R.rule:SetHeight(1.2)
	R.texts, R.lines, R.buttons = {}, {}, {}
	Scrolled(R)
	function R.foot.Cut(top, foot)
		for _, fs in ipairs(R.texts) do fs:SetAlpha((not fs.whole and (fs.high or 0) > Room(26) and B.LinesSeen(fs, foot) or B.Whole(fs, top, foot)) and 1 or 0) end
		for _, b in ipairs(R.lines) do b:SetAlpha(B.Whole(b, top, foot) and 1 or 0) end
	end
	B.pages.left, B.pages.right = L, R
end

-- The i-th line of the list.
local function Row(i)
	local r = L.rows[i]
	if r then return r end
	r = CreateFrame('Button', nil, L.scroll.child)
	r.back = r:CreateTexture(nil, 'BACKGROUND')
	r.back:SetAllPoints(r)
	r.back:SetColorTexture(RUBRIC[1], RUBRIC[2], RUBRIC[3], 0.12)
	r.tab = r:CreateTexture(nil, 'ARTWORK')
	r.tab:SetTexture(ART .. 'ribbon')
	r.tab:SetTexCoord(0, 1, 0.45, 1)
	r.tab:SetWidth(7)
	r.tab:SetPoint('TOPLEFT', r, 'TOPLEFT', 0, 0)
	r.tab:SetPoint('BOTTOMLEFT', r, 'BOTTOMLEFT', 0, 0)
	r.lit = r:CreateTexture(nil, 'HIGHLIGHT')
	r.lit:SetAllPoints(r)
	r.lit:SetColorTexture(RUBRIC[1], RUBRIC[2], RUBRIC[3], 0.07)
	r.line = r:CreateTexture(nil, 'ARTWORK')
	r.line:SetTexture(PLAIN)
	r.line:SetVertexColor(RUBRIC[1], RUBRIC[2], RUBRIC[3], 0.5)
	r.line:SetHeight(1)
	r.line:SetPoint('BOTTOMLEFT', r, 'BOTTOMLEFT', 0, 1)
	r.line:SetPoint('BOTTOMRIGHT', r, 'BOTTOMRIGHT', 0, 1)
	r.text = r:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	r.text:SetJustifyH('LEFT')
	r.text:SetWordWrap(true)
	r.right = r:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	r.right:SetJustifyH('RIGHT')
	r.note = r:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	r.note:SetJustifyH('LEFT')
	r.note:SetWordWrap(false)
	r.note:SetPoint('TOPLEFT', r.text, 'BOTTOMLEFT', 0, -2)
	B.Presses(r, function(self)
		if self.row and not self.row.head then B.Pick(self.row.key) end
	end)
	L.rows[i] = r
	return r
end

-- One of the chapter's list picked: the page turns to it.
function B.Pick(key, stay)
	local c = B.chapter
	if not c then return end
	local new = picks[c.key] ~= key or #subs > 0
	picks[c.key], subs = key, {}
	B.NotesEnd()
	if not stay and B.side ~= 'page' then
		if B.one then return B.Side('page') end
		B.side = 'page'
	end
	if new and not (stay and B.one) then B.Leaf() end
	B.Refresh()
end

-- Turned from the page that is open to one that it names, and back.
local function Turned()
	B.Light(nil)
	ns.TipOff()
	B.NotesEnd()
	B.Leaf()
	B.Refresh()
end
function B.Turn(within)
	subs[#subs + 1] = { within, from = R.title:GetText() }
	Turned()
end
function B.TurnBack()
	if not B.chapter or #subs == 0 then return false end
	subs[#subs] = nil
	Turned()
	return true
end
function B.Turns() return B.chapter and not (B.one and B.side == 'list') and #subs > 0 end

local function DrawList(c)
	local rows, count = c.Rows()
	local keys, width = {}, B.left:GetWidth()
	c.keys = keys
	for _, row in ipairs(rows) do if not row.head then keys[#keys + 1] = row.key end end
	local still = false
	for _, key in ipairs(keys) do if key == picks[c.key] then still = true end end
	if not still then picks[c.key] = c.First and c.First() or keys[1] end
	Font(L.title, 'QuestTitleFont', 'GameFontNormalLarge')
	Ink(L.title, RUBRIC)
	L.title:SetText(c.title)
	Font(L.count, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Ink(L.count, INK_SOFT)
	L.count:SetText(count or '')
	for _, side in ipairs({ 'LEFT', 'RIGHT' }) do L.rule:SetPoint('TOP' .. side, L, 'TOP' .. side, 0, -Room(26)) end
	L.scroll:SetPoint('TOPLEFT', L, 'TOPLEFT', 0, -Room(32))
	L.scroll:SetPoint('BOTTOMRIGHT', L, 'BOTTOMRIGHT', 0, ns.PageFootHigh() + 2)
	L.scroll.child:SetWidth(max(1, width))
	Showing(L.none, #rows == 0)
	if #rows == 0 then
		Font(L.none, 'GameFontHighlight', 'GameFontHighlight', 1.04)
		Ink(L.none, INK_SOFT)
		L.none:SetPoint('TOPLEFT', L, 'TOPLEFT', 0, -Room(38))
		L.none:SetWidth(width)
		L.none:SetText(type(c.empty) == 'function' and c.empty() or c.empty or '')
	end
	local y = 0
	for i, row in ipairs(rows) do
		local r = Row(i)
		r.row = row
		local on = not row.head and row.key == picks[c.key]
		if (row.head or row.apart) and y > 0 then y = y + GAP end
		r:SetPoint('TOPLEFT', L.scroll.child, 'TOPLEFT', 0, -y)
		Font(r.text, row.head and 'QuestTitleFont' or 'GameFontNormal', row.head and 'GameFontNormalLarge' or 'GameFontNormal', row.head and 0.8 or 1.06)
		Ink(r.text, row.head and RUBRIC or row.ink and INKS[row.ink] or INK)
		Font(r.right, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
		Ink(r.right, INK_SOFT)
		r.right:SetText(row.right or '')
		r.right:SetPoint('TOPRIGHT', r, 'TOPRIGHT', -4, -Room(5))
		local from = row.head and 0 or 12
		local wide = width - from - 8 - ((row.right or '') ~= '' and ns.TextWide(r.right) + 10 or 0)
		r.text:SetWidth(wide)
		r.text:SetText(row.text)
		r.text:ClearAllPoints()
		r.text:SetPoint('TOPLEFT', r, 'TOPLEFT', from, -Room(4))
		local high = max(Room(row.head and HEAD or ROW), ns.TextHigh(r.text, nil, wide) + Room(7))
		Showing(r.note, row.note ~= nil)
		if row.note then
			Font(r.note, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
			Ink(r.note, B.PEN)
			-- (as many of its words as one line holds)
			local words, room = row.note, width - from - 8
			local cut = ('%s %d %s'):format(words, room, ns.TextScale())
			if r.cut ~= cut then
				r.cut = cut
				if #words > 120 and words:sub(1, 120):find(' ') then words = words:sub(1, 120):gsub('[%s%p]*%S*$', '') .. ' ...' end
				r.note:SetWidth(0)
				r.note:SetText(words)
				while ns.TextWide(r.note) > room and words:find(' ') do
					words = words:gsub(' %.%.%.$', ''):gsub('[%s%p]+%S+$', '')
					r.note:SetText(words .. ' ...')
				end
				r.note:SetWidth(room)
			end
			high = high + Room(16)
		end
		r:SetSize(width, high)
		r.top, r.high = y, high
		Showing(r.line, row.head and true or false)
		Showing(r.back, on)
		Showing(r.tab, on)
		r:EnableMouse(not row.head)
		r:Show()
		y = y + high
	end
	for i = #rows + 1, #L.rows do L.rows[i]:Hide() end
	L.scroll.child:SetHeight(max(1, y))
	B.ScrollTo(L.scroll, y, L.scroll:GetVerticalScroll())
	-- (the one picked in view)
	local at, room = L.scroll:GetVerticalScroll(), L.scroll:GetHeight()
	for _, r in ipairs(L.rows) do
		if r:IsShown() and r.row.key == picks[c.key] and not r.row.head and c.seen ~= picks[c.key] then
			if r.top < at then B.ScrollTo(L.scroll, y, r.top) elseif r.top + r.high > at + room then B.ScrollTo(L.scroll, y, r.top + r.high - room) end
		end
	end
	c.seen = picks[c.key]
	L.foot:Anew()
end

---------------------------------------------------------------------------
-- What a page is written with
---------------------------------------------------------------------------
local P = {}
local y, t, n, buttons, say = 0, 0, 0, 0, {}
local function Width() return B.right:GetWidth() end
local function Text(words, font, fallback, scale, ink, x, width)
	t = t + 1
	local fs = R.texts[t]
	if not fs then
		fs = R.scroll.child:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
		fs:SetJustifyH('LEFT')
		fs:SetWordWrap(true)
		R.texts[t] = fs
	end
	B.AllLines(fs)
	Font(fs, font, fallback, scale)
	Ink(fs, ink)
	fs:SetWidth(width or Width())
	fs:SetText(words)
	fs:ClearAllPoints()
	fs:SetPoint('TOPLEFT', R.scroll.child, 'TOPLEFT', x or 0, -y)
	fs:Show()
	fs.top, fs.high, fs.whole = y, ns.TextHigh(fs, nil, width or Width()), nil
	return fs
end
-- The page's title, and a line under it.
function P.Title(words, under)
	R.title:SetText(words)
	R.under:SetText(under or '')
	say[#say + 1] = words
	if under then say[#say + 1] = under end
end
function P.Head(words)
	if y > 0 then y = y + 12 end
	say[#say + 1] = words
	y = y + Text(words, 'QuestTitleFont', 'GameFontNormal', 1, RUBRIC).high + 4
end
function P.Say(words, ink, small)
	say[#say + 1] = words
	local fs = Text(words, small and 'GameFontHighlightSmall' or 'QuestFont', 'GameFontHighlight', small and 1.1 or 1.1, INKS[ink or 'ink'])
	if fs.SetSpacing then fs:SetSpacing(small and 0 or 2) end
	fs.high = ns.TextHigh(fs, nil, Width())
	y = y + fs.high + (small and 4 or 7)
end
function P.Gap(by) y = y + by end
-- What a picture on the page tells, for Read Aloud.
function P.Aloud(words) say[#say + 1] = words end
P.Width = Width
-- So high for the page's width, and no more than a part of its height.
function P.Part(high, most) return floor(min(Width() * high, B.right:GetHeight() * most)) end
-- A line, with words at its right; click: it can be pressed (does: what that does). icon: a mark before it; under: words under it.
function P.Line(words, right, click, does, icon, under)
	say[#say + 1] = words .. ((right or '') ~= '' and ', ' .. right or '') .. (under and ', ' .. under or '')
	n = n + 1
	local b = R.lines[n]
	if not b then
		b = CreateFrame('Button', nil, R.scroll.child)
		b.text = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
		b.text:SetJustifyH('LEFT')
		b.text:SetWordWrap(true)
		b.right = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		b.right:SetPoint('TOPRIGHT', b, 'TOPRIGHT', -2, -4)
		b.under = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		b.under:SetJustifyH('LEFT')
		b.under:SetWordWrap(true)
		b.under:SetPoint('TOPLEFT', b.text, 'BOTTOMLEFT', 0, -1)
		b.icon = b:CreateTexture(nil, 'ARTWORK')
		b.icon:SetPoint('TOPLEFT', b, 'TOPLEFT', 0, -3)
		b.lit = b:CreateTexture(nil, 'HIGHLIGHT')
		b.lit:SetAllPoints(b)
		b.lit:SetColorTexture(INK[1], INK[2], INK[3], 0.08)
		B.Presses(b, function(self) if self.click then self.click() end end)
		b:SetScript('OnEnter', function(self)
			if self.does then ns.Tip(self, 'ANCHOR_LEFT', { name = self.words, does = { self.does } }) end
		end)
		b:SetScript('OnLeave', ns.TipOff)
		R.lines[n] = b
	end
	b.click, b.does, b.words = click, does, words
	b:SetPoint('TOPLEFT', R.scroll.child, 'TOPLEFT', 0, -y)
	Font(b.text, 'GameFontHighlight', 'GameFontHighlight', 1.04)
	Ink(b.text, click and RUBRIC or INK)
	Font(b.right, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Ink(b.right, INK_SOFT)
	b.right:SetText(right or '')
	local size = Room(17)
	local from = icon and size + 7 or 0
	Showing(b.icon, icon ~= nil)
	if icon then
		b.icon:SetTexture('Interface\\AddOns\\' .. ADDON .. '\\Media\\mark_' .. icon)
		b.icon:SetSize(size, size)
	end
	b.text:SetPoint('TOPLEFT', b, 'TOPLEFT', from, -3)
	local wide = Width() - from - ((right or '') ~= '' and ns.TextWide(b.right) + 12 or 0)
	b.text:SetWidth(wide)
	b.text:SetText(words)
	local high = max(22, ns.TextHigh(b.text, nil, wide) + 6)
	Showing(b.under, under ~= nil)
	if under then
		Font(b.under, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
		Ink(b.under, INK_SOFT)
		b.under:SetWidth(Width() - from)
		b.under:SetText(under)
		high = high + ns.TextHigh(b.under, nil, Width() - from) + 5
	end
	b:SetSize(Width(), high)
	b:EnableMouse(click ~= nil)
	b:Show()
	b.top, b.high = y, high
	y = y + high
end
-- A row of figures: { { '12,400', 'experience' }, ... }, each over its word, two to a row where four do not fit.
function P.Figures(list)
	if #list == 0 then return end
	local width, wide = Width(), 0
	for _, one in ipairs(list) do
		say[#say + 1] = one[1] .. ' ' .. one[2]
		for i = 1, 2 do
			local fs = Text(one[i], i == 1 and 'QuestTitleFont' or 'GameFontHighlightSmall', i == 1 and 'GameFontNormal' or 'GameFontHighlightSmall', i == 1 and 0.92 or 1.1, i == 1 and INK or INK_SOFT)
			one[i + 2] = fs
			wide = max(wide, ns.TextWide(fs) + 10)
		end
	end
	local across = max(1, min(#list, floor(width / wide)))
	if across == 3 and #list == 4 then across = 2 end
	for i, one in ipairs(list) do
		local col = (i - 1) % across
		for n = 1, 2 do
			local fs = one[n + 2]
			fs:SetWidth(width / across - 6)
			fs.high = ns.TextHigh(fs)
			fs.top = y + (n == 2 and one[3].high + 1 or 0)
			fs:SetPoint('TOPLEFT', R.scroll.child, 'TOPLEFT', col * width / across, -fs.top)
		end
		-- (a figure is drawn with its word, or not yet)
		one[3].high, one[3].whole = one[3].high + 1 + one[4].high, true
		if col == across - 1 or i == #list then y = one[4].top + one[4].high + 6 end
	end
end
-- A note of your own (BookNote.lua).
function P.Note(kind, id)
	B.notes = B.notes or B.Note(R.scroll.child, function() B.Refresh() end)
	R.noted = true
	y = y + 4 + B.notes.Lay(kind, id, Width(), y + 4)
	if ns.NoteOf(kind, id) then say[#say + 1] = 'Your note: ' .. ns.NoteOf(kind, id) end
end
-- A frame of the chapter's own (made within B.pages.right.scroll.child), so high, over the page's whole width.
function P.Frame(f, high)
	f:ClearAllPoints()
	f:SetPoint('TOPLEFT', R.scroll.child, 'TOPLEFT', 0, -y)
	f:SetSize(Width(), high)
	f:Show()
	R.framed[f] = true
	y = y + high + 6
end
-- One of two buttons at the page's foot.
function P.Button(words, click, does)
	buttons = buttons + 1
	local b = R.buttons[buttons]
	if not b then
		b = CreateFrame('Button', nil, R, 'UIPanelButtonTemplate')
		b:SetSize(100, BUTTON_H)
		B.Presses(b, function(self) self.click() end)
		b:SetScript('OnEnter', function(self) ns.Tip(self, 'ANCHOR_TOP', { name = self:GetText(), lines = { self.does } }) end)
		b:SetScript('OnLeave', ns.TipOff)
		ns.GlobeFit(b, 'tab')
		R.buttons[buttons] = b
	end
	b.click, b.does = click, does
	b:SetText(words)
	b:Show()
end

local function DrawPage(c)
	y, t, n, buttons, say = 0, 0, 0, 0, {}
	local key, width = picks[c.key], Width()
	local sub = subs[#subs]
	local within = sub and sub[1]
	R.noted, R.framed = false, {}
	R.title:SetText('')
	R.under:SetText('')
	R.scroll.child:SetWidth(max(1, width))
	if key ~= nil then c.Page(key, P, within) end
	for i = t + 1, #R.texts do R.texts[i]:Hide() end
	for i = n + 1, #R.lines do R.lines[i]:Hide() end
	for i = buttons + 1, #R.buttons do R.buttons[i]:Hide() end
	if B.notes and not R.noted then B.notes.Hide() end
	if c.Hide then c.Hide(R.framed) end
	Font(R.title, 'QuestTitleFont', 'GameFontNormalLarge', 1.15)
	Ink(R.title, INK)
	R.title:SetWidth(width)
	Font(R.under, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Ink(R.under, INK_SOFT)
	Showing(R.read, key ~= nil and ns.CanRead() and true or false)
	Font(R.read.text, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Ink(R.read.text, RUBRIC)
	R.read.text:SetText('Stop Reading')                          -- (the longer of the two)
	local reads = ns.TextWide(R.read.text) + 4
	R.read:SetSize(reads, ns.TextHigh(R.read.text))
	ns.QuestReadSays()
	local beside = R.read:IsShown() and width - reads - 8 or width
	R.under:SetWidth(beside)
	Showing(R.back, B.one or sub ~= nil)
	Font(R.back.text, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Ink(R.back.text, RUBRIC)
	R.back.text:SetText('< ' .. (sub and sub.from or c.title))
	R.back:SetSize(ns.TextWide(R.back.text) + 4, Room(18))
	local top = key ~= nil and ns.TextHigh(R.title, nil, width) + 3 or 0
	R.under:SetPoint('TOPLEFT', R, 'TOPLEFT', 0, -top)
	R.read:SetPoint('TOPRIGHT', R, 'TOPRIGHT', -2, -top)
	local low = (R.under:GetText() or '') ~= '' and ns.TextHigh(R.under, nil, beside) or 0
	top = top + max(low, R.read:IsShown() and R.read:GetHeight() or 0)
	local foot = 0
	if buttons > 0 then
		foot = BUTTON_H + 16
		local wide = (width - 6) / 2
		for i = 1, buttons do
			local b = R.buttons[i]
			b:SetSize(wide, BUTTON_H)
			b:ClearAllPoints()
			b:SetPoint('BOTTOMLEFT', R, 'BOTTOMLEFT', (i - 1) * (wide + 6), 0)
			ns.ButtonFit(b)
		end
	end
	Showing(R.rule, buttons > 0)
	for _, side in ipairs({ 'LEFT', 'RIGHT' }) do R.rule:SetPoint('BOTTOM' .. side, R, 'BOTTOM' .. side, 0, BUTTON_H + 8) end
	R.scroll:SetPoint('TOPLEFT', R, 'TOPLEFT', 0, -top - 10)
	R.scroll:SetPoint('BOTTOMRIGHT', R, 'BOTTOMRIGHT', 0, foot + ns.PageFootHigh())
	R.scroll.child:SetHeight(max(1, y))
	local at = R.key == key and R.of == c and R.within == within and R.scroll:GetVerticalScroll() or 0
	R.key, R.of, R.within = key, c, within
	B.ScrollTo(R.scroll, y, at)
	R.foot:Anew()
end

-- All of it: false where the book lies open at your quests.
function B.DrawChapter()
	B.LayoutTabs()
	DrawTabs()
	local c = B.chapter
	if not c then return false end
	if not L then Build() end
	DrawList(c)
	DrawPage(c)
	local at = 0
	for i, key in ipairs(c.keys) do if key == picks[c.key] then at = i end end
	B.through = #c.keys > 1 and (max(1, at) - 1) / (#c.keys - 1) or 0
	return true
end

---------------------------------------------------------------------------
-- By keys and by gamepad, and read aloud
---------------------------------------------------------------------------
local function Pressed()
	local out = {}
	for i = 1, buttons do out[#out + 1] = R.buttons[i] end
	for i = 1, n do if R.lines[i].click then out[#out + 1] = R.lines[i] end end
	if B.notes and R.noted then out[#out + 1] = B.notes.button end
	if R.read:IsShown() then out[#out + 1] = R.read end
	if R.back:IsShown() then out[#out + 1] = R.back end
	return out
end
function B.ChapterStep(what, held, far)
	local c = B.chapter
	if far or what == 'up' or what == 'down' then
		local at, keys = 0, c.keys
		if #keys == 0 then return true end
		for i, key in ipairs(keys) do if key == picks[c.key] then at = i end end
		local by = far and far[1] or what == 'down' and 1 or -1
		local to = at + by * (far and far[2] ~= 'end' and 8 or 1)
		if far and far[2] == 'end' then to = by > 0 and #keys or 1 end
		if held or far then to = max(1, min(#keys, to)) end
		B.Light(nil)
		B.Pick(keys[(to - 1) % #keys + 1], true)
		return true
	end
	if B.one and B.side == 'list' then
		if what == 'press' and picks[c.key] ~= nil then B.Side('page') end
		return true
	end
	local out, at = Pressed(), nil
	if #out == 0 then return true end
	for i, b in ipairs(out) do if b == B.book.lit then at = i end end
	if what == 'press' then
		local b = out[at or 1]
		b:GetScript('OnClick')(b)
		return true
	end
	at = at and (at - 1 + (what == 'right' and 1 or -1)) % #out + 1 or what == 'right' and 1 or #out
	local b = out[at]
	B.Light(b)
	B.ToView(R.scroll, R.scroll.child, b)
	local enter = b:GetScript('OnEnter')
	if enter then enter(b) end
	return true
end
function B.ChapterLit()
	local c = B.chapter
	if B.one and B.side == 'list' then return picks[c.key] ~= nil and 'Read it' or nil end
	local b = B.book.lit or Pressed()[1]
	return b and (type(b.text) == 'table' and b.text.GetText and b.text:GetText() or b.GetText and b:GetText()) or nil
end
-- What scrolls on the left page, or the right one.
function B.ScrollAt(left)
	if B.one then left = B.side == 'list' end
	if B.chapter then return left and L.scroll or not left and R.scroll end
	return left and B.scroll or not left and B.dscroll
end
function B.ChapterScroll() return B.one and B.side == 'list' and L.scroll or R.scroll end
function B.ChapterWords(whole) return whole and say or { say[1] or '', say[2] or '' } end
function B.ChapterPage() return picks[B.chapter.key] ~= nil and B.chapter.key .. tostring(picks[B.chapter.key]) .. tostring(subs[#subs] and subs[#subs][1]) or nil end

-- For the checks outside the game.
function ns.ChapterState()
	local c = B.chapter
	return { key = c and c.key or 'quests', tabs = B.tabs, pick = c and picks[c.key], within = subs[#subs] and subs[#subs][1], left = L, right = R, lines = n, texts = t, buttons = buttons, rows = L and L.rows, notes = B.notes }
end
