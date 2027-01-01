-- Globe (Thread): where a creature or a thing is, all its places on the land at once.
--
-- Show Them All on its page (LorePage.lua) marks every place QuestieDB knows of with a small dot, and the nearest with a ring
-- of its own; of an item, the places of what it is had from. They stay, over shutting the globe too, until others are shown or
-- they are put away (on the page, or in What Is Here, where a line tells of them). One thing at a time.
-- The dots are looked through, not pressed: what lies under them is still pointed at.
local _, ns = ...
if not (ns.linked and ns.G and ns.Marks and ns.LoreSpots) then return end
local G, Marks = ns.G, ns.Marks
local sin, cos, min = math.sin, math.cos, math.min

local MOST = 300                      -- dots at most: the nearest to the middle of the picture
local CELL = 0.06                     -- and chosen anew when that has moved about so far (radians)
local APART = 0.00012                 -- two places nearer than this are one dot (radians)
local RING = { 1.00, 0.62, 0.16 }

local WALKED = 25                     -- yards you go before the nearest is looked for anew
local all                             -- { name, groups = { { kind, ids }, ... }, spots = { { p, at }, ... } the nearest to you first }

-- Every place of a few kinds of things, thinned, the nearest to you first.
local function Spots(groups)
	local out, near = {}, {}
	local _, me = G.MyPlace()
	for _, group in ipairs(groups) do
		for _, spot in ipairs(ns.LoreSpots(group.kind, group.ids)) do
			local p = Marks.Where(spot[1], spot[2], spot[3])
			if p then
				-- (a grid fine enough that two in one square are one place)
				local key = ('%d %d %d'):format(p[1] / APART, p[2] / APART, p[3] / APART)
				if not near[key] then
					near[key] = true
					out[#out + 1] = { p = p, group = group.name and group or nil, at = me and -G.Dot(me, p) or 0 }
				end
			end
		end
	end
	table.sort(out, function(a, b) return a.at < b.at end)
	return out
end

function ns.PlacesSaid(n) return n == 1 and '1 place' or ns.Grouped(n) .. ' places' end

-- Shown, or with nothing named put away. Again: what opens the list they were shown from. A group may have a name, and say
-- what it is (says): then each place of it is a mark of its own, pointed at and pressed like another.
function ns.LoreShow(name, groups, Again)
	all = name and { name = name, groups = groups, spots = Spots(groups), Again = Again } or nil
	Marks.Changed('lore')
	ns.HereStale()
end
function ns.LoreShows() return all and all.name or nil, all and #all.spots or 0 end
function ns.LoreShowsAgain()
	if all then all.Again() end
end

Marks.Source('lore', {
	order = 30,
	plain = true,
	Shown = function() return all ~= nil end,
	Key = function()
		local _, _, x, y = G.MyPlace()
		return ('%d %d '):format((x or 0) / WALKED, (y or 0) / WALKED) .. (#all.spots > MOST and ('%d %d'):format(G.look.lat / CELL, G.look.lon / CELL) or '')
	end,
	Fill = function(mark)
		local some = all.spots
		if #some > MOST then
			local lat, lon = G.look.lat, G.look.lon
			local mid, by = { cos(lat) * cos(lon), cos(lat) * sin(lon), sin(lat) }, {}
			some = {}
			for i, one in ipairs(all.spots) do some[i], by[one] = one, -G.Dot(mid, one.p) end
			table.sort(some, function(a, b) return by[a] < by[b] end)
		end
		for i = 1, min(MOST, #some) do
			local group = some[i].group
			if group then
				mark({ p = some[i].p, icon = Marks.Icon('badge'), tint = group.tint or RING, size = 15, rank = 25, minor = true, name = group.name, what = group.says, does = { 'its page' },
					click = function() ns.LoreOpen(group.kind, group.ids, group.name) end })
			else
				mark({ p = some[i].p, icon = Marks.Icon('badge'), tint = RING, size = 13, under = true })
			end
		end
		-- (the nearest to where you are now, not to where you were when they were asked for)
		local _, me = G.MyPlace()
		local near, off = all.spots[1], nil
		for _, one in ipairs(me and all.spots or {}) do
			local at = G.Dot(me, one.p)
			if not off or at > off then near, off = one, at end
		end
		if near and not near.group then
			mark({ p = near.p, icon = Marks.Icon('ring'), tint = RING, size = 24, rank = 60, keep = true, name = all.name, what = 'The Nearest',
				does = { 'its page' }, click = ns.LoreShowsAgain })
		end
	end,
})
