-- Globe (Thread): what is here, in a city.
--
-- What Is Here over a city's own map: your quests in it, then what one comes to a city for, the nearest of each first:
-- bank, auction house, mailbox, inn, flight master, stables; the ways out, and where each leads (Gates.lua); the trainers, your own class's first; the shops, by what they
-- sell. A line pressed goes to it on the map, with its card; pressed again, to the next nearest of the same. On the map
-- the first of these are marked from the start, the trainers and the shops as you come closer.
--
-- Who they are comes from QuestieDB, where it is installed (Services.lua), and from those you have dealt with (Met.lua).
local _, ns = ...
if not (ns.linked and ns.HereFlat and ns.QuestLine and ns.Card and ns.FlatCity) then return end
local G, Marks = ns.G, ns.Marks
local GREY = ns.SOFT

local TRAINERS, SHOPS = 1.5, 2.4      -- so many times larger than the whole of the city, and they are marked
local SHOWN = 2.5                     -- how close a line pressed goes
local BESIDE = 25                      -- yards: those of a kind who stand together are one place (the bankers of a bank)
local NAMED = 6                       -- names in a line's tooltip

-- A house by whose it is: { their trade, what the house is, its sign } (House.lua has the houses).
ns.HOUSE_OF = { { 'innkeeper', 'Inn', 'inn' }, { 'banker', 'Bank', 'bank' }, { 'auctioneer', 'Auction House', 'auction' }, { 'stable master', 'Stables', 'stable' },
	{ 'blacksmith', 'Smithy', 'smith' }, { 'weaponsmith', 'Smithy', 'smith' }, { 'armorer', 'Smithy', 'smith' }, { 'guild master', 'Guild House', 'flag' } }
-- What a trade is, by a word in it: the list's word for it, its picture, and where in the list (1 what most come for, 2 a
-- trainer, 3 a shop). The first that fits.
local KINDS = {
	{ 'mailbox', 'Mailbox', 'note', 1 }, { 'battlemaster', 'Battlemaster', 'flag', 1 }, { 'flight master', nil }, { 'gryphon master', nil }, { 'wind rider master', nil }, { 'bat handler', nil }, { 'hippogryph master', nil },
	{ 'weapon master', 'Weapon Master', 'trainer', 2 }, { 'trainer', nil, 'trainer', 2 },
	{ 'reagent', 'Reagents', 'shop', 3 }, { 'poison', 'Poisons', 'shop', 3 },
}
-- (and those whose house it is, whom House.lua knows; but a smith is one of many who repair)
for _, is in ipairs(ns.HOUSE_OF) do if is[3] ~= 'smith' then table.insert(KINDS, 1, { is[1], is[2], is[3], 1 }) end end
local WAY = 1.5                       -- (a way out: between those most come for and the trainers)
local HEADS = { [WAY] = 'Ways Out', [2] = 'Trainers', [3] = 'Shops' }
local kinds = {}                      -- by trade: { name, icon, group }, or false for one that is not listed
local function KindOf(trade)
	local kind = kinds[trade]
	if kind ~= nil then return kind end
	local low = trade:lower()
	for _, is in ipairs(KINDS) do
		if low:find(is[1], 1, true) then
			kind = is[4] and { name = is[2] or trade, icon = is[3], group = is[4] } or false
			break
		end
	end
	if kind == nil then
		for _, word in ipairs(ns.MENDS) do if low:find(word, 1, true) then kind = { name = 'Repairs', icon = 'smith', group = 3 } end end
		kind = kind or { name = trade, icon = ns.TradeIcon(trade) == 'person' and 'shop' or ns.TradeIcon(trade), group = 3 }
	end
	kinds[trade] = kind
	return kind
end

local function City()
	local d = ns.FlatNow()
	return d and d.map and ns.FlatCity(d.ui) and d or nil
end
-- Whether a place is in the city: on its own ground, or, for a city under or in a mountain, which has none, on its map.
local grounds
local function InIt(d, x, y)
	if x > d.wx0 or x < d.wx1 or y > d.wy0 or y < d.wy1 then return false end
	if not grounds then
		grounds = {}
		for _, data in pairs(ns.ZONES or {}) do
			for _, zone in ipairs(data.zones) do grounds[G.ZoneName(zone)] = true end
		end
	end
	if not grounds[d.name] then return true end
	local p = Marks.Where(d.map, x, y)
	local _, zone = nil, nil
	if p then _, zone = G.ZoneAt(p) end
	return zone ~= nil and G.ZoneName(zone) == d.name
end

-- All of a city by kind: { { name, icon, group, mine (your class's trainer), all = { { name, trade, x, y, with (others beside it, by name) }, ... } }, ... }; and
-- whether that is all there is to know.
local made = {}
local function Served(d)
	if made[d.ui] then return made[d.ui], true end
	local list, whole = ns.Workers(d.map)
	local out, by, seen = {}, {}, {}
	local class = (UnitClass and UnitClass('player') or ''):lower()
	local function Add(trade, name, x, y)
		local kind = KindOf(trade)
		if not kind or name and seen[name] or not InIt(d, x, y) then return end
		if name then seen[name] = true end
		if not by[kind.name] then
			by[kind.name] = { name = kind.name, icon = kind.icon, group = kind.group, all = {}, mine = kind.group == 2 and class ~= '' and kind.name:lower():find(class, 1, true) ~= nil }
			out[#out + 1] = by[kind.name]
		end
		for _, one in ipairs(by[kind.name].all) do
			if (one.x - x) ^ 2 + (one.y - y) ^ 2 < BESIDE * BESIDE then
				if name then table.insert(one.with, name) end
				return
			end
		end
		table.insert(by[kind.name].all, { with = {}, name = name or kind.name, trade = trade, x = x, y = y })
	end
	for _, one in ipairs(whole and list or {}) do Add(one.trade, ns.WorkerName(one.id) or one.trade .. one.id, one.x, one.y) end
	for _, one in ipairs(ns.Met and ns.Met(d.map) or {}) do Add(one.trade, one.name, one.x, one.y) end
	for _, one in pairs(ns.FlightPoints and ns.FlightPoints() or {}) do
		if one.map == d.map and InIt(d, one.x, one.y) then
			out[#out + 1] = { name = 'Flight Master', icon = one.known and 'flight' or 'flightoff', group = 1, all = { { with = {}, name = ns.FlightName(one), trade = 'Flight Master', x = one.x, y = one.y } }, marked = true }
		end
	end
	for _, way in ipairs(ns.WaysOut and ns.WaysOut(d) or {}) do
		local kind = by[way.name]
		if not kind then
			kind = { name = way.name, icon = way.icon, group = WAY, all = {}, marked = way.marked, tip = way.tip }
			by[way.name], out[#out + 1] = kind, kind
		end
		table.insert(kind.all, { with = {}, name = way.name, trade = 'Way Out', x = way.x, y = way.y })
	end
	if whole and ns.WorkersKnown() then made[d.ui] = out end
	return out, whole
end
local function Again()
	made = {}
	Marks.Changed('city')
	ns.HereStale()
end
ns.WorkersFor(function() return City() ~= nil end, Again)

-- One of them, shown: closer to it on the map, and its card.
local last                            -- the kind shown last, and which of them: { name, at, when }
local function Show(one, what)
	ns.FlatGoTo(one.x, one.y, SHOWN)
	ns.Card({ name = one.name, what = what, map = City().map, x = one.x, y = one.y, ring = true })
end
local function Far(d, one)
	local land, x, y = ns.UnitGround('player')
	return land == d.map and (one.x - x) ^ 2 + (one.y - y) ^ 2 or 0
end

local function Lines(d)
	local out = {}
	local function add(line) out[#out + 1] = line end
	for _, one in ipairs(ns.QuestPlaces()) do
		if one.map == d.map and InIt(d, one.x, one.y) then
			local line = ns.QuestLine(one)
			line.far = ns.Away(one.map, one.x, one.y)
			add(line)
		end
	end
	local served, whole = Served(d)
	-- (from where you are; not in the city, from nowhere: by name)
	for _, kind in ipairs(served) do
		for _, one in ipairs(kind.all) do one.far = Far(d, one) end
		table.sort(kind.all, function(a, b)
			if a.far ~= b.far then return a.far < b.far end
			return a.name < b.name
		end)
	end
	table.sort(served, function(a, b)
		if a.group ~= b.group then return a.group < b.group end
		if (a.mine or false) ~= (b.mine or false) then return a.mine or false end
		if a.group == 2 then return a.name < b.name end
		if a.all[1].far ~= b.all[1].far then return a.all[1].far < b.all[1].far end
		return a.name < b.name
	end)
	local group
	for _, kind in ipairs(served) do
		if kind.group ~= group then
			group = kind.group
			if HEADS[group] then add({ head = true, text = HEADS[group] }) end
		end
		local tip = {}
		for i, one in ipairs(kind.all) do
			if i > NAMED then
				tip[i] = ('and %d more'):format(#kind.all - NAMED)
				break
			end
			local quarter = ns.QuarterAt(one.x, one.y)
			local names = #one.with > 0 and ('%s and %s'):format(one.name, ns.Count(#one.with, '1 more', '%d more')) or one.name
			tip[i] = quarter and names .. ', ' .. quarter or names
		end
		for _, words in ipairs(kind.tip or {}) do tip[#tip + 1] = words end
		local near = kind.all[1]
		add({ icon = kind.icon, text = #kind.all > 1 and ('%s (%d)'):format(kind.name, #kind.all) or kind.name, far = ns.Away(d.map, near.x, near.y), tip = tip,
			does = #kind.all > 1 and 'show the nearest on the map, then the next' or 'show it on the map', click = function()
				local i = last and last.name == kind.name and last.ui == d.ui and last.at % #kind.all + 1 or 1
				last = { name = kind.name, ui = d.ui, at = i }
				Show(kind.all[i], kind.group == WAY and 'Way Out' or kind.name)
			end })
	end
	if not whole then
		add({ text = GREY:format('Looking who works here ...') })
	elseif not ns.WorkersKnown() then
		add({ text = GREY:format('Those you deal with are kept here.'), tip = { 'Open a bank, a mailbox, a shop or a', "trainer's list, and it is here from then on.", 'With QuestieDB all are here at once.' } })
	end
	return out
end
local lists = {}
ns.HereFlat(function()
	local d = City()
	if not d then return nil end
	lists[d.ui] = lists[d.ui] or { Lines = function() return Lines(City() or d) end }
	return lists[d.ui]
end)
ns.GlobeOn('hide', function() last = nil end)

-- How much of them is marked: 1 what most come for, 2 the trainers too, 3 the shops too.
local function Step(d) return d.z and (d.z >= SHOPS and 3 or d.z >= TRAINERS and 2) or 1 end
Marks.Source('city', {
	order = 27, plain = true,
	Shown = function() return ns.Get('globePlaces') and City() ~= nil end,
	Key = function()
		local d = City()
		return d and d.ui * 10 + Step(d) or nil
	end,
	Fill = function(mark)
		local d = City()
		if not d then return end
		local step = Step(d)
		for _, kind in ipairs((Served(d))) do
			if math.floor(kind.group) <= step and not kind.marked then
				for _, one in ipairs(kind.all) do
					mark({ map = d.map, x = one.x, y = one.y, icon = Marks.Icon(kind.icon), size = kind.group == 1 and 20 or 16, rank = kind.mine and 42 or 40 - 6 * kind.group, name = one.name,
						what = one.name ~= one.trade and one.trade or nil, lines = #one.with > 0 and { 'With ' .. table.concat(one.with, ', ', 1, math.min(#one.with, NAMED)) } or nil, words = (kind.group < 2 or step == 3 or kind.mine) and kind.name or nil, does = 'show its card', click = function() Show(one, kind.group == WAY and 'Way Out' or kind.name) end })
				end
			end
		end
	end,
})

