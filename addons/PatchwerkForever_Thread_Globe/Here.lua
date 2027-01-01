-- Globe (Thread): what is here: the zone in the picture, and what is in it for you, in one list.
--
--     What Is Here                               (or the zone's name, with its scroll turned off)
--     Levels 10-25, right for you
--     ?  Plainstrider Menace, to hand in         60 yards
--     n  8 of your quests
--     !  14 quests to pick up, 9 later           (with QuestieDB)
--     o  Camp Taurajo                            2,100 yards
--     o  Wailing Caverns, dungeon                1,200 yards
--     ?  8 parts not discovered
--     o  3 friends and guild members
--
-- Zoomed out, with no zone filling the picture, the same list says where to go next instead:
--
--     Zones For Level 16
--     1  The Barrens        10-25   14 quests
--     2  Stonetalon ...     15-27    6 quests
--
-- the zones that suit your level best, by how well their levels fit, the quests there are to pick up (with
-- QuestieDB) and those you have there already; those on your own continent before the rest. A click goes there,
-- and the list is then what is in that zone. Go To has the same zones (Zones For Your Level).
--
-- A click on the zone's scroll opens it, and closes it again; so does What Is Here in the Tools menu. Left open
-- it follows the globe from zone to zone, and is there the next time. A click on a line goes there, or shows
-- more of it.
--
-- Its lines are stepped through with a gamepad or keys too (ns.HereStep, ns.HerePress: Lists.lua), and one with
-- more lines than the picture has room for is scrolled, by the wheel or by stepping on.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks and ns.GlobePanel and ns.ZoneInView) then return end
local G, Marks = ns.G, ns.Marks

local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min
local PAD, ICON, GAP, LEAST = 9, 14, 3, 190
local ABOVE, IN = 6, 8                -- more room over a heading, and what is under it this much further in
local LOW = 22                        -- a line is no lower than this (points, at Text Size 100): it is something to press
local MOST, HANDED = 20, 3            -- lines of a zone at most (they scroll); quests to hand in named
local EVERY, AGAIN = 2, 30            -- seconds: how far things are told again; and all of it worked out again
local BEST = 6                        -- zones listed for your level
local GREY = ns.SOFT

local function On() return ns.Kept().here == true end

local function Count(n, one, many) return n == 1 and one or many:format(n) end
ns.Count = Count

---------------------------------------------------------------------------
-- What there is
---------------------------------------------------------------------------
-- (each line: { icon, tint, text, p (a place: how far it is, and gone to by a click), click, does, tip })
local zoneOf = setmetatable({}, { __mode = 'k' })      -- the zone each place lies in (false: none), kept
local function ZoneOf(one)
	local zone = zoneOf[one]
	if zone == nil then
		zone = select(2, G.ZoneAt(one.p)) or false
		zoneOf[one] = zone
	end
	return zone
end

local function OpenLog() ns.Set('globeQuestLog', true) end

local function Quests(add, zone)
	local ready, todo, more = {}, 0, 0
	for _, one in ipairs(ns.QuestPlaces()) do
		if ZoneOf(one) == zone then
			if not one.done then todo = todo + 1 elseif #ready < HANDED then ready[#ready + 1] = one else more = more + 1 end
		end
	end
	for _, one in ipairs(ready) do add({ icon = 'ask', text = one.name .. GREY:format(', to hand in'), name = one.name, kind = 'Your Quest', p = one.p }) end
	if more > 0 then add({ icon = 'ask', text = ('%d more to hand in'):format(more), click = OpenLog, does = 'open the quest log' }) end
	if todo > 0 then add({ icon = 'badge', text = Count(todo, '1 of your quests', '%d of your quests'), click = OpenLog, does = 'open the quest log' }) end
	local left = ns.QuestsLeft and ns.QuestsLeft(zone)
	if left and left.now + left.later > 0 then
		local text = Count(left.now, '1 quest to pick up', '%d quests to pick up')
		if left.later > 0 then text = text .. GREY:format((', %d later'):format(left.later)) end
		add({ icon = 'bang', text = text, does = 'list them', click = ns.QuestsHere and function() ns.QuestsHere(zone) end or nil })      -- (QuestLists.lua)
	end
end

-- The parts of a zone you have not discovered, listed by name in the panel.
local function Missed(zone, ui)
	ns.HereShow({ title = 'Not Discovered In ' .. G.ZoneName(zone), Lines = function()
		local out, plain = {}, 0
		for _, one in ipairs(ns.PartsMissed(ui)) do
			if one.name then
				out[#out + 1] = { icon = 'ask', tint = { 0.7, 0.66, 0.58 }, text = one.name, name = one.name, p = one.p, tip = one.also and { 'With ' .. one.also .. '.' } or nil,
					click = function() ns.GoToPlace(one, true) end, does = 'show it on the globe' }
			else
				plain = plain + 1
			end
		end
		if plain > 0 then out[#out + 1] = { text = GREY:format(Count(plain, 'And 1 part with no name', 'And %d parts with no names')) } end
		if #out == 0 then out[1] = { text = GREY:format('All of it is discovered.') } end
		local on = ns.Get('globeDiscover')
		out[#out + 1] = { text = on and 'Take Their Question Marks Off' or 'Mark Them On The Globe', click = function()
			ns.Set('globeDiscover', not on)
			ns.HereStale()
		end, does = on and 'take their question marks off the globe' or 'mark them on the globe' }
		return out
	end }, true)
end

local function Lines(zone, ui)
	local out, over = {}, 0
	local function add(line)
		if #out >= MOST + over then return end
		if line.p then line.click, line.does = function() ns.GoToPlace(line, true) end, 'show it on the globe' end
		out[#out + 1] = line
	end
	-- (what is marked all over the land: LoreShown.lua)
	local shows, n = nil, 0
	if ns.LoreShows then shows, n = ns.LoreShows() end
	-- (what you need stands over it, and takes none of its room: Needs.lua)
	if ns.NeedLines then ns.NeedLines(add) end
	if #out > 0 then
		add({ head = true, text = 'In ' .. G.ZoneName(zone) })
		over = #out
	end
	if shows then add({ icon = 'ring', tint = { 1.00, 0.62, 0.16 }, text = shows .. GREY:format(', ' .. ns.PlacesSaid(n)), click = ns.LoreShowsAgain, does = 'open its page' }) end
	Quests(add, zone)
	local function Near(list, each)
		local here = {}
		for _, one in pairs(list) do
			if one.p and ZoneOf(one) == zone then here[#here + 1] = one end
		end
		table.sort(here, function(a, b) return a.name < b.name end)
		for _, one in ipairs(here) do each(one) end
	end
	Near(ns.FlightPoints and ns.FlightPoints() or {}, function(one)
		local name = ns.FlightName(one)
		add({ icon = one.known and 'flight' or 'flightoff', text = one.known and name or name .. GREY:format(', not yours yet'), name = name,
			kind = 'Flight Point', p = one.p })
	end)
	Near(ns.DungeonDoors and ns.DungeonDoors() or {}, function(one)
		add({ icon = 'door', text = one.name .. GREY:format(', ' .. one.kind:lower()), name = one.name, kind = one.kind, p = one.p, dungeon = one.dungeon })
	end)
	if ns.PlacesLines then ns.PlacesLines(zone, add) end      -- (YourPlaces.lua)
	local found, total
	if ui and ns.ExploreCount then found, total = ns.ExploreCount(ui) end
	if total and total > found then
		local n = total - found
		add({ icon = 'ask', tint = { 0.7, 0.66, 0.58 }, text = Count(n, '1 part not discovered', '%d parts not discovered'),
			click = function() Missed(zone, ui) end, does = 'list them by name' })
	end
	local people = ns.PeopleIn and ns.PeopleIn(zone) or {}
	if #people > 0 then
		add({ icon = 'dot', tint = { 0.45, 0.85, 0.45 }, text = Count(#people, people[1] .. ' is here', '%d friends and guild members'), tip = people })
	end
	if ns.WildLine then
		for _, Of in ipairs({ ns.WildLine, ns.AroundLine, ns.GrowLine }) do
			local line = Of(zone)
			if line then add(line) end
		end
	end
	if #out == 0 then add({ text = GREY:format('Nothing here for you just now.') }) end
	if ns.ZonesAround then add({ icon = 'point', text = 'The Zones Around', click = ns.ZonesAround, does = 'list them, with their levels' }) end
	-- (you are in it: how to get on from here)
	local _, me = G.MyPlace()
	if ns.WaysFromHere and me and select(2, G.ZoneAt(me)) == zone then
		out[#out + 1] = ns.DayLine and ns.DayLine() or nil      -- (a holiday: Days.lua)
		out[#out + 1] = { icon = 'flight', text = 'Ways From Here', click = ns.WaysFromHere, does = 'list the flights, ships and your hearthstone' }
	end
	return out
end

---------------------------------------------------------------------------
-- Where next
---------------------------------------------------------------------------
-- The zones that are one side's own ground, by the game's own map: no place to quest for the other.
local THEIRS = { Horde = { [1426] = true, [1429] = true, [1432] = true, [1436] = true, [1438] = true, [1439] = true },
	Alliance = { [1411] = true, [1412] = true, [1413] = true, [1420] = true, [1421] = true } }
function ns.ZoneTheirs(ui) return (THEIRS[UnitFactionGroup and UnitFactionGroup('player') or ''] or {})[ui] or false end

-- The zones for your level, the best first: { { c, zone, name, least, most, now (quests to pick up, or nil), own }, ... }.
function ns.ZonesForMe()
	local me = ns.MyLevel()
	local out = {}
	if not me then return out end
	local mine, here = {}, G.MyPlace()       -- (your own quests, by zone)
	for _, one in ipairs(ns.QuestPlaces()) do
		local zone = ZoneOf(one)
		if zone then mine[zone] = (mine[zone] or 0) + 1 end
	end
	for map, data in pairs(ns.ZONES or {}) do
		local c = G.continents[map]
		for _, zone in ipairs(c and data.zones or {}) do
			local ui = ns.MapOfZone(zone)
			local range = ui and not ns.ZoneTheirs(ui) and ns.MapLevels(ui)
			if range and me >= range[1] - 1 and me <= range[2] + 1 then
				local least, most = range[1], range[2]
				local left, own = ns.QuestsLeft and ns.QuestsLeft(zone), mine[zone] or 0
				local now = left and left.now
				-- (how near the middle of its levels you are: 1 there, less toward either end)
				local fit = 1 - math.abs(me - (least + most) / 2) / (most - least + 2)
				if not (now == 0 and own == 0) then
					out[#out + 1] = { c = c, zone = zone, name = G.ZoneName(zone), least = least, most = most, now = now, own = own,
						score = fit * 10 + min(now or 0, 20) / 3 + min(own, 6) / 2 + (c == here and 3 or 0) }
				end
			end
		end
	end
	table.sort(out, function(a, b)
		if a.score ~= b.score then return a.score > b.score end
		return a.name < b.name
	end)
	for i = #out, BEST + 1, -1 do out[i] = nil end
	return out
end

-- What there is to do in one of them, in words.
function ns.ZoneFor(one)
	return one.now and one.now > 0 and Count(one.now, '1 quest', '%d quests') or one.own > 0 and Count(one.own, '1 of yours', '%d of yours') or ''
end

local function Next()
	local out = {}
	local mine = G.MyPlace()
	for i, one in ipairs(ns.ZonesForMe()) do
		local tip = {}
		local land = ns.LandKind(one.zone)
		if land then tip[1] = land:gsub('^%l', string.upper) end
		if one.now and one.now > 0 then tip[#tip + 1] = Count(one.now, '1 quest to pick up now', '%d quests to pick up now') end
		if one.own > 0 then tip[#tip + 1] = Count(one.own, 'You have 1 quest there', 'You have %d quests there') end
		if one.c ~= mine then tip[#tip + 1] = 'On another continent' end
		out[i] = { text = ('%d  %s  %s'):format(i, one.name, ns.LevelsText(one.least, one.most)), far = ns.ZoneFor(one), tip = tip, does = 'show it on the globe',
			click = function() ns.GoToPlace(ns.ZonePlace(one.c, one.zone), true) end }
	end
	if #out == 0 then out[1] = { text = GREY:format('No zone for your level is known yet.') } end
	if ns.WhichDungeon then out[#out + 1] = { icon = 'door', text = 'Dungeons For Your Level', click = ns.WhichDungeon, does = 'list them, those for you first' } end
	return out
end

-- The zone's levels, and what they mean for you. dungeon: a dungeon's in place of a zone's.
local function Levels(ui, dungeon)
	local least, most, sure = nil, nil, true
	if dungeon then
		least, most, sure = ns.DungeonLevels(dungeon)
	else
		local range = ui and ns.MapLevels and ns.MapLevels(ui)
		if range then least, most = range[1], range[2] end
	end
	if not least then return '' end
	local mine = ns.MyLevel()
	local text = ns.LevelsText(least, most, (least == most and 'Level ' or 'Levels '))
	if not sure then text = 'About ' .. text:gsub('Level', 'level', 1) end
	if not mine then return text end
	return text .. (mine < least and ', above you' or mine > most and ', below you' or ', right for you')
end

---------------------------------------------------------------------------
-- The panel
---------------------------------------------------------------------------
local panel
local shown                           -- what it was last laid for: { what, lines, at, made, stale, from (the first line in it), rows (how many) }
local sel                             -- the line stepped to by a gamepad or keys (its number), or nil
local LED = 30                        -- points between a line's words and what is at its right from which a faint line joins them
local MOST_ROWS = 16                  -- lines in the panel at once, where the picture is high enough
local want                            -- what is wanted in it at the last drawing: the zone in the picture, false for the zones for your level, or another list

-- Something of it changed: it is worked out again soon (else only how far things are).
-- The words of a line that leads back to a page. (From Ratchet To Thunder Bluff reads badly after them.)
function ns.BackTo(title) return 'Back To ' .. (title:find('^From ') and 'The Way' or title) end
function ns.HereStale() if shown then shown.stale = true end end
-- The same, and at once: what it was waiting for is there (Slowly.lua).
function ns.HereNow() if shown then shown.stale, shown.at = true, -EVERY end end

local function Lit(row, over)
	ns.RowLit(row, sel ~= nil and sel == row.n and 'lit' or over and 'over' or nil)
end

local function Row(i)
	local row = panel.rows[i]
	if row then return row end
	row = CreateFrame('Button', nil, panel)
	row.icon = row:CreateTexture(nil, 'ARTWORK')
	row.icon:SetPoint('LEFT', row, 'LEFT', 1, 0)
	row.text = row:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	row.text:SetJustifyH('LEFT')
	ns.PanelWords(row.text, 'line', 'stone')
	row.far = row:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
	row.far:SetPoint('RIGHT', row, 'RIGHT', -2, 0)
	ns.PanelWords(row.far, 'small', 'stone')
	-- (a heading: a gold line from its words to the row's end)
	row.rule = row:CreateTexture(nil, 'ARTWORK')
	row.rule:SetHeight(1)
	row.rule:SetPoint('LEFT', row.text, 'RIGHT', 8, 0)
	row.rule:SetPoint('RIGHT', row, 'RIGHT', 0, 0)
	row.rule:SetColorTexture(0.72, 0.56, 0.26, 1)
	-- (a faint line from a line's words to what stands at its right, as in a book's list of chapters)
	row.lead = row:CreateTexture(nil, 'BACKGROUND')
	row.lead:SetHeight(1)
	row.lead:SetPoint('LEFT', row.text, 'RIGHT', 8, -4)
	row.lead:SetPoint('RIGHT', row.far, 'LEFT', -8, -4)
	row.lead:SetColorTexture(0.86, 0.81, 0.71, 0.22)
	row:SetScript('OnClick', function(self)
		local line = self.line
		ns.TipOff()
		if not (line and line.click) then return end
		if sel then sel = self.n end
		ns.HerePressed(line)
	end)
	row:SetScript('OnEnter', function(self)
		local line = self.line
		if not line or not (line.click or line.tip) then return end
		if line.click then Lit(self, true) end
		ns.Tip(self, 'ANCHOR_RIGHT', { name = self.text:GetText(), lines = line.tip, does = line.click and { line.does } or nil })
	end)
	row:SetScript('OnLeave', function(self)
		Lit(self)
		ns.TipOff()
	end)
	panel.rows[i] = row
	return row
end

local list                            -- another list laid in the panel in place of What Is Here (Ways.lua, Lists.lua): { title, Lines, flat (on flat maps too) }
local wish                            -- the line to light once the panel is laid: its number, or true for the first that can be pressed
-- Another list in the panel, or none (What Is Here again, if it was open): laid anew; and the one there.
-- A list opened from another leads back to it: by a line of its own that says so, or by the one it is given (Lay); and
-- by Back, while a line of it is lit, with the line lit there that was pressed.
local trail = {}                      -- the lists gone through to the one that is there: { list (false: What Is Here), sel }
local backing                         -- a line that leads back is being pressed
local function LeadsBack(line) return line.turn and line.click and (line.does or ''):find('^go back') and true or false end
local function Press(line)
	backing = LeadsBack(line)
	ns.Try('the globe', line.click)
	backing = nil
	ns.HereStale()
end
function ns.HerePressed(line) Press(line) end
local function Trail(one, light)
	if not one or one.menu or list and list.menu then
		trail = {}
	elseif one ~= list then
		for i, was in ipairs(trail) do
			if was.list == one then
				for k = #trail, i, -1 do trail[k] = nil end
				return light and was.sel or light
			end
		end
		-- (a list made anew each time it is asked for is known by its title)
		local last = trail[#trail]
		if backing then
			if last and last.list and last.list.title == one.title then trail[#trail] = nil end
		elseif list or On() and panel and panel:IsShown() then trail[#trail + 1] = { list = list or false, sel = sel } end
	end
	return light
end
function ns.HereShow(one, light)
	light = Trail(one, light)
	list, shown, sel, wish = one, nil, nil, light
	G.Changed()
end
function ns.HereShowing() return list end
-- What Is Here opened or closed; from another list, it takes its place.
-- light: its first line is lit (by a key).
function ns.HereToggle(light)
	ns.Kept().here = (list or not On()) and true or nil
	ns.HereShow(nil, light == true and On() or nil)
end
function ns.HereOn() return On() end
-- (its cross: the list that is there goes)
local function Shut()
	if not list then ns.Kept().here = nil end
	ns.HereShow(nil)
end

local function Panel()
	if panel then return panel end
	panel = ns.StonePanel(7, Shut)
	ns.GlobePanel(panel, 'here', { side = 'left', rank = 3, name = 'What Is Here',
		corner = function(w, h) return 10 + (ns.FloorsWide and ns.FloorsWide() or 0) + w / 2, ns.CornerHigh() + 12 + h / 2 end })
	panel.levels = panel:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	ns.PanelWords(panel.levels, 'small', 'stone')
	panel.count = panel:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
	ns.PanelWords(panel.count, 'small', 'stone')
	panel.rail = ns.Rail(panel, function(by) if shown then ns.HereScroll(by * max(1, shown.rows - 1)) end end)
	panel.rows = {}
	if panel.EnableMouseWheel then
		panel:EnableMouseWheel(true)
		panel:SetScript('OnMouseWheel', function(_, delta) ns.HereScroll(-3 * delta) end)
	end
	return panel
end

local Box                             -- (what it takes of the picture's corner, for a dungeon's map beside it: below)

-- The panel laid with its lines from the `from`th on: as many as there is room for.
local function Draw(from)
	local what, lines = shown.what, shown.lines
	local flat = what ~= list and what and what.Lines
	local dungeon = flat and what.dungeon
	local zone = what ~= list and not flat and what
	local ui = zone and ns.MapOfZone(zone)
	local p = Panel()
	local s = ns.TextScale()
	if list then
		p.title:SetText(type(list.title) == 'function' and list.title() or list.title)
	elseif flat then
		p.title:SetText('What Is Here')
	elseif not zone then
		p.title:SetText(('Zones For Level %d'):format(ns.MyLevel() or 0))
	else                                               -- (the zone's scroll, where there is one, has its name)
		p.title:SetText(ns.CartoucheHigh() and 'What Is Here' or G.ZoneName(zone))
	end
	p.levels:SetText(not list and (zone or dungeon) and Levels(ui, dungeon) or '')
	local y = PAD
	p.title:ClearAllPoints()
	p.title:SetPoint('TOPLEFT', p, 'TOPLEFT', PAD, -y)
	y = y + ceil(ns.TextHigh(p.title)) + 2
	p.levels:ClearAllPoints()
	p.levels:SetPoint('TOPLEFT', p, 'TOPLEFT', PAD, -y)
	if p.levels:GetText() ~= '' then y = y + ceil(ns.TextHigh(p.levels)) end
	y = y + 5
	local wide = max(LEAST * s, ns.TextWide(p.title) + 18, ns.TextWide(p.levels), shown.wide or 0)
	local icon = floor(ICON * s + 0.5)
	local _, vh = G.Size()
	local rows = min(#lines, list and list.tall and list.tall() and #lines or MOST_ROWS, max(5, floor((vh * 0.86 - y - shown.heads * ABOVE - ns.CornerHigh()) / max(LOW * s, icon + GAP))))
	from = max(1, min(from, #lines - rows + 1))
	shown.from, shown.rows, shown.at = from, rows, GetTime()
	local top = y
	for i = 1, rows do
		local line = lines[from + i - 1]
		local row = Row(i)
		row.line, row.n = line, from + i - 1
		Lit(row)
		row.icon:SetSize(icon, icon)
		row.icon:SetShown(line.icon and true or false)
		if line.icon then
			local tint = line.tint or { 1, 1, 1 }
			row.icon:SetTexture(line.file or Marks.Icon(line.icon))
			if row.turned or line.turn then row.turned = line.turn row.icon:SetRotation(line.turn or 0) end
			row.icon:SetVertexColor(tint[1], tint[2], tint[3])
			if row.icon.SetDesaturated then row.icon:SetDesaturated(line.grey or false) end      -- (grey: only its tint's color)
		end
		row.text:ClearAllPoints()
		row.text:SetPoint('LEFT', row, 'LEFT', (line.icon and icon + 6 or line.inset and icon + 14 or 1) + (line.under and IN or 0), 0)
		row.text:SetText(line.head and ns.Coloured(ns.WORDS.stone.title, line.text) or line.text)
		row.rule:SetShown(line.head or false)
		local far = line.far or line.p and ns.AwayFrom(line.p) or ''
		row.far:SetText(far)
		row.full = icon + (line.inset and 14 or 6) + (line.under and IN or 0) + ns.TextWide(row.text) + (far ~= '' and ns.TextWide(row.far) + 14 or 0)
		row.led = far ~= '' and not line.head
		wide = max(wide, row.full)
		local high = max(floor(LOW * s), icon + GAP, ceil(ns.TextHigh(row.text)) + GAP)
		-- (a heading stands further from what is over it than from its own lines; what follows them stands apart)
		if (line.head or line.apart) and i > 1 then y = y + ABOVE end
		row.y, row.high = y, high
		y = y + high
		row:Show()
	end
	shown.wide = wide
	wide = floor(wide + 4)
	for i, row in ipairs(p.rows) do
		if i <= rows then
			row:SetSize(wide, row.high)
			row.lead:SetShown(row.led and wide - row.full > LED)
			row:ClearAllPoints()
			row:SetPoint('TOPLEFT', p, 'TOPLEFT', PAD, -row.y)
		else
			row.line = nil
			row:Hide()
		end
	end
	p.rail:SetPoint('TOPLEFT', p, 'TOPLEFT', PAD + wide + 5, -top)
	local more = p.rail:Say(from, rows, #lines, y - top)
	p.count:SetShown(more ~= nil)
	if more then
		p.count:SetText(more)
		p.count:ClearAllPoints()
		p.count:SetPoint('TOPRIGHT', p, 'TOPLEFT', PAD + wide - 2, -(y + 2))
		y = y + ceil(ns.TextHigh(p.count)) + 2
	end
	p:SetSize(wide + 2 * PAD + (more and 12 or 0), y + PAD - GAP)
	Box()
	ns.GlobePanelsPlace()
end

-- How its words are written now (Text Size, Bolder Text): written otherwise, it is laid anew.
local function Hand() return ns.TextScale() + (ns.Get('globeBold') and 100 or 0) end

-- Laid for a zone, for none (the zones for your level), or for another list, its lines asked for anew. The line
-- stepped to stays, or the one above it that can be pressed.
local function Lay(what)
	local lines = list and list.Lines() or what and what.Lines and what.Lines() or what and Lines(what, ns.MapOfZone(what)) or Next()
	-- (opened from another list, and it has no line that leads back: it gets one)
	local was = list and trail[#trail]
	if was and was.list then
		local leads = false
		for _, line in ipairs(lines) do leads = leads or LeadsBack(line) end
		if not leads then
			local title = was.list.title
			table.insert(lines, 1, { icon = 'point', turn = math.pi / 2, text = ns.BackTo(type(title) == 'function' and title() or title or 'The List'), does = 'go back',
				click = function() ns.HereShow(was.list, ns.Using() ~= 'mouse' or nil) end })
		end
	end
	local from = 1
	local wide = nil
	if shown and shown.what == what then
		from = shown.from
		-- (it gets no narrower while it is there, or the map beside it would move each time its words are others)
		if shown.scale == Hand() then wide = shown.wide end
		-- (the line stepped to may stand elsewhere now: the nearest that is the same)
		local was, at = sel and shown.lines[sel], nil
		for i, line in ipairs(was and lines or {}) do
			if line.click and (line.key or line.text) == (was.key or was.text) and (not at or math.abs(i - sel) < math.abs(at - sel)) then at = i end
		end
		if at then from, sel = from + at - sel, at end
	else
		sel = nil
	end
	-- (how many headings there are, and which lines stand under one)
	local heads, headed = 0, false
	for _, line in ipairs(lines) do
		headed = line.head or headed and not line.apart
		line.under = headed and not line.head
		if line.head or line.apart then heads = heads + 1 end
	end
	-- (it had the way back alone while it was still read: now as if it had just been opened)
	if shown and shown.what == what and shown.bare and (not sel or lines[sel] and LeadsBack(lines[sel])) then wish = wish or true end
	local bare = false
	shown = { what = what, lines = lines, heads = heads, made = GetTime(), wide = wide, scale = Hand() }
	if wish then
		sel = wish == true and 1 or wish
		while wish == true and lines[sel] and (not lines[sel].click or LeadsBack(lines[sel])) do sel = sel + 1 end
		-- (nothing there but the way back)
		if wish == true and not lines[sel] then sel, bare = #lines, true end
		from, wish = max(1, sel - 3), nil
	end
	while sel and not (lines[sel] and lines[sel].click) do sel = sel > 1 and sel - 1 or nil end
	shown.bare = bare
	Draw(from)
end

-- Other lines of it in the panel, or only another of them lit.
local function From(from)
	from = max(1, min(from, #shown.lines - shown.rows + 1))
	if from ~= shown.from then return Draw(from) end
	for i = 1, shown.rows do Lit(panel.rows[i]) end
end
function ns.HereScroll(by)
	if shown and panel:IsShown() then From(shown.from + by) end
end

-- The next line that can be pressed, `by` 1 on or -1 back (from the last the first again; stop: it stays there), or
-- far: a page of them on or back, or 'end' for the last or first of all. False with none.
function ns.HereStep(by, stop, far)
	if wish then return true end                       -- (it is laid in a moment)
	if not (shown and panel:IsShown()) then return false end
	local n = #shown.lines
	local at = sel or (by > 0 and 0 or n + 1)
	if far then
		-- (to where a page on would be, and then to the first there is from it, the way back)
		at = far == 'end' and (by > 0 and n or 1) or max(1, min(n, at + by * max(1, shown.rows - 2)))
		by, at, stop = -by, at + by, false
	end
	for _ = 1, n do
		if stop and (at + by < 1 or at + by > n) then return true end
		at = (at - 1 + by) % n + 1
		if shown.lines[at].click then
			sel = at
			local from = shown.from
			-- (a line of what comes next is seen too)
			if at <= from then from = at - 1 elseif at >= from + shown.rows - 1 then from = at - shown.rows + 2 end
			From(from)
			return true
		end
	end
	return false
end
-- Whether there is more of it than is in the panel.
function ns.HerePages() return shown and shown.rows < #shown.lines or false end
-- The line stepped to, pressed; or let go of (the globe is worked again). False with none.
function ns.HerePress()
	local line = sel and shown and panel:IsShown() and shown.lines[sel]
	if not (line and line.click) then return false end
	Press(line)
	return true
end
-- Back to the list it was opened from, where there is one (ask: only whether there is).
function ns.HereBack(ask)
	if not (list and not list.menu and shown and panel:IsShown()) then return false end
	for _, line in ipairs(shown.lines) do
		if LeadsBack(line) then
			if not ask then Press(line) end
			return true
		end
	end
	local was = trail[#trail]
	if not was then return false end
	if not ask then ns.HereShow(nil, was.sel or true) end
	return true
end
function ns.HereSel() return sel end
function ns.HereUp() return panel and panel:IsShown() or false end
function ns.HereTitle() return panel.title:GetText() or '' end
function ns.HereLight(at) wish = at end
function ns.HereFresh() if shown then Lay(shown.what) end end
function ns.HereLine() return sel and shown and shown.lines[sel] or nil end
-- What is to be read of the list with the line lit, in order: the headings and the lines that only tell something, from
-- the last that can be pressed down to it (down: it was come to from above, or the list is new), and those after the
-- last line of all; and of a list in which nothing can be pressed, all of it. Nil with no list. (Aloud.lua)
local function Words(line)
	local far = line.state or line.far ~= '' and line.far or line.p and ns.AwayFrom(line.p)
	return line.text .. (far and ', ' .. far or '')
end
function ns.HereRead(down, words)
	if not (shown and panel:IsShown()) then return nil end
	local out, lines = {}, shown.lines
	if not sel then
		for _, line in ipairs(lines) do
			if line.click then return nil end
			out[#out + 1] = Words(line)
		end
		return #out > 0 and table.concat(out, '. ') or nil
	end
	local from = sel
	while down and from > 1 and not lines[from - 1].click do from = from - 1 end
	if down and from == 1 and (panel.levels:GetText() or '') ~= '' then out[1] = panel.levels:GetText() end
	for i = from, sel - 1 do out[#out + 1] = Words(lines[i]) end
	out[#out + 1] = words or Words(lines[sel])
	local after = {}
	for i = sel + 1, #lines do
		if lines[i].click then after = {} break end
		after[#after + 1] = Words(lines[i])
	end
	for _, one in ipairs(after) do out[#out + 1] = one end
	return table.concat(out, '. ')
end
function ns.HereLetGo()
	if not sel then return false end
	sel = nil
	if shown and panel:IsShown() then From(shown.from) end
	return true
end

-- What Is Here over a flat map: fn gives the list of the one that is up, { Lines, dungeon (its number, for its levels) }, nil
-- where it is none of its own, or a zone, for What Is Here of that; the same table each time for the same map. With no fn: the list there is now.
local flats = {}
function ns.HereFlat(fn)
	if fn then
		flats[#flats + 1] = fn
		return nil
	end
	for _, one in ipairs(flats) do
		local got = one()
		if got then return got end
	end
	return nil
end
local dungeons = {}
ns.HereFlat(function()
	local id = ns.DungeonUp and ns.DungeonUp()
	if id and not dungeons[id] then dungeons[id] = { dungeon = id, Lines = function() return ns.DungeonLines(id) end } end
	return id and dungeons[id] or nil
end)
-- What the panel takes of the picture at its left side over such a map (points): how far in, how far down. The map is
-- fitted beside it (Inside.lua).
local box = { 0, 0 }
function ns.HereBox() return box[1], box[2] end
function Box()
	local w, h = 0, 0
	if panel and panel:IsShown() and ns.HereFlat() then w, h = 10 + ns.FloorsWide() + panel:GetWidth(), ns.CornerHigh() + 12 + panel:GetHeight() end
	if math.abs(w - box[1]) + math.abs(h - box[2]) < 1 then return end
	box[1], box[2] = w, h
	ns.InsideAgain()
	ns.FlatAgain()
end

ns.GlobeOn('paint', function(r)
	local flat = ns.HereFlat()
	local on = (On() or list) and (list and list.flat or flat or not (ns.FlatOn and ns.FlatOn())) and not (ns.GlobeCovered and ns.GlobeCovered())
	if not on then
		if panel then panel:Hide() end
		return Box()
	end
	want = list or flat or ns.ZoneInView(r) or false
	if not shown then Lay(want) end
	if not panel:IsShown() then
		panel:Show()
		ns.GlobePanelsPlace()
	end
	Box()
end)

ns.GlobeOn('frame', function()
	-- (on the way over other zones the list stays as it is until the globe comes to rest)
	if not (shown and panel:IsShown()) or G.Turning() or G.Gliding() then return end
	if shown.what ~= want or shown.scale ~= Hand() then return Lay(want) end
	if GetTime() - shown.at < EVERY then return end
	if shown.stale or GetTime() - shown.made > AGAIN then return Lay(want) end
	shown.at = GetTime()
	for i = 1, shown.rows do
		local line = shown.lines[shown.from + i - 1]
		if line.Far then panel.rows[i].far:SetText(line.Far()) elseif line.p and not line.far then panel.rows[i].far:SetText((ns.AwayFrom(line.p))) end
	end
end)
-- What there is to say of the line stepped to, beside it, as with the pointer on it.
local told
ns.GlobeOn('frame', function()
	local line = sel and shown and panel:IsShown() and ns.Using() ~= 'mouse' and shown.lines[sel] or nil
	local key = line and line.tip and ('%s %s %d %s %s'):format(line.text, line.state or '', sel - shown.from, ns.TextScale(), tostring(ns.Fighting())) or nil
	if key == told then return end
	told = key
	ns.TipLine(key and panel.rows[sel - shown.from + 1], key and { name = line.text, lines = line.tip, does = { line.does } })
end)
ns.GlobeOn('hide', function() shown, sel, wish, told = nil, nil, nil, nil end)
for _, event in ipairs({ 'QUEST_LOG_UPDATE', 'QUEST_ACCEPTED', 'QUEST_REMOVED', 'QUEST_TURNED_IN', 'PLAYER_LEVEL_UP', 'MAP_EXPLORATION_UPDATED' }) do
	Marks.On(event, ns.HereStale)
end
ns.GlobeOn('tools', function(root)
	if root.CreateCheckbox then root:CreateCheckbox('What Is Here', On, function() ns.HereToggle() end) else root:CreateButton('What Is Here', function() ns.HereToggle() end) end
end)

-- For the checks outside the game.
function ns.HereState()
	local out = { on = On(), shown = shown and panel and panel:IsShown() or false, panel = panel, lines = {} }
	if not out.shown then return out end
	out.count, out.all = #shown.lines, shown.lines
	out.title, out.levels = panel.title:GetText(), panel.levels:GetText()
	for i = 1, shown and shown.rows or 0 do
		local row = panel.rows[i]
		out.lines[i] = { text = row.text:GetText(), far = row.far:GetText(), row = row, says = row.line.does, head = row.line.head }
	end
	return out
end
