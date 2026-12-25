-- Globe (Thread): ways from here: every way there is to get about from where you stand, in one list.
--
--     Ways From Here
--     Hearthstone: Orgrimmar                     ready        (or: 23 min)
--     Fly from Crossroads                        60 yards     (the nearest flight point you know)
--         Orgrimmar                              about 2 min  (where it flies, the quickest first)
--         4 more places
--     Ratchet, boat to Booty Bay                 1,900 yards  (the docks, towers and trams of your continent)
--     Camp Taurajo, not yours yet                2,100 yards  (the nearest flight points still to find)
--
-- It is laid in What Is Here's panel (Here.lua): from Go To, and from the last line of What Is Here. A click on a line shows
-- the place on the globe. The flights and the docks come from Routes (Thread), through the
-- base; without it there are the hearthstone and the flight points the game itself shows.
local ADDON, ns = ...
if not (ns.linked and ns.G and ns.Marks and ns.HereShow) then return end
local G, Marks = ns.G, ns.Marks
local ceil = math.ceil

local PLACES, DOCKS, UNKNOWN = 6, 4, 3        -- lines of each at most
local GREY = '|cffb0a896%s|r'
local all                             -- every place the flight point flies to is listed

local function Short(name) return name:match('^([^,]+)') or name end

local function Lines()
	local out = {}
	local function Add(line)
		if line.p and not line.click then
			line.name = line.name or line.text
			line.click, line.does = function() ns.GoToPlace(line, true) end, 'show it on the globe'
		end
		out[#out + 1] = line
	end
	local mine, _, mx, my = G.MyPlace()
	local function Off(one) return math.sqrt((one.x - mx) ^ 2 + (one.y - my) ^ 2) end

	local inn = ns.HearthName and ns.HearthName()
	if inn then
		local _, innAt = ns.HearthPlace()
		local left = ns.HearthLeft()
		Add({ icon = 'hearth', file = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\Fx\\hearth', text = 'Hearthstone: ' .. inn, name = inn, kind = 'Place', p = innAt,
			far = left and (left <= 0 and 'ready' or ('%d min'):format(ceil(left / 60))) or '' })
	end

	-- (the flight points and the docks of the continent you are on, the nearest first)
	local known, unknown, docks = {}, {}, {}
	for id, one in pairs(mine and ns.FlightPoints() or {}) do
		if G.continents[one.map] == mine then
			local list = one.known and known or unknown
			list[#list + 1] = { id = id, one = one, off = Off(one) }
		end
	end
	for _, one in ipairs(mine and ns.Docks() or {}) do
		if G.continents[one.map] == mine then docks[#docks + 1] = { one = one, off = Off(one) } end
	end
	for _, list in ipairs({ known, unknown, docks }) do table.sort(list, function(a, b) return a.off < b.off end) end

	local from = known[1]
	if from then
		local to = {}
		for id, secs in pairs(ns.FlightsFrom(from.id)) do to[#to + 1] = { one = ns.FlightPoints()[id], secs = secs } end
		table.sort(to, function(a, b) return a.secs < b.secs end)
		Add({ icon = 'flight', text = (#to > 0 and 'Fly from ' or 'Flight point: ') .. Short(from.one.name), name = from.one.name, kind = 'Flight Point', p = from.one.p })
		local most = (all or #to == PLACES + 1) and #to or PLACES
		for i = 1, math.min(most, #to) do
			Add({ inset = true, text = Short(to[i].one.name), name = to[i].one.name, kind = 'Flight Point', p = to[i].one.p, far = ns.Took(to[i].secs) })
		end
		if #to > PLACES + 1 then
			Add({ inset = true, text = GREY:format(all and 'Fewer places' or ('%d more places'):format(#to - PLACES)), does = all and 'list only the nearest' or 'list them all',
				click = function()
					all = not all
					ns.HereAgain()
				end })
		end
	end
	for i = 1, math.min(DOCKS, #docks) do
		local one = docks[i].one
		local words = one.look.words:format(table.concat(one.to, ', '))
		local tip = {}
		for _, way in ipairs(one.ways) do
			local after, learned = nil, nil
			if ns.Sails then after, learned = ns.Sails(way.c, way.index) end
			if after and learned then tip[#tip + 1] = ('The next to %s leaves in %s'):format(way.to, ns.Took(after)) end
		end
		if #tip == 0 and type(one.wait) == 'number' and one.wait > 0 then tip[1] = ('Wait: about %d min'):format(ceil(one.wait / 60)) end
		Add({ icon = one.look.icon, text = one.name .. GREY:format(', ' .. words:sub(1, 1):lower() .. words:sub(2)), name = one.name, kind = one.look.what,
			p = Marks.Where(one.map, one.x, one.y), tip = tip })
	end
	for i = 1, math.min(UNKNOWN, #unknown) do
		local one = unknown[i].one
		Add({ icon = 'flightoff', text = Short(one.name) .. GREY:format(', not yours yet'), name = one.name, kind = 'Flight Point', p = one.p,
			tip = { 'Speak to the flight master there.' } })
	end
	if #out == 0 then Add({ text = GREY:format('No way is known from here but your feet.') }) end
	return out
end

local LIST = { title = 'Ways From Here', Lines = Lines }

-- Shown, or put away again.
function ns.WaysFromHere()
	all = nil
	ns.HereShow(ns.HereShowing() ~= LIST and LIST or nil)
end
-- (what a flight point or the hearthstone says has changed: told again soon)
for _, event in ipairs({ 'TAXI_NODE_STATUS_CHANGED', 'HEARTHSTONE_BOUND', 'BAG_UPDATE_COOLDOWN' }) do Marks.On(event, ns.HereStale) end
