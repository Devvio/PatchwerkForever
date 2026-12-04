-- Globe (Thread): the legend of the night's lights.
--
-- With Night Lights Legend (on as it comes), a small panel in the picture's lower right says what the
-- lights on the night side stand for: a dot in each colour that is lit this night, with what it is. While
-- the lights are the quests' (Quest Lights At Night), a line under them says what a light's size and
-- brightness mean. It is there only while a light is in the picture (the night in view, zoomed out), and
-- not in photo mode. It takes no clicks: what is under it is still pointed at.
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
local WIDE, ROW, PAD, HEAD, HINT_HIGH = 204, 15, 9, 20, 28

local panel
local shownKey                        -- what the panel lists now
local state = { shown = false, rows = {}, hint = false }

local function Panel()
	if panel then return panel end
	local _, view = G.Frames()
	panel = CreateFrame('Frame', nil, view)
	panel:SetPoint('BOTTOMRIGHT', view, 'BOTTOMRIGHT', -10, 10)
	panel:SetFrameLevel(view:GetFrameLevel() + 6)
	if panel.EnableMouse then panel:EnableMouse(false) end
	-- (dark, so that the colours are read as light, with an ink line round it)
	local edge = panel:CreateTexture(nil, 'BACKGROUND')
	edge:SetAllPoints(panel)
	edge:SetColorTexture(0.62, 0.48, 0.26, 0.85)
	local back = panel:CreateTexture(nil, 'BORDER')
	back:SetPoint('TOPLEFT', panel, 'TOPLEFT', 1, -1)
	back:SetPoint('BOTTOMRIGHT', panel, 'BOTTOMRIGHT', -1, 1)
	back:SetColorTexture(0.09, 0.06, 0.03, 0.88)
	panel.title = panel:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	ns.GlobeText(panel.title, 'Fonts\\MORPHEUS.TTF', 14, 'plain', 13)
	panel.title:SetTextColor(1, 0.88, 0.62)
	panel.title:SetPoint('TOPLEFT', panel, 'TOPLEFT', PAD, -PAD + 2)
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
	row.dot:SetSize(18, 18)
	if row.dot.SetBlendMode then row.dot:SetBlendMode('ADD') end
	row.text = panel:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	ns.GlobeText(row.text, 'Fonts\\FRIZQT__.TTF', 10, 'plain')
	row.text:SetTextColor(0.94, 0.90, 0.80)
	row.text:SetJustifyH('LEFT')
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
	shownKey = key
	local n, hint = 0, false
	state.rows = {}
	for _, kind in ipairs(ROWS) do
		if lit[kind[1]] then
			n = n + 1
			local row = Row(n)
			local look = Lights.looks[kind[1]]
			local y = -(PAD + HEAD + (n - 1) * ROW)
			row.dot:ClearAllPoints()
			row.dot:SetPoint('CENTER', p, 'TOPLEFT', PAD + 7, y - ROW / 2 + 1)
			row.dot:SetVertexColor(look.tint[1], look.tint[2], look.tint[3], 1)
			row.dot:Show()
			row.text:ClearAllPoints()
			row.text:SetPoint('LEFT', p, 'TOPLEFT', PAD + 20, y - ROW / 2 + 1)
			row.text:SetText(kind[2])
			row.text:Show()
			state.rows[n] = kind[2]
			hint = hint or OF_QUESTS[kind[1]] or false
		end
	end
	for i = n + 1, #p.rows do
		p.rows[i].dot:Hide()
		p.rows[i].text:Hide()
	end
	local high = PAD + HEAD + n * ROW + PAD - 2
	if hint then
		p.hint:ClearAllPoints()
		p.hint:SetPoint('TOPLEFT', p, 'TOPLEFT', PAD, -(PAD + HEAD + n * ROW + 4))
		p.hint:SetWidth(WIDE - 2 * PAD)
		p.hint:Show()
		high = high + HINT_HIGH
	else
		p.hint:Hide()
	end
	state.hint = hint
	p:SetSize(WIDE, high)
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
	state.shown = true
	if not panel:IsShown() then panel:Show() end
end)

ns.GlobeOn('hide', Hide)
ns.OnSetting(function(key)
	if key == 'globeLegend' then G.Changed() end
end)

-- For the checks outside the game.
function ns.LegendState() return state end
