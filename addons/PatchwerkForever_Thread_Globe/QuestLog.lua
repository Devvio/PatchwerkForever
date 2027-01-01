-- Globe (Thread): the quest log, a journal that opens over the globe.
--
-- The Quest Log button, the post's letter, the Show menu, /globe quests and its key open it (Show Quest
-- Log); so does a click on a quest's area on the globe (QuestAreas.lua), at that quest. A leather book
-- comes up over the picture, closed, and its cover swings open; the globe behind is dimmed and takes no
-- pointing while it is open. Its close knob, a click beside it, a right-click on its pages, Step Out or
-- the key again close it, the cover swinging shut; the globe's window closing closes it too.
--
--   the left page      your quests by what there is to do: ready to hand in, near you, further away, the nearest
--                      first, each with how far it is; or under the zones' headings, as the game's quest log has
--                      them, or by level (By Zone, By Level, beside the title; it stays as you leave it). Each has its
--                      level, its objectives, Complete or Failed. A click selects one for the right page
--                      (the page turns) and picks its mark out on the globe; a right-click is a menu (Show
--                      On Globe, Route To Quest, Quest Details, Track Quest, Share Quest, Add To My
--                      Route); a click on a heading folds it. Under them, the stops of Dungeon Journal
--                      (Stitch)'s list while it runs: a click closes the book and turns the globe there.
--   the right page     the quest selected, as the game's quest log shows it: title, level, kind, the
--                      players it suggests, Complete or Failed, the time left. Under them what to do now (what is
--                      left of it, or who takes it) and how far that is; and the quests worth doing with it. Then two things the game's
--                      has not: an overview of where it is done (the zone's own map, inked, with the
--                      quest's areas shaded on it, the spots of what it asks for, where you stand and where
--                      it is turned in: QuestieDB's, through QuestAreas.lua), and a portrait of what it asks
--                      you to slay, or of what drops what it asks for (the creature's own model, turning,
--                      in a gold ring), with its level and where it is turned in. Then Quest Objectives,
--                      Description and Rewards (pointed at, a reward says what it is; Shift-click links
--                      it). At its foot the game's own buttons, Abandon (asked first, on the page), Track
--                      and Share, and the globe's: Route To Quest, Add To My Route, Show On Globe (the book
--                      closes and the globe turns there; a click on the overview does the same).
--
-- Most of the game's details are read from the quest selected in its own quest log: the quest is selected
-- for the reading only, and what was selected before is selected again. Nothing of the game's own quest log
-- is opened or moved. With Reduce Motion the book is simply there, and its pages do not turn.
local ADDON, ns = ...
if not ns.Book then return end
local G, Marks = ns.G, ns.Marks
local Guides, Choice, MyRoute = ns.Base.Guides, ns.Base.Choice, ns.Base.MyRoute
local min, max, floor, pi = math.min, math.max, math.floor, math.pi
local B = ns.Book
local log = rawget(_G, 'C_QuestLog') or {}
local Apply, Ask, Coloured, Font, Ink, LevelInk, Light, Open, Room = B.Apply, B.Ask, B.Coloured, B.Font, B.Ink, B.LevelInk, B.Light, B.Open, B.Room
local Showing, Shown, Still, ART, PLAIN, INK, INK_SOFT, INK_FADED, INK_RED = B.Showing, B.Shown, B.Still, B.ART, B.PLAIN, B.INK, B.INK_SOFT, B.INK_FADED, B.INK_RED
local INK_GREEN, RUBRIC = B.INK_GREEN, B.RUBRIC

local PULL = 420                      -- points a second the page is scrolled with a stick or key held
local ROW, LINE = 22, 16              -- a quest's or stop's row, and an objective's line
local HEAD, GAP = 28, 8               -- a zone's heading, and the room left above it after the zone before
local LEVEL_W = 30                    -- the room for a quest's level, before its name
local INDENT = 10                     -- a quest under its heading; its objectives further in
local JOURNAL = 'fdj'                 -- Dungeon Journal (Stitch)'s reader, in the base's Guides
local AHEAD = 30                      -- how many of the journal's stops are read after the first
local FEW = 2                         -- room for no more quests than this: the log is nearly full
local NEAR = 800                      -- yards: a quest near you
local TURN_TO = G.VIEW * 2.4          -- a quest shown from further out than this is zoomed in on, to here

---------------------------------------------------------------------------
-- What the list says
---------------------------------------------------------------------------
local function Done(id) return (Ask(log.IsComplete, id) or Ask(log.ReadyForTurnIn, id)) and true or false end

local function Level(info)
	local level = tonumber(info.difficultyLevel) or tonumber(info.level)
	if level and level > 0 then return level end
	return nil
end

local function Objectives(id)
	local out = {}
	for n, o in ipairs(Ask(log.GetQuestObjectives, id) or {}) do
		if type(o) == 'table' and type(o.text) == 'string' and o.text ~= '' then
			out[#out + 1] = { n = n, text = o.text, done = o.finished and true or false }
		end
	end
	return out
end

-- Who takes a quest, where QuestieDB knows: the nearest of them, { map, x, y, name = }.
local function Taker(id)
	local db = ns.Base.QuestDB
	if not (type(db) == 'table' and db.Nearest and Ask(db.Ready, db)) then return nil end
	local ok, _, _, _, spot = pcall(db.Nearest, (Ask(db.Spots, id, 'turnin')))
	return ok and type(spot) == 'table' and spot.name and spot or nil
end
-- Whose zone a spot is in, where it is not the one you are in.
local function Elsewhere(spot)
	local map, x, y = ns.UnitGround('player')
	local function Of(...)
		local p = Marks.Where(...)
		if p then return select(2, G.ZoneAt(p)) end
	end
	local there, here = spot[1] and Of(spot[1], spot[2], spot[3]), map and Of(map, x, y)
	return there and there ~= here and G.ZoneName(there) or nil
end

-- The first line of a journal stop, without its colors.
local function StopWords(step)
	for _, line in ipairs(type(step.lines) == 'table' and step.lines or {}) do
		if type(line) == 'table' and type(line.text) == 'string' and line.text ~= '' then
			return (line.text:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', ''))
		end
	end
	return 'Dungeon Journal stop'
end

-- The three orders of the list: by what there is to do (the way it comes), under the zones' headings, as the game's own
-- quest log has it, or by level, the lowest first. Kept for all your characters.
local ORDERS = {
	{ key = 'what', name = 'By What To Do', says = 'Ready to hand in first, then near you, then further away.', does = 'sort them by what to do, the nearest first' },
	{ key = 'zone', name = 'By Zone', says = "Under the zones' headings, as the game's quest log has them.", does = 'sort them by zone' },
	{ key = 'level', name = 'By Level', says = 'The lowest first: they are the first to be worth little.', does = 'sort them by level' },
}
local function Order()
	local kept = ns.Kept()
	for i, one in ipairs(ORDERS) do if one.key == kept.questsBy then return one, ORDERS[i % #ORDERS + 1] end end
	if kept.questsByZone then return ORDERS[2], ORDERS[3] end              -- (as it was kept until 1.18.0)
	return ORDERS[1], ORDERS[2]
end
local function ByZone() return Order().key == 'zone' end
local WHAT = { 'Ready To Hand In', 'Near You', 'Further Away', 'On Another Continent', 'No Place On The Map', 'Failed' }
local HOW = { 'Far Below You', 'Easy', 'Right For You', 'Hard', 'Too Hard' }
local function How(level)
	local hard = level and ns.HowHard(level)
	for i, name in ipairs(HOW) do if hard and name:lower() == hard then return i end end
	return 3
end

-- How far each objective of a quest is, as it is kept: '4,0,1'.
local function Far(lines)
	local out = {}
	for i, line in ipairs(lines) do out[i] = line.text:match('(%d+)%s*/%s*%d+') or line.done and '1' or '0' end
	return table.concat(out, ',')
end

-- What kind of quest it is, where it is not one to do alone at any time, in small words: the game's own numbers for
-- them, else the game's own word.
local TAGS = { [1] = 'group', [21] = 'class', [41] = 'against players', [62] = 'raid', [81] = 'dungeon', [85] = 'dungeon', [88] = 'raid', [89] = 'raid' }
local function Kinds(id, info)
	local out = {}
	local tag = Ask(log.GetQuestTagInfo, id)
	local name = type(tag) == 'table' and (TAGS[tag.tagID] or ns.TextOf(tag.tagName)) or nil
	local group = ns.NumberOf(info.suggestedGroup) or ns.NumberOf(Ask(log.GetSuggestedGroupSize, id)) or 0
	if group > 1 and (not name or name == 'group') then name = 'group of ' .. group end
	if name and name ~= '' then out[1] = name end
	if info.frequency == 1 then out[#out + 1] = 'daily' elseif info.frequency == 2 then out[#out + 1] = 'weekly' end
	return out
end

-- Who of your group has a quest too: their names (a raid's are too many to be told).
local function With(id)
	local out = {}
	if not Ask(rawget(_G, 'IsInGroup')) or Ask(rawget(_G, 'IsInRaid')) then return out end
	for i = 1, 4 do
		local unit = 'party' .. i
		if Ask(rawget(_G, 'UnitExists'), unit) and ns.Ask(log.IsUnitOnQuest, unit, id) == true then
			out[#out + 1] = ns.TextOf(ns.Ask(UnitName, unit))
		end
	end
	return out
end
local function Named(names)
	return #names > 1 and table.concat(names, ', ', 1, #names - 1) .. ' and ' .. names[#names] or names[1]
end

-- The quests that would be missed least, where the log is nearly full: the failed, then those far below you, then the
-- lowest that is not for more than one; none that is done. Two at most.
local function Least()
	local all = {}
	for _, one in ipairs(B.quests) do
		if not one.done then all[#all + 1] = one end
	end
	local function Worth(one) return one.failed and -2 or one.level and ns.HowHard(one.level) == 'far below you' and -1 or #one.kinds end
	table.sort(all, function(a, b)
		if Worth(a) ~= Worth(b) then return Worth(a) < Worth(b) end
		if a.level ~= b.level then return (a.level or 99) < (b.level or 99) end
		return a.id < b.id
	end)
	return { all[1], all[2] }
end
-- How many more quests your log takes, where the game says.
local function Free()
	local most = tonumber(Ask(log.GetMaxNumQuestsCanAccept)) or 0
	return most > 0 and max(0, most - #B.quests) or nil, most
end

-- Your quests in the game's order: { id, zone (its heading), text, level, done, failed, lines, and where it is
-- to be gone on with, where the game says: map, x, y, yards, away (in words) }.
local function Mine()
	local out, zone = {}, nil
	for i = 1, Ask(log.GetNumQuestLogEntries) or 0 do
		local info = Ask(log.GetInfo, i)
		if type(info) == 'table' and info.isHeader then
			zone = type(info.title) == 'string' and info.title or 'Other'
		elseif type(info) == 'table' and not info.isHidden and type(info.questID) == 'number' then
			local id = info.questID
			local one = { kind = 'quest', id = id, key = id, zone = zone, level = Level(info), done = Done(id),
				text = type(info.title) == 'string' and info.title or Ask(log.GetTitleForQuestID, id) or ('Quest ' .. tostring(id)),
				failed = Ask(log.IsFailed, id) and true or false, lines = Objectives(id), kinds = Kinds(id, info), with = With(id) }
			if Guides and Guides.QuestPlace then one.map, one.x, one.y = Guides.QuestPlace(id) end
			if one.map then one.away, one.yards, one.near = ns.Away(one.map, one.x, one.y) end
			out[#out + 1] = one
		end
	end
	return out
end

-- Which of the headings of WHAT a quest is under.
local function What(one)
	if one.failed then return 6 end
	if one.done then return 1 end
	if not one.map then return 5 end
	if not one.yards then return 4 end
	return one.yards <= NEAR and 2 or 3
end

local function Read()
	local out = {}
	B.quests = Mine()
	local listed, byZone, byLevel = {}, ByZone(), Order().key == 'level'
	for i, one in ipairs(B.quests) do
		listed[i] = one
		one.at = i
		if not byZone then
			one.group = byLevel and How(one.level) or What(one)
			one.zone = (byLevel and HOW or WHAT)[one.group]
		end
	end
	if not byZone then
		table.sort(listed, function(a, b)
			if a.group ~= b.group then return a.group < b.group end
			if byLevel and a.level ~= b.level then return (a.level or 0) < (b.level or 0) end
			if a.yards ~= b.yards then return (a.yards or math.huge) < (b.yards or math.huge) end
			return a.at < b.at
		end)
	end
	if #B.quests == 0 then
		out[1] = { kind = 'note', key = 'note', text = 'Your log is empty.' .. (ns.LoreKnown and ns.LoreKnown() and ' To Pick Up, at the head of this book, names the quests near you; on the globe they are marked with a gold !' or '') }
	end
	-- (nearly full: that comes first)
	local free = Free()
	if free and free <= FEW then
		local least = Least()
		local names = {}
		for i, one in ipairs(least) do names[i] = one.text end
		out[1] = { kind = 'note', key = 'note', id = least[1] and least[1].id, text = (free == 0 and 'No room for another quest.' or ns.Count(free, 'Room for one more quest.', 'Room for %d more quests.'))
			.. (names[1] and ' Worth least to you: ' .. Named(names) .. '.' or '') }
	end
	local heading
	B.order = {}
	-- (what there is now is what you have seen as you open the book again; what is new since the last time says so)
	local seen = {}
	if Open() then B.Kept().seen = seen end
	for i, one in ipairs(listed) do
		B.order[i] = one.id
		seen[one.id] = Far(one.lines)
		local was = B.was and B.was[one.id]
		one.new = B.was ~= nil and not was
		local before = {}
		for have in (was or ''):gmatch('%d+') do before[#before + 1] = tonumber(have) end
		if one.zone and not (heading and heading.text == one.zone) then
			heading = { kind = 'heading', text = one.zone, key = 'h:' .. one.zone, count = 0 }
			out[#out + 1] = heading
		end
		if heading then heading.count = heading.count + 1 end
		if not (heading and B.folded[heading.key]) then
			out[#out + 1] = one
			-- (ready, who takes it: what it asked for is behind you)
			local to = one.done and not one.failed and Taker(one.id)
			if to then
				local zone = Elsewhere(to)
				out[#out + 1] = { kind = 'line', id = one.id, key = one.id, text = 'Hand in to ' .. to.name .. (zone and ', ' .. zone or ''), plain = true }
			end
			for n, line in ipairs(to and {} or one.lines) do
				local more = before[n] and (tonumber(line.text:match('(%d+)%s*/%s*%d+')) or line.done and 1 or 0) - before[n] or 0
				out[#out + 1] = { kind = 'line', id = one.id, key = one.id, text = line.text, done = line.done or one.done, more = more > 0 and more or nil }
			end
		end
	end
	-- Dungeon Journal (Stitch)'s list, when its reader is there and has something to say
	local info = type(Guides) == 'table' and Guides.Read and Guides:Read(AHEAD, JOURNAL)
	if type(info) == 'table' and type(info.map) == 'number' then
		local name = type(info.guide) == 'string' and info.guide or type(info.reader) == 'string' and info.reader or 'Dungeon Journal'
		local steps = { info }
		for _, step in ipairs(type(info.ahead) == 'table' and info.ahead or {}) do steps[#steps + 1] = step end
		out[#out + 1] = { kind = 'heading', text = name, key = 'h:journal', journal = true, count = #steps }
		if not B.folded['h:journal'] then
			for n, step in ipairs(steps) do
				if type(step.map) == 'number' and type(step.x) == 'number' and type(step.y) == 'number' then
					local quest = tonumber(step.quest)
					out[#out + 1] = { kind = 'stop', text = StopWords(step), quest = quest, map = step.map, x = step.x, y = step.y,
						first = n == 1, key = ('s:%s:%d:%d'):format(tostring(quest or n), floor(step.x + 0.5), floor(step.y + 0.5)) }
				end
			end
		end
	end
	return out
end

---------------------------------------------------------------------------
-- What the buttons and clicks do
---------------------------------------------------------------------------

-- The globe turned to where a quest is done, all of its areas in the picture and its mark picked out (the book,
-- if open, closes first), with the way back to its page (Slip.lua).
local function ShowQuest(id)
	B.picked = id
	Marks.Changed('quests')
	local g = B.Region({ id = id })
	local p = g and Marks.Where(g.map, -(g.Y0 + g.Y1) / 2, -(g.X0 + g.X1) / 2)
	local view = Open() and ns.ViewNow() or nil
	if Open() then B.CloseBook() end
	if p then
		-- (as wide as its areas reach and a little more; no closer than a spot is shown)
		local reach = math.sqrt((g.X1 - g.X0) ^ 2 + (g.Y1 - g.Y0) ^ 2) / 2 * 1.3
		ns.UndoLook()
		G.GlideTo(p, min(TURN_TO, G.FitRadius(max(reach, 100) / G.RW)))
		if ns.QuestSlip then ns.QuestSlip(id, Ask(log.GetTitleForQuestID, id), p, view) end
	else
		ns.Say('The game shows no place on the map for this quest.')
	end
	B.Refresh()
end

local function ShowStop(row)
	B.picked = row.key
	Marks.Changed('quests')
	if Open() then B.CloseBook() end
	local p = row.map and Marks.Where(row.map, row.x, row.y)
	if p then
		ns.UndoLook()
		G.GlideTo(p, max(G.look.r, TURN_TO))
	end
	B.Refresh()
end

-- Whether a quest is in the game's tracker: nil when this client cannot say.
local function Watched(id)
	if type(log.GetQuestWatchType) == 'function' then return Ask(log.GetQuestWatchType, id) ~= nil end
	if type(log.IsQuestWatched) == 'function' then return Ask(log.IsQuestWatched, id) and true or false end
	return nil
end

local function Track(id)
	if Watched(id) then Ask(log.RemoveQuestWatch, id) else Ask(log.AddQuestWatch, id) end
	B.Refresh()
end
-- The quest's link put into the line of chat you write in; false where you write in none.
local function Link(id)
	local util = rawget(_G, 'ChatFrameUtil')
	local insert = type(util) == 'table' and util.InsertLink or rawget(_G, 'ChatEdit_InsertLink')
	local link = ns.TextOf(Ask(rawget(_G, 'GetQuestLink'), id))
	return link and Ask(insert, link) and true or false, link
end
-- That, or a new line of chat begun with it.
local function LinkInChat(id)
	local done, link = Link(id)
	local util = rawget(_G, 'ChatFrameUtil')
	if link and not done then Ask(type(util) == 'table' and util.OpenChat or rawget(_G, 'ChatFrame_OpenChat'), link) end
end

local function Share(id)
	local util = rawget(_G, 'QuestUtil')
	if type(util) == 'table' and type(util.ShareQuest) == 'function' and pcall(util.ShareQuest, id) then return end
	local index = Ask(log.GetLogIndexForQuestID, id)
	local push = rawget(_G, 'QuestLogPushQuest')
	if not (index and type(push) == 'function' and pcall(push, index)) then ns.Say('The quest could not be shared on this client.') end
end

local function AddStop(kind, id, name)
	local function Words() return ('"%s" is in My Route.'):format(name) end
	if ns.RouteAdd({ { kind = kind, id = id } }, Words) == 0 then ns.Say(('"%s" is already in My Route.'):format(name)) end
end

-- The My Route entry for a quest of your log or of the journal's list (kind 'quest' or the journal's
-- own), or nothing: My Route is not there, or the quest is in it already.
local function RouteEntry(root, kind, id, name)
	if not (type(MyRoute) == 'table' and MyRoute.Add and MyRoute.Has and id) then return end
	if kind ~= 'quest' and not (type(MyRoute.kinds) == 'table' and MyRoute.kinds[kind]) then return end
	if Ask(MyRoute.Has, MyRoute, kind, id) then return end
	root:CreateButton('Add To My Route', function()
		AddStop(kind, id, name)
		B.Refresh()
	end)
end

local function QuestMenu(row, owner)
	local id = row.id
	local name = Ask(log.GetTitleForQuestID, id) or row.text
	G.Menu(owner, function(root)
		root:CreateTitle(name)
		root:CreateButton('Quest Details', function() B.Select(id) end)
		root:CreateButton('Show On Globe', function() ShowQuest(id) end)
		if ns.QuestRoute then
			local on = ns.QuestChosen and ns.QuestChosen(id)
			root:CreateButton(on and 'Stop Routing To Quest' or 'Route To Quest', function()
				ns.QuestRoute(id)
				B.Refresh()
			end)
		end
		RouteEntry(root, 'quest', id, name)
		local watched = Watched(id)
		if watched ~= nil then
			root:CreateButton(watched and 'Untrack Quest' or 'Track Quest', function() Track(id) end)
		end
		if Ask(rawget(_G, 'IsInGroup')) and Ask(log.IsPushableQuest, id) then
			root:CreateButton('Share Quest', function() Share(id) end)
		end
		if Ask(rawget(_G, 'GetQuestLink'), id) then root:CreateButton('Link In Chat', function() LinkInChat(id) end) end
		-- (asked first, on its page)
		if Ask(log.CanAbandonQuest, id) ~= false then
			root:CreateButton('Abandon Quest', function()
				if B.Select(id) then
					B.asking = true
					B.Refresh()
				end
			end)
		end
	end)
end

local function FollowingList()
	return type(Choice) == 'table' and Choice.Is and Choice:Is('guide', JOURNAL) and true or false
end

local function StopMenu(row, owner)
	G.Menu(owner, function(root)
		root:CreateTitle(row.text)
		root:CreateButton('Show On Globe', function() ShowStop(row) end)
		if type(Choice) == 'table' and Choice.Set then
			if FollowingList() then
				root:CreateButton('Back To Your Main Route', function()
					Choice:Clear()
					B.Refresh()
				end)
			else
				root:CreateButton('Follow This List', function()
					Choice:Set('guide', JOURNAL)
					B.Refresh()
				end)
			end
		end
		if row.quest then RouteEntry(root, JOURNAL, row.quest, row.text) end
	end)
end

local function Click(self, mouse)
	local row = self.row
	if not row then return end
	if row.kind == 'heading' then
		B.folded[row.key] = not B.folded[row.key] or nil
		B.Refresh()
	elseif row.kind == 'stop' then
		if mouse == 'RightButton' then StopMenu(row, self) else ShowStop(row) end
	elseif row.id and mouse ~= 'RightButton' and Ask(rawget(_G, 'IsShiftKeyDown')) then
		-- (as in the game's own log: linked where you write in chat, else tracked or no longer)
		if not Link(row.id) then Track(row.id) end
	elseif row.id then
		if mouse == 'RightButton' then QuestMenu(B.list[self.quest] or row, self) else B.Select(row.id) end
	end
end

local Leave = ns.TipOff

local function Enter(self)
	local row = self.row
	if not row then return end
	if row.kind == 'note' then return end
	if row.kind == 'heading' then
		local n = row.count or 0
		return ns.Tip(self, 'ANCHOR_LEFT', { name = row.text, does = { B.folded[row.key] and 'unfold it' or 'fold it' },
			what = n .. (row.journal and ' stops' or n == 1 and ' quest' or ' quests') })
	end
	local quest = B.list[self.quest] or row
	local lines = {}
	for _, line in ipairs(quest.kind == 'quest' and quest.lines or {}) do
		lines[#lines + 1] = ns.LineSays(line)
	end
	if quest.kinds and quest.kinds[1] then table.insert(lines, 1, (quest.kinds[1]:gsub('^%l', string.upper)) .. (quest.kinds[2] and ', ' .. quest.kinds[2] or '')) end
	if quest.with and quest.with[1] then lines[#lines + 1] = Named(quest.with) .. (quest.with[2] and ' have' or ' has') .. ' it too' end
	local note = quest.kind == 'quest' and ns.NoteOf('quests', quest.id)
	if note then lines[#lines + 1] = 'Your note: ' .. note end
	if quest.kind == 'quest' and Watched(quest.id) then lines[#lines + 1] = 'In your quest tracker' end
	if quest.kind == 'quest' and ns.QuestPicked and ns.QuestPicked() == quest.id then lines[#lines + 1] = 'Your route leads to it' end
	if quest.kind == 'quest' and quest.done then lines[#lines + 1] = 'Ready to hand in' end
	ns.Tip(self, 'ANCHOR_LEFT', { name = quest.text, lines = lines, what = quest.kind ~= 'quest' and 'Dungeon Journal' or quest.level and ('Quest, level %d, %s'):format(quest.level, ns.HowHard(quest.level) or 'right for you') or 'Quest',
		does = quest.kind == 'quest' and { 'read it', shift = 'track it, or link it in chat', right = 'what you can do with it' } or { 'show it on the globe', right = 'follow this list' } })
end

---------------------------------------------------------------------------
-- The left page: your quests
---------------------------------------------------------------------------
local function Row(i)
	local r = B.rows[i]
	if r then return r end
	r = CreateFrame('Button', nil, B.child)
	if r.RegisterForClicks then r:RegisterForClicks('LeftButtonUp', 'RightButtonUp') end
	r.back = r:CreateTexture(nil, 'BACKGROUND')
	r.back:SetAllPoints(r)
	r.back:SetColorTexture(RUBRIC[1], RUBRIC[2], RUBRIC[3], 0.12)
	r.back:Hide()
	r.tab = r:CreateTexture(nil, 'ARTWORK')            -- (the selected quest's ribbon, at the page's edge)
	r.tab:SetTexture(ART .. 'ribbon')
	r.tab:SetTexCoord(0, 1, 0.45, 1)
	r.tab:SetSize(7, ROW)
	r.tab:SetPoint('RIGHT', r, 'LEFT', -1, 0)
	r.tab:Hide()
	r.lit = r:CreateTexture(nil, 'HIGHLIGHT')
	r.lit:SetAllPoints(r)
	r.lit:SetColorTexture(INK[1], INK[2], INK[3], 0.08)
	r.watch = r:CreateTexture(nil, 'ARTWORK')          -- (in the quest tracker: a stroke in the margin)
	r.watch:SetColorTexture(INK[1], INK[2], INK[3], 0.55)
	r.watch:SetWidth(2)
	r.watch:SetPoint('TOPLEFT', r, 'TOPLEFT', 3, -3)
	r.watch:SetPoint('BOTTOMLEFT', r, 'BOTTOMLEFT', 3, 3)
	r.watch:Hide()
	r.dot = r:CreateTexture(nil, 'ARTWORK', nil, 1)
	r.dot:SetSize(6, 6)
	r.dot:SetColorTexture(RUBRIC[1], RUBRIC[2], RUBRIC[3], 1)
	r.dot:Hide()
	r.level = r:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	r.level:SetWidth(LEVEL_W)
	r.level:SetJustifyH('LEFT')
	r.level:SetWordWrap(false)
	r.text = r:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	r.text:SetJustifyH('LEFT')
	r.text:SetWordWrap(true)
	if r.text.SetMaxLines then r.text:SetMaxLines(3) end
	-- a zone's heading: a sign for open or folded, the name, how many are under it, a double rule under it with a diamond at each end
	-- (an arrow of two strokes: down where it is open, to the right where it is folded)
	r.fold = {}
	for n = 1, 2 do
		r.fold[n] = r:CreateTexture(nil, 'ARTWORK')
		r.fold[n]:SetTexture(PLAIN)
		r.fold[n]:SetVertexColor(RUBRIC[1], RUBRIC[2], RUBRIC[3], 1)
	end
	r.rules = {}
	for n, at in ipairs({ { 4, 0.55 }, { 1.5, 0.22 } }) do
		local t = r:CreateTexture(nil, 'ARTWORK')
		t:SetTexture(PLAIN)
		t:SetVertexColor(RUBRIC[1], RUBRIC[2], RUBRIC[3], at[2])
		t:SetHeight(n == 1 and 1.2 or 1)
		t:SetPoint('BOTTOMLEFT', r, 'BOTTOMLEFT', 4, at[1])
		t:SetPoint('BOTTOMRIGHT', r, 'BOTTOMRIGHT', -4, at[1])
		r.rules[n] = t
	end
	for n, side in ipairs({ 'BOTTOMLEFT', 'BOTTOMRIGHT' }) do
		local t = r:CreateTexture(nil, 'OVERLAY')
		t:SetTexture(PLAIN)
		t:SetVertexColor(RUBRIC[1], RUBRIC[2], RUBRIC[3], 0.9)
		t:SetSize(5, 5)
		t:SetRotation(pi / 4)
		t:SetPoint('CENTER', r, side, n == 1 and 3 or -3, 4.5)
		r.rules[#r.rules + 1] = t
	end
	r.right = r:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	r.right:SetJustifyH('RIGHT')
	r.right:SetWordWrap(false)
	r:SetScript('OnClick', Click)
	r:SetScript('OnEnter', Enter)
	r:SetScript('OnLeave', Leave)
	B.rows[i] = r
	return r
end

-- A page scrolled to so far down, no further than its end (`high`: how high what it scrolls is now, which the game reckons
-- with only at the next frame).
function B.ScrollTo(scroll, high, to)
	local most = max(0, high - scroll:GetHeight())
	-- (the game learns the page's new height only a frame later, and its bar would hold the page to the old one)
	local bar = scroll.ScrollBar
	if bar and bar.SetMinMaxValues then bar:SetMinMaxValues(0, most) end
	scroll:SetVerticalScroll(max(0, min(most, to)))
end
-- What is stepped to on a page that scrolls, brought into view.
function B.ToView(scroll, child, b)
	if not b.top then return end
	local from, room = scroll:GetVerticalScroll(), scroll:GetHeight()
	if b.top < from then B.ScrollTo(scroll, child:GetHeight(), b.top) elseif b.top + b.high > from + room then B.ScrollTo(scroll, child:GetHeight(), b.top + b.high - room) end
end
-- The line of the quest picked, in view in the list.
function B.InView()
	for _, r in ipairs(B.rows) do
		if r:IsShown() and r.row and r.row.key == B.picked and r.row.kind ~= 'line' and r.top then
			local at, room = B.scroll:GetVerticalScroll(), B.scroll:GetHeight()
			if r.top < at then B.ScrollTo(B.scroll, B.child:GetHeight(), r.top) elseif r.top + r.high > at + room then B.ScrollTo(B.scroll, B.child:GetHeight(), r.top + r.high - room) end
		end
	end
end

-- Whether all of a line (or as good as all) is in view, which is so far down a page as from `top` to `foot`.
function B.Whole(r, top, foot) return not r.top or r.top > top - 4 and r.top + r.high < foot + 5 end
-- A paragraph that runs on under the page's foot: only as many of its lines as can be seen whole. True where there is one.
function B.LinesSeen(fs, foot)
	local n = 0
	if fs.SetMaxLines and fs.top < foot and fs.top + fs.high >= foot + 5 then
		local _, size = fs:GetFont()
		fs.count = fs.count or max(1, fs.GetNumLines and tonumber(fs:GetNumLines()) or floor(fs.high / ((tonumber(size) or 12) * 1.12) + 0.5))
		n = floor((foot + 5 - fs.top) / (fs.high / fs.count))
		if n < 1 then return false end
	end
	if n ~= (fs.most or 0) then
		fs.most = n
		fs:SetMaxLines(n)
	end
	return true
end
-- (before it is written anew and measured)
function B.AllLines(fs)
	if (fs.most or 0) > 0 then fs:SetMaxLines(0) end
	fs.most, fs.count = nil, nil
end

-- How far down a line of words begins that stands in the middle of `h`.
local function Down(fs, h)
	local _, size = fs:GetFont()
	return max(0, floor((h - (size or 12) * 1.15) / 2 + 0.5))
end

-- A heading's sign, its middle so far under the line's top.
local function Fold(r, shown, folded, y)
	local s = ns.TextScale()
	for n, t in ipairs(r.fold) do
		t:SetShown(shown)
		if shown then
			local side = n == 1 and -1 or 1
			t:SetSize(2.2 * s, 8.5 * s)
			t:SetRotation((folded and 1 or -1) * side * pi / 4)
			t:ClearAllPoints()
			if folded then
				t:SetPoint('CENTER', r, 'TOPLEFT', 7 * s, -y - side * 2.6 * s)
			else
				t:SetPoint('CENTER', r, 'TOPLEFT', 7 * s + side * 2.6 * s, -y)
			end
		end
	end
end

local function DrawList()
	local out = Read()
	local count = #B.quests
	B.list = out
	-- (a pick that is gone from your log is let go)
	local still = false
	for _, row in ipairs(out) do
		if row.key == B.picked and (row.kind == 'quest' or row.kind == 'stop') then still = true end
	end
	if type(B.picked) == 'number' and Ask(log.GetLogIndexForQuestID, B.picked) then still = true end
	if B.picked ~= nil and not still then
		B.picked, B.asking = nil, false
		Marks.Changed('quests')
	end
	local routed = ns.QuestPicked and ns.QuestPicked()
	local following = FollowingList()
	local free, most = Free()
	Ink(B.countText, free and free <= FEW and INK_RED or INK_SOFT)
	B.countText:SetText(most > 0 and ('%d/%d'):format(count, most) or tostring(count))
	local by = B.left.order
	by.text:SetText((Order().name))
	by:SetSize(ns.TextWide(by.text) + 4, Room(18))
	local y, quest, width = 0, nil, B.child:GetWidth()
	for i, row in ipairs(out) do
		local r = Row(i)
		r.row = row
		if row.kind == 'quest' then quest = i end
		r.quest = (row.kind == 'quest' or row.kind == 'line') and quest or nil
		local h, indent = Room(ROW), 0
		local text, word, colour, rightColour = row.text, '', INK, INK_SOFT
		local font, fallback, scale = 'GameFontNormal', 'GameFontNormal', 1.06
		local level, from = '', 9
		local heading = row.kind == 'heading'
		if row.kind == 'note' then
			h, font, fallback, scale = Room(LINE), 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1
			colour, from = row.id and INK_RED or INK_SOFT, 0
		elseif heading then
			h, font, fallback, scale = Room(HEAD), 'QuestTitleFont', 'GameFontNormalLarge', 0.8
			if y > 0 then y = y + GAP end
			colour, from = B.folded[row.key] and INK_SOFT or RUBRIC, 18
			word = tostring(row.count or 0)
		elseif row.kind == 'quest' then
			indent = INDENT
			-- (what kind, and how hard where it is not as it should be: in words, not by the number's colour alone)
			local about = { unpack(row.kinds) }
			if row.level then
				level, from = Coloured(LevelInk(row.level), ('[%d]'):format(row.level)), 9 + Room(LEVEL_W)
				about[#about + 1] = ns.HowHard(row.level)
			end
			if #row.with > 0 then about[#about + 1] = 'with ' .. (row.with[2] and #row.with .. ' of your group' or row.with[1]) end
			if row.new then text = text .. Coloured(RUBRIC, '  new') end
			if #about > 0 then text = text .. Coloured(INK_SOFT, '  (' .. table.concat(about, ', ') .. ')') end
			if row.failed then
				word, colour, rightColour = 'Failed', INK_RED, INK_RED
			elseif row.done and ByZone() then
				word, rightColour = 'Complete', INK_GREEN
			elseif row.yards and not ByZone() then
				word, rightColour = row.near, row.done and INK_GREEN or INK_SOFT
			end
		elseif row.kind == 'line' then
			h, indent, font, fallback, scale = Room(LINE), INDENT * 2 + Room(LEVEL_W), 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1
			colour = INK_SOFT
			text = (row.done or row.plain) and row.text or '- ' .. row.text
			if row.more then text = text .. Coloured(RUBRIC, '  +' .. row.more) end
			if row.done then from = from + ns.TickRoom() end
		else
			indent = INDENT
			colour = { 0.08, 0.30, 0.27 }
			word = row.first and 'Next' or ''
		end
		Font(r.text, font, fallback, scale)
		r.text:SetText(text)
		Ink(r.text, colour)
		Font(r.level, 'GameFontNormalSmall', 'GameFontNormalSmall', 1.08)
		r.level:SetWidth(Room(LEVEL_W))
		r.level:SetText(level)
		Ink(r.level, INK_SOFT)
		Font(r.right, 'GameFontNormalSmall', 'GameFontNormalSmall', 1.08)
		r.right:SetText(word)
		-- (room at the right only for a line that has a word there, and as much as the word takes; a name longer than what is
		-- left goes on below, and all else stands beside its first line)
		for _, part in ipairs({ r.text, r.level, r.right, r.dot }) do part:ClearAllPoints() end
		local lift = heading and 3 or 0
		r.text:SetPoint('TOPLEFT', r, 'TOPLEFT', from, lift - Down(r.text, h))
		r.level:SetPoint('TOPLEFT', r, 'TOPLEFT', 9, -Down(r.level, h))
		r.right:SetPoint('TOPRIGHT', r, 'TOPRIGHT', -2, lift - Down(r.right, h))
		r.dot:SetPoint('CENTER', r, 'TOPLEFT', 4, -h / 2)
		local bar = ns.LineMarks(r.text, r, row.kind == 'line' and { text = row.text, done = row.done, middle = h / 2 } or nil, 2)
		local room = max(40, width - indent - from - (word ~= '' and ns.TextWide(r.right) + 12 or bar and ns.LineRoom() or 2))
		r.text:SetWidth(room)
		r.roomy = word == ''
		h = max(h, floor(ns.TextHigh(r.text, nil, room) + 2 * Down(r.text, h) + 0.5))
		r.tab:SetSize(7, h)
		Ink(r.right, rightColour)
		Fold(r, heading, B.folded[row.key], h / 2 - 3)
		for _, t in ipairs(r.rules) do Showing(t, heading) end
		local on = row.kind ~= 'heading' and row.kind ~= 'line' and row.key == B.picked
		r.back:SetShown(on)
		r.tab:SetShown(on and row.kind == 'quest')
		r.watch:SetShown(row.kind == 'quest' and Watched(row.id) == true)
		r.dot:SetShown((row.kind == 'quest' and row.id == routed) or (row.kind == 'stop' and row.first and following))
		r:ClearAllPoints()
		r:SetPoint('TOPLEFT', B.child, 'TOPLEFT', indent, -y)
		r:SetPoint('RIGHT', B.child, 'RIGHT', 0, 0)
		r:SetHeight(h)
		r.top, r.high = y, h
		r:Show()
		y = y + h
	end
	for i = #out + 1, #B.rows do
		B.rows[i].row = nil
		B.rows[i]:Hide()
	end
	B.child:SetHeight(max(1, y))
	-- (a list grown shorter is scrolled back into range)
	B.ScrollTo(B.scroll, y, B.scroll:GetVerticalScroll())
	B.left.foot:Anew()
end

-- The left page: its head, and the list that scrolls.
function B.BuildLeft()
	-- the left page
	B.left = CreateFrame('Frame', nil, B.book)
	B.title = B.left:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
	B.title:SetPoint('TOPLEFT', B.left, 'TOPLEFT', 0, 0)
	B.title:SetText('Quest Log')
	B.countText = B.left:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	B.countText:SetPoint('TOPRIGHT', B.left, 'TOPRIGHT', -2, -4)
	B.countText:SetJustifyH('RIGHT')
	B.rule = B.left:CreateTexture(nil, 'ARTWORK')
	B.rule:SetTexture(PLAIN)
	B.rule:SetVertexColor(INK[1], INK[2], INK[3], 0.45)
	B.rule:SetHeight(1)
	B.scroll = CreateFrame('ScrollFrame', nil, B.left, 'UIPanelScrollFrameTemplate')
	B.child = CreateFrame('Frame', nil, B.scroll)
	B.child:SetSize(200, 1)
	B.scroll:SetScrollChild(B.child)
	ns.GlobeFit(B.scroll, 'scroll')
	B.left.foot = ns.PageFoot(B.scroll, function(foot)
		local n = 0
		for _, r in ipairs(B.rows) do
			if r:IsShown() and r.row and (r.row.kind == 'quest' or r.row.kind == 'stop') and r.top + r.high > foot + 2 then n = n + 1 end
		end
		return n > 0 and ('%d more below'):format(n) or nil
	end)
	-- (a line the edge of the page cuts through is not drawn until all of it is in view)
	function B.left.foot.Cut(top, foot)
		for _, r in ipairs(B.rows) do r:SetAlpha(B.Whole(r, top, foot) and 1 or 0) end
	end
end

function B.LayoutLeft(lw)
	B.rule:SetPoint('TOPLEFT', B.left, 'TOPLEFT', 0, -Room(26))
	B.rule:SetPoint('TOPRIGHT', B.left, 'TOPRIGHT', 0, -Room(26))
	B.scroll:SetPoint('TOPLEFT', B.left, 'TOPLEFT', 0, -Room(32))
	B.scroll:SetPoint('BOTTOMRIGHT', B.left, 'BOTTOMRIGHT', 0, ns.PageFootHigh() + 2)
	B.child:SetWidth(max(1, lw))
end

-- The left page's order, beside its count, and the right page's line of what to do now.
local function BuildLines()
	local b = CreateFrame('Button', nil, B.left)
	b.text = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	b.text:SetPoint('RIGHT', b, 'RIGHT', 0, 0)
	b:SetPoint('RIGHT', B.countText, 'LEFT', -12, 0)
	B.Presses(b, function()
		local _, to = Order()
		ns.Kept().questsBy, ns.Kept().questsByZone = to.key, nil
		B.scroll:SetVerticalScroll(0)
		ns.TipOff()
		B.Refresh()
	end)
	b:SetScript('OnEnter', function(self)
		local one, to = Order()
		ns.Tip(self, 'ANCHOR_RIGHT', { name = one.name, lines = { one.says }, does = { to.does } })
	end)
	b:SetScript('OnLeave', ns.TipOff)
	B.left.order = b
	ns.Reach(b, 4)
	-- (a page alone: the way back to the list, over its head)
	b = CreateFrame('Button', nil, B.right)
	b.text = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	b.text:SetPoint('LEFT', b, 'LEFT', 0, 0)
	b:SetPoint('BOTTOMLEFT', B.right, 'TOPLEFT', 0, 2)
	B.Presses(b, function() if #B.trail > 0 then B.Back() else B.Side('list') end end)
	B.right.back = b
	ns.Reach(b, 6)
	b = CreateFrame('Button', nil, B.right)
	b.text = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	b.text:SetPoint('RIGHT', b, 'RIGHT', 0, 0)
	B.Presses(b, function() ns.ReadAloud() end)
	b:SetScript('OnEnter', function(self)
		ns.Tip(self, 'ANCHOR_LEFT', { name = 'Read Aloud', lines = { "The game's voice reads this page to you." }, does = { ns.Reading() and 'stop' or 'read it' } })
	end)
	b:SetScript('OnLeave', ns.TipOff)
	B.right.read = b
	ns.Reach(b, 4)
	B.right.now = B.right:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	B.right.now:SetJustifyH('LEFT')
	B.right.now:SetWordWrap(true)
	B.right.arrow = B.right:CreateTexture(nil, 'OVERLAY')
	B.right.arrow:SetTexture('Interface\\AddOns\\' .. ADDON .. '\\Media\\mark_point')
end

-- A quest selected for the right page: the page turns to it (the book opens, at it, when it is shut). stay: where one page
-- lies open at a time, the list stays.
-- along: the pages that led to it, where it was opened from one (B.trail).
B.trail = {}
B.Select = function(id, stay, along)
	if type(id) ~= 'number' or not Ask(log.GetLogIndexForQuestID, id) then return false end
	local from = B.chapter
	B.chapter = nil
	if B.picked ~= id or from then
		B.trail = along or {}
		B.picked = id
		Marks.Changed('quests')
		-- (one after another in haste: the page is there at once, not turning anew each time)
		if not stay and not (B.one and B.side == 'list') then B.Leaf() end
	end
	B.Kept().at = id
	B.asking = false
	if Open() then
		if not stay and B.side ~= 'page' then B.Side('page') end
	else
		B.side = 'page'
	end
	if ns.Get('globeQuestLog') then Apply() else ns.Set('globeQuestLog', true) end      -- (either lays it anew)
	return true
end

-- From an open page to another that it names, and back.
function B.On(id)
	local along = {}
	for i, one in ipairs(B.trail) do along[i] = one end
	along[#along + 1] = B.picked
	B.Light(nil)
	return B.Select(id, nil, along)
end
function B.Back()
	B.Light(nil)
	local along = B.trail
	while #along > 0 do
		local id = table.remove(along)
		if B.Select(id, nil, along) then return true end
	end
	B.trail = {}
	B.Refresh()
end

-- Opens a quest's details in the journal (a click on its area on the globe: QuestAreas.lua).
function ns.QuestDetails(id) return B.Select(id) end

-- The next quest of the list, `by` 1 on or -1 back (from the last one the first again): in the open book its page
-- turns to it, else the globe is turned to it. (stop, far: as ns.HereStep has them)
local function Turn(by, stop, far)
	local ids, at = {}, nil
	for _, row in ipairs(Read()) do
		if row.kind == 'quest' then
			ids[#ids + 1] = row.id
			if row.id == B.picked then at = #ids end
		end
	end
	if #ids == 0 then return ns.Say('No quests.') end
	local to = at and at + by or by > 0 and 1 or #ids
	if far == 'end' then
		to = by > 0 and #ids or 1
	elseif far then
		local r = B.rows[1]
		to = max(1, min(#ids, (at or 0) + by * max(1, floor(B.scroll and r and r.high and B.scroll:GetHeight() / r.high or 5) - 2)))
	elseif stop then
		to = max(1, min(#ids, to))
	end
	local id = ids[(to - 1) % #ids + 1]
	if not Open() then return ShowQuest(id) end
	B.Select(id, B.one and B.side == 'list')
	B.InView()
end

-- The open book by keys or a gamepad (Lists.lua): up and down turn from quest to quest, left and right go along the
-- page's buttons (and the list's order), and 'press' presses the one that is lit, Show On Globe first.
function ns.QuestStep(what, held, far)
	-- (a gamepad's upper buttons: the chapters)
	if far and far[2] == 'page' and (held or B.NextChapter(far[1])) then return true end
	if B.chapter then return B.ChapterStep(what, held, far) end
	if far or what == 'up' or what == 'down' then
		Turn(far and far[1] or what == 'down' and 1 or -1, held, far and far[2])
		return true
	end
	-- (the list alone: across is its order, a press opens the page)
	if B.one and B.side == 'list' then
		if what ~= 'press' then
			Light(B.book.lit ~= B.left.order and B.left.order or nil)
		elseif B.book.lit == B.left.order then
			B.left.order:GetScript('OnClick')(B.left.order)
		elseif B.picked then
			B.Side('page')
		end
		return true
	end
	local all = B.asking and { B.noButton, B.yesButton } or B.shown and { B.showButton, B.routeButton, B.mineButton, B.trackButton, B.abandonButton, B.left.order } or { B.left.order }
	if B.asking then
		-- (two answers, and nothing beside them)
	elseif B.one then all[#all] = B.right.back elseif B.right.back:IsShown() then table.insert(all, #all, B.right.back) end
	if B.shown and not B.asking and B.right.read:IsShown() then table.insert(all, #all, B.right.read) end
	if B.shown and not B.asking and B.shareButton:IsShown() then table.insert(all, 5, B.shareButton) end
	-- (after the buttons what can be pressed on the page itself, as it is read)
	if B.shown and not B.asking then
		if B.note and B.note.button:IsShown() then all[#all + 1] = B.note.button end
		for _, b in ipairs(B.links) do if b:IsShown() then all[#all + 1] = b end end
	end
	local at
	for i, b in ipairs(all) do if b == B.book.lit then at = i end end
	if what == 'press' then
		local b = all[at or 1]
		Light(b)
		if not b.IsEnabled or b:IsEnabled() then b:GetScript('OnClick')(b) end
		if B.asking then Light(B.noButton) end
	else
		at = at and (at - 1 + (what == 'right' and 1 or -1)) % #all + 1 or what == 'right' and min(2, #all) or #all
		Light(all[at])
		B.ToView(B.dscroll, B.dchild, all[at])
		local enter = all[at]:GetScript('OnEnter')
		if enter then enter(all[at]) end
	end
	return true
end
-- What the first button (Enter) presses in the open book: the lit button's words.
function ns.QuestLit()
	if B.chapter then return B.ChapterLit() end
	if B.one and B.side == 'list' and B.book.lit ~= B.left.order then return B.picked and 'Read it' or nil end
	local b = B.book.lit or B.asking and B.noButton or B.shown and B.showButton or B.left.order
	return b == B.left.order and 'Change the order' or type(b.text) == 'table' and b.text.GetText and b.text:GetText() or b.GetText and b:GetText() or nil
end
-- The page scrolled while a stick or key is held (Globe.lua's Update): up by so many seconds of it.
function ns.QuestPull(z)
	local s = B.chapter and B.ChapterScroll() or B.one and B.side == 'list' and B.scroll or B.dscroll
	if s then s:SetVerticalScroll(max(0, min(s:GetVerticalScrollRange(), s:GetVerticalScroll() - z * PULL))) end
end

-- While it is open: Tab goes along the page, Ctrl with left or right through the chapters; what turns the globe or marks it does nothing behind it.
local BEHIND = { markleft = true, markright = true, floorup = true, floordown = true, pin = true, whole = true }
function ns.BookKey(what)
	if not Open() then return false end
	if what == 'next' or what == 'markback' then return ns.QuestStep(what == 'next' and 'right' or 'left') end
	if what == 'zoneleft' or what == 'zoneright' then return B.NextChapter(what == 'zoneright' and 1 or -1) or true end
	return BEHIND[what] or false
end
-- Keys: open or shut the book; the next quest.
ns.GlobeOn('key', function(what)
	if what == 'questlog' then
		ns.Set('globeQuestLog', not ns.Get('globeQuestLog'))
		return true
	elseif what == 'nextquest' then
		Turn(1)
		return true
	end
	return false
end)

-- For the checks outside the game.
function ns.QuestLogState()
	local out = { dim = B.dim, book = B.book, button = B.button, scroll = B.scroll, child = B.child, shown = Shown(), open = Open(),
		phase = B.phase, turn = B.turn, picked = B.picked, count = B.countText and B.countText.text, rows = {},
		detail = Open() and B.shown and B.shown.id or nil, asking = B.asking or false, texts = {}, prizes = {},
		title = B.head and B.head:IsShown() and B.head.text or nil, order = B.left and B.left.order, now = B.right and B.right.now:IsShown() and B.right.now.text or nil, kinds = B.kinds and B.kinds:IsShown() and B.kinds.text or nil,
		empty = B.emptyText and B.emptyText:IsShown() or false, ask = B.askText and B.askText:IsShown() and B.askText.text or nil,
		size = { B.laid.W, B.laid.H }, one = B.one, side = B.side, back = B.right and B.right.back, feet = B.left and { B.left.foot, B.right.foot }, dscroll = B.dscroll, depth = B.depth, cover = B.cover, sheet = B.sheet, left = B.left, right = B.right, boardL = B.boardL, pageL = B.pageL,
		overview = { frame = B.overview, zone = B.ov.zone, you = B.ov.you, turnin = B.ov.turnin, counts = B.ov.counts, region = B.ov.region,
			box = B.ov.box, none = B.overview and B.overview.none:IsShown() or false },
		portrait = B.portrait and { frame = B.portrait, shown = B.portrait:IsShown(), name = B.portrait.name.text, under = B.portrait.under.text,
			turnin = B.portrait.turnin.text, model = B.portrait.model, icon = B.portrait.icon, target = B.shown and B.shown.target } or nil,
		buttons = { close = B.closeButton, route = B.routeButton, mine = B.mineButton, show = B.showButton, abandon = B.abandonButton,
			track = B.trackButton, share = B.shareButton, yes = B.yesButton, no = B.noButton } }
	for _, r in ipairs(B.rows) do
		if not r:IsShown() then break end
		out.rows[#out.rows + 1] = { frame = r, kind = r.row and r.row.kind, text = r.row and r.row.kind == 'quest' and r.row.text or r.text.text, words = r.text.text, marks = r.text.marks, right = r.right.text, level = r.level.text,
			picked = r.back:IsShown(), routed = r.dot:IsShown(), id = r.row and (r.row.id or r.row.quest) }
	end
	for _, fs in ipairs(B.texts) do
		if fs:IsShown() then out.texts[#out.texts + 1] = fs.text end
	end
	for _, b in ipairs(B.prizes) do
		if b:IsShown() then out.prizes[#out.prizes + 1] = { frame = b, name = b.name.text, count = b.count.text, prize = b.prize } end
	end
	return out
end

-- For the other parts of the book.
B.AddStop, B.BuildLines, B.Done, B.DrawList, B.Leave, B.Level, B.Objectives = AddStop, BuildLines, Done, DrawList, Leave, Level, Objectives
B.Elsewhere, B.Named, B.Read, B.Share, B.ShowQuest, B.Taker, B.Track, B.Watched = Elsewhere, Named, Read, Share, ShowQuest, Taker, Track, Watched
