# Globe (Thread): blueprint

The world of WoW Forever on a globe in the look of the world map on parchment, that you can spin, and zoom from the whole world down to a continent, a zone and the ground, with your place, your route and your pins on it. Written 2026-11-19 after the prototype (Globe (Thread) 0.0.1). The road from here to standing in for the world map was added 2026-11-21: see The road to parity.

## Where the prototype got us

**Proven in the game:**
- **Bent pictures:** an addon can draw a sphere out of bent pictures (`Texture:SetVertexOffset`, four corners each), and the game shows its own pictures by number. That includes the minimap pictures and the world map's parchment pictures.
- **Speed:** about 300 pieces redraw in 1.8 to 2.1 ms at 100 to 120 fps. The drawing is cheap; there is room for several times more pieces.
- **Placement:** your place, worked out from `UnitPosition`, lands on the right spot of both kinds of picture. Where I Am glides there, and drag and zoom work.

**What the screenshots show is wrong:**
1. **The game's continent maps are rectangles of painted sea.** Each continent map brings a large rectangle of its own blue-grey sea, with its own sea names, compass rose and sea serpent. On a globe they read as two posters glued on a ball:
   - the seas repeat ("The Great Sea" twice)
   - the two rectangles do not meet (the gap down the middle)
   - their sea is not the colour of the globe's sea (the tan bands above and below)
2. **No continuous world.** Nothing joins the continents; the world between them is empty.
3. **Zephra's Isle** has no continent map, so it shows as minimap pictures on a black square.
4. **The edge of the ball.** Pieces that cross the globe's edge fold over and show as black slivers (right side, bottom).
5. **Lighting.** The side light darkens the parchment unevenly; an old globe looks better evenly lit, with a soft darkening toward its edge.

**The conclusion:** the game's own pictures cannot make one seamless world, so the globe needs **pictures of our own**. The game's pictures stay useful for the closest zoom levels.

## The idea: one world, drawn in levels

Like Google Earth, the globe is drawn from the coarsest pictures that look sharp at the current zoom. Finer ones fade in as you zoom.

| Level | Seen at | Drawn from | Ours or the game's |
|---|---|---|---|
| **World** | the whole globe | one parchment picture of the whole sphere: sea, continents, coasts | **ours** |
| **Continent** | a continent fills the window | finer pieces of the same picture, cut in a quadtree (each piece split in four as you zoom) | **ours** |
| **Zone** | a zone fills the window | finer still: zone borders inked, land shaded by height | **ours** |
| **Ground** | a few hundred yards across | the minimap pictures in true colour, as the minimap shows them | **the game's**, by number |

Words are never baked into pictures: **labels** (continents, seas, zones, cities) are the game's own font, placed on the globe and faded in and out by zoom. So they stay sharp at every size and take no picture space.

A **zone** is something you can point at and click:
- pointing at it outlines it
- clicking zooms the globe to fit it
- its name comes from the game (`C_Map.GetAreaInfo`, `C_Map.GetMapInfo`)

"Combining maps and map types" happens in the levels: one picture of the world at every zoom, rather than the game's separate world, continent and zone maps stacked on each other.

## The custom graphics

### Made by our tools from the game's own data (as Routes (Thread)'s map data is)

`casc.py`, `terrain.py` and `world.py` already read every continent's terrain, heights and water. A new `tools/globe_art.py` would turn that into the parchment world:

- **Land and sea:** from the terrain cells (walkable, steep, wade, swim) and the water levels, as Routes already has them.
- **Coastlines in ink**, with the ripple lines that run along the coast on the game's map: rings drawn off a distance-to-coast field.
- **Relief:** gentle hill shading from the heights, so mountains read as on a painted map.
- **Zone borders:** every terrain chunk names its zone (the area number in its header). Borders are drawn where neighbouring chunks differ, and each zone gets a fill from a palette like the game's map (greens, ochres, tans).
- **Zone outlines** for pointing and highlighting, kept as data (lists of points), not pictures.
- **The world sphere's layout:** where each continent sits, and the open sea between them. The sea gets a parchment grain and a faint wave hatching, and the empty ocean gets decorations (below).

### Made by hand or with an image tool (as the icons were)

These are things a program draws poorly:
- the **paper texture** (grain and stains), laid over everything
- a **compass rose**, **sea serpents** and **ships** for the open sea, placed once each
- the **brass meridian ring and stand** of a desk globe, round the ball

`art/PROMPTS.md` gets the prompts. The tools composite them into the picture.

### What ships

**Pictures** in WoW's own compressed format (BLP, DXT), which needs a small writer of our own (`tools/blp.py`). Uncompressed TGA would be about eight times larger.

**Pieces**, with a rough size:

| Piece | Holds | Size |
|---|---|---|
| World | about 2048 x 1024 | about 1 MB |
| Continent | finer pieces, about 10 yards a pixel at the finest | about 4 to 5 MB each |
| Zone outlines and labels | numbers only | small |

Each continent's pieces sit in a load-on-demand addon, as Routes' map data does, so nothing large loads until you zoom there.

No picture of the game's is copied into the addon. The ground level asks the game for its minimap pictures by number, as now.

## The renderer

What changes in `Globe.lua`:

- **The quadtree.** Each frame, walk down from the world level and stop at the piece whose texels on screen are about pixel-sized. A piece is drawn only if it faces you and is in the window, keeping the count at about 300 to 600. Pictures are loaded on first sight and let go (`SetTexture(nil)`) when long out of sight.
- **Crossfades.** A finer level fades in over the coarser one as you zoom (both drawn for a moment), so there is no pop.
- **The globe's edge.** A piece that crosses the edge is cut into four until its pieces are wholly in front or behind. No more folded slivers.
- **The look:**
  - even lighting, with a soft darkening toward the edge (a vignette picture over the ball)
  - a thin rim of air
  - the brass ring and stand of a desk globe
- **Zoom:**
  - toward the pointer, smoothed, as Google Earth does
  - double-click zooms in on a spot
  - a drag carries on a little after you let go
- **Labels:** each a `FontString` at a point on the sphere, shown only while that point faces you. Sized and faded by zoom: continents and seas far out, zones nearer, towns closest.
- **Your place:** an arrow turned to your facing (`GetPlayerFacing`).
- **Routes on top**, with Routes (Thread):
  - the trail drawn on the globe in short straight segments
  - flight paths as arcs
  - boats across the sea
  - your map pin
  - a click to set a pin

## Milestones

Each one is built, checked offline (`tools/lua_globe.py`), then tried in the game.

**G1. The renderer core, still on the game's pictures** (built 2026-11-19; tried in the game: smooth, edge clean, about 7 ms per drawing before anchoring pieces once, much better after)
- **Build:** the quadtree, crossfades, cutting pieces at the edge, zoom toward the pointer, the drag that carries on, labels from the game's zone list, the arrow.
- **Done when:** no slivers at the edge, labels follow the globe, and zooming in and out is smooth.

**G2. The art tools** (built 2026-11-19: `tools/blp.py`, `tools/globe_art.py test`, `Art/test_kalimdor.blp`; tried in the game the same day: our BLP loads and reads well)
- **Build:** `globe_art.py` and `blp.py`.
  - from the game's files: land, sea, coast, heights, zone of each chunk
  - one test piece of Kalimdor, written as BLP
- **Done when:** that piece shows in the game, sharp, and its coast meets the minimap pictures under it.

**G3. The world level** (built 2026-11-20: `python globe_art.py world`, 8 pictures of 512 from a 2048 x 1024 world, the layout in `Art.lua`; the hand-made pieces were laid in 2026-11-20 from `art/PatchwerkForever_Thread_Globe/globe/`: the paper over the world and the detail alike, sampled by latitude and longitude so both show the same stains; the compass rose, serpents and ships as pictures of their own on the sphere (`Art/decor_<name>.blp`, kind `decor`), so they stay sharp; the ring and stand cut from its magenta (`Art/ring.blp`, `ns.RING`), drawn round the ball, with the widest zoom now showing the whole desk globe, the ball lifted above the middle to make room for the stand. About 11 MB of pictures in all. Not yet tried in the game.)
- **Build:** the whole-sphere parchment picture, with the continents laid out, the sea and the decorations.
- **Done when:** the globe looks like one painted world, with no seams.

**G4. Continent and zone levels** (begun 2026-11-20: each continent in detail at 8 yards a pixel, 39 pictures of 512 for 8 x 8 terrain tiles each, fading in over the world picture; about 8 MB of pictures in all so far; tried in the game the same day: much better detail. Zones built the same day: `python globe_art.py zones` writes `Zones.lua` (52 zones, their outlines traced from the detail pictures' land, about 7,700 points, and which zone each 33-yard chunk is in) and `Art/line.blp`; the zone under the pointer is outlined and named, a click fits it, a right-click steps back out. Not yet tried in the game. The same day, a corner of land seen out at sea off Azshara was traced to the terrain (a rim of flat dry ground at height nought along three ocean tiles' edges) and is left out of the land (`without_slivers`); 38 detail pictures now.)
- **Build:** the finer pieces, the zone fills and borders, zone pointing, highlighting and click to fit.
- **Done when:** you can zoom from the world into any zone, and its border and name show.

G5 to G7 as first planned (the ground level, Routes on the globe, settling in) are now part of the road to parity below.

## The road to parity (written 2026-11-21)

**The target:** the globe can do everything you do on the game's world map, and shows everything our own addons put on that map. When it can, an option gives it the map key, and that version is 1.0, the first one that goes out. Until then it is built into your game only: no CurseForge project, no packaged release.

### What parity means

The list is taken from the world map's own code on Forever (`Blizzard_WorldMap.lua`, `AddStandardDataProviders` and `AddOverlayFrames`, in the `forever` branch of the interface source) and from what our addons add to the map today. Each row says where it lands.

**Getting around the map**

| The world map | On the globe | Milestone |
|---|---|---|
| World, continent and zone views; click a zone to open it; right-click to step out | One world you zoom through; click fits a zone; right-click steps out | G4, built |
| The row of places along the top (world, continent, zone) with their lists | A Go To list: continents, then their zones; picking one turns and fits the globe | G6 |
| A small window or the whole screen | A window you size by its corner, and full screen; both remembered | G6 |
| The map key; the gamepad | A key binding and gamepad controls for every action, from G6 on; the map key itself by option | G6, G14 |
| The zone's name; the name of the place under the pointer | The zone's name (built); the smaller place's name under it | G4, G9 |
| The zone's level range; your coordinates and the pointer's | The same, in the window's edge | G9 |
| Floors of a dungeon, a city's own map, a cave's | That place's flat map in the globe's window, with the same marks. (Forever has maps of its own only for the cities and the battlegrounds: no dungeons, caves or floors) | G12 |
| Which marks show (the tracking menu) | A Show menu with the same choices, plus ours | G11 |
| The quest log at its side | Tracker (Thread)'s list beside the globe | G8 |

**Marks the game draws**

| The world map | On the globe | Milestone |
|---|---|---|
| You | The arrow, turned to your facing | G1, built |
| Flight points | The same marks; known and unknown told apart | G7 |
| The map pin, the thing you are tracking, a link to a place in chat | Ctrl-click sets the pin as on the map; Shift-click links it; a link in chat turns the globe | G7, G14 |
| Quest areas, quest marks, quests on offer, hand-ins | The same, with Tracker (Thread)'s focus picked out | G8 |
| Towns, landmarks, dungeon and raid entrances, graveyards | The same icons, named, thinned out by zoom | G9 |
| Party and raid members; your corpse | The same | G9 |
| Fog of war | Fog over the land where you have not been (blank paper until 1.1.0) | G10 |
| Rare creatures, treasures, events | The same marks | G11 |
| The rest of the game's list (battlefield flags, vehicles, scenarios, dig sites, world quests, invasions and so on) | Each gone through in the audit below: drawn, or struck off with the reason | G14 |

**Marks our addons draw on the map**

| Addon | On the map today | Milestone |
|---|---|---|
| Routes (Thread) | The trail in its own colours (walking, tunnel, bridge, lift, drop, flight); boats and zeppelins; My Route's numbered stops with their menu; the focus button; Add Map Pin To My Route; recorded herb and ore nodes | G7 |
| MelloUI Route (Stitch) | The numbered stops of a trip (guide steps ahead, a quest run) | Struck off 2026-11-21: nothing new is built on MelloUI |
| Tracker (Thread) | Its list and My Route's editor, opened beside the map | G8 |
| Dungeon Journal (Stitch) | Its quest list, led by Routes and listed by Tracker | G8 |
| Immersive Plainsrunning | Counts the map as an open window (the interface comes back) | G6 |

**Other addons' pins** (quest helpers, guides, rare finders): shown through the shared pin library they register with (HereBeDragons), G13. An addon that draws on the game's map by a provider of its own (as HandyNotes does) is not seen.

### The milestones from here

Each one is built, checked offline (`tools/lua_globe.py`), then tried in the game, as before. **Keys and gamepad come with each milestone:** nothing new is mouse-only. Each milestone is a version: G5 is 0.1, G6 is 0.2, and so on up to G13 at 0.9; G14 is 1.0. (G10 to G14 were built in one run on 2026-11-21 and are 0.10.0 together. 1.0.0 is the same code once it has been played with: the release tool holds the globe back below 1.0.)

**G4, to finish.** The zones and the hand-made art are in the game but not yet looked at. Fix what the look shows (where the ink pieces sit, the paper, the outline, the smaller opening view), then commit.

**G5. The ground level** (0.1; built 2026-11-21, not yet tried in the game: the minimap's pictures were already fading in between 4 and 7 times the picture's size. What was jarring was their square tiles: every tile with a picture was drawn, sea and all, ending in hard edges against the parchment. Now `Zones.lua` lists the tiles with land (`land`, written by `python globe_art.py zones`: 1,146 of 1,796); each corner between tiles is worth 1 where a tile round it has land, and a tile shows as much as its corners say. So 1,496 tiles are drawn, 344 of them fading out to sea, and the open sea stays parchment. A piece can fade only straight across or down, so a tile fading toward a corner is cut smaller. Zoomed in, the tiles are found by their place round the middle of the picture, not by going through all of them.)
- **Build:** the minimap pictures in true colour, fading in under the parchment at the closest zoom.
- **Done when:** the step from our zone picture to the ground is not jarring.

**G6. The window and the controls** (0.2; built 2026-11-21, not yet tried in the game: the window sized by its corner, Full Screen, Go To, Escape, 12 key bindings (`Bindings.xml`), and the gamepad in `Pad.lua`: a frame over the window takes the sticks and six buttons while the globe is open and you are out of combat, and passes every other button on; the bindings are also listed with Console Port's own. To look at in the game: whether the frame gets the sticks at all with Console Port running, whether a passed-on button still does its binding, and full screen's frame rate.)
- **Build:**
  - the window sized by its corner, with a full-screen button; its size and place remembered. The picture's size stops being a fixed 600 points everywhere in `Globe.lua`.
  - a Go To list (continents, then their zones), and Escape closes the window
  - key bindings: turn, zoom in and out, Where I Am, step out, open and close
  - the gamepad (Console Port): a stick turns the globe, the triggers zoom, the middle of the picture is the pointer (the zone there is outlined and named), one button fits it and one steps out
  - Immersive Plainsrunning counts the globe as an open window
  - the release check leaves Globe (Thread) out until 1.0 (today it fails because the base README does not list it)
- **Done when:** everything G1 to G5 can do with the mouse can be done with keys and with a gamepad, at any window size, and full screen holds its frame rate.

**G7. Travel and your route** (0.3; built 2026-11-21, not yet tried in the game. The marks layer is `Marks.lua` (sources that list marks and lines when asked; crowding by rank; tooltips; a click; Next Mark by key or gamepad), and its pictures are our own (`Media/mark_*.tga`, drawn by `tools/globe_marks.py`). The interface for our other addons is a service of the base, `PatchwerkForever.Trails` (base 2.8.0): Routes (Thread) 1.3.0 offers its trail, crossings and nodes there (`Share.lua`), and `Travel.lua` draws them, with flight points from `C_TaxiMap.GetTaxiNodesForMap` on each continent's map. The pin does what the game's does: Ctrl-click sets it, a click on it tracks it or stops, a Ctrl-click on it clears it, a Shift-click links it. **Not built:** the numbered stops of a MelloUI Route (Stitch) trip; that Stitch publishes nothing another addon can read, so it needs a small change there first. To look at in the game: whether `GetTaxiNodesForMap` answers for a continent's map, whether the pin can be set on a zone's map from here, the marks' look and size, and the frame rate with a long trail.)
- **Build:**
  - **the marks layer**, which every later milestone uses: a mark is a place on the sphere, an icon, a tooltip and what a click does. Marks behind the ball are hidden; crowded ones are thinned by rank as you zoom out; lines share the outline's drawing.
  - **a small interface for our other addons** (through the base addon's link, as they reach each other now) to add marks and lines, so Routes draws on the globe as it draws on the map
  - flight points (known and unknown), boats and zeppelins across the sea
  - Routes' trail in its settings' colours and styles, a flight as an arc over the ball
  - My Route's numbered stops with their menu (Go Here First, Move Earlier, Move Later, Remove); the focus menu; Add Map Pin To My Route; a trip's numbered stops (MelloUI Route (Stitch))
  - recorded herb and ore nodes
  - the map pin: Ctrl-click sets it, as on the game's map; a click on it clears it; Shift-click links it in chat; the thing you are tracking is marked
- **Keys and gamepad:** a button drops the pin at the middle of the picture; marks near the middle can be stepped through and picked.
- **Done when:** with a destination set, the globe shows the whole way there at any zoom, and you can set, move and clear the pin without the game's map.

**G8. Quests** (0.4; built 2026-11-21, not yet tried in the game: `Quests.lua`. Each quest's place comes from the base's `Guides.QuestPlace`; the game's area shape is not drawn (it belongs to the game's own map frame), so the quest the route follows has a soft ring 90 yards across instead. Quests on offer come from `C_QuestLine.GetAvailableQuestLines` for the zone at the middle. A click on a quest sets the base's `Choice`, as a click in Tracker (Thread) does; it does not open the quest's details in the game's log. The Route button holds the focus list, Add Map Pin To My Route, Edit My Route and Tracker Beside The Globe; Tracker (Thread) 1.5.0 has `PatchwerkForever_Thread_Tracker_Dock` for that. To look at in the game: whether `C_QuestLine` gives offers on Forever, how the tracker's list sits beside the window and over full screen, and whether the ring reads as the place to be.)
- **Build:**
  - each quest's place: a numbered mark as on the map, and its area (see the unknowns: the game's own area shape may not be drawable off its map; then a soft ring round the place)
  - quests on offer and hand-ins
  - Tracker's focus picked out; a click on a quest's mark does what it does on the map (focus, track, open its details in the game's quest log)
  - Tracker (Thread)'s list docked beside the globe, with My Route's editor; a click on a quest in the list turns the globe to it
  - Dungeon Journal (Stitch)'s list shows the same way
- **Done when:** "where do I go for this quest" is answered on the globe alone.

**G9. Places, people and words** (0.5; built 2026-11-21, not yet tried in the game: `Places.lua`. Towns and landmarks from `C_AreaPoiInfo` and entrances from `C_EncounterJournal.GetDungeonEntrancesForMap`, for the zone at the middle, with the game's icons by name or by their place on its sheet of place icons. While dead, the corpse (`C_DeathInfo`) and the spirit healer; the game's own map marks no other graveyards outside battlegrounds, so neither does the globe. Party and raid members from `UnitPosition`, each value passed through `issecretvalue` first. Each terrain chunk's own area is now in `Zones.lua` (`areas`, and `ns.AREAS` with 831 English names for where the game gives none), so the smaller place is named under the zone. A zone's levels come from `C_Map.GetMapLevels` of the game's map found at the pointer, and are kept only when that map's name is the zone's. Coordinates are on the zone's map, else the continent's. To look at in the game: which of these functions Forever has (each is asked for with care, and a missing one shows nothing), the game's icons' size beside ours, and members' places in a fight.)
- **Build:**
  - towns, landmarks, dungeon and raid entrances and graveyards, with the game's icons and names, thinned by zoom
  - party and raid members, and your corpse
  - the smaller place's name under the pointer (each terrain chunk's own area, which `globe_art.py` already reads before rolling it up to its zone)
  - the zone's level range by its name; your coordinates and the pointer's
- **Done when:** the globe reads as a plain map: you can find a town, an entrance, your friends and your body on it.

**G10. Unexplored land** (0.6; built 2026-11-21 in 0.10.0, not yet tried in the game: `Explore.lua`, with `Covers.lua` and `Art/Covers/` written by `tools/globe_explore.py`. The game says what is discovered by picture: `C_MapExplorationInfo.GetExploredMapTextures` lists the pieces of a zone's map you have, each by where it lies on that map. The tool works out which of our 33-yard terrain chunks each piece of each zone's map stands for (by the piece's areas, then its rectangle on the map, then the nearest piece) and makes a soft patch of paper of that shape: 44 zones, one file each, 2.3 MB. The globe lays the patches of the pieces you have not found over its own land, on a layer of their own, so nothing is masked or cut. A piece you find fades away over 1.6 seconds; a zone with nothing found is one patch while zoomed out. A zone whose picture on this client is not the one the patches were made from (`C_Map.GetMapArtID`) is left uncovered rather than covered wrongly. To look at in the game: that the paper matches the map's paper, that on a real character the right land is clear, and the edge between a found piece and one not found.)
- **Build:** land you have not discovered left as blank paper, filling in as you explore, with an option to show everything.
- **Done when:** a new character's globe is mostly blank paper with coasts, and walking into a new place fills it in without reopening the window.
- This is the least certain milestone (two unknowns below: how the game tells us, and how to blank part of a bent picture).

**G11. Rares, treasures and the Show menu** (0.7; built 2026-11-21 in 0.10.0, not yet tried in the game: `Rares.lua` draws the game's vignettes (`C_VignetteInfo`: what the minimap marks near you) with the game's icon by name, grey when dead. `Show.lua` is the Show menu: checkboxes over the same settings as the options page, behind a button and a key (Show Menu). To look at in the game: whether Forever has any vignettes at all.)
- **Build:** the game's marks for rare creatures, treasures and events; a Show menu choosing which kinds of mark are drawn (the game's choices, plus the trail, My Route, nodes and other addons' pins).
- **Done when:** every kind of mark can be turned off and on, and the choice is remembered.

**G12. Indoors** (0.8; built 2026-11-21 in 0.10.0, not yet tried in the game: `Flat.lua`. Forever has no maps of dungeons or caves and no floors. The only maps of their own that the globe did not already draw are the six cities (1453 to 1458) and the three battlegrounds (1459 to 1461), so there is no floor list and an entrance's mark opens nothing. A city's or battleground's map is the game's pictures by number (`C_Map.GetMapArtLayerTextures`), flat in the globe's picture. The marks layer lays its marks through the map's rectangle in the world, so every kind of mark shows on a city's map. A battleground is no part of the globe's world: there you, your group, its places, flags and vehicles are put on the map itself (`ns.FlatPoints`). It opens where you are in one (the City Maps setting), from Go To, or by a click on a city that fills the picture; a right-click, Step Out, zooming out or the Globe button goes back to the globe at that place. With keys, Next Mark moves the cross from mark to mark. To look at in the game: a city's map against the marks on it, and a battleground.)
- **Build:**
  - a flat view in the same window, for places with a map of their own (a dungeon's floors, a cave, a city's map): the game's picture by number, the same marks layer, a floor list
  - going in switches to it when you are inside one; stepping out returns to the globe at the entrance
  - an entrance's mark on the globe opens its flat map
- **Done when:** you never need the game's map to see where you are indoors.

**G13. Other addons' pins** (0.9; built 2026-11-21 in 0.10.0, not yet tried in the game: `Pins.lua`. Of the addons installed here, RareScanner and RXPGuides bring HereBeDragons-Pins-2.0 through LibStub, and Questie keeps a copy to itself (`QuestieLoader:ImportModule('HBDPins')`). Both are followed with `hooksecurefunc` on the library's four world-map calls; nothing inside it is touched, and a newer copy that replaces the calls is followed again. A pin is drawn with its own frame's picture, colour and size. Its tooltip is its own OnEnter, moved to the pointer; a click is its own OnClick. To look at in the game: each of those three addons' pins, tooltips and clicks, which were made for the game's map and may not all work off it.)
- **Build:** pins that addons register through HereBeDragons show on the globe (and on the flat view), with their own tooltips and clicks where the library gives them; a Show menu entry for them.
- **Done when:** the pin addons you run show the same pins on the globe as on the game's map.

**G14. Parity, the map key and 1.0** (built 2026-11-21 in 0.10.0, not yet tried in the game, except what is listed as left. The audit is the section below. The map key is `MapKey.lua`: a binding of ours laid over the keys of the game's Toggle World Map (`SetOverrideBindingClick`, outside combat), a World Map button on the globe and a Globe button on the game's map, and `OpenWorldMap` followed so that a map link or "show on map" turns the globe. The options page is in groups. **Struck off:** detail pictures in load-on-demand addons (see the decisions of the run to parity). **Left for after the test:** the base README's list, the CurseForge project, the version 1.0.0 and the release. To look at in the game: the key with Console Port's own bindings, whether closing the game's map from the hook is clean, and where the Globe button sits on the game's map.)
- **Build:**
  - **the audit:** every entry of the world map's list on Forever checked off against the tables above, drawn or struck off with the reason
  - **the map key:** an option, off by default, that makes the map key open the globe; a button on each takes you to the other; the game's "show on map" and links in chat turn the globe when the option is on
  - each continent's detail pictures in a load-on-demand addon of its own, as Routes' map data is
  - the options page, the icon, the README, the base README's list
  - the CurseForge project (which you make), and the release
- **Done when:** you can play a week with the option on and never open the game's map for want of something.

### The audit (G14, 2026-11-21)

Every entry of the world map's own list (`WorldMapMixin:AddStandardDataProviders` and `AddOverlayFrames` in `Blizzard_WorldMap.lua`, the `forever` branch) against the globe. It was done from the game's code and the globe's, not by play: Forever's client carries the code of the game's other versions, so that an entry is in the list does not say Forever's world has anything for it.

**What the map draws**

| The world map's entry | On the globe |
|---|---|
| MapExploration | Drawn: fog over what is not discovered (G10) |
| MapHighlight, AreaLabel | Drawn: the zone under the pointer outlined; its name, its levels, the smaller place (G4, G9) |
| GroupMembers | Drawn (G9) |
| Quest, QuestOffer | Drawn (G8) |
| QuestBlob | Another way: a soft ring round the place. The game's area shape is a frame of its own that belongs to the game's map |
| DeathMap | Drawn: your corpse and the spirit healer (G9) |
| FlightPoint | Drawn (G7) |
| WaypointLocation, SuperTrackWaypoint | Drawn: the map pin, tracked or not (G7) |
| AreaPOI, DungeonEntrance | Drawn (G9) |
| AreaPOIEvent | Drawn, added with the audit: an event's places are listed with the others (`C_AreaPoiInfo.GetEventsForMap`) |
| Vignette | Drawn (G11) |
| Gossip | Drawn, added with the audit: the flag a city guard's directions put on the map (`C_GossipInfo.GetPoiForUiMapID`) |
| BattlefieldFlag, Vehicle | Drawn, added with the audit, on a battleground's flat map (`C_PvP.GetBattlefieldFlagPosition`, `GetBattlefieldVehicles`) |
| MapLink | Not needed: a mark on one map that opens another. The globe is one world |
| SelectableGraveyard | Not drawn: choosing where to rise from a battleground's map. Its graveyards show as places; the choosing is not built |
| EncounterJournal | Struck off: boss marks on a dungeon's map, and Forever has no dungeon maps |
| EventOverlay, BonusObjective, Scenario, ContentTracking, Invasion, PetTamer, DigSite, GarrisonPlot, DelveEntrance, Banner, ContributionCollector, QuestSession, DragonridingRace, NeighborhoodMap, FogOfWar, WorldQuest | Struck off: each belongs to a part of the game's other versions (pet battles, archaeology, garrisons, invasions, world quests, delves, housing and so on) that Forever's world does not have, as far as its maps and our play show. Should one ever show on the game's map here, it is a mark to add |
| PlunderstormCircle, WoWLabsArea, Debug | Struck off: other games' rules, and the game masters' client |

**What sits over the map**

| The world map's frame | On the globe |
|---|---|
| The row of places (NavBar) | Go To (G6) |
| The tracking options button | The Show menu (G11) |
| The map pin button | Ctrl-click, or Set Or Clear The Map Pin At The Middle by key or gamepad (G7) |
| The coordinates panel | Coordinates at the lower edge (G9) |
| The side panel toggle (the quest log) | Tracker (Thread)'s list beside the globe (G8) |
| The floor list | Struck off: Forever has no floors |
| The bounty board, the action button, the zone timer, the threat frame, the activity tracker | Struck off: parts of the game's other versions |

**What a click does that the globe does not:** a click on a quest's mark does not open that quest in the game's quest log (it sets what the route follows, as a click in Tracker (Thread) does).

### Not needed for parity

Left out on purpose; each can be asked for later.
- Relief you can tilt, a night side, or anything else a real globe program has and the world map has not. (Cloud shadows, candlelight and the turning Maelstrom came in with 0.10.0, when light and movement were asked for.)
- Land the game does not have.

## Decisions taken (2026-11-19)

1. **Art source:** tools + hand-made. Land, coasts, relief and zone borders are made by our tools from the game's terrain. The paper grain, compass rose, sea serpents, ships and the brass ring are made by hand or with an image tool and laid over it.
2. **Image libraries:** install Pillow and numpy, for the tools only.
3. **Where it opens:** both. Its own window (`/globe`, a key binding), and a button on the world map that swaps its top level (Azeroth) for the globe.
4. **Layout:** the game's. Kalimdor west, the Eastern Kingdoms east, Zephra's Isle in the southern sea between them. The rest is open sea with decorations, and no invented land.
5. **Ground level:** the minimap pictures **in true colour**, as the minimap shows them: no greying, no tint. They fade in under the parchment at the closest zoom.
6. **Size:** about 10 MB is fine: the world picture about 1 MB, each continent's detail about 4 to 5 MB, loading only when you zoom there.
7. **Frame:** a desk globe, with a brass meridian ring and a stand round the ball. Both are hand-made art.

## Decisions taken (2026-11-21, the parity interview)

1. **Parity with:** the game's world map, plus what our own addons put on it.
2. **Its place beside the map:** its own window and a button on the world map while it grows. At parity, an option gives it the map key, with the game's map one click away. (This widens decision 3 of 2026-11-19.)
3. **Marks needed for parity:** all of them: quests, travel, people, places, unexplored land, rares and treasures, other addons' pins, the map pin and links in chat.
4. **Indoors:** the place's own flat map inside the globe's window, with the same marks; a step out returns to the globe.
5. **The side panel:** Tracker (Thread)'s list beside the globe. No quest log of the globe's own; details open in the game's.
6. **Other addons' pins:** through the shared pin library (HereBeDragons). The game's map is not mirrored pin by pin, and there is no separate pin interface for other authors.
7. **Order:** travel and your route first after the ground level.
8. **Window:** sized by its corner, with full screen.
9. **Size:** about 15 MB, with each continent's detail loaded on demand. (This replaces the 10 MB of decision 6 of 2026-11-19.)
10. **First release:** only at parity, as 1.0. Nothing goes out before.
11. **Keys and gamepad:** with each milestone, not in one pass at the end.

## Decisions taken (2026-11-21, the run to parity)

Taken while building G10 to G14 in one run, at "finish off the remaining work before the next test … everything else up to" setting the CurseForge project up, with "any immersion like visual effects we could apply to the map view".

1. **One version for the run:** 0.10.0. The version 1.0.0, the base README's list, the CurseForge project and the release wait for the test.
2. **Detail pictures stay in the addon.** They were to go into a load-on-demand addon for each continent, as Routes' map data is. That data is Lua tables, which cost memory once loaded; a picture is read from its file when a piece first shows it, so the pictures of a continent you do not look at are not loaded wherever their files lie. A split would move files and gain nothing. The addon is 14.4 MB, under the 15 MB agreed.
3. **A MelloUI Route (Stitch) trip's stops are struck off.** Nothing new is built on MelloUI.
4. **Indoors is the cities and the battlegrounds.** Forever has no other maps of places.
5. **Light and movement** (asked for as immersion): candlelight that follows the game clock, a shine on the ball, the Maelstrom turning, cloud shadows, the opening, a ring from your place, the map's sounds. Each has a setting and is on as it comes. All are our own pictures (`tools/globe_fx.py`) or the game's sounds by name.
6. **The Map Key Opens The Globe is off as it comes**, as decided in the interview. Everything else new is on.

## Unknowns to try first (cheap, before the art)

- **BLP:** a BLP written by our own `blp.py` loads in the game (DXT1 and DXT5).
- **Zone numbers:** the zone number in each terrain chunk matches `C_Map.GetAreaInfo` names on Forever.
- **Fades:** `SetGradient` alpha on bent pictures (it worked for the parchment edges).
- **Masks:** whether masks follow bent pictures. Probably not; the plan does not need them.
- **Memory and speed:** with about 600 pieces and some 100 pictures loaded.

## Unknowns on the road to parity (to try before the milestone that needs them)

None of these has been tried on Forever. The function names are where to look first, not promises that they exist here.

- **From a map's percent to a place on the globe (G7).** Almost every mark comes as a map and a percent across it (flight points, quest marks, icons, other addons' pins). Routes already turns these into world yards; the globe needs the same for every zone map. Try `C_Map.GetWorldPosFromMapPos` against Routes' own figures.
- **Resizing (G6).** Full screen is about four times the picture: how many pieces, and how many milliseconds.
- **The game's quest areas (G8).** The map draws them with a frame type of its own. Try whether one can sit anywhere but on a flat map; if not, the globe shows a place and a ring.
- **Quests on offer (G8).** What Forever's map shows for them, and from which function.
- **Others' positions (G9).** `UnitPosition` for party and raid members outdoors, and whether it comes back secret in a fight (secret values exist on Forever: anything read must go through `issecretvalue` first). Built so that a secret or missing place shows no mark; still to be seen in a fight.
- **G6 to G9 in the game.** All four were built in one run on 2026-11-21 and checked only offline (`tools/lua_globe.py`). Each milestone's note above lists what to look at first.
- **G10 to G14 in the game.** The same: built in one run on 2026-11-21 (0.10.0), checked only offline. What was found out for each unknown below is in its milestone's note; whether it holds in the game is still to be seen.

## Added after the first look (2026-11-21, 0.5.1)

- **The Deeprun Tram.** Routes (Thread) knew only the boats and zeppelins of the game's taxi table. The tram runs through a map of its own (369), entered at a door in each city, and each door is one of the game's area triggers: 2173 in Stormwind, 2175 in Ironforge, their places read from the game's `AreaTrigger` table by `tools/crossings.py` (`BY_HAND`; which trigger leads where is told by hand, since only the server knows). It is a crossing of kind `tram` in `Crossings.lua`, for the Alliance, so the planner takes it ("Take the tram from Stormwind to Ironforge") and the globe marks both stations with a dashed line between. Guessed: a minute's ride, half a minute's wait, and the walk through each city from the nearest ground the planner knows. **Others like it** go in the same list once we know which they are: the game's files do not say where a door leads, so each needs naming (and, for a lift, marking in the game with `tools/marks.py`).
- **Lifts.** Asked for as "others like the tram". A lift's platform is moved by the server, so no file says a lift runs somewhere; but the Great Lift and the lift of Freewind Post ride in a tower that is a building model (file 112647, placed twice on Kalimdor), with a deck at the top and one at the bottom. `tools/lifts.py` finds each placing of a model named in its `TOWERS`, takes the two largest flat floors as the decks and the walkable ground nearest each as the ends, and writes the lines into a part of its own in `tools/hand_links.txt` (`python lifts.py write`, then `links.py 1`, `pack.py 1`). The 30 seconds for wait and ride are a guess. With them Freewind Post is reached at all (it was not), and Crossroads to Gadgetzan is 20.0 minutes, was 24.5. For showing, `pack.py crossings` lists every lift of `hand_links.txt` in `Crossings.lua` (`ns.Lifts`: these two by name, Thunder Bluff's four with none), Routes offers them through the base's new `Trails:Lifts()`, and the globe marks them (`mark_lift`) from the zoom flight points show at. The Undercity's lifts are still unknown: they lead to floors inside the city, which the planner does not have.
- **The Maelstrom.** An ink whirlpool at the middle of the Great Sea (latitude 0.05, longitude 0, 0.40 across), one more ink piece of the world (`Art/decor_maelstrom.blp`). `tools/globe_art.py` draws it itself (`maelstrom_drawing`); a hand-made `art/PatchwerkForever_Thread_Globe/globe/maelstrom.png` is used in its place when there is one (the prompt is in `art/PROMPTS.md`). Its name is under it, and The Great Sea's name moved south.
- **What is explored (G10).** How the game says a place is discovered (`C_MapExplorationInfo`: by picture, or by area at a position), and whether that can be matched to our terrain chunks' areas. *Found:* by picture, and each picture's areas and rectangle are in the game's tables, so it can be matched.
- **Blanking land on a bent picture (G10).** Masks probably do not follow bent pictures. Two ways to try: plain paper pieces laid over blocks of unexplored chunks (cheap, blocky edges), or one small see-through picture per place (smooth, several MB). *Taken:* the second, 2.3 MB.
- **Rares and treasures (G11).** Whether Forever shows any on its map, and `C_VignetteInfo` for their places. *Found:* the functions are there; whether the world has any is for the game to show.
- **Flat maps by number (G12).** `C_Map.GetMapArtLayerTextures` for a dungeon's or city's pictures, drawn in our window. *Found:* cities and battlegrounds only.
- **The pin library (G13).** Which pin addons exist on Forever and whether they use HereBeDragons; whether its add and remove calls can be followed without touching its insides; what of a pin (icon, tooltip, click) can be shown in a second place. *Found:* RareScanner, RXPGuides and Questie (a copy of its own) use it; its calls can be followed; a pin's picture, tooltip and click are its frame's own.
- **The map key (G14).** Giving the key to the globe without the game's "action blocked" errors (a binding of our own set over the key, outside a fight), and following the game's own "show on map" calls. *Built that way; untried.*
- **Memory (G14).** With 15 MB of pictures and detail loaded on demand. *Decided:* no split (decision 2 of the run to parity); the game's memory figure for the addon is still to be read.

## Added after 0.10.0 was built (2026-11-21, 0.11.0)

Asked for before the test of 0.10.0: prompts for variations of the drawings, the drawings "a little opaque" (asked which way: both a wash under them and the ink a little faded), and an aging effect.

- **Variations of the ink drawings.** Where the same kind of drawing stands twice on the globe, the second is made from `<kind>2.png` when there is one and the third from `<kind>3.png` (`decor_sources` in `tools/globe_art.py`); without one, the second uses the first's picture. Every second one of a kind faces the other way: `flip = true` in `Art.lua`, and the addon mirrors the picture, so no second file is written for that. The second serpent is the hand-made `serpent2.png`. Places are kept on the sea for a third ship, a kraken, a whale and a wind, each on the globe only once its picture is made. The prompts are in `art/PROMPTS.md`, under Variations.
- **The drawings' wash and fade.** An ink piece was the ink alone, clear everywhere else, so the sea's mottling showed through a serpent's body. Now the tool works out the drawing's body (what its outlines close in, as far as that is near ink, and wherever the ink is dense) and lays a pale wash of bare paper under it (`WASH_SHOWS` 0.34), and the darkest ink shows at 0.80, was 0.92 (`INK_SHOWS`). `tools/world/look_decor.png` shows them on the sea's colour.
- **Aged paper.** Two pictures of our own from `tools/globe_fx.py`, on two layers of the globe over the map, the ink and the blank paper (`Effects.lua`; the setting Aged Paper, on as it comes). `age.blp` is the whole sphere at once, 512 x 256, made on the sphere itself: yellowed varnish, grime at the poles, 13 water stains with broken tide lines, 16 clusters of foxing, and paler rubbed patches, most along the equator. `wear.blp` is a square of 256 that repeats, laid twelve times round: hairline cracks, specks, and at its edge the seam between two strips of paper, set half a strip along so that no seam runs down the middle of a continent. The stains fade out between 3.5 and 6 times the picture's size, the small things between 1.8 and 3.6 (their pixels would show). Cost: with the whole globe in view, about 260 pieces more (193 before). `tools/world/look_age.png` shows both. To look at in the game: how strong it is over land and sea, whether the cracks' repeating is seen, and the drawing time in the numbers under the globe.
- **Size:** 15.0 MB with these. Each new variation drawing adds about 0.35 MB. The 15 MB agreed was reached; the user, asked, said "it may grow" (2026-11-21), so there is no fixed limit now: say what a thing adds when it is large.
- **A ring border in place of the stand** (asked for 2026-11-21, as the ring the world sits in on the game's logo): a prompt in `art/PROMPTS.md` for a golden ring of our own in that manner, saved as `border.png`. `ring_picture` in `tools/globe_art.py` uses it before `ring.png`, and the globe's layout follows the picture (`ns.RING`), so nothing else changes. Not made yet.
- **The family's names turned round** (2026-11-21): the name first, the kind after it in brackets, "Patchwerk Forever: Globe (Thread)". Titles, options pages, READMEs, changelogs, tools and these notes all say it that way now; folders, commands and saved data are unchanged.

## 1.0.0, made ready for release (2026-11-21)

Asked "prepare for release to curseforge", the user said the Globe is part of it, as 1.0.0. So:

- The TOC says 1.0.0 and no longer "Not released yet"; the changelog's 1.0.0 entry describes the whole addon, since it is what CurseForge shows for the first file. `tools/release.py` no longer holds it back (`"held"` is gone), so the base's README must name it, and does.
- Now named in public: the base's README and 2.8.0 entry, Routes' and Tracker's READMEs and pending entries, the repository's README.
- **Icon and logo:** the prototype's blue ball is replaced by a patch of the family's kind, a globe on its stand (`globe` in `tools/art.py`). A prompt for a painted one is in `art/PROMPTS.md`; an `art/PatchwerkForever_Thread_Globe/icon.png` takes its place.
- **The CurseForge project is the user's to make.** Its fields are in `release/NEW-PROJECTS.md`. Once its id and slug are in `tools/curseforge.json`, `python upload.py globe` sends the file.
- **Not there yet:** pictures for the listing (screenshots are taken in the game), and `border.png`, so the stand is still what is drawn.

## 1.1.0 (2026-11-22)

- **The ring**: `border.png` (a brass ring with the four compass points, no stand) took `ring.png`'s
  place. `tools/globe_art.py` cuts it as before and the globe lays itself out from `ns.RING`; the
  suite works out what to expect from those numbers, with or without a stand. Where this document
  speaks of the ring and stand, the stand is now only there when the picture has one.
- **Zones colored by level** (`Wash.lua`): the whole-zone paper patch of the Covers, tinted by the rule
  the hover text uses, in a layer of its own over the map and the blank paper and under the wear, the
  marks and the names. Levels are asked a few zones at a time while the globe is open. Zones with no
  cover patch (the cities, a few small areas) get no wash. Off by default.
- **Guild members and friends** (`Social.lua`): a source of marks, one a zone with a count, from
  `C_Club` (the guild) and `C_FriendList`. Both off by default.
- Checked offline only.

### Borders and blank paper, smoothed (2026-11-22)

The game knows a place's zone, and its piece of a zone's map, only by the 33-yard chunk, so every edge taken
from it is a staircase. Three things were stepped and are now smooth, all in the tools:

- `globe_art.py`: `smooth_zones` blurs each zone a little and gives a pixel to the strongest (`ZONE_SOFT`),
  before the borders are painted and the outlines traced. An outline is then rounded along its length
  (`rounded`, `RING_ROUND`) and written four points to a pixel (`FINE`; `per` in Zones.lua is 256).
- `globe_explore.py`: a piece's paper has two pixels a chunk (`FINE`), its edges rounded the same way
  (`rounded`, `EDGE`), reaching a little past its edge so two leave no seam (`GROW`, `FADE`), and the
  coast is the detail pictures' own land (`fine_land`). The whole zone's sheet has a pixel a chunk.
  Art/Covers went from 2.3 MB to 7.5 MB. Nothing in the addon's Lua changed for any of this.

### Fog for blank paper, and cheaper drawing (2026-11-22)

Asked for by the user the same day: "adjust the Paper for the fog of war to look like fog instead of
paper", and "frame drops while interacting".

**The fog** (`globe_explore.py`, `Explore.lua`; the setting is now **Fog Of War**, its key still
`globeExplore`).

- One field of billows is made for each continent (`mist`: three sizes of blurred noise, `BILLOWS`, lit
  a little from one side, `RELIEF`; pale blue-grey, `FOG_LIGHT` to `FOG_DEEP`), so the fog runs on
  unbroken from piece to piece and zone to zone. A piece's picture is its part of that: whole over the
  piece, thinning out to mist for a few chunks past its edge (`MIST`, further where the fog is thick),
  and thinning over the water at the shore (`SHORE`).
- A pixel a chunk again (`FINE = 1`): fog has no edge to keep sharp. Art/Covers is 5.3 MB.
- A zone's file now holds three kinds of cell: `whole` (the fog over the whole zone), `shape` (the
  zone's flat shape in paper's colour, which only the level wash uses: `Wash.lua` tints it), and the
  pieces.
- A zone of which nothing is discovered is under its one sheet at every zoom (it gave way to its pieces
  close in, which showed the mist of each piece's edge as seams within a zone). That is one picture a
  zone for most of a new character's world.
- The fog of an undiscovered piece reaches a few chunks into a discovered neighbour, as mist.

**The drawing** (`Globe.lua`, `Effects.lua`, `Explore.lua`). Measured first, in the offline stand-in with
a sampling hook: three quarters of the time went to deciding what is seen and how finely to cut it
(`Visit` and what it calls), and the aged paper, the wear and the cloud shadows tripled the number of
pieces zoomed out. What was done:

- Each layer is cut only as finely as it needs (`CURVES`: the soft overlays, the fog and the wash bend
  with far fewer pieces than the map).
- A piece keeps how far it reaches (`reach`, `chord`), so one wholly behind the globe or out of the
  window is passed over with its whole tree at once; a zone's fog likewise (`G.InView`).
- A corner is worked out once a drawing and shared by the pieces that meet at it (`Corner`); the eye's
  basis is nine numbers, not a table (`Look`); no tables are made while drawing.
- The cloud shadows are walked only while they are drawn (`state.clouds`).
- Pieces that hold no texture any more are forgotten now and then (`Thin`, in `Tidy`).

In the stand-in: the whole globe 857 pieces to 509 and about 9.4 ms a drawing to 5.5; a continent 1,578
to 836 and 12.5 ms to about 5.5; a zone 6.5 ms to about 3.3; closer in 3.8 ms to 1.0. Not measured in
the game.

### Thin fog, and the painted map as the fog of war close in (2026-11-22)

The user, on seeing the fog in the game: it "still doesnt look great. set the opacity of the fog down to
maybe 30%", and "I want the custom map to also be part of the fog of war, but only at close zoom where
the globe transitions to the ground maps". Read as: zoomed in, undiscovered land keeps the painted map
where discovered land shows the minimap's pictures.

- **Fog Opacity** (`globeFog`, a slider under Fog Of War, 10% to 100%, 30% as it comes): the alpha the
  fog's patches are drawn with (`Explore.lua`). The pictures are as they were.
- **The ground kept off undiscovered land.** A ground picture is the game's own file, so it cannot be cut
  to a piece's shape; it can only be shown more or less, evenly between corners (`Fade`, as a tile at
  the coast already fades out to sea). So `globe_explore.py` writes, in Covers.lua (`ns.COVER_POINTS`),
  whose piece the land is at each corner of a quarter of a terrain tile (`POINTS = 4`; the owner most of
  the 16 chunks round the corner have). `Explore.lua` gives each ground picture a `Fade` that is 1 at a
  discovered corner (or no piece's) and 0 at an undiscovered one, and a `Cut` that says of each piece of
  the picture: none of it shows (left out, no texture), cut it smaller (until it lies between four
  corners), or cut it smaller while large (it fades toward one corner). `Globe.lua` asks `pic.Cut` once
  a piece (`p.cut`) and has `G.Forget(pic)` to cut a picture afresh when what is discovered changes.
  The edge of the ground is so a soft one about 133 yards wide, near the fog's own mist.
- Only pictures for which something changed are touched (`pic.veil`, a bit a corner), and never within
  a drawing (from the 'frame' hook). Parchment style only; with Fog Of War off the ground is as before.
- A piece discovered while you look: its fog fades over 1.6 s, its ground comes in at once.

## 1.2.0: a quest log beside the globe (2026-11-26)

Asked for as "a quest journal" in the Globe's map, as a side panel like the world map's quest log. Asked
which list, the user chose the player's quest log with Dungeon Journal (Stitch)'s list under it. This
replaces decision 5 of the parity interview ("no quest log of the globe's own"): the globe now has one,
and Tracker (Thread)'s list beside it stays as it was. The other choices, asked the same day: inside the
window at its right, the picture narrower beside it; off as it comes (Show Quest Log, `globeQuestLog`);
a click shows the quest on the globe and picks out its mark, and routing is in the right-click menu;
Tracker Beside The Globe goes on as before, outside the window. Later the same day the user changed that:
"now that the quest log is part of the globe, lets leave the tracker in place and no longer move it to the
globe panel", and it "should now be behind the globe". So the dock is gone from `Quests.lua` with its
setting (`globeTracker`) and its Route menu entry; the tracker keeps its own place and strata (LOW), under
the globe's window (HIGH). Tracker (Thread)'s `PatchwerkForever_Thread_Tracker_Dock` is left in place,
unused by the globe.

- `QuestLog.lua`: the panel, its rows (headings, quests, objectives, the journal's stops), the menus and
  the two keys (Show Or Hide The Quest Log, Next Quest In The Quest Log). The journal's stops are what its
  reader (`fdj`) gives the base's `Guides`, read again every 3 seconds while the panel shows.
- `Globe.lua`: `ns.GlobeSide(w)` keeps room at the window's right; the picture is anchored at the
  window's left, its smallest size and full screen leave the room, and a window too narrow is widened.
- `Quests.lua`: the quest picked in the panel is drawn as the one routed to (larger, ringed);
  `ns.QuestRoute` is what a click on a quest's mark does, for the panel's Route To Quest.
- Checked offline only.

## 1.3.0: the ideas pass (2026-11-30)

All of `GLOBE-IDEAS.md` (36 ideas, written by an Opus agent and checked against Forever's API docs), asked for as
"happy with all of the ideas ... we can go ahead with these changes". Built in the ideas file's order, checked
offline (`tools/lua_globe.py`, a step for each group), built into the game; not tried in the game.

- **New files**: `Chart.lua` (chart lines, tide, scale bar, cartouche, hour circle), `Sky.lua` (night side, lamps,
  ships under way, dock board), `Flights.lua` (flight network, a flight under way, at a flight master), `Hearth.lua`
  (the hearthstone, places by name), `Measure.lua`, `Find.lua` (Find A Place, saved views), `Story.lua` (deaths,
  levels, ground walked, the ledger), `Together.lua` (pings, routes and views shared, by addon messages),
  `Photo.lua` (photo mode, the desk), `Comfort.lua` (fade while moving).
- **Globe.lua**: three new layers (`chart` with the paper's age, `tide` with the ink drawings, `night` with the
  clouds); glides that pull back (`MOVES.LIFT_OUT`); Turn When Left Alone; curved names (`Curved`) and name
  backing; new hooks `input`, `drag` (Alt-drag), `tools`, `goto`; a Tools button; `ns.Toggle(on, eased)`, so only
  a close by hand is eased (Escape and the code close at once). The main chunk is at Lua's 200 locals: new
  things go in tables.
- **Marks.lua**: Mark Size; new marks inked in and new lines drawn along (`born`; a source's first list and a
  `plain` source are not); `relight` marks; `Marks.Hot()`; a line's own `step`.
- **The base and Routes**: `Trails:Flights()` in the base, and `Flights` in Routes' `Share.lua` (from the loaded
  map data's `M.flights`). Neither version was raised: both wait for those addons' next release.
- **Pictures**: `tools/globe_more.py` draws all the new ones into `Art/Fx` (1.9 MB), the land from
  `world/globe_base_*.npz` and the layout in `Art.lua`, so it needs no game files. The cartouche, dial, desk and its
  things are stand-ins a hand-made picture can replace.
- **Saved data**: `ns.Kept()` (views, flight times, departures) and `ns.Mine()` (deaths, levels, steps, flights) in
  `PatchwerkForever_Thread_GlobeDB`.
- **Changed from the ideas**, for want of the game or the base giving it: no NPC or service search in Find A
  Place; Measure's time is on foot and riding, not Routes' planned time; the hearthstone's tooltip has no time to
  the next stop; unknown flights are fainter, not dotted (lines are costly); at a flight master the way is drawn
  straight, not by its stops; the sea names are spaced, not italic; the Lunar Festival is a red candle, not
  lanterns; a view is shared by addon message and `/globe shared`, not a chat link; anyone in a group can share
  a route; the ledger counts the ground walked, not Plainsrunning's yards; saved views have key bindings to set,
  not Ctrl+1 to 4; whispers are a Ctrl-click on a guild mark (a click still fits the zone).
- **To look at in the game first**: letters turned by `FontString:SetRotation` (where they turn about); the frame
  time with the flight network, the ships (they redraw the globe once a second) and the stipple; the calendar's
  holidays; `Screenshot()` and `TakeTaxiNode` from the globe; addon messages in a group; the stand-in art.

## A dungeon's map as the first view: your position, and what a route inside would take (2026-12-13, 1.11.0)

Asked for on 2026-12-13: "when in a dungeon can the first view opened be the parchment map version of the dungeon, and accounting current position in the dungeon, and possible routing." The map itself is 1.5.0's (`Rooms.lua` from `tools/globe_rooms.py`, `Inside.lua`), and it already opened by itself in a dungeon. This adds your position and the parchment look; the route is not built, and why is below.

**What the game gives inside a dungeon** (read from the game's files and the `forever` branch of the interface source; not tried in the game):

- *Which dungeon*: `GetInstanceInfo()`'s eighth answer is the map's number, the one `Rooms.lua` is keyed by.
- *No map of its own*: the game's table of maps (UiMap) has 60: the world, 4 continents, 51 zones and cities, 4 others. None is a dungeon. So `C_Map.GetBestMapForUnit` gives the zone outside or nothing, `C_Map.GetPlayerMapPosition` has no map to answer for, and the game's own frame that draws units on a map (`UnitPositionFrame`, which the world map uses for your group) has no map to draw on either.
- *Your position*: `UnitPosition` is the only source. The interface source documents four numbers for every unit and says nothing of dungeons; the same words stand in the retail game's source, which gives nothing inside a dungeon. So only the game can say. `Inside.lua` takes both answers, and keeps what it was given with the saved data (`instancePlace`: the map, whether a position was given, the position to the yard, and whether a room's picture lies there), so it can be read from the saved file after one visit.
- *Your height*: none (`UnitPosition`'s third number is not a height on this client). A map's floors are bands of height worked out from the rooms, and a cave has many: Molten Core has ten. Which one you are on can be told only where one alone lies under your position (38% to 92% of a dungeon's area, counted by the pictures' boxes), so the map does not take floors off by itself: in a cave that would hide the higher parts of the cave. The Floors button stays by hand.
- *The part you are in, by name*: `GetSubZoneText` and `GetMinimapZoneText`. Not used yet (see below).

**Built** (`Inside.lua`, a few lines of `Flat.lua`):

- With a position, a dungeon wider than 420 yards opens round you (420 yards across), and the map keeps you in its middle until it is dragged; **Where I Am**, or opening the globe again, takes it back. A smaller dungeon opens whole and lies still, and follows you once zoomed in. A position more than 60 yards outside all the map has is not taken for a place in it (should the game count a dungeon's places another way than `globe_rooms.py` does): the map then opens on its middle, and the saved data says the position was off the map.
- Without one, the map opens on its middle with the words "The game does not give your position in this instance."
- A dungeon's map follows **Map Style**: with Parchment its pictures lose their colours and are drawn in brown ink on paper (`SetDesaturated`, a tint, the paper showing through a little); with Minimap Pictures as before. This is a reading of "the parchment map version": if the minimap's colours were meant to stay, it is the `ink` line in `ns.InsideLay`. A building's map out in the world keeps the minimap's colours, like the ground under it.

**To try in the game:** whether the arrow shows in a dungeon (then the game gives a position there) or the words do; whether the arrow stands in the room you stand in (the one-model dungeons, the Stockade and Molten Core among them, are laid out from the world's middle, which was never tried against the game); how the ink reads on the paper; how following feels.

**If the game gives no position**, the next step is the part you are in by its name: the game's table of the names of a building's rooms (WMOAreaTable) says which rooms each name covers, so `globe_rooms.py` can write a name's number beside each picture, and the map can open on the rooms whose name the minimap shows and mark them. Not built before the game has answered.

**What a route inside a dungeon would take.** Routes (Thread) plans on map data for Kalimdor, the Eastern Kingdoms and Zephra's Isle; `INTERIORS-BLUEPRINT.md` leaves dungeons out ("maps of their own with no ground data"). A real route needs all of:

1. *A position inside*, from the game (above). Without it there is no start and no following.
2. *Map data for each dungeon*: 45 dungeons and raids are in `Rooms.lua`. `tools/walls.py` walks every floor a character can reach from the open ground of a continent; a dungeon has no open ground to start from, so the walk starts at the door inside (the game's table of doors, AreaTrigger, as for the tram), and its floors go on levels as 1.6.0's do. Packed as a data addon of its own, loaded on demand like the continents'.
3. *The planner on a map that is no continent*: `Planner.lua`, `Levels.lua` and the trail take a continent's number today.
4. *Somewhere to go*: this game's files have no bosses' places (no dungeon journal), and QuestieDB gives no coordinates inside a dungeon. What can be routed to: a pin put on the dungeon's map by a click, the way out, a member of your group; bosses only from a list made by hand.
5. *Drawing it*: the marks layer has no place for a dungeon (`ns.FlatProject` is for maps that lie in the world); a dungeon's map needs a source of its own for the route's points, by level.

None of that is built, and no stand-in for it: a straight line through walls is not a route.

**Still open from Routes 1.6.0:** on a building's map out in the world the route is drawn already, over all its floors. Drawing each part on its own floor needs a way from Routes' levels to Globe's floors, and there is none yet: a level is the lowest free copy of the grid a place was laid on, a floor is a band of height in one model. Either `walls.py` writes each level's height where it lies, or `globe_rooms.py` learns the levels.

## Quest areas (2026-12-13, 1.12.0)

Asked for as "globe needs quest area overlaying on the map". `QuestAreas.lua`, settings `globeQuestAreas` (Show Quest Areas, on) and `globeQuestAreasOf` (Quest Areas For: `all`, `tracked`, `one`).

**Where the areas come from.** The game draws a quest's area with a frame of its own kind (`QuestPOIFrame`: `SetMapID`, `DrawBlob`, in `Blizzard_SharedMapDataProviders/QuestBlobDataProvider.lua`), flat, inside that frame only; nothing gives an addon the shape, and `C_QuestLog.GetQuestsOnMap` gives one point a quest. So an area is worked out from QuestieDB's spots, through the base's `QuestDB.Spots(quest, 'objective', n)`: spots within 150 yards of each other (by a chain of them) are one area; its outline is the hull round them, 45 yards outside, corners rounded. At most 6 areas an objective and 60 in all. Without QuestieDB there are none and the ring round the selected quest's place stays (`ns.QuestHasArea` tells `Quests.lua`).

**How they are drawn.** Not through `G.Draw`: an area is no picture cut in four. Its own pooled pictures on the canvas (`ARTWORK` 7, with the lines): a plain white one for each part of the inside (the area's middle and two or three points of its outline, by `SetVertexOffset`), and the line's picture for each stretch of the outline. Every point goes through `G.Seen`, so the area lies on raised land. Strength is in the colour's alpha alone (the one-alpha rule of 1.11.1). They come in between a radius of 420 and 660 points, and are drawn on a city's flat map through `ns.FlatProject` when wholly on it.

**Choices that were mine, not the user's words:** all quests by default with the selected one stronger; the game's quest blue; 150 and 45 yards; a hull, which shades the bay inside a curved shore too.

**A click on an area, and a quest's details (asked the same day):** "quests and quest area should be switched on by default. next, when clicking on the area open the quest and quest details, much like the quest journal, with all of its features". Both settings were on as they came already; the user's saved file had `globeQuests = false`, so `QuestAreas.lua` turns `globeQuests` and `globeQuestAreas` on once (on `ADDON_LOADED`, kept as `questAreasOn` in the saved file). A click on an area (`ns.QuestAreaPress`, asked by `Marks.lua`'s press after its marks, so a mark on an area keeps its click, and so a flat map's swallowing of presses does not shut the areas out) or Fit by key opens `ns.QuestDetails(id)`: the quest log panel is shown and its list gives way to the details, in `QuestLog.lua` itself (no new file, so a `/reload` takes it in). They follow the game's own quest details (`Blizzard_UIPanels_Game/Mainline/QuestInfo.lua`, `QuestMapFrame.lua`): `GetQuestLogQuestText`, `GetQuestLogChoiceInfo`, `GetQuestLogRewardInfo`, `GetQuestLogRewardMoney`, `GetQuestLogRewardXP`, `GetQuestLogRewardTitle`, `C_QuestInfoSystem`'s spells and currencies, `C_QuestLog.GetSuggestedGroupSize`, `GetRequiredMoney`, `GetQuestTagInfo`; they read the quest selected in the game's log, so it is selected for the reading and the one before selected again. Abandon asks in the panel, not by the game's `StaticPopup` (which an addon's call would taint), then `SetAbandonQuest` and `AbandonQuest`, as the game's `QuestMapQuestOptions_AbandonQuest`. The game's words are read from its globals (`QUEST_OBJECTIVES`, `REWARD_CHOICES`, `ABANDON_QUEST_CONFIRM` ...), with the English as a fallback. Quest Details in the right-click menu no longer opens the game's own quest log. Choices mine: a click in the list opens the details too (as the game's quest log does); the buttons' places; reputation and the giver's portrait left out (the classic quest log shows neither).

**To try in the game:** whether `GetQuestLogRewardInfo` and the others take the quest from the selection on this client (they are read both ways); that Abandon works from an addon (it is not a protected function in the game's documentation); how the blue reads on the parchment and on Minimap Pictures, and whether the areas are too many with a full quest log (then Tracked Quests as it comes); whether QuestieDB's spots put the areas where the game's own map has them; the cost with twenty quests in view (`/globe stats`: the marks' part of a drawing).

## The quest log as a journal (2026-12-13, 1.13.0)

Asked for after 1.12.0 was committed: "the quest log and quest info can be better designed, consider an animated opening of a journal to view the log and quest details, with an overview of the area where the quest it, potentially the quest target, etc." `QuestLog.lua` rewritten; `globeQuestLog` keeps its name and now means the book is open.

**The book.** A shade over the picture (`dim`, half dark, takes the mouse and the wheel, a click on it closes the book) and on it the book, 3:2, at most 95 percent of the picture, so the globe's picture keeps its size (`GlobeSide(0)`; the window is no longer widened). Under the pages: the open boards and a shadow; over them: the ribbon, and the two leaves that turn. **Opening** (0.9 s; shutting 0.5 s, the same backwards): the shut cover in the middle of the picture slides left as it swings over the spine; its width is `cos` of its angle, its far edge a little taller by `SetVertexOffset` (7 percent of the height times `sin`), darker as it turns from the light; past upright it shows its inside (`cover_in`) and lands where the left board and page are, which come in under it; then the words. **A page turn** (0.45 s) when another quest is selected: a leaf of the right page swings over, and the right page's words come again under it. Strength of the leaves in the colour's alpha alone (the one-alpha rule). With Reduce Motion, none of it moves. Step Out (`Globe.lua`'s 'back' key) closes the book first (`ns.QuestLogClose`); while the book is there (`ns.GlobeCovered`) nothing on the globe is pointed at (`Globe.lua`'s zone under the pointer, `Marks.lua`, `Places.lua`, `QuestAreas.lua`).

**The left page.** The list as before, in ink colours (a quest's level colour darkened, headings red-brown), the selected one marked by the ribbon's end. A click selects (the page turns) and no longer turns the globe; Show On Globe (page or menu) closes the book and turns it. A Dungeon Journal stop closes the book and turns the globe, as before.

**The right page.** Title, then kinds and status; then side by side an **overview** and a **portrait**; then Objectives, Description, Rewards scrolling; at the foot the six buttons in two rows (Abandon asks on the page, as in 1.12.0).
- The overview: `ns.QuestAreaShapes(id)` (`QuestAreas.lua`, whether areas show on the globe or not) gives the quest's areas still to do and their spots; the box round them (and the turn-in when within 1,500 yards), a quarter more, at least 500 yards, to the overview's shape. Under it the zone's own map (`Marks.ZoneMapAt`, then `ns.FlatDescribe`, from `Flat.lua`), its tiles cut to the box, grey and sepia; a zone with no picture gets the continent's map. The areas are shaded (pieces by `SetVertexOffset` from the fan `QuestAreas.lua` makes) and outlined (`CreateLine`), the spots are dots, the turn-in a yellow ?, you a red dot. Without areas: where it is turned in, else `Guides.QuestPlace`. A click closes the book and turns the globe to the box's middle.
- The portrait: the first objective still to do, from `QuestDB.Objectives`: a creature (kind 1 or 4) as itself; an item by the creature that drops it most (`ItemDrops[1]`, with its rate); an object by a gear. A `PlayerModel` with `SetCreature`, turning slowly, in the gold ring, masked round; its icon stays until `GetModelFileID` says the model is there (3 s at most). Levels from `NpcLevels`. Under the overview, "Turn in to" the name of `Spots(id, 'turnin')[1]`.

**Pictures**: `tools/globe_journal.py` makes `Art/Journal` (pages, cover, its inside, boards, ribbon, ring, shadow). The six painted ones (prompts in `art/PROMPTS.md`, "The quest journal") were taken in the same day from `art/PatchwerkForever_Thread_Globe/globe/journal/`; the painted pages came with the book's leather edge round them, so the tool cuts them to the paper before halving them. Without them it makes stand-ins from the base's parchment and leather. The ring's hole is three quarters of it across: the creature's model is 0.6 of the ring, inside the hole.

**Choices that were mine, not the user's words:** the book over the picture and not beside it; that a click in the list no longer turns the globe; the times; the overview's box; the portrait's choice of creature; the stand-in look.

**To try in the game:** whether `SetCreature` takes a QuestieDB creature id on this client and how a model sits in the ring (camera and size); the cover's swing at 60 frames a second; the tiles' sepia on real zone maps; that the mask from `TempPortraitAlphaMask` exists on this client; how the words read on the stand-in pages.

## The 25 cycles (from 2026-12-25, 1.14.0)

The queue, the scores and the choices are in `GLOBE-CYCLES.md`; here is how each was built and why.

**1.** **The globe is the hero.** The ring's painting is redrawn by `slim_ring` in `tools/globe_art.py`: the painted band, studs and points at 0.56 of their size round a hole a third larger, the stretch from stud to stud laid three times more in each quarter so that nothing is drawn out, the joins in the middle of a stud. `Art.lua`'s numbers follow, and with them everything laid by the ring. `Table.lua`: `ROOM` 0.95, `MAT` 1.03, `QUIET` darkens the cloth; `Things.lua`: `DAY` 0.80 is the one number P8 asked for. `ns.FaceMe` (`Globe.lua`) turns the globe once a session. Only `ring.blp` and `ringshadow.blp` were rewritten: no picture more.

**2.** **You, and what is next.** `Next.lua` is new: `ns.Next()` gives the one place you are going to, in a fixed order (what the planner says in `Following`, whose key ends in the place; the tracked pin; the chosen quest; My Route's first stop; the guide's step; the quest the game's arrow is on), looked up at most twice a second. The ring is a mark of its own source under the others; the label and `ns.PointTo` are laid at each drawing after the marks. `ns.PointTo(rank, fn)` and `ns.Away(map, x, y)` are shared: later cycles use them. Three small pictures of ours (`mark_you`, `mark_next`, `mark_point`, `tools/globe_marks.py`), which can now write only the ones named.

**3.** **Marks that lie on each other.** `Marks.lua`: what a drawing keeps is settled first, then drawn. Two marks crowd by their own sizes (`TOUCH`, never nearer than 18 points), and a named one crowded out by another is kept in the winner's `more` when both are of rank 24 or higher (gathering spots, other addons' pins and lifts are thinned without a count, as before). `Fan` draws the open stack round the one pointed at, after 0.12 seconds. A mark within 26 points of your place is drawn beside it. With keys, the mark Next Mark last turned to is the one meant even when it stands a little aside (`aimed`). No more pictures are drawn at rest than before: only the counts.

**4.** **Names.** `Names.lua` is new and runs after the marks and the next stop are laid. Zones' names, the nearest to the middle first, are tried at thirteen places from their own (the one used last first, so they stay put), against the marks, your arrow, the next stop's words and the names already laid; one with no room even so gives way to the others. A curved name is weighed letter by letter with the lines too, only once the globe rests, and moved by tenths of a radian of latitude when that leaves clearly less in its way (`label.north`, read by `Curved.Paint`). The next stop's words take whichever of the ring's four sides has the fewest marks.

**5.** **Words on panels.** `ns.WORDS` and `ns.PanelWords(fs, kind, ground)` in `Globe.lua`: a title of 15, a line of 12, small words of 11, each in a color for dark stone and one for paper; `lua_globe.py` holds each to a contrast of 5 to 1 or better. The map's lettering is kept for names on the globe, the zone's scroll and the ledger's title. The quest log keeps the game's own quest fonts, multiplied by Text Size (`Font`), and `Room` gives its rows, headings and page heads as much more room. A mark's number is dark where its disc is pale (worked out from the tint). This settles P5, P7 and P10 of `GLOBE-TABLE-BLUEPRINT.md`.

**After the five-cycle review.** `Marks.Room` holds what is taken in the picture (marks, your arrow, counts, words): the next stop's words, the way pointers and the names each look there for room and then take it. `minor = true` on a mark says it is small fry (a herb, a lift, a moving ship): crowded out without a count, and names may lie on it; rank only says who wins. The curved names' search runs only once the globe rests, never while it is dragged. My Route's next stop is asked of its own reader, which knows of stops skipped or put first.

**6.** **The first opening.** `Welcome.lua`: a panel of the board (`ns.GlobePanel`, left field, under the level key), shown at the first `show` where `Kept().welcomed` is not set, never in a fight. The five steps are ticked by watching the globe itself: how far it was turned and zoomed by hand (not while it glides), a press on a zone, a step out, a mark pointed at. The words follow what is used (`G.ByKeys`, `ns.PadState`), with the player's own bindings. The old way, a page of help in chat (`/globe help`), stays.

**7.** **The buttons.** `Bar.lua` lays all eight: `ns.GlobeButton(window, id, words, click, tip, key)` makes one, and `ORDER` says which group it is in and where in it. Until now four files each set their own at fixed points. A button is as wide as its word. The scenes on the board repeat eight of them on purpose: the pictures are the shortcut for who knows them and are gone once zoomed in, the buttons are always there and have words. That is settled; nothing was taken away.

**8.** **The Show menu.** `Show.lua`: looks first (`LOOKS`, which set only what is in `LOOKED`: marks, fog and the level wash, never light, table or lettering), then ten groups of at most seven boxes. A look is no setting: the one the settings match is ticked, and a box changed by hand makes it your own choice. What was there before a look is kept in `Kept().own`.

**9.** **The options.** `Core.lua`: the tool's own page is the everyday one; a setting's `page` puts it on another. The Show menu takes its words from the same list (`ns.NameOf`), so the two cannot drift apart. Folded settings (`FOLDED`) are still asked for by their old key: `ns.Get` gives what was saved under it until the player changes the one it went into. `Kept().folded` marks that this was done once.

**10.** **Pointing at things.** `Tip.lua`: `ns.Tip(owner, anchor, { name, what, lines, far, does, byMouse, last })` writes every tooltip of the globe's own; a mark gives `what` and `does` (`{ 'open its map', ctrl =, shift =, right = }`) and no longer writes "Click ..." itself. `ns.Using()` says mouse, keys or pad: `Pad.lua` now notes which of the two turned the globe last. Pins of other addons and the game's own item tooltips stay as they are.

**11.** **Finding who offers what.** `Services.lua` reads the trade written under each creature's name (`subName`) from QuestieDB, 400 a frame while the box is open and never again that session; `ns.ServicesFor(text)` gives the nearest of your side on your continent. The trade's words are used, not the creature's flags, whose numbers differ between versions of the game. In a client that is not in English the trades are found by their own words there; the short names (repair, bank) are English only. Slips: one letter wrong, missing, too many or two changed about, two from seven letters on, and only where nothing is found by the letters as typed.

**12.** **Go To.** The menu has moved out of `Globe.lua` to `GoTo.lua` (`ns.GoToMenu(owner)`), and the `goto` hook is gone: its one user was Find A Place. `ns.GoToPlace(one, plain)` turns the globe to a named place and keeps it among the last five of the character, which Find A Place lists too. A saved view keeps only where it looks; its name is worked out when the menu opens, so views saved before have one as well. `ns.MapOfZone(zone)` gives the game's own map of a zone.

**13.** **A place's card.** `Card.lua`: `ns.Card({ name, what, p or map, x, y, lines, ring, pin })`. `Marks.lua` offers it a press after everything that has a use for one: a mark without `click`, then the ground, both only where `G.Fitted(p)` says a click would not move the globe. The pin is set through `Travel.lua` (`ns.PinAt`, `PinIsAt`, `PinTrack`, `PinClear`, `PinLink`), pings through `ns.PingAt`. `ns.FlightTo(map, x, y)` finds the quickest flights over the points you know from Routes (Thread)'s network and your own kept times, with the ways to and from them on foot. Quests keep their own page on a click.

**14.** **What is here.** `Here.lua` asks each part for its own: `ns.QuestsLeft(zone)` (QuestLights.lua now counts by zone as it reads QuestieDB, and reads it when the list is open even with the lights off), `ns.FlightPoints()`, `ns.DungeonDoors()`, `ns.ExploreCount(ui)`, `ns.PeopleIn(zone)`. It is a panel like the others (`ns.GlobePanel`), looked at again every two seconds while shown, and not at all while closed.

**15.** **Where next.** `ns.ZonesForMe()` in Here.lua ranks the zones whose levels (one either side allowed) hold yours: fit up to 10, quests to pick up now up to 6.7, your own quests up to 3, your continent 3. Where QuestieDB says a zone has nothing for you and you have no quest there, it is left out. The zones only the other side starts in are a short list by map number (`THEIRS`).

**16.** **The quest book.** `Mine()` in QuestLog.lua reads the log once with each quest's place and distance; `Read()` puts it in one of two orders (`ns.Kept().questsByZone`). Near is 800 yards, worth doing together 300 between two quests' places. **The review of 11 to 15** left these shared: `ns.QuestPlaces()` (Quests.lua), `ns.FlightPoints()` kept for 20 seconds, `ns.ZonePlace(c, zone)`, `ns.MapOfZone(zone)` and `ns.LevelsText` (Places.lua), `ns.AwayFrom(p)`, `ns.StonePanel(above, onClose)`; and two hooks, `rest` (a click nothing else took) and `leave` (the globe goes somewhere by itself).

**17.** **Quest areas.** An area is picked (gold), hot (its quest is pointed at: all its areas), quiet (a line only: while any is picked or hot, or there are more than 12 areas) or plain. Quiet ones take no pictures for their inside, so a full log now draws fewer than before. The numbers are those of `ns.QuestPlaces()`, up to 40, written where `Marks.Room` has room.

**18.** **The slip (`Slip.lua`).** `ns.QuestSlip(id, name, p, view)` puts the button there; `view` (from `ns.ViewNow()`) is given only when the book brought you, and only then does Step Out go back to it. It goes once the quest has been in view and is no longer. Going back from it is a `back` hook (cycle 20).

**19.** **Ways From Here (`Ways.lua`).** What Is Here's panel can hold another list: `ns.HereShow({ title, Lines })`, not saved. The data are shared with the marks: `ns.Docks()` (Travel.lua), `ns.FlightPoints()` and `ns.FlightsFrom(id)` (Flights.lua, the search `ns.FlightTo` uses), `ns.Sails(c, index)` (Sky.lua, the Dock Board's own times), `ns.HearthLeft()`.

**20.** **Your group (`Group.lua`) and the pointers.** `ns.PointTo(rank, fn)` (Next.lua) registers what is pointed to when out of the picture; all are laid in one pass, by rank (next stop, ping 2, party 3), and a later one beside an earlier one is its arrow alone. `ns.GroupPeople()` (Places.lua) is the one walk of the group. **Going back.** `ns.GlobeBack` is Step Out for the right-click and the key: the quest log, the card, the `back` hooks, a flat map, the globe. `ns.GlobeNextPress(fn)` gives the next click on the globe to a function, before marks and places.

**21.** **The first tell-tales (`Telltales.lua`).** Two things lie in the board's own fields, between the scenes: the letters (`ns.QuestPlaces()`, those done) and the hearthstone (`ns.HearthReady()`). They are asked every two seconds while they are there, take their light and fading from the scene above them, and give way to a panel (`ns.BoardField(side)`, Panels.lua). The letter is the post scene's own piece; `tools/globe_table.py` writes `Art/Table/hearthstone.blp` (88 KB).

**22.** **Motion.** A glide's time is `MOVES.HOP + MOVES.MORE * (ln(1 + the pictures' widths it goes past) + MOVES.ZOOMS * |ln of the zoom|)`, at most `GLIDE` (1.1 s); 0.3 s for a mark near by, 0.4 across a zone, 0.7 from the whole globe to a zone. One begun on the move (a glide or a drag's coast) starts at that speed, which dies away over its course, at most a quarter of the picture out of its way. With Reduce Motion the globe is there at the first frame and the canvas comes up from 0.35 in 0.25 s. The book: 0.6 s to open, 0.3 to shut (`GlobeCovered` is false from the start of shutting), 0.3 a page; steps in haste skip the page's turn.

**23.** **Every size.** `Bar.lua`: what of the first group finds no room at the top goes to the lower left (`Room`), and the words shrink by a tenth at a time where even that is too narrow. A gold button's font is one object for each size (`Fittings.lua`, `ns.ButtonWords`, `ns.ButtonFit` for a button of a fixed width), 0.85 to 1.3 of the game's by Text Size. The scroll is as large as Text Size but at most 0.48 of the picture's width (0.64 with lore), its words then no larger than it (`ns.TextMost`), and is not drawn where that would be under 0.85. A name along the globe is moved by what is really seen of a step north (it was reckoned, and was 25 points out by the globe's side), and one that still lies on another gives way at rest. The check goes through five windows, three text sizes and two zooms, and compares every box with every other.

**24.** **Hands.** The game's menus take a pointer, so with a gamepad `G.Menu` hands the same builder a root of ours (`Lists.lua`: titles, buttons, tick boxes, submenus) and lays its lines in the panel of What Is Here (`Here.lua`: `HereStep`, `HerePress`, a window of lines over a long list). So each menu is still written once, and a new one is in reach of a gamepad with nothing done for it. `ns.ListStep` is the one way in: the D-pad always, the keys that turn the globe while a line is lit, Fit and Step Out. In the open book the same presses go to `ns.QuestStep`, and the zoom to `ns.QuestPull`. **Eyes.** Pictures that differed by color only differ in light and dark now (`tools/globe_marks.py`: `flightoff`, `pinoff`, and `dead`, new); the lights of `Sky.lua` have a second color each (`ns.NightLights.Tint`). The check sees all of them through the two kinds of eye without red or green.

**25.** **Finish.** What a drawing costs, outside the game, at the start of the run and now, turning at noon in full screen: the whole globe 432 pieces and 5.2 ms, now 577 and 5.6 (a ball of 252 points against 191); a continent 394 pieces both times, 7.8 ms and 6.9; a zone 152 both times, 3.1 ms both; close in 126 both times, 4.0 ms and 3.4. Still, at most 0.4 ms against 0.7. Left out since: a drawing for each frame of a fade (`glide.there`), or of a flight with Reduce Motion (five a second); a button dressed in the font it wears (`button.worn`), or fitted again to a width, a text and a Text Size it was fitted to (`b.fits`); the scale's words measured again (`b.said`); the board's two asked about while leaned in or under the book. `Here.lua` is told what to light when it opens a list (`ns.HereShow(list, light)`) and is split in `Lay` (what is in it) and `Draw` (which lines are seen). The open book takes the globe's own turning and zooming, held keys and sticks alike, in one place (`Update`). `unused()` in `tools/lua_globe.py` fails for a setting nothing reads, a function of ours nothing calls, or a picture nothing shows.

## Cycles 26 to 50 (from 2026-12-25, 1.15.0)

The queue, the measure and the choices are in `GLOBE-CYCLES-2.md`; here is how each was built and why.

**26.** **Keys.** `Keys.lua`: a frame that hears every key and says of each, by `SetPropagateKeyboardInput`, whether the game may have it too. The other way was default bindings in `Bindings.xml`: they hold for as long as the game runs, not only while the globe is open, and would take the arrows from who walks by them. A key is the globe's only while the globe is plainly meant (full screen, the pointer over it, or keys used last), and Enter, Tab and Space only in the last case, since they open the chat, target and jump. A key's release goes where its press went, or a runner would run on. Moving the pointer 24 points over the globe hands it back to the mouse (`MOVES.TAKEN`). `ns.GlobeKeyName` gives the globe's own key where none is bound, so tooltips, the welcome and the card name it.

**27.** **What each button does now.** `Hints.lua` asks the parts instead of keeping a list of its own: `ns.TipDoes` (Tip.lua: the words of the tooltip last put up in the picture), `ns.CardPress`, `ns.ListBack`, `ns.QuestLit`, `ns.PinMiddle`, `ns.SlipBack`, `ns.HereLine().does`. So a new kind of mark or list line says itself there. It looks eight times a second and is laid anew only when its words or its room changed. Room is what the foot's buttons leave (`ns.BarFoot`); the last are left out first, and in a narrow window the first one's words are cut rather than nothing said. Button names come from the game's own text, else from the gamepad's label style (`GetDeviceMappedState().labelStyle`), else "Button 1".

**28.** **Hold to go on.** One place does it (`ns.ListHold`, Lists.lua): a step, then more by the frame clock while it is held (0.36 s, then every 0.11, after eight every 0.05; pages every 0.32). A held step does not go round, a tapped one does: held, going round is only ever overshooting. Page Up and Page Down keep zooming on the globe and scrolling in the quest log, where they do the same thing as a stick. The shoulders are taken only while a list is stepped through.

**29.** **The cross.** `Cross.lua` draws it: four pale bars on darker, larger ones, so it needs no ground of its own. `Marks.Pace` gives the turning half its speed within 20 points of a mark, and `Marks.Settle`, called as the turning is let go of, glides to one within 30 (as aim is helped with a gamepad in most games). Never to the mark it set out from: else no pin could be set beside a flight master. Its size follows Text Size, since who wants larger words wants a larger pointer.

**30.** **Back and forth.** In Marks.lua beside Next Mark. How far off a mark is counts across plus 2.2 times up or down, so it is the one a person would call "the next to the right". A trail of up to 30 is kept, each with the way it was left by: the opposite way pops it, since by distance alone left after right would often go elsewhere. Kept by the marks' keys and places, so it works for one that has gone out of the picture.

**31.** **A card you can press.** The card keeps a number of the lit button; `ns.CardStep` is asked by `ns.ListStep` before the lists, so one press has one way through (list, card, globe). Steering puts the light out (`ns.CardLight(nil)`), or the press would mean the card while the cross is on something else. The frame (`ns.ButtonLit`, Fittings.lua) is four white bars on dark ones: the game's own highlight is a shine, which on a gold plate is no answer to "where am I". `ns.MenuAsList` was for a gamepad alone; it is now for all but the mouse, and a click on the window's buttons says it is the mouse (`ns.GlobeByMouse`).

**32.** **One press away.** Only buttons that did nothing are used: the D-pad's left and right while no list or card is stepped through, and the sticks pressed. Start and Select stay the game's (its menu, its map). A stick is easily pressed while it is pushed, hence there and back (`ns.JumpTo`, GoTo.lua): it goes back only while the globe is still where the first press took it.

**33.** **Letters.** `Letters.lua`. The game's own on-screen keyboard is for its chat only. A grid in the alphabet's order was taken over a wheel: found by eye with no learning, and the same thing for a mouse. After each letter the names are asked which letters come next at the start of a name or of a word in it; the rest cannot be reached, which makes most places three or four letters. A dash or an apostrophe writes itself. With a gamepad the box does not take the keyboard. The list is now cut to what the picture has room for.

**34.** **Sticks.** The dead middle is a round now, not a cross: by each axis alone, a stick pushed nearly straight lost its slant. Speed goes with the way out to the power 1.8 up to 1.9 times a held key's 420 points a second. Drift: a stick held within 0.02 for four seconds, less than a third of the way out, is at its rest; a thumb is never that still (the check holds one with a hundredth's tremble). It is forgotten when the stick is seen at its true middle. A key's speed goes from 0.45 to 1.8 in under a second. `MOVES` holds the numbers.

**35.** **One button.** `Knobs.lua`. In the foot and not at the picture's edges, as the queue had it: there they would lie on the map or come and go with the pointer, and something that comes and goes is no help to who aims slowly. The foot's middle was empty with the mouse, since Hints.lua's line is for other hands. A press shorter than a quarter second is a step (a glide), a longer one steers through `ns.GlobeSteer`, the same way as a held key, but without making keys the hand in use. What Back goes back from is `ns.BackSays`, which the hint line uses too.

**36.** **Easier to hit.** `ns.Reach` widens what the pointer hits without making the thing larger to look at; lines of lists are truly higher, since neighbours cannot reach over each other. A press was a click only under 0.4 seconds and while the whole way the pointer went stayed under 5 points: a tremble adds up. Now it is how far from where it was made, 8 points, with no clock; and nothing turns before that. `hands` 36 walks every frame that can be clicked in seven scenes and measures it, so a later small button fails there.

**37.** **Escape.** `Escape.lua`. The game hides every frame in `UISpecialFrames` at one press, so the window is no longer in it: an empty frame is, and its being hidden is the press. It is told from the interface being hidden by `IsShown`, which stays true then. Each thing that can be open is noted with when it was first seen open; the latest is closed. What can be opened over the globe in a later version needs a line in `things`.

**38.** **Said on the globe.** `ns.Say` (Say.lua) in place of `ns.Print` for every answer to a press; `ns.Print` stays for what is only ever asked for in the chat (the help, the numbers, the probe) and for faults. Time: 4 seconds and 0.075 for each letter, at most 15. That is about 13 letters a second, near half as fast as most people read, since the eye has to find it first. **After four readers** of cycles 26 to 38: what can be open over the globe, how it closes and what Back says stood in three lists that no longer agreed (with a card open and a line lit, the foot said one thing and Back did another; Escape did nothing on Ways From Here); it is one table in Escape.lua now. A mark's nearest is found by one function, a key is written once, the plate and the knobs are laid only when something changed. Left as they are: the routing of a press through list, card and book (it works, and one more stepped panel is not planned), and the two passes over the names at a letter pressed.

**39.** **Undo.** `Undo.lua`. What was done is kept as how to take it back, by the stop's own key, not as a copy of the whole list: a quest handed in meanwhile stays out. `ns.Did(words, what, back)` says it with the button. A jump calls `ns.UndoLook` before it, silently. What can be taken back is not written in the chat while the globe is open: setting a pin said nothing there before, and it is seen.

**40.** **Easy To Read.** `Easy.lua`. No setting of its own: it is on while the twelve it sets are at least so, as a look in Show is. What they were is kept in the saved variables (`easy`), and each is put back only where it is still as Easy To Read left it. Night is off in it, and with it the quest lights: white names on a dark half and dark lines on a pale one cannot both be read well.

**41.** **Contrast.** `tools/globe_contrast.py` (`python lua_globe.py contrast`) draws eighteen scenes and measures each word and line as it is drawn, against what lies there already: 4.5 to 1 for a word, 3 to 1 for a line, by the web's rule (WCAG 2). An outline counts as a word's ground; what three quarters of the ground gives is what counts. Not measured: a word more than half faded, which is how a button or letter that cannot be used now looks, and pictures. It measures our own pictures in the stand-in, not the game's screen. Quest levels are darkened by how light the eye finds them (`LevelInk`), not by their brightest part.

**42.** **The tooltip is ours.** `Tip.lua` makes a frame of its own in place of the game's `GameTooltip`: that one's size belongs to the whole interface, its words cannot follow Text Size without changing every other tooltip, and `ANCHOR_CURSOR` lays it over what is pointed at. Ours asks for a side and takes the next that has room (`ORDER`). The game's own is still used for items, for other addons' pins and in the game's menus, where only it knows the words. What other addons add to the game's tooltip is not added to ours; the globe's words are its own, so nothing is known to be missed.

**43.** **Lists.** `ns.RowLit(row, how)` and `ns.Rail(panel, by)` in `Panels.lua` serve every list on a stone panel. A line of a list says what it is: `head` (a heading), `apart` (it follows a divider), else it belongs to the heading over it and is set in. A menu's dividers, lost in its list until now, are these.

**44.** **The quest log's words and shapes** are in `Page.lua`. The tick and the bars are drawn from plain textures: the game's own check mark is yellow, and its letters have none. How hard a quest is goes by the color the game gives it (`ns.LevelBand`), so the word and the color cannot disagree. Nothing is said of a quest at your level: a word on every line would be read on none.

**45.** **Which way** (`Next.lua`, `ns.WhichWay`): one of eight words, from the game's own coordinates (north is x, west is y). `ns.Away` gives the words, the yards, and short words for a narrow column. The words are kept by distance and way, so that telling them again makes no new ones.

**46.** **The voice** (`Aloud.lua`) looks ten times a second at what is told of now: the letters, the tooltip, the book, the list's line, the card, or the zone under the cross, in that order, each asked of its own file. What has stayed the same for three tenths of a second is read, once. A long page is read by whole sentences, the next when the game says the one before has ended; the game's number for each keeps a late "ended" of one that was cut off from ending the next. Whether to read by itself is the game's own option (`textToSpeech`) until it is chosen in Tools, which is kept with the character's other choices of what is open, and is no setting.

**47.** **The page of controls** (`Controls.lua`) is one more list of the panel at the side, so stepping, paging, larger words and the voice are the list's own. The keys are asked for as it is built; the check goes through every binding of the globe's and every button it takes, and fails where one is told of nowhere. A gamepad's Back button is taken only where `GetBindingAction` says that nothing is on it.

**48.** **A fight** (`Hints.lua`): what is in your hands as it begins is kept until it ends (`IsUsingGamepad` where the globe has not been touched yet). Nothing of the game's is asked for or set while it lasts; the line, the cross and the tooltip are the globe's own frames. It is said at the foot and read out, and never written in the chat: fights are many.

**49.** **The lists of settings** (`Settings.lua`) are built from the same table as the game's pages (`ns.settings`), so a setting added there is in both; the check goes through every one. While a line that has something to say is lit, its tooltip stands and what is under the cross waits (`ns.TipLine`).

**50.** **The measure** is a check now (`hands 50`): each question is asked of each pair of hands with real presses and its answer looked for in what is shown, so a menu that grows cannot lengthen the way to it unseen. What the four readers found was put right in one place each: a bound key in words (`ns.BoundKeys`), a color on paper, whose the buttons are in a fight (`ns.Fighting`, Pad.lua).

## Cycles 51 to 100 (from 2026-12-25, 1.16.0)

The queue, the measure and the choices are in `GLOBE-CYCLES-3.md`; here is how each was built and why.

**51.** **The scroll on every map** (`Dungeons.lua`, `Chart.lua`). A flat map says what it is through one function, `ns.FlatPage`, and the globe's own scroll lays it out, so size, text size and the setting that turns it off are the same everywhere. Levels: `C_LFGList.GetActivityInfoTable` gives `mapID` and suggested levels on this client's interface source; the old world's table is the fallback and says so. The buttons of a flat map hang under the scroll (`ns.FlatPlace`), above the canvas the rooms are on: in the window they had been under it.

**52.** **The scale on flat maps.** `ns.FlatYard` gives points a yard: a pieced-together map's own zoom, or the picture's width over the yards `GetWorldPosFromMapPos` says lie between its edges, which works for a battleground too though its world is not on the globe. `Spot` in `Places.lua` is where the pointer (or, by keys, the middle) is in the picture, and each kind of map turns it into its own words.

**53.** **Ink and paper.** The ground of a dungeon is drawn in one of four looks (`FAINT`), chosen by whether the dungeon lies under the open sky: its rooms then cover less than four tenths of what its map opens on. The hard edge is hidden by strips of the paper's own color laid over the ground's ends, which go from all to nothing over 110 yards; fading the pieces themselves was tried first and failed at corners and in Zul'Farrak, where one piece is half the city.

**54.** **Floors.** The pictures' heights come in up to 21 steps. Steps that lie over less than three tenths of the floor under them are the same floor (`Floors.lua`), and that share rises until a model has eight or fewer. The one picked goes on a layer over the others instead of taking the higher ones off: taking floors off could never show a low room without losing the way to it.

**55.** **Parts.** `Parts.lua` holds what is known of single dungeons: which model is which wing, and what a map opens on. The names of the Monastery's four models were set by where each wing's way in lies, which falls on the model of that name in all four. A map is now fitted to the box its rooms fill (not to a square), in the free part of the picture. Marks can stand in a dungeon (`on = 'inside:189'`, yards north and west), and carry words on a plate (`Plaques.lua`): the ways in, rooms' names, bosses and marks of your own use the same.

**56.** **Ways in.** 33 places, from knowledge of the old world, each checked against the rooms: all but the four raids and dungeons under the open sky fall on a room's own picture, and each wing's on that wing.

**57.** **A room by its name.** `ns.RoomName` is GetSubZoneText or the minimap's words, whichever is not the dungeon's own name; `rooms[map][name] = { north, west, n }` in the saved data. `ns.GlobeNextPress(fn, says)` now says what the press does, for the hints and for Back. `d.near`: opened or brought to such a room, and not moved by hand since; only then does the map follow from room to room.

**58.** Source `rooms` in Indoors.lua: a dot with `words` (Plaques.lua finds the room for them), `minor`, so that anything else goes first. `d.unplaced` is set as the map is made and not at its first drawing: the marks are listed before the map is laid.

**59.** Been.lua looks once a second while you are in an instance, and only then: `mine.been = { id, at, rooms = { [index * 4096 + picture] = true }, n }`. The key is the one a room is drawn under, so drawing asks one table. `ns.InsideAgain()` draws the rooms again where nothing moved: a plain repaint leaves them as they lie.

**60.** OwnMarks.lua: `marks[map] = { { kind, name, north, west } }` in the saved data; every change goes through `Change(was, one)`, so one function puts in, alters, takes off and takes back. Names are asked for in Find A Place's own box (`ns.FindAPlace{ hint, names, about, Done }`): the box, the letters for a gamepad and Back were there already.

**61.** DungeonHere.lua. Which quests are a dungeon's: the heading the game's log has them under, else QuestieDB's area of the quest, else where what it asks for stands (`ns.DungeonOfArea`, by the name of each area that QuestieDB lists as a dungeon). Those to pick up are gathered by the same reading of all quests that counts them for the zones (`ns.QuestsInto`). `ns.HereBox()` tells the map what the list takes of the corner; a fitted map is fitted again when that changes.

**62.** Fallen.lua. Who the bosses are: `C_EncounterJournal.GetInstanceForGameMap`, `EJ_GetEncounterInfoByIndex` and `GetEncountersOnMap` (in the game's files for this build; whether it has the old dungeons in it is not known, and each call may answer nothing), `GetSavedInstanceInfo` and its encounters, `BOSS_KILL` and `ENCOUNTER_END`, and the player's own boss marks. Fallen this visit is kept in `Mine().been.fallen`, and goes with the visit (Been.lua). A place from the journal more than 40 yards from every room is not used.

**63.** Fallen.lua `Learn`; kept in `Kept().fell[map][name]`, as a place that each kill makes truer, or as the name of a room, whose place is looked up when it is known. The readers' work: `ns.Plain`, `ns.BareName` and `ns.KeptFor` once in Core.lua; `ns.DungeonChanged` in place of naming each other's marks; `LOOKS` in Inside.lua, one table for rooms and ground; `Stay` for a map moved by hand; `ns.InsideSpot`. Not done yet, for the cycles they belong to: one kind of place for every flat map (66), a list each flat map brings along (88), zoom and drag for all of them (86).

**64.** WhichDungeon.lua, a list in the stone panel as Ways From Here is one. `ns.QuestsByDungeon()` reads the quest log once for all of them; `ns.SavedTo(id)` and `ns.DungeonDoor(id)` answer for one.

**65.** `ns.DungeonDoor(id)` and `ns.ToDungeonDoor(id)` in Find.lua. The list of doors is the journal's, and of the dungeons it leaves out QuestieDB's (`ns.DungeonSpots`, in QuestLights.lua), so Find A Place, the zone's What Is Here and the marks have those too. A place gone to may carry `dungeon`, which gives its card the button.

**66.** A place is a land's number with x, y there, on every map: `ns.FlatFrom(land, x, y)` puts it on the flat map that is up, `ns.UnitGround(unit)` tells someone's, `ns.Away` measures it in a dungeon and on a battleground too, and a mark given `map, x, y` is drawn on whichever map shows that land. `ns.GroupWhere(one)` says where a member is. `free` marks leave no other out.

**67.** `ns.PlaceUnder(x, y)`, `ns.PlaceSeen(land, x, y)`, `ns.ShowPlace(land, x, y, name, kind)` and `ns.LandName(land)` in Flat.lua work on every map. A ping's message is as it was (`P:land:x:y`), so an older globe leaves out what it has no map for. Alt-click pings before a mark gets the press.

**68.** GroupMarks.lua. A mark goes as `M:number:of:land:x:y:kind:name`. `ns.GroupSend` keeps back what the game will not take at once and sends it in order a second later: a long shared route lost its later stops there, by what the game's own files say of its limit. On a battleground and in a group the game put together, all of it goes by INSTANCE_CHAT.

**69.** A line of a mark source may be given `land` and its places there (`line({ land, at = { { x, y }, ... } })`) and is drawn on the map of that land. `ns.MeasureArm()` says what to do and works for whatever is in the hands.

**70.** ThatWay.lua: `ns.WalkTo({ map, x, y, name, unit })`, `ns.WalkStop()`, `ns.WalkLine(root, map, x, y, name)` for a menu. `ns.PointTo` takes a place `{ land, x, y }` too, and the arrows are drawn on flat maps.

**71.** A building's map has the same looks as a dungeon's (LOOKS in Inside.lua); `beside` is another house's.

**72.** FloorNow.lua, `ns.FloorNow(d)`: the floor, and whether it is certain. It looks twice a second while you are indoors, with the globe closed too, and does nothing while you stand still.

**73.** House.lua, `ns.HouseName(land, index)`, `ns.HouseFolk(land, index)`; `ns.Workers(land)` is everyone of your side with a trade on a land. `ns.HereFlat(fn)`: a flat map brings its own What Is Here list (Here.lua).

**74.** `ns.InsideHouse(index)` makes the building's map that is up another house's; the marks and the press are the 'houses' source in House.lua.

**75.** `d.aim` in Inside.lua: what the wheel eases toward, with the place held under the pointer. Closed, the globe is set to the map's own middle and size (Flat.lua's Close) and glides out from there.

**76.** The land from close up is a flat map of kind 'ground' (`d.kind`: dungeon has none, 'house', 'town', 'ground'). `MOVES.Closer(x, y)` in Globe.lua is the one way from the globe into it.

**77.** Houses.lua draws the rooms of the buildings on the globe itself (ARTWORK sublevel 1, under the fog): three places a house, at most 260 rooms, a room keeps its texture while it is in the picture.

**78.** A map of the land follows by `d.follow`; `Enter(d, index)` in Inside.lua makes the map that is up a house's or the ground's; which house you are in is FloorNow.lua's (`ns.HouseNow`).

**79.** House.lua's mark source 'houses' serves the globe (from VIEW x 24) and the ground's map alike; seven new pictures in Media, drawn by globe_marks.py.

**80.** Kinds.lua says which models are caves and the like; WaysIn.lua marks them and keeps the ways in you walk through (`ns.Kept().ways`). `place.town` in Inside.lua is now what tells a town built as one from a building.

**81.** Towns.lua writes the smaller places' names (Hearth.lua's list) in the 'paint' hook, after marks and zone names, by `Marks.Room`; what counts as a town is what is lit at night (Lights.lua).

**82.** Beyond.lua gives Next.lua's pointers the zones found along the picture's edges (rank 5, after your next stop, the way and your group); a pointer can now have a press of its own (`go`).

**83.** Explore.lua knows which piece a named place lies in (by COVER_POINTS): `ns.PlaceMissed(name)`, `ns.PartsMissed(ui)`; what is discovered is read again in the 'frame' hook, whatever the style.

**84.** Beyond.lua finds a zone's neighbours by looking across its outline, once (`Borders`); keys floorup/floordown go north/south on the globe, zoneleft/zoneright are new. Outline (Globe.lua) takes a zone's middle and reach from its largest ring and what is within half a tile of it.

**85.** TownPage.lua: `ns.TownPage(name)`, the source 'towns' (dots; none where the game marks the place itself), a press on a name (Towns.lua's `ns.TownNameAt`). QuestLights.lua keeps the quests left by the smaller place they start in (`ns.QuestsFrom(area)`). A mark may be `quiet`: crowded out without a count.

**86.** Flat.lua has a camera (flat.z, cu, cv, aim, follow) for the game's own maps, and `ns.FlatWheel/Drag/Keys` hand on to Inside.lua's for the others. All pictures of flat maps lie on `ns.FlatFloor()`, a frame of their own under the canvas, so that they are cut off at the picture's edge.

**87.** Quarters.lua keeps, by city, squares of 20 yards with the name heard in each (`quarters` in the saved data); six squares make a quarter. Towns.lua writes them as it writes towns.

**88.** City.lua makes the list and the marks; Met.lua keeps those you deal with (`met`, by land) from PLAYER_INTERACTION_MANAGER_FRAME_SHOW. What shows who works where registers with `ns.WorkersFor(wanted, changed)`; Services.lua alone reads them.

**89.** Gates.lua: `ns.WaysOut(d)` for the city's map; Quarters.lua tells it (`ns.CityLeft`) where you were last in the city you left.

**90.** Inside.lua: the drawing of ground and rooms is `ns.RoomsLay(d, view, canvas, vw, vh)`, shared by a dungeon, a house and a city's map (Flat.lua gives it `flat.above`).

**91.** Battle.lua: `ns.FieldPlaces(d)` reads the game's own places of a battleground; whose one is comes from the number of its picture.

**92.** Score.lua reads the score from the game's own lines at the top of the screen (C_UIWidgetManager), so it is what the game shows and nothing else.

**93.** Turn.lua: `ns.TurnsIn(one)`; it learns how long a place takes from one seen through (`turns` in the saved data).

**94.** Flags.lua: `ns.FlagMarks(ui, mark)` for the map (called by Places.lua), `ns.FlagLines` for What Is Here. Nothing is shown of the other side that the game does not show itself.

**95.** Before.lua: `ns.BeforeLines(d, add)`; the places are kept from the last time you were in (`fields` in the saved data).

**96.** Atlas.lua; the last maps are kept as `atlas` in the saved data. `ns.FlatMenu` and `ns.InsideMenu` are gone.

**97.** Signs.lua: a new picture of a mark needs its words there (a check fails without them).

**98.** A mark on a flat map has no place on the sphere: what draws marks asks for `m.on` first.

**99.** tools/globe_maps.py c99 has the limits, in thousands of Lua's steps a frame. A house's own map moves its edges with the picture, so what is kept is yards, not a place across and down.

**100.** A place of a battleground is known by its name, not its number: the game may have another number for each state it is in. A list's lines may have a `key`, by which the lit one is found again (Here.lua). `ns.Ask`, `ns.TextOf`, `ns.NumberOf` (Core.lua), `ns.XY`, `ns.MapName` (Flat.lua) are for all.

## Cycles 101 to 200 (from 2027-01-01, 1.17.0)

The queue and the choices are in `GLOBE-CYCLES-4.md`; here is how each was built and why.

**101.** The base's `QuestDB` asks `GetLibQuestieDB(5, 'PatchwerkForever')` where there is one (QuestieDB from contract 6 on), else the old global. `QuestDB.Lib()`, `.Ids(kind)` and `.ObjectSpots(id)` are new; the globe goes through `ns.QuestieLib()` (Core.lua), which also works with an older base. `tools/globe_world.py` is the checks of this run: the player of `globe_maps.py` with the real QuestieDB loaded by its own emulator, and the bounds of 49 zone maps from its conversion file. Its old global raises an error there.

**102.** Lore.lua. The names are read once something is typed, 1,200 a frame, and kept as one text a kind with a line end round each name: a plain find through 15,000 names is one call, and a place in the text is turned into a name by halving. Creatures of one name are one line, with all their numbers in `lore.ids`; only those with a place are offered, which is asked of the few that are listed and not of all. `ns.LoreNext` tells the letters' grid what may follow.

**103.** LorePage.lua: a list for What Is Here's panel, with a stack of pages behind it; `ns.LoreOpen(kind, ids, name, light, fresh)`. Of the hundreds that drop a common thing, those with a known chance and then those nearest your level are weighed, 60 at most: each one's places are worked out from QuestieDB and kept, and that is not free. An item has no place of its own, so Find's `Go` opens its page and remembers it by `lore`. **The Skyborne**: their bits are the 33rd and 34th of QuestieDB's race masks and `bit.band` sees 32; `Fits(mask, one)` counts instead (base, Routes, `ns.Fits`).

**104.** Things are the third kind in Lore.lua's `KINDS`; a page's zones come from `ByZone` in LorePage.lua (spots grouped by the zone the land belongs to, the nearest zone first, with their middle and how far they reach for `G.FitRadius`).

**105.** `Says`, `WantedFor` and `Gives` in LorePage.lua. Wanted For goes by QuestieDB's objectives of the quests in the log that are not done: killed, or carrying what is asked for. The target's number comes out of its `UnitGUID`. The checks' quest log now has the quests' real numbers, so what is told of them is told from the real database.

**106.** `About` in LorePage.lua. Items made by a profession alone are not found by name: QuestieDB says of no way to have them.

**107.** LoreShown.lua, a mark source of its own: at most 300 dots, those nearest the middle of the picture, chosen anew (by its `Key`) as the picture moves 0.06 radians; places in one square of 0.00012 radians are one dot. The dots are `under`, so nothing under them loses its tooltip or its click. For an item `Marked` takes the things named for it (Copper Vein for Copper Ore) before chests, and droppers of 5% and more.

**108.** LoreBag.lua. `GetCursorInfo` and `ClearCursor` for what hangs on the pointer; a hook after the game's own `InsertLink`, which does nothing unless Find A Place has the keyboard. Built by the API's documentation: whether the game calls `InsertLink` at all with no chat open is to be seen in the game.

**109.** QuestieDB puts what is in a dungeon at -1, -1 of the dungeon's own area: `ns.LoreInside` turns that area into the game's name for it and `ns.InsideNamed` into the map this addon has of it. Where one stands and how far is worked out as a row is shown (`ns.LoreFill`), not for all that is found. The find list keeps `box.from`, the first row shown.

**110.** Reading all 47,600 names takes about 40 frames, once a session and only once somebody looks something up; they are kept as three texts of together under a megabyte.

**111.** Wild.lua: `ns.WildIn(zone)` reads a zone when it is first asked for, 40 creatures a frame after one pass over all numbers (1,500 a frame) that sorts them by their zone; eight zones are kept. `ns.WildParts` sorts them. For your level is from six below to three above you.

**112.** Land.lua, a mark source: squares of 90 to 740 yards by zoom, each at the middle of who stands in it, with the middle level of them (not the mean: one guest of 60 does not make a road a 60). Left out: squares with more of your own side than others, those over the border, kinds of four or fewer. `ns.LandZone()` tells Wash.lua which zone not to paint flat.

**113.** `ns.LoreShow(name, groups, Again)`: a group with a name makes marks that are pointed at and pressed, one without it the quiet dots; `Again` opens the list they came from.

**114.** RaresMet.lua: `PLAYER_TARGET_CHANGED` and `PLAYER_TARGET_DIED`, the creature's number out of its GUID, kept in `ns.Mine().rares`. These three events are heard while the globe is shut; each does one comparison and stops unless the target is rare.

**115.** Fight.lua, from the squares of Land.lua where half or more are elite.

**116.** `ns.FightWhere(zone)`: squares of 260 yards with six or more of your level and not a quarter as many that are too strong; how good one is falls to half with 1,500 yards of way.

**117.** `ns.TownTheirs(town)`: three or more of the other side near its middle, and five for each of yours (Northwatch Hold keeps one of the Horde prisoner). Known once the zone has been in the picture.

**118.** `ns.WildNear(map, x, y, yards, zone)`; sight is 120 yards. It tells where creatures live, not where one stands at this moment.

**119.** `ns.GroundSays(map, x, y, zone)`; only for ground that was clicked (`ground = true`), not for cards of marks.

**120.** Marks.lua takes room for what an `outlined` mark has written on it.

**121.** Grow.lua: what can be gathered by name, skill and the item had from it; `GetProfessions` by skill line. Spots Routes has recorded are not marked twice (30 yards). Also put right: the land was drawn anew for the levels of a zone while they were not shown.

**122.** `ns.GrowSays(one)`: orange to 25 above, yellow to 50, green to 100, then gray, red while you can not. The numbers are the game's own, as Routes has them. Forever's own (Heavy Thorium, Starsilver, Demonsage, and the poor and wilted ones) have none told.

**123.** `ns.GrowIn(zone)`, counted by QuestieDB's area; the list costs under 60 ms the first time, next to nothing after.

**124.** Trades.lua: how good a zone is, is how many veins or herbs there still teach you, halved with 4,000 yards of way, next to nothing where its levels are above yours. The code of 124 to 129 is in this one file and comes in with this commit; each of the next has its own check.

**125.** `WATER` in Trades.lua, by zone, as the game has had it from the first; poles and lures count toward it. What is caught where nobody lists: QuestieDB has it not.

**126.** Battered, Solid and the other chests, clams, footlockers and lockboxes, by name.

**127.** Teachers by what is written under them (Journeyman, Expert, Artisan) and the game's own bit for one who trains; of your side only.

**128.** `ns.GrowRound()`: at least 60 yards apart, within 1,600 of you. A spot tells where one can grow, not that one stands there now.

**129.** Nobody lists which creatures are beasts: told by their names (in English, as the data has them), so one of an odd name is missed. The skill is the game's rule: 10 a level above 10 to level 20, then 5 times the level.

**130.** `ns.FindPage(name, words, Here, Open)` in Find.lua: any list may say by what words it is found and whether there is one now.

**131.** `YourPlaces.lua`; kept as `places` for the account: name, sign, land, x, y. The card asks `ns.MyPlaceAt` whether its spot is one of yours, so a place remembered by Find A Place or reached by any other way has the right card without being told.

**132.** The signs are pictures the globe has already.

**133.** `ns.PlacesOfMine(zone)` gives them in order; the page is a plain list of What Is Here's panel.

**134.** `ns.PlaceByNumbers(text)` reads a zone's name or `#` and the number of a map, two numbers, and a name; with no zone it is the one in the picture, else yours.

**135.** Message `K:land:x:y:sign:name` by the globe's own channel. Given places live in memory only and go when the group is left. The link into chat opens a line when none is being written: `InsertLink` says whether it found one.

**136.** `/way #1413 45.23 61.31 The Cave {chest}`: two decimals are a yard or so in a zone. What the card writes in chat (The Cave, The Barrens 45.2, 61.3) is read as well.

**137.** `ns.PlacesLines(zone, add)`; Find A Place takes them in where it takes your quests.

**138.** A timer of three seconds that starts only while a place asks for it and ends by itself. It compares numbers of the few places that ask, nothing more.

**139.** Setting `globeOwn`, on in every look but Clean Map. A choice of one's own that was kept before a setting existed leaves that setting as it is (Show.lua).

**140.** Which zone a place lies in is asked once for each: the list, What Is Here and the sorting read it from there.

**141.** `QuestPage.lua` adds a fourth kind of page to LorePage.lua and a fourth kind of name to Lore.lua. What comes after what is read once, along with the quests' lights (QuestLights.lua): the quests name what must come before them, and that is turned round.

**142.** `QuestLists.lua`. The reading of QuestLights.lua now keeps every quest left for you with its place; the lists are made from that.

**143.** Soon is: nothing but the level is missing, and it is at most two away; or nothing but one quest, and it is in your log.

**144.** Experience from QuestieDB's own table of it, less for quests more than five levels below you, as the game does it. Four minutes a quest is a guess that weighs all places alike.

**145.** Counted in the same reading: a quest belongs to the zone where its first giver stands. Daily and holiday quests are in neither number.

**146.** Only quests whose mask is your class and no other; looked up once a session.

**147.** What is for a group: the game's own tag for the quest, a raid's flag, or that it is done in a dungeon (the lights at night tell them the same way).

**148.** QuestieDB keeps this by item, so all items are asked once, 500 a frame, when the first page of a quest is open. Whether you can use one is the game's answer.

**149.** A kind of stop of the globe's own, `offer`, told to the base's MyRoute; the base changes it to `quest` once the quest is in the log. The order is the base's ShortOrder.

**150.** `mark_done.tga` is drawn by tools/globe_marks.py. The checks of these pages now look that each picture named is a file.

**151.** `Needs.lua`. Who repairs and who sells is read from what the game says a creature does (QuestieDB's npcFlags) in the same pass as the trades; without QuestieDB it is the nearest you have dealt with.

**152.** Kept as `Mine().learn`: your level, how many were left, how many by level. Trades' trainers are told apart by the game, pet trainers by QuestieDB. Trainers in the seven valleys where characters begin are passed over after level 6.

**153.** `Graves.lua`; the places come from the game (ns.DeadPlaces in Places.lua, which also draws them). A ghost is counted a quarter quicker than one on foot.

**154.** The spirit healers' places as QuestieDB has them, 84 in the world, read once for a continent.

**155.** What is sold where is QuestieDB's; which things they are is a list of the game's numbers by level. `Mine().had` keeps which reagents you have carried.

**156.** Of the 60 nearest for each thing, grouped by the ground they stand on; the town whose furthest one is nearest wins.

**157.** `Rest.lua`. Innkeepers are those the game lets you bind at (npcFlags), not those so named.

**158.** By the creatures' factionID, which the addon puts to 17 reputations; the most frequent among those who work in the town counts. Looked up against 60 towns in the data.

**159.** A town is ground whose name has houses in Towns.lua; a city is a zone without levels.

**160.** Found in pictures of the three states (in town, out of it, a ghost): fourteen lines at most had pushed out Who Lives Here and a dungeon.

**161.** `Plan.lua`: Dijkstra over the flight points you have and the docks of Routes (Thread)'s crossings; every two places of one continent are joined by a walk (straight, a fifth longer). The wait for a ship is the average, or the true one where Sky.lua has seen it leave. You ride as fast as you were last seen to. The inn is kept where you stood when you were bound (`Mine().inn`).

**162.** `ns.FindAPlace(ask)` without `names` offers places and hands over the one taken. `Named()` takes the shortest name that begins with what was typed.

**163.** `Mine().fares['from>to']`, by character, since prices depend on standing; asked with `TaxiNodeCost` at `TAXIMAP_OPENED`.

**164.** `Missing()` in Ways.lua, by `ns.ZoneLevels`; Ways From Here names three and then the list.

**165.** `ns.Through(from, to)` looks every 100 yards along the straight line, and at the towns within 150 yards of it (`ns.TownTheirs`, so with QuestieDB). Also mended: a zone without a map of the game's own gave `ns.MapLevels` nothing to ask for and threw once (since 1.17.0's 155).

**166.** Spots at the flight masters and docks one leaves from; the hearthstone and the walks are no stops.

**167.** `Long()` in Next.lua on top of `ns.Way`; nothing under 20 seconds.

**168.** `Mine().pin = { map, x, y, name, off }`, `ns.PinName`; looked at once a second while the globe is open, not in flight.

**169.** `ns.TimesFrom(from)`: one search for each person, then every town is looked up in it. Others are taken to have your flights and your speed, since the game says neither.

**170.** 161's fifth longer for the bends of a walk is gone: it made the card say 16 min on foot and 19 min as the quickest. 169's first name for its function was one that already existed, which c170 now finds for the whole addon.

**171.** `Days.lua`. `ns.Holidays()` reads the calendar 30 days ahead, whatever month its own window was left at, and keeps it ten minutes. Which quests are a holiday's: by QuestieDB's sort, and where five holidays share one sort, by their numbers.

**172.** A weekly contest is listed once, at its next day.

**173.** `ns.SavedAll()` in Fallen.lua, `GetSecondsUntilDailyReset` and `GetSecondsUntilWeeklyReset`. 168's words now say You have arrived (the globe's own check keeps one wording for one thing).

**174.** By the spots of Silas Darkmoon in QuestieDB. Which camp has it this month neither the calendar nor the data says, so both are named.

**175.** Names, levels and places from QuestieDB by their numbers; `RaresMet.lua` notes those the game calls worldboss too.

**176.** `ns.SunTurns()` in Weather.lua, on `Kept().sun`.

**177.** `Kept().lasts[kind] = { times, seconds }`, for all your characters; only weather seen from its beginning to its end in one zone counts.

**178.** `Mine().days`, seven at most, a point each 120 yards, 400 at most; `ns.DayStep` is called by Story.lua's look, so nothing new runs. Mended too: 171 had taken the name `ns.QuestLine`, which the lists of towns and dungeons use; the check of 170 now finds such a name however it is given.

**179.** `Mine().firsts`; levels and the first death come from what Story.lua has kept since the first versions.

**180.** Found from pictures. A tip with a hole in its list lost its later lines: mended for the bosses.

**181.** Twenty views drawn by globe_shot.py and looked at side by side. The zones' level lines at the edge looked weak in small pictures and read well at their true size: left as they are.

**182.** Small signs (minor) now take their room in Marks.Room as the others do. Counted in three views: 26 names before, 26 after.

**183.** `ns.EachOver(fn)` in Chart.lua gives the boxes of all that lies over the picture; Marks.Room takes them first at each drawing, and Next.lua moves its arrows by them.

**184.** `ns.Rail` in Panels.lua; the room that takes a click is unchanged (`ns.Reach`, 7 points round it).

**185.** `ns.AreaLinesUnder` in QuestAreas.lua counts the outline under a box; Next.lua adds it to what Marks.Room says, and tries two places further off.

**186.** Thinner lines were tried and fell under 3 to 1 against the sea, so the width stays and the gaps grow.

**187.** `Lands.lua`: our own words by the zones' numbers. Small drawn hills and trees beside names were weighed and left out: about one name in seven tells its land, so most hills would have gone without.

**188.** Drawn by tools/globe_marks.py as all our signs are; they stand in lists only, so the page of what the signs on the map mean does not have them.

**189.** One texture a row in Here.lua (`row.lead`), fixed between the two texts; shown where more than 30 points lie between them.

**190.** Found in a picture at Text Size 150. Here.lua compares how its words are written at each frame; Panels.lua asks for one drawing when its panels lie otherwise.

**191.** `Pages.lua`, from the same store Find A Place asks (`ns.FindPages`); a list with nothing to say now is left out.

**192.** `News.lua`, kept as `news` in the account's own ('first', 'told', '1.17'). The next version changes `OF` and its list; 'told' and 'first' then need comparing with the version.

**193.** Here.lua keeps the lists gone through (`trail`) and where each was lit; `ns.HereBack`, asked by Escape.lua before `HereLetGo`. A line counts as leading back by its turned sign and 'go back'.

**194.** `ns.HereRead(down, words)` in Here.lua gives the words, Aloud.lua when: a list newly come to or stepped down counts as down.

**195.** `NearTo` in Inside.lua: squares of 400 yards, each knowing the houses that come within 40 yards of it. Checked against all houses. QuestieDB's caches are shared with Questie and are not dropped.

**196.** `Slowly.lua`: `ns.Slowly(fn, Done)` runs fn as a coroutine from the globe's frame, `ns.Breathe(n)` within it rests after 900 things read; outside it does nothing.

**197.** `box.note` in Find.lua: one line under the rows, for what is still read, for nothing found.

**198.** `c.wait` of a crossing is half its whole round, not its stay at a dock: `Round` (Sky.lua) reckons the stay from it. `ns.QuestAsks(id)`: trade or standing wanting.

**199.** `Reach(one)` (Find.lua) is how close what was looked up is shown; `Beside` (Card.lua) where the card lies; `Room` (Marks.lua) holds the coordinates' plate for everyone, so nothing is written under it.

**200.** Nothing new is built here. The costs and what only the game can tell are at the end of `GLOBE-CYCLES-4.md`.

## Cycles 201 to 250 (from 2027-01-01, 1.18.0)

The queue and the choices are in `GLOBE-CYCLES-5.md`; here is how each was built and why.

**201.** Lua allows 200 names in a file's main part, and `QuestLog.lua` had 194. It is now `Book.lua` (boards, leaves, opening and turning, the inks), `BookMap.lua` (the overview and the portrait), `BookPage.lua` (a quest's page, its buttons, its voice) and `QuestLog.lua` (the list, and what opens the book), loaded in that order. What they share is a field of `ns.Book`, `B`: the frames, how the book stands now (`B.phase`, `B.turn`), what it shows (`B.picked`, `B.shown`), and the functions one part has for another. A part names a function of a later part as `B.Name`, so that it is looked up when it is called.

**202.** The pictures are drawn on flat magenta. They were cut by a threshold, and made smaller with the magenta of the clear pixels still counted in. `globe_journal.cut_magenta` now reckons for each pixel near the edge how much of it is magenta (what red and blue have over green: nothing in the book is purple) and takes that out of its colour; `kept` weighs each pixel by how much of it shows when it makes the picture smaller, and lets the colour of the edge run on into the clear pixels, as the game blends neighbours too. `globe_table.tab` uses the same two.

**203.** `Layout` (Book.lua) reckons the width the words would have on one of two pages; under 300 points at Text Size 100 (`NARROW`) it lays one page instead, up to 1.12 as wide as high (`B.one`). `B.side` is the page that lies open; `B.Side(side)` turns to the other, a leaf lifted off the new page or laid down with the list on it (`Pose`). `B.Select(id, stay)` opens the page unless it is told to stay, which stepping through the list does. Back (Escape.lua's list) asks `ns.QuestLogBack`, which goes to the list only if that is where the page was opened from (`B.listed`): opened from the globe, Back shuts the book. Escape shuts it whole.

**204.** `Place` (BookPage.lua) lays the head at each drawing, each part under the one before by its real height (`ns.TextHigh`). The map takes what is left when a few lines of words have theirs (`WORDS`); the portrait's ring what its own words leave beside the map, and under 46 points it is not drawn and the map has the whole width. The checks have `Book.tidy()`: every line on the open pages, where it is and how wide it is drawn; none over another, none cut short, none off the page.

**205.** A row of the list is as high as its words: `DrawList` measures them (`ns.TextHigh`) at the width that is left beside the word at the right, which is measured too instead of a fixed 92 points. Level, distance, tick and bar hang from the row's first line (`Down`).

**206.** The scroll frames are as wide as their page; the game's bar stands 6 to 22 points right of them, so `Layout` keeps at least 26 points of margin there. The words' own indents of 4 and 8 points are gone. `PART` is the room over a heading, and body text has `SetSpacing(2)`.

**207.** `ns.TableSound` (Things.lua) has two more kinds, `open` and `shut`, and plays nothing within 0.15 seconds of its last. `B.Leaf()` is the one place where a leaf starts to turn, and sounds.

**208.** `B.Kept()` is `ns.Mine().book`: `at`, the quest, and `folded`. How far each page was read (`B.read`) is for the sitting. `B.ScrollTo` reckons a page's end from its new height itself: the game's own scroll range is right only a frame later.

**209.** Twelve plain lines on the boards, six a side, laid once by `DepthLayout`; `DepthPose` shows as many at the left as the open quest's place among `B.order` says (`B.through`) and the rest at the right. No picture is added.

**210.** `ns.PageFoot` tells its page what part of it is in view (`Cut(top, foot)`) as that changes, and the page gives the lines the edge cuts through alpha 0; a paragraph of more than a line or two stays. `Anew()` after each drawing.

**211.** `Taker(id)` is the nearest of QuestieDB's spots for handing in, `Elsewhere(spot)` the name of its zone unless you are in it. Without QuestieDB, or where it knows nobody, the objectives are listed as before.

**212.** `Fold(r, shown, folded, y)`: two strokes, as the arrows at a page's foot, in place of the game's plus and minus buttons, which were blue-grey squares on the paper.

**213.** `Kinds(id, info)`: the tag's number in words of our own (`TAGS`), else the game's word; a group with the players the game suggests; daily or weekly by `frequency`.

**214.** `B.Kept().seen` holds how far each objective was as `4,0,1`, written at each drawing of the open book; `B.was` is what it held as the book was opened. Kept for each character, and forgotten with the quest.

**215.** `ORDERS` and `Kept().questsBy` ('what', 'zone', 'level') in place of `questsByZone`, which is still read where it was set. By level the headings are those of `ns.HowHard`.

**216.** `Link(id)` asks `ChatFrameUtil.InsertLink`, which says whether a line of chat was open to take it; only then is nothing tracked. `Track(id)` is one function for the row, the menu and the page's button.

**217.** `With(id)`: `C_QuestLog.IsUnitOnQuest` for the four of the party, read at each drawing of the open book (every 3 seconds). In a raid nobody is told of: quests are seldom done in one, and forty names are no help.

**218.** `Free()` is the game's own number less yours, `Least()` the two that would be missed least: failed, then far below you, then the lowest that is not for a group; never one that is ready. A row of the list of its own kind (`note`).

**219.** `QuestMenu`: what cannot be done is left out, as in the globe's other menus. `LinkInChat` opens a line of chat where none is open (`OpenChat`).

**220.** What the list says of itself (nearly full, empty) is a `note` row; the empty list's own drawing is gone. A full log is read and drawn in under 30 milliseconds in the stand-in.

**221.** `SayNow()` twice a second while the page is seen: words and arrow from where you stand, and the page laid anew only where the arrow comes or goes. The arrow is the lists' own `mark_point`.

**222.** `B.Region` keeps with each area and spot which objective it is for (`n`, the game's own count); the numbers are laid beside their place where another lies there, and left out where the same number is near. `B.asks` are the lines' buttons, `B.ov.only` the one pointed at.

**223.** `B.ov.view` (`k`, `cx`, `cy`) is the quest's own until another is opened; `Zoom` keeps the point under the pointer. `PutYou` is drawn twice a second with the line above, `PutScale` takes the largest of the round numbers within a third of the width.

**224.** `B.Out(d, p, go)` is how anything on the page leads out onto the globe: the view kept, the book shut, `go()`, and the slip (Slip.lua) put out. What can be pressed on a page is written in the headings' ink.

**225.** `Targets(d)` gives all of QuestieDB's objectives that are not done, each with the line it belongs to (`n`) and the page it opens (`kind`, `id`); `B.look` is the one last looked at. The map's scale moves to the other corner where something lies in its own (`B.ov.taken`).

**226.** `d.things` is everything asked, `d.targets` what the portrait goes through. A line finds its thing by its number (`Thing(line)`).

**227.** `PrizeSays` takes `ns.PrizeFor` (QuestPage.lua) for the item levels, QuestieDB's, and the game's own `GetItemInfo` for the price, which is there a moment later where the game had not read the item: sells best waits until all are known.

**228.** `StandingOf(id)` is QuestieDB's `reputationReward` with the names the game gives its factions (`ns.FactionName`); Horde and Alliance as wholes are left out, and a faction the game does not name is not said.

**229.** `ns.QuestTale(id)` (QuestPage.lua) takes the place of `QuestLeads`: it walks back by what each quest needs, a done one first where one of several is enough. `Over(all, i, t, ...)` lays a button on any line of the page.

**230.** `Initial` splits the first paragraph once for each text, width and text size (`B.cap`); the letter is the body's own font, since where another font's foot lies cannot be asked.

**231.** `Small` makes a word that can be pressed (its text in `b.text`, its ink in `b.ink`); `ButtonsFit` lays the row from edge to edge. The map's scale has a strip of paper under it: on a dark map it was too faint.

**232.** `PageFoot` keeps the height of what stands under the page: the buttons, or the question as high as it is written. `ns.QuestAgain(id)` (QuestPage.lua) says where a quest begins.

**233.** BookNote.lua: `B.Note(child, again)` is a place for a note on any page; `Lay(kind, id, width, y)` draws it and gives its height, `again` lays the page anew when it grows. Kept in `ns.Mine().notes[kind][id]`; `ns.NoteOf(kind, id)` reads it.

**234.** `B.trail` holds the pages that led here; `B.On(id)` goes on, `B.Back()` goes back, `B.Select` from anywhere else empties it. The checks measure a large first letter by its own shape, not its line.

**235.** `Place` has the hand-in in two lengths (`whole`, `short`) and takes the short one where the map has no room.

**236.** `Chapters.lua`: `B.AddChapter{ key, tab, title, order, Rows, Page, First, empty }`, `B.OpenChapter(key, pick)`, two frames shared by all chapters (`B.pages`), a page written with `P.Title/Head/Say/Line/Note/Frame/Button`. `B.chapter` nil is the quests. `Diary.lua` adds 'days'.

**237.** A day keeps `tale` (`{ t, what, value }`, 300 at most) beside what it kept before; `Parts(day)` makes the sentences.

**238.** `DayMap.lua`: `B.DayMap(day, width, high, go, Named)`; `B.InkGround(f, pools, map, box)` in `BookMap.lua` inks the ground for it and for the quest's overview; `B.MapPaper(f)` is the paper and line of both. What is told of a day keeps where it was (map, x, y).

**239.** `Count(day)` in `Diary.lua` adds to `played` (seconds), `xp` and `money` at the day's looks, `PLAYER_XP_UPDATE`, `PLAYER_MONEY` and `PLAYER_LOGOUT`; `P.Figures` in `Chapters.lua` writes them, two to a row where four do not fit.

**240.** `P.Line` takes an `icon` and words `under` it.

**241.** `Forget(all)` in `Diary.lua`: the oldest day without a note goes past seven; older ones keep 80 points of their way. A row of a chapter's list may have a `note`.

**242.** `QuestChapters.lua`: `B.QuestPage(id, P)` writes any quest's page from QuestieDB. `B.Turn(within)` turns from a chapter's page to one it names, `B.TurnBack()` back. Done quests are read with `ns.Slowly`, again when their number changes.

**243.** 'offers' in `QuestChapters.lua`, from `ns.QuestsAll` and `ns.QuestsOf`; its zones are made again when those are read anew or you come to another zone.

**244.** `Week()` makes one day of the last seven (`many`); `B.DayBars(list, width, high)` in `DayMap.lua`. A gap of two hours between two looks is no time played.

**245.** 

**246.** `B.NextChapter(by)`; `B.ToView(scroll, child, b)` brings what is stepped to into view.

**247.** `B.Presses(b, fn)` for everything pressed in the book; `ns.BookKey(what)` has the keys first while it is open; `ns.AbandonAsked`, `ns.QuestKeep` in Escape's list.

**248.** `B.plain`: a plain sheet over each page, soft at its edge by a mask, by the setting Aged Paper.

**249.** `Pose` hides only the pages that do not lie open; `c.Hide(used)` comes after the page is drawn; `B.LinesSeen` cuts a paragraph with `SetMaxLines`; `ns.QuestTale` keeps the last tale. At rest the globe costs 3% more steps than in 1.17.0, moving the same, with the book open 6% more.

**250.** `ns.NewsOf` is the version What Is New tells of; who read that of an earlier one is told once more.

## 1.18.1

`Tip.lua`: each line of a tooltip hangs on the one before it and its ground on the last, so the words cannot leave it however high the game draws them. The words are measured at the scale they are seen at, and their height is asked for again in the three frames after they come up. Higher than the screen, the tooltip gets wider, and after that smaller. Checked by 251 in `globe_book.py`.

## Rules this keeps

- No picture of the game's in the addon; the game's pictures by number only.
- Our code and pictures under the MIT License.
- Plain, standard words in the game.
- Nothing from other addons (Curator's technique was studied; none of its code is used).
