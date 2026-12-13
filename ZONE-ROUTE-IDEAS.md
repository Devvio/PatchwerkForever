# Zone quests: features, UX and wow factor

Planned on 2026-11-29, on top of `ZONE-ROUTE-BLUEPRINT.md` (milestones 1 and 2 built, the window and Shift-click on map and globe). U1, U2 and U3 were built on 2026-11-29 (untried in game); the rest is not built. Scope: the zone quests and how the Globe shows them.

Size: **S** a few hours' work at most, **M** a solid piece, **L** a milestone of its own.

## Features

| # | Feature | What you get | Size | Needs |
|---|---|---|---|---|
| F1 | **Start Route: Clear Zone** | The planner (blueprint milestones 3 and 4): pickups, objectives and hand-ins in a sensible order, followed as a "Zone" focus | L | |
| F2 | **Level Fast** | XP for the travel it costs; says what it skipped (milestone 5) | M | F1 |
| F3 | **Tick quests in or out** | Leave out a quest you dislike, put in a group or dungeon one | S | F1 |
| F4 | **Where does it start?** | Click a quest in the window: the giver's name, and the route takes you there | S | |
| F5 | **This chain only** | Route one chain from its next step to its reward | M | F1 |
| F6 | **Rewards** | Item rewards in the tooltip, upgrades marked; filter to chains that give gear | M | to check: whether the game gives rewards for a quest not in your log |
| F7 | **Which zone next** | A list of zones ranked by the XP in your range | M | speed of reading every zone |
| F8 | **Dungeon run sheet** | Every quest for one dungeon, its prerequisites, and a route to collect them first | M | F1 |
| F9 | **With your group** | Who else has a quest; route the ones you share first | L | addon messages between players |
| F10 | Flight paths, breadcrumbs, hearthstone | The blueprint's extras (milestone 6) | M | F1 |

## UX

| # | Change | Why | Size |
|---|---|---|---|
| U1 | **Hide what is not really offered** (holiday and promotion quests) | Seen in the data: "Winter's Presents", "Welcome!" listed as available without Questie | M |
| U2 | **One line for repeated names** ("The Great Outdoors" ×4) | Four identical rows read as a fault | S |
| U3 | **PvP quests named as PvP**, not "dungeon" | Warsong Gulch quests are listed as dungeon | S |
| U4 | **Folding chains and sections**, remembered | The Barrens is a very long list | S |
| U5 | **Tabs or filter buttons**: Now, Chains, All | Most visits ask "what can I do now?" | S |
| U6 | **Search box** | Find a quest by name | S |
| U7 | **Distance and giver** on each "now" row | Choose without hovering | S |
| U8 | **Zone picker in the window** | Change zone without the map | S |
| U9 | **Resize and dress the window** in the family's parchment | It is plain next to the options window and the globe | M |
| U10 | **Gamepad: move through the list** | The key opens it; the rows need a cursor | M |
| U11 | **No hitch** | Read the zone over several frames, keep the result until something changes | M, do if you see a stutter |
| U12 | **Escape closes the window first**, then the globe | Both close together now | S |

## Wow factor

| # | Idea | What it looks like | Size | Needs |
|---|---|---|---|---|
| W1 | **The zone fills with ink** | On the globe, a zone's outline is washed in as you finish its quests; a finished zone gets a wax seal | M | a seal drawing from you |
| W2 | **Givers on the globe** | Shift-click a zone and its "!" marks appear on the ball, popping in one after another; point for the quests | M | |
| W3 | **Route preview flight** | "Preview" draws the planned route stroke by stroke while the globe glides along it | M | F1 |
| W4 | **Chain constellations** | Hover a chain in the window: its steps light up across the globe, joined in order, numbered | M | W2 |
| W5 | **Story cards** | Finishing a chain shows a parchment card: its name, the steps, the XP, the time it took | M | |
| W6 | **The journey so far** | A thread on the globe through the places you handed quests in, in order: your levelling as a drawn line you can replay | L | recorded from now on only |
| W7 | **Zone title card** | Entering a zone: its name in storybook lettering, "29 quests to take, 3 chains" fading out | S | |
| W8 | **Progress ring** | A ring of stitches round the zone's name, filling with each hand-in | S | |

## Suggested order

1. **Trust the list:** U1, U2, U3. The planner would otherwise route you to quests that are not there.
2. **The planner:** F1, then F3 and F4.
3. **First wow:** W2 and W4. They work from the list alone and show off the globe.
4. **Comfort:** U4, U5, U7.
5. **Then:** F2, W3, W1.

My pick for the most effect for the least work: **W2**, **W7** and **F4**.

Left out on purpose: quest text and guide prose (QuestieDB gives little, and other guides' text is not ours to copy), and anything that accepts or turns in quests for you.
