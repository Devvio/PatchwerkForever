-- Globe (Thread): lists of quests that are not yours yet: what there is to pick up in a zone, and what comes soon.
--
--     Quests In The Barrens
--     To Pick Up Now                                     the nearest first
--     Counterattack!, level 20         690 yards west
--     And 12 For Later                                   a page of their own, with what each waits for
--
-- Opened by What Is Here's line of a zone's quests, and by name in Find A Place. A quest pressed is shown where it starts, and
-- its page opens (QuestPage.lua). They are read by QuestLights.lua, a few each frame.
local _, ns = ...
if not (ns.linked and ns.QuestOpen and ns.QuestsOf) then return end
local G, Marks = ns.G, ns.Marks
local db = ns.Base.QuestDB
local Get = db.Get
local GREY = ns.SOFT
local REACH = 0.004
local SECTIONS, LAST = {}, 9          -- of a zone's list, in this order: functions of add, its quests, the zone, { done, all }

local function Name(id) return Get('Quest', id, 'name') or 'Quest' end
local function Level(id)
	local level = Get('Quest', id, 'questLevel')
	return type(level) == 'number' and level > 0 and level or nil
end
local function Need(id)
	local need = Get('Quest', id, 'requiredLevel')
	return type(need) == 'number' and need or 0
end
local function P(one)
	one.p = one.p or Marks.Where(one.spot[1], one.spot[2], one.spot[3])
	return one.p
end

-- A quest as a line: how far its giver is; says: what it waits for, in place of its level.
local function Line(one, says)
	local p, level = P(one), Level(one.id)
	local far, yards = '', nil
	if p then far, yards = ns.AwayFrom(p) end
	if p and not yards then
		local zone = select(2, G.ZoneAt(p))
		far = zone and 'in ' .. G.ZoneName(zone) or ''
	end
	local words = says or level and ('level %d'):format(level)
	return { icon = 'bang', tint = not one.now and { 0.7, 0.66, 0.58 } or nil, key = one.id, text = Name(one.id) .. (words and GREY:format(', ' .. words) or ''), far = far, does = 'show who gives it, and open its page',
		click = function()
			if p then ns.GoToPlace({ name = one.spot.name or Name(one.id), kind = 'Gives ' .. Name(one.id), p = p, reach = REACH }, true) end
			ns.QuestOpen(one.id)
		end }
end
ns.OfferLine = Line
-- The nearest first.
local function Near(list)
	local _, me = G.MyPlace()
	local off = {}
	for _, one in ipairs(list) do off[one] = me and P(one) and -G.Dot(me, P(one)) or 9 end
	table.sort(list, function(a, b)
		if off[a] ~= off[b] then return off[a] < off[b] end
		return a.id < b.id
	end)
	return list
end
local function Of(list, Right)
	local out = {}
	for _, one in ipairs(list) do if Right(one) then out[#out + 1] = one end end
	return out
end
-- What one for later waits for, in words.
local function Waits(id)
	local need = Need(id)
	if need > (ns.MyLevel() or need) then return ('from level %d'):format(need) end
	local first, one = ns.QuestNeeds(id)
	if #first == 0 then return ns.QuestAsks(id) end
	return 'after ' .. Name(first[1]) .. (#first > 1 and (one and ' or another' or (' and %d more'):format(#first - 1)) or '')
end

ns.QuestWaits, ns.QuestsNear, ns.QuestOfPlace = Waits, Near, P

local function Back(words, Show) return { icon = 'point', turn = math.pi / 2, text = 'Back To ' .. words, does = 'go back', click = Show } end
local function Show(title, Lines) ns.HereShow({ title = title, flat = false, Lines = Lines }, ns.Using() ~= 'mouse' or nil) end
local READING = { text = GREY:format('The quests are being read ...') }

function ns.QuestsHere(zone)
	Show('Quests In ' .. G.ZoneName(zone), function()
		local out = {}
		local function add(line) out[#out + 1] = line end
		local list, count = ns.QuestsOf(zone)
		if not list then return { READING } end
		for i = 0, LAST do if SECTIONS[i] then SECTIONS[i](add, list, zone, count) end end
		if #out == 0 then add({ text = GREY:format('Nothing here for you now.') }) end
		return out
	end)
end
-- Those for later, by what they wait for: the lowest level first.
local function Later(zone)
	Show('For Later In ' .. G.ZoneName(zone), function()
		local out = { Back('All Of Them', function() ns.QuestsHere(zone) end) }
		local list = Of(ns.QuestsOf(zone) or {}, function(one) return not one.now end)
		local need = {}
		for _, one in ipairs(list) do need[one] = Need(one.id) * 100 + (Level(one.id) or 0) end
		table.sort(list, function(a, b)
			if need[a] ~= need[b] then return need[a] < need[b] end
			return a.id < b.id
		end)
		for _, one in ipairs(list) do out[#out + 1] = Line(one, Waits(one.id)) end
		return out
	end)
end

-- (a heading and its quests)
local function Head(add, title, list)
	for i, one in ipairs(list) do
		if i == 1 then add({ head = true, text = title }) end
		add(Line(one, not one.now and Waits(one.id) or nil))
	end
end
-- (those for more than one player are kept apart: a group's, a dungeon's or a raid's)
SECTIONS[1] = function(add, list) Head(add, 'To Pick Up Now', Near(Of(list, function(one) return one.now and one.kind ~= 'group' end))) end
SECTIONS[2] = function(add, list)
	for i, one in ipairs(Near(Of(list, function(one) return one.now and one.kind == 'group' end))) do
		if i == 1 then add({ head = true, text = 'For A Group' }) end
		local dungeon, level = ns.DungeonOfArea(Get('Quest', one.id, 'zoneOrSort')), Level(one.id)
		add(Line(one, (level and ('level %d'):format(level) or '') .. (dungeon and (', in %s'):format(ns.InsideMapOf(dungeon).name) or '')))
	end
end
SECTIONS[9] = function(add, list, zone)
	local n = #Of(list, function(one) return not one.now end)
	if n > 0 then add({ icon = 'bang', apart = true, tint = { 0.7, 0.66, 0.58 }, text = ns.Count(n, '1 More For Later', '%d More For Later'), does = 'list them, with what each waits for', click = function() Later(zone) end }) end
	local open = rawget(_G, 'PatchwerkForever_Thread_Routes_ZoneOpen')
	local ui = open and ns.MapOfZone(zone)
	if ui then add({ icon = 'note', text = "Routes' List Of Them", does = "open the window of the zone's quests, to plan a route", click = function() ns.Try('the zone quests', open, ui) end }) end
end
local function There() return ns.LoreKnown() and ns.ZoneMeant() and G.ZoneName(ns.ZoneMeant()) end
ns.FindPage('Quests To Pick Up', 'new quests available', There, function() ns.QuestsHere(ns.ZoneMeant()) end)

---------------------------------------------------------------------------
-- Soon
---------------------------------------------------------------------------
-- What opens with your next two levels, and what opens when a quest you have now is handed in.
local SOON, EACH = 2, 12
local function Soon(list)
	local me = ns.MyLevel()
	local out = { after = {} }
	if not me then return out end
	for _, one in ipairs(list) do
		if not one.now then
			local need, waits = Need(one.id), ns.QuestNeeds(one.id)
			if #waits == 0 and need > me and need <= me + SOON then
				out[need] = out[need] or {}
				table.insert(out[need], one)
			elseif need <= me and #waits == 1 and db.InLog(waits[1]) then
				table.insert(out.after, one)
			end
		end
	end
	return out
end
SECTIONS[7] = function(add, list)
	local soon = Soon(list)
	Head(add, 'After Those You Have', Near(soon.after))
	for level = (ns.MyLevel() or 0) + 1, (ns.MyLevel() or 0) + SOON do
		for i, one in ipairs(Near(soon[level] or {})) do
			if i == 1 then add({ head = true, text = 'At Level ' .. level }) end
			add(Line(one))
		end
	end
end
-- The same of all zones.
ns.FindPage('Quests That Open Soon', 'next level later new quests', function() return ns.LoreKnown() and '' end, function()
	Show('Quests That Open Soon', function()
		local all = ns.QuestsAll()
		if not all then return { READING } end
		local out = {}
		local soon = Soon(all)
		local function Part(title, list)
			if #list == 0 then return end
			out[#out + 1] = { head = true, text = title }
			for i, one in ipairs(Near(list)) do if i <= EACH then out[#out + 1] = Line(one) end end
			if #list > EACH then out[#out + 1] = { text = GREY:format(('and %d more, further away'):format(#list - EACH)) } end
		end
		Part('After Those You Have', soon.after)
		for level = (ns.MyLevel() or 0) + 1, (ns.MyLevel() or 0) + SOON do Part('At Level ' .. level, soon[level] or {}) end
		if #out == 0 then out[1] = { text = GREY:format('Nothing new opens with your next two levels.') } end
		return out
	end)
end)

---------------------------------------------------------------------------
-- Worth a detour
---------------------------------------------------------------------------
-- The experience a quest gives at its level, where QuestieDB knows it (it lessens for quests below you, as the game has it).
local xps
local function XP(id)
	if not xps then
		local data = db.Support and db.Support('QuestXP')
		xps = type(data) == 'table' and type(data.db) == 'table' and data.db or {}
	end
	local one = xps[id]
	local xp, level = type(one) == 'table' and tonumber(one[2]) or 0, Level(id) or ns.MyLevel() or 1
	local off = (ns.MyLevel() or level) - level
	return xp * (off <= 5 and 1 or math.max(0.1, 1 - 0.2 * (off - 5)))
end
ns.QuestXP = XP

-- Where quests to take now start close together: { { name, area or zone, list, xp, p, yards }, ... } on your continent, those first that
-- give most for the time: the way there, and about four minutes for each.
local LEAST, EACH_ONE, SHOWN = 3, 4, 12
function ns.QuestHubs()
	local c, me = G.MyPlace()
	local by, out = {}, {}
	for _, one in ipairs(c and ns.QuestsAll() or {}) do
		if one.now and one.kind ~= 'group' and G.continents[one.spot[1]] == c then
			local p = P(one)
			local _, zone, area = G.ZoneAt(p)
			local key = area or not ns.MapLevels(ns.MapOfZone(zone)) and zone       -- (open land is no place to ride to; a city has no levels)
			local hub = key and by[key]
			if key and not hub then
				hub = { name = area and ns.AreaName and ns.AreaName(area) or G.ZoneName(zone), zone = zone, list = {}, xp = 0 }
				by[key], out[#out + 1] = hub, hub
			end
			if hub then
				hub.list[#hub.list + 1] = one
				hub.xp = hub.xp + XP(one.id)
			end
		end
	end
	for i = #out, 1, -1 do
		local hub = out[i]
		if #hub.list < LEAST then
			table.remove(out, i)
		else
			hub.p = P(Near(hub.list)[1])
			local _, yards = ns.AwayFrom(hub.p)
			local _, _, riding = ns.Walk(yards or 0)
			hub.worth = (hub.xp > 0 and hub.xp or #hub.list * 100) / ((riding or 0) / 60 + EACH_ONE * #hub.list)
		end
	end
	table.sort(out, function(a, b)
		if a.worth ~= b.worth then return a.worth > b.worth end
		return a.name < b.name
	end)
	return out
end
local function Hubs() ns.HubsOpen() end
local function Hub(hub)
	Show('Quests From ' .. hub.name, function()
		local out = { Back('Worth A Detour', Hubs) }
		local still = {}
		for _, one in ipairs(ns.QuestsAll() or hub.list) do if one.now then still[one.id] = true end end
		for _, one in ipairs(Near(Of(hub.list, function(one) return still[one.id] end))) do out[#out + 1] = Line(one) end
		if #out == 1 then out[2] = { text = GREY:format('You have them all.') } end
		return out
	end)
end
function ns.HubsOpen()
	Show('Worth A Detour', function()
		if not ns.QuestsAll() then return { READING } end
		local out = {}
		for i, hub in ipairs(ns.QuestHubs()) do
			if i > SHOWN then break end
			out[i] = { icon = 'bang', key = hub.name, text = hub.name .. GREY:format(', ' .. ns.Count(#hub.list, '1 quest', '%d quests') .. (hub.xp >= 100 and (', %s experience'):format(ns.Grouped(math.floor(hub.xp / 50 + 0.5) * 50)) or '')),
				far = (ns.AwayFrom(hub.p)), does = 'show it on the globe, and list them', click = function()
					ns.GoToPlace({ name = hub.name, kind = 'Place', p = hub.p, reach = REACH * 2 }, true)
					Hub(hub)
				end }
		end
		if #out == 0 then out[1] = { text = GREY:format('Nowhere on this continent do several quests for you start together.') } end
		return out
	end)
end
ns.FindPage('Worth A Detour', 'many quests together towns with quests hub', function() return ns.LoreKnown() and '' end, ns.HubsOpen)
SECTIONS[8] = function(add) add({ icon = 'next', apart = true, text = 'Worth A Detour', does = 'list where several quests for you start together', click = ns.HubsOpen }) end

---------------------------------------------------------------------------
-- How far a zone is done
---------------------------------------------------------------------------
SECTIONS[0] = function(add, _, _, count)
	if count.all > 0 then add({ icon = 'done', text = count.done == count.all and 'All of its quests are done' or ('%d of %d done'):format(count.done, count.all), tip = { 'Of the quests that start here and are for your race and class. Daily ones and those of holidays are not counted.' } }) end
end
-- The zones you have done any of, the one with least left first; then those you have not begun, for your level.
local function ByZone()
	local out = {}
	local all = ns.QuestsAll()
	if not all then return { READING } end
	local begun, whole = {}, 0
	for map, data in pairs(ns.ZONES or {}) do
		for _, zone in ipairs(G.continents[map] and data.zones or {}) do
			local _, count = ns.QuestsOf(zone)
			if count.all > 0 and count.done > 0 then
				if count.done == count.all then whole = whole + 1 end
				begun[#begun + 1] = { zone = zone, count = count, name = G.ZoneName(zone), left = count.all - count.done }
			end
		end
	end
	table.sort(begun, function(a, b)
		local ad, bd = a.left == 0, b.left == 0
		if ad ~= bd then return bd end
		local pa, pb = a.count.done / a.count.all, b.count.done / b.count.all
		if pa ~= pb then return pa > pb end
		return a.name < b.name
	end)
	if whole > 0 then out[1] = { text = ns.Count(whole, '1 zone is done whole.', '%d zones are done whole.') } end
	for _, one in ipairs(begun) do
		out[#out + 1] = { icon = one.left == 0 and 'done' or 'bang', key = one.zone, text = one.name .. GREY:format((', %d of %d'):format(one.count.done, one.count.all)), far = one.left > 0 and ('%d left'):format(one.left) or '', does = 'show the zone, and list what is left',
			click = function()
				for map, data in pairs(ns.ZONES) do for _, zone in ipairs(data.zones) do if zone == one.zone then ns.GoToPlace(ns.ZonePlace(G.continents[map], zone), true) end end end
				ns.QuestsHere(one.zone)
			end }
	end
	if #out == 0 then out[1] = { text = GREY:format('You have handed in no quest yet.') } end
	return out
end
ns.FindPage('Zones By Quests Done', 'how far complete quests loremaster', function() return ns.LoreKnown() and '' end, function() Show('Zones By Quests Done', ByZone) end)

---------------------------------------------------------------------------
-- Your class
---------------------------------------------------------------------------
-- The quests only your class has: what is to be had, what waits, and what is done. Which ones they are is looked up once.
local classes, asked
local function ReadClass()
	local _, class = db.Me()
	local out = {}
	for _, id in ipairs(class and db.Ids('Quest') or {}) do
		ns.Breathe()
		local mask = Get('Quest', id, 'requiredClasses')
		-- (one that other classes may have too is not its own)
		if mask == class and ns.QuestForMe(id) then out[#out + 1] = id end
	end
	classes = out
end
-- (nil while they are read: a part at a time, Slowly.lua)
local function OfClass()
	if not classes and not asked then asked = true ns.Slowly(ReadClass, ns.HereStale) end
	return classes
end
ns.FindPage('Quests Of Your Class', 'class quests ' .. ((UnitClass and UnitClass('player')) or ''), function() return ns.LoreKnown() and '' end, function()
	Show('Quests Of Your Class', function()
		local all, mine = ns.QuestsAll(), OfClass()
		if not (all and mine) then return { READING } end
		local left, out, later, done = {}, {}, {}, {}
		for _, one in ipairs(all) do left[one.id] = one end
		local now = {}
		for _, id in ipairs(mine) do
			if db.Done(id) then done[#done + 1] = id elseif left[id] then table.insert(left[id].now and now or later, left[id]) end
		end
		local function add(line) out[#out + 1] = line end
		for _, one in ipairs(ns.QuestPlaces()) do
			for _, id in ipairs(mine) do if id == one.id then add(ns.QuestLine(one)) end end
		end
		Head(add, 'To Pick Up Now', Near(now))
		table.sort(later, function(a, b)
			if Need(a.id) ~= Need(b.id) then return Need(a.id) < Need(b.id) end
			return a.id < b.id
		end)
		Head(add, 'For Later', later)
		table.sort(done, function(a, b) return Need(a) < Need(b) end)
		for i, id in ipairs(done) do
			if i == 1 then add({ head = true, text = 'Done' }) end
			add({ icon = 'done', key = id, text = Name(id), far = Level(id) and ('level %d'):format(Level(id)) or '', does = 'open its page', click = function() ns.QuestOpen(id) end })
		end
		if #out == 0 then add({ text = GREY:format('Nobody has told of a quest for your class alone.') }) end
		return out
	end)
end)

---------------------------------------------------------------------------
-- In one round
---------------------------------------------------------------------------
-- A quest to pick up as a stop of My Route: at its giver, and once it is taken the base makes it that quest's own stop.
local route = ns.Base.MyRoute
route = type(route) == 'table' and route.Kind and route.Add and route or nil
if route then
	route:Kind('offer', { Name = function(stop) return Get('Quest', stop.id, 'name') end, Place = function(stop) return db.Place(stop.id, 'giver') end })
end
function ns.QuestToRoute(id)
	if ns.RouteAdd({ { kind = 'offer', id = id, name = Name(id) } }, function() return Name(id) .. ' is in My Route.' end) == 0 then ns.Say(Name(id) .. ' is in My Route already.') end
end
function ns.QuestRoutes(id) return route ~= nil and not db.Done(id) and not db.InLog(id) and db.Place(id, 'giver') ~= nil end

-- Your quests in a zone, the nearest first, and those to pick up that lie beside the way, in the order to walk them.
local MOST, BESIDE = 12, 200          -- stops; yards
function ns.QuestRound(zone)
	local c, _, x, y = G.MyPlace()
	if not (c and route) then return {} end
	local stops, near = {}, {}
	for _, one in ipairs(ns.QuestPlaces()) do
		if G.continents[one.map] == c and select(2, G.ZoneAt(one.p)) == zone then near[#near + 1] = { kind = 'quest', id = one.id, map = one.map, x = one.x, y = one.y } end
	end
	local function Off(one) return (one.x - x) ^ 2 + (one.y - y) ^ 2 end
	table.sort(near, function(a, b)
		if Off(a) ~= Off(b) then return Off(a) < Off(b) end
		return a.id < b.id
	end)
	for i = 1, math.min(MOST - 4, #near) do stops[i] = near[i] end
	local own = #stops
	for _, one in ipairs(Near(Of(ns.QuestsOf(zone) or {}, function(q) return q.now and q.kind ~= 'group' end))) do
		local sx, sy = one.spot[2], one.spot[3]
		local by = (sx - x) ^ 2 + (sy - y) ^ 2 < BESIDE ^ 2
		for i = 1, own do by = by or (stops[i].x - sx) ^ 2 + (stops[i].y - sy) ^ 2 < BESIDE ^ 2 end
		if by and #stops < MOST then stops[#stops + 1] = { kind = 'offer', id = one.id, name = Name(one.id), map = one.spot[1], x = sx, y = sy } end
	end
	return ns.Base.Guides.ShortOrder(stops, function(stop) return stop.map, stop.x, stop.y end) or stops
end
SECTIONS[6] = function(add, _, zone)
	local _, me = G.MyPlace()
	if not (route and me and select(2, G.ZoneAt(me)) == zone) then return end
	add({ icon = 'ring', apart = true, text = 'In One Round', tip = { 'Your quests here and those to pick up beside the way, nearest first, each next to the one before.' }, does = 'put them into My Route in that order', click = function()
		local stops = ns.QuestRound(zone)
		if #stops == 0 then return ns.Say('You have no quest here, and none to pick up is near.') end
		for _, stop in ipairs(stops) do stop.map, stop.x, stop.y = nil, nil, nil end
		if ns.RouteAdd(stops, function(n) return ns.Count(n, '1 stop is in My Route.', '%d stops are in My Route, in the order to walk them.') end) == 0 then ns.Say('They are in My Route already.') end
	end })
end
