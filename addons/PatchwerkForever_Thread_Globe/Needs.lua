-- Globe (Thread): what you need before you go on: worn armor, full bags, arrows running out, with the nearest who can help.
--
--     Your armor is worn, 32% left                       260 yards south
--     Your bags are full, 2 places free                   90 yards west
--
-- Over What Is Here of any zone while you are out in the world, and gone once it is seen to. Each line goes to the nearest of
-- your side who can help: by QuestieDB, or without it one you have dealt with yourself (Met.lua).
local _, ns = ...
if not (ns.linked and ns.HereShow and ns.WorkersFor and ns.ServicesThat) then return end
local G, Marks = ns.G, ns.Marks
local Ask, NumberOf = ns.Ask, ns.NumberOf

local WORN = 0.35                     -- of a piece's strength: less is said
local FULL = 2                        -- free places in the bags: so few is said
local CLOSE = 0.004
-- What can be needed, in the order it is said: functions giving { key, icon, text, short (in a few words), Who (the nearest), tip } or nil.
local NEEDS = {}

-- The nearest you have dealt with whose trade holds one of the words.
local function Dealt(words)
	local c, _, x, y = G.MyPlace()
	local best, off
	for map in pairs(c and ns.Met and G.continents or {}) do
		for _, one in ipairs(G.continents[map] == c and ns.Met(map) or {}) do
			local low, far = (one.trade or ''):lower(), (one.x - x) ^ 2 + (one.y - y) ^ 2
			for _, word in ipairs(words) do
				if low:find(word, 1, true) and (not off or far < off) then best, off = { name = one.name or one.trade, kind = one.trade, p = Marks.Where(map, one.x, one.y), reach = CLOSE }, far end
			end
		end
	end
	return best
end
-- The nearest who do a thing (Services.lua); nil, and whether they are still being read.
local function Who(what, words)
	return function()
		if not ns.WorkersKnown() then return Dealt(words) end
		local near, whole = ns.ServicesThat(what, 1)
		return near[1], not whole
	end
end

-- (the weakest piece, by the game's own count of it; nothing is said of one that cannot be worn down)
NEEDS[1] = function()
	local least
	for slot = 1, 18 do
		local ok, now, most = pcall(GetInventoryItemDurability or error, slot)
		now, most = ok and NumberOf(now), ok and NumberOf(most)
		if now and most and most > 0 then least = math.min(least or 1, now / most) end
	end
	if not least or least > WORN then return nil end
	return { key = 'repair', icon = 'smith', text = least <= 0 and 'Something you wear is broken' or ('Your armor is worn, %d%% left'):format(math.ceil(least * 100)), short = 'repairs',
		tip = { 'Of the piece that is worst.' }, Who = Who('repairs', ns.MENDS) }
end
-- (only bags that hold anything: not a quiver or a bag for herbs)
NEEDS[2] = function()
	local bags = rawget(_G, 'C_Container') or {}
	local free, any = 0, false
	for bag = 0, 4 do
		local ok, n, family = pcall(bags.GetContainerNumFreeSlots or error, bag)
		n, family = ok and NumberOf(n), ok and NumberOf(family)
		if n and (family or 0) == 0 then free, any = free + n, any or (NumberOf(Ask(bags.GetContainerNumSlots, bag)) or 0) > 0 end
	end
	if not any or free > FULL then return nil end
	return { key = 'bags', icon = 'shop', text = free == 0 and 'Your bags are full' or ns.Count(free, 'Your bags have 1 place left', 'Your bags have %d places left'), short = 'a merchant', tip = { 'Any merchant will do.' }, Who = Who('sells', { 'vendor', 'merchant', 'shop', 'goods' }) }
end
-- (a hunter's: what is in the quiver's own place)
local AMMO, SOME = { [2] = { 2512, 2515, 3030, 11285 }, [3] = { 2516, 2519, 3033, 11284 } }, 200      -- arrows and bullets that are sold, the weakest first
NEEDS[3] = function()
	if select(2, Ask(UnitClass, 'player')) ~= 'HUNTER' then return nil end
	local db = ns.Base.QuestDB
	local weapon = NumberOf(Ask(GetInventoryItemID, 'player', 18))
	local instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
	if not weapon then return nil end
	local ok, _, _, _, _, _, _, sub = pcall(instant or error, weapon)
	local gun = ok and sub == 3                          -- (the game's number for guns; bows and crossbows take arrows)
	local list = AMMO[gun and 3 or 2]
	local id, n = NumberOf(Ask(GetInventoryItemID, 'player', 0)), NumberOf(Ask(GetInventoryItemCount, 'player', 0))
	if not id then n = 0 end
	if not n or n >= SOME then return nil end
	return { key = 'ammo', icon = 'shop', text = n == 0 and (gun and 'You have no bullets' or 'You have no arrows') or ns.Count(n, '1 shot left', '%d shots left'), short = 'arrows', Who = function()
		if not ns.WorkersKnown() then return Dealt({ 'bowyer', 'gunsmith', 'fletcher' }) end
		local best
		for _, item in ipairs(list) do if (db.Get('Item', item, 'requiredLevel') or 0) <= (ns.MyLevel() or 1) then best = item end end
		return ns.NearestOf(db.Get('Item', best or list[1], 'vendors') or {}, 'Sells ' .. (db.Get('Item', best or list[1], 'name') or 'Arrows'), 1)[1]
	end }
end

-- What you need now: { { key, icon, text, tip, who (the nearest: { name, kind, p }, or nil) }, ... }; nothing where you are not in the world.
local waiting = false
function ns.Needs()
	local out = {}
	waiting = false
	if not G.MyPlace() or UnitIsDeadOrGhost and Ask(UnitIsDeadOrGhost, 'player') then return out end
	for _, Need in ipairs(NEEDS) do
		local one = Need()
		if one then
			local more
			one.who, more = one.Who()
			waiting = waiting or more or false
			out[#out + 1] = one
		end
	end
	return out
end
-- As lines of What Is Here.
function ns.NeedLines(add)
	local all = ns.Needs()
	for i, one in ipairs(all) do
		if i == 1 then add({ head = true, text = 'You Need' }) end
		local who = one.who
		add({ icon = one.icon, tint = { 1.00, 0.62, 0.36 }, key = one.key, text = one.text, far = who and (ns.AwayFrom(who.p)) or '', tip = who and { who.name .. ', ' .. who.kind } or one.tip,
			does = who and 'show the nearest who can help' or nil, click = who and function() ns.GoToPlace(who, true) end or nil })
	end
	return #all
end

-- (who can help is read only while there is something to help with: a few creatures each frame, Services.lua)
ns.WorkersFor(function() return waiting end, ns.HereStale)
for _, event in ipairs({ 'UPDATE_INVENTORY_DURABILITY', 'BAG_UPDATE_DELAYED', 'PLAYER_EQUIPMENT_CHANGED', 'PLAYER_ALIVE', 'PLAYER_UNGHOST' }) do Marks.On(event, ns.HereStale) end
