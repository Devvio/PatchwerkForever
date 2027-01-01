# Globe (Thread): cycles 201 to 250, the quest log and the journal

Written 2027-01-01, at Globe 1.17.0, for the fifth run, of 50. Cycles 1 to 200 were tried in the game by the player who asks for these. The steps and rules of a cycle are in `GLOBE-CYCLES.md` and the files after it; what is different is here.

What was asked: visual and usability improvements to the journal and quest log book. The book is `QuestLog.lua` (1.13.0); the journal, what the globe notes of your days and what you did first, is so far only a list in What Is Here (178, 179). They become one book.

## What is wrong with it today

Looked at in the large picture, in the window as it comes, and with Text Size at 150:

1. **In the window it cannot be read.** Names are cut to "Plainst...", and of the quest itself nothing is seen: its objectives lie under the fold.
2. **Words lie over words**: the one who takes the quest is written over what the creature drops.
3. **A pink edge** round the leather, left from cutting the picture out.
4. **The list says everything at the same strength.** What is ready to hand in still lists what was asked; what is new or moved on looks like the rest.
5. **The page tells and does not lead.** What is asked, who takes it and what comes next are words: nothing behind them can be pressed.
6. **The rewards do not help to choose.** What you wear in their place, and what they sell for, are not said.
7. **It is a log and no journal.** Your days, your milestones and the quests you did are elsewhere, or nowhere.
8. **The file is full**: Lua allows 200 names in one, and it has 194.

## The rules, besides the old ones

- **It stays the same book**: the leather, the two pages, the ribbon, the buttons where they are. Who knows it finds everything.
- **Paper first.** What is added is ink on the page. No new window, no frame round a frame.
- **Everything by mouse, keys and gamepad, and read aloud**, as the globe is.
- **Nothing the game does not tell.** What comes from QuestieDB is not there without it, and the page closes up over the gap.
- **The game's quest log is not touched**: read, never opened, and what was selected in it is selected again.
- **One version**: Globe 1.18.0.

## The queue

### A. The book

| Cycle | Name | What it is for |
|---|---|---|
| 201 | **Four parts** | The file is taken apart: the book, its list, its page, its map. Nothing looks different |
| 202 | **Clean edges** | The pink round the leather, the ribbon and the ring goes |
| 203 | **One page at a time** | Where two pages are too narrow to read, the book shows one, whole: the list, and the quest when it is picked |
| 204 | **Nothing over anything** | The head of the quest's page: a long name on two lines, each word in a place of its own |
| 205 | **Whole names** | No quest's name is cut in the list |
| 206 | **Room** | The pages' margins, the lines' distances, the sizes of its words, as one |
| 207 | **Its sounds** | Opened, shut, a page turned: the game's own, with the globe's other sounds |
| 208 | **Where you left it** | The place in the list and the folded headings are as you left them |
| 209 | **How far in** | The leaves at its sides, more at the left the further down the list you are |
| 210 | **Looked over** | The ten sizes side by side |

### B. The list

| Cycle | Name | What it is for |
|---|---|---|
| 211 | **Said once** | What is ready says who takes it, and no longer what was asked |
| 212 | **Headings** | How many under each, always; a sign of our own for folded |
| 213 | **What kind** | A sign for a dungeon's, a group's, a raid's, a class's, a daily one |
| 214 | **What moved** | What is new, and what went on since you last looked |
| 215 | **Three orders** | By what to do, by zone, by level, from one small menu |
| 216 | **The game's habits** | Shift-click to track, to link where a line of chat is open; what is tracked has its sign |
| 217 | **Your group** | Who of your group has it too |
| 218 | **Nearly full** | Said before it is, with the quests that are worth least |
| 219 | **What can be done with it** | The right-click menu whole, and the same by gamepad |
| 220 | **Looked over** | A long list, a short one, none |

### C. The page

| Cycle | Name | What it is for |
|---|---|---|
| 221 | **What to do now** | One line, first and plain, with an arrow the way it lies |
| 222 | **Which is where** | Each thing asked has its number on the map, and lights its ground |
| 223 | **The map nearer** | The wheel goes in and out; a scale; you, when you are out of the picture |
| 224 | **Who takes it** | By name, where and how far, and pressed it is shown |
| 225 | **Each of them** | The portrait goes through all that is asked, and opens its page |
| 226 | **What is asked** | One list, with how far each has come, each leading to its page |
| 227 | **Which to choose** | What you wear in its place, what it sells for, which sells best |
| 228 | **What it is worth** | Experience as a part of your level, money, standing |
| 229 | **Where in the tale** | Which part of how many, what came before and what comes after, each to be opened |
| 230 | **Its words** | The first letter drawn large, paragraphs, lines of a length that is read easily |
| 231 | **Fewer buttons at once** | What is done most is large, the rest is small |
| 232 | **Abandon** | What it costs is said before it is asked |
| 233 | **In the margin** | A note of your own to a quest |
| 234 | **Back and on** | To the page read before, as in any book |
| 235 | **Looked over** | The longest quest, the shortest, one with nothing known of it |

### D. The journal

| Cycle | Name | What it is for |
|---|---|---|
| 236 | **Chapters** | Tabs at the book's head: Quests, To Pick Up, Done, Your Days |
| 237 | **A day, a page** | Your days at the left, the day at the right, written to be read |
| 238 | **The way you went** | Drawn in ink on the day's map |
| 239 | **More of a day** | Experience, money, and how long you played |
| 240 | **Milestones** | In the same chapter, each with its place |
| 241 | **Your own words** | A line or a few of your own to a day |
| 242 | **Done** | The quests you have done, by zone, each with its page |
| 243 | **To pick up** | A quest read before it is taken, on a page like your own |
| 244 | **The week** | Seven days in one picture |
| 245 | **Looked over** | The four as one book |

### E. In everyone's hands

| Cycle | Name | What it is for |
|---|---|---|
| 246 | **By gamepad** | Chapters, lists and pages, each one press away, and said at the foot |
| 247 | **By mouse and keys** | The wheel where the pointer is, the chapters by their keys |
| 248 | **To be read** | Read Aloud for every page; a plainer paper in Easy To Read |
| 249 | **Reviewed by others** | Readers who did not build it: the code, and a player's eye |
| 250 | **The end** | Costs, documents, what to look at first |

## Status

| Cycle | State | What it does now | Commit |
|---|---|---|---|
| 201 | done | The book is four files that share one table, `ns.Book`: the book itself, the list, a quest's page, its map. Not a point of it looks different: the pictures before and after are the same in three sizes | `5c0eb24` |
| 202 | done | The pink round the leather, the ribbon, the ring and the gold buttons is gone, and where the paper is torn at a corner the book's own gold and leather show | `d72d72e` |
| 203 | done | Where two pages would be too narrow to read (the window as it comes, large text), the book shows one page, as large as the picture allows: the list, and the quest when it is picked. < All Quests, Back or a right-click leads back to the list. By keys and gamepad up and down go through the list and a press opens the page | `f956190` |
| 204 | done | The head of a quest's page is laid by what is written in it: the name on two lines where it needs them, the next step under it, the portrait's words under its ring, who takes the quest beside the zone or under it. With large text in a small window the portrait goes, then the map, before the words do | `1d10628` |
| 205 | done | No name is cut in the list: a long one goes on below on a second line, and level and distance stand beside its first. The word at the right takes only the room it needs; long objectives wrap too | `51e0647` |
| 206 | done | All that is written on a page begins at one edge and ends at one: the head, the list, the words, the rewards and the buttons. The scroll bars stand in the margin. The story has a little air between its lines, and the parts of a page stand further apart | `810bf6b` |
| 207 | done | The cover sounds as it opens and shuts, and a leaf as it turns: the game's own sounds for a quest log and a page, under Map Sounds; held down, the pages do not rattle | `f9948d5` |
| 208 | done | The book opens where you left it: at the quest you read last, as far down its page as you were, its line in view in the list, the headings folded that you folded. The quest and the folds are kept over a reload, for each character | `5fcb071` |
| 209 | done | The edges of the leaves under the open pages are seen at both sides of the book, six together: the further down the list the open quest is, the more of them lie at the left | `cf7e122` |
| 210 | done | Looked over at ten sizes of window, screen and text. No line is cut in two any more at the foot or head of a page: a line comes once all of it is in view | `0bdaccd` |
| 211 | done | Under a quest that is ready stands who takes it, with the zone where it is not the one you are in, and no longer what was asked; pointed at, it still tells all. Of several who take it, the nearest is named, on its page too | `56048a5` |
| 212 | done | Every heading says how many quests are under it, folded or not; its sign is an arrow in the headings' own ink, down where it is open and to the right where it is folded, and grows with the words | `0e25f8e` |
| 213 | done | A quest for a group, a dungeon, a raid, one class or every day says so beside its name, in words, with how hard it is: Echeyakee (dungeon, hard) | `3cd0ea4` |
| 214 | done | What is new in your log since you last had the book open says new, and an objective that went on says by how much: 7/12 +3. It stays while the book is open, and is gone the next time | `f58d3e0` |
| 215 | done | A third order, By Level, the lowest first, under how hard they are for you: Easy, Right For You, Hard. A press leads from each to the next, and the order stays as you leave it | `81456c0` |
| 216 | done | Shift-click on a quest does as in the game's own log: it goes into the quest tracker or out of it, and where you are writing in chat its link goes there. What is tracked has a stroke in the margin, and says so as you point at it, as does the quest your route leads to | `56ae649` |
| 217 | done | In a group, a quest that others of it have too says with whom, beside its name; pointed at, and on its page, they are named | `ac21d99` |
| 218 | done | With room for no more than two quests the count turns red and the list begins with it: Room for 2 more quests, and which two of yours are worth least to you; a press opens the first of them | `48359b2` |
| 219 | done | The right-click on a quest lists all that can be done with it, in the order of the page's buttons: details, the globe, the route, tracking, sharing, its link in chat, and Abandon, which is asked on its page first. A gamepad has the same along the page's buttons | `1a10499` |
| 220 | done | The list looked over with a full log of 25, with one quest and with none: whole at each place it is scrolled to. An empty log says so, and that quests to pick up are marked on the globe | `a306a26` |
| 221 | done | The line under a quest's name says what to do now and how far it is, with an arrow that lies the way it is on a map; both follow you as you walk. On another land its zone is named in place of the distance | `48efb2d` |
| 222 | done | Where a quest asks for more than one thing, each has its number, on its line and on its ground on the map; a line pointed at, its ground stands out and the rest steps back | `1e5554f` |
| 223 | done | The wheel over the map brings the place pointed at nearer, down to 60 yards across, or shows more round it; a scale in its corner says how wide it is. You are an arrow the way you face, and when you are out of the picture an arrow at its edge points to where you are, both as you walk | `addec55` |
| 224 | done | Under the map stands who takes the quest and how far that is, or in which zone. Pressed, the book shuts, the globe turns there and marks it, and the slip at its foot leads back to the page | `1a984f7` |
| 225 | done | The portrait goes through all that a quest asks for and is not done, by the arrows at its sides or as a line is pointed at, and stays where it was left. Pressed, the page of the creature, thing or item opens over the globe, and the slip leads back. Of a quest that is ready it shows who takes it | `578e1f8` |
| 226 | done | Each thing asked, pointed at, says how far the nearest is, and the portrait is of it; pressed, its page opens over the globe: where it is, what drops it, who sells it. What is done can be looked up too | `a8a6ddc` |
| 227 | done | Under each reward stands what it would be to you: its item level beside that of what you wear there, or that you wear nothing there, or that it is not for you, and what it sells for; of those to choose from the one that sells best says so. Pointed at, the game's window of what you wear opens beside it. On a narrow page they stand one under the other | `a28f52f` |
| 228 | done | Among the rewards, the experience is said as a part of a level too, and whose regard the quest raises or lowers and by how much, the most first, those of one amount together | `075c347` |
| 229 | done | The page ends with the quest's place in its tale: Part 2 of 4, or how many came before it and how many follow where the tale branches, and the quest before it, the next ones and the last, each pressed to read its page | `32a270a` |
| 230 | done | What a quest tells stands in paragraphs with air between them, and a long one begins with a large letter in the headings' ink, two lines deep | `1286e5c` |
| 231 | done | A page has two buttons, Route To Quest and Show On Globe. Add To My Route, Track, Share and Abandon are words in a row under them, no wider than the page at any text size; Share is there only in a group | `9082ce1` |
| 232 | done | Abandon says what it costs before it is done: what you have done of the quest, what is destroyed, and from whom it can be taken again and how far that is, or that it began with an item. The page makes room for it, and the first answer is Keep It | `d274e0e` |
| 233 | done | A note of your own on a quest's page, written there in blue ink, as long as three hundred letters; it is kept by character, said in the list where the quest is pointed at, and read aloud with the page. Enter, Escape, another page or the book shut end the writing; empty, it is gone | `a34a6af` |
| 234 | done | Opened from another quest's page, a page has the way back to it over its title, and so on back as far as you came; Step Out takes the same way, and only then shuts the book. A quest picked from the list begins anew | `27e7df7` |
| 235 | done | The longest quest and the barest looked at in four sizes: with large text in a small window the zone's name goes with the map it belongs to and how far off it is handed in, so that more of the words is read without scrolling; three quests close by are named, not all; no heading stands over nothing | `9890da4` |
| 236 | done | Tabs at the head of the book, small leaves of its own paper: Quests and, for now, Your Days (To Pick Up and Done join them as they are written). A chapter has its list on the left page and what is picked of it on the right; Your Last Days and Milestones left the small panel and are its first: a day is told in sentences, with the quests handed in under it, and Show On Globe shuts the book and lays the way on the globe | `1ebae99` |
| 237 | done | A day is told in the order it went: In The Morning, In The Afternoon, In The Evening, At Night, each with what you did in sentences and the quests handed in then under it, each leading to its page; walking to and fro over an edge is one line; the yards come last. Days noted by earlier versions are told in short | `d65b043` |
| 238 | done | A day's page begins with its map: the way you went in red ink over the game's own map in sepia, a flag where you stopped, a mark where you reached a level, handed in a quest or died, each named when pointed at; pressed, it lies on the globe. A flight breaks the line; of two continents, the one you went farther on. The quest's overview and it are inked by one function | `c220544` |
| 239 | done | Under the map four figures: how long you played, the experience you gained, what you earned or spent in all, and the yards you walked; kept from one look to the next, over levels, loading screens and logins. What was not noted, or the game hides, is left out | `83ea9fa` |
| 240 | done | Each milestone has its sign, its name, and under it the day (with the year where it is another) and the zone; first stands the next one you come to, and how many levels it is away; every hundredth quest done is one from now on | `e2b7c07` |
| 241 | done | Write A Note stands on each day as it does on each quest: a few words in blue ink on the page itself, and the first line of them under that day in the list. A day you wrote on is kept when the seven others have gone | `bd7bed7` |
| 242 | done | A third tab, Done: the zones you have done quests in, with how many; the page of a zone lists them, the highest level first, and each leads to a page like those of your own quests: what it asked, who gives and takes it, what it gives, the quests before and after it, and your note. The words over the page lead back, step by step. The quests on a day's page lead there as well | `fdd5c60` |
| 243 | done | The second tab, To Pick Up: where you are first, then the zones of your continent, the nearest first, then the others, each with how many quests there are for you now; the page of a zone names them, the nearest first, with who gives each and how far, those for a group apart, and those for later with what each waits for. A quest is read on its page before it is taken: Show On Globe, or Add To My Route | `748aa27` |
| 244 | done | Under the days stands Seven Days: the ways you went this week on one map with the levels you reached and where you died, the figures of them all together, and a column for each day by how long you played, pressed for its page. A figure is never shown without its word at the foot of a page | `db6c485` |
| 245 | done | Every kind of page of the four chapters looked at in five sizes, at its head, its middle and its end: no words over others, none cut. A note of yours in the list ends after a whole word. An empty log names To Pick Up as the place to begin | `e86b94d` |
| 246 | done | By gamepad the upper buttons turn to the chapter before and after, and left and right go on from a quest's buttons to your note and to the quests named on its page, each brought into view. The foot and the Controls page say so, and Read To Me names the chapter you come to. Ctrl with left or right does the same by keys | `8075d50` |
| 247 | done | The wheel scrolls the page it is over, margins and headings too. The right mouse button goes back a page from everything in the book, a line or a picture as well as the paper, and the mouse's back button goes back one page before it shuts the book. Asked whether to abandon a quest, Escape and every way back keep it. Once you use keys, Tab goes along the page and Ctrl with left or right through the chapters, and nothing moves behind the book | `97679fe` |
| 248 | done | With Easy To Read, or Aged Paper off, the book's pages are plain and lighter, with no stains behind the words. Read Aloud reads every page of every chapter, and its key reads the list where that lies open alone | `f075468` |
| 249 | done | Two readers who had not written it went through the whole book. Mended by what they found: once a chapter had been opened the pages were hidden for a moment at every frame, which in the game would have lost presses and shut a note as you began it; by gamepad Abandon could not be confirmed where one page lies open; Back shut the book where it should have gone to the list; the portrait kept its placeholder behind the creature; the day you update on tells its first part too; levels and a first death inside a dungeon are milestones; a note is kept as you log out. A paragraph at the foot of a page shows whole lines only | `5ff8d67` |
| 250 | done | What Is New tells of the book's chapters to those who had 1.17.0; the addon's description, the list of what to look at first and the costs are written down. A sitting with the book from login to logout, by mouse, keys and gamepad in turn, goes through without an error | (cycle 250) |

## Reserve

- The same clean cut (202) for the other pictures of the table that were drawn on magenta: `Table/frame_*`, `folio`, `side`, the corner scenes, and the small ones in `Fx`.

## Choices taken

- **201.** The split came first, before anything to see: every later cycle needs room in these files.
- **202.** Other pictures of the table keep a little of the same fringe (the corner scenes, the frame): they are not the book, and are noted under Reserve.
- **203.** The limit is the room for the words, not the window's size: with Text Size 200 the full screen shows one page too.
- **203.** The older checks of the two-page book now use a window 140 points wider.
- **204.** A quest without a portrait has a map as wide as the page.
- **207.** No setting of its own: Map Sounds has it, and its tooltip says so.
- **208.** The quest read last goes before the one the route leads to: the route's has its own mark in the list.
- **210.** A paragraph may still be cut at the foot: the game cannot draw a part of one, and hiding it whole would hide too much.
- **213.** Words, not signs: a sign for each kind would have to be learned first, and is small at 100%.
- **214.** The first time the book is opened nothing is marked: all of it would be new.
- **215.** A press to the next of three, no menu: a menu would be one press more, and a gamepad would have to step into it.
- **216.** A stroke, not a tick: a tick in this list means done.
- **218.** It only says so: nothing is abandoned for you, nor offered in one press.
- **221.** The arrow lies as on a map, not as you face: the map is right below it.
- **222.** One thing asked has no number, only the dash.
- **224.** What can be pressed is red-brown, as < All Quests and Read Aloud are: no underlines, no buttons more.
- **225.** It does not change by itself: what moves while you read is a bother.
- **227.** It compares, and recommends nothing: an item level is not everything.
- **228.** The standing is QuestieDB's, from before this game's own changes: an amount may differ by a little.
- **229.** Where a tale branches it is not numbered: Part 3 of 12 would not be true of any one way through it.
- **230.** A short text has no large letter.
- **231.** What cannot be done now and will not be soon is left away (Share alone); what you might wonder about stays, greyed, and says why.
- **232.** The buttons say what they do, Keep It and Abandon It, in place of Yes and No.
- **233.** It is kept when the quest is handed in, for the chapter of quests done.
- **236.** The journal is bound into the quest book as a chapter and has left the small panel: one place to read, not two
- **236.** The open tab is bright, the others darker; they stand on the rim, where the page loses no room to them
- **237.** The hours are told by the parts of the day, not by the clock
- **239.** Money is told as one sum, earned or spent, not as two
- **240.** Every hundredth quest counts from now on: for those before it nobody knows the day
- **241.** A day with a note is never thrown away: what you wrote yourself is yours
- **242.** Done quests are listed by the zone they belong to, as the quest log has it, not by where they begin
- **242.** A zone lists its 40 highest quests; Go To finds the rest by name
- **243.** The small panel beside the globe keeps its list of a zone's quests: it is read while looking at the map
- **244.** The week is the seven days up to today, not Monday to Sunday: it is never empty
- **246.** In the book the upper buttons turn chapters, no longer ten quests at a time: a log has 25 at most
- **247.** Right-click on a quest in your log still opens its menu: that is the game's own way, and it was here before
- **248.** The plain pages go with Aged Paper, not with a setting of their own
- **249.** A paragraph at the foot of a page ends with its last whole line, and the game may put three dots there: better than half a line (this was left open in 210)

## End

All 50 cycles are done: 50 changes, one commit each. No setting was added and saved choices are kept. Every check passes outside the game. **Nothing of it has been seen in the game yet**: `GLOBE-TEST.md` says under 1.18.0 what to look at, beginning with ten minutes. The next run begins only after that.

What it costs, against 1.17.0, in the stand-in: a frame with the globe at rest 3% more steps, one while it moves the same, one with the book open 6% more. While the globe is shut only the day is noted, as before, with the time played, the experience and the money beside it.

What only the game can tell:

- Whether everything on the pages takes its press, and the note its writing: the fault found in 249 could not be seen outside the game, and it was the gravest of the run.
- Whether a paragraph cut at the foot of a page ends in three dots, and looks right so.
- Whether the plain sheet of Easy To Read is soft at its edge.
- Whether the game names quests you handed in on other days where QuestieDB is not there.
