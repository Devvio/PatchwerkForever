# Sparkle (Thread): cycles 1 to 100

Written 2027-01-01, at Sparkle 1.6.1, for a first run of 100 on Sparkle. The steps and rules of a cycle are those of `GLOBE-CYCLES.md`; what is different is here.

## What it is for

Sparkle shows **that** something is there. A player who stops in front of it wants to know more: can I take it, is it worth it, what does it count toward, how much have I got, what did I walk past. And it should be good to look at, easy to read, and easy to turn down.

Eight questions are the measure:

1. What is it?
2. Can I take it, and if not, what is missing?
3. Is it worth my while?
4. Is it still there, and how far?
5. What did I get, and how well is it going?
6. What did I leave behind, and why?
7. How do I make it quieter, louder, plainer, or easier to see?
8. Why does nothing sparkle?

## The rules, besides the old ones

- **Only what the game says.** Nothing is searched for and nothing is done for the player. Each thing of the game's asked for here is in the `forever` interface source, is called guarded, and has an answer for when it gives none or keeps it secret.
- **Saved choices are kept.** New settings start so that somebody who had Sparkle 1.6.1 set to their liking is not surprised; where one starts on, it says so under Choices.
- **The game's own frames are left alone.** Nothing is hidden, moved or dressed that is not Sparkle's.
- **New pictures come from `tools/media.py`**, out of formulas.
- **One version**: Sparkle 1.7.0. The base and the other Threads are not touched.
- **Each cycle has its check**: `python tools/sparkle_cycles.py N`. All of them, with `lua_sparkle.py` and `lua_wisp.py`, run before each commit.

## The queue

Ten of a kind, and every tenth looks the nine before it over. The state of each is its last column.

### A. What it is

Sparkle hung a light on a thing and knew little about it.

| Cycle | Name | What it is for | State |
|---|---|---|---|
| 1 | **By its number** | The game's number for a thing says what it is, in any language, with or without Routes | done |
| 2 | **A second line** | Under the name: the skill it asks for, in the color your skill gives it | done |
| 3 | **Too hard for you** | Herbs And Ore I Cannot Gather looks at your skill level too, not only at the profession | done |
| 4 | **In the game's own words** | Where the tooltip says in red what is missing, that is believed before any table | done |
| 5 | **Skinning has levels** | A corpse says the Skinning it asks for, and one too hard for you says so | done |
| 6 | **The tool for it** | No mining pick or skinning knife in your bags: said before you bend down | done |
| 7 | **Locked** | A locked chest says it is locked | done |
| 8 | **What the quest still wants** | A quest object or quest corpse says what it counts toward: 3/8 | done |
| 9 | **The bobber** | Your fishing bobber is a kind of its own, with its own look | done |
| 10 | **Looked over** | /sparkle status says everything the second line knows | done |

### B. To be read

A name on grass, snow and sand.

| Cycle | Name | What it is for | State |
|---|---|---|---|
| 11 | **A shade behind the words** | A soft dark patch behind the name, so it reads on snow | done |
| 12 | **Long names** | A long name is cut short with dots, not run across the screen | done |
| 13 | **Letters your language has** | A font without your language's letters is not used | done |
| 14 | **Color by skill** | Names in the color of what a thing would teach you | done |
| 15 | **Colors for color blindness** | One button: nine colors that stay apart for color blind eyes | done |
| 16 | **What kind it is, in words** | Herb, Ore, Chest under the name, for who cannot go by color | done |
| 17 | **How far** | Yards to a node Routes remembers, counting down as you walk | done |
| 18 | **Previewed whole** | The preview shows the second line too | done |
| 19 | **In the right order** | Above the icon, the name stays over its second line and both clear the icon | done |
| 20 | **Looked over** | No line says anything twice, and none is longer than it need be | done |

### C. New looks

Sixteen effects, and none for a fisher or a far-sighted eye.

| Cycle | Name | What it is for | State |
|---|---|---|---|
| 21 | **Petals** | Blossoms opening and blown away: herbs | done |
| 22 | **Crystals** | Shards that catch the light one after the other: ore | done |
| 23 | **Runes** | A ring of signs turning on the ground: quest objects | done |
| 24 | **Bubbles** | Bubbles that rise and burst: the bobber | done |
| 25 | **Arrow** | A bouncing arrow: the loudest and plainest of all | done |
| 26 | **Stardust** | A rising spiral of fine lights | done |
| 27 | **Softer at night** | By night the world is dark and a sparkle needs less light | done |
| 28 | **Your own looks** | Three places to keep a whole set of looks and bring it back | done |
| 29 | **A look to give away** | A set of looks as a line of text, to copy and to paste | done |
| 30 | **Looked over** | A third preset, Bright, and every effect drawn at every size | done |

### D. How it comes and goes

It was there, and then it was not.

| Cycle | Name | What it is for | State |
|---|---|---|---|
| 31 | **It leaves softly** | A sparkle fades out, as it fades in | done |
| 32 | **No flicker** | The game letting go for a blink does not start it over | done |
| 33 | **Yours** | A burst of light when you have gathered it | done |
| 34 | **How long yet** | A ring that closes while you gather | done |
| 35 | **Reduce Motion** | Every effect at rest: light, without movement | done |
| 36 | **While you ride** | Hide While Mounted | done |
| 37 | **As far as the camera** | Farther out with the camera, the sparkle is smaller with the world | done |
| 38 | **Slow machines** | Where the game runs slowly the effects are drawn half as often | done |
| 39 | **Nothing done twice** | A look at the same thing in the same state does no work | done |
| 40 | **Looked over** | Coming, going, gathering and riding, in one walk | done |

### E. What you gathered

The bags know how much. Nobody knows how well.

| Cycle | Name | What it is for | State |
|---|---|---|---|
| 41 | **A tally** | Each herb, vein, chest and corpse you took is counted, for this character | done |
| 42 | **Today** | /sparkle today: what you gathered since you logged in | done |
| 43 | **A page for it** | Sparkle: Gathered, the most first | done |
| 44 | **By the hour** | How many an hour, leaving out the time you did something else | done |
| 45 | **What it taught you** | Skill gained is counted and said with the rest | done |
| 46 | **Nothing left to learn** | Herbs and ore that teach you nothing more can be dimmed | done |
| 47 | **The first of its kind** | The first time you gather something new is a small occasion | done |
| 48 | **Where you found them** | The zone each came from, and the best one | done |
| 49 | **Room in your bags** | Bags full: said on the thing before you gather it | done |
| 50 | **Looked over** | The tally kept small, and kept right | done |

### F. What you passed

A list with names and yards, and no reasons.

| Cycle | Name | What it is for | State |
|---|---|---|---|
| 51 | **Where it is** | The zone, for what is too far to give in yards | done |
| 52 | **How long ago** | 2 h ago, 3 days ago | done |
| 53 | **Why you left it** | What you could not take then says what it asked for | done |
| 54 | **Now you can** | Your skill has reached what you passed: told once | done |
| 55 | **Only what you want** | Remember chests only, or everything | done |
| 56 | **All of it on the route** | One button puts all that is near on My Route | done |
| 57 | **As long as you like** | Kept for 1 day, 3, 7 or 30 | done |
| 58 | **It is gone** | A chest you go back to that is no longer there comes off the list | done |
| 59 | **Passed again** | How often you have walked past the same thing | done |
| 60 | **Looked over** | The list as one thing: order, length, words | done |

### G. Loot wisps

Pretty, and it could tell you something.

| Cycle | Name | What it is for | State |
|---|---|---|---|
| 61 | **How many** | x3 on the icon that flies | done |
| 62 | **One wisp for a heap** | Ten pieces of one thing are one wisp | done |
| 63 | **Leave the junk** | No wisp for gray items, if you like | done |
| 64 | **Its name as it lands** | The item's name over the bag, in its quality's color | done |
| 65 | **Your last free slots** | Three or fewer left: the number on the bag as it lands | done |
| 66 | **A sound for something rare** | Only for a Rare item or better | done |
| 67 | **Tails** | Specks, Stardust or none | done |
| 68 | **Straight home** | A straight flight; and with Reduce Motion none, only the glow | done |
| 69 | **Where your bags are** | Where wisps land can be chosen, for a UI without a bag bar | done |
| 70 | **Looked over** | Twelve things at once, in every mix of settings | done |

### H. Alerts

One beep for everything.

| Cycle | Name | What it is for | State |
|---|---|---|---|
| 71 | **More sounds** | Five more of the game's own | done |
| 72 | **As loud as you like** | Alert Volume | done |
| 73 | **Say its name** | The name spoken aloud, by the game's own text to speech | done |
| 74 | **A rumble for each kind** | Herbs, ore, chests and quests feel different in the hand | done |
| 75 | **How soon again** | How long the same thing keeps quiet | done |
| 76 | **Not in a fight** | Alerts can rest while you fight | done |
| 77 | **Only what you can take** | No alert for what you cannot gather | done |
| 78 | **Rare finds** | Black Lotus is always worth a sound | done |
| 79 | **Seen, not heard** | A soft flash at the screen's edge | done |
| 80 | **Looked over** | Alerts that come together, and none twice | done |

### I. Fishing and threat

Two alerts that knew one thing each.

| Cycle | Name | What it is for | State |
|---|---|---|---|
| 81 | **The lure** | Your lure is about to run out | done |
| 82 | **What you caught** | Fish counted with the rest | done |
| 83 | **Got away** | Casts, and how many gave something | done |
| 84 | **Before it turns** | A light rumble as you come near to pulling threat | done |
| 85 | **Who it is** | The enemy's name on the screen | done |
| 86 | **The tank's side** | A tank is told of an enemy lost | done |
| 87 | **A red edge** | Threat seen at the screen's edge | done |
| 88 | **Not for the weak** | No threat alert for enemies far below your level | done |
| 89 | **Voices too** | Speech is turned down with the music while you fish | done |
| 90 | **Looked over** | A fight and an hour's fishing, played through | done |

### J. The whole

Everything above, and someone who has just installed it.

| Cycle | Name | What it is for | State |
|---|---|---|---|
| 91 | **On this patch** | Where the game closes the waypoint, its settings are not in the way | done |
| 92 | **On and off** | A key and /sparkle on, off | done |
| 93 | **Two more keys** | Add the nearest passed chest to My Route; say what is in front of you | done |
| 94 | **Why does nothing sparkle?** | /sparkle check goes through everything that can be wrong | done |
| 95 | **The first time** | One line in chat at the first login, and never again | done |
| 96 | **In other languages** | Everything above with German names and no English word to go by | done |
| 97 | **By gamepad** | Every key in the binding list, every page reachable | done |
| 98 | **An evening** | Speed and memory over four hours | done |
| 99 | **The words** | README, commands and options say what is so | done |
| 100 | **The end** | One sitting from login to logout with all of it | done |

## Choices

- **1.** The numbers are Classic's. Where Forever gave a plant or vein another, it is learned from the cursor; the skill it asks for is then not known, and not said.
- **2.** On to begin with, for everybody: it is the point of this version. One click under Sparkle: Names turns it off.
- **3.** Who has it on Hide will now see fewer veins. That is what the setting says it does.
- **5.** One too hard to skin still sparkles: the line says why you leave it.
- **6.** The list of picks and knives is the first game's. If you mine with something that is not on it, Sparkle sees that and never says so again.
- **9.** On to begin with. It was an Other Object before, which shows only with Include All Interactable Objects.
- **11.** Off to begin with: the outline is enough in most places.
- **20.** Three parts at most on the line. What stops you comes before how far it is.
- **33.** On to begin with; it lasts 0.7 s and covers nothing.
- **34.** Off to begin with, since the game has a cast bar.
- **47.** "The first in your tally", not "your first ever": Sparkle has only counted since 1.7.0.
- **91.** A waypoint look set on 1.60.1 stays in the saved file; it is only not shown.
- **96.** Sparkle's own words stay English, as the other Patchwerk addons' do.
<!-- choices -->

## To look at in the game

None of it has been seen in the game. What to look at, by cycle:

- **1.** A new herb or vein of Forever's own (Starsilver Vein, Demonsage): does `/sparkle status` call it Ore or Herb?
- **2.** The second line under a vein: readable, and not in the way?
- **4.** `/sparkle debug` on a vein too hard for you: does its tooltip have a red line? (Nobody has seen yet whether the game gives an object a tooltip here. Without one the table is used.)
- **7.** A locked footlocker: is Locked said?
- **8.** A quest object: is the count on it the right one?
- **9.** Cast a line: does the bobber ripple, and at the right height?
- **11.** Name Backdrop in Winterspring or Dun Morogh.
- **21.** All six new effects, by Preview Sparkle: which are worth keeping?
- **23.** Runes: does the ring lie flat, and turn the right way round (not mirrored)?
- **29.** Share Your Looks: does the box open over the options window, and does Ctrl+C work in it?
- **33.** Burst When Gathered: does it come at the right moment and place?
- **58.** Go back to a chest that was opened: does it come off the list, and never one that is still there?
- **73.** Say The Name: does a voice speak, and is it fast and loud enough?
- **79.** Flash The Screen Edge: soft enough, and behind the interface?
<!-- look -->

## The end

All hundred are built, each with its check in `tools/sparkle_cycles.py` and its own commit on the branch `sparkle-cycles-100`, as Sparkle 1.7.0 (not released).

What the checks are: the addon run against a stand-in for the game (`tools/wowstub.lua`), not the game. They show that it does what was meant when the game answers as its own source says it does. They cannot show what it looks like, sounds like, or whether the game answers so. That is the list above.
