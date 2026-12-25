-- Globe (Thread): what is in a dungeon for you: What Is Here, while a dungeon's map is up.
--
--     What Is Here
--     About levels 17-26, right for you
--     ?  Red Silk Bandanas, to hand in
--     o  The Defias Brotherhood                       1 of 3
--     !  2 quests to pick up, 1 later                 (with QuestieDB)
--     Bosses, 1 of 2 fallen
--     x  Rhahk'Zor, fallen
--     x  Edwin VanCleef
--     On This Map
--     n  Way in
--
-- Your quests for it are those the game's own log has under its name, or that QuestieDB has there. Pointed at, one says what
-- is still to be done and who has it (with QuestieDB). A click opens it in the quest log; on something marked on the map, it
-- goes there.
local _, ns = ...
if not (ns.linked and ns.DungeonUp and ns.InsideNamed) then return end
local Marks = ns.Marks
local QuestDB = ns.Base and ns.Base.QuestDB
local log = C_QuestLog or {}

local MOST, WHO = 8, 3                -- quests listed at most, and marks; and who has a thing
local GREY = ns.SOFT

local function Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a = pcall(fn, ...)
	return ok and a or nil
end
local function Get(kind, id, field) return QuestDB and QuestDB.Get and QuestDB.Get(kind, id, field) or nil end

-- The dungeon that creatures stand in, by where QuestieDB has them; nil out in the world.
-- (kept for the session once QuestieDB has it)
local npcs = {}
local function DungeonOfNpc(npc)
	if npcs[npc] ~= nil then return npcs[npc] or nil end
	for area in pairs(Get('Npc', npc, 'spawns') or {}) do
		local id = ns.DungeonOfArea and ns.DungeonOfArea(area)
		if id then
			npcs[npc] = id
			return id
		end
	end
	if QuestDB and QuestDB:Ready() then npcs[npc] = false end
	return nil
end

-- The dungeons a quest is done in, { [id] = true } (header: the game's words over it in the log): kept for the session.
local whither = {}
local function Dungeons(quest, header)
	if whither[quest] then return whither[quest] end
	local out = {}
	local ready = QuestDB and QuestDB:Ready()
	local at = ns.InsideNamed(header) or ns.DungeonOfArea and ns.DungeonOfArea(Get('Quest', quest, 'zoneOrSort'))
	if at then
		out[at] = true
	elseif ready then
		-- (by who is to be slain, and who has what is to be fetched)
		local function Of(npcs)
			for _, npc in ipairs(type(npcs) == 'table' and npcs or {}) do
				local id = DungeonOfNpc(type(npc) == 'table' and npc[1] or npc)
				if id then out[id] = true end
			end
		end
		local parts = Get('Quest', quest, 'objectives') or {}
		Of(parts[1])
		for _, one in ipairs(type(parts[3]) == 'table' and parts[3] or {}) do Of(Get('Item', one[1], 'npcDrops')) end
	end
	-- (QuestieDB may come a moment later: asked again until it is there)
	if at or ready then whither[quest] = out end
	return out
end

-- Each quest of your log: fn(its number, its place in the log, its name, the dungeons it is done in).
local function EachOfLog(fn)
	local header
	for i = 1, Ask(log.GetNumQuestLogEntries) or 0 do
		local info = Ask(log.GetInfo, i)
		if type(info) == 'table' then
			if info.isHeader then
				header = info.title
			elseif not info.isHidden and type(info.questID) == 'number' then
				fn(info.questID, i, info.title or 'Quest', Dungeons(info.questID, header))
			end
		end
	end
end
local function Done(quest) return (Ask(log.IsComplete, quest) or Ask(log.ReadyForTurnIn, quest)) and true or false end

-- Your quests for a dungeon: { { id, name, done, parts = the game's objectives }, ... }, those to hand in first.
function ns.QuestsIn(id)
	local out = {}
	EachOfLog(function(quest, n, name, at)
		if at[id] then out[#out + 1] = { id = quest, n = n, name = name, done = Done(quest), parts = Ask(log.GetQuestObjectives, quest) or {} } end
	end)
	table.sort(out, function(a, b)
		if a.done ~= b.done then return a.done end
		return a.n < b.n
	end)
	return out
end
-- How many you have for each dungeon: { [id] = { n, done } }.
function ns.QuestsByDungeon()
	local out = {}
	EachOfLog(function(quest, _, _, at)
		for id in pairs(at) do
			local one = out[id] or { n = 0, done = 0 }
			out[id] = one
			one.n, one.done = one.n + 1, one.done + (Done(quest) and 1 or 0)
		end
	end)
	return out
end

-- Who has what a quest still asks for, in words: 'Red Silk Bandana: Defias Miner, Defias Overseer'.
local function Who(quest, id)
	local out = {}
	local parts = Get('Quest', quest, 'objectives')
	for _, item in ipairs(type(parts) == 'table' and type(parts[3]) == 'table' and parts[3] or {}) do
		local name, names = Get('Item', item[1], 'name'), {}
		for _, npc in ipairs(name and Get('Item', item[1], 'npcDrops') or {}) do
			if #names < WHO and DungeonOfNpc(npc) == id then names[#names + 1] = Get('Npc', npc, 'name') end
		end
		if #names > 0 then out[#out + 1] = ('%s: from %s'):format(name, table.concat(names, ', ')) end
	end
	return out
end

-- How far a quest is, short: '3 of 10', or how many of its parts are done.
local function HowFar(one)
	if one.done or #one.parts == 0 then return '' end
	local first = one.parts[1]
	if #one.parts == 1 and type(first.numRequired) == 'number' and first.numRequired > 1 then return ('%d of %d'):format(first.numFulfilled or 0, first.numRequired) end
	local done = 0
	for _, part in ipairs(one.parts) do if part.finished then done = done + 1 end end
	return ('%d of %d'):format(done, #one.parts)
end

-- The quests still to be picked up for it, as a list of their own: each goes to its giver on the globe.
local function PickUp(id, name)
	ns.HereShow({ title = 'Quests For ' .. name, flat = true, Lines = function()
		local out = {}
		for _, one in ipairs(ns.QuestsInto(id) or {}) do
			local p = Marks.Where(one.spot[1], one.spot[2], one.spot[3])
			local title = Get('Quest', one.id, 'name') or 'Quest'
			out[#out + 1] = { icon = 'bang', tint = not one.now and { 0.7, 0.66, 0.58 } or nil, text = one.now and title or title .. GREY:format(', later'), p = p, now = one.now, name = title,
				tip = one.spot.name and { 'From ' .. one.spot.name } or nil, does = 'show who gives it on the globe', click = p and function()
					ns.FlatClose()
					ns.GoToPlace({ name = title, kind = 'Quest To Pick Up', p = p }, true)
				end or nil }
		end
		table.sort(out, function(a, b)
			if a.now ~= b.now then return a.now end
			return a.name < b.name
		end)
		return out
	end }, true)
end

-- One of your quests as a line of What Is Here.
function ns.QuestLine(one, far, tip)
	return { icon = one.done and 'ask' or 'badge', text = one.done and one.name .. GREY:format(', to hand in') or one.name, far = far, tip = tip,
		does = 'open it in the quest log', click = function() ns.QuestDetails(one.id) end }
end

-- What Is Here for a dungeon: its lines (Here.lua lays them).
function ns.DungeonLines(id)
	local out = {}
	local name = ns.InsideMapOf(id).name
	local quests = ns.QuestsIn(id)
	for i = 1, math.min(#quests, MOST) do
		local one = quests[i]
		local tip = {}
		for _, part in ipairs(one.parts) do if type(part.text) == 'string' and part.text ~= '' then tip[#tip + 1] = ns.LineSays(part) end end
		if not one.done then for _, words in ipairs(Who(one.id, id)) do tip[#tip + 1] = words end end
		out[#out + 1] = ns.QuestLine(one, HowFar(one), tip)
	end
	if #quests > MOST then out[#out + 1] = { inset = true, text = GREY:format(('and %d more'):format(#quests - MOST)) } end
	local door = not ns.InDungeon(id) and ns.DungeonDoor(id)
	if door then
		table.insert(out, 1, { icon = 'place', text = 'Its Door', far = (ns.AwayFrom(door.p)), does = 'show it on the globe, and the way there', click = function() ns.ToDungeonDoor(id) end })
	end
	local to = ns.Walking and ns.Walking()
	if to and to.map == id then
		table.insert(out, 1, { icon = 'next', text = 'To ' .. to.name, far = ns.WalkSays(), does = 'show the way there no longer', click = ns.WalkStop })
	end
	local left, now = ns.QuestsInto(id)
	if left and #left > 0 then
		out[#out + 1] = { icon = 'bang', text = ns.Count(now, '1 quest to pick up', '%d quests to pick up') .. (#left > now and GREY:format((', %d later'):format(#left - now)) or ''),
			does = 'list them', click = function() PickUp(id, name) end }
	end
	if #quests == 0 and not (left and #left > 0) then out[#out + 1] = { text = GREY:format('None of your quests is in here.') } end
	if ns.InDungeon(id) then ns.GroupLines(function(line) out[#out + 1] = line end) end
	ns.BossLines(id, function(line) out[#out + 1] = line end)
	for i, one in ipairs(ns.DungeonMarks(id)) do
		if i > MOST then break end
		if i == 1 then out[#out + 1] = { head = true, text = 'On This Map' } end
		out[#out + 1] = { icon = one.icon, text = one.name, does = 'show it on the map', click = function() ns.InsideGo(one.north, one.west, 200) end }
	end
	return out
end
