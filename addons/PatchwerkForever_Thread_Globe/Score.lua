-- Globe (Thread): the score of the battleground you are in: on its scroll, and at the top of What Is Here.
--
-- It is read from what the game itself shows at the top of the screen (C_UIWidgetManager): a line for each side, or one
-- with both. While points are counted up to a number, how fast each side gets them tells who wins, and about when.
local _, ns = ...
if not (ns.linked and ns.FieldUp) then return end
local G, Marks = ns.G, ns.Marks
local Plain = ns.Plain

local WATCHED, LONG = 30, 90          -- seconds of points that tell how fast they come: at least, and at most
local MANY = 100                      -- a game to fewer points than this (three flags) is not one that can be reckoned

local widgets = rawget(_G, 'C_UIWidgetManager') or {}
local pvp = rawget(_G, 'C_PvP') or {}
local kinds = (rawget(_G, 'Enum') or {}).UIWidgetVisualizationType or {}
local ICON, BARS, BOTH = kinds.IconAndText or 0, kinds.DoubleStatusBar or 3, kinds.DoubleIconAndText or 5

local function Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a = pcall(fn, ...)
	return ok and Plain(a) and a or nil
end
local function Text(v) return Plain(v) and type(v) == 'string' and v or '' end
local function Number(v) return Plain(v) and type(v) == 'number' and v or nil end

-- The map of the battleground you are in; nil in none.
function ns.FieldMine()
	local ui = Number(Ask(C_Map.GetBestMapForUnit, 'player'))
	return ns.FIELDS[ui or 0] and ui or nil
end

-- 'Bases: 2  Resources: 1,340/2000' -> 1340, 2000; '1/3' -> 1, 3; '7' -> 7. Nil with no number in it.
local function Points(words)
	words = words:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', ''):gsub('|T.-|t', '')
	local n = 1
	while n > 0 do words, n = words:gsub('(%d)[,.](%d%d%d)', '%1%2') end
	local a, b = words:match('(%d+)%s*/%s*(%d+)')
	if a then return tonumber(a), tonumber(b) end
	local last
	for number in words:gmatch('%d+') do last = tonumber(number) end
	return last
end

-- The two sides' lines as the game has them now: { Alliance = { points, of, words, flag }, Horde = the same }; nil for none.
-- (flag: the game shows a flag beside that side's score, as while one of it carries the other's)
local function Read()
	local set = Ask(widgets.GetTopCenterWidgetSetID)
	local all = set and Ask(widgets.GetAllWidgetsBySetID, set)
	local sides, lines = {}, {}
	local function Put(side, words, points, of, flag)
		if points and not sides[side] then sides[side] = { points = points, of = of, words = words, flag = flag } end
	end
	for _, w in ipairs(type(all) == 'table' and all or {}) do
		if w.widgetType == ICON then
			local info = Ask(widgets.GetIconAndTextWidgetVisualizationInfo, w.widgetID)
			local state = info and Number(info.state)
			if state and state > 0 and Points(Text(info.text)) then
				lines[#lines + 1] = { words = Text(info.text), kit = Text(info.textureKit):lower(), order = Number(info.orderIndex) or 0, id = w.widgetID, flag = state > 1 }
			end
		elseif w.widgetType == BARS then
			local info = Ask(widgets.GetDoubleStatusBarWidgetVisualizationInfo, w.widgetID)
			if info then
				Put('Alliance', '', Number(info.leftBarValue), Number(info.leftBarMax))
				Put('Horde', '', Number(info.rightBarValue), Number(info.rightBarMax))
			end
		elseif w.widgetType == BOTH then
			local info = Ask(widgets.GetDoubleIconAndTextWidgetVisualizationInfo, w.widgetID)
			if info then
				Put('Alliance', Text(info.leftText), Points(Text(info.leftText)))
				Put('Horde', Text(info.rightText), Points(Text(info.rightText)))
			end
		end
	end
	-- (a line says by its picture's name whose it is; where it does not, the first is the Alliance's, as the game has them)
	table.sort(lines, function(a, b)
		if a.order ~= b.order then return a.order < b.order end
		return a.id < b.id
	end)
	for i, line in ipairs(lines) do
		local side = line.kit:find('alliance', 1, true) and 'Alliance' or line.kit:find('horde', 1, true) and 'Horde' or i == 1 and 'Alliance' or i == 2 and 'Horde'
		if side then
			local points, of = Points(line.words)
			Put(side, line.words, points, of, line.flag)
		end
	end
	return sides.Alliance and sides.Horde and sides or nil
end

local now, asked, watched = nil, nil, {}       -- the score; when it was asked for; { when, Alliance, Horde } points as they came
-- The score, asked for once a second at most; nil out of a battleground.
function ns.Score()
	local at = GetTime()
	if asked and at - asked < 1 and at >= asked then return now end
	asked = at
	now = ns.FieldMine() and Read() or nil
	if not now then
		if #watched > 0 then watched = {} end
		return nil
	end
	local last = watched[#watched]
	if last and (now.Alliance.points < last.Alliance or now.Horde.points < last.Horde) then watched = {} end      -- (another game)
	if not last or at - last.when >= 2 then watched[#watched + 1] = { when = at, Alliance = now.Alliance.points, Horde = now.Horde.points } end
	while watched[2] and at - watched[1].when > LONG do table.remove(watched, 1) end
	return now
end

-- How long it has gone on, in seconds; nil where the game does not say.
local function Lasted()
	local secs = Number(Ask(pvp.GetActiveMatchDuration))
	if secs and secs > 0 then return secs end
	local ms = Number(Ask(rawget(_G, 'GetBattlefieldInstanceRunTime')))
	return ms and ms > 0 and ms / 1000 or nil
end
-- The side that has won, once one has.
local function Winner()
	local who = Ask(rawget(_G, 'GetBattlefieldWinner'))
	return who == 0 and 'Horde' or who == 1 and 'Alliance' or nil
end
-- Who gets there first at this rate, and in how many seconds; nil where that cannot be told.
local function Ahead(score)
	local first = watched[1]
	local over = first and GetTime() - first.when or 0
	if over < WATCHED then return nil end
	local who, when
	for _, side in ipairs({ 'Alliance', 'Horde' }) do
		local one = score[side]
		local came = one.points - first[side]
		if one.of and one.of >= MANY and came > 0 then
			local left = (one.of - one.points) * over / came
			if not when or left < when then who, when = side, left end
		end
	end
	return who, when
end

local SIGN = { Alliance = 'ally', Horde = 'horde' }
local function Order()
	local mine = ns.MySide()
	return { mine, mine == 'Horde' and 'Alliance' or 'Horde' }
end
-- The line of the scroll: each side's sign and its points, yours first, then the time (the scroll is narrow: What Is Here
-- has the sides by name); nil with no score.
function ns.ScoreWords(ui)
	if ui ~= ns.FieldMine() then return nil end
	local won = Winner()
	if won then return ('The %s has won'):format(ns.SideName(won)) end
	local score = ns.Score()
	if not score then return nil end
	local out = {}
	for i, side in ipairs(Order()) do out[i] = ('|T%s:0|t %s'):format(Marks.Icon(SIGN[side]), ns.Grouped(score[side].points)) end
	local secs = Lasted()
	if secs then out[3] = ('%d min'):format(secs / 60) end
	return table.concat(out, '  ')
end
-- At the top of What Is Here (Battle.lua).
function ns.ScoreLines(ui, add)
	local score = ui == ns.FieldMine() and ns.Score()
	if not score then return end
	add({ head = true, text = 'The Score' })
	for _, side in ipairs(Order()) do
		local one = score[side]
		add({ icon = SIGN[side], text = ns.SideName(side), far = one.of and ('%s of %s'):format(ns.Grouped(one.points), ns.Grouped(one.of)) or ns.Grouped(one.points),
			tip = one.words ~= '' and { one.words } or nil })
	end
	local who, when = Ahead(score)
	local won, secs = Winner(), Lasted()
	if won then
		add({ text = ('The %s has won'):format(ns.SideName(won)) })
	elseif who then
		add({ text = ('The %s wins'):format(ns.SideName(who)), far = 'in about ' .. ns.Took(when), tip = { 'As fast as the points came', 'in the last minute.' } })
	end
	if secs then add({ text = 'It has gone on for', far = ns.Took(secs) }) end
end

-- It all counts on by itself: once a second while the map of the battleground you are in is up, its list is made again
-- (the score, the flags, the places, how far each is), and its scroll drawn when the score has changed.
local since, said = 0, nil
ns.GlobeOn('frame', function(elapsed)
	since = since + (elapsed or 0)
	if since < 1 then return end
	since = 0
	local d = ns.FieldUp()
	if d and d.ui == ns.FieldMine() then ns.HereStale() end
	local words = d and ns.ScoreWords(d.ui) or nil
	if words == said then return end
	said = words
	if d then G.Changed() end
end)
