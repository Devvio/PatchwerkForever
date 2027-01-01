-- Globe (Thread): what the marks mean, on the map that is up: Tools > What The Marks Mean.
--
-- A list in the stone panel (Here.lua) of the signs that are in the picture now, those that matter most first: each as it
-- is drawn, what it means, and how many there are. A press rings them all on the map; pressed again, no longer. It goes
-- with the map: turn the globe, zoom, or open another, and it has that one's.
local _, ns = ...
if not (ns.linked and ns.Marks and ns.HereShow and ns.NextState and ns.NameMissed) then return end
local Marks = ns.Marks

local EVERY = 0.7                     -- seconds between two looks at what is in the picture
local OURS = '\\Media\\mark_'
local GOLD = { 1, 0.86, 0.4 }

-- By the picture of ours a mark has; where one means another thing in some place, by where it comes from and its picture;
-- and by where it comes from alone, for those with a picture of the game's.
local PICTURE = {
	ally = 'Held by the Alliance', horde = 'Held by the Horde', allytake = 'The Alliance is taking it', hordetake = 'The Horde is taking it', nobody = 'Held by nobody',
	boss = 'A boss', fallen = 'A boss, fallen', chest = 'A chest', note = 'A note of your own', flag = 'A flag', badge = 'A stop on a route',
	ask = 'A quest to hand in', bang = 'A quest to pick up', person = 'One of your group', dead = 'Dead', grave = 'A spirit healer',
	place = 'A place', door = 'A way in', pin = 'Your map pin', pinoff = 'Your map pin, not tracked', you = 'You', dot = 'A small place',
	boat = 'A boat', zeppelin = 'A zeppelin', tram = 'The tram', lift = 'A lift', flight = 'A flight master', flightoff = 'A flight master, not found yet',
	inn = 'An inn', smith = 'Repairs', trainer = 'A trainer', bank = 'A bank', auction = 'The auction house', stable = 'A stable', shop = 'A shop',
	cave = 'A cave', mine = 'A mine', tower = 'A tower',
}
local SPECIAL = {
	['discover ask'] = 'Not discovered yet', ['quests badge'] = 'A quest of yours', ['steps badge'] = 'A step of your guide', ['steps bang'] = 'A step of your guide', ['stops badge'] = 'A stop on your route',
	['shared badge'] = "A stop on a friend's route", ['social badge'] = 'Players on your friends list or in your guild', ['story badge'] = 'Where you gained a level', ['towns dot'] = 'A town',
	['pings dot'] = 'A ping', ['places door'] = 'A dungeon or a raid', ['folk person'] = 'Somebody who works here', ['houses door'] = 'A house', ['city flag'] = 'A battlemaster', ['city place'] = 'Somebody who works here',
	['city person'] = 'Somebody who works here', ['parts place'] = 'A part of the dungeon', ['waysin door'] = 'A way in or out', ['rooms dot'] = 'A room', ['rares dead'] = 'A rare, dead', ['rares place'] = 'A rare',
	['field place'] = 'A vehicle', ['found place'] = 'The place you looked for', ['given badge'] = 'A mark from your group',
}
local FROM = {
	hearth = 'Your hearthstone', weather = 'The weather', nodes = 'Something to gather', rares = 'A rare', places = 'A place', held = 'A place', field = 'A flag or a vehicle', pins = "Another addon's mark",
	lamps = 'A light in the night', ships = 'A ship on its way', story = 'Where you died or gained a level', given = 'A mark from your group', own = 'A mark of your own', directions = "A guard's directions", flights = 'A flight master',
	death = 'Where you lie', taxi = 'A flight master',
}
-- What the arrows at the picture's edge point to, by the start of their number.
local ARROWS = { { 'next', 'Your next stop' }, { 'zone', 'The next zone that way' }, { 'walk', 'The place you walk to' }, { 'ping', 'A ping' }, { '', 'One of your group' } }

local function Text(v) return type(v) == 'string' and v ~= '' and v or nil end
-- The name of a mark's picture, where it is one of ours.
local function Ours(m)
	local at = type(m.icon) == 'string' and not m.atlas and m.icon:find(OURS, 1, true)
	return at and m.icon:sub(at + #OURS) or nil
end
-- What a mark means; and what those that mean the same have in common.
local function SignOf(m)
	local ours = Ours(m)
	local says = m.source == 'mine' and 'A place of yours' or m.source == 'sent' and 'A place from your group' or ours and SPECIAL[m.source .. ' ' .. ours] or not ours and FROM[m.source] or ours and PICTURE[ours] or FROM[m.source] or Text(m.what) or 'A mark'
	return says, says .. '|' .. (ours or m.source)
end

local lit                             -- the ones that are ringed
local by = {}                         -- the signs as they were last looked at, by what they have in common
-- The signs in the picture: { { says, key, mark (one of them), n, rank }, ... }, those that matter most first.
local function Signs()
	local list = {}
	by = {}
	for _, m in ipairs(Marks.Shown()) do
		if not m.under and not m.glow and m.source ~= 'signs' and m.source ~= 'card' then
			local says, key = SignOf(m)
			local one = by[key]
			if not one then
				one = { says = says, key = key, mark = m, all = {}, rank = 0 }
				by[key], list[#list + 1] = one, one
			end
			one.all[#one.all + 1], one.rank = m, math.max(one.rank, m.rank or 0)
		end
	end
	table.sort(list, function(a, b)
		if a.rank ~= b.rank then return a.rank > b.rank end
		return a.key < b.key
	end)
	return list
end

local LIST = { title = 'What The Marks Mean', flat = true }
function LIST.Lines()
	local out = {}
	for i, one in ipairs(Signs()) do
		if i == 1 then out[1] = { head = true, text = 'In The Picture' } end
		local ours, m = Ours(one.mark), one.mark
		out[#out + 1] = { icon = ours or 'place', file = not ours and not m.atlas and not m.coords and m.icon or nil, tint = (ours or not m.atlas and not m.coords) and m.tint or nil, text = one.says, far = #one.all > 1 and tostring(#one.all) or '',
			does = lit == one.key and 'ring them no longer' or 'ring them on the map', click = function()
				lit = lit ~= one.key and one.key or nil
				Marks.Changed('signs')
				ns.HereFresh()
			end }
	end
	-- the arrows at its edge, and the names
	local more, told = {}, {}
	for id, b in pairs(ns.NextState().pointers) do
		if b:IsShown() then
			for _, arrow in ipairs(ARROWS) do
				if tostring(id):sub(1, #arrow[1]) == arrow[1] then
					if not told[arrow[2]] then
						told[arrow[2]] = true
						more[#more + 1] = { icon = 'point', tint = b.colour, grey = true, text = arrow[2] }
					end
					break
				end
			end
		end
	end
	table.sort(more, function(a, b) return a.text < b.text end)
	if #more > 0 then
		out[#out + 1] = { head = true, text = 'Arrows At The Edge' }
		for _, line in ipairs(more) do out[#out + 1] = line end
	end
	local missed = ns.NameMissed()
	if missed then
		out[#out + 1] = { head = true, text = 'Names' }
		out[#out + 1] = { text = missed .. ' ?', tip = { 'A name with a question mark:', 'you have not been there yet.' }, far = 'not discovered' }
	end
	if #out == 0 then out[1] = { text = ns.SOFT:format('No marks are in the picture.') } end
	return out
end
function ns.MarksMean() ns.HereShow(LIST, ns.Using() ~= 'mouse' or nil) end

-- The rings.
Marks.Source('signs', {
	order = 4, plain = true, every = 1,          -- (some of them move)
	Shown = function() return lit ~= nil end,
	Fill = function(mark)
		for _, m in ipairs(by[lit] and by[lit].all or {}) do
			mark({ on = m.on, u = m.u, v = m.v, p = not m.on and m.p or nil, icon = Marks.Icon('ring'), tint = GOLD, size = (m.size or 16) + 12, dy = m.dy, rank = 1, under = true, keep = true })
		end
	end,
})

-- It goes with the map.
local since, had = 0, nil
ns.GlobeOn('frame', function(elapsed)
	local on = ns.HereShowing() == LIST
	if not on then
		if lit then
			lit = nil
			Marks.Changed('signs')
		end
		return
	end
	since = since + (elapsed or 0)
	if since < EVERY then return end
	since = 0
	local now = {}
	for i, one in ipairs(Signs()) do now[i] = one.key .. #one.all end
	now = table.concat(now, ' ')
	if now == had then return end
	had = now
	if lit then Marks.Changed('signs') end
	ns.HereStale()
end)
ns.GlobeOn('tools', function(root) root:CreateButton('What The Marks Mean', ns.MarksMean) end)
