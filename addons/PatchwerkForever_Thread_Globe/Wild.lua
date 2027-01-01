-- Globe (Thread): who lives in a zone, out of QuestieDB: every creature that stands there, with its levels, how it takes to
-- you, and where. What Is Here leads to the list of them (Who Lives Here), and the files after this one draw on it:
-- Land.lua (the levels of the land), Card.lua (who lives on a spot).
--
--     ns.WildIn(zone)       { { name, ids, id, low, high, rank, how, trade, n, spots }, ... } of a zone of the globe's, or nil while it
--                           is being read (ns.WildNew then tells those who wait). how: 'foe' attacks you, 'calm' only when attacked, 'ours', 'theirs'
--     ns.WildFor(one)       how one is to you: 'grey' no match, 'even' for your level, 'strong', 'group' elite
--
-- A zone is read when it is asked for, a few creatures each frame, and the last few zones are kept.
local _, ns = ...
if not (ns.linked and ns.G and ns.HereShow and ns.LoreOpen) then return end
local G = ns.G
local db = ns.Base.QuestDB
local Get = db.Get
local GREY = ns.SOFT

local EACH_ID, EACH = 1500, 40        -- numbers sorted into zones in a frame; creatures read in a frame
local KEPT = 8                        -- zones kept
local SPREAD = 8                      -- levels between the lowest and the highest of one name, at most
local EVEN, WEAK = 3, 6               -- so many levels above you is too strong; so many below no match

local byArea, at                      -- the creatures of each area by number; how far that is read
local zones, order, asked = {}, {}, nil
local waiting = {}
-- Called when a zone asked for has been read.
function ns.WildNew(fn) waiting[#waiting + 1] = fn end

-- What is no creature, but something the game puts there for itself.
local function Real(name) return name and not name:find('[%[%]%(]') and not name:find('Trigger') and not name:find('Invisible') and not name:find('Dummy') end

local function How(id, trade)
	local to = Get('Npc', id, 'friendlyToFaction')
	if type(to) ~= 'string' then return 'foe' end
	if to == 'AH' and (Get('Npc', id, 'npcFlags') or 0) == 0 and not trade then return 'calm' end
	return db.Friendly(id) and 'ours' or 'theirs'
end

local function Read()
	if not byArea then byArea, at = {}, 0 end
	local all = db.Ids('Npc')
	if at < #all then
		for i = at + 1, math.min(at + EACH_ID, #all) do
			local area = Get('Npc', all[i], 'zoneID')
			if area and area > 0 then
				byArea[area] = byArea[area] or {}
				table.insert(byArea[area], all[i])
			end
		end
		at = at + EACH_ID
		return
	end
	local z = asked
	local ids = byArea[z.area] or {}
	for i = z.at + 1, math.min(z.at + EACH, #ids) do
		local id = ids[i]
		local name = Get('Npc', id, 'name')
		local spots = Real(name) and db.NpcSpots(id) or {}
		if #spots > 0 then
			local low, high = Get('Npc', id, 'minLevel') or 0, Get('Npc', id, 'maxLevel') or 0
			local trade = Get('Npc', id, 'subName')
			trade = type(trade) == 'string' and trade ~= '' and trade or nil
			local one = z.named[name]
			if not one then
				one = { name = name, id = id, ids = {}, low = low, high = high, rank = ns.CreatureRank(id), how = How(id, trade), trade = trade, n = 0, spots = {} }
				z.named[name], z.list[#z.list + 1] = one, one
			end
			one.ids[#one.ids + 1] = id
			-- (several of a name are of about one level; one that is far off is another creature that is called the same)
			if math.max(one.high, high) - math.min(one.low, low) <= SPREAD then one.low, one.high = math.min(one.low, low), math.max(one.high, high) end
			for _, spot in ipairs(spots) do
				one.n = one.n + 1
				one.spots[one.n] = spot
			end
		end
	end
	z.at = z.at + EACH
	if z.at >= #ids then
		z.ready, z.named, asked = true, nil, nil
		for _, fn in ipairs(waiting) do fn() end
	end
end
ns.GlobeOn('frame', function() if asked and db:Ready() then Read() end end)

function ns.WildIn(zone)
	local area = zone and zone.id
	if not (area and ns.LoreKnown()) then return nil end
	local z = zones[area]
	if not z then
		if #order >= KEPT then zones[table.remove(order, 1)] = nil end
		z = { area = area, at = 0, list = {}, named = {} }
		zones[area], order[#order + 1] = z, area
	end
	if not z.ready then asked = z end
	return z.ready and z.list or nil
end

-- The same only if it has been read already: nothing is asked for.
function ns.WildKnown(zone)
	local z = zone and zone.id and zones[zone.id]
	return z and z.ready and z.list or nil
end

function ns.WildFor(one)
	local me = ns.MyLevel() or 1
	if one.rank and one.rank ~= 'rare' and one.high > me - 10 then return 'group' end
	if one.low > me + EVEN then return 'strong' end
	return one.high < me - WEAK and 'grey' or 'even'
end
-- Whether it is one to fight at all: no people of your side, nothing that hops about the grass, and nothing that is of any
-- level (a cat of 7 to 30 is somebody's).
function ns.WildGame(one) return one.high - one.low <= 15 and (one.how == 'foe' or one.how == 'theirs' or one.how == 'calm' and one.high > 1) end

---------------------------------------------------------------------------
-- Who Lives Here
---------------------------------------------------------------------------
-- What is for your level stands in the list; the others are behind a line each, above it: many creatures live in a zone.
local PARTS = { { 'few', 'One Of A Kind' }, { 'rare', 'Rare' }, { 'strong', 'Too Strong For You' }, { 'group', 'For More Than One' }, { 'grey', 'No Match For You' } }
local PART = {}
for _, one in ipairs(PARTS) do PART[one[1]] = one[2] end
local FEW = 4                         -- with no more places than this it is somebody, not a kind

local function Levels(one) return ns.LevelsText(one.low, one.high, '') end
local function Line(one)
	local rare = one.rank and one.rank:find('rare')
	local met = rare and ns.RareMet(one.ids)
	return { icon = rare and (met == 'slain' and 'done' or met and 'ask' or 'place') or nil, text = one.name .. (one.rank and one.rank ~= 'rare' and GREY:format(', ' .. one.rank) or ''), far = Levels(one), key = one.name,
		tip = { ns.PlacesSaid(one.n), one.how == 'calm' and 'Attacks only when attacked.' or one.how == 'theirs' and 'Of the other side.' or rare and ns.RareMetSays(one.ids) or nil }, does = 'open its page',
		click = function() ns.LoreOpen('Npc', one.ids, one.name) end }
end

-- The creatures of a zone one would fight, sorted into those parts (and 'even'); nil while they are read.
function ns.WildParts(zone)
	local list = ns.WildIn(zone)
	if not list then return nil end
	local parts = { even = {}, few = {}, rare = {}, strong = {}, group = {}, grey = {} }
	for _, one in ipairs(list) do
		if ns.WildGame(one) then
			local part = one.rank and one.rank:find('rare') and 'rare' or ns.WildFor(one)
			if part == 'even' and one.n <= FEW then part = 'few' end
			table.insert(parts[part], one)
		end
	end
	for _, some in pairs(parts) do
		table.sort(some, function(a, b)
			if a.high ~= b.high then return a.high < b.high end
			return a.name < b.name
		end)
	end
	return parts
end

local page
function ns.WildHere(zone, part)
	page = { Lines = function()
		local parts, out = ns.WildParts(zone), {}
		if not parts then return { { text = GREY:format('Looking who lives there ...') } } end
		if part then out[1] = { icon = 'point', turn = math.pi / 2, text = 'Back To All Of Them', does = 'go back', click = function() ns.WildHere(zone) end } end
		if not part then
			for _, one in ipairs(PARTS) do
				if #parts[one[1]] > 0 then
					out[#out + 1] = { icon = 'next', text = one[2], far = tostring(#parts[one[1]]), does = 'list them', click = function() ns.WildHere(zone, one[1]) end }
				end
			end
			out[#out + 1] = { text = ns.Get('globeLevels') and 'Color The Land No Longer' or 'Color The Land By Level', does = 'tint each stretch of the ground by who lives there', click = function()
				ns.Set('globeLevels', not ns.Get('globeLevels'))
				ns.HereFresh()
			end }
			if #parts.even > 0 then out[#out + 1] = { head = true, text = 'For Your Level' } end
		end
		if ns.FightLine and (not part and #parts.even > 0 or part == 'group') then table.insert(out, part and 2 or 1, ns.FightLine(zone, part)) end
		if part == 'rare' or part == 'group' then
			local words = PART[part] .. ' In ' .. G.ZoneName(zone)
			local on = ns.LoreShows() == words
			out[#out + 1] = { icon = 'ring', tint = { 1.00, 0.62, 0.16 }, text = on and 'Show Them No Longer' or 'Show Them All', does = on and 'take their places off the globe' or 'mark every place of theirs, each by its name', click = function()
				local groups = {}
				for i, one in ipairs(parts[part]) do groups[i] = { kind = 'Npc', ids = one.ids, name = one.name, says = ('%s, %s'):format(one.low < one.high and ('level %d-%d'):format(one.low, one.high) or ('level %d'):format(one.high), one.rank or '') } end
				if on then ns.LoreShow(nil) else ns.LoreShow(words, groups, function() ns.WildHere(zone, part) end) end
				ns.HereFresh()
			end }
		end
		for _, one in ipairs(parts[part or 'even']) do out[#out + 1] = Line(one) end
		if #out == 0 then out[1] = { text = GREY:format('Nothing that one would fight.') } end
		return out
	end }
	page.title = (part and PART[part] or 'Who Lives') .. ' In ' .. G.ZoneName(zone)
	ns.HereShow(page, ns.Using() ~= 'mouse' or nil)
end
ns.WildNew(function() if ns.HereShowing() == page then ns.HereStale() end end)

-- The line of What Is Here that leads to it, with how many are for you once that is known.
function ns.WildLine(zone)
	if not (ns.LoreKnown() and zone and zone.id) then return nil end
	local parts = ns.WildParts(zone)
	if parts and #ns.WildIn(zone) == 0 then return nil end
	return { icon = 'dead', text = 'Who Lives Here', far = parts and #parts.even > 0 and ('%d for your level'):format(#parts.even) or '', does = 'list them by level', click = function() ns.WildHere(zone) end }
end
ns.WildNew(ns.HereStale)
local function There() return ns.LoreKnown() and ns.ZoneMeant() and G.ZoneName(ns.ZoneMeant()) end
ns.FindPage('Who Lives Here', 'creatures levels elites', There, function() ns.WildHere(ns.ZoneMeant()) end)
ns.FindPage('Rares', 'rare creatures', There, function() ns.WildHere(ns.ZoneMeant(), 'rare') end)
