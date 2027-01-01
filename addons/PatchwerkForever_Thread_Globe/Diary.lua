-- Globe (Thread): your last days, and what you did first.
--
--     Your Days                      Yesterday                                    Milestones
--     Today        3 quests          (the way you went, on its map)               Level 20
--     Yesterday    12 quests         2 h 10 min   8,400 experience                  4 March, Ashenvale
--     Monday       a level           In The Morning                               First Flight
--     Milestones                     You were in The Barrens and ...                20 February, The Barrens
--
-- A chapter of the book (Chapters.lua), a day told in the order it went. Shown on the globe from a day's page, the way you went that day lies on the globe as a dotted line. A day's zones, quests, levels,
-- deaths, dungeons and way are kept for the last seven days this character was played, and for each day you wrote a note on. Your place comes from the look Story.lua has every few seconds; nothing of its own runs here.
local _, ns = ...
if not (ns.linked and ns.HereShow and ns.Book) then return end
local G, Marks = ns.G, ns.Marks
local floor, max, abs = math.floor, math.max, math.abs
local GREY = ns.SOFT
local DAYS = 7                        -- days kept
local OLD = 80                        -- points of the way of a day older than that, kept for its note
local LONG = 2 * 3600                 -- seconds between two looks that are no playing any more (a computer asleep, its clock set anew)
local STRIDE = 120                    -- yards between two points of a day's way
local POINTS = 400                    -- points of it at most: then every second one goes, and the stride is twice as long
local LEAP = 1500                     -- farther than this from the last point, a new piece begins (a flight, a ship, a stone)
local MAP_HIGH, MAP_PART = 0.5, 0.42     -- a day's map: so high for its width, and no more than that part of the page
local TALE = 300                      -- what is noted of one day's order, after which zones are not
-- What an hour belongs to: until which, and how it is told.
local PARTS = { { 5, 'After Midnight' }, { 12, 'In The Morning' }, { 18, 'In The Afternoon' }, { 22, 'In The Evening' }, { 24, 'At Night' } }
local INK = { 0.72, 0.16, 0.10, 0.9 }

local function Clock() return ns.NumberOf(ns.Ask(rawget(_G, 'time'))) end
local function Date(how, t) return ns.TextOf(ns.Ask(rawget(_G, 'date'), how, t)) end
local function Kept()
	local mine = ns.Mine()
	if type(mine.days) ~= 'table' then mine.days = {} end
	return mine.days                  -- { { day = '2026-11-10', t, zones, quests, levels, deaths, dungeons, way, stride }, ... }, the last one last
end

-- One of the days, by its date; 'stones' is the page of milestones, 'week' that of all seven.
local function DayOf(key) for _, day in ipairs(Kept()) do if day.day == key then return day end end end
-- So many days before today, at noon (an hour more or less, as the clocks change, is the same day).
local function Before(days)
	local now = Clock()
	return now and now + (12 - (tonumber((Date('%H', now))) or 12)) * 3600 - days * 86400
end

-- The oldest goes once there are more than seven beside those you wrote a note on: these stay, their way in fewer points.
local function Forget(all)
	local plain, first = 0, nil
	for i, day in ipairs(all) do
		if not ns.NoteOf('days', day.day) then plain, first = plain + 1, first or i end
	end
	if plain > DAYS then table.remove(all, first) end
	for i = 1, #all - DAYS do
		local way, less = all[i].way, {}
		local every = math.ceil(#way / OLD)
		for n, p in ipairs(way) do if every < 2 or n % every == 1 or p[4] or n == #way then less[#less + 1] = p end end
		if every > 1 then all[i].way = less end
	end
end
-- Today's, made when something of it is noted.
local function Today()
	local t = Clock()
	local day = t and Date('%Y-%m-%d', t)
	if not day then return nil end
	local all = Kept()
	-- (by its date: a clock set back comes to a day that is there)
	local one = DayOf(day)
	if not one then
		one = { day = day, t = t, zones = {}, quests = {}, levels = {}, deaths = 0, dungeons = {}, way = {}, stride = STRIDE }
		all[#all + 1] = one
		Forget(all)
	end
	return one
end
-- How long you played, what you learned and what you earned that day: reckoned from one look to the next while the game runs
-- (after a login or a reload from what is there then).
local seen, xp, whole, coins
local function Count(day, leaving)
	local now = Clock()
	if day and now and seen and now > seen and now - seen < LONG then day.played = (day.played or 0) + now - seen end
	seen = now or seen
	-- (as you log out the game may have put the rest away already; it was told of each change)
	if leaving then return end
	local has, of, money = ns.NumberOf(ns.Ask(UnitXP, 'player')), ns.NumberOf(ns.Ask(UnitXPMax, 'player')), ns.NumberOf(ns.Ask(rawget(_G, 'GetMoney')))
	if day and has and xp and whole then
		local more = has >= xp and of == whole and has - xp or has ~= xp and max(0, whole - xp + has) or 0
		if more > 0 then day.xp = (day.xp or 0) + more end
	end
	xp, whole = has or xp, of or whole
	if day and money and coins and money ~= coins then day.money = (day.money or 0) + money - coins end
	coins = money or coins
end
local function Put(list, what)
	for _, one in ipairs(list) do if one == what then return end end
	list[#list + 1] = what
end

-- The day in its order: { { t, what, value, map, x, y }, ... }, what: 'zone', 'quest', 'level', 'death' or 'dungeon'.
local function Tell(day, what, value)
	day.tale = type(day.tale) == 'table' and day.tale or {}
	-- (with where it was: the last point of the way)
	local at = day.way[#day.way]
	if what ~= 'zone' or #day.tale < TALE then day.tale[#day.tale + 1] = { Clock(), what, value or false, at and at[1], at and at[2], at and at[3] } end
end
-- Where you are, every few seconds out of a fight and a flight (Story.lua).
function ns.DayStep(map, x, y)
	local c = G.continents[map]
	local day = c and Today()
	if not day then return end
	Count(day)
	local way = day.way
	local last = way[#way]
	local off = last and last[1] == map and ((last[2] - x) ^ 2 + (last[3] - y) ^ 2) ^ 0.5 or nil
	if off and off < day.stride then return end
	way[#way + 1] = { map, floor(x + 0.5), floor(y + 0.5), not (off and off < LEAP) or nil }      -- (the fourth: a new piece begins)
	if #way > POINTS then
		local less = {}
		for i, one in ipairs(way) do if i % 2 == 1 or one[4] then less[#less + 1] = one end end
		day.way, day.stride = less, day.stride * 2
	end
	local _, zone = G.ZoneAt(Marks.Where(map, x, y))
	if zone then
		Put(day.zones, zone.id)
		if day.at ~= zone.id then Tell(day, 'zone', zone.id) end
		day.at = zone.id
	end
	ns.First('land' .. map, c.name and 'First Steps In ' .. c.name or nil)
	if ns.DayShown() then Marks.Changed('diary') end
end

---------------------------------------------------------------------------
-- What you did first
---------------------------------------------------------------------------
-- { [what] = { t, map, x, y, words } }, by character.
local function Firsts()
	local mine = ns.Mine()
	if type(mine.firsts) ~= 'table' then mine.firsts = { since = Clock() } end
	return mine.firsts
end
function ns.First(what, words)
	local all = Firsts()
	if all[what] or not words then return end
	local map, x, y = ns.UnitGround('player')
	all[what] = { t = Clock(), map = G.continents[map or -1] and map or nil, x = x, y = y, words = words }
end

for _, event in ipairs({ 'PLAYER_XP_UPDATE', 'PLAYER_MONEY' }) do Marks.On(event, function() Count(Today()) end) end
Marks.On('PLAYER_LOGOUT', function()
	Count(Today(), true)
	ns.Book.NotesEnd()
end)
Marks.On('QUEST_TURNED_IN', function(id)
	local day = ns.NumberOf(id) and Today()
	if not day then return end
	Put(day.quests, id)
	Tell(day, 'quest', id)
	-- (every hundredth quest)
	local done = ns.Ask(C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs)
	local n = type(done) == 'table' and #done or 0
	local hundred = floor(n / 100) * 100
	if hundred > 0 and n - hundred < 3 then ns.First('quests' .. hundred, ('%s Quests Done'):format(ns.Grouped(hundred))) end
end)
Marks.On('PLAYER_LEVEL_UP', function(level)
	local day = ns.NumberOf(level) and Today()
	if not day then return end
	Put(day.levels, level)
	Tell(day, 'level', level)
	if level % 10 == 0 then ns.First('level' .. level, ('Level %d'):format(level)) end
end)
Marks.On('PLAYER_DEAD', function()
	local day = Today()
	if not day then return end
	day.deaths = day.deaths + 1
	Tell(day, 'death')
	local before = ns.Mine().deaths
	if not (type(before) == 'table' and before[1]) then ns.First('death', 'First Death') end
end)
Marks.On('PLAYER_MOUNT_DISPLAY_CHANGED', function()
	if ns.Ask(IsMounted) == true and not (UnitOnTaxi and ns.Ask(UnitOnTaxi, 'player')) then ns.First('ride', 'First Ride') end
end)
Marks.On('PLAYER_ENTERING_WORLD', function()
	Firsts()
	Count(seen and Today() or nil)
	local ok, name, kind = pcall(rawget(_G, 'GetInstanceInfo') or error)
	name, kind = ok and ns.TextOf(name), ok and ns.TextOf(kind)
	if not (name and (kind == 'party' or kind == 'raid')) then return end
	local day = Today()
	if day then
		Put(day.dungeons, name)
		if day.at ~= name then Tell(day, 'dungeon', name) end
		day.at = name
	end
	ns.First(kind, ('First %s: %s'):format(kind == 'raid' and 'Raid' or 'Dungeon', name))
end)
if type(rawget(_G, 'TakeTaxiNode')) == 'function' and hooksecurefunc then
	hooksecurefunc('TakeTaxiNode', function() ns.Try('the globe', ns.First, 'flight', 'First Flight') end)
end

---------------------------------------------------------------------------
-- The pages
---------------------------------------------------------------------------
local function light() return ns.Using() ~= 'mouse' or nil end
local function Name(day)
	local t = Clock()
	if t and Date('%Y-%m-%d', t) == day.day then return 'Today' end
	if t and Date('%Y-%m-%d', Before(1)) == day.day then return 'Yesterday' end
	-- (the last days you played, which may be weeks apart: a weekday only for this week's)
	if t and day.t and t - day.t < 6 * 86400 then return Date('%A', day.t) or day.day end
	local date = (Date('%d %B', day.t) or day.day):gsub('^0', '')
	return date
end
-- A zone by its number: its continent, and itself.
local function Zone(id)
	for map, data in pairs(ns.ZONES or {}) do
		for _, zone in ipairs(G.continents[map] and data.zones or {}) do if zone.id == id then return G.continents[map], zone end end
	end
end

local AROUND = 420                    -- yards of the land shown round a day's way, at least
local DAY = { flat = false }          -- day: whose page it is
local function Back() return { icon = 'point', turn = math.pi / 2, text = 'Back To Its Page', does = 'go back', click = function() ns.DiaryOpen(DAY.day.day) end } end
local function Yards(way)
	local yards = 0
	for i = 2, #way do
		if not way[i][4] then yards = yards + ((way[i][2] - way[i - 1][2]) ^ 2 + (way[i][3] - way[i - 1][3]) ^ 2) ^ 0.5 end
	end
	return yards
end
function DAY.Lines()
	local day = DAY.day
	local out = { Back() }
	local function add(line) out[#out + 1] = line end
	local yards = Yards(day.way)
	if yards >= 100 then add({ icon = 'you', text = ns.Grouped(floor(yards / 100 + 0.5) * 100) .. ' yards travelled', tip = { 'The dotted line on the globe is the way you went.' } }) end
	for _, level in ipairs(day.levels) do add({ icon = 'star', text = ('Reached level %d'):format(level) }) end
	if day.deaths > 0 then add({ icon = 'dead', text = ns.Count(day.deaths, 'Died once', 'Died %d times') }) end
	for _, name in ipairs(day.dungeons) do
		local dungeon = ns.InsideNamed and ns.InsideNamed(name)
		add({ icon = 'door', key = name, text = name, does = dungeon and 'open its map' or nil, click = dungeon and function() ns.InsideOpen(dungeon) end or nil })
	end
	for i, id in ipairs(day.zones) do
		local c, zone = Zone(id)
		local name = zone and G.ZoneName(zone)
		if i == 1 and name then add({ head = true, text = 'Where You Were' }) end
		if name then add({ icon = 'place', key = id, text = name, does = 'show that zone', click = function() ns.GoToPlace(ns.ZonePlace(c, zone), true) end }) end
	end
	for i, id in ipairs(day.quests) do
		if i == 1 then add({ head = true, text = 'Quests You Handed In' }) end
		local name = ns.LoreKnown() and ns.TextOf(ns.Base.QuestDB.Get('Quest', id, 'name')) or ns.TextOf(ns.Ask(C_QuestLog and C_QuestLog.GetTitleForQuestID, id))
		add({ icon = 'done', key = 'q' .. id, text = name or ('Quest %d'):format(id), does = name and ns.LoreKnown() and 'open its page' or nil, click = name and ns.LoreKnown() and function() ns.LoreOpen('Quest', { id }, name) end or nil })
	end
	if #out == 1 then add({ text = GREY:format('Nothing of it was noted.') }) end
	return out
end
local function Open(day)
	DAY.day, DAY.title = day, day.many or Name(day)
	ns.HereShow(DAY, light())
	Marks.Changed('diary')
	-- (the way you went, whole in the picture: that of the continent you were on last)
	local mid, all, map = { 0, 0, 0 }, {}, day.way[#day.way] and day.way[#day.way][1]
	for _, spot in ipairs(day.way) do
		local p = spot[1] == map and Marks.Where(spot[1], spot[2], spot[3])
		if p then
			all[#all + 1] = p
			for i = 1, 3 do mid[i] = mid[i] + p[i] end
		end
	end
	local d = (mid[1] ^ 2 + mid[2] ^ 2 + mid[3] ^ 2) ^ 0.5
	if #all < 2 or d == 0 then return end
	for i = 1, 3 do mid[i] = mid[i] / d end
	local reach = AROUND / G.RW
	for _, p in ipairs(all) do reach = math.max(reach, math.acos(math.min(1, G.Dot(mid, p))) * 1.15) end
	ns.UndoLook()
	G.GlideTo(mid, G.FitRadius(reach))
end
---------------------------------------------------------------------------
-- The chapter of them in the book (Chapters.lua)
---------------------------------------------------------------------------
-- 'The Barrens, Durotar and Ashenvale'
local function And(names)
	local out = { unpack(names) }
	local last = table.remove(out)
	return #out > 0 and table.concat(out, ', ') .. ' and ' .. last or last
end
-- '4 March', with the year where it is not this one.
local function On(t)
	local now = Clock()
	local same = now and Date('%Y', t) == Date('%Y', now)
	return ((Date(same and '%d %B' or '%d %B %Y', t) or ''):gsub('^0', ''))
end
local function LongDate(t) return ((Date('%A, %d %B %Y', t) or ''):gsub(' 0', ' ')) end
local function WayOut(go)
	ns.Book.CloseBook()
	go()
end
local function ZoneName(id)
	local _, zone = Zone(id)
	return zone and G.ZoneName(zone)
end
-- A quest handed in: its name, and its page where that is known.
local asked = {}                      -- the quests whose names the game was asked for
local function QuestName(id)
	local name = ns.LoreKnown() and ns.TextOf(ns.Base.QuestDB.Get('Quest', id, 'name')) or ns.TextOf(ns.Ask(C_QuestLog and C_QuestLog.GetTitleForQuestID, id))
	if not name and not asked[id] then
		asked[id] = true
		ns.Ask(C_QuestLog and C_QuestLog.RequestLoadQuestByID, id)
	end
	return name
end
Marks.On('QUEST_DATA_LOAD_RESULT', function(id) if asked[ns.NumberOf(id) or 0] then ns.Book.Stale() end end)
local function QuestLine(P, id)
	local name, known = QuestName(id), ns.LoreKnown()
	P.Line(name or ('Quest %d'):format(id), nil, name and known and function() ns.Book.Turn(id) end or nil, 'turn to its page')
end
-- A day's order told: its parts ('In The Morning'), each with its sentences and the quests handed in then.
--   { { head =, words = 'You were in The Barrens, reached level 16 and went on to Durotar.', quests = { id, ... } }, ... }
local function Parts(day)
	local out, part, last = {}, nil, nil
	for _, one in ipairs(type(day.tale) == 'table' and day.tale or {}) do
		local hour = one[1] and tonumber((Date('%H', one[1])))
		local head
		for _, p in ipairs(PARTS) do if not head and hour and hour < p[1] then head = p[2] end end
		if head and not (part and part.head == head) then
			part = { head = head, quests = {}, did = {} }
			out[#out + 1] = part
			last = nil
		end
		local did, what, value = part and part.did, one[2], one[3]
		if not did then                                     -- (the clock told nothing)
		elseif what == 'zone' then
			local name = ZoneName(value)
			if name and last == 'zone' then
				-- (from one into the next: one line of them, each named once)
				local to = did[#did].to
				local there = false
				for _, n in ipairs(to) do there = there or n == name end
				if not there then to[#to + 1] = name end
			elseif name then
				did[#did + 1] = { first = #out == 1 and #did == 0, to = { name } }
			end
			if name then last = 'zone' end
		elseif what == 'quest' then
			part.quests[#part.quests + 1] = value
		elseif what == 'level' then
			did[#did + 1] = { words = ('reached level %s'):format(tostring(value)) }
			last = what
		elseif what == 'dungeon' then
			did[#did + 1] = { words = ('went into %s'):format(tostring(value)) }
			last = what
		elseif last == 'death' then
			did[#did].times = did[#did].times + 1
		else
			did[#did + 1] = { words = 'died', times = 1 }
			last = what
		end
	end
	for _, p in ipairs(out) do
		local says, some = {}, {}
		for i, d in ipairs(p.did) do
			local words = d.words
			if d.to then words = (d.first and 'were in ' or #d.to > 1 and 'went on through ' or 'went to ') .. And(d.to) end
			if (d.times or 1) > 1 then words = words .. (d.times == 2 and ' twice' or (' %d times'):format(d.times)) end
			some[#some + 1] = words
			if #some == 3 or i == #p.did then
				says[#says + 1] = 'You ' .. And(some) .. '.'
				some = {}
			end
		end
		p.words = table.concat(says, ' ')
	end
	return out
end
local function Span(seconds)
	local minutes = floor(seconds / 60)
	return minutes >= 60 and ('%d h %d min'):format(floor(minutes / 60), minutes % 60) or minutes .. ' min'
end
-- Its figures, those that were noted.
local function Figures(P, day, yards)
	local figures = {}
	local function Figure(value, words) figures[#figures + 1] = { value, words } end
	if (day.played or 0) >= 60 then Figure(Span(day.played), 'played') end
	if (day.xp or 0) > 0 then Figure(ns.Grouped(day.xp), 'experience') end
	local money = day.money or 0
	if abs(money) >= 1 then Figure(ns.Coins(abs(money)), money > 0 and 'earned' or 'spent') end
	if yards >= 100 then Figure(ns.Grouped(yards), 'yards walked') end
	P.Figures(figures)
end
local function GlobeButton(P, day)
	if #day.way > 1 then P.Button('Show On Globe', function() WayOut(function() Open(day) end) end, 'Closes the book: the way you went lies on the globe.') end
end
local function MapOf(P, day, Named)
	local map = ns.Book.DayMap(day, P.Width(), P.Part(MAP_HIGH, MAP_PART), function() WayOut(function() Open(day) end) end, Named)
	if map then P.Frame(map, map:GetHeight()) end
end
local function Named(one)
	if one[2] == 'quest' then return (QuestName(one[3]) or 'A quest') .. ', handed in' end
	return one[2] == 'level' and ('Level %s'):format(tostring(one[3])) or 'You died here'
end

-- The seven days up to today as one day (many: what it is called): their ways, levels and deaths on one map.
local BARS = 0.24                     -- their columns: so high for the page's width
local WEEK = 'Seven Days'
local function Week()
	local now = Clock()
	local out = { day = 'week', many = WEEK, t = now, zones = {}, quests = {}, levels = {}, deaths = 0, dungeons = {}, way = {}, tale = {}, played = 0, xp = 0, money = 0, days = {} }
	local yards = 0
	for back = 6, 0, -1 do
		local t = Before(back)
		local day = t and DayOf(Date('%Y-%m-%d', t))
		out.days[#out.days + 1] = { t = t, day = day }
		if day then
			for _, list in ipairs({ 'zones', 'quests', 'levels', 'dungeons' }) do for _, one in ipairs(day[list]) do Put(out[list], one) end end
			for i, p in ipairs(day.way) do out.way[#out.way + 1] = i == 1 and { p[1], p[2], p[3], true } or p end
			for _, one in ipairs(type(day.tale) == 'table' and day.tale or {}) do if one[2] == 'level' or one[2] == 'death' then out.tale[#out.tale + 1] = one end end
			for _, sum in ipairs({ 'deaths', 'played', 'xp', 'money' }) do out[sum] = out[sum] + (day[sum] or 0) end
			yards = yards + Yards(day.way)
		end
	end
	return out, floor(yards / 100 + 0.5) * 100
end
local function WeekPage(P)
	local week, yards = Week()
	P.Title(WEEK, On(Before(6)) .. ' to ' .. On(week.t))
	MapOf(P, week, Named)
	Figures(P, week, yards)
	if week.played >= 60 then
		P.Head('How Long You Played')
		local list, most = {}, nil
		for i, one in ipairs(week.days) do
			local played = one.day and one.day.played or 0
			list[i] = { value = played, over = played >= 3600 and ('%.1f h'):format(played / 3600):gsub('%.0 h', ' h') or floor(played / 60) .. ' min', under = Date('%a', one.t) or '', name = one.day and Name(one.day) or Date('%A', one.t),
				says = Span(played), click = one.day and function() ns.DiaryOpen(one.day.day) end or nil }
			if played > 0 and (not most or played > most.value) then most = list[i] end
		end
		P.Frame(ns.Book.DayBars(list, P.Width(), P.Part(BARS, BARS)), P.Part(BARS, BARS))
		P.Aloud(('The longest was %s, %s.'):format(most.name, most.says))
	end
	local says = {}
	if #week.quests > 0 then says[#says + 1] = ('handed in %s'):format(ns.Count(#week.quests, 'a quest', '%d quests')) end
	if #week.levels > 0 then says[#says + 1] = ('reached level %d'):format(math.max(unpack(week.levels))) end
	if #week.dungeons > 0 then says[#says + 1] = 'went into ' .. And(week.dungeons) end
	if week.deaths > 0 then says[#says + 1] = ns.Count(week.deaths, 'died once', 'died %d times') end
	if #says > 0 then P.Gap(6) P.Say('You ' .. And(says) .. '.') end
	GlobeButton(P, week)
end
local function DayPage(day, P)
	P.Title(Name(day), LongDate(day.t))
	local yards = floor(Yards(day.way) / 100 + 0.5) * 100
	if Name(day) == 'Today' then Count(day) end
	local told = Parts(day)
	MapOf(P, day, Named)
	Figures(P, day, yards)
	P.Note('days', day.day)
	-- (what its order does not tell: all of a day noted before the order was, or the first part of one)
	local tells, deaths = { zone = {}, quest = {}, level = {}, dungeon = {} }, day.deaths
	for _, one in ipairs(type(day.tale) == 'table' and day.tale or {}) do
		if tells[one[2]] then tells[one[2]][one[3]] = true elseif one[2] == 'death' then deaths = deaths - 1 end
	end
	local function Rest(list, what)
		local out = {}
		for _, one in ipairs(list) do if not tells[what][one] then out[#out + 1] = one end end
		return out
	end
	local zones, says, quests, levels = {}, {}, Rest(day.quests, 'quest'), Rest(day.levels, 'level')
	for _, id in ipairs(Rest(day.zones, 'zone')) do zones[#zones + 1] = ZoneName(id) end
	if #zones > 0 then says[1] = 'You were in ' .. And(zones) .. '.' end
	for _, name in ipairs(Rest(day.dungeons, 'dungeon')) do says[#says + 1] = ('You went into %s.'):format(name) end
	if levels[1] then says[#says + 1] = (#levels > 1 and 'You reached levels %s.' or 'You reached level %s.'):format(And(levels)) end
	if deaths > 0 then says[#says + 1] = ns.Count(deaths, 'You died once.', 'You died %d times.') end
	if #told == 0 and #says == 0 and #quests == 0 then says[1] = 'Nothing of it was noted.' end
	if #told > 0 and (#says > 0 or #quests > 0) then P.Head('Before That') end
	if #says > 0 then P.Say(table.concat(says, ' ')) end
	if #quests > 0 then
		if #told > 0 then
			P.Say(ns.Count(#quests, 'You handed in a quest:', 'You handed in %d quests:'), 'soft', true)
		else
			P.Head(ns.Count(#quests, 'A Quest Handed In', '%d Quests Handed In'))
		end
		for _, id in ipairs(quests) do QuestLine(P, id) end
	end
	for _, p in ipairs(told) do
		P.Head(p.head)
		if p.words ~= '' then P.Say(p.words) end
		if #p.quests > 0 then P.Say(ns.Count(#p.quests, 'You handed in a quest:', 'You handed in %d quests:'), 'soft', true) end
		for _, id in ipairs(p.quests) do QuestLine(P, id) end
	end
	GlobeButton(P, day)
end
local ICONS = { ride = 'stable', flight = 'flight', party = 'door', raid = 'door', rare = 'boss', great = 'boss', death = 'dead' }
-- Milestones: every tenth level, and what this character did first, the last one first; each where it was.
local function Stones()
	local out = {}
	local function Add(words, one, icon) out[#out + 1] = { t = one.t or 0, text = words, icon = icon or 'star', p = one.map and Marks.Where(one.map, one.x, one.y) } end
	local mine = ns.Mine()
	local firsts, placed = Firsts(), {}
	-- (levels and deaths are kept where they were by Story.lua; inside a dungeon there is no such place)
	for _, one in ipairs(type(mine.levels) == 'table' and mine.levels or {}) do
		if one.level and one.level % 10 == 0 then
			placed['level' .. one.level] = true
			Add(('Level %d'):format(one.level), one)
		end
	end
	local death = type(mine.deaths) == 'table' and mine.deaths[1]
	if death and not (firsts.death and (firsts.death.t or 0) < (death.t or 0) - 90) then
		placed.death = true
		Add('First Death', death, 'dead')
	end
	for what, one in pairs(firsts) do if type(one) == 'table' and not placed[what] then Add(one.words, one, ICONS[what] or what:find('^land') and 'flag' or what:find('^quests') and 'done') end end
	table.sort(out, function(a, b)
		if a.t ~= b.t then return a.t > b.t end
		return a.text < b.text
	end)
	return out
end
local function StonesPage(P)
	local since = Firsts().since
	P.Title('Milestones', since and 'Noted since ' .. (Date('%d %B %Y', since) or ''):gsub('^0', '') or nil)
	local all = Stones()
	if #all == 0 then P.Say('None yet.', 'soft') end
	-- (the next one you come to)
	local level = ns.NumberOf(ns.Ask(UnitLevel, 'player'))
	local most = ns.NumberOf(ns.Ask(rawget(_G, 'GetMaxPlayerLevel'))) or 60
	local to = level and (floor(level / 10) + 1) * 10
	if to and to <= most then P.Say(('Next is level %d, %s away.'):format(to, ns.Count(to - level, 'one level', '%d levels')), 'soft', true) end
	for _, one in ipairs(all) do
		local zone = one.p and select(2, G.ZoneAt(one.p))
		P.Line(one.text, nil, one.p and function()
			WayOut(function() ns.GoToPlace({ name = one.text, kind = 'Milestone', p = one.p }, true) end)
		end or nil, 'show where it was', one.icon, On(one.t) .. (zone and ', ' .. G.ZoneName(zone) or ''))
	end
end
ns.Book.AddChapter({ key = 'days', tab = 'Your Days', title = 'Your Days', order = 4, empty = 'The first day is noted as you go.',
	says = 'The last days you played, and what you did first.',
	Rows = function()
		local out, all = {}, Kept()
		for i = #all, 1, -1 do
			local day = all[i]
			out[#out + 1] = { key = day.day, text = Name(day), note = ns.NoteOf('days', day.day), right = #day.quests > 0 and ns.Count(#day.quests, '1 quest', '%d quests') or #day.levels > 0 and 'a level' or ns.Count(#day.zones, '1 zone', '%d zones') }
		end
		if #all > 1 then out[#out + 1] = { key = 'week', text = WEEK, apart = true } end
		out[#out + 1] = { key = 'stones', text = 'Milestones', apart = #all == 1, right = tostring(#Stones()) }
		return out
	end,
	Hide = function(used) ns.Book.DayMapOff(used) end,
	Page = function(key, P, within) if within then ns.Book.QuestPage(within, P) elseif key == 'stones' then StonesPage(P) elseif key == 'week' then WeekPage(P) else DayPage(DayOf(key), P) end end })
function ns.MilestonesOpen() ns.Book.OpenChapter('days', 'stones') end
ns.FindPage('Milestones', 'first firsts memories achievements', function() return '' end, ns.MilestonesOpen)
function ns.DiaryOpen(day) ns.Book.OpenChapter('days', day) end
ns.FindPage('Your Days', 'your last days yesterday today diary journal journey', function() return #Kept() > 0 and '' or nil end, function() ns.DiaryOpen() end)

function ns.DayShown() return ns.HereShowing() == DAY end
local was = false
ns.GlobeOn('frame', function()
	if was and not ns.DayShown() then Marks.Changed('diary') end
	was = ns.DayShown()
end)
Marks.Source('diary', {
	order = 8,
	Shown = ns.DayShown,
	Fill = function(_, line)
		local at = {}
		local function Done()
			if #at > 1 then line({ at = at, colour = INK, width = 3, dashed = true }) end
			at = {}
		end
		for _, one in ipairs(DAY.day.way) do
			if one[4] then Done() end
			at[#at + 1] = Marks.Where(one[1], one[2], one[3])
		end
		Done()
	end,
})
