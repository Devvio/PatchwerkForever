-- Globe (Thread): which dungeon now. The dungeons and raids as a list in the stone panel (Here.lua), by what they are to you:
--
--     Dungeons
--     For You Now
--     Deadmines  17-26                    3 quests
--     Wailing Caverns  17-24              1 quest
--     Later
--     Shadowfang Keep  22-30
--     Behind You
--     Ragefire Chasm  13-18
--
-- For you now are those your level is right for, and those you have quests for, most quests first. Pointed at, one says how
-- many quests there are to pick up, which of its parts are for you, whether you are saved to it, and how far its door is. A
-- press opens its map. In Go To, and under the zones for your level.
local _, ns = ...
if not (ns.linked and ns.QuestsIn and ns.DungeonLevels and ns.SavedTo) then return end
local G = ns.G

local GREY = ns.SOFT

local function Tip(one)
	local tip = { ns.DungeonKind(one.id) }
	if one.own > 0 then tip[#tip + 1] = ns.Count(one.own, 'You have 1 quest for it', 'You have %d quests for it') .. (one.done > 0 and (', %d to hand in'):format(one.done) or '') end
	local _, now = ns.QuestsInto(one.id)
	if now and now > 0 then tip[#tip + 1] = ns.Count(now, '1 quest to pick up for it', '%d quests to pick up for it') end
	local parts, me = {}, ns.MyLevel()
	for _, part in ipairs(ns.InsideMapOf(one.id).parts or {}) do
		if me and part.least and me >= part.least and me <= part.most then parts[#parts + 1] = part.name end
	end
	if #parts > 0 then tip[#tip + 1] = 'For your level: ' .. table.concat(parts, ', ') end
	if one.saved then tip[#tip + 1] = one.saved.all > 0 and ('Saved to it, %d of %d fallen'):format(one.saved.done, one.saved.all) or 'Saved to it' end
	local door = ns.DungeonDoor(one.id)
	local far = door and ns.AwayFrom(door.p)
	if far and far ~= '' then tip[#tip + 1] = 'Its door: ' .. far end
	return tip
end

-- { now = { ... }, later = { ... }, behind = { ... }, other = { ... } }, each { id, name, least, most, own, done, saved }.
function ns.DungeonsForMe()
	local out = { now = {}, later = {}, behind = {}, other = {} }
	local me, mine = ns.MyLevel(), ns.QuestsByDungeon()
	for id, mp in pairs(ns.ROOMS.maps) do
		if mp.fit and (mp.kind == 1 or mp.kind == 2) then
			local least, most = ns.DungeonLevels(id)
			local quests = mine[id] or { n = 0, done = 0 }
			local one = { id = id, name = mp.name, raid = mp.kind == 2, least = least, most = most, own = quests.n, done = quests.done, saved = ns.SavedTo(id) }
			local list = one.own > 0 and 'now' or not (least and me) and 'other' or me < least and 'later' or me > most and 'behind' or 'now'
			table.insert(out[list], one)
		end
	end
	local function Sort(list, by)
		table.sort(list, function(a, b)
			local x, y = by(a), by(b)
			if x ~= y then return x < y end
			if a.name ~= b.name then return a.name < b.name end
			return a.id < b.id
		end)
	end
	-- (most quests first; then the one whose middle is nearest your level)
	Sort(out.now, function(one) return -one.own * 100 + (one.least and math.abs((one.least + one.most) / 2 - (me or 0)) or 99) end)
	Sort(out.later, function(one) return one.least end)
	Sort(out.behind, function(one) return -one.most end)
	Sort(out.other, function() return 0 end)
	return out
end

local LIST = { title = 'Dungeons', flat = true }
function LIST.Lines()
	local out = {}
	local all = ns.DungeonsForMe()
	for _, group in ipairs({ { 'now', 'For You Now' }, { 'later', 'Later' }, { 'behind', 'Behind You' }, { 'other', 'No Levels Known' } }) do
		for i, one in ipairs(all[group[1]]) do
			if i == 1 then out[#out + 1] = { head = true, text = group[2] } end
			out[#out + 1] = { icon = one.saved and 'fallen' or one.raid and 'boss' or 'door', name = one.name, id = one.id,
				text = one.name .. (one.least and '  ' .. ns.LevelsText(one.least, one.most) or '') .. (one.saved and GREY:format(', saved') or ''),
				far = one.own > 0 and ns.Count(one.own, '1 quest', '%d quests') or '', tip = Tip(one), does = 'open its map', click = function()
					ns.HereShow(nil)
					ns.InsideOpen(one.id)
				end }
		end
	end
	if #out > 0 and #all.now == 0 then table.insert(out, 1, { text = GREY:format('None is for your level just now.') }) end
	return out
end
function ns.WhichDungeon() ns.HereShow(LIST, ns.Using() ~= 'mouse' or nil) end
