# Globe (Thread): cycles 51 to 100, the maps themselves

Written 2026-12-25, at Globe 1.15.0, for the third run, of 50. What the player asked for: **the indoor maps, the outdoor maps, the dungeon maps and their like.** The rules and steps of a cycle are in `GLOBE-CYCLES.md` and `GLOBE-CYCLES-2.md` and hold here too, with the changes under "The rules". The status table is the run's memory: go on from the first row that is not done.

## What is hard today

Found in the code and in pictures of every kind of map at 1.15.0 (`tools/globe_shot.py`: `dungeon`, `monastery`, `depths`, `farrak`, `core`, `inn`, `cave`, `city`, `field`, `zone`, `zoneclose`), before anything was planned. The game's own pictures are not here, so rooms and ground in them are stand-ins of the right size and place.

**Dungeons and raids**

1. **The map does not say what it is a map of.** A name, half on a room; no levels, no north, no scale. The zone's scroll and What Is Here stop at the dungeon's door.
2. **The floors are a heap.** All of them are drawn, the higher over the lower. The one button takes the top one off; a floor in the middle cannot be looked at, and nothing says which is which.
3. **It does not show where you come in.** Where the game gives no place, and it may give none in any dungeon, the map opens on the middle of the rooms and says in small brown words that it cannot help.
4. **A dungeon in parts is shown in part.** Scarlet Monastery opens on two of its four, with nothing to say that there are more.
5. **There is nothing on it.** No boss, no way in, no name of a room, nothing you have found, nothing you can put there yourself.
6. **On parchment, the ground is a dark square** with a hard edge, and the rooms are the same brown as the ground.
7. **It is found by a long menu of names**, without levels, or by clicking its door on the globe.

**Buildings and caves**

8. **The building does not stand out** from the ground and the houses round it.
9. **It opens only close to a building.** Anywhere else, the wheel stops as close as the globe goes, and a town on parchment has no houses at all.

**Cities**

10. **A city's map cannot be zoomed or dragged.** It is the one kind of map here that can be neither.
11. **It names nothing**: not the quarters, not what a mark is until it is pointed at, and there is no list of what is there.

**Battlegrounds**

12. **You, your group and the game's icons.** No names, no sides, no score, no time; and nothing at all until you are in one.

**Out in the world**

13. **A zone names itself and nothing in it.** The towns, camps and lakes are known by name and shape (`Zones.lua`) and are told only for the one the pointer is over.
14. **What lies past the picture's edge is not said**: which zone, for which levels.
15. **The route, the pings, the measure and the group's names stop** where a flat map begins.

## The measure

What each kind of map tells or does, as it opens, with nothing set up. Yes, no, or in part (½).

| Question | Dungeon | Building, cave | City | Battleground | Zone |
|---|---|---|---|---|---|
| 1. What is this, and for whom? | ½ | ½ | ½ | ½ | yes |
| 2. How large is it, and which way is north? | no | no | no | no | yes |
| 3. Where am I in it? | if the game says; else no | yes | yes | yes | yes |
| 4. Where is the way in, or out? | no | no | no | no | ½ |
| 5. What are its parts called? | no | no | no | no | ½ |
| 6. Which floor is which? | no | no | no floors | no floors | no floors |
| 7. What is in it for me? | no | no | ½ | ½ | yes |
| 8. Where is my group? | ½ | yes | yes | ½ | yes |
| 9. Can I look closer, and move about? | yes | yes | no | no | ½ |
| 10. Can I put something on it, or show it to my group? | no | ½ | ½ | no | yes |
| **Yes, of 10** | **1** | **3** | **2** | **1** | **6** |

**Now**, at 1.16.0 (checked outside the game: `c100` in `tools/globe_maps.py` asks most of it of every kind of map):

| Question | Dungeon | Building, cave | City | Battleground | Zone |
|---|---|---|---|---|---|
| 1. What is this, and for whom? | yes | yes | yes | yes | yes |
| 2. How large is it, and which way is north? | yes | yes | yes | yes | yes |
| 3. Where am I in it? | if the game says; else by the room's name | yes | yes | yes | yes |
| 4. Where is the way in, or out? | yes, on 26 | ½ (caves; a house's door is not known) | ½ (known once gone through) | ½ (no gates) | yes |
| 5. What are its parts called? | ½ (once you have been in them) | yes | ½ (once you have been in them) | yes | yes |
| 6. Which floor is which? | yes | yes | no floors | no floors | no floors |
| 7. What is in it for me? | yes | yes | yes | yes | yes |
| 8. Where is my group? | if the game says; else within 40 yards or not | yes | yes | yes | yes |
| 9. Can I look closer, and move about? | yes | yes | yes | yes | yes |
| 10. Can I put something on it, or show it to my group? | yes | yes | yes | yes | yes |
| **Yes, of 10** (as then, floors do not count where there are none) | **7** | **9** | **7** | **8** | **9** |

## The rules

As in the two runs before, and:

- **One version.** The run is Globe 1.16.0: one changelog entry, begun in cycle 51.
- **A map says only what is known.** What comes from this game's own files or its answers is said plainly. What is remembered from the old world (a dungeon's levels, where its door lets you in) is checked against the rooms' own places here, and says so. What nobody can know from here (where a boss stands) is learned as you play, or put there by you, and never guessed.
- **It works with no place given.** Nothing in a dungeon may need the game to say where you are. Where it does say, everything gets better by itself.
- **All kinds alike.** The scroll, the scale, floors, names, marks, zoom and drag are one thing for every flat map, not one for each.
- **The globe stays level.** What a flat map draws is not drawn while the globe is, and turning the globe draws no more pieces than at 1.15.0.
- Every fifth cycle: the last five read together as one player would meet them, and the queue put in order again. The four readers (`/simplify`) go over the run at cycles 63, 76, 88 and 100.
- **Not used:** the spawn database of a private server. Where creatures stand in a dungeon could be read out of one; it is not this game's, and it is not ours to take.

## The queue

### A. A dungeon's map says what it is

| # | Name | What it is for |
|---|---|---|
| 51 | **The scroll on every map** | Name, levels and north on the scroll of every flat map, in place of loose words over the rooms |
| 52 | **How far is that** | The scale bar on flat maps, in yards and in time on foot; coordinates only where they are true |
| 53 | **Ink and paper** | On parchment: ground faint and soft at its edges, rooms clear on it |
| 54 | **Floor by floor** | Every floor on a rail, one press each; the one picked in full, the others faint under and over it |
| 55 | **All its parts** | A dungeon in parts opens whole, with its parts named; a press goes to each |

### B. Knowing where you are in it

| # | Name | What it is for |
|---|---|---|
| 56 | **Where you come in** | The way in marked, and the map opened on it when nothing better is known |
| 57 | **I am here** | Press the room you stand in: the map learns it by the name the game has for it, and opens there from then on |
| 58 | **Rooms with names** | The names learned are written on the rooms |
| 59 | **Where you have been** | Rooms you have been in are in full ink, the others lighter |
| 60 | **Your own marks** | A boss, a chest, a note, a place to meet: put on a dungeon's map, kept, named |

### C. What is in it for you

| # | Name | What it is for |
|---|---|---|
| 61 | **What is here, in a dungeon** | The list, for a dungeon: levels, your quests for it, what you still need to fetch and from whom |
| 62 | **What has fallen** | The bosses fallen this time, and what you are saved to |
| 63 | **Where it fell** | A boss's place learned as it falls, and marked the next time |
| 64 | **Which dungeon now** | The dungeons as a list with levels, those for you first, with your quests and how far |
| 65 | **Its door in the world** | From a dungeon's map to its door on the globe and the way there, and back |

### D. Together in it

| # | Name | What it is for |
|---|---|---|
| 66 | **Your group, by name** | Names, classes and who is down, on every flat map; and who the game does not place |
| 67 | **Look here** | A ping on a flat map, seen by your group on theirs |
| 68 | **My marks are yours** | A mark of yours sent to your group |
| 69 | **Measure indoors** | The dividers on every flat map |
| 70 | **That way** | A mark picked on a flat map to walk to: how far, which way, on the map and beside it |

### E. Buildings and caves

| # | Name | What it is for |
|---|---|---|
| 71 | **The house you are in** | The building clear, and the ground and other houses quieter round it |
| 72 | **The floor you are on** | Opened on the floor you came in at, or the one Routes knows you are on |
| 73 | **What the house is** | Named by the game's word for it, or by who works in it |
| 74 | **Next door** | From one building to the next without going back to the globe |
| 75 | **In and out without a jump** | The globe and a building's map meet at the same size and place |

### F. Close to the ground

| # | Name | What it is for |
|---|---|---|
| 76 | **Closer still, anywhere** | Past the globe's closest, the ground itself, anywhere in the world |
| 77 | **Towns have houses** | On parchment too, the houses are drawn on it |
| 78 | **It walks with you** | The close map keeps you in its middle until you drag it |
| 79 | **Who works where** | Innkeeper, smith, trainer, bank: on the house they are in |
| 80 | **Ways in** | Caves, mines and towers marked by their mouths |

### G. Out in the world

| # | Name | What it is for |
|---|---|---|
| 81 | **Towns by name** | The places of a zone named on it as you come close, the larger first |
| 82 | **What is over there** | At the picture's edge: the zone beyond, and its levels |
| 83 | **The places you miss** | Those not yet discovered told apart from those you have, by name |
| 84 | **Zone to zone** | A press to the zone next to this one, fitted |
| 85 | **A place's own page** | A town pressed: what is there, who, and how to get there |

### H. Cities

| # | Name | What it is for |
|---|---|---|
| 86 | **Closer in a city** | Zoom and drag, as in a dungeon |
| 87 | **Its quarters** | Their names, on the map |
| 88 | **What is here, in a city** | Bank, auction house, trainers, by kind, the nearest first |
| 89 | **Every door** | Gates, lifts, flight master, ships and portals, and where each leads |
| 90 | **Two looks** | With Minimap Pictures, a city from above, with its houses |

### I. Battlegrounds

| # | Name | What it is for |
|---|---|---|
| 91 | **Whose is it** | Each place named, and in its holder's color and shape |
| 92 | **The score** | Score and time on the scroll |
| 93 | **When it turns** | How long until a place that was taken is held |
| 94 | **Who has the flag** | The flag's carrier by name, and which way |
| 95 | **Before you go in** | A battleground looked at from outside: what it is about, how many a side, where to sign up |

### J. One atlas

| # | Name | What it is for |
|---|---|---|
| 96 | **Every map in one list** | Dungeons, raids, cities, battlegrounds, buildings near you; the ones last looked at first |
| 97 | **What the marks mean, here** | The legend and the foot's line, for the map that is up |
| 98 | **By any hands** | Every new thing by gamepad, keys and one mouse button, counted |
| 99 | **Quick** | What the maps cost, and what can go |
| 100 | **Finish** | The run read as one, the measure again, what to test first |

### Reserve

Used where a cycle turns out not to be worth doing, or as the review says.

- **Rooms named from the game's own table.** The game has a name for every room (WMOAreaTable), but the table is not in this folder, nor on a host this session may reach. With it, cycle 57 starts knowing every room.
- **Roads on the globe**, if Routes has them in a form that can be drawn.
- **A way through a dungeon** along its rooms.
- **A dungeon's map on the minimap's place** while the globe is shut.

## Status

| Cycle | State | What the player got | Commit |
|---|---|---|---|
| 51 | done | Every map, of a dungeon, a building, a city or a battleground, has the scroll: its name, whom it is for, and north | `f168e1c` |
| 52 | done | The scale bar is on every flat map, and the coordinates only where they are true; in a dungeon, how far the pointer is from you | `0015d75` |
| 53 | done | On parchment a dungeon's rooms are ink on pale paper; the ground round them is faint and thins out where it ends | `fb5c61f` |
| 54 | done | A dungeon's floors are a column of numbers, one press each: the one picked stands out over the others | `0028a47` |
| 55 | done | The Scarlet Monastery and Dire Maul open whole with their wings named, and a press goes to one | `67be848` |
| 56 | done | A door marks where you come into a dungeon, and Where I Am goes there while the game does not say where you are | `bacd364` |
| 57 | done | Where the game does not give your place in a dungeon, show the map the room you stand in once; it knows it by name from then on, opens there and goes with you | `0f1d870` |
| 58 | done | The rooms the map has learned have their names on it, on any visit; a press puts one right | `d50de16` |
| 59 | done | In a dungeon, the rooms you have been in on this visit stand out, and the others are lighter | `9ae0130` |
| 60 | done | Put a boss, a chest, a note or a place to meet on a dungeon's map with a press, by mouse, keys or gamepad | `a7bdff8` |
| 61 | done | What Is Here works in a dungeon: its levels, your quests for it and who has what they ask for, those to pick up, and what is on its map | `5b12053` |
| 62 | done | A dungeon's bosses are listed and marked, the fallen ones crossed out; what you are saved to says how many have fallen and when it is new again | `2a2a57a` |
| 63 | done | A boss's place is learned as it falls and marked the next time; and four readers went over cycles 51 to 63: seven mistakes put right, and much less done over again while a dungeon's map is dragged | `f9bea52` |
| 64 | done | Dungeons For Your Level: every dungeon and raid in one list, those for you first, with your quests for each and what you are saved to | `4ad9444` |
| 65 | done | From a dungeon's map to its door on the globe, with the way there, and back by the button Its Map on the door's card | `da173a8` |
| 66 | done | Your group by name and color on every flat map, the dead marked and listed first in a dungeon's What Is Here, and what is known of those the game does not place | `7fa9138` |
| 67 | done | Pings on every flat map: Alt-click, a press on a room or the Group menu, seen by your group on the same map, and Show The Last Ping opens it | `95c7c9b` |
| 68 | done | Your marks on a dungeon's map sent to your group, one or all: they have them on the same map with your name, to keep or take off | `83e3032` |
| 69 | done | The dividers measure on every map, in a dungeon on foot; and by keys or a gamepad with two presses | `b5cdef9` |
| 70 | done | Show Me The Way: a mark, a room or one of your group on a dungeon's or a battleground's map is ringed, with a line from you, how far, and an arrow at the edge while it is out of the picture | `70384a7` |
| 71 | done | The house a building's map is of stands out; the ground round it and the other houses are quieter, in the look you have chosen | `48f9922` |
| 72 | done | A building's map opens on the floor you are on and goes with you, where your place says which that is; that floor's number has your arrow | `2e9db58` |
| 73 | done | A building has its name: the game's own once you have heard it, else by who works there; What Is Here lists your quests in it and its folk, marked on its map | `c2d51f2` |
| 74 | done | On a building's map the houses round it are named and light up; a press goes next door, by mouse, keys or gamepad | `ad34bb6` |
| 75 | done | The globe and a building's map meet at the same size and in the same place, both ways, and zooming such a map (a dungeon's too) is as smooth as the globe's | `40ee9f4` |
| 76 | done | Past the globe's closest it is the ground itself, anywhere there is land, by wheel, keys, stick or the + button; press a house for its map | `4e8caa6` |
| 77 | done | Zoom in on parchment and the houses of a town come up in ink, each room where it stands | `5e0b602` |
| 78 | done | The land from close up keeps you in its middle as you walk, in and out of houses, until you drag it | `a1e1029` |
| 79 | done | Close in, a sign on every house somebody of your side works in: inn, smith, trainer, bank, auction house, stables, shop; press it for the house's map | `c3deb3c` |
| 80 | done | Caves, mines, barrows, crypts and towers have a sign at their mouth, by name; press it for the map; the globe remembers each way in you walk through | `95e3205` |
| 81 | done | A zone in the picture shows its towns, camps and landmarks by name, towns first and larger, more of them as you come closer | `73d55ed` |
| 82 | done | With a zone in the picture, the zones beyond its edges are pointed to by name and levels; a press goes there | `2d014ce` |
| 83 | done | The parts of a zone you have not discovered are told by name: gray on the land with a question mark, and in a list to go down | `7eb675c` |
| 84 | done | Ctrl with an arrow goes to the zone on that side; The Zones Around lists the neighbours with levels and direction (D-pad up, What Is Here) | `d2272d6` |
| 85 | done | A press on a town's dot, or on any place's name, lists what is there: the way, flight point, quests, who works there | `7eab2a8` |
| 86 | done | City and battleground maps zoom and move like a dungeon's: by wheel, drag, keys and stick, and closer in they go with you | `c3cef04` |
| 87 | done | A city's quarters by name: learned as you walk, written on its map closer in, said on the scroll and the plate, found by name; a press goes closer | `9ec0b6d` |
| 88 | done | What Is Here in a city: bank, auction house, mailbox, inn, trainers (yours first) and shops, the nearest first, marked on the map; those you have dealt with are remembered without QuestieDB | `a89c0f0` |
| 89 | done | A city's ways out, each with where it leads: gates (the game's own, and those you have gone out by), its portal, boats, zeppelins, the tram and lifts | `6ef0ba9` |
| 90 | done | With Minimap Pictures a city is seen from above, its ground and its houses where they stand, twice as close as the painted map goes; and what the second reader measured is put right | `d8c58df` |
| 91 | done | Each place of a battleground has its name and a sign of its holder's shape and color, hollow while it is being taken; What Is Here has them by side | `6a41a53` |
| 92 | done | The score of the battleground you are in on its scroll, with how long it has gone on; at the top of What Is Here, with who wins at this rate and about when | `61c19be` |
| 93 | done | A place that is being taken has the time beside its name until it is held, counting down on the map and in What Is Here | `3c13ff6` |
| 94 | done | Who carries a flag, by name, on the map and in What Is Here, with how far and which way; one of yours is walked to as they run | `6dfa2d3` |
| 95 | done | A battleground's map from outside: what it is about, how many a side, from which level, whether you are signed up, the nearest battlemasters, and the places it had when you were last in it | `f6323bb` |
| 96 | done | All Maps, in Go To: every dungeon with its parts, raid, city and battleground and the houses near you in one list, the last five looked at first | `92f6af0` |
| 97 | done | What The Marks Mean, in Tools: the signs in the picture now with what each means and how many there are; pressed, they are ringed on the map | `1dd02c7` |
| 98 | done | Every new map and list reached by gamepad, keys and one mouse button, with the presses counted; down on the D-pad is the menu always, as the foot's line says, and right goes into a list left at the side | `9cc6f41` |
| 99 | done | The map of a city moves with a quarter of the work it took (from above two fifths): the world's ways and marks are not worked out anew at every drawing; each kind of map has a limit it is checked against | `e84fdd1` |
| 100 | done | The run read as one and by two readers: the countdown on a battleground no longer hangs on the game's numbering, its list keeps its width and its lit line, a dropped flag is over whoever's channel tells it, and a city says whose it is on the globe too | `feef71f` |

### Reviews

Written every fifth cycle.

- **After 55.** A dungeon's map now says what it is, how large, for whom, and shows one floor or one wing at a time; it was a dark sheet with a name. Looking at what each dungeon opened on found two faults older than this run: Blackwing Lair opened on another hall, and the Deadmines without its cove. Both came from "the rooms nearest each other", which no one had looked at; the ways in are now a check on every dungeon (56). A map opened in the window kept its small size in the full screen; put right in 55. Seen and left for its cycle: the scroll says what a part is, but the parts are not in Go To (96). The queue stays as it is.
- **After 60.** You can now be somewhere in a dungeon although the game does not say so: the way in, a room shown once, and the rooms been in all hang on it. Read as one player meets them, they are one thing: a press on a room offers "I Am Here" and the four marks in the same list, so the button under the scroll is only the hint that it can be done. Faults found on the way and put right: Tab and Enter did nothing until an arrow was pressed, which is meant (they are your keys until then) and is said in the keys' page; a rooms' look that changed without the map moving was not drawn again. Seen and left for their cycles: none of this is in How To Use yet (97), and the marks are not in What Is Here (61, which is next). The queue stays as it is.

- **After 65.** A dungeon can now be planned from the globe: which one, what for, what is left in it, and the way to its door and back. Read as one player meets it, the list is the way in and What Is Here the page; the menus Dungeon Maps and Raid Maps still list the same dungeons by letter, and go into the one list of 96. The four readers' largest finding is about what comes next: a place on a flat map is told in three ways (a direction on the globe, shares of a battleground's map, yards in a dungeon), and names, pings, a ruler and a way to walk would each have to know all three. So 66 begins with one kind of place for every flat map, and 67 to 70, 86 and the battlegrounds stand on it. The queue stays as it is.

- **After 70.** The flat maps were pictures to look at; they are now something a group plays over: who is where, look here, my marks, how far, that way. All five stand on the one kind of place laid at the start of 66, which was the right order: each of the later four took a fraction of the code the first did, and each works on a battleground without a line of its own for it. Found on the way and put right: a long route shared with the group lost its later stops, as the game takes only so many messages at once; on a battleground nothing of ours was sent on the right channel; Alt-click on a mark opened its card and did not ping. Seen and left for their cycles: What Is Here is not on a battleground's or a city's map (88, 91), and the press on a place there has no menu as a dungeon's room has. All of it hangs on whether the game gives places inside a dungeon, which nobody has seen yet: every part has its answer for when it does not. The queue stays as it is.
- **After 75.** A building's map was a picture of rooms with no name; now it says what the house is, which floor you are on and who is in it, and the one beside it is a press away. The five needed little drawing and much knowing: what the game says over the minimap, and who QuestieDB has standing where. The best of it is the last: with the globe and the map of a house meeting at the same size, the map is no longer another screen but the globe seen from closer, which is what 76 to 80 need. Found on the way: the house's name on the scroll was the zone's when it was opened by zooming in; and on parchment such a map kept the minimap's colors. What Is Here can now be brought by any flat map (`ns.HereFlat`), so 88 and 91 have less to do. Seen and left: a dungeon's map keeps all its floors, as there they show where you have been; the names by trade are English, like the addon. The queue stays as it is.
- **The readers at 76** (four of them, over everything since 63). Taken: who works where is placed a few at a time after it is read, and each is put in their house once, where every house asked went through everyone; a house pointed at is lit by itself, without a new drawing; your group's distances are written again without making a dungeon's whole list anew; the way to a place is drawn again only as you move; one way to ask where someone stands (`ns.UnitGround`) in place of four; each map of the land says what kind it is (`d.kind`). Kept for their cycles: one map for a land with the house as part of it (78), one camera for every flat map (86), what a map says and lists by its kind (85, 88), where you stand worked out in one place (78).
- **After 80.** 76 to 80 made the land from close up a map of its own: the ground itself, towns with their houses, a map that goes with you, signs for who works where and for the caves. Pictures looked at again: town, ground, inn, mine, a zone's caves. What is still hard: from zone height the globe says a zone's name and little else, so 81 (towns by name) and 82 (what is over there) come next as queued; a town's services are found by looking about, not by a list, which 85 (a place's own page) has to bring; a cave you have not been to has its way in only about right. The order stays. To see first in the game: whether the signs of caves stand at their mouths, and whether the rooms on the globe lie where the painted map has them.
- **After 85.** The world between the zone and the house was empty; now it has names, neighbours, the places missed and a page for each place. What was looked at over again: a zone's middle (a strip of coast beyond another zone pulled Westfall and Darkshore out of their own pictures), the scroll's words ("Discovered 7 of 13" did not fit), the read of what is discovered (it waited for the fog's own drawing, so with minimap pictures it was never read). Next, 86 to 88 are the same for a city; first the one camera for all flat maps is looked at, since a city's map cannot be moved yet.
- **After 90.** 86 to 90 made a city's map one you work with, as a dungeon's is: closer, its quarters, what is in it, how to get out of it, and what it looks like from above. Two readers went over cycles 77 to 88 with the four questions of the skill (reuse, simplicity, waste, depth). Done of what they found: who works where is read in one place for all that show it (`ns.WorkersFor`); a followed city map is drawn some twenty times a second and not at every frame; names with no room are no longer written and measured at every drawing; the neighbouring zones, whose ground a trader stands on and the list of all places are worked out once; a mailbox met again throws nothing away; the smaller place at a spot (`ns.AreaAt`), the points a yard and the kept tables have one helper each; the zones' keys are all in Beyond.lua. Left for later: one table of trades for houses and cities; names on the land that carry what they do, so that nobody asks whether they are towns or quarters; one camera for all flat maps (large: a cycle of its own, not before 100). Order of the rest: as it was. The marks a battleground needs (91 to 94) come from the game's own calls, so each starts with looking them up.
- **After 95.** 91 to 95 gave a battleground what one looks at a map for in one: whose each place is, the score, when a place turns, who has the flag, and before all that what it is about and who signs you up. All of it is read from the game's own calls, and none of it can be seen outside the game but against made-up answers: of the whole run this stretch most needs a look in the game. What is most likely to be off: the numbers of the game's pictures for held and taken places (from the old game), the order of the two lines of the score, and the seconds a place takes, which correct themselves. Where the game tells less than expected, the map has the names and says no more. Order of the rest: 96 to 100 as they were; the list of what to test first (100) begins with a battleground.

- **After 100.** 96 to 100 made one thing of it all: one list of every map, what the marks mean on the one that is up, the same presses for every hand, a limit on what each map costs. Two readers went over cycles 89 to 99, one for faults, one for waste. Of the faults all six are put right, and one was a serious one: the countdown until a place turns went by the game's number for the place, and the game most likely has another number for each state it is in, so it would never have begun; our own made-up answers had one number, which is why no check saw it (they have several now). Of the waste: battlemasters are looked for once and only their distances worked out again, a mark's place on a flat map is worked out once, and seven small helpers that had been copied from file to file are one each. Read as one player would meet it: every map answers the same questions in the same places. What still hangs on the game: whether it gives places inside a dungeon, how it tells of a battleground, and how its own pictures look under our ink.

## What it costs

Drawn along the same path outside the game (60 steps in full screen; milliseconds there, only to be compared with each other; the best of three).

| Picture | Pieces, 1.15.0 | Pieces, 1.16.0 | A drawing, 1.15.0 | A drawing, 1.16.0 | Left still, 1.15.0 | Left still, 1.16.0 |
|---|---|---|---|---|---|---|
| Whole globe | 636 | 636 | 6.7 | 7.1 | 0.28 | 0.31 |
| Whole globe, night | 636 | 636 | 7.5 | 7.4 | 0.30 | 0.33 |
| Continent | 558 | 558 | 7.9 | 9.6 | 0.31 | 0.39 |
| Zone | 222 | 222 | 6.5 | 6.9 | 0.25 | 0.28 |
| Close | 112 | 112 | 4.2 | 5.5 | 0.20 | 0.26 |

The globe's pieces are the same; the time that came on top is the names of towns and landmarks and the arrows to the next zones. The flat maps cost far less than the globe: dragged, a dungeon takes about a twentieth of what the globe takes over a zone, a city a twelfth, a city from above a sixth. The addon is 0.18 MB larger, zipped.

## Choices taken

Each is one that could have gone another way. The cycle's commit can be turned back on its own.

- **The queue.** Dungeons first and most: they had the least. Cities and battlegrounds after the shared parts are built, as they get most of what a dungeon gets by being the same kind of map.
- **51.** A dungeon's levels where the game does not give them: the old world's, marked "about", rather than none. This game may have moved them.
- **56.** A dungeon still opens whole, and not on its way in as the queue had it: on the whole you see where the door is and where it leads. Where I Am is the press that goes there.
- **57.** The rooms you show are kept for all your characters: the dungeon is the same for each. A room's place is the spot you pressed, not a room's outline, as one name often covers several rooms.
- **58.** No outline or tint of a room by its name: the game's pictures are of parts of the building, and a named room may be several of them.
- **59.** It is for this visit and not for ever: in a dungeon the question is what is left to do now. No new setting: Fog Of War does the same out in the world.
- **60.** A press on a room opens the list at once, with no key held: the rooms had nothing else to press for, and a gamepad has no Ctrl. The map pin's own key does the same there.
- **61.** Quests out of the log only with QuestieDB: the game has no list of a dungeon's quests to ask.
- **62.** A boss nobody has told of is not listed, and no list of bosses is written into the addon.
- **63.** A place you marked yourself stands before the game's, and the game's before the one learned.
- **64.** A dungeon you have a quest for stands under For You Now whatever its levels are.
- **65.** Of several doors the one nearest to you is meant.
- **66.** In a raid only your own party and the dead are named, as forty names would cover the rooms; the others are named when pointed at.
- **67.** Alt-click on a mark pings it, where it opened the mark's card before.
- **68.** Marks of others are not kept unless you say so, and they go with the group.
- **69.** Indoors only the time on foot is told, as you do not ride there.
- **70.** The line is straight: the addon has the rooms' pictures but not their doors, and a way through walls that looks like a path would mislead more than a line that plainly is none.
- **71.** A building's map on parchment is ink on paper too. It kept the minimap's colors before, which looked like another addon's map in the middle of a parchment globe.
- **72.** The globe works it out itself and does not ask Routes (Thread), which has levels of its own: that would tie the two addons' versions together. An upper floor that lies wholly over the lower one is not noticed; it is then one press away.
- **73.** A house nobody knows is not called "House": it goes by the town, which is more use. Only the nearer of town and zone is on the scroll, which is narrow.
- **74.** Next door keeps your zoom where the house fits it, instead of fitting each house anew: going round a town with the picture jumping in and out made one lose the way.
- **75.** Closing a building's map leaves you close to the house, a notch further out, rather than fitted to the town as before: the way out is then one move.
- **76.** Only a house under the pointer (8 yards, it was 40) opens its own map: near a house it is now the ground you get, with the house on it.
- **77.** Houses on the globe only with parchment; a building over 200 yards (a town built as one) is left out, since it has its own map.
- **78.** Walking out of a house keeps the map up, on you, where it used to close. While it follows, the wheel zooms about you and not the pointer. A house's own map lies still while you are in the house.
- **79.** The signs go with Places in Show, not with a switch of their own. Somebody whose trade says nothing (a cook, a hero) gives a house no sign.
- **80.** A cave's mouth is taken to be its model's own middle, from where these run into the hill, until you have walked through it. A tower's sign waits until you are closer. Which models are caves was told from their places and shapes; the uncertain ones are left as houses.
- **81.** Part of Names On The Globe, no switch of its own; at most 26 at once.
- **82.** A zone whose name is in the picture is not pointed to; at most six, those with most of the edge first; with Names On The Globe.
- **83.** Gray alone would be hard to tell apart, so a question mark stands after the name; the line in What Is Here lists the parts, and the switch for their marks is at the foot of that list.
- **84.** Ctrl with the up and down arrows were already the floors of a dungeon: the same keys go north and south on the globe; a city gives way to a zone lying nearly as much on that side.
- **85.** Dots for towns only; the page is a list in What Is Here's panel, not a window of its own; bare ground still opens the card.
- **86.** Four times as large at the most: past that the game's picture is a blur (cycle 90 goes on from there). Zooming in on yourself keeps you in the middle; from a city you are not in it is about the pointer.
- **87.** The quarters are learned, not typed in from memory: a place we could not check is worse than one that comes a walk later. They are written from one and a half times the whole city on, as the game's own picture may have names of its own.
- **88.** Those of a kind who stand within 25 yards of each other are one place, so a bank's four tellers are one line. The nearest is by the straight line, not by the streets: the game gives an addon no streets.
- **89.** Gates are learned by going out of them rather than typed in, as the quarters are. A jump of more than 60 yards out of the city with nothing cast is a portal of the city's own; over 1,500 it is somebody else's magic.
- **90.** The style you have chosen for the globe picks a city's look too, so there is no new setting. A followed city map moves some twenty times a second, not at every frame: walking is no smoother with more.
- **91.** The three signs take the place of the game's little pictures on a battleground: those tell towers from graveyards, but whose it is only by a tint of color. What kind of place it is, is in its name.
- **92.** On the scroll the sides are signs, as their names do not fit; What Is Here has the names. A game to three flags is not reckoned ahead.
- **93.** How long a place takes in this game is not known to me for certain, so it starts from what it was in the old game and corrects itself after the first one it sees through.
- **94.** Whoever carries your flag is named but not placed: to find them out from other signs would be to know more than the game means you to.
- **95.** The levels a battleground starts at are the old game's, as the game itself says only whether you may go in; where it says you may not, your level is shown beside it.
- **96.** Dungeons For Your Level stays beside it: that one answers which dungeon now, this one where is the map of.
- **97.** Not one long legend of forty signs but a short one of those in the picture. The foot's line for gamepad and keys already says what a press does on what the cross is on.
- **98.** The menu on the D-pad's down goes before stepping into What Is Here that is left open: that has its own button.
- **99.** Whose house is whose stands in one table (City.lua's `ns.HOUSE_OF`), and the game's words for where you are are asked in one way (`ns.GameWords`). One camera for both kinds of map stays undone: they turn and zoom by different rules, and nothing the player sees would come of it.
- **100.** What the readers found that only makes the older files shorter (ten more of the small `Ask`) stays as it is: working files are not touched for looks at the end of a run.

## End

All 50 cycles are done: 50 changes, one commit each, nothing swapped or taken back out. No setting was added, and saved choices are kept. Every check passes outside the game. Nothing of it had been seen in the game then; it was tried since and is good (told 2027-01-01): `GLOBE-TEST.md` says what to look at, in what order, beginning with a battleground. What is left for another run is under Reserve, after The queue.
