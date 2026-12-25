-- Globe (Thread): what is known of the dungeons, raids, cities and battlegrounds, apart from their pictures.
--
--   levels   whom a dungeon is for. The game's group finder says it by the dungeon's number (its map); where
--            it says nothing, the levels are those of the old world, and told as "about"
--   size     how many go into a raid, or stand on each side of a battleground
--
-- Used by the scroll of a flat map (ns.FlatPage: Chart.lua lays it out) and by the lists of maps.
local _, ns = ...
if not (ns.linked and ns.ROOMS) then return end

-- By the game's map number: the levels it was made for in the old world, and how many go in (a dungeon: 5).
-- The dungeons this game has and the old world had not are left out: nothing is known of them here.
local OLD = {
	[389] = { 13, 18 }, [43] = { 17, 24 }, [36] = { 17, 26 }, [33] = { 22, 30 }, [48] = { 24, 32 }, [34] = { 24, 32 },
	[90] = { 29, 38 }, [47] = { 29, 38 }, [189] = { 28, 45 }, [129] = { 37, 46 }, [70] = { 41, 51 }, [209] = { 44, 54 },
	[349] = { 46, 55 }, [109] = { 50, 60 }, [230] = { 52, 60 }, [229] = { 55, 60 }, [429] = { 55, 60 }, [289] = { 58, 60 }, [329] = { 58, 60 },
	[249] = { 60, 60, 40 }, [409] = { 60, 60, 40 }, [469] = { 60, 60, 40 }, [309] = { 60, 60, 20 }, [509] = { 60, 60, 20 },
	[531] = { 60, 60, 40 }, [533] = { 60, 60, 40 },
}
-- The game's maps of the cities, whose they are; and of the battlegrounds, how many a side.
local CITY = { [1453] = 'Alliance', [1454] = 'Horde', [1455] = 'Alliance', [1456] = 'Horde', [1457] = 'Alliance', [1458] = 'Horde' }
local FIELD = { [1459] = 40, [1460] = 10, [1461] = 15 }
ns.FIELDS, ns.CITY_SIDES = FIELD, CITY
-- Whose the city of that name is, in words; nil for what is no city.
function ns.CityWords(name)
	for ui, side in pairs(CITY) do if ns.FlatCity(ui) == name then return 'City of the ' .. side end end
end

local Plain = ns.Plain
local function Number(v) return Plain(v) and type(v) == 'number' and v > 0 and v or nil end

-- What the game's group finder says, by map: { least, most, how many }. Asked once a session, once it has
-- something to say.
local finder, foundAt
local AGAIN = 20                      -- seconds until it is asked again where it had nothing to say
local function Finder()
	if finder and (not foundAt or GetTime() - foundAt < AGAIN) then return finder end
	local lfg = rawget(_G, 'C_LFGList')
	local found, any = {}, false
	if type(lfg) == 'table' and lfg.GetAvailableActivities and lfg.GetActivityInfoTable then
		local ok, all = pcall(lfg.GetAvailableActivities)
		for _, id in ipairs(ok and type(all) == 'table' and all or {}) do
			local fine, info = pcall(lfg.GetActivityInfoTable, id)
			local map = fine and type(info) == 'table' and Number(info.mapID)
			local least, most = map and Number(info.minLevelSuggestion), map and Number(info.maxLevelSuggestion)
			if least and most and most >= least then
				-- (a dungeon in parts is there once for each: from the lowest of them to the highest)
				local was = found[map]
				found[map] = { was and math.min(was[1], least) or least, was and math.max(was[2], most) or most, Number(info.maxNumPlayers) }
				any = true
			end
		end
	end
	finder, foundAt = found, not any and GetTime() or nil
	return found
end

-- A dungeon's levels: least, most, whether the game itself says so; nil where nobody does.
function ns.DungeonLevels(id)
	local own = Finder()[id]
	if own then return own[1], own[2], true end
	local old = OLD[id]
	if old then return old[1], old[2], false end
	return nil
end

-- How many go in: nil where it is not known.
function ns.DungeonSize(id)
	local mp, own, old = ns.ROOMS.maps[id], Finder()[id], OLD[id]
	return own and own[3] or old and old[3] or mp and mp.kind == 1 and 5 or nil
end

-- 'Levels 17-26', 'Level 60', 'About levels 17-26' (where the game does not say it itself); nil where not known.
function ns.DungeonWords(id)
	local least, most, sure = ns.DungeonLevels(id)
	if not least then return nil end
	if least == most then return ('Level %d'):format(least) end
	return (sure and 'Levels %d-%d' or 'About levels %d-%d'):format(least, most)
end

-- What a map with a number of its own is: 'Dungeon', 'Raid for 40'; nil for one that is neither.
function ns.DungeonKind(id)
	local mp, size = ns.ROOMS.maps[id], ns.DungeonSize(id)
	local kind = mp and mp.kind
	return kind == 1 and 'Dungeon' or kind == 2 and (size and size > 5 and ('Raid for %d'):format(size) or 'Raid') or nil
end

-- What the scroll says of the flat map that is up (d: Flat.lua, Inside.lua): its name, and a line under it.
function ns.FlatPage(d)
	if d.inside and not d.map then
		-- (the scroll is narrow: a dungeon's levels say enough, a raid's size says more than its level)
		local id = d.inside.id
		local kind, levels = ns.DungeonKind(id), ns.DungeonWords(id)
		if d.part then return d.name, ('%s, %d-%d'):format(d.part.side and d.part.side .. ' Wing' or d.part.name, d.part.least, d.part.most) end
		return d.name, d.inside.kind == 1 and levels or kind or levels or ''
	end
	if d.inside then
		return ns.HousePage(d)
	end
	if CITY[d.ui] then return d.name, ns.QuarterNow and ns.QuarterNow(d.ui) or 'City of the ' .. CITY[d.ui] end
	if FIELD[d.ui] then return d.name, ns.ScoreWords and ns.ScoreWords(d.ui) or ('Battleground, %d a side'):format(FIELD[d.ui]) end
	return d.name, ''
end

-- For the checks outside the game: the group finder is asked again.
function ns.DungeonsForget() finder, foundAt = nil, nil end
