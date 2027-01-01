-- Globe (Thread): the map and the portrait on a quest's page of the book (BookPage.lua).
--
-- The overview is the zone's own map, inked, round where the quest is done, with its ground shaded on it, the spots of what it
-- asks for, where you stand and where it is turned in; the portrait, what it asks you to slay or what drops it, in a gold ring.
local ADDON, ns = ...
if not ns.Book then return end
local G, Marks = ns.G, ns.Marks
local Guides = ns.Base.Guides
local min, max, abs, floor, pi = math.min, math.max, math.abs, math.floor, math.pi
local B = ns.Book
local Ask, Showing, Still, Word, ART, PLAIN, INK, INK_RED = B.Ask, B.Showing, B.Still, B.Word, B.ART, B.PLAIN, B.INK, B.INK_RED

local REACH = 0.004                   -- how near the globe goes to one of a quest's people
local ROUND_MASK = 'Interface\\CharacterFrame\\TempPortraitAlphaMask'
local MOST_SPOTS = 150                -- spots drawn on the overview at most
local AT_LEAST = 500                  -- yards the overview shows across at least
local SPIN = 0.5                      -- the portrait turns this fast (radians a second)
local BESIDE = { { 0, 0 }, { 1.05, 0 }, { -1.05, 0 }, { 0, 1.05 }, { 0, -1.05 } }      -- where a number lies, by its own size
local NEAREST, FURTHEST, STEP = 12, 0.25, 1.35      -- how near and how far the wheel goes, and by how much each time
local CLOSEST = 60                    -- yards across at the nearest
local ROUND = { 20, 50, 100, 200, 500, 1000, 2000, 5000, 10000 }
local AREA = { 0.12, 0.26, 0.58 }     -- a quest's area on the overview: the game's quest blue, as ink

---------------------------------------------------------------------------
-- The overview: the zone's map, inked, round where the quest is done
---------------------------------------------------------------------------
B.ov = { tiles = { {}, {}, {} }, fills = {}, lines = {}, dots = {}, nums = {} }      -- (tiles: the continent's, the zones round, the zone's)

local function Pool(pool, n, make)
	local t = pool[n]
	if not t then
		t = make()
		pool[n] = t
	end
	return t
end

local function HideFrom(pool, n)
	for i = n + 1, #pool do pool[i]:Hide() end
end

local DrawOverview

-- Where a quest is done, for its overview: the continent, its areas and spots in the world, the box round
-- them all (in yards: X east, Y south, as a map is drawn), and where it is turned in when that is near.
function B.Region(d)
	local shapes = ns.QuestAreaShapes and ns.QuestAreaShapes(d.id) or {}
	local map, areas, spots = nil, {}, {}
	-- (each by the number of what is asked that is done there)
	local first, many = nil, false
	for n, s in ipairs(shapes) do
		for _, a in ipairs(s.areas) do
			map = map or a.map
			if a.map == map then
				first = first or n
				many = many or n ~= first
				a.n = n
				areas[#areas + 1] = a
				for _, p in ipairs(a.spots) do spots[#spots + 1] = { p[1], p[2], n = n } end
			end
		end
	end
	local turnin = d.turnin
	if not map then
		-- (nothing left to do there: where it is turned in, or where the game says it is done)
		if turnin then
			map = turnin[1]
		elseif Guides and Guides.QuestPlace then
			local m, x, y = Guides.QuestPlace(d.id)
			if m then
				map = m
				spots[1] = { x, y }
			end
		end
	end
	if not map then return nil end
	local X0, Y0, X1, Y1 = math.huge, math.huge, -math.huge, -math.huge
	local function Take(wx, wy)
		local X, Y = -wy, -wx
		X0, Y0, X1, Y1 = min(X0, X), min(Y0, Y), max(X1, X), max(Y1, Y)
	end
	for _, a in ipairs(areas) do
		for _, o in ipairs(a.outline) do Take(o[1], o[2]) end
	end
	for _, p in ipairs(spots) do Take(p[1], p[2]) end
	if turnin and turnin[1] == map then
		-- (the turn-in is shown with them when it is near them)
		local near = X0 == math.huge or (abs(-turnin[3] - (X0 + X1) / 2) < 1500 and abs(-turnin[2] - (Y0 + Y1) / 2) < 1500)
		if near then Take(turnin[2], turnin[3]) else turnin = nil end
	else
		turnin = nil
	end
	if X0 == math.huge then return nil end
	return { map = map, many = many, areas = areas, spots = spots, turnin = turnin, X0 = X0, Y0 = Y0, X1 = X1, Y1 = Y1 }
end

-- The map nearer or further (the wheel), about the place pointed at; each quest's begins as all of it.
local function Zoom(f, by)
	local v, box = B.ov.view, B.ov.box
	if not (v and box) then return end
	local to = max(FURTHEST, min(NEAREST, v.k * (by > 0 and STEP or 1 / STEP)))
	local most = box.bw * v.k / CLOSEST               -- (no nearer than so many yards across)
	to = min(to, max(1, most))
	if to == v.k then return end
	local s, x, y = f:GetEffectiveScale(), GetCursorPosition()
	local u, t = (x / s - f:GetLeft()) / f:GetWidth(), (f:GetTop() - y / s) / f:GetHeight()
	if u < 0 or u > 1 or t < 0 or t > 1 then u, t = 0.5, 0.5 end
	local X, Y, k = box.X0 + u * box.bw, box.Y0 + t * box.bh, v.k / to
	v.cx, v.cy, v.k = X + (0.5 - u) * box.bw * k, Y + (0.5 - t) * box.bh * k, to
	DrawOverview(B.shown)
end

-- You on the map: an arrow the way you face; out of the picture, at its edge, pointing to where you are.
local function PutYou()
	local f, box, g = B.overview, B.ov.box, B.ov.region
	B.ov.you, B.ov.out = false, nil
	f.you:Hide()
	f.way:Hide()
	local px, py, here = Guides.Here()
	if not (g and box and px and here == g.map) then return end
	local w, h = f:GetWidth(), f:GetHeight()
	local x, y = (-py - box.X0) / box.bw * w, -(-px - box.Y0) / box.bh * h
	local inside = x >= 0 and x <= w and y <= 0 and y >= -h
	local t, size = inside and f.you or f.way, B.Room(inside and 16 or 14)
	t:SetSize(size, size)
	t:ClearAllPoints()
	if inside then
		local facing = ns.NumberOf(Ask(rawget(_G, 'GetPlayerFacing')))
		t:SetRotation(facing or 0)
		t:SetPoint('CENTER', f, 'TOPLEFT', x, y)
	else
		local dx, dy, in_ = x - w / 2, y + h / 2, size / 2 + 2
		local k = min((w / 2 - in_) / max(0.01, abs(dx)), (h / 2 - in_) / max(0.01, abs(dy)))
		t:SetRotation(math.atan2(dy, dx) - pi / 2)
		t:SetPoint('CENTER', f, 'TOPLEFT', w / 2 + dx * k, -h / 2 + dy * k)
		B.ov.out = true
	end
	t:Show()
	B.ov.you = inside
end

-- A scale: a round number of yards, no more than a third of the map's width; in the corner at the foot where nothing else is.
local function PutScale()
	local f, box = B.overview, B.ov.box
	for _, t in ipairs({ f.rule, f.yards, f.strip }) do Showing(t, box ~= nil) end
	if not box then return end
	local most, n = box.bw / 3, 10
	for _, one in ipairs(ROUND) do if one <= most then n = one end end
	f.yards:SetText(ns.Grouped(n) .. ' yards')
	local w, h = f:GetWidth(), f:GetHeight()
	local long = n / box.bw * w
	f.rule:SetWidth(long)
	local wide, high = max(long, ns.TextWide(f.yards)) + 18, B.Room(30)
	local left, right = 0, 0
	for _, at in ipairs(B.ov.taken) do
		if at[2] < high - h then
			if at[1] < wide then left = left + 1 elseif at[1] > w - wide then right = right + 1 end
		end
	end
	local side = left > right and 'RIGHT' or 'LEFT'
	local in_ = side == 'LEFT' and 6 or -6
	f.rule:ClearAllPoints()
	f.yards:ClearAllPoints()
	f.rule:SetPoint('BOTTOM' .. side, f, 'BOTTOM' .. side, in_, 5)
	f.yards:SetPoint('BOTTOM' .. side, f, 'BOTTOM' .. side, in_, 8)
	f.strip:ClearAllPoints()
	f.strip:SetPoint('BOTTOM' .. side, f, 'BOTTOM' .. side, 0, 0)
	f.strip:SetSize(wide - 6, 10 + B.Room(12))
end

-- The game's maps inked on a frame, their pictures cut to the box (yards: X0, Y0, bw, bh): the zone's own on top, the zones
-- round it under it where the box runs past its edge, and the continent's under all, where no zone's reaches. pools: three
-- lists its textures are kept in. Returns the zone's name (the continent's with none), and how many pictures.
function B.InkGround(f, pools, map, box)
	local w, h, X0, Y0, bw, bh = f:GetWidth(), f:GetHeight(), box.X0, box.Y0, box.bw, box.bh
	local name, tilesUsed = nil, 0
	for _, pool in ipairs(pools) do pool.used = 0 end
	local function Lay(z, layer)
		local zx0, zy0 = -z.wy0, -z.wx0                       -- (the zone's top left, as X, Y)
		local zxw, zyh = z.wy0 - z.wy1, z.wx0 - z.wx1         -- (and its size)
		local cols, rws = math.ceil(z.lw / z.tw), math.ceil(z.lh / z.th)
		local pool = pools[layer]
		for r = 0, rws - 1 do
			for c = 0, cols - 1 do
				local file = z.files[r * cols + c + 1]
				-- the tile's part of the map (pixels), and where that lies (yards)
				local px0, py0 = c * z.tw, r * z.th
				local px1, py1 = min(px0 + z.tw, z.lw), min(py0 + z.th, z.lh)
				local tx0, ty0 = zx0 + px0 / z.lw * zxw, zy0 + py0 / z.lh * zyh
				local tx1, ty1 = zx0 + px1 / z.lw * zxw, zy0 + py1 / z.lh * zyh
				local ix0, iy0, ix1, iy1 = max(tx0, X0), max(ty0, Y0), min(tx1, X0 + bw), min(ty1, Y0 + bh)
				if file and ix1 > ix0 and iy1 > iy0 then
					tilesUsed = tilesUsed + 1
					pool.used = pool.used + 1
					local t = Pool(pool, pool.used, function()
						local tex = f:CreateTexture(nil, 'BACKGROUND', nil, layer)
						if tex.SetDesaturated then tex:SetDesaturated(true) end
						return tex
					end)
					t:SetTexture(file)
					local function U(X) return (X - tx0) / (tx1 - tx0) * (px1 - px0) / z.tw end
					local function V(Y) return (Y - ty0) / (ty1 - ty0) * (py1 - py0) / z.th end
					t:SetTexCoord(U(ix0), U(ix1), V(iy0), V(iy1))
					t:ClearAllPoints()
					t:SetPoint('TOPLEFT', f, 'TOPLEFT', (ix0 - X0) / bw * w, -(iy0 - Y0) / bh * h)
					t:SetSize(max(1, (ix1 - ix0) / bw * w), max(1, (iy1 - iy0) / bh * h))
					t:SetVertexColor(0.92, 0.80, 0.62, 0.9)       -- (sepia: the map in ink on the page)
					t:Show()
				end
			end
		end
	end
	local function Covers(z)
		return -z.wy0 <= X0 and -z.wx0 <= Y0 and -z.wy1 >= X0 + bw and -z.wx1 >= Y0 + bh
	end
	local function Zone(X, Y)
		local at = Marks.Where(map, -Y, -X)
		local id = at and Marks.ZoneMapAt and (Marks.ZoneMapAt(at))
		local z = id and ns.FlatDescribe and ns.FlatDescribe(id)
		return z and z.map == map and z or nil, id
	end
	local z, id = Zone(X0 + bw / 2, Y0 + bh / 2)
	if z then name = z.name end
	if not (z and Covers(z)) then
		-- (the zones at the box's corners and the middles of its sides)
		local seen = { [id or false] = true }
		for _, at in ipairs({ { 0, 0 }, { 0.5, 0 }, { 1, 0 }, { 0, 0.5 }, { 1, 0.5 }, { 0, 1 }, { 0.5, 1 }, { 1, 1 } }) do
			local n, nid = Zone(X0 + at[1] * bw, Y0 + at[2] * bh)
			if n and not seen[nid] then
				seen[nid] = true
				Lay(n, 2)
			end
		end
		local whole = G.UiMap and G.UiMap(map)
		local c = whole and ns.FlatDescribe and ns.FlatDescribe(whole)
		if c and c.map == map then
			Lay(c, 1)
			name = name or c.name
		end
	end
	if z then Lay(z, 3) end
	for _, pool in ipairs(pools) do HideFrom(pool, pool.used) end
	return name, tilesUsed
end

DrawOverview = function(d)
	local f = B.overview
	local w, h = f:GetWidth(), f:GetHeight()
	local tilesUsed, fillsUsed, linesUsed, dotsUsed, numsUsed = 0, 0, 0, 0, 0
	local g = B.Region(d)
	-- (one of the things asked pointed at: the ground of the others steps back)
	local only = g and g.many and B.ov.only
	local function Dim(n) return only and n ~= only and 0.25 or 1 end
	B.ov.taken = {}                       -- (where something is written on it)
	B.ov.region, B.ov.zone, B.ov.you, B.ov.turnin, B.ov.box = g, nil, false, false, nil
	Showing(f.none, g == nil)
	f.turnin:Hide()
	if g then
		-- the box: a quarter more round them, at least AT_LEAST across, to the overview's shape
		local cx, cy = (g.X0 + g.X1) / 2, (g.Y0 + g.Y1) / 2
		local bw, bh = max(AT_LEAST, (g.X1 - g.X0) * 1.25), max(AT_LEAST * h / w, (g.Y1 - g.Y0) * 1.25)
		if bw / bh < w / h then bw = bh * w / h else bh = bw * h / w end
		-- (nearer or further than that, as it was left)
		local v = B.ov.view
		if not v or v.id ~= d.id then
			v = { id = d.id, k = 1 }
			B.ov.view = v
		end
		if v.k ~= 1 then
			cx, cy, bw, bh = v.cx, v.cy, bw / v.k, bh / v.k
		end
		local X0, Y0 = cx - bw / 2, cy - bh / 2
		local function At(wx, wy) return (-wy - X0) / bw * w, -(-wx - Y0) / bh * h end
		B.ov.box = { X0 = X0, Y0 = Y0, bw = bw, bh = bh }
		-- the maps under it, inked
		B.ov.zone, tilesUsed = B.InkGround(f, B.ov.tiles, g.map, B.ov.box)
		-- its areas: shaded, with a line round each
		for _, a in ipairs(g.areas) do
			local sx, sy = {}, {}
			for i, o in ipairs(a.outline) do sx[i], sy[i] = At(o[1], o[2]) end
			local mx, my = At(a.x, a.y)
			local fan = a.fan
			for k = 1, #fan, 3 do
				local i, j, l = fan[k], fan[k + 1], fan[k + 2]
				fillsUsed = fillsUsed + 1
				local t = Pool(B.ov.fills, fillsUsed, function()
					local tex = f:CreateTexture(nil, 'ARTWORK', nil, 1)
					tex:SetTexture(PLAIN)
					tex:SetAllPoints(f)
					return tex
				end)
				-- (its corners moved from the overview's own: upper left to the middle, then three of the outline)
				t:SetVertexOffset(1, mx, my)
				t:SetVertexOffset(2, sx[i], sy[i] + h)
				t:SetVertexOffset(4, sx[j] - w, sy[j] + h)
				t:SetVertexOffset(3, sx[l] - w, sy[l])
				t:SetVertexColor(AREA[1], AREA[2], AREA[3], (only == a.n and 0.34 or 0.22) * Dim(a.n))
				t:Show()
			end
			local n = #sx
			for i = 1, n do
				local k = i % n + 1
				linesUsed = linesUsed + 1
				local line = Pool(B.ov.lines, linesUsed, function()
					local l = f:CreateLine(nil, 'ARTWORK', nil, 2)
					l:SetThickness(1.6)
					return l
				end)
				line:SetColorTexture(AREA[1], AREA[2], AREA[3], 0.85 * Dim(a.n))
				line:SetStartPoint('TOPLEFT', f, sx[i], sy[i])
				line:SetEndPoint('TOPLEFT', f, sx[k], sy[k])
				line:Show()
			end
		end
		-- the spots of what it asks for
		for n, s in ipairs(g.spots) do
			if n > MOST_SPOTS then break end
			dotsUsed = dotsUsed + 1
			local t = Pool(B.ov.dots, dotsUsed, function()
				local tex = f:CreateTexture(nil, 'ARTWORK', nil, 3)
				tex:SetTexture(PLAIN)
				tex:SetSize(3, 3)
				return tex
			end)
			local x, y = At(s[1], s[2])
			t:ClearAllPoints()
			t:SetPoint('CENTER', f, 'TOPLEFT', x, y)
			t:SetVertexColor(INK[1], INK[2], INK[3], 0.9 * Dim(s.n))
			t:Show()
		end
		-- where it is turned in
		local function Put(region, wx, wy)
			local x, y = At(wx, wy)
			if x < 0 or x > w or y > 0 or y < -h then return false end
			region:ClearAllPoints()
			region:SetPoint('CENTER', f, 'TOPLEFT', x, y)
			region:Show()
			B.ov.taken[#B.ov.taken + 1] = { x, y }
			return true
		end
		if g.turnin then B.ov.turnin = Put(f.turnin, g.turnin[2], g.turnin[3]) end
		-- the number of what is asked there, where more than one thing is (beside
		-- its place where another lies there already; one where several of the same would lie close together)
		local put, apart = B.ov.taken, B.Room(15)
		for _, a in ipairs(g.many and g.areas or {}) do
			local x0, y0 = At(a.x, a.y)
			local x, y, free
			for _, off in ipairs(BESIDE) do
				x, y = x0 + off[1] * apart, y0 + off[2] * apart
				free = x > apart / 2 and x < w - apart / 2 and y < -apart / 2 and y > apart / 2 - h
				for _, at in ipairs(put) do free = free and ((at[1] - x) ^ 2 + (at[2] - y) ^ 2 > (at[3] == a.n and 9 or 1) * apart ^ 2) end
				if free then break end
			end
			if free then
				put[#put + 1] = { x, y, a.n }
				numsUsed = numsUsed + 1
				local m = Pool(B.ov.nums, numsUsed, function()
					local one = CreateFrame('Frame', nil, f)
					one.disc = one:CreateTexture(nil, 'ARTWORK')
					one.disc:SetTexture(ROUND_MASK)
					one.disc:SetVertexColor(0.95, 0.85, 0.62, 1)
					one.disc:SetAllPoints(one)
					one.text = one:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
					one.text:SetPoint('CENTER', one, 'CENTER', 0, 0)
					return one
				end)
				m:SetSize(apart, apart)
				m:SetPoint('CENTER', f, 'TOPLEFT', x, y)
				B.Font(m.text, 'GameFontNormalSmall', 'GameFontNormalSmall', 1.1)
				B.Ink(m.text, AREA)
				m.text:SetText(tostring(a.n))
				m:SetAlpha(only and only ~= a.n and 0.45 or 1)
				m:Show()
			end
		end
	end
	PutYou()
	PutScale()
	if not g then for _, pool in ipairs(B.ov.tiles) do HideFrom(pool, 0) end end
	HideFrom(B.ov.fills, fillsUsed)
	HideFrom(B.ov.lines, linesUsed)
	HideFrom(B.ov.dots, dotsUsed)
	HideFrom(B.ov.nums, numsUsed)
	B.ov.counts = { tiles = tilesUsed, fills = fillsUsed, lines = linesUsed, dots = dotsUsed, nums = numsUsed }
	f.caption:SetText(B.ov.zone or '')
end

---------------------------------------------------------------------------
-- The portrait of what to slay
---------------------------------------------------------------------------
local facing = 0

local function DrawPortrait(d)
	local f, t = B.portrait, d.target
	f.model:Hide()
	f.wait = nil
	if t and t.npc then
		if f.npc ~= t.npc then
			f.npc = t.npc
			Ask(f.model.ClearModel, f.model)
			Ask(f.model.SetCreature, f.model, t.npc)
			f.wait = 0
		end
		Ask(f.model.SetFacing, f.model, facing)
		f.model:Show()
	else
		f.npc = nil
	end
	-- (until the model is there, or where there is none: a picture of what is asked for)
	local icon = 'Interface\\Icons\\INV_Misc_QuestionMark'
	if t and t.item then
		local item = rawget(_G, 'C_Item')
		icon = Ask(rawget(_G, 'GetItemIcon'), t.item) or (type(item) == 'table' and Ask(item.GetItemIconByID, t.item)) or icon
	elseif t and t.npc then
		icon = 'Interface\\Icons\\Ability_DualWield'
	elseif t and t.object then
		icon = 'Interface\\Icons\\INV_Misc_Gear_01'
	end
	f.icon:SetTexture(icon)
	local loaded = t and t.npc and f.loaded == t.npc
	Showing(f.icon, t ~= nil and not loaded)
	local many = #(d.targets or {}) > 1
	f.name:SetText(t and (many and t.n .. '.  ' or '') .. (t.name or '') or '')
	for _, b in ipairs(f.ways) do b:SetShown(many) end
	f.press:SetShown(t ~= nil and (t.taker or t.kind ~= nil) and ns.LoreOpen ~= nil)
	local under = t and t.taker and 'takes it' or ''
	if t and t.low then
		under = (t.high and t.high ~= t.low) and ('%s %d-%d'):format(Word('LEVEL', 'Level'), t.low, t.high) or ('%s %d'):format(Word('LEVEL', 'Level'), t.low)
	end
	if t and t.item and t.itemName then
		under = (under ~= '' and under .. '\n' or '') .. (t.rate and ('Drops %s (%d%%)'):format(t.itemName, floor(t.rate + 0.5)) or ('Drops %s'):format(t.itemName))
	end
	f.under:SetText(under)
	-- (who takes it, and how far that is; where it is ready the line above says so already)
	local to = d.turnin
	local far, yards = nil, nil
	if to and not d.done then far, yards = ns.Away(to[1], to[2], to[3]) end
	local zone = to and not d.done and not yards and B.Elsewhere(to)
	f.turnin.short = to and 'Hand in to ' .. to.name or ''
	f.turnin.whole = f.turnin.short .. (yards and ', ' .. far or zone and ', ' .. zone or '')
	f.turnin:SetText(f.turnin.whole)
	f.taker:SetShown(to ~= nil)
	f:SetShown(t ~= nil)
end

-- The portrait of another of the things asked: that by its number, or the one so many on.
function B.Look(n, by)
	local d = B.shown
	local all = d and d.targets or {}
	local at
	for i, t in ipairs(all) do if t == d.target then at = i end end
	local to = nil
	if by and at then to = all[(at - 1 + by) % #all + 1] end
	for _, t in ipairs(by and {} or all) do if t.n == n then to = t end end
	if not to or to == d.target then return end
	d.target, B.look.n = to, to.n
	DrawPortrait(d)
end
-- What the portrait is of, or a line asks for, on its own page over the globe.
function B.OpenThing(t)
	local d = B.shown
	if not (d and t) then return end
	if t.taker then return B.portrait.taker:GetScript('OnClick')(B.portrait.taker) end
	if t.kind and ns.LoreOpen then B.Out(d, nil, function() ns.LoreOpen(t.kind, { t.id }, t.title) end) end
end

-- (a model whose creature the game had not loaded yet is there a moment later, or never: its picture stays)
local function PortraitFrame(elapsed)
	local f = B.portrait
	if B.chapter or not (f and f:IsShown() and f.model:IsShown()) then return end
	if not Still() then
		facing = (facing + elapsed * SPIN) % (2 * pi)
		Ask(f.model.SetFacing, f.model, facing)
	end
	if f.wait then
		f.wait = f.wait + elapsed
		local id = Ask(f.model.GetModelFileID, f.model)
		if type(id) == 'number' and id > 0 then
			f.loaded = f.npc
			f.icon:Hide()
			f.wait = nil
		elseif f.wait > 3 then
			f.wait = nil
		end
	end
end

-- The book shut for something of a quest's that is seen on the globe, which go() shows; the slip there leads back to its page.
function B.Out(d, p, go)
	local view = ns.ViewNow()
	B.CloseBook()
	go()
	if ns.QuestSlip then ns.QuestSlip(d.id, d.title, p or view.p, view) end
end

-- The overview and the portrait, on the right page.
-- The paper of a map on the page, with a line round it.
function B.MapPaper(f)
	if f.SetClipsChildren then f:SetClipsChildren(true) end
	f.paper = f:CreateTexture(nil, 'BACKGROUND', nil, 0)
	f.paper:SetAllPoints(f)
	f.paper:SetTexture(PLAIN)
	f.paper:SetVertexColor(0.55, 0.42, 0.25, 0.16)
	for i, side in ipairs({ { 'TOPLEFT', 'TOPRIGHT' }, { 'BOTTOMLEFT', 'BOTTOMRIGHT' }, { 'TOPLEFT', 'BOTTOMLEFT' }, { 'TOPRIGHT', 'BOTTOMRIGHT' } }) do
		local e = f:CreateTexture(nil, 'OVERLAY')
		e:SetTexture(PLAIN)
		e:SetVertexColor(INK[1], INK[2], INK[3], 0.85)
		e:SetPoint(side[1], f, side[1], 0, 0)
		e:SetPoint(side[2], f, side[2], 0, 0)
		if i <= 2 then e:SetHeight(1.5) else e:SetWidth(1.5) end
	end
end
function B.BuildMap()
	-- its overview
	B.overview = CreateFrame('Button', nil, B.right)
	if B.overview.RegisterForClicks then B.overview:RegisterForClicks('LeftButtonUp') end
	B.MapPaper(B.overview)
	B.overview.none = B.overview:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	B.overview.none:SetPoint('CENTER', B.overview, 'CENTER', 0, 0)
	B.overview.none:SetText('No map for this quest.')
	B.overview.turnin = B.overview:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
	B.overview.turnin:SetText('?')
	B.overview.you = B.overview:CreateTexture(nil, 'OVERLAY')
	B.overview.you:SetTexture('Interface\\AddOns\\' .. ADDON .. '\\Media\\mark_you')
	B.overview.way = B.overview:CreateTexture(nil, 'OVERLAY')
	B.overview.way:SetTexture('Interface\\AddOns\\' .. ADDON .. '\\Media\\mark_point')
	-- (its scale, in the corner, on a strip of plain paper)
	B.overview.strip = B.overview:CreateTexture(nil, 'ARTWORK', nil, 7)
	B.overview.strip:SetTexture(PLAIN)
	B.overview.strip:SetVertexColor(0.86, 0.72, 0.48, 0.85)
	B.overview.rule = B.overview:CreateTexture(nil, 'OVERLAY')
	B.overview.rule:SetTexture(PLAIN)
	B.overview.rule:SetVertexColor(INK[1], INK[2], INK[3], 0.9)
	B.overview.rule:SetHeight(2)
	B.overview.yards = B.overview:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	B.overview:EnableMouseWheel(true)
	B.overview:SetScript('OnMouseWheel', Zoom)
	B.overview.caption = B.right:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	B.overview.caption:SetPoint('TOPLEFT', B.overview, 'BOTTOMLEFT', 0, -3)
	B.overview:SetScript('OnClick', function() if B.shown and B.ov.region then B.ShowQuest(B.shown.id) end end)
	B.overview:SetScript('OnEnter', function(self)
		local lines = { 'The wheel brings it nearer and further.' }
		if B.ov.turnin then lines[2] = '|cffdb9e0d?|r  Where it is handed in' end
		if B.ov.out then lines[#lines + 1] = 'The arrow at its edge points to where you are.' end
		ns.Tip(self, 'ANCHOR_RIGHT', { name = B.ov.zone or 'Show On Globe', does = { 'close the quest log and show it on the globe' }, lines = lines })
	end)
	B.overview:SetScript('OnLeave', B.Leave)
	-- its portrait
	B.portrait = CreateFrame('Frame', nil, B.right)
	B.portrait.disc = B.portrait:CreateTexture(nil, 'BACKGROUND')
	B.portrait.disc:SetTexture(PLAIN)
	B.portrait.disc:SetVertexColor(0.25, 0.17, 0.10, 0.55)
	B.portrait.disc:SetPoint('TOP', B.portrait, 'TOP', 0, -4)
	B.portrait.icon = B.portrait:CreateTexture(nil, 'BORDER')
	B.portrait.icon:SetPoint('CENTER', B.portrait.disc, 'CENTER', 0, 0)
	if B.portrait.CreateMaskTexture then
		local mask = B.portrait:CreateMaskTexture()
		mask:SetTexture(ROUND_MASK)
		mask:SetAllPoints(B.portrait.disc)
		if B.portrait.disc.AddMaskTexture then B.portrait.disc:AddMaskTexture(mask) end
		-- (the icon's own: the disc's is larger than the icon, and leaves its corners square)
		local round = B.portrait:CreateMaskTexture()
		round:SetTexture(ROUND_MASK)
		round:SetAllPoints(B.portrait.icon)
		if B.portrait.icon.AddMaskTexture then B.portrait.icon:AddMaskTexture(round) end
	end
	B.portrait.model = CreateFrame('PlayerModel', nil, B.portrait)
	B.portrait.model:SetPoint('CENTER', B.portrait.disc, 'CENTER', 0, 0)
	local over = CreateFrame('Frame', nil, B.portrait)
	over:SetAllPoints(B.portrait)
	B.portrait.over = over
	over:SetFrameLevel((B.portrait.model:GetFrameLevel() or 1) + 2)
	B.portrait.ring = over:CreateTexture(nil, 'OVERLAY')
	B.portrait.ring:SetTexture(ART .. 'ring')
	B.portrait.ring:SetPoint('CENTER', B.portrait.disc, 'CENTER', 0, 0)
	B.portrait.name = over:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	B.portrait.name:SetPoint('TOP', B.portrait.ring, 'BOTTOM', 0, -1)
	B.portrait.name:SetJustifyH('CENTER')
	B.portrait.under = over:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	B.portrait.under:SetPoint('TOP', B.portrait.name, 'BOTTOM', 0, -1)
	B.portrait.under:SetJustifyH('CENTER')
	-- pressed, its page; an arrow at each side to the next thing asked
	local press = CreateFrame('Button', nil, over)
	press:SetPoint('TOPLEFT', B.portrait.ring, 'TOPLEFT', 0, 0)
	press:SetPoint('BOTTOMRIGHT', B.portrait.name, 'BOTTOMRIGHT', 0, -2)
	press:SetScript('OnClick', function() B.OpenThing(B.shown and B.shown.target) end)
	press:SetScript('OnEnter', function(self)
		local t = B.shown and B.shown.target
		if t then ns.Tip(self, 'ANCHOR_LEFT', { name = t.title or t.name, does = { t.taker and 'show it on the globe' or 'open its page: where it is, and who has it' } }) end
	end)
	press:SetScript('OnLeave', ns.TipOff)
	B.portrait.press = press
	B.portrait.ways = {}
	for i, by in ipairs({ -1, 1 }) do
		local b = CreateFrame('Button', nil, over)
		b:SetFrameLevel(press:GetFrameLevel() + 1)
		b:SetSize(24, 24)
		b:SetPoint('CENTER', B.portrait.ring, by < 0 and 'BOTTOMLEFT' or 'BOTTOMRIGHT', by * -3, 7)
		b.icon = b:CreateTexture(nil, 'ARTWORK')
		b.icon:SetTexture('Interface\\AddOns\\' .. ADDON .. '\\Media\\mark_point')
		b.icon:SetRotation(-by * pi / 2)
		b.icon:SetSize(18, 18)
		b.icon:SetPoint('CENTER', b, 'CENTER', 0, 0)
		b:SetScript('OnClick', function()
			B.Look(nil, by)
			ns.TableSound('paper')
		end)
		b:SetScript('OnEnter', function(self) ns.Tip(self, 'ANCHOR_TOP', { name = by > 0 and 'Next' or 'Before', does = { 'show the ' .. (by > 0 and 'next' or 'one before') .. ' of what it asks' } }) end)
		b:SetScript('OnLeave', ns.TipOff)
		B.portrait.ways[i] = b
	end
	B.portrait.turnin = B.right:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	B.portrait.turnin:SetJustifyH('RIGHT')
	-- (pressed, the book shuts and the globe turns to who takes it)
	local b = CreateFrame('Button', nil, B.right)
	b:SetAllPoints(B.portrait.turnin)
	b:SetScript('OnClick', function()
		local d = B.shown
		local p = d and d.turnin and Marks.Where(d.turnin[1], d.turnin[2], d.turnin[3])
		if p then B.Out(d, p, function() ns.GoToPlace({ name = d.turnin.name, kind = 'Takes A Quest', p = p, reach = REACH }, true) end) end
	end)
	b:SetScript('OnEnter', function(self)
		if B.shown and B.shown.turnin then ns.Tip(self, 'ANCHOR_TOP', { name = B.shown.turnin.name, what = 'Takes this quest', does = { 'show it on the globe' } }) end
	end)
	b:SetScript('OnLeave', ns.TipOff)
	B.portrait.taker = b
	ns.Reach(b, 4)
end

-- The portrait's ring so wide, with what lies in it and under it. (Its hole is three quarters of it across: the disc goes
-- under its gold, the model's square stays inside it.)
function B.RingSize(ring)
	local f = B.portrait
	if f.wide == ring then return end
	f.wide = ring
	f.ring:SetSize(ring, ring)
	f.disc:SetSize(ring * 0.8, ring * 0.8)
	f.icon:SetSize(ring * 0.55, ring * 0.55)
	f.model:SetSize(ring * 0.6, ring * 0.6)
	if B.depth.ring then
		B.depth.ring:SetSize(ring * 1.12, ring * 1.12)
		B.depth.well:SetSize(ring, ring)
	end
end

-- For the other parts of the book.
B.DrawOverview, B.DrawPortrait, B.PortraitFrame, B.PutYou = DrawOverview, DrawPortrait, PortraitFrame, PutYou
