-- Globe (Thread): the globe by one button of the mouse.
--
-- In the middle of the window's foot, off the map: Back (what a right-click does), further away and closer (what the
-- wheel does), and four arrows (what a drag does). A click goes a step; held, they go on. With keys or a gamepad in use
-- the foot says what their buttons do instead (Hints.lua). In a narrow window the arrows go first, then the wheel's.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.BarFoot) then return end
local G = ns.G

local floor = math.floor
local WIDE, HIGH, GAP, APART, SIDES = 34, 26, 4, 14, 10      -- points: a knob, between two, between two kinds, and clear of the foot's buttons
local WAIT = 0.25                     -- held this long (seconds) it goes on; let go of sooner it is a step
local ZOOM, TURN = 1.6, 0.3           -- a step: so much closer, and so much of the picture turned
local INK = { 0.20, 0.10, 0.03 }

-- Each: what it does (Globe.lua's names; nil: back), its kind, and how it is told.
local KNOBS = {
	{ id = 'back', kind = 1, name = 'Back', words = 'Steps out, or closes what was opened last.', far = 'As a right-click does.' },
	{ id = 'out', kind = 2, bars = 1, name = 'Further Away', words = 'Hold it to go on.', far = 'As the wheel does.' },
	{ id = 'in', kind = 2, bars = 2, name = 'Closer', words = 'Hold it to go on.', far = 'As the wheel does.' },
	{ id = 'left', kind = 3, x = -1, y = 0, name = 'Turn Left', words = 'Hold it to go on.', far = 'As dragging the globe does.' },
	{ id = 'up', kind = 3, x = 0, y = 1, name = 'Turn Up', words = 'Hold it to go on.', far = 'As dragging the globe does.' },
	{ id = 'down', kind = 3, x = 0, y = -1, name = 'Turn Down', words = 'Hold it to go on.', far = 'As dragging the globe does.' },
	{ id = 'right', kind = 3, x = 1, y = 0, name = 'Turn Right', words = 'Hold it to go on.', far = 'As dragging the globe does.' },
	{ id = 'help', kind = 4, name = 'Controls', words = 'Everything the mouse, the keys and a gamepad do on the globe.' },
}

local made
local pressed                         -- the knob held: { one, at (since when), on (it goes on) }
local laid = {}                       -- what they were last laid for: the window's width, its buttons at the left and right, Text Size

local function Let()
	if pressed and pressed.on then ns.GlobeSteer(pressed.one.id, false) end
	pressed = nil
end

local function Down(one)
	ns.TipOff()
	ns.GlobeByMouse()
	Let()
	pressed = { one = one, at = GetTime() }
	-- (a flat map has no steps: it goes from the first)
	if (one.kind == 2 or one.kind == 3) and ns.FlatOn and ns.FlatOn() then
		pressed.on = true
		ns.GlobeSteer(one.id, true)
	end
end

local function Up(one)
	local was = pressed
	Let()
	if not was or was.one ~= one or was.on then return end
	if one.id == 'help' then
		if ns.ControlsOn() then ns.ListStep('menu') else ns.ControlsOpen() end
	elseif one.id == 'back' then
		ns.GlobeBack()
	elseif one.kind == 2 then
		ns.GlobeZoom(one.id == 'in' and ZOOM or 1 / ZOOM)
	else
		local w, h = G.Size()
		local far = math.min(TURN * math.min(w, h * 1.4), 0.7 * G.look.r)
		local p = G.Under(one.x * far, one.y * far - G.Lift())
		if p then G.GlideTo(p, G.look.r) end
	end
end

local function Make()
	made = {}
	local window = G.Frames()
	for i, one in ipairs(KNOBS) do
		local b = CreateFrame('Button', nil, window, 'UIPanelButtonTemplate')
		b.one = one
		b:SetText(one.kind == 1 and one.name or one.id == 'help' and '?' or '')
		b:SetScript('OnMouseDown', function(self, button) if button == 'LeftButton' and self:IsEnabled() then Down(one) end end)
		b:SetScript('OnMouseUp', function(_, button) if button == 'LeftButton' then ns.Try('the globe', Up, one) end end)
		b:SetScript('OnHide', Let)
		b:SetScript('OnEnter', function(self) ns.Tip(self, 'ANCHOR_TOP', { name = one.name, lines = one.words, far = one.far }) end)
		b:SetScript('OnLeave', ns.TipOff)
		ns.GlobeFit(b, 'tab')
		if one.bars then
			for n = 1, one.bars do
				local bar = b:CreateTexture(nil, 'OVERLAY')
				bar:SetColorTexture(INK[1], INK[2], INK[3], 1)
				bar:SetPoint('CENTER', b, 'CENTER', 0, 0)
				bar:SetSize(n == 1 and 13 or 3, n == 1 and 3 or 13)
			end
		elseif one.x then
			-- (a pointed roof of bars, each narrower than the one under it, turned its way)
			for n = 0, 5 do
				local bar, wide = b:CreateTexture(nil, 'OVERLAY'), 2 + n * 2.4
				local up = 5 - n * 2
				bar:SetColorTexture(INK[1], INK[2], INK[3], 1)
				bar:SetSize(one.x ~= 0 and 2.2 or wide, one.x ~= 0 and wide or 2.2)
				bar:SetPoint('CENTER', b, 'CENTER', one.x * up, one.y * up)
			end
		end
		b:Hide()
		made[i] = b
	end
end

local function Lay()
	local window = G.Frames()
	local left, right = ns.BarFoot()
	local across, scale = window:GetWidth(), ns.TextScale()
	if across == laid[1] and left == laid[2] and right == laid[3] and scale == laid[4] then return end
	laid[1], laid[2], laid[3], laid[4] = across, left, right, scale
	local room = across - left - right - 2 * SIDES
	local back = ns.ButtonWide(made[1], 58, 20)
	local need = { back, 2 * WIDE + GAP + APART, 4 * WIDE + 3 * GAP + APART, WIDE + APART }
	local kinds, wide = 0, 0
	while kinds < 4 and wide + need[kinds + 1] <= room do
		kinds = kinds + 1
		wide = wide + need[kinds]
	end
	local x = floor((left + across - right - wide) / 2)
	for i, b in ipairs(made) do
		local on = b.one.kind <= kinds
		if on then
			if i > 1 then x = x + (b.one.kind ~= made[i - 1].one.kind and APART or GAP) end
			local w = i == 1 and back or WIDE
			b:SetSize(w, HIGH)
			b:ClearAllPoints()
			b:SetPoint('LEFT', window, 'BOTTOMLEFT', x, ns.FOOT / 2)
			x = x + w
		end
		b.fitted = on
	end
end

ns.GlobeOn('frame', function()
	if not made then Make() end
	local on = not ns.HintsOn() and not (ns.PhotoOn and ns.PhotoOn())
	if on then Lay() end
	for i, b in ipairs(made) do
		local there = on and b.fitted or false
		if b:IsShown() ~= there then b:SetShown(there) end
		if there and i <= 2 then
			-- (nothing to go back from, and no further out)
			local can = i == 1 and ns.BackSays(false) ~= nil or i == 2 and not (G.Whole() and not (ns.GlobeCovered and ns.GlobeCovered()))
			if b.can ~= can then
				b.can = can
				b:SetEnabled(can)
				b:SetAlpha(can and 1 or 0.45)
			end
		end
	end
	if pressed and pressed.one.kind > 1 and not pressed.on and GetTime() - pressed.at >= WAIT then
		pressed.on = true
		ns.GlobeSteer(pressed.one.id, true)
	end
end)
ns.GlobeOn('hide', Let)

-- For the checks outside the game.
function ns.KnobsState()
	local out = {}
	for _, b in ipairs(made or {}) do out[b.one.id] = b end
	return out
end
