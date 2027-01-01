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
-- The professions: their skill line, and their English name where the game gives none.
ns.CRAFTS = { herb = { 'Herbalism', 182 }, ore = { 'Mining', 186 }, skin = { 'Skinning', 393 } }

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

-- The seldom ones: they stand where another could, or in a few places of the world.
local SELDOM = {}
for _, name in ipairs({ 'Black Lotus', 'Ghost Mushroom', 'Silver Vein', 'Gold Vein', 'Truesilver Deposit', 'Ooze Covered Silver Vein',
	'Ooze Covered Gold Vein', 'Ooze Covered Truesilver Deposit' }) do SELDOM[byName[name]] = true end
function ns.IsSeldom(number, name)
	return SELDOM[byId[number or 0] or byName[name or ''] or 0] == true
end

-- What a thing is, by its number, else its English name: its kind, and the skill it asks for.
ns.BOBBER = 35591             -- the Fishing Bobber, as its GUID names it
function ns.KnownAs(number, name)
	if number == ns.BOBBER then return 'bobber' end
	local thing = byId[number or 0] or byName[name or '']
	if thing then return thing[1], thing[2] end
	return Learned()[number or 0], nil
end
-- The game has shown what this thing is.
function ns.LearnAs(number, kind)
	if number and not byId[number] and (kind == 'herb' or kind == 'ore') then Learned()[number] = kind end
end

---------------------------------------------------------------------------
-- The line under the name
---------------------------------------------------------------------------
-- What a skill would teach you, in the colors the game gives it: red, you cannot yet; then orange,
-- yellow, green and gray, as your skill leaves it behind.
ns.BAD = 'ffff6a5c'
local STEPS = { { 25, 'ffff9a4d' }, { 50, 'ffffe14d' }, { 100, 'ff6fd06f' } }
function ns.SkillColour(rank, need)
	if not rank or rank < need then return ns.BAD end
	for _, step in ipairs(STEPS) do
		if rank < need + step[1] then return step[2] end
	end
	return 'ffb4aea4'
end

-- What the line can say, in order: { order, fn(was) -> words, color; bad = it stops you }.
local says = {}
local MOST = 3                -- parts on the line at most: the first in order, and what stops you comes early
function ns.Detail(order, fn)
	says[#says + 1] = { order, fn }
	table.sort(says, function(a, b) return a[1] < b[1] end)
end

-- What is to be said of a record: { { text =, colour =, bad = }, ... }, by Second Line (whole: all of it).
function ns.DetailsOf(was, whole)
	local out, how = {}, whole and 'all' or ns.Get('nameDetail')
	if how == 'off' or not was then return out end
	for _, say in ipairs(says) do
		local text, colour = say[2](was)
		if text and #out < MOST and (how == 'all' or colour == ns.BAD) then out[#out + 1] = { text = text, colour = colour or 'ffe8e0d0', bad = colour == ns.BAD } end
	end
	return out
end

-- The Skinning a creature of a level asks for: 1 to level 10, then ten a level to 20, then five times its level.
function ns.SkinNeed(level)
	if type(level) ~= 'number' or level < 1 then return nil end
	if level <= 10 then return 1 end
	return level <= 20 and (level - 10) * 10 or level * 5
end

-- What a profession is called: by the character's own, else by the spell it gathers with, which the game has in its language
-- (in English that spell is called something else: there the word is known).
local SPELLS = { herb = 2366, ore = 2575, skin = 8613 }
local function CraftName(kind)
	local locale, spells = rawget(_G, 'GetLocale') and GetLocale() or 'enUS', rawget(_G, 'C_Spell')
	if locale ~= 'enUS' and locale ~= 'enGB' and type(spells) == 'table' and spells.GetSpellName then
		local ok, name = pcall(spells.GetSpellName, SPELLS[kind])
		if ok and ns.Plain(name) and type(name) == 'string' and name ~= '' then return name end
	end
	return ns.CRAFTS[kind][1]
end

-- The record of the thing pointed at, with what is known of it written in.
function ns.Facts(was)
	local craft = ns.CRAFTS[was.kind]
	if was.kind == 'skin' then was.need = ns.SkinNeed(was.level) end
	if craft then
		local _, need = ns.KnownAs(was.number, was.name)
		was.rank, was.craft = ns.SkillOf(was.kind)
		was.need, was.craft = was.need or need, was.craft or CraftName(was.kind)
		was.lacks = (was.kind == 'herb' or was.kind == 'ore') and ns.HasCraft(was.kind) == false
		was.low = was.need ~= nil and was.rank ~= nil and was.rank < was.need
		was.gray = was.need ~= nil and was.rank ~= nil and was.rank >= was.need + 100
	end
	return was
end

ns.Detail(90, function(was) return was.yards and was.yards > 5 and ('%d yd'):format(was.yards) or nil, 'ffc8d4e0' end)
ns.Detail(10, function(was)
	if was.red then return nil end
	-- (a plant or a vein of Forever's own: the skill it asks for is not known, but the profession is)
	if not was.need then return was.lacks and was.craft or nil, ns.BAD end
	local text = ('%s %d'):format(was.craft, was.need)
	if was.low then text = ('%s (you have %d)'):format(text, was.rank) end
	return text, ns.SkillColour(was.rank, was.need)
end)

---------------------------------------------------------------------------
-- What the tooltip says
---------------------------------------------------------------------------
-- The lines of the unit's tooltip, each { text, red = the game wrote it in red: it is what you lack };
-- none where the game gives no tooltip, or keeps it secret.
local function Lines(unit)
	local tips, Plain = rawget(_G, 'C_TooltipInfo'), ns.Plain
	local get = type(tips) == 'table' and tips.GetUnit
	if type(get) ~= 'function' then return {} end
	local ok, out = pcall(function()
		local data, list = get(unit), {}
		if not (Plain(data) and type(data) == 'table' and Plain(data.lines)) then return list end
		for _, line in ipairs(data.lines) do
			local text, c = line.leftText, line.leftColor
			if Plain(text) and type(text) == 'string' and text ~= '' then
				local red = type(c) == 'table' and Plain(c.r) and Plain(c.g) and Plain(c.b) and c.r > 0.85 and c.g < 0.35 and c.b < 0.35
				list[#list + 1] = { text = text, red = red or false }
			end
		end
		return list
	end)
	return ok and out or {}
end

-- The first line is the name; of the others, the first in red is what stops you (not for a creature, whose
-- level is red when it is far above yours).
local function Red(lines)
	for i = 2, #lines do
		if lines[i].red then return lines[i].text end
	end
end
local Before = ns.Facts
function ns.Facts(was)
	Before(was)
	was.lines = (not was.corpse or was.kind == 'questcorpse') and Lines('softinteract') or nil
	if not was.corpse then
		was.red = Red(was.lines)
		-- (the game says you cannot, whatever the table says; and it has nothing in red: you can)
		if was.red and (was.kind == 'herb' or was.kind == 'ore') then was.low = was.rank ~= nil end
	end
	return was
end
ns.Detail(11, function(was)
	if was.red and was.red ~= was.locked then return was.red, ns.BAD end      -- (not twice)
end)

---------------------------------------------------------------------------
-- The tool for it
---------------------------------------------------------------------------
-- What does as a mining pick or a skinning knife in the first game. Should one of Forever's own do that is not
-- here, gathering without any of these shows it, and it is never said again (PatchwerkForever_Thread_SparkleDB.toolless).
local TOOLS = {
	ore = { 2901, 756, 778, 1819, 1893, 1959, 9465, 20723 },
	skin = { 7005, 12709, 19901 },
}
local NAMES = { ore = 'Mining Pick', skin = 'Skinning Knife' }

local function Has(kind)
	local items = rawget(_G, 'C_Item')
	local count = type(items) == 'table' and items.GetItemCount
	if type(count) ~= 'function' then return true end      -- (the game cannot be asked: nothing is said)
	for _, item in ipairs(TOOLS[kind]) do
		local ok, n = pcall(count, item)
		if not ok or not ns.Plain(n) or type(n) ~= 'number' or n > 0 then return true end
	end
	return false
end
-- What you would need in your bags for this kind and do not have, by its name; nil with nothing missing.
function ns.ToolMissing(kind)
	local db = PatchwerkForever_Thread_SparkleDB
	if not TOOLS[kind] or not ns.SkillOf(kind) or db and db.toolless and db.toolless[kind] or Has(kind) then return nil end
	local items = rawget(_G, 'C_Item')
	local ok, name = pcall(items.GetItemNameByID or error, TOOLS[kind][1])
	return ok and ns.Plain(name) and type(name) == 'string' and name or NAMES[kind]
end
-- It was gathered (Sparkle.lua): with no tool of these in the bags, another does.
function ns.Gathered(was)
	local db = PatchwerkForever_Thread_SparkleDB
	if type(db) == 'table' and ns.ToolMissing(was.kind) then
		db.toolless = type(db.toolless) == 'table' and db.toolless or {}
		db.toolless[was.kind] = true
	end
end
ns.Detail(20, function(was)
	local tool = not was.preview and ns.ToolMissing(was.kind)
	-- (not when the tooltip has said it)
	if tool and not (was.red and was.red:lower():find(tool:lower(), 1, true)) then return 'No ' .. tool, ns.BAD end
end)

---------------------------------------------------------------------------
-- Locked
---------------------------------------------------------------------------
local PICK_LOCK = 1804
-- Is it locked? By the game's own word in the tooltip, or the cursor for picking a lock.
local function Locked(was)
	local word = rawget(_G, 'LOCKED') or 'Locked'
	for i = 2, #(was.lines or {}) do
		if was.lines[i].text == word then return word end
	end
	if type(was.cursor) == 'string' and was.cursor:lower():find('picklock', 1, true) then return word end
end
ns.Detail(5, function(was)
	was.locked = not was.corpse and Locked(was) or nil
	if not was.locked then return nil end
	local knows = rawget(_G, 'IsPlayerSpell')
	local ok, can = pcall(knows or error, PICK_LOCK)
	if ok and can == true then return was.locked .. ': you can pick it', 'ffffe14d' end
	return was.locked, ns.BAD
end)

---------------------------------------------------------------------------
-- What the quest still wants
---------------------------------------------------------------------------
-- The line of the tooltip with a count in it ("Kobold Candle: 3/8"); else the first thing a quest in your
-- log asks for that has this thing's name in it. Its words, how many, of how many.
local function Counted(text)
	local have, want = text:match('(%d+)%s*/%s*(%d+)')
	if have then return (text:gsub('^[%s%-]+', '')), tonumber(have), tonumber(want) end
end
local function Wants(was)
	for i = 2, #(was.lines or {}) do
		local text, have, want = Counted(was.lines[i].text)
		if text then return text, have, want end
	end
	local log, Plain = rawget(_G, 'C_QuestLog'), ns.Plain
	if not (type(log) == 'table' and log.GetNumQuestLogEntries and log.GetInfo and log.GetQuestObjectives and was.name) then return nil end
	local name = was.name:lower()
	for i = 1, log.GetNumQuestLogEntries() or 0 do
		local info = log.GetInfo(i)
		local id = type(info) == 'table' and not info.isHeader and info.questID
		for _, one in ipairs(id and log.GetQuestObjectives(id) or {}) do
			if Plain(one.text) and type(one.text) == 'string' and not one.finished and one.text:lower():find(name, 1, true) then
				local text, have, want = Counted(one.text)
				if text then return text, have, want end
			end
		end
	end
end
ns.Detail(1, function(was)
	if was.kind ~= 'quest' and was.kind ~= 'questcorpse' then return nil end
	local ok, text, have, want = pcall(Wants, was)
	if ok and text then return text, have >= want and 'ff6fd06f' or 'ffffe14d' end
end)

---------------------------------------------------------------------------
-- Room in your bags
---------------------------------------------------------------------------
-- The free places in the bags that take anything; nil where the game does not say.
function ns.FreeSlots()
	local bags = rawget(_G, 'C_Container')
	local ask = type(bags) == 'table' and bags.GetContainerNumFreeSlots
	if type(ask) ~= 'function' then return nil end
	local all = 0
	for bag = 0, 4 do
		local ok, free, family = pcall(ask, bag)
		if not ok or not ns.Plain(free) then return nil end
		if type(free) == 'number' and (family or 0) == 0 then all = all + free end
	end
	return all
end
local FILLS = { herb = true, ore = true, loot = true, skin = true, corpse = true, questcorpse = true }
ns.Detail(3, function(was)
	if FILLS[was.kind] and not was.preview and ns.FreeSlots() == 0 then return 'Bags full', ns.BAD end
end)
