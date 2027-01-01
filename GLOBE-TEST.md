# Globe (Thread) 1.14.0: what to look at in the game

(Newer first? 1.18.0 is at the end of this file, with ten minutes of its own to begin with.)

**1.14.0 to 1.17.0 were tried in the game and are good** (told 2027-01-01). Their lists stay here to go back to; what is new and not seen yet is 1.18.0, at the end of this file.

All of this was built and checked outside the game (`tools/lua_globe.py`, `tools/globe_shot.py`). It is in the order to test in: the first ten minutes find what matters most; each part after it can be done on its own. The number is the cycle in `GLOBE-CYCLES.md` that made it, and each cycle is a commit of its own.

## First: ten minutes, the things most likely to be wrong

If one of these fails, write it down and go on; the rest does not hang on it.

| Cycle | Do this | It should |
|---|---|---|
| 1 | Open the globe in full screen, then as a window, zoomed right out | The ball fills most of the height; the finer ring is sharp, its studs round, and no join shows in the knotwork |
| 23 | Full screen: look at the close knob in the upper right corner | It is whole. (Seen cut off in 1.10.0; the cause is still not known, and it cannot be seen outside the game) |
| 1 | Log in, open the globe for the first time, on each continent | Your continent faces you. Close, turn it, open again: it is as you left it |
| 2 | Follow a route, track a quest, set and track a map pin, in turn | The ring moves to each, with the right name; the distance falls as you run toward it |
| 12 | Go To, with a route or a tracked quest | Where I Am, Next Stop with its name and how far, your inn, Find A Place; the lines and small titles between the groups |
| 13 | Fit a zone, then click bare ground, a flight point, an inn or a dock | A card beside it; it stays with its place as the globe turns, and never lies outside the picture |
| 14 | Zoom in to a zone and click its scroll | The list opens under it; the numbers agree with your quest log and the game's flight map |
| 16 | Open the quest log with ten quests or more | What is ready to hand in comes first, then the nearest; the distances are about right |
| 18 | In the quest log, press Show On Globe | The globe comes in on all of the quest's areas; Back To Its Page is at its foot |
| 24 | Gamepad: open the globe, press the D-pad down | The globe's menu at the left, its first line lit; down and up go through it, the first button presses, the second goes back; your character's action bar does nothing meanwhile |
| 22 | Turn or scroll while it glides | It stops gliding at once and does what you do |
| 7 | Size the window from its smallest to full screen | The buttons never lie on each other; Show and Tools go to the top row once there is room; World Map goes first where there is none |

## A new player

On a character of an account that has not opened 1.14.0, before anything else is set.

| Cycle | Do this | It should |
|---|---|---|
| 6 | On a character of an account that has not seen it (or Tools > How To Use The Globe): do the five things with the mouse | Each is ticked as it is done, not before; then the panel offers the map key; Yes makes M open the globe |
| 6 | The same with keys bound, and with a gamepad | The lines change to those keys' names, or to the sticks and buttons, once they are used |
| 6 | In full screen, and in a small window | On the board's left field in full screen; in the lower left corner in the window; it can be dragged, and its X closes it |
| 10 | Move the globe with keys while the welcome is open | It speaks of keys, not of the gamepad (until now it took any key for a gamepad) |
| 7 | Point at each button, with and without a key bound for it | A line on what it does, and the key where there is one |
| 8 | Show, then each of the four looks, over a zone with quests | The marks change at once, the look is ticked, the menu stays open |
| 8 | Turn one box off by hand, try a look, then My Own Choice | Your boxes are as you had them |
| 8 | Point at a look in the menu | A line says what it shows |
| 8 | All Settings, with the globe in full screen and in a window | The options page is seen: in full screen the globe closes for it |
| 9 | Options > AddOns > Patchwerk Forever > Globe (Thread) | The everyday page first; What Is Shown, The Map, and Light And Table under it; a box that hangs from another is greyed when that one is off |
| 9 | On an account that had Tide Lines or Moving Things off, or Name Backing on, before 1.14.0 | It still looks as it did |
| 9 | /globe stats on, then off | The drawing numbers under the globe come and go; a photo has none |

## The whole globe

Zoomed right out, in full screen.

| Cycle | Do this | It should |
|---|---|---|
| 1 | Look at the hour circle at the top of the ring, by day and by night | It sits on the north point and its hand can be read at its smaller size |
| 4 | Look at the whole globe, then a continent, then a zone, with a full quest log | No name lies on a mark or on another name; none is far from the land it names |
| 23 | Zoom right out and look at the names of the seas | No two on each other; in a tiny window one of them may be missing |
| 6 | Night Lights and Level Colors on the board, with both on | At home between the scenes, not over them (the field lets a panel nearer its ends now) |
| 21 | Finish a quest, then open the globe zoomed out | A sealed letter lies on the left of the board with '1 quest to hand in'; pointed at, it names the quest; a click goes to where you hand it in |
| 21 | Hand it in and open the globe again | The letter is gone |
| 21 | Use your hearthstone, then open the globe | The stone on the right is dull with 'Ready in N min'; when it is ready it glows |
| 21 | Open What Is Here while the letters lie there | The panel takes the letters' place, and they come back when it is closed |
| 21 | Zoom in | Letters and stone slide off with the scenes; nothing is left on the map |
| 24 | Options, The Map, Colors: For Color Blindness, at night with QuestieDB | The four quest lights and their key change: yellow, blue, dark red and near white |
| 15 | Zoom out to a continent and click its scroll | Up to six zones, and you agree with the first one or two; none that only the other side starts in |
| 15 | Click the first zone | The globe goes there and the list turns into what is here |
| 15 | The same without QuestieDB | The zones by level alone, with your own quests counted |
| 15 | On a character at the highest level | The zones for it, or a line that none is known, and no error |

## Out in a zone

With a full quest log, zoomed in where you stand.

| Cycle | Do this | It should |
|---|---|---|
| 2 | Look for yourself in a city, on snow and on sand | The white arrow with its blue glow is seen at once, and turns the way you face |
| 2 | Turn the globe until the next stop is out of view, zoomed in and with the whole globe showing | The arrowhead stands at the edge on the right side, its words inside the picture; a click turns the globe there |
| 3 | Stand on a flight master or a quest giver and open the globe zoomed in | Its mark stands beside your arrow, not under it |
| 3 | Zoom out over a zone with many quests; point at a mark with +2 or more | It opens after a moment on a dark ground; each mark in it can be pointed at and clicked; it closes when the pointer leaves |
| 4 | Turn the globe slowly and let it rest; zoom slowly in and out | The names do not jump about: a zone's name may shift by a line, a continent's only once the globe rests |
| 5 | Look at the numbers on quests and route stops, by day and by night | Dark on a pale disc, in its middle |
| 10 | Point at a quest, a flight point, a dock, a friend's zone, the map pin, a dungeon | Name in gold; under it in grey what it is; how far; in blue what a click does |
| 17 | A zone with a full quest log, one quest selected | Its areas are gold and stand out; the others' lines and numbers can be read on grass, sand and snow |
| 17 | Point at a quest's area, then at its mark | All its areas light up in blue, either way |
| 17 | Point where two areas lie over each other, then click | Both quests are named; the click asks which |
| 17 | No quest selected and only a few in the zone | They are shaded in blue as before |
| 14 | Turn to the next zone with the list open | It changes with the zone within a moment, with no hitch |
| 14 | With QuestieDB, a zone you have few quests in | How many there are to pick up, a second or two after the list is first opened |
| 14 | Click the line for parts not discovered | Faded question marks come up on the map, and go with another click |
| 14 | Drag the list elsewhere, close the globe, open it again | It is where you put it |
| 24 | A flight point not found beside one that is; a pin with Stop Leading Me; someone of your group dead | Told apart at a glance, without looking at the color |

## The quest log

| Cycle | Do this | It should |
|---|---|---|
| 16 | Click By What To Do at the top, close the book, open it again | The quests are under their zones, and stay so |
| 16 | Pick a quest with others in the same field | The page names them as worth doing with it |
| 16 | Walk toward a quest with the book open | Its distance goes down, and it moves up the list, without the page jumping |
| 18 | Press it; then do the same with a right-click, with the Step Out key and with a gamepad | The book opens at the same page each time, and the globe is where it was before |
| 18 | Show On Globe, then drag the globe far away | The button goes, and a right-click steps out as usual |
| 18 | Click a quest's mark on the globe | The button reads Open Its Page |
| 22 | Open the quest log and click on it while the cover swings | It is open at once |

## Finding and traveling

| Cycle | Do this | It should |
|---|---|---|
| 11 | Find A Place (Go To, or its key), with QuestieDB installed, nothing typed | What you found last, then the nearest innkeeper, one who repairs, your class's trainer, each with how far; no hitch as it opens |
| 11 | Type innkeeper, repair, bank, stable | The nearest of your side; the one it goes to stands there in the game |
| 11 | Type barens, then ashenvlae | The Barrens; Ashenvale |
| 11 | Type two letters, then Down, Down, Enter | The third in the list is lit and gone to; the arrow keys work without Alt |
| 12 | Go To, your continent | Its zones with their levels in color; the list scrolls and does not run off the screen |
| 12 | Go to three places, save a view, then Go To again | The three are listed, newest first; the view is listed by its zone |
| 13 | Take Me There on the card | Your map pin is there, the game's arrow leads you, and Routes (Thread) draws the way; the button says Stop Leading Me |
| 13 | The card of a far place, with Routes (Thread) installed | A line for the flight, with the flight point to go to; the time is close to what the game takes |
| 13 | Share, alone and in a group | Link It In Chat puts the pin's link in your chat line; Ping It For Your Group is there only in a group |
| 13 | A double-click on the ground of a fitted zone | It zooms in on the spot; the card that the first click opened is not in the way |
| 16 | A card open, then Go To > a zone | The card goes away |
| 16 | Take a photo with What Is Here open | The list is not in it, and is back after it |
| 19 | Go To > Ways From Here | The hearthstone (ready, or how many minutes), flights with times, docks with where they go, flight points not yours yet |
| 19 | Use your hearthstone, then look again | Its line counts down in minutes |
| 19 | Click a line | The globe shows that place; the list stays |
| 19 | Close it with its cross, once with What Is Here open before and once without | What Is Here comes back only if it was open |
| 19 | Routes (Thread) turned off | The hearthstone and the flight points are still listed |
| 20 | Click a place so that its card opens, then right-click twice | The first closes the card, the second steps out |

## In a party

Needs one more player, better one with the globe.

| Cycle | Do this | It should |
|---|---|---|
| 20 | Join a party | A Group button comes beside Quest Log; it goes when you leave the party |
| 20 | Open it with a member far away and one in a dungeon | The nearest is first, with how far and the zone; the one in the dungeon has no place and cannot be clicked |
| 20 | Zoom in where a member is out of the picture | An arrow at the edge in their class's color, with name and distance; two who stand together share one |
| 20 | Group > Ping A Place, then click on a mark | It pings there; the other player (with the globe) sees the rings, or an arrow to them |
| 20 | In a raid | No arrows for members, only the list |

## Keys and gamepad

| Cycle | Do this | It should |
|---|---|---|
| 24 | Gamepad: Show, Exploring; then Go To, a continent, a zone | The look changes and the list stays; the globe turns to the zone and the list goes |
| 24 | Gamepad: the quest log. D-pad up and down, left and right, the first button, the right stick | From quest to quest; along the page's buttons, each with its words; Show On Globe; the page scrolls |
| 24 | Bind The Globe's Menu to a key; the same with that key and the keys that turn the globe | The same. With the light out the keys turn the globe again |
| 24 | With the mouse: Go To, Show, Tools, Route | The game's own menus, as before |
| 3 | The same with keys and with a gamepad: Next Mark over a stack, then Fit | The stack opens under the cross, Next Mark goes to each in turn, Fit presses the one named |
| 10 | The same by keys and by gamepad, at the cross in the middle | The blue line begins with your key, or with the gamepad's own button picture |
| 22 | Step through marks with the Next Mark key, slowly and then fast | Short hops are quick; pressed fast, the globe flows on without stopping at each |

## Sizes and Reduce Motion

Last, as they change how everything else looks.

| Cycle | Do this | It should |
|---|---|---|
| 5 | Set Text Size to 70, 100 and 160% and open: the quest log, Night Lights, Level Colors, Find A Place, a harbor's board, the Explorer's Ledger | Every line is whole, nothing lies over something else; the quest log's lines stand further apart with larger text |
| 23 | Text Size at 160%, in the window and in full screen | The buttons' words are larger, also in the quest log; none is cut off |
| 23 | Make the window as small as it goes | Where I Am and Go To at the top, Route and Quest Log at the lower left; nothing on anything else; no scroll over the map |
| 23 | Drag the corner slowly | The gold frame goes with it all the way |
| 22 | Turn Reduce Motion on, then pick a far zone under Go To | No slide: the globe is there, a little faint for a moment. Dragged and let go it stops at once |
| 22 | With Reduce Motion, look for anything that still moves (candle, clouds, sea, storms, portrait, ping, a flight) | Nothing does |
| 25 | With Reduce Motion, open the globe during a flight | Your arrow goes along the dashed line in small steps, five a second; the line itself stands still |
| 25 | Take hold of the window's corner and drag it about, small and large | The buttons go along with it without a stutter, and lie right at every size |

# Globe (Thread) 1.15.0: what to look at in the game

Cycles 26 to 50 (`GLOBE-CYCLES-2.md`), built and checked outside the game; tried in it and good (told 2027-01-01).

## First: ten minutes, the things most likely to be wrong

What hangs on how the game itself behaves, which cannot be seen outside it. Details are in the table after this one.

| Cycle | Do this | It should |
|---|---|---|
| 26 | Pointer over the globe's window: hold an arrow key, then move the pointer off and hold it again | It turns the globe; then it turns your character, who never sticks |
| 26 | Full screen: run with W or the mouse, open chat with Enter, type | Your character runs, the chat takes every letter |
| 27 | Take up a gamepad with the globe open | The line at the foot names its buttons as they are printed on it |
| 34 | Push the left stick a little, then to the rim | Slow enough to aim, then quick; let go, it stands still |
| 37 | Open a card, a list and the quest log, and press Escape again and again | One thing closes a press, then the globe; the game's menu only after that |
| 40 | Show, Easy To Read; then the same again | Larger, plainer, still; then as it was |
| 42 | Point at marks at the picture's right and lower edges | The tooltip lies beside the mark, never over it, never off the screen |
| 46 | Turn on Text to Speech in the game's options, step down a list | Each line is read; nothing is read over the game's own voice |
| 48 | Get into a fight in full screen with a gamepad or keys in use | Your character has them at once, no red error in the chat; the line says so, and says when it is over |
| 49 | Settings by gamepad: Text Size, hold right | The words grow as you hold it |

## Cycle by cycle

| Cycle | Do this | It should |
|---|---|---|
| 26 | Nothing bound to the globe. In full screen: arrows, Page Up, Page Down, Home, Backspace, Tab, Enter, Space, Ctrl-F | Each does what the README's table says; letters go through; no error is shown |
| 26 | Hold W or run with the arrows, then move the pointer onto the globe's window and let go | Your character stops when you let go: it never runs on |
| 26 | The globe in its window, the pointer over your character: arrows, Tab, Enter, Space | Turn, target, chat and jump as ever |
| 26 | Hold an arrow over the globe while a fight begins | The globe stops; from then on the keys are your character's |
| 27 | With a gamepad, then with keys: look at the foot of the window on the globe, on a mark, with a card open, in the menu and in the quest log | The line names the right button for each thing and what it does; each does that when pressed |
| 27 | The same with an Xbox and with a PlayStation gamepad, and a Switch one if at hand | A, B, X, Y or Cross, Circle, Square, Triangle, as printed on it |
| 28 | Go To, Kalimdor, with a gamepad: hold down; let go; hold up | It goes on after a moment, then faster, stops at the last zone, and stops the moment you let go |
| 28 | In the same list: the shoulder buttons, Page Up, Page Down, Home, End; then with no list open | A page, the ends; with no list open the shoulder buttons do what they are bound to |
| 29 | With a gamepad, then with keys: steer the cross onto a flight master, letting go a little short of it; then nudge it off | It comes to rest on it, gold round it, its name beside it; nudged off, it stays off |
| 29 | Steer slowly over a crowded place (a town with quests) | It slows a little over each mark and never sticks |
| 29 | Look for the cross on snow, on the sea, and at night | It is seen at once |
| 30 | In a zone with many marks: the right shoulder button a few times, then the left as often | From mark to mark to the right by where they lie, and the same way back |
| 30 | In its window: turn with an arrow, then move the pointer into the world (or click there), and press Tab, Enter, Space | Target, chat, jump: the globe lets go of them at once |
| 31 | Open a flight master's card with a gamepad and with Enter; left, right, press Share, step out, press Take Me There | The white frame goes along the buttons; Share is a list; stepping out of it leaves the card as it was; the pin is set |
| 31 | Press a key bound to Go To, then click the Go To button | A list at the side; a menu at the pointer |
| 32 | With a gamepad, somewhere far from you: press the left stick, twice; the right stick, twice | To you and back; the whole globe and back |
| 32 | D-pad left, B; D-pad right, up and down, B, D-pad right; the same with Ctrl-L and Ctrl-H | The quest log opens and shuts; What Is Here opens with a line lit, is let go of, and goes |
| 33 | Go To, Find A Place with a gamepad: write "cros", choose with the shoulder buttons, go with the third button | The faint letters are passed over; The Crossroads is listed; the globe goes there |
| 33 | Find A Place with the mouse, its ABC button | The same letters, clicked; there again the next time; typing still works |
| 34 | Turn with the left stick: a little way out, half way, to the rim; zoomed out and close in; zoom with the right stick at the same time | Slow enough to aim, then quick; the same speed on the screen at every zoom; both at once |
| 34 | With a stick that drifts, if one is at hand: leave the globe open | It turns slowly for four seconds, then stands still; the stick still works |
| 34 | After using the gamepad, move the mouse over the globe | The cross goes, and what is under the pointer is told |
| 35 | With the left button only, no wheel and no dragging: from the whole globe to a flight master, set the pin, and back out | Everything can be done with clicks |
| 35 | Hold + and an arrow; let go outside the button | It goes on evenly and stops when you let go |
| 35 | Make the window as narrow as it goes | The arrows go first, then − and +; nothing overlaps |
| 36 | Press on a zone, hold for two seconds without moving, let go; press with a small wobble | The globe goes to the zone both times, and does not stir meanwhile |
| 36 | Drag the globe slowly | It takes hold after a few points and then follows the pointer as before |
| 36 | The close buttons, the window's corner, lines of the lists | Taken at the first try; the lists do not look loose |
| 37 | Open a zone's card, then Find A Place, then press Escape three times | Find A Place goes, then the card, then the globe; the game's own menu does not open until a fourth press |
| 37 | With the quest log open over the globe, press the mouse's back button; press it again | The book closes; then the globe steps out. The globe itself never closes by it |
| 37 | Hide the game's interface (Alt-Z) and bring it back with a card open | The card is still there |
| 38 | In full screen, add a place to My Route from its card, twice | The plate says it is in My Route, then that it is in it already; it goes after a few seconds |
| 38 | Put the pointer on the plate | It stays until the pointer leaves |
| 38 | Tools, What Was Said, by mouse and by gamepad | The last answers with how long ago; choosing one says it again |
| 39 | Remove your map pin with a Ctrl-click, then press Undo beside the message | The pin is where it was, and leads you if it did before |
| 39 | Remove a stop from My Route, then Ctrl-Z | It is back in its place in the list |
| 39 | Go To a far zone, then Ctrl-Z; the same with a gamepad: D-pad down, first line | The globe goes back to the view before |
| 40 | Show, Easy To Read; look at a zone and at the whole globe; Show, Easy To Read again | Larger, plainer and still; then everything as it was |
| 40 | With it on, change one of its settings by hand, then turn it off | The one you changed stays, the rest go back |
| 41 | Look at the whole globe at noon and at night, and at a zone full of quests | Outlines and courses are plain without being heavy; the seas' names are readable on the dark side |
| 41 | Open the quest log on quests of several colors | Each level is readable on the paper, and its color still says how hard it is |
| 42 | Set Text Size to 150 and point at marks near each edge of the picture, at the buttons and at lines of What Is Here | The words are large, beside the thing, wholly on the screen |
| 42 | Hold the pointer on a mark while the globe turns or glides | The words go along with the mark and vanish when it does |
| 42 | Point at another addon's pin, and at a reward in the quest log | Their own game tooltips as before |
| 43 | Open Go To by gamepad or keys, step through it, open Kalimdor | Headings, the gold bar and the rail; the bar stays in view as the list moves |
| 43 | With the mouse only, click the rail under and over its gold piece | A page on, a page back, to the list's ends |
| 44 | Open the quest log with quests above and below your level, one half done and one ready | The words, the bar and the tick are where they belong, also with Text Size at 150 |
| 44 | Click "more below" on both pages until the end | The page moves on, then back to the top; the wheel and the scroll bar still work |
| 45 | Stand in the open, read which way your next stop is, and walk that way by the minimap | The direction is right; it changes as you go round the place |
| 45 | Measure from one town to another | The way named is from the first to the second |
| 46 | Open a quest's page and press Read Aloud; press it again; turn to another quest while it reads | It reads the title, what to do, the text and the rewards; it stops at once |
| 46 | Turn on Text to Speech in the game's Accessibility options; step through the globe's menu quickly, then slowly | Only the lines you rest on are read, each once, and never two at a time |
| 46 | Have the game read a chat message while the globe reads | Neither cuts the other off for good |
| 47 | Press F1 over the globe, then touch a gamepad's stick or D-pad while the page is open | The page turns to the gamepad's; the names are those on your gamepad |
| 47 | Press the gamepad's Back button with the globe open, with and without something bound to it | Without: the page of controls. With: what you bound, as ever |
| 47 | Bind a key to one of the globe's actions and open the page | It stands there, marked as yours |
| 48 | Open the globe in full screen, turn it with a gamepad's stick, and get into a fight while you hold it | The globe stops, your character has the stick, the line says so; after the fight the stick turns the globe again |
| 48 | Open the globe in a fight with a gamepad in hand | The line is there from the first |
| 48 | Press the key the line names | It closes the globe, in the fight |
| 49 | By gamepad: the globe's menu, Settings, Text Size; hold right, then press the first button | The words grow as you hold it and stop at 160%; the press puts them back to 100% |
| 49 | Open the same settings in the game's options afterwards | They show what you chose in the list |
| 50 | By gamepad at the Crossroads: Where I Am, then the right shoulder button, again and again | Each mark of the crowd once, then on to the east; never back to one you were at |
| 50 | Each of the ten questions in `GLOBE-CYCLES-2.md`, with a gamepad alone and with keys alone | As few presses as the table says |
| 50 | Look at a quest with a green or blue reward | Its name is a dark green or blue, not black |

# Globe (Thread) 1.16.0: what to look at in the game

Cycles 51 to 100 (`GLOBE-CYCLES-3.md`), built and checked outside the game; tried in it and good (told 2027-01-01).

## First: the things most likely to be wrong

What hangs on how the game itself answers, which had to be made up outside it. A battleground first: nothing else rests on so many guesses. Details are in the table after this one.

| Cycle | Do this | It should |
|---|---|---|
| 91 | On Arathi Basin's map, compare the signs with who holds each place | Blue shield the Alliance's, red diamond the Horde's, grey round nobody's, an empty middle while it is being taken. If one is wrong, say which place and state |
| 92 | Look at the scroll while the score counts | Your side first, and the points right; if the two are the wrong way round, say so |
| 93 | See a place assaulted, and wait until it turns | A clock beside its name that runs out as it turns; the first time it may be off, the second not |
| 94 | In Warsong Gulch, see a flag taken and dropped | What Is Here names who has it, and no longer once it is dropped |
| 56 | Go into any dungeon, open the globe and press Where I Am | The door stands in the room you came into |
| 57 | In a dungeon, press I Am Here and then your room | It has the room's name from then on. If the button is never there, the game has no room names there: say in which dungeon |
| 53 | Open the maps of the Deadmines and Zul'Farrak from Go To, All Maps, on parchment | Rooms easy to tell from the ground, in the game's own pictures (the preview had only squares) |
| 54 | Press through the floors of Gnomeregan | Each number shows rooms that belong together |
| 77 | On parchment, zoom in on Goldshire or any town | Its houses fade in where the painted map has them |
| 90 | With Minimap Pictures, open your city's map | The city from above, in its place |

## Cycle by cycle

| Cycle | Do this | It should |
|---|---|---|
| 51 | Open the globe in a dungeon, a city, an inn | The scroll has its name and a line on what it is; Globe and All Floors stand under it, over the map's pictures; nothing is written over the rooms |
| 51 | Look at the levels on a dungeon's scroll | Without "about" if this game's group finder lists the dungeon |
| 52 | In a dungeon where your arrow is on the map: point at a room | "Cursor: 60 yards east" or the like; with no arrow, nothing |
| 52 | In a battleground, point at a flag room | The same coordinates players call out |
| 53 | Open the maps of the Deadmines, Scarlet Monastery and Zul'Farrak from Go To, on parchment and with Minimap Pictures | Rooms easy to tell from the ground; no hard edge; Zul'Farrak's ground strong. If the rooms' own pictures are pale on this client, say so: their ink is one number (`INK`, Inside.lua) |
| 54 | Open Gnomeregan, the Blackrock Depths and the Deadmines, and press through their floors | Each number shows rooms that belong together, and the others faint under them. Where rooms of one floor are split over two numbers, say which dungeon |
| 55 | Open the Scarlet Monastery and Dire Maul from Go To; press a wing, then Back | Each name lies on the wing it says; Library is the one with the books' halls. Dire Maul's East is the one with the satyrs |
| 55 | Open Blackwing Lair | Razorgore's room, Vaelastrasz's, the long hall and Nefarian's balcony are all there; if not, say what is |
| 56 | Go into any dungeon, open the globe and press Where I Am | The door stands in the room you came into. It is the one thing on these maps set from memory of the old world, so one look per dungeon settles it |
| 57 | In a dungeon, open the globe: under the scroll stands I Am Here. Press it, then the room you stand in. Walk to another named room and back | You: and the room's name on the map, which goes back to it by itself. If the button is never there, the game has no room names in that dungeon: say so, and the way in is all there is |
| 58 | With two or three rooms shown to the map, open that dungeon from Go To, in town | Their names on the rooms; pressed, a short menu; Undo after Take It Off |
| 59 | Walk through a few rooms of a dungeon with the globe closed, then open it | Those rooms in full, the rest lighter. Where the game does not give your place, only rooms you showed it with I Am Here count |
| 60 | Target a boss, open the globe and press its room | A short list with A Boss: and its name first; then a skull with the name under it, still there after a reload |
| 61 | With a quest for a dungeon in your log, open that dungeon's map and press its scroll | The quest with how far it is; pressed, the quest log opens at it. The rooms are beside the list, none under it |
| 62 | Kill a boss with the globe's map of that dungeon open | It is crossed out in What Is Here, and on the map if it has a mark there |
| 62 | Open the map of a raid you are saved to | The list says Saved, how many of its bosses have fallen, and how long is left |
| 63 | Kill a boss, and come back to that dungeon another day | It is marked where it fell, not crossed out |
| 64 | Go To, Dungeons For Your Level | The ones you have quests for are on top, then those for your level. Pressed, the dungeon's map opens |
| 65 | On a dungeon's map press Its Door in What Is Here, then Its Map on the card | The globe turns to the entrance, with a mark there; the button brings the dungeon's map back |
| 66 | In a dungeon with a party, open What Is Here | Your Group is listed: distances if the game gives places there, else within 40 yards or near you |
| 66 | On a battleground's map, look for your party | Their names stand under their marks |
| 67 | With another who has the globe, Alt-click a room on a dungeon's map | Rings spread there on both maps, with your name; with their globe closed a line in chat says where |
| 68 | With another who has the globe, press a mark of yours in a dungeon, then Share With Your Group | It is on their map of that dungeon with your name; Keep It As Mine makes it theirs |
| 68 | Share a route of 20 stops with your group | All 20 arrive, within about ten seconds |
| 69 | In a dungeon, Alt-drag from one room to another | The brass dividers stretch between them, with the yards and the time on foot; the map stays where it is |
| 69 | With a gamepad, Tools, Measure, then two presses at two places | The dividers go with the cross and stay after the second press |
| 70 | In a dungeon, press the way in, or one of your group | It is ringed; where the game gives your place, a dashed line runs to it and the yards go down as you walk |
| 70 | On a battleground, press a flag or a graveyard | The same, until you are there or press it again |
| 71 | Open the globe inside an inn, on parchment and with Minimap Pictures | The inn is clear, its neighbors and the ground lighter (on parchment) or darker |
| 72 | Go into an inn or a mine, open the globe, and go upstairs or deeper | The floor shown is the one you are on once you stand where only one floor is; a floor picked by hand stays |
| 73 | Go into an inn, open the globe, press What Is Here; then zoom in on the houses beside it from outside | The inn has its own name and lists who works there; the houses are called by their trade, or by the town |
| 74 | On the map of an inn, zoom out a little, point at a neighbor and press it | It lights up, then the map moves over to it, no closer than before, with its own name, floors and folk |
| 75 | Zoom in on an inn as close as the globe goes and one notch more, then all the way out again | No jump in size or place either way; the wheel eases |
| 76 | Zoom in anywhere on land as far as it goes, and on; press a house; zoom out | The ground comes up as large as the globe had it, houses open, and zooming out goes back to the globe |
| 77 | On parchment, zoom in on Goldshire or any town, and drag about | Its houses fade in, in ink, stay on their places as you turn, and are the same ones as on the ground's own map past the closest |
| 78 | Zoom in on yourself past the closest, walk about, into an inn and out again; drag the map; press Where I Am twice | You stay in the middle, the inn's map takes over at the door and gives way to the ground outside; a drag holds it still; Where I Am brings it back, and then goes to the globe |
| 79 | With QuestieDB, zoom in close on a town you know, on parchment and with minimap pictures; point at a sign and press it | The signs come up after a moment on the right houses, name who works there, and open that house's map |
| 80 | Look over a zone you know for the signs of its caves and mines; press one; walk into a mine and out | The signs stand at the mouths (about), with the right names; the mine's map shows the way in; once walked through, it is exactly where you went in |
| 81 | Zoom in on a zone, slowly, and turn the globe a little | Its towns are named first, then landmarks, then farms; no name lies on another or on a mark, and none hops about |
| 82 | Fit a zone in the picture and look at its edges; press one of the names there | Each neighbour is named on its own side, with its levels; the globe goes to it and fits it |
| 83 | On a zone you have not finished, open What Is Here and press the line of parts not discovered; go to one of them | The list has their names; the place is gray with a question mark on the globe, and turns to an ordinary name once discovered |
| 84 | Go to a zone; press Ctrl with the arrows a few times. With a gamepad: D-pad up, choose a zone, choose another | Each press goes to the neighbour on that side; the list follows to the zone chosen |
| 84 | Click Westfall and Darkshore from further out | The zone is in the middle and fills the picture |
| 85 | Press Goldshire's dot or name; press a line of its page; press the name again | The page lists the way there, flight point, quests and folk of that town; a line goes to it; the same press puts the page away |
| 86 | In a city open the globe, zoom in with the wheel, walk; then drag the map; then Where I Am | It keeps you in the middle as you walk; dragged, it stays where you put it; Where I Am brings it back to you |
| 86 | Zoom a city's map and a dungeon's in and look at the edges of the picture | Nothing of the map lies over the wooden frame or outside the window |
| 87 | Walk or ride through Orgrimmar or Stormwind, then open the globe and zoom in twice | The quarters you passed are named where they are; the scroll says the one you are in |
| 87 | Look at the whole of a city's map | Whether the game's own picture already has names drawn in. If it has none, the quarters should be written on the whole of it too |
| 88 | In a city open the globe and What Is Here | The nearest bank, mailbox and trainers are listed and marked; a press goes there; the map lies beside the list |
| 88 | Turn QuestieDB off, open a mailbox and a bank, then the globe | Both are in the list, at the right place |
| 89 | Walk out of a city by a gate, come back and open What Is Here | Ways Out has the gate, at the place you left by, with the zone it leads to |
| 89 | Use a hearthstone or take a flight out of a city | No gate is made of it |
| 90 | Open a city's map, then Map Style > Minimap pictures | The city from above, houses in their places, every mark where it was |
| 90 | Walk through a city with its map zoomed in and following you | It goes with you smoothly |
| 91 | In Arathi Basin or Alterac Valley, open the globe | Every place is named; a blue shield is the Alliance's, a red diamond the Horde's, a grey round nobody's |
| 91 | Let somebody assault one | Its sign gets an empty middle within a second, and it is first in What Is Here |
| 92 | Open the globe in a battleground that has a score | The scroll has the same points as the top of the screen, each beside its side's sign, and it counts on by itself |
| 92 | Stay in Arathi Basin with it open for half a minute | What Is Here says who wins and in about how long; hold more places and it changes |
| 93 | Watch a place being taken in Arathi Basin | The time beside its name comes to nothing as the place turns; if it is off the first time, the next one is right |
| 93 | The same in Alterac Valley | Five minutes, or what the one before took |
| 94 | In Warsong Gulch, when one of your side takes the flag | Their name is on the map beside the flag and in What Is Here, and goes within a second or two of the flag being dropped or brought home |
| 94 | When one of the other side takes yours | Their name is in What Is Here, 'out of sight' |
| 95 | Open Warsong Gulch from Go To while you are in a city | What it is about, 10 a side, from level 10, and a battlemaster near you; pressed, the globe goes there |
| 95 | Sign up, and look again | 'You are signed up', with how long you have waited, counting |
| 96 | Go To > All Maps | Every map, by kind, the last ones first; press Library and the Scarlet Monastery opens at it |
| 96 | The same with a gamepad | Down goes through the list, A opens a map |
| 97 | Tools > What The Marks Mean, over a zone, in a dungeon, in a city | Only signs that are there are listed, and what is said of each is true |
| 97 | Press a line | All of that kind have a gold ring; pressed again, they have not |
| 98 | With a gamepad and What Is Here open, D-pad down | The menu opens, not a line of the list |
| 98 | Open a list from Tools, leave it with the second button, D-pad right | It is stepped through again |
| 99 | Drag a city's map, in both looks | It moves smoothly; boats' and flights' ways that cross it are still there |
| 100 | On a battleground, step to a place in What Is Here with a gamepad or keys, and walk about | The same place stays lit however the list is sorted; the map beside it does not change size |
| 100 | Look at Orgrimmar or Stormwind from the globe | The scroll says City of the Horde, or of the Alliance |

# Globe (Thread) 1.17.0: what to look at in the game

Cycles 101 to 200 (`GLOBE-CYCLES-4.md`), built and checked outside the game and **not seen in it yet**.

It needs QuestieDB (it comes with Questie) for most of what is new: with it off, the globe should be as 1.16.0 was, and All Pages says what is missing.

## First: ten minutes, the things most likely to be wrong

If one of these fails, write it down and go on; the rest does not hang on it.

| Cycle | Do this | It should |
|---|---|---|
| 101 | Log in with Questie on, and open the globe | No red error, nothing in chat but the one line about What Is New |
| 102 | Find A Place, three letters of a creature you can see | It is there, with its level; no stutter; Enter shows it with you in the picture |
| 103 | Find A Place, an item you carry | Its picture and name are right, and so is how many you have |
| 111 | What Is Here, Who Lives Here, where you quest | The creatures you meet, at their levels |
| 121 | With Mining or Herbalism, zoom right in | The game's own pictures of ore and herbs; no green squares |
| 123 | What Grows Here, Your Trades | Your skills are the numbers the game tells |
| 142 | What Is Here, the line of quests to pick up | None you have done, none you cannot take |
| 151 | With a full bag or worn armor, What Is Here | You Need says it, and only then. A hunter with arrows is told nothing about arrows |
| 153 | Die once | The ring and the list lead to your body |
| 161 | The card of a far town | Quickest, with a flight you really have; its price as the flight master's |
| 177 | Type today in Find A Place | Day or night is right, and so are the holidays |
| 193 | With a gamepad: Go To, All Pages, open one, go back | The line you came from is lit; your character does nothing meanwhile |
| 199 | In the small window, open a creature's page | The page and the card lie beside each other |

## All of it, by cycle

| Cycle | Do this | It should |
|---|---|---|
| 101 | Log in with QuestieDB installed and wait half a minute | Nothing in chat from QuestieDB about Patchwerk; quests to pick up and innkeepers are on the globe as before |
| 102 | Find A Place, and type the name of a creature you can see | It is listed with its levels and about how far; Enter goes to where one stands |
| 102 | Type three letters and watch the picture | It does not stutter while the names are read the first time |
| 103 | Find A Place, type an item you would buy or gather (Refreshing Spring Water, Copper Ore) and press Enter | A page with its sellers or its veins, the nearest first; the first seller is the one you know of |
| 103 | With a Skyborne character, zoom in to a zone for your level | Quests to pick up are marked and counted in What Is Here |
| 104 | In a town, Find A Place, type mailbox, and press Enter | The mailbox you know of; the page lists the zones with others |
| 104 | Type copper vein and press a zone in its page | The globe goes there, near enough to see that zone's part with them |
| 105 | Target a creature and open Find A Place | It is the first line, 'your target'; pressed, its page opens |
| 105 | Look up a creature one of your quests asks for | The quest stands under Wanted For |
| 106 | Look up an item you carry | 'You have' and the number in your bags and bank together |
| 107 | Copper Vein's page, Show Them All, then press Durotar | Orange dots all over Durotar, the nearest to you ringed |
| 107 | Close the globe and open it again | They are still there; What Is Here's first line tells of them |
| 108 | Drag an item from a bag onto the globe | Its page opens, and the item is back in the bag |
| 108 | Open Find A Place, then Shift-click an item in a bag | Its page opens; nothing is written into the chat |
| 109 | Type copper and press Down past the last row | The list moves on; the last line says how many more there are |
| 109 | Look up a sword a dungeon's boss drops | Dropped By names the boss, 'in' its dungeon; pressed, the globe shows the door |
| 110 | Type three letters right after logging in | 'Looking for more ...' for about a second, then all of it |
| 111 | What Is Here in the zone you quest in, then Who Lives Here | The creatures you meet there, with their right levels; press one and its page opens |
| 112 | Show > Zones Colored By Level, and zoom in to the zone you know best | The levels written on the land are those you meet there; towns of your own side have none |
| 113 | What Is Here, Who Lives Here, Rare, Show Them All | Each haunt says whose it is when pointed at; press one for its page |
| 114 | Target a rare creature, and slain one if you can, then look at the zone's list of rares | A question mark for met, a tick for slain; its page tells the day |
| 115 | Who Lives Here, Elite, Where They Are | The camps of elites you know of, by the names of their places |
| 116 | Who Lives Here, Where To Fight | Places you would go to yourself; the first is not far and has plenty of your level |
| 117 | Point at a town of the other side, in a zone you share with them | Its sign instead of the dot, and: Its people will attack you |
| 118 | What Is Here, Around You, out in the wild | What you see round you is on the list; a skull for what is too strong |
| 119 | Zoom in to a zone and click the open ground | Here: two creatures with their levels, and how many more; in red if some are too strong |
| 120 | Zones Colored By Level on, close in, and turn the globe about | Smooth, and no level written through a name |
| 121 | With Mining or Herbalism, zoom right in | The ore and herbs you would pick are marked with their own pictures; those that teach you nothing more are not |
| 122 | Find A Place: a herb you can pick, and one you can not yet | In words and color whether you can, and what it asks for |
| 123 | What Is Here, What Grows Here, in a zone you gather in | What you know to be there, with the right skills, and your own skill over it |
| 124 | What Grows Here, Your Trades, then Mining or Herbalism | The zones you would go to yourself; a click goes there and lists what grows |
| 125 | With Fishing learned: What Grows Here, over the schools of fish | Whether fish get away from you there is as you know it |
| 126 | What Grows Here, Show All Chests | The camps and caves where you have met them; not each stands there at any time |
| 127 | Your Trades, a trade close to the end of its step | Learn More Now, with a teacher who has it for you; click it to be shown them |
| 128 | What Grows Here, A Round Of Them, with Mining or Herbalism | Ten numbered stops in a walk that does not double back; Undo clears them |
| 129 | With Skinning: What Grows Here, Leather | Beasts only, and the skill beside each is what the game asks for |
| 130 | Find A Place: type 'herbs', then 'rares', then a trade of yours | The list stands near the top, and picking it opens it |
| 131 | Press the open ground of a zone that fills the picture, then Keep This Place, and write a name | A small flag lies there with that name; its card says Your Place; Undo takes it off; another character sees it too |
| 132 | Press a place of yours, then Change, Another Sign, Danger | The flag becomes a skull; Undo makes it a flag again |
| 133 | Keep three places in two zones, then Go To, Your Places | The zone you are in first, its nearest place on top, with yards; a press shows it with its card |
| 134 | Write /globe The Barrens 52 30 The Crossroads, then /way 45 61 | The globe opens there with the card of that name; the second in your own zone. With TomTom on, /way stays TomTom's |
| 135 | In a group with another player who has the globe: Share on a card, Send It To Your Group | They read who sent what, find it in Your Places under From Your Group, and Keep This Place makes it theirs |
| 135 | Link It In Chat with no line of chat open | A line opens with the place's name, zone, numbers and the link; before, nothing happened |
| 136 | Your Places, As Text, Ctrl-C, paste into a file; take the places off, paste the lines back, Take Them In | They are all there again with their names and signs; Undo takes them all off; Escape closes the window |
| 137 | Keep a place, open What Is Here of its zone, then type its name in Find A Place | It stands in both, as Your Place, and opens the same card |
| 138 | Keep a place, Change, Tell Me When I Am Near, close the globe, walk off 200 yards and back | Chat says once that it is near and how far; it does not repeat while you stand there |
| 139 | Take in a long list of places as text, then open Your Places | Zones with their numbers; a zone opens its own list; Take All Off takes them off, Undo brings them back |
| 140 | With a gamepad: open the card of a place, go right to Keep This Place, press it, take the first name | It is yours under the name it had; Your Places in Go To has it |
| 141 | Find A Place: type the name of a quest you have not taken | Its page opens beside its giver on the globe; a press on the quest it leads to opens that one's page, and back again |
| 141 | Quest log: the page of a quest that is part of a chain | Under the rewards, What It Leads To with the next quest's name |
| 142 | What Is Here of a zone: press the line of quests to pick up | The list opens, nearest first; a press goes to the giver; For Later says from which level or after which quest |
| 143 | Find A Place: type 'soon' | The list of the next two levels; one level later those are among the quests to pick up |
| 144 | Find A Place: type 'detour', or open a zone's quests and press Worth A Detour | A list of towns with how many quests, how much experience and how far; a press shows the town and its quests |
| 145 | Find A Place: type 'zones by quests' | The zones where you have done quests, with how many of how many; a press shows the zone and what is left |
| 146 | Find A Place: type 'class quests' | The quests of your class alone, those to have now first |
| 147 | Open the quests of The Barrens at level 15 to 20 | Those for Wailing Caverns stand under For A Group and not among the others |
| 148 | Open the page of a quest you do not have | What It Gives lists its rewards; one you can wear says its item level and yours; one you cannot is grey and says not for you |
| 149 | In a zone with several of your quests: open its quests, press In One Round | My Route has them, nearest first; one to pick up turns into your quest when you take it; Undo takes all of them out |
| 150 | Open Zones By Quests Done after some quests | A green tick by a zone done whole, no empty square anywhere |
| 151 | Fill your bags, or wear your armor down to a third, and open the globe with What Is Here | You Need stands over the list; a press shows the nearest merchant or repairer; after the visit it is gone |
| 152 | Open your class trainer's list once, gain a level or two, open the globe | You Need says 2 new things to learn with your nearest trainer; after you learned them it is gone |
| 153 | Die, and open the globe before and after you release | Before: how far the run back would be. After: Your Body first in the list with its distance, the gold ring at it, Around Your Body lists who is there |
| 154 | Press open ground with foes on it | The card ends with the graveyard and the time back |
| 154 | Find A Place: type 'graveyards' | All of your continent, nearest first |
| 155 | Find A Place: type 'who sells' | Food and water for your level, your class's reagents, each with the nearest seller |
| 156 | With worn armor and full bags somewhere between towns | A third line names the town that has both, when the nearest two are not in the same one |
| 157 | Find A Place: type 'rested' | Rested for so much of a level, as the game's own bar shows it, and the nearest inns |
| 158 | Press The Crossroads' or Ratchet's name | Friendly with Orgrimmar, or Neutral with Ratchet, as your reputation page has it |
| 159 | Open the globe in a town with mail waiting and half-full bags | Before You Leave Town lists them with the mailbox and the merchant; seen to, each line goes |
| 160 | With worn armor, open What Is Here in a zone with much in it | You Need, then In and the zone's name, then everything that was there before, by wheel or stick to the end |
| 161 | Open the card of a far town or one over the sea | Quickest: fly from ..., about so many minutes; The Way There lists walk, flight, ship, walk |
| 161 | Bind at an inn in a city, open the globe elsewhere | The hearthstone's mark stands at that inn |
| 162 | Type ratchet to thunder bluff in Find A Place | From Ratchet To Thunder Bluff is the first line, and opens its steps |
| 162 | On The Way There press Begin Somewhere Else with a gamepad | The box asks where the way begins; the named place becomes the start |
| 163 | Visit a flight master, close him, open The Way There for a place flown to from there | The price stands beside the time, and is the one he asks |
| 164 | Type flight points to find in Find A Place | Those you do not have, nearest first; none in a land far above you before the heading |
| 165 | Open the card of a place behind a zone far above your level | A red line: Through ..., its levels, and how many more |
| 166 | On The Way There press Add Its Steps To My Route, and go | Each stop is ticked off as you reach it, and the next one leads on |
| 167 | Take Me There to a far place, then walk with the globe open | ..., about so many min beside the yards, counting down |
| 168 | Take Me There, walk there with the globe open, or open it on arriving | You have arrived: the place's name. The map pin is removed. |
| 168 | Ctrl-click a pin on bare ground and walk to it | It stays |
| 169 | In a party spread over a zone or two, Group, Meet In The Middle | The first town is one all can reach soon; its card sends it to the group |
| 170 | Open cards of places near and far | Where a line says Quickest, its time is clearly shorter than on foot |
| 171 | During a holiday open What Is Here where you stand | Its name and how many days it goes on; pressed, its quests by distance |
| 172 | Today In The World, Coming Up | The same as the game's calendar shows for the next weeks |
| 173 | With a raid saved, Today In The World | It stands under Starts Over with the days left, as in the game's own list |
| 174 | While the fair is on, press Held in Mulgore, then The Way There | The steps to the camp; if it stands in the other one this month, tell me which month it was |
| 175 | Type world bosses in Find A Place | Azuregos, Lord Kazzak and the four dragons; one pressed is shown, and its page opens |
| 176 | Today In The World, last line | It is day, night falls in so long (known once a dawn and a dusk were seen) |
| 177 | Stay in a zone until rain begins and ends, then again in the next rain | Today In The World: Rain in ..., about so many min more |
| 178 | Play a little, then type yesterday in Find A Place | Your Last Days; a day pressed shows its zones and quests, and a dotted line where you walked |
| 179 | Type milestones in Find A Place | What was noted since this version, the last first; the oldest day is named at the end |
| 180 | Today In The World from top to bottom | Holidays, Coming Up, Starts Over, The Sky, World Bosses, each only where there is something |
| 182 | Zoom in to Elwynn Forest with mines shown | Jasperlode Mine and Fargodeep Mine are read beside their signs |
| 183 | Text Size at its largest, a zone with a neighbour to the north-west | Its arrow stands to the right of the scroll, readable |
| 184 | Open Settings and point at the bar at the right | It grows brighter and wider; a click under it goes a page on |
| 185 | A route to a quest with an area, zoomed to the zone | Its name and how far are read on plain ground |
| 186 | The globe with Boats, Zeppelins And Trams on | The courses are seen, and the land is seen first |
| 187 | Type snow in Find A Place | Dun Morogh, Winterspring and the Alterac Mountains, those near your level first |
| 188 | Today In The World | A sun or a moon before the day, a cloud before the weather, a clock before what starts over |
| 189 | Open What Is Here in a zone with many things | Each line's distance is joined to its name by a faint line |
| 190 | With What Is Here open, change Text Size from 100 to 150 | The list grows at once, nothing overlaps, and names on the map make way |
| 191 | Go To, All Pages | About twenty lists under five headings; each opens, and Back or Escape returns |
| 192 | Open the globe for the first time after the update | One line says Tools, What Is New; the page has up to seven lines, each opens what it names, and the line in Tools is gone afterwards |
| 193 | Go To, All Pages, any page, then Back (B or Circle, or Backspace) | All Pages again, with the page you came from lit; a second Back lets go of the list |
| 194 | With Read To Me on and a gamepad or keys, open a creature's page and step down | Its facts are spoken between the lines that can be pressed; stepping back up they are not said again |
| 195 | Type three letters in Find A Place right after logging in, and turn the globe | No stutter worth the name; the first search of a session may pause once for a moment while QuestieDB lays out its items |
| 196 | Open Who Sells It, What Grows Here and Your Trades soon after logging in | The page is there at once; for a moment it may say that it is being looked up |
| 197 | Type nonsense in Find A Place | Nothing by that name. |
| 198 | Stand at a dock until a ship leaves, and look at the board when the next one comes | The wait it told was right, within a few seconds. This was wrong in every version until now |
| 198 | With no professions, look at Quests To Pick Up | No quest for a trade you have not learned |
| 199 | In the small window, with Text Size at 150, look up a creature nearby | Its page on the left, its card beside it, neither over the other, and you can tell where on the map you are |
| 199 | Copper Vein, then Show Them All | The whole zone with its veins, not one spot |
| 199 | A hunter with arrows on them: open What Is Here | No line that says you have none. If it says so all the time, tell me: the game may keep them elsewhere than I think |
| 200 | Play an evening with it | Say what you did not use, what you looked for and did not find, and what was in the way: the next run begins with that |

# Globe (Thread) 1.18.0: what to look at in the game

Cycles 201 to 250 (`GLOBE-CYCLES-5.md`), built and checked outside the game and **not seen in it yet**.

For To Pick Up and Done it needs QuestieDB (it comes with Questie); without it those two tabs are not there.

## First: ten minutes, the things most likely to be wrong

If one of these fails, write it down and go on; the rest does not hang on it.

| Cycle | Do this | It should |
|---|---|---|
| 203 | In the window as it comes, open the quest log, press a quest, then < All Quests; then the same in full screen | One large page at a time in the window, two in full screen; no word over another, nothing cut |
| 249 | Press Your Days, then Quests, a quest, Write A Note, and write slowly | The box stays open while you write; Enter keeps the words in blue |
| 249 | Click lines, buttons and tabs in quick turn, and drag a scroll bar | Every click is taken, no tooltip flickers |
| 225 | Look at the portrait of a creature a quest asks for, and press it | The creature, with no crossed swords behind it; its page opens |
| 227 | Open a quest with rewards to choose from | What you wear there and what each sells for agree with the game's own tooltips |
| 247 | Press Abandon, then Escape | The quest is kept, the book stays open |
| 246 | With a gamepad: the upper right button three times, down the list, right along the page, the second button | A chapter each time; everything lit in turn; back a page, then shut; your character does nothing meanwhile |
| 243 | Press To Pick Up | The quests the givers near you really offer, none you have done |
| 238 | Play a while, then Your Days, Today | The way you went, on the right map; figures near to what you remember |
| 221 | Walk with a quest's page open | The distance counts down, and nothing stutters |

## All of it, by cycle

| Cycle | Do this | It should |
|---|---|---|
| 201 | Open the quest log, turn a few pages, shut it | It is as it was in 1.17.0: this cycle only made room for the next ones |
| 202 | Open the quest log in full screen and look along the edge of the leather, of the ribbon and of the buttons | No pink or purple line anywhere; the paper's torn corners show gold and leather |
| 203 | In the window as it comes, open the quest log, press a quest, then < All Quests | One large page each time, nothing cut; the leaf lifts as the quest opens and is laid down as you go back |
| 203 | The same by gamepad or keys: down a few quests, the first button, then Back twice | The list stays while you go through it; the button opens the page; Back goes to the list, then shuts the book |
| 203 | Drag the window larger with the book open, or go to full screen | It opens to two pages once each has room |
| 204 | Open quests with long names and with several things asked, with Text Size at 100, 150 and 200 | Every line stands by itself; some lines of the quest's words are always seen under the map |
| 205 | Look down your list in a small window, and with Text Size 150 | Every name whole; level and distance beside the first line of each |
| 206 | Look down both pages | The names, distances, bars and buttons end at the same line at the right; the scroll bar stands beside them in the margin, on the paper |
| 207 | Open the book, turn a few pages, shut it | The quest log's own sounds, and paper for each page, soft and once each |
| 208 | Fold a heading, open a quest further down, scroll its page, turn to another and back | The page is where you left it |
| 208 | /reload, open the book | The same quest lies open and the same headings are folded |
| 209 | Go down the list quest by quest and look at the book's outer edges | Thin edges of paper beside each page; they move from the right side to the left |
| 210 | Scroll the list slowly | Lines come and go whole at the top and the foot |
| 211 | Look under Ready To Hand In | One line under each quest: Hand in to, and a name; the ticked-off list of what it asked is gone, and back as you point at it |
| 212 | Click a heading, and again | The arrow turns from down to right and back; the number stays |
| 213 | Look at a dungeon or group quest in the list | (dungeon) or (group) beside its name; group of 3 where the game suggests how many |
| 214 | Open the book, shut it, take a quest and do part of another, open it | new beside the one, +3 or the like beside the other; shut and open again: both gone |
| 215 | Press By What To Do beside the title, three times | By Zone, By Level, and back; each time the headings change with it |
| 216 | Shift-click a quest | It goes into the game's quest tracker, and a thin stroke stands before its level; again, and it is out |
| 216 | Press Enter to write in chat, then Shift-click a quest | Its link is in your line of chat, and the tracker stays as it was |
| 217 | In a group with a quest in common, open the book | (with Anna) or (with 2 of your group) beside its name; on its page: Anna and Borim have it too |
| 218 | With 23 or more quests, open the book | Room for 2 more quests (or fewer) in red at the top of the list, with two names; a click opens the first |
| 219 | Right-click a quest, Link In Chat, with no line of chat open | A line of chat opens with the link in it |
| 219 | Right-click a quest, Abandon Quest | Its page opens with the question; nothing is abandoned until you say so there |
| 220 | A character with no quests: open the book | Your log is empty, and where to find quests; the right page is blank |
| 221 | Open a quest near you, and walk with the book open | The distance under the name counts down, and the arrow turns as you pass the place; north is up |
| 221 | Open a quest of the other continent | In Durotar, or the like, and no arrow |
| 222 | Open a quest that asks for two or three things, and point at each line | 1. and 2. before the lines and on the map; the ground of the one pointed at is darker, the others faint |
| 223 | Turn the wheel over the map of a quest | The place under the pointer stays where it is as the map comes nearer; the scale follows |
| 223 | Bring it nearer until you are out of the picture, and walk | A gold arrow at the edge points to where you are; back in the picture you are the blue arrow |
| 224 | On a quest's page press Hand in to ... | The globe turns to that person; Back To Its Page at the foot brings you back |
| 225 | On a quest that asks for several things press the arrows beside the portrait | The next creature, with its number; its name and level below |
| 225 | Press the portrait | The book shuts and the page of that creature opens; Back To Its Page at the foot brings you back |
| 225 | Open a quest that is ready | The portrait is of who takes it |
| 226 | Press the line of an item a quest asks for | The book shuts and the page of that item opens, with all who have it; Back To Its Page brings you back |
| 227 | Open a quest with rewards to choose from | Item level 18, yours 12, sells for ...; under one of them: sells best |
| 227 | Point at a reward | What you wear in its place is shown beside it |
| 228 | Read to the foot of a quest's page | Experience: 1,450, 10% of a level; Standing: Orgrimmar +100; ... |
| 229 | Read to the end of a quest that leads to others, and press Next: ... | Part 1 of 4; its page opens, in the book if it is yours, else over the globe with the way back at the foot |
| 230 | Open a quest with a long description | The first letter is large, its foot on the foot of the second line; no word is missing or there twice |
| 231 | Look at the foot of a page, alone and in a group | Two gold buttons, under them Add To My Route, Track, Abandon; Share between them in a group |
| 231 | By gamepad go right along them | Each is lit in turn, the words too |
| 232 | Press Abandon on a quest you have begun | What you have done of it is lost: ...; It can be taken again from ...; Keep It and Abandon It |
| 233 | Press Write A Note under what a quest asks, write two lines and press Enter | It stands there in blue; the lines under it make room as you write |
| 233 | Point at the quest in the list | Your note: ... |
| 233 | While you write press W, 1 or M | Letters, and nothing else happens |
| 234 | Press Next: ... at the end of a page where that quest is yours too, then Step Out | The first page again; once more, and the book shuts (or the list, where one page lies open) |
| 235 | Set Text Size to 200% and open a long quest | The title, what to do now, who takes it, and under it at least two or three lines of the words |
| 236 | Open the book and press Your Days at its head, then a day, then Quests | The list of days and the page of the one picked; your quests as you left them |
| 236 | Press Show On Globe on a day | The book shuts and the way you went that day lies on the globe; Back To Its Page opens the book there again |
| 237 | Play for a while, hand in a quest, then open Your Days and Today | The part of the day it is, where you were, what you reached, and the quest under it |
| 238 | Play for a while, open Your Days and Today | A map with the way you went in red, a flag where you are, and marks that say what they are when pointed at |
| 239 | Open Your Days and Today after a while of play | Time played, experience and money as figures under the map, near to what you remember; on a day before this version only the yards |
| 240 | Open Your Days, then Milestones, and press one | Signs, days and places; the globe at the place where it was |
| 241 | Press Write A Note on Today, write, press Enter | Your words in blue on the page, and under Today in the list; still there after a reload |
| 242 | Press Done at the head of the book, a zone, a quest, and a quest of its tale | Each on a page of its own; the words over it, Escape or B lead back one page at a time |
| 243 | Press To Pick Up at the head of the book, then a quest, then Add To My Route | Quests near you with who gives them; what one asks and gives; it is the last stop of My Route |
| 244 | Open Your Days, then Seven Days, on the second day you play this version | A column for each day you played, the longest the highest, and one map of both days |
| 245 | Turn through the four chapters with Text Size at 100% and at 200% | No words over each other, none cut off |
| 246 | With a gamepad open the quest log, press the upper right button three times, then go down the list, right along the page, and back with the second button | A chapter each time, the list and the page within reach, the book shut at the end |
| 247 | Press Abandon on a quest's page, then Escape | The quest is kept and the book stays open |
| 247 | In Your Days open a day, press a quest named there, then right-click one of its lines | Back on the day |
| 248 | In the Show menu choose Easy To Read with the quest log open, then put it back | The pages turn plain and light, and back to parchment |
| 249 | Open Your Days, then a quest, press Write A Note and write slowly | The writing stays open until you end it |
| 249 | In the window as it comes, by gamepad, press Abandon and go right | Keep It and Abandon It, one after the other |
| 249 | Drag the scroll bar of a long page | It follows, and the page with it |
| 249 | Open Today on the day you update | What you did before the update under Before That |
| 250 | Open the globe for the first time after the update, then Tools, What Is New | To Pick Up, Done and Your Days are in it, and each opens the book there |

# Globe (Thread) 1.18.1: what to look at in the game

Built and checked outside the game and **not seen in it yet**.

| Do this | It should |
|---|---|
| Point at quests in the quest log, one with a long name and one with a note among them; then the same with Text Size at 150 | Every word lies inside the tooltip, with the same room under the last line as over the first |
| Point at a quest's mark and a quest's area on the globe, near each edge of the screen | The whole tooltip is on the screen |
