-- Sparkle (Thread): what you gathered (1.7.0).
--
-- Every herb, vein, chest, quest object and skin is counted when the cast on it has succeeded, and a corpse when its
-- loot opens, once each (by the thing's GUID: a vein struck three times is one vein). Kept for each character:
--   PatchwerkForever_Thread_SparkleDB.tally[the character's GUID] = { [name] = { kind =, n = }, ... }
-- Corpses are one entry together, not one for each creature there is.
local ADDON, ns = ...
if not ns.linked then return end

local Plain = ns.Plain
local COUNTED = { herb = true, ore = true, loot = true, quest = true, skin = true, corpse = true, questcorpse = true }
local CORPSES, SKINS = 'Corpses', 'Skins'
local MANY = 200              -- GUIDs remembered, so nothing is counted twice; then begun anew

local seen, count = {}, 0
local listeners = {}          -- fn(was, entry, name): what else is done when something is taken

-- The character's own table.
local function Mine()
	local db = PatchwerkForever_Thread_SparkleDB
	if type(db) ~= 'table' then return {} end
	db.tally = type(db.tally) == 'table' and db.tally or {}
	local ok, who = pcall(UnitGUID, 'player')
	who = ok and Plain(who) and type(who) == 'string' and who or 'unknown'
	db.tally[who] = type(db.tally[who]) == 'table' and db.tally[who] or {}
	return db.tally[who]
end
ns.TallyOf = Mine

-- Something was taken (Sparkle.lua): `was` is its record.
function ns.Tally(was)
	if not (ns.Get('tally') and was and was.name and COUNTED[was.kind]) then return end
	local corpse = was.kind == 'corpse' or was.kind == 'questcorpse'
	local guid = was.guid or (was.name .. GetTime())
	local key = guid .. (corpse and ':corpse' or ':' .. was.kind)
	-- (skinned, and the window with the skin in it opens: that is not its loot)
	if seen[key] or corpse and seen[guid .. ':skin'] then return end
	if count >= MANY then seen, count = {}, 0 end
	seen[key], count = true, count + 1
	local name = corpse and CORPSES or was.kind == 'skin' and SKINS or was.name
	local mine = Mine()
	local entry = mine[name]
	if type(entry) ~= 'table' or type(entry.n) ~= 'number' then
		entry = { kind = corpse and 'corpse' or was.kind, n = 0 }
		mine[name] = entry
	end
	entry.n = entry.n + 1
	for _, fn in ipairs(listeners) do ns.Try('the tally', fn, was, entry, name) end
end
function ns.OnTally(fn) listeners[#listeners + 1] = fn end
