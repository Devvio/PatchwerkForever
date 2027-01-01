-- Globe (Thread): your character's story on the globe.
--
--   deaths and levels   with Show Deaths And Levels (off as it comes), a small ink cross where you died and a
--                       gold number where you gained each level; point at one for when
--   where you walked    with Show Where You Have Walked (off as it comes), faint pencil stipple over the ground
--                       you have been over, darker where you go often, as you zoom in to a zone. Your place is
--                       noted every few seconds out of a fight, by squares of about 133 yards
--   Explorer's Ledger   in the Tools menu: how much of each continent you have discovered, the zones wholly
--                       discovered, the flights taken, deaths, levels and the ground walked
--
-- All of it is kept for each character from the time this version is installed: nothing before is known.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks

local floor, min, max, sqrt, abs, log = math.floor, math.min, math.max, math.sqrt, math.abs, math.log
local FX = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\'
local VIEW, SEEN = G.VIEW, G.SEEN
local CELL = G.TILE / 4               -- the squares the ground walked is kept by (yards)
local ACROSS = 256                    -- such squares across a continent
local NOTE = 3                        -- seconds between two notes of where you are
local STEPS_FROM = { VIEW * 2.2, VIEW * 3.2 }     -- the stipple fades in between these zooms
local STEPS_MOST = 700                -- squares of stipple drawn at most
local GOLD = { 1, 0.82, 0.25 }

local function On(key) return ns.Get(key) and true or false end

local function Plain(...)
	for i = 1, select('#', ...) do
		local v = select(i, ...)
		if issecretvalue and issecretvalue(v) then return false end
	end
	return true
end

-- Where you are in the world: the continent's map number, world x, y; nil inside or when it cannot be read.
local function Here()
	local ok, x, y, _, map = pcall(UnitPosition, 'player')
	if not (ok and Plain(x, y, map) and type(x) == 'number' and type(y) == 'number' and type(map) == 'number') then return nil end
	return map, x, y
end

local function Now()
	local ok, t = pcall(rawget(_G, 'time') or function() end)
	return ok and type(t) == 'number' and t or nil
end

local function Kept(what)
	local mine = ns.Mine()
	if type(mine[what]) ~= 'table' then mine[what] = {} end
	return mine[what]
end

---------------------------------------------------------------------------
-- Deaths and levels
---------------------------------------------------------------------------
local waiting = {}                    -- what could not be placed when it happened: tried again for a while

local function Note(kind, level)
	local map, x, y = Here()
	if not map then
		waiting[#waiting + 1] = { kind = kind, level = level, at = GetTime(), t = Now() }
		return
	end
	local list = Kept(kind)
	list[#list + 1] = { map = map, x = floor(x + 0.5), y = floor(y + 0.5), t = Now(), level = level }
	Marks.Changed('story')
end

Marks.On('PLAYER_DEAD', function()
	local ok, level = pcall(UnitLevel, 'player')
	Note('deaths', ok and Plain(level) and level or nil)
end)
Marks.On('PLAYER_LEVEL_UP', function(level)
	if not (Plain(level) and type(level) == 'number') then
		local ok, l = pcall(UnitLevel, 'player')
		level = ok and Plain(l) and l or nil
	end
	Note('levels', level)
end)

-- (a tooltip's lines, those that are there)
local function List(...)
	local out = {}
	for i = 1, select('#', ...) do
		local v = select(i, ...)
		if v then out[#out + 1] = v end
	end
	return out
end

local function When(t)
	local fn = rawget(_G, 'date')
	if type(t) ~= 'number' or type(fn) ~= 'function' then return nil end
	local ok, text = pcall(fn, '%d %B %Y', t)
	return ok and type(text) == 'string' and text or nil
end

Marks.Source('story', {
	order = 7,
	Shown = function() return On('globeStory') end,
	Fill = function(mark)
		for _, d in ipairs(Kept('deaths')) do
			mark({ map = d.map, x = d.x, y = d.y, icon = FX .. 'cross', size = 14, rank = 6, minor = true, from = VIEW * 1.2,
				name = 'Died Here', lines = List(When(d.t), d.level and ('Level %d'):format(d.level) or nil) })
		end
		for _, l in ipairs(Kept('levels')) do
			if l.level then
				mark({ map = l.map, x = l.x, y = l.y, icon = Marks.Icon('badge'), tint = GOLD, text = tostring(l.level), size = 18,
					rank = 7, minor = true, from = VIEW * 1.2, name = ('Reached Level %d'):format(l.level), lines = List(When(l.t)) })
			end
		end
	end,
})

---------------------------------------------------------------------------
-- Where you walked
---------------------------------------------------------------------------
local function Square(x, y)
	local cx, cy = floor((G.EDGE - y) / CELL), floor((G.EDGE - x) / CELL)
	if cx < 0 or cy < 0 or cx >= ACROSS or cy >= ACROSS then return nil end
	return cy * ACROSS + cx
end

local noted = 0
local watch = CreateFrame('Frame')
watch:SetScript('OnUpdate', function(_, elapsed)
	noted = noted + elapsed
	if noted < NOTE then return end
	noted = 0
	-- (what could not be placed when it happened)
	for i = #waiting, 1, -1 do
		local w = waiting[i]
		local map, x, y = Here()
		if map and not (InCombatLockdown and InCombatLockdown()) then
			local list = Kept(w.kind)
			list[#list + 1] = { map = map, x = floor(x + 0.5), y = floor(y + 0.5), t = w.t, level = w.level }
			table.remove(waiting, i)
			Marks.Changed('story')
		elseif GetTime() - w.at > 60 then
			table.remove(waiting, i)
		end
	end
	if InCombatLockdown and InCombatLockdown() then return end
	if UnitOnTaxi and select(2, pcall(UnitOnTaxi, 'player')) == true then return end
	local map, x, y = Here()
	if map and ns.DayStep then ns.DayStep(map, x, y) end      -- (Diary.lua)
	local key = map and Square(x, y)
	if not key then return end
	local steps = Kept('steps')
	local on = steps[map]
	if type(on) ~= 'table' then
		on = {}
		steps[map] = on
	end
	local was = on[key]
	on[key] = min(255, (was or 0) + 1)
	if not was then ns.StepsChanged = true end
end)

-- the stipple: pictures of our own, laid on the globe's canvas where each square is seen
local pool, used = {}, 0
local function Stipple(i)
	local t = pool[i]
	if not t then
		local _, _, canvas = G.Frames()
		t = canvas:CreateTexture(nil, 'OVERLAY', nil, -7)
		t:SetTexture(FX .. 'stipple')
		pool[i] = t
	end
	return t
end

local shownSteps = 0
ns.GlobeOn('paint', function(r)
	local before = used
	used = 0
	local fade = On('globeSteps') and G.Smooth(STEPS_FROM[1], STEPS_FROM[2], r) or 0
	if fade > 0.02 and G.Basis() and not (ns.FlatOn and ns.FlatOn()) then
		local p = G.Under(0, -G.Lift())
		local map, wx, wy
		if p then map, wx, wy = Marks.Place(p) end
		local on = map and Kept('steps')[map]
		local c = map and G.continents[map]
		if type(on) == 'table' and c then
			local _, _, canvas = G.Frames()
			local perYard = Marks.PointsAYard(r)
			local w, h = G.Size()
			local reach = floor(sqrt(w * w + h * h) / 2 / (CELL * perYard)) + 2
			local mx, my = floor((G.EDGE - wy) / CELL), floor((G.EDGE - wx) / CELL)
			local size = CELL * perYard * 1.35
			local xMost, yLow, yHigh = G.Edges()
			for cy = max(0, my - reach), min(ACROSS - 1, my + reach) do
				for cx = max(0, mx - reach), min(ACROSS - 1, mx + reach) do
					local n = on[cy * ACROSS + cx]
					if n and used < STEPS_MOST then
						local x, y, z = G.Seen({ G.OnGlobe(c, (cx + 0.5) * CELL / G.TILE, (cy + 0.5) * CELL / G.TILE) }, r)
						if z > SEEN + 0.02 and abs(x) < xMost + size and y > yLow - size and y < yHigh + size then
							used = used + 1
							local t = Stipple(used)
							t:SetSize(size, size)
							t:ClearAllPoints()
							t:SetPoint('CENTER', canvas, 'CENTER', x, y)
							t:SetAlpha(fade * min(0.9, 0.3 + 0.14 * log(n + 1) / log(2)))
							t:Show()
						end
					end
				end
			end
		end
	end
	for i = used + 1, before do pool[i]:Hide() end
	shownSteps = used
end)

ns.GlobeOn('frame', function()
	if ns.StepsChanged then
		ns.StepsChanged = nil
		if On('globeSteps') then G.Changed() end
	end
end)

---------------------------------------------------------------------------
-- The Explorer's Ledger
---------------------------------------------------------------------------
local ledger
local function Count(t)
	local n = 0
	for _ in pairs(type(t) == 'table' and t or {}) do n = n + 1 end
	return n
end

local function Lines()
	local out = {}
	local names = {}
	for map in pairs(G.continents) do
		local ui = G.UiMap(map)
		local ok, info = pcall(C_Map.GetMapInfo, ui or 0)
		names[map] = ui and ok and type(info) == 'table' and info.name or nil
	end
	local maps = {}
	for map in pairs(names) do maps[#maps + 1] = map end
	table.sort(maps, function(a, b) return (names[a] or '') < (names[b] or '') end)
	for _, map in ipairs(maps) do
		local found, total = nil, nil
		if ns.ExploreCount then found, total = ns.ExploreCount(nil, map) end
		if names[map] and total and total > 0 then
			local whole, zones = 0, 0
			for _, entry in pairs(ns.COVERS or {}) do
				if entry.map == map then
					local f, t = ns.ExploreCount(entry.ui)
					if t and t > 0 then
						zones = zones + 1
						if f == t then whole = whole + 1 end
					end
				end
			end
			out[#out + 1] = ('%s: %d%% discovered, %d of %d zones wholly'):format(names[map], floor(found / total * 100 + 0.5), whole, zones)
		end
	end
	if #out == 0 then out[1] = 'What you have discovered is not known yet: open the globe once the game has said.' end
	out[#out + 1] = ''
	local mine = ns.Mine()
	out[#out + 1] = ('Flights taken: %d'):format(tonumber(mine.flights) or 0)
	out[#out + 1] = ('Deaths: %d'):format(#Kept('deaths'))
	out[#out + 1] = ('Levels gained: %d'):format(#Kept('levels'))
	local squares = 0
	for _, on in pairs(Kept('steps')) do squares = squares + Count(on) end
	out[#out + 1] = ('Ground walked: %d squares of %d yards'):format(squares, floor(CELL + 0.5))
	out[#out + 1] = ''
	out[#out + 1] = '|cff9d9d9dKept for this character since this version of the globe was installed.|r'
	return out
end

local LEDGER = { 340, 250 }           -- the ledger at least, and at Text Size 100
local LEDGER_RIM = 8                  -- its page lies this far inside it: the room its rim of stone takes (Fittings.lua)
local function Ledger()
	if ledger then return ledger end
	local window = G.Frames()
	ledger = CreateFrame('Frame', nil, window)
	ledger:SetSize(LEDGER[1], LEDGER[2])
	ledger:SetPoint('CENTER', window, 'CENTER', 0, 0)
	ledger:SetFrameLevel(window:GetFrameLevel() + 30)
	ledger:EnableMouse(true)
	-- (its page lies a little inside it: with Gold Buttons a rim of the board's stone shows round the page)
	local back = ledger:CreateTexture(nil, 'BACKGROUND', nil, 2)
	back:SetPoint('TOPLEFT', ledger, 'TOPLEFT', LEDGER_RIM, -LEDGER_RIM)
	back:SetPoint('BOTTOMRIGHT', ledger, 'BOTTOMRIGHT', -LEDGER_RIM, LEDGER_RIM)
	back:SetColorTexture(0.90, 0.84, 0.68, 0.97)
	local edge = ledger:CreateTexture(nil, 'BORDER')
	edge:SetPoint('TOPLEFT', ledger, 'TOPLEFT', LEDGER_RIM + 5, -LEDGER_RIM - 5)
	edge:SetPoint('BOTTOMRIGHT', ledger, 'BOTTOMRIGHT', -LEDGER_RIM - 5, LEDGER_RIM + 5)
	edge:SetColorTexture(0.30, 0.20, 0.10, 0.18)
	ns.GlobeFit(ledger, 'panel', { corner = 16 })
	local title = ledger:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
	ns.GlobeText(title, 'Fonts\\MORPHEUS.TTF', 20, 'plain', 18)
	title:SetTextColor(0.25, 0.14, 0.05)
	title:SetPoint('TOP', ledger, 'TOP', 0, -10 - LEDGER_RIM)
	title:SetText("Explorer's Ledger")
	ledger.title = title
	ledger.body = ledger:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	ns.PanelWords(ledger.body, 'line', 'paper')
	ledger.body:SetJustifyH('LEFT')
	ledger.body:SetJustifyV('TOP')
	local close = CreateFrame('Button', nil, ledger, 'UIPanelCloseButton')
	close:SetPoint('TOPRIGHT', ledger, 'TOPRIGHT', 0, 0)
	close:SetScript('OnClick', function() ledger:Hide() end)
	ns.GlobeFit(close, 'knob')
	return ledger
end

-- The ledger as large as its words are: wider by as much as the text is larger (Text Size), no wider than
-- the window, and as high as its title and its lines are measured to be (more continents, more lines).
local function LayLedger(l, text)
	local window = G.Frames()
	local s = ns.TextScale()
	local wide = max(LEDGER[1], min(floor(LEDGER[1] * s + 0.5), (window:GetWidth() or 600) - 40))
	local room = wide - 40
	l.body:SetWidth(room)
	l.body:SetText(text)
	local head = 10 + LEDGER_RIM + math.ceil(ns.TextHigh(l.title, "Explorer's Ledger")) + 10
	local high = max(LEDGER[2], head + math.ceil(ns.TextHigh(l.body, text, room)) + 12 + LEDGER_RIM)
	l.body:ClearAllPoints()
	l.body:SetPoint('TOPLEFT', l, 'TOPLEFT', 20, -head)
	l:SetSize(wide, high)
	l.wide, l.high = wide, high
end

function ns.ShowLedger()
	ns.Toggle(true)
	local l = Ledger()
	LayLedger(l, table.concat(Lines(), '\n'))
	l:Show()
end
ns.OnSetting(function(key)
	if key == 'globeTextSize' and ledger and ledger:IsShown() then LayLedger(ledger, ledger.body:GetText() or '') end
end)

ns.GlobeOn('tools', function(root)
	root:CreateButton("Explorer's Ledger", function() ns.ShowLedger() end)
end)
function ns.LedgerClose() if ledger then ledger:Hide() end end
function ns.LedgerShown() return ledger and ledger:IsShown() or false end
ns.GlobeOn('hide', ns.LedgerClose)

-- For the checks outside the game.
function ns.StoryState()
	return { deaths = #Kept('deaths'), levels = #Kept('levels'), stipple = shownSteps, waiting = #waiting,
		ledger = ledger and ledger:IsShown() and ledger.body:GetText() or nil,
		ledgerSize = ledger and ledger:IsShown() and { ledger.wide, ledger.high } or nil }
end
