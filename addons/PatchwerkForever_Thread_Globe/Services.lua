-- Globe (Thread): who offers what: innkeepers, trainers, bankers, merchants. For Find A Place (Find.lua).
--
-- QuestieDB, where it is installed, knows every creature with the trade written under its name ("Innkeeper",
-- "Warrior Trainer", "Reagent Vendor"). Those trades are read once a session, a few creatures a frame while
-- the box to find a place is open, and then answer what is typed: the nearest of your side on your continent.
-- Without QuestieDB there is nothing here.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks
local db = ns.Base and ns.Base.QuestDB
-- (without it nobody is known, and that is all there is to know)
function ns.WorkersKnown() return false end
function ns.Workers() return {}, true end
function ns.ServicesRead() return false end
function ns.ServicesThat() return {}, true end
-- What shows them says so: wanted() while it does, changed() once more is known of them (WorkersNew). They are read a
-- little each frame while anybody wants them, once a session.
local views = {}
function ns.WorkersFor(wanted, changed) views[#views + 1] = { wanted, changed } end
function ns.WorkersNew() for _, view in ipairs(views) do view[2]() end end
ns.MENDS = { 'armorer', 'weaponsmith', 'blacksmith', 'armor merchant', 'weapon merchant', 'weapons merchant', 'armor vendor', 'weapon vendor' }      -- (who mends what you wear, by trade)
if type(db) ~= 'table' or type(db.Get) ~= 'function' or type(db.NpcSpots) ~= 'function' then return end

local sqrt, min, floor = math.sqrt, math.min, math.floor
local EACH = 400                      -- creatures asked about in one frame
local CLOSE = 0.004                   -- how close to go to one of them (as a zone's reach)
local MOST_TRADES, MOST_EACH = 4, 3   -- trades listed at once; and of a trade typed out, this many of the nearest
-- what a player calls a thing, against what is written under those who offer it
local CALLED = { repair = ns.MENDS,
	inn = { 'innkeeper' }, bank = { 'banker' }, auction = { 'auctioneer' }, ['auction house'] = { 'auctioneer' }, ah = { 'auctioneer' },
	stable = { 'stable master' }, food = { 'food & drink', 'food and drink', 'butcher', 'baker' }, ammo = { 'gunsmith', 'bowyer', 'ammunition' } }

local trades = {}                     -- by the trade, in lower case: { name, npcs }
-- What the game itself says they do, whatever is written under their name: by its number for it, { name, npcs }.
local DO = { sells = { 4, 'Merchant' }, inn = { 128, 'Innkeeper' }, stable = { 8192, 'Stable Master' }, repairs = { 16384, 'Repairs' }, raises = { 32, 'Spirit Healer' } }
local does = {}
for what, one in pairs(DO) do does[what] = { bit = one[1], name = one[2], npcs = {} } end
local ids, at                         -- the creatures still to be asked about, and how far that is
local ready = false

local function Begin()
	if ids or not db:Ready() then return end
	local lib = ns.QuestieLib()
	local all = type(lib) == 'table' and type(lib.Npc) == 'table' and lib.Npc.GetAllIds
	local ok, list = pcall(all)
	ids, at = ok and type(list) == 'table' and list or {}, 0
	if #ids == 0 then ready = true end
end

-- Where those of a trade stand, of your side: { { id, map, x, y }, ... }, worked out once.
local function Stands(trade)
	if trade.stands then return trade.stands end
	local stands = {}
	for _, id in ipairs(trade.npcs) do
		if not db.Friendly or db.Friendly(id) then
			for _, spot in ipairs(db.NpcSpots(id)) do stands[#stands + 1] = { id, spot[1], spot[2], spot[3] } end
		end
	end
	if ready then trade.stands = stands end        -- (not while they are still being read)
	return stands
end

-- All of your side who offer something, by land: { { id, trade, x, y }, ... }; placed a few trades a frame once all are read.
local on, left = {}, nil
local SPOTS = 40                      -- places worked out in one frame, about
local function Place()
	if not left then
		left = {}
		for _, trade in pairs(trades) do left[#left + 1] = trade end
	end
	local done = 0
	while done < SPOTS and #left > 0 do
		local trade = table.remove(left)
		for _, stand in ipairs(Stands(trade)) do
			on[stand[2]] = on[stand[2]] or {}
			local list = on[stand[2]]
			list[#list + 1] = { id = stand[1], trade = trade.name, x = stand[3], y = stand[4] }
			if ns.WorkerPlaced then ns.WorkerPlaced(stand[2], list[#list]) end
			done = done + 1
		end
	end
	return #left == 0
end
-- Whether QuestieDB is there to ask; those of a land; and whether they are all there yet.
function ns.WorkersKnown() return db:Ready() and true or false end
function ns.Workers(land) return on[land] or {}, left ~= nil and #left == 0 or not ns.WorkersKnown() end
function ns.WorkerName(id) return db.Get('Npc', id, 'name') end

-- Some more of them read, and then placed; true when either is done.
function ns.ServicesRead()
	Begin()
	if ready then return not (left and #left == 0) and Place() end
	if not ids then return false end
	for i = at + 1, min(at + EACH, #ids) do
		local trade = db.Get('Npc', ids[i], 'subName')
		if type(trade) == 'string' and trade ~= '' then
			local low = trade:lower()
			local t = trades[low]
			if not t then
				t = { name = trade, npcs = {} }
				trades[low] = t
			end
			t.npcs[#t.npcs + 1] = ids[i]
		end
		local flags = db.Get('Npc', ids[i], 'npcFlags')
		if type(flags) == 'number' and flags > 1 then
			for _, one in pairs(does) do
				if floor(flags / one.bit) % 2 == 1 then one.npcs[#one.npcs + 1] = ids[i] end
			end
		end
	end
	at = at + EACH
	ready = at >= #ids
	return ready
end

ns.GlobeOn('frame', function()
	if left and #left == 0 or not ns.WorkersKnown() then return end
	for _, view in ipairs(views) do
		if view[1]() then
			if ns.ServicesRead() then ns.WorkersNew() end
			return
		end
	end
end)

-- The nearest of a trade, of your side and on your continent: { { name, kind, p, reach, yards }, ... }.
local function Nearest(trade, most)
	local c, _, x, y = G.MyPlace()
	if not c then return {} end
	local best, near = {}, {}             -- (each one's nearest spot; and them all)
	for _, stand in ipairs(Stands(trade)) do
		if G.continents[stand[2]] == c then
			local far = (stand[3] - x) ^ 2 + (stand[4] - y) ^ 2
			local one = best[stand[1]]
			if not one then
				one = { far = far, stand = stand }
				best[stand[1]], near[#near + 1] = one, one
			elseif far < one.far then
				one.far, one.stand = far, stand
			end
		end
	end
	table.sort(near, function(a, b) return a.far < b.far end)
	local out = {}
	for i = 1, min(most, #near) do
		local s = near[i].stand
		out[i] = { id = s[1], name = db.Get('Npc', s[1], 'name') or trade.name, kind = trade.name, yards = sqrt(near[i].far), p = Marks.Where(s[2], s[3], s[4]), reach = CLOSE }
	end
	return out
end

-- The nearest who do what (DO), of your side and on your continent, and whether all are read.
function ns.ServicesThat(what, most) return Nearest(does[what], most or 1), ready end
-- The same of a list of creatures you have.
function ns.NearestOf(npcs, kind, most) return Nearest({ name = kind, npcs = npcs }, most or 1) end

-- Whether every word typed (as patterns) begins a word of the trade.
local function Fits(trade, words)
	trade = ' ' .. trade
	for _, word in ipairs(words) do
		if not trade:find(word) then return false end
	end
	return true
end

-- The trades there are, by what is typed for them: { [words] = ... } (Letters.lua).
function ns.ServiceWords() return trades end

-- Those who offer what was typed, the nearest of each trade: what is typed out in full first, then your own
-- class's (its trainer), then the nearest. most: so many of each trade; Right(one): whether one will do.
function ns.ServicesAll() return ready end
function ns.ServicesFor(want, most, Right)
	local found = {}
	local asked = CALLED[want]
	local mine = UnitClass and select(1, UnitClass('player'))
	mine = type(mine) == 'string' and mine:lower() or nil
	local function Offer(low, trade)
		found[#found + 1] = { trade = trade, rank = low == want and 0 or (mine and low:find(mine, 1, true)) and 1 or 2 }
	end
	if want == 'repair' and #does.repairs.npcs > 0 then
		Offer(want, does.repairs)                         -- (by what they do, not by what they are called)
	elseif asked then
		for _, low in ipairs(asked) do
			if trades[low] then Offer(low, trades[low]) end
		end
	else
		local words = {}
		for word in want:gmatch('%S+') do words[#words + 1] = '[%s%p]' .. word:gsub('%p', '%%%0') end
		for low, trade in pairs(trades) do
			if Fits(low, words) then Offer(low, trade) end
		end
	end
	local out = {}
	for _, one in ipairs(found) do
		for _, who in ipairs(Nearest(one.trade, most or #found == 1 and MOST_EACH or 1)) do
			if not Right or Right(who) then
				who.rank = one.rank
				who.kind = one.trade == does.repairs and db.Get('Npc', who.id, 'subName') or who.kind
				out[#out + 1] = who
			end
		end
	end
	table.sort(out, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		return a.yards < b.yards
	end)
	for i = #out, MOST_TRADES + 1, -1 do out[i] = nil end
	return out
end

-- Before anything is typed: the nearest innkeeper, the nearest who repairs, and your class's nearest trainer.
function ns.ServicesUsual()
	local out = {}
	local class = UnitClass and select(1, UnitClass('player'))
	for _, want in ipairs({ 'innkeeper', 'repair', type(class) == 'string' and (class:lower() .. ' trainer') or 'trainer' }) do
		out[#out + 1] = ns.ServicesFor(want)[1]
	end
	return out
end
