"""Globe (Thread) and what is in the world: the checks of cycles 101 to 200 (GLOBE-CYCLES-4.md).

    python lua_globe.py world             all of them, side by side (each has a session of its own)
    python lua_globe.py world 101 104     only those

They ask the real QuestieDB, in its set for Forever: a checkout of https://github.com/Questie/QuestieDB, found by
the environment's QUESTIEDB or at ../../questie/questiedb, or else the addon installed in the game (questiedb.py).
It is not in this folder, and with neither these checks are passed over, with a word saying so. Its old global raises an error here when anything reads it.
"""
import functools
import json
import math
import os
import re
import sys
import time

import globe_hands
import globe_maps
import globe_shot
import lua_globe
import questiedb
from globe_maps import Maps

HERE = os.path.dirname(os.path.abspath(__file__))
REAL = next((p for p in (os.environ.get("QUESTIEDB"), os.path.join(HERE, "../../questie/questiedb"), "/home/user/questie/questiedb")
             if p and os.path.exists(os.path.join(p, "QuestieDB.toc"))), None)
INSTALLED = None if REAL else questiedb.folder()

# its own stand-in for the game is put away again, so that ours stays; what it makes for others stays too
CHECKOUT = r"""
local was = {}
for k, v in pairs(_G) do was[k] = v end
local client, metadata = dofile('emulator/client.lua'), dofile('emulator/metadata.lua')
client.install({ expansion = 'Forever', faction = STUB.faction or 'Horde' })
metadata.loadAddon('QuestieDB.toc', 'QuestieDB', '.', 'forever')
for k, v in pairs(was) do _G[k] = v end
"""
LOAD = r"""
SHOT = SHOT or {}
bit = { band = function(a, b)          -- (as the game's: 32 bits and no more)
    local r, p = 0, 1
    a, b = a % 2 ^ 32, b % 2 ^ 32
    while a > 0 and b > 0 do
        if a % 2 == 1 and b % 2 == 1 then r = r + p end
        a, b, p = math.floor(a / 2), math.floor(b / 2), p * 2
    end
    return r
end }
SHOT.asked = {}
local get = GetLibQuestieDB
GetLibQuestieDB = function(contract, who, ...)
    SHOT.asked[#SHOT.asked + 1] = tostring(contract) .. ' ' .. tostring(who)
    return get(contract, who, ...)
end
-- the names of areas, as the game tells them by number (here out of QuestieDB's own names for them)
do
    local names = {}
    for name, id in pairs(get(5, 'checks').Enum.zoneIDs) do
        names[id] = names[id] or name:lower():gsub('_', ' '):gsub('%f[%a]%a', string.upper)
    end
    C_Map.GetAreaInfo = function(id) return id == 17 and 'The Barrens' or names[id] end
end
-- the quests in the log of globe_shot.py, by the numbers they really have
STUB.questIds = {}
for _, name in ipairs({ 'Raptor Thieves', 'Plainstrider Menace', 'The Zhevra', 'Prowlers of the Barrens', 'Centaur Bracers', 'Kolkar Leaders', 'Stolen Booty',
    'Southsea Freebooters', 'Harpy Raiders', 'Echeyakee', 'Lost in Battle', 'Tribes at War' }) do
    local ids = get(5, 'checks').Quest.IdsByName(name)
    STUB.questIds[name] = assert(ids and ids[1], name)
end
"""

# the levels of the zones, about as the game has them (made up where it is not known; what is checked does not hang on them)
LEVELS = {1411: (1, 10), 1412: (1, 10), 1413: (10, 25), 1416: (30, 40), 1417: (30, 40), 1418: (35, 45), 1419: (45, 55), 1420: (1, 10), 1421: (10, 20),
          1422: (51, 58), 1423: (53, 60), 1424: (20, 30), 1425: (40, 50), 1426: (1, 10), 1427: (43, 50), 1428: (50, 58), 1429: (1, 10), 1430: (55, 60),
          1431: (18, 30), 1432: (10, 20), 1433: (15, 25), 1434: (30, 45), 1435: (35, 45), 1436: (10, 20), 1437: (20, 30), 1438: (1, 10), 1439: (10, 20),
          1440: (18, 30), 1441: (25, 35), 1442: (15, 27), 1443: (30, 40), 1444: (40, 50), 1445: (35, 45), 1446: (40, 50), 1447: (45, 55), 1448: (48, 55),
          1449: (48, 55), 1451: (55, 60), 1452: (53, 60)}


@functools.lru_cache(None)
def geography():
    """Every zone's map where the game has it (QuestieDB keeps the game's own bounds of them), as the game tells of it."""
    rows, names, kids, levels = [], [], {0: [], 1: []}, []
    if REAL:
        maps = json.load(open(os.path.join(REAL, "data/Forever/conversion.json"), encoding="utf-8"))["geometry"]["transforms"]
    else:
        maps = [{"ui_map_id": b["ui"], "map_id": b["land"], "target_name": b["name"], "target_bounds": b} for b in questiedb.bounds() if b["name"]]
    for t in maps:
        b, ui = t["target_bounds"], t["ui_map_id"]
        rows.append("[%d] = { %d, %r, %r, %r, %r }" % (ui, t["map_id"], b["left"], b["right"], b["top"], b["bottom"]))
        names.append("[%d] = %s" % (ui, json.dumps(t["target_name"])))
        if t["map_id"] in kids:
            kids[t["map_id"]].append("{ mapID = %d, name = %s, mapType = 3 }" % (ui, json.dumps(t["target_name"])))
        if ui in LEVELS:
            levels.append("[%d] = { %d, %d }" % ((ui,) + LEVELS[ui]))
    return """
for id, m in pairs({ %s }) do STUB.worldMaps[id] = m end
local names, kids, levels = { %s }, { [1414] = { %s }, [1415] = { %s } }, { %s }
local info, was = C_Map.GetMapInfo, C_Map.GetMapLevels
C_Map.GetMapInfo = function(id) return names[id] and { mapID = id, name = names[id], mapType = 3, parentMapID = STUB.worldMaps[id][1] == 1 and 1414 or 1415 } or info(id) end
C_Map.GetMapChildrenInfo = function(id) return kids[id] or {} end
C_Map.GetMapLevels = function(id) if levels[id] then return levels[id][1], levels[id][2], 0, 0 end return 0, 0, 0, 0 end
""" % tuple(", ".join(x) for x in (rows, names, kids[1], kids[0], levels))


class World(Maps):
    """A player of globe_maps.py with the real QuestieDB. level: theirs; at: (land, north, west)."""

    def __init__(self, level=None, at=None, real=True, before="", race=('Tauren', 6), klass=('Warrior', 'WARRIOR', 1), **k):
        self.real, self.level, self.who = real, level, (race, klass)
        super().__init__(before=before, **k)
        if at:
            p = self.stub.player
            p.map, p.x, p.y = at

    def early(self, lua):
        if not self.real:
            return
        if REAL:
            was = os.getcwd()
            os.chdir(REAL)
            try:
                lua.execute(CHECKOUT)
            finally:
                os.chdir(was)
        else:
            questiedb.load(lua, INSTALLED)
        lua.execute(LOAD + geography())

    def database(self):
        if self.level:
            self.stub.level = self.level
        (race, n), (name, file, c) = self.who
        self.lua.execute("UnitRace = function() return '%s', '%s', %d end UnitClass = function() return '%s', '%s', %d end" % (race, race, n, name, file, c))
        if self.real:
            self.lua.execute("LibQuestieDB = setmetatable({}, { __index = function(_, k) error('the old global of QuestieDB is read: ' .. tostring(k)) end })")

    def here(self):
        """What the stone panel has: its title and its lines."""
        s = self.ns.HereState()
        return s.title, [plain(l.text) + ("  " + plain(l.far) if l.far else "") for l in s.lines.values()] if s.shown else []

    def take(self, text, kind):
        """The first of a kind that Find A Place lists for a text, chosen; what the panel has then."""
        self.find(text, 60)
        box = self.ns.FindBox()
        box.Take(next(one for one in box.list.values() if one.kind == kind))
        self.frames(6)
        self.settle()
        return self.here()

    def settle(self):
        """Until all that is read a part at a time (Slowly.lua) is there, and the panel has it."""
        for _ in range(200):
            left, ended = self.ns.SlowlyLeft()
            if left == 0:
                break
            self.frames(1)
        if ended != getattr(self, "ended", 0):
            self.ended = ended
            self.frames(100)

    def whole(self):
        """Every line of the panel, those scrolled out of it too."""
        return [plain(one.text or "") + ("  " + plain(one.far) if one.far else "") for one in self.ns.HereState().all.values()]

    def middle(self):
        """The zone in the middle of the picture."""
        return self.lua.eval("function(G) local a, o = G.look.lat, G.look.lon local _, z = G.ZoneAt({ math.cos(a) * math.cos(o), math.cos(a) * math.sin(o), math.sin(a) }) return z and G.ZoneName(z) end")(self.ns.G)

    def press(self, text):
        """A line of the panel that begins so, pressed."""
        row = next(l.row for l in self.ns.HereState().lines.values() if plain(l.text).startswith(text))
        row.scripts["OnClick"](row)
        self.frames(6)
        self.settle()
        return self.here()

    def find(self, text, n=40):
        """What Find A Place lists for a text, once it has read what it must."""
        self.ns.FindAPlace()
        box = self.ns.FindBox()
        box.edit.SetText(box.edit, text)
        box.List()
        self.frames(n)
        return [plain(r.text.GetText(r.text)) for r in box.rows.values() if r.shown]


def plain(text):
    return re.sub(r"[|]c\w{8}|[|]r|[|]T[^|]*[|]t", "", text or "")


# ---------------------------------------------------------------- the cycles
def c101():
    """QuestieDB by its new door: nobody reads the old global, and an older copy of it still answers"""
    g = World(level=16)
    db = g.ns.Base.QuestDB
    assert list(g.lua.globals().SHOT.asked.values()) == ["5 PatchwerkForever"], list(g.lua.globals().SHOT.asked.values())
    assert len(list(db.Ids("Npc").values())) > 15000 and db.Get("Npc", 3475, "name") == "Echeyakee"
    assert len(list(db.ObjectSpots(1731).values())) > 100, "no copper"
    assert any("Innkeeper" in l for l in g.find("innkeeper")), g.find("innkeeper")
    g.said()
    # an older QuestieDB: no GetLibQuestieDB, and the global is asked as before
    old = World(real=False)
    assert old.ns.Base.QuestDB.Lib() is not None
    old.said()
    # one that refuses: said once, and nothing is asked of it
    g = World(real=False, before="""GetLibQuestieDB = function() return nil, 'too new' end
        STUB.told = {} print = function(...) STUB.told[#STUB.told + 1] = table.concat({ ... }, ' ') STUB.messages[#STUB.messages + 1] = tostring((...)) end""")
    assert g.ns.Base.QuestDB.Lib() is None and len([m for m in g.stub.told.values() if "cannot be used: too new" in m]) == 1


def skyborne():
    """(with cycle 103) a race past the 32nd: the Horde's Skyborne have the quests the Horde has"""
    count = "function(ns) ns.Base.QuestDB.Forget() local n = 0 for _, g in ipairs(ns.Base.QuestDB.Givers()) do n = n + #g.quests end return n end"
    n = {}
    for race in (("Tauren", 6), ("Skyborne", 96)):
        g = World(level=16, race=race)
        n[race[0]] = g.lua.eval(count)(g.ns)
        assert g.ns.QuestForMe(1) is not None
    assert n["Skyborne"] > 0.8 * n["Tauren"] > 20, n


def c102():
    """any creature by its name: its levels, whether it is more than one can take, and the nearest of them; places still first"""
    g = World(level=16)
    got = g.find("hogger")
    assert got[0].startswith("Hogger  level 11 elite, in Elwynn Forest"), got
    assert g.find("plainstr")[0].startswith("Plainstrider Menace  Your Quest")
    got = g.find("greater plainstr")
    assert any(re.match(r"Greater Plainstrider  level 11-12, \d+ yards", l) for l in got), got
    assert len(got) == len(set(got)) and not any("GM can see" in l for l in g.find("waypoint")), "a leftover of the game's is offered"
    # a place by that name is before a creature, and two letters look for nothing
    assert g.find("the crossroads")[0].startswith("The Crossroads  ")
    assert not any("level" in l for l in g.find("ho"))
    # gone to: the nearest of them, with its card, and there again the next time
    g.find("gamon")
    g.ns.FindBox().edit.scripts["OnEnterPressed"](g.ns.FindBox().edit)
    g.frames(60)
    assert g.ns.FindState().found.name == "Gamon" and g.ns.CardState().name == "Gamon", dict(g.ns.CardState())
    assert any(l.startswith("Gamon") for l in g.find("")), g.find("")
    # the letters of a gamepad's grid lead to creatures
    nexts = g.lua.eval("function(ns, want) local out = {} ns.LoreNext(want, out) return out end")
    assert set(nexts(g.ns, "hogge").keys()) == {"r"} and "x" not in set(nexts(g.ns, "gamo").keys())
    g.said()
    # without QuestieDB: as before, and the hint does not promise it
    g = World(real=False, before="GetLibQuestieDB = function() return nil, 'no' end")
    assert g.find("hogger") == [] or "level" not in " ".join(g.find("hogger"))
    g.find("")
    assert "creature" not in g.ns.FindBox().hint.GetText(g.ns.FindBox().hint)


def c103():
    """any item: a page with every way to have it, the nearest of each, and only what is for you"""
    g = World(level=16)
    title, lines = g.take("copper ore", "Item")
    assert title == "Copper Ore" and lines[2] == "Gathered Or Found In" and lines[3].startswith("Copper Vein  ") and "yards" in lines[3], lines
    assert "Now And Then Dropped By" in lines and any(re.match(r"and \d{3} more", l) for l in g.whole()), lines
    title, lines = g.take("strider meat", "Item")
    assert lines[2] == "Dropped By" and re.match(r"Greater Plainstrider, level 11-12, 33%  \d+ yards", lines[3]), lines
    title, lines = g.take("refreshing spring", "Item")
    assert lines[2] == "Sold By" and "Barg" in lines[3] and "From A Quest" in lines and not any("Elwynn" in l for l in lines), lines
    # one in another: its own page, and back
    g.take("linen cloth", "Item")
    title, lines = g.press("Mysterious Lockbox")
    assert title == "Mysterious Lockbox" and lines[0] == "Back To Linen Cloth", (title, lines)
    title, lines = g.press("Back To")
    assert title == "Linen Cloth" and not lines[0].startswith("Back") and any("nobody lists which" in l for l in lines), lines
    # a line goes there, and the item is there again the next time
    g.press("Battered Chest")
    g.frames(60)
    assert g.ns.CardState().name == "Battered Chest"
    assert any(l.startswith("Linen Cloth  item: ") for l in g.find("")), g.find("")
    g.ns.FindBox().Hide(g.ns.FindBox())
    assert any("Linen Cloth" in k for k in g.menu("goto")), list(g.menu("goto"))
    skyborne()
    # by the gamepad's letters the first line is lit
    g.ns.LoreOpen("Item", g.lua.eval("{ 2770 }"), "Copper Ore", True, True)
    g.frames(6)
    assert g.ns.HereSel() == 2, g.ns.HereSel()
    g.said()


def c104():
    """anything that stands there: an anvil, a mailbox, a vein; and its page with the zones it is in"""
    g = World(level=16)
    for what in ("anvil", "forge", "mailbox", "meeting stone", "copper vein"):
        one = next(l for l in g.find(what, 60) if l.lower().startswith(what + "  "))
        assert re.search(r"(vein|object), [\d,]+ yards", one), one
    title, lines = g.take("copper vein", "Object")
    assert title == "Copper Vein" and lines[0] == "Asks for Mining 1." and lines[1].startswith("The Nearest  450 yards") and "The Barrens  58 places" in lines and "Durotar  172 places" in lines, lines
    # its card beside it, and a zone pressed shows all of them there
    assert g.ns.CardState().name == "Copper Vein"
    g.press("Durotar")
    g.frames(60)
    assert g.middle() == "Durotar", g.middle()
    g.said()


def c105():
    """a page for a creature: what it is to you, its quests, which of yours want it; and your target is the first offered"""
    g = World(level=16)
    title, lines = g.take("greater plainstr", "Creature")
    assert lines[0] == "levels 11-12, lets you be" and "Wanted For" not in lines, lines      # (that quest is done)
    title, lines = g.take("savannah prowler", "Creature")
    assert lines[lines.index("Wanted For") + 1].startswith("Prowlers of the Barrens"), lines
    title, lines = g.press("Prowlers of the Barrens")
    assert g.ns.QuestLogPicked() == 903, "it opens in the quest log"
    g.ns.QuestLogClose()
    g.frames(30)
    assert g.here()[0] == "Savannah Prowler", "the page is not there again under the book"
    title, lines = g.take("sergra dark", "Creature")
    assert lines[0].endswith("on your side") and lines[lines.index("Quests It Has") + 1].startswith("Plainstrider Menace"), lines
    g.ns.FindBox().Hide(g.ns.FindBox())
    # the target: by its number, and nothing of a player's or of a value the game keeps to itself
    guid = g.lua.eval("function(v) local was = UnitGUID UnitGUID = function(u) if u == 'target' then return v end return was(u) end end")
    guid(g.lua.eval("'Creature-0-3135-1-12-3244-0000136DF9'"))
    first = g.find("")[0]
    assert first.startswith("Greater Plainstrider  your target, level 11-12, "), first
    guid(g.lua.eval("'Player-970-0002FD64'"))
    assert "your target" not in " ".join(g.find(""))
    g.said()


def c106():
    """a page for an item: what it is, the level it needs, how many you have, and which of your quests ask for it"""
    g = World(level=16, before="C_Item = C_Item or {} C_Item.GetItemCount = function(id, bank) return ({ [5096] = 3, [2770] = 12 })[id] or 0 end ")
    title, lines = g.take("prowler claws", "Item")
    assert lines[0] == "For a quest, you have 3" and lines[1] == "Wanted For" and lines[2].startswith("Prowlers of the Barrens") and "Savannah Prowler" in " ".join(lines), lines
    title, lines = g.take("copper ore", "Item")
    assert lines[0] == "For a trade, you have 12", lines
    title, lines = g.take("healing potion", "Item")
    assert lines[0] == "To use up, needs level 12", lines
    title, lines = g.take("superior healing potion", "Item")
    assert lines[0] == "To use up, needs level 35", lines
    g.said()


def c107():
    """all its places on the land: marked until put away, chosen round the middle of the picture, and never in the pointer's way"""
    g = World(level=16)
    g.take("copper vein", "Object")
    g.press("Show Them All")
    dots = lambda: [m for m in g.ns.Marks.State().marks.values() if m.under and m.mark.size == 13]
    g.press("Durotar")
    g.frames(60)
    near = len(dots())
    assert near > 120 and not any(m.mark.click or m.mark.name for m in dots()), near
    # far from you they are there too: on the other continent
    g.take("copper ore", "Item")
    g.press("Show Them All")
    g.ns.G.GlideTo(g.lua.eval("function(ns) return ns.Marks.Where(0, -9000, -300) end")(g.ns), 9000)
    g.frames(80)
    assert len(dots()) > 20, len(dots())
    # over shutting the globe they stay; What Is Here tells of them and opens the page; and away
    g.ns.HereShow(None)
    g.ns.Kept().here = True
    g.ns.Toggle(False)
    g.frames(5)
    g.ns.Toggle(True)
    g.frames(20)
    title, lines = g.here()
    assert any(l.startswith("Copper Ore, 1,") for l in lines), lines
    assert g.press("Copper Ore, ")[0] == "Copper Ore"
    g.press("Show Them No Longer")
    g.frames(10)
    assert not dots() and "Show Them All" in g.here()[1]
    g.said()


def c108():
    """from your bags: an item dropped on the globe or on Find A Place, or Shift-clicked while it is open"""
    bag = """
STUB.cursor = nil
GetCursorInfo = function() if STUB.cursor then return 'item', STUB.cursor, 'item:' .. STUB.cursor end end
ClearCursor = function() STUB.cursor = nil STUB.cleared = (STUB.cleared or 0) + 1 end
ChatFrameUtil = { InsertLink = function(link) return false end }
"""
    g = World(level=16, before=bag)
    view = g.ns.G.Frames()[1]
    g.lua.execute("STUB.cursor = 2770")
    view.scripts["OnReceiveDrag"](view)
    g.frames(6)
    assert g.here()[0] == "Copper Ore" and g.stub.cleared == 1, g.here()
    # on the line of Find A Place, which goes
    g.find("")
    edit = g.ns.FindBox().edit
    g.lua.execute("STUB.cursor = 5087")
    edit.scripts["OnMouseDown"](edit)
    g.frames(6)
    assert g.here()[0] == "Plainstrider Beak" and not g.ns.FindShown()
    # Shift-clicked: only while it has the keyboard
    link = "|cffffffff|Hitem:2447::::::::16:::::|h[Peacebloom]|h|r"
    g.lua.globals().ChatFrameUtil.InsertLink(link)
    g.frames(6)
    assert g.here()[0] == "Plainstrider Beak"
    g.find("")
    edit.HasFocus = g.lua.eval("function() return true end")
    g.lua.globals().ChatFrameUtil.InsertLink(link)
    g.frames(6)
    assert g.here()[0] == "Peacebloom"
    # nothing on the pointer: the globe's press is its own; one QuestieDB does not know: said
    assert g.ns.LoreDrop() is False
    g.lua.execute("STUB.cursor = 99999999")
    assert g.ns.LoreDrop() is False and g.stub.cleared == 3
    g.said()


def c109():
    """found in order: the closest names first whatever they are, a list that goes on past its last row, and those in dungeons"""
    g = World(level=16)
    got = g.find("copper")
    assert got[0].startswith("Miner Cromwell") or got[0].startswith("Copper"), got
    names = [l.split("  ")[0] for l in got[:-1]]
    first = [n for n in names if n.startswith("Copper")]
    assert first == sorted(first, key=len) and {"Copper Ore", "Copper Vein", "Copper Bar"} <= set(first), first
    more = int(re.match(r"and (\d+) more: ", got[-1]).group(1))
    box = g.ns.FindBox()
    shown = lambda: [r.one.name for r in box.rows.values() if r.one]
    was = shown()
    for _ in range(12):
        box.edit.scripts["OnArrowPressed"](box.edit, "DOWN")
    assert box.at == 13 and shown()[-1] == box.list[13].name and shown() != was, (box.at, shown())
    for _ in range(40):
        box.scripts["OnMouseWheel"](box, -1)
    assert shown()[-1] == box.list[len(list(box.list.values()))].name and len(shown()) == len(was), shown()
    for _ in range(40):
        box.scripts["OnMouseWheel"](box, 1)
    assert shown() == was and more + len(was) == len(list(box.list.values()))
    # Enter takes the one lit, wherever the list has gone
    # a boss: in its dungeon, and gone to by its door; what it drops says so
    got = g.find("edwin van")
    assert got[0] == "Edwin VanCleef  level 21 boss, in The Deadmines" or re.match(r"Edwin VanCleef  level \d+ \w+( \w+)?, in The Deadmines", got[0]), got
    title, lines = g.take("cruel barb", "Item")
    assert any(re.match(r"Edwin VanCleef, level .*  in The Deadmines", l) for l in lines) and "Show Them All" not in lines, lines
    title, lines = g.take("edwin van", "Creature")
    assert any(l.startswith("Inside The Deadmines") for l in lines), lines
    g.press("Inside The Deadmines")
    g.frames(30)
    assert g.ns.FlatOn() or g.ns.CardState(), "neither its map nor its door"
    g.said()


def c110():
    """group A looked over: what it costs, that it says it is still looking, and that nothing of it runs while nobody asks"""
    g = World(level=16)
    # nothing is read until three letters are there
    g.find("", 30)
    assert not g.ns.LoreReading()
    got = g.find("sto", 2)
    assert got[-1] == "Looking for more ...", got
    n = 0
    while g.ns.LoreReading():
        g.frames(1)
        n += 1
    assert n < 60, n                                     # about a second of the game
    assert "Looking" not in " ".join(g.find("stormwind"))
    # a letter more, once all is read
    for text, most in (("s", 0.02), ("sto", 0.12), ("the ", 0.12), ("copper", 0.12)):
        g.find(text, 6)
        best = min(timed(g, text) for _ in range(3))
        assert best < most, (text, best)
    # on a narrow window and at a large text the box stays inside the picture
    g = World(level=16)
    g.ns.Set("globeTextSize", 150)
    g.find("plainstr", 60)
    box = g.ns.FindBox()
    assert box.GetWidth(box) <= g.ns.G.Size()[0] - 20
    g.said()


def timed(g, text):
    box = g.ns.FindBox()
    g.frames(1)
    t = time.perf_counter()
    box.edit.SetText(box.edit, text + " ")
    box.List()
    return time.perf_counter() - t


def here(g):
    """What Is Here, open, of the zone the player is in."""
    g.ns.Kept().here = True
    g.ns.GoToPlace(g.lua.eval("function(ns) local G = ns.G local c, z = G.ZoneAt(select(2, G.MyPlace())) return ns.ZonePlace(c, z) end")(g.ns))
    g.frames(90)
    return g.here()


def c111():
    """who lives in a zone: those for your level as a list, the others behind a line each, and back again"""
    g = World(level=16)
    title, lines = here(g)
    n = int(re.search(r"Who Lives Here  (\d+) for your level", "\n".join(lines)).group(1))
    assert 30 < n < 90, n
    title, lines = g.press("Who Lives Here")
    assert title == "Who Lives In The Barrens", title
    assert [l.split("  ")[0] for l in lines[1:7]] == ["Named Creatures", "Rare", "Too Strong For You", "Elite", "No Match For You", "Color The Land By Level"], lines
    whole = g.whole()
    assert "Savannah Prowler  14-15" in whole and len(whole) == n + 8 and not any("Sergra" in l or "Chicken" in l for l in whole), whole
    title, lines = g.press("Too Strong For You")
    assert title == "Too Strong For You In The Barrens" and lines[0].startswith("Back To Who") and not any("Savannah Prowler" in l for l in lines), lines
    title, lines = g.press("Back To Who Lives Here")
    title, lines = g.press("Burning Blade Bruiser")
    assert title == "Burning Blade Bruiser" and lines[0] == "Back To Who Lives In The Barrens", lines
    assert g.press("Back To Who")[0] == "Who Lives In The Barrens"
    # of another level: other ones
    g = World(level=40)
    here(g)
    title, lines = g.press("Who Lives Here")
    assert len(lines) <= 10 and "No Match For You  1" in " ".join(lines), lines
    g.said()


def land(g):
    """The stretches of ground drawn: { (level, elite): how many }, and all of them."""
    all_ = [m for m in g.ns.Marks.State().marks.values() if m.mark.outlined]
    return [m.mark.text for m in all_], all_


def c112():
    """the levels of the land: a zone in areas by who lives there, the levels of each written on it once, and no flat wash over it"""
    g = World(level=16)
    here(g)
    g.press("Who Lives Here")
    assert not land(g)[0]
    g.press("Color The Land By Level")
    g.frames(30)
    texts, marks = land(g)
    told = [t for t in texts if t]
    assert len(marks) > 15 and 3 <= len(told) <= 12 and any(t.endswith("+") for t in told), told
    # low in the north, high in the south: as the Barrens are
    level = lambda m: (m.mark.levels.low + m.mark.levels.high) / 2
    north = [level(m) for m in marks if m.mark.x > -900]
    south = [level(m) for m in marks if m.mark.x < -2500]
    assert sum(north) / len(north) < 17 and sum(south) / len(south) > 19, (north, south)
    # your own town is no such ground, nor what lies over the border
    assert not any(abs(m.mark.x + 442) < 150 and abs(m.mark.y + 2598) < 150 for m in marks)
    assert all(g.lua.eval("function(ns, m) return ns.G.ZoneName(select(2, ns.G.ZoneAt(ns.Marks.Where(m.map, m.x, m.y)))) end")(g.ns, m.mark) == "The Barrens" for m in marks)
    assert g.ns.LandZone() is not None
    # closer: smaller stretches, no more of them than are read
    g.ns.G.GlideTo(g.ns.G.MyPlace()[1], g.ns.G.look.r * 4)
    g.frames(90)
    near = land(g)[0]
    assert 10 < len(near) < 200 and 1 <= len([t for t in near if t]) <= 12, near
    # every one of the areas in the picture has its levels, once; at every size each stretch is in one area
    for size in (90, 130, 180, 260, 360, 520, 740):
        areas = list(g.lua.eval("function(ns, size) return ns.LandAreas(ns.LandZone(), size) end")(g.ns, size).values())
        spots = [(c.i, c.j) for a in areas for c in a.cells.values()]
        assert len(spots) == len(set(spots)) and all(a.low <= a.high for a in areas), size
        # no danger is lost: every stretch of elites, or far above you, is in an area that says so
        lost = g.lua.eval("""function(ns, size)
            local of, out = {}, {}
            for _, a in ipairs(ns.LandAreas(ns.LandZone(), size)) do for _, c in ipairs(a.cells) do of[a.map .. ' ' .. c.i .. ' ' .. c.j] = a end end
            for _, cell in ipairs(ns.LandCells(ns.LandZone(), size)) do
                local a = of[cell.key]
                if cell.n >= 2 and (not a or cell.elite and not a.elite or cell.level >= 25 and not (a.low <= cell.level and a.high >= cell.level)) then out[#out + 1] = cell.key .. ' ' .. cell.level end
            end
            return table.concat(out, ', ')
        end""")(g.ns, size)
        assert lost == "", (size, lost)
    # what is written stands clear of the other marks, and nothing is made again while the globe rests
    g.frames(30)
    shown = [m for m in g.ns.Marks.Shown().values()]
    for m in shown:
        if m.levels and m.text:
            assert not any(not (o.under or o.glow) and abs(o.sx - m.sx) < 16 and abs(o.sy - (m.sy - (m.drop or 0))) < 10 for o in shown), m.text
    g.lua.eval("function(ns) local was = ns.LandAreas STUB.again = 0 ns.LandAreas = function(...) STUB.again = STUB.again + 1 return was(...) end end")(g.ns)
    g.frames(40)
    assert g.stub.again == 0, g.stub.again
    g.ns.Set("globeLevels", False)
    g.frames(10)
    assert not land(g)[0]
    g.said()


def c113():
    """the rare creatures of a zone: a list with their levels, and every haunt of theirs marked with whose it is"""
    g = World(level=16)
    here(g)
    g.press("Who Lives Here")
    title, lines = g.press("Rare")
    assert title == "Rare In The Barrens" and "Dishu  13" in lines and any(l.startswith("Takk the Leaper, rare elite  19") for l in g.whole()), lines
    g.press("Show Them All")
    g.frames(20)
    marks = [m.mark for m in g.ns.Marks.State().marks.values() if m.mark.what and m.mark.what.startswith("level ")]
    assert len({m.name for m in marks}) > 15 and "level 13, rare" in {m.what for m in marks}, {(m.name, m.what) for m in marks}
    marks[0].click()
    g.frames(5)
    assert g.here()[0] == marks[0].name and g.here()[1][0].startswith("Back To Rare")
    # What Is Here leads back to the list
    g.ns.HereShow(None)
    g.frames(20)
    assert g.press("Rare In The Barrens")[0] == "Rare In The Barrens"
    g.press("Show Them No Longer")
    g.frames(10)
    assert g.ns.LoreShows() is None or g.ns.LoreShows()[0] is None
    g.said()


def target(g, id, kind="rare", dead=False, other=False):
    """The player targets a creature; and it dies (other: it was somebody else's)."""
    g.lua.execute("""
UnitGUID = (function(was) return function(u) if u == 'target' then return STUB.target end return was(u) end end)(UnitGUID)
UnitClassification = function(u) return STUB.targetClass end
UnitIsTapDenied = function() return STUB.tapped or false end
time = function() return STUB.now or 1772600000 end
date = function(f, t) return os.date('!' .. f, t) end""" if not g.stub.targeting else "")
    g.stub.targeting = True
    g.stub.target, g.stub.targetClass, g.stub.tapped = "Creature-0-3135-1-12-%d-0000136DF9" % id, kind, other
    g.stub.Fire("PLAYER_TARGET_CHANGED")
    if dead:
        g.stub.Fire("PLAYER_TARGET_DIED")


def c114():
    """the rares you have met and slain: noted for this character, ticked off in the list, and told on the page"""
    g = World(level=16)
    ids = g.lua.eval("function(ns, name) for _, id in ipairs(ns.Base.QuestDB.Ids('Npc')) do if ns.Base.QuestDB.Get('Npc', id, 'name') == name then return id end end end")
    dishu, sludge, stone = ids(g.ns, "Dishu"), ids(g.ns, "Sludge Beast"), ids(g.ns, "Stonearm")
    target(g, dishu, dead=True)
    target(g, dishu, dead=True)
    target(g, sludge)
    target(g, stone, dead=True, other=True)              # somebody else's: met, not slain
    target(g, 3244, "normal", dead=True)
    kept = g.ns.Mine().rares
    assert set(kept.keys()) == {dishu, sludge, stone} and kept[dishu].times == 2 and not kept[stone].slain, dict(kept)
    here(g)
    g.press("Who Lives Here")
    g.press("Rare")
    icon = lambda name: next(l.icon for l in g.ns.HereState().all.values() if plain(l.text or "").startswith(name))
    assert (icon("Dishu"), icon("Sludge Beast"), icon("Brokespear")) == ("done", "ask", "place")
    title, lines = g.press("Dishu")
    assert any(l.startswith("You have slain it, last on 4 March, 2 times") for l in lines), lines
    # a number the game keeps to itself: nothing is noted
    g.lua.execute("issecretvalue = function(v) return v == STUB.target end")
    n = len(list(kept.keys()))
    target(g, 5865)
    assert len(list(kept.keys())) == n
    g.said()


def c115():
    """elite ground: where more than one is needed, by the name of the place, with who is there"""
    g = World(level=16)
    here(g)
    g.press("Who Lives Here")
    g.press("Elite")
    title, lines = g.press("Where They Are")
    assert title == "Elite Ground In The Barrens" and any(l.startswith("Thorn Hill  ") for l in lines) and any("Razormane Berserker 18-19" in l for l in lines), lines
    assert not any("Plainstrider" in l for l in lines), lines
    g.press("Thorn Hill")
    g.frames(60)
    assert g.ns.CardState().name == "Thorn Hill"
    assert g.press("Back To Elite")[0] == "Elite In The Barrens"
    g.said()


def c116():
    """where to fight: ground with many of your level near together and few too strong, the best for the way there first"""
    got = {}
    for level in (12, 16, 23):
        g = World(level=level)
        here(g)
        g.press("Who Lives Here")
        title, lines = g.press("Where To Fight")
        got[level] = [l for l in lines[1:]]
        assert title == "Where To Fight In The Barrens" and len(lines) >= 5, (level, lines)
        for l in lines[2::2]:
            for low, high in re.findall(r" (\d+)-(\d+)", l):
                assert level - 7 <= int(high) and int(low) <= level + 3, (level, l)
        for one in g.ns.FightWhere(g.ns.ZoneInView(g.ns.G.look.r)).values():
            assert one.n >= 6
        g.said()
    assert got[12][0] != got[23][0], got


def c117():
    """towns of the other side: their sign in place of the dot, said when pointed at and on their page; yours and the goblins' are as they were"""
    g = World(level=16)
    here(g)
    g.frames(20)
    theirs = {t.name: g.ns.TownTheirs(t) for t in g.ns.TownPlaces().values() if g.ns.TownTheirs(t) is not None}
    assert theirs["Northwatch Hold"] and theirs["Bael Modan"] and not (theirs["The Crossroads"] or theirs["Ratchet"] or theirs["Honor's Stand"]), theirs
    towns = [m.mark for m in g.ns.Marks.State().marks.values() if m.mark.what in ("Town", "Town Of The Other Side") and m.mark.quiet]
    for m in towns:
        assert (m.what == "Town Of The Other Side") == bool(theirs.get(m.name)) and ("ally" in m.icon or m.what == "Town"), (m.name, m.icon)
    g.ns.G.GlideTo(g.ns.TownNamed("Northwatch Hold").p, g.ns.TOWN_GONE * 0.5)
    g.frames(90)
    assert any(m.mark.name == "Northwatch Hold" and m.mark.what == "Town Of The Other Side" for m in g.ns.Marks.State().marks.values())
    g.ns.TownPage("Northwatch Hold")
    g.frames(5)
    assert g.here()[1][0].startswith("Its people will attack you"), g.here()
    g.said()


def c118():
    """who is about: the creatures within sight of you, the nearest first, and how many are too strong"""
    g = World(level=16, at=(1, -900.0, -2200.0))
    title, lines = here(g)
    assert any(re.match(r"Around You  (\d+ kinds|\d+ too strong)", l) for l in lines), lines
    title, lines = g.press("Around You")
    assert title == "Around You" and len(lines) > 4, lines
    near = g.ns.WildNear(1, -900, -2200, 120, g.ns.ZoneInView(g.ns.G.look.r))
    far = [one[3] for one in near.values()]
    assert far == sorted(far) and far[-1] <= 120 and len(g.whole()) == len(far) + 1
    # of level 60 none is too strong
    g = World(level=60, at=(1, -900.0, -2200.0))
    assert not any("too strong" in l for l in here(g)[1])
    g.said()


def c119():
    """the land says who lives there: on the card of a spot of ground, with a word when it is too much for you"""
    g = World(level=16)
    here(g)
    g.ns.G.GlideTo(g.lua.eval("function(ns) return ns.Marks.Where(1, -900, -2200) end")(g.ns), g.ns.G.look.r * 3)
    g.frames(90)
    g.ns.HereShow(None)
    ground = lambda x, y: g.lua.eval("function(ns, x, y) ns.Card({ name = 'Here', p = ns.Marks.Where(1, x, y), ring = true, ground = true }) return ns.CardState().far end")(g.ns, x, y)
    says = ground(-900, -2200)
    assert re.search(r"Here: [\w' ]+ \d+(-\d+)?, [\w' ]+ \d+(-\d+)? and \d+ more", says), says
    says = ground(-2100, -3600)                          # Northwatch Hold
    assert "Theramore" in says and "too strong for you" in says, says
    # a card of a thing says nothing of the ground
    g.ns.Card(g.lua.table_from({"name": "A Mark", "p": g.ns.G.MyPlace()[1]}))
    assert "Here:" not in g.ns.CardState().far
    g.said()


def c120():
    """the review: names keep clear of the levels written on the land; the land, the lists and the card together cost little"""
    g = World(level=16)
    g.ns.Set("globeLevels", True)
    here(g)
    g.ns.HereShow(None)
    g.ns.G.GlideTo(g.ns.G.MyPlace()[1], g.ns.G.look.r * 2.6)
    g.frames(90)
    marks = land(g)[1]
    names = list(g.ns.TownsState().values())
    told = [m for m in marks if m.mark.text]
    hit = [(n.name, m.mark.text) for n in names for m in told if abs(n.x - m.x) < n.w + 3.5 * len(m.mark.text) and abs(n.y - (m.y - (m.mark.drop or 0))) < n.h + 5]
    assert len(names) > 8 and len(marks) > 20 and told and not hit, (len(names), len(told), hit)
    # standing still: what the land adds to a frame is next to nothing; turning about, little
    def cost(on, turn):
        g.ns.Set("globeLevels", on)
        g.frames(20)
        best = []
        for k in range(3):
            t = time.process_time()
            for i in range(30):
                if turn:
                    g.ns.G.look.lon = g.ns.G.look.lon + (0.0002 if i % 2 else -0.0002)
                g.frames(1)
            best.append((time.process_time() - t) / 30)
        return 1000 * min(best)
    still, moved = cost(True, False) - cost(False, False), cost(True, True) - cost(False, True)
    assert still < 1.5 and moved < 6, (still, moved)
    print("    the land: %.2f ms a frame standing still, %.2f turning" % (still, moved))
    g.said()


TRADES = """GetProfessions = function() return 1, 2, nil, 4 end
STUB.trades = { { 'Mining', 136248, %d, %d, 0, 0, 186 }, { 'Herbalism', 136065, %d, %d, 0, 0, 182 }, [4] = { 'Fishing', 136245, %d, 75, 0, 0, 356 } }
GetProfessionInfo = function(i) return unpack(STUB.trades[i]) end
STUB.Fire('SKILL_LINES_CHANGED')"""


def trades(g, mining, herbs, fishing=1):
    most = lambda n: 75 * max(1, -(-n // 75))
    g.lua.execute(TRADES % (mining, most(mining), herbs, most(herbs), fishing))


def nodes(g):
    """Those of ours on the land, not what Routes recorded."""
    return [m.mark for m in g.ns.Marks.State().marks.values() if m.source == "nodes" and m.mark.does]


def c121():
    """veins and herbs on the land close in: what of your own trades you can gather and still learn by, without Routes"""
    g = World(level=16)
    trades(g, 74, 130)
    g.ns.G.GlideTo(g.ns.G.MyPlace()[1], g.ns.G.VIEW * 10)
    g.frames(90)
    there = {m.name for m in nodes(g)}
    assert "Copper Vein" in there and "Tin Vein" in there and "Mageroyal" in there and not there & {"Silver Vein", "Silverleaf", "Liferoot"}, there
    one = next(m for m in nodes(g) if m.name == "Tin Vein")
    assert list(one.lines.values()) == ["Ore", "|cffff9a4dYou can, and learn by it each time.|r"]
    one.click()
    g.frames(3)
    assert g.here()[0] == "Tin Vein"
    # a trade you have not learned shows nothing; nor does the setting turned off, nor further out
    g.ns.Set("globeNodes", False)
    g.frames(5)
    assert not nodes(g)
    g.ns.Set("globeNodes", True)
    g.lua.execute("GetProfessions = function() return 4 end STUB.Fire('SKILL_LINES_CHANGED')")
    g.frames(5)
    assert not nodes(g)
    g.said()


def c122():
    """can I? what a vein or a herb asks for, in the color your skill gives it and in words, on its page"""
    g = World(level=16)
    want = {"Copper Vein": "You can, and seldom learn", "Tin Vein": "You can, and learn by it each time", "Iron Deposit": "Asks for 125: you have 74", "Peacebloom": "teaches you nothing more",
            "Briarthorn": "You can, and seldom", "Bruiseweed": "You can, and often", "Heavy Thorium Vein": None}
    trades(g, 74, 130)
    for name, words in want.items():
        title, lines = g.take(name.lower(), "Object")
        assert title == name and (words is None or words in lines[0] or words in lines[1]), (name, lines)
        assert words or not any("Asks for" in l or "You can" in l for l in lines), lines
    g.said()


def c123():
    """what grows in this zone: ore, herbs, fish, chests, each with the skill it asks for; a trade that is not yours behind a line"""
    g = World(level=16)
    assert any(l.startswith("What Grows Here") for l in here(g)[1])
    title, lines = g.press("What Grows Here")
    assert title == "What Grows In The Barrens" and lines[:2] == ["Ore  Mining", "Herbs  Herbalism"] and "Schools Of Fish" in lines, lines
    title, lines = g.press("Ore")
    assert lines[:5] == ["Back To All Of It", "Ore", "Copper Vein  1", "Tin Vein  65", "Silver Vein  75"], lines
    g.press("Back To All")
    trades(g, 74, 130)
    g.frames(40)
    lines = g.whole()
    assert lines[2] == "Ore, Your Skill 74" and "Herbs, Your Skill 130" in lines and "Kingsblood  125" in lines and "Chests" in lines, lines
    assert any(l.startswith("Battered Chest  ") for l in lines)
    g.press("Mageroyal")
    assert g.here()[0] == "Mageroyal" and g.here()[1][0] == "Back To What Grows In The Barrens"
    g.ns.HereShow(None)
    g.frames(3)
    assert any(re.match(r"What Grows Here  \d+ for your skill", l) for l in g.here()[1]), g.here()
    g.said()


def c124():
    """where for my skill: the zones with most of what you can gather and learn by, those near you and of your own side first"""
    g = World(level=16)
    trades(g, 74, 130)
    here(g)
    g.press("What Grows Here")
    title, lines = g.press("Your Trades")
    assert title == "Your Trades" and "Mining, learn more now  74 of 75" in lines and "Fishing  1 of 75" in lines, lines
    title, lines = g.press("Mining")
    lines = g.whole()
    i = lines.index("Where For Your Skill")
    assert title == "Mining" and lines[1] == "Your skill is 74 of 75." and lines[i + 1].startswith("The Barrens") and lines[i + 2] == "Tin Vein 33", lines
    assert not any(l.startswith(z) for l in lines for z in ("Westfall", "Loch Modan", "Darkshore")), lines
    # at the end of the trade: thorium, and no teacher
    trades(g, 300, 300)
    names = [w.name for w in g.ns.TradeWhere("ore", 300).values()]
    assert {"Winterspring", "Eastern Plaguelands", "Un'Goro Crater", "Silithus"} & set(names[:6]), names
    g.press("Back To Your Trades")
    g.press("Mining")
    assert not any("Learn" in l for l in g.whole()), g.whole()
    g.said()


def c125():
    """fish: what the water asks for so that nothing gets away, the schools, and the waters for your skill"""
    g = World(level=16)
    trades(g, 74, 130, 40)
    here(g)
    g.press("What Grows Here")
    lines = g.whole()
    i = lines.index("Schools Of Fish, Your Skill 40")
    assert lines[i + 1] == "Fish get away: the water asks for 75." and "School of Deviate Fish  16" in lines, lines
    trades(g, 74, 130, 75)
    g.frames(40)
    assert "Nothing gets away: the water asks for 75." in g.whole(), g.whole()
    where = [(w.name, w.words) for w in g.ns.TradeWhere("fish", 75).values()]
    assert ("The Barrens", "nothing gets away") in where[:3] and not any(n in ("Winterspring", "Tanaris") for n, _ in where), where
    g.said()


def c126():
    """chests: those that stand in the open and the locked boxes, all marked at once by name"""
    g = World(level=16)
    here(g)
    g.press("What Grows Here")
    row = next(l for l in g.ns.HereState().all.values() if l.text == "Show All Chests")
    row.click()
    g.frames(10)
    marks = [m.mark for m in g.ns.Marks.State().marks.values() if m.mark.what == "Chest"]
    assert {"Battered Chest", "Giant Clam"} <= {m.name for m in marks}, {m.name for m in marks}
    assert g.ns.LoreShows()[0] == "Chests In The Barrens"
    next(l for l in g.ns.HereState().all.values() if l.text == "Show Them No Longer").click()
    g.frames(5)
    assert not [1 for m in g.ns.Marks.State().marks.values() if m.mark.what == "Chest"]
    g.said()


def c127():
    """who teaches me more: when the next step can be learned, the nearest who teaches it, and where it is a book or a quest"""
    g = World(level=36)
    g.lua.execute("""GetProfessions = function() return 1, 2, 3, 4, 5 end
STUB.trades = { { 'Blacksmithing', 1, 140, 150, 0, 0, 164 }, { 'Mining', 1, 30, 75, 0, 0, 186 }, { 'Cooking', 1, 150, 150, 0, 0, 185 }, { 'Fishing', 1, 210, 225, 0, 0, 356 }, { 'First Aid', 1, 225, 225, 0, 0, 129 } }
GetProfessionInfo = function(i) return unpack(STUB.trades[i]) end STUB.Fire('SKILL_LINES_CHANGED')""")
    sub = g.lua.eval("function(ns, name) for _, id in ipairs(ns.Base.QuestDB.Ids('Npc')) do if ns.Base.QuestDB.Get('Npc', id, 'name') == name then return ns.Base.QuestDB.Get('Npc', id, 'subName') end end end")
    here(g)
    g.ns.TradesOpen()
    g.frames(3)

    def page(name):
        lines = g.press(name) and g.whole()
        g.press("Back To Your Trades")
        return lines
    smith = page("Blacksmithing")
    i = smith.index("Learn More Now")
    who = [l.split("  ")[0] for l in smith[i + 1:]]
    assert who and all(sub(g.ns, n).split()[0] in ("Expert", "Artisan") for n in who), [(n, sub(g.ns, n)) for n in who]
    assert "From 50 On You Can Learn More" in page("Mining")
    assert "From a book: Expert Cookbook" in page("Cooking")
    assert any(l.startswith("By a quest: Nat Pagle, Angler Extreme  ") for l in page("Fishing"))
    aid = page("First Aid")
    assert any(l.startswith("By a quest: Triage") for l in aid), aid
    g.said()


def c128():
    """a round: the nearest you can gather and learn by, one after the other, in My Route, and out of it again with Undo"""
    g = World(level=16)
    trades(g, 74, 130)
    here(g)
    g.press("What Grows Here")
    stops = lambda: [e.name for e in g.ns.Base.MyRoute.Entries(g.ns.Base.MyRoute).values()]
    was = stops()
    g.press("A Round Of Them")
    now = stops()[len(was):]
    assert len(now) == 10 and set(now) <= {"Copper Vein", "Tin Vein", "Mageroyal", "Briarthorn", "Stranglekelp", "Bruiseweed", "Wild Steelbloom", "Grave Moss", "Kingsblood"}, now
    # each at least 60 yards from the last, and no leap between them
    at = [(s.x, s.y) for s in g.ns.GrowRound().values()]
    step = [((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2) ** 0.5 for a, b in zip(at, at[1:])]
    assert min(step) >= 60 and max(step) < 500, step
    # without such a trade there is none
    g.lua.execute("GetProfessions = function() return 4 end STUB.Fire('SKILL_LINES_CHANGED')")
    g.frames(40)
    assert not any("A Round" in l for l in g.whole())
    assert not g.problems(), g.problems()


def c129():
    """leather: the beasts of a zone with the skinning each asks for, and the zones whose beasts suit your skill"""
    g = World(level=16)
    g.lua.execute("""GetProfessions = function() return 1 end
STUB.trades = { { 'Skinning', 1, 48, 75, 0, 0, 393 } }
GetProfessionInfo = function(i) return unpack(STUB.trades[i]) end STUB.Fire('SKILL_LINES_CHANGED')""")
    here(g)
    g.press("What Grows Here")
    g.frames(40)
    title, lines = g.press("Leather")
    lines = g.whole()
    assert title == "Leather In The Barrens" and "Zhevra Runner  30" in lines and "Savannah Prowler  40" in lines and "Stormsnout  80" in lines, lines
    assert not any(w in l for l in lines for w in ("Harpy", "Kolkar", "Razormane H", "Drudger", "Snarl ")), lines
    g.press("Back To All")
    g.press("Your Trades")
    title, lines = g.press("Skinning")
    assert lines[1].endswith("enough for creatures up to level 14."), lines
    assert any(l.startswith("creatures of 10-14") for l in lines), lines
    # one who does not skin is told of no leather
    g = World(level=16)
    here(g)
    g.press("What Grows Here")
    g.frames(40)
    assert not any("Leather" in l for l in g.whole())
    g.said()


def c130():
    """the review: every list of these is found by name too; What Grows Here costs little, and is nowhere without QuestieDB"""
    g = World(level=16)
    trades(g, 74, 130)
    here(g)
    for text, name, title in (("mining", "Your Trades", "Your Trades"), ("herbs", "What Grows Here", "What Grows In The Barrens"), ("rares", "Rares", "Rare In The Barrens"), ("grind", "Where To Fight", "Where To Fight In The Barrens"), ("who lives", "Who Lives Here", "Who Lives In The Barrens")):
        rows = g.find(text, 10)
        i = next(i for i, r in enumerate(rows) if r.startswith(name + "  ") or r.startswith(name))
        box = g.ns.FindBox()
        box.Take(next(one for one in box.list.values() if one.name == name))
        g.frames(6)
        assert g.here()[0] == title, (text, rows, g.here()[0])
    assert not any(r.startswith("Leather,") or r.startswith("Leather  List") for r in g.find("leather", 10))
    # what it costs: the whole list, and the marks close in
    zone = g.ns.ZoneMeant()
    t = time.process_time()
    for i in range(20):
        g.ns.GrowIn(zone)
    each = (time.process_time() - t) / 20 * 1000
    assert each < 3, each
    g = World(level=16)
    g.lua.eval('function(ns) ns.Base.QuestDB:SetEnabled(false) end')(g.ns)
    trades(g, 74, 130)
    here(g)
    assert not any(w in l for l in g.here()[1] for w in ("What Grows Here", "Who Lives Here", "Around You")), g.here()
    assert not any("List" in r for r in g.find("mining", 10))
    g.said()


def ground(g, dx=60, dy=40):
    """A press on the open ground of the zone in the picture: its card."""
    for x, y in ((dx, dy), (-90, 70), (110, -60), (-120, -80), (30, 120), (-150, 20)):
        g.click(x, y, n=6)
        s = g.ns.CardState()
        if s and s.what.startswith("Place") and "keep" in dict(s.buttons):
            return s
    raise AssertionError("no open ground")


def pictures(g):
    """Every picture a line of the list shown asks for is there."""
    have = {f[5:-4] for f in os.listdir(os.path.join(lua_globe.ADDONS, "PatchwerkForever_Thread_Globe", "Media")) if f.startswith("mark_")}
    return [l.icon for l in g.ns.HereState().all.values() if l.icon and not l.file and l.icon not in have]


def push(g, button):
    """A button of the card that is open."""
    b = g.ns.CardState().buttons[button]
    b.scripts["OnClick"](b)
    g.frames(4)


def named(g, name):
    """The name asked for, written."""
    box = g.ns.FindBox()
    assert box.ask, "no name is asked for"
    box.edit.SetText(box.edit, name)
    box.List()
    box.Go()
    g.frames(6)


def mine(g):
    return [(o.name, o.sign) for o in g.ns.Kept().places.values()] if g.ns.Kept().places else []


def seen(g):
    """The marks of your own places that are drawn."""
    return [m.mark for m in g.ns.Marks.State().marks.values() if m.source == "mine"]


def c131():
    """a place of your own: any card keeps its place under a name; it is there again for every character, on the globe and its maps; Undo takes it back"""
    g = World(level=16)
    here(g)
    s = ground(g)
    push(g, "keep")
    named(g, "The Hidden Cave|cff")
    s = g.ns.CardState()
    assert s.name == "The Hidden Cavecff" and s.what.startswith("Your Place") and "keep" not in dict(s.buttons), (s.name, s.what, list(s.buttons))
    assert mine(g) == [("The Hidden Cavecff", "flag")]
    g.ns.CardClose()
    g.frames(3)
    assert len(seen(g)) == 1
    g.ns.Undo()
    g.frames(5)
    assert mine(g) == [] and not seen(g)
    # a mark with a card of its own is kept as well, under its name
    g.ns.GoToPlace(next(f for f in g.ns.FlightPoints().values() if "Crossroads" in f.name))
    g.frames(6)
    s = g.ns.CardState()
    push(g, "keep")
    named(g, "")
    assert mine(g)[0][0] == s.name, mine(g)
    assert not g.problems(), g.problems()


def keep(g, name, sign=None):
    """A place on open ground kept under a name."""
    g.ns.CardClose()
    g.frames(4)
    ground(g)
    push(g, "keep")
    named(g, name)
    if sign:
        change(g, "Another Sign", sign)


def change(g, *words):
    """A line of the menu of a place of yours, and of what is in it."""
    push(g, "mine")
    kids = g.stub.menu.kids
    for w in words:
        k = next(k for k in kids.values() if k.text and w in k.text)
        kids = k.kids
    k.click()
    g.frames(4)


def c132():
    """named anew, another sign, or off with it, from its card; each taken back"""
    g = World(level=16)
    here(g)
    keep(g, "A Cave", "Danger")
    assert mine(g) == [("A Cave", "dead")] and "skull" not in str(g.said())
    assert seen(g)[0].icon.endswith("dead.tga") or "dead" in seen(g)[0].icon, seen(g)[0].icon
    change(g, "Another Name")
    named(g, "Kolkar Cave")
    assert mine(g) == [("Kolkar Cave", "dead")] and g.ns.CardState().name == "Kolkar Cave"
    g.ns.Undo()
    assert mine(g) == [("A Cave", "dead")] and g.ns.CardState().name == "A Cave"
    change(g, "Take It Off")
    assert mine(g) == [] and not g.ns.CardState()
    g.ns.Undo()
    g.ns.Undo()
    assert mine(g) == [("A Cave", "flag")], mine(g)


def put(g, *places):
    """Places of yours, as they are kept: (name, sign, land, x, y)."""
    for p in places:
        g.lua.eval("function(db, n, s, m, x, y) db.places = db.places or {} table.insert(db.places, { name = n, sign = s, map = m, x = x, y = y }) end")(g.ns.Kept(), *p)
    g.ns.Marks.Changed("mine")
    g.frames(3)


SOME = (("Far Camp", "flag", 0, -9000, 100), ("The Tree", "note", 1, -1100, -2700), ("Raptor Nest", "dead", 1, -700, -2500), ("Old Chest", "chest", 1, 1500, -4400))


def c133():
    """all of them in one list, by zone, the zone you are in first and the nearest first in it; each opens its place"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    put(g, *SOME)
    g.menu("goto")["Your Places"].click()
    g.frames(5)
    title, lines = g.here()
    names = [l.split("  ")[0] for l in lines]
    assert title == "Your Places" and names[:3] == ["The Barrens", "Raptor Nest", "The Tree"] and names[3:5] == ["Orgrimmar", "Old Chest"] and "Far Camp" in names, lines
    assert "yards" in lines[1]
    g.press("The Tree")
    g.frames(40)
    s = g.ns.CardState()
    assert s.name == "The Tree" and "mine" in dict(s.buttons) and "keep" not in dict(s.buttons)
    assert "Your Places" in g.find("marks", 5)[0]


def c134():
    """a place by the numbers others write: after /globe and /way, and in Find A Place; of the zone named, the map by its number, or the zone you are in"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    by = g.ns.PlaceByNumbers
    a = by("52 30")
    assert a and a.zone == "The Barrens", a and a.zone
    b = by("The Barrens 52.0, 30.0 The Crossroads")
    assert b.name == "The Crossroads" and abs(a.x - b.x) < 1 and abs(a.y - b.y) < 1
    c = by("#1413 52 30 The Crossroads")
    assert abs(a.x - c.x) < 1
    # the same as the game's own numbers of it
    o = by("Orgrimmar 50 50")
    assert o is None or o.zone == "Orgrimmar"
    for no in ("", "52", "Nowhere 52 30", "520 30", "a 2 handed sword", "#9999 50 50"):
        assert by(no) is None, no
    g.ns.Toggle(False)
    slash = g.lua.eval("SlashCmdList")
    slash.PATCHWERKFOREVER_GLOBE("The Barrens 52 30 The Crossroads")
    g.frames(40)
    s = g.ns.CardState()
    assert g.ns.GlobeShown() and s.name == "The Crossroads", s and s.name
    rows = g.find("52 30", 5)
    assert rows[0].startswith("The Barrens"), rows
    # /way is taken where nobody has it
    g.event("PLAYER_LOGIN")
    assert g.lua.eval("SLASH_PATCHWERKFOREVER_GLOBEWAY1") == "/way"
    slash.PATCHWERKFOREVER_GLOBEWAY("60 60 Camp")
    g.frames(40)
    assert g.ns.CardState().name == "Camp"
    h = World(level=16, before="SlashCmdList = SlashCmdList or {} SlashCmdList.OTHER = function() end SLASH_OTHER1 = '/way'")
    h.event("PLAYER_LOGIN")
    assert h.lua.eval("SLASH_PATCHWERKFOREVER_GLOBEWAY1") is None
    assert not g.problems() and not h.problems()


def c135():
    """a place to your group: on the globes of those who have one, with your name, to keep as their own; as words, numbers and the game's link in chat for all others"""
    g = World(level=16, at=(1, -450, -2650))
    g.lua.execute("IsInGroup = function(c) return not c end")
    here(g)
    put(g, ("The Tree: old", "note", 1, -1100, -2700))
    g.ns.Card(g.lua.table(name="The Tree: old", what="Your Place", map=1, x=-1100, y=-2700))
    g.frames(3)
    push(g, "share")
    globe_maps.pick(g, "Send It To Your Group")
    assert list(g.stub.sent.values())[-1] == "K:1:-1100:-2700:note:The Tree: old", list(g.stub.sent.values())
    push(g, "share")
    globe_maps.pick(g, "Link It In Chat")
    chat = g.stub.chatOpened or g.stub.linked
    assert chat.startswith("The Tree: old, The Barrens ") and re.search(r"\d+\.\d, \d+\.\d", chat), chat
    # the numbers in it lead back to the same place
    n = g.ns.PlaceByNumbers(re.search(r"The Barrens \d+\.\d, \d+\.\d", chat).group())
    assert abs(n.x + 1100) < 12 and abs(n.y + 2700) < 12, (n.x, n.y)
    # with the one who gets it
    h = World(level=16, at=(1, -450, -2650))
    h.lua.execute("IsInGroup = function(c) return not c end")
    here(h)
    for m in ("K:1:-1100:-2700:note:The Tree: old", "K:1:-1100:-2700:note:The Tree: old", "K:77:1:1:note:x", "K:1:1:1:note:", "K:x"):
        h.event("CHAT_MSG_ADDON", "PWFGlobe", m, "PARTY", "Tessa-Realm")
    h.frames(5)
    assert h.ns.SayState().words.startswith("Tessa sent you a place: The Tree: old, The Barrens."), h.ns.SayState().words
    h.menu("goto")["Your Places"].click()
    h.frames(5)
    assert h.here()[1][0] == "From Your Group" and h.here()[1][1].startswith("The Tree: old, from Tessa"), h.here()
    h.press("The Tree")
    h.frames(40)
    assert h.ns.CardState().what.startswith("From Tessa")
    push(h, "keep")
    named(h, "")
    assert mine(h) == [("The Tree: old", "note")]
    h.frames(70)
    assert "From Your Group" not in h.here()[1], h.here()
    assert not g.problems() and not h.problems()


def c136():
    """all of them as lines of text, as other addons write and read them, and others' lines taken in: new ones only, together, with one Undo"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    put(g, *SOME)
    text = g.ns.PlacesText()
    lines = text.split("\n")
    assert len(lines) == 4 and re.match(r"/way #1413 \d+\.\d\d \d+\.\d\d Raptor Nest [{]dead[}]$", lines[0]) and lines[1].endswith("The Tree {note}") and lines[-1].endswith("Far Camp"), text
    h = World(level=16, at=(1, -450, -2650))
    here(h)
    h.menu("goto")["Your Places"].click()
    h.frames(5)
    assert h.here()[1][0].startswith("None yet")
    h.press("As Text")
    assert not h.problems(), h.problems()
    w = h.ns.PlacesWindowState()
    assert w.shown and not w.edit.GetText(w.edit), h.problems()
    w.edit.SetText(w.edit, text + "\nThe Well, The Barrens 52.1, 30.2\n\n/way Durotar 50 50 Somewhere\nhello there")
    w.take.scripts["OnClick"](w.take)
    h.frames(5)
    assert not w.shown and len(mine(h)) == 6 and ("Raptor Nest", "dead") in mine(h) and ("The Well", "flag") in mine(h), mine(h)
    assert h.ns.SayState().words == "6 places are yours now; 1 line is no place.", h.ns.SayState().words
    for a, b in zip(sorted(g.ns.Kept().places.values(), key=lambda o: o.name), sorted((o for o in h.ns.Kept().places.values() if o.name not in ("The Well", "Somewhere")), key=lambda o: o.name)):
        assert a.name == b.name and a.map == b.map and abs(a.x - b.x) < 2 and abs(a.y - b.y) < 2, (a.name, a.x - b.x, a.y - b.y)
    # once more: none is there twice; and all go together
    h.ns.PlacesWindow()
    w.take.scripts["OnClick"](w.take)
    h.frames(4)
    assert "You have all of these." in h.ns.SayState().words and len(mine(h)) == 6 and h.ns.GlobeCloseLast() and not w.shown, (h.ns.SayState().words, len(mine(h)), w.shown, h.ns.ListOn(), h.ns.HereShowing())
    h.ns.Undo()
    assert mine(h) == []
    assert not g.problems() and not h.problems()


def c137():
    """found like the rest: in Find A Place by name, in What Is Here of its zone, each with its card, and in the route"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    put(g, *SOME)
    g.ns.HereStale()
    g.frames(40)
    lines = g.whole()
    assert any(l.startswith("Raptor Nest  290 yards") for l in lines) and any(l.startswith("The Tree") for l in lines), lines
    put(g, ("Third", "flag", 1, -900, -2600))
    g.ns.HereStale()
    g.frames(40)
    assert "3 of your places" in g.whole() and "The Tree" not in " ".join(g.whole()), g.whole()
    rows = g.find("raptor nest", 30)
    assert rows[0].startswith("Raptor Nest") and "Your Place" in rows[0], rows
    box = g.ns.FindBox()
    box.Take(box.list[1])
    g.frames(40)
    assert g.ns.CardState().name == "Raptor Nest" and "mine" in dict(g.ns.CardState().buttons)
    push(g, "route")
    assert any("Raptor Nest" in e.name for e in g.ns.Base.MyRoute.Entries(g.ns.Base.MyRoute).values())
    assert not g.problems()


def c138():
    """told when near: a place that asks for it is called out once as you come to it, the globe closed too; nothing runs where none asks"""
    g = World(level=16, at=(1, -450, -2650), before="STUB.timers = {} C_Timer = { After = function(s, fn) STUB.timers[#STUB.timers + 1] = { s, fn } end }")
    here(g)
    put(g, *SOME)
    n = lambda: len([t for t in g.stub.timers.values() if t[1] == 3])
    def tick():
        t = [t for t in g.stub.timers.values() if t[1] == 3][-1]
        t[2]()
    g.event("PLAYER_ENTERING_WORLD")
    assert n() == 0
    g.ns.Card(g.lua.table(name="Raptor Nest", map=1, x=-700, y=-2500))
    change(g, "Tell Me When I Am Near")
    assert n() == 1
    g.ns.Toggle(False)
    said, say = [], g.ns.Say
    g.ns.Say = lambda words, undo=None: (said.append(words), say(words, undo))[1]
    words = lambda: said
    p = g.stub.player
    def at(x, y):
        p.x, p.y = x, y
        tick()
    at(-450, -2650)
    at(-700, -2560)
    assert any(w.startswith("Raptor Nest is near: 60 yards") for w in words()), words()[-3:]
    k = len(words())
    at(-700, -2540)
    at(-700, -2600)
    assert len(words()) == k
    at(-700, -2800)
    at(-700, -2530)
    assert len(words()) == k + 1, words()[-3:]
    assert n() == 7
    g.ns.Toggle(True)
    g.frames(5)
    g.ns.Card(g.lua.table(name="Raptor Nest", map=1, x=-700, y=-2500))
    change(g, "Tell Me No Longer")
    tick()
    assert n() == 7
    assert not g.problems()


def many(n, zones=((1, -700, -2500), (1, 300, -4400), (0, -9000, 100))):
    return [("Place %d" % i, "flag", m, x + (i * 37) % 400, y + (i * 53) % 500) for i in range(n) for m, x, y in (zones[i % len(zones)],)]


def c139():
    """many of them: by zone, each zone with a page, taken off together and brought back; they leave room for other marks, and can be hidden; quick with five hundred"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    put(g, *many(30))
    g.ns.PlacesOpen()
    g.frames(5)
    lines = g.here()[1]
    assert lines[0].startswith("The Barrens  ") and sum(int(l.split("  ")[1]) for l in lines[:-1]) == 30, lines
    n = int(lines[0].split("  ")[1])
    g.press("The Barrens")
    assert g.here()[0] == "Your Places In The Barrens" and len(g.whole()) == n + 2, g.whole()
    g.ns.HereScroll(99)
    g.frames(4)
    g.press("Take All")
    assert len(mine(g)) == 30 - n and g.here()[0] == "Your Places"
    g.ns.Undo()
    assert len(mine(g)) == 30
    here(g)
    g.ns.Marks.Changed("mine")
    g.frames(4)
    assert seen(g)
    g.ns.Set("globeOwn", False)
    g.frames(4)
    assert not seen(g)
    g.ns.Set("globeOwn", True)
    put(g, *[(a + " b", *r) for a, *r in many(470)])
    assert len(mine(g)) == 500
    g.ns.PlacesOpen()
    t = time.process_time()
    g.frames(3)
    assert time.process_time() - t < 0.5, time.process_time() - t
    # and no more than five hundred
    g.ns.CardClose()
    ground(g)
    push(g, "keep")
    assert not g.ns.FindBox().ask or not g.ns.FindShown()
    assert not g.problems()


def c140():
    """the review: what the marks mean names them; with a gamepad a place is kept under its own name by three presses, and the text is not offered; the pages cost little"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    put(g, *SOME)
    g.ns.MarksMean()
    g.frames(5)
    assert any("A place of yours" in l for l in g.whole()), g.whole()
    assert not any(l.startswith("A chest") for l in g.whole())
    g.ns.Using = lambda *a: "pad"
    g.ns.Card(g.lua.table(name="The Bridge", what="Place", map=1, x=-300, y=-2300))
    g.frames(3)
    assert g.ns.CardState().lit == "lead"
    while g.ns.CardState().lit != "keep":
        g.ns.CardStep("right")
    g.ns.CardStep("press")
    g.frames(3)
    g.ns.FindBox().Go()
    g.frames(5)
    assert ("The Bridge", "flag") in mine(g) and g.ns.CardState().name == "The Bridge", mine(g)
    g.ns.PlacesOpen()
    g.frames(5)
    assert not any("As Text" in l for l in g.whole()) and g.ns.HereLine() is not None
    put(g, *many(450))
    g.frames(5)
    t = time.process_time()
    for i in range(10):
        g.ns.PlacesOfMine()
    assert (time.process_time() - t) / 10 < 0.02, (time.process_time() - t) / 10
    assert not g.problems()


def reading(g, n=70):
    """Until the quests are read."""
    g.ns.QuestsAll()
    g.frames(n)
    assert g.ns.QuestsAll()


def c141():
    """what a quest leads to: a page for every quest by its name, with who gives it, what it asks, what must come first and what comes after; and the same in words on the quest log's page"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    title, lines = g.take("counterattack", "Quest")
    g.frames(60)
    lines = g.whole()
    assert title == "Counterattack!" and lines[:3] == ["Level 20, from level 11", "From Regthar Deathgate  690 yards west", "Add It To My Route"] and lines[-2] == "After", lines
    g.press("Hezrul Bloodmark")
    lines = g.whole()
    i = lines.index("What It Leads To")
    assert lines[0] == "Back To Counterattack!" and lines[i + 1].startswith("Counterattack!") and "level 20" in lines[i + 1], lines
    # the chain as it really is: each of them names the next; nothing of another side or class is named
    db = g.ns.Base.QuestDB
    some = 0
    for q in list(db.Ids("Quest").values())[:1500]:
        for to in g.ns.QuestNext(q).values():
            some += 1
            assert g.ns.QuestForMe(to)
            pre = list((db.Get("Quest", to, "preQuestSingle") or {}).values()) + list((db.Get("Quest", to, "preQuestGroup") or {}).values())
            assert q in pre or db.Get("Quest", q, "nextQuestInChain") == to, (q, to)
    assert some > 200, some
    n, last = g.ns.QuestChain(next(q for q in db.Ids("Quest").values() if g.ns.QuestForMe(q) and g.ns.QuestChain(q)[0] > 4 and g.ns.QuestChain(q)[1]))
    assert n > 4 and last
    # the quest log says it too, of a quest that leads somewhere
    own = next((q.id for q in g.ns.QuestPlaces().values() if (lambda k: k and len(k.after))(g.ns.QuestTale(q.id))), None)
    assert own, "none of these quests leads anywhere"
    g.ns.QuestDetails(own)
    g.frames(5)
    assert "The Tale" in str(g.ns.QuestWords(True)) and "Next: " + db.Get("Quest", g.ns.QuestTale(own).after[1], "name") in str(g.ns.QuestWords(True)), g.ns.QuestWords(True)
    assert not g.problems(), g.problems()


def groups(g, whole):
    """How many quests stand under For A Group."""
    if "For A Group" not in whole:
        return 0
    rest = whole[whole.index("For A Group") + 1:]
    return next((i for i, l in enumerate(rest) if "  " not in l), len(rest))


def c142():
    """quests to pick up: What Is Here's line opens a list of its own, the nearest first, each with its giver on the globe and its page, and those for later with what they wait for; never one that is not there to take"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    reading(g)
    g.ns.HereStale()
    g.frames(30)
    line = next(l for l in g.whole() if "to pick up" in l and "pick up here" not in l)        # (that of the town stands over it: 155)
    g.press(line.split(",")[0])
    title, lines = g.here()
    whole = g.whole()
    now = []
    for l in whole[2:]:
        if "  " not in l:
            break
        now.append(l)
    whole.pop(0)
    assert title == "Quests In The Barrens" and whole[0] == "To Pick Up Now" and len(now) + groups(g, whole) == int(line.split()[0]), (line, len(now))
    yards = [int(l.split("  ")[1].split()[0].replace(",", "")) for l in now if "yards" in l]
    assert yards == sorted(yards) and len(yards) > 10, yards
    name = now[3].split(", level")[0]
    g.press(name)
    g.frames(30)
    assert g.here()[0] == name and g.ns.CardState().what.startswith("Gives " + name), (g.here()[0], g.ns.CardState().what)
    g.press("Back To Quests In The Barrens")
    assert g.here()[0] == title
    g.ns.HereScroll(99)
    g.frames(4)
    g.press(next(l for l in g.here()[1] if "For Later" in l))
    later = g.whole()
    assert g.here()[0] == "For Later In The Barrens" and len(later) - 1 == int(line.split(", ")[1].split()[0]), (len(later), line)
    assert all("from level" in l or ", after " in l for l in later[1:]), [l for l in later[1:] if "from level" not in l and ", after " not in l][:5]
    # found by name, for the zone in the picture
    assert any(r.startswith("Quests To Pick Up") for r in g.find("new quests", 5))
    assert not g.problems(), g.problems()


def c143():
    """soon: what opens at your next two levels and after the quests you have, in the zone's list and for the whole world, and nothing that is open now"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    reading(g)
    db = g.ns.Base.QuestDB
    g.take("open soon", "List")
    title, whole = g.here()[0], g.whole()
    assert title == "Quests That Open Soon" and "At Level 17" in whole and "At Level 18" in whole, whole[:5]
    i, j = whole.index("At Level 17"), whole.index("At Level 18")
    ids = {db.Get("Quest", q.id, "name"): q for q in g.ns.QuestsAll().values()}
    some = 0
    for a, b, level in ((i, j, 17), (j, len(whole), 18)):
        for l in whole[a + 1:b]:
            name = re.split(r", level|  ", l)[0]
            if name in ids:
                some += 1
                assert not ids[name].now
    assert some > 8, whole
    if "After Those You Have" in whole:
        k = whole.index("After Those You Have")
        assert k < i
    # the same in the zone's own list
    g.ns.QuestsHere(next(z for z in g.ns.ZONES[1].zones.values() if g.ns.G.ZoneName(z) == "Ashenvale"))
    g.frames(5)
    assert any(l.startswith("At Level 1") for l in g.whole()), g.whole()
    # a level higher, what was for level 17 is to be had
    was = [re.split(r", level|  ", l)[0] for l in whole[i + 1:j] if "more, further" not in l]
    g.stub.level = 17
    g.event("PLAYER_LEVEL_UP", 17)
    g.frames(80)
    ids = {}
    for q in g.ns.QuestsAll().values():
        ids.setdefault(db.Get("Quest", q.id, "name"), []).append(q.now)
    assert all(any(ids.get(n, [True])) for n in was), [n for n in was if not any(ids.get(n, [True]))]
    assert not g.problems(), g.problems()


def c144():
    """worth a detour: where several quests for you start together, by what they give for the time it takes, the way there counted"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    reading(g)
    title, lines = g.take("detour", "List")
    lines = g.whole()
    assert title == "Worth A Detour" and len(lines) > 3, lines
    hubs = list(g.ns.QuestHubs().values())
    worth = [h.worth for h in hubs]
    assert worth == sorted(worth, reverse=True) and all(len(h.list) >= 3 for h in hubs)
    assert any("Crossroads" in l for l in lines[:3]) and "experience" in lines[0], lines
    n = int(re.search(r"(\d+) quests", lines[0]).group(1))
    name = lines[0].split(", ")[0]
    g.press(name)
    g.frames(40)
    assert g.here()[0] == "Quests From " + name and len(g.whole()) == n + 1 and g.ns.CardState().name == name, g.here()
    g.press("Back To Worth A Detour")
    # from far away the same place is worth less
    far = World(level=16, at=(1, 3000, 2000))
    here(far)
    reading(far)
    a = {h.name: h.worth for h in hubs}
    b = {h.name: h.worth for h in far.ns.QuestHubs().values()}
    assert b["The Crossroads"] < a["The Crossroads"]
    t = time.process_time()
    g.ns.QuestHubs()
    assert time.process_time() - t < 0.05, time.process_time() - t
    assert not g.problems(), g.problems()


def done(g, *ids):
    """Quests that were handed in."""
    have = g.lua.eval("function(list) local is, was = {}, C_QuestLog.IsQuestFlaggedCompleted for _, id in pairs(list) do is[id] = true end C_QuestLog.IsQuestFlaggedCompleted = function(id) return is[id] or was and was(id) or false end end")
    have(g.lua.table(*ids))


def zone_of(g, name):
    return next(z for c in g.ns.ZONES.values() for z in c.zones.values() if g.ns.G.ZoneName(z) == name)


def c145():
    """this zone, how far: how many of its quests are done, over its list; and the zones you have begun, the one with least left first"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    reading(g)
    barrens, durotar = zone_of(g, "The Barrens"), zone_of(g, "Durotar")
    list_, before = g.ns.QuestsOf(barrens)
    left = [q.id for q in list_.values() if q.now][:10]
    some = [q.id for q in g.ns.QuestsOf(durotar)[0].values()][:5]
    done(g, *left, *some)
    g.event("QUEST_TURNED_IN", 1)
    g.frames(80)
    _, after = g.ns.QuestsOf(barrens)
    assert after.done >= before.done + 10 and after.all == before.all, (before.done, after.done)
    g.ns.QuestsHere(barrens)
    g.frames(5)
    assert g.whole()[0] == "%d of %d done" % (after.done, after.all), g.whole()[0]
    g.take("zones by quests", "List")
    lines = g.whole()
    assert g.here()[0] == "Zones By Quests Done" and any(l.startswith("The Barrens, %d of %d" % (after.done, after.all)) for l in lines) and any(l.startswith("Durotar, ") for l in lines), lines
    g.press("Durotar")
    g.frames(30)
    assert g.here()[0] == "Quests In Durotar"
    assert not g.problems(), g.problems()


def c146():
    """your class: its own quests, to have now, for later with what they wait for, and done; of a warrior, a shaman and a hunter, each their own"""
    def of(race, klass, *over, level=16):
        g = World(level=level, at=(1, -450, -2650), race=race, klass=klass)
        here(g)
        done(g, *over)
        reading(g, 80)
        g.take("class quests", "List")
        g.frames(3)
        assert not g.problems(), g.problems()
        return g, g.whole()
    g, warrior = of(('Tauren', 6), ('Warrior', 'WARRIOR', 1))
    assert g.here()[0] == "Quests Of Your Class" and any("from level" in l or ", after " in l for l in warrior), warrior
    s, shaman = of(('Tauren', 6), ('Shaman', 'SHAMAN', 7))
    assert any("Call of " in l for l in shaman) and not any("Call of " in l for l in warrior), shaman
    both = set(l for l in warrior if "  " in l) & set(l for l in shaman if "  " in l)
    assert all("from level 58" in l for l in both), both      # (one for each class, under one name)
    first = next(q for q in s.ns.Base.QuestDB.Ids("Quest").values() if s.ns.Base.QuestDB.Get("Quest", q, "name") == "Call of Earth" and s.ns.QuestForMe(q))
    _, after = of(('Tauren', 6), ('Shaman', 'SHAMAN', 7), first)
    assert after[after.index("Done") + 1].startswith("Call of Earth"), after
    h, hunter = of(('Tauren', 6), ('Hunter', 'HUNTER', 3))
    assert any("Taming the Beast" in l for l in hunter), hunter


def c147():
    """for a group: quests for more than one player stand apart in a zone's list, with the dungeon they are for, and their page says so"""
    g = World(level=18, at=(1, -450, -2650))
    db = g.ns.Base.QuestDB
    here(g)
    reading(g, 80)
    g.ns.QuestsHere(zone_of(g, "The Barrens"))
    g.frames(5)
    whole = g.whole()
    i = whole.index("For A Group")
    n = groups(g, whole)
    assert n > 0 and "in Wailing Caverns" in " ".join(whole[i + 1:i + 1 + n]), whole[i:i + n + 1]
    assert "Wailing Caverns" not in " ".join(whole[1:i]), whole[:i]
    name = next(l for l in whole[i + 1:i + 1 + n] if "in Wailing Caverns" in l).split(", level")[0]
    g.ns.QuestOpen(next(q.id for q in g.ns.QuestsAll().values() if db.Get("Quest", q.id, "name") == name))
    g.frames(5)
    assert ", in Wailing Caverns" in g.whole()[1] or ", in Wailing Caverns" in g.whole()[0], g.whole()
    # one the game itself marks for a group
    one = next(q.id for q in g.ns.QuestsAll().values() if q.kind == "quest")
    g.lua.eval("function(id) local was = C_QuestLog.GetQuestTagInfo C_QuestLog.GetQuestTagInfo = function(q) if q == id then return { tagID = 1, tagName = 'Group' } end return was and was(q) end end")(one)
    g.ns.QuestOpen(one)
    g.frames(5)
    assert any("for a group" in l for l in g.whole()[:3]), g.whole()
    assert not g.problems(), g.problems()


def c148():
    """what it gives you: a quest's experience and its items before you take it, those you can use first, with the item level against what you wear"""
    g = World(level=16, at=(1, -450, -2650), before="""
C_PlayerInfo = C_PlayerInfo or {}
C_PlayerInfo.CanUseItem = function(id) return id % 2 == 0 end
WORNPLACE, WORNITEM = {}, {}
C_Item = C_Item or {}
C_Item.GetItemInfoInstant = function(id) return id, 'Armor', 'Cloth', WORNPLACE[id] or '', 134400 + id % 10, 4, 1 end
GetInventoryItemID = function(_, slot) return WORNITEM[slot] end
""")
    db = g.ns.Base.QuestDB
    here(g)
    reading(g, 80)
    by = {}
    for i in db.Ids("Item").values():
        for q in (db.Get("Item", i, "questRewards") or {}).values() if db.Get("Item", i, "questRewards") else ():
            by.setdefault(q, []).append(i)
    quest = next(q for q, items in by.items() if g.ns.QuestForMe(q) and len(items) >= 3 and len({i % 2 for i in items}) == 2 and all((db.Get("Item", i, "requiredLevel") or 0) <= 16 for i in items))
    items = by[quest]
    can, cannot = [i for i in items if i % 2 == 0], [i for i in items if i % 2]
    names = lambda ids: sorted(db.Get("Item", i, "name") for i in ids)
    g.lua.globals().WORNPLACE[can[0]] = "INVTYPE_CHEST"
    g.lua.globals().WORNITEM[5] = can[-1]
    g.ns.QuestOpen(quest)
    g.frames(90)
    whole = g.whole()
    i = whole.index("What It Gives")
    got = [re.split(r", (?:item level|not for|you wear|from level)", l)[0].split("  ")[0] for l in whole[i + 1:] if "experience" not in l][:len(items)]
    assert sorted(got) == names(items) and sorted(got[:len(can)]) == names(can), (got, names(items))
    assert got[0] == db.Get("Item", can[0], "name") and "yours %d" % db.Get("Item", can[-1], "itemLevel") in " ".join(whole), whole
    assert sum("not for you" in l for l in whole) == len(cannot)
    assert any(l.endswith(" experience") for l in whole), whole
    g.press(got[0])
    assert g.here()[0] == got[0]
    assert not g.problems(), g.problems()


def c149():
    """in one round: your quests of the zone you are in and those to pick up beside the way, in My Route in an order that is shorter than any other way round of it; one to pick up becomes yours when it is taken"""
    g = World(level=16, at=(1, -450, -2650))
    db, route = g.ns.Base.QuestDB, g.ns.Base.MyRoute
    here(g)
    reading(g, 80)
    barrens = zone_of(g, "The Barrens")
    stops = list(g.ns.QuestRound(barrens).values())
    kinds = [s.kind for s in stops]
    assert 5 < len(stops) <= 12 and "offer" in kinds and kinds.count("quest") >= 4, kinds
    walk = lambda some: sum(((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2) ** 0.5 for a, b in zip([(-450, -2650)] + some, some))
    way = [(s.x, s.y) for s in stops]
    assert walk(way) <= walk(sorted(way)) and walk(way) <= walk(way[::-1]), walk(way)
    g.ns.QuestsHere(barrens)
    g.frames(5)
    g.ns.HereState().all
    line = next(l for l in g.ns.HereState().all.values() if l.text == "In One Round")
    line.click()
    g.frames(5)
    names = [e.name for e in route.Entries(route).values()]
    assert len(names) == len(stops) and g.ns.SayState().words.startswith("%d stops are in My Route" % len(stops)), (names, g.ns.SayState().words)
    g.ns.Undo()
    assert not list(route.Entries(route).values())
    # one alone, from its page
    one = next(q.id for q in g.ns.QuestsOf(barrens)[0].values() if q.now)
    g.ns.QuestOpen(one)
    g.frames(5)
    g.press("Add It To My Route")
    e = route.Entries(route)[1]
    assert e.kind == "offer" and e.name == db.Get("Quest", one, "name") and e.map == 1, (e.kind, e.name)
    # elsewhere there is no round
    g.ns.QuestsHere(zone_of(g, "Ashenvale"))
    g.frames(5)
    assert "In One Round" not in g.whole()
    assert not g.problems(), g.problems()


def c150():
    """the review: every picture of these pages is there; each is found by name and lit for a gamepad; no open land is called a place worth a detour; they cost little; without QuestieDB none is offered"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    reading(g, 80)
    some = [q.id for q in g.ns.QuestsOf(zone_of(g, "The Barrens"))[0].values()][:30]
    done(g, *some)
    g.event("QUEST_TURNED_IN", 1)
    g.frames(80)
    g.ns.Using = lambda *a: "pad"
    names = {"new quests": "Quests To Pick Up", "open soon": "Quests That Open Soon", "detour": "Worth A Detour", "zones by quests": "Zones By Quests Done", "class quests": "Quests Of Your Class"}
    for text, name in names.items():
        box = (g.find(text, 20), g.ns.FindBox())[1]
        box.Take(next(one for one in box.list.values() if one.name == name))
        g.frames(6)
        assert len(g.whole()) >= 1 and g.ns.HereLine() is not None and not pictures(g), (name, g.whole()[:4], pictures(g))
        t = time.process_time()
        for i in range(5):
            g.ns.HereStale()
            g.ns.HereFresh()
        assert (time.process_time() - t) / 5 < 0.06, (name, (time.process_time() - t) / 5)
    hubs = [h.name for h in g.ns.QuestHubs().values()]
    assert "The Barrens" not in hubs and "Ratchet" in hubs and "Orgrimmar" in hubs, hubs
    g = World(level=16)
    g.lua.eval('function(ns) ns.Base.QuestDB:SetEnabled(false) end')(g.ns)
    here(g)
    for text, name in names.items():
        assert not any(r.startswith(name) for r in g.find(text, 20)), name
    assert not g.problems(), g.problems()


NEED = """
WEAR, BAGS, AMMO, SHOOTS = {}, { [0] = { 10, 16, 0 } }, nil, nil
GetInventoryItemDurability = function(slot) if WEAR[slot] then return WEAR[slot], 100 end end
C_Container = C_Container or {}
C_Container.GetContainerNumFreeSlots = function(bag) if BAGS[bag] then return BAGS[bag][1], BAGS[bag][3] end return 0, 0 end
C_Container.GetContainerNumSlots = function(bag) return BAGS[bag] and BAGS[bag][2] or 0 end
GetInventoryItemID = function(_, slot) if slot == 18 then return SHOOTS end if slot == 0 and AMMO then return 2512 end end
GetInventoryItemCount = function(_, slot) return slot == 0 and AMMO or 0 end
C_Item = C_Item or {}
C_Item.GetItemInfoInstant = function(id) return id, 'Weapon', '', 'INVTYPE_RANGED', 1, 2, id == 2 and 3 or 2 end
"""


def needs(g, **k):
    """What there is of it: wear={slot: percent}, free=places, ammo=, gun=."""
    G = g.lua.globals()
    G.WEAR = g.lua.table_from(k.get("wear", {}))
    G.BAGS[0][1] = k.get("free", 10)
    G.AMMO, G.SHOOTS = k.get("ammo"), k.get("shoots")
    g.event("UPDATE_INVENTORY_DURABILITY")
    g.event("BAG_UPDATE_DELAYED")
    g.frames(90)
    whole = g.whole()
    head = next((h for h in ("You Need", "Before You Leave Town") if h in whole), None)
    if not head:
        return []
    rest = whole[whole.index(head) + 1:]
    n = len(list(needed(g))) + any(l.startswith("All Of It") for l in rest)
    return rest[:n]


def needed(g):
    """What is needed, as the addon has it."""
    r = g.ns.Needs()
    return (r[0] if isinstance(r, tuple) else r).values()


def c151():
    """you need: worn armor, full bags and a hunter's arrows are said over What Is Here with the nearest who can help, by what they do and not by their trade's name; nothing where nothing is needed"""
    g = World(level=16, at=(1, -450, -2650), before=NEED)
    here(g)
    assert not needs(g), g.whole()
    said = needs(g, wear={1: 90, 5: 31}, free=1)
    assert said[0].startswith("Your armor is worn, 31% left") and "yards" in said[0] and said[1].startswith("Your bags have 1 place left") and "yards" in said[1], said[:3]
    db = g.ns.Base.QuestDB
    g.press("Your armor is worn")
    g.frames(30)
    card = g.ns.CardState()
    who = [i for i in db.Ids("Npc").values() if db.Get("Npc", i, "name") == card.name]
    assert any(int(db.Get("Npc", i, "npcFlags") or 0) & 16384 for i in who), card.name
    # the nearest of them all, looked up another way
    near = min(((s[2] + 450) ** 2 + (s[3] + 2650) ** 2) ** 0.5 for i in db.Ids("Npc").values() if int(db.Get("Npc", i, "npcFlags") or 0) & 16384 and db.Friendly(i) for s in db.NpcSpots(i).values() if s[1] == 1)
    assert abs(int(re.search(r"([\d,]+) yards", said[0]).group(1).replace(",", "")) - near) <= 10, (said[0], near)
    assert said[0] != needs(g, wear={5: 0})[0] and needs(g, wear={5: 0})[0].startswith("Something you wear is broken")
    assert needs(g, free=0)[0].startswith("Your bags are full")
    assert not needs(g, ammo=10, shoots=1), "arrows for a warrior"
    g.find("repair", 5)
    h = World(level=16, at=(1, -450, -2650), before=NEED, klass=('Hunter', 'HUNTER', 3))
    here(h)
    assert needs(h, ammo=150, shoots=1)[0].startswith("150 shots left") and needs(h, shoots=1)[0].startswith("You have no arrows") and needs(h, shoots=2)[0].startswith("You have no bullets")
    h.press("You have no bullets")
    h.frames(20)
    assert h.ns.CardState().what.startswith("Sells Heavy Shot"), h.ns.CardState().what
    assert not needs(h, ammo=900, shoots=1)
    # without QuestieDB: said all the same, and the one you have dealt with is shown
    n = World(level=16, at=(1, -450, -2650), before=NEED)
    n.lua.eval('function(ns) ns.Base.QuestDB:SetEnabled(false) end')(n.ns)
    here(n)
    said = needs(n, wear={5: 20})
    assert said[0] == "Your armor is worn, 20% left", said
    n.ns.KeptFor("met", 1, True)[1] = n.lua.table(trade="Weaponsmith", name="Nargal Deatheye", x=-400, y=-2600)
    assert needs(n, wear={5: 20})[0].endswith("70 yards north-west") or "yards" in needs(n, wear={5: 20})[0], needs(n, wear={5: 20})
    for w in (g, h, n):
        assert not w.problems(), w.problems()


TEACH = NEED + """
TEACHES, CRAFT = {}, false
IsTradeskillTrainer = function() return CRAFT end
GetNumTrainerServices = function() return #TEACHES end
GetTrainerServiceInfo = function(i) return TEACHES[i][1], TEACHES[i][2], 134400, TEACHES[i][3] end
GetTrainerServiceLevelReq = function(i) return TEACHES[i][3] end
"""


def c152():
    """something new to learn: what your trainer had for later levels is kept, and said at the level that opens it, with your nearest trainer who teaches that far; before the first visit every second level may have something; a trade's trainer is not meant"""
    g = World(level=16, at=(1, -450, -2650), before=TEACH)
    here(g)
    assert not needs(g)
    teach = lambda *rows: g.lua.globals().__setitem__("TEACHES", g.lua.table_from([g.lua.table_from(r) for r in rows]))
    def level(n):
        g.stub.level = n
        g.event("PLAYER_LEVEL_UP", n)
    level(17)
    assert not needs(g)
    level(18)
    assert needs(g)[0].startswith("Your trainer may have something new") and "yards" in needs(g)[0], needs(g)
    teach(("Cleave", "used", 16), ("Thunder Clap", "available", 18), ("Slam", "unavailable", 20), ("Taunt", "unavailable", 20), ("Whirlwind", "unavailable", 24))
    g.lua.globals().CRAFT = True
    g.event("TRAINER_SHOW")
    assert needs(g)[0].startswith("Your trainer may have")
    g.lua.globals().CRAFT = False
    g.event("TRAINER_SHOW")
    assert needs(g)[0].startswith("1 new thing to learn")
    teach(("Thunder Clap", "used", 18), ("Slam", "unavailable", 20), ("Taunt", "unavailable", 20), ("Whirlwind", "unavailable", 24))
    g.event("TRAINER_UPDATE")
    assert not needs(g), needs(g)
    level(19)
    assert not needs(g)
    level(20)
    assert needs(g)[0].startswith("2 new things to learn"), needs(g)
    level(24)
    assert needs(g)[0].startswith("3 new things to learn")
    # the nearest of your class who teaches more than the first levels
    db = g.ns.Base.QuestDB
    near = min((((s[2] - 0) + 450) ** 2 + (s[3] + 2650) ** 2) ** 0.5 for i in db.Ids("Npc").values() if db.Get("Npc", i, "subName") == "Warrior Trainer" and db.Friendly(i) and i not in (3059, 3153) for s in db.NpcSpots(i).values() if s[1] == 1)
    assert abs(int(re.search(r"([\d,]+) yards", needs(g)[0]).group(1).replace(",", "")) - near) <= 60, (needs(g)[0], near)
    g.press("3 new things to learn")
    g.frames(20)
    assert g.ns.CardState().what.startswith("Warrior Trainer"), g.ns.CardState().what
    for at in ((1, -2900, -250), (1, -600, -4200)):       # (beside the trainers of the two valleys)
        h = World(level=16, at=at, before=TEACH)
        here(h)
        h.stub.level = 18
        h.event("PLAYER_LEVEL_UP", 18)
        needs(h)
        who = next(n for n in needed(h) if n.key == "learn").who
        assert who.name not in ("Harutt Thunderhorn", "Frang"), who.name
    assert not g.problems(), g.problems()


def c153():
    """dead: over What Is Here stands how far your body is and how long a ghost takes there, who is around it, and where you come to; the gold ring leads to the body; alive again, all of it goes"""
    g = World(level=16, at=(1, -450, -2650), before="UnitIsGhost = function() return STUB.ghost or false end")
    here(g)
    g.frames(60)
    run = g.lua.execute
    run("STUB.dead = true STUB.corpse = { ui = 1414, x = -1100, y = -3700 } STUB.release = { ui = 1414, x = -560, y = -2590 }")
    g.event("PLAYER_DEAD")
    g.frames(40)
    whole = g.whole()
    assert whole[0] == "You Are Dead" and any(l.startswith("You Come To Here, 1,230 yards, ") and "back" in l for l in whole[:5]), whole[:5]
    assert not any(l.startswith("Your Body") for l in whole)
    run("STUB.ghost = true STUB.player.x, STUB.player.y = -560, -2590")
    g.event("PLAYER_ALIVE")
    g.frames(40)
    whole = g.whole()
    assert whole[0] == "You Are A Ghost" and re.match(r"Your Body, 2 min  1,200 yards (south-)?east", whole[1]), whole[:5]
    assert any(l.startswith("Around Your Body") for l in whole[:4]) and any(l.startswith("Spirit Healer") for l in whole[:5]), whole[:5]
    assert g.ns.Next().name == "Your Body"
    g.press("Around Your Body")
    title, lines = g.here()
    assert title == "Around Your Body" and len(lines) > 1 and not any("If You Fall" in l for l in g.whole()), lines
    run("STUB.dead, STUB.ghost, STUB.corpse, STUB.release = false, false, nil, nil")
    g.event("PLAYER_UNGHOST")
    g.ns.HereShow(None)
    g.frames(40)
    assert not g.whole()[0].startswith("You Are") and (g.ns.Next() or g.lua.table(name="")).name != "Your Body"
    # and Around You is your own again
    g.press("Around You")
    assert g.here()[0] == "Around You" and g.whole()[-1].startswith("If You Fall, "), g.whole()[-1]
    assert not g.problems(), g.problems()


def c154():
    """graveyards: where you would come to if you fell, under Around You and on the card of open ground with the run back; all of the continent by name, the nearest first"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    g.frames(40)
    g.press("Around You")
    last = g.whole()[-1]
    db = g.ns.Base.QuestDB
    spots = [(s[2], s[3]) for s in db.NpcSpots(6491).values() if s[1] == 1]
    near = min(((x + 450) ** 2 + (y + 2650) ** 2) ** 0.5 for x, y in spots)
    assert last.startswith("If You Fall, ") and abs(int(re.search(r"([\d,]+) yards", last).group(1).replace(",", "")) - near) <= 10, (last, near)
    g.press("If You Fall")
    g.frames(20)
    assert g.ns.CardState().what.startswith("Graveyard")
    title, _ = g.take("graveyards", "List")
    yards = [int(re.search(r"([\d,]+) yards", l).group(1).replace(",", "")) for l in g.whole() if "yards" in l]
    assert title == "Graveyards" and len(yards) == min(12, len(spots)) and yards == sorted(yards), (len(yards), len(spots))
    assert g.whole()[-1] == "and %d more further off" % (len(spots) - 12), g.whole()[-1]
    g.ns.CardClose()
    g.ns.GoToPlace(g.lua.table(name="There", map=1, x=-1100, y=-2900, p=g.ns.Marks.Where(1, -1100, -2900), ground=True), True)
    g.frames(40)
    words = ground(g)
    g.frames(5)
    text = " ".join(str(v) for v in dict(words).values())
    assert "If you fall there: " in text and " back" in text, text
    assert not g.problems(), g.problems()


def c155():
    """who sells it: food, water, arrows and a class's reagents for your level, each with the nearest who has it; and what you have used before and run out of is said under You Need"""
    COUNT = NEED + "HAVE = {} C_Item.GetItemCount = function(id) return HAVE[id] or 0 end"
    def page(klass, level):
        g = World(level=level, at=(1, -450, -2650), before=COUNT, klass=klass)
        here(g)
        g.frames(20)
        title, _ = g.take("reagents", "List")
        assert title == "Who Sells It", title
        return g, g.whole()
    g, w = page(('Warrior', 'WARRIOR', 1), 16)
    assert [l.split(",")[0].split("  ")[0] for l in w] == ["Food", "A Bag"] and "yards" in w[0], w
    h, l = page(('Hunter', 'HUNTER', 3), 26)
    tips = " ".join(str(t) for one in h.ns.HereState().all.values() if one.tip for t in one.tip.values())
    assert "Sells Razor Arrow." in tips and "Sells Solid Shot." in tips and "Sells Sweet Nectar." in tips and any(re.match(r"Arrows, \w", x) for x in l), (tips, l)
    s, l = page(('Shaman', 'SHAMAN', 7), 31)
    assert any(x.startswith("Ankh, ") for x in l), l
    d, l = page(('Druid', 'DRUID', 11), 42)
    assert sum("Seed" in x for x in l) == 1 and "Sells Ashwood Seed." in " ".join(str(t) for one in d.ns.HereState().all.values() if one.tip for t in one.tip.values()), l
    db = s.ns.Base.QuestDB
    s.press("Ankh")
    s.frames(20)
    name = s.ns.CardState().name
    sellers = list(db.Get("Item", 17030, "vendors").values())
    near = min((((p[2] + 450) ** 2 + (p[3] + 2650) ** 2) ** 0.5, db.Get("Npc", i, "name")) for i in sellers if db.Friendly(i) for p in db.NpcSpots(i).values() if p[1] == 1)
    assert name == near[1], (name, near)
    s.ns.HereShow(None)
    assert not needs(s)
    s.lua.globals().HAVE[17030] = 2
    assert not needs(s)
    s.lua.globals().HAVE[17030] = 0
    assert needs(s)[0].startswith("You have no Ankh") and "yards" in needs(s)[0], needs(s)
    for x in (g, h, s, d):
        assert not x.problems(), x.problems()


def c156():
    """worth the walk: where the nearest who help stand in different places, the nearest town that has all of it is offered; not where one town has them already"""
    def at(x, y, **k):
        g = World(level=16, at=(1, x, y), before=NEED)
        here(g)
        return g, needs(g, wear={5: 10}, free=0, **k)
    g, said = at(-450, -2650)          # (the middle of the Crossroads: all is there)
    assert not any("All Of It" in l for l in said), said
    spots, found = [(-1100, -2900), (-1800, -2300), (300, -3900), (-200, -3300), (-900, -2300), (200, -2700), (-2000, -3200), (700, -4000)], []
    for x, y in spots:
        g, said = at(x, y)
        line = next((l for l in said if "All Of It In " in l), None)
        all_ = list(needed(g))
        town = lambda p: (lambda a: a[0] if isinstance(a, tuple) else a)(g.ns.AreaAt(p))
        two = {town(n.who.p) for n in all_ if n.who}
        if line:
            found.append(line)
            t = g.ns.AllInOne(g.lua.table_from(all_))
            assert len(two) > 1 and len(t.who) == len(all_) and {town(w.p) for w in t.who.values()} == {t.name}, (line, two)
            g.press("All Of It In")
            g.frames(10)
            assert g.ns.CardState().name == t.name
        t = time.process_time()
        g.ns.AllInOne(g.lua.table_from(all_))
        assert time.process_time() - t < 0.03, time.process_time() - t
        assert not g.problems(), g.problems()
    assert found, "no place where it is worth it"


def c157():
    """your rested state: how much of a level it is, whether you are resting, and the nearest inns with the towns they are in; nothing of it once you gain no more levels"""
    g = World(level=16, at=(1, -450, -2650), before="REST = 7200 UnitXPMax = function() return 12000 end GetXPExhaustion = function() return REST end GetMaxPlayerLevel = function() return 60 end IsResting = function() return STUB.resting or false end")
    here(g)
    title, _ = g.take("rested", "List")
    g.frames(90)
    whole = g.whole()
    assert title == "Where To Rest" and whole[0] == "Rested for 60% of a level" and "Inns Near You" in whole, whole
    inns = whole[whole.index("Inns Near You") + 1:]
    yards = [int(re.search(r"([\d,]+) yards", l).group(1).replace(",", "")) for l in inns]
    assert len(inns) == 5 and inns[0].startswith("The Crossroads, ") and yards == sorted(yards), inns
    g.lua.execute("REST = nil STUB.resting = true")
    g.event("UPDATE_EXHAUSTION")
    g.frames(40)
    assert g.whole()[:2] == ["Not rested", "You are resting here"], g.whole()[:3]
    g.stub.level = 60
    g.frames(5)
    g.ns.HereStale()
    g.frames(40)
    assert g.whole()[0] == "You are resting here", g.whole()[:3]
    assert not g.problems(), g.problems()


def c158():
    """your standing: a town's page says what its people think of you, by whose people most who work there are, as the game keeps it; nothing where the game keeps none"""
    g = World(level=16, at=(1, -450, -2650), before="""
FACTION_STANDING_LABEL2, FACTION_STANDING_LABEL4, FACTION_STANDING_LABEL5, FACTION_STANDING_LABEL8 = 'Hostile', 'Neutral', 'Friendly', 'Exalted'
STANDS = { [76] = { 'Orgrimmar', 5, 3000, 9000, 5300 }, [470] = { 'Ratchet', 4, 0, 3000, 1200 }, [577] = { 'Everlook', 2, -6000, -3000, -4000 }, [81] = { 'Thunder Bluff', 8, 42000, 42000, 42000 } }
C_Reputation = { GetFactionDataByID = function(id) local s = STANDS[id] return s and { name = s[1], reaction = s[2], currentReactionThreshold = s[3], nextReactionThreshold = s[4], currentStanding = s[5] } end }
""")
    here(g)
    def page(town):
        assert g.ns.TownPage(town)
        g.frames(200)
        return next((l for l in g.whole() if " with " in l), None)
    for town, want in (("The Crossroads", "Friendly with Orgrimmar  2,300 of 6,000"), ("Ratchet", "Neutral with Ratchet  1,200 of 3,000"), ("Everlook", "Hostile with Everlook  2,000 of 3,000"), ("Camp Taurajo", "Exalted with Thunder Bluff"), ("Gadgetzan", None)):
        assert page(town) == want, (town, page(town), want)
    assert not g.problems(), g.problems()


def c159():
    """before you leave town: in a town the list says it sooner, with the mail that waits, a flight point not yours yet and the quests to pick up there; out of it, or with nothing to see to, it is gone"""
    MAIL = NEED + "HasNewMail = function() return STUB.mail or false end"
    def left(g, **k):
        needs(g, **k)
        g.frames(90)
        w = g.whole()
        if "Before You Leave Town" not in w:
            return []
        return w[w.index("Before You Leave Town") + 1:]
    g = World(level=16, at=(1, -450, -2650), before=MAIL)
    here(g)
    reading(g, 80)
    said = left(g, wear={5: 70}, free=6)
    assert said[0].startswith("Your armor is worn, 70% left") and said[1].startswith("Your bags have 6 places left") and any(re.match(r"\d+ quests to pick up here", l) for l in said[:5]) and not any("You have mail" in l for l in said), said[:5]
    assert not any("All Of It" in l for l in said)
    g.stub.mail = True
    g.event("UPDATE_PENDING_MAIL")
    said = left(g)
    assert said[0].startswith("You have mail  "), said[:3]
    g.press("You have mail")
    g.frames(10)
    assert g.ns.CardState().name == "Mailbox"
    line = next(l for l in g.whole() if "to pick up here" in l)
    g.press(line)
    g.frames(5)
    assert g.here()[0] == "The Crossroads"
    out = World(level=16, at=(1, -1100, -2900), before=MAIL)
    here(out)
    out.stub.mail = True
    assert not left(out, wear={5: 70}, free=6) and "You Need" not in out.whole(), out.whole()[:4]
    city = World(level=16, at=(1, 1600, -4400), before=MAIL)
    here(city)
    city.stub.mail = True
    assert left(city, wear={5: 70})[0].startswith("Your armor is worn"), city.whole()[:4]
    for w in (g, out, city):
        assert not w.problems(), w.problems()


def c160():
    """the review: what you need takes none of the zone's own lines, and stands apart from them; every picture is there; it costs little; without QuestieDB what you need is still said and the pages that need it are not offered"""
    g = World(level=16, at=(1, -1100, -2900), before=NEED + "HasNewMail = function() return true end ")
    here(g)
    needs(g)
    g.frames(150)
    plainly = [l.split("  ")[0] for l in g.whole()]
    assert "You Need" not in plainly and "In The Barrens" not in plainly and any(l.startswith("Who Lives Here") for l in plainly) and any(l.startswith("Wailing Caverns") for l in plainly), plainly
    needs(g, wear={5: 20}, free=0)
    both = [l.split("  ")[0] for l in g.whole()]
    i = both.index("In The Barrens")
    assert both[0] == "You Need" and both[i + 1:] == plainly, (both, plainly)
    assert not pictures(g), pictures(g)
    t = time.process_time()
    for k in range(20):
        g.ns.Needs()
    assert (time.process_time() - t) / 20 < 0.01, (time.process_time() - t) / 20
    for text, name in (("graveyards", "Graveyards"), ("rested", "Where To Rest"), ("who sells", "Who Sells It")):
        assert g.take(text, "List")[0] == name and not pictures(g)
    n = World(level=16, at=(1, -1100, -2900), before=NEED)
    n.lua.eval('function(ns) ns.Base.QuestDB:SetEnabled(false) end')(n.ns)
    here(n)
    assert needs(n, free=0)[0] == "Your bags are full"
    for text in ("graveyards", "rested", "who sells"):
        assert not any("List" in r for r in n.find(text, 10)), (text, n.find(text, 10))
    for w in (g, n):
        assert not w.problems(), w.problems()


FLY = """
STUB.taxi = {}
do
    local function Taxi(ui, id, name, map, x, y, known)
        local l, r, t, b = unpack(STUB.worldMaps[ui], 2, 5)
        STUB.taxi[ui] = STUB.taxi[ui] or {}
        table.insert(STUB.taxi[ui], { nodeID = id, name = name, position = CreateVector2D((l - y) / (l - r), (t - x) / (t - b)), faction = 0, isUndiscovered = not known })
    end
    Taxi(1414, 25, 'The Crossroads, The Barrens', 1, -437, -2596, true)
    Taxi(1414, 80, 'Ratchet, The Barrens', 1, -898, -3769, true)
    Taxi(1414, 23, 'Orgrimmar, Durotar', 1, 1677, -4315, true)
    Taxi(1414, 22, 'Thunder Bluff, Mulgore', 1, -1197, 29, true)
    Taxi(1414, 40, 'Gadgetzan, Tanaris', 1, -7048, -3780, false)
    Taxi(1415, 18, 'Booty Bay, Stranglethorn', 0, -14448, 506, true)
    Taxi(1415, 20, "Grom'gol, Stranglethorn", 0, -12417, 144, true)
end
STUB.flightLinks = { [1] = { { 25, 80, 60 }, { 25, 23, 110 }, { 25, 22, 95 }, { 22, 40, 300 }, { 80, 40, 260 } }, [0] = { { 18, 20, 80 } } }
"""


def stops(g):
    """The names of the stops of My Route."""
    return list(g.lua.eval("function() local out = {} for i, e in ipairs(PatchwerkForever.MyRoute:Entries()) do out[i] = e.name or e.label end return out end")().values())


def fly(g):
    """The flight points and flights of FLY in place of the stand-in's own."""
    g.lua.execute(FLY)
    g.event("TAXIMAP_CLOSED")
    g.frames(3)


def way(g, name, x, y, land=1):
    """The way to a place: (seconds, [(kind, to)])."""
    w = g.ns.Way(g.lua.table(map=land, x=x, y=y, name=name))
    return w and (w.secs, [(s.kind, s.to.name) for s in w.steps.values()], [s.secs for s in w.steps.values()])


def c161():
    """the quickest way: on foot, flying, by ship and by hearthstone weighed against each other, with its steps and its time; over the sea too; the card says it in a line and opens it"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    fly(g)
    secs, steps, each = way(g, "Bluff", -1280, 127)
    assert steps == [("walk", "The Crossroads"), ("flight", "Thunder Bluff"), ("walk", "Bluff")] and abs(sum(each) - secs) < 0.01, (steps, each, secs)
    secs, steps, _ = way(g, "Camp", -600, -2700)
    assert steps == [("walk", "Camp")] and abs(secs - ((150 ** 2 + 50 ** 2) ** 0.5) / 7) < 0.1, (secs, steps)
    # over the sea: fly to the dock's town, sail, walk on
    secs, steps, each = way(g, "Booty Bay", -14448, 506, 0)
    assert [s[0] for s in steps] == ["walk", "flight", "walk", "boat", "walk"] and steps[3][1] == "Booty Bay" and abs(sum(each) - secs) < 0.01, (steps, secs)
    # two flights after each other are one step
    g.lua.execute("STUB.taxi[1414][5].isUndiscovered = false")
    g.event("TAXIMAP_CLOSED")
    g.frames(3)
    secs, steps, _ = way(g, "Gadgetzan", -7100, -3800)
    assert [s for s in steps if s[0] == "flight"] == [("flight", "Gadgetzan")], steps
    # the hearthstone, where it is ready; and not where it is not
    far = (1700, -4400)
    g.stub.bind = "Valley of Strength"
    assert way(g, "The Valley", *far)[1][0][0] == "walk"            # (nobody knows where that is)
    p = g.stub.player
    p.x, p.y = 1640, -4440
    g.event("HEARTHSTONE_BOUND")
    p.x, p.y = -450, -2650
    g.frames(90)
    secs, steps, _ = way(g, "The Valley", *far)
    assert [s[0] for s in steps] == ["hearth", "walk"] and secs < 30, (steps, secs)
    g.lua.execute("STUB.hearth = { STUB.time, 3600 }")
    g.frames(90)
    secs2, steps, _ = way(g, "The Valley", *far)
    assert steps[0][0] == "walk" and secs2 > secs, steps
    # never longer than straight there
    for x, y in ((-2000, -1500), (900, -3000), (-900, -3700), (-3000, -2400)):
        secs, steps, _ = way(g, "There", x, y)
        assert secs <= ((x + 450) ** 2 + (y + 2650) ** 2) ** 0.5 / 7 + 0.01
    # one who was seen to ride goes faster
    slow = way(g, "There", -3000, -2400)[0]
    g.lua.execute("IsMounted = function() return true end GetUnitSpeed = function() return 0, 11.2 end")
    g.event("PLAYER_MOUNT_DISPLAY_CHANGED")
    g.frames(200)
    assert way(g, "There", -3000, -2400)[0] < slow * 0.75
    # the card says it, and its steps are a press away
    g.ns.Card(g.lua.table(name="Booty Bay", what="Place", map=0, x=-14448, y=506))
    g.frames(3)
    assert "On another continent\nQuickest: fly from The Crossroads, about " in g.ns.CardState().far, g.ns.CardState().far
    push(g, "way")
    title, lines = g.here()
    assert title == "The Way To Booty Bay" and lines[0].startswith("About ") and any(l.startswith("Boat to Booty Bay  ") for l in lines), lines
    g.ns.CardClose()
    g.ns.Card(g.lua.table(name="Near", what="Place", map=1, x=-600, y=-2700))
    g.frames(3)
    assert "way" not in dict(g.ns.CardState().buttons) and "Quickest" not in g.ns.CardState().far
    t = time.process_time()
    for i in range(20):
        g.ns.Way(g.lua.table(map=1, x=-2000 - i, y=-3000, name="x"))
    assert (time.process_time() - t) / 20 < 0.01, (time.process_time() - t) / 20
    assert not g.problems(), g.problems()


def c162():
    """from there to there: two places typed with "to" between them, or the page's own line, which asks where the way begins; the way back; and from you again"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    fly(g)
    rows = g.find("ratchet to thunder", 5)
    assert rows[0].startswith("From Ratchet To Thunder Bluff"), rows
    box = g.ns.FindBox()
    box.Take(box.list[1])
    g.frames(5)
    title, lines = g.here()
    assert title == "From Ratchet To Thunder Bluff" and any(l.startswith("Fly to Thunder Bluff") for l in lines), lines
    there = lines[0]
    g.press("The Other Way Round")
    assert g.here()[0] == "From Thunder Bluff To Ratchet" and any(l.startswith("Fly to Ratchet") for l in g.here()[1]), g.here()
    g.press("From Where You Are")
    assert g.here()[0] == "The Way To Ratchet" and g.here()[1][0] != there
    g.press("Begin Somewhere Else")
    g.frames(3)
    box = g.ns.FindBox()
    assert box.ask and "begins at" in box.hint.GetText(box.hint)
    box.edit.SetText(box.edit, "camp taurajo")
    box.List()
    box.Take(box.list[1])
    g.frames(5)
    assert g.here()[0] == "From Camp Taurajo To Ratchet", g.here()
    # a name with "to" in it is still found, and what is no place gives no way
    assert not any(r.startswith("From ") for r in g.find("nothing to nowhere", 5))
    assert not g.problems(), g.problems()


def c163():
    """what a way costs: a flight master's prices are kept as you stand there, and its page says them; and that you have too little"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    fly(g)
    to = g.lua.table(name="Bluff", map=1, x=-1280, y=127)
    g.ns.WayOpen(to)
    g.frames(3)
    title, lines = g.here()
    assert lines[0].startswith("About ") and "c" not in lines[0].split("min")[-1], lines
    g.lua.execute("""
        STUB.taxiMap = 1414
        local function N(slot, i, state)
            local n = STUB.taxi[1414][i]
            STUB.master[slot] = { nodeID = n.nodeID, name = n.name, state = state, slotIndex = slot, position = n.position }
        end
        N(1, 1, 0) N(2, 2, 1) N(3, 3, 1) N(4, 4, 1)
        TaxiNodeCost = function(slot) return slot * 50 end
        GetMoney = function() return 1000 end
    """)
    g.event("TAXIMAP_OPENED")
    g.event("TAXIMAP_CLOSED")
    g.frames(3)
    assert g.ns.Fare(25, 22) == 200 and g.ns.Fare(22, 25) is None
    g.ns.WayOpen(to)
    g.frames(3)
    title, lines = g.here()
    assert lines[0].endswith("200c") and not any("too little" in l for l in lines), lines
    g.lua.execute("GetMoney = function() return 120 end")
    g.ns.WayOpen(to)
    g.frames(3)
    title, lines = g.here()
    assert any("You have too little for its flights" in l for l in lines), lines
    pictures(g)
    assert not g.problems(), g.problems()


def c164():
    """the flight points still to find: those in lands of your level first, the nearest first, the stronger lands under a heading; all of the first into the route"""
    g = World(level=24, at=(1, -450, -2650))
    here(g)
    fly(g)
    g.lua.execute("for i = 2, 4 do STUB.taxi[1414][i].isUndiscovered = true end")
    g.event("TAXIMAP_CLOSED")
    g.frames(3)
    title, lines = g.take("flight points to find", "List, 4 not yours yet")
    assert title == "Flight Points To Find" and len(lines) == 6, lines
    cut = lines.index("In Lands Above Your Level")
    assert lines[cut + 1].startswith("Gadgetzan, level 40 to 50"), lines
    n = [int(re.search(r"([\d,]+) yards", l).group(1).replace(",", "")) for l in lines[:3]]
    assert n == sorted(n) and lines[0].startswith("Ratchet"), lines
    g.press("Add These To My Route")
    assert stops(g) in (["Ratchet", "Orgrimmar", "Thunder Bluff"], ["Thunder Bluff", "Ratchet", "Orgrimmar"]), stops(g)
    # a low one is not sent into Tanaris, and one of 60 may go anywhere
    g = World(level=60, at=(1, -450, -2650))
    here(g)
    fly(g)
    g.ns.FlightsToFind()
    g.frames(3)
    assert g.here()[1][0].startswith("Gadgetzan") and len(g.here()[1]) == 1, g.here()
    assert not g.problems(), g.problems()


def c165():
    """through danger: a walk's step says the lands above your level and the other side's towns it passes; the card the same of the way straight there"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    fly(g)
    g.ns.WayOpen(g.lua.table(name="Tanaris Camp", map=1, x=-7000, y=-3800))
    g.frames(3)
    title, lines = g.here()
    assert any(l.startswith("through Tanaris, level 40 to 50") for l in lines), lines
    g.ns.WayOpen(g.lua.table(name="Camp", map=1, x=-600, y=-2700))
    g.frames(3)
    assert not any(l.startswith("through") for l in g.here()[1]), g.here()
    g.ns.Card(g.lua.table(name="Splintertree", what="Place", map=1, x=2288, y=-2540))
    g.frames(3)
    assert "Through Ashenvale, level 18 to 30" in g.ns.CardState().far, g.ns.CardState().far
    g.ns.Card(g.lua.table(name="Bluff", what="Place", map=1, x=-1280, y=127))
    g.frames(3)
    assert "Through" not in g.ns.CardState().far and "fly from" in g.ns.CardState().far
    g.stub.player.x, g.stub.player.y = -4400, -2100
    g.lua.execute("STUB.flightLinks = {}")
    g.event("TAXIMAP_CLOSED")
    g.frames(40)
    g.ns.Card(g.lua.table(name="Sands", what="Place", map=1, x=-7000, y=-3800))
    g.frames(3)
    assert "Through Thousand Needles, level 25 to 35, and 1 more" in plain(g.ns.CardState().far), g.ns.CardState().far
    # the nearer side of sixty fears no land
    g = World(level=60, at=(1, -450, -2650))
    here(g)
    fly(g)
    assert list(g.ns.Through(g.lua.table(map=1, x=-450, y=-2650), g.lua.table(map=1, x=-7000, y=-3800)).values()) == []
    # a town of theirs close by the way
    g = World(level=24, at=(1, 2500, -1500))
    here(g)
    g.frames(200)
    words = list(g.ns.Through(g.lua.table(map=1, x=2750, y=-1500), g.lua.table(map=1, x=2750, y=900)).values())
    assert words == ["Astranaar, a town of the other side"], words
    t = time.process_time()
    for i in range(20):
        g.ns.Through(g.lua.table(map=1, x=-450 - 60 * i, y=-2650), g.lua.table(map=1, x=-7000, y=-3800))
    assert (time.process_time() - t) / 20 < 0.01, (time.process_time() - t) / 20
    assert not g.problems(), g.problems()


def c166():
    """by its steps: the places where the way changes go into My Route, each named by what is done there, and the end"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    fly(g)
    g.ns.WayOpen(g.lua.table(name="The Totem", map=1, x=-1280, y=127))
    g.frames(3)
    g.press("Add Its Steps To My Route")
    assert stops(g) == ["Fly to Thunder Bluff", "The Totem"], stops(g)
    g.press("Add Its Steps To My Route")
    assert "already" in g.ns.SayState().words
    g.ns.Undo()
    assert stops(g) == [], stops(g)
    # over the sea
    g.ns.WayOpen(g.lua.table(name="Janeiro's Point", map=0, x=-14300, y=700))
    g.frames(3)
    g.press("Add Its Steps To My Route")
    assert stops(g)[-2:] == ["Boat to Booty Bay", "Janeiro's Point"], stops(g)
    # straight there has no steps to add
    g.ns.WayOpen(g.lua.table(name="Camp", map=1, x=-600, y=-2700))
    g.frames(3)
    assert not any("Add Its Steps" in l for l in g.here()[1])
    assert not g.problems(), g.problems()


def c167():
    """how long now: the next place on the globe says how long it is by the quickest way beside how far; as you go it gets less, without the globe drawn for it"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    fly(g)
    g.lua.execute("PatchwerkForever.Following:Set(nil)")
    g.ns.PinAt(1, -1280, 127, "Bluff")
    g.ns.PinTrack(True)
    g.frames(30)
    at = g.ns.Next()
    assert at.name == "Bluff", at and at.name
    said = [plain(f.text) for f in g.stub.fontStrings.values() if f.text and "about " in str(f.text) and "yards" in str(f.text)]
    assert any(re.search(r"2,900 yards \w+, about 2 min", s) for s in said), said
    # over the sea there is no distance, and there is still a time
    g.ns.PinAt(0, -14448, 506, "Booty Bay")
    g.ns.PinTrack(True)
    g.frames(30)
    said = [plain(f.text) for f in g.stub.fontStrings.values() if f.text and "about " in str(f.text)]
    assert any(re.search(r"about \d+ min", s) for s in said), said
    assert not g.problems(), g.problems()


def c168():
    """when you are there: a pin set for a place by name has its name, and goes when you have come to it, which is said and can be taken back; a pin set where you stand, and one of the bare map, stay"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    g.lua.execute("PatchwerkForever.Following:Set(nil)")
    p = g.stub.player
    pin = lambda: g.lua.eval("C_Map.GetUserWaypoint()")
    g.ns.Card(g.lua.table(name="The Nest", what="Place", map=1, x=-900, y=-2650))
    g.frames(3)
    push(g, "lead")
    g.frames(10)
    assert pin() and g.ns.Next().name == "The Nest"
    p.x = -700
    g.frames(90)
    assert pin()
    p.x = -890
    g.frames(90)
    assert not pin() and "You have arrived: The Nest." in g.ns.SayState().words, g.ns.SayState().words
    g.ns.Undo()
    g.frames(90)
    assert pin(), "taken back, it stays"
    # set where one stands: it stays
    g.ns.PinAt(1, -895, -2650, "Here")
    g.ns.PinTrack(True)
    g.frames(90)
    assert pin()
    # and one without a name
    g.ns.PinAt(1, -450, -2650)
    g.ns.PinTrack(True)
    p.x = -450
    g.frames(90)
    assert pin()
    assert not g.problems(), g.problems()


def c169():
    """meet in the middle: the towns the whole party is soonest at, by who takes longest; who cannot be placed is named; the other side's towns are left out"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    fly(g)
    assert not any("Meet In The Middle" in r for r in g.find("meet in", 5))
    g.lua.execute("""
        STUB.group.party1 = { name = 'Anna', map = 1, x = 1600, y = -4400 }
        STUB.group.party2 = { name = 'Bert', map = 1, x = -900, y = -3700 }
    """)
    g.event("GROUP_ROSTER_UPDATE")
    g.frames(10)
    title, lines = g.take("meet in the", "List")
    assert title == "Meet In The Middle" and 4 <= len(lines) <= 8, lines
    n = [g.ns.HereState().all[i + 1] for i in range(len(lines))]
    each = [list(l.tip.values()) for l in n]

    assert all(len(t) == 3 and t[0].startswith("You: ") and t[1].startswith("Anna: ") for t in each)
    names = [l.split("  ")[0] for l in lines]
    assert {"Ratchet", "The Crossroads", "Razor Hill"} <= set(names) and not {"Tiragarde Keep", "Honor's Stand", "Talrendis Point"} & set(names), names
    g.lua.execute("STUB.group.party3 = { name = 'Carl' }")
    g.event("GROUP_ROSTER_UPDATE")
    g.ns.MeetOpen()
    g.frames(5)
    assert any("Left out, their place is not known: Carl" in l for l in g.here()[1]), g.here()
    t = time.process_time()
    g.ns.HereShow(None)
    g.ns.MeetOpen()
    g.frames(1)
    assert time.process_time() - t < 0.2, time.process_time() - t
    assert not g.problems(), g.problems()


def c170():
    """getting there, reviewed: the card's times agree with each other, and a way that saves nothing is not offered; docks are called docks; no two files give a function the same name"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    fly(g)
    for x, y in ((-7000, -3800), (-1280, 127), (1600, -4400), (-900, -3700), (900, -1000), (-2384, -1881)):
        g.ns.Card(g.lua.table(name="There", what="Place", map=1, x=x, y=y))
        g.frames(2)
        far = plain(g.ns.CardState().far)
        quick = re.search(r"Quickest: .*about ([\d.]+) (\w+)", far)
        if quick:
            unit = {"sec": 1, "min": 60, "hours": 3600}
            foot = re.search(r"([\d.]+) (\w+) on foot", far)
            assert float(quick[1]) * unit[quick[2]] <= float(foot[1]) * unit[foot[2]], far
    g.ns.WayOpen(g.lua.table(name="Booty Bay", map=0, x=-14448, y=506))
    g.frames(3)
    lines = g.here()[1]
    assert any(l.startswith("Walk to the dock at Ratchet") for l in lines), lines
    assert sum(l.startswith("Walk to Ratchet") for l in lines) == 0, lines
    # (those that take the place of an earlier one on purpose, and call it)
    wraps = {"GlobeKey", "LevelsForget"}
    first = {}
    for name in os.listdir(os.path.join(HERE, "..", "addons", "PatchwerkForever_Thread_Globe")):
        if name.endswith(".lua"):
            for fn in re.findall(r"^(?:function (?=ns\.\w+\()|(?=ns\.\w+ = (?!ns\.\w+ or)))ns\.(\w+)", open(os.path.join(HERE, "..", "addons", "PatchwerkForever_Thread_Globe", name), encoding="utf-8").read(), re.M):
                assert first.setdefault(fn, name) == name or fn in wraps, (fn, name, first[fn])
    assert len(first) > 300, len(first)
    assert not g.problems(), g.problems()


def calendar(g, now, days, shown=None):
    """The game's calendar: now = (year, month, day, hour); days = {(year, month, day): [titles]}; shown: the month it was left at."""
    import datetime
    d = datetime.date(*now[:3])
    L = g.lua.table
    time_ = lambda t, h=0, m=0: L(year=t.year, month=t.month, monthDay=t.day, weekday=t.isoweekday() % 7 + 1, hour=h, minute=m)
    y, m = shown or now[:2]

    def month(off):
        n = y * 12 + m - 1 + off
        a = datetime.date(n // 12, n % 12 + 1, 1)
        b = datetime.date((n + 1) // 12, (n + 1) % 12 + 1, 1)
        return a, (b - a).days

    def info(off):
        a, n = month(int(off))
        return L(year=a.year, month=a.month, numDays=n, firstWeekday=a.isoweekday() % 7 + 1)

    def on(off, day):
        a, n = month(int(off))
        assert 1 <= day <= n, (a, day)
        return days.get((a.year, a.month, int(day)), [])

    def event(off, day, i):
        title = on(off, day)[int(i) - 1]
        kind = "HOLIDAY"
        if isinstance(title, tuple):
            title, kind = title
        return L(title=title, calendarType=kind)

    c = g.lua.globals()
    lua = g.lua.eval("function(fn) return function(...) return fn(...) end end")
    c.C_DateAndTime.GetCurrentCalendarTime = lua(lambda: time_(d, *now[3:]))
    c.C_Calendar.GetMonthInfo = lua(info)
    c.C_Calendar.GetNumDayEvents = lua(lambda off, day: len(on(off, day)))
    c.C_Calendar.GetDayEvent = lua(event)
    g.event("CALENDAR_UPDATE_EVENT_LIST")


def span(title, start, n, into=None):
    """A holiday of n days from a date on, as calendar() takes it."""
    import datetime
    out = into if into is not None else {}
    for i in range(n):
        t = datetime.date(*start) + datetime.timedelta(i)
        out.setdefault((t.year, t.month, t.day), []).append(title)
    return out


def c171():
    """today in the world: what the calendar has today, how long still, and a page for each with its quests; What Is Here names it; without a calendar it says so"""
    g = World(level=60, at=(1, -450, -2650))
    here(g)
    days = span("Hallow's End", (2026, 10, 18), 14)
    span(("Raid Night", "PLAYER"), (2026, 10, 27), 1, days)
    calendar(g, (2026, 10, 27, 15), days, shown=(2026, 3))
    title, lines = here(g)
    assert any(l.startswith("Hallow's End  4 more days") for l in lines), lines
    title, lines = g.press("Hallow's End")
    g.frames(40)
    title, lines = g.here()
    assert title == "Hallow's End" and "4 more days" in lines, lines
    i = lines.index("Its Quests")
    assert len(lines) > i + 2 and not any("Winter" in l for l in lines), lines
    title, lines = g.press("Back To Today")
    assert title == "Today In The World" and len([l for l in lines if "more days" in l]) == 1 and not any("Raid Night" in l for l in lines), lines
    # the fair: where it is held
    calendar(g, (2026, 11, 30, 15), span("Darkmoon Faire", (2026, 11, 29), 7))
    g.ns.DaysOpen()
    g.frames(5)
    title, lines = g.press("Darkmoon Faire")
    g.frames(40)
    title, lines = g.here()
    assert any(l.startswith("Held in ") for l in lines) and any(l.startswith("or in ") for l in lines) and "Its Quests" in lines, lines
    calendar(g, (2026, 11, 10, 15), {})
    g.ns.DaysOpen()
    g.frames(5)
    assert g.here()[1][0] == "No holiday today.", g.here()
    g.lua.execute("C_Calendar = nil")
    g.event("CALENDAR_UPDATE_EVENT_LIST")
    g.ns.DaysOpen()
    g.frames(5)
    assert g.here()[1][0] == "This game client has no calendar.", g.here()
    pictures(g)
    assert not g.problems(), g.problems()


def c172():
    """coming up: the holidays of the next thirty days under a heading, each once, with its day; over the end of a month and of a year; what goes on today is not among them"""
    g = World(level=60, at=(1, -450, -2650))
    here(g)
    days = span("Feast of Winter Veil", (2026, 12, 15), 19)
    span("New Year's Eve", (2026, 12, 31), 1, days)
    for d in ((2026, 12, 27), (2027, 1, 3), (2027, 1, 10)):
        span("Stranglethorn Fishing Extravaganza", d, 1, days)
    span("Darkmoon Faire", (2027, 1, 4), 7, days)
    span("Lunar Festival", (2027, 2, 16), 14, days)
    calendar(g, (2026, 12, 26, 15), days)
    g.ns.DaysOpen()
    g.frames(5)
    title, lines = g.here()
    assert lines[0] == "Feast of Winter Veil  7 more days", lines
    i = lines.index("Coming Up")
    assert lines[i + 1:i + 4] == ["Stranglethorn Fishing Extravaganza  tomorrow", "New Year's Eve  Thursday, in 5 days", "Darkmoon Faire  Monday, in 9 days"], lines
    assert not any("Lunar" in l for l in lines), lines
    title, lines = g.press("Stranglethorn Fishing")
    g.frames(40)
    assert "Tomorrow" in g.here()[1] and any("Stranglethorn Vale" in l for l in g.here()[1]), g.here()
    calendar(g, (2026, 11, 10, 15), {})
    g.ns.DaysOpen()
    g.frames(5)
    assert "Coming Up" not in g.here()[1]
    assert not g.problems(), g.problems()


SAVED = """
GetNumSavedInstances = function() return 2 end
GetSavedInstanceInfo = function(i)
    if i == 1 then return 'Zul\\'Gurub', 7, 90000, 1, true, false, 0, true, 20, '20 Player', 10, 2, false, 309 end
    return 'Molten Core', 8, 400000, 1, true, false, 0, true, 40, '40 Player', 10, 4, false, 409
end
GetSavedInstanceEncounterInfo = function(i, n) return 'Boss ' .. n, nil, n < 3 end
C_DateAndTime.GetSecondsUntilDailyReset = function() return 7200 end
C_DateAndTime.GetSecondsUntilWeeklyReset = function() return 260000 end
"""


def c173():
    """starts over: the raids one is saved to with how many have fallen and when they are new again, the soonest first, each to its map; the day and the week only at the highest level"""
    g = World(level=60, at=(1, -450, -2650))
    here(g)
    calendar(g, (2026, 11, 10, 15), {})
    g.ns.DaysOpen()
    g.frames(5)
    assert "Starts Over" not in g.here()[1], g.here()
    g.lua.execute(SAVED)
    g.event("UPDATE_INSTANCE_INFO")
    g.frames(40)
    lines = g.here()[1]
    i = lines.index("Starts Over")
    assert lines[i + 1:i + 5] == ["Zul'Gurub, 2 of 10 fallen  in 25 hours", "Molten Core, 4 of 10 fallen  in 5 days", "Daily Quests  in 2 hours", "The Week Of The Raids  in 3 days"], lines
    g.press("Molten Core")
    g.frames(60)
    assert g.ns.FlatOn()
    pictures(g)
    g = World(level=20, at=(1, -450, -2650))
    here(g)
    g.lua.execute("C_DateAndTime.GetSecondsUntilDailyReset = function() return 7200 end")
    g.ns.DaysOpen()
    g.frames(5)
    assert "Starts Over" not in g.here()[1], g.here()
    assert not g.problems(), g.problems()


def c174():
    """the fair: its page says which camps it may stand in and how far each is, and a press on one goes there, by the quickest way"""
    g = World(level=30, at=(1, -450, -2650))
    here(g)
    fly(g)
    calendar(g, (2026, 11, 30, 15), span("Darkmoon Faire", (2026, 11, 29), 7))
    g.ns.DaysOpen()
    g.frames(5)
    g.press("Darkmoon Faire")
    g.frames(40)
    title, lines = g.here()
    held = [l for l in lines if l.startswith(("Held in", "or in"))]
    assert len(held) == 2 and {"Mulgore", "Elwynn Forest"} == {re.sub(r"^(Held in|or in) ", "", l).split("  ")[0] for l in held} and "on another continent" in " ".join(held), held
    assert held[0].startswith("Held in Mulgore"), held
    title, lines = g.press("Held in Mulgore")
    g.frames(60)
    far = plain(g.ns.CardState().far)
    assert g.ns.CardState().name == "Darkmoon Faire" and "Quickest: fly from The Crossroads" in far, far
    assert not g.problems(), g.problems()


def c175():
    """world bosses: the six of the open lands with level, land and the nearest place of each; one slain is ticked; on the page of the days from level 50 on"""
    g = World(level=60, at=(1, -450, -2650))
    here(g)
    calendar(g, (2026, 11, 10, 15), {})
    g.ns.DaysOpen()
    g.frames(5)
    title, lines = g.press("World Bosses")
    assert title == "World Bosses" and len(lines) == 7, lines
    assert any(l.startswith("Azuregos, level 63, Azshara") for l in lines) and any(l.startswith("Lord Kazzak, level 63, Blasted Lands  on another continent") for l in lines), lines
    assert sum("Ashenvale" in l for l in lines) == 4, lines
    row = next(l for l in g.ns.HereState().all.values() if "Ysondre" in l.text)
    assert "4 places" in list(row.tip.values())[0]
    g.press("Azuregos")
    g.frames(60)
    assert g.here()[0] == "Azuregos" and g.ns.CardState().name == "Azuregos"
    g.lua.execute("""
        UnitClassification = function() return 'worldboss' end
        UnitGUID = function(u) return u == 'target' and 'Creature-0-1-1-1-6109-0001' or nil end
        UnitIsTapDenied = function() return false end
    """)
    g.event("PLAYER_TARGET_CHANGED")
    g.event("PLAYER_TARGET_DIED")
    assert g.ns.RareMet(g.lua.table(6109))[0] == "slain"
    pictures(g)
    g = World(level=30, at=(1, -450, -2650))
    here(g)
    g.ns.DaysOpen()
    g.frames(5)
    assert not any("World Bosses" in l for l in g.here()[1])
    assert not g.problems(), g.problems()


def c176():
    """the sun: day or night and how long still, once a dawn and a dusk were seen; before that only which it is"""
    g = World(level=30, at=(1, -450, -2650))
    here(g)
    g.lua.execute("STUB.day = true GetGameTime = function() return 15, 30 end")
    g.ns.Kept().sun = None
    g.ns.DaysOpen()
    g.frames(5)
    assert g.here()[1][-1] == "It is day", g.here()
    g.ns.Kept().sun = g.lua.table(dawn=5.5, dusk=21.0)
    g.ns.DaysOpen()
    g.frames(5)
    assert g.here()[1][-1] == "It is day  night falls in 5.5 hours", g.here()
    g.lua.execute("STUB.day = false GetGameTime = function() return 4, 40 end")
    g.ns.DaysOpen()
    g.frames(5)
    assert g.here()[1][-1] == "It is night  the sun rises in 50 min", g.here()
    assert not g.problems(), g.problems()


def c177():
    """what the weather does: the zones with weather, yours first, on the page of the days; how long it usually lasts, learned where one saw it begin and end, and how long still"""
    g = World(level=30, at=(1, -450, -2650))
    here(g)
    calendar(g, (2026, 11, 10, 15), {})
    wet = lambda kind, much=0.5: (g.lua.execute("STUB.weather = { type = %d, intensity = %s }" % (kind, much)), g.event("WEATHER_CHANGED"), g.frames(2))
    on = lambda n: g.lua.execute("STUB.time = STUB.time + %d" % n)
    wet(0)
    wet(1)
    on(700)
    wet(0)
    on(300)
    wet(1)
    on(200)
    wet(1)
    on(300)
    wet(0)
    lasts = g.ns.Kept().lasts[1]
    assert lasts[1] == 2 and 590 < lasts[2] / 2 < 620, dict(lasts)
    on(100)
    wet(1)
    on(120)
    g.ns.Kept().weather[331] = g.lua.table(kind=2, much=0.9, at=g.stub.time - 320, by="Anna")
    g.ns.DaysOpen()
    g.frames(5)
    lines = g.here()[1]
    i = lines.index("The Sky") + 1
    assert lines[i + 1] == "Rain in The Barrens  about 8 min more" and lines[i + 2] == "Heavy Snow in Ashenvale", lines
    row = g.ns.HereState().all[i + 3]
    assert list(row.tip.values())[0] == "Seen by Anna 5 min ago.", list(row.tip.values())
    # weather one came into says nothing of how long it lasts
    p = g.stub.player
    p.x, p.y = 2700, -500
    g.event("ZONE_CHANGED_NEW_AREA")
    g.frames(5)
    on(900)
    wet(0)
    assert g.ns.Kept().lasts[1][1] == 2
    assert not g.problems(), g.problems()


def booked(g):
    """Whether what was opened is a chapter of the book: then it is looked at, and shut again."""
    if not g.ns.GlobeCovered():
        return False
    g.frames(40)
    rows, page = chapter(g)
    assert g.ns.ChapterState().key != "quests" and rows and page and all(w.strip() and "nil" not in w.split() for w in page), (rows, page)
    g.ns.Book.CloseBook()
    g.frames(40)
    assert not g.ns.GlobeCovered()
    return True


def chapter(g):
    """The book's open chapter (Chapters.lua): (its list, its page), as written."""
    g.frames(60)
    c = g.ns.ChapterState()
    rows = [plain(r.text.text) + "  " + plain(r.right.text) for r in c.rows.values() if r.shown]
    return rows, [plain(w) for w in g.ns.Book.ChapterWords(True).values()]


def c178():
    """your last days: each day's zones, quests, levels, deaths, dungeons and the way one went, which lies on the globe while its page is open; seven days are kept"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    p = g.stub.player
    now = 1_790_000_000
    g.lua.execute("time = function() return STUB.now end date = function(how, t) return os.date('!' .. how, t) end")
    g.stub.now = now
    g.ns.Mine().days = None
    for i in range(12):
        p.x = -450 - 150 * i
        g.frames(200)
    g.event("QUEST_TURNED_IN", 844, 1, 1)
    g.event("PLAYER_LEVEL_UP", 17)
    g.event("PLAYER_DEAD")
    days = g.ns.Mine().days
    assert len(days) == 1 and len(days[1].way) >= 11 and list(days[1].quests.values()) == [844], dict(days[1])
    # the next day, over the sea of a flight
    g.stub.now = now + 86400
    p.x, p.y = 1600, -4400
    g.frames(200)
    p.x = 1450
    g.frames(200)
    g.take("your last days", "List")
    rows, page = chapter(g)
    assert rows[:2] == ["Today  1 zone", "Yesterday  1 quest"], rows
    g.ns.Book.Pick(days[1].day)
    rows, page = chapter(g)
    assert page[0] == "Yesterday" and "You were in The Barrens, reached level 17 and died." in page and "Plainstrider Menace" in page and any(w.startswith("1,7") and w.endswith("yards walked") for w in page), page
    b = g.ns.ChapterState().right.buttons[1]
    b.scripts["OnClick"](b)
    g.frames(60)
    title, lines = g.here()
    assert title == "Yesterday" and lines[0] == "Back To Its Page" and not g.ns.GlobeCovered(), (title, lines)
    title, lines = g.press("The Barrens")
    g.frames(60)
    pictures(g)
    for i in range(2, 12):
        g.stub.now = now + 86400 * i
        p.x = p.x - 200
        g.frames(200)
    assert len(g.ns.Mine().days) == 7, len(g.ns.Mine().days)
    # a long day is thinned, and keeps its ends
    for i in range(900):
        g.ns.DayStep(1, -3000 + (i % 2) * 130 + i, -2650)
    last = g.ns.Mine().days[7]
    assert len(last.way) <= 401, len(last.way)
    assert not g.problems(), g.problems()


def c179():
    """milestones: every tenth level, the first ride, flight, dungeon, rare and death of this character with day and place, the last one first; each once"""
    g = World(level=19, at=(1, -450, -2650))
    here(g)
    g.lua.execute("time = function() return STUB.now end date = function(how, t) return os.date('!' .. how, t) end")
    now = g.stub.now = 1_790_000_000
    g.ns.Mine().firsts = None
    g.ns.Mine().levels = None
    g.ns.Mine().deaths = None
    g.lua.execute("GetInstanceInfo = function() return 'Kalimdor', 'none' end")
    g.event("PLAYER_ENTERING_WORLD")
    g.ns.MilestonesOpen()
    assert chapter(g)[1][0] == "Milestones" and "None yet." in chapter(g)[1], chapter(g)
    g.lua.execute("IsMounted = function() return true end")
    g.event("PLAYER_MOUNT_DISPLAY_CHANGED")
    for i, level in enumerate((20, 21)):
        g.stub.now = now + 86400 * (i + 1)
        g.stub.level = level
        g.event("PLAYER_LEVEL_UP", level)
    g.stub.now = now + 86400 * 5
    g.event("PLAYER_DEAD")
    g.stub.now = now + 86400 * 6
    g.event("PLAYER_DEAD")
    g.event("PLAYER_MOUNT_DISPLAY_CHANGED")
    g.lua.execute("GetInstanceInfo = function() return 'Wailing Caverns', 'party' end")
    g.event("PLAYER_ENTERING_WORLD")
    g.ns.MilestonesOpen()
    lines = chapter(g)[1]
    words = [l.split(",")[0] for l in lines]
    assert words.pop(2) == "Next is level 30", lines
    assert set(words[2:]) == {"First Death", "Level 20", "First Ride", "First Steps In Kalimdor", "First Dungeon: Wailing Caverns"} and words[2] == "First Dungeon: Wailing Caverns", lines
    assert words[1] == "Noted since 21 September 2026", lines
    b = next(b for b in g.ns.ChapterState().right.lines.values() if b.shown and b.text.text == "First Death")
    b.scripts["OnClick"](b)
    g.frames(40)
    assert g.ns.CardState().name == "First Death"
    pictures(g)
    g.take("milestones", "List")
    assert chapter(g)[1][0] == "Milestones"
    assert not g.problems(), g.problems()


def c180():
    """the days reviewed: no hour told as 9.0, the sky's lines together, each page has its way back, what trades tickets is one line, a boss with one place says when you slew it"""
    g = World(level=60, at=(1, -450, -2650))
    here(g)
    calendar(g, (2026, 11, 30, 15), span("Darkmoon Faire", (2026, 11, 29), 7))
    g.ns.Kept().sun = g.lua.table(dawn=5.5, dusk=21.0)
    g.lua.execute("STUB.day = true GetGameTime = function() return 15, 0 end")
    g.ns.DaysOpen()
    g.frames(5)
    lines = g.here()[1]
    i = lines.index("The Sky")
    assert lines[i + 1] == "It is day  night falls in 6 hours" and lines[-1] == "World Bosses", lines
    title, lines = g.press("Darkmoon Faire")
    g.frames(40)
    lines = [plain(l.text) for l in g.ns.HereState().all.values()]
    assert not any("Tickets -" in l for l in lines) and any(re.match(r"And \d+ prizes for tickets", l) for l in lines), lines
    g.ns.Mine().rares = g.ns.Mine().rares or g.lua.table()
    g.lua.execute("UnitClassification = function() return 'worldboss' end UnitGUID = function(u) return u == 'target' and 'Creature-0-1-1-1-6109-0001' or nil end UnitIsTapDenied = function() return false end")
    g.event("PLAYER_TARGET_CHANGED")
    g.event("PLAYER_TARGET_DIED")
    g.ns.DaysOpen()
    g.frames(5)
    g.press("World Bosses")
    row = next(l for l in g.ns.HereState().all.values() if "Azuregos" in l.text)
    tip = [x for x in row.tip.values()]
    assert len(tip) == 1 and "slew" in tip[0].lower() or "slain" in tip[0].lower(), tip
    assert not g.problems(), g.problems()


def c181():
    """a second look: the views of every height and kind are drawn whole, with no fault told"""
    for name in ("zone", "townpage", "dungeon", "night"):
        g = globe_shot.Game(1920, 1080, globe_shot._before(globe_shot.SHOTS[name][0]))
        globe_shot.SHOTS[name][0](g)
        g.frames(5)
        assert not list(g.problems()), (name, list(g.problems()))


def c182():
    """a place's name keeps off every sign, its own too, and as many names are written as before"""
    for name, least in (("zone", 18), ("townpage", 20)):
        g = globe_shot.Game(1920, 1080, globe_shot._before(globe_shot.SHOTS[name][0]))
        globe_shot.SHOTS[name][0](g)
        g.frames(30)
        names = list(g.ns.TownsState().values())
        assert len(names) >= least, (name, len(names))
        for m in g.ns.Marks.Shown().values():
            if m.under or m.glow:
                continue
            half = m.shown / 2 - 1
            for n in names:
                across = min(m.sx + half, n.x + n.w) - max(m.sx - half, n.x - n.w)
                up = min(m.sy + half, n.y + n.h) - max(m.sy - half, n.y - n.h)
                assert across <= 0.5 or up <= 0.5, (name, n.name, m.name, across, up)
        assert not list(g.problems()), list(g.problems())


def c183():
    """nothing is written and no arrow stands under the scroll, the scale or a panel, at either text size"""
    for name in ("zone", "long", "here", "townpage"):
        g = globe_shot.Game(1920, 1080, globe_shot._before(globe_shot.SHOTS[name][0]))
        globe_shot.SHOTS[name][0](g)
        g.frames(40)
        over = []
        g.ns.EachOver(lambda l, r, b, t: over.append((l, r, b, t)))
        assert len(over) >= 2, (name, over)
        under = lambda l, r, b, t: [o for o in over if min(r, o[1]) - max(l, o[0]) > 1 and min(t, o[3]) - max(b, o[2]) > 1]
        for n in g.ns.TownsState().values():
            assert not under(n.x - n.w, n.x + n.w, n.y - n.h, n.y + n.h), (name, n.name, n.x, n.y, over)
        for l in g.ns.G.Labels().values():
            if l.kind == "zone" and l.shown:
                assert not under(l.x - l.wide, l.x + l.wide, l.y - l.high, l.y + l.high), (name, l.text)
        seen = 0
        for p in g.ns.NextState().pointers.values():
            if not p.IsShown(p):
                continue
            seen += 1
            assert not under(p.x - 12, p.x + 12, p.y - 12, p.y + 12), (name, p.name, p.x, p.y, over)
        assert not list(g.problems()), list(g.problems())


def c184():
    """the bar beside a long list is slender and quiet, wide and bright under the pointer, and as easy to hit as before"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    g.ns.HereToggle() if not g.ns.HereState().shown else None
    g.frames(40)
    rail = g.ns.HereState().panel.rail
    assert rail.IsShown(rail) and rail.piece.GetWidth(rail.piece) == 4 and rail.quiet
    assert rail.GetWidth(rail) >= 10
    rail.scripts["OnEnter"](rail)
    assert rail.piece.GetWidth(rail.piece) == 8 and not rail.quiet
    rail.scripts["OnLeave"](rail)
    assert rail.piece.GetWidth(rail.piece) == 4
    assert not g.problems(), g.problems()


def c185():
    """the next step's words stand clear of its area's outline, near its ring"""
    for name in ("zone", "group"):
        g = globe_shot.Game(1920, 1080, globe_shot._before(globe_shot.SHOTS[name][0]))
        globe_shot.SHOTS[name][0](g)
        g.frames(40)
        st = g.ns.NextState()
        l, r, b, t = [st.box[i] for i in (1, 2, 3, 4)]
        x, y = st.seen[1], st.seen[2]
        w, h = (r - l) / 2, (t - b) / 2
        before = g.ns.AreaLinesUnder(x - w, x + w, y - 20 - 2 * h, y - 20)      # (right under the ring, where they used to be)
        now = g.ns.AreaLinesUnder(l, r, b, t)
        assert before > 300 and now <= before / 3, (name, before, now)
        assert abs((l + r) / 2 - x) < 160 and abs((b + t) / 2 - y) < 100, (name, l, r, b, t, x, y)
        assert not list(g.problems()), list(g.problems())


def c186():
    """the ships' courses are quieter: under half of each way is ink (it was six tenths), each dash as plain as it was"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    dashes = [s for s in g.ns.Marks.State().strokes.values() if s[5] == "crossings"]
    assert len(dashes) > 20, len(dashes)
    ink = sum(math.dist((s[1], s[2]), (s[3], s[4])) for s in dashes)
    gaps = [math.dist((a[3], a[4]), (b[1], b[2])) for a, b in zip(dashes, dashes[1:])]
    gaps = sum(d for d in gaps if d < 40)
    assert ink / (ink + gaps) < 0.5, (ink, gaps)
    assert not g.problems(), g.problems()


def c187():
    """what kind of land a zone is, in its line of the search and in the tips of the zones for you; and a zone is found by it, those for your level first"""
    g = World(level=45, at=(1, -450, -2650))
    here(g)
    lines = g.find("desert", 60)
    assert [l.split("  ")[0] for l in lines[:2]] == ["Badlands", "Tanaris"] or {l.split("  ")[0] for l in lines[:2]} == {"Badlands", "Tanaris"}, lines
    assert any(l.startswith("Silithus  Zone, sand desert") for l in lines) and any(l.startswith("Durotar  Zone, red desert") for l in lines), lines
    lines = g.find("snow", 60)
    assert {"Winterspring", "Dun Morogh", "Alterac Mountains"} <= {l.split("  ")[0] for l in lines}, lines
    assert any(l.startswith("The Barrens  Zone, dry savanna") for l in g.find("the barrens", 60))
    # every zone that has levels has its land
    for m, data in g.ns.ZONES.items():
        for z in data.zones.values():
            if g.ns.ZoneLevels(z) and g.ns.ZoneLevels(z)[0] if isinstance(g.ns.ZoneLevels(z), tuple) else g.ns.ZoneLevels(z):
                assert g.ns.LandKind(z) or z.id > 16000 or z.id == 408, (z.id, z.name)
    assert not g.problems(), g.problems()


def c188():
    """lines of the days have signs of their own, in the one hand of all signs: the sun or the moon, a cloud, a clock, a star"""
    g = World(level=60, at=(1, -450, -2650))
    here(g)
    g.lua.execute("STUB.day = true C_DateAndTime.GetSecondsUntilDailyReset = function() return 7200 end")
    g.ns.Kept().weather = g.lua.table()
    g.ns.Kept().weather[331] = g.lua.table(kind=1, much=0.9, at=g.stub.time - 320)
    g.ns.DaysOpen()
    g.frames(5)
    sign = lambda what: next(l.icon for l in g.ns.HereState().all.values() if what in l.text)
    assert (sign("It is day"), sign("Ashenvale"), sign("Daily Quests")) == ("sun", "cloud", "clock")
    g.lua.execute("STUB.day = false")
    g.ns.DaysOpen()
    g.frames(5)
    assert sign("It is night") == "moon"
    g.event("PLAYER_LEVEL_UP", 60)
    pictures(g)
    assert not g.problems(), g.problems()


def c189():
    """the lists are set like a book's: a faint line leads from a line's words to what stands far at its right, none where they are close, nor at a heading"""
    g = World(level=60, at=(1, -450, -2650))
    here(g)
    calendar(g, (2026, 11, 30, 15), span("Darkmoon Faire", (2026, 11, 29), 7))
    g.ns.DaysOpen()
    g.frames(5)
    g.press("Darkmoon Faire")
    g.frames(40)
    st = g.ns.HereState()
    led = {plain(l.text): bool(l.row.lead.IsShown(l.row.lead)) for l in st.lines.values()}
    assert led["Held in Mulgore"] and not led["Its Quests"] and not led["5 more days"], led
    longest = max(st.lines.values(), key=lambda l: l.row.full)
    assert not longest.row.lead.IsShown(longest.row.lead), plain(longest.text)
    assert not g.problems(), g.problems()


def c190():
    """the looks as one thing: a list that is open when the text is made larger or bolder is laid anew at once, no words over others at any size"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    if not g.ns.HereState().shown:
        g.ns.HereToggle()
    g.frames(40)
    def clear(what):
        for l in g.ns.HereState().lines.values():
            row = l.row
            if l.far:
                gap = row.far.GetLeft(row.far) - row.text.GetRight(row.text)
                assert gap >= 4, (what, plain(l.text), l.far, gap)
    clear("100")
    for size in (125, 150, 80, 100):
        g.set("globeTextSize", size)
        g.frames(2)
        clear(size)
    g.set("globeBold", True)
    g.frames(2)
    clear("bold")
    over = []
    g.ns.EachOver(lambda l, r, b, t: over.append((l, r, b, t)))
    for l in g.ns.G.Labels().values():
        if l.kind == "zone" and l.shown:
            assert not any(min(l.x + l.wide, o[1]) - max(l.x - l.wide, o[0]) > 1 and min(l.y + l.high, o[3]) - max(l.y - l.high, o[2]) > 1 for o in over), l.text
    assert not g.problems(), g.problems()


def c191():
    """all pages: one line in Go To lists every list the globe has, by what it is about; each opens; one with nothing to say now is not there; none is without a group"""
    g = World(level=60, at=(1, -450, -2650))
    here(g)
    w = g.menu("goto")
    w["All Pages"].click()
    g.frames(5)
    st = g.ns.HereState()
    assert st.title == "All Pages"
    names = [l.text for l in st.all.values()]
    assert {"Quests To Pick Up", "Today In The World", "Milestones", "World Bosses", "Who Sells It", "Graveyards"} <= set(names), names
    assert "More" not in names and "Meet In The Middle" not in names, names
    for l in list(st.all.values()):
        if l.click:
            l.click()
            g.frames(8)
            assert booked(g) or g.ns.HereState().shown and g.ns.HereState().title != "All Pages" and not g.problems(), (l.text, g.ns.HereState().title, g.problems())
    g.lua.execute("STUB.group.party1 = { name = 'Anna', map = 1, x = 1600, y = -4400 }")
    g.event("GROUP_ROSTER_UPDATE")
    g.ns.PagesOpen()
    g.frames(5)
    assert "Meet In The Middle" in [l.text for l in g.ns.HereState().all.values()]
    assert not g.problems(), g.problems()


def c192():
    """the first minute again: one who had the globe before is told once that it can do more, and finds What Is New first at the foot of Tools until it is opened; a newcomer gets How To Use The Globe with a word on finding things, and no news"""
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    g.ns.Toggle(False)
    g.frames(3)
    g.ns.Kept().news = "1.17"            # (one who read the news of the version before)
    g.ns.Toggle(True)
    g.frames(5)
    assert "What Is New" in g.ns.SayState().words, g.ns.SayState().words
    tools = g.menu("tools")
    assert "What Is New" in tools
    tools["What Is New"].click()
    g.frames(5)
    st = g.ns.HereState()
    assert st.title == "What Is New" and 5 <= len(st.all) <= 8, [l.text for l in st.all.values()]
    for l in list(st.all.values()):
        if l.click:
            g.ns.NewsOpen()
            l.click()
            g.frames(5)
            assert not g.problems(), (l.text, g.problems())
    assert "What Is New" not in g.menu("tools") and g.ns.Kept().news == g.ns.NewsOf
    # said no second time
    said = len(g.stub.messages) if g.stub.messages else 0
    g.ns.Toggle(False)
    g.ns.Toggle(True)
    g.frames(5)
    assert (len(g.stub.messages) if g.stub.messages else 0) == said
    # a newcomer
    g = globe_shot.Game()
    g.open(first=True)
    g.frames(10)
    assert g.ns.WelcomeState().shown and g.ns.Kept().news == g.ns.NewsOf and not (g.ns.SayState().words or "").count("What Is New")
    assert "Go To finds any place" in g.ns.WelcomeState().panel.more.GetText(g.ns.WelcomeState().panel.more)
    assert not list(g.problems()), list(g.problems())


def c193():
    """everything new by gamepad and by keys: each of All Pages opens with its first line of use lit, and Back leads to All Pages again with the line lit that was pressed; a page opened from a page leads back step by step; out of What Is Here as well"""
    for hands in ("pad", "keys"):
        g = World(level=60, at=(1, -450, -2650))
        here(g)
        ns = g.ns
        go, back, down = (("PAD1", "PAD2", "PADDDOWN") if hands == "pad" else ("ENTER", "BACKSPACE", "DOWN"))
        def press(b, n=5):
            (g.pad if hands == "pad" else g.key)(b)
            g.frames(n)
        line = lambda: plain(ns.HereLine().text) if ns.HereLine() else None
        def to(words):
            for _ in range(60):
                if line() and words in line():
                    return
                press(down, 2)
            raise AssertionError((hands, words, "not reached", ns.HereState().title))
        if hands == "keys":
            g.key("LEFT")
        press("PADDDOWN" if hands == "pad" else "SPACE")
        to("Go To")
        press(go)
        to("All Pages")
        press(go)
        names = [l.text for l in ns.HereState().all.values() if l.click]
        for name in names:
            assert ns.HereState().title == "All Pages", (hands, name, ns.HereState().title)
            to(name)
            press(go, 8)
            g.settle()
            if ns.GlobeCovered():             # (a chapter of the book: back shuts it)
                assert ns.ChapterState().key != "quests" and ns.QuestBackSays(), (hands, name)
                for _ in range(3):
                    if ns.GlobeCovered():
                        press(back, 40)
                assert not ns.GlobeCovered(), (hands, name)
                g.frames(5)
                continue
            title = ns.HereState().title
            assert title != "All Pages" and line(), (hands, name, title)
            clicks = [l for l in ns.HereState().all.values() if l.click]
            assert len(clicks) == 1 or not line().startswith("Back To"), (hands, name, line())
            assert ns.BackSays() == "Go back", ns.BackSays()
            for _ in range(3):
                press(back)
                if ns.HereState().title == "All Pages":
                    break
            assert ns.HereState().title == "All Pages" and not g.problems(), (hands, name, title, ns.HereState().title, g.problems())
        # three deep, and back
        to("Who Lives Here")
        press(go, 8)
        to("Where To Fight")
        press(go, 8)
        press(back)
        assert ns.HereState().title.startswith("Who Lives In") and "Where To Fight" in line(), (ns.HereState().title, line())
        press(back)
        assert "Who Lives Here" == line(), line()
        press(back)
        assert line() is None and ns.HereState().shown
        # out of What Is Here
        ns.HereShow(None)
        ns.Kept().here = True
        ns.HereLight(True)
        g.frames(5)
        to("Who Lives Here")
        press(go, 8)
        press(back)
        assert ns.HereShowing() is None and "Who Lives Here" in line(), (hands, line())
        assert not g.problems(), g.problems()


def c194():
    """everything new read aloud: stepped through from top to bottom, each page is spoken whole, its headings and the lines that only tell something too, in plain words; stepping back up they are not said again"""
    import globe_hands
    g = World(level=60, at=(1, -450, -2650))
    here(g)
    ns = g.ns
    g.lua.execute(globe_hands.VOICE)
    g.lua.execute("STUB.tts = true STUB.voices = { { voiceID = 3 } }")
    def sayall():
        while ns.AloudState().speaking:
            g.stub.Fire("VOICE_CHAT_TTS_PLAYBACK_FINISHED", g.stub.utter)
    ns.Toggle(False)
    ns.Toggle(True)
    g.frames(80)
    ns.Kept().aloud = True
    flat = lambda t: re.sub(r"[^a-z0-9]+", " ", t.lower())
    line = lambda: ns.HereLine()
    def page(name, show):
        ns.HereShow(None)
        g.frames(3)
        g.pad("PADDUP")
        ns.HereShow(None)
        n = len(g.stub.spoken)
        show()
        g.settle()
        g.frames(36)
        if booked(g):
            return None
        sayall()
        want = [(l.text, l.far) for l in ns.HereState().all.values()][:40]
        was = None
        for _ in range(45):
            if line() and was == ns.HereSel():
                break
            was = ns.HereSel()
            g.pad("PADDDOWN")
            g.frames(36)
            sayall()
            if ns.HereSel() and was and ns.HereSel() < was:
                break
        said = flat(" ".join(list(g.stub.spoken.values())[n:]))
        assert "|" not in said and "nil" not in said.split(), said
        for text, far in want:
            words = flat(re.sub(r"\[(\d+)\]", r"level \1", re.sub(r"(\d)-(\d)", r"\1 to \2", re.sub(r"(\d),(\d{3})", r"\1\2", re.sub(r"(\d+)\s*/\s*(\d+)", r"\1 of \2", plain(text)))))).strip()
            assert words in said, (name, words, said[:1500])
        return said
    ns.PagesOpen()
    g.frames(5)
    for name, show in [(l.text, l.click) for l in ns.HereState().all.values() if l.click]:
        page(name, show)
    ns.PagesOpen()
    assert not g.problems(), g.problems()


OPS_TOO = r"""
function STUB.Ops(run)                 -- thousands of the machine's steps, those within a coroutine too
    local n = 0
    local function hook() n = n + 1 end
    local resume = coroutine.resume
    coroutine.resume = function(co, ...) debug.sethook(co, hook, '', 100) return resume(co, ...) end
    debug.sethook(hook, '', 100)
    run()
    debug.sethook()
    coroutine.resume = resume
    return n / 10
end
"""


def c195():
    """lighter: which house a vendor stands in is asked of the houses near only, with the same answer as of all; a search by letters has no frame that costs more than three drawings; what the globe itself keeps is little"""
    g = World(level=60, at=(1, -450, -2650))
    here(g)
    ns = g.ns
    g.lua.execute(OPS_TOO)
    # the grid against all of them, at the houses of a continent and beside them
    off = g.lua.eval("""function(ns)
        local mp, n, bad = ns.InsideMapOf(0), 0, 0
        for index = 1, #mp.list, 7 do
            local one = mp.list[index]
            for _, by in ipairs({ 0, 11, 35 }) do
                local north, west, slack = one.mn + by, one.mw - by / 2, by == 35 and 12 or 2
                local got = select(2, ns.InsideRoomAt(mp, north, west, slack))
                local grid = mp.grid
                local all = {}
                for i = 1, #mp.list do all[i] = i end
                mp.grid = setmetatable({}, { __index = function() return all end })
                local want = select(2, ns.InsideRoomAt(mp, north, west, slack))
                mp.grid = grid
                n = n + 1
                if got ~= want then bad = bad + 1 end
            end
            if n > 300 then break end
        end
        return n * 1000 + bad
    end""")(ns)
    assert off > 100000 and off % 1000 == 0, off
    ns.Base.QuestDB.Get("Item", 117, "name")          # (QuestieDB lays out its items when the first is asked for: its own work, once)
    ns.FindAPlace()
    box = ns.FindBox()
    drawing = g.stub.Ops(lambda: (ns.G.Changed(), g.frames(1)))
    for typed in ("def", "defias"):
        box.edit.SetText(box.edit, typed)
        box.List()
        worst = max(g.stub.Ops(lambda: g.frames(1)) for _ in range(50))
        assert worst < 3 * drawing, (typed, worst, drawing)
    assert not g.problems(), g.problems()


def c196():
    """slow machines: no page that is opened costs a frame more than three drawings: who sells it, what grows here, the quests of your class and who teaches a trade are read a part at a time, and say so until they are there; closed in the middle of it the globe goes on when it is open again; an error within ends that one and not the next"""
    g = World(level=60, at=(1, -450, -2650))
    here(g)
    ns = g.ns
    g.frames(40)
    g.lua.execute(OPS_TOO)
    ns.Base.QuestDB.Get("Item", 117, "name")
    drawing = g.stub.Ops(lambda: (ns.G.Changed(), g.frames(1)))
    pages = {p.name: p.Open for p in ns.FindPages().values()}
    told = 0
    for name, Open in pages.items():
        ns.HereShow(None)
        g.frames(3)
        costs = [g.stub.Ops(Open)]
        waits = False
        for _ in range(70):
            costs.append(g.stub.Ops(lambda: g.frames(1)))
            waits = waits or not ns.GlobeCovered() and "..." in " ".join(l.text for l in ns.HereState().all.values())
        assert max(costs) < 3 * drawing, (name, [round(c) for c in costs], drawing)
        if booked(g):
            continue
        told += waits
        assert not [l.text for l in ns.HereState().all.values() if "..." in l.text], (name, g.whole())
    assert told >= 2 and ns.SlowlyLeft()[0] == 0, told
    # closed and opened again
    g.lua.execute("DONE = {}")
    g.lua.eval("function(ns) ns.Slowly(function() for i = 1, 5000 do ns.Breathe() DONE.n = i end end, function() DONE.all = true end) ns.Slowly(function() error('a fault') end) ns.Slowly(function() DONE.last = true end) end")(ns)
    g.frames(2)
    done = g.lua.globals().DONE
    at = done.n
    assert 0 < at < 5000
    ns.Toggle(False)
    g.frames(10)
    assert done.n == at
    ns.Toggle(True)
    g.frames(12)
    assert done.n == 5000 and done.all and done.last
    assert "a fault" in str(g.problems())


def c197():
    """when it is not there: without QuestieDB, without Routes, and without either, every page that is offered opens with something to say, and by gamepad leads back; All Pages and a search that finds nothing say what QuestieDB would add; with it they do not"""
    for real in (True, False):
        for routes in (True, False):
            what = ("QuestieDB" if real else "no QuestieDB", "Routes" if routes else "no Routes")
            g = World(level=16, at=(1, -450, -2650), real=real, before="" if real else "GetLibQuestieDB = function() return nil, 'no' end")
            here(g)
            ns = g.ns
            if not routes:
                g.lua.execute("PatchwerkForever.Trails.Has = function() return false end STUB.trailList = {} PatchwerkForever.Following:Set(nil) PatchwerkForever.Trails:Changed()")
            assert bool(ns.LoreKnown()) == real
            g.frames(60)
            ns.PagesOpen()
            g.frames(5)
            lines = g.whole()
            assert ("With QuestieDB installed there are many more." in lines) == (not real), (what, lines)
            pages = [(l.text, l.click) for l in ns.HereState().all.values() if l.click]
            assert len(pages) >= (15 if real else 5), (what, len(pages))
            for name, click in pages:
                ns.HereShow(None)
                g.frames(2)
                click()
                g.frames(70 if real else 12)
                if booked(g):
                    continue
                got = g.whole()
                assert got and all(l.strip() and "nil" not in l.split() for l in got), (what, name, got)
                assert not g.problems(), (what, name, g.problems())
            # the way to somewhere, a card, and where the names end
            city = ns.PlaceNamed("Orgrimmar") if ns.PlaceNamed else None
            g.find("xyzzyx")
            box = ns.FindBox()
            said = [plain(r.text.GetText(r.text) or "") for r in box.rows.values() if r.IsShown(r)]
            assert said == (["Nothing by that name."] if real else ["No place by that name. With QuestieDB: creatures and items too."]), (what, said)
            g.find("ratchet")
            assert box.list[1].name == "Ratchet" and box.note is None, what
            box.Go()
            g.frames(60)
            assert ns.CardState().name == "Ratchet" and not g.problems(), (what, g.problems())


def c198():
    """what three readers found in the run's own code, each as it went wrong: needs without QuestieDB, the wait for a ship, a ghost's way, a trainer in another language, the open sea, candles, days long ago, rain under a roof, the first great one; quests of trades you have not learned, zones that could not be finished, what was found last time, the nearest as you walk, who is around you, items of others, a town's list, the end of a chain, pages gone round in"""
    # without QuestieDB: worn and full out in the wild, with a smith and a merchant met
    g = World(level=16, at=(1, 300, -3900), real=False, before=NEED + "\nLibQuestieDB=nil GetLibQuestieDB=nil")
    here(g)
    g.lua.eval("function(ns) ns.Kept().met = { [1] = { { trade = 'Blacksmith', name = 'Uthok', x = -450, y = -2650 }, { trade = 'General Goods', name = 'Barg', x = 280, y = -3800 } } } end")(g.ns)
    assert len([l for l in needs(g, wear={5: 10}, free=0) if "worn" in l or "full" in l]) == 2 and not g.problems(), g.problems()
    # the sea is no town; the open land of a zone neither; a city is
    for at, town in (((1, -5350, -5350), False), ((1, -1200, -2900), False), ((1, 1650, -4400), True)):
        g = World(level=16, at=at, before=NEED)
        here(g)
        said = g.lua.eval("function(ns) local _, town = ns.Needs() return town end")(g.ns)
        assert (said is not None) == town, (at, said)
    # a ship: what is said is what its round comes to, however long ago it was seen to leave
    g = World(level=16, at=(1, -1000, -3800))
    here(g)
    ships = g.lua.eval("""function(ns) local out = {} for _, c in ipairs(ns.Crossings()) do if c.kind ~= 'tram' then for _, ago in ipairs({ 10, 300, 700, 1000 }) do
        ns.Kept().departures = { as = 2, [tostring(c.id) .. ':' .. c.kind] = GetServerTime() - ago }
        local leaves, sure = ns.Sails(c, c.rides[1].from)
        out[#out + 1] = { (-ago) % (2 * c.wait), leaves, sure } end end end return out end""")(g.ns)
    assert len(ships) >= 8 and all(s[3] and abs(s[1] - s[2]) < 1.5 for s in ships.values()), [tuple(s.values()) for s in ships.values()]
    # a ghost runs, whatever its hearthstone says
    g = World(level=16, at=(1, -560, -2590), before="UnitIsGhost = function() return STUB.ghost or false end")
    here(g)
    g.ns.Mine().rides = 1.6
    g.lua.execute("C_Container.GetItemCooldown = function() return 0, 0 end GetBindLocation = function() return 'Ratchet' end STUB.dead = true STUB.ghost = true STUB.corpse = { ui = 1414, x = -1100, y = -3700 } STUB.release = { ui = 1414, x = -560, y = -2590 }")
    g.event("PLAYER_DEAD")
    g.event("PLAYER_ALIVE")
    g.frames(60)
    kinds, secs = g.lua.eval("function(ns) local way = ns.Way(ns.Next()) return #way.steps .. way.steps[1].kind, way.secs end")(g.ns)
    assert kinds == "1walk" and abs(secs - (540 ** 2 + 1110 ** 2) ** 0.5 / 8.75) < 2, (kinds, secs)
    # a trainer in German: asked as QuestieDB has it in English, and looked for as it is called there
    g = World(level=18, at=(1, -450, -2650), before=TEACH + NEED)
    here(g)
    g.lua.eval("function(ns) local db = ns.Base.QuestDB local get = db.Get db.Get = function(kind, id, field) local v = get(kind, id, field) if field == 'subName' and v == 'Warrior Trainer' then return 'Kriegerlehrer' end return v end end")(g.ns)
    g.event("PLAYER_LEVEL_UP", 18)
    assert any(l.startswith("Your trainer may have something new") and "yards" in l for l in needs(g)), needs(g)
    g.lua.execute("TEACHES = { { 'Cleave', 'used', 16 }, { 'Slam', 'unavailable', 20 } } local was = UnitGUID UnitGUID = function(u) if u == 'npc' then return 'Creature-0-1-1-1-3153-0000' end return was(u) end")
    g.event("TRAINER_SHOW")
    assert not [l for l in needs(g) if "trainer" in l], needs(g)
    # a priest's candles: nothing of the old once the better are in use
    g = World(level=58, at=(1, -450, -2650), klass=("Priest", "PRIEST", 5), before=NEED + "HAVE = { [17028] = 3 } C_Item.GetItemCount = function(id) return HAVE[id] or 0 end")
    here(g)
    g.ns.Mine().had = g.lua.eval("{ [17028] = true }")
    g.lua.execute("HAVE = { [17029] = 20 }")
    assert not [l for l in needs(g) if "Candle" in l], needs(g)
    # days: by the weekday this week only; rain under a roof teaches nothing; the first raid boss is no rare one
    g = World(level=60, at=(1, -450, -2650), before="UnitClassification = function() return 'worldboss' end UnitIsTapDenied = function() return false end")
    here(g)
    g.lua.execute("time = function() return STUB.now end date = function(how, t) return os.date('!' .. how, t) end")
    g.ns.Mine().days = None
    for day in (0, 7, 14, 21):
        g.stub.now = 1_790_000_000 + 86400 * day
        g.stub.player.x -= 200
        g.frames(200)
    g.stub.now += 86400 * 2
    g.take("your last days", "List")
    days = chapter(g)[0]
    assert days[0].startswith("Monday") and len([d for d in days if d.startswith("Monday")]) == 1 and any(re.match(r"\d+ \w+  ", d) for d in days[1:]), days
    for wet, late, roof in ((0, 0, False), (1, 300, False), (0, 7200, True), (0, 0, False)):
        g.stub.indoors = roof
        g.lua.execute("STUB.weather = { type = %d, intensity = 0.5 }" % wet)
        g.event("WEATHER_CHANGED")
        g.frames(2)
        g.lua.execute("STUB.time = STUB.time + %d" % late)
    assert not g.ns.Kept().lasts or not g.ns.Kept().lasts[1], dict(g.ns.Kept().lasts[1])
    g.lua.execute("local o = UnitGUID UnitGUID = function(u) if u == 'target' then return 'Creature-0-1-409-1-11502-0000' end return o(u) end local n = UnitName UnitName = function(u) if u == 'target' then return 'Ragnaros' end return n(u) end")
    g.event("PLAYER_TARGET_DIED")
    firsts = g.ns.Mine().firsts
    assert firsts.great.words == "First Great One Slain: Ragnaros" and not firsts.rare
    assert not g.problems(), g.problems()

    # quests: nothing now that asks for a trade not learned; with the trade, by its skill
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    reading(g, 90)
    ns = g.ns
    asks = g.lua.eval("""function(ns) local n, later, db = 0, {}, ns.Base.QuestDB for _, one in ipairs(ns.QuestsAll()) do
        local skill = db.Get('Quest', one.id, 'requiredSkill')
        if skill or db.Get('Quest', one.id, 'requiredMinRep') then if one.now then n = n + 1 else later[#later + 1] = ns.QuestAsks(one.id) or '' end end end return n, table.concat(later, '; ') end""")
    assert asks(ns)[0] == 0 and "Herbalism" not in asks(ns)[1], asks(ns)
    trades(g, 10, 1)
    g.event("SKILL_LINES_CHANGED")
    g.frames(10)
    trades(g, 10, 2)
    g.event("SKILL_LINES_CHANGED")
    reading(g, 120)
    assert asks(ns)[0] >= 1 or "Herbalism" in asks(ns)[1], asks(ns)
    # every chain: how many, and its one end where it has one
    wrong = g.lua.eval("""function(ns) local bad = {} for _, id in ipairs(ns.Base.QuestDB.Ids('Quest')) do if ns.QuestForMe(id) then
        local n, last = ns.QuestChain(id)
        local seen, q, count, ends, k = { [id] = true }, { id }, 0, 0, nil
        while #q > 0 do local c = table.remove(q) local nx = ns.QuestNext(c) if #nx == 0 and c ~= id then ends, k = ends + 1, c end
            for _, t in ipairs(nx) do if not seen[t] then seen[t], count, q[#q + 1] = true, count + 1, t end end end
        if n ~= count or last ~= (ends == 1 and k or nil) then bad[#bad + 1] = id end end end return #bad, table.concat(bad, ' ') end""")(ns)
    assert wrong[0] == 0, wrong
    # a zone can be finished: all done but what another has closed
    g.lua.eval("""function(ns) local db = ns.Base.QuestDB DONE = {} for _, id in ipairs(db.Ids('Quest')) do local closed = false
        for _, o in ipairs(db.Get('Quest', id, 'exclusiveTo') or {}) do closed = closed or DONE[o] end if not closed then DONE[id] = true end end
        local was = C_QuestLog.IsQuestFlaggedCompleted KEEP = was C_QuestLog.IsQuestFlaggedCompleted = function(id) return DONE[id] or false end end""")(ns)
    g.event("QUEST_TURNED_IN", 1, 0, 0)
    g.frames(250)
    left = g.lua.eval("function(ns) local _, count = ns.QuestsOf(ns.ZoneMeant()) return count.all - count.done, count.all end")(ns)
    assert left[0] == 0 and left[1] > 50, left
    g.lua.execute("DONE = {}")
    # a town's list: what is handed in goes from it
    g.event("QUEST_TURNED_IN", 1, 0, 0)
    g.frames(250)
    ns.HubsOpen()
    g.frames(5)
    row = next(l for l in ns.HereState().all.values() if l.click and (l.does or "").startswith("show it"))
    row.click()
    g.frames(6)
    title, _ = g.here()
    assert title.startswith("Quests From "), title
    first = next(l for l in ns.HereState().all.values() if l.icon == "bang").key
    g.lua.globals().DONE[first] = True
    g.event("QUEST_TURNED_IN", first, 0, 0)
    g.frames(250)
    assert g.here()[0] == title and not [l for l in ns.HereState().all.values() if l.key == first], g.whole()

    # found last time: how far is told anew; a thing gone to from its page keeps its page; the nearest goes with you
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    ns = g.ns
    g.take("gamon", "Creature")
    g.take("copper vein", "Object")
    g.press("The Nearest")
    assert ns.Mine().found[1].name == "Copper Vein" and ns.Mine().found[1].lore
    assert not [one.name for one in ns.Mine().found.values() if one.filled]
    near = lambda: [(m.mark.p[1], m.mark.p[2]) for m in ns.Marks.State().marks.values() if m.mark.what == "The Nearest"]
    g.take("copper vein", "Object")
    g.press("Show Them All")
    g.frames(10)
    was = near()
    far = next(r for r in g.find("") if r.startswith("Gamon"))
    ns.FindBox().Hide(ns.FindBox())
    g.stub.player.x, g.stub.player.y = 1300, -4400
    g.ns.G.GlideTo(g.ns.Marks.Where(1, 1300, -4400), 6000)
    g.frames(300)
    now = near()
    spot = g.lua.eval("function(ns) local s = ns.LoreNearest('Object', ns.Mine().found[1].lore.ids) local p = ns.Marks.Where(s[1], s[2], s[3]) return p[1], p[2] end")(ns)
    assert len(was) == len(now) == 1 and was != now and max(abs(a - b) for a, b in zip(now[0], spot)) < 1e-4, (was, now, spot)
    g.lua.execute("local was = GetTime GetTime = function() return was() - 100 end")
    assert next(r for r in g.find("") if r.startswith("Gamon")) != far
    ns.FindBox().Hide(ns.FindBox())
    # an item only others are given says so
    ns.LoreOpen("Item", g.lua.eval("{ 60 }"), "Layered Tunic", None, True)
    g.frames(5)
    assert g.whole()[-1] == "Only from quests that are not for you.", g.whole()
    # pages gone round in: one way back, not ever more
    for name, id in (("A", 1731), ("B", 1732), ("A", 1731)):
        ns.LoreOpen("Object", g.lua.eval("{ %d }" % id), name)
        g.frames(5)
    assert [l for l in g.whole() if l.startswith("Back To")] == ["Back To Layered Tunic"], g.whole()
    # around you: some thirty yards on it is told anew
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    g.frames(60)
    g.press("Around You")
    was = g.whole()
    g.stub.player.x, g.stub.player.y = -1000, -2500
    g.frames(200)
    assert g.whole() != was, was
    assert not g.problems(), g.problems()


def c199():
    """as a player would: what is looked up is shown with the land round it and you in it, Show Them All goes out to the zone, the card lies clear of the page it came with in the large picture and in a small window, a day's way is in view, the next place's words are not written over others; and what Find A Place leaves out"""
    def clear(g, what):
        """The card covers neither its place nor a panel."""
        g.frames(3)
        got = g.lua.eval("""function(ns) local c = ns.CardState().frame or ns.CardState().card local _, view, canvas = ns.G.Frames()
            if not (c and c:IsShown()) then return nil end
            local l, r, b, t, mx, my = c:GetLeft(), c:GetRight(), c:GetBottom(), c:GetTop(), canvas:GetCenter()
            local over = 0
            ns.EachOver(function(pl, pr, pb, pt) pl, pr, pb, pt = pl + mx, pr + mx, pb + my, pt + my
                over = over + math.max(0, math.min(r, pr) - math.max(l, pl)) * math.max(0, math.min(t, pt) - math.max(b, pb)) end)
            return over, view:GetLeft() - l, r - view:GetRight() end""")(g.ns)
        assert got and got[0] < 1 and got[1] <= 0 and got[2] <= 0, (what, got)
    def yards(g):
        """How many yards from the picture's middle to its nearer edge."""
        w, h = g.ns.G.Size()
        return min(w, h) / 2 / g.ns.Marks.PointsAYard(g.ns.G.look.r)
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    ns = g.ns
    for name, kind in (("copper vein", "Object"), ("savannah prowler", "Creature"), ("gamon", "Creature")):
        g.take(name, kind)
        g.frames(200)
        clear(g, name)
        assert yards(g) > (400 if name != "gamon" else 100), (name, yards(g))
        if name != "gamon":
            x, y, z = ns.G.Seen(ns.G.MyPlace()[1], ns.G.look.r, 0)
            w, h = ns.G.Size()
            assert abs(x) < w / 2 and abs(y) < h / 2, (name, x, y)
    g.take("copper vein", "Object")
    g.press("Show Them All")
    g.frames(200)
    seen = [m for m in ns.Marks.State().marks.values() if m.source == "lore" and m.shown]
    assert len(seen) > 15 or yards(g) > 1500, (len(seen), yards(g))
    # the days: the way is in the picture
    g.ns.Mine().days = None
    for x, y in ((-450, -2650), (-900, -2700), (-1500, -2900), (-2000, -2500)):
        g.stub.player.x, g.stub.player.y = x, y
        g.frames(200)
    g.take("gamon", "Creature")
    g.take("your last days", "List")
    assert any(w.endswith("yards walked") for w in chapter(g)[1]), chapter(g)
    b = g.ns.ChapterState().right.buttons[1]
    b.scripts["OnClick"](b)
    g.frames(200)
    x, y, z = ns.G.Seen(ns.Marks.Where(1, -1200, -2700), ns.G.look.r, 0)
    assert abs(x) < ns.G.Size()[0] / 2 and abs(y) < ns.G.Size()[1] / 2 and (ns.CardState() is None or not ns.CardState().name), (x, y)
    # the names
    def found(text):
        out = g.find(text)
        ns.FindBox().Hide(ns.FindBox())
        return out
    assert not [l for l in found("herbs") if "AQWar" in l] and not [l for l in found("hogger") if "Super" in l]
    copper = found("copper")
    assert next(i for i, l in enumerate(copper) if l.startswith("Copper Ore")) < next((i for i, l in enumerate(copper) if "Collector" in l), 99), copper
    assert g.take("azuregos", "Creature")[1][0].endswith("more than one player can take on"), g.whole()
    assert not [l for l in found("lord kazzak") if "yards" in l]
    # the way begins at the flight master, and does not end with a few steps
    fly(g)
    g.find("ratchet to thunder bluff")
    ns.FindBox().Go()
    g.frames(10)
    steps = g.whole()
    assert any(l.startswith("Walk to the flight master at Ratchet") for l in steps) and not [l for l in steps if re.search(r"Walk.* [1-9] sec", l)], steps
    assert not g.problems(), g.problems()
    # a window
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    g.ns.GlobeFull(False)
    g.frames(30)
    for name, kind in (("copper vein", "Object"), ("savannah prowler", "Creature")):
        g.take(name, kind)
        g.frames(200)
        clear(g, "window " + name)
    g.set("globeTextSize", 150)
    g.take("savannah prowler", "Creature")
    g.frames(200)
    clear(g, "window, large text")
    assert not g.problems(), g.problems()


def c200():
    """the end: one sitting from login to logout, with everything of these hundred cycles used once and nothing going wrong; the version and the documents agree"""
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    text = lambda *p: open(os.path.join(root, *p), encoding="utf-8").read()
    addon = os.path.join("addons", "PatchwerkForever_Thread_Globe")
    version = re.search(r"## Version: ([\d.]+)", text(addon, "PatchwerkForever_Thread_Globe.toc")).group(1)
    log = text(addon, "CHANGELOG.md")
    newest = re.search(r"^## ([\d.]+)", log, re.M).group(1)
    assert version == newest, (version, newest)
    part = log[log.index("## " + newest):log.index("\n## ", log.index("## " + newest) + 4)]
    assert all(body.strip() for body in re.split(r"^### .*$", part, flags=re.M)[1:]), "a heading with nothing under it"
    run = text("GLOBE-CYCLES-4.md")
    for n in range(101, 201):
        assert len(re.findall(r"^\| %d \| done \|" % n, run, re.M)) == 1, (n, "not done")
    g = World(level=16, at=(1, -450, -2650))
    here(g)
    ns = g.ns
    for words, kind in (("savannah prowler", "Creature"), ("linen cloth", "Item"), ("copper vein", "Object")):
        g.take(words, kind)
        g.frames(40)
    g.press("Show Them All")
    g.frames(40)
    g.press("Show Them No Longer")
    for name, show in [(l.text, l.click) for l in (ns.PagesOpen(), g.frames(5), list(ns.HereState().all.values()))[2] if l.click]:
        show()
        g.frames(5)
        g.settle()
        assert booked(g) or ns.HereState().all and len(g.whole()) >= 1, (name, ns.HereState().title)
    p = g.stub.player
    for x, y in ((-500, -2700), (-700, -2750), (-900, -3000)):
        p.x, p.y = x, y
        g.frames(60)
    ns.GlobeFull(False)
    g.frames(20)
    ns.GlobeFull(True)
    g.frames(20)
    assert not g.problems(), g.problems()


def main(only=()):
    if not (REAL or INSTALLED):
        print("Globe (Thread), what is in the world: passed over, no checkout of QuestieDB (see globe_world.py).")
        return
    globe_hands.main(only, "globe_world", "what is in the world")


if __name__ == "__main__":
    main(sys.argv[1:])
