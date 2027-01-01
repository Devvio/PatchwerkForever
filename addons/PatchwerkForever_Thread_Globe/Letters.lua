-- Globe (Thread): Find A Place without a keyboard.
--
-- Under the box to type in lies a grid of letters: with a gamepad always, with the mouse at a press of its ABC
-- button (it stays so). Only letters that lead somewhere can be pressed: those that come next in the name of a place,
-- a quest or a trade that begins, or has a word that begins, with what is written. A dash or an apostrophe in a name
-- writes itself.
--   Gamepad: the D-pad goes from letter to letter, the first button writes the letter, the second takes the last one
-- back (and closes the box when there is none), the shoulder buttons choose from the list, the third goes there.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.FindBox) then return end

local max, floor = math.max, math.floor
local ACROSS, WIDE, HIGH, GAP = 7, 38, 26, 2      -- cells in a row, and a cell (points)
local CELLS = {}
for i = 1, 26 do CELLS[i] = string.char(96 + i) end
CELLS[27], CELLS[28] = ' ', 'back'
local SAID = { [' '] = 'Space', back = 'Undo' }

local grid
local at = 1                          -- the cell stepped to
local live = {}                       -- which cells lead somewhere now

local function On() return grid and grid:IsShown() and grid:GetParent():IsShown() or false end
ns.LettersOn = On

-- What may come next: { [character] = true } for all names with a word that begins with what is written.
local function Next(want)
	local out = {}
	if ns.FindBox().ask then              -- (a name of your own: any letter)
		for i = 1, 26 do out[CELLS[i]] = true end
		if want ~= '' then out[' '] = true end
		return out
	end
	local function Look(low)
		local from = 1
		while from do
			local s, e = low:find(want, from, true)
			if not s then return end
			if s == 1 or not low:sub(s - 1, s - 1):find('%w') then
				local c = low:sub(e + 1, e + 1)
				if c ~= '' then out[c] = true end
			end
			from = s + 1
			if want == '' then
				-- (nothing written: the first letter of each word)
				local gap = low:find('[^%w]%w', from - 1)
				from = gap and gap + 1
			end
		end
	end
	for _, one in ipairs(ns.FindBox().all or {}) do Look(one.low) end
	for low in pairs(ns.ServiceWords()) do Look(low) end
	ns.LoreNext(want, out)
	return out
end

local function Written() return (ns.FindBox().edit:GetText() or ''):lower():gsub('^%s+', '') end

local function Light(i)
	if grid.lit then ns.ButtonLit(grid.lit, false) end
	at = i
	grid.lit = ns.Using() ~= 'mouse' and grid.cells[i] or nil
	if grid.lit then ns.ButtonLit(grid.lit, true) end
end

-- Which letters can be pressed now; the one stepped to stays, or the nearest after it that can.
local function Mark()
	local text = Written()
	local comes = Next(text)
	for i, c in ipairs(CELLS) do
		live[i] = c == 'back' and text ~= '' or comes[c] or false
		local cell = grid.cells[i]
		cell:SetEnabled(live[i])
		cell:SetAlpha(live[i] and 1 or 0.3)
	end
	local i = at
	for _ = 1, #CELLS do
		if live[i] and CELLS[i] ~= 'back' then break end
		i = i % #CELLS + 1
	end
	Light(i)
end

local function Say(text)
	local box = ns.FindBox()
	box.edit:SetText(text)
	box.List()
end

local function Press(i)
	if not live[i] then return end
	local text = Written()
	local c = CELLS[i]
	if c == 'back' then
		text = text:sub(1, -2):gsub('[^%w%s]+$', '')
	else
		text = text .. c
		-- (a dash or an apostrophe is written where nothing else can follow)
		local only
		for one in pairs(Next(text)) do
			if one:find('[%w%s]') or only then only = false break end
			only = one
		end
		if only then text = text .. only end
	end
	Say(text)
end

local function Grid()
	if grid then return grid end
	local box = ns.FindBox()
	grid = CreateFrame('Frame', nil, box)
	grid:SetPoint('TOP', box, 'TOP', 0, -28)
	grid.cells = {}
	for i, c in ipairs(CELLS) do
		local cell = CreateFrame('Button', nil, grid)
		local back = cell:CreateTexture(nil, 'BACKGROUND', nil, 2)
		back:SetAllPoints(cell)
		back:SetColorTexture(0.24, 0.17, 0.10, 1)
		local over = cell:CreateTexture(nil, 'HIGHLIGHT')
		over:SetAllPoints(cell)
		over:SetColorTexture(1, 0.82, 0.3, 0.3)
		cell.text = cell:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		cell.text:SetPoint('CENTER', cell, 'CENTER', 0, 0)
		ns.PanelWords(cell.text, SAID[c] and 'small' or 'line', 'stone')
		cell.text:SetText(SAID[c] or c:upper())
		cell:SetScript('OnClick', function()
			ns.GlobeByMouse()
			Press(i)
		end)
		grid.cells[i] = cell
	end
	return grid
end

-- Laid under the box's line at the text's size: how high it is (Find.lua's list goes below it), 0 where there is none.
function ns.LettersLay(s)
	if not (ns.Using() == 'pad' or ns.Kept().letters) then
		if grid then grid:Hide() end
		return 0
	end
	local g = Grid()
	local w, h = floor(WIDE * s), floor(HIGH * s)
	local rows = math.ceil(#CELLS / ACROSS)
	for i, cell in ipairs(g.cells) do
		cell:SetSize(w - GAP, h - GAP)
		cell:ClearAllPoints()
		cell:SetPoint('TOPLEFT', g, 'TOPLEFT', (i - 1) % ACROSS * w, -floor((i - 1) / ACROSS) * h)
	end
	g:SetSize(ACROSS * w - GAP, rows * h)
	g:Show()
	Mark()
	return rows * h + 4
end

-- The mouse's ABC button: the letters there, or away; it stays so.
function ns.LettersToggle()
	ns.Kept().letters = not ns.Kept().letters or nil
	ns.FindBox().List()
end

-- One press (Lists.lua): the D-pad, the first button ('press') and the second ('back'), the shoulders ('pageup',
-- 'pagedown'); and the third ('next': Globe.lua).
function ns.LettersStep(what)
	local box = ns.FindBox()
	if what == 'press' then
		Press(at)
	elseif what == 'back' then
		if Written() == '' then box:Hide() else live[#CELLS] = true Press(#CELLS) end
	elseif what == 'pageup' or what == 'pagedown' then
		box.Choose(box.at + (what == 'pagedown' and 1 or -1))
	elseif what == 'next' then
		box.Go()
	elseif what == 'left' or what == 'right' then
		local i, by = at, what == 'right' and 1 or -1
		for _ = 1, #CELLS do
			i = (i - 1 + by) % #CELLS + 1
			if live[i] then return Light(i) end
		end
	elseif what == 'up' or what == 'down' then
		-- (the row above or below: its nearest that can be pressed, or the next row's)
		local rows, by = math.ceil(#CELLS / ACROSS), what == 'down' and 1 or -1
		local row, column = floor((at - 1) / ACROSS), (at - 1) % ACROSS
		for step = 1, rows - 1 do
			local r = (row + by * step) % rows
			for aside = 0, ACROSS - 1 do
				for side = 1, -1, -2 do
					local c = column + aside * side
					local i = r * ACROSS + c + 1
					if c >= 0 and c < ACROSS and live[i] then return Light(i) end
				end
			end
		end
	end
end

-- What the buttons do now, in words (Hints.lua): the first, the second, the third.
function ns.LettersSay()
	local box = ns.FindBox()
	local c, one = CELLS[at], box.list and box.list[box.at or 1]
	return live[at] and ('Write ' .. (SAID[c] or c:upper())) or nil, Written() == '' and 'Close' or 'Take a letter back', one and (box.ask and 'Call it ' or 'Go to ') .. one.name or nil
end

-- For the checks outside the game.
function ns.LettersState()
	return { on = On(), at = CELLS[at], live = live, cells = grid and grid.cells, grid = grid, letters = CELLS }
end
