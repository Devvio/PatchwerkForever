-- Globe (Thread): what there is to gather in a zone: herbs and ore, schools of fish, chests. The list of it is What Grows Here
-- (from What Is Here); each with the skill it asks for, in the color your own skill gives it.
--
--     ns.GrowIn(zone)        { { name, what = 'ore', skill, item, ids, n, spots() }, ... } by what and skill; nil without QuestieDB
--     ns.GrowOf(ids)         what one of those numbers is: { name, what, skill, item }, or nil
--     ns.GrowSays(one)       its color for you, and that in words: 'Asks for 65: you have 40.'
--     ns.MySkill(what)       your skill in it and the most it can come to now; nil where you have not learned it
--
-- Where they stand is QuestieDB's. What they ask for are the game's own numbers, as they have been since the first of its days:
-- where Forever has a plant or a vein of its own, none is told.
local _, ns = ...
if not (ns.linked and ns.G and ns.LoreOpen and ns.WildHere) then return end
local G, Marks = ns.G, ns.Marks
local db = ns.Base.QuestDB
local Get, Ask = db.Get, ns.Ask
local GREY = ns.SOFT

-- { name, skill, the item had from it }
local KINDS = {
	ore = { { 'Copper Vein', 1, 2770 }, { 'Poor Copper Vein', nil, 2770 }, { 'Tin Vein', 65, 2771 }, { 'Silver Vein', 75, 2775 }, { 'Lesser Bloodstone Deposit', 75, 4278 }, { 'Ooze Covered Silver Vein', 75, 2775 },
		{ 'Incendicite Mineral Vein', 65, 3340 }, { 'Iron Deposit', 125, 2772 }, { 'Indurium Mineral Vein', 150, 5833 }, { 'Gold Vein', 155, 2776 }, { 'Ooze Covered Gold Vein', 155, 2776 },
		{ 'Mithril Deposit', 175, 3858 }, { 'Ooze Covered Mithril Deposit', 175, 3858 }, { 'Truesilver Deposit', 230, 7911 }, { 'Ooze Covered Truesilver Deposit', 230, 7911 }, { 'Dark Iron Deposit', 230, 11370 },
		{ 'Small Thorium Vein', 245, 10620 }, { 'Ooze Covered Thorium Vein', 245, 10620 }, { 'Rich Thorium Vein', 275, 10620 }, { 'Ooze Covered Rich Thorium Vein', 275, 10620 }, { 'Heavy Thorium Vein', nil, 10620 }, { 'Starsilver Vein' } },
	herb = { { 'Peacebloom', 1, 2447 }, { 'Wilted Peacebloom', nil, 2447 }, { 'Silverleaf', 1, 765 }, { 'Stunted Silverleaf', nil, 765 }, { 'Earthroot', 15, 2449 }, { 'Mageroyal', 50, 785 }, { 'Briarthorn', 70, 2450 },
		{ 'Stranglekelp', 85, 3820 }, { 'Bruiseweed', 100, 2453 }, { 'Wild Steelbloom', 115, 3355 }, { 'Grave Moss', 120, 3369 }, { 'Kingsblood', 125, 3356 }, { 'Liferoot', 150, 3357 }, { 'Fadeleaf', 160, 3818 },
		{ 'Goldthorn', 170, 3821 }, { "Khadgar's Whisker", 185, 3358 }, { 'Wintersbite', 195, 3819 }, { 'Firebloom', 205, 4625 }, { 'Purple Lotus', 210, 8831 }, { "Arthas' Tears", 220, 8836 }, { 'Sungrass', 230, 8838 },
		{ 'Blindweed', 235, 8839 }, { 'Ghost Mushroom', 245, 8845 }, { 'Gromsblood', 250, 8846 }, { 'Golden Sansam', 260, 13464 }, { 'Dreamfoil', 270, 13463 }, { 'Mountain Silversage', 280, 13465 },
		{ 'Plaguebloom', 285, 13466 }, { 'Icecap', 290, 13467 }, { 'Black Lotus', 300, 13468 }, { 'Demonsage' } },
	fish = { { 'School of Fish' }, { 'Oily Blackmouth School' }, { 'Firefin Snapper School' }, { 'Sagefish School' }, { 'Greater Sagefish School' }, { 'School of Deviate Fish' }, { 'School of Tastyfish' }, { 'Floating Wreckage' },
		{ 'Floating Debris' }, { 'Misty Reed Mahi Mahi Fishing Location' }, { 'Savage Coast Blue Sailfin Fishing Location' }, { "Sar'theris Striker Fishing Location" }, { 'Feralas Ahi Fishing Location' } },
	chest = { { 'Battered Chest' }, { 'Dented Chest' }, { 'Tattered Chest' }, { 'Rusty Chest' }, { 'Solid Chest' }, { 'Large Battered Chest' }, { 'Large Iron Bound Chest' }, { 'Large Solid Chest' }, { 'Large Mithril Bound Chest' },
		{ 'Large Darkwood Chest' }, { 'Giant Clam' }, { 'Giant Softshell Clam' } },
	lock = { { 'Battered Footlocker' }, { 'Waterlogged Footlocker' }, { 'Dented Footlocker' }, { 'Mossy Footlocker' }, { 'Scarlet Footlocker' }, { 'Small Lockbox' }, { 'Rusty Lockbox' } },
}
local PARTS = { { 'ore', 'Ore', 'Mining' }, { 'herb', 'Herbs', 'Herbalism' }, { 'fish', 'Schools Of Fish' }, { 'chest', 'Chests' }, { 'lock', 'Locked Boxes' } }
local LINES = { ore = 186, herb = 182, fish = 356, skin = 393 }

---------------------------------------------------------------------------
-- Your skill
---------------------------------------------------------------------------
local skills                          -- { [skill line] = { rank, most, name, icon } }; asked for again when the game says they changed
function ns.MySkills()
	if skills then return skills end
	skills = {}
	local list, info = rawget(_G, 'GetProfessions'), rawget(_G, 'GetProfessionInfo')
	if type(list) ~= 'function' or type(info) ~= 'function' then return skills end
	local got = { pcall(list) }
	for i = 2, 12 do
		if got[1] and ns.NumberOf(got[i]) then
			local ok, name, icon, rank, most, _, _, line = pcall(info, got[i])
			if ok and ns.NumberOf(line) and ns.NumberOf(rank) then skills[line] = { rank = rank, most = ns.NumberOf(most) or rank, name = ns.TextOf(name), icon = ns.Plain(icon) and icon or nil, line = line } end
		end
	end
	return skills
end
function ns.MySkill(what)
	local one = ns.MySkills()[LINES[what] or what]
	if one then return one.rank, one.most end
end
local function Anew()
	skills = nil
	Marks.Changed('nodes')
	ns.HereStale()
end
Marks.On('SKILL_LINES_CHANGED', Anew)
Marks.On('PLAYER_LEVEL_UP', Anew)

-- The colors the game gives what is gathered: how likely it is to teach you something.
local CANNOT, SURE, OFTEN, SELDOM, NEVER = '|cffff6a5c%s|r', '|cffff9a4d%s|r', '|cffffe14d%s|r', '|cff6fd06f%s|r', '|cffa8a39a%s|r'
function ns.GrowSays(one)
	if not one.skill then return '%s', nil end
	local mine = ns.MySkill(one.what)
	if not mine then return '%s', ('Asks for %d.'):format(one.skill) end
	if mine < one.skill then return CANNOT, ('Asks for %d: you have %d.'):format(one.skill, mine) end
	local over = mine - one.skill
	if over < 25 then return SURE, 'You can, and learn by it each time.' end
	if over < 50 then return OFTEN, 'You can, and often learn by it.' end
	if over < 100 then return SELDOM, 'You can, and seldom learn by it.' end
	return NEVER, 'You can, but it teaches you nothing more.'
end

---------------------------------------------------------------------------
-- What there is, and where
---------------------------------------------------------------------------
local kinds, byId                     -- { { name, what, skill, item, ids, at = { [area] = how many } }, ... }; the same by number
local function Kinds()
	if kinds or not ns.LoreKnown() then return kinds end
	local byName, entity = {}, ns.QuestieLib().Object
	kinds, byId = {}, {}
	for what, list in pairs(KINDS) do
		for _, k in ipairs(list) do byName[k[1]] = { name = k[1], what = what, skill = k[2], item = k[3], ids = {}, at = {} } end
	end
	-- (by the names the data has, whatever language the game speaks)
	local raw = type(entity) == 'table' and entity.GetRaw
	local other = raw and type(GetLocale) == 'function' and Ask(GetLocale) ~= 'enUS' and Ask(GetLocale) ~= 'enGB'
	for _, id in ipairs(db.Ids('Object')) do
		local name = other and Ask(raw, id, 'name') or not other and Get('Object', id, 'name')
		local one = name and byName[name]
		if one then
			one.ids[#one.ids + 1], byId[id] = id, one
			if #one.ids == 1 then
				kinds[#kinds + 1] = one
				one.name = Get('Object', id, 'name') or name
			end
			for area, spots in pairs(Get('Object', id, 'spawns') or {}) do
				if type(spots) == 'table' and type(spots[1]) == 'table' and (spots[1][1] or -1) >= 0 then one.at[area] = (one.at[area] or 0) + #spots end
			end
		end
	end
	return kinds
end
function ns.GrowOf(ids) return Kinds() and byId[ids[1]] or nil end

local places = {}                     -- [kind] = its spots: worked out for what is shown

local ORDER = {}
for i, part in ipairs(PARTS) do ORDER[part[1]] = i end
function ns.GrowIn(zone)
	local all = zone and zone.id and Kinds()
	if not all then return nil end
	local out = {}
	for _, one in ipairs(all) do
		local n = one.at[zone.id]
		if n then out[#out + 1] = { name = one.name, what = one.what, skill = one.skill, item = one.item, ids = one.ids, n = n } end
	end
	table.sort(out, function(a, b)
		if a.what ~= b.what then return ORDER[a.what] < ORDER[b.what] end
		if (a.skill or 0) ~= (b.skill or 0) then return (a.skill or 0) < (b.skill or 0) end
		return a.name < b.name
	end)
	return out
end

local function Icon(one) return one.item and C_Item and Ask(C_Item.GetItemIconByID, one.item) or nil end
ns.GrowIcon = Icon

---------------------------------------------------------------------------
-- On the land, close in
---------------------------------------------------------------------------
-- Beside the spots Routes (Thread) has recorded (Travel.lua): what of your own trades you can gather now and still learn by.
-- (With what teaches nothing more the land is full of it; that is in the list, and each can be shown from its page.)
local STILL = 100
function ns.GrowAround(map, x, y, reach, fn)
	for _, one in ipairs((ns.MySkill('ore') or ns.MySkill('herb')) and Kinds() or {}) do
		local mine = (one.what == 'ore' or one.what == 'herb') and ns.MySkill(one.what)
		if mine and mine >= (one.skill or 1) and mine < (one.skill or 1) + STILL then
			local far = reach * reach
			places[one] = places[one] or ns.LoreSpots('Object', one.ids)
			for _, spot in ipairs(places[one]) do
				if spot[1] == map and (spot[2] - x) ^ 2 + (spot[3] - y) ^ 2 < far then fn(spot[2], spot[3], one) end
			end
		end
	end
end
