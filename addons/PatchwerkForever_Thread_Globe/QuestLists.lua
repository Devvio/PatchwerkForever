-- Globe (Thread): lists of quests that are not yours yet: what there is to pick up in a zone, and what comes soon.
--
--     Quests In The Barrens
--     To Pick Up Now                                     the nearest first
--     Counterattack!, level 20         690 yards west
--     And 12 For Later                                   a page of their own, with what each waits for
--
-- Opened by What Is Here's line of a zone's quests, and by name in Find A Place. A quest pressed is shown where it starts, and
-- its page opens (QuestPage.lua). They are read by QuestLights.lua, a few each frame.
local _, ns = ...
if not (ns.linked and ns.QuestOpen and ns.QuestsOf) then return end
local G, Marks = ns.G, ns.Marks
local db = ns.Base.QuestDB
local Get = db.Get
local GREY = ns.SOFT
local REACH = 0.004
local SECTIONS, LAST = {}, 9          -- of a zone's list, in this order: functions of add, its quests, the zone, { done, all }

local function Name(id) return Get('Quest', id, 'name') or 'Quest' end
local function Level(id)
	local level = Get('Quest', id, 'questLevel')
	return type(level) == 'number' and level > 0 and level or nil
end
local function Need(id)
	local need = Get('Quest', id, 'requiredLevel')
	return type(need) == 'number' and need or 0
end
local function P(one)
	one.p = one.p or Marks.Where(one.spot[1], one.spot[2], one.spot[3])
	return one.p
end

-- A quest as a line: how far its giver is; says: what it waits for, in place of its level.
local function Line(one, says)
	local p, level = P(one), Level(one.id)
	local far, yards = '', nil
	if p then far, yards = ns.AwayFrom(p) end
	if p and not yards then
		local zone = select(2, G.ZoneAt(p))
		far = zone and 'in ' .. G.ZoneName(zone) or ''
	end
	local words = says or level and ('level %d'):format(level)
	return { icon = 'bang', tint = not one.now and { 0.7, 0.66, 0.58 } or nil, key = one.id, text = Name(one.id) .. (words and GREY:format(', ' .. words) or ''), far = far, does = 'show who gives it, and open its page',
		click = function()
			if p then ns.GoToPlace({ name = one.spot.name or Name(one.id), kind = 'Gives ' .. Name(one.id), p = p, reach = REACH }, true) end
			ns.QuestOpen(one.id)
		end }
end
-- The nearest first.
local function Near(list)
	local _, me = G.MyPlace()
	local off = {}
	for _, one in ipairs(list) do off[one] = me and P(one) and -G.Dot(me, P(one)) or 9 end
	table.sort(list, function(a, b)
		if off[a] ~= off[b] then return off[a] < off[b] end
		return a.id < b.id
	end)
	return list
end
local function Of(list, Right)
	local out = {}
	for _, one in ipairs(list) do if Right(one) then out[#out + 1] = one end end
	return out
end
-- What one for later waits for, in words.
local function Waits(id)
	local need = Need(id)
	if need > (ns.MyLevel() or need) then return ('from level %d'):format(need) end
	local first, one = ns.QuestNeeds(id)
	if #first == 0 then return nil end
	return 'after ' .. Name(first[1]) .. (#first > 1 and (one and ' or another' or (' and %d more'):format(#first - 1)) or '')
end

local function Back(words, Show) return { icon = 'point', turn = math.pi / 2, text = 'Back To ' .. words, does = 'go back', click = Show } end
local function Show(title, Lines) ns.HereShow({ title = title, flat = false, Lines = Lines }, ns.Using() ~= 'mouse' or nil) end
local READING = { text = GREY:format('The quests are being read ...') }

function ns.QuestsHere(zone)
	Show('Quests In ' .. G.ZoneName(zone), function()
		local out = {}
		local function add(line) out[#out + 1] = line end
		local list, count = ns.QuestsOf(zone)
		if not list then return { READING } end
		for i = 1, LAST do if SECTIONS[i] then SECTIONS[i](add, list, zone, count) end end
		if #out == 0 then add({ text = GREY:format('Nothing here for you now.') }) end
		return out
	end)
end
-- Those for later, by what they wait for: the lowest level first.
local function Later(zone)
	Show('For Later In ' .. G.ZoneName(zone), function()
		local out = { Back('All Of Them', function() ns.QuestsHere(zone) end) }
		local list = Of(ns.QuestsOf(zone) or {}, function(one) return not one.now end)
		local need = {}
		for _, one in ipairs(list) do need[one] = Need(one.id) * 100 + (Level(one.id) or 0) end
		table.sort(list, function(a, b)
			if need[a] ~= need[b] then return need[a] < need[b] end
			return a.id < b.id
		end)
		for _, one in ipairs(list) do out[#out + 1] = Line(one, Waits(one.id)) end
		return out
	end)
end

-- (a heading and its quests)
local function Head(add, title, list)
	for i, one in ipairs(list) do
		if i == 1 then add({ head = true, text = title }) end
		add(Line(one, not one.now and Waits(one.id) or nil))
	end
end
SECTIONS[1] = function(add, list) Head(add, 'To Pick Up Now', Near(Of(list, function(one) return one.now end))) end
SECTIONS[9] = function(add, list, zone)
	local n = #Of(list, function(one) return not one.now end)
	if n > 0 then add({ icon = 'bang', apart = true, tint = { 0.7, 0.66, 0.58 }, text = ns.Count(n, '1 More For Later', '%d More For Later'), does = 'list them, with what each waits for', click = function() Later(zone) end }) end
	local open = rawget(_G, 'PatchwerkForever_Thread_Routes_ZoneOpen')
	local ui = open and ns.MapOfZone(zone)
	if ui then add({ icon = 'note', text = "Routes' List Of Them", does = "open the window of the zone's quests, to plan a route", click = function() ns.Try('the zone quests', open, ui) end }) end
end
local function There() return ns.LoreKnown() and ns.ZoneMeant() and G.ZoneName(ns.ZoneMeant()) end
ns.FindPage('Quests To Pick Up', 'new quests available', There, function() ns.QuestsHere(ns.ZoneMeant()) end)
