-- Globe (Thread): the quest log beside the globe.
--
-- A panel at the right of the window, as the world map's quest log sits beside its map (Show Quest
-- Log, off as it comes; the Quest Log button and key show and hide it):
--
--   your quests        under their headings, as the game's quest log has them: each with its level,
--                      its objectives, and Complete once it is done. A click opens the quest's details
--                      in the panel (below), turns the globe to where the quest is done and
--                      picks its mark out there; a right-click is a menu (Route To Quest, Quest
--                      Details, Track Quest, Share Quest, Add To My Route). A click on a heading folds it.
--   the journal list   under them, the stops of Dungeon Journal (Stitch)'s list while it runs (the
--                      dungeon quests to pick up and turn in, in the order it would take them). A click
--                      turns the globe to the stop; a right-click follows the list, or adds the quest
--                      to My Route.
--
-- The globe's picture is narrower while the panel shows (ns.GlobeSide). With keys, Next Quest picks
-- the quests in the list's order, one after another.
local ADDON, ns = ...
if not (ns.linked and ns.Marks and ns.GlobeSide) then return end
local G, Marks = ns.G, ns.Marks
local Base = ns.Base
local Guides, Choice, Following, MyRoute = Base.Guides, Base.Choice, Base.Following, Base.MyRoute

local WIDTH = 252                     -- the panel (points)
local RIGHT_ROOM = 64                 -- kept free at a line's right for its word there (Complete, Failed, Next)
local GAP = 4                         -- between the picture and the panel
local TOP = 24                        -- the panel's own title above its list
local ROW, LINE = 18, 14              -- a heading's, quest's or stop's row, and an objective's line
local INDENT = 10                     -- a quest under its heading; its objectives further in
local JOURNAL = 'fdj'                 -- Dungeon Journal (Stitch)'s reader, in the base's Guides
local AHEAD = 30                      -- how many of the journal's stops are read after the first
local EVERY = 3                       -- the journal's list is read again this often while the panel shows (seconds)
local TURN_TO = G.VIEW * 2.4          -- a quest shown from further out than this is zoomed in on, to here (as Quests.lua)
local GOLD = { 1, 0.82, 0 }
local GRAY = { 0.55, 0.55, 0.55 }

local function Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if ok then return a, b, c end
	return nil
end

local log = rawget(_G, 'C_QuestLog') or {}

local panel, scroll, child, title, countText, button
local rows = {}                       -- the rows made so far, used again for each drawing
local list = {}                       -- what the rows show now, in order
local folded = {}                     -- the headings folded (by their words), until you reload
local picked                          -- what was picked from the list: a quest's id, or a journal stop's key
local detail                          -- the quest whose details show in the panel, or nil: the list shows
local asking                          -- true while Abandon asks first
local dirty, since = true, 0

local function Shown() return panel ~= nil and panel:IsShown() end

-- The quest picked in the list, while it shows: Quests.lua draws its mark as it draws the one you route to.
function ns.QuestLogPicked()
	if Shown() and type(picked) == 'number' then return picked end
	return nil
end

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

local function Read()
	local out, count = {}, 0
	local heading, pending                -- (a heading is listed with the first quest under it)
	for i = 1, Ask(log.GetNumQuestLogEntries) or 0 do
		local info = Ask(log.GetInfo, i)
		if type(info) == 'table' then
			if info.isHeader then
				heading = type(info.title) == 'string' and info.title or 'Other'
				pending = { kind = 'heading', text = heading, key = 'h:' .. heading }
			elseif not info.isHidden and type(info.questID) == 'number' then
				count = count + 1
				if pending then
					out[#out + 1] = pending
					pending = nil
				end
				if not (heading and folded['h:' .. heading]) then
					local id = info.questID
					local done = Done(id)
					local name = type(info.title) == 'string' and info.title or Ask(log.GetTitleForQuestID, id) or ('Quest ' .. tostring(id))
					local lines = Objectives(id)
					out[#out + 1] = { kind = 'quest', id = id, key = id, text = name, level = Level(info), done = done,
						failed = Ask(log.IsFailed, id) and true or false, lines = lines }
					for _, line in ipairs(lines) do
						out[#out + 1] = { kind = 'line', id = id, key = id, text = line.text, done = line.done or done }
					end
				end
			end
		end
	end
	-- Dungeon Journal (Stitch)'s list, when its reader is there and has something to say
	local info = type(Guides) == 'table' and Guides.Read and Guides:Read(AHEAD, JOURNAL)
	if type(info) == 'table' and type(info.map) == 'number' then
		local name = type(info.guide) == 'string' and info.guide or type(info.reader) == 'string' and info.reader or 'Dungeon Journal'
		out[#out + 1] = { kind = 'heading', text = name, key = 'h:journal', journal = true }
		if not folded['h:journal'] then
			local steps = { info }
			for _, step in ipairs(type(info.ahead) == 'table' and info.ahead or {}) do steps[#steps + 1] = step end
			for n, step in ipairs(steps) do
				if type(step.map) == 'number' and type(step.x) == 'number' and type(step.y) == 'number' then
					local quest = tonumber(step.quest)
					out[#out + 1] = { kind = 'stop', text = StopWords(step), quest = quest, map = step.map, x = step.x, y = step.y,
						first = n == 1, key = ('s:%s:%d:%d'):format(tostring(quest or n), math.floor(step.x + 0.5), math.floor(step.y + 0.5)) }
				end
			end
		end
	end
	return out, count
end

---------------------------------------------------------------------------
-- What a click does
---------------------------------------------------------------------------
local Refresh
local DrawDetails, Swap, BuildDetails -- (a quest's details: below)

-- Turn the globe to a place (a continent's map number, world x, y); false when the globe has no such place.
local function TurnTo(map, x, y)
	local p = map and Marks.Where(map, x, y)
	if not p then return false end
	G.GlideTo(p, math.max(G.look.r, TURN_TO))
	return true
end

local function ShowQuest(id)
	picked = id
	Marks.Changed('quests')
	local map, x, y
	if Guides and Guides.QuestPlace then map, x, y = Guides.QuestPlace(id) end
	if not TurnTo(map, x, y) then ns.Print('The game shows no place on the map for this quest.') end
	Refresh()
end

local function ShowStop(row)
	picked = row.key
	Marks.Changed('quests')
	TurnTo(row.map, row.x, row.y)
	Refresh()
end

-- Opens a quest to read, in the panel (below).
local function Details(id)
	if ns.QuestDetails then ns.QuestDetails(id) end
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
	if not (index and type(push) == 'function' and pcall(push, index)) then ns.Print('The quest could not be shared on this client.') end
end

-- The My Route entry for a quest of your log or of the journal's list (kind 'quest' or the journal's
-- own), or nothing: My Route is not there, or the quest is in it already.
local function RouteEntry(root, kind, id, name)
	if not (type(MyRoute) == 'table' and MyRoute.Add and MyRoute.Has and id) then return end
	if kind ~= 'quest' and not (type(MyRoute.kinds) == 'table' and MyRoute.kinds[kind]) then return end
	if Ask(MyRoute.Has, MyRoute, kind, id) then return end
	root:CreateButton('Add To My Route', function()
		if not MyRoute:Add({ kind = kind, id = id }) then ns.Print(('"%s" is already in My Route.'):format(name)) end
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
		root:CreateButton('Quest Details', function() Details(id) end)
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
		if mouse == 'RightButton' then
			QuestMenu(list[self.quest] or row, self)
		else
			ShowQuest(row.id)
			if ns.QuestDetails then ns.QuestDetails(row.id) end
		end
	end
end

local function Enter(self)
	local row = self.row
	local tip = rawget(_G, 'GameTooltip')
	if not (row and tip) or row.kind == 'heading' then return end
	local quest = list[self.quest] or row
	tip:SetOwner(self, 'ANCHOR_LEFT')
	tip:SetText(quest.text)
	if quest.kind == 'quest' then
		for _, line in ipairs(quest.lines or {}) do
			tip:AddLine(line.done and ('|cff808080' .. line.text .. '|r') or line.text)
		end
		if quest.done then tip:AddLine('Ready to turn in') end
		tip:AddLine('|cff66c2ffClick for its details and to show it on the globe. Right-click for more.|r')
	else
		tip:AddLine('Dungeon Journal')
		tip:AddLine('|cff66c2ffClick to show it on the globe. Right-click to follow this list.|r')
	end
	tip:Show()
end

local function Leave()
	local tip = rawget(_G, 'GameTooltip')
	if tip then tip:Hide() end
end

---------------------------------------------------------------------------
-- The panel
---------------------------------------------------------------------------
local function Row(i)
	local r = rows[i]
	if r then return r end
	r = CreateFrame('Button', nil, child)
	if r.RegisterForClicks then r:RegisterForClicks('LeftButtonUp', 'RightButtonUp') end
	r.back = r:CreateTexture(nil, 'BACKGROUND')
	r.back:SetAllPoints(r)
	r.back:SetColorTexture(1, 0.82, 0, 0.16)
	r.back:Hide()
	r.lit = r:CreateTexture(nil, 'HIGHLIGHT')
	r.lit:SetAllPoints(r)
	r.lit:SetColorTexture(1, 1, 1, 0.08)
	r.dot = r:CreateTexture(nil, 'ARTWORK')
	r.dot:SetSize(6, 6)
	r.dot:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
	r.dot:SetPoint('LEFT', r, 'LEFT', 1, 0)
	r.dot:Hide()
	r.text = r:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	r.text:SetPoint('LEFT', r, 'LEFT', 9, 0)
	r.text:SetPoint('RIGHT', r, 'RIGHT', -RIGHT_ROOM, 0)
	r.text:SetJustifyH('LEFT')
	r.text:SetWordWrap(false)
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

-- (with Bolder Text a line is heavier by its own shadow, in its own colour: Globe.lua; else it has the game's)
local function Colour(fs, c)
	fs:SetTextColor(c[1], c[2], c[3])
	if not ns.TextBold(fs, c[1], c[2], c[3]) and fs.SetShadowColor and fs.SetShadowOffset then
		fs:SetShadowColor(0, 0, 0, 1)
		fs:SetShadowOffset(1, -1)
	end
end

-- The color the game writes a quest of this level in, for your level.
local function LevelColour(level)
	local get = rawget(_G, 'GetQuestDifficultyColor')
	local c = level and Ask(get, level)
	if type(c) == 'table' and c.r then return { c.r, c.g, c.b } end
	return GOLD
end

local function Draw()
	dirty, since = false, 0
	if not Shown() then return end
	local out, count = Read()
	list = out
	-- (a pick that is gone from the list is let go)
	local still = false
	for _, row in ipairs(out) do
		if row.key == picked and (row.kind == 'quest' or row.kind == 'stop') then still = true end
	end
	if picked ~= nil and picked == detail then still = true end
	if picked ~= nil and not still then
		picked = nil
		Marks.Changed('quests')
	end
	-- (a quest's details, while they show: Back is the list again)
	if detail and DrawDetails() then
		Swap(true)
		return
	end
	Swap(false)
	local routed = ns.QuestPicked and ns.QuestPicked()
	local following = FollowingList()
	local room = Ask(log.GetMaxNumQuestsCanAccept)
	countText:SetText(tonumber(room) and room > 0 and ('%d/%d'):format(count, room) or tostring(count))
	local y, quest = 0, nil
	for i, row in ipairs(out) do
		local r = Row(i)
		r.row = row
		if row.kind == 'quest' then quest = i end
		r.quest = (row.kind == 'quest' or row.kind == 'line') and quest or nil
		local h, indent = ROW, 0
		local text, right, colour = row.text, '', GOLD
		local font = 'GameFontNormal'
		if row.kind == 'heading' then
			text = (folded[row.key] and '+ ' or '- ') .. row.text
			colour = { 1, 0.92, 0.72 }
		elseif row.kind == 'quest' then
			indent = INDENT
			text = row.level and ('[%d] %s'):format(row.level, row.text) or row.text
			colour = LevelColour(row.level)
			if row.failed then
				right, colour = 'Failed', { 1, 0.2, 0.2 }
			elseif row.done then
				right = 'Complete'
			end
		elseif row.kind == 'line' then
			h, indent, font = LINE, INDENT * 2, 'GameFontHighlightSmall'
			colour = row.done and GRAY or { 0.9, 0.9, 0.9 }
			text = '- ' .. row.text
		else
			indent = INDENT
			colour = { 0.55, 0.95, 0.78 }
			right = row.first and 'Next' or ''
		end
		r.text:SetFontObject(font)
		r.text:SetText(text)
		Colour(r.text, colour)
		r.right:SetText(right)
		-- (room at the right only for a line that has a word there: a title runs on to the edge otherwise)
		r.text:SetPoint('RIGHT', r, 'RIGHT', right ~= '' and -RIGHT_ROOM or -2, 0)
		r.roomy = right == ''
		Colour(r.right, row.failed and { 1, 0.2, 0.2 } or GOLD)
		r.back:SetShown(row.kind ~= 'heading' and row.kind ~= 'line' and row.key == picked)
		r.dot:SetShown((row.kind == 'quest' and row.id == routed) or (row.kind == 'stop' and row.first and following))
		r:ClearAllPoints()
		r:SetPoint('TOPLEFT', child, 'TOPLEFT', indent, -y)
		r:SetPoint('RIGHT', child, 'RIGHT', 0, 0)
		r:SetHeight(h)
		r:Show()
		y = y + h
	end
	for i = #out + 1, #rows do
		rows[i].row = nil
		rows[i]:Hide()
	end
	child:SetHeight(math.max(1, y))
	-- (a list grown shorter is scrolled back into range)
	if scroll.GetVerticalScrollRange and scroll:GetVerticalScroll() > scroll:GetVerticalScrollRange() then
		scroll:SetVerticalScroll(scroll:GetVerticalScrollRange())
	end
	if #out == 0 then
		local r = Row(1)
		r.row = nil
		r.text:SetFontObject('GameFontHighlightSmall')
		r.text:SetText('No quests.')
		Colour(r.text, GRAY)
		r.right:SetText('')
		r.text:SetPoint('RIGHT', r, 'RIGHT', -2, 0)
		r.back:Hide()
		r.dot:Hide()
		r:ClearAllPoints()
		r:SetPoint('TOPLEFT', child, 'TOPLEFT', 0, 0)
		r:SetPoint('RIGHT', child, 'RIGHT', 0, 0)
		r:SetHeight(ROW)
		r:Show()
	end
end

Refresh = function()
	dirty = true
	if Shown() then ns.Try('the quest log', Draw) end
end

local function Build(window, view)
	panel = CreateFrame('Frame', nil, window)
	panel:SetPoint('TOPLEFT', view, 'TOPRIGHT', GAP, 0)
	panel:SetPoint('BOTTOMLEFT', view, 'BOTTOMRIGHT', GAP, 0)
	panel:SetWidth(WIDTH)
	panel:EnableMouse(true)
	local back = panel:CreateTexture(nil, 'BACKGROUND')
	back:SetAllPoints(panel)
	back:SetColorTexture(0.10, 0.08, 0.05, 0.85)
	title = panel:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	title:SetPoint('TOPLEFT', panel, 'TOPLEFT', 8, -6)
	title:SetText('Quest Log')
	countText = panel:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	countText:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -8, -7)
	countText:SetJustifyH('RIGHT')
	Colour(title, GOLD)
	Colour(countText, { 1, 1, 1 })
	scroll = CreateFrame('ScrollFrame', nil, panel, 'UIPanelScrollFrameTemplate')
	scroll:SetPoint('TOPLEFT', panel, 'TOPLEFT', 4, -TOP)
	scroll:SetPoint('BOTTOMRIGHT', panel, 'BOTTOMRIGHT', -24, 4)
	child = CreateFrame('Frame', nil, scroll)
	child:SetSize(WIDTH - 28, 1)
	scroll:SetScrollChild(child)
	ns.GlobeFit(panel, 'panel', { hide = { back }, corner = 24 })
	ns.GlobeFit(scroll, 'scroll')
	panel:SetScript('OnShow', function() Refresh() end)
	panel:SetScript('OnHide', function()
		if picked ~= nil then Marks.Changed('quests') end
	end)
	panel:Hide()
end

-- The panel shown or hidden as the setting says, and the globe's picture made room for it.
local function Apply()
	local window, view = ns.GlobeWindow()
	if not window then return end
	if not panel then Build(window, view) end
	local on = ns.Get('globeQuestLog') and true or false
	ns.GlobeSide(on and (WIDTH + GAP) or 0)
	panel:SetShown(on)
	if on then Refresh() end
end

---------------------------------------------------------------------------
-- A quest's details
---------------------------------------------------------------------------
-- Opened by a click on a quest in the list, on its area on the globe (QuestAreas.lua) or by Quest Details
-- in its menu: the list gives way to the quest as the game's quest log shows it. Its title and level; its
-- kind (Elite, Dungeon, Daily), the players it suggests, Complete or Failed, the time left; Quest
-- Objectives, each objective with its count, and the money it asks; Description; Rewards (the items to
-- choose one of, the items, spells and currencies that come with it, money, a title, experience: pointed
-- at, each says what it is, Shift-click links it). Under it the game's own buttons, Abandon (asked first),
-- Track and Share, and the globe's: Route To Quest and Add To My Route. Back, above it, is the list again;
-- Show On Globe turns the globe to the quest. The game reads most of this from the quest selected in its
-- own log: the quest is selected for the reading only, and what was selected before is selected again.
local BUTTON_H = 22                   -- the buttons' height (points)
local ICON = 28                       -- a reward's picture
local GREEN, RED, WHITE = { 0.25, 1, 0.25 }, { 1, 0.2, 0.2 }, { 1, 1, 1 }
local INK = { 0.92, 0.92, 0.92 }

local dscroll, dchild, back, showButton, routeButton, mineButton, abandonButton, trackButton, shareButton
local askText, yesButton, noButton
local texts, prizes = {}, {}          -- the details' lines and rewards, used again for each drawing

local function Showing(fs, on)
	if on then fs:Show() else fs:Hide() end
end

local function Word(name, fallback)
	local word = rawget(_G, name)
	return type(word) == 'string' and word ~= '' and word or fallback
end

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
	local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
	local out = {}
	if g > 0 then out[#out + 1] = g .. 'g' end
	if s > 0 then out[#out + 1] = s .. 's' end
	if c > 0 or #out == 0 then out[#out + 1] = c .. 'c' end
	return table.concat(out, ' ')
end

-- Everything the details show of a quest, or nil when it is not in your log.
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
	local kinds = {}
	local tag = Ask(log.GetQuestTagInfo, id)
	if type(tag) == 'table' and type(tag.tagName) == 'string' and tag.tagName ~= '' then kinds[#kinds + 1] = tag.tagName end
	if info.frequency == 1 then kinds[#kinds + 1] = Word('DAILY', 'Daily') elseif info.frequency == 2 then kinds[#kinds + 1] = Word('WEEKLY', 'Weekly') end
	local group = tonumber(info.suggestedGroup) or tonumber(Ask(log.GetSuggestedGroupSize, id))
	if group and group > 1 then kinds[#kinds + 1] = Word('QUEST_SUGGESTED_GROUP_NUM', 'Suggested Players: [%d]'):format(group) end
	d.kinds = table.concat(kinds, '  ')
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
		for _, it in ipairs(d.choices) do it.kind = 'choice' end
		for _, it in ipairs(d.items) do it.kind = 'reward' end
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
	return d
end

local function Text(i)
	local fs = texts[i]
	if not fs then
		fs = dchild:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
		fs:SetJustifyH('LEFT')
		texts[i] = fs
	end
	return fs
end

local function PrizeEnter(self)
	local tip, it = rawget(_G, 'GameTooltip'), self.prize
	if not (tip and it) then return end
	tip:SetOwner(self, 'ANCHOR_RIGHT')
	local shown
	if it.item and tip.SetItemByID then shown = pcall(tip.SetItemByID, tip, it.item)
	elseif it.spell and tip.SetSpellByID then shown = pcall(tip.SetSpellByID, tip, it.spell)
	elseif it.currency and tip.SetCurrencyByID then shown = pcall(tip.SetCurrencyByID, tip, it.currency) end
	if not shown then tip:SetText(it.name) end
	tip:Show()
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

local function Prize(i)
	local b = prizes[i]
	if b then return b end
	b = CreateFrame('Button', nil, dchild)
	b:SetSize((WIDTH - 36) / 2, ICON + 2)
	b.icon = b:CreateTexture(nil, 'ARTWORK')
	b.icon:SetSize(ICON, ICON)
	b.icon:SetPoint('LEFT', b, 'LEFT', 1, 0)
	b.count = b:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
	b.count:SetPoint('BOTTOMRIGHT', b.icon, 'BOTTOMRIGHT', -1, 1)
	b.count:SetJustifyH('RIGHT')
	b.name = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	b.name:SetPoint('LEFT', b.icon, 'RIGHT', 4, 0)
	b.name:SetPoint('RIGHT', b, 'RIGHT', -2, 0)
	b.name:SetJustifyH('LEFT')
	b.lit = b:CreateTexture(nil, 'HIGHLIGHT')
	b.lit:SetAllPoints(b)
	b.lit:SetColorTexture(1, 1, 1, 0.08)
	b:SetScript('OnEnter', PrizeEnter)
	b:SetScript('OnLeave', Leave)
	b:SetScript('OnClick', PrizeClick)
	prizes[i] = b
	return b
end

local function Abandon(id)
	Selected(id, function()
		Ask(log.SetAbandonQuest)
		Ask(log.AbandonQuest)
	end)
	asking, detail = false, nil
	Refresh()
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

function DrawDetails()
	if not dscroll then BuildDetails() end
	local d = Gather(detail)
	if not d then
		detail, asking = nil, false
		return false
	end
	local y, t, p = 2, 0, 0
	local width = WIDTH - 36
	local function Put(text, font, colour, gap)
		t = t + 1
		local fs = Text(t)
		fs:SetFontObject(font)
		fs:SetWidth(width)
		fs:SetWordWrap(true)
		fs:SetText(text)
		Colour(fs, colour)
		fs:ClearAllPoints()
		fs:SetPoint('TOPLEFT', dchild, 'TOPLEFT', 4, -y)
		fs:Show()
		y = y + (tonumber(fs.GetStringHeight and fs:GetStringHeight()) or 14) + (gap or 4)
	end
	local function Prizes(list)
		for n, it in ipairs(list) do
			p = p + 1
			local b = Prize(p)
			b.prize = it
			b.icon:SetTexture(it.texture or 'Interface\\Icons\\INV_Misc_QuestionMark')
			if b.icon.SetDesaturated then b.icon:SetDesaturated(not it.usable) end
			b.count:SetText(it.count > 1 and tostring(it.count) or '')
			b.name:SetText(it.name)
			local r, g, bl
			if it.quality then r, g, bl = Ask(rawget(_G, 'GetItemQualityColor'), it.quality) end
			Colour(b.name, not it.usable and RED or (type(r) == 'number' and { r, g, bl }) or WHITE)
			b:ClearAllPoints()
			b:SetPoint('TOPLEFT', dchild, 'TOPLEFT', 4 + ((n - 1) % 2) * (width / 2 + 2), -y)
			b:Show()
			if n % 2 == 0 or n == #list then y = y + ICON + 4 end
		end
		y = y + 2
	end
	Put(d.level and ('[%d] %s'):format(d.level, d.title) or d.title, 'GameFontNormalLarge', LevelColour(d.level), 2)
	if d.kinds ~= '' then Put(d.kinds, 'GameFontHighlightSmall', INK, 2) end
	if d.failed then Put(Word('FAILED', 'Failed'), 'GameFontNormal', RED, 2)
	elseif d.done then Put(Word('COMPLETE', 'Complete'), 'GameFontNormal', GREEN, 2) end
	if d.left and d.left > 0 then
		Put(Word('TIME_REMAINING', 'Time Remaining:') .. ' ' .. (Ask(rawget(_G, 'SecondsToTime'), d.left) or (math.floor(d.left / 60) .. ' min')), 'GameFontHighlightSmall', INK, 2)
	end
	y = y + 6
	Put(Word('QUEST_OBJECTIVES', 'Quest Objectives'), 'GameFontNormal', GOLD)
	if d.aim and d.aim ~= '' then Put(d.aim, 'GameFontHighlight', INK, 6) end
	for _, line in ipairs(d.lines) do Put('- ' .. line.text, 'GameFontHighlightSmall', (line.done or d.done) and GRAY or INK, 2) end
	if d.cost > 0 then
		Put(Word('REQUIRED_MONEY', 'Required Money:') .. ' ' .. Money(d.cost), 'GameFontHighlightSmall', d.cost > (tonumber(Ask(rawget(_G, 'GetMoney'))) or 0) and RED or INK, 2)
	end
	if d.text and d.text ~= '' then
		y = y + 6
		Put(Word('QUEST_DESCRIPTION', 'Description'), 'GameFontNormal', GOLD)
		Put(d.text, 'GameFontHighlight', INK, 4)
	end
	if #d.choices + #d.items > 0 or (d.money or 0) > 0 or (d.xp or 0) > 0 or d.named then
		y = y + 6
		Put(Word('QUEST_REWARDS', 'Rewards'), 'GameFontNormal', GOLD)
		if #d.choices > 0 then
			Put(Word('REWARD_CHOICES', 'You will be able to choose one of these rewards:'), 'GameFontHighlightSmall', INK)
			Prizes(d.choices)
		end
		if #d.items > 0 or (d.money or 0) > 0 or d.named then
			Put(#d.choices > 0 and Word('REWARD_ITEMS', 'You will also receive:') or Word('REWARD_ITEMS_ONLY', 'You will receive:'), 'GameFontHighlightSmall', INK)
			Prizes(d.items)
			if (d.money or 0) > 0 then Put(Money(d.money), 'GameFontHighlight', WHITE) end
			if d.named then Put(Word('REWARD_TITLE', 'Title:') .. ' ' .. d.named, 'GameFontHighlight', WHITE) end
		end
		if (d.xp or 0) > 0 then Put(Word('EXPERIENCE_COLON', 'Experience:') .. ' ' .. tostring(d.xp), 'GameFontHighlight', WHITE) end
	end
	for i = t + 1, #texts do texts[i]:Hide() end
	for i = p + 1, #prizes do
		prizes[i].prize = nil
		prizes[i]:Hide()
	end
	dchild:SetHeight(math.max(1, y))
	if dscroll.GetVerticalScrollRange and dscroll:GetVerticalScroll() > dscroll:GetVerticalScrollRange() then
		dscroll:SetVerticalScroll(dscroll:GetVerticalScrollRange())
	end
	-- the buttons: as the game's own quest log enables them
	local routed = ns.QuestChosen and ns.QuestChosen(d.id)
	routeButton:SetText(routed and 'Stop Routing' or 'Route To Quest')
	routeButton:SetEnabled(ns.QuestRoute ~= nil)
	mineButton:SetEnabled(type(MyRoute) == 'table' and MyRoute.Add ~= nil and not Ask(MyRoute.Has, MyRoute, 'quest', d.id))
	abandonButton:SetEnabled(Ask(log.CanAbandonQuest, d.id) ~= false)
	local watched = Watched(d.id)
	trackButton:SetText(watched and Word('UNTRACK_QUEST_ABBREV', 'Untrack') or Word('TRACK_QUEST_ABBREV', 'Track'))
	trackButton:SetEnabled(watched ~= nil)
	shareButton:SetEnabled((Ask(rawget(_G, 'IsInGroup')) and Ask(log.IsPushableQuest, d.id)) and true or false)
	if asking then askText:SetText(Question(d)) end
	for _, b in ipairs({ routeButton, mineButton, abandonButton, trackButton, shareButton }) do b:SetShown(not asking) end
	Showing(askText, asking)
	yesButton:SetShown(asking and true or false)
	noButton:SetShown(asking and true or false)
	return true
end

function BuildDetails()
	local function Button(text, w, click)
		local b = CreateFrame('Button', nil, panel, 'UIPanelButtonTemplate')
		b:SetSize(w, BUTTON_H)
		b:SetText(text)
		b:SetScript('OnClick', click)
		ns.GlobeFit(b, 'tab')
		return b
	end
	local function Quest() return detail end
	back = Button(Word('BACK', 'Back'), 60, function()
		detail, asking = nil, false
		Refresh()
	end)
	back:SetPoint('TOPLEFT', panel, 'TOPLEFT', 4, -2)
	showButton = Button('Show On Globe', 110, function() if Quest() then ShowQuest(Quest()) end end)
	showButton:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -4, -2)
	local half, third = (WIDTH - 12) / 2, (WIDTH - 16) / 3
	abandonButton = Button(Word('ABANDON_QUEST_ABBREV', 'Abandon'), third, function()
		asking = true
		Refresh()
	end)
	abandonButton:SetPoint('BOTTOMLEFT', panel, 'BOTTOMLEFT', 4, 4)
	trackButton = Button('Track', third, function()
		local id = Quest()
		if not id then return end
		if Watched(id) then Ask(log.RemoveQuestWatch, id) else Ask(log.AddQuestWatch, id) end
		Refresh()
	end)
	trackButton:SetPoint('LEFT', abandonButton, 'RIGHT', 4, 0)
	shareButton = Button(Word('SHARE_QUEST_ABBREV', 'Share'), third, function() if Quest() then Share(Quest()) end end)
	shareButton:SetPoint('LEFT', trackButton, 'RIGHT', 4, 0)
	routeButton = Button('Route To Quest', half, function()
		if Quest() and ns.QuestRoute then ns.QuestRoute(Quest()) end
		Refresh()
	end)
	routeButton:SetPoint('BOTTOMLEFT', abandonButton, 'TOPLEFT', 0, 4)
	mineButton = Button('Add To My Route', half, function()
		local d = Quest() and Gather(Quest())
		if d and not MyRoute:Add({ kind = 'quest', id = d.id }) then ns.Print(('"%s" is already in My Route.'):format(d.title)) end
		Refresh()
	end)
	mineButton:SetPoint('LEFT', routeButton, 'RIGHT', 4, 0)
	-- Abandon asks first, where the buttons were
	askText = panel:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
	askText:SetPoint('BOTTOMLEFT', panel, 'BOTTOMLEFT', 8, BUTTON_H + 10)
	askText:SetPoint('RIGHT', panel, 'RIGHT', -8, 0)
	askText:SetJustifyH('LEFT')
	askText:SetWordWrap(true)
	yesButton = Button(Word('YES', 'Yes'), half, function() if Quest() then Abandon(Quest()) end end)
	yesButton:SetPoint('BOTTOMLEFT', panel, 'BOTTOMLEFT', 4, 4)
	noButton = Button(Word('NO', 'No'), half, function()
		asking = false
		Refresh()
	end)
	noButton:SetPoint('LEFT', yesButton, 'RIGHT', 4, 0)
	dscroll = CreateFrame('ScrollFrame', nil, panel, 'UIPanelScrollFrameTemplate')
	dscroll:SetPoint('TOPLEFT', panel, 'TOPLEFT', 4, -TOP - 4)
	dscroll:SetPoint('BOTTOMRIGHT', panel, 'BOTTOMRIGHT', -24, 2 * BUTTON_H + 14)
	dchild = CreateFrame('Frame', nil, dscroll)
	dchild:SetSize(WIDTH - 28, 1)
	dscroll:SetScrollChild(dchild)
	ns.GlobeFit(dscroll, 'scroll')
	for _, f in ipairs({ back, showButton, abandonButton, trackButton, shareButton, routeButton, mineButton, askText, yesButton, noButton, dscroll }) do f:Hide() end
end

-- The list or a quest's details, as the panel shows now.
function Swap(on)
	if not dscroll then
		if not on then return end
		BuildDetails()
	end
	scroll:SetShown(not on)
	Showing(title, not on)
	Showing(countText, not on)
	dscroll:SetShown(on)
	back:SetShown(on)
	showButton:SetShown(on)
	if not on then
		for _, f in ipairs({ abandonButton, trackButton, shareButton, routeButton, mineButton, askText, yesButton, noButton }) do f:Hide() end
	end
end

-- Opens a quest's details beside the globe (the quest log is shown for it), and picks the quest out there.
function ns.QuestDetails(id)
	if type(id) ~= 'number' or not Ask(log.GetLogIndexForQuestID, id) then return false end
	if detail ~= id and dscroll then dscroll:SetVerticalScroll(0) end
	detail, asking = id, false
	if picked ~= id then
		picked = id
		Marks.Changed('quests')
	end
	if ns.Get('globeQuestLog') then Apply() else ns.Set('globeQuestLog', true) end
	Refresh()
	return true
end
function ns.QuestDetailsShown() return Shown() and detail ~= nil end

---------------------------------------------------------------------------
-- When it is drawn again
---------------------------------------------------------------------------
ns.GlobeOn('show', function()
	local window = ns.GlobeWindow()
	if not button then
		button = CreateFrame('Button', nil, window, 'UIPanelButtonTemplate')
		button:SetSize(80, 22)
		button:SetPoint('TOPLEFT', window, 'TOPLEFT', 212, -4)       -- (beside Go To, Route and Show)
		button:SetText('Quest Log')
		button:SetScript('OnClick', function() ns.Set('globeQuestLog', not ns.Get('globeQuestLog')) end)
		ns.GlobeFit(button, 'tab')
	end
	Apply()
end)
ns.OnSetting(function(key)
	if key == 'globeQuestLog' then Apply() end
	if key == 'globeBold' then
		dirty = true
		if title then
			Colour(title, GOLD)
			Colour(countText, { 1, 1, 1 })
		end
	end
end)
ns.GlobeOn('frame', function(elapsed)
	if not Shown() then return end
	since = since + (elapsed or 0)
	if dirty or since >= EVERY then ns.Try('the quest log', Draw) end
end)
local function Stale() dirty = true end
for _, event in ipairs({ 'QUEST_LOG_UPDATE', 'QUEST_WATCH_LIST_CHANGED', 'SUPER_TRACKING_CHANGED', 'QUEST_ACCEPTED', 'QUEST_REMOVED',
	'QUEST_TURNED_IN', 'UNIT_QUEST_LOG_CHANGED', 'PLAYER_LEVEL_UP' }) do
	Marks.On(event, Stale)
end
if type(Choice) == 'table' and Choice.OnChange then Choice:OnChange(Stale) end
if type(Following) == 'table' and Following.OnChange then Following:OnChange(Stale) end

-- Keys: show or hide the panel; pick the next quest of the list (from the last one, the first again).
ns.GlobeOn('key', function(what)
	if what == 'questlog' then
		ns.Set('globeQuestLog', not ns.Get('globeQuestLog'))
		return true
	elseif what == 'nextquest' then
		if dirty or #list == 0 then
			local out = Read()
			list = out
		end
		local quests, at = {}, nil
		for _, row in ipairs(list) do
			if row.kind == 'quest' then
				quests[#quests + 1] = row.id
				if row.id == picked then at = #quests end
			end
		end
		if #quests == 0 then
			ns.Print('No quests.')
		else
			local id = quests[at and (at % #quests + 1) or 1]
			ShowQuest(id)
			-- (with a quest's details open, the next quest's are opened in their place)
			if ns.QuestDetailsShown and ns.QuestDetailsShown() then ns.QuestDetails(id) end
		end
		return true
	end
	return false
end)

-- For the checks outside the game.
function ns.QuestLogState()
	local out = { panel = panel, button = button, scroll = scroll, child = child, shown = Shown(), picked = picked,
		count = countText and countText.text, rows = {}, detail = detail, asking = asking or false, texts = {}, prizes = {},
		details = dscroll and dscroll:IsShown() or false, ask = askText and askText:IsShown() and askText.text or nil,
		buttons = { back = back, show = showButton, route = routeButton, mine = mineButton, abandon = abandonButton,
			track = trackButton, share = shareButton, yes = yesButton, no = noButton } }
	for _, fs in ipairs(texts) do
		if fs:IsShown() then out.texts[#out.texts + 1] = fs.text end
	end
	for _, b in ipairs(prizes) do
		if b:IsShown() then out.prizes[#out.prizes + 1] = { frame = b, name = b.name.text, count = b.count.text, prize = b.prize } end
	end
	for _, r in ipairs(rows) do
		if not r:IsShown() then break end
		out.rows[#out.rows + 1] = { frame = r, kind = r.row and r.row.kind, text = r.text.text, right = r.right.text,
			picked = r.back:IsShown(), routed = r.dot:IsShown(), id = r.row and (r.row.id or r.row.quest) }
	end
	return out
end
