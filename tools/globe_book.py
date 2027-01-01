"""Globe (Thread), the quest log and the journal: the checks of cycles 201 to 250 (GLOBE-CYCLES-5.md).

    python lua_globe.py book              all of them, side by side (each has a session of its own)
    python lua_globe.py book 201 204      only those

As those of what is in the world they ask the real QuestieDB (see globe_world.py), and are passed over without it.
"""
import json
import os
import re
import sys

import globe_hands
import globe_shot
import globe_world
from globe_world import World, plain

HERE = os.path.dirname(os.path.abspath(__file__))
ADDON = os.path.join(HERE, "..", "addons", "PatchwerkForever_Thread_Globe")

# The log of globe_shot.py says that every quest asks for a creature; the game says what each does ask for.
KINDS = """
for id, q in pairs(STUB.quests) do
    for _, o in ipairs(q.objectives or {}) do
        o.type = o.text:find(' slain') and 'monster' or o.text:find('^Find') and 'event' or 'item'
    end
end
"""


class Book(World):
    """A player with the book of quests open (full: the window as large as the screen)."""

    def __init__(self, full=True, text=None, level=16, at=(1, -450, -2650), before="", **k):
        super().__init__(level=level, at=at, before=before, **k)
        self.lua.execute(KINDS)
        self.ns.Base.QuestDB.Forget()
        self.stub.Fire("QUEST_LOG_UPDATE")
        if text:
            self.set("globeTextSize", text)
        self.ns.GlobeFull(full)
        self.frames(20)
        self.open()

    def open(self):
        self.ns.Set("globeQuestLog", True)
        self.frames(90)

    def shut(self):
        self.ns.Set("globeQuestLog", False)
        self.frames(60)

    @property
    def s(self):
        return self.ns.QuestLogState()

    def rows(self):
        """The list as written: (kind, words, the word at its right)."""
        return [(r.kind, plain(r.words), plain(r.right)) for r in self.s.rows.values()]

    def row(self, text):
        return next(r.frame for r in self.s.rows.values() if text in plain(r.words or "") or text in plain(r.text or ""))

    def click(self, text, button="LeftButton"):
        row = self.row(text)
        row.scripts["OnClick"](row, button)
        self.frames(40)


def rect(f):
    """Where a thing stands on the screen: left, bottom, right, top."""
    l, b = f.GetLeft(f), f.GetBottom(f)
    return None if l is None else (l, b, l + f.GetWidth(f), b + f.GetHeight(f))


def c201():
    """the book in four parts: no file near Lua's 200 names, and each part is there"""
    for f in ("Book", "BookMap", "BookPage", "QuestLog"):
        text = open(os.path.join(ADDON, f + ".lua"), encoding="utf-8").read()
        names = sum(len(m.split(",")) for m in re.findall(r"^local (?!function)([\w, ]+?) *(?:=|$)", text, re.M)) + len(re.findall(r"^local function", text, re.M))
        assert names < 150, (f, names)
    g = Book()
    assert g.s.open and g.s.title == "Raptor Thieves" and len(g.rows()) > 20, (g.s.title, len(g.rows()))
    assert len(g.ns.QuestAreaShapes(869)[1].areas) > 0, "the raptors of the quest are nowhere"
    g.shut()
    assert not g.s.shown
    g.said()


def c202():
    """clean edges: nothing of the magenta the pictures were drawn on is left in the book's, nor in the gold of its buttons; the torn corners of the paper are open"""
    import numpy as np
    from blp import read_blp
    for name in ("Journal/boards", "Journal/cover", "Journal/cover_in", "Journal/ribbon", "Journal/ring", "Journal/page_l", "Journal/page_r", "Table/tab"):
        a = read_blp(os.path.join(ADDON, "Art", *name.split("/")) + ".blp")
        a = np.asarray(a[0] if isinstance(a, (tuple, list)) else a).astype(int)
        purple = (np.minimum(a[..., 0], a[..., 2]) - a[..., 1] > 25) & (a[..., 3] > 16)
        assert purple.sum() < 12, (name, int(purple.sum()))
        if "page" in name:
            outer = a[:12, :12] if name.endswith("l") else a[:12, -12:]
            assert outer[..., 3].mean() < 40, (name, "the torn corner is filled")


def main(only=()):
    if not globe_world.REAL:
        print("Globe (Thread), the book: passed over, no checkout of QuestieDB (see globe_world.py).")
        return
    globe_hands.main(only, "globe_book", "the book")


if __name__ == "__main__":
    main(sys.argv[1:])
