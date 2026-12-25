-- Globe (Thread): what a building is, and who works in it.
--
-- The game gives few buildings a name, and says one only while you are in it (the words over its minimap: "Lion's Pride
-- Inn"). Heard once, it is kept for all your characters. Any other house is called by who works in it, as far as QuestieDB
-- knows them (Services.lua): an inn, a bank, a smithy, the Mage Trainer's. With neither it goes by the place it is in.
--
-- The houses round it are quieter on its map; those that are known by name have it written there. A press on one goes next
-- door: the map is of that house from then on (by keys and gamepad each house is a mark to step to).
--
-- What Is Here, over a building's map, lists your quests in it and those who work there, and they are marked on the map.
local _, ns = ...
if not (ns.linked and ns.InsideRoomAt and ns.HereFlat and ns.UnitGround) then return end
local G, Marks = ns.G, ns.Marks

local TOWN = 200                      -- a model reaching further than this (yards) is a whole town: its rooms have names, it has none
local SLACK = 3                       -- yards outside its rooms that someone is still taken to be in it
-- What a house is by a trade in it, those that say most first; any other trade is said as it is.
local IS = { { 'innkeeper', 'Inn' }, { 'banker', 'Bank' }, { 'auctioneer', 'Auction House' }, { 'stable master', 'Stables' },
	{ 'blacksmith', 'Smithy' }, { 'weaponsmith', 'Smithy' }, { 'armorer', 'Smithy' }, { 'guild master', 'Guild House' } }
local SELLS = { 'vendor', 'merchant', 'supplies', 'goods', 'drink', 'supplier' }

-- What the game calls a building you were in: names["0:12"] (the land, and which of its models), with the saved data.
local function Names()
	local kept = ns.Kept()
	if type(kept.houses) ~= 'table' then kept.houses = {} end
	return kept.houses
end

local others                          -- the names of zones and of smaller places in them: none is a house's
local function Elsewhere(words)
	if not others then
		others = {}
		for _, name in pairs(ns.AREAS or {}) do others[name] = true end
	end
	return others[words] or false
end

-- The game's words where you are indoors, kept as the name of the house you are in.
local function Hear()
	local words = GetMinimapZoneText and GetMinimapZoneText()
	if not (IsIndoors and IsIndoors()) or IsInInstance and IsInInstance() then return end
	if not ns.Plain(words) or type(words) ~= 'string' or words == '' or Elsewhere(words) then return end
	local id, n, w = ns.UnitGround('player')
	local mp = id and G.continents[id] and ns.InsideMapOf(id)
	if not mp then return end
	local place, index = ns.InsideRoomAt(mp, n, w, 2)
	if not place or place.reach > TOWN then return end
	local p = Marks.Where(id, n, w)
	local _, zone, area = nil, nil, nil
	if p then _, zone, area = G.ZoneAt(p) end
	if zone and G.ZoneName(zone) == words or area and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area) == words then return end
	local key = id .. ':' .. index
	if Names()[key] then return end    -- (a keep's rooms have names too: it goes by the first)
	Names()[key] = words
	G.Changed()
end
for _, event in ipairs({ 'ZONE_CHANGED_INDOORS', 'ZONE_CHANGED', 'PLAYER_ENTERING_WORLD' }) do
	Marks.On(event, function() ns.Try('the globe', Hear) end)
end
ns.GlobeOn('show', function() ns.Try('the globe', Hear) end)

-- Those who work in a house, by name: { { id, name, trade, n, w }, ... }; and whether that is all there is to know.
local folk = {}
function ns.HouseFolk(id, index)
	local key = id .. ':' .. index
	if folk[key] then return folk[key], true end
	local out = {}
	local mp = ns.InsideMapOf(id)
	local place = mp and mp.list[index]
	local all, whole = nil, true
	if place and ns.Workers then all, whole = ns.Workers(id) end
	for _, one in ipairs(all or {}) do
		if (one.x - place.mn) ^ 2 + (one.y - place.mw) ^ 2 <= (place.reach + SLACK) ^ 2 and select(2, ns.InsideRoomAt(mp, one.x, one.y, SLACK)) == index then
			out[#out + 1] = { id = one.id, name = ns.WorkerName(one.id) or one.trade, trade = one.trade, n = one.x, w = one.y }
		end
	end
	table.sort(out, function(a, b)
		if a.trade ~= b.trade then return a.trade < b.trade end
		return a.name < b.name
	end)
	if whole then folk[key] = out end
	return out, whole
end

local function ByWork(list)
	for _, is in ipairs(IS) do
		for _, one in ipairs(list) do if one.trade:lower():find(is[1], 1, true) then return is[2] end end
	end
	local first = list[1]
	if not first then return nil end
	local low = first.trade:lower()
	for _, word in ipairs(SELLS) do if low:find(word, 1, true) then return 'Shop' end end
	return first.trade .. "'s House"
end

-- What a house of a land is called; nil where nothing is known of it.
function ns.HouseName(id, index)
	local place = ns.InsideMapOf(id).list[index]
	if place.reach > TOWN then return nil end
	return Names()[id .. ':' .. index] or ByWork((ns.HouseFolk(id, index)))
end

-- The scroll's words for a building's map: its name, and where it stands.
function ns.HousePage(d)
	local p = Marks.Where(d.map, d.cn, d.cw)
	local _, zone, area = nil, nil, nil
	if p then _, zone, area = G.ZoneAt(p) end
	zone = zone and G.ZoneName(zone)
	area = area and (C_Map.GetAreaInfo and C_Map.GetAreaInfo(area) or ns.AREAS and ns.AREAS[area]) or nil
	local name = d.index and ns.HouseName(d.map, d.index) or area or d.name
	-- (the scroll is narrow: the nearer of the two says enough)
	local where = area ~= name and area or zone ~= name and zone
	return name, where and 'In ' .. where or ''
end

---------------------------------------------------------------------------
-- What Is Here, and the marks
---------------------------------------------------------------------------
local function Up()
	local d = ns.FlatNow()
	if d and d.inside and d.map and d.index and d.inside.list[d.index].reach <= TOWN then return d end
	return nil
end
local GREY = '|cffa0a0a0%s|r'
local function Lines(id, index)
	local out = {}
	local mp = ns.InsideMapOf(id)
	for _, one in ipairs(ns.QuestPlaces()) do
		if one.map == id and select(2, ns.InsideRoomAt(mp, one.x, one.y, SLACK)) == index then
			out[#out + 1] = { icon = one.done and 'ask' or 'badge', text = one.done and one.name .. GREY:format(', to hand in') or one.name,
				does = 'open it in the quest log', click = function() ns.QuestDetails(one.id) end }
		end
	end
	local list, whole = ns.HouseFolk(id, index)
	for i, one in ipairs(list) do
		if i == 1 then out[#out + 1] = { head = true, text = 'Who Works Here' } end
		out[#out + 1] = { icon = 'person', text = one.name, tip = { one.trade }, far = one.trade, does = 'show it on the map', click = function() ns.InsideGo(one.n, one.w, 40) end }
	end
	if #out == 0 then out[1] = { text = GREY:format(not ns.Workers and 'With QuestieDB: who works in here.' or whole and 'Nothing here is known.' or 'Looking who works here ...') } end
	return out
end
local lists = {}                      -- one table for each house, so that the same is the same
ns.HereFlat(function()
	local d = Up()
	if not d then return nil end
	local id, index = d.map, d.index
	local key = id .. ':' .. index
	lists[key] = lists[key] or { Lines = function() return Lines(id, index) end }
	return lists[key]
end)

-- (who works where is read a little each frame while a building's map is up, once a session)
ns.GlobeOn('frame', function()
	if ns.Workers and Up() and ns.ServicesRead() then
		Marks.Changed('folk')
		Marks.Changed('houses')
		ns.HereStale()
		G.Changed()
	end
end)

Marks.Source('folk', {
	order = 60, plain = true,
	Shown = function() return ns.Get('globePlaces') and Up() ~= nil end,
	Key = function()
		local d = Up()
		return d and d.ui or nil
	end,
	Fill = function(mark)
		local d = Up()
		for _, one in ipairs(d and ns.HouseFolk(d.map, d.index) or {}) do
			mark({ map = d.map, x = one.n, y = one.w, icon = Marks.Icon('person'), size = 15, rank = 25, name = one.name, what = one.trade, words = one.trade })
		end
	end,
})

---------------------------------------------------------------------------
-- Next door
---------------------------------------------------------------------------
local ROUND = 500                     -- yards round the middle of the picture within which houses are marked
local STEP = 200                      -- moved by so much they are looked for anew
Marks.Source('houses', {
	order = 28, plain = true,
	Shown = function() return Up() ~= nil end,
	Key = function()
		local d = Up()
		return d and ('%s:%d:%d'):format(d.ui, math.floor((d.cn or 0) / STEP), math.floor((d.cw or 0) / STEP)) or nil
	end,
	Fill = function(mark)
		local d = Up()
		if not (d and d.cn) then return end
		for index, one in ipairs(d.inside.list) do
			if index ~= d.index and one.reach <= TOWN and (one.mn - d.cn) ^ 2 + (one.mw - d.cw) ^ 2 < ROUND ^ 2 then
				local name = ns.HouseName(d.map, index)
				mark({ map = d.map, x = one.mn, y = one.mw, icon = Marks.Icon('door'), size = name and 16 or 12, alpha = name and 1 or 0.6, rank = name and 18 or 8,
					name = name or 'Another House', words = name, nofar = true, does = 'open its map', click = function() ns.InsideHouse(index) end })
			end
		end
	end,
	Press = function(button, x, y, byKey)
		local d = Up()
		if button ~= 'LeftButton' or not d then return false end
		if byKey then x, y = 0, 0 end
		local n, w = ns.InsidePlace(x, y)
		local _, index = ns.InsideRoomAt(d.inside, n, w, 1)
		return index and ns.InsideHouse(index) or false
	end,
})
local lit = 0
ns.GlobeOn('frame', function(elapsed)
	local d = Up()
	if not (d and d.k) or ns.Using() ~= 'mouse' then return end
	lit = lit + (elapsed or 0)
	if lit < 0.05 then return end
	lit = 0
	local n, w = ns.InsidePlace(G.Pointer())
	local place, index = ns.InsideRoomAt(d.inside, n, w, 1)
	ns.InsideOver(place and place.reach <= TOWN and index ~= d.index and index or nil)
end)
