-- Globe (Thread): the table's pictures, and how each is laid (made by tools/globe_table.py; not edited by hand).
local ADDON, ns = ...
local T = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Table\\'
ns.TABLE = {
	-- the table top: its width against its height (it is laid to cover the window, cut at its edges)
	table = { file = T .. 'table', shape = 2 },
	-- the mat: how much of its picture's side the mat itself takes (the rest is its shadow's room)
	mat = { file = T .. 'mat', part = 0.9000 },
	-- the ring's shadow: its picture against the ring's, and how far it is slid right and up (parts of the ring's side)
	ring = { file = T .. 'ringshadow', scale = 1.1400, slide = { 0.0110, -0.0150 } },
	-- the board's side beside the mat: the left one's picture (the right one is it mirrored), its width against
	-- its height, how wide a side is at most (a part of the picture's height), how far its lip lies over the
	-- mat's edge (a part of the window's height), how much of its picture's height each of its two corners is
	-- (drawn at their own shape; what is between them is drawn as long as the picture is high), and where a
	-- scene sits in its corner: from the side's outer edge, from its top (an upper scene), from its foot (a
	-- lower one), and how large (parts of the side's width)
	side = { file = T .. 'side', shape = 0.4673, most = 0.4000, over = 0.0100, cut = 0.2200, scene = { 0.0926, 0.0856, 0.1153, 0.8600 },
		-- its shadow, laid under it: a picture of the side with room round it (pad: parts of the side's width),
		-- of which a corner block takes so much of the height (cut)
		shade = { file = T .. 'side_shade', pad = 0.1000, cut = 0.2440 } },
	-- the corner scenes: each a square picture set into its corner of the board's side (T or B, then L
	-- or R). An icon: its name (what it does: Things.lua), its piece of the scene, the piece's box in the
	-- scene's picture and the box that takes the mouse (parts of the picture: left, top, right, bottom)
	scenes = {
		study = { file = T .. 'scene_study', corner = 'TL', shade = { file = T .. 'shade_study', size = 1.3000 }, icons = {
			{ name = 'folded_map', file = T .. 'study_folded_map', box = { 0.4971, 0.1426, 0.9385, 0.5635 }, hit = { 0.5552, 0.1987, 0.8794, 0.5073 } },
			{ name = 'atlas', file = T .. 'study_atlas', box = { 0.1084, 0.4277, 0.5566, 0.8320 }, hit = { 0.1681, 0.4822, 0.4970, 0.7775 } },
			{ name = 'candlestick', file = T .. 'study_candlestick', box = { 0.5566, 0.5684, 0.9082, 0.8369 }, hit = { 0.6066, 0.6093, 0.8582, 0.7960 } },
		} },
		post = { file = T .. 'scene_post', corner = 'BL', shade = { file = T .. 'shade_post', size = 1.3000 }, icons = {
			{ name = 'pins', file = T .. 'post_pins', box = { 0.5820, 0.1631, 0.9277, 0.5225 }, hit = { 0.6306, 0.2131, 0.8782, 0.4725 } },
			{ name = 'letter', file = T .. 'post_letter', box = { 0.1377, 0.6133, 0.4609, 0.8867 }, hit = { 0.1849, 0.6555, 0.4138, 0.8445 } },
			{ name = 'spool', file = T .. 'post_spool', box = { 0.6328, 0.4727, 0.8672, 0.7520 }, hit = { 0.6711, 0.5146, 0.8289, 0.7100 } },
		} },
		lookout = { file = T .. 'scene_lookout', corner = 'TR', shade = { file = T .. 'shade_lookout', size = 1.3000 }, icons = {
			{ name = 'spyglass', file = T .. 'lookout_spyglass', box = { 0.0830, 0.0732, 0.5273, 0.5273 }, hit = { 0.1415, 0.1336, 0.4688, 0.4501 } },
			{ name = 'ledger', file = T .. 'lookout_ledger', box = { 0.4219, 0.4385, 0.9014, 0.8418 }, hit = { 0.4847, 0.4937, 0.8386, 0.7866 } },
			{ name = 'pocket_compass', file = T .. 'lookout_pocket_compass', box = { 0.0820, 0.3877, 0.3779, 0.7324 }, hit = { 0.1256, 0.4541, 0.3334, 0.6839 } },
		} },
		workshop = { file = T .. 'scene_workshop', corner = 'BR', shade = { file = T .. 'shade_workshop', size = 1.3000 }, icons = {
			{ name = 'dividers', file = T .. 'workshop_dividers', box = { 0.1416, 0.0781, 0.4375, 0.4717 }, hit = { 0.1853, 0.1323, 0.3938, 0.4175 } },
			{ name = 'toolroll', file = T .. 'workshop_toolroll', box = { 0.2529, 0.5127, 0.9219, 0.9023 }, hit = { 0.3339, 0.5656, 0.8409, 0.8484 } },
		} },
	},
	-- the scenes in the order they settle as the window opens
	sceneOrder = { 'study', 'post', 'lookout', 'workshop' },
	-- the fittings: a gold button's ends (parts of its picture's width); a panel's corners (parts of its
	-- width and height); the frame's corners (four in one picture), its upper and lower sides (one above the
	-- other, repeating along the side) and its left and right ones (side by side), how many points across the
	-- moulding is drawn, how many points of a side one picture covers, and half a pixel of a side's picture
	fit = {
		tab = { file = T .. 'tab', ends = 0.1250, shape = 4 },
		knob = { file = T .. 'knob' },
		grip = { file = T .. 'grip' },
		thumb = { file = T .. 'thumb' },
		glint = { file = T .. 'glint' },
		folio = { file = T .. 'folio', u = 0.1250, v = 0.0625, corner = 10, out = 3 },
		frame = { corners = T .. 'frame_c', across = T .. 'frame_h', down = T .. 'frame_v', mould = 10, run = 80, half = 0.00781 },
	},
	-- the light (Life.lua). The candle: its picture's width against its height, the scene it stands in and
	-- where its foot stands there (parts of the scene's picture, from its left and its top), its width
	-- against the scene's side, how much of it is its top and its foot (kept as it burns down), how far under
	-- its top the flame stands, and how short it burns. The flame: its frames across and down, a frame's
	-- width against the scene's side and against its own height, and where its foot is in a frame. The
	-- candle's pool, the window's light and the smoke of a candle put out.
	light = {
		candle = { file = T .. 'candle', shape = 0.4795, scene = 'study', at = { 0.6970, 0.6200 }, wide = 0.0660, top = 0.3000, foot = 0.1500, wick = 0.0700, least = 0.5000 },
		flame = { file = T .. 'flame', across = 4, down = 4, wide = 0.0550, shape = 0.5000, foot = 0.9400 },
		pool = { file = T .. 'pool' },
		day = { file = T .. 'daylight' },
		smoke = { file = T .. 'smoke' },
	},
}
