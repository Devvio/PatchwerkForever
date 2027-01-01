-- Globe (Thread): a place's own page. Press a town's dot or any place's name on the land, and What Is Here's panel tells of
-- that place: how far it is and how to get there, its flight point, your quests to hand in there and those to pick up, and
-- who works there. Each line goes to what it names. The card of a place gone to by name has it behind What Is There.
--
-- What lies in a place is what stands on ground the globe's map data gives to it. What there is to pick up needs QuestieDB;
-- who works there is told by it too, and by whom you have dealt with (Met.lua).
local _, ns = ...
if not (ns.linked and ns.TownPlaces and ns.HereShow and ns.QuestLine) then return end
local G, Marks = ns.G, ns.Marks
local GREY = ns.SOFT
local MOST = 8                        -- quests to pick up named
local CLOSER = G.VIEW * 30            -- the zoom See It Close By goes to: the houses have their signs there

local NameAt = ns.AreaAt

-- What of a list stands there; `Of` gives where one is.
local function In(name, list, Of)
	local out = {}
	for _, one in pairs(list or {}) do
		local p = Of and Of(one) or one.p
		if p and NameAt(p) == name then out[#out + 1] = one end
	end
	return out
end

local function Go(name, kind, p) return function() ns.GoToPlace({ name = name, kind = kind, p = p }, true) end end

local work = {}                       -- by place: who works there, once all of them are known
local function Workers(town)
	if work[town.name] then return work[town.name], true end
	local all, whole = ns.Workers(town.map)
	if not whole then return {}, false end
	local list, seen, named = {}, {}, {}
	for _, one in ipairs(all) do
		-- (whose ground they stand on is looked up once: there are many of them)
		if one.area == nil then
			one.p = Marks.Where(town.map, one.x, one.y)
			one.area = NameAt(one.p) or false
		end
		if one.area == town.name and not seen[one.id] then
			seen[one.id] = true
			list[#list + 1] = { id = one.id, name = ns.WorkerName(one.id) or one.trade, trade = one.trade, p = one.p }
			named[list[#list].name] = true
		end
	end
	-- (and those you have dealt with yourself: Met.lua)
	for _, one in ipairs(In(town.name, ns.Met and ns.Met(town.map), function(one) return Marks.Where(town.map, one.x, one.y) end)) do
		if not named[one.name or ''] then list[#list + 1] = { name = one.name or one.trade, trade = one.trade, p = Marks.Where(town.map, one.x, one.y) } end
	end
	table.sort(list, function(a, b)
		if a.trade ~= b.trade then return a.trade < b.trade end
		return a.name < b.name
	end)
	if ns.WorkersKnown() then work[town.name] = list end
	return list, true
end

local function Lines(town)
	local out = {}
	local function add(line) out[#out + 1] = line end
	local map, x, y = Marks.Place(town.p)
	if ns.TownTheirs and ns.TownTheirs(town) then add({ icon = 'dead', text = '|cffff8a6aIts people will attack you|r', tip = { 'A town of the other side.' } }) end
	if ns.PlaceMissed and ns.PlaceMissed(town.name) then add({ icon = 'ask', tint = { 0.7, 0.66, 0.58 }, text = GREY:format('Not discovered yet') }) end
	add({ icon = 'pin', text = 'Take Me There', far = ns.Away(map, x, y), does = 'set your map pin there and lead you to it', click = function()
		if ns.PinIsAt(map, x, y) or ns.PinAt(map, x, y, town.name) then
			ns.PinTrack(true)
		else
			ns.Say('The game takes no map pin there, so it cannot lead you to it.')
		end
	end })
	add({ icon = 'point', text = 'How To Get There', does = 'show how far it is, and how long that takes', click = Go(town.name, 'Place', town.p) })
	add({ icon = 'place', text = 'See It Close By', does = 'go so close that its houses are seen', click = function()
		ns.UndoLook()
		G.GlideTo(town.p, CLOSER)
	end })
	for _, one in ipairs(In(town.name, ns.FlightPoints and ns.FlightPoints())) do
		add({ icon = one.known and 'flight' or 'flightoff', text = one.known and 'Flight Point' or 'Flight Point' .. GREY:format(', not yours yet'),
			does = 'show it on the globe', click = Go(ns.FlightName(one), 'Flight Point', one.p) })
	end
	for _, one in ipairs(In(town.name, ns.DungeonDoors and ns.DungeonDoors())) do
		add({ icon = 'door', text = one.name, far = one.kind, does = 'show it on the globe', click = Go(one.name, one.kind, one.p) })
	end
	local npcs = {}
	for _, one in ipairs((Workers(town))) do npcs[#npcs + 1] = one.id end
	local standing = ns.StandingLine and ns.StandingLine(npcs)
	if standing then add(standing) end
	local quests = In(town.name, ns.QuestPlaces())
	for i, one in ipairs(quests) do
		if i == 1 then add({ head = true, text = 'Your Quests There' }) end
		add(ns.QuestLine(one))
	end
	local now, later = {}, 0
	if ns.QuestsFrom then now, later = ns.QuestsFrom(town.id) end
	if #now + later > 0 then add({ head = true, text = 'Quests To Pick Up' }) end
	for i, one in ipairs(now) do
		if i <= MOST then add({ icon = 'bang', text = one.name, does = 'show who gives it on the globe', click = Go(one.name, 'Quest To Pick Up', one.p) }) end
	end
	if #now > MOST then add({ text = GREY:format(('and %d more'):format(#now - MOST)) }) end
	if later > 0 then add({ text = GREY:format(ns.Count(later, '1 for a later level', '%d for a later level')) }) end
	local list, whole = Workers(town)
	if #list > 0 or not whole then add({ head = true, text = 'Who Works There' }) end
	if not whole then add({ text = GREY:format('Looking who works there ...') }) end
	for _, one in ipairs(list) do
		add({ icon = ns.TradeIcon and ns.TradeIcon(one.trade) or 'person', text = one.name, far = one.trade, does = 'show it on the globe', click = Go(one.name, one.trade, one.p) })
	end
	return out
end

-- The page of a place, by its name; false where there is none of that name. The same again puts it away.
local up
function ns.TownPage(name, light)
	local town = ns.TownNamed(name)
	if not town then return false end
	if up and ns.HereShowing() == up and up.town == town then
		up = nil
		ns.HereShow(nil)
		return true
	end
	up = { title = town.name, town = town, Lines = function() return Lines(town) end }
	ns.HereShow(up, light)
	return true
end
ns.GlobeOn('frame', function() if up and ns.HereShowing() ~= up then up = nil end end)
ns.WorkersFor(function() return up ~= nil end, function()
	work = {}
	ns.HereStale()
end)

---------------------------------------------------------------------------
-- The towns' dots, and a press on a name
---------------------------------------------------------------------------
-- The places the game marks in the zone at the middle of the picture (Places.lua): those need no dot.
local marked = {}
function ns.TownsMarked(names)
	local same = true
	for name in pairs(names) do same = same and marked[name] end
	for name in pairs(marked) do same = same and names[name] end
	marked = names
	if not same then Marks.Changed('towns') end
end
local function Press(name) return function() ns.TownPage(name, G.ByKeys() or nil) end end
-- What a press on a mark that stands for a place does: its page, or nothing where it has none.
function ns.TownPress(name) return ns.TownNamed(name) and Press(name) or nil end

Marks.Source('towns', {
	order = 7,
	Shown = function() return ns.Get('globeNames') end,
	-- (a town with a flight point has that one's mark, and needs no dot: Next Mark would stop there twice)
	Key = function()
		local n = 0
		if ns.Get('globeFlights') then for _ in pairs(ns.FlightPoints and ns.FlightPoints() or {}) do n = n + 1 end end
		return n
	end,
	Fill = function(mark)
		local flights = {}
		if ns.Get('globeFlights') then
			for _, one in pairs(ns.FlightPoints and ns.FlightPoints() or {}) do
				flights[ns.FlightName(one)] = true
				flights[NameAt(one.p) or ''] = true
			end
		end
		for _, town in ipairs(ns.TownPlaces()) do
			if town.town and not marked[town.name] and not flights[town.name] then
				-- (one of the other side's has their sign: its people will attack you. Fight.lua)
				local theirs = ns.TownTheirs and ns.TownTheirs(town)
				mark({ p = town.p, icon = Marks.Icon(theirs and (ns.MySide() == 'Horde' and 'ally' or 'horde') or 'dot'), tint = not theirs and { 1, 0.95, 0.82 } or nil, size = theirs and 15 or 9, rank = 3, quiet = true,
					from = town.from, upto = ns.TOWN_GONE, name = town.name, what = theirs and ns.THEIR_TOWN or 'Town', lines = theirs and { 'Its people will attack you.' } or nil,
					does = { 'what is there' }, click = Press(town.name) })
			end
		end
	end,
})

-- The name pointed at lights up, and says what a press does.
local lit
local function Light(name)
	if name == lit then return end
	lit = name
	ns.TownLight(name)
	if name then ns.Tip((select(2, G.Frames())), 'ANCHOR_CURSOR', { name = name, does = { ns.FlatOn() and 'closer' or 'what is there' } }) else ns.TipOff() end
end
ns.GlobeOn('frame', function()
	local _, view = G.Frames()
	local other = Marks.Hot() ~= nil or ns.QuestAreaOver ~= nil and ns.QuestAreaOver()
	local over = not (other or G.ByKeys() or G.Turning() or ns.FlatOn() and not ns.QuartersUp()) and view:IsMouseOver() and not (ns.GlobeCovered and ns.GlobeCovered())
	if not over then
		-- (a mark or a quest's area pointed at has a tooltip of its own: that one stays)
		if lit and other then
			lit = nil
			ns.TownLight(nil)
		end
		return Light(nil)
	end
	local x, y = G.Pointer()
	Light(ns.TownNameAt(x, y, 0))
end)
ns.GlobeOn('hide', function() Light(nil) end)

ns.GlobeOn('press', function(button, x, y, byKey)
	if button ~= 'LeftButton' or ns.FlatOn() then return false end
	local name = ns.TownNameAt(x, y, byKey and 10 or 0)
	if not name then return false end
	return ns.TownPage(name, byKey or nil)
end)

-- For the checks outside the game.
function ns.TownsLit() return lit end
