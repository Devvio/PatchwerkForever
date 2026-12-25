-- Globe (Thread): the marks of a dungeon's map, between you and your group.
--
-- One of yours (OwnMarks.lua) is sent by Share With Your Group, where it is pressed; all you have put on the map that is up
-- by Share My Marks Here in the Group menu. Those with the globe have them on the same map, with whose they are; pressed,
-- one can be kept, and is then their own. What is not kept is gone when they log out, or leave the group.
local _, ns = ...
if not (ns.linked and ns.DungeonUp and ns.GroupSend and ns.OwnKinds) then return end
local Marks, Up = ns.Marks, ns.DungeonUp

local MOST = 40                       -- of one of your group's, in one dungeon
local SAME = 15                       -- yards: one of the same name this near one of yours is the same mark
local floor = math.floor
local given = {}                      -- by dungeon: { { kind, name, north, west, from, colour }, ... }

-- (what may not be in a name: the game's own codes for pictures, colours and links)
local function Clean(name) return (name:gsub('[|%c]', '')) end

-- Whether there is one like it: in a list, under the same name and near by.
local function Like(list, one)
	for i, m in ipairs(list) do
		if m.kind == one.kind and ns.BareName(m.name) == ns.BareName(one.name) and (m.north - one.north) ^ 2 + (m.west - one.west) ^ 2 < SAME ^ 2 then return i end
	end
	return nil
end
local function Given(id)
	local out, own = {}, ns.OwnList(id)
	for _, one in ipairs(given[id] or {}) do if not Like(own, one) then out[#out + 1] = one end end
	return out
end
ns.GivenMarks = Given

local function Send(id, list)
	for i, one in ipairs(list) do
		ns.GroupSend(('M:%d:%d:%d:%d:%d:%s:%s'):format(i, #list, id, floor(one.north + 0.5), floor(one.west + 0.5), one.kind, Clean(one.name)))
	end
	ns.Say(#list == 1 and ('%s is sent to your group.'):format(list[1].name) or ('Your %d marks are sent to your group.'):format(#list))
end
function ns.ShareMark(id, one) Send(id, { one }) end

-- One that comes: number i of so many.
function ns.GroupMarkCame(from, short, colour, rest)
	local i, all, id, north, west, kind, name = rest:match('^(%d+):(%d+):(%d+):(%-?%d+):(%-?%d+):(%a+):(.+)$')
	id = tonumber(id)
	local land = id and ns.LandName(id)
	if not (land and ns.OwnKinds[kind]) then return end
	local one = { kind = kind, name = Clean(name):sub(1, 40), north = tonumber(north), west = tonumber(west), from = from, short = short, colour = colour }
	local list = given[id] or {}
	given[id] = list
	local n = 0
	for _, m in ipairs(list) do if m.from == from then n = n + 1 end end
	local at = Like(list, one)
	if at then list[at] = one elseif n < MOST and one.name ~= '' then list[#list + 1] = one end
	if i ~= all then return end
	ns.DungeonChanged()
	ns.Say(tonumber(all) == 1 and ('%s shared a mark in %s: %s.'):format(short, land, one.name) or ('%s shared %d marks in %s: they are on its map.'):format(short, tonumber(all), land))
end

local function Off(id, one)
	for i, m in ipairs(given[id] or {}) do if m == one then table.remove(given[id], i) break end end
	ns.DungeonChanged()
end
Marks.Source('given', {
	order = 81, plain = true,
	Shown = function() return Up() ~= nil end,
	Key = function() return (Up()) end,
	Fill = function(mark)
		local id, d = Up()
		for _, one in ipairs(id and Given(id) or {}) do
			local kind = ns.OwnKinds[one.kind]
			mark({ on = d.ui, u = one.north, v = one.west, icon = Marks.Icon(kind.icon), size = kind.size, rank = kind.rank - 1, keep = true, name = one.name, what = 'From ' .. one.short,
				words = ('%s (%s)'):format(one.name, one.short), does = { 'the way there, or keep it' }, click = function()
					local _, view = ns.G.Frames()
					ns.G.Menu(view, function(root)
						root:CreateTitle(one.name .. ', from ' .. one.short)
						if ns.WalkLine then ns.WalkLine(root, id, one.north, one.west, one.name) end
						root:CreateButton('Keep It As Mine', function() ns.OwnKeep(id, { one }) end)
						root:CreateButton('Take It Off', function() Off(id, one) end)
						if #Given(id) > 1 then
							root:CreateButton('Keep All That Are Shared', function() ns.OwnKeep(id, Given(id)) end)
							root:CreateButton('Take All That Are Shared Off', function()
								given[id] = nil
								ns.DungeonChanged()
							end)
						end
					end)
				end })
		end
	end,
})
Marks.On('GROUP_ROSTER_UPDATE', function()
	if next(given) and not ns.PingSeen() then
		given = {}
		ns.DungeonChanged()
	end
end)

-- (the Group menu's line: Together.lua)
function ns.ShareMarksMenu(root)
	local id = Up()
	local own = id and ns.OwnList(id) or {}
	if #own > 0 then root:CreateButton('Share My Marks Here', function() Send(id, own) end) end
end
