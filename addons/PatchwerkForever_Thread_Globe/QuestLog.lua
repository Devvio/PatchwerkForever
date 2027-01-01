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
--                      them (By Zone, beside the title; it stays as you leave it). Each has its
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
if not (ns.linked and ns.Marks and ns.GlobeSide) then return end
local G, Marks = ns.G, ns.Marks
local Base = ns.Base
local Guides, Choice, Following, MyRoute = Base.Guides, Base.Choice, Base.Following, Base.MyRoute
local db = Base.QuestDB

local min, max, abs, floor, sin, cos, pi = math.min, math.max, math.abs, math.floor, math.sin, math.cos, math.pi

local ART = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Journal\\'
local PLAIN = 'Interface\\Buttons\\WHITE8x8'
local ROUND_MASK = 'Interface\\CharacterFrame\\TempPortraitAlphaMask'
local ASPECT = 1.5                    -- the open book, its width to its height
local FILLS = 0.95                    -- of the picture the open book takes at most
local RIM = 0.024                     -- the boards round the pages (parts of the book's width)
local PULL = 420                      -- points a second the page is scrolled with a stick or key held
local OPEN, CLOSE, TURN = 0.6, 0.3, 0.3   -- seconds: the book opening, shutting, and a page turning
local DIM = 0.5                       -- how dark the globe is behind the open book
local ROW, LINE = 22, 16              -- a quest's or stop's row, and an objective's line
local HEAD, GAP = 28, 8               -- a zone's heading, and the room left above it after the zone before
local LEVEL_W = 30                    -- the room for a quest's level, before its name
local INDENT = 10                     -- a quest under its heading; its objectives further in
local RIGHT_ROOM = 92                 -- kept free at a row's right for its word there (Complete, Failed, Next, or how far)
local JOURNAL = 'fdj'                 -- Dungeon Journal (Stitch)'s reader, in the base's Guides
local AHEAD = 30                      -- how many of the journal's stops are read after the first
local NEAR, TOGETHER = 800, 300       -- yards: a quest near you, and two worth doing in one go
local EVERY = 3                       -- the book is read again this often while it is open (seconds)
local TURN_TO = G.VIEW * 2.4          -- a quest shown from further out than this is zoomed in on, to here
local BUTTON_H = 24                   -- the buttons' height
local ICON = 26                       -- a reward's picture
local MOST_SPOTS = 150                -- spots drawn on the overview at most
local AT_LEAST = 500                  -- yards the overview shows across at least
local SPIN = 0.5                      -- the portrait turns this fast (radians a second)
local function Room(n) return floor(n * max(1, ns.TextScale()) + 0.5) end     -- room for words, with larger text more of it (Text Size)
local BODY = 1.12                     -- the right page's words, this much larger than the game's quest log has them

-- Ink on parchment
local INK = { 0.20, 0.12, 0.05 }
local INK_SOFT = { 0.27, 0.18, 0.09 }
local INK_FADED = { 0.42, 0.33, 0.23 }
local INK_RED = { 0.55, 0.08, 0.06 }
local INK_GREEN = { 0.08, 0.32, 0.05 }
local RUBRIC = { 0.45, 0.10, 0.04 }   -- headings, red-brown as a scribe's
local AREA = { 0.12, 0.26, 0.58 }     -- a quest's area on the overview: the game's quest blue, as ink
local TURNIN = { 0.86, 0.62, 0.05 }   -- the turn-in's question mark, the game's yellow

local function Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if ok then return a, b, c end
	return nil
end

local function Smooth(x)
	if x <= 0 then return 0 elseif x >= 1 then return 1 end
	return x * x * (3 - 2 * x)
end

local log = rawget(_G, 'C_QuestLog') or {}

local dim, book, lid                  -- the shade over the globe, the book, and its turning leaves
local shadow, boardL, boardR, pageL, pageR, cover, sheet, ribbon, closeButton
local left, right                     -- the two pages' words
local title, countText, rule, scroll, child
local rows = {}                       -- the left page's rows, used again for each drawing
local list = {}                       -- what they show now, in order
local quests = {}                     -- your quests as last read (Mine's)
local folded = {}                     -- the headings folded (by their words), until you reload
local picked                          -- the quest selected (its id), or a journal stop's key
local asking                          -- true while Abandon asks first
local dirty, since = true, 0
local phase, target = 0, 0            -- the book: 0 shut, 1 open; and which way it is going
local turn = 1                        -- the right page turning: 0 to 1, 1 at rest
local laid = {}                       -- the size the book was laid out for

local function Shown() return dim ~= nil and dim:IsShown() end
local function Open() return Shown() and target == 1 end
local Still = ns.Still

-- The quest selected in the journal, while it is open: Quests.lua and QuestAreas.lua pick it out on the globe.
function ns.QuestLogPicked()
	if Open() and type(picked) == 'number' then return picked end
	return nil
end
-- Whether the journal lies over the globe (the globe then takes no pointing: Globe.lua, Marks.lua, Places.lua).
function ns.GlobeCovered() return Open() end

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
	for _, o in ipairs(Ask(log.GetQuestObjectives, id) or {}) do
		if type(o) == 'table' and type(o.text) == 'string' and o.text ~= '' then
			out[#out + 1] = { text = o.text, done = o.finished and true or false }
		end
	end
	return out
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

-- The two orders of the list: by what there is to do (the way it comes), or under the zones' headings, as the
-- game's own quest log has it. Kept for all your characters.
local function ByZone() return ns.Kept().questsByZone == true end
local WHAT = { 'Ready To Hand In', 'Near You', 'Further Away', 'On Another Continent', 'No Place On The Map', 'Failed' }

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
				failed = Ask(log.IsFailed, id) and true or false, lines = Objectives(id) }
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
	quests = Mine()
	local listed, byZone = {}, ByZone()
	for i, one in ipairs(quests) do
		listed[i] = one
		one.at = i
		if not byZone then
			one.group = What(one)
			one.zone = WHAT[one.group]
		end
	end
	if not byZone then
		table.sort(listed, function(a, b)
			if a.group ~= b.group then return a.group < b.group end
			if a.yards ~= b.yards then return (a.yards or math.huge) < (b.yards or math.huge) end
			return a.at < b.at
		end)
	end
	local heading
	for _, one in ipairs(listed) do
		if one.zone and not (heading and heading.text == one.zone) then
			heading = { kind = 'heading', text = one.zone, key = 'h:' .. one.zone, count = 0 }
			out[#out + 1] = heading
		end
		if heading then heading.count = heading.count + 1 end
		if not (heading and folded[heading.key]) then
			out[#out + 1] = one
			for _, line in ipairs(one.lines) do
				out[#out + 1] = { kind = 'line', id = one.id, key = one.id, text = line.text, done = line.done or one.done }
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
		if not folded['h:journal'] then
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
local Refresh, Select, CloseBook

-- The globe turned to where a quest is done, all of its areas in the picture and its mark picked out (the book,
-- if open, closes first), with the way back to its page (Slip.lua).
local Region
local function ShowQuest(id)
	picked = id
	Marks.Changed('quests')
	local g = Region({ id = id })
	local p = g and Marks.Where(g.map, -(g.Y0 + g.Y1) / 2, -(g.X0 + g.X1) / 2)
	local view = Open() and ns.ViewNow() or nil
	if Open() then CloseBook() end
	if p then
		-- (as wide as its areas reach and a little more; no closer than a spot is shown)
		local reach = math.sqrt((g.X1 - g.X0) ^ 2 + (g.Y1 - g.Y0) ^ 2) / 2 * 1.3
		ns.UndoLook()
		G.GlideTo(p, min(TURN_TO, G.FitRadius(max(reach, 100) / G.RW)))
		if ns.QuestSlip then ns.QuestSlip(id, Ask(log.GetTitleForQuestID, id), p, view) end
	else
		ns.Say('The game shows no place on the map for this quest.')
	end
	Refresh()
end

local function ShowStop(row)
	picked = row.key
	Marks.Changed('quests')
	if Open() then CloseBook() end
	local p = row.map and Marks.Where(row.map, row.x, row.y)
	if p then
		ns.UndoLook()
		G.GlideTo(p, max(G.look.r, TURN_TO))
	end
	Refresh()
end

-- Whether a quest is in the game's tracker: nil when this client cannot say.
local function Watched(id)
	if type(log.GetQuestWatchType) == 'function' then return Ask(log.GetQuestWatchType, id) ~= nil end
	if type(log.IsQuestWatched) == 'function' then return Ask(log.IsQuestWatched, id) and true or false end
	return nil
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
		Refresh()
	end)
end

local function QuestMenu(row, owner)
	local id = row.id
	G.Menu(owner, function(root)
		root:CreateTitle(row.text)
		root:CreateButton('Show On Globe', function() ShowQuest(id) end)
		if ns.QuestRoute then
			local on = ns.QuestChosen and ns.QuestChosen(id)
			root:CreateButton(on and 'Stop Routing To Quest' or 'Route To Quest', function()
				ns.QuestRoute(id)
				Refresh()
			end)
		end
		root:CreateButton('Quest Details', function() Select(id) end)
		local watched = Watched(id)
		if watched ~= nil then
			root:CreateButton(watched and 'Untrack Quest' or 'Track Quest', function()
				if watched then Ask(log.RemoveQuestWatch, id) else Ask(log.AddQuestWatch, id) end
				Refresh()
			end)
		end
		if Ask(rawget(_G, 'IsInGroup')) and Ask(log.IsPushableQuest, id) then
			root:CreateButton('Share Quest', function() Share(id) end)
		end
		RouteEntry(root, 'quest', id, row.text)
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
					Refresh()
				end)
			else
				root:CreateButton('Follow This List', function()
					Choice:Set('guide', JOURNAL)
					Refresh()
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
		folded[row.key] = not folded[row.key] or nil
		Refresh()
	elseif row.kind == 'stop' then
		if mouse == 'RightButton' then StopMenu(row, self) else ShowStop(row) end
	elseif row.id then
		if mouse == 'RightButton' then QuestMenu(list[self.quest] or row, self) else Select(row.id) end
	end
end

local Leave = ns.TipOff

local function Enter(self)
	local row = self.row
	if not row then return end
	if row.kind == 'heading' then
		local n = row.count or 0
		return ns.Tip(self, 'ANCHOR_LEFT', { name = row.text, does = { folded[row.key] and 'unfold it' or 'fold it' },
			what = n .. (row.journal and ' stops' or n == 1 and ' quest' or ' quests') })
	end
	local quest = list[self.quest] or row
	local lines = {}
	for _, line in ipairs(quest.kind == 'quest' and quest.lines or {}) do
		lines[#lines + 1] = ns.LineSays(line)
	end
	if quest.kind == 'quest' and quest.done then lines[#lines + 1] = 'Ready to hand in' end
	ns.Tip(self, 'ANCHOR_LEFT', { name = quest.text, lines = lines, what = quest.kind ~= 'quest' and 'Dungeon Journal' or quest.level and ('Quest, level %d, %s'):format(quest.level, ns.HowHard(quest.level) or 'right for you') or 'Quest',
		does = quest.kind == 'quest' and { 'read it', right = 'what you can do with it' } or { 'show it on the globe', right = 'follow this list' } })
end

---------------------------------------------------------------------------
-- Ink
---------------------------------------------------------------------------
-- A font of the game's, where this client has it; scale: larger than the game's own by this much (the
-- book's words are read on paper, at length: a little larger than the game's quest log has them).
-- (the size is the font object's own, never the font string's: a size set on the font string stays after
-- SetFontObject in this client, and scaling that again at each drawing grew the words every few seconds)
local function Font(fs, name, fallback, scale)
	local key = rawget(_G, name) and name or fallback
	fs:SetFontObject(key)
	local object = rawget(_G, key)
	if type(object) == 'table' and object.GetFont and fs.SetFont then
		local file, size, flags = object:GetFont()
		if type(file) == 'string' and tonumber(size) then fs:SetFont(file, size * (scale or 1) * ns.TextScale(), flags or '') end
	end
end

-- Words in ink: no shadow under them (with Bolder Text, one in their own colour beside them: Globe.lua).
local function Ink(fs, c)
	fs:SetTextColor(c[1], c[2], c[3])
	if not ns.TextBold(fs, c[1], c[2], c[3]) and fs.SetShadowOffset then fs:SetShadowOffset(0, 0) end
end

local function Showing(region, on)
	if on then region:Show() else region:Hide() end
end

local function Word(name, fallback)
	local word = rawget(_G, name)
	return type(word) == 'string' and word ~= '' and word or fallback
end

-- One of the game's colors, darkened to read as ink on the page
-- (no lighter to the eye than DARKEST: the game's yellow and green are bright on dark, not on paper; so it has
-- 4.5 to 1 on the page, tools/globe_contrast.py).
local DARKEST = 0.062
local function OnPaper(r, g, b)
	local k = min(0.6, (DARKEST / max(ns.Light(r, g, b), 0.001)) ^ (1 / 2.2))
	return { r * k, g * k, b * k }
end
-- The color the game writes a quest of this level in, for your level: only the level is written in it.
local function LevelInk(level)
	local c = level and Ask(rawget(_G, 'GetQuestDifficultyColor'), level)
	return type(c) == 'table' and c.r and OnPaper(c.r, c.g, c.b) or INK_SOFT
end

local Coloured = ns.Coloured

---------------------------------------------------------------------------
-- The left page: your quests
---------------------------------------------------------------------------
local function Row(i)
	local r = rows[i]
	if r then return r end
	r = CreateFrame('Button', nil, child)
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
	r.dot = r:CreateTexture(nil, 'ARTWORK')
	r.dot:SetSize(6, 6)
	r.dot:SetColorTexture(RUBRIC[1], RUBRIC[2], RUBRIC[3], 1)
	r.dot:SetPoint('LEFT', r, 'LEFT', 1, 0)
	r.dot:Hide()
	r.level = r:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	r.level:SetPoint('LEFT', r, 'LEFT', 9, 0)
	r.level:SetWidth(LEVEL_W)
	r.level:SetJustifyH('LEFT')
	r.level:SetWordWrap(false)
	r.text = r:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	r.text:SetPoint('LEFT', r, 'LEFT', 9, 0)
	r.text:SetPoint('RIGHT', r, 'RIGHT', -RIGHT_ROOM, 0)
	r.text:SetJustifyH('LEFT')
	r.text:SetWordWrap(false)
	-- a zone's heading: the game's collapse button, the name, a double rule under it with a diamond at each end
	r.fold = r:CreateTexture(nil, 'ARTWORK')
	r.fold:SetSize(14, 14)
	r.fold:SetPoint('LEFT', r, 'LEFT', 0, 3)
	r.rules = {}
	for n, at in ipairs({ { 4, 0.55 }, { 1.5, 0.22 } }) do
		local t = r:CreateTexture(nil, 'ARTWORK')
		t:SetTexture(PLAIN)
		t:SetVertexColor(RUBRIC[1], RUBRIC[2], RUBRIC[3], at[2])
		t:SetHeight(n == 1 and 1.2 or 1)
		t:SetPoint('BOTTOMLEFT', r, 'BOTTOMLEFT', 6, at[1])
		t:SetPoint('BOTTOMRIGHT', r, 'BOTTOMRIGHT', -6, at[1])
		r.rules[n] = t
	end
	for n, side in ipairs({ 'BOTTOMLEFT', 'BOTTOMRIGHT' }) do
		local t = r:CreateTexture(nil, 'OVERLAY')
		t:SetTexture(PLAIN)
		t:SetVertexColor(RUBRIC[1], RUBRIC[2], RUBRIC[3], 0.9)
		t:SetSize(5, 5)
		t:SetRotation(pi / 4)
		t:SetPoint('CENTER', r, side, n == 1 and 4 or -4, 4.5)
		r.rules[#r.rules + 1] = t
	end
	r.right = r:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	r.right:SetPoint('RIGHT', r, 'RIGHT', -2, 0)
	r.right:SetJustifyH('RIGHT')
	r.right:SetWordWrap(false)
	r:SetScript('OnClick', Click)
	r:SetScript('OnEnter', Enter)
	r:SetScript('OnLeave', Leave)
	rows[i] = r
	return r
end

local function DrawList()
	local out = Read()
	local count = #quests
	list = out
	-- (a pick that is gone from your log is let go)
	local still = false
	for _, row in ipairs(out) do
		if row.key == picked and (row.kind == 'quest' or row.kind == 'stop') then still = true end
	end
	if type(picked) == 'number' and Ask(log.GetLogIndexForQuestID, picked) then still = true end
	if picked ~= nil and not still then
		picked, asking = nil, false
		Marks.Changed('quests')
	end
	local routed = ns.QuestPicked and ns.QuestPicked()
	local following = FollowingList()
	local room = Ask(log.GetMaxNumQuestsCanAccept)
	countText:SetText(tonumber(room) and room > 0 and ('%d/%d'):format(count, room) or tostring(count))
	local by = left.order
	by.text:SetText(ByZone() and 'By Zone' or 'By What To Do')
	by:SetSize(ns.TextWide(by.text) + 4, Room(18))
	local y, quest = 0, nil
	for i, row in ipairs(out) do
		local r = Row(i)
		r.row = row
		if row.kind == 'quest' then quest = i end
		r.quest = (row.kind == 'quest' or row.kind == 'line') and quest or nil
		local h, indent = Room(ROW), 0
		local text, right, colour, rightColour = row.text, '', INK, INK_SOFT
		local font, fallback, scale = 'GameFontNormal', 'GameFontNormal', 1.06
		local level, from = '', 9
		local heading = row.kind == 'heading'
		if heading then
			h, font, fallback, scale = Room(HEAD), 'QuestTitleFont', 'GameFontNormalLarge', 0.8
			if y > 0 then y = y + GAP end
			colour, from = folded[row.key] and INK_SOFT or RUBRIC, 18
			-- (folded, how many are under it)
			if folded[row.key] then right = tostring(row.count or 0) end
		elseif row.kind == 'quest' then
			indent = INDENT
			if row.level then
				level, from = Coloured(LevelInk(row.level), ('[%d]'):format(row.level)), 9 + Room(LEVEL_W)
				-- (how hard, where it is not as it should be: not by the number's colour alone)
				local hard = ns.HowHard(row.level)
				if hard then text = text .. Coloured(INK_SOFT, '  (' .. hard .. ')') end
			end
			if row.failed then
				right, colour, rightColour = 'Failed', INK_RED, INK_RED
			elseif row.done and ByZone() then
				right, rightColour = 'Complete', INK_GREEN
			elseif row.yards and not ByZone() then
				right, rightColour = row.near, row.done and INK_GREEN or INK_SOFT
			end
		elseif row.kind == 'line' then
			h, indent, font, fallback, scale = Room(LINE), INDENT * 2 + Room(LEVEL_W), 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1
			colour = INK_SOFT
			text = row.done and row.text or '- ' .. row.text
			if row.done then from = from + ns.TickRoom() end
		else
			indent = INDENT
			colour = { 0.08, 0.30, 0.27 }
			right = row.first and 'Next' or ''
		end
		Font(r.text, font, fallback, scale)
		r.text:SetText(text)
		Ink(r.text, colour)
		Font(r.level, 'GameFontNormalSmall', 'GameFontNormalSmall', 1.08)
		r.level:SetWidth(Room(LEVEL_W))
		r.level:SetText(level)
		r.tab:SetSize(7, h)
		Ink(r.level, INK_SOFT)
		r.right:SetText(right)
		-- (room at the right only for a line that has a word there: a title runs on to the edge otherwise)
		r.text:ClearAllPoints()
		r.text:SetPoint('LEFT', r, 'LEFT', from, heading and 3 or 0)
		local bar = ns.LineMarks(r.text, r, row.kind == 'line' and { text = row.text, done = row.done, middle = h / 2 } or nil, 2)
		r.text:SetPoint('RIGHT', r, 'RIGHT', right ~= '' and -Room(RIGHT_ROOM) or bar and -ns.LineRoom() or -2, 0)
		r.roomy = right == ''
		Font(r.right, 'GameFontNormalSmall', 'GameFontNormalSmall', 1.08)
		Ink(r.right, rightColour)
		r.fold:SetTexture(folded[row.key] and 'Interface\\Buttons\\UI-PlusButton-Up' or 'Interface\\Buttons\\UI-MinusButton-Up')
		Showing(r.fold, heading)
		for _, t in ipairs(r.rules) do Showing(t, heading) end
		local on = row.kind ~= 'heading' and row.kind ~= 'line' and row.key == picked
		r.back:SetShown(on)
		r.tab:SetShown(on and row.kind == 'quest')
		r.dot:SetShown((row.kind == 'quest' and row.id == routed) or (row.kind == 'stop' and row.first and following))
		r:ClearAllPoints()
		r:SetPoint('TOPLEFT', child, 'TOPLEFT', indent + 8, -y)
		r:SetPoint('RIGHT', child, 'RIGHT', 0, 0)
		r:SetHeight(h)
		r.top, r.high = y, h
		r:Show()
		y = y + h
	end
	for i = #out + 1, #rows do
		rows[i].row = nil
		rows[i]:Hide()
	end
	child:SetHeight(max(1, y))
	-- (a list grown shorter is scrolled back into range)
	if scroll.GetVerticalScrollRange and scroll:GetVerticalScroll() > scroll:GetVerticalScrollRange() then
		scroll:SetVerticalScroll(scroll:GetVerticalScrollRange())
	end
	if #out == 0 then
		local r = Row(1)
		r.row = nil
		Font(r.text, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
		r.level:SetText('')
		ns.LineMarks(r.text, r, nil, 2)
		r.fold:Hide()
		for _, t in ipairs(r.rules) do t:Hide() end
		r.text:SetText('No quests.')
		Ink(r.text, INK_FADED)
		r.right:SetText('')
		r.text:SetPoint('RIGHT', r, 'RIGHT', -2, 0)
		r.back:Hide()
		r.tab:Hide()
		r.dot:Hide()
		r:ClearAllPoints()
		r:SetPoint('TOPLEFT', child, 'TOPLEFT', 8, 0)
		r:SetPoint('RIGHT', child, 'RIGHT', 0, 0)
		r:SetHeight(Room(ROW))
		r:Show()
	end
end

---------------------------------------------------------------------------
-- The right page: the quest selected
---------------------------------------------------------------------------
local head, kinds                     -- its title, and the line under it
local overview, portrait              -- where it is done, and what it asks you to slay
local dscroll, dchild                 -- the rest, that scrolls
local texts, prizes = {}, {}          -- their lines and rewards, used again for each drawing
local routeButton, mineButton, showButton, abandonButton, trackButton, shareButton
local askText, yesButton, noButton, emptyText, buttonRule
-- (their widths are the page's: their words as large as fit)
local function ButtonsFit()
	for _, b in ipairs({ routeButton, mineButton, showButton, abandonButton, trackButton, shareButton, yesButton, noButton }) do ns.ButtonFit(b) end
end
local shown                           -- what the right page shows now (Gather's)

-- fn read with the quest selected in the game's own quest log; what was selected is selected again.
local function Selected(id, fn)
	local was = Ask(log.GetSelectedQuest)
	if was ~= id then Ask(log.SetSelectedQuest, id) end
	local ok, out = pcall(fn, Ask(log.GetLogIndexForQuestID, id))
	if was ~= id and type(was) == 'number' then Ask(log.SetSelectedQuest, was) end
	return ok and out or nil
end

local function Money(copper)
	local coins = Ask(rawget(_G, 'GetCoinTextureString'), copper)
	if type(coins) == 'string' and coins ~= '' then return coins end
	local g, s, c = floor(copper / 10000), floor(copper / 100) % 100, copper % 100
	local out = {}
	if g > 0 then out[#out + 1] = g .. 'g' end
	if s > 0 then out[#out + 1] = s .. 's' end
	if c > 0 or #out == 0 then out[#out + 1] = c .. 'c' end
	return table.concat(out, ' ')
end
ns.Coins = Money

-- A creature's name, as QuestieDB has it (from where it stands).
local function NpcName(npc)
	local spots = npc and Ask(db and db.NpcSpots, npc)
	return type(spots) == 'table' and spots[1] and spots[1].name or nil
end

-- What the quest asks you to slay, or what drops what it asks for, as QuestieDB knows it: { npc =, name =,
-- low =, high = (its levels), item =, itemName =, rate = (the drop's percent), object = }; nil without it.
local function Target(id, lines)
	if not (type(db) == 'table' and db.Objectives and Ask(db.Ready, db)) then return nil end
	for _, o in ipairs(Ask(db.Objectives, id) or {}) do
		local done = false
		for _, line in ipairs(lines) do
			if type(o.name) == 'string' and o.name ~= '' and line.text:find(o.name, 1, true) then done = line.done end
		end
		if not done then
			local t
			if (o.slot == 1 or o.slot == 4) and type(o.id) == 'number' then
				t = { npc = o.id, name = o.name or NpcName(o.id) }
			elseif o.slot == 3 and type(o.id) == 'number' then
				local top = (Ask(db.ItemDrops, o.id) or {})[1]
				t = { item = o.id, itemName = o.name, npc = top and top.npc, rate = top and top.rate }
				t.name = t.npc and NpcName(t.npc) or o.name
			elseif o.slot == 2 then
				t = { object = o.id, name = o.name }
			end
			if t then
				if t.npc then t.low, t.high = Ask(db.NpcLevels, t.npc) end
				return t
			end
		end
	end
	return nil
end

-- Everything the right page shows of a quest, or nil when it is not in your log.
local function Gather(id)
	local index = Ask(log.GetLogIndexForQuestID, id)
	if not index then return nil end
	local info = Ask(log.GetInfo, index)
	if not (type(info) == 'table' and info.questID == id) then         -- (else found in the log by its id)
		info = {}
		for i = 1, Ask(log.GetNumQuestLogEntries) or 0 do
			local at = Ask(log.GetInfo, i)
			if type(at) == 'table' and at.questID == id then info = at break end
		end
	end
	local d = { id = id, title = type(info.title) == 'string' and info.title or Ask(log.GetTitleForQuestID, id) or ('Quest ' .. id),
		level = Level(info), done = Done(id), failed = Ask(log.IsFailed, id) and true or false, lines = Objectives(id),
		choices = {}, items = {} }
	local words = {}
	if d.level then words[#words + 1] = Coloured(LevelInk(d.level), Word('LEVEL', 'Level') .. ' ' .. d.level .. ', ' .. (ns.HowHard(d.level) or 'right for you')) end
	local tag = Ask(log.GetQuestTagInfo, id)
	if type(tag) == 'table' and type(tag.tagName) == 'string' and tag.tagName ~= '' then words[#words + 1] = tag.tagName end
	if info.frequency == 1 then words[#words + 1] = Word('DAILY', 'Daily') elseif info.frequency == 2 then words[#words + 1] = Word('WEEKLY', 'Weekly') end
	local group = tonumber(info.suggestedGroup) or tonumber(Ask(log.GetSuggestedGroupSize, id))
	if group and group > 1 then words[#words + 1] = Word('QUEST_SUGGESTED_GROUP_NUM', 'Suggested Players: [%d]'):format(group) end
	d.kinds = table.concat(words, '  -  ')
	Selected(id, function(at)
		local text, aim = Ask(rawget(_G, 'GetQuestLogQuestText'), at)
		d.text, d.aim = type(text) == 'string' and text or nil, type(aim) == 'string' and aim or nil
		d.left = tonumber(Ask(rawget(_G, 'GetQuestLogTimeLeft')))
		d.cost = tonumber(Ask(log.GetRequiredMoney, id)) or 0
		if Ask(log.ShouldShowQuestRewards, id) == false then return end
		local function Items(count, read, into)
			for i = 1, tonumber(count) or 0 do
				if type(read) ~= 'function' then return end
				local got = { pcall(read, i, id) }                -- (all it says: Ask keeps three)
				if not got[1] then return end
				local _, name, texture, number, quality, usable, item = (unpack or table.unpack)(got, 1, 7)
				if name or item then
					into[#into + 1] = { name = name or '', texture = texture, count = tonumber(number) or 1, quality = quality,
						usable = usable ~= false, item = item, index = i }
				end
			end
		end
		Items(Ask(rawget(_G, 'GetNumQuestLogChoices'), id, true), rawget(_G, 'GetQuestLogChoiceInfo'), d.choices)
		Items(Ask(rawget(_G, 'GetNumQuestLogRewards'), id), rawget(_G, 'GetQuestLogRewardInfo'), d.items)
		local system = rawget(_G, 'C_QuestInfoSystem')
		if type(system) == 'table' then
			for _, spell in ipairs(Ask(system.GetQuestRewardSpells, id) or {}) do
				local s = Ask(system.GetQuestRewardSpellInfo, id, spell)
				if type(s) == 'table' and s.name then d.items[#d.items + 1] = { name = s.name, texture = s.texture, count = 1, usable = true, spell = spell } end
			end
			for _, c in ipairs(Ask(system.GetQuestRewardCurrencies, id) or {}) do
				if type(c) == 'table' and c.name then
					d.items[#d.items + 1] = { name = c.name, texture = c.texture, count = tonumber(c.totalRewardAmount) or tonumber(c.baseRewardAmount) or 1,
						usable = true, currency = c.currencyID }
				end
			end
		end
		d.money = tonumber(Ask(rawget(_G, 'GetQuestLogRewardMoney'), id)) or 0
		d.xp = tonumber(Ask(rawget(_G, 'GetQuestLogRewardXP'), id)) or 0
		local named = Ask(rawget(_G, 'GetQuestLogRewardTitle'))
		d.named = type(named) == 'string' and named ~= '' and named or nil
	end)
	-- what QuestieDB adds: what to slay, and where the quest is turned in
	d.target = Target(id, d.lines)
	local ends = type(db) == 'table' and Ask(db.Ready, db) and Ask(db.Spots, id, 'turnin')
	if type(ends) == 'table' and ends[1] then d.turnin = ends[1] end
	return d
end

---------------------------------------------------------------------------
-- The overview: the zone's map, inked, round where the quest is done
---------------------------------------------------------------------------
local ov = { tiles = { {}, {}, {} }, fills = {}, lines = {}, dots = {} }      -- (tiles: the continent's, the zones round, the zone's)

local function Pool(list, n, make)
	local t = list[n]
	if not t then
		t = make()
		list[n] = t
	end
	return t
end

local function HideFrom(list, n)
	for i = n + 1, #list do list[i]:Hide() end
end

-- Where a quest is done, for its overview: the continent, its areas and spots in the world, the box round
-- them all (in yards: X east, Y south, as a map is drawn), and where it is turned in when that is near.
function Region(d)
	local shapes = ns.QuestAreaShapes and ns.QuestAreaShapes(d.id) or {}
	local map, areas, spots = nil, {}, {}
	for _, s in ipairs(shapes) do
		for _, a in ipairs(s.areas) do
			map = map or a.map
			if a.map == map then
				areas[#areas + 1] = a
				for _, p in ipairs(a.spots) do spots[#spots + 1] = p end
			end
		end
	end
	local turnin = d.turnin
	if not map then
		-- (nothing left to do there: where it is turned in, or where the game says it is done)
		if turnin then
			map = turnin[1]
		elseif Guides and Guides.QuestPlace then
			local m, x, y = Guides.QuestPlace(d.id)
			if m then
				map = m
				spots[1] = { x, y }
			end
		end
	end
	if not map then return nil end
	local X0, Y0, X1, Y1 = math.huge, math.huge, -math.huge, -math.huge
	local function Take(wx, wy)
		local X, Y = -wy, -wx
		X0, Y0, X1, Y1 = min(X0, X), min(Y0, Y), max(X1, X), max(Y1, Y)
	end
	for _, a in ipairs(areas) do
		for _, o in ipairs(a.outline) do Take(o[1], o[2]) end
	end
	for _, p in ipairs(spots) do Take(p[1], p[2]) end
	if turnin and turnin[1] == map then
		-- (the turn-in is shown with them when it is near them)
		local near = X0 == math.huge or (abs(-turnin[3] - (X0 + X1) / 2) < 1500 and abs(-turnin[2] - (Y0 + Y1) / 2) < 1500)
		if near then Take(turnin[2], turnin[3]) else turnin = nil end
	else
		turnin = nil
	end
	if X0 == math.huge then return nil end
	return { map = map, areas = areas, spots = spots, turnin = turnin, X0 = X0, Y0 = Y0, X1 = X1, Y1 = Y1 }
end

local function DrawOverview(d)
	local f = overview
	local w, h = f:GetWidth(), f:GetHeight()
	local tilesUsed, fillsUsed, linesUsed, dotsUsed = 0, 0, 0, 0
	local g = Region(d)
	for _, pool in ipairs(ov.tiles) do pool.used = 0 end
	ov.region, ov.zone, ov.you, ov.turnin, ov.box = g, nil, false, false, nil
	Showing(f.none, g == nil)
	f.turnin:Hide()
	f.you:Hide()
	if g then
		-- the box: a quarter more round them, at least AT_LEAST across, to the overview's shape
		local cx, cy = (g.X0 + g.X1) / 2, (g.Y0 + g.Y1) / 2
		local bw, bh = max(AT_LEAST, (g.X1 - g.X0) * 1.25), max(AT_LEAST * h / w, (g.Y1 - g.Y0) * 1.25)
		if bw / bh < w / h then bw = bh * w / h else bh = bw * h / w end
		local X0, Y0 = cx - bw / 2, cy - bh / 2
		local function At(wx, wy) return (-wy - X0) / bw * w, -(-wx - Y0) / bh * h end
		ov.box = { X0 = X0, Y0 = Y0, bw = bw, bh = bh }
		-- the maps under it, inked, their pictures cut to the box: the zone's own on top, the zones round it
		-- under it where the box runs past its edge, and the continent's under all, where no zone's reaches
		local function Lay(z, layer)
			local zx0, zy0 = -z.wy0, -z.wx0                       -- (the zone's top left, as X, Y)
			local zxw, zyh = z.wy0 - z.wy1, z.wx0 - z.wx1         -- (and its size)
			local cols, rws = math.ceil(z.lw / z.tw), math.ceil(z.lh / z.th)
			local pool = ov.tiles[layer]
			for r = 0, rws - 1 do
				for c = 0, cols - 1 do
					local file = z.files[r * cols + c + 1]
					-- the tile's part of the map (pixels), and where that lies (yards)
					local px0, py0 = c * z.tw, r * z.th
					local px1, py1 = min(px0 + z.tw, z.lw), min(py0 + z.th, z.lh)
					local tx0, ty0 = zx0 + px0 / z.lw * zxw, zy0 + py0 / z.lh * zyh
					local tx1, ty1 = zx0 + px1 / z.lw * zxw, zy0 + py1 / z.lh * zyh
					local ix0, iy0, ix1, iy1 = max(tx0, X0), max(ty0, Y0), min(tx1, X0 + bw), min(ty1, Y0 + bh)
					if file and ix1 > ix0 and iy1 > iy0 then
						tilesUsed = tilesUsed + 1
						pool.used = pool.used + 1
						local t = Pool(pool, pool.used, function()
							local tex = f:CreateTexture(nil, 'BACKGROUND', nil, layer)
							if tex.SetDesaturated then tex:SetDesaturated(true) end
							return tex
						end)
						t:SetTexture(file)
						local function U(X) return (X - tx0) / (tx1 - tx0) * (px1 - px0) / z.tw end
						local function V(Y) return (Y - ty0) / (ty1 - ty0) * (py1 - py0) / z.th end
						t:SetTexCoord(U(ix0), U(ix1), V(iy0), V(iy1))
						t:ClearAllPoints()
						t:SetPoint('TOPLEFT', f, 'TOPLEFT', (ix0 - X0) / bw * w, -(iy0 - Y0) / bh * h)
						t:SetSize(max(1, (ix1 - ix0) / bw * w), max(1, (iy1 - iy0) / bh * h))
						t:SetVertexColor(0.92, 0.80, 0.62, 0.9)       -- (sepia: the map in ink on the page)
						t:Show()
					end
				end
			end
		end
		local function Covers(z)
			return -z.wy0 <= X0 and -z.wx0 <= Y0 and -z.wy1 >= X0 + bw and -z.wx1 >= Y0 + bh
		end
		local function Zone(X, Y)
			local at = Marks.Where(g.map, -Y, -X)
			local id = at and Marks.ZoneMapAt and (Marks.ZoneMapAt(at))
			local z = id and ns.FlatDescribe and ns.FlatDescribe(id)
			return z and z.map == g.map and z or nil, id
		end
		local z, id = Zone(cx, cy)
		if z then ov.zone = z.name end
		if not (z and Covers(z)) then
			-- (the zones at the box's corners and the middles of its sides)
			local seen = { [id or false] = true }
			for _, at in ipairs({ { 0, 0 }, { 0.5, 0 }, { 1, 0 }, { 0, 0.5 }, { 1, 0.5 }, { 0, 1 }, { 0.5, 1 }, { 1, 1 } }) do
				local n, nid = Zone(X0 + at[1] * bw, Y0 + at[2] * bh)
				if n and not seen[nid] then
					seen[nid] = true
					Lay(n, 2)
				end
			end
			local whole = G.UiMap and G.UiMap(g.map)
			local c = whole and ns.FlatDescribe and ns.FlatDescribe(whole)
			if c and c.map == g.map then
				Lay(c, 1)
				ov.zone = ov.zone or c.name
			end
		end
		if z then Lay(z, 3) end
		-- its areas: shaded, with a line round each
		for _, a in ipairs(g.areas) do
			local sx, sy = {}, {}
			for i, o in ipairs(a.outline) do sx[i], sy[i] = At(o[1], o[2]) end
			local mx, my = At(a.x, a.y)
			local fan = a.fan
			for k = 1, #fan, 3 do
				local i, j, l = fan[k], fan[k + 1], fan[k + 2]
				fillsUsed = fillsUsed + 1
				local t = Pool(ov.fills, fillsUsed, function()
					local tex = f:CreateTexture(nil, 'ARTWORK', nil, 1)
					tex:SetTexture(PLAIN)
					tex:SetAllPoints(f)
					return tex
				end)
				-- (its corners moved from the overview's own: upper left to the middle, then three of the outline)
				t:SetVertexOffset(1, mx, my)
				t:SetVertexOffset(2, sx[i], sy[i] + h)
				t:SetVertexOffset(4, sx[j] - w, sy[j] + h)
				t:SetVertexOffset(3, sx[l] - w, sy[l])
				t:SetVertexColor(AREA[1], AREA[2], AREA[3], 0.22)
				t:Show()
			end
			local n = #sx
			for i = 1, n do
				local k = i % n + 1
				linesUsed = linesUsed + 1
				local line = Pool(ov.lines, linesUsed, function()
					local l = f:CreateLine(nil, 'ARTWORK', nil, 2)
					l:SetThickness(1.6)
					l:SetColorTexture(AREA[1], AREA[2], AREA[3], 0.85)
					return l
				end)
				line:SetStartPoint('TOPLEFT', f, sx[i], sy[i])
				line:SetEndPoint('TOPLEFT', f, sx[k], sy[k])
				line:Show()
			end
		end
		-- the spots of what it asks for
		for n, s in ipairs(g.spots) do
			if n > MOST_SPOTS then break end
			dotsUsed = dotsUsed + 1
			local t = Pool(ov.dots, dotsUsed, function()
				local tex = f:CreateTexture(nil, 'ARTWORK', nil, 3)
				tex:SetTexture(PLAIN)
				tex:SetSize(3, 3)
				return tex
			end)
			local x, y = At(s[1], s[2])
			t:ClearAllPoints()
			t:SetPoint('CENTER', f, 'TOPLEFT', x, y)
			t:SetVertexColor(INK[1], INK[2], INK[3], 0.9)
			t:Show()
		end
		-- where it is turned in, and where you are
		local function Put(region, wx, wy)
			local x, y = At(wx, wy)
			if x < 0 or x > w or y > 0 or y < -h then return false end
			region:ClearAllPoints()
			region:SetPoint('CENTER', f, 'TOPLEFT', x, y)
			region:Show()
			return true
		end
		if g.turnin then ov.turnin = Put(f.turnin, g.turnin[2], g.turnin[3]) end
		local px, py, here = Guides.Here()
		if px and here == g.map then ov.you = Put(f.you, px, py) end
	end
	for _, pool in ipairs(ov.tiles) do HideFrom(pool, pool.used) end
	HideFrom(ov.fills, fillsUsed)
	HideFrom(ov.lines, linesUsed)
	HideFrom(ov.dots, dotsUsed)
	ov.counts = { tiles = tilesUsed, fills = fillsUsed, lines = linesUsed, dots = dotsUsed }
	f.caption:SetText(ov.zone or '')
end

---------------------------------------------------------------------------
-- The portrait of what to slay
---------------------------------------------------------------------------
local facing = 0

local function DrawPortrait(d)
	local f, t = portrait, d.target
	f.model:Hide()
	f.wait = nil
	if t and t.npc then
		if f.npc ~= t.npc then
			f.npc = t.npc
			Ask(f.model.ClearModel, f.model)
			Ask(f.model.SetCreature, f.model, t.npc)
			f.wait = 0
		end
		Ask(f.model.SetFacing, f.model, facing)
		f.model:Show()
	else
		f.npc = nil
	end
	-- (until the model is there, or where there is none: a picture of what is asked for)
	local icon = 'Interface\\Icons\\INV_Misc_QuestionMark'
	if t and t.item then
		local item = rawget(_G, 'C_Item')
		icon = Ask(rawget(_G, 'GetItemIcon'), t.item) or (type(item) == 'table' and Ask(item.GetItemIconByID, t.item)) or icon
	elseif t and t.npc then
		icon = 'Interface\\Icons\\Ability_DualWield'
	elseif t and t.object then
		icon = 'Interface\\Icons\\INV_Misc_Gear_01'
	end
	f.icon:SetTexture(icon)
	local loaded = t and t.npc and f.loaded == t.npc
	Showing(f.icon, t ~= nil and not loaded)
	f.name:SetText(t and t.name or '')
	local under = ''
	if t and t.low then
		under = (t.high and t.high ~= t.low) and ('%s %d-%d'):format(Word('LEVEL', 'Level'), t.low, t.high) or ('%s %d'):format(Word('LEVEL', 'Level'), t.low)
	end
	if t and t.item and t.itemName then
		under = (under ~= '' and under .. '\n' or '') .. (t.rate and ('Drops %s (%d%%)'):format(t.itemName, floor(t.rate + 0.5)) or ('Drops %s'):format(t.itemName))
	end
	f.under:SetText(under)
	f.turnin:SetText(d.turnin and d.turnin.name and ('Hand in to %s'):format(d.turnin.name) or '')
	f:SetShown(t ~= nil)
end

-- (a model whose creature the game had not loaded yet is there a moment later, or never: its picture stays)
local function PortraitFrame(elapsed)
	local f = portrait
	if not (f and f:IsShown() and f.model:IsShown()) then return end
	if not Still() then
		facing = (facing + elapsed * SPIN) % (2 * pi)
		Ask(f.model.SetFacing, f.model, facing)
	end
	if f.wait then
		f.wait = f.wait + elapsed
		local id = Ask(f.model.GetModelFileID, f.model)
		if type(id) == 'number' and id > 0 then
			f.loaded = f.npc
			f.icon:Hide()
			f.wait = nil
		elseif f.wait > 3 then
			f.wait = nil
		end
	end
end

---------------------------------------------------------------------------
-- The rest of the right page
---------------------------------------------------------------------------
local function Text(i)
	local fs = texts[i]
	if not fs then
		fs = dchild:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
		fs:SetJustifyH('LEFT')
		texts[i] = fs
	end
	return fs
end

-- (what an item is, only the game's own tooltip can say)
local function PrizeEnter(self)
	local tip, it = rawget(_G, 'GameTooltip'), self.prize
	if not (tip and it) then return end
	tip:SetOwner(self, 'ANCHOR_RIGHT')
	local done
	if it.item and tip.SetItemByID then done = pcall(tip.SetItemByID, tip, it.item)
	elseif it.spell and tip.SetSpellByID then done = pcall(tip.SetSpellByID, tip, it.spell)
	elseif it.currency and tip.SetCurrencyByID then done = pcall(tip.SetCurrencyByID, tip, it.currency) end
	if not done then tip:SetText(it.name) end
	tip:Show()
end
local function PrizeLeave()
	local tip = rawget(_G, 'GameTooltip')
	if tip then tip:Hide() end
end

-- (Shift-click: the item or spell linked in chat, as the game's own rewards do)
local function PrizeClick(self)
	local it = self.prize
	if not it or not Ask(rawget(_G, 'IsModifiedClick'), 'CHATLINK') then return end
	local link
	if it.item then
		local _, l = Ask(rawget(_G, 'GetItemInfo'), it.item)
		link = l
	elseif it.spell then
		local spells = rawget(_G, 'C_Spell')
		link = type(spells) == 'table' and Ask(spells.GetSpellLink, it.spell) or Ask(rawget(_G, 'GetSpellLink'), it.spell)
	end
	if type(link) == 'string' then Ask(rawget(_G, 'HandleModifiedItemClick'), link) end
end

local function Prize(i, width)
	local b = prizes[i]
	if not b then
		b = CreateFrame('Button', nil, dchild)
		b.icon = b:CreateTexture(nil, 'ARTWORK')
		b.icon:SetSize(ICON, ICON)
		b.icon:SetPoint('LEFT', b, 'LEFT', 1, 0)
		b.edge = b:CreateTexture(nil, 'BORDER')
		b.edge:SetPoint('TOPLEFT', b.icon, 'TOPLEFT', -1, 1)
		b.edge:SetPoint('BOTTOMRIGHT', b.icon, 'BOTTOMRIGHT', 1, -1)
		b.edge:SetColorTexture(INK[1], INK[2], INK[3], 0.8)
		b.count = b:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
		b.count:SetPoint('BOTTOMRIGHT', b.icon, 'BOTTOMRIGHT', -1, 1)
		b.count:SetJustifyH('RIGHT')
		b.name = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		b.name:SetPoint('LEFT', b.icon, 'RIGHT', 5, 0)
		b.name:SetPoint('RIGHT', b, 'RIGHT', -2, 0)
		b.name:SetJustifyH('LEFT')
		b.lit = b:CreateTexture(nil, 'HIGHLIGHT')
		b.lit:SetAllPoints(b)
		b.lit:SetColorTexture(INK[1], INK[2], INK[3], 0.08)
		b:SetScript('OnEnter', PrizeEnter)
		b:SetScript('OnLeave', PrizeLeave)
		b:SetScript('OnClick', PrizeClick)
		prizes[i] = b
	end
	Font(b.name, 'GameFontHighlight', 'GameFontHighlight', 1.04)
	b:SetSize(width, Room(ICON) + 2)
	return b
end

-- What Abandon asks: the game's own question, naming the items the quest takes back.
local function Question(d)
	local names = {}
	Selected(d.id, function()
		Ask(log.SetAbandonQuest)
		for _, item in ipairs(Ask(log.GetAbandonQuestItems) or {}) do
			local name = Ask(rawget(_G, 'GetItemInfo'), item)
			if type(name) == 'string' then names[#names + 1] = name end
		end
	end)
	if #names > 0 then
		return Word('ABANDON_QUEST_CONFIRM_WITH_ITEMS', 'Abandon "%s"? The following items will be destroyed: %s'):format(d.title, table.concat(names, ', '))
	end
	return Word('ABANDON_QUEST_CONFIRM', 'Abandon "%s"?'):format(d.title)
end

local function Abandon(id)
	Selected(id, function()
		Ask(log.SetAbandonQuest)
		Ask(log.AbandonQuest)
	end)
	asking, picked = false, nil
	Marks.Changed('quests')
	Refresh()
end

-- The quest among those last read, and the others not done yet that are close by where it is done.
local function About(d)
	local mine, others
	for _, one in ipairs(quests) do if one.id == d.id then mine = one end end
	for _, one in ipairs(mine and mine.map and not mine.done and quests or {}) do
		if one ~= mine and one.map == mine.map and not one.done and not one.failed
			and (one.x - mine.x) ^ 2 + (one.y - mine.y) ^ 2 <= TOGETHER ^ 2 then
			others = others and others .. ', ' .. one.text or one.text
		end
	end
	return mine, others
end

-- What to do now, and how far that is, in one line.
local function Now(d, mine)
	if d.failed then return 'Failed: abandon it and take it again.' end
	local to = 'Hand it in'
	if d.done then
		if d.turnin and d.turnin.name then to = to .. ' to ' .. d.turnin.name end
	else
		to = nil
		for _, line in ipairs(d.lines) do if not line.done then to = to or line.text end end
	end
	local yards = mine and mine.yards
	local away = yards and mine.away or mine and mine.map and 'on another continent' or nil
	if to and away then return to .. ', ' .. away end
	return to or away or ''
end

local DETAIL_PARTS
local function DrawDetails()
	local d = type(picked) == 'number' and Gather(picked) or nil
	shown = d
	for _, part in ipairs(DETAIL_PARTS) do Showing(part, d ~= nil) end
	Showing(right.read, d ~= nil and ns.CanRead())
	local say = {}
	right.say = say
	Showing(emptyText, d == nil)
	if not d then
		asking = false
		askText:Hide()
		yesButton:Hide()
		noButton:Hide()
		return
	end
	head:SetText(d.title)
	Ink(head, INK)
	local status = d.failed and ('  |cff8c140f' .. Word('FAILED', 'Failed') .. '|r') or d.done and ('  |cff1f6114' .. Word('COMPLETE', 'Complete') .. '|r') or ''
	kinds:SetText(d.kinds .. status)
	local mine, others = About(d)
	right.now:SetText(Now(d, mine))
	DrawOverview(d)
	DrawPortrait(d)
	-- the rest, in the part that scrolls
	local width = dchild:GetWidth()
	local y, t, p = 2, 0, 0
	local function Put(text, font, fallback, colour, gap, line)
		say[#say + 1] = line and ns.LineSays(line) or text
		t = t + 1
		local fs = Text(t)
		-- (headings in the game's quest title font as it is; what is read at length a little larger)
		Font(fs, font, fallback, font == 'QuestTitleFont' and 1 or BODY)
		local tick = line and line.done and ns.TickRoom() or 0
		fs:SetWidth(width - 8 - tick - (line and ns.LineRoom() or 0))
		fs:SetWordWrap(true)
		fs:SetText(text)
		Ink(fs, colour)
		fs:ClearAllPoints()
		fs:SetPoint('TOPLEFT', dchild, 'TOPLEFT', 4 + tick, -y)
		fs:Show()
		ns.LineMarks(fs, dchild, line, 4)
		y = y + (tonumber(fs.GetStringHeight and fs:GetStringHeight()) or 14) + (gap or 4)
	end
	local function Prizes(items)
		local half = (width - 12) / 2
		for n, it in ipairs(items) do
			p = p + 1
			local b = Prize(p, half)
			b.prize = it
			b.icon:SetTexture(it.texture or 'Interface\\Icons\\INV_Misc_QuestionMark')
			if b.icon.SetDesaturated then b.icon:SetDesaturated(not it.usable) end
			b.count:SetText(it.count > 1 and tostring(it.count) or '')
			b.name:SetText(it.name)
			say[#say + 1] = it.count > 1 and it.count .. ' ' .. it.name or it.name
			local r, g, bl
			if it.quality and it.quality >= 2 then r, g, bl = Ask(rawget(_G, 'GetItemQualityColor'), it.quality) end
			Ink(b.name, not it.usable and INK_RED or type(r) == 'number' and OnPaper(r, g, bl) or INK)
			b:ClearAllPoints()
			b:SetPoint('TOPLEFT', dchild, 'TOPLEFT', 4 + ((n - 1) % 2) * (half + 4), -y)
			b:Show()
			if n % 2 == 0 or n == #items then y = y + Room(ICON) + 6 end
		end
		y = y + 2
	end
	if d.left and d.left > 0 then
		Put(Word('TIME_REMAINING', 'Time Remaining:') .. ' ' .. (Ask(rawget(_G, 'SecondsToTime'), d.left) or (floor(d.left / 60) .. ' min')),
			'QuestFontNormalSmall', 'GameFontHighlightSmall', INK_RED, 4)
	end
	Put(Word('QUEST_OBJECTIVES', 'Quest Objectives'), 'QuestTitleFont', 'GameFontNormal', RUBRIC)
	if d.aim and d.aim ~= '' then Put(d.aim, 'QuestFont', 'GameFontHighlight', INK, 6) end
	for _, line in ipairs(d.lines) do
		local done = line.done or d.done
		Put(done and line.text or '- ' .. line.text, 'QuestFontNormalSmall', 'GameFontHighlightSmall', INK_SOFT, 2, { text = line.text, done = done, middle = y + Room(7) })
	end
	if others then Put('Close by, worth doing with it: ' .. others, 'QuestFontNormalSmall', 'GameFontHighlightSmall', INK_GREEN, 2) end
	if d.cost > 0 then
		Put(Word('REQUIRED_MONEY', 'Required Money:') .. ' ' .. Money(d.cost), 'QuestFontNormalSmall', 'GameFontHighlightSmall',
			d.cost > (tonumber(Ask(rawget(_G, 'GetMoney'))) or 0) and INK_RED or INK_SOFT, 2)
	end
	if d.text and d.text ~= '' then
		y = y + 8
		Put(Word('QUEST_DESCRIPTION', 'Description'), 'QuestTitleFont', 'GameFontNormal', RUBRIC)
		Put(d.text, 'QuestFont', 'GameFontHighlight', INK, 4)
	end
	if #d.choices + #d.items > 0 or (d.money or 0) > 0 or (d.xp or 0) > 0 or d.named then
		y = y + 8
		Put(Word('QUEST_REWARDS', 'Rewards'), 'QuestTitleFont', 'GameFontNormal', RUBRIC)
		if #d.choices > 0 then
			Put(Word('REWARD_CHOICES', 'You will be able to choose one of these rewards:'), 'QuestFontNormalSmall', 'GameFontHighlightSmall', INK_SOFT)
			Prizes(d.choices)
		end
		if #d.items > 0 or (d.money or 0) > 0 or d.named then
			Put(#d.choices > 0 and Word('REWARD_ITEMS', 'You will also receive:') or Word('REWARD_ITEMS_ONLY', 'You will receive:'),
				'QuestFontNormalSmall', 'GameFontHighlightSmall', INK_SOFT)
			Prizes(d.items)
			if (d.money or 0) > 0 then Put(Money(d.money), 'QuestFont', 'GameFontHighlight', INK) end
			if d.named then Put(Word('REWARD_TITLE', 'Title:') .. ' ' .. d.named, 'QuestFont', 'GameFontHighlight', INK) end
		end
		if (d.xp or 0) > 0 then Put(Word('EXPERIENCE_COLON', 'Experience:') .. ' ' .. tostring(d.xp), 'QuestFont', 'GameFontHighlight', INK) end
	end
	local leads = ns.QuestLeads and ns.QuestLeads(d.id)            -- (QuestPage.lua)
	if leads then
		y = y + 8
		Put('What It Leads To', 'QuestTitleFont', 'GameFontNormal', RUBRIC)
		Put(leads, 'QuestFont', 'GameFontHighlight', INK, 4)
	end
	for i = t + 1, #texts do
		texts[i]:Hide()
		ns.LineMarks(texts[i], dchild, nil, 4)
	end
	for i = p + 1, #prizes do
		prizes[i].prize = nil
		prizes[i]:Hide()
	end
	dchild:SetHeight(max(1, y))
	if dscroll.GetVerticalScrollRange and dscroll:GetVerticalScroll() > dscroll:GetVerticalScrollRange() then
		dscroll:SetVerticalScroll(dscroll:GetVerticalScrollRange())
	end
	-- the buttons: as the game's own quest log enables them
	local routed = ns.QuestChosen and ns.QuestChosen(d.id)
	routeButton:SetText(routed and 'Stop Routing' or 'Route To Quest')
	routeButton:SetEnabled(ns.QuestRoute ~= nil)
	mineButton:SetEnabled(type(MyRoute) == 'table' and MyRoute.Add ~= nil and not Ask(MyRoute.Has, MyRoute, 'quest', d.id))
	abandonButton:SetEnabled(Ask(log.CanAbandonQuest, d.id) ~= false)
	abandonButton:SetText(Coloured(ns.Get('globeBrass') ~= false and INK_RED or { 1, 0.45, 0.38 }, Word('ABANDON_QUEST_ABBREV', 'Abandon')))
	local watched = Watched(d.id)
	trackButton:SetText(watched and Word('UNTRACK_QUEST_ABBREV', 'Untrack') or Word('TRACK_QUEST_ABBREV', 'Track'))
	ButtonsFit()
	trackButton:SetEnabled(watched ~= nil)
	shareButton:SetEnabled((Ask(rawget(_G, 'IsInGroup')) and Ask(log.IsPushableQuest, d.id)) and true or false)
	if asking then askText:SetText(Question(d)) end
	for _, b in ipairs({ routeButton, mineButton, showButton, abandonButton, trackButton, shareButton }) do b:SetShown(not asking) end
	Showing(askText, asking)
	yesButton:SetShown(asking and true or false)
	noButton:SetShown(asking and true or false)
end

local function Draw()
	dirty, since = false, 0
	if not Shown() then return end
	DrawList()
	DrawDetails()
end

Refresh = function()
	dirty = true
	if Shown() then ns.Try('the quest log', Draw) end
end

---------------------------------------------------------------------------
-- The book
---------------------------------------------------------------------------
-- A leaf swinging over the spine: angle 0 lies over the right (its face up), pi over the left (its back
-- up). It narrows as it rises, its far edge a little taller (nearer you), and darker as it turns from
-- the light. x0: where the spine is; top: how far down the book it starts; width, height: the leaf's.
local function Swing(t, theta, face, back, x0, top, width, height)
	local c = cos(theta)
	local w = width * abs(c)
	if w < 1 then
		t:Hide()
		return
	end
	local k = height * 0.07 * sin(theta)
	local file = c >= 0 and face or back
	if t.file ~= file then
		t.file = file
		t:SetTexture(file)
	end
	t:ClearAllPoints()
	if c >= 0 then
		t:SetPoint('TOPLEFT', book, 'TOPLEFT', x0, -top)
		t:SetVertexOffset(1, 0, 0)
		t:SetVertexOffset(2, 0, 0)
		t:SetVertexOffset(3, 0, k)
		t:SetVertexOffset(4, 0, -k)
	else
		t:SetPoint('TOPRIGHT', book, 'TOPLEFT', x0, -top)
		t:SetVertexOffset(1, 0, k)
		t:SetVertexOffset(2, 0, -k)
		t:SetVertexOffset(3, 0, 0)
		t:SetVertexOffset(4, 0, 0)
	end
	t:SetSize(w, height)
	t.shade = 0.5 + 0.5 * abs(c)
	t:Show()
end

-- (how much a picture shows is in its colour's alpha alone: this client keeps one alpha for a picture)
local function Tint(t, b, a)
	t:SetVertexColor(b, b, b, a)
end

---------------------------------------------------------------------------
-- Depth: the shadows in and on the book
---------------------------------------------------------------------------
local depth = {}                      -- the fold at the spine, the pages' corners, the ribbon's shadow, the leaves'

local function Shadow(parent, file, layer, sub)
	local t = parent:CreateTexture(nil, layer, nil, sub)
	t:SetTexture(ART .. file)
	t:Show()
	return t
end

-- A soft shadow under a frame on the page: down and to the right of it (the light is at the upper left). Nine
-- pieces of the soft picture, its corners kept square and its sides stretched, so it is as soft along a long
-- side as a short one; they follow the frame's size, and show and hide with it.
local NINE = {
	-- { a corner of the frame, the offset's sign across and down, the picture's piece }, then the sides', the middle
	{ 'TOPLEFT', 'TOPLEFT', 0, 0, 0, 0.5, 0, 0.5 }, { 'TOPRIGHT', 'TOPRIGHT', 0, 0, 0.5, 1, 0, 0.5 },
	{ 'BOTTOMLEFT', 'BOTTOMLEFT', 0, 0, 0, 0.5, 0.5, 1 }, { 'BOTTOMRIGHT', 'BOTTOMRIGHT', 0, 0, 0.5, 1, 0.5, 1 },
}
local function Under(frame, spread, dx, dy, strength)
	local c = 2 * spread
	local L, R, T, B = -spread + dx, spread + dx, spread + dy, -spread + dy
	local out = {}
	local function Piece(u0, u1, v0, v1)
		local t = Shadow(frame, 'soft', 'BACKGROUND', -8)
		t:SetTexCoord(u0, u1, v0, v1)
		t:SetVertexColor(0, 0, 0, strength)
		out[#out + 1] = t
		return t
	end
	for _, n in ipairs(NINE) do
		local t = Piece(n[5], n[6], n[7], n[8])
		t:SetSize(c, c)
		t:SetPoint(n[1], frame, n[2], n[1]:find('LEFT') and L or R, n[1]:find('TOP') and T or B)
	end
	local a, b = 0.49, 0.51                               -- (one line of the picture, stretched along a side)
	local t = Piece(a, b, 0, 0.5)                         -- top
	t:SetPoint('TOPLEFT', frame, 'TOPLEFT', L + c, T)
	t:SetPoint('BOTTOMRIGHT', frame, 'TOPRIGHT', R - c, T - c)
	t = Piece(a, b, 0.5, 1)                               -- bottom
	t:SetPoint('TOPLEFT', frame, 'BOTTOMLEFT', L + c, B + c)
	t:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', R - c, B)
	t = Piece(0, 0.5, a, b)                               -- left
	t:SetPoint('TOPLEFT', frame, 'TOPLEFT', L, T - c)
	t:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMLEFT', L + c, B + c)
	t = Piece(0.5, 1, a, b)                               -- right
	t:SetPoint('TOPLEFT', frame, 'TOPRIGHT', R - c, T - c)
	t:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', R, B + c)
	t = Piece(a, b, a, b)                                 -- the middle
	t:SetPoint('TOPLEFT', frame, 'TOPLEFT', L + c, T - c)
	t:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', R - c, B + c)
	return out
end

-- The shadow a rising leaf throws on the page beside it: widest and darkest as it stands up, at its free edge.
-- theta, x0, top, width, height: the leaf's, as Swing has them.
local function Cast(t, theta, x0, top, width, height)
	local c, up = cos(theta), sin(theta)
	local reach = min(width * 0.3 * up, width * (1 - abs(c)))
	if reach < 1 or up < 0.02 then
		t:Hide()
		return
	end
	t:ClearAllPoints()
	if c >= 0 then
		t:SetPoint('TOPLEFT', book, 'TOPLEFT', x0 + width * c, -top)
		t:SetTexCoord(0, 1, 0, 1)
	else
		t:SetPoint('TOPRIGHT', book, 'TOPLEFT', x0 + width * c, -top)
		t:SetTexCoord(1, 0, 0, 1)
	end
	t:SetSize(reach, height)
	t:SetVertexColor(0, 0, 0, 0.45 * up)
	t:Show()
end

local function BuildDepth()
	-- the fold: each page darker into the spine, over the painted shade (it reads as a page curving down)
	depth.foldL = Shadow(book, 'gutter', 'BORDER', 2)
	depth.foldL:SetTexCoord(1, 0, 0, 1)
	depth.foldR = Shadow(book, 'gutter', 'BORDER', 2)
	-- the pages' corners a little darker: the light falls on their middle
	depth.cornersL = Shadow(book, 'vignette', 'BORDER', 1)
	depth.cornersR = Shadow(book, 'vignette', 'BORDER', 1)
	-- the leaves' shadows on the pages under them, as they turn
	depth.castCover = Shadow(lid, 'gutter', 'OVERLAY', 0)
	depth.castSheet = Shadow(lid, 'gutter', 'OVERLAY', 0)
	depth.castCover:Hide()
	depth.castSheet:Hide()
	-- the ribbon's shadow on the page it lies on
	depth.ribbon = Shadow(lid, 'ribbon', 'ARTWORK', -1)
	depth.ribbon:SetVertexColor(0, 0, 0, 0.4)
	depth.ribbon:SetPoint('TOPLEFT', ribbon, 'TOPLEFT', 2, -3)
	depth.ribbon:SetPoint('BOTTOMRIGHT', ribbon, 'BOTTOMRIGHT', 4, -5)
	-- the overview: lifted off the page on a soft shadow, its map's edges pressed in
	depth.overview = Under(overview, 7, 3, -4, 0.5)
	depth.press = Shadow(overview, 'press', 'ARTWORK', 0)
	depth.press:SetAllPoints(overview)
	depth.press:SetVertexColor(0, 0, 0, 0.35)
	-- (and a second line inside its edge, as a plate presses one into the paper)
	local plate = {}
	for i, at in ipairs({ { 'TOPLEFT', 4, -4, 'TOPRIGHT', -4, -4 }, { 'BOTTOMLEFT', 4, 4, 'BOTTOMRIGHT', -4, 4 },
		{ 'TOPLEFT', 4, -4, 'BOTTOMLEFT', 4, 4 }, { 'TOPRIGHT', -4, -4, 'BOTTOMRIGHT', -4, 4 } }) do
		local e = overview:CreateTexture(nil, 'OVERLAY')
		e:SetTexture(PLAIN)
		e:SetVertexColor(INK[1], INK[2], INK[3], 0.3)
		e:SetPoint(at[1], overview, at[1], at[2], at[3])
		e:SetPoint(at[4], overview, at[4], at[5], at[6])
		if i <= 2 then e:SetHeight(1) else e:SetWidth(1) end
		plate[i] = e
	end
	depth.plate = plate
	-- the portrait: its ring lifted on a round shadow, what is in it sunk in a well
	depth.ring = Shadow(portrait, 'round', 'BACKGROUND', -8)
	depth.ring:SetPoint('CENTER', portrait.ring, 'CENTER', 3, -4)
	depth.ring:SetVertexColor(0, 0, 0, 0.55)
	depth.well = Shadow(portrait.over, 'well', 'ARTWORK', 0)
	depth.well:SetPoint('CENTER', portrait.ring, 'CENTER', 0, 0)
	depth.well:SetVertexColor(0, 0, 0, 0.7)
	-- each button on a little shadow of its own
	depth.buttons = {}
	for _, b in ipairs({ routeButton, mineButton, showButton, abandonButton, trackButton, shareButton, yesButton, noButton }) do
		depth.buttons[#depth.buttons + 1] = Under(b, 4, 2, -3, 0.5)
	end
end

-- The shadows laid out for the book's size (Layout's).
local function DepthLayout(W, rim, pw, ph, ring)
	depth.foldL:SetSize(pw * 0.2, ph)
	depth.foldL:SetPoint('TOPRIGHT', book, 'TOPLEFT', W / 2, -rim)
	depth.foldR:SetSize(pw * 0.2, ph)
	depth.foldR:SetPoint('TOPLEFT', book, 'TOPLEFT', W / 2, -rim)
	depth.cornersL:SetAllPoints(pageL)
	depth.cornersR:SetAllPoints(pageR)
	depth.ring:SetSize(ring * 1.12, ring * 1.12)
	depth.well:SetSize(ring, ring)
end

-- The shadows as the book stands (Pose's): land, the cover's lying on the left; theta and turn, the leaves'.
local function DepthPose(W, H, rim, land, theta)
	depth.foldL:SetVertexColor(0, 0, 0, 0.38 * land)
	depth.foldR:SetVertexColor(0, 0, 0, 0.38)
	depth.cornersL:SetVertexColor(0, 0, 0, 0.22 * land)
	depth.cornersR:SetVertexColor(0, 0, 0, 0.22)
	depth.ribbon:SetShown(land > 0.5)
	if land < 1 and theta > 0 then Cast(depth.castCover, theta, W / 2, 0, W / 2, H) else depth.castCover:Hide() end
	if turn < 1 then
		Cast(depth.castSheet, pi * Smooth(turn), W / 2, rim, W / 2 - rim, H - 2 * rim)
	else
		depth.castSheet:Hide()
	end
end

-- The book as it stands at this moment of its opening (phase: 0 shut, 1 open) and of a page's turning.
local function Pose()
	local W, H = laid.W, laid.H
	if not W then return end
	local rim = W * RIM
	local p = phase
	local fade = Smooth(p / 0.15)
	local theta = pi * Smooth((p - 0.12) / 0.58)
	local land = Smooth((p - 0.68) / 0.1)
	-- (shut, the cover is in the middle of the picture; it slides left as it opens, as a book opened in the hand)
	book:ClearAllPoints()
	book:SetPoint('CENTER', dim, 'CENTER', -(W / 4) * (1 - Smooth(theta / pi)), 0)
	book:SetAlpha(fade)
	dim.shade:SetVertexColor(0, 0, 0, DIM * fade)
	-- the cover swinging over, its inside landing where the left board and page lie
	if land < 1 then
		Swing(cover, theta, ART .. 'cover', ART .. 'cover_in', W / 2, 0, W / 2, H)
		Tint(cover, cover.shade or 1, 1 - land)
	else
		cover:Hide()
	end
	Tint(boardL, 1, land)
	Tint(pageL, 1, land)
	left:SetAlpha(Smooth((p - 0.72) / 0.2))
	ribbon:SetShown(land > 0.5)
	-- the right page: its words come as the cover lifts, and again as a page turns over them
	local words = Smooth((p - 0.4) / 0.3)
	if turn < 1 then
		Swing(sheet, pi * Smooth(turn), ART .. 'page_r', ART .. 'page_l', W / 2, rim, W / 2 - rim, H - 2 * rim)
		Tint(sheet, sheet.shade or 1, 1)
		words = words * Smooth((turn - 0.15) / 0.5)
	else
		sheet:Hide()
	end
	right:SetAlpha(words)
	closeButton:SetShown(p > 0.9)
	DepthPose(W, H, rim, land, theta)
end

-- The book laid out for the picture's size now: as large as fits, two pages of 3:4. True when it changed.
local function Layout()
	local _, view = G.Frames()
	local vw, vh = view:GetWidth(), view:GetHeight()
	local W = floor(min(vw * FILLS, vh * FILLS * ASPECT))
	local H = floor(W / ASPECT)
	if laid.W == W and laid.H == H then return false end
	laid.W, laid.H = W, H
	-- (the lines at the pages' heads, by the size of their words)
	rule:SetPoint('TOPLEFT', left, 'TOPLEFT', 0, -Room(26))
	rule:SetPoint('TOPRIGHT', left, 'TOPRIGHT', 0, -Room(26))
	scroll:SetPoint('TOPLEFT', left, 'TOPLEFT', 0, -Room(32))
	scroll:SetPoint('BOTTOMRIGHT', left, 'BOTTOMRIGHT', -20, ns.PageFootHigh() + 2)
	kinds:SetPoint('TOPLEFT', right, 'TOPLEFT', 0, -Room(26))
	local rim = W * RIM
	local pw, ph = W / 2 - rim, H - 2 * rim
	book:SetSize(W, H)
	shadow:ClearAllPoints()
	shadow:SetPoint('TOPLEFT', book, 'TOPLEFT', -W * 0.02, H * 0.01)
	shadow:SetPoint('BOTTOMRIGHT', book, 'BOTTOMRIGHT', W * 0.035, -H * 0.05)
	boardL:SetSize(W / 2, H)
	boardR:SetSize(W / 2, H)
	pageL:SetSize(pw, ph)
	pageR:SetSize(pw, ph)
	pageL:SetPoint('TOPLEFT', book, 'TOPLEFT', rim, -rim)
	pageR:SetPoint('TOPLEFT', book, 'TOPLEFT', W / 2, -rim)
	-- (the words keep off the pages' edges, and further off the spine, where the page curves down)
	local outer, spine, top, foot = pw * 0.09, pw * 0.08, ph * 0.065, ph * 0.06
	local lw, lh = pw - outer - spine, ph - top - foot
	left:ClearAllPoints()
	left:SetPoint('TOPLEFT', book, 'TOPLEFT', rim + outer, -rim - top)
	left:SetSize(lw, lh)
	right:ClearAllPoints()
	right:SetPoint('TOPLEFT', book, 'TOPLEFT', W / 2 + spine, -rim - top)
	right:SetSize(lw, lh)
	-- (the ribbon lies in the fold of the right page, in the margin by the spine, clear of what is written)
	ribbon:ClearAllPoints()
	ribbon:SetSize(max(10, min(spine * 0.55, W * 0.02)), H * 0.3)
	ribbon:SetPoint('TOP', book, 'TOPLEFT', W / 2 + spine * 0.45, rim * 0.6)
	child:SetWidth(max(1, lw - 22))
	-- the right page: title, the line under it, the overview and the portrait side by side, then the rest
	head:SetWidth(lw)
	right.read:SetPoint('TOPRIGHT', right, 'TOPRIGHT', -2, -Room(24))
	right.read.text:SetText('Stop Reading')                    -- (the longer of the two)
	right.read:SetSize(ns.TextWide(right.read.text) + 4, Room(18))
	ns.QuestReadSays()
	kinds:SetWidth(lw - right.read:GetWidth() - 8)
	local ovW = floor(lw * 0.6)
	local ovH = floor(min(lh * 0.34, ovW * 0.72))
	overview:SetSize(ovW, ovH)
	right.now:SetPoint('TOPLEFT', right, 'TOPLEFT', 0, -Room(43))
	right.now:SetWidth(lw)
	overview:SetPoint('TOPLEFT', right, 'TOPLEFT', 0, -Room(66))
	local side = lw - ovW - 10
	portrait:SetSize(side, ovH)
	portrait:SetPoint('TOPLEFT', overview, 'TOPRIGHT', 10, 0)
	local ring = min(side, ovH * 0.72)
	portrait.ring:SetSize(ring, ring)
	-- (the ring's hole is three quarters of it across: the disc goes under its gold, the model's square stays inside it)
	portrait.disc:SetSize(ring * 0.8, ring * 0.8)
	portrait.icon:SetSize(ring * 0.55, ring * 0.55)
	portrait.model:SetSize(ring * 0.6, ring * 0.6)
	portrait.name:SetWidth(side)
	portrait.under:SetWidth(side)
	dscroll:ClearAllPoints()
	dscroll:SetPoint('TOPLEFT', overview, 'BOTTOMLEFT', 0, -Room(24))
	dscroll:SetPoint('BOTTOMRIGHT', right, 'BOTTOMRIGHT', -20, 2 * BUTTON_H + 22 + ns.PageFootHigh())
	dchild:SetWidth(max(1, lw - 22))
	local third = (lw - 8) / 3
	for _, b in ipairs({ routeButton, mineButton, showButton, abandonButton, trackButton, shareButton }) do b:SetSize(third, BUTTON_H) end
	yesButton:SetSize((lw - 4) / 2, BUTTON_H)
	noButton:SetSize((lw - 4) / 2, BUTTON_H)
	ButtonsFit()
	DepthLayout(W, rim, pw, ph, ring)
	return true
end

-- The left page's order, beside its count, and the right page's line of what to do now.
local function BuildLines()
	local b = CreateFrame('Button', nil, left)
	b.text = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	b.text:SetPoint('RIGHT', b, 'RIGHT', 0, 0)
	b:SetPoint('RIGHT', countText, 'LEFT', -12, 0)
	b:SetScript('OnClick', function()
		ns.Kept().questsByZone = not ByZone() or nil
		scroll:SetVerticalScroll(0)
		ns.TipOff()
		Refresh()
	end)
	b:SetScript('OnEnter', function(self)
		ns.Tip(self, 'ANCHOR_RIGHT', { name = ByZone() and 'By Zone' or 'By What To Do',
			lines = { ByZone() and "Under the zones' headings, as the game's quest log has them." or 'Ready to hand in first, then near you, then further away.' },
			does = { ByZone() and 'sort them by what to do, the nearest first' or 'sort them by zone' } })
	end)
	b:SetScript('OnLeave', ns.TipOff)
	left.order = b
	ns.Reach(b, 4)
	b = CreateFrame('Button', nil, right)
	b.text = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	b.text:SetPoint('RIGHT', b, 'RIGHT', 0, 0)
	b:SetScript('OnClick', function() ns.ReadAloud() end)
	b:SetScript('OnEnter', function(self)
		ns.Tip(self, 'ANCHOR_LEFT', { name = 'Read Aloud', lines = { "The game's voice reads this page to you." }, does = { ns.Reading() and 'stop' or 'read it' } })
	end)
	b:SetScript('OnLeave', ns.TipOff)
	right.read = b
	ns.Reach(b, 4)
	right.now = right:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	right.now:SetJustifyH('LEFT')
	right.now:SetWordWrap(false)
end

-- The right page's buttons, and Abandon's question (apart from Build: Lua keeps a function to 60 upvalues).
local function BuildButtons()
	-- its buttons: the globe's above, the game's own below (Abandon at the far end, in red), under a rule; each
	-- says what it does when pointed at, and why it cannot be pressed when it cannot
	local function ButtonTip(self)
		if not self.tip then return end
		local title, line = self.tip(self)
		ns.Tip(self, 'ANCHOR_TOP', { name = title, lines = { line } })
	end
	local function Button(text, click, tip)
		local b = CreateFrame('Button', nil, right, 'UIPanelButtonTemplate')
		b:SetSize(100, BUTTON_H)
		b:SetText(text)
		b:SetScript('OnClick', click)
		b.tip = tip
		if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
		b:SetScript('OnEnter', ButtonTip)
		b:SetScript('OnLeave', Leave)
		ns.GlobeFit(b, 'tab')
		return b
	end
	local function Quest() return shown and shown.id end
	local function Grey(self, why) if self.IsEnabled and not self:IsEnabled() then return why end end
	trackButton = Button('Track', function()
		local id = Quest()
		if not id then return end
		if Watched(id) then Ask(log.RemoveQuestWatch, id) else Ask(log.AddQuestWatch, id) end
		Refresh()
	end, function(self)
		if Watched(Quest()) then return 'Untrack Quest', 'Takes it out of the quest tracker.' end
		return 'Track Quest', Grey(self, 'This client cannot say what the quest tracker shows.') or 'Shows it in the quest tracker.'
	end)
	trackButton:SetPoint('BOTTOMLEFT', right, 'BOTTOMLEFT', 0, 0)
	shareButton = Button(Word('SHARE_QUEST_ABBREV', 'Share'), function() if Quest() then Share(Quest()) end end, function(self)
		local why = not Ask(rawget(_G, 'IsInGroup')) and 'You are not in a group.' or 'This quest cannot be shared.'
		return 'Share Quest', Grey(self, why) or 'Offers it to the others in your group.'
	end)
	shareButton:SetPoint('LEFT', trackButton, 'RIGHT', 4, 0)
	abandonButton = Button(Word('ABANDON_QUEST_ABBREV', 'Abandon'), function()
		asking = true
		Refresh()
	end, function(self) return 'Abandon Quest', Grey(self, 'This quest cannot be abandoned.') or 'Takes it out of your quest log. You are asked first.' end)
	abandonButton:SetPoint('BOTTOMRIGHT', right, 'BOTTOMRIGHT', 0, 0)
	routeButton = Button('Route To Quest', function()
		if Quest() and ns.QuestRoute then ns.QuestRoute(Quest()) end
		Refresh()
	end, function(self)
		if ns.QuestChosen and ns.QuestChosen(Quest()) then return 'Stop Routing', 'Your route goes back to what it followed before.' end
		return 'Route To Quest', Grey(self, 'Needs Routes (Thread).') or 'Your route leads to this quest: where its objectives are, or where it is turned in.'
	end)
	routeButton:SetPoint('BOTTOMLEFT', trackButton, 'TOPLEFT', 0, 6)
	showButton = Button('Show On Globe', function() if Quest() then ShowQuest(Quest()) end end,
		function() return 'Show On Globe', 'Closes the quest log and turns the globe to where this quest is done.' end)
	showButton:SetPoint('LEFT', routeButton, 'RIGHT', 4, 0)
	mineButton = Button('Add To My Route', function()
		local d = shown
		if d then AddStop('quest', d.id, d.title) end
		Refresh()
	end, function(self)
		local why = type(MyRoute) == 'table' and MyRoute.Add and 'This quest is already in My Route.' or 'Needs Routes (Thread).'
		return 'Add To My Route', Grey(self, why) or 'Adds it to My Route, the stops you set out yourself.'
	end)
	mineButton:SetPoint('LEFT', showButton, 'RIGHT', 4, 0)
	buttonRule = right:CreateTexture(nil, 'ARTWORK')
	buttonRule:SetTexture(PLAIN)
	buttonRule:SetVertexColor(RUBRIC[1], RUBRIC[2], RUBRIC[3], 0.5)
	buttonRule:SetHeight(1.2)
	buttonRule:SetPoint('BOTTOMLEFT', right, 'BOTTOMLEFT', 0, 2 * BUTTON_H + 14)
	buttonRule:SetPoint('BOTTOMRIGHT', right, 'BOTTOMRIGHT', 0, 2 * BUTTON_H + 14)
	-- Abandon asks first, on the page, where the buttons were
	askText = right:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
	askText:SetPoint('BOTTOMLEFT', right, 'BOTTOMLEFT', 0, BUTTON_H + 8)
	askText:SetPoint('RIGHT', right, 'RIGHT', 0, 0)
	askText:SetJustifyH('LEFT')
	askText:SetWordWrap(true)
	askText:Hide()
	yesButton = Button(Word('YES', 'Yes'), function() if Quest() then Abandon(Quest()) end end)
	yesButton:SetPoint('BOTTOMLEFT', right, 'BOTTOMLEFT', 0, 0)
	noButton = Button(Word('NO', 'No'), function()
		asking = false
		Refresh()
	end)
	noButton:SetPoint('LEFT', yesButton, 'RIGHT', 4, 0)
	yesButton:Hide()
	noButton:Hide()
end

local function Build()
	local window, view = ns.GlobeWindow()
	dim = CreateFrame('Frame', nil, window)
	dim:SetAllPoints(view)
	dim:SetFrameLevel((view:GetFrameLevel() or 1) + 40)
	dim:EnableMouse(true)
	if dim.EnableMouseWheel then dim:EnableMouseWheel(true) end
	dim:SetScript('OnMouseWheel', function() end)         -- (the globe behind is not zoomed)
	dim:SetScript('OnMouseUp', function() CloseBook() end)  -- (a click beside the book closes it)
	dim.shade = dim:CreateTexture(nil, 'BACKGROUND')
	dim.shade:SetAllPoints(dim)
	dim.shade:SetTexture(PLAIN)
	book = CreateFrame('Frame', nil, dim)
	book:SetFrameLevel(dim:GetFrameLevel() + 2)
	book:EnableMouse(true)
	if book.EnableMouseWheel then book:EnableMouseWheel(true) end
	-- (anything done to it while it opens or a page turns: it is there at once)
	local function Hurry() if target == 1 then phase, turn = 1, 1 end end
	book:SetScript('OnMouseWheel', Hurry)
	book:SetScript('OnMouseUp', function(_, mouse) if mouse == 'RightButton' then CloseBook() else Hurry() end end)
	shadow = book:CreateTexture(nil, 'BACKGROUND', nil, -2)
	shadow:SetTexture(ART .. 'shadow')
	boardL = book:CreateTexture(nil, 'BACKGROUND', nil, 0)
	boardL:SetTexture(ART .. 'boards')
	boardL:SetTexCoord(0, 0.5, 0, 1)
	boardL:SetPoint('TOPLEFT', book, 'TOPLEFT', 0, 0)
	boardR = book:CreateTexture(nil, 'BACKGROUND', nil, 0)
	boardR:SetTexture(ART .. 'boards')
	boardR:SetTexCoord(0.5, 1, 0, 1)
	boardR:SetPoint('TOPRIGHT', book, 'TOPRIGHT', 0, 0)
	pageL = book:CreateTexture(nil, 'BORDER')
	pageL:SetTexture(ART .. 'page_l')
	pageR = book:CreateTexture(nil, 'BORDER')
	pageR:SetTexture(ART .. 'page_r')
	-- the left page
	left = CreateFrame('Frame', nil, book)
	title = left:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
	title:SetPoint('TOPLEFT', left, 'TOPLEFT', 4, 0)
	title:SetText('Quest Log')
	countText = left:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	countText:SetPoint('TOPRIGHT', left, 'TOPRIGHT', -4, -4)
	countText:SetJustifyH('RIGHT')
	rule = left:CreateTexture(nil, 'ARTWORK')
	rule:SetTexture(PLAIN)
	rule:SetVertexColor(INK[1], INK[2], INK[3], 0.45)
	rule:SetHeight(1)
	scroll = CreateFrame('ScrollFrame', nil, left, 'UIPanelScrollFrameTemplate')
	child = CreateFrame('Frame', nil, scroll)
	child:SetSize(200, 1)
	scroll:SetScrollChild(child)
	ns.GlobeFit(scroll, 'scroll')
	left.foot = ns.PageFoot(scroll, function(foot)
		local n = 0
		for _, r in ipairs(rows) do
			if r:IsShown() and r.row and (r.row.kind == 'quest' or r.row.kind == 'stop') and r.top + r.high > foot + 2 then n = n + 1 end
		end
		return n > 0 and ('%d more below'):format(n) or nil
	end)
	-- the right page
	right = CreateFrame('Frame', nil, book)
	head = right:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
	head:SetPoint('TOPLEFT', right, 'TOPLEFT', 0, 0)
	head:SetJustifyH('LEFT')
	head:SetWordWrap(false)
	kinds = right:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	kinds:SetJustifyH('LEFT')
	kinds:SetWordWrap(false)
	emptyText = right:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
	emptyText:SetPoint('CENTER', right, 'CENTER', 0, 0)
	emptyText:SetText('Select a quest.')
	-- its overview
	overview = CreateFrame('Button', nil, right)
	if overview.SetClipsChildren then overview:SetClipsChildren(true) end
	if overview.RegisterForClicks then overview:RegisterForClicks('LeftButtonUp') end
	overview.paper = overview:CreateTexture(nil, 'BACKGROUND', nil, 0)
	overview.paper:SetAllPoints(overview)
	overview.paper:SetTexture(PLAIN)
	overview.paper:SetVertexColor(0.55, 0.42, 0.25, 0.16)
	for i, side in ipairs({ { 'TOPLEFT', 'TOPRIGHT' }, { 'BOTTOMLEFT', 'BOTTOMRIGHT' }, { 'TOPLEFT', 'BOTTOMLEFT' }, { 'TOPRIGHT', 'BOTTOMRIGHT' } }) do
		local e = overview:CreateTexture(nil, 'OVERLAY')
		e:SetTexture(PLAIN)
		e:SetVertexColor(INK[1], INK[2], INK[3], 0.85)
		e:SetPoint(side[1], overview, side[1], 0, 0)
		e:SetPoint(side[2], overview, side[2], 0, 0)
		if i <= 2 then e:SetHeight(1.5) else e:SetWidth(1.5) end
	end
	overview.none = overview:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	overview.none:SetPoint('CENTER', overview, 'CENTER', 0, 0)
	overview.none:SetText('No map for this quest.')
	overview.turnin = overview:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
	overview.turnin:SetText('?')
	overview.you = overview:CreateTexture(nil, 'OVERLAY')
	overview.you:SetTexture(PLAIN)
	overview.you:SetSize(6, 6)
	overview.you:SetVertexColor(INK_RED[1], INK_RED[2], INK_RED[3], 1)
	overview.caption = right:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	overview.caption:SetPoint('TOPLEFT', overview, 'BOTTOMLEFT', 0, -3)
	overview:SetScript('OnClick', function() if shown and ov.region then ShowQuest(shown.id) end end)
	overview:SetScript('OnEnter', function(self)
		ns.Tip(self, 'ANCHOR_RIGHT', { name = ov.zone or 'Show On Globe', does = { 'close the quest log and show it on the globe' },
			lines = { ov.turnin and '|cffdb9e0d?|r  Where it is turned in' or '', ov.you and '|cffc02010*|r  Where you are' or '' } })
	end)
	overview:SetScript('OnLeave', Leave)
	-- its portrait
	portrait = CreateFrame('Frame', nil, right)
	portrait.disc = portrait:CreateTexture(nil, 'BACKGROUND')
	portrait.disc:SetTexture(PLAIN)
	portrait.disc:SetVertexColor(0.25, 0.17, 0.10, 0.55)
	portrait.disc:SetPoint('TOP', portrait, 'TOP', 0, -4)
	portrait.icon = portrait:CreateTexture(nil, 'BORDER')
	portrait.icon:SetPoint('CENTER', portrait.disc, 'CENTER', 0, 0)
	if portrait.CreateMaskTexture then
		local mask = portrait:CreateMaskTexture()
		mask:SetTexture(ROUND_MASK)
		mask:SetAllPoints(portrait.disc)
		if portrait.disc.AddMaskTexture then portrait.disc:AddMaskTexture(mask) end
		-- (the icon's own: the disc's is larger than the icon, and leaves its corners square)
		local round = portrait:CreateMaskTexture()
		round:SetTexture(ROUND_MASK)
		round:SetAllPoints(portrait.icon)
		if portrait.icon.AddMaskTexture then portrait.icon:AddMaskTexture(round) end
	end
	portrait.model = CreateFrame('PlayerModel', nil, portrait)
	portrait.model:SetPoint('CENTER', portrait.disc, 'CENTER', 0, 0)
	local over = CreateFrame('Frame', nil, portrait)
	over:SetAllPoints(portrait)
	portrait.over = over
	over:SetFrameLevel((portrait.model:GetFrameLevel() or 1) + 2)
	portrait.ring = over:CreateTexture(nil, 'OVERLAY')
	portrait.ring:SetTexture(ART .. 'ring')
	portrait.ring:SetPoint('CENTER', portrait.disc, 'CENTER', 0, 0)
	portrait.name = over:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	portrait.name:SetPoint('TOP', portrait.ring, 'BOTTOM', 0, -1)
	portrait.name:SetJustifyH('CENTER')
	portrait.under = over:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	portrait.under:SetPoint('TOP', portrait.name, 'BOTTOM', 0, -1)
	portrait.under:SetJustifyH('CENTER')
	portrait.turnin = right:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	portrait.turnin:SetPoint('TOPRIGHT', overview, 'BOTTOMRIGHT', 0, -3)
	portrait.turnin:SetPoint('RIGHT', right, 'RIGHT', -2, 0)
	portrait.turnin:SetJustifyH('RIGHT')
	-- its words, that scroll
	dscroll = CreateFrame('ScrollFrame', nil, right, 'UIPanelScrollFrameTemplate')
	dchild = CreateFrame('Frame', nil, dscroll)
	dchild:SetSize(200, 1)
	dscroll:SetScrollChild(dchild)
	ns.GlobeFit(dscroll, 'scroll')
	right.foot = ns.PageFoot(dscroll, function() end)
	BuildButtons()
	BuildLines()
	DETAIL_PARTS = { head, kinds, right.now, overview, overview.caption, portrait, portrait.turnin, dscroll, routeButton, mineButton, showButton,
		abandonButton, trackButton, shareButton, buttonRule }
	-- the ribbon, and the leaves that turn: over the pages
	lid = CreateFrame('Frame', nil, book)
	lid:SetAllPoints(book)
	lid:SetFrameLevel(book:GetFrameLevel() + 30)
	ribbon = lid:CreateTexture(nil, 'ARTWORK')
	ribbon:SetTexture(ART .. 'ribbon')
	cover = lid:CreateTexture(nil, 'OVERLAY', nil, 1)
	sheet = lid:CreateTexture(nil, 'OVERLAY', nil, 2)
	for _, t in ipairs({ cover, sheet }) do
		if t.SetSnapToPixelGrid then
			t:SetSnapToPixelGrid(false)
			t:SetTexelSnappingBias(0)
		end
	end
	closeButton = CreateFrame('Button', nil, lid, 'UIPanelCloseButton')
	closeButton:SetPoint('TOPRIGHT', book, 'TOPRIGHT', 2, 2)
	closeButton:SetScript('OnClick', function() CloseBook() end)
	ns.GlobeFit(closeButton, 'knob')
	BuildDepth()
	dim:Hide()
end

-- The words' sizes and ink, again where Text Size or Bolder Text has changed (what is written anew at each
-- drawing is set there).
local function Inks()
	Font(title, 'QuestTitleFont', 'GameFontNormalLarge')
	Font(head, 'QuestTitleFont', 'GameFontNormalLarge', 1.15)
	Font(kinds, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Font(overview.turnin, 'GameFontNormalHuge', 'GameFontNormalLarge')
	Font(overview.caption, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Font(portrait.name, 'GameFontNormal', 'GameFontNormal', 1.05)
	Font(portrait.under, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.08)
	Font(portrait.turnin, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Font(countText, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Font(left.order.text, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Font(right.now, 'GameFontNormal', 'GameFontNormal', 1.0)
	Ink(left.order.text, RUBRIC)
	Font(right.read.text, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Ink(right.read.text, RUBRIC)
	Ink(right.now, INK)
	Font(emptyText, 'GameFontHighlight', 'GameFontHighlight', 1.04)
	Font(overview.none, 'GameFontHighlightSmall', 'GameFontHighlightSmall', 1.1)
	Font(askText, 'GameFontHighlight', 'GameFontHighlight', 1.04)
	Ink(title, RUBRIC)
	Ink(countText, INK_SOFT)
	Ink(kinds, INK_SOFT)
	Ink(emptyText, INK_FADED)
	Ink(overview.none, INK_FADED)
	Ink(overview.caption, INK_SOFT)
	Ink(portrait.name, INK)
	Ink(portrait.under, INK_SOFT)
	Ink(portrait.turnin, INK_SOFT)
	Ink(askText, INK_RED)
	overview.turnin:SetTextColor(TURNIN[1], TURNIN[2], TURNIN[3])
	-- (yellow on paper: read by the dark line round it)
	local file, size = overview.turnin:GetFont()
	if file then overview.turnin:SetFont(file, size, 'OUTLINE') end
end

-- The button of the open book that keys or a gamepad have lit, or none.
local function Light(b)
	if book.lit == b then return end
	if book.lit then
		ns.ButtonLit(book.lit, false)
		ns.TipOff()
	end
	book.lit = b
	if b then ns.ButtonLit(b, true) end
end

---------------------------------------------------------------------------
-- Opening and closing
---------------------------------------------------------------------------
-- The book as the setting says: opening, or shutting. The globe's picture keeps its whole size.
local function Apply()
	local window = ns.GlobeWindow()
	if not window then return end
	if not dim then
		Build()
		Inks()
	end
	ns.GlobeSide(0)
	local on = ns.Get('globeQuestLog') and true or false
	if on then
		if not dim:IsShown() then
			phase, turn = 0, 1
			-- (opened with nothing selected: the quest picked out on the globe, or the first of the list)
			if picked == nil or (type(picked) == 'number' and not Ask(log.GetLogIndexForQuestID, picked)) then
				picked = ns.QuestPicked and ns.QuestPicked() or nil
				if not (picked and Ask(log.GetLogIndexForQuestID, picked)) then
					picked = nil
					for _, row in ipairs(Read()) do
						if row.kind == 'quest' then
							picked = row.id
							break
						end
					end
				end
			end
			Marks.Changed('quests')
		end
		target = 1
		dim:EnableMouse(true)
		book:EnableMouse(true)
		dim:Show()
		laid.W = nil
		Layout()
		if Still() then phase = 1 end
		Pose()
		Refresh()
	elseif dim:IsShown() then
		target, asking = 0, false
		Light(nil)
		dim:EnableMouse(false)              -- (while it shuts, the globe can be used already)
		book:EnableMouse(false)
		if Still() then
			phase = 0
			dim:Hide()
		end
		Marks.Changed('quests')
	end
end

CloseBook = function()
	if ns.Get('globeQuestLog') then ns.Set('globeQuestLog', false) end
end

-- Step Out (Globe.lua): the book shuts first; false when it was not open.
function ns.QuestLogClose()
	if not Open() then return false end
	CloseBook()
	return true
end

-- A quest selected for the right page: the page turns to it (the book opens, at it, when it is shut).
Select = function(id)
	if type(id) ~= 'number' or not Ask(log.GetLogIndexForQuestID, id) then return false end
	if picked ~= id then
		picked = id
		Marks.Changed('quests')
		-- (one after another in haste: the page is there at once, not turning anew each time)
		if Open() then turn = (turn >= 1 and phase >= 1 and not Still()) and 0 or 1 end
		if dscroll then dscroll:SetVerticalScroll(0) end
	end
	asking = false
	if ns.Get('globeQuestLog') then Apply() else ns.Set('globeQuestLog', true) end      -- (either lays it anew)
	return true
end

-- Opens a quest's details in the journal (a click on its area on the globe: QuestAreas.lua).
function ns.QuestDetails(id) return Select(id) end

-- For the voice (Aloud.lua): the quest whose page is open; its number and its words, in short or the whole page;
-- and what the button beside them does now.
function ns.QuestPageId() return Open() and shown and shown.id or nil end
function ns.QuestWords(all)
	if not (Open() and shown) then return nil end
	local out = { head:GetText() or '', kinds:GetText() or '', right.now:GetText() or '' }
	for _, words in ipairs(all and right.say or {}) do out[#out + 1] = words end
	return shown.id, ns.Sentences(out)
end
function ns.QuestReadSays()
	if right and right.read then right.read.text:SetText(ns.Reading() and 'Stop Reading' or 'Read Aloud') end
end

---------------------------------------------------------------------------
-- When it is drawn again
---------------------------------------------------------------------------
local button
ns.GlobeOn('show', function()
	button = button or ns.GlobeButton('questlog', 'Quest Log', function() ns.Set('globeQuestLog', not ns.Get('globeQuestLog')) end,
		'Your quests as a book: read one, see where it is done, and be led there.', 'QUESTLOG')
	Apply()
end)
-- (the globe's window closing shuts the book: it does not open by itself the next time)
ns.GlobeOn('hide', function()
	if ns.Get('globeQuestLog') then ns.Set('globeQuestLog', false) end
	if dim then
		phase, target = 0, 0
		dim:Hide()
	end
end)
ns.OnSetting(function(key)
	if key == 'globeQuestLog' then Apply() end
	if (key == 'globeBold' or key == 'globeTextSize') and dim then
		dirty, laid.W = true, nil
		Inks()
	end
end)
ns.GlobeOn('frame', function(elapsed)
	if not Shown() then return end
	elapsed = elapsed or 0
	if Layout() then dirty = true end
	-- (the book opening or shutting, and a page turning)
	if phase ~= target then
		if target > phase then phase = min(1, phase + elapsed / OPEN) else phase = max(0, phase - elapsed / CLOSE) end
	end
	if turn < 1 then turn = min(1, turn + elapsed / TURN) end
	Pose()
	if phase <= 0 and target == 0 then
		dim:Hide()
		return
	end
	PortraitFrame(elapsed)
	since = since + elapsed
	if dirty or since >= EVERY then ns.Try('the quest log', Draw) end
end)
local function Stale() dirty = true end
for _, event in ipairs({ 'QUEST_LOG_UPDATE', 'QUEST_WATCH_LIST_CHANGED', 'SUPER_TRACKING_CHANGED', 'QUEST_ACCEPTED', 'QUEST_REMOVED',
	'QUEST_TURNED_IN', 'UNIT_QUEST_LOG_CHANGED', 'PLAYER_LEVEL_UP', 'GROUP_ROSTER_UPDATE' }) do
	Marks.On(event, Stale)
end
if type(Choice) == 'table' and Choice.OnChange then Choice:OnChange(Stale) end
if type(Following) == 'table' and Following.OnChange then Following:OnChange(Stale) end

-- The next quest of the list, `by` 1 on or -1 back (from the last one the first again): in the open book its page
-- turns to it, else the globe is turned to it. (stop, far: as ns.HereStep has them)
local function Turn(by, stop, far)
	local ids, at = {}, nil
	for _, row in ipairs(Read()) do
		if row.kind == 'quest' then
			ids[#ids + 1] = row.id
			if row.id == picked then at = #ids end
		end
	end
	if #ids == 0 then return ns.Say('No quests.') end
	local to = at and at + by or by > 0 and 1 or #ids
	if far == 'end' then
		to = by > 0 and #ids or 1
	elseif far then
		local r = rows[1]
		to = max(1, min(#ids, (at or 0) + by * max(1, floor(scroll and r and r.high and scroll:GetHeight() / r.high or 5) - 2)))
	elseif stop then
		to = max(1, min(#ids, to))
	end
	local id = ids[(to - 1) % #ids + 1]
	if not Open() then return ShowQuest(id) end
	Select(id)
	-- (its line in view in the list)
	for _, r in ipairs(rows) do
		if r:IsShown() and r.row and r.row.id == id and r.top then
			local at, room = scroll:GetVerticalScroll(), scroll:GetHeight()
			if r.top < at then scroll:SetVerticalScroll(r.top) elseif r.top + r.high > at + room then scroll:SetVerticalScroll(r.top + r.high - room) end
		end
	end
end

-- The open book by keys or a gamepad (Lists.lua): up and down turn from quest to quest, left and right go along the
-- page's buttons (and the list's order), and 'press' presses the one that is lit, Show On Globe first.
function ns.QuestStep(what, held, far)
	if far or what == 'up' or what == 'down' then
		Turn(far and far[1] or what == 'down' and 1 or -1, held, far and far[2])
		return true
	end
	local all = asking and { noButton, yesButton } or shown and { showButton, routeButton, mineButton, trackButton, shareButton, abandonButton, left.order } or { left.order }
	if shown and not asking and right.read:IsShown() then table.insert(all, #all, right.read) end
	local at
	for i, b in ipairs(all) do if b == book.lit then at = i end end
	if what == 'press' then
		local b = all[at or 1]
		Light(b)
		if not b.IsEnabled or b:IsEnabled() then b:GetScript('OnClick')(b) end
		if asking then Light(noButton) end
	else
		at = at and (at - 1 + (what == 'right' and 1 or -1)) % #all + 1 or what == 'right' and min(2, #all) or #all
		Light(all[at])
		local enter = all[at]:GetScript('OnEnter')
		if enter then enter(all[at]) end
	end
	return true
end
-- What the first button (Enter) presses in the open book: the lit button's words.
function ns.QuestLit()
	local b = book.lit or asking and noButton or shown and showButton or left.order
	return b == left.order and 'Change the order' or b == right.read and b.text:GetText() or b.GetText and b:GetText() or nil
end
-- The page scrolled while a stick or key is held (Globe.lua's Update): up by so many seconds of it.
function ns.QuestPull(z)
	if dscroll then dscroll:SetVerticalScroll(max(0, min(dscroll:GetVerticalScrollRange(), dscroll:GetVerticalScroll() - z * PULL))) end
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
	local out = { dim = dim, book = book, button = button, scroll = scroll, child = child, shown = Shown(), open = Open(),
		phase = phase, turn = turn, picked = picked, count = countText and countText.text, rows = {},
		detail = Open() and shown and shown.id or nil, asking = asking or false, texts = {}, prizes = {},
		title = head and head:IsShown() and head.text or nil, order = left and left.order, now = right and right.now:IsShown() and right.now.text or nil, kinds = kinds and kinds:IsShown() and kinds.text or nil,
		empty = emptyText and emptyText:IsShown() or false, ask = askText and askText:IsShown() and askText.text or nil,
		size = { laid.W, laid.H }, feet = left and { left.foot, right.foot }, dscroll = dscroll, depth = depth, cover = cover, sheet = sheet, left = left, right = right, boardL = boardL, pageL = pageL,
		overview = { frame = overview, zone = ov.zone, you = ov.you, turnin = ov.turnin, counts = ov.counts, region = ov.region,
			box = ov.box, none = overview and overview.none:IsShown() or false },
		portrait = portrait and { frame = portrait, shown = portrait:IsShown(), name = portrait.name.text, under = portrait.under.text,
			turnin = portrait.turnin.text, model = portrait.model, icon = portrait.icon, target = shown and shown.target } or nil,
		buttons = { close = closeButton, route = routeButton, mine = mineButton, show = showButton, abandon = abandonButton,
			track = trackButton, share = shareButton, yes = yesButton, no = noButton } }
	for _, r in ipairs(rows) do
		if not r:IsShown() then break end
		out.rows[#out.rows + 1] = { frame = r, kind = r.row and r.row.kind, text = r.row and r.row.kind == 'quest' and r.row.text or r.text.text, words = r.text.text, marks = r.text.marks, right = r.right.text, level = r.level.text,
			picked = r.back:IsShown(), routed = r.dot:IsShown(), id = r.row and (r.row.id or r.row.quest) }
	end
	for _, fs in ipairs(texts) do
		if fs:IsShown() then out.texts[#out.texts + 1] = fs.text end
	end
	for _, b in ipairs(prizes) do
		if b:IsShown() then out.prizes[#out.prizes + 1] = { frame = b, name = b.name.text, count = b.count.text, prize = b.prize } end
	end
	return out
end
