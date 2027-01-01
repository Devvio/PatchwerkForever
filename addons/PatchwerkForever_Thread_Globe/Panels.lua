-- Globe (Thread): the small panels in the picture that have a home on the board and can be moved.
--
-- The night lights' legend, the level colors' key and the dock board each used to lie in a corner of the
-- picture. With the board there, a corner holds a scene, and a panel in it covers that scene. So each has a
-- home on the board: the plain field of a side, between that side's two scenes.
--
--   home         the panels of a side that are shown lie in its field one under the other, in their order,
--                the lot in the field's middle. One that is wider than the field, or that makes the lot
--                higher than the field, lies in its old corner instead (the last in order first).
--   no board     with no scenes laid (a narrow window, zoomed in, a flat map), each lies in its old corner.
--   moved        a panel is dragged to anywhere in the picture and stays there: its middle is kept as parts
--                of the picture's width and height, for every character. A right-click puts it back.
--
-- ns.GlobePanel(frame, id, how) takes a panel in: `how.side` is 'left' or 'right', `how.rank` its order in
-- that side's field, `how.corner(w, h, vw, vh)` gives the middle of its old place (points from the
-- picture's left and top), `how.name` heads its tooltip. A panel shows, hides and sizes itself as before,
-- and calls ns.GlobePanelsPlace() when it has: every panel shown is then put where it belongs.
local ADDON, ns = ...
if not (ns.linked and ns.G) then return end
local G = ns.G
local max, min, abs = math.max, math.min, math.abs

local GAP, ENDS = 8, 2                -- between two panels in a field, and from a field's ends (the scenes' pictures end in a margin)

local panels, byId = {}, {}
local drag                            -- the panel being dragged: { p, px, py, x0, y0, x, y }

-- The pointer, in points from the screen's lower left.
local function Pointer()
	local _, view = G.Frames()
	local x, y = GetCursorPosition()
	local s = view:GetEffectiveScale()
	return x / s, y / s
end

-- Where a panel was dragged to (the parts of the picture's width and height its middle is at), or nothing.
local function Kept(p)
	local all = ns.Kept().panelAt
	local at = type(all) == 'table' and all[p.id]
	if type(at) == 'table' and tonumber(at[1]) and tonumber(at[2]) then return at end
	return nil
end

-- The plain field of a side of the board, between its two scenes: its middle across, its top, its foot
-- (points from the picture's left and top) and how wide it is. Nothing while the scenes are not laid.
local ends = {}                       -- the scenes a side's field lies between, by side: { upper, lower }
local function Field(side)
	local scenes = ns.SceneSpot and ns.TABLE and ns.TABLE.scenes
	if not scenes then return nil end
	local of = ends[side]
	if not of then
		of = {}
		local l = side == 'left' and 'L' or 'R'
		for name, scene in pairs(scenes) do
			if scene.corner == 'T' .. l then of[1] = name elseif scene.corner == 'B' .. l then of[2] = name end
		end
		ends[side] = of
	end
	local upper, lower = of[1], of[2]
	if not (upper and lower) then return nil end
	local x, top, wide, laid = ns.SceneSpot(upper, 0.5, 1)
	local _, foot, _, laidToo = ns.SceneSpot(lower, 0.5, 0)
	if not (laid and laidToo) then return nil end
	return x, top, foot, wide
end

-- The same for what lies in a field when no panel does (Telltales.lua): nothing while one is at home there, or
-- was dragged onto it.
function ns.BoardField(side)
	local x, top, foot, wide = Field(side)
	if not x then return nil end
	for _, p in ipairs(panels) do
		if p.frame:IsShown() and p.x then
			local w, h = (p.frame:GetWidth() or 0) / 2, (p.frame:GetHeight() or 0) / 2
			if abs(p.x - x) < w + wide / 2 and p.y - h < foot and p.y + h > top then return nil end
		end
	end
	return x, top, foot, wide
end

-- Where each panel that is at home lies on the board: the middle of each, by panel. One that is not in
-- this list lies in its old corner.
local function Homes()
	local at = {}
	for _, side in ipairs({ 'left', 'right' }) do
		local x, top, foot, wide = Field(side)
		if x then
			local lot, high = {}, 0
			for _, p in ipairs(panels) do
				if p.side == side and p.frame:IsShown() and not Kept(p) and not (drag and drag.p == p)
					and (p.frame:GetWidth() or 0) <= wide then
					lot[#lot + 1] = p
					high = high + (p.frame:GetHeight() or 0) + (#lot > 1 and GAP or 0)
				end
			end
			while #lot > 0 and high > foot - top - 2 * ENDS do
				local p = table.remove(lot)
				high = high - (p.frame:GetHeight() or 0) - (#lot > 0 and GAP or 0)
			end
			local y = (top + foot) / 2 - high / 2
			for _, p in ipairs(lot) do
				local h = p.frame:GetHeight() or 0
				at[p] = { x, y + h / 2 }
				y = y + h + GAP
			end
		end
	end
	return at
end

-- Every panel shown put where it belongs now: where it is being dragged, where it was dragged to, at its
-- home on the board, or in its old corner; and wholly in the picture.
local lay = 0                         -- how the panels lay when they were last placed, as one number
function ns.GlobePanelsPlace()
	local _, view = G.Frames()
	if not view then return end
	local vw, vh = G.Size()
	local homes
	local photo, now = ns.PhotoOn and ns.PhotoOn() or false, 0
	for i, p in ipairs(panels) do
		-- (none is in a photo)
		if photo or p.unseen then
			p.unseen = photo
			p.frame:SetAlpha(photo and 0 or 1)
		end
		if p.frame:IsShown() then
			local w, h = p.frame:GetWidth() or 0, p.frame:GetHeight() or 0
			local kept = Kept(p)
			local x, y
			p.home = false
			if drag and drag.p == p then
				x, y = drag.x, drag.y
			elseif kept then
				x, y = kept[1] * vw, kept[2] * vh
			else
				homes = homes or Homes()
				if homes[p] then
					x, y = homes[p][1], homes[p][2]
					p.home = true
				else
					x, y = p.corner(w, h, vw, vh)
				end
			end
			x = max(w / 2, min(vw - w / 2, x))
			y = max(h / 2, min(vh - h / 2, y))
			p.moved = kept and true or false
			if x ~= p.x or y ~= p.y then
				p.x, p.y = x, y
				p.frame:ClearAllPoints()
				p.frame:SetPoint('CENTER', view, 'TOPLEFT', x, -y)
			end
			now = now + i * 1e6 + math.floor(x) * 3 + math.floor(y) * 5 + math.floor(w) * 7 + math.floor(h) * 11
		end
	end
	-- (one came, went or grew: the names on the map keep off it, so the map is drawn once more)
	if now ~= lay and not drag then
		lay = now
		G.Changed()
	end
end

-- A panel of dark stone in the picture, with its title and a close button: { title, close }.
function ns.StonePanel(above, onClose)
	local _, view = G.Frames()
	local panel = CreateFrame('Frame', nil, view)
	panel:SetFrameLevel(view:GetFrameLevel() + above)
	panel:EnableMouse(true)
	local back = panel:CreateTexture(nil, 'BACKGROUND')
	back:SetAllPoints(panel)
	back:SetColorTexture(0.09, 0.06, 0.03, 0.92)
	ns.GlobeFit(panel, 'panel', { hide = { back }, corner = 14 })
	panel.title = panel:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	panel.title:SetJustifyH('LEFT')
	ns.PanelWords(panel.title, 'title', 'stone')
	local close = CreateFrame('Button', nil, panel, 'UIPanelCloseButton')
	close:SetSize(24, 24)
	ns.Reach(close, 4)
	close:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', 2, 2)
	close:SetScript('OnClick', onClose)
	ns.GlobeFit(close, 'knob')
	panel.close = close
	panel:Hide()
	return panel
end

-- A line of a list on such a panel. how: 'lit' (chosen by keys or a gamepad: a gold bar at its left and a gold line
-- over and under it, so it is told by its shape and not by its shade alone), 'over' (under the pointer) or nil.
function ns.RowLit(row, how)
	if not row.light then
		if not how then return end
		row.light = row:CreateTexture(nil, 'BACKGROUND', nil, 2)
		row.light:SetAllPoints(row)
		row.light:SetColorTexture(1, 0.82, 0.3, 0.08)
		row.marks = {}
		for i, at in ipairs({ { 'TOPRIGHT', 'TOPLEFT' }, { 'TOPLEFT', 'TOPRIGHT' }, { 'BOTTOMLEFT', 'BOTTOMRIGHT' } }) do
			local t = row:CreateTexture(nil, 'ARTWORK')
			t:SetColorTexture(1, 0.82, 0.3, 1)
			t:SetPoint(at[1], row, i == 1 and 'TOPLEFT' or at[1], i == 1 and -1 or 0, 0)
			if i == 1 then
				t:SetPoint('BOTTOMRIGHT', row, 'BOTTOMLEFT', -1, 0)
				t:SetWidth(4)
			else
				t:SetPoint(at[2], row, at[2], 0, 0)
				t:SetHeight(1)
			end
			row.marks[i] = t
		end
	end
	row.light:SetShown(how ~= nil)
	row.light:SetAlpha(how == 'lit' and 1 or 0.7)
	for _, t in ipairs(row.marks) do t:SetShown(how == 'lit') end
end

-- How far down a long list you are: a rail at its right with a gold piece on it, as long as the part of the list
-- that is there. Clicked over or under the piece it goes a page back or on (by): there may be no wheel.
function ns.Rail(panel, by)
	local rail = CreateFrame('Button', nil, panel)
	rail:SetWidth(10)
	rail:SetFrameLevel(panel:GetFrameLevel() + 4)
	ns.Reach(rail, 7)
	local groove = rail:CreateTexture(nil, 'BACKGROUND')
	groove:SetPoint('TOP', rail, 'TOP', 0, 0)
	groove:SetPoint('BOTTOM', rail, 'BOTTOM', 0, 0)
	groove:SetWidth(2)
	groove:SetColorTexture(0.42, 0.38, 0.42, 0.7)
	local piece = rail:CreateTexture(nil, 'ARTWORK')
	-- (slender and a quiet gold, so that the list is read and not it; bright and broad under the pointer)
	local function Quiet(on)
		piece:SetWidth(on and 4 or 8)
		if on then piece:SetColorTexture(0.80, 0.66, 0.36, 1) else piece:SetColorTexture(1, 0.82, 0.3, 1) end
		rail.quiet = on
	end
	Quiet(true)
	rail:SetScript('OnClick', function(self)
		local _, y = GetCursorPosition()
		local top = self:GetTop() or 0
		by(y / self:GetEffectiveScale() < top - self.at - self.long / 2 and 1 or -1)
	end)
	rail:SetScript('OnEnter', function(self)
		Quiet(false)
		ns.Tip(self, 'ANCHOR_RIGHT', { name = self.words, does = { 'a page back or on' } })
	end)
	rail:SetScript('OnLeave', function()
		Quiet(true)
		ns.TipOff()
	end)
	-- lines from `from` on, `rows` of `all`, on a rail this high; gives that in words (or none: all are there)
	function rail:Say(from, rows, all, high)
		if rows >= all then self:Hide() return nil end
		self:SetHeight(high)
		self.long = math.max(14, high * rows / all)
		self.at = (high - self.long) * (from - 1) / (all - rows)
		self.words = ('%d to %d of %d'):format(from, from + rows - 1, all)
		piece:SetHeight(self.long)
		self.piece = piece
		piece:SetPoint('TOP', self, 'TOP', 0, -self.at)
		self:Show()
		return self.words
	end
	rail:Hide()
	return rail
end

-- Each of the panels in the picture, there or not.
function ns.EachPanel(fn) for _, p in ipairs(panels) do fn(p.frame) end end

function ns.GlobePanel(frame, id, how)
	local p = { frame = frame, id = id, side = how.side, rank = how.rank or 1, corner = how.corner, name = how.name }
	panels[#panels + 1] = p
	byId[id] = p
	table.sort(panels, function(a, b) return a.rank < b.rank end)
	if frame.EnableMouse then frame:EnableMouse(true) end
	frame:SetScript('OnMouseDown', function(_, button)
		if button ~= 'LeftButton' or not p.x then return end
		local px, py = Pointer()
		drag = { p = p, px = px, py = py, x0 = p.x, y0 = p.y, x = p.x, y = p.y }
	end)
	frame:SetScript('OnMouseUp', function(_, button)
		if button == 'RightButton' then
			drag = nil
			local all = ns.Kept().panelAt
			if type(all) == 'table' then all[id] = nil end
			return ns.GlobePanelsPlace()
		end
		local was = drag
		drag = nil
		if was and was.p == p and abs(was.x - was.x0) + abs(was.y - was.y0) > 2 then
			local vw, vh = G.Size()
			local kept = ns.Kept()
			if type(kept.panelAt) ~= 'table' then kept.panelAt = {} end
			kept.panelAt[id] = { p.x / vw, p.y / vh }
		end
		ns.GlobePanelsPlace()
	end)
	frame:SetScript('OnEnter', function(self)
		if not drag then ns.Tip(self, 'ANCHOR_TOP', { name = p.name, does = { drag = 'move it', right = 'put it back' } }) end
	end)
	frame:SetScript('OnLeave', ns.TipOff)
	frame:SetScript('OnHide', function()
		if drag and drag.p == p then drag = nil end
		p.x, p.y = nil, nil                          -- (set again when it is next shown)
	end)
	-- (1.10.0 kept the legend's place under a name of its own)
	local kept = ns.Kept()
	if id == 'legend' and type(kept.legendAt) == 'table' then
		if type(kept.panelAt) ~= 'table' then kept.panelAt = {} end
		kept.panelAt.legend = kept.panelAt.legend or kept.legendAt
		kept.legendAt = nil
	end
	return p
end

-- Dragged: its middle follows the pointer.
ns.GlobeOn('frame', function()
	if not drag then return end
	local px, py = Pointer()
	drag.x, drag.y = drag.x0 + (px - drag.px), drag.y0 - (py - drag.py)
	ns.GlobePanelsPlace()
end)
-- (the board comes and goes, the picture changes its size, and a panel beside this one is shown or hidden)
ns.GlobeOn('paint', ns.GlobePanelsPlace)

-- For the checks outside the game: a panel's middle, whether it was dragged there, whether it is at its
-- home on the board; and a side's field.
function ns.GlobePanelState(id)
	local p = byId[id]
	if not p then return nil end
	return { x = p.x, y = p.y, moved = p.moved or false, home = p.home or false, shown = p.frame:IsShown() and true or false,
		wide = p.frame:GetWidth(), high = p.frame:GetHeight(), frame = p.frame }
end
function ns.GlobePanelField(side) return Field(side) end
