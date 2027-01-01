-- Globe (Thread): what each button does now.
--
-- With a gamepad or keys in use, one line along the window's foot says which buttons do something here, and what:
--
--     (Enter) Go to The Barrens   (Backspace) Step out   (Tab) Next mark   (Space) Menu   (Arrows) Turn ...
--
-- It goes by what is open (the globe, a place's card, a list, the quest log) and by what the cross is on. The first
-- of the line matter most: where there is no room for all, the last are left out. Not there while the mouse is used,
-- nor in a photo.
--
-- In a fight the gamepad and the keys are your character's (the game lets no addon take them then). The line says so
-- for as long as it lasts, with what still works; and as it ends, for a moment, that they are the globe's again.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G = ns.G

local floor, max = math.floor, math.max
local GAP, INSIDE, AFTER = 16, 5, 6   -- points: between two, inside a key's cap, and from the cap to its words
local LEAST = 40                      -- the first's words are cut to no less than this (points)
local AGAIN = 5                       -- seconds it is said that they are the globe's again
local RED = { 0.95, 0.36, 0.25, 1 }
local EVERY = 0.12                    -- seconds between two looks at what is to be said
local CAP, EDGE, GROUND = { 0.16, 0.11, 0.06, 1 }, { 0.93, 0.76, 0.38, 1 }, { 0.05, 0.035, 0.02, 0.82 }

-- The gamepad's buttons, by the letters or shapes that are printed on it.
local LABELS = {
	Letters = { PAD1 = 'A', PAD2 = 'B', PAD3 = 'X', PAD4 = 'Y' },
	Reverse = { PAD1 = 'B', PAD2 = 'A', PAD3 = 'Y', PAD4 = 'X' },
	Shapes = { PAD1 = 'Cross', PAD2 = 'Circle', PAD3 = 'Square', PAD4 = 'Triangle' },
}
local PLAIN = { PAD1 = 'Button 1', PAD2 = 'Button 2', PAD3 = 'Button 3', PAD4 = 'Button 4', PADLSHOULDER = 'L1', PADRSHOULDER = 'R1',
	PADLTRIGGER = 'L2', PADRTRIGGER = 'R2', PADLSTICK = 'L3', PADRSTICK = 'R3', PADBACK = 'Back', PADFORWARD = 'Start' }
-- What a button of the gamepad is called: as the game says it, else as its make prints it.
function ns.PadName(button)
	local text = ns.KeyText(button)
	if text ~= button then return text end
	local pad, style = rawget(_G, 'C_GamePad'), nil
	if type(pad) == 'table' and pad.GetDeviceMappedState then
		local ok, state = pcall(pad.GetDeviceMappedState)
		style = ok and type(state) == 'table' and state.labelStyle
	end
	return LABELS[style] and LABELS[style][button] or PLAIN[button] or (button:gsub('^PAD(%d)$', 'Button %1'))
end

-- The first word with a capital, as the line has it.
local function Said(words) return words and (words:gsub('^%l', string.upper)) end

-- What the first button (Enter) does on the globe.
local function Pressed()
	local says = ns.NextPressSays()
	if says then return says end
	local card = ns.CardPress()
	if card then return card end
	local does = ns.TipDoes and ns.TipDoes()
	if does then return does end
	local quarter = ns.QuartersUp and ns.QuartersUp() and ns.TownNameAt(0, -G.Lift(), 10)
	if quarter then return 'Closer to ' .. quarter end
	if ns.FlatOn and ns.FlatOn() then return nil end
	local town = ns.TownNameAt and ns.TownNameAt(0, -G.Lift(), 10)
	if town then return 'What is in ' .. town end
	local p = G.Under(0, -G.Lift())
	local _, zone = nil, nil
	if p then _, zone = G.ZoneAt(p) end
	if zone and not G.Fitted(p) then return 'Go to ' .. G.ZoneName(zone) end
	return 'Closer'
end

local fight                           -- what is in your hands in the fight there is: { pad, own (keys you bound yourself), close }
local over = 0                        -- until when it is said that it is over (GetTime)
local WHOSE = { [true] = "The gamepad is %s", [false] = "The keys are %s" }

-- What closes the globe in a fight: a key or button of its own, or the one that opens the game's menu.
local function Closes(pad) return ns.OwnKey('TOGGLE', pad) or ns.BoundKeys('TOGGLEGAMEMENU', pad) end
-- (whether the game itself is played with a gamepad now: the globe may not have been touched yet)
local function Padded()
	local ok, on = pcall(rawget(_G, 'IsUsingGamepad') or error)
	return ok and on == true
end
local function Fight()
	local using = ns.Using()
	local pad = using == 'pad' or using == 'mouse' and Padded()
	if using == 'mouse' and not pad or not ns.Get('globePad') then return nil end
	local own = false
	for _, action in ipairs({ 'LEFT', 'RIGHT', 'UP', 'DOWN', 'IN', 'OUT', 'ME', 'WHOLE', 'BACK' }) do own = own or ns.OwnKey(action, pad) ~= nil end
	return { pad = pad, own = own, close = Closes(pad) }
end
ns.On('PLAYER_REGEN_DISABLED', function()
	fight = ns.GlobeShown() and Fight() or nil
	if fight then ns.AloudSay('A fight. ' .. WHOSE[fight.pad]:format("your character's") .. '.') end
end)
ns.On('PLAYER_REGEN_ENABLED', function()
	if fight and ns.GlobeShown() then
		over = GetTime() + AGAIN
		ns.AloudSay('The fight is over. ' .. WHOSE[fight.pad]:format("the globe's again") .. '.')
	end
	fight = nil
end)
-- (opened in a fight)
ns.GlobeOn('show', function() if InCombatLockdown() then fight = Fight() end end)
ns.GlobeOn('hide', function() fight, over = nil, 0 end)

-- What the button of What Is Here does (Lists.lua).
local function Here() return ns.HereShowing() and 'Into the list' or ns.HereUp() and 'Hide what is here' or 'What is here' end

-- The line now: a list of { button or key, words }.
local function Now(pad)
	local out = {}
	if fight then
		out[1] = { 'Fight', WHOSE[fight.pad]:format("your character's"), red = true }
		if fight.close then out[2] = { fight.close, 'Close the globe' } end
		out[#out + 1] = { 'Mouse', 'Works as before' }
		if fight.own then out[#out + 1] = { fight.pad and 'Your own buttons' or 'Your own keys', 'Work as before' } end
		return out
	end
	if GetTime() < over then out[1] = { 'Fight over', WHOSE[pad]:format("the globe's again") } end
	local function Add(button, action, words)
		local key
		if pad then key = button and ns.PadName(button) else key = action and ns.GlobeKeyName(action) end
		if key and words then out[#out + 1] = { key, Said(words) } end
	end
	local function Turning(words)
		if pad or not ns.KeysPlain('LEFT', 'RIGHT', 'UP', 'DOWN') then return end
		out[#out + 1] = { 'Arrows', words }
	end
	if ns.GlobeCovered and ns.GlobeCovered() then
		local lit = ns.QuestLit()
		Add('PAD1', 'FIT', lit)
		Add('PAD2', 'BACK', ns.BackSays(pad))
		if pad then
			out[#out + 1] = { ns.PadName('PADLSHOULDER') .. ', ' .. ns.PadName('PADRSHOULDER'), 'Chapters' }
			out[#out + 1] = { 'D-pad', 'List and page' }
			out[#out + 1] = { 'Right stick', 'Scroll' }
		else
			Turning('List and page')
			if ns.KeysPlain('ZONELEFT', 'ZONERIGHT') then out[#out + 1] = { 'Ctrl-left, right', 'Chapters' } end
			Add(nil, 'OUT', 'Scroll down')
		end
	elseif ns.LettersOn() then
		local write, back, go = ns.LettersSay()
		Add('PAD1', nil, write)
		Add('PAD3', nil, go)
		Add('PAD2', nil, back)
		if pad then
			out[#out + 1] = { 'D-pad', 'Letters' }
			out[#out + 1] = { ns.PadName('PADLSHOULDER') .. ', ' .. ns.PadName('PADRSHOULDER'), 'Up and down the list' }
		end
	elseif ns.HereLine() then
		local line = ns.HereLine()
		Add('PAD1', 'FIT', line.does or 'Choose it')
		if ns.ListSlides() then out[#out + 1] = { pad and 'D-pad left, right' or ns.KeyText('LEFT') .. ', ' .. ns.KeyText('RIGHT'), 'Change it' } end
		Add('PAD2', 'BACK', ns.BackSays(pad))
		if pad then out[#out + 1] = { 'D-pad', 'Up and down the list' } else Turning('Up and down the list') end
		if ns.HerePages() then out[#out + 1] = { pad and ns.PadName('PADLSHOULDER') .. ', ' .. ns.PadName('PADRSHOULDER') or ns.KeyText('PAGEUP') .. ', ' .. ns.KeyText('PAGEDOWN'), 'A page' } end
	else
		Add('PAD1', 'FIT', Pressed())
		Add('PAD2', 'BACK', ns.BackSays(pad))
		if ns.CardPress() then out[#out + 1] = { pad and 'D-pad' or ns.KeyText('LEFT') .. ', ' .. ns.KeyText('RIGHT'), 'Its other buttons' } end
		local undo = ns.UndoSays(true)
		if undo and not pad then Add(nil, 'UNDO', 'Undo') end
		Add('PAD3', 'NEXT', 'Next mark')
		if ns.FloorsHere and ns.FloorsHere() then
			local a, b = ns.GlobeKeyName('FLOORUP'), ns.GlobeKeyName('FLOORDOWN')
			if pad then out[#out + 1] = { 'D-pad up', 'Next floor' } elseif a and b then out[#out + 1] = { a .. ', ' .. b, 'Floors' } end
		elseif ns.AroundHere and ns.AroundHere() then
			if pad then
				out[#out + 1] = { 'D-pad up', 'Zones around' }
			elseif ns.KeysPlain('FLOORUP', 'FLOORDOWN', 'ZONELEFT', 'ZONERIGHT') then
				out[#out + 1] = { 'Ctrl-arrows', 'The next zone' }
			end
		end
		if pad then
			out[#out + 1] = { ns.PadName('PADLSHOULDER') .. ', ' .. ns.PadName('PADRSHOULDER'), 'Mark left, right' }
		end
		if pad then
			out[#out + 1] = { 'D-pad down', undo and 'Undo, menu' or 'Menu' }
			if not ns.CardPress() then
				out[#out + 1] = { 'D-pad left', 'Quest log' }
				out[#out + 1] = { 'D-pad right', Here() }
			end
			if ns.PadSpare() then Add('PADBACK', nil, 'All controls') end
		else
			Add(nil, 'MENU', 'Menu')
			Add(nil, 'CONTROLS', 'All controls')
		end
		Add('PAD4', nil, ns.PinMiddle and ns.PinMiddle() and 'Clear the pin' or 'Set a pin')
		if pad then
			out[#out + 1] = { 'Right stick', 'Zoom' }
			Add('PADLSTICK', nil, 'Where I am')
			Add('PADRSTICK', nil, 'The whole globe')
		else
			Turning('Turn')
			local a, b = ns.GlobeKeyName('IN'), ns.GlobeKeyName('OUT')
			if a and b then out[#out + 1] = { a .. ', ' .. b, 'Zoom' } end
			Add(nil, 'QUESTLOG', 'Quest log')
			Add(nil, 'HERE', Here())
			Add(nil, 'FIND', 'Find a place')
			Add(nil, 'ME', 'Where I am')
			Add(nil, 'WHOLE', 'The whole globe')
			a, b = ns.GlobeKeyName('MARKLEFT'), ns.GlobeKeyName('MARKRIGHT')
			if a and b then out[#out + 1] = { a .. ', ' .. b, 'Mark left, right' } end
		end
	end
	return out
end

---------------------------------------------------------------------------
-- The line
---------------------------------------------------------------------------
local line
local since, laid, shown = 0, nil, {}

local function Piece(i)
	local one = line.pieces[i]
	if one then return one end
	one = {}
	one.edge, one.cap = line:CreateTexture(nil, 'BORDER'), line:CreateTexture(nil, 'ARTWORK')
	one.edge:SetColorTexture(EDGE[1], EDGE[2], EDGE[3], EDGE[4])
	one.cap:SetColorTexture(CAP[1], CAP[2], CAP[3], CAP[4])
	one.key, one.words = line:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall'), line:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	ns.PanelWords(one.key, 'small', 'stone')
	ns.PanelWords(one.words, 'small', 'stone')
	if one.words.SetWordWrap then one.words:SetWordWrap(false) end
	one.key:SetTextColor(1, 0.86, 0.48)
	one.words:SetTextColor(0.97, 0.93, 0.85)
	line.pieces[i] = one
	return one
end

local function Shown(one, on)
	for _, part in pairs(one) do if on then part:Show() else part:Hide() end end
end

local function Lay(list)
	local window = G.Frames()
	if not line then
		line = CreateFrame('Frame', nil, window)
		line.back = line:CreateTexture(nil, 'BACKGROUND')
		line.back:SetAllPoints(line)
		line.back:SetColorTexture(GROUND[1], GROUND[2], GROUND[3], GROUND[4])
		line.pieces = {}
	end
	local left, right = ns.BarFoot()
	local room = window:GetWidth() - left - right - 2 * AFTER
	local x, high, n = AFTER, 0, 0
	for i, one in ipairs(list) do
		local p = Piece(i)
		local edge = one.red and RED or EDGE
		p.edge:SetColorTexture(edge[1], edge[2], edge[3], 1)
		p.key:SetText(one[1])
		p.words:SetText(one[2])
		p.words:SetWidth(0)                -- (0: as wide as its words)
		local key, words = ns.TextWide(p.key) + 2 * INSIDE, ns.TextWide(p.words)
		if x + key + AFTER + words > room then
			-- (a narrow window: the first is there all the same, its words cut short)
			words = room - x - key - AFTER
			if i > 1 or words < LEAST then break end
			p.words:SetWidth(words)
		end
		n = i
		high = max(high, ns.TextHigh(p.key) + 6)
		p.edge:ClearAllPoints()
		p.edge:SetPoint('LEFT', line, 'LEFT', x, 0)
		p.cap:ClearAllPoints()
		p.cap:SetPoint('TOPLEFT', p.edge, 'TOPLEFT', 1, -1)
		p.cap:SetPoint('BOTTOMRIGHT', p.edge, 'BOTTOMRIGHT', -1, 1)
		p.key:ClearAllPoints()
		p.key:SetPoint('CENTER', p.edge, 'CENTER', 0, 0)
		p.words:ClearAllPoints()
		p.words:SetPoint('LEFT', p.edge, 'RIGHT', AFTER, 0)
		p.edge:SetWidth(key)
		x = x + key + AFTER + words + GAP
	end
	shown = {}
	for i = 1, n do shown[i] = list[i] end
	if n == 0 then return line:Hide() end
	high = floor(math.min(high, ns.FOOT - 6) + 0.5)
	for i, p in ipairs(line.pieces) do
		p.edge:SetHeight(high)
		Shown(p, i <= n)
	end
	line:SetSize(x - GAP + AFTER, high + 4)
	line:ClearAllPoints()
	line:SetPoint('CENTER', window, 'BOTTOMLEFT', floor((left + window:GetWidth() - right) / 2), ns.FOOT / 2)
	line:Show()
end

local function Wanted()
	if ns.PhotoOn and ns.PhotoOn() then return false end
	if fight then
		-- (the mouse taken up: it is not told what the others are)
		if ns.Using() == 'mouse' and not (fight.pad and Padded()) then fight = nil end
		return fight ~= nil
	end
	if ns.Using() == 'mouse' or InCombatLockdown() then return false end
	return ns.Using() == 'keys' or ns.PadTaken()
end

ns.GlobeOn('frame', function(elapsed)
	since = since + (elapsed or 0)
	if since < EVERY then return end
	since = 0
	if not Wanted() then
		if laid then
			laid, shown = nil, {}
			line:Hide()
		end
		return
	end
	local list = Now(ns.Using() == 'pad')
	local left, right = ns.BarFoot()
	local key = ('%d %d %d %s'):format(G.Frames():GetWidth(), left, right, ns.TextScale())
	for _, one in ipairs(list) do key = key .. '|' .. one[1] .. '|' .. one[2] end
	if key == laid then return end
	laid = key
	Lay(list)
end)
function ns.HintsOn() return Wanted() end
ns.GlobeOn('hide', function()
	laid, shown = nil, {}
	if line then line:Hide() end
end)

-- For the checks outside the game: what the line says now, first to last, and what there was no room for.
function ns.HintsState()
	return { shown = line and line:IsShown() and shown or {}, frame = line, all = Wanted() and Now(ns.Using() == 'pad') or {} }
end
