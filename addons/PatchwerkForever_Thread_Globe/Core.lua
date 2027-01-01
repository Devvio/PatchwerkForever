-- Globe (Thread): its settings and the slash command.
local ADDON, ns = ...
if not ns.linked then return end

ns.TITLE = 'Patchwerk Forever: Globe (Thread)'

-- Four pages: the everyday things first (the tool's own page), then what is shown on the globe, in the Show
-- menu's groups, how the map is drawn, and light, table and movement.
local SHOWN, MAP, LIGHT = 'Globe: What Is Shown', 'Globe: The Map', 'Globe: Light And Table'

-- One entry a setting, in the order they are shown (the base makes the pages from this list). The Show menu
-- lists the boxes too, under the same headers; menu = false: not there, or the header it stands under there.
ns.settings = {
	{ header = true, name = 'Opening The Globe' },
	{ button = 'Open', name = 'Open The Globe', click = function() ns.Toggle(true) end,
		desc = 'Open the globe window. /globe does the same.' },
	{ key = 'globeMapKey', default = false, name = 'The Map Key Opens The Globe',
		desc = 'The key that opens the world map opens the globe instead, turned and zoomed to where you are, and a map link in chat or a "show on map" turns the globe to that place. The World Map button on the globe (and in Go To) still opens the world map, and a Globe button on that map comes back. The key is taken over outside combat only: turned on or off in a fight, it changes when the fight ends.' },
	{ key = 'globeFlat', default = true, name = 'City Maps',
		desc = 'When the globe is opened, or Where I Am is pressed, while you are in a city or a battleground, show that place\'s own map in the window. A right-click, Step Out or zooming out goes back to the globe. Off: such a map is opened from Go To, or by a click on a city that already fills the picture.' },
	{ key = 'globeInside', default = true, name = 'Dungeon And Building Maps',
		desc = 'When the globe is opened, or Where I Am is pressed, while you are in a dungeon or inside a building, show a map of it, put together from the game\'s own minimap pictures. In a dungeon, where the game gives your position, the map opens around you and follows you until you drag it. Drag it to move it, zoom with the mouse wheel; a right-click, Step Out or zooming all the way out goes back to the globe. Off: such a map is opened from Go To, by a click on a dungeon\'s entrance, or by zooming in on a building once the globe is as close as it goes.' },
	{ key = 'globeTaxi', default = false, name = 'Open At Flight Masters',
		desc = "When you speak to a flight master, open the globe beside the game's flight map, turned to your continent, with the flight points you can fly to lit. Click one for its way and cost, and again to fly there. It closes with the flight map." },

	{ header = true, name = 'Reading It' },
	{ button = 'Set', name = 'Easy To Read', click = function() ns.EasyFlip() end, is = function() return ns.EasyOn() end,
		desc = 'Sets what makes the globe easier to read together: words and marks a third larger, a dark plate behind names, a ground without stains, chart lines, candle shadows and night, and nothing moving. Click again to put back what you had. The settings below can still be changed one by one.' },
	{ key = 'globeStyle', default = 'parchment', name = 'Map Style',
		choices = { { 'parchment', 'Parchment' }, { 'minimap', 'Minimap Pictures' } },
		desc = 'Parchment: the painted world map of each continent, as the world map shows it. Minimap Pictures: the land as the minimap shows it, from above. A dungeon\'s map follows it: ink on paper with Parchment, the minimap\'s own colors with Minimap Pictures.' },
	{ key = 'globeTextSize', default = 100, min = 70, max = 160, step = 5, percent = true, name = 'Text Size',
		desc = 'How large the names, numbers and words on the globe are written.' },
	{ key = 'globeBold', default = true, name = 'Bolder Text',
		desc = 'The words on the panels, in the quest log and on the buttons are written a little heavier, so thin letters read more easily. Off: as the game writes them.' },
	{ key = 'globeMarkSize', default = 100, min = 70, max = 160, step = 5, percent = true, name = 'Mark Size',
		desc = 'How large the marks on the globe are drawn.' },

	{ header = true, name = 'Using It' },
	{ key = 'globePad', default = true, name = 'Use It By Gamepad And Keys',
		desc = 'While the globe is open and you are not in combat. Gamepad: the left stick turns the globe, the right stick or the triggers zoom, the D-pad opens a list of everything. Your character does not move by the left stick meanwhile. Keyboard, in full screen or with the pointer over the globe: the arrow keys turn it, Page Up and Page Down zoom, Enter chooses, Backspace steps out, Tab goes to the next mark, Space opens the list. A key that casts stays as it is. Off: only what you bind under Key Bindings works the globe.' },
	{ key = 'globeFade', default = false, name = 'Fade While Moving',
		desc = "While your character moves, fade the globe's window so the world shows through it; it comes back when you stop." },
	{ key = 'globeStill', menu = 'Movement And Sound', default = false, name = 'Reduce Motion',
		desc = 'Keep the globe still: a steady candle, nothing turning or drifting, no rings, no inking in of new marks, no turning on after a drag or by itself. Instead of gliding to a place, the globe is there at once.' },

	{ page = SHOWN, header = true, name = 'Quests And Route' },
	{ page = SHOWN, key = 'globeQuestLog', menu = false, default = false, name = 'Quest Log',
		desc = "Open the quest log, a book over the globe: your quests on its left page, with the stops of Dungeon Journal (Stitch)'s list under them, and the quest you select on its right page, with a map of where it is done and what it asks you to slay. Right-click a quest to route to it, show it on the globe, or track or share it. The close button, a click beside the book or Step Out closes it." },
	{ page = SHOWN, key = 'globeRoute', default = true, name = 'Your Route',
		desc = 'Show the trail Routes (Thread) leads you along, and the numbered stops of My Route. Click a stop for what can be done with it.' },
	{ page = SHOWN, key = 'globeQuests', default = true, name = 'Quests',
		desc = 'Show where your quests are done and handed in, quests on offer, and the steps of the guide you run. Click a quest to route to it.' },
	{ page = SHOWN, key = 'globeQuestAreas', default = true, name = 'Quest Areas', parent = 'globeQuests',
		desc = 'Shade the area where each objective of your quests is done, with a line around it, as you zoom in to a zone. An objective found in several places has an area for each. The quest you have selected is shaded more strongly, and so is one whose mark you point at; point at an area for its quest and objective. Needs QuestieDB.' },
	{ page = SHOWN, key = 'globeQuestAreasOf', default = 'all', name = 'Quest Areas For', parent = 'globeQuestAreas',
		choices = { { 'all', 'All Quests' }, { 'tracked', 'Tracked Quests' }, { 'one', 'Selected Quest' } },
		desc = 'Which quests have their areas shaded. All Quests: every quest in your quest log. Tracked Quests: the ones you track. Selected Quest: only the quest your route follows, you clicked, or picked in the quest log. The selected quest, and one whose mark you point at, are shaded whichever you choose.' },
	{ page = SHOWN, key = 'globeQuestLights', default = true, name = 'Quest Lights At Night',
		desc = 'On the night side, light the places with quests left for you in place of the cities and towns: a wider glow where there are more, bright where you can take them now and faint where they are for later. Gold for ordinary quests, blue for group, dungeon and raid quests, red for PvP, teal for class and profession quests. Needs QuestieDB and Night Side.' },
	{ page = SHOWN, key = 'globeLegend', default = true, parent = 'globeQuestLights', name = 'Key To The Quest Lights',
		desc = 'Show what the colors of the lights on the night side stand for, in a small panel, while any are in view. Drag the panel to move it; right-click it to put it back.' },

	{ page = SHOWN, header = true, name = 'Places And Finds' },
	{ page = SHOWN, key = 'globePlaces', default = true, name = 'Places',
		desc = 'Show towns, landmarks, and dungeon and raid entrances as you zoom in; the place a city guard points you to; while you are dead, your corpse and the spirit healer; and on a battleground\'s map its places and flags.' },
	{ page = SHOWN, key = 'globeOwn', default = true, name = 'Your Places',
		desc = 'Show the places you kept yourself (Keep This Place, on the card of any place) and those your group sent you, as you zoom in.' },
	{ page = SHOWN, key = 'globeDiscover', default = true, name = 'Places To Discover',
		desc = 'Zoomed in to a zone, put a faded question mark on each part of it you have not discovered yet, by the name of its largest place.' },
	{ page = SHOWN, key = 'globeNodes', default = true, name = 'Herb And Ore Nodes',
		desc = 'When you zoom right in, show the herb and ore nodes Routes (Thread) has recorded, and with QuestieDB installed those you have the skill for and can still learn by. Needs one of the two.' },
	{ page = SHOWN, key = 'globeRares', default = true, name = 'Rares And Treasures',
		desc = 'Show the rare creatures, treasures and events the game marks on the minimap while they are near you.' },
	{ page = SHOWN, key = 'globeWeather', default = true, name = 'The Weather',
		desc = 'A small mark over your place while it rains, snows or a sandstorm blows where you are, and under the name of each zone where weather was seen in the last half hour, by you or by a player who shares it. The game tells the weather only where you stand.' },
	{ page = SHOWN, key = 'globeWeatherMove', menu = false, default = true, name = 'Animate The Weather', parent = 'globeWeather',
		desc = 'A storm over each zone that has weather: clouds floating over it with their shadow on the land, rain, snow or sand falling from them, and lightning in heavy rain. Off: the small marks alone.' },
	{ page = SHOWN, key = 'globeWeatherShare', menu = false, default = true, name = 'Share The Weather', parent = 'globeWeather',
		desc = 'Tell the players in your group and your guild who have the globe the weather where you are, and mark the zones they tell you of. What users of the addon Forever Weather Forecast report is marked too. Off: nothing is told or taken, and only the weather you saw yourself is marked.' },
	{ page = SHOWN, key = 'globePins', default = true, name = "Other Addons' Pins",
		desc = 'Show the pins other addons put on the world map through the pin library they share (HereBeDragons): quest helpers, guides, rare finders. A pin keeps its own tooltip and click where its addon made those work off the world map.' },

	{ page = SHOWN, header = true, name = 'Travel' },
	{ page = SHOWN, key = 'globeFlights', default = true, name = 'Flight Points',
		desc = 'Show the flight points of your side as you zoom in. Those you have not discovered are grey.' },
	{ page = SHOWN, key = 'globeNetwork', default = true, name = 'The Flight Network',
		desc = 'At continent zoom, draw a faint arc between each two flight points of your side with a flight between them: solid where you know both, fainter where you do not. Point at a flight point to pick out its flights. Needs Routes (Thread).' },
	{ page = SHOWN, key = 'globeCrossings', default = true, name = 'Boats And Zeppelins',
		desc = 'Show where the boats and zeppelins you can take put in, and the way they go; the Deeprun Tram; and, as you zoom in, the lifts. Needs Routes (Thread).' },
	{ page = SHOWN, key = 'globeShips', default = true, name = 'Ships Under Way',
		desc = "A small ink ship or zeppelin sails each boat's and zeppelin's way. The game does not say where its ships are: each is shown where it might be by the times Routes (Thread) knows, and once you have seen one leave, by that. Needs Routes (Thread)." },
	{ page = SHOWN, key = 'globeDock', default = true, name = 'Dock Board',
		desc = 'Standing at a dock or a zeppelin tower, a brass plate in the picture says where the ship goes, how long the ride is, and when the next one leaves: guessed until you have seen one leave. Needs Routes (Thread).' },
	{ page = SHOWN, key = 'globeHearth', default = true, name = 'Your Hearthstone',
		desc = 'Mark the place your hearthstone is set to, with whether it is ready.' },

	{ page = SHOWN, header = true, name = 'People' },
	{ page = SHOWN, key = 'globePeople', default = true, name = 'Your Group',
		desc = 'Show the members of your party or raid, each in the colour of their class.' },
	{ page = SHOWN, key = 'globePings', default = true, name = 'Pings From Your Group',
		desc = 'Show the places the members of your party or raid ping on their globes (Alt-click), and say where in chat. Only players with the globe can ping.' },
	{ page = SHOWN, key = 'globeGuild', default = false, name = 'Guild Members',
		desc = 'Show how many online members of your guild are in each zone, as a number by the zone\'s name. Point at it for their names and levels; click it to fit that zone in the picture. The guild roster is requested every 15 seconds while the globe is open. A member in a dungeon, or anywhere the globe has no zone for, is not shown.' },
	{ page = SHOWN, key = 'globeFriends', default = false, name = 'Friends',
		desc = 'Show how many of your online friends are in each zone, as a number by the zone\'s name, with Battle.net friends who are playing this game. Point at it for their names and levels; click it to fit that zone in the picture. A friend in a dungeon, or anywhere the globe has no zone for, is not shown.' },

	{ page = SHOWN, header = true, name = 'Your Story' },
	{ page = SHOWN, key = 'globeSteps', default = false, name = 'Where You Have Walked',
		desc = 'Lay faint pencil stipple over the ground you have been over, darker where you go often, as you zoom in to a zone. Your place is noted every few seconds out of a fight, from now on.' },
	{ page = SHOWN, key = 'globeStory', default = false, name = 'Deaths And Levels',
		desc = 'Mark where you died and where you gained each level, from now on. Point at one for when.' },

	{ page = MAP, header = true, name = 'The Map' },
	{ page = MAP, key = 'globeExplore', default = true, name = 'Fog Of War',
		desc = 'Lay fog over the land you have not discovered, where the world map leaves it blank, and keep it as the painted map when you zoom in to the ground. It clears as you explore. Parchment style only. On the map of the dungeon you are in, the rooms you have not been in yet are drawn lighter, in every style.' },
	{ page = MAP, key = 'globeFog', default = 30, min = 10, max = 100, step = 5, percent = true, name = 'Fog Opacity', parent = 'globeExplore',
		desc = 'How much the fog hides of the map under it.' },
	{ page = MAP, key = 'globeLevels', default = false, name = 'Zones Colored By Level',
		desc = 'Once a zone fills the picture, with QuestieDB: its ground in areas, by the creatures that live there, each with their levels on it once (31-33, or 39-41+ where they are elite). Further out: '
			.. 'Lay a thin wash of color over each zone that shows how its levels compare to yours: gray far below you, then green, yellow, orange, and red far above. A key to the colors is shown in the corner. It fades out as you zoom in to the ground. Cities, and zones the game gives no levels for, are left as they are.' },
	{ page = MAP, key = 'globeLevelColors', default = 'game', name = 'Colors',
		choices = { { 'game', "The Game's" }, { 'clear', 'For Color Blindness' } },
		desc = "The colors that say how a zone's levels stand to yours, and what kind of quest lights the night side. For Color Blindness: colors that are told apart without red and green." },
	{ page = MAP, key = 'globeNames', default = true, name = 'Names',
		desc = 'Show the names of the continents when the whole globe is in view, and of the zones as you zoom in.' },
	{ page = MAP, key = 'globeNameEdge', default = 'outline', name = 'Name Style',
		choices = { { 'outline', 'Outline' }, { 'shadow', 'Shadow' }, { 'plate', 'Dark Plate' } },
		desc = "How the names on the globe are set off from the map under them. Outline: a thin dark outline. Shadow: a drop shadow only, which is lighter but harder to read on pale ground. Dark Plate: an outline, on a soft dark plate, for busy ground." },
	{ page = MAP, key = 'globeCurved', default = true, name = 'Curved Names',
		desc = "Write the names of the continents and the seas along the curve of the globe, letter by letter, as on a painted globe. Off: straight, as the zones' names are." },
	{ page = MAP, key = 'globeCoords', default = true, name = 'Coordinates',
		desc = 'Show your coordinates, and those of the place under the pointer, at the lower edge of the picture.' },
	{ page = MAP, key = 'globeCartouche', default = true, name = 'Zone Scroll',
		desc = 'Once a zone or a continent fills the picture, an ink frame in its upper left corner holds its name, its levels, how much of it you have discovered, and an arrow to the north.' },
	{ page = MAP, key = 'globeScale', default = true, name = 'Scale Bar',
		desc = 'A checkered bar at the lower left of the picture, as long as a round number of yards, with how long that takes on foot. Not while the whole globe is in view.' },

	{ page = MAP, header = true, name = 'Ink And Paper' },
	{ page = MAP, key = 'globeAge', default = true, name = 'Aged Paper',
		desc = 'The paper of an old globe: stains, foxing and rubbed patches, and closer to, hairline cracks and the seams between the strips of paper. It fades away as you zoom in to the ground. Parchment style only. Without it the pages of the quest log are plain and lighter too.' },
	{ page = MAP, key = 'globeChart', default = true, name = 'Chart Lines',
		desc = "The ink of a sea chart: parallels and meridians every 15 degrees, the equator dashed, a fan of rhumb lines from the compass rose, and ripple lines off every coast. They fade as you zoom in to a zone. Parchment style only." },
	{ page = MAP, key = 'globeRaise', default = true, name = 'Raised Land',
		desc = 'Raise the map by how high the land is: mountains stand up from the plains, and shift against them as you turn the globe.' },
	{ page = MAP, key = 'globeFloat', default = true, name = 'Floating Clouds And Marks',
		desc = 'Clouds drift a little above the globe over their own shadows, and marks and names stand a little above the map, each with a shadow under it.' },

	{ page = LIGHT, header = true, name = 'Light' },
	{ page = LIGHT, key = 'globeLight', default = true, name = 'Shade The Globe',
		desc = 'Darken the globe a little toward its edge, as a ball is.' },
	{ page = LIGHT, key = 'globeFxLight', default = true, name = 'Candlelight',
		desc = 'Darken the corners of the picture as a candle would, flickering a little, and more at night by the game clock. A soft shine lies on the ball while the whole globe is in view. With the table, the light of a window lies on it by day, and at night a candle lights it.' },
	{ page = LIGHT, key = 'globeNight', default = true, name = 'Night Side',
		desc = "Lay the night over the half of the world where it is night by the game's clock, with dusk at its edge. Cities, towns and places that glow of themselves, such as lava, are lit there. It moves round as the hours pass. While the world or a continent is in view." },
	{ page = LIGHT, key = 'globeSeasons', default = true, name = 'Seasons And Holidays',
		desc = "Frost at the corners in winter and at the Feast of Winter Veil; the candle burns orange at Hallow's End, red at the Lunar Festival, brighter at Midsummer and amber in autumn." },

	{ page = LIGHT, header = true, name = 'The Table' },
	{ page = LIGHT, key = 'globeTable', default = true, name = 'Table',
		desc = 'The globe stands on a cloth mat on a wooden table, in full screen and in a window, and its ring throws a shadow on the mat. Zoomed right out, the globe is a little smaller, so the mat shows round it. Off: a plain dark background.' },
	{ page = LIGHT, key = 'globeThings', default = true, name = 'Board And Scenes', parent = 'globeTable',
		desc = 'Where there is room beside the mat, a board of stone lies at each side of it, with a small scene set into each corner, while the whole globe is in view. Each thing in a scene is a shortcut: an atlas (Go To), a map (World Map) and the candle in the study; a letter (Quest Log), a spool of thread (Route) and pins (Show) at the post; a spyglass (Find A Place), a compass (Where I Am) and a ledger (Explorer\'s Ledger) on the lookout; a roll of tools (Tools) and dividers (Measure) in the workshop. The candle lights itself at night, burns down as you play, and a click lights it or puts it out.' },
	{ page = LIGHT, key = 'globeBrass', default = true, name = 'Gold Buttons',
		desc = 'The window\'s buttons are gold plates and its close button a gold knob, as the gold of the board. The small panels are tablets of the board\'s stone, and a window out of full screen has a frame of it. Off: the game\'s own buttons, for those whose interface addon skins them.' },
	{ page = LIGHT, key = 'globeDial', default = true, name = 'Clock On The Ring',
		desc = "A small brass dial at the top of the ring, its hand at the game's time. Point at it for the time." },

	{ page = LIGHT, header = true, name = 'Movement And Sound' },
	{ page = LIGHT, key = 'globeFxMove', default = true, name = 'Moving Sea, Sky And Candle',
		desc = "The Maelstrom turns in its place and clouds drift slowly round the globe while it is zoomed out; on the table the candle's flame burns, its light flickers and dust drifts. Off, or with Reduce Motion: all of it still." },
	{ page = LIGHT, key = 'globeFxPing', default = true, name = 'Pulse Where You Are',
		desc = 'A ring spreads from your place on the globe every few seconds, so it is found at a glance.' },
	{ page = LIGHT, key = 'globeFxOpen', default = true, name = 'Animate Opening And Closing',
		desc = 'The window fades in and the globe turns into place when it is opened; closed by hand, it turns on a little, the candle dims and the window fades.' },
	{ page = LIGHT, key = 'globeTurntable', default = false, name = 'Turn When Left Alone',
		desc = 'Zoomed right out and left alone for 20 seconds, the globe slowly turns by itself until you touch it.' },
	{ page = LIGHT, key = 'globeFxSound', default = true, name = 'Map Sounds',
		desc = 'Play the sounds of the world map when the globe opens and closes, a rustle of paper as you turn it, a tick as it comes to rest on a zone, and a sound as you press a thing on the table or open the quest log and turn its pages.' },

	{ page = LIGHT, header = true, name = 'Photos' },
	{ page = LIGHT, key = 'globePhotoName', menu = false, default = true, name = 'Sign Photos With Your Name',
		desc = "A photo taken with Take A Photo (the Tools menu) is signed with your character's name, as well as the level, the date and how much of the world you have discovered." },
}

-- The name of a setting, as every list of them writes it.
local nameOf
function ns.NameOf(key)
	if not nameOf then
		nameOf = {}
		for _, def in ipairs(ns.settings) do if def.key then nameOf[def.key] = def.name end end
	end
	return nameOf[key] or key
end

-- Settings folded into another (1.14.0). Each is still asked for by its own key: it is as the one it was
-- folded into, but as a player had it before, until they change that one.
local FOLDED = { globeTide = 'globeChart', globeTableMove = 'globeFxMove' }
do
	local get = ns.Get
	local function Saved()
		local s = ns.Kept().settings
		return type(s) == 'table' and s or {}
	end
	function ns.Get(key)
		local into = FOLDED[key]
		if not into then return get(key) end
		local was = Saved()[key]
		if was ~= nil then return was end
		return get(into)
	end
	ns.OnSetting(function(key)
		for old, into in pairs(FOLDED) do if key == into then Saved()[old] = nil end end
	end)
	ns.On('ADDON_LOADED', function(name)
		if name ~= ADDON then return end
		local db, s = ns.Kept(), Saved()
		if db.folded then return end
		db.folded = true
		for old, into in pairs(FOLDED) do
			if s[old] == nil and s[into] == false then s[old] = true end     -- (only the other was turned off)
		end
		if s.globePlaque then s.globeNameEdge = 'plate' end                  -- (Name Backing, now a Name Style)
		db.numbers = s.globeStats or nil                                     -- (now /globe stats on)
		s.globePlaque, s.globeStats = nil, nil
	end)
end

-- What the globe keeps (its saved variable), and what it keeps for this character: deaths, levels, the
-- ground walked, flights (Story.lua, Flights.lua). Saved views and the times learned of ships and flights are
-- the same for every character.
-- The window's fittings: each button, panel and scroll bar of the globe's is told here as it is made, with
-- its kind ('tab' a button with a word, 'knob' the close button, 'grip' the corner the window is sized by,
-- 'panel' a panel: `more.hide` its own background pictures, the first of them where its stone is laid,
-- `more.corner` its corners' size; 'scroll' a scroll frame). Fittings.lua dresses them, and undresses them
-- again when Gold Buttons is turned off; without it they stay the game's own.
ns.fitted = {}
function ns.GlobeFit(frame, kind, more)
	local entry = more or {}
	entry.frame, entry.kind = frame, kind
	ns.fitted[#ns.fitted + 1] = entry
	if ns.Fit then ns.Try('the globe', ns.Fit, entry) end
	return frame
end

-- What the things on the table keep clear of (Things.lua): a frame, while it is shown, or a function that
-- gives a box in the picture (from its left, from its top, wide, high) or nothing.
ns.keepClear = {}
function ns.GlobeKeepClear(what) ns.keepClear[#ns.keepClear + 1] = what end

function ns.Kept()
	local db = rawget(_G, ADDON .. 'DB')
	if type(db) ~= 'table' then
		db = {}
		_G[ADDON .. 'DB'] = db
	end
	return db
end
-- What is kept of one kind for one map (kind: 'rooms', 'marks', 'fell'; id: the game's number for the map): a table. With
-- make, one put in it stays.
function ns.KeptFor(kind, id, make)
	local kept = ns.Kept()
	if type(kept[kind]) ~= 'table' then kept[kind] = {} end
	local one = kept[kind][id]
	if type(one) ~= 'table' then
		one = {}
		if make then kept[kind][id] = one end
	end
	return one
end

-- Whether the game told something that an addon may look at (some of what it says in a fight is for the eyes only).
function ns.Plain(v) return v ~= nil and not (issecretvalue and issecretvalue(v)) end
-- What a function of the game's gives, nil where there is none, it fails, or it is not for an addon to look at; and
-- something it gave as words (none: nil) or as a number, nil for anything else.
-- Whether a race or a class (as its bit) is among those a mask names. Counted, not asked of bit.band, which looks at 32 bits
-- only: the Skyborne's are the 33rd and the 34th.
function ns.Fits(mask, one) return math.floor(mask / one) % 2 == 1 end
-- QuestieDB's own interface, or nil: the base's way to it, and with a base before 2.15.0 the old one.
function ns.QuestieLib()
	local db = ns.Base and ns.Base.QuestDB
	if db and db.Lib then return db.Lib() end
	return rawget(_G, 'LibQuestieDB')
end
function ns.Ask(fn, ...)
	if type(fn) ~= 'function' then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if ok and ns.Plain(a) then return a, b, c end
	return nil
end
function ns.TextOf(v) return ns.Plain(v) and type(v) == 'string' and v ~= '' and v or nil end
function ns.NumberOf(v) return ns.Plain(v) and type(v) == 'number' and v or nil end
-- A name as it is compared with another: small letters, without 'the', spaces and signs. (By what it leaves out: letters
-- that are not English ones are no letters to Lua.)
function ns.BareName(name) return (name:lower():gsub('^the ', ''):gsub('[%s%p]', '')) end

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
	ns.Print('  /globe quests: open or close the quest log')
	ns.Print('  /globe find: find a place on the globe')
	ns.Print('  /globe 45.2 61.3: show the place at these numbers of the map (or /globe The Barrens 45.2 61.3)')
	ns.Print('  /globe easy: larger words and marks, a plain ground and nothing moving; again to put it back')
	ns.Print('  /globe photo: take a photo of the globe')
	ns.Print("  /globe ledger: open the Explorer's Ledger")
	ns.Print('  /globe shared: see the view someone in your group shared')
	ns.Print('  /globe stats: say how the last drawing went (stats on, stats off: show it under the globe)')
	ns.Print('  /globe storm rain: show a test storm (rain, snow, sand, other; off takes it away)')
	ns.Print('  /globe probe: try what this game client can draw with (for testing)')
	ns.Print('  /globe config: open the options')
end

-- The globe's options page. (Over the whole screen, the globe would hide it: it closes first.)
function ns.GlobeOptions()
	if ns.OpenSettings() then
		local window = ns.GlobeWindow()
		if window and window:IsShown() and ns.G.Full() then ns.Toggle(false) end
	else
		ns.Print(InCombatLockdown() and 'Options cannot be opened in combat.'
			or 'Options are under Options > AddOns > Patchwerk Forever > Globe (Thread).')
	end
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
	elseif word == 'easy' then
		ns.Try('the globe', ns.EasyFlip)
	elseif word == 'levels' then
		ns.Set('globeLevels', not ns.Get('globeLevels'))
		ns.Say(ns.Get('globeLevels') and 'Zones are colored by level.' or 'Zones are no longer colored by level.')
	elseif word == 'quests' then
		-- (with the globe closed, it opens with the quest log open over it)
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
		local how = (text or ''):lower():match('^%s*%S+%s+(%S+)')
		if how == 'on' or how == 'off' then ns.Kept().numbers = how == 'on' or nil else ns.Try('the globe', ns.SayStats) end
	elseif word == 'storm' and ns.StormCommand then
		local what, how = (text or ''):lower():match('^%s*%S+%s+(%S+)%s*(%S*)')
		ns.Try('the globe', function() ns.Toggle(true); ns.StormCommand(what, how) end)
	elseif word == 'probe' then
		ns.Try('the globe', ns.Probe, (text or ''):lower():match('^%s*%S+%s+(%S+)'))
	elseif word == 'config' or word == 'settings' or word == 'options' then
		ns.GlobeOptions()
	elseif not ns.GoByNumbers(text) then             -- (YourPlaces.lua)
		Help()
	end
end

-- Key bindings (Bindings.xml), in the family's own section of the Key Bindings page. The turning and
-- zooming ones work while their key is held (down: it went down; false: it was let go).
BINDING_HEADER_PATCHWERKFOREVER_GLOBE = ns.TITLE
BINDING_NAME_PATCHWERKFOREVER_GLOBE_TOGGLE = 'Open Or Close The Globe'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_MENU = "The Globe's Menu"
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
BINDING_NAME_PATCHWERKFOREVER_GLOBE_MARKLEFT = 'The Mark To The Left'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_MARKRIGHT = 'The Mark To The Right'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_MARKBACK = 'The Mark Before'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_FLOORUP = 'The Zone To The North, Or The Floor Above'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_FLOORDOWN = 'The Zone To The South, Or The Floor Below'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_ZONELEFT = 'The Zone To The West'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_ZONERIGHT = 'The Zone To The East'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_UNDO = 'Undo'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_ALOUD = 'Read Aloud'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_CONTROLS = 'All Controls'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_ROUTE = 'Route Menu'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_SHOW = 'Show Menu'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_LEVELS = 'Color Zones By Level'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_WHOLE = 'The Whole Globe'
BINDING_NAME_PATCHWERKFOREVER_GLOBE_HERE = 'What Is Here'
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

---------------------------------------------------------------------------
-- The probe: /globe probe
--
-- Not all of what this game client lets an addon draw with is written down: some of what Blizzard's own
-- list of functions names is closed to addons, or does nothing here. The probe tries each thing the globe
-- could be made better with, says in chat what it found, keeps that with the settings (probe, in the saved
-- file) and shows a panel of small trials to look at:
--   /globe probe          the checks and the panel (a screenshot is taken of it after a moment)
--   /globe probe fps      with the globe open: frames a second as it is, then drawn each other way
--   /globe probe turn     the same while the probe turns the globe itself, with what each drawing cost
--   /globe probe snapshot the globe's kind of picture drawn out of sight and copied (the game may refuse it)
--   /globe probe buffer   the globe drawn as one picture (a frame buffer), on or off, to look at
--   /globe probe flat     its layers flattened, on or off
--   /globe probe mask     every picture of it cut by one round mask, on or off
--   /globe probe edge     the pieces across the globe's edge drawn the old way (cut small, no mask), on or off
--   /globe probe window   a window of its own outside the game's, if the client gives one
--   /globe probe off      the panel away, and the globe drawn as it was
-- (Here for now, so that a /reload brings it in: to be a file of its own.)
local Probe = { on = {}, cells = {} }
local PROBE_ART = 'Interface\\AddOns\\' .. ADDON .. '\\Art\\'
local ROUND_MASK = 'Interface\\CHARACTERFRAME\\TempPortraitAlphaMask'
local WEATHER = { [0] = 'Clear', 'Rain', 'Snow', 'Sandstorm', 'Miscellaneous' }
local CELL, GAP = 140, 12

-- A line of what was found: said in chat and kept, under the part of the probe it belongs to.
local function Part(part, fresh)
	local kept = ns.Kept()
	if type(kept.probe) ~= 'table' then kept.probe = {} end
	if fresh or type(kept.probe[part]) ~= 'table' then kept.probe[part] = {} end
	return kept.probe[part]
end
local function Note(part, text)
	local list = Part(part)
	if #list < 200 then list[#list + 1] = text end
	ns.Print(text)
end
local function Short(err) return (tostring(err):gsub('^.-:%d+: ', '')):sub(1, 90) end

-- Which of these functions a thing has.
local function Has(object, name) return type(object) == 'table' and type(object[name]) == 'function' end
local function Functions(what, object, names)
	local has, lacks = {}, {}
	for _, name in ipairs(names) do
		local list = Has(object, name) and has or lacks
		list[#list + 1] = name
	end
	Note('checks', ('%s has: %s. Lacks: %s.'):format(what, #has > 0 and table.concat(has, ', ') or 'none',
		#lacks > 0 and table.concat(lacks, ', ') or 'none'))
end

-- A kind of frame, made once (a frame cannot be thrown away again): the frame, or nil and why not.
local function Make(kind)
	Probe.made = Probe.made or {}
	local made = Probe.made[kind]
	if not made then
		local ok, frame = pcall(CreateFrame, kind)
		made = { frame = ok and frame or nil, why = not ok and Short(frame) or nil }
		if made.frame then pcall(made.frame.Hide, made.frame) end      -- (out of sight until a trial shows it)
		Probe.made[kind] = made
	end
	return made.frame, made.why
end

local function WeatherNow()
	local weather = rawget(_G, 'C_Weather')
	if not (type(weather) == 'table' and type(weather.GetCurrentWeather) == 'function') then return 'the client has no C_Weather.GetCurrentWeather' end
	local ok, info = pcall(weather.GetCurrentWeather)
	if not ok then return 'error: ' .. Short(info) end
	if type(info) ~= 'table' then return 'it gave ' .. tostring(info) end
	-- (everything it gives, whether written down or not)
	local all = {}
	for k, v in pairs(info) do all[#all + 1] = tostring(k) .. ' = ' .. tostring(v) end
	table.sort(all)
	return ('%s (%s)'):format(WEATHER[info.type] or 'unknown', table.concat(all, ', '))
end
local function Zone()
	local zone = rawget(_G, 'GetRealZoneText')
	if type(zone) ~= 'function' then return 'somewhere' end
	local ok, name = pcall(zone)
	return ok and type(name) == 'string' and name ~= '' and name or 'somewhere'
end

---------------------------------------------------------------------------
-- The checks: what there is, without drawing anything
local function Checks()
	Part('checks', true)
	local build = rawget(_G, 'GetBuildInfo')
	if type(build) == 'function' then
		local ok, version, number, _, toc = pcall(build)
		if ok then Note('checks', ('Probe of game client %s (%s), interface %s.'):format(tostring(version), tostring(number), tostring(toc))) end
	end
	Note('checks', ('Weather in %s: %s.'):format(Zone(), WeatherNow()))

	local holder = Probe.holder or CreateFrame('Frame', nil, UIParent)
	Probe.holder = holder
	holder:Hide()
	local texture = Probe.texture or holder:CreateTexture(nil, 'ARTWORK')
	Probe.texture = texture
	Functions('A picture', texture, { 'SetVertexOffset', 'AddMaskTexture', 'RemoveMaskTexture', 'SetSpriteSheetCell', 'SetRotation',
		'SetGradient', 'SetMask', 'SetSVG', 'CreateAnimationGroup' })
	Functions('A frame', holder, { 'SetIsFrameBuffer', 'SetFlattensRenderLayers', 'SetAlphaGradient', 'RotateTextures', 'CreateLine',
		'CreateMaskTexture', 'SetOnUpdateMode', 'SetWindow', 'GetRegions' })
	Functions('The game', _G, { 'CreateWindow', 'GetScriptBucketThrottleLimits', 'Screenshot', 'GetFrameCPUUsage' })

	-- kinds of frame
	local can, cannot = {}, {}
	for _, kind in ipairs({ 'OffScreenFrame', 'ModelScene', 'PlayerModel', 'Model', 'UnitPositionFrame', 'FogOfWarFrame', 'QuestPOIFrame' }) do
		local frame, why = Make(kind)
		if frame then can[#can + 1] = kind else cannot[#cannot + 1] = kind .. ' (' .. tostring(why) .. ')' end
	end
	Note('checks', ('Frames that can be made: %s. That cannot: %s.'):format(#can > 0 and table.concat(can, ', ') or 'none',
		#cannot > 0 and table.concat(cannot, ', ') or 'none'))

	-- kinds of animation the game runs by itself
	if Has(texture, 'CreateAnimationGroup') then
		local ok, group = pcall(texture.CreateAnimationGroup, texture)
		local yes, no = {}, {}
		for _, kind in ipairs({ 'Alpha', 'Rotation', 'Scale', 'Translation', 'TextureCoordTranslation', 'FlipBook', 'VertexColor', 'Path' }) do
			local made = ok and Has(group, 'CreateAnimation') and pcall(group.CreateAnimation, group, kind)
			local list = made and yes or no
			list[#list + 1] = kind
		end
		Note('checks', ('Animations that can be made: %s. That cannot: %s.'):format(#yes > 0 and table.concat(yes, ', ') or 'none',
			#no > 0 and table.concat(no, ', ') or 'none'))
	end

	-- events
	local heard, unheard = {}, {}
	local ears = Probe.ears or CreateFrame('Frame')
	for _, event in ipairs({ 'WEATHER_CHANGED', 'DIEL_CYCLE_CHANGED', 'FOG_OF_WAR_UPDATED', 'MAP_EXPLORATION_UPDATED' }) do
		local list = pcall(ears.RegisterEvent, ears, event) and heard or unheard
		list[#list + 1] = event
	end
	-- (and what the game refuses an addon: it says whose call it was, and which)
	pcall(ears.RegisterEvent, ears, 'ADDON_ACTION_FORBIDDEN')
	pcall(ears.RegisterEvent, ears, 'ADDON_ACTION_BLOCKED')
	if not Probe.ears then
		Probe.ears = ears
		-- (from now until the next /reload, each of them is noted as it comes: the weather with what it is)
		ears:SetScript('OnEvent', function(_, event, ...)
			local stamp = type(date) == 'function' and date('%H:%M:%S') or ''
			if event == 'WEATHER_CHANGED' then
				Note('weather', ('%s %s: %s.'):format(stamp, Zone(), WeatherNow()))
			elseif event == 'ADDON_ACTION_FORBIDDEN' or event == 'ADDON_ACTION_BLOCKED' then
				local whose, call = ...
				Note('refused', ('%s The game refused %s a call: %s (%s).'):format(stamp, tostring(whose), tostring(call), event))
			else
				Note('events', ('%s %s %s'):format(stamp, event, tostring((...))))
			end
		end)
	end
	Note('checks', ('Events that can be listened for: %s. That cannot: %s. They are noted as they come, until you reload.')
		:format(#heard > 0 and table.concat(heard, ', ') or 'none', #unheard > 0 and table.concat(unheard, ', ') or 'none'))

	-- measuring
	local profiler = rawget(_G, 'C_AddOnProfiler')
	if type(profiler) == 'table' and type(profiler.MeasureCall) == 'function' then
		local ok, results = pcall(profiler.MeasureCall, function()
			local t = {}
			for i = 1, 1000 do t[i] = i end
		end)
		if ok and type(results) == 'table' then
			Note('checks', ('C_AddOnProfiler.MeasureCall works: filling a list of 1,000 took %s ms and %s bytes.')
				:format(tostring(results.elapsedMilliseconds), tostring(results.allocatedBytes)))
		else
			Note('checks', 'C_AddOnProfiler.MeasureCall did not work: ' .. Short(results))
		end
	else
		Note('checks', 'The client has no C_AddOnProfiler.MeasureCall.')
	end
	local limits = rawget(_G, 'GetScriptBucketThrottleLimits')
	if type(limits) == 'function' then
		local ok, got = pcall(limits)
		if ok and type(got) == 'table' then
			local all = {}
			for k, v in pairs(got) do all[#all + 1] = tostring(k):gsub('^luaScriptBucketThrottle', '') .. ' = ' .. tostring(v) end
			table.sort(all)
			Note('checks', 'Limits on the time addons are given: ' .. (#all > 0 and table.concat(all, ', ') or 'none said') .. '.')
		else
			Note('checks', 'GetScriptBucketThrottleLimits did not work: ' .. Short(got))
		end
	end
end

---------------------------------------------------------------------------
-- The panel: small trials to look at
local function Cell(panel, i, title, look)
	local cell = CreateFrame('Frame', nil, panel)
	cell:SetSize(CELL, CELL)
	cell:SetPoint('TOPLEFT', panel, 'TOPLEFT', GAP + (i - 1) * (CELL + GAP), -52)
	local back = cell:CreateTexture(nil, 'BACKGROUND')
	back:SetAllPoints(cell)
	back:SetColorTexture(0.22, 0.24, 0.28, 1)
	local name = panel:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
	name:SetPoint('BOTTOMLEFT', cell, 'TOPLEFT', 0, 4)
	name:SetText(i .. '  ' .. title)
	local under = panel:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
	under:SetPoint('TOPLEFT', cell, 'BOTTOMLEFT', 0, -6)
	under:SetWidth(CELL)
	under:SetJustifyH('LEFT')
	under:SetText(look)
	cell.title, cell.under, cell.look = title, under, look
	Probe.cells[i] = cell
	return cell
end
-- (a trial that could not be set up says so under its box, and in what is kept)
local function Trial(i, fn)
	local cell = Probe.cells[i]
	local ok, err = pcall(fn, cell)
	if ok and err == nil then
		Note('panel', ('Box %d, %s: set up. Look for: %s'):format(i, cell.title, cell.look))
	else
		local why = ok and tostring(err) or Short(err)       -- (what the trial said of itself, or the error)
		cell.under:SetText('|cffff6060Not set up:|r ' .. why)
		Note('panel', ('Box %d, %s: not set up: %s.'):format(i, cell.title, why))
	end
end

-- Calls made one by one, so that one the client lacks is named and the rest are still tried.
local function Calls(list)
	local failed = {}
	for _, call in ipairs(list) do
		local ok, err = pcall(call[2])
		if not ok then failed[#failed + 1] = call[1] .. ' (' .. Short(err) .. ')' end
	end
	if #failed > 0 then return 'these failed: ' .. table.concat(failed, '; ') end
end

local function Panel()
	Part('panel', true)
	if Probe.panel then
		Probe.panel:Show()
		Note('panel', 'The panel is shown again as it was set up.')
		return Probe.panel
	end
	local panel = CreateFrame('Frame', nil, UIParent)
	Probe.panel = panel
	panel:SetFrameStrata('DIALOG')
	panel:SetSize(GAP + 5 * (CELL + GAP), 52 + CELL + 64)
	panel:SetPoint('TOP', UIParent, 'TOP', 0, -60)
	local back = panel:CreateTexture(nil, 'BACKGROUND')
	back:SetAllPoints(panel)
	back:SetColorTexture(0.06, 0.06, 0.08, 0.96)
	local title = panel:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
	title:SetPoint('TOPLEFT', panel, 'TOPLEFT', GAP, -8)
	title:SetText('Globe (Thread) probe: is each box as the line under it says?')
	local close = CreateFrame('Button', nil, panel, 'UIPanelCloseButton')
	close:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', 0, 0)
	close:SetScript('OnClick', function() panel:Hide() end)

	Cell(panel, 1, 'Round mask', 'A clean round disc of map, its left half paler. Nothing outside the circle.')
	Cell(panel, 2, 'Moved by the game', 'Clouds sliding sideways without a jump, and a light pulsing.')
	Cell(panel, 3, 'Snapshot', 'Empty until you type /globe probe snapshot: then a small map picture with a gold square.')
	Cell(panel, 4, 'Model', 'Your character.')
	Cell(panel, 5, 'Model scene', 'Your character, seen from a camera of our own.')

	-- 1: a picture bent well past a circle, as a piece across the globe's edge would be, cut by a round
	-- mask; and a second picture cut by the same mask
	Trial(1, function(cell)
		local t = cell:CreateTexture(nil, 'ARTWORK')
		t:SetTexture(PROBE_ART .. 'world_0_1')
		t:SetAllPoints(cell)
		t:SetVertexOffset(1, -50, 40)
		t:SetVertexOffset(2, -20, -60)
		t:SetVertexOffset(3, 60, 20)
		t:SetVertexOffset(4, 30, -45)
		local pale = cell:CreateTexture(nil, 'ARTWORK', nil, 1)
		pale:SetColorTexture(1, 1, 1, 0.35)
		pale:SetPoint('TOPLEFT', cell, 'TOPLEFT', -40, 40)
		pale:SetPoint('BOTTOMRIGHT', cell, 'BOTTOM', 0, -40)
		local mask = cell:CreateMaskTexture()
		mask:SetTexture(ROUND_MASK, 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
		mask:SetSize(CELL - 20, CELL - 20)
		mask:SetPoint('CENTER', cell, 'CENTER', 0, 0)
		t:AddMaskTexture(mask)
		pale:AddMaskTexture(mask)
	end)

	-- 2: the game slides a picture's texture and fades another, with nothing done from here per frame
	Trial(2, function(cell)
		local t = cell:CreateTexture(nil, 'ARTWORK')
		local lamp = cell:CreateTexture(nil, 'OVERLAY')
		local slide, a, pulse, b
		return Calls({
			{ 'the clouds\' picture', function()
				t:SetTexture(PROBE_ART .. 'Fx\\clouds', 'REPEAT', 'REPEAT')
				t:SetAllPoints(cell)
				t:SetTexCoord(0, 0.25, 0, 1)
			end },
			{ 'bending it', function()                  -- (a little: the globe's pieces are)
				t:SetVertexOffset(1, 12, -12)
				t:SetVertexOffset(4, -12, 12)
			end },
			{ 'CreateAnimationGroup', function() slide = t:CreateAnimationGroup() end },
			{ 'CreateAnimation TextureCoordTranslation', function() a = slide:CreateAnimation('TextureCoordTranslation') end },
			{ 'its SetOffset', function() a:SetOffset(1, 0) end },
			{ 'its SetDuration', function() a:SetDuration(12) end },
			{ 'SetLooping REPEAT', function() slide:SetLooping('REPEAT') end },
			{ 'Play', function() slide:Play() end },
			{ 'the light\'s picture', function()
				lamp:SetTexture(PROBE_ART .. 'Fx\\lamp')
				lamp:SetBlendMode('ADD')
				lamp:SetVertexColor(1, 0.8, 0.4)
				lamp:SetSize(48, 48)
				lamp:SetPoint('TOPLEFT', cell, 'TOPLEFT', 4, -4)
			end },
			{ 'the light\'s CreateAnimationGroup', function() pulse = lamp:CreateAnimationGroup() end },
			{ 'CreateAnimation Alpha', function() b = pulse:CreateAnimation('Alpha') end },
			{ 'its SetFromAlpha', function() b:SetFromAlpha(1) end },
			{ 'its SetToAlpha', function() b:SetToAlpha(0.15) end },
			{ 'its SetDuration', function() b:SetDuration(0.9) end },
			{ 'SetLooping BOUNCE', function() pulse:SetLooping('BOUNCE') end },
			{ 'the light\'s Play', function() pulse:Play() end },
		})
	end)

	-- 3: a frame drawn out of sight, a snapshot of it taken, and that shown in a picture. The snapshot is
	-- taken only when asked for (/globe probe snapshot): the first run's was followed by the game's warning
	-- that the addon was refused something, and this way what it refuses is named (see 'refused').
	Trial(3, function(cell)
		local off, why = Make('OffScreenFrame')
		if not off then return 'an OffScreenFrame cannot be made: ' .. tostring(why) end
		off:SetSize(128, 128)
		local map = off:CreateTexture(nil, 'ARTWORK')
		map:SetTexture(PROBE_ART .. 'world_0_1')
		map:SetAllPoints(off)
		local square = off:CreateTexture(nil, 'OVERLAY')
		square:SetColorTexture(1, 0.82, 0, 1)
		square:SetSize(40, 40)
		square:SetPoint('CENTER', off, 'CENTER', 0, 0)
		off:Show()
		local t = cell:CreateTexture(nil, 'ARTWORK')
		t:SetAllPoints(cell)
		Probe.Snapshot = function()
			local ok, id = pcall(off.TakeSnapshot, off)
			if not (ok and id) then
				cell.under:SetText('|cffff6060No snapshot:|r ' .. Short(id))
				Note('panel', 'Box 3: TakeSnapshot gave ' .. Short(id) .. '.')
				return
			end
			local ok2, done = pcall(off.ApplySnapshot, off, t, id)
			local most = Has(off, 'GetMaxSnapshots') and select(2, pcall(off.GetMaxSnapshots, off)) or '?'
			Note('panel', ('Box 3: snapshot %s taken, put in a picture: %s (it keeps %s snapshots).'):format(tostring(id),
				ok2 and tostring(done) or Short(done), tostring(most)))
		end
	end)

	-- 4: one of the game's models, the plain way
	Trial(4, function(cell)
		local model, why = Make('PlayerModel')
		if not model then return 'a PlayerModel cannot be made: ' .. tostring(why) end
		model:SetParent(cell)
		model:SetAllPoints(cell)
		model:SetUnit('player')
		model:Show()
	end)

	-- 5: a scene with a camera and a light of our own, and where a point of it falls on the screen
	Trial(5, function(cell)
		local scene, why = Make('ModelScene')
		if not scene then return 'a ModelScene cannot be made: ' .. tostring(why) end
		scene:SetParent(cell)
		scene:SetAllPoints(cell)
		scene:Show()
		scene:SetCameraPosition(9, 0, 1.2)
		scene:SetCameraOrientationByYawPitchRoll(math.pi, 0, 0)
		scene:SetCameraFieldOfView(0.8)
		scene:SetCameraNearClip(0.1)
		scene:SetCameraFarClip(100)
		scene:SetLightDirection(0, 1, -0.6)
		local actor = scene:CreateActor()
		if not actor then return 'the scene gave no actor' end
		local shown = actor:SetModelByUnit('player')
		local function Where(when)
			local ok, x, y, depth = pcall(scene.Project3DPointTo2D, scene, 0, 0, 1)
			Note('panel', ('Box 5, %s: a point a yard over the model\'s feet falls at %s, %s on the screen (depth %s).')
				:format(when, ok and tostring(x) or Short(x), tostring(y), tostring(depth)))
		end
		Note('panel', ('Box 5: the model was set: %s.'):format(tostring(shown)))
		Where('at once')
		C_Timer.After(1.5, function() Where('once drawn') end)
	end)

	-- a screenshot of it, once the trials have had a moment
	C_Timer.After(2.5, function()
		local shot = rawget(_G, 'Screenshot')
		if panel:IsShown() and type(shot) == 'function' and pcall(shot) then
			Note('panel', 'A screenshot of the panel was taken (in the game\'s Screenshots folder).')
		end
	end)
	return panel
end

---------------------------------------------------------------------------
-- Other ways to draw the globe, on the globe itself
local function GlobeFrames()
	local window, view, canvas = ns.G.Frames()
	if not (window and window:IsShown() and view and canvas) then return nil end
	return view, canvas
end

-- Every picture of the globe cut by one round mask at the globe's edge (the ring round it is cut too:
-- this is only to see what masking costs and whether the edge is clean).
local function MaskAll(on)
	local _, _, canvas = ns.G.Frames()
	if Probe.masked then
		for _, region in ipairs(Probe.masked) do pcall(region.RemoveMaskTexture, region, Probe.round) end
		Probe.masked = nil
	end
	if not on then return end
	local mask = Probe.round or canvas:CreateMaskTexture()
	Probe.round = mask
	mask:SetTexture(ROUND_MASK, 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
	local look = ns.GlobeState().look
	local side = 2 * look.r * 4 / math.sqrt(15)           -- (the globe's edge as seen: Globe.lua's LIMB)
	mask:ClearAllPoints()
	mask:SetSize(side, side)
	mask:SetPoint('CENTER', canvas, 'CENTER', 0, 0)
	Probe.masked = {}
	for _, region in ipairs({ canvas:GetRegions() }) do
		if region ~= mask and Has(region, 'AddMaskTexture') and Has(region, 'GetObjectType') and region:GetObjectType() == 'Texture' then
			if pcall(region.AddMaskTexture, region, mask) then Probe.masked[#Probe.masked + 1] = region end
		end
	end
	return #Probe.masked
end

local WAYS = {
	buffer = { name = 'as one picture (a frame buffer)', Set = function(on)
		local view = ns.G.Frames and select(2, ns.G.Frames())
		view:SetIsFrameBuffer(on)
	end },
	flat = { name = 'with its layers flattened', Set = function(on)
		local view = select(2, ns.G.Frames())
		view:SetFlattensRenderLayers(on)
	end },
	mask = { name = 'with every picture cut by one round mask', Set = MaskAll },
	edge = { name = 'with the edge the old way (small pieces, no mask)', Set = function(on) ns.GlobeEdge(on) end },
}
-- one way on or off: true if it took, or nil and why not
local function Way(key, on)
	local ok, err = pcall(WAYS[key].Set, on)
	if not ok then return nil, Short(err) end
	Probe.on[key] = on or nil
	return true
end

local function Toggle(key)
	if not GlobeFrames() then
		ns.Print('Open the globe first (/globe), then type this again.')
		return
	end
	local on = not Probe.on[key]
	local ok, why = Way(key, on)
	if ok then
		Note('ways', ('The globe is %s drawn %s. Does it look the same? /globe probe %s again puts it back.')
			:format(on and 'now' or 'no longer', WAYS[key].name, key))
	else
		Note('ways', ('The globe cannot be drawn %s on this client: %s.'):format(WAYS[key].name, tostring(why)))
	end
end

-- Frames a second each way, a few seconds each, the globe left as it was at the end. As it is comes
-- between every two ways, so that a way that stays on after it is turned off would show.
--   At rest the globe is drawn once or twice a second, and what is timed is the game showing its pieces.
-- Turning (/globe probe turn) the probe holds Turn Left and Turn Right by turns, as the keys do, so the
-- globe is drawn at every frame over the same stretch each time: what is timed is our own work, and
-- each line says what a drawing cost and which part of it (Globe.lua's own count: G.Last). There the
-- edge is timed both ways: cut off by the round mask, as it is, and the old way.
local LASTS, SETTLES = 4, 1
local RESTING = { { name = 'as it is' }, { key = 'buffer' }, { name = 'as it is, in between' }, { key = 'mask' },
	{ name = 'as it is, in between' }, { key = 'flat' }, { name = 'as it is, again' } }
local TURNING = { { name = 'turning, as it is', turn = 'left' }, { name = 'turning back, as it is', turn = 'right' },
	{ key = 'edge', turn = 'left' }, { key = 'edge', turn = 'right' }, { name = 'turning, as it is, again', turn = 'left' } }
local function Timing(turning)
	if not GlobeFrames() then
		ns.Print('Open the globe first (/globe), then type this again.')
		return
	end
	if Probe.timing then return end
	local part = turning and 'turn' or 'fps'
	Part(part, true)
	for key in pairs(WAYS) do
		if Probe.on[key] then Way(key, false) end
	end
	if not Probe.counting then
		Probe.counting, Probe.drawings = true, 0
		ns.GlobeOn('paint', function() Probe.drawings = Probe.drawings + 1 end)
	end
	local steps = {}
	for i, step in ipairs(turning and TURNING or RESTING) do steps[i] = { name = step.name, key = step.key, turn = step.turn } end
	local driver = Probe.driver or CreateFrame('Frame')
	Probe.driver = driver
	local i, began, frames, counted, drawn, seen = 0, 0, 0, 0, nil, 0
	-- (what the drawings cost, added up: all of a drawing, the map, what is over it, the names, the marks;
	-- pieces; pieces cut in four for the first time)
	local cost = { 0, 0, 0, 0, 0, 0, 0, n = 0 }
	local function Next()
		local was = steps[i]
		if was then
			if was.turn then ns.GlobeKey(was.turn, false) end
			if was.key and was.took then Way(was.key, false) end
			if was.why then
				Note(part, ('  %s: cannot be done on this client (%s).'):format(WAYS[was.key].name, was.why))
			else
				local d = cost.n > 0 and cost.n or 1
				local fps = counted > 0 and frames / counted or 0
				Note(part, ('  %s%s: %.1f frames a second (%.1f ms a frame); the globe drawn %.1f times a second.')
					:format(was.key and turning and 'turning, ' or '', was.name or WAYS[was.key].name, fps, fps > 0 and 1000 / fps or 0,
						counted > 0 and (Probe.drawings - (drawn or Probe.drawings)) / counted or 0))
				if cost.n > 0 then
					Note(part, ('      A drawing: %d pieces, %.1f of them cut for the first time, %.1f ms (the map %.1f, what is over it %.1f, the names %.1f, the marks %.1f).')
						:format(cost[6] / d, cost[7] / d, cost[1] / d, cost[2] / d, cost[3] / d, cost[4] / d, cost[5] / d))
				end
			end
		end
		i = i + 1
		local step = steps[i]
		if not step then
			driver:SetScript('OnUpdate', nil)
			Probe.timing = nil
			Note(part, 'Done: the globe is drawn as it was. (With a cap on frames a second, or vertical sync, a faster way cannot show.)')
			return
		end
		began, frames, counted, drawn = GetTime(), 0, 0, nil
		for k = 1, 7 do cost[k] = 0 end
		cost.n = 0
		if step.key then
			local ok, why = Way(step.key, true)
			step.took, step.why = ok, why
			if not ok then return Next() end
		end
		if step.turn then ns.GlobeKey(step.turn, true) end
	end
	Probe.timing = true
	if turning then
		local ok, st = pcall(ns.GlobeState)
		local zoom = ok and type(st) == 'table' and st.look and st.rmin and st.look.r / st.rmin or 0
		Note(part, ('Timing the globe while it turns (zoom %.1fx), %d seconds each way, %d seconds in all. Leave it be until this says Done.')
			:format(zoom, LASTS, LASTS * #steps))
	else
		Note(part, ('Timing the globe each way, %d seconds each, about half a minute in all. Leave it be until this says Done.'):format(LASTS))
	end
	Next()
	driver:SetScript('OnUpdate', function(_, elapsed)
		local since = GetTime() - began
		if since >= SETTLES then
			drawn = drawn or Probe.drawings
			frames, counted = frames + 1, counted + elapsed
			-- (a drawing since the last look: its cost, as Globe.lua counted it)
			local last = ns.G.Last and ns.G.Last()
			if last and Probe.drawings ~= seen then
				cost[1], cost[2], cost[3] = cost[1] + (last.ms or 0), cost[2] + (last.mapMs or 0), cost[3] + (last.overMs or 0)
				cost[4], cost[5], cost[6] = cost[4] + (last.names or 0), cost[5] + (last.marksMs or 0), cost[6] + (last.drawn or 0)
				cost[7] = cost[7] + (last.cuts or 0) * 4
				cost.n = cost.n + 1
			end
		end
		seen = Probe.drawings
		if since >= LASTS then Next() end
	end)
	driver:Show()
end

-- A window outside the game's own, with a frame of ours in it.
local function Window()
	Part('window', true)
	local make = rawget(_G, 'CreateWindow')
	if type(make) ~= 'function' then
		Note('window', 'The client has no CreateWindow: no window outside the game\'s.')
		return
	end
	if Probe.window then
		Note('window', 'The probe\'s window was made already (close it with its own button).')
		return
	end
	local ok, window = pcall(make, false, false)
	if not (ok and window) then
		Note('window', 'CreateWindow gave no window: ' .. Short(window) .. '.')
		return
	end
	Probe.window = window
	local frame = CreateFrame('Frame', nil, UIParent)
	local back = frame:CreateTexture(nil, 'BACKGROUND')
	back:SetAllPoints(frame)
	back:SetColorTexture(0.06, 0.06, 0.08, 1)
	local text = frame:CreateFontString(nil, 'OVERLAY', 'GameFontNormalLarge')
	text:SetPoint('CENTER', frame, 'CENTER', 0, 20)
	text:SetText('Globe (Thread) probe: a window of its own.')
	local close = CreateFrame('Button', nil, frame, 'UIPanelButtonTemplate')
	close:SetSize(120, 24)
	close:SetPoint('CENTER', frame, 'CENTER', 0, -20)
	close:SetText('Close')
	close:SetScript('OnClick', function()
		pcall(window.Close, window)
		frame:Hide()
		Probe.window = nil
	end)
	local said = {}
	for _, call in ipairs({ { 'SetTitle', 'Globe (Thread) probe' }, { 'SetWindowSize', 480, 320 } }) do
		local did, err = pcall(window[call[1]] or error, window, call[2], call[3])
		said[#said + 1] = call[1] .. (did and ' worked' or ' failed (' .. Short(err) .. ')')
	end
	local moved, err = pcall(frame.SetWindow, frame, window)
	pcall(frame.SetAllPoints, frame, window)
	Note('window', ('A window was made. %s. Our frame moved into it: %s.'):format(table.concat(said, ', '),
		moved and 'yes' or 'no (' .. Short(err) .. ')'))
end

function ns.Probe(what)
	if what == 'fps' or what == 'turn' then
		Timing(what == 'turn')
	elseif WAYS[what] then
		Toggle(what)
	elseif what == 'window' then
		Window()
	elseif what == 'snapshot' then
		if not (Probe.panel and Probe.panel:IsShown()) then
			Checks()
			local ok, err = pcall(Panel)
			if not ok then Note('panel', 'The panel could not be made: ' .. Short(err) .. '.') end
		end
		if Probe.Snapshot then
			ns.Print('Taking a snapshot. If the game warns that the addon was blocked, choose Ignore: what it refused is noted.')
			Probe.Snapshot()
		else
			ns.Print('No snapshot can be tried on this client (see box 3).')
		end
	elseif what == 'off' then
		if Probe.panel then Probe.panel:Hide() end
		for key in pairs(WAYS) do
			if Probe.on[key] then Way(key, false) end
		end
		ns.Print('The probe\'s panel is away and the globe is drawn as it was.')
	else
		Checks()
		local ok, err = pcall(Panel)
		if not ok then Note('panel', 'The panel could not be made: ' .. Short(err) .. '.') end
		ns.Print('Next, with the globe open: /globe probe turn. What was found is kept when you /reload or log out.')
	end
end
