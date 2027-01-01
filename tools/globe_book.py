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


def c203():
    """one page at a time: in a small window the list, then the quest picked, each whole; back by its words, Back, and a right-click; keys and gamepad the same; two pages where there is room"""
    g = Book(full=False)
    s = g.s
    assert s.one and s.side == "list" and s.left.shown and not s.right.shown, "a small window has two narrow pages"
    assert s.size[1] > 0.8 * g.ns.GlobeState().w * 0.95 or s.size[2] > 0.9 * g.ns.GlobeState().h, "the page does not take the room there is"
    assert s.picked == 869, "nothing is picked"
    # down the list: it stays; a press opens the page
    g.ns.QuestStep("down")
    g.frames(40)
    assert g.s.side == "list" and g.s.picked != 869 and g.ns.QuestLit() == "Read it", (g.s.side, g.ns.QuestLit())
    picked = g.s.picked
    g.ns.QuestStep("press")
    g.frames(40)
    s = g.s
    assert s.side == "page" and s.detail == picked and s.right.shown and not s.left.shown and s.right.alpha == 1, (s.side, s.detail)
    assert s.title and s.back.shown and g.ns.BackSays(False) == "Back to the list", g.ns.BackSays(False)
    assert g.ns.GlobeBackOver() and g.s.side == "list" and g.s.open, "Back did not go to the list"
    g.frames(40)
    assert g.ns.BackSays(False) == "Close the book"
    g.click("The Zhevra")
    assert g.s.side == "page" and g.s.title == "The Zhevra"
    b = g.s.back
    b.scripts["OnClick"](b)
    g.frames(40)
    assert g.s.side == "list" and g.s.left.shown and g.s.left.alpha == 1
    g.ns.GlobeBackOver()
    g.frames(60)
    assert not g.s.shown, "Back on the list did not shut the book"
    # opened at a quest from the globe: its page, and Back shuts it
    g.ns.QuestDetails(855)
    g.frames(90)
    assert g.s.side == "page" and g.s.title == "Centaur Bracers" and g.ns.BackSays(False) == "Close the book", (g.s.side, g.ns.BackSays(False))
    g.ns.GlobeFull(True)
    g.frames(5)
    s = g.s
    assert not s.one and s.left.shown and s.right.shown and not s.back.shown and abs(s.size[1] / s.size[2] - 1.5) < 0.02, "full screen, the book is not open with both its pages"
    g.said()


def main(only=()):
    if not globe_world.REAL:
        print("Globe (Thread), the book: passed over, no checkout of QuestieDB (see globe_world.py).")
        return
    globe_hands.main(only, "globe_book", "the book")


if __name__ == "__main__":
    main(sys.argv[1:])
