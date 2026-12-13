-- Routes (Thread): following a zone's quests.
--
-- Start Route on a zone (ZoneWindow.lua, or /thread zone start) makes a plan of its quests
-- (ZoneList.lua says which, ZonePlan.lua in what order) and offers it as one more guide reader,
-- 'zone', chosen as the focus. So the trail, the step text and Tracker (Thread) follow it as they
-- follow any guide. My Route is not touched.
--
-- The plan is made again when you accept, finish, hand in or abandon a quest and when you gain a
-- level, never because you walked. The step you are going to stays first unless another is now
-- clearly nearer. A quest you abandon or skip is left out until you start the route again.
--
--     ns.ZoneRoute.Start(map), Stop(), State() -> { map, name, steps, out, quests }
--     ns.ZoneRoute.Picked(entry)    whether a quest of the list is to be in the route
--     ns.ZoneRoute.Pick(entry)      leave it out, or put it back (a group or dungeon quest: put it in)
--
-- Kept for each character: PatchwerkForeverDB.characters[<GUID>].zone = { map = the zone of the
-- route under way, pick = { [quest] = true or false }, out = { [quest] = abandoned or skipped } }.
local ADDON, ns = ...
if not ns.linked then return end

local Z, Plan = ns.ZoneList, ns.ZonePlan

local SOURCE = 'zone'
local TOGETHER = 30           -- yards within which hand-ins and pickups are one stop
local CLEARLY, SHARE = 40, 0.25  -- yards, or that share, another stop must be nearer to go there instead
local LOG_SIZE = 20           -- quests the log holds, where the game does not say
local ROUTED = { carried = true, now = true, later = true }

local R = {}
ns.ZoneRoute = R

local plan                    -- nil, or { map, name, steps, out, quests }
local turned, removed = {}, {}
local waiting, signature = false, nil

local function QuestDB()
	local db = ns.Base.QuestDB
	if db and db:Ready() and db.MapOfArea and db.Objectives then return db end
	return nil
end

local function Saved()
	local base = ns.Base
	local mine = base.Character and base:Character()
	if not mine then return nil end
	mine.zone = type(mine.zone) == 'table' and mine.zone or {}
	mine.zone.pick = mine.zone.pick or {}
	mine.zone.out = mine.zone.out or {}
	return mine.zone
end

---------------------------------------------------------------------------
-- Which quests
---------------------------------------------------------------------------
function R.Picked(entry)
	local saved = Saved()
	local said = saved and saved.pick[entry.id]
	if said ~= nil then return said end
	return ROUTED[entry.group] == true
end

function R.Pick(entry)
	local saved = Saved()
	if not saved or not (ROUTED[entry.group] or entry.group == 'hard') then return false end
	local want = not R.Picked(entry)
	-- (as it would be anyway: nothing to keep)
	if want == (ROUTED[entry.group] == true) then saved.pick[entry.id] = nil else saved.pick[entry.id] = want end
	if want then saved.out[entry.id] = nil end
	if plan and plan.map then R.Replan() end
	return true
end

local function Log(name, id)
	local fn = C_QuestLog and C_QuestLog[name]
	if type(fn) ~= 'function' then return nil end
	local ok, value = pcall(fn, id)
	if ok then return value end
	return nil
end

local function Spots(db, id, mode, obj)
	local spots = db.Spots(id, mode, obj) or {}
	if #spots > 0 then return Plan.Clusters(spots) end
	return {}
end

-- The game's own mark for a quest in your log, as spots.
local function Marked(id)
	local map, x, y = ns.Base.Guides.GameQuestPlace(id)
	return map and { { map, x, y } } or {}
end

local function Carried(db, entry)
	local quest = { id = entry.id, objectives = {} }
	local done = Log('IsComplete', entry.id)
	if not done then
		local list = Log('GetQuestObjectives', entry.id) or {}
		for i, o in ipairs(list) do
			if not o.finished then
				local spots = Spots(db, entry.id, 'objective', i)
				if #spots == 0 then spots = Marked(entry.id) end
				quest.objectives[#quest.objectives + 1] = { spots = spots, obj = i, words = o.text }
			end
		end
		if #list == 0 then
			local spots = Spots(db, entry.id, 'objective')
			if #spots == 0 then spots = Marked(entry.id) end
			if #spots > 0 then quest.objectives[1] = { spots = spots } end
		end
	end
	quest.turnin = Spots(db, entry.id, 'turnin')
	if #quest.turnin == 0 and done then quest.turnin = Marked(entry.id) end
	return quest
end

local function Fresh(db, entry)
	local quest = { id = entry.id, objectives = {}, before = {} }
	quest.accept = Spots(db, entry.id, 'giver')
	-- (what the giver hands you is not something to go and find)
	local given = db.Get('Quest', entry.id, 'sourceItemId')
	for _, o in ipairs(db.Objectives(entry.id)) do
		if not (o.slot == 3 and o.id == given) then
			quest.objectives[#quest.objectives + 1] = { spots = Plan.Clusters(o.spots), words = o.name }
		end
	end
	quest.turnin = Spots(db, entry.id, 'turnin')
	return quest
end

-- The quests of a zone's list that go into the plan, as the planner takes them.
local function Quests(db, list)
	local saved = Saved()
	local chosen, wanted = {}, {}
	for id, entry in pairs(list.entries) do
		if not entry.twin and (ROUTED[entry.group] or entry.group == 'hard') and R.Picked(entry)
			and not saved.out[id] and not turned[id] then
			wanted[#wanted + 1] = entry
			chosen[id] = true
		end
	end
	table.sort(wanted, function(a, b) return a.id < b.id end)
	local function Stands(id)
		local entry = list.entries[id]
		return entry and entry.twin or id
	end
	local quests = {}
	for _, entry in ipairs(wanted) do
		local quest
		if entry.group == 'carried' then
			quest = Carried(db, entry)
		else
			quest = Fresh(db, entry)
			if entry.waits then
				local parent = db.Get('Quest', entry.id, 'parentQuest')
				for _, q in ipairs(entry.waits) do
					local before = Stands(q)
					if not db.Done(q) then
						if parent == q then
							quest.during = before
						elseif not entry.any or (chosen[before] and #quest.before == 0) then
							quest.before[#quest.before + 1] = before
						end
					end
				end
				-- (any one of several would do, and none of them is in the route)
				if entry.any and #quest.before == 0 and entry.group ~= 'now' then quest.before[1] = Stands(entry.waits[1]) end
			end
		end
		quests[#quests + 1] = quest
	end
	return quests
end

---------------------------------------------------------------------------
-- Making the plan
---------------------------------------------------------------------------
local function Room()
	local most = Log('GetMaxNumQuestsCanAccept') or LOG_SIZE
	local fn = C_QuestLog and C_QuestLog.GetNumQuestLogEntries
	local held = 0
	if type(fn) == 'function' then
		local ok, _, quests = pcall(fn)
		held = ok and tonumber(quests) or 0
	end
	return math.max(0, most - held)
end

local function Key(step)
	return ('%d:%s:%s'):format(step.quest, step.kind, tostring(step.obj))
end

local function Yards(step, px, py, here)
	if step.map ~= here then return math.huge end
	return math.sqrt((step.x - px) ^ 2 + (step.y - py) ^ 2)
end

-- The step gone to stays first, unless the new first is clearly nearer.
local function KeepHead(steps, head, px, py, here, room)
	if not (head and steps[1]) then return end
	for i, step in ipairs(steps) do
		if Key(step) == Key(head) then
			if next(step.need) or (step.load > room) then return end
			for _, spot in ipairs(step.spots) do
				if spot[1] == head.map and math.abs(spot[2] - head.x) < 1 and math.abs(spot[3] - head.y) < 1 then
					step.map, step.x, step.y = head.map, head.x, head.y
				end
			end
			if i == 1 then return end
			local old, new = Yards(step, px, py, here), Yards(steps[1], px, py, here)
			if new < old - math.max(CLEARLY, old * SHARE) then return end
			table.remove(steps, i)
			table.insert(steps, 1, step)
			return
		end
	end
end

-- A new plan of the zone; nil when it cannot be made just now (no position, no QuestieDB).
local function Make(map, head)
	local db = QuestDB()
	if not (db and Saved()) then return nil end
	local px, py, here = ns.Base.Guides.Here()
	if not px then return nil end
	local list = Z.Build(map, ns.ZoneOptions and ns.ZoneOptions() or nil)
	if not list then return nil end
	local quests = Quests(db, list)
	local room = Room()
	local steps, out = Plan.Order(quests, { here, px, py }, room)
	KeepHead(steps, head, px, py, here, room)
	local names, left, count = {}, 0, 0
	for _, quest in ipairs(quests) do
		names[quest.id] = list.entries[quest.id].name
		if out[quest.id] then left = left + 1 else count = count + 1 end
	end
	for _, step in ipairs(steps) do step.name = names[step.quest] end
	return { map = map, name = list.name, steps = steps, out = left, quests = count, room = room }
end

function R.Replan()
	local saved = Saved()
	local map = plan and plan.map or saved and saved.map
	if not map then return end
	local made = Make(map, plan and plan.steps[1])
	if made then plan = made end
end

function R.State() return plan end

local function Focus(id)
	local focus = ns.Base.Focus
	if focus and focus.Set then focus:Set(id) end
end

function R.Start(map)
	if not QuestDB() then
		ns.Print('A zone route needs QuestieDB and an up to date Patchwerk Forever.')
		return false
	end
	local saved = Saved()
	if not saved then return false end
	saved.out = {}
	turned, removed = {}, {}
	local made = Make(map)
	if not made then
		ns.Print('Your position is not available here.')
		return false
	end
	if #made.steps == 0 then
		ns.Print(('Nothing to route in %s at your level.'):format(made.name))
		return false
	end
	plan, saved.map = made, map
	signature = nil
	local said = ('Zone route started: %s, %d quests in %d steps.'):format(made.name, made.quests, #made.steps)
	if made.out > 0 then said = said .. (' %d left out (no known place, or no room in your quest log).'):format(made.out) end
	ns.Print(said)
	if made.room == 0 then ns.Print('Your quest log is full: no new quests can be routed until you have room.') end
	-- (a quest giver run comes before any focus, so it would hold the arrow on givers)
	if ns.GiversActive and ns.GiversActive() and ns.GiversStop() then ns.Print('Quest giver run stopped.') end
	Focus(SOURCE)
	return true
end

function R.Stop(quiet)
	local saved = Saved()
	local had = plan ~= nil or (saved and saved.map) ~= nil
	plan = nil
	if saved then saved.map = nil end
	if ns.Base.Focus and ns.Base.Focus.Get and ns.Base.Focus:Get() == SOURCE then Focus('auto') end
	if not quiet then ns.Print(had and 'Zone route stopped.' or 'No zone route is under way.') end
	return had
end

---------------------------------------------------------------------------
-- As a guide reader
---------------------------------------------------------------------------
local WORDS = { accept = 'Accept: ', turnin = 'Turn in: ', complete = '' }

local function Words(step)
	local text = WORDS[step.kind] .. step.name
	if step.kind == 'complete' and step.words and step.words ~= '' then text = text .. ': ' .. step.words end
	return { text = text, done = false, kind = step.kind, quest = step.quest, obj = step.obj }
end

-- The plan as stops: pickups and hand-ins at one place together.
local function Stops(most)
	local stops, i = {}, 1
	while i <= #plan.steps and #stops < most do
		local first = plan.steps[i]
		local stop = { first = first, steps = { first }, lines = { Words(first) } }
		i = i + 1
		while first.kind ~= 'complete' and plan.steps[i] do
			local step = plan.steps[i]
			if step.kind == 'complete' or step.map ~= first.map
				or (step.x - first.x) ^ 2 + (step.y - first.y) ^ 2 > TOGETHER ^ 2 then break end
			stop.steps[#stop.steps + 1] = step
			stop.lines[#stop.lines + 1] = Words(step)
			i = i + 1
		end
		stops[#stops + 1] = stop
	end
	return stops
end

local function Step(stop, index)
	local first = stop.first
	return { index = index, kind = first.kind, lines = stop.lines, map = first.map, x = first.x, y = first.y, quest = first.quest }
end

local function Read(count)
	if not (plan and plan.steps[1]) then return nil end
	local stops = Stops((count or 0) + 1)
	local now = stops[1]
	local info = Step(now, 1)
	info.guide = plan.name
	info.total = #plan.steps
	info.key = ('zone:%s:%d:%d'):format(Key(now.first), math.floor(now.first.x + 0.5), math.floor(now.first.y + 0.5))
	info.ahead, info.after, info.items = {}, {}, {}
	for i = 2, #stops do
		local step = Step(stops[i], i)
		info.after[#info.after + 1] = step
		info.ahead[#info.ahead + 1] = step
	end
	return info
end

-- Skipping the stop you are on leaves its quests out of the route.
local function Go(index)
	local saved = Saved()
	if index ~= 2 or not (plan and plan.steps[1] and saved) then return false end
	for _, step in ipairs(Stops(1)[1].steps) do saved.out[step.quest] = true end
	plan.steps = {}
	R.Replan()
	return true
end

ns.Base.Guides:Register(SOURCE, {
	name = 'Zone Route',
	Read = Read,
	Go = Go,
	Side = function() return true end,
	Running = function() return plan ~= nil end,
})

---------------------------------------------------------------------------
-- Keeping it up to date
---------------------------------------------------------------------------
-- What the plan rests on in your log: each of its quests, held or not, and what is finished.
local function Signature()
	if not plan then return nil end
	local parts, seen = {}, {}
	for _, step in ipairs(plan.steps) do
		local id = step.quest
		if not seen[id] then
			seen[id] = true
			local held = Log('GetLogIndexForQuestID', id)
			parts[#parts + 1] = ('%d%s%s'):format(id, (held and held ~= 0) and 'h' or '-', Log('IsComplete', id) and 'c' or '')
			for _, o in ipairs(Log('GetQuestObjectives', id) or {}) do parts[#parts + 1] = o.finished and '1' or '0' end
		end
	end
	return table.concat(parts, ',')
end

local function Again()
	waiting = false
	if not plan then return end
	local saved, db = Saved(), QuestDB()
	if not (saved and db) then return end
	-- a quest gone from the log that was not handed in was abandoned
	for id in pairs(removed) do
		if not turned[id] and not db.Done(id) then saved.out[id] = true end
	end
	removed = {}
	R.Replan()
	signature = Signature()
	if plan and not plan.steps[1] then
		ns.Print(('Zone route done: nothing left to do in %s at your level.'):format(plan.name))
		R.Stop(true)
	end
end

-- A moment later, once for any number of events (the game's flags follow them).
local function Soon()
	if waiting or not plan then return end
	waiting = true
	C_Timer.After(1, function() ns.Try('the zone route', Again) end)
end

ns.On('QUEST_ACCEPTED', Soon)
ns.On('PLAYER_LEVEL_UP', Soon)
ns.On('QUEST_TURNED_IN', function(id)
	if id then turned[id] = true end
	Soon()
end)
ns.On('QUEST_REMOVED', function(id)
	if id and plan then removed[id] = true end
	Soon()
end)
ns.On('QUEST_LOG_UPDATE', function()
	if not plan or waiting then return end
	local now = Signature()
	if signature == nil then signature = now
	elseif now ~= signature then Soon() end
end)

-- A route under way is taken up again after a reload, once the quest log is there.
ns.On('PLAYER_LOGIN', function()
	C_Timer.After(5, function()
		local saved = Saved()
		if saved and saved.map and not plan then ns.Try('the zone route', R.Replan) end
	end)
end)
