-- Globe (Thread): the globe with your group.
--
--   pings          Alt-click a place on the globe or on any map in it (or Ping A Place in the Group menu; in a dungeon, a
--                  press on a room offers it): everyone in your party or raid who has the globe sees rings
--                  spread there for a while, on the same map, in your class's colour, and a line in chat says where. Yours show
--                  to you too (Show Pings From Your Group)
--   your route     Share My Route (Group menu): the stops of My Route show on their globes,
--                  numbered, in your class's colour; a click on one has Copy To My Route
--   a place        Send It To Your Group (Share, on its card): it lies on their globes, to be kept (YourPlaces.lua)
--   a view         Share This View (Group menu): a line in their chat names the place, and
--                  /globe shared turns their globe to it
--
-- Only players with the globe see any of it: it goes by addon messages to your party or raid, and nothing is
-- sent outside a group. A ping is sent at most once a second or so.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks) then return end
local G, Marks = ns.G, ns.Marks
local MyRoute = ns.Base and ns.Base.MyRoute

local floor, sin, cos, asin, atan2, min, max, abs, pi = math.floor, math.sin, math.cos, math.asin, math.atan2 or math.atan, math.min, math.max, math.abs, math.pi
local PREFIX = 'PWFGlobe'
local PING_FOR = 10                   -- seconds a ping shows
local PING_EVERY = 1.2                -- seconds at least between two pings sent
local PULSE = 1.4                     -- seconds between two rings of a ping
local MOST_STOPS = 40                 -- stops of a route sent at most

local function On(key) return ns.Get(key) and true or false end
local chat = rawget(_G, 'C_ChatInfo')
if type(chat) == 'table' and chat.RegisterAddonMessagePrefix then pcall(chat.RegisterAddonMessagePrefix, PREFIX) end

-- (on a battleground, and in a group the game put together, it goes by that group's own channel)
local function Channel()
	local theirs = rawget(_G, 'LE_PARTY_CATEGORY_INSTANCE')
	if theirs and IsInGroup and IsInGroup(theirs) then return 'INSTANCE_CHAT' end
	if IsInRaid and IsInRaid() then return 'RAID' end
	if IsInGroup and IsInGroup() then return 'PARTY' end
	return nil
end

-- The game takes only some messages at once and holds the others back: those wait here, in their order, and are sent as soon
-- as it takes them again.
local AGAIN, WAITS = 1, 200           -- seconds, and so many at most
local HELD = { [3] = true, [8] = true }                             -- (its answers for "too many")
local waiting, waked = {}, false
local function Out(text)
	local ok, answer = pcall(chat.SendAddonMessage, PREFIX, text, Channel())
	return not (ok and HELD[answer])          -- (one it will not have at all is not tried again)
end
local function Wake()
	local timer = rawget(_G, 'C_Timer')
	if waked or not (type(timer) == 'table' and timer.After) then return end
	waked = true
	timer.After(AGAIN, function()
		waked = false
		if not Channel() then waiting = {} end
		while waiting[1] and Out(waiting[1]) do table.remove(waiting, 1) end
		if waiting[1] then Wake() end
	end)
end
local function Send(text)
	if not (Channel() and type(chat) == 'table' and chat.SendAddonMessage) then return false end
	if waiting[1] or not Out(text) then
		if #waiting < WAITS then waiting[#waiting + 1] = text end
		Wake()
	end
	return true
end
ns.GroupSend = Send

local function Short(name)
	if type(name) ~= 'string' then return '?' end
	return (name:match('^([^%-]+)')) or name
end

local function Me()
	local ok, n = pcall(UnitName, 'player')
	return ok and n or nil
end

-- A member's class colour, by their name; grey for one not found.
local function Colour(name)
	local short = Short(name)
	if short == Me() then
		local _, class = UnitClass('player')
		local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
		if c then return { c.r, c.g, c.b } end
	end
	for _, one in ipairs(ns.GroupPeople()) do
		if one.name == short and one.colour then return one.colour end
	end
	return { 0.7, 0.7, 0.7 }
end

-- The name of the zone at a place on the globe.
local function Named(p)
	G.PrepareArt()
	local _, zone = G.ZoneAt(p)
	if zone then return G.ZoneName(zone) end
	return 'the open sea'
end

---------------------------------------------------------------------------
-- Pings
---------------------------------------------------------------------------
local pings = {}                      -- { map, x, y, p (on the globe, else nil), from, colour, at }
local last                            -- the last one of another's, to be shown from the Group menu
local KEEPS = 300                     -- so long (seconds)
local rings = {}
local sentAt = -10

local function Ping(map, x, y, from)
	local one = { map = map, x = x, y = y, p = Marks.Where(map, x, y), from = from, colour = Colour(from), at = GetTime() }
	pings[#pings + 1] = one
	Marks.Changed('pings')
	G.Changed()
	return one
end
local function Place(one) return one.p and Named(one.p) or ns.LandName(one.map) end
-- A place pinged for your group: a land and x, y there (Flat.lua).
local function PingPlace(map, x, y)
	if not map then return false end
	Send(('P:%d:%d:%d'):format(map, floor(x + 0.5), floor(y + 0.5)))
	Ping(map, x, y, Me())
	return true
end
ns.PingPlace = PingPlace

function ns.PingPress(button, x, y, byKey)
	if button ~= 'LeftButton' or byKey or not (IsAltKeyDown and IsAltKeyDown()) then return false end
	if GetTime() - sentAt < PING_EVERY then return true end
	if PingPlace(ns.PlaceUnder(x, y)) then sentAt = GetTime() end
	return true
end

-- (for a place's card: whether there is a group to see a ping, and a ping there)
function ns.PingSeen() return Channel() ~= nil end
function ns.PingAt(p) PingPlace(Marks.Place(p)) end

Marks.Source('pings', {
	order = 98,
	every = 2,
	plain = true,
	Shown = function() return On('globePings') end,
	Fill = function(mark)
		local now = GetTime()
		for i = #pings, 1, -1 do
			if now - pings[i].at > PING_FOR then table.remove(pings, i) end
		end
		for _, one in ipairs(pings) do
			mark({ map = one.map, x = one.x, y = one.y, icon = Marks.Icon('dot'), tint = one.colour, size = 10, rank = 98, keep = true, keepWords = true,
				name = ('%s pinged here'):format(Short(one.from)), way = Short(one.from) .. '\'s ping', words = Short(one.from) .. ' pinged', what = 'Ping', lines = { Place(one) } })
		end
	end,
})

-- (the rings spread each frame, laid where the ping is seen: nothing else is drawn again for them)
ns.GlobeOn('frame', function()
	local used = 0
	if On('globePings') and #pings > 0 and (ns.FlatOn and ns.FlatOn() or G.Basis()) then
		local _, _, canvas = G.Frames()
		local now = GetTime()
		for _, one in ipairs(pings) do
			local age = now - one.at
			if age < PING_FOR then
				local x, y = ns.PlaceSeen(one.map, one.x, one.y)
				if x then
					local k = ns.Still() and 0.4 or (age % PULSE) / PULSE       -- (Reduce Motion: one ring that stays)
					used = used + 1
					local t = rings[used]
					if not t then
						t = canvas:CreateTexture(nil, 'OVERLAY', nil, -4)
						t:SetTexture(Marks.Icon('ring'))
						rings[used] = t
					end
					local size = 14 + 50 * k
					t:SetSize(size, size)
					t:ClearAllPoints()
					t:SetPoint('CENTER', canvas, 'CENTER', x, y)
					t:SetVertexColor(one.colour[1], one.colour[2], one.colour[3], 0.9 * (1 - k) * min(1, (PING_FOR - age) / 2))
					t:Show()
				end
			end
		end
	end
	for i = used + 1, #rings do rings[i]:Hide() end
end)

---------------------------------------------------------------------------
-- Routes shared
---------------------------------------------------------------------------
local shared = {}                     -- by who: { stops = { { map, x, y, name } }, count, colour }

local function CopyRoute(from)
	local route = shared[from]
	if not (route and MyRoute and MyRoute.Add) then return end
	local stops = {}
	for i, s in ipairs(route.stops) do stops[i] = { kind = 'spot', map = s.map, x = s.x, y = s.y, label = s.name } end
	local function Words(n) return ('%d of %s\'s stops added to My Route.'):format(n, Short(from)) end
	if ns.RouteAdd(stops, Words) == 0 then ns.Say(Words(0)) end
end

Marks.Source('shared', {
	order = 72,
	Shown = function() return next(shared) ~= nil end,
	Fill = function(mark, line)
		for from, route in pairs(shared) do
			local at = {}
			for i, s in ipairs(route.stops) do
				local p = Marks.Where(s.map, s.x, s.y)
				if p then
					at[#at + 1] = p
					mark({ p = p, icon = Marks.Icon('badge'), tint = route.colour, size = 18, text = tostring(i), rank = 65,
						name = s.name, what = ('%s\'s Route: Stop %d of %d'):format(Short(from), i, #route.stops), does = { 'see what can be done with it' },
						click = function()
							local _, picture = G.Frames()
							G.Menu(picture, function(root)
								root:CreateTitle(('%s\'s Route'):format(Short(from)))
								root:CreateButton('Copy To My Route', function() CopyRoute(from) end)
								root:CreateButton(('Remove %s\'s Route'):format(Short(from)), function()
									shared[from] = nil
									Marks.Changed('shared')
								end)
							end)
						end })
				end
			end
			if #at >= 2 then line({ at = at, colour = { route.colour[1], route.colour[2], route.colour[3], 0.6 }, width = 2, dashed = true }) end
		end
	end,
})

local function ShareRoute()
	if not Channel() then
		ns.Say('Your route can be shared with a party or raid only.')
		return
	end
	local entries = MyRoute and MyRoute.Entries and MyRoute:Entries() or {}
	local list = {}
	for _, e in ipairs(entries) do
		if type(e.map) == 'number' and type(e.x) == 'number' and type(e.y) == 'number' and #list < MOST_STOPS then
			list[#list + 1] = e
		end
	end
	if #list == 0 then
		ns.Say('My Route has no stops to share.')
		return
	end
	Send(('R:0:%d'):format(#list))
	for i, e in ipairs(list) do
		local name = tostring(e.name or e.label or 'Stop'):gsub(':', ' '):sub(1, 80)
		Send(('R:%d:%d:%d:%d:%s'):format(i, e.map, floor(e.x + 0.5), floor(e.y + 0.5), name))
	end
	ns.Say(('Your route (%d stops) is shared with your group.'):format(#list))
end

---------------------------------------------------------------------------
-- A view shared
---------------------------------------------------------------------------
local view                            -- the last view shared with you: { from, lat, lon, zoom }

local function ShareView()
	if not Channel() then
		ns.Say('A view can be shared with a party or raid only.')
		return
	end
	local look = G.look
	Send(('V:%.4f:%.4f:%.3f'):format(look.lat, look.lon, look.r / G.Least()))
	ns.Say('This view is shared with your group.')
end

function ns.SeeSharedView()
	if not view then
		ns.Say('No view has been shared with you.')
		return
	end
	ns.Toggle(true)
	if ns.FlatLeave then ns.FlatLeave() end
	ns.UndoLook()
	G.GlideTo({ cos(view.lat) * cos(view.lon), cos(view.lat) * sin(view.lon), sin(view.lat) }, max(G.Least(), view.zoom * G.Least()))
end

---------------------------------------------------------------------------
-- What comes from the group
---------------------------------------------------------------------------
Marks.On('CHAT_MSG_ADDON', function(prefix, text, _, sender)
	if prefix ~= PREFIX or type(text) ~= 'string' then return end
	if Short(sender) == Me() then return end            -- (your own, come back)
	G.PrepareArt()
	local kind = text:sub(1, 2)
	if kind == 'P:' and On('globePings') then
		local map, x, y = text:match('^P:(%-?%d+):(%-?%d+):(%-?%d+)$')
		map, x, y = tonumber(map), tonumber(x), tonumber(y)
		if map and (Marks.Where(map, x, y) or ns.LandName(map)) then
			last = Ping(map, x, y, sender)
			-- (on a map that is not up: how it is seen)
			local seen = last.p or ns.FlatFrom(map, x, y)
			ns.Say(('%s pinged a place %s %s.%s'):format(Short(sender), last.p and 'on the globe:' or 'in', Place(last), seen and '' or ' Group, then Show The Last Ping, opens it.'))
		end
	elseif kind == 'M:' and ns.GroupMarkCame then
		ns.GroupMarkCame(sender, Short(sender), Colour(sender), text:sub(3))
	elseif kind == 'K:' and ns.PlaceCame then
		ns.PlaceCame(sender, Short(sender), Colour(sender), text:sub(3))
	elseif kind == 'R:' then
		local i, rest = text:match('^R:(%d+):(.*)$')
		i = tonumber(i)
		if i == 0 then
			shared[sender] = { stops = {}, count = tonumber(rest) or 0, colour = Colour(sender) }
		elseif i and shared[sender] then
			local map, x, y, name = rest:match('^(%-?%d+):(%-?%d+):(%-?%d+):(.*)$')
			if map then
				shared[sender].stops[i] = { map = tonumber(map), x = tonumber(x), y = tonumber(y), name = name }
				if i == shared[sender].count then
					ns.Say(('%s shared their route (%d stops): it is on your globe.'):format(Short(sender), i))
				end
			end
		end
		Marks.Changed('shared')
	elseif kind == 'V:' then
		local lat, lon, zoom = text:match('^V:(%-?[%d.]+):(%-?[%d.]+):([%d.]+)$')
		if lat then
			view = { from = sender, lat = tonumber(lat), lon = tonumber(lon), zoom = tonumber(zoom) }
			local p = { cos(view.lat) * cos(view.lon), cos(view.lat) * sin(view.lon), sin(view.lat) }
			ns.Say(('%s shared a view of %s: type /globe shared to see it.'):format(Short(sender), Named(p)))
		end
	end
end)

-- (a group left: the routes shared in it go)
Marks.On('GROUP_ROSTER_UPDATE', function()
	if not Channel() and next(shared) then
		shared = {}
		Marks.Changed('shared')
	end
end)

-- What the group can be shown, for the group's menu (Group.lua).
function ns.GroupMenu(root)
	if last and GetTime() - last.at < KEEPS then
		root:CreateButton(ns.With('Show The Last Ping', Short(last.from) .. ', ' .. Place(last)), function()
			ns.ShowPlace(last.map, last.x, last.y, Short(last.from) .. '\'s Ping', 'Ping')
			Ping(last.map, last.x, last.y, last.from)       -- (its rings once more, for you alone)
		end)
	end
	root:CreateButton('Ping A Place', function()
		if G.ByKeys() then                 -- (the middle of the picture is the pointer)
			if not PingPlace(ns.PlaceUnder(0, -G.Lift())) then ns.Say('There is nothing to ping at the cross.') end
			return
		end
		ns.GlobeNextPress(function(button, x, y)
			if button == 'LeftButton' then PingPlace(ns.PlaceUnder(x, y)) end
			return true
		end, 'Ping this place')
		ns.Say('Click a place on the map to ping it for your group. Alt-click does it at any time.')
	end)
	root:CreateButton('Ping Where I Am', function()
		if not PingPlace(ns.UnitGround('player')) then ns.Say('The game does not say where you are in here. Ping A Place does it.') end
	end)
	if ns.ShareMarksMenu then ns.ShareMarksMenu(root) end
	root:CreateButton('Share My Route', ShareRoute)
	root:CreateButton('Share This View', ShareView)
end
ns.GlobeOn('tools', function(root)
	if view then root:CreateButton('See The View Shared With You', ns.SeeSharedView) end
end)

-- The last ping, while it shows: pointed to when it is out of the picture.
ns.PointTo(2, function(add)
	local one = On('globePings') and pings[#pings]
	if one and GetTime() - one.at <= PING_FOR then
		add('ping', one.p or { land = one.map, x = one.x, y = one.y }, Short(one.from) .. ' pinged', (ns.Away(one.map, one.x, one.y)), one.colour)
	end
end)

-- For the checks outside the game.
function ns.TogetherState()
	local routes = {}
	for from, r in pairs(shared) do routes[Short(from)] = #r.stops end
	return { pings = #pings, routes = routes, view = view }
end
