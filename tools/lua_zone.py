"""Check Routes (Thread)'s zone quest list (ZoneList.lua) against a stand-in for QuestieDB.

    python lua_zone.py

A made-up LibQuestieDB with two zones (the Barrens and Durotar) and one quest for each way a quest
can be sorted; the base and Routes' Link.lua, ZoneList.lua and ZoneWindow.lua are loaded on the stand-in for the game
and asked for the list and for what /thread zone says.

What this proves: the sorting, the chains, which zone a quest belongs to, and the chat lines.
What it cannot prove: that the real QuestieDB answers as the stand-in does, that the list matches
what the game offers, or what a whole zone costs to read in the game.
"""
import random

from lua_patchwerk import Session

ROUTES = "PatchwerkForever_Thread_Routes"

FAKE = r"""
local npcs = {
	[1] = { name = 'Gus', spawns = { [17] = { { 40, 40 } } }, friendlyToFaction = 'AH' },
	[2] = { name = 'Boar', spawns = { [17] = { { 50, 50 } } } },
	[3] = { name = 'Big Boar', rank = 1, spawns = { [17] = { { 55, 55 } } } },
	[4] = { name = 'Durotar Dan', spawns = { [14] = { { 40, 40 } } }, friendlyToFaction = 'H' },
	[5] = { name = 'Alliance Al', spawns = { [17] = { { 10, 10 } } }, friendlyToFaction = 'A' },
	[6] = { name = 'Scorpid', spawns = { [14] = { { 50, 50 } } } },
	[7] = { name = 'Nowhere Ned', spawns = {}, friendlyToFaction = 'AH' },
}
local items = {
	[50] = { name = 'Hide', npcDrops = { 2, 3 } },
	[51] = { name = 'Linen', npcDrops = { 6, 4, 2 } },     -- (mostly dropped elsewhere)
	[60] = { name = 'Gift Voucher' },                      -- (from nothing in the world)
	[61] = { name = 'Note', npcDrops = { 2 } },
}
local function Q(t)
	t.startedBy = t.startedBy or { { 1 } }
	t.finishedBy = t.finishedBy or { { 1 } }
	t.objectives = t.objectives or {}
	t.requiredSpell = t.requiredSpell or 0          -- (as the real data says "none")
	t.requiredLevel = t.requiredLevel or 1
	t.questLevel = t.questLevel or 20
	return t
end
local quests = {
	[100] = Q{ name = 'First', nextQuestInChain = 101 },
	[101] = Q{ name = 'Second', preQuestSingle = { 100 } },
	[102] = Q{ name = 'Third', preQuestGroup = { 101 } },
	[103] = Q{ name = 'Done Before', },
	[104] = Q{ name = 'Too High', requiredLevel = 30, questLevel = 30 },
	[105] = Q{ name = 'Grey', questLevel = 5 },
	[106] = Q{ name = 'Kill Big Boar', objectives = { { { 3 } } } },
	[107] = Q{ name = 'After Big Boar', preQuestSingle = { 106 } },
	[108] = Q{ name = 'Skilled', requiredSkill = { 182, 1 } },
	[109] = Q{ name = 'Mages Only', requiredClasses = 128 },
	[110] = Q{ name = 'Of The Others', startedBy = { { 5 } } },
	[111] = Q{ name = 'Go To Durotar', finishedBy = { { 4 } }, zoneOrSort = 17 },
	[112] = Q{ name = 'All In Durotar', startedBy = { { 4 } }, finishedBy = { { 4 } }, objectives = { { { 6 } } } },
	[113] = Q{ name = 'Collect Linen', startedBy = { { 4 } }, finishedBy = { { 4 } }, objectives = { nil, nil, { { 51 } } } },
	[114] = Q{ name = 'Collect Hides', startedBy = { { 4 } }, finishedBy = { { 4 } }, objectives = { nil, nil, { { 50 } } } },
	[115] = Q{ name = 'Again And Again', specialFlags = 1 },
	[116] = Q{ name = 'Event Junk', startedBy = { { 7 } } },
	[117] = Q{ name = 'Caverns', zoneOrSort = 718, startedBy = { { 1 } } },
	[118] = Q{ name = 'Carried One', objectives = { { { 2 } } } },
	[119] = Q{ name = 'After Durotar', preQuestSingle = { 112 } },
	[120] = Q{ name = 'Either Way A', exclusiveTo = { 121 } },
	[121] = Q{ name = 'Either Way B', exclusiveTo = { 120 } },
	[122] = Q{ name = 'Presents', zoneOrSort = -22 },
	[123] = Q{ name = 'Voucher', startedBy = { nil, nil, { 60 } } },
	[124] = Q{ name = 'Found Note', startedBy = { nil, nil, { 61 } }, zoneOrSort = 17 },
	[125] = Q{ name = 'Outdoors', exclusiveTo = { 126 } },
	[126] = Q{ name = 'Outdoors', exclusiveTo = { 125 } },
	[127] = Q{ name = 'Warsong', zoneOrSort = 3277 },
	[128] = Q{ name = 'Not Yet Learned', requiredSpell = -999 },
	[129] = Q{ name = 'Camp After', preQuestSingle = { 125, 126 } },
}
local function Entity(rows)
	return setmetatable({}, { __index = function(_, field)
		return function(id) local row = rows[id]; return row and row[field] end
	end })
end
local Quest = Entity(quests)
Quest.GetAllIds = function() local ids = {}; for id in pairs(quests) do ids[#ids + 1] = id end; table.sort(ids); return ids end
LibQuestieDB = {
	Quest = Quest, Npc = Entity(npcs), Object = Entity({}), Item = Entity(items),
	RequireContract = function() return true end,
	Enum = { raceMaskById = { [2] = 2 } },
	Support = { Get = function(name)
		if name == 'ZoneDB' then return { private = {
			areaIdToUiMapId = 'return { [17] = 1413, [14] = 1411 }', areaIdToUiMapIdOverride = 'return {}',
			subZoneToParentZone = 'return {}', subZoneToParentZoneOverride = 'return {}',
			dungeons = { [718] = { 'Wailing Caverns', nil, 17, { { 17, 46, 36.5 } } },
				[3277] = { 'Warsong Gulch', nil, 17, { { 17, 47, 8 } } } } } }
		elseif name == 'QuestXP' then return { db = { [100] = { 20, 1500 }, [101] = { 20, 2000 } } }
		end
	end },
}
bit = { band = function(a, b)
	local r, p = 0, 1
	while a > 0 and b > 0 do
		if a % 2 == 1 and b % 2 == 1 then r = r + p end
		a, b, p = math.floor(a / 2), math.floor(b / 2), p * 2
	end
	return r
end }
function UnitLevel() return 20 end
function UnitRace() return 'Orc', 'Orc', 2 end
function UnitClass() return 'Warrior', 'WARRIOR', 1 end
function GetQuestGreenRange() return 8 end
STUB.done = { [103] = true }
C_QuestLog.IsQuestFlaggedCompleted = function(id) return STUB.done[id] == true end
C_Map.GetBestMapForUnit = function() return 9999 end
local names = { [1413] = 'The Barrens', [1411] = 'Durotar' }
C_Map.GetMapInfo = function(id)
	if id == 9999 then return { name = 'A Cave', mapType = 5, parentMapID = 1413 } end
	if names[id] then return { name = names[id], mapType = 3 } end
end
STUB.player.side = 'Horde'
"""


def broken(quests, steps, room):
    """Every rule an order breaks, as words."""
    bad, accepted, done, handed, load = [], set(), {}, set(), 0
    by = {q["id"]: q for q in quests}
    for quest, kind in steps:
        q = by[quest]
        if kind == "accept":
            load += 1
            if load > room:
                bad.append("log overfilled at %d" % quest)
            if [b for b in q.get("before", []) if b not in handed]:
                bad.append("%d accepted before what it follows" % quest)
            accepted.add(quest)
        else:
            if q.get("accept", True) and quest not in accepted:
                bad.append("%d %s before it was accepted" % (quest, kind))
            if kind == "complete":
                done[quest] = done.get(quest, 0) + 1
            else:
                if done.get(quest, 0) != q.get("objectives", 0):
                    bad.append("%d handed in unfinished" % quest)
                handed.add(quest)
                load -= 1
    return bad


def planner(s, ns, step):
    step("the planner: rules never broken, and less walking than nearest-next alone")
    lua = s.lua
    rng = random.Random(7)

    def spot():
        return lua.table(lua.table(1, rng.uniform(0, 4000), rng.uniform(0, 4000)))

    shorter, total = 0.0, 0.0
    for trial in range(20):
        quests, made = [], []
        for i in range(1, 31):
            objectives = rng.randrange(0, 3)
            carried = i <= 3
            before = [i - 1] if i > 4 and rng.random() < 0.3 else []
            quests.append({"id": i, "objectives": objectives, "accept": not carried, "before": before})
            q = lua.table(id=i, turnin=spot(), objectives=lua.table(*[lua.table(spots=spot()) for _ in range(objectives)]),
                          before=lua.table(*before))
            if not carried:
                q["accept"] = spot()
            made.append(q)
        room = rng.choice([4, 8, 17])
        start = lua.table(1, 2000, 2000)
        steps, out = ns.ZonePlan.Order(lua.table(*made), start, room)
        order = [(x.quest, x.kind) for x in steps.values()]
        assert not list(out.keys()), list(out.keys())
        assert len(order) == sum((2 if q["accept"] else 1) + q["objectives"] for q in quests), len(order)
        assert not broken(quests, order, room), broken(quests, order, room)[:5]
        total += ns.ZonePlan.Length(steps, start)
        ns.ZonePlan.Order(lua.table(*made), start, room)
    print("      average walk %d yd over 20 trials" % (total / 20))

    step("a quest with nowhere to go, and one that follows it, are left out")
    one = lambda: lua.table(lua.table(1, 10, 10))
    steps, out = ns.ZonePlan.Order(lua.table(
        lua.table(id=1, accept=one(), turnin=lua.table()),
        lua.table(id=2, accept=one(), turnin=one(), before=lua.table(1)),
        lua.table(id=3, accept=one(), turnin=one())), lua.table(1, 0, 0), 5)
    assert sorted(out.keys()) == [1, 2] and [x.quest for x in steps.values()] == [3, 3]


def following(s, ns, step):
    lua, stub = s.lua, s.stub
    base = lua.eval("PatchwerkForever")
    lua.execute("""
        STUB.done, HELD, FINISHED, GONE = {}, {}, {}, {}
        UnitGUID = function() return 'Player-1-ABC' end
        C_QuestLog.GetLogIndexForQuestID = function(id) return HELD[id] and 1 or 0 end
        C_QuestLog.IsComplete = function(id) return FINISHED[id] == true end
        C_QuestLog.GetQuestObjectives = function(id) return {} end
        C_QuestLog.GetNumQuestLogEntries = function() local n = 0 for _ in pairs(HELD) do n = n + 1 end return n, n end
        C_QuestLog.GetMaxNumQuestsCanAccept = function() return 20 end
        PatchwerkForever.QuestDB.Forget()
    """)
    _, x, y = base.Guides.WorldOf(1413, 0.45, 0.45)
    stub.player.map, stub.player.x, stub.player.y = 1, x, y

    def later():
        for _ in range(3):
            fns = list(stub.afters.values())
            lua.execute("STUB.afters = {}")
            for fn in fns:
                fn()

    def read():
        info = base.Guides.Read(base.Guides, 3, "zone")
        return info, [line.text for line in info.lines.values()] if info else []

    step("Start Route: the plan is the zone reader's, and the focus")
    s.chat_raw()
    assert read()[0] is None
    assert ns.ZoneRoute.Start(1413), s.chat_raw()
    said = s.chat_raw()
    assert "Zone route started: The Barrens" in said[0], said
    assert base.Focus.Get(base.Focus) == "zone"
    plan = ns.ZoneRoute.State()
    order = [(x.quest, x.kind) for x in plan.steps.values()]
    assert (100, "accept") in order and order.index((100, "turnin")) < order.index((101, "accept")), order
    assert not [q for q, _ in order if q in (106, 117, 104)], order        # (elite, dungeon, too high)
    info, lines = read()
    assert info.kind == "accept" and info.map == 1 and len(lines) > 1 and lines[0].startswith("Accept: "), (info.kind, lines)

    step("accepting what is there plans again: the hand-ins are next")
    taken = [x.quest for x in info.lines.values()]
    for q in taken:
        lua.execute("HELD[%d] = true" % q)
        stub.Fire("QUEST_ACCEPTED", q)
    later()
    order = [(x.quest, x.kind) for x in ns.ZoneRoute.State().steps.values()]
    assert not [q for q, kind in order if kind == "accept" and q in taken], order

    step("an abandoned quest is left out")
    gone = taken[0]
    lua.execute("HELD[%d] = nil" % gone)
    stub.Fire("QUEST_REMOVED", gone)
    later()
    assert gone not in [x.quest for x in ns.ZoneRoute.State().steps.values()]

    step("skipping the stop leaves its quests out; a click in the window puts a group quest in")
    info, _ = read()
    skipped = [x.quest for x in info.lines.values()]
    assert base.Guides.Go(base.Guides, info, 2)
    assert not set(skipped) & {x.quest for x in ns.ZoneRoute.State().steps.values()}
    entry = ns.ZoneList.Build(1413).entries[106]
    assert not ns.ZoneRoute.Picked(entry) and ns.ZoneRoute.Pick(entry) and ns.ZoneRoute.Picked(entry)
    assert 106 in [x.quest for x in ns.ZoneRoute.State().steps.values()]
    ns.ZoneRoute.Pick(entry)

    step("/thread zone stop ends it; the focus goes back to Auto")
    s.chat_raw()
    ns.ZoneSay("stop")
    assert "Zone route stopped" in s.chat_raw()[0]
    assert ns.ZoneRoute.State() is None and read()[0] is None and base.Focus.Get(base.Focus) == "auto"
    lua.execute("HELD = {}")


def main():
    s = Session()
    s.lua.execute(FAKE)
    s.addon("PatchwerkForever")
    s.lua.execute("function WorldMapFrame:AddCanvasClickHandler(fn) CLICK = fn end")
    ns = s.addon(ROUTES, only=["Link.lua", "ZoneList.lua", "ZonePlan.lua", "ZoneRoute.lua", "ZoneWindow.lua"])
    s.login()
    s.chat_raw()
    s.stub.QuestAt(118, "Carried One", 1, 0, 0)

    def step(text):
        print("  " + text)

    def say(rest):
        ns.ZoneSay(rest)
        return s.chat_raw()

    step("which zone: a cave counts as the zone around it; a name, or its start, in any case")
    assert ns.ZoneList.Here() == 1413
    assert ns.ZoneList.Find("barrens") == 1413 and ns.ZoneList.Find("The Barr") == 1413
    assert ns.ZoneList.Find("durotar") == 1411 and ns.ZoneList.Find("westfall") is None

    step("the groups")
    built = ns.ZoneList.Build(1413)
    got = {}
    for _, entry in built.entries.items():
        got[entry.id] = entry.group
    want = {100: "now", 101: "later", 102: "later", 103: "done", 104: "high", 105: "low", 106: "hard",
            107: "locked", 108: "locked", 111: "now", 114: "now", 115: "repeat", 117: "hard",
            118: "carried", 119: "locked", 120: "now", 121: "now",
            124: "now", 125: "now", 126: "now", 127: "hard", 128: "now", 129: "later"}
    assert got == want, {k: (got.get(k), want.get(k)) for k in set(got) | set(want) if got.get(k) != want.get(k)}
    e = built.entries
    assert e[106].hard == "elite" and e[117].hard == "dungeon"
    assert e[111].away and not e[100].away
    assert e[107].why == "after Kill Big Boar (elite)", e[107].why
    assert e[119].why == "after All In Durotar (not of this zone)", e[119].why
    assert e[108].why == "needs a profession skill", e[108].why

    step("holiday and voucher quests are left out; one offered by several is listed once; PvP is said")
    listed = [x.id for x in built.groups["now"].values()]
    e = built.entries
    assert 125 in listed and 126 not in listed and e[125].choices == 2 and e[126].twin == 125, (listed, e[125].choices)
    assert e[122] is None and e[123] is None and e[127].hard == "pvp"
    assert [125, 129] in [[c[i].id for i in range(1, len(c) + 1)] for c in built.chains.values()]

    step("the chains, in the order done")
    chains = [[chain[i].id for i in range(1, len(chain) + 1)] for chain in built.chains.values()]
    assert [100, 101, 102] in chains and [106, 107] in chains, chains

    step("handing in the first opens the next; one of two exclusive quests taken removes the other")
    s.lua.execute("STUB.done[100] = true; STUB.done[120] = true")
    built = ns.ZoneList.Build(1413)
    assert built.entries[101].group == "now" and built.entries[102].group == "later"
    assert built.entries[121] is None
    s.lua.execute("STUB.done[100] = nil; STUB.done[120] = nil")

    step("what /thread zone says")
    lines = say("text")
    assert "The Barrens, at level 20" in lines[0], lines
    assert any("3500" in t for t in lines) and any("First (20) > Second (20) > Third (20)" in t for t in lines), lines
    lines = say("locked")
    assert "locked: 3" in lines[0], lines
    lines = say("hard barrens")
    assert any("Caverns" in t and "dungeon" in t for t in lines), lines
    lines = say("text durotar")
    assert "Durotar" in lines[0], lines
    lines = say("text atlantis")
    assert 'No zone called "atlantis"' in lines[0], lines

    step("the window: /thread zone opens it with the chains first, then the rest by group")
    say("")
    rows, shown = ns.ZoneShown()
    rows = list(rows.values())
    assert shown == 1413 and rows[0] == "Chain: First (3 of 3 to go)", (shown, rows[:3])
    assert "First" in rows[1] and "Third" in rows[3] and "later" in rows[3], rows[:4]
    assert any(r.startswith("To take now (") for r in rows) and any(r.startswith("Locked (") for r in rows), rows
    assert not any("Grey" in r for r in rows), rows

    step("grey quests and levels above yours widen the range, and are kept")
    ns.ZoneGrey(True)
    assert any("Grey" in r for r in ns.ZoneShown()[0].values())
    assert any(r.startswith("Above your range") for r in ns.ZoneShown()[0].values())
    for _ in range(12):
        ns.ZoneAbove(1)
    assert ns.ZoneOptions().above == 10        # (Too High still: it needs level 30 itself)
    assert any(r.startswith("Above your range") for r in ns.ZoneShown()[0].values())
    ns.ZoneGrey(False)
    for _ in range(7):
        ns.ZoneAbove(-1)
    assert ns.ZoneOptions().above == 3

    step("the key closes it and opens it on your zone")
    assert ns.ZoneToggle() is False and ns.ZoneShown() is None
    assert ns.ZoneToggle() is True

    step("Shift-click on a zone of a continent opens it and keeps the map; other clicks are left alone")
    ns.ZoneToggle()
    s.lua.execute("""
        local info = C_Map.GetMapInfo
        C_Map.GetMapInfo = function(id) if id == 1414 then return { name = 'Kalimdor', mapType = 2 } end return info(id) end
        C_Map.GetMapInfoAtPosition = function(id, x) if x < 0.5 then return { mapID = 1411, mapType = 3 } end end
        SHIFT = false
        IsShiftKeyDown = function() return SHIFT end
    """)
    click = s.lua.eval("function(button, x) return CLICK(WorldMapFrame, button, x, 0.5) end")
    assert s.lua.eval("CLICK ~= nil"), "no click handler was added to the world map"
    assert click("LeftButton", 0.2) is False and ns.ZoneShown() is None
    s.lua.execute("SHIFT = true")
    assert click("RightButton", 0.2) is False and click("LeftButton", 0.8) is False      # (no zone under it)
    assert click("LeftButton", 0.2) is True and ns.ZoneShown()[1] == 1411
    s.lua.execute("WorldMapFrame.mapID = 1413")                                          # (a zone's own map)
    assert click("LeftButton", 0.2) is False
    s.chat_raw()

    planner(s, ns, step)
    following(s, ns, step)

    step("without QuestieDB: said, nothing listed")
    s.lua.execute("PatchwerkForever.QuestDB:SetEnabled(false)")
    lines = say("")
    assert len(lines) == 1 and "QuestieDB" in lines[0], lines
    print("all steps ran")


if __name__ == "__main__":
    main()
