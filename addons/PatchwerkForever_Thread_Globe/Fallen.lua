-- Globe (Thread): the bosses of a dungeon, and which of them have fallen.
--
-- Who there is comes from whoever knows: the game's own dungeon journal, where this game has one for that dungeon (it may
-- say where each stands, too); what you are saved to, which the game lists with its bosses; those you have seen fall; and
-- those you put on the map yourself (OwnMarks.lua). Nothing else is: a boss nobody has told of is not listed.
--
-- Fallen are those that fell on this visit (as long as a visit is: Been.lua) and those the game has you saved to. They have
-- a crossed skull on the map, and are ticked off in What Is Here.
-- Kept for each character: mine.been.fallen = { [name] = when }.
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
local function Plain(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end
local function Bare(name) return (name:lower():gsub('[^%w]', '')) end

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
-- { left (seconds until it is new), done, all, bosses = { { name, fallen }, ... } }, or nil.
local function Saved(id)
	for i = 1, One(rawget(_G, 'GetNumSavedInstances')) or 0 do
		local got = Ask(rawget(_G, 'GetSavedInstanceInfo'), i)
		if type(got) == 'table' and got[5] and type(got[1]) == 'string' and (got[14] == id or ns.InsideNamed(got[1]) == id) then
			local out = { left = tonumber(got[3]) or 0, all = tonumber(got[11]) or 0, done = tonumber(got[12]) or 0, bosses = {} }
			for n = 1, out.all do
				local one = Ask(rawget(_G, 'GetSavedInstanceEncounterInfo'), i, n)
				if type(one) == 'table' and type(one[1]) == 'string' then out.bosses[#out.bosses + 1] = { name = one[1], fallen = one[3] and true or false } end
			end
			return out
		end
	end
	return nil
end
-- (asked of the game when a dungeon's list is first laid; its answer comes a moment later)
local asked
local function AskSaved()
	if asked and GetTime() - asked < HOUR then return end
	asked = GetTime()
	pcall(rawget(_G, 'RequestRaidInfo') or error)
end
Marks.On('UPDATE_INSTANCE_INFO', ns.HereStale)

-- How long, in words: '2 days', '5 hours', 'less than an hour'.
local function Long(seconds)
	if seconds >= 2 * DAY then return ('%d days'):format(math.floor(seconds / DAY + 0.5)) end
	return seconds >= HOUR and ns.Count(math.floor(seconds / HOUR + 0.5), '1 hour', '%d hours') or 'less than an hour'
end

---------------------------------------------------------------------------
-- All of them
---------------------------------------------------------------------------
-- { { name, fallen, north, west, own (your mark of it) }, ... } in the journal's order, then as they were learned; how many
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
	AskSaved()
	local saved = Saved(id)
	for _, one in ipairs(saved and saved.bosses or {}) do
		local boss = Add(one.name)
		boss.fallen = one.fallen or boss.fallen
	end
	for name in pairs(ns.FallenNow(id)) do Add(name).fallen = true end
	for _, one in ipairs(ns.OwnBosses(id)) do
		local boss = Add(one.name)
		boss.north, boss.west, boss.own = one.north, one.west, true
	end
	local fallen = 0
	for _, one in ipairs(out) do if one.fallen then fallen = fallen + 1 end end
	return out, fallen, saved
end
-- Whether one of that name has fallen.
function ns.HasFallen(id, name)
	for _, one in ipairs((ns.DungeonBosses(id))) do if one.fallen and Bare(one.name) == Bare(name) then return true end end
	return false
end

-- Their lines in What Is Here (DungeonHere.lua).
function ns.BossLines(id, add)
	local bosses, fallen, saved = ns.DungeonBosses(id)
	if saved then
		add({ icon = 'fallen', text = saved.all > 0 and ('Saved, %d of %d fallen'):format(saved.done, saved.all) or 'Saved', far = saved.left > 0 and Long(saved.left) or '',
			tip = { 'You are saved to this one until it is new again.' } })
	end
	if #bosses == 0 then return end
	add({ head = true, text = fallen > 0 and ('Bosses, %d of %d fallen'):format(fallen, #bosses) or 'Bosses' })
	for _, one in ipairs(bosses) do
		add({ icon = one.fallen and 'fallen' or 'boss', text = one.fallen and ns.SOFT:format(one.name .. ', fallen') or one.name,
			does = one.north and 'show it on the map' or 'show the map where it stands', tip = not one.north and { 'The game does not say where it stands.' } or nil,
			click = function()
				if one.north then ns.InsideGo(one.north, one.west, 200) else ns.OwnBossAt(id, one.name) end
			end })
	end
end

-- One falls (the game says so, by name).
local function Fell(name)
	if not Plain(name) or type(name) ~= 'string' or name == '' then return end
	local id = ns.FallenAdd(name)
	if not id then return end
	Marks.Changed('own')
	Marks.Changed('bosses')
	ns.HereStale()
end
Marks.On('BOSS_KILL', function(_, name) Fell(name) end)
Marks.On('ENCOUNTER_END', function(_, name, _, _, success) if Plain(success) and (success == 1 or success == true) then Fell(name) end end)

-- Those the journal has a place for, and you have none for: on the map.
Marks.Source('bosses', {
	order = 81, plain = true,
	Shown = function() return ns.Get('globePlaces') and ns.DungeonUp() ~= nil end,
	Key = function()
		local id, d = ns.DungeonUp()
		return id and id .. (d.parts and not d.part and ' whole' or '')
	end,
	Fill = function(mark)
		local id, d = ns.DungeonUp()
		for _, one in ipairs(id and ns.DungeonBosses(id) or {}) do
			if one.north and not one.own then
				mark({ on = d.ui, u = one.north, v = one.west, icon = Marks.Icon(one.fallen and 'fallen' or 'boss'), size = 26, rank = 70, keep = true, name = one.name,
					what = one.fallen and 'A boss, fallen' or 'A boss', words = not (d.parts and not d.part) and one.name or nil })
			end
		end
	end,
})

-- For the checks outside the game.
function ns.JournalForget() journal, asked = {}, nil end
