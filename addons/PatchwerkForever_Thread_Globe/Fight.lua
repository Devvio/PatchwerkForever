-- Globe (Thread): where to fight, and who is about.
--
--   Where To Fight     the ground with most creatures of your level near together and few that are too strong for you, the best
--                      for the way there first (from Who Lives Here)
--   Elite Ground       where more than one is needed (from For More Than One)
--   Around You         who stands within sight of you, the nearest first, with a word for those too strong (from What Is Here)
-- All of it out of who lives where (Wild.lua, Land.lua).
local _, ns = ...
if not (ns.linked and ns.LandCells and ns.WildHere) then return end
local G, Marks = ns.G, ns.Marks
local GREY = ns.SOFT

local STRETCH = 260                   -- yards: the squares looked at
local LEAST = 6                       -- creatures of your level a place to fight has at least
local MOST = 8                        -- places named
local ROUND = 1500                    -- yards of way that make a place half as good
local SIGHT = 120                     -- yards: about as far as one is seen by name

local function At(cell) return Marks.Where(cell.map, cell.x, cell.y) end
-- A stretch of ground by name: the place it lies in, and the zone only where it has none.
local function Name(p, zone)
	local name = ns.AreaAt and ns.AreaAt(p)
	return name and name ~= G.ZoneName(zone) and name or nil
end
local function Kinds(kinds, most)
	local words = {}
	for i = 1, math.min(most, #kinds) do words[i] = ('%s %s'):format(kinds[i][1].name, kinds[i][1].low < kinds[i][1].high and kinds[i][1].low .. '-' .. kinds[i][1].high or kinds[i][1].high) end
	return words
end

-- The good ground of a zone: { { name, p, n, kinds, yards }, ... }, the best first; nil while it is read.
function ns.FightWhere(zone)
	local cells = ns.LandCells(zone, STRETCH)
	if not cells then return nil end
	local out = {}
	for _, cell in ipairs(cells) do
		local even, bad, kinds = 0, 0, {}
		for _, kind in ipairs(cell.kinds) do
			local how = ns.WildFor(kind[1])
			if how == 'even' then even, kinds[#kinds + 1] = even + kind[2], kind elseif how ~= 'grey' then bad = bad + kind[2] end
		end
		if even >= LEAST and bad * 4 <= even then
			local p = At(cell)
			local _, yards = ns.AwayFrom(p)
			out[#out + 1] = { p = p, n = even, kinds = kinds, yards = yards, name = Name(p, zone), good = even / (1 + (yards or 3 * ROUND) / ROUND) }
		end
	end
	table.sort(out, function(a, b) return a.good > b.good end)
	return out
end

local function Show(one, kind) return function() ns.GoToPlace({ name = one.name or one.kinds[1][1].name, kind = kind, p = one.p, reach = 0.006 }) end end

local function Listed(title, zone, back, Of, none)
	local page = { title = title }
	function page.Lines()
		local out = { { icon = 'point', turn = math.pi / 2, text = back[1], does = 'go back', click = back[2] } }
		local list = Of()
		if not list then return { out[1], { text = GREY:format('Looking who lives there ...') } } end
		local seen = {}
		for _, one in ipairs(list) do
			-- (of several stretches with the same creatures, or of one name, the best)
			local key = one.name or one.kinds[1][1].name
			if #out <= MOST and not seen[key] then
				seen[key] = true
				local words = Kinds(one.kinds, 3)
				out[#out + 1] = { icon = 'place', text = one.name or 'By the ' .. one.kinds[1][1].name, far = (ns.AwayFrom(one.p)), key = key, tip = words, does = 'show it on the globe', click = Show(one, title:match('^(.-) In ')) }
				out[#out + 1] = { inset = true, text = GREY:format(table.concat(Kinds(one.kinds, 2), ', ')) }
			end
		end
		if #out == 1 then out[2] = { text = GREY:format(none) } end
		return out
	end
	ns.HereShow(page, ns.Using() ~= 'mouse' or nil)
end

local function ToFight(zone)
	Listed('Where To Fight In ' .. G.ZoneName(zone), zone, { 'Back To All Of Them', function() ns.WildHere(zone) end }, function() return ns.FightWhere(zone) end, 'Nowhere here are many of your level together.')
end
ns.FindPage('Where To Fight', 'level grind', function() return ns.LoreKnown() and ns.ZoneMeant() and G.ZoneName(ns.ZoneMeant()) end, function() ToFight(ns.ZoneMeant()) end)

-- (the lines of Who Lives Here, by the part of it that is shown)
function ns.FightLine(zone, part)
	if not part then
		return { icon = 'tower', text = 'Where To Fight', does = 'list the ground with most creatures of your level', click = function() ToFight(zone) end }
	end
	return { icon = 'tower', text = 'Where They Are', does = 'list the ground where more than one is needed', click = function()
		Listed('Elite Ground In ' .. G.ZoneName(zone), zone, { 'Back To ' .. 'For More Than One', function() ns.WildHere(zone, 'group') end }, function()
			local out = {}
			local cells = ns.LandCells(zone, STRETCH)
			if not cells then return nil end
			for _, cell in ipairs(cells) do
				if cell.elite and cell.n >= 2 then
					local p, kinds = At(cell), {}
					for _, kind in ipairs(cell.kinds) do if kind[1].rank then kinds[#kinds + 1] = kind end end
					out[#out + 1] = { p = p, kinds = kinds, name = Name(p, zone), n = cell.n }
				end
			end
			table.sort(out, function(a, b) return a.n > b.n end)
			return out
		end, 'There is none.')
	end }
end

---------------------------------------------------------------------------
-- Around a spot
---------------------------------------------------------------------------
-- Who one would fight within so many yards of a place: { { one, how many, yards to the nearest }, ... }, the nearest first;
-- nil while the zone is read.
function ns.WildNear(map, x, y, yards, zone)
	local list = ns.WildIn(zone)
	if not list then return nil end
	local out, most = {}, yards * yards
	for _, one in ipairs(list) do
		if ns.WildGame(one) then
			local n, least
			for _, spot in ipairs(one.spots) do
				if spot[1] == map then
					local d = (spot[2] - x) ^ 2 + (spot[3] - y) ^ 2
					if d <= most then
						n = (n or 0) + 1
						least = least and math.min(least, d) or d
					end
				end
			end
			if n then out[#out + 1] = { one, n, math.sqrt(least) } end
		end
	end
	table.sort(out, function(a, b) return a[3] < b[3] end)
	return out
end

local AROUND = { title = 'Around You' }      -- at: another spot than yours, { map, x, y }
local function Mine(at)
	if at then
		local p = Marks.Where(at[1], at[2], at[3])
		return at[1], at[2], at[3], p and select(2, G.ZoneAt(p))
	end
	local c, me, x, y = G.MyPlace()
	if not (c and me) then return nil end
	return c.map, x, y, select(2, G.ZoneAt(me))
end
local function Bad(near)
	local n = 0
	for _, one in ipairs(near) do
		local how = ns.WildFor(one[1])
		if one[1].how ~= 'calm' and (how == 'strong' or how == 'group') then n = n + 1 end
	end
	return n
end

function AROUND.Lines()
	local map, x, y, zone = Mine(AROUND.at)
	AROUND.x, AROUND.y = x, y
	local near = map and ns.WildNear(map, x, y, SIGHT, zone)
	if not near then return { { text = GREY:format('Looking who lives there ...') } } end
	local out = {}
	for _, one in ipairs(near) do
		local wild = one[1]
		local how = ns.WildFor(wild)
		local calm = wild.how == 'calm'
		local words = calm and ', lets you be' or how == 'strong' and ', too strong' or how == 'group' and ', elite' or ''
		out[#out + 1] = { icon = not calm and (how == 'strong' or how == 'group') and 'dead' or nil, text = wild.name .. GREY:format(words), far = ns.LevelsText(wild.low, wild.high, ''), key = wild.name,
			tip = { ns.Count(one[2], '1 place within sight', '%d places within sight') }, does = 'open its page', click = function() ns.LoreOpen('Npc', wild.ids, wild.name) end }
	end
	if #out == 0 then out[1] = { text = GREY:format('Nothing that one would fight.') } end
	out[#out + 1] = not AROUND.at and ns.GraveLine and ns.GraveLine(x, y) or nil
	return out
end
-- (as you walk it is told anew: what is around you is another thing some steps on)
local STEPS = 30
ns.GlobeOn('frame', function()
	if ns.HereShowing() ~= AROUND or AROUND.at or not AROUND.x then return end
	local _, _, x, y = G.MyPlace()
	if x and (x - AROUND.x) ^ 2 + (y - AROUND.y) ^ 2 > STEPS * STEPS then ns.HereStale() end
end)
-- The line of What Is Here, of the zone you are in; or of another spot, { map, x, y }, with a name of its own.
function ns.AroundLine(zone, at, name)
	local map, x, y, mine = Mine(at)
	if not map or mine ~= zone or not ns.LoreKnown() then return nil end
	local near = ns.WildNear(map, x, y, SIGHT, zone)
	if near and #near == 0 then return nil end
	local bad = near and Bad(near) or 0
	return { icon = 'you', text = name or 'Around You', far = bad > 0 and ('%d too strong'):format(bad) or near and ns.Count(#near, '1 kind', '%d kinds') or '', does = name and 'list who lives there' or 'list who lives within sight of you',
		click = function()
			AROUND.at, AROUND.title = at, name or 'Around You'
			ns.HereShow(AROUND, ns.Using() ~= 'mouse' or nil)
		end }
end
ns.WildNew(function() if ns.HereShowing() == AROUND then ns.HereStale() end end)

-- What a card of a spot of ground says of it (Card.lua): 'Here: Kolkar Marauder 15-16, Savannah Prowler 14-15'.
function ns.GroundSays(map, x, y, zone)
	local near = ns.WildNear(map, x, y, SIGHT, zone)
	if not near or #near == 0 then return nil end
	table.sort(near, function(a, b) return a[2] > b[2] end)
	local words = Kinds(near, 2)
	local bad = Bad(near)
	return 'Here: ' .. table.concat(words, ', ') .. (#near > 2 and (' and %d more'):format(#near - 2) or '') .. (bad > 0 and ('\n|cffff8a6a%s|r'):format(bad == #near and 'Too strong for you' or ('%d of them too strong for you'):format(bad)) or '') .. (ns.GraveSays and ns.GraveSays(x, y) or '')
end

---------------------------------------------------------------------------
-- Towns of the other side
---------------------------------------------------------------------------
local PEOPLE = 3                      -- so many of theirs, and five for each of yours (their prisoner), make a town theirs
local side = {}                       -- by name, once its zone has been read: true theirs, false not
-- Whether a town's people are the other side's, and will attack you; nil while nobody knows.
function ns.TownTheirs(town)
	if side[town.name] ~= nil then return side[town.name] end
	local _, zone = G.ZoneAt(town.p)
	local list = ns.WildKnown(zone)
	if not list then return nil end
	local map, x, y = Marks.Place(town.p)
	local theirs, ours = 0, 0
	for _, one in ipairs(list) do
		if one.how == 'theirs' or one.how == 'ours' then
			for _, spot in ipairs(one.spots) do
				-- (near its middle; and standing on ground of that name, which is the dearer question)
				if spot[1] == map and (spot[2] - x) ^ 2 + (spot[3] - y) ^ 2 < 62500 and ns.AreaAt(Marks.Where(spot[1], spot[2], spot[3])) == town.name then
					if one.how == 'theirs' then theirs = theirs + 1 else ours = ours + 1 end
				end
			end
		end
	end
	side[town.name] = theirs >= PEOPLE and theirs >= 5 * ours
	return side[town.name]
end
-- (the zone in the picture is read for it, once it is there at all)
ns.GlobeOn('paint', function(r)
	local zone = ns.Get('globeNames') and ns.ZoneInView(r)
	if zone then ns.WildIn(zone) end
end)
-- (and drawn anew only where that made a difference)
ns.WildNew(function()
	for _, town in ipairs(ns.TownPlaces()) do
		if town.town and side[town.name] == nil and ns.TownTheirs(town) then
			Marks.Changed('towns')
			Marks.Changed('places')
		end
	end
end)
