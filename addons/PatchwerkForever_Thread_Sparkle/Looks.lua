-- Sparkle (Thread): whole sets of looks (1.7.0): the colors for color blind eyes.
local _, ns = ...
if not ns.linked then return end

---------------------------------------------------------------------------
-- Color Blind Friendly Colors
---------------------------------------------------------------------------
-- Ten that lie as far from each other as ten bright colors can, for eyes that see every color and for the three
-- kinds that do not (worked out by trying; the check measures it), each near its kind's usual one where it could be.
local APART = { herb = 'ff99ff66', ore = 'ffff0000', loot = 'ff3366cc', quest = 'ffffcc00', questcorpse = 'ffff6633',
	corpse = 'ff990066', skin = 'ff6600ff', bobber = 'ff999999', other = 'ffffffff', waypoint = 'ff33ccff' }

-- Applies them; pressed while they are on, puts back what they replaced (kept in the saved file).
function ns.SparkleColours()
	local db = PatchwerkForever_Thread_SparkleDB
	local on = type(db.coloursWas) == 'table'
	for _, kind in ipairs(ns.KINDS) do
		if ns.Get('look.' .. kind[1] .. '.colour') ~= APART[kind[1]] then on = false end
	end
	if on then
		local was = db.coloursWas
		db.coloursWas = nil
		for _, kind in ipairs(ns.KINDS) do ns.Set('look.' .. kind[1] .. '.colour', was[kind[1]] or kind[3]) end
		ns.Print('Your own colors are back.')
		return
	end
	db.coloursWas = {}
	for _, kind in ipairs(ns.KINDS) do
		local key = 'look.' .. kind[1] .. '.colour'
		db.coloursWas[kind[1]] = ns.Get(key)
		ns.Set(key, APART[kind[1]])
	end
	ns.Print('Color blind friendly colors applied to every object type. Press the button again to put your own back.')
end

---------------------------------------------------------------------------
-- Saved looks
---------------------------------------------------------------------------
-- A whole set of looks: { ['herb.effect'] = 'star', ... }. Not in it: the sounds and the Show tick boxes.
local PARTS = { 'effect', 'colour', 'size', 'bright', 'height', 'speed' }

local function Now()
	local set = {}
	for _, kind in ipairs(ns.KINDS) do
		for _, part in ipairs(PARTS) do
			local key = kind[1] .. '.' .. part
			set[key] = ns.Get('look.' .. key)
		end
	end
	return set
end

-- Applies a set; what it does not name stays. How many settings it changed.
local function Wear(set)
	local changed = 0
	for _, kind in ipairs(ns.KINDS) do
		for _, part in ipairs(PARTS) do
			local key = kind[1] .. '.' .. part
			if set[key] ~= nil and ns.Get('look.' .. key) ~= set[key] then
				ns.Set('look.' .. key, set[key])
				changed = changed + 1
			end
		end
	end
	return changed
end

local function Kept()
	local db = PatchwerkForever_Thread_SparkleDB
	db.looks = type(db.looks) == 'table' and db.looks or {}
	return db.looks
end

function ns.LookSave(slot)
	Kept()[slot] = Now()
	ns.Print(('Every object type\'s look is saved as look %d.'):format(slot))
end

function ns.LookUse(slot)
	local set = Kept()[slot]
	if type(set) ~= 'table' then
		ns.Print(('Look %d is empty. Save Look %d on Sparkle: Saved Looks keeps the looks you have now.'):format(slot, slot))
		return
	end
	local changed = Wear(set)
	ns.Print(changed > 0 and ('Look %d applied.'):format(slot) or ('Look %d is what you have now.'):format(slot))
end
