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
local min, floor = math.min, math.floor

local T = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Table\\'
local EVERY = 2                       -- seconds: what they tell is asked again
local LETTERS = 3                     -- letters laid at most
local FAN = { { 0, 0, 0 }, { -0.20, 0.10, 0.24 }, { 0.20, 0.08, -0.22 } }        -- each: across, up (parts of its size), turned (radians)
local SIZE = 0.50                     -- a thing's size, of the field's width
local DULL = 0.45                     -- the hearthstone's own light while it is not ready

-- The two: { side, name, scene (the one over it), high (its height, of its width), frame, words, pics, Tell (how many
-- there are to show, and the words), Size (its pictures, at a size), Light (the same, in the hour's colour) }.
local things
local looked = 0                      -- when it was last seen to at rest
local told = { letters = {}, at = -99 }

local function Thing(side, name, scene, high, stuff, click, tip)
	local _, view = G.Frames()
	local b = CreateFrame('Button', nil, view)
	b:SetFrameLevel(view:GetFrameLevel() + 3)
	b:SetScript('OnClick', function() ns.TipOff() ns.TableSound(stuff) ns.Try('the globe', click) end)
	b:SetScript('OnEnter', function(self) ns.Tip(self, 'ANCHOR_TOP', tip()) end)
	b:SetScript('OnLeave', ns.TipOff)
	local words = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	ns.PanelWords(words, 'line', 'stone')
	words:SetPoint('TOP', b, 'BOTTOM', 0, 2)
	words:SetJustifyH('CENTER')
	return { side = side, name = name, scene = scene, high = high, frame = b, words = words, pics = {} }
end

local function Picture(thing, i, file, layer)
	local t = thing.frame:CreateTexture(nil, 'ARTWORK', nil, layer)
	t:SetTexture(file)
	thing.pics[i] = t
	return t
end

local function Put(thing, i, size, across, up, turned)
	local t = thing.pics[i]
	t:SetSize(size, size)
	t:ClearAllPoints()
	t:SetPoint('CENTER', thing.frame, 'CENTER', across, up)
	if t.SetRotation then t:SetRotation(turned) end
end

local function Go(one, kind) ns.GoToPlace({ name = one.name, kind = kind, p = one.p }, true) end

local function Things()
	if things then return things end
	local letters = Thing('left', 'letters', 'study', 0.86, 'paper', function()
		if told.letters[1] then Go(told.letters[1], 'Your Quest') end
	end, function()
		local lines = {}
		for i, one in ipairs(told.letters) do
			if i > 8 then lines[i] = ('and %d more'):format(#told.letters - 8) break end
			lines[i] = ns.With(one.name, one.far)
		end
		return { name = 'Ready To Hand In', lines = lines, does = { #lines > 1 and 'show the nearest on the globe' or 'show it on the globe' } }
	end)
	for i = LETTERS, 1, -1 do Picture(letters, i, T .. 'post_letter', LETTERS - i) end
	function letters.Tell()
		local n = #told.letters
		return n, ns.Count(n, '1 quest to hand in', '%d quests to hand in')
	end
	function letters.Size(size, n)
		for i, lay in ipairs(FAN) do
			Put(letters, i, size * 0.86, lay[1] * size, lay[2] * size, lay[3])
			if i <= n then letters.pics[i]:Show() else letters.pics[i]:Hide() end
		end
	end
	function letters.Light(tint)
		for i, t in ipairs(letters.pics) do
			local k = 1 - 0.14 * (i - 1)
			t:SetVertexColor(tint[1] * k, tint[2] * k, tint[3] * k)
		end
	end
	local stone = Thing('right', 'hearthstone', 'lookout', 0.9, 'wood', function()
		if told.inn and told.inn.p then Go(told.inn, 'Place') end
	end, function()
		return { name = told.inn and told.inn.name, what = 'Your Hearthstone', lines = told.ready, does = told.inn and told.inn.p and { 'show it on the globe' } or nil }
	end)
	local glow = Picture(stone, 2, T .. 'pool', 0)
	if glow.SetBlendMode then glow:SetBlendMode('ADD') end
	glow:SetVertexColor(0.35, 0.75, 1)
	glow:SetAlpha(0.55)
	Picture(stone, 1, T .. 'hearthstone', 1)
	function stone.Tell()
		if not told.inn then return 0 end
		return 1, told.inn.name .. (told.ready and ('\n' .. told.ready) or '')
	end
	function stone.Size(size)
		Put(stone, 1, size, 0, 0, 0)
		Put(stone, 2, size * 1.9, 0, 0, 0)
	end
	-- (its own light only when it is ready)
	function stone.Light(tint)
		local own = told.now == false and DULL or 1
		if told.now then glow:Show() else glow:Hide() end
		stone.pics[1]:SetVertexColor(tint[1] * own, tint[2] * own, tint[3] * own)
	end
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
	local inn, _, p = ns.HearthName(), ns.HearthPlace()
	told.inn = inn and { name = inn, p = p } or nil
	told.ready, told.now = ns.HearthReady()               -- (the words, and whether it is)
end

local function Lay()
	-- (only on the board: leaned in, or under the open quest log, nothing is asked or laid)
	if ns.GlobeCovered and ns.GlobeCovered() then return end
	local _, view = G.Frames()
	for _, thing in ipairs(Things()) do
		local f = thing.frame
		local scene = ns.SceneOf(thing.scene)
		local x, top, foot, wide
		if scene and scene.placed then x, top, foot, wide = ns.BoardField(thing.side) end
		if x then Ask() end
		local n, words = 0, nil
		if x then n, words = thing.Tell() end
		local size = 0
		if n > 0 then
			local scale = ns.TextScale()
			if thing.said ~= words or thing.scale ~= scale then
				thing.said, thing.scale = words, scale
				thing.words:SetText(words)
				thing.tall = ns.TextHigh(thing.words)
			end
			size = floor(min(SIZE * wide, foot - top - thing.tall - 14))
		end
		if size < 24 then
			f:Hide()
		else
			if thing.size ~= size or thing.n ~= n then
				thing.size, thing.n = size, n
				f:SetSize(size, size * thing.high)
				thing.Size(size, n)
			end
			thing.Light(scene.tint)
			f:ClearAllPoints()
			f:SetPoint('CENTER', view, 'TOPLEFT', floor(x + 0.5), -floor((top + foot - thing.tall) / 2 - 1.5))
			f:SetAlpha(scene.alpha or 1)
			f:Show()
		end
	end
end
ns.GlobeOn('paint', Lay)
-- (at rest the globe draws nothing: what they tell still changes)
ns.GlobeOn('frame', function()
	if things and GetTime() - told.at >= EVERY and GetTime() - looked >= EVERY then
		looked = GetTime()
		Lay()
	end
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
