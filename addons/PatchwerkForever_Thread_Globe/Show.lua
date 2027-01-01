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

-- The groups: those of the options pages (Core.lua), with the boxes that are under each there.
local GROUPS = {}
do
	for _, name in ipairs({ 'Quests And Route', 'Places And Finds', 'Travel', 'People', 'Your Story', 'The Map', 'Ink And Paper', 'Light',
		'The Table', 'Movement And Sound' }) do
		GROUPS[#GROUPS + 1] = { name, {} }
		GROUPS[name] = GROUPS[#GROUPS][2]
	end
	local under
	for _, def in ipairs(ns.settings) do
		if def.header then under = def.name end
		local group = def.key and type(def.default) == 'boolean' and def.menu ~= false and GROUPS[def.menu or under]
		if group then group[#group + 1] = def.key end
	end
end

-- What a look sets, and the looks: { name, what it is for, what is on (the rest of LOOKED is off) }.
local LOOKED = { 'globeRoute', 'globeQuests', 'globeQuestAreas', 'globePlaces', 'globeOwn', 'globeDiscover', 'globeNodes', 'globeRares', 'globePins',
	'globeFlights', 'globeNetwork', 'globeCrossings', 'globeShips', 'globeHearth', 'globePeople', 'globePings', 'globeGuild', 'globeFriends',
	'globeSteps', 'globeStory', 'globeWeather', 'globeExplore', 'globeLevels', 'globeQuestLights' }
local LOOKS = {
	{ 'Questing', 'Your quests and their areas, your route, towns and flight points, and your group.',
		{ 'globeRoute', 'globeQuests', 'globeQuestAreas', 'globeQuestLights', 'globePlaces', 'globeOwn', 'globeRares', 'globePins', 'globeFlights', 'globeHearth', 'globePeople', 'globePings', 'globeExplore' } },
	{ 'Exploring', 'What you have not discovered yet, under fog, where you have walked, rares and places. No quests.',
		{ 'globePlaces', 'globeOwn', 'globeDiscover', 'globeRares', 'globeFlights', 'globeSteps', 'globePeople', 'globePings', 'globeWeather', 'globeExplore' } },
	{ 'Traveling', 'Flights, boats and zeppelins and the ways between them, your hearthstone and your route. No quests.',
		{ 'globeRoute', 'globePlaces', 'globeOwn', 'globeFlights', 'globeNetwork', 'globeCrossings', 'globeShips', 'globeHearth', 'globePeople', 'globePings', 'globeWeather' } },
	{ 'Clean Map', 'Only the map, its names and you.', {} },
}

for _, look in ipairs(LOOKS) do
	for _, key in ipairs(look[3]) do look[3][key] = true end
end

local function On(key) return ns.Get(key) and true or false end

local function Set(values)
	for _, key in ipairs(LOOKED) do
		local want = values[key] or false
		if On(key) ~= want then ns.Set(key, want) end
	end
end

local function Now()
	local values = {}
	for _, key in ipairs(LOOKED) do values[key] = On(key) end
	return values
end

local function Is(values)
	for _, key in ipairs(LOOKED) do
		if On(key) ~= (values[key] or false) then return false end
	end
	return true
end

-- The name of the look the settings match, or nil: your own choice.
local function Look()
	for _, look in ipairs(LOOKS) do
		if Is(look[3]) then return look[1] end
	end
end

local function Choose(look)
	if not Look() then ns.Kept().own = Now() end       -- (as it was last chosen by hand)
	Set(look[3])
end

local function Own()
	local own = ns.Kept().own
	if not (Look() and type(own) == 'table') then return end
	for _, key in ipairs(LOOKED) do if own[key] == nil then own[key] = On(key) end end      -- (one that is newer than your choice)
	Set(own)
end

local function Told(entry, name, words)
	if type(entry) == 'table' and entry.SetTooltip then
		entry:SetTooltip(function(tip) if type(tip) == 'table' then ns.TipSay(tip, { name = name, lines = words }) end end)
	end
end

local function Box(menu, key)
	local words = ns.NameOf(key)
	local function Checked() return On(key) end
	local function Flip() ns.Set(key, not ns.Get(key)) end
	if menu.CreateCheckbox then
		menu:CreateCheckbox(words, Checked, Flip)
	else
		menu:CreateButton((On(key) and 'Hide ' or 'Show ') .. words, Flip)
	end
end

local function Radio(menu, words, is, choose, tip)
	Told(menu.CreateRadio and menu:CreateRadio(words, is, choose) or menu:CreateButton(words, choose), words, tip)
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
		if root.CreateCheckbox then
			Told(root:CreateCheckbox('Easy To Read', ns.EasyOn, ns.EasyFlip), 'Easy To Read', ns.EASY)
		else
			root:CreateButton(ns.EasyWords(), ns.EasyFlip)
		end
		Box(root, 'globeQuestLog')
		for _, group in ipairs(GROUPS) do
			local sub = root:CreateButton(group[1])
			for _, one in ipairs(group[2]) do Box(sub, one) end
		end
		Line()
		root:CreateButton('All Settings', ns.SettingsOpen).more = ns.Using() ~= 'mouse' or nil
	end)
end

-- The Show menu at a frame (the pins on the board open it: Things.lua).
function ns.GlobeShowMenu(owner) ShowMenu(owner) end

ns.GlobeOn('show', function()
	button = button or ns.GlobeButton('show', 'Show', ShowMenu, 'What is shown on the globe: a look for questing, exploring or traveling, or each thing by itself.', 'SHOW')
end)

ns.GlobeOn('key', function(what)
	if what ~= 'show' then return false end
	ShowMenu()
	return true
end)
