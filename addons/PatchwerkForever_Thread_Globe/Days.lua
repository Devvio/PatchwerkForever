-- Globe (Thread): the days: what goes on in the world today and soon, by the game's own calendar and clock.
--
--     Today In The World
--     Hallow's End                                        5 more days
--     Coming Up
--     Darkmoon Faire                                      Monday, in 3 days
--
-- A holiday pressed has a page of its own: where it is held, and its quests that are yours to do, the nearest first
-- (with QuestieDB). Opened from What Is Here while there is a holiday, and by name in Find A Place. Nothing is read before the
-- globe is open, and the calendar only as the page or What Is Here asks for it.
local _, ns = ...
if not (ns.linked and ns.HereShow and ns.LoreOpen) then return end
local G, Marks = ns.G, ns.Marks
local db = ns.Base.QuestDB
local floor = math.floor
local GREY = ns.SOFT
local AHEAD = 30                      -- days looked ahead
local KEEP = 600                      -- seconds the calendar is kept for
local EACH = 500                      -- quests looked at a frame

local function light() return ns.Using() ~= 'mouse' or nil end
local function Show(title, Lines) ns.HereShow({ title = title, flat = false, Lines = Lines }, light()) end
local PAGE = { title = 'Today In The World', flat = false }
local function Back() return { icon = 'point', turn = math.pi / 2, text = 'Back To ' .. PAGE.title, does = 'go back', click = function() ns.DaysOpen() end } end

---------------------------------------------------------------------------
-- The calendar
---------------------------------------------------------------------------
local DAYS = { 'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday' }

-- The game's time now: { year, month, monthDay, weekday, hour, minute }; nil where it gives none.
local function Now()
	local clock = rawget(_G, 'C_DateAndTime')
	local t = type(clock) == 'table' and ns.Ask(clock.GetCurrentCalendarTime) or nil
	return type(t) == 'table' and ns.NumberOf(t.month) and ns.NumberOf(t.monthDay) and t or nil
end

-- (the calendar counts its months from the one it shows, which a player may have turned to another)
local function Month(cal, now, more)
	local shown = ns.Ask(cal.GetMonthInfo, 0)
	local off = 0
	if type(shown) == 'table' and ns.NumberOf(shown.month) and ns.NumberOf(shown.year) and ns.NumberOf(now.year) then
		off = now.year * 12 + now.month - shown.year * 12 - shown.month
	end
	local info = ns.Ask(cal.GetMonthInfo, off + more)
	return off + more, type(info) == 'table' and ns.NumberOf(info.numDays) or nil
end

-- The holidays of today and the days after it: { { title, from, to (days from today; to: as far as was looked), open (it goes
-- on after that), event }, ... }, the first to come first; nil where the game has no calendar.
local kept, keptAt, asked
function ns.Holidays()
	if kept and GetTime() - keptAt < KEEP then return kept end
	local cal = rawget(_G, 'C_Calendar')
	local now = Now()
	if not (now and type(cal) == 'table' and cal.GetNumDayEvents and cal.GetDayEvent) then return nil end
	if not asked then
		asked = true
		ns.Ask(cal.OpenCalendar)
	end
	local out, last = {}, {}
	local more, day = 0, now.monthDay
	local offset, days = Month(cal, now, 0)
	for d = 0, AHEAD do
		if days and day > days then
			more, day = more + 1, 1
			offset, days = Month(cal, now, more)
		end
		for i = 1, ns.NumberOf(ns.Ask(cal.GetNumDayEvents, offset, day)) or 0 do
			local event = ns.Ask(cal.GetDayEvent, offset, day, i)
			local title = type(event) == 'table' and (event.calendarType == nil or event.calendarType == 'HOLIDAY') and ns.TextOf(event.title)
			if title then
				local one = last[title]
				if one and one.to >= d - 1 then
					one.to = d
				else
					one = { title = title, from = d, to = d, event = event }
					out[#out + 1], last[title] = one, one
				end
			end
		end
		if not days and day >= 28 then break end          -- (a month without an end is not left)
		day = day + 1
	end
	table.sort(out, function(a, b)
		if a.from ~= b.from then return a.from < b.from end
		if a.to ~= b.to then return a.to < b.to end
		return a.title < b.title
	end)
	kept, keptAt = out, GetTime()
	return out
end

-- How long one goes on, or when it comes, in words.
local function When(one)
	if one.from == 0 then
		if one.to >= AHEAD then return 'for weeks' end
		return one.to == 0 and 'today only' or ns.Count(one.to, '1 more day', '%d more days')
	end
	local now = Now()
	local day = now and ns.NumberOf(now.weekday) and DAYS[(now.weekday - 1 + one.from) % 7 + 1]
	if one.from == 1 then return 'tomorrow' end
	return day and ('%s, in %d days'):format(day, one.from) or ('in %d days'):format(one.from)
end

---------------------------------------------------------------------------
-- What belongs to a holiday
---------------------------------------------------------------------------
-- By how its name begins: what its quests are sorted under in QuestieDB, or which of them they are (several share one sort); at:
-- someone who is there only then, and stands where it is held; say: what it is.
local SEASON = -22
local KNOWN = {
	{ 'Darkmoon Faire', sort = -364, at = 14823, say = 'A fair that moves between two camps.' },
	{ 'Lunar Festival', sort = -366, at = 15898, say = 'Elders to honor in every land.' },
	{ 'Midsummer', sort = -369, say = 'Bonfires in every land.' },
	{ "Children's Week", sort = -284, from = 171, to = 5502, without = { 3861, 3861 }, say = 'An orphan to show the world.' },
	{ "Hallow's End", sort = SEASON, from = 8311, to = 8409, also = { [1657] = true, [1658] = true }, say = 'Tricks and treats at the inns.' },
	{ 'Harvest Festival', sort = SEASON, from = 8149, to = 8150, say = 'Two heroes to honor.' },
	{ 'Love is in the Air', sort = SEASON, from = 8897, to = 9029, say = 'Gifts for the guards of the cities.' },
	{ 'Feast of Winter Veil', sort = SEASON, from = 6961, to = 8828, without = { 8149, 8409 }, also = { [79482] = true, [79483] = true, [79492] = true, [79495] = true, [79637] = true, [99145] = true }, say = 'Great-father Winter is in the cities.' },
	{ 'Noblegarden', say = 'Eggs are hidden in the first villages.' },
	{ 'Stranglethorn Fishing', at = 15077, say = 'From two in the afternoon, along the coast.' },
	{ 'New Year', sort = SEASON, from = 8860, to = 8861, say = 'Fireworks over the cities.' },
}
local function Known(title)
	for _, one in ipairs(KNOWN) do if title:sub(1, #one[1]) == one[1] then return one end end
end
local function Has(one, id)
	if one.also and one.also[id] then return true end
	if one.without and id >= one.without[1] and id <= one.without[2] then return false end
	return not one.from or id >= one.from and id <= one.to
end

-- The quests of every sort above, read once, a few hundred a frame: { [sort] = { ids } }.
local sorts, ids, at
local function Read()
	for i = at, math.min(#ids, at + EACH - 1) do
		local sort = db.Get('Quest', ids[i], 'zoneOrSort')
		if sorts[sort] then table.insert(sorts[sort], ids[i]) end
	end
	at = at + EACH
	if at > #ids then
		ids = nil
		ns.HereStale()
	end
end
ns.GlobeOn('frame', function() if ids then Read() end end)
-- The quests of a holiday you may do; nil while they are read.
local function Quests(one)
	if not (one and one.sort and ns.LoreKnown()) then return {} end
	if not sorts then
		sorts = {}
		for _, k in ipairs(KNOWN) do if k.sort then sorts[k.sort] = {} end end
		ids, at = db.Ids('Quest'), 1
	end
	if ids then return nil end
	local out = {}
	for _, id in ipairs(sorts[one.sort]) do
		if Has(one, id) and ns.QuestForMe(id) and not db.Done(id) then out[#out + 1] = id end
	end
	return out
end

-- A holiday's page.
local TICKETS = '^%d+ Tickets'         -- the fair's quests that only trade tickets for a prize: counted, not listed
local function Page(title)
	local one = Known(title)
	Show(title, function()
		local out = { Back() }
		local function add(line) out[#out + 1] = line end
		for _, day in ipairs(ns.Holidays() or {}) do if day.title == title then add({ icon = 'note', text = When(day):gsub('^%l', string.upper) }) break end end
		if one then add({ inset = true, text = GREY:format(one.say) }) end
		if one and one.at and ns.LoreKnown() then
			for i, spot in ipairs(ns.LoreSpots('Npc', { one.at })) do
				local p = Marks.Where(spot[1], spot[2], spot[3])
				if p then
					local _, zone = G.ZoneAt(p)
					local far, yards = ns.AwayFrom(p)
					add({ icon = 'flag', key = 'at' .. i, text = (i == 1 and 'Held in ' or 'or in ') .. G.ZoneName(zone), far = yards and far or 'on another continent', does = 'show it on the globe',
						click = function() ns.GoToPlace({ name = title, kind = 'Place', p = p }, true) end })
				end
			end
		end
		local list = Quests(one)
		if not ns.LoreKnown() then add({ text = GREY:format('With QuestieDB its quests are listed here.') }) return out end
		if not list then add({ text = GREY:format('Its quests are being read ...') }) return out end
		local now, later, prizes, mine = {}, 0, 0, ns.MyLevel() or 60
		for _, id in ipairs(list) do
			local need = ns.NumberOf(db.Get('Quest', id, 'requiredLevel')) or 0
			if (ns.TextOf(db.Get('Quest', id, 'name')) or ''):find(TICKETS) then
				prizes = prizes + 1
			elseif need > mine then
				later = later + 1
			elseif #ns.QuestNeeds(id) == 0 then
				local spot, yards = ns.LoreNearest('Quest', { id })
				if spot then now[#now + 1] = { id = id, spot = spot, now = true, yards = yards or 1e9 } end
			end
		end
		table.sort(now, function(a, b) return a.yards ~= b.yards and a.yards < b.yards or a.yards == b.yards and a.id < b.id end)
		if #now > 0 then add({ head = true, text = 'Its Quests' }) end
		for _, quest in ipairs(now) do add(ns.OfferLine(quest)) end
		if prizes > 0 then add({ inset = true, text = GREY:format(ns.Count(prizes, 'And 1 prize for tickets', 'And %d prizes for tickets')) }) end
		if later > 0 then add({ inset = true, text = GREY:format(ns.Count(later, '1 more when you are higher', '%d more when you are higher')) }) end
		return out
	end)
end

---------------------------------------------------------------------------
-- The page of the days
---------------------------------------------------------------------------
local PARTS = {}                      -- its parts, in this order: functions of add
local function Day(one) return { icon = 'flag', key = one.title, text = one.title, far = When(one), does = 'list what belongs to it', click = function() Page(one.title) end } end
PARTS[1] = function(add)
	local list = ns.Holidays()
	local n = 0
	for _, one in ipairs(list or {}) do
		if one.from == 0 then
			n = n + 1
			add(Day(one))
		end
	end
	if n == 0 then add({ text = GREY:format(list and 'No holiday today.' or 'This game client has no calendar.') }) end
end
-- Coming Up: each holiday of the days ahead, once.
PARTS[2] = function(add)
	local seen, head = {}, false
	for _, one in ipairs(ns.Holidays() or {}) do
		if one.from > 0 and not seen[one.title] then
			if not head then add({ head = true, text = 'Coming Up' }) end
			head, seen[one.title] = true, true
			add(Day(one))
		end
	end
end
-- Starts Over: the dungeons and raids you are saved to, and when the day and the week of the game begin anew (each only where
-- it is of use to you: the day at your highest level, since the daily quests are then).
local TOP = 60
PARTS[3] = function(add)
	local clock = rawget(_G, 'C_DateAndTime') or {}
	local mine = {}
	for _, one in ipairs(ns.SavedAll and ns.SavedAll() or {}) do
		local mp = ns.InsideMapOf(one.id)
		mine[#mine + 1] = { icon = 'door', key = one.id, text = mp.name .. (one.all > 0 and GREY:format((', %d of %d fallen'):format(one.done, one.all)) or ''), far = 'in ' .. ns.Long(one.till - GetTime()),
			does = 'open its map', click = function() ns.InsideOpen(one.id) end }
	end
	local day, week = ns.NumberOf(ns.Ask(clock.GetSecondsUntilDailyReset)), ns.NumberOf(ns.Ask(clock.GetSecondsUntilWeeklyReset))
	if (ns.MyLevel() or 0) >= TOP then
		if day and day > 0 then mine[#mine + 1] = { icon = 'clock', text = 'Daily Quests', far = 'in ' .. ns.Long(day) } end
		if week and week > 0 then mine[#mine + 1] = { icon = 'clock', text = 'The Week Of The Raids', far = 'in ' .. ns.Long(week) } end
	end
	for i, line in ipairs(mine) do
		if i == 1 then add({ head = true, text = 'Starts Over' }) end
		add(line)
	end
end
-- World Bosses: the great ones that stand in the open lands, with their level, the nearest of the places each may be at, how
-- many those are, and when you met or slew them (RaresMet.lua).
local GREAT = { 6109, 12397, 14887, 14888, 14889, 14890 }
local FROM = 50                       -- from this level of yours on they stand on the page of the days
local function Great()
	local out = {}
	for _, id in ipairs(GREAT) do
		local name = ns.TextOf(db.Get('Npc', id, 'name'))
		local spot, yards = ns.LoreNearest('Npc', { id })
		local p = name and spot and Marks.Where(spot[1], spot[2], spot[3])
		if p then
			local n = #ns.LoreSpots('Npc', { id })
			local _, zone = G.ZoneAt(p)
			out[#out + 1] = { id = id, name = name, p = p, yards = yards, n = n, zone = G.ZoneName(zone) }
		end
	end
	table.sort(out, function(a, b) return (a.yards or 1e9) ~= (b.yards or 1e9) and (a.yards or 1e9) < (b.yards or 1e9) or (a.yards or 1e9) == (b.yards or 1e9) and a.name < b.name end)
	return out
end
local BOSSES = { title = 'World Bosses', flat = false }
function BOSSES.Lines()
	local out = { Back() }
	for _, one in ipairs(Great()) do
		local level = ns.NumberOf(db.Get('Npc', one.id, 'maxLevel'))
		local met = ns.RareMet and ns.RareMet({ one.id })
		local tip = { ns.RareMetSays and ns.RareMetSays({ one.id }) or nil }
		if one.n > 1 then table.insert(tip, 1, ('It may be at any of %d places; this is the nearest.'):format(one.n)) end
		out[#out + 1] = { icon = met == 'slain' and 'done' or 'boss', key = one.id, text = one.name .. GREY:format((level and ', level ' .. level or '') .. ', ' .. one.zone), far = one.yards and (ns.AwayFrom(one.p)) or 'on another continent',
			tip = tip, does = 'show where, and open its page', click = function()
				ns.GoToPlace({ name = one.name, kind = 'World Boss', p = one.p }, true)
				ns.LoreOpen('Npc', { one.id }, one.name)
			end }
	end
	return out
end
local function BossesOpen() ns.HereShow(BOSSES, light()) end
ns.FindPage(BOSSES.title, 'outdoor raid boss dragons', function() return ns.LoreKnown() and '' or nil end, BossesOpen)
PARTS[5] = function(add)
	if ns.LoreKnown() and (ns.MyLevel() or 0) >= FROM then add({ icon = 'boss', apart = true, text = 'World Bosses', does = 'list them, and where they stand', click = BossesOpen }) end
end
-- The Sky: day or night now and how long still; then where it rains, snows or blows, as you or your guild saw it in the last
-- half hour, and how long such weather usually lasts (Weather.lua).
PARTS[4] = function(add)
	if not ns.SunTurns then return end
	add({ head = true, text = 'The Sky' })
	local what, secs = ns.SunTurns()
	add({ icon = what == 'dusk' and 'sun' or 'moon', text = what == 'dusk' and 'It is day' or 'It is night', far = secs and ('%s in %s'):format(what == 'dusk' and 'night falls' or 'the sun rises', ns.Took(math.max(60, secs))) or nil,
		tip = not secs and { 'How long still is known once the globe has seen a dawn and a dusk.' } or nil })
	for _, one in ipairs(ns.WeatherList()) do
		local usual = one.lasts and ('usually lasts %s'):format(ns.Took(one.lasts)) or nil
		add({ icon = 'cloud', key = one.id, text = ('%s in %s'):format(one.words, one.name), far = one.on and one.lasts and one.lasts > one.on and ('about %s more'):format(ns.Took(one.lasts - one.on)) or usual,
			tip = { one.ago, usual and 'It ' .. usual .. '.' or nil }, does = 'show that zone', click = function() ns.GoToPlace({ name = one.name, kind = 'Zone', p = one.p, reach = 0.06 }, true) end })
	end
end
function PAGE.Lines()
	local out = {}
	for i = 1, #PARTS do PARTS[i](function(line) out[#out + 1] = line end) end
	return out
end
function ns.DaysOpen() ns.HereShow(PAGE, light()) end
ns.FindPage(PAGE.title, 'holidays events calendar days festival', function() return '' end, ns.DaysOpen)
-- What Is Here's line, while there is a holiday (Here.lua): its name.
function ns.DayLine()
	local today = {}
	for _, one in ipairs(ns.Holidays() or {}) do if one.from == 0 then today[#today + 1] = one end end
	if #today == 0 then return nil end
	return { icon = 'flag', text = today[1].title .. (#today > 1 and GREY:format((', and %d more'):format(#today - 1)) or ''), far = When(today[1]), does = #today > 1 and 'list what goes on today' or 'list what belongs to it',
		click = #today > 1 and ns.DaysOpen or function() Page(today[1].title) end }
end

local function Forget()
	kept = nil
	ns.HereStale()
end
Marks.On('CALENDAR_UPDATE_EVENT_LIST', Forget)
Marks.On('UPDATE_INSTANCE_INFO', function() if ns.HereShowing() == PAGE then ns.HereStale() end end)
