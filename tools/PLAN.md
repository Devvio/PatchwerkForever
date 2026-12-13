# Our own route planner: plan

Goal: a route planner for WoW Forever that is ours end to end: map data made from the
game's own files by our tools, a planner written by us, shipped as its own addon. No
MelloUI code or data in it.

**Where it stands (2026-11-18):** Routes (Thread) 1.1.0 is live on CurseForge, out of beta since 1.0.0.
This file is the planner's plan, the log of its early versions (to Routes 0.12.0) and of the checks
against other addons' updates. The quest tracker's plan is `PLAN-tracker.md`; what came later is in
`ROADMAP.md`, `POLISH.md`, `TRACKING-BLUEPRINT.md` and each addon's CHANGELOG.

**Two tracks under one parent (2026-11-12, later the same day; the user's design and names):**
Patchwerk Forever is the parent (the base). **Stitch** is for third-party addons: fixes and
additions sewn onto Console Port and MelloUI. **Thread** is first-party: tools made by us. The user
chose Thread as the tools' name in place of Wayfarer, the tools under the parent (they need the
base), the sparkle split from the route planner, and MelloUI Route's additions under Stitch.
- Folders: `PatchwerkForever_Stitch_ConsolePort`, `_Stitch_MelloUI`, `_Stitch_MelloUIRoute` (each
  2.0.0); `PatchwerkForever_Thread_Routes` with `_Kalimdor`, `_EasternKingdoms`, `_ZephrasIsle`
  (0.11.0; `/thread`, `/pft`; saved `PatchwerkForever_Thread_RoutesDB`; map data global
  `PatchwerkForever_Thread_RoutesData`; bindings `PATCHWERKFOREVER_THREAD_GO/_STOP`);
  `PatchwerkForever_Thread_Sparkle` (0.11.0; `/sparkle`, `/pfs`; saved
  `PatchwerkForever_Thread_SparkleDB`; binding `PATCHWERKFOREVER_SPARKLE_IGNORE`).
- The base's new `Tools.lua` is what Wayfarer's Core.lua and Settings.lua were, made general:
  `PatchwerkForever:Tool(addon, ns, spec)` gives a tool `ns.Print/Try/On/Get/Set/OnSetting/RGB/
  OpenSettings`, and at login the base makes the tool's pages from `ns.settings` as sub-pages of
  its own (Routes (Thread), Thread: Trail, Sparkle (Thread), Sparkle: Names, five Sparkle kinds,
  Sparkle: Behind My Character). Each tool lists `Link.lua` first; every later file starts with
  `if not ns.linked then return end`.
- The sparkle reads the route planner's `nodeKinds` when that tool is installed, else goes by the
  game's cursor alone.
- Tools: `build.py` takes away a folder in the game that it built and the repository no longer
  has; `build_check.py` tries the build tool on a scratch copy; `release.py` has six projects
  (patchwerk, consoleport, melloui, melloroute, routes, sparkle); `art.py` draws six icons;
  `media.py` writes each picture to the tool that uses it; `carry_tracks.py` splits the old
  saved file into the two tools' (game closed) and renames bindings.
- Passes: luacheck on all nine folders, `lua_patchwerk.py`, `lua_shell.py` (the base with both
  tools: 72 settings, 10 sub-pages), `lua_trips.py`, `lua_journeys.py`, `build_check.py`,
  `release.py`. Built into the game the same day, with the game closed: nine folders written,
  the seven old ones taken away; `carry_tracks.py` carried the user's saved data over (9 route
  settings, 22 herb and ore spots, 11 sparkle settings; the old saved file is left).
- Icons: the user made six pictures from the prompts in `art/PROMPTS.md` (written to match the
  art of the first listing); they are `art/<folder>/icon.png` and replace the drawn icons.
- Confirmed in-game (2026-11-12, after a full start): all the addons load, with
  their icons and settings pages. So Forever's addon list does show
  `## IconTexture`, and sub-pages of several addons under one parent page work. Not heard one
  by one: `/thread config` and `/sparkle config` opening their own page, a route and a sparkle
  in play under the new names, each Console Port fix.
- Two things from a look at it in the game (2026-11-12): the Stitch options were not found where they were, a
  section of the parent's first page, so each Stitch now has a sub-page of its own ("Console Port (Stitch)");
  and a screenshot of the addon list showed the three map data folders standing outside the Patchwerk
  Forever group with their titles cut off. Forever's addon list goes by a `## Group:` line in the TOC (set by
  the client from names and dependencies when absent; read in Blizzard's AddonList.lua): every TOC now says
  `## Group: PatchwerkForever`, and the map data titles are "Routes (Thread) map: Kalimdor" and so on.
  Both built into the game; neither seen there yet.
- Checked against the addons updated on 2026-11-12 (asked for): MelloUI 2.1.44 to 2.1.48 and RestedXP Guides
  v4.11.36; Console Port (3.3.13) and EllesmereUI (9.8.4) had not changed. MelloUI's Route files, its game menu
  button and its guide hookup are untouched (diffed tag to tag in a blobless clone, data files never fetched).
  One thing mattered: since 2.1.46 MelloUI keeps a profile for each character and a profile carries which
  modules are on, so the trim's account-wide "seen" list would have left another character untrimmed. It is
  kept for each profile now (`seenIn`), checked by pretend logins in `lua_patchwerk.py`; not tried in the game
  (the user does not run MelloUI). RestedXP still sets `RXPG_ARROW.element` with zone, x, y, wx, wy, instance.
  Also in the repository now: the CurseForge uploader (`upload.py`, `upload_check.py`, `curseforge.json`, the
  CI workflow), and Patchwerk's flavour text at the top of each README.
- Checked against the addons updated by 2026-11-14 (asked for): MelloUI 2.1.48 to 2.1.51,
  EllesmereUI 9.8.4 to 9.8.5, DungeonJournal 2.0.4 to 2.0.5; Console Port (3.3.13) and RestedXP Guides
  (v4.11.36) had not changed. Nothing of ours needed a change. MelloUI: every one of the 68 names the two
  Stitches lean on is still defined, and no line defining one was taken away or changed (tag to tag in a
  blobless clone, data files never fetched); Route.lua gained `M.Taxis` and `Beacon.Area` only, no module was
  added (its new gamepad support, 2.1.49, is core code, not a module the trim would meet), and the game menu
  entry is still `MelloUIGameMenuEntry`. DungeonJournal: all eight names the reader reads are there with the
  same shapes; its 2.0.5 fix (profession quests only for characters with the profession) sits inside
  `QuestMatchesFaction`, which the reader already asks, so the list follows it. EllesmereUI has no old copy
  to compare with: only the names we use were looked for (`EllesmereUI_GameMenuButton`,
  `EllesmereUI_UnlockMenuButton`, the folder `EllesmereUIQuestTracker`), and they are there. None of this was
  tried in the game.
  Asked the same day whether the addons have since done what the Stitches do: no. Console Port has no release
  after 3.3.13 (30 Oct), and the two changes on its main branch since are a ring skin lookup and the MoP
  spellbook flyout. MelloUI's Route.lua gained only `M.Taxis`, `M:DistanceLineText` and `Beacon.Area` between
  2.1.40 and 2.1.51, so none of the Route additions is native; its game menu entry is still placed under
  Options or the Shop with no regard for EllesmereUI's two buttons, and EllesmereUI's code does not name
  MelloUI. Nearest to an overlap: MelloUI's Nearest Quest First and Nearest Turn In (2.1.50) beside our quest
  run.
- Checked against the addons updated by 2026-11-15: MelloUI 2.1.51 to 2.1.52, EllesmereUI 9.8.5 to 9.8.6,
  DungeonJournal 2.0.5 to 2.0.7; Console Port 3.3.13 and RestedXP v4.11.36 unchanged. Nothing of ours needed a
  change. MelloUI 2.1.52 takes its quests from the player's Questie and ships no quest data of its own: Route.lua
  lost `Needed.*`, `Beacon.GameElsewhere` and `M:ItemFirst` (none of them ours to use); `M:ObjectivePlaces` and
  `MelloUI:QuestTurnIn` keep their shapes but answer nil without Questie, and the quest run then falls back to
  `C_QuestLog.GetNextWaypoint` as before. (`MelloUI:QuestTurnIn` lives in MelloUI_QuestList, which the trim
  unticks, so with the trim on the quest run always uses the game's waypoints for turn-ins; that was so before.)
  New modules QuestMoments and MaxDps: the trim switches them off once, as any module an update adds. The game
  menu entry now makes room for Polestar's button only, still not EllesmereUI's, so our fix stays. Changelog has
  no Route entry beyond dropping the First: loot line. All 68 MelloUI names still defined. DungeonJournal: the
  eight names are there (`FDJ.QuestMatchesFaction` still exported). EllesmereUI: both menu button names and
  `EllesmereUIQuestTracker` there. None of this was tried in the game.
- Checked against the addons updated by 2026-11-17 (asked for): Console Port 3.3.13 to
  3.3.14 (its first release since 30 Oct), MelloUI 2.1.52 to 2.1.58, EllesmereUI 9.8.6 to 9.8.8, DungeonJournal
  2.0.7 to 2.0.9; RestedXP v4.11.36 unchanged. Nothing of ours needed a change. Console Port: of the 31 files
  changed none holds the bindings, `db.Radial` or the CPAPI calls the Stitch makes (`GetBindingAction`,
  `SetBinding`, `GetInventorySlotInfo`, `LinkEnv`, `Log`). New on Forever: it watches
  INPUT_DEVICE_INTERFACE_TRANSITION (`CPAPI.IsNativeNavigationActive`, `OnNativeNavigationChanged`), and its game
  menu ring and mouse handling now default on but stand aside while the game's own gamepad interface is up.
  Only the mouse and the menu ring listen to that event, so ConsolePort_World's loot window and aura rows are
  still set up once, and InputStyle.lua stays. Its game menu default does not touch the Open Game Menu
  Directly fix (that one is about the escape chain and GamePadCursorAutoEnable). Group loot rolls in the quick
  menu now show on Forever too (`IsRetailVersion` in place of `IsModernVersion`). MelloUI: every name the two
  Stitches lean on is still defined (`M.Ground.SEG`, `OPENB`, `grids`, `SWIM_REAL`, `M.ClipToCircle` among
  them), and no line defining one was taken away in Route.lua, Core.lua or Config.lua (blobless clone, data
  files never fetched). Its game menu entry still makes room for Polestar's button only, so our EllesmereUI
  fix stays. New modules RolePicker, QuestTrackerPad and the Oldschool kit: the trim switches them off once.
  MelloUI 2.1.55 added its own "Controller Forever" support with a Bindings.xml of its own. DungeonJournal:
  the eight names the reader reads are there with the same shapes (`FDJ.TurnInSpotFor`,
  `FDJ.QuestMatchesFaction`, `trackedDungeons` on the character's saved table). EllesmereUI: both menu button
  names and `EllesmereUIQuestTracker` there. None of this was tried in the game.
- Checked against the addons updated by 2026-11-26 (asked for: "go through the stitches"): Console Port 3.3.14
  to 3.3.16, MelloUI 2.1.58 to 2.1.89, EllesmereUI 9.8.8 to 9.9.5, DungeonJournal 2.0.9 to 2.1.7.
  Console Port needed two fixes (Console Port (Stitch) 2.4.0): `CPAPI.GetBindingAction` now answers a question
  about the regular context with the native binding when the regular one is empty, so the conflict sweep would
  have taken every native binding for a conflict (none had been cleared in the user's save); the Stitch now asks
  the game's own `GetBindingAction` per context (`env:BindingIn`). `ConsolePortTargetFriendly/Hostile` are gone
  (the targeting modifiers took their place), so Targeting.lua was removed, and the two modifiers are no longer
  listed twice. 3.3.16 also mended the menu ring's missing buttons and clears the other context on a bind
  itself (`ClearSharedContext`); both of our fixes for those stay for an older Console Port and do nothing.
  DungeonJournal: nothing errors, but Dungeon Journal (Stitch) 1.3.0 now uses its `QuestTurnedIn`,
  `QuestCountsForCharacter`, `IsQuestUnavailable` and `RPGQuestHidden`, gives no accept stop to a quest started
  by an item (`startItem`), passes over `itemStep` chain entries (start spot from `QUEST_PREREQ_DETAILS`), and
  ignores the arrow's `corpse` spot. MelloUI and EllesmereUI: every name both MelloUI Stitches use is there with
  its shape; the game menu entry still makes room for Polestar only. Left as they are: the hidden GroupMoment
  module (not switched off by the trim) and the guide preview starting from the step's spot when MelloUI follows
  the step's quest (2.1.63). None of this was tried in the game.
- Checked against the addons updated by 2026-12-12 (asked for: "check on our stitches. check for updates"):
  Console Port 3.3.20 to 3.3.22 (installed, and the newest release), DungeonJournal 3.0.2 to 3.0.7 (installed),
  MelloUI 2.1.89 to 2.1.122 (from GitHub only: MelloUI and EllesmereUI are no longer in the game's folder).
  Nothing changed in our files. Console Port: every name the Stitch uses is there; the files it hooks
  (`ConsolePort/Utils`, `ConsolePort_Menu`, `ConsolePort_World`) did not change; the bindings lists only gained a
  `paging` flag. Since 3.3.21 Console Port itself leaves the game's bag bar and micro menu alone on Forever until
  its toolbar takes them, so `BlizzardBars.lua` finds nothing to put back there and stays for older versions.
  DungeonJournal: every name `Reader.lua` reads is there with its shape, and the journal's arrow is back
  (`WaypointArrowTarget`, `SetWaypointArrow`, `ClearWaypointArrow` in `Systems/MapMarkers.lua`). So the Stitch's
  own two are not filled in, and the journal's `SetWaypointArrow` drops a spot put on its map unless
  `ARROW_MANUAL` is set (nothing sets it) or it is a Sleeping Bag spot: with 3.0.7 a spot put on the journal's
  map no longer comes first in the list, which 1.3.2 was made for. The list follows the journal's arrow again,
  as with 2.x. Fixed the same day as Dungeon Journal (Stitch) 1.3.3: `Reader.lua` listens after the journal's
  own two functions (`hooksecurefunc`, only when both are there), and the spot put on the map leads ahead of
  the journal's arrow until it is skipped or taken off; checked in `lua_patchwerk.py`, untried in the game.
  MelloUI: every name both Stitches use
  is defined in `Route.lua`, `Guides.lua` and `Core.lua` with the same arguments; its game menu entry still makes
  room for Polestar only. Read from code; none of it tried in the game.
- Routes (Thread) 0.12.0: RestedXP read ahead, and the step said on screen (asked for 2026-11-12: route by
  the upcoming RestedXP steps, and a floating text that describes the step when the route changes; of the
  interview all four read-ahead parts were taken, the step then the route for the words, upper middle and
  configurable, every new destination).
  - `Guide.lua` reads RestedXP as it runs: `RXP.currentGuide.steps`, `RXPCData.currentStep`, each step's
    elements (`tag`, `text`, `completed`, `skip`, and for a place `zone/x/y` or `wx/wy/instance`), and the
    arrow's element only while the arrow is shown (hidden, it keeps its last spot: that was a fault before).
    With none of that to be found it falls back to the arrow's spot. RestedXP is CC BY-NC-SA: read, never copied.
  - `Route.lua`: the search is a function of its own (`Search`), with a queue behind the main search for ways
    that can wait (`ns.SearchLater`); `dest.walkOnly` for a fly step; a fresh destination is described once its
    route is known. `Ahead.lua`: the ways between the next steps, drawn fainter (`ns.ahead.legs`), the first
    handed over as the route when a step is done where it was (`Ahead.Take`). `Float.lua`: the words on screen.
  - Passes the pretend session with a stand-in guide (a route to the step, two ways found ahead, the handover
    with no search, a fly step walked to, a hearthstone step said and not routed, two steps at one place, the
    words going out and coming back).
  - Confirmed in-game (2026-11-12, after a full start, with a guide running): the step's words appear
    on screen and the fainter trail runs on ahead. So RestedXP's `RXP` table and its
    steps are there as read. Not heard one by one: the handover with no pause when a step is done, a fly
    step walked to, a hearthstone step said and not routed, and whether the size and place of the words suit.
Below, read Wayfarer, `PatchwerkForever_Wayfarer` and `/wayfarer` as Routes (Thread) and its names;
the log keeps the names things had when it was written.

**Name (2026-11-12): "Patchwerk Forever: Wayfarer".** It was "Wayfinder Forever" until then; CurseForge
already has an addon of that name, so it was renamed for the upload. Folders
`PatchwerkForever_Wayfarer` and `_Kalimdor`, `_EasternKingdoms`, `_ZephrasIsle`; saved data
`PatchwerkForever_WayfarerDB`; commands `/wayfarer` and `/pfw`. Below, the log keeps the old name
where it was written before the change: read Wayfinder, `WayfinderForever` and `/wayfinder` as the
new ones. A copy from just before the rename is in `backup/wayfinder-before-rename/`.

**Where it all is (moved 2026-11-12, as asked):** the repository is
`G:\Dev\patchwerk-forever` (addons/, tools/, release/), out of the game's folder. The game's
`Interface\AddOns` no longer holds junctions: `python build.py` writes the addons there from
`addons/`, file for file, with a line `## X-Build: <commit>` in each TOC; `python build.py watch`
does it on every save. Edit in the repository, build, then /reload (or start the game again when
the build says so). The tools find `addons/` from where they are; only the game's own path
(`G:/Games/World of Warcraft`) is written into them. The build tool passed its tries on a scratch
copy and built the real folders; the game has NOT been started on the built folders yet.

**Patchwerk Forever split into a base and parts (2026-11-12, as asked; the user's choices: one
part per addon it fixes, separate CurseForge projects, Wayfarer standalone but sharing the look,
icons drawn by the tools and replaceable):** `PatchwerkForever` 2.0.0 is the base (Core.lua,
Settings.lua: the global `PatchwerkForever`, the settings page made at login, `/patchwerk`, saved
data still all in `PatchwerkForeverDB`). The fixes moved, unchanged but for their first lines, to
`PatchwerkForever_ConsolePort`, `PatchwerkForever_MelloUIRoute` and `PatchwerkForever_MelloUI`
(each 2.0.0; `Link.lua` first, `## Dependencies: PatchwerkForever` and the addon it is for). The
base tells someone once when Console Port or MelloUI runs and its part is not installed. The
one-time carry-over of settings from before 1.0.0 is gone. Wayfarer is 0.10.1: only its icon
changed. Art: `python art.py` draws an icon family (64 x 64 `Media/icon.tga` per addon, 512 x 512
`release/<folder>/logo.png`, `release/art-preview.png`); a PNG in `art/<folder>/` replaces or adds
a picture and is converted on every build. `python release.py` now builds five projects, each with
a summary and notes on what to set on CurseForge. `python lua_patchwerk.py` plays logins of the
base with and without parts. Passes here; built into the game. Confirmed in-game
(2026-11-12, after a full start): the base and the Console Port part load from the built folders
with the settings intact. Not heard one by one: whether the addon list shows
the icons, and each Console Port fix in play. The
fixes inside the Console Port and MelloUI parts cannot be run outside the game. Not known until
tried: whether Forever's addon list shows `## IconTexture`, and that the Console Port part behaves
as before now that it is an addon of its own (the user runs Console Port but not MelloUI, so the
two MelloUI parts go untried here).

**Release (prepared 2026-11-12, not yet uploaded):** version 0.9.0, a beta: only a Horde character
in Kalimdor has been played. MIT for the code and pictures; README.md, CHANGELOG.md and LICENSE in
the main folder. `python release.py` checks the four folders (versions agree, every listed file is
there, no old name left) and writes `release/PatchwerkForever_Wayfarer/` in the repository:
the zip of all four folders, the description (the README) and the changelog; the short summary is
there too. Uploaded by hand (now also by `upload.py`). After a change: CHANGELOG.md, the version in the four TOCs and in
`pack.py`, then `release.py`. `python carry_saved.py` carried the settings and herb spots over from
the old name's saved file (done, with the game closed). Confirmed in-game (2026-11-12):
the renamed addon loads with the settings and herb spots intact.

Decided with the user (2026-11-11):
- First usable version covers **ground and flight paths**; buildings, bridges and lifts come later.
- It is **its own addon**, separate from Patchwerk Forever.
- A Lua interpreter (LuaJIT via the Python package `lupa`) is installed so code is run here before it is tried in-game.

## What is proven (tools in this folder)

- `casc.py` reads any file out of the install's storage for the `wowf` product. Root v2, 2.4 M files.
- `terrain.py` reads a map's tiles and gives heights and slopes per 4.17-yard cell. `mulgore.py` draws them.
- Terrain is not encrypted. Kalimdor has 988 tiles (16.2 M cells), Eastern Kingdoms 736 (12.1 M).
- Measured: extraction about 43 s + 32 s; walkability as run-length text about 3.9 MB + 2.9 MB.
- Also present and readable: water (MH2O), object placements (MDDF/MODF), texture lists (MDID),
  and the tables TaxiNodes, TaxiPath, TaxiPathNode, Map, UiMap, UiMapAssignment (WDC5 format).
- `luacheck.py` compiles an addon's Lua with a real parser.

## Milestones

Each ends with something that can be checked here, before anything goes in-game.

### 1. World extractor — done 2026-11-11
- `db2.py` reads the game's tables (WDC5, numbers only). `world.py` finds every map's world file in
  `Map.db2` and extracts whole maps: `python world.py 0 1 2991`.
- Per cell: NONE, WALK, STEEP (over 50 degrees), WADE (shallow water), SWIM (1.5 yards deep or more),
  plus the ground height. Output in `world/`: `map_<id>.bin` for the later tools, `map_<id>.png` to look at.
- Extracted: Eastern Kingdoms (map 0, 736 tiles, 25 s), Kalimdor (map 1, 988 tiles, 35 s), and the new
  zone on map 2991 (72 tiles, an island; MelloUI calls it Zephras Isle). No tile failed.
- 73 of the table's 81 maps are readable; 8 are encrypted (unreleased content) and skipped.
  Maps 3065 and 3104 are blank flat placeholders. Map 3021 (60 tiles) is real terrain of an unknown zone.
- Continent map bounds turned out not to be needed: in-game the addon can ask the game for world
  coordinates directly (`C_Map.GetWorldPosFromMapPos`, and back with `GetMapPosFromWorldPos`), so the
  data is keyed by map id and world coordinates. `UiMapAssignment` is not parsed.
- Not yet judged: whether 50 degrees is the right limit everywhere, and beaches where the sea has no
  water data (map 2991's surroundings are holes, not sea). The planner's test trips in milestone 2 will show.

### 2. Planner prototype, offline — done 2026-11-11
- `nav.py`: the grid is cut into blocks of 32 x 32 cells (133 yards). A *gate* is made wherever two
  blocks touch along passable cells (one per 16 cells of open border), and inside each block the
  cheapest walk between each pair of its gates is worked out once. A route is: start to its block's
  gates, A* over the gates, gates to the goal. `build_nav.py` builds it, `trips.py` runs test trips
  and draws them (`world/trips_<id>.png`) and what connects to what (`world/islands_<id>.png`).
- Sizes: Kalimdor 92,869 gates and 222,020 links (built in 93 s); Eastern Kingdoms 70,024 and
  168,929 (74 s); the island 1,865 and 4,341. With a gate per 32 cells instead: about 17% fewer gates
  and 35% fewer links, routes 2.6% longer than exact instead of 2.1%.
- Quality: six trips checked against an exact cell-by-cell search were 0.6 to 4.0% longer (2.1% average).
- Speed (in Python): 4 to 110 ms a search; the longest (Booty Bay to Light's Hope) looked at 29,653 gates.
- Costs: seconds at running speed; wading 1.25x, swimming 1.6x (3x since 5a); open water more than
  2 blocks from land is left out.

What the test trips showed:
- **Where a tunnel, bridge or lift is the only way, the ground is cut off.** Dun Morogh (tunnels to
  Loch Modan and Elwynn's tram), Winterspring (Timbermaw Hold), Searing Gorge, the top of Thunder Bluff
  (lifts) and others are separate stretches. `islands_0.png` shows them in colours.
- **Worse than "no way": the planner then swims round the coast.** Thelsamar to Menethil Harbor came
  out as 48 minutes, Booty Bay to Light's Hope as 71, most of it in the sea, because the Dun Algaz
  tunnels and the Thandol Span are missing. A confident, wrong route.
- So two things move up before a first usable version: the key links (tunnels, bridges, lifts),
  and a limit on swimming (a much higher price, and a route that is mostly swimming is reported as
  doubtful rather than drawn as normal).

For the addon (milestone 4):
- Loading 93,000 gates as Lua tables would cost tens of MB. The data has to be packed strings,
  decoded a tile at a time as a search reaches it.
- A straightening pass over the fine grid would remove most of the 2% and the slightly zig-zag look.

### 3. Flight paths — done 2026-11-11
- `flights.py` reads the game's TaxiNodes (101 rows), TaxiPath (328) and TaxiPathNode (10,965 points) and
  writes `world/flights.bin`. The tables are classic Azeroth plus Forever's own zones (Riverglades,
  Tidegear Coast, Mount Hyjal). A real flight point is a row with a bit number of its own and a mount;
  its side comes from which mount it has. Alliance: 37 points, 140 direct flights. Horde: 35 and 148.
  Three new points (Tidegear Coast, both Powderfuse Ports) have no flights in the tables.
- `db2.texts()` reads a table's text column (names).
- A flight's time is not in the tables: it is the length of its line at 32 yards a second. Against
  remembered classic times that is within about 10% (Orgrimmar to Crossroads 1:43). Not timed in-game.
- `nav.Coarse.add_flights(ground, flights, side, known)`: each flight point is a node on the ground
  beside the flight master and a node in the air; boarding (15 s) and landing (3 s) join them and
  flights join the air nodes, so a flight through several points pays for boarding once. The search's
  guide then allows for flying speed; checked against a much weaker guide on 29 trips: same answers.
- `python trips.py 1 horde` (or `0 alliance`, ...) runs the test trips with flights and draws them
  (`world/trips_<id>_<side>.png`, flights in light blue). Examples: Crossroads to Gadgetzan 4.9 min
  (23 on foot), Booty Bay to Light's Hope 14 min (61 on foot), Thelsamar to Menethil 3 min (12 on foot).
  Searches 7 to 69 ms in Python.
- Flight masters not on our ground:
  - on a tower (Thunder Bluff 49 yd up, Orgrimmar 64, Stormwind 31, Booty Bay 34 to 37): joined to the
    ground below with a guessed climb of 4 yards walked a yard climbed. Approximate.
  - inside something (Ironforge, the Undercity): flown through, never boarded or left there. So a Horde
    route in Tirisfal walks to the Sepulcher instead of using the Undercity. Needs "floors as places".
- For the addon: `C_TaxiMap.GetTaxiNodesForMap(uiMapID)` exists on Forever and its `nodeID` is the
  table's id; each node it returns has `isUndiscovered` and `faction`, so which points the character
  knows should be available anywhere, not only at a flight master. To be tried in-game in milestone 4.

### 4. The addon, first version — built 2026-11-11; tried in-game the same day and reported working
Working name **Wayfinder Forever** (folder `WayfinderForever`, `/wayfinder`, saved data `WayfinderForeverDB`).

Done and checked here:
- `pack.py` writes the map data as three more addons, loaded only when the character is on that map:
  `WayfinderForever_Kalimdor` (2.2 MB), `_EasternKingdoms` (1.7 MB), `_ZephrasIsle` (62 KB). Cells are
  runs of a kind a tile; each block's gates and walks are a string; links and flights are small tables.
  Everything large is text of 64 characters in Lua long brackets. The format is in pack.py's heading.
  A map's data reads in 0.02 s and takes 3 to 5 MB in memory.
- `Planner.lua` uses no game function. `python lua_trips.py 1 horde` (and the other five runs) runs it
  in a real Lua 5.1 on the packed data against the Python prototype: on all 87 trip runs the cost is
  within 0.04% and the flights are the same. Slowest search 374 ms (Booty Bay to Light's Hope on foot);
  in the game a search gives way every 4 ms. Decoded blocks are dropped after each search.
- The game side: `Core.lua` (settings, `/wayfinder go | to x y | stop | config | where`, two bindable
  actions in Bindings.xml), `Route.lua` (the map pin as destination, searching a little each frame,
  following the trail, a new route after a wrong turn, arriving), `WorldMap.lua` and `Minimap.lua`
  (the trail: gold walking, pink tunnel/bridge/lift, light blue flight), `Settings.lua` (its own page).
- `python lua_shell.py` runs all of it against a stand-in for the game (`wowstub.lua`) through a
  whole session. It proves the addon's own code runs; it cannot prove the game answers like the stand-in.

Decided by the user 2026-11-11: **MelloUI is disabled from here on**; Wayfinder is the routing system.
So Wayfinder stands alone (it never used MelloUI), and what MelloUI's Route was used for has to come
from Wayfinder: destinations from the tracked quest and RestedXP steps first, then milestone 6.
Gone with MelloUI and not replaced: RestedXP steps shown in the quest tracker (a MelloUI feature).
Patchwerk Forever's MelloUI fixes switch themselves off without MelloUI; they stay for other users.

Reported in-game:
- 2026-11-11: with MelloUI and Wayfinder both running, the minimap turned black under EllesmereUI's
  minimap. Cause not found by reading either addon. Our minimap layer was a child of the minimap;
  it is now a frame of its own laid over it, and that was confirmed to cure it. The cause itself
  was never found: do not hang frames on the minimap in this setup.

- 2026-11-11: on first load the minimap trail jumped about for a few seconds; reported as the map
  bouncing, then settling (the minimap itself, most likely EllesmereUI setting its size and zoom). The
  trail now waits after a login or reload until the minimap has kept one size, place and zoom for a
  second (eight at most). Not yet confirmed in-game.

- 2026-11-11, after MelloUI was switched off: the minimap follows the mouse until clicked, and
  EllesmereUI's minimap background grows upward. Not explained. Checked: Wayfinder only reads from
  the minimap (size, place, strata, alpha) and lays a mouse-disabled frame over it; nothing in
  EllesmereUI's minimap module looks for such frames; its saved minimap position is intact (centre
  820, 383, size 280); only its unlock mode makes frames follow the cursor. Tried in the game: it still
  happens with "Trail On The Minimap" off, so the trail is not the cause.
  Found by the user: the addon **Lueur** (herb and ore icons on the minimap). To read the minimap's dots
  it moves the minimap under the mouse and sweeps over it (`Minimap:AdjustPointsOffset`,
  `UpdateMouseoverAtPoint`); its own settings say "each scan hides the minimap for a moment". That
  is the scanning, the bounce and the sticking to the cursor. Nothing to do with Wayfinder,
  EllesmereUI or MelloUI. Two guesses of mine were wrong along the way (EllesmereUI settling at
  login; MapUtils, which also sweeps the minimap but was not the cause). The hold-until-steady guard
  in Minimap.lua came from the first guess; it is harmless and stays.

- 2026-11-11: reported that navigation did not update unless MelloUI was enabled. Cause: MelloUI's Route was what
  laid the game's map pin on each RestedXP guide step, and Wayfinder only followed the pin. Fix:
  `Sources.lua`. With no pin, the route goes to the place RestedXP's arrow points at
  (`RXPG_ARROW.element`: `zone`, `x`, `y` as a place on a zone's map, turned into world coordinates by
  the game; else `wx`, `wy`, `instance`, RestedXP's own, x west and y north) and moves on with the
  guide. A pin or `/wayfinder to` comes first. A step you stop is left until the guide moves on; a step
  you reach is not routed to again unless you walk 40 yards away with it still open. Setting "Follow My
  RestedXP Guide". Passes the stand-in session; not yet confirmed in-game. Needs a full game restart
  (a new file in the TOC).
- Guide following confirmed in-game (2026-11-11, MelloUI off).
- Herb and ore spots (asked for 2026-11-11): built as `Nodes.lua`; confirmed in-game that a gathered spot shows on the minimap. A spot is
  remembered when a cast aimed at something that is not a creature (UNIT_SPELLCAST_SENT gives its
  name) is followed within 12 s by loot holding a herb or an ore (item class 7, subclass 9 or 7; not
  from a creature where the game says). Kept in `WayfinderForeverDB.nodes` and `.nodeKinds` for all
  characters. Shown with the item's icon on the minimap and on a zone's world map. Settings: Remember
  Herb And Ore Spots, and one each for the two maps. `/wayfinder nodes`, `/wayfinder nodes forget`.
  It shows where things grow, not whether one is up: the tracking dots cannot be read without moving
  the minimap about (what Lueur did). Forever does name the node in the cast event and uses those class
  numbers (it works). Not yet heard about: ore icons, the zone map, `/wayfinder nodes forget`.
- `ns.MinimapView(frame, above)` and `ns.WorldMapView()` share the placing maths with other layers.

- Sparkle on things nearby (asked for 2026-11-11, like Lueur's): built as `Sparkle.lua`, not yet
  tried in-game. The game picks one "soft interact" target and gives it a nameplate; a turning star
  (the game's own `Interface\Cooldown\star4`, no art of Lueur's) is hung on it when it is a herb, a
  vein, a chest or a quest object, coloured by kind. The kind comes from the cursor the game would show
  (`SetUnitCursorTexture` on a hidden texture, matched against `GetFileIDFromPath` of the cursor files)
  and from the names of gathered spots. While its setting is on it sets the game's
  `SoftTargetNameplateInteract` and `SoftTargetIconGameObject` to 1, keeps what they were in
  `WayfinderForeverDB.sparkleWas` and puts them back when unticked. `/wayfinder sparkle` says what the
  game points at and why it does or does not sparkle. Unknown until tried: whether those two settings
  are enough for a nameplate on Forever, whether the cursors can be told apart, the size and place of
  the star, and how it sits with EllesmereUI's nameplates.
- Sparkle, first try in-game (2026-11-11): the game's herb icon showed but no star. Likely cause: on
  Forever the cursor comes back as an atlas (a named piece of a shared picture), so matching file
  numbers recognised nothing and the thing was taken as a plain "other" and hidden. Now the kind is
  read from words in the atlas's name (or a file's path), and a thing whose kind the game does not
  tell sparkles anyway. Also added, as asked: the thing's name written over it ("Name Over The
  Thing"). Not yet confirmed in-game.
- Sparkle, second try (2026-11-11): `/wayfinder sparkle` said the game pointed at nothing. Cause: a
  thing in the world does not "exist" for `UnitExists` on this client even while the game points at
  it; `UnitIsGameObject("softinteract")` is the call that says so. Fixed, and the nameplate is now
  also looked for among the nameplates on screen (`UnitIsUnit(token, "softinteract")`) when asking by
  "softinteract" gives nothing. The command now also says what was last pointed at, since typing on
  a keyboard can make the game let go (its SoftTargetInteract is 1: gamepad only). The stand-in now
  behaves like Forever here, so the first version would have failed its test. Confirmed in-game: a herb sparkles and
  shows its name. Not yet heard about: veins, chests, quest objects, the colours, the star's size.
- Customising (asked for 2026-11-11, by interview): built, passes the stand-in session, not yet tried
  in-game. Chosen: the sparkle, the name and the trail; each kind of thing its own look; hide in
  combat and in instances as options, and an ignore list; everything on the options page with the
  game's colour picker and a Test button.
  - `ns.settings` in Core.lua now holds tick boxes, sliders, pick lists, colours ("ffRRGGBB", as the
    game's colour swatch keeps them), buttons and headings, each with the sub-page it is on.
    Settings.lua builds the pages from it: 60 settings on a first page and seven sub-pages.
  - Sparkle.lua: six effects (star, soft glow, pulsing ring, light beam, swirl, brackets) and "none",
    drawn from the addon's own pictures in `Media/` (made by `python media.py`; previews in
    `world/media_preview/`). Each of herb, ore, chest, quest object and other has its own effect,
    colour, size, brightness, height and speed. Hide In Combat, Hide In Dungeons And Raids. Ignore:
    `/wayfinder ignore` (and `undo`, `list`, `clear`), a bindable action, a Forget button.
  - The name: size, font (the game's, Friz Quadrata, Arial Narrow, Morpheus, Skurri; a font the client
    lacks falls back to the game's), outline, the kind's colour or one fixed colour, above or below.
  - Trail.lua: the trail's three colours, its thickness on each map, solid, dashes or dots, and a
    pattern that flows toward the destination; used by WorldMap.lua and Minimap.lua.
  - Confirmed in-game (2026-11-11, after a full restart): the new options pages open and
    work. Not yet heard about, one by one: each effect's look in the world, the name's fonts, the
    trail styles, the cost of a flowing trail on the open world map (redrawn about 30 times a
    second), the ignore list and its bound key.
- Sparkle "behind the character" (asked for 2026-11-11): the sparkle in the world with depth. Not
  possible: an addon draws on top of the finished 3D picture, and the game's own outline is already at
  its highest on the user's client (`graphicsOutlineMode` 2). Built the stand-in that was agreed: the
  whole mark fades as it comes over an oval where the character is taken to stand (Sparkle.lua,
  `Body`, `Covered`, `Tuck`). The oval is worked out from the camera's distance (`GetCameraZoom`),
  hanging under the middle of the screen. New page "Sparkle: Behind My Character" (off by default):
  the tick box, Brightness Left, Character Size, Character Width, Across, Up, and a Show button that
  draws the oval for ten seconds. 66 settings, 8 sub-pages, 7 buttons now. Passes the stand-in
  session; not tried in-game. Unknown until tried:
  - whether `GetCameraZoom` is on Forever (it is not in the interface source, which never calls it);
    without it 15 yards is assumed and `/wayfinder sparkle` says so;
  - whether the game tells where a mark hung on a nameplate is (`GetCenter` is documented as secret
    "when anchoring secret"); if not, the mark stays bright and `/wayfinder sparkle` says so;
  - whether the oval sits on the character with the user's camera (ConsolePort may keep it off-centre).
  It assumes the thing is on the far side of the character and cannot cut to the character's shape.
  Confirmed in-game (2026-11-12): the sparkle fades over the character. So the game does
  tell where a mark hung on a herb's nameplate is. Not yet heard: whether the oval follows the zoom
  (that is, whether `GetCameraZoom` is there), and which slider values were settled on.
- Destinations from a tracked quest (asked for 2026-11-12): built in Sources.lua, which now chooses
  between two sources when there is no pin: the RestedXP guide and a tracked quest.
  - Which quest: the one the game's arrow is on (`C_SuperTrack.GetSuperTrackedQuestID`), else (setting
    "Which Quest") the nearest in the tracker; the one being followed is kept so two do not take turns.
  - Where it is: asked the way the game's own world map asks, `GetQuestUiMapID(id, true)` then the
    quest's mark in `C_QuestLog.GetQuestsOnMap(uiMap)`. The Forever interface source uses both
    (QuestMapFrame.lua, QuestDataProvider.lua), which is why they are trusted to be there. A quest
    on another continent is passed over unless the game gives a next stop on this one
    (`C_QuestLog.GetNextWaypoint`), which is then routed to.
  - Settings: Follow My Tracked Quest (on), Which Quest, and which of guide and quest goes first
    (guide by default: the game puts its arrow on every quest you accept, which would keep taking
    over from a guide). A reached quest place is left alone until you are 120 yards off or its mark
    moves; one you stopped, until its mark moves. `/wayfinder quest` says what the game reports.
  - Passes the stand-in session; not tried in-game. Unknown until tried: whether Forever's quests
    have marks on the map at all, and whether the game's arrow is on a quest by itself there.
- Subtle sparkles (asked for 2026-11-12, subtle and immersive): five more effects in the list,
  Subtle: glints, fireflies, faint shimmer, ground ripple, wisp. Two new pictures from media.py
  (glint.tga, mote.tga). An Apply button on the first page gives every kind one of them, changing
  only the effect. Every mark, and its name, now comes in over a third of a second instead of
  popping. 69 settings, 8 sub-pages, 8 buttons now. Passes the stand-in session. New picture files
  need a full restart of the game.
- Confirmed in-game (2026-11-12, after a full restart): the quest route and the subtle
  sparkles both work. So Forever's quests do have marks on the map. Not yet heard, one by one: which
  subtle effects were kept, a quest on the other continent, guide and quest together, the nearest-quest
  choice with nothing under the game's arrow.
- Boats and zeppelins, and with them routes to another continent (asked for 2026-11-12; version
  0.10.0): built, passes the checks here. Confirmed in-game (2026-11-12, after a full
  start): both addons load through the junctions into the repository, and a pin on the other
  continent gets a route. Not yet heard: an actual ride (boarding, the loading screen, the trail
  picking up after landing), whether the waits and boarding spots are right, and which of the
  lines new to Forever really run.
  - Where they are: in the game's own TaxiPathNode table, like flights. A line that stops (flag 2,
    with the seconds it waits) is a boat or zeppelin; a line may change map on the way.
    `python crossings.py` reads them into `world/crossings.bin`: 12 lines, 28 rides. Classic ones:
    Ratchet to Booty Bay, Orgrimmar to Undercity, Orgrimmar to Grom'gol, Undercity to Grom'gol,
    Menethil to Theramore, Rut'theran to Auberdine, the Feathermoon ferry. New to Forever: Menethil
    to Southshore to Auberdine (11167), Auberdine to Stormwind (11616), a boat from near Gadgetzan
    to "Powderfuse Port" (11391), zeppelins to Zephras Isle from near the Undercity (11398) and from
    Thunder Bluff (11457). Left out: 295 (the old Menethil to Auberdine line), 436, 312, 314.
  - Guessed, since the tables do not say: speed 30 yd/s; the wait (half the round trip); which side
    may ride (the sides of the flight points nearest each stop); where you board (the nearest
    walkable ground joined to the largest part of the map, within 250 yards, with the walk along
    the dock or the climb up the tower allowed for); and whether a line runs at all.
  - `Journey.lua` (game-free, like the planner): walks found by the planner joined by up to two
    rides, every chain listed with the least it could cost and worked out in that order.
    `python lua_journeys.py` sets it against a brute-force reckoning with the Python prototype on
    14 journeys: same rides, costs within 0.02%. `python pack.py crossings` writes `Crossings.lua`
    into the addon's own folder.
  - In the addon: `ns.route.parts[map]` holds the part of a journey on another map; the other
    continent's world map draws it, and after the loading screen it becomes the part followed
    without a new search. 'ride' and 'gap' join 'walk', 'link' and 'fly' as ways a point is
    reached. Settings: Use Boats And Zeppelins, Colour: Boats And Zeppelins (71 settings now).
  - Known weak spots: the Stormwind harbour and Booty Bay stops sit by city floors the planner does
    not walk on, so a route from them may not be found (Auberdine to Goldshire goes by Menethil);
    the Alliance has no line to Zephras Isle in the tables; a line the server does not run would
    send you to an empty dock.
- Smoothing the trail: done by a separate session on 2026-11-11 in `P.Line` (`Planner.lua`), checked
  again here. The line is straightened where a straight walk stays on the ground, and its corners
  rounded. `python lua_smooth.py` over 87 trips: points 9531 to 3427 (most in one line 958 to 290),
  turning 452,925 to 42,710 degrees, turns of 30 degrees or more 9222 to 231, no smoothed line off
  the ground; costs and flights unchanged (`lua_trips.py` differs on 0 trips). Slowest line 394 ms
  (was 277), spread over frames in the game. Not yet tried in-game.

Not done yet:
- In-game so far: the first try worked (no detail given on which parts were looked at). Not yet
  heard about: the minimap trail turning with the character, a wrong turn, arriving, the settings page,
  the bindings, a route through a lift or a tunnel.
- The time left shown on screen. (Destinations from RestedXP steps and from a tracked quest, the
  straightening pass, and routes across continents by boat and zeppelin: done, see above.)
- Flight points known: taken from `C_TaxiMap.GetTaxiNodesForMap` on the continent's map (1414, 1415).
  If the game returns nothing there, all of the side's points are used and it says so once.
- Memory during a search right across a continent on foot is tens of MB for a moment.
- Done when: a few routes have been walked in-game.

### 5. Structures and special links (the hard part)
Milestone 2 showed the key links are needed for the first version, not after it.

#### 5a. Tunnels, bridges, gates; swimming — done 2026-11-11
- Guessing from bounding boxes was tried first and dropped: it missed long tunnels (several models
  end to end) and made links up 40-yard cliffs.
- What works: `wmo.py` reads the building models' own collision triangles (root file -> group files ->
  vertices, triangles, a collide flag each) and places them. The placing is checked against the game:
  a model's box, turned (about its x, then y, then the vertical plus half a turn), scaled and moved,
  gives the box its placement states, for every model but 24.
- `links.py`: models whose boxes touch are one structure. Its floors (triangles under 50 degrees) go
  on a one-yard grid, walls and low ceilings stop a character, and a link is made only where there is
  a walk from one patch of ground over the floors to another, and the way round is missing or more
  than 3 times (and 250 yards) longer. A link's length is the real walk. `python links.py 0` takes
  about 100 s; it writes `world/links_<id>.txt` (every link) and `world/nav_<id>_linked.bin`.
  The ground-only graph `nav_<id>.bin` is left as it is, so links.py can be run again.
- Found: 64 links in Eastern Kingdoms, 80 in Kalimdor. Among them both Dun Morogh gate passes, the four
  Dun Algaz tunnels, the Thandol Span, Coldridge Pass, Timbermaw Hold (Felwood, Winterspring), the
  Talondeep Path. Dun Morogh and Winterspring are no longer cut off.
- Test trips after: every Eastern Kingdoms test town is on one stretch. Thelsamar to Menethil Harbor
  12 min through 4 links (was a 46 min swim). Booty Bay to Light's Hope 61 min (was 71, mostly sea).
- Swimming costs 3 times walking (was 1.6). `nav.swimming()` measures a route's swim; over 300 yards
  or a quarter of the route is reported as DOUBTFUL, with where the swims are.
- `hand_links.txt`: links told by hand (a lift: both ends and the ride's seconds). Empty so far.
- Lifts are in no file we can read: the game's own object table (GameObjects.db2) holds only signs and
  the like, its transport table is empty, and the terrain shows 15 look-alike cliff spots round
  Thunder Bluff. So they are marked in-game: a macro stores the character's position in
  `PatchwerkForeverDB.marks`, and `marks.py` reads the saved file, checks each mark against our ground
  and height, and writes the pairs into `hand_links.txt`.
- Done for Thunder Bluff's two western lifts (marks made in the game, 2026-11-11). Two things learned:
  WoW Forever's UnitPosition gives no height (0), and a lift's upper landing is a wooden platform
  standing out over the lower ground, so both marks of a lift fall on the same ground in our data.
  `python marks.py TBBT` says which marks are tops; the top end is then moved to the nearest ground
  at least 15 yards higher (18 and 25 yards away here). The inn on the bluff to Bloodhoof Village now
  routes: 1469 yd through one lift. The lift's seconds are the gap between the two presses (35, 45).
- The two eastern lifts were added later the same day (marks 5 to 8, `python marks.py TBBTBTTB`).
  Marks 6 and 7 are the tops (worked out from the walk between them, then confirmed).
  From the inn, Crossroads now routes by
  an eastern lift and Bloodhoof Village by a western one.
- One-way links (2026-11-11): a safe drop off Thunder Bluff's south-west rise, marks 9 to 11, in two
  steps (48 yd then 78 yd down in our data; reported safe in the game: it is steep ground and probably a
  slide). `python marks.py TBBTBTTBDDD`: D marks made going down become links from each to the next
  only. `hand_links.txt` lines take `oneway` after the seconds; `Coarse.add_link(..., oneway=True)`;
  pack.py writes a 1 after such a link and Planner.lua then joins it one way. Checked in both
  planners: taken going down (inn to Bloodhoof Village 209 s, was 250 s by lift), never going up.
- After new marks: `python marks.py <a letter a mark>`, `python links.py 1`, `python pack.py 1`, then
  `/reload` in the game.

Still wrong or missing after 5a:
- **Lifts**: the Undercity's (floors the planner does not know), any other Thunder Bluff lifts.
  They need marking in-game (see marks.py), or learning in-game (5b). The Great Lift and Freewind
  Post's lift were found from their tower's model on 2026-11-21 (lifts.py): Crossroads to Gadgetzan
  is 20.0 min by the lift, was 24.5 round through Dustwallow; their 30 s is a guess, not timed.
- trips.py shows a trip's minutes from its length; a lift's ride time is in the route's cost but not
  in the minutes shown.
- **Places that are floor, not ground**: Booty Bay, and the insides of Stormwind, Ironforge, the
  Undercity. A place there snaps to the nearest ground (for Booty Bay: the sea bed under the docks).
  The floor grid of links.py is the start of an answer: keep the floors as places, not only as links.
- **Doors**: a gate the game keeps locked is still a link (Stonewrought Pass, Loch Modan to Searing Gorge).
- 19 short links are marked "STEEP, check" in the links files: stairs or ramps as steep as the walk
  allows. Likely real (Jintha'Alor's terraces come out as a chain), not checked in-game.
- Bridges that are scenery models (M2), not building models, are not read.
- In the addon a link needs its swim length kept beside its cost, so the time shown is the real time.

#### Later
  b. Learn from where the player walks, checked against our height data so a fall is never learned as a path.
     Lifts are the first use.
  c. Floors as places (see above).
- Boats and zeppelins: from the game's transport tables if readable, else a hand-made table.
- Roads: recognise road textures in the terrain files and make them cheaper, so routes prefer them. Done
  2026-11-28 as a search option: see "Roads, scenery and a penalty" below.

### 6. Carry over what Patchwerk Forever adds to MelloUI's Route
These get simpler and better once the planner is ours:
- Blocked spots that really close a stretch (today MelloUI's own roads can't be closed).
- Mount-aware route choice (not possible from outside MelloUI).
- Hearthstone and teleports as real route options, not just a suggestion.
- Quest run and the next-guide-steps trail.

## Risks and open questions

- **Structures.** Until milestone 5, routes in cities and across bridges will be wrong or missing.
  The first version should say so rather than draw a confident line through a wall.
- **In-game performance.** Lua is slow and memory matters. The coarse graph is the answer; its block
  size needs measuring in milestone 2.
- **New zones.** Forever has maps beyond the two classic continents. Whether their files are
  encrypted is unknown until milestone 1 (some files in the install are).
- **Patches.** A patch that changes the world means re-running the extractor and re-releasing data.
- **Publishing.** The map data is derived from Blizzard's game files. Fine for personal use;
  shipping it publicly is the user's call (other addons do ship client-derived data).
- **Testing.** Everything up to milestone 4 can be verified here. In-game behaviour (drawing, waypoints,
  combat restrictions) cannot.

## Walls and floors (2026-11-22)

The user saw routes in cities run straight through buildings, "less accurate" than before. Two causes:

- The planner's ground was the terrain alone, so a building was never in the way.
- This client's Orgrimmar (and three more places on Kalimdor, and some on the Eastern Kingdoms) is one
  great new model whose streets are its own floor; the terrain under it is flat and empty, some 24 yards
  down. `wmo.py` read nothing from these models (their triangle flags are in `MPY2`, four bytes each,
  not `MOPY`), so the planner walked the empty terrain under the city in straight lines.

What was done, all in the tools (the addon's Lua and the data's format are unchanged):

- `wmo.py` reads `MPY2` (and `MOVX`). Every model on the three maps now gives its triangles.
- `walls.py` (new) lays the models on the ground's cells: a walk over each structure from the open ground,
  over terrain and floors on links.py's one-yard grid; terrain it does not reach is shut, floor it does
  reach is ground. By the ground cell: a way where half of it is one open piece, wall where a wall cuts
  it or runs along its edge with nothing leading across (the cell with more open ground gives way, so
  a narrow street stays), wall for a small patch with no way out. Under a city (a model larger than
  links.py's `BIG` over placeholder terrain: `FLAT` of the dry terrain cells under it are dead flat, and
  `CITY` of its floor is walked more than `ABOVE` yards over that terrain. Orgrimmar, Stormwind, and the
  grounds of Razorfen, Stratholme and Dire Maul; not Darnassus, Ironforge or Timbermaw Hold, which stand
  on shaped land) nothing the model covers is ground but its own walked floor. walls_<id>.txt lists
  every great model with both shares and the verdict. Where floors lie one over the
  other the wider one is the cell's. The words at the head of walls.py say it all.
- A wall is written as STEEP and a floor as WALK, with the floor's height, into `world/walls_<id>.bin`;
  `world.load` (and so `nav.Ground`) lays it on the terrain for every tool. `walls=False` gives the
  terrain alone: links.py, build_nav.py and lifts.py look for links on that, and globe_art.py paints it.
- The order is now: `world.py` (terrain), `build_nav.py` (the terrain's graph), `links.py` (links, also
  to `world/links_<id>.bin`), `walls.py` (walls and floors; builds `nav_<id>_linked.bin` again from the
  ground with its walls, and lays the links on it), `crossings.py` (stops on the new ground), `pack.py`.
  walls.py takes about 7 minutes a continent.
- Checked with pictures of Orgrimmar and with every flight point and test place before and after (a
  scratch script: the way from a hub to each, on the old graph and the new).

Not done: scenery models (tents, carts, trees) are not building models and are not read (done 2026-11-28, see
below); two floors one over the other are one cell; a level reached only by a lift is not ground until the lift is
told by hand (hand_links.txt), as Thunder Bluff's are.

## Roads, scenery and a penalty (2026-11-28, Routes 1.5.0)

Asked for: routes that keep to known roads (the user chose "strong preference"), finer walking in towns, caves,
dungeons and buildings, and a run-time penalty hook for PvP danger (the danger itself is Route.lua's, the other
session's). Done in a side session; the addon's UI side (the `roads` setting, Avoid Danger) is Route.lua's.

The pipeline is now: `world.py` -> `roads.py <map>` (any time before walls.py's graph) -> `build_nav.py` ->
`links.py <map>` -> `walls.py <map>` (walls, floors, scenery; then the graph with links and road costs) ->
`crossings.py` -> `pack.py`. `python walls.py <map> graph` makes only the graph again (after roads.py: about 2
minutes a continent). A full walls.py run is about 8 minutes a continent. Backups of what this replaced are in
`backup/world-2026-11-28/` (walls, linked graphs, crossings.bin, the old Crossings.lua).

### Roads
- **No names.** The terrain's texture files (`_tex0`) give each tile's textures as file numbers only (MDID), and
  this client's root file carries no name hashes at all (checked: every block has the no-names flag), so no road
  texture can be found by its name. They were found by looking: a picture of where each texture is painted over
  each zone beside the texture itself, and pictures of the long thin pieces of each (scratch scripts, not kept).
- **`roads.py`** (pure Python): a cell's share of each texture from the chunk's layers (MCLY, MCAL; the alpha averaged
  over the cell's 8 x 8, the layers blended in turn). Two lists, both in roads.py with the reasons:
  - ROAD, 27 textures that are only ever roads, paths and paved squares (cobbles, flagstones, Durotar's cracked road,
    Elwynn's cobbles 187100, ...): a cell is road where their share is over 45%, in patches of 40 cells or more.
  - STRIP, 16 dirts, gravels and sands that some zones paint roads with and others lay as patches or shores
    (Mulgore's road is its bare-ground dirt 188653): only long thin strips count (an opening takes away everything 7
    cells wide; a piece must be 40 cells across, sparse, not branching like gullies (cells at most 7 times its
    length), and not mostly within 2 cells of water). Two gravels were dropped after a look: their strips are the
    ragged edges of scree.
  - `world.load` also counts as road every floor walls.py lays on the ground (a city's streets, a bridge's deck, a
    pier, an inn's floor); `nav.Ground` keeps a mark only on ground that can be walked or waded.
  - Found: Kalimdor 47,033 road cells from the textures (139,009 with the floors, on walkable ground), the Eastern
    Kingdoms 50,872 (129,256), Zephras Isle 2,302 (6,214). `world/roads_<id>.png` shows them;
    `python roads.py <map> survey` lists every texture's cells to look for more.
  - **Not found yet** (no road there, routes as before): Desolace, Stonetalon, Silithus, Un'Goro, Winterspring,
    Felwood, Azshara, Dustwallow; the Badlands, Searing Gorge, Burning Steppes, the Swamp of Sorrows, the Blasted
    Lands, the Hinterlands, and parts of Arathi and Westfall. Their roads are other textures to add to the lists.
- **Costs.** With the search option `roads` a cell off the road costs `OFF_ROAD` (2.0, nav.py) times as much, a road
  cell the plain walk; so a road up to twice as long as the way across country is taken. Off the road everything
  scales (wading 2.5, swimming 6), so the road option never makes swimming more attractive. Links (tunnels, bridges,
  lifts) and flights cost as they are. Because a road costs the plain walk and everything else more, the search's
  guess (straight to the goal at running speed) stays a true least: A* stays exact.
- **The graph** (`Coarse.add_roads`): every step's (cost with roads, seconds really taken), kept in
  `nav_<id>_linked.bin` (`coarse.road`, with `coarse.linked`, the steps that are links). In a block with a road, a
  walk between two gates that the plain graph left out as redundant but that is the cheapest way with roads is added
  (Kalimdor 1,406, the Eastern Kingdoms 1,500), so one graph does for both.
- **Packed** (pack.py's heading has the format): `M.roads[tile]` the marks as runs, `M.roadgraph[block]` each walk's
  cost with roads and its real seconds (only for the 1,913 / 1,907 blocks of the continents that have a road; the rest cost `off`
  times their plain walk), a ninth field on each flight point (its walks with roads), `M.road = { off = 2 }`. A link
  is now always kept with the links, even when both its ends are in one block (it costs the same either way).
  With the scenery walls too, Kalimdor's data grew from 2.3 to 2.9 MB, the Eastern Kingdoms' from 1.8 to 2.4.
- **Planner.lua**: `opts.roads` (used only where the data has roads: `P.HasRoads(map)`), `P.RoadAt`. The search
  keeps `real` (the seconds really taken) beside the cost; `found.real`, and `P.Line(...).seconds` uses it, so the
  time shown is the real time whatever the search weighed. The smoothing prices a straight cut with the same road
  costs, so it does not cut a road's bends across country.
- Checked: `python lua_trips.py 1 roads` (and 0, and with a side) against the prototype: 0 trips differ, costs within
  0.05%. On foot with roads, Kalimdor's long trips take 5-22% longer than the quickest way (Astranaar to Everlook
  29.6 min, 24.2 without) and search 1.5 to 4 times as many gates (slowest search 164 ms, was 113; slowest trip with
  its line 558 ms). `python trips.py <map> roads` draws both (world/trips_<id>_roads.png) and says how much of each
  way is on a road.

### Penalty
- `opts.penalty(map, world x, world y)` -> 1 or more, asked once a gate a search at the middle of the gate's cell
  (pcall'd; an error or a non-number counts as 1; `math.huge` forbids the gate): what entering that gate costs is
  multiplied by it. Flight points in the air have none (landing at a gate does). Only raising costs, it keeps A*
  exact; `real` leaves it out. The Python prototype takes the same (`route(..., penalty=)`).
- Checked: `python lua_trips.py 1 penalty` (3 times within 400 yards of a spot between the Crossroads and Ratchet,
  and on the Kharanos road): 0 trips differ; the Crossroads to Ratchet goes round (241 s, 200 s without).

### Scenery (M2)
- `wmo.scenery_placements` reads each tile's MDDF (file, position, turn, scale; one standing over two tiles is kept
  once by its id), `wmo.scenery_shape` a model's collision triangles (MD20 header, 0xD8 and 0xE0). They are placed as
  buildings are; checked: a placed model's lowest collision point sits a yard below the terrain at the median (models
  are sunk in), so the placing is right.
- `walls.scenery`: models whose collision is 2.5 yards wide or more (a tent, a cart, a wagon, a fence, a palisade, a
  rock; not a post, a lamp or a thin trunk) and no taller than 20 yards (not a tree or a rock spire) lay their
  *sides* (triangles steeper than a floor) that start within 4 yards of the model's own foot on the one-yard grid, with the height each holds at each yard; a
  yard of terrain where one stands between knee and head is shut, as a building's wall shuts it, and a floor so
  blocked is taken away. Two first tries were wrong and were looked at before going on: giving a triangle its whole
  height span over its whole footprint walled everything under Kalimdor's giant trees (440,000 wall cells, 169,000
  of them in shut-in pockets, against 92,000 before); and with per-yard heights a Teldrassil tree's canopy still drew
  a 60-yard ring where its rim met the slope, hence the 4 yards. With only the feet, Kalimdor still had 246,000
  wall cells (76,000 in pockets): its giant trees' feet are real (7 yards across), but at four-yard cells the gaps
  between neighbouring trunks close and the forest floor falls into shut pockets. So trees are left out (TALL); doing
  them well needs the finer grid in the planner, not only in walls.py. Tops do not block and are not walked onto, so a
  scenery bridge's or dock's deck never cuts the bank (and such a bridge is still not a way across: not read as one).
  Then walls.py decides as before (a fence across a cell walls it, a gate leaves it open, a small patch shut in by
  scenery becomes wall).
- Counts are in each `walls_<id>.txt` ("scenery models laid on the ground"). Laid: Kalimdor 35,896 of 170,118 models
  (walls 92,054 -> 133,486 cells), the Eastern Kingdoms 42,198 of 209,491 (88,010 -> 133,481), Zephras Isle 895 of
  3,663 (2,051 -> 3,173), before the fixes to the verdict below (after them 85,514, 77,373 and 1,539).
- Checked with the test trips on foot on the old graph (the backup) and the new: 28 of 29 within a few seconds and
  yards (Crossroads to Orgrimmar 2,756 -> 2,797 yd). One is not: **Brill to Light's Hope 14.8 -> 18.4 min**: the old
  way crosses cells now walled at the Bulwark's barricade (world 1762, -683) and at a barricade in a narrow pass east
  of it (1779, -1892). After the slanting-bridge fix below it is 14.8 min again: the same edge rule had cut it. The
  boats' and zeppelins' stops (crossings.py) came out the same.
- **Stormwind's slanting bridges (fixed the same day, reported from the game: "routing is choosing very expensive
  paths").** From the Trade District's canal bank to the Cathedral the trail went south, over a bridge to the west
  and all round, not over the nearest bridge. Not the roads and not the scenery: the 2026-11-22 data had it too. A
  search on walls.py's own one-yard grid found the way in 62 s where the cells took 124 s, through cells walled by
  the "wall along the edge" rule: a narrow bridge or street running slantwise, its railings on the cells' edges,
  touches its next cell only at a corner or through the cell beside both, so one of the two was walled, and what was
  left of the bridge became a shut-in pocket. Now that rule first looks for a way between the two cells yard by yard
  within two cells of them (`linked`, REACH) and walls nothing if there is one. Stormwind: the canal bank to the
  Cathedral 113 -> 52 s, the Trade District to the Cathedral 124 -> 71 s, the gate to the Cathedral 171 -> 119 s.
  Walls from the edge rule: the Eastern Kingdoms 35,799 -> 9,152 cells, Kalimdor 28,743 -> 7,977 (all walls now
  94,066 and 100,638; pockets 27,177 -> 14,409 and 24,569 -> 12,487). `walls.EDGES` keeps, for looking, the pair
  of cells that walled each edge cell. All checks pass again, the test trips on foot are within a few yards of the
  2026-11-22 data, Brill to Light's Hope included. "Near misses" (two open cells 2-3 cells apart across no way, more
  than 12 times as far on foot) before and after: Stormwind 154 -> 89, Darnassus 128 -> 100, Thunder Bluff 105 -> 95,
  Undercity 168 -> 161, Booty Bay 172 -> 169, Ironforge 33 -> 33, Orgrimmar 121 -> 141 (more open cells beside real
  walls; its trips are no longer; not looked at one by one). Many that are left are real railings and walls.
  Kalimdor's data is now 2.8 MB, the Eastern Kingdoms' 2.3 (and so after the sweep below).
- **A sweep over every map (asked for after Stormwind: "the same broken-bridge cells are on the other maps too").**
  Two new checks, then two more general fixes in walls.py's verdict, then both checks again:
  - `python walls.py <map> check` (and every walls.py run, into walls_<id>.txt): `splits`. For each patch of cells a
    structure touches, with a ring of two cells, the pieces of open yards (terrain the walk reached and every floor,
    joined as the walk joins them: a step of CLIMB at most, so a roof is not joined to the street beside it) against
    the pieces of cells that are a way (eight ways, no corner cut). A piece of yards whose cells fall into two pieces
    of cells is a split: a bridge, gate, dock or walkway the cells cut. A scratch script traced the yard way across
    the largest splits and named the cells that cut it and why.
  - `python sweep.py <old folder>`: every flight point, test place, a spot every 700 yards over the map and every 120
    yards in the cities, each to its six nearest within 3,000 yards, on foot on the old data and the new (4,865
    routes); lists every route more than 10% and 30 s longer, every one lost, every one much shorter. A spot is
    routed from the old data's cell where that is still a way (else a spot that snaps to another cell looks like a
    change). Writes world/sweep_<id>.txt.
  - What the traces found, both general: (1) a cell was given the floor level that most yards round it have, so a
    cell full of a floor of its own beside a larger floor at another height took the other's level, held only a
    few yards of it and was not taken as ground; now the level the cell itself holds most of comes first. (2) The
    rule "two cells side by side whose floors are more than STEP apart are not joined" cut passages under arches and
    overhangs whose cells were given the upper floor's height though both held floor at the lower; now it does not
    apply where either cell holds floor at the other's height. Also (3) a cell less than half open is still a way
    where its one open piece (NARROW, 3 yards or more) meets open ground on two sides facing away from each other
    (a stair, a deck or a passage two or three yards wide), again and again along a passage.
  - Splits before -> after these fixes: Kalimdor 105 -> 46, the Eastern Kingdoms 108 -> 71, Zephras Isle 6 -> 2 (the
    first counts without heights, so somewhat high). Walls in all: Kalimdor 85,514 cells, the Eastern Kingdoms 77,373,
    Zephras Isle 1,539: fewer than the 2026-11-22 data had (92,054, 88,010, 2,051) with the scenery added.
  - Sweep against the 2026-11-22 data: **no route longer** on any map. Lost: 3, all from one sample spot on a cliff
    edge in Darnassus (9500, 1920), whose old cell is now wall; it snaps to a 12-cell ledge (not looked into further).
    Much shorter: Kalimdor 82, the Eastern Kingdoms 74 (inside Stormwind 845 -> 54 s and 807 -> 109 s, inside Orgrimmar
    407 -> 41 s and 288 -> 20 s, Eastern Plaguelands 585 -> 288 s, Silithus spots that had no way at all). Checked
    that these are not leaks through walls: on the yard grid the same trips take 50, 93, 36 and 19 s; the cells are
    never quicker than the yards.
  - Left: the remaining splits (walls_<id>.txt lists the largest; e.g. Kalimdor (6860, -2123), Felwood, and the
    Eastern Kingdoms (2460, -5735), Eastern Plaguelands) are mostly floors one over the other or a way joined round
    outside the ring; not traced one by one.
- lua_shell.py's trail scene turns the `roads` setting off for itself (the dashes are measured on the quickest way's
  long straight runs; Route.lua already passes `roads`, on by default, and the road way bends), and asks only that a
  dash grows past a thin line's 20 units (a whole 40 fits only where the pattern falls well on a straight piece).

### Not done, and what it would take
- **Two floors one over the other** (a cave under a hill, a walkway over a street, Undercity's levels): the data has
  one cell a place. It needs a second layer: per tile a sparse list of (cell, kind, height) for the cells with a
  second floor GAP or more apart (walls.py has both heights already and keeps the wider), gates per layer in each
  block (the gate's code has no bit left: a layer needs a wider gate field), the in-block search over (cell, layer)
  with steps between layers where two floors meet within CLIMB, and the line drawn per layer. The hard part is in the
  game: Forever's UnitPosition gives no height, so which layer the character stands on must come from elsewhere:
  the map the game shows (a cave or a city level is often a map of its own: `C_Map.GetBestMapForUnit`), or the layer
  the trail was on. Until then a place in a cave snaps to the ground over it.
- **Caves**: a cave whose mouth is a hole in the terrain is walked already (its floor over the hole is ground); one
  under solid terrain is the two-layer case above.
- **Lifts and ramps**: ramps and stairs are walked (CLIMB); lifts still come from lifts.py (a tower's model) or are told
  by hand (hand_links.txt). Their transports are not in any table this client has (5a).
- **Dungeons and raids**: each is a map of its own (Map.db2), mostly building models with little or no terrain. The
  format would do for one floor: walls.py's city case (a model whose floor is the ground) over an empty terrain gives
  cells, build_nav and pack as for a continent, one more data addon (or one for all instances, loaded by map id). But
  most dungeons have floors over floors (the two-layer case), their entrances would need linking (the portal's
  place on both maps), and first it must be tried whether Forever's UnitPosition answers inside an instance at all
  (on the live game it does not). Not started.
- **Scenery bridges and docks as ways**: their decks could be floors like a building's (walls.py's walk) if scenery
  models with a large top were chained with the buildings; left out for the time it would add to walls.py.

## Ironforge, and the tram's door (2026-12-12, Routes 1.5.2)

Reported from the game with a picture of Ironforge's map: "routes needs some tweaking, currently skipping walking
paths". From the Forlorn Cavern the trail ran to the city's gate, and from there a straight line crossed the whole
city to the Deeprun Tram's door in Tinker Town.

**The cause.** Both parts were one fault: the planner had no ground inside Ironforge at all.

- Ironforge's halls lie inside a mountain, and the terrain files have the mountain whole, its top as open ground
  that can be "walked" (nobody can get there). walls.py walked the city's floors from its gate (109,613 yards of
  floor) and then threw them away: a floor is ground only "where the terrain under it is no way or is not reached",
  and here the terrain is over the floor and was reached. So a place in the city was a cell on the mountain's top,
  and the trail that seemed to run through the city ran over the mountain to the gate (it crossed the walls on the
  map; it only looked like the ring).
- Because of that the tram's Ironforge stop had been hung on the city's gate by hand (crossings.py `ground`), with
  the walk through the city guessed into its boarding time, and Journey.lua draws a stop's boarding as one straight
  piece from the cell walked to, to the stop itself: 530 yards across the city.

**What was done.**

- walls.py: a city under the ground (`UNDER`, by the model's file number: Ironforge, 7801267). There no terrain is
  ground that lies `DEEP` (15 yards) over a floor of the city, or over the highest floor the walk reaches in it
  (526; the gate's ground is at 495, the mountain over the halls at 600 to 800). The halls are then the cells'
  ground, with their heights, as a city's streets are. Told by hand, not measured: every great model's share of
  floor deep under terrain that can be walked is now in walls_<id>.txt, and many have most of their floor so
  (the Undercity 7675285, Blackrock 7952336, Karazhan's crypts, the Sunken Temple, the mines); what the files do
  not say is whether anybody can get onto the land over them. Over those others people do walk, and what happens
  to their links and to floors one over the other was not looked at: left as they were.
- walls.py, `ROOM`: inside a city under the ground a patch of floor with no way out is wall whatever its size
  (up to 20,000 cells; elsewhere `POCKET`, 150), where it lies over the city's own floors. One hall needs it: the
  large hall at the south end of the Military Ward (245 cells), whose doorway, three yards wide and slantwise,
  crosses the corners of its cells. As ground of its own a place in it had no route at all; as wall it is routed
  to the nearest ground outside, by its door, as for any building the planner cannot enter.
- crossings.py: Ironforge's stop has no `ground` now; both doors are boarded from the nearest ground, a few yards
  off. A door further than `DOOR` (40 yards) from its ground is said in the report.
- No change to the packed format or to the addon's Lua (Planner.lua, Journey.lua). Ironforge's flight master, 6
  yards over its floor, is now walked to (`flight_spot`), so flights start and end there.

**Tried and dropped: slanting doorways.** To open that hall the narrow-way rule (decide's `narrow`) was let open a
cell whose few open yards meet open ground on two sides a quarter turn apart, not only on sides facing away from
each other. It opened the hall, and took the splits from 71 to 58 (the Eastern Kingdoms), 46 to 39 (Kalimdor) and
2 to 1 (Zephras Isle), with no route longer or lost in the sweep. But the sweep's "shorter" routes were a leak: at
Thunder Bluff, world (-1346, 0), a cell at the bluff's foot (height 51) was joined to one on its top (140), and the
way up took that and not the lift (79 s to 47 s). The rule looks at which yards are open, not at their heights. So
it was taken out again: Kalimdor's and Zephras Isle's data are, to the byte, what 1.5.1 had. To do it properly
the rule needs the heights of the yards that meet (within `GAP`), on both sides. Seen on the way, and in the 1.5.1
data too: Thunder Bluff (-1380, 60) to (-1260, 60) goes up the cliff at (-1317, -121), from height 51 to 164
between two cells side by side (66 s; not by a lift). Not looked into. (Both done in 1.5.3: see "Heights where
floor meets land" below.)

**Checked.** `python lua_tram.py` (new) fails on the 1.5.1 data with six faults and passes on the new:
the tram is boarded 1 yard from its door at Ironforge (11 s; it was 530 yards and 109 s) and 2 yards at Stormwind;
The Forlorn Cavern to the tram is 345 yards on foot and comes no nearer the gate than 495 yards; Stormwind's Trade
District to its tram is 700 yards, as before; from the gate, eight places in the city are walked to (225 to 747
yards), the Military Ward's hall to the ground 51 yards outside it; the flight master is walked to. The walls run
gives Kalimdor's and Zephras Isle's `walls_<id>.bin` and `nav_<id>_linked.bin` byte for byte as before, and of
`crossings.bin` only the tram's stop at Ironforge differs. `python sweep.py backup/world-2026-12-12 0`: 2155
routes, 2145 the same, none shorter, 2 longer (both inside Ironforge, 18 s to 54 s and 23 s to 56 s: the old ones
ran straight across the roof), 8 lost, all to or from the one spot at (-4800, -467), on the mountain west of the
city, that could only be reached over the roof (the old routes there climb 136 to 341 yards between two cells
side by side). Ground once reached only over the roof is cut off now, as that spot and a patch east of the city
at about (-4958, -1652), height 500. `lua_trips.py` (ten runs, with two new trips in Ironforge), `lua_journeys.py`,
`lua_smooth.py`, `lua_shell.py`, `lua_zone.py`, `lua_globe.py`, `lua_patchwerk.py`, `luacheck.py` and
`build_check.py` pass. Not tried in the game.

## Heights where floor meets land (2026-12-12, Routes 1.5.3)

Two things left by 1.5.2: the Military Ward's hall was not entered, and a route at Thunder Bluff climbed the cliff
between two cells side by side (height 51 to 164, at world (-1317, -121); in the 1.5.1 data too).

**The cause of the cliff leak.** No link and none of the newer rules: it is as old as floors made ground
(2026-11-22). The planner knows no heights; it steps between any two cells side by side that are a way. walls.py
makes a floor ground where the terrain under it is no way, and nothing asked how high that floor is over the
land beside it. At (-1317, -121) a plank juts from the bluff's top (floor at 164) over the cliff's face (terrain
too steep: so the plank's cells were ground), and its last cell lies beside open ground at the bluff's foot (52).
`apart` (two floors too far apart in height) only compares two cells that are both floor. The same shape was
everywhere, not only there: the rope bridges between the rises where they pass over ground at the foot (140 beside
54, at (-1346, 0): the place the slanting-doorway rule tripped over, though the join was there before it), the
platforms of the lifts, a cave's floor under a steep hillside beside the walked land of the hill (Maraudon's, 93
under 150). A count of dry cells side by side more than 10 yards apart in height that the terrain alone does not
have: Kalimdor 32,128 pairs in 513 places, the Eastern Kingdoms 34,179 in 570, Zephras Isle 1,315 in 43 (some of
them two floors one over the other, which is another matter: see below).

**What was done**, all in `walls.py`'s `decide` (nothing in the addon's Lua or the packed format):

- **One level a cell.** A cell of dry land with open yards of its own and a floor far over or under them held
  both, and as one cell joined them. Its yards are now sorted by height (side by side within `STEP`, 6.5 yards, is
  one level); the level of the wider stretch of ground is the cell's (`Reach`, below), of two of the same stretch
  the one with the most yards, the land's where they are even; the other's yards are not counted. A floor laid on
  the land, a ramp or a porch a few yards up is one level, and nothing changes there.
- **`cliff`.** A cell whose ground is floor alone and a cell of land beside it do not meet in height where the
  land's yards along the side they share are all more than `STEP` from every floor the cell holds (and the land's
  cell has no floor of its level that is within `STEP`: a ramp's foot). Then one of the two becomes wall, since the
  planner has no other way of not stepping between them: the one of the lesser stretch of ground (`Reach`), and of
  two of the same stretch the one that can be spared. The floor's cell where its
  level hangs together without it (the end of a plank, the rim of a wide floor); the land's cell where taking the
  floor's would cut a way one cell wide in two (a tunnel, a bridge's deck, a stair), if the land hangs together
  without it and it is not at a link's end; the floor's where neither can be spared. Taking away only cells that
  can be spared never cuts a level in two, so a narrow way keeps its cells and the wide land beside it loses a
  strip, as with a wall along an edge. (Whether a cell can be spared is asked of the cells round it: do they hang
  together without it. Two of them side by side hang together only if they meet each other in height, `meets`: a
  ramp's cell is of the level of the ramp's next cell above and of the land at its foot, which are not of each
  other's.) Water: its height is not in the data, only its bed's, so a floor meets water
  (a pier, a bridge's deck: joined to the water under them as before) unless it lies more than `STEP` under the bed
  (a tunnel under a lake). A floor over water that is taken away is water again, and the floors beside it are
  asked again against it (a sunken floor under the bed of the water beside it).
- **Round a link's end** (the cells left as they are, `KEEP` round each end) heights are asked too: the tops of
  Thunder Bluff's lifts stand at its rim, and left alone the cells round them joined its top to its foot. But
  only a cell that can be spared becomes wall there, the floor's before the land's, and never the cell the link
  ends in, which also keeps both its levels (a lift's foot is a platform a few yards over the ground: the first
  try took the link's own cell, and two of the bluff's four lifts and three other links were not laid).
- **`Reach`: which stretch of ground a floor and a cell's land are of.** The first full run with the rules above
  had no leak left and lost 69 routes of the sweep on the Eastern Kingdoms and 35 on Kalimdor: a tunnel through a
  mountain runs under the mountain's top, which the terrain has as open ground though no slope leads there, and
  the top, with more yards in the cell, took the tunnel's cells. So walls.py now knows what hangs together: the
  terrain's own islands (the graph of `world/nav_<id>.bin`), the floors the walk reached, joined yard to yard as
  it walks them (a step of `CLIMB`) and to the land they are stepped onto from or the water they stand in, and
  the links. A stretch is as wide as the gates of the terrain's graph in it (the main one 46,013 on the Eastern
  Kingdoms, 58,551 on Kalimdor; a mountain's top a few; a floor reached from nowhere none). Where two levels
  meet in one cell, or a floor's cell and land side by side do not meet in height, the one of the lesser stretch
  gives way. It takes about a minute a continent.
- **A patch that is floor with no way out is wall** (nine cells in ten of it or more a floor's), whatever its size
  up to `ROOM` (before: only inside Ironforge). The walk came onto every floor from the land, so floor that touches
  next to no land in the cells is a room they do not get into, and a place in it is routed to the nearest ground
  outside. This is what is left of a cave whose way in runs under land that can itself be walked, see "Not done".
- **The narrow-way rule knows heights**, and with that takes sides a quarter turn apart (the rule dropped in
  1.5.2). Two yards meet only where one stands at about the same height on both (within `GAP`, 2.5 yards; water
  meets anything, as before), and the two sides must be met by one piece of the cell's open yards that is itself
  joined yard to yard within `GAP`. A cell holding a few yards of a bluff's foot and a few of a plank on its top
  is two pieces, each met on one side, and stays shut.
- **`leaks`** (new, in every walls.py run and in `walls_<id>.txt`): every floor's cell against the land or water
  beside it, both a way, that do not meet in height. It is the proof of the rules above, and counts 0 on all three
  maps, with one pair on each continent round a link's end, counted apart (9 and 8 yards). (Two floors' cells side
  by side are `apart`'s, with its allowances, and are not counted. And a cell that holds a second floor at the
  height of the land beside it meets that land, whichever floor is its ground: a tower's winding ramp, the
  Undercity under Lordaeron's ruins. The route's line is right there; its height is not known.)

**Tried and taken out.** "A cave under walkable land takes the cell where the land hangs together without it"
(twice, with `ENOUGH` and with `NARROW` yards of cave asked for) won back no cave and nearly doubled the cliffs.
"The cave takes the cell and the hill over it gives way" won back 21 caves and cut 16,332 cells of real land off
above one tunnel, with fourteen smaller patches. Neither is in.

**Not done: what one level a cell cannot hold** (for the planner with levels, `INTERIORS-BLUEPRINT.md`):

- *A cave or tunnel under land that can itself be walked.* Both are of the main stretch and the cell holds the
  land, so the cave ends where it passes under, and what is left of it inside is a patch with no way out: 78
  such patches (11,527 cells) on the Eastern Kingdoms, 38 (7,863) on Kalimdor. The largest: under Karazhan
  (-11152, -1635), (1990, 2602), the Hillsbrad cave (-1127, 877), Deadwind (-11356, -2190); the Silithus hives
  (-8260, 706), (3456, -3873), Maraudon's outer caves (-1210, 2990), Shadow Hold (5352, -456). A place in one is
  routed to the nearest ground outside. Before, these were joined to the hill over them at every edge.
- *A deck over ground that can itself be walked.* The same from above: the stairs from Stormwind harbor's quay
  (18) down to its docks (6) are floors over the shore, six flights along the quay's wall at y 1194; the cells
  under them hold the shore, and the stairs' tops are cut from it. A route between the quay and the docks goes
  round through the sea (12 minutes for a walk of one). Before, it dropped down the quay's 12-yard wall, a leak
  that came out about right. This is the one place the sweep shows where 1.5.3 routes worse than 1.5.2.
- *Floors one over another* (the Undercity under the ruins, Karazhan's cellars, a tower's ramp) are joined
  wherever a cell holds both, as before.
- *Ground the walk never came to* is cut off now, where before a leak joined it: the tops of mountains, the
  sealed land north of the Eastern Plaguelands (92,838 cells) and south of Tanaris (134,551), the mesas' tops in
  Thousand Needles reached only by lifts that are not in `hand_links.txt`. A place there has no route on foot
  (the planner says so); before, it had one up a cliff.
- Five small patches of ground the walk did come to are cut off (the cells' main stretch is 8,858,766 cells of
  9,236,596 on the Eastern Kingdoms, 11,364,498 of 11,640,597 on Kalimdor, and all but these of the difference
  is the ground above): an islet of 234 cells in the lake by the Undercity (1319, 385), 147 cells of a ledge in
  the Searing Gorge (-6944, -1240), Blackfathom's entrance under the sea's bed (636 floor cells, (4248, 706)), 16
  and 7 cells in Tanaris and Thousand Needles. And the surface by the Undercity's east gate (1565, 269) is
  walled beside the city's floor far under it: three routes there are longer (12 s to 44 s).

**Checked** (2026-12-12, the data packed as 1.5.3).

- `walls.py`: made wall 111,566 cells on the Eastern Kingdoms (before 92,074), 101,263 on Kalimdor (85,514),
  2,766 on Zephras Isle (1,539); floor taken away where it met land at another height 11,195 / 8,878 / 617
  cells, land 6,265 / 4,582 / 247; leaks 0 / 0 / 0; links laid 92 of 94, 95 of 99, 4 of 4, the same links as
  before; stretches with walls and links, the largest 49,640 / 61,979 / 1,627 gates.
- `sweep.py` against `backup/world-2026-12-12-heights` (the 1.5.2 data). Eastern Kingdoms: 2,155 routes, 2,021
  within 10% or 30 s, 71 lost, 63 longer, none shorter. Kalimdor: 2,667 routes, 2,568 within, 35 lost, 62 longer,
  2 shorter. Zephras Isle: 21 of 21 within. Every changed route was traced:
  - *Lost (106).* Each ends at one of 27 grid points on ground the walk never came to (17 and 10): a mountain's
    top or sealed land, whose own stretch of terrain is not the main one and is joined to it by no floor or link.
    The old route got there up a cliff.
  - *Longer (125).* For 122 the old way stepped between two cells more than 10 yards apart in height, and the
    new way goes round: Thunder Bluff 36 (by a lift now), Stormwind harbor 22 (above), the Undercity 8 (the ruins
    over the city), Deadwind Pass by Karazhan 6, the Blasted Lands and the Swamp of Sorrows 7, the Hinterlands 5,
    Alterac 4, the Searing Gorge 3, Stranglethorn's coast 3, the Wetlands 2; Azshara 8, Feralas 6, Mulgore's rim
    3, the Barrens 4, Desolace 2, Hyjal's rim 2, Dustwallow 1. The other 3 are the Undercity's
    east gate (above).
  - *Shorter (2).* Moonglade to Felwood, 246 s to 169 s and 214 s to 137 s: through Timbermaw Hold's tunnel,
    which is whole now (one cell of it holds two floors six yards apart and has the tunnel's now; it was no way
    before). The old way went over the mountain by 34 steps of up to 144 yards and a link. Not a leak: the new
    way's one step over 10 yards is between two floors of the tunnel's own ramp.
  - The steps over 10 yards still on the new ways (90) are between water's beds (27), a floor and water (12),
    two floors (24), and a floor and land where the floor's cell holds a second floor at the land's height (27;
    looked at on Thunder Bluff's tower and at Karazhan).
- `crossings.py`: 13 lines as before; three stops are boarded from another cell. The zeppelin at Thunder Bluff
  from the top (2 yards under the stop; before from the foot, 92 yards under it, 53 s of climbing), and two at
  Zephras Isle (one of them from the foot of its tower now, 33 yards under the stop, 22 s for 2 s).
- `lua_bluff.py` (new): fails on the 1.5.1 data, passes now: every way from the foot to a rise takes one lift,
  and the rises are crossed between by the bridges. `lua_tram.py`: the Military Ward's hall is walked into (519
  yards from the gate), with every other hall. The ten `lua_trips.py` runs (trips that differ: 0 in each), `lua_journeys.py`
  (journeys that differ: 0), `lua_smooth.py` (lines that fail: 0), `lua_shell.py`, `lua_zone.py`, `luacheck.py`
  on the four folders (47 files, no syntax errors) and `build_check.py` pass.
- Not tried in the game.

## Levels: the insides of buildings, caves and cities (2026-12-13, for Routes 1.6.0)

`INTERIORS-BLUEPRINT.md` (repository root) is the plan; this is what is built of it: all five milestones.
Milestones 1 and 2 (the levels in the tools and in the planner) come first below; milestones 3 to 5 (flight
masters and stops on their level, the Undercity's lifts, the level in the game, Switch Level, showing it) have
a part of their own after them. Globe's building maps drawing a route on its floor is Globe's work and not done.

**What a level is.** The ground is level 0. Every floor a ground cell does not hold (a mine under a hill, a room
over a room, a walkway over a street, a city under a ruin) is sorted onto levels 1 to 3 by `levels.py`, each a
grid like the ground's, laid 64 tiles (8192 cells, `nav.WIDE`) further east: cell `(x, y)` of level `n` is
`(x + 8192 * n, y)`. The levels are joined by **joins**, laid as links: the shortest walk, yard by yard, from a
cell that is a way on one level to one that is a way on another (or on another part of the same level), through
at most 24 yards that are no cell's. Nothing in the search knows of levels but the guess (`x % WIDE`).

**Level 0's rule with levels** (`walls.LEVELS`, in `walls.decide`): simpler than 1.5.3's. The land is the ground
wherever it is open; where there is none, the floor that lies on the land (a house's ground floor) or else the
widest. A floor that does not meet the land beside it gives way and goes to a higher level; `Reach` (1.5.3's
weighing of which of the two to keep) is not used. A cell's own floor is only the run of heights its level lies
in, so two cells side by side are judged strictly; floors over water and round the ends of links are judged
too (only a link's own end cell is left as it is). A patch of floor with no land or water beside it and no
link's end is taken off the ground (`walls.islands`): it is walked on a higher level.

**Order of the pipeline** is as before; `walls.py <map>` now also writes `world/levels_<id>.bin` (which
`world.load` lays beside the ground) and `world/walk_<id>.bin` (the walk kept: `python walls.py <map> again`
decides the map again on it in about 7 minutes instead of 14, for a change of the rules).

**The format** (`pack.py`, `Planner.lua`): a block's number is `y * 1024 + x`, a gate's `block * 64 + place`, a
tile's `y * 256 + x`; `Extra.lua` says so (`M.row, M.gates, M.trow, M.wide, M.levels`), and data without those is
read as before. `P.Levels`, `P.Level`, `P.OnLevel` are new; `P.WorldOf` takes the level off. `P.Line` draws a
link between two gates of one block as a link where it is quicker than the walk round.

**Numbers** (cells a way on levels 1, 2, 3; joins; of the yards of floor the walk reached: on the ground, on a
higher level, not known):

| Map | Level 1 | Level 2 | Level 3 | Joins | Ground | Higher | Not known |
|---|---|---|---|---|---|---|---|
| Eastern Kingdoms | 101,263 | 31,752 | 7,265 | 5,054 | 30% | 55% | 15% |
| Kalimdor | 114,237 | 28,334 | 2,755 | 5,225 | 35% | 56% | 8% |
| Zephras Isle | 7,569 | 1,284 | 530 | 278 | 25% | 68% | 7% |

Packed: the Eastern Kingdoms 2.23 to 2.76 MB, Kalimdor 2.73 to 3.36 MB, Zephras Isle 85 to 116 KB. A block holds
24 ends of joins at most (315 and 278 joins were taken out of crowded blocks); with the gates on its edges
the fullest block has 41 gates, and 41 blocks have 32 or more. Leaks: 0 on all three. Links
laid by hand: 92 of 94 and 95 of 99, as before levels.

**Found while building, and what was done:**

- *The inn at Goldshire stands in a hole of the terrain*, so "the floor on the land" is judged by the terrain's
  height under holes and steep ground too. Its ground floor is level 0 with the door open; the upper floor and
  the cellar are on levels 1 and 2, joined at the stairs.
- *Dire Maul lost two links* when the land rule picked a 6-yard strip under a bridge at a link's end: the rule
  is skipped in the cell a link ends in, and "on the land" needs half the cell.
- *Ironforge's bridges*: a sunken street 19 yards under the city's floor runs between the gate and the Commons.
  1.5.3 walked across it as if it were level (its route to the Commons, 32 s, was wrong). Now the street is level
  1 and its bridges level 2; a bridge at first kept the join at one end only, because the ground on both banks
  counted as one room through a chain of other joins' ends. The ground's rooms are now local (`near0`: ends
  joined through way cells within 10 cells). The Commons: 33 s; the Great Forge 68 s (76 before).
- *Parts of the ground cut off by a floor that went up* (a walkway across a ramp's cell) are joined to each
  other the same way (joins between level 0 and level 0: 137 and 28).

**Checked:**

- `levels_trips.py` (new, the prototype): 20 trips, wrong 0. In and out of Goldshire's inn (ground floor, upper
  floor, cellar), both tunnels of the Fargodeep Mine, three tiers of the Undercity by the sewers (1,400 to 1,500
  yards from Tirisfal; its lifts are not laid yet), the caves in Tanaris and Desolace, a building on Zephras Isle;
  each route walked cell by cell: no step over 13 yards between neighbouring cells, a change of level only at a
  join or a link. And eight places in Ironforge from the gate, none more than 5% longer than before levels.
- `lua_levels.py` (new, the game's planner on the packed data): the same trips, wrong 0: the same seconds as the
  prototype, every sample of the drawn line on ground of its own level, a change of level only at a link.
- Steps over 13 yards between neighbouring cells of one level (`levels.far`, in `world/walls_<id>.txt`): 1 on
  the Eastern Kingdoms and 10 on Kalimdor, all on level 0 and all there before levels: round the ends of links
  laid by hand (10) and a steep ramp onto a bridge at (325, -3775).
- `sweep.py` against `backup/world-2026-12-13-before-levels` (it now follows a spot onto the level its floor
  went to): Eastern Kingdoms 2,131 routes, 2,060 within 10% or 30 s, 48 longer, 23 shorter, none lost; Kalimdor
  2,644, 2,617 within, 15 longer, 12 shorter, none lost; Zephras Isle 21, all within.
  - *Longer (63).* For every one the old way stepped between two cells more than 13 yards apart in height:
    the Undercity 46 (124 to 147 yards, between the ruins and the city under them; the new way goes in by the
    sewers, 200 to 290 s, until the lifts are laid), Stormwind 2 (26 yards), Orgrimmar 10 (19 to 57 yards),
    Feralas 3 (75 yards, at Dire Maul), Moonglade 2 (18 yards).
  - *Shorter (35).* Stormwind harbor 22 (816 s to 41 s: its stairs, lost in 1.5.3, are walked again), Thunder
    Bluff 12 (the rope bridges between the rises are walked, where a link stood for them), the Undercity 1.
- `crossings.py`: 13 lines as before; one line's two stops are boarded from a cell a few yards off.
- The ten `lua_trips.py` runs (trips that differ: 0 in each), `lua_journeys.py` (0), `lua_shell.py`,
  `lua_zone.py`, `lua_tram.py` (wrong: 0), `lua_bluff.py` (wrong: 0), `luacheck.py`, `build_check.py` pass.
  `lua_smooth.py` passes after two changes to the check itself: a sample on the corner four cells share is
  not counted (a line past the corner of deep water under Menethil Harbor's deck was said to swim), and deep
  water may lie 9 cells from where the path swam (8 before; 8.2 at Lakeshire's bridge, on ground unchanged).

**Known after milestones 1 and 2** (what milestone 3 and 4 did about each is below):

- A flight master on a tower whose winding stair needs more than four levels (Orgrimmar's) is still reached by
  the guess for towers.
- A deck over water (Menethil Harbor, Booty Bay) is a level above the water under it.
- No cave was found under Spirit Rise in Thunder Bluff: the walk does not reach one there.
- A bridge high over water is still joined to the water under it where the walk steps down to the bed.

### Milestone 3: flight masters, stops and lifts on their level (2026-12-13)

- **Flight masters** (`nav.flight_spot`): the nearest way cell, on any level, within 8 cells whose ground is
  within 3 yards (`LEVEL_OFF`) of the flight point's height in the game's table; else the old rule (the nearest
  ground cell, and the guess for a tower). On a level now: Stormwind, Booty Bay, Nethergarde Keep (level 1), the
  Undercity (level 3, and walked to: it was "flown through only"), Auberdine, Rut'theran Village (level 1),
  Thunder Bluff (level 3, the tower's top). Orgrimmar's and the one on Cenarion Hold's tower have no floor at
  their height (the stair needs more than four levels) and keep the guess. Flame Crest's cell reaches none of
  its block's gates, as before levels: not walked to (not looked into).
  `pack.py` writes a flight point's cell as the ground's and its level as a tenth field (the addon measures
  "nearest" on the map, so the cell must be the ground's); `Planner.lua` puts it back on its level for the
  search, and the search's "last walk" bound and `Journey.lua`'s least walk take the level off (`% wide`).
- **Stops** of boats, zeppelins and the tram (`crossings.nearest_floor`): where the ground cell chosen is more
  than 12 yards (`TOWER`) off the stop's height, the nearest way on any level within 15 cells whose ground is
  within 8 yards of it. The zeppelin near the Undercity (7 yards off, 3 down; it was 26 yards up, 16 s), both
  stops on Zephras Isle, the tram at Stormwind (a floor 26 yards over the door before). Orgrimmar's, Grom'gol's
  and the Undercity's two tall towers have no walked floor at their height: the tower guess stays.
- **Ways between levels told by hand**: lines of `hand_links.txt` that begin with `level`
  (`level <map> X Y Z  X Y Z  seconds [oneway] name`): each end is the nearest way cell on any level within 6
  cells whose ground is within 4 yards of the height given (`walls.level_links`), laid in `walls.graph()` after
  the joins (`python walls.py <map> graph` lays them again in 2 to 3 minutes). `links.py` skips them;
  `pack.py` shows them as lifts. The Undercity's three lifts are laid so, 20 s each (a guess): from the hall
  before them (height 58, level 3) to the ring at their foot (height -42, level 3). The landings themselves
  (height 55) are on no level: four floors stack there.
- **Checked:** `levels_trips.py` 22 trips, wrong 0: the Undercity's Trade Quarter from Tirisfal in 709 yards,
  118 s by a lift (1,402 yards, 198 s by the sewers before), its flight master 594 yards, 103 s.
  `lua_levels.py` 14 trips, wrong 0. `sweep.py` against the data before levels: Eastern Kingdoms 2,063 within,
  45 longer (the Undercity 43: the old way stepped 124 to 147 yards between the ruins and the city; now 140
  to 185 s by a lift), 23 shorter, none lost; Kalimdor as after milestone 2. The other checks as above.

### Milestone 4: the level in the game (2026-12-13)

The game gives no height (`UnitPosition`'s third answer is 0 on this client). `Levels.lua` (new) holds what the
addon makes of that; `Route.lua` asks it for each end of a search and for arriving.

- **`M.spots`** (`Spots1.lua`, `pack.pack_spots`; 127, 125 and 8 KB): for each ground cell with more than one
  level, its levels from the lowest floor to the highest and which is the lowest walked (not water). `P.Spot`.
  `P.LinksNear`: the links with an end near a cell.
- **A spot's level** (`L.Cell`): the level given (a flight master's, `dest.level`), else the choice kept for
  the spot (`PatchwerkForever_Thread_RoutesDB.levels[map][cell]`), else the inside: the ground where something
  lies over it, else the lowest walked floor. *Changed from the blueprint while building:* "the lowest that has
  something over it" took an inn's cellar for the inside of the inn; the ground's floor comes first now. The
  route ends at the nearest way on that level if that is within 3 cells of the nearest way on any.
- **Your level** (`L.Here`): followed. From the place read last (within 14 cells and 12 s): the same level if
  the cell there can be walked to from the last one within the cells round the two; else the far end of a link
  within 8 cells of the last place; where neither, the level is kept and marked not sure. With nothing to go
  on: the one level that has a way there; with more, a guess (indoors the inside, outdoors the highest).
  *Found while building:* the map alone cannot tell a ramp from the floor that goes on under it (both are ways
  from where you were), and a join crosses floor that is on no level, where another level's cell may lie. So
  on a route the trail's own level is taken (`ns.TrailLevel`: the level of the trail's piece nearest you, false
  on a link of it), where that level is one you can have walked to. A second look ticks once a second while
  no route is followed, on a map whose data is loaded.
- **Arriving** (`L.Arrived`): at the spot and, where your level is known, on the level the route ends on.
- **Switch Level** (key, `/thread level`): the destination goes to the next level up at its spot, round to the
  lowest walked after the highest; the choice is kept for the spot (not kept where it is what the rule gives).
  `/thread level here` does the same for the level you are taken to be on. `/thread where` says the level.
- **Checked:** `lua_inside.py` (new; the base and Routes on the stand-in, the packed data): 56 walks along
  routes into and out of the trips' places, on foot and riding, a look a second: every one arrives; 3,846 looks
  on the trail's level, 4 not (one look each, at a change of level). The rule at Goldshire's inn (three floors:
  cellar, ground, upper), Switch Level all the way round with the choice kept and used again, not arriving
  under the spot, the commands' words, the Undercity's flight master on its level. With no route (the map
  alone) 91% of 2,627 looks are right: the rest are the ramps and stacked floors above, and a building on
  Zephras Isle whose whole floor lies over open ground.

### Milestone 5: showing it (2026-12-13)

- Each point of a route carries its level (`Journey.lua`, a fourth field). A piece of the trail on another
  level than yours is drawn at 0.45 of its strength on both maps (`ns.TrailAlpha`; setting **Fade Other
  Levels**, on); the maps draw again when your level changes.
- The route's words end "to an upper level" or "to a lower level" where it ends over or under the ground at
  its spot (`L.Where`).
- Routes 1.6.0: the four TOCs, CHANGELOG, README.

**Left:**

- Not built into the game; nothing of milestones 1 to 5 has been tried in the game. To learn there: whether
  `IsIndoors()` is true in a cave and in the Undercity on this client; how the following feels where a jump
  takes you from one floor to another; the time a lift of the Undercity takes.
- Globe's building maps do not draw a route on its floor (the points' levels are there for it; `Share.lua`
  does not pass them on yet).
- 15% and 8% of the floor the walk reached is on no level (where more than four lie over each other, and
  small pieces): growing level 0 from the land outward, in place of "the widest", would keep more of it.
- No cave was found under Spirit Rise in Thunder Bluff. A bridge high over water is still joined to the water
  under it where the walk steps down to the bed. Flame Crest's flight master is not walked to.

## Order and size

Milestones 1 to 4 are the first usable version: roughly one working session each, 4 being the largest.
Milestone 5 is open-ended and can be done a piece at a time after people are using the planner.
