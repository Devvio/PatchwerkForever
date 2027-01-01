-- Globe (Thread): finding a place, and views kept to come back to.
--
--   Find A Place    a box to type in (Go To, the spyglass, its key). It knows the zones, towns, camps and
--                   landmarks of the globe, your quests, the dungeons and raids, the flight points of your
--                   side, and with QuestieDB who offers what (Services.lua) and creatures (Lore.lua). They are listed as you type, each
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
local WIDE = 380                      -- the box's width at Text Size 100 (points)
local LISTED = 60                     -- and found at most: Down, or the mouse wheel, goes on past the last row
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

-- The doors of the dungeons and raids, by the game's own journal; and of those it leaves out, by QuestieDB (old). Asked for
-- once a session, and again now and then while QuestieDB is not there to ask.
local dungeons, again
local function Dungeons()
	if dungeons and not (again and GetTime() > again) then return dungeons end
	dungeons = {}
	local journal = rawget(_G, 'C_EncounterJournal') or {}
	if not (Guides and Guides.WorldOf) then return dungeons end
	local known = {}
	for map in pairs(G.continents) do
		local uiMap = G.UiMap(map)
		for _, zone in ipairs(uiMap and Ask(C_Map.GetMapChildrenInfo, uiMap) or {}) do
			for _, info in ipairs(type(zone) == 'table' and Ask(journal.GetDungeonEntrancesForMap, zone.mapID) or {}) do
				local x, y = XY(type(info) == 'table' and info.position)
				local on, wx, wy
				if x then on, wx, wy = Guides.WorldOf(zone.mapID, x, y) end
				if on then
					local id = ns.InsideNamed and ns.InsideNamed(info.name)
					if id then known[id] = true end
					dungeons[#dungeons + 1] = { name = info.name, dungeon = id, p = Marks.Where(on, wx, wy), kind = info.atlasName == 'Raid' and 'Raid' or 'Dungeon' }
				end
			end
		end
	end
	local spots = ns.DungeonSpots and ns.DungeonSpots()
	again = not spots and ns.QuestieLib() and GetTime() + 5 or nil
	for _, one in ipairs(spots or {}) do
		local id = ns.InsideNamed and ns.InsideNamed(one.name)
		local p = id and not known[id] and Marks.Where(one.map, one.x, one.y)
		if p then dungeons[#dungeons + 1] = { name = ns.ROOMS.maps[id].name, dungeon = id, p = p, kind = ns.ROOMS.maps[id].kind == 2 and 'Raid' or 'Dungeon', old = true } end
	end
	return dungeons
end
ns.DungeonDoors = Dungeons
-- The door of a dungeon with a map of its own, by its number: { name, dungeon, p, kind }, the nearest to you of several; or nil
-- where nobody says.
function ns.DungeonDoor(id)
	local best, least
	local _, me = G.MyPlace()
	for _, one in ipairs(Dungeons()) do
		if one.dungeon == id and one.p then
			local far = me and -G.Dot(me, one.p) or 0
			if not best or far < least then best, least = one, far end
		end
	end
	return best
end
-- The globe turned to it, with its card.
function ns.ToDungeonDoor(id)
	local door = ns.DungeonDoor(id)
	if not door then return ns.Say('Nobody has told the globe where its door is.') end
	ns.FlatClose()
	ns.HereShow(nil)
	ns.GoToPlace(door, true)
end

-- A zone as a place to go to.
function ns.ZonePlace(c, zone)
	G.Outline(c, zone)
	return { name = G.ZoneName(zone), kind = 'Zone', p = zone.mid, reach = zone.reach }
end

-- { { name, p, reach (how much is fitted in the picture), kind }, ... }: made when the box opens; what does not
-- change (zones, places, dungeons and raids) once a session.
local fixed
local function Everything()
	local out, seen
	local function Add(name, p, reach, kind, city)
		if type(name) == 'string' and p and not seen[name .. kind] then
			seen[name .. kind] = true
			out[#out + 1] = { name = name, low = name:lower(), p = p, reach = reach, kind = kind, city = city }
		end
	end
	if not fixed then
		out, seen = {}, {}
		for map, data in pairs(ns.ZONES or {}) do
			local c = G.continents[map]
			for _, zone in ipairs(c and data.zones or {}) do
				local one = ns.ZonePlace(c, zone)
				Add(one.name, one.p, one.reach, one.kind)
				out[#out].zone, out[#out].land = zone, ns.LandKind(zone)
			end
		end
		for _, place in ipairs(ns.NamedPlaces and ns.NamedPlaces() or {}) do Add(place.name, place.p, SPOT, 'Place') end
		-- (the ways into dungeons and raids, as each zone's own map tells of them)
		for _, one in ipairs(Dungeons()) do Add(one.name, one.p, SPOT, one.kind) end
		fixed = out
	end
	out, seen = {}, {}
	for i, one in ipairs(fixed) do out[i] = one end
	for _, one in pairs(ns.FlightPoints and ns.FlightPoints() or {}) do Add(one.name, one.p, SPOT, 'Flight Point') end
	for _, one in ipairs(ns.QuartersKnown and ns.QuartersKnown() or {}) do Add(one.name, one.p, SPOT, one.kind, one.city) end
	for _, one in ipairs(ns.PlacesOfMine and ns.PlacesOfMine() or {}) do Add(one.name, Marks.Where(one.map, one.x, one.y), SPOT, 'Your Place') end
	-- your quests: where the next thing to do for each is
	for _, one in ipairs(ns.QuestPlaces and ns.QuestPlaces() or {}) do Add(one.name, one.p, SPOT, 'Your Quest') end
	return out
end

-- How many slips (a letter wrong, left out, put in, or two changed about) are between what was typed and the
-- beginning of a name, or of a word in it; nil for more than is forgiven.
local lines = { {}, {}, {} }           -- (three lines of the reckoning, used again for each word)
local function Slips(name, want)
	local forgiven = #want >= 7 and 2 or 1
	local least
	local from = 1
	while from do
		local part = name:sub(from, from + #want + 1)
		local before, last, row = nil, lines[1], lines[2]
		for j = 0, #part do last[j] = j end
		for i = 1, #want do
			local letter, best = want:byte(i), i
			row[0] = i
			for j = 1, #part do
				local d = min(last[j] + 1, row[j - 1] + 1, last[j - 1] + (letter == part:byte(j) and 0 or 1))
				if before and j > 1 and letter == part:byte(j - 1) and want:byte(i - 1) == part:byte(j) then d = min(d, before[j - 2] + 1) end
				row[j] = d
				if d < best then best = d end
			end
			before, last, row = last, row, before or lines[3]
			if best > forgiven + 1 then break end          -- (too far off already: two changed about may still save one)
		end
		for j = 0, #part do
			if last[j] <= forgiven and (not least or last[j] < least) then least = last[j] end
		end
		local gap = name:find('[%s%-]', from)
		from = gap and gap + 1
	end
	return least
end

-- The lists of What Is Here's panel by name ("mining", "rare"), each opened at once. words: what else it is found by. Here:
-- whether there is one now, and what goes after its kind (the zone). Needed: two letters of a word of it.
local pages = {}
function ns.FindPage(name, words, Here, Open) pages[#pages + 1] = { name = name, words = (name .. ' ' .. words):lower(), Here = Here, Open = Open } end
-- The zone such a list is about: the one in the picture, else the one you are in.
function ns.ZoneMeant()
	local zone = ns.ZoneInView(G.look.r)
	if zone then return zone end
	local _, me = G.MyPlace()
	return me and select(2, G.ZoneAt(me)) or nil
end
-- All of them that have something to say now: { { name, about (the zone, or ''), Open }, ... }. (Pages.lua)
function ns.FindPages()
	local out = {}
	for _, page in ipairs(pages) do
		local about = page.Here()
		if about then out[#out + 1] = { name = page.name, about = about, Open = page.Open } end
	end
	return out
end
local function Pages(want)
	local out = {}
	for _, page in ipairs(#want >= 3 and pages or {}) do
		if (' ' .. page.words):find(' ' .. want, 1, true) then
			local about = page.Here()
			if about then out[#out + 1] = { name = page.name, kind = about == '' and 'List' or 'List, ' .. about, Open = page.Open } end
		end
	end
	return out
end

-- Before anything is typed: your target, what was found last, and the services asked for most.
local function Last()
	local mine = ns.Mine()
	if type(mine.found) ~= 'table' then mine.found = {} end
	for i = #mine.found, 1, -1 do
		local one = mine.found[i]
		if not (type(one) == 'table' and (type(one.p) == 'table' or type(one.lore) == 'table') and type(one.name) == 'string') then table.remove(mine.found, i) end
	end
	return mine.found
end

local function Usual()
	local out = { ns.LoreTarget() }
	for _, one in ipairs(Last()) do
		if not (out[1] and out[1].name == one.name and out[1].kind == one.kind) then
			-- (a copy: what is written on it as it is shown, as how far it is, is not for keeping)
			local copy = {}
			for k, v in pairs(one) do copy[k] = v end
			copy.about, copy.filled = nil, nil
			out[#out + 1] = copy
		end
	end
	for _, one in ipairs(ns.ServicesUsual and ns.ServicesUsual() or {}) do out[#out + 1] = one end
	return out
end

-- The one place a name means: the name itself, else the shortest that begins with it.
local function Named(list, want)
	local best
	for _, one in ipairs(#want >= 3 and list or {}) do
		if one.p and (one.low == want or one.low:find(want, 1, true) == 1 or one.low:find('the ' .. want, 1, true) == 1) and (not best or #one.name < #best.name) then best = one end
	end
	return best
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
	local lists = Pages(want)
	local by = ns.PlaceByNumbers(text)                -- (45.2 61.3: YourPlaces.lua)
	-- (ratchet to booty bay: the way between two places, Plan.lua)
	local a, b = want:match('^(.-)%s+to%s+(.+)$')
	a, b = a and ns.WayOpen and Named(list, a), b and Named(list, b)
	if a and b and a ~= b then table.insert(lists, 1, { name = ('From %s To %s'):format(a.name, b.name), kind = 'Way', Open = function() ns.WayOpen(b, a) end }) end
	if by then table.insert(lists, 1, { name = by.named and by.name or by.zone or by.name, kind = 'Place', p = by.p, reach = SPOT }) end
	local lore = ns.LoreFor(want, LISTED / 3)   -- (creatures, items and things: Lore.lua)
	if not ns.LandNamed(want) and #found == 0 and #offered == 0 and #lore == 0 and #lists == 0 and #want >= 4 then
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
	-- (desert, snow: the zones of such a land, those for your level first)
	local lands, mine = {}, ns.MyLevel()
	for _, one in ipairs(#want >= 4 and list or {}) do
		if one.land and (' ' .. one.land):find(' ' .. want, 1, true) then
			local low, high = ns.ZoneLevels(one.zone)
			lands[#lands + 1] = { one = one, off = low and mine and max(low - mine, mine - high, 0) or 99 }
		end
	end
	table.sort(lands, function(a, b)
		if a.off ~= b.off then return a.off < b.off end
		return a.one.name < b.one.name
	end)
	-- (a name that is or begins with what was typed, then who offers it, then the rest; and of each of these places first)
	local out = {}
	local function Put(one) if #out < LISTED then out[#out + 1] = one end end
	for _, f in ipairs(found) do if f.rank <= 1 then Put(f.one) end end
	for _, one in ipairs(lists) do Put(one) end
	for _, l in ipairs(lands) do Put(l.one) end
	-- (a name before somebody's trade with the word in it)
	local named = false
	for _, one in ipairs(lore) do named = named or one.rank <= 1 end
	for _, one in ipairs(offered) do if not (named and one.rank == 2) then Put(one) end end
	for _, one in ipairs(lore) do if one.rank <= 1 then Put(one) end end
	for _, one in ipairs(offered) do if named and one.rank == 2 then Put(one) end end
	for _, f in ipairs(found) do if f.rank > 1 then Put(f.one) end end
	for _, one in ipairs(lore) do if one.rank > 1 then Put(one) end end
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

-- How much is shown round a place. Of a spot in the open land there is nothing to know it by close to: so much of the land
-- that you are in the picture too where you are near, and else that there are names in it. In a town its houses say where it is.
local CLOSE, TOWN = 0.006, 0.008
local LAND, BY_YOU, FURTHER = 420, 1400, 650        -- yards: at least; how far you may be to be in it; with you further off
local function Reach(one)
	if (one.reach or 0) > CLOSE then return one.reach end
	local area, _, zone = ns.AreaAt(one.p)
	local town = area and ns.TownNamed and ns.TownNamed(area)
	if town and town.town or zone and ns.CITY_SIDES and ns.CITY_SIDES[ns.MapOfZone(zone) or 0] then return TOWN end
	local _, yards = ns.AwayFrom(one.p)
	return (yards and yards < BY_YOU and max(LAND, yards * 1.15) or FURTHER) / G.RW
end

-- Turn the globe to one, and remember it among the last. plain: with no ring there (Go To: GoTo.lua).
local function Remember(one)
	local last, lore = Last(), one.lore
	for i = #last, 1, -1 do
		if last[i].name == one.name and last[i].kind == one.kind then
			lore = lore or last[i].lore           -- (gone to from its own page: it still has one)
			table.remove(last, i)
		elseif i >= LAST then
			table.remove(last, i)
		end
	end
	local p = one.p
	table.insert(last, 1, { name = one.name, kind = one.kind, p = p and { p[1], p[2], p[3] }, reach = one.reach, dungeon = one.dungeon, city = one.city, lore = lore })
end
local function Go(one, plain)
	if one.Open then return one.Open() end
	-- (an item is no place, and of some creatures nobody knows the place: their page tells what there is, LorePage.lua)
	if one.lore and ns.LoreKnown() then ns.LoreFill(one) end
	if one.lore and not one.p then
		Remember(one)
		if ns.LoreOpen then ns.LoreOpen(one.lore.kind, one.lore.ids, one.name, nil, true) end
		return
	end
	found = not plain and { name = one.name, p = one.p, at = GetTime(), kind = one.kind } or nil
	Marks.Changed('found')
	ns.UndoLook()
	-- (a city's quarter is on that city's own map: Quarters.lua)
	local shown = one.city and ns.FlatOpen(one.city) and ns.FlatOn() and ns.QuarterGo(one.name)
	if not shown then G.GlideTo(one.p, G.FitRadius(Reach(one))) end
	if one.kind == 'Next Stop' then return end           -- (it is another tomorrow, and has a ring and a tooltip of its own)
	Remember(one)
	if shown then return end
	if one.lore and ns.LoreOpen then ns.LoreOpen(one.lore.kind, one.lore.ids, one.name, nil, true) end
	if one.kind ~= 'Zone' and ns.Card then ns.Card({ name = one.name, what = one.kind, p = one.p, ring = plain, inside = one.dungeon }) end
end
ns.GoToPlace, ns.LastPlaces = Go, Last

-- What a listed one is, and how far from you.
local function About(one)
	-- (one looked up: Lore.lua; worked out as it is shown, and again when you may have moved)
	if one.lore then
		if not one.filled or GetTime() - one.filled > 20 then ns.LoreFill(one) end
		return one.about or one.kind
	end
	if one.kind == 'Zone' then return one.land and 'Zone, ' .. one.land or 'Zone' end
	if not one.p then return one.kind end
	local far = ns.AwayFrom(one.p)
	return far ~= '' and (one.kind .. ', ' .. far) or one.kind
end
ns.PlaceAbout = About

---------------------------------------------------------------------------
-- The box
---------------------------------------------------------------------------
local function Hint() return ns.LoreKnown() and 'Place, item, creature ...' or 'Place, quest, dungeon ...' end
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
	edit:SetPoint('TOPLEFT', box, 'TOPLEFT', 14, 0)
	edit:SetAutoFocus(false)
	box.edit = edit
	box.hint = edit:CreateFontString(nil, 'OVERLAY', 'GameFontDisableSmall')
	ns.PanelWords(box.hint, 'small', 'stone')
	box.hint:SetPoint('LEFT', edit, 'LEFT', 4, 0)
	box.rows = {}
	for i = 1, MOST + 1 do                -- (the last tells how many more there are)
		local row = CreateFrame('Button', nil, box)
		row.text = row:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		ns.PanelWords(row.text, 'line', 'stone')
		row.text:SetPoint('LEFT', row, 'LEFT', 4, 0)
		row.text:SetPoint('RIGHT', row, 'RIGHT', -4, 0)
		row.text:SetJustifyH('LEFT')
		row.text:SetWordWrap(false)
		local lit = row:CreateTexture(nil, 'HIGHLIGHT')
		lit:SetAllPoints(row)
		lit:SetColorTexture(1, 0.82, 0.3, 0.2)
		row:SetScript('OnClick', function(self)
			box.Take(self.one)
		end)
		row:Hide()
		box.rows[i] = row
	end
	-- (the letters to press in place of a keyboard: Letters.lua)
	local abc = CreateFrame('Button', nil, box)
	abc:SetSize(36, 22)
	ns.Reach(abc, 3)
	abc.text = abc:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	abc.text:SetPoint('CENTER', abc, 'CENTER', 0, 0)
	ns.PanelWords(abc.text, 'small', 'stone')
	abc.text:SetText('ABC')
	local ground = abc:CreateTexture(nil, 'BACKGROUND', nil, 2)
	ground:SetAllPoints(abc)
	ground:SetColorTexture(0.24, 0.17, 0.10, 1)
	abc:SetPoint('TOPRIGHT', box, 'TOPRIGHT', 0, -1)
	abc:SetScript('OnClick', function()
		ns.TipOff()
		ns.LettersToggle()
	end)
	abc:SetScript('OnEnter', function(self) ns.Tip(self, 'ANCHOR_TOP', { name = 'Letters', lines = 'A grid of letters to press, for finding a place without a keyboard.' }) end)
	abc:SetScript('OnLeave', ns.TipOff)
	box.abc = abc
	-- (the one Enter goes to: Up and Down move it)
	local function Choose(n)
		box.at = max(1, min(n, max(1, #box.list)))
		-- (past the last row, or before the first: the list moves under them)
		local most = box.rowsShown or MOST
		box.from = max(1, min(box.at, max(box.from or 1, box.at - most + 1)))
		for i, row in ipairs(box.rows) do
			local one = i <= most and box.list[box.from + i - 1] or nil
			local left = #box.list - (box.from + most - 1)
			row.one = one
			if one then
				row.text:SetText(('%s  ' .. ns.SOFT):format(one.name, one.about and not one.lore and one.about or About(one)))
			elseif i == most + 1 and box.note then
				row.text:SetText(ns.SOFT:format(box.note))
			elseif i == most + 1 and (left > 0 or box.from > 1) then
				row.text:SetText(ns.SOFT:format(left > 0 and ('and %d more: Down, or the mouse wheel'):format(left) or 'the end of the list'))
			else
				row.text:SetText('')
			end
			row:SetShown(row.text:GetText() ~= '')
			row:EnableMouse(one ~= nil)
			ns.RowLit(row, one and one == box.list[box.at] and 'lit' or nil)
		end
	end
	box:EnableMouseWheel(true)
	box:SetScript('OnMouseWheel', function(_, by)
		local most = box.rowsShown or MOST
		box.from = max(1, min((box.from or 1) - by * 3, #box.list - most + 1))
		Choose(max(box.from, min(box.at, box.from + most - 1)))
	end)
	-- (a name asked for: what is written, or its usual one; then those offered that begin with it)
	local function Names(ask, text)
		text = (text or ''):match('^%s*(.-)%s*$')
		local low, out = text:lower(), {}
		if text ~= '' then
			-- (the pressed letters are all small: each word of a name begins with a large one)
			if text == low then text = text:gsub(ns.LettersOn() and '%f[%w\']%l' or '^%l', string.upper) end
			out[1] = { name = text, about = 'as you wrote it' }
		end
		for _, name in ipairs(ask.names) do
			if name:lower():sub(1, #low) == low then out[#out + 1] = { name = name, about = ask.about } end
		end
		return out
	end
	local function List()
		box.list = box.ask and box.ask.names and Names(box.ask, edit:GetText()) or Matching(box.all or {}, edit:GetText())
		box.hint:SetText(box.ask and box.ask.hint or Hint())
		if (edit:GetText() or '') == '' then box.hint:Show() else box.hint:Hide() end
		-- (as large as its words are: Text Size)
		local s = math.max(1, ns.TextScale())
		local step = math.floor(22 * s + 0.5)
		local vw, vh = G.Size()
		local wide = min(WIDE * s, vw - 24)
		box:SetWidth(wide)
		edit:SetWidth(wide - 56)
		local down = 26 + ns.LettersLay(s)
		-- (as many as there is room for in the picture)
		local room = max(2, math.floor((vh - 24 - down) / step))
		for i, row in ipairs(box.rows) do
			row:SetSize(wide - 13, step)
			row:ClearAllPoints()
			row:SetPoint('TOPLEFT', box, 'TOPLEFT', 5, -down - (i - 1) * step)
		end
		-- (and a line for how many more there are, or that more names are still being read)
		local typed = not (box.ask and box.ask.names) and #(edit:GetText() or '') or 0
		box.note = typed > 2 and ns.LoreReading() and 'Looking for more ...'
			or typed > 2 and #box.list == 0 and (ns.LoreKnown() and 'Nothing by that name.' or 'No place by that name. With QuestieDB: creatures and items too.') or nil
		local more = (box.note or #box.list > min(room, MOST)) and 1 or 0
		room = min(room - more, MOST)
		box.rowsShown, box.from = min(room, #box.list), 1
		back:SetPoint('BOTTOMRIGHT', box, 'BOTTOMRIGHT', 6, -(down - 26) - 6 - (box.rowsShown + more) * step)
		Choose(1)
	end
	box.List, box.Choose = List, Choose
	function box.Go()
		box.Take(box.list and box.list[box.at or 1])
	end
	function box.Take(one)
		local ask = box.ask
		box:Hide()
		if one and ask then ask.Done(ask.names and one.name or one) elseif one then Go(one) end
	end
	box:SetScript('OnHide', function() box.ask = nil end)
	edit:SetScript('OnTextChanged', function() List() end)
	edit:SetScript('OnEnterPressed', box.Go)
	if edit.SetAltArrowKeyMode then edit:SetAltArrowKeyMode(false) end      -- (Up and Down without Alt)
	edit:SetScript('OnArrowPressed', function(_, key)
		if key == 'UP' then Choose(box.at - 1) elseif key == 'DOWN' then Choose(box.at + 1) end
	end)
	edit:SetScript('OnEscapePressed', function() box:Hide() end)
	-- (an item of yours, dropped here or Shift-clicked while this is open: its page. LoreBag.lua)
	edit:SetScript('OnReceiveDrag', function() ns.LoreDrop() end)
	edit:SetScript('OnMouseDown', function() ns.LoreDrop() end)
	edit:SetScript('OnEnter', function(self)
		if not ns.LoreKnown() then return end
		ns.Tip(self, 'ANCHOR_TOP', { name = 'Find A Place', lines = { 'A place, a quest, a creature, an item or a thing that stands there, by its name.',
			'An item of yours: drop it here, or Shift-click it.' } })
	end)
	edit:SetScript('OnLeave', ns.TipOff)
	box:Hide()
	return box
end

function ns.FindBox() return Box() end
function ns.FindShown() return box and box:IsShown() or false end

-- ask: a name is asked for in place of a place: { hint =, names = { those offered, the usual one first }, about = what they
-- are, Done = function(name) }. The same box, so it is written with keys, pressed with the mouse or a gamepad (Letters.lua).
function ns.FindAPlace(ask)
	local b = Box()
	b:Hide()
	b.ask = type(ask) == 'table' and ask or nil
	b.all = b.ask and b.ask.names and {} or Everything()
	b.edit:SetText('')
	b.List()
	b:Show()
	-- (with a gamepad the letters are pressed: a box that listens would keep the keys of who also has a keyboard)
	if ns.Using() ~= 'pad' and b.edit.SetFocus then b.edit:SetFocus() elseif b.edit.ClearFocus then b.edit:ClearFocus() end
end

ns.GlobeOn('hide', function() if box then box:Hide() end end)
-- (the list is made again when it is known who offers what)
local function Asked() return box ~= nil and box:IsShown() end
if ns.WorkersFor then ns.WorkersFor(Asked, function() if Asked() then box.List() end end) end

---------------------------------------------------------------------------
-- Saved views
---------------------------------------------------------------------------
local function Views()
	local db = ns.Kept()
	if type(db.views) ~= 'table' then db.views = {} end
	return db.views
end

local function Save(i)
	local look, was = G.look, Views()[i]
	Views()[i] = { lat = look.lat, lon = look.lon, zoom = look.r / G.Least() }
	ns.Did(('This view is kept as view %d.'):format(i), ('view %d as it was'):format(i), function() Views()[i] = was end)
end

local function Back(i)
	local v = Views()[i]
	if type(v) ~= 'table' or type(v.lat) ~= 'number' then
		ns.Say(('There is no view %d yet: Go To has Save This View.'):format(i))
		return
	end
	ns.Toggle(true)
	ns.UndoLook()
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
