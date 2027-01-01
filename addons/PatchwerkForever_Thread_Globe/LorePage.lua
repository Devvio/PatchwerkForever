-- Globe (Thread): the page of what was looked up (Lore.lua), in What Is Here's panel.
--
--     Copper Ore
--     Gathered From                             an item: every way to have it, the surest first
--     Copper Vein           300 yards south     (of several of a name the nearest)
--     Dropped By
--     Kobold Miner, 6-7     in Elwynn Forest
--
-- A line goes to what it names, or opens the page of it; the page before is a press away. All of it is QuestieDB's.
local _, ns = ...
if not (ns.linked and ns.HereShow and ns.LoreKinds) then return end
local G, Marks = ns.G, ns.Marks
local db = ns.Base.QuestDB
local Get = db.Get
local GREY = ns.SOFT

local EACH = 6                        -- of each way to have an item, so many are named
local WEIGHED = 60                    -- of many that drop one, so many are looked at for the nearest: those nearest your level
local OFTEN = 100                     -- what more than so many drop, and nobody knows how often, is not what one goes to them for
local REACH = 0.004

local Open, ByZone
-- The line that marks all its places on the globe, or puts them away again (LoreShown.lua).
local function ShowAll(page, groups)
	local on, n = ns.LoreShows()
	on = on == page.name
	return { icon = 'ring', tint = { 1.00, 0.62, 0.16 }, text = on and 'Show Them No Longer' or 'Show Them All', far = on and ns.PlacesSaid(n) or '',
		does = on and 'take its places off the globe' or 'mark every place of it on the globe', click = function()
			if on then ns.LoreShow(nil) else
				ns.LoreShow(page.name, groups, function() Open(page.kind, page.ids, page.name) end)
				-- (and so far out that those of the nearest zone are in the picture)
				local zone = not (ns.FlatOn and ns.FlatOn()) and ByZone(groups[1].kind, groups[1].ids)[1]
				if zone and G.look.r > G.FitRadius(zone.reach) then
					ns.UndoLook()
					G.GlideTo(zone.p, G.FitRadius(zone.reach))
				end
			end
			ns.HereFresh()
		end }
end

local stack = {}                     -- the pages gone through: { kind, ids, name }, the one shown last
local PAGE = { flat = false }

local from                            -- the list its first page was opened from
-- fresh: looked up anew, with no page before it.
function Open(kind, ids, name, light, fresh)
	if fresh or ns.HereShowing() ~= PAGE then
		stack = {}
		-- (opened out of another list: the way back leads there)
		from = not fresh and not ns.ListOn() and ns.HereShowing() or nil
	end
	-- (one that was gone through already: back to it, and not once more)
	local was
	for i, page in ipairs(stack) do if page.kind == kind and page.ids[1] == ids[1] then was = i break end end
	for i = #stack, (was or #stack) + 1, -1 do stack[i] = nil end
	if not was then stack[#stack + 1] = { kind = kind, ids = ids, name = name } end
	ns.HereShow(PAGE, light or ns.Using() ~= 'mouse' or nil)
end
ns.LoreOpen = Open

function PAGE.title() return stack[#stack] and stack[#stack].name or '' end

---------------------------------------------------------------------------
-- An item
---------------------------------------------------------------------------
-- Of a list of a kind, those that are somewhere, one for each name, the nearest first: { { name, ids, spot, yards }, ... },
-- and how many names there are. Right: which of them count (none: all).
local function Nearest(kind, list, Right)
	local byName, out = {}, {}
	for _, id in ipairs(list) do
		local name = Get(kind, id, 'name')
		if name and (not Right or Right(id)) then
			local one = byName[name]
			if not one then
				one = { name = name, ids = {} }
				byName[name], out[#out + 1] = one, one
			end
			one.ids[#one.ids + 1] = id
		end
	end
	for i = #out, 1, -1 do
		local one = out[i]
		one.spot, one.yards = ns.LoreNearest(kind, one.ids)
		one.inside = not one.spot and ns.LoreInside(kind, one.ids) or nil
		if not (one.spot or one.inside) then table.remove(out, i) end
	end
	-- (the nearest first; then those on the other continent, and those in a dungeon)
	local function Off(one) return one.yards or one.spot and 1e6 or 1e7 end
	table.sort(out, function(a, b)
		if Off(a) ~= Off(b) then return Off(a) < Off(b) end
		return a.name < b.name
	end)
	return out
end

-- Where a found one is, in words: how far, or in which zone.
local function Far(one)
	if one.inside then
		one.p = one.inside.p
		return 'in ' .. one.inside.name
	end
	one.p = one.p or Marks.Where(one.spot[1], one.spot[2], one.spot[3])
	if one.yards then return (ns.AwayFrom(one.p)) end
	local _, zone = G.ZoneAt(one.p)
	return zone and 'in ' .. G.ZoneName(zone) or ''
end
local function Show(one, kind)
	return function()
		if one.p then return ns.GoToPlace({ name = one.name, kind = kind, p = one.p, reach = REACH, dungeon = one.inside and one.inside.dungeon }) end
		if one.inside and one.inside.dungeon then ns.InsideOpen(one.inside.dungeon) end
	end
end

local function Line(one, kind, icon, words)
	local far = Far(one)
	return { icon = icon, text = one.name .. (words and GREY:format(', ' .. words) or ''), far = far, key = one.name, name = one.name, p = one.p, kind = kind,
		does = 'show it on the globe', click = Show(one, kind) }
end

-- Whether a thing has a word of an item's name in its own (Copper Vein and Copper Ore).
function ns.NamedFor(id, name)
	name = name:lower()
	for word in (Get('Item', id, 'name') or ''):lower():gmatch('%a%a%a+') do if name:find(word, 1, true) then return true end end
	return false
end

local WAYS = {}
function WAYS.vendors(add, list)
	local near = Nearest('Npc', list, db.Friendly)
	if #near == 0 then return end
	add({ head = true, text = 'Sold By' })
	for i = 1, math.min(EACH, #near) do add(Line(near[i], 'Merchant', 'shop', Get('Npc', near[i].ids[1], 'subName'))) end
	return #near - EACH
end
function WAYS.objectDrops(add, list, id)
	local near = Nearest('Object', list)
	if #near == 0 then return end
	-- (a vein of copper before a chest with some in it: one that has a word of the item's name)
	local own = {}
	for i, one in ipairs(near) do one.at, own[one] = i, ns.NamedFor(id, one.name) end
	table.sort(near, function(a, b)
		if own[a] ~= own[b] then return own[a] end
		return a.at < b.at
	end)
	add({ head = true, text = 'Gathered Or Found In' })
	for i = 1, math.min(EACH, #near) do add(Line(near[i], 'Found There', 'place')) end
	return #near - EACH
end
function WAYS.npcDrops(add, _, id)
	local me, all = ns.MyLevel() or 1, db.ItemDrops(id)
	local rate, list = {}, {}
	for _, one in ipairs(all) do rate[one.npc], list[#list + 1] = one.rate, one.npc end
	-- (hundreds drop some things: those with a known chance, then those nearest your level, are looked at)
	local off = {}
	for _, npc in ipairs(list) do off[npc] = (rate[npc] and 0 or 100) + math.abs((Get('Npc', npc, 'maxLevel') or 0) - me) end
	table.sort(list, function(a, b) if off[a] ~= off[b] then return off[a] < off[b] end return a < b end)
	local all_of = #list
	for i = #list, WEIGHED + 1, -1 do list[i] = nil end
	local near = Nearest('Npc', list)
	if #near == 0 then return end
	add({ head = true, text = next(rate) and 'Dropped By' or all_of > OFTEN and 'Now And Then Dropped By' or 'Dropped By' })
	for i = 1, math.min(EACH, #near) do
		local npc = near[i].ids[1]
		local words = ns.CreatureWords(npc) .. (rate[npc] and (', %s%%'):format(rate[npc] < 1 and ('%.1f'):format(rate[npc]) or ('%.0f'):format(rate[npc])) or '')
		add(Line(near[i], 'Creature', 'dead', words))
	end
	return math.max(#near, all_of > WEIGHED and all_of or 0) - EACH
end
function WAYS.questRewards(add, list)
	local n = 0
	for _, quest in ipairs(list) do
		local name = Get('Quest', quest, 'name')
		if name and ns.QuestForMe(quest) then
			if n == 0 then add({ head = true, text = 'From A Quest' }) end
			n = n + 1
			if n <= EACH then
				local map, x, y = db.Place(quest, 'giver')
				local level, done = Get('Quest', quest, 'questLevel'), db.Done(quest)
				local one = { name = name, spot = map and { map, x, y }, yards = nil }
				if map then
					one.p = Marks.Where(map, x, y)
					local c = G.MyPlace()
					one.yards = c and G.continents[map] == c and 1 or nil
				end
				add({ icon = done and 'done' or 'bang', text = name .. GREY:format(done and ', done' or level and level > 0 and (', level %d'):format(level) or ''), key = name, far = one.p and Far(one) or '',
					p = one.p, does = one.p and 'show who gives it on the globe' or nil, click = one.p and Show(one, 'Quest To Pick Up') or nil })
			end
		end
	end
	return n > 0 and n - EACH or nil
end
function WAYS.itemDrops(add, list)
	local n = 0
	for _, item in ipairs(list) do
		local name = Get('Item', item, 'name')
		if name and #ns.ItemWays(item) > 0 then
			if n == 0 then add({ head = true, text = 'Inside' }) end
			n = n + 1
			if n <= EACH then add({ icon = 'chest', text = name, does = 'see where that is had', click = function() Open('Item', { item }, name) end }) end
		end
	end
	return n > 0 and n - EACH or nil
end

-- What it is, how many you carry, and which of your quests ask for it.
local KIND = { [0] = 'to use up', [1] = 'bag', [2] = 'weapon', [4] = 'armour', [5] = 'reagent', [6] = 'ammunition', [7] = 'for a trade', [9] = 'recipe', [12] = 'for a quest', [13] = 'key' }
local Instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
local Carried = C_Item and C_Item.GetItemCount or GetItemCount
local function About(id, add)
	local words, needs = { KIND[Get('Item', id, 'class') or -1] }, Get('Item', id, 'requiredLevel')
	if needs and needs > 1 then words[#words + 1] = needs > (ns.MyLevel() or needs) and ('|cffff7a5cneeds level %d|r'):format(needs) or ('needs level %d'):format(needs) end
	local have = ns.NumberOf(ns.Ask(Carried, id, true)) or 0       -- (true: with the bank's, as it was last seen)
	words[#words + 1] = have > 0 and ns.Count(have, 'you have 1', 'you have %d') or nil
	local _, _, _, icon
	if type(Instant) == 'function' then
		local ok, _, _, _, _, file = pcall(Instant, id)
		icon = ok and file or nil
	end
	local line = table.concat(words, ', ')
	if line ~= '' or icon then add({ icon = 'place', file = icon, text = line ~= '' and line:gsub('^%l', string.upper) or Get('Item', id, 'name') }) end
	local n = 0
	for _, quest in ipairs(ns.QuestPlaces()) do
		for _, o in ipairs(not quest.done and db.Objectives(quest.id) or {}) do
			if o.slot == 3 and o.id == id then
				n = n + 1
				if n == 1 then add({ head = true, text = 'Wanted For' }) end
				add(ns.QuestLine(quest))
			end
		end
	end
end

-- What of an item's is worth marking on the land: the veins and herbs it is named for, else whatever it is found in; and who
-- drops it, where that is known to be worth the while.
local function Marked(id)
	local groups, own, all_of = {}, {}, Get('Item', id, 'objectDrops') or {}
	for _, object in ipairs(all_of) do if ns.NamedFor(id, Get('Object', object, 'name') or '') then own[#own + 1] = object end end
	if #own == 0 then own = all_of end
	if #own > 0 then groups[1] = { kind = 'Object', ids = own } end
	local drop = {}
	for _, one in ipairs(db.ItemDrops(id)) do if one.rate and one.rate >= 5 then drop[#drop + 1] = one.npc end end
	if #drop == 0 and #groups == 0 and #(Get('Item', id, 'npcDrops') or {}) <= OFTEN then drop = Get('Item', id, 'npcDrops') or {} end
	if #drop > 0 then groups[#groups + 1] = { kind = 'Npc', ids = drop } end
	for i = #groups, 1, -1 do if not ns.LoreNearest(groups[i].kind, groups[i].ids) then table.remove(groups, i) end end
	return groups
end

local function Item(page, add)
	local any
	local id = page.ids[1]
	About(id, add)
	local groups = Marked(id)
	if #groups > 0 then add(ShowAll(page, groups)) end
	for _, way in ipairs(ns.ItemWays(id)) do
		local more = WAYS[way.what](add, way.list, id)
		any = any or more ~= nil
		if more and more > 0 then add({ text = GREY:format(('and %d more'):format(more)) }) end
	end
	-- (cloth and the like is dropped by nearly all of a kind, and QuestieDB lists nobody)
	if Get('Item', id, 'class') == 7 and not Get('Item', id, 'npcDrops') then add({ text = GREY:format('Creatures may drop it too: nobody lists which.'), apart = true }) end
	if not any then add({ text = GREY:format(Get('Item', id, 'questRewards') and 'Only from quests that are not for you.' or 'Nobody has told where it is had.') }) end
end

---------------------------------------------------------------------------
-- A creature, or a thing that stands about
---------------------------------------------------------------------------
-- Its places by zone, the nearest zone first: { { name, n, p (their middle), reach }, ... }.
function ByZone(kind, ids)
	local byZone, out = {}, {}
	local _, me = G.MyPlace()
	for _, spot in ipairs(ns.LoreSpots(kind, ids)) do
		local p = Marks.Where(spot[1], spot[2], spot[3])
		if p then
			local _, zone = G.ZoneAt(p)
			local key = zone or spot[1]
			local one = byZone[key]
			if not one then
				one = { name = zone and G.ZoneName(zone) or 'Elsewhere', n = 0, all = {}, near = -1 }
				byZone[key], out[#out + 1] = one, one
			end
			one.n = one.n + 1
			one.all[one.n] = p
			one.near = math.max(one.near, me and G.Dot(me, p) or 0)
		end
	end
	for _, one in ipairs(out) do
		local x, y, z = 0, 0, 0
		for _, p in ipairs(one.all) do x, y, z = x + p[1], y + p[2], z + p[3] end
		local d = math.sqrt(x * x + y * y + z * z)
		one.p, one.reach = { x / d, y / d, z / d }, REACH
		for _, p in ipairs(one.all) do one.reach = math.max(one.reach, math.acos(math.min(1, G.Dot(one.p, p))) * 1.15) end
	end
	table.sort(out, function(a, b) return a.near > b.near end)
	return out
end

local function Places(page, add)
	local grows = page.kind == 'Object' and ns.GrowOf and ns.GrowOf(page.ids)
	if grows then
		local colour, words = ns.GrowSays(grows)
		if words then add({ text = colour:format(words) }) end
	end
	local spot, yards = ns.LoreNearest(page.kind, page.ids)
	local inside = ns.LoreInside(page.kind, page.ids)
	local function Inside()
		if not inside then return end
		add({ icon = 'door', text = 'Inside ' .. inside.name, far = inside.p and (ns.AwayFrom(inside.p)) or '', does = inside.p and 'show its door on the globe' or inside.dungeon and 'open its map' or nil,
			click = (inside.p or inside.dungeon) and Show({ name = inside.name, p = inside.p, inside = inside }, 'Dungeon') or nil })
	end
	if not spot then
		Inside()
		if not inside then add({ text = GREY:format('Nobody has told where it stands.') }) end
		return
	end
	local near = { name = page.name, spot = spot, yards = yards }
	local far = Far(near)
	add({ icon = 'pin', text = 'The Nearest', far = far, does = 'show it on the globe', click = Show(near, page.kind == 'Npc' and 'Creature' or 'Object') })
	add(ShowAll(page, { { kind = page.kind, ids = page.ids } }))
	add({ head = true, text = 'Where It Is' })
	for i, one in ipairs(ByZone(page.kind, page.ids)) do
		if i <= EACH then
			add({ icon = 'place', text = one.name, key = one.name, far = ns.PlacesSaid(one.n), does = 'show all of them there', click = function()
				ns.UndoLook()
				G.GlideTo(one.p, G.FitRadius(one.reach))
			end })
		end
	end
	Inside()
end

-- Your quests that want it: one of these numbers killed, used or carrying what is asked for.
local function WantedFor(kind, ids)
	local is, out = {}, {}
	for _, id in ipairs(ids) do is[id] = true end
	for _, quest in ipairs(ns.QuestPlaces()) do
		if not quest.done then
			for _, o in ipairs(db.Objectives(quest.id)) do
				local hit = (kind == 'Npc' and o.slot == 1 or kind == 'Object' and o.slot == 2) and is[o.id]
				for _, from in ipairs(not hit and o.slot == 3 and Get('Item', o.id, kind == 'Npc' and 'npcDrops' or 'objectDrops') or {}) do hit = hit or is[from] end
				if hit then
					out[#out + 1] = quest
					break
				end
			end
		end
	end
	return out
end

-- The quests it has: to pick up now or later, and those already done (grey).
local function Gives(ids, add)
	local n, seen = 0, {}
	for _, id in ipairs(ids) do
		for _, quest in ipairs(Get('Npc', id, 'questStarts') or {}) do
			local name = Get('Quest', quest, 'name')
			if name and not seen[quest] and ns.QuestForMe(quest) then
				seen[quest] = true
				if n == 0 then add({ head = true, text = 'Quests It Has' }) end
				n = n + 1
				if n <= EACH then
					local done, level = db.Done(quest), Get('Quest', quest, 'questLevel')
					add({ icon = done and 'done' or 'bang', text = done and GREY:format(name .. ', done') or name, far = level and level > 0 and ('level %d'):format(level) or '' })
				end
			end
		end
	end
	if n > EACH then add({ text = GREY:format(('and %d more'):format(n - EACH)) }) end
end

-- What a creature is to you, in a sentence.
local function Says(id)
	local me, low, high = ns.MyLevel(), Get('Npc', id, 'minLevel'), Get('Npc', id, 'maxLevel')
	local rank = ns.CreatureRank(id)
	local trade = Get('Npc', id, 'subName')
	local to = Get('Npc', id, 'friendlyToFaction')
	-- (to both sides and with no work to do: an animal that lets you be until it is struck)
	-- (a great one that both sides may talk to is on neither's)
	if to == 'AH' and rank == 'boss' then to = nil end
	local calm = to == 'AH' and (Get('Npc', id, 'npcFlags') or 0) == 0 and not (type(trade) == 'string' and trade ~= '')
	local so = type(to) == 'string' and not calm and (db.Friendly(id) and 'on your side' or 'of the other side')
		or (rank and rank ~= 'rare') and (me and high and me >= high + 8 and 'elite, but far below you' or 'more than one player can take on')
		or me and low and (low > me + 3 and 'too strong for you' or high < me - 8 and 'no match for you' or nil)
	if calm then so = (so and so .. ', ' or '') .. 'lets you be' end
	local words = (type(trade) == 'string' and trade ~= '' and trade .. ', ' or '') .. ((so or ''):find('on your side', 1, true) and (low == high and 'level %d' or 'levels %d-%d'):format(low or 0, high or low or 0)
		or ns.LevelsText(low or 0, high or low or 0, (low == high and 'level ' or 'levels '))) .. (rank and ' ' .. rank or '')
	return words .. (so and GREY:format(', ' .. so) or '')
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------
local PAGES = {                       -- (a quest's: QuestPage.lua)
	Item = Item,
	Npc = function(page, add)
		add({ text = Says(page.ids[1]) })
		local met = ns.RareMetSays and ns.RareMetSays(page.ids)
		if met then add({ text = GREY:format(met) }) end
		Places(page, add)
		for i, quest in ipairs(WantedFor('Npc', page.ids)) do
			if i == 1 then add({ head = true, text = 'Wanted For' }) end
			add(ns.QuestLine(quest))
		end
		Gives(page.ids, add)
	end,
	Object = function(page, add)
		Places(page, add)
		for i, quest in ipairs(WantedFor('Object', page.ids)) do
			if i == 1 then add({ head = true, text = 'Wanted For' }) end
			add(ns.QuestLine(quest))
		end
	end,
}

ns.LorePages = PAGES

function PAGE.Lines()
	local out = {}
	local page = stack[#stack]
	local function add(line)
		out[#out + 1] = line
		return line
	end
	if stack[#stack - 1] then
		local before = stack[#stack - 1]
		add({ icon = 'point', turn = math.pi / 2, text = ns.BackTo(before.name), does = 'go back to it', click = function()
			table.remove(stack)
			ns.HereShow(PAGE, ns.Using() ~= 'mouse' or nil)
		end })
	end
	if from and #stack == 1 then
		local title = from.title
		add({ icon = 'point', turn = math.pi / 2, text = ns.BackTo(type(title) == 'function' and title() or title), does = 'go back to it', click = function() ns.HereShow(from, ns.Using() ~= 'mouse' or nil) end })
	end
	if page then PAGES[page.kind](page, add) end
	return out
end
