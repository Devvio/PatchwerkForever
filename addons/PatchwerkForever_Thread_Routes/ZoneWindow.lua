-- Routes (Thread): the window of a zone's quests (ZoneList.lua).
--
-- Opened by a Shift-click on a zone on a continent's map or on Globe (Thread), by /thread zone, or
-- by the Zone Quests key. It shows the counts, the chains in the order they are done, and the other quests by whether
-- you can take them. Start Route follows them (ZoneRoute.lua); a click on a quest leaves it out of
-- the route, or puts a group or dungeon quest in.
--
-- The Shift-click is a click handler on the world map's canvas, which the game asks before it zooms:
-- answering true keeps the map where it is. Every other click is left alone.
local ADDON, ns = ...
if not ns.linked then return end

local NAME = 'PatchwerkForeverZoneQuests'
local WIDTH, HEIGHT = 400, 470
local ROW = 16
local MOST_ROWS = 300         -- rows made at most
local MOST_ABOVE = 10         -- levels above yours the range can reach
local CONTINENT, ZONE = 2, 3  -- the game's map types

local Z = ns.ZoneList

local COLOUR = {
	now = { 1, 0.82, 0 }, carried = { 0.45, 0.8, 1 }, later = { 0.95, 0.9, 0.75 },
	high = { 1, 0.45, 0.35 }, hard = { 1, 0.6, 0.2 }, locked = { 0.7, 0.62, 0.55 },
	['repeat'] = { 0.6, 0.7, 0.6 }, low = { 0.55, 0.55, 0.55 }, done = { 0.5, 0.5, 0.5 },
}
-- said after a quest in a chain (one to take now needs no word)
local SHORT = { carried = 'in your log', later = 'later', high = 'above range', hard = nil, locked = 'locked',
	['repeat'] = 'repeatable', low = 'grey', done = 'done' }
local SECTIONS = {
	{ 'now', 'To take now' }, { 'carried', 'In your log' }, { 'later', 'Later in a chain' },
	{ 'high', 'Above your range' }, { 'hard', 'Group, elite, dungeon and PvP' }, { 'locked', 'Locked' },
}
-- a chain with one of these still has something to do
local OPEN = { now = true, carried = true, later = true, high = true, hard = true, locked = true }

local win, rows = nil, {}
local shown = { map = nil, list = nil, lines = {} }
local waiting = false

local function Saved()
	local db = rawget(_G, 'PatchwerkForever_Thread_RoutesDB')
	if type(db) ~= 'table' then return {} end
	db.zone = type(db.zone) == 'table' and db.zone or {}
	return db.zone
end

function ns.ZoneOptions()
	local saved = Saved()
	return { above = tonumber(saved.above) or 3, grey = saved.grey and true or false }
end

---------------------------------------------------------------------------
-- What is listed
---------------------------------------------------------------------------
local function Line(entry, indent, inChain)
	local text = ('[%d] %s'):format(entry.level, entry.name)
	local words = {}
	if inChain and SHORT[entry.group] then words[#words + 1] = SHORT[entry.group] end
	if entry.hard then words[#words + 1] = entry.hard end
	if entry.choices then words[#words + 1] = ('any 1 of %d'):format(entry.choices) end
	if entry.away then words[#words + 1] = 'leads elsewhere' end
	if #words > 0 then text = text .. '  |cff999999' .. table.concat(words, ', ') .. '|r' end
	local R = ns.ZoneRoute
	if R then
		local picked = R.Picked(entry)
		if entry.group == 'hard' and picked then text = '|cff66cc66+|r ' .. text
		elseif (entry.group == 'now' or entry.group == 'carried' or entry.group == 'later') and not picked then
			text = '|cff999999(left out)|r ' .. text
		end
	end
	return { text = text, colour = COLOUR[entry.group], entry = entry, indent = indent }
end

-- The rows of a list: headings and quests, chains first.
local function Lines(list)
	local lines, chained = {}, {}
	local function Heading(text) lines[#lines + 1] = { text = text, heading = true } end
	local chains = {}
	for _, chain in ipairs(list.chains) do
		local open, near = 0, 0
		for _, entry in ipairs(chain) do
			if OPEN[entry.group] then open = open + 1 end
			if entry.group == 'now' or entry.group == 'carried' then near = near + 1 end
		end
		if open > 0 then chains[#chains + 1] = { chain = chain, open = open, near = near } end
	end
	-- the chains you can work on first, the longest first
	table.sort(chains, function(a, b)
		if (a.near > 0) ~= (b.near > 0) then return a.near > 0 end
		if a.open ~= b.open then return a.open > b.open end
		return a.chain[1].id < b.chain[1].id
	end)
	for _, one in ipairs(chains) do
		Heading(('Chain: %s (%d of %d to go)'):format(one.chain[1].name, one.open, #one.chain))
		for _, entry in ipairs(one.chain) do
			chained[entry.id] = true
			lines[#lines + 1] = Line(entry, 10, true)
		end
	end
	for _, section in ipairs(SECTIONS) do
		local single = {}
		for _, entry in ipairs(list.groups[section[1]]) do
			if not chained[entry.id] then single[#single + 1] = entry end
		end
		if #single > 0 then
			Heading(('%s (%d)'):format(section[2], #single))
			for _, entry in ipairs(single) do lines[#lines + 1] = Line(entry, 10) end
		end
	end
	return lines
end

local function Counts(list)
	local parts = {}
	for _, group in ipairs({ 'now', 'carried', 'later', 'high', 'hard', 'locked', 'low', 'repeat', 'done' }) do
		local count = #list.groups[group]
		if count > 0 then parts[#parts + 1] = ('%d %s'):format(count, Z.WORDS[group]) end
	end
	return #parts > 0 and table.concat(parts, ', ') or 'No quests found for you.'
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local function Tip(row)
	local entry = row.line and row.line.entry
	local tip = rawget(_G, 'GameTooltip')
	if not (entry and tip and tip.SetOwner) then return end
	tip:SetOwner(row, 'ANCHOR_RIGHT')
	tip:SetText(entry.name)
	tip:AddLine(('Level %d, from level %d'):format(entry.level, entry.need), 1, 1, 1)
	if entry.xp then tip:AddLine(('%d XP'):format(entry.xp), 1, 1, 1) end
	local word = Z.WORDS[entry.group]
	if word then tip:AddLine(word:sub(1, 1):upper() .. word:sub(2), unpack(COLOUR[entry.group])) end
	if entry.group == 'locked' and entry.why then tip:AddLine(entry.why, 1, 0.82, 0) end
	local needs = { elite = 'Needs a fight with an elite', group = 'Needs a group', raid = 'Needs a raid',
		dungeon = 'Done in a dungeon', pvp = 'Done in a battleground' }
	if entry.hard then tip:AddLine(needs[entry.hard] or entry.hard, 1, 0.6, 0.2) end
	if entry.choices then tip:AddLine(('Offered by %d: taking one rules out the rest'):format(entry.choices), 1, 1, 1) end
	tip:AddLine('Quest ' .. entry.id, 0.6, 0.6, 0.6)
	local R = ns.ZoneRoute
	if R and (entry.group == 'now' or entry.group == 'carried' or entry.group == 'later' or entry.group == 'hard') then
		tip:AddLine(R.Picked(entry) and 'Click to leave it out of the route' or 'Click to put it in the route', 0.4, 0.8, 0.4)
	end
	tip:Show()
end

local function Row(i)
	local row = CreateFrame('Button', nil, win.content)
	row:SetHeight(ROW)
	row:SetPoint('TOPLEFT', win.content, 'TOPLEFT', 0, -(i - 1) * ROW)
	row:SetPoint('TOPRIGHT', win.content, 'TOPRIGHT', 0, -(i - 1) * ROW)
	row.text = row:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	row.text:SetJustifyH('LEFT')
	row.text:SetWordWrap(false)
	row:SetScript('OnClick', function(self) ns.Try('the zone quests', ns.ZoneClick, self.line) end)
	row:SetScript('OnEnter', function(self) ns.Try('the zone quests', Tip, self) end)
	row:SetScript('OnLeave', function()
		local tip = rawget(_G, 'GameTooltip')
		if tip and tip.Hide then tip:Hide() end
	end)
	rows[i] = row
	return row
end

local function Fill()
	local list = shown.list
	if not (win and list) then return end
	win.title:SetText(list.name)
	win.counts:SetText(('At level %d: %s'):format(list.level, Counts(list)))
	local opts = ns.ZoneOptions()
	win.above:SetText(('Levels above yours: %d'):format(opts.above))
	win.grey:SetChecked(opts.grey)
	local lines = Lines(list)
	shown.lines = lines
	local count = math.min(#lines, MOST_ROWS)
	for i = 1, count do
		local line, row = lines[i], rows[i] or Row(i)
		row.line = line
		row.text:ClearAllPoints()
		row.text:SetPoint('LEFT', row, 'LEFT', line.indent or 0, 0)
		row.text:SetPoint('RIGHT', row, 'RIGHT', 0, 0)
		row.text:SetText(line.text)
		if line.heading then row.text:SetTextColor(0.84, 0.64, 0.36)
		else row.text:SetTextColor(unpack(line.colour)) end
		row:Show()
	end
	for i = count + 1, #rows do
		rows[i]:Hide()
		rows[i].line = nil
	end
	win.content:SetHeight(math.max(ROW, count * ROW))
	local R = ns.ZoneRoute
	local plan = R and R.State()
	local here = plan and plan.map == shown.map
	win.start:SetText(here and 'Stop Route' or 'Start Route')
	win.note:SetText(here and ('%d quests, %d steps to go'):format(plan.quests, #plan.steps)
		or 'Click a quest to leave it out or put it in.')
end

-- A click on a row: the quest left out of the route, or put back in.
function ns.ZoneClick(line)
	local entry = line and line.entry
	if entry and ns.ZoneRoute and ns.ZoneRoute.Pick(entry) then Fill() end
end

-- Start Route on the zone shown, or stop the route that is on it.
function ns.ZoneStartStop()
	local R = ns.ZoneRoute
	if not (R and shown.map) then return end
	local plan = R.State()
	if plan and plan.map == shown.map then R.Stop() else R.Start(shown.map) end
	Fill()
end

-- Reads the zone shown again.
local function Read()
	if not shown.map then return end
	shown.list = Z.Build(shown.map, ns.ZoneOptions())
	Fill()
end

-- A moment later, once for any number of asks: quest events come in bunches.
local function Soon()
	if waiting or not (win and win:IsShown()) then return end
	waiting = true
	C_Timer.After(1, function()
		waiting = false
		if win:IsShown() then ns.Try('the zone quests', Read) end
	end)
end

local function Above(by)
	local saved = Saved()
	local now = ns.ZoneOptions().above
	local want = math.max(0, math.min(MOST_ABOVE, now + by))
	if want == now then return end
	saved.above = want
	Read()
end
ns.ZoneAbove = Above

local function SetGrey(on)
	Saved().grey = on and true or false
	Read()
end
ns.ZoneGrey = SetGrey

local function Button(parent, text, wide, fn)
	local ok, button = pcall(CreateFrame, 'Button', nil, parent, 'UIPanelButtonTemplate')
	if not ok then button = CreateFrame('Button', nil, parent) end
	button:SetSize(wide, 20)
	button:SetText(text)
	button:SetScript('OnClick', function() ns.Try('the zone quests', fn) end)
	return button
end

local function Make()
	win = CreateFrame('Frame', NAME, UIParent)
	-- (above the world map, which is open when a zone is Shift-clicked)
	win:SetFrameStrata('FULLSCREEN_DIALOG')
	win:SetClampedToScreen(true)
	win:SetMovable(true)
	win:EnableMouse(true)
	win:SetSize(WIDTH, HEIGHT)
	win:Hide()
	local back = win:CreateTexture(nil, 'BACKGROUND')
	back:SetAllPoints(win)
	back:SetColorTexture(0.05, 0.04, 0.03, 0.93)
	for _, side in ipairs({ 'TOP', 'BOTTOM' }) do
		local edge = win:CreateTexture(nil, 'BORDER')
		edge:SetPoint(side .. 'LEFT', win, side .. 'LEFT', 0, 0)
		edge:SetPoint(side .. 'RIGHT', win, side .. 'RIGHT', 0, 0)
		edge:SetHeight(1)
		edge:SetColorTexture(0.84, 0.64, 0.36, 0.8)
	end
	-- the title bar, to drag the window by
	local bar = CreateFrame('Frame', nil, win)
	bar:SetPoint('TOPLEFT', win, 'TOPLEFT', 0, 0)
	bar:SetPoint('TOPRIGHT', win, 'TOPRIGHT', -28, 0)
	bar:SetHeight(28)
	bar:EnableMouse(true)
	bar:RegisterForDrag('LeftButton')
	bar:SetScript('OnDragStart', function() win:StartMoving() end)
	bar:SetScript('OnDragStop', function()
		win:StopMovingOrSizing()
		local point, _, relative, x, y = win:GetPoint(1)
		if point then Saved().place = { point, relative or point, x or 0, y or 0 } end
	end)
	win.title = win:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
	win.title:SetPoint('TOPLEFT', win, 'TOPLEFT', 12, -9)
	win.title:SetJustifyH('LEFT')
	local ok, close = pcall(CreateFrame, 'Button', nil, win, 'UIPanelCloseButton')
	if not ok then close = CreateFrame('Button', nil, win) end
	close:SetSize(24, 24)
	close:SetPoint('TOPRIGHT', win, 'TOPRIGHT', -2, -2)
	close:SetScript('OnClick', function() win:Hide() end)

	win.counts = win:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	win.counts:SetPoint('TOPLEFT', win, 'TOPLEFT', 12, -32)
	win.counts:SetWidth(WIDTH - 24)
	win.counts:SetHeight(30)
	win.counts:SetJustifyH('LEFT')
	win.counts:SetJustifyV('TOP')

	win.above = win:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	win.above:SetPoint('TOPLEFT', win, 'TOPLEFT', 12, -70)
	win.less = Button(win, '-', 22, function() Above(-1) end)
	win.less:SetPoint('TOPLEFT', win, 'TOPLEFT', 150, -65)
	win.more = Button(win, '+', 22, function() Above(1) end)
	win.more:SetPoint('LEFT', win.less, 'RIGHT', 2, 0)
	local okGrey, grey = pcall(CreateFrame, 'CheckButton', nil, win, 'UICheckButtonTemplate')
	if not okGrey then grey = CreateFrame('CheckButton', nil, win) end
	grey:SetSize(22, 22)
	grey:SetPoint('TOPLEFT', win, 'TOPLEFT', 220, -64)
	grey:SetScript('OnClick', function(self) ns.Try('the zone quests', SetGrey, self:GetChecked()) end)
	win.grey = grey
	local greyName = win:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	greyName:SetPoint('LEFT', grey, 'RIGHT', 2, 0)
	greyName:SetText('Grey quests')

	local scroll = CreateFrame('ScrollFrame', nil, win, 'UIPanelScrollFrameTemplate')
	scroll:SetPoint('TOPLEFT', win, 'TOPLEFT', 12, -92)
	scroll:SetPoint('BOTTOMRIGHT', win, 'BOTTOMRIGHT', -32, 28)
	local content = CreateFrame('Frame', nil, scroll)
	content:SetSize(WIDTH - 44, ROW)
	scroll:SetScrollChild(content)
	win.scroll, win.content = scroll, content

	win.note = win:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
	win.note:SetPoint('BOTTOMLEFT', win, 'BOTTOMLEFT', 12, 9)
	win.start = Button(win, 'Start Route', 110, ns.ZoneStartStop)
	win.start:SetPoint('BOTTOMRIGHT', win, 'BOTTOMRIGHT', -10, 5)

	-- (Escape closes it, as it closes the game's own windows)
	local special = rawget(_G, 'UISpecialFrames')
	if type(special) == 'table' then table.insert(special, NAME) end
	local place = Saved().place
	if place then win:SetPoint(place[1], UIParent, place[2], place[3], place[4])
	else win:SetPoint('RIGHT', UIParent, 'RIGHT', -60, 20) end
end

-- Opens the window on a zone (none given: the zone you are in). True when it is open after.
function ns.ZoneOpen(map)
	local db = ns.Base.QuestDB
	if not (db and db:Ready()) then
		ns.Print('QuestieDB is not installed or Use QuestieDB is off: a zone\'s quests cannot be listed.')
		return false
	end
	if not db.MapOfArea then
		ns.Print('Zone quest lists need a newer Patchwerk Forever. Update Patchwerk Forever.')
		return false
	end
	map = map or Z.Here()
	if not map then
		ns.Print('Your zone is not known here. Try /thread zone <zone name>.')
		return false
	end
	if not win then Make() end
	local other = shown.map ~= map
	shown.map = map
	win:Show()
	if other and win.scroll.SetVerticalScroll then win.scroll:SetVerticalScroll(0) end
	Read()
	return true
end

function ns.ZoneToggle()
	if win and win:IsShown() then
		win:Hide()
		return false
	end
	-- (with Globe (Thread) open, the zone pointed at there; else the zone you are in)
	local globe = rawget(_G, 'PatchwerkForever_Thread_Globe_Zone')
	return ns.ZoneOpen(globe and globe() or nil)
end

-- For Globe (Thread): the window on a zone. True when it is open after.
function PatchwerkForever_Thread_Routes_ZoneOpen(map)
	return ns.Try('the zone quests', ns.ZoneOpen, map) and true or false
end

function PatchwerkForever_Thread_Routes_Zone()
	ns.Try('the zone quests', ns.ZoneToggle)
end

-- (for the checks) what the window shows: its rows' words, in order
function ns.ZoneShown()
	if not (win and win:IsShown()) then return nil end
	local out = {}
	for i, line in ipairs(shown.lines) do out[i] = line.text end
	return out, shown.map
end

---------------------------------------------------------------------------
-- Shift-click on the map
---------------------------------------------------------------------------
-- The zone under a click on a continent's map, or nil.
local function ZoneAt(map, x, y)
	local here = map.GetMapID and map:GetMapID()
	local info = here and C_Map.GetMapInfo(here)
	if not (info and info.mapType == CONTINENT and C_Map.GetMapInfoAtPosition) then return nil end
	local under = C_Map.GetMapInfoAtPosition(here, x, y)
	if under and under.mapType == ZONE then return under.mapID end
	return nil
end

local function Click(map, button, x, y)
	if button ~= 'LeftButton' or not (IsShiftKeyDown and IsShiftKeyDown()) then return false end
	local ok, zone = pcall(ZoneAt, map, x, y)
	if not (ok and zone) then return false end
	local db = ns.Base.QuestDB
	if not (db and db:Ready() and db.MapOfArea) then return false end    -- (nothing to show: the map's own click)
	ns.Try('the zone quests', ns.ZoneOpen, zone)
	return true
end

ns.On('PLAYER_LOGIN', function()
	local map = rawget(_G, 'WorldMapFrame')
	if map and map.AddCanvasClickHandler then map:AddCanvasClickHandler(Click, 100) end
end)

for _, event in ipairs({ 'QUEST_ACCEPTED', 'QUEST_TURNED_IN', 'QUEST_REMOVED', 'PLAYER_LEVEL_UP' }) do
	ns.On(event, Soon)
end
