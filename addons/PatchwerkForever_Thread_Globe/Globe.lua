-- Globe (Thread): the world on a globe you can spin and zoom.
--
-- An addon cannot make a 3D shape, but it can move the four corners of a picture anywhere on the
-- screen (Texture:SetVertexOffset). So the globe is a ball of pictures: each is laid on the sphere,
-- and every time the globe turns, its four corners are worked out where the eye sees them, in
-- perspective, and the picture is stretched between them.
--
-- The pictures (GLOBE-BLUEPRINT.md), coarsest first, each fading in over the one before as you zoom in:
--   the world            our own parchment picture of the whole sphere (Art.lua, kind 'world')
--   the detail           our own, each continent at 8 yards a pixel (kind 'detail')
--   the ground           the game's own, asked for by number: each terrain tile's minimap picture
--                        (Tiles.lua), in true colour. Drawn where there is land, fading out to the
--                        parchment sea over the tiles round it. With Map Style: Minimap Pictures it is
--                        all there is, at every zoom.
-- A picture is one piece while it is small and flat enough on the screen; else it is split in four,
-- and those again, as far as needed: so a large picture follows the curve of the sphere, and one
-- that crosses the globe's edge is cut down until its pieces are wholly in front (the rest dropped),
-- instead of folding over. The pieces' textures are shared out from a pool and given back when a
-- piece has not been seen for a while.
--
-- The game's continents are separate maps with no sea between them, so where each sits on the ball
-- is chosen here (PLACE): each is laid round its middle, its distances kept from there.
--
-- Turning: drag (it carries on a little after you let go). Zooming: the mouse wheel, toward the
-- pointer, or a double-click to zoom in on a spot. Names: the continents and their zones, from the
-- game's own map list, faded in and out by zoom. Your place: an arrow turned the way you face.
--
-- Hand-made pieces (Art.lua): a compass rose, sea serpents and ships in ink on the open sea, each a
-- picture of its own on the sphere; and a brass ring round the ball (the ring's picture may have a stand
-- under it, or none: its numbers in Art.lua say what is drawn). Zoomed right out, the whole of that
-- picture is in view, the ball as far above the middle as it takes to sit it evenly; zooming in, the
-- ball comes to the middle and grows past the picture, the ring with it.
--
-- Zones (Zones.lua): the one under the pointer is outlined and named; a click turns and zooms the
-- globe to fit it, and a right-click steps back out, to the continent and then the whole globe.
--
-- The window is sized by its corner or fills the screen, and remembers both. Everything the mouse does
-- can be done with keys (Bindings.xml) and with a gamepad (Pad.lua), through ns.GlobeKey: turning and
-- zooming while a key is held, and, with no pointer to go by, the middle of the picture (marked with a
-- cross) standing in for it. Go To lists the continents and their zones.
--
-- What is shown on the globe besides the map itself (marks, trails, quests, people) is in the files
-- after this one. They reach the globe through ns.G (its geometry and frames) and ns.GlobeOn (to be
-- told of a drawing, a frame, a press, a key, the window opening and closing).
local ADDON, ns = ...
if not ns.linked then return end

local sin, cos, sqrt, floor, min, max, abs = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs
local asin, acos, atan2, exp, log = math.asin, math.acos, math.atan2 or math.atan, math.exp, math.log

local TILE = 1600 / 3                 -- yards across a terrain tile
local EDGE = 32 * TILE                -- the world's edge, from its middle (as Routes (Thread) counts cells)
-- the layout comes from Art.lua, written with the pictures (tools/globe_art.py), so the two always agree
local LAYOUT = ns.LAYOUT or {}
local RW = LAYOUT.rw or 19000         -- yards of the world to a radian of the globe (Kalimdor: about 90 degrees tall)
local EYE = 4                         -- the eye, in radii of the globe from its middle
local SEEN = 1 / EYE                  -- a point of the sphere is seen while it is nearer the eye than this
local HIDDEN = acos(SEEN)             -- (the angle from the middle of the view past which nothing is seen)
local LIMB = EYE / sqrt(EYE * EYE - 1)  -- the globe's edge as seen, in radii (a little wider: perspective)
local FRONT = EYE / (EYE - 1)         -- how much larger the point nearest the eye is seen
local VIEW = 600                      -- the picture as it first opens, in points; zoom levels are counted in it
-- The picture can be any size (the window is sized by its corner, or fills the screen): everything is
-- laid out from the globe's middle, and what depends on the picture's size is worked out by Sized.
local viewW, viewH = VIEW, VIEW       -- the picture now (points)
-- The brass ring (Art.lua): its hole is a little wider than the ball. Zoomed right out, the whole of
-- its picture is in view, 8 points clear above and below. The ball is lifted by half of what the picture
-- has more under the hole's middle than over it: a long way for a ring on a stand, hardly at all for a
-- ring alone (and down, should there be more over it).
local RING = ns.RING
local RING_GAP = 1.03                 -- the ring's hole, in radii of the ball as seen
local RMIN, LIFT                      -- the smallest globe (points), and how far it is lifted then
local LIFT_GONE                       -- the globe is in the middle again by this radius (it fills the picture)
local RMAX = VIEW * 60
local function Sized(w, h)
	viewW, viewH = w, h
	local least = min(w, h)
	RMIN, LIFT = least * 0.42, 0
	if RING then
		-- (the ring's picture, in points: as tall as the picture lets it be, and no wider than it)
		local side = min((h - 16) / (RING.bottom - RING.top), w)
		-- (on the table the ring is given no more than a part of the window's height, so that the mat it
		-- stands on shows round it: Table.lua says how many points that is, or nothing)
		local room = ns.GlobeRoom and ns.GlobeRoom()
		if room then side = min(side, room / (RING.bottom - RING.top)) end
		RMIN = side * RING.inner / (RING_GAP * LIMB)
		LIFT = (RING.bottom + RING.top - 2 * RING.cy) * side / 2
	end
	LIFT_GONE = least / 2 / LIMB * 0.95
end
Sized(VIEW, VIEW)
-- Where each continent's middle sits: latitude, longitude (radians). Kalimdor west, the Eastern
-- Kingdoms east (as on the game's world map), Zephra's Isle in the southern sea between them.
local PLACE = { [1] = { 0.05, -1.05 }, [0] = { 0.10, 1.05 }, [2991] = { -0.75, 0.0 } }
local CONTINENT_MAPS = { [1] = 1414, [0] = 1415 }      -- their world maps (others found through the world map, 947)
local GLIDE = 1.1                     -- the longest a glide of the globe takes (seconds): MOVES has the rest
-- splitting: a piece whose middle is seen this far (points) off the middle of its corners is split;
-- a picture is split this deep at most (each step halves it)
local CURVE = 1.5
-- (what lies over the map with nothing in it to line up with the map's own lines is split less finely: a
-- stain or a cloud a few points from where the sphere would have it looks the same, and costs a quarter.
-- Not the tide: its ripples run along the coasts, and cut as coarsely as a stain they lay a tenth of the
-- globe's radius off them by its edge with the whole globe in view, as a shadow of the land beside it.
-- It is cut as the land is, and only its pieces with a ripple in them are drawn: Chart.lua)
local CURVES = { age = 5, wear = 4, sky = 8, cover = 2.5, wash = 2.5, chart = 4, tide = 1.5 }
local EDGE_PIECE = 10                 -- a piece crossing the globe's edge this small (points) is dropped: the sea disc shows there
local DEEPEST = { art = 4, ours = 8, detail = 5, decor = 4, ground = 2, cover = 4, wash = 4, age = 4, wear = 4, sky = 5,
	chart = 5, tide = 4 }
-- a ground tile that fades out toward a corner is cut smaller, since a piece can fade only straight
-- across or straight down: as deep as this at most, and no smaller than this on the screen (points)
local FADE_DEEPEST, FADE_PIECE = 4, 48
local NEAR_MOST = 10                  -- the ground is picked by place while the picture shows fewer tiles than this from its middle
-- which is drawn over which: the map, the ground, the fog over undiscovered land, the wash that
-- colours a zone by its levels (over the fog too: where to go next is mostly land not yet
-- seen), then the paper's age and the clouds. (The tide's ripples lie with the ink drawings, the chart's
-- lines with the paper's age: Chart.lua; the night side, drawn flat over them all: Sky.lua.)
local SUBLEVEL = { art = -3, ours = -2, detail = -1, decor = 0, ground = 1, cover = 2, wash = 3, age = 4, wear = 5, sky = 6,
	tide = 0, chart = 4 }
-- zooming in: our detail pictures (8 yards a pixel) fade in over the world picture (58 yards a pixel) as
-- its pixels would start to show, then the ground (the minimap's pictures, 2 yards a pixel) over the
-- detail as its pixels would (by the globe's radius in points)
local DETAIL_FROM, DETAIL_TO = VIEW * 0.55, VIEW * 0.9
local GROUND_FROM, GROUND_TO = VIEW * 4, VIEW * 7
local MAP_FADE = 0.06                 -- how much of a continent map, from each edge, fades into the sea
local RELEASE = 20                    -- seconds a piece unseen keeps its texture
-- names: continents fade out, zones in, as you zoom (by the globe's radius in points)
local NAMES = {
	continent = { from = 0, full = 0, fade = VIEW * 1.5, gone = VIEW * 2.8,
		font = 'Fonts\\MORPHEUS.TTF', size = 22, colour = { 1, 0.86, 0.55 } },
	zone = { from = VIEW * 1.4, full = VIEW * 2.6, fade = VIEW * 28, gone = VIEW * 45,
		font = 'Fonts\\FRIZQT__.TTF', size = 13, colour = { 1, 0.95, 0.85 } },
	sea = { from = 0, full = 0, fade = VIEW * 2.2, gone = VIEW * 4,
		font = 'Fonts\\MORPHEUS.TTF', size = 15, colour = { 0.80, 0.93, 0.96 }, low = true },
}
-- the seas' names, where they lie on the globe's own layout (latitude, longitude)
-- (the Maelstrom is drawn at the middle of the Great Sea, tools/globe_art.py: its name is under it, and
-- the sea's own name south of that)
local SEAS_NAMED = {
	{ 'The Great Sea', -0.42, 0.0 }, { 'The Veiled Sea', 0.15, -2.35 }, { 'The Forbidding Sea', 0.30, 2.25 },
	{ 'The South Seas', -0.95, -1.2 }, { 'The Maelstrom', -0.25, 0.0 },
}
-- zones (Zones.lua, made by tools/globe_art.py from the area of each terrain chunk)
local ZONES = ns.ZONES or {}
local LINE = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\line'     -- (across it: dark edges, a pale middle)
local LINE_WIDTH = 5                  -- an outline's width (points)
local LINE_STEP = 3                   -- an outline's points nearer than this on the screen (points) are passed over
local FIT = 0.82                      -- a zone fitted takes up this much of the picture
local CLICK = 8                       -- a press that goes no further than this (points) from where it was made is a click, not a drag, however long it is held
local EDGES_W, EDGES_H = 20, 64       -- the window round the picture: across, and up and down (title and foot)
local VIEW_LEAST = 320                -- the smallest picture the window can be sized to
local side = 0                        -- room kept at the window's right for a panel beside the picture (ns.GlobeSide)
local KEY_TURN = 420                  -- a held key turns the globe as a drag this fast would (points a second)
local KEY_ZOOM = 1.6                  -- and zooms this fast (the zoom's logarithm a second)
local MOVES = {
	LIFT_OUT = 0.15,                  -- a glide that turns the globe further than this (radians) pulls back on its way, and dives in
	IDLE = 20,                        -- Turn When Left Alone: the globe, zoomed out, turns after this many seconds left alone
	IDLE_TURN = 0.05,                 -- radians a second
	QUICK = 0.25,                     -- with Reduce Motion the globe is there at once, and comes up again in this long (seconds)
	FAINT = 0.35,                     -- from this strong
	-- a glide takes the first of these at least, and the second more for each picture's width it goes past and
	-- each time it zooms by e (both on a scale that grows ever more slowly: ln)
	HOP = 0.28, MORE = 0.34, ZOOMS = 0.6,
	KEY_FIRST = 0.45, KEY_MORE = 1.7, KEY_MOST = 1.8,      -- a key that turns: how fast at first, how much more a second, at most (of KEY_TURN)
	TAKEN = 24,                       -- the pointer moved this far (points) after keys were used: the mouse is used again
}

---------------------------------------------------------------------------
-- The sphere
---------------------------------------------------------------------------
-- A place on the sphere (latitude, longitude): the way out from the middle there, then east, then north.
local function Basis(lat, lon)
	local cl, sl, co, so = cos(lat), sin(lat), cos(lon), sin(lon)
	return cl * co, cl * so, sl, -so, co, 0, -sl * co, -sl * so, cl
end

local continents = {}                 -- by the game's map number

-- A point of a continent (column gx, row gy, in tiles) on the sphere, as a direction: laid round the
-- continent's middle, its distance and bearing from there kept.
local function OnGlobe(c, gx, gy)
	local e, n = (gx - c.cx) * TILE, (c.cy - gy) * TILE
	local d = sqrt(e * e + n * n)
	local b = c.basis
	if d < 1e-6 then return b[1], b[2], b[3] end
	local cr, sr = cos(d / RW), sin(d / RW) / d
	return cr * b[1] + sr * (e * b[4] + n * b[7]),
		cr * b[2] + sr * (e * b[5] + n * b[8]),
		cr * b[3] + sr * (e * b[6] + n * b[9])
end

-- A place in the world (world x, world y, as UnitPosition gives them) on the sphere.
local function WorldOnGlobe(c, wx, wy)
	return { OnGlobe(c, (EDGE - wy) / TILE, (EDGE - wx) / TILE) }
end

local function Dot(p, q) return p[1] * q[1] + p[2] * q[2] + p[3] * q[3] end

---------------------------------------------------------------------------
-- The pictures
---------------------------------------------------------------------------
-- A picture: { fdid, layer ('art' or 'ground'), coords (the part of its texture: u0, u1, v0, v1),
-- At(fu, fv) (a point of it, 0 to 1 across and down, on the sphere), Fade(fu, fv) (how much of it
-- shows there: 1, less toward a continent map's edges), tint ({ r, g, b }: it is drawn in that colour;
-- a picture given another tint table is coloured again), c (its continent), root (its first piece) }.
local pictures = { art = {}, ours = {}, detail = {}, decor = {}, ground = {} }

local function Prepare()
	if next(continents) then return end
	for _, c in ipairs(ns.TILES or {}) do
		local sx, sy, n = 0, 0, 0
		for index in pairs(c.tiles) do
			sx, sy, n = sx + index % 64, sy + floor(index / 64), n + 1
		end
		if n > 0 then
			local laid = LAYOUT.continents and LAYOUT.continents[c.map]
			local place = laid and { laid.lat, laid.lon } or PLACE[c.map] or { 0, 0 }
			c.cx, c.cy = laid and laid.cx or sx / n + 0.5, laid and laid.cy or sy / n + 0.5
			c.basis = { Basis(place[1], place[2]) }
			continents[c.map] = c
			-- The ground is drawn where there is land (Zones.lua says which tiles have any). So that it
			-- does not end in a square edge out at sea, each corner between tiles is worth 1 where one of
			-- the four tiles round it has land, and 0 where none has (or one of them has no picture at
			-- all); a tile shows as much as its corners say, fading between them. So the tiles of open sea
			-- next to land fade out, and those further off are left to the parchment.
			local data, landed = ZONES[c.map], nil
			if data and type(data.land) == 'string' then
				landed = {}
				for index in data.land:gmatch('%d+') do landed[tonumber(index)] = true end
			end
			local function Corner(x, y)
				local any = false
				for ty = y - 1, y do
					for tx = x - 1, x do
						if tx < 0 or tx > 63 or ty < 0 or not c.tiles[ty * 64 + tx] then return 0 end
						any = any or landed[ty * 64 + tx]
					end
				end
				return any and 1 or 0
			end
			c.ground = {}
			for index, fdid in pairs(c.tiles) do
				local tx, ty = index % 64, floor(index / 64)
				local pic = { fdid = fdid, layer = 'ground', c = c, coords = { 0, 1, 0, 1 },
					At = function(fu, fv) return { OnGlobe(c, tx + fu, ty + fv) } end }
				local shows = true
				if landed then
					local ul, ur, ll, lr = Corner(tx, ty), Corner(tx + 1, ty), Corner(tx, ty + 1), Corner(tx + 1, ty + 1)
					shows = ul + ur + ll + lr > 0
					if shows and ul + ur + ll + lr < 4 then
						pic.Fade = function(fu, fv)
							return (ul + (ur - ul) * fu) * (1 - fv) + (ll + (lr - ll) * fu) * fv
						end
						-- (fading toward a corner, not straight across or down: cut smaller)
						if ul + lr ~= ur + ll then pic.deepest, pic.uneven = FADE_DEEPEST, true end
					end
				end
				if shows then
					pictures.ground[#pictures.ground + 1] = pic
					c.ground[index] = pic
				end
			end
		end
	end
	-- our own pictures (Art.lua, made by tools/globe_art.py): the whole world in pieces, each over the
	-- longitudes and latitudes it covers; or one over a continent's terrain tiles
	for _, a in ipairs(ns.ART or {}) do
		if a.kind == 'world' then
			local l0, l1, a0, a1 = a.lon[1], a.lon[2], a.lat[1], a.lat[2]
			pictures.ours[#pictures.ours + 1] = { fdid = a.file, layer = 'ours', world = true, coords = { 0, 1, 0, 1 },
				At = function(fu, fv)
					local lon, lat = l0 + (l1 - l0) * fu, a0 + (a1 - a0) * fv
					return { cos(lat) * cos(lon), cos(lat) * sin(lon), sin(lat) }
				end }
			pictures.world = true
		elseif a.kind == 'decor' then
			-- (an ink piece on the open sea: a square round its middle, its distances kept from there)
			local b, size = { Basis(a.lat, a.lon) }, a.size
			-- (flip: the picture turned to face the other way)
			pictures.decor[#pictures.decor + 1] = { fdid = a.file, layer = 'decor', coords = a.flip and { 1, 0, 0, 1 } or { 0, 1, 0, 1 },
				At = function(fu, fv)
					local e, n = (fu - 0.5) * size, (0.5 - fv) * size
					local d = sqrt(e * e + n * n)
					if d < 1e-9 then return { b[1], b[2], b[3] } end
					local cr, sr = cos(d), sin(d) / d
					return { cr * b[1] + sr * (e * b[4] + n * b[7]), cr * b[2] + sr * (e * b[5] + n * b[8]),
						cr * b[3] + sr * (e * b[6] + n * b[9]) }
				end }
		elseif continents[a.map] then
			local c = continents[a.map]
			local c0, c1, r0, r1 = a.columns[1], a.columns[2], a.rows[1], a.rows[2]
			local layer = a.kind == 'detail' and 'detail' or 'ours'
			pictures[layer][#pictures[layer] + 1] = { fdid = a.file, layer = layer, c = c, coords = { 0, 1, 0, 1 },
				At = function(fu, fv) return { OnGlobe(c, c0 + (c1 - c0) * fu, r0 + (r1 - r0) * fv) } end }
		end
	end
end

-- Each continent's world map: the two the game has always had, and any other the world map lists.
local function FindMaps()
	local found = {}
	for map, uiMap in pairs(CONTINENT_MAPS) do found[map] = uiMap end
	local ok, children = pcall(C_Map.GetMapChildrenInfo, 947, Enum and Enum.UIMapType and Enum.UIMapType.Continent)
	for _, info in ipairs(ok and type(children) == 'table' and children or {}) do
		local okw, map = pcall(C_Map.GetWorldPosFromMapPos, info.mapID, CreateVector2D(0.5, 0.5))
		if okw and type(map) == 'number' and not found[map] then found[map] = info.mapID end
	end
	return found
end

-- A world map as a function from its own place (0 to 1 across and down) to the world, and back.
local function MapToWorld(uiMap)
	local function World(u, v)
		local ok, _, w = pcall(C_Map.GetWorldPosFromMapPos, uiMap, CreateVector2D(u, v))
		if ok and w then return w:GetXY() end
	end
	local x00, y00 = World(0, 0)
	local x10, y10 = World(1, 0)
	local x01, y01 = World(0, 1)
	if not (x00 and x10 and x01) then return nil end
	return function(u, v)
		return x00 + (x10 - x00) * u + (x01 - x00) * v, y00 + (y10 - y00) * u + (y01 - y00) * v
	end
end

-- The painted world map of a continent: the game's pictures of it (C_Map.GetMapArtLayerTextures),
-- laid where the map says each of its points is in the world. False when the game has none.
local function ArtPictures(c)
	local uiMap = c.uiMap
	if not uiMap then return false end
	local ok, layers = pcall(C_Map.GetMapArtLayers, uiMap)
	local layer = ok and type(layers) == 'table' and layers[1]
	local ok2, files = pcall(C_Map.GetMapArtLayerTextures, uiMap, 1)
	if not (layer and ok2 and type(files) == 'table' and #files > 0) then return false end
	local lw, lh, tw, th = layer.layerWidth, layer.layerHeight, layer.tileWidth, layer.tileHeight
	if not (lw and lh and tw and th and lw > 0 and lh > 0 and tw > 0 and th > 0) then return false end
	local toWorld = MapToWorld(uiMap)
	if not toWorld then return false end
	local function Ramp(t) t = max(0, min(1, t / MAP_FADE)); return t * t * (3 - 2 * t) end
	local cols, rows = math.ceil(lw / tw), math.ceil(lh / th)
	for j = 1, rows do
		for i = 1, cols do
			local fdid = files[(j - 1) * cols + i]
			local x0, y0 = (i - 1) * tw, (j - 1) * th
			local w, h = min(tw, lw - x0), min(th, lh - y0)
			if fdid and w > 0 and h > 0 then
				local function MapUV(fu, fv) return (x0 + w * fu) / lw, (y0 + h * fv) / lh end
				pictures.art[#pictures.art + 1] = { fdid = fdid, layer = 'art', c = c, coords = { 0, w / tw, 0, h / th },
					At = function(fu, fv)
						local wx, wy = toWorld(MapUV(fu, fv))
						return WorldOnGlobe(c, wx, wy)
					end,
					Fade = function(fu, fv)
						local u, v = MapUV(fu, fv)
						return min(Ramp(u), Ramp(1 - u), Ramp(v), Ramp(1 - v))
					end }
			end
		end
	end
	c.hasArt = true
	return true
end

local artReady = false
local function PrepareArt()
	if artReady then return end
	artReady = true
	Prepare()
	local maps = FindMaps()
	for _, c in ipairs(ns.TILES or {}) do
		if continents[c.map] then
			c.uiMap = maps[c.map]
			ArtPictures(c)
		end
	end
end

-- Raised Land: the map is not flat on the ball. Every point of it stands out from the middle by how high
-- the land is there (Heights.lua, from the game's terrain: tools/globe_height.py), so mountains stand up
-- from the plains and shift against them as the globe turns. What floats (clouds, marks, names) stands a
-- little further out still, over the land (Floating Clouds And Marks).
--   A point (a table { x, y, z }, a direction) keeps how far out it stands as p.h (a part of the globe's
-- radius; nil for none), worked out once, and p.v, the count (Land.ver) it was worked out at: the settings
-- changing makes a new count, and every point is worked out again. Seen and Corner draw it that far out.
--   Toward the globe's edge the rise is taken away (Land.FADE), so the edge stays a clean circle, and what
-- is said of a piece being in front of the edge or behind it stays true of it raised.
-- (This file's main part is near the most local names a Lua function can hold: Land's numbers and
-- functions are kept in it.)
local Land = { ver = 1, raise = 0, float = 0, want = -1,
	TOP = 0.075,                      -- how far out the highest land stands (a part of the globe's radius)
	CURVE = 0.7,                      -- low land is raised more than its share (1: in proportion), or the plains would lie flat
	-- the rise is all there half the way from the globe's edge to its middle (in depth), and none at the
	-- edge: wider than that, and a mountain well in front would be seen past the edge of the ball
	FADE = 1 / 0.5,
	-- what floats over the land, and how far (a part of the globe's radius): marks, names (the clouds say
	-- their own: Effects.lua)
	MARKS = 0.014, NAMES = 0.022,
	HELD = { __mode = 'v' },          -- (a picture's points are kept only while a piece holds them)
	points = 0,                       -- how many points were worked out at this drawing
	-- A soft picture (pic.soft: a cloud, its shadow) is cut evenly, every piece of it the same size at a
	-- drawing, so no piece lies beside two smaller ones and no line shows between them; and it thins out
	-- toward the globe's edge, between these depths, so that nothing of it need be cut fine there.
	RIM = { SEEN + 0.10, SEEN + 0.38 },
	BOW = 18,                         -- it is cut until a piece's middle is this near (points) the flat between its corners
	WHOLE = { 1, 1, 1, 1 } }

-- A piece of a picture: the part fu0..fu1 across, fv0..fv1 down; its corners and middle on the sphere,
-- and how far its corners reach from its middle (radians, and straight through the sphere); its four
-- halves made when first needed. A point is { x, y, z } and is the picture's own (At makes it new), and
-- there is one for each place of the picture, whichever of its pieces meet there (Land.Point keeps them
-- by their place): neighbours share their corners, so that where each is seen is worked out once a
-- drawing for all of them (Corner keeps it in the point: [4] the drawing, [5] [6] [7] where it was seen
-- then), and two pieces side by side can never disagree about the corner between them.
local function Piece(pic, fu0, fu1, fv0, fv1, depth, ul, ll, ur, lr)
	local mid = Land.Point(pic, (fu0 + fu1) / 2, (fv0 + fv1) / 2)
	ul, ll = ul or Land.Point(pic, fu0, fv0), ll or Land.Point(pic, fu0, fv1)
	ur, lr = ur or Land.Point(pic, fu1, fv0), lr or Land.Point(pic, fu1, fv1)
	local least = min(Dot(mid, ul), Dot(mid, ll), Dot(mid, ur), Dot(mid, lr))
	local reach = acos(max(-1, min(1, least)))
	-- (how far its middle stands from the flat between its corners, in radii of the globe: by the sphere's
	-- curve, and by the land's rise there against its rise at the corners. What it is cut by: Visit)
	local ax, ay, az = (ul[1] + ll[1] + ur[1] + lr[1]) / 4 - mid[1], (ul[2] + ll[2] + ur[2] + lr[2]) / 4 - mid[2], (ul[3] + ll[3] + ur[3] + lr[3]) / 4 - mid[3]
	local bow = sqrt(ax * ax + ay * ay + az * az) + abs((mid.h or 0) - ((ul.h or 0) + (ll.h or 0) + (ur.h or 0) + (lr.h or 0)) / 4)
	return { pic = pic, fu0 = fu0, fu1 = fu1, fv0 = fv0, fv1 = fv1, depth = depth, ul = ul, ll = ll, ur = ur, lr = lr, mid = mid,
		reach = reach, chord = 2 * sin(reach / 2),
		hideBelow = cos(min(math.pi, HIDDEN + reach)),    -- (wholly behind while its middle is seen less than this)
		deep = depth >= (pic.deepest or DEEPEST[pic.layer]), curve = CURVES[pic.layer] or CURVE,
		bow = bow, loose = Land.LOOSE[pic.layer],    -- (cut more coarsely while the globe moves: Land.Pace)
		-- (a picture that shows unevenly says of each piece: 0 none of it shows, 1 cut it smaller, 2 cut it
		-- smaller while it is large; Explore.lua does, for the ground over land you have not discovered)
		cut = pic.Cut and pic.Cut(fu0, fu1, fv0, fv1, depth) or nil }
end

local function Halves(p)
	local kids = p.kids
	if not kids then
		local pic, fu0, fu1, fv0, fv1, mid = p.pic, p.fu0, p.fu1, p.fv0, p.fv1, p.mid
		local um, vm = (fu0 + fu1) / 2, (fv0 + fv1) / 2
		local d = p.depth + 1
		local top, bottom, left, right = Land.Point(pic, um, fv0), Land.Point(pic, um, fv1), Land.Point(pic, fu0, vm), Land.Point(pic, fu1, vm)
		kids = { Piece(pic, fu0, um, fv0, vm, d, p.ul, left, top, mid), Piece(pic, um, fu1, fv0, vm, d, top, mid, p.ur, right),
			Piece(pic, fu0, um, vm, fv1, d, left, p.ll, mid, bottom), Piece(pic, um, fu1, vm, fv1, d, mid, bottom, right, p.lr) }
		p.kids = kids
		Land.cuts = (Land.cuts or 0) + 1      -- (how many pieces have been cut in four: what the first drawing of new ground costs)
	end
	return kids
end

---------------------------------------------------------------------------
-- The window's state
---------------------------------------------------------------------------
local window, view, canvas, ocean, halo, dot, arrow, statsText, zoneText, ring, grip, fullButton, cross, back, title
-- What the files after this one ask to be told: 'paint' (r: after each drawing of the map), 'frame'
-- (elapsed: each frame the window is shown), 'press' (button, x, y, byKey: a click on the picture, in
-- points from the globe's middle; a function returning true has dealt with it, and the globe does
-- nothing more), 'key' (what: a key the globe itself has no use for), 'show', 'hide', 'place' (the
-- window was put somewhere: full screen or back), 'pictures' (r, shade, style: more pictures to lay on
-- the globe at this drawing, each with G.Draw), 'input' (something was done to the globe by hand: a
-- press, the wheel, a key), 'drag' (what, x, y: 'start', 'move' or 'stop' of a press that moves, with Alt
-- held; a function returning true at its start takes the whole drag, and the globe is not turned),
-- 'tools' (root: entries for the Tools menu).
-- A place with a flat map of its own (a city, a battleground) is shown by Flat.lua in the same picture:
-- while it is (ns.FlatOn), the globe draws nothing of its own and is not turned or zoomed.
local hooks = { paint = {}, frame = {}, press = {}, rest = {}, leave = {}, key = {}, show = {}, hide = {}, place = {}, pictures = {}, input = {},
	drag = {}, tools = {} }

-- A text on the globe: its font, and how it is set off from the map under it. The game's fonts come
-- with a drop shadow, and an outline over that is twice as heavy down and to the right: it clogs small
-- letters, and a number looks pushed off the middle of its mark. So a text has an outline and no
-- shadow, or (Name Style: Shadow) a shadow and no outline, never both.
--   how    nil: a name (as Name Style says); 'plain': ink on a
--          panel, neither, but heavier with Bolder Text; 'always': an outline
--          whatever the setting (a number on a mark)
--   back   the size in the game's plain font, where this client lacks the font asked for
do
	local texts = {}
	local function Set(fs, t)
		local plain = t.how == 'plain'
		local outline = t.how == 'always' or (not plain and ns.Get('globeNameEdge') ~= 'shadow')
		local flags = outline and 'OUTLINE' or ''
		-- (Text Size: every text on the globe larger or smaller)
		local scale = min(ns.TextScale(), t.most or 9)
		local size, back = floor(t.size * scale + 0.5), floor((t.back or t.size) * scale + 0.5)
		if not fs:SetFont(t.font, size, flags) then fs:SetFont('Fonts\\FRIZQT__.TTF', back, flags) end
		if fs.SetShadowOffset and fs.SetShadowColor then
			if outline then
				fs:SetShadowOffset(0, 0)
			elseif plain then
				-- (ink on a panel: heavier with Bolder Text, by its own shadow)
				if not ns.TextBold(fs) then fs:SetShadowOffset(0, 0) end
			else
				fs:SetShadowColor(0, 0, 0, 1)
				fs:SetShadowOffset(1, -1)
			end
		end
	end
	-- How much larger every text on the globe is drawn (Text Size): 1 as it comes. A panel that holds text is
	-- as much larger, or as large as its text is measured to be: at a fixed size, larger text ran out of it.
	function ns.TextScale() return max(0.6, min(2, (tonumber(ns.Get('globeTextSize')) or 100) / 100)) end
	-- A text as it stands: how wide the whole of it is, and how high (wrapped at `wrap` points, if given).
	-- Where the game cannot say, it is reckoned from the letters: a letter about half its font's size wide.
	function ns.TextWide(fs, text)
		local w = fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs.GetStringWidth and fs:GetStringWidth() or 0
		if w > 0 then return w end
		local _, size = fs:GetFont()
		return #(text or fs:GetText() or '') * (size or 10) * 0.52
	end
	function ns.TextHigh(fs, text, wrap)
		local h = fs.GetStringHeight and fs:GetStringHeight() or 0
		if h > 0 then return h end
		local _, size = fs:GetFont()
		size = size or 10
		local lines = 0
		for line in ((text or fs:GetText() or '') .. '\n'):gmatch('(.-)\n') do
			-- (a colour's marks are not letters)
			local n = #line:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')
			lines = lines + (wrap and max(1, math.ceil(n * size * 0.52 / wrap)) or 1)
		end
		return lines * size * 1.1
	end
	-- Bolder Text: the game has each font in one weight. A text is made heavier by its own shadow: in the
	-- text's own colour (`r, g, b`, where the caller has just set it; else as the text says it is), three
	-- quarters of a point to its right. False with the setting off: the caller then sets the shadow it had.
	function ns.TextBold(fs, r, g, b)
		if not (fs.SetShadowOffset and fs.SetShadowColor) or not ns.Get('globeBold') then return false end
		if not r and fs.GetTextColor then r, g, b = fs:GetTextColor() end
		fs:SetShadowColor(r or 1, g or 1, b or 1, 1)
		fs:SetShadowOffset(0.75, 0)
		return true
	end
	function ns.GlobeText(fs, font, size, how, back)
		local t = { font = font, size = size, how = how, back = back }
		-- (ink on a panel takes its colour after this: its shadow is kept in that colour)
		if how == 'plain' and not texts[fs] and fs.SetTextColor then
			local colour = fs.SetTextColor
			fs.SetTextColor = function(self, r, g, b, a)
				colour(self, r, g, b, a)
				ns.TextBold(self, r, g, b)
			end
		end
		texts[fs] = t
		Set(fs, t)
		return fs
	end
	-- A text drawn no larger than this, whatever Text Size says (it stands in something that has no more room).
	function ns.TextMost(fs, most)
		local t = texts[fs]
		if t and t.most ~= most then
			t.most = most
			Set(fs, t)
		end
	end
	-- The words on the panels, one set for all: a title, a line, and small words beside them, on dark stone or
	-- on paper. All in the game's plain font: the map's lettering is hard to read this small, and is kept for
	-- names on the globe and the few large titles.
	ns.WORDS = { title = 15, line = 12, small = 11,
		stone = { title = { 1, 0.86, 0.48 }, line = { 0.97, 0.93, 0.85 }, small = { 0.86, 0.81, 0.71 } },
		paper = { title = { 0.36, 0.13, 0.04 }, line = { 0.17, 0.10, 0.04 }, small = { 0.26, 0.17, 0.08 } } }
	-- (small words after others on one line of a list: the same colour, written into the text)
	ns.SOFT = '|cffdbcfb5%s|r'
	function ns.PanelWords(fs, kind, ground)
		local c = ns.WORDS[ground][kind]
		ns.GlobeText(fs, 'Fonts\\FRIZQT__.TTF', ns.WORDS[kind], 'plain')
		fs:SetTextColor(c[1], c[2], c[3])
		return fs
	end
	ns.OnSetting(function(key)
		if key == 'globeNameEdge' or key == 'globeTextSize' or key == 'globeBold' then
			for fs, t in pairs(texts) do Set(fs, t) end
		end
	end)
end
-- How much larger the marks are drawn (Mark Size).
function ns.MarkScale() return max(0.6, min(2, (tonumber(ns.Get('globeMarkSize')) or 100) / 100)) end
-- Reduce Motion: the light steady, nothing turning or drifting, no inking in, and glides short.
function ns.Still() return ns.Get('globeStill') and true or false end
function ns.GlobeOn(what, fn) hooks[what][#hooks[what] + 1] = fn end
-- The next click on the globe is this function's (button, x, y, byKey), before any mark or place gets it.
-- says: what that press does, in words.
function ns.GlobeNextPress(fn, says) hooks.once, hooks.says = fn, fn and says or nil end
function ns.NextPressWaits() return hooks.once ~= nil end
function ns.NextPressSays() return hooks.once and (hooks.says or 'This place') or nil end
local function Fire(what, ...)
	if what == 'press' and hooks.once then
		local once = hooks.once
		hooks.once = nil
		if ns.Try('the globe', once, ...) then return true end
	end
	for _, fn in ipairs(hooks[what]) do
		local ok, dealt = pcall(fn, ...)
		if not ok then
			ns.Try('the globe', error, dealt, 0)
		elseif dealt then
			return true
		end
	end
	return false
end
local held = { x = 0, y = 0, z = 0 }  -- keys held: the way the view moves (east, north) and zooms (in), each -1 to 1
local pad = { x = 0, y = 0, z = 0 }   -- and a gamepad's sticks, the same way
local byKeys = false                  -- the last thing done was by key or gamepad: the picture's middle is the pointer
local look = { lat = 0.05, lon = 0, r = RMIN }
local lift = 0                        -- how far the globe is drawn above the middle of the picture (points)
local aim = { r = look.r }            -- the zoom being eased toward, and the point held under the pointer
                                      -- (x, y: where in the picture, from its middle)
local basis                           -- the eye's: out, east, north (Basis of look)
local b1, b2, b3, b4, b5, b6, b7, b8, b9 = 1, 0, 0, 0, 1, 0, 0, 0, 1   -- (the same, for the drawing: no table to look in)
local drawingAt = 0                   -- the time of the drawing being made
local dirty = false
local glide                           -- Where I Am on its way
local coast                           -- a drag's turn carrying on after it: radians a second
local last = { drawn = 0, ms = 0, made = 0, ground = 0, map = 0, names = 0 }
local drawnNow, drawnBefore = {}, {}  -- the pieces drawn this time and the time before
-- textures given back, for the next piece: kept by the picture they hold (so a piece of the same picture
-- takes one with no new picture set), and which pictures have one spare; and how many are spare in all
local pool, spareOf, spare = {}, {}, 0
local owned = {}                      -- pieces holding a texture
local labels                          -- the names on the globe (made at the first drawing)
local hover                           -- the zone under the pointer: { c = its continent, zone = it }
local lineTex, linesUsed = {}, 0      -- the pictures an outline is drawn with, and how many are in use

-- each style's sea and the rim round it
local SEAS = {
	parchment = { sea = LAYOUT.sea or { 0.72, 0.68, 0.56 }, rim = { 0.30, 0.20, 0.10, 0.45 } },
	minimap = { sea = { 0.03, 0.10, 0.22 }, rim = { 0.35, 0.60, 1, 0.22 } },
}
local colours = {}
local function Colour(slot, r, g, b, a)
	local c = colours[slot]
	if not c then
		c = CreateColor(r, g, b, a)
		colours[slot] = c
	end
	c:SetRGBA(r, g, b, a)
	return c
end

-- Can this client move a picture's corners? (Without it there is no globe to draw.)
local function CanBend()
	local probe = UIParent:CreateTexture(nil, 'BACKGROUND')
	local can = type(probe.SetVertexOffset) == 'function'
	probe:Hide()
	return can
end

local function Round(texture)
	local mask = canvas:CreateMaskTexture()
	mask:SetTexture('Interface\\CHARACTERFRAME\\TempPortraitAlphaMask', 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
	mask:SetAllPoints(texture)
	texture:AddMaskTexture(mask)
	return mask
end

-- Where a direction on the sphere is seen: x, y from the middle of the picture (points), and its depth.
-- (Raised as the land is there; float: this much further out, for what floats over the land. The depth is
-- the direction's own, as if not raised: it says which side of the globe's edge the point is on.)
local function Seen(p, r, float)
	local b = basis
	local z = p[1] * b[1] + p[2] * b[2] + p[3] * b[3]
	local h = p.h
	if p.v ~= Land.ver then h = Land.Lifted(p) end
	if float then h = (h or 0) + float * Land.float end
	local k
	if h and z > SEEN then
		local f = min(1, (z - SEEN) * Land.FADE)
		local s = 1 + h * f * f
		k = EYE / (EYE - z * s) * r * s
	else
		k = EYE / (EYE - z) * r
	end
	return (p[1] * b[4] + p[2] * b[5] + p[3] * b[6]) * k, (p[1] * b[7] + p[2] * b[8] + p[3] * b[9]) * k, z
end
-- (The same with nothing raised: for what is not a place on the map.)
function Land.Plain(p, r)
	local b = basis
	local z = p[1] * b[1] + p[2] * b[2] + p[3] * b[3]
	local k = EYE / (EYE - z) * r
	return (p[1] * b[4] + p[2] * b[5] + p[3] * b[6]) * k, (p[1] * b[7] + p[2] * b[8] + p[3] * b[9]) * k, z
end

-- The same for a point of a piece, worked out once a drawing (pieces share their corners).
local frame = 0                       -- each drawing's number
-- A drawing begins: the eye's basis from where the globe is turned to.
local function Look()
	drawingAt = GetTime()
	b1, b2, b3, b4, b5, b6, b7, b8, b9 = Basis(look.lat, look.lon)
	basis = { b1, b2, b3, b4, b5, b6, b7, b8, b9 }
end
local function Corner(p, r)
	if p[4] == frame then return p[5], p[6], p[7] end
	local px, py, pz = p[1], p[2], p[3]
	local z = px * b1 + py * b2 + pz * b3
	local k
	local h = p.h                     -- (a piece's point has it from its making: Land.Point)
	if h and z > SEEN then
		local f = min(1, (z - SEEN) * Land.FADE)
		local s = 1 + h * f * f
		k = EYE / (EYE - z * s) * r * s
	else
		k = EYE / (EYE - z) * r
	end
	local x, y = (px * b4 + py * b5 + pz * b6) * k, (px * b7 + py * b8 + pz * b9) * k
	p[4], p[5], p[6], p[7] = frame, x, y, z
	Land.points = Land.points + 1
	return x, y, z
end

-- Where a point behind the globe's edge is put when its piece is cut off at the edge by the round mask
-- (Land.mask): past the edge, the way it lies from the globe's middle, as far out from the edge as a
-- point as much in front of the edge as this one is behind it is seen in from it. So a piece that lies
-- across the edge is laid flat over it, the edge about where it truly crosses the piece, with no fold;
-- and as it is the point's own place, two pieces that share the point agree about it. Worked out once
-- a drawing (kept in the point: pf the drawing, px py the place; again: not kept, for a look afterward).
function Land.Past(p, r, again)
	if p.pf == frame and not again then return p.px, p.py end
	local px, py, pz = p[1], p[2], p[3]
	local z = px * b1 + py * b2 + pz * b3
	local lx, ly = px * b4 + py * b5 + pz * b6, px * b7 + py * b8 + pz * b9
	local l = sqrt(lx * lx + ly * ly)
	local zz = 2 * SEEN - z           -- (as deep in front of the edge)
	local out = 2 * LIMB
	if zz < 1 then out = out - EYE * sqrt(1 - zz * zz) / (EYE - zz) end
	local x, y = out * r, 0           -- (straight behind the globe it lies no way from the middle: any will do)
	if l > 1e-9 then x, y = lx * out * r / l, ly * out * r / l end
	if not again then p.pf, p.px, p.py = frame, x, y end
	return x, y
end

-- The point of the sphere seen at x, y (points from the middle), or nil off the globe.
-- (On raised land the point seen there is a little nearer the middle of the picture than on the bare
-- ball: found on the ball first, then on a ball as large as the land stands out there, twice.)
local function Under(x, y)
	if not basis then return nil end
	local a, c = x / (EYE * look.r), y / (EYE * look.r)
	local s = a * a + c * c
	local b = basis
	local out, p = 1, nil
	for turn = 1, 3 do
		local disc = EYE * EYE - (s + 1) * (EYE * EYE - out * out)
		if disc < 0 then return p end
		local w = (EYE - sqrt(disc)) / (s + 1)             -- (the nearer of the two crossings)
		local vx, vy, vz = a * w / out, c * w / out, (EYE - w) / out
		p = { vx * b[4] + vy * b[7] + vz * b[1], vx * b[5] + vy * b[8] + vz * b[2], vx * b[6] + vy * b[9] + vz * b[3] }
		local h = Land.raise > 0 and vz > SEEN and Land.Of(p) or 0
		if h <= 0 then
			if turn == 1 then return p end
			h = 0
		end
		local f = min(1, (vz - SEEN) * Land.FADE)
		out = 1 + h * f * f
	end
	return p
end

-- Turn the globe by what the pointer moved (points): the ground under it follows it.
local function Turn(dx, dy)
	look.lon = look.lon - dx / (look.r * FRONT * max(0.25, cos(look.lat)))
	look.lat = max(-1.45, min(1.45, look.lat - dy / (look.r * FRONT)))
end

-- Turn the globe until the point p is seen at x, y (a few steps, each nearer).
local function Hold(p, x, y)
	for _ = 1, 4 do
		basis = { Basis(look.lat, look.lon) }
		local sx, sy, z = Seen(p, look.r)
		if z <= SEEN then return end
		Turn(x - sx, y - sy)
	end
	basis = { Basis(look.lat, look.lon) }
end

-- The pointer, in points from the middle of the globe (which is `lift` above the picture's).
local function Pointer()
	local cx, cy = view:GetCenter()
	if not cx then return 0, 0 end
	local x, y = GetCursorPosition()
	local s = view:GetEffectiveScale()
	return x / s - cx, y / s - cy - lift
end

-- Where you are: your continent, your place on the sphere, and your world x, y.
local function MyPlace()
	local x, y, _, map = UnitPosition('player')
	local c = map and continents[map]
	if not (x and c) or (issecretvalue and (issecretvalue(x) or issecretvalue(y))) then return nil end
	-- (asked for several times a drawing: worked out again only once you have moved)
	local at = MOVES.place
	if not (at and at.x == x and at.y == y and at.map == map) then
		at = { p = WorldOnGlobe(c, x, y), x = x, y = y, map = map }
		MOVES.place = at
	end
	return c, at.p, x, y
end

local function Smooth(a, b, x)
	if b <= a then return x >= b and 1 or 0 end
	local t = max(0, min(1, (x - a) / (b - a)))
	return t * t * (3 - 2 * t)
end

-- How far the globe is lifted above the middle of the picture at radius r: all the way with the
-- whole ring in view, not at all once the ball fills the picture.
local function Lift(r)
	if LIFT == 0 then return 0 end
	return LIFT * (1 - Smooth(RMIN * 1.15, LIFT_GONE, r))
end

---------------------------------------------------------------------------
-- Zones
---------------------------------------------------------------------------
-- A direction on the sphere as a continent's column and row (OnGlobe, the other way round).
local function FromGlobe(c, p)
	local b = c.basis
	local e, n = p[1] * b[4] + p[2] * b[5] + p[3] * b[6], p[1] * b[7] + p[2] * b[8] + p[3] * b[9]
	local h = sqrt(e * e + n * n)
	if h < 1e-9 then return c.cx, c.cy end
	local d = acos(max(-1, min(1, Dot(p, b)))) * RW / TILE / h
	return c.cx + e * d, c.cy - n * d
end

-- How far out the land stands at a point of the sphere (a part of the globe's radius; 0 on the sea and
-- with Raised Land off): the four heights round it, each its share.
do
	local H = ns.HEIGHTS
	local rise = {}                   -- what each step of height stands for (low land more than its share)
	if H then
		for step = 0, H.steps do rise[step] = Land.TOP * (step / H.steps) ^ Land.CURVE end
	end
	local byte = string.byte
	function Land.Of(p)
		if not H or Land.raise <= 0 then return 0 end
		for map, grid in pairs(H.continents) do
			local c = continents[map]
			if c and Dot(p, c.basis) > 0.35 then
				local gx, gy = FromGlobe(c, p)
				local fx, fy = (gx - grid.x0) * H.per - 0.5, (gy - grid.y0) * H.per - 0.5
				local i, j = floor(fx), floor(fy)
				if i >= 0 and j >= 0 and i < grid.w - 1 and j < grid.h - 1 then
					local top, bottom = grid.rows[j + 1], grid.rows[j + 2]
					local a, b2 = byte(top, i + 1, i + 2)
					local c2, d = byte(bottom, i + 1, i + 2)
					if a + b2 + c2 + d > 4 * H.zero then
						local u, v = fx - i, fy - j
						local ra, rb, rc, rd = rise[a - H.zero], rise[b2 - H.zero], rise[c2 - H.zero], rise[d - H.zero]
						return ((ra + (rb - ra) * u) * (1 - v) + (rc + (rd - rc) * u) * v) * Land.raise
					end
					return 0
				end
			end
		end
		return 0
	end
	-- A point's rise worked out and kept in it.
	function Land.Lifted(p)
		local h = Land.Of(p)
		p.h, p.v = h > 0 and h or nil, Land.ver
		return p.h
	end
	-- A point of a picture: as its At says, raised as the land is there (not a picture that keeps level,
	-- as the clouds do), and further by what the picture floats over it.
	-- (One point for each place of a picture, kept by the place while a piece holds it: a piece's halves
	-- and the halves of the piece beside it meet at the same points, not at two that are equal.)
	function Land.Point(pic, fu, fv)
		local points = pic.points
		if not points then
			points = setmetatable({}, Land.HELD)
			pic.points = points
		end
		-- (a piece's sides are halved again and again from 0 and 1: whole numbers of 4096ths, far deeper
		-- than any picture is cut)
		local key = fu * 4096 * 8192 + fv * 4096
		local p = points[key]
		if p then return p end
		p = pic.At(fu, fv)
		local h = (pic.float or 0) * Land.float
		if not pic.level then h = h + Land.Of(p) end
		p.h, p.v = h > 0 and h or nil, Land.ver
		points[key] = p
		return p
	end
end

-- What a row of chunks says at a column: rows are kept as text ('count,value,count,value,...') until
-- first asked about.
local function RunAt(rows, row, column)
	local runs = rows[row]
	if not runs or column < 0 then return nil end
	if type(runs) == 'string' then
		local read = {}
		for count, value in runs:gmatch('(%d+),(%d+)') do
			read[#read + 1] = tonumber(count)
			read[#read + 1] = tonumber(value)
		end
		rows[row] = read
		runs = read
	end
	local upTo = 0
	for i = 1, #runs, 2 do
		upTo = upTo + runs[i]
		if column < upTo then return runs[i + 1] end
	end
	return nil
end

-- The zone at a point of the sphere, its continent, and the smaller place there (the game's area: a
-- town, a camp, a pass) where the chunk is of one. Nil on the open sea and on land of no zone.
local function ZoneAt(p)
	for map, data in pairs(ZONES) do
		local c = continents[map]
		if c and Dot(p, c.basis) > 0 then
			local gx, gy = FromGlobe(c, p)
			local column, row = floor(gx * 16), floor(gy * 16) - data.row0 + 1
			local zone = data.zones[RunAt(data.rows, row, column) or 0]
			if zone then
				local area = data.areas and RunAt(data.areas, row, column)
				return c, zone, area and area > 0 and area or nil
			end
		end
	end
end

-- A zone's outlines on the sphere (read from their text the first time), with its middle and how far
-- it reaches from there (radians).
local function Outline(c, zone)
	if zone.lines then return zone.lines end
	local per = ZONES[c.map].per
	local lines = {}
	local boxes, main = {}, nil       -- each ring's: { left, right, upper, lower }; and the largest of them
	for _, text in ipairs(zone.rings) do
		local ring, x = {}, nil
		local x0, x1, y0, y1
		for number in text:gmatch('%d+') do
			local n = tonumber(number) / per
			if x then
				ring[#ring + 1] = { OnGlobe(c, x, n) }
				x0, x1, y0, y1 = min(x0 or x, x), max(x1 or x, x), min(y0 or n, n), max(y1 or n, n)
				x = nil
			else
				x = n
			end
		end
		lines[#lines + 1] = ring
		local box = { x0 or c.cx, x1 or c.cx, y0 or c.cy, y1 or c.cy }
		boxes[#boxes + 1] = box
		if not main or (box[2] - box[1]) * (box[4] - box[3]) > (main[2] - main[1]) * (main[4] - main[3]) then main = box end
	end
	-- (its middle, and how far it reaches, are those of its largest part and what lies about that: a strip of coast
	-- beyond another zone does not count, or the zone would not be in the middle of its own picture)
	local NEAR = 0.5                  -- terrain tiles
	local x0, x1, y0, y1 = main[1], main[2], main[3], main[4]
	for i, box in ipairs(boxes) do
		if box[1] < main[2] + NEAR and box[2] > main[1] - NEAR and box[3] < main[4] + NEAR and box[4] > main[3] - NEAR then
			boxes[i].near = true
			x0, x1, y0, y1 = min(x0, box[1]), max(x1, box[2]), min(y0, box[3]), max(y1, box[4])
		end
	end
	zone.mid = { OnGlobe(c, (x0 + x1) / 2, (y0 + y1) / 2) }
	local reach = 0
	for i, ring in ipairs(lines) do
		for _, p in ipairs(boxes[i].near and ring or {}) do reach = max(reach, acos(max(-1, min(1, Dot(zone.mid, p))))) end
	end
	zone.reach, zone.lines = reach, lines
	return lines
end

-- A zone's name: the game's own for its area, else the one written with the outlines (English).
local function ZoneName(zone)
	if not zone.shown then
		local ok, name = pcall(C_Map.GetAreaInfo, zone.id)
		zone.shown = ok and type(name) == 'string' and name ~= '' and name or zone.name
	end
	return zone.shown
end

-- The globe's radius (points) at which something reaching this far (radians) from the middle of the
-- picture fits in it.
local function FitRadius(reach)
	local t = max(0.004, min(1.2, reach))
	return max(RMIN, min(RMAX, FIT * min(viewW, viewH) / 2 * (EYE - cos(t)) / (EYE * sin(t))))
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------
local half = VIEW / 2                 -- (a piece's corners are moved from those of a square this far from the globe's middle)
-- the picture's edges, in points from the globe's middle (which is `lift` above the picture's)
local xMost, yLow, yHigh = VIEW / 2, -VIEW / 2, VIEW / 2
local function Out(x1, x2, x3, x4, y1, y2, y3, y4)
	return max(x1, x2, x3, x4) < -xMost or min(x1, x2, x3, x4) > xMost
		or max(y1, y2, y3, y4) < yLow or min(y1, y2, y3, y4) > yHigh
end

-- A texture for a piece of this picture: a spare one that holds it already (true), else any spare one,
-- else a new one. (A piece out of sight gives its texture back at once: kept, a turning globe made
-- thousands of them, and the game pays for every one.)
local function Acquire(pic)
	local key = pic.wrap and pic.fdid .. '|' .. pic.wrap or pic.fdid
	local list = pool[key]
	local same = list and #list > 0
	if not same then
		key = next(spareOf)
		list = key and pool[key]
	end
	local t
	if list then
		t = list[#list]
		list[#list] = nil
		spare = spare - 1
		if #list == 0 then spareOf[key] = nil end
	end
	if not t then
		t = canvas:CreateTexture(nil, 'ARTWORK')
		if t.SetSnapToPixelGrid then
			t:SetSnapToPixelGrid(false)
			t:SetTexelSnappingBias(0)
		end
		-- (it rests on the whole picture, once: after that only its corners are moved, which is much
		-- cheaper for the game than placing it again)
		t:SetPoint('TOPLEFT', canvas, 'TOPLEFT', 0, 0)
		t:SetSize(VIEW, VIEW)
		last.made = last.made + 1
	end
	local sub = SUBLEVEL[pic.layer]
	if t.globeSub ~= sub then
		t.globeSub = sub
		t:SetDrawLayer('ARTWORK', sub)
	end
	t:SetAlpha(1)                     -- (how much of a piece shows is in its colour alone: Land.Colour)
	return t, same
end

local function Give(p)
	local t, pic = p.tex, p.pic
	t:Hide()
	local key = pic.wrap and pic.fdid .. '|' .. pic.wrap or pic.fdid
	local list = pool[key]
	if not list then
		list = {}
		pool[key] = list
	end
	list[#list + 1] = t
	spareOf[key], spare = true, spare + 1
	p.tex, p.shown, p.colourKey, p.tinted = nil, false, nil, nil
	owned[p] = nil
end

-- A soft piece's colour: how much of it shows at each corner (its picture's own Fade there, and e: how
-- it thins out toward the globe's edge), as the fade across it or down it that is nearest to that. Set
-- only when it changes enough to see.
function Land.Thin(p, t, alpha, e1, e2, e3, e4)
	local cf = p.cf
	if not cf then
		local Fade = p.pic.Fade
		cf = Fade and { Fade(p.fu0, p.fv0), Fade(p.fu0, p.fv1), Fade(p.fu1, p.fv0), Fade(p.fu1, p.fv1) } or Land.WHOLE
		p.cf = cf
	end
	local a1, a2, a3, a4 = cf[1] * e1, cf[2] * e2, cf[3] * e3, cf[4] * e4      -- (upper left, lower left, upper right, lower right)
	local across = abs(a1 + a2 - a3 - a4) >= abs(a1 + a3 - a2 - a4)
	local from, to
	if across then
		from, to = (a1 + a2) / 2, (a3 + a4) / 2
	else
		from, to = (a2 + a4) / 2, (a1 + a3) / 2      -- (a fade down a picture begins at its bottom)
	end
	from, to = floor(from * alpha * 128 + 0.5), floor(to * alpha * 128 + 0.5)
	local key = (across and 1e6 or 2e6) + from * 1000 + to
	local tint = p.pic.tint
	if key ~= p.colourKey or tint ~= p.tinted then
		p.colourKey, p.tinted = key, tint
		local r, g, b = 1, 1, 1
		if tint then r, g, b = tint[1], tint[2], tint[3] end
		local way = across and 'HORIZONTAL' or 'VERTICAL'
		t:SetGradient(way, Colour(1, r, g, b, from / 128), Colour(2, r, g, b, to / 128))
		local f = p.fade or {}
		f[1], f[2], f[3] = way, from / 128, to / 128
		p.fade = f
	end
end

-- A piece's colour: how light it is and how much of it shows (and toward a continent map's edges its own
-- fade, as a gradient across the piece, the way it changes most; worked out once a piece). All of how much
-- shows is here, in the colour's alpha: the texture's own alpha (SetAlpha) is left at 1, as a client may
-- keep one alpha for a picture, and the call made last would then undo the other (Chart.lua's tide).
function Land.Colour(p, t, key, tint, lit, alpha)
	p.colourKey, p.tinted, p.lit = key, tint, lit
	local lr, lg, lb = lit, lit, lit
	if tint then lr, lg, lb = lit * tint[1], lit * tint[2], lit * tint[3] end
	local Fade = p.pic.Fade
	if Fade and not p.fade then
		local fl, fr = Fade(p.fu0, (p.fv0 + p.fv1) / 2), Fade(p.fu1, (p.fv0 + p.fv1) / 2)
		local ft, fb = Fade((p.fu0 + p.fu1) / 2, p.fv0), Fade((p.fu0 + p.fu1) / 2, p.fv1)
		if abs(fl - fr) >= abs(ft - fb) and abs(fl - fr) > 0.01 then
			p.fade = { 'HORIZONTAL', fl, fr }
		elseif abs(ft - fb) > 0.01 then
			p.fade = { 'VERTICAL', fb, ft }        -- (a vertical gradient's first colour is its bottom)
		else
			p.fade = { false, (fl + fr + ft + fb) / 4 }
		end
	end
	local f = p.fade
	if f and f[1] then
		t:SetGradient(f[1], Colour(1, lr, lg, lb, alpha * f[2]), Colour(2, lr, lg, lb, alpha * f[3]))
	else
		t:SetVertexColor(lr, lg, lb, alpha * (f and f[2] or 1))
	end
end
-- A piece that holds a texture shown this much from now on, with no drawing: coloured as a drawing that
-- asked for as much would colour it (so the next drawing finds it done). Not a soft picture's piece.
function Land.Shade(p, alpha)
	local t = p.tex
	if not t then return end
	local lit = p.lit or 1
	alpha = floor(alpha * 64 + 0.5) / 64
	local key = lit * 100 + alpha
	if key ~= p.colourKey then Land.Colour(p, t, key, p.pic.tint, lit, alpha) end
end

local function Show(p, x1, y1, x2, y2, x3, y3, x4, y4, lit, alpha, e1, e2, e3, e4)
	local t = p.tex
	if not t then
		local pic = p.pic
		local same
		t, same = Acquire(pic)
		p.tex = t
		owned[p] = true
		local c = pic.coords
		if not same then
			if pic.wrap then t:SetTexture(pic.fdid, pic.wrap, pic.wrap) else t:SetTexture(pic.fdid) end
		end
		local du, dv = c[2] - c[1], c[4] - c[3]
		t:SetTexCoord(c[1] + du * p.fu0, c[1] + du * p.fu1, c[3] + dv * p.fv0, c[3] + dv * p.fv1)
		if pic.Moved then pic.Moved(p, t) end      -- (a picture that turns or slides in its place: Effects.lua)
	end
	-- (a piece across the globe's edge is cut off there by the sea disc's round mask: Visit)
	local masked = p.past == frame
	if (t.globeMasked or false) ~= masked then
		t.globeMasked = masked
		if masked then t:AddMaskTexture(Land.round) else t:RemoveMaskTexture(Land.round) end
	end
	-- each corner moved from where it rests (the picture's corners) to where it is seen
	t:SetVertexOffset(1, x1 + half, y1 - half)
	t:SetVertexOffset(2, x2 + half, y2 + half)
	t:SetVertexOffset(3, x3 - half, y3 - half)
	t:SetVertexOffset(4, x4 - half, y4 + half)
	-- how much shows: the level's fade, and toward a continent map's edges its own (Land.Colour). Set only
	-- when it changes enough to see.
	lit, alpha = floor(lit * 48 + 0.5) / 48, floor(alpha * 64 + 0.5) / 64
	local key = lit * 100 + alpha
	local tint = p.pic.tint
	if e1 then
		Land.Thin(p, t, alpha, e1, e2, e3, e4)
	elseif key ~= p.colourKey or tint ~= p.tinted then
		Land.Colour(p, t, key, tint, lit, alpha)
	end
	if not p.shown then
		t:Show()
		p.shown = true
	end
	p.seen = drawingAt
	p.frame = frame
	drawnNow[#drawnNow + 1] = p
end

-- One piece: dropped when it is wholly behind or out of the window, split while it is too large to
-- lie flat or crosses the globe's edge, else drawn.
-- A corner behind the globe's edge, slid along the sphere onto the edge (where it is seen last).
local EDGE_OUT = sqrt(1 - SEEN * SEEN)
local function OnEdge(p, r)
	local px, py, pz = p[1], p[2], p[3]
	local z = px * b1 + py * b2 + pz * b3
	local tx, ty, tz = px - z * b1, py - z * b2, pz - z * b3
	local tl = sqrt(tx * tx + ty * ty + tz * tz)
	if tl < 1e-9 then return Seen(p, r) end
	-- (the point of the edge that way: as deep as the edge is, SEEN)
	local s = EDGE_OUT / tl
	local qx, qy, qz = SEEN * b1 + tx * s, SEEN * b2 + ty * s, SEEN * b3 + tz * s
	local k = EYE / (EYE - SEEN) * r
	return (qx * b4 + qy * b5 + qz * b6) * k, (qx * b7 + qy * b8 + qz * b9) * k
end

-- How far from where its middle is seen a piece's corner can be seen at most, for each radius of the
-- globe its corners lie from its middle (straight): nearer the eye things are seen larger, hence more.
local REACH = FRONT + EYE / ((EYE - 1) * (EYE - 1))
-- Can any of a piece be in the picture? No when it is wholly behind the globe, or wholly in front and
-- its middle is seen further out of the picture than its corners reach in (far cheaper than its corners).
local function InView(p, r, slack)
	local m = p.mid
	local zm = m[1] * b1 + m[2] * b2 + m[3] * b3
	if zm < p.hideBelow then return false end
	local chord = p.chord * (slack or 1)
	if zm - chord > SEEN then
		local mx, my = Corner(m, r)
		local far = chord * r * REACH
		if mx - far > xMost or mx + far < -xMost or my - far > yHigh or my + far < yLow then return false end
	end
	return true
end

-- One piece: dropped when it is wholly behind or out of the window, split while it is too large to lie
-- flat, else drawn.
--   Too large to lie flat: its middle stands further from the flat between its corners (p.bow, by the
-- sphere's curve and the land's rise) than Land.FLAT times its picture's curve, in points, seen as
-- slantwise as anything in the window can be (Land.slant). That is the piece's own and the zoom's, not
-- where the globe is turned to: so as the globe turns, a picture is cut into the same pieces at every
-- drawing, and nothing of it shifts. (Cut by how each piece was seen at that drawing, which was the way
-- before, a piece was split or joined to its neighbours as it went round, and the map on it jumped a
-- point or two each time: by the globe's edge, where most was let pass, the coasts and their shadows
-- were seen to warp and jitter as it turned.)
--   One across the globe's edge is cut off at the edge by the sea disc's round mask (Land.mask), its
-- corners behind the edge put past it (Land.Past): so it need not be small there, only flat enough, and
-- the edge is as round as the sea's however few pieces lie along it. (Before, each picture had some
-- hundred small pieces all round the edge, half of all there were on a whole globe.)
--   On a client without masks for it (and for the checks: ns.GlobeEdge) it is drawn as it was before: split
-- while large, then with its corners behind the edge slid onto it, so it neither folds over nor leaves a gap.
Land.FLAT, Land.slant = 2, 1
Land.SLIVER = 2                       -- a piece across the edge this small (points, squared) is too small to be seen turned inside out
-- How near the globe's middle the straight line from a to b comes (points, squared).
function Land.Near(ax, ay, bx, by)
	local dx, dy = bx - ax, by - ay
	local t = max(0, min(1, -(ax * dx + ay * dy) / max(1e-9, dx * dx + dy * dy)))
	local x, y = ax + t * dx, ay + t * dy
	return x * x + y * y
end
function Land.Edge(p, r, alpha, shade, x1, y1, z1, x2, y2, z2, x3, y3, z3, x4, y4, z4, zm)
	if z1 <= SEEN then x1, y1 = Land.Past(p.ul, r) end
	if z2 <= SEEN then x2, y2 = Land.Past(p.ll, r) end
	if z3 <= SEEN then x3, y3 = Land.Past(p.ur, r) end
	if z4 <= SEEN then x4, y4 = Land.Past(p.lr, r) end
	if Out(x1, x2, x3, x4, y1, y2, y3, y4) then return end
	local deep, cut = p.deep, p.cut
	local size = max(max(x1, x2, x3, x4) - min(x1, x2, x3, x4), max(y1, y2, y3, y4) - min(y1, y2, y3, y4))
	if not deep and (cut == 1 or p.bow * r * Land.slant > (p.loose and p.curve * Land.coarse or p.curve) * Land.FLAT
		or ((cut == 2 or p.pic.uneven) and size > FADE_PIECE)) then
		return true
	end
	if zm <= SEEN and z1 <= SEEN and z2 <= SEEN and z3 <= SEEN and z4 <= SEEN then
		-- (its corners and middle all behind the edge, and so past it: any of it is within the round of the
		-- edge only where a side of it cuts straight across the round. Drawn then like any other, not
		-- split: so it is the same piece that comes over the edge as the globe turns)
		local limb = LIMB * r
		if min(Land.Near(x1, y1, x2, y2), Land.Near(x2, y2, x4, y4), Land.Near(x4, y4, x3, y3), Land.Near(x3, y3, x1, y1)) >= limb * limb then return end
	end
	-- (turned inside out: split, or left out. One seen edge-on, right at the edge, is a sliver of no size
	-- that may be turned either way by a hair: it is left out, not cut down to nothing after it)
	local one, two = (x2 - x1) * (y3 - y1) - (y2 - y1) * (x3 - x1), (x4 - x3) * (y3 - y2) - (y4 - y3) * (x3 - x2)
	if one < 0 or two < 0 then
		return (one < -Land.SLIVER or two < -Land.SLIVER or one + two > Land.SLIVER) and not deep or nil
	end
	-- (lit as the part of it in front of the edge is, about its middle)
	local lit = shade and (0.62 + 0.38 * sqrt(max(0, (max(z1, z2, z3, z4, zm) - SEEN) / (2 * (1 - SEEN))))) or 1
	p.past = frame
	Show(p, x1, y1, x2, y2, x3, y3, x4, y4, lit, alpha)
end

local function Visit(p, r, alpha, shade)
	local cut = p.cut
	if cut == 0 then return end
	local m = p.mid
	local zm = m[1] * b1 + m[2] * b2 + m[3] * b3
	if zm < p.hideBelow then return end
	-- (wholly in front, and its middle further out of the picture than its corners reach in: not in it)
	local mx, my
	local chord = p.chord
	if zm - chord > SEEN then
		mx, my = Corner(m, r)
		local far = chord * r * REACH
		if mx - far > xMost or mx + far < -xMost or my - far > yHigh or my + far < yLow then return end
	end
	local x1, y1, z1 = Corner(p.ul, r)
	local x2, y2, z2 = Corner(p.ll, r)
	local x3, y3, z3 = Corner(p.ur, r)
	local x4, y4, z4 = Corner(p.lr, r)
	local front = z1 > SEEN and z2 > SEEN and z3 > SEEN and z4 > SEEN and zm > SEEN
	if not front and Land.mask then
		-- (across the edge, or behind it: cut off at the edge by the mask; true: to be split)
		if Land.Edge(p, r, alpha, shade, x1, y1, z1, x2, y2, z2, x3, y3, z3, x4, y4, z4, zm) then
			local kids = p.kids or Halves(p)
			Visit(kids[1], r, alpha, shade); Visit(kids[2], r, alpha, shade); Visit(kids[3], r, alpha, shade); Visit(kids[4], r, alpha, shade)
		end
		return
	end
	if Out(x1, x2, x3, x4, y1, y2, y3, y4) and (front or zm < SEEN) then return end
	local deep = p.deep
	if not front then
		-- (across the edge, with no mask: split while large, then drawn with its corners on the edge;
		-- dropped if its middle is behind and it can be split no more)
		local size = max(max(x1, x2, x3, x4) - min(x1, x2, x3, x4), max(y1, y2, y3, y4) - min(y1, y2, y3, y4))
		if not deep and (zm <= SEEN or size > EDGE_PIECE * 8) then
			local kids = p.kids or Halves(p)
			Visit(kids[1], r, alpha, shade); Visit(kids[2], r, alpha, shade); Visit(kids[3], r, alpha, shade); Visit(kids[4], r, alpha, shade)
			return
		end
		if zm <= SEEN then return end
		if z1 <= SEEN then x1, y1 = OnEdge(p.ul, r) end
		if z2 <= SEEN then x2, y2 = OnEdge(p.ll, r) end
		if z3 <= SEEN then x3, y3 = OnEdge(p.ur, r) end
		if z4 <= SEEN then x4, y4 = OnEdge(p.lr, r) end
		if Out(x1, x2, x3, x4, y1, y2, y3, y4) then return end
		-- (slid corners can turn a sliver inside out: split it, or leave it out)
		if (x2 - x1) * (y3 - y1) - (y2 - y1) * (x3 - x1) < 0 or (x4 - x3) * (y2 - y3) - (y4 - y3) * (x2 - x3) > 0 then
			if not deep then
				local kids = p.kids or Halves(p)
				Visit(kids[1], r, alpha, shade); Visit(kids[2], r, alpha, shade); Visit(kids[3], r, alpha, shade); Visit(kids[4], r, alpha, shade)
			end
			return
		end
	elseif not deep then
		if cut == 1 or p.bow * r * Land.slant > (p.loose and p.curve * Land.coarse or p.curve) * Land.FLAT
			or ((cut == 2 or p.pic.uneven) and max(max(x1, x2, x3, x4) - min(x1, x2, x3, x4),
				max(y1, y2, y3, y4) - min(y1, y2, y3, y4)) > FADE_PIECE) then
			local kids = p.kids or Halves(p)
			Visit(kids[1], r, alpha, shade); Visit(kids[2], r, alpha, shade); Visit(kids[3], r, alpha, shade); Visit(kids[4], r, alpha, shade)
			return
		end
	end
	-- (raised land well round the globe can have a slope that faces away from the eye: its piece would be
	-- seen from behind, turned inside out. Cut finer, so that only the part that does is left out, as the
	-- far side of a mountain is hidden by the near.)
	if front and Land.raise > 0
		and ((x2 - x1) * (y3 - y1) - (y2 - y1) * (x3 - x1) < 0 or (x4 - x3) * (y2 - y3) - (y4 - y3) * (x2 - x3) > 0) then
		if not deep then
			local kids = p.kids or Halves(p)
			Visit(kids[1], r, alpha, shade); Visit(kids[2], r, alpha, shade); Visit(kids[3], r, alpha, shade); Visit(kids[4], r, alpha, shade)
		end
		return
	end
	-- even light, darkening a little toward the globe's edge
	local lit = shade and (0.62 + 0.38 * sqrt(max(0, (zm - SEEN) / (1 - SEEN)))) or 1
	Show(p, x1, y1, x2, y2, x3, y3, x4, y4, lit, alpha)
end

-- A soft picture's piece (a cloud, its shadow): cut to the depth the whole picture is cut to at this
-- drawing, whatever is seen of it, so its pieces are an even grid whose neighbours share every corner. A
-- piece across the globe's edge is drawn as it is, its corners behind the edge slid onto it, and is not
-- cut finer there: the picture has thinned out to nothing by the edge (Land.RIM), so what the corners
-- cannot follow is not seen. (Cut by what is seen, as the map's pieces are, a cloud had small pieces beside
-- large ones, each a little off the other's line, and a crowd of small ones all round the globe's edge.)
function Land.Soft(p, r, alpha, depth)
	local m = p.mid
	local zm = m[1] * b1 + m[2] * b2 + m[3] * b3
	if zm < p.hideBelow then return end
	local chord = p.chord
	if zm - chord > SEEN then
		local mx, my = Corner(m, r)
		local far = chord * r * REACH
		if mx - far > xMost or mx + far < -xMost or my - far > yHigh or my + far < yLow then return end
	end
	if p.depth < depth then
		local kids = p.kids or Halves(p)
		Land.Soft(kids[1], r, alpha, depth); Land.Soft(kids[2], r, alpha, depth)
		Land.Soft(kids[3], r, alpha, depth); Land.Soft(kids[4], r, alpha, depth)
		return
	end
	local x1, y1, z1 = Corner(p.ul, r)
	local x2, y2, z2 = Corner(p.ll, r)
	local x3, y3, z3 = Corner(p.ur, r)
	local x4, y4, z4 = Corner(p.lr, r)
	local from, to = Land.RIM[1], Land.RIM[2]
	local e1, e2, e3, e4 = Smooth(from, to, z1), Smooth(from, to, z2), Smooth(from, to, z3), Smooth(from, to, z4)
	if e1 + e2 + e3 + e4 <= 0 then return end
	if z1 <= SEEN then x1, y1 = OnEdge(p.ul, r) end
	if z2 <= SEEN then x2, y2 = OnEdge(p.ll, r) end
	if z3 <= SEEN then x3, y3 = OnEdge(p.ur, r) end
	if z4 <= SEEN then x4, y4 = OnEdge(p.lr, r) end
	if Out(x1, x2, x3, x4, y1, y2, y3, y4) then return end
	-- (turned inside out by its slid corners: left out)
	if (x2 - x1) * (y3 - y1) - (y2 - y1) * (x3 - x1) < 0 or (x4 - x3) * (y2 - y3) - (y4 - y3) * (x2 - x3) > 0 then return end
	Show(p, x1, y1, x2, y2, x3, y3, x4, y4, 1, alpha, e1, e2, e3, e4)
end
-- How deep a soft picture is cut at this radius: as its Depth says, else until its pieces bow little
-- enough (Land.BOW).
function Land.Even(root, r)
	local pic = root.pic
	local most = pic.deepest or DEEPEST[pic.layer]
	if pic.Depth then return max(0, min(most, pic.Depth(r))) end
	local d, reach = 0, root.reach
	while d < most and r * (1 - cos(reach)) > Land.BOW do
		d, reach = d + 1, reach / 2
	end
	return d
end

-- The names: the continents, and the zones in each, from the game's map list.
local function MakeLabels()
	labels = {}
	PrepareArt()
	local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone
	for _, c in pairs(continents) do
		local uiMap = c.uiMap
		local okI, info = pcall(C_Map.GetMapInfo, uiMap or 0)
		if uiMap and okI and type(info) == 'table' and type(info.name) == 'string' then
			labels[#labels + 1] = { kind = 'continent', text = info.name, at = { OnGlobe(c, c.cx, c.cy) } }
			local ok, zones = pcall(C_Map.GetMapChildrenInfo, uiMap, zoneType)
			for _, z in ipairs(ok and type(zones) == 'table' and zones or {}) do
				local okW, map, w = pcall(C_Map.GetWorldPosFromMapPos, z.mapID, CreateVector2D(0.5, 0.5))
				if okW and map == c.map and w and type(z.name) == 'string' then
					local wx, wy = w:GetXY()
					labels[#labels + 1] = { kind = 'zone', text = z.name, at = WorldOnGlobe(c, wx, wy) }
				end
			end
		end
	end
	if pictures.world then
		for _, sea in ipairs(SEAS_NAMED) do
			local lat, lon = sea[2], sea[3]
			labels[#labels + 1] = { kind = 'sea', text = sea[1], at = { cos(lat) * cos(lon), cos(lat) * sin(lon), sin(lat) } }
		end
	end
	for _, label in ipairs(labels) do
		local style = NAMES[label.kind]
		local fs = canvas:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
		ns.GlobeText(fs, style.font, style.size)
		fs:SetTextColor(style.colour[1], style.colour[2], style.colour[3])
		fs:SetText(label.text)
		fs:Hide()
		label.fs = fs
	end
end

-- Curved Names: a continent's or a sea's name written letter by letter along the line of latitude through
-- its place, each letter turned to follow it, as the names on a painted globe are. The letters are spaced
-- by their own widths, as seen there; a letter past the globe's edge is not drawn.
local Curved = {}
Curved.PLAQUE = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\plaque'
Curved.SPACING = { continent = 0.28, sea = 0.55 }      -- the gap between two letters, in the font's size
function Curved.Letters(label, style)
	if label.letters then return label.letters end
	local letters, n = {}, 0
	for ch in label.text:gmatch('[%z\1-\127\194-\244][\128-\191]*') do
		n = n + 1
		local fs = canvas:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
		ns.GlobeText(fs, style.font, style.size)
		fs:SetTextColor(style.colour[1], style.colour[2], style.colour[3])
		fs:SetText(ch)
		fs:Hide()
		letters[n] = { fs = fs, ch = ch }
	end
	label.letters = letters
	return letters
end
function Curved.Hide(label)
	if label.lettersShown then
		for _, l in ipairs(label.letters) do l.fs:Hide() end
		label.lettersShown = false
	end
end
function Curved.Paint(label, style, a, r)
	local letters = Curved.Letters(label, style)
	if #letters == 0 then return end
	local at = label.at
	-- (moved north or south out of the way of what lies there: Names.lua)
	local lat0, lon0 = asin(max(-1, min(1, at[3]))) + (label.north or 0), atan2(at[2], at[1])
	local _, _, z0 = Seen(at, r)
	local k = r * EYE / (EYE - z0) * max(0.2, cos(lat0))          -- (points a radian of longitude is seen there)
	local size = select(2, letters[1].fs:GetFont()) or style.size
	local gap = size * (Curved.SPACING[label.kind] or 0.3)
	local total = 0
	for _, l in ipairs(letters) do
		l.w = l.w or ((l.fs.GetStringWidth and l.fs:GetStringWidth()) or size * 0.6)
		if l.w <= 0 then l.w = size * 0.6 end
		total = total + l.w
	end
	total = total + gap * (#letters - 1)
	-- (near the globe's edge the letters crowd and slip under the ring. A sea's name fades out whole as its further
	-- end comes there: part of a name is not a name. A continent, which must be named where any of it is seen,
	-- loses its letters one by one)
	for i = 1, style.low and #letters or 0, max(1, #letters - 1) do
		local lon = lon0 + (i == 1 and letters[1].w - total or total - letters[i].w) / 2 / k
		local _, _, z = Seen({ cos(lat0) * cos(lon), cos(lat0) * sin(lon), sin(lat0) }, r)
		a = min(a, Smooth(SEEN + 0.08, SEEN + 0.16, z))
	end
	if a <= 0.02 then return Curved.Hide(label) end
	local along, any = -total / 2, false
	for _, l in ipairs(letters) do
		local mid = along + l.w / 2
		along = along + l.w + gap
		local lon = lon0 + mid / k
		local p = { cos(lat0) * cos(lon), cos(lat0) * sin(lon), sin(lat0) }
		local float = not style.low and Land.NAMES or nil
		local x, y, z = Seen(p, r, float)
		local shows = style.low and a or a * Smooth(SEEN + 0.10, SEEN + 0.34, z)
		if l.ch ~= ' ' and shows > 0.02 and abs(x) < xMost and y > yLow and y < yHigh then
			local q = { cos(lat0) * cos(lon + 0.002), cos(lat0) * sin(lon + 0.002), sin(lat0) }
			local qx, qy = Seen(q, r, float)
			l.fs:ClearAllPoints()
			l.fs:SetPoint('CENTER', canvas, 'CENTER', x, y)
			if l.fs.SetRotation then l.fs:SetRotation(atan2(qy - y, qx - x)) end
			l.fs:SetAlpha(min(1, shows))
			l.fs:Show()
			l.x, l.y = x, y
			any = true
		else
			l.x = nil
			l.fs:Hide()
		end
	end
	label.lettersShown = any
end

-- The plate behind a name: Lie(x, y, how wide, how high, how much of it is seen).
function ns.NameBack()
	local back = canvas:CreateTexture(nil, 'OVERLAY', nil, -6)
	back:SetTexture(Curved.PLAQUE)
	back:SetVertexColor(0.16, 0.11, 0.06)
	function back:Lie(x, y, w, h, a)
		self:SetSize(max(1, w), max(1, h))
		self:ClearAllPoints()
		self:SetPoint('CENTER', canvas, 'CENTER', x, y)
		self:SetAlpha(a * 0.55)
		self:Show()
	end
	return back
end

local function PaintLabels(r)
	if not labels then MakeLabels() end
	local on = ns.Get('globeNames')
	local curved = ns.Get('globeCurved')
	local backed = ns.Get('globeNameEdge') == 'plate'
	for _, label in ipairs(labels) do
		local style = NAMES[label.kind]
		local a = on and Smooth(style.from, style.full, r) * (1 - Smooth(style.fade, style.gone, r)) or 0
		local x, y, z = Seen(label.at, r, not style.low and Land.NAMES or nil)
		local bent = curved and label.kind ~= 'zone' and label.fs.SetRotation ~= nil
		if bent and a > 0.02 then
			label.fs:Hide()
			-- (away: it lies on another name, and gives way to it: Names.lua)
			if label.away then Curved.Hide(label) else Curved.Paint(label, style, a, r) end
			label.shown = label.lettersShown and true or false
			label.x, label.y, label.alpha = x, y, a
			if label.back then label.back:Hide() end
		else
			Curved.Hide(label)
			a = a * Smooth(SEEN + 0.03, SEEN + 0.2, z)
			if a > 0.02 and abs(x) < xMost and y > yLow and y < yHigh then
				label.fs:ClearAllPoints()
				label.fs:SetPoint('CENTER', canvas, 'CENTER', x, y)
				label.fs:SetAlpha(min(1, a))
				label.fs:Show()
				label.shown, label.x, label.y, label.alpha = true, x, y, a
				-- (Name Style, Dark Plate: a plate of paper behind a name that is not ink on the paper)
				if backed then
					label.back = label.back or ns.NameBack()
					local w = (label.fs.GetStringWidth and label.fs:GetStringWidth() or 60) + 12
					local h = (select(2, label.fs:GetFont()) or style.size) + 6
					label.back:Lie(x, y, w, h, min(1, a))
				elseif label.back then
					label.back:Hide()
				end
			else
				label.fs:Hide()
				label.shown = false
				if label.back then label.back:Hide() end
			end
		end
	end
end

-- Your place: an arrow turned the way you face (a dot where the game does not say which way).
local function PaintMe()
	arrow:Hide()
	dot:Hide()
	if not basis or (ns.FlatOn and ns.FlatOn()) then return end
	local c, me, wx, wy = MyPlace()
	if not me then return end
	local x, y, z = Seen(me, look.r, Land.MARKS)
	if z <= SEEN or abs(x) > xMost or y < yLow or y > yHigh then return end
	local facing = GetPlayerFacing and GetPlayerFacing()
	if type(facing) == 'number' and not (issecretvalue and issecretvalue(facing)) then
		-- (facing: 0 is north, turning toward the west; north is world x, west is world y)
		local ax, ay = Seen(WorldOnGlobe(c, wx + 20 * cos(facing), wy + 20 * sin(facing)), look.r, Land.MARKS)
		arrow:ClearAllPoints()
		arrow:SetPoint('CENTER', canvas, 'CENTER', x, y)
		arrow:SetRotation(atan2(ay - y, ax - x) - math.pi / 2)
		arrow:Show()
	else
		dot:ClearAllPoints()
		dot:SetPoint('CENTER', canvas, 'CENTER', x, y)
		dot:Show()
	end
end

-- One stretch of an outline, from x1, y1 to x2, y2: a picture of the line, its corners moved to the
-- stretch's two ends (a little past them, so the stretches join), LINE_WIDTH across.
local function Line(x1, y1, x2, y2)
	local dx, dy = x2 - x1, y2 - y1
	local length = sqrt(dx * dx + dy * dy)
	if length < 0.01 then return end
	linesUsed = linesUsed + 1
	local t = lineTex[linesUsed]
	if not t then
		t = canvas:CreateTexture(nil, 'ARTWORK')
		if t.SetSnapToPixelGrid then
			t:SetSnapToPixelGrid(false)
			t:SetTexelSnappingBias(0)
		end
		t:SetPoint('TOPLEFT', canvas, 'TOPLEFT', 0, 0)
		t:SetSize(VIEW, VIEW)
		t:SetTexture(LINE)
		t:SetDrawLayer('ARTWORK', 7)               -- (over every map piece, under the names and the arrow)
		lineTex[linesUsed] = t
	end
	dx, dy = dx / length, dy / length
	x1, y1, x2, y2 = x1 - dx, y1 - dy, x2 + dx, y2 + dy
	local nx, ny = -dy * LINE_WIDTH / 2, dx * LINE_WIDTH / 2
	t:SetVertexOffset(1, x1 + nx + half, y1 + ny - half)
	t:SetVertexOffset(2, x1 - nx + half, y1 - ny + half)
	t:SetVertexOffset(3, x2 + nx - half, y2 + ny - half)
	t:SetVertexOffset(4, x2 - nx - half, y2 - ny + half)
	t.x1, t.y1, t.x2, t.y2 = x1, y1, x2, y2
	t:Show()
end

-- The zone under the pointer: its outline, drawn point to point where it faces you and is in the
-- picture (points too near the last one on the screen passed over), and its name at the top.
local function PaintZone(r)
	local before = linesUsed
	linesUsed = 0
	if hover then
		for _, ring in ipairs(Outline(hover.c, hover.zone)) do
			local n = #ring
			local px, py
			for i = 1, n + 1 do
				local x, y, z = Seen(ring[(i - 1) % n + 1], r)
				if z <= SEEN + 0.01 then
					px = nil                            -- (behind the globe's edge: the line breaks off)
				elseif not px then
					px, py = x, y
				elseif i > n or abs(x - px) + abs(y - py) >= LINE_STEP then
					if not ((px < -xMost and x < -xMost) or (px > xMost and x > xMost)
						or (py < yLow and y < yLow) or (py > yHigh and y > yHigh)) then
						Line(px, py, x, y)
					end
					px, py = x, y
				end
			end
		end
		-- (Places.lua adds the zone's levels to its name, and names the smaller place under it)
		zoneText:SetText(ns.ZoneWords and ns.ZoneWords(hover, ZoneName(hover.zone)) or ZoneName(hover.zone))
		zoneText:Show()
	else
		zoneText:Hide()
	end
	for i = linesUsed + 1, before do lineTex[i]:Hide() end
end

-- (The drawing's time part by part: the map and the ground; what is laid over them, the fog, the wash, the
-- paper's age, the clouds and the night; the names and the zone pointed at; the marks and the rest.)
local function Stats()
	if not ns.Kept().numbers or (ns.PhotoOn and ns.PhotoOn()) then statsText:Hide(); return end
	local marks = ns.Marks and ns.Marks.Shown and #ns.Marks.Shown() or 0
	statsText:SetText(('%d pieces (%d map, %d ground, %d over), %d marks, %.1f ms (map %.1f, over %.1f, names %.1f, marks %.1f), %d fps, zoom %.1fx%s%s')
		:format(last.drawn, last.map, last.drawn - last.map - (last.over or 0), last.over or 0, marks,
			last.ms, last.mapMs or 0, last.overMs or 0, last.names, last.marksMs or 0,
			floor((GetFramerate() or 0) + 0.5), look.r / RMIN,
			(last.ground > 0 and last.ground < 1) and (', ground %d%%'):format(floor(last.ground * 100 + 0.5)) or '',
			ns.TableCost and (', table %.2f ms'):format(ns.TableCost()) or ''))
	statsText:Show()
end

-- While the globe moves, the soft pictures laid over the map (the paper's stains and wear: Land.LOOSE)
-- are cut more coarsely: a piece may bow Land.COARSE times as far from the
-- sphere before it is split, so there are fewer pieces to place at every drawing, and placing them is what
-- a drawing costs. Once it has been still for Land.REST seconds it is drawn once more, finely. (Turning by
-- itself, slowly, it is drawn finely: there is time to look at it.)
--   Not the map itself, nor anything drawn sharp or that must lie on it exactly (the chart's lines, the
-- ink pieces, the fog and the washes, the ripples off the coasts): cut coarsely, the land lay two or three points from its place, more
-- by the globe's edge, and differently at each drawing as its pieces changed size, so that the coasts and
-- their shadows on the sea were seen to warp as the globe turned.
Land.LOOSE = { age = true, wear = true }
Land.COARSE, Land.REST, Land.coarse, Land.movedAt = 2, 0.15, 1, -1
function Land.Pace()
	local now = GetTime()
	if look.lat ~= Land.lat or look.lon ~= Land.lon or look.r ~= Land.r then
		if Land.lat and not ns.G.TurningAlone() then Land.movedAt = now end
		Land.lat, Land.lon, Land.r = look.lat, look.lon, look.r
	end
	Land.coarse = Land.forced or (now - Land.movedAt < Land.REST and Land.COARSE) or 1
	-- (how slantwise the ground can be seen at most: all the way on a globe that is wholly in the window;
	-- zoomed in, only as far as the window's corners reach round it, twice over to be safe)
	Land.slant = min(1, 2 * (sqrt(viewW * viewW + viewH * viewH) / 2 + abs(lift)) * (EYE - 1) / (EYE * look.r))
end
-- For the checks outside the game, and the probe: the pieces across the globe's edge drawn the old way,
-- cut small with their corners slid onto the edge (true), or cut off there by the round mask.
function ns.GlobeEdge(old)
	Land.slid = old and true or nil
	Land.mask = not old and ocean and type(ocean.RemoveMaskTexture) == 'function' and Land.round or nil
	dirty = true
	return Land.mask ~= nil
end
-- For the checks outside the game: cut this coarsely at every drawing (nil: as the globe moves or rests).
function ns.GlobeCoarse(times)
	Land.forced = times
	dirty = true
end

local function Paint()
	dirty = false
	local started = debugprofilestop()
	frame = frame + 1
	Land.points = 0
	Look()
	Land.Pace()
	local r = look.r
	local style = ns.Get('globeStyle') == 'minimap' and 'minimap' or 'parchment'
	-- (Raised Land or Floating Clouds And Marks switched: every point is worked out again)
	local want = (ns.Get('globeRaise') and 1 or 0) + (ns.Get('globeFloat') and 2 or 0)
	if want ~= Land.want then Land.Again(want) end
	local shade = ns.Get('globeLight')
	local sea = SEAS[style]
	if ns.FlatOn and ns.FlatOn() then
		-- (a flat map is up: nothing of the globe is drawn; the marks are laid on the flat map)
		for i = #drawnNow, 1, -1 do
			local p = drawnNow[i]
			if p.tex then Give(p) end
			drawnNow[i] = nil
		end
		ocean:Hide()
		halo:Hide()
		if ring then ring:Hide() end
		for _, label in ipairs(labels or {}) do
			label.fs:Hide()
			label.shown = false
			Curved.Hide(label)
			if label.back then label.back:Hide() end
		end
		for i = 1, linesUsed do lineTex[i]:Hide() end
		linesUsed = 0
		zoneText:Hide()
		if lift ~= 0 then
			lift = 0
			canvas:SetPoint('CENTER', view, 'CENTER', 0, 0)
		end
		xMost, yLow, yHigh = viewW / 2, -viewH / 2, viewH / 2
		Fire('paint', ns.FlatOn())
		PaintMe()
		last.drawn, last.map, last.ms, last.names = 0, 0, debugprofilestop() - started, 0
		last.over, last.points, last.mapMs, last.overMs, last.marksMs = 0, 0, 0, 0, last.ms
		Stats()
		return
	end
	ocean:Show()
	halo:Show()
	ocean:SetColorTexture(sea.sea[1], sea.sea[2], sea.sea[3], 1)
	halo:SetColorTexture(sea.rim[1], sea.rim[2], sea.rim[3], sea.rim[4])
	ocean:SetSize(2 * r * LIMB, 2 * r * LIMB)
	halo:SetSize(2 * r * LIMB * 1.05, 2 * r * LIMB * 1.05)
	local up = Lift(r)
	if up ~= lift then
		lift = up
		canvas:SetPoint('CENTER', view, 'CENTER', 0, lift)
	end
	xMost, yLow, yHigh = viewW / 2, -viewH / 2 - lift, viewH / 2 - lift
	if ring then
		-- (the ring's hole round the ball; gone once the hole is wider than the picture)
		local side = RING_GAP * LIMB * r / RING.inner
		if RING.inner * side < max(viewW, viewH) * 0.75 then
			ring:SetSize(side, side)
			ring:SetPoint('CENTER', canvas, 'CENTER', (0.5 - RING.cx) * side, (RING.cy - 0.5) * side)
			ring:Show()
		else
			ring:Hide()
		end
	end
	drawnBefore, drawnNow = drawnNow, drawnBefore
	for i = #drawnNow, 1, -1 do drawnNow[i] = nil end
	-- the continent maps, then the ground over them, faded in as you zoom
	local ground = 1
	if style == 'parchment' then
		ground = Smooth(GROUND_FROM, GROUND_TO, r)
		if not pictures.world then                 -- (the game's continent maps, until our world picture is there)
			PrepareArt()
			for _, pic in ipairs(pictures.art) do
				pic.root = pic.root or Piece(pic, 0, 1, 0, 1, 0)
				Visit(pic.root, r, 1, shade)
			end
		end
		for _, pic in ipairs(pictures.ours) do
			pic.root = pic.root or Piece(pic, 0, 1, 0, 1, 0)
			Visit(pic.root, r, 1, shade)
		end
		local detail = Smooth(DETAIL_FROM, DETAIL_TO, r)
		if detail > 0.005 then
			for _, pic in ipairs(pictures.detail) do
				pic.root = pic.root or Piece(pic, 0, 1, 0, 1, 0)
				Visit(pic.root, r, detail, shade)
			end
		end
		for _, pic in ipairs(pictures.decor) do
			pic.root = pic.root or Piece(pic, 0, 1, 0, 1, 0)
			Visit(pic.root, r, 1, shade)
		end
	end
	-- the ground: zoomed in, only the tiles round the middle of the picture are looked at (found by
	-- their place); further out, all of them
	local asked = 0
	local near = (sqrt(viewW * viewW + viewH * viewH) / 2 + abs(lift)) / (EYE / (EYE - 1) * r) * RW / TILE * 1.15 + 1    -- tiles, from the middle
	for _, c in pairs(continents) do
		-- (a continent with no world map of its own shows its ground at every zoom)
		local alpha = (c.hasArt or pictures.world) and ground or 1
		if alpha > 0.005 and c.ground then
			if near < NEAR_MOST then
				if Dot(basis, c.basis) > 0 then
					local gx, gy = FromGlobe(c, basis)
					for ty = max(0, floor(gy - near)), floor(gy + near) do
						for tx = max(0, floor(gx - near)), min(63, floor(gx + near)) do
							local pic = c.ground[ty * 64 + tx]
							if pic then
								asked = asked + 1
								pic.root = pic.root or Piece(pic, 0, 1, 0, 1, 0)
								Visit(pic.root, r, alpha, shade)
							end
						end
					end
				end
			else
				for _, pic in pairs(c.ground) do
					asked = asked + 1
					pic.root = pic.root or Piece(pic, 0, 1, 0, 1, 0)
					Visit(pic.root, r, alpha, shade)
				end
			end
		end
	end
	last.asked = asked
	local own, laid = #drawnNow, debugprofilestop()
	Fire('pictures', r, shade, style)
	for _, p in ipairs(drawnBefore) do
		if p.frame ~= frame and p.tex then Give(p) end
	end
	local named = debugprofilestop()
	PaintLabels(r)
	PaintZone(r)
	local marked = debugprofilestop()
	Fire('paint', r)
	PaintMe()
	local map = 0
	for i = 1, own do
		if drawnNow[i].pic.layer ~= 'ground' then map = map + 1 end
	end
	local done = debugprofilestop()
	last.drawn, last.map, last.over, last.points = #drawnNow, map, #drawnNow - own, Land.points
	last.ms, last.mapMs, last.overMs, last.names, last.marksMs = done - started, laid - started, named - laid, marked - named, done - marked
	last.cuts, Land.cutsBefore = (Land.cuts or 0) - (Land.cutsBefore or 0), Land.cuts or 0
	last.ground = style == 'parchment' and ground or 1
	Stats()
end

-- Pieces unseen for a while give their textures back; and now and then the pieces cut from one that
-- hold no texture any more are forgotten (a long look round the world would else keep them all).
local others = {}                     -- the pictures laid on the globe by the files after this one (G.Draw)
-- The land raised or not, things floating or not (want: 1 for the one and 2 for the other, added): a new
-- count, so every point's rise is worked out again; and every picture cut afresh, its pieces' points being
-- its own. (At a drawing's beginning, before any piece is drawn.)
function Land.Again(want)
	Land.want, Land.ver = want, Land.ver + 1
	Land.raise, Land.float = want % 2 == 1 and 1 or 0, want >= 2 and 1 or 0
	local function Drop(p)
		if p.tex then Give(p) end
		if p.kids then
			for i = 1, 4 do Drop(p.kids[i]) end
		end
	end
	local function Afresh(pic)
		if pic.root then
			Drop(pic.root)
			pic.root = nil
		end
		pic.points = nil
	end
	for _, list in pairs(pictures) do
		if type(list) == 'table' then
			for _, pic in ipairs(list) do Afresh(pic) end
		end
	end
	for pic in pairs(others) do Afresh(pic) end
end
local function Thin(p)
	local holds, kids = p.tex ~= nil, p.kids
	if kids then
		local any = false
		for i = 1, 4 do
			if Thin(kids[i]) then any = true end
		end
		if any then holds = true else p.kids = nil end
	end
	return holds
end
local tidies = 0
local function Tidy()
	local now = GetTime()
	for p in pairs(owned) do
		if not p.shown and now - (p.seen or 0) > RELEASE then Give(p) end
	end
	tidies = tidies + 1
	if tidies % 6 == 0 then
		for _, list in pairs(pictures) do
			if type(list) == 'table' then
				for _, pic in ipairs(list) do
					if pic.root then Thin(pic.root) end
				end
			end
		end
		for pic in pairs(others) do
			if pic.root then Thin(pic.root) end
		end
	end
end

local function Changed() dirty = true end

-- Turn and zoom the globe, eased, until the point p is in the middle at radius r: the short way round.
local function GlideTo(p, r)
	if ns.FlatLeave then ns.FlatLeave() end        -- (a flat map that is up gives way: the globe is being turned)
	Fire('leave')
	local lat = max(-1.45, min(1.45, asin(max(-1, min(1, p[3])))))
	local lon = atan2(p[2], p[1])
	local dlon = (lon - look.lon + math.pi) % (2 * math.pi) - math.pi
	local was = glide or coast
	glide, coast = { t = 0, lat = look.lat, dlat = lat - look.lat, lon = look.lon, dlon = dlon,
		lr = log(look.r), dlr = log(r) - log(look.r), dip = 0, vlat = 0, vlon = 0, vr = 0 }, nil
	-- (a long way round: the globe pulls back on its way, far enough to see both ends, and dives in again)
	local from = { cos(look.lat) * cos(look.lon), cos(look.lat) * sin(look.lon), sin(look.lat) }
	local angle = acos(max(-1, min(1, Dot(from, p))))
	if ns.Still() then
		glide.time, glide.still, was = MOVES.QUICK, true, nil
	else
		glide.time = min(GLIDE, MOVES.HOP + MOVES.MORE * (log(1 + angle * min(look.r, r) / VIEW) + MOVES.ZOOMS * abs(glide.dlr)))
	end
	-- (one begun while the globe is on the move goes on from that, with no stop between: at most a quarter of
	-- the picture out of its way)
	if was then
		local most = 0.25 * VIEW / look.r / (glide.time * 0.148)
		glide.vlat = max(-most, min(most, was.nowlat or was.lat or 0))
		glide.vlon = max(-most, min(most, was.nowlon or was.lon or 0))
		glide.vr = was.nowr or 0
	end
	if angle > MOVES.LIFT_OUT and not glide.still then
		local wide = log(FitRadius(min(1.2, angle * 0.75)))
		local low = min(log(look.r), log(r))
		if wide < low then glide.dip = (low - wide) * min(1, (angle - MOVES.LIFT_OUT) / 0.3) end
	end
	aim.p, aim.r = nil, look.r
	Changed()
end

-- A click on a zone turns and zooms the globe to fit it: when that zooms in, or when it is another
-- zone than the one in the middle of the picture (but not from far closer in than a zone: there a
-- click may be the first of a double-click, and is left alone).
local function Click(x, y)
	local p = Under(x, y)
	if not p then return end
	local c, zone = ZoneAt(p)
	if not zone then return end
	if not ns.G.Fitted(p) then GlideTo(zone.mid, FitRadius(zone.reach)) end
end

-- A right-click steps back out: to the whole of the continent nearest the middle of the picture, and
-- from there to the whole globe.
local function StepOut()
	if not basis then return end
	local best, nearest
	for map, data in pairs(ZONES) do
		local c = continents[map]
		if c then
			local mid = { OnGlobe(c, data.middle[1], data.middle[2]) }
			local d = Dot(mid, basis)
			if not nearest or d > nearest then
				best, nearest = { mid = mid, r = FitRadius(data.reach * TILE / RW) }, d
			end
		end
	end
	if best and look.r > best.r * 1.15 then
		GlideTo(best.mid, best.r)
	else
		GlideTo({ basis[1], basis[2], basis[3] }, RMIN)
	end
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- The mouse, and each frame
---------------------------------------------------------------------------
-- turning: the point under the pointer follows it, and carries on a little after; zooming: the
-- wheel, eased, toward the pointer; a double-click zooms in on a spot; a click on a zone fits it
-- in the picture, a right-click steps back out
local drag, lastDown
local idleSince = 0                   -- when the globe was last done anything to by hand (Turn When Left Alone)
local function Touched()
	idleSince = GetTime()
	Fire('input')
end
local function MouseDown(_, button)
	ns.GlobeByMouse()
	Touched()
	if button ~= 'LeftButton' then return end
	local x, y = Pointer()
	local now = GetTime()
	local second = false
	-- (with Alt held, a press that moves is another file's: Measure; one that does not is still a click)
	if ((IsAltKeyDown and IsAltKeyDown()) or (ns.MeasureArmed and ns.MeasureArmed())) and Fire('drag', 'start', x, y) then
		drag = { x = x, y = y, vlat = 0, vlon = 0, moved = 0, measure = true }
		glide, coast = nil, nil
		return
	end
	if ns.FlatOn and ns.FlatOn() then
		-- (a flat map does not turn: a press on it is only ever a click)
		drag = { x = x, y = y, vlat = 0, vlon = 0, flat = true, fromX = x, fromY = y }
		return
	end
	if lastDown and now - lastDown.t < 0.35 and abs(x - lastDown.x) + abs(y - lastDown.y) < 2 * CLICK then
		local p = Under(x, y)
		if p then aim.r, aim.p, aim.x, aim.y = min(RMAX, look.r * 2), p, x, y + lift end
		lastDown, second = nil, true
	else
		lastDown = { t = now, x = x, y = y }
	end
	drag = { x = x, y = y, vlat = 0, vlon = 0, second = second }
	glide, coast = nil, nil
end

-- Step Out: what is open over the globe closes first (the quest log, a place's card ...: Escape.lua), then a flat
-- map, then the globe steps out.
-- True when it was the globe itself that stepped out.
function ns.GlobeBack(byKey)
	if ns.WelcomeTick then ns.WelcomeTick('back') end
	if ns.GlobeBackOver() then return end
	if byKey and ns.FlatOn and ns.FlatOn() and Fire('press', 'RightButton', 0, 0, true) then return end
	StepOut()
	return true
end

local function MouseUp(_, button)
	if button == 'RightButton' then
		local x, y = Pointer()
		if not Fire('press', 'RightButton', x, y) then ns.GlobeBack() end
		return
	end
	if not drag then return end
	if drag.measure then
		local d = drag
		drag = nil
		if d.moved < CLICK then
			Fire('drag', 'cancel', d.x, d.y)
			Fire('press', 'LeftButton', d.x, d.y)
		else
			Fire('drag', 'stop', Pointer())
		end
		return
	end
	if drag.going and abs(drag.vlat) + abs(drag.vlon) > 0.02 then
		coast = not ns.Still() and { lat = drag.vlat, lon = drag.vlon } or nil
	elseif not (drag.second or drag.going) then
		-- (a press let go where it was made)
		if not Fire('press', 'LeftButton', drag.x, drag.y) and not Fire('rest', drag.x, drag.y) then Click(drag.x, drag.y) end
	end
	drag = nil
end

-- As close as the globe goes, and closer still asked for (at x, y of the picture): the ground there, or the rooms of the
-- house on it (Inside.lua). False where there is none.
function MOVES.Closer(x, y)
	return aim.r >= RMAX and look.r >= RMAX * 0.97 and ns.InsideAt and ns.InsideAt(Under(x, y), x, y + lift) or false
end
local function MouseWheel(_, delta)
	glide, coast = nil, nil
	ns.GlobeByMouse()
	Touched()
	if ns.FlatOn and ns.FlatOn() then
		-- (a dungeon's or a building's map is zoomed by it: Inside.lua; turned back on any other, it
		-- steps out of the flat map, as a right-click does)
		local x, y = Pointer()
		if ns.FlatWheel and ns.FlatWheel(delta, x, y) then return end
		if delta < 0 then Fire('press', 'RightButton', 0, 0) end
		return
	end
	local x, y = Pointer()
	if delta > 0 and MOVES.Closer(x, y) then return end
	aim.r = max(RMIN, min(RMAX, aim.r * (delta > 0 and 1.3 or 1 / 1.3)))
	aim.p, aim.x, aim.y = Under(x, y), x, y + lift
	Changed()
end

local since, tidied = 0, 0
local turning = false                 -- the globe is turning by itself (Turn When Left Alone)
local function Update(_, elapsed)
	elapsed = min(elapsed, 0.1)
	local flat = ns.FlatOn and ns.FlatOn()
	if drag and drag.measure then
		-- (how far the pointer has gone from where it was pressed, at most)
		local x, y = Pointer()
		drag.moved = max(drag.moved, abs(x - drag.x) + abs(y - drag.y))
		if drag.moved >= CLICK and (x ~= drag.lx or y ~= drag.ly) then
			drag.lx, drag.ly = x, y
			Fire('drag', 'move', x, y)
		end
	elseif drag and drag.flat then
		local x, y = Pointer()
		if ns.FlatDrag then ns.FlatDrag(x - drag.x, y - drag.y) end       -- (a dungeon's or a building's map goes with the pointer)
		if abs(x - drag.fromX) + abs(y - drag.fromY) >= CLICK then drag.going = true end
		drag.x, drag.y = x, y
	elseif drag then
		local x, y = Pointer()
		local dx, dy = x - drag.x, y - drag.y
		local lat0, lon0 = look.lat, look.lon
		-- (a hand that trembles does not turn it: only once it is clearly a drag, and then all of the way it went)
		if not drag.going and max(abs(dx), abs(dy)) >= CLICK then drag.going = true end
		if drag.going and (dx ~= 0 or dy ~= 0) then
			drag.x, drag.y = x, y
			Turn(dx, dy)
			Changed()
		end
		-- (how fast it turns, smoothed, for the coast after)
		local k = min(1, elapsed * 12)
		drag.vlat = drag.vlat + ((look.lat - lat0) / elapsed - drag.vlat) * k
		drag.vlon = drag.vlon + ((look.lon - lon0) / elapsed - drag.vlon) * k
	elseif coast then
		look.lat = max(-1.45, min(1.45, look.lat + coast.lat * elapsed))
		look.lon = look.lon + coast.lon * elapsed
		local keep = exp(-elapsed * 4)
		coast.lat, coast.lon = coast.lat * keep, coast.lon * keep
		if abs(coast.lat) + abs(coast.lon) < 0.003 then coast = nil end
		Changed()
	end
	local tx, ty, tz = max(-2, min(2, held.x + pad.x)), max(-2, min(2, held.y + pad.y)), max(-2, min(2, held.z + pad.z))
	if ns.GlobeCovered and ns.GlobeCovered() then      -- (over the open quest log they are its page's)
		if tz ~= 0 then ns.QuestPull(tz * elapsed) end
		tx, ty, tz = 0, 0, 0
	end
	if flat then
		-- (a dungeon's or a building's map is moved and zoomed by them: Inside.lua; on any other, zooming
		-- out with a key or a stick steps out of the flat map)
		if ns.FlatKeys and ns.FlatKeys(tx, ty, tz, elapsed) then
			tz = 0
		elseif tz < -0.5 then
			Fire('press', 'RightButton', 0, 0, true)
		end
		tx, ty, tz = 0, 0, 0
	end
	if tx ~= 0 or ty ~= 0 then
		glide, coast = nil, nil
		if not MOVES.steered then ns.CardLight(nil) end
		-- (slower over a mark; a key begins slowly, so that a tap is a nudge, and quickens while it is held)
		local pace = KEY_TURN * ns.Marks.Pace(not MOVES.steered) * elapsed
		if held.x ~= 0 or held.y ~= 0 then pace = pace * min(MOVES.KEY_MOST, MOVES.KEY_FIRST + MOVES.KEY_MORE * (MOVES.steered or 0)) end
		MOVES.steered = (MOVES.steered or 0) + elapsed
		Turn(-tx * pace, -ty * pace)
		Changed()
	elseif MOVES.steered then
		MOVES.steered = nil
		if byKeys and not (glide or flat) then ns.Marks.Settle() end      -- (let go of: onto the mark it is all but on)
	end
	if tz ~= 0 then
		glide = nil
		if tz < 0 or not MOVES.Closer(0, -lift) then aim.r, aim.p = max(RMIN, min(RMAX, aim.r * exp(tz * KEY_ZOOM * elapsed))), nil end
	end
	if glide then
		glide.t = min(1, glide.t + elapsed / glide.time)
		local t, lat0, lon0, r0 = glide.t, look.lat, look.lon, look.r
		local s = glide.still and 1 or t * t * (3 - 2 * t)      -- (eased in and out)
		local on = t * (1 - t) * (1 - t) * glide.time           -- (and what is left of how it moved before)
		look.lat = max(-1.45, min(1.45, glide.lat + glide.dlat * s + glide.vlat * on))
		look.lon = glide.lon + glide.dlon * s + glide.vlon * on
		-- (the zoom eased by its ratio, so it feels even; pulled back in the middle of a long way)
		look.r = max(RMIN, exp(glide.lr + glide.dlr * s + glide.vr * on - glide.dip * sin(math.pi * s)))
		aim.r, aim.p = look.r, nil
		if elapsed > 0 then
			glide.nowlat, glide.nowlon, glide.nowr = (look.lat - lat0) / elapsed, (look.lon - lon0) / elapsed, log(look.r / r0) / elapsed
		end
		-- (with Reduce Motion it is there at the first frame, and only comes up from faint after that)
		if not (glide.still and glide.there) or t >= 1 then Changed() end
		glide.there = true
	elseif abs(log(aim.r / look.r)) > 0.002 then
		look.r = exp(log(look.r) + log(aim.r / look.r) * min(1, elapsed * 12))
		if abs(log(aim.r / look.r)) <= 0.002 then look.r = aim.r end
		if aim.p then Hold(aim.p, aim.x, aim.y - Lift(look.r)) end
		Changed()
	elseif aim.p then
		aim.p = nil
	end
	local up = glide and glide.still and glide.t or 1        -- (whole again when it is over, or cut short)
	if up ~= (MOVES.up or 1) then canvas:SetAlpha(MOVES.FAINT + (1 - MOVES.FAINT) * up) end
	MOVES.up = up
	if glide and glide.t >= 1 then glide = nil end
	-- Turn When Left Alone: zoomed out and left alone a while, the globe turns slowly by itself
	if not (drag or glide or coast or flat or tx ~= 0 or ty ~= 0 or tz ~= 0) and ns.Get('globeTurntable') and not ns.Still()
		and look.r <= RMIN * 1.6 and GetTime() - idleSince > MOVES.IDLE then
		look.lon = look.lon + MOVES.IDLE_TURN * elapsed
		turning = true
		Changed()
	else
		turning = false
	end
	-- (the pointer moved well away from where it lay while keys or a gamepad were used, or with keys a button of the
	-- mouse pressed, over the globe or not: the mouse is used again, and the keys are your game's: Keys.lua)
	if byKeys then
		local x, y = Pointer()
		if not MOVES.keyX then MOVES.keyX, MOVES.keyY = x, y end
		local pressed = rawget(_G, 'IsMouseButtonDown')
		if abs(x - MOVES.keyX) + abs(y - MOVES.keyY) > MOVES.TAKEN or ns.Using() == 'keys' and pressed and pressed() then
			ns.GlobeByMouse()
		end
	end
	if not byKeys then MOVES.keyX = nil end
	-- the zone under the pointer (left as it is while the globe is turned by hand)
	if cross:IsShown() ~= byKeys then cross:SetShown(byKeys) end
	if not drag then
		local c, zone, area
		-- (not while the quest journal lies over the picture: QuestLog.lua)
		if basis and not flat and (byKeys or view:IsMouseOver()) and not (ns.GlobeCovered and ns.GlobeCovered()) then
			local p
			if byKeys then p = Under(0, -lift) else p = Under(Pointer()) end
			if p then c, zone, area = ZoneAt(p) end
		end
		if zone ~= (hover and hover.zone) or area ~= (hover and hover.area) then
			hover = zone and { c = c, zone = zone, area = area } or nil
			Changed()
		end
	end
	Fire('frame', elapsed)
	since, tidied = since + elapsed, tidied + elapsed
	-- (drawn coarsely while it moved, and still since: once more, finely)
	if Land.coarse ~= 1 and not Land.forced and GetTime() - Land.movedAt >= Land.REST then dirty = true end
	if dirty then
		ns.Try('the globe', Paint)
		since = 0
	elseif since > 0.25 then              -- (your place and facing, four times a second)
		since = 0
		ns.Try('the globe', PaintMe)
		Stats()
	end
	if tidied > 5 then
		tidied = 0
		Tidy()
	end
end

-- What is remembered of the window (in the tool's saved variable): w, h (its size), x, y (its top left,
-- from the screen's bottom left), full (it fills the screen).
local function Saved()
	local db = rawget(_G, ADDON .. 'DB')
	if type(db) ~= 'table' then return {} end
	if type(db.window) ~= 'table' then db.window = {} end
	return db.window
end

-- The picture takes the window's size, less its edges; the smallest globe follows it. A globe that was
-- zoomed right out stays so; else the zoom is kept, and more or less of the world is seen.
local function Layout()
	local w, h = window:GetWidth(), window:GetHeight()
	local vw, vh = max(VIEW_LEAST, w - EDGES_W - side), max(VIEW_LEAST, h - EDGES_H)
	if vw == viewW and vh == viewH then return end
	local out = look.r <= RMIN * 1.02
	view:SetSize(vw, vh)
	Sized(vw, vh)
	if out or look.r < RMIN then look.r = RMIN end
	aim.r = out and RMIN or max(RMIN, aim.r)
	Changed()
end

-- Put the window where it was left: filling the screen, or at its own size and place.
local function Place()
	local saved = Saved()
	local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
	window:ClearAllPoints()
	if saved.full then
		window:SetFrameStrata('FULLSCREEN')
		window:SetPoint('TOPLEFT', UIParent, 'TOPLEFT', 0, 0)
		window:SetSize(sw, sh)
	else
		window:SetFrameStrata('HIGH')
		local w = max(VIEW_LEAST + EDGES_W + side, min(sw, tonumber(saved.w) or VIEW + EDGES_W))
		local h = max(VIEW_LEAST + EDGES_H, min(sh, tonumber(saved.h) or VIEW + EDGES_H))
		window:SetSize(w, h)
		if tonumber(saved.x) and tonumber(saved.y) then
			window:SetPoint('TOPLEFT', UIParent, 'BOTTOMLEFT', saved.x, saved.y)
		else
			window:SetPoint('CENTER', UIParent, 'CENTER', 0, 0)
		end
	end
	grip:SetShown(not saved.full)
	fullButton:SetText(saved.full and 'Window' or 'Full Screen')
	Layout()
	Fire('place')
end

local function Full(on)
	local saved = Saved()
	if on == nil then on = not saved.full end
	saved.full = on and true or nil
	Place()
end

-- A menu at the pointer, made with the game's own menus. build(root) adds the entries.
local toldNoMenu
local function Menu(owner, build)
	-- (with a gamepad, or from the list the keys step through: a list of its lines in the panel, Lists.lua)
	if ns.MenuAsList and ns.MenuAsList(build) then return true end
	local util = rawget(_G, 'MenuUtil')
	if not (type(util) == 'table' and type(util.CreateContextMenu) == 'function') then
		if not toldNoMenu then
			toldNoMenu = true
			ns.Say('This game client has no menus an addon can use, so there is no list here.')
		end
		return false
	end
	util.CreateContextMenu(owner, function(_, root) build(root) end)
	return true
end

-- Keys and the gamepad. Held: 'left', 'right', 'up', 'down' (the view moves that way), 'in', 'out'
-- (zooming). Pressed: 'fit' (the zone at the middle of the picture, or closer in where there is none),
-- 'back' (step out), 'me', 'full', 'goto'. down: the key went down (nil for one that is only pressed).
local HELD = { left = { 'x', -1 }, right = { 'x', 1 }, up = { 'y', 1 }, down = { 'y', -1 }, ['in'] = { 'z', 1 }, out = { 'z', -1 } }
function ns.GlobeSteer(what, on)
	local axis = HELD[what]
	-- (letting go of one of a pair stops it only if it is the one that is turning)
	if on then held[axis[1]] = axis[2] elseif held[axis[1]] == axis[2] then held[axis[1]] = 0 end
	Touched()
	Changed()
end
-- So much closer (over 1) or further away, about the middle of the picture.
function ns.GlobeZoom(by)
	glide, coast = nil, nil
	Touched()
	if ns.FlatOn and ns.FlatOn() then return ns.FlatWheel(by > 1 and 1 or -1, 0, 0) end
	if by > 1 and MOVES.Closer(0, -lift) then return end
	aim.r, aim.p = max(RMIN, min(RMAX, aim.r * by)), nil
	Changed()
end
function ns.GlobeKey(what, down)
	if window and window:IsShown() then Touched() end
	local axis = HELD[what]
	if axis then
		if not (window and window:IsShown()) then
			held[axis[1]] = 0
			return
		end
		-- (while a line of a list is lit, the keys that turn the globe step through the list instead)
		if axis[1] ~= 'z' and ns.ListHeld then
			if down ~= false and ns.ListHeld(what) then
				ns.ListHold(what)
				return
			end
			ns.ListHold(nil)
		end
		ns.GlobeSteer(what, down ~= false)
		byKeys = true
		return
	end
	if down == false then return end
	if what == 'menu' then
		ns.Toggle(true)
		byKeys = true
		if ns.ListStep then ns.ListStep('menu') end
		return Changed()
	end
	if what == 'me' then
		if ns.GlobeCovered and ns.GlobeCovered() then return end             -- (not behind the open book)
		if window and window:IsShown() then return ns.JumpTo('me') end      -- (again: back to where it was)
		ns.Toggle(true)
		ns.CenterOnMe()
		return
	end
	if not (window and window:IsShown()) then return end
	byKeys = true
	if what == 'step' then
		ns.ListHold(down)
		return
	elseif what == 'fit' then
		if ns.ListStep and ns.ListStep('press') then return Changed() end
		if Fire('press', 'LeftButton', 0, -lift, true) then
			Changed()
			return
		end
		local p = Under(0, -lift)
		local _, zone
		if p then _, zone = ZoneAt(p) end
		local r0 = aim.r
		if zone then Click(0, -lift) end
		if not glide and aim.r == r0 then ns.GlobeZoom(1.6) end          -- (no zone there, or it is fitted already: closer in)
	elseif what == 'back' then
		local out = ns.GlobeBack(true)
		Changed()
		return out
	elseif what == 'full' then
		Full()
	elseif what == 'goto' then
		ns.GoToMenu(view)
	elseif ns.LettersOn() then
		ns.LettersStep(what)
	elseif not (ns.BookKey and ns.BookKey(what)) then
		Fire('key', what)
	end
	Changed()
end

-- The mouse was used, wherever it was: what comes of it is laid for the mouse.
function ns.GlobeByMouse()
	if not byKeys then return end
	byKeys = false
	ns.CardLight(nil)
	Changed()
end

-- A gamepad's sticks (Pad.lua): the view's way east and north, and the zoom, each -1 to 1.
function ns.GlobePad(x, y, z)
	pad.x, pad.y, pad.z = x or pad.x, y or pad.y, z or pad.z
	if window and window:IsShown() and (pad.x ~= 0 or pad.y ~= 0 or pad.z ~= 0) then
		byKeys = true
		if ns.HereLetGo then ns.HereLetGo() end        -- (the first button is the globe's again)
		ns.CardLight(nil)
		idleSince = GetTime()
		Changed()
	end
end

function ns.GlobeFull(on) if window then Full(on) end end

-- The smallest the window can be sized to: the smallest picture, and the panel beside it.
local function Bounds()
	if window.SetResizeBounds then
		window:SetResizeBounds(VIEW_LEAST + EDGES_W + side, VIEW_LEAST + EDGES_H)
	elseif window.SetMinResize then
		window:SetMinResize(VIEW_LEAST + EDGES_W + side, VIEW_LEAST + EDGES_H)
	end
end

-- Room at the window's right for a panel beside the picture (QuestLog.lua): w points, or none. The
-- picture is that much narrower; a window too narrow for both is widened while the panel shows.
function ns.GlobeSide(w)
	w = max(0, tonumber(w) or 0)
	if w == side then return end
	side = w
	if window then
		Bounds()
		Place()
	end
end
function ns.GlobeSideWidth() return side end
function ns.GlobeWindow() return window, view end
function ns.GlobeShown() return window and window:IsShown() or false end

local function Build()
	if window then return true end
	if not CanBend() then
		ns.Print('This game client cannot bend pictures (no Texture:SetVertexOffset), so there is no globe to draw.')
		return false
	end
	Prepare()
	window = CreateFrame('Frame', 'PatchwerkForever_Thread_GlobeWindow', UIParent)
	window:SetSize(VIEW + EDGES_W, VIEW + EDGES_H)
	window:SetPoint('CENTER', UIParent, 'CENTER', 0, 0)
	window:SetFrameStrata('HIGH')
	window:SetMovable(true)
	window:SetResizable(true)
	Bounds()
	window:SetClampedToScreen(true)
	window:EnableMouse(true)
	window:RegisterForDrag('LeftButton')
	-- (moved by its title, sized by its corner; not while it fills the screen. Where it is left is kept.)
	local function Keep()
		window:StopMovingOrSizing()
		local saved = Saved()
		if saved.full then return end
		saved.w, saved.h = window:GetWidth(), window:GetHeight()
		saved.x, saved.y = window:GetLeft(), window:GetTop()
	end
	window:SetScript('OnDragStart', function() if not Saved().full then window:StartMoving() end end)
	window:SetScript('OnDragStop', Keep)
	window:SetScript('OnSizeChanged', function() if view then Layout() end end)
	back = window:CreateTexture(nil, 'BACKGROUND')
	back:SetAllPoints(window)
	back:SetColorTexture(0.02, 0.02, 0.04, 0.92)
	title = window:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	title:SetPoint('TOP', window, 'TOP', 0, -9)
	title:SetText('Globe')
	local close = CreateFrame('Button', nil, window, 'UIPanelCloseButton')
	close:SetPoint('TOPRIGHT', window, 'TOPRIGHT', 0, 0)
	close:SetScript('OnClick', function() ns.Toggle(false, true) end)      -- (eased out: Effects.lua)
	ns.GlobeFit(close, 'knob')
	-- (Escape: Escape.lua)
	-- (the window's buttons, and where they lie: Bar.lua)
	fullButton = ns.GlobeButton('full', 'Full Screen', function() Full() end,
		function() return Saved().full and 'The globe in a window of its own, that can be moved and sized.' or 'The globe over the whole screen.' end, 'FULL')
	ns.GlobeButton('goto', 'Go To', function(self) ns.GoToMenu(self) end, 'Your next stop, the places you went to last, your saved views, and every zone. Find A Place is there too.', 'GOTO')
	grip = CreateFrame('Button', nil, window)
	grip:SetSize(16, 16)
	ns.Reach(grip, 10)
	grip:SetPoint('BOTTOMRIGHT', window, 'BOTTOMRIGHT', -2, 2)
	grip:SetNormalTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up')
	grip:SetHighlightTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight')
	grip:SetPushedTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down')
	grip:SetScript('OnMouseDown', function() window:StartSizing('BOTTOMRIGHT') end)
	grip:SetScript('OnMouseUp', Keep)
	ns.GlobeFit(grip, 'grip')

	view = CreateFrame('Frame', nil, window)
	view:SetSize(viewW, viewH)
	view:SetPoint('TOPLEFT', window, 'TOPLEFT', EDGES_W / 2, -30)     -- (a panel beside it takes the right: ns.GlobeSide; G.EDGE_LEFT, G.EDGE_TOP)
	view:SetClipsChildren(true)
	view:EnableMouse(true)
	view:EnableMouseWheel(true)
	-- (everything of the globe is laid on the canvas, which is moved up and down in the picture: Lift)
	canvas = CreateFrame('Frame', nil, view)
	canvas:SetSize(VIEW, VIEW)
	canvas:SetPoint('CENTER', view, 'CENTER', 0, 0)

	halo = canvas:CreateTexture(nil, 'BACKGROUND', nil, 0)
	halo:SetPoint('CENTER', canvas, 'CENTER', 0, 0)
	Round(halo)
	ocean = canvas:CreateTexture(nil, 'BACKGROUND', nil, 1)
	ocean:SetPoint('CENTER', canvas, 'CENTER', 0, 0)
	-- (the sea disc's round mask also cuts off the pieces that lie across the globe's edge: Visit)
	Land.round = Round(ocean)
	Land.mask = not Land.slid and type(ocean.RemoveMaskTexture) == 'function' and Land.round or nil
	if RING then
		ring = canvas:CreateTexture(nil, 'BACKGROUND', nil, 2)
		ring:SetTexture(RING.file)
		ring:Hide()
	end
	dot = canvas:CreateTexture(nil, 'OVERLAY')
	dot:SetSize(10, 10)
	dot:SetColorTexture(1, 0.85, 0.2, 1)
	Round(dot)
	dot:Hide()
	arrow = canvas:CreateTexture(nil, 'OVERLAY', nil, 1)
	arrow:SetSize(ns.G.YOU, ns.G.YOU)
	arrow:SetTexture('Interface\\AddOns\\' .. ADDON .. '\\Media\\mark_you')      -- (not the minimap's gold arrow: most marks are gold)
	arrow:Hide()

	zoneText = canvas:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
	ns.GlobeText(zoneText, 'Fonts\\MORPHEUS.TTF', 20, nil, 18)
	zoneText:SetTextColor(1, 0.92, 0.72)
	zoneText:SetPoint('TOP', view, 'TOP', 0, -12)
	zoneText:Hide()

	-- the middle of the picture, marked while keys or a gamepad turn the globe (it is their pointer)
	-- (drawn by Cross.lua)
	cross = CreateFrame('Frame', nil, view)
	cross:SetSize(14, 14)
	cross:SetPoint('CENTER', view, 'CENTER', 0, 0)
	cross:Hide()

	ns.GlobeButton('me', 'Where I Am', function() ns.CenterOnMe() end, 'Turns the globe to you, close enough to see the land around you. A map from closer comes back to you, and goes with you while this is lit.', 'ME')
	-- Tools: what the files after this one offer (Measure, Photo, the ledger, saved views, sharing)
	ns.GlobeButton('tools', 'Tools', function(self) ns.GlobeTools(self) end,
		"Measure a distance, take a photo, share what you see with your group, your Explorer's Ledger, and how to use the globe.", 'TOOLS')
	statsText = window:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	statsText:SetPoint('BOTTOMLEFT', window, 'BOTTOMLEFT', 12, 12)
	statsText:SetPoint('RIGHT', window, 'RIGHT', -160, 0)
	statsText:SetJustifyH('LEFT')
	statsText:SetWordWrap(false)

	view:SetScript('OnMouseDown', MouseDown)
	view:SetScript('OnMouseUp', MouseUp)
	view:SetScript('OnMouseWheel', MouseWheel)
	window:SetScript('OnUpdate', Update)
	window:SetScript('OnShow', function()
		idleSince = GetTime()
		Changed()
		Fire('show')
	end)
	window:SetScript('OnHide', function()
		held.x, held.y, held.z, pad.x, pad.y, pad.z, byKeys = 0, 0, 0, 0, 0, 0, false
		Fire('hide')
	end)
	Place()
	window:Hide()
	return true
end

-- The first time it is opened in a session, the whole globe is turned to where you are (it would face the
-- open sea between the continents otherwise); after that it is as you left it.
function ns.FaceMe()
	if MOVES.faced then return end
	local _, me = MyPlace()
	if not me then return end
	MOVES.faced = true
	-- (you a little off the middle, up or down, on a globe that is still nearly upright)
	look.lat = max(-0.35, min(0.35, asin(max(-1, min(1, me[3])))))
	look.lon = atan2(me[2], me[1])
end

-- Open or close the globe. eased: a close by hand (the close button, the key, /globe), which Animate
-- Opening And Closing eases out (Effects.lua); else it closes at once.
function ns.Toggle(on, eased)
	if not Build() then return end
	local closing = ns.Closing and ns.Closing()
	local open = on == true or (on == nil and (not window:IsShown() or closing))
	if open then
		if closing then ns.CloseCancel() end           -- (opened again while it was closing)
		if not window:IsShown() then ns.FaceMe() end
		window:Show()
		Changed()
	elseif not window:IsShown() then
		return
	elseif closing then
		if not eased then ns.CloseCancel(); window:Hide() end
	elseif not (eased and ns.CloseSlowly and ns.CloseSlowly()) then
		window:Hide()
	end
end

-- The Tools menu, by its button or its key.
function ns.GlobeTools(owner)
	if not Build() then return end
	Menu(owner or view, function(root)
		root:CreateTitle('Tools')
		Fire('tools', root)
	end)
end

function ns.CenterOnMe()
	if not Build() then return end
	-- (in a city or a battleground, its own map: Flat.lua)
	if ns.FlatFollow and ns.FlatFollow(true) then
		Changed()
		return
	end
	local _, me = MyPlace()
	if not me then
		ns.Say('Your place is not on the globe here (inside a dungeon, or on a map the globe does not have).')
		return
	end
	-- glide there: the short way round, zooming in to see the land round you
	ns.UndoLook()
	GlideTo(me, max(look.r, VIEW * 4))
end

-- The globe turned and zoomed to where you are at once, with no glide: before the window opens (the map
-- key, MapKey.lua). False where your place is not on the globe; the globe is then left as it was.
function ns.LookAtMe()
	MOVES.faced = true
	if not Build() then return false end
	local _, me = MyPlace()
	if not me then return false end
	look.lat = max(-1.45, min(1.45, asin(max(-1, min(1, me[3])))))
	look.lon = atan2(me[2], me[1])
	look.r = max(look.r, VIEW * 4)
	aim.r, aim.p = look.r, nil
	glide, coast = nil, nil
	Changed()
	return true
end

function ns.SayStats()
	Prepare()
	local style = ns.Get('globeStyle') == 'minimap' and 'Minimap pictures' or 'Parchment'
	ns.Print(('%s: %d pieces drawn at the last drawing (%d of them laid over the map), %d points worked out, in %.1f ms (the map %.1f, what is over it %.1f, the names %.1f, the marks %.1f); %d textures made, %d spare; %d fps.')
		:format(style, last.drawn, last.over or 0, last.points or 0, last.ms, last.mapMs or 0, last.overMs or 0, last.names,
			last.marksMs or 0, last.made, spare, floor((GetFramerate() or 0) + 0.5)))
end

-- The globe, for the files after this one.
ns.G = {
	TILE = TILE, EDGE = EDGE, RW = RW, EYE = EYE, SEEN = SEEN, VIEW = VIEW, half = half,
	YOU = 34,                         -- your own arrow's size (points)
	continents = continents,          -- by the game's map number, once the window is built
	look = look,                      -- lat, lon, r
	Seen = Seen,                      -- (p, r, float): x, y from the globe's middle (points), depth; raised as the land is there, and by float more
	SeenPlain = Land.Plain,
	FLOAT = Land.MARKS,               -- how far a mark floats over the land (the float to give Seen)
	Floating = function() return Land.float > 0 end,            -- (p, r): the same with nothing raised (for what is not a place on the map)
	Under = function(x, y)            -- (x, y): the point of the sphere seen there, or nil (on a flat map: the place there)
		if ns.FlatOn and ns.FlatOn() then return ns.FlatUnder(x, y) end
		return Under(x, y)
	end,
	OnGlobe = OnGlobe,                -- (c, column, row): a direction
	WorldOnGlobe = WorldOnGlobe,      -- (c, world x, world y): { direction }
	FromGlobe = FromGlobe,            -- (c, p): column, row
	Pointer = Pointer,                -- the pointer, from the globe's middle
	Smooth = Smooth, Dot = Dot, Changed = Changed, GlideTo = GlideTo, FitRadius = FitRadius, Menu = Menu,
	ZoneAt = ZoneAt, ZoneName = ZoneName, MyPlace = MyPlace, PrepareArt = PrepareArt,
	Prepare = Prepare,                -- the continents made ready (the globe's own data alone: nothing is asked of the game)
	Outline = Outline,                -- (c, zone): its outlines; the zone then has its middle (mid) and reach
	NameAt = function(text)           -- where a zone's name is written on the globe: a direction, or nil (no such name, or none made yet)
		for _, label in ipairs(labels or {}) do
			if label.kind == 'zone' and label.text == text then return label.at end
		end
	end,
	Labels = function() return labels or {} end,     -- the names on the globe (Names.lua keeps them clear of the marks)
	pictures = pictures,              -- the globe's own pictures, by layer
	-- lay one more picture on the globe at this drawing (from a 'pictures' hook): { fdid, layer ('cover',
	-- 'wash', 'sky'), coords, At, Fade, tint, wrap, Moved; soft: cut evenly and thinning out toward the
	-- globe's edge (Land.Soft), as deep as its Depth(r) says }
	Draw = function(pic, r, alpha, shade)
		if not pic.root then
			pic.root = Piece(pic, 0, 1, 0, 1, 0)
			others[pic] = true
		end
		if pic.soft then
			Land.Soft(pic.root, r, alpha, Land.Even(pic.root, r))
		else
			Visit(pic.root, r, alpha, shade)
		end
	end,
	-- can any of a picture be in the window at this drawing (from a 'pictures' hook: a quick look, before
	-- many small pictures that lie within it are each asked for); slack: its reach taken this much larger
	InView = function(pic, r, slack)
		if not pic.root then
			pic.root = Piece(pic, 0, 1, 0, 1, 0)
			others[pic] = true
		end
		return InView(pic.root, r, slack)
	end,
	-- a piece of a picture shown this much from now on, with no drawing (a picture that is shown more and
	-- less strongly as time goes: Chart.lua's tide)
	Shade = Land.Shade,
	-- a picture whose Fade, Cut or deepest has changed is cut afresh at the next drawing (not from within
	-- a drawing: its pieces would be gone from that one)
	Forget = function(pic)
		local function Drop(p)
			if p.tex then Give(p) end
			if p.kids then
				for i = 1, 4 do Drop(p.kids[i]) end
			end
		end
		if pic.root then
			Drop(pic.root)
			pic.root = nil
		end
		pic.points = nil
	end,
	FADE_DEEPEST = FADE_DEEPEST,
	Most = function() return RMAX end,    -- and as close as it goes
	Least = function() return RMIN end,   -- the globe's radius with the whole of it in the picture
	Basis = function() return basis end,
	Lift = function() return lift end,
	Edges = function() return xMost, yLow, yHigh end,
	Frames = function() return window, view, canvas, cross end,
	Last = function() return last end,    -- what the last drawing cost and held (for the probe: Core.lua)
	ByKeys = function() return byKeys end,
	Turning = function() return drag ~= nil end,
	Whole = function()                -- the whole globe is in view
		return not glide and look.r <= RMIN * 1.02 and not (ns.FlatOn and ns.FlatOn())
	end,
	Hover = function() return hover end,  -- the zone pointed at: { c, zone, area }
	ZoneText = function() return zoneText end,
	Size = function() return viewW, viewH end,
	Ring = function() return ring end,    -- the brass ring's picture (shown while it is in the picture)
	RingSide = function()                 -- the side of the ring's picture now (points), and its numbers (Art.lua)
		return RING and RING_GAP * LIMB * look.r / RING.inner or nil, RING
	end,
	Back = function() return back, title end,   -- the window's background, and its title
	EDGE_LEFT = EDGES_W / 2, EDGE_TOP = 30,     -- where the picture's upper left corner is in the window
	-- the smallest globe worked out again, the picture's size being the same (what ns.GlobeRoom says has
	-- changed: Table.lua). A globe that was zoomed right out stays so.
	Resized = function()
		if not window then return end
		local out = look.r <= RMIN * 1.02
		Sized(viewW, viewH)
		if out or look.r < RMIN then look.r = RMIN end
		aim.r = out and RMIN or max(RMIN, aim.r)
		Changed()
	end,
	TurningAlone = function() return turning end,
	Idle = function() return GetTime() - idleSince end,   -- seconds since the globe was last done anything to by hand
	Moving = function()               -- the globe is being turned or zoomed now, by anything
		return coast ~= nil or abs(log(aim.r / look.r)) > 0.002 or held.x ~= 0 or held.y ~= 0 or held.z ~= 0
			or pad.x ~= 0 or pad.y ~= 0 or pad.z ~= 0 or turning
	end,
	Gliding = function() return glide ~= nil end,
	Full = function() return Saved().full and true or false end,
	-- the zone at a point of the sphere fills the picture already: a click there moves nothing
	Fitted = function(p)
		local c, zone = ZoneAt(p)
		if not zone then return false end
		Outline(c, zone)
		local r = FitRadius(zone.reach)
		local _, middle = ZoneAt({ basis[1], basis[2], basis[3] })
		return not (r > look.r * 1.15 or (zone ~= middle and look.r < r * 3))
	end,
	UiMap = function(map)             -- a continent's own world map (the game's number for it), or nil
		PrepareArt()
		local c = continents[map]
		return c and c.uiMap or nil
	end,
}

-- For the checks outside the game: where a place in the world (a continent's map number, world x, y)
-- is seen now, in points from the middle of the picture.
function ns.GlobeWhere(map, wx, wy)
	local c = continents[map]
	if c and basis then return Seen(WorldOnGlobe(c, wx, wy), look.r) end
end

-- For the checks outside the game: glide to a place of a continent (column, row, in tiles) at a zoom.
function ns.GlobeGo(map, gx, gy, r)
	local c = continents[map]
	if c then GlideTo({ OnGlobe(c, gx, gy) }, r) end
end

-- For the checks outside the game: what was drawn last, and where.
function ns.GlobeState()
	local out = { look = look, drawn = {}, labels = {}, rmin = RMIN, lift = lift, asked = last.asked, ms = last.ms,
		coarse = Land.coarse, cuts = Land.cuts or 0,
		points = last.points, over = last.over,
		ground = last.ground, w = viewW, h = viewH, byKeys = byKeys, cross = cross and cross:IsShown() or false }
	if ring and ring:IsShown() then
		-- (the top and bottom of what the ring's picture draws, in points from the middle of the picture)
		local side = RING_GAP * LIMB * look.r / RING.inner
		out.ring = { top = lift + (RING.cy - RING.top) * side, bottom = lift - (RING.bottom - RING.cy) * side,
			hole = RING.inner * side }
	end
	for _, p in ipairs(drawnNow) do
		local r = look.r
		-- (as it is drawn: a corner behind the globe's edge is put past the edge, the piece cut off there by
		-- the round mask; or without masks slid onto the edge)
		local x1, y1, z1 = Seen(p.ul, r)
		local x2, y2, z2 = Seen(p.ll, r)
		local x3, y3, z3 = Seen(p.ur, r)
		local x4, y4, z4 = Seen(p.lr, r)
		local masked = p.past ~= nil and p.past == p.frame
		local Behind = masked and Land.Past or OnEdge
		if z1 <= SEEN then x1, y1 = Behind(p.ul, r, true) end
		if z2 <= SEEN then x2, y2 = Behind(p.ll, r, true) end
		if z3 <= SEEN then x3, y3 = Behind(p.ur, r, true) end
		if z4 <= SEEN then x4, y4 = Behind(p.lr, r, true) end
		local f = p.fade
		out.drawn[#out.drawn + 1] = { fdid = p.pic.fdid, layer = p.pic.layer, depth = p.depth, tint = p.tinted,
			fu0 = p.fu0, fu1 = p.fu1, fv0 = p.fv0, fv1 = p.fv1, x = { x1, x2, x3, x4 }, y = { y1, y2, y3, y4 },
			-- (how much of it shows: one figure, or from one side to the other)
			fade = f and { f[1] or 'FLAT', f[2], f[3] or f[2] } or nil, soft = p.pic.soft and true or false,
			masked = masked, cut = p.tex and p.tex.globeMasked or false }
	end
	for _, label in ipairs(labels or {}) do
		local _, _, flags = label.fs:GetFont()
		out.labels[#out.labels + 1] = { text = label.text, kind = label.kind, shown = label.shown == true,
			x = label.x, y = label.y, flags = flags, shadow = label.fs.GetShadowOffset and label.fs:GetShadowOffset() or nil }
	end
	out.zone = hover and { id = hover.zone.id, name = ZoneName(hover.zone), reach = hover.zone.reach } or nil
	out.lines = {}
	for i = 1, linesUsed do
		local t = lineTex[i]
		out.lines[i] = { t.x1, t.y1, t.x2, t.y2 }
	end
	return out
end

ns.OnSetting(function(key)
	if key:find('^globe') then Changed() end
end)
