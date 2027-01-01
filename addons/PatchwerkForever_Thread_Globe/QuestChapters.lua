-- Globe (Thread): two chapters of the book (Chapters.lua) about quests that are not in your log: those you have done, and
-- those to pick up, by zone, and the page of any one of them, written like those of your own.
--
--     Done                             |   The Barrens
--     Ashenvale              12        |   45 quests done
--     The Barrens            45        |   Counterattack!                 level 20
--     Durotar                23        |   ...
--
--     To Pick Up                       |   The Barrens
--     The Barrens            7 now     |   7 to pick up now, 12 for later
--     Ashenvale              3 now     |   (!) Counterattack!             level 20
--                                      |       Regthar Deathgate, 690 yards west
--
-- All of it is QuestieDB's; without that the two are not there. What you have done is read a part at a time (Slowly.lua), and
-- what there is to pick up by QuestLights.lua.
local _, ns = ...
if not (ns.linked and ns.Book and ns.QuestWaits) then return end
local G, Marks, B = ns.G, ns.Marks, ns.Book
local db = ns.Base.QuestDB
local Get = db.Get
local log = C_QuestLog
local REACH = 0.004
local MANY = 40                       -- quests listed on a zone's page
local LATER = 15                      -- and of those for later

local function Name(id) return Get('Quest', id, 'name') end
local function Level(id)
	local level = Get('Quest', id, 'questLevel')
	return type(level) == 'number' and level > 0 and level or nil
end
local function LevelSays(id) return Level(id) and ('level %d'):format(Level(id)) or nil end
local function Known() return ns.LoreKnown() end
local function Out(go)
	B.CloseBook()
	go()
end

---------------------------------------------------------------------------
-- A quest's page
---------------------------------------------------------------------------
function B.QuestPage(id, P)
	local now = db.InLog(id) and 'yours' or db.Done(id) and 'done' or nil
	P.Title(Name(id) or 'Quest', ns.QuestSays(id, true) .. (now and ', ' .. now or ''))
	local text = Get('Quest', id, 'objectivesText')
	text = type(text) == 'table' and table.concat(text, ' ') or text
	if type(text) == 'string' and text ~= '' then P.Say(text) end
	-- what it waits for
	if not now then
		local waits = ns.QuestWaits(id)
		if waits and waits ~= '' then P.Say('For you ' .. waits .. '.', 'red') end
	end
	P.Note('quests', id)
	-- who gives it and who takes it
	local from, to = ns.QuestWho(id, 'startedBy'), ns.QuestWho(id, 'finishedBy')
	local function Show(who, kind) Out(function() ns.GoToPlace({ name = who.name, kind = kind, p = who.p, reach = REACH }, true) end) end
	local function Person(who, head, icon, kind)
		if not who or who.name == '' then return end
		P.Head(head)
		local far = ns.QuestFar(who.p)
		P.Line(who.name, nil, who.p and function() Show(who, kind) end or nil, 'close the book and show it on the globe', icon, (who.inside and 'in ' .. who.inside.name) or far ~= '' and far or nil)
	end
	local same = from and to and from.kind == to.kind and from.id == to.id
	Person(from, same and 'Who Gives And Takes It' or 'Who Gives It', 'bang', 'Gives A Quest')
	if not same then Person(to, 'Who Takes It', 'ask', 'Takes A Quest') end
	-- what it gives
	local xp, items = ns.QuestGives(id)
	if xp >= 1 or not items or #items > 0 then P.Head('What It Gives') end
	if xp >= 1 then P.Say(('%s experience'):format(ns.Grouped(math.floor(xp / 10 + 0.5) * 10)), 'soft', true) end
	for _, one in ipairs(items or {}) do
		P.Line(one.name, nil, function() Out(function() ns.LoreOpen('Item', { one.id }, one.name) end) end, 'close the book and open its page', 'chest', ns.PrizeWords(one))
	end
	if not items then P.Say('The rest is being read ...', 'soft', true) end
	-- its tale
	local tale = ns.QuestTale(id)
	if tale then
		P.Head('The Tale')
		local function Step(words, other)
			P.Line(Name(other) or 'Quest', nil, function() B.Turn(other) end, 'turn to its page', nil, words .. (db.Done(other) and ', done' or db.InLog(other) and ', yours' or ''))
		end
		if tale.before then Step('comes before it', tale.before) end
		for i, other in ipairs(tale.after) do if i <= 4 then Step('comes after it', other) end end
		if (tale.more or 0) > #tale.after then P.Say(('%d follow it in all.'):format(tale.more), 'soft', true) end
	end
	if db.InLog(id) then
		P.Button('Open In Quests', function() ns.QuestDetails(id) end, 'Turns to its page among your quests.')
	elseif from and from.p then
		P.Button('Show On Globe', function() Show(from, 'Gives A Quest') end, 'Closes the book and shows who gives it.')
		if not now and ns.QuestRoutes(id) then P.Button('Add To My Route', function() ns.QuestToRoute(id) end, 'Puts it at the end of My Route: you are led to who gives it.') end
	end
end

---------------------------------------------------------------------------
-- Done
---------------------------------------------------------------------------
-- { { key, name, { ids by level } }, ... } by name; read again when you have handed in more.
local done, many, reading = nil, nil, false
local OTHER = 'Other'                 -- those of a class, a trade or a holiday
local function Place(id)
	local area = Get('Quest', id, 'zoneOrSort')
	if type(area) ~= 'number' or area <= 0 then return OTHER end
	local dungeon = ns.DungeonOfArea(area)
	if dungeon then return ns.InsideMapOf(dungeon).name end
	return ns.AreaName and ns.AreaName(area) or OTHER
end
local function ReadDone()
	local ids = ns.Ask(log and log.GetAllCompletedQuestIDs)
	if type(ids) ~= 'table' or reading or #ids == many then return end
	reading = true
	local by, out = {}, {}
	ns.Slowly(function()
		for _, id in ipairs(ids) do
			ns.Breathe()
			if ns.NumberOf(id) and Name(id) then
				local name = Place(id)
				if not by[name] then
					by[name] = { key = name, name = name, ids = {} }
					out[#out + 1] = by[name]
				end
				table.insert(by[name].ids, id)
			end
		end
		for _, zone in ipairs(out) do
			ns.Breathe()
			table.sort(zone.ids, function(a, b)
				local la, lb = Level(a) or 0, Level(b) or 0
				if la ~= lb then return la > lb end
				return a < b
			end)
		end
		table.sort(out, function(a, b)
			if (a.key == OTHER) ~= (b.key == OTHER) then return b.key == OTHER end
			return a.name < b.name
		end)
		done, many = out, #ids
	end, function()
		reading = false
		B.Stale()
	end)
end
local function DoneOf(key) for _, zone in ipairs(done or {}) do if zone.key == key then return zone end end end
B.AddChapter({ key = 'done', tab = 'Done', title = 'Quests Done', order = 3, There = Known, says = 'The quests you have handed in, by zone.',
	Rows = function()
		ReadDone()
		local out, n = {}, 0
		for i, zone in ipairs(done or {}) do
			out[i] = { key = zone.key, text = zone.name, right = tostring(#zone.ids) }
			n = n + #zone.ids
		end
		return out, n > 0 and ns.Grouped(n) .. ' in all' or ''
	end,
	empty = function() return (reading or not done) and 'Your quests are being read ...' or 'You have handed in no quest yet.' end,
	First = function()
		local zone = ns.ZoneMeant()
		local here = zone and DoneOf(G.ZoneName(zone))
		return here and here.key or done and done[1] and done[1].key or nil
	end,
	Page = function(key, P, within)
		if within then return B.QuestPage(within, P) end
		local zone = DoneOf(key)
		P.Title(zone.name, ns.Count(#zone.ids, '1 quest done', '%d quests done, the highest level first'))
		for i, id in ipairs(zone.ids) do
			if i > MANY then break end
			P.Line(Name(id), LevelSays(id), function() B.Turn(id) end, 'turn to its page')
		end
		if #zone.ids > MANY then P.Say(('And %d more of lower levels. Go To finds each by its name.'):format(#zone.ids - MANY), 'soft', true) end
	end })

---------------------------------------------------------------------------
-- To pick up
---------------------------------------------------------------------------
local zones, of, at                   -- { { zone, name, now, off }, ... }; the quests and the zone it was made of
local function Zones()
	local every = ns.QuestsAll()
	if not every then return nil end
	local _, me = G.MyPlace()
	local here = me and select(2, G.ZoneAt(me)) or nil
	if every == of and here == at and zones then return zones end
	of, at = every, here
	local by = {}
	zones = {}
	for _, one in ipairs(every) do
		if one.now then
			for zone, spot in pairs(one.zones) do
				local z = by[zone]
				if not z and type(zone) == 'table' then
					z = { zone = zone, name = G.ZoneName(zone), now = 0, off = 9, continent = G.continents[spot[1]] }
					by[zone], zones[#zones + 1] = z, z
				end
				local p = me and ns.QuestOfPlace(one)
				if z then z.now = z.now + 1 end
				if z and p then z.off = math.min(z.off, -G.Dot(me, p)) end
			end
		end
	end
	local mine = G.MyPlace()
	for _, z in ipairs(zones) do z.rank = z.zone == here and 0 or z.continent == mine and 1 or 2 end
	table.sort(zones, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		if a.rank == 1 and a.off ~= b.off then return a.off < b.off end
		return a.name < b.name
	end)
	return zones
end
local RANKS = { [0] = 'Where You Are', 'The Nearest First', 'Elsewhere' }
B.AddChapter({ key = 'offers', tab = 'To Pick Up', title = 'To Pick Up', order = 2, There = Known, says = 'Quests you can take now, by zone, the nearest first.',
	Rows = function()
		local out, rank = {}, nil
		for _, z in ipairs(Zones() or {}) do
			if z.rank ~= rank then
				rank = z.rank
				out[#out + 1] = { head = true, text = RANKS[rank] }
			end
			out[#out + 1] = { key = z.zone, text = z.name, right = ns.Count(z.now, '1 quest', '%d quests') }
		end
		return out
	end,
	empty = function() return not zones and 'The quests are being read ...' or 'Nobody has a quest for you now. More come with your next level.' end,
	Page = function(zone, P, within)
		if within then return B.QuestPage(within, P) end
		local list = ns.QuestsOf(zone) or {}
		local now, group, later = {}, {}, {}
		for _, one in ipairs(list) do table.insert(not one.now and later or one.kind == 'group' and group or now, one) end
		P.Title(G.ZoneName(zone), ('%d to pick up now%s'):format(#now + #group, #later > 0 and (', %d for later'):format(#later) or ''))
		local function Some(head, some, most, Words)
			if #some == 0 then return end
			if head then P.Head(head) end
			for i, one in ipairs(some) do
				if i > most then break end
				local far = ns.QuestFar(ns.QuestOfPlace(one))
				local who = one.spot.name
				P.Line(Name(one.id) or 'Quest', LevelSays(one.id), function() B.Turn(one.id) end, 'turn to its page', one.now and 'bang' or nil, Words and Words(one.id) or (who and who .. (far ~= '' and ', ' or '') or '') .. far)
			end
			if #some > most then P.Say(('And %d more.'):format(#some - most), 'soft', true) end
		end
		Some(nil, ns.QuestsNear(now), MANY)
		Some('For A Group', ns.QuestsNear(group), MANY)
		local need = {}
		for _, one in ipairs(later) do
			local from = tonumber(Get('Quest', one.id, 'requiredLevel')) or 0
			need[one] = math.max(from, Level(one.id) or 0) * 100 + from
		end
		table.sort(later, function(a, b)
			if need[a] ~= need[b] then return need[a] < need[b] end
			return a.id < b.id
		end)
		Some('For Later', later, LATER, ns.QuestWaits)
		P.Button('Show On Globe', function()
			Out(function()
				for map, data in pairs(ns.ZONES) do
					for _, z in ipairs(data.zones) do if z == zone then ns.GoToPlace(ns.ZonePlace(G.continents[map], zone), true) end end
				end
				ns.QuestsHere(zone)
			end)
		end, 'Closes the book and shows the zone, with the list of them beside it.')
	end })
