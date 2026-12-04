-- Globe (Thread): its settings and the slash command.
local ADDON, ns = ...
if not ns.linked then return end

ns.TITLE = 'Patchwerk Forever: Globe (Thread)'

-- One entry a setting, in the order they are shown (the base makes the page from this list).
ns.settings = {
	{ header = true, name = 'The Map' },
	{ key = 'globeStyle', default = 'parchment', name = 'Map Style',
		choices = { { 'parchment', 'Parchment' }, { 'minimap', 'Minimap Pictures' } },
		desc = 'Parchment: the painted world map of each continent, as the world map shows it. Minimap Pictures: the land as the minimap shows it, from above.' },
	{ key = 'globeNames', default = true, name = 'Show Names',
		desc = 'Show the names of the continents when the whole globe is in view, and of the zones as you zoom in.' },
	{ key = 'globeNameEdge', default = 'outline', name = 'Name Outline',
		choices = { { 'outline', 'Outline' }, { 'shadow', 'Shadow' } },
		desc = 'How the names on the globe are set off from the map under them. Outline: a thin dark outline. Shadow: a drop shadow only, which is lighter but harder to read on pale ground.' },
	{ key = 'globeCoords', default = true, name = 'Show Coordinates',
		desc = 'Show your coordinates, and those of the place under the pointer, at the lower edge of the picture.' },
	{ key = 'globeExplore', default = true, name = 'Fog Of War',
		desc = 'Lay fog over the land you have not discovered, where the world map leaves it blank, and keep it as the painted map when you zoom in to the ground. It clears as you explore. Parchment style only.' },
	{ key = 'globeFog', default = 30, min = 10, max = 100, step = 5, percent = true, name = 'Fog Opacity', parent = 'globeExplore',
		desc = 'How much the fog hides of the map under it.' },
	{ key = 'globeLevels', default = false, name = 'Color Zones By Level',
		desc = 'Lay a thin wash of color over each zone that shows how its levels compare to yours: gray far below you, then green, yellow, orange, and red far above. A key to the colors is shown in the corner. It fades out as you zoom in to the ground. Cities, and zones the game gives no levels for, are left as they are.' },
	{ key = 'globeAge', default = true, name = 'Aged Paper',
		desc = 'The paper of an old globe: stains, foxing and rubbed patches, and closer to, hairline cracks and the seams between the strips of paper. It fades away as you zoom in to the ground. Parchment style only.' },
	{ key = 'globeChart', default = true, name = 'Chart Lines',
		desc = 'Draw the lines of a sea chart on the globe: parallels and meridians every 15 degrees, the equator dashed, and a fan of rhumb lines from the compass rose across the open sea. They fade as you zoom in to a zone. Parchment style only.' },
	{ key = 'globeTide', default = true, name = 'Tide Lines',
		desc = 'A second set of ripple lines off every coast, breathing slowly in and out, while the whole globe or a continent is in view. Parchment style only.' },
	{ key = 'globeCurved', default = true, name = 'Curved Names',
		desc = "Write the names of the continents and the seas along the curve of the globe, letter by letter, as on a painted globe. Off: straight, as the zones' names are." },
	{ key = 'globeCartouche', default = true, name = 'Cartouche',
		desc = 'Once a zone or a continent fills the picture, an ink frame in its upper left corner holds its name, its levels, how much of it you have discovered, and an arrow to the north.' },
	{ key = 'globeScale', default = true, name = 'Scale Bar',
		desc = 'A checkered bar at the lower left of the picture, as long as a round number of yards, with how long that takes on foot. Not while the whole globe is in view.' },
	{ key = 'globeTextSize', default = 100, min = 70, max = 160, step = 5, percent = true, name = 'Text Size',
		desc = 'How large the names, numbers and words on the globe are written.' },
	{ key = 'globeMarkSize', default = 100, min = 70, max = 160, step = 5, percent = true, name = 'Mark Size',
		desc = 'How large the marks on the globe are drawn.' },
	{ key = 'globePlaque', default = false, name = 'Name Backing',
		desc = 'Set each name on a soft dark plate, so it can be read over busy ground.' },
	{ key = 'globeLevelColors', default = 'game', name = 'Level Colors',
		choices = { { 'game', "The Game's" }, { 'clear', 'For Color Blindness' } },
		desc = "The colors that say how a zone's levels stand to yours, in the wash, its key and by a zone's name. For Color Blindness: magenta, orange, yellow, teal and blue, which are told apart without red and green." },
	{ key = 'globeFlat', default = true, name = 'City Maps',
		desc = 'When the globe is opened, or Where I Am is pressed, while you are in a city or a battleground, show that place\'s own map in the window. A right-click, Step Out or zooming out goes back to the globe. Off: such a map is opened from Go To, or by a click on a city that already fills the picture.' },

	{ header = true, name = 'Marks' },
	{ key = 'globeRoute', default = true, name = 'Show Your Route',
		desc = 'Show the trail Routes (Thread) leads you along, and the numbered stops of My Route. Click a stop for what can be done with it.' },
	{ key = 'globeQuests', default = true, name = 'Show Quests',
		desc = 'Show where your quests are done and handed in, quests on offer, and the steps of the guide you run. Click a quest to route to it.' },
	{ key = 'globeQuestLog', default = false, name = 'Show Quest Log',
		desc = "Show a list of your quests at the right of the globe's window, as the world map's quest log does, with the stops of Dungeon Journal (Stitch)'s list under them. Click a quest to turn the globe to it; right-click it to route to it, open its details, or track or share it. The globe's picture is narrower while the list shows." },
	{ key = 'globePlaces', default = true, name = 'Show Places',
		desc = 'Show towns, landmarks, and dungeon and raid entrances as you zoom in; the place a city guard points you to; while you are dead, your corpse and the spirit healer; and on a battleground\'s map its places and flags.' },
	{ key = 'globePeople', default = true, name = 'Show Your Group',
		desc = 'Show the members of your party or raid, each in the colour of their class.' },
	{ key = 'globeGuild', default = false, name = 'Show Guild Members',
		desc = 'Show how many online members of your guild are in each zone, as a number by the zone\'s name. Point at it for their names and levels; click it to fit that zone in the picture. The guild roster is requested every 15 seconds while the globe is open. A member in a dungeon, or anywhere the globe has no zone for, is not shown.' },
	{ key = 'globeFriends', default = false, name = 'Show Friends',
		desc = 'Show how many of your online friends are in each zone, as a number by the zone\'s name, with Battle.net friends who are playing this game. Point at it for their names and levels; click it to fit that zone in the picture. A friend in a dungeon, or anywhere the globe has no zone for, is not shown.' },
	{ key = 'globeFlights', default = true, name = 'Show Flight Points',
		desc = 'Show the flight points of your side as you zoom in. Those you have not discovered are grey.' },
	{ key = 'globeCrossings', default = true, name = 'Show Boats And Zeppelins',
		desc = 'Show where the boats and zeppelins you can take put in, and the way they go; the Deeprun Tram; and, as you zoom in, the lifts. Needs Routes (Thread).' },
	{ key = 'globeNodes', default = true, name = 'Show Herb And Ore Nodes',
		desc = 'Show the herb and ore nodes Routes (Thread) has recorded, when you zoom right in. Needs Routes (Thread).' },
	{ key = 'globeNetwork', default = true, name = 'Show The Flight Network',
		desc = 'At continent zoom, draw a faint arc between each two flight points of your side with a flight between them: solid where you know both, fainter where you do not. Point at a flight point to pick out its flights. Needs Routes (Thread).' },
	{ key = 'globeShips', default = true, name = 'Show Ships Under Way',
		desc = "A small ink ship or zeppelin sails each boat's and zeppelin's way. The game does not say where its ships are: each is shown where it might be by the times Routes (Thread) knows, and once you have seen one leave, by that. Needs Routes (Thread)." },
	{ key = 'globeDock', default = true, name = 'Dock Board',
		desc = 'Standing at a dock or a zeppelin tower, a brass plate in the picture says where the ship goes, how long the ride is, and when the next one leaves: guessed until you have seen one leave. Needs Routes (Thread).' },
	{ key = 'globeHearth', default = true, name = 'Show Your Hearthstone',
		desc = 'Mark the place your hearthstone is set to, with whether it is ready.' },
	{ key = 'globeDiscover', default = true, name = 'Show Places To Discover',
		desc = 'Zoomed in to a zone, put a faded question mark at the middle of each part of it you have not discovered yet.' },
	{ key = 'globeStory', default = false, name = 'Show Deaths And Levels',
		desc = 'Mark where you died and where you gained each level, from now on. Point at one for when.' },
	{ key = 'globeSteps', default = false, name = 'Show Where You Have Walked',
		desc = 'Lay faint pencil stipple over the ground you have been over, darker where you go often, as you zoom in to a zone. Your place is noted every few seconds out of a fight, from now on.' },
	{ key = 'globePings', default = true, name = 'Show Pings From Your Group',
		desc = 'Show the places the members of your party or raid ping on their globes (Alt-click), and say where in chat. Only players with the globe can ping.' },
	{ key = 'globeRares', default = true, name = 'Show Rares And Treasures',
		desc = 'Show the rare creatures, treasures and events the game marks on the minimap while they are near you.' },
	{ key = 'globePins', default = true, name = "Show Other Addons' Pins",
		desc = 'Show the pins other addons put on the world map through the pin library they share (HereBeDragons): quest helpers, guides, rare finders. A pin keeps its own tooltip and click where its addon made those work off the world map.' },

	{ header = true, name = 'Depth' },
	{ key = 'globeRaise', default = true, name = 'Raised Land',
		desc = 'Raise the map by how high the land is: mountains stand up from the plains, and shift against them as you turn the globe.' },
	{ key = 'globeFloat', default = true, name = 'Floating Clouds And Marks',
		desc = 'Clouds drift a little above the globe over their own shadows, and marks and names stand a little above the map, each with a shadow under it.' },

	{ header = true, name = 'Light And Movement' },
	{ key = 'globeLight', default = true, name = 'Shade The Globe',
		desc = 'Darken the globe a little toward its edge, as a ball is.' },
	{ key = 'globeFxLight', default = true, name = 'Candlelight',
		desc = 'Darken the corners of the picture as a candle would, flickering a little, and more at night by the game clock. A soft shine lies on the ball while the whole globe is in view.' },
	{ key = 'globeFxMove', default = true, name = 'Moving Sea And Sky',
		desc = 'The Maelstrom turns in its place, and clouds drift slowly round the globe while it is zoomed out. Parchment style only.' },
	{ key = 'globeFxOpen', default = true, name = 'Animate Opening And Closing',
		desc = 'The window fades in and the globe turns into place when it is opened; closed by hand, it turns on a little, the candle dims and the window fades.' },
	{ key = 'globeFxPing', default = true, name = 'Pulse Where You Are',
		desc = 'A ring spreads from your place on the globe every few seconds, so it is found at a glance.' },
	{ key = 'globeFxSound', default = true, name = 'Map Sounds',
		desc = 'Play the sounds of the world map when the globe opens and closes, a rustle of paper as you turn it, and a tick as it comes to rest on a zone.' },
	{ key = 'globeNight', default = true, name = 'Night Side',
		desc = "Lay the night over the half of the world where it is night by the game's clock, with dusk at its edge. Cities, towns and places that glow of themselves, such as lava, are lit there. It moves round as the hours pass. While the world or a continent is in view." },
	{ key = 'globeQuestLights', default = true, name = 'Quest Lights At Night',
		desc = 'On the night side, light the places with quests left for you in place of the cities and towns: a wider glow where there are more, bright where you can take them now and faint where they are for later. Gold for ordinary quests, blue for group, dungeon and raid quests, red for PvP, teal for class and profession quests. Needs QuestieDB and Night Side.' },
	{ key = 'globeLegend', default = true, name = 'Night Lights Legend',
		desc = 'Show what the colors of the lights on the night side stand for, in the lower right of the globe, while any are in view.' },
	{ key = 'globeSeasons', default = true, name = 'Seasons And Holidays',
		desc = "Frost at the corners in winter and at the Feast of Winter Veil; the candle burns orange at Hallow's End, red at the Lunar Festival, brighter at Midsummer and amber in autumn." },
	{ key = 'globeDial', default = true, name = 'Hour Circle',
		desc = "A small brass dial at the top of the ring, its hand at the game's time. Point at it for the time." },
	{ key = 'globeDesk', default = true, name = 'Desk In Full Screen',
		desc = 'In full screen, the globe stands on a wooden desk, with dividers (Measure), a quill (the Explorer\'s Ledger) and a letter (the quest log) on it while the whole globe is in view.' },
	{ key = 'globeTurntable', default = false, name = 'Turn When Left Alone',
		desc = 'Zoomed right out and left alone for 20 seconds, the globe slowly turns by itself until you touch it.' },
	{ key = 'globeStill', default = false, name = 'Reduce Motion',
		desc = 'Keep the globe still: a steady candle, nothing turning or drifting, no rings, no inking in of new marks, no turning by itself, and short glides that do not pull back.' },

	{ header = true, name = 'Controls' },
	{ key = 'globePad', default = true, name = 'Gamepad Turns The Globe',
		desc = 'While the globe is open and you are not in combat, a gamepad turns it with the left stick and zooms with the right stick or the triggers. Its four face buttons press what is at the middle of the picture (or fit the zone there), step out (and close from the whole globe), go to the next mark, and set or clear the map pin. Your character does not move by the left stick meanwhile. Off: the gamepad is left alone, and the keys under Key Bindings can be given to its buttons.' },
	{ key = 'globeFade', default = false, name = 'Fade While Moving',
		desc = "While your character moves, fade the globe's window so the world shows through it; it comes back when you stop." },
	{ key = 'globeTaxi', default = false, name = 'Open At Flight Masters',
		desc = "When you speak to a flight master, open the globe beside the game's flight map, turned to your continent, with the flight points you can fly to lit. Click one for its way and cost, and again to fly there. It closes with the flight map." },
	{ key = 'globeMapKey', default = false, name = 'The Map Key Opens The Globe',
		desc = 'The key that opens the world map opens the globe instead, turned and zoomed to where you are, and a map link in chat or a "show on map" turns the globe to that place. The World Map button on the globe (and in Go To) still opens the world map, and a Globe button on that map comes back. The key is taken over outside combat only: turned on or off in a fight, it changes when the fight ends.' },

	{ header = true, name = 'Other' },
	{ key = 'globePhotoName', default = true, name = 'Sign Photos With Your Name',
		desc = "A photo taken with Take A Photo (the Tools menu) is signed with your character's name, as well as the level, the date and how much of the world you have discovered." },
	{ key = 'globeStats', default = true, name = 'Show Drawing Numbers',
		desc = 'Show under the globe how many map pieces are drawn and how long drawing them takes. For trying the globe out.' },
	{ button = 'Open', name = 'Open The Globe', click = function() ns.Toggle(true) end,
		desc = 'Open the globe window. /globe does the same.' },
}

-- What the globe keeps (its saved variable), and what it keeps for this character: deaths, levels, the
-- ground walked, flights (Story.lua, Flights.lua). Saved views and the times learned of ships and flights are
-- the same for every character.
function ns.Kept()
	local db = rawget(_G, ADDON .. 'DB')
	if type(db) ~= 'table' then
		db = {}
		_G[ADDON .. 'DB'] = db
	end
	return db
end
function ns.Mine()
	local db = ns.Kept()
	if type(db.characters) ~= 'table' then db.characters = {} end
	local ok, guid = pcall(UnitGUID, 'player')
	local who = ok and type(guid) == 'string' and not (issecretvalue and issecretvalue(guid)) and guid or 'character'
	local mine = db.characters[who]
	if type(mine) ~= 'table' then
		mine = {}
		db.characters[who] = mine
	end
	return mine
end

local function Help()
	ns.Print('Globe commands (/globe or /pfg):')
	ns.Print('  /globe: open or close the globe')
	ns.Print('  /globe me: open it turned to where you are')
	ns.Print('  /globe full: fill the screen with it, or back to a window')
	ns.Print('  /globe levels: color the zones by level, or stop')
	ns.Print('  /globe quests: show or hide the quest log beside the globe')
	ns.Print('  /globe find: find a place on the globe')
	ns.Print('  /globe photo: take a photo of the globe')
	ns.Print("  /globe ledger: open the Explorer's Ledger")
	ns.Print('  /globe shared: see the view someone in your group shared')
	ns.Print('  /globe stats: say how the last drawing went')
	ns.Print('  /globe config: open the options')
end

SLASH_PATCHWERKFOREVER_GLOBE1 = '/globe'
SLASH_PATCHWERKFOREVER_GLOBE2 = '/pfg'
SlashCmdList.PATCHWERKFOREVER_GLOBE = function(text)
	local word = (text or ''):lower():match('^%s*(%S*)')
	if word == '' then
		ns.Try('the globe', ns.Toggle, nil, true)
	elseif word == 'me' then
		ns.Try('the globe', function() ns.Toggle(true); ns.CenterOnMe() end)
	elseif word == 'full' then
		ns.Try('the globe', function() ns.Toggle(true); ns.GlobeFull() end)
	elseif word == 'levels' then
		ns.Set('globeLevels', not ns.Get('globeLevels'))
		ns.Print(ns.Get('globeLevels') and 'Zones are colored by level.' or 'Zones are no longer colored by level.')
	elseif word == 'quests' then
		-- (with the globe closed, it opens with the quest log beside it)
		local window = ns.GlobeWindow()
		ns.Set('globeQuestLog', not (window and window:IsShown() and ns.Get('globeQuestLog')))
		ns.Try('the globe', ns.Toggle, true)
	elseif word == 'find' then
		ns.Try('the globe', function() ns.Toggle(true); ns.FindAPlace() end)
	elseif word == 'photo' then
		ns.Try('the globe', ns.PhotoMode)
	elseif word == 'ledger' then
		ns.Try('the globe', ns.ShowLedger)
	elseif word == 'shared' then
		ns.Try('the globe', ns.SeeSharedView)
	elseif word == 'stats' then
		ns.Try('the globe', ns.SayStats)
	elseif word == 'config' or word == 'settings' or word == 'options' then
		if not ns.OpenSettings() then
			ns.Print(InCombatLockdown() and 'Options cannot be opened in combat.'
				or 'Options are under Options > AddOns > Patchwerk Forever > Globe (Thread).')
		end
	else
		Help()
	end
end

-- Key bindings (Bindings.xml), in the family's own section of the Key Bindings page. The turning and
-- zooming ones work while their key is held (down: it went down; false: it was let go).
BINDING_HEADER_PATCHWERKFOREVER_GLOBE = ns.TITLE
BINDING_NAME_PATCHWERKFOREVER_GLOBE_TOGGLE = 'Open Or Close The Globe'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_ME = 'Where I Am'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_FULL = 'Full Screen Or Window'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_GOTO = 'Go To'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_FIT = 'Fit The Zone At The Middle'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_BACK = 'Step Out'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_LEFT = 'Turn Left'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_RIGHT = 'Turn Right'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_UP = 'Turn Up'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_DOWN = 'Turn Down'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_IN = 'Zoom In'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_OUT = 'Zoom Out'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_PIN = 'Set Or Clear The Map Pin At The Middle'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_NEXT = 'Next Mark'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_ROUTE = 'Route Menu'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_SHOW = 'Show Menu'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_LEVELS = 'Color Zones By Level'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_QUESTLOG = 'Show Or Hide The Quest Log'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_NEXTQUEST = 'Next Quest In The Quest Log'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_PEEK = 'Show The Globe While Held'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_TOOLS = 'Tools Menu'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_FIND = 'Find A Place'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_PHOTO = 'Take A Photo'
for i = 1, 4 do
	_G['BINDING_NAME_PATCHWERKFOREVER_GLOBE_VIEW' .. i] = 'Go To View ' .. i
	_G['BINDING_NAME_PATCHWERKFOREVER_GLOBE_SAVE' .. i] = 'Save This View As ' .. i
end
function PatchwerkForever_Thread_Globe_Key(what, down)
	if what == 'toggle' then
		ns.Try('the globe', ns.Toggle, nil, true)
	elseif what == 'peek' then
		-- (Show The Globe While Held: open while the key is down, closed when it is let go)
		ns.Try('the globe', ns.Toggle, down ~= false)
	elseif what:match('^view%d$') and down ~= false then
		ns.Try('the globe', ns.SavedView, tonumber(what:sub(5)))
	elseif what == 'photo' and down ~= false then
		ns.Try('the globe', ns.PhotoMode)
	elseif (what == 'tools' or what == 'find') and down ~= false then
		ns.Try('the globe', function()
			ns.Toggle(true)
			if what == 'tools' then ns.GlobeTools() else ns.FindAPlace() end
		end)
	else
		ns.Try('the globe', ns.GlobeKey, what, down)
	end
end
