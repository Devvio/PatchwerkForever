-- Globe (Thread): places of your own, anywhere in the world: a camp, a cave, where a thing lay. For all your characters.
--
-- Every card of a place (Card.lua) has Keep This Place: the ground pressed, a mark, a place found by name. It takes a name, and
-- a sign of its own if you like (a flag, a chest, danger ...). Pressed, its card changes it or takes it off; Undo takes that back.
-- On the maps of dungeons your own marks are OwnMarks.lua's.
-- Kept: places = { { name, sign, map, x, y }, ... }.
local _, ns = ...
if not (ns.linked and ns.G and ns.Marks and ns.Card) then return end
local G, Marks = ns.G, ns.Marks
local GREY = ns.SOFT

local LONGEST, MOST = 60, 500         -- letters of a name; places kept
local FROM = G.VIEW * 1.5             -- the globe's zoom they come in at
local SIGNS = { { 'flag', 'A Flag' }, { 'note', 'A Note' }, { 'chest', 'A Chest' }, { 'dead', 'Danger' }, { 'mine', 'A Mine' }, { 'inn', 'A Bed' }, { 'shop', 'A Merchant' }, { 'place', 'A Diamond' } }
local SIGN = {}
for _, sign in ipairs(SIGNS) do SIGN[sign[1]] = true end

-- (what may not be in a name: the game's own codes for pictures, colours and links)
local function Clean(name) return ((name or ''):gsub('[|%c]', ''):match('^%s*(.-)%s*$')):sub(1, LONGEST) end

local function List()
	local db = ns.Kept()
	if type(db.places) ~= 'table' then db.places = {} end
	return db.places
end
local function Changed()
	Marks.Changed('mine')
	ns.CardFresh()
	ns.HereStale()
end
-- Some put in and some taken off together, said, with an Undo.
local function Change(off, on, words, undo)
	local function Swap(from, to)
		local list = List()
		for _, one in ipairs(from) do for i = #list, 1, -1 do if list[i] == one then table.remove(list, i) end end end
		for _, one in ipairs(to) do if #list < MOST then list[#list + 1] = one end end
		Changed()
	end
	Swap(off, on)
	ns.Did(words, undo, function() Swap(on, off) end)
end

local function Show(one) ns.Card({ name = one.name, what = 'Your Place', map = one.map, x = one.x, y = one.y }) end
local function AskName(first, Done)
	ns.FindAPlace({ hint = 'What do you call it?', names = { first }, about = 'as it is', Done = function(name)
		name = Clean(name)
		if name ~= '' then Done(name) end
	end })
end

-- The one of yours that lies there (within three yards), if any: a card of that place is its card.
function ns.MyPlaceAt(map, x, y)
	for _, one in ipairs(List()) do
		if one.map == map and (one.x - x) ^ 2 + (one.y - y) ^ 2 < 9 then return one end
	end
	return nil
end
-- Card.lua's button, for a place that is not yours yet.
function ns.KeepPlace(at)
	if #List() >= MOST then return ns.Say(('You have %d places: take some off first.'):format(MOST)) end
	local name, map, x, y = at.name, at.map, at.x, at.y
	AskName(name, function(new)
		local one = { name = new, sign = at.sign or 'flag', map = map, x = x, y = y }
		Change({}, { one }, new .. ' is one of your places.', new .. ' off again')
		Show(one)
	end)
end

Marks.Source('mine', {
	order = 76,
	Shown = function() return #List() > 0 end,
	Fill = function(mark)
		for _, one in ipairs(List()) do
			if Marks.Where(one.map, one.x, one.y) then
				mark({ map = one.map, x = one.x, y = one.y, icon = Marks.Icon(SIGN[one.sign] and one.sign or 'flag'), size = 20, rank = 66, from = FROM, name = one.name, what = 'Your Place', does = { 'its card' },
					click = function() Show(one) end })
			end
		end
	end,
})

---------------------------------------------------------------------------
-- Another name, another sign, or off with it
---------------------------------------------------------------------------
local function Alter(one, key, value, words, undo)
	local was = one[key]
	local function Set(v)
		one[key] = v
		Changed()
	end
	Set(value)
	ns.Did(words, undo, function() Set(was) end)
end
-- Card.lua's button, for one of yours.
function ns.ChangePlace(button, one)
	G.Menu(button, function(root)
		root:CreateTitle(one.name)
		root:CreateButton('Another Name ...', function()
			AskName(one.name, function(name) Alter(one, 'name', name, one.name .. ' is now ' .. name .. '.', 'the name ' .. one.name) end)
		end)
		local sub = root:CreateButton('Another Sign')
		for _, sign in ipairs(SIGNS) do
			sub:CreateButton((one.sign == sign[1] and '> ' or '') .. sign[2], function() Alter(one, 'sign', sign[1], one.name .. ' has another sign.', 'the sign it had') end)
		end
		root:CreateButton('Take It Off', function()
			Change({ one }, {}, one.name .. ' is off the globe.', one.name .. ' on the globe again')
		end)
	end)
end

---------------------------------------------------------------------------
-- All of them
---------------------------------------------------------------------------
local function ZoneOf(one)
	local p = Marks.Where(one.map, one.x, one.y)
	return p and select(2, G.ZoneAt(p)) or nil
end
local function Line(one)
	local p = Marks.Where(one.map, one.x, one.y)
	return { icon = SIGN[one.sign] and one.sign or 'flag', text = one.name, key = one, far = p and ns.AwayFrom(p) or '', does = 'show it on the globe', click = function()
		if not p then return end
		ns.GoToPlace({ name = one.name, kind = 'Your Place', p = p, reach = 0.004 }, true)
	end }
end
-- Those of a zone (none: all), the nearest first.
function ns.PlacesOfMine(zone)
	local out, off = {}, {}
	local _, me = G.MyPlace()
	for _, one in ipairs(List()) do
		if not zone or ZoneOf(one) == zone then
			out[#out + 1] = one
			local p = Marks.Where(one.map, one.x, one.y)
			off[one] = me and p and -G.Dot(me, p) or 9
		end
	end
	table.sort(out, function(a, b)
		if off[a] ~= off[b] then return off[a] < off[b] end
		return a.name < b.name
	end)
	return out
end
local FIRST, LISTED = {}, {}          -- what the parts below put over the list and at its foot: functions of add
local page = { title = 'Your Places', flat = false }
function page.Lines()
	local out, zones, by = {}, {}, {}
	local function add(line) out[#out + 1] = line end
	for _, More in ipairs(FIRST) do More(add) end
	for _, one in ipairs(ns.PlacesOfMine()) do
		local zone = ZoneOf(one) or 'sea'
		if not by[zone] then
			by[zone] = {}
			zones[#zones + 1] = zone
		end
		table.insert(by[zone], one)
	end
	for _, zone in ipairs(zones) do
		add({ head = true, text = zone ~= 'sea' and G.ZoneName(zone) or 'Elsewhere' })
		for _, one in ipairs(by[zone]) do add(Line(one)) end
	end
	if #out == 0 then add({ text = GREY:format('None yet. Press a place on the globe, then Keep This Place.') }) end
	for _, More in ipairs(LISTED) do More(add) end
	return out
end
function ns.PlacesOpen() ns.HereShow(page, ns.Using() ~= 'mouse' or nil) end
function ns.PlacesAny()
	if #List() > 0 then return true end
	local any = false
	for _, More in ipairs(FIRST) do More(function() any = true end) end
	return any
end
ns.FindPage('Your Places', 'marks flags notes kept', function() return ns.PlacesAny() and '' end, ns.PlacesOpen)

---------------------------------------------------------------------------
-- By numbers
---------------------------------------------------------------------------
-- What others write: "45.2 61.3", "The Barrens 45, 61 a cave", "#1413 45.2 61.3 a cave" (the game's number of the map), and the
-- same after /way. In hundredths across and down the zone's map: the one named, else the one in the picture, else yours.
-- Gives { name, map, x, y, p, zone }, or nil.
local Guides = ns.Base and ns.Base.Guides
function ns.PlaceByNumbers(text)
	if not (Guides and Guides.WorldOf) then return nil end
	local before, across, down, name = (' ' .. (text or '') .. ' '):match('^(.-)%s(%d+%.?%d*)%s*[,%s]%s*(%d+%.?%d*)%s(.*)$')
	across, down = tonumber(across), tonumber(down)
	if not across or across > 100 or down > 100 then return nil end
	before = before:match('^%s*(.-)[%s:]*$')
	local ui, zone = tonumber(before:match('^#(%d+)$')), nil
	if not ui and before ~= '' then
		for _, data in pairs(ns.ZONES or {}) do
			for _, z in ipairs(data.zones) do if G.ZoneName(z):lower() == before:lower() then zone = z end end
		end
		if not zone then return nil end
	end
	ui = ui or ns.MapOfZone(zone or ns.ZoneMeant() or {})
	local map, x, y
	if ui then map, x, y = Guides.WorldOf(ui, across / 100, down / 100) end
	local p = map and Marks.Where(map, x, y)
	if not p then return nil end
	name = Clean(name)
	zone = zone or select(2, G.ZoneAt(p))
	return { name = name ~= '' and name or ('%s, %s'):format(across, down), named = name ~= '', map = map, x = x, y = y, p = p, zone = zone and G.ZoneName(zone) or nil }
end
-- Shown on the globe; false where the words are no such place.
function ns.GoByNumbers(text)
	local one = ns.PlaceByNumbers(text)
	if not one then return false end
	ns.Toggle(true)
	ns.GoToPlace({ name = one.name, kind = 'Place', p = one.p, reach = 0.006 }, true)
	return true
end
-- (/way is what other addons use: taken only where nobody has it)
Marks.On('PLAYER_LOGIN', function()
	for key in pairs(SlashCmdList) do
		for i = 1, 9 do
			local word = rawget(_G, 'SLASH_' .. tostring(key) .. i)
			if word == nil then break end
			if ns.Plain(word) and type(word) == 'string' and word:lower() == '/way' then return end
		end
	end
	SLASH_PATCHWERKFOREVER_GLOBEWAY1 = '/way'
	SlashCmdList.PATCHWERKFOREVER_GLOBEWAY = function(text)
		if not ns.Try('the globe', ns.GoByNumbers, text) then ns.Print('Write /way and the numbers of a place on the map of the zone: /way 45.2 61.3, or /way The Barrens 45.2 61.3 and what is there.') end
	end
end)

---------------------------------------------------------------------------
-- Between you and your group
---------------------------------------------------------------------------
-- A card's place sent from its Share menu: to those with the globe it lies on theirs, with your name, until they keep it, log
-- out or leave the group. To all others it can be written in chat, in words and numbers.
local GIVEN = 40                      -- of one of your group's at most
local given = {}                      -- { { name, sign, map, x, y, from, short, colour }, ... }

-- One of yours in the numbers of a map: the map's number, and 0 to 100 across and down it.
local function Numbers(map, x, y)
	local p = Marks.Where(map, x, y)
	local zone = p and select(2, G.ZoneAt(p))
	for _, ui in pairs({ zone and ns.MapOfZone(zone) or false, G.UiMap(map) or false }) do
		local ok, on, pos = pcall(C_Map.GetMapPosFromWorldPos, map, CreateVector2D(x, y), ui or 0)
		local u, v
		if ui and ok and on and pos then u, v = pos:GetXY() end
		if ns.Plain(u) and type(u) == 'number' and u >= 0 and u <= 1 and v >= 0 and v <= 1 then return ui, u * 100, v * 100, zone end
	end
	return nil
end
-- "The Cave, The Barrens 45.2, 61.3"
function ns.PlaceWords(at)
	local ui, across, down, zone = Numbers(at.map, at.x, at.y)
	if not ui then return at.name end
	return ('%s, %s %.1f, %.1f'):format(Clean(at.name), zone and G.ZoneName(zone) or '', across, down)
end
function ns.PlaceSend(at)
	ns.GroupSend(('K:%d:%d:%d:%s:%s'):format(at.map, math.floor(at.x + 0.5), math.floor(at.y + 0.5), at.sign or 'flag', Clean(at.name)))
	ns.Say(Clean(at.name) .. ' is sent to your group.')
end
function ns.PlaceCame(from, short, colour, rest)
	local map, x, y, sign, name = rest:match('^(%d+):(%-?%d+):(%-?%d+):(%a+):(.+)$')
	map, x, y = tonumber(map), tonumber(x), tonumber(y)
	name = Clean(name)
	local p = map and name ~= '' and Marks.Where(map, x, y)
	if not p then return end
	local n = 0
	for i = #given, 1, -1 do
		local one = given[i]
		if one.from == from then
			n = n + 1
			if n >= GIVEN or one.name == name and one.map == map and one.x == x and one.y == y then table.remove(given, i) end
		end
	end
	given[#given + 1] = { name = name, sign = SIGN[sign] and sign or 'flag', map = map, x = x, y = y, from = from, short = short, colour = colour }
	Marks.Changed('sent')
	ns.HereStale()
	G.PrepareArt()
	local zone = select(2, G.ZoneAt(p))
	ns.Say(('%s sent you a place: %s%s. It is on your globe, and in Your Places.'):format(short, name, zone and ', ' .. G.ZoneName(zone) or ''))
end
local function Given()
	local out = {}
	for _, one in ipairs(given) do if not ns.MyPlaceAt(one.map, one.x, one.y) then out[#out + 1] = one end end
	return out
end
local function GivenCard(one) return { name = one.name, what = 'From ' .. one.short, kind = 'From ' .. one.short, map = one.map, x = one.x, y = one.y, p = Marks.Where(one.map, one.x, one.y), sign = one.sign, reach = 0.004 } end
Marks.Source('sent', {
	order = 77,
	Shown = function() return #given > 0 end,
	Fill = function(mark)
		for _, one in ipairs(Given()) do
			mark({ map = one.map, x = one.x, y = one.y, icon = Marks.Icon(one.sign), tint = one.colour, size = 20, rank = 67, from = FROM, name = one.name, what = 'From ' .. one.short, does = { 'its card, to keep it' },
				click = function() ns.Card(GivenCard(one)) end })
		end
	end,
})
Marks.On('GROUP_ROSTER_UPDATE', function()
	if #given > 0 and not ns.PingSeen() then
		given = {}
		Marks.Changed('sent')
		ns.HereStale()
	end
end)
FIRST[#FIRST + 1] = function(add)
	local list = Given()
	if #list > 0 then add({ head = true, text = 'From Your Group' }) end
	for _, one in ipairs(list) do
		add({ icon = one.sign, tint = one.colour, text = one.name .. GREY:format(', from ' .. one.short), key = one, far = ns.AwayFrom(Marks.Where(one.map, one.x, one.y)) or '', does = 'show it on the globe',
			click = function()
				ns.GoToPlace(GivenCard(one), true)
				ns.Card(GivenCard(one))
			end })
	end
end
