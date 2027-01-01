# Patchwerk Forever: Sparkle (Thread)

**Ooh. Shiny.**

Patchwerk walks past herbs. Patchwerk walks past ore. Patchwerk once walked past a whole chest. One eye is not what it was, and the other is newer and still settling in.

So Patchwerk sewed a little light onto things. Come up to an herb, a vein, a chest or a quest object and it sparkles, with its name written over it. Twenty-two kinds of sparkle: loud ones, quiet ones, ones that barely whisper, and some with leaves in.

Every kind of thing gets a color of its own. Patchwerk chose green for herbs. Patchwerk is told that is traditional.

Patchwerk wants more shiny! Patchwerk wants ALL the shiny!

*Decorative stitching. Purely cosmetic. Mostly.*

---

A sparkle on things you can use, for **World of Warcraft: Forever**. As you come up to an herb, a vein, a chest or a quest object, a light effect and its name appear over it. A corpse with loot for you, or one you can skin, sparkles too, and so does the waypoint you are following.

One of Patchwerk Forever's own tools (the **Thread** track). **It needs Patchwerk Forever**, the small base addon that holds the options, and nothing else.

It follows the object the game's own interact key would use: one at a time, the one in front of you. With keyboard and mouse the game only picks one while its **Enable Interact Key** option is on, so Sparkle turns that on for you (**Sparkle With Keyboard And Mouse**, below). Nothing is read off the minimap and nothing is searched for: the game says what the object is.

## What you can change

- **Twenty-two effects**: Star, Soft Glow, Pulsing Ring, Light Beam, Swirl, Brackets, Bouncing Arrow, Stardust, five subtle ones (Glints, Fireflies, Faint Shimmer, Ground Ripple, Wisp), eight themed ones (Falling Leaves, Embers, Coin Glints, Sun Rays, Blossom, Crystals, Runes, Bubbles), or the name alone.
- **A second line under the name** says what the object asks of you: the skill an herb or a vein needs, in the color of what it would teach you, the Skinning a corpse needs, a missing pick or knife, a lock, or what a quest object counts toward ("Large Candle: 3/8").
- **Each kind of object has its own look**: herbs, ore, chests, quest objects, quest corpses, corpses with loot, skinnable corpses, the fishing bobber, other objects and the waypoint each have a Show tick box (corpses have theirs on the first page), an effect, color, size, brightness, height, speed and alert sound, with a Preview Sparkle button and **Use This Look For All**. While the options are open, the preview follows the settings as you change them, beside the options window when there is room. **Preview All Types** shows every kind side by side.
- **Apply Subtle Preset** gives every kind a subtle effect at once, and **Apply Themed Preset** the one drawn for it (leaves on herbs, embers on ore, coins on chests), keeping your colors and sizes. **Color Blind Friendly Colors** gives every type a color that stays apart from the others; pressed again, yours are back.
- **Sparkle: Saved Looks** keeps three whole sets of looks, and gives yours to a friend as a line of text.
- **Motion** (all off but the burst): a burst as you finish gathering, a ring that closes with the cast, sparkles that stand still, that keep their size as you zoom, that are dimmer at night, or that are dimmed where nothing is left to learn.
- **Sparkle Distance** and **Brighter When Near**: see below.
- **Fade While Gathering**: the sparkle fades while you gather from, open or loot the object.
- **Mailboxes, doors, anvils and the like** sparkle too with **Include All Interactable Objects** (off by default).
- **Corpses**: with loot for you, and skinnable ones for a character who has Skinning. Each can be turned off. See below.
- **Herbs and ore you cannot gather** can be shown, dimmed or hidden. See below.
- **The name**: size, font, outline, color and position (below the nameplate, or above the game's own icon), with a Preview Name button.
- **Hiding**: in combat, in dungeons and raids, or on objects and corpses you choose to ignore.
- **Behind your character** (optional): the sparkle fades where it would be drawn over your character. An addon cannot draw behind your character, so this stands in for it. **Preview Area** shows the area as an oval while you set it, and a second height is used while you are mounted.
- **Alerts**: an Alert Sound for each kind (None to begin with), and on **Sparkle: Alerts**, all off to begin with, Rumble On Gamepad (also a different one for each type), the name said aloud, a flash at the edge of the screen, and a sound of its own for a rare find. Once for each object; the same one again after half a minute, or as long as you say. They can keep quiet in combat and for what you cannot take.
- **Threat** (off by default, on **Sparkle: Alerts**): **Rumble When I Pull Threat** rumbles the gamepad twice when an enemy turns to attack you, and **Threat Alert Sound** plays a sound then. **Alert For Threat** keeps it to groups where you are not the tank, or makes it always. A light rumble before you pull, the enemy's name on the screen, a red flash, the same alert for a tank who loses an enemy, and silence about weak enemies can each be turned on.
- **Fishing** (on **Sparkle: Alerts**; off by default but for the **Lure Reminder**, which says in chat when your lure is about to run out): **Louder Splash While Fishing** turns sound effects up and music and ambience down while you fish, so you hear the bite, and puts them back after. **Rumble When The Bobber Lands** rumbles the gamepad once when the line is out. The game does not tell addons when a fish bites, so the bite itself cannot be rumbled.

## From further away

**Sparkle Distance** (Game Default, 15, 20, 30 or 40 yards) raises how far away the game picks an object for the interact key, and so how far away a sparkle can show. It only ever raises the game's own setting (`SoftTargetInteractRange`), never lowers it, and puts it back when you disable it or log out. You still walk up to an object to use it, and the game may cap the distance.

**Brighter When Near** (on) makes a sparkle fainter and a little smaller at the far edge of that distance, and full up close. The game does not tell an addon where an herb or a vein is, so the distance comes from **Patchwerk Forever: Routes (Thread)**, which remembers where you stood each time you gathered one: without Routes, or for a node it has not seen, herbs and ore sparkle at full brightness. For the waypoint the game gives the distance.

## The waypoint

**On patch 1.60.2 this does not work:** from that patch the game no longer tells addons where its waypoint marker is on screen, so there is nowhere to put the beam. The game's own marker still shows, and the waypoint's settings are not in the options. What follows is for 1.60.1.

The **Waypoint** kind hangs a light beam on the game's own waypoint marker. Besides the object in front of you, that marker is the one place in the world whose spot on screen the game tells an addon.

With **Patchwerk Forever: Routes (Thread)** and its **Mark The Way Ahead** (on to begin with), the marker stands on the route's trail a little way ahead of you and moves on as you walk, so the beam follows the path you are on, round walls and through gates, with where the route leads and how far under it ("Peacebloom (120 yd)"). Your map pin and tracked quest are lent for it and given back afterwards (see Routes' README). Without Routes the beam stands over the quest you track or your map pin.

It is drawn only where the game draws its own marker: not while the place is off screen (the game's arrow at the edge shows the way), and not while the game has no valid place on screen for it.

## Corpses

A dead creature the game's interact key points at sparkles when it has loot for you (**Sparkle On Corpses With Loot**), and with a look of its own when it can be skinned (**Sparkle On Skinnable Corpses**, only for a character who has Skinning). One with loot that the game ties to one of your quests is a **Quest Corpse**, with a look of its own again (its Show tick box is on Sparkle: Appearance). Both are on by default, and each kind has its own effect and color on **Sparkle: Appearance**. A living creature or a player never sparkles. Hiding in combat and in instances applies to corpses as to objects, and so does the ignore list: ignoring one corpse ignores every corpse of that name.

Sparkle follows what the game's interact key points at, so a corpse the game does not pick does not sparkle. The game has no function that says a corpse can be skinned, so that is read from the cursor the game would show over it and from its tooltip.

## Herbs and ore you cannot gather

**Herbs And Ore I Cannot Gather** sets what happens to an herb or a vein that needs a profession your character does not have, or more skill than it has: **Show** (the default, as before), **Dim** (a much fainter sparkle and name) or **Hide**. Just after login, until the game has said what your professions are, everything shows.

The skill each herb and vein needs comes from a list in the addon, by the object's number, so it works in every language. One that is not in the list sparkles like any other. `/sparkle status` says when an object is dimmed or hidden, and what it needs.

## Loot wisps

When an item goes into your bags, a small wisp of light carries it there: it leaves the loot window, or the herb, vein, chest, quest object or corpse the sparkle was on, flies in a curve to that bag's button with the item's icon riding along, and the bag glows as it lands. When it leaves from where the sparkle was, it is the color of that sparkle (green from an herb, orange from ore), or one color of your choosing.

Only what you loot, gather or pick up is carried, not what you buy, take from the mail or the bank, trade for or are given for a quest, unless you set **Show For** to Every Item. Without a bag bar the wisp flies to your open bags, or to the lower right corner. Options on **Sparkle: Loot Wisps**; `/sparkle wisp` sends one to your backpack.

**Color Mode** can also be **By Item Quality** (quest items in the Quest Objects color). A Rare item or better flies with a bigger wisp and the bag flares (**Celebrate Rare Loot**); looted money flies to the backpack as a gold wisp (**Coins Fly To Your Bag**); and a quest item flies to its quest in the tracker, Tracker (Thread)'s or the game's, where the line lights up as its count goes up (**Quest Items Fly To The Tracker**). Several of a thing fly as one wisp with a number. The item's name over the bag, a tail, a straight path, a sound for rare items and another place to land can be set; the bag's wisp turns red when your bags are nearly full (**Warn When Bags Are Nearly Full**).

## What you passed

A chest, an herb or a vein that sparkled and that you walked away from without opening or gathering it is remembered, with where you were as you passed (**Remember What I Pass**, on; nothing leaves your computer). **Sparkle: Passed** lists them nearest first, each with **Add To Route**, which puts it on My Route for Routes (Thread) to lead you along, and **Forget**. `/sparkle passed` lists them in chat, and `/sparkle passed route` puts the nearest chest on My Route. Gathering or opening one later takes it off.

With **Share Herb And Ore Spots With Routes** (on), the herbs and ore you pass show on Routes (Thread)'s maps with the ones you gathered, and a gathering run can go to them. The spot is where you stood, a few yards from the node.

## What you gathered

**Sparkle: Gathered** counts what you gather, open, skin and fish up, for each character, with where, and `/sparkle today` says what it came to since you logged in: how many of each, skill gained, and casts with and without a catch. The first of a kind is said in chat. Nothing leaves your computer, and **Count What I Gather** turns it off.

## The game's own settings

While **Enable Sparkles** is on, two of the game's own settings are turned on (`SoftTargetNameplateInteract` and `SoftTargetIconGameObject`), because without them there is nothing to hang the sparkle on. Disabling it puts them back as they were, and so does every logout or reload, so disabling or removing the addon leaves the game as it was; the next login turns them on again. If the game turns one off by itself, Sparkle turns it back on once and says so in chat.

**Sparkle With Keyboard And Mouse** (on to begin with) keeps a third the same way: the game's **Enable Interact Key** (Options → Controls, `SoftTargetInteract`). Without it the game picks an object only for a gamepad, so with keyboard and mouse nothing would sparkle. You do not need to bind the interact key. Gamepad play is not changed, and disabling the option puts the game's setting back.

With **Patchwerk Forever: Routes (Thread)** installed too, an herb or a vein is known by name from the nodes you have gathered, as well as by the game's cursor.

## Options

**Sparkle (Thread)** in Patchwerk Forever's options window, `/sparkle config`; its further pages fold under it. The name has the page **Sparkle: Names**; how each kind of object sparkles is on **Sparkle: Appearance**, a heading for each kind; **Sparkle: Behind My Character** has the fading; **Sparkle: Alerts** the rumble, threat and fishing; **Sparkle: Ignore List** the ignored objects, each with a Remove button; **Sparkle: Passed** what you passed; **Sparkle: Gathered** what you gathered; **Sparkle: Saved Looks** your sets of looks; and **Sparkle: Loot Wisps** has the wisps. The lists need Patchwerk Forever 2.9.0.

## Commands

| Command | Does |
|---|---|
| `/sparkle` | lists the commands (`/pfs` is the same) |
| `/sparkle on` / `off` | turns sparkles on or off |
| `/sparkle check` | nothing sparkles? Goes through everything that could be in the way, and says what to do |
| `/sparkle status` | says what object or corpse the game is pointing at, and why it does or does not sparkle (or is dimmed) |
| `/sparkle ignore` | never sparkle again on the object or corpse you are pointing at |
| `/sparkle undo` / `list` / `clear` | takes the last ignore back; lists the objects ignored; forgets them all |
| `/sparkle wisp` | sends a loot wisp to your backpack, and says whether they are shown |
| `/sparkle passed` / `passed route` / `passed clear` | lists what you passed, nearest first; puts the nearest chest on My Route; forgets them all |
| `/sparkle passed all` | puts everything you passed nearby on My Route |
| `/sparkle today` | says what you gathered, opened, skinned and fished up since you logged in |
| `/sparkle look 1` / `look save 1` | uses a saved set of looks (1 to 3); saves the looks you have now as one |
| `/sparkle debug` | lists the game settings and professions Sparkle reads, and what the tooltip of the object you point at says, for a bug report |
| `/sparkle config` | opens the options |

Bind these under Options → Keybindings → Patchwerk Forever, or in Console Port's binding list: **Ignore / Unignore Sparkle Object**, **Turn Sparkles On Or Off**, **Nearest Passed Chest To My Route** and **Say What Is In Front Of Me** (in chat and aloud). The first ignores the object you are pointing at; pressed again on the same object, it takes the ignore back. The ignore list is on **Sparkle: Ignore List**, each object with a Remove button; **Clear Ignore List** there asks before it empties the list.

Something wrong? Report it as a comment on the addon's CurseForge page.

## Credits

The code and pictures are under the MIT License. English only.
