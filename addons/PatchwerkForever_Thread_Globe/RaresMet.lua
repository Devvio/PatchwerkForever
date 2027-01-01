-- Globe (Thread): the rare creatures this character has met, and slain, and when. The list of a zone's rares (Wild.lua) ticks
-- them off, and a rare one's page (LorePage.lua) tells the day.
--
-- Met: it was your target, or the game marked it near you (the star on the minimap). Slain: it died while it was your target and
-- was yours to loot. Which creature it was is in the game's own number for it; where the game keeps that to itself nothing is
-- noted. Kept from now on: what went before nobody knows.
local _, ns = ...
if not (ns.linked and ns.Marks and ns.CreatureRank) then return end
local Marks = ns.Marks
local Ask = ns.Ask

local function Kept()
	local mine = ns.Mine()
	if type(mine.rares) ~= 'table' then mine.rares = {} end
	return mine.rares
end
local function Number(guid) return tonumber((ns.TextOf(guid) or ''):match('^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)')) end

local function Note(id, slain, great)
	local now = ns.NumberOf(Ask(rawget(_G, 'time')))
	if not (id and now) then return end
	local rares = Kept()
	local one = rares[id]
	if type(one) ~= 'table' then
		one = {}
		rares[id] = one
	end
	one.met = one.met or now
	if slain then
		one.slain, one.times = now, (one.times or 0) + 1
		if ns.First then ns.First(great and 'great' or 'rare', (great and 'First Great One Slain: ' or 'First Rare Slain: ') .. (ns.TextOf(Ask(UnitName, 'target')) or '')) end
	end
	ns.HereStale()
end

-- Your target, if it is a rare one or one of the great ones: by what the game calls it, so it is noted without QuestieDB too.
local function Target()
	local class = ns.TextOf(Ask(UnitClassification, 'target'))
	if class ~= 'rare' and class ~= 'rareelite' and class ~= 'worldboss' then return nil end
	return Number(Ask(UnitGUID, 'target')), class == 'worldboss'
end
Marks.On('PLAYER_TARGET_CHANGED', function() Note((Target())) end)
Marks.On('PLAYER_TARGET_DIED', function()
	if Ask(UnitIsTapDenied, 'target') ~= true then
		local id, great = Target()
		Note(id, true, great)
	end
end)
Marks.On('VIGNETTE_MINIMAP_UPDATED', function(guid)
	local info = ns.Plain(guid) and Ask(C_VignetteInfo and C_VignetteInfo.GetVignetteInfo, guid)
	local id = type(info) == 'table' and Number(info.objectGUID)
	if id and ns.LoreKnown() and (ns.CreatureRank(id) or ''):find('rare') then Note(id) end
end)

-- Of a few creatures of one name: 'slain' or 'met' and when that was (the game's count of seconds), or nil.
function ns.RareMet(ids)
	local rares, met = Kept(), nil
	for _, id in ipairs(ids) do
		local one = rares[id]
		if type(one) == 'table' then
			if one.slain then return 'slain', one.slain, one.times or 1 end
			met = met or one.met
		end
	end
	if met then return 'met', met end
end
-- The same in words: 'Slain on March 4, twice'.
function ns.RareMetSays(ids)
	local what, at, times = ns.RareMet(ids)
	if not what then return nil end
	local day = ns.TextOf(Ask(rawget(_G, 'date'), '%d %B', at))
	return (what == 'slain' and 'You have slain it' or 'You have met it') .. (day and ', last on ' .. day:gsub('^0', '') or '') .. (times and times > 1 and (', %d times'):format(times) or '')
end
