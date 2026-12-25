-- Globe (Thread): the Go To menu. What is wanted most often comes first and is one click:
--
--     where you are, your next stop, the inn of your hearthstone, and Find A Place
--     the places you went to last (from here or by Find A Place)
--     your saved views, by what each is of
--     the zones, with their levels, by continent, yours first
--     the maps of cities, battlegrounds, dungeons and raids; the whole globe; the game's own map
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks

local GREY = '%s  |cffa0a0a0%s|r'

local function With(name, words) return words and words ~= '' and GREY:format(name, words) or name end

-- How far a point of the sphere is from you, in words ('' from another continent).
local function Far(p)
	local map, x, y = Marks.Place(p)
	return map and ns.Away and ns.Away(map, x, y) or ''
end

-- The game's own map of a zone, by its name (the zones' maps are those of Covers.lua).
local mapOf
function ns.MapOfZone(zone)
	if not mapOf then
		mapOf = {}
		for _, entry in pairs(ns.COVERS or {}) do
			local ok, info = pcall(C_Map.GetMapInfo, entry.ui)
			if ok and type(info) == 'table' and type(info.name) == 'string' then mapOf[info.name] = entry.ui end
		end
	end
	return mapOf[G.ZoneName(zone)]
end

-- A zone's levels, in the colour they have for you; nil for one that has none (a city).
local function Levels(zone)
	local ui = ns.MapOfZone(zone)
	local levels = ui and ns.MapLevels and ns.MapLevels(ui)
	if not levels then return nil end
	return ns.LevelsText(levels[1], levels[2])
end

local function Continent(root, land)
	local c, data = land.c, land.data
	local sub = root:CreateButton(land.name)
	if sub.SetScrollMode then sub:SetScrollMode(420) end
	sub:CreateButton('All Of ' .. land.name, function()
		if ns.FlatLeave then ns.FlatLeave() end
		G.GlideTo({ G.OnGlobe(c, data.middle[1], data.middle[2]) }, G.FitRadius(data.reach * G.TILE / G.RW))
	end)
	local zones = {}
	for _, zone in ipairs(data.zones) do
		G.Outline(c, zone)
		zones[#zones + 1] = { name = G.ZoneName(zone), kind = 'Zone', p = zone.mid, reach = zone.reach, zone = zone }
	end
	table.sort(zones, function(a, b) return a.name < b.name end)
	for _, one in ipairs(zones) do
		local levels = Levels(one.zone)
		sub:CreateButton(levels and (one.name .. '  ' .. levels) or one.name, function() ns.GoToPlace(one, true) end)
	end
end

local function Build(root)
	local function Line() if root.CreateDivider then root:CreateDivider() end end
	root:CreateTitle('Go To')
	root:CreateButton('Where I Am', function() ns.CenterOnMe() end)
	local at = ns.Next and ns.Next()
	if at then
		root:CreateButton(With('Next Stop: ' .. at.name, ns.Away(at.map, at.x, at.y)), function()
			ns.GoToPlace({ name = at.name, kind = 'Next Stop', p = at.p }, true)
		end)
	end
	local inn, innAt
	if ns.HearthPlace then inn, innAt = ns.HearthPlace() end
	if inn then
		root:CreateButton(With('Hearthstone: ' .. inn, Far(innAt)), function() ns.GoToPlace({ name = inn, kind = 'Place', p = innAt }, true) end)
	end
	root:CreateButton('Find A Place', function() ns.FindAPlace() end)

	local titled
	for _, one in ipairs(ns.LastPlaces()) do
		if type(one) == 'table' and type(one.p) == 'table' and type(one.name) == 'string' and one.kind ~= 'Next Stop' then
			if not titled then
				titled = true
				Line()
				root:CreateTitle('Last Places')
			end
			root:CreateButton(With(one.name, one.kind ~= 'Zone' and Far(one.p) or nil), function() ns.GoToPlace(one, true) end)
		end
	end

	Line()
	root:CreateTitle('Saved Views')
	local views, most = ns.ViewNames()
	for i = 1, most do
		if views[i] then root:CreateButton(('%d: %s'):format(i, views[i]), function() ns.SavedView(i) end) end
	end
	local save = root:CreateButton('Save This View')
	for i = 1, most do
		save:CreateButton(views[i] and With('As ' .. i, 'in place of ' .. views[i]) or ('As ' .. i), function() ns.SaveView(i) end)
	end

	Line()
	root:CreateTitle('Zones')
	local mine = G.MyPlace()
	local lands = {}
	for map, data in pairs(ns.ZONES or {}) do
		local c = G.continents[map]
		if c then lands[#lands + 1] = { c = c, data = data, name = c.name or ('Map ' .. map) } end
	end
	table.sort(lands, function(a, b)
		if (a.c == mine) ~= (b.c == mine) then return a.c == mine end
		return a.name < b.name
	end)
	local best = ns.ZonesForMe and ns.ZonesForMe() or {}
	if #best > 0 then
		local sub = root:CreateButton('Zones For Your Level')
		for _, one in ipairs(best) do
			sub:CreateButton(With(one.name .. '  ' .. ns.LevelsText(one.least, one.most), ns.ZoneFor(one)), function()
				G.Outline(one.c, one.zone)
				ns.GoToPlace({ name = one.name, kind = 'Zone', p = one.zone.mid, reach = one.zone.reach }, true)
			end)
		end
	end
	for _, land in ipairs(lands) do Continent(root, land) end

	Line()
	if ns.FlatMenu then ns.FlatMenu(root:CreateButton('Maps Of Cities And Dungeons')) end      -- (Flat.lua)
	root:CreateButton('The Whole Globe', function()
		if ns.FlatLeave then ns.FlatLeave() end
		local mid = G.Basis()
		G.GlideTo({ mid[1], mid[2], mid[3] }, G.Least())
	end)
	if ns.MapMenu then ns.MapMenu(root) end                -- (the game's own world map: MapKey.lua)
end

-- The menu at a frame: the button's, the book's on the board, or the picture's (its key).
function ns.GoToMenu(owner) G.Menu(owner, Build) end
