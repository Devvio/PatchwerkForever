-- Globe (Thread): who has the flag, on a battleground.
--
-- By name, from the game's own word, whichever of these it gives: the unit it keeps for whoever carries a flag
-- (arena1, arena2), the flag as a buff on you or on one of your group, and what it says of flags in chat. Where they are
-- is only what the game itself shows: the flags on its map, and the places of your own group.
local _, ns = ...
if not (ns.linked and ns.FieldMine and ns.Score and ns.WalkTo) then return end
local Marks = ns.Marks
local Plain = ns.Plain
local GREY = ns.SOFT

local MOST = 8
local TOGETHER = 40                   -- yards between a flag on the map and one who carries it: nearer, it is theirs
local BUFF = { Alliance = 23333, Horde = 23335 }      -- by who carries it: the Horde's flag, the Alliance's
local OTHER = { Alliance = 'Horde', Horde = 'Alliance' }

local pvp = rawget(_G, 'C_PvP') or {}
local auras = rawget(_G, 'C_UnitAuras') or {}

local function Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if ok then return a, b, c end
	return nil
end
local function Number(v) return Plain(v) and type(v) == 'number' and v or nil end
local function Text(v) return Plain(v) and type(v) == 'string' and v ~= '' and v or nil end

-- As the chat told it: by side, who took a flag up last, and whether it said that they have it still.
local told = {}                       -- { Alliance = { name, has }, Horde = the same }
local function Heard(side)
	return function(words, name)
		words, name = Text(words), Text(name)
		if not (words and ns.FieldMine()) then return end
		local low = words:lower()
		name = name or words:match('picked up by ([^%s!]+)')
		if low:find('dropped', 1, true) or low:find('captured', 1, true) then
			told[side] = nil
		elseif low:find('picked up', 1, true) then
			told[side] = name and { name = name, has = true } or nil
		elseif name and not low:find('returned', 1, true) then
			-- (in another language: theirs, if the score's flag says that their side has one)
			told[side] = { name = name }
		end
		Marks.Changed('field')
	end
end
Marks.On('CHAT_MSG_BG_SYSTEM_ALLIANCE', Heard('Alliance'))
Marks.On('CHAT_MSG_BG_SYSTEM_HORDE', Heard('Horde'))
Marks.On('PLAYER_ENTERING_WORLD', function() told = {} end)
Marks.On('ARENA_OPPONENT_UPDATE', function() Marks.Changed('field') end)

-- Who carries a flag now, by their side: { name, unit, land, x, y (where, if the game says it) }.
local function Carriers()
	local out = {}
	local function Put(side, name, unit)
		if not side or out[side] then return end
		local one = { side = side, name = name, unit = unit }
		if unit then one.land, one.x, one.y = ns.UnitGround(unit) end
		out[side] = one
	end
	for i = 1, 2 do
		local unit = 'arena' .. i
		local name, side = Text((Ask(UnitName, unit))), Text((Ask(UnitFactionGroup, unit)))
		if name and OTHER[side or ''] then Put(side, name, unit) end
	end
	local mine = ns.MySide()
	if auras.GetUnitAuraBySpellID and not out[mine] then
		local function Has(unit) return Plain((Ask(auras.GetUnitAuraBySpellID, unit, BUFF[mine]))) end
		if Has('player') then
			Put(mine, 'You', 'player')
		else
			for _, one in ipairs(ns.GroupPeople()) do
				if Has(one.unit) then Put(mine, one.name, one.unit) break end
			end
		end
	end
	local score = ns.Score()
	for side, one in pairs(told) do
		if one.has or score and score[side].flag then
			-- (one of your group, by name: then where they are is known too)
			local unit
			for _, who in ipairs(ns.GroupPeople()) do if who.name == one.name then unit = who.unit end end
			Put(side, one.name, unit)
		end
	end
	return out
end

-- The flags as the game has them on that map, and who carries each: { { u, v, picture, land, x, y, who }, ... }; and all
-- who carry one, on the map or not.
local function Flags(ui)
	local list, who = {}, ui == ns.FieldMine() and Carriers() or {}
	for i = 1, math.min(Number(Ask(rawget(_G, 'GetNumBattlefieldFlagPositions'))) or 0, MOST) do
		local u, v, picture = Ask(pvp.GetBattlefieldFlagPosition, i, ui)
		u, v = Number(u), Number(v)
		if u and v and (u ~= 0 or v ~= 0) then
			local land, x, y = ns.FlatGround(u, v)
			local own = Plain(picture) and (type(picture) == 'number' or type(picture) == 'string') and picture ~= 0 and picture ~= ''
			list[#list + 1] = { u = u, v = v, picture = own and picture or nil, land = land, x = x, y = y }
		end
	end
	local left = {}
	for _, one in pairs(who) do
		for _, flag in ipairs(list) do
			if not flag.who and not one.flag and one.x and flag.x and (one.x - flag.x) ^ 2 + (one.y - flag.y) ^ 2 < TOGETHER * TOGETHER then flag.who, one.flag = one, flag end
		end
		if not one.flag then left[#left + 1] = one end
	end
	-- (one flag and one who carries one left: that is theirs)
	local free = {}
	for _, flag in ipairs(list) do if not flag.who then free[#free + 1] = flag end end
	if #left == 1 and #free == 1 and not left[1].x then left[1].flag, free[1].who = free[1], left[1] end
	return list, who
end

local function Carries(one) return ("%s the %s's flag"):format(one.unit == 'player' and 'Carry' or 'Carries', ns.SideName(OTHER[one.side])) end

-- The marks for them (Places.lua, with the vehicles).
function ns.FlagMarks(ui, mark)
	for _, flag in ipairs((Flags(ui))) do
		local who = flag.who
		mark({ on = ui, u = flag.u, v = flag.v, size = 24, rank = 82, keep = true, icon = flag.picture or Marks.Icon('flag'), name = who and who.name or 'Flag', what = who and Carries(who) or nil,
			words = who and who.name or nil, unit = who and who.unit ~= 'player' and who.x and who.unit or nil })
	end
end

-- In What Is Here (Battle.lua): who has one, and which way.
function ns.FlagLines(ui, add)
	if ui ~= ns.FieldMine() then return end
	local _, who = Flags(ui)
	local head
	local function Add(line)
		if not head then
			head = true
			add({ head = true, text = 'Flags' })
		end
		add(line)
	end
	local score, mine = ns.Score(), ns.MySide()
	for _, side in ipairs({ OTHER[mine], mine }) do
		local one = who[side]
		if one then
			local at = one.x and one or one.flag
			local far = one.unit == 'player' and '' or at and ns.Away(at.land, at.x, at.y) or 'out of sight'
			Add({ icon = side == 'Horde' and 'horde' or 'ally', text = one.name, far = far, tip = { Carries(one) }, does = at and one.unit ~= 'player' and 'show the way there' or nil,
				click = at and one.unit ~= 'player' and function() ns.WalkTo({ map = at.land, x = at.x, y = at.y, name = one.name, unit = one.x and one.unit or nil }) end or nil })
		elseif score and score[side].flag then
			Add({ icon = side == 'Horde' and 'horde' or 'ally', text = GREY:format(('Somebody of the %s'):format(ns.SideName(side))), tip = { ("Carries the %s's flag"):format(ns.SideName(OTHER[side])) } })
		end
	end
end
