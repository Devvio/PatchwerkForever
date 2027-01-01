-- Globe (Thread): the towns, camps and landmarks of the zones, named on the land.
--
-- The painted map names a zone; what is in it was named only under the pointer. Here every smaller place of the globe's map
-- data (Hearth.lua) has its name written at its middle, the larger first: a name comes in once its place is wide enough in
-- the picture to have it. Towns (those lit at night: Lights.lua) come before the rest, and in larger, lighter letters. So a
-- zone in the picture shows its towns and landmarks, and closer in the farms and camps between them. A name keeps clear of the marks, of the zones' names and of the others, a line up or down; with no room it waits
-- until you are closer. On the ground's own map (Inside.lua) as on the globe. Part of Names On The Globe.
local _, ns = ...
if not (ns.linked and ns.G and ns.Marks and ns.NamedPlaces) then return end
local G, Marks = ns.G, ns.Marks
local min, max, abs, sqrt = math.min, math.max, math.abs, math.sqrt

local CLOSE = G.VIEW * 2               -- not from further than a few zones across
local CHUNK = 100 / 3                 -- yards across one of the squares the places are told by
local FROM, FULL = 62, 88             -- points a place is wide when its name comes in, and when it is all there
local GONE = 4000                     -- wider than this you are in the midst of it, and the scroll says where that is
local MOST = 26                       -- names at once
local TRIES = { 0, 1.15, -1.15, 2.2, -2.2 }     -- where a name is tried, in its own heights up from its place
local COLOUR, TOWN = { 1, 0.88, 0.66 }, { 1, 0.97, 0.88 }
local MISSED = { 0.80, 0.78, 0.74 }    -- a place you have not discovered yet (Explore.lua): grey, with a question mark after it
local SIZE, LARGER = 12, 14
local BEFORE = 2.4                    -- a town's name comes in as if it were so much wider
local PLATE_W, PLATE_H = 90, 32       -- points at the foot of the picture that the coordinates have

local places                          -- { name, p, town, wide (yards) }, the largest first
local function Places()
	if places then return places end
	places = {}
	local towns, seas = {}, {}
	for _, label in ipairs(G.Labels()) do if label.kind == 'sea' then seas[label.text] = true end end
	for map, list in pairs(ns.LIGHTS or {}) do
		for _, light in ipairs(list) do
			local p = (light[4] == 'town' or light[4] == 'city') and Marks.Where(map, light[1], light[2])
			local name = ns.AreaAt(p)
			if name then towns[name] = true end
		end
	end
	for _, one in ipairs(ns.NamedPlaces()) do
		local _, zone = G.ZoneAt(one.p)
		if not (seas[one.name] or zone and G.ZoneName(zone) == one.name) then
			local town = towns[one.name] or false
			local wide = CHUNK * sqrt(one.n) * (town and BEFORE or 1)
			places[#places + 1] = { id = one.id, name = one.name, p = one.p, map = one.map, town = town, wide = wide, from = max(CLOSE, FROM / wide / Marks.PointsAYard(1)) }
		end
	end
	table.sort(places, function(a, b)
		if a.wide ~= b.wide then return a.wide > b.wide end
		return a.name < b.name
	end)
	return places
end

-- The same for others (TownPage.lua): each { name, p, map, town, wide, from (the globe's zoom its name comes in at) }; and one by its name.
function ns.TownPlaces() return Places() end
local byName
function ns.TownNamed(name)
	if not byName then
		byName = {}
		for _, one in ipairs(Places()) do byName[one.name] = one end
	end
	return byName[name]
end
ns.THEIR_TOWN = 'Town Of The Other Side'
ns.TOWN_GONE = G.VIEW * 24            -- the zoom from which a town's houses stand for it (House.lua)

local texts, used = {}, 0
local letters = 0                     -- goes up when names are written another size: how wide they are is asked again
local function Text(i, canvas)
	local t = texts[i]
	if not t then
		t = canvas:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
		texts[i] = t
	end
	return t
end
ns.OnSetting(function(key)
	if key == 'globeTextSize' or key == 'globeNameEdge' or key == 'globeBold' then 
		for _, t in ipairs(texts) do t.of = nil end
		letters = letters + 1
	end
end)

-- Where a place is seen, how many points a yard is there, and the places: all of the zones', or a city's quarters
-- (Quarters.lua); nothing on a map that has none.
local function Seeing(r)
	if not (ns.FlatOn and ns.FlatOn()) then
		local basis, k = G.Basis(), Marks.PointsAYard(r)
		local right, low, high = G.Edges()
		local cos = max(0.5, 1 - ((right + high - low) / r) ^ 2)
		return basis and k, function(p)
			if G.Dot(p, basis) < cos then return nil end
			return G.Seen(p, r)
		end
	end
	local d = ns.FlatNow()
	if d.map and d.inside then return d.k, ns.FlatProject end
	local quarters = ns.QuartersUp and ns.QuartersUp()
	if quarters then return ns.FlatYard(), ns.FlatProject, quarters end
	return nil
end

-- A name written; and how much room it has, kept with its place so that room is looked for before it is written.
local function Write(t, one, missed)
	t.of, t.missed = one, missed
	if t.town ~= one.town then
		t.town = one.town
		ns.GlobeText(t, 'Fonts\\FRIZQT__.TTF', one.town and LARGER or SIZE)
	end
	local colour = missed and MISSED or one.town and TOWN or COLOUR
	t:SetTextColor(colour[1], colour[2], colour[3])
	t.colour, t.lit = colour, false
	local words = missed and one.name .. ' ?' or one.name
	t:SetText(words)
	t.w, t.h = ns.TextWide(t, words) / 2 + 2, (select(2, t:GetFont()) or 12) / 2 + 2
	one.w, one.h, one.missed, one.letters = t.w, t.h, missed, letters
end
ns.GlobeOn('paint', function(r)
	local before = used
	used = 0
	local k, Seen, quarters = nil, nil, nil
	if ns.Get('globeNames') then k, Seen, quarters = Seeing(r) end
	if k and (quarters or r > CLOSE) then
		local right, low, high = G.Edges()
		local _, _, canvas = G.Frames()
		local Room = Marks.Room
		Room.Take(-PLATE_W, PLATE_W, low, low + PLATE_H)
		if ns.CartoucheHigh and ns.CartoucheHigh() then
			local wide, down = ns.CornerBox()
			Room.Take(-right, wide - right, high - down, high)
		end
		for _, one in ipairs(quarters or Places()) do
			local across = one.wide * k
			if across < FROM or used >= MOST then break end
			local x, y = nil, nil
			if across < GONE then x, y = Seen(one.p) end
			if x and abs(x) < right and y > low and y < high then
				local t = Text(used + 1, canvas)
				local missed = not quarters and ns.PlaceMissed and ns.PlaceMissed(one.name) or false
				if one.letters ~= letters or one.missed ~= missed then Write(t, one, missed) end
				local w, h = one.w, one.h
				-- (where it was last comes first, so it stays there while there is room)
				local at
				for i = 0, #TRIES do
					local try = i == 0 and (one.tried or 0) or TRIES[i]
					local ty = y + try * 2 * h
					if Room.Under(x - w, x + w, ty - h, ty + h, 1) < 1 then
						at, one.tried = ty, try
						break
					end
				end
				if at and x - w > -right and x + w < right and at - h > low and at + h < high then
					if t.of ~= one or t.missed ~= missed then Write(t, one, missed) end
					used = used + 1
					Room.Take(x - w, x + w, at - h, at + h)
					t:ClearAllPoints()
					t:SetPoint('CENTER', canvas, 'CENTER', x, at)
					t.x, t.y = x, at
					t:SetAlpha(G.Smooth(FROM - 8, FULL, across))
					t:Show()
				end
			end
		end
	end
	for i = used + 1, max(before, used + 1) do if texts[i] then texts[i]:Hide() end end
end)

-- The name written at a point of the picture, or within `slack` points of it.
function ns.TownNameAt(x, y, slack)
	for i = 1, used do
		local t = texts[i]
		if abs(x - t.x) < t.w + slack and abs(y - t.y) < t.h + slack then return t.of.name end
	end
end

-- One name lit (nil: none).
function ns.TownLight(name)
	for i = 1, used do
		local t = texts[i]
		if t.lit or t.of.name == name then
			t.lit = t.of.name == name
			local c = t.lit and { 1, 1, 1 } or t.colour
			t:SetTextColor(c[1], c[2], c[3])
		end
	end
end

-- One of the names in the picture where you have not been yet; nil with none.
function ns.NameMissed()
	for i = 1, used do if texts[i].missed then return texts[i].of.name end end
end
-- For the checks outside the game.
function ns.TownsState()
	local out = {}
	for i = 1, used do out[i] = { name = texts[i].of.name, town = texts[i].of.town, missed = texts[i].missed, wide = texts[i].of.wide, w = texts[i].w, h = texts[i].h, x = texts[i].x, y = texts[i].y } end
	return out
end
