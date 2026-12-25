-- Globe (Thread): finding a place, and views kept to come back to.
--
--   Find A Place    in Go To: a box to type in. The zones, towns, camps and landmarks the globe knows, and
--                   the flight points of your side, are listed as you type; pick one (or press Enter for the
--                   first) and the globe turns to it, with a ring there for a while
--   saved views     four views to come back to: Go To lists them (Save This View As 1 to 4, and Go To View 1
--                   to 4), and so do key bindings. Kept for every character
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks
local Guides = ns.Base and ns.Base.Guides

local cos, sin, asin, atan2, max, min = math.cos, math.sin, math.asin, math.atan2 or math.atan, math.max, math.min
local MOST = 10                       -- places listed at once
local FOUND_FOR = 30                  -- seconds the ring stays where a found place is
local VIEWS = 4

---------------------------------------------------------------------------
-- What there is to find
---------------------------------------------------------------------------
local function XY(position)
	if type(position) ~= 'table' then return nil end
	if position.GetXY then return position:GetXY() end
	return position.x, position.y
end

-- { { name, p, r (how close to go), kind }, ... }: made when the box opens.
local function Everything()
	local out, seen = {}, {}
	local function Add(name, p, r, kind)
		if type(name) == 'string' and p and not seen[name .. kind] then
			seen[name .. kind] = true
			out[#out + 1] = { name = name, low = name:lower(), p = p, r = r, kind = kind }
		end
	end
	for map, data in pairs(ns.ZONES or {}) do
		local c = G.continents[map]
		if c then
			for _, zone in ipairs(data.zones or {}) do
				G.Outline(c, zone)
				Add(G.ZoneName(zone), zone.mid, G.FitRadius(zone.reach), 'Zone')
			end
		end
	end
	if ns.NamedPlaces then
		for _, place in ipairs(ns.NamedPlaces()) do Add(place.name, place.p, G.FitRadius(0.012), 'Place') end
	end
	local taxi = rawget(_G, 'C_TaxiMap')
	if type(taxi) == 'table' and taxi.GetTaxiNodesForMap and Guides and Guides.WorldOf then
		local side = UnitFactionGroup and UnitFactionGroup('player')
		local sides = Enum and Enum.FlightPathFaction or {}
		local horde, alliance = sides.Horde or 1, sides.Alliance or 2
		for map in pairs(G.continents) do
			local uiMap = G.UiMap(map)
			local ok, nodes = pcall(taxi.GetTaxiNodesForMap, uiMap or 0)
			for _, node in ipairs(uiMap and ok and type(nodes) == 'table' and nodes or {}) do
				local theirs = (node.faction == horde and side ~= 'Horde') or (node.faction == alliance and side ~= 'Alliance')
				local x, y = XY(node.position)
				if not theirs and x then
					local m, wx, wy = Guides.WorldOf(uiMap, x, y)
					Add(node.name, m and Marks.Where(m, wx, wy), G.FitRadius(0.012), 'Flight Point')
				end
			end
		end
	end
	return out
end

-- Those whose names have the words typed in them: names that begin with them first, then by name.
local function Matching(list, text)
	local want = (text or ''):lower():gsub('^%s+', ''):gsub('%s+$', '')
	if want == '' then return {} end
	-- (the name itself first, then names that begin with it, then a word in them that does, then the rest;
	-- the shorter name first among those)
	local found = {}
	for _, one in ipairs(list) do
		local at = one.low:find(want, 1, true)
		if at then
			local rank = (one.low == want and 0) or (at == 1 and 1) or (one.low:sub(at - 1, at - 1):find('[%s%p]') and 2) or 3
			found[#found + 1] = { one = one, rank = rank }
		end
	end
	table.sort(found, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		if #a.one.name ~= #b.one.name then return #a.one.name < #b.one.name end
		return a.one.name < b.one.name
	end)
	local out = {}
	for i = 1, min(MOST, #found) do out[i] = found[i].one end
	return out
end

---------------------------------------------------------------------------
-- The ring where a found place is
---------------------------------------------------------------------------
local found                           -- { name, p, at }
Marks.Source('found', {
	order = 96,
	every = 2,
	Shown = function() return found ~= nil end,
	Fill = function(mark)
		if GetTime() - found.at > FOUND_FOR then
			found = nil
			return
		end
		mark({ p = found.p, icon = Marks.Icon('ring'), tint = { 1, 0.86, 0.4 }, size = 30, rank = 95, keep = true, name = found.name,
			lines = { found.kind } })
	end,
})

local function Go(one)
	found = { name = one.name, p = one.p, at = GetTime(), kind = one.kind }
	Marks.Changed('found')
	G.GlideTo(one.p, one.r)
end

---------------------------------------------------------------------------
-- The box
---------------------------------------------------------------------------
local box
local function Box()
	if box then return box end
	local _, view = G.Frames()
	box = CreateFrame('Frame', nil, view)
	box:SetSize(260, 26)
	box:SetPoint('TOP', view, 'TOP', 0, -10)
	box:SetFrameLevel(view:GetFrameLevel() + 20)
	box:EnableMouse(true)
	local back = box:CreateTexture(nil, 'BACKGROUND')
	back:SetPoint('TOPLEFT', box, 'TOPLEFT', -6, 6)
	back:SetPoint('BOTTOMRIGHT', box, 'BOTTOMRIGHT', 6, -6)
	back:SetColorTexture(0.05, 0.04, 0.03, 0.9)
	box.back = back
	ns.GlobeFit(box, 'panel', { hide = { back }, corner = 12 })
	local edit = CreateFrame('EditBox', nil, box, 'InputBoxTemplate')
	edit:SetSize(240, 22)
	edit:SetPoint('TOP', box, 'TOP', 4, 0)
	edit:SetAutoFocus(true)
	box.edit = edit
	box.rows = {}
	for i = 1, MOST do
		local row = CreateFrame('Button', nil, box)
		row.text = row:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		ns.PanelWords(row.text, 'line', 'stone')
		row.text:SetPoint('LEFT', row, 'LEFT', 4, 0)
		row.text:SetPoint('RIGHT', row, 'RIGHT', -4, 0)
		row.text:SetJustifyH('LEFT')
		local lit = row:CreateTexture(nil, 'HIGHLIGHT')
		lit:SetAllPoints(row)
		lit:SetColorTexture(1, 0.82, 0.3, 0.2)
		row:SetScript('OnClick', function(self)
			if self.one then
				box:Hide()
				Go(self.one)
			end
		end)
		row:Hide()
		box.rows[i] = row
	end
	local function List()
		box.shown = Matching(box.all or {}, edit:GetText())
		-- (as large as its words are: Text Size)
		local s = math.max(1, ns.TextScale())
		local step = math.floor(19 * s + 0.5)
		box:SetWidth(280 * s)
		edit:SetWidth(280 * s - 20)
		for i, row in ipairs(box.rows) do
			local one = box.shown[i]
			row.one = one
			row:SetSize(280 * s - 10, step)
			row:ClearAllPoints()
			row:SetPoint('TOPLEFT', box, 'TOPLEFT', 2, -26 - (i - 1) * step)
			if one then
				row.text:SetText(('%s  |cffc8bca4%s|r'):format(one.name, one.kind))
				row:Show()
			else
				row:Hide()
			end
		end
		back:SetPoint('BOTTOMRIGHT', box, 'BOTTOMRIGHT', 6, -6 - #box.shown * step)
	end
	box.List = List
	edit:SetScript('OnTextChanged', function() List() end)
	edit:SetScript('OnEnterPressed', function()
		local one = box.shown and box.shown[1]
		box:Hide()
		if one then Go(one) end
	end)
	edit:SetScript('OnEscapePressed', function() box:Hide() end)
	box:Hide()
	return box
end

function ns.FindAPlace()
	local b = Box()
	b.all = Everything()
	b.edit:SetText('')
	b.List()
	b:Show()
	if b.edit.SetFocus then b.edit:SetFocus() end
end

ns.GlobeOn('hide', function() if box then box:Hide() end end)

---------------------------------------------------------------------------
-- Saved views
---------------------------------------------------------------------------
local function Views()
	local db = ns.Kept()
	if type(db.views) ~= 'table' then db.views = {} end
	return db.views
end

local function Save(i)
	local look = G.look
	Views()[i] = { lat = look.lat, lon = look.lon, zoom = look.r / G.Least() }
	ns.Print(('This view is kept as view %d.'):format(i))
end

local function Back(i)
	local v = Views()[i]
	if type(v) ~= 'table' or type(v.lat) ~= 'number' then
		ns.Print(('There is no view %d yet: Go To has Save This View.'):format(i))
		return
	end
	ns.Toggle(true)
	if ns.FlatLeave then ns.FlatLeave() end
	G.GlideTo({ cos(v.lat) * cos(v.lon), cos(v.lat) * sin(v.lon), sin(v.lat) }, max(G.Least(), (tonumber(v.zoom) or 1) * G.Least()))
end
ns.SavedView = Back

ns.GlobeOn('goto', function(root)
	root:CreateButton('Find A Place', function() ns.FindAPlace() end)
	local sub = root:CreateButton('Saved Views')
	local views = Views()
	for i = 1, VIEWS do
		if type(views[i]) == 'table' then sub:CreateButton(('Go To View %d'):format(i), function() Back(i) end) end
	end
	for i = 1, VIEWS do
		sub:CreateButton(('Save This View As %d'):format(i), function() Save(i) end)
	end
end)

ns.GlobeOn('key', function(what)
	local i = tonumber(what:match('^view(%d)$'))
	if i then
		Back(i)
		return true
	end
	i = tonumber(what:match('^save(%d)$'))
	if i then
		Save(i)
		return true
	end
	if what == 'find' then
		ns.FindAPlace()
		return true
	end
	return false
end)

-- For the checks outside the game.
function ns.FindState()
	return { shown = box and box:IsShown() or false, list = box and box.shown, found = found, views = Views() }
end
