-- Globe (Thread): what is marked on a dungeon's own map.
--
--   ways in      where you stand as you come in (Parts.lua). The game does not say where you are in most dungeons: the
--                way in is then what a map can be read from. Where I Am, pressed there, brings the map to it, and
--                pressed again shows the whole
--   your room    where the game does not give your place it still has a name for the room you are in. I Am Here, then a
--                press on that room, and the map knows it by that name from then on: it is marked, the map opens round
--                it, and goes with you from one such room to the next
--   rooms        the names learned so, written on the map; pressed, one is put somewhere else or taken off
--
-- All of it is on the dungeon's map alone (Marks.lua: on = 'inside:36', u and v yards north and west).
local _, ns = ...
if not (ns.linked and ns.Marks and ns.InsideOpen) then return end
local Marks = ns.Marks
local DOT = Marks.Icon('dot')

-- The dungeon whose map is up: its number, what is known of its map, and whether it is the whole of a dungeon in parts; nil
-- with none.
local function Up()
	local d = ns.FlatNow()
	if d and d.inside and not d.map then return d.inside.id, d, d.parts ~= nil and not d.part end
	return nil
end
ns.DungeonUp = Up
-- (what marks of such a map are laid for: Marks.Source's Key)
local function Which() return (Up()) end
-- Something of a dungeon changed (a mark, a room's name, a boss): its marks and its list are made anew.
function ns.DungeonChanged()
	for _, source in ipairs({ 'own', 'given', 'bosses', 'rooms', 'youin' }) do Marks.Changed(source) end
	ns.HereStale()
end

Marks.Source('waysin', {
	order = 32, plain = true,
	Shown = function() return ns.Get('globePlaces') and Up() ~= nil end,
	Key = Which,
	Fill = function(mark)
		local id, d = Up()
		-- (in the dungeon it is the way out, to be walked to: ThatWay.lua)
		local door = id and not ns.InDungeon(id) and ns.DungeonDoor(id)
		for _, way in ipairs(id and ns.DUNGEON_WAYS[id] or {}) do
			mark({ on = d.ui, u = way[1], v = way[2], icon = Marks.Icon('door'), size = 22, rank = 60, keep = true, dy = 0,
				name = way[3] or 'Way in', what = 'Where you come into ' .. d.name, words = way[3] or 'Way in',
				does = door and { 'show its door on the globe' } or nil, click = door and function() ns.ToDungeonDoor(id) end or nil })
		end
	end,
})

---------------------------------------------------------------------------
-- The room you are in, by its name
---------------------------------------------------------------------------
-- The game has a name for most rooms (the words over its minimap) and says it wherever you are, even where it does not
-- give your place. So a room shown to the map once is known by that name from then on, for all your characters. Where the
-- game does give your place, the rooms' places are learned as you walk. Kept with the saved data: rooms[map][name] =
-- { north, west, how often it was measured (0: you showed it) }.
local Bare = ns.BareName
local Plain = ns.Plain
local function InIt(id)
	local ok, _, _, _, map = pcall(UnitPosition, 'player')
	if ok and Plain(map) and map == id then return true end
	local got = IsInInstance and IsInInstance() and GetInstanceInfo and select(8, GetInstanceInfo())
	return Plain(got) and got == id
end
ns.InDungeon = InIt
-- The game's word for the room you are in, of the dungeon mp; nil where it only says the dungeon's name, or nothing.
-- (asked several times a drawing: worked out again only when the game's words are others)
local heard = {}
function ns.GameWords(ask)
	local ok, words = pcall(rawget(_G, ask) or error)
	return ok and Plain(words) and type(words) == 'string' and words or ''
end
local Words = ns.GameWords
function ns.RoomName(mp)
	if not InIt(mp.id) then return nil end
	local sub, map = Words('GetSubZoneText'), Words('GetMinimapZoneText')
	if heard.mp ~= mp or heard.sub ~= sub or heard.map ~= map then
		local own = Bare(mp.name)
		heard.mp, heard.sub, heard.map = mp, sub, map
		heard.name = sub ~= '' and Bare(sub) ~= own and sub or map ~= '' and Bare(map) ~= own and map or nil
	end
	return heard.name
end
local function Rooms(id, make) return ns.KeptFor('rooms', id, make) end
-- Where the room you are in is, if the map knows it: north, west, its name.
function ns.RoomNow(mp)
	local name = ns.RoomName(mp)
	local at = name and Rooms(mp.id)[name]
	if at then return at[1], at[2], name end
	return nil
end

-- Where a room of that name is, if the map knows it: north, west.
function ns.RoomPlace(id, name)
	local at = name and Rooms(id)[name]
	if at then return at[1], at[2] end
	return nil
end

-- One put in, moved or taken off (at: nil), said, and taken back with Undo.
local function KeepRoom(id, name, at, words, what)
	local rooms = Rooms(id, true)
	local was = rooms[name]
	local function Set(to)
		rooms[name] = to
		ns.DungeonChanged()
	end
	Set(at)
	ns.Did(words, what, function() Set(was) end)
end

local function Show(north, west)
	ns.InsideGo(north, west, 260)
	ns.FlatNow().near = true
end
-- The next press on the dungeon's map is a room: Put(north, west). says: what that press does; no: what is said where
-- there is no room.
function ns.DungeonNextPress(id, says, no, Put)
	local function Took(button, x, y)
		if button ~= 'LeftButton' then return true end
		local now = ns.FlatNow()
		if not (now and now.inside and now.inside.id == id) then return false end
		local north, west = ns.InsideSpot(x, y)
		if north then
			Put(north, west)
		else
			ns.Say(no)
			ns.GlobeNextPress(Took, says)
		end
		return true
	end
	ns.GlobeNextPress(Took, says)
end
-- You are in the room there: kept by the name the game has for it.
local function HereIs(id, name, north, west)
	KeepRoom(id, name, { north, west, 0 }, name .. ' is here. The map opens on it from now on when you are in it.', 'the place of ' .. name)
	Show(north, west)
end
-- I Am Here: the next press on the map is the room you stand in.
function ns.IAmHere()
	local id, d = Up()
	local name = id and ns.RoomName(d.inside)
	if not name then return ns.Say('The game has no name for this room, so the map could not know it again.') end
	ns.DungeonNextPress(id, 'You stand here', 'There is no room there. Press the one you stand in.', function(north, west) HereIs(id, name, north, west) end)
	ns.Say(('You are in %s. Press that room on the map.'):format(name))
end

-- The rooms known, by name; pressed, one can be put right.
Marks.Source('rooms', {
	order = 30, plain = true,
	Shown = function() return ns.Get('globePlaces') and Up() ~= nil end,
	Key = function()
		local id, d = Up()
		return id and ('%d %s'):format(id, d.unplaced and ns.RoomName(d.inside) or '')
	end,
	Fill = function(mark)
		local id, d = Up()
		local you = id and d.unplaced and ns.RoomName(d.inside)
		for name, at in pairs(id and Rooms(id) or {}) do
			-- (the one you are in says so itself)
			if name ~= you then
				mark({ on = d.ui, u = at[1], v = at[2], icon = DOT, size = 9, rank = 25, minor = true, name = name, words = name,
					what = at[3] == 0 and 'A room you showed the map' or 'A room you have been in', does = { 'put it right, or take it off' },
					click = function()
						local _, view = ns.G.Frames()
						ns.G.Menu(view, function(root)
							root:CreateTitle(name)
							root:CreateButton('Go Closer', function() ns.InsideGo(at[1], at[2], 200) end)
							root:CreateButton('It Is Somewhere Else', function()
								ns.DungeonNextPress(id, 'It is here', 'There is no room there. Press the one it is.', function(north, west)
									KeepRoom(id, name, { north, west, 0 }, name .. ' is here.', 'the place of ' .. name)
								end)
								ns.Say(('Press the room on the map that is %s.'):format(name))
							end)
							root:CreateButton('Take It Off', function() KeepRoom(id, name, nil, name .. ' is off the map.', 'the name ' .. name) end)
						end)
					end })
			end
		end
	end,
})

ns.DungeonHere = HereIs

-- You, by the room: where the game does not give your place.
Marks.Source('youin', {
	order = 84, plain = true,
	Shown = function() return Up() ~= nil and select(2, Up()).unplaced or false end,
	Key = function()
		local id, d = Up()
		if not (id and d.unplaced) then return nil end
		local north, west, name = ns.RoomNow(d.inside)
		return north and ('%d %s %d %d'):format(id, name, north, west) or id
	end,
	Fill = function(mark)
		local id, d = Up()
		if not id then return end
		local north, west, name = ns.RoomNow(d.inside)
		if not north then return end
		mark({ on = d.ui, u = north, v = west, icon = Marks.Icon('you'), size = 26, rank = 95, keep = true, name = name, words = 'You: ' .. name, keepWords = true,
			what = 'The room you are in', lines = { 'By its name: the game does not give your place in it.' } })
	end,
})

-- Into another room: the map goes there too, unless you have moved it yourself.
local last
local function Walked()
	local id, d = Up()
	local name = id and ns.RoomName(d.inside)
	if not name or name == last then return end
	last = name
	ns.G.Changed()
	local north, west = ns.RoomNow(d.inside)
	if north and d.near then Show(north, west) end
end
for _, event in ipairs({ 'ZONE_CHANGED', 'ZONE_CHANGED_INDOORS', 'ZONE_CHANGED_NEW_AREA' }) do Marks.On(event, Walked) end

-- (learned as you walk, where the game gives your place (Been.lua): the middle of where you have been in it)
local MOST = 60
function ns.PlaceNearer(at, north, west, most)
	local n = math.min(at[3] + 1, most)
	at[1], at[2], at[3] = at[1] + (north - at[1]) / n, at[2] + (west - at[2]) / n, n
end
function ns.RoomLearn(id, name, north, west)
	local rooms = Rooms(id, true)
	local at = rooms[name]
	if not at or at[3] == 0 then
		rooms[name] = { north, west, 1 }
		ns.DungeonChanged()
	else
		ns.PlaceNearer(at, north, west, MOST)
	end
end

-- The button, by the Globe button (Flat.lua lays it), while the room has a name and no place.
local button
function ns.IAmHereButton()
	local id, d = Up()
	local want = id and d.unplaced and ns.RoomName(d.inside) and not ns.RoomNow(d.inside)
	if not want then
		if button then button:Hide() end
		return nil
	end
	if not button then
		local _, view = ns.G.Frames()
		button = CreateFrame('Button', nil, view, 'UIPanelButtonTemplate')
		button:SetSize(96, 22)
		button:SetText('I Am Here')
		button:SetFrameLevel(view:GetFrameLevel() + 6)
		button:SetScript('OnClick', function() ns.Try('the globe', ns.IAmHere) end)
		button:SetScript('OnEnter', function(self)
			ns.Tip(self, 'ANCHOR_BOTTOMRIGHT', { name = 'I Am Here', does = 'then press the room you stand in',
				lines = { 'The game does not give your place in this dungeon, but it has a name for the room. Show the map which room that is, and it opens there from then on.' } })
		end)
		button:SetScript('OnLeave', ns.TipOff)
		ns.GlobeFit(button, 'tab')
	end
	ns.ButtonFit(button)
	button:Show()
	return button
end
ns.GlobeOn('tools', function(root)
	local id, d = Up()
	if id then root:CreateButton('Its Door On The Globe', function() ns.ToDungeonDoor(id) end) end
	if id and d.unplaced and ns.RoomName(d.inside) then root:CreateButton('I Am Here', function() ns.Try('the globe', ns.IAmHere) end) end
end)

-- Where you most likely are in a dungeon that does not say (north, west): for Where I Am (Inside.lua).
function ns.InsideGuess(id)
	local north, west, name = ns.RoomNow(ns.InsideMapOf(id))
	if north then return north, west, name end
	local ways = ns.DUNGEON_WAYS[id]
	-- (more than one way in: nothing says which it was)
	if ways and #ways == 1 then return ways[1][1], ways[1][2], ways[1][3] or 'the way in' end
	return nil
end
