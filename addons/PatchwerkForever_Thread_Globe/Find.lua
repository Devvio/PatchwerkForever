-- Globe (Thread): finding a place, and views kept to come back to.
--
--   Find A Place    a box to type in (Go To, the spyglass, its key). It knows the zones, towns, camps and
--                   landmarks of the globe, your quests, the dungeons and raids, the flight points of your
--                   side, and with QuestieDB who offers what (Services.lua). They are listed as you type, each
--                   with what it is and how far; a slip in the spelling is forgiven. Up and Down choose, Enter
--                   or a click goes there, with a ring there for a while. Before anything is typed it lists
--                   what you found last, and the nearest innkeeper, repairs and trainer
--   saved views     four views to come back to: Go To lists them (Save This View As 1 to 4, and Go To View 1
--                   to 4), and so do key bindings. Kept for every character
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks
local Guides = ns.Base and ns.Base.Guides

local cos, sin, asin, atan2, max, min = math.cos, math.sin, math.asin, math.atan2 or math.atan, math.max, math.min
local MOST = 10                       -- places listed at once
local FOUND_FOR = 30                  -- seconds the ring stays where a found place is
local VIEWS = 4
local SPOT = 0.012                    -- how much is fitted round a place that is a spot (as a zone's reach)
local LAST = 5                        -- places found that are remembered, for each character

---------------------------------------------------------------------------
-- What there is to find
---------------------------------------------------------------------------
local function XY(position)
	if type(position) ~= 'table' then return nil end
	if position.GetXY then return position:GetXY() end
	return position.x, position.y
end

local function Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a = pcall(fn, ...)
	return ok and a or nil
end

local dungeons                        -- (asked for once a session)
local function Dungeons()
	if dungeons then return dungeons end
	dungeons = {}
	local journal = rawget(_G, 'C_EncounterJournal') or {}
	if not (Guides and Guides.WorldOf) then return dungeons end
	for map in pairs(G.continents) do
		local uiMap = G.UiMap(map)
		for _, zone in ipairs(uiMap and Ask(C_Map.GetMapChildrenInfo, uiMap) or {}) do
			for _, info in ipairs(type(zone) == 'table' and Ask(journal.GetDungeonEntrancesForMap, zone.mapID) or {}) do
				local x, y = XY(type(info) == 'table' and info.position)
				local on, wx, wy
				if x then on, wx, wy = Guides.WorldOf(zone.mapID, x, y) end
				if on then dungeons[#dungeons + 1] = { name = info.name, p = Marks.Where(on, wx, wy), kind = info.atlasName == 'Raid' and 'Raid' or 'Dungeon' } end
			end
		end
	end
	return dungeons
end
ns.DungeonDoors = Dungeons

-- { { name, p, reach (how much is fitted in the picture), kind }, ... }: made when the box opens.
local function Everything()
	local out, seen = {}, {}
	local function Add(name, p, reach, kind)
		if type(name) == 'string' and p and not seen[name .. kind] then
			seen[name .. kind] = true
			out[#out + 1] = { name = name, low = name:lower(), p = p, reach = reach, kind = kind }
		end
	end
	for map, data in pairs(ns.ZONES or {}) do
		local c = G.continents[map]
		if c then
			for _, zone in ipairs(data.zones or {}) do
				G.Outline(c, zone)
				Add(G.ZoneName(zone), zone.mid, zone.reach, 'Zone')
			end
		end
	end
	if ns.NamedPlaces then
		for _, place in ipairs(ns.NamedPlaces()) do Add(place.name, place.p, SPOT, 'Place') end
	end
	local taxi = rawget(_G, 'C_TaxiMap')
	if type(taxi) == 'table' and taxi.GetTaxiNodesForMap and Guides and Guides.WorldOf then
		local side = UnitFactionGroup and UnitFactionGroup('player')
		local sides = Enum and Enum.FlightPathFaction or {}
		local horde, alliance = sides.Horde or 1, sides.Alliance or 2
		for map in pairs(G.continents) do
			local uiMap = G.UiMap(map)
			local ok, nodes = pcall(taxi.GetTaxiNodesForMap, uiMap or 0)
			for _, node in ipairs(uiMap and ok and type(nodes) == 'table' and nodes or {}) do
				local theirs = (node.faction == horde and side ~= 'Horde') or (node.faction == alliance and side ~= 'Alliance')
				local x, y = XY(node.position)
				if not theirs and x then
					local m, wx, wy = Guides.WorldOf(uiMap, x, y)
					Add(node.name, m and Marks.Where(m, wx, wy), SPOT, 'Flight Point')
				end
			end
		end
	end
	-- your quests: where the next thing to do for each is
	local log = rawget(_G, 'C_QuestLog') or {}
	for i = 1, Ask(log.GetNumQuestLogEntries) or 0 do
		local info = Ask(log.GetInfo, i)
		if type(info) == 'table' and not info.isHeader and not info.isHidden and type(info.questID) == 'number' and Guides and Guides.QuestPlace then
			local map, x, y = Guides.QuestPlace(info.questID)
			Add(info.title, map and x and Marks.Where(map, x, y), SPOT, 'Your Quest')
		end
	end
	-- the ways into dungeons and raids, as each zone's own map tells of them
	for _, one in ipairs(Dungeons()) do Add(one.name, one.p, SPOT, one.kind) end
	return out
end

-- How many slips (a letter wrong, left out, put in, or two changed about) are between what was typed and the
-- beginning of a name, or of a word in it; nil for more than is forgiven.
local function Slips(name, want)
	local forgiven = #want >= 7 and 2 or 1
	local least
	local from = 1
	while from do
		local part = name:sub(from, from + #want + 1)
		local before, last = nil, {}
		for j = 0, #part do last[j] = j end
		for i = 1, #want do
			local row = { [0] = i }
			for j = 1, #part do
				local same = want:byte(i) == part:byte(j)
				local d = min(last[j] + 1, row[j - 1] + 1, last[j - 1] + (same and 0 or 1))
				if before and j > 1 and want:byte(i) == part:byte(j - 1) and want:byte(i - 1) == part:byte(j) then d = min(d, before[j - 2] + 1) end
				row[j] = d
			end
			before, last = last, row
		end
		for j = 0, #part do
			if last[j] <= forgiven and (not least or last[j] < least) then least = last[j] end
		end
		local gap = name:find('[%s%-]', from)
		from = gap and gap + 1
	end
	return least
end

-- Before anything is typed: what was found last, and the services asked for most.
local function Last()
	local mine = ns.Mine()
	if type(mine.found) ~= 'table' then mine.found = {} end
	return mine.found
end

local function Usual()
	local out = {}
	for _, one in ipairs(Last()) do
		if type(one) == 'table' and type(one.p) == 'table' and type(one.name) == 'string' then out[#out + 1] = one end
	end
	for _, one in ipairs(ns.ServicesUsual and ns.ServicesUsual() or {}) do out[#out + 1] = one end
	return out
end

-- Those whose names have the words typed in them: names that begin with them first, then by name.
local function Matching(list, text)
	local want = (text or ''):lower():gsub('^%s+', ''):gsub('%s+$', '')
	if want == '' then return Usual() end
	-- (the name itself first, then names that begin with it, then a word in them that does, then the rest;
	-- the shorter name first among those)
	local found = {}
	for _, one in ipairs(list) do
		local at = one.low:find(want, 1, true)
		if at then
			local rank = (one.low == want and 0) or (at == 1 and 1) or (one.low:sub(at - 1, at - 1):find('[%s%p]') and 2) or 3
			found[#found + 1] = { one = one, rank = rank }
		end
	end
	-- (nothing by that name: a slip in the spelling is forgiven)
	local offered = ns.ServicesFor and #want >= 2 and ns.ServicesFor(want) or {}
	if #found == 0 and #offered == 0 and #want >= 4 then
		for _, one in ipairs(list) do
			local slips = Slips(one.low, want)
			if slips then found[#found + 1] = { one = one, rank = 3 + slips } end
		end
	end
	table.sort(found, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		if #a.one.name ~= #b.one.name then return #a.one.name < #b.one.name end
		return a.one.name < b.one.name
	end)
	-- (a name that is or begins with what was typed, then who offers it, then the rest)
	local out = {}
	local function Put(one) if #out < MOST then out[#out + 1] = one end end
	for _, f in ipairs(found) do if f.rank <= 1 then Put(f.one) end end
	for _, one in ipairs(offered) do Put(one) end
	for _, f in ipairs(found) do if f.rank > 1 then Put(f.one) end end
	return out
end

---------------------------------------------------------------------------
-- The ring where a found place is
---------------------------------------------------------------------------
local found                           -- { name, p, at }
Marks.Source('found', {
	order = 96,
	every = 2,
	Shown = function() return found ~= nil end,
	Fill = function(mark)
		if GetTime() - found.at > FOUND_FOR then
			found = nil
			return
		end
		mark({ p = found.p, icon = Marks.Icon('ring'), tint = { 1, 0.86, 0.4 }, size = 30, rank = 95, keep = true, name = found.name,
			what = found.kind })
	end,
})

-- Turn the globe to one, and remember it among the last. plain: with no ring there (Go To: GoTo.lua).
local function Go(one, plain)
	found = not plain and { name = one.name, p = one.p, at = GetTime(), kind = one.kind } or nil
	Marks.Changed('found')
	if ns.FlatLeave then ns.FlatLeave() end
	G.GlideTo(one.p, G.FitRadius(one.reach or SPOT))
	local last = Last()
	for i = #last, 1, -1 do
		if i >= LAST or (last[i].name == one.name and last[i].kind == one.kind) then table.remove(last, i) end
	end
	table.insert(last, 1, { name = one.name, kind = one.kind, p = { one.p[1], one.p[2], one.p[3] }, reach = one.reach })
	if one.kind ~= 'Zone' and one.kind ~= 'Next Stop' and ns.Card then ns.Card({ name = one.name, what = one.kind, p = one.p, ring = plain }) end
end
ns.GoToPlace, ns.LastPlaces = Go, Last

-- What a listed one is, and how far from you.
local function About(one)
	if one.kind == 'Zone' then return one.kind end
	local map, x, y = Marks.Place(one.p)
	local far = map and ns.Away and ns.Away(map, x, y) or ''
	return far ~= '' and (one.kind .. ', ' .. far) or one.kind
end

---------------------------------------------------------------------------
-- The box
---------------------------------------------------------------------------
local box
local function Box()
	if box then return box end
	local _, view = G.Frames()
	box = CreateFrame('Frame', nil, view)
	box:SetSize(260, 26)
	box:SetPoint('TOP', view, 'TOP', 0, -10)
	box:SetFrameLevel(view:GetFrameLevel() + 20)
	box:EnableMouse(true)
	local back = box:CreateTexture(nil, 'BACKGROUND')
	back:SetPoint('TOPLEFT', box, 'TOPLEFT', -6, 6)
	back:SetPoint('BOTTOMRIGHT', box, 'BOTTOMRIGHT', 6, -6)
	back:SetColorTexture(0.05, 0.04, 0.03, 0.9)
	box.back = back
	ns.GlobeFit(box, 'panel', { hide = { back }, corner = 12 })
	local edit = CreateFrame('EditBox', nil, box, 'InputBoxTemplate')
	edit:SetSize(240, 22)
	edit:SetPoint('TOP', box, 'TOP', 4, 0)
	edit:SetAutoFocus(true)
	box.edit = edit
	box.hint = edit:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
	ns.PanelWords(box.hint, 'small', 'stone')
	box.hint:SetPoint('LEFT', edit, 'LEFT', 4, 0)
	box.hint:SetText('Place, quest, dungeon, innkeeper ...')
	box.rows = {}
	for i = 1, MOST do
		local row = CreateFrame('Button', nil, box)
		row.text = row:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		ns.PanelWords(row.text, 'line', 'stone')
		row.text:SetPoint('LEFT', row, 'LEFT', 4, 0)
		row.text:SetPoint('RIGHT', row, 'RIGHT', -4, 0)
		row.text:SetJustifyH('LEFT')
		local lit = row:CreateTexture(nil, 'HIGHLIGHT')
		lit:SetAllPoints(row)
		lit:SetColorTexture(1, 0.82, 0.3, 0.2)
		row.on = row:CreateTexture(nil, 'BACKGROUND', nil, 2)
		row.on:SetAllPoints(row)
		row.on:SetColorTexture(1, 0.82, 0.3, 0.16)
		row:SetScript('OnClick', function(self)
			if self.one then
				box:Hide()
				Go(self.one)
			end
		end)
		row:Hide()
		box.rows[i] = row
	end
	-- (the one Enter goes to: Up and Down move it)
	local function Choose(n)
		box.at = max(1, min(n, max(1, #box.list)))
		for i, row in ipairs(box.rows) do
			if i == box.at and row.one then row.on:Show() else row.on:Hide() end
		end
	end
	local function List()
		box.list = Matching(box.all or {}, edit:GetText())
		if (edit:GetText() or '') == '' then box.hint:Show() else box.hint:Hide() end
		-- (as large as its words are: Text Size)
		local s = math.max(1, ns.TextScale())
		local step = math.floor(19 * s + 0.5)
		box:SetWidth(280 * s)
		edit:SetWidth(280 * s - 20)
		for i, row in ipairs(box.rows) do
			local one = box.list[i]
			row.one = one
			row:SetSize(280 * s - 10, step)
			row:ClearAllPoints()
			row:SetPoint('TOPLEFT', box, 'TOPLEFT', 2, -26 - (i - 1) * step)
			if one then
				row.text:SetText(('%s  |cffc8bca4%s|r'):format(one.name, About(one)))
				row:Show()
			else
				row:Hide()
			end
		end
		back:SetPoint('BOTTOMRIGHT', box, 'BOTTOMRIGHT', 6, -6 - #box.list * step)
		Choose(1)
	end
	box.List = List
	edit:SetScript('OnTextChanged', function() List() end)
	edit:SetScript('OnEnterPressed', function()
		local one = box.list and box.list[box.at or 1]
		box:Hide()
		if one then Go(one) end
	end)
	if edit.SetAltArrowKeyMode then edit:SetAltArrowKeyMode(false) end      -- (Up and Down without Alt)
	edit:SetScript('OnArrowPressed', function(_, key)
		if key == 'UP' then Choose(box.at - 1) elseif key == 'DOWN' then Choose(box.at + 1) end
	end)
	edit:SetScript('OnEscapePressed', function() box:Hide() end)
	box:Hide()
	return box
end

function ns.FindAPlace()
	local b = Box()
	b.all = Everything()
	b.edit:SetText('')
	b.List()
	b:Show()
	if b.edit.SetFocus then b.edit:SetFocus() end
end

ns.GlobeOn('hide', function() if box then box:Hide() end end)
-- (who offers what is read a little each frame while the box is open, and the list made again when it is known)
ns.GlobeOn('frame', function()
	if box and box:IsShown() and ns.ServicesRead and ns.ServicesRead() then box.List() end
end)

---------------------------------------------------------------------------
-- Saved views
---------------------------------------------------------------------------
local function Views()
	local db = ns.Kept()
	if type(db.views) ~= 'table' then db.views = {} end
	return db.views
end

local function Save(i)
	local look = G.look
	Views()[i] = { lat = look.lat, lon = look.lon, zoom = look.r / G.Least() }
	ns.Print(('This view is kept as view %d.'):format(i))
end

local function Back(i)
	local v = Views()[i]
	if type(v) ~= 'table' or type(v.lat) ~= 'number' then
		ns.Print(('There is no view %d yet: Go To has Save This View.'):format(i))
		return
	end
	ns.Toggle(true)
	if ns.FlatLeave then ns.FlatLeave() end
	G.GlideTo({ cos(v.lat) * cos(v.lon), cos(v.lat) * sin(v.lon), sin(v.lat) }, max(G.Least(), (tonumber(v.zoom) or 1) * G.Least()))
end

-- What a view is of: the zone or the continent at its middle. (Go To lists the views by that.)
local function Of(v)
	if (tonumber(v.zoom) or 1) <= 1.05 then return 'The Whole Globe' end
	local p = { cos(v.lat) * cos(v.lon), cos(v.lat) * sin(v.lon), sin(v.lat) }
	local _, zone = G.ZoneAt(p)
	if zone then return G.ZoneName(zone) end
	local map = Marks.Place(p)
	return map and G.continents[map].name or 'Open Sea'
end

-- The saved views, { [1 to 4] = what it is of }; and saving over one.
function ns.ViewNames()
	local out = {}
	for i = 1, VIEWS do
		local v = Views()[i]
		if type(v) == 'table' and type(v.lat) == 'number' and type(v.lon) == 'number' then out[i] = Of(v) end
	end
	return out, VIEWS
end
ns.SavedView = Back
ns.SaveView = Save

ns.GlobeOn('key', function(what)
	local i = tonumber(what:match('^view(%d)$'))
	if i then
		Back(i)
		return true
	end
	i = tonumber(what:match('^save(%d)$'))
	if i then
		Save(i)
		return true
	end
	if what == 'find' then
		ns.FindAPlace()
		return true
	end
	return false
end)

-- For the checks outside the game.
function ns.FindState()
	return { shown = box and box:IsShown() or false, list = box and box.list, at = box and box.at, found = found, views = Views() }
end
