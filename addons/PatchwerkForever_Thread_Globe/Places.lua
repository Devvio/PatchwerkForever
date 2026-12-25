-- Globe (Thread): places, people and words.
--
--   places       the towns and landmarks of the zone at the middle of the picture, and its dungeon and
--                raid entrances, with the game's own icons and names, from zone level in
--   directions   the flag the game puts on the map when a city guard tells you the way
--   battlegrounds  on a battleground's own flat map: its places, flags and vehicles
--   your death   while you are dead: your corpse, and the spirit healer the game would send you to.
--                (The game's own map marks the corpse only.)
--   your group   the members of your party or raid, each in their class's colour, grey when dead
--   words        the zone's levels by its name, coloured as the game colours them for your level; under
--                the name, the smaller place the pointer is over (a town, a camp, a pass); and at the
--                picture's lower edge your coordinates and the pointer's, on the zone's own map
--
-- A map's levels and their colour are also what Wash.lua colours the zones by (ns.MapLevels,
-- ns.LevelColour): asked the same way, kept in the same place, coloured by the same rule.
--
-- With keys or a gamepad the pointer is the middle of the picture, here as everywhere: the place named
-- and the coordinates shown are those at the cross, and Next Mark steps through these marks too.
local ADDON, ns = ...
if not (ns.linked and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks
local Guides = ns.Base.Guides

local VIEW = G.VIEW
local ZONE_FROM = VIEW * 1.2          -- places, and the smaller place's name, are shown from this zoom in
local POI_ICONS = 'Interface\\Minimap\\POIIcons'      -- the game's sheet of place icons
local GREY, PALE = { 0.6, 0.6, 0.6 }, { 0.62, 0.86, 1 }
local TRIES = 12                      -- how often a zone's levels are asked for before it is left without
local WITHIN = { r = 1, g = 0.82, b = 0 }             -- the colour of levels you are within (the game's yellow)

local function Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a, b, c, d = pcall(fn, ...)
	if ok then return a, b, c, d end
	return nil
end

-- A value the game lets an addon read (in a fight it may hand over one that can only be passed on).
local Plain = ns.Plain

local function XY(pos)
	if not Plain(pos) or type(pos) ~= 'table' then return nil end
	local x, y = pos.x, pos.y
	if pos.GetXY then x, y = pos:GetXY() end
	if Plain(x) and Plain(y) and type(x) == 'number' and type(y) == 'number' then return x, y end
	return nil
end

-- One of the game's own words, where this client has it.
local function Word(global, ours)
	local text = rawget(_G, global)
	return type(text) == 'string' and text ~= '' and text or ours
end

---------------------------------------------------------------------------
-- Places
---------------------------------------------------------------------------
local poi = rawget(_G, 'C_AreaPoiInfo') or {}
local journal = rawget(_G, 'C_EncounterJournal') or {}
local minimap = rawget(_G, 'C_Minimap') or {}

-- A place's picture: the game's named one where it gives a name this client knows, else its piece of
-- the game's sheet of place icons, else one of ours.
local function Picture(m, info, ours)
	if type(info.atlasName) == 'string' and info.atlasName ~= '' then m.atlas = info.atlasName end
	m.icon = Marks.Icon(ours)
	if type(info.textureIndex) == 'number' then
		local x1, x2, y1, y2 = Ask(minimap.GetPOITextureCoords, info.textureIndex)
		if type(x1) == 'number' and type(y2) == 'number' and x1 < x2 and y1 < y2 then
			m.icon, m.coords = POI_ICONS, { x1, x2, y1, y2 }
		end
	end
	return m
end
ns.PlacePicture = Picture

-- Where a mark goes, given a place on one of the game's maps (0 to 1 across and down): its place in
-- the globe's world; or, for a map that is no part of that world (a battleground's), its place on that
-- map itself, shown while the map is up flat. Neither: the mark has nowhere to be and is not shown.
local function At(m, ui, u, v)
	local map, wx, wy = Guides.WorldOf(ui, u, v)
	if map and G.continents[map] then
		m.map, m.x, m.y = map, wx, wy
	elseif ns.FlatMap and ns.FlatMap() == ui then
		m.on, m.u, m.v = ui, u, v
	end
	return m
end

Marks.Source('places', {
	order = 25,
	every = 60,
	Shown = function() return ns.Get('globePlaces') end,
	Key = function(r) return r >= ZONE_FROM and (Marks.ZoneMap()) or 'far' end,
	Fill = function(mark)
		-- (a battleground's own: Battle.lua)
		if Marks.Zoom() < ZONE_FROM or ns.FieldUp and ns.FieldUp() then return end
		local zone = Marks.ZoneMap()
		if not zone then return end
		-- (the places that are always there, and those of an event going on now)
		local seen, names = {}, {}
		for _, list in ipairs({ Ask(poi.GetAreaPOIForMap, zone) or {}, Ask(poi.GetEventsForMap, zone) or {} }) do
			for _, id in ipairs(type(list) == 'table' and list or {}) do
				local info = not seen[id] and Ask(poi.GetAreaPOIInfo, zone, id)
				seen[id] = true
				local x, y = XY(type(info) == 'table' and info.position)
				if x and type(info.name) == 'string' and info.name ~= '' then
					local words = type(info.description) == 'string' and info.description ~= '' and { info.description } or nil
					mark(Picture(At({ size = 18, rank = 24, from = ZONE_FROM, name = info.name, what = 'Place', lines = words,
						click = ns.TownPress and ns.TownPress(info.name), does = ns.TownPress and ns.TownPress(info.name) and { 'what is there' } or nil }, zone, x, y), info, 'place'))
					names[info.name] = true
				end
			end
		end
		if ns.TownsMarked then ns.TownsMarked(names) end
		for _, info in ipairs(Ask(journal.GetDungeonEntrancesForMap, zone) or {}) do
			local x, y = XY(type(info) == 'table' and info.position)
			if x and type(info.name) == 'string' and info.name ~= '' then
				local raid = info.atlasName == 'Raid'
				-- (a click on it opens the dungeon's own map, where the game has the pictures for one: Inside.lua)
				local inside = ns.InsideNamed and ns.InsideNamed(info.name)
				seen[inside or info.name] = true
				mark(Picture(At({ size = 20, rank = 28, from = ZONE_FROM, name = info.name,
					what = raid and Word('RAID', 'Raid') or Word('DUNGEON', 'Dungeon'), does = inside and { 'open its map' } or nil,
					click = inside and function() ns.InsideOpen(inside) end or nil }, zone, x, y), info, 'place'))
			end
		end
		-- (those the journal leaves out: Find.lua)
		for _, one in ipairs(ns.DungeonDoors()) do
			if one.old and one.zone == nil then
				local _, at = ns.G.ZoneAt(one.p)
				one.zone = at and ns.MapOfZone(at) or false
			end
			if one.old and one.zone == zone and not seen[one.dungeon] then
				mark({ p = one.p, icon = Marks.Icon('door'), size = 20, rank = 28, from = ZONE_FROM, name = one.name, what = one.kind, does = { 'open its map' }, click = function() ns.InsideOpen(one.dungeon) end })
			end
		end
	end,
})
Marks.On('AREA_POIS_UPDATED', function() Marks.Changed('places') end)

---------------------------------------------------------------------------
-- A guard's directions
---------------------------------------------------------------------------
-- Ask a city guard the way and the game puts a flag on the map at the place. It is asked for on the
-- map at the middle of the picture (the flat map, when one is up) and on the map you are on.
local gossip = rawget(_G, 'C_GossipInfo') or {}

Marks.Source('directions', {
	order = 70,
	every = 10,
	Shown = function() return ns.Get('globePlaces') end,
	Fill = function(mark)
		local asked = {}
		for _, ui in ipairs({ (Marks.ZoneMap()) or false, Ask(C_Map.GetBestMapForUnit, 'player') or false }) do
			if Plain(ui) and type(ui) == 'number' and not asked[ui] then
				asked[ui] = true
				local id = Ask(gossip.GetPoiForUiMapID, ui)
				local info = Plain(id) and type(id) == 'number' and Ask(gossip.GetPoiInfo, ui, id)
				local x, y = XY(type(info) == 'table' and info.position)
				if x then
					local name = type(info.name) == 'string' and info.name ~= '' and info.name or 'Directions'
					mark(Picture(At({ size = 22, rank = 65, keep = true, name = name, what = 'The Way A Guard Gave You' }, ui, x, y), info, 'place'))
					return
				end
			end
		end
	end,
})
Marks.On('DYNAMIC_GOSSIP_POI_UPDATED', function() Marks.Changed('directions') end)

---------------------------------------------------------------------------
-- A battleground's flags and vehicles
---------------------------------------------------------------------------
-- On the battleground's own flat map, where the game says they are. (Its graveyards, towers and the
-- like are places, above.) Asked once a second while a flat map is up; out of a battleground the game
-- has none to give.
local pvp = rawget(_G, 'C_PvP') or {}
local MOST_FLAGS = 8

Marks.Source('field', {
	order = 78,
	every = 1,
	Shown = function() return ns.Get('globePlaces') and ns.FlatMap ~= nil and ns.FlatMap() ~= nil end,
	Fill = function(mark)
		local ui = ns.FlatMap()
		if not ui then return end
		local count = Ask(rawget(_G, 'GetNumBattlefieldFlagPositions'))
		for i = 1, Plain(count) and type(count) == 'number' and math.min(count, MOST_FLAGS) or 0 do
			local x, y, picture = Ask(pvp.GetBattlefieldFlagPosition, i, ui)
			if Plain(x) and Plain(y) and type(x) == 'number' and type(y) == 'number' and (x ~= 0 or y ~= 0) then
				local own = Plain(picture) and (type(picture) == 'number' or type(picture) == 'string') and picture ~= 0 and picture ~= ''
				mark(At({ size = 24, rank = 82, keep = true, name = 'Flag', icon = own and picture or Marks.Icon('place') }, ui, x, y))
			end
		end
		for _, v in ipairs(Ask(pvp.GetBattlefieldVehicles, ui) or {}) do
			if type(v) == 'table' and Plain(v.x) and Plain(v.y) and type(v.x) == 'number' and type(v.y) == 'number' then
				mark(At({ size = 22, rank = 76, keep = true, icon = Marks.Icon('place'),
					name = Plain(v.name) and type(v.name) == 'string' and v.name ~= '' and v.name or nil,
					atlas = Plain(v.atlas) and type(v.atlas) == 'string' and v.atlas ~= '' and v.atlas or nil,
					tint = v.isAlive == false and GREY or nil }, ui, v.x, v.y))
			end
		end
	end,
})

---------------------------------------------------------------------------
-- Your death
---------------------------------------------------------------------------
local death = rawget(_G, 'C_DeathInfo') or {}

local function Dead(unit)
	local dead = UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit)
	return Plain(dead) and dead and true or false
end

Marks.Source('death', {
	order = 85,
	every = 2,
	Shown = function() return ns.Get('globePlaces') and Dead('player') end,
	Fill = function(mark)
		-- (each continent's own map is asked: the corpse may lie on another than the one your ghost is on)
		local corpse, healer
		for map in pairs(G.continents) do
			local continent = G.UiMap(map)
			if continent then
				local x, y = XY(Ask(death.GetCorpseMapPosition, continent))
				if x and not corpse then
					local on, wx, wy = Guides.WorldOf(continent, x, y)
					corpse = { map = on, x = wx, y = wy, icon = Marks.Icon('grave'), size = 24, rank = 90, keep = true,
						name = Word('CORPSE', 'Corpse'), lines = { 'Go back to it to live again.' } }
				end
				x, y = XY(Ask(death.GetDeathReleasePosition, continent))
				if x and not healer then
					local on, wx, wy = Guides.WorldOf(continent, x, y)
					healer = { map = on, x = wx, y = wy, icon = Marks.Icon('place'), tint = PALE, size = 20, rank = 70, keep = true,
						name = Word('SPIRIT_HEALER', 'Spirit Healer') }
				end
			end
		end
		if healer then mark(healer) end
		if corpse then mark(corpse) end
	end,
})
for _, event in ipairs({ 'PLAYER_DEAD', 'PLAYER_ALIVE', 'PLAYER_UNGHOST', 'CORPSE_POSITION_UPDATE' }) do
	Marks.On(event, function() Marks.Changed('death') end)
end

---------------------------------------------------------------------------
-- Your group
---------------------------------------------------------------------------
local function InGroup()
	return IsInGroup ~= nil and IsInGroup() and true or false
end

-- The others of your group: { { unit, name, class (its word, or nil), colour (its class's, or nil), dead, off (not online),
-- party (they are in your own party, in a raid too), map, x, y (the land and place), p (that on the globe), there (the zone
-- a raid's roster has for them) }, ... };
-- no place for one the game says nothing of: ns.GroupWhere has what else there is to say.
function ns.GroupPeople()
	local out = {}
	if not InGroup() then return out end
	local raid = IsInRaid ~= nil and IsInRaid() and true or false
	local colours = rawget(_G, 'RAID_CLASS_COLORS')
	local roster = raid and rawget(_G, 'GetRaidRosterInfo')
	local mine
	for i = 1, raid and (GetNumGroupMembers and GetNumGroupMembers() or 40) or 4 do
		local unit = (raid and 'raid' or 'party') .. i
		if UnitExists(unit) then
			local party, there
			if roster then _, _, _, party, _, _, _, there = pcall(roster, i) end
			if UnitIsUnit(unit, 'player') then
				mine = party
			else
				local name = UnitName(unit)
				local class, token = UnitClass(unit)
				local colour = Plain(token) and type(colours) == 'table' and colours[token]
				local on = UnitIsConnected and UnitIsConnected(unit)
				local one = { unit = unit, name = Plain(name) and type(name) == 'string' and name ~= '' and name or 'Group member', dead = Dead(unit), party = party, there = there,
					off = Plain(on) and on == false or false,
					class = Plain(class) and type(class) == 'string' and class or nil, colour = type(colour) == 'table' and { colour.r, colour.g, colour.b } or nil }
				one.map, one.x, one.y = ns.UnitGround(unit)
				one.p = Marks.Where(one.map, one.x, one.y)
				out[#out + 1] = one
			end
		end
	end
	for _, one in ipairs(out) do one.party = not raid or mine ~= nil and one.party == mine end
	return out
end

-- Where one of them is, in words, and in yards where that is known: how far from you, or what else the game says of them.
function ns.GroupWhere(one)
	if one.off then return 'offline', nil end
	local far, yards, near = ns.Away(one.map, one.x, one.y)
	if yards then return yards < 20 and 'beside you' or far, yards, yards < 20 and 'beside you' or near end
	local zone = one.p and select(2, G.ZoneAt(one.p))
	if zone then return 'in ' .. G.ZoneName(zone), nil end
	local there = one.there
	local here = GetRealZoneText and GetRealZoneText()
	if Plain(there) and type(there) == 'string' and there ~= '' and not (Plain(here) and there == here) then return 'in ' .. there, nil end
	local within, told = Ask(UnitInRange, one.unit)
	if Plain(within) and Plain(told) and told and within then return 'within 40 yards', nil end
	local seen = Ask(UnitIsVisible, one.unit)
	if Plain(seen) and seen == true then return 'near you', nil end
	return 'place not known', nil
end

Marks.Source('people', {
	order = 80,
	every = 1,                       -- (they walk)
	Shown = function() return ns.Get('globePeople') and InGroup() end,
	Fill = function(mark)
		for _, one in ipairs(ns.GroupPeople()) do
			if one.map then
				-- (named on a flat map: those of your party, and in a raid whoever is down)
				mark({ map = one.map, x = one.x, y = one.y, icon = Marks.Icon(one.dead and 'dead' or 'person'), size = one.dead and not one.p and 24 or 16, rank = one.dead and 76 or 75, name = one.name, unit = one.unit, free = not one.p,
					words = one.dead and one.name .. ', dead' or one.party and one.name or nil,
					lines = one.dead and { Word('DEAD', 'Dead') } or {}, what = one.class and (one.class .. ', In Your Group') or 'In Your Group',
					tint = one.dead and (one.p and GREY or PALE) or one.colour })
			end
		end
	end,
})
Marks.On('GROUP_ROSTER_UPDATE', function() Marks.Changed('people') end)

---------------------------------------------------------------------------
-- Words: a zone's levels, the smaller place, coordinates
---------------------------------------------------------------------------
-- The point of the sphere pointed at: under the pointer, or with keys at the middle of the picture.
-- (whether there is one, and where in the picture)
local function Spot()
	if G.ByKeys() then return true, 0, -G.Lift() end
	local _, view = G.Frames()
	if view and view:IsMouseOver() and not (ns.GlobeCovered and ns.GlobeCovered()) then return true, G.Pointer() end
	return false
end
local function Pointed()
	local on, x, y = Spot()
	return on and G.Under(x, y) or nil
end

local levels, asked = {}, {}          -- by one of the game's zone maps: { least, most }, or false where the game gives none

-- The levels of one of the game's zone maps: { least, most }; false where the game gives none (a city)
-- or has not answered after being asked TRIES times; nil while it has not answered yet.
local function MapLevels(ui)
	if levels[ui] ~= nil then return levels[ui] end
	if type(C_Map.GetMapLevels) ~= 'function' then
		levels[ui] = false
		return false
	end
	local least, most = Ask(C_Map.GetMapLevels, ui)
	if Plain(least) and Plain(most) and type(least) == 'number' and type(most) == 'number' then
		levels[ui] = least > 0 and most >= least and { least, most } or false
	else
		asked[ui] = (asked[ui] or 0) + 1
		if asked[ui] >= TRIES then levels[ui] = false end
	end
	return levels[ui]
end
ns.MapLevels = MapLevels

-- The game's own map of a zone, by its name: the zones of each continent's map, and those of Covers.lua.
local mapOf
function ns.MapOfZone(zone)
	if not mapOf then
		mapOf = {}
		local function Take(ui, name) if type(ui) == 'number' and type(name) == 'string' then mapOf[name] = mapOf[name] or ui end end
		local kind = Enum and Enum.UIMapType and Enum.UIMapType.Zone
		for map in pairs(G.continents) do
			local ui = G.UiMap(map)
			for _, one in ipairs(ui and Ask(C_Map.GetMapChildrenInfo, ui, kind) or {}) do Take(one.mapID, one.name) end
		end
		for _, entry in pairs(ns.COVERS or {}) do
			local info = Ask(C_Map.GetMapInfo, entry.ui)
			if type(info) == 'table' then Take(entry.ui, info.name) end
		end
	end
	return mapOf[G.ZoneName(zone)]
end

-- The levels of a zone: as MapLevels, and false for one the game has no map of.
local function Levels(zone)
	local ui = ns.MapOfZone(zone)
	if not ui then return false end
	return MapLevels(ui)
end

-- A zone's levels: the least, the most; nil where the game does not say.
function ns.ZoneLevels(zone)
	local range = Levels(zone)
	if range then return range[1], range[2] end
end

-- Your level. (When you gain one the game says so a moment before UnitLevel does: the level it names
-- is kept, and counts until UnitLevel has caught up.)
local grown
local function MyLevel()
	local mine = Ask(rawget(_G, 'UnitLevel'), 'player')
	if not (Plain(mine) and type(mine) == 'number') then mine = nil end
	if grown and mine and mine >= grown then grown = nil end       -- (UnitLevel has caught up)
	return grown or mine
end
ns.MyLevel = MyLevel

-- The colour of a zone's levels (red, green, blue): as a quest of its lowest level would be while you
-- are below them, as one a little under its highest once you are above them, and yellow while you are
-- within them.
local function LevelColour(least, most)
	local mine = MyLevel()
	local c
	if mine and type(GetQuestDifficultyColor) == 'function' then
		if mine < least then
			c = Ask(GetQuestDifficultyColor, least)
		elseif mine > most then
			c = Ask(GetQuestDifficultyColor, math.max(1, most - 2))
		end
	end
	if type(c) ~= 'table' or not (type(c.r) == 'number' and type(c.g) == 'number' and type(c.b) == 'number') then c = WITHIN end
	return c.r, c.g, c.b
end
-- Colors For Color Blindness (Level Colors): the game's five colours for levels, from far above you to far
-- below, swapped for five that are told apart without red and green: magenta, orange, yellow, teal, blue.
local GAME_BANDS = { { 'impossible', 1, 0.1, 0.1 }, { 'verydifficult', 1, 0.5, 0.25 }, { 'difficult', 1, 0.82, 0 },
	{ 'standard', 0.25, 0.75, 0.25 }, { 'trivial', 0.5, 0.5, 0.5 } }
local CLEAR = { { 0.90, 0.30, 0.90 }, { 1, 0.58, 0.12 }, { 1, 0.92, 0.25 }, { 0.20, 0.82, 0.80 }, { 0.40, 0.55, 1 } }
-- (which of the five a colour of the game's is)
function ns.LevelBand(r, g, b)
	local colours = rawget(_G, 'QuestDifficultyColors')
	local best, least = 1, nil
	for i, band in ipairs(GAME_BANDS) do
		local c = type(colours) == 'table' and colours[band[1]]
		local br, bg, bb = band[2], band[3], band[4]
		if type(c) == 'table' and type(c.r) == 'number' then br, bg, bb = c.r, c.g, c.b end
		local d = (br - r) ^ 2 + (bg - g) ^ 2 + (bb - b) ^ 2
		if not least or d < least then best, least = i, d end
	end
	return best
end
function ns.LevelTint(r, g, b)
	if ns.Get('globeLevelColors') ~= 'clear' then return r, g, b end
	local c = CLEAR[ns.LevelBand(r, g, b)]
	return c[1], c[2], c[3]
end
ns.LevelColour = function(least, most) return ns.LevelTint(LevelColour(least, most)) end

-- A zone's levels in words, in the colour they have for you: '10-25', with before ('Levels ') in the same colour.
-- (paler where the colour is a dark one, as the red is, so that it is read on the dark panels: globe_contrast.py)
local PALE = 0.38                     -- how light it is at least, of 1
-- How light the eye finds a colour, 0 to 1: green the most, blue the least.
function ns.Light(r, g, b) return 0.2126 * r ^ 2.2 + 0.7152 * g ^ 2.2 + 0.0722 * b ^ 2.2 end
function ns.LevelsText(least, most, before)
	local function Part(v) return math.floor(math.max(0, math.min(1, v)) * 255 + 0.5) end
	local r, g, b = ns.LevelColour(least, most)
	while ns.Light(r, g, b) < PALE do
		r, g, b = r + (1 - r) * 0.1, g + (1 - g) * 0.1, b + (1 - b) * 0.1
	end
	return ('|cff%02x%02x%02x%s%s|r'):format(Part(r), Part(g), Part(b), before or '', least == most and tostring(most) or (least .. '-' .. most))
end

-- The words at the top of the picture for the zone pointed at (Globe.lua asks, and shows them).
function ns.ZoneWords(hover, name)
	local range = Levels(hover.zone)
	if not range then return name end
	local least, most = range[1], range[2]
	return ('%s %s'):format(name, (ns.LevelsText(least, most, '('):gsub('|r$', ')|r')))
end

local function AreaName(hover)
	local id = hover.area
	if not id then return nil end
	local name = Ask(C_Map.GetAreaInfo, id)
	if not (type(name) == 'string' and name ~= '') then name = ns.AREAS and ns.AREAS[id] end
	if type(name) == 'string' and name ~= G.ZoneName(hover.zone) then return name end
	return nil
end

local areaText, coordsText
local shownArea, shownCoords

ns.GlobeOn('paint', function(r)
	local hover = G.Hover()
	local name = hover and r >= ZONE_FROM and AreaName(hover) or nil
	if name and not areaText then
		local _, _, canvas = G.Frames()
		areaText = canvas:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
		ns.GlobeText(areaText, 'Fonts\\FRIZQT__.TTF', 13)
		areaText:SetTextColor(1, 1, 1)
		areaText:SetPoint('TOP', G.ZoneText(), 'BOTTOM', 0, -2)
	end
	if name ~= shownArea then
		shownArea = name
		if name then
			areaText:SetText(name)
			areaText:Show()
		elseif areaText then
			areaText:Hide()
		end
	end
end)

-- A world place as a spot on one of the game's maps, in hundredths across and down.
local function OnMap(uiMap, map, wx, wy)
	local ok, found, pos = pcall(C_Map.GetMapPosFromWorldPos, map, CreateVector2D(wx, wy), uiMap)
	if not (ok and found) then return nil end
	local x, y = XY(pos)
	if x and x >= 0 and x <= 1 and y >= 0 and y <= 1 then return x * 100, y * 100 end
	return nil
end

-- On a flat map that is no part of the globe's world, the place at x, y of the picture: on a battleground's in
-- hundredths, as its players call them out; on a dungeon's, which has no such numbers, how far it is from you.
local function FlatPointed(x, y)
	local u, v = ns.FlatSpot(x, y)
	if u then return ('%.1f, %.1f'):format(u * 100, v * 100) end
	local north, west = ns.InsidePlace(x, y)
	local mn, mw = nil, nil
	if north then mn, mw = ns.InsideMe() end
	if not mn then return nil end
	return (ns.AwayBy(north - mn, west - mw))
end

local function Coordinates()
	local parts = {}
	local flat = ns.FlatOn and ns.FlatOn() and ns.FlatNow()
	if flat and not flat.map then
		local on, x, y = Spot()
		local x0, y0 = XY(not flat.inside and Ask(C_Map.GetPlayerMapPosition, flat.ui, 'player') or nil)
		if x0 and (x0 ~= 0 or y0 ~= 0) then parts[1] = ('Player: %.1f, %.1f'):format(x0 * 100, y0 * 100) end
		local at = on and FlatPointed(x, y)
		if at then parts[#parts + 1] = ('%s: %s'):format(G.ByKeys() and 'Middle' or 'Cursor', at) end
		return table.concat(parts, '    ')
	end
	local mine = Ask(C_Map.GetBestMapForUnit, 'player')
	local x, y = XY(Plain(mine) and mine and Ask(C_Map.GetPlayerMapPosition, mine, 'player'))
	if x then parts[#parts + 1] = ('Player: %.1f, %.1f'):format(x * 100, y * 100) end
	local p = Pointed()
	if p then
		local zone, continent, map, wx, wy = Marks.ZoneMap(p)
		if zone or continent then
			x, y = OnMap(zone or continent, map, wx, wy)
			-- (in a city, its quarter: Quarters.lua)
			local quarter = flat and ns.QuarterAt and ns.QuarterAt(wx, wy)
			if x then parts[#parts + 1] = ('%s: %s%.1f, %.1f'):format(G.ByKeys() and 'Middle' or 'Cursor', quarter and quarter .. ', ' or '', x, y) end
		end
	end
	return table.concat(parts, '    ')
end

local since, again, settled = 0, 0, {}
ns.GlobeOn('frame', function(elapsed)
	since, again = since + (elapsed or 0), again + (elapsed or 0)
	-- (a zone's levels not found yet are asked for again, and its name written again once they are)
	if again > 0.25 then
		again = 0
		local hover = G.Hover()
		if hover and not settled[hover.zone.id] and Levels(hover.zone) ~= nil then
			settled[hover.zone.id] = true
			G.Changed()
		end
	end
	if since < 0.1 then return end
	since = 0
	local text = ns.Get('globeCoords') and ns.Try('the globe', Coordinates) or ''
	if text == shownCoords then return end
	shownCoords = text
	if text ~= '' and not coordsText then
		local _, view, canvas = G.Frames()
		coordsText = canvas:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		ns.GlobeText(coordsText, 'Fonts\\FRIZQT__.TTF', 11)
		coordsText:SetPoint('BOTTOM', view, 'BOTTOM', 0, 8)
	end
	if coordsText then
		coordsText:SetText(text)
		if text ~= '' then coordsText:Show() else coordsText:Hide() end
	end
end)

-- The coordinates' text, once there is one (Fittings.lua puts them on a brass plate).
function ns.GlobeCoordsText() return coordsText end

-- (your level changes how a zone's levels are coloured)
Marks.On('PLAYER_LEVEL_UP', function(level)
	if Plain(level) and type(level) == 'number' then grown = level end
	G.Changed()
end)

-- For the checks outside the game: what is known of the zones' levels is forgotten (Wash.lua adds
-- its own part).
function ns.LevelsForget()
	levels, asked, mapOf, settled, grown = {}, {}, nil, {}, nil
end

-- For the checks outside the game.
function ns.PlacesState()
	return { area = shownArea, coords = shownCoords, areaText = areaText, coordsText = coordsText }
end
