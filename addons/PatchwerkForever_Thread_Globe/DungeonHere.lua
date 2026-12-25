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
local function DungeonOfNpc(npc)
	for area in pairs(Get('Npc', npc, 'spawns') or {}) do
		local id = ns.DungeonOfArea and ns.DungeonOfArea(area)
		if id then return id end
	end
	return nil
end
local function Has(list, id)
	for _, npc in ipairs(type(list) == 'table' and list or {}) do if DungeonOfNpc(npc) == id then return true end end
	return false
end

-- Whether a quest is done in this dungeon (header: the game's words over it in the log): kept for the session.
local is = {}
local function For(quest, header, id)
	local key = quest * 10000 + id
	if is[key] ~= nil then return is[key] end
	local at = ns.InsideNamed(header) or ns.DungeonOfArea and ns.DungeonOfArea(Get('Quest', quest, 'zoneOrSort'))
	local yes = at == id
	if not at and QuestDB and QuestDB:Ready() then
		local parts = Get('Quest', quest, 'objectives') or {}
		for _, one in ipairs(type(parts[1]) == 'table' and parts[1] or {}) do yes = yes or DungeonOfNpc(one[1]) == id end
		for _, one in ipairs(type(parts[3]) == 'table' and parts[3] or {}) do yes = yes or Has(Get('Item', one[1], 'npcDrops'), id) end
	end
	is[key] = yes
	return yes
end

-- Your quests for a dungeon: { { id, name, done, parts = the game's objectives }, ... }, those to hand in first.
function ns.QuestsIn(id)
	local out, header = {}, nil
	for i = 1, Ask(log.GetNumQuestLogEntries) or 0 do
		local info = Ask(log.GetInfo, i)
		if type(info) == 'table' then
			if info.isHeader then
				header = info.title
			elseif not info.isHidden and type(info.questID) == 'number' and For(info.questID, header, id) then
				local quest = info.questID
				out[#out + 1] = { id = quest, n = i, name = info.title or 'Quest', done = (Ask(log.IsComplete, quest) or Ask(log.ReadyForTurnIn, quest)) and true or false,
					parts = Ask(log.GetQuestObjectives, quest) or {} }
			end
		end
	end
	table.sort(out, function(a, b)
		if a.done ~= b.done then return a.done end
		return a.n < b.n
	end)
	return out
end

-- Who has what a quest still asks for, in words: 'Red Silk Bandana: Defias Miner, Defias Overseer'.
local function Who(quest, id)
	local out = {}
	for _, one in ipairs(QuestDB and QuestDB.Objectives and QuestDB.Objectives(quest) or {}) do
		if one.slot == 3 and one.name then
			local names = {}
			for _, npc in ipairs(Get('Item', one.id, 'npcDrops') or {}) do
				if #names < WHO and DungeonOfNpc(npc) == id then names[#names + 1] = Get('Npc', npc, 'name') end
			end
			if #names > 0 then out[#out + 1] = ('%s: from %s'):format(one.name, table.concat(names, ', ')) end
		end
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
		out[#out + 1] = { icon = one.done and 'ask' or 'badge', text = one.done and one.name .. GREY:format(', to hand in') or one.name, far = HowFar(one), tip = tip,
			does = 'open it in the quest log', click = function() ns.QuestDetails(one.id) end }
	end
	if #quests > MOST then out[#out + 1] = { inset = true, text = GREY:format(('and %d more'):format(#quests - MOST)) } end
	local left = ns.QuestsInto and ns.QuestsInto(id)
	if left and #left > 0 then
		local now = 0
		for _, one in ipairs(left) do if one.now then now = now + 1 end end
		out[#out + 1] = { icon = 'bang', text = ns.Count(now, '1 quest to pick up', '%d quests to pick up') .. (#left > now and GREY:format((', %d later'):format(#left - now)) or ''),
			does = 'list them', click = function() PickUp(id, name) end }
	end
	if #out == 0 then out[1] = { text = GREY:format('None of your quests is in here.') } end
	ns.BossLines(id, function(line) out[#out + 1] = line end)
	local head = false
	for i, one in ipairs(ns.DungeonMarks(id)) do
		if i > MOST then break end
		if not head then
			out[#out + 1] = { head = true, text = 'On This Map' }
			head = true
		end
		out[#out + 1] = { icon = one.icon, text = one.name, does = 'show it on the map', click = function() ns.InsideGo(one.north, one.west, 200) end }
	end
	return out
end
