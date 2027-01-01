-- Globe (Thread): a quest on the right page of the book (Book.lua).
--
-- Most of the game's details are read from the quest selected in its own quest log: the quest is selected
-- for the reading only, and what was selected before is selected again. Nothing of the game's own quest log
-- is opened or moved.
local _, ns = ...
if not ns.Book then return end
local G, Marks = ns.G, ns.Marks
local MyRoute = ns.Base.MyRoute
local db = ns.Base.QuestDB
local min, max, floor, ceil = math.min, math.max, math.floor, math.ceil
local B = ns.Book
local log = rawget(_G, 'C_QuestLog') or {}
local Ask, Coloured, DrawOverview, DrawPortrait, Font, Ink, LevelInk, OnPaper, Open = B.Ask, B.Coloured, B.DrawOverview, B.DrawPortrait, B.Font, B.Ink, B.LevelInk, B.OnPaper, B.Open
local Room, Showing, Word, PLAIN, INK, INK_SOFT, INK_FADED, INK_RED, INK_GREEN = B.Room, B.Showing, B.Word, B.PLAIN, B.INK, B.INK_SOFT, B.INK_FADED, B.INK_RED, B.INK_GREEN
local RUBRIC = B.RUBRIC

local TOGETHER = 300                  -- yards: two quests worth doing in one go
local WORDS = 84                      -- the room the words of a page have under its map at least
local NARROW_PRIZES = 300             -- a page narrower than this has its rewards under each other
local PART = 14                       -- between one part of a page and the next, over its heading
local CLOSE = 20                      -- yards: nearer than this nothing points the way
local SAY_EVERY = 0.5                 -- how far it is, said anew this often (seconds)
local SMALL = 46                      -- a portrait's ring is not drawn smaller, nor a map lower
local BUTTON_H = 24                   -- the buttons' height
local WARNING = { 0.48, 0.02, 0.02 }  -- Abandon's ink: small words need a darker red than large ones
local GAP = 14                        -- between the small words under them, at the least
local ICON = 26                       -- a reward's picture
local BODY = 1.12                     -- the right page's words, this much larger than the game's quest log has them
local TURNIN = { 0.86, 0.62, 0.05 }   -- the turn-in's question mark, the game's yellow

---------------------------------------------------------------------------
-- The right page: the quest selected
---------------------------------------------------------------------------
B.texts, B.prizes, B.asks, B.links, B.look = {}, {}, {}, {}, {}
-- How high the words under the two buttons are, and all of it with the rule over them.
local function WordsHigh() return max(22, B.Room(18)) end
local function FootHigh() return BUTTON_H + 6 + WordsHigh() + 8 end

-- The foot of the page: what can be done, or the question before a quest is abandoned, which may need more room; the page
-- scrolls over it.
local function PageFoot()
	local high = B.asking and B.shown and BUTTON_H + 8 + ceil(ns.TextHigh(B.askText, nil, B.right.at.lw)) + 8 or FootHigh()
	if B.right.at.foot == high then return end
	B.right.at.foot = high
	for _, side in ipairs({ 'LEFT', 'RIGHT' }) do B.buttonRule:SetPoint('BOTTOM' .. side, B.right, 'BOTTOM' .. side, 0, high) end
	B.dscroll:SetPoint('BOTTOMRIGHT', B.right, 'BOTTOMRIGHT', 0, high + 8 + ns.PageFootHigh())
	return true
end

-- The two buttons' words as large as fit; what is done seldom are words in a row under them, from edge to edge, as large as
-- the row holds.
local function ButtonsFit()
	for _, b in ipairs({ B.routeButton, B.showButton, B.yesButton, B.noButton }) do ns.ButtonFit(b) end
	local row, room = {}, B.right.at and B.right.at.lw or 300
	for _, b in ipairs({ B.mineButton, B.trackButton, B.shareButton, B.abandonButton }) do if b.wanted then row[#row + 1] = b end end
	local k, sum = 1.1, 0
	repeat
		sum = 0
		for _, b in ipairs(row) do
			Font(b.text, 'GameFontHighlightSmall', 'GameFontHighlightSmall', k)
			Ink(b.text, not b:IsEnabled() and INK_SOFT or b.ink)
			b.text:SetAlpha(b:IsEnabled() and 1 or 0.49)
			b.wide = ns.TextWide(b.text)
			sum = sum + b.wide
		end
		k = k - 0.1
	until k < 0.45 or sum + GAP * (#row - 1) <= room
	local x, gap = 0, #row > 1 and max(4, (room - sum) / (#row - 1)) or 0
	for _, b in ipairs(row) do
		b:SetSize(b.wide, WordsHigh())
		b:ClearAllPoints()
		b:SetPoint('BOTTOMLEFT', B.right, 'BOTTOMLEFT', x, 0)
		x = x + b.wide + gap
	end
end

-- fn read with the quest selected in the game's own quest log; what was selected is selected again.
local function Selected(id, fn)
	local was = Ask(log.GetSelectedQuest)
	if was ~= id then Ask(log.SetSelectedQuest, id) end
	local ok, out = pcall(fn, Ask(log.GetLogIndexForQuestID, id))
	if was ~= id and type(was) == 'number' then Ask(log.SetSelectedQuest, was) end
	return ok and out or nil
end

local function Money(copper)
	local coins = Ask(rawget(_G, 'GetCoinTextureString'), copper)
	if type(coins) == 'string' and coins ~= '' then return coins end
	local g, s, c = floor(copper / 10000), floor(copper / 100) % 100, copper % 100
	local out = {}
	if g > 0 then out[#out + 1] = g .. 'g' end
	if s > 0 then out[#out + 1] = s .. 's' end
	if c > 0 or #out == 0 then out[#out + 1] = c .. 'c' end
	return table.concat(out, ' ')
end
ns.Coins = Money

-- A creature's name, as QuestieDB has it (from where it stands).
local function NpcName(npc)
	local spots = npc and Ask(db and db.NpcSpots, npc)
	return type(spots) == 'table' and spots[1] and spots[1].name or nil
end

-- All the quest asks for, as QuestieDB knows it, in its order: { n = (which of the lines it is), npc =,
-- name =, low =, high = (its levels), item =, itemName =, rate = (the drop's percent), object =, done =,
-- spots = }; none without it.
local KNOWN = { 'Npc', 'Object', 'Item' }
local function Targets(d)
	local out = {}
	if not (type(db) == 'table' and db.Objectives and Ask(db.Ready, db)) then return out end
	for i, o in ipairs(Ask(db.Objectives, d.id) or {}) do
		local line
		for _, one in ipairs(d.lines) do
			if type(o.name) == 'string' and o.name ~= '' and one.text:lower():find(o.name:lower(), 1, true) then line = one end
		end
		local t
		if (o.slot == 1 or o.slot == 4) and type(o.id) == 'number' then
			t = { npc = o.id, name = o.name or NpcName(o.id) }
		elseif o.slot == 3 and type(o.id) == 'number' then
			local top = (Ask(db.ItemDrops, o.id) or {})[1]
			t = { item = o.id, itemName = o.name, npc = top and top.npc, rate = top and top.rate }
			t.name = t.npc and NpcName(t.npc) or o.name
		elseif o.slot == 2 then
			t = { object = o.id, name = o.name }
		end
		if t then
			if t.npc then t.low, t.high = Ask(db.NpcLevels, t.npc) end
			-- (its page: what is known of the thing itself)
			if o.slot <= 3 and db.Get and db.Get(KNOWN[o.slot], o.id, 'name') then t.kind, t.id, t.title = KNOWN[o.slot], o.id, o.name end
			t.n, t.done, t.spots = line and line.n or i, line and line.done or false, o.spots
			out[#out + 1] = t
		end
	end
	return out
end

-- Who takes the quest, as one of them.
local function TakerOf(d)
	local by = d.turnin and db.Get and db.Get('Quest', d.id, 'finishedBy')
	for _, npc in ipairs(type(by) == 'table' and type(by[1]) == 'table' and by[1] or {}) do
		if db.Get('Npc', npc, 'name') == d.turnin.name then return { npc = npc, name = d.turnin.name, taker = true } end
	end
end

-- Whose regard the quest raises or lowers, and by how much, as QuestieDB knows it, the most first and those of one amount
-- together: 'Thunder Bluff +75, Orgrimmar and Undercity +19'. (Horde and Alliance, which hold the others, are left out.)
local SIDES = { [67] = true, [469] = true }
local function StandingOf(id)
	local all = type(db) == 'table' and db.Get and Ask(db.Ready, db) and db.Get('Quest', id, 'reputationReward')
	local by, order = {}, {}
	for _, one in ipairs(type(all) == 'table' and all or {}) do
		local name = type(one) == 'table' and not SIDES[one[1]] and ns.FactionName and ns.FactionName(one[1])
		local much = type(one) == 'table' and floor((tonumber(one[2]) or 0) + 0.5) or 0
		if name and much ~= 0 then
			if not by[much] then
				by[much] = {}
				order[#order + 1] = much
			end
			by[much][#by[much] + 1] = name
		end
	end
	table.sort(order, function(a, b) return a > b end)
	for i, much in ipairs(order) do
		local names = by[much]
		table.sort(names)
		local last = #names > 1 and ' and ' .. table.remove(names) or ''
		order[i] = ('%s%s %+d'):format(table.concat(names, ', '), last, much)
	end
	return #order > 0 and table.concat(order, '; ') or nil
end

-- Everything the right page shows of a quest, or nil when it is not in your log.
local function Gather(id)
	local index = Ask(log.GetLogIndexForQuestID, id)
	if not index then return nil end
	local info = Ask(log.GetInfo, index)
	if not (type(info) == 'table' and info.questID == id) then         -- (else found in the log by its id)
		info = {}
		for i = 1, Ask(log.GetNumQuestLogEntries) or 0 do
			local at = Ask(log.GetInfo, i)
			if type(at) == 'table' and at.questID == id then info = at break end
		end
	end
	local d = { id = id, title = type(info.title) == 'string' and info.title or Ask(log.GetTitleForQuestID, id) or ('Quest ' .. id),
		level = B.Level(info), done = B.Done(id), failed = Ask(log.IsFailed, id) and true or false, lines = B.Objectives(id),
		choices = {}, items = {} }
	local words = {}
	if d.level then words[#words + 1] = Coloured(LevelInk(d.level), Word('LEVEL', 'Level') .. ' ' .. d.level .. ', ' .. (ns.HowHard(d.level) or 'right for you')) end
	local tag = Ask(log.GetQuestTagInfo, id)
	if type(tag) == 'table' and type(tag.tagName) == 'string' and tag.tagName ~= '' then words[#words + 1] = tag.tagName end
	if info.frequency == 1 then words[#words + 1] = Word('DAILY', 'Daily') elseif info.frequency == 2 then words[#words + 1] = Word('WEEKLY', 'Weekly') end
	local group = tonumber(info.suggestedGroup) or tonumber(Ask(log.GetSuggestedGroupSize, id))
	if group and group > 1 then words[#words + 1] = Word('QUEST_SUGGESTED_GROUP_NUM', 'Suggested Players: [%d]'):format(group) end
	d.kinds = table.concat(words, '  -  ')
	Selected(id, function(at)
		local text, aim = Ask(rawget(_G, 'GetQuestLogQuestText'), at)
		d.text, d.aim = type(text) == 'string' and text or nil, type(aim) == 'string' and aim or nil
		d.left = tonumber(Ask(rawget(_G, 'GetQuestLogTimeLeft')))
		d.cost = tonumber(Ask(log.GetRequiredMoney, id)) or 0
		if Ask(log.ShouldShowQuestRewards, id) == false then return end
		local function Items(count, read, into)
			for i = 1, tonumber(count) or 0 do
				if type(read) ~= 'function' then return end
				local got = { pcall(read, i, id) }                -- (all it says: Ask keeps three)
				if not got[1] then return end
				local _, name, texture, number, quality, usable, item = (unpack or table.unpack)(got, 1, 7)
				if name or item then
					into[#into + 1] = { name = name or '', texture = texture, count = tonumber(number) or 1, quality = quality,
						usable = usable ~= false, item = item, index = i }
				end
			end
		end
		Items(Ask(rawget(_G, 'GetNumQuestLogChoices'), id, true), rawget(_G, 'GetQuestLogChoiceInfo'), d.choices)
		Items(Ask(rawget(_G, 'GetNumQuestLogRewards'), id), rawget(_G, 'GetQuestLogRewardInfo'), d.items)
		local system = rawget(_G, 'C_QuestInfoSystem')
		if type(system) == 'table' then
			for _, spell in ipairs(Ask(system.GetQuestRewardSpells, id) or {}) do
				local s = Ask(system.GetQuestRewardSpellInfo, id, spell)
				if type(s) == 'table' and s.name then d.items[#d.items + 1] = { name = s.name, texture = s.texture, count = 1, usable = true, spell = spell } end
			end
			for _, c in ipairs(Ask(system.GetQuestRewardCurrencies, id) or {}) do
				if type(c) == 'table' and c.name then
					d.items[#d.items + 1] = { name = c.name, texture = c.texture, count = tonumber(c.totalRewardAmount) or tonumber(c.baseRewardAmount) or 1,
						usable = true, currency = c.currencyID }
				end
			end
		end
		d.money = tonumber(Ask(rawget(_G, 'GetQuestLogRewardMoney'), id)) or 0
		d.xp = tonumber(Ask(rawget(_G, 'GetQuestLogRewardXP'), id)) or 0
		local named = Ask(rawget(_G, 'GetQuestLogRewardTitle'))
		d.named = type(named) == 'string' and named ~= '' and named or nil
	end)
	-- what QuestieDB adds: what to slay, and where the quest is turned in
	d.standing = StandingOf(id)
	d.turnin = B.Taker(id)
	d.things, d.targets = Targets(d), {}
	-- (the portrait goes through those not done; of a ready quest it is who takes it; the one last looked at, or the first)
	for _, t in ipairs(d.things) do if not (t.done or d.done) then d.targets[#d.targets + 1] = t end end
	if d.done then d.targets[1] = TakerOf(d) end
	if B.look.id ~= id then B.look = { id = id } end
	d.target = d.targets[1]
	for _, t in ipairs(d.targets) do if t.n == B.look.n then d.target = t end end
	return d
end

---------------------------------------------------------------------------
-- The rest of the right page
---------------------------------------------------------------------------
local function Text(i)
	local fs = B.texts[i]
	if not fs then
		fs = B.dchild:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
		fs:SetJustifyH('LEFT')
		B.texts[i] = fs
	end
	return fs
end

-- The large letter a long paragraph begins with: the letter (nil where the paragraph is too short, or begins with no letter of
-- ours), what stands beside it, and the rest of it, which goes under both. Worked out once for each page and width.
local CAP, ASCENT = 2.7, 0.93          -- its size and where its foot is, by the size of the text
B.cap = {}
local function Initial(text, width)
	local c = B.cap
	local scale = ns.TextScale()
	if c.text == text and c.width == width and c.scale == scale then return c.letter, c.beside, c.rest end
	c.text, c.width, c.scale, c.letter = text, width, scale, nil
	local letter, body = text:match('^(%a)(.+)$')
	if not letter then return nil end
	if not c.fs then
		c.fs = B.dchild:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
		c.try = B.dchild:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
		c.try:Hide()
	end
	for _, fs in ipairs({ c.fs, c.try }) do Font(fs, 'QuestFont', 'GameFontHighlight', BODY) end
	if not c.try.GetFont then return nil end
	local file, size, flags = c.try:GetFont()
	if not (file and tonumber(size)) then return nil end
	c.fs:SetFont(file, size * CAP, flags or '')
	Ink(c.fs, RUBRIC)
	c.fs:SetText(letter)
	c.wide = ns.TextWide(c.fs) + 3
	if c.try.SetSpacing then c.try:SetSpacing(2) end
	c.try:SetWordWrap(true)
	local function High(words, wide)
		c.try:SetWidth(wide)
		c.try:SetText(words)
		return ns.TextHigh(c.try, words, wide)
	end
	local high = High('x\nx', width)
	if High(text, width) < high * 1.4 or c.wide > width / 4 then return nil end
	-- (as many words as two lines beside it hold)
	local to, at = 0, 1
	while true do
		local stop = body:find('%s', at)
		if High(body:sub(1, (stop or #body + 1) - 1), width - c.wide) > high + 1 then break end
		to, at = stop and stop - 1 or #body, (stop or #body) + 1
		if not stop then break end
	end
	if to < 1 then return nil end
	c.beside, c.rest = body:sub(1, to), (body:sub(to + 1):gsub('^%s+', ''))
	c.high = high
	c.up = ASCENT * size * (CAP - 1) - (high + 2) / 2
	c.letter = letter
	return letter, c.beside, c.rest
end

-- One of the things asked: pointed at, its ground stands out on the map and the portrait is of it; pressed, its page opens.
local function Thing(line)
	for _, t in ipairs(B.shown and B.shown.things or {}) do if t.n == line.n then return t end end
end
local function AskedEnter(self)
	if B.ov.only == self.line.n then return end
	B.ov.only = self.line.n
	B.DrawOverview(B.shown)
	B.Look(self.line.n)
	local t = Thing(self.line)
	if not t then return end
	local map, x, y = ns.Base.QuestDB.Nearest(t.spots)
	local far, yards = nil, nil
	if map then far, yards = ns.Away(map, x, y) end
	ns.Tip(self, 'ANCHOR_LEFT', { name = t.title or t.name, lines = { yards and (t.done and 'It is done. ' or '') .. 'The nearest: ' .. far or t.done and 'It is done.' or nil },
		does = t.kind and { 'open its page: where it is, and who has it' } or nil })
end
local function AskedClick(self) B.OpenThing(Thing(self.line)) end
local function AskedLeave()
	ns.TipOff()
	if not B.ov.only then return end
	B.ov.only = nil
	if B.shown then B.DrawOverview(B.shown) end
end
-- A line of the page that can be pressed: the i-th of its kind, over the t-th text.
local function Over(all, i, t, enter, leave, click)
	local b = all[i]
	if not b then
		b = CreateFrame('Button', nil, B.dchild)
		b.lit = b:CreateTexture(nil, 'HIGHLIGHT')
		b.lit:SetAllPoints(b)
		b.lit:SetColorTexture(INK[1], INK[2], INK[3], 0.08)
		b:SetScript('OnEnter', enter)
		b:SetScript('OnLeave', leave)
		B.Presses(b, click)
		all[i] = b
	end
	local fs = B.texts[t]
	b:ClearAllPoints()
	b:SetPoint('TOPLEFT', B.dchild, 'TOPLEFT', 0, -fs.top + 1)
	b:SetSize(B.dchild:GetWidth(), fs.high + 2)
	b.top, b.high = fs.top - 1, fs.high + 2
	b:Show()
	return b
end
local function Asked(i, line, t) Over(B.asks, i, t, AskedEnter, AskedLeave, AskedClick).line = line end

-- The way back, over the page: to the page that led here; where one page lies open at a time, to the list.
local function BackSays()
	local b, last = B.right.back, B.trail[#B.trail]
	b:SetShown(last ~= nil or B.one and true or false)
	b.text:SetWidth(0)
	b.text:SetText('< ' .. (last and (ns.TextOf(Ask(log.GetTitleForQuestID, last)) or 'Back') or 'All Quests'))
	local wide = min(ns.TextWide(b.text) + 4, B.right.at.lw)
	b.text:SetWidth(wide)
	b.text:SetWordWrap(false)
	b.text:SetJustifyH('LEFT')
	b:SetSize(wide, Room(18))
end

-- Another quest, from this one's page: in the book where it is yours, else its own page over the globe.
local function LinkClick(self)
	if Ask(log.GetLogIndexForQuestID, self.quest) then return B.On(self.quest) end
	B.Out(B.shown, nil, function() ns.QuestOpen(self.quest) end)
end
local function LinkEnter(self) ns.Tip(self, 'ANCHOR_LEFT', { name = self.title, what = 'Quest', does = { 'read its page' } }) end
local function LinkOver(i, id, title, t)
	local b = Over(B.links, i, t, LinkEnter, ns.TipOff, LinkClick)
	b.quest, b.title = id, title
end

-- (what an item is, only the game's own tooltip can say)
local function PrizeEnter(self)
	local tip, it = rawget(_G, 'GameTooltip'), self.prize
	if not (tip and it) then return end
	tip:SetOwner(self, 'ANCHOR_RIGHT')
	local done
	if it.item and tip.SetItemByID then done = pcall(tip.SetItemByID, tip, it.item)
	elseif it.spell and tip.SetSpellByID then done = pcall(tip.SetSpellByID, tip, it.spell)
	elseif it.currency and tip.SetCurrencyByID then done = pcall(tip.SetCurrencyByID, tip, it.currency) end
	if not done then tip:SetText(it.name) end
	tip:Show()
	-- (what you wear in its place beside it, as in the game's own windows with Shift held)
	if done and it.item then Ask(rawget(_G, 'GameTooltip_ShowCompareItem'), tip) end
end
local function PrizeLeave()
	local tip = rawget(_G, 'GameTooltip')
	if tip then tip:Hide() end
end

-- (Shift-click: the item or spell linked in chat, as the game's own rewards do)
local function PrizeClick(self)
	local it = self.prize
	if not it or not Ask(rawget(_G, 'IsModifiedClick'), 'CHATLINK') then return end
	local link
	if it.item then
		local _, l = Ask(rawget(_G, 'GetItemInfo'), it.item)
		link = l
	elseif it.spell then
		local spells = rawget(_G, 'C_Spell')
		link = type(spells) == 'table' and Ask(spells.GetSpellLink, it.spell) or Ask(rawget(_G, 'GetSpellLink'), it.spell)
	end
	if type(link) == 'string' then Ask(rawget(_G, 'HandleModifiedItemClick'), link) end
end

-- What a reward would be to you: its item level beside that of what you wear in its place, and what it sells for.
local function PrizeSays(it)
	if not it.item then return '' end
	local out = {}
	local one = ns.PrizeFor and ns.LoreKnown and ns.LoreKnown() and ns.PrizeFor(it.item) or {}
	if it.usable == false and not one.need then
		out[1] = 'Not for you'
	elseif one.need then
		out[1] = 'From level ' .. one.need
	elseif one.yours then
		out[1] = one.yours > 0 and ('Item level %d, yours %d'):format(one.level, one.yours) or 'You wear nothing there'
	end
	if it.sells and it.sells > 0 then out[#out + 1] = (it.best and 'sells best: ' or 'sells for ') .. Money(it.sells * it.count) end
	local words = table.concat(out, ', ')
	return (words:gsub('^%l', string.upper))
end
-- What the vendors pay for each of the rewards to choose from, and which of them sells best (where all are known).
local function Priced(items)
	local of = type(rawget(_G, 'C_Item')) == 'table' and C_Item.GetItemInfo or rawget(_G, 'GetItemInfo')
	local best, all = nil, #items > 1
	for _, it in ipairs(items) do
		local ok, price = pcall(function() return (select(11, of(it.item))) end)
		it.sells = ok and ns.NumberOf(price) or nil
		all = all and it.sells ~= nil
		if it.sells and it.sells > 0 and (not best or it.sells * it.count > best.sells * best.count) then best = it end
	end
	if all and best then best.best = true end
end

local function Prize(i, width)
	local b = B.prizes[i]
	if not b then
		b = CreateFrame('Button', nil, B.dchild)
		b.icon = b:CreateTexture(nil, 'ARTWORK')
		b.icon:SetSize(ICON, ICON)
		b.icon:SetPoint('TOPLEFT', b, 'TOPLEFT', 1, -1)
		b.edge = b:CreateTexture(nil, 'BORDER')
		b.edge:SetPoint('TOPLEFT', b.icon, 'TOPLEFT', -1, 1)
		b.edge:SetPoint('BOTTOMRIGHT', b.icon, 'BOTTOMRIGHT', 1, -1)
		b.edge:SetColorTexture(INK[1], INK[2], INK[3], 0.8)
		b.count = b:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
		b.count:SetPoint('BOTTOMRIGHT', b.icon, 'BOTTOMRIGHT', -1, 1)
		b.count:SetJustifyH('RIGHT')
		b.name = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		b.name:SetPoint('TOPLEFT', b, 'TOPLEFT', ICON + 7, 0)
		b.name:SetJustifyH('LEFT')
		b.name:SetWordWrap(true)
		-- (under it, what it would be to you)
		b.more = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		b.more:SetPoint('TOPLEFT', b.name, 'BOTTOMLEFT', 0, -1)
		b.more:SetJustifyH('LEFT')
		b.more:SetWordWrap(true)
		b.lit = b:CreateTexture(nil, 'HIGHLIGHT')
		b.lit:SetAllPoints(b)
		b.lit:SetColorTexture(INK[1], INK[2], INK[3], 0.08)
		b:SetScript('OnEnter', PrizeEnter)
		b:SetScript('OnLeave', PrizeLeave)
		B.Presses(b, PrizeClick)
		B.prizes[i] = b
	end
	Font(b.name, 'GameFontHighlight', 'GameFontHighlight', 1.04)
	Font(b.more, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.04)
	b.name:SetWidth(width - ICON - 9)
	b.more:SetWidth(width - ICON - 9)
	return b
end

-- What Abandon asks: the game's own question, naming the items the quest takes back; and what it costs: what you have done
-- of it, and whether it can be taken again.
local function Question(d)
	local names, done, more = {}, {}, {}
	for _, line in ipairs(d.lines) do
		local have = line.done and 1 or tonumber(line.text:match('(%d+)%s*/%s*%d+')) or 0
		if have > 0 then done[#done + 1] = line.text end
	end
	if #done > 0 then more[1] = 'What you have done of it is lost: ' .. table.concat(done, ', ') .. '.' end
	more[#more + 1] = ns.QuestAgain and ns.LoreKnown and ns.LoreKnown() and ns.QuestAgain(d.id) or nil
	local cost = #more > 0 and '\n' .. Coloured(INK, table.concat(more, '\n')) or ''
	Selected(d.id, function()
		Ask(log.SetAbandonQuest)
		for _, item in ipairs(Ask(log.GetAbandonQuestItems) or {}) do
			local name = Ask(rawget(_G, 'GetItemInfo'), item)
			if type(name) == 'string' then names[#names + 1] = name end
		end
	end)
	if #names > 0 then
		return Word('ABANDON_QUEST_CONFIRM_WITH_ITEMS', 'Abandon "%s"? The following items will be destroyed: %s'):format(d.title, table.concat(names, ', ')) .. cost
	end
	return Word('ABANDON_QUEST_CONFIRM', 'Abandon "%s"?'):format(d.title) .. cost
end

local function Abandon(id)
	Selected(id, function()
		Ask(log.SetAbandonQuest)
		Ask(log.AbandonQuest)
	end)
	B.asking, B.picked = false, nil
	B.Light(nil)
	Marks.Changed('quests')
	B.Refresh()
end

-- The quest among those last read, and the others not done yet that are close by where it is done.
local function About(d)
	local mine, others, n = nil, nil, 0
	for _, one in ipairs(B.quests) do if one.id == d.id then mine = one end end
	for _, one in ipairs(mine and mine.map and not mine.done and B.quests or {}) do
		if one ~= mine and one.map == mine.map and not one.done and not one.failed
			and (one.x - mine.x) ^ 2 + (one.y - mine.y) ^ 2 <= TOGETHER ^ 2 and n < 3 then
			n = n + 1
			others = others and others .. ', ' .. one.text or one.text
		end
	end
	return mine, others
end

-- What to do now, and how far that is, in one line.
local function Now(d, mine)
	if d.failed then return 'Failed: abandon it and take it again.' end
	local to = 'Hand it in'
	if d.done then
		if d.turnin and d.turnin.name then to = to .. ' to ' .. d.turnin.name end
	else
		to = nil
		for _, line in ipairs(d.lines) do if not line.done then to = to or line.text end end
	end
	local away
	if mine and mine.map then
		local far, yards = ns.Away(mine.map, mine.x, mine.y)
		local zone = not yards and B.Elsewhere({ mine.map, mine.x, mine.y })
		away = yards and far or zone and 'in ' .. zone or 'on another continent'
	end
	if to and away then return to .. ', ' .. away end
	return to or away or ''
end
-- That line and its arrow, which lies the way it is as on a map (north is up).
local function SayNow()
	local d, mine, arrow = B.shown, B.right.mine, B.right.arrow
	local words = Now(d, mine)
	if B.right.now:GetText() ~= words then B.right.now:SetText(words) end
	local map, x, y = ns.UnitGround('player')
	local on = mine ~= nil and mine.map ~= nil and mine.map == map and (mine.x - x) ^ 2 + (mine.y - y) ^ 2 > CLOSE ^ 2
	if on then arrow:SetRotation(math.atan2(mine.x - x, y - mine.y) - math.pi / 2) end
	if arrow:IsShown() ~= on then
		arrow:SetShown(on)
		return true                    -- (the words begin elsewhere)
	end
end
-- (as you go, without the page drawn anew)
function B.NowFrame(elapsed)
	if B.chapter then return end
	B.right.since = (B.right.since or 0) + elapsed
	if B.right.since < SAY_EVERY or not B.shown or not B.right:IsVisible() then return end
	B.right.since = 0
	if SayNow() then B.Refresh() else B.PutYou() end
end

-- The head of the page laid out for what is written in it, each part under the one before: the name on as many lines as it
-- takes, what it is, what to do now, the map with the portrait beside it, and under them where that is and who takes the quest.
local function Place()
	local at = B.right.at
	local lw, lh = at.lw, at.lh
	local y = ns.TextHigh(B.head, nil, lw) + 3
	B.kinds:SetPoint('TOPLEFT', B.right, 'TOPLEFT', 0, -y)
	B.right.read:SetHeight(ns.TextHigh(B.right.read.text))
	B.right.read:SetPoint('TOPRIGHT', B.right, 'TOPRIGHT', -2, -y)
	y = y + Room(17)
	local from = B.right.arrow:IsShown() and Room(18) or 0
	B.right.arrow:SetSize(Room(16), Room(16))
	B.right.arrow:SetPoint('CENTER', B.right, 'TOPLEFT', Room(7), -y - Room(7))
	B.right.now:SetPoint('TOPLEFT', B.right, 'TOPLEFT', from, -y)
	B.right.now:SetWidth(lw - from)
	y = y + ns.TextHigh(B.right.now, nil, lw - from) + 8
	B.overview:SetPoint('TOPLEFT', B.right, 'TOPLEFT', 0, -y)
	-- (the map gives way until a few lines of the words below it are seen)
	local p, map = B.portrait, floor(max(0, min(at.map, lh - y - FootHigh() - 12 - ns.PageFootHigh() - Room(18) - Room(WORDS))))
	if p:IsShown() then
		local words = ns.TextHigh(p.name, nil, at.side) + ns.TextHigh(p.under, nil, at.side) + 4
		-- (the ring as large as leaves its words room beside the map; where that is too small to know anything by, the map has
		-- the whole width)
		local ring = min(at.side, map - 6 - words)
		if ring < SMALL then p:Hide() else B.RingSize(ring) end
	end
	if map < SMALL then map = 1 end
	B.overview:SetShown(map > 1)
	B.overview:SetSize(p:IsShown() and lw - at.side - 10 or lw, map)
	local hand, wide = p.turnin, 0
	hand:SetWidth(0)
	-- (with no room for the map its zone goes with it, and how far off it is handed in: the words below are read first)
	hand:SetText(map > 1 and hand.whole or hand.short)
	B.overview.caption:SetAlpha(map > 1 and 1 or 0)
	if (hand:GetText() or '') ~= '' then wide = ns.TextWide(hand) end
	local both = map > 1 and ns.TextWide(B.overview.caption) + wide + 16 <= lw
	B.overview.caption:ClearAllPoints()
	hand:ClearAllPoints()
	B.overview.caption:SetPoint('TOPLEFT', B.overview, 'BOTTOMLEFT', 0, -3)
	if both or wide == 0 then
		hand:SetJustifyH('RIGHT')
		hand:SetPoint('TOPRIGHT', B.right, 'TOPRIGHT', -2, -y - map - 3)
		y = y + map + Room(18)
	else
		local under = map > 1 and map + Room(16) + 3 or 0
		hand:SetPoint('TOPLEFT', B.right, 'TOPLEFT', 0, -y - under)
		hand:SetWidth(lw)
		hand:SetJustifyH('LEFT')
		y = y + under + ns.TextHigh(hand, nil, lw) + 3
	end
	B.dscroll:SetPoint('TOPLEFT', B.right, 'TOPLEFT', 0, -y - 4)
end

local function DrawDetails()
	local d = type(B.picked) == 'number' and Gather(B.picked) or nil
	B.shown = d
	for _, part in ipairs(B.DETAIL_PARTS) do Showing(part, d ~= nil) end
	Showing(B.right.read, d ~= nil and ns.CanRead())
	local say = {}
	B.right.say = say
	Showing(B.emptyText, d == nil and #B.quests > 0)
	BackSays()
	if not d then
		B.asking = false
		B.askText:Hide()
		B.yesButton:Hide()
		B.noButton:Hide()
		return
	end
	B.head:SetText(d.title)
	Ink(B.head, INK)
	local status = d.failed and ('  |cff8c140f' .. Word('FAILED', 'Failed') .. '|r') or d.done and ('  |cff1f6114' .. Word('COMPLETE', 'Complete') .. '|r') or ''
	B.kinds:SetText(d.kinds .. status)
	local mine, others = About(d)
	B.right.mine = mine
	SayNow()
	DrawPortrait(d)
	Place()
	DrawOverview(d)
	-- the rest, in the part that scrolls
	local width = B.dchild:GetWidth()
	local y, t, p = 2, 0, 0
	local function Put(text, font, fallback, colour, gap, line, quiet)
		if not quiet then say[#say + 1] = line and ns.LineSays(line) or text end
		t = t + 1
		local fs = Text(t)
		B.AllLines(fs)
		-- (headings in the game's quest title font as it is; what is read at length a little larger)
		Font(fs, font, fallback, font == 'QuestTitleFont' and 1 or BODY)
		local tick = line and line.done and ns.TickRoom() or 0
		fs:SetWidth(width - tick - (line and ns.LineRoom() or 0))
		fs:SetWordWrap(true)
		fs:SetText(text)
		Ink(fs, colour)
		-- (what is read at length has air between its lines)
		if fs.SetSpacing then fs:SetSpacing(font == 'QuestFont' and 2 or 0) end
		fs:ClearAllPoints()
		fs:SetPoint('TOPLEFT', B.dchild, 'TOPLEFT', tick, -y)
		fs:Show()
		ns.LineMarks(fs, B.dchild, line, 1)
		fs.top, fs.high = y, tonumber(fs.GetStringHeight and fs:GetStringHeight()) or 14
		y = y + fs.high + (gap or 4)
	end
	-- What is told, in paragraphs; a long one that begins it has its first letter large, two lines deep, in the headings' ink.
	local function Told(text)
		say[#say + 1] = text
		local first = true
		for part in (text:gsub('\r', '') .. '\n'):gmatch('[ \t]*([^\n]*)\n') do
			if part ~= '' then
				local cap, beside, rest = nil, nil, nil
				if first then cap, beside, rest = Initial(part, width) end
				if cap then
					local top, fs = y, B.cap.fs
					t = t + 1
					local by = Text(t)
					B.AllLines(by)
					Font(by, 'QuestFont', 'GameFontHighlight', BODY)
					by:SetWidth(width - B.cap.wide)
					by:SetWordWrap(true)
					by:SetText(beside)
					Ink(by, INK)
					if by.SetSpacing then by:SetSpacing(2) end
					by:ClearAllPoints()
					by:SetPoint('TOPLEFT', B.dchild, 'TOPLEFT', B.cap.wide, -top)
					by:Show()
					ns.LineMarks(by, B.dchild, nil, 1)
					by.top, by.high = top, B.cap.high
					fs:ClearAllPoints()
					fs:SetPoint('TOPLEFT', B.dchild, 'TOPLEFT', 0, -top + B.cap.up)
					fs:Show()
					y = top + B.cap.high + 2
					if rest ~= '' then Put(rest, 'QuestFont', 'GameFontHighlight', INK, 8, nil, true) else y = y + 6 end
				else
					Put(part, 'QuestFont', 'GameFontHighlight', INK, 8, nil, true)
				end
				first = false
			end
		end
	end
	if B.cap.fs then B.cap.fs:Hide() end
	local function Prizes(items)
		-- (two beside each other, where there is room for their words)
		local across = width >= NARROW_PRIZES * ns.TextScale() and 2 or 1
		local half, high = (width - 8 * (across - 1)) / across, 0
		for n, it in ipairs(items) do
			p = p + 1
			local b = Prize(p, half)
			b.prize = it
			b.icon:SetTexture(it.texture or 'Interface\\Icons\\INV_Misc_QuestionMark')
			if b.icon.SetDesaturated then b.icon:SetDesaturated(not it.usable) end
			b.count:SetText(it.count > 1 and tostring(it.count) or '')
			b.name:SetText(it.name)
			local more = PrizeSays(it)
			b.more:SetText(more)
			Ink(b.more, INK_SOFT)
			say[#say + 1] = (it.count > 1 and it.count .. ' ' .. it.name or it.name) .. (more ~= '' and ', ' .. more or '')
			local r, g, bl
			if it.quality and it.quality >= 2 then r, g, bl = Ask(rawget(_G, 'GetItemQualityColor'), it.quality) end
			Ink(b.name, not it.usable and INK_RED or type(r) == 'number' and OnPaper(r, g, bl) or INK)
			b:ClearAllPoints()
			b:SetPoint('TOPLEFT', B.dchild, 'TOPLEFT', ((n - 1) % across) * (half + 8), -y)
			local tall = max(ICON + 2, ns.TextHigh(b.name, nil, half - ICON - 9) + (more ~= '' and ns.TextHigh(b.more, nil, half - ICON - 9) + 1 or 0))
			b:SetSize(half, tall)
			b.top, b.high, high = y, tall, max(high, tall)
			b:Show()
			if n % across == 0 or n == #items then y, high = y + high + 6, 0 end
		end
		y = y + 2
	end
	if d.left and d.left > 0 then
		Put(Word('TIME_REMAINING', 'Time Remaining:') .. ' ' .. (Ask(rawget(_G, 'SecondsToTime'), d.left) or (floor(d.left / 60) .. ' min')),
			'QuestFontNormalSmall', 'GameFontHighlightSmall', INK_RED, 4)
	end
	if (d.aim or '') ~= '' or d.lines[1] then Put(Word('QUEST_OBJECTIVES', 'Quest Objectives'), 'QuestTitleFont', 'GameFontNormal', RUBRIC) end
	if d.aim and d.aim ~= '' then Put(d.aim, 'QuestFont', 'GameFontHighlight', INK, 6) end
	for i, line in ipairs(d.lines) do
		local done = line.done or d.done
		-- (numbered as on the map, where it has numbers)
		Put(done and line.text or (B.ov.region and B.ov.region.many and line.n .. '.  ' or '- ') .. line.text, 'QuestFontNormalSmall', 'GameFontHighlightSmall', INK_SOFT, 2, { text = line.text, done = done, middle = y + Room(7) })
		Asked(i, line, t)
	end
	if mine and mine.with[1] then
		Put(B.Named(mine.with) .. (mine.with[2] and ' have' or ' has') .. ' it too.', 'QuestFontNormalSmall', 'GameFontHighlightSmall', INK_GREEN, 2)
	end
	if others then Put('Close by, worth doing with it: ' .. others, 'QuestFontNormalSmall', 'GameFontHighlightSmall', INK_GREEN, 2) end
	if d.cost > 0 then
		Put(Word('REQUIRED_MONEY', 'Required Money:') .. ' ' .. Money(d.cost), 'QuestFontNormalSmall', 'GameFontHighlightSmall',
			d.cost > (tonumber(Ask(rawget(_G, 'GetMoney'))) or 0) and INK_RED or INK_SOFT, 2)
	end
	B.note = B.note or B.Note(B.dchild, function() B.Refresh() end)
	y = y + 4 + B.note.Lay('quests', d.id, width, y + 4)
	if ns.NoteOf('quests', d.id) then say[#say + 1] = 'Your note: ' .. ns.NoteOf('quests', d.id) end
	if d.text and d.text ~= '' then
		y = y + PART
		Put(Word('QUEST_DESCRIPTION', 'Description'), 'QuestTitleFont', 'GameFontNormal', RUBRIC)
		Told(d.text)
	end
	if #d.choices + #d.items > 0 or (d.money or 0) > 0 or (d.xp or 0) > 0 or d.named or d.standing then
		y = y + PART
		Put(Word('QUEST_REWARDS', 'Rewards'), 'QuestTitleFont', 'GameFontNormal', RUBRIC)
		if #d.choices > 0 then
			Put(Word('REWARD_CHOICES', 'You will be able to choose one of these rewards:'), 'QuestFontNormalSmall', 'GameFontHighlightSmall', INK_SOFT)
			Priced(d.choices)
			Prizes(d.choices)
		end
		if #d.items > 0 or (d.money or 0) > 0 or d.named then
			Put(#d.choices > 0 and Word('REWARD_ITEMS', 'You will also receive:') or Word('REWARD_ITEMS_ONLY', 'You will receive:'),
				'QuestFontNormalSmall', 'GameFontHighlightSmall', INK_SOFT)
			Prizes(d.items)
			if (d.money or 0) > 0 then Put(Money(d.money), 'QuestFont', 'GameFontHighlight', INK) end
			if d.named then Put(Word('REWARD_TITLE', 'Title:') .. ' ' .. d.named, 'QuestFont', 'GameFontHighlight', INK) end
		end
		if (d.xp or 0) > 0 then
			local whole = ns.NumberOf(Ask(rawget(_G, 'UnitXPMax'), 'player')) or 0
			local part = whole > 0 and floor(d.xp / whole * 100 + 0.5) or 0
			Put(Word('EXPERIENCE_COLON', 'Experience:') .. ' ' .. ns.Grouped(d.xp) .. (part > 0 and (', %d%% of a level'):format(part) or ''), 'QuestFont', 'GameFontHighlight', INK)
		end
		if d.standing then Put('Standing: ' .. d.standing, 'QuestFont', 'GameFontHighlight', INK) end
	end
	-- its place in the tale (QuestPage.lua), each of it to be opened
	local tale, links = ns.QuestTale and ns.QuestTale(d.id), 0
	if tale then
		y = y + PART
		Put('The Tale', 'QuestTitleFont', 'GameFontNormal', RUBRIC)
		Put(tale.one and ('Part %d of %d.'):format(tale.past + 1, tale.past + 1 + tale.more)
			or (tale.past > 0 and ns.Count(tale.past, '1 came before it', '%d came before it') or 'It begins here') .. (tale.more > 0 and ns.Count(tale.more, ', 1 follows.', ', %d follow.') or '.'), 'QuestFont', 'GameFontHighlight', INK, 2)
		local function Link(words, id)
			local one = db.Get('Quest', id, 'name')
			local how = Ask(log.IsQuestFlaggedCompleted, id) and ', done' or Ask(log.GetLogIndexForQuestID, id) and ', yours' or ''
			Put(words .. ': ' .. one .. how, 'QuestFontNormalSmall', 'GameFontHighlightSmall', RUBRIC, 2)
			links = links + 1
			LinkOver(links, id, one, t)
		end
		if tale.before then Link('Before', tale.before) end
		for i = 1, min(3, #tale.after) do Link('Next', tale.after[i]) end
		if tale.last and tale.last ~= tale.after[1] then Link('The last', tale.last) end
	end
	for i = links + 1, #B.links do B.links[i]:Hide() end
	for i = #d.lines + 1, #B.asks do B.asks[i]:Hide() end
	for i = t + 1, #B.texts do
		B.texts[i]:Hide()
		ns.LineMarks(B.texts[i], B.dchild, nil, 1)
	end
	for i = p + 1, #B.prizes do
		B.prizes[i].prize = nil
		B.prizes[i]:Hide()
	end
	-- (a page opened again is where you left it; one grown shorter is scrolled back into range)
	local at = B.dscroll:GetVerticalScroll()
	if B.reading ~= d.id then
		if B.reading then B.read[B.reading] = at end
		B.reading, at = d.id, B.read[d.id] or 0
	end
	B.dchild:SetHeight(max(1, y))
	B.ScrollTo(B.dscroll, y, at)
	B.right.foot:Anew()
	-- the buttons: as the game's own quest log enables them
	local routed = ns.QuestChosen and ns.QuestChosen(d.id)
	B.routeButton:SetText(routed and 'Stop Routing' or 'Route To Quest')
	B.routeButton:SetEnabled(ns.QuestRoute ~= nil)
	B.mineButton:SetEnabled(type(MyRoute) == 'table' and MyRoute.Add ~= nil and not Ask(MyRoute.Has, MyRoute, 'quest', d.id))
	B.abandonButton:SetEnabled(Ask(log.CanAbandonQuest, d.id) ~= false)
	local watched = B.Watched(d.id)
	B.trackButton.text:SetText(watched and Word('UNTRACK_QUEST_ABBREV', 'Untrack') or Word('TRACK_QUEST_ABBREV', 'Track'))
	B.trackButton:SetEnabled(watched ~= nil)
	B.shareButton:SetEnabled(Ask(log.IsPushableQuest, d.id) and true or false)
	for _, b in ipairs({ B.mineButton, B.trackButton, B.shareButton, B.abandonButton }) do b.wanted = true end
	B.shareButton.wanted = Ask(rawget(_G, 'IsInGroup')) and true or false
	ButtonsFit()
	if B.asking then
		B.askText:SetWidth(B.right.at.lw)
		B.askText:SetText(Question(d))
	end
	if PageFoot() then B.right.foot:Anew() end
	for _, b in ipairs({ B.routeButton, B.showButton, B.mineButton, B.trackButton, B.shareButton, B.abandonButton }) do b:SetShown(not B.asking and b.wanted ~= false) end
	Showing(B.askText, B.asking)
	B.yesButton:SetShown(B.asking and true or false)
	B.noButton:SetShown(B.asking and true or false)
end

-- The right page's buttons, and Abandon's question (apart from Build: Lua keeps a function to 60 upvalues).
local function BuildButtons()
	-- its buttons: the two used most, and under them as words the rest (Abandon at the far end, in red), under a rule; each
	-- says what it does when pointed at, and why it cannot be pressed when it cannot
	local function ButtonTip(self)
		if not self.tip then return end
		local name, line = self.tip(self)
		ns.Tip(self, 'ANCHOR_TOP', { name = name, lines = { line } })
	end
	local function Button(text, click, tip)
		local b = CreateFrame('Button', nil, B.right, 'UIPanelButtonTemplate')
		b:SetSize(100, BUTTON_H)
		b:SetText(text)
		B.Presses(b, click)
		b.tip = tip
		if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
		b:SetScript('OnEnter', ButtonTip)
		b:SetScript('OnLeave', B.Leave)
		ns.GlobeFit(b, 'tab')
		return b
	end
	-- (small words, in the ink of what can be pressed)
	local function Small(text, click, tip, ink)
		local b = CreateFrame('Button', nil, B.right)
		b.text = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		b.text:SetPoint('CENTER', b, 'CENTER', 0, 0)
		b.text:SetText(text)
		b.ink = ink or RUBRIC
		B.Presses(b, click)
		b.tip = tip
		if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
		b:SetScript('OnEnter', ButtonTip)
		b:SetScript('OnLeave', B.Leave)
		ns.Reach(b, 4)
		return b
	end
	local function Quest() return B.shown and B.shown.id end
	local function Grey(self, why) if self.IsEnabled and not self:IsEnabled() then return why end end
	B.trackButton = Small('Track', function()
		local id = Quest()
		if not id then return end
		B.Track(id)
	end, function(self)
		if B.Watched(Quest()) then return 'Untrack Quest', 'Takes it out of the quest tracker.' end
		return 'Track Quest', Grey(self, 'This client cannot say what the quest tracker shows.') or 'Shows it in the quest tracker.'
	end)
	B.shareButton = Small(Word('SHARE_QUEST_ABBREV', 'Share'), function() if Quest() then B.Share(Quest()) end end, function(self)
		return 'Share Quest', Grey(self, 'This quest cannot be shared.') or 'Offers it to the others in your group.'
	end)
	B.abandonButton = Small(Word('ABANDON_QUEST_ABBREV', 'Abandon'), function()
		B.asking = true
		B.Refresh()
	end, function(self) return 'Abandon Quest', Grey(self, 'This quest cannot be abandoned.') or 'Takes it out of your quest log. You are asked first.' end, WARNING)
	B.routeButton = Button('Route To Quest', function()
		if Quest() and ns.QuestRoute then ns.QuestRoute(Quest()) end
		B.Refresh()
	end, function(self)
		if ns.QuestChosen and ns.QuestChosen(Quest()) then return 'Stop Routing', 'Your route goes back to what it followed before.' end
		return 'Route To Quest', Grey(self, 'Needs Routes (Thread).') or 'Your route leads to this quest: where its objectives are, or where it is turned in.'
	end)
	B.showButton = Button('Show On Globe', function() if Quest() then B.ShowQuest(Quest()) end end,
		function() return 'Show On Globe', 'Closes the quest log and turns the globe to where this quest is done.' end)
	B.showButton:SetPoint('LEFT', B.routeButton, 'RIGHT', 6, 0)
	B.mineButton = Small('Add To My Route', function()
		local d = B.shown
		if d then B.AddStop('quest', d.id, d.title) end
		B.Refresh()
	end, function(self)
		local why = type(MyRoute) == 'table' and MyRoute.Add and 'This quest is already in My Route.' or 'Needs Routes (Thread).'
		return 'Add To My Route', Grey(self, why) or 'Adds it to My Route, the stops you set out yourself.'
	end)
	B.buttonRule = B.right:CreateTexture(nil, 'ARTWORK')
	B.buttonRule:SetTexture(PLAIN)
	B.buttonRule:SetVertexColor(RUBRIC[1], RUBRIC[2], RUBRIC[3], 0.5)
	B.buttonRule:SetHeight(1.2)
	-- Abandon asks first, on the page, where the buttons were
	B.askText = B.right:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
	B.askText:SetPoint('BOTTOMLEFT', B.right, 'BOTTOMLEFT', 0, BUTTON_H + 8)
	B.askText:SetPoint('RIGHT', B.right, 'RIGHT', 0, 0)
	B.askText:SetJustifyH('LEFT')
	B.askText:SetWordWrap(true)
	B.askText:Hide()
	B.yesButton = Button('Abandon It', function() if Quest() then Abandon(Quest()) end end)
	B.noButton = Button('Keep It', ns.QuestKeep)
	B.noButton:SetPoint('BOTTOMLEFT', B.right, 'BOTTOMLEFT', 0, 0)
	B.yesButton:SetPoint('LEFT', B.noButton, 'RIGHT', 4, 0)
	B.yesButton:Hide()
	B.noButton:Hide()
end

-- Whether it asks, and what Escape and a step back answer.
function ns.AbandonAsked() return B.asking and Open() and not B.chapter or false end
function ns.QuestKeep()
	B.asking = false
	B.Light(nil)
	B.Refresh()
end

-- The right page: its head, the overview and the portrait, the words that scroll, the buttons.
function B.BuildRight()
	-- the right page
	B.right = CreateFrame('Frame', nil, B.book)
	B.head = B.right:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
	B.head:SetPoint('TOPLEFT', B.right, 'TOPLEFT', 0, 0)
	B.head:SetJustifyH('LEFT')
	B.head:SetWordWrap(true)
	if B.head.SetMaxLines then B.head:SetMaxLines(2) end
	B.kinds = B.right:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	B.kinds:SetJustifyH('LEFT')
	B.kinds:SetWordWrap(false)
	B.emptyText = B.right:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
	B.emptyText:SetPoint('CENTER', B.right, 'CENTER', 0, 0)
	B.emptyText:SetText('Select a quest.')
	B.BuildMap()
	-- its words, that scroll
	B.dscroll = CreateFrame('ScrollFrame', nil, B.right, 'UIPanelScrollFrameTemplate')
	B.dchild = CreateFrame('Frame', nil, B.dscroll)
	B.dchild:SetSize(200, 1)
	B.dscroll:SetScrollChild(B.dchild)
	ns.GlobeFit(B.dscroll, 'scroll')
	B.right.foot = ns.PageFoot(B.dscroll, function() end)
	-- (one line of words, or a reward, that the edge cuts through is not drawn until all of it is in view; of a paragraph its whole lines are)
	function B.right.foot.Cut(top, foot)
		for _, fs in ipairs(B.texts) do
			local seen = ((fs.high or 0) > Room(26) and B.LinesSeen(fs, foot) or B.Whole(fs, top, foot)) and 1 or 0
			fs:SetAlpha(seen)
			for _, t in pairs(type(fs.marks) == 'table' and fs.marks or {}) do if type(t) == 'table' then t:SetAlpha(seen) end end
		end
		for _, b in ipairs(B.prizes) do b:SetAlpha(B.Whole(b, top, foot) and 1 or 0) end
	end
	BuildButtons()
	B.BuildLines()
	B.DETAIL_PARTS = { B.head, B.kinds, B.right.now, B.right.arrow, B.overview, B.overview.caption, B.portrait, B.portrait.turnin, B.portrait.taker, B.dscroll, B.routeButton, B.mineButton, B.showButton,
		B.abandonButton, B.trackButton, B.shareButton, B.buttonRule }
end

-- Laid out for the page's width and height; the head by what is written in it, at each drawing (Place).
function B.LayoutRight(lw, lh)
	-- the right page: title, the line under it, the overview and the portrait side by side, then the rest
	B.head:SetWidth(lw)
	B.right.read.text:SetText('Stop Reading')                    -- (the longer of the two)
	B.right.read:SetSize(ns.TextWide(B.right.read.text) + 4, Room(18))
	ns.QuestReadSays()
	B.kinds:SetWidth(lw - B.right.read:GetWidth() - 8)
	local ovW = floor(lw * 0.6)
	local ovH = floor(min(lh * 0.34, ovW * 0.72))
	B.overview:SetSize(ovW, ovH)
	B.right.now:SetWidth(lw)
	local side = lw - ovW - 10
	B.portrait:SetSize(side, ovH)
	B.portrait:SetPoint('TOPLEFT', B.overview, 'TOPRIGHT', 10, 0)
	B.right.at = { lw = lw, lh = lh, side = side, map = ovH }
	B.RingSize(min(side, ovH * 0.72))
	B.portrait.name:SetWidth(side)
	B.portrait.under:SetWidth(side)
	B.dscroll:ClearAllPoints()
	B.dscroll:SetPoint('TOPLEFT', B.right, 'TOPLEFT', 0, -ovH - Room(90))
	PageFoot()
	B.dchild:SetWidth(max(1, lw))
	for _, b in ipairs({ B.routeButton, B.showButton }) do b:SetSize((lw - 6) / 2, BUTTON_H) end
	B.routeButton:ClearAllPoints()
	B.routeButton:SetPoint('BOTTOMLEFT', B.right, 'BOTTOMLEFT', 0, WordsHigh() + 6)
	B.yesButton:SetSize((lw - 4) / 2, BUTTON_H)
	B.noButton:SetSize((lw - 4) / 2, BUTTON_H)
	ButtonsFit()
end

-- The words' sizes and ink, again where Text Size or Bolder Text has changed (what is written anew at each
-- drawing is set there).
local function Inks()
	Font(B.title, 'QuestTitleFont', 'GameFontNormalLarge')
	Font(B.head, 'QuestTitleFont', 'GameFontNormalLarge', 1.15)
	Font(B.kinds, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Font(B.overview.turnin, 'GameFontNormalHuge', 'GameFontNormalLarge')
	Font(B.overview.yards, 'GameFontNormalSmall', 'GameFontNormalSmall', 1)
	Ink(B.overview.yards, INK)
	Font(B.overview.caption, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Font(B.portrait.name, 'GameFontNormal', 'GameFontNormal', 1.05)
	Font(B.portrait.under, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.08)
	Font(B.portrait.turnin, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Font(B.countText, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Font(B.left.order.text, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Font(B.right.now, 'GameFontNormal', 'GameFontNormal', 1.08)
	Ink(B.left.order.text, RUBRIC)
	Font(B.right.read.text, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Ink(B.right.read.text, RUBRIC)
	Font(B.right.back.text, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Ink(B.right.back.text, RUBRIC)
	Ink(B.right.now, INK)
	Font(B.emptyText, 'GameFontHighlight', 'GameFontHighlight', 1.04)
	Font(B.overview.none, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Font(B.askText, 'GameFontHighlight', 'GameFontHighlight', 1.04)
	Ink(B.title, RUBRIC)
	Ink(B.portrait.turnin, RUBRIC)                               -- (what can be pressed is in the headings' ink)
	Ink(B.kinds, INK_SOFT)
	Ink(B.emptyText, INK_FADED)
	Ink(B.overview.none, INK_FADED)
	Ink(B.overview.caption, INK_SOFT)
	Ink(B.portrait.name, INK)
	Ink(B.portrait.under, INK_SOFT)
	Ink(B.askText, INK_RED)
	B.overview.turnin:SetTextColor(TURNIN[1], TURNIN[2], TURNIN[3])
	-- (yellow on paper: read by the dark line round it)
	local file, size = B.overview.turnin:GetFont()
	if file then B.overview.turnin:SetFont(file, size, 'OUTLINE') end
end

-- For the voice (Aloud.lua): the quest whose page is open; its number and its words, in short or the whole page;
-- and what the button beside them does now.
-- (where one page lies open at a time and it is the list: the list, line by line)
local function ListOpen() return Open() and B.one and B.side == 'list' end
function ns.QuestPageId()
	if ListOpen() then return 'list ' .. (B.chapter and B.chapter.key or 'quests') end
	return Open() and (B.chapter and B.ChapterPage() or not B.chapter and B.shown and B.shown.id) or nil
end
function ns.QuestWords(all)
	if all and ListOpen() then
		local out = { B.chapter and B.chapter.title or 'Quest Log' }
		for _, r in ipairs(B.chapter and B.pages.left.rows or B.rows) do
			if r:IsShown() then
				local right = r.right:GetText() or ''
				out[#out + 1] = (r.row and r.row.text or r.text:GetText() or '') .. (right ~= '' and ', ' .. right or '')
			end
		end
		return ns.QuestPageId(), ns.Sentences(out), out[1]
	end
	if Open() and B.chapter then return B.ChapterPage(), ns.Sentences(B.ChapterWords(all)), B.chapter.title end
	if not (Open() and B.shown) then return nil end
	local out = { B.head:GetText() or '', B.kinds:GetText() or '', B.right.now:GetText() or '' }
	for _, words in ipairs(all and B.right.say or {}) do out[#out + 1] = words end
	return B.shown.id, ns.Sentences(out), 'Quest Log'
end
function ns.QuestReadSays()
	if B.pages.right then B.pages.right.read.text:SetText(ns.Reading() and 'Stop Reading' or 'Read Aloud') end
	if B.right and B.right.read then B.right.read.text:SetText(ns.Reading() and 'Stop Reading' or 'Read Aloud') end
end

-- For the other parts of the book.
B.DrawDetails, B.Inks = DrawDetails, Inks
