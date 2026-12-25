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
if type(db) ~= 'table' or type(db.Get) ~= 'function' or type(db.NpcSpots) ~= 'function' then return end

local sqrt, min = math.sqrt, math.min
local EACH = 400                      -- creatures asked about in one frame
local CLOSE = 0.004                   -- how close to go to one of them (as a zone's reach)
local MOST_TRADES, MOST_EACH = 4, 3   -- trades listed at once; and of a trade typed out, this many of the nearest
-- what a player calls a thing, against what is written under those who offer it
local CALLED = { repair = { 'armorer', 'weaponsmith', 'blacksmith', 'armor merchant', 'weapon merchant', 'weapons merchant', 'armor vendor', 'weapon vendor' },
	inn = { 'innkeeper' }, bank = { 'banker' }, auction = { 'auctioneer' }, ['auction house'] = { 'auctioneer' }, ah = { 'auctioneer' },
	stable = { 'stable master' }, food = { 'food & drink', 'food and drink', 'butcher', 'baker' }, ammo = { 'gunsmith', 'bowyer', 'ammunition' } }

local trades = {}                     -- by the trade, in lower case: { name, npcs }
local ids, at                         -- the creatures still to be asked about, and how far that is
local ready = false

local function Begin()
	if ids or not db:Ready() then return end
	local lib = rawget(_G, 'LibQuestieDB')
	local all = type(lib) == 'table' and type(lib.Npc) == 'table' and lib.Npc.GetAllIds
	local ok, list = pcall(all)
	ids, at = ok and type(list) == 'table' and list or {}, 0
	if #ids == 0 then ready = true end
end

-- Some more of them; true when that was the last. (Called each frame by the box, while it is open.)
function ns.ServicesRead()
	Begin()
	if ready or not ids then return false end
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
	end
	at = at + EACH
	ready = at >= #ids
	return ready
end

-- The nearest of a trade, of your side and on your continent: { { name, kind, p, r, yards }, ... }.
local function Nearest(trade, most)
	local c, _, x, y = G.MyPlace()
	if not c then return {} end
	local out = {}
	for _, id in ipairs(trade.npcs) do
		if not db.Friendly or db.Friendly(id) then
			local best
			for _, spot in ipairs(db.NpcSpots(id)) do
				if G.continents[spot[1]] == c then
					local yards = sqrt((spot[2] - x) ^ 2 + (spot[3] - y) ^ 2)
					if not best or yards < best.yards then best = { yards = yards, spot = spot } end
				end
			end
			if best then
				out[#out + 1] = { name = db.Get('Npc', id, 'name') or trade.name, kind = trade.name, yards = best.yards,
					p = Marks.Where(best.spot[1], best.spot[2], best.spot[3]), r = G.FitRadius(CLOSE) }
			end
		end
	end
	table.sort(out, function(a, b) return a.yards < b.yards end)
	for i = #out, most + 1, -1 do out[i] = nil end
	return out
end

-- Whether every word typed begins a word of the trade.
local function Fits(trade, want)
	for word in want:gmatch('%S+') do
		if not (' ' .. trade):find('[%s%p]' .. word:gsub('%p', '%%%0')) then return false end
	end
	return true
end

-- Those who offer what was typed, the nearest of each trade: what is typed out in full first, then your own
-- class's (its trainer), then the nearest.
function ns.ServicesFor(want)
	local found = {}
	local asked = CALLED[want]
	local mine = UnitClass and select(1, UnitClass('player'))
	mine = type(mine) == 'string' and mine:lower() or nil
	for low, trade in pairs(trades) do
		local fits = not asked and Fits(low, want)
		for _, name in ipairs(asked or {}) do fits = fits or low == name end
		if fits then found[#found + 1] = { trade = trade, rank = low == want and 0 or (mine and low:find(mine, 1, true)) and 1 or 2 } end
	end
	local out = {}
	for _, one in ipairs(found) do
		for _, who in ipairs(Nearest(one.trade, #found == 1 and MOST_EACH or 1)) do
			who.rank = one.rank
			out[#out + 1] = who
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
