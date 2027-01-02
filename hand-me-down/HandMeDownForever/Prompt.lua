-- Hand-me-down: the small prompt.
--
-- "Your Bard's Tunic would suit Mira", with what the note will say beneath it, an Offer button, a button
-- to keep the piece for good, and one to let it pass. It goes away by itself: after a while, when the
-- person walks off, or when a fight starts. Drag it anywhere.
--
-- An addon may not change your target by itself, so the Offer button is one of the game's own secure
-- buttons: your press makes them your target, and then the gift is made (Give.lua). Such a button cannot
-- be touched during a fight, which is why the prompt is gone before one starts.
local ADDON, ns = ...

local STAYS = 25              -- seconds it stays
local LOST = 5                -- seconds after the person is out of sight
local TRADE = 2

local prompt, offerButton
local now                     -- what it shows: { who =, item =, at =, seen =, test = }

local function Place()
	local pos = ns.DB().pos
	prompt:ClearAllPoints()
	if pos then
		prompt:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
	else
		prompt:SetPoint('TOP', UIParent, 'TOP', 0, -170)
	end
end

local function Hide()
	now = nil
	if not prompt or InCombatLockdown() then return end
	prompt:Hide()
	offerButton:SetAttribute('type', nil)
	offerButton:SetAttribute('unit', nil)
	offerButton:SetAttribute('macrotext', nil)
end
ns.PromptHide = Hide

function ns.PromptUp() return now ~= nil end

local function Button(text, width, tip)
	local b = CreateFrame('Button', nil, prompt, 'UIPanelButtonTemplate')
	b:SetSize(width, 20)
	b:SetText(text)
	b:SetScript('OnEnter', function(self)
		GameTooltip:SetOwner(self, 'ANCHOR_BOTTOM')
		GameTooltip:SetText(tip, 1, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:SetScript('OnLeave', function() GameTooltip:Hide() end)
	return b
end

-- After the game has made them your target.
local function Pressed()
	local one = now
	if not one then return end
	if one.test then
		ns.Print('this is only an example. The note would read: ' .. ns.Note(one.item))
		return Hide()
	end
	if ns.Offer(one.who, one.item) then Hide() end
end

-- Keeps the button pointed at the person, and says when they are near enough.
local function Aim()
	local one = now
	if not one or one.test then return end
	local unit, stays = ns.UnitOf(one.who.guid)
	local time = GetTime()
	if unit then one.seen = time end
	if time - one.at > STAYS or (time - one.seen > LOST and not one.loose) then return Hide() end
	if unit and stays then
		one.loose = nil
		if one.unit ~= unit then
			one.unit = unit
			offerButton:SetAttribute('type', 'target')
			offerButton:SetAttribute('unit', unit)
			offerButton:SetAttribute('macrotext', nil)
		end
	elseif one.unit ~= 'name' and one.who.whole then
		-- only the mouse has found them: no lasting way to point at them but their name
		one.unit, one.loose = 'name', true
		offerButton:SetAttribute('type', 'macro')
		offerButton:SetAttribute('unit', nil)
		offerButton:SetAttribute('macrotext', '/targetexact ' .. one.who.whole)
	end
	local near = not (unit and stays) or ns.Near(unit, TRADE)
	if one.near ~= near then
		one.near = near
		offerButton:SetEnabled(near)
		offerButton:SetText(near and 'Offer' or 'Step closer')
	end
end

local function Make()
	prompt = CreateFrame('Frame', 'HandMeDownForeverPrompt', UIParent, 'BackdropTemplate')
	prompt:SetSize(330, 64)
	prompt:SetFrameStrata('MEDIUM')
	prompt:SetBackdrop({ bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
		tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	prompt:SetBackdropColor(0.07, 0.05, 0.03, 0.88)
	prompt:SetBackdropBorderColor(0.6, 0.45, 0.2, 0.9)
	prompt:SetMovable(true)
	prompt:SetClampedToScreen(true)
	prompt:EnableMouse(true)
	prompt:RegisterForDrag('LeftButton')
	prompt:SetScript('OnDragStart', function(self) if not InCombatLockdown() then self:StartMoving() end end)
	prompt:SetScript('OnDragStop', function(self)
		self:StopMovingOrSizing()
		local point, _, other, x, y = self:GetPoint(1)
		ns.DB().pos = { point, other, x, y }
	end)
	prompt:Hide()

	local holder = CreateFrame('Frame', nil, prompt)
	holder:SetSize(40, 40)
	holder:SetPoint('LEFT', 10, 0)
	holder:EnableMouse(true)
	holder:SetScript('OnEnter', function(self)
		if not (now and now.item) then return end
		GameTooltip:SetOwner(self, 'ANCHOR_BOTTOMLEFT')
		GameTooltip:SetHyperlink(now.item.link)
		GameTooltip:Show()
	end)
	holder:SetScript('OnLeave', function() GameTooltip:Hide() end)
	prompt.icon = holder:CreateTexture(nil, 'ARTWORK')
	prompt.icon:SetAllPoints()
	prompt.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

	prompt.title = prompt:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	prompt.title:SetPoint('TOPLEFT', 58, -8)
	prompt.title:SetWidth(262)
	prompt.title:SetJustifyH('LEFT')
	prompt.title:SetWordWrap(false)
	prompt.line = prompt:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	prompt.line:SetPoint('TOPLEFT', prompt.title, 'BOTTOMLEFT', 0, -2)
	prompt.line:SetWidth(262)
	prompt.line:SetJustifyH('LEFT')
	prompt.line:SetWordWrap(false)

	offerButton = CreateFrame('Button', 'HandMeDownForeverOffer', prompt, 'SecureActionButtonTemplate, UIPanelButtonTemplate')
	offerButton:SetSize(100, 20)
	offerButton:SetPoint('BOTTOMLEFT', 56, 7)
	offerButton:SetText('Offer')
	offerButton:RegisterForClicks('LeftButtonUp')
	offerButton:SetAttribute('useOnKeyDown', false)
	offerButton:SetScript('PostClick', function() ns.Try('the offer', Pressed) end)

	prompt.keep = Button('Keep it', 70, 'Never offer this item to anyone. /hmd undoes it.')
	prompt.keep:SetPoint('LEFT', offerButton, 'RIGHT', 4, 0)
	prompt.keep:SetScript('OnClick', function()
		if now and not now.test then
			ns.DB().kept[now.item.id] = true
			ns.Print(now.item.link .. ' is kept, and will not be offered. /hmd undoes it.')
			if ns.WindowRefresh then ns.WindowRefresh() end
		end
		Hide()
	end)
	prompt.pass = Button('Not now', 70, 'Let it pass this time.')
	prompt.pass:SetPoint('LEFT', prompt.keep, 'RIGHT', 4, 0)
	prompt.pass:SetScript('OnClick', Hide)

	prompt.wait = 0
	prompt:SetScript('OnUpdate', function(self, elapsed)
		self.wait = self.wait - elapsed
		if self.wait > 0 or InCombatLockdown() then return end
		self.wait = 0.3
		if self.thanks then
			if GetTime() > self.thanks then self.thanks = nil Hide() end
		else
			ns.Try('the prompt', Aim)
		end
	end)
	Place()
end

local function Buttons(on)
	offerButton:SetShown(on)
	prompt.keep:SetShown(on)
	prompt.pass:SetShown(on)
end

local COLOURS = { [1] = 'ffffffff', [2] = 'ff1eff00', [3] = 'ff0070dd' }

local function Show(one)
	if InCombatLockdown() then return false end
	if not prompt then Make() end
	now = one
	prompt.thanks = nil
	prompt.icon:SetTexture(one.item.icon)
	prompt.title:SetText(('Your |c%s%s|r would suit %s'):format(COLOURS[one.item.quality] or COLOURS[1], one.item.name, one.who.first))
	prompt.line:SetText(ns.Get('note') and ('"%s"'):format(ns.OwnLine(one.item.rec)) or ns.OwnLine(one.item.rec))
	Buttons(true)
	offerButton:SetEnabled(true)
	offerButton:SetText('Offer')
	prompt:Show()
	return true
end

function ns.PromptShow(who, item, gain)
	if ns.PromptUp() then return end
	local time = GetTime()
	if not Show({ who = who, item = item, gain = gain, at = time, seen = time }) then return end
	Aim()
	if ns.Get('sound') and PlaySound and SOUNDKIT then
		pcall(PlaySound, SOUNDKIT.IG_MINIMAP_OPEN or SOUNDKIT.IG_MAINMENU_OPEN)
	end
end

-- For a few seconds after they took it.
function ns.PromptThanks(who, item, count)
	if InCombatLockdown() or ns.PromptUp() then return end
	if not prompt then Make() end
	prompt.icon:SetTexture(item.icon)
	prompt.title:SetText(('%s has your %s now'):format(who.first, item.name))
	prompt.line:SetText(count == 1 and 'The first thing you have handed on.' or ('%d things handed on so far.'):format(count))
	Buttons(false)
	prompt.thanks = GetTime() + 6
	prompt:Show()
end

function ns.PromptTest()
	if InCombatLockdown() then ns.Print('not during a fight.') return end
	local item = ns.Spare()[1] or ns.Bag()[1] or { id = 0, name = 'Bard\'s Tunic', link = '[Bard\'s Tunic]', quality = 2,
		icon = 'Interface\\Icons\\INV_Chest_Leather_09', rec = { how = 'found', zone = 'Wailing Caverns' } }
	Show({ who = { first = 'Mira', guid = '' }, item = item, at = GetTime(), seen = GetTime(), test = true })
	ns.Print('an example: nobody gets anything. Drag it where you want it.')
end

function ns.PromptReset()
	ns.DB().pos = nil
	if prompt and not InCombatLockdown() then Place() end
	ns.Print('the prompt is back in its place.')
end

ns.On('PLAYER_REGEN_DISABLED', function()
	-- (the last moment a secure button may still be hidden)
	Hide()
end)
ns.On('TRADE_SHOW', function() if now then Hide() end end)

-- Made at login rather than at the first prompt, so that the key binding has its button.
ns.On('PLAYER_LOGIN', function() if not InCombatLockdown() and not prompt then Make() end end)
ns.On('PLAYER_REGEN_ENABLED', function() if not prompt then Make() end end)
