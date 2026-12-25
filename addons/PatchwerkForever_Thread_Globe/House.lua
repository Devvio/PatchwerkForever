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
if not (ns.linked and ns.InsideRoomAt and ns.HereFlat and ns.UnitGround and ns.QuestLine) then return end
local G, Marks = ns.G, ns.Marks

local TOWN = ns.TOWN                  -- a model reaching further than this is a whole town: its rooms have names, it has none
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

-- The names of the zone and of the smaller place in it at a place of a land; nil where it is in none.
local function Around(id, n, w)
	local p = Marks.Where(id, n, w)
	if not p then return nil end
	local _, zone, area = G.ZoneAt(p)
	return zone and G.ZoneName(zone), area and ns.AreaName and ns.AreaName(area) or nil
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
	local zone, area = Around(id, n, w)
	if words == zone or words == area then return end
	local key = id .. ':' .. index
	if Names()[key] then return end    -- (a keep's rooms have names too: it goes by the first)
	Names()[key] = words
	G.Changed()
end
for _, event in ipairs({ 'ZONE_CHANGED_INDOORS', 'ZONE_CHANGED', 'PLAYER_ENTERING_WORLD' }) do
	Marks.On(event, function() ns.Try('the globe', Hear) end)
end
ns.GlobeOn('show', function() ns.Try('the globe', Hear) end)

-- Those who work in a house, by name: { { id, name, trade, n, w }, ... }; and whether that is all there is to know. Each is
-- put in their house as Services.lua places them.
local folk = {}                       -- by house ("0:12")
local function Key(id, index) return id .. ':' .. index end
function ns.WorkerPlaced(land, one)
	local mp = ns.InsideMapOf(land)
	local place, index = nil, nil
	if mp then place, index = ns.InsideRoomAt(mp, one.x, one.y, SLACK) end
	if not place or place.reach > TOWN then return end
	local key = Key(land, index)
	folk[key] = folk[key] or {}
	table.insert(folk[key], { id = one.id, trade = one.trade, n = one.x, w = one.y })
end
local NOBODY = {}
function ns.HouseFolk(id, index)
	local list, whole = folk[Key(id, index)] or NOBODY, not ns.Workers or select(2, ns.Workers(id))
	if whole and not list.sorted and list[1] then
		list.sorted = true
		for _, one in ipairs(list) do one.name = ns.WorkerName(one.id) or one.trade end
		table.sort(list, function(a, b)
			if a.trade ~= b.trade then return a.trade < b.trade end
			return a.name < b.name
		end)
	end
	return whole and list or NOBODY, whole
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
	local name = Names()[Key(id, index)]
	if name then return name end
	local list, whole = ns.HouseFolk(id, index)
	if whole and list[1] and not list.is then list.is = ByWork(list) end
	return list.is
end

-- The scroll's words for a building's map: its name, and where it stands.
function ns.HousePage(d)
	local zone, area = Around(d.map, d.cn, d.cw)
	local name = d.index and ns.HouseName(d.map, d.index) or area or d.name
	-- (the scroll is narrow: the nearer of the two says enough)
	local where = area ~= name and area or zone ~= name and zone
	return name, where and 'In ' .. where or ''
end

---------------------------------------------------------------------------
-- What Is Here, and the marks
---------------------------------------------------------------------------
-- The map of the land from close up, of a house or of the ground; and that of a house alone.
local function Land()
	local d = ns.FlatNow()
	return d and (d.kind == 'house' or d.kind == 'ground' or d.kind == 'town') and d or nil
end
local function Up()
	local d = Land()
	return d and d.kind == 'house' and d or nil
end
local GREY = ns.SOFT
local function Lines(id, index)
	local out = {}
	local mp = ns.InsideMapOf(id)
	for _, one in ipairs(ns.QuestPlaces()) do
		if one.map == id and select(2, ns.InsideRoomAt(mp, one.x, one.y, SLACK)) == index then
			out[#out + 1] = ns.QuestLine(one)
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
	local d = Land()
	if not d then return nil end
	if d.kind ~= 'house' then return ns.ZoneInView(d.r) or nil end      -- (over open ground it is the zone's own list)
	local id, index = d.map, d.index
	local key = Key(id, index)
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
	Shown = function() return Land() ~= nil end,
	Key = function()
		local d = Land()
		return d and ('%s:%d:%d'):format(d.ui, math.floor((d.cn or 0) / STEP), math.floor((d.cw or 0) / STEP)) or nil
	end,
	Fill = function(mark)
		local d = Land()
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
		local d = Land()
		if button ~= 'LeftButton' or not d then return false end
		if byKey then x, y = 0, 0 end
		local n, w = ns.InsidePlace(x, y)
		local _, index = ns.InsideRoomAt(d.inside, n, w, 1)
		return index and ns.InsideHouse(index) or false
	end,
})
local lit, atN, atW = 0, nil, nil
ns.GlobeOn('frame', function(elapsed)
	local d = Land()
	if not (d and d.k and d.index) or ns.Using() ~= 'mouse' then return end
	lit = lit + (elapsed or 0)
	if lit < 0.05 then return end
	lit = 0
	local n, w = ns.InsidePlace(G.Pointer())
	if n == atN and w == atW then return end
	atN, atW = n, w
	local place, index = ns.InsideRoomAt(d.inside, n, w, 1)
	ns.InsideOver(place and place.reach <= TOWN and index ~= d.index and index or nil)
end)
