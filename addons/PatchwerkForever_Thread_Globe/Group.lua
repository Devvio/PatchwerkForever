-- Globe (Thread): your group in one place.
--
--   Group            a button beside Quest Log while you are in a group (and Your Group in the Tools menu):
--                      Kargal        1,200 yards, The Barrens      a click turns the globe there
--                      Mira          in Gnomeregan (what else the game says, where it gives no place)
--                      Ping A Place, Ping Where I Am, Share My Route, Share This View
--   out of the       a pointer at the picture's edge toward each member of your party who is out of view, in
--   picture          their class's colour with how far; those who stand together share one. A ping out of view
--                    has one too, for as long as it shows. A click on it turns the globe there
--
-- A raid has no pointers for its members (there would be a ring of them), only the list, those nearest first.
-- Pings and sharing themselves are Together.lua's; the members' marks Places.lua's.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks and ns.PointTo and ns.GroupMenu) then return end
local G, Marks = ns.G, ns.Marks

local TOGETHER, TOGETHER_IN = 250, 50 -- yards: members this near each other share a pointer, out in the world and in a dungeon
local LISTED = 15                     -- members listed at most

-- Those whose place is known first, the nearest first; then the rest by name.
local function Listed()
	local out = ns.GroupPeople()
	for _, one in ipairs(out) do
		one.words, one.yards, one.near = ns.GroupWhere(one)
	end
	table.sort(out, function(a, b)
		if a.yards ~= b.yards then return (a.yards or 1e9) < (b.yards or 1e9) end
		return a.name < b.name
	end)
	return out
end

-- One of them shown: on the globe, or on the map of the dungeon or the battleground they are in.
local function Shows(one) return one.p ~= nil or ns.LandName(one.map) ~= nil end
local function Show(one) ns.ShowPlace(one.map, one.x, one.y, one.name, 'In Your Group') end

local LIGHT = { 1, 1, 1 }
local function Build(root)
	root:CreateTitle('Your Group')
	local people = Listed()
	for i, one in ipairs(people) do
		if i > LISTED then break end
		local zone = one.p and one.yards and select(2, G.ZoneAt(one.p))
		local where = one.words .. (zone and (', ' .. G.ZoneName(zone)) or '')
		if one.dead then where = 'dead, ' .. where end
		local line = root:CreateButton(ns.With(ns.Coloured(one.colour or LIGHT, one.name), where),
			function() Show(one) end)
		if not Shows(one) and line and line.SetEnabled then line:SetEnabled(false) end
	end
	if root.CreateDivider then root:CreateDivider() end
	ns.GroupMenu(root)
end

-- Your group in a dungeon's What Is Here (DungeonHere.lua): who is down first, then the nearest; add(line) for each.
local HERE = 10
local told                            -- (what it said last)
function ns.GroupLines(add)
	local people = Listed()
	told = nil
	if #people == 0 then return end
	add({ head = true, text = 'Your Group' })
	local n = 0
	for pass = 1, 2 do
		for _, one in ipairs(people) do
			if (one.dead and 1 or 2) == pass then
				n = n + 1
				if n <= HERE then
					add({ icon = one.dead and 'dead' or 'person', tint = not one.dead and one.colour or nil, text = one.dead and one.name .. ', dead' or one.name, far = one.near or one.words,
						tip = one.class and { one.class } or nil, does = Shows(one) and 'show where' or nil, click = Shows(one) and function() Show(one) end or nil })
				end
			end
		end
	end
	if n > HERE then add({ inset = true, text = ('and %d more'):format(n - HERE) }) end
	told = true
end
-- (they walk, and fall: the list is written again every two seconds while it is up)
local since = 0
ns.GlobeOn('frame', function(elapsed)
	since = since + (elapsed or 0)
	if since < 2 then return end
	since = 0
	if told and ns.DungeonUp() then ns.HereStale() end
end)

function ns.GlobeGroupMenu(owner) G.Menu(owner, Build) end

local made
local function Button()
	made = made or ns.GlobeButton('group', 'Group', ns.GlobeGroupMenu,
		'Where your group is, pinging a place for them, and sharing your route or this view. Alt-click on the map pings at once.')
	ns.GlobeButtonOn('group', ns.PingSeen())
end
ns.GlobeOn('show', Button)
Marks.On('GROUP_ROSTER_UPDATE', function() if made then Button() end end)

ns.GlobeOn('tools', function(root)
	if ns.PingSeen() then Build(root:CreateButton('Your Group')) end
end)

---------------------------------------------------------------------------
-- Out of the picture
---------------------------------------------------------------------------
local NEAR = math.cos(TOGETHER / G.RW)
local bands, bandsAt = {}, 0           -- the party, those who stand together as one: read again each second, as their marks are
local function Bands()
	if GetTime() - bandsAt < 1 then return bands end
	bands, bandsAt = {}, GetTime()
	for _, one in ipairs(ns.GroupPeople()) do
		local with
		for _, band in ipairs(one.map and bands or {}) do
			if one.p and not band.p.land then
				if G.Dot(band.p, one.p) > NEAR then with = band end
			elseif band.p.land == one.map and not one.p then
				if (band.p.x - one.x) ^ 2 + (band.p.y - one.y) ^ 2 < TOGETHER_IN ^ 2 then with = band end
			end
		end
		if with then
			with.name = with.name .. ', ' .. one.name
		elseif one.map then
			bands[#bands + 1] = { id = 'group' .. (#bands + 1), p = one.p or { land = one.map, x = one.x, y = one.y }, name = one.name, colour = one.colour or LIGHT, words = (ns.Away(one.map, one.x, one.y)) }
		end
	end
	return bands
end
Marks.On('GROUP_ROSTER_UPDATE', function() bandsAt = 0 end)
ns.PointTo(3, function(add)
	if not ns.Get('globePeople') or IsInRaid and IsInRaid() then return end
	for _, band in ipairs(Bands()) do add(band.id, band.p, band.name, band.words, band.colour) end
end)
