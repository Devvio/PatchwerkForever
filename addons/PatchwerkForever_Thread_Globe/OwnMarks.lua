-- Globe (Thread): your own marks on a dungeon's map.
--
-- A press on a room (a click, Enter or the gamepad's first button at the cross; or the map pin's own key) offers what can
-- be put there: a boss, a chest, a note, a place to meet, or that you are here (Indoors.lua). A boss takes the name of the
-- one you have targeted, or one you write; a note is a few words. They are there on every visit, for all your characters.
-- Pressed, one is named anew, put somewhere else or taken off; Undo takes that back.
--
-- Nothing is guessed: the map marks no boss you have not put there, or seen fall (Fallen.lua).
-- Kept: marks[map] = { { kind, name, north, west }, ... }.
local _, ns = ...
if not (ns.linked and ns.DungeonUp) then return end
local Marks, Up = ns.Marks, ns.DungeonUp

local LONGEST = 40                    -- letters of a name
local KINDS = {
	boss = { icon = 'boss', name = 'A Boss', what = 'A boss, put here by you', put = 'A Boss ...', hint = 'The name of the boss', size = 26, rank = 70 },
	chest = { icon = 'chest', name = 'A Chest', what = 'A chest, put here by you', put = 'A Chest', hint = 'What is it?', size = 22, rank = 55 },
	note = { icon = 'note', name = 'A Note', what = 'A note of yours', put = 'A Note ...', hint = 'What does it say?', size = 22, rank = 56 },
	meet = { icon = 'flag', name = 'Meet Here', what = 'A place to meet', put = 'A Place To Meet', hint = 'What is it?', size = 26, rank = 72 },
}
local ORDER = { 'boss', 'chest', 'note', 'meet' }

local function List(id, make) return ns.KeptFor('marks', id, make) end
ns.OwnKinds, ns.OwnList = KINDS, List      -- (GroupMarks.lua)

-- The bosses among them.
function ns.OwnBosses(id)
	local out = {}
	for _, one in ipairs(List(id)) do if one.kind == 'boss' then out[#out + 1] = one end end
	return out
end

-- What else is marked on a dungeon's map: yours, and the ways in: { { name, icon, north, west }, ... }.
function ns.DungeonMarks(id)
	local out = {}
	for _, one in ipairs(List(id)) do
		if KINDS[one.kind] and one.kind ~= 'boss' then out[#out + 1] = { name = one.name, icon = KINDS[one.kind].icon, north = one.north, west = one.west } end
	end
	for _, one in ipairs(ns.GivenMarks and ns.GivenMarks(id) or {}) do
		out[#out + 1] = { name = ('%s (%s)'):format(one.name, one.short), icon = KINDS[one.kind].icon, north = one.north, west = one.west }
	end
	for _, way in ipairs(ns.DUNGEON_WAYS[id] or {}) do out[#out + 1] = { name = way[3] or 'Way in', icon = 'door', north = way[1], west = way[2] } end
	return out
end

-- One put in (was: nil), changed (one: what it is now) or taken off (one: nil); said, and taken back with Undo.
local function Change(id, was, one, words, undo)
	local list = List(id, true)
	local function Swap(from, to)
		local at = #list + 1
		for i, m in ipairs(list) do if m == from then at = i end end
		if to then list[at] = to else table.remove(list, at) end
		ns.DungeonChanged()
	end
	Swap(was, one)
	ns.Did(words, undo, function() Swap(one, was) end)
end

-- The one you have targeted: a creature's name, for a boss.
local function Target()
	if not (UnitExists and UnitExists('target')) then return nil end
	local ok, name = pcall(function() return not (UnitIsPlayer and UnitIsPlayer('target')) and UnitName('target') or nil end)
	if ok and ns.Plain(name) and type(name) == 'string' and name ~= '' then return name end
	return nil
end

local function Put(id, kind, name, north, west)
	Change(id, nil, { kind = kind, name = name:sub(1, LONGEST), north = north, west = west }, name .. ' is on the map.', 'no ' .. name .. ' there')
end
-- Marks of your group's, kept as yours (GroupMarks.lua).
function ns.OwnKeep(id, ones)
	local list, new = List(id, true), {}
	for i, one in ipairs(ones) do new[i] = { kind = one.kind, name = one.name, north = one.north, west = one.west } end
	local function Set(on)
		for _, one in ipairs(new) do
			if on then list[#list + 1] = one else for i, m in ipairs(list) do if m == one then table.remove(list, i) break end end end
		end
		ns.DungeonChanged()
	end
	Set(true)
	ns.Did(#new == 1 and new[1].name .. ' is one of your marks now.' or ('%d are your marks now.'):format(#new), #new == 1 and 'that mark as yours' or 'those marks as yours', function() Set(false) end)
end
local function AskName(kind, first, Done)
	ns.FindAPlace({ hint = KINDS[kind].hint, names = { first or KINDS[kind].name }, about = first and 'as it is' or 'with no name', Done = Done })
end

-- A boss whose place nobody has told, or that stands elsewhere: the next press on the map is where it stands.
function ns.OwnBossAt(id, name)
	ns.Say(('Press the place on the map where %s stands.'):format(name))
	ns.DungeonNextPress(id, 'It stands here', 'There is no room there.', function(north, west) Put(id, 'boss', name, north, west) end)
end

-- A press on the map of the dungeon, at x, y of the picture: what to put there. False off its rooms.
local function Offer(x, y)
	local id, d, whole = Up()
	if not id or whole then return false end
	local north, west = ns.InsideSpot(x, y)
	if not north then return false end
	local _, view = ns.G.Frames()
	return ns.G.Menu(view, function(root)
		root:CreateTitle('Put Here')
		if ns.WalkLine and ns.InDungeon(id) then ns.WalkLine(root, id, north, west, 'the place you pressed') end
		if ns.PingSeen and ns.PingSeen() then root:CreateButton('Ping It For Your Group', function() ns.PingPlace(id, north, west) end) end
		local target, here = Target(), d.unplaced and ns.RoomName(d.inside)
		if here then root:CreateButton('I Am Here: ' .. here, function() ns.DungeonHere(id, here, north, west) end) end
		if target then root:CreateButton('A Boss: ' .. target, function() Put(id, 'boss', target, north, west) end) end
		for _, kind in ipairs(ORDER) do
			root:CreateButton(KINDS[kind].put, function()
				if KINDS[kind].put:sub(-3) ~= '...' then return Put(id, kind, KINDS[kind].name, north, west) end
				AskName(kind, nil, function(name) Put(id, kind, name, north, west) end)
			end)
		end
	end)
end
-- The map pin's key, or Ctrl-click: here it is one of these. True while a dungeon's map is up.
function ns.OwnMarkAt(x, y)
	if not Up() then return false end
	if not Offer(x, y) then ns.Say('There is no room there to put a mark on.') end
	return true
end

local function Alter(id, one, with, words, undo)
	local new = { kind = one.kind, name = one.name, north = one.north, west = one.west }
	for key, v in pairs(with) do new[key] = v end
	Change(id, one, new, words, undo)
end
local function Click(id, one)
	local _, view = ns.G.Frames()
	ns.G.Menu(view, function(root)
		root:CreateTitle(one.name)
		if ns.WalkLine then ns.WalkLine(root, id, one.north, one.west, one.name) end
		root:CreateButton('Another Name ...', function()
			AskName(one.kind, one.name, function(name) Alter(id, one, { name = name:sub(1, LONGEST) }, one.name .. ' is now ' .. name .. '.', 'the name ' .. one.name) end)
		end)
		root:CreateButton('Put It Somewhere Else', function()
			ns.Say(('Press the place on the map where %s is.'):format(one.name))
			ns.DungeonNextPress(id, 'It is here', 'There is no room there.', function(north, west)
				Alter(id, one, { north = north, west = west }, one.name .. ' is here now.', one.name .. ' where it was')
			end)
		end)
		if ns.ShareMark and ns.PingSeen() then root:CreateButton('Share With Your Group', function() ns.ShareMark(id, one) end) end
		root:CreateButton('Take It Off', function() Change(id, one, nil, one.name .. ' is off the map.', one.name .. ' on the map again') end)
	end)
end

Marks.Source('own', {
	order = 82, plain = true,
	Shown = function() return Up() ~= nil end,
	Key = function() return (Up()) end,
	Fill = function(mark)
		local id, d = Up()
		local down = id and ns.FallenNames(id)
		for _, one in ipairs(id and List(id) or {}) do
			local kind = KINDS[one.kind]
			if kind then
				local fallen = one.kind == 'boss' and down[ns.BareName(one.name)]
				mark({ on = d.ui, u = one.north, v = one.west, icon = Marks.Icon(fallen and 'fallen' or kind.icon), size = kind.size, rank = kind.rank, keep = true, name = one.name, what = fallen and 'A boss, fallen' or kind.what,
					words = (one.kind ~= 'chest' or one.name ~= kind.name) and one.name or nil,
					does = { 'the way there, another name, or off with it' }, click = function() Click(id, one) end })
			end
		end
	end,
	Press = function(button, x, y, byKey)
		if button ~= 'LeftButton' then return false end
		if byKey then x, y = 0, 0 end
		return Offer(x, y)
	end,
})
