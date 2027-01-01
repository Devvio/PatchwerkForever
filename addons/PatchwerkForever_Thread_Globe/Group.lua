-- Globe (Thread): your group in one place.
--
--   Group            a button beside Quest Log while you are in a group (and Your Group in the Tools menu):
--                      Kargal        1,200 yards, The Barrens      a click turns the globe there
--                      Mira          in Gnomeregan (what else the game says, where it gives no place)
--                      Ping A Place, Ping Where I Am, Share My Route, Share This View
--   out of the       a pointer at the picture's edge toward each member of your party who is out of view, in
--   picture          their class's colour with how far; those who stand together share one. A ping out of view
--                    has one too, for as long as it shows. A click on it turns the globe there
--
-- A raid has no pointers for its members (there would be a ring of them), only the list, those nearest first.
-- Pings and sharing themselves are Together.lua's; the members' marks Places.lua's.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks and ns.PointTo and ns.GroupMenu) then return end
local G, Marks = ns.G, ns.Marks

local TOGETHER, TOGETHER_IN = 250, 50 -- yards: members this near each other share a pointer, out in the world and in a dungeon
local LISTED = 15                     -- members listed at most

-- Those whose place is known first, the nearest first; then the rest by name.
-- (dead: those who are down before all others)
local function Listed(dead)
	local out = ns.GroupPeople()
	for _, one in ipairs(out) do
		one.words, one.yards, one.near = ns.GroupWhere(one)
	end
	table.sort(out, function(a, b)
		if dead and a.dead ~= b.dead then return a.dead end
		if a.yards ~= b.yards then return (a.yards or 1e9) < (b.yards or 1e9) end
		return a.name < b.name
	end)
	return out
end

-- One of them shown: on the globe, or on the map of the dungeon or the battleground they are in.
local function Shows(one) return one.p ~= nil or ns.LandName(one.map) ~= nil end
local function Show(one) ns.ShowPlace(one.map, one.x, one.y, one.name, 'In Your Group') end

local LIGHT = { 1, 1, 1 }
local MEET = { title = 'Meet In The Middle', flat = false }
local function Build(root)
	root:CreateTitle('Your Group')
	local people = Listed()
	for i, one in ipairs(people) do
		if i > LISTED then break end
		local zone = one.p and one.yards and select(2, G.ZoneAt(one.p))
		local where = one.words .. (zone and (', ' .. G.ZoneName(zone)) or '')
		if one.dead then where = 'dead, ' .. where end
		local line = root:CreateButton(ns.With(ns.Coloured(one.colour or LIGHT, one.name), where),
			function() Show(one) end)
		if not Shows(one) and line and line.SetEnabled then line:SetEnabled(false) end
	end
	if root.CreateDivider then root:CreateDivider() end
	if #people > 0 and ns.TimesFrom then root:CreateButton(MEET.title, ns.MeetOpen) end
	ns.GroupMenu(root)
end

-- Your group in a dungeon's What Is Here (DungeonHere.lua): who is down first, then the nearest; add(line) for each.
local HERE = 10
local told                            -- (who was in it last, and who of them was down)
local function Who(people)
	local out = {}
	for i, one in ipairs(people) do out[i] = one.name .. (one.dead and '+' or '') .. (one.off and '-' or '') end
	table.sort(out)
	return table.concat(out, ' ')
end
local function HowFar(one)
	one.map, one.x, one.y = ns.UnitGround(one.unit)
	one.p = ns.Marks.Where(one.map, one.x, one.y)
	local words, _, near = ns.GroupWhere(one)
	return near or words
end
function ns.GroupLines(add)
	local people = Listed(true)
	told = #people > 0 and Who(people) or nil
	if told then add({ head = true, text = 'Your Group' }) end
	for i, one in ipairs(people) do
		if i > HERE then
			add({ inset = true, text = ('and %d more'):format(#people - HERE) })
			break
		end
		add({ icon = one.dead and 'dead' or 'person', tint = not one.dead and one.colour or nil, text = one.dead and one.name .. ', dead' or one.name, far = one.near or one.words, Far = function() return HowFar(one) end,
			tip = one.class and { one.class } or nil, does = Shows(one) and 'show where' or nil, click = Shows(one) and function() Show(one) end or nil })
	end
end
-- (they walk: only how far they are is written again, by Here.lua. They fall, or come: the list is made anew)
local since = 0
ns.GlobeOn('frame', function(elapsed)
	if not told then return end
	since = since + (elapsed or 0)
	if since < 1 then return end
	since = 0
	if ns.DungeonUp() and Who(ns.GroupPeople()) ~= told then ns.HereStale() end
end)

-- Whether a place is a town one may meet in: with a flight point of your side, or an inn of it (known with QuestieDB).
local NEAR = 300                      -- yards from its middle
local function Towns()
	local spots = {}
	for _, one in pairs(ns.FlightPoints()) do spots[#spots + 1] = one end
	for _, one in ipairs(ns.ServicesThat and ns.ServicesThat('inn', 99) or {}) do
		local map, x, y = ns.Marks.Place(one.p)
		if map then spots[#spots + 1] = { map = map, x = x, y = y } end
	end
	return function(map, x, y)
		for _, one in ipairs(spots) do if one.map == map and (one.x - x) ^ 2 + (one.y - y) ^ 2 < NEAR * NEAR then return true end end
		return false
	end
end
-- Meet In The Middle: the towns your whole party is soonest at, by the time of whoever takes longest. Each is taken to have
-- the flights you have, and to go as fast as you.
local TOWNS = 8
local function Together()
	local c, _, x, y = G.MyPlace()
	local all, lost = {}, {}
	if c then all[1] = { name = 'You', go = ns.TimesFrom({ map = c.map, x = x, y = y }) } end
	for _, one in ipairs(ns.GroupPeople()) do
		-- (of a raid, your own party)
		if one.party and not one.off then
			if one.p then all[#all + 1] = { name = one.name, go = ns.TimesFrom(one) } else lost[#lost + 1] = one.name end
		end
	end
	return all, lost
end
function MEET.Lines()
	local all, lost = Together()
	local out, towns, Fit = {}, {}, Towns()
	for _, town in ipairs(#all > 1 and ns.TownPlaces() or {}) do
		if town.town and not (ns.TownTheirs and ns.TownTheirs(town)) then
			local map, x, y = ns.Marks.Place(town.p)
			local to, last, tip = { map = map, x = x, y = y }, 0, {}
			if not Fit(map, x, y) then last = nil end
			for i, one in ipairs(last and all or {}) do
				local secs = one.go(to)
				if not secs then last = nil break end
				last, tip[i] = math.max(last, secs), one.name .. ': ' .. ns.Took(math.max(1, secs))
			end
			if last then towns[#towns + 1] = { town = town, last = last, tip = tip } end
		end
	end
	table.sort(towns, function(a, b) return a.last < b.last end)
	for i = 1, math.min(TOWNS, #towns) do
		local one = towns[i]
		out[i] = { icon = 'place', key = one.town.name, text = one.town.name, far = 'all there in ' .. ns.Took(math.max(1, one.last)), tip = one.tip, does = 'show it, and how to send it to your group',
			click = function() ns.GoToPlace({ name = one.town.name, kind = 'Place', p = one.town.p }, true) end }
	end
	if #out == 0 then out[1] = { text = ns.SOFT:format('The game does not say where any of your group is.') } end
	if #lost > 0 then out[#out + 1] = { text = ns.SOFT:format('Left out, their place is not known: ' .. table.concat(lost, ', ')) } end
	return out
end
function ns.MeetOpen() ns.HereShow(MEET, ns.Using() ~= 'mouse' or nil) end
ns.FindPage(MEET.title, 'group gather together meeting', function() return #ns.GroupPeople() > 0 and '' or nil end, ns.MeetOpen)

function ns.GlobeGroupMenu(owner) G.Menu(owner, Build) end

local made
local function Button()
	made = made or ns.GlobeButton('group', 'Group', ns.GlobeGroupMenu,
		'Where your group is, pinging a place for them, and sharing your route or this view. Alt-click on the map pings at once.')
	ns.GlobeButtonOn('group', ns.PingSeen())
end
ns.GlobeOn('show', Button)
Marks.On('GROUP_ROSTER_UPDATE', function() if made then Button() end end)

ns.GlobeOn('tools', function(root)
	if ns.PingSeen() then Build(root:CreateButton('Your Group')) end
end)

---------------------------------------------------------------------------
-- Out of the picture
---------------------------------------------------------------------------
local bands, bandsAt = {}, 0           -- the party, those who stand together as one: read again each second, as their marks are
local function Bands()
	if GetTime() - bandsAt < 1 then return bands end
	bands, bandsAt = {}, GetTime()
	for _, one in ipairs(ns.GroupPeople()) do
		local with
		for _, band in ipairs(one.map and bands or {}) do
			if band.map == one.map and (band.x - one.x) ^ 2 + (band.y - one.y) ^ 2 < (one.p and TOGETHER or TOGETHER_IN) ^ 2 then with = band end
		end
		if with then
			with.name = with.name .. ', ' .. one.name
		elseif one.map then
			bands[#bands + 1] = { id = 'group' .. (#bands + 1), map = one.map, x = one.x, y = one.y, p = one.p or { land = one.map, x = one.x, y = one.y }, name = one.name, colour = one.colour or LIGHT, words = (ns.Away(one.map, one.x, one.y)) }
		end
	end
	return bands
end
Marks.On('GROUP_ROSTER_UPDATE', function() bandsAt = 0 end)
ns.PointTo(3, function(add)
	if not ns.Get('globePeople') or IsInRaid and IsInRaid() then return end
	for _, band in ipairs(Bands()) do add(band.id, band.p, band.name, band.words, band.colour) end
end)
