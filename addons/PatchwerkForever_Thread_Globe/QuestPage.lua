-- Globe (Thread): a quest by its name: a page for each, yours or not, done or still to come (LorePage.lua's pages).
--
--     The Zhevra
--     Level 13, from level 9
--     From Sergra Darkthorn            40 yards east     who gives it, and who takes it
--     What It Asks
--     Zhevra Hooves                    300 yards south   each thing, with its own page
--     What It Leads To
--     Prowlers of the Barrens          level 15          the next, and how long the chain goes on
--
-- Found by its name in Find A Place, and behind every list of quests. All of it is QuestieDB's.
local _, ns = ...
if not (ns.linked and ns.LorePages and ns.QuestAfter and ns.FindPage) then return end
local G, Marks = ns.G, ns.Marks
local db = ns.Base.QuestDB
local Get = db.Get
local GREY = ns.SOFT

local EACH, DEEP = 6, 40              -- quests named of each part; steps of a chain looked at
local REACH = 0.004

local function Name(id) return Get('Quest', id, 'name') end
local function Level(id)
	local level = Get('Quest', id, 'questLevel')
	return type(level) == 'number' and level > 0 and level or nil
end
function ns.QuestOpen(id) ns.LoreOpen('Quest', { id }, Name(id) or 'Quest') end

-- Who gives it or takes it: { name, kind, id, p, map, x, y }; the nearest, or nil.
local function Who(id, field)
	local by, best = Get('Quest', id, field) or {}, nil
	for slot, kind in ipairs({ 'Npc', 'Object' }) do
		local ids = {}
		for _, one in ipairs(type(by[slot]) == 'table' and by[slot] or {}) do if kind == 'Object' or db.Friendly(one) then ids[#ids + 1] = one end end
		for _, one in ipairs(ids) do
			local spot, yards = ns.LoreNearest(kind, { one })
			local inside = not spot and ns.LoreInside(kind, { one }) or nil
			local off = yards or spot and 1e6 or 1e7
			if not best or off < best.off then
				best = { kind = kind, id = one, name = Get(kind, one, 'name') or '', off = off, inside = inside, p = spot and Marks.Where(spot[1], spot[2], spot[3]) or inside and inside.p }
			end
		end
	end
	return best
end
ns.QuestWho = Who
-- Where a quest can be taken again, in words: from whom and how far; or that it began with an item; nil where that is not known.
function ns.QuestAgain(id)
	local who = Who(id, 'startedBy')
	if who and who.name ~= '' then
		local far = ns.QuestFar(who.p)
		return 'It can be taken again from ' .. who.name .. (far == 'you are here' and ', here' or far ~= '' and ', ' .. far or '') .. '.'
	end
	local by = Get('Quest', id, 'startedBy')
	local item = type(by) == 'table' and type(by[3]) == 'table' and by[3][1]
	return item and ('It began with an item%s: without that it cannot be taken again.'):format(Get('Item', item, 'name') and ', ' .. Get('Item', item, 'name') or '') or nil
end
-- How far a place is, or in which zone on another continent.
local function Far(p)
	if not p then return '' end
	local far, yards = ns.AwayFrom(p)
	if yards then return far end
	local zone = select(2, G.ZoneAt(p))
	return zone and 'in ' .. G.ZoneName(zone) or ''
end
ns.QuestFar = Far

---------------------------------------------------------------------------
-- What comes after it, and what before
---------------------------------------------------------------------------
-- The quests it opens for you, by level.
function ns.QuestNext(id)
	local out = {}
	for _, q in ipairs(ns.QuestAfter(id) or {}) do if Name(q) and ns.QuestForMe(q) then out[#out + 1] = q end end
	table.sort(out, function(a, b)
		local la, lb = Level(a) or 0, Level(b) or 0
		if la ~= lb then return la < lb end
		return a < b
	end)
	return out
end
-- The whole of it: how many more there are after the next ones, and the last of them (only where it is one).
function ns.QuestChain(id)
	local now, seen, steps, n, last, ends = ns.QuestNext(id), { [id] = true }, 0, 0, nil, 0
	while #now > 0 and steps < DEEP do
		local more = {}
		for _, q in ipairs(now) do
			if not seen[q] then
				seen[q], n = true, n + 1
				local after = ns.QuestNext(q)
				if #after == 0 then last, ends = q, ends + 1 end
				for _, to in ipairs(after) do if not seen[to] then more[#more + 1] = to end end
			end
		end
		now, steps = more, steps + 1
	end
	return n, ends == 1 and #now == 0 and last or nil
end
-- Its place in the tale, for the quest log's page: { before = (the one it follows), past = (how many came before it), after =
-- (the next ones), more = (how many follow in all), last = (the last of them, where it is one), one = (no branches in it) };
-- nil where it stands by itself.
local function Tale(id)
	local tale = { after = ns.QuestNext(id), past = 0, one = true }
	local seen, now = { [id] = true }, id
	while now and tale.past < DEEP do
		local any, all = {}, {}
		for _, q in ipairs(Get('Quest', now, 'preQuestSingle') or {}) do if Name(q) and ns.QuestForMe(q) and not seen[q] then any[#any + 1] = q end end
		for _, q in ipairs(Get('Quest', now, 'preQuestGroup') or {}) do if Name(q) and ns.QuestForMe(q) and not seen[q] then all[#all + 1] = q end end
		local from = #any > 0 and any or all
		-- (of several, one you have done)
		local to = from[1]
		for _, q in ipairs(from) do if db.Done(q) then to = q break end end
		if #any + #all > 1 then tale.one = false end
		if to then
			seen[to], tale.past = true, tale.past + 1
			tale.before = tale.before or to
			if #ns.QuestNext(to) > 1 then tale.one = false end
		end
		now = to
	end
	tale.more, tale.last = ns.QuestChain(id)
	local at, steps = id, 0
	while tale.one and at and steps <= DEEP do
		local after = ns.QuestNext(at)
		if #after > 1 then tale.one = false end
		at, steps = after[1], steps + 1
	end
	return (tale.before or tale.after[1]) and tale or nil
end
-- (the last one asked for is kept: the open page is drawn again every few seconds)
local told = {}
for _, event in ipairs({ 'QUEST_TURNED_IN', 'PLAYER_LEVEL_UP' }) do ns.Marks.On(event, function() told = {} end) end
function ns.QuestTale(id)
	if not ns.LoreKnown() then return nil end
	if told.id == id then return told.tale end
	local tale = Tale(id)
	if ns.QuestAfter(id) then told = { id = id, tale = tale } end
	return tale
end
-- What must be done before it and is not: a list, and whether one of them is enough.
function ns.QuestNeeds(id)
	local single, out = Get('Quest', id, 'preQuestSingle') or {}, {}
	local any = #single == 0
	for _, q in ipairs(single) do any = any or db.Done(q) end
	if not any then
		for _, q in ipairs(single) do if Name(q) and ns.QuestForMe(q) then out[#out + 1] = q end end
		if #out > 0 then return out, #out > 1 end
	end
	for _, q in ipairs(Get('Quest', id, 'preQuestGroup') or {}) do if Name(q) and not db.Done(q) then out[#out + 1] = q end end
	return out, false
end

-- A quest as a line: pressed, its page.
local function Line(id)
	local done, level = db.Done(id), Level(id)
	return { icon = done and 'done' or db.InLog(id) and 'badge' or 'bang', key = id, text = Name(id) .. (done and GREY:format(', done') or db.InLog(id) and GREY:format(', yours') or ''), far = level and ('level %d'):format(level) or '',
		does = 'open its page', click = function() ns.QuestOpen(id) end }
end
local function Some(add, title, ids)
	if #ids == 0 then return end
	add({ head = true, text = title })
	for i = 1, math.min(EACH, #ids) do add(Line(ids[i])) end
	if #ids > EACH then add({ text = GREY:format(('and %d more'):format(#ids - EACH)) }) end
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------
local ICON = { 'dead', 'place', 'chest', 'dead', 'pin' }
local KIND = { 'Npc', 'Object', 'Item', 'Npc' }
-- "Level 13, from level 9", red where you are not there yet; plain: without colours, and whether it is done left out.
local function Says(id, plain)
	local level, need, me = Level(id), Get('Quest', id, 'requiredLevel'), ns.MyLevel()
	local words = { level and ('Level %d'):format(level) or 'For every level' }
	if type(need) == 'number' and need > 1 then words[2] = me and need > me and not plain and ('|cffff7a5cfrom level %d|r'):format(need) or ('from level %d'):format(need) end
	local dungeon = ns.DungeonOfArea(Get('Quest', id, 'zoneOrSort'))
	words[#words + 1] = dungeon and 'in ' .. ns.InsideMapOf(dungeon).name or ns.QuestKind(id) == 'group' and 'for a group' or nil
	return table.concat(words, ', ') .. (not plain and db.Done(id) and GREY:format(', done') or '')
end
ns.QuestSays = Says
-- What the quest says it wants, in a line of its tooltip.
local function Aim(id)
	local text = Get('Quest', id, 'objectivesText')
	text = type(text) == 'table' and table.concat(text, ' ') or text
	return type(text) == 'string' and text ~= '' and { text } or nil
end
local function Person(add, who, words, kind)
	if not who then return end
	add({ icon = kind, text = words .. who.name .. (who.inside and GREY:format(', in ' .. who.inside.name) or ''), key = kind .. who.id, far = Far(who.p), does = who.p and 'show it on the globe' or nil, click = who.p and function()
		ns.GoToPlace({ name = who.name, kind = kind == 'bang' and 'Gives A Quest' or 'Takes A Quest', p = who.p, reach = REACH }, true)
	end or nil })
end
local PARTS = {}                      -- what the parts below put between what it asks and what it leads to: functions of add, id
function ns.LorePages.Quest(page, add)
	local id = page.ids[1]
	add({ text = Says(id), tip = Aim(id) })
	if db.InLog(id) then add({ icon = 'badge', text = 'Open It In The Quest Log', does = 'open the book at its page', click = function() ns.QuestDetails(id) end }) end
	local from, to = Who(id, 'startedBy'), Who(id, 'finishedBy')
	Person(add, from, 'From ', 'bang')
	if to and not (from and to.kind == from.kind and to.id == from.id) then Person(add, to, 'To ', 'ask') end
	if ns.QuestRoutes(id) then add({ icon = 'next', text = 'Add It To My Route', does = 'put it at the end of My Route', click = function() ns.QuestToRoute(id) end }) end
	for i, o in ipairs(db.Objectives(id)) do
		if i == 1 then add({ head = true, text = 'What It Asks' }) end
		if i <= EACH and o.name then
			local kind, far = KIND[o.slot], nil
			if o.spots[1] and o.slot ~= 3 then
				local near, yards = o.spots[1], nil
				if kind and o.slot ~= 4 then near, yards = ns.LoreNearest(kind, { o.id }) end
				far = near and (yards or o.slot >= 4) and Far(Marks.Where(near[1], near[2], near[3])) or near and Far(Marks.Where(near[1], near[2], near[3])) or nil
			end
			local open = kind and o.slot ~= 4 and Get(kind, o.id, 'name') ~= nil
			add({ icon = ICON[o.slot], text = o.name, far = far or '', does = open and 'open its page' or nil, click = open and function() ns.LoreOpen(kind, { o.id }, o.name) end or nil })
		end
	end
	for _, Part in ipairs(PARTS) do Part(add, id) end
	if not db.Done(id) then
		local needs, one = ns.QuestNeeds(id)
		Some(add, one and 'After One Of These' or 'After', needs)
	end
	if not ns.QuestAfter(id) then return add({ text = GREY:format('What it leads to is being read ...') }) end
	local first = ns.QuestNext(id)
	Some(add, 'What It Leads To', first)
	local n, last = ns.QuestChain(id)
	if n > #first then
		add({ icon = 'next', text = ns.Count(n - #first, 'Then 1 more', 'Then %d more') .. (last and ', the last: ' .. Name(last) or ''), does = last and 'open the page of the last' or nil, click = last and function() ns.QuestOpen(last) end or nil })
	end
end

-- Found by its name (Lore.lua).
ns.LoreKinds[#ns.LoreKinds + 1] = { kind = 'Quest', name = 'Quest',
	There = function(id)
		local by = Get('Quest', id, 'startedBy')
		return type(by) == 'table' and next(by) ~= nil and ns.QuestForMe(id) and not db.InLog(id)
	end,
	Words = function(id) return (Level(id) and ('quest, level %d'):format(Level(id)) or 'quest') .. (db.Done(id) and ', done' or '') end }

---------------------------------------------------------------------------
-- What it gives
---------------------------------------------------------------------------
-- The items know which quests give them, so every item is asked once, a few each frame, when the first page is open.
local AT_ONCE = 500
local gives, reading                  -- { [quest] = { items } }; { ids, at }
local wanted = false
ns.GlobeOn('frame', function()
	if gives or not wanted or not db:Ready() then return end
	reading = reading or { ids = db.Ids('Item'), at = 0, by = {} }
	for i = reading.at + 1, math.min(#reading.ids, reading.at + AT_ONCE) do
		for _, quest in ipairs(Get('Item', reading.ids[i], 'questRewards') or {}) do
			local list = reading.by[quest] or {}
			reading.by[quest] = list
			list[#list + 1] = reading.ids[i]
		end
	end
	reading.at = reading.at + AT_ONCE
	if reading.at >= #reading.ids then
		gives, reading = reading.by, nil
		ns.HereStale()
		if ns.Book then ns.Book.Stale() end
	end
end)
-- Where each kind of thing is worn: the game's numbers of the places.
local WORN = { INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 },
	INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
	INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 } }
local Instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
-- An item as it is to you: { id, name, icon, can (you can use it), level (its item level), yours (that of the worst you wear there; 0: nothing) }.
local function Prize(id)
	local one = { id = id, name = Get('Item', id, 'name'), level = Get('Item', id, 'itemLevel') or 0 }
	if type(Instant) == 'function' then
		local ok, _, _, _, place, icon = pcall(Instant, id)
		one.icon = ok and icon or nil
		for _, slot in ipairs(ok and WORN[place or ''] or {}) do
			local worn = ns.NumberOf(ns.Ask(GetInventoryItemID, 'player', slot))
			one.yours = math.min(one.yours or 1e6, worn and Get('Item', worn, 'itemLevel') or 0)
		end
	end
	local need = Get('Item', id, 'requiredLevel')
	one.need = type(need) == 'number' and need > (ns.MyLevel() or need) and need or nil
	local can = C_PlayerInfo and ns.Ask(C_PlayerInfo.CanUseItem, id)
	one.can = one.need ~= nil or ns.Plain(can) and can ~= false
	return one
end
ns.PrizeFor = Prize
-- What a quest gives: its experience, and its items as they are to you, those for you first (nil while that is read).
function ns.QuestGives(id)
	wanted = true
	local out = {}
	for _, item in ipairs(gives and gives[id] or {}) do out[#out + 1] = Prize(item) end
	table.sort(out, function(a, b)
		if a.can ~= b.can then return a.can end
		if (a.yours ~= nil) ~= (b.yours ~= nil) then return a.yours ~= nil end
		return a.name < b.name
	end)
	return ns.QuestXP(id), gives and out
end
-- 'from level 20', 'item level 24, yours 18'
function ns.PrizeWords(one)
	return not one.can and 'not for you' or one.need and ('from level %d'):format(one.need) or one.yours and (one.yours > 0 and ('item level %d, yours %d'):format(one.level, one.yours) or 'you wear nothing there') or nil
end
PARTS[1] = function(add, id)
	local xp, out = ns.QuestGives(id)
	out = out or {}
	if xp < 1 and #out == 0 and gives then return end
	add({ head = true, text = 'What It Gives' })
	if xp >= 1 then add({ icon = 'badge', text = ('%s experience'):format(ns.Grouped(math.floor(xp / 10 + 0.5) * 10)) }) end
	for _, one in ipairs(out) do
		local words = ns.PrizeWords(one)
		words = words and ', ' .. words or ''
		add({ icon = 'chest', file = one.icon, key = one.id, text = (one.can and one.name or GREY:format(one.name)) .. GREY:format(words), does = 'open its page', click = function() ns.LoreOpen('Item', { one.id }, one.name) end })
	end
	if not gives then add({ text = GREY:format('The rest is being read ...') }) end
end
