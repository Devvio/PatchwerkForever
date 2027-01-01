"""Globe (Thread) and what is in the world: the checks of cycles 101 to 200 (GLOBE-CYCLES-4.md).

    python lua_globe.py world             all of them, side by side (each has a session of its own)
    python lua_globe.py world 101 104     only those

They ask the real QuestieDB, in its set for Forever: a checkout of https://github.com/Questie/QuestieDB, found by
the environment's QUESTIEDB or at ../../questie/questiedb. It is not in this folder, and without it these checks
are passed over, with a word saying so. Its old global raises an error here when anything reads it.
"""
import json
import os
import re
import sys

import globe_hands
import globe_maps
import lua_globe
from globe_maps import Maps

HERE = os.path.dirname(os.path.abspath(__file__))
REAL = next((p for p in (os.environ.get("QUESTIEDB"), os.path.join(HERE, "../../questie/questiedb"), "/home/user/questie/questiedb")
             if p and os.path.exists(os.path.join(p, "QuestieDB.toc"))), None)

# its own stand-in for the game is put away again, so that ours stays; what it makes for others stays too
LOAD = r"""
local was = {}
for k, v in pairs(_G) do was[k] = v end
local client, metadata = dofile('emulator/client.lua'), dofile('emulator/metadata.lua')
client.install({ expansion = 'Forever', faction = STUB.faction or 'Horde' })
metadata.loadAddon('QuestieDB.toc', 'QuestieDB', '.', 'forever')
for k, v in pairs(was) do _G[k] = v end
SHOT = SHOT or {}
SHOT.asked = {}
local get = GetLibQuestieDB
GetLibQuestieDB = function(contract, who, ...)
    SHOT.asked[#SHOT.asked + 1] = tostring(contract) .. ' ' .. tostring(who)
    return get(contract, who, ...)
end
"""

# the levels of the zones, about as the game has them (made up where it is not known; what is checked does not hang on them)
LEVELS = {1411: (1, 10), 1412: (1, 10), 1413: (10, 25), 1416: (30, 40), 1417: (30, 40), 1418: (35, 45), 1419: (45, 55), 1420: (1, 10), 1421: (10, 20),
          1422: (51, 58), 1423: (53, 60), 1424: (20, 30), 1425: (40, 50), 1426: (1, 10), 1427: (43, 50), 1428: (50, 58), 1429: (1, 10), 1430: (55, 60),
          1431: (18, 30), 1432: (10, 20), 1433: (15, 25), 1434: (30, 45), 1435: (35, 45), 1436: (10, 20), 1437: (20, 30), 1438: (1, 10), 1439: (10, 20),
          1440: (18, 30), 1441: (25, 35), 1442: (15, 27), 1443: (30, 40), 1444: (40, 50), 1445: (35, 45), 1446: (40, 50), 1447: (45, 55), 1448: (48, 55),
          1449: (48, 55), 1451: (55, 60), 1452: (53, 60)}


def geography():
    """Every zone's map where the game has it (QuestieDB keeps the game's own bounds of them), as the game tells of it."""
    rows, names, kids, levels = [], [], {0: [], 1: []}, []
    for t in json.load(open(os.path.join(REAL, "data/Forever/conversion.json"), encoding="utf-8"))["geometry"]["transforms"]:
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

    def __init__(self, level=None, at=None, real=True, before="", **k):
        self.real, self.level, self.stands = real, level, at
        was = os.getcwd()
        os.chdir(REAL)
        try:
            super().__init__(before=before + (LOAD + geography() if real else ""), **k)
        finally:
            os.chdir(was)

    def database(self):
        if self.level:
            self.stub.level = self.level
        if self.stands:
            p = self.stub.player
            p.map, p.x, p.y = self.stands
        if self.real:
            self.lua.execute("LibQuestieDB = setmetatable({}, { __index = function(_, k) error('the old global of QuestieDB is read: ' .. tostring(k)) end })")

    def here(self):
        """What the stone panel has: its title and its lines."""
        s = self.ns.HereState()
        return s.title, [plain(l.text) + ("  " + plain(l.far) if l.far else "") for l in s.lines.values()] if s.shown else []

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


def c102():
    """any creature by its name: its levels, whether it is more than one can take, and the nearest of them; places still first"""
    g = World(level=16)
    got = g.find("hogger")
    assert got[0].startswith("Hogger  level 11 elite, in Elwynn Forest"), got
    got = g.find("plainstr")
    assert got[0].startswith("Plainstrider Menace  Your Quest") and any(re.match(r"Greater Plainstrider  level 11-12, \d+ yards", l) for l in got), got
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


def main(only=()):
    if not REAL:
        print("Globe (Thread), what is in the world: passed over, no checkout of QuestieDB (see globe_world.py).")
        return
    globe_hands.main(only, "globe_world", "what is in the world")


if __name__ == "__main__":
    main(sys.argv[1:])
