-- Globe (Thread): the quickest way from one place to another: on foot, flying, by ship, by hearthstone, as one answer with its
-- steps and its time.
--
--     The Way To Booty Bay
--     About 9 min                                          1s 20c  (what its flights cost)
--     Walk to The Crossroads                              30 sec
--     Fly to Ratchet                                       1 min
--     Boat to Booty Bay                                    5 min   (with the wait for it, where it is known)
--     Walk on to Booty Bay                                40 sec
--     Without your hearthstone                            12 min
--
-- The card of a place says the whole in one line, and its button The Way There opens this. The flights and the ships are those
-- Routes (Thread) knows; flight points only those you have. A walk is
-- taken as straight, as everywhere on the globe.
local _, ns = ...
if not (ns.linked and ns.HereShow and ns.FlightNet) then return end
local G, Marks = ns.G, ns.Marks
local sqrt, huge, floor = math.sqrt, math.huge, math.floor
local GREY, RED = ns.SOFT, '|cffff8a6a%s|r'

local FOOT = 7                        -- yards a second on foot
local BOARD, CAST = 12, 12            -- seconds to speak to a flight master; to use the hearthstone
local GHOST = 1.25                    -- a ghost runs so much quicker, and that is all it can do
local KEEP = 20                       -- seconds the points and ships are kept for
local AGAIN = 4                       -- and an answer

-- How fast you go over land: as you were last seen to ride, else on foot.
local function Speed() return FOOT * math.max(1, ns.NumberOf(ns.Mine().rides) or 1) end
Marks.On('PLAYER_MOUNT_DISPLAY_CHANGED', function()
	if not ns.Ask(IsMounted) or UnitOnTaxi and ns.Ask(UnitOnTaxi, 'player') then return end
	local ok, _, run = pcall(GetUnitSpeed or error, 'player')
	run = ok and ns.NumberOf(run)
	if run and run > FOOT * 1.3 and run < FOOT * 2.2 then ns.Mine().rides = floor(run / FOOT * 100 + 0.5) / 100 end
end)

local STOPS = { boat = 'the dock at %s', zeppelin = 'the tower at %s', tram = 'the tram at %s' }
-- Every place one changes at: { map, x, y, name, ways = { { to (its number), secs, kind, c, index } } }.
local nodes, nodesAt
local function Nodes()
	if nodes and GetTime() - nodesAt < KEEP then return nodes end
	nodes, nodesAt = {}, GetTime()
	local of = {}
	for id, one in pairs(ns.FlightPoints()) do
		if one.known then
			nodes[#nodes + 1] = { map = one.map, x = one.x, y = one.y, name = ns.FlightName(one), flight = id, ways = {} }
			of[id] = #nodes
		end
	end
	for id, at in pairs(of) do
		for to, secs in pairs(ns.FlightNet(id)) do
			if of[to] then table.insert(nodes[at].ways, { to = of[to], secs = secs, kind = 'flight' }) end
		end
	end
	for _, c in ipairs(ns.Crossings()) do
		local stops = {}
		for i, stop in ipairs(c.stops or {}) do
			nodes[#nodes + 1] = { map = stop.map, x = stop.x, y = stop.y, name = stop.name, dock = STOPS[c.kind] or STOPS.boat, ways = {} }
			stops[i] = #nodes
		end
		for _, ride in ipairs(c.rides or {}) do
			if stops[ride.from] and stops[ride.to] then
				table.insert(nodes[stops[ride.from]].ways, { to = stops[ride.to], secs = (tonumber(c.wait) or 0) + (tonumber(ride.secs) or 120), ride = tonumber(ride.secs) or 120, kind = c.kind or 'boat', c = c, index = ride.from })
			end
		end
	end
	return nodes
end

local function Apart(a, b) return a.map == b.map and sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) or nil end
-- How long it is to every node from a place, and by which one it is come to: { { secs, by (a node, 0: the start), way } }.
-- stone: the seconds until the hearthstone works, where it may be used from there.
local function Spread(from, stone)
	local all, speed = Nodes(), Speed()
	local best, done = {}, {}
	local function Walk(a, secs, by)
		for i, b in ipairs(all) do
			local yards = not done[i] and Apart(a, b)
			if yards then
				local t = secs + yards / speed + (b.flight and BOARD or 0)
				if not best[i] or t < best[i].secs then best[i] = { secs = t, by = by } end
			end
		end
	end
	Walk(from, 0, 0)
	local inn
	if stone then
		local name, p = ns.HearthPlace()
		local map, x, y
		if p then map, x, y = Marks.Place(p) end
		if map then
			inn = { map = map, x = x, y = y, name = name, secs = stone + CAST }
			for i, b in ipairs(all) do
				local yards = Apart(inn, b)
				local t = yards and inn.secs + yards / speed + (b.flight and BOARD or 0)
				if t and (not best[i] or t < best[i].secs) then best[i] = { secs = t, by = 0, inn = inn } end
			end
		end
	end
	while true do
		local at
		for i, one in pairs(best) do if not done[i] and (not at or one.secs < best[at].secs) then at = i end end
		if not at then break end
		done[at] = true
		local secs = best[at].secs
		for _, way in ipairs(all[at].ways) do
			-- (when the next ship leaves, where one was seen to)
			local t = secs + way.secs
			if way.c and ns.Sails then
				local leaves, sure = ns.Sails(way.c, way.index)
				if leaves and sure then t = secs + (leaves - secs) % math.max(1, 2 * (way.secs - way.ride)) + way.ride end
			end
			if not done[way.to] and (not best[way.to] or t < best[way.to].secs) then best[way.to] = { secs = t, by = at, way = way } end
		end
		Walk(all[at], secs, at)
	end
	return best, inn
end

-- The steps from there to a place: { secs, steps = { { kind ('walk', 'flight', 'boat', 'zeppelin', 'tram', 'hearth'), from, to, secs }, ... } };
-- nil where no way is known. Two flights after each other are one.
local function Steps(from, to, best, inn)
	local all, speed = Nodes(), Speed()
	local yards = Apart(from, to)
	local least, last, home = yards and yards / speed or huge, nil, nil
	for i, one in pairs(best) do
		local d = Apart(all[i], to)
		local t = d and one.secs + d / speed
		if t and t < least then least, last = t, i end
	end
	if inn then
		local d = Apart(inn, to)
		local t = d and inn.secs + d / speed
		if t and t < least then least, last, home = t, nil, inn end
	end
	if least == huge then return nil end
	local steps = {}
	local function Put(kind, a, b, secs)
		if kind == 'walk' and (secs < 5 and b ~= to or secs < 10 and a ~= from) then return end
		local after = steps[1]
		if kind == 'flight' and after and after.kind == 'flight' then
			after.from, after.secs = a, after.secs + secs
			return
		end
		table.insert(steps, 1, { kind = kind, from = a, to = b, secs = secs })
	end
	local start = last and all[last] or home or from
	Put('walk', start, to, least - (last and best[last].secs or home and home.secs or 0))
	while last do
		local one = best[last]
		local by = one.by > 0 and all[one.by] or one.inn or from
		Put(one.way and one.way.kind or 'walk', by, all[last], one.secs - (one.by > 0 and best[one.by].secs or one.inn and one.inn.secs or 0))
		if one.by > 0 then last = one.by else home, last = one.inn, nil end
	end
	if home then Put('hearth', from, home, home.secs) end
	return { secs = least, steps = steps }
end

-- The quickest way from you (or from: { map, x, y, name }) to a place { map, x, y, name }; bare: the hearthstone left alone.
local function Me()
	local c, _, x, y = G.MyPlace()
	return c and { map = c.map, x = x, y = y, name = 'Where You Are' } or nil
end
local kept = {}
function ns.Way(to, from, bare)
	local stone
	if not from and not bare then
		local words, ready = ns.HearthReady()
		stone = words and (ready and 0 or nil)
	end
	local start = from or Me()
	if not (start and to and G.continents[to.map]) then return nil end
	if not from and UnitIsGhost and ns.Ask(UnitIsGhost, 'player') then
		local yards = Apart(start, to)
		local secs = yards and yards / FOOT / GHOST
		return secs and { secs = secs, steps = { { kind = 'walk', from = start, to = to, secs = secs } } } or nil
	end
	local key = ('%d:%d:%d:%s:%d:%d:%s'):format(to.map, to.x, to.y, start.map, start.x, start.y, tostring(stone))
	local was = kept[key]
	if was and GetTime() - was.at < AGAIN then return was.way end
	if not was then
		local n = 0
		for _ in pairs(kept) do n = n + 1 end
		if n > 12 then kept = {} end
	end
	local best, inn = Spread(start, stone)
	kept[key] = { at = GetTime(), way = Steps(start, to, best, inn) or nil }
	return kept[key].way
end
-- How long it takes one to any place, from where they are: a function told a place; asked for many places at once.
function ns.TimesFrom(from)
	local best = Spread(from)
	return function(to)
		local speed = Speed()
		local yards = Apart(from, to)
		local least = yards and yards / speed or huge
		for i, one in pairs(best) do
			local d = Apart(Nodes()[i], to)
			if d then least = math.min(least, one.secs + d / speed) end
		end
		return least < huge and least or nil
	end
end
local function Forget() nodes, kept = nil, {} end
ns.GlobeOn('show', Forget)
Marks.On('TAXIMAP_CLOSED', Forget)

-- What a walk between two places goes through that is not for you: lands whose creatures begin above your level, the other
-- side's own lands, and its towns close by. In words, the first come to first.
local PACE, CLOSE = 100, 150          -- yards between two looks along the way; and this near a town is close by
local through = {}
function ns.Through(from, to)
	local yards = Apart(from, to)
	if not yards then return {} end
	local mine = ns.MyLevel() or 60
	local key = ('%d:%d:%d:%d:%d:%d'):format(from.map, from.x / 50, from.y / 50, to.x, to.y, mine)
	if through[key] then return through[key] end
	local out, seen, unsure = {}, {}, false
	local function Say(what, words) if not seen[what] then seen[what], out[#out + 1] = true, words end end
	local n = math.max(1, math.ceil(yards / PACE))
	for i = 0, n do
		local p = Marks.Where(from.map, from.x + (to.x - from.x) * i / n, from.y + (to.y - from.y) * i / n)
		local _, zone = G.ZoneAt(p)
		if zone and not seen[zone] then
			local low, high = ns.ZoneLevels(zone)
			local ui = ns.MapOfZone(zone)
			if ui and ns.ZoneTheirs(ui) then
				Say(zone, ('%s, land of the other side'):format(G.ZoneName(zone)))
			elseif low and low > mine then
				Say(zone, ('%s, level %d to %d'):format(G.ZoneName(zone), low, high))
			else
				seen[zone] = true
			end
		end
	end
	for _, town in ipairs(ns.TownPlaces()) do
		if town.map == from.map and town.town then
			local _, x, y = Marks.Place(town.p)
			local t = yards > 1 and math.max(0, math.min(1, ((x - from.x) * (to.x - from.x) + (y - from.y) * (to.y - from.y)) / (yards * yards))) or 0
			if (from.x + (to.x - from.x) * t - x) ^ 2 + (from.y + (to.y - from.y) * t - y) ^ 2 < CLOSE * CLOSE then
				local theirs = ns.TownTheirs(town)
				if theirs then Say(town.name, ('%s, a town of the other side'):format(town.name)) end
				unsure = unsure or theirs == nil
			end
		end
	end
	if not unsure then through[key] = out end
	return out
end
ns.GlobeOn('hide', function() through = {} end)

---------------------------------------------------------------------------
-- In words
---------------------------------------------------------------------------
local KINDS = { walk = { 'point', 'Walk to %s' }, flight = { 'flight', 'Fly to %s' }, boat = { 'boat', 'Boat to %s' }, zeppelin = { 'zeppelin', 'Zeppelin to %s' }, tram = { 'tram', 'Tram to %s' }, hearth = { 'inn', 'Hearthstone to %s' } }
local SAYS = { flight = 'fly from %s', boat = 'by boat from %s', zeppelin = 'by zeppelin from %s', tram = 'by tram from %s', hearth = 'by hearthstone' }

-- For the card: 'Quickest: fly from The Crossroads, 4 min'; nil where walking or riding straight there is quickest.
function ns.WaySays(at)
	local way = ns.Way(at)
	if not way then return nil end
	-- (one that saves hardly anything is not worth the change)
	local me = Me()
	local yards = me and Apart(me, at)
	if #way.steps < 2 or yards and way.secs > yards / Speed() * 0.9 then return nil end
	for _, step in ipairs(way.steps) do
		local words = SAYS[step.kind]
		if words then return ('Quickest: %s, about %s'):format(words:format(step.from.name or ''), ns.Took(way.secs)) end
	end
	return nil
end

-- And what the walk straight there goes through: 'Through Ashenvale, level 18 to 30', in red.
function ns.WayWarns(at)
	local me = Me()
	local words = me and ns.Through(me, at) or {}
	return words[1] and RED:format('Through ' .. words[1] .. (#words > 1 and (', and %d more'):format(#words - 1) or '')) or nil
end

local page = { flat = false }         -- to, from
function page.Lines()
	local out = {}
	local function add(line) out[#out + 1] = line end
	local way = ns.Way(page.to, page.from)
	if not way then return { { text = GREY:format('No way is known: with Routes (Thread) ships and flights are.') } } end
	-- (what its flights cost, as the flight masters asked when you were there last)
	local cost, sure = 0, true
	for _, step in ipairs(way.steps) do
		step.fare = step.kind == 'flight' and ns.Fare(step.from.flight, step.to.flight) or nil
		if step.fare then cost = cost + step.fare elseif step.kind == 'flight' then sure = false end
	end
	add({ icon = 'clock', text = 'About ' .. ns.Took(way.secs), far = cost > 0 and (sure and '' or 'more than ') .. ns.Coins(cost) or nil })
	local have = ns.NumberOf(ns.Ask(rawget(_G, 'GetMoney')))
	if have and have < cost then add({ inset = true, text = RED:format('You have too little for its flights') }) end
	for i, step in ipairs(way.steps) do
		local kind, one = KINDS[step.kind] or KINDS.boat, step.to
		local tip = step.kind == 'flight' and { step.fare and 'Costs ' .. ns.Coins(step.fare) or 'What it costs is known once you have been to that flight master.' } or nil
		add({ icon = kind[1], key = i, text = kind[2]:format(step.kind == 'walk' and (one.dock and one.dock:format(one.name) or one.flight and 'the flight master at ' .. one.name) or one.name or page.to.name), far = ns.Took(step.secs), tip = tip, does = 'show it on the globe', click = function()
			ns.GoToPlace({ name = one.name, kind = 'Place', p = Marks.Where(one.map, one.x, one.y), map = one.map, x = one.x, y = one.y }, true)
		end })
		for _, words in ipairs(step.kind == 'walk' and ns.Through(step.from, one) or {}) do
			add({ inset = true, text = RED:format('through ' .. words), tip = { 'As the crow flies: a road may go round it.' } })
		end
	end
	if way.steps[1].kind == 'hearth' then
		local other = ns.Way(page.to, nil, true)
		if other then add({ icon = 'point', apart = true, text = 'Without your hearthstone', far = ns.Took(other.secs) }) end
	end
	-- (the places where one changes, and the end: each by what is done there)
	if #way.steps > 1 then
		add({ icon = 'flag', apart = true, text = 'Add Its Steps To My Route', does = 'put each of its changes in My Route, and the place itself', click = function()
			local list = {}
			for _, step in ipairs(way.steps) do
				if step.kind ~= 'walk' and step.kind ~= 'hearth' then
					list[#list + 1] = { kind = 'spot', map = step.from.map, x = step.from.x, y = step.from.y, label = KINDS[step.kind][2]:format(step.to.name or page.to.name) }
				end
			end
			list[#list + 1] = { kind = 'spot', map = page.to.map, x = page.to.x, y = page.to.y, label = page.to.name }
			if ns.RouteAdd(list, function(n) return ns.Count(n, '1 step is in My Route.', '%d steps are in My Route.') end) == 0 then ns.Say('They are in My Route already.') end
		end })
	end
	add({ icon = 'ask', text = 'Begin Somewhere Else', does = 'name the place where the way begins', click = function()
		local to = page.to
		ns.FindAPlace({ hint = 'The way begins at ...', Done = function(one) if one.p or one.lore then ns.WayOpen(to, one) end end })
	end })
	if page.from then
		add({ icon = 'next', text = 'The Other Way Round', does = 'show the way back', click = function() ns.WayOpen(page.from, page.to) end })
		add({ icon = 'you', text = 'From Where You Are', does = 'show the way from you', click = function() ns.WayOpen(page.to) end })
	end
	return out
end
-- to, from (nil: you): each { name, p } or { name, map, x, y }.
local function Spot(one)
	if one.lore and not one.p then ns.LoreFill(one) end
	local map, x, y = one.map, one.x, one.y
	if not map and one.p then map, x, y = Marks.Place(one.p) end
	return map and { map = map, x = x, y = y, name = one.name } or nil
end
function ns.WayOpen(to, from)
	to, from = Spot(to), from and Spot(from) or nil
	if not to then return end
	page.to, page.from = to, from
	page.title = from and ('From %s To %s'):format(from.name, to.name) or 'The Way To ' .. to.name
	ns.HereShow(page, ns.Using() ~= 'mouse' or nil)
end
