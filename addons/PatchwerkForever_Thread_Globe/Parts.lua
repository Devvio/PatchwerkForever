-- Globe (Thread): what is known of single dungeons' maps, by the game's map number, apart from their pictures.
--
--   parts    a dungeon that is several places on one map (the four wings of the Scarlet Monastery, the three of Dire
--            Maul): each its name, its levels in the old world, and which rooms are its own: a model's (Rooms.lua), or
--            those a rule takes by their middle (north, west)
--   opens    the models a dungeon's map opens on, where the rooms nearest each other are not the ones played in;
--            ground: 'half', where some of it is played under the open sky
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
