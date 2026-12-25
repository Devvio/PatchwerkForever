-- Globe (Thread): what the board tells you by itself, at a glance as the globe opens.
--
--   letters          in the left side's field, between the study and the post: a sealed letter for each quest ready
--                    to hand in (three at most, fanned), with how many there are. None ready, no letter. A click
--                    turns the globe to the nearest of them; pointed at, each is named with how far it is
--   the hearthstone  in the right side's field: lit when it is ready, with the inn it is set to; dull while it is
--                    not, with how long until it is. A click shows the inn on the globe (an addon may not use it)
--
-- They lie on the board only: they are there where the scenes are (Things.lua), and slide and fade with them as you
-- lean in. A panel that has its home in a field (Panels.lua) has it to itself.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.BoardField and ns.SceneOf and ns.QuestPlaces) then return end
local G = ns.G
local max, min, floor = math.max, math.min, math.floor

local T = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Table\\'
local EVERY = 2                       -- seconds: what they tell is asked again
local LETTERS = 3                     -- letters laid at most
local FAN = { { 0, 0, 0 }, { -0.20, 0.10, 0.24 }, { 0.20, 0.08, -0.22 } }        -- each: across, up (parts of its size), turned (radians)
local SIZE = 0.50                     -- a thing's size, of the field's width
local DULL = 0.45                     -- the hearthstone's own light while it is not ready

local things                          -- by side: { frame, words, pics, tell }
local told = { letters = {}, at = -99 }

local function Thing(side, name, click, tip)
	local _, view = G.Frames()
	local b = CreateFrame('Button', nil, view)
	b:SetFrameLevel(view:GetFrameLevel() + 3)
	b:SetScript('OnClick', function() ns.TipOff() ns.Try('the globe', click) end)
	b:SetScript('OnEnter', function(self) ns.Tip(self, 'ANCHOR_TOP', tip()) end)
	b:SetScript('OnLeave', ns.TipOff)
	local words = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	ns.PanelWords(words, 'line', 'stone')
	words:SetPoint('TOP', b, 'BOTTOM', 0, 2)
	words:SetJustifyH('CENTER')
	return { side = side, name = name, frame = b, words = words, pics = {} }
end

local function Picture(thing, i, file, layer)
	local t = thing.frame:CreateTexture(nil, 'ARTWORK', nil, layer)
	t:SetTexture(file)
	thing.pics[i] = t
	return t
end

local function Go(one, kind) ns.GoToPlace({ name = one.name, kind = kind, p = one.p }, true) end

local function Things()
	if things then return things end
	local letters = Thing('left', 'letters', function()
		if told.letters[1] then Go(told.letters[1], 'Your Quest') end
	end, function()
		local lines = {}
		for i, one in ipairs(told.letters) do
			if i > 8 then lines[i] = ('and %d more'):format(#told.letters - 8) break end
			lines[i] = one.far ~= '' and ('%s  |cffb0a896%s|r'):format(one.name, one.far) or one.name
		end
		return { name = 'Ready To Hand In', lines = lines, does = { #lines > 1 and 'go to the nearest' or 'go there' } }
	end)
	for i = LETTERS, 1, -1 do Picture(letters, i, T .. 'post_letter', LETTERS - i) end
	local stone = Thing('right', 'hearthstone', function()
		if told.inn and told.inn.p then Go(told.inn, 'Place') end
	end, function()
		return { name = told.inn and told.inn.name, what = 'Your Hearthstone', lines = told.ready, does = told.inn and told.inn.p and { 'show it on the globe' } or nil }
	end)
	local glow = Picture(stone, 2, T .. 'pool', 0)
	if glow.SetBlendMode then glow:SetBlendMode('ADD') end
	glow:SetVertexColor(0.35, 0.75, 1)
	Picture(stone, 1, T .. 'hearthstone', 1)
	things = { letters, stone }
	return things
end

-- What there is to tell, asked again now and then.
local function Ask()
	if GetTime() - told.at < EVERY then return end
	told.at = GetTime()
	local letters = {}
	for _, one in ipairs(ns.QuestPlaces()) do
		if one.done then
			local far, yards = ns.Away(one.map, one.x, one.y)
			letters[#letters + 1] = { name = one.name, p = one.p, far = far, yards = yards or math.huge }
		end
	end
	table.sort(letters, function(a, b)
		if a.yards ~= b.yards then return a.yards < b.yards end
		return a.name < b.name
	end)
	told.letters = letters
	local inn = ns.HearthName()
	local _, p = nil, nil
	if inn then _, p = ns.HearthPlace() end
	told.inn, told.ready = inn and { name = inn, p = p } or nil, inn and ns.HearthReady() or nil
end

local function Lay()
	if not things and not ns.BoardField('left') and not ns.BoardField('right') then return end
	local _, view = G.Frames()
	for _, thing in ipairs(Things()) do
		local f = thing.frame
		local x, top, foot, wide = ns.BoardField(thing.side)
		if x then Ask() end
		local letters = thing.name == 'letters'
		local n = letters and #told.letters or told.inn and 1 or 0
		local scene = x and n > 0 and ns.SceneOf(letters and 'study' or 'lookout')
		if not (scene and scene.placed) then
			f:Hide()
		else
			local words
			if letters then
				words = n == 1 and '1 quest to hand in' or ('%d quests to hand in'):format(n)
			else
				words = told.inn.name .. (told.ready and ('\n' .. told.ready) or '')
			end
			if thing.said ~= words or thing.scale ~= ns.TextScale() then
				thing.said, thing.scale = words, ns.TextScale()
				thing.words:SetText(words)
				thing.high = ns.TextHigh(thing.words)
			end
			local size = floor(min(SIZE * wide, foot - top - thing.high - 14))
			if size < 24 then
				f:Hide()
			else
				if thing.size ~= size or thing.n ~= n then
					thing.size, thing.n = size, n
					f:SetSize(size, size * (letters and 0.86 or 0.9))
					for i, t in pairs(thing.pics) do
						local lay = letters and FAN[i] or FAN[1]
						local s = letters and size * 0.86 or i == 2 and size * 1.9 or size
						t:SetSize(s, s)
						t:ClearAllPoints()
						t:SetPoint('CENTER', f, 'CENTER', lay[1] * size, lay[2] * size)
						if t.SetRotation then t:SetRotation(lay[3]) end
						if not letters or i <= n then t:Show() else t:Hide() end
					end
				end
				-- (lit as the scenes are; the hearthstone's own light only when it is ready)
				local tint, own = scene.tint, 1
				if not letters then
					local ready = told.ready == 'Ready'
					own = (ready or not told.ready) and 1 or DULL
					if ready then thing.pics[2]:Show() else thing.pics[2]:Hide() end
					thing.pics[2]:SetAlpha(0.55)
					thing.pics[1]:SetVertexColor(tint[1] * own, tint[2] * own, tint[3] * own)
				else
					for i = 1, LETTERS do
						local k = 1 - 0.14 * (i - 1)
						thing.pics[i]:SetVertexColor(tint[1] * k, tint[2] * k, tint[3] * k)
					end
				end
				local y = (top + foot - thing.high) / 2 - 2
				f:ClearAllPoints()
				f:SetPoint('CENTER', view, 'TOPLEFT', floor(x + 0.5), -floor(y + 0.5))
				f:SetAlpha(scene.alpha or 1)
				f:Show()
			end
		end
	end
end
ns.GlobeOn('paint', Lay)
-- (at rest the globe draws nothing: what they tell still changes)
ns.GlobeOn('frame', function()
	if not things or GetTime() - told.at < EVERY then return end
	if things[1].frame:IsShown() or things[2].frame:IsShown() or ns.BoardField('left') then Lay() end
	told.at = max(told.at, GetTime() - EVERY / 2)            -- (nothing laid: looked at again in a while)
end)
ns.GlobeOn('show', function() told.at = -99 end)

-- For the checks outside the game.
function ns.TelltalesState()
	local out = {}
	for _, thing in ipairs(things or {}) do
		out[thing.name] = { shown = thing.frame:IsShown(), words = thing.said, n = thing.n, frame = thing.frame, pics = thing.pics, size = thing.size }
	end
	return out
end
