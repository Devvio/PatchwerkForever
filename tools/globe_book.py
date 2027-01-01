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

THREE = """-- Disrupt the Attacks: three things asked, each done in places of its own
    STUB.QuestAt(871, 'Disrupt the Attacks', 1, -250, -3200)
    STUB.quests[871].level = 12
    STUB.quests[871].objectives = { { text = 'Razormane Water Seeker slain: 2/8', type = 'monster', finished = false },
        { text = 'Razormane Thornweaver slain: 0/8', type = 'monster', finished = false }, { text = 'Razormane Hunter slain: 3/3', type = 'monster', finished = true } }
    STUB.questOrder[#STUB.questOrder + 1] = 871"""

ODD = """-- the longest quest there could be, and one of which nothing at all is known
    STUB.QuestAt(6001, 'The Strength of Corruption and the Long Way Home Again', 1, -250, -3200)
    local long = STUB.quests[6001]
    long.level = 12
    long.objectives = {}
    for i, name in ipairs({ 'Corrupted Brain Stem of the Elder', 'Felslayer slain', 'Rift Spawn captured', 'Sealed Supply Crate', 'Word brought to Keeper Ordanus' }) do
        long.objectives[i] = { text = name .. ': ' .. i .. '/12', type = 'monster', finished = false }
    end
    STUB.QuestAt(6002, 'Errand', 1, -260, -3210)
    STUB.quests[6002].level = nil
    STUB.quests[6002].objectives = {}
    STUB.questOrder[#STUB.questOrder + 1] = 6001
    STUB.questOrder[#STUB.questOrder + 1] = 6002
    GetQuestLogQuestText = function(i)
        local id = C_QuestLog.GetSelectedQuest()
        if id == 6001 then return ('The roots of the old wood are black, and what drinks of them is no longer what it was. '):rep(9) .. '\\n\\n' .. ('Go, and tell nobody. '):rep(20), 'Bring all of it to the Moonglade, before the moon is full.' end
        return nil, nil
    end"""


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


    def three(self):
        """A quest more, that asks for three things; its page open."""
        self.lua.execute(THREE)
        self.ns.Base.QuestDB.Forget()
        self.stub.Fire("QUEST_LOG_UPDATE")
        self.frames(10)
        self.click("Disrupt the Attacks")

    def days(self):
        """Four days played, as the diary keeps them: the last of them today."""
        self.lua.execute("""STUB.now = 1790000000 time = function() return STUB.now end date = function(how, t) return os.date('!' .. how, t) end""")
        day = self.lua.eval("""function(mine, now)
            local D = 86400
            local function Way(x, y, n, dx, dy) local out = {} for i = 1, n do out[i] = { 1, x + i * dx, y + i * dy + 60 * math.sin(i) } end out[1][4] = true return out end
            local function Day(back, more)
                local one = { day = os.date('!%Y-%m-%d', now - back * D), t = now - back * D, zones = {}, quests = {}, levels = {}, deaths = 0, dungeons = {}, way = {}, stride = 120 }
                for k, v in pairs(more) do one[k] = v end
                return one
            end
            mine.days = {
                Day(9, { zones = { 14 }, quests = { 786, 790 }, levels = { 6, 7 }, way = Way(-600, -4300, 20, 30, 20) }),
                Day(2, { zones = { 17 }, deaths = 2, played = 1500, way = Way(-400, -2600, 6, -90, 30) }),
                Day(1, { zones = { 17, 14, 1637 }, quests = { 844, 870, 877 }, levels = { 16 }, deaths = 1, played = 12300, xp = 14820, money = 12345, dungeons = { 'Wailing Caverns' }, way = Way(-450, -2650, 40, -60, 35),
                    tale = { { now - D - 18000, 'zone', 17 }, { now - D - 17000, 'quest', 844, 1, -1050, -2290 }, { now - D - 16500, 'quest', 870 }, { now - D - 16000, 'level', 16, 1, -1650, -1950 }, { now - D - 15000, 'zone', 14 }, { now - D - 14900, 'zone', 1637 },
                        { now - D + 9000, 'zone', 17 }, { now - D + 9600, 'dungeon', 'Wailing Caverns' }, { now - D + 11000, 'death', false, 1, -2250, -1600 }, { now - D + 11500, 'death' }, { now - D + 15000, 'quest', 877 } } }),
                Day(0, { zones = { 17 }, quests = { 845 }, played = 4100, xp = 3000, way = Way(-450, -2650, 8, 40, 70) }),
            }
            mine.firsts = { since = now - 40 * D, flight = { t = now - 9 * D, map = 1, x = -441, y = -2596, words = 'First Flight' }, party = { t = now - D, map = 1, x = -740, y = -2210, words = 'First Dungeon: Wailing Caverns' } }
            mine.levels = { { level = 10, t = now - 9 * D, map = 1, x = -600, y = -4300 } }
        end""")
        day(self.ns.Mine(), 1790000000)

    def handed(self, most=15):
        """The quests of your race up to that level are done; how many."""
        return self.lua.eval("""function(ns, most)
            local all, is = {}, {}
            for _, id in ipairs(ns.Base.QuestDB.Ids('Quest')) do
                local level = ns.Base.QuestDB.Get('Quest', id, 'questLevel')
                if type(level) == 'number' and level > 0 and level <= most and ns.QuestForMe(id) then all[#all + 1], is[id] = id, true end
            end
            C_QuestLog.GetAllCompletedQuestIDs = function() return all end
            C_QuestLog.IsQuestFlaggedCompleted = function(id) return is[id] or false end
            return #all
        end""")(self.ns, most)

    @property
    def c(self):
        return self.ns.ChapterState()

    def tab(self, name):
        t = next(t for t in self.c.tabs.values() if t.text.text == name)
        t.scripts["OnClick"](t)
        self.frames(40)

    def chapter(self):
        """The chapter as written: (its list's rows, its page's words)."""
        rows = [(plain(r.text.text), plain(r.right.text)) for r in self.c.rows.values() if r.shown]
        return rows, [plain(w) for w in self.ns.Book.ChapterWords(True).values()]

    def odd(self, title):
        """The longest and the barest quest besides; the page of one of them open."""
        self.lua.execute(ODD)
        self.ns.Base.QuestDB.Forget()
        self.stub.Fire("QUEST_LOG_UPDATE")
        self.frames(10)
        self.click(title)

    def foot(self):
        """The page scrolled to its end."""
        d = self.s.dscroll
        d.SetVerticalScroll(d, max(0, self.ns.Book.dchild.GetHeight(self.ns.Book.dchild) - d.GetHeight(d)))
        self.frames(3)

    def pick(self, text):
        r = next(r for r in self.c.rows.values() if r.shown and text in plain(r.text.text))
        r.scripts["OnClick"](r)
        self.frames(40)

    def written(self):
        """What is written on the book's open pages, line by line as it is seen: (words, left, top, right, bottom), in points from
        the screen's upper left, each cut to the part of the page that shows it; and the words that were cut short."""
        inside, out, cut = self.lua.eval("function(r, top) local g = r.parent while g do if g == top then return true end g = g.rec and g.rec.parent end return false end"), [], []
        for e in self.lua.globals().SHOT.Scene().values():
            if e.kind != "text" or not e.text or not inside(e.o, self.s.book) or e.alpha < 0.2:
                continue
            r, size = e.o, e.o.size or 12
            font = globe_shot.font_of(r.font, size * 4)
            wide = (r.w or r.across or 0) * 4
            lines = globe_shot.wrapped(e.text, (1, 1, 1), font, wide, bool(r.nowrap), int(r.most or 0))
            if any("..." == s for line, _ in lines for s, _ in line):
                cut.append(plain(e.text))
            L, R, T, H = e.L, e.R, 768 - e.T, size * 1.12 * len(lines)
            w = max(w for _, w in lines) / 4
            left = L if r.just == "LEFT" else R - w if r.just == "RIGHT" else (L + R - w) / 2
            mid = (768 - e.T + 768 - e.B) / 2
            if len(e.text) == 1 and size > 24 and e.text.isupper():      # (a large letter: nothing of it is under its foot)
                mid, H = mid + size * 0.02, size * 0.72
            box = (max(left, e.cl), max(mid - H / 2, 768 - e.ct), min(left + w, e.cr), min(mid + H / 2, 768 - e.cb))
            if box[2] - box[0] > 2 and box[3] - box[1] > 2:
                out.append((plain(e.text),) + box)
        return out, cut

    def tidy(self, *may):
        """Nothing written lies over anything else written, nothing is cut short (but what `may` be), nothing runs off its page."""
        out, cut = self.written()
        assert len(out) > 5, out
        for i, a in enumerate(out):
            for b in out[i + 1:]:
                over = min(a[3], b[3]) - max(a[1], b[1]), min(a[4], b[4]) - max(a[2], b[2])
                assert over[0] < 1.5 or over[1] < 3.5, ("words over words", a, b)
        assert not [c for c in cut if not any(m in c for m in may)], ("cut short", cut)
        book = self.rect(self.s.book)
        for a in out:
            assert a[1] >= book[0] and a[3] <= book[2], ("off the page", a, book)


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


LONG = "A Quest Whose Name Goes On For A Good Deal Longer Than Any Page Of This Book Is Wide, And Then Some More"


def c204():
    """nothing lies over anything: the head of a quest's page is laid by what is written in it, at every size of window and text, with a long name on two lines and a long way to go"""
    for full, text in ((True, 100), (True, 150), (False, 100), (False, 150), (True, 200), (False, 70)):
        g = Book(full=full, text=text)
        for id in (869, 845, 878, 4921):
            if id == 845:
                g.stub.quests[id].title = LONG
                g.lua.eval("function(id) local o = STUB.quests[id].objectives[1] o.text = 'The Hooves Of As Many Zhevras As There Are Between Here And The Sea: 1/4' end")(id)
            g.ns.QuestDetails(id)
            g.frames(60)
            out, cut = g.written()
            g.tidy(*(LONG,) + tuple(c for c in cut if c not in (g.s.title, g.s.now)))
            # (a good part of the page is left for its words)
            d = g.rect(g.s.dscroll)
            assert abs(d[3] - d[1]) > 60, (full, text, id, d)
        g.said()


def c205():
    """no name is cut in the list: one too long for its line goes on below, its distance and level beside its first line; so do long objectives"""
    for full, text in ((True, 100), (True, 150), (False, 100), (False, 150), (True, 200)):
        g = Book(full=full, text=text)
        g.stub.quests[845].title = "The Long And Weary Search For The Hooves Of The Zhevra"
        g.lua.eval("function(id) STUB.quests[id].objectives[1].text = 'The Hooves Of As Many Zhevras As There Are Between Here And The Sea: 1/4' end")(845)
        g.stub.Fire("QUEST_LOG_UPDATE")
        if g.s.one:
            g.s.back.scripts["OnClick"](g.s.back)
        g.frames(60)
        g.tidy()
        rows = list(g.s.rows.values())
        assert not any("..." in plain(r.words) for r in rows)
        long = g.row("Long And Weary").rec.h
        short = g.row("Echeyakee").rec.h
        assert long >= short, (full, text, long, short)
        if not full:
            assert long > short * 1.3, ("a small window has the long name on one line", text, long, short)
        # (the rows follow each other without a gap or an overlap)
        tops = [(r.frame.top, r.frame.high, r.kind) for r in rows]
        for (t, h, _), (t2, _, kind) in zip(tops, tops[1:]):
            assert 0 <= t2 - t - h <= (12 if kind == "heading" else 0.01), (t, h, t2)
        g.said()


def c206():
    """one measure: on each page all that is written begins at one edge and ends at one, heads, lists, words and buttons; the scroll bars stand in the margin, on the paper"""
    for full, text in ((True, 100), (False, 100), (True, 150)):
        g = Book(full=full, text=text)
        for side in ("list", "page"):
            if g.s.one and g.s.side != side:
                g.click("Raptor Thieves") if side == "page" else g.s.back.scripts["OnClick"](g.s.back)
                g.frames(40)
            s = g.s
            page, scroll = (s.left, s.scroll) if side == "list" else (s.right, s.dscroll)
            L, _, R, _ = g.rect(page)
            l, _, r, _ = g.rect(scroll)
            assert abs(L - l) < 1 and abs(R - r) < 1, (side, L, l, R, r)
            out = [o for o in g.written()[0] if o[1] >= L - 1 and o[3] <= R + 24]
            assert min(o[1] for o in out) < L + 2 and R - 4 < max(o[3] for o in out) < R + 1, (side, L, R, min(o[1] for o in out), max(o[3] for o in out))
            book = g.rect(s.book)
            rim = s.size[1] * 0.024 * (2 if s.one else 1)
            edge = book[2] - rim if s.one or side == "page" else (book[0] + book[2]) / 2
            assert edge - R >= 24, ("the scroll bar has no room on the paper", side, edge - R)
        g.said()


def c207():
    """its sounds: the cover opened and shut, a leaf turned, each the game's own and once; none with Map Sounds off"""
    g = Book()
    g.lua.execute("""SOUNDKIT = { IG_QUEST_LOG_OPEN = 1, IG_QUEST_LOG_CLOSE = 2, IG_ABILITY_PAGE_TURN = 3, IG_SPELLBOOK_OPEN = 4 }
        STUB.heard = {} PlaySound = function(id) STUB.heard[#STUB.heard + 1] = id end""")
    def heard():
        out = list(g.stub.heard.values())
        g.lua.execute("STUB.heard = {}")
        return out
    g.click("The Zhevra")
    assert heard() == [3]
    g.click("The Zhevra")
    assert heard() == [], "the page it is on turned again"
    for _ in range(6):
        g.ns.QuestStep("down", True)
        g.frames(2)
    assert 1 <= len(heard()) <= 4, "held down, the pages rattle"
    g.frames(60)
    heard()
    g.shut()
    assert heard() == [2]
    g.open()
    assert heard() == [1]
    g.ns.GlobeFull(False)
    g.frames(30)
    g.click("The Zhevra")
    g.ns.GlobeBackOver()
    g.frames(40)
    assert heard() == [3, 3]
    g.set("globeFxSound", False)
    g.shut()
    g.open()
    g.click("Echeyakee")
    assert heard() == []
    g.said()


def c208():
    """where you left it: the quest, how far its page was read, the list's place and what is folded; the folds and the quest after a reload too, each character its own"""
    g = Book()
    g.click("Tribes at War") if any("Tribes" in r[1] for r in g.rows()) else None
    g.click("Ready To Hand In")
    assert g.rows()[1][0] == "heading", g.rows()[:3]
    g.ns.QuestStep("down")
    g.ns.QuestStep("down")
    g.frames(30)
    picked = g.s.picked
    d = g.s.dscroll
    d.SetVerticalScroll(d, 60)
    g.ns.QuestStep("down")
    g.frames(30)
    assert d.GetVerticalScroll(d) == 0
    g.ns.QuestStep("up")
    g.frames(30)
    assert g.s.picked == picked and d.GetVerticalScroll(d) == 60, d.GetVerticalScroll(d)
    g.shut()
    g.open()
    assert g.s.picked == picked and d.GetVerticalScroll(d) == 60 and g.rows()[1][0] == "heading"
    kept = g.ns.Mine().book
    assert kept.at == picked and kept.folded["h:Ready To Hand In"]
    # another sitting: what was kept is there, and the line of the quest is in view
    g = Book(before="""_G['PatchwerkForever_Thread_GlobeDB'] = _G['PatchwerkForever_Thread_GlobeDB'] or {}""")
    g.shut()
    g.ns.Mine().book = g.lua.eval("{ at = 878, folded = { ['h:Near You'] = true } }")
    g.ns.QuestLogState().picked = None
    g.lua.eval("function(ns) ns.Book.picked = nil end")(g.ns)
    g.open()
    assert g.s.picked == 878 and g.s.title == "Tribes at War", (g.s.picked, g.s.title)
    r = g.row("Tribes at War")
    at = g.s.scroll.GetVerticalScroll(g.s.scroll)
    assert at <= r.top and r.top + r.high <= at + g.s.scroll.GetHeight(g.s.scroll) + 0.5, (at, r.top, r.high)
    assert [k for k, t, _ in g.rows() if k == "heading"] and not any("Raptor Thieves" in t for _, t, _ in g.rows())
    g.said()


def c209():
    """how far in: the leaves at the book's sides, more at the left the further down the list the open page is, always as many together"""
    g = Book()
    def leaves():
        out = {-1: 0, 1: 0}
        for t in g.s.depth.leaves.values():
            if t.rec.alpha > 0.5:
                out[int(t.side)] += 1
        return out[-1], out[1]
    first = list(r.id for r in g.s.rows.values() if r.kind == "quest")
    g.ns.QuestDetails(first[0])
    g.frames(40)
    a = leaves()
    g.ns.QuestStep("down", True, g.lua.eval("{ 1, 'end' }"))
    g.frames(40)
    b = leaves()
    assert a[0] < b[0] and a[1] > b[1] and sum(a) == sum(b) == 6 and min(a + b) >= 1, (a, b)
    g.ns.GlobeFull(False)
    g.frames(40)
    assert leaves()[0] == 0 and g.s.one
    g.shut()
    g.said()


def c210():
    """looked over: seven sizes of window, screen and text: no words over words, none off the page; no line cut in two at a page's foot or head, wherever it is scrolled to"""
    for W, H, text in ((420, 480, 100), (700, 560, 100), (1000, 620, 100), (1000, 620, 130), (620, 600, 70), (0, 0, 70), (0, 0, 200)):
        g = Book(full=not W, text=text)
        if W:
            win = g.ns.GlobeWindow()
            win = win[0] if isinstance(win, tuple) else win
            win.SetSize(win, W, H)
            win.scripts["OnSizeChanged"](win, W, H)
            g.frames(60)
        g.tidy()
        for at in (0, 17, 43):
            sc = g.s.scroll
            sc.SetVerticalScroll(sc, min(at, sc.GetVerticalScrollRange(sc)))
            g.frames(3)
            top = sc.GetVerticalScroll(sc)
            foot = top + sc.GetHeight(sc)
            seen = 0
            for r in g.s.rows.values():
                f = r.frame
                if f.rec.alpha > 0.5:
                    seen += 1
                    assert f.top + f.high < foot + 5 and f.top > top - 4 or f.top >= foot or f.top + f.high <= top, (W, text, at, r.text, f.top, f.high, top, foot)
            assert seen >= 4, (W, text, seen)
        g.said()


def c211():
    """said once: under a quest that is ready stands who takes it, and the zone where it is not yours; what was asked only where nobody knows who, and when it is pointed at"""
    g = Book()
    rows = g.rows()
    for name in ("Plainstrider Menace", "Stolen Booty"):
        i = next(i for i, r in enumerate(rows) if name in r[1])
        assert rows[i + 1][0] == "line" and rows[i + 1][1].startswith("Hand in to ") and rows[i + 2][0] != "line", rows[i:i + 3]
    assert any(r[1] == "- Raptor Head: 4/12" for r in rows)
    spot = g.ns.Book.Taker(844)
    assert spot and spot.name == "Sergra Darkthorn", spot and spot.name
    assert ("line", "Hand in to Sergra Darkthorn", "") in rows, rows[:5]
    there = Book(at=(1, 1500, -4400))               # (from Durotar: the zone is said)
    assert any(r[1] == "Hand in to Sergra Darkthorn, The Barrens" for r in there.rows()), there.rows()[:5]
    g.lua.eval("function(ns) ns.Base.QuestDB:SetEnabled(false) end")(g.ns)
    g.frames(260)
    assert any("Plainstrider Beak" in r[1] for r in g.rows()), g.rows()[:5]
    g.said()


def c212():
    """headings: how many are under each, always; an arrow of the book's own, down where it is open and to the right where it is folded, as large as the words"""
    import math
    for text in (100, 150):
        g = Book(text=text)
        rows = g.rows()
        heads = [i for i, r in enumerate(rows) if r[0] == "heading"]
        for i, at in enumerate(heads):
            to = heads[i + 1] if i + 1 < len(heads) else len(rows)
            assert int(rows[at][2]) == sum(1 for r in rows[at:to] if r[0] == "quest"), rows[at]
        r = g.row("Near You")
        assert r.fold[1].shown and r.fold[2].shown and abs(r.fold[1].rec.w - 2.2 * text / 100) < 0.01, r.fold[1].rec.w
        was = r.fold[1].rec.turn
        g.click("Near You")
        r = g.row("Near You")
        assert r.fold[1].rec.turn != was and g.rows()[[x[1] for x in g.rows()].index("Near You") + 1][0] == "heading"
        assert not any(t.shown for x in g.s.rows.values() if x.kind != "heading" for t in x.frame.fold.values())
        g.said()


def c213():
    """what kind: a dungeon's, a raid's, a class's, a group's, a daily one says so beside its name, in words, with how hard it is; the game's own word where it is none of these"""
    g = Book()
    g.lua.execute("""
        local tags = { [869] = { tagID = 81, tagName = 'Dungeon' }, [845] = { tagID = 1, tagName = 'Group' }, [855] = { tagID = 999, tagName = 'Skyborne' } }
        C_QuestLog.GetQuestTagInfo = function(id) return tags[id] end
        C_QuestLog.GetSuggestedGroupSize = function(id) return id == 845 and 3 or 0 end
        local info = C_QuestLog.GetInfo
        C_QuestLog.GetInfo = function(i) local out = info(i) if out and out.questID == 855 then out.frequency = 1 end return out end""")
    g.frames(260)
    names = [r[1] for r in g.rows() if r[0] == "quest"]
    assert "Raptor Thieves  (dungeon, easy)" in names and "The Zhevra  (group of 3)" in names and "Centaur Bracers  (Skyborne, daily)" in names, names
    row = g.row("Centaur Bracers")
    row.scripts["OnEnter"](row)
    g.tidy()
    g.said()


def c214():
    """what moved: what you took since you last had the book open says new, what went on says by how much; nothing the first time, and nothing once it is seen"""
    g = Book()
    words = lambda: [r[1] for r in g.rows()]
    assert not any("new" in w or "+" in w for w in words()), words()
    g.shut()
    g.lua.execute("STUB.quests[869].objectives[1].text = 'Raptor Head: 7/12'")
    g.stub.Fire("QUEST_LOG_UPDATE")
    seen = g.ns.Mine().book.seen
    seen[845] = None
    g.open()
    assert "- Raptor Head: 7/12  +3" in words() and "The Zhevra  new" in words(), words()
    assert sum("+" in w for w in words()) == 1 and sum("  new" in w for w in words()) == 1
    g.frames(300)
    assert "The Zhevra  new" in words(), "it is gone while it is read"
    g.tidy()
    g.shut()
    g.open()
    assert not any("new" in w or "+" in w for w in words()), words()
    g.said()


def c215():
    """three orders: what to do, by zone, by level; one press from each to the next, and the third leads back; kept, also as it was kept before"""
    g = Book()
    order = g.s.order
    def press():
        order.scripts["OnEnter"](order)
        order.scripts["OnClick"](order)
        g.frames(5)
        return order.text.text, [r[1] for r in g.rows() if r[0] == "heading"]
    assert press() == ("By Zone", ["The Barrens"]), g.rows()[:3]
    name, heads = press()
    assert name == "By Level" and heads == ["Easy", "Right For You", "Hard"], (name, heads)
    levels = [int(re.search(r"\[(\d+)\]", r.level)[1]) for r in g.s.rows.values() if r.kind == "quest"]
    assert levels == sorted(levels) and len(levels) == 12, levels
    assert g.ns.Kept().questsBy == "level"
    g.shut()
    g.open()
    assert order.text.text == "By Level"
    g.tidy()
    assert press()[0] == "By What To Do"
    g.ns.Kept().questsBy, g.ns.Kept().questsByZone = None, True
    g.frames(260)
    assert order.text.text == "By Zone"
    g.said()


WATCH = """STUB.watched = {} STUB.chat = {}
    C_QuestLog.GetQuestWatchType = function(id) return STUB.watched[id] end
    C_QuestLog.AddQuestWatch = function(id) STUB.watched[id] = 0 return true end
    C_QuestLog.RemoveQuestWatch = function(id) STUB.watched[id] = nil return true end
    GetQuestLink = function(id) return '|Hquest:' .. id .. '|h[' .. STUB.quests[id].title .. ']|h' end
    ChatFrameUtil = ChatFrameUtil or {}
    ChatFrameUtil.InsertLink = function(link) if not STUB.writing then return false end STUB.chat[#STUB.chat + 1] = link return true end
    IsShiftKeyDown = function() return STUB.shift or false end"""


def c216():
    """the game's habits: Shift-click tracks a quest and no longer, or links it where you write in chat, and opens nothing; what is tracked has a stroke in the margin and says so"""
    g = Book()
    g.lua.execute(WATCH)
    picked = g.s.picked
    assert not g.row("The Zhevra").watch.shown
    g.stub.shift = True
    g.click("The Zhevra")
    assert g.stub.watched[845] is not None and g.row("The Zhevra").watch.shown and g.s.picked == picked
    g.stub.writing = True
    g.click("The Zhevra")
    assert list(g.stub.chat.values()) == ["|Hquest:845|h[The Zhevra]|h"] and g.stub.watched[845] is not None
    g.stub.writing = False
    g.click("The Zhevra")
    assert g.stub.watched[845] is None and not g.row("The Zhevra").watch.shown
    g.stub.shift = False
    g.click("The Zhevra")
    assert g.s.picked == 845
    track = g.s.buttons.track
    track.scripts["OnClick"](track)
    g.frames(5)
    assert g.stub.watched[845] is not None and g.row("The Zhevra").watch.shown
    g.said()


def c217():
    """your group: who has a quest too, beside its name, as it is pointed at and on its page; nobody told of in a raid or alone"""
    g = Book()
    g.lua.execute("""
        STUB.group = { party1 = { name = 'Anna' }, party2 = { name = 'Borim' } }
        C_QuestLog.IsUnitOnQuest = function(unit, id) return id == 845 or id == 855 and unit == 'party2' end""")
    g.frames(260)
    names = [r[1] for r in g.rows() if r[0] == "quest"]
    assert "The Zhevra  (with 2 of your group)" in names and "Centaur Bracers  (with Borim)" in names and "Raptor Thieves  (easy)" in names, names
    g.click("The Zhevra")
    assert "Anna and Borim have it too." in list(g.s.texts.values()), list(g.s.texts.values())
    g.tidy()
    g.click("Centaur Bracers")
    assert "Borim has it too." in list(g.s.texts.values())
    g.lua.execute("IsInRaid = function() return true end")
    g.frames(260)
    assert not any("with" in r[1] for r in g.rows())
    g.lua.execute("IsInRaid = function() return false end STUB.group = {}")
    g.frames(260)
    assert not any("with" in r[1] for r in g.rows())
    g.said()


def c218():
    """nearly full: with room for two more or fewer the count is red and the list begins with it, and with the quests that would be missed least; a press opens the first of them"""
    g = Book()
    g.lua.execute("C_QuestLog.GetMaxNumQuestsCanAccept = function() return STUB.most or 25 end")
    g.frames(260)
    assert g.s.count == "12/25" and g.rows()[0][0] == "heading", (g.s.count, g.rows()[0])
    red = lambda: [round(x, 2) for x in g.s.left.rec and g.ns.Book.countText.rec.colour.values()][0] > 0.5
    assert not red()
    g.stub.most = 14
    g.frames(260)
    assert g.rows()[0][0] == "note" and g.rows()[0][1].startswith("Room for 2 more quests. Worth least to you: ") and red(), g.rows()[0]
    least = g.rows()[0][1].split(": ")[1].split(" and ")[0]
    levels = {re.sub(r"  .*", "", r[1]): i for i, r in enumerate(g.rows()) if r[0] == "quest"}
    assert least in levels, (least, levels)
    g.tidy()
    g.stub.most = 12
    g.frames(260)
    assert g.rows()[0][1].startswith("No room for another quest."), g.rows()[0]
    row = next(r.frame for r in g.s.rows.values())
    row.scripts["OnEnter"](row)
    row.scripts["OnClick"](row, "LeftButton")
    g.frames(40)
    assert g.s.title == least, (g.s.title, least)
    g.said()


def c219():
    """what can be done with it: the whole of it behind a right-click, in the order of the page's buttons, Abandon last and asked on the page; what cannot be done is not there; a gamepad has the same on the page"""
    g = Book()
    g.lua.execute(WATCH)
    g.lua.execute("ChatFrameUtil.OpenChat = function(text) STUB.opened = text end")
    def menu(name):
        g.click(name, "RightButton")
        return {k.text: k for k in g.stub.menu.kids.values()}
    kids = menu("Echeyakee")
    names = list(kids)
    assert g.stub.menu.title == "Echeyakee" and names[:2] == ["Quest Details", "Show On Globe"] and names[-1] == "Abandon Quest" and "Link In Chat" in names and "Share Quest" not in names, names
    pick = next(k for k in ("fn", "click", "callback", "func", "onClick") if kids["Link In Chat"][k] is not None)
    kids["Link In Chat"][pick]()
    assert g.stub.opened and "Echeyakee" in g.stub.opened
    kids["Abandon Quest"][pick]()
    g.frames(40)
    assert g.s.title == "Echeyakee" and g.s.asking and "Echeyakee" in g.s.ask, (g.s.title, g.s.ask)
    g.ns.GlobeBackOver()
    g.frames(5)
    # the same by the page's buttons, one step after another
    g.lua.execute("STUB.group = { party1 = { name = 'Anna' } } C_QuestLog.IsPushableQuest = function() return true end")
    g.click("Echeyakee")
    lit = []
    for _ in range(12):
        g.ns.QuestStep("right")
        lit.append(plain(g.ns.QuestLit() or ""))
    for name in ("Show On Globe", "Route To Quest", "Add To My Route", "Track", "Share", "Abandon"):
        assert any(name in l for l in lit), (name, lit)
    g.said()


MANY = """-- a full log: 25 quests, the twelve there are and thirteen more like them
    do
        local n = #STUB.questOrder
        for i = 1, 25 - n do
            local like, id = STUB.questOrder[(i - 1) % n + 1], 90000 + i
            STUB.quests[id] = { title = 'A Long Way From Home ' .. i, objectives = { { text = 'Thing ' .. i .. ': ' .. i .. '/20', finished = false }, { text = 'Other: 0/1', finished = false } }, level = 8 + i }
            STUB.questOrder[n + i] = id
        end
    end"""


def c220():
    """looked over: a full log, one quest, none; each whole, the count right, the empty one says where quests are; drawn in little time"""
    import time
    g = Book()
    g.lua.execute(MANY)
    g.lua.execute("""
        local order = {} for id in pairs(STUB.quests) do order[#order + 1] = id end table.sort(order)
        C_QuestLog.GetNumQuestLogEntries = function() return STUB.many or #order end
        C_QuestLog.GetInfo = function(i) local id = order[i] return id and { title = STUB.quests[id].title, questID = id, level = STUB.quests[id].level, isHeader = false, isHidden = false } or nil end""")
    g.frames(260)
    n = len([r for r in g.rows() if r[0] == "quest"])
    assert n >= 25, n
    for at in (0, 300, 5000):
        sc = g.s.scroll
        sc.SetVerticalScroll(sc, min(at, sc.GetVerticalScrollRange(sc)))
        g.frames(3)
        g.tidy()
    began = time.perf_counter()
    for _ in range(5):
        g.ns.Book.Refresh()
    took = (time.perf_counter() - began) / 5 * 1000
    print("      a full log read and drawn in %.1f ms here" % took)
    assert took < 250, took
    g.stub.many = 1
    g.frames(260)
    assert len([r for r in g.rows() if r[0] == "quest"]) == 1
    g.tidy()
    g.stub.many = 0
    g.lua.execute("C_QuestLog.GetLogIndexForQuestID = function() end")
    g.frames(260)
    rows = g.rows()
    assert len(rows) == 1 and rows[0][1].startswith("Your log is empty.") and "gold !" in rows[0][1], rows
    assert g.s.title is None and not g.s.empty
    row = next(iter(g.s.rows.values())).frame
    row.scripts["OnEnter"](row)
    row.scripts["OnClick"](row, "LeftButton")
    row.scripts["OnClick"](row, "RightButton")
    for what in ("down", "right", "press"):
        g.ns.QuestStep(what)
        g.frames(3)
    g.said()


def c221():
    """what to do now: one line under the name, with an arrow the way it lies; both follow you as you walk, without the page drawn anew; none where it is here or on another land, whose zone is named"""
    import math
    g = Book()
    g.click("The Zhevra")
    s = g.s
    arrow = s.right.arrow
    assert re.fullmatch(r"Zhevra Hooves: 1/4, \d+ yards [a-z-]+", s.now) and arrow.shown, s.now
    one = s.right.mine
    def way():
        # (the arrow's tip at no turn is up; north is up)
        t = arrow.rec.turn + math.pi / 2
        return math.cos(t), math.sin(t)
    for off, (ex, ey) in (((300, 0), (0, -1)), ((-300, 0), (0, 1)), ((0, 300), (1, 0)), ((0, -300), (-1, 0))):
        g.walk(one.x + off[0], one.y + off[1])
        g.ns.Book.since = -10                                       # (not drawn anew)
        g.frames(50)
        x, y = way()
        assert abs(x - ex) < 0.02 and abs(y - ey) < 0.02, (off, x, y, g.s.now)
        assert "300 yards " + {(0, -1): "south", (0, 1): "north", (1, 0): "east", (-1, 0): "west"}[(ex, ey)] in g.s.now, g.s.now
    g.walk(one.x + 5, one.y)
    g.frames(60)
    assert not arrow.shown and g.s.now == "Zhevra Hooves: 1/4, you are here", g.s.now
    g.tidy()
    far = Book(at=(0, -8900, -100))
    far.click("The Zhevra")
    assert far.s.now == "Zhevra Hooves: 1/4, in The Barrens" and not far.s.right.arrow.shown, far.s.now
    g.said()


def c222():
    """which is where: what is asked is numbered where it is more than one thing, in the list of it and on the map; pointed at, its ground stands out and the rest steps back"""
    g = Book()
    g.three()
    texts = list(g.s.texts.values())
    assert "1.  Razormane Water Seeker slain: 2/8" in texts and "2.  Razormane Thornweaver slain: 0/8" in texts and "Razormane Hunter slain: 3/3" in texts, texts
    ov = g.ns.Book.ov
    nums = lambda: {m.text.text: m.rec.alpha for m in ov.nums.values() if m.shown}
    assert set(nums()) == {"1", "2"} and all(a == 1 for a in nums().values()), nums()
    asks = list(g.ns.Book.asks.values())
    asks[1].scripts["OnEnter"](asks[1])
    assert nums()["2"] == 1 and nums()["1"] < 0.6, nums()
    light = sorted({round(t.rec.alpha, 3) for t in ov.fills.values() if t.shown})
    assert len(light) == 2 and light[1] > 4 * light[0], light
    asks[1].scripts["OnLeave"](asks[1])
    assert all(a == 1 for a in nums().values())
    g.tidy()
    g.click("The Zhevra")
    assert "- Zhevra Hooves: 1/4" in list(g.s.texts.values()) and not nums()
    g.said()


def c223():
    """the map nearer: the wheel brings the place pointed at nearer and keeps it under the pointer, back to all of it and further; a scale of a round number of yards; you as an arrow the way you face, and out of the picture at its edge the way you are"""
    g = Book()
    g.click("The Zhevra")
    f = g.s.overview.frame
    ov = g.ns.Book.ov
    L, B_, R, T = g.rect(f)
    at = (L + (R - L) * 0.7, B_ + (T - B_) * 0.6)
    g.stub.cursor[1], g.stub.cursor[2] = at
    def under():
        b = ov.box
        return b.X0 + 0.7 * b.bw, b.Y0 + 0.4 * b.bh
    was, wide = under(), ov.box.bw
    wheel = f.scripts["OnMouseWheel"]
    def scale():
        yards = int(f.yards.text.split()[0].replace(",", ""))
        assert abs(f.rule.rec.w - yards / ov.box.bw * (R - L)) < 0.5 and 8 < f.rule.rec.w <= (R - L) / 3 + 0.1, (yards, f.rule.rec.w)
    scale()
    for _ in range(4):
        wheel(f, 1)
        scale()
    now = under()
    assert abs(ov.box.bw - wide / 1.35 ** 4) < 1 and abs(now[0] - was[0]) < 1 and abs(now[1] - was[1]) < 1, (wide, ov.box.bw, was, now)
    for _ in range(20):
        wheel(f, 1)
    assert ov.box.bw >= 59.9 or ov.view.k == 1, ov.box.bw
    scale()
    assert not ov.you and ov.out and f.way.shown and not f.you.shown, "nothing says where you are"
    for _ in range(30):
        wheel(f, -1)
    scale()
    assert ov.box.bw > wide * 3.5 and ov.you and f.you.shown and not f.way.shown
    g.frames(200)
    assert ov.box.bw > wide * 3.5, "the map jumps back as the page is drawn anew"
    g.click("Raptor Thieves")
    assert ov.view.k == 1
    g.said()


def c224():
    """who takes it: by name and how far, in the ink of what can be pressed; pressed, the book shuts and the globe shows the place, and the slip there leads back to the page"""
    g = Book()
    g.click("The Zhevra")
    p = g.s.portrait
    assert re.fullmatch(r"Hand in to Sergra Darkthorn, \d+ yards [a-z-]+", p.turnin), p.turnin
    b = p.frame.taker
    b.scripts["OnEnter"](b)
    assert b.shown
    b.scripts["OnClick"](b)
    g.frames(200)
    assert not g.s.shown
    slip = g.ns.SlipState()
    assert slip and slip.back and slip.shown and "The Zhevra" in slip.words, slip and slip.words
    slip.frame.scripts["OnClick"](slip.frame)
    g.frames(120)
    assert g.s.open and g.s.title == "The Zhevra"
    g.click("Plainstrider Menace")                  # (ready: the line under the name has the way already)
    assert g.s.portrait.turnin == "Hand in to Sergra Darkthorn", g.s.portrait.turnin
    far = Book(at=(0, -8900, -100))
    far.click("The Zhevra")
    assert far.s.portrait.turnin == "Hand in to Sergra Darkthorn, The Barrens", far.s.portrait.turnin
    far.tidy()
    g.said()


def c225():
    """each of them: the portrait goes through all that is asked and not done, by its arrows or by the line pointed at, and stays where it was left; pressed, its page opens and the slip leads back; of a ready quest it is who takes it"""
    g = Book()
    g.three()
    p = lambda: g.s.portrait
    ways = list(p().frame.ways.values())
    assert p().name == "1.  Razormane Water Seeker" and all(w.shown for w in ways), p().name
    ways[1].scripts["OnClick"](ways[1])
    assert p().name == "2.  Razormane Thornweaver"
    ways[1].scripts["OnClick"](ways[1])
    assert p().name == "1.  Razormane Water Seeker", "the hunters are done, and still shown"
    asks = list(g.ns.Book.asks.values())
    asks[1].scripts["OnEnter"](asks[1])
    asks[1].scripts["OnLeave"](asks[1])
    g.frames(260)
    assert p().name == "2.  Razormane Thornweaver", "it does not stay"
    g.tidy()
    press = p().frame.press
    press.scripts["OnEnter"](press)
    press.scripts["OnClick"](press)
    g.frames(30)
    page = g.ns.HereState()
    assert not g.s.shown and page.title == "Razormane Thornweaver", page.title
    slip = g.ns.SlipState()
    assert slip and slip.back and slip.shown, slip
    slip.frame.scripts["OnClick"](slip.frame)
    g.frames(100)
    assert g.s.title == "Disrupt the Attacks"
    g.click("Plainstrider Menace")
    assert p().shown and p().name == "Sergra Darkthorn" and p().under == "takes it" and not any(w.shown for w in ways), (p().name, p().under)
    g.click("Raptor Thieves")
    assert p().name == "Sunscale Lashtail" and p().under.startswith("Level ") and "Drops Raptor Head" in p().under, (p().name, p().under)
    g.said()


def c226():
    """what is asked: each line says how far the nearest is as it is pointed at, and opens the page of the thing itself, what is done too; where nothing is known of it, it only lights its ground"""
    g = Book()
    g.three()
    asks = [a for a in g.ns.Book.asks.values() if a.shown]
    assert len(asks) == 3
    def tip(b):
        b.scripts["OnEnter"](b)
        out = [g.stub.tip.title] + [plain(l) for l in g.stub.tip.lines.values()]
        b.scripts["OnLeave"](b)
        return out
    words = tip(asks[1])
    assert words[0] == "Razormane Thornweaver" and any(re.search(r"The nearest: [\d,]+ yards", w) for w in words) and any("open its page" in w for w in words), words
    assert any("It is done." in w for w in tip(asks[2]))
    for i, name in ((2, "Razormane Hunter"), (0, "Razormane Water Seeker")):
        asks[i].scripts["OnClick"](asks[i], "LeftButton")
        g.frames(30)
        assert not g.s.shown and g.ns.HereState().title == name, g.ns.HereState().title
        slip = g.ns.SlipState()
        slip.frame.scripts["OnClick"](slip.frame)
        g.frames(100)
        assert g.s.title == "Disrupt the Attacks"
    g.click("Raptor Thieves")
    ask = next(iter(g.ns.Book.asks.values()))
    ask.scripts["OnClick"](ask, "LeftButton")
    g.frames(30)
    assert g.ns.HereState().title == "Raptor Head", g.ns.HereState().title
    g.lua.eval("function(ns) ns.Base.QuestDB:SetEnabled(false) end")(g.ns)
    g.open()
    ask.scripts["OnEnter"](ask)
    ask.scripts["OnClick"](ask, "LeftButton")
    ask.scripts["OnLeave"](ask)
    assert g.s.shown
    g.said()


CHOICES = """-- three to choose from, as the game tells of them
    STUB.worn = {}
    GetInventoryItemID = function(_, slot) return STUB.worn[slot] end
    local items = { { 5299, 'Gloves of the Moon', 'INVTYPE_HAND', 210 }, { 2140, 'Carving Knife', 'INVTYPE_WEAPON', 520 }, { 1130, 'Vial of Spider Venom', '', nil } }
    local by = {}
    for _, i in ipairs(items) do by[i[1]] = i end
    C_Item = C_Item or {}
    C_Item.GetItemInfo = function(id) local i = by[id] if i then return i[2], nil, 2, 10, 5, 'x', 'y', 1, i[3], 1, i[4] end end
    GetNumQuestLogChoices = function() return 3 end
    GetQuestLogChoiceInfo = function(i) return items[i][2], 'icon' .. i, 1, 2, i ~= 3, items[i][1] end
    GetNumQuestLogRewards = function() return 0 end
    C_QuestLog.ShouldShowQuestRewards = function() return true end"""


def c227():
    """which to choose: under each reward its item level beside that of what is worn there, and what it sells for; the one that sells best says so once all are known; one under the other on a narrow page"""
    g = Book(before="""C_Item = C_Item or {} C_Item.GetItemInfoInstant = function(id)
        local place = ({ [5299] = 'INVTYPE_HAND', [2140] = 'INVTYPE_WEAPON', [1130] = '' })[id] return id, 'x', 'y', place, 1 end
        C_PlayerInfo = C_PlayerInfo or {} C_PlayerInfo.CanUseItem = function() return true end""")
    g.lua.execute(CHOICES)
    g.click("The Zhevra")
    said = lambda: [b.more.text for b in g.ns.Book.prizes.values() if b.shown]
    one = said()
    assert one[0].startswith("You wear nothing there, sells for 210c") and "sells for 520c" in one[1] and one[2] == "Not for you", one
    g.stub.worn[10] = 5299
    g.lua.execute("local was = C_Item.GetItemInfo C_Item.GetItemInfo = function(id) if id == 1130 then return 'Vial', nil, 1, 1, 1, '', '', 1, '', 1, 30 end return was(id) end")
    g.frames(260)
    two = said()
    assert re.match(r"Item level (\d+), yours \1, sells for 210c", two[0]) and "sells best: 520c" in two[1] and "sells for 30c" in two[2], two
    g.foot()
    g.tidy()
    tops = [b.top for b in g.ns.Book.prizes.values() if b.shown]
    assert tops[0] == tops[1] < tops[2], tops
    small = Book(full=False, text=150)
    small.lua.execute(CHOICES)
    win = small.ns.GlobeWindow()
    win = win[0] if isinstance(win, tuple) else win
    win.SetSize(win, 760, 600)
    win.scripts["OnSizeChanged"](win, 760, 600)
    small.frames(60)
    small.click("The Zhevra")
    tops = [b.top for b in small.ns.Book.prizes.values() if b.shown]
    assert tops[0] < tops[1] < tops[2], tops
    small.foot()
    small.tidy()
    g.said()


def c228():
    """what it is worth: the experience as a part of a level, and whose regard it raises, the most first and those of one amount together; what is not known is not said"""
    names = "({ [67] = 'Horde', [68] = 'Undercity', [76] = 'Orgrimmar', [81] = 'Thunder Bluff', [530] = 'Darkspear Trolls' })"
    g = Book(before="""UnitXPMax = function() return 14500 end C_Reputation = C_Reputation or {}
        C_Reputation.GetFactionDataByID = function(id) local n = %s[id] return n and { name = n, currentStanding = 1 } end
        GetQuestLogRewardXP = function() return 1450 end""" % names)
    g.lua.execute("C_QuestLog.ShouldShowQuestRewards = function() return true end")
    g.click("The Zhevra")
    g.foot()
    page = [w[0] for w in g.written()[0]]
    assert any("1,450, 10% of a level" in t for t in page), page
    assert any("Standing: Orgrimmar +100; Darkspear Trolls, Thunder Bluff and Undercity +25" in t for t in page), page
    g.lua.execute("C_Reputation.GetFactionDataByID = nil UnitXPMax = nil")
    g.frames(260)
    page = [w[0] for w in g.written()[0]]
    assert not any("Standing" in t or "% of a level" in t for t in page) and any("1,450" in t for t in page), page
    g.tidy()
    g.said()


def c229():
    """where in the tale: which part of how many, or how many came before and follow where it branches; the quest before it and those after it open their pages, in the book where they are yours and over the globe where not, and the slip leads back; what stands alone says nothing"""
    g = Book()
    g.frames(200)
    def links():
        return {b.title: b for b in g.ns.Book.links.values() if b.shown}
    def words():
        return [plain(t.text) for t in g.ns.Book.texts.values() if t.shown]
    g.click("Stolen Booty")
    assert "Part 4 of 4." in words() and "Before: The Missing Shipment" in words() and list(links()) == ["The Missing Shipment"], words()
    g.click("The Zhevra")
    assert "1 came before it, 10 follow." in words() and "Before: Plainstrider Menace, yours" in words(), words()
    assert list(links()) == ["Plainstrider Menace", "Prowlers of the Barrens"], list(links())
    g.foot()
    g.tidy()
    b = links()["Prowlers of the Barrens"]
    b.scripts["OnEnter"](b)
    b.scripts["OnLeave"](b)
    b.scripts["OnClick"](b)
    g.frames(40)
    assert g.s.open and g.s.title == "Prowlers of the Barrens", g.s.title
    g.click("Kolkar Leaders")
    assert "Part 1 of 4." in words() and "Next: Verog the Dervish" in words() and "The last: Counterattack!" in words(), words()
    b = links()["Counterattack!"]
    b.scripts["OnClick"](b)
    g.frames(40)
    assert not g.s.shown and g.ns.HereState().title == "Counterattack!", g.ns.HereState().title
    slip = g.ns.SlipState()
    slip.frame.scripts["OnClick"](slip.frame)
    g.frames(100)
    assert g.s.title == "Kolkar Leaders"
    g.click("Centaur Bracers")
    assert "The Tale" not in words() and not links()
    g.said()


def c230():
    """its words: what is told stands in paragraphs, and a long one begins with a large letter, two lines deep, its foot on the second line; every word is there once, and read aloud as before"""
    g = Book()
    told = g.lua.eval("function(ns) return ns.Book.shown.text end")
    for title in ("The Zhevra",):
        g.click(title)
        g.foot()
        cap = g.ns.Book.cap
        text = told(g.ns)
        assert cap.letter == text[0] and cap.fs.shown, cap.letter
        first = text.split("\n")[0]
        assert cap.letter + cap.beside + " " + cap.rest == first or cap.letter + cap.beside == first, (cap.beside, cap.rest)
        words = [plain(t.text) for t in g.ns.Book.texts.values() if t.shown]
        for part in [p for p in text.split("\n") if p.strip()][1:]:
            assert part.strip() in words, part
        assert text.split("\n")[0] in str(g.ns.QuestWords(True))
        g.tidy()
    for full, text in ((True, 200), (False, 70), (False, 130)):
        g = Book(full=full, text=text)
        g.click("The Zhevra")
        g.foot()
        g.tidy()
        g.click("The Zhevra")
    g.said()


def c231():
    """fewer buttons at once: the route and the globe are the two buttons of a page, the rest small words in a row under them, from edge to edge, at every text size; Share only in a group; each still says what it does and why it cannot be pressed"""
    for full, text in ((True, 100), (True, 200), (False, 70), (False, 200)):
        g = Book(full=full, text=text)
        g.click("The Zhevra")
        b = g.s.buttons
        small = [b.mine, b.track, b.share, b.abandon]
        assert b.route.shown and b.show.shown and not b.share.shown
        def row():
            seen = [g.rect(x) for x in small if x.shown]
            L, B_, R, T = g.rect(g.ns.Book.right)
            assert all(abs(r[1] - B_) < 0.5 and r[3] - r[1] >= 21.9 for r in seen), seen
            assert abs(seen[0][0] - L) < 1 and abs(seen[-1][2] - R) < 1, (seen, L, R)
            assert all(p[2] + 3.5 <= q[0] for p, q in zip(seen, seen[1:])), seen
            big = g.rect(b.route), g.rect(b.show)
            assert all(r[1] >= seen[0][3] + 5 for r in big) and abs(big[1][2] - R) < 1, big
        row()
        g.tidy()
        g.lua.execute("IsInGroup = function() return true end C_QuestLog.IsPushableQuest = function() return true end")
        g.frames(260)
        assert b.share.shown
        row()
        g.tidy()
        for x in small:
            x.scripts["OnEnter"](x)
            assert g.stub.tip.title and len(list(g.stub.tip.lines.values())) >= 1, x.text.text
            x.scripts["OnLeave"](x)
        g.ns.QuestHand("right") if g.ns.QuestHand else None
        g.said()


def c232():
    """abandon: what it costs is said before it is asked, what is done of it and from whom it can be taken again; the page makes room for it at every size, and keeping it is the first answer"""
    for full, text in ((True, 100), (True, 200), (False, 70), (False, 150)):
        g = Book(full=full, text=text)
        g.click("Raptor Thieves")
        b = g.s.buttons
        foot = g.rect(g.s.dscroll)[1]
        b.abandon.scripts["OnClick"](b.abandon)
        g.frames(10)
        says = plain(g.s.ask)
        assert "What you have done of it is lost: Raptor Head: 4/12." in says and re.search(r"taken again from Gazrog(, .+)?\.", says), says
        assert b.no.shown and b.yes.shown and g.rect(b.no)[0] < g.rect(b.yes)[0] and b.no.text == "Keep It"
        g.tidy()
        assert g.rect(g.s.dscroll)[1] > foot or g.rect(g.s.dscroll)[1] >= g.rect(g.ns.Book.askText)[3], "the page lies under the question"
        b.no.scripts["OnClick"](b.no)
        g.frames(10)
        assert abs(g.rect(g.s.dscroll)[1] - foot) < 0.5 and g.s.title == "Raptor Thieves"
        g.tidy()
        g.said()


def c233():
    """in the margin: a note of your own to a quest, written on the page itself and kept; a longer one makes room for itself; Enter, Escape and another page end it; empty, it is gone; the list says it where it is pointed at"""
    for full, text in ((True, 100), (False, 150)):
        g = Book(full=full, text=text)
        g.click("The Zhevra")
        note = lambda: g.ns.Book.note
        ask = note().button
        assert ask.shown and ask.text.text == "Write A Note"
        ask.scripts["OnEnter"](ask)
        ask.scripts["OnLeave"](ask)
        ask.scripts["OnClick"](ask)
        edit = note().edit
        assert edit.shown and not ask.shown and g.stub.writes is not None
        high = note().high
        edit.SetText(edit, "Ask Torben, he knows where the hides are. " * 5)
        edit.scripts["OnTextChanged"](edit)
        assert note().high > high * 2, "it does not grow"
        g.frames(260)
        assert edit.shown, "the page drawn anew ends the writing"
        edit.scripts["OnEnterPressed"](edit)
        assert not edit.shown and ask.shown and g.stub.writes is None
        assert ask.text.text == ("Ask Torben, he knows where the hides are. " * 5).strip()
        g.tidy()
        assert "Your note: Ask Torben" in str(g.ns.QuestWords(True))
        ask.scripts["OnClick"](ask)
        edit.SetText(edit, "  Near the well.  ")
        g.click("Raptor Thieves")                     # (another page: it is kept with the one it was written on)
        assert not edit.shown and ask.text.text == "Write A Note" and g.ns.NoteOf("quests", 845) == "Near the well.", g.ns.NoteOf("quests", 845)
        assert g.ns.NoteOf("quests", 869) is None
        row = g.row("The Zhevra")
        row.scripts["OnEnter"](row)
        assert "Your note: Near the well." in [plain(l) for l in g.stub.tip.lines.values()]
        row.scripts["OnLeave"](row)
        g.click("The Zhevra")
        ask.scripts["OnClick"](ask)
        edit.SetText(edit, "")
        edit.scripts["OnEscapePressed"](edit)
        assert ask.text.text == "Write A Note" and g.ns.NoteOf("quests", 845) is None
        ask.scripts["OnClick"](ask)
        g.shut()
        g.open()
        assert not edit.shown and g.stub.writes is None, "the book shut, and still written in"
        g.said()


def c234():
    """back and on: a quest opened from another's page leads back to it, and that to the one before, by the words over the page, by Step Out and by gamepad; a quest picked from the list begins anew"""
    for full, text in ((True, 100), (False, 130), (True, 200)):
        g = Book(full=full, text=text)
        g.frames(200)
        def on(title):
            b = next(b for b in g.ns.Book.links.values() if b.shown and b.title == title)
            b.scripts["OnClick"](b)
            g.frames(40)
            assert g.s.title == title, g.s.title
            g.tidy()
        back = lambda: (g.s.back.shown and g.s.back.text.text) or None
        home = "< All Quests" if g.s.one else None
        g.click("Plainstrider Menace")
        g.frames(40)
        assert back() == home, back()
        on("The Zhevra")
        on("Prowlers of the Barrens")
        on("Echeyakee")
        assert back() == "< Prowlers of the Barrens"
        g.s.back.scripts["OnClick"](g.s.back)
        g.frames(40)
        assert g.s.title == "Prowlers of the Barrens" and back() == "< The Zhevra"
        assert g.ns.QuestBackSays() == "Back to the last page"
        g.ns.QuestLogBack()
        g.frames(40)
        assert g.s.open and g.s.title == "The Zhevra" and back() == "< Plainstrider Menace"
        g.ns.QuestLogBack()
        g.frames(40)
        assert g.s.title == "Plainstrider Menace" and back() == home
        on("The Zhevra")
        if g.s.one:
            g.ns.Book.Side("list")
            g.frames(40)
        g.click("Centaur Bracers")
        g.frames(40)
        assert back() == home
        g.said()


def c235():
    """looked over: the longest quest there could be and one of which nothing is known, at four sizes: nothing over anything else, nothing cut short; where there is no room for the map its words go too, and a good part of the page is left to read in"""
    for full, text, W, H in ((True, 100, 0, 0), (True, 200, 0, 0), (False, 70, 620, 600), (False, 150, 760, 600)):
        for title in ("Strength of Corruption", "Errand"):
            g = Book(full=full, text=text)
            if W:
                win = g.ns.GlobeWindow()
                win = win[0] if isinstance(win, tuple) else win
                win.SetSize(win, W, H)
                win.scripts["OnSizeChanged"](win, W, H)
                g.frames(60)
            g.odd(title)
            g.frames(40)
            g.tidy()
            page, whole = g.rect(g.s.dscroll), g.rect(g.ns.Book.right)
            assert (page[3] - page[1]) > 0.22 * (whole[3] - whole[1]), ("little room to read", title, text, W, page, whole)
            g.foot()
            g.tidy()
            g.said()


def c236():
    """chapters: tabs at the book's head, each at least 22 high, none over another nor over the page's words; Your Days is a list of days and Milestones with a page each; a quest opened from elsewhere opens the quests; a chapter is stepped, read aloud and shut like the quests are"""
    for args in ({}, dict(full=False), dict(text=150), dict(full=False, text=150)):
        g = Book(**args)
        g.frames(60)
        g.days()
        g.tab("Your Days")
        assert g.c.key == "days", g.c.key
        rows, page = g.chapter()
        assert [r[0] for r in rows] == ["Today", "Yesterday", "Saturday", "12 September", "Seven Days", "Milestones"], rows
        tabs = [t for t in g.c.tabs.values() if t.shown]
        assert tabs[0].text.text == "Quests" and "Your Days" in [t.text.text for t in tabs]
        at = [g.rect(t) for t in tabs]
        assert all(b[2] <= a[0] for b, a in zip(at, at[1:])) and all(r[3] - r[1] >= 21.9 for r in at), (args, at)
        book = g.rect(g.s.book)
        assert at[0][0] > book[0] and at[-1][2] < book[2] and all(r[3] <= book[3] + 1 for r in at), (args, at, book)
        if g.c.left.shown:
            title = g.rect(g.c.left.title)
            assert all(r[1] >= title[3] - 2 for r in at), (args, at, title)
        g.pick("Yesterday") if g.c.left.shown else None
        rows, page = g.chapter()
        assert page[0] == "Yesterday" and "The Barrens" in page[7] and "Plainstrider Menace" in page, page
        assert "Wailing Caverns" in g.ns.QuestWords(True)[1]
        before = g.c.pick
        g.ns.QuestStep("down")
        g.frames(30)
        assert g.c.pick != before, before
        g.ns.QuestStep("up", None, g.lua.table(-1, "end"))
        g.frames(30)
        assert g.chapter()[1][0] == "Today", g.chapter()
        # a quest from elsewhere is a page of the quests
        g.ns.Book.Select(next(iter(g.ns.Book.quests.values())).id)
        g.frames(40)
        assert g.c.key == "quests" and g.ns.Book.right.shown and not g.c.right.shown
        g.tab("Your Days")
        g.ns.MilestonesOpen()
        g.frames(40)
        assert g.chapter()[1][0] == "Milestones" and any(w.startswith("First Flight") for w in g.chapter()[1])
        g.shut()
        g.open()
        assert g.c.key == "quests"
        assert not g.problems(), (args, g.problems())


def c237():
    """a day, a page: told in the order it went, by the parts of the day, each with the quests handed in then; a walk to and fro over an edge is one line of its zones; a day noted before its order was is told in short; the longest day is scrolled whole, no line cut"""
    for args in ({}, dict(full=False, text=150)):
        g = Book(**args)
        g.frames(60)
        g.days()
        g.ns.DiaryOpen(g.ns.Mine().days[3].day)
        g.frames(60)
        page = g.chapter()[1]
        assert page[2:] == ["3 h 25 min played", "14,820 experience", "12345c earned", "3,000 yards walked", "In The Morning", "You were in The Barrens, reached level 16 and went on through Durotar and Orgrimmar.", "You handed in 2 quests:", "Plainstrider Menace", "The Forgotten Pools",
                            "In The Afternoon", "You went to The Barrens, went into Wailing Caverns and died twice.", "In The Evening", "You handed in a quest:", "The Stagnant Oasis"], page
        g.ns.Book.Pick(g.ns.Mine().days[1].day)
        g.frames(40)
        page = g.chapter()[1]
        assert page[2] == "1,000 yards walked" and page[3] == "You were in Durotar. You reached levels 6 and 7." and page[4] == "2 Quests Handed In", page
        # over an edge and back, all day long
        day = g.ns.Mine().days[3]
        g.lua.eval("function(d) d.quests, d.levels, d.dungeons, d.zones, d.deaths = {}, {}, {}, {}, 0 end")(day)
        day.tale = g.lua.eval("function(n) local out = {} for i = 1, 300 do out[i] = { n - 86400 + i * 60, i % 7 == 0 and 'quest' or 'zone', i % 7 == 0 and 840 + i % 40 or i % 2 == 0 and 17 or 14 } end return out end")(1_790_000_000)
        g.ns.Book.Pick(day.day)
        g.frames(40)
        page = g.chapter()[1]
        assert page[7] == "You were in Durotar and The Barrens." and max(len(w) for w in page) < 90, page
        scroll = g.c.right.scroll
        seen = 0
        for _ in range(120):
            g.ns.QuestPull(-0.08)
            g.frames(2)
            T, B = g.rect(scroll)[3], g.rect(scroll)[1]
            for b in g.c.right.lines.values():
                if b.shown and b.alpha > 0:
                    r = g.rect(b)
                    assert r[3] <= T + 5 and r[1] >= B - 5, (args, r, T, B)          # (the room under a line's words)
                    seen += 1
        assert seen > 50
        assert not g.problems(), (args, g.problems())


def c238():
    """the way you went, on the day's page: its line whole in the map's frame, broken where you flew, never more than 150 pieces; a mark where you reached a level, handed in and died, named when pointed at; gone with a page that has no way; a press of it shows it on the globe"""
    for args in ({}, dict(full=False, text=150)):
        g = Book(**args)
        g.frames(60)
        g.days()
        days = g.ns.Mine().days
        g.ns.DiaryOpen(days[3].day)
        g.frames(60)
        f = g.ns.Book.dayMap
        assert f.shown and f.counts.lines == 39, f.counts.lines
        box = g.rect(f)
        says = [m.says for m in f.marks.values() if m.shown]
        assert says == ["Where you stopped", "Level 16", "You died here", "Plainstrider Menace, handed in", "Where you began"], says
        for m in f.marks.values():
            r = g.rect(m)
            assert r[0] >= box[0] - 1 and r[2] <= box[2] + 1 and r[1] >= box[1] - 1 and r[3] <= box[3] + 1 and r[2] - r[0] >= 15, (r, box)
        high = box[3] - box[1]
        page = g.rect(g.ns.Book.right)
        assert high <= (page[3] - page[1]) * 0.43, (args, high)
        # a flight is no line; a day of four hundred points is thinned
        way = g.lua.eval("function() local out = {} for i = 1, 400 do out[i] = { 1, -450 - i * 10, -2650 + 40 * math.sin(i / 9), i == 1 or i == 200 } end return out end")()
        days[3].way = way
        g.ns.Book.Refresh()
        g.frames(3)
        assert 90 < f.counts.lines <= 150, f.counts.lines
        f.scripts["OnClick"](f)
        g.frames(60)
        assert not g.ns.GlobeCovered() and g.ns.HereState().title == "Yesterday"
        g.ns.DiaryOpen("stones")
        g.frames(60)
        assert not f.shown
        days[2].way = g.lua.table()
        g.ns.DiaryOpen(days[2].day)
        g.frames(60)
        assert not f.shown and g.chapter()[1][0] == "Saturday"
        assert not g.problems(), (args, g.problems())


def c239():
    """more of a day: how long you played, what you learned and what you earned or spent, reckoned over levels, logins and loading screens, told as figures under the map; what the game hides or nothing came of is left out"""
    g = Book(before="""XP, XPMAX, COINS = 100, 1000, 5000 UnitXP = function() return XP end UnitXPMax = function() return XPMAX end GetMoney = function() return COINS end
        STUB.now = 1790000000 time = function() return STUB.now end date = function(how, t) return os.date('!' .. how, t) end""")
    g.frames(5)
    g.ns.Mine().days = None
    g.event("PLAYER_ENTERING_WORLD")

    def to(seconds, event, lua=""):
        g.stub.now += seconds
        g.lua.execute(lua)
        g.event(event)

    to(600, "PLAYER_XP_UPDATE", "XP = 400")
    to(600, "PLAYER_XP_UPDATE", "XP = 50 XPMAX = 1400")
    to(60, "PLAYER_MONEY", "COINS = 6250")
    to(60, "PLAYER_MONEY", "COINS = 6000")
    to(600, "PLAYER_ENTERING_WORLD")
    to(1500, "PLAYER_LOGOUT")
    day = g.ns.Mine().days[1]
    assert (day.played, day.xp, day.money) == (3420, 950, 1000), dict(day)
    g.ns.DiaryOpen(day.day)
    g.frames(60)
    page = g.chapter()[1]
    assert page[2:5] == ["57 min played", "950 experience", "1000c earned"], page
    words = {w.text.text if hasattr(w.text, "text") else w.text for w in g.c.right.texts.values() if w.shown}
    assert {"played", "experience", "earned"} <= words, words
    # no two figures over each other, in any size
    for args in ({}, dict(full=False), dict(text=200), dict(full=False, text=200)):
        g = Book(**args)
        g.frames(60)
        g.days()
        g.ns.DiaryOpen(g.ns.Mine().days[3].day)
        g.frames(60)
        g.ns.QuestPull(-0.3)
        g.frames(3)
        words, cut = g.written()
        boxes = [w for w in words if plain(w[0]) in ("played", "experience", "earned", "yards walked", "14,820", "3,000", "3 h 25 min")]
        for i, a in enumerate(boxes):
            for b in boxes[i + 1:]:
                assert a[3] <= b[1] + 1 or b[3] <= a[1] + 1 or a[4] >= b[2] - 2 or b[4] >= a[2] - 2, (args, a, b)
        assert not cut, (args, cut)
    # hidden by the game: nothing is said of it
    g = Book(before="UnitXP = function() return STUB.secret end UnitXPMax = UnitXP GetMoney = UnitXP")
    g.ns.DiaryOpen(None)
    g.frames(30)
    assert not any("experience" in w or "earned" in w for w in g.chapter()[1]) and not g.problems(), g.problems()


def c240():
    """milestones: each with its sign, its day and its place under it, the year where it is another, the next one you come to first; every hundredth quest is one; pressed, it is shown where it was"""
    for args in ({}, dict(full=False, text=200)):
        g = Book(before="DONE = 99 C_QuestLog.GetAllCompletedQuestIDs = function() local out = {} for i = 1, DONE do out[i] = i end return out end", **args)
        g.frames(60)
        g.days()
        now = 1_790_000_000
        g.ns.Mine().levels[2] = g.lua.table(level=20, t=now - 300 * 86400, map=1, x=2700, y=-500)
        g.event("QUEST_TURNED_IN", 844, 1, 1)
        g.lua.execute("DONE = 101")
        g.event("QUEST_TURNED_IN", 870, 1, 1)
        g.event("QUEST_TURNED_IN", 877, 1, 1)
        g.ns.MilestonesOpen()
        g.frames(60)
        page = g.chapter()[1]
        assert page[2] == "Next is level 20, 4 levels away." and page[3].startswith("100 Quests Done, 21 September"), page
        assert "Level 20, 25 November 2025, Ashenvale" in page and len([w for w in page if "Quests Done" in w]) == 1, page
        icons = [b.icon for b in g.c.right.lines.values() if b.shown]
        assert len(icons) == 5 and all(i.shown for i in icons)
        for b in g.c.right.lines.values():
            if b.shown:
                r, i, w = g.rect(b), g.rect(b.icon), g.rect(b.text)
                assert i[2] <= w[0] and r[3] - r[1] >= 22, (args, r, i, w)
        b = next(b for b in g.c.right.lines.values() if b.shown and b.words == "First Flight")
        b.scripts["OnClick"](b)
        g.frames(60)
        assert not g.ns.GlobeCovered() and g.ns.CardState().name == "First Flight"
        assert not g.problems(), (args, g.problems())


def c241():
    """your own words on a day: written on its page, kept with it, and the first line of them under it in the list; another day, a page with no note and the book shut end the writing and keep it; a day with a note stays when seven others have come, its way in fewer points"""
    for args in ({}, dict(full=False, text=150)):
        g = Book(**args)
        g.frames(60)
        g.days()
        days = g.ns.Mine().days
        name = days[3].day
        g.ns.DiaryOpen(name)
        g.frames(60)
        n = g.ns.Book.notes
        write = lambda: (n.button.scripts["OnClick"](n.button), g.frames(5))
        write()
        assert n.edit.shown and g.stub.writes is not None
        n.edit.SetText(n.edit, "The caverns with Torben and Anna. We got lost twice, and it was the best evening in weeks.")
        g.frames(260)
        assert n.edit.shown, "the page drawn anew ends the writing"
        g.ns.MilestonesOpen()
        g.frames(40)
        assert not n.edit.shown and not n.button.shown and g.stub.writes is None
        assert g.ns.NoteOf("days", name).startswith("The caverns with Torben"), g.ns.NoteOf("days", name)
        rows = [r for r in g.c.rows.values() if r.shown]
        assert [bool(r.note.shown) for r in rows] == [False, True, False, False, False, False], [r.note.shown for r in rows]
        g.ns.DiaryOpen(name)
        g.frames(40)
        assert any(w.startswith("Your note: The caverns") for w in g.chapter()[1])
        write()
        n.edit.SetText(n.edit, "The caverns.")
        g.shut()
        g.open()
        assert g.ns.NoteOf("days", name) == "The caverns." and g.stub.writes is None
        # ten more days
        long = g.lua.eval("function() local out = {} for i = 1, 300 do out[i] = { 1, -450 - i * 10, -2650, i == 1 } end return out end")()
        days[3].way = long
        for i in range(1, 11):
            g.stub.now = 1_790_000_000 + 86400 * i
            g.event("PLAYER_LEVEL_UP", 16 + i)
        kept = [d.day for d in g.ns.Mine().days.values()]
        assert len(kept) == 8 and kept[0] == name, kept
        assert 40 <= len(g.ns.Mine().days[1].way) <= 82, len(g.ns.Mine().days[1].way)
        g.ns.DiaryOpen(name)
        g.frames(40)
        assert g.chapter()[1][0] == "20 September" and g.ns.Book.dayMap.shown, g.chapter()[1]
        assert not g.problems(), (args, g.problems())


def c242():
    """done: every quest you have handed in, by the zone it belongs to, the highest level first, read a part at a time; each with a page like your own: what it asked, who gives and takes it, what it gives and its tale; from page to page and back, by the words over it, by Step Out and by gamepad; read anew when one more is done"""
    for args in ({}, dict(full=False, text=150)):
        g = Book(**args)
        g.frames(60)
        g.days()
        n = g.handed()
        g.tab("Done")
        g.frames(200)
        rows, page = g.chapter()
        assert sum(int(r[1]) for r in rows) == n and rows[-1][0] == "Other" and [r[0] for r in rows[:-1]] == sorted(r[0] for r in rows[:-1]), (n, rows)
        g.ns.Book.Pick("The Barrens")
        g.frames(40)
        rows, page = g.chapter()
        here = int(next(r[1] for r in rows if r[0] == "The Barrens"))
        assert page[:2] == ["The Barrens", "%d quests done, the highest level first" % here] and here > 20, page[:3]
        levels = [int(w.split("level ")[1]) for w in page[2:] if ", level " in w]
        assert levels == sorted(levels, reverse=True) and len(levels) == here, levels
        def line(text):
            b = next(b for b in g.c.right.lines.values() if b.shown and b.words == text)
            b.scripts["OnClick"](b)
            g.frames(40)
            return g.chapter()[1]
        page = line("Prowlers of the Barrens")
        assert page[0] == "Prowlers of the Barrens" and page[1].endswith(("done", "yours")) and "Who Gives And Takes It" in page and "The Tale" in page, page
        back = g.c.right.back
        assert back.shown and back.text.text == "< The Barrens" and g.ns.QuestBackSays() == "Back to the last page"
        other = next(b.words for b in g.c.right.lines.values() if b.shown and b.under.shown and "comes" in b.under.text)
        assert line(other)[0] == other
        assert back.text.text == "< Prowlers of the Barrens"
        g.ns.QuestLogBack()
        g.frames(40)
        assert g.chapter()[1][0] == "Prowlers of the Barrens"
        back.scripts["OnClick"](back)
        g.frames(40)
        assert g.chapter()[1][0] == "The Barrens" and g.ns.GlobeCovered()
        # from a day's page too
        g.ns.DiaryOpen(g.ns.Mine().days[3].day)
        g.frames(40)
        assert line("Plainstrider Menace")[0] == "Plainstrider Menace" and back.text.text == "< Yesterday"
        # one more done
        g.handed(16)
        g.tab("Done")
        g.frames(200)
        assert sum(int(r[1]) for r in g.chapter()[0]) > n
        assert not g.problems(), (args, g.problems())
    # none done; and without QuestieDB there is no such chapter
    g = Book(before="C_QuestLog.GetAllCompletedQuestIDs = function() return {} end")
    g.tab("Done")
    g.frames(60)
    assert g.c.left.none.shown and g.c.left.none.text == "You have handed in no quest yet.", g.c.left.none.text
    g = Book()
    g.lua.eval("function(ns) ns.LoreKnown = function() return false end end")(g.ns)
    g.ns.Book.Refresh()
    g.frames(5)
    assert [t.text.text for t in g.c.tabs.values() if t.shown] == ["Quests", "Your Days"]


def c243():
    """to pick up: the zones with quests for you now, where you are first, then the nearest; each with its quests, the nearest first, who gives them and how far, a group's apart, those for later with what they wait for; a quest read on a page before it is taken, shown on the globe or put in My Route; gone from the list when taken"""
    for args in ({}, dict(full=False, text=150)):
        g = Book(**args)
        g.frames(200)
        g.tab("To Pick Up")
        g.frames(200)
        rows, page = g.chapter()
        assert [r[0] for r in rows[:3]] == ["Where You Are", "The Barrens", "The Nearest First"] and ("Elsewhere", "") in rows, rows
        assert page[0] == "The Barrens" and "For A Group" in page and "For Later" in page, page[:4]
        n = int(rows[1][1].split()[0])
        assert page[1].startswith("%d to pick up now, " % n), (n, page[1])
        now = page[2:page.index("For A Group")]
        yards = [int(re.search(r"([\d,]+) yards", w)[1].replace(",", "")) for w in now if "yards" in w]
        assert len(yards) > 10 and yards == sorted(yards), yards
        later = page[page.index("For Later") + 1:]
        assert any("after " in w for w in later) and len(later) == 16, later
        b = next(b for b in g.c.right.lines.values() if b.shown and b.words == "Consumed by Hatred")
        b.scripts["OnClick"](b)
        g.frames(40)
        page = g.chapter()[1]
        assert page[0] == "Consumed by Hatred" and page[1].startswith("Level 20") and "Mankrik" in " ".join(page), page
        buttons = [b.GetText(b) for b in g.c.right.buttons.values() if b.shown]
        assert buttons[0] == "Show On Globe", buttons
        g.c.right.buttons[1].scripts["OnClick"](g.c.right.buttons[1])
        g.frames(40)
        assert not g.ns.GlobeCovered() and g.ns.CardState().name == "Mankrik"
        # what waits says for what
        g.ns.Book.OpenChapter("offers", None)
        g.frames(40)
        b = next(b for b in g.c.right.lines.values() if b.shown and b.under.shown and b.under.text.startswith("after ")) if g.c.right.shown else None
        if b:
            b.scripts["OnClick"](b)
            g.frames(40)
            assert any(w.startswith("For you after ") for w in g.chapter()[1]), g.chapter()[1]
        assert not g.problems(), (args, g.problems())


def c244():
    """the week: seven days up to today on one page: their ways, levels and deaths on one map, their figures in all, and a column for each day by how long you played, each as high as its time, named and pressed for its page; a clock set anew is no time played"""
    for args in ({}, dict(full=False, text=150), dict(text=200)):
        g = Book(**args)
        g.frames(60)
        g.days()
        g.ns.DiaryOpen("week")
        g.frames(60)
        page = g.chapter()[1]
        assert page[:2] == ["Seven Days", "15 September to 21 September"], page
        assert any(w.startswith("4 h 58 min") for w in page) and "17,820 experience" in page and any(w.startswith("The longest was Yesterday, 3 h 25 min") for w in page), page
        assert page[-1] == "You handed in 4 quests, reached level 16, went into Wailing Caverns and died 3 times.", page
        bars = g.ns.Book.BarsState()
        cols = list(bars.all.values())
        assert [c.under.text for c in cols] == ["Tue", "Wed", "Thu", "Fri", "Sat", "Sun", "Mon"], [c.under.text for c in cols]
        high = [g.rect(c.bar)[3] - g.rect(c.bar)[1] if c.bar.shown else 0 for c in cols]
        assert high[:4] == [0] * 4 and high[5] > high[6] > high[4] > 0 and abs(high[4] / high[5] - 1500 / 12300) < 0.03, high
        box = g.rect(bars)
        over = [g.rect(c.over) for c in cols if c.over.shown]
        assert all(a[2] <= b[0] + 1 for a, b in zip(over, over[1:])) and all(r[3] <= box[3] + 1 for r in over), (args, over, box)
        assert all(r[2] - r[0] >= 30 for r in map(g.rect, cols))
        says = [m.says for m in g.ns.Book.dayMap.marks.values() if m.shown]
        assert says == ["Level 16", "You died here"], says
        cols[5].scripts["OnEnter"](cols[5])
        cols[5].scripts["OnLeave"](cols[5])
        cols[5].scripts["OnClick"](cols[5])
        g.frames(40)
        assert g.chapter()[1][0] == "Yesterday" and not bars.shown
        g.ns.DiaryOpen("week")
        g.frames(60)
        b = g.c.right.buttons[1]
        b.scripts["OnClick"](b)
        g.frames(60)
        assert g.ns.HereState().title == "Seven Days" and not g.ns.GlobeCovered()
        before = [d.played for d in g.ns.Mine().days.values()][-1]
        g.stub.now += 9 * 3600
        g.event("PLAYER_MONEY")
        g.ns.DiaryOpen("week")
        g.frames(30)
        assert [d.played for d in g.ns.Mine().days.values()][-1] - before < 60
        assert not g.problems(), (args, g.problems())


def c245():
    """looked over: every kind of page of the four chapters, as it opens, in its middle and at its end, in five sizes: no words over others, none cut, none beyond the page; an empty log names the chapter with quests to take"""
    for full, text in ((True, 100), (False, 100), (False, 150), (True, 200), (False, 200)):
        g = Book(full=full, text=text)
        g.frames(100)
        g.days()
        g.handed(12)
        g.ns.Mine().notes = None
        days = g.ns.Mine().days
        g.lua.eval("function(mine, a) mine.notes = { days = { [a] = 'The caverns with Torben and Anna. We got lost twice, and it was the best evening in weeks.' } } end")(g.ns.Mine(), days[3].day)
        wrong = []

        def look(what):
            g.frames(40)
            for at in (0, 0.5, 1):
                s = g.c.right.scroll
                s.SetVerticalScroll(s, s.GetVerticalScrollRange(s) * at)
                g.frames(3)
                try:
                    g.tidy("... and that note you found")      # (a quest's name begins so)
                except AssertionError as e:
                    wrong.append((full, text, what, at, str(e)[:300]))

        for key, name in (("days", days[3].day), ("days", days[2].day), ("days", "week"), ("days", "stones"), ("done", "Tirisfal Glades"), ("offers", None)):
            g.ns.Book.OpenChapter(key)
            g.frames(120)
            if g.s.one:
                g.tidy()
            g.ns.Book.Pick(name or next(k for k in g.ns.Book.chapter["keys"].values()))
            look((key, name))
            if key in ("done", "offers"):
                lines = [b for b in g.c.right.lines.values() if b.shown]
                for b in (lines[0], lines[-1]):
                    g.ns.Book.Pick(g.c.pick)
                    b.scripts["OnClick"](b)
                    look((key, b.words))
        assert not wrong, "\n".join(map(str, wrong))
        assert not g.problems(), g.problems()


def c246():
    """by gamepad: the upper buttons turn to the chapter after and before, round and round; up and down the list, across the page's buttons, links and lines, each brought into view; A presses, B goes back a page and then shuts; all of it said at the foot, and the chapter read out"""
    for args in ({}, dict(full=False, text=150)):
        g = Book(**args)
        g.lua.execute(globe_hands.VOICE)
        g.stub.voices = g.lua.eval("{ { voiceID = 3 } }")
        g.stub.Fire("VOICE_CHAT_TTS_VOICES_UPDATE")
        g.frames(60)
        g.days()
        g.handed(12)
        g.ns.Kept().aloud = True
        keys = []
        for _ in range(5):
            g.pad("PADRSHOULDER", 120)
            keys.append(g.c.key)
        assert keys == ["offers", "done", "days", "quests", "offers"], keys
        g.pad("PADLSHOULDER", 40)
        g.pad("PADLSHOULDER", 60)
        assert g.c.key == "days"
        foot = {h[2]: h[1] for h in g.ns.HintsState().all.values()}
        assert foot.get("Chapters") and {"List and page", "Scroll"} <= set(foot), foot
        g.pad("PADDDOWN", 40)
        if g.s.one:
            assert not g.c.right.shown
            g.pad("PAD1", 40)
        assert g.chapter()[1][0] == "Yesterday", g.chapter()[1][0]
        # across: the button, then each quest named on the page, in view
        lit = []
        for _ in range(8):
            g.pad("PADDRIGHT", 10)
            b = g.s.book.lit
            lit.append(g.ns.QuestLit())
            if b.top and b.words:
                r, s = g.rect(b), g.rect(g.c.right.scroll)
                assert r[3] <= s[3] + 2 and r[1] >= s[1] - 2, (lit, r, s)
        assert {"Plainstrider Menace", "The Forgotten Pools", "The Stagnant Oasis", "Show On Globe", "Write A Note"} <= set(lit), lit
        while g.ns.QuestLit() != "Plainstrider Menace":
            g.pad("PADDRIGHT", 10)
        g.pad("PAD1", 60)
        assert g.chapter()[1][0] == "Plainstrider Menace"
        g.pad("PAD2", 60)
        assert g.chapter()[1][0] == "Yesterday" and g.ns.GlobeCovered()
        g.pad("PAD2", 60)
        if g.s.one:
            assert g.ns.GlobeCovered() and g.s.side == "list"
            g.pad("PAD2", 60)
        assert not g.ns.GlobeCovered()
        said = " ".join(str(w) for w in g.stub.spoken.values())
        assert "Quests Done" in said and "Your Days" in said, said[:600]
        # among the quests the links of the page too
        g.open()
        g.click("The Zhevra")
        lit = set()
        for _ in range(14):
            g.pad("PADDRIGHT", 10)
            lit.add(g.ns.QuestLit() or g.s.book.lit.title)
        links = [b.title for b in g.ns.Book.links.values() if b.shown]
        assert links and set(links) <= lit, (links, lit)
        assert not g.problems(), (args, g.problems())


def c247():
    """by mouse and keys: the wheel on a margin scrolls the page it is over; the right button goes back from every line, tab and picture as it does on the paper; the mouse's back button one page back; Tab along the page, Ctrl with left and right through the chapters, nothing moves behind the book; asked whether to abandon, Escape and back keep the quest"""
    g = Book()
    g.frames(60)
    g.days()
    g.handed(15)
    catch = lambda: g.lua.globals()["PatchwerkForeverGlobeEscape"]
    wheel = lambda x, by: (g.stub.cursor.__setitem__(1, x), g.s.book.scripts["OnMouseWheel"](g.s.book, by))
    L, B, R, T = g.rect(g.s.book)
    # the wheel, left and right, over the quests and in a chapter
    g.ns.QuestDetails(845)
    g.frames(40)
    assert not g.s.one
    left, right = g.s.scroll, g.s.dscroll
    assert right.GetVerticalScrollRange(right) > 20
    wheel(R - 20, -1)
    g.frames(5)
    at = right.GetVerticalScroll(right)
    assert at > 0 and left.GetVerticalScroll(left) == 0, at
    wheel(R - 20, 1)
    assert right.GetVerticalScroll(right) == 0
    if left.GetVerticalScrollRange(left) > 1:
        wheel(L + 20, -1)
        assert left.GetVerticalScroll(left) > 0 and right.GetVerticalScroll(right) == 0
    # asked whether to abandon: Escape, the key for back and the mouse's keep it
    look, r = g.look, g.look.r
    for how in ("escape", "back", "mouse"):
        g.s.buttons.abandon.scripts["OnClick"](g.s.buttons.abandon)
        g.frames(5)
        assert g.s.asking and g.ns.BackSays(False) == "Keep it", (how, g.s.asking, g.ns.BackSays(False), g.ns.AbandonAsked())
        if how == "escape":
            catch().Hide(catch())
        elif how == "back":
            g.key("BACKSPACE")
        else:
            g.stub.over = True
            g.stub.Fire("GLOBAL_MOUSE_DOWN", "Button4")
        g.frames(10)
        assert not g.s.asking and g.ns.GlobeCovered() and g.s.title == "The Zhevra", (how, g.s.asking, g.ns.GlobeCovered(), g.s.title)
    # Tab there, Shift-Tab back (once keys are used: Tab is the game's for the mouse's hand)
    g.key("RIGHT")
    g.key("TAB")
    one = g.ns.QuestLit()
    g.key("TAB")
    two = g.ns.QuestLit()
    g.key("TAB", shift=True)
    assert one and two and one != two and g.ns.QuestLit() == one, (one, two, g.ns.QuestLit())
    # the chapters
    here = (look.lat, look.lon, look.r)
    g.key("RIGHT", ctrl=True)
    assert g.c.key == "offers"
    g.key("RIGHT", shift=True)
    g.key("UP", ctrl=True)
    g.key("LEFT", ctrl=True)
    g.key("LEFT", ctrl=True)
    g.frames(30)
    assert g.c.key == "days" and (look.lat, look.lon, look.r) == here
    # back by the right button, from a line, a picture and a tab; then by the mouse's own
    g.pick("Yesterday")
    line = lambda: next(b for b in g.c.right.lines.values() if b.shown and "Plainstrider" in (b.words or ""))
    deep = lambda: (line().scripts["OnClick"](line(), "LeftButton"), g.frames(30), g.chapter()[1][0])[2]
    assert deep() == "Plainstrider Menace"
    b = next(b for b in g.c.right.lines.values() if b.shown)
    b.scripts["OnClick"](b, "RightButton")
    g.frames(30)
    assert g.chapter()[1][0] == "Yesterday" and g.ns.GlobeCovered()
    assert deep() == "Plainstrider Menace"
    g.stub.Fire("GLOBAL_MOUSE_DOWN", "Button4")
    g.frames(30)
    assert g.chapter()[1][0] == "Yesterday" and g.ns.GlobeCovered()
    wheel(R - 20, -1)
    s = g.c.right.scroll
    assert s.GetVerticalScroll(s) > 0 or s.GetVerticalScrollRange(s) < 1
    m = g.ns.Book.dayMap
    m.scripts["OnClick"](m, "RightButton")
    g.frames(60)
    assert not g.ns.GlobeCovered() and g.ns.GlobeWindow() is not None
    assert not g.problems(), g.problems()


def c248():
    """to be read: with Aged Paper off, so with Easy To Read, plain light paper lies over both pages, as the page comes and goes, and is away with it on; Read Aloud reads every page of every chapter whole, and the list where it lies open alone"""
    g = Book()
    g.frames(60)
    plain = g.ns.Book.plain
    lies = lambda: [round(plain[i].rec.alpha, 2) for i in (1, 2)]
    assert lies() == [0, 0], lies()
    g.ns.EasySet(True)
    g.frames(60)
    assert sorted(lies()) == [0, 0.85] if g.s.one else lies() == [0.85, 0.85], lies()
    g.ns.EasySet(False)
    g.frames(60)
    assert lies() == [0, 0] and not g.problems(), (lies(), g.problems())
    for args in ({}, dict(full=False, text=150)):
        g = Book(**args)
        g.lua.execute(globe_hands.VOICE)
        g.stub.voices = g.lua.eval("{ { voiceID = 3 } }")
        g.stub.Fire("VOICE_CHAT_TTS_VOICES_UPDATE")
        g.frames(60)
        g.days()
        g.handed(12)
        g.ns.Mine().notes = None
        g.stub.over = True                    # (the keys are the globe's while it is pointed at)

        def read(how):
            """Everything read from now to the end."""
            n = len(list(g.stub.spoken.values()))
            how()
            for _ in range(60):
                if not g.ns.Reading():
                    break
                g.stub.Fire("VOICE_CHAT_TTS_PLAYBACK_FINISHED", g.stub.utter)
            return " ".join(list(g.stub.spoken.values())[n:])

        key = lambda: g.key("R", ctrl=True)
        if g.s.one:
            g.ns.Book.Side("list")
            g.frames(60)
            words = read(key)
            assert words.startswith("Quest Log. ") and "The Zhevra" in words and "Raptor Thieves" in words, words
        for name, pick in (("days", "Yesterday"), ("days", "Seven Days"), ("days", "Milestones"), ("done", "The Barrens"), ("offers", "The Barrens")):
            g.ns.Book.OpenChapter(name)
            g.frames(60)
            if g.s.one:
                g.ns.Book.Side("list")
                g.frames(60)
                rows = [r[0] for r in g.chapter()[0]]
                words = read(key)
                assert words.startswith(g.ns.Book.chapter.title + ". " + rows[0]) and rows[-1] in words, words
            g.pick(pick)
            page = g.chapter()[1]
            button = g.c.right.read
            assert button.shown, pick
            words = read(lambda: button.scripts["OnClick"](button))
            plainer = lambda t: re.sub(r"\W+", "", t).lower()
            missing = [w for w in page if plainer(w) not in plainer(words)]
            assert len(missing) <= 0.2 * len(page) and words.startswith(pick), (pick, missing, words)
        assert not g.problems(), (args, g.problems())


def c249():
    """reviewed by others: no page or picture is hidden while it lies open, not for a moment; a day begun under an earlier version tells its first part too; a clock set back adds no second day, and a week over the clocks' change has each day once; a level reached in a dungeon is a milestone; a note is kept as you log out, and what money the game tells then is not believed. A paragraph that runs on under the page's foot shows only its whole lines, wherever the page is scrolled to, and all of them once there is room; measured anew it is as high as before"""
    for args in ({}, dict(text=130), dict(full=False, text=100)):
        g = Book(**args)
        g.frames(60)
        g.ns.QuestDetails(845)
        g.frames(40)
        cut = 0
        for what, scroll, texts in (("quest", g.s.dscroll, lambda: list(g.ns.Book.texts.values())), ("day", None, None)):
            if what == "day":
                g.days()
                g.tab("Your Days")
                g.pick("Yesterday")
                scroll, texts = g.c.right.scroll, lambda: list(g.c.right.texts.values())
            high = [(t.text, round(t.high, 2)) for t in texts() if t.shown]
            for at in range(0, int(scroll.GetVerticalScrollRange(scroll)) + 7, 7):
                scroll.SetVerticalScroll(scroll, min(at, scroll.GetVerticalScrollRange(scroll)))
                g.frames(1)
                top = scroll.GetVerticalScroll(scroll)
                foot = top + scroll.GetHeight(scroll)
                for t in texts():
                    if not t.shown or t.rec.alpha < 0.5 or t.top >= foot:
                        continue
                    line = t.high / (t.count or 1)
                    most = t.most or 0
                    if t.top + t.high > foot + 5:
                        assert most > 0 and t.top + most * line <= foot + 5.01 and t.top + (most + 1) * line > foot + 4.9, (args, what, at, t.text, t.top, t.high, most, t.count, foot)
                        cut += 1
                    else:
                        assert most == 0, (args, what, at, t.text, most)
            scroll.SetVerticalScroll(scroll, 0)
            g.frames(1)
            g.ns.Book.Refresh()
            g.frames(3)
            assert [(t.text, round(t.high, 2)) for t in texts() if t.shown] == high, (args, what)
        assert cut > 2, (args, "no paragraph ran under the foot")
        assert not g.problems(), (args, g.problems())
    # one page open, by gamepad: both answers can be reached, and nothing beside them; what was lit and is gone is not pressed
    g = Book(full=False, text=100)
    g.frames(60)
    assert g.s.one
    g.ns.Book.Side("list")
    g.click("Echeyakee")
    g.frames(40)
    g.s.buttons.abandon.scripts["OnClick"](g.s.buttons.abandon)
    g.frames(5)
    lit = []
    for _ in range(4):
        g.pad("PADDRIGHT", 5)
        lit.append(g.ns.QuestLit())
    assert set(lit) == {"Keep It", "Abandon It"}, lit
    g.pad("PAD2", 5)
    assert not g.s.asking and g.ns.QuestLit() == "Show On Globe", g.ns.QuestLit()
    # back goes to the list where the list was come from, after the globe too
    g.pad("PAD1", 60)
    assert not g.ns.GlobeCovered()
    g.pad("PAD2", 60)
    assert g.ns.GlobeCovered() and g.s.side == "page"
    g.s.back.scripts["OnClick"](g.s.back)
    g.frames(40)
    assert g.s.side == "list"
    g.click("Echeyakee")
    g.frames(40)
    m = g.ns.Book.overview
    m.scripts["OnClick"](m, "RightButton")
    g.frames(40)
    assert g.ns.GlobeCovered() and g.s.side == "list"
    # the stick pressed in moves nothing behind the book
    here = (g.look.lat, g.look.lon, g.look.r)
    g.pad("PADRSTICK", 40)
    g.pad("PADLSTICK", 40)
    assert (g.look.lat, g.look.lon, g.look.r) == here and g.ns.GlobeCovered()
    assert not g.problems(), g.problems()
    # nothing that lies open is hidden and shown again: a press or the writing on it would be lost
    g = Book()
    g.lua.execute("function STUB.Watch(f) f.hid = 0 local was = f.Hide f.Hide = function(self) if self:IsShown() then self.hid = self.hid + 1 end return was(self) end end")
    g.frames(60)
    g.days()
    g.ns.DiaryOpen("week")
    g.frames(60)
    B = g.ns.Book
    watched = [B.pages.left, B.pages.right, B.left, B.right, B.dayMap, B.BarsState()]
    for f in watched:
        g.stub.Watch(f)
    g.frames(30)
    for _ in range(3):
        B.Refresh()
        g.frames(10)
    assert [f.hid for f in watched] == [0] * 6, [f.hid for f in watched]
    # a note being written as you log out
    days = g.ns.Mine().days
    g.ns.DiaryOpen(days[3].day)
    g.frames(30)
    note = B.notes
    note.button.scripts["OnClick"](note.button)
    g.frames(30)
    assert note.writing and [f.hid for f in watched[:2]] == [0, 0]
    note.edit.SetText(note.edit, "Written to the last")
    was = days[len(days)].money
    g.lua.execute("GetMoney = function() return 0 end")
    g.event("PLAYER_LOGOUT")
    assert g.ns.NoteOf("days", days[3].day) == "Written to the last" and days[len(days)].money == was
    # the first part of a day noted by 1.17.0, and what was told since
    g.lua.eval("function(d) d.quests = { 844, 870, 845 } d.levels = { 15, 16 } d.deaths = 3 end")(days[3])
    B.Refresh()
    page = g.chapter()[1]
    at = page.index("Before That")
    assert "You reached level 15. You died once." in " ".join(page[at:at + 3]), page
    # the clock back over midnight, and on again
    n, now = len(days), g.stub.now
    g.stub.now = now - 86400
    g.event("PLAYER_LEVEL_UP", 20)
    g.stub.now = now
    g.event("PLAYER_LEVEL_UP", 21)
    assert len(g.ns.Mine().days) == n, (n, len(g.ns.Mine().days))
    g.ns.MilestonesOpen()
    g.frames(10)
    assert sum("Level 20" in w for w in g.chapter()[1]) == 1, g.chapter()[1]
    # seven days are seven dates, whatever the hour and though the clocks change on the way
    g.lua.execute("local was = date date = function(how, t) return was(how, t < STUB.now - 2 * 86400 and t + 3600 or t) end")
    for hour in range(0, 24):
        g.stub.now = now - now % 86400 + hour * 3600 + 1800
        g.ns.DiaryOpen("week")
        g.frames(2)
        under = [c.under.text for c in B.BarsState().all.values()]
        assert len(set(under)) == 7, (hour, under)
    assert not g.problems(), g.problems()


def c250():
    """the end: a sitting with the book from login to logout, by mouse, keys and gamepad in turn, leaves no error; every cycle of the run is written down with its commit, its check and something to look at in the game"""
    g = Book()
    g.frames(60)
    g.days()
    g.handed(12)
    for _ in range(4):
        g.pad("PADRSHOULDER", 40)
        for b in ("PADDDOWN", "PADDRIGHT", "PAD1", "PAD2", "PADDUP"):
            g.pad(b, 20)
            if not g.ns.GlobeCovered():
                g.ns.Set("globeQuestLog", True)
                g.frames(60)
    for k in ("RIGHT", "DOWN", "TAB", "ENTER", "BACKSPACE", "END", "HOME"):
        g.key(k, 20)
        if not g.ns.GlobeCovered():
            g.ns.Set("globeQuestLog", True)
            g.frames(60)
    g.event("QUEST_TURNED_IN", 845)
    g.event("PLAYER_DEAD")
    g.event("QUEST_LOG_UPDATE")
    g.frames(200)
    for name in ("Done", "To Pick Up", "Your Days", "Quests"):
        g.tab(name)
        g.frames(60)
    g.event("PLAYER_LOGOUT")
    assert not g.problems(), g.problems()
    g.said()
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    read = lambda f: open(os.path.join(root, f), encoding="utf-8").read()
    status, test = read("GLOBE-CYCLES-5.md"), read("GLOBE-TEST.md").split("# Globe (Thread) 1.18.0")[1]
    assert "## First: ten minutes" in test and "to do |" not in status and status.split("## End")[1].strip()
    for n in range(201, 251):
        row = re.search(r"^\| %d \| done \| .+ \| (`[0-9a-f]{7}`|\(cycle %d\)) \|$" % (n, n), status, re.M)
        assert row and "c%d" % n in globals() and (re.search(r"^\| %d \|" % n, test, re.M) or n in (249, 250)), n


def c251():
    """what is said of a quest stays inside its tooltip: on its rows, its page, its marks and its areas, in both windows and at every text size, with long names, a long note and many quests lying together; also where the game tells a text's height too low before it has drawn it; and the tooltip stays on the screen"""
    long = "The Exceedingly Long And Winding Account Of How The Caravan From Ratchet Was Lost On Its Way To The Crossroads"
    for args in (dict(), dict(text=150), dict(text=200), dict(full=False), dict(full=False, text=200)):
        g = Book(**args)
        g.frames(60)
        ns, rect = g.ns, lambda f: [float(v) for v in g.lua.globals().SHOT.Rect(f)]
        screen = g.w / g.k, g.h / g.k
        tip = ns.TipState().frame

        def inside(what):
            assert tip.IsShown(tip), ("nothing is said of", what)
            l, b, r, t = rect(tip.edge)
            low = t
            for i in range(1, tip.n + 1):
                x, y, X, Y = rect(tip.lines[i])
                assert x >= l + 5 and X <= r - 5 and y >= b + 5 and Y <= low + 0.1, (args, what, tip.lines[i].text, (x, y, X, Y), (l, b, r, t), low)
                low = y
            return l, b, r, t

        def told(what):
            # at once, and when the game has drawn it
            inside(what)
            g.frames(4)
            l, b, r, t = inside(what)
            box = rect(tip)
            assert max(abs(x - y) for x, y in zip(box, (l, b, r, t))) < 1.5, (args, what, box, (l, b, r, t))
            assert l >= -0.5 and b >= -0.5 and r <= screen[0] + 0.5 and t <= screen[1] + 0.5, (args, what, "off the screen", (l, b, r, t), screen)
        # the game tells one line's height of words it has not drawn yet
        g.lua.execute("""
            local function Late(fs)
                local high, set, since = fs.GetStringHeight, fs.SetText, 0
                fs.SetText = function(self, t) since = 0 return set(self, t) end
                fs.GetStringHeight = function(self) since = since + 1 if since <= 1 then return (select(2, self:GetFont())) * 1.1 end return high(self) end
            end
            function STUB.Late(tip) local n = 0 setmetatable(tip.lines, { __newindex = function(t, k, v) rawset(t, k, v) Late(v) end }) for _, fs in ipairs(tip.lines) do Late(fs) end end""")
        g.stub.Late(tip)
        ids = [r.id for r in ns.Book.quests.values()]
        # the rows of the list and what can be pointed at on the page
        ns.Book.Side("list") if g.s.one else None
        g.frames(30)
        n = 0
        for turn in ("list", "page"):
            if turn == "page":
                ns.Book.Select(ids[0])
                g.frames(60)
            for f in list(g.stub.frames.values()):
                s = f.scripts
                if s is None or not s["OnEnter"] or not f.IsVisible(f) or f.rec is None:
                    continue
                s["OnEnter"](f)
                if tip.IsShown(tip):
                    told(f.row and f.row.text or "a thing of the book")
                    n += 1
                s["OnLeave"](f) if s["OnLeave"] else None
                ns.TipOff()
        assert n > 12, n
        # a long name, a long note, and much to do, beside each edge of the window
        for side in ("ANCHOR_LEFT", "ANCHOR_RIGHT", "ANCHOR_TOP", "ANCHOR_BOTTOM", "ANCHOR_CURSOR"):
            for owner in (g.s.book, ns.Book.tabs[1]):
                for many in (1, 12):
                    ns.Tip(owner, side, g.lua.table(name=long, what="Quest, level 14, right for you", lines=g.lua.table(*(["Your note: " + long + ", and " + long] + ["- Zhevra Hooves of an unusual size: %d/40" % i for i in range(many)])),
                                                    does=g.lua.eval("{ 'read it', shift = 'track it, or link it in chat', right = 'what you can do with it' }")))
                    told((side, many))
        # what it tells of drawn at another scale: its words are measured at that one
        frame = g.lua.eval("function() local f = CreateFrame('Button', nil, UIParent) f:SetSize(40, 20) f:SetPoint('CENTER', UIParent, 'CENTER', 0, 0) f:SetScale(0.7) return f end")()
        frame.GetEffectiveScale = g.lua.eval("function() return 0.7 end")
        tip.at = None
        g.lua.eval("function(tip) local w = tip.lines[1].GetUnboundedStringWidth tip.lines[1].GetUnboundedStringWidth = function(self) tip.at = tip.rec.scale return w(self) end end")(tip)
        ns.Tip(frame, "ANCHOR_TOP", g.lua.table(name="The Zhevra"))
        assert abs(tip.at - 0.7) < 0.001, tip.at
        ns.TipOff()
        # on the globe: the quests' marks, and their areas where many lie together
        ns.Set("globeQuestLog", False)
        g.frames(60)
        g.lua.eval("""function(ns) local o = ns.Marks.Shown() for _, m in ipairs(o) do if type(m.quest) == 'number' then ns.TipHere({ name = m.name, what = m.what, far = '1,200 yards south-east', about = m, lines = m.lines, does = m.does }) return end end end""")(ns)
        told("a quest's mark") if tip.IsShown(tip) else None
        assert not g.problems(), g.problems()


def main(only=()):
    if not (globe_world.REAL or globe_world.INSTALLED):
        print("Globe (Thread), the book: passed over, no checkout of QuestieDB (see globe_world.py).")
        return
    globe_hands.main(only, "globe_book", "the book")


if __name__ == "__main__":
    main(sys.argv[1:])
