-- Globe (Thread): what is marked on a dungeon's own map.
--
--   ways in      where you stand as you come in (Parts.lua). The game does not say where you are in most dungeons: the
--                way in is then what a map can be read from. Where I Am, pressed there, brings the map to it, and
--                pressed again shows the whole
--
-- All of it is on the dungeon's map alone (Marks.lua: on = 'inside:36', u and v yards north and west).
local _, ns = ...
if not (ns.linked and ns.Marks and ns.InsideOpen) then return end
local Marks = ns.Marks

-- The dungeon whose map is up: its number and what is known of its map; nil with none.
local function Up()
	local d = ns.FlatNow()
	if d and d.inside and not d.map then return d.inside.id, d end
	return nil
end

Marks.Source('waysin', {
	order = 32, plain = true,
	Shown = function() return ns.Get('globePlaces') and Up() ~= nil end,
	Key = function()
		local id, d = Up()
		return id and id .. (d.parts and not d.part and ' whole' or '')
	end,
	Fill = function(mark)
		local id, d = Up()
		for _, way in ipairs(id and ns.DUNGEON_WAYS[id] or {}) do
			-- (on the whole of a dungeon in parts, the parts' names have the room)
			mark({ on = d.ui, u = way[1], v = way[2], icon = Marks.Icon('door'), size = 22, rank = 60, keep = true, dy = 0,
				name = way[3] or 'Way in', what = 'Where you come into ' .. d.name, words = not (d.parts and not d.part) and (way[3] or 'Way in') or nil })
		end
	end,
})

-- Where you most likely are in a dungeon that does not say (north, west): for Where I Am (Inside.lua).
function ns.InsideGuess(id)
	local ways = ns.DUNGEON_WAYS[id]
	-- (more than one way in: nothing says which it was)
	if ways and #ways == 1 then return ways[1][1], ways[1][2], ways[1][3] or 'the way in' end
	return nil
end
