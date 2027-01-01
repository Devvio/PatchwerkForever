# Globe (Thread): cycles 26 to 50, everyone's hands and eyes

Written 2026-12-25, at Globe 1.14.0, for the second run of 25. What the player asked for: **user experience, readability, accessibility and ease of use, from a controller and from keyboard and mouse.** The first run, its rules and its ten questions are in `GLOBE-CYCLES.md`; the steps of a cycle and the rules there hold here too, with the changes under "The rules". The status table is the run's memory: go on from the first cycle not done.

## What is hard today

Found in the code and the pictures of 1.14.0 before anything was planned.

1. **Keys do nothing until you bind them.** All 32 actions are listed under Key Bindings and none has a key. Whoever opens the globe with a keyboard and no patience has a mouse map.
2. **Nothing says what a button does now.** The gamepad has four buttons, a D-pad, two triggers and two sticks, and each does something else on the globe, in a list, on a card and in the quest log. It is told in the first welcome and in the README.
3. **Holding does not repeat.** A list of 28 zones is 28 presses of the D-pad.
4. **The cross in the middle is faint, thin, and has to be put on a mark by hand** to within 14 points. Next Mark goes on only; there is no way back, and none to "that one over there".
5. **A card's buttons cannot be stepped to.** By gamepad they are four presses away, in the globe's menu.
6. **Find A Place cannot be used without a keyboard.**
7. **Zooming needs a wheel, stepping out a right button, turning a drag held down.** One button and a pointer cannot work it.
8. **Escape closes the whole globe**, also when only a card, a list or the quest log was to be closed.
9. **What the globe answers goes to the chat window**, 25 messages of it, and the globe in full screen lies over the chat.
10. **Nothing can be undone**: a map pin replaced, a look chosen, a stop removed.
11. **Reading aids are spread over eleven settings on three pages**, and who needs them most has to read small words to find them.
12. **Tooltips are not in reach of Text Size**, and lie over what they are about.
13. **In a list, headings look like lines**: the same size and place, a little yellower.
14. **How hard a quest is, is told by the color of its number alone.** Finished objectives are grey on yellow paper. Distances have no direction.
15. **Nothing can be heard.** The game can read text aloud; the globe never asks it to.
16. **The options are the game's own page**, which a gamepad works badly, and which hides what is being changed.

## The measure

The ten questions of `GLOBE-CYCLES.md`, each answered in three ways, by one who has set nothing up: a gamepad alone; a keyboard alone; one mouse button and no wheel. A number is presses, from the globe open.

| Question | Gamepad, 1.14.0 | Keyboard, 1.14.0 | One button, 1.14.0 | Gamepad, 1.15.0 | Keyboard, 1.15.0 | One button, 1.15.0 |
|---|---|---|---|---|---|---|
| 1. Where am I? | 0 | 0 | 0 (it opens facing you) | 0 | 0 | 0 |
| 2. Where do I go next? | 0 | 0 | 0 | 0 | 0 | 0 |
| 3. What is in this zone for me? | 2 with the globe on the zone, and reading from the third press | not possible | 1 | 1; from the whole globe 2 | 1; from the whole globe 2 | 1 |
| 4. Which zone suits my level? | 3 | not possible | 3: the way out needs the right button or a wheel, unless it opens zoomed out | 1 from the whole globe, else 2 | 1 from the whole globe, else 2 | 2 from anywhere (Go To) |
| 5. Where is a place? | 4 and up to 27 down a list; by name not possible | only by typing after a click | 2 and typing | 3 or 4, and then letters, of which only those that lead somewhere can be pressed | 1 and typing | 2 and typing; 1 more for letters to click |
| 6. How do I get there, how long? | 3 on a mark that the cross is on already | not possible | 1; in a zone that does not fill the picture 2 | 2 for a mark beside you, 3 in a crowd | 2 for a mark beside you, 3 in a crowd | 1; in a zone that does not fill the picture 2 |
| 7. Which quests are done, near, together? | 7 | not possible | 1 | 1 | 1 | 1 |
| 8. Where is my group? | 5 for the list | not possible | 2 | 0 for your party (a pointer to each out of view); 5 for the list | as the gamepad | 0 for your party; 2 for the list |
| 9. What have I not discovered? | 2, as 3 | not possible | 1 in a zone | 1 in a zone | 1 in a zone | 1 in a zone |
| 10. Turn it off, or back to the game's map | 1 from the whole globe, else 2 to 4 | 1 (Escape), whatever was meant | 1 | 1 from the whole globe, else 2 | 1 (Escape), once nothing else is open | 1 |

## The rules

As in `GLOBE-CYCLES.md`, and:

- **One version.** The run is Globe 1.15.0: one changelog entry, begun in cycle 26.
- **No net new settings** still holds. What is new follows what is set already, or the game's own accessibility options.
- **What worked goes on working.** A key bound to an action keeps it; a button of the gamepad changes its meaning only where the old one is still a press away.
- **Nothing is told in one way only.** Not by color alone, by sound alone, by movement alone, or by a word that goes before it can be read.
- **The game's own keys come first.** A key is taken from your character only while it is plain that you mean the globe, never in a fight, and never one used to move, chat or fight.
- **Checked by measuring**: contrast in numbers, sizes in points, presses counted, in `tools/lua_globe.py hands`.
- Every fifth cycle: the last five read together as one player would meet them, and the queue put in order again. The four readers (`/simplify`) go over the run at cycle 38 and at cycle 50.

## The queue

### A. Hands: controller and keyboard

| # | Name | What it is for |
|---|---|---|
| 26 | **Keys that work at once** | With the globe open: arrows turn, + and - zoom, Enter chooses, Backspace steps out, Tab goes to the next mark, Home is Where I Am, and so on, with nothing bound. Taken only over the globe or in full screen, and never in a fight |
| 27 | **What each button does now** | One line at the foot, with the buttons and keys that do something here and what: other words on the globe, on a mark, on a card, in a list, in the quest log. Not there while the mouse is used |
| 28 | **Hold to go on** | The D-pad and keys repeat while held; the shoulders and Page Up and Down take a page at a time; Home and End |
| 29 | **A cross that finds things** | Large and dark-edged enough to see on any ground; slower over a mark, and drawn to it when let go; the name of what it is on beside it |
| 30 | **Back and forth between marks** | The shoulders go to the mark on the left or right of this one, both ways, by where they lie; what can be done with it is one press away |
| 31 | **A card you can press** | Opened with a gamepad or keys, the card's first button is lit; left and right go along them |
| 32 | **Every main part one press away** | Where I Am, the whole globe, the quest log and What Is Here on buttons of the gamepad that did nothing, and on keys |
| 33 | **Find without a keyboard** | Letters picked from a grid with the D-pad, leaving only those that lead somewhere |
| 34 | **Sticks that are fast and fine** | Slow near the middle, quick at the rim, the same speed on the screen at every zoom; both zoom and turn at once; a wandering stick kept still |

### B. Hands: the mouse

| # | Name | What it is for |
|---|---|---|
| 35 | **One button is enough** | Knobs for closer, further and back, at the picture's edge; a click on them held goes on; arrows at the edge in place of a drag |
| 36 | **Easier to hit** | A mark taken from a little further off, never under 24 points; close knobs, rows and boxes no smaller |
| 37 | **Escape closes one thing** | What was opened last goes first, and the globe last; the mouse's back button does the same |
| 38 | **Said where you look** | What the globe answers is shown on the globe, long enough to be read, and kept in a list; with the four readers |
| 39 | **Undo** | The last pin, look, route change or removal taken back with one press, from the message that says it was done |

### C. Eyes

| # | Name | What it is for |
|---|---|---|
| 40 | **Easy To Read, in one click** | Larger words and marks, a plate behind names, no motion, quiet ground: set together, taken back together, offered at the first opening |
| 41 | **Contrast in numbers** | Every word 4.5 to 1 on its ground, every line and mark that tells something 3 to 1, by day and by night, measured and kept by a check |
| 42 | **Tooltips you can read** | As large as Text Size says, beside what they are about and never over it |
| 43 | **Lists with a shape** | Headings that look like headings, what is chosen shown by more than color, how far down a long list you are |
| 44 | **A quest log that reads easily** | How hard a quest is in a word, how far it is done as a bar, a tick for what is done, more below said |
| 45 | **Which way, in words** | "520 yards south-west" wherever a distance stands; one word for one thing everywhere |

### D. Ears, help and a fight

| # | Name | What it is for |
|---|---|---|
| 46 | **Read to me** | What is stepped to, what the cross is on, and a quest's page spoken by the game's own voice, for who has that turned on; on a button for everyone |
| 47 | **All controls on one page** | For what is in your hands now: every button or key, what it does, and which you bound yourself; from anywhere with one press |
| 48 | **When a fight begins** | It is said that the gamepad and keys are your character's again, what still works, and that they are the globe's again after |
| 49 | **Settings without a mouse** | The first page of options as a list of the globe's own, sizes changed with left and right and seen at once |
| 50 | **Finish** | The measure again, by the three pairs of hands; cost; what nothing uses taken out; the documents; the four readers |

**In reserve:** a tick in the hand (vibration) when the cross finds a mark; names of smaller places closer in; the menus as lists for the mouse too.

## Status

| Cycle | State | What the player got | Commit |
|---|---|---|---|
| 26 | done | Keys work the globe with nothing bound: arrows turn, Page Up and Page Down zoom, Enter chooses, Backspace steps out, Tab goes to the next mark, Space opens the list of everything | `b416864` |
| 27 | done | A line at the window's foot says what each button or key does right now, by the name printed on it | `927a733` |
| 28 | done | Held, the D-pad and the arrows go on through a list, faster the longer; the shoulder buttons and Page Up and Down take a page; Home and End the ends | `f64756c` |
| 29 | done | The cross is large, dark-edged and turns gold on what can be pressed; it slows over a mark and settles on the one it was all but on | `c0180dc` |
| 30 | done | The shoulder buttons (Shift with left and right) go to the mark on the left or right and back again; Shift-Tab to the one before; a key used once no longer holds on to Tab and Enter | `c813e64` |
| 31 | done | A place's card opens with its first button lit; left and right go along its buttons; every menu a key opens is a list that can be stepped through | `4a1ea57` |
| 32 | done | Where I Am, the whole globe, the quest log and What Is Here are one press each, by gamepad and by keys, and the first two go back again | `47a6da1` |
| 33 | done | Find A Place works without a keyboard: a grid of letters, only those that lead somewhere, by gamepad or by mouse | `9ece0ae` |
| 34 | done | Sticks are slow near the middle and quick at the rim, a worn stick no longer turns the globe, a tapped arrow is a nudge and a held one quickens; moving the mouse takes over from a gamepad | `fe27538` |
| 35 | done | Back, − and + and four arrows in the window's foot: the whole globe by the left button alone, a click a step, held it goes on | `5fdf197` |
| 36 | done | Nothing to click is small any more, a mark is taken from a little further off, and a slow or trembling press is a click | `0153b01` |
| 37 | done | Escape closes what you opened last, one thing a press, and the globe only when nothing is open; the mouse's back button does the same over the globe | `59dcb4a` |
| 38 | done | What the globe answers is on the globe, for as long as it takes to read, over the quest log and in full screen too; the last twelve are kept under Tools; what is open and what Back does now kept in one list, after four readers | `03fa3dc` |
| 39 | done | Undo: the pin, My Route's stops, a saved view replaced and a jump taken back with one press, by the button beside the message, Ctrl-Z, Tools, or the first line of a gamepad's menu | `395a99d` |
| 40 | done | Easy To Read: larger words and marks, plates behind names, a plain ground and nothing moving, set with one click and put back with another; offered at the first opening | `14d87c8` |
| 41 | done | Every word on the globe and its panels stands out from its ground by 4.5 to 1 and every line that tells something by 3 to 1, by day and by night: seas' names, quest areas, boats and zeppelins, flights, quest levels and lit list lines were too faint; measured from now on by a check | `eb3b120` |
| 42 | done | What is said of a thing you point at is as large as Text Size says, lies beside the thing and never over it, and moves with it; numbers no longer outgrow their marks | `7fe855f` |
| 43 | done | Lists have a shape: headings with room and a line, the chosen line marked by a gold bar and not by shade alone, and a rail that shows how far down a long list you are and turns its pages by a click | `e8b0cd8` |
| 44 | done | The quest log says in words and shapes what only color said: how hard a quest is, how far an objective is, what is done; and a page says when there is more below, a click away | `6066f21` |
| 45 | done | Wherever a distance stands it says which way too: 520 yards south-west. And one thing has one word everywhere: hand in, show it on the globe, you are here | `dfa371d` |
| 46 | done | The globe is read to you by the game's own voice, for who has Text to Speech on: the line you step to, what the cross is on, the quest you turn to, what the globe answers. For everyone: Read Aloud on a quest's page, and a key | `d87fe01` |
| 47 | done | All controls on one page, for what is in your hands: the gamepad's buttons by the names printed on them, your keys as they are now, or the mouse. One press away from anywhere, and a line that can be done from there is done by a press | `feafa0e` |
| 48 | done | When a fight begins it is said that the gamepad and the keys are your character's again, what closes the globe and what still works; and as it ends, that they are the globe's again | `856a209` |
| 49 | done | The settings without a mouse: all four pages as lists beside the globe, sizes and choices changed with left and right and seen at once, what each does told beside its line | `e6b2628` |
| 50 | done | The ten questions answered by a gamepad, by keys and by the left button alone in one to five presses; Find A Place and Your Group near the top of the globe's menu; a crowd of marks gone through one way to its end; rewards in the color of how good they are | `6c2c40a` |

(One row a cycle as each is done: done, swapped for something else, or taken back out.)

### Reviews

- **After 30.** Looked at as three players: with a gamepad, with keys, with one hand on the mouse. Found and put right: a key used once kept Tab, Enter and Space for the globe even after the pointer had gone back to the world (now any move of the pointer or press of its buttons, anywhere, gives them back). Seen and left for its cycle: the welcome still says "the third button" where the foot's line says "X" (47); the grey fan of an opened stack hides the cross's arms a little (36). The queue stays as it is.
- **After 35.** The three pairs of hands again. Gamepad: every part is reached; what it says is still said in the chat, which a gamepad's player hardly sees (38). Keys: the same. One button: all of the map is reached now; what is left is the right-click on a quest's line (its page has the same buttons) and dragging a panel (never needed). Seen in passing: the coordinates' plate and small scale text stay hard to read on pale ground (41). The queue stays as it is.
- **After 40.** Mouse, keys and gamepad each: open, find, act, take it back, read the answer, close. What stood in the way of each is gone, by the checks; not one of the three has been tried in the game. Reading is the larger part of what is left: the distance under a name, the counts beside a stack and the scale's words have no ground of their own, and the lines of quest areas are thin and dark (41). With larger words the lists show few lines, so how far down one is matters more (43). The queue stays as it is.
- **After 45.** The globe, its lists, the book and the tooltip read once each, whole, at Text Size 100 and 150. What is written has ground under it and enough contrast, by measure and not by eye; how hard, how far done, which way and where in a list are in words or shapes. Seen and left for its cycle: what is read is still only read (46); the welcome names a gamepad's buttons by number (47). Seen and left as it is: a zone's levels keep a color, now with "right for you" beside it in What Is Here. The queue stays as it is.

- **After 50.** The ten questions once more, now as a check with real presses (`python lua_globe.py hands 50`). Counting found two things no reading had. The globe's menu had grown until Your Group was nine presses down, more than the five of 1.14.0; it and Find A Place now stand near the top. And in a crowd of marks the right shoulder button went to and fro between two of them for ever; now it goes to each once and then on. The four readers of cycles 41 to 49 found one fault of this run's own: since cycle 41 the names of a quest's rewards were almost black. Also put right: a bound key named in two ways, the group of tests for whose the buttons are in a fight, what the voice reads worked out twice, the game's list of voices asked for ten times a second, and strings made each frame only to find nothing changed. Left as they are: the order in which the globe's parts take a press is written out in three files (one function for it touches every hand at once, and wants the game to test it in); and a line of a list says itself whether the list stays open after it.

## What it costs

Drawn along the same path outside the game (60 steps in full screen; milliseconds there, only to be compared with each other; the best of three).

| Picture | Pieces, 1.14.0 | Pieces, 1.15.0 | A drawing, 1.14.0 | A drawing, 1.15.0 | Left still, 1.14.0 | Left still, 1.15.0 |
|---|---|---|---|---|---|---|
| Whole globe | 636 | 636 | 7.2 | 7.2 | 0.31 | 0.33 |
| Whole globe, night | 636 | 636 | 7.7 | 8.3 | 0.27 | 0.32 |
| Continent | 558 | 558 | 8.3 | 8.6 | 0.33 | 0.35 |
| Zone | 222 | 222 | 5.2 | 6.0 | 0.22 | 0.26 |
| Close | 112 | 112 | 4.1 | 4.3 | 0.18 | 0.22 |

The addon is 0.05 MB larger, zipped.

## Choices taken

(Cycle, the choice, the other way, why. For the user to go through.)

- **26.** The arrow keys turn the globe in its window too, while the pointer is over it. The other way, only in full screen, would leave the window without keys; who walks by the arrows moves the pointer off it, or turns the setting off.
- **26.** Keys and gamepad share one setting. The other way, one each, adds a setting for something hardly anyone will turn off alone.
- **27.** The line shows only with keys or a gamepad in use. The other way, always, would tell the mouse's hand what it sees anyway, and take the foot from the wood.
- **27.** It is on by itself, with no setting. It takes no room of the map.
- **29.** The help with aiming is on for keys too, with no setting. The other way, a gamepad only, would give two sets of rules; keys turn in one speed, so they gain most.
- **29.** The ground under an opened stack is lighter (it was seen in this cycle's picture as a black cloud).
- **30.** The gamepad's shoulder buttons are taken by the globe while it is open. The other way, leaving them to their bindings, would keep Next Mark one-way; in a fight they are the game's as before.
- **31.** A key bound to a menu opens it as a list at the side, not at the pointer. The other way serves only a hand on the mouse, which has the buttons; the list can be clicked too.
- **31.** With a card open, left and right are the card's and up and down still turn the globe. The other way, all four the card's, would leave no way to turn without closing it.
- **32.** Ctrl-L and Ctrl-H are the globe's over it and in full screen, unless they cast something or you bound them to the globe. The other way, no keys for these, would leave them to the menu, three presses away.
- **33.** For the mouse the letters are behind a small ABC button. The other way, always there, would push the list down for everyone who types.
- **34.** No setting for a stick's speed or dead middle. The other way, two sliders, is what most games have; first to see whether this suits. (The game's own options have a dead middle too.)
- **35.** The knobs are in the window's foot, not at the map's edge. The other way takes room from the map and hides under panels.
- **35.** They are always there with the mouse, with no setting. They cost no map; who never looks at them loses nothing.
- **36.** Lists show a few lines less at once, since each is higher. The other way, lines as low as before, is hard for a hand that is not steady and for a finger on a touch screen.
- **37.** Escape does not step the globe out or leave full screen; with nothing open it closes the globe at once, as before. The other way, Escape as one more Back, would take many presses to put the globe away.
- **37.** The panels that stay (How To Use The Globe, Night Lights, the dock board) are not closed by Escape: they are part of the view, and have a cross.
- **38.** What is said stays in the chat as well. The other way, on the globe only, would lose it for who reads the chat aloud or looks it up later.
- **39.** No question before something is removed, since it can be taken back. Abandoning a quest still asks, as it cannot.
- **39.** Turning, zooming and stepping out are not remembered by Undo: Back does those. Only jumps are.
- **40.** Easy To Read turns the night side off, and so the quest lights at night. The other way, keeping them, leaves half the globe dark. One click in Show brings the night back.
- **40.** The palette for color blindness is not part of it: that is another need, and it is one setting.
- **41.** The seas' names are pale with a dark edge, as the lands' are, and no longer ink on the paper: ink was pretty by day and could not be read at night or at the rim.
- **41.** Quest areas' outlines are 4.8 points wide and boats' courses 7.75, nearly twice what they were: their dark edges are what is seen on pale land, and thinner than this they blur away.
- **42.** The tooltip is a plain dark box with a thin gold edge, no rounded stone: words on a quiet ground come first there.
- **43.** The count ("1 to 13 of 26") stays beside the rail: the rail is seen, the count can be read out.
- **44.** Yellow quests, those at your level, have no word: only what differs is said.
- **44.** The bar is left out for an objective of one (0/1): the numbers say it all.
- **45.** The quest log says SW where the lists say south-west: its column is narrow, and a quest's name matters more there.
- **45.** North is the world's north, not where you face: it is the map's, and stays true while you turn.
- **46.** Read To Me follows the game's Text to Speech option rather than having a setting of its own: who needs it has that on already.
- **46.** What you are walking toward is not read again as the distance changes: only a new thing is news.
- **46.** The globe's voice waits for the game's, and never cuts it off: chat may matter more.
- **47.** F1 targets yourself in most games' bindings; over the globe it is help, as everywhere else on a computer.
- **47.** The page follows what you take up, rather than showing three columns at once: it is read with one thing in the hand.
- **48.** The globe does not close itself in a fight, in full screen either: it says which key does. Closing it unasked would take the map from who runs away by it.
- **48.** With the mouse in hand nothing is said: nothing changes for it.
- **49.** A press on a size puts it back as it came, rather than opening a slider: left and right are the slider.
- **49.** With the mouse the game's options open as before: its sliders are made for it.
- **50.** Your Group stands before Zones For Your Level in the globe's menu while you are in a group: the menu had grown to nine presses down to it.

## End

All 25 cycles are done: 25 changes, one commit each, nothing swapped or taken back out. Every check passes outside the game. Nothing of it had been seen in the game then; it was tried since and is good (told 2027-01-01): `GLOBE-TEST.md` says what to look at, in what order. What is left for another run is under "In reserve", after The queue.
