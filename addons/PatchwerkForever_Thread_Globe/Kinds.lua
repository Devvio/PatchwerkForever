-- Globe (Thread): what the buildings of Rooms.lua are, where that is a cave, a mine or the like: by the game's number for the
-- model, told from where in the world each stands ("Jangolode Mine", "The Weeping Cave") and from its shape. Those of which it
-- is not certain are left out, and are houses like any other. (tools/globe_maps.py checks that each is there.)
local _, ns = ...

ns.KINDS = {}
for kind, ids in pairs({
	mine = { 84, 446, 499, 721, 757, 797, 996, 2593, 20519 },
	cave = { 203, 269, 270, 271, 600, 603, 605, 608, 648, 693, 706, 714, 719, 720, 1069, 1081, 1182, 1183, 1218, 1351, 1489, 1490, 1491, 1549, 1550,
		1551, 1552, 1649, 1749, 1750, 1751, 1752, 2009, 2332, 2594, 2933, 2934, 2935, 2936, 2938, 3054, 3493, 3535, 3713, 3973, 4015 },
	hive = { 1040, 1041, 1042, 1043, 1044, 1045, 3193, 3195, 3196 },
	den = { 833, 954, 1289, 1290 },
	tunnel = { 211, 441, 442, 764, 1187, 3953 },
	crypt = { 241, 712, 713, 963 },
	tower = { 111, 113, 135, 146, 155, 159 },
}) do
	for _, id in ipairs(ids) do ns.KINDS[id] = kind end
end
-- What each is called where the place has no name of its own, the picture for it, and whether the model's own middle is its
-- mouth: these run into the hill from there.
ns.KIND_WORDS = {
	mine = { 'Mine', 'mine', true }, cave = { 'Cave', 'cave', true }, hive = { 'Hive', 'cave', true }, tunnel = { 'Tunnel', 'cave', true },
	den = { 'Barrow Den', 'cave' }, crypt = { 'Crypt', 'grave' }, tower = { 'Tower', 'tower' },
}
