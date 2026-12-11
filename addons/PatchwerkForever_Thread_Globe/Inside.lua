-- Globe (Thread): maps of dungeons, and of the insides of buildings, in the globe's window.
--
-- The game has no map of a dungeon, but it has a minimap picture of every room of every building model
-- that has an inside: an inn, a mine, a keep, a whole dungeon. Rooms.lua (tools/globe_rooms.py) says
-- where each picture goes in its model, and where each model stands in the world. Laid out, they are a
-- map: of a dungeon, and of the inside of any building out in the world, over the ground it stands on.
--
-- Such a map is one of Flat.lua's flat maps (it opens, closes and carries the marks the same way), but
-- it is not one picture fitted in the window: it is a piece of the world looked straight down on, that
-- can be dragged about and zoomed.
--
--   it opens     when the globe is opened, or Where I Am is pressed, while you are in a dungeon or
--                inside a building (the Dungeon And Building Maps setting); from Go To; by a click on
--                a dungeon's entrance; and by zooming in on a building once the globe is as close as
--                it goes
--   it moves     by dragging; the wheel (or the zoom keys, or a stick) zooms on what is under the pointer
--   it closes    as any flat map does, and by zooming out past all there is to see
--   floors       the game does not say how high you are, so every floor is drawn, the higher over the
--                lower; the Floors button takes the top one off at each click (a right-click puts it back)
--
-- Out in the world it is a place on the globe, so the route, quests and other marks are drawn on it. A
-- dungeon is no part of that world: there you and your group are drawn, where the game says where you
-- are (many game clients do not, inside a dungeon).
local ADDON, ns = ...
if not (ns.linked and ns.Marks and ns.ROOMS and ns.FlatShow) then return end
local G, Marks = ns.G, ns.Marks
local ROOMS = ns.ROOMS
local TILE, EDGE, RW, VIEW = G.TILE, G.EDGE, G.RW, G.VIEW
local FRONT = G.EYE / (G.EYE - 1)
local half = VIEW / 2
local floor, min, max, abs, sqrt, huge = math.floor, math.min, math.max, math.abs, math.sqrt, math.huge

local PER = 7                         -- numbers a picture in a model's list (Rooms.lua)
local STEP = 1.25                     -- one notch of the wheel
local NEAREST = 6                     -- points a yard at the closest
local FARTHEST = 0.6                  -- and, out in the world, at the farthest: further out is the globe's to show
local OPENS = 2.5                     -- points a yard a building's map opens at from the globe (about the globe's own closest)
local ROOMY = 4                       -- a small building is not opened closer than this
local FILLS = 0.9                     -- what is opened on takes up this much of the picture
local LARGE = 200                     -- a model reaching further than this (yards) is a town of its own: opened round you, not whole
local NEAR = 40                       -- yards from a building's rooms that still count as at it, zooming in on the globe
local KEY_PAN, KEY_ZOOM = 420, 1.6    -- points a second, and how fast the keys zoom
local BACK = { 0.06, 0.055, 0.07 }    -- what is behind a map with nothing under it

local function Plain(v)
	return v ~= nil and not (issecretvalue and issecretvalue(v))
end

---------------------------------------------------------------------------
-- What Rooms.lua holds, made ready as it is first asked for
---------------------------------------------------------------------------
local function Model(id)
	local m = ROOMS.models[id]
	if not m or m.n then return m end
	m.n = #m / PER
	local x0, y0, x1, y1 = huge, huge, -huge, -huge
	for i = 0, m.n - 1 do
		local x, y, w, h = m[i * PER + 2], m[i * PER + 3], m[i * PER + 4], m[i * PER + 5]
		x0, y0, x1, y1 = min(x0, x), min(y0, y), max(x1, x + w), max(y1, y + h)
	end
	m.cx, m.cy = (x0 + x1) / 2, (y0 + y1) / 2
	m.reach = sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) / 2
	return m
end

-- A map's models, each where it stands: n, w (its own middle in the world: north, west), c, s (a step
-- along its own x is c north and s west, and along its own y is -s north and c west), mn, mw and reach
-- (the middle of its pictures in the world, and how far they go from it).
local function Map(id)
	local mp = ROOMS.maps[id]
	if not mp or mp.list then return mp end
	mp.id, mp.list, mp.floors = id, {}, 1
	local raw = mp.places
	local n0, n1, w0, w1 = huge, -huge, huge, -huge
	for i = 1, #raw, 5 do
		local m = Model(raw[i])
		if m then
			local a, scale = math.rad(raw[i + 3]), raw[i + 4]
			local place = { model = m, n = raw[i + 1], w = raw[i + 2], c = math.cos(a) * scale, s = math.sin(a) * scale, scale = scale }
			place.mn = place.n + place.c * m.cx - place.s * m.cy
			place.mw = place.w + place.s * m.cx + place.c * m.cy
			place.reach = m.reach * scale
			mp.list[#mp.list + 1] = place
			mp.floors = max(mp.floors, m.floors)
			n0, n1 = min(n0, place.mn - place.reach), max(n1, place.mn + place.reach)
			w0, w1 = min(w0, place.mw - place.reach), max(w1, place.mw + place.reach)
		end
	end
	for index in pairs(mp.tiles or {}) do
		local tx, ty = index % 64, floor(index / 64)
		n0, n1 = min(n0, EDGE - (ty + 1) * TILE), max(n1, EDGE - ty * TILE)
		w0, w1 = min(w0, EDGE - (tx + 1) * TILE), max(w1, EDGE - tx * TILE)
	end
	mp.n0, mp.n1, mp.w0, mp.w1 = n0, n1, w0, w1
	mp.places = nil
	return mp
end

-- The ground under a map: a dungeon's own, or the continent's (Tiles.lua).
local grounds
local function Ground(mp)
	if mp.tiles then return mp.tiles end
	if not grounds then
		grounds = {}
		for _, c in ipairs(ns.TILES or {}) do grounds[c.map] = c.tiles end
	end
	return grounds[mp.id]
end

-- The model standing at a place of a map (north, west), and its number there: the one with a picture
-- over that place, or within `slack` yards of it; the smallest such, where a house stands in a town.
local function At(mp, north, west, slack)
	local best, bestIndex
	for index, place in ipairs(mp.list) do
		local dn, dw = north - place.mn, west - place.mw
		local far = place.reach + slack
		if dn * dn + dw * dw <= far * far and not (best and best.reach <= place.reach) then
			local m, s2 = place.model, place.scale * place.scale
			dn, dw = north - place.n, west - place.w
			local x, y = (place.c * dn + place.s * dw) / s2, (place.c * dw - place.s * dn) / s2
			for i = 0, m.n - 1 do
				local px, py = m[i * PER + 2], m[i * PER + 3]
				if x >= px - slack and x <= px + m[i * PER + 4] + slack and y >= py - slack and y <= py + m[i * PER + 5] + slack then
					best, bestIndex = place, index
					break
				end
			end
		end
	end
	return best, bestIndex
end

---------------------------------------------------------------------------
-- A map to show (what Flat.lua is given: ns.FlatShow)
---------------------------------------------------------------------------
-- inside: the map's models and ground; cn, cw: the place at the middle of the picture (north, west);
-- k: points a yard (worked out from span, the yards to fit, when it is first laid out); cap: the
-- highest floor drawn (nil: all); floors: how many there are to take off. For a place out in the
-- world, map is its continent, and Flat.lua's wx0 to wy1 are kept as the picture's edges, so the marks
-- are laid on it as on a city's map.
local function Dungeon(id)
	local mp = Map(id)
	if not (mp and mp.fit) or G.continents[id] then return nil end
	return { ui = 'inside:' .. id, inside = mp, name = mp.name, cn = mp.fit[1], cw = mp.fit[2], span = mp.fit[3], floors = mp.floors }
end

local function Building(mp, place, index, name, north, west)
	local d = { ui = 'inside:' .. mp.id .. ':' .. index, inside = mp, map = mp.id, name = name, floors = place.model.floors }
	if place.reach > LARGE and north then
		d.cn, d.cw, d.k = north, west, OPENS
	else
		d.cn, d.cw, d.span, d.most = place.mn, place.mw, place.reach * 2.4, ROOMY
	end
	return d
end

local function ZoneWords()
	local words = GetMinimapZoneText and GetMinimapZoneText()
	if Plain(words) and type(words) == 'string' and words ~= '' then return words end
	return 'Inside'
end

-- The map for where you are: of the dungeon you are in, or of the building you are inside. Nil out in
-- the open, and where the game has no pictures.
function ns.InsideMine()
	local id, north, west
	local ok, x, y, _, map = pcall(UnitPosition, 'player')
	if ok and Plain(x) and Plain(y) and type(x) == 'number' and type(y) == 'number' and type(map) == 'number' then
		id, north, west = map, x, y
	elseif IsInInstance and IsInInstance() and GetInstanceInfo then
		-- (inside a dungeon many game clients do not say where you are, only which it is)
		local got = select(8, GetInstanceInfo())
		if Plain(got) and type(got) == 'number' then id = got end
	end
	if not id then return nil end
	if not G.continents[id] then return Dungeon(id) end
	if not (north and IsIndoors and IsIndoors()) then return nil end
	local mp = Map(id)
	local place, index = nil, nil
	if mp then place, index = At(mp, north, west, 2) end
	if not place then return nil end
	return Building(mp, place, index, ZoneWords(), north, west)
end

-- Zooming in on the globe, as close as it goes, over a building with rooms: its map, with the place
-- under the pointer (p; x, y in the picture) left where it is.
function ns.InsideAt(p, x, y)
	if not p then return false end
	local map, north, west = Marks.Place(p)
	local mp = map and Map(map)
	local place, index = nil, nil
	if mp then place, index = At(mp, north, west, NEAR) end
	if not place then return false end
	local _, zone = G.ZoneAt(p)
	local d = Building(mp, place, index, zone and G.ZoneName(zone) or mp.name)
	d.k, d.span, d.most = OPENS, nil, nil
	d.cn, d.cw = north - (y or 0) / OPENS, west + (x or 0) / OPENS
	return ns.FlatShow(d, false)
end

-- A dungeon's map by the game's number for it.
function ns.InsideOpen(id)
	local d = Dungeon(id)
	return d and ns.FlatShow(d, false) or false
end

-- A dungeon by its name, as the journal or a mark on the map has it ("The Deadmines" for "Deadmines",
-- "The Stockade" for "Stormwind Stockade"): its number, or nil.
local named
local ALSO = { templeofatalhakkar = 109, templeofahnqiraj = 531 }
local function Bare(name)
	return (name:lower():gsub('^the ', ''):gsub('[^%w]', ''))
end
function ns.InsideNamed(name)
	if type(name) ~= 'string' or name == '' then return nil end
	if not named then
		named = {}
		for id, mp in pairs(ROOMS.maps) do
			-- (two of a name, Naxxramas the raid and the dungeon: the lower number, the one the old world has)
			local key = Bare(mp.name)
			if mp.fit and (not named[key] or id < named[key]) then named[key] = id end
		end
		for key, id in pairs(ALSO) do
			if ROOMS.maps[id] then named[key] = id end
		end
	end
	local key = Bare(name)
	if named[key] then return named[key] end
	if #key < 6 then return nil end
	local found
	for other, id in pairs(named) do
		if #other >= 6 and (other:find(key, 1, true) or key:find(other, 1, true)) and (not found or id < found) then found = id end
	end
	return found
end

-- Go To's lists of them (Flat.lua asks, after its own).
function ns.InsideMenu(root)
	local lists = { [1] = {}, [2] = {}, [0] = {} }
	for id, mp in pairs(ROOMS.maps) do
		if mp.fit and lists[mp.kind] then
			local list = lists[mp.kind]
			list[#list + 1] = { id = id, name = mp.name }
		end
	end
	for _, one in ipairs({ { 1, 'Dungeon Maps' }, { 2, 'Raid Maps' }, { 0, 'Other Maps' } }) do
		local list = lists[one[1]]
		if #list > 0 then
			table.sort(list, function(a, b)
				if a.name ~= b.name then return a.name < b.name end
				return a.id < b.id
			end)
			local sub = root:CreateButton(one[2])
			for _, entry in ipairs(list) do
				sub:CreateButton(entry.name, function() ns.Try('the globe', ns.InsideOpen, entry.id) end)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------
local back, floorButton
local ground, groundUsed = {}, 0
local rooms, spare, pass, roomsShown = {}, {}, 0, 0

-- The map laid in the picture (vw by vh): the ground's pictures as they lie, then each room's picture
-- with its four corners moved to where they are seen, as the globe moves its own (a model stands turned).
function ns.InsideLay(d, view, canvas, vw, vh)
	local mp = d.inside
	if not d.k then
		d.k = max(FARTHEST, min(d.most or NEAREST, min(vw, vh) * FILLS / d.span))
	end
	if not d.least then
		-- (how far out it goes: to all the map has, for a dungeon; then, one step further, back to the globe)
		local all = d.map and FARTHEST or min(vw, vh) * FILLS / max(mp.n1 - mp.n0, mp.w1 - mp.w0, 1)
		d.least = min(all, d.k) / STEP * 1.001
	end
	local k = d.k
	local hn, hw = vh / 2 / k, vw / 2 / k
	d.w, d.h, d.moved = vw, vh, nil
	d.wx0, d.wy0, d.wx1, d.wy1 = d.cn + hn, d.cw + hw, d.cn - hn, d.cw - hw
	d.r = k * RW / FRONT
	if d.map then
		-- (the globe is kept turned to the same place: what asks for the zone at its middle is answered
		-- for here, and the globe is there already when the map is left)
		local p = Marks.Where(d.map, d.cn, d.cw)
		if p then G.look.lat, G.look.lon = math.asin(max(-1, min(1, p[3]))), math.atan2(p[2], p[1]) end
	end

	if not back then
		back = view:CreateTexture(nil, 'BACKGROUND')
		back:SetDrawLayer('BACKGROUND', -8)
		back:SetColorTexture(BACK[1], BACK[2], BACK[3], 1)
		back:SetAllPoints(view)
	end
	back:Show()

	local before = groundUsed
	groundUsed = 0
	local tiles = Ground(mp)
	local tx0, tx1 = floor((EDGE - d.wy0) / TILE), floor((EDGE - d.wy1) / TILE)
	local ty0, ty1 = floor((EDGE - d.wx0) / TILE), floor((EDGE - d.wx1) / TILE)
	if tiles and (tx1 - tx0 + 1) * (ty1 - ty0 + 1) <= 144 then
		for ty = max(0, ty0), min(63, ty1) do
			for tx = max(0, tx0), min(63, tx1) do
				local fdid = tiles[ty * 64 + tx]
				if fdid then
					groundUsed = groundUsed + 1
					local t = ground[groundUsed]
					if not t then
						t = view:CreateTexture(nil, 'BACKGROUND')
						t:SetDrawLayer('BACKGROUND', -7)
						ground[groundUsed] = t
					end
					if t.globeFile ~= fdid then
						t.globeFile = fdid
						t:SetTexture(fdid)
					end
					t:SetSize(TILE * k, TILE * k)
					t:ClearAllPoints()
					t:SetPoint('TOPLEFT', view, 'CENTER', (d.cw - (EDGE - tx * TILE)) * k, ((EDGE - ty * TILE) - d.cn) * k)
					t:Show()
				end
			end
		end
	end
	for i = groundUsed + 1, before do ground[i]:Hide() end

	pass = pass + 1
	roomsShown = 0
	local cap = d.cap or huge
	local right, top = vw / 2, vh / 2
	for index, place in ipairs(mp.list) do
		if abs(place.mn - d.cn) <= hn + place.reach and abs(place.mw - d.cw) <= hw + place.reach then
			local m = place.model
			local c, s = place.c * k, place.s * k
			local ox, oy = (d.cw - place.w) * k, (place.n - d.cn) * k
			for i = 0, m.n - 1 do
				local at = i * PER
				if m[at + 6] <= cap then
					local x, y, w, h = m[at + 2], m[at + 3], m[at + 4], m[at + 5]
					-- (its lower left corner, then along its width and up its height)
					local x2, y2 = ox - (s * x + c * y), oy + (c * x - s * y)
					local x4, y4 = x2 - s * w, y2 + c * w
					local x1, y1 = x2 - c * h, y2 - s * h
					local x3, y3 = x4 - c * h, y4 - s * h
					if max(x1, x2, x3, x4) >= -right and min(x1, x2, x3, x4) <= right
						and max(y1, y2, y3, y4) >= -top and min(y1, y2, y3, y4) <= top then
						local key = index * 4096 + i
						local t = rooms[key]
						if not t then
							t = spare[#spare]
							if t then
								spare[#spare] = nil
							else
								t = canvas:CreateTexture(nil, 'BACKGROUND')
								if t.SetSnapToPixelGrid then
									t:SetSnapToPixelGrid(false)
									t:SetTexelSnappingBias(0)
								end
								-- (it rests on the whole picture; only its corners are moved)
								t:SetPoint('TOPLEFT', canvas, 'TOPLEFT', 0, 0)
								t:SetSize(VIEW, VIEW)
								t:SetBlendMode('BLEND')             -- (a room's picture is see-through where the room is not)
							end
							rooms[key] = t
							t:SetTexture(m[at + 1])
							t:SetDrawLayer('BACKGROUND', min(7, m[at + 7] - 8))        -- (the higher room over the lower)
							t:Show()
						end
						t.globePass = pass
						t:SetVertexOffset(1, x1 + half, y1 - half)
						t:SetVertexOffset(2, x2 + half, y2 + half)
						t:SetVertexOffset(3, x3 - half, y3 - half)
						t:SetVertexOffset(4, x4 - half, y4 + half)
						roomsShown = roomsShown + 1
					end
				end
			end
		end
	end
	for key, t in pairs(rooms) do
		if t.globePass ~= pass then
			t:Hide()
			rooms[key] = nil
			spare[#spare + 1] = t
		end
	end
end

function ns.InsideClear()
	if back then back:Hide() end
	for i = 1, groundUsed do ground[i]:Hide() end
	groundUsed = 0
	for key, t in pairs(rooms) do
		t:Hide()
		rooms[key] = nil
		spare[#spare + 1] = t
	end
	roomsShown = 0
	if floorButton then floorButton:Hide() end
end

-- Someone (you, one of your group) as a point of the picture; nil where the game does not say where
-- they are, on another map, or off the picture.
function ns.InsideUnit(d, unit)
	if not d.w then return nil end
	local ok, north, west, _, map = pcall(UnitPosition, unit)
	if not (ok and Plain(north) and Plain(west) and type(north) == 'number' and type(west) == 'number' and map == d.inside.id) then return nil end
	local x, y = (d.cw - west) * d.k, (north - d.cn) * d.k
	if abs(x) > d.w / 2 or abs(y) > d.h / 2 then return nil end
	return x, y
end

-- The Floors button, by the Globe button (Flat.lua asks as it paints).
local function FloorWords(d)
	if not d.cap then return 'All Floors' end
	return d.cap == 1 and 'Floor 1' or 'Floors 1-' .. d.cap
end
function ns.InsidePaint(d, view)
	if (d.floors or 1) < 2 then
		if floorButton then floorButton:Hide() end
		return
	end
	if not floorButton then
		floorButton = CreateFrame('Button', nil, view, 'UIPanelButtonTemplate')
		floorButton:SetSize(96, 22)
		floorButton:SetPoint('TOPLEFT', view, 'TOPLEFT', 78, -8)
		if floorButton.RegisterForClicks then floorButton:RegisterForClicks('LeftButtonUp', 'RightButtonUp') end
		floorButton:SetScript('OnClick', function(_, button) ns.Try('the globe', ns.InsideFloor, button == 'RightButton' and 1 or -1) end)
		floorButton:SetScript('OnEnter', function(self)
			if not GameTooltip then return end
			GameTooltip:SetOwner(self, 'ANCHOR_BOTTOMRIGHT')
			GameTooltip:SetText('Floors')
			GameTooltip:AddLine('The game does not say which floor you are on, so every floor is drawn, the higher over the lower.', 1, 1, 1, true)
			GameTooltip:AddLine('Click: take the top floor off.', 1, 1, 1, true)
			GameTooltip:AddLine('Right-click: put it back.', 1, 1, 1, true)
			GameTooltip:Show()
		end)
		floorButton:SetScript('OnLeave', function() if GameTooltip then GameTooltip:Hide() end end)
		ns.GlobeFit(floorButton, 'tab')
	end
	floorButton:SetText(FloorWords(d))
	floorButton:Show()
end

---------------------------------------------------------------------------
-- Moving about it
---------------------------------------------------------------------------
local function Now()
	local d = ns.FlatNow()
	return d and d.inside and d.w and d or nil
end

local function Changed(d)
	local mp = d.inside
	if not d.map then
		-- (a dungeon's map is not dragged away from the dungeon)
		d.cn, d.cw = max(mp.n0, min(mp.n1, d.cn)), max(mp.w0, min(mp.w1, d.cw))
	end
	d.moved = true
	G.Changed()
end

-- One floor fewer (-1) or more (1) drawn.
function ns.InsideFloor(step)
	local d = Now()
	if not d or (d.floors or 1) < 2 then return false end
	local cap = (d.cap or d.floors) + step
	if cap < 1 or cap >= d.floors then cap = nil end
	d.cap = cap
	Changed(d)
	return true
end

-- The wheel: closer or further, with what is under the pointer (x, y) left there. Zoomed out past all
-- there is, the map is left. False while no such map is up (the wheel is then Flat.lua's, or the globe's).
function ns.FlatWheel(delta, x, y)
	local d = Now()
	if not d then return false end
	local k = d.k * (delta > 0 and STEP or 1 / STEP)
	if k < d.least then
		ns.FlatClose()
		return true
	end
	k = min(NEAREST, k)
	local north, west = d.cn + y / d.k, d.cw - x / d.k
	d.k = k
	d.cn, d.cw = north - y / k, west + x / k
	Changed(d)
	return true
end

-- A drag: the map goes with the pointer.
function ns.FlatDrag(dx, dy)
	local d = Now()
	if not d or (dx == 0 and dy == 0) then return false end
	d.cw, d.cn = d.cw + dx / d.k, d.cn - dy / d.k
	Changed(d)
	return true
end

-- The keys or a stick held (each -1 to 1: across, up, closer), for this long.
function ns.FlatKeys(tx, ty, tz, elapsed)
	local d = Now()
	if not d then return false end
	if tx == 0 and ty == 0 and tz == 0 then return true end
	if tz ~= 0 then
		local k = d.k * math.exp(tz * KEY_ZOOM * elapsed)
		if k < d.least then
			if tz < -0.5 then ns.FlatClose() end
			return true
		end
		d.k = min(NEAREST, k)
	end
	d.cw, d.cn = d.cw - tx * KEY_PAN * elapsed / d.k, d.cn + ty * KEY_PAN * elapsed / d.k
	Changed(d)
	return true
end

-- For the checks outside the game.
function ns.InsideState()
	local d = Now()
	if not d then return nil end
	return { id = d.inside.id, rooms = roomsShown, ground = groundUsed, k = d.k, north = d.cn, west = d.cw, cap = d.cap,
		floors = d.floors, least = d.least, button = floorButton and floorButton:IsShown() and FloorWords(d) or nil,
		spare = #spare }
end
