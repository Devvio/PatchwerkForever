# Patchwerk Forever: Globe (Thread)

**Patchwerk was told the world is round. Patchwerk checked.**

---

The world of **World of Warcraft: Forever** on a globe you can spin and zoom, painted like the world map on parchment, with everything the world map shows on it: your route, your quests, flight points, boats, towns, your group, fog over the land you have not discovered, and the pins of other addons. It can stand in for the world map: **The Map Key Opens The Globe** gives it the map key.

One of Patchwerk Forever's own tools (the **Thread** track). **It needs Patchwerk Forever**, the small base addon that holds the options. With **Routes (Thread)** it shows your route, the boats and zeppelins and the recorded nodes; **Tracker (Thread)**'s list stays where you keep it, behind the globe's window. Neither is needed.

## How it is drawn

An addon cannot make a 3D shape, but it can move the four corners of a picture anywhere on the screen. The globe is a ball of small pictures, stretched between where their corners are seen as the globe turns.

The world on it is painted by this addon's own tools from the game's terrain: each zone in a tint of its own, gentle hills, an inked coastline with ripple lines out to sea, zone borders, and old paper over everything, in one picture of the whole sphere. On the open sea, a compass rose, sea serpents and ships in ink, and the Maelstrom turning at the middle of the Great Sea. Over it all, the lines of a sea chart: parallels and meridians, the equator dashed, and rhumb lines fanning out from the compass rose across the open sea (**Chart Lines**); and off every coast a second set of ripples that breathes slowly in and out. Over it all lies the wear of an old globe: stains, foxing, rubbed patches, and closer to, hairline cracks and the seams between its strips of paper (**Aged Paper** turns that off). Round the ball, a brass ring with the four points of the compass on it. As you zoom in, each continent in finer detail fades in over it (about 8 yards a pixel), and closer still the minimap's pictures of the ground; those are the game's own, asked of it by number. **Map Style** can show only the minimap's pictures instead. Pieces on the far side are hidden; each is shaded by how it faces a light.

The game's continents are separate maps with no sea between them, so where each sits on the globe is chosen: Kalimdor to the west, the Eastern Kingdoms to the east, Zephra's Isle in the southern sea between them. The seas are named as on the game's world map.

## Using it

Open it with `/globe`, its key binding, or your map key (**The Map Key Opens The Globe**). The first time, a small panel says the five things that work it and ticks each as you do it; **Tools > How To Use The Globe** brings it back.

- Drag to turn it; it carries on a little after you let go. The mouse wheel zooms toward the pointer, and a double-click zooms in on a spot.
- Point at a zone and it is outlined, its name and levels at the top; zoomed in, the smaller place under the pointer is named under it. Click a zone and the globe turns and zooms to fit it. A right-click steps back out: to the whole continent, then the whole globe.
- Point at anything for its name, what it is, how far it is from you and which way (**520 yards south-west**), and what a click does. With keys or a gamepad, the middle of the picture points, and the line names your key or button instead.
- **Go To** has what you want most at the top: where you are, your next stop, the inn of your hearthstone and Find A Place, then the last five places you went to, your saved views, and the zones by continent, yours first, each with its levels in the color they have for you. Under those are **All Maps**, the whole globe, and the game's world map. All Maps is every flat map there is in one list: the last five you looked at, the houses with a name near you, the dungeons by level, those in parts with their parts, then the raids, the cities, your own side's first, and the battlegrounds.
- **Show** says what is on the globe. Four looks set it with one click: **Questing**, **Exploring**, **Traveling** and **Clean Map**. What you had chosen yourself is kept as **My Own Choice**. Under the looks is every single thing, in short groups.

### Finding a place

- **Find A Place** (in Go To, and a key) is a box to type in. It finds zones, towns, camps and landmarks, your quests, dungeons and raids, and the flight points of your side; with **QuestieDB** installed also who offers what: type **innkeeper**, **trainer**, **repair**, **bank** or any trade for the nearest of your side. Each is listed with what it is and how far. A slip in the spelling is forgiven. Up and Down choose, Enter or a click turns the globe there, with a ring there for a while. Before you type, it lists what you found last and the nearest innkeeper, repairs and class trainer.
- **Saved Views** (in Go To, and keys): four views to come back to, kept for every character, each listed by the zone it is of.
- **Where I Am** glides it to your place, an arrow turned the way you face.
- With **Routes (Thread)** and QuestieDB, Shift-click a zone for the window of its quests, or press Routes' **Zone Quests** key for the zone pointed at.

### What you see

- Zoomed right out, the whole globe is in view inside its brass ring. Zooming in, the ball grows to fill the window and the ring slides out of it.
- The continents' names show when the whole globe is in view, and the zones' names as you zoom in (**Names**). **Name Style** sets them off with a thin outline, with a shadow only, or on a soft dark plate.
- Zoomed in, the minimap's pictures of the ground fade in over the parchment, in their true colors. They are drawn where there is land and fade out to the parchment sea a little way off the coast.
- Your coordinates, and those of the place under the pointer, are at the lower edge of the picture (**Coordinates**).
- A glide takes as long as its way: a third of a second to the next mark, a second across the world. One to somewhere far off pulls back on its way, so you see where it goes, and dives in again. Turn or zoom at any moment and it stops for you.

### Tools

- **Tools**: Measure, Take A Photo, the Explorer's Ledger, and sharing with your group.
- **What The Marks Mean** (Tools): the signs in the picture now, each as it is drawn, with what it means and how many there are. Press one and all of them are ringed on the map. It goes with the map that is up, so it is short, and it has the arrows at the picture's edge and the names with a question mark too.
- **Measure**: Alt-drag from one place to another (or pick Measure in Tools and drag), on the globe or on any map in it, and a pair of brass dividers is stretched between them; by keys or a gamepad pick Measure, press at the first place, go to the second and press again. It tells how far it is in yards, which way, and how long that takes on foot and riding (in a dungeon or a building on foot only). The way is straight: roads, hills and water are not counted. Click the dividers to take them away.

### The window

- Drag the window's corner to size it. **Full Screen** fills the screen.
- **Escape** closes one thing at a time: what you opened over the globe last (a list, a place's card, Find A Place, the quest log, the ledger, a measure), and the globe itself when nothing is open. The mouse's back button (the fourth) over the globe does the same, and where nothing is open it steps back out.
- **What the globe answers** ("No map pin can be set there", "It is in My Route") is written on a dark plate low in the picture for as long as it takes to read, and in the chat. With the pointer on it, it waits; a click puts it away. The last twelve are under Tools, What Was Said.
- **Undo** takes back the last thing you did: the map pin set, moved or removed; a stop added to My Route, removed or moved; a saved view replaced; a jump (Where I Am, The Whole Globe, Go To, a place found). It is a button beside the message that says what was done, `Ctrl-Z` over the globe, a key of its own in Key Bindings, a line in Tools, and with a gamepad the first line of the globe's menu for a minute after. Again for the one before, up to twelve.
- The buttons are in three groups: where you are and where you go (**Where I Am**, **Go To**, **Route**, **Quest Log**) at the upper left; what is on the globe and what you can do with it (**Show**, **Tools**), and the window itself (**World Map**, **Full Screen**), at the upper right. Point at one for what it does and the key it is bound to. In a small window Show and Tools move to the lower right.
- **Text Size** and **Mark Size** make the words and the marks on the globe larger or smaller; **Bolder Text** (on as it comes) writes the words on the panels, in the quest log and on the buttons a little heavier. What is said of a thing you point at grows with Text Size too, and lies beside that thing, never over it.
- **Fade While Moving** (off as it comes) lets the world show through the window while your character moves. The **Show The Globe While Held** key opens it while held and closes it when let go.
- The options (`/globe config`, or Show → All Settings) are on four pages. The first has what you may want every day: how it opens, sizes, the gamepad, Reduce Motion. The others are **What Is Shown**, **The Map** and **Light And Table**. With a gamepad or keys, **All Settings** in Show and **Settings** in The Globe's Menu are lists beside the globe with all four pages: a press turns a setting on or off, left and right change a size or a choice while you see the globe change, and a press puts that back as it came. What each does is told beside its line.

### Commands

- `/globe` opens or closes it; `/globe me` opens it turned to where you are; `/globe full` fills the screen with it, or goes back to a window; `/globe levels` colors the zones by level, or stops; `/globe quests` opens or closes the quest log; `/globe find` finds a place; `/globe photo` takes a photo; `/globe ledger` opens the Explorer's Ledger; `/globe shared` turns it to a view someone in your group shared.
- For testing, `/globe stats on` shows numbers under it (`/globe stats off` puts them away): how many pieces are drawn and how long that takes, part by part: the map, what is laid over it (fog, wash, clouds, the night), the names, and the marks. `/globe stats` says them in chat.

## The furniture of a chart

- **Curved Names**: the continents' and the seas' names are written along the curve of the globe, letter by letter, as on a painted globe.
- **What Is Here**: click the zone's scroll (or Tools > What Is Here) for one list of what the zone has for you: whether its levels suit you, quests to hand in and still to do, how many there are to pick up (with QuestieDB), its flight points and which are not yours yet, dungeons and raids, the parts you have not discovered, and friends who are there. A click on a line goes there, or shows more of it. Left open, it follows the globe from zone to zone.
- **Ways From Here** (in Go To, and the last line of What Is Here for the zone you are in): one list of every way to get about from where you stand: your hearthstone and when it is ready, the nearest flight point you know with the places it flies to and how long each takes, the docks, zeppelin towers and trams of your continent with where they go, and the nearest flight points still to find. A click on a line shows the place on the globe. The flight times and the ships need Routes (Thread).
- **Zones For Your Level**: zoomed out from the zones, the same list is the zones that suit your level, the best first: by how well their levels fit, the quests there are to pick up (with QuestieDB) and those you have there, and your own continent before the rest. A click goes there. Go To has them too.
- **Zone Scroll**: once a zone or a continent fills the picture, an ink frame in its upper left corner holds its name, its levels, how much of it you have discovered, and an arrow to the north. With **Spoken Places** installed, the place's lore too: its first lines in the frame, the whole of it when you point at the frame, and **Read Aloud** where Spoken has a voice for it. The lore is Spoken Places' own (from warcraft.wiki.gg, CC BY-SA 4.0), read from it while it is installed; none of it is in this addon.
- **Scale Bar**: a checkered bar at the lower left, as long as a round number of yards, with how long that takes on foot. Not while the whole globe is in view.
- **Clock On The Ring**: a small brass dial at the top of the ring, its hand at the game's time. Point at it for the time, whether the game has it as day or night, and the weather where you are.

## Land you have not discovered

Land you have not been to lies under a thin fog, where the world map leaves it blank. The painted map shows through it, and **Fog Opacity** sets how much the fog hides. Zoomed in to the ground, the minimap's pictures come in only over land you have discovered; the rest stays the painted map under its fog. The fog clears as you discover the land, while the window is open too. **Fog Of War** turns all of this off and shows everything. It is for the parchment style; the minimap's pictures are not covered.

## Zones colored by level

**Zones Colored By Level** (off as it comes) lays a thin wash of color over each zone, to say how its levels stand to yours. The colors are the ones the levels by a zone's name are written in: gray for a zone far below you, green for one below, yellow for one at your level, orange for one above and red for one far above. While it shows, a small key says which is which: between the two scenes at the board's left, or in the lower left corner of the picture where the board is not shown. Drag it to move it, and right-click it to put it back.

- The Show menu turns it on and off (**Zones Colored By Level**), and so do `/globe levels` and a key binding.
- The levels are asked of the game a few zones at a time while the globe is open, so the washes come in over the first second or two. They are worked out again when you gain a level.
- A zone the game gives no levels for has no wash. Neither have Orgrimmar, Thunder Bluff, Darnassus, Stormwind City, the Gates of Ahn'Qiraj, Gillijim's Isle and Gilneas: the game's map has no pictures of them for the globe to take their shape from.
- **Colors: For Color Blindness** (the options' page The Map) swaps the five colors, in the wash, its key and by a zone's name, for magenta, orange, yellow, teal and blue, which are told apart without red and green, and the night's quest lights for four that are too. Everything else on the globe is told by its shape as well: a flight point you have not found is a dark disc with a pale rim, a pin you are not being led to is hollow, and whoever is dead has a cross through them.
- It lies over the parchment and the minimap's pictures alike, and under the marks and the names. It fades out as you zoom in toward the ground, and it is not drawn on a city's or battleground's own map.

## Cities and battlegrounds

A city has a map of its own, and so has a battleground. The globe shows it flat in its window, with the same marks on it.

- It opens when you open the globe, or press **Where I Am**, while you are in a city or a battleground (**City Maps** turns that off), from **Go To**, or by a click on a city that already fills the picture.
- **Closer**: the wheel zooms in about the pointer, up to four times, and a drag moves the map; keys, sticks and the **+** and **-** buttons do the same. Closer in, it goes with you as you walk until you move it yourself, and **Where I Am** has it go with you again.
- **Its quarters**: closer in, their names are written on a city's map (Valley of Strength, The Drag), and a press on one goes closer to it. The scroll says the one you are in, the plate at the foot the one you point at, and **Find A Place** has them all. The game tells an addon only the name of where you stand, so the globe learns most of them as you walk through a city, once for all your characters, the globe open or not; Thunder Bluff's and Darnassus's it knows from the start.
- **What Is Here**, in a city: bank, auction house, mailbox, inn, flight master and stables, the nearest first; the trainers, your own class's first; the shops by what they sell; and your quests there. A line goes to it on the map, pressed again to the next nearest. They are marked on the map too, trainers and shops from closer in. With QuestieDB all are there at once; without it, everyone you have dealt with is, from the first time you open a bank, a mailbox, a trainer's list or a shop. A town's page has them as well.
- **Ways Out**, in the same list: the city's gates and which zone each leads to, a portal of its own (Darnassus's), and with Routes (Thread) the boats, zeppelins, the tram and the lifts, with how long one waits. The gates are those the game's own map tells of, and each one you have gone out by, remembered for all your characters.
- **Two looks**: on parchment, a city's map is the game's painted one. With **Minimap Pictures** (Map Style) it is the city seen from above, its ground and its houses where they stand, and you can go twice as close.
- A right-click, Step Out, zooming out from the whole of it or the **Globe** button goes back to the globe, turned to that place.
- A battleground's map shows you and your group, its places and its flags.
- **Before you go in**: a battleground's map can be opened from anywhere, from **Go To**. From outside, What Is Here has what it is about, how many a side and from which level, whether you are signed up and how long you have waited, and the nearest battlemasters, one a city (with QuestieDB, or those you have talked to). Its map has the places it had when you were last in it.
- **Whose is it**: each place of a battleground has its name, and a sign that says whose it is by its shape as well as its color: a blue shield for the Alliance, a red diamond for the Horde, a grey round for nobody. While a side is taking it, that side's sign has an empty middle. What Is Here has them all by side, those being taken first, then your own; press one and the way there is shown.
- **Who has the flag**: whoever carries a flag is named on the map where the game shows the flag, and in What Is Here with how far and which way. One of your own side can be walked to: the way follows them as they run. One of the other side is named, and is out of sight unless the game itself shows where they are.
- **When it turns**: a place that is being taken has the time beside its name until it is held, on the map and in What Is Here. The globe counts from when the place was assaulted, whether it is open or not. How long it takes is what the game says, or how long the last one took; before you have seen one through it is a minute in Arathi Basin and five in Alterac Valley. A place that was being taken when you came in has no time.
- **The score**: the scroll of the battleground you are in has both sides' points, yours first, and how long it has gone on. What Is Here has them at the top, by name, and while points are counted up to a number, who wins and in about how long, as fast as the points came in the last minute.

## Dungeons and the insides of buildings

This game has no maps of dungeons, but it has a minimap picture of every room of every dungeon and building. The globe puts them together into a map: of a dungeon or a raid, and of the inside of an inn, a mine, a keep or any other building out in the world, drawn over the ground it stands on.

- It opens when you open the globe, or press **Where I Am**, while you are in a dungeon or inside a building (**Dungeon And Building Maps** turns that off). In a dungeon it is the first thing you see; the **Globe** button is one click away.
- Where the game gives your position in a dungeon, a large dungeon's map opens around you and keeps you in its middle as you walk. Drag it and it stays where you put it; **Where I Am** takes it back to you. A small dungeon is shown whole, and follows you once you zoom in.
- Where the game gives no position, the map opens on the dungeon's middle and says so under the dungeon's name.
- With **Map Style** set to Parchment, a dungeon's rooms are drawn in brown ink on paper, the ground around them a faint wash; with Minimap Pictures, in the minimap's own colors over darker ground. A dungeon under the open sky (Zul'Farrak, Zul'Gurub) keeps its ground strong, as it is the dungeon. A building's map is drawn the same way: the house it is of is clear, and the ground round it and the other houses are lighter (darker, with Minimap Pictures).
- The scroll in the corner has its name, its levels (the group finder's where the game has them, else the old world's, said as "about") and north; the scale bar and how far the pointer is from you work here too.
- **Go To** lists the dungeons and raids. A click on a dungeon's entrance on the globe opens its map too.
- **Towns by name**: with a zone in the picture its towns, camps and landmarks are named on the land, towns first and in larger letters, the larger places before the smaller; closer in come the farms and the camps between them. (Part of **Names On The Globe**.)
- **What is over there**: with a zone in the picture, the zones across its edges are pointed to from there, with their names and their levels in the color those have for you. Press one and the globe goes to that zone and fits it.
- **Zone to zone**: Ctrl with an arrow key goes to the zone that borders this one on that side, and again to the next. **The Zones Around** (the last line of What Is Here, or up on a gamepad's D-pad) lists them with their levels and which way each lies, and the list goes along to the one you choose.
- **A place's own page**: press a town's dot, or the name of any place on the land, for a list of what is there: the way there, a look from close by, its flight point, dungeons, your quests to hand in and still to do there, the quests to pick up and who works there (with QuestieDB). Each line goes to what it names. The card of a place gone to by name has it as **What Is There**.
- **Closer still**: zoom in on once the globe is as close as it goes, and you see the ground itself from closer, anywhere there is land, with every house on it. Drag it, press a house for its map, open What Is Here for the zone; zoom out and it is the globe again.
- **Towns have houses:** on parchment, the buildings of a town come up in ink as you zoom in, where they stand and as large as they are.
- **It walks with you**: with you in the middle of the globe, the land from close up keeps you in its middle as you walk, in and out of houses: step into one and its map is up, step out and it is the ground again. **Where I Am** is lit meanwhile. Drag the map and it stays where you put it; **Where I Am** brings it back to you, and pressed once more goes to the globe.
- **Who works where** (with QuestieDB): close in, each house somebody of your side works in has a sign: a tankard for an inn, an anvil for a smith, a book for a trainer, coins for a bank, a gavel for an auction house, a horseshoe for stables, a bag for a shop. Point at one for who that is, press it for the house's map. Those who sell in the open have theirs too. (**Places** in Show turns them off.)
- **Ways in**: caves, mines, barrows, crypts and towers have a sign at their mouth, from about where a zone fills the picture; point at it for its name, press it for its map. Where you walk in or out of a building yourself, the globe remembers the way in, and has it on that building's map from then on.
- Zoom in on a building once the globe is as close as it goes, and the globe opens out into its rooms: as large as the globe had it, in the same place. Zoomed all the way out, or closed, the globe takes over just as smoothly.
- Drag the map to move it. The mouse wheel zooms on what is under the pointer; the zoom keys and a gamepad work as on the globe.
- A right-click, Step Out, the **Globe** button, or zooming out past all there is to see goes back to the globe.
- **Its parts**: the Scarlet Monastery opens with its four wings named (Graveyard, Library, Armory, Cathedral), Dire Maul with its three. Click one, or its rooms, and the map goes to it; **Back** (or a right-click) shows the whole again. Where the game says where you are, it opens in your part.
- **The way in** is marked with a door, by name where there is more than one (Stratholme's main gate and service entrance, Gnomeregan's train depot). Where the game does not give your place, **Where I Am** goes to the way in, and pressed again shows the whole.
- **I Am Here**: the game does not give your place in most dungeons, but it has a name for the room you are in. Press I Am Here (under the scroll, or in Tools), then that room on the map: from then on the map knows it by its name, marks it, opens round it, and goes with you from one such room to the next. Undo takes it back. Where the game does give your place, rooms are learned as you walk with the map open.
- **Rooms by name**: every room the map has learned has its name on it, in the dungeon or looked at from outside. Press one to go closer, to say it is somewhere else, or to take it off.
- **Where you have been**: in a dungeon, the rooms you have not been in yet are drawn lighter (darker with Minimap Pictures), whether the globe was open or not as you walked. It is for this visit: another dungeon, or half an hour away, starts over; so does Start Over in Tools. It needs your place, from the game or from I Am Here, and goes with Fog Of War.
- **Your own marks**: press a room (a click, Enter, or the gamepad's first button at the cross) and put a boss, a chest, a note or a place to meet there. A boss takes the name of your target, or one you write; with a gamepad the letters are pressed. The marks are there on every visit, for all your characters; press one to name it anew, move it or take it off. The map marks no boss by itself that you have not put there or seen fall.
- **What Is Here** (a press on the scroll, or its key) in a dungeon: its levels and what they mean for you, your quests for it with how far they are, those still to be picked up (with QuestieDB; press for the list, and one shows its giver on the globe), and all that is marked on the map. Point at a quest for what is left and who has it. The map moves over to make room for the list.
- **Which dungeon now** (Go To, Dungeons For Your Level; also under the zones for your level): every dungeon and raid with its levels, those your level is right for and those you have quests for first, then those for later and those behind you. Point at one for how many quests there are, which of its parts suit you, whether you are saved to it and how far its door is. A press opens its map.
- **Its door**: What Is Here has the way to the dungeon's door, and so have the door mark on its map and Tools: the globe turns to it with its card, and Take Me There leads you. Its Map, on that card, goes back to the dungeon's map. Doors the game's own journal does not give are taken from QuestieDB.
- **Your group**: on every flat map, of a dungeon, a building, a city or a battleground, your party is marked by name in their class's color, and whoever is down is said to be dead (in a raid the names are your own party's and those of the dead; point at the others). What Is Here in a dungeon lists them, the dead first, with how far and which way; for one the game gives no place it says what else is known: within 40 yards, near you, in another zone, offline.
- **Pings**: Alt-click on any map pings that place for your group, in a dungeon and on a battleground too; so do Ping It For Your Group, where a room is pressed, and Ping A Place in the Group menu, for keys and a gamepad. Those with the globe see it on the same map. With another map up, or the globe closed, a line says where it was, and Show The Last Ping in the Group menu opens that map on it.
- **Your marks, shared**: Share With Your Group, on a mark of yours, sends it to those with the globe; Share My Marks Here in the Group menu sends all you have put on that map. They have them on the same map with your name, and can keep them as their own or take them off. What is not kept goes when they leave the group.
- **That way**: in a dungeon, press a boss, a chest, a mark, the way out or a room, then Show Me The Way; press one of your group, or a mark on a battleground's map, and it is done at once. The place is ringed, a dashed line runs to it from you with how far it is and which way, and while it is out of the picture an arrow at the edge points to it. One of your group is followed as they walk. The line is straight and knows no walls. It goes when you are there, or when the same is pressed again. Those of your party out of the picture have an arrow too. Where the game does not give your place, the ring is there without the line.
- **Bosses**: What Is Here lists a dungeon's bosses, and the map marks those with a known place. They come from the game's own dungeon journal where it has one, from what you are saved to, from those you have seen fall, and from those you mark yourself. Where one falls is remembered, by your spot or by the name of the room, and it is marked there on your next visit; press it to put it right or to forget it. A fallen one is crossed out for as long as your visit lasts, or while you are saved to it. Press one that has no place yet, then the map where it stands.
- **Next door**: on a building's map the houses round it are drawn lighter, named where the globe knows what they are. Point at one and it lights up; press it and the map is of that house. By keys and gamepad each house is a mark to step to.
- **What a house is**: the scroll of a building's map has the name the game says when you are inside ("Lion's Pride Inn"), kept once you have heard it. Any other house is called by who works in it (Inn, Bank, Smithy, Mage Trainer's House), and What Is Here lists your quests in it and those who work there, each marked on the map. That needs QuestieDB; without it such a house goes by the place it is in.
- **The floor you are on**: a building's map opens on it, and goes with you, where your place says which it is: most rooms lie over no other. It has your arrow beside its number then. Where floors lie over each other you are taken to be on the one you were on, without the arrow; where nothing is known all floors are shown. A floor you pick stays until the globe is closed.
- **Floors**: the numbers under the **Globe** button, the highest at the top. Press one and that floor is drawn over the others, which go faint; **All** has them all alike, the higher over the lower. Also with the wheel and Ctrl, Ctrl with the up and down arrows, or up on a gamepad's D-pad. The game does not say which floor you are on.
- Out in the world, the route, quests and other marks are drawn on it as on the globe. Inside a dungeon, you and your group are drawn where the game says where you are, which many game clients do not.
- No route is drawn inside a dungeon: Routes (Thread) has map data for the open world only.

## What is marked

Point at a mark for its name and what a click does. Marks on the far side of the globe are hidden, and where they crowd the more important one is kept, with a small +2 beside it for those under it: point at it and they open round it. Each kind has a setting of its own, and the **Show** menu has them all.

- **Your route** (with Routes (Thread)): the trail it leads you along, in its own colors. A flight is a dashed arc, a boat or zeppelin a dashed line across the sea. My Route's stops are numbered; click one for Go Here First, Move Earlier, Move Later and Remove From My Route.
- **Your quests**: a numbered mark where each quest's next objective is, a question mark where it is handed in. Click one and the route goes there first; click it again to go back to your main route. Quests on offer in the zone at the middle show an exclamation mark, and the steps of the guide you run are numbered.
- **Quest areas** (with QuestieDB): zoomed in to a zone, a line is drawn round the area where each objective of your quests is done. An objective found in several places has an area for each. The quest you have selected is shaded in gold; the others are a blue line with the number on the quest's mark in it, so a full log does not cover the land (with only a few, and none selected, they are shaded blue too). Point at an area and all of that quest's areas light up, with its name and objective, and the names of other quests that lie there as well. Click it to open the quest's details in the quest log; where several lie over each other, you are asked which. **Quest Areas** turns them off, and **Quest Areas For** chooses whose are shown: All Quests, Tracked Quests, or Selected Quest.
- **How to get there**: a click on a place opens its card beside it: what it is, how far, how long on foot, riding, and by flight where Routes (Thread) knows the flights and flying is quicker. **Take Me There** sets your map pin there and leads you to it, **Add To Route** puts it at the end of My Route, and **Share** pings it for your group or links it in chat. It opens for the ground of a zone that fills the picture, for a mark that has nothing else to do on a click (a flight point, a dock, an inn, a rare), for the map pin, and for a place gone to by name. With keys or a gamepad, the press that opened it takes you there when made again, and Step Out closes it.
- **The map pin**: Ctrl-click sets it, as on the game's map. A click on it opens its card, a Ctrl-click clears it, a Shift-click links it in chat.
- **Flight points** of your side (a dark disc with a pale rim where not yet discovered), **boats and zeppelins** with what they go to and the wait, the **Deeprun Tram** between Stormwind and Ironforge, the **lifts** Routes (Thread) knows (the Great Lift, Freewind Post, Thunder Bluff), and the **herb and ore nodes** Routes (Thread) has recorded.
- **Places**: towns, landmarks, and dungeon and raid entrances as you zoom in to a zone; the place a city guard points you to; while you are dead, your corpse and the spirit healer.
- **Your group**: the members of your party or raid, each in the color of their class.
- **Guild members** and **friends** (**Guild Members** and **Friends**, both off as they come): one mark for each zone some of them are in, by the zone's name, with how many. Point at it for who they are, the guild's and the friends listed apart, each name in the color of its class where the game says it, with the level. Click it and the globe turns and fits that zone. Only those online in this game are counted, never yourself, and a guild member who is also a friend is counted once. Battle.net friends are counted while they play this game. The game says which zone or town each is in and no more, so the mark is for the zone, not a spot in it; someone in a place the globe finds no zone for is left out. While the globe is open the lists are asked for again every 15 seconds, and the marks follow.
- **Rares and treasures**: the rare creatures, treasures and events the game marks on the minimap while they are near you.
- **The flight network** (with Routes (Thread)): at continent zoom, a smooth arc in ink joins each two flight points of your side that have a flight between them: dashed where you know both, dotted where you do not. Point at a flight point and its flights are picked out.
- **Ships under way** (with Routes (Thread)): a small ink ship or zeppelin sails each boat's and zeppelin's way. The game does not say where its ships are: each is where it might be by the times Routes knows, and, once you have seen one leave, by that.
- **Your hearthstone**: a hearth at the place your hearthstone is set to, with whether it is ready. The game names the place only, so the mark is at its middle.
- **The weather** (**The Weather**): while it rains, snows or a sandstorm blows where you are, a small mark over your place shows it; point at it for how hard. Under a roof, where the game stops saying that it rains, the mark stays for a while.
- **The weather in other zones**: the game tells the weather only where you stand, so each zone's weather is kept as it was last seen: by you as you pass through, or by a player in your group or guild who has the globe. A zone with weather has a mark under its name, fainter as it gets older; point at it for who saw it and how long ago. After half an hour it is forgotten. **Share The Weather** turns off the telling and the taking. Reports from players who use the addon Forever Weather Forecast are marked too.
- **Storms** (**Animate The Weather**): every zone with weather has a storm over it. Clouds float over the zone with their shadow on the land, rain falls from them, snow drifts down or sand blows across, and heavy rain has lightning. Zoomed in, the cloud thins to a haze so the map stays readable. **Reduce Motion** holds the clouds still. `/globe storm rain` (or `snow`, `sand`, `other`; add `light`) puts a test storm over the zone in the middle of the globe to look at, and `/globe storm off` takes it away.
- **Places to discover**: zoomed in to a zone, a faded question mark on each part of it you have not discovered yet, by the name of its largest place. The names of such places are gray on the land, with a question mark after them, and What Is Here lists them: a click goes there.
- **Other addons' pins**: the pins other addons put on the world map through the pin library they share (HereBeDragons), such as quest helpers, guides and rare finders, with their own picture, tooltip and click. An addon that draws on the world map in a way of its own is not seen by the globe.

The **Route** button lists what the route can follow, adds the map pin to My Route, and opens My Route's editor. A quest clicked in Tracker (Thread)'s list turns the globe to it.

## Travel

- **Dock Board**: standing at a dock or a zeppelin tower, a brass plate in the picture says where the ship goes, how long the ride is and when the next one leaves. It is a guess until you have seen one leave; after that it is learned, and the ships on the globe sail by it too. The plate lies between the two scenes at the board's right, or in the upper right corner of the picture where the board is not shown. Drag it to move it, and right-click it to put it back.
- **A journey under way**: on a flight, a boat or a zeppelin, the journey is drawn as on an adventurer's map: a bold red line grows behind you as you go, red dashes march on ahead to where you are going, your gryphon, boat or zeppelin rides on it, and the globe follows you (unless you turned it yourself a moment ago). The picture says where you are going and how long is left. A flight's time is kept once you have flown it, so the next one that way is right.
- **Open At Flight Masters** (off as it comes): speaking to a flight master opens the globe beside the game's flight map, turned to your continent, the flight points you can fly to lit. Click one for its way and cost; click it again to fly there. It closes with the flight map.

## Your story

Kept for each character from the time this version is installed:

- **Deaths And Levels** (off as it comes): a small ink cross where you died, a gold number where you gained each level. Point at one for when.
- **Where You Have Walked** (off as it comes): faint pencil stipple over the ground you have been over, darker where you go often, as you zoom in to a zone.
- **Explorer's Ledger** (Tools): how much of each continent you have discovered and the zones wholly discovered, the flights taken, deaths, levels and the ground walked.

## With your group

While you are in a party or raid there is a **Group** button beside Quest Log (and **Your Group** in Tools). It lists everyone with how far away they are and in which zone, the nearest first, and a click turns the globe there. A member whose place the game does not give (inside a dungeon) is listed without one. In a party, whoever is out of the picture has an arrow at its edge, in their class's color, with how far; click it to go there.

The Group menu also has these. Only players with the globe see them: they go by addon messages to your party or raid.

- **Ping A Place**, then click on the globe (or Alt-click at any time; with keys or a gamepad it pings the middle of the picture): rings spread there on the globes of your group, in your class's color, with a line in chat, and an arrow for whoever has that place out of view (**Pings From Your Group**). **Ping Where I Am** pings you.
- **Share My Route**: the stops of My Route show on their globes, numbered; a click on one has Copy To My Route.
- **Share This View**: a line in their chat names the place, and `/globe shared` turns their globe to it.
- **Guild members and friends** within three levels of you are named as near your level, and a Ctrl-click on their mark opens a whisper to one of them.

## Showing it off

- **Take A Photo** (Tools, and a key): the globe fills the screen, its buttons and numbers are put away, a whole globe eases to a good angle, a signature goes in the corner (your name with **Sign Photos With Your Name**, your level, the date and how much of the world you have discovered), and the screenshot is taken. Then all is as it was. Not in a fight.
- **Table**: the globe stands on a cloth mat on a wooden table, in full screen and in a window, and its ring throws a shadow on the mat. Zoomed right out, the globe is a little smaller than the window lets it be, so the mat shows round it; zooming in, the mat grows with the ring and fades out as the ring leaves the picture. Off: a plain dark background.
- **Board And Scenes**: where there is room beside the mat (a wide window, or full screen), the table is a board while the whole globe is in view: a slab of dusky stone at each side of the mat, a raised rim round a sunken field, and a small scene set into each of its four corners. Each thing in a scene is a shortcut to a button or a menu, and says which when you point at it. Upper left, the study: an atlas (**Go To**), a map (**World Map**) and the candle. Lower left, the post: a letter (**Quest Log**), a spool of thread (**Route**) and pins (**Show**). Upper right, the lookout: a spyglass (**Find A Place**), a pocket compass (**Where I Am**) and a ledger with its inkpot and quill (**Explorer's Ledger**). Lower right, the workshop: a roll of tools (**Tools**) and dividers (**Measure**). The thing pointed at swells a little and lights; pressed, it darkens. A scene is as wide as the room beside the mat, so with the quest log open, or in a narrower window, the scenes are smaller; with less than 150 points of room there are none. Zoom in and they slide away to the sides and fade, as the table grows a little and darkens; zoom out and they come back. In the plain field between two scenes the board tells you something by itself: on the left a sealed letter for each quest you can hand in (a click goes to the nearest), on the right your hearthstone, glowing when it is ready, dull with its minutes when it is not.
- **The candle** (under **Candlelight**, with the table): a candle stands in the candlestick of the study, the scene in the upper left corner. It lights itself when night falls where you are and goes out when day breaks; click it to light it or put it out until then. It burns down as you play, to a stub after three hours of the day's play. At night its warm pool of light lies on the table round it. By day the light of a leaded window lies slantwise on the table from the upper left, and at night that is faint moonlight and the table and the mat are darker, so the candle's light shows. The scenes are darker by night too, the study less so by its candle. Dusk and dawn take twenty seconds.
- **Moving Sea, Sky And Candle**: the candle's flame burns and its light flickers, the ring's shadow sways with it, and dust drifts in the light at the left of the mat. Off, or with **Reduce Motion**: all of it still.
- **Gold Buttons**: the window's fittings are made of what the board is made of. Its buttons are gold plates with dark words, its close button a gold knob, and the corner it is sized by gold too. The night lights' legend, the level colors' key and the search box are tablets of the board's stone, and the Explorer's Ledger is a page in a rim of that stone. A window out of full screen has a frame of the stone, and the coordinates sit on a small gold plate. By night the gold and the stone are a little darker, as the board is. Off: the game's own buttons and plain dark panels, for those whose interface addon skins the game's buttons. The menus are always the game's own.

## The quest log

The quest log is a leather-bound book that opens over the globe. The **Quest Log** button, the letter on the table, the Show menu, `/globe quests` and a key binding open it, and so does a click on a quest's area on the globe, at that quest. It comes up shut, and its cover swings open; the globe behind is dimmed and takes no clicks while it is open. Its close button, a click beside it, a right-click on its pages, **Step Out** or the key again close it, and so does closing the globe. The globe's picture keeps its size. With **Reduce Motion** the book is simply there, and its pages do not turn.

- **The left page**: your quests by what there is to do: **Ready To Hand In**, **Near You** (within 800 yards), **Further Away**, each the nearest first with how far it is and which way (**520 yards SW**), then those on another continent. Click **By What To Do** at the top to have them under their zones instead, as the game's quest log does; it stays as you leave it. Each quest has its level (in the color of its difficulty), its objectives, and Complete once it is done. Click a heading to collapse it, and it says how many quests are under it. At the top, how many quests you have, out of how many you can hold. The quest your route follows has a red dot; the one selected is marked with the book's ribbon.
- Click a quest and the right page turns to it; its mark on the globe is picked out, larger and ringed. Clicking does not turn the globe or change your route.
- **The right page**, as the game's quest log shows a quest: its title and level, its kind (Elite, Dungeon, Daily) and the players it suggests, Complete or Failed, the time left. Under them, in one line, what to do now and how far that is; and with the objectives, which of your other quests are close by and worth doing with it. Then two things the game's has not:
  - **an overview of where it is done**: the zone's own map, inked, with the quest's areas shaded on it, the spots of what it asks for, where it is turned in (a ?) and where you stand. It needs QuestieDB; without it the overview shows where the game says the quest is done. Click it to close the book and turn the globe there.
  - **what it asks you to slay**: the creature itself, turning in a gold ring, with its level; for an item, the creature that drops it most, and how often. Below, who it is turned in to.
- Then Quest Objectives with each objective's count, and the money it asks; Description; Rewards (the items to choose one of and those that come with it, spells, money, a title, experience: point at one to see it, Shift-click to link it). At the foot, under a rule: **Route To Quest**, **Show On Globe** (it closes the book and turns the globe to the quest, near enough to see all its areas; the button at the foot of the globe, **Back To Its Page**, a right-click, or the Step Out key brings you back to the page, and the globe to where it was). Click a quest's mark on the globe and the same button offers to **Open Its Page**. Beside it is **Add To My Route**; below them the game's own, **Track** or **Untrack**, **Share** in a group, and **Abandon** at the far end (it asks first, on the page). Point at a button for what it does, and, grayed out, why it cannot be pressed.
- Right-click a quest for Show On Globe, Route To Quest (or Stop Routing To Quest), Quest Details, Track Quest (or Untrack Quest), Share Quest while you are in a group, and Add To My Route.
- With **Dungeon Journal (Stitch)**, the stops of its list are under your quests: the dungeon quests to pick up and hand in, in the order it would take them. Click one and the book closes and the globe turns to it; right-click for Follow This List (or Back To Your Main Route) and Add To My Route.
- What a color says is also said in a word or a shape: *(easy)*, *(hard)* or *(too hard)* after a quest that is not at your level, a bar beside an objective you have begun, a tick before one that is done. While a page has more than is seen its foot says so (**2 more below**); a click there turns to it, and at the end goes back to the top.
- With keys, **Next Quest In The Quest Log** selects each quest of the list in turn: in the open book its page turns to it; with the book shut the globe turns to it.

Tracker (Thread)'s list is no longer moved beside the globe: it stays where you keep it, behind the globe's window while the globe is open.

## In place of the world map

**The Map Key Opens The Globe** (off as it comes) gives the globe the key that opens the world map. Opened by that key, the globe is turned and zoomed to where you are. A map link in chat, or anything that says "show on map", then turns the globe to that place. The key can only be handed over outside combat: turned on or off in a fight, the change comes when the fight ends. In a fight, a "show on map" opens the world map as before.

With or without it, each has a button to the other: **World Map** on the globe (and in Go To), **Globe** on the world map, which opens the globe at the map you were looking at.

## Depth

The map is not flat on the ball.

- **Raised Land**: the map is raised by how high the land is, from the game's own terrain: mountains stand up from the plains and shift against them as you turn the globe. Marks, routes, names and the pointer follow the land. The land is also painted in relief: shaded by its hills, with a soft shadow on the sea along its coasts.
- **Floating Clouds And Marks**: pale clouds drift a little above the globe over their own shadows; marks and names stand a little above the map, each mark with a soft shadow where it truly is.

Each has a setting, under **Ink And Paper** on the options page The Map and in the Show menu.

## Light and movement

Each has a setting, on the options page **Light And Table** and in the Show menu. **Reduce Motion** keeps the globe still: a steady candle, nothing turning or drifting, no rings, no inking in, no turning on after a drag. Instead of gliding to a place, the globe is there at once.

- **Candlelight**: the corners of the picture darken as by a candle, flickering a little, and more at night by the game clock. A soft shine lies on the ball while the whole globe is in view, a glint slides along the brass ring as the candle flickers, and the brass warms at night.
- **Moving Sea, Sky And Candle**: the Maelstrom turns in its place, and clouds drift round the globe while it is zoomed out: heaped clouds, flat banks, small puffs and storms, with thin high wisps above them that go round faster.
- **Animate Opening And Closing**: the window fades in and the globe turns into place; closed by hand, it turns on a little, the candle dims and the window fades. On the table, the candle catches as the window opens and the things settle one after another. New marks are inked in, and a new route draws itself along its length.
- **Pulse Where You Are**: a ring spreads from your place every few seconds.
- **Map Sounds**: the world map's sounds when the globe opens and closes, paper as you turn it, a tick as it comes to rest on a zone, and a sound of its own stuff as you press a thing on the table.
- **Night Side**: the half of the world where it is night by the game's clock lies in shadow, with dusk at its edge, moving round as the hours pass. The game has one day and night for the whole world, and says when it turns: once the globe has seen a dawn and a dusk, its sun rises and sets by them, where before it went by the clock alone. The places with light of their own are lit there: the capitals and towns in lamplight, lava and burning places in red, demon fire in green, magic in violet. With **Quest Lights At Night** and QuestieDB, the lamplight is the quests' in place of the towns': a glow wherever quests are left for you, wider the more there are, bright where you can take them now and faint where they are for later; gold for ordinary quests, blue for group, dungeon and raid quests, red for PvP, teal for class and profession quests. **Key To The Quest Lights** names the colors in a small panel: between the two scenes at the board's right (under the dock board, when that is there too and both fit), or in the lower right of the globe where the board is not shown. Drag it to move it, right-click it to put it back, and its close button turns it off.
- **Seasons And Holidays**: frost at the corners in winter and at the Feast of Winter Veil; the candle burns orange at Hallow's End, red at the Lunar Festival, brighter at Midsummer and amber in autumn.
- **Turn When Left Alone** (off as it comes): zoomed right out and left alone for 20 seconds, the globe slowly turns by itself.
- **Shade The Globe**: the ball darkens a little toward its edge.

## Easy To Read

One click sets together what makes the globe easier to read: words a third larger and marks nearly as much, bolder text, a dark plate behind names, straight names, a ground without stains, chart lines, candle shadows and night, no weather drawn over the land, and nothing moving. Another click puts back what you had, except what you have changed since. It is in the Show menu, at the top of Reading It on the first page of options, under How To Use The Globe at the first opening, and `/globe easy`. Larger words or marks than that are left as they are.

## One mouse button

Everything can be reached with the left button alone, with no wheel, no right button and no dragging. In the middle of the window's foot: **Back** (as a right-click), **−** and **+** (as the wheel) and four arrows (as a drag). A click goes a step; held, they go on. A click on the ground of a zone opens its card, with the map pin on Take Me There; Find A Place has letters to click. While you use keys or a gamepad, the same place says what their buttons do. In a narrow window the arrows go first.

## Keys and gamepad

**Keys work with nothing bound**, while the globe is open in full screen, or the pointer is over its window:

| Key | What it does |
|---|---|
| Arrows | turn the globe; step through a list or the quest log |
| Page Up, Page Down (or + and - of the number pad, or Shift with up and down) | closer, further away; in a list, a page of it |
| Home | Where I Am; in a list, its first line (End: its last) |
| Backspace | step back out |
| End | the whole globe; again: back |
| Ctrl with an arrow | the zone next to this one, on that side; on the map of a dungeon, up and down are its floors |
| Ctrl-L, Ctrl-H | the quest log; What Is Here |
| Ctrl-F | Find A Place |
| Ctrl-Z | Undo |
| F1 | Controls: all of these on one page |
| Ctrl-R | Read Aloud: the quest's page, or whatever is pointed at; again: stop |
| Shift with left and right | the mark to the left, to the right |
| Enter, Tab, Space, + and - | once you are using keys: choose, the next mark (with Shift: the one before), the globe's menu, closer and further away |

They stay your game's keys everywhere else, in a fight and while you type. Letters are never taken, nor a key that casts, uses an item or runs a macro. A click, the wheel or the mouse moved over the globe gives Enter, Tab and Space back.

To choose your own: everything the mouse does has a key binding, under **Options → Keybindings → Patchwerk Forever**: open or close, The Globe's Menu, Where I Am, Full Screen Or Window, Go To, Show Menu, Fit The Zone At The Middle, Step Out, turning, zooming, Set Or Clear The Map Pin At The Middle, Next Mark, The Mark To The Left, The Mark To The Right, The Mark Before, Route Menu, Color Zones By Level, The Whole Globe, What Is Here, Show Or Hide The Quest Log, Next Quest In The Quest Log, Show The Globe While Held, Tools Menu, Find A Place, Take A Photo, Go To View 1 to 4 and Save This View As 1 to 4. With keys the middle of the picture is the pointer: a cross marks it, and the zone and the mark there are named. The Mark To The Left and The Mark To The Right go to the nearest that way, and where there is none the globe turns on; The Mark Before goes back. On a city's or battleground's map, which does not turn, these move the cross from mark to mark.

**All controls on one page.** `F1`, the **?** at the window's foot, **Controls** in Tools or at the end of The Globe's Menu, and a gamepad's Back button (where your game has nothing on it) open a list of everything the globe can be told, for what is in your hands: the gamepad's buttons by the names printed on them, the keys as they are now, with your own marked as yours, or the mouse. Take up another and the page is that one's. A press on a line that can be done from there does it.

**What each button does now** is said at the foot of the window while you use a gamepad or keys: the first few that do something where you are, by the name printed on them, such as *Enter: Go to The Barrens*, *Backspace: Step out*. It goes by what the cross is on and by what is open.

**In a fight** the gamepad and the keys are your character's: the game lets no addon take them then. The same line says so for as long as it lasts, with the key that closes the globe and what still works (the mouse, and any key or button you bound yourself), the cross goes faint, and as the fight ends it says that they are the globe's again.

**Find A Place without a keyboard.** With a gamepad a grid of letters lies under the box: the D-pad goes from letter to letter, the first button writes it, the second takes it back, the shoulder buttons choose from the list and the third button goes there. Letters that lead to no name are faint and passed over. With the mouse, the box's **ABC** button brings the same letters.

**Read To Me**: with the game's own Text to Speech on (**Options → Accessibility**), the globe is read to you as well: the line you step to in a list, what the cross or the pointer is on, the quest you turn to, and what the globe answers. The line **Read To Me** in Tools turns it on or off for the globe alone. For everyone there is **Read Aloud** on a quest's page, which reads the whole page, and a key for it. The voice, its speed and how loud it is are the ones you chose in the game's options; where the game has no voice, none of this is there.

**Lists** have headings with a line after them, and the line you have stepped to has a gold bar at its left. A list longer than its panel has a rail at its right that shows how far down you are: the wheel, the shoulder buttons or Page Up and Page Down turn the page, and so does a click on the rail over or under its gold piece.

**A place's card** opens with its first button framed in white: the same press again presses it, left and right go along the buttons, and what they open is a list to step through. Turn the globe and the frame is gone, and the press is the globe's again.

**One menu for all of it.** The Globe's Menu (with a gamepad: the D-pad, up or down) opens a list at the side, with one line lit: what to do with the place whose card is open, Go To, What Is Here, the nearest innkeeper, repairs and trainer, Ways From Here, the quest log, your group, Route, Show and Tools. Up and down (the keys that turn the globe) light the next line, Fit or the first button presses it, right opens what is under it, left or Step Out goes back a list. In the quest log up and down go from quest to quest, left and right along the page's buttons, Fit presses the one that is lit (Show On Globe first), and the zoom keys or the right stick scroll the page. Held, up and down go on, faster the longer they are held, and stop at the end of the list. The gamepad's shoulder buttons, or Page Up and Page Down, go a page at a time; Home and End to the first line and the last.

A gamepad turns the globe while it is open and you are not in combat: the left stick turns it, the right stick or the triggers zoom, and the four face buttons fit the zone at the middle (or press the mark there), step out (and close the window from the whole globe), go to the next mark, and set or clear the map pin. The shoulder buttons go to the mark on the left and on the right. Left on the D-pad opens the quest log and right What Is Here; the left stick pressed is Where I Am and the right stick pressed the whole globe, and pressed again there, the globe goes back to where it was. The D-pad opens the globe's menu and steps through it; turning the globe with the stick puts its light out. Every other button does what it is bound to. **Use It By Gamepad And Keys** turns this and the keys above off. With Console Port, the globe's bindings are also listed among its own.

## Credits

The code and pictures are under the MIT License. English only. The minimap pictures (of the ground, and of the rooms of dungeons and buildings), the cities' and battlegrounds' maps and the game's icons are the game's own, shown by the game from its files.
