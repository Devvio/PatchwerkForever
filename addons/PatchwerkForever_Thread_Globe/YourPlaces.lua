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
		for _, More in ipairs(ns.PlaceMenu) do More(root, one) end
		root:CreateButton('Take It Off', function()
			Change({ one }, {}, one.name .. ' is off the globe.', one.name .. ' on the globe again')
		end)
	end)
end
ns.PlaceMenu = {}                     -- what the files after this one add to it
