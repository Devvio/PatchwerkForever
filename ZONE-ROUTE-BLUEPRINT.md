# Blueprint: zone quest routes

Asked for on 2026-11-29: take QuestieDB's quest data, focus on every quest in one zone (by level, chains and so on) and route them. Interviewed the same day; the answers are in the table at the end.

**Milestone 1 (the zone list, `ZoneList.lua`, `/thread zone`) was built on 2026-11-29**; it passes `tools/lua_zone.py` and was tried outside the game on the installed QuestieDB 1.1.7 data, not yet in the game. Milestones 2 to 6 are not built. Seen in the real data: without Questie running, some holiday and promotion quests show as available (Winter's Presents, Welcome!), and some quests appear several times under one name (The Great Outdoors).

**Milestone 2 (the window, `ZoneWindow.lua`, and the Shift-click) was built on 2026-11-29**, passing `tools/lua_zone.py`; untried in the game. Left for milestone 3, when they would do something: the tick boxes for group and elite quests, the two modes and Start Route. `/thread zone` now opens the window; `/thread zone text` says the summary.

**Milestones 3 and 4 (the planner `ZonePlan.lua`, following it `ZoneRoute.lua`, Start Route, ticking quests in and out) were built on 2026-11-29**, passing `tools/lua_zone.py`; on the real Barrens data at level 15 a plan of 64 quests and 183 steps took 0.7 s outside the game. Untried in the game. Not built of these: numbered marks on the map, and real travel times for the next stops (distances are straight lines). Milestones 5 (Level Fast) and 6 (extras) are not built.

## What you get

1. Shift-click a zone on the continent map. A small window opens for that zone.
2. It shows what is there for you: how many quests you can take now, how many are locked behind a chain, the level spread, and the chains.
3. Pick **Clear Zone** or **Level Fast** and press **Start Route**.
4. The route focus becomes **Zone**. The trail, step text and tracker section lead you through pickups, objectives and hand-ins.
5. It updates quietly as you accept, finish and abandon quests and level up.

## Where it lives

Inside **Routes (Thread)**. It needs QuestieDB installed; without it the window says so and nothing else changes. Tracker (Thread) is optional and shows the stops if present. My Route is never touched.

## Where things stand

| Have | Missing |
|---|---|
| `QuestDB.Spots` (giver, turn-in and objective spots, also for quests not in your log) | A list of a zone's quests |
| `Takeable` in `QuestieDB.lua` (level, race, class, prerequisites) | The reason a quest is locked, for showing it |
| `QuestDB.Givers` walks every quest id | Quest XP (`Support.Get('QuestXP').db[id]` = level, XP) |
| `Guides.ShortOrder` (nearest, then nearest) | An order that respects pickup, then objectives, then hand-in |
| Guide readers and Focus: a new reader is offered as a focus by itself | A `zone` reader |
| `Journey.lua` travel times, `Flights.lua` known points | Anything on the continent map that takes a click |

## Which quests

**A quest belongs to a zone** when its giver, turn-in or an objective stands there, or `zoneOrSort` names the zone (or an area inside it). `zoneOrSort` alone is not enough: class and some other quests are filed under a category.

**Sorted into:**

| Group | Meaning | In the route |
|---|---|---|
| Now | can be taken now | yes |
| Carried | already in your log, with something to do here | yes |
| Later in a chain | its prerequisite is in the plan | yes, after the prerequisite |
| Too high | needs a higher level than the range allows | listed only |
| Group, elite, dungeon | | listed, off; tick to include |
| Locked | skill, reputation, a quest from elsewhere | listed with the reason |
| Done | already handed in | counted only |

**Level range ("Your range"):** not grey, up to 3 levels above you. The window lets you widen it.

**Quests carried from other zones** are ignored. When the log is too full to take more, you are told.

## The two modes

**Clear Zone:** every quest in the range, chains followed to their end.

**Level Fast:** XP for the time it costs. Each quest, or chain as a whole, is scored as XP divided by the extra walking it adds plus a rough allowance per objective. Poor ones are dropped, and the window lists what was skipped and why. A chain is never half-dropped: either the part worth doing is kept from its start, or none of it.

The first version's allowance is crude (it knows nothing of mob difficulty), so it will be wrong at times. The numbers are kept in one place to tune after playing.

## The planner

A new file with no game functions (`ZonePlan.lua`, checked outside the game like `Planner.lua`).

- **Steps:** each quest becomes *accept*, one step per *objective*, and *turn in*.
- **Rules:** accept before objectives, objectives before turn-in, a prerequisite's turn-in before the next accept, and never more quests than the log holds.
- **Places:** an objective with many spawn points is reduced to a few clusters; the route picks the one that fits.
- **Order:** start with a nearest-next pass that obeys the rules and favours finishing what is at hand, then improve it by moving and reversing runs of steps where that shortens the trip.
- **Grouping:** steps within a short walk of each other are one stop ("Turn in 2, accept 3").
- **Distances:** straight lines while ordering, the real travel time for the next few stops. This keeps it fast. Walls and water can make a straight-line order poor; check in Thousand Needles and the cities.

## Replanning (quietly)

- Replans on quest accepted, objective finished, turned in, removed, and level up. Not on movement.
- The stop you are walking to stays first unless another order is clearly better.
- A quest you abandon is left out until you start the route again.
- A stop you skip is left out for this session.

## The window and the map

- **Opening:** Shift-click the highlighted zone on the continent map. Also `/thread zone` (the zone you are in) and a key binding, so it can be reached without a mouse.
- **In it:** zone name, level range, the counts by group, a scrolling list of chains and single quests (with level and XP), tick boxes, the two modes, Start / Stop.
- **While running:** the zone's next stops are numbered on the map, as My Route's are.

**Risk, to be checked first:** an addon can watch the map's click but may not be able to stop the zoom that comes with it, and changing the map from addon code can cause "action blocked" errors. If the click cannot be kept from zooming, the window simply opens over the zoomed zone map, which shows the same zone.

## Extra steps

| Extra | What it does | To check |
|---|---|---|
| Flight paths | Adds a stop at a flight point in the zone you do not have | uses `Flights.lua` |
| Breadcrumbs | Lists quests elsewhere that lead into the zone; optional first steps | `breadcrumbs`, `breadcrumbForQuestId` |
| Hearthstone | Suggests the zone's inn; uses the hearthstone for a long return | whether QuestieDB marks innkeepers |
| Next zone | When done, names the zones with the most XP in your range | speed of scoring every zone |

## To find out while building

- Whether QuestieDB's spawn points line up with Forever's maps (assumed so far).
- How to tell group, elite and dungeon quests for a quest not in your log (quest flags, the NPC's rank, the game's quest tag).
- Whether the XP table holds the full reward, and how the game reduces it for a quest below you.
- What a big zone costs to plan. If it stutters, spread the work over several frames.

## Milestones

1. **Zone list:** the data, the groups, the chains, `/thread zone` printing a summary. Check: `tools/lua_zone.py` with a stand-in QuestieDB. In game: does the list match what you find in one zone?
2. **Window:** the window and the Shift-click on the map.
3. **Planner:** `ZonePlan.lua` with Clear Zone, checked outside the game (rules never broken, shorter than nearest-next).
4. **Following it:** the `zone` reader, focus, map numbers, replanning, saved per character.
5. **Level Fast.**
6. **Extras:** flight paths, breadcrumbs, hearthstone, next zone.

Milestone 1 is worth playing on its own and shows whether the data can be trusted before the planner is built on it.

## Your answers

| Question | Answer |
|---|---|
| Purpose | Both: Clear Zone and Level Fast, selectable |
| Levels | Your range |
| Where | World map: a small window from the zone on the continent map |
| Opening it | Shift-click; a normal click zooms as now |
| Replanning | Update quietly |
| Group, elite, dungeon | Listed, off |
| My Route | Separate "Zone" focus |
| Other zones' quests | Ignored, with a warning when the log is full |
| Level Fast | XP for the travel it costs |
| Addon | Inside Routes |
| Extras | Flight paths, hearthstone, breadcrumbs, next zone |

Chosen by me, change if wrong: "your range" reaches 3 levels above you; the saved list is per character; `/thread zone` and a key binding besides the Shift-click.
