-- Globe (Thread): what the globe answers, said on the globe.
--
-- "No map pin can be set there", "It is in My Route already": it used to go to the chat alone, which nobody looks at
-- who looks at the globe, and which full screen covers. ns.Say(words) writes it in the chat still, and on a dark plate
-- low in the picture for as long as it takes to read, over the quest log too. Up to three are there at once, each for
-- its own time; with the pointer on them they wait, and a click puts them away. The last twelve are in Tools, under
-- What Was Said, to be read again.
local ADDON, ns = ...
if not (ns.linked and ns.G) then return end
local G = ns.G

local max, min, floor, ceil = math.max, math.min, math.floor, math.ceil
local LEAST, LETTER, MOST = 4, 0.075, 15      -- seconds: any words, each letter more, and at most
local LINES, KEPT = 3, 12
local WIDE, SIDES, UP = 420, 12, 66   -- points: no wider than this at Text Size 100, round the words, and over the picture's foot
local GONE = 0.35                     -- seconds the plate takes to go (none with Reduce Motion)

local said = {}                       -- the last ones, the newest first: { words, at }
local now = {}                        -- those on the globe, the oldest first: { words, left (seconds) }
local plate
local laid = {}                       -- what the plate was last laid for: the picture's width, Text Size, Bolder Text; { } when the words change

local function Lay()
	local window, view = G.Frames()
	if not plate then
		plate = CreateFrame('Button', nil, window)
		plate:SetFrameLevel(window:GetFrameLevel() + 60)
		local back = plate:CreateTexture(nil, 'BACKGROUND')
		back:SetAllPoints(plate)
		back:SetColorTexture(0.06, 0.04, 0.02, 0.94)
		local edge = plate:CreateTexture(nil, 'BORDER')
		edge:SetColorTexture(0.93, 0.76, 0.38, 1)
		edge:SetPoint('TOPLEFT', plate, 'TOPLEFT', 0, 0)
		edge:SetPoint('BOTTOMLEFT', plate, 'BOTTOMLEFT', 0, 0)
		edge:SetWidth(3)
		plate.text = plate:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
		ns.PanelWords(plate.text, 'line', 'stone')
		plate.text:SetPoint('LEFT', plate, 'LEFT', SIDES, 0)
		plate.text:SetJustifyH('LEFT')
		plate:SetScript('OnClick', function() now, laid = {}, {} plate:Hide() end)
		local undo = CreateFrame('Button', nil, plate, 'UIPanelButtonTemplate')
		undo:SetPoint('BOTTOMRIGHT', plate, 'BOTTOMRIGHT', -8, 5)      -- (beside the last line, whose it is)
		undo:SetScript('OnClick', function()
			ns.TipOff()
			ns.GlobeByMouse()
			ns.Undo(undo.one)
		end)
		undo:SetScript('OnEnter', function(self) ns.Tip(self, 'ANCHOR_TOP', { name = 'Undo', lines = 'Takes it back.', far = ns.GlobeKeyName('UNDO') and 'Key: ' .. ns.GlobeKeyName('UNDO') or nil }) end)
		undo:SetScript('OnLeave', ns.TipOff)
		ns.GlobeFit(undo, 'tab')
		undo:SetText('Undo')
		plate.undo = undo
		plate:Hide()
	end
	local room = view:GetWidth() - 2 * SIDES - 24
	local scale, bold = ns.TextScale(), ns.Get('globeBold')
	if room == laid[1] and scale == laid[2] and bold == laid[3] then return end
	laid[1], laid[2], laid[3] = room, scale, bold
	local list, undo = {}, now[#now].undo
	for i, one in ipairs(now) do list[i] = one.words end
	plate.undo.one = undo
	local aside = 0
	if undo then
		aside = ns.ButtonWide(plate.undo, 60, 22)
		plate.undo:SetSize(aside, 26)
		aside = aside + 10
		room = room - aside
	end
	plate.undo:SetShown(undo ~= nil)
	local words = table.concat(list, '\n')
	plate.text:SetWidth(0)
	plate.text:SetText(words)
	local wide = min(ns.TextWide(plate.text) + 1, WIDE * max(1, scale), room)
	plate.text:SetWidth(wide)
	plate:SetSize(ceil(wide) + 2 * SIDES + aside, max(undo and 36 or 0, ceil(ns.TextHigh(plate.text)) + 14))
	plate:ClearAllPoints()
	plate:SetPoint('BOTTOM', view, 'BOTTOM', 0, UP)
end

-- Says it: on the globe, where it is open, and in the chat.
-- undo: how it is taken back (Undo.lua); it has the button while it is the last that was said.
function ns.Say(words, undo)
	if ns.GlobeShown() then ns.AloudSay(words) end
	-- (what can be taken back is seen on the globe itself: it is no news for the chat)
	if not (undo and ns.GlobeShown()) then ns.Print(words) end
	if said[1] and said[1].words == words then table.remove(said, 1) end
	table.insert(said, 1, { words = words, at = GetTime() })
	said[KEPT + 1] = nil
	-- (with the globe closed the chat has it, and What Was Said)
	if not ns.GlobeShown() then return end
	for i, one in ipairs(now) do
		if one.words == words then table.remove(now, i) break end
	end
	if #now >= LINES then table.remove(now, 1) end
	now[#now + 1] = { words = words, undo = undo, left = min(MOST, LEAST + LETTER * #words) }
	laid = {}
end

-- It was taken back: its message goes.
function ns.SayDone(undo)
	for i, one in ipairs(now) do
		if one.undo == undo then
			table.remove(now, i)
			laid = {}
			break
		end
	end
	if #now == 0 and plate then plate:Hide() end
end

ns.GlobeOn('frame', function(elapsed)
	if #now == 0 then return end
	if ns.PhotoOn and ns.PhotoOn() then
		if plate then plate:Hide() end
		return
	end
	Lay()
	if not (plate:IsShown() and plate:IsMouseOver() and ns.Using() == 'mouse') then
		for i = #now, 1, -1 do
			now[i].left = now[i].left - (elapsed or 0)
			if now[i].left <= 0 and (#now > 1 or ns.Still() or now[i].left <= -GONE) then
				table.remove(now, i)
				laid = {}
			end
		end
	end
	if #now == 0 then return plate:Hide() end
	plate:SetAlpha(#now == 1 and now[1].left < 0 and max(0, 1 + now[1].left / GONE) or 1)
	plate:Show()
end)
ns.GlobeOn('hide', function()
	now, laid = {}, {}
	if plate then plate:Hide() end
end)

-- How long ago, in words.
local function Ago(at)
	local gone = GetTime() - at
	if gone < 60 then return 'just now' end
	return gone < 3600 and ('%d min ago'):format(floor(gone / 60)) or ('%d h ago'):format(floor(gone / 3600))
end
ns.GlobeOn('tools', function(root)
	if #said == 0 then return end
	local sub = root:CreateButton('What Was Said')
	for _, one in ipairs(said) do
		sub:CreateButton(('%s (%s)'):format(one.words, Ago(one.at)), function() ns.Say(one.words) end)
	end
end)

-- For the checks outside the game.
function ns.SayState()
	return { plate = plate, shown = plate and plate:IsShown() or false, words = plate and plate.text:GetText() or '', now = #now, said = said }
end
