-- Globe (Thread): where you have been in a dungeon.
--
-- While you are in a dungeon its map has the rooms you have been in as they are, and the others lighter (on parchment) or
-- darker (Minimap Pictures), so what is left to do is seen at a glance. It is for this visit: another dungeon, or half an
-- hour away from this one (the game's own time until an empty dungeon begins anew), starts over, and so does Start Over
-- in Tools. Fog Of War off, and all rooms are alike.
--
-- Where you are comes from the game where it says so; else from the room you are in, by its name, once you have shown it
-- to the map (Indoors.lua). Two rooms over each other are told apart by nothing the game gives: both count. Kept for each
-- character: been = { id, at, rooms = { [picture] = true }, n }.
local _, ns = ...
if not (ns.linked and ns.InsideEachOver and ns.RoomNow) then return end

local AWAY = 30 * 60                  -- seconds away after which a visit is another one
local STEP = 1                        -- seconds between two looks at where you are

local function Kept()
	local been = ns.Mine().been
	return type(been) == 'table' and type(been.rooms) == 'table' and been or nil
end
-- The dungeon you are in, by the game's number, where it has a map here.
local function Mine()
	local d = IsInInstance and IsInInstance() and ns.InsideMine()
	return d and not d.map and d.inside or nil
end

local function Add(been, mp, north, west)
	local new = false
	ns.InsideEachOver(mp, north, west, function(key)
		if not been.rooms[key] then been.rooms[key], been.n, new = true, been.n + 1, true end
	end)
	return new
end
local function Begin(mp)
	-- (what has fallen on this visit stays fallen when only the rooms start over)
	local was = Kept()
	local been = { id = mp.id, at = time(), rooms = {}, n = 0, fallen = was and was.id == mp.id and time() - was.at < AWAY and was.fallen or nil }
	ns.Mine().been = been
	return been
end
local function Look(mp)
	local been, now = Kept(), time()
	if not (been and been.id == mp.id and now - been.at < AWAY) then been = Begin(mp) end
	been.at = now
	local north, west, given = ns.InsideHere(mp)
	if north then
		local name = ns.RoomName(mp)
		if name then ns.RoomLearn(mp.id, name, north, west) end
	elseif given == false then
		north, west = ns.RoomNow(mp)
	end
	if north and Add(been, mp, north, west) then
		ns.InsideAgain()
	end
end

-- The rooms of that dungeon you have been in on this visit (picture = true); nil where all are drawn alike.
function ns.Been(id)
	local been = ns.Get('globeExplore') and Kept()
	return been and been.id == id and been.n > 0 and ns.InDungeon(id) and been.rooms or nil
end

ns.OnSetting(function(key) if key == 'globeExplore' then ns.InsideAgain() end end)

-- One has fallen, where you are now: kept with this visit. The dungeon's map, and whether that is news; nil outside one.
function ns.FallenAdd(name)
	local mp = Mine()
	if not mp then return nil end
	Look(mp)
	local been = Kept()
	been.fallen = been.fallen or {}
	local new = not been.fallen[name]
	been.fallen[name] = been.at
	return mp, new
end
-- Those that fell in a dungeon on this visit: { [name] = when }. Looked at from outside too, while it is still this visit.
function ns.FallenNow(id)
	local been = Kept()
	return been and been.id == id and time() - been.at < AWAY and been.fallen or {}
end

-- (looked at while you are in a dungeon, the globe open or not)
local watch, inIt = CreateFrame('Frame'), nil
watch:SetScript('OnUpdate', function(self, elapsed)
	self.t = (self.t or 0) + elapsed
	if self.t < STEP then return end
	self.t = 0
	if inIt then ns.Try('the globe', Look, inIt) end
end)
watch:Hide()
local function Set()
	local was = inIt
	inIt = Mine()
	if inIt ~= was then ns.InsideAgain() end
	watch:SetShown(inIt ~= nil)
end
for _, event in ipairs({ 'PLAYER_ENTERING_WORLD', 'ZONE_CHANGED_NEW_AREA', 'ZONE_CHANGED', 'ZONE_CHANGED_INDOORS' }) do ns.Marks.On(event, function() ns.Try('the globe', Set) end) end

ns.GlobeOn('tools', function(root)
	local id, d = ns.DungeonUp()
	if not (id and ns.Been(id)) then return end
	root:CreateButton('Start Over: Rooms Been In', function()
		local was = Kept()
		Begin(d.inside)
		ns.InsideAgain()
		ns.Did('All rooms are new again.', 'the rooms you have been in', function()
			ns.Mine().been = was
			ns.InsideAgain()
		end)
	end)
end)
