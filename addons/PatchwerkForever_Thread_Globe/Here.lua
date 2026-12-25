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
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks and ns.GlobePanel and ns.ZoneInView) then return end
local G, Marks = ns.G, ns.Marks
local Guides = ns.Base and ns.Base.Guides

local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min
local PAD, ICON, GAP, LEAST = 9, 14, 3, 190
local MOST, HANDED, EVERY = 14, 3, 2  -- lines at most; quests to hand in named; seconds between two looks
local BEST = 6                        -- zones listed for your level
local GREY = '|cffb0a896%s|r'

local function On() return ns.Kept().here == true end

local function Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a = pcall(fn, ...)
	return ok and a or nil
end

---------------------------------------------------------------------------
-- What there is
---------------------------------------------------------------------------
-- (each line: { icon, tint, text, p (a place: how far it is, and gone to by a click), click, tip })
-- Your quests by the zone each is to be gone on with: { [zone] = { todo, ready = { { name, p }, ... } } }.
local function Mine()
	local log = rawget(_G, 'C_QuestLog') or {}
	local by = {}
	for i = 1, Ask(log.GetNumQuestLogEntries) or 0 do
		local info = Ask(log.GetInfo, i)
		if type(info) == 'table' and not info.isHeader and not info.isHidden and type(info.questID) == 'number' and Guides and Guides.QuestPlace then
			local map, x, y = Guides.QuestPlace(info.questID)
			local p = map and x and Marks.Where(map, x, y)
			local zone = p and select(2, G.ZoneAt(p))
			if zone then
				local at = by[zone] or { todo = 0, ready = {} }
				by[zone] = at
				if ns.QuestDone(info.questID) then at.ready[#at.ready + 1] = { name = info.title or 'Quest', p = p } else at.todo = at.todo + 1 end
			end
		end
	end
	return by
end

local function Quests(add, zone)
	local own = Mine()[zone] or { todo = 0, ready = {} }
	local mine, ready = own.todo, own.ready
	for i = 1, min(#ready, HANDED) do
		add({ icon = 'ask', text = ready[i].name .. GREY:format(', to hand in'), name = ready[i].name, kind = 'Quest To Hand In', p = ready[i].p })
	end
	if #ready > HANDED then add({ icon = 'ask', text = ('%d more to hand in'):format(#ready - HANDED), log = true }) end
	if mine > 0 then
		add({ icon = 'badge', text = mine == 1 and '1 of your quests' or ('%d of your quests'):format(mine), log = true })
	end
	local left = ns.QuestsLeft and ns.QuestsLeft(zone)
	if left and left.now + left.later > 0 then
		local open = rawget(_G, 'PatchwerkForever_Thread_Routes_ZoneOpen')
		local ui = open and ns.MapOfZone(zone)
		add({ icon = 'bang', text = (left.now == 1 and '1 quest to pick up' or ('%d quests to pick up'):format(left.now)) .. (left.later > 0 and GREY:format((', %d later'):format(left.later)) or ''),
			click = ui and function() ns.Try('the zone quests', open, ui) end or nil, does = 'list them' })
	end
end

local function Lines(zone, ui)
	local out = {}
	local function add(line) if #out < MOST then out[#out + 1] = line end end
	Quests(add, zone)
	local function Near(list, each)
		local here = {}
		for _, one in pairs(list) do
			if one.p and select(2, G.ZoneAt(one.p)) == zone then here[#here + 1] = one end
		end
		table.sort(here, function(a, b) return a.name < b.name end)
		for _, one in ipairs(here) do each(one) end
	end
	Near(ns.FlightPoints and ns.FlightPoints() or {}, function(one)
		local name = one.name:match('^([^,]+)') or one.name                -- (its name ends with the zone's)
		add({ icon = one.known and 'flight' or 'flightoff', text = one.known and name or name .. GREY:format(', not yours yet'), name = name,
			kind = 'Flight Point', p = one.p })
	end)
	Near(ns.DungeonDoors and ns.DungeonDoors() or {}, function(one)
		add({ icon = 'place', text = one.name .. GREY:format(', ' .. one.kind:lower()), name = one.name, kind = one.kind, p = one.p })
	end)
	local found, total
	if ui and ns.ExploreCount then found, total = ns.ExploreCount(ui) end
	if total and total > found then
		local n, on = total - found, ns.Get('globeDiscover')
		add({ icon = 'ask', tint = { 0.7, 0.66, 0.58 }, text = n == 1 and '1 part not discovered' or ('%d parts not discovered'):format(n),
			click = function() ns.Set('globeDiscover', not ns.Get('globeDiscover')) end, does = on and 'take their question marks off the map' or 'mark them on the map' })
	end
	local people = ns.PeopleIn and ns.PeopleIn(zone) or {}
	if #people > 0 then
		add({ icon = 'dot', tint = { 0.45, 0.85, 0.45 }, text = #people == 1 and (people[1] .. ' is here') or ('%d friends and guild members'):format(#people), tip = people })
	end
	if #out == 0 then add({ text = GREY:format('Nothing here for you just now.') }) end
	return out
end

---------------------------------------------------------------------------
-- Where next
---------------------------------------------------------------------------
-- The zones only one side starts in, by the game's own map: no place to quest for the other.
local THEIRS = { Horde = { [1426] = true, [1429] = true, [1432] = true, [1436] = true, [1438] = true, [1439] = true },
	Alliance = { [1411] = true, [1412] = true, [1413] = true, [1420] = true, [1421] = true } }

-- The zones for your level, the best first: { { c, zone, name, least, most, now (quests to pick up, or nil), own }, ... }.
function ns.ZonesForMe()
	local me = ns.MyLevel()
	local out = {}
	if not me then return out end
	local mine, here = Mine(), G.MyPlace()
	local theirs = THEIRS[UnitFactionGroup and UnitFactionGroup('player') or ''] or {}
	for map, data in pairs(ns.ZONES or {}) do
		local c = G.continents[map]
		for _, zone in ipairs(c and data.zones or {}) do
			local ui = ns.MapOfZone(zone)
			local range = ui and not theirs[ui] and ns.MapLevels(ui)
			if range and me >= range[1] - 1 and me <= range[2] + 1 then
				local least, most = range[1], range[2]
				local left, own = ns.QuestsLeft and ns.QuestsLeft(zone), mine[zone]
				local now = left and left.now
				own = own and own.todo + #own.ready or 0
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

local function Range(least, most)
	local r, g, b = ns.LevelColour(least, most)
	return ('|cff%02x%02x%02x'):format(r * 255, g * 255, b * 255), least == most and tostring(least) or ('%d-%d'):format(least, most)
end
-- A zone's levels in the colour they have for you.
function ns.LevelsText(least, most)
	local colour, words = Range(least, most)
	return colour .. words .. '|r'
end

local function Count(n, one, many) return n == 1 and one or many:format(n) end

-- What there is to do in one of them, in words.
function ns.ZoneFor(one)
	return one.now and one.now > 0 and Count(one.now, '1 quest', '%d quests') or one.own > 0 and Count(one.own, '1 of yours', '%d of yours') or ''
end

local function Next()
	local out = {}
	local mine = G.MyPlace()
	for i, one in ipairs(ns.ZonesForMe()) do
		local tip = {}
		if one.now and one.now > 0 then tip[#tip + 1] = Count(one.now, '1 quest to pick up now', '%d quests to pick up now') end
		if one.own > 0 then tip[#tip + 1] = Count(one.own, 'You have 1 quest there', 'You have %d quests there') end
		if one.c ~= mine then tip[#tip + 1] = 'On another continent' end
		out[i] = { text = ('%d  %s  %s'):format(i, one.name, ns.LevelsText(one.least, one.most)), far = ns.ZoneFor(one), tip = tip, does = 'go there',
			click = function()
				G.Outline(one.c, one.zone)
				ns.GoToPlace({ name = one.name, kind = 'Zone', p = one.zone.mid, reach = one.zone.reach }, true)
			end }
	end
	if #out == 0 then out[1] = { text = GREY:format('No zone for your level is known yet.') } end
	return out
end

-- The zone's levels, and what they mean for you.
local function Levels(ui)
	local range = ui and ns.MapLevels and ns.MapLevels(ui)
	if not range then return '' end
	local least, most = range[1], range[2]
	local mine = ns.MyLevel()
	local colour, words = Range(least, most)
	return ('%s%s|r%s'):format(colour, (least == most and 'Level ' or 'Levels ') .. words,
		mine and (mine < least and ', above you' or mine > most and ', below you' or ', right for you') or '')
end

---------------------------------------------------------------------------
-- The panel
---------------------------------------------------------------------------
local panel
local shown                           -- what it was last laid for: { zone, lines, at }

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
	row.light = row:CreateTexture(nil, 'BACKGROUND', nil, 2)
	row.light:SetAllPoints(row)
	row.light:SetColorTexture(1, 0.82, 0.3, 0.14)
	row.light:Hide()
	row:SetScript('OnClick', function(self)
		local line = self.line
		ns.TipOff()
		if line and line.go then ns.Try('the globe', line.go) end
	end)
	row:SetScript('OnEnter', function(self)
		local line = self.line
		if not line or not (line.go or line.tip) then return end
		if line.go then self.light:Show() end
		ns.Tip(self, 'ANCHOR_RIGHT', { name = self.text:GetText(), lines = line.tip, does = line.go and { line.says } or nil })
	end)
	row:SetScript('OnLeave', function(self)
		self.light:Hide()
		ns.TipOff()
	end)
	panel.rows[i] = row
	return row
end

local function Set(on)
	ns.Kept().here = on and true or nil
	shown = nil
	G.Changed()
end
function ns.HereToggle() Set(not On()) end
function ns.HereOn() return On() end

local function Panel()
	if panel then return panel end
	local _, view = G.Frames()
	panel = CreateFrame('Frame', nil, view)
	panel:SetFrameLevel(view:GetFrameLevel() + 7)
	ns.GlobePanel(panel, 'here', { side = 'left', rank = 3, name = 'What Is Here',
		corner = function(w, h) return 10 + w / 2, (ns.CartoucheHigh() or 0) + 12 + h / 2 end })
	local back = panel:CreateTexture(nil, 'BACKGROUND')
	back:SetAllPoints(panel)
	back:SetColorTexture(0.09, 0.06, 0.03, 0.92)
	ns.GlobeFit(panel, 'panel', { hide = { back }, corner = 14 })
	panel.title = panel:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	ns.PanelWords(panel.title, 'title', 'stone')
	panel.levels = panel:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	ns.PanelWords(panel.levels, 'small', 'stone')
	local close = CreateFrame('Button', nil, panel, 'UIPanelCloseButton')
	close:SetSize(20, 20)
	close:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', 1, 1)
	close:SetScript('OnClick', function() Set(false) end)
	ns.GlobeFit(close, 'knob')
	panel.close = close
	panel.rows = {}
	panel:Hide()
	return panel
end

-- (zone: false for the zones for your level)
local function Lay(zone)
	local p = Panel()
	local s = ns.TextScale()
	local ui = zone and ns.MapOfZone(zone)
	local lines = zone and Lines(zone, ui) or Next()
	shown = { zone = zone, lines = lines, at = GetTime() }
	p.title:SetText(not zone and ('Zones For Level %d'):format(ns.MyLevel() or 0) or ns.CartoucheHigh() and 'What Is Here' or G.ZoneName(zone))      -- (the zone's scroll has its name)
	p.levels:SetText(zone and Levels(ui) or '')
	local y = PAD
	p.title:ClearAllPoints()
	p.title:SetPoint('TOPLEFT', p, 'TOPLEFT', PAD, -y)
	y = y + ceil(ns.TextHigh(p.title)) + 2
	p.levels:ClearAllPoints()
	p.levels:SetPoint('TOPLEFT', p, 'TOPLEFT', PAD, -y)
	if p.levels:GetText() ~= '' then y = y + ceil(ns.TextHigh(p.levels)) end
	y = y + 5
	local wide = max(LEAST * s, ns.TextWide(p.title) + 18, ns.TextWide(p.levels))
	local icon = floor(ICON * s + 0.5)
	for i, line in ipairs(lines) do
		local row = Row(i)
		row.line = line
		if line.p then
			line.go, line.says = function() ns.GoToPlace({ name = line.name, kind = line.kind, p = line.p }, true) end, 'go there'
		elseif line.log then
			line.go, line.says = function() ns.Set('globeQuestLog', true) end, 'open the quest log'
		elseif line.click then
			line.go, line.says = function() line.click() shown = nil G.Changed() end, line.does
		end
		row.icon:SetSize(icon, icon)
		row.icon:SetShown(line.icon and true or false)
		if line.icon then
			local tint = line.tint or { 1, 1, 1 }
			row.icon:SetTexture(Marks.Icon(line.icon))
			row.icon:SetVertexColor(tint[1], tint[2], tint[3])
		end
		row.text:ClearAllPoints()
		row.text:SetPoint('LEFT', row, 'LEFT', line.icon and icon + 6 or 1, 0)
		row.text:SetText(line.text)
		local far = line.far or ''
		if line.p then
			local map, x, yy = Marks.Place(line.p)
			far = map and ns.Away(map, x, yy) or ''
		end
		row.far:SetText(far)
		wide = max(wide, icon + 6 + ns.TextWide(row.text) + (far ~= '' and ns.TextWide(row.far) + 14 or 0))
		local high = max(icon, ceil(ns.TextHigh(row.text))) + GAP
		row.y, row.high = y, high
		y = y + high
		row:Show()
	end
	wide = floor(wide + 4)
	for i, row in ipairs(p.rows) do
		if lines[i] then
			row:SetSize(wide, row.high)
			row:ClearAllPoints()
			row:SetPoint('TOPLEFT', p, 'TOPLEFT', PAD, -row.y)
		else
			row.line = nil
			row:Hide()
		end
	end
	p:SetSize(wide + 2 * PAD, y + PAD - GAP)
end

ns.GlobeOn('paint', function(r)
	local zone
	local on = On() and not (ns.FlatOn and ns.FlatOn()) and not (ns.PhotoOn and ns.PhotoOn()) and not (ns.GlobeCovered and ns.GlobeCovered())
	if on then zone = select(2, ns.ZoneInView(r)) or false else
		if panel then panel:Hide() end
		return
	end
	if not shown or shown.zone ~= zone then Lay(zone) end
	if not panel:IsShown() then
		panel:Show()
		ns.GlobePanelsPlace()
	end
end)

ns.GlobeOn('frame', function()
	if shown and panel:IsShown() and GetTime() - shown.at > EVERY then Lay(shown.zone) end
end)
ns.GlobeOn('hide', function() shown = nil end)
ns.GlobeOn('tools', function(root)
	if root.CreateCheckbox then root:CreateCheckbox('What Is Here', On, ns.HereToggle) else root:CreateButton('What Is Here', ns.HereToggle) end
end)

-- For the checks outside the game.
function ns.HereState()
	local out = { on = On(), shown = panel and panel:IsShown() or false, panel = panel, lines = {} }
	if not out.shown then return out end
	out.title, out.levels = panel.title:GetText(), panel.levels:GetText()
	for i in ipairs(shown and shown.lines or {}) do
		local row = panel.rows[i]
		out.lines[i] = { text = row.text:GetText(), far = row.far:GetText(), row = row, says = row.line.says }
	end
	return out
end
