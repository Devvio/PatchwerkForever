-- Globe (Thread): the card of a place: how to get there, in one place.
--
--     The Crossroads                    its name
--     Flight Point, The Barrens         what it is, and the zone
--     1,300 yards away                  how far, how long on foot and riding
--     3 min on foot, 2 min riding
--     Quickest: fly from Ratchet, about 4 min       where that is quicker than straight there (Plan.lua)
--     [Take Me There] [Add To Route] [Share]
--
-- It opens on a click where a click does nothing else: a mark with no page of its own, or the ground of a zone
-- that fills the picture already; on the map pin; and at a place gone to by name (Find A Place, Go To). It
-- hangs beside its place and goes with it as the globe turns. Its close button, a right-click, or a click that
-- takes the globe elsewhere puts it away. With keys or a gamepad its first button is lit as it opens: the same press
-- again presses it, left and right go along the buttons, and Step Out puts it away. Steered away from, its light goes
-- out, and the press is the globe's again.
--
-- Take Me There sets your map pin there and tracks it: the game's own arrow leads you, and Routes (Thread)
-- draws the way.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks
local MyRoute = ns.Base and ns.Base.MyRoute

local floor, ceil, max, min, abs = math.floor, math.ceil, math.max, math.min, math.abs
local PAD, GAP, ASIDE = 9, 6, 32      -- points: round it, between its buttons, and from its place
local TOWN, NEAR = 120, 12            -- and from the middle of a town; and how near its place it may lie at the least
local WIDE = 252                      -- the least room for its buttons side by side, at Text Size 100
local HIGH = 24                       -- its buttons (points)
local AGAIN = 1                       -- seconds between two looks at how far it is

local card
local at                              -- the place: { name, what, p, map, x, y, lines, ring }
local toldAt = 0
local lit                             -- the button stepped to (its number in BUTTONS), or nil
local Lay

local function Close()
	if not at then return false end
	at = nil
	ns.CardLight(nil)
	local seen = card:IsShown()
	card:Hide()
	Marks.Changed('card')
	return seen and true or false                -- (one that was out of view takes no press of Step Out)
end
ns.CardClose = Close

---------------------------------------------------------------------------
-- What its buttons do
---------------------------------------------------------------------------
local function Pinned() return ns.PinIsAt(at.map, at.x, at.y) end          -- a pin lies there; it is tracked

local function Lead()
	local here, tracked = Pinned()
	if here and tracked then
		ns.PinTrack(false)
	elseif here or ns.PinAt(at.map, at.x, at.y, at.name) then
		ns.PinTrack(true)
	else
		ns.Say('The game takes no map pin there, so it cannot lead you to it.')
	end
	Lay()
end

local function Route()
	local function Words() return ('%s is in My Route.'):format(at.name) end
	if ns.RouteAdd({ { kind = 'spot', map = at.map, x = at.x, y = at.y, label = at.name } }, Words) == 0 then
		ns.Say(('%s is already in My Route.'):format(at.name))
	end
end

local function Share(self)
	G.Menu(self, function(root)
		root:CreateTitle('Share')
		if ns.PlaceSend and ns.PingSeen() and G.continents[at.map] then root:CreateButton('Send It To Your Group', function() if at then ns.PlaceSend(at) end end) end
		if ns.PingSeen and ns.PingSeen() then root:CreateButton('Ping It For Your Group', function() if at then ns.PingAt(at.p) end end) end
		root:CreateButton('Link It In Chat', function()
			if not at then return end
			local _ = Pinned() or ns.PinAt(at.map, at.x, at.y, at.name)
			ns.PinLink(ns.PlaceWords and G.continents[at.map] and ns.PlaceWords(at) or nil)
			if at then Lay() end
		end)
	end)
end

local BUTTONS = {
	{ id = 'lead', words = function() return select(2, Pinned()) and 'Stop Leading Me' or 'Take Me There' end, click = Lead,
		tip = 'Sets your map pin there and leads you to it.' },
	{ id = 'route', words = 'Add To Route', click = Route, tip = 'Puts it at the end of My Route.', on = function() return type(MyRoute) == 'table' and MyRoute.Add end },
	{ id = 'map', words = 'Its Map', click = function() ns.InsideOpen(at.inside) end, tip = "Opens the map of the dungeon that is behind this door.", on = function() return at.inside ~= nil end },
	{ id = 'way', words = 'The Way There', click = function() ns.WayOpen(at) end, tip = 'Lists its steps, and how long each takes.', on = function() return ns.WaySays ~= nil and G.continents[at.map] ~= nil and ns.WaySays(at) ~= nil end },
	{ id = 'page', words = 'What Is There', click = function() ns.TownPage(at.name, lit and true or nil) end, tip = 'Lists what is in this place, and who works there.',
		on = function() return at.what == 'Place' and not at.flat and ns.TownNamed ~= nil and ns.TownNamed(at.name) ~= nil end },
	{ id = 'keep', words = 'Keep This Place', click = function() ns.KeepPlace(at) end, tip = 'Puts a mark of your own there, with a name you give it.',
		on = function() return ns.KeepPlace ~= nil and not at.mine and G.continents[at.map] ~= nil end },
	{ id = 'mine', words = 'Change', click = function(self) ns.ChangePlace(self, at.mine) end, tip = 'Another name or sign, or takes it off.', on = function() return at.mine ~= nil end },
	{ id = 'share', words = 'Share', click = Share, tip = 'Send it to the globes of your group, or write it in chat.' },
	{ id = 'clear', words = 'Remove Pin', click = function() ns.PinClear() if at and at.pin then Close() else Lay() end end, on = function() return (Pinned()) end },
}

local function There(i) return not BUTTONS[i].on or at and BUTTONS[i].on() or false end
local function Words(i)
	local words = BUTTONS[i].words
	return type(words) == 'function' and words() or words
end

-- The button lit for a gamepad or keys: its number, or none.
function ns.CardLight(i)
	if lit == i then return end
	if lit then ns.ButtonLit(card.buttons[lit], false) end
	lit = i
	if lit then ns.ButtonLit(card.buttons[lit], true) end
end
-- One press (Lists.lua): 'left' and 'right' along the buttons, 'press' the lit one. False where none is lit.
function ns.CardStep(what)
	if not (lit and card:IsShown()) then return false end
	if what == 'press' then
		ns.Try('the globe', BUTTONS[lit].click, card.buttons[lit])
		return true
	elseif what ~= 'left' and what ~= 'right' then
		return false
	end
	local i = lit
	repeat i = (i - 1 + (what == 'right' and 1 or -1)) % #BUTTONS + 1 until There(i)
	ns.CardLight(i)
	return true
end
-- What the lit button does, in words; nil with none lit. And whether the card is open and seen.
function ns.CardPress() return lit and card:IsShown() and Words(lit) or nil end
function ns.CardWords()
	return ns.Sentences({ card.title:GetText() or '', card.what:GetText() or '', (card.far:GetText() or ''):gsub('\n', '. ') .. '' })
end
function ns.CardShown() return at and card and card:IsShown() or false end

---------------------------------------------------------------------------
-- The card
---------------------------------------------------------------------------
local function Card()
	if card then return card end
	card = ns.StonePanel(12, Close)
	local function Line(kind, font)
		local fs = card:CreateFontString(nil, 'OVERLAY', font)
		fs:SetJustifyH('LEFT')
		ns.PanelWords(fs, kind, 'stone')
		return fs
	end
	card.what, card.far = Line('small', 'GameFontDisableSmall'), Line('line', 'GameFontHighlightSmall')
	card.buttons = {}
	for i, one in ipairs(BUTTONS) do
		local b = CreateFrame('Button', nil, card, 'UIPanelButtonTemplate')
		b:SetScript('OnClick', function(self)
			ns.TipOff()
			if at then ns.Try('the globe', one.click, self) end
		end)
		if one.tip then
			b:SetScript('OnEnter', function(self) ns.Tip(self, 'ANCHOR_BOTTOM', { name = self:GetText(), lines = one.tip }) end)
			b:SetScript('OnLeave', ns.TipOff)
		end
		ns.GlobeFit(b, 'tab')
		card.buttons[i] = b
	end
	return card
end

-- How far it is, and how long that takes.
local function Way()
	local out = {}
	if at.inside and ns.InDungeon(at.inside) then return 'You are in it' end
	local far, yards = ns.Away(at.map, at.x, at.y)
	local quick = ns.WaySays and G.continents[at.map] and ns.WaySays(at)
	if not yards then return 'On another continent' .. (quick and '\n' .. quick or '') end
	if yards < 20 then return 'You are here' end
	out[1] = far
	local foot, ride = ns.Walk(yards)
	out[2] = ('%s on foot, %s riding'):format(foot, ride)
	out[3] = quick or ns.WayWarns and G.continents[at.map] and ns.WayWarns(at) or nil
	return table.concat(out, '\n')
end

function Lay()
	if not at then return end
	local c = Card()
	local s = ns.TextScale()
	toldAt = GetTime()
	c.title:SetText(at.name)
	local zone = at.zone and not at.name:find(at.zone, 1, true) and at.zone or nil      -- (a flight point's name has it)
	c.what:SetText(at.what and zone and (at.what .. ', ' .. zone) or at.what or zone or '')
	local words = Way()
	for i = 1, min(2, #at.lines) do words = words .. '\n' .. at.lines[i] end
	-- (a spot of ground, in no town of yours: who lives there. Fight.lua)
	local live = at.ground and ns.GroundSays and ns.GroundSays(at.map, at.x, at.y, at.ground)
	if live then words = words .. '\n' .. live end
	c.far:SetText(words)
	local y = PAD
	local wide = ns.TextWide(c.title) + 18
	for _, fs in ipairs({ c.title, c.what, c.far }) do
		local text = fs:GetText()
		if text and text ~= '' then
			fs:ClearAllPoints()
			fs:SetPoint('TOPLEFT', c, 'TOPLEFT', PAD, -y)
			y = y + ceil(ns.TextHigh(fs)) + 2
			wide = max(wide, ns.TextWide(fs))
			fs:Show()
		else
			fs:Hide()
		end
	end
	local least = floor(min(wide, 330 * s))
	wide = max(floor(WIDE * s), least)
	-- (the buttons in rows, as many in each as there is room for)
	local x, used = 0, 0
	y = y + 5
	for i, one in ipairs(BUTTONS) do
		local b = c.buttons[i]
		if There(i) then
			b:SetText(Words(i))
			local w = ns.ButtonWide(b, 54, 20)
			if x > 0 and x + w > wide then x, y = 0, y + HIGH + GAP end
			b:SetSize(w, HIGH)
			b:ClearAllPoints()
			b:SetPoint('TOPLEFT', c, 'TOPLEFT', PAD + x, -y)
			b:Show()
			used = max(used, x + w)
			x = x + w + GAP
		else
			b:Hide()
		end
	end
	if lit and not There(lit) then ns.CardLight(1) end
	-- (no wider than what is in it: in a small window there is little room beside a list)
	c:SetSize(max(least, used) + 2 * PAD, y + HIGH + PAD)
end

-- One of your places was changed or taken off: its card with it (YourPlaces.lua).
function ns.CardFresh()
	if not (at and at.mine) then return end
	local mine = ns.MyPlaceAt(at.map, at.x, at.y)
	if not mine then return Close() end
	at.mine, at.name = mine, mine.name
	Lay()
end

-- The same in a menu (Lists.lua): what its buttons do.
function ns.CardLines(root)
	if not (at and card and card:IsShown()) then return end
	for i, one in ipairs(BUTTONS) do
		if There(i) then
			root:CreateButton(Words(i), function() if at then one.click(card.buttons[i]) end end)
		end
	end
end

-- Where it lies: right of its place, left of it, under it or over it, whichever covers least of the scroll and the panels (the
-- list its place was pressed in, above all); the first of those, and wholly in the picture. Away from a town's own houses.
local boxes, many = {}, 0
local function Box(l, r, b, t)
	many = many + 1
	local box = boxes[many] or {}
	boxes[many] = box
	box[1], box[2], box[3], box[4] = l, r, b + G.Lift(), t + G.Lift()
end
local SIDES = { { 1, 0 }, { -1, 0 }, { 0, -1 }, { 0, 1 }, { 9, -9 }, { 9, 9 }, { -9, -9 } }       -- (and into a corner, where none of the four is free)
local function Beside(x, y, w, h, vw, vh)
	many = 0
	if ns.EachOver then ns.EachOver(Box) end
	local best, bx, by
	for _, side in ipairs(SIDES) do
		local off = at.town and side[1] ~= 0 and TOWN or ASIDE
		local cx = max(-vw / 2 + w / 2 + 4, min(vw / 2 - w / 2 - 4, x + side[1] * (off + w / 2)))
		local cy = max(-vh / 2 + h / 2 + 4, min(vh / 2 - h / 2 - 4, y + side[2] * (off + h / 2)))
		-- (not over the place itself)
		local under = abs(x - cx) < w / 2 + NEAR and abs(y - cy) < h / 2 + NEAR and 1e6 or 0
		for i = 1, many do
			local box = boxes[i]
			under = under + max(0, min(cx + w / 2, box[2]) - max(cx - w / 2, box[1])) * max(0, min(cy + h / 2, box[4]) - max(cy - h / 2, box[3]))
		end
		if not best or under < best - 1 then best, bx, by = under, cx, cy end
	end
	return bx, by
end

-- Beside its place, on the side where there is room, and wholly in the picture; gone while its place is out
-- of view (and back with it).
local function Place()
	if not at then return end
	if at.flat ~= (ns.FlatNow and ns.FlatNow()) then return Close() end      -- (another map was opened, or this one left)
	local c = Card()
	local x, y, there
	if ns.FlatOn and ns.FlatOn() then
		x, y, there = ns.FlatProject(at.p)
	else
		local z
		x, y, z = G.Seen(at.p, G.look.r)
		there = z > G.SEEN
	end
	local vw, vh = G.Size()
	y = y and y + G.Lift()
	if not (x and there) or abs(x) > vw / 2 or abs(y) > vh / 2 or (ns.PhotoOn and ns.PhotoOn()) then return c:Hide() end
	local w, h = c:GetWidth() or 0, c:GetHeight() or 0
	local cx, cy = Beside(x, y, w, h, vw, vh)
	local _, view = G.Frames()
	c:ClearAllPoints()
	c:SetPoint('CENTER', view, 'CENTER', floor(cx + 0.5), floor(cy + 0.5))
	c:Show()
end
ns.GlobeOn('paint', Place)

-- Open it at a place: { name, what, p, map, x, y (either p or the other three), lines (a list), ring (one is
-- drawn round the place: there is no mark there), pin (it is the pin's own), inside (the dungeon behind it) }.
function ns.Card(place)
	local map, x, y = place.map, place.x, place.y
	if not map and place.p then map, x, y = Marks.Place(place.p) end
	local p = place.p or Marks.Where(map, x, y)
	if not (map and p) then return false end
	G.PrepareArt()
	local _, zone = G.ZoneAt(p)
	local mine = ns.MyPlaceAt and ns.MyPlaceAt(map, x, y)
	at = { name = place.name, what = place.what or mine and 'Your Place', p = p, map = map, x = x, y = y, lines = type(place.lines) == 'table' and place.lines or {},
		ring = place.ring and not mine, mine = mine, sign = mine and mine.sign or place.sign, pin = place.pin, inside = place.inside, ground = place.ground and zone or nil, flat = ns.FlatNow and ns.FlatNow(), zone = zone and G.ZoneName(zone) or nil }
	local town = at.what == 'Place' and not at.ground and ns.TownNamed and ns.TownNamed(at.name or '')
	at.town = town and town.town or false
	Marks.Changed('card')
	Lay()
	Place()
	ns.CardLight(ns.Using() ~= 'mouse' and 1 or nil)
	return true
end

Marks.Source('card', {
	order = 5,
	plain = true,
	Shown = function() return at ~= nil end,
	Fill = function(mark)
		if at.ring then mark({ p = at.p, icon = Marks.Icon('ring'), tint = { 1, 0.86, 0.4 }, size = 16, rank = 1, under = true }) end
	end,
})

---------------------------------------------------------------------------
-- What opens it, and what puts it away
---------------------------------------------------------------------------
local function Held()
	return (IsControlKeyDown and IsControlKeyDown()) or (IsShiftKeyDown and IsShiftKeyDown()) or (IsAltKeyDown and IsAltKeyDown()) or false
end

-- Whether a click on this mark opens the card (its tooltip says so): one that stands for a place, and has
-- nothing of its own to do, in a zone that fills the picture.
function ns.CardFits(m)
	return m.name and type(m.on) ~= 'string' and not m.click and not m.tip and not m.zone and m.p and ((ns.FlatOn and ns.FlatOn()) or G.Fitted(m.p)) and true or false
end

function ns.CardMark(m, byKey)
	if not byKey and Held() then return false end
	if not ns.CardFits(m) then return false end
	local lines = m.lines
	if type(lines) == 'function' then lines = ns.Try('the globe', lines, m) end
	return ns.Card({ name = m.name, what = m.what, p = m.p, map = m.map, x = m.x, y = m.y, lines = lines })
end

-- A click on the ground, where it would not move the globe. (With keys that press goes closer in.)
local function Ground(x, y)
	local p = G.Under(x, y)
	if not (p and Marks.Place(p) and G.Fitted(p)) then
		Close()
		return false
	end
	local _, zone, area = G.ZoneAt(p)
	return ns.Card({ name = area and ns.AreaName and ns.AreaName(area) or G.ZoneName(zone), what = 'Place', p = p, ring = true, ground = true })
end

-- (a click that nothing else took: Globe.lua)
ns.GlobeOn('rest', Ground)
-- (the globe going anywhere by itself; Step Out closes it too: Globe.lua)
ns.GlobeOn('leave', function() Close() end)
ns.GlobeOn('hide', function() Close() end)      -- (what it returns would stop the hooks after it)
ns.GlobeOn('frame', function()
	if at and card:IsShown() and GetTime() - toldAt > AGAIN then Lay() end
end)

-- For the checks outside the game.
function ns.CardState()
	if not at then return nil end
	local out = { name = at.name, what = card.what:GetText(), far = card.far:GetText(), lit = lit and BUTTONS[lit].id, shown = card:IsShown(), frame = card,
		buttons = {}, close = card.close }
	for i, one in ipairs(BUTTONS) do if card.buttons[i]:IsShown() then out.buttons[one.id] = card.buttons[i] end end
	return out
end
