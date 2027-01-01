# Globe (Thread): cycles 101 to 200, what you would look up elsewhere

Written 2027-01-01, at Globe 1.16.0, for the fourth run, of 100. Cycles 1 to 100 were tried in the game by the player who asks for these, and are good. The steps and rules of a cycle are in `GLOBE-CYCLES.md`, `-2` and `-3`; what is different is here.

## What is missing today

The globe draws the world well and knows its towns, houses, dungeons and quests. What sends a player to a web page is what it does not know:

1. **Nothing is found by its name but places.** Not a creature, not an item, not an anvil.
2. **A zone is empty.** Who lives there, at which levels, which ground is too strong: not said.
3. **What grows there** is only what Routes saw you pick.
4. **Nothing of your own can be put on the world**, only on a dungeon's map.
5. **A quest stands alone.** What it leads to, what opens next, what is worth taking.
6. **What you need is found out too late**: worn armor, full bags, a new spell.
7. **The ways to a place are listed, not compared.**
8. **No days**: no fair, no contest, no reset.

QuestieDB, which many players have with Questie, holds a set of its own for Forever: 15,681 creatures (10,819 with a place, 147 of them rare), 24,320 items with their sellers, droppers and quests, 7,604 things that stand about, among them every vein and herb. The globe asked it for quests and trades only. Nothing of it is copied into the addon; it is asked while it is installed.

## The rules, besides the old ones

- **It goes into what is there.** Find A Place, What Is Here, a card, Go To: a new thing is a line or a page in one of them, not a new button. A setting only where somebody would want it otherwise.
- **The real database in the checks.** Where a checkout of Questie/QuestieDB is found (`QUESTIEDB`, or `questie/questiedb` beside this folder) the checks of this run ask it, not a stand-in. It is not in this folder.
- **Without QuestieDB** each thing says what it needs in one line, or is not there; nothing else changes.
- **Nothing is worked out that nobody looks at.** Names are read the first time something is looked for, a few each frame.
- **One version**: Globe 1.17.0. Other addons only where the globe needs it.

## The queue

The numbers are the order. A cycle found not to be worth doing is changed for a better one and that is said under Choices.

### A. Look it up

Anything in the world found by its name, without leaving the game for a web page.

| Cycle | Name | What it is for |
|---|---|---|
| 101 | **The database by its new door** | QuestieDB says the way our addons reach it is going away, and will tell players to update us. Use the new way, keep the old for older copies; the checks ask the real Forever database |
| 102 | **Any creature** | Find A Place finds a creature by name: its levels, where it stands and how far |
| 103 | **Any item** | And an item: who sells it, who drops it, where it is gathered, which quest gives it |
| 104 | **Anything that stands there** | Anvils, forges, veins, herbs, chests, meeting stones, moonwells |
| 105 | **A page for a creature** | What it is, for whom it is dangerous, where it lives, what it is wanted for |
| 106 | **A page for an item** | Every way to get it, the nearest and surest first |
| 107 | **Where it lives** | What was looked up is drawn on the land, all its places at once, until it is put away |
| 108 | **From your bags** | An item or a link dropped on the globe, or Shift-clicked into the box, is looked up |
| 109 | **Found, in order** | More than ten, by kind, the likeliest first; what was looked up last is there again |
| 110 | **Review** | The ten as one thing: speed, words, memory |

### B. What lives here

A zone is more than its towns.

| Cycle | Name | What it is for |
|---|---|---|
| 111 | **Creatures of the zone** | A list of who lives in a zone by level, those for you first |
| 112 | **Levels of the land** | Within a zone, which ground is for your level and which is not |
| 113 | **Rares of the zone** | Each rare creature of a zone with its levels and its haunts |
| 114 | **The rares you have met** | Seen or slain, when, by this character |
| 115 | **Elite ground** | Where creatures are too strong for one alone |
| 116 | **Where to fight** | The ground with most creatures of your level, for a while of fighting |
| 117 | **Not your side** | Towns that will attack you, told apart from your own |
| 118 | **Who is about** | Who lives within sight of you now, and how dangerous |
| 119 | **Point at the ground** | Close in, the land says who lives there |
| 120 | **Review** | The ten as one thing |

### C. What grows here

Herbs, ore, leather, fish.

| Cycle | Name | What it is for |
|---|---|---|
| 121 | **Veins and herbs** | Where they stand, for your professions, close in |
| 122 | **Can I?** | Each in the color your skill gives it, and told in words |
| 123 | **What grows in this zone** | A list with how many and what skill |
| 124 | **Where for my skill** | The zones that suit your skill best |
| 125 | **Fish** | What is caught where, the skill it asks, and the schools |
| 126 | **Chests** | Chests and lockboxes that stand in the open |
| 127 | **Who teaches me more** | The trainer for your next rank, and when you can have it |
| 128 | **A round** | A walk through the nearest of them, as a route |
| 129 | **Leather** | Where the beasts for your skinning are |
| 130 | **Review** | The ten as one thing |

### D. Your own places

The globe keeps what you want to remember.

| Cycle | Name | What it is for |
|---|---|---|
| 131 | **A mark of your own** | Anywhere in the world, as on a dungeon's map: a note, a chest, a danger, a place to meet |
| 132 | **By name and sign** | Named, with a sign of your choice |
| 133 | **All of yours** | A list of them by zone, the nearest first |
| 134 | **By numbers** | /globe 45.2 61.3 and the /way other addons use: a place by its coordinates |
| 135 | **To your group** | A place of yours sent to those with the globe, and as words to those without |
| 136 | **To and from a list** | Places written out and read in as text, to keep or give away |
| 137 | **Found like the rest** | Your places in Find A Place, What Is Here and Go To |
| 138 | **Told when near** | A word when you come near a place that you asked to be told of |
| 139 | **Put in order** | Many marks in one place stay readable; old ones are cleared together |
| 140 | **Review** | The ten as one thing |

### E. Quests

What to take, in what order, and what it leads to.

| Cycle | Name | What it is for |
|---|---|---|
| 141 | **What it leads to** | A quest's chain: what came before, what follows, how far on you are |
| 142 | **Quests to pick up** | A zone's quests to take now, with who gives them, as a list on the globe |
| 143 | **Soon** | What opens at your next level or two, and where |
| 144 | **Worth a detour** | What gives the most for the way: near together, high in reward |
| 145 | **This zone, how far** | How many of a zone's quests are done, and which are left |
| 146 | **Your class** | Your class's own quests, done and to come |
| 147 | **For a group** | Quests that ask for more than one, kept apart |
| 148 | **What it gives you** | Rewards you can use, seen before you take the quest |
| 149 | **In one round** | An order for the quests near you, walked as one |
| 150 | **Review** | The ten as one thing |

### F. On the road

What you need before you know you need it.

| Cycle | Name | What it is for |
|---|---|---|
| 151 | **You need** | Worn armor, full bags, no ammunition: said on the globe, with the nearest who can help |
| 152 | **Something new to learn** | Your trainer has something for your level, and where |
| 153 | **Dead** | The way to your body, where you can be raised, and what waits there |
| 154 | **Graveyards** | Where you would come to if you fell here |
| 155 | **Who sells it** | Food, water, arrows, reagents for your class: the nearest |
| 156 | **Worth the walk** | A nearer town for all of it at once |
| 157 | **Your rested state** | Inns near, and how rested you are |
| 158 | **Your standing** | What a town's people think of you, on its page |
| 159 | **Before you leave town** | One short list, gone when nothing is on it |
| 160 | **Review** | The ten as one thing |

### G. Getting there

Every way, compared.

| Cycle | Name | What it is for |
|---|---|---|
| 161 | **The quickest way** | On foot, flying, by ship, by hearthstone: one answer, with its steps and its time |
| 162 | **From there to there** | Between any two places, not only from where you stand |
| 163 | **What it costs** | Fares, and whether you have them |
| 164 | **Flight points worth finding** | Which missing one would save you most |
| 165 | **Through danger** | A way that passes ground above your level says so |
| 166 | **By its steps** | The way drawn on the globe step by step, the next one lit |
| 167 | **How long now** | The time left, as you go |
| 168 | **When you are there** | It is said, and the next thing is offered |
| 169 | **Meet in the middle** | For a group: where all of you can be soonest |
| 170 | **Review** | The ten as one thing |

### H. Days

What is going on, and when.

| Cycle | Name | What it is for |
|---|---|---|
| 171 | **Today in the world** | Holidays, fairs and contests, with where they are |
| 172 | **Coming up** | The next days of the same |
| 173 | **Starts over** | When dungeons, raids and daily things are new again |
| 174 | **The fair** | Where the Darkmoon Faire is and how to get there |
| 175 | **World bosses** | Where the great ones stand |
| 176 | **The sun** | Dawn and dusk, and how long until |
| 177 | **What the weather does** | Where it rains and how long that usually lasts |
| 178 | **Yesterday** | A day's journey on the globe: where you went, what you did |
| 179 | **Milestones** | What you did first, and where |
| 180 | **Review** | The ten as one thing |

### I. Looks

The globe as a thing one likes to look at.

| Cycle | Name | What it is for |
|---|---|---|
| 181 | **A second look at everything** | Pictures of every view; the worst five things found |
| 182 | **The worst** | Mended |
| 183 | **The second** | Mended |
| 184 | **The third** | Mended |
| 185 | **The fourth** | Mended |
| 186 | **The fifth** | Mended |
| 187 | **Hills and woods** | What kind of land it is, seen from a zone's height |
| 188 | **Signs of one hand** | Every mark drawn in one manner and weight |
| 189 | **The pages** | Lists and cards set like a book's |
| 190 | **Review** | The ten as one thing |

### J. Finish

Less, lighter, clear.

| Cycle | Name | What it is for |
|---|---|---|
| 191 | **What is used** | Settings and menus folded where they have grown |
| 192 | **The first minute again** | A new player finds the new things |
| 193 | **By the gamepad** | Everything new by pad and keys |
| 194 | **Read aloud** | Everything new spoken |
| 195 | **Lighter** | Time and memory measured and cut |
| 196 | **Slow machines** | Nothing stalls: work is spread |
| 197 | **When it is not there** | Without QuestieDB, without Routes: what is left is whole |
| 198 | **Reviewed by others** | Readers on the whole of it |
| 199 | **Mended** | What they find |
| 200 | **The end** | Documents, costs, what to look at first |

## Status

| Cycle | State | What it does now | Commit |
|---|---|---|---|
| 101 | done | QuestieDB is asked through `GetLibQuestieDB`, as its authors now want it, by the base, Routes and the globe; an older copy is still asked the old way. The checks ask the real database, with every zone where the game has it | `f6af241` |
| 102 | done | Find A Place finds any creature by three letters of its name: its levels, elite or rare, its trade, and the nearest of them or the zone it is in | `e8d2a93` |
| 103 | done | Find A Place finds any item, and its page lists every way to have it, the nearest first: who sells it, what it is gathered from, who drops it and how often, which quest gives it, what it is inside of. On the way: Skyborne characters were shown almost no quests to pick up; they are now | `78f261c` |
| 104 | done | Find A Place finds whatever stands there by its name: anvils, forges, mailboxes, meeting stones, veins, herbs, chests. Its page tells the nearest and every zone it is in, with how many places; a zone pressed shows all of them there | `1e2d98f` |
| 105 | done | A creature looked up has a page: its trade, levels and what it is to you (too strong, attacks only when attacked, on your side), the nearest, every zone it is in, which of your quests want it and the quests it gives. With a creature targeted, Find A Place offers it before anything is typed | `4c6ef70` |
| 106 | done | The page of an item begins with what it is: its picture, its kind, the level it needs (red while you are below it), how many you have with the bank's, and your quests that ask for it | `a7b7f96` |
| 107 | done | Show Them All on a page marks every place of a creature, a vein, a herb or a chest on the land at once, with the nearest ringed; of an item, the places of what it is had from. They stay until put away, and What Is Here tells of them | `ed2a788` |
| 108 | done | An item is looked up from your bags: dropped on the globe or on Find A Place's line, or Shift-clicked while that line is open. It goes back to its bag and its page opens | `2b2ab69` |
| 109 | done | What is found is in order of how close its name is, whatever it is, and the list goes on past its last row with Down or the mouse wheel (up to sixty). Creatures and chests in dungeons and raids are found too: Edwin VanCleef is in The Deadmines, and what he drops says so | `d455a6b` |
| 110 | done | Group A looked over. The find list is wider and its rows keep to one line (long ones wrapped into the next); it says Looking For More while the names are first read; your own side's people no longer have their level in red. A letter typed costs less than an eighth of a second here in the slowest case | `3be4926` |
| 111 | done | What Is Here leads to Who Lives Here: the creatures of the zone that are for your level, each with its levels, and a line each for the one of a kind, the rare, the too strong, those for more than one and those no match for you. Each opens its page, and its page leads back | `0290484` |
| 112 | done | Zones Colored By Level goes on into the zone: once one fills the picture, each stretch of its ground is tinted by the creatures that live there, with their level on it (15+ where they are elite), in smaller stretches the closer you are. Who Lives Here has a line for it | `bc42371` |
| 113 | done | The rare creatures of a zone (and its elite ones) can all be marked on the land at once, each place with the name, the level and the kind of who haunts it; a place pressed opens the creature's page | `0fc6b58` |
| 114 | done | Rare creatures this character has met or slain are noted, with the day and how often: ticked off in the list of a zone's rares and told on their page | `5db88fc` |
| 115 | done | Where They Are, in For More Than One, lists a zone's elite ground by the names of its places, with who is there | `0ca34df` |
| 116 | done | Where To Fight, in Who Lives Here, lists the ground with most creatures of your level near together and few too strong, the best for the way there first | `e1c83d0` |
| 117 | done | Towns of the other side have their sign on the map in place of the dot, and say when pointed at and on their page that their people will attack you | `1b25aa5` |
| 118 | done | Around You, in What Is Here, lists the creatures within sight of you, the nearest first; its line says how many are too strong for you | `eeb8717` |
| 119 | done | The card of a spot of ground says who lives there, with their levels, and when they are too strong for you | `4945806` |
| 120 | done | The ten as one thing: names of places step aside for the levels written on the land; the land costs next to nothing while you look (0.3 ms a frame turning about) | `68dde07` |
| 121 | done | Herb And Ore Nodes no longer needs Routes: with QuestieDB, close in, it marks the veins and herbs of your own trades that you can gather and still learn by, each with the game's own picture | `0bd479c` |
| 122 | done | The page of a vein or a herb says whether you can gather it, in words and in the color your skill gives it: Asks for 125: you have 74 | `917069e` |
| 123 | done | What Grows Here, in What Is Here, lists a zone's ore, herbs, schools of fish, chests and locked boxes, each with its skill in the color yours gives it; a trade that is not yours is behind a line | `47f1d6b` |
| 124 | done | Your Trades, in What Grows Here: each trade with its skill; a page for each lists the zones that suit it best, with how much of what is there, those near you and for your side first | `3449258` |
| 125 | done | For one who fishes, What Grows Here tells what the water asks for so that nothing gets away, lists the schools, and the page of Fishing has the waters for your skill | `00888b2` |
| 126 | done | A zone's chests and locked boxes are listed, and Show All marks them on the land at once, each by its name | `2f39654` |
| 127 | done | Each trade's page says from what skill on you can learn more, and the three nearest who teach that step; for cooking, fishing and first aid the book and the quest they are learned by | `ac97e18` |
| 128 | done | A Round Of Them puts the ten nearest you can gather and learn by into My Route, each from the last the nearest, and Undo takes them out again | `028ca9c` |
| 129 | done | For one who skins, Leather lists the beasts of a zone with the skill each asks for in the color yours gives it, and the page of Skinning says up to what level you can skin and where such beasts are | `fd0225a` |
| 130 | done | The ten as one thing: every one of these lists is found by name in Find A Place (herbs, rares, mining, leather ...), for the zone in view; without QuestieDB none of them is there | `9a43cb1` |
| 131 | done | Every card of a place has Keep This Place: it takes a name, lies on the globe and its flat maps as a flag, for all your characters, and Undo takes it back | `9a21084` |
| 132 | done | Its card's Change gives it another name or one of eight signs (a chest, danger, a bed ...), or takes it off; each can be taken back, and the card that is open follows | `2e5e1aa` |
| 133 | done | Your Places, a list by zone with the nearest first and how far each is; from Go To, and by name in Find A Place | `40925c0` |
| 134 | done | /globe 45.2 61.3, /globe The Barrens 45.2 61.3 The Cave, and the same after /way where no other addon has it; Find A Place takes the numbers too | `2ce2253` |
| 135 | done | Share on any card: Send It To Your Group lays it on the globes of those who have one, with your name, until they keep it or leave; Link It In Chat now writes the name, zone and numbers with the game's link | `89c7a63` |
| 136 | done | Your Places as lines of text in a window, selected, to copy out; others' lines put in there are taken in together, without those you have, with one Undo | `52d9e1e` |
| 137 | done | Your places are in What Is Here of their zone (two by name, more as one line that opens the list), in Find A Place, and go into My Route from their card | `ab05b63` |
| 138 | done | Tell Me When I Am Near, in a place's Change menu: called out once with a soft sound as you come within 80 yards, the globe closed too, and again only after you have been 200 yards away | `3d31988` |
| 139 | done | More than fourteen places are listed by zone with their number, each zone with a page and Take All Off (with Undo); with more than forty they make room for other marks; Your Places in the Show menu hides them all | `7863fa3` |
| 140 | done | The ten as one thing: What The Marks Mean names them, a place is kept by gamepad under the name it has in three presses, and the lists stay quick with five hundred of them | `72d8b12` |
| 141 | done | Every quest has a page, yours or not: who gives and takes it, what it asks, what must come first, what it leads to and how long the chain goes on; found by name in Find A Place, and What It Leads To stands on the quest log's page as well | `092beb6` |
| 142 | done | What Is Here's line of a zone's quests opens a list of them: those to pick up now with the nearest first, each shown at its giver with its page; those for later on a page of their own with the level or the quest each waits for | `ad0f106` |
| 143 | done | In a zone's list, what opens with your next two levels and after the quests you have; Quests That Open Soon in Find A Place has the same for the whole world, the nearest first | `951543e` |
| 144 | done | Worth A Detour: the places on your continent where three or more quests for you start together, by the experience they give for the time they take with the way there counted; each shown with its quests | `abdee87` |
| 145 | done | A zone's list says how many of its quests for your race and class are done; Zones By Quests Done lists the zones you have begun, the one nearest to done first, with how many are left | `664cda7` |
| 146 | done | Quests Of Your Class in Find A Place: those only your class has, yours now, to be had, for later with what each waits for, and done | `c0d9110` |
| 147 | done | Quests for more than one player stand under For A Group in a zone's list, each with the dungeon it is for, and a quest's page says for a group or in which dungeon | `32a92a6` |
| 148 | done | A quest's page says what it gives before you take it: experience, and its items with their pictures, those you can use first, with the item level beside that of what you wear | `7668d37` |
| 149 | done | In One Round puts your quests of the zone and those to pick up beside the way into My Route, each next to the one before; a quest you have not taken can be added to My Route from its page, and becomes yours there when you take it | `42b7cda` |
| 150 | done | Review of 141 to 149: a tick of our own for what is done (several lists asked for a picture that was not there); open land is no longer named as a place worth a detour; every page found by name, lit for the gamepad, and under 60 ms in the stand-in | `4cc21bf` |
| 151 | done | You Need, over What Is Here: worn armor (the weakest piece at 35% or less), full bags (two places or fewer), and for a hunter arrows or bullets under 200, each with the nearest who can help; gone once seen to. Typing repair finds those who repair by what they do, not by what they are called | `02f144b` |
| 152 | done | New things to learn: what your class trainer had for later levels is remembered when you look at the list, and at the level that opens some of it You Need says how many, with the nearest trainer of your class who teaches that far; before the first visit every second level says your trainer may have something | `38541b6` |
| 153 | done | Dead: over What Is Here stands how far your body is and how long a ghost takes there, who is around it and how many of them are too strong, and where you come to with the run back; the gold ring and the edge arrow lead to your body before anything else | `1742c12` |
| 154 | done | Where you would come to if you fell: under Around You, and on the card of any open ground with foes, with the run back; Graveyards in Find A Place lists all of your continent, the nearest first | `e0baddc` |
| 155 | done | Who Sells It in Find A Place: food, water, arrows and bullets, your class's reagents and a bag, each for your level with the nearest who has it; a reagent you have carried before and have none of any more is said under You Need | `4027fc2` |
| 156 | done | Where you need two things or more and the nearest who help stand in different places, All Of It In a town within 2,500 yards that has someone for each, with who they are in its tooltip | `df8f8e3` |
| 157 | done | Where To Rest in Find A Place: how much of a level your rest doubles, whether you are resting, and the five nearest inns with their towns | `3cacae1` |
| 158 | done | A town's page says your standing with its people and how far to the next, by whose people most who work there are | `43aa1ef` |
| 159 | done | Before You Leave Town: in a town or a city the list says what you need sooner (armor under 80%, eight free places or fewer), with the mail that waits, its flight point if it is not yours yet, and how many quests there are to pick up there; gone when nothing is on it | `e9cdf23` |
| 160 | done | Review of 151 to 159: what you need takes none of the room of the zone's own lines and stands apart from them under In The Barrens; the zone's list holds 20 lines and scrolls; dungeons in it have their door | `9e413e6` |
| 161 | done | The quickest way: on foot or riding, by the flights you have, by ship, zeppelin or tram, and by hearthstone, weighed against each other over the whole world; the card of a place says it in a line (another continent's too), and The Way There lists its steps with the time of each; where the hearthstone is in it, also how long it is without | `d38301e` |
| 162 | done | From there to there: two places typed in Find A Place with to between them, or Begin Somewhere Else on the page of a way, which asks for the name; The Other Way Round, and From Where You Are | `fac4e67` |
| 163 | done | What it costs: what each flight asks is kept as you stand at its flight master, and the page of a way says the sum beside the time (more than, where a price is not known yet), each price when a flight is pointed at, and that you have too little | `2431689` |
| 164 | done | Flight points worth finding: a list of those of the continent that are not yours yet, those in lands of your level first and the nearest first, the stronger lands under a heading, each with its levels; all of the first into My Route in walking order | `0be25c5` |
| 165 | done | Through danger: the steps on foot say, in red, the lands above your level, the other side's own lands and its towns they pass close by; the card says the first of them where straight there is the quickest way | `2bb51df` |
| 166 | done | By its steps: Add Its Steps To My Route puts each place where the way changes into My Route, named by what is done there (Fly to Thunder Bluff), and the place itself after them; Undo takes them out together | `f4fd257` |
| 167 | done | How long now: under the ring of where you go next, and at the arrow when it is out of the picture, how long it takes by the quickest way stands beside how far it is, over the sea too; it is asked again every three seconds and gets less as you go | `0acff09` |
| 168 | done | When you are there: a pin set for a place by name carries that name on the globe and as what is next, and once it has led you there (25 yards) it goes by itself, which is said and can be taken back; pins of the bare map and those set where you stand stay | `95228a8` |
| 169 | done | Meet In The Middle (the Group menu and Find A Place): the eight towns your party is soonest at, by the time of whoever takes longest, with each one's own time when pointed at; who the game does not place is named; the other side's towns are left out | `1af26d9` |
| 170 | done | Review of 161 to 169: the card's times agree (a walk is taken as straight everywhere), a way that saves less than a tenth is not offered; docks are named as docks; Meet In The Middle offers towns with a flight point or an inn of your side and no keeps; a check finds two functions given one name | `ef2df09` |
| 171 | done | Today In The World (Find A Place): the holidays of today by the game's own calendar, each with how long it goes on and a page of its own: where it is held, and its quests that are yours to do now, the nearest first; What Is Here names the holiday in the zone you are in | `369ad63` |
| 172 | done | Coming up: under today's holidays those of the next thirty days, each once, with the weekday and in how many days, over the end of a month or a year | `e42e4e4` |
| 173 | done | Starts Over: the dungeons and raids you are saved to, with how many bosses have fallen and when each is new again, the soonest first, a press opens its map; at level 60 also when the day's quests and the week of the raids begin anew | `c2fbfe1` |
| 174 | done | The fair: the page of the Darkmoon Faire says both camps it may stand in, Mulgore and Elwynn Forest, the one on your continent first, with how far; a press goes there, and its card says the quickest way | `14200a9` |
| 175 | done | World Bosses (Find A Place, and the page of the days from level 50): the six of the open lands with level, zone and the nearest of the places each may be at, the nearest first; those you slew are ticked, with the day | `dd2eab3` |
| 176 | done | The sun: the page of the days says whether it is day or night and how long until it turns, from the dawn and dusk the globe has seen itself; before that only which it is | `2c066c1` |
| 177 | done | What the weather does: the page of the days lists the zones with weather as you or your guild saw it in the last half hour, yours first; how long a kind of weather lasts is learned where you see it begin and end, and where you are it then says how long it goes on still | `0989095` |
| 178 | done | Your Last Days (Find A Place): for the last seven days you played, the zones you were in, the quests you handed in, levels, deaths and dungeons, each to its page; and while a day is open the way you went lies on the globe as a dotted red line | `f8df032` |
| 179 | done | Milestones (Find A Place, and below Your Last Days): every tenth level, the first steps on each continent, the first ride, flight, dungeon, raid, rare slain and death of this character, with the day, each to the place where it was | `62a2d52` |
| 180 | done | The days as one thing: the sun and the weather stand together as The Sky, the fair's page counts the prizes for tickets instead of listing twenty of them, hours lose their .0, the milestones have a way back, a boss of one place says when you slew it | `aca113a` |
| 181 | done | A second look at every view, in pictures: the five worst named for the next five cycles: names written over their own sign; names and pointers hidden by the scroll, the scale and the panels; the thick golden bar beside long lists; the next step's words across its area's outline; ship lines louder than the map | `fa8d917` |
| 182 | done | A place's name no longer lies across its own sign: it stands over or under a mine's, a cave's or a lift's picture, and as many names are written as before | `ace83bc` |
| 183 | done | Nothing is written under the scroll, the scale or an open panel any more: names find another place, and an arrow at the edge that would stand behind one moves beside it, its words with it | `a628cd4` |
| 184 | done | The bar beside a long list is half as wide and a quieter gold, so the list is read and not its bar; under the pointer it is as broad and bright as before, and it is as easy to hit | `ac570fc` |
| 185 | done | The words of your next step stand clear of its quest area's outline: over it, under it or further off, whichever side is freest, still close to its ring | `f54e7c9` |
| 186 | done | The ships' and zeppelins' courses are quieter: their dashes stand further apart, under half of the way is ink, and each dash is as plain against the sea as the contrast check asks | `9fd928b` |
| 187 | done | Each zone's kind of land in plain words (dry savanna, swamp, snow and mountains): in its line of Find A Place and in the tips of the zones for your level; and a zone is found by it, desert or snow typed gives those zones, the ones for your level first | `5434d8a` |
| 188 | done | Signs of one hand: all 42 were laid side by side and are of one ink and weight; what stood out were signs borrowed for lines of the new pages, so five were drawn for them in the same hand: sun, moon, star, cloud and clock | `02da469` |
| 189 | done | Lists are set like a book's table of chapters: a faint line leads from a line's words to what stands at its right, where the two are far apart, so the eye keeps its line; headings and short gaps have none | `961ad9b` |
| 190 | done | The looks as one thing: an open list is laid anew the moment Text Size or Bolder Text changes (its words lay over each other until the next look before), and when a panel comes, goes or grows the map is drawn once more so that its names keep clear of it | `e8b8bd1` |
| 191 | done | All Pages, one line in Go To: every list the globe has, by what it is about (quests, creatures and things, on the road, you, the world), so none has to be known by its name; the menus and settings themselves were counted and have not grown in this run | `e685c8b` |
| 192 | done | What Is New: somebody who had the globe before is told once, in one line, that it can do more, and has the page first in Tools until it was opened (Find A Place has it after that); a newcomer gets How To Use The Globe as before, with one line more: Go To finds any place or quest | `c54acca` |
| 193 | done | Back goes back: a page opened from another page returns to it, with the line lit there that was pressed, by the gamepad's second button, by Backspace and by the left direction; a page with no line of its own that leads back is given one, Back To All Pages, for the mouse too. All of the new pages were opened and left again by gamepad and by keys | `ab5e9cc` |
| 194 | done | Read To Me reads pages whole: headings and lines that only tell something (levels, how many of it you have, a holiday's days, a day's story) cannot be lit, and so were never spoken; now they are read on the way down to the next line, once, and a page with nothing to press is read as it opens | `75b79c5` |
| 195 | done | Measured against 1.16.0 with the real QuestieDB: a drawing costs the same (632 against 629 thousand steps), a still frame the same (28.4 against 28.1), and the globe itself keeps 0.4 MB more; the rest is what QuestieDB lays out as it is asked. Cut: the house a vendor stands in is looked for among those near, not all of a continent's (the worst moment of a search from five drawings' worth to two), items are asked for no more than is needed, and the quest chains of other classes are not read | `8116405` |
| 196 | done | Nothing stalls: what a page needs that takes long (who sells what, what grows where, the quests of your class, who teaches a trade) is read a part each frame, and the page says so until it is there. Of all pages none costs a frame more than three drawings when it opens. Closing the globe in the middle of it puts it off, no more | `470bbe9` |
| 197 | done | Tried without QuestieDB, without Routes, and without either: every page offered opens and has something to say. Where a search finds nothing it says so, and that QuestieDB would add creatures and items where it is not installed; All Pages ends with the same hint | `cacf3e4` |
| 198 | done | Three readers who had not built it went through the run: two through the code, one as a player. The two found twenty faults, each tried and mended: the wait for a ship was told too long, quests of trades you have not learned stood under To Pick Up Now, zones with quests that close each other could never be finished, a ghost was told the time by hearthstone, the open sea counted as a town, What Is Here stopped without QuestieDB when two things were needed, and smaller ones. What the player found is 199 | `71413b2` |
| 199 | done | What the third reader found as a player. What is looked up is shown with the land round it and you in it where you are near (it was shown so close that nothing could be known again); Show Them All goes out to where they are; the card lies clear of the page it came with, in a small window and with large text too; levels on the land read L16, so that they are not taken for the stops of your route; the next place shows its name alone where there is no room, and is never cut off at the edge; the lists say Named Creatures, Elite, lets you be; makers' own names for things are left out of Find A Place | `5d0e558` |
| 200 | done | One sitting from login to logout uses everything of the run once in a check; the version, the list of changes and the documents agree; what to look at first in the game is a list of ten minutes at the head of 1.17.0 in `GLOBE-TEST.md` | (cycle 200) |

## Choices taken

- **101.** Contract 5 is asked for, not the newest (8): nothing of ours needs more, and every release from now on answers it.
- **103.** What a smith, tailor or cook makes is not on an item's page: QuestieDB does not tell it. Where more than a hundred creatures drop a thing and nobody knows how often, the page says Now And Then Dropped By.
- **104.** An anvil, a mailbox or a vein is one entry however many there are: its page has the zones.
- **107.** One thing is shown at a time: two kinds of dots would need a key to tell them apart.
- **111.** People of your own side and animals of level 1 that only hop about are left out of Who Lives Here: a town's page tells of its people.
- **112.** No new setting: it is the same question as Zones Colored By Level, answered closer.
- **121.** What teaches you nothing more is left off the land: with it the Barrens have some three hundred marks. It is in the list, and each kind can be shown from its page.
- **125.** The numbers are those of the game's first days. If Forever has changed them this is where it shows.
- **127.** The steps (50, 125 and 200) are the old ones. No level they ask for is told: Forever may have its own.
- **131.** The mark is put down from the card and not from a menu of its own: the press that opens the card is the one everybody makes already. On the maps of dungeons the older marks of cycle 60 stay as they are.
- **134.** /way is taken only at login and only where no addon has it: it is what people paste to each other, and the globe is one more addon that understands it.
- **136.** A line of text and not a code: it can be read, mended by hand, and used by those who do not have the globe. A player with a gamepad in hand is not offered it, since letters are copied and put in with a keyboard.
- **138.** The rule that nothing runs while the globe is closed is kept for everybody who does not ask for this. It is off for every place until asked for, a place marked Danger too.
- **141.** A chain that branches is counted as a whole; the last quest is named only where there is one last quest.
- **142.** The line in What Is Here opened the window of Routes (Thread) before, where that addon is installed. It opens the globe's own list now, for everybody and by gamepad too; Routes' window is a line at its foot, and Shift-click on a zone opens it as ever.
- **144.** Group quests are not counted toward a detour: whoever goes there alone cannot do them.
- **148.** Item levels are put side by side and nothing is called better: what is better for you is yours to say.
- **151.** It is in What Is Here only: no mark, no sound and no message of its own, for the game itself already warns of broken armor.
- **152.** No list of spells by level is built in: what is said comes from the trainer's own list, so it is right for this game's changed classes too.
- **154.** The game decides by zone which graveyard is yours and does not tell before you die, so the nearest is named and its tooltip says that.
- **155.** A reagent is asked for only once you have carried it: a mage who never ports is not told to buy runes.
- **159.** Quests to hand in are not on it: they stand by name right under it, in the zone's own lines.
- **161.** One new button on the card, The Way There, and only where the quickest way is more than going straight.
- **161.** The times are for comparing ways; the line Routes (Thread) draws over real roads stays the one to follow.
- **165.** It warns and leaves the way as it is: a road often goes round what the straight line crosses.
- **168.** Only pins the globe itself set for a named place are put away on arriving.
- **169.** In a raid it is your own party.
- **171.** No new button: a line in What Is Here only while there is a holiday.
- **173.** Below level 60 the day and the week are left out: nothing of theirs is open to you yet.
- **174.** Both camps are named rather than one guessed.
- **175.** Nothing says whether one is alive: the game does not tell it.
- **178.** Noted always, since it is small and only for you; shown only when asked for.
- **179.** A character already at a high level begins its firsts from now: the line at the end says since when.
- **187.** Words and not pictures for the land: the relief is drawn already, and the map stays calm.
- **198.** Times of departure kept by older versions are thrown away once, since half of them were reckoned wrong. They come back the next time you see a ship leave.
- **199.** The list of a quest's page keeps the order it had; the reader would have had Take Me There first everywhere.

## End

All 100 cycles are done: 100 changes, one commit each. One setting was added, Your Places in the Show menu (139), and saved choices are kept. Every check passes outside the game. **Nothing of it has been seen in the game yet**: `GLOBE-TEST.md` says under 1.17.0 what to look at, beginning with ten minutes. The next run begins only after that.

What it costs, against 1.16.0, in the stand-in: a frame while the globe moves 1% more steps, one at rest 2% more, and while it is shut only the notes it takes when the game tells of something, the walked way of Your Last Days, and the places you asked to be told of.

What only the game can tell:

- Whether this client keeps arrows where it did (Needs.lua asks the old place for them).
- Whether the fishing skills by zone and the steps of the trades (50, 125, 200) are still the old ones.
- Which camp the fair stands in this month: both are named.
- How long a letter typed takes on a slow machine: here it is under an eighth of a second at worst.
