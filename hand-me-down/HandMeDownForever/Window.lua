-- Hand-me-down: /hmd, your tradeable gear in a list.
--
-- Click a piece to choose it. Then keep it (never offered), give it words of your own in place of the
-- line the addon made, or offer it to your target, whether it thinks it suits them or not.
local ADDON, ns = ...

local ROWS, HIGH = 9, 30
local window, rows, chosen, top = nil, {}, nil, 0

local function Chosen()
	for _, item in ipairs(ns.Bag()) do
		if item.guid == chosen then return item end
	end
	return nil
end

local function State(item, spare)
	if ns.DB().kept[item.id] then return '|cffb0b0b0kept|r' end
	if spare[item.guid] then return '|cff66dd66to offer|r' end
	if item.quality < 1 or item.quality > (ns.Get('blues') and 3 or 2) then return '|cffb0b0b0not offered|r' end
	if not ns.Get(item.rec.to and 'worn' or 'spare') then return '|cffb0b0b0not offered|r' end
	return '|cffe8b04bsuits you|r'
end

local function Refresh()
	if not (window and window:IsShown()) then return end
	local items, spare = ns.Bag(), {}
	for _, item in ipairs(ns.Spare()) do spare[item.guid] = true end
	top = math.max(0, math.min(top, #items - ROWS))
	for i, row in ipairs(rows) do
		local item = items[top + i]
		row.item = item
		row:SetShown(item ~= nil)
		if item then
			row.icon:SetTexture(item.icon)
			row.name:SetText((item.link:gsub('[%[%]]', '')))
			row.line:SetText(ns.OwnLine(item.rec))
			row.state:SetText(State(item, spare))
			row.mark:SetShown(item.guid == chosen)
		end
	end
	window.empty:SetShown(#items == 0)
	local item = Chosen()
	window.keep:SetEnabled(item ~= nil)
	window.keep:SetText(item and ns.DB().kept[item.id] and 'Offer it again' or 'Keep it')
	window.offer:SetEnabled(item ~= nil)
	window.words:SetEnabled(item ~= nil)
	window.save:SetEnabled(item ~= nil)
	window.count:SetText(#items > ROWS and ('%d to %d of %d'):format(top + 1, math.min(top + ROWS, #items), #items) or '')
end
ns.WindowRefresh = function() ns.Try('the list', Refresh) end

local function Choose(item)
	chosen = item.guid
	window.words:SetText(item.rec.words or '')
	window.words:SetCursorPosition(0)
	Refresh()
end

local function Save()
	local item = Chosen()
	if not item then return end
	local words = ns.Clean(window.words:GetText(), ns.LINE)
	item.rec.words = words ~= '' and words or nil
	window.words:SetText(words)
	window.words:ClearFocus()
	ns.Print(words ~= '' and ('the note for %s now says "%s".'):format(item.link, words)
		or ('the note for %s is the addon\'s own again.'):format(item.link))
	Refresh()
end

local function OfferTo()
	local item = Chosen()
	if not item then return end
	local who, why = ns.Who('target')
	if not who then ns.Print(why == 'nobody is there' and 'target a player first.' or why .. '.') return end
	ns.Offer(who, item)
end

local function Text(parent, font, ...)
	local text = parent:CreateFontString(nil, 'OVERLAY', font)
	text:SetPoint(...)
	text:SetJustifyH('LEFT')
	return text
end

local function Button(text, width, click)
	local b = CreateFrame('Button', nil, window, 'UIPanelButtonTemplate')
	b:SetSize(width, 22)
	b:SetText(text)
	b:SetScript('OnClick', function() ns.Try('the list', click) end)
	return b
end

local function Row(i)
	local row = CreateFrame('Button', nil, window)
	row:SetSize(396, HIGH)
	row:SetPoint('TOPLEFT', 12, -34 - (i - 1) * HIGH)
	row.mark = row:CreateTexture(nil, 'BACKGROUND')
	row.mark:SetAllPoints()
	row.mark:SetColorTexture(0.91, 0.69, 0.29, 0.18)
	local over = row:CreateTexture(nil, 'HIGHLIGHT')
	over:SetAllPoints()
	over:SetColorTexture(1, 1, 1, 0.06)
	row.icon = row:CreateTexture(nil, 'ARTWORK')
	row.icon:SetSize(24, 24)
	row.icon:SetPoint('LEFT', 3, 0)
	row.name = Text(row, 'GameFontNormal', 'TOPLEFT', 34, -2)
	row.line = Text(row, 'GameFontHighlightSmall', 'BOTTOMLEFT', 34, 2)
	row.line:SetWidth(280)
	row.line:SetWordWrap(false)
	row.state = Text(row, 'GameFontHighlightSmall', 'RIGHT', -6, 0)
	row:SetScript('OnClick', function(self) if self.item then ns.Try('the list', Choose, self.item) end end)
	row:SetScript('OnEnter', function(self)
		if not self.item then return end
		GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
		GameTooltip:SetBagItem(self.item.bag, self.item.at)
		GameTooltip:Show()
	end)
	row:SetScript('OnLeave', function() GameTooltip:Hide() end)
	return row
end

local function Make()
	window = CreateFrame('Frame', 'HandMeDownForeverWindow', UIParent, 'BackdropTemplate')
	window:SetSize(420, 34 + ROWS * HIGH + 86)
	window:SetPoint('CENTER')
	window:SetFrameStrata('HIGH')
	window:SetBackdrop({ bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background', edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
		tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	window:SetBackdropColor(0.07, 0.05, 0.03, 0.95)
	window:SetBackdropBorderColor(0.6, 0.45, 0.2, 1)
	window:SetMovable(true)
	window:SetClampedToScreen(true)
	window:EnableMouse(true)
	window:RegisterForDrag('LeftButton')
	window:SetScript('OnDragStart', window.StartMoving)
	window:SetScript('OnDragStop', window.StopMovingOrSizing)
	window:EnableMouseWheel(true)
	window:SetScript('OnMouseWheel', function(_, delta) top = top - delta ns.WindowRefresh() end)
	window:SetScript('OnShow', ns.WindowRefresh)
	window:Hide()
	table.insert(UISpecialFrames, 'HandMeDownForeverWindow')    -- (Escape closes it)

	Text(window, 'GameFontNormalLarge', 'TOPLEFT', 14, -11):SetText('Hand-me-down')
	local close = CreateFrame('Button', nil, window, 'UIPanelCloseButton')
	close:SetPoint('TOPRIGHT', 0, 0)
	for i = 1, ROWS do rows[i] = Row(i) end
	window.empty = Text(window, 'GameFontHighlight', 'TOPLEFT', 20, -50)
	window.empty:SetText('No tradeable gear in your bags.')
	window.count = Text(window, 'GameFontHighlightSmall', 'TOPRIGHT', -40, -15)

	Text(window, 'GameFontHighlightSmall', 'BOTTOMLEFT', 14, 66):SetText('Your own words for this piece (empty: the line above):')
	window.words = CreateFrame('EditBox', nil, window, 'InputBoxTemplate')
	window.words:SetSize(316, 20)
	window.words:SetPoint('BOTTOMLEFT', 20, 42)
	window.words:SetAutoFocus(false)
	window.words:SetMaxLetters(ns.LINE)
	window.words:SetScript('OnEnterPressed', function() ns.Try('the list', Save) end)
	window.words:SetScript('OnEscapePressed', function(self) self:ClearFocus() end)
	window.save = Button('Save', 60, Save)
	window.save:SetPoint('BOTTOMRIGHT', -12, 41)
	window.keep = Button('Keep it', 110, function()
		local item, kept = Chosen(), ns.DB().kept
		if not item then return end
		kept[item.id] = not kept[item.id] or nil
		Refresh()
	end)
	window.keep:SetPoint('BOTTOMLEFT', 12, 12)
	window.offer = Button('Offer it to your target', 170, OfferTo)
	window.offer:SetPoint('LEFT', window.keep, 'RIGHT', 6, 0)
	window.options = Button('Options', 80, function()
		if not ns.OpenSettings() then ns.Print('the options are under Options > AddOns > Hand-me-down.') end
	end)
	window.options:SetPoint('BOTTOMRIGHT', -12, 12)
end

function ns.WindowToggle()
	if not window then Make() end
	if window:IsShown() then window:Hide() else ns.ScanSoon(0) window:Show() end
end
