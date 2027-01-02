-- Hand-me-down: would this item suit that player? Plain reckoning on plain tables; no game calls.
--
-- item = { id =, slot = the game's INVTYPE word, class = 2 weapon or 4 armour, sub = its kind,
--          level = item level, need = level to wear it, quality =, stats = { [ITEM_MOD_...] = n },
--          classes = the "Classes:" words of its tooltip, if any }
-- who  = { class = 'MAGE', level = 23, names = { the class's names as the game writes them },
--          worn = { [slot number] = false for empty, or { level =, quality =, class =, sub = } } }
-- A slot that is not in worn at all was not read: no opinion is given on it.
--
-- It would rather say nothing than offer something useless:
--   armour    only the heaviest kind the class wears (mail or plate from 40, as the class has it)
--   weapons   only the kind they are already holding, since weapon skills have to be learned and
--             nobody else's can be read
--   stats     not mostly stats the class has no use for
--   better    by a few item levels; by more when what they wear is of a better quality
local ADDON, ns = ...
local M = {}
ns.Match = M

local SLOTS = {
	INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
	INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
	INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
	INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
	INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
	INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 },
}
M.SLOTS = SLOTS

local WEAPON, ARMOUR = 2, 4
local CLOTH, LEATHER, MAIL, PLATE = 1, 2, 3, 4
local BODY = { [1] = true, [3] = true, [5] = true, [6] = true, [7] = true, [8] = true, [9] = true, [10] = true }
local HANDS = { [16] = true, [17] = true, [18] = true }
local BETTER = 10             -- item levels a piece must win by when theirs is of a better quality
local RARE = 3

local S, A, T, I, P = 'ITEM_MOD_STRENGTH_SHORT', 'ITEM_MOD_AGILITY_SHORT', 'ITEM_MOD_STAMINA_SHORT',
	'ITEM_MOD_INTELLECT_SHORT', 'ITEM_MOD_SPIRIT_SHORT'
local PRIMARY = { S, A, T, I, P }
local MAGIC = { 'ITEM_MOD_SPELL_POWER_SHORT', 'ITEM_MOD_SPELL_DAMAGE_DONE_SHORT', 'ITEM_MOD_SPELL_HEALING_DONE_SHORT',
	'ITEM_MOD_MANA_REGENERATION_SHORT', 'ITEM_MOD_POWER_REGEN0_SHORT' }
local MIGHT = { 'ITEM_MOD_ATTACK_POWER_SHORT', 'ITEM_MOD_RANGED_ATTACK_POWER_SHORT', 'ITEM_MOD_MELEE_ATTACK_POWER_SHORT' }

local function Set(...)
	local t = {}
	for _, v in ipairs({ ... }) do t[v] = true end
	return t
end
local CLASS = {
	WARRIOR = { wears = MAIL, later = PLATE, wants = Set(S, A, T), never = MAGIC },
	PALADIN = { wears = MAIL, later = PLATE, wants = Set(S, T, I) },
	HUNTER = { wears = LEATHER, later = MAIL, wants = Set(A, T, I) },
	SHAMAN = { wears = LEATHER, later = MAIL, wants = Set(S, A, T, I, P) },
	ROGUE = { wears = LEATHER, wants = Set(S, A, T), never = MAGIC },
	DRUID = { wears = LEATHER, wants = Set(S, A, T, I, P) },
	PRIEST = { wears = CLOTH, wants = Set(T, I, P), never = MIGHT },
	MAGE = { wears = CLOTH, wants = Set(T, I, P), never = MIGHT },
	WARLOCK = { wears = CLOTH, wants = Set(T, I, P), never = MIGHT },
}

function M.Armour(class, level)
	local c = CLASS[class]
	if not c then return nil end
	return c.later and level >= 40 and c.later or c.wears
end

local function Stats(item, c)
	local stats = item.stats or {}
	for _, key in ipairs(c.never or {}) do
		if (stats[key] or 0) > 0 then return false end
	end
	local good, bad = 0, 0
	for _, key in ipairs(PRIMARY) do
		local n = stats[key] or 0
		if c.wants[key] then good = good + n else bad = bad + n end
	end
	return good >= bad
end

local function Allowed(item, who)
	if not item.classes then return true end
	for _, name in ipairs(who.names or {}) do
		if item.classes:find(name, 1, true) then return true end
	end
	return false
end

-- Could it suit someone of this class and level, whatever they wear? Asked before anyone is looked at,
-- so nobody is inspected for nothing. later: also count what they will only be able to wear later on.
function M.Could(item, who, later)
	local c, slots = CLASS[who.class], SLOTS[item.slot]
	if not (c and slots and item.level) then return false end
	local level = who.level
	if (item.need or 0) > level then
		if not later then return false end
		level = item.need
	end
	if item.class == ARMOUR and BODY[slots[1]] and item.sub ~= M.Armour(who.class, level) then return false end
	return Allowed(item, who) and Stats(item, c)
end

-- How many item levels better it is than what they wear, or nil when it would not suit them.
function M.Gain(item, who, margin, later)
	if not M.Could(item, who, later) then return nil end
	local best
	for _, slot in ipairs(SLOTS[item.slot]) do
		local worn = who.worn and who.worn[slot]
		local gain
		if worn == false then
			-- (an empty hand is left alone: it may be empty because of a two-handed weapon)
			if not HANDS[slot] then gain = item.level end
		elseif worn and worn.level then
			local same = not HANDS[slot] or (worn.class == item.class and worn.sub == item.sub)
			local need = margin or 1
			if (worn.quality or 0) > (item.quality or 0) then need = math.max(need, BETTER) end
			if (worn.quality or 0) > RARE then same = false end
			if same and item.level - worn.level >= need then gain = item.level - worn.level end
		end
		if gain and (not best or gain > best) then best = gain end
	end
	return best
end

-- The item of a list that would help them most, and by how much.
function M.Best(items, who, margin)
	local best, gain
	for _, item in ipairs(items) do
		local g = M.Gain(item, who, margin)
		if g and (not gain or g > gain) then best, gain = item, g end
	end
	return best, gain
end
