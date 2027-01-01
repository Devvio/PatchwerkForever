-- Globe (Thread): ways from here: every way there is to get about from where you stand, in one list.
--
--     Ways From Here
--     Hearthstone: Orgrimmar                     ready        (or: ready in 23 min)
--     Fly from Crossroads                        60 yards     (the nearest flight point you know)
--         Orgrimmar                              about 2 min  (where it flies, the quickest first)
--         4 more places
--     Ratchet, boat to Booty Bay                 1,900 yards  (the docks, towers and trams of your continent)
--     Camp Taurajo, not yours yet                2,100 yards  (the nearest flight points still to find)
--
-- It is laid in What Is Here's panel (Here.lua): from Go To, and from the last line of What Is Here. A click on a line shows
-- the place on the globe. The flights and the docks come from Routes (Thread), through the
-- base; without it there are the hearthstone and the flight points the game itself shows.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks and ns.HereShow) then return end
local G, Marks = ns.G, ns.Marks

local PLACES, DOCKS, UNKNOWN = 6, 4, 3        -- lines of each at most
local GREY = ns.SOFT
local all                             -- every place the flight point flies to is listed
local ready                           -- when the hearthstone is ready, as the list says it

local LIST = { title = 'Ways From Here' }

local function Lines()
	local out = {}
	local function Add(line)
		if line.p and not line.click then
			line.name = line.name or line.text
			line.click, line.does = function() ns.GoToPlace(line, true) end, 'show it on the globe'
		end
		out[#out + 1] = line
	end

	local inn = ns.HearthName and ns.HearthName()
	if inn then
		local _, innAt = ns.HearthPlace()
		ready = ns.HearthReady()
		Add({ icon = 'hearth', file = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\hearth', text = 'Hearthstone: ' .. inn, name = inn, kind = 'Place', p = innAt,
			far = ready and ready:lower() or '' })
	end

	-- (the flight points and the docks of the continent you are on, the nearest first)
	local known, unknown, docks = {}, {}, {}
	local function Near(list, one, id)
		local _, off = ns.Away(one.map, one.x, one.y)
		if off then list[#list + 1] = { id = id, one = one, off = off } end
	end
	for id, one in pairs(ns.FlightPoints()) do Near(one.known and known or unknown, one, id) end
	for _, one in ipairs(ns.Docks()) do Near(docks, one) end
	for _, list in ipairs({ known, unknown, docks }) do table.sort(list, function(a, b) return a.off < b.off end) end

	local from = known[1]
	if from then
		local to = {}
		for id, secs in pairs(ns.FlightsFrom(from.id)) do to[#to + 1] = { one = ns.FlightPoints()[id], secs = secs } end
		table.sort(to, function(a, b) return a.secs < b.secs end)
		Add({ icon = 'flight', text = (#to > 0 and 'Fly from ' or 'Flight point: ') .. ns.FlightName(from.one), name = from.one.name, kind = 'Flight Point', p = from.one.p })
		local most = (all or #to == PLACES + 1) and #to or PLACES
		for i = 1, math.min(most, #to) do
			Add({ inset = true, text = ns.FlightName(to[i].one), name = to[i].one.name, kind = 'Flight Point', p = to[i].one.p, far = ns.Took(to[i].secs) })
		end
		if #to > PLACES + 1 then
			Add({ inset = true, text = GREY:format(all and 'Fewer places' or ('%d more places'):format(#to - PLACES)), does = all and 'list only the nearest' or 'list them all',
				click = function()
					all = not all
					ns.HereShow(LIST)
				end })
		end
	end
	for i = 1, math.min(DOCKS, #docks) do
		local one = docks[i].one
		local words = one.look.words:format(table.concat(one.to, ', '))
		local tip = {}
		for _, way in ipairs(one.ways) do
			local after, learned
			if ns.Sails then after, learned = ns.Sails(way.c, way.index) end
			if after and learned then tip[#tip + 1] = ('The next to %s leaves in %s'):format(way.to, ns.Took(after)) end
		end
		if #tip == 0 then tip[1] = one.waits end
		Add({ icon = one.look.icon, text = one.name .. GREY:format(', ' .. words:sub(1, 1):lower() .. words:sub(2)), name = one.name, kind = one.look.what,
			p = Marks.Where(one.map, one.x, one.y), tip = tip })
	end
	for i = 1, math.min(#unknown == UNKNOWN + 1 and #unknown or UNKNOWN, #unknown) do
		local one = unknown[i].one
		Add({ icon = 'flightoff', text = ns.FlightName(one) .. GREY:format(', not yours yet'), name = one.name, kind = 'Flight Point', p = one.p,
			tip = { 'Speak to the flight master there.' } })
	end
	if #unknown > UNKNOWN + 1 then Add({ inset = true, text = GREY:format(('%d more to find'):format(#unknown - UNKNOWN)), does = 'list them all', click = function() ns.FlightsToFind() end }) end
	if #out == 0 then Add({ text = GREY:format('No way is known from here but your feet.') }) end
	return out
end

LIST.Lines = Lines

-- Flight Points To Find: those of your side on your continent that are not yours yet; first those in lands of your level or
-- under it, the nearest first, each with the levels of its land.
local function Missing()
	local safe, later = {}, {}
	local mine = ns.MyLevel() or 60
	for _, one in pairs(ns.FlightPoints()) do
		local _, off = ns.Away(one.map, one.x, one.y)
		if off and not one.known then
			local _, zone = G.ZoneAt(one.p)
			local low, high = ns.ZoneLevels(zone)
			local list = low and low > mine and later or safe
			list[#list + 1] = { one = one, off = off, low = low or 0, zone = zone, levels = low and ('level %d to %d'):format(low, high) }
		end
	end
	table.sort(safe, function(a, b) return a.off < b.off end)
	table.sort(later, function(a, b) return a.low ~= b.low and a.low < b.low or a.low == b.low and a.off < b.off end)
	return safe, later
end
local FIND = { title = 'Flight Points To Find', flat = false }
function FIND.Lines()
	local out = {}
	local safe, later = Missing()
	local function Put(list)
		for _, at in ipairs(list) do
			local one = at.one
			out[#out + 1] = { icon = 'flightoff', key = one.name, text = ns.FlightName(one) .. (at.levels and GREY:format(', ' .. at.levels) or ''), far = (ns.Away(one.map, one.x, one.y)),
				tip = { G.ZoneName(at.zone), 'Speak to the flight master there.' }, does = 'show it on the globe',
				click = function() ns.GoToPlace({ name = one.name, kind = 'Flight Point', p = one.p }, true) end }
		end
	end
	Put(safe)
	if #safe > 1 then
		out[#out + 1] = { icon = 'flag', text = 'Add These To My Route', does = 'put them in My Route, in the order to walk them', click = function()
			local stops = {}
			for i, at in ipairs(safe) do stops[i] = { kind = 'spot', map = at.one.map, x = at.one.x, y = at.one.y, label = ns.FlightName(at.one) } end
			stops = ns.Base.Guides.ShortOrder(stops, function(stop) return stop.map, stop.x, stop.y end) or stops
			if ns.RouteAdd(stops, function(n) return ns.Count(n, '1 stop is in My Route.', '%d stops are in My Route, in the order to walk them.') end) == 0 then ns.Say('They are in My Route already.') end
		end }
	end
	if #later > 0 then
		out[#out + 1] = { head = true, text = 'In Lands Above Your Level' }
		Put(later)
	end
	if #out == 0 then out[1] = { text = GREY:format('Every one of this continent is yours.') } end
	return out
end
function ns.FlightsToFind() ns.HereShow(FIND, ns.Using() ~= 'mouse' or nil) end
ns.FindPage(FIND.title, 'flight master missing', function()
	local safe, later = Missing()
	return #safe + #later > 0 and #safe + #later .. ' not yours yet' or nil
end, ns.FlightsToFind)

-- Shown, or put away again.
function ns.WaysFromHere()
	all = nil
	ns.HereShow(ns.HereShowing() ~= LIST and LIST or nil)
end
-- (what a flight point or the hearthstone says has changed: told again soon)
local function Stale() if ns.HereShowing() == LIST or ns.HereShowing() == FIND then ns.HereStale() end end
Marks.On('TAXI_NODE_STATUS_CHANGED', Stale)
Marks.On('HEARTHSTONE_BOUND', Stale)
Marks.On('BAG_UPDATE_COOLDOWN', function() if ns.HereShowing() == LIST and ns.HearthReady() ~= ready then Stale() end end)
