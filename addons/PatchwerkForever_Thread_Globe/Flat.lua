-- Globe (Thread): places with a flat map of their own, shown in the globe's window.
--
-- On this game the places with a map of their own that the globe does not already draw are the six
-- cities and the three battlegrounds. Such a map is the game's own picture of it, laid flat in the
-- globe's picture, with the same marks on it as on the globe: the route, quests, places, flight
-- points, your group, other addons' pins. (The game has no maps of dungeons, nor of the insides of
-- buildings: those are put together from its minimap pictures by Inside.lua, and shown here as one
-- more kind of flat map, flat.inside, with a camera of its own.)
--
--   it opens     when the globe is opened, or Where I Am is pressed, while you are in such a place
--                (the City Maps setting); from Go To; by a click on a city that already fills the
--                picture; when the game's map is asked for one while the globe has the map key
--   it closes    by a right-click, Step Out, zooming out (wheel, key or stick), or the Globe button:
--                the globe is then turned to that place. Walking out of the place closes it too.
--
-- While it is up the globe is not turned or zoomed (ns.FlatOn), the marks are laid by ns.FlatProject,
-- and the point under the pointer is the map's (ns.FlatUnder), so the map pin, coordinates and the
-- rest work as they do on the globe. With keys or a gamepad, Next Mark steps from mark to mark.
--
-- A battleground is not part of the world the globe shows, so the marks that are places in that world
-- have nowhere to be on its map. There you and your group are drawn, and what the game says is on that
-- map itself: its places (graveyards, towers, mines), its flags and vehicles (Places.lua, which gives
-- such a mark its place on the map, not in the world: ns.FlatPoints).
local ADDON, ns = ...
if not (ns.linked and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks
local Guides = ns.Base.Guides

local CITIES = { 1453, 1454, 1455, 1456, 1457, 1458 }      -- the game's own numbers for the cities' maps
local FIELDS = { 1459, 1460, 1461 }                         -- and the battlegrounds'
local VIEW, RW = G.VIEW, G.RW
local FRONT = G.EYE / (G.EYE - 1)
local FILLS = 0.96                    -- the map takes up this much of the picture
local AS_ZOOM = VIEW * 12             -- a flat map counts as the globe zoomed in this far, where its size in the world is not known
local FITTED = 0.8                    -- a city on the globe this near to filling the picture opens at a click

local flat                            -- the map shown: see Describe
local tiles, used = {}, 0             -- its pictures
local laid = {}                       -- the size it was last laid out for
local arrow, backButton = nil, nil
local declined                        -- the map stepped out of by hand: not opened again by itself until the window closes
local since = 0
local isCity = {}
ns.FLAT_CITIES = CITIES
for _, ui in ipairs(CITIES) do isCity[ui] = true end

-- What the game calls one of its maps; nil for none. And the name of the city whose map this is; nil for any other map.
local names = {}
function ns.MapName(ui)
	if ui and not names[ui] then names[ui] = ns.TextOf((ns.Ask(C_Map.GetMapInfo, ui) or {}).name) end
	return ui and names[ui] or nil
end
function ns.FlatCity(ui) return isCity[ui] and ns.MapName(ui) or nil end

local function Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if ok then return a, b, c end
	return nil
end

local Plain = ns.Plain

-- A position as the game gives one: x, y; nil where it gives none.
function ns.XY(pos)
	if not Plain(pos) or type(pos) ~= 'table' then return nil end
	local x, y = pos.x, pos.y
	if pos.GetXY then x, y = pos:GetXY() end
	if Plain(x) and Plain(y) and type(x) == 'number' and type(y) == 'number' then return x, y end
	return nil
end
local XY = ns.XY

-- One of the game's maps as something to lay flat: its name, its pictures (in rows, tw by th each, of
-- a whole lw by lh), and where it lies in the world (land: the game's number for that, as a battleground is
-- a world of its own; map: the same where the globe has it; wx0, wy0: its top left; wx1, wy1: its bottom right). Nil for a map with no pictures.
local function Describe(ui)
	if type(ui) ~= 'number' then return nil end
	local info = Ask(C_Map.GetMapInfo, ui)
	local layers = Ask(C_Map.GetMapArtLayers, ui)
	local layer = type(layers) == 'table' and layers[1]
	local files = Ask(C_Map.GetMapArtLayerTextures, ui, 1)
	if not (type(info) == 'table' and type(layer) == 'table' and type(files) == 'table' and #files > 0) then return nil end
	local lw, lh, tw, th = layer.layerWidth, layer.layerHeight, layer.tileWidth, layer.tileHeight
	if not (type(lw) == 'number' and type(lh) == 'number' and type(tw) == 'number' and type(th) == 'number'
		and lw > 0 and lh > 0 and tw > 0 and th > 0) then return nil end
	local d = { ui = ui, name = type(info.name) == 'string' and info.name ~= '' and info.name or 'Map',
		lw = lw, lh = lh, tw = tw, th = th, files = files }
	local map, wx0, wy0 = Guides.WorldOf(ui, 0, 0)
	local map1, wx1, wy1 = Guides.WorldOf(ui, 1, 1)
	if map and map == map1 and wx0 ~= wx1 and wy0 ~= wy1 then
		d.across = math.abs(wy0 - wy1)                                                  -- (its width in yards)
		d.land, d.map, d.wx0, d.wy0, d.wx1, d.wy1 = map, G.continents[map] and map, wx0, wy0, wx1, wy1
	end
	return d
end

-- A flat map's land: the game's number of the map its places are counted on.
local lands = {}
function ns.FlatLand(ui)
	if lands[ui] == nil then lands[ui] = Guides.WorldOf(ui, 0, 0) end
	return lands[ui]
end

ns.FlatDescribe = Describe            -- (for the quest journal's overview of a quest's zone: QuestLog.lua)

-- The flat map to show for where you are: the city you are in, or the map of a place the globe does
-- not have (a battleground). Nil out in the world.
local function Mine()
	local ui = Ask(C_Map.GetBestMapForUnit, 'player')
	if not (Plain(ui) and type(ui) == 'number') then return nil end
	if isCity[ui] or Ask(C_Map.IsCityMap, ui) == true then return ui end
	-- (a map that is not part of the globe's world; inside a dungeon the game gives the map of the zone
	-- round it, or none, and the globe stays as it is)
	local d = not G.MyPlace() and Describe(ui)
	if d and not d.map then return ui end
	return nil
end

---------------------------------------------------------------------------
-- From the world to the picture and back
---------------------------------------------------------------------------
-- A place on the flat map (0 to 1 across and down) in points from the middle of the picture.
-- (flat.cu, flat.cv: what is at the picture's middle; flat.w, flat.h: how large the whole map is, so many times as it fits: flat.z)
local function Points(u, v) return (u - flat.cu) * flat.w, (flat.cv - v) * flat.h end
local function Under(x, y)
	local u, v = x / flat.w + flat.cu, flat.cv - y / flat.h
	if u < 0 or u > 1 or v < 0 or v > 1 then return nil end
	return u, v
end

-- A place of the land the map that is up is of (yards north and west) as a point of the picture: x, y, and whether it is
-- on the map.
function ns.FlatYards(wx, wy)
	local u, v = (flat.wy0 - wy) / (flat.wy0 - flat.wy1), (flat.wx0 - wx) / (flat.wx0 - flat.wx1)
	local x, y = Points(u, v)
	return x, y, u >= 0 and u <= 1 and v >= 0 and v <= 1
end
-- A direction on the sphere as such a point. Nothing for a place on another continent, or while the map's place in the
-- world is not known.
function ns.FlatProject(p)
	if not (flat and flat.map) then return nil end
	local map, wx, wy = Marks.Place(p)
	if map ~= flat.map then return nil end
	return ns.FlatYards(wx, wy)
end
-- All of a line's points as yards of a land, worked out once (Marks.lua): { xs, ys (false: not on it), north, south, west,
-- east, map }.
function ns.FlatLine(ps, land)
	local xs, ys, north, south, west, east = {}, {}, -math.huge, math.huge, -math.huge, math.huge
	for i, p in ipairs(ps) do
		local map, x, y = nil, nil, nil
		if land then map, x, y = Marks.Place(p) end
		if map ~= land then x, y = nil, nil end
		xs[i], ys[i] = x or false, y or false
		if x then north, south, west, east = math.max(north, x), math.min(south, x), math.max(west, y), math.min(east, y) end
	end
	return { xs = xs, ys = ys, north = north, south = south, west = west, east = east, map = land }
end

-- A place on the map that is up (0 to 1 across and down) as a point of the picture; nil off the map (any: off it too).
function ns.FlatPoints(u, v, any)
	if flat and flat.inside and not flat.map then return ns.InsidePoint(flat, u, v, any) end
	if not (flat and flat.w and u and v and (any or u >= 0 and u <= 1 and v >= 0 and v <= 1)) then return nil end
	return Points(u, v)
end

-- The other way: the direction on the sphere of the place at x, y of the picture; nil off the map.
function ns.FlatUnder(x, y)
	if not (flat and flat.map and flat.w) then return nil end
	local u, v = Under(x, y)
	if not u then return nil end
	return Marks.Where(flat.map, flat.wx0 + (flat.wx1 - flat.wx0) * v, flat.wy0 + (flat.wy1 - flat.wy0) * u)
end

-- One kind of place for every map: a land's number and x, y there (yards north and west), as the game tells where
-- someone is. A dungeon and a battleground are lands of their own, so such a place is on their maps as well as on the
-- globe. Here it is as a mark's place on the map that is up (on, u, v: Marks.lua); nil where that shows another land.
function ns.FlatFrom(land, x, y)
	if not (flat and land and x and y) then return nil end
	if flat.inside then
		if flat.map or land ~= flat.inside.id then return nil end
		return flat.ui, x, y
	end
	if land ~= flat.land or flat.map then return nil end
	return flat.ui, (flat.wy0 - y) / (flat.wy0 - flat.wy1), (flat.wx0 - x) / (flat.wx0 - flat.wx1)
end
-- The other way: the land and x, y of a place on the map that is up.
local function Ground(u, v)
	if flat.inside then return flat.inside.id, u, v end
	if not flat.land then return nil end
	return flat.land, flat.wx0 + (flat.wx1 - flat.wx0) * v, flat.wy0 + (flat.wy1 - flat.wy0) * u
end
function ns.FlatGround(u, v) if flat then return Ground(u, v) end end
-- What is at x, y of the picture, as such a place; on the globe too. Nil where there is nothing.
function ns.PlaceUnder(x, y)
	if flat and not flat.map then
		local u, v
		if flat.inside then u, v = ns.InsideSpot(x, y) else u, v = ns.FlatSpot(x, y) end
		if not u then return nil end
		return Ground(u, v)
	end
	local p = G.Under(x, y)
	if not p then return nil end
	return Marks.Place(p)
end
-- Where such a place is seen in the picture: x, y from its middle, on whichever map is up; nil out of the picture, and
-- on a map it is not on.
function ns.PlaceSeen(land, x, y)
	local right, low, high = G.Edges()
	local sx, sy, on
	if flat and not flat.map then
		local _, u, v = ns.FlatFrom(land, x, y)
		if not u then return nil end
		sx, sy = ns.FlatPoints(u, v)
		on = sx ~= nil
	else
		local p = Marks.Where(land, x, y)
		if not p then return nil end
		if flat then
			sx, sy, on = ns.FlatProject(p)
		else
			local z
			sx, sy, z = G.Seen(p, G.look.r)
			on = z > G.SEEN + 0.03
		end
	end
	if on and math.abs(sx) < right and sy > low and sy < high then return sx, sy end
	return nil
end
-- The battlegrounds' maps, by their land.
local fields
local function FieldOf(land)
	if not fields then
		fields = {}
		for _, ui in ipairs(FIELDS) do
			local of = Guides.WorldOf(ui, 0, 0)
			if of then fields[of] = ui end
		end
	end
	return land and fields[land]
end
-- A land's name: the dungeon's or the battleground's; nil for the globe's own, and for one there is no map of.
function ns.LandName(land)
	if not land or G.continents[land] then return nil end
	local ui = FieldOf(land)
	local info = ui and Ask(C_Map.GetMapInfo, ui)
	if info then return info.name end
	local mp = ns.InsideMapOf(land)
	return mp and mp.fit and mp.name or nil
end
-- Where someone is (you, one of your group), as such a place: by the game's word, or on a battleground's map by that
-- map's. Nil where it says nothing.
function ns.UnitGround(unit)
	local ok, x, y, _, land = pcall(UnitPosition, unit)
	if ok and Plain(x) and Plain(y) and Plain(land) and type(x) == 'number' and type(y) == 'number' then return land, x, y end
	if not (flat and flat.land and not flat.map) then return nil end
	local u, v = XY(Ask(C_Map.GetPlayerMapPosition, flat.ui, unit))
	if not u or u < 0 or u > 1 or v < 0 or v > 1 then return nil end
	return Ground(u, v)
end

-- The place at x, y of the picture on the game's own map that is up: 0 to 1 across and down; nil off it.
function ns.FlatSpot(x, y)
	if not (flat and flat.w and not flat.inside) then return nil end
	return Under(x, y)
end

-- How many points a yard is on the map that is up (the scale bar's, a mark's reach); nil where it is not known.
function ns.FlatYard()
	if not (flat and flat.w) then return nil end
	return flat.inside and flat.k or flat.across and flat.w / flat.across or nil
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------
-- What the maps' pictures lie on: under the canvas and its marks, and cut off at the picture's edge (as what is on the
-- view itself might not be).
local ground
function ns.FlatFloor()
	if not ground then
		local _, view, canvas = G.Frames()
		ground = CreateFrame('Frame', nil, view)
		ground:SetAllPoints(view)
		ground:SetFrameLevel(math.max(0, canvas:GetFrameLevel() - 1))
	end
	return ground
end
-- (left: so much of the picture's left side a list has, What Is Here's.)
-- Kept over the picture: no further aside than leaves its edge this far inside the picture's (points, for what lies over the corners).
local ROOM = 90
local function Within(c, size, across, left)
	left = left or 0
	if size <= across - left then return 0.5 - left / 2 / size end
	return math.max((across / 2 - left - ROOM) / size, math.min(1 - (across / 2 - ROOM) / size, c))
end
local function Beside() return ns.HereBox and (ns.HereBox()) or 0 end
-- A city as the minimap has it, seen from above, where that is the style chosen: what Inside.lua's RoomsLay is given; nil
-- for the painted map.
local function Above(d)
	if ns.Get('globeStyle') ~= 'minimap' or not (d.map and d.across and isCity[d.ui] and ns.RoomsLay) then return nil end
	if d.above then return d.above end
	local mp = ns.InsideMapOf(d.map)
	return mp and { inside = mp, map = d.map } or nil
end
-- The map's pictures, laid as large as they fit, or so many times that (flat.z), about the place at the picture's middle.
local function Layout()
	local _, view, canvas = G.Frames()
	local vw, vh = G.Size()
	if not view then
		flat.r = AS_ZOOM
		return
	end
	laid.ui, laid.w, laid.h = flat.ui, vw, vh
	if flat.inside then
		-- (a dungeon's or a building's: Inside.lua lays it, and again each time it is moved)
		for i = 1, used do tiles[i]:Hide() end
		used = 0
		ns.InsideLay(flat, view, canvas, vw, vh)
		return
	end
	flat.moved = nil
	flat.z = flat.z or 1
	-- (beside What Is Here, where that is open)
	local left = Beside()
	local scale = math.min((vw - left) * FILLS / flat.lw, vh * FILLS / flat.lh) * flat.z
	flat.w, flat.h = flat.lw * scale, flat.lh * scale
	flat.cu, flat.cv = Within(flat.cu or 0.5, flat.w, vw, left), Within(flat.cv or 0.5, flat.h, vh)
	flat.r = flat.map and (flat.w / math.abs(flat.wy0 - flat.wy1)) * RW / FRONT or AS_ZOOM * flat.z
	local before = used
	used = 0
	-- (with Minimap Pictures a city is seen from above, with its houses: Inside.lua lays them)
	local above = Above(flat)
	if flat.above and not above then ns.InsideClear() end
	flat.above = above
	if above then
		above.k = flat.w / flat.across
		above.cn, above.cw = flat.wx0 + (flat.wx1 - flat.wx0) * flat.cv, flat.wy0 + (flat.wy1 - flat.wy0) * flat.cu
		local hn, hw = vh / 2 / above.k, vw / 2 / above.k
		above.wx0, above.wy0, above.wx1, above.wy1 = above.cn + hn, above.cw + hw, above.cn - hn, above.cw - hw
		ns.RoomsLay(above, view, canvas, vw, vh)
		for i = 1, before do tiles[i]:Hide() end
		return
	end
	local columns, rows = math.ceil(flat.lw / flat.tw), math.ceil(flat.lh / flat.th)
	for j = 1, rows do
		for i = 1, columns do
			local file = flat.files[(j - 1) * columns + i]
			local x0, y0 = (i - 1) * flat.tw, (j - 1) * flat.th
			local w, h = math.min(flat.tw, flat.lw - x0), math.min(flat.th, flat.lh - y0)
			if file and w > 0 and h > 0 then
				used = used + 1
				local t = tiles[used]
				if not t then
					t = ns.FlatFloor():CreateTexture(nil, 'BACKGROUND')
					t:SetDrawLayer('BACKGROUND', -7)
					tiles[used] = t
				end
				t:SetTexture(file)
				t:SetTexCoord(0, w / flat.tw, 0, h / flat.th)
				t:SetSize(w * scale, h * scale)
				t:ClearAllPoints()
				t:SetPoint('TOPLEFT', view, 'CENTER', x0 * scale - flat.cu * flat.w, flat.cv * flat.h - y0 * scale)
				t:Show()
			end
		end
	end
	for i = used + 1, before do tiles[i]:Hide() end
end

-- While a flat map is up: the globe's zoom it counts as (so the marks that show by zoom do), else nil.
-- (Asked before anything of it is drawn, so this is where it is laid out, and again when the picture's
-- size has changed.)
function ns.FlatOn()
	if not flat then return nil end
	local vw, vh = G.Size()
	if laid.ui ~= flat.ui or laid.w ~= vw or laid.h ~= vh or flat.moved then Layout() end
	return flat.r
end
-- The map shown, for the marks that ask the game by map: its number (none for a dungeon's or a
-- building's, which is no map of the game's).
function ns.FlatMap() return flat and not flat.inside and flat.ui or nil end
-- What marks of a flat map's own are on (Marks.lua's `on`): that number, or 'inside:36' for a dungeon's.
function ns.FlatKey() return flat and not (flat.inside and flat.map) and flat.ui or nil end
-- The map shown, as it is described (Inside.lua moves its own about).
function ns.FlatNow() return flat end

local function Clear()
	for i = 1, used do tiles[i]:Hide() end
	used, laid.ui = 0, nil
	if ns.InsideClear then ns.InsideClear() end
	if arrow then arrow:Hide() end
	if backButton then backButton:Hide() end
	if ns.IAmHereButton then ns.IAmHereButton() end
end

-- You, where the game says you are on this map, turned the way you face.
local function PaintMe()
	if not arrow then
		local _, _, canvas = G.Frames()
		arrow = canvas:CreateTexture(nil, 'OVERLAY')
		arrow:SetDrawLayer('OVERLAY', 1)
		arrow:SetSize(G.YOU, G.YOU)
		arrow:SetTexture('Interface\\AddOns\\' .. ADDON .. '\\Media\\mark_you')
	end
	local x, y
	if flat.inside then
		local land, north, west = ns.UnitGround('player')
		if land == flat.inside.id then x, y = ns.InsidePoint(flat, north, west) end
	else
		local u, v = XY(Ask(C_Map.GetPlayerMapPosition, flat.ui, 'player'))
		if u and u >= 0 and u <= 1 and v >= 0 and v <= 1 then x, y = Points(u, v) end
	end
	if not x then
		arrow:Hide()
		flat.me = nil
		return
	end
	local _, _, canvas = G.Frames()
	arrow:ClearAllPoints()
	arrow:SetPoint('CENTER', canvas, 'CENTER', x, y)
	local facing = GetPlayerFacing and GetPlayerFacing()
	arrow:SetRotation(Plain(facing) and type(facing) == 'number' and facing or 0)
	arrow:Show()
	flat.me = { x, y }
end

---------------------------------------------------------------------------
-- Closer, and moved about
---------------------------------------------------------------------------
-- A city's or a battleground's map is zoomed and dragged as a dungeon's is (Inside.lua, which does its own): the wheel
-- goes closer about the pointer, a drag moves it, keys and sticks do both. Turned back from the whole of it, it is left.
-- Closer in, where you are in it, it goes with you until you move it yourself; Where I Am has it with you again.
local NOTCH = 1.25                    -- one notch of the wheel
local function Most(d) return d.above and 8 or 4 end           -- so many times as large as it fits, at the most: the painted map is a blur sooner
local PAN, KEYED = 420, 1.6           -- points a second by keys, and how fast they zoom
local EASE = 12

local function Field() return flat and flat.w and not flat.inside and flat or nil end
local function Shift(d)
	d.moved = true
	G.Changed()
end
-- What it is fitted beside is another.
function ns.FlatAgain()
	local d = Field()
	if d then Shift(d) end
end
-- Some of the way to what is asked for (d.aim: z, and the place u, v that stays at x, y of the picture).
local function Zoom(d, share)
	local aim = d.aim
	local left = math.log(aim.z / d.z)
	local u, v = Under(aim.x, aim.y)
	d.z = d.z * math.exp(left * share)
	d.w, d.h = d.w * math.exp(left * share), d.h * math.exp(left * share)
	-- (the place to be there may be another than is there now: it comes over as the map grows)
	u, v = (u or aim.u) + (aim.u - (u or aim.u)) * share, (v or aim.v) + (aim.v - (v or aim.v)) * share
	local vw, vh = G.Size()
	local cu, cv = Within(u - aim.x / d.w, d.w, vw, Beside()), Within(v + aim.y / d.h, d.h, vh)
	-- (there, or as near as the map's edge lets it come)
	if math.abs(left * (1 - share)) < 0.002 and math.abs(cu - d.cu) * d.w + math.abs(cv - d.cv) * d.h < 0.5 then d.z, d.aim = aim.z, nil end
	d.cu, d.cv = cu, cv
	Shift(d)
end
-- To a place of the map, so close (z; as close as it is now without).
local function To(d, u, v, z)
	d.aim = { z = z or d.z, u = u, v = v, x = 0, y = 0 }
	if ns.Still() then Zoom(d, 1) end
end
local function MyPlaceOn(d)
	local u, v = XY(Ask(C_Map.GetPlayerMapPosition, d.ui, 'player'))
	if u and u > 0 and u < 1 and v > 0 and v < 1 then return u, v end
end

function ns.FlatWheel(delta, x, y)
	local d = Field()
	if not d then return ns.InsideWheel and ns.InsideWheel(delta, x, y) end
	local z = (d.aim and d.aim.z or d.z) * (delta > 0 and NOTCH or 1 / NOTCH)
	if z < 1 / NOTCH * 1.001 then return false end         -- (out from the whole of it: Globe.lua leaves the map)
	z = math.max(1, math.min(Most(d), z))
	local u, v
	if d.follow then
		u, v = MyPlaceOn(d)
		if u then x, y = Points(u, v) end
	end
	if not u then u, v = x / d.w + d.cu, d.cv - y / d.h end
	d.aim = { z = z, u = u, v = v, x = x, y = y }
	if ns.Still() then Zoom(d, 1) end
	return true
end
function ns.FlatDrag(dx, dy)
	local d = Field()
	if not d then return ns.InsideDrag and ns.InsideDrag(dx, dy) end
	if d.z <= 1 or dx == 0 and dy == 0 then return false end
	d.cu, d.cv, d.follow, d.aim = d.cu - dx / d.w, d.cv + dy / d.h, nil, nil
	Shift(d)
	return true
end
function ns.FlatKeys(tx, ty, tz, elapsed)
	local d = Field()
	if not d then return ns.InsideKeys and ns.InsideKeys(tx, ty, tz, elapsed) end
	if tx == 0 and ty == 0 and tz == 0 then return true end
	if tz ~= 0 then
		if d.z <= 1 and tz < 0 then return false end
		d.aim, d.z = nil, math.max(1, math.min(Most(d), d.z * math.exp(tz * KEYED * elapsed)))
	end
	if tx ~= 0 or ty ~= 0 then
		d.aim, d.follow = nil, nil
		d.cu, d.cv = d.cu + tx * PAN * elapsed / d.w, d.cv - ty * PAN * elapsed / d.h
	end
	Shift(d)
	return true
end
-- Whether it goes with you now.
function ns.FlatFollows()
	local d = Field()
	return d ~= nil and d.follow == true and d.z > 1 and MyPlaceOn(d) ~= nil
end
-- To one of its places, by yards north and west, so close at least.
function ns.FlatGoTo(n, w, z)
	local d = Field()
	if not (d and d.land) then return false end
	d.follow = nil
	To(d, (d.wy0 - w) / (d.wy0 - d.wy1), (d.wx0 - n) / (d.wx0 - d.wx1), math.max(d.z, z or 2))
	return true
end
local followed = 0
ns.GlobeOn('frame', function(elapsed)
	local d = Field()
	if not d then return end
	if d.aim then return Zoom(d, math.min(1, (elapsed or 0) * EASE)) end
	-- (some twenty times a second is as smooth as you walk)
	followed = followed + (elapsed or 0)
	if not d.follow or d.z <= 1 or followed < 0.05 then return end
	followed = 0
	local u, v = MyPlaceOn(d)
	if not u then return end
	local x, y = Points(u, v)
	if math.abs(x) + math.abs(y) < 0.5 then return end
	local cu, cv = d.cu, d.cv
	d.cu, d.cv = Within(u, d.w, (G.Size()), Beside()), Within(v, d.h, select(2, G.Size()))
	-- (at the map's edge it stays, and you go on)
	if math.abs(d.cu - cu) * d.w + math.abs(d.cv - cv) * d.h > 0.5 then Shift(d) end
end)

---------------------------------------------------------------------------
-- Opening and closing
---------------------------------------------------------------------------
-- A map put up, given as it is described (Describe, or Inside.lua's own).
local function Show(d, auto)
	if flat and flat.ui == d.ui then
		flat.auto = auto or false
		return true
	end
	if flat then Clear() end
	d.auto = auto or false
	flat = d
	laid.ui = nil
	Marks.AllChanged()
	G.Changed()
	return true
end
ns.FlatShow = Show

local function Open(ui, auto)
	if flat and flat.ui == ui then
		flat.auto = auto or false
		return true
	end
	local d = Describe(ui)
	if not d then return false end
	return Show(d, auto)
end

-- Such a place shown, on its own map: the globe turned to it, or the dungeon's or the battleground's map opened there.
-- False where there is no map of it.
function ns.ShowPlace(land, x, y, name, kind)
	local p = Marks.Where(land, x, y)
	if p then
		ns.GoToPlace({ name = name, kind = kind, p = p }, true)
		return true
	end
	if not ns.LandName(land) then return false end
	if FieldOf(land) then
		if not Open(FieldOf(land), false) then return false end
		ns.FlatOn()
		if flat.z > 1 then ns.FlatGoTo(x, y) end
		return true
	end
	if not (ns.FlatFrom(land, x, y) or ns.InsideOpen(land)) then return false end
	if flat.part then ns.InsidePart(nil) end
	ns.FlatOn()                        -- (laid out, so there is something to go about on)
	return ns.InsideGo(x, y, 200)
end

-- The globe turned to a direction outright, with no drawing asked for.
function ns.LookToward(p) G.look.lat, G.look.lon = math.asin(math.max(-1, math.min(1, p[3]))), math.atan2(p[2], p[1]) end

-- Back to the globe, turned to where the flat map's place is (or left as it was, for a place that is
-- not on it).
local function Close(byHand)
	if not flat then return false end
	local was = flat
	flat = nil
	Clear()
	if byHand then declined = was.ui end
	local at = was.inside and was.map and was.k and Marks.Where(was.map, was.cn, was.cw)
	if at then
		-- (a building's map is the globe's own land, seen from as close or closer: the globe has it as large, in the same
		-- place, and goes on from there)
		ns.LookToward(at)
		G.look.r = math.min(was.r, G.Most())
		G.GlideTo(at, G.look.r / 1.3)
	elseif was.map then
		local mid = Marks.Where(was.map, (was.wx0 + was.wx1) / 2, (was.wy0 + was.wy1) / 2)
		local corner = Marks.Where(was.map, was.wx0, was.wy0)
		if mid and corner then
			local reach = math.acos(math.max(-1, math.min(1, G.Dot(mid, corner))))
			-- (set there outright, a little closer in, and eased out: the city's map opens out into the land)
			ns.LookToward(mid)
			G.look.r = G.FitRadius(reach * 0.45)
			G.GlideTo(mid, G.FitRadius(reach * 0.8))
		end
	end
	Marks.AllChanged()
	G.Changed()
	return true
end

function ns.FlatOpen(ui) return Open(ui, false) end
function ns.FlatClose() return Close(true) end
-- The flat map taken down without a word, by something that is about to turn the globe itself.
function ns.FlatLeave()
	if not flat then return end
	flat = nil
	Clear()
	Marks.AllChanged()
end

-- A press while a flat map is up that is the globe's to take: a right-click (or its like by key,
-- wheel or stick) closes the map.
function ns.FlatPress(button)
	if not flat then return false end
	if button == 'RightButton' and not (ns.InsideOut and ns.InsideOut()) then Close(true) end
	return true
end

-- Turn the globe to one of the game's maps (the game's map was asked for it): a city or a
-- battleground opens flat, a zone or a continent is fitted in the picture.
function ns.GlobeShowMap(ui)
	if type(ui) ~= 'number' then return false end
	if isCity[ui] or Ask(C_Map.IsCityMap, ui) == true then return Open(ui, false) end
	local info = Ask(C_Map.GetMapInfo, ui)
	local kind = type(info) == 'table' and info.mapType
	if kind == 0 or kind == 1 then
		-- (the map of the whole world, or of all the worlds: the whole globe)
		local look = G.look
		G.GlideTo({ math.cos(look.lat) * math.cos(look.lon), math.cos(look.lat) * math.sin(look.lon), math.sin(look.lat) }, G.Least())
		return true
	end
	local map, wx0, wy0 = Guides.WorldOf(ui, 0, 0)
	local map1, wx1, wy1 = Guides.WorldOf(ui, 1, 1)
	if map and map == map1 and G.continents[map] then
		local mid = Marks.Where(map, (wx0 + wx1) / 2, (wy0 + wy1) / 2)
		local corner = Marks.Where(map, wx0, wy0)
		if mid and corner then
			-- (a map's corners are well outside its land: three fifths of the way to them fills the picture)
			G.GlideTo(mid, G.FitRadius(math.acos(math.max(-1, math.min(1, G.Dot(mid, corner)))) * 0.6))
			return true
		end
		return false
	end
	return Open(ui, false)
end

-- The map of the dungeon you are in, or of the building you are inside (Inside.lua), when such maps
-- are to open by themselves.
local function MineInside()
	if not (ns.InsideMine and ns.Get('globeInside')) then return nil end
	return ns.InsideMine()
end

-- Opening the globe, or Where I Am (asked), in a place with a flat map of its own: true when its map
-- is up. Out in the world, the flat map that was opened for where you were is taken down (and Where I
-- Am takes any down). Inside a building in a city, the building's map comes before the city's.
local function Follow(asked)
	if asked and ns.InsideToMe and ns.InsideToMe() then return true end
	local d = MineInside()
	if d then
		if not asked and declined == d.ui then return false end
		if asked then declined = nil end
		-- (with the dungeon's map up already, from the last time the globe was open: back to where you are in it)
		local up = flat and flat.ui == d.ui and flat.inside and ns.InsideBack
		Show(d, true)
		if up then ns.InsideBack(flat, d, asked) end
		return true
	end
	local ui = ns.Get('globeFlat') and Mine() or nil
	if not ui then
		if flat and (flat.auto or asked) then Close(false) end
		return false
	end
	if not asked and declined == ui then return false end
	if asked then declined = nil end
	local up = flat and flat.ui == ui
	if not Open(ui, true) then return false end
	if asked or not up then flat.follow = true end
	-- (closer in already: it comes to you)
	local u, v = MyPlaceOn(flat)
	if asked and up and flat.w and flat.z > 1 and u then To(flat, u, v) end
	return true
end
ns.FlatFollow = Follow

ns.GlobeOn('show', function() ns.Try('the globe', Follow, false) end)
ns.GlobeOn('hide', function() declined = nil end)

-- Walking out of the place whose map is up (or into another such place) follows you, when the map was
-- opened for where you are.
local function Moved()
	local window = G.Frames()
	if not (window and window:IsShown() and flat and flat.auto) then return end
	local d = MineInside()
	-- (the land from close up goes with you, in and out of its houses, by itself: Inside.lua)
	local with = flat.follow and flat.inside and flat.map and ns.UnitGround('player') == flat.map
	if d then
		if not with then Show(d, true) end
		return
	end
	local ui = Mine()
	if ui == flat.ui then return end
	if ui and ns.Get('globeFlat') then
		Open(ui, true)
	elseif not with then
		Close(false)
	end
end
-- (MINIMAP_UPDATE_ZOOM: the game's word that you have gone indoors, or out)
for _, event in ipairs({ 'ZONE_CHANGED_NEW_AREA', 'ZONE_CHANGED', 'ZONE_CHANGED_INDOORS', 'PLAYER_ENTERING_WORLD', 'MINIMAP_UPDATE_ZOOM' }) do
	Marks.On(event, function() ns.Try('the globe', Moved) end)
end

-- A click on a city that already fills the picture opens its own map.
local byName
ns.GlobeOn('press', function(button, x, y, byKey)
	if flat or button ~= 'LeftButton' or (IsControlKeyDown and IsControlKeyDown()) then return false end
	local p = byKey and G.Under(0, -G.Lift()) or G.Under(x, y)
	if not p then return false end
	local c, zone = G.ZoneAt(p)
	if not zone then return false end
	if not byName then
		byName = {}
		for _, ui in ipairs(CITIES) do
			local info = Ask(C_Map.GetMapInfo, ui)
			if type(info) == 'table' and type(info.name) == 'string' then byName[info.name] = ui end
		end
	end
	local ui = byName[G.ZoneName(zone)]
	if not ui then return false end
	G.Outline(c, zone)
	if G.look.r < G.FitRadius(zone.reach) * FITTED then return false end
	return Open(ui, false)
end)

ns.GlobeOn('paint', function()
	if not flat then return end
	local _, view = G.Frames()
	local words = G.ZoneText()
	words:SetText(flat.name)
	words:Show()
	if not backButton then
		backButton = CreateFrame('Button', nil, view, 'UIPanelButtonTemplate')
		backButton:SetSize(64, 22)
		backButton:SetText('Globe')
		backButton:SetFrameLevel(view:GetFrameLevel() + 6)       -- (over the map's own pictures)
		backButton:SetScript('OnClick', function() ns.Try('the globe', Close, true) end)
		ns.GlobeFit(backButton, 'tab')
	end
	ns.ButtonFit(backButton)
	backButton:Show()
	if flat.inside then ns.InsidePaint(flat, view) end
	PaintMe()
	local me, out = flat.me, G.YOU / 2
	if me then Marks.Room.Take(me[1] - out, me[1] + out, me[2] - out, me[2] + out) end      -- (no words under your arrow)
end)

ns.GlobeOn('frame', function(elapsed)
	if not flat or not flat.w then return end
	since = since + (elapsed or 0)
	if since >= 0.05 then
		since = 0
		PaintMe()
	end
end)

ns.OnSetting(function(key)
	if key == 'globeFlat' and not ns.Get('globeFlat') and flat and flat.auto and not flat.inside then Close(false) end
	if key == 'globeInside' and not ns.Get('globeInside') and flat and flat.auto and flat.inside then Close(false) end
end)

-- The buttons over a flat map: Globe, under the scroll with the floors under it (Floors.lua), or
-- in the corner with none. Laid once the scroll is (Chart.lua asks).
local ROW = 22
function ns.FlatPlace()
	if not (flat and backButton) then return end
	local _, view = G.Frames()
	local x, y = 8, (ns.CartoucheHigh() or 4) + 4
	for _, b in ipairs({ backButton, ns.IAmHereButton and ns.IAmHereButton() }) do
		if b:IsShown() and not (b.atX == x and b.atY == y) then
			b.atX, b.atY = x, y
			b:ClearAllPoints()
			b:SetPoint('TOPLEFT', view, 'TOPLEFT', x, -y)
		end
		x = x + b:GetWidth() + 6
	end
	if ns.FloorsPlace then ns.FloorsPlace(8, y + ROW + 6) end
end
-- How much of the corner they take, under the scroll (points).
function ns.FlatButtonsHigh() return flat and ROW + 4 or 0 end

-- For the checks outside the game.
function ns.FlatState()
	if not flat then return nil end
	local shown = 0
	for i = 1, used do
		if tiles[i]:IsShown() then shown = shown + 1 end
	end
	return { ui = flat.ui, name = flat.name, map = flat.map, w = flat.w, h = flat.h, r = flat.r, tiles = shown, auto = flat.auto,
		inside = flat.inside and ns.InsideState() or nil,
		me = arrow and arrow:IsShown() and flat.me or nil, back = backButton and backButton:IsShown() or false }
end
