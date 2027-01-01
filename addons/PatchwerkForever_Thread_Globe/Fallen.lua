-- Globe (Thread): the bosses of a dungeon, and which of them have fallen.
--
-- Who there is comes from whoever knows: the game's own dungeon journal, where this game has one for that dungeon (it may
-- say where each stands, too); what you are saved to, which the game lists with its bosses; those you have seen fall; and
-- those you put on the map yourself (OwnMarks.lua). Nothing else is: a boss nobody has told of is not listed.
--
-- Where one stands: your own mark first, then the journal, then where it fell: the spot you stood on where the game gives
-- your place, else the room you were in, by its name (Indoors.lua). A room the map does not know yet is kept by name, and
-- the boss is marked once that room is shown. Each kill where the game gives your place makes it a little truer.
--
-- Fallen are those that fell on this visit (as long as a visit is: Been.lua) and those the game has you saved to. They have
-- a crossed skull on the map, and are ticked off in What Is Here.
-- Kept for each character: mine.been.fallen = { [name] = when }; for all of them: kept.fell[map][name] = { north, west, how
-- often } or { room = its name }.
local _, ns = ...
if not (ns.linked and ns.DungeonLines and ns.OwnBosses) then return end
local Marks = ns.Marks
local Guides = ns.Base and ns.Base.Guides

local NEAR = 40                       -- yards a boss of the journal's may stand from the nearest room, or its map is not ours
local DAY, HOUR = 86400, 3600

local function Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	return select(2, pcall(function(...) return { fn(...) } end, ...))
end
local function One(fn, ...)
	local got = Ask(fn, ...)
	return type(got) == 'table' and got[1] or nil
end
local Plain = ns.Plain
local Bare = ns.BareName

---------------------------------------------------------------------------
-- The game's journal
---------------------------------------------------------------------------
local journal = {}                    -- by dungeon, asked once a session: { { name, journal (its number there), north, west }, ... }
local function Journal(id)
	if journal[id] then return journal[id] end
	local list, ej = {}, rawget(_G, 'C_EncounterJournal') or {}
	journal[id] = list
	local instance = One(ej.GetInstanceForGameMap, id)
	if type(instance) ~= 'number' or instance == 0 then return list end
	local byNumber = {}
	for i = 1, 30 do
		local got = Ask(rawget(_G, 'EJ_GetEncounterInfoByIndex'), i, instance)
		local name, number = type(got) == 'table' and got[1], type(got) == 'table' and got[3]
		if type(name) ~= 'string' or name == '' then break end
		list[i] = { name = name, journal = number }
		if number then byNumber[number] = list[i] end
	end
	-- (where they stand: on the dungeon's own maps of the game's, one a floor)
	local info = Ask(rawget(_G, 'EJ_GetInstanceInfo'), instance)
	local first = type(info) == 'table' and info[7]
	if type(first) ~= 'number' or first == 0 or not (Guides and Guides.WorldOf) then return list end
	local maps = { first }
	local group = One(C_Map.GetMapGroupID, first)
	for _, floor in ipairs(group and One(C_Map.GetMapGroupMembersInfo, group) or {}) do
		if type(floor) == 'table' and floor.mapID ~= first then maps[#maps + 1] = floor.mapID end
	end
	local mp = ns.InsideMapOf(id)
	for _, ui in ipairs(maps) do
		for _, at in ipairs(One(ej.GetEncountersOnMap, ui) or {}) do
			local boss = type(at) == 'table' and byNumber[at.encounterID]
			if boss and not boss.north and type(at.mapX) == 'number' then
				local map, north, west = Guides.WorldOf(ui, at.mapX, at.mapY)
				if map == id and (mp.open or ns.InsideRoomAt(mp, north, west, NEAR)) then boss.north, boss.west = north, west end
			end
		end
	end
	return list
end

---------------------------------------------------------------------------
-- What you are saved to
---------------------------------------------------------------------------
-- All of them, by dungeon, kept until the game says they have changed: { [id] = { till (when it is new), done, all,
-- bosses = { { name, fallen }, ... } } }. Asked of the game once an hour at most; its answer comes a moment later.
local saves, asked
local function Saves()
	if not asked or GetTime() - asked > HOUR then
		asked = GetTime()
		pcall(rawget(_G, 'RequestRaidInfo') or error)
	end
	if saves then return saves end
	saves = {}
	for i = 1, One(rawget(_G, 'GetNumSavedInstances')) or 0 do
		local got = Ask(rawget(_G, 'GetSavedInstanceInfo'), i)
		local id = type(got) == 'table' and got[5] and (ns.ROOMS.maps[got[14] or 0] and got[14] or ns.InsideNamed(got[1]))
		if id then
			local one = { till = GetTime() + (tonumber(got[3]) or 0), all = tonumber(got[11]) or 0, done = tonumber(got[12]) or 0, bosses = {} }
			for n = 1, one.all do
				local boss = Ask(rawget(_G, 'GetSavedInstanceEncounterInfo'), i, n)
				if type(boss) == 'table' and type(boss[1]) == 'string' then one.bosses[#one.bosses + 1] = { name = boss[1], fallen = boss[3] and true or false } end
			end
			saves[id] = one
		end
	end
	return saves
end
-- All you are saved to, for a list: { { id, till, done, all }, ... }, the first to start over first (Days.lua).
function ns.SavedAll()
	local out = {}
	for id, one in pairs(Saves()) do if one.till > GetTime() then out[#out + 1] = { id = id, till = one.till, done = one.done, all = one.all } end end
	table.sort(out, function(a, b) return a.till < b.till end)
	return out
end
-- What you are saved to of a dungeon, or nil.
function ns.SavedTo(id)
	local one = Saves()[id]
	return one and one.till > GetTime() and one or nil
end
Marks.On('UPDATE_INSTANCE_INFO', function()
	saves = nil
	ns.DungeonChanged()
end)

-- How long, in words: '2 days', '5 hours', 'less than an hour'.
local function Long(seconds)
	if seconds >= 2 * DAY then return ('%d days'):format(math.floor(seconds / DAY + 0.5)) end
	return seconds >= HOUR and ns.Count(math.floor(seconds / HOUR + 0.5), '1 hour', '%d hours') or 'less than an hour'
end
ns.Long = Long

---------------------------------------------------------------------------
-- Where they fell
---------------------------------------------------------------------------
local MOST = 10                       -- kills after which one more moves the place no less
local function Fell(id, make) return ns.KeptFor('fell', id, make) end
local function Learn(mp, name)
	local all = Fell(mp.id, true)
	local at = all[name]
	local north, west = ns.InsideHere(mp)
	if north then
		if at and at[1] then
			ns.PlaceNearer(at, north, west, MOST)
		else
			all[name] = { north, west, 1 }
		end
	elseif not (at and at[1]) then
		-- (a spot measured before is truer than a room)
		all[name] = { room = ns.RoomName(mp) }
	end
end

---------------------------------------------------------------------------
-- All of them
---------------------------------------------------------------------------
-- { { name, fallen, north, west, own (your mark of it), fell (its place is where it fell), room (it fell in) }, ... } in the journal's order, then as they were learned; how many
-- have fallen; and what you are saved to, or nil.
function ns.DungeonBosses(id)
	local out, by = {}, {}
	local function Add(name)
		local key = Bare(name)
		if not by[key] then
			by[key] = { name = name }
			out[#out + 1] = by[key]
		end
		return by[key]
	end
	for _, one in ipairs(Journal(id)) do
		local boss = Add(one.name)
		boss.north, boss.west = one.north, one.west
	end
	local saved = ns.SavedTo(id)
	for _, one in ipairs(saved and saved.bosses or {}) do
		local boss = Add(one.name)
		boss.fallen = one.fallen or boss.fallen
	end
	for name in pairs(ns.FallenNow(id)) do Add(name).fallen = true end
	for name, at in pairs(Fell(id)) do
		local boss = Add(name)
		boss.room = at.room
		if not boss.north then
			boss.north, boss.west = at[1], at[2]
			if at.room then boss.north, boss.west = ns.RoomPlace(id, at.room) end
			boss.fell = boss.north ~= nil
		end
	end
	for _, one in ipairs(ns.OwnBosses(id)) do
		local boss = Add(one.name)
		boss.north, boss.west, boss.own = one.north, one.west, true
	end
	local fallen = 0
	for _, one in ipairs(out) do if one.fallen then fallen = fallen + 1 end end
	return out, fallen, saved
end
-- The names of the fallen, as they are compared: { [ns.BareName(name)] = true }.
function ns.FallenNames(id)
	local out = {}
	for _, one in ipairs((ns.DungeonBosses(id))) do if one.fallen then out[Bare(one.name)] = true end end
	return out
end

-- Their lines in What Is Here (DungeonHere.lua).
function ns.BossLines(id, add)
	local bosses, fallen, saved = ns.DungeonBosses(id)
	if saved then
		add({ icon = 'fallen', text = saved.all > 0 and ('Saved, %d of %d fallen'):format(saved.done, saved.all) or 'Saved', far = Long(saved.till - GetTime()),
			tip = { 'You are saved to this one until it is new again.' } })
	end
	if #bosses == 0 then return end
	add({ head = true, text = fallen > 0 and ('Bosses, %d of %d fallen'):format(fallen, #bosses) or 'Bosses' })
	for _, one in ipairs(bosses) do
		add({ icon = one.fallen and 'fallen' or 'boss', text = one.fallen and ns.SOFT:format(one.name .. ', fallen') or one.name,
			does = one.north and 'show it on the map' or 'show the map where it stands', tip = not one.north and { one.room and ('It fell in %s. Show the map that room, and it is marked there.'):format(one.room) or 'The game does not say where it stands.' } or nil,
			click = function()
				if one.north then ns.InsideGo(one.north, one.west, 200) else ns.OwnBossAt(id, one.name) end
			end })
	end
end

-- One falls (the game says so, by name).
local function Falls(name)
	if not Plain(name) or type(name) ~= 'string' or name == '' then return end
	local mp, new = ns.FallenAdd(name)
	if not mp then return end
	if new then Learn(mp, name) end
	ns.DungeonChanged()
end
Marks.On('BOSS_KILL', function(_, name) Falls(name) end)
Marks.On('ENCOUNTER_END', function(_, name, _, _, success) if Plain(success) and (success == 1 or success == true) then Falls(name) end end)

-- Those with a place that is not your own mark: on the map. One that stands where it fell can be put right or forgotten.
local function Click(id, one)
	local _, view = ns.G.Frames()
	ns.G.Menu(view, function(root)
		root:CreateTitle(one.name)
		if ns.WalkLine then ns.WalkLine(root, id, one.north, one.west, one.name) end
		root:CreateButton('Go Closer', function() ns.InsideGo(one.north, one.west, 200) end)
		root:CreateButton('It Stands Somewhere Else', function() ns.OwnBossAt(id, one.name) end)
		root:CreateButton('Forget Where It Fell', function()
			local all = Fell(id, true)
			local was = all[one.name]
			local function Set(to)
				all[one.name] = to
				ns.DungeonChanged()
			end
			Set(nil)
			ns.Did(one.name .. ' is off the map until it falls again.', 'where ' .. one.name .. ' fell', function() Set(was) end)
		end)
	end)
end
Marks.Source('bosses', {
	order = 81, plain = true,
	Shown = function() return ns.Get('globePlaces') and ns.DungeonUp() ~= nil end,
	Key = function() return (ns.DungeonUp()) end,
	Fill = function(mark)
		local id, d = ns.DungeonUp()
		for _, one in ipairs(id and ns.DungeonBosses(id) or {}) do
			if one.north and not one.own then
				mark({ on = d.ui, u = one.north, v = one.west, icon = Marks.Icon(one.fallen and 'fallen' or 'boss'), size = 26, rank = 70, keep = true, name = one.name,
					what = one.fallen and 'A boss, fallen' or 'A boss',
					lines = one.fell and { one.room and 'It fell in ' .. one.room .. '.' or 'It fell about here.' } or nil,
					does = one.fell and { 'put it right, or forget it' } or nil, click = one.fell and function() Click(id, one) end or nil, words = one.name })
			end
		end
	end,
})

-- For the checks outside the game.
function ns.JournalForget() journal, asked, saves = {}, nil, nil end
