-- Globe (Thread): the houses, on the globe itself.
--
-- The painted map has no houses: as close as the globe goes, a town on it was bare land. So from about where a house can be
-- told from a stain, the rooms of every building (Rooms.lua) are drawn on the land in ink, coming up as you zoom in. Past the
-- globe's closest the same houses are on the ground's own map (Inside.lua), as large and in the same place.
--
-- With Minimap Pictures there is nothing to draw: the game's pictures of the ground have the houses' roofs on them. Not on
-- land under the fog, which lies over them. A whole town built as one (a city) is left out: it has a map of its own.
--
-- What it costs: three places a house in the picture; its rooms are laid by those, as so small a piece of the globe is flat.
local _, ns = ...
if not (ns.linked and ns.ROOMS and ns.InsideMapOf) then return end
local G, Marks = ns.G, ns.Marks
local VIEW, SEEN, half = G.VIEW, G.SEEN, G.VIEW / 2
local min, max, abs, floor = math.min, math.max, math.abs, math.floor

local PER = 7                         -- numbers a picture in a model's list (Rooms.lua)
local FROM, FULL = VIEW * 16, VIEW * 30      -- the globe's radius (points) they come up between
local LEAST = 7                       -- points: a house, and a third of it a room, smaller than this is not drawn
local MOST = 260                      -- rooms drawn at once: past that the houses nearest the middle have them
local STEP = 100                      -- yards from a house's middle to the two places its lie is taken from
local UNDER = 0.45                    -- how much of that a cave's rooms have, which lie under the land
local INK = { 1, 0.85, 0.62, 0.85 }   -- (Inside.lua's `ink`, without its own colours)

local lands                           -- { list = { place, p, north, west }, ... } by land, made when first needed
local function Make()
	lands = {}
	local number = 0
	for id in pairs(G.continents) do
		local mp = ns.InsideMapOf(id)
		local list = {}
		for _, place in ipairs(mp and mp.list or {}) do
			if not place.town then
				number = number + 1
				list[#list + 1] = { key = number * 4096, place = place, p = Marks.Where(id, place.mn, place.mw), north = Marks.Where(id, place.mn + STEP, place.mw), west = Marks.Where(id, place.mn, place.mw + STEP) }
			end
		end
		lands[#lands + 1] = list
	end
end

-- A room keeps its texture while it is in the picture (rooms, by house and number); the rest are spare.
local rooms, spare, used, made, pass, alphaNow = {}, {}, 0, 0, 0, 0
local function Texture()
	local t = table.remove(spare)
	if t then return t end
	made = made + 1
	local _, _, canvas = G.Frames()
	t = canvas:CreateTexture(nil, 'ARTWORK')
	t:SetDrawLayer('ARTWORK', 1)      -- (over the land, under the fog)
	if t.SetSnapToPixelGrid then
		t:SetSnapToPixelGrid(false)
		t:SetTexelSnappingBias(0)
	end
	t:SetPoint('TOPLEFT', canvas, 'TOPLEFT', 0, 0)
	t:SetSize(VIEW, VIEW)
	t:SetBlendMode('BLEND')
	if t.SetDesaturated then t:SetDesaturated(true) end
	return t
end

-- A house's rooms, its middle seen at x, y; a step of a yard north is (nx, ny) points, west (wx, wy).
local function House(one, x, y, nx, ny, wx, wy, scale)
	local place = one.place
	local m = place.model
	local alpha = place.kind and place.kind ~= 'tower' and place.kind ~= 'crypt' and alphaNow * UNDER or alphaNow
	for i = 0, m.n - 1 do
		local at = i * PER
		local w, h = m[at + 4], m[at + 5]
		if max(w, h) * place.scale * scale >= LEAST / 3 and used < MOST then
			used = used + 1
			local key = one.key + i
			local t = rooms[key]
			if not t then
				t = Texture()
				rooms[key] = t
				t:SetTexture(m[at + 1])
				t:Show()
				t.globeAlpha = nil
			end
			t.globePass = pass
			if t.globeAlpha ~= alpha then
				t.globeAlpha = alpha
				t:SetVertexColor(INK[1], INK[2], INK[3], INK[4] * alpha)
			end
			-- (its lower left corner from the house's middle, then along its width and up its height: yards north, west)
			local c, s = place.c, place.s
			local n0, w0 = place.n + c * m[at + 2] - s * m[at + 3] - place.mn, place.w + s * m[at + 2] + c * m[at + 3] - place.mw
			local x2, y2 = x + n0 * nx + w0 * wx, y + n0 * ny + w0 * wy
			local ax, ay = w * (c * nx + s * wx), w * (c * ny + s * wy)
			local bx, by = h * (-s * nx + c * wx), h * (-s * ny + c * wy)
			t:SetVertexOffset(1, x2 + bx + half, y2 + by - half)
			t:SetVertexOffset(2, x2 + half, y2 + half)
			t:SetVertexOffset(3, x2 + ax + bx - half, y2 + ay + by - half)
			t:SetVertexOffset(4, x2 + ax - half, y2 + ay + half)
		end
	end
end

local near = {}
local function Nearest(a, b) return a.far < b.far end
ns.GlobeOn('paint', function(r)
	if used == 0 and r < FROM then return end
	used, pass = 0, pass + 1
	alphaNow = not (ns.FlatOn and ns.FlatOn()) and ns.Get('globeStyle') ~= 'minimap' and G.Smooth(FROM, FULL, r) or 0
	if alphaNow > 0 then
		if not lands then Make() end
		local right, low, high = G.Edges()
		local basis, k = G.Basis(), r * G.EYE / (G.EYE - 1) / G.RW
		local cos = 1 - ((right + high - low) / r) ^ 2             -- (further round the globe than this is out of the picture)
		local count = 0
		for _, list in ipairs(lands) do
			for _, one in ipairs(list) do
				local reach = one.place.reach * k
				if 2 * reach >= LEAST and G.Dot(one.p, basis) > cos then
					local x, y = G.Seen(one.p, r)
					if abs(x) < right + reach and y > low - reach and y < high + reach then
						count = count + 1
						local n = near[count]
						if not n then
							n = {}
							near[count] = n
						end
						n.one, n.x, n.y, n.far = one, x, y, x * x + y * y
					end
				end
			end
		end
		for i = count + 1, #near do near[i] = nil end
		table.sort(near, Nearest)
		for _, n in ipairs(near) do
			if used >= MOST then break end
			local nx, ny = G.Seen(n.one.north, r)
			local wx, wy = G.Seen(n.one.west, r)
			House(n.one, n.x, n.y, (nx - n.x) / STEP, (ny - n.y) / STEP, (wx - n.x) / STEP, (wy - n.y) / STEP, k)
		end
	end
	for key, t in pairs(rooms) do
		if t.globePass ~= pass then
			t:Hide()
			rooms[key] = nil
			spare[#spare + 1] = t
		end
	end
end)

-- For the checks outside the game.
function ns.HousesState(quads)
	local out = { used = used, made = made, alpha = alphaNow, quads = quads and {} or nil }
	for _, t in pairs(quads and rooms or {}) do
		local q = {}
		for i = 1, 4 do
			local x, y = t:GetVertexOffset(i)
			q[i] = { x + (i <= 2 and -half or half), y + (i % 2 == 1 and half or -half) }
		end
		out.quads[#out.quads + 1] = q
	end
	return out
end
