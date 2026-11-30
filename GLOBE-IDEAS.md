# Globe (Thread): ideas for looking great and being useful

**Built 2026-11-30 as Globe 1.3.0** (all of them; untried in the game). What was changed from an idea, and why, is in `GLOBE-BLUEPRINT.md`, under 1.3.0.

An imagination pass, 2026-11-30. The ideas were written by an Opus agent; Fable was asked for, but its limit was used up until Dec 4. It was briefed on `GLOBE-BLUEPRINT.md`, the README, the changelog and the Lua. Each idea was then checked against the code and against Forever's own API docs (the `forever` branch of the interface source). Nothing is built. The zone-quest ideas in `ZONE-ROUTE-IDEAS.md` (W1 to W8: ink fill and seal, givers popping in, route preview flight, chain constellations, story cards, the journey thread, zone title card, progress ring) are not repeated here.

**Size:** **S** a few hours at most, **M** a solid piece, **L** a milestone of its own.
**Forever:** ✅ what it needs is there; ⚠️ there, but something has to be tried in the game first; ❓ unsure it exists here.

## What was checked

| Need | Found |
|---|---|
| `FontString:SetRotation`, `Texture:SetRotation` | ✅ both in the API docs (curved names, the hour dial) |
| `UnitPosition` | ✅ the returns are not marked secret; only the unit argument is (`AllowedWhenUntainted`). Globe already passes the values through `issecretvalue` anyway |
| `UnitOnTaxi`, `GetBindLocation`, `C_DateAndTime.GetCurrentCalendarTime`, `PLAYER_STARTED_MOVING`, `C_ChatInfo.SendAddonMessage`, `GetItemCooldown` | ✅ all in the docs |
| `C_Calendar` (`GetNumDayEvents`, `GetDayEvent`, `GetHolidayInfo`) | ⚠️ in the docs; whether Forever fills the holidays is for the game to show |
| `Screenshot()` | ⚠️ in the docs with no protection flag; untried from addon code |
| `TakeTaxiNode` | ⚠️ not in the generated docs, but the game's own flight map calls it (`FM_FlightPathDataProvider.lua`); try it out of combat |
| Flight links between flight points | ✅ Routes' map data has them (`D.flights`, used by `Planner.lua`). `Trails` would need one more call to offer them |
| `GetUnitSpeed` | ⚠️ secret in a fight (seen with Plainsrunning); read it only out of combat |
| Weather, NPC or enemy positions, achievements | ❌ not exposed, or not in this game |

## The pick: most delight for the effort

1. **Graticule and rhumb lines** (A1): mostly tool work, and it changes the whole look.
2. **Places still to discover** (C1): the data is already in `Covers.lua`, and it turns the fog into a goal.
3. **Scale bar and cartouche** (A3, A4): map furniture that also answers questions.
4. **The flight in progress** (D2): fills dead time and looks great on a ball.
5. **Photo mode with the turntable** (F1, B5): how the globe gets shown off, and the CurseForge screenshots still to be taken.

Close behind: **Fly-to that lifts out** (B1), **Hearthstone mark** (C2), **Marks inked in** (B2), **The flight network** (D1).

## A. Look and feel: the globe as an object

| # | Idea | What you see | How it would be built | Size | Forever |
|---|---|---|---|---|---|
| A1 | **Graticule and rhumb lines** | Faint ink lines of latitude and longitude, with a dashed equator. From the compass rose, a fan of straight rhumb lines across the open sea, as on old sea charts. Gone from zone zoom in | Rhumb lines baked into the world picture by `globe_art.py` (sea only, cut at the coasts: no cost a frame); the graticule as great circles through the line layer of `Marks.lua`, or baked too | S | ✅ |
| A2 | **Curved sea and continent names** | "The Great Sea", "Kalimdor" written letter by letter along an arc on the ball, widely spaced; the seas in italic. Zone names stay straight | `Globe.lua`'s labels: a FontString a letter, placed along a small circle and turned with `SetRotation`. About 150 letters, only while zoomed out | M | ✅ `SetRotation` is there |
| A3 | **Cartouche** | Once a zone or continent fills the picture, an ink frame in a top corner holds its name, levels, how much of it is discovered, and a small north arrow. It takes the place of the plain top text at that zoom | One hand-made frame (9-slice), filled from the levels, `Covers` piece counts and `C_Map`; next to the name and levels code | S–M | ✅ needs one picture |
| A4 | **Scale bar** | A checkered ink bar at the lower left, "500 yards", rounded to the zoom; "1000 yards" farther out. Hidden at the whole globe | Yards a point at the middle of the picture, from the globe's radius and `rw` in `Art.lua`. A few textures and a FontString | S | ✅ |
| A5 | **Brass that catches the candle** | A soft highlight slides along the ring as the candle flickers; the brass warms at night | One additive glint picture over the ring (`ns.RING`) in `Effects.lua`, driven by the flicker and night values it already works out | S | ✅ one picture from `globe_fx.py` |
| A6 | **Hour circle** | A small brass dial at the top of the ring, as on real desk globes, its hand at the game's time. Point at it for the time | `GetGameTime`, a dial and a hand turned with `SetRotation`, laid out from `ns.RING` | S | ✅ |
| A7 | **Night side** | A soft dusk band and a darker night half drift across the ball with the game's time; towns on the night side show tiny warm lamps | The cloud shadows' way (a sliding picture on a coarse layer, `Effects.lua`), placed from `GetGameTime`; lamps are marks from the towns. Off as it comes; must not darken marks | M | ✅ was "not needed for parity" in the blueprint, so this is a new choice |
| A8 | **Living coastline** | The ripple lines along the coasts breathe in and out slowly, like a tide, at continent zoom | `globe_art.py` writes the ripples as a thin layer of their own; `Effects.lua` moves its texture a little, as with the Maelstrom | S | ✅ one more layer: measure it |
| A9 | **Ink ships that sail** | A tiny ink ship or zeppelin moves along each dashed crossing line, docks and turns back | Crossings from `Trails:Crossings()` (drawn already in `Travel.lua`); each ship is a mark moved along the line on Routes' guessed ride and wait. The tooltip says it is not the real ship | M | ✅ two pictures |
| A10 | **Seasons and holidays** | Frost creeping in at the corners and on the ring in winter or Winter Veil; orange candlelight in Hallow's End week | Month from `C_DateAndTime.GetCurrentCalendarTime`; holidays from `C_Calendar`; a tint and a corner picture into `Effects.lua` | S each | ⚠️ the month is safe; holidays depend on Forever's calendar |
| A11 | **A desk under the globe** | In full screen, the globe stands on a dark wooden desk with dividers, a quill and inkpot, and a folded letter. The letter opens the quest log; the dividers start Measure (C4) | Pictures under the ball, full screen only, some of them buttons. Must leave room for the quest log | M | ✅ about 1 MB of hand-made art |

## B. Motion and moments

| # | Idea | What you see | How it would be built | Size | Forever |
|---|---|---|---|---|---|
| B1 | **Fly-to that lifts out** | Go To, a quest clicked in the log or a map link far away: the globe pulls back, turns and dives in, rather than gliding along the surface | The glide in `Globe.lua`: zoom out by an amount that grows with the angle travelled, eased in and out | S | ✅ |
| B2 | **Marks inked in** | A new mark comes in with a small ink blot that settles into its icon; a removed one fades like drying ink; a new route draws itself along its length in half a second | A start time a mark in `Marks.lua`, a scale and alpha over 0.3 s, one blot picture; lines drawn to a share of their length. Not for a source's whole list on opening | S | ✅ |
| B3 | **Closing** | The globe spins down, the candle dims, the window fades, with a soft click. Under 0.4 s; any input or a fight closes it at once | The opening played backwards, in `Effects.lua` | S | ✅ |
| B4 | **Paper sounds** | A soft rustle as a drag starts, a tick when the turning stops or a zone is fitted | Game sounds by number, rate-limited, under Map Sounds. Finding good sounds in the game's files is the work | S | ✅ |
| B5 | **Turntable** | Left alone for 20 seconds while zoomed out, the globe slowly turns by itself. Any input stops it | A slow drift in `Globe.lua`. The globe is redrawn only when something moves (`dirty`), so this costs drawing time while it turns: off as it comes, or full screen only | S | ✅ |

## C. Useful at a glance

| # | Idea | What you see | How it would be built | Size | Forever |
|---|---|---|---|---|---|
| C1 | **Places still to discover** | In a zone, a small faded "?" at the middle of each part not yet discovered; the zone's hover text says "Discovered 7 of 11" | `globe_explore.py` adds a middle point for each piece; `Explore.lua` lists the pieces not found as a source of marks from zone zoom in | S–M | ✅ data already in `Covers.lua` |
| C2 | **Hearthstone mark** | A hearth mark at your inn. Its tooltip: the inn, the hearthstone's cooldown, and the time from there to your route's next stop | `GetBindLocation()` gives a name: matched to `ns.AREAS` or QuestieDB's innkeeper there. `GetItemCooldown(6948)` | S | ✅ the name can match two places, rarely |
| C3 | **Find a place or a service** | A search box in Go To: "Booty Bay", "Ratchet", "innkeeper", "warrior trainer". Pick one and the globe flies there with a pin | `ns.AREAS` (831 names), zones, `C_AreaPoiInfo`, flight points, and QuestieDB's NPCs through the base | M | ⚠️ check which NPC fields the base's QuestieDB gives (name and faction are used today; `npcFlags` and the subname are not yet) |
| C4 | **Measure with the dividers** | Alt-drag stretches brass dividers between two places: the distance in yards and, with Routes, the time ("about 6 min, 1 flight") | Two marks and a line; the planner asked once on letting go | M | ✅ |
| C5 | **Dock board** | At a dock or zeppelin tower, a small brass plate on the globe: where it goes, the ride, "next about 2 min (guessed)", which becomes "(learned)" after a few rides | The ends of the crossings in Routes' `Crossings.lua`; departures learned from when your own place starts moving along the line | M | ⚠️ the game gives no ships or timetable: all guessed or learned, and the plate must say which |

## D. Travel

| # | Idea | What you see | How it would be built | Size | Forever |
|---|---|---|---|---|---|
| D1 | **The flight network** | At continent zoom, faint ink arcs join every pair of flight points with a direct flight; those you know solid, the rest dotted. Point at a flight point and its flights light up | Routes' map data has the links (`D.flights`); `Trails` offers them with one new call; drawn as arcs by the line layer, as flights already are | S–M | ✅ |
| D2 | **The flight in progress** | On a gryphon or wind rider the globe shows the whole arc: behind you in solid ink, ahead dashed, "Booty Bay in 3:40". Each flight's time is learned, so the second flight on a route is right | `UnitOnTaxi`, your own `UnitPosition`; the start and end from the flight map when you pick, kept a pair of flight points | M | ✅ to look at in the game: your place while flying |
| D3 | **Fly from the globe** | With a flight master's map open, the globe opens beside it, zoomed to your continent, the points you can reach lit. Click one for its route and cost; click again to fly | The game's taxi functions (`NumTaxiNodes`, `TaxiNodeName`, `TaxiNodeCost`, `TakeTaxiNode` on your own click) | M | ⚠️ `TakeTaxiNode` is what the game's own flight map calls; try it out of combat. If it is blocked, show and light up only |

## E. Your story

| # | Idea | What you see | How it would be built | Size | Forever |
|---|---|---|---|---|---|
| E1 | **Deaths and levels on the globe** | Small ink crosses where you died, gold numbers where you gained each level; point at one for the date and level | `PLAYER_DEAD` (the corpse's place from `C_DeathInfo`) and `PLAYER_LEVEL_UP`, kept a character; a source of marks. Not the killer's name (the combat log may be restricted) | M | ✅ from installation on only |
| E2 | **Footprints** | Very faint pencil stipple over the ground you have walked, darker where you go often | Your place every few seconds out of combat into cells of about 133 yards a continent (small saved data); one stipple picture a cell in view from zone zoom in, capped | M | ✅ watch the drawing time |
| E3 | **Explorer's ledger** | A parchment page: "Discovered 61% of Kalimdor", zones complete, flights taken, deaths, yards run (Plainsrunning's records) | Counts from `Covers.lua`, from D2, E1 and E2, and from Plainsrunning through the base. One parchment frame | M | ✅ no achievements in this game, so none are used |

## F. Showing it off, and with others

| # | Idea | What you see | How it would be built | Size | Forever |
|---|---|---|---|---|---|
| F1 | **Photo mode** | One key hides the buttons, coordinates and numbers, goes full screen, eases to a good angle, adds an optional signed cartouche (name, level, date, % discovered), and takes the screenshot | Hide the window's parts, `Screenshot()` the next frame, put them back. Out of combat only; the name is optional | S–M | ⚠️ `Screenshot()` is in the docs with no protection flag; untried |
| F2 | **Ping on the globe** | Alt-click a place: everyone in your group with the Globe sees an ink ring pulse there in your class colour | `C_ChatInfo.SendAddonMessage` to the party or raid, rate-limited; a mark that lives 10 seconds | M | ✅ only those with the addon |
| F3 | **Guild members near your level** | The guild's mark on a zone picks out those within 3 levels of you; its menu has Whisper (it opens the chat line, you send it) | `Social.lua` has the levels already | S | ✅ |
| F4 | **Share this view** | A link in chat that turns someone else's globe to the same place and pins | The map pin link already does most of it; a link of our own needs a chat filter | M | ❓ whether the server lets a link of our own through |
| F5 | **The group's route** | The leader's My Route stops show on the members' globes, numbered in the leader's colour, with Copy To My Route | Stops sent in addon messages; a source of marks; copied through the base's `MyRoute` | L | ✅ design work (versions, message size) |

## G. Comfort and readability

| # | Idea | What you see | How it would be built | Size | Forever |
|---|---|---|---|---|---|
| G1 | **Reduce Motion** | One setting turns off the flicker, clouds, Maelstrom, turntable, ink-ins and the lift-out; glides become short fades | One setting read by `Effects.lua`, `Marks.lua` and the glide | S | ✅ |
| G2 | **Colors for color blindness** | Another set of colors for the level wash (blue, teal, yellow, orange, magenta) | Swap the palette in `Wash.lua`. Hatching would need pictures cut a zone by the tools: later, if asked | S | ✅ |
| G3 | **Name and mark size** | Sliders for the size of names and marks; a soft paper backing behind names over busy ground pictures | A scale on the labels' FontStrings and the marks; a small plaque picture | S | ✅ |
| G4 | **Fade while moving, hold to look** | The window fades while you run, as the game's map can; a key shows the globe only while it is held | `PLAYER_STARTED_MOVING` / `STOPPED`; a binding that runs on key up | S | ✅ |
| G5 | **Saved views** | Ctrl+1 to 4 keep the view; 1 to 4 go back to it; also listed in Go To | The middle, zoom and style kept a character | S | ✅ |

## Left out on purpose

- **Real relief, tilt, glass and reflections:** there are no shaders or masks, only bent flat pictures.
- **Weather:** this game gives addons no weather.
- **Where NPCs, enemies or guild members stand in a zone:** not given; `UnitPosition` is for you and your group, and the guild list says only the zone.
- **Anything that acts for you** (taking a flight by itself, boarding): automation.
- **A small globe always on screen:** it would compete with the minimap and cost drawing time while you play.
- **Exact boat timetables:** the game does not give them, so C5 says guessed or learned.

## A suggested order

1. **The look, cheaply:** A1, A4, A5, B1, B2. Tool work and small Lua; nothing to try first.
2. **Useful now:** C1, C2, D1. The data is there.
3. **The set pieces:** A3 and A2 (they need a frame picture and letter placing), then D2 and F1 with B5.
4. **When asked:** A7 night side, A11 the desk, the social ideas (F2, F5), E1 to E3.
