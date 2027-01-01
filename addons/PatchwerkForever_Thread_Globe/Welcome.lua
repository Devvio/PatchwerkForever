-- Globe (Thread): the first opening.
--
-- The first time the globe is opened, a small panel says the five things that work it: turn, zoom, go to a
-- zone, step back out, ask what a mark is. Each is ticked as it is done, by mouse, keys or gamepad, and in
-- the words of whichever is being used. With the last one ticked the panel goes by itself; its close button
-- sends it away at once. It is shown once for the account, never opens over a fight, and nothing waits for it.
-- Tools > How To Use The Globe brings it back. Under the five is a button for Easy To Read (Easy.lua).
--
-- With all five done it makes one offer: to open the globe with the map key (the setting The Map Key Opens
-- The Globe).
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.GlobePanel) then return end
local G, Marks = ns.G, ns.Marks

local abs, max, floor, ceil = math.abs, math.max, math.floor, math.ceil
local PAD, TICK, GAP = 9, 13, 2      -- points, at Text Size 100
local GONE, OFFER = 4, 25             -- seconds it stays once all is ticked; and with the offer under it
local FADE = 0.6
local TURNED, ZOOMED = 0.12, 0.25     -- how far the globe is turned (radians) or zoomed (parts) to count

-- Each: what is done, and how: by mouse, by key (nil where no key is bound), by gamepad.
local STEPS = {
	{ id = 'turn', mouse = 'Drag to turn the globe.', pad = 'Turn the globe with the left stick.', key = 'LEFT', by = 'Turn the globe with %s.', own = 'Turn the globe with the arrow keys.' },
	{ id = 'zoom', mouse = 'Zoom with the mouse wheel.', pad = 'Zoom with the right stick.', key = 'IN', by = 'Zoom in with %s.', own = 'Zoom with %s and %s.', too = 'OUT' },
	{ id = 'go', mouse = 'Click a zone to go to it.', button = 'PAD1', pad = 'Go to the zone at the middle with %s.', key = 'FIT', by = 'Go to the zone at the middle with %s.' },
	{ id = 'back', mouse = 'Right-click to step back out.', button = 'PAD2', pad = 'Step back out with %s.', key = 'BACK', by = 'Step back out with %s.' },
	{ id = 'mark', mouse = 'Point at a mark to see what it is.', button = 'PAD3', pad = 'Go to the next mark with %s.', key = 'NEXT', by = 'Go to the next mark with %s.' },
}
local MORE = 'Go To finds any place or quest.\nShow turns anything on or off.\nThe ? at the foot has all controls.'

local panel
local on, done, left = false, {}, 0   -- shown; what was done; how many are left
local goneAt                          -- when the last was ticked
local how = 'mouse'
local laid                            -- what it was last laid out for
local was = {}                        -- the globe as it was at the last frame

local function Words(step)
	if how == 'pad' then return step.button and step.pad:format(ns.PadName(step.button)) or step.pad end
	if how == 'keys' and step.own and not ns.BindingName('PATCHWERKFOREVER_GLOBE_' .. step.key) then
		return step.own:format(ns.GlobeKeyName(step.key), step.too and ns.GlobeKeyName(step.too))
	end
	local key = how == 'keys' and ns.GlobeKeyName(step.key)
	return key and step.by:format(key) or step.mouse
end

local function MapKeyText()
	local key = ns.BindingName('TOGGLEWORLDMAP')
	return ('Open It With My Map Key%s'):format(key and (' (' .. key .. ')') or '')
end

local function Hide()
	on = false
	if panel then panel:Hide() end
	ns.GlobePanelsPlace()
end

local function Panel()
	if panel then return panel end
	panel = ns.StonePanel(8, Hide)
	ns.GlobePanel(panel, 'welcome', { side = 'left', rank = 2, name = 'How To Use The Globe',
		corner = function(w, h, vw, vh) return 10 + w / 2, vh - 34 - h / 2 end })
	panel.title:SetText('How To Use The Globe')
	panel.rows = {}
	for i = 1, #STEPS do
		local row = {}
		row.box = panel:CreateTexture(nil, 'ARTWORK')
		row.box:SetTexture('Interface\\Buttons\\UI-CheckBox-Up')
		row.tick = panel:CreateTexture(nil, 'OVERLAY')
		row.tick:SetTexture('Interface\\Buttons\\UI-CheckBox-Check')
		row.tick:SetAllPoints(row.box)
		row.text = panel:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		row.text:SetJustifyH('LEFT')
		ns.PanelWords(row.text, 'line', 'stone')
		panel.rows[i] = row
	end
	panel.more = panel:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	panel.more:SetJustifyH('LEFT')
	ns.PanelWords(panel.more, 'small', 'stone')
	local key = CreateFrame('Button', nil, panel, 'UIPanelButtonTemplate')
	key:SetScript('OnClick', function()
		ns.Set('globeMapKey', true)
		Hide()
	end)
	ns.GlobeFit(key, 'tab')
	panel.key = key
	local easy = CreateFrame('Button', nil, panel, 'UIPanelButtonTemplate')
	easy:SetScript('OnClick', function() ns.EasyFlip() laid = nil end)
	easy:SetScript('OnEnter', function(self) ns.Tip(self, 'ANCHOR_TOP', { name = 'Easy To Read', lines = ns.EASY }) end)
	easy:SetScript('OnLeave', ns.TipOff)
	ns.GlobeFit(easy, 'tab')
	panel.easy = easy
	return panel
end

local function Shown(row, on, ticked)
	for _, part in ipairs({ row.box, row.text }) do if on then part:Show() else part:Hide() end end
	if not (on and ticked) then row.tick:Hide() else row.tick:Show() end
end

local function Lay()
	local p = Panel()
	local s = ns.TextScale()
	local offer = left == 0 and not ns.Get('globeMapKey')
	local y, wide = PAD + ceil(ns.TextHigh(p.title)) + 6, ns.TextWide(p.title) + 26
	p.offer = offer
	p.title:ClearAllPoints()
	p.title:SetPoint('TOPLEFT', p, 'TOPLEFT', PAD, -PAD)
	local tick = floor(TICK * s + 0.5)
	for i, step in ipairs(STEPS) do
		local row = p.rows[i]
		row.text:SetText(Words(step))
		row.text:SetAlpha(done[step.id] and 0.6 or 1)
		local high = max(tick, ceil(ns.TextHigh(row.text)))
		Shown(row, not offer, done[step.id])
		row.box:SetSize(tick + 6, tick + 6)       -- (the game's box has a margin round it)
		row.box:ClearAllPoints()
		row.box:SetPoint('CENTER', p, 'TOPLEFT', PAD + tick / 2, -(y + high / 2))
		row.text:ClearAllPoints()
		row.text:SetPoint('LEFT', p, 'TOPLEFT', PAD + tick + 6, -(y + high / 2))
		if not offer then
			wide = max(wide, tick + 6 + ns.TextWide(row.text))
			y = y + high + GAP
		end
	end
	p.more:SetText(offer and 'That is all you need. Open the globe\nin place of the world map from now on?' or left == 0 and 'That is all you need.' or how == 'pad' and 'The D-pad opens all the rest.' or how == 'keys' and ns.GlobeKeyName('MENU') and ns.GlobeKeyName('MENU') .. ' opens all the rest.' or MORE)
	p.more:ClearAllPoints()
	p.more:SetPoint('TOPLEFT', p, 'TOPLEFT', PAD, -(y + 3))
	wide = max(wide, ns.TextWide(p.more))
	y = y + 3 + ceil(ns.TextHigh(p.more))
	p.key:SetShown(offer)
	p.easy:SetShown(not offer)
	if not offer then
		p.easy:SetText(ns.EasyWords())
		p.easy:SetSize(ns.ButtonWide(p.easy, 130, 24), 24)
		p.easy:ClearAllPoints()
		p.easy:SetPoint('TOPLEFT', p, 'TOPLEFT', PAD, -(y + 8))
		wide = max(wide, p.easy:GetWidth())
		y = y + 34
	end
	if offer then
		p.key:SetText(MapKeyText())
		p.key:SetSize(max(190, floor(wide)), 24)
		p.key:ClearAllPoints()
		p.key:SetPoint('TOP', p, 'TOP', 0, -(y + 8))
		y = y + 32
	end
	p:SetSize(floor(max(wide, 190) + 2 * PAD), y + PAD)
end

local function Show()
	on, done, left, goneAt, laid, was = true, {}, #STEPS, nil, nil, {}
	how = 'mouse'
	Panel():SetAlpha(1)
	panel:Show()
	G.Changed()
end

local function Tick(id)
	if not on or done[id] then return end
	done[id] = true
	left = left - 1
	laid = nil
	if left == 0 then goneAt = GetTime() end
end

ns.GlobeOn('show', function()
	local kept = ns.Kept()
	if kept.welcomed or InCombatLockdown() then return end
	kept.welcomed, kept.news = true, kept.news or ns.NewsOf      -- (all is new to them: News.lua has nothing to say)
	Show()
end)
ns.GlobeOn('hide', function() if on then Hide() end end)
ns.GlobeOn('tools', function(root) root:CreateButton('How To Use The Globe', function() Show() end) end)

ns.GlobeOn('press', function(button, x, y)
	if not on then return false end
	if button ~= 'RightButton' then
		local p = G.Under(x, y)
		if p and select(2, G.ZoneAt(p)) then Tick('go') end
	end
	return false
end)

ns.WelcomeTick = Tick                  -- (Step Out: Globe.lua)

ns.GlobeOn('frame', function()
	if not on then return end
	local look, now = G.look, GetTime()
	-- (a turn or a zoom of yours: not the globe's own way to a place)
	local gliding = G.Gliding()
	if was.r and not gliding then
		was.turned = (was.turned or 0) + abs(look.lon - was.lon) + abs(look.lat - was.lat)
		was.zoomed = (was.zoomed or 0) + abs(math.log(look.r / was.r))
		if was.turned > TURNED then Tick('turn') end
		if was.zoomed > ZOOMED then Tick('zoom') end
	end
	was.lat, was.lon, was.r = look.lat, look.lon, look.r
	local hot = not done.mark and Marks.Hot()
	if hot and hot.name then Tick('mark') end
	-- (in the words of what is being used)
	local using = ns.Using()
	if using ~= how then how, laid = using, nil end
	if not laid then
		laid = true
		Lay()
		ns.GlobePanelsPlace()
	end
	if goneAt then
		local over = now - goneAt - (panel.offer and OFFER or GONE)
		if over >= FADE or (over > 0 and ns.Still()) then Hide() elseif over > 0 then panel:SetAlpha(1 - over / FADE) end
	end
end)

ns.OnSetting(function(key) if key == 'globeTextSize' or key == 'globeMapKey' then laid = nil end end)

-- For the checks outside the game.
function ns.WelcomeState()
	return { shown = on, left = left, done = done, how = how, panel = panel, high = panel and panel:GetHeight() }
end
ns.Welcome = Show
function ns.WelcomeDone() for _, step in ipairs(STEPS) do Tick(step.id) end end
