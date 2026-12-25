# Globe (Thread): the table

A blueprint for what the globe sits on. Written 2026-12-11, after the feedback on Globe 1.5.0: the globe itself is liked and looks finished; the wooden background and the game's default buttons round it do not. The aim is a set piece: the globe on a mat on a cartographer's table, with scenery round it that moves, tells you things and can be played with, as the boards of a card game are dressed at their corners.

T1 to T5 are built (see **Milestones**); the rest is not. After T4 you asked for the things to be scenes in the corners of a board: see **The board: scenes in its corners**, built as T5, which takes the place of what **The things on the table** says about where the things lie. The image prompts are in `art/PROMPTS.md` under **Globe (Thread): the table**.

## What is wrong now

Read from the screenshot of 1.5.0 in full screen, and from `Photo.lua` and `Globe.lua`:

1. **The wood is a tile.** `wood.blp` is 512 pixels and repeats about four times across a 1080p screen and twice down (`Photo.lua` `Desk`). The repeat shows, the light on it is even, and nothing says it is a table: no edge, no light falling on it, nothing lying on it that casts a shadow.
2. **The globe floats.** The ring throws no shadow and there is nothing under it. It is a picture in front of a pattern.
3. **Three things, alone.** The letter, the dividers and the quill are 96 to 110 points each, one in each of three corners, with no shadow and nothing near them. They read as icons, not as things on a desk.
4. **The game's own buttons.** Go To, Route, Show, Quest Log, World Map, Window, Tools and Where I Am are the game's red buttons (`UIPanelButtonTemplate`); the close button, the quest log's scroll bar and the size grip are the game's too. The quest log is a dark see-through box (`QuestLog.lua`). The line of drawing numbers at the foot looks like a debug line, because it is one.
5. **A window has no table at all.** Out of full screen the background is a flat near-black (`back:SetColorTexture`), with no frame round the window.

## The idea

**You are leaning over a cartographer's table.** In the middle lies a square mat of dark blue cloth with a woven gold border, and on it the globe in its golden ring. Left and right of the mat, the table holds the cartographer's things:

- **Tools**: a thing that does what a button does. The dividers measure, the spyglass finds, the thread sets your route.
- **Tell-tales**: a thing that shows something about your game without being asked. The candle is lit when it is night where you are; the storm glass clouds over when it rains on you; a sealed letter lies ready for each quest you can hand in.
- **Toys**: a thing that only answers when you click it. The hourglass turns over, the ink blots.

One light falls on all of it from the upper left: a window by day, the candle by night. Everything casts its shadow to the lower right, the ring included.

### The rules it is built by

1. **The globe is the brightest and liveliest thing in the picture.** The table is dark and quiet (no brighter than about a third of white, the mat less), nothing on it is more saturated than the globe's ring, and nothing moves more than a candle flame.
2. **One light, from the upper left.** It is the light the globe's own art already has (the ring, the dial, the clouds' shadows). **Shadows are made by our tool**, never by the image generator: so they all fall the same way, and the pictures can still be cut from magenta.
3. **Every thing earns its place**: tool, tell-tale or toy. Nothing is there only to fill a gap.
4. **A thing on the table is never the only way.** Every action stays in the menus, has its key, and works with a gamepad. The table is a shortcut and a pleasure, not the controls.
5. **The table lays itself out by the room there is.** Full screen, ultrawide, a small window, the quest log open: it puts down what fits, most useful first, and never lets a thing touch the ring or a panel.
6. **It costs no frames while the globe turns.** Turning already takes about 20 ms of a frame (measured 2026-12-05). The table adds static pictures, animations the game runs itself, and one slow tick. Budget: under 0.3 ms a frame, shown in the drawing numbers as `table`.
7. **Everything has its setting**, and Reduce Motion stills all of it.
8. **Plain words.** A thing's tooltip is the standard name of what it does (Quest Log, Measure, Find), then one line of what it shows now.

### The camera

**From above, as if leaning over the table**: the table top and the mat are seen flat from straight above; things that stand (the candlestick, the hourglass) are drawn from a high angle, so their top and a little of their front show. This is how painted game boards are seen.

Why not the slanted view of the example picture (a table receding toward a dark room):

| | From above | Slanted |
|---|---|---|
| A window of any shape | The table is pieces laid out by the room: works at any size | One fixed picture with one horizon: right at one shape only |
| The globe | A ball looks the same from above; the ring with its four points reads as the horizon ring a table globe lies in | The ring would have to be drawn in perspective, and the globe's drawing with it |
| Things you click | Sit where they are drawn | Far things are small and hard to hit |
| The quest log beside it | A sheet lying on the table | A panel standing in front of a 3D scene |

The slanted view's depth is won back by the shadows, the light pool, the things standing up from the table, and (later, optional) the table shifting a little against the globe as the pointer moves.

## The scene, layer by layer

From the bottom up. "Under" and "over" are two new frames: under the globe's picture (no mouse), and over it (the things you can click).

| # | Layer | What it is | Laid out by | Moves |
|---|---|---|---|---|
| 1 | **Table** | One painting of the bare table top, 2:1, covering the window (scaled to cover, cut at the sides or top and bottom). Not a tile | the window | no |
| 2 | **Light on the table** | By day a slanted patch of window light with the shadow of its leading; by night the candle's warm pool. Added light, tool-drawn | window's upper left; the candle | flickers; fades over at dusk and dawn |
| 3 | **Mat** | The square cloth mat, with its own soft shadow on the table | the globe's middle, the ring's size | no |
| 4 | **Ring's shadow** | A soft dark ring-shape on the mat, slid to the lower right, and a faint warm glow under the ball | the ring | sways a point or two with the candle |
| 5 | **Flat things** | Letters, the folded map, the thread's loose end: things with almost no height | their slots | on click |
| 6 | **The globe and its ring** | As now | as now | as now |
| 7 | **Standing things** | Candlestick, hourglass, storm glass, books; each with a longer shadow | their slots | idle motion, on click |
| 8 | **Air** | Dust in the light, smoke from a snuffed candle, steam from the mug | the light; their things | drifts |
| 9 | **Shade** | The darkened corners that are there now (`light.blp`), and winter's frost | the window | as now |
| 10 | **Fittings** | The brass bar and its buttons, the plates, the quest log's folio, the window's frame | the window | on hover and press |

### How it is laid out

- **The globe gets a little smaller.** Zoomed right out, the ring used to fill the picture's height to within 8 points. With the table on, it takes at most **88% of the window's height**, which leaves the mat room above and below. The picture itself stays where it is, under the bar: the table and mat are laid on the whole window behind it, so nothing is lost by that. In full screen the globe is about 5% smaller than before; in a window of the usual size nothing changes.
- **The mat** is a square, 1.07 times what the ring's picture reaches from point to point, centred under the ring. It nearly fills the window's height, so on a wide screen the table shows as a **wing** at each side.
- **The wings** hold the things. On a 1920 x 1080 screen each wing is about 420 points wide; with the quest log open the globe moves left and each is about 290. Each wing has two staggered columns of **slots**; a slot has a place (counted from the window's corner, so the corners stay dressed as the window grows), a size, and a small turn so nothing lies square to the table's edge.
- **By rank.** Things are put down in rank order (tools first, then tell-tales, then toys) while there is room: a slot is used only if its box, with a margin, is clear of the ring, the mat's border, the quest log, the legend and the other panels. A wing narrower than 150 points holds nothing: the mat's cloth reaches the window's edge and the table is the mat alone.
- **Scale.** Things are sized by the window's height against 1080 points, between 0.7 and 1.3 times.
- **A window too narrow for wings** (nearly square, or tall): the mat is as wide as the picture and the table shows above and below instead, with the candle's light and no things.

### Leaning in

Zooming in from the whole globe, between 1.05 and 1.6 times its smallest size:

- the things slide away from the globe toward the window's edges and fade out, as they leave your sight when you lean in
- the table and mat grow a little about the globe's middle (15%) and darken
- past that, both frames are hidden and cost nothing; the bar stays

Zooming out, they come back the same way. This replaces today's hard switch at 1.3 times.

## The things on the table

Sizes are in points on a 1080-point-high screen. **Kind**: tool, tell-tale (T-T), toy. Things marked *later* come in the last milestone.

### Left wing: where to go

| Thing | Kind | Click | What it shows by itself | Idle | Size |
|---|---|---|---|---|---|
| **Candlestick** (upper left, the light's source) | T-T, tool | Snuff or light it: Candlelight off or on | Lit when it is night for your character (`ns.DayTime`); its colour follows the season (the tints `Effects.lua` has); the candle is shorter the longer you have played today (the candle is a picture of its own, cut shorter from below) | Flame; wax | 190 |
| **Atlas** (a thick closed book, a ribbon in it) | tool | The Go To menu | The ribbon's colour is your continent's | none | 170 |
| **Folded map** | tool | The game's World Map | none | none | 150 |
| **Pin tray** (a small tray of map pins and flags) | tool | The Show menu | none | none | 120 |
| **Spool of red thread**, a needle in it | tool, T-T | The Route menu | The thread is drawn out toward the globe while a route is set | none | 100 |
| **Letters** (where the letter is now, lower left) | tool, T-T | Quest Log | One sealed letter lies ready for each quest you can hand in, up to three; tooltip "3 quests complete" | A glint on the seal | 130 |
| **Hearthstone** | tool, T-T | Turn the globe to your inn | Its rune glows when the stone is ready, and is dull while it cools down; tooltip: the inn's place and the time left | A slow pulse when ready | 80 |
| **Pawns** on the mat's lower edge | tool, T-T | Turn the globe to that group member | One small turned pawn for each member of your group, in their class's color | none | 44 each |

### Right wing: the instruments

| Thing | Kind | Click | What it shows by itself | Idle | Size |
|---|---|---|---|---|---|
| **Ledger, quill and inkpot** (where the quill is now, upper right) | tool, T-T | Explorer's Ledger | The quill lies across the open ledger, the ink fresh, when you have discovered a place since you last opened it; else it stands in the pot | The feather sways | 200 |
| **Storm glass** (a sealed glass in a brass cradle) | T-T, tool | The Weather on or off | The weather where you are: clear, clouded for rain, crystals for snow, a brown haze for a sandstorm; fuller the harder it falls | The cloud turns slowly | 110 |
| **Hourglass** | T-T, toy | Turns over and runs for a minute | It turns itself over at dawn and dusk; its tooltip says which comes next, and when | Falling sand | 120 |
| **Mug** | T-T, toy | A sip: it is empty for a while | Full while you have rested experience, empty when you have none; it steams while you rest at an inn or in a city | Steam | 100 |
| **Spyglass** | tool | Find | none | A glint on the lens now and then | 190 |
| **Tool roll** (leather, half unrolled) | tool | The Tools menu | none | none | 170 |
| **Dividers** (where they are now, lower right) | tool, T-T | Measure | Gone from the table while they are on the globe measuring; a faint mark in the dust where they lay | none | 120 |
| **Pocket compass**, its lid open | tool, T-T | Where I Am | Its needle points the way your character faces | The needle trembles | 110 |

### Toys, later

| Thing | Click |
|---|---|
| **Inkpot** (part of the ledger) | The quill dips; now and then a blot lands on the table and dries away (`blot.blp` is there already) |
| **Skull with a candle stub** | Its jaw clacks. Tell-tale: the stub is lit while you are dead |
| **Two dice** | They roll and show a result (only on your screen, nothing is said in chat) |
| **A coin** | It spins and falls on one side |
| **Your character, as a figure on the mat** | A small living model of your character on a wooden base (the game can draw it: the probe showed `ModelScene` works). Click: Where I Am. To be tried before it is promised |
| **Rare sights** | A moth round the candle at night; a drip of wax; frost on the storm glass in winter |

### How a thing behaves

- **Pointing at it**: it rises 2 points, its shadow slides a point further and softens, a warm rim of light comes up on it, and its tooltip shows. A quiet sound of its own stuff (paper, brass, glass, wood).
- **Pressing it**: it goes down a point; on release its small animation plays (the letter's flap lifts, the spyglass slides out a little, the spool turns) and then the action happens.
- **Its box for the mouse** is smaller than its picture (about 70%), so a near miss still turns the globe. Dragging on the table turns the globe as now.
- **A thing in use is gone from its place** (the dividers), or changed (the open letter), so the table shows what is on.

## The fittings

The buttons stay buttons, with their words; they stop being the game's red ones.

- **The bar.** The row of buttons becomes brass tabs: a flat plate with a fine engraved edge, the word in dark engraved lettering, a glint that crosses it when you point at it, a point lower when pressed. One three-part picture stretched to any width.
- **Close, Window, the size grip**: a round brass knob with a cross, a brass tab, a brass corner piece.
- **The title** "Globe" goes: the cartouche already says where you are.
- **The coordinates** move from loose text onto a small brass plate at the mat's lower edge (`plaque.blp`, which is there already).
- **The quest log** becomes an open leather folio lying on the table at the right: dark leather with a tooled gold border, so the quests' own colors still read on it. The scroll bar is a thin brass rail with a brass thumb. Opened from the letters, it comes in from where the letters lie.
- **The legend, the dock board and the other panels** take the same leather and brass.
- **Menus and tooltips** stay the game's own: they are the standard.
- **A window, out of full screen**, gets a frame: carved dark wood with brass corners, in nine pieces so it fits any size, the title strip part of it.
- **The drawing numbers** are off as it comes (they are a setting already, Show Drawing Numbers).

## Light, movement and sound

### Day and night

Taken from what `Weather.lua` already knows (`ns.DayTime`, `ns.SunHour`).

| | Light | Candle | Table |
|---|---|---|---|
| **Day** | A slanted patch of daylight from the upper left, crossed by the shadow of a leaded window | Out | A little brighter |
| **Dusk and dawn** | The two fade over in about 20 seconds | Lights itself at dusk with a small flare, goes out at dawn with a wisp of smoke | |
| **Night** | The patch is faint blue moonlight; the candle's pool is warm, its reach flickering | Lit | Darker toward the corners (as the candlelight does now) |

- **Weather where you are**: in rain, the shadows of running drops cross the window's light, and in heavy rain the patch flashes once in a while; in snow, the frost that winter has now; the storm glass shows it too.
- **Seasons and holidays**: the candle's colour as now. Later: a sprig of holly, a small pumpkin, a paper lantern for the holidays `Effects.lua` already knows.

### What moves by itself

- the candle's flame (a strip of frames), its pool of light and the ring's shadow swaying with it
- dust drifting in the light (a dozen specks)
- the quill's feather, the compass needle, the storm glass's cloud, the hourglass's sand, the mug's steam
- a glint, every so often, on brass and on the wax seals

All of it is either an animation the game runs itself once started, or one tick twelve times a second that only steps frames. None of it runs while the things are faded out, and none with Reduce Motion.

### What happens in the game, and what the table does

| In the game | On the table |
|---|---|
| A quest's objectives are done | A sealed letter drops onto the pile |
| A quest is handed in | The top letter is gone; the seal glints |
| A place is discovered | The quill scratches a line in the ledger |
| You gain a level | The candle flares, gold dust rises from the mat |
| You die | The candle gutters low until you live again |
| Night falls, day breaks | The candle lights or goes out, the hourglass turns over |
| The weather changes on you | The storm glass clouds or clears |
| Someone joins or leaves your group | A pawn is set down or taken away |
| A route is set or cleared | The thread is drawn out or wound back |
| Your hearthstone is ready | Its rune lights |
| You enter a fight | The flame shivers once (nothing else: the table keeps out of a fight's way) |

### Opening and closing

With Animate Opening And Closing on, under a second in all: the table fades in (as now), the candle catches, its light spreads, the things settle one after another by a few points, and the globe turns into place (as now). Closing: the candle dims (as now) and the things fade.

### Sound

Under the Map Sounds setting, quiet, from the game's own sounds first: paper for letters and the map, a clink for brass and glass, a scratch for the quill, a soft puff for the candle. A crackle or room tone that plays on and on needs a sound of our own and a way to stop it: left for later, and only with sounds we may ship.

## Keys and gamepad

- Every thing is an ordinary button frame, so the pointer Console Port moves can reach it like the bar's buttons. To be tried in the game with the first things.
- Every action a thing has is already in a menu and has a key or can be bound; the toys are the only things with no key, and they do nothing you need.
- Reduce Motion: no idle movement, no reactions, things change state at once.

## Settings

`Desk In Full Screen` (`globeDesk`) is replaced; whoever had it off keeps the table off.

| Setting | As it comes | What it does |
|---|---|---|
| **Table** | on | The table, the mat and the light under the globe, in full screen and in a window. Off: the plain dark background |
| **Things On The Table** | on | The tools, tell-tales and toys. Off: the table and mat alone |
| **Moving Things** | on | Idle movement and the table's answers to what happens in the game |
| **Brass Buttons** | on | The fittings. Off: the game's own buttons, for those whose UI addon skins them |
| **Depth With The Pointer** (later) | off | The table shifts a few points against the globe as the pointer moves |

## How it is built

### Pictures

One new tool, `tools/globe_table.py`, in the manner of `globe_more.py`: it reads the hand-made pictures from `art/PatchwerkForever_Thread_Globe/globe/table/`, draws a plain stand-in for any that is missing, and writes `Art/Table/*.blp` and `TableArt.lua` (each thing's size, the point it stands on, its shadow's file and slide), so tool and addon agree as `Art.lua` does for the globe.

- **Cutting**: from flat magenta, as `hand_made` does now.
- **Shadows**: made from each thing's outline. A flat thing: its outline slid 3 pixels to the lower right and blurred, baked into the same picture. A standing thing: its outline stretched away from the light by its height, blurred more the further it falls, written as a picture of its own so it can sway with the candle and slide when the thing rises.
- **The ring's shadow** is made from the ring's own picture the same way.
- **Drawn by the tool, not by hand**: the flame's frames (one flame, bent and stretched into sixteen), smoke, steam, dust, the candle's pool, the window's light and its rain. These must loop and match, which image generators do badly.
- **The frame, the tabs and the folio** are cut into their three or nine pieces by the tool.

What it adds to the addon, roughly (it is 26 MB now):

| Pictures | Size |
|---|---|
| Table, 2048 x 1024 | 1.4 MB |
| Mat, 1024 x 1024, and its shadow | 1.5 MB |
| About 18 things, 256 or 512 pixels, and their shadows | 4 MB |
| Light, flame, smoke, dust, rain | 1.5 MB |
| Fittings | 1 MB |
| **Together** | **about 9 MB** |

On a 4K screen the table's painting is stretched to nearly twice its size. It is dark, soft and under the shade, so that should pass; to be looked at.

### Code

Three new files, each using `ns.G` and `ns.GlobeOn` as the others do (Globe.lua's main chunk is at its limit of 200 locals: nothing new goes there but small hooks).

| File | What is in it |
|---|---|
| `Table.lua` | The two frames, the table, mat, light and shadows; the layout (wings, slots, ranks, what is clear of what); leaning in; day and night |
| `Things.lua` | Each thing: its pictures, what a click does, what it shows, its idle movement, its answer to events. One table entry a thing, so adding one is adding an entry |
| `Fittings.lua` | The brass bar, plates, folio and frame, laid over the buttons that exist (their scripts stay where they are) |

What Globe.lua has to offer for it: the ring's size and middle now (`G.Ring` is there), how much of the window's height the whole globe may take (the 88%: `ns.GlobeRoom`, built), and a way for a panel to say where it is so the layout keeps clear of it. The desk part of `Photo.lua` moves into `Table.lua`; photo mode hides the things and keeps the table.

### Checks outside the game

A step in `tools/lua_globe.py` on `ns.TableState()`:

- at five window shapes (1920 x 1080, 2560 x 1080, 1280 x 1024, a 700-point window, the quest log open): no thing overlaps the ring, the mat's border, a panel or another thing; tools are placed before tell-tales before toys
- zoomed in, both frames are hidden; zoomed out, back
- with Reduce Motion, nothing is animating
- each tell-tale follows its stand-in (night, weather, quests complete, group, route, hearthstone)
- `Desk In Full Screen` off carries over to Table off

## To try in the game first

None of these is known for this client; each has a sure way to fall back on.

| # | Question | If not |
|---|---|---|
| 1 | Does a `FlipBook` animation made from Lua work (the kind exists; `TextureCoordTranslation` had no `SetOffset`)? | Step the frames with `SetTexCoord` on the tick |
| 2 | Does `Rotation`, `Translation` and `Scale` animation on a texture run and loop? (`Alpha` set up without error) | Move by hand on the tick, for the few things that move |
| 3 | Does Console Port's pointer reach the things? | Give them a place in the gamepad's own order |
| 4 | Can a sound be played from a file of ours and stopped again? | The game's own sounds only, no room tone |
| 5 | How does the 2048 x 1024 table look stretched over a 4K screen? | Two pictures side by side |
| 6 | Can a `ModelScene` show the character from above on the mat, at rest, cheaply? | No figure; the pawns only |

They go into `/globe probe`, as the earlier ones did.

## The board: scenes in its corners

Asked for on 2026-12-11, after T4: the direction is better, but it should be closer to the boards of Hearthstone, an interactive border with the icons (the things you click) blended into a small scene. It is milestone T5, built, and painted since (see **Milestones**), and it takes the place of how T3 laid the things out.

### What is wrong with the things as they lie

- **Each lies alone.** Eleven cut-out pictures on bare planks, each lit and shadowed by our tool. Nothing joins one to the next, so they read as icons put on a background, not as a place.
- **There is no border.** A board of that game has a plain field in the middle and a thick frame round it; ours has a mat and then the table running out to the window's edge.
- **A board's corners are small places**, each built as one piece (a tower, a stall, a garden), and what you click is a part of the place.

### What it becomes

- **The field** is what there is: the mat, with the globe in its ring. Nothing changes there.
- **The wings are the board's border.** Each side of the mat is a panel of the board (carved dark wood with a thick gold rim along the mat), not bare table. The table's planks show only past the board, on a screen wider than 16:9.
- **A scene in each corner**: a small place on a slab of its own, painted as **one picture with its icons in it**. The icons stand on the scene's ground, overlap its scenery and are lit with it, because one hand painted them in one go. The tool no longer lays an icon down or makes its shadow.
- **The border between a wing's two scenes is kept free**, for the things of the later milestones.

### The four scenes

Left is where to go and what to do there; right is the instruments, as before. The light still comes from the upper left, where the candle is.

| Corner | Scene | Its icons (what each opens) | Moves by itself | Room kept for later |
|---|---|---|---|---|
| Upper left | **The study**: a curved wall of fat books and rolled maps round a reading stand | The atlas on the stand (**Go To**); a big map on a drawing board (**World Map**); the candlestick (the candle) | The flame and its light; the candle burns down | The hearthstone |
| Lower left | **The post**: a courier's cabinet of pigeonholes stuffed with scrolls | A sealed letter leaning on it (**Quest Log**); a spool of red thread on a crate (**Route**); a cork board of pins and a flag (**Show**) | A glint on the seal | The letters for quests you can hand in |
| Upper right | **The lookout**: the top of a small stone tower with a wooden rail | The spyglass on its stand (**Find A Place**); a pocket compass on a barrel (**Where I Am**); the open ledger on a writing slope, with inkpot and quill (**Explorer's Ledger**) | The compass needle; the quill's feather; a glint on the lens | The storm glass |
| Lower right | **The workshop**: an instrument maker's bench with a small vice | The leather tool roll, half unrolled (**Tools**); the dividers stuck in a block (**Measure**) | none | The hourglass, the mug |

### How a scene is made and used

- **One square picture a scene**, on magenta. The slab's outline is the scene's; the tool makes the slab's shadow on the border, and nothing else.
- **Where the icons are**: each icon's outline in the picture, as a few points, in `tools/globe_table.py`. They are set by looking at the painting once it is there (I do that, from the picture; nothing for you to measure). The prompt says where each icon stands, so they change little from one painting to the next.
- **Pointing at an icon**: the tool cuts that icon out of the painting along its outline, with a soft edge, as a picture of its own. Pointed at, the game draws that piece over the painting a twentieth larger and brighter, with a warm rim: the icon swells toward you and lights, the scene stays as it is. **Pressed**, it goes back to its size and darkens. Tooltip, sound, key and gamepad as now.
- **What moves is laid over the painting by the tool**, at spots set along with the outlines: the flame on the wick, the compass needle, a glint, smoke. A part that sways (the feather) cannot be its cut-out turned a little, as first planned: the feather itself stays behind in the painting. The candle stays a picture of its own, stood in the painted candlestick, so it can burn down: the study is painted with an empty candlestick.
- **Each scene gets one or two things that only answer a click**, as that game's corners have (a bell on the post, a weathercock on the lookout). They are the toys of the last milestone, and they are painted into the scene from the start so they need no picture later; until then a click on them does nothing.

### How it is laid out

- **The board** is as high as the window and centred on the globe. A wing is the room beside the mat, up to 0.40 of the window's height (432 of 1080 points); past that the table shows.
- **A scene** is a square as wide as its wing, at most 0.42 of the height. The upper ones hang from the top of the board, the lower ones stand on its bottom, each against the board's outer edge.
- **A narrower wing** (the quest log open, a window): the scenes shrink with it. Under 150 points of wing there are none, and the mat's cloth reaches the edge, as now.
- **No more ranks and no test for room, thing by thing.** A scene is there or it is not. A panel (the night lights' legend, the level colors' key, the dock board) lies over a scene and takes the mouse where it lies.
- **Leaning in**: each wing slides away to its side and fades with its scenes, as the things do now.

### What stays and what goes

| Stays | Goes |
|---|---|
| The table, the mat, the ring's shadow, the 88% (`Table.lua`) | The eleven things' own pictures and their shadow halves |
| The brass buttons, the leather panels, the frame (`Fittings.lua`) | Each thing's place, size, turn and rank; the test for room |
| What a click does, the tooltips, the sounds, Things On The Table and Moving Things (`Things.lua`) | The rise off the shadow (the swelling takes its place) |
| The candle's hours, day and night, the window's light, the pool, dust, smoke (`Life.lua`) | The candlestick as a thing of its own |

The letter, the dividers and the inkpot with its quill that you have painted are used in the stand-in scenes until the scenes are painted, and not after.

### Pictures

| File | What | Size in the addon |
|---|---|---|
| `scene_study`, `scene_post`, `scene_lookout`, `scene_workshop` | The four scenes, 1024 pixels square | 1.4 MB each |
| `wing` | The board's border beside the mat, 512 x 1024, mirrored by the tool for the right side | about 0.7 MB |
| each icon's piece | Cut by the tool from its scene | about 1 MB together |

The things' pictures that go were about 2.5 MB, so the table's pictures come to **11.0 MB**, from 6.0 MB before.

**Until the four scenes are painted** the tool builds stand-in scenes from the stand-in things on a drawn slab. That shows the layout and lets the code be tried; it will not look like a board. The look comes with the paintings, so they are worth making before or while this is built.

## The diorama: the scenes as insets

Asked for on 2026-12-11, with the four painted scenes in the game: the scenes are liked, but what is behind them does not fit them. The example given for it is the board's guide, `concept_board.png`. **Built the same day into Globe 1.10.0 with a stand-in side and mat drawn by the tool (see "As built" below); checked outside the game only. The two paintings are still to be made (`art/PROMPTS-OUTSTANDING.md`).**

**What is wrong, against the example.** A scene lies on a wing, a wooden panel with gold rails of its own: gold round gold, wood on wood, a rounded slab on a square panel, and nothing that holds it. In the example the board is one slab of dusky purple-grey stone, plain and quiet; the only gold near a scene is the scene's own rim; the stone's fat rim swells round the outside of each corner; between the upper and the lower scene lies a plain sunken field; and the mat is violet-blue with a gold knot in each corner.

**What it becomes.** The board's side is a slab of stone with a raised rim and one sunken field. A scene sits in each corner of the field, snug against the rim, its own gold rim the inset's edge, with a dark seam round it. The field between the two scenes stays empty, as in the example: it is where the eye rests. The mat lies in the middle between the two sides, its edges under their lips.

**The pieces.**

| Picture | What it is | How it is used |
|---|---|---|
| `side.png` | The board's left side, 1:2 upright, on green: the slab with its shaped rim and its plain field, nothing on it | Cut straight across in three. The upper and the lower corner are drawn as wide as the room beside the mat, at their own shape; the middle between them is drawn as long as the window's height leaves. Mirrored for the right side. It takes the wing's place |
| `mat.png` | The mat as in the example, on green | As now |

The guide is `concept_board.png`: no new one. The scenes are not painted again. The table stays: it shows past the board's shaped rim, and under the mat in a window too narrow for scenes.

**What I do when the pictures are saved.**

- `tools/globe_table.py`: cut `side.png` and `mat.png` out of green and not magenta (both have purple in them, which the magenta cut eats); set the two cuts across the side and where a scene sits in each corner, by looking at the painting; make the dark seam and the shadow a scene throws on the field.
- `Things.lua`: the wing's three upright strips become the side's three blocks, upper corner, middle and lower corner; a scene is drawn at its place in its corner, not in the window's corner. The scenes come out a little smaller than now, by the rim's width.
- The side is no longer a plain rectangle: where its rim curves in, the table shows. So the table's picture is seen again at the window's left and right edges.

**As built.** `tools/globe_table.py`: `side()` takes `side.png` (cut from its green, cropped to what is drawn) or draws the stand-in, a slab of stone whose rim swells out round each corner; `SIDE_CUT = 0.36` is each corner block's part of the picture's height, `SIDE_SCENE = (0.060, 0.060, 0.914)` where a scene's picture sits in its corner and how large, in parts of the side's width. Both are written into `TableArt.lua` as `side = { file, shape, most, over, cut, scene }`, and both are to be set again by looking at the painting. `Things.lua`: `Board()` gives the measures, `Side()` lays the three blocks over the globe's picture (not behind the bar above it, as the wing's strips were), and a scene lies at its place in its side. A scene's picture is 0.914 of its side's width, so the scenes are about a twelfth smaller than on the wings, not a sixth: the empty edge of a scene's picture lies over the rim. The stand-in mat is violet-blue with no fringe. `wing.png` and the wing's code are gone; `tools/world/look_table.png` shows the board.

Look at first: whether the scenes read as set in (their gold slabs against the stone rim); the cusps where a lobe of the rim ends, against the scene beside them; a window less wide, where the sides are narrow and the middle block is long; the table showing where the rim is set in between the lobes.

**Why one picture for a side and not a piece for each part.** The rim must run on from corner to middle to corner without a step, and two paintings never agree about that. Cut from one painting, they do.

**Why no wells are painted for the scenes.** The first prompts asked for a well under each scene. The example has none: its whole field is sunk and the scenes stand in its corners. A painted well also never has the shape of the slab that goes into it, and the four slabs are not alike.

**If the scenes still look laid on, once built.** Then the scenes' slabs are what does not fit: they are seen from the front and the board from above. The way out is the scenes painted again without their gold slabs, on a base of the board's stone. Not asked for; said here so it is not a surprise.

## The rest of the window, in the board's style

Asked for on 2026-12-11, after the diorama's example: the buttons and panels are to match the board. **Built the same day into Globe 1.10.0, with stand-ins; checked outside the game only.**

Three materials, all from `concept_board.png`:

| Material | What is made of it |
|---|---|
| Bright yellow gold, as the scenes' rims and the ring | Buttons, the close button (the window's and the ledger's), the scroll bar, the corner the window is sized by, the coordinates' plate; the dock board, once `plaque.png` is painted again |
| The board's dusky purple-grey stone | The quest log, the legend, the level colors' key, the search box, the ledger's rim, the window's frame |
| Parchment | The ledger's page; the zone's name, once `cartouche.png` is painted again |

What changed: in `tools/globe_table.py` the stand-in gold is brighter, a panel's stand-in is a tablet of stone (a raised rim round a dark sunken field) and the frame's is a round moulding of stone; a hand-made picture is cut from magenta or from bright green, as its corners say, so `side.png`, `mat.png`, `panel.png` and `frame.png` can have purple in them. In the addon the kind `leather` is `panel`, and the Explorer's Ledger is fitted (a panel under its page, a knob to close by). The panel's picture keeps the file name `folio`, so no file comes or goes.

Not changed: tooltips and menus, which are the game's own; the setting's name, Brass Buttons; the hour circle, the north arrow and the marks on the globe, which belong to the map and not to the board; the dock board and the zone's name until their two pictures are painted again (prompts in `art/PROMPTS.md`).

Look at first: the words on the stone (gold and white on dark purple); the stone frame against the board's own rim once `side.png` is there, where two rims of stone lie side by side in a window; the ledger's rim.

## The paintings taken in, 2026-12-11

The ten pictures that were outstanding were painted and taken in the same day: `side.png`, `mat.png`, `panel.png`, `frame.png` (on green), `tab.png`, `knob.png`, `candle_wax.png` (on magenta), `table.png`, and in the `globe` folder `cartouche.png` and `plaque.png`, over the older ones (which are in git). Checked outside the game only.

What was set by looking at them, all in `tools/globe_table.py`:

- **The side** (`SIDE_HAND`): its picture, cut from its green, is 0.468 as wide as it is high. Its rim's bulges round the corners end within the upper and the lower 0.20 of its height, so a corner block is 0.22 of it. Its rim is 0.07 of its width at the left, its lip 0.065 at the right, and its field begins 0.111 of its width under its top and ends 0.132 over its foot: so a scene's picture is 0.900 of the side's width, 0.0725 in from the outer edge, 0.071 under the top or 0.092 over the foot (`scene = { x, top, foot, size }` in `TableArt.lua`).
- **The panel** has a rim a tenth of its width, far wider than the stand-in's, and the quest log writes 4 to 8 points from its panel's edge. So a painted panel is laid with corners of 10 points whatever the panel asked for, which makes the rim about 5 points, and 3 points outside the panel's own edge (`PANEL_CORNER`, `PANEL_OUT`; `corner` and `out` in `TableArt.lua`'s `fit.folio`). Its field was painted a middling mauve and is darkened to 0.75 by the tool (`PANEL_DARK`), so grey and coloured words read on it.
- **The frame**: a painting's very edge is soft, and the tool took that for the end of the moulding and drew a frame 4 pixels across. It now looks for the moulding's own end. A painted frame's corners are round inside, and that round is kept: it lies over a few points of the picture's very corner.

Look at first: the scenes against the painted rim, above all the lower two, whose slabs sit on the rim's foot; the panel's thin rim beside the window's frame, with the quest log open in a window; the words on the darkened stone; the painted table by day in a narrow window, where it is far brighter and redder than the stand-in was; the candle in its stick.

## After the first look in the game, 2026-12-11

The user's screenshot of the painted board, and four asks. All in 1.10.0, checked outside the game only.

- **Bolder words.** The game has each font in one weight. A word is made heavier by its own shadow: in the word's own colour, 0.75 of a point to its right (`ns.TextBold` in `Globe.lua`). It is done for the words on panels (`ns.GlobeText` with `'plain'`; a name on the map's paper is now `'paper'` and is as it was), the quest log's lines, and the buttons' and the coordinates' words. Setting: Bolder Text (`globeBold`, on as it comes). A word with colours written into it gets its shadow in its base colour. The panel's field is darkened to 0.64 (was 0.75).
- **The legend** (`Legend.lua`) lies between the two scenes of the board's right side while they are laid and it fits, else in the lower right corner. Dragged, its middle is kept as parts of the picture's width and height (`legendAt` in the saved data, for every character); a right-click forgets that. Its close button turns Night Lights Legend off and says in chat how to turn it on.
- **The candle** stood 0.015 of the scene to the right and 0.011 low: its place had been set on the painting, but the game's picture is the painting cut to what is drawn and set in the middle. Measured on the game's picture: `SPOTS` is `(0.697, 0.620, 0.066, 0.055)`.
- **Depth**, all made by `tools/globe_table.py` from the paintings (`bevel`, `sunk`, `raised`, `gold_of`, `scene_shade`):
  - a scene: its outline raised, a close shadow in its own picture, and a wide soft shadow as a picture of its own (`shade_<name>.blp`, 128 pixels, 1.30 of the scene's size) that `Things.lua` lays under it;
  - a side: its field (what is dark enough within the rim) sunk, the rim's shade 30 pixels down into it, and its outline raised;
  - the mat: its gold (found by its colour) throws a shadow on its cloth, its outline is raised, its own shadow is longer;
  - a panel: its field sunk under its rim.
  The light is from above. For the sides it is from straight above, as the right side is the left one mirrored.

## Polish after 1.10.0

Written 2026-12-12, after 1.10.0 went out. A list of the rough edges in the table as it stands, with the change for each. No new features: the tell-tales and the toys stay in T6 and T7.

How it was made: your screenshot of 2026-12-11 looked at closely, corner by corner; the tool's own drawings; and the code read for each thing the screenshot raised. The screenshot is from before the last four changes (bolder text, the legend's place, the candle, the depth), so nothing here has seen those in the game.

How to read the tables:

- **From**: *shot* is seen in your screenshot; *code* is read from the code or counted in the pictures; *guess* is expected and not yet seen.
- **Size**: S is under an hour, M a few hours.
- **Game**: *before* means look in the game first (is it really there?); *after* means the change needs a look once made.

### What is already sound

- Every picture in `Art/Table` is named by the code: none is left over.
- The pictures are stored compressed with their smaller copies, so 11.5 MB on disk is what they cost; a scene's 1024 pixels are about right for a 1440-line screen and not wasteful on a 4K one.
- All offline checks pass on the committed files alone.

### A. Seen in the screenshot

| # | What is rough | The change | From | Size | Game |
|---|---|---|---|---|---|
| P1 | **A thin green line** runs along the edges of the mat, the stone sides, the stone panels and the frame's corners. They were painted on green, and the cut leaves green in the edge. Counted in the game's pictures: 4,026 greenish pixels in the side, 296 in the mat, 218 in the panel, 229 in a frame corner; none in the pictures painted on magenta. | In `cut_magenta`, for a picture on green: take the outline in by a pixel, and take the green out of every pixel within a few pixels of the edge, the solid ones too. The tool counts what is left and says so. | shot, code | S | after |
| P2 | **The close knob is cut off by the screen's right edge** in full screen: about a third of it is missing. | Cause not known: the button is set at the window's very corner and the knob fills it. Find it in the game first (the window may be a little wider than the screen), then set the knob in by what is missing. | shot | S | before |
| P3 | **The two lower scenes stand on the rim's foot**: their gold base lies over the stone rim, where the upper two are clear of it. | Raise them in `SIDE_HAND` until the gap under them equals the gap over the upper ones. Their new shadow needs that room too. | shot | S | after |
| P4 | **Things painted on the table stick out from under the stone**: a pale wax spill at the upper left, ink blots at the left edge. Half covered, they read as mistakes. | Lay the table's picture so plain planks lie under the board's sides (slide or mirror it), or have the tool paint plank over those spots. A repaint of the table is the other way: see the decisions. | shot | S | after |
| P5 | **Small titles in the map's lettering are hard to read**: in "Night Lights" the N reads as another letter. The same lettering, at 13 or 14 points, heads the dock board and the zone's ink frame. | Panel titles in the game's standard font, gold; the map's lettering only where it is large (the zone's scroll, the ledger's title, names on the globe). | shot | S | done (Globe cycle 5) |
| P6 | **Quest titles are cut short with room to spare**: every line keeps 64 points free at the right for "Complete", also the lines that have no word there. | Keep the room only on a line that has a word at the right. | shot, code | S | |
| P7 | **Grey lines are faint on the stone**: quests far under your level and objectives done. The panel has been darkened since, which may be enough. | Look first. If still faint: on a stone panel, grey is written no darker than 0.62. | shot | S | done (Globe cycle 5) |
| P8 | **The board outshines the globe.** Bright gold and four busy scenes stand round a grey-blue night side, and the eye goes to the edges. | One number for the board by day, a little under full light, set by looking; or leave it. See the decisions. | shot | S | before |

### B. Panels and words

| # | What is rough | The change | From | Size | Game |
|---|---|---|---|---|---|
| P9 | **Two more panels lie over a scene**, as the legend did: the level colors' key over the post (lower left), the dock board over the lookout (upper right). | Homes on the board's plain fields: the key between the two left scenes, the dock board between the two right ones, above the legend. Where both do not fit, the legend goes back to its corner. All three moved, put back and kept by one shared piece of code (the legend's, lifted out). | code | M | after |
| P10 | **Text Size does not reach the quest log**: its lines are written in the game's own font sizes. | Its lines go through the globe's text setting, a line is as high as its text, and the panel is wider with larger text. | code | M | done (Globe cycle 5) |
| P11 | **Bolder Text has not been seen in the game.** Two things may show: a word in another colour inside a longer text (the ledger, the zone's lines) gets its heavier stroke in the text's main colour; and in the quest log the heavier stroke took the place of the dark shadow that lines had. | Look first. If a fringe shows: such a text is left as it was. If the quest log reads worse without its dark shadow: it keeps the shadow and is not made heavier. | guess | S | before |
| P12 | **The gold and the stone do not follow the night.** The table, the mat and the scenes darken; the buttons, the panels and the frame stay as bright as by day. | The fittings' pictures take a part of the night's tint (half, set by looking); the words stay as they are. | code | S | after |

### C. Depth and light

| # | What is rough | The change | From | Size | Game |
|---|---|---|---|---|---|
| P13 | **The stone sides throw no shadow**, on the table or on the mat's edge they lie over. They are the largest pieces of the board and the flattest. | A shadow picture for the side, laid under it in the same three blocks. | code | M | after |
| P14 | **The depth was set on the tool's drawing only.** The scenes' shadows, the sunken fields and the gold's shadow on the cloth may be too weak or too strong on the screen. | Look, then change the numbers (`SHADE_CAST`, `SIDE_SUNK`, `MAT_GOLD`). | guess | S | before |
| P15 | **By day the window's light washes the stone pale**, and the sunken field loses the shade that makes it sunken. | Less of that light over the board's sides than over the bare table. | shot | S | after |
| P16 | **A thing pointed at swells but throws no shadow** on its scene, so it grows flat. | A small soft shadow under the swollen piece, cut from the piece's own outline by the tool. | code | M | after |
| P17 | **The right side is the left one mirrored**: the same cracks and chips at both sides, and its painted light comes from the wrong side. | A second painting for the right side, taken when it is there. See the decisions. | shot | S, and a picture | after |

### D. In use

| # | What is rough | The change | From | Size | Game |
|---|---|---|---|---|---|
| P18 | **Whether Console Port's pointer reaches the things in the scenes** has never been tried. The buttons along the top do the same, so nothing is lost if not. | Try it. If not: nothing, or a place for each thing in the gamepad's order. | guess | S | before |
| P19 | **The setting names say brass and things.** "Brass Buttons" are gold and stone; "Things On The Table" is a board with scenes. | New names, the saved choices kept. See the decisions. | code | S | |

### E. Round the addon

| # | What is rough | The change | From | Size | Game |
|---|---|---|---|---|---|
| P20 | **The CurseForge page has no picture of the table.** There is no `listing` folder for the Globe. | Three screenshots from you (full screen by day, by night with the candle, a window with the quest log) and a banner cut from one; `release.py` takes them from `art/PatchwerkForever_Thread_Globe/listing/`. | code | S, and your screenshots | |
| P21 | **The tool still carries every stand-in**: drawn scenes, a drawn side, mat, buttons and things (`globe_things.py`, the `_standin` functions), and `wing.png` lies unused. All are painted now. | Leave them: they cost nothing in the addon, and a picture taken away falls back to them. Only `wing.png` goes. | code | S | |

### Seen in passing, not the table's

- Two numbered marks close together are drawn into each other: "20" and "19" read as "2019". The globe's marks, not the table: for the globe's own list.

### Order

1. **Sure, and needing nothing from you**: P1, P3, P6, P9, P12, P13. One build, one look. **Built 2026-12-12 as Globe 1.10.1** (uncommitted, not yet seen in the game):
   - P1: `cut_green` in `tools/globe_table.py` takes the green that shows through an edge pixel out of its colour and its cover, and thins the outline by a pixel. The tool prints what green is left: mat 1 pixel, the others none (before: side 4026, mat 296, panel 218, frame corners 229).
   - P3: all four scenes are 0.86 of the side's width (were 0.90) and lie clear of the rim by 0.015 of that width at their sides and top and 0.022 at their foot (`SIDE_HAND`).
   - P6: `QuestLog.lua` keeps the 64 points at a line's right only where the line has a word there.
   - P9: `Panels.lua` is the one piece of code that places, moves and keeps the legend, the key and the dock board (`ns.GlobePanel`). A side's panels lie in its field one under the other, the lot in the middle; one too wide or one too many lies in its old corner. Places are kept in `panelAt` (the legend's from 1.10.0 is taken over). In full screen at 1080 high the field is about 220 points high, so the dock board and the legend do not both fit there: the legend then lies in its corner, over the workshop, while you stand at a dock.
   - P12: `ns.FittingsLight(day)` in `Fittings.lua`, told by `Life.lua`: the buttons, panels, frame, scroll thumb and coordinates' plate take half of the scenes' night tint (0.84, 0.85, 0.87 at full night). Half is a first guess, to be judged in the game.
   - P13: `side_shade.blp` (256 x 512, the side's outline with room round it, slid down and blurred), laid under each side in the same three blocks; the night's dark and the lights moved up a layer to make room.
2. **After that look**: P2, P7, P8, P11, P14, P15, P18. Each is a look first and a small change after.
3. **After your word**: P4, P5, P17, P19, P20.
4. **When there is time**: P10, P16, P21.

### For you to decide (polish)

My pick is first in each.

| # | Question | Pick | Other |
|---|---|---|---|
| P4 | The things painted on the table at its edges | The tool lays plain plank under the board's sides | A new painting of the table with nothing near its left and right edges |
| P5 | Small panel titles | The game's standard font, gold | Keep the map's lettering, two points larger |
| P8 | The board's brightness by day | Look first, then one number | Leave it as painted |
| P17 | The right side | Keep it mirrored until the rest is done | A second painting now |
| P19 | The settings' names | "Gold Buttons" and "Board And Scenes" | Keep "Brass Buttons" and "Things On The Table": people who know them find them |

## Milestones

**T1 was built on 2026-12-11 as Globe 1.6.0** (`Table.lua`, `TableArt.lua`, `tools/globe_table.py`, stand-in pictures), checked outside the game only. What differs from the plan above is written into it: the picture keeps its place under the bar, and the candle's shade is carried on to the window's edges. Look at first: whether the globe sits on something; the join between the picture and the window's rim by candlelight at night; the mat while zooming in, in a window (it must stay inside the window); the table's sharpness in full screen.

**T2 was built on 2026-12-11 as Globe 1.7.0** (`Fittings.lua`; each button and panel is told to `ns.GlobeFit` in `Core.lua` as it is made; stand-in pictures from `tools/globe_table.py`, and `tools/world/look_window.png` to look at), checked outside the game only. Not built: the quest log coming in from where the letters lie (the letters are T5's), and leather for the dock board and the ledger, which have paper of their own. The frame's moulding is 10 points across, the room the picture leaves at the window's sides; its sides are three pictures that repeat, not one cut in nine. Look at first: the words on the brass; anything red left; the frame's corners under the knob and the grip; the quest log's scroll bar (its kind in this client is not known: another kind is left as it is).

**T3 was built on 2026-12-11 as Globe 1.8.0** (`Things.lua`; the stand-ins' drawings in `tools/globe_things.py`; each thing's place, size and turn in `tools/globe_table.py`, which writes them into `TableArt.lua`), checked outside the game only. Ten tools, with the candlestick's corner and the places of the tell-tales left free. A thing's picture holds the thing and its shadow side by side, so it can rise off its shadow. The game's own screen is 768 points high at its usual scale, so the things are mostly drawn at 0.71 of their sizes here; the places were chosen so that all ten fit a 1365 x 768 screen. Not built: the sounds (T4), and the small animations on release, which need pictures of their own. Look at first: the gamepad's pointer on the things; each window shape; the quest log open; whether the things' box for the mouse feels right.

**T4 was built on 2026-12-11 as Globe 1.9.0** (`Life.lua`; the candle's and the light's pictures in `tools/globe_table.py`, the two stand-ins in `tools/globe_things.py`; `tools/world/look_table_night.png` shows the scene by night), checked outside the game only. The candlestick is a thing as the tools are, last in rank, in the upper left corner; the candle in it is three pieces (top, middle, foot) so it burns down by its middle being pressed together, not cut from below, and its foot stays round. Nothing uses the game's animations: the flame's frames, the flicker, the dust and the quill are all stepped on one tick twelve times a second, so none of the questions about animations had to be answered. A new setting, Moving Things. What differs from the plan: a thing makes its sound when it is pressed, not when it is pointed at (ten things sounding as the pointer crosses them is not calm); the candle's click lights it or puts it out until the next dusk or dawn, and turns Candlelight on only where that is off; the light on the table lies over the mat too, not under it; and at night the table and the mat are darkened a little (30%), because the old shade at the corners lies over the very corner the candle stands in and its pool hardly showed. Not built: rain and lightning in the window's light, the holidays' dressing, a glint on the spyglass's lens, and the table's answers to the game (a level, a death, a fight), which are T5's. Look at first: the drawing numbers' `table` while turning; whether the flame and the dust are calm enough; the pool of light on the real table and mat at night; the candle standing in its socket; the sounds the things make (the names of the game's sounds are guessed for this client: one that is not there is silent).

**T5 was built on 2026-12-11 as Globe 1.10.0** (`Things.lua`, written again; the scenes, their icons' pieces and the wing in `tools/globe_table.py`: `SCENES`, `OUTLINES`, `SPOTS`), checked outside the game only, with stand-in scenes: each is the earlier things' pictures on a drawn slab, so it shows the layout and not yet the look. The tool writes each scene as it will be in the game to `tools/world/scene_<name>.png`; a painted scene's icon outlines are set from that picture. What differs from the plan: a scene's picture is 1024 pixels and the table's pictures come to 11.0 MB, not about 10; the night darkens the scenes too (to 68%), the study less so as its candle burns, and the candle's light on the study is the study's own picture added to itself, warm, because the pool lies under the scenes; in a window too narrow for scenes the candle's pool still lies in the upper left corner. Not built: the quill's feather swaying (a piece of a painting turned over the painting leaves the feather itself behind: it needs the scene painted without the feather and the feather as a picture of its own); the compass needle and the glints, which are T6's; the things that only answer a click. Look at first: whether it reads as a board with four places; each icon under the pointer, and whether the swelling is enough; the wings' rim against the mat's edge; the scenes with the quest log open and in a window; a panel lying over a scene; the gamepad's pointer on the icons.

**The four scenes and the wing were painted on 2026-12-11** and are in `art/PatchwerkForever_Thread_Globe/globe/table/`, with `concept_board.png` (the guide; not in the addon). Each icon's outline in its scene is set in `OUTLINES`, and where the candle stands in the study's candlestick in `SPOTS`. Two things followed from the paintings. The wing is painted with a gold edge at both sides, so it is drawn in three strips: its outer edge and its rim as they are, and what is between them drawn out or pressed to the wing's width (`WING_OUTER`, `WING_RIM`); cut at its outer side, as first built, it lost its outer edge. And two icons' boxes for the mouse can lie over each other in a painting (the spyglass's foot and the compass's lid): the tool has each give up its half of what they share. Painted as well and saved in the same folder, not used yet: `hearthstone`, `stormglass`, `hourglass` (T6) and `mug`, `mug_empty`, `pawn`, `inkpot`, `quill_lying`, `skull`, `die`, `coin_a`, `coin_b` (T7). Still stand-ins: the table, the mat, the ring's shadow, the candle and the brass fittings.

Each ends with a build and a look in the game. Keys and gamepad go with each, as always.

| # | What | Needs these pictures | Look at first |
|---|---|---|---|
| **T1** | **The table and the mat.** The table's painting, the mat, the ring's shadow, the tool-made shadows under the three things there are now, the 88%, the table and mat laid on the whole window, the table in a window too | `table`, `mat` | Does the globe sit on something? Is the table quiet enough? The repeat gone? |
| **T2** | **The fittings.** Brass bar and knob, plates, the quest log's folio, the window's frame, drawing numbers off | `tab`, `knob`, `folio`, `frame` | Do the words read? Is anything of the game's red left? |
| **T3** | **The tools.** All the tools in their slots with shadows, pointing and pressing, tooltips, the layout by room and rank, leaning in | the tool things | Every window shape; the quest log open; the gamepad |
| **T4** | **Light and life.** The flame, the candle's pool, the window's light, day and night, dust, idle movement, opening, sounds | `candle` (the rest is tool-drawn) | Frames while turning (`table` in the drawing numbers); is it calm? |
| **T5** | **The board.** The wings as the board's border, the four corner scenes with the icons in them, pointing and pressing by swelling, the moving parts laid over the paintings | `wing`, the four `scene_` pictures | Does it read as a board with four small places? Each icon's outline under the pointer; the scenes in a window and with the quest log open |
| **T6** | **The tell-tales.** Letters, thread, hearthstone, storm glass, hourglass, mug, pawns, quill, compass needle; the table's answers to the game | the tell-tale things | Each against the game: hand in a quest, change zone weather with `/globe storm`, join a group |
| **T7** | **Toys and extras.** The toys, rare sights, the figure of your character, depth with the pointer, holiday dressing | the toy things | |

T1 alone answers most of the feedback; T2 answers the rest of it. T3 to T6 are what make it a set piece.

## For you to decide

My pick is first in each.

| # | Question | Pick | Other |
|---|---|---|---|
| 1 | The camera | From above, leaning over the table | Slanted, as the example picture: one fixed scene, full screen only |
| 2 | The whole globe a little smaller (88% of the height) so the mat shows round it | Yes | Keep it full height; the mat then shows only at the sides, as a cloth runner from top to bottom |
| 3 | The buttons | Stay, in brass; the things are shortcuts | Things only, no bar: cleaner, harder to learn |
| 4 | The table in a window too | Yes, with a frame and fewer things | Full screen only, as the desk is now |
| 5 | The mat's colour | Dark blue with dull gold: the gold ring and the parchment stand out on it | Green baize; deep red |
| 6 | Drawing numbers off as it comes | Yes | Leave on |
| 7 | About 9 MB more | Fine (you said the size may grow) | Fewer things, or smaller pictures |
| 8 | How a corner scene is painted | One painting a scene with its icons in it: they blend, and the game lights the one you point at | A painted scene with empty places, and each icon a cut-out laid in it by the tool: the icons can still rise and be left out one by one, but they sit on the scene as they sit on the table now |
| 9 | The four scenes | The study, the post, the lookout, the workshop: the cartographer's own corners | Small places of the world (a harbour, a lighthouse, a camp, a tower): closer to that game's boards, further from what the icons are |
| 10 | The brass buttons along the top | Stay as they are: the scenes are the shortcuts | Go while the scenes show |

## Making the pictures

In `art/PROMPTS.md`, in this order:

1. **The whole scene, once, as a guide** (`concept.png`). It is never put in the addon: it is the reference picture given with every other prompt, so one hand seems to have painted them all.
2. `table`, `mat`: enough for T1.
3. The fittings: T2.
4. The things, the three there are now among them, painted again so all match.

**The style, since 2026-12-11** (asked for by you, with three boards as examples): the look of Hearthstone's game boards. Chunky, squashed, exaggerated shapes; thick bevels with crisp painted highlights and chipped edges; saturated jewel colours and bright yellow gold where this blueprint says brass; a warm light from the upper left and a cool blue light on the lower right edges; a dark table of big planks round it. Only the look is taken: nothing from a real board goes into the addon, and nothing on our table is a card, a card frame or a character of that game. No purple, violet or pink in a thing, because the tool cuts things out of magenta. `art/PROMPTS.md` says all of this at length, and every prompt there was rewritten for it. The stand-in pictures the tools draw are still in the earlier, quieter look; they go as the painted ones come.

Two things this may change once the pictures are in, to look at then: the words on the buttons (dark ink on a face of bright gold), and how strong the candle's shade and the leaning-in darkening should be over brighter things.
