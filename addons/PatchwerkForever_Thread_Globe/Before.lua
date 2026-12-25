-- Globe (Thread): before you go in: a battleground's map looked at from outside. What Is Here has what it is about, how
-- many a side and from which level, whether you are signed up for it and how long that takes, and who signs you up: the
-- nearest battlemasters known, from QuestieDB (Services.lua) and of those you have talked to (Met.lua). The places on its
-- map are the ones it had when you were last in it.
local _, ns = ...
if not (ns.linked and ns.FieldMine and ns.FieldRead and ns.GoToPlace and ns.AreaAt) then return end
local G, Marks = ns.G, ns.Marks
local Plain = ns.Plain
local GREY = ns.SOFT

local LISTED = 3                      -- battlemasters listed, the nearest
local MOST = 20                       -- battlegrounds and sign-ups asked for

-- What each is about; from which level; and its name in the trade of who signs you up for it (none: for all).
local ABOUT = {
	[1459] = { 'Kill their general', { 'Their general stands in the keep at the far end.', 'Towers and graveyards on the way can be taken', 'and held.' }, 51, 'alterac valley' },
	[1460] = { 'Bring home three flags', { 'Take the flag out of their base and carry it', 'to yours, while your own is in its place.' }, 10, 'warsong gulch' },
	[1461] = { 'Hold the most places', { 'There are five. Each gives points to the side that', 'holds it, and the side with enough of them wins.' }, 20, 'arathi basin' },
}

local Ask, Text, Number = ns.Ask, ns.TextOf, ns.NumberOf

-- What the game's own list of battlegrounds says of one (by its land): its words about it, whether you may go in.
local pvp = rawget(_G, 'C_PvP') or {}
local function Told(land)
	for i = 1, MOST do
		local info = Ask(pvp.GetBattlegroundInfo, i)
		if type(info) ~= 'table' then return nil end
		if Number(info.mapID) == land then return Text(info.longDescription) or Text(info.shortDescription) or Text(info.mapDescription), info.canEnter end
	end
end

-- Signed up for it: in words, and how long; nil where you are not.
local function Queued(name)
	for i = 1, Number(Ask(rawget(_G, 'GetMaxBattlefieldID'))) or 3 do
		local status, of = Ask(rawget(_G, 'GetBattlefieldStatus'), i)
		if status and Text(of) == name then
			if status == 'confirm' then return 'You can go in now', '' end
			if status == 'queued' then
				local waited, takes = Number(Ask(rawget(_G, 'GetBattlefieldTimeWaited'), i)) or 0, Number(Ask(rawget(_G, 'GetBattlefieldEstimatedWaitTime'), i)) or 0
				return 'You are signed up', ns.Took(waited / 1000), takes > 0 and { ('It takes about %s.'):format(ns.Took(takes / 1000)) } or nil
			end
		end
	end
end

-- Who signs you up for it: { { name, p, area }, ... }; and whether all are known.
local function Known(trade)
	local out, sure = {}, true
	local function Add(land, one, name)
		local low = (one.trade or ''):lower()
		if not low:find('battlemaster', 1, true) or low ~= 'battlemaster' and not low:find(trade, 1, true) then return end
		local p = Marks.Where(land, one.x, one.y)
		local area, _, zone = nil, nil, nil
		if p then area, _, zone = ns.AreaAt(p) end
		local at = zone and G.ZoneName(zone) or area
		if at then out[#out + 1] = { name = name or 'Battlemaster', p = p, area = at } end
	end
	for land in pairs(G.continents) do
		local list, whole = ns.Workers(land)
		sure = sure and whole
		for _, one in ipairs(list) do Add(land, one, ns.WorkerName and ns.WorkerName(one.id)) end
		for _, one in ipairs(ns.Met and ns.Met(land) or {}) do Add(land, one, one.name) end
	end
	return out, sure
end
-- The nearest of them in each place, the nearest first.
local function Nearest(all)
	for _, one in ipairs(all) do
		local far, yards = ns.AwayFrom(one.p)
		one.far, one.yards = yards and far or 'another continent', yards or math.huge
	end
	table.sort(all, function(a, b)
		if a.yards ~= b.yards then return a.yards < b.yards end
		if a.area ~= b.area then return a.area < b.area end
		return a.name < b.name
	end)
	local out, by = {}, {}
	for _, one in ipairs(all) do
		if not by[one.area] then by[one.area], out[#out + 1] = true, one end
	end
	return out
end

-- For What Is Here (Battle.lua), over the map of one you are not in.
local made = {}                       -- by map: { all, sure }: who they are, looked for again when more is known; { list, at }: the nearest, again after a while (you walk)
function ns.BeforeLines(d, add)
	local about = ABOUT[d.ui]
	if not about or d.ui == ns.FieldMine() then return end
	local words, may = Told(d.land)
	add({ head = true, text = 'What It Is About' })
	add({ text = about[1], tip = words and { words } or about[2] })
	add({ text = 'Players', far = ('%d a side'):format(ns.FIELDS[d.ui]) })
	local low = ns.MyLevel() < about[3] or Plain(may) and may == false
	add({ text = 'From level', far = low and ('%d, you are %d'):format(about[3], ns.MyLevel()) or tostring(about[3]) })
	add({ head = true, text = 'Signing Up' })
	local queued, long, tip = Queued(d.name)
	if queued then add({ icon = 'flag', text = queued, far = long, tip = tip }) end
	local was = made[d.ui]
	if not was then
		was = { at = -1e9 }
		was.all, was.sure = Known(about[4])
		made[d.ui] = was
	end
	if GetTime() - was.at > 5 then was.list, was.at = Nearest(was.all), GetTime() end
	for i, one in ipairs(was.list) do
		if i > LISTED then break end
		add({ icon = 'flag', text = one.area, far = one.far, tip = { one.name, 'Battlemaster' }, does = 'show them on the globe', click = function() ns.GoToPlace({ name = one.name, kind = 'Battlemaster', p = one.p }, true) end })
	end
	if #was.list == 0 then
		add({ text = GREY:format(was.sure and 'A battlemaster, in a city' or 'Looking for battlemasters ...'), tip = was.sure and { 'They stand in the cities of your side.', 'One you have talked to is kept here.' } or nil })
	end
end
ns.WorkersFor(function()
	local d = ns.FieldUp()
	return d ~= nil and d.ui ~= ns.FieldMine()
end, function()
	made = {}
	if ns.FieldUp() then ns.HereStale() end
end)

-- The places a battleground had when you were last in it, for its map from outside: fields[its map][name] = { u, v }.
Marks.On('AREA_POIS_UPDATED', function()
	local ui = ns.FieldMine()
	if not ui then return end
	local kept = ns.KeptFor('fields', ui, true)
	for _, one in ipairs(ns.FieldRead(ui)) do kept[one.name] = { one.u, one.v } end
end)
function ns.FieldRemembered(ui)
	local out = {}
	if ui == ns.FieldMine() then return out end
	for name, at in pairs(ns.KeptFor('fields', ui)) do
		out[#out + 1] = { id = name, name = name, info = {}, u = at[1], v = at[2] }
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out
end
