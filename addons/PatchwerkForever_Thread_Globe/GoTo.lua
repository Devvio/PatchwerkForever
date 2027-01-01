-- Globe (Thread): the Go To menu. What is wanted most often comes first and is one click:
--
--     where you are, your next stop, the inn of your hearthstone, Ways From Here, and Find A Place
--     the places you went to last (from here or by Find A Place)
--     your saved views, by what each is of
--     the zones, with their levels, by continent, yours first
--     the maps of cities, battlegrounds, dungeons and raids; the whole globe; the game's own map
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G = ns.G

local GREY = '%s  ' .. ns.SOFT

local function With(name, words) return words and words ~= '' and GREY:format(name, words) or name end
ns.With = With                        -- a name, and more of it in grey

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
		ns.UndoLook()
		G.GlideTo({ G.OnGlobe(c, data.middle[1], data.middle[2]) }, G.FitRadius(data.reach * G.TILE / G.RW))
	end)
	local zones = {}
	for _, zone in ipairs(data.zones) do zones[#zones + 1] = { name = G.ZoneName(zone), zone = zone } end
	table.sort(zones, function(a, b) return a.name < b.name end)
	for _, one in ipairs(zones) do
		local levels = Levels(one.zone)
		sub:CreateButton(levels and (one.name .. '  ' .. levels) or one.name, function() ns.GoToPlace(ns.ZonePlace(c, one.zone), true) end)
	end
end

local function Whole()
	ns.UndoLook()
	local mid = G.Basis()
	G.GlideTo({ mid[1], mid[2], mid[3] }, G.Least())
end

local function Build(root)
	local function Line() if root.CreateDivider then root:CreateDivider() end end
	root:CreateTitle('Go To')
	root:CreateButton('Where I Am', function() ns.CenterOnMe() end)
	local at = ns.Next and ns.Next()
	if at then
		root:CreateButton(With('Next Stop: ' .. at.name, (ns.Away(at.map, at.x, at.y))), function()
			ns.GoToPlace({ name = at.name, kind = 'Next Stop', p = at.p }, true)
		end)
	end
	local inn, innAt
	if ns.HearthPlace then inn, innAt = ns.HearthPlace() end
	if inn then
		root:CreateButton(With('Hearthstone: ' .. inn, (ns.AwayFrom(innAt))), function() ns.GoToPlace({ name = inn, kind = 'Place', p = innAt }, true) end)
	end
	if ns.WaysFromHere then root:CreateButton('Ways From Here', function() ns.WaysFromHere() end) end      -- (Ways.lua)
	root:CreateButton('Find A Place', function() ns.FindAPlace() end)
	if ns.PlacesOpen then root:CreateButton('Your Places', ns.PlacesOpen) end      -- (YourPlaces.lua)

	local titled
	for _, one in ipairs(ns.LastPlaces()) do
		if not titled then
			titled = true
			Line()
			root:CreateTitle('Last Places')
		end
		root:CreateButton(With(one.name, one.kind ~= 'Zone' and (one.p and ns.AwayFrom(one.p) or one.kind:lower()) or nil), function() ns.GoToPlace(one, true) end)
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
			sub:CreateButton(With(one.name .. '  ' .. ns.LevelsText(one.least, one.most), ns.ZoneFor(one)), function() ns.GoToPlace(ns.ZonePlace(one.c, one.zone), true) end)
		end
	end
	for _, land in ipairs(lands) do Continent(root, land) end
	if ns.WhichDungeon then root:CreateButton('Dungeons For Your Level', function() ns.WhichDungeon() end) end      -- (WhichDungeon.lua)

	Line()
	if ns.AllMaps then root:CreateButton('All Maps', function() ns.AllMaps() end) end      -- (Atlas.lua)
	if ns.PagesOpen then root:CreateButton('All Pages', function() ns.PagesOpen() end) end      -- (Pages.lua)
	root:CreateButton('The Whole Globe', Whole)
	if ns.MapMenu then ns.MapMenu(root) end                -- (the game's own world map: MapKey.lua)
end

-- By key or gamepad: Where I Am and The Whole Globe; pressed again there, the globe goes back to where it was.
local before                          -- { what, p, r }
local function There(what)
	if what == 'whole' then return G.Whole() end
	local _, me = G.MyPlace()
	local mid = G.Basis()
	return me and G.Dot(mid, me) > math.cos(6 / G.look.r) or false
end
function ns.JumpTo(what)
	if ns.FlatOn and ns.FlatOn() then
		before = nil
	elseif There(what) then
		if before and before.what == what then
			ns.UndoLook()
			G.GlideTo(before.p, before.r)
			before = nil
			return
		end
	else
		before = ns.ViewNow()
		before.what = what
	end
	if what == 'whole' then Whole() else ns.CenterOnMe() end
end
ns.GlobeOn('key', function(what)
	if what ~= 'whole' then return false end
	ns.JumpTo(what)
	return true
end)
ns.GlobeOn('hide', function() before = nil end)

-- The menu at a frame: the button's, the book's on the board, or the picture's (its key).
function ns.GoToMenu(owner) G.Menu(owner, Build) end
