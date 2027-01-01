"""Globe (Thread) in everyone's hands: the checks of cycles 26 to 50 (GLOBE-CYCLES-2.md).

    python lua_globe.py hands            all of them, side by side (each has a session of its own)
    python lua_globe.py hands 26 31      only those

A session here is a player at the Crossroads with twelve quests, as globe_shot.py draws it, with real presses: a
key goes to the globe's own frame and is passed on, or not, as the game would; a gamepad button likewise.
"""
import importlib
import math
import multiprocessing
import os
import pathlib
import re
import sys
import time
import traceback

import globe_shot

# what the game binds the keys to that the globe asks for, as it comes
BOUND = r"""
STUB.bindings = { UP = 'MOVEFORWARD', DOWN = 'MOVEBACKWARD', LEFT = 'TURNLEFT', RIGHT = 'TURNRIGHT', W = 'MOVEFORWARD', SPACE = 'JUMP',
    ENTER = 'OPENCHAT', NUMPADENTER = 'OPENCHAT', TAB = 'TARGETNEARESTENEMY', ['='] = 'ACTIONBUTTON12', ['-'] = 'ACTIONBUTTON11',
    NUMPADPLUS = 'MINIMAPZOOMIN', NUMPADMINUS = 'MINIMAPZOOMOUT', ['SHIFT-UP'] = 'PREVIOUSACTIONPAGE', PAGEUP = 'CHATPAGEUP', ESCAPE = 'TOGGLEGAMEMENU',
    M = 'TOGGLEWORLDMAP' }
function GetBindingAction(key) return STUB.bindings[key] or '' end
function GetBindingKey(action) for key, what in pairs(STUB.bindings) do if what == action then return key end end end
function GetBindingText(key) return key end
"""


class Hands(globe_shot.Game):
    def __init__(self, *a, full=True, **k):
        super().__init__(*a, **k)
        self.lua.execute(BOUND)
        self.open()
        if full:
            self.ns.GlobeFull(True)
            self.frames(4)

    # ---- the keyboard
    def down(self, key, shift=False, ctrl=False):
        """The key goes down: True where the globe took it (the game did not have it)."""
        c = self.ns.KeysState().catcher
        if not (c and c.shown):
            return False
        self.stub.shift, self.stub.ctrl = shift, ctrl
        c.scripts["OnKeyDown"](c, key)
        self.stub.shift = self.stub.ctrl = False
        return not c.passes

    def up(self, key):
        c = self.ns.KeysState().catcher
        if not (c and c.shown):
            return False
        c.scripts["OnKeyUp"](c, key)
        return not c.passes

    def key(self, key, n=6, **k):
        took = self.down(key, **k)
        self.up(key)
        self.frames(n)
        return took

    # ---- the gamepad
    def pad(self, button, n=6, hold=0):
        c = self.ns.PadState().catcher
        c.scripts["OnGamePadButtonDown"](c, button)
        passed = c.passes
        if hold:
            self.frames(hold)
        c.scripts["OnGamePadButtonUp"](c, button)
        self.frames(n)
        return not passed

    def stick(self, which, x, y, n=1):
        h = self.ns.PadState().holder
        h.scripts["OnGamePadStick"](h, which, x, y, (x * x + y * y) ** 0.5)
        self.frames(n)

    # ---- the mouse
    def mouse(self, x, y):
        """The pointer at x, y points from the middle of the picture."""
        L, B, R, T = self.lua.globals().SHOT.Rect(self.view)
        self.stub.cursor[1], self.stub.cursor[2] = (L + R) / 2 + x, (B + T) / 2 + y
        self.stub.over = True
        self.frames(3)

    def click(self, button="LeftButton", n=6):
        self.view.scripts["OnMouseDown"](self.view, button)
        self.frames(1)
        self.view.scripts["OnMouseUp"](self.view, button)
        self.frames(n)

    @property
    def look(self):
        return self.ns.G.look

    def at(self):
        return (self.look.lat, self.look.lon, self.look.r)

    def said(self):
        assert not list(self.problems()), list(self.problems())


# ---------------------------------------------------------------- the cycles
def c26():
    """keys that work at once: turned, zoomed, chosen and stepped back with nothing bound, and never in the game's way"""
    g = Hands()
    ns, look = g.ns, g.look
    ns.GlobeFull(False)
    g.stub.over = False
    g.frames(4)
    # in its window, the pointer elsewhere: every key is the game's
    for key in ("UP", "LEFT", "PAGEUP", "ENTER", "SPACE", "TAB", "W", "HOME"):
        assert not g.key(key), (key, "is taken though the globe is not meant")
    # over it: those that turn and zoom are the globe's, those of the game's stay
    g.mouse(40, 40)
    for key in ("ENTER", "SPACE", "TAB", "W", "=", "1", "ESCAPE"):
        assert not g.key(key), (key, "is taken from who uses the mouse")
    was = g.at()
    assert g.down("RIGHT")
    g.frames(10)
    assert look.lon > was[1] + 0.02, "the arrow does not turn it"
    assert g.up("RIGHT"), "the game heard a key let go of that it never had"
    g.frames(60)                          # (it may come to rest on a mark: cycle 29)
    on = look.lon
    g.frames(10)
    assert abs(look.lon - on) < 1e-6 and ns.KeysState().held == 0, "it turns on"
    r = look.r
    assert g.down("PAGEUP") and (g.frames(20), g.up("PAGEUP")) and look.r > r * 1.3
    r = look.r
    assert g.down("DOWN", shift=True), "Shift and down is not taken"
    g.frames(20)
    assert g.up("DOWN") and look.r < r / 1.15, ("Shift and down does not zoom out", r, look.r)
    # keys are used now: the rest work too; but none that casts
    assert ns.Using() == "keys"
    assert not g.key("="), "a key that casts is taken"
    g.lua.execute("STUB.bindings['='] = nil")
    assert g.key("=")
    assert not g.key("W"), "a letter is taken"
    g.go(-450, -2590, 900)
    g.key("LEFT", 1)
    r = look.r
    assert g.key("ENTER", 60) and look.r > r * 1.2, "Enter does not go to the zone"
    assert g.key("BACKSPACE", 60) and look.r < 3000
    assert g.key("SPACE") and ns.ListState().title == "Globe", "Space does not open the menu"
    before = ns.HereLine().text
    was = g.at()
    assert g.key("DOWN") and ns.HereLine().text != before and g.at() == was, "an arrow does not step through the list"
    assert g.key("SPACE") and not ns.ListState().open
    assert g.key("TAB", 40)
    # bound to something of the globe's: the binding does it
    g.lua.execute("STUB.bindings.HOME = 'PATCHWERKFOREVER_GLOBE_FULL'")
    assert not g.key("HOME") and ns.GlobeKeyName("FULL") == "HOME" and ns.GlobeKeyName("ZOOM") is None
    # the words name the keys there are
    assert ns.PressWord() == "ENTER" and ns.GlobeKeyName("BACK") == "BACKSPACE"
    ns.Welcome()
    g.key("LEFT")
    lines = [r.text.text for r in ns.WelcomeState().panel.rows.values()]
    assert "arrow keys" in lines[0] and "PAGEUP" in lines[1] and "PAGEDOWN" in lines[1] and "ENTER" in lines[2] and "TAB" in lines[4], lines
    # the pointer moved: the mouse is used again, and Enter opens the chat again
    g.mouse(-300, -200)
    assert ns.Using() == "mouse" and not g.key("ENTER")
    # used last, but then the pointer goes to the world, or the mouse is pressed there: Tab targets again
    ns.GlobeFull(False)
    for away in ("moved", "pressed"):
        g.mouse(0, 0)
        g.key("LEFT")
        assert ns.Using() == "keys" and g.key("TAB", 60)
        g.stub.over = False
        if away == "moved":
            g.stub.cursor[1] = g.stub.cursor[1] + 500
        else:
            g.lua.execute("function IsMouseButtonDown() return true end")
        g.frames(3)
        g.lua.execute("IsMouseButtonDown = nil")
        assert ns.Using() == "mouse" and not g.key("TAB") and not g.key("LEFT"), away
    ns.GlobeFull(True)
    g.mouse(0, 0)
    g.key("LEFT")
    # a fight: a key held is let go of, and all are the game's
    g.down("LEFT")
    g.stub.Fire("PLAYER_REGEN_DISABLED")
    g.stub.combat = True
    lon = look.lon
    g.frames(10)
    assert abs(look.lon - lon) < 1e-6 and not g.key("LEFT") and not ns.KeysState().on
    g.stub.combat = False
    g.stub.Fire("PLAYER_REGEN_ENABLED")
    assert g.key("LEFT")
    # turned off, or the globe shut: nothing is heard
    g.set("globePad", False)
    assert not g.key("LEFT") and ns.GlobeKeyName("BACK") is None
    g.set("globePad", True)
    ns.Toggle(False)
    g.frames(5)
    assert not ns.KeysState().on
    g.said()


def c27():
    """what each button does now: a line at the foot, for the buttons and the keys, on the globe, a mark, a card, in a list and in the book"""
    g = Hands()
    ns, look = g.ns, g.look

    def line():
        g.frames(20)
        return {k: w for k, w in ((o[1], o[2]) for o in ns.HintsState().shown.values())}
    g.mouse(0, 0)
    assert not line(), "there though the mouse is used"
    # keys, on the whole globe: a zone in the middle to go to; nothing to go back to
    globe_shot.whole(g)
    g.set("globeQuests", False)
    g.set("globeQuestAreas", False)
    g.key("LEFT", 1)
    said = line()
    assert said["ENTER"].startswith("Go to ") and "BACKSPACE" not in said and said["Arrows"] == "Turn" and said["SPACE"] == "Menu", said
    assert said["PAGEUP, PAGEDOWN"] == "Zoom" and said["CTRL-F"] == "Find a place", said
    g.key("ENTER", 60)
    said = line()
    assert said["ENTER"] == "Closer" and said["BACKSPACE"] == "Step out", said
    # a key of one's own is the one named
    g.lua.execute("STUB.bindings.N = 'PATCHWERKFOREVER_GLOBE_NEXT'")
    assert line()["N"] == "Next mark"
    # a mark: what it does; a card: led there
    g.go(-2384.1, -1880.9, 3200)
    ns.GlobeKey("next")
    g.frames(40)
    said = line()
    assert ns.Marks.Hot() and said["ENTER"] == "How to get there", (said, ns.Marks.State().hot)
    g.key("ENTER")
    said = line()
    assert said["ENTER"] == "Take Me There" and said["BACKSPACE"] == "Close", said
    g.key("BACKSPACE")
    # the gamepad: its own buttons, by what is printed on them
    g.pad("PADDDOWN")
    said = line()
    assert said["Button 1"] == "Choose it" and said["Button 2"] == "Close the menu" and "ENTER" not in said, said
    g.lua.execute("C_GamePad = { GetDeviceMappedState = function() return { labelStyle = 'Shapes' } end }")
    g.pad("PAD1")
    said = line()
    assert said["Cross"] and said["Circle"] == "Back", said
    g.pad("PAD2")
    g.pad("PAD2")
    ns.Set("globeQuestLog", True)
    g.pad("PADDDOWN", 20)
    said = line()
    assert said["Cross"] == "Show On Globe" and said["Circle"] == "Close the book", said
    g.pad("PADDRIGHT")
    assert line()["Cross"] == "Route To Quest"
    g.pad("PAD2", 30)
    # it lies in the foot: on no button, never outside the window, at any size of window and of text
    rect = lambda f: [float(v) for v in g.lua.globals().SHOT.Rect(f)]
    for full, w, h in ((True, 0, 0), (False, 840, 664), (False, 420, 464)):
        ns.GlobeFull(full)
        window = ns.GlobeWindow()[0]
        if w:
            window.SetSize(window, w, h)
        for size in (100, 160):
            g.set("globeTextSize", size)
            g.frames(10)
            L, B, R, T = rect(ns.HintsState().frame)
            wl, wb, wr, wt = rect(window)
            _, vb, _, _ = rect(g.view)
            assert ns.HintsState().shown[1], ("nothing said", w, size)
            assert L >= wl and R <= wr and B >= wb and T <= vb + 0.5, ("out of the foot", w, size, (L, B, R, T), (wl, wb, wr, vb))
            for b in ns.BarState().buttons.values():
                if b.frame.shown:
                    l, bo, r, t = rect(b.frame)
                    assert l >= R or r <= L or bo >= T or t <= B, ("on a button", w, size, b.words)
    # a fight: nothing of what the buttons did
    g.stub.Fire("PLAYER_REGEN_DISABLED")
    g.stub.combat = True
    g.frames(12)
    assert [o[1] for o in ns.HintsState().shown.values()][0] == "Fight"
    g.said()


def c28():
    """a button or key held goes on through a list, to its end and no further; a page at a time, and to the first and last"""
    g = Hands()
    ns = g.ns

    def sel():
        g.frames(2)
        return ns.HereSel()

    def held(press, let, secs):
        press()
        g.frames(int(secs / 0.016) + 1)
        let()
        at = sel()
        g.frames(40)
        assert sel() == at, "it goes on after it was let go of"
        return at
    down = lambda b: ns.PadState().catcher.scripts["OnGamePadButtonDown"](ns.PadState().catcher, b)
    up = lambda b: ns.PadState().catcher.scripts["OnGamePadButtonUp"](ns.PadState().catcher, b)
    # a long list: the zones to go to
    g.pad("PADDDOWN")
    ns.GoToMenu(g.view)
    g.frames(4)
    while ns.HereLine().text != "Kalimdor":
        g.pad("PADDDOWN", 2)
    g.pad("PAD1")
    n = ns.HereState().count
    assert n > 20, (n, ns.ListState().title)
    first = sel()
    # tapped: one; held: many, and faster the longer
    g.pad("PADDDOWN", 1)
    assert sel() == first + 1
    a = held(lambda: down("PADDDOWN"), lambda: up("PADDDOWN"), 0.9)
    assert first + 5 <= a <= first + 9, a
    b = held(lambda: down("PADDDOWN"), lambda: up("PADDDOWN"), 1.8)
    assert b - a >= 14 or b == n, (a, b)
    last = held(lambda: down("PADDDOWN"), lambda: up("PADDDOWN"), 4)
    assert last == n, ("held, it went round", last, n)
    g.pad("PADDDOWN", 1)
    assert sel() == first, "tapped at the end it goes round, as ever"
    # the shoulders: a page; not beyond the ends; and theirs again where there is no list
    g.pad("PADRSHOULDER")
    page = sel() - first
    assert 5 <= page < n - 2, page
    g.pad("PADLSHOULDER")
    assert sel() <= first + 1, sel()
    # the same with keys
    g.key("DOWN")
    at = sel()
    g.key("PAGEDOWN")
    r = g.look.r
    assert sel() - at == page and g.look.r == r, "Page Down zooms under the list"
    g.key("END")
    assert sel() == n
    g.key("HOME")
    assert sel() == first
    c = held(lambda: g.down("DOWN"), lambda: g.up("DOWN"), 0.9)
    assert c > first + 4
    said = {o[1]: o[2] for o in ns.HintsState().all.values()}
    assert said["PAGEUP, PAGEDOWN"] == "A page"
    # a fight lets go
    g.down("DOWN")
    g.stub.Fire("PLAYER_REGEN_DISABLED")
    at = sel()
    g.frames(60)
    assert sel() == at
    g.stub.Fire("PLAYER_REGEN_ENABLED")
    while ns.ListState().open:
        g.pad("PAD2")
    # the quest log
    ns.Set("globeQuestLog", True)
    g.frames(30)
    g.pad("PADDDOWN", 10)
    was = ns.QuestLogState().picked
    g.pad("PADRSHOULDER", 10)             # (the upper buttons turn the chapters, there and back)
    assert ns.QuestLogState().picked == was and ns.ChapterState().key != "quests"
    g.pad("PADLSHOULDER", 10)
    g.pad("PADDDOWN", 10)
    on = ns.QuestLogState().picked
    g.key("END", 10)
    end = ns.QuestLogState().picked
    held(lambda: down("PADDDOWN"), lambda: up("PADDDOWN"), 3)
    assert ns.QuestLogState().picked == end and len({was, on, end}) >= 2, (was, on, end)
    g.key("HOME", 10)
    assert ns.QuestLogState().picked != end
    g.said()


def c29():
    """a cross that finds things: seen on any ground, slower over a mark, drawn to the one it is all but on, and told what it is on"""
    g = Hands()
    ns, look, marks = g.ns, g.look, g.ns.Marks
    ns.Set("globeTextSize", 100)
    g.go(-2384.1, -1880.9, 6000)          # Camp Taurajo's flight master
    g.key("LEFT", 1)
    g.frames(60)

    def near(what="Taurajo"):
        g.frames(1)
        for m in marks.Shown().values():
            if what in (m.name or ""):
                return m
    m = near()
    assert m, [x.name for x in marks.Shown().values()][:9]
    # four arms, each with a dark edge wider than itself
    arms = ns.CrossState().arms
    assert len(arms) == 4 and all(a.edge.GetWidth(a.edge) > a.bar.GetWidth(a.bar) and a.edge.GetHeight(a.edge) > a.bar.GetHeight(a.bar) for a in arms.values())
    cross = g.ns.G.Frames()[3]
    side = lambda: cross.GetWidth(cross)
    assert side() >= 30, side()

    def drive(secs, way="RIGHT"):
        g.stick("Left", 0.75 if way == "RIGHT" else -0.75, 0.0, max(1, int(secs / 0.016)))
        g.stick("Left", 0.0, 0.0, 1)
    # beside a mark: let go of all but on it, it goes to it; a good way off, it stays
    def off(px):
        """the globe turned so that the mark lies px points right of the cross"""
        g.ns.G.GlideTo(near().p, look.r)
        g.frames(80)
        lat, lon = look.lat, look.lon
        look.lon = lon - px / look.r / __import__("math").cos(lat)
        g.ns.G.Changed()
        g.frames(2)
        return lon
    lon = off(60)
    drive(0.14)
    g.frames(60)
    assert abs(look.lon - lon) * look.r < 1.5, ("not drawn to the mark", (lon - look.lon) * look.r)
    assert marks.Hot() and "Taurajo" in marks.Hot().name and ns.CrossState().on and "Taurajo" in g.stub.tip.title
    wide = ns.CrossState().open
    assert wide >= marks.Hot().shown / 2, "the arms stand on the mark"
    lon = off(150)
    drive(0.05)
    g.frames(60)
    assert (lon - look.lon) * look.r > 90 and not ns.CrossState().on and ns.CrossState().open < wide, "drawn from afar"
    # set out from a mark, a little to its side is a place too
    lon = off(0)
    assert marks.Hot()
    drive(0.06, "LEFT")
    g.frames(60)
    assert 12 < (lon - look.lon) * look.r < 40, ("back on the mark", (lon - look.lon) * look.r)
    # slower over it: held right past it, the steps are shorter there, and as long again after
    lon = off(70)
    g.stick("Left", 0.8, 0.0, 0)
    steps = []
    for _ in range(40):
        a = look.lon
        g.frames(1)
        steps.append(((lon - look.lon) * look.r, look.lon - a))
    g.stick("Left", 0.0, 0.0, 0)
    g.frames(60)
    over, before, after = [s for d, s in steps if abs(d) < 8], [s for d, s in steps if d > 35], [s for d, s in steps if d < -35]
    assert over and before and after and max(over) < 0.6 * min(before) and min(after) > 1.6 * max(over), steps
    # as large as the text is, and at once with Reduce Motion
    was = side()
    g.set("globeTextSize", 160)
    g.frames(40)
    assert side() > was
    g.set("globeStill", True)
    off(60)
    drive(0.14)
    g.frames(3)
    assert marks.Hot()
    # the mouse: no cross, no pull
    g.set("globeStill", False)
    g.mouse(200, 100)
    g.frames(5)
    assert not cross.shown
    g.said()


def c30():
    """back and forth between marks: the one to the left and right by where they lie, back the way it came, and Shift-Tab to the one before"""
    g = Hands()
    ns, look, marks = g.ns, g.look, g.ns.Marks
    for off in ("globeQuests", "globeQuestAreas", "globePlaces", "globeRares", "globeMe"):
        g.set(off, False)
    g.go(-441.8, -2596.1, 2600)          # the Crossroads: Taurajo lies south, Ratchet south-east, Thunder Bluff west
    g.key("LEFT", 1)
    g.frames(60)

    def on():
        m = marks.Hot()
        return m and m.name

    def names():
        return [m.name for m in marks.Shown().values() if m.name and not m.under]
    # every way there is: right goes to one that lay to the right, and left from there comes back
    g.key("TAB", 90)
    here, went = on(), 0
    assert here, names()
    for hands in ("pad", "keys"):
        for way, back, sign in (("RIGHT", "LEFT", 1), ("LEFT", "RIGHT", -1)):
            press = (lambda w: g.pad("PAD%sSHOULDER" % w[0], 90)) if hands == "pad" else (lambda w: g.key(w, 90, shift=True))
            where = {m.name: m.sx for m in marks.Shown().values() if m.name}
            a = on()
            press(way)
            b = on()
            if b and b != a:
                went += 1
                assert where[b] * sign > 0, (a, way, b, where[b])
                press(back)
                assert on() == a, (a, way, b, back, on())
    assert went >= 2, (went, here, names())
    # a chain of them, and all the way back with Shift-Tab
    chain = [on()]
    for _ in range(4):
        g.key("TAB", 90)
        chain.append(on())
    assert len(set(chain)) >= 4, chain
    for name in reversed(chain[:-1]):
        g.key("TAB", 90, shift=True)
        assert on() == name, (name, on(), chain)
    # one press more: what can be done with it
    g.key("ENTER", 10)
    assert ns.CardState().shown, "nothing to be done with it"
    g.key("BACKSPACE", 10)
    # none that way: the globe turns on
    g.go(0, 6000, 2600)                  # out at sea
    g.key("LEFT", 1)
    g.frames(60)
    lon = look.lon
    g.key("RIGHT", 90, shift=True)
    assert look.lon > lon + 0.02, "it does not turn on"
    said = {o[1]: o[2] for o in ns.HintsState().all.values()}
    assert said["SHIFT-LEFT, SHIFT-RIGHT"] == "Mark left, right"
    g.said()


def c31():
    """a card you can press: its first button lit as it opens, left and right along them, and the press the globe's again once it is steered away from"""
    g = Hands()
    ns, look = g.ns, g.look
    card = ns.CardState

    def open():
        g.go(-2384.1, -1880.9, 3200)
        ns.CardClose()
        ns.GlobeKey("next")
        g.frames(60)
    for hands in ("pad", "keys"):
        press = (lambda: g.pad("PAD1", 20)) if hands == "pad" else (lambda: g.key("ENTER", 20))
        way = (lambda w: g.pad("PADD" + w)) if hands == "pad" else g.key
        ns.PinClear()
        open()
        (g.pad("PADLTRIGGER", 3), g.go(-2384.1, -1880.9, 3200)) if hands == "pad" else None
        press()
        c = card()
        assert c and c.lit == "lead" and c.buttons.lead.isLit and c.buttons.lead.framed[1].shown is not False, (hands, c and c.lit)
        # along the buttons, round, and the globe does not turn meanwhile
        was = g.at()
        seen = []
        for _ in range(4):
            way("RIGHT")
            seen.append(card().lit)
        assert seen == ["route", "keep", "share", "lead"] and g.at() == was, (hands, seen)
        way("LEFT")
        assert card().lit == "share" and not c.buttons.lead.isLit
        said = {o[1]: o[2] for o in ns.HintsState().all.values()}
        assert said["Button 1" if hands == "pad" else "ENTER"] == "Share", said
        # Share opens as a list that can be stepped through, with no mouse; back, and the card is as it was
        press()
        assert ns.ListState().open and ns.ListState().title == "Share", (hands, ns.ListState().title)
        g.pad("PAD2") if hands == "pad" else g.key("BACKSPACE")
        assert not ns.ListState().open and card().lit == "share"
        # Take Me There: the pin; another button comes and can be reached
        way("RIGHT")
        press()
        assert g.stub.pin and card().lit == "lead" and card().buttons.lead.text == "Stop Leading Me"
        way("LEFT")
        assert card().lit == "clear"
        press()
        assert not g.stub.pin and card().lit == "lead", "lit on a button that is gone"
        # steered away from: the light goes out, and the press is the globe's
        if hands == "pad":
            g.stick("Left", 0.0, 1.0, 20)
            g.stick("Left", 0, 0, 5)
        else:
            g.down("UP")
            g.frames(20)
            g.up("UP")
            g.frames(5)
        assert ns.CardPress() is None and (card() is None or not card().buttons.lead.isLit), hands
        ns.CardClose()
    # by the mouse, nothing is lit
    g.mouse(300, 200)
    ns.Card(g.lua.table(name="Here", map=1413, x=0, y=0, p=ns.Marks.Where(1, -2384.1, -1880.9)))
    g.frames(3)
    assert card() and card().lit is None
    g.said()


def c32():
    """every main part one press away: Where I Am, the whole globe, the quest log and What Is Here, there and back"""
    g = Hands()
    ns, look = g.ns, g.look
    near = lambda a, b: all(abs(x - y) < 2e-2 * max(1, abs(y)) for x, y in zip(a, b))
    for hands in ("pad", "keys"):
        press = dict(me="PADLSTICK", whole="PADRSTICK", quests="PADDLEFT", here="PADDRIGHT", back="PAD2") if hands == "pad" else \
            dict(me="HOME", whole="END", quests="CTRL-L", here="CTRL-H", back="BACKSPACE")

        def do(what, n=100):
            b = press[what]
            return g.pad(b, n) if hands == "pad" else g.key(b[-1] if b.startswith("CTRL") else b, n, ctrl=b.startswith("CTRL"))
        g.go(-5400, -2500, 3000)
        g.stick("Left", 0, 0) if hands == "pad" else g.key("UP", 60)
        was = g.at()
        # me, and back; the whole globe, and back
        do("me")
        me = g.at()
        assert not near(me, was)
        do("me")
        assert near(g.at(), was), (hands, g.at(), was)
        do("whole")
        assert ns.G.Whole(), hands
        do("whole")
        assert near(g.at(), was), (hands, g.at(), was)
        # looked round since: the next press is a new one
        do("whole")
        do("me")
        assert near(g.at()[:2], me[:2])
        do("me")
        assert ns.G.Whole()
        # the quest log, and shut
        do("quests", 30)
        assert ns.QuestLogState().open
        do("back", 30)
        assert not ns.QuestLogState().open
        # What Is Here: its first line lit at once; back lets go of it, and the same press puts it away
        g.go(-441.8, -2596.1, 2600)
        do("here", 10)
        assert ns.HereState().shown and ns.HereLine() and ns.HereLine().click, hands
        do("back", 10)
        assert ns.HereState().shown and not ns.HereLine()
        do("here", 10)
        assert not ns.HereState().shown, hands
    g.said()


def c33():
    """a place found without a keyboard: letters picked from a grid, only those that lead somewhere, by gamepad and by mouse"""
    g = Hands()
    ns, look = g.ns, g.look
    st = ns.LettersState
    text = lambda: ns.FindBox().edit.text
    g.pad("PADLTRIGGER", 60)
    ns.FindAPlace()
    g.frames(3)
    assert st().on and st().cells[1].framed, "no letters for a gamepad"

    def to(c):
        """by the shortest way a person would go: down to the row, then along it"""
        n = 0
        cells = list(st().letters.values())
        while st().at != c and n < 30:
            here, there = cells.index(st().at), cells.index(c)
            g.pad("PADDDOWN" if here // 7 != there // 7 and n < 5 else "PADDRIGHT" if there > here else "PADDLEFT", 1)
            n += 1
        assert st().at == c, (c, st().at)
        return n
    pressed = 0
    for c in "cross":
        pressed += to(c) + 1
        g.pad("PAD1", 1)
    assert text() == "cross" and ns.FindState().list[1].name.startswith("Crossroads"[:5]) or "Crossroads" in ns.FindState().list[1].name, (text(), ns.FindState().list[1].name)
    assert pressed < 40, pressed
    # only what leads somewhere: a letter that does not is passed over and cannot be pressed
    live = {c for c, on in zip(st().letters.values(), st().live.values()) if on}
    assert live and "q" not in live and "back" in live, live
    dead = [i for i, c in st().letters.items() if c == "q"][0]
    st().cells[dead].scripts["OnClick"](st().cells[dead])
    assert text() == "cross"
    # taken back, a letter at a time
    g.pad("PADDUP", 1)
    g.pad("PAD2", 1)
    assert text() == "cros"
    said = {o[1]: o[2] for o in ns.HintsState().all.values()}
    assert said["Button 3"].startswith("Go to ") and said["Button 2"] == "Take a letter back", said
    # the shoulders choose from the list, the third button goes there
    names = [o.name for o in ns.FindState().list.values()]
    if len(names) > 1:
        g.pad("PADRSHOULDER", 1)
        assert ns.FindState().at == 2
        g.pad("PADLSHOULDER", 1)
    g.pad("PAD3", 90)
    assert not ns.FindState().shown and ns.FindState().found.name == names[0], names
    # an apostrophe or a dash writes itself; back takes it with the letter
    names = [o.low for o in ns.FindBox().all.values() if "'" in o.low.split(" ")[0]]
    if names:
        name = sorted(names)[0]
        ns.FindAPlace()
        for c in name[:name.index("'")]:
            to(c)
            g.pad("PAD1", 1)
        assert text().startswith(name[:name.index("'")]), (name, text())
    # nothing written: back closes; and then the shoulders are the marks' again
    ns.FindAPlace()
    g.frames(2)
    g.pad("PAD2")
    assert not ns.FindState().shown and not st().on
    # the mouse: no letters, till its button is pressed; and they stay
    g.mouse(300, -200)
    ns.GlobeByMouse()
    ns.FindAPlace()
    assert not st().on
    abc = ns.FindBox().abc
    abc.scripts["OnClick"](abc)
    assert st().on and not st().cells[1].isLit
    b = st().cells[18]
    b.scripts["OnClick"](b)
    assert text() == "r"
    ns.FindBox().Hide(ns.FindBox())
    ns.FindAPlace()
    assert st().on
    # and it lies in the picture, at any size of it and of the text
    rect = lambda f: [float(v) for v in g.lua.globals().SHOT.Rect(f)]
    ns.GlobeFull(False)
    window = ns.GlobeWindow()[0]
    for h, size in ((464, 100), (464, 130), (664, 160)):
        window.SetSize(window, 640, h)
        g.set("globeTextSize", size)
        g.frames(5)
        ns.FindAPlace()
        b.scripts["OnClick"](b)
        g.frames(2)
        low = min(rect(r)[1] for r in ns.FindBox().rows.values() if r.one)
        assert low >= rect(g.view)[1] - 1, (h, size, low, rect(g.view)[1])
        assert sum(1 for r in ns.FindBox().rows.values() if r.one) >= 2
    g.said()


def c34():
    """sticks that are fast and fine: slow near the middle, quick at the rim, one speed on the screen at every zoom, both at once, a worn one kept still; a tapped key a nudge"""
    g = Hands()
    ns, look = g.ns, g.look
    g.set("globeStill", True)
    for off in ("globeQuests", "globeQuestAreas", "globePlaces", "globeRares", "globeMe"):
        g.set(off, False)

    def speed(x, y=0.0, n=20):
        """points a second on the screen, at a place with no mark near"""
        lat, lon = look.lat, look.lon
        g.stick("Left", x, y, n)
        g.stick("Left", 0.0, 0.0, 0)
        d = __import__("math").hypot((look.lon - lon) * __import__("math").cos(lat), look.lat - lat) * look.r * 4 / 3 / (n * 0.016)      # (seen from four radii off)
        g.frames(60)
        return d
    g.go(0, 6000, 6000)
    slow, half, full = speed(0.3), speed(0.6), speed(1.0)
    assert 5 < slow < 0.12 * full and half < 0.5 * full and full > 700, (slow, half, full)
    # by how far out it is, not by its way: slantwise is no faster, and a hair aside of straight is not swallowed
    slant = speed(0.7071, 0.7071)
    assert 0.8 * full < slant < 1.1 * full, (slant, full)
    lat = look.lat
    g.stick("Left", 0.9, 0.12, 20)
    g.stick("Left", 0.0, 0.0, 1)
    assert look.lat > lat, "a slant of the stick is lost"
    # the same on the screen at every zoom
    for r in (900, 12000):
        g.go(0, 6000, r)
        there = speed(1.0)
        assert abs(there / full - 1) < 0.25, (r, there, full)
    # both at once
    g.go(0, 6000, 3000)
    lon, r = look.lon, look.r
    h = ns.PadState().holder
    h.scripts["OnGamePadStick"](h, "Left", 0.8, 0.0, 0.8)
    g.stick("Right", 0.0, 0.8, 20)
    assert look.lon > lon + 0.02 and look.r > r * 1.1
    g.stick("Right", 0.0, 0.0, 0)
    g.stick("Left", 0.0, 0.0, 60)
    # a worn stick that stands aside at rest: after a moment that is its rest, and from there it still works
    g.stick("Left", 0.25, 0.0, 280)
    lon = look.lon
    g.frames(100)
    assert abs(look.lon - lon) < 1e-9, "a worn stick turns the globe for ever"
    g.stick("Left", 1.0, 0.0, 10)
    assert look.lon > lon
    # (held a little out by a hand, which is never so still, it goes on)
    g.stick("Left", 0.0, 0.0, 30)
    lon = look.lon
    for i in range(80):
        g.stick("Left", 0.3 + (0.03 if i % 2 else 0), 0.0, 5)
    here = look.lon
    g.stick("Left", 0.33, 0.0, 5)
    assert look.lon > here > lon, "a stick held by hand was taken for a worn one"
    g.stick("Left", 0.0, 0.0, 30)
    # keys: a tap is a nudge; held, it quickens
    lon = look.lon
    g.down("RIGHT")
    g.frames(4)                           # (a tap: a fifteenth of a second)
    g.up("RIGHT")
    g.frames(5)
    nudge = (look.lon - lon) * look.r
    assert 0 < nudge < 16, nudge
    g.down("RIGHT")
    g.frames(5)
    a = look.lon
    g.frames(1)
    first = look.lon - a
    g.frames(60)
    a = look.lon
    g.frames(1)
    assert look.lon - a > 2.2 * first, (look.lon - a, first)
    g.up("RIGHT")
    g.said()


def c35():
    """one button of the mouse is enough: back, closer, further and four arrows at the foot; a click a step, held it goes on"""
    g = Hands(full=False)
    ns, look = g.ns, g.look
    g.set("globeQuests", False)
    g.set("globeQuestAreas", False)
    knob = lambda k: ns.KnobsState()[k]

    def click(k, n=80):
        b = knob(k)
        assert b.shown, (k, "is not there")
        b.scripts["OnMouseDown"](b, "LeftButton")
        g.frames(4)
        b.scripts["OnMouseUp"](b, "LeftButton")
        g.frames(n)
    globe_shot.Game.open(g)
    ns.GlobeFull(False)
    g.mouse(100, 100)
    g.frames(30)
    assert ns.G.Whole() and knob("back").enabled is False and knob("out").enabled is False, "there is nothing to go back from"
    # closer, twice, and all the way out again by back
    r = look.r
    click("in")
    assert 1.5 < look.r / r < 1.7, look.r / r
    click("in")
    click("back")
    click("back")
    g.frames(60)
    assert ns.G.Whole(), look.r
    # every arrow turns its way, a step; and the other brings it back
    g.go(-1500, -2600, 2000)
    for a, b, axis, sign in (("right", "left", "lon", 1), ("up", "down", "lat", 1)):
        was = look[axis]
        click(a)
        step = (look[axis] - was) * sign * look.r
        assert step > 60, (a, step)
        click(b)
        assert abs(look[axis] - was) * look.r < 0.15 * step, (b, step, abs(look[axis] - was) * look.r)
        assert ns.Using() == "mouse" and not ns.G.Frames()[3].shown
    # held, it goes on until it is let go of, wherever that is
    b = knob("right")
    was = look.lon
    b.scripts["OnMouseDown"](b, "LeftButton")
    g.frames(60)
    far = look.lon - was
    g.frames(30)
    assert look.lon - was > 1.3 * far > 0
    b.scripts["OnMouseUp"](b, "LeftButton")
    was = look.lon
    g.frames(30)
    assert abs(look.lon - was) < 1e-9
    # what else there is to go back from: a list, a card, the quest log
    ns.Set("globeQuestLog", True)
    g.frames(30)
    assert knob("back").enabled is not False
    click("back")
    assert not ns.QuestLogState().open
    ns.Card(g.lua.table(name="Here", p=ns.G.Under(0, -ns.G.Lift())))
    g.frames(3)
    r = look.r
    click("back")
    assert not ns.CardState() and look.r == r, (ns.CardState() and ns.CardState().shown, look.r, r)
    # with keys the foot says what they do; the pointer moved, the knobs are there again
    g.key("LEFT", 20)
    assert not knob("in").shown and ns.HintsState().frame.shown
    g.mouse(-200, 0)
    g.frames(20)
    assert knob("in").shown and not ns.HintsState().frame.shown
    # in the foot, on nothing, at any width
    rect = lambda f: [float(v) for v in g.lua.globals().SHOT.Rect(f)]
    window = ns.GlobeWindow()[0]
    for w in (420, 520, 640, 840, 1200):
        for size in (100, 160):
            window.SetSize(window, w, 664)
            g.set("globeTextSize", size)
            g.frames(5)
            there = [k for k in ns.KnobsState().values() if k.shown]
            others = [b.frame for b in ns.BarState().buttons.values() if b.frame.shown]
            for i, k in enumerate(there):
                L, B, R, T = rect(k)
                assert B >= rect(window)[1] and T <= rect(g.view)[1] and R - L >= 24 and T - B >= 24, (w, size, L, B, R, T)
                for o in there[i + 1:] + others:
                    l, b, r, t = rect(o)
                    assert l >= R or r <= L or b >= T or t <= B, (w, size, k.one.id)
            assert w < 640 or len(there) == 8, (w, size, len(there))
    g.said()


def pressable(g):
    """everything on the window that can be clicked: (its words, how wide and high it is to the pointer)"""
    rect = lambda f: [float(v) for v in g.lua.globals().SHOT.Rect(f)]
    for f in g.stub.frames.values():
        s = f.scripts
        if s is None or not (s["OnClick"] or s["OnMouseUp"]) or same_frame(f, g.view):
            continue
        up, there = f, True
        while up is not None and there:
            there = up.shown is not False and not (up.rec is not None and not up.rec.vis)
            up = up.parent
        if not there:
            continue
        try:
            L, B, R, T = rect(f)
        except TypeError:
            continue
        i = list(f.insets.values()) if f.insets is not None else [0, 0, 0, 0]
        words = f.text if isinstance(f.text, str) else f.text.text if f.text is not None else f.words
        if R - L > 0:
            yield str(words), R - L - i[0] - i[1], T - B - i[2] - i[3]


def same_frame(a, b):
    return a is not None and b is not None and a.rec is not None and b.rec is not None and a.rec.order == b.rec.order


def c36():
    """easier to hit: nothing to click is under 24 points (a line of a list 22), a mark is taken from 13 away, and a slow or trembling press is a click"""
    g = Hands(full=False)
    ns, look = g.ns, g.look
    seen = 0

    def small(scene):
        g.frames(10)
        n = 0
        for words, w, h in pressable(g):
            if words.startswith(("- ", "Hand in to ")) or re.search(r": \d+/\d+$", words):       # (an objective, or who takes it, under its quest: the same press as the quest's line)
                continue
            n += 1
            assert w >= 21.9 and h >= 21.9, (scene, words, round(w, 1), round(h, 1))
            row = w > 150
            assert row or w >= 23.9 and h >= 23.9, (scene, words, round(w, 1), round(h, 1))
        return n
    g.mouse(0, 0)
    seen += small("the window")
    g.go(-450, -2590, 2600)
    ns.Kept().here = True
    seen += small("a zone")
    ns.Card(g.lua.table(name="Here", p=ns.G.Under(0, 0)))
    seen += small("a card")
    ns.Kept().letters = True
    ns.FindAPlace()
    seen += small("Find A Place")
    ns.FindBox().Hide(ns.FindBox())
    ns.Set("globeQuestLog", True)
    g.frames(30)
    seen += small("the quest log")
    ns.Set("globeQuestLog", False)
    ns.Set("globeLegend", True)
    g.stub.hour = 23
    ns.Welcome()
    g.frames(30)
    seen += small("the welcome and the legend")
    assert seen > 60, seen
    # a small mark, from a little off; the nearest of two
    for off in ("globeQuests", "globeQuestAreas"):
        g.set(off, False)
    ns.CardClose()
    g.go(-2384.1, -1880.9, 2600)
    m = min((m for m in ns.Marks.Shown().values() if m.sx is not None and not m.under and m.name), key=lambda m: m.shown)
    for d, there in ((12, True), (30, False)):
        at = ns.Marks.At(m.sx - d, m.sy)
        assert (at is not None and at.name == m.name) == there or at is not None and abs(at.sx - m.sx + d) < d, (d, at and at.name)
    # a slow press, and one that trembles, are clicks; the globe does not stir under them
    def press(moves, secs):
        g.mouse(120, 60)
        g.go(-1500, -2600, 700)
        lon = look.lon
        g.view.scripts["OnMouseDown"](g.view, "LeftButton")
        x, y = g.stub.cursor[1], g.stub.cursor[2]
        n = max(1, int(secs / 0.016))
        for i in range(n):
            g.stub.cursor[1], g.stub.cursor[2] = x + moves[i % len(moves)], y - moves[(i + 1) % len(moves)]
            g.frames(1, step=0.016)
        turned = abs(look.lon - lon) * look.r
        g.view.scripts["OnMouseUp"](g.view, "LeftButton")
        r = look.r
        g.frames(90)
        return turned, look.r > r * 1.1
    assert press([0], 0.1) == (0, True)
    assert press([0], 1.5) == (0, True), "a slow press is no click"
    assert press([3, -3, 5, -4, 0], 0.6) == (0, True), "a press that trembles is no click"
    turned, clicked = press([20, 40, 60, 80], 0.07)
    assert turned > 20 and not clicked, ("a drag is no drag", turned, clicked)
    g.said()


def c37():
    """Escape closes one thing: what was opened last, and the globe last; the mouse's back button the same, or it steps out"""
    g = Hands(full=False)
    ns, look = g.ns, g.look
    window = ns.GlobeWindow()[0]
    g.lua.execute("""
        function STUB.Escape()      -- as the game's CloseSpecialWindows
            local found = false
            for _, name in pairs(UISpecialFrames) do
                local f = _G[name]
                if f and f:IsShown() then f:Hide() found = true end
            end
            return found
        end""")

    def escape(n=3):
        """False where the game would open its own menu"""
        took = g.stub.Escape()
        g.frames(n)
        return took
    g.mouse(0, 0)
    g.go(-450, -2590, 2600)
    here = lambda: ns.Card(g.lua.table(name="Here", p=ns.G.Under(0, 0)))
    open_ = {
        "card": (here, lambda: ns.CardShown()),
        "find": (lambda: ns.FindAPlace(), lambda: ns.FindShown()),
        "book": (lambda: ns.Set("globeQuestLog", True), lambda: ns.GlobeCovered()),
        "ledger": (lambda: ns.ShowLedger(), lambda: ns.LedgerShown()),
        "measure": (lambda: ns.MeasureArm(), lambda: ns.MeasureOn()),
        "ping": (lambda: ns.GlobeNextPress(g.lua.eval("function() end")), lambda: ns.NextPressWaits()),
    }
    # in whatever order they were opened, they go the other way round, one a press; the view stays
    for order in (["card", "find", "ledger"], ["ledger", "measure", "card"], ["ping", "book", "find"], ["find", "card"]):
        for one in order:
            open_[one][0]()
            g.frames(30)
            assert open_[one][1](), (order, one, "did not open")
        at = g.at()
        for i, one in reversed(list(enumerate(order))):
            assert escape(30)
            assert not open_[one][1](), (order, one, "is still open")
            assert all(open_[o][1]() for o in order[:i]) and window.shown, (order, one, "more went than that")
        assert max(abs(a - b) for a, b in zip(at, g.at())) < 1e-6, (at, g.at())
    # two opened at the same moment: one a press
    here()
    ns.FindAPlace()
    assert escape(1) and ns.CardShown() and not ns.FindShown()
    assert escape() and not ns.CardShown() and window.shown
    # a list stepped through by keys, then nothing: the globe, and then the game has its key again
    g.key("F", ctrl=True)
    escape()
    ns.ListStep("menu")
    g.frames(5)
    assert ns.HereShowing()
    assert escape() and not ns.HereShowing() and window.shown
    if ns.HereLine():
        assert escape() and not ns.HereLine() and window.shown
    assert escape(60) and not window.shown
    assert not escape(), "Escape is kept from the game with the globe closed"
    # what Back says it does is what it does, whatever is open together
    ns.Toggle(True)
    g.frames(30)
    g.go(-450, -2590, 2600)
    here()
    g.key("DOWN", shift=False)
    ns.HereToggle(True)
    g.frames(5)
    for _ in range(6):
        said = ns.BackSays(False)
        card, line, r = ns.CardShown(), ns.HereLine() is not None, look.r
        if said == "Step out":
            break
        ns.GlobeBack()
        g.frames(5)
        assert look.r == r, (said, "but the globe stepped out")
        assert (card and not ns.CardShown()) == (said == "Close") and (said != "Leave the list" or line and ns.HereLine() is None), (said, card, line)
    assert said == "Step out"
    ns.Toggle(False)
    g.frames(3)
    # opened again it works again; the whole interface hidden and shown again closes nothing
    ns.Toggle(True)
    g.frames(30)
    here()
    g.frames(3)
    catch = g.lua.globals()["PatchwerkForeverGlobeEscape"]
    catch.scripts["OnHide"](catch)
    g.frames(3)
    assert ns.CardShown() and window.shown
    # the mouse's back button: the card, then a step out; never the globe, and nothing away from the window
    g.mouse(0, 0)
    r = look.r
    g.stub.over = False
    g.stub.Fire("GLOBAL_MOUSE_DOWN", "Button4")
    assert ns.CardShown()
    g.stub.over = True
    g.stub.Fire("GLOBAL_MOUSE_DOWN", "Button5")
    assert ns.CardShown()
    g.stub.Fire("GLOBAL_MOUSE_DOWN", "Button4")
    g.frames(60)
    assert not ns.CardShown() and look.r == r
    for _ in range(6):
        g.stub.Fire("GLOBAL_MOUSE_DOWN", "Button4")
        g.frames(60)
    assert ns.G.Whole() and window.shown and ns.Using() == "mouse"
    g.said()


def c38():
    """said where you look: what the globe answers is on the globe, as long as it takes to read, over the quest log too, and kept to read again"""
    g = Hands(full=False)
    ns = g.ns
    g.mouse(0, 0)
    g.stub.over = False
    say = lambda: ns.SayState()
    assert not say().shown
    # every answer to a press goes there, and to the chat as before
    n = len(list(g.stub.messages.values()))
    ns.Card(g.lua.table(name="Here", p=ns.G.Under(0, 0), map=1, x=-450.0, y=-2650.0))
    route = ns.CardState().buttons["route"]
    route.scripts["OnClick"](route)
    route.scripts["OnClick"](route)
    g.frames(3)
    assert say().shown and "Here is already" in say().words, say().words
    assert len(list(g.stub.messages.values())) == n + 1

    def stays(words):
        ns.Say(words)
        for i in range(1500):
            g.frames(1)
            if words not in say().words or not say().shown:
                return i * 0.016
        raise AssertionError("it never goes")
    short, long_ = stays("Yes."), stays("Drag on the globe from one place to another to measure the way between them. Alt-drag does it at any time.")
    assert 4 <= short < 5.5 and 9 < long_ < 15, (short, long_)
    # several at once, one under the other, the same words once, no more than three
    for i in (1, 2, 2, 3, 4):
        ns.Say("Answer %d." % i)
    g.frames(2)
    assert say().words.split("\n") == ["Answer 2.", "Answer 3.", "Answer 4."], say().words
    # wherever the picture is narrow or the words large, wholly in it; and over the book
    rect = lambda f: [float(v) for v in g.lua.globals().SHOT.Rect(f)]
    window = ns.GlobeWindow()[0]
    for w, size in ((420, 160), (840, 100), (1200, 200)):
        window.SetSize(window, w, 664)
        g.set("globeTextSize", size)
        ns.Say("Drag on the globe from one place to another to measure the way between them.")
        g.frames(3)
        L, B, R, T = rect(say().plate)
        l, b, r, t = rect(g.view)
        assert l <= L and R <= r and b <= B and T <= t, (w, size, (L, B, R, T), (l, b, r, t))
    ns.Set("globeQuestLog", True)
    ns.Say("Over the book.")
    g.frames(40)
    assert say().shown and "Over the book." in say().words
    ns.Set("globeQuestLog", False)
    # the pointer on it: it waits; a click puts it away
    g.stub.over = True
    g.frames(1500)
    assert say().shown, "it went while it was being read"
    say().plate.scripts["OnClick"](say().plate)
    g.frames(2)
    assert not say().shown
    # kept to be read again, the newest first; and what is said with the globe closed is not waiting on it later
    assert say().said[1].words == "Over the book." and 6 < len(list(say().said.values())) <= 12
    ns.Toggle(False)
    ns.Say("Said with the globe closed.")
    ns.Toggle(True)
    g.frames(5)
    assert not say().shown
    g.pad("PADDDOWN")
    ns.GlobeTools()
    g.frames(5)
    for _ in range(30):
        line = ns.HereLine()
        if line and "What Was Said" in str(line.text or line.name or line.words):
            break
        g.pad("PADDDOWN")
    else:
        raise AssertionError("no What Was Said in Tools")
    g.pad("PAD1")
    texts = [str(x.text) for x in ns.HereState().lines.values()]
    assert any("Said with the globe closed. (just now)" in x for x in texts), texts
    g.said()


def c39():
    """undo: the pin, a stop of My Route, a view kept over, a jump: each taken back with one press, by button, key and gamepad"""
    g = Hands(full=False)
    ns, look = g.ns, g.look
    route = lambda: [str(e.name) for e in ns.Base.MyRoute.Entries(ns.Base.MyRoute).values()]
    pin = lambda: None if g.stub.pin is None else (g.stub.pin.uiMapID, round(g.stub.pin.position.x, 4), round(g.stub.pin.position.y, 4))
    say = ns.SayState
    g.go(-450, -2590, 2600)
    g.mouse(0, 0)

    def press():
        g.frames(2)
        b = say().plate.undo
        assert say().shown and b.shown, ("no Undo", say().words)
        b.scripts["OnClick"](b)
        g.frames(2)
    # the pin: set, moved, cleared; and back, each step
    g.stub.pin = None
    ns.PinAt(1, -450.0, -2590.0)
    first = pin()
    ns.PinTrack(True)
    ns.PinAt(1, -1000.0, -2300.0)
    second = pin()
    ns.PinTrack(False)
    ns.PinClear()
    assert first and second and first != second and pin() is None
    press()
    assert pin() == second and not g.stub.tracked
    ns.Undo()
    assert pin() == first and g.stub.tracked, "the pin is back, and you are not led to it as you were"
    ns.Undo()
    assert pin() is None
    n = len(list(ns.UndoState().values()))
    ns.PinClear()
    assert len(list(ns.UndoState().values())) == n, "no pin removed is nothing to take back"
    # My Route: added from a card, moved, removed
    was = route()
    for name, x in (("Here", -450.0), ("There", -900.0)):
        ns.Card(g.lua.table(name=name, p=ns.G.Under(0, 0), map=1, x=x, y=-2650.0))
        b = ns.CardState().buttons["route"]
        b.scripts["OnClick"](b)
    now = route()
    assert now == was + ["Here", "There"], now
    ns.RouteMove(len(now), 1)
    assert route()[0] == "There"
    press()
    assert route() == now
    ns.RouteRemove(len(was) + 1)
    assert route() == was + ["There"]
    press()
    assert route() == now, route()
    # (its message gone, the key takes back the one before, one at a time)
    ns.CardClose()
    g.key("LEFT", 5)
    assert g.key("Z", ctrl=True) and route() == was + ["Here"], route()
    g.key("Z", ctrl=True)
    assert route() == was
    # a jump: no words said, and back to the view before, exactly
    g.frames(1500)
    assert not say().shown
    at = g.at()
    ns.JumpTo("whole")
    g.frames(150)
    assert ns.G.Whole() and not say().shown
    g.key("Z", 200, ctrl=True)
    assert max(abs(a - b) for a, b in zip(at, g.at())) < 1e-3 * at[2], (at, g.at())
    # a view kept over another
    ns.SaveView(1)
    kept = ns.Kept().views[1]
    g.go(-5600, 700, 6000)
    ns.SaveView(1)
    assert ns.Kept().views[1].lat != kept.lat
    ns.Undo()
    assert ns.Kept().views[1].lat == kept.lat
    # by gamepad: the first line of the globe's menu, while it is fresh
    ns.PinAt(1, -450.0, -2590.0)
    g.pad("PADDDOWN")
    assert "Undo" in str(ns.HereLine().text), str(ns.HereLine().text)
    g.pad("PAD1")
    assert pin() is None
    # nothing left: it says so, and does nothing
    for _ in range(14):
        ns.Undo()
    g.frames(2)
    assert "nothing to take back" in say().words
    # the button beside the words, in the plate, at any size
    rect = lambda f: [float(v) for v in g.lua.globals().SHOT.Rect(f)]
    window = ns.GlobeWindow()[0]
    for w, size in ((420, 160), (840, 100)):
        window.SetSize(window, w, 664)
        g.set("globeTextSize", size)
        ns.PinAt(1, -450.0, -2590.0)
        g.frames(3)
        L, B, R, T = rect(say().plate.undo)
        l, b, r, t = rect(say().plate)
        tl, _, tr, _ = rect(say().plate.text)
        v = rect(g.view)
        assert l < L and R < r and b <= B and T <= t and tr <= L and v[0] <= l and r <= v[2], (w, size, (L, B, R, T), (l, b, r, t), tr)
    g.said()


def c40():
    """Easy To Read: larger, plainer and still with one click, and each setting back with another; what you changed since stays"""
    g = Hands(full=False)
    ns = g.ns
    keys = ["globeTextSize", "globeMarkSize", "globeBold", "globeNameEdge", "globeCurved", "globeStill", "globeFade", "globeAge", "globeChart",
            "globeFxLight", "globeNight", "globeWeatherMove"]
    have = lambda: {k: ns.Get(k) for k in keys}
    g.mouse(0, 0)
    first = have()
    # from the welcome, at the first opening
    ns.Welcome()
    g.frames(5)
    b = ns.WelcomeState().panel.easy
    assert b.shown and str(b.text if isinstance(b.text, str) else b.text.text) == "Easy To Read"
    name = min((m for m in ns.Marks.Shown().values() if m.sx is not None and m.shown), key=lambda m: m.shown).shown
    b.scripts["OnClick"](b)
    g.frames(30)
    now = have()
    assert now["globeTextSize"] >= 130 and now["globeMarkSize"] >= 130 and now["globeStill"] and now["globeNameEdge"] == "plate" and not now["globeAge"]
    assert ns.EasyOn() and ns.SayState().shown and ns.WelcomeState().panel.easy.shown
    # the coordinates' plate and the next stop's have grown with their words
    wide, _ = ns.CoordsBox()
    g.set("globeCoords", False)
    g.frames(5)
    g.set("globeCoords", True)
    g.frames(5)
    assert abs(ns.CoordsBox()[0] - wide) < 12, ("the coordinates' plate is not as wide as its words", wide, ns.CoordsBox()[0])
    # wholly in the window with the larger words, whatever its size
    window = ns.GlobeWindow()[0]
    rect = lambda f: [float(v) for v in g.lua.globals().SHOT.Rect(f)]
    for w, h in ((420, 420), (840, 664)):
        window.SetSize(window, w, h)
        g.frames(20)
        L, B, R, T = rect(ns.WelcomeState().panel)
        l, bb, r, t = rect(g.view)
        assert L >= l - 1 and R <= r + 1 and T <= t + 1, (w, h, (L, B, R, T), (l, bb, r, t))
    # back: all as it was
    ns.EasyFlip()
    assert have() == first, (have(), first)
    # Undo does it as well
    ns.EasyFlip()
    ns.Undo()
    assert have() == first and not ns.EasyOn()
    # one had larger words already, and changed another since: neither is touched
    g.set("globeTextSize", 150)
    ns.EasySet(True)
    assert ns.Get("globeTextSize") == 150 and ns.EasyOn()
    ns.Set("globeNight", True)
    ns.Set("globeMarkSize", 160)
    assert not ns.EasyOn()
    ns.Set("globeNight", False)
    assert ns.EasyOn()
    ns.EasySet(False)
    assert ns.Get("globeTextSize") == 150 and ns.Get("globeMarkSize") == 160 and ns.Get("globeNight") == first["globeNight"] and ns.Get("globeAge") == first["globeAge"]
    # in the Show menu, and by a word
    g.lua.globals().SlashCmdList.PATCHWERKFOREVER_GLOBE("easy")
    assert ns.EasyOn()
    ns.GlobeShowMenu()
    assert any(str(k.text) == "Easy To Read" for k in g.stub.menu.kids.values())
    g.said()


def c41():
    """A sea's name is there whole or not at all, whichever way the globe is turned"""
    g = Hands(full=True)
    ns = g.ns
    # a sea's name as the globe turns under it: every letter of it as strong as the others
    seen = 0
    for step in range(24):
        ns.G.look.lon = step * math.pi / 12
        ns.G.look.r = 253
        g.frames(3)
        for label in ns.G.Labels().values():
            if label.kind == "sea" and label.lettersShown:
                each = {round(l.fs.alpha, 3) for l in label.letters.values() if l.ch != " " and l.fs.shown}
                assert len(each) == 1, ("part of a sea's name is fainter than the rest", label.text, each)
                assert {l.fs.shown for l in label.letters.values() if l.ch != " "} == {True}, (label.text, "is cut off")
                seen += 1
    assert seen, "no sea was named"
    # (what is read against what: tools/globe_contrast.py, `python lua_globe.py contrast`)


def c42():
    """What is said of a thing lies beside it and never over it, grows with Text Size, and goes when that goes"""
    for full, size in ((True, 100), (True, 150), (False, 150)):
        g = Hands(full=full)
        ns = g.ns
        g.set("globeTextSize", size)
        g.frames(5)
        rect = lambda f: [float(v) for v in g.lua.globals().SHOT.Rect(f)]
        screen = g.w / g.k, g.h / g.k

        def clear(what, L, B, R, T):
            tip = ns.TipState()
            assert tip.frame.IsShown(tip.frame), ("nothing is said of", what)
            l, b, r, t = rect(tip.frame)
            assert l >= -0.5 and b >= -0.5 and r <= screen[0] + 0.5 and t <= screen[1] + 0.5, (what, "is said off the screen", l, b, r, t)
            assert r <= L + 0.5 or l >= R - 0.5 or t <= B + 0.5 or b >= T - 0.5, ("the words lie over", what, (l, b, r, t), (L, B, R, T))
            return r - l, t - b
        # every button and row of the window that says something when pointed at
        n = 0
        for f in list(g.stub.frames.values()):
            s = f.scripts
            if s is None or not s["OnEnter"] or not f.IsVisible(f) or f.rec is None:
                continue
            try:
                box = rect(f)
            except TypeError:
                continue
            s["OnEnter"](f)
            if ns.TipState().frame.IsShown(ns.TipState().frame):
                clear(f.text if isinstance(f.text, str) else "a thing of the window", *box)
                n += 1
            if s["OnLeave"]:
                s["OnLeave"](f)
            ns.TipOff()
        assert n >= 12, ("the window's things say nothing", n)
        # each mark in the picture, by the mouse: beside it, and it stays there as the pointer moves on it
        g.go(-1100, -2600, 1500)
        L, B, R, T = rect(ns.G.Frames()[2])
        most = 0
        for m in [m for m in ns.Marks.Shown().values() if m.name and m.sx and not m.pin][:14]:
            x, y = (L + R) / 2 + m.sx, (B + T) / 2 + m.sy
            g.stub.cursor[1], g.stub.cursor[2], g.stub.over = x, y, True
            g.frames(3)
            hot = ns.Marks.Hot()
            if not hot or hot.pin:
                continue
            half = hot.shown / 2
            x, y = (L + R) / 2 + hot.sx, (B + T) / 2 + hot.sy
            clear(hot.name, x - half, y - half, x + half, y + half)
            most += 1
        assert most >= 5, ("too few marks were told of", most)
        # a number stays on its mark
        for m in ns.Marks.Shown().values():
            if m.text and m.widget.fs:
                assert m.widget.fs.size * 0.58 * len(str(m.text)) <= m.shown * 0.95, ("a number larger than its mark", m.text, m.widget.fs.size, m.shown)
        # as large as Text Size says
        heights = [f.size for f in (ns.TipState().frame.lines[1], ns.TipState().frame.lines[2])]
        assert all(abs(h - w * size / 100) < 0.6 for h, w in zip(heights, (15, 12))), (size, heights)
    # by gamepad: beside the cross; and gone with the globe
    g.pad("PAD3")
    g.frames(60)
    cross = ns.G.Frames()[3]
    clear("the cross", *rect(cross))
    g.lua.globals().SlashCmdList.PATCHWERKFOREVER_GLOBE("")
    assert not ns.TipState().frame.IsShown(ns.TipState().frame), "the words stay when the globe is closed"


def c43():
    """A list has a shape: headings with room over them and a line, what is chosen marked by more than its shade, and a rail that says how far down you are and turns the page by a click"""
    g = Hands(full=True)
    ns = g.ns
    g.go(-1100, -2600, 1500)
    g.pad("PADDDOWN")
    g.frames(5)
    state = ns.HereState()
    rows = [l.row for l in state.lines.values()]
    heads = [l for l in state.lines.values() if l.head]
    assert state.shown, "no list"
    gap = lambda i: rows[i].y - rows[i - 1].y - rows[i - 1].high
    # (the menu of all: from here to one that has headings, Go To)
    while not heads:
        if ns.HereLine() and "Go To" in str(ns.HereLine().text):
            g.pad("PAD1")
        else:
            g.pad("PADDDOWN")
        g.frames(5)
        state = ns.HereState()
        rows = [l.row for l in state.lines.values()]
        heads = [l for l in state.lines.values() if l.head]
    kinds = [bool(l.head) for l in state.lines.values()]
    for i in range(1, len(rows)):
        assert abs(gap(i) - (6 if kinds[i] or rows[i].line.apart else 0)) < 0.01, ("a heading has no room over it", i, gap(i))
        assert bool(rows[i].rule.IsShown(rows[i].rule)) == kinds[i], "a line that is no heading is ruled, or a heading is not"
    # the chosen line: a bar and two lines, not on the others, nor where the pointer only passes
    lit = [r for r in rows if r.marks and r.marks[1].IsShown(r.marks[1])]
    assert len(lit) == 1 and lit[0].n == ns.HereSel(), "not one line is marked as chosen"
    other = next(r for r in rows if r.n != ns.HereSel() and r.line.click)
    other.scripts["OnEnter"](other)
    assert other.light.IsShown(other.light) and not other.marks[1].IsShown(other.marks[1]), "the pointer's line looks chosen"
    other.scripts["OnLeave"](other)
    ns.TipOff()
    # a long list: the rail tells how far down, and a click under its piece turns the page
    ns.HereShow(g.lua.table(title="Long", Lines=g.lua.eval("function() local out = {} for i = 1, 60 do out[i] = { text = 'Line ' .. i, click = function() end } end return out end")), True)
    g.frames(6)
    rail = ns.HereState().panel.rail
    assert rail.IsShown(rail) and rail.at == 0
    first = ns.HereState().lines[1].text
    L, B, R, T = g.lua.globals().SHOT.Rect(rail)
    long = rail.long
    g.stub.cursor[1], g.stub.cursor[2] = (L + R) / 2, B + 3
    seen = [first]
    for _ in range(12):
        rail.scripts["OnClick"](rail, "LeftButton")
        g.frames(2)
        seen.append(ns.HereState().lines[1].text)
        if seen[-1] == seen[-2]:
            break
    rows = len(list(ns.HereState().lines.values()))
    assert seen[-1] == "Line %d" % (61 - rows), ("the rail does not lead to the end", seen, rows)
    assert abs(rail.at + rail.long - (T - B)) < 0.5 and rail.long == long, "the piece is not at the rail's end"
    assert abs(long / (T - B) - rows / 60) < 0.05, "the piece is not as long as the part that is there"
    g.stub.cursor[2] = T - 3
    rail.scripts["OnClick"](rail, "LeftButton")
    g.frames(2)
    assert ns.HereState().lines[1].text != seen[-1], "a click over the piece does not go back"
    # nothing of it where all is there
    ns.HereShow(g.lua.table(title="Short", Lines=g.lua.eval("function() return { { text = 'One' } } end")))
    g.frames(6)
    assert not rail.IsShown(rail)


def c44():
    """The quest log says in words and shapes what it said by colour: how hard, how far done, done; and that there is more below, a click away"""
    g = Hands(full=True)
    ns = g.ns
    g.set("globeQuestLog", True)
    g.frames(60)
    rows = lambda: list(ns.QuestLogState().rows.values())
    by = {r.text: r for r in rows() if r.kind == "quest"}
    assert "(easy)" in by["Raptor Thieves"].words and "(hard)" in by["Tribes at War"].words and "(" not in by["Centaur Bracers"].words, {k: r.words for k, r in by.items()}
    lit = lambda t: t is not None and bool(t.IsShown(t))
    seen = {"tick": 0, "bar": 0}
    for r in rows():
        if r.kind != "line":
            if r.marks:
                assert not lit(r.marks.short) and not lit(r.marks.rim), ("a mark left on a line that is none", r.text)
            continue
        n = re.search(r"(\d+)/(\d+)", r.text)
        have, need = (int(n[1]), int(n[2])) if n else (0, 0)
        done = have >= need > 0
        assert lit(r.marks.short) == lit(r.marks.long) == done, ("no tick before what is done", r.text)
        assert lit(r.marks.rim) == (need > 1 and not done), ("no bar for what is begun", r.text)
        if lit(r.marks.rim):
            assert abs(r.marks.part - have / need) < 1e-6 and lit(r.marks.full) == (have > 0), r.text
        seen["tick"] += done
        seen["bar"] += lit(r.marks.rim)
    assert seen["bar"] >= 4, seen
    # (what is ready says who takes it in the list; its page ticks off what it asked)
    ns.QuestDetails(by["Plainstrider Menace"].id)
    g.frames(40)
    ticked = [t.text for t in ns.Book.texts.values() if lit(t) and t.marks and lit(t.marks.short) and lit(t.marks.long)]
    assert ticked == ["Plainstrider Beak: 7/7"], ticked
    # its page: the level in a word, the objective's bar
    ns.QuestDetails(by["Tribes at War"].id)
    g.frames(40)
    assert "Level 19, hard" in ns.QuestLogState().kinds, ns.QuestLogState().kinds
    # more below: said, a click turns to it, and at the end back to the top
    state = ns.QuestLogState()
    for foot, scroll in ((state.feet[1], state.scroll), (state.feet[2], state.dscroll)):
        top = scroll.GetVerticalScroll(scroll)
        scroll.SetVerticalScroll(scroll, 0)
        g.frames(2)
        assert lit(foot) and "elow" in foot.words.text, "it does not say that there is more below"
        for _ in range(12):
            foot.scripts["OnClick"](foot, "LeftButton")
            if foot.up:
                break
        assert foot.up and foot.words.text == "Back to the top" and abs(scroll.GetVerticalScroll(scroll) - scroll.GetVerticalScrollRange(scroll)) < 2
        foot.scripts["OnClick"](foot, "LeftButton")
        assert scroll.GetVerticalScroll(scroll) == 0 and not foot.up, "it does not go back to the top"
    n = len([r for r in rows() if r.kind == "quest"])
    below = int(re.match(r"\d+", state.feet[1].words.text)[0])
    assert 0 < below < n, (below, n)
    # said without colour where it is told
    ns.Set("globeQuestLog", False)
    g.frames(40)
    lines = ns.LineSays(g.lua.table(text="Plainstrider Beak: 7/7", done=True))
    assert lines.endswith(", done|r") and ns.LineSays(g.lua.table(text="Zhevra Hooves: 1/4")) == "Zhevra Hooves: 1/4"


def c45():
    """Wherever a distance stands it says which way, and the way is right by the globe itself; and one thing has one word everywhere"""
    g = Hands(full=True)
    ns = g.ns
    c, me, wx, wy = ns.G.MyPlace()
    home = [m for m in dict(ns.G.continents) if ns.Away(m, wx, wy)[1] is not None][0]
    names = ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]
    for i, name in enumerate(names):
        a = i * math.pi / 4
        for off in (-0.3, 0, 0.3):
            words, yards, short = ns.Away(home, wx + 520 * math.cos(a + off), wy - 520 * math.sin(a + off))
            assert words == "520 yards " + name and abs(yards - 520) < 0.01, (name, words)
            assert short == "520 yards " + "".join(w[0].upper() for w in name.split("-")), short
    assert ns.Away(home, wx + 5, wy)[0] == "you are here"
    # by the globe itself: what is told as north of you lies nearer its pole, what is told as east lies further round
    seen = 0
    for q in ns.QuestPlaces().values():
        words, yards = ns.AwayFrom(q.p)[:2]
        if not yards or yards < 300:
            continue
        way = words.split()[-1]
        up = math.asin(q.p[3]) - math.asin(me[3])
        round_ = math.atan2(q.p[2], q.p[1]) - math.atan2(me[2], me[1])
        round_ = (round_ + math.pi) % (2 * math.pi) - math.pi
        if "north" in way or "south" in way:
            assert (up > 0) == ("north" in way), (q.name, words, up)
        if "east" in way or "west" in way:
            assert (round_ > 0) == ("east" in way), (q.name, words, round_)
        seen += 1
    assert seen >= 6, seen
    # one word for one thing: none of the others in what is written on the screen or in the guide
    bad = re.compile(r"\b(turn in\b|ready to turn in|waypoint|flight path|you are there|yards away|quest giver|^go there$)", re.I)
    for path in sorted(pathlib.Path(__file__).parent.parent.joinpath("addons", "PatchwerkForever_Thread_Globe").glob("*.lua")):
        for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            code = re.sub(r"--.*", "", line)
            for words in re.findall(r"'((?:[^'\\]|\\.)*)'|\"((?:[^\"\\]|\\.)*)\"", code):
                words = words[0] or words[1]
                assert words == "waypoints" or not bad.search(words), (path.name, n, words)      # (a field of QuestieDB's)


VOICE = """
STUB.spoken, STUB.stops, STUB.tts, STUB.utter = {}, 0, false, 0
C_VoiceChat = {
    GetTtsVoices = function() return STUB.voices end,
    SpeakText = function(voice, text, rate, volume, overlap)
        assert(voice == 3 and type(text) == 'string' and rate == 2 and volume == 70 and overlap == false, 'spoken wrongly')
        assert(not text:find('|') and #text <= 240 and text:find('%S'), text)
        STUB.spoken[#STUB.spoken + 1] = text
        STUB.utter = STUB.utter + 1
        STUB.Fire('VOICE_CHAT_TTS_PLAYBACK_STARTED', STUB.utter)
    end,
    StopSpeakingText = function() STUB.stops = STUB.stops + 1 end,
}
C_TTSSettings = { GetVoiceOptionID = function(kind) return kind == 0 and 3 or 1 end, GetSpeechRate = function() return 2 end, GetSpeechVolume = function() return 70 end }
local before = GetCVarBool
function GetCVarBool(name) if name == 'textToSpeech' then return STUB.tts end return before and before(name) end
"""


def c46():
    """Read to me: what is stepped to, what the cross is on and a quest's page are spoken by the game's voice; by itself where that is on, by a button and a key for everyone, and never where there is no voice"""
    g = Hands(full=True)
    ns, stub = g.ns, g.stub
    said = lambda: list(stub.spoken.values())
    # no voice at all: nothing of it is seen, and the key says why
    g.lua.execute("C_VoiceChat = nil")
    g.set("globeQuestLog", True)
    g.frames(40)
    read = lambda: ns.QuestLogState().right.read
    assert not ns.CanRead() and not read().shown
    g.key("R", ctrl=True)
    assert "no voice" in ns.SayState().words, ns.SayState().words
    g.lua.execute(VOICE)
    stub.voices = g.lua.eval("{ { voiceID = 1 }, { voiceID = 3 } }")
    stub.Fire("VOICE_CHAT_TTS_VOICES_UPDATE")
    # a voice, the game's option off: silence, but a button on the page, by the mouse and by the pad
    ns.QuestDetails([r.id for r in ns.QuestLogState().rows.values() if r.text == "Raptor Thieves"][0])
    g.frames(40)
    assert ns.CanRead() and read().shown and said() == [] and not ns.AloudState().on, said()
    read().scripts["OnClick"](read())
    assert said()[0].startswith("Raptor Thieves. Level 13, easy. Raptor Head: 4 of 12, 520 yards south. "), said()
    assert read().text.text == "Stop Reading"
    for _ in range(12):
        stub.Fire("VOICE_CHAT_TTS_PLAYBACK_FINISHED", stub.utter)
    whole = " ".join(said())
    assert "Description. The raptors that prowl" in whole and "until something is done." in whole and "Rewards" in whole and len(said()) > 2, whole
    assert read().text.text == "Read Aloud", "it does not say that it is done"
    # an end told of late, of what was cut off, does not end what is read now; another quest does
    read().scripts["OnClick"](read())
    n, old = len(said()), stub.utter
    read().scripts["OnClick"](read())
    assert stub.stops == 1 and read().text.text == "Read Aloud"
    read().scripts["OnClick"](read())
    n = len(said())
    stub.Fire("VOICE_CHAT_TTS_PLAYBACK_FINISHED", old)
    assert len(said()) == n
    g.pad("PADDDOWN")
    g.frames(10)
    assert stub.stops == 2 and read().text.text == "Read Aloud", "it reads on where the page is another"
    for _ in range(8):
        if ns.QuestLit() == "Read Aloud":
            break
        g.pad("PADDRIGHT")
    n = len(said())
    g.pad("PAD1")
    assert ns.QuestLit() == "Stop Reading" and len(said()) == n + 1, ns.QuestLit()
    ns.Set("globeQuestLog", False)
    g.frames(40)
    assert not ns.AloudState().speaking, "it reads on with the book shut"
    # the key, with nothing else on: what is under the cross
    g.pad("PADRSHOULDER")
    g.frames(40)
    n = len(said())
    assert g.down("R", ctrl=True)
    g.up("R")
    name = ns.TipWords()[0]
    assert len(said()) == n + 1 and said()[-1].startswith(name.split(",")[0]), (name, said()[n:])
    g.key("R", ctrl=True)
    # the game's own Text to Speech on: the lines stepped to, after a rest and not those stepped past
    stub.tts = True
    assert ns.AloudState().on
    g.frames(40)
    n = len(said())
    g.pad("PADDDOWN")
    g.frames(40)
    line = ns.HereLine().text
    got = said()[n:]
    assert len(got) == 1 and got[0].startswith("Globe. ") and line in got[0], (got, line)
    for _ in range(3):
        g.pad("PADDDOWN", n=1)
    g.frames(40)
    got = said()[n + 1:]
    assert len(got) == 1 and got[0].startswith(ns.HereLine().text) and not got[0].startswith("Globe"), got
    g.frames(200)
    assert len(said()) == n + 2, ("it says it again", said()[n:])
    # what the globe answers, and the zone under the cross
    ns.Say("Stop 1/3 is in My Route.")
    assert said()[-1] == "Stop 1 of 3 is in My Route."
    # turned off for the globe alone, in Tools
    for _ in range(12):
        if ns.HereLine().text == "Tools":
            break
        g.pad("PADDDOWN")
    g.pad("PAD1")
    for _ in range(30):
        if ns.HereLine().text == "Read To Me":
            break
        g.pad("PADDDOWN")
    g.pad("PAD1")
    assert ns.Kept().aloud is False, ns.HereLine().text
    n = len(said())
    g.pad("PADDUP")
    g.frames(40)
    assert len(said()) == n and not ns.AloudState().on, said()[n:]


def c47():
    """All controls on one page: for what is in your hands, by the names printed on it, your own keys marked, everything in it true, and one press away"""
    g = Hands(full=True)
    ns = g.ns
    page = lambda: [(l.text, l.far) for l in ns.HereState().all.values()]
    title = lambda: ns.HereTitle()
    # the keys: F1, over the globe; again: away
    assert g.key("F1", n=10) and ns.ControlsOn() and title() == "Controls: Keys", title()
    rows = dict(page())
    assert rows["Turn it"] == "Arrows" and rows["Quest log"] == "CTRL-L" and rows["Closer, further away"] == "PAGEUP, PAGEDOWN", rows
    # each key it names does something on the globe
    known = set(dict(ns.KeysState()["keys"]).keys())
    for words, key in page():
        for one in (key or "").split(", "):
            if one and one != "Arrows":
                assert one in known, (words, one)
    # every binding of the globe's is told of, once it has a key; yours are marked
    bound = re.findall(r'name="(PATCHWERKFOREVER_GLOBE_(\w+))"', pathlib.Path(__file__).parent.parent.joinpath("addons", "PatchwerkForever_Thread_Globe", "Bindings.xml").read_text())
    g.lua.execute("STUB.bindings.K = 'PATCHWERKFOREVER_GLOBE_QUESTLOG' STUB.bindings.PAD6 = 'PATCHWERKFOREVER_GLOBE_FULL'")
    g.key("F1")
    assert not ns.ControlsOn()
    g.key("F1", n=10)
    assert dict(page())["Quest log"] == "K (yours)", page()
    for _, action in bound:
        g.lua.execute("STUB.bindings['X%s'] = 'PATCHWERKFOREVER_GLOBE_%s'" % (action, action))
    ns.ListAgain(False)
    told = " ".join(str(k) for _, k in page())
    missing = [a for _, a in bound if "X" + a not in told and a != "QUESTLOG"]
    assert not missing, ("on no line of the page", missing)
    g.lua.execute("for key in pairs(STUB.bindings) do if key:find('^X') or key == 'K' then STUB.bindings[key] = nil end end")
    # the gamepad: taken up, the page is the gamepad's, by what is printed on it; every button it has is told of
    g.pad("PADDDOWN", n=10)
    assert title() == "Controls: Gamepad", title()
    rows = page()
    told = " ".join(str(k) for _, k in rows)
    for button in ("PAD1", "PAD2", "PAD3", "PAD4", "PADLSHOULDER", "PADRSHOULDER", "PADLSTICK", "PADRSTICK", "PADBACK"):
        assert ns.PadName(button) in told, (button, told)
    assert "PAD" not in told.replace("D-pad", ""), told
    assert any(w == "Full Screen Or Window" for w, _ in rows), "a button bound by hand is not told of"
    # stepped through to its end, whatever a line is; and a line that can be done is done by its press
    for _ in range(60):
        if ns.HereLine() and ns.HereLine().text == "Quest log":
            break
        g.pad("PADDDOWN")
    assert ns.HereLine().text == "Quest log" and ns.HereLine().does == "do it"
    g.pad("PAD1")
    g.frames(60)
    assert ns.GlobeCovered() and not ns.ControlsOn()
    # from there too: Back on the gamepad; not where the game has something on it
    assert g.pad("PADBACK", n=20) and ns.ControlsOn() and not ns.GlobeCovered()
    assert g.pad("PADBACK", n=20) and not ns.ControlsOn()
    g.lua.execute("STUB.bindings.PADBACK = 'TOGGLEWORLDMAP'")
    assert not g.pad("PADBACK") and not ns.ControlsOn(), "the map's button is taken from the game"
    # without it: the last line of the menu, two presses away; and no line of the page names it
    g.pad("PADDDOWN")
    g.pad("PADDUP")
    assert ns.HereLine().text == "Controls", ns.HereLine().text
    g.pad("PAD1", n=10)
    assert title() == "Controls: Gamepad" and "This page" not in dict(page())
    # another hand's page is asked for, and stays
    g.pad("PADDUP")
    assert ns.HereLine().text == "Controls: Keys", ns.HereLine().text
    g.pad("PAD1", n=20)
    assert title() == "Controls: Keys"
    g.pad("PAD2", n=10)
    assert not ns.ControlsOn()
    # the mouse: the ? at the foot; its menus are the game's still
    ns.GlobeByMouse()
    g.frames(10)
    help_ = ns.KnobsState()["help"]
    for _ in range(2):
        help_.scripts["OnMouseDown"](help_, "LeftButton")
        help_.scripts["OnMouseUp"](help_, "LeftButton")
        g.frames(10)
        if ns.ControlsOn():
            assert title() == "Controls: Mouse" and dict(page())["Turn it"] == "Drag"
    assert not ns.ControlsOn()
    # the welcome names the gamepad's buttons as they are printed
    ns.Welcome()
    g.stick("Movement", 0.6, 0, n=5)
    g.stick("Movement", 0, 0, n=5)
    words = " ".join(str(r.text.text) for r in ns.WelcomeState().panel.rows.values())
    assert "with %s." % ns.PadName("PAD3") in words and "third button" not in words, words


def c48():
    """A fight: it is said that what is in your hands is your character's, what still works, and that it is the globe's again after; to whom it concerns, as long as it lasts"""
    g = Hands(full=True)
    ns, stub = g.ns, g.stub
    says = lambda: [(o[1], o[2]) for o in ns.HintsState().shown.values()]

    def fight(on):
        # (the event comes a moment before the game locks)
        if on:
            stub.Fire("PLAYER_REGEN_DISABLED")
            stub.combat = True
        else:
            stub.combat = False
            stub.Fire("PLAYER_REGEN_ENABLED")
        g.frames(12)
    # the gamepad, with a list open and the stick held
    g.pad("PADDDOWN")
    g.stick("Movement", 1, 0, n=3)
    n = len(list(stub.messages.values()))
    g.pad("PADDDOWN")
    line = ns.HereLine().text
    fight(True)
    look = ns.G.look
    lon = look.lon
    g.frames(20)
    assert abs(look.lon - lon) < 1e-6, "it turns on by itself in a fight"
    assert says()[0] == ("Fight", "The gamepad is your character's") and ("Mouse", "Works as before") in says(), says()
    assert ns.HintsState().shown[1].red and abs(ns.G.Frames()[3].alpha - 0.4) < 0.01
    assert not any("Your own" in k for k, _ in says())
    g.frames(600)
    assert says()[0][0] == "Fight", "it is said for a moment only"
    # the mouse taken up: its own buttons, and nothing of the gamepad; and as it ends nothing is said of it
    ns.GlobeByMouse()
    g.frames(12)
    assert not ns.HintsOn() and says() == [], says()
    fight(False)
    assert says() == []
    g.pad("PADDDOWN")
    # over: said for a moment, and then the buttons as before
    fight(True)
    fight(False)
    assert says()[0] == ("Fight over", "The gamepad is the globe's again") and len(says()) > 1, says()
    assert ns.G.Frames()[3].alpha == 1
    g.frames(400)
    assert says()[0][0] == ns.PadName("PAD1"), says()
    assert len(list(stub.messages.values())) == n, "the chat is told of every fight"
    # what is told of a mark: what a press does with it, but not in a fight
    while ns.HereLine():
        g.pad("PAD2")
    does = "%s: " % ns.PadName("PAD1")
    g.pad("PADLSTICK")
    for _ in range(12):
        g.pad("PADRSHOULDER")
        g.frames(40)
        if ns.TipWords() and does in ns.TipWords()[1]:
            break
    assert does in ns.TipWords()[1], ns.TipWords()
    fight(True)
    assert ns.TipWords() and does not in ns.TipWords()[1], ns.TipWords()
    fight(False)
    assert does in ns.TipWords()[1], ns.TipWords()
    # the keys: what closes it, by its name, and those you bound yourself
    while ns.HereLine():
        g.pad("PAD2")
    g.key("LEFT")
    g.lua.execute("STUB.bindings.K = 'PATCHWERKFOREVER_GLOBE_LEFT'")
    fight(True)
    got = says()
    assert got[0] == ("Fight", "The keys are your character's") and ("ESCAPE", "Close the globe") in got and ("Your own keys", "Work as before") in got, got
    fight(False)
    # shut in a fight and opened in it, with a gamepad in hand: it is said from the first
    ns.Toggle(False)
    g.frames(60)
    fight(True)
    g.lua.execute("function IsUsingGamepad() return true end")
    ns.GlobeByMouse()
    ns.Toggle(True)
    g.frames(30)
    assert says()[0] == ("Fight", "The gamepad is your character's"), says()
    fight(False)
    # and with the gamepad left out of it (the setting), nothing
    g.set("globePad", False)
    fight(True)
    assert says() == []


def c49():
    """The settings without a mouse: every one of them in a list beside the globe, a size changed with left and right and seen at once, and what each does told"""
    g = Hands(full=True)
    ns, stub = g.ns, g.stub
    options = []
    g.lua.globals().OPTIONS = lambda *a: options.append(1) or True
    g.lua.execute("Settings = Settings or {} Settings.OpenToCategory = OPTIONS")
    lines = lambda: [l for l in ns.HereState().all.values() if not l.head]

    def to(text):
        for _ in range(80):
            if ns.HereLine() and ns.HereLine().text == text:
                return ns.HereLine()
            g.pad("PADDDOWN", n=1)
        raise AssertionError((text, [l.text for l in lines()]))
    g.pad("PADDDOWN")
    to("Settings")
    g.pad("PAD1", n=10)
    assert ns.HereTitle() == "Settings", ns.HereTitle()
    # a size: left and right, held it goes on and stops at its end; the globe's words are that size at once
    line = to("Text Size")
    assert line.far == "< 100% >" and ns.TextScale() == 1
    g.pad("PADDRIGHT")
    assert ns.Get("globeTextSize") == 105 and ns.HereLine().far == "< 105% >" and ns.HereLine().text == "Text Size"
    assert abs(ns.TextScale() - 1.05) < 1e-6
    g.pad("PADDLEFT")
    g.pad("PADDLEFT")
    assert ns.Get("globeTextSize") == 95
    g.pad("PADDRIGHT", hold=250)
    assert ns.Get("globeTextSize") == 160 and ns.HereLine().text == "Text Size", ns.Get("globeTextSize")
    # what it does is told beside it, and what the buttons do at the foot
    g.frames(10)
    name, words = ns.TipWords()
    assert name == "Text Size" and "written" in words and ": back to 100%" in words, words
    assert ("D-pad left, right", "Change it") in [(o[1], o[2]) for o in ns.HintsState().all.values()]
    g.pad("PAD1")
    assert ns.Get("globeTextSize") == 100
    # a choice, round and round; a box; and one that hangs on another, only with that on
    to("Map Style")
    g.pad("PADDRIGHT")
    assert ns.Get("globeStyle") == "minimap" and ns.HereLine().far == "< Minimap Pictures >"
    g.pad("PADDRIGHT")
    assert ns.Get("globeStyle") == "parchment"
    to("Reduce Motion")
    was = ns.Get("globeStill")
    g.pad("PAD1")
    assert ns.Get("globeStill") != was and ns.HereLine().text == "Reduce Motion" and ns.HereLine().state == ("off" if was else "on")
    g.pad("PAD1")
    # every setting there is, on one page or another, changed there by one press or by left and right
    keys = {d.name: d.key for d in ns.settings.values() if d.key}
    pages = ["Settings"] + sorted({d.page[7:] for d in ns.settings.values() if d.page})
    found = set()
    for page in pages:
        if page != "Settings":
            to(page)
            g.pad("PAD1", n=10)
            assert ns.HereTitle() == page, ns.HereTitle()
        for l in lines():
            key = keys.get(l.text)
            if not key:
                continue
            found.add(l.text)
            if l.click is None:
                parent = [d.parent for d in ns.settings.values() if d.key == key][0]
                assert parent and not ns.Get(parent), l.text
        if page != "Settings":
            g.pad("PAD2", n=10)
            assert ns.HereTitle() == "Settings" and ns.HereLine().text == page
    assert found == set(keys), set(keys) - found
    # read out: the setting, its value and what it does; changed, the value alone
    g.lua.execute(VOICE)
    stub.voices = g.lua.eval("{ { voiceID = 3 } }")
    stub.Fire("VOICE_CHAT_TTS_VOICES_UPDATE")
    stub.tts = True
    to("Mark Size")
    g.frames(40)
    said = lambda: list(stub.spoken.values())
    assert "Mark Size, 100%. How large the marks" in said()[0].replace("< ", "").replace(" >", ""), said()
    n = len(said())
    g.pad("PADDRIGHT")
    g.frames(40)
    assert [s.strip() for s in said()[n:]] == ["105%"], said()[n:]
    # the list left: what is under the cross is told of again, and nothing of the line
    while ns.HereLine():
        g.pad("PAD2")
    g.frames(10)
    assert not ns.TipWords() or ns.TipWords()[0] != "Mark Size"
    # the mouse: the game's options, as before
    ns.GlobeByMouse()
    ns.SettingsOpen()
    assert ns.HereTitle() != "Settings" or ns.HereShowing() is None


def c50():
    """The ten questions by three pairs of hands that have set nothing up: a gamepad alone, keys alone, the left button alone; each answered in so many presses; and a crowd gone through one way without going back"""
    def hands(how, zone=True, full=True):
        g = Hands(full=full)
        g.count = 0
        if how == "keys":
            g.mouse(300, 300)
        g.frames(120)
        if zone:                          # (Where I Am: one press, counted where the question needs it)
            g.ns.GlobeKey("me") if how == "mouse" else g.pad("PADLSTICK", n=60) if how == "pad" else g.key("HOME", n=60)
            if how == "mouse":
                g.ns.GlobeByMouse()
                g.frames(60)
        return g

    def press(g, how, *all):
        for one in all:
            g.count += 1
            if how == "pad":
                g.pad(one, n=60)
            else:
                g.key(one.split("-")[-1], n=60, ctrl=one.startswith("CTRL-"), shift=one.startswith("SHIFT-"))

    def lines(g):
        return [l.text for l in g.ns.HereState().all.values()]
    KEYS = {"here": ("PADDRIGHT", "CTRL-H"), "me": ("PADLSTICK", "HOME"), "log": ("PADDLEFT", "CTRL-L"), "press": ("PAD1", "ENTER"),
            "right": ("PADRSHOULDER", "SHIFT-RIGHT"), "back": ("PAD2", "ESCAPE")}
    got = {}
    for n, how in enumerate(("pad", "keys")):
        k = {name: both[n] for name, both in KEYS.items()}
        # 1, 2: you and where to go next are there as it opens
        g = hands(how, zone=False)
        assert g.ns.G.Seen and any(m.source == "next" for m in g.ns.Marks.Shown().values()), "no next stop"
        # 4: the zones for your level, best first
        press(g, how, k["here"])
        assert g.ns.HereState().title.startswith("Zones For Level") and g.ns.HereLine(), g.ns.HereState().title
        got[how, 4] = g.count
        # 3: from there, what is in the first of them
        press(g, how, k["press"])
        assert g.ns.HereState().title == "What Is Here" and any("your quests" in l for l in lines(g)), lines(g)
        # 3, 9: what is in the zone you are in, what is ready to hand in, and what is not discovered yet
        g = hands(how)
        press(g, how, k["here"])
        assert any("to hand in" in l for l in lines(g)) and any("not yours yet" in l for l in lines(g)), lines(g)
        got[how, 3] = got[how, 9] = g.count
        # 6: how to get to a mark at hand: how far, how long
        g = hands(how)
        for _ in range(3):
            press(g, how, k["right"])
            if g.ns.TipDoes() == "how to get there":
                break
        press(g, how, k["press"])
        assert g.ns.CardShown() and "Zephra" not in g.ns.CardWords(), g.ns.CardShown()
        got[how, 6] = g.count
        # 7: the quest log, what is ready to hand in first
        g = hands(how)
        press(g, how, k["log"])
        assert g.ns.GlobeCovered()
        got[how, 7] = g.count
        # 8: the group: who is out of the picture has a pointer at its edge; all of them, in the menu
        g = hands(how)
        globe_shot.group(g)
        g.frames(20)
        if how == "keys":                 # (in use already, as it was before the group came)
            g.mouse(300, 300)
            g.key("LEFT", n=60)
        press(g, how, "PADDDOWN" if how == "pad" else "SPACE")
        at = lines(g).index("Your Group")
        press(g, how, *["PADDDOWN" if how == "pad" else "DOWN"] * (at - g.ns.HereSel() + 1), k["press"])
        assert any("Kargal" in l for l in lines(g)), lines(g)
        got[how, 8] = g.count
        # 5: a place by its name: the presses before the first letter
        g = hands(how)
        if how == "pad":
            press(g, how, "PADDDOWN")
            press(g, how, *["PADDDOWN"] * (lines(g).index("Find A Place") - g.ns.HereSel() + 1), "PAD1")
        else:
            press(g, how, "CTRL-F")
        assert g.ns.FindBox().shown and (how == "keys" or g.ns.LettersOn())
        got[how, 5] = g.count
        # 10: away with it, from the whole globe
        g = hands(how, zone=False)
        if how == "pad":
            press(g, how, k["back"])
        else:
            g.count = 1
            g.ns.GlobeWindow()[0].Hide(g.ns.GlobeWindow()[0])       # (what Escape does with nothing open: cycle 37)
            g.frames(60)
        assert not g.ns.GlobeShown()
        got[how, 10] = g.count
    # (10, from a zone, by gamepad: the whole globe, and away)
    g = hands("pad")
    press(g, "pad", "PADRSTICK", "PAD2")
    assert not g.ns.GlobeShown()
    # the left button alone, no wheel: what is here by the zone's scroll; the zones for your level from Go To; the quest log
    g = hands("mouse", full=False)
    scroll = g.ns.ChartState().scroll
    scroll.scripts["OnMouseUp"](scroll, "LeftButton")
    g.frames(60)
    assert g.ns.HereState().title == "What Is Here" and any("to hand in" in l for l in lines(g)), g.ns.HereState().title
    bar = {b.words: b.frame for b in g.ns.BarState().buttons.values()}
    bar["Go To"].scripts["OnClick"](bar["Go To"], "LeftButton")
    said = [str(k.text) for k in g.stub.menu.kids.values()]
    assert "Zones For Your Level" in said and any(s.startswith("Next Stop") for s in said) and "Find A Place" in said, said
    bar["Quest Log"].scripts["OnClick"](bar["Quest Log"], "LeftButton")
    g.frames(30)
    assert g.ns.GlobeCovered()
    most = {3: (1, 1), 4: (1, 1), 5: (4, 1), 6: (3, 3), 7: (1, 1), 8: (5, 5), 9: (1, 1), 10: (1, 1)}
    for (how, q), n in got.items():
        assert n <= most[q][how == "keys"], (how, q, n)
    if os.environ.get('MEASURE'):
        print(sorted(got.items()))
    # a crowd, one way: never back to one it has been to, and out of it
    g = hands("pad")
    names = []
    for _ in range(8):
        g.pad("PADRSHOULDER", n=90)
        m = g.ns.Marks.Hot()
        if m:
            names.append((m.source, m.name))
    assert len(names) == len(set(names)) and len(names) >= 5 and any("Ratchet" in n for _, n in names), names
    # and the names of what a quest gives keep the color of how good it is, dark enough for paper
    g.set("globeQuestLog", True)
    g.frames(20)
    g.lua.execute("function GetItemQualityColor() return 0.12, 1, 0 end")
    g.ns.QuestDetails(801)
    g.frames(40)
    prize = [q.frame.name for q in g.ns.QuestLogState().prizes.values() if q.name == "Raptor Hide Belt"][0]
    ink = prize.GetTextColor(prize)
    assert 0.25 < ink[1] < 0.6 and ink[1] > 3 * ink[0], ink


def run(job):
    module, name = job
    began = time.time()
    try:
        getattr(importlib.import_module(module), name)()
        return name, time.time() - began, None
    except BaseException:
        return name, time.time() - began, traceback.format_exc()


def main(only=(), module="globe_hands", what="in everyone's hands"):
    """Every cN() of a module, or only those named, side by side."""
    all_of = vars(importlib.import_module(module))
    names = sorted((n for n in all_of if n[0] == "c" and n[1:].isdigit() and (not only or n[1:] in only)), key=lambda n: int(n[1:]))
    failed = 0
    with multiprocessing.Pool(max(1, min(len(names), (os.cpu_count() or 2) - 1))) as pool:
        for name, secs, wrong in pool.imap(run, [(module, n) for n in names]):
            print("  cycle %s, %s  (%.0f s)" % (name[1:], all_of[name].__doc__, secs))
            if wrong:
                failed += 1
                print("".join(wrong[-1500:]))
    if failed:
        print("Globe (Thread), %s: %d failed." % (what, failed))
        sys.exit(1)
    print("Globe (Thread), %s: all passed." % what)


if __name__ == "__main__":
    main(sys.argv[1:])
