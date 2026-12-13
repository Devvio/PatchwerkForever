# Blueprint: routes through the insides of buildings, caves and cities

Asked for on 2026-12-12, after Ironforge's halls were added in Routes 1.5.2: "with all of the interiors added as well, we need to path through and around them as well." Three questions were asked the same day; the answers are in the table at the end.

Routes 1.5.3 (heights where floor meets land; another session) is finished first, and this starts from its `tools/walls.py`.

**All five milestones were built on 2026-12-13, as Routes 1.6.0**; `tools/PLAN.md`, "Levels", has the whole account. Nothing is committed or built into the game, and none of it has been tried in the game: that is yours.

- *Milestones 1 and 2* (the levels in the tools, the planner and the packed data on them). All three maps are rebuilt and packed with levels. Eastern Kingdoms: 140,000 cells on levels 1 to 3 and 5,054 joins, 85% of the walked floor known (30% on the ground, 55% higher); Kalimdor 145,000 cells and 5,225 joins, 91%; Zephras Isle 9,400 and 278, 93%. The data grew from 5 MB to 6.5 MB in all. The prototype and the game's own planner both route into and out of Goldshire's inn (ground floor, upper floor, cellar), both tunnels of the Fargodeep Mine, the Undercity, caves in Tanaris and Desolace and a building on Zephras Isle.
- *Milestone 3* (whole maps). Flight masters and the stops of zeppelins and the tram are on the level at their height; the Undercity's flight master is walked to; its three lifts are laid by hand (20 s each, a guess). From Tirisfal to the Trade Quarter: 709 yards, 118 s by a lift. Against the data before levels, no route is lost; the 60 that are longer all used a step of 18 to 147 yards between two floors before.
- *Milestone 4* (in the game). `Levels.lua`: the level you are on is followed, and on a route taken from the route's own trail; a spot's level by the rule below; **Switch Level** and `/thread level`; arriving on the spot's level. The stand-in walks 56 routes in and out, on foot and riding: all arrive, 3,846 of 3,850 looks on the right level.
- *Milestone 5* (showing it). The trail is fainter on other levels than yours (**Fade Other Levels**), the route's words say "to an upper level" or "to a lower level", README and CHANGELOG. Globe's building maps are not done: that is Globe's work.

**What building changed in the plan:**

- *Which level a spot is on.* "The lowest that has something over it" took the cellar of Goldshire's inn for the inside of the inn. The rule is now: the ground where something lies over it (the inn's floor), and where the ground is the top (a hill over a cave) the lowest floor that is walked. Water under a deck does not count.
- *Which level you are on.* The map alone cannot tell a ramp from the floor that goes on under it: both can be walked to from where you were. So on a route the trail's own level is taken, where it is a level you can have walked to; without a route the map alone is right for 91% of the looks in the stand-in's walks. `/thread level here` switches the level you are taken to be on (not in the plan before).
- *The data says of each cell with more than one level* which levels are there, from the lowest floor to the highest, and which is the lowest walked (not only "which have something over them"): Switch Level needs the order to say "above" and "below".

**To learn in the game:** whether `IsIndoors()` is true in a cave and in the Undercity on this client (the guess after logging in rests on it); how the following feels after a jump from one floor to another; how long a lift of the Undercity really takes.

**What the trial before building changed in the plan:** level 0 gets a simpler rule than 1.5.3's, see "Which level a floor goes on", 1.

## What you get

1. A route leads **into** a mine, a cave, an inn's upper floor, a cellar, a keep, the Undercity, and through them to the spot, instead of stopping at the nearest ground outside.
2. A route goes **round** the walls inside them, as it goes round a town's houses today.
3. A place with one level over another (a mine under a hill, a walkway over a street, a room over a room) is known on **every** level, not only the wider one.
4. Where a spot has two levels, the route goes to the one inside. A key and `/thread level` switch to the other one, and that is remembered for the spot.
5. Flights can start and end at the Undercity.

## Where it lives

In **Routes (Thread)** and its three map data addons, as **1.6.0**: the data's format changes, so the four are released together as always. The tools that make the data are in `tools/`. Nothing in the base or the other parts has to change; Globe (Thread) can use the level of each point of a route later (milestone 5).

## Where things stand

Measured on 2026-12-12 on the yard-by-yard walk that `walls.py` already makes of every structure (the walks kept by the 1.5.3 session; its rules as they stood that evening):

| | Eastern Kingdoms | Kalimdor |
|---|---|---|
| Floor that can be walked, in yards | 3.5 million | 3.6 million |
| Known to the planner | 55% | 59% |
| On another level than its cell's | 29% | 28% |
| In a cell that is wall (too narrow, or a room not entered) | 16% | 13% |
| Places not known | 7,098 | 5,696 |
| Cells they would fill | about 122,000 | about 111,000 |
| Cells holding two levels | 95,627 | 91,129 |
| Cells holding three | 10,485 | 7,568 |
| Cells holding four or more | 2,164 | 766 |

Most places are small (5,055 of the Eastern Kingdoms' are three cells or fewer: a doorstep, a stair's head), but most of the cells are in the large ones: 22 places of a thousand cells or more hold 51,000 cells there, 19 hold 42,000 on Kalimdor. The largest:

- **Eastern Kingdoms:** the great model at world (259, 318) (8,407 cells), the Undercity at (1593, 261) (6,648), the crypts at (-11117, -1640) (3,478), two in the Searing Gorge at (-6586, -1369) and (-6616, -1253), the model at (956, -3948).
- **Kalimdor:** the place at (-8417, -4386), 84 to 219 yards under the ground (11,364 cells; likely the Caverns of Time), five places in Silithus 30 to 100 yards under it (its hives), (5276, -518), (3384, -3771), Maraudon's side at (-1265, 2942), Teldrassil at (9630, 2518).

| Have | Missing |
|---|---|
| The walk: every floor a character can get onto from the open ground, yard by yard, with its height (`walls.walk`, into `over`) | Only one level a cell is kept; the yards of the others are dropped in `walls.decide` |
| Walls and doorways on the cells, heights where floor meets land (1.5.3) | The same on a second and third level |
| Links between two cells far apart (tunnels, bridges, lifts): `Extra.lua`, `s.far` in `Planner.lua` | A join between two levels at a stair, a cave's mouth, a ramp |
| `IsIndoors()` in the game (Globe uses it) | The height of the character: `UnitPosition` gives none on this client |
| Heights of flight masters, the tram's doors and the boats' stops (the game's own tables) | The height of a quest spot, a guide's step or a map pin |
| 24 gates at most in a block today, of 32 the numbering allows | Room for the joins' gates where a block has many |

## How levels are held

**A level is a copy of the map's grid, set beside it.** The grid of a map is 64 tiles wide. Level 0 is the ground as it is today. Level 1 lies 64 tiles further east, level 2 another 64, level 3 another 64: a cell `(x, y)` on level `n` is stored at `(x + 8192 * n, y)`. Everything the planner does with cells, blocks and gates works on a higher level as it does on the ground, with no new kind of thing in the data:

- the cells of a level are tiles like any other (most of them empty, so they pack to almost nothing);
- its blocks have gates and walks, and a block's gate joins the gate across the block's edge, on the same level;
- a route's point is turned back into a place in the world by taking the level off (`x % 8192`).

Four levels in all. A cell holding more (some 300 cells on the Eastern Kingdoms, 80 on Kalimdor) keeps its four widest.

**What changes in the format:** a block's number is `y * 1024 + x` and no longer `y * 256 + x`, and a gate's number is `block * 64 + its place` (32 today: the joins' ends are gates too). That is all. `pack.py`, `nav.py` and `Planner.lua` change together, and `lua_trips.py` keeps proving the Lua planner against the prototype.

**Which level a floor goes on** (`walls.py`, after `decide`):

1. **Level 0 is the land wherever the land is open**, with the floors that lie on it (within 2.5 yards: a house's ground floor, a porch, a ramp's foot). Where there is no land (a city built as one piece, a bridge, a pier, Ironforge) it is the floor that is the cell's own, as today. A floor that does not meet the land beside it in height always gives way to the land: it is not lost any more, it goes to a higher level. So 1.5.3's weighing of which of the two to keep (the wider stretch of ground, the way one cell wide) is not needed with levels, and neither is walling land for a floor's sake.
2. Every other floor of three yards or more in a cell is a piece; a storey over the land is one too (1.5.3 counts a floor within 6.5 yards of the land as one level with it). Pieces that the walk joins yard to yard, cell to cell, are one **place**: a mine, an upper floor, a walkway.
3. A place is laid on the lowest level that is free, from its widest cell outwards in the order of the climb from there, so a whole floor is laid before the stair off it is followed to the next. Where it passes over itself (a room over a room, a winding stair) the part above takes the next level.
4. On every level the ground's rules hold: a cell less than half open is wall unless a way leads through it, a wall along an edge shuts it, and two floors side by side too far apart in height are not joined.
5. A room of fewer than four cells that leads nowhere is dropped, and whatever no join leads to.

**Joins.** A join is the shortest walk, yard by yard, from a cell that is a way on one level to a cell that is a way on another: a cave's mouth, the head of a stair, the end of a walkway. It may lead through up to 24 yards that belong to no cell (a doorway narrower than a cell, a narrow stair), so a room behind such a door is reached too, and two rooms on one level are joined through the door between them. In the data a join is a link: the same thing a bridge or a lift is today, costing the walk between its ends. Of joins close together between the same two rooms one is kept, and a block keeps 24 ends of joins at most (each is one of its gates); with the gates on its edges the fullest block then holds 41 (41 blocks hold 32 or more), so a block's gates are numbered to 64. Two parts of the ground that a floor cut apart when it went to a higher level are joined the same way.

**Size.** About 120,000 more cells a continent on some 330 tiles, against 4 to 5 million of dry ground (and more of water): two or three per cent more data, and a block of a higher level is read only when a search goes there.

## Which level you are on

The game gives no height. The addon knows where you are on the map, and whether you are indoors. So:

- **It follows you.** As long as it knows your level, the next one is the level you can have walked to from the last place: the same level, or the other side of a join you just crossed. This is a small search round the last cell, each time your place is read.
- **When it has nothing to go on** (logging in, a hearthstone, a flight, a long gap): at a place with one level, that one. With more: the one that fits `IsIndoors()`. For that the data says of each cell that has more than one level which of them have something over them (packed as the roads are: a mark a cell).
- **When it is wrong** the key and `/thread level` put it right (see below); and crossing a join puts it right by itself.

## Which level a spot is on

- **Known heights first.** A flight master, the tram's door, a boat's stop and a lift's end have a height in the game's tables: they are on the level nearest it.
- **Else inside** (your answer): a spot that lies over a cave, a mine or a room is taken to be in it. As built: the ground where something lies over it (an inn's floor, not its cellar); where the ground is the top, the lowest floor that is walked; water under a deck does not count. (The plan said "the lowest that has something over it", which took the cellar.)
- **Switch.** A key (**Switch Level**) and `/thread level` move the destination to the next level at that spot, said in chat ("Routing to the level above", "Routing to the level below", in the game's plain words). The choice is kept for that spot (by map and cell) with your other saved data, so the next route there starts right.
- **Arriving.** You have arrived when you are at the spot and, where the addon knows your level, on the spot's level. Where it does not know, being at the spot is enough, as today.

## What it looks like

- The trail is one line as before. Its parts on another level than yours are drawn fainter (a setting, on by default), so a line that runs under your feet is not taken for the way ahead.
- The step text says where a route goes inside: "into the mine" is not known, but "inside" and "up" or "down" are: the join's two heights.
- Globe's building maps draw every floor, the higher over the lower. Each point of a route carries its level, so the route can be drawn on its floor, not on top of all of them. That is Globe's work, after Routes'.

## What stays as it is

- **Dungeons and raids** are maps of their own with no ground data: not part of this.
- **Lifts** are in no file. The Undercity's three are added by hand from the model's own floors (the top and the foot of each shaft), as Thunder Bluff's were from marks.
- **Doors that are shut** (a key, a quest) are not known: a route goes through them.
- **A room behind a dungeon's entrance** that the walk gets into from the open world is walked like any other; where that leads a route somewhere a character cannot go, the entrance is shut by hand.

## To find out while building

- How many links the planner's search and the game's memory take well: thousands of joins a continent against 92 links today.
- What the simpler rule for level 0 does to routes on the ground (the sweep will say): a floor that held a cell of open land no longer does.
- What the search for "the level you can have walked to" costs each time your place is read, and how far it has to look.
- Whether `IsIndoors()` is true in caves and mines on this client, and in a city under the ground. (In Ironforge the whole city is level 0, so nothing rests on it there.)
- What the walk reaches behind dungeon entrances, and which of the large places above are of that kind (the crypts at (-11117, -1640), the model at (956, -3948)).
- How much memory a search over four levels holds at its worst (`lua_shell.py` reports it).
- Whether a hand-in or a quest spot inside a two-floor inn is more often upstairs or down; the rule above says down.

## Milestones

1. **Levels in the tools.** `walls.py` sorts every floor onto a level and writes the joins; `world.load` and `nav.py` (the prototype) read them; pictures by level. Proven on windows: the Undercity, a mine under a hill (Elwynn's Fargodeep), an inn with an upper floor (Goldshire), Thunder Bluff (the planks, the rope bridges, the cave under Spirit Rise), Ironforge (nothing lost). The survey above is the yardstick: known floor from 55% to 90% or more.
2. **The planner.** The packed format with levels, `Planner.lua` on it (`WorldOf`, `Nearest` with a level, the search's guess, the line), `pack.py`. `lua_trips.py` and `lua_journeys.py` equal the prototype; a new check routes into each of milestone 1's places and out again.
3. **Whole maps.** All three maps rebuilt, `sweep.py` old against new with every changed route explained and nothing lost, crossings, flight masters (the Undercity's walked to, its lifts by hand), all existing checks.
4. **In the game.** The level you are on, the level a spot is on, **Switch Level** and `/thread level`, arriving. Checked in the stand-in (`lua_shell.py`); then yours to try.
5. **Showing it.** The fainter trail on other levels, the step text, README and CHANGELOG; Globe's building maps drawing the route on its floor.

Each milestone ends with its offline checks passing and a report. Milestones 1 to 3 change only the data and the planner: a route on the ground changes only where level 0's simpler rule changes the ground, and the sweep lists each such route. Milestone 4 is the first that needs trying in the game. *Found in milestone 2, for milestone 4:* a deck over water (Menethil Harbor, Booty Bay) is a level above the water under it, so the rule "inside" must not take the water or the ground under a deck for the inside: of the levels at a spot, water does not count.

## Your answers

| Question (2026-12-12) | Answer |
|---|---|
| Which comes first: finishing 1.5.3 or this? | Finish 1.5.3 first |
| How to do it: a blueprint, building straight away, or only the biggest places by hand? | Blueprint, then build |
| Which level, where a spot has two and nothing else says? | Inside, with a key to switch |
