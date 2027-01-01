-- Globe (Thread): when you are dead, and where you would come to if you fell.
--
--     You Are Dead
--     Your Body                        640 yards south-east
--     Who Is Around It                         2 too strong
--     Spirit Healer                         30 yards north
--
-- Over What Is Here while you are dead; the gold ring and the arrow at the picture's edge lead to your body then (Next.lua).
-- Graveyards in Find A Place lists them all, the nearest first, as QuestieDB has the spirit healers.
local _, ns = ...
if not (ns.linked and ns.HereShow and ns.DeadPlaces) then return end
local G, Marks = ns.G, ns.Marks
local db = ns.Base.QuestDB
local GREY = ns.SOFT
local HEALER = 6491                   -- the game's number for a spirit healer
local GHOST = 1.25                    -- a ghost is so much quicker than one on foot
local REACH = 0.006
local SHOWN = 12

-- The graveyards of your continent, the nearest to a place first (north, west; else to you): { { p, map, x, y, name, off }, ... }.
local all = {}                        -- by continent, once asked
local function Graveyards(x, y)
	local c, _, mx, my = G.MyPlace()
	if not (c and ns.LoreKnown()) then return {} end
	x, y = x or mx, y or my
	if not all[c.map] then
		local list = {}
		for _, spot in ipairs(db.NpcSpots(HEALER)) do
			local p = spot[1] == c.map and Marks.Where(spot[1], spot[2], spot[3])
			if p then
				local _, zone = G.ZoneAt(p)
				list[#list + 1] = { p = p, map = spot[1], x = spot[2], y = spot[3], name = ns.AreaAt(p) or zone and G.ZoneName(zone) or 'Graveyard', zone = zone }
			end
		end
		all[c.map] = list
	end
	local out = {}
	for i, one in ipairs(all[c.map]) do
		one.off = (one.x - x) ^ 2 + (one.y - y) ^ 2
		out[i] = one
	end
	table.sort(out, function(a, b) return a.off < b.off end)
	return out
end

-- How far apart two spots are, and how long a ghost takes: '640 yards, about 1 min'.
local function Run(a, b)
	local yards = math.sqrt((a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
	local _, _, _, secs = ns.Walk(yards)
	return ('%s yards, %s'):format(ns.Grouped(math.floor(yards / 10 + 0.5) * 10), ns.Took(secs / GHOST))
end

-- Over What Is Here (Needs.lua): true where you are dead.
function ns.DeadLines(add)
	local body, back = ns.DeadPlaces()
	if not (body or back) then return false end
	local ghost = UnitIsGhost and ns.Ask(UnitIsGhost, 'player')
	add({ head = true, text = ghost and 'You Are A Ghost' or 'You Are Dead' })
	local function Place(one, name, kind) return { name = name, kind = kind, p = Marks.Where(one[1], one[2], one[3]), reach = REACH } end
	if body and ghost then
		local _, _, x, y = G.MyPlace()
		local one = Place(body, 'Your Body', 'Place')
		add({ icon = 'grave', key = 'body', text = 'Your Body' .. (x and GREY:format(', ' .. Run({ 0, x, y }, body):match(', (.+)$')) or ''), far = one.p and (ns.AwayFrom(one.p)) or '', p = one.p, name = one.name, kind = one.kind, reach = REACH })
	end
	if body then
		local p = Marks.Where(body[1], body[2], body[3])
		local zone = p and select(2, G.ZoneAt(p))
		local line = zone and ns.AroundLine and ns.AroundLine(zone, body, 'Around Your Body')
		if line then add(line) end
	end
	if back then
		local one = Place(back, 'Spirit Healer', 'Place')
		add({ icon = 'place', key = 'healer', text = ghost and 'Spirit Healer' or 'You Come To Here' .. (body and GREY:format(', ' .. Run(back, body) .. ' back') or ''), far = ghost and one.p and (ns.AwayFrom(one.p)) or '', p = one.p, name = one.name, kind = one.kind, reach = REACH,
			tip = { 'Raises you where it stands. What you wear suffers for it,', 'and from level 11 on you are weak for a while.' } })
	end
	return true
end

-- Where you would come to if you fell at a spot, as a line (under Around You): the nearest graveyard.
function ns.GraveLine(x, y)
	local one = Graveyards(x, y)[1]
	if not one then return nil end
	return { icon = 'grave', apart = true, text = 'If You Fall' .. GREY:format(', ' .. one.name), far = (ns.AwayFrom(one.p)), does = 'show the nearest graveyard', tip = { 'The nearest one: the game sends you to that as a rule,', 'but each zone has its own.' },
		click = function() ns.GoToPlace({ name = one.name, kind = 'Graveyard', p = one.p, reach = REACH }, true) end }
end

-- The same as words of a card of open ground (Fight.lua): how far you would have to run back.
function ns.GraveSays(x, y)
	local one = Graveyards(x, y)[1]
	return one and ('\nIf you fall there: %s, %s back'):format(one.name, Run({ 0, one.x, one.y }, { 0, x, y })) or ''
end

ns.FindPage('Graveyards', 'spirit healer cemetery', function() return ns.LoreKnown() and '' end, function()
	ns.HereShow({ title = 'Graveyards', Lines = function()
		local out = {}
		local all = Graveyards()
		for i, one in ipairs(all) do
			if i > SHOWN then
				out[i] = { text = GREY:format(('and %d more further off'):format(#all - SHOWN)) }
				break
			end
			local zone = one.zone and G.ZoneName(one.zone)
			out[i] = { icon = 'grave', key = i, text = one.name .. (zone and zone ~= one.name and GREY:format(', ' .. zone) or ''), far = (ns.AwayFrom(one.p)), does = 'show it on the globe', click = function() ns.GoToPlace({ name = one.name, kind = 'Graveyard', p = one.p, reach = REACH }, true) end }
		end
		if #out == 0 then out[1] = { text = GREY:format('None is known on this continent.') } end
		return out
	end }, ns.Using() ~= 'mouse' or nil)
end)
