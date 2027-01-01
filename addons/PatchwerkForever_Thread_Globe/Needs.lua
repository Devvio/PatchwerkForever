-- Globe (Thread): what you need before you go on: worn armor, full bags, arrows running out, with the nearest who can help.
--
--     Your armor is worn, 32% left                       260 yards south
--     Your bags are full, 2 places free                   90 yards west
--
-- Before You Leave Town says the same while you are in one, sooner, with the mail that waits, the flight point and the quests there.
-- Over What Is Here of any zone while you are out in the world, and gone once it is seen to. Each line goes to the nearest of
-- your side who can help: by QuestieDB, or without it one you have dealt with yourself (Met.lua).
local _, ns = ...
if not (ns.linked and ns.HereShow and ns.WorkersFor and ns.ServicesThat) then return end
local G, Marks = ns.G, ns.Marks
local Ask, NumberOf = ns.Ask, ns.NumberOf

local WORN, WORN_HERE = 0.35, 0.80    -- of a piece's strength: less is said; and in a town, where it is mended at once
local FULL, FULL_HERE = 2, 8          -- free places in the bags: so few is said; the same
local town                            -- the town you are in, or nil (Needs)
local CLOSE = 0.004
-- What can be needed, in the order it is said: functions giving { key, icon, text, Who (function: so many of the nearest who can help, and
-- whether they are still being read), tip } or nil.
local NEEDS = {}

-- The nearest you have dealt with whose trade holds one of the words.
local function Dealt(words)
	local c, _, x, y = G.MyPlace()
	local best, off
	for map in pairs(c and ns.Met and G.continents or {}) do
		for _, one in ipairs(G.continents[map] == c and ns.Met(map) or {}) do
			local low, far = (one.trade or ''):lower(), (one.x - x) ^ 2 + (one.y - y) ^ 2
			for _, word in ipairs(words) do
				if low:find(word, 1, true) and (not off or far < off) then best, off = { name = one.name or one.trade, kind = one.trade, p = Marks.Where(map, one.x, one.y), reach = CLOSE, yards = math.sqrt(far) }, far end
			end
		end
	end
	return best
end
-- Those who do a thing, by what the game says they do (Services.lua).
local function Who(what, words)
	return function(most)
		if not ns.WorkersKnown() then return { Dealt(words) } end
		local near, whole = ns.ServicesThat(what, most)
		return near, not whole
	end
end

-- (the weakest piece, by the game's own count of it; nothing is said of one that cannot be worn down)
NEEDS[1] = function()
	local least
	for slot = 1, 18 do
		local ok, now, most = pcall(GetInventoryItemDurability or error, slot)
		now, most = ok and NumberOf(now), ok and NumberOf(most)
		if now and most and most > 0 then least = math.min(least or 1, now / most) end
	end
	if not least or least > (town and WORN_HERE or WORN) then return nil end
	return { key = 'repair', icon = 'smith', text = least <= 0 and 'Something you wear is broken' or ('Your armor is worn, %d%% left'):format(math.ceil(least * 100)),
		tip = { 'Of the piece that is worst.' }, Who = Who('repairs', ns.MENDS) }
end
-- (only bags that hold anything: not a quiver or a bag for herbs)
NEEDS[2] = function()
	local bags = rawget(_G, 'C_Container') or {}
	local free, any = 0, false
	for bag = 0, 4 do
		local ok, n, family = pcall(bags.GetContainerNumFreeSlots or error, bag)
		n, family = ok and NumberOf(n), ok and NumberOf(family)
		if n and (family or 0) == 0 then free, any = free + n, any or (NumberOf(Ask(bags.GetContainerNumSlots, bag)) or 0) > 0 end
	end
	if not any or free > (town and FULL_HERE or FULL) then return nil end
	return { key = 'bags', icon = 'shop', text = free == 0 and 'Your bags are full' or ns.Count(free, 'Your bags have 1 place left', 'Your bags have %d places left'), tip = { 'Any merchant will do.' }, Who = Who('sells', { 'vendor', 'merchant', 'shop', 'goods' }) }
end
-- (a hunter's: what is in the quiver's own place)
local AMMO, SOME = { [2] = { 2512, 2515, 3030, 11285 }, [3] = { 2516, 2519, 3033, 11284 } }, 200      -- arrows and bullets that are sold, the weakest first
NEEDS[3] = function()
	if select(2, Ask(UnitClass, 'player')) ~= 'HUNTER' then return nil end
	local db = ns.Base.QuestDB
	local weapon = NumberOf(Ask(GetInventoryItemID, 'player', 18))
	local instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
	if not weapon then return nil end
	local ok, _, _, _, _, _, _, sub = pcall(instant or error, weapon)
	local gun = ok and sub == 3                          -- (the game's number for guns; bows and crossbows take arrows)
	local list = AMMO[gun and 3 or 2]
	local id, n = NumberOf(Ask(GetInventoryItemID, 'player', 0)), NumberOf(Ask(GetInventoryItemCount, 'player', 0))
	if not id then n = 0 end
	if not n or n >= SOME then return nil end
	return { key = 'ammo', icon = 'shop', text = n == 0 and (gun and 'You have no bullets' or 'You have no arrows') or ns.Count(n, '1 shot left', '%d shots left'), Who = function(most)
		if not ns.WorkersKnown() then return { Dealt({ 'bowyer', 'gunsmith', 'fletcher' }) } end
		local best
		for _, item in ipairs(list) do if (db.Get('Item', item, 'requiredLevel') or 0) <= (ns.MyLevel() or 1) then best = item end end
		return ns.NearestOf(db.Get('Item', best or list[1], 'vendors') or {}, 'Sells ' .. (db.Get('Item', best or list[1], 'name') or 'Arrows'), most)
	end }
end


---------------------------------------------------------------------------
-- Something new to learn
---------------------------------------------------------------------------
-- What your class's trainer had for later levels is kept when you look at the list (Mine().learn = { level (yours then), left
-- (had for you and not learned), later = { [level] = how many } }); before the first look, every second level has something new.
local function Trains() return ((select(2, Ask(UnitClass, 'player')) or ''):lower():gsub('^%l', string.upper)) .. ' Trainer' end
-- One who teaches each class: what is written under this one's name is what all of them are called in your language.
local ONE = { WARRIOR = 911, PALADIN = 925, HUNTER = 895, ROGUE = 915, PRIEST = 375, SHAMAN = 986, MAGE = 198, WARLOCK = 459, DRUID = 3033 }
local function Called() return ns.TextOf(ns.Base.QuestDB.Get('Npc', ONE[select(2, Ask(UnitClass, 'player')) or ''] or 0, 'subName')) or Trains() end
local VALLEYS = { [9] = true, [132] = true, [154] = true, [221] = true, [363] = true, [256] = true, [188] = true }      -- where new characters begin: those who teach there teach the first levels only
local FIRST = 6

local function Look()
	if Ask(rawget(_G, 'IsTradeskillTrainer')) then return end
	local id = Ask(UnitGUID, 'npc')
	id = type(id) == 'string' and tonumber(id:match('^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)'))
	local trade = id and ns.LoreKnown() and ns.LoreRaw('Npc', id, 'subName')        -- (as it is called in English)
	if trade and trade ~= Trains() then return end
	local n = NumberOf(Ask(GetNumTrainerServices))
	local me = ns.MyLevel()
	if not (n and n > 0 and me) then return end
	local left, later, any = 0, {}, false
	for i = 1, n do
		local need = NumberOf(Ask(GetTrainerServiceLevelReq, i)) or 0
		local got = { pcall(GetTrainerServiceInfo or error, i) }
		for k = 2, 5 do
			if got[k] == 'available' then left, any = left + 1, true end
			if got[k] == 'unavailable' and need > me then later[need], any = (later[need] or 0) + 1, true end
			any = any or got[k] == 'used' and need > 0
		end
	end
	if not (any and (trade or next(later))) then return end
	ns.Mine().learn = { level = me, left = left, later = later }
	ns.HereStale()
end
for _, event in ipairs({ 'TRAINER_SHOW', 'TRAINER_UPDATE' }) do Marks.On(event, Look) end
Marks.On('PLAYER_LEVEL_UP', function(level)
	level = NumberOf(level) or ns.MyLevel()
	local kept = ns.Mine()
	if level and level % 2 == 0 and not kept.learn then kept.learn = { level = level - 1, left = 0, guess = true } end
	ns.HereStale()
end)

NEEDS[4] = function()
	local kept, me = ns.Mine().learn, ns.MyLevel()
	if type(kept) ~= 'table' or not me then return nil end
	local n = kept.left or 0
	for level, more in pairs(kept.later or {}) do if level <= me then n = n + more end end
	if n == 0 and not kept.guess then return nil end
	return { key = 'learn', icon = 'trainer', text = kept.guess and 'Your trainer may have something new' or ns.Count(n, '1 new thing to learn', '%d new things to learn'), Who = function()
		if not ns.WorkersKnown() then return { Dealt({ (Ask(UnitClass, 'player') or 'trainer'):lower() }) } end
		local all = ns.ServicesFor(Called():lower(), 20, function(one) return me <= FIRST or not VALLEYS[select(2, ns.AreaAt(one.p)) or 0] end)
		return all, not ns.ServicesAll()
	end }
end

---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Who sells it
---------------------------------------------------------------------------
-- What is sold to everybody, by the level it asks for (the game's numbers); and what each class's spells use up, from the level they are learned.
local FOOD = { [1] = { 117, 787, 2070, 4536, 4540, 4604 }, [5] = { 414, 2287, 4537, 4541, 4592, 4605 }, [15] = { 422, 3770, 4538, 4542, 4593, 4606 }, [25] = { 1707, 3771, 4539, 4544, 4594, 4607 },
	[35] = { 3927, 4599, 4601, 4602, 4608, 21552 }, [45] = { 8932, 8948, 8950, 8952, 8953, 8957 } }
local WATER = { [1] = { 159 }, [5] = { 1179 }, [15] = { 1205 }, [25] = { 1708 }, [35] = { 1645 }, [45] = { 8766 } }
local REAGENTS = { ROGUE = { [22] = 5140 }, SHAMAN = { [30] = 17030 }, PALADIN = { [30] = 17033, [52] = 21177 }, PRIEST = { [48] = 17028, [56] = 17029 }, MAGE = { [20] = 17031, [40] = 17032, [56] = 17020 },
	DRUID = { [20] = 17034, [30] = 17035, [40] = 17036, [50] = 17037, [60] = 17038 }, WARLOCK = { [50] = 5565, [60] = 16583 } }
local BETTER = { [17028] = 56 }        -- a priest's candles: from this level on others are used
local BAGS = { 4496, 4498, 4497 }
local NO_MANA = { WARRIOR = true, ROGUE = true }
local function Class() return select(2, Ask(UnitClass, 'player')) end

-- The best of a list by level that you can use, and its level.
local function Best(by)
	local best
	for level in pairs(by) do if level <= (ns.MyLevel() or 1) and level > (best or 0) then best = level end end
	return best and by[best], best
end
-- The nearest who sells one of these things, each creature once: as ns.NearestOf gives them, with what they sell.
local function Sellers(items, kind, most)
	local npcs, seen = {}, {}
	for _, item in ipairs(items) do
		for _, npc in ipairs(ns.Base.QuestDB.Get('Item', item, 'vendors') or {}) do
			if not seen[npc] then
				seen[npc] = item
				npcs[#npcs + 1] = npc
			end
		end
	end
	local out = ns.NearestOf(npcs, kind, most)
	for _, one in ipairs(out) do one.item = seen[one.id] end
	return out
end
local function ItemName(item) return ns.Base.QuestDB.Get('Item', item, 'name') end

-- { { what, items, one (the thing is always the same: its name is said) }, ... } for your class and level.
local function Wares()
	local out, class = { { 'Food', (Best(FOOD)) } }, Class()
	if not NO_MANA[class or ''] then out[#out + 1] = { 'Water', (Best(WATER)) } end
	if class == 'HUNTER' then
		local arrows, bullets = {}, {}
		for i, level in ipairs({ 1, 10, 25, 40 }) do arrows[level], bullets[level] = { AMMO[2][i] }, { AMMO[3][i] } end
		out[#out + 1] = { 'Arrows', (Best(arrows)) }
		out[#out + 1] = { 'Bullets', (Best(bullets)) }
	end
	local levels = {}
	for level in pairs(REAGENTS[class or ''] or {}) do if level <= (ns.MyLevel() or 1) then levels[#levels + 1] = level end end
	table.sort(levels)
	for i, level in ipairs(levels) do
		-- (a druid's seeds: the best is enough)
		if class ~= 'DRUID' or i == #levels then out[#out + 1] = { ItemName(REAGENTS[class][level]), { REAGENTS[class][level] } } end
	end
	out[#out + 1] = { 'A Bag', BAGS }
	return out
end
local SIGNS = { Food = 'inn', Water = 'inn' }
-- (some hundreds sell food: where they stand is worked out a part at a time before the list asks for the nearest)
local placed = false
local function Placed()
	if placed == false then
		placed = nil
		ns.Slowly(function()
			for _, ware in ipairs(Wares()) do
				for _, item in ipairs(ware[2] or {}) do
					for _, npc in ipairs(ns.Base.QuestDB.Get('Item', item, 'vendors') or {}) do
						ns.Base.QuestDB.NpcSpots(npc)
						ns.Breathe(40)
					end
				end
			end
		end, function()
			placed = true
			ns.HereStale()
		end)
	end
	return placed
end
ns.FindPage('Who Sells It', 'food water drink arrows bullets reagents bags vendor shopping supplies', function() return ns.LoreKnown() and '' end, function()
	ns.HereShow({ title = 'Who Sells It', Lines = function()
		if not Placed() then return { { text = ns.SOFT:format('Who sells what is being looked up ...') } } end
		local out = {}
		for i, ware in ipairs(Wares()) do
			local who = Sellers(ware[2] or {}, 'Sells ' .. (ware[1] == 'A Bag' and 'Bags' or ware[1]), 1)[1]
			local thing = who and ItemName(who.item)
			out[i] = { icon = SIGNS[ware[1]] or 'shop', key = ware[1], text = ware[1] .. (thing and thing ~= ware[1] and ns.SOFT:format(', ' .. thing) or ''), far = who and (ns.AwayFrom(who.p)) or 'not on this continent', tip = who and { who.name } or nil,
				does = who and 'show the nearest who sells it' or nil, click = who and function() ns.GoToPlace(who, true) end or nil }
		end
		return out
	end }, ns.Using() ~= 'mouse' or nil)
end)
-- (said only of what you have had: nobody is told to buy what they do not use)
NEEDS[5] = function()
	local count, mine = C_Item and C_Item.GetItemCount or GetItemCount, REAGENTS[Class() or '']
	if not mine or type(count) ~= 'function' then return nil end
	local kept = ns.Mine()
	for level, item in pairs(mine) do
		local n = level <= (ns.MyLevel() or 0) and (ns.MyLevel() or 0) < (BETTER[item] or 999) and NumberOf(Ask(count, item))
		if n and n > 0 then
			kept.had = kept.had or {}
			kept.had[item] = true
		elseif n and kept.had and kept.had[item] and not (Class() == 'DRUID' and mine[level + 10] and level + 10 <= (ns.MyLevel() or 0)) then
			local name = ns.WorkersKnown() and ItemName(item) or nil
			return { key = 'reagent', icon = 'shop', text = name and 'You have no ' .. name or 'A reagent of yours has run out', Who = function(most)
				if not ns.WorkersKnown() then return { Dealt({ 'reagent' }) } end
				return Sellers({ item }, 'Sells ' .. name, most)
			end }
		end
	end
end

---------------------------------------------------------------------------
-- The place by name that is the ground at p; in a city, the city. And whether it is one.
local function TownOf(p)
	local area, _, zone = ns.AreaAt(p)
	local city = zone and ns.CITY_SIDES[ns.MapOfZone(zone) or 0] and true or false
	return city and G.ZoneName(zone) or area, city
end
-- What you need now: { { key, icon, text, tip, who (the nearest: { name, kind, p }, or nil) }, ... }; nothing where you are not in the world. And the
-- town you are in: more is said there, for it is done on the way out.
local waiting = false
function ns.Needs()
	local out = {}
	waiting, town = false, nil
	local _, me = G.MyPlace()
	if not me or UnitIsDeadOrGhost and Ask(UnitIsDeadOrGhost, 'player') then return out end
	local name, city = TownOf(me)
	local here = name and ns.TownNamed and ns.TownNamed(name)
	town = (city or here and here.town) and name or nil
	for _, Need in ipairs(NEEDS) do
		local one = Need()
		if one then
			local near, more = one.Who(1)
			one.who, waiting = near[1], waiting or more or false
			out[#out + 1] = one
		end
	end
	return out, town
end
-- The town nearest to you that has someone for everything needed, where the nearest of each are not in one town already:
-- { name, p, kind, who = those there }; nil where there is none within reach, or nothing to gain.
local AROUND, LOOK = 2500, 60         -- yards to walk at most; so many of the nearest looked through for each thing
function ns.AllInOne(all)
	if #all < 2 then return nil end
	local towns, first, apart = {}, nil, false
	for i, one in ipairs(all) do
		if not one.who then return nil end
		local seen = {}
		for _, who in ipairs(one.Who(LOOK)) do
			local town = (who.yards or 0) <= AROUND and TownOf(who.p)
			if town and not seen[town] then
				seen[town] = true
				local t = towns[town] or { name = town, n = 0, far = 0, who = {} }
				towns[town] = t
				t.n, t.far, t.who[t.n + 1] = t.n + 1, math.max(t.far, who.yards), who
			end
		end
		local town = TownOf(one.who.p) or i
		first = first or town
		apart = apart or town ~= first
	end
	local best
	for _, t in pairs(towns) do if t.n == #all and (not best or t.far < best.far) then best = t end end
	if not (apart and best) then return nil end
	best.kind, best.p = 'Town', best.who[1].p
	return best
end

-- What else there is to see to in the town you are in, as lines: mail, a flight point not yours yet, quests to pick up.
local boxes
local function Mailbox()
	if not boxes then
		local lib = ns.QuestieLib()
		local ok, ids = pcall(lib and lib.Object and lib.Object.IdsByName or error, 'Mailbox')
		boxes = ok and type(ids) == 'table' and ids or {}
	end
	local spot, off
	if #boxes > 0 and ns.LoreKnown() then spot, off = ns.LoreNearest('Object', boxes) end
	return off and { name = 'Mailbox', kind = 'Mail', p = Marks.Where(spot[1], spot[2], spot[3]), reach = CLOSE } or Dealt({ 'mailbox' })
end
function ns.TownLeft(name)
	local out = {}
	local place = ns.TownNamed and ns.TownNamed(name)
	if Ask(rawget(_G, 'HasNewMail')) then
		local box = Mailbox()
		out[1] = { icon = 'note', key = 'mail', text = 'You have mail', far = box and (ns.AwayFrom(box.p)) or '', does = box and 'show the nearest mailbox' or nil, click = box and function() ns.GoToPlace(box, true) end or nil }
	end
	for _, one in pairs(ns.FlightPoints and ns.FlightPoints() or {}) do
		if not one.known and one.p and TownOf(one.p) == name then
			out[#out + 1] = { icon = 'flightoff', key = 'flight', text = 'Its flight point is not yours yet', far = (ns.AwayFrom(one.p)), tip = { 'Speak to the flight master.' }, does = 'show it on the globe', click = function() ns.GoToPlace({ name = ns.FlightName(one), kind = 'Flight Point', p = one.p }, true) end }
		end
	end
	local now = place and ns.QuestsFrom and ns.QuestsFrom(place.id) or {}
	if #now > 0 then out[#out + 1] = { icon = 'bang', key = 'quests', text = ns.Count(#now, '1 quest to pick up here', '%d quests to pick up here'), does = 'open the page of ' .. name, click = function() ns.TownPage(name, ns.Using() ~= 'mouse' or nil) end } end
	return out
end

-- As lines of What Is Here.
function ns.NeedLines(add)
	if ns.DeadLines and ns.DeadLines(add) then return 0 end      -- (Graves.lua)
	local all, here = ns.Needs()
	local more = here and ns.TownLeft(here) or {}
	if #all + #more > 0 then add({ head = true, text = here and 'Before You Leave Town' or 'You Need' }) end
	for _, one in ipairs(all) do
		local who = one.who
		add({ icon = one.icon, tint = { 1.00, 0.62, 0.36 }, key = one.key, text = one.text, far = who and (ns.AwayFrom(who.p)) or '', tip = who and { who.name .. ', ' .. who.kind } or one.tip,
			does = who and 'show the nearest who can help' or nil, click = who and function() ns.GoToPlace(who, true) end or nil })
	end
	for _, line in ipairs(more) do add(line) end
	local one = not here and ns.AllInOne(all)
	if one then
		local tip = {}
		for i, who in ipairs(one.who) do tip[i] = who.name .. ', ' .. who.kind end
		add({ icon = 'place', key = 'all', text = 'All Of It In ' .. one.name, far = (ns.AwayFrom(one.p)), tip = tip, does = 'show the town', click = function() ns.GoToPlace({ name = one.name, kind = 'Town', p = one.p, reach = CLOSE }, true) end })
	end
	return #all
end

-- (who can help is read only while there is something to help with: a few creatures each frame, Services.lua)
ns.WorkersFor(function() return waiting end, ns.HereStale)
for _, event in ipairs({ 'UPDATE_INVENTORY_DURABILITY', 'BAG_UPDATE_DELAYED', 'PLAYER_EQUIPMENT_CHANGED', 'PLAYER_ALIVE', 'PLAYER_UNGHOST', 'UPDATE_PENDING_MAIL' }) do Marks.On(event, ns.HereStale) end
