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

local SLACK = 3                       -- yards outside its rooms that someone is still taken to be in it
-- What a house is by a trade in it, those that say most first; any other trade is said as it is.
local IS = { { 'innkeeper', 'Inn', 'inn' }, { 'banker', 'Bank', 'bank' }, { 'auctioneer', 'Auction House', 'auction' }, { 'stable master', 'Stables', 'stable' },
	{ 'blacksmith', 'Smithy', 'smith' }, { 'weaponsmith', 'Smithy', 'smith' }, { 'armorer', 'Smithy', 'smith' }, { 'guild master', 'Guild House', 'flag' } }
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
	if not place or place.town then return end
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
local busy, outside = {}, {}          -- by land: the numbers of the houses somebody works in; and those who work in none
local function Key(id, index) return id .. ':' .. index end
function ns.WorkerPlaced(land, one)
	local mp = ns.InsideMapOf(land)
	local place, index = nil, nil
	if mp then place, index = ns.InsideRoomAt(mp, one.x, one.y, SLACK) end
	if place and place.town then return end
	if not place then
		outside[land] = outside[land] or {}
		table.insert(outside[land], one)
		return
	end
	local key = Key(land, index)
	if not folk[key] then
		folk[key], busy[land] = {}, busy[land] or {}
		table.insert(busy[land], index)
	end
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

-- What a trade makes of a house: its name, and the picture for it (none: no more than somebody's house).
local function Trade(trade)
	local low = trade:lower()
	for _, is in ipairs(IS) do if low:find(is[1], 1, true) then return is[2], is[3] end end
	if low:find('trainer', 1, true) then return trade .. "'s House", 'trainer' end
	for _, word in ipairs(SELLS) do if low:find(word, 1, true) then return 'Shop', 'shop' end end
	return trade .. "'s House", nil
end
-- The picture for a trade: one of somebody where there is none for it.
function ns.TradeIcon(trade) return select(2, Trade(trade)) or 'person' end
-- And all who work in one: by whose trade comes first in IS, then a trainer's, then a shop.
local function ByWork(list)
	for _, is in ipairs(IS) do
		for _, one in ipairs(list) do if one.trade:lower():find(is[1], 1, true) then return is[2], is[3] end end
	end
	local name, icon
	for _, one in ipairs(list) do
		local what, picture = Trade(one.trade)
		if not name or picture == 'trainer' and icon ~= 'trainer' then name, icon = what, picture end
	end
	return name, icon
end

-- What a house of a land is called; nil where nothing is known of it. And the picture for what is done in it.
function ns.HouseName(id, index)
	local place = ns.InsideMapOf(id).list[index]
	if place.town then return nil end
	local list, whole = ns.HouseFolk(id, index)
	if whole and list[1] and not list.is then list.is, list.icon = ByWork(list) end
	return Names()[Key(id, index)] or list.is or place.kind and ns.KindName and ns.KindName(id, place), list.icon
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
local SIGN = 26                       -- the picture for what is done in a house, points
local CLOSE = G.VIEW * 24             -- the globe's zoom from which the houses have them
-- Who works in a house, as the lines of its tooltip.
local function Who(list)
	local out = {}
	for i, one in ipairs(list) do
		if i > 6 then
			out[i] = ('and %d more'):format(#list - 6)
			break
		end
		out[i] = one.name .. ', ' .. one.trade
	end
	return out
end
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
		out[#out + 1] = { icon = ns.TradeIcon(one.trade), text = one.name, tip = { one.trade }, far = one.trade, does = 'show it on the map', click = function() ns.InsideGo(one.n, one.w, 40) end }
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

-- The globe near enough to tell one house from the next: the land in its middle, and that place.
local function Close()
	if G.look.r < CLOSE or not ns.Get('globePlaces') or ns.FlatNow() then return nil end
	return Marks.Place(G.Under(0, 0))
end
-- (who works where is read a little each frame while you are near enough to see it, once a session)
ns.GlobeOn('frame', function()
	if ns.Workers and (Land() or Close()) and ns.ServicesRead() then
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
local ROUND, WIDE = 500, 1300         -- yards round the middle of the picture within which houses are marked, and on the globe
local STEP = 200                      -- moved by so much they are looked for anew
Marks.Source('houses', {
	order = 28, plain = true,
	Shown = function() return Land() ~= nil or G.look.r >= CLOSE and ns.Get('globePlaces') and not ns.FlatNow() end,
	Key = function()
		local d = Land()
		local land, n, w = nil, nil, nil
		if d then land, n, w = d.ui, d.cn or 0, d.cw or 0 else land, n, w = Close() end
		return land and ('%s:%d:%d'):format(land, math.floor(n / STEP), math.floor(w / STEP)) or nil
	end,
	Fill = function(mark)
		local d = Land()
		local land, n, w = nil, nil, nil
		if d then land, n, w = d.map, d.cn, d.cw else land, n, w = Close() end
		if not (land and n) then return end
		local far = (d and ROUND or WIDE) ^ 2
		-- (the ground's own map has every house to press; the globe those in which somebody works)
		local function House(index, one)
			if d and index == d.index or one.town or one.kind or (one.mn - n) ^ 2 + (one.mw - w) ^ 2 > far then return end
			local name, icon = ns.HouseName(land, index)
			if not (d or icon) then return end
			local size = icon and SIGN or name and 16 or 12
			mark({ map = land, x = one.mn, y = one.mw, icon = Marks.Icon(icon or 'door'), size = size, alpha = name and 1 or 0.6, rank = icon and 24 or name and 18 or 8,
				from = not d and CLOSE or nil, name = name or 'Another House', words = name, nofar = d ~= nil,
				lines = icon and function() return Who(ns.HouseFolk(land, index)) end or nil, does = 'open its map', click = function() ns.InsideShow(land, index) end })
		end
		local list = ns.InsideMapOf(land)
		list = list and list.list or {}
		if d then
			for index, one in ipairs(list) do House(index, one) end
		else
			for _, index in ipairs(busy[land] or {}) do House(index, list[index]) end
		end
		-- (those who stand in the open: a stall, a camp)
		if not ns.Get('globePlaces') then return end
		for _, one in ipairs(outside[land] or {}) do
			local icon = (one.x - n) ^ 2 + (one.y - w) ^ 2 <= far and select(2, Trade(one.trade))
			if icon then
				one.name = one.name or ns.WorkerName(one.id) or one.trade
				mark({ map = land, x = one.x, y = one.y, icon = Marks.Icon(icon), size = SIGN, rank = 20, from = not d and CLOSE or nil, name = one.name, what = one.trade, words = one.trade })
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
	ns.InsideOver(place and not place.town and index ~= d.index and index or nil)
end)
