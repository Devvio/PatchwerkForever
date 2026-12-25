-- Globe (Thread): the Show menu. First the looks: what is on the globe for one purpose, set with one click.
-- Under them every single thing, in short groups by what it is; the same settings as on the options page.
-- Opened by the Show button, the pins on the board, or its key (Show Menu, under Key Bindings).
--
-- A look sets the marks and the washes (LOOKED), never the light, the table or the lettering. What was on
-- before the first look is kept (`own`, in the saved variables) and is one click away as My Own Choice. No
-- look is "on" as a state of its own: the menu ticks the look the settings match, so a box changed by hand
-- simply makes it your own choice again.
local ADDON, ns = ...
if not (ns.linked and ns.G) then return end
local G = ns.G

-- The groups: { setting, words } each.
local GROUPS = {
	{ 'Quests And Route', {
		{ 'globeRoute', 'Your Route' },
		{ 'globeQuests', 'Quests' },
		{ 'globeQuestAreas', 'Quest Areas' },
		{ 'globeQuestLights', 'Quest Lights At Night' },
		{ 'globeLegend', 'Night Lights Legend' },
	} },
	{ 'Places And Finds', {
		{ 'globePlaces', 'Places' },
		{ 'globeDiscover', 'Places To Discover' },
		{ 'globeNodes', 'Herb And Ore Nodes' },
		{ 'globeRares', 'Rares And Treasures' },
		{ 'globeWeather', 'The Weather' },
		{ 'globePins', "Other Addons' Pins" },
	} },
	{ 'Travel', {
		{ 'globeFlights', 'Flight Points' },
		{ 'globeNetwork', 'The Flight Network' },
		{ 'globeCrossings', 'Boats And Zeppelins' },
		{ 'globeShips', 'Ships Under Way' },
		{ 'globeDock', 'Dock Board' },
		{ 'globeHearth', 'Your Hearthstone' },
	} },
	{ 'People', {
		{ 'globePeople', 'Your Group' },
		{ 'globePings', 'Pings From Your Group' },
		{ 'globeGuild', 'Guild Members' },
		{ 'globeFriends', 'Friends' },
	} },
	{ 'Your Story', {
		{ 'globeSteps', 'Where You Have Walked' },
		{ 'globeStory', 'Deaths And Levels' },
	} },
	{ 'The Map', {
		{ 'globeExplore', 'Fog Of War' },
		{ 'globeLevels', 'Zones Colored By Level' },
		{ 'globeNames', 'Names' },
		{ 'globeCurved', 'Curved Names' },
		{ 'globeCoords', 'Coordinates' },
		{ 'globeCartouche', 'Cartouche' },
		{ 'globeScale', 'Scale Bar' },
	} },
	{ 'Ink And Paper', {
		{ 'globeAge', 'Aged Paper' },
		{ 'globeChart', 'Chart Lines' },
		{ 'globeTide', 'Tide Lines' },
		{ 'globeRaise', 'Raised Land' },
		{ 'globeFloat', 'Floating Clouds And Marks' },
	} },
	{ 'Light', {
		{ 'globeLight', 'Shade The Globe' },
		{ 'globeFxLight', 'Candlelight' },
		{ 'globeNight', 'Night Side' },
		{ 'globeSeasons', 'Seasons And Holidays' },
	} },
	{ 'The Table', {
		{ 'globeTable', 'Table' },
		{ 'globeThings', 'Things On The Table' },
		{ 'globeBrass', 'Brass Buttons' },
		{ 'globeDial', 'Hour Circle' },
	} },
	{ 'Movement And Sound', {
		{ 'globeStill', 'Reduce Motion' },
		{ 'globeFxMove', 'Moving Sea And Sky' },
		{ 'globeTableMove', 'Moving Things' },
		{ 'globeFxPing', 'Pulse Where You Are' },
		{ 'globeFxOpen', 'Animate Opening And Closing' },
		{ 'globeTurntable', 'Turn When Left Alone' },
		{ 'globeFxSound', 'Map Sounds' },
	} },
}

-- What a look sets, and the looks: { name, what it is for, what is on (the rest of LOOKED is off) }.
local LOOKED = { 'globeRoute', 'globeQuests', 'globeQuestAreas', 'globePlaces', 'globeDiscover', 'globeNodes', 'globeRares', 'globePins',
	'globeFlights', 'globeNetwork', 'globeCrossings', 'globeShips', 'globeHearth', 'globePeople', 'globePings', 'globeGuild', 'globeFriends',
	'globeSteps', 'globeStory', 'globeWeather', 'globeExplore', 'globeLevels' }
local LOOKS = {
	{ 'Questing', 'Your quests and their areas, your route, towns and flight points, and your group.',
		{ 'globeRoute', 'globeQuests', 'globeQuestAreas', 'globePlaces', 'globeRares', 'globePins', 'globeFlights', 'globeHearth', 'globePeople', 'globePings', 'globeExplore' } },
	{ 'Exploring', 'What you have not discovered yet, under fog, where you have walked, rares and places. No quests.',
		{ 'globePlaces', 'globeDiscover', 'globeRares', 'globeFlights', 'globeSteps', 'globePeople', 'globePings', 'globeWeather', 'globeExplore' } },
	{ 'Traveling', 'Flights, boats and zeppelins and the ways between them, your hearthstone and your route. No quests.',
		{ 'globeRoute', 'globePlaces', 'globeFlights', 'globeNetwork', 'globeCrossings', 'globeShips', 'globeHearth', 'globePeople', 'globePings', 'globeWeather' } },
	{ 'Clean Map', 'Only the map, its names and you.', {} },
}

local function Set(values)
	for _, key in ipairs(LOOKED) do
		local want = values[key] and true or false
		if (ns.Get(key) and true or false) ~= want then ns.Set(key, want) end
	end
end

local function Values(on)
	local values = {}
	for _, key in ipairs(on) do values[key] = true end
	return values
end

local function Now()
	local values = {}
	for _, key in ipairs(LOOKED) do values[key] = ns.Get(key) and true or false end
	return values
end

-- The name of the look the settings match, or nil: your own choice.
local function Look()
	for _, look in ipairs(LOOKS) do
		local values, same = Values(look[3]), true
		for _, key in ipairs(LOOKED) do
			if (ns.Get(key) and true or false) ~= (values[key] or false) then same = false break end
		end
		if same then return look[1] end
	end
end

local function Choose(look)
	if not Look() then ns.Kept().own = Now() end       -- (as it was last chosen by hand)
	Set(Values(look[3]))
end

local function Own()
	local own = ns.Kept().own
	if Look() and type(own) == 'table' then Set(own) end
end

local function Told(entry, words)
	if type(entry) == 'table' and entry.SetTooltip then
		entry:SetTooltip(function(tip)
			if type(tip) == 'table' and tip.AddLine then tip:AddLine(words, 1, 1, 1, true) end
		end)
	end
end

local function Box(menu, key, words)
	local function Is() return ns.Get(key) and true or false end
	local function Flip() ns.Set(key, not ns.Get(key)) end
	if menu.CreateCheckbox then
		menu:CreateCheckbox(words, Is, Flip)
	else
		menu:CreateButton((Is() and 'Hide ' or 'Show ') .. words, Flip)
	end
end

local function Radio(menu, words, is, choose, tip)
	Told(menu.CreateRadio and menu:CreateRadio(words, is, choose) or menu:CreateButton(words, choose), tip)
end

local button
local function ShowMenu(owner)
	local _, view = G.Frames()
	G.Menu(owner or button or view, function(root)
		local function Line() if root.CreateDivider then root:CreateDivider() end end
		root:CreateTitle('Show')
		for _, look in ipairs(LOOKS) do
			Radio(root, look[1], function() return Look() == look[1] end, function() Choose(look) end, look[2])
		end
		if not Look() or type(ns.Kept().own) == 'table' then
			Radio(root, 'My Own Choice', function() return not Look() end, Own, 'What you turned on and off yourself, in the groups below. It is kept while you try a look.')
		end
		Line()
		Box(root, 'globeQuestLog', 'Quest Log')
		for _, group in ipairs(GROUPS) do
			local sub = root:CreateButton(group[1])
			for _, one in ipairs(group[2]) do Box(sub, one[1], one[2]) end
		end
		Line()
		root:CreateButton('All Settings', ns.GlobeOptions)
	end)
end

-- The Show menu at a frame (the pins on the board open it: Things.lua).
function ns.GlobeShowMenu(owner) ShowMenu(owner) end

ns.GlobeOn('show', function()
	button = button or ns.GlobeButton(G.Frames(), 'show', 'Show', ShowMenu, 'What is shown on the globe: a look for questing, exploring or traveling, or each thing by itself.', 'SHOW')
end)

ns.GlobeOn('key', function(what)
	if what ~= 'show' then return false end
	ShowMenu()
	return true
end)
