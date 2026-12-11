-- Globe (Thread): the legend of the night's lights.
--
-- With Night Lights Legend (on as it comes), a small panel in the picture says what the lights on the
-- night side stand for: a dot in each colour that is lit this night, with what it is. While the lights are
-- the quests' (Quest Lights At Night), a line under them says what a light's size and brightness mean. It
-- is there only while a light is in the picture (the night in view, zoomed out), and not in photo mode.
--   Where it lies: on the board's right side, in the plain field between its two scenes, while the board
-- is there and it fits between them; else in the picture's lower right corner. It is dragged to anywhere
-- in the picture, and stays there (kept as parts of the picture's width and height, for every character);
-- a right-click puts it back. Its close button turns Night Lights Legend off.
--   The panel is as wide and as high as its text is at the Text Size set: every line is measured, and the
-- panel laid out again when the size changes. (At a fixed size, larger text ran out of it at the right
-- and below.)
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks and ns.NightLights) then return end
local G, Marks = ns.G, ns.Marks
local Lights = ns.NightLights

-- The kinds of light, in the order they are listed, and what each is called.
local ROWS = {
	{ 'quest', 'Quests' }, { 'group', 'Group, dungeon and raid quests' }, { 'pvp', 'PvP quests' },
	{ 'own', 'Class and profession quests' },
	{ 'city', 'Cities' }, { 'town', 'Towns' }, { 'lamp', 'Flight points and docks' },
	{ 'fire', 'Lava and fire' }, { 'fel', 'Fel fire' }, { 'arcane', 'Magic' }, { 'dream', 'Emerald Dream portals' },
}
local OF_QUESTS = { quest = true, group = true, pvp = true, own = true }
local HINT = 'Wider: more quests left there.\nBrighter: more you can take now.'
local WIDE, ROW, PAD, DOT = 204, 15, 9, 18     -- (as wide and a row as high at least; the dot of a row, at Text Size 100)
local max, min, floor, ceil = math.max, math.min, math.floor, math.ceil

local CLOSE = 18                      -- its close button's size
local abs = math.abs

local panel
local shownKey                        -- what the panel lists now
local drag                            -- being dragged: where the pointer and the panel's middle were at the press, and where the middle is now
local state = { shown = false, rows = {}, hint = false, wide = 0, high = 0, row = 0 }

-- The pointer, in points from the screen's lower left.
local function Pointer()
	local _, view = G.Frames()
	local x, y = GetCursorPosition()
	local s = view:GetEffectiveScale()
	return x / s, y / s
end

-- Where its middle lies when it has not been dragged anywhere (points from the picture's left and top):
-- between the two scenes of the board's right side, or in the lower right corner.
local function Home(w, h)
	local vw, vh = G.Size()
	local scenes = ns.SceneSpot and ns.TABLE and ns.TABLE.scenes
	local upper, lower
	for name, scene in pairs(scenes or {}) do
		if scene.corner == 'TR' then upper = name elseif scene.corner == 'BR' then lower = name end
	end
	if upper and lower then
		local x, top, _, laid = ns.SceneSpot(upper, 0.5, 1)
		local _, foot, _, laidToo = ns.SceneSpot(lower, 0.5, 0)
		if laid and laidToo and foot - top >= h then return x, (top + foot) / 2 end
	end
	return vw - 10 - w / 2, vh - 10 - h / 2
end

-- The panel put where it belongs now: where it is being dragged, where it was dragged to, or at home; and
-- wholly in the picture.
local function Place()
	if not panel then return end
	local _, view = G.Frames()
	local vw, vh = G.Size()
	local w, h = state.wide, state.high
	local kept = ns.Kept().legendAt
	local x, y
	if drag then
		x, y = drag.x, drag.y
	elseif type(kept) == 'table' and tonumber(kept[1]) and tonumber(kept[2]) then
		x, y = kept[1] * vw, kept[2] * vh
	else
		x, y = Home(w, h)
	end
	x = max(w / 2, min(vw - w / 2, x))
	y = max(h / 2, min(vh - h / 2, y))
	state.moved = type(kept) == 'table'
	if x == state.x and y == state.y then return end
	state.x, state.y = x, y
	panel:ClearAllPoints()
	panel:SetPoint('CENTER', view, 'TOPLEFT', x, -y)
end
local WideOf, HighOf = ns.TextWide, ns.TextHigh     -- (a text measured as it stands: Globe.lua)

local function Panel()
	if panel then return panel end
	local _, view = G.Frames()
	panel = CreateFrame('Frame', nil, view)
	panel:SetPoint('BOTTOMRIGHT', view, 'BOTTOMRIGHT', -10, 10)
	panel:SetFrameLevel(view:GetFrameLevel() + 6)
	-- dragged to where it is wanted; a right-click puts it back
	if panel.EnableMouse then panel:EnableMouse(true) end
	panel:SetScript('OnMouseDown', function(_, button)
		if button ~= 'LeftButton' or not state.x then return end
		local px, py = Pointer()
		drag = { px = px, py = py, x0 = state.x, y0 = state.y, x = state.x, y = state.y }
	end)
	panel:SetScript('OnMouseUp', function(_, button)
		if button == 'RightButton' then
			drag, ns.Kept().legendAt = nil, nil
			return Place()
		end
		local was = drag
		drag = nil
		if was and abs(was.x - was.x0) + abs(was.y - was.y0) > 2 then
			local vw, vh = G.Size()
			ns.Kept().legendAt = { state.x / vw, state.y / vh }
		end
		Place()
	end)
	panel:SetScript('OnEnter', function(self)
		local tip = rawget(_G, 'GameTooltip')
		if type(tip) ~= 'table' or drag then return end
		tip:SetOwner(self, 'ANCHOR_TOP')
		tip:SetText('Night Lights', 1, 0.82, 0)
		if tip.AddLine then
			tip:AddLine('Drag to move it.', 1, 1, 1, true)
			tip:AddLine('Right-click to put it back.', 1, 1, 1, true)
		end
		tip:Show()
	end)
	panel:SetScript('OnLeave', function()
		local tip = rawget(_G, 'GameTooltip')
		if type(tip) == 'table' then tip:Hide() end
	end)
	panel:SetScript('OnHide', function() drag = nil end)
	local close = CreateFrame('Button', nil, panel, 'UIPanelCloseButton')
	close:SetSize(CLOSE, CLOSE)
	close:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', 1, 1)
	close:SetScript('OnClick', function()
		ns.Set('globeLegend', false)
		ns.Print('Night Lights Legend is off. To turn it on again, click Show, then Night Lights Legend.')
	end)
	ns.GlobeFit(close, 'knob')
	-- (dark, so that the colours are read as light, with an ink line round it)
	local edge = panel:CreateTexture(nil, 'BACKGROUND')
	edge:SetAllPoints(panel)
	edge:SetColorTexture(0.62, 0.48, 0.26, 0.85)
	local back = panel:CreateTexture(nil, 'BORDER')
	back:SetPoint('TOPLEFT', panel, 'TOPLEFT', 1, -1)
	back:SetPoint('BOTTOMRIGHT', panel, 'BOTTOMRIGHT', -1, 1)
	back:SetColorTexture(0.09, 0.06, 0.03, 0.88)
	ns.GlobeFit(panel, 'panel', { hide = { edge, back }, corner = 14 })
	panel.title = panel:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	ns.GlobeText(panel.title, 'Fonts\\MORPHEUS.TTF', 14, 'plain', 13)
	panel.title:SetTextColor(1, 0.88, 0.62)
	panel.title:SetPoint('TOPLEFT', panel, 'TOPLEFT', PAD, -PAD)
	panel.title:SetText('Night Lights')
	panel.hint = panel:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
	ns.GlobeText(panel.hint, 'Fonts\\FRIZQT__.TTF', 9, 'plain')
	panel.hint:SetTextColor(0.80, 0.74, 0.62)
	panel.hint:SetJustifyH('LEFT')
	panel.hint:SetText(HINT)
	panel.rows = {}
	return panel
end

local function Row(i)
	local row = panel.rows[i]
	if row then return row end
	row = {}
	row.dot = panel:CreateTexture(nil, 'ARTWORK')
	row.dot:SetTexture(Lights.lamp)
	if row.dot.SetBlendMode then row.dot:SetBlendMode('ADD') end
	row.text = panel:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	ns.GlobeText(row.text, 'Fonts\\FRIZQT__.TTF', 10, 'plain')
	row.text:SetTextColor(0.94, 0.90, 0.80)
	row.text:SetJustifyH('LEFT')
	if row.text.SetWordWrap then row.text:SetWordWrap(false) end
	panel.rows[i] = row
	return row
end

local function Hide()
	state.shown = false
	if panel and panel:IsShown() then panel:Hide() end
end

-- The panel laid out for these kinds (the ROWS that are lit).
local function Lay(lit, key)
	local p = Panel()
	local _, view = G.Frames()
	shownKey = key
	local n, hint = 0, false
	state.rows = {}
	-- (the rows' words first: how wide the widest is and how high a row says how large all else is)
	local widest, tall = 0, 0
	for _, kind in ipairs(ROWS) do
		if lit[kind[1]] then
			n = n + 1
			local row = Row(n)
			if row.text.SetWidth then row.text:SetWidth(2000) end      -- (measured whole, not as it was cut before)
			row.text:SetText(kind[2])
			local look = Lights.looks[kind[1]]
			row.dot:SetVertexColor(look.tint[1], look.tint[2], look.tint[3], 1)
			widest = max(widest, WideOf(row.text, kind[2]))
			tall = max(tall, HighOf(row.text, kind[2]))
			state.rows[n] = kind[2]
			hint = hint or OF_QUESTS[kind[1]] or false
		end
	end
	local scale = max(1, ns.TextScale())
	local step, dot = max(ROW, floor(tall + 4.5)), floor(DOT * scale + 0.5)
	local left = PAD + dot + 2                     -- (where the words begin: past the dot)
	local head = floor(HighOf(p.title, 'Night Lights') + 5.5)
	-- (no wider than the picture: a row too long for that is cut short, and the hint takes more lines)
	local most = max(WIDE, (view:GetWidth() or 600) - 20)
	local wide = min(most, max(WIDE, ceil(left + widest + PAD + 2), ceil(WideOf(p.title, 'Night Lights') + 2 * PAD + 2 + CLOSE)))
	for i = 1, n do
		local row = p.rows[i]
		local y = -(PAD + head + (i - 1) * step + step / 2) + 1
		row.dot:SetSize(dot, dot)
		row.dot:ClearAllPoints()
		row.dot:SetPoint('CENTER', p, 'TOPLEFT', PAD + dot / 2 - 2, y)
		row.dot:Show()
		row.text:ClearAllPoints()
		row.text:SetPoint('LEFT', p, 'TOPLEFT', left, y)
		if row.text.SetWidth then row.text:SetWidth(wide - left - PAD) end
		row.text:Show()
	end
	for i = n + 1, #p.rows do
		p.rows[i].dot:Hide()
		p.rows[i].text:Hide()
	end
	local high = PAD + head + n * step + PAD - 2
	if hint then
		p.hint:ClearAllPoints()
		p.hint:SetPoint('TOPLEFT', p, 'TOPLEFT', PAD, -(PAD + head + n * step + 4))
		p.hint:SetWidth(wide - 2 * PAD)
		p.hint:Show()
		high = high + 4 + ceil(HighOf(p.hint, HINT, wide - 2 * PAD))
	else
		p.hint:Hide()
	end
	state.hint = hint
	state.wide, state.high, state.row = wide, high, step
	p:SetSize(wide, high)
	Place()
end

ns.GlobeOn('paint', function()
	if not ns.Get('globeLegend') or (ns.PhotoOn and ns.PhotoOn()) then return Hide() end
	-- (there while a light is in the picture; it lists every kind lit this night, so that it does not
	-- change line by line as the globe is turned)
	local any = false
	for _, m in ipairs(Marks.Shown()) do
		if m.source == 'lamps' then
			any = true
			break
		end
	end
	local lit = Lights.lit
	if not (any and lit) then return Hide() end
	local parts = {}
	for _, kind in ipairs(ROWS) do
		if lit[kind[1]] then parts[#parts + 1] = kind[1] end
	end
	local key = table.concat(parts, ',')
	if key == '' then return Hide() end
	if key ~= shownKey then Lay(lit, key) end
	Place()                                        -- (the board comes and goes, and the picture changes its size)
	state.shown = true
	if not panel:IsShown() then panel:Show() end
end)

-- Dragged: its middle follows the pointer.
ns.GlobeOn('frame', function()
	if not drag then return end
	local px, py = Pointer()
	drag.x, drag.y = drag.x0 + (px - drag.px), drag.y0 - (py - drag.py)
	Place()
end)

ns.GlobeOn('hide', Hide)
ns.OnSetting(function(key)
	if key == 'globeLegend' then
		G.Changed()
	elseif key == 'globeTextSize' then
		shownKey = nil                             -- (laid out again at the next drawing, by the new size)
		G.Changed()
	end
end)

-- For the checks outside the game.
function ns.LegendState() return state end
-- The panel itself (the checks drag it).
function ns.LegendPanel() return panel end
