# Globe (Thread): 25 cycles of improvement

Written 2026-12-25, at Globe 1.13.1. A queue to be worked through in one long run, set going by the goal at the end of this file. The status table is the run's memory: whoever picks it up reads that first and goes on from the first cycle not done.

## What it is for

The globe has grown fast: 70 settings, 50 tick boxes in the Show menu, 31 key bindings, about 20 kinds of mark. Nearly all of it works, and little of it has been looked at as a whole by someone who only wants to know where to go. So this run adds little. It makes what is there **easier to see, easier to find and quicker to use**, and redesigns a part where polishing it would not be enough.

A player opens the globe with a question. These ten are the measure, and each cycle should make at least one of them quicker or clearer to answer:

1. Where am I?
2. Where do I go next?
3. What is in this zone for me?
4. Which zone suits my level?
5. Where is Booty Bay, or the nearest innkeeper or trainer?
6. How do I get there, and how long does it take?
7. Which of my quests are done, near, or worth doing together?
8. Where is my group?
9. What have I not discovered yet?
10. How do I turn this thing off, or get back to the game's map?

## Before cycle 1: be able to see it

Two pieces of groundwork, done once and logged as cycle 0.

- **A picture of the window from outside the game.** `tools/globe_shot.py`: runs the addon on the stand-in (`lua_globe.py`, `wowstub.lua`), works out where every frame, picture and word lies, and draws it with Pillow, reading the addon's own BLPs with `blp.read_blp`. The stand-in does not keep anchors and sizes today, so that comes first. Shots: the whole globe in full screen (1920 x 1080), the same by night, a window of 840 x 664, a zone filling the picture, a zone with a full quest log, the quest book open, the Show menu's list. What it cannot draw is drawn as a labelled box: the game's own pictures, fonts and menus. It judges **layout, crowding, contrast and size**, not the last word on looks. `globe_table.py` already draws the table this way (`tools/world/look_table.png`, `look_window.png`): start from it. If the whole window proves too much, a sketch of boxes in their true places is enough; write down what it leaves out.
- **The ten questions, scored.** For each: clicks or keys needed from the globe shut, what has to be known beforehand, what is in the way. Kept in the table below, and scored again at every fifth cycle.

## One cycle

1. **Look.** Read the code the cycle touches and what the blueprints decided about it. Look at the shots. Say in one sentence what a player finds hard today, with the evidence (a shot, a count, a line of code).
2. **Choose.** Think of at least two ways, one of them a redesign. Take the one that serves the player best, not the one that is least work. If what you find is not a real problem, say so and take the next most useful thing in the cycle's area instead.
3. **Build it whole.** Mouse, keys and gamepad; window and full screen; parchment and minimap pictures; Reduce Motion; with and without Routes, Tracker and QuestieDB.
4. **Check.** Add or extend a step in `tools/lua_globe.py` that would fail without the change. Then, side by side: `python lua_globe.py` (about a minute), `python luacheck.py ../addons/PatchwerkForever_Thread_Globe`, and `python lua_patchwerk.py`, `lua_shell.py` or `lua_tracker.py` when the base or another tool is touched.
5. **Look again**, at the same shots. If it is not clearly better, change it or take it back out. An undone cycle is logged as such and its number is used for something else.
6. **Write it down**, in the same commit: a line for players in the changelog's entry for this run, the README where it no longer tells the truth, the choices taken and why in `GLOBE-BLUEPRINT.md`, what to look at in the game in `GLOBE-TEST.md`, and the status table here.
7. **Commit and push** to the working branch: one commit a cycle, `Globe cycle N: what the player gets`.
8. **Report** in chat: `Cycle N/25 done`, what changed for the player, the checks' last lines, the commit; and for a visual cycle the before and after.

**Every fifth cycle** also: score the ten questions again, read the last five changes together as one player would meet them, run `/simplify` over them, and reorder or replace what is left in the queue if something more useful has turned up. Say what was swapped and why. The number stays 25.

## The rules

- **Less, not more.** A cycle may add a setting only by taking one away or folding two together. No new button without asking which could go.
- **What a player has set stays set.** Defaults may change for a new player; a saved choice, view, panel place or key binding is carried over. A renamed setting keeps its key.
- **Nothing unseen is called working.** Passing the checks says the code runs. What needs the game goes in `GLOBE-TEST.md` as a thing to look at, and the words used are "built, not yet seen in the game".
- **The game's limits.** Nothing protected touched in a fight; values from the game through `issecretvalue` where they may be secret; no frame made anew at each drawing; nothing that acts for the player. An API not already used here is looked up in the game's interface source first (the `forever` branch), and has a fallback.
- **Speed.** Turning the globe draws no more pieces than before the cycle. Nothing new runs while the globe is shut.
- **Pictures.** No picture of the game's goes in the addon. New art comes from the tools or from paintings already in `art/`; one that has to be painted is written up in `art/PROMPTS-OUTSTANDING.md` with a stand-in used meanwhile, and the cycle goes on. The tools write a few pictures a little differently on another machine: commit only the ones you meant to change. The addon is 15.7 MB zipped: at most 1 MB more over the whole run.
- **Words.** Plain, standard English in the game, Title Case and American spelling for labels; no jargon of ours that a player has to learn.
- **One version.** The whole run is Globe 1.14.0: the TOC and one changelog entry, begun in cycle 1 and added to. Other addons are changed only where the globe needs it, with a version of their own.
- **Not without the user:** a pull request, a merge, a release tag (pushing one uploads to CurseForge), an upload, taking out a feature players use.
- **Do not stop to ask** about taste. Decide, write it under "Choices taken" with the other way named, and go on; the user reads the list at the end and turns back what they do not like. That is why each cycle is a commit of its own.

## The queue

What is known already is given as a start, not as the answer. P numbers are from "Polish after 1.10.0" in `GLOBE-TABLE-BLUEPRINT.md`.

### A. Seeing: the globe reads at a glance

| # | Cycle | Why, and where to start |
|---|---|---|
| 1 | **The globe is the hero** | Zoomed right out in full screen, the ball is about an eighth of the screen; bright gold, purple cloth and four busy scenes take the rest, and the eye goes there. Rebalance size, brightness and color so the world is seen first (P8, P15, and the paint spots of P4) |
| 2 | **You, and what is next** | About 20 kinds of mark compete. Set a clear order: you, your next stop, your selected quest, then the rest, by size, color and backing, at each of the three zooms (`Marks.lua`) |
| 3 | **Marks that lie on each other** | Stops 20 and 19 side by side read as "2019", and a mark that is crowded out is gone without a word. Fan them out, or stack them with a count that opens when pointed at |
| 4 | **Names** | Names against marks, outlines and each other: which show at each zoom, how large, where they move to when in the way |
| 5 | **Words on panels** | Small titles in the map's lettering are hard to read (P5), grey on stone is faint (P7), Text Size does not reach the quest log (P10). One set of sizes and colors for every panel |

### B. The first minute: anyone can use it

| # | Cycle | Why, and where to start |
|---|---|---|
| 6 | **The first opening** | Nothing tells a new player what the globe can do. A short welcome on the globe itself, shown once: turn, zoom, click a zone, step out, the map key. Never in the way, and there to call up again |
| 7 | **The buttons** | Go To, Route, Show, Quest Log, World Map, Full Screen, Tools and Where I Am lie in three corners in the order they were built. Order them by use, group what belongs together, and settle which the scenes on the board repeat |
| 8 | **The Show menu** | 50 tick boxes in two long lists. Redesign it: a few looks for a purpose (questing, exploring, traveling, a clean map) that a click sets, with the single boxes in short groups under them |
| 9 | **The options page** | 70 settings on one page. Everyday ones first, the rest folded, those for testing out of the way, names that say what they do (P19). Fold together any two that nobody would set apart |
| 10 | **Pointing at things** | One shape for every tooltip: what it is, what it means for you, what a click does. The same for keys and gamepad at the middle cross |

### C. Getting somewhere

| # | Cycle | Why, and where to start |
|---|---|---|
| 11 | **Find anything** | Find A Place knows zones, places and flight points by exact letters. Add your quests, dungeons, and services (innkeeper, trainer, repair) where the base's QuestieDB can say; forgive a slip in spelling; offer the last ones found before anything is typed (`Find.lua`) |
| 12 | **Go To** | Menus inside menus to reach a zone. Put first what is wanted most: your place, your next stop, last places, saved views; then the list |
| 13 | **From looking to going** | One small card for any place, mark or pin: how far, how long on foot and by flight, and Route Here, Pin, Share. Today these are spread over clicks with Ctrl, Shift and Alt that nobody is told of |
| 14 | **What is here** | A zone's levels, quests left, undiscovered parts, flight points, dungeons and people are in the cartouche, tooltips, the wash and a separate window. Bring them together in one readable place |
| 15 | **Where next for my level** | The level wash and the quest lights both half answer it. Make it one clear answer: the zones that suit you, ranked, with why, a click away |

### D. Quests, travel, company

| # | Cycle | Why, and where to start |
|---|---|---|
| 16 | **The quest book, reading** | Twenty quests in one list. Ready to hand in, near you, and tracked ones easy to pick out; a filter or an order that is remembered; the page's most important line first (`QuestLog.lua`) |
| 17 | **Quest areas with a full log** | Up to 60 blue areas on a zone become one blue blur. Tell quests apart, quiet the ones not selected, and say what lies where they overlap (`QuestAreas.lua`) |
| 18 | **Between book and globe** | Show On Globe closes the book, and nothing on the globe leads back to the page you came from. Make it one step each way, with the view and the page kept |
| 19 | **Travel** | Flights, boats, ships, hearthstone and the dock board are each their own thing. Read as one way to get about: which ones you can use now, what leads where, what is not yet yours |
| 20 | **With your group** | Where they are, pings, shared views and shared routes: findable without knowing Alt-click, and a member off the edge of the picture pointed to |

### E. Feel, reach and finish

| # | Cycle | Why, and where to start |
|---|---|---|
| 21 | **The board tells you something** | The first of the tell-tales (T6): the pictures are painted already (hearthstone, storm glass, hourglass). Only those that answer a question at a glance: hearthstone ready, quests to hand in |
| 22 | **Motion** | Every glide, fade and page turn: same easing, never making the player wait, any input cuts it short. Reduce Motion gone through once from end to end |
| 23 | **Every size of window** | The smallest window, 4:3, ultrawide, large and small interface scale, Text Size at 160%: nothing cut off, nothing over something else (P2, P9's full screen case) |
| 24 | **Everyone's hands and eyes** | All ten questions answered by keys alone and by gamepad alone; then every use of color in marks, quests and lights, not the level wash only, told apart without red and green |
| 25 | **Finish** | What a drawing costs against the start of the run; settings, code and pictures nothing uses any more taken out; README and changelog read as a player; `GLOBE-TEST.md` put in the order to test in; the ten questions, first score against last |

**In reserve**, to swap in: the ink on new marks (P16, a shadow under a thing pointed at), the ledger as a goal to finish, a dungeon's map named room by room, the listing's screenshots (P20, needs the user).

## Status

| Cycle | State | What the player got | Commit |
|---|---|---|---|
| 0 | done | Groundwork: `tools/globe_shot.py` draws the window outside the game (seven shots); the ten questions scored | `bba8f67` |
| 1 | done | The globe is the picture: the ball is 735 points of the screen's 1,080 across, against 565; the first opening faces you; cloth and board stand back | `5c8f6ff` |
| 2 | done | You and your next stop stand out: a white arrow on a blue glow, one gold ring with the name and how far, and a pointer at the edge when it is out of view | `080bdfe` |
| 3 | done | A mark that lies under another is counted on it (+2); pointed at, the stack opens round it and each can be read and clicked; nothing hides under your arrow | `1fa369c` |
| 4 | done | Names lie where there is room: a zone's name moves off the marks, a continent's slides north or south, no two names cross; zone names a little larger | `f15c2cb` |
| 5 | done | Every panel's words in one readable set of sizes and colors; Text Size reaches the quest log, the level key, the search list and the coordinates; numbers on marks are dark ink on pale | `8114594` |
| 6 | done | A new player is told the five things that work the globe, each ticked as it is done, by mouse, keys or gamepad; then the offer to open it with the map key. Shown once, and again under Tools | `ab02a53` |
| 7 | done | The buttons are in three groups by purpose, in one row where there is room; each says what it does and which key does the same | `a2e468b` |
| 8 | done | Show sets a whole look with one click: Questing, Exploring, Traveling or Clean Map; your own choice is kept and one click away; every box is in a short group | `1d5a818` |
| 9 | done | The options are on four pages, with twelve everyday ones first; one name for a thing everywhere; four settings fewer, and what was set before is kept | `daa92e1` |
| 10 | done | Everything pointed at says the same things in the same order: its name, what it is, what to know, how far it is, and what a click (or your own key, or button) does | `0a9225c` |
| 11 | done | Find A Place finds your quests, dungeons, and with QuestieDB the nearest innkeeper, trainer, repairs or any trade; forgives a slip in spelling; and offers what you found last before you type | `6c9bd5b` |
| 12 | done | Go To begins with your next stop, your inn, the last five places and your saved views by name; every zone has its levels beside it, your continent first | `a10b138` |
| 13 | done | A click on a place opens its card: what it is, how far, how long on foot, riding and by flight, with Take Me There, Add To Route and Share | `bbe284a` |
| 14 | done | A click on a zone's scroll opens What Is Here: levels, quests to hand in, to do and to pick up, flight points, dungeons, what is not discovered, and friends, each line a click away | `a2c43e6` |
| 15 | done | Zoomed out, the same list ranks the zones for your level, the best first, with their levels and the quests waiting there; a click goes there, and Go To has them too | `376590d` |
| 16 | done | The quest book lists what to hand in, then what is near you, then what is further away, the nearest first with how far; the page begins with what to do now, and names the quests worth doing with it | `80698b1` |
| 17 | done | Your selected quest's areas are gold, the others a thin line with the quest's number, so a full log covers no land; where several lie over each other all are named, and a click asks which | `7ff9905` |
| 18 | done | From a quest's page to the globe and back in one step each way: Show On Globe fits all of the quest's areas in the picture, and Back To Its Page, a right-click or Step Out returns to the page and the view you left | `911e034` |
| 19 | done | Ways From Here: one list of every way to travel from where you stand: your hearthstone and when it is ready, where the nearest flight point flies and how long that takes, the ships and where they go, and the flight points still to find | `fb866d5` |
| 20 | done | A Group button while you are in one: who is where and how far, pinging a place without knowing Alt-click, sharing your route or view; and an arrow at the edge toward each of your party, and any ping, out of the picture. With the review of cycles 16 to 20 | `e0f5594` |
| 21 | done | As the globe opens, the board says two things without being asked: a sealed letter for each quest ready to hand in, and the hearthstone, lit when it is ready, dull with its minutes when it is not | `47f4bec` |
| 22 | done | The globe keeps up with you: a short hop takes a third of a second instead of over a second, pressing on goes on without a stop, the quest book opens a third faster and at once if touched; and with Reduce Motion nothing turns or slides any more | `096f9c4` |
| 23 | done | The globe fits the window you give it: from the smallest to an ultrawide screen, at any Text Size, no button, scroll, scale, name or panel lies on another, and the buttons' words grow with Text Size too | `07bdc1b` |
| 24 | done | Everything on the globe can be done with a gamepad or keys alone: the D-pad (or one key) opens a list of it all, stepped through line by line; and what was told by red and green only is told by shape, or by the colors for color blindness | `26bc735` |
| 25 | done | Lighter and tidied: the globe draws again only when something changed, also with Reduce Motion and in flight; the nearest innkeeper is always the nearest; changelog and README read from the player's side, and the test list begins with the ten minutes that matter most | (cycle 25) |

(One row a cycle as each is done: done, swapped for something else, or taken back out.)

## The ten questions, scored

Scored from the globe shut, on a character standing at the Crossroads with twelve quests, by the code and the shots. A number is clicks or keys; 0 is best.

| Question | Start | After 5 | After 10 | After 15 | After 20 | After 25 |
|---|---|---|---|---|---|---|
| 1. Where am I? | 1, and the globe opens on the open sea with you at its very edge | 1: the globe faces you, a white arrow on a blue glow; one step more to zoom in | as before; `Where I Am` is the first button | as before | as before | 0: it opens facing you with your arrow in view; from anywhere else 1, the first button, the key or the D-pad's list; there in a fraction of a second |
| 2. Where do I go next? | 1, then pointing at marks: a line leads off with no word of where to or how far | 1: a gold ring with the stop's name and how far; a pointer at the edge when it is out of view | as before; every tooltip says how far | as before; first in Go To as well | as before; the quest's page and the globe are one step apart, both ways | 0: the gold ring with its name and how far, or the pointer at the edge |
| 3. What is in this zone for me? | 1, then pointing at a dozen numbers one by one; no sum of it anywhere | 1, then the numbers one by one: legible now, and none lost under another; still no sum of it | as before: each mark says what it is, still no sum of it | 2, then 1: a click on the zone's scroll lists it, and the list stays open | 1, the list stays open; your quests' areas are told apart by number, yours in gold | 1 (the scroll), and 0 while the list is left open; by gamepad 2 |
| 4. Which zone suits my level? | 2, at the 30th of 31 boxes in Show; then comparing colors by eye | as before | 2: Show, The Map, Level Colors; comparing by eye still | 2, then 1: the same list zoomed out, ranked, with the levels and quests; Go To has it too | as before | 1 zoomed out (the same list, ranked); Go To has it; the colors can be told apart without red and green |
| 5. Where is a place? | 2 and typing its exact letters; an innkeeper or a trainer cannot be found at all | as before; names on the map no longer hidden by marks | as before (cycle 11 is next) | 2 and a few letters, a slip forgiven; innkeepers, trainers, dungeons and quests as well (services need QuestieDB) | as before | 2 and a few letters; the nearest innkeeper, repairs and trainer without a letter, by gamepad too |
| 6. How do I get there, how long? | Ctrl-click (not said on screen), then the Route menu; the time only in a straight line, by Alt-drag | the next stop's distance is on the globe; the rest as before | Ctrl-click, now said in each tooltip; the time still by Alt-drag | a click on the place: how far, on foot, riding and by flight, and Take Me There | a click on the place, as before; Go To, Ways From Here lists every way there is: flights with times, ships, the hearthstone | 1 on the place: how far, how long, and Take Me There; Ways From Here for every way there is |
| 7. Which quests are done, near, together? | 1; the log's order is the game's; near and together not said | 1: quests to hand in are not hidden by others; near and together not said | as before | 2: the list says which are ready to hand in; near and together is cycle 16 | 1: the book opens with what is ready to hand in, then what is near; each page names your other quests close by | 0 for how many are done and where (the letters on the board); 1 for the book, the ready ones first, then the nearest, each page naming its neighbors |
| 8. Where is my group? | 1; one off the picture's edge cannot be told from one who is not there | as before, except that one standing with you is no longer under your arrow | as before | as before; What Is Here names friends in a zone | 1: a pointer at the edge to each of your party out of view, with how far; the Group button lists all, a click goes there | 0 in a party (a pointer to each); 1 for the list |
| 9. What have I not discovered? | 1, zoomed in to a zone, then counting question marks | as before | 2: Show, Exploring puts the fog and question marks up alone | 2: What Is Here counts it for the zone, a click marks it on the map | as before, and the flight points still to find in Ways From Here | as before: 1 in a zone (What Is Here), 2 for the whole globe (Show, Exploring) |
| 10. Turn it off, or back to the game's map | 1 for the map; 1 and a search among 50 boxes for the rest | as before | 1 for the map; 2 for a clean look (Show, Clean Map), and a short group for the rest | as before | as before | 1 for the map; 2 for a clean look; the options' first page has the twelve that matter |

### Reviews

- **After 5.** Seeing is much better, and the four questions that need more than seeing (4, 5, 9, 10) have not moved: they are what cycles 6 to 15 are for. The order is kept, with one change inside it: cycle 14 (what is here) also takes what is not discovered yet (question 9), which no cycle had by name.
- **After 10.** Question 10 is settled and 9 is a click nearer; 1 and 2 were settled by seeing. What is left is getting somewhere (5, 6) and knowing what to do (3, 4, 7), so the order is kept and nothing is swapped. The four readers of cycles 6 to 10 found the same few things: the Show menu's groups are now made from the options' own list, tooltips ask one helper for the mouse and one for the cross, the welcome no longer has every mark listed each frame, and Exploring, Traveling and Clean Map now put the quest lights out too, as they say they do. Left as they are: the two folded settings read through `ns.Get` (they keep what a player had), the board's own words for what the buttons also do, and the welcome telling a turn from the picture having moved.
- **After 15.** The four questions that had not moved by cycle 5 (4, 5, 6 and 9) have moved, and 3 has its sum at last. Left are 7 (cycle 16) and 8 (cycle 20), so the order is kept and nothing is swapped. The four readers of cycles 11 to 15 agreed on most: your quests with their places, the flight points, a zone as a place to go to, a zone's own map, its levels in words and the dark stone panel are each made in one place now, where two to five files made their own. An open card or list no longer works everything out again each second or two, the search by services and with a slip in it does far less at each letter, and the globe going anywhere puts a card away. No panel is in a photo any more. Left as they are: the short list of each side's own zones (Routes has one like it, but the globe must do without Routes), the older copies of the flight point walk in `Travel.lua` and `Sky.lua`, and `ns.CardMark` named in `Marks.lua` (a mark's card has to come before a quest's area under it).
- **After 20.** All ten questions have moved since the start; 8, the last that had not, is now one look. What is left is not a question but how well it is done: the board, motion, every size of window, and hands and eyes (21 to 25). Two things found on the way go to cycle 24: the lines of What Is Here and Ways From Here, and the quest book's order, cannot be reached by keys or a gamepad yet. Nothing is swapped. The four readers of cycles 16 to 20 found faults as well as duplicates, all put right: Step Out by a right-click and by its key now go back over the same things in the same order; Ping A Place takes the next click also where a mark lies; the pointers at the edge are laid in one go, the next stop first, then a ping, then your party, and the names keep off all of them; a click on the zone's scroll with Ways From Here open shows What Is Here instead of closing the panel; the button to a quest's page comes however the quest was chosen. The crossings of your side, your group, a button's width, colored words and when the hearthstone is ready are each worked out in one place. Left as they are: the quest book's own walk of the log (it needs quests with no place too), and a button's `Shown` of its own in the bar (one button needs it).

- **After 25.** Every question is answered in fewer steps than at the start, or in the same number with a better answer, and each by keys and by gamepad too; first and last scores are side by side above. All of them were scored on the offline pictures: whether the globe is as quick to read in the game is for `GLOBE-TEST.md`. A drawing costs what it did at the start of the run: at the same zoom the same pieces, and no more time; the whole globe is drawn in 577 pieces against 432 because the ball is that much larger (6.0 ms against 5.5 at night, outside the game). The addon is 0.05 MB larger, zipped. The four readers of cycles 21 to 25 found work done for nothing, now left out: with Reduce Motion the globe was drawn again each frame while it only came up from faint, and all through a flight; the buttons, the scale and the open list were laid out anew when nothing about them had changed. They found one fault: the nearest innkeeper, asked for while the list of who offers what was still being read, could be a far one for the rest of the session. What is stepped to in a list, the open quest log's scrolling and the room between marks are each kept in one place now. Four functions, one state and two exports nothing used are gone. Left as they are, for another run: one `step` hook for whatever is open (now `GlobeKey` and `GlobePad` ask the list and the book by name, in an order that is meant), the look's fade as a thing of its own, and the globe's speed measured once for every kind of motion; each touches the oldest code there is, for no change a player sees.

## Choices taken

(Cycle, the choice, the other way, why. For the user to go through.)

- **1.** The ring is redrawn finer rather than made plain or left out; the other way was to keep it as painted and only darken it, which leaves the ball an eighth of the screen.
- **1.** The board and the cloth are darker by day (0.80 and 0.60 of their light). To have them as painted, set `DAY` in `Things.lua` and `QUIET` in `Table.lua` to 1.
- **1.** The globe opens facing you once a session, not every time: turning it back at each opening would lose what you were looking at.
- **2.** Your arrow is our own picture, white on blue; the other way was to keep the game's gold arrow and only enlarge it, but most marks are gold.
- **2.** Other quests' numbers are plain parchment instead of gold, so that gold means one thing.
- **3.** A stack opens on pointing, not on a click: a click still does what the top mark does. The other way, a click that opens the stack, takes a step more for every mark that has something under it.
- **4.** Names move; marks do not. The other way, a name kept at its place with a plate behind it (the Name Backing setting), hides the mark or the map under it.
- **5.** Panel titles are in the game's font, not the map's lettering. The other way was to keep the lettering two points larger; at 16 the N still reads as another letter.
- **6.** The welcome is five things to do, not pages to read; the other way, a tour of pages with Next, is clicked away unread.
- **6.** Players who had the globe before see the welcome once too: nothing kept tells for certain who has used it, and one click closes it.
- **7.** All eight buttons stay beside the scenes that repeat them. The other way was to hide them while the scenes are there: then every button moves or vanishes as you zoom.
- **8.** The looks set the ordinary settings. The other way, a look as a layer over the settings, would leave boxes that say one thing while the globe shows another.
- **8.** After a look, a box changed by hand is the new My Own Choice once another look is tried; the one before that is not kept.
- **9.** City Maps and Dungeon And Building Maps stay two settings; folding them would take a choice from who wants only one.
- **9.** P19 is settled: Gold Buttons, and Board And Scenes. The other way was to keep the old names for those who know them.
- **10.** How far a thing is stands in every tooltip, also where it may not matter; the other way, only for places you can route to, leaves you guessing why it is missing.
- **11.** The search is one box for everything, not a menu of services; the other way, Nearest Innkeeper and the like as entries in Go To, is five more entries for what the box lists before a letter is typed.
- **12.** Go To is still a menu, with the best first. The other way was one panel with the search box in it for both: a menu can be used with a gamepad, a box to type in cannot.
- **13.** The card opens on a plain click where a click did nothing before. The other way, a menu on right-click, would take the place of stepping back out.
- **13.** A click on the map pin opens its card instead of tracking it at once: one click more, for buttons that say what they do.
- **14.** The list opens from the zone's scroll, not by itself: opened for everyone it would cover a corner of each zone. Once opened it stays, for whoever wants it always.
- **15.** One list with two faces (what is here, where next) by how far you are zoomed in. The other way, a second panel, is one more thing to open and to find room for.
- **15.** The ranking is ours: levels first, then quests, then your own continent. The weights are together in `ns.ZonesForMe` (Here.lua).
- **16.** The book comes sorted by what to do, not as the game has it. The other way, the game's order first and this one a click away, hides the better answer from who never finds the click.
- **16.** Quests are sorted and none is hidden. The other way, a filter (only near, only tracked), is one more thing to remember you have on.
- **17.** Quests are told apart by number, not by color. The other way, a color for each, runs out after five or six, and leaves out who cannot tell them apart.
- **17.** The quiet areas have no shade at all. The other way, a very faint one, still adds up to a blur where six lie over each other.
- **18.** A button with the quest's name, and Step Out as well. The other way, the book kept open beside the globe as a narrow strip, leaves neither enough room at 1080p.
- **18.** Clicking a quest's mark still starts the route; the page is one more click. Opening the book at once would cover the route just drawn.
- **19.** One list in the panel that is there already. The other way, a travel view of the whole globe with everything else off, hides your quests just when you choose how to get to them (Show > Traveling does that already).
- **19.** Six flights, the quickest first, and a line for the rest: a level 60 has some thirty.
- **20.** A raid has the list but no arrows: up to 39 of them would ring the picture.
- **20.** The Group button is there only while you are in a group. The other way, a button that is always there and greyed out when alone, takes room for nothing.
- **20.** A right-click with a place's card open closes the card alone, as the Step Out key did already. Before, it closed the card and stepped out at once.
- **21.** The board tells two things only. The storm glass (the weather is on the screen behind) and the hourglass (nothing to count) answer no question, so they stay unpainted on the board.
- **21.** Each has its words under it. The other way, a picture alone as in the first plan, was prettier and said less: a dull stone does not say how long.
- **22.** With Reduce Motion the globe jumps and fades up. The other way, the short slide it had (0.35 s for half the world), was the fastest thing on the screen and just what such a player wants to be spared.
- **22.** The longest glide stays 1.1 seconds, as the pulling back needs it to be followed by eye. Only short ways are quicker.
- **23.** In the smallest window the scroll is not drawn at all. The other way, a scroll shrunk to fit, would have had words too small to read.
- **23.** The words on a button grow to 130% at most, however large Text Size is: larger ones would need higher buttons, and a higher row takes that from the map in every window.
- **24.** Menus become a list in the globe's own panel, for a gamepad and for the one key. The other way, a pointer moved by the stick over the game's menus, would have been less work, but the game lets no addon move the pointer, and small lines are hard to hit with a stick.
- **24.** The D-pad is the globe's while it is open (it was passed on to what it is bound to, often the action bar). The other way, a shoulder button held with it, would have had to be told to everyone.
- **24.** With keys, Go To, Show and Tools by their own bindings still open the game's menus: who uses the keyboard mostly has a mouse too. The Globe's Menu is the way without one.
- **25.** With Reduce Motion a flight is drawn five times a second. The other way, sixty as before, shows a globe that turns by less than a point each time, for the whole flight.

## The goal

Set with `/goal`, in a session on this repository with permissions on auto. It is under the 4,000 characters a goal may have; what checks it reads only the chat, which is why each cycle reports there.

```text
/goal Make Globe (Thread) in this repository better for the player who uses it, through 25 finished cycles of improvement: visual, usability, and redesign where polish is not enough.

GLOBE-CYCLES.md holds the queue, the steps of a cycle, the rules and the status table. Read it first, and again after any loss of context; go on from the first cycle not done. Do cycle 0 (the offline pictures of the window, the ten questions scored) before cycle 1. Work only on the Globe unless it needs a change elsewhere.

For each cycle:
- Start from what a player finds hard, with evidence. Weigh at least two ways, one a redesign, and build the one that serves the player best. If the queue's idea turns out weak, swap it for something more useful in the same area and say so.
- Build it whole: mouse, keys and gamepad, window and full screen, Reduce Motion, with and without the optional addons.
- Add a check to tools/lua_globe.py that fails without the change. Run lua_globe.py and luacheck.py; both must pass.
- Compare before and after pictures. If it is not clearly better, change it or take it back out.
- Update the changelog, README, blueprint, GLOBE-TEST.md and the status table in the same commit. One commit a cycle, pushed to the working branch.
- Report in chat: "Cycle N/25 done", what the player gets, the last lines of both checks, the commit hash.
Every fifth cycle, also score the ten questions again and reorder what is left.

Constraints: no net new settings; players' saved choices kept; nothing protected touched in a fight; turning the globe draws no more pieces than before; no pull request, merge, tag or upload; nothing called working in the game that was only checked offline. Decide matters of taste yourself and log them under "Choices taken" rather than stopping to ask.

The goal is met when the chat shows all of this:
1. A "Cycle N/25 done" report for every N from 1 to 25, each with passing checks and its own commit hash.
2. The status table printed from GLOBE-CYCLES.md with 25 rows filled in.
3. A last run, after cycle 25, of lua_globe.py ending "all passed" and luacheck.py with 0 syntax errors.
4. git status clean and the branch level with its remote.
5. The ten questions, first score against last, and a summary of what to test in the game first.

A cycle that only edits documents, or repeats an earlier one, does not count. Or stop after 80 turns, or when three cycles running are blocked by the same thing, and say what is done and what is not.
```
