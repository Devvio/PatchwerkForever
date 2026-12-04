-- Globe (Thread): the places that are lit at night. Written by tools/globe_lights.py
-- (python globe_lights.py), from the area of each terrain chunk and a list of places kept there.
local _, ns = ...

-- By continent (the game's map number), each: world x, world y (the middle of the place), how far
-- it reaches (yards), and its kind: city, town, fire (lava, a volcano, a burning place), fel (demon
-- fire), arcane (magic that shines of itself) or dream (a portal to the Emerald Dream).
ns.LIGHTS = {
	[0] = {
		{ -8652, 729, 495, 'city' },     -- Stormwind City
		{ -5083, -800, 260, 'city' },     -- Ironforge
		{ 1649, 236, 324, 'city' },     -- Undercity
		{ -1598, 1485, 285, 'city' },     -- Gilneas City
		{ -9455, 47, 130, 'town' },     -- Goldshire
		{ -9221, -2181, 123, 'town' },     -- Lakeshire
		{ -10634, -1192, 196, 'town' },     -- Darkshire
		{ -10583, 1091, 166, 'town' },     -- Sentinel Hill
		{ -11036, 1464, 190, 'town' },     -- Moonbrook
		{ -11429, 1960, 117, 'town' },     -- Westfall Lighthouse
		{ -9454, -1404, 230, 'town' },     -- Eastvale Logging Camp
		{ -10693, 323, 133, 'town' },     -- Raven Hill
		{ -14366, 507, 180, 'town' },     -- Booty Bay
		{ -12393, 182, 120, 'town' },     -- Grom'gol Base Camp
		{ -11330, -203, 90, 'town' },     -- Rebel Camp
		{ -11650, -32, 114, 'town' },     -- Nesingwary's Expedition
		{ -10479, -3290, 150, 'town' },     -- Stonard
		{ -10102, -2811, 116, 'town' },     -- The Harborage
		{ -10990, -3347, 223, 'town' },     -- Nethergarde Keep
		{ -6645, -2211, 125, 'town' },     -- Kargath
		{ -6502, -1131, 111, 'town' },     -- Thorium Point
		{ -8349, -2758, 136, 'town' },     -- Morgan's Vigil
		{ -5578, -502, 125, 'town' },     -- Kharanos
		{ -5436, 286, 165, 'town' },     -- Brewnall Village
		{ -5486, -624, 96, 'town' },     -- Steelgrill's Depot
		{ -5399, -3008, 147, 'town' },     -- Thelsamar
		{ -4826, -2671, 111, 'town' },     -- Algaz Station
		{ -3717, -793, 199, 'town' },     -- Menethil Harbor
		{ -2622, -2435, 148, 'town' },     -- Dun Modr
		{ -812, -528, 187, 'town' },     -- Southshore
		{ -56, -910, 199, 'town' },     -- Tarren Mill
		{ -445, -1486, 230, 'town' },     -- Durnholde Keep
		{ 27, -1557, 101, 'town' },     -- Ravenholdt Manor
		{ 673, -888, 147, 'town' },     -- Strahnbrad
		{ -948, -3554, 195, 'town' },     -- Hammerfall
		{ -1268, -2524, 161, 'town' },     -- Refuge Pointe
		{ -1661, -1710, 226, 'town' },     -- Stromgarde Keep
		{ 301, -2073, 169, 'town' },     -- Aerie Peak
		{ 335, -2117, 90, 'town' },     -- Wildhammer Keep
		{ 312, -2795, 185, 'town' },     -- Quel'Danil Lodge
		{ -591, -4583, 148, 'town' },     -- Revantusk Village
		{ 2326, 354, 138, 'town' },     -- Brill
		{ 1862, 1574, 230, 'town' },     -- Deathknell
		{ 516, 1591, 111, 'town' },     -- The Sepulcher
		{ -383, 1539, 113, 'town' },     -- Pyrewood Village
		{ -115, 862, 230, 'town' },     -- Ambermill
		{ 1704, -850, 224, 'town' },     -- The Bulwark
		{ 929, -1461, 90, 'town' },     -- Chillwind Camp
		{ 2935, -1482, 230, 'town' },     -- Hearthglen
		{ 2260, -5353, 182, 'town' },     -- Light's Hope Chapel
		{ 1681, -5430, 230, 'town' },     -- Tyr's Hand
		{ 1884, -5834, 230, 'town' },     -- New Avalon
		{ -5701, -4231, 224, 'town' },     -- The Farstrider Lodge
		{ -8212, -5657, 205, 'town' },     -- Powderfuse Port
		{ -6850, -1383, 233, 'fire' },     -- The Cauldron
		{ -7679, -1105, 321, 'fire' },     -- Blackrock Mountain
		{ -7172, -1507, 197, 'fire' },     -- The Sea of Cinders
		{ -6637, -882, 225, 'fire' },     -- Firewatch Ridge
		{ -7738, -2063, 281, 'fire' },     -- Ruins of Thaurissan
		{ -8086, -1842, 130, 'fire' },     -- The Pillar of Ash
		{ -8217, -868, 257, 'fire' },     -- Draco'dar
		{ -7536, -2171, 130, 'fire' },     -- Flame Crest
		{ -7661, -1426, 184, 'fire' },     -- Blackrock Stronghold
		{ 3312, -3383, 182, 'fire' },     -- Stratholme
		{ -12074, -2501, 461, 'fel' },      -- The Tainted Scar
		{ -11806, -3214, 275, 'fel' },      -- The Dark Portal
		{ -11226, -2864, 146, 'fel' },      -- Rise of the Defiler
		{ 192, 278, 300, 'arcane' },   -- Dalaran
		{ -11106, -2005, 198, 'arcane' },   -- Karazhan
		{ -10440, -442, 226, 'dream' },    -- Twilight Grove
		{ 854, -4064, 260, 'dream' },    -- Seradane
	},
	[1] = {
		{ 1838, -4431, 439, 'city' },     -- Orgrimmar
		{ -1154, 5, 317, 'city' },     -- Thunder Bluff
		{ 9948, 2415, 457, 'city' },     -- Darnassus
		{ 324, -4774, 136, 'town' },     -- Razor Hill
		{ -836, -4910, 117, 'town' },     -- Sen'jin Village
		{ -189, -5021, 184, 'town' },     -- Tiragarde Keep
		{ 267, -3657, 90, 'town' },     -- Far Watch Post
		{ -413, -2639, 130, 'town' },     -- The Crossroads
		{ -956, -3655, 202, 'town' },     -- Ratchet
		{ -2372, -1956, 152, 'town' },     -- Camp Taurajo
		{ -2073, -3582, 230, 'town' },     -- Northwatch Hold
		{ -249, -1249, 230, 'town' },     -- Honor's Stand
		{ -4153, -2271, 223, 'town' },     -- Bael Modan
		{ 1057, -2133, 101, 'town' },     -- Mor'shan Base Camp
		{ -2303, -409, 146, 'town' },     -- Bloodhoof Village
		{ -2900, -233, 90, 'town' },     -- Camp Narache
		{ 955, 944, 205, 'town' },     -- Sun Rock Retreat
		{ 2501, 1522, 230, 'town' },     -- Stonetalon Peak
		{ -189, -275, 138, 'town' },     -- Malaka'jin
		{ 2719, -424, 230, 'town' },     -- Astranaar
		{ 2202, -2499, 149, 'town' },     -- Splintertree Post
		{ 3350, 1017, 90, 'town' },     -- Zoram'gar Outpost
		{ 2982, -3308, 224, 'town' },     -- Forest Song
		{ 2679, -1754, 221, 'town' },     -- Raynewood Retreat
		{ 2122, -1203, 110, 'town' },     -- Silverwind Refuge
		{ 3206, 157, 215, 'town' },     -- Maestra's Post
		{ 2469, -3369, 230, 'town' },     -- Warsong Lumber Camp
		{ 1568, -2495, 125, 'town' },     -- Warsong Labor Camp
		{ 6457, 491, 158, 'town' },     -- Auberdine
		{ 9798, 945, 114, 'town' },     -- Dolanaar
		{ 10465, 806, 94, 'town' },     -- Aldrassil
		{ 8648, 966, 195, 'town' },     -- Rut'theran Village
		{ 160, 1243, 202, 'town' },     -- Nijel's Point
		{ -1652, 3135, 171, 'town' },     -- Shadowprey Village
		{ -1199, 1782, 147, 'town' },     -- Ghost Walker Post
		{ -5480, -2421, 165, 'town' },     -- Freewind Post
		{ -4937, -1363, 90, 'town' },     -- Whitereach Post
		{ -4517, -767, 90, 'town' },     -- Thalanaar
		{ -7114, -3833, 206, 'town' },     -- Gadgetzan
		{ -6857, -4829, 225, 'town' },     -- Steamwheedle Port
		{ -6057, -4000, 230, 'town' },     -- Mirage Raceway
		{ -3827, -4563, 230, 'town' },     -- Theramore Isle
		{ -3094, -2855, 142, 'town' },     -- Brackenwall Village
		{ -3733, -2533, 90, 'town' },     -- Shady Rest Inn
		{ -2946, -3912, 90, 'town' },     -- Swamplight Manor
		{ -4388, 233, 148, 'town' },     -- Camp Mojache
		{ -4428, 3238, 230, 'town' },     -- Feathermoon Stronghold
		{ -6152, -1133, 147, 'town' },     -- Marshal's Refuge
		{ -6807, 783, 134, 'town' },     -- Cenarion Hold
		{ -6374, -287, 132, 'town' },     -- Valor's Rest
		{ 6777, -4668, 177, 'town' },     -- Everlook
		{ 7178, -3958, 230, 'town' },     -- Starfall Village
		{ 7957, -2516, 201, 'town' },     -- Nighthaven
		{ 5120, -365, 98, 'town' },     -- Bloodvenom Post
		{ 6206, -1977, 230, 'town' },     -- Talonbranch Glade
		{ 4006, -1286, 146, 'town' },     -- Emerald Sanctuary
		{ 6750, -2115, 96, 'town' },     -- Timbermaw Hold
		{ 3681, -4407, 169, 'town' },     -- Valormok
		{ 2708, -3874, 90, 'town' },     -- Talrendis Point
		{ 4413, -6082, 199, 'town' },     -- Thalassian Base Camp
		{ -7182, -1322, 286, 'fire' },     -- Fire Plume Ridge
		{ -5112, -4475, 381, 'fire' },     -- Scalding Ridge
		{ -4267, -3043, 130, 'fire' },     -- The Den of Flame
		{ 730, 1657, 381, 'fire' },     -- The Charred Vale
		{ 4887, -504, 230, 'fel' },      -- Jaedenar
		{ 5601, -942, 313, 'fel' },      -- Shatter Scar Vale
		{ 2041, -3025, 192, 'fel' },      -- Felfire Hill
		{ 1682, -3285, 233, 'fel' },      -- Demon Fall Canyon
		{ 1583, -2897, 136, 'fel' },      -- Demon Fall Ridge
		{ 2269, 238, 226, 'fel' },      -- Fire Scar Shrine
		{ 4595, -2534, 273, 'fel' },      -- Felblood Scar
		{ -1922, 1917, 308, 'fel' },      -- Mannoroc Coven
		{ 4472, -4439, 480, 'fel' },      -- Darkwhisper Gorge
		{ 2196, -1642, 132, 'arcane' },   -- Moonwell
		{ 6103, -4452, 300, 'arcane' },   -- Mazthoril
		{ -6256, 1722, 195, 'arcane' },   -- The Crystal Vale
		{ 3272, -3714, 260, 'dream' },    -- Bough Shadow
		{ -2833, 1869, 110, 'dream' },    -- Dream Bough
	},
	[2991] = {
		{ 2086, 706, 335, 'city' },     -- Valanaar
		{ 1785, 817, 90, 'town' },     -- Valanaar Skydocks
		{ 3270, 1803, 186, 'town' },     -- Shen'dar Village
		{ 4081, 1875, 98, 'town' },     -- Thendal Village
		{ 2896, 1524, 103, 'town' },     -- Falaath Village
		{ 1953, 1229, 90, 'town' },     -- Fairweather Stables
		{ 3100, 550, 110, 'arcane' },   -- Sanctum of Storms
	},
}
