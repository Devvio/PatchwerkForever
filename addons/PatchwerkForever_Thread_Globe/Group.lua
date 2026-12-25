-- Globe (Thread): your group in one place.
--
--   Group            a button beside Quest Log while you are in a group (and Your Group in the Tools menu):
--                      Kargal        1,200 yards, The Barrens      a click turns the globe there
--                      Mira          her place is not known (inside a dungeon)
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

local TOGETHER = 250                  -- yards: members this near each other share a pointer
local LISTED = 15                     -- members listed at most

-- Those whose place is known first, the nearest first; then the rest by name.
local function Listed()
	local out = ns.GroupPeople()
	for _, one in ipairs(out) do
		if one.p then one.words, one.yards = ns.Away(one.map, one.x, one.y) end
	end
	table.sort(out, function(a, b)
		if (a.p and true) ~= (b.p and true) then return a.p ~= nil end
		if a.yards ~= b.yards then return (a.yards or 1e9) < (b.yards or 1e9) end
		return a.name < b.name
	end)
	return out
end

local LIGHT = { 1, 1, 1 }
local function Build(root)
	root:CreateTitle('Your Group')
	local people = Listed()
	for i, one in ipairs(people) do
		if i > LISTED then break end
		local zone = one.p and select(2, G.ZoneAt(one.p))
		local where = one.p and (one.words .. (zone and (', ' .. G.ZoneName(zone)) or '')) or 'place not known'
		if one.dead then where = 'dead, ' .. where end
		local line = root:CreateButton(('%s  |cffa0a0a0%s|r'):format(ns.Coloured(one.colour or LIGHT, one.name), where),
			function() if one.p then ns.GoToPlace({ name = one.name, kind = 'In Your Group', p = one.p }, true) end end)
		if not one.p and line and line.SetEnabled then line:SetEnabled(false) end
	end
	if root.CreateDivider then root:CreateDivider() end
	ns.GroupMenu(root)
end

function ns.GlobeGroupMenu(owner) G.Menu(owner, Build) end

local made
local function Button()
	made = made or ns.GlobeButton('group', 'Group', function(self) G.Menu(self, Build) end,
		'Where your group is, pinging a place for them, and sharing your route or this view. Alt-click on the globe pings at once.')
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
		for _, band in ipairs(one.p and bands or {}) do
			if G.Dot(band.p, one.p) > NEAR then with = band end
		end
		if with then
			with.name = with.name .. ', ' .. one.name
		elseif one.p then
			bands[#bands + 1] = { id = 'group' .. (#bands + 1), p = one.p, name = one.name, colour = one.colour or LIGHT, words = (ns.Away(one.map, one.x, one.y)) }
		end
	end
	return bands
end
Marks.On('GROUP_ROSTER_UPDATE', function() bandsAt = 0 end)
ns.PointTo(3, function(add)
	if not ns.Get('globePeople') or IsInRaid and IsInRaid() then return end
	for _, band in ipairs(Bands()) do add(band.id, band.p, band.name, band.words, band.colour) end
end)
