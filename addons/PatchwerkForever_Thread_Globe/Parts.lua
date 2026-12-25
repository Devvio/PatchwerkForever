-- Globe (Thread): what is known of single dungeons' maps, by the game's map number, apart from their pictures.
--
--   parts    a dungeon that is several places on one map (the four wings of the Scarlet Monastery, the three of Dire
--            Maul): each its name, its levels in the old world, and which rooms are its own: a model's (Rooms.lua), or
--            those a rule takes by their middle (north, west)
--   opens    the models a dungeon's map opens on, where the rooms nearest each other are not the ones played in;
--            ground: 'half', where some of it is played under the open sky
--
--   ways     where you stand as you come in: north, west, and a name where there is more than one way
--
-- All places are the world's own (north, west: as UnitPosition has them), and checked against the rooms' pictures
-- (tools/globe_maps.py: every way in lies in the part it is said to be of).
local _, ns = ...
ns.DUNGEON_PARTS = {
	[189] = { { name = 'Graveyard', least = 26, most = 36, model = 21127 }, { name = 'Cathedral', least = 35, most = 45, model = 21122 },
		{ name = 'Library', least = 29, most = 39, model = 21128 }, { name = 'Armory', least = 32, most = 42, model = 21129 } },
	[429] = { { name = 'Gordok Commons', side = 'North', least = 57, most = 60, Has = function(n, w) return w > -100 and n >= 230 end },
		{ name = 'Capital Gardens', side = 'West', least = 57, most = 60, Has = function(n, w) return w > -100 and n < 230 end },
		{ name = 'Warpwood Quarter', side = 'East', least = 55, most = 58, Has = function(_, w) return w <= -100 end } },
}
ns.DUNGEON_OPENS = {
	[36] = { models = { [500] = true, [814] = true }, ground = 'half' },      -- (the mine, and the way out past the ship: the cove is the ground between them)
	[469] = { models = { [2894] = true } },     -- (Razorgore's room to the throne; the map has some of Blackrock's other halls too)
}
ns.DUNGEON_WAYS = {
	[33] = { { -229.1, 2109.2 } }, [34] = { { 54.2, 0.3 } }, [36] = { { -14.6, -385.5 } }, [43] = { { -163.5, 132.9 } },
	[47] = { { 1942.3, 1544.2 } }, [48] = { { -150.2, 106.6 } }, [109] = { { -319.2, 99.9 } }, [129] = { { 2592.6, 1107.5 } },
	[70] = { { -226.8, 49.1, 'Front way in' }, { -214, 383.6, 'Back way in' } },
	[90] = { { -332.2, -2.3, 'Main way in' }, { -736.5, 2.7, 'Train depot way in' } },
	[189] = { { 1689, 1053.5, 'Graveyard way in' }, { 855.7, 1321.5, 'Cathedral way in' }, { 255.4, -209.1, 'Library way in' }, { 1610.8, -323.4, 'Armory way in' } },
	[209] = { { 1213.5, 841.6 } }, [229] = { { 78.5, -225 } }, [230] = { { 458.3, 26.5 } }, [249] = { { 29.2, -71.3 } },
	[289] = { { 196.4, 127.1 } }, [309] = { { -11916.1, -1230.5 } },
	[329] = { { 3395.1, -3380.3, 'Main gate' }, { 3593.2, -3646.6, 'Service entrance' } },
	[349] = { { 1019.7, -458.3, 'Way in' }, { 752.9, -616.5, 'Other way in' } },
	[389] = { { 3.8, -14.8 } }, [409] = { { 1091.9, -467 } },
	[429] = { { 44.5, -154.8, 'East way in' }, { 255.3, -16.1, 'North way in' }, { -63, 159.9, 'West way in' } },
	[469] = { { -7673, -1106.1 } }, [509] = { { -8429.7, 1512.1 } }, [531] = { { -8231.3, 2010.6 } }, [533] = { { 3005.9, -3435 } },
}
