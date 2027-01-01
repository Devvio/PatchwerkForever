-- Globe (Thread): what kind of land each zone is, in a few plain words of our own: for the lists, and so that Find A Place
-- finds a zone by it (desert, snow, jungle). By the zones' own numbers, so it is the same whatever the game calls them.
local _, ns = ...
if not ns.linked then return end

local LANDS = {
	-- Kalimdor
	[14] = 'red desert and canyons', [15] = 'marsh', [16] = 'autumn coast and cliffs', [17] = 'dry savanna', [141] = 'forest on a great tree',
	[148] = 'dark forest and coast', [215] = 'green plains and mesas', [331] = 'forest', [357] = 'jungle and coast', [361] = 'tainted forest',
	[400] = 'canyon and salt flats', [405] = 'grey wasteland', [406] = 'mountains and forest', [440] = 'sand desert', [490] = 'jungle in a crater',
	[493] = 'forest glade', [616] = 'mountain forest', [618] = 'snow and mountains', [1377] = 'sand desert and hives', [3478] = 'sand desert',
	-- Eastern Kingdoms
	[1] = 'snow and mountains', [3] = 'rocky desert', [4] = 'red wasteland', [8] = 'swamp', [10] = 'dark forest', [11] = 'green marsh', [12] = 'forest',
	[28] = 'blighted farmland', [33] = 'jungle and coast', [36] = 'snow and mountains', [38] = 'hills and a great lake', [40] = 'dry farmland',
	[41] = 'bare mountain pass', [44] = 'red hills and a lake', [45] = 'green highlands', [46] = 'burnt rock and lava', [47] = 'highland forest',
	[51] = 'burnt rock and lava', [85] = 'gloomy forest and farms', [130] = 'misty forest', [139] = 'blighted woods', [267] = 'green hills and farms',
}
-- The kind of land of a zone ({ id }): 'dry savanna', or nil where it is not known (a city, a land new to this game).
function ns.LandKind(zone) return LANDS[zone.id] end
-- Whether a word is one of those (Find.lua: then it is no slip in the spelling of a name).
function ns.LandNamed(word)
	for _, land in pairs(LANDS) do if #word >= 4 and (' ' .. land):find(' ' .. word, 1, true) then return true end end
	return false
end
