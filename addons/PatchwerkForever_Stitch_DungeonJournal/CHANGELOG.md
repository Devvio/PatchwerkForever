# Patchwerk Forever: Dungeon Journal (Stitch)

## 1.3.4

Two wrong stops in the quest list, found against DungeonJournal 3.0.15.

- **A quest you can no longer get is not a stop.** With Blackfathom Villainy turned in and In Search of Thaelrid never taken, the list still sent you to accept In Search of Thaelrid. It now leaves out the quests the journal counts as lost.
- **Optional quests are not asked for first.** The list sent you to Divine Retribution as needed for A Taste of Flame, though the journal marks that chain as optional. Optional quests, and those that only point you to the next one, no longer hold a quest back.
- Ready for patch 1.60.2: the game no longer lists this addon as out of date there. DungeonJournal itself lists only 1.60.1 so far, so until it is updated, 1.60.2 needs **Load out of date AddOns** ticked in the game's addon list for it.

## 1.3.3

Brought up to DungeonJournal 3.0.7.

- **The spot you put on the journal's map comes first again.** DungeonJournal 3.0.7 has its own map arrow back, but the arrow follows your quests and no longer goes to a spot you put on the map (save a step of the Cozy Sleeping Bag chain). Because the journal has an arrow again, this addon had stopped listening for those spots, and the list followed the arrow only. It now listens after the journal's own arrow, which is left as it is.
- **The spot you put on the map comes before the journal's arrow.** It leads until you take it off the map or skip it; then the journal's arrow leads, as before. A spot where a quest is turned in still counts only once that quest is complete.
- Everything else the list reads was checked against 3.0.7 and is unchanged.

## 1.3.2

Brought up to DungeonJournal 3.0.2.

- **The spot you put on the journal's map comes first again.** DungeonJournal 3.0 took out its own map arrow, which the list read to put the spot you asked for first; since then that spot was left out without a word. 3.0 still tells an arrow of each spot it puts on its map and each one it takes off, when there is one to tell, so this addon now listens there in its place. Nothing else of the journal is changed. A spot where a quest is turned in still counts only once that quest is complete.
- Everything else the list reads (the dungeons you track, their quests, where each starts and is turned in, the quests needed first, and the journal's word on what is turned in and what is for you) was checked against 3.0.2 and is unchanged.

## 1.3.1

- **A quest chain page you track is routed again at its hand-ins** (the Cozy Sleeping Bag). When the journal's arrow pointed at the hand-in of one of the chain's steps ("... and that note you found"), the route had nowhere to go: the step's quest was looked for only in the dungeons' quest lists, and the journal keeps a chain's steps apart from them. It is now found there too.
- A quest in your log with no objectives counts as ready to hand in, as the chain's steps are, though the game may not call it complete until it is handed in.

## 1.3.0

Brought up to DungeonJournal 2.1.7.

- **The list leaves out the quests the journal leaves out**: other classes' quests (with the journal's Show All Class Quests on), quests no longer available, and quests its RPG Mode keeps locked.
- **A quest counts as handed in when the journal says so**, which covers the Mallet of Zul'Farrak, a choice between two quests, and a quest done once. The Mallet's page no longer sends you to accept it once you have the mallet.
- **A quest that starts from an item** (one a creature drops) is no longer sent to its hand-in to be accepted; it has no stop until you hold it.
- **A step that is an item and not a quest** (the Gnomeregan punch cards) no longer holds up the quest after it.
- **Your corpse is not a stop**: while you are a ghost the journal's arrow points there, and that is left to the game.

## 1.2.2

- The line that says Route Dungeon Journal Quests is disabled points to `/patchwerk config`, where Patchwerk Forever 2.10.0 keeps the options.

## 1.2.1

- **Now named Patchwerk Forever: Dungeon Journal (Stitch)**: the name comes first and what kind of addon it is after it, in brackets (it was Stitch (Dungeon Journal)). The options page is named the same way.

## 1.2.0

- A journal quest in My Route shows its zone.
- **Skips can be taken back.** `/tracker back` and Previous Step in the tracker take back the last skip, or the last stop you brought to the front. The first skip of a session says how. When every stop is skipped, the key binding (or `/patchwerk dj`) brings them all back.
- **The stop you click leads.** A click on the stop shown next skips the one you are on and leads to the one you clicked, not to a third that happens to be nearer.
- **The lead does not flip.** The stop that leads keeps the lead unless another is clearly nearer, so two stops about as near as each other no longer take turns as you walk, each turn a new trail.
- **The journal's map arrow on a listed stop is that stop**, not a second one beside it: it keeps the stop's own words and can be skipped. An arrow elsewhere can be skipped too now, and no step is numbered past the total.
- **It says why the list is empty**: no dungeon tracked, every quest turned in, the rest of the work inside the dungeon (with the counts), the setting disabled, the journal not running, or its data not found.
- `/patchwerk dj` takes `on`, `off` and `status`; alone it still starts or stops. Starting says how many stops there are and which is first. The binding is now called **Toggle Dungeon Journal Route** (your saved key is kept) and is under **Patchwerk Forever** in Key Bindings.
- **Dungeon Journal Before RestedXP** is now called **Dungeon Journal First** (it is saved as before). Its chat lines carry a colored tag of their own.
- DungeonJournal is now a required dependency, as the description always said: without it this addon does not load, and the addon list shows what is missing.
- With a Patchwerk Forever too old for it, it now names itself and the version it needs (2.4.0 or later).

## 1.1.0

- **The journal's quests can go in My Route** (with Patchwerk Forever 2.6.0): a quest not yet picked up is routed to where the journal says it starts, or to the quest that must be done first; once you take it, it is a quest in your log.
- **The Dungeon Journal can be your focus**, chosen in Tracker (Thread) or Routes (Thread), while the journal is running and Route Dungeon Journal Quests is enabled.

## 1.0.2

- **No more trips to a hand-in before the quest is done.** The Dungeon Journal points its own map arrow at a quest's hand-in as soon as the quest is in your log, and the list followed that arrow first. An arrow to a hand-in is now followed only once that quest is finished (seen with the Wailing Caverns quests). Its other points, and the list's own stops, are as before.

## 1.0.1

- With no RestedXP guide loaded, the Dungeon Journal list no longer becomes the main route by itself. It is followed only while you select it, unless Dungeon Journal Before RestedXP is enabled. Needs **Patchwerk Forever 2.5.0**; with an older one it behaves as before.

## 1.0.0

The first release.

- The quests of the dungeons you track in DungeonJournal become a list to route through: where to accept each, and where to turn it in once it is done.
- Tracker (Thread) lists it beside your levelling guide; click it and Routes (Thread) leads you from one stop to the next, nearest first.
- A quest that needs another done first sends you to that one. A spot you point the journal's own map arrow at comes first.
- A binding and `/patchwerk dj` start and stop it without a mouse.
- A setting makes it the main route ahead of RestedXP, for a session of dungeon quests.
- Needs **Patchwerk Forever 2.4.0** or later and **DungeonJournal**. Nothing of DungeonJournal is changed or copied.
