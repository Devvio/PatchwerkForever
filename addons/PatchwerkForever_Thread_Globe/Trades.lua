-- Globe (Thread): your trades, and where to go for them. From What Grows Here (Grow.lua), and by name in Find A Place.
--
--     Your Trades                     each you have learned, with your skill, and a word where a teacher has more for you
--     Mining                          one of them: who teaches you more, and the zones that suit your skill best
--     A Round Of Them                 the nearest of what you can gather, put into My Route one after the other
-- Who teaches and where is QuestieDB's; that the three that are learned out of a book and by a quest (cooking, fishing, first
-- aid) are learned so is the game's old way, and told only where QuestieDB has the book or the quest.
local _, ns = ...
if not (ns.linked and ns.GrowHere) then return end
local G, Marks = ns.G, ns.Marks
local db = ns.Base.QuestDB
local Get, Ask = db.Get, ns.Ask
local GREY = ns.SOFT
local floor, sqrt, max, min = math.floor, math.sqrt, math.max, math.min

-- By skill line: what is written under those who teach it (in English, as the data has it); for the crafts the word for how
-- far they teach comes before it. Books and quests: the next step where no teacher has it, by the most your skill can come to now.
local STEPS = { [75] = 'journeyman', [150] = 'expert', [225] = 'artisan' }
local TEACH = {
	[186] = { says = { 'mining trainer', 'miner' }, what = 'ore' }, [182] = { says = { 'herbalism trainer', 'herbalist', 'superior herbalist' }, what = 'herb' }, [393] = { says = { 'skinning trainer', 'skinner' }, what = 'skin' },
	[356] = { says = { 'fishing trainer', 'fishing trainer & supplies', 'fisherman', 'superior fisherman' }, what = 'fish', book = { [150] = 16083 }, quest = { [225] = { 6607 } } },
	[185] = { says = { 'cooking trainer', 'cook', 'superior cook' }, book = { [150] = 16072 }, quest = { [225] = { 6610 } } },
	[129] = { says = { 'first aid trainer', 'physician', 'trauma surgeon' }, book = { [150] = 16084 }, quest = { [225] = { 6622, 6624 } } },
	[164] = { craft = 'blacksmith' }, [165] = { craft = 'leatherworker' }, [171] = { craft = 'alchemist' }, [197] = { craft = 'tailor' }, [202] = { craft = 'engineer' }, [333] = { craft = 'enchanter' },
}
local EARLY = 25                      -- the next step can be learned so far before the end of this one
local LAST = 300
local TRAINS = 16                     -- the bit of one who teaches

-- Whether you can learn the next step now: nil with no next step, else true, or the skill from which on.
local function Next(one)
	if one.most >= LAST or not STEPS[one.most] then return nil end
	return one.rank >= one.most - EARLY or one.most - EARLY
end

-- All who train somebody in something, with what they say they are: read once, a part at a time (Slowly.lua).
local trainers, asked
local function ReadTrainers()
	local out = {}
	for _, id in ipairs(db.Ids('Npc')) do
		ns.Breathe()
		local says = ns.LoreRaw('Npc', id, 'subName')
		if type(says) == 'string' and floor((Get('Npc', id, 'npcFlags') or 0) / TRAINS) % 2 == 1 then out[#out + 1] = { id = id, says = says:lower() } end
	end
	trainers = out
end
local teachers = {}                   -- by skill line and step: the numbers of those who teach it
-- (nil while they are read)
local function Teachers(one)
	if not trainers then
		if not asked then asked = true ns.Slowly(ReadTrainers, ns.HereStale) end
		return nil
	end
	local t = TEACH[one.line]
	local key = one.line .. ' ' .. one.most
	if teachers[key] then return teachers[key] end
	local is = {}
	for _, says in ipairs(t.says or {}) do is[says] = true end
	if t.craft then
		-- (who teaches far teaches what comes before it as well)
		local from = one.most == 75 and 1 or one.most == 150 and 2 or 3
		for i, word in ipairs({ 'journeyman', 'expert', 'artisan' }) do if i >= from then is[word .. ' ' .. t.craft] = true end end
	end
	local out = {}
	for _, who in ipairs(trainers) do if is[who.says] and db.Friendly(who.id) then out[#out + 1] = who.id end end
	teachers[key] = out
	return out
end

-- The lines that say how to learn more of a trade.
local function Learn(add, one)
	local t, now = TEACH[one.line], Next(one)
	if not now then return end
	add({ head = true, text = now == true and 'Learn More Now' or ('From %d On You Can Learn More'):format(now) })
	if t.book and t.book[one.most] then
		local id = t.book[one.most]
		local name = Get('Item', id, 'name')
		if name then add({ icon = 'note', text = 'From a book: ' .. name, does = 'see who has it', click = function() ns.LoreOpen('Item', { id }, name) end }) end
		return
	end
	for _, quest in ipairs(t.quest and t.quest[one.most] or {}) do
		local map, x, y = db.Place(quest, 'giver')
		local p = map and ns.QuestForMe(quest) and Marks.Where(map, x, y)
		local name = Get('Quest', quest, 'name')
		if p and name then
			add({ icon = 'bang', text = 'By a quest: ' .. name, far = (ns.AwayFrom(p)), does = 'show who gives it on the globe', click = function() ns.GoToPlace({ name = name, kind = 'Quest To Pick Up', p = p, reach = 0.004 }) end })
		end
	end
	if t.quest and t.quest[one.most] then return end
	local ids = Teachers(one)
	if not ids then return add({ text = ns.SOFT:format('Who teaches it is being looked up ...') }) end
	local near = {}
	for _, id in ipairs(ids) do
		local spot, yards = ns.LoreNearest('Npc', { id })
		if spot then near[#near + 1] = { id = id, spot = spot, yards = yards } end
	end
	table.sort(near, function(a, b) return (a.yards or 1e9) < (b.yards or 1e9) end)
	for i = 1, min(3, #near) do
		local who = near[i]
		local p = Marks.Where(who.spot[1], who.spot[2], who.spot[3])
		local name = Get('Npc', who.id, 'name')
		add({ icon = 'trainer', text = name, key = name, far = who.yards and ns.AwayFrom(p) or 'on the other continent', tip = { Get('Npc', who.id, 'subName') }, does = 'show them on the globe',
			click = function() ns.GoToPlace({ name = name, kind = 'Trainer', p = p, reach = 0.004 }) end })
	end
	if #near == 0 then add({ text = GREY:format('Nobody has told of a teacher.') }) end
end

---------------------------------------------------------------------------
-- The zones that suit your skill
---------------------------------------------------------------------------
-- What the waters of a zone ask for so that nothing gets away, by QuestieDB's number of the zone: the game's own, from its first days.
local WATER = { [12] = 25, [1] = 25, [85] = 25, [14] = 25, [215] = 25, [141] = 25, [40] = 75, [38] = 75, [130] = 75, [148] = 75, [17] = 75, [44] = 150, [331] = 150, [406] = 150, [11] = 150, [267] = 150, [10] = 150,
	[45] = 225, [405] = 225, [33] = 225, [8] = 225, [15] = 225, [400] = 225, [36] = 225, [47] = 300, [440] = 300, [357] = 300, [490] = 300, [361] = 300, [16] = 300, [493] = 300, [28] = 300, [618] = 425, [139] = 425, [1377] = 425, [46] = 425, [41] = 425 }
-- The highest a creature may be for your skinning.
local function Skins(rank) return rank < 100 and floor(rank / 10) + 10 or floor(rank / 5) end

-- How well a zone suits one of your trades (nil: not at all), and what is there for it, in words.
local function Suits(zone, what, rank)
	local range = ns.MapLevels(ns.MapOfZone(zone) or 0)
	if what == 'skin' then
		local top = Skins(rank)
		if not range or top < range[1] then return nil end
		-- (what teaches you still is of the last few levels you can skin)
		local in_it = min(top, range[2]) - max(top - 8, range[1])
		return in_it > 0 and in_it * 10 or nil, ('creatures of %d-%d'):format(max(top - 8, range[1]), min(top, range[2]))
	elseif what == 'fish' then
		local asks = WATER[zone.id]
		if not asks or asks > rank + 25 or rank - asks > 75 then return nil end
		return 100 - math.abs(rank - asks), rank >= asks and 'nothing gets away' or ('asks for %d'):format(asks)
	end
	local n, names = 0, {}
	for _, one in ipairs(ns.GrowIn(zone) or {}) do
		local over = one.what == what and one.skill and rank - one.skill
		if over and over >= 0 and over < 50 then
			n = n + one.n * (over < 25 and 1 or 0.6)
			names[#names + 1] = one
		end
	end
	if n < 5 then return nil end
	table.sort(names, function(a, b) return a.n > b.n end)
	local words = {}
	for i = 1, min(2, #names) do words[i] = ('%d %s'):format(names[i].n, names[i].name) end
	return n, table.concat(words, ', ')
end

-- { { zone, c, name, words, range, yards, good }, ... }, the best first: of those as good, the nearest; those far too strong last.
function ns.TradeWhere(what, rank)
	local out = {}
	local level = ns.MyLevel() or 1
	for map, data in pairs(ns.ZONES or {}) do
		local c = G.continents[map]
		for _, zone in ipairs(c and data.zones or {}) do
			local n, words = nil, nil
			if not ns.ZoneTheirs(ns.MapOfZone(zone) or 0) then n, words = Suits(zone, what, rank) end
			if n then
				local range = ns.MapLevels(ns.MapOfZone(zone) or 0)
				local _, yards = ns.AwayFrom(ns.ZonePlace(c, zone).p)
				local good = n / (1 + (yards or 30000) / 4000)
				if range and range[1] > level + 2 then good = good / 1000 end
				out[#out + 1] = { zone = zone, c = c, name = G.ZoneName(zone), words = words, range = range, good = good }
			end
		end
	end
	table.sort(out, function(a, b)
		if a.good ~= b.good then return a.good > b.good end
		return a.name < b.name
	end)
	return out
end

---------------------------------------------------------------------------
-- The pages
---------------------------------------------------------------------------
local ZONES = 6
local page
local function Show(title, Lines)
	page = { title = title, Lines = function()
		local out = {}
		Lines(function(one) out[#out + 1] = one end)
		return out
	end }
	ns.HereShow(page, ns.Using() ~= 'mouse' or nil)
end

local function Trade(line)
	local mine = ns.MySkills()[line]
	if not mine then return end
	Show(mine.name or 'Your Trade', function(add)
		local one = ns.MySkills()[line] or mine
		add({ icon = 'point', turn = math.pi / 2, text = 'Back To Your Trades', does = 'go back', click = ns.TradesOpen })
		add({ text = ('Your skill is %d, of %d%s.'):format(one.rank, one.most, line == 393 and (', enough for creatures up to level %d'):format(Skins(one.rank)) or '') })
		Learn(add, one)
		local what = TEACH[line] and TEACH[line].what
		if not what then return end
		local where = ns.TradeWhere(what, one.rank)
		add({ head = true, text = 'Where For Your Skill' })
		for i = 1, min(ZONES, #where) do
			local w = where[i]
			add({ icon = 'place', text = w.name, far = w.range and ns.LevelsText(w.range[1], w.range[2], 'levels ') or '', key = w.name, does = 'show it, and what grows there', click = function()
				ns.GoToPlace(ns.ZonePlace(w.c, w.zone))
				if what == 'skin' then ns.LeatherHere(w.zone) else ns.GrowHere(w.zone) end
			end })
			add({ inset = true, text = GREY:format(w.words) })
		end
		if #where == 0 then add({ text = GREY:format('Nothing that anybody has told of.') }) end
	end)
end

function ns.TradesOpen()
	Show('Your Trades', function(add)
		local all = {}
		for line, one in pairs(ns.MySkills()) do if TEACH[line] then all[#all + 1] = one end end
		table.sort(all, function(a, b)
			local wa, wb = TEACH[a.line].what and 0 or 1, TEACH[b.line].what and 0 or 1
			if wa ~= wb then return wa < wb end
			return a.line < b.line
		end)
		for _, one in ipairs(all) do
			local more = Next(one) == true
			add({ icon = 'place', file = one.icon, text = (one.name or 'A Trade') .. (more and '|cffffc14d, learn more now|r' or ''), far = ('%d of %d'):format(one.rank, one.most), key = one.name, does = 'see who teaches it and where to go', click = function() Trade(one.line) end })
		end
		if #all == 0 then add({ text = GREY:format('You have learned none yet. A trainer in any city teaches one.') }) end
	end)
end
-- The line of What Grows Here that leads to them.
function ns.TradesLine()
	local n, more = 0, 0
	for line, one in pairs(ns.MySkills()) do
		if TEACH[line] then
			n = n + 1
			if Next(one) == true then more = more + 1 end
		end
	end
	if n == 0 then return nil end
	return { icon = 'trainer', text = 'Your Trades', far = more > 0 and ('%d to learn more of'):format(more) or '', does = 'see who teaches you more, and where to go at your skill', click = ns.TradesOpen }
end

-- What the water of a zone asks for, for one who fishes: a line of What Grows Here.
function ns.WaterLine(zone)
	local rank, asks = ns.MySkill('fish'), WATER[zone.id]
	if not (rank and asks) then return nil end
	return { text = rank >= asks and ('Nothing gets away: the water asks for %d.'):format(asks) or ('|cffffb07aFish get away: the water asks for %d.|r'):format(asks), tip = { 'A pole, a lure and the like count toward it.' } }
end

---------------------------------------------------------------------------
-- A round
---------------------------------------------------------------------------
local STOPS, APART, AS_FAR = 10, 60, 1600      -- so many stops, so far apart, none further than that from you (yards)

-- The stops of a round of what you can gather and still learn by, in the order to walk them.
function ns.GrowRound()
	local c, _, x, y = G.MyPlace()
	if not c then return {} end
	local near = {}
	ns.GrowAround(c.map, x, y, AS_FAR, function(nx, ny, one) near[#near + 1] = { x = nx, y = ny, name = one.name } end)
	local out, ax, ay = {}, x, y
	while #out < STOPS do
		-- (the nearest to the last one; what is near one already on the round is picked up on the way)
		local best, far
		for i = #near, 1, -1 do
			local one = near[i]
			local d = (one.x - ax) ^ 2 + (one.y - ay) ^ 2
			if #out > 0 and d < APART * APART then table.remove(near, i) elseif not far or d < far then best, far = one, d end
		end
		if not best then break end
		out[#out + 1] = { kind = 'spot', map = c.map, x = best.x, y = best.y, label = best.name }
		ax, ay = best.x, best.y
		for i, one in ipairs(near) do if one == best then table.remove(near, i) break end end
	end
	return out
end

-- The line of What Grows Here that puts one into My Route.
function ns.RoundLine(zone)
	local _, me = G.MyPlace()
	local route = ns.Base.MyRoute
	if not (me and select(2, G.ZoneAt(me)) == zone and type(route) == 'table' and route.Add) or not (ns.MySkill('ore') or ns.MySkill('herb')) then return nil end
	return { icon = 'ring', text = 'A Round Of Them', does = 'put the nearest you can gather into My Route, one after the other', click = function()
		local stops = ns.GrowRound()
		if #stops == 0 then return ns.Say('Nothing near you that you can gather and still learn by.') end
		if ns.RouteAdd(stops, function(n) return ns.Count(n, '1 stop is in My Route.', '%d stops are in My Route.') end) == 0 then ns.Say('They are in My Route already.') end
	end }
end

ns.FindPage('Your Trades', 'professions skills mining herbalism skinning fishing cooking first aid blacksmithing leatherworking alchemy tailoring engineering enchanting', function() return ns.LoreKnown() and next(ns.MySkills()) and '' end, ns.TradesOpen)
