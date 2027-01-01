-- Sparkle (Thread): what is known of a thing (1.7.0).
--
-- The game tells a thing's number with it (in its GUID), the same in every language. The herbs and veins
-- of the first game have had theirs since its first days: THINGS says what each is and the skill it
-- asks for. A number that is not here is learned: once the game's cursor has shown over a thing that it
-- is an herb or ore, its number is kept (PatchwerkForever_Thread_SparkleDB.things), and it is known from then on,
-- also where the cursor says nothing.
--
-- What is known of the thing pointed at is written into its record (ns.Facts), and told on the line under
-- its name (ns.DetailsOf) by what is registered with ns.Detail.
local _, ns = ...
if not ns.linked then return end

-- { what, the skill it asks for (nil: not known), its name in English, its numbers }
local THINGS = {
	{ 'herb', 1, 'Peacebloom', 1618, 3724 }, { 'herb', 1, 'Silverleaf', 1617, 3725 }, { 'herb', 15, 'Earthroot', 1619, 3726 },
	{ 'herb', 50, 'Mageroyal', 1620, 3727 }, { 'herb', 70, 'Briarthorn', 1621, 3729 }, { 'herb', 85, 'Stranglekelp', 2045 },
	{ 'herb', 100, 'Bruiseweed', 1622, 3730 }, { 'herb', 115, 'Wild Steelbloom', 1623 }, { 'herb', 120, 'Grave Moss', 1628 },
	{ 'herb', 125, 'Kingsblood', 1624 }, { 'herb', 150, 'Liferoot', 2041 }, { 'herb', 160, 'Fadeleaf', 2042 },
	{ 'herb', 170, 'Goldthorn', 2046 }, { 'herb', 185, 'Khadgar\'s Whisker', 2043 }, { 'herb', 195, 'Wintersbite', 2044 },
	{ 'herb', 205, 'Firebloom', 2866 }, { 'herb', 210, 'Purple Lotus', 142140 }, { 'herb', 220, 'Arthas\' Tears', 142141 },
	{ 'herb', 230, 'Sungrass', 142142 }, { 'herb', 235, 'Blindweed', 142143 }, { 'herb', 245, 'Ghost Mushroom', 142144 },
	{ 'herb', 250, 'Gromsblood', 142145 }, { 'herb', 260, 'Golden Sansam', 176583 }, { 'herb', 270, 'Dreamfoil', 176584 },
	{ 'herb', 280, 'Mountain Silversage', 176586 }, { 'herb', 285, 'Plaguebloom', 176587 }, { 'herb', 290, 'Icecap', 176588 },
	{ 'herb', 300, 'Black Lotus', 176589 },
	{ 'ore', 1, 'Copper Vein', 1731, 2055, 3763 }, { 'ore', 65, 'Tin Vein', 1732, 2054, 3764 }, { 'ore', 75, 'Silver Vein', 1733 },
	{ 'ore', 65, 'Incendicite Mineral Vein', 1610, 1667 }, { 'ore', 75, 'Lesser Bloodstone Deposit', 2653 },
	{ 'ore', 125, 'Iron Deposit', 1735 }, { 'ore', 150, 'Indurium Mineral Vein', 19903 }, { 'ore', 155, 'Gold Vein', 1734 },
	{ 'ore', 175, 'Mithril Deposit', 2040 }, { 'ore', 230, 'Truesilver Deposit', 2047 }, { 'ore', 230, 'Dark Iron Deposit', 165658 },
	{ 'ore', 245, 'Small Thorium Vein', 324 }, { 'ore', 275, 'Rich Thorium Vein', 175404 },
	{ 'ore', 75, 'Ooze Covered Silver Vein', 73940 }, { 'ore', 155, 'Ooze Covered Gold Vein', 73941 },
	{ 'ore', 175, 'Ooze Covered Mithril Deposit', 123310 }, { 'ore', 230, 'Ooze Covered Truesilver Deposit', 123309 },
	{ 'ore', 245, 'Ooze Covered Thorium Vein', 123848 }, { 'ore', 275, 'Ooze Covered Rich Thorium Vein', 177388 },
}
local byId, byName = {}, {}
for _, thing in ipairs(THINGS) do
	byName[thing[3]] = thing
	for i = 4, #thing do byId[thing[i]] = thing end
end

-- A thing's number, and whether it is a 'GameObject' or a 'Creature', from its GUID.
function ns.NumberOf(guid)
	if not (ns.Plain(guid) and type(guid) == 'string') then return nil end
	local kind, number = guid:match('^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)')
	return tonumber(number), kind
end

local function Learned()
	local db = PatchwerkForever_Thread_SparkleDB
	if type(db) ~= 'table' then return {} end
	db.things = type(db.things) == 'table' and db.things or {}
	return db.things
end

-- What a thing is, by its number, else its English name: its kind, and the skill it asks for.
function ns.KnownAs(number, name)
	local thing = byId[number or 0] or byName[name or '']
	if thing then return thing[1], thing[2] end
	return Learned()[number or 0], nil
end
-- The game has shown what this thing is.
function ns.LearnAs(number, kind)
	if number and not byId[number] and (kind == 'herb' or kind == 'ore') then Learned()[number] = kind end
end
