"""Globe (Thread)'s maps of dungeons, buildings, cities, battlegrounds and the land: the checks of cycles 51 to 100
(GLOBE-CYCLES-3.md).

    python lua_globe.py maps             all of them, side by side (each has a session of its own)
    python lua_globe.py maps 51 54       only those

A session is the player of globe_hands.py, put in a dungeon, a house, a city or a battleground; what is pressed is
pressed as there. The game's pictures of rooms are not here: what is looked at is where they are laid and how.
"""
import os
import re
import sys

import globe_hands
import globe_shot
import lua_globe
from globe_hands import Hands


class Maps(Hands):
    def __init__(self, dungeon=None, at=None, city=None, field=None, inside=None, style="parchment", full=True, before="", **k):
        """dungeon: the game's number for the one you are in; at: where the game says you are in it, if it does.
        city, field: the game's map of the city or battleground you are in. inside: (land, north, west, the game's word)."""
        super().__init__(full=False, before=before, **k)
        self.ns.Toggle(False)
        p = self.stub.player
        self.home = p.map, p.x, p.y
        self.set("globeStyle", style)
        self.enter(dungeon, at, city, field, inside)
        self.ns.Toggle(True)
        if full:
            self.ns.GlobeFull(True)
        self.frames(20)

    def enter(self, dungeon=None, at=None, city=None, field=None, inside=None):
        s, p = self.stub, self.stub.player
        s.instance, s.instanceId, s.noPlace = dungeon is not None, dungeon, dungeon is not None and at is None
        s.bestMap = city or field
        s.indoors = inside is not None
        p.map, p.x, p.y = self.home
        if at:
            p.map, p.x, p.y = dungeon, at[0], at[1]
        if city:
            p.map, p.x, p.y = 1, 1677.6, -4315.7
        if field:
            p.map, p.x, p.y = 489, 1500.0, 1700.0
        if inside:
            p.map, p.x, p.y, s.minimapZone = inside

    def walk(self, north, west, n=8):
        self.stub.player.x, self.stub.player.y = north, west
        self.frames(n)

    @property
    def flat(self):
        return self.ns.FlatState()

    def scroll(self):
        """What the scroll says: its name and the line under it; None with no scroll."""
        c = self.ns.ChartState()
        return c.scroll and (c.scroll.name.text, c.scroll.more.text, c.scroll.here.text) or None

    def event(self, name, *args):
        self.stub.Fire(name, *args)

    def menu(self, what):
        """What a menu of the globe's has in it, as the mouse gets it: words -> the button."""
        if what == "tools":
            as_list, self.ns.MenuAsList = self.ns.MenuAsList, self.lua.eval("function() return false end")
            self.ns.GlobeTools()
            self.ns.MenuAsList = as_list
        else:
            lua_globe.menu_key(self.ns, what)
        return {re.sub(r"[|]c\w{8}|[|]r", "", k.text): k for k in self.stub.menu.kids.values() if k.text}

    def tip(self):
        """The tooltip's words; "" while none is up."""
        tip = self.ns.TipState().frame
        return "\n".join(tip.lines[i].GetText(tip.lines[i]) or "" for i in range(1, int(tip.n) + 1)) if tip.IsShown(tip) else ""

    def words(self):
        """What is written on a flat map's plates (Plaques.lua)."""
        return [p.words for p in self.ns.PlaquesState().values()]

    def click(self, x, y, button="LeftButton", n=1):
        self.mouse(x, y)
        self.frames(3)
        self.view.scripts["OnMouseDown"](self.view, button)
        self.view.scripts["OnMouseUp"](self.view, button)
        self.frames(n)

    def rect(self, region):
        return tuple(self.lua.globals().SHOT.Rect(region))


INN = (0, -9465.0, 24.0, "Lion's Pride Inn")


# ---------------------------------------------------------------- the cycles
def c51():
    """the scroll on every map: name, levels and north; the game's own levels before the old ones; nothing loose over the rooms"""
    g = Maps(36)
    assert g.scroll() == ("Deadmines", "About levels 17-26", "Your place is not given"), g.scroll()
    assert not g.ns.G.ZoneText().shown and g.ns.ChartState().scroll.north.rec.turn == 0, "loose words over the rooms, or north not up"
    # the button is under the scroll, and what is opened in that corner is under it
    row = [f for f in g.stub.frames.values() if f.shown and f.GetText and f.GetText(f) == "Globe" and f.fits]
    low = g.rect(g.ns.ChartState().scroll)[1]
    assert len(row) == 1 and g.rect(row[0])[3] <= low, low
    assert g.ns.CornerHigh() > g.ns.CartoucheHigh() + 20
    # in the window, the buttons are over the rooms, not under them
    small = Maps(36, full=False)
    canvas = small.ns.G.Frames()[2]
    for f in small.stub.frames.values():
        if f.shown and f.GetText and f.GetText(f) in ("Globe", "All") and f.fits:
            assert f.GetFrameLevel(f) > canvas.GetFrameLevel(canvas), (f.GetText(f), "is under the rooms")
    # the game says where you are after all: the scroll no longer says it does not
    g.stub.noPlace = False
    g.enter(36, (-160.0, -500.0))
    g.frames(10)
    assert g.scroll()[2] == "What Is Here" and g.flat.me, g.scroll()
    # the group finder's levels come first, and are not "about"
    g.lua.execute("""C_LFGList = { GetAvailableActivities = function() return { 1, 2 } end, GetActivityInfoTable = function(id)
        return { mapID = 36, minLevelSuggestion = id == 1 and 18 or 19, maxLevelSuggestion = 23, maxNumPlayers = 5 } end }""")
    g.ns.DungeonsForget()
    g.ns.G.Changed()
    g.frames(3)
    assert g.scroll()[1] == "Levels 18-23", g.scroll()
    for id, words in ((409, "Raid for 40"), (209, "About levels 44-54"), (2784, "Dungeon"), (369, "")):
        g.ns.InsideOpen(id)
        g.frames(3)
        assert g.scroll()[1] == words, (id, g.scroll())
        more = g.ns.ChartState().scroll.more
        assert g.ns.TextWide(more) <= more.rec.w + 0.5, (words, "does not fit on the scroll")
    g.said()
    # a building says where it stands; a city whose it is; a battleground how many a side
    g = Maps(inside=INN)
    assert g.scroll()[:2] == ("Lion's Pride Inn", "In Goldshire"), g.scroll()
    g = Maps(city=1454)
    assert g.scroll()[:2] == ("Orgrimmar", "City of the Horde"), g.scroll()
    g = Maps(field=1460)
    assert g.scroll()[:2] == ("Warsong Gulch", "Battleground, 10 a side"), g.scroll()
    # back on the globe, the scroll is the zone's again and can be pressed
    g.ns.FlatClose()
    g.frames(60)
    assert not g.scroll() or g.scroll()[2] in ("What Is Here", "Zones For You"), g.scroll()
    # with the scroll turned off, the name and the words are where they were
    g = Maps(36)
    g.set("globeCartouche", False)
    g.frames(3)
    assert not g.scroll() and g.ns.G.ZoneText().shown and g.ns.G.ZoneText().text == "Deadmines"
    g.said()


def c52():
    """how far is that: the scale bar on every flat map, as long as it says; coordinates only where they are true, and in a dungeon how far the pointer is from you"""
    g = Maps(36, (-160.0, -500.0))
    bar = g.ns.ChartState().bar
    k = g.flat.inside.k
    assert bar and abs(bar.length - bar.yards * k) < 1e-6 and "yards" in bar.text and "on foot" in bar.text, bar and (bar.text, bar.length, k)
    was = bar.yards
    g.mouse(0, 0)
    for _ in range(4):
        g.view.scripts["OnMouseWheel"](g.view, 1)
        g.frames(2)
    g.frames(40)
    bar, k = g.ns.ChartState().bar, g.flat.inside.k
    assert bar.yards < was and abs(bar.length - bar.yards * k) < 1e-6, "closer in, the bar says as many yards as before"
    # 60 yards east of you, by the pointer; no numbers of the zone outside
    x, y = g.flat.me[1], g.flat.me[2]
    g.mouse(x + 60 * k, y)
    g.frames(10)
    assert g.ns.PlacesState().coords == "Cursor: 60 yards east", g.ns.PlacesState().coords
    g.stub.noPlace = True
    g.frames(10)
    assert g.ns.PlacesState().coords == "", "numbers without a place"
    g.said()
    # a battleground: its own coordinates, for you and for the pointer, and its scale by the game's word for its size
    g = Maps(field=1460)
    bar = g.ns.ChartState().bar
    assert bar and abs(bar.length - bar.yards * g.flat.w / (2041.7 - 895.8)) < 1e-3, bar and (bar.length, bar.yards)
    g.mouse(0, 0)
    g.frames(10)
    said = g.ns.PlacesState().coords
    assert said.startswith("Player: ") and said.endswith("Cursor: 50.0, 50.0"), said
    g.mouse(-600, 0)
    g.frames(10)
    assert "Cursor" not in g.ns.PlacesState().coords
    # a city and a house have theirs too, and the globe's comes back after them
    g = Maps(city=1454)
    assert g.ns.ChartState().bar and "Player" in g.ns.PlacesState().coords
    g = Maps(inside=INN)
    assert g.ns.ChartState().bar.yards <= 50, g.ns.ChartState().bar.text
    g.said()


def c53():
    """ink and paper: the ground round a dungeon's rooms faint and with no hard edge, the rooms strong on it; as strong as rooms where the dungeon is the ground; a long name whole on the scroll"""
    def grounds(g):
        mine = [o.rec for o in g.lua.globals().SHOT.all.values() if o.rec.vis and o.rec.layer == "BACKGROUND" and o.rec.sub in (-7, -6) and not o.globePass]
        return [r for r in mine if r.sub == -7], [r for r in mine if r.sub == -6]
    shown = lambda g: g.flat.inside
    g = Maps(189)
    ground, ends = grounds(g)
    rooms = [t for t in g.lua.globals().SHOT.all.values() if t.rec.vis and t.globePass]
    assert ground and rooms and max(r.alpha for r in ground) < 0.5 * min(t.rec.alpha for t in rooms), "the ground is as strong as the rooms"
    assert not shown(g).open and shown(g).strips == len(ends) > 0 and all(r.grad for r in ends), (shown(g).strips, len(ends))
    assert g.scroll()[0] == "Scarlet Monastery" and g.ns.TextWide(g.ns.ChartState().scroll.name) <= g.ns.ChartState().scroll.name.rec.w + 0.5, "the name is cut short"
    # gone with the map, and drawn in the other look's color
    g.set("globeStyle", "minimap")
    g.frames(3)
    ground, ends = grounds(g)
    assert ground and all(r.tint[1] < 0.7 for r in ground), "the ground is not darker than the rooms"
    was = shown(g).strips
    g.ns.InsideOpen(409)
    g.frames(3)
    assert shown(g).strips == 0 and not grounds(g)[1] and was > 0, "the ends of another dungeon's ground stayed"
    for id in (209, 309, 509):
        g.ns.InsideOpen(id)
        g.frames(3)
        assert shown(g).open, (id, "lies under the open sky")
    g.set("globeStyle", "parchment")
    g.frames(3)
    assert min(r.alpha for r in grounds(g)[0]) > 0.8, "the ground that is the dungeon is faint"
    for id in (36, 33, 189, 47):
        g.ns.InsideOpen(id)
        g.frames(3)
        assert not shown(g).open, id
    g.said()


def c54():
    """floor by floor: a column with a button a floor, the highest at the top; the one picked drawn over the others, which are faint; by mouse, wheel, keys and gamepad; not where there is one floor"""
    g = Maps(36)
    st = g.ns.FloorsState()
    words = [st.list[i].GetText(st.list[i]) for i in range(1, st.many + 2)]
    assert words == ["All", "4", "3", "2", "1"], words
    boxes = [g.rect(st.list[i]) for i in range(1, st.many + 2)]
    globe = next(g.rect(f) for f in g.stub.frames.values() if f.shown and f.GetText and f.GetText(f) == "Globe" and f.fits)
    assert all(a[1] >= b[3] and a[0] == b[0] for a, b in zip([globe] + boxes, boxes)), "not one under the other"
    drawn = lambda: [t for t in g.lua.globals().SHOT.all.values() if t.rec.vis and t.globePass]
    lit = lambda: [st.list[i].GetText(st.list[i]) for i in range(1, st.many + 2) if st.list[i].light and st.list[i].light.rec.vis]
    many = len(drawn())
    assert g.flat.inside.faint == 0 and lit() == ["All"]
    seen = 0
    for i in range(2, st.many + 2):
        st.list[i].scripts["OnClick"](st.list[i], "LeftButton")
        g.frames(2)
        now = g.flat.inside
        assert now.floor == st.many + 2 - i and lit() == [str(now.floor)], (i, now.floor, lit())
        full = [t for t in drawn() if t.rec.layer == "BORDER"]
        faint = [t for t in drawn() if t.rec.layer == "BACKGROUND"]
        assert full and len(full) + len(faint) == many and now.faint == len(faint), (len(full), len(faint), many)
        assert min(t.rec.alpha for t in full) > 3 * max(t.rec.alpha for t in faint), "the other floors are as strong"
        seen += len(full)
    assert seen == many, "a room on two floors, or on none"
    # the wheel with Ctrl, the keys, the gamepad: one up, and round
    g.stub.ctrl = True
    k = g.flat.inside.k
    g.view.scripts["OnMouseWheel"](g.view, 1)
    g.frames(2)
    assert g.flat.inside.floor == 2 and g.flat.inside.k == k, "the wheel with Ctrl zoomed"
    g.stub.ctrl = False
    g.key("DOWN", ctrl=True)
    g.key("DOWN", ctrl=True)
    assert g.flat.inside.floor is None and not g.flat.inside.faint
    for want in (1, 2, 3, 4, None):
        g.pad("PADDUP")
        assert g.flat.inside.floor == want and not g.ns.ListOn(), (g.flat.inside.floor, want)
    foot = [tuple(x.values()) for x in g.ns.HintsState().shown.values()]
    assert any(x[1] == "Next floor" for x in foot), foot
    g.said()
    # the highest dungeons have no more floors than can be gone through, and the column stays in a small window
    for id in (90, 109, 531, 429, 349):
        g.ns.InsideOpen(id)
        g.frames(2)
        assert 2 <= g.ns.FloorsState().many <= 8, (id, g.ns.FloorsState().many)
    g.ns.GlobeFull(False)
    g.ns.GlobeWindow()[0].SetSize(g.ns.GlobeWindow()[0], 420, 464)
    g.frames(5)
    g.ns.InsideOpen(90)
    g.frames(5)
    st, pic = g.ns.FloorsState(), g.rect(g.view)
    for i in range(1, st.many + 2):
        r = g.rect(st.list[i])
        assert r[0] >= pic[0] and r[1] >= pic[1] and r[2] <= pic[2] and r[3] <= pic[3], (i, r, pic)
    # what is opened at the left stands beside the column; one floor has none
    g.ns.InsideOpen(389)
    g.frames(3)
    assert g.ns.FloorsWide() > 30
    g.ns.FlatClose()
    g.frames(5)
    assert g.ns.FloorsState() is None and g.ns.FloorsWide() == 0, "the column stayed on the globe"
    g.said()


def c55():
    """all its parts: a dungeon in parts opens whole, each part named at its place; a press on one, by mouse or keys, goes to it, and back is the whole; what is opened lies clear of the scroll and the floors"""
    g = Maps(189)
    whole = g.flat.inside
    names = {p.words: p for p in g.ns.PlaquesState().values()}
    assert set(names) == {"Graveyard", "Library", "Armory", "Cathedral"} and whole.rooms == 114 and g.ns.FloorsState() is None, (list(names), whole.rooms)
    marks = {m.name: m for m in g.ns.Marks.Shown().values()}
    assert all(abs(p.x - marks[n].sx) < 60 and abs(p.y - marks[n].sy) < 30 for n, p in names.items()), "a name away from its part"
    # a press on the mark; on its rooms, away from the mark; and the keys
    click = g.click
    click(marks["Library"].sx, marks["Library"].sy)
    ks = []
    for _ in range(40):
        ks.append(g.flat.inside.k)
        g.frames(1)
    assert ks[-1] > 4 * whole.k and all(b >= a - 1e-9 for a, b in zip(ks, ks[1:])) and len(set(ks)) > 5, "it does not move there"
    assert g.scroll()[1] == "Library, 29-39" and "Library" not in g.words(), (g.scroll(), g.words())
    more = g.ns.ChartState().scroll.more
    assert g.ns.TextWide(more) <= more.rec.w + 0.5
    assert g.ns.BackSays() == "The whole dungeon"
    click(0, 0, "RightButton")
    g.frames(40)
    assert g.scroll()[1] == "About levels 28-45" and abs(g.flat.inside.k - whole.k) < 1e-6 and abs(g.flat.inside.north - whole.north) < 1e-3
    marks = {m.name: m for m in g.ns.Marks.Shown().values()}
    click(marks["Graveyard"].sx - 60, marks["Graveyard"].sy + 40)
    g.frames(40)
    assert g.scroll()[1] == "Graveyard, 26-36" and g.ns.FloorsState().many == 3, g.scroll()
    g.key("BACKSPACE")
    g.frames(40)
    g.key("TAB")
    first = g.ns.Marks.Hot().name
    g.key("ENTER")
    g.frames(40)
    assert g.scroll()[1].startswith(first), (first, g.scroll())
    g.pad("PAD2")
    g.frames(40)
    assert g.flat and g.scroll()[1] == "About levels 28-45"
    g.pad("PAD2")
    g.frames(40)
    assert not g.flat, "back from the whole is the globe"
    # at once with Reduce Motion
    g.set("globeStill", True)
    g.ns.InsideOpen(429)
    g.frames(3)
    was = g.flat.inside.k
    g.ns.InsidePart(g.ns.FlatNow().parts[3])
    g.frames(1)
    k = g.flat.inside.k
    g.frames(10)
    assert k > was and g.flat.inside.k == k and g.scroll()[1] == "East Wing, 55-58", (was, k, g.scroll())
    more = g.ns.ChartState().scroll.more
    assert g.ns.TextWide(more) <= more.rec.w + 0.5
    g.said()
    # the game says where you are: the map opens in that part, and back is still the whole
    g = Maps(189, (255.4, -209.1))
    assert g.scroll()[1] == "Library, 29-39" and g.flat.me, g.scroll()
    g.key("BACKSPACE")
    g.frames(40)
    assert g.scroll()[1] == "About levels 28-45"
    g.said()
    # made larger, a map is fitted again; one you have zoomed stays as you left it
    g = Maps(36, full=False)
    small = g.flat.inside.k
    g.ns.GlobeFull(True)
    g.frames(5)
    assert g.flat.inside.k > small * 1.3, "full screen, and the map as small as in the window"
    g.view.scripts["OnMouseWheel"](g.view, 1)
    g.frames(40)
    k = g.flat.inside.k
    g.ns.GlobeFull(False)
    g.frames(5)
    assert g.flat.inside.k == k
    # what a map opens on is clear of the scroll and of the floors, in the window and full; the lair's own halls
    for full in (True, False):
        g = Maps(36, full=full)
        for id in (36, 33, 43, 90, 189, 230, 409, 429, 469):
            g.ns.InsideOpen(id)
            g.frames(3)
            now = g.ns.FlatNow()
            n, w, _, hn, hw = [now.inside.fit[i] for i in range(1, 6)]
            left, top = (now.cw - w - hw) * now.k + now.w / 2, now.h / 2 - (n + hn - now.cn) * now.k
            wide, high = g.ns.CornerBox()
            assert left >= wide - 1 or top >= high - 1, (id, full, "under the scroll", left, top, wide, high)
            assert left >= (40 if now.floors > 1 else 0), (id, full, "under the floors", left)
            assert left + 2 * hw * now.k <= now.w and top + 2 * hn * now.k <= now.h, (id, full, "does not fit")
        assert all(abs(a - b) < 200 for a, b in ((now.cn, -7573), (now.cw, -1099))), "the lair opens on another hall"
    g.said()


WAYS = """function(ns) local out = {} for id, list in pairs(ns.DUNGEON_WAYS) do for _, way in ipairs(list) do
    local mp, on = ns.InsideMapOf(id), nil
    for _, slack in ipairs({ 6, 110 }) do on = on or ns.InsideRoomAt(mp, way[1], way[2], slack) and slack end
    local ty, tx = math.floor((32 * 1600 / 3 - way[1]) / (1600 / 3)), math.floor((32 * 1600 / 3 - way[2]) / (1600 / 3))
    local part
    for _, one in ipairs(mp.parts or {}) do local b = one.box if way[1] > b[1] and way[1] < b[2] and way[2] > b[3] and way[2] < b[4] and (not one.Has or one.Has(way[1], way[2])) then part = one.name .. (one.side or '') end end
    out[#out + 1] = { id, way[3] or '', on or 0, mp.tiles and mp.tiles[ty * 64 + tx] and 1 or 0, part or '',
        math.abs(way[1] - mp.fit[1]) < mp.fit[4] + 60 and math.abs(way[2] - mp.fit[2]) < mp.fit[5] + 60 and 1 or 0 } end end return out end"""


def c56():
    """where you come in: the ways in marked and named, each on its dungeon's own rooms and in the part it says; Where I Am goes there while the game gives no place, and back to the whole"""
    g = Maps(36)
    for row in g.lua.eval(WAYS)(g.ns).values():
        id, name, slack, ground, part, fits = row.values()
        assert slack == 6 or ground, (id, name, "is on none of its rooms, nor its ground")
        assert fits, (id, name, "is outside what the map opens on")
        if id in (189, 429):
            assert part and (part.split()[0] in name or any(side in part and side in name for side in ("North", "East", "West"))), (id, name, part)
    def ways():
        return [m for m in g.ns.Marks.Shown().values() if m.source == "waysin"]
    assert [m.name for m in ways()] == ["Way in"] and ways()[0].icon.endswith("mark_door")
    m = ways()[0]
    now = g.ns.FlatNow()
    assert abs(m.sx - (now.cw + 385.5) * now.k) < 0.01 and abs(m.sy - (-14.6 - now.cn) * now.k) < 0.01, "the way in is not where it is"
    assert g.words() == ["Way in"]
    whole = now.k
    g.mouse(m.sx, m.sy)
    g.frames(5)
    assert g.ns.Marks.Hot() and "Where you come into Deadmines" in g.tip(), g.tip()
    # Where I Am: there, and again the whole; the globe opened again leaves the map as it is
    g.ns.CenterOnMe()
    g.frames(40)
    now = g.ns.FlatNow()
    assert now.k > whole and abs(now.cn + 14.6) < 60 and abs(now.cw + 385.5) < 60, (now.k, now.cn, now.cw)
    m = ways()[0]
    assert abs(m.sx) < 120 and abs(m.sy) < 90, (m.sx, m.sy)
    g.ns.CenterOnMe()
    g.frames(40)
    assert abs(g.ns.FlatNow().k - whole) < 1e-6
    # by key, found with Next Mark; two ways in are told apart; the parts' names have the room on the whole
    g.mouse(300, 200)
    g.key("UP", n=2)
    g.key("TAB")
    assert g.ns.Marks.Hot() and g.ns.Marks.Hot().name == "Way in"
    g.ns.InsideOpen(329)
    g.frames(4)
    assert sorted(g.words()) == ["Main gate", "Service entrance"], g.words()
    g.ns.InsideOpen(189)
    g.frames(4)
    assert len(ways()) == 4 and not any("way in" in w for w in g.words())
    g.ns.InsidePart(g.ns.FlatNow().parts[3])
    g.frames(40)
    assert g.words() == ["Library way in"]
    # where the game says where you are, Where I Am is you
    g.ns.FlatClose()
    g = Maps(230, (830.0, -349.0))
    g.ns.CenterOnMe()
    g.frames(10)
    assert abs(g.ns.FlatNow().cn - 830) < 1 and g.flat.me
    g.ns.FlatClose()
    g.frames(5)
    assert not [m for m in g.ns.Marks.Shown().values() if m.source == "waysin"], "a dungeon's marks on the globe"
    g.said()


def c57():
    """I am here: the room you stand in shown to the map once, by its name, by mouse and by keys; the map opens round it and goes with you from room to room; taken back; learned by itself where the game gives your place"""
    g = Maps(230)
    s = g.stub
    button = lambda: next((f for f in s.frames.values() if f.shown and f.GetText and f.GetText(f) == "I Am Here" and f.fits), None)
    assert not button() and g.scroll()[2] == "Your place is not given", "asked to show a room the game has no name for"
    def room(name, n=40):
        s.minimapZone = name
        g.event("ZONE_CHANGED_INDOORS")
        g.frames(n)
    room("Blackrock Depths")
    assert not button(), "the dungeon's own name is no room"
    room("The Grim Guzzler")
    assert g.scroll()[2] == "The Grim Guzzler" and button(), g.scroll()
    globe = next(f for f in s.frames.values() if f.shown and f.GetText and f.GetText(f) == "Globe" and f.fits)
    assert g.rect(button())[0] >= g.rect(globe)[2] and g.rect(button())[1] == g.rect(globe)[1]
    # the press where no room is, is not taken; one on a room is
    whole = g.ns.FlatNow().k
    button().scripts["OnClick"](button(), "LeftButton")
    assert g.ns.BackSays() == "Never mind"
    n1 = g.ns.FlatNow()
    off = next((x, y) for x in range(-800, 801, 40) for y in range(-400, 401, 40)
        if not g.lua.eval("function(ns, x, y) local n, w = ns.InsidePlace(x, y) return ns.InsideRoomAt(ns.FlatNow().inside, n, w, 8) ~= nil end")(g.ns, x, y))
    g.click(*off)
    assert g.ns.NextPressWaits() and not [m for m in g.ns.Marks.Shown().values() if m.source == "youin"]
    on = next((x, y) for x in range(100, 801, 20) for y in range(60, 401, 20)
        if g.lua.eval("function(ns, x, y) local n, w = ns.InsidePlace(x, y) return ns.InsideRoomAt(ns.FlatNow().inside, n, w, 0) ~= nil end")(g.ns, x, y))
    north, west = g.lua.eval("function(ns, x, y) local n, w = ns.InsidePlace(x, y) return { n, w } end")(g.ns, *on).values()
    g.click(*on)
    g.frames(40)
    now = g.ns.FlatNow()
    assert "You: The Grim Guzzler" in g.words() and now.k > whole and abs(now.cn - north) < 60, (g.words(), now.cn, north)
    assert not button()
    # another room, shown by keys: the cross; then back into the first, and the map goes with you
    room("Shadowforge City")
    assert button() and not any("You:" in w for w in g.words())
    g.ns.IAmHere()
    g.down("DOWN")
    g.frames(20)
    g.up("DOWN")
    for _ in range(30):
        g.key("ENTER", n=2)
        if not g.ns.NextPressWaits():
            break
        g.down("DOWN")
        g.frames(6)
        g.up("DOWN")
    g.frames(40)
    assert "You: Shadowforge City" in g.words(), g.words()
    there = g.ns.FlatNow().cn
    room("The Grim Guzzler")
    assert "You: The Grim Guzzler" in g.words() and abs(g.ns.FlatNow().cn - north) < 60 and there != g.ns.FlatNow().cn, (g.words(), there, north, g.ns.FlatNow().cn, g.ns.FlatNow().near)
    # closed and opened again, and in another session: round that room
    g.ns.FlatClose()
    g.frames(10)
    g.ns.Toggle(False)
    g.ns.Toggle(True)
    g.frames(10)
    assert abs(g.ns.FlatNow().cn - north) < 1 and g.ns.FlatNow().k > whole, "it does not open round the room"
    # moved by hand it stays; taken back, the room is not known
    g.down("RIGHT")
    g.frames(10)
    g.up("RIGHT")
    g.frames(3)
    put = g.ns.FlatNow().cw
    room("Shadowforge City")
    assert g.ns.FlatNow().cw == put, "moved by hand, the map went off"
    g.ns.Undo()
    g.frames(4)
    assert button() and "You: Shadowforge City" not in g.words()
    # Back, while a press is waited for, only ends that
    g.ns.IAmHere()
    g.key("BACKSPACE")
    assert g.flat and not g.ns.NextPressWaits()
    assert "I Am Here" in g.menu("tools"), g.menu("tools")
    # where the game gives your place, it learns by itself
    s.noPlace = False
    s.player.map = 230
    room("The Lyceum", 2)
    g.walk(458.0, 26.0, 70)
    g.walk(478.0, 26.0, 70)
    s.noPlace = True
    g.frames(10)
    at = g.lua.eval("PatchwerkForever_Thread_GlobeDB.rooms[230]['The Lyceum']")
    assert at and 458 <= at[1] <= 478 and at[2] == 26, at and (at[1], at[2])
    g.ns.CenterOnMe()
    g.frames(40)
    assert "You: The Lyceum" in g.words() and not button(), (g.words(), button() is not None, g.scroll())


def names(g, source="rooms"):
    return {m.name: m for m in g.ns.Marks.Shown().values() if m.source == source}


def c58():
    """the rooms the map has learned are written on it, on any visit; the one you are in says You; pressed, one is put somewhere else, taken off, and brought back; by keys too"""
    before = """PatchwerkForever_Thread_GlobeDB = PatchwerkForever_Thread_GlobeDB or {}
        PatchwerkForever_Thread_GlobeDB.rooms = { [230] = { ['The Grim Guzzler'] = { 865, -200, 0 }, ['Shadowforge City'] = { 700, -120, 0 }, ['The Lyceum'] = { 1020, -190, 14 } },
            [189] = { ["Huntsman's Cloister"] = { 200, -260, 0 } } }"""
    g = Maps(before=before)
    g.ns.InsideOpen(230)
    g.frames(5)
    assert sorted(names(g)) == ["Shadowforge City", "The Grim Guzzler", "The Lyceum"], "looked at from outside, the rooms have no names"
    assert set(names(g)) <= set(g.words()), g.words()
    for a in g.ns.PlaquesState().values():
        for b in g.ns.PlaquesState().values():
            assert a.words == b.words or abs(a.x - b.x) >= a.w + b.w or abs(a.y - b.y) >= a.h + b.h, ("written on each other", a.words, b.words)
    m = names(g)["The Lyceum"]
    g.mouse(m.sx, m.sy)
    g.frames(5)
    assert "The Lyceum" in g.tip() and "put it right" in g.tip(), g.tip()
    def press(name, what):
        m = names(g)[name]
        g.stub.menu = None
        g.click(m.sx, m.sy)
        [k for k in g.stub.menu.kids.values() if k.text and what in k.text][0].click()
        g.frames(3)
    press("The Lyceum", "Take It Off")
    assert "The Lyceum" not in names(g)
    g.ns.Undo()
    g.frames(3)
    assert "The Lyceum" in names(g)
    press("The Lyceum", "Somewhere Else")
    m = names(g)["Shadowforge City"]
    g.click(m.sx + 30, m.sy + 4, n=4)
    at = names(g)["The Lyceum"]
    assert abs(at.sx - m.sx - 30) < 1 and abs(at.sy - m.sy - 4) < 1, (at.sx, m.sx)
    whole = g.ns.FlatNow().k
    press("The Grim Guzzler", "Closer")
    g.frames(40)
    assert g.ns.FlatNow().k > whole and abs(g.ns.FlatNow().cn - 865) < 50
    # by keys: stepped to
    g.key("UP", n=2)
    seen = set()
    for _ in range(12):
        g.key("TAB", n=4)
        seen.add(g.ns.Marks.Hot() and g.ns.Marks.Hot().name)
    assert "The Grim Guzzler" in seen, seen
    # in it, the room you are in says You and not twice
    g.ns.FlatClose()
    g.enter(230)
    g.stub.minimapZone = "Shadowforge City"
    g.ns.Toggle(False)
    g.ns.Toggle(True)
    g.frames(10)
    assert "You: Shadowforge City" in g.words() and "Shadowforge City" not in names(g) and "The Grim Guzzler" in names(g), (g.words(), list(names(g)), g.scroll(), g.ns.FlatNow() and g.ns.FlatNow().ui)
    # Places off: the names go, you stay; on the whole of a dungeon in parts, the parts have the room
    g.set("globePlaces", False)
    g.frames(3)
    assert not names(g) and names(g, "youin")
    g.set("globePlaces", True)
    g.ns.InsideOpen(189)
    g.frames(4)
    assert "Huntsman's Cloister" not in g.words()
    g.ns.InsidePart(g.ns.FlatNow().parts[3])
    g.frames(40)
    assert "Huntsman's Cloister" in g.words()


def looks(g):
    """How the rooms on the map are drawn: the look -> how many."""
    out = {}
    for t in g.lua.eval("function(ns) return ns.InsideLooks() end")(g.ns).values():
        out[t] = out.get(t, 0) + 1
    return out


def c59():
    """the rooms you have been in are as they were and the others lighter, kept while the globe is closed and by the names shown to the map; another visit starts over; Fog Of War off, and all are alike"""
    g = Maps()
    def go_in(id, at=None):
        g.enter(id, at)
        g.event("PLAYER_ENTERING_WORLD")
        g.frames(60)
    # walked with the globe closed
    g.ns.Toggle(False)
    go_in(36, (-14.6, -385.5))
    for north, west in ((-60, -385), (-100, -400), (-140, -440)):
        g.walk(north, west, 60)
    g.ns.Toggle(True)
    g.frames(10)
    g.ns.InsideOut()
    g.ns.InsideGo(-190, -560, 900)
    g.frames(40)
    first = looks(g)
    assert first["ink"] >= 2 and first["light ink"] > first["ink"], first
    light = [t for t in g.lua.eval("function(ns) return ns.InsideLooks(true) end")(g.ns).values()]
    assert light and all(0.35 <= t.rec.alpha < 0.7 for t in light), "the others are not lighter, or not to be seen"
    g.walk(-190, -480, 60)
    more = looks(g)
    assert more["ink"] > first["ink"], (first, more)
    # the setting, both styles, a floor picked
    g.set("globeExplore", False)
    g.frames(3)
    assert "light ink" not in looks(g)
    g.set("globeExplore", True)
    g.set("globeStyle", "minimap")
    g.frames(3)
    assert looks(g) == {"plain": more["ink"], "dark": more["light ink"]}, looks(g)
    g.set("globeStyle", "parchment")
    g.ns.InsideFloorTo(1)
    g.frames(3)
    assert looks(g)["faint ink"] and looks(g)["light ink"], looks(g)
    g.ns.InsideFloorTo(None)
    # out for five minutes and back: the same visit; out for longer: another
    g.enter()
    g.event("PLAYER_ENTERING_WORLD")
    g.ns.InsideOpen(36)
    g.frames(5)
    assert set(looks(g)) == {"ink"}, "from outside, rooms are drawn as not been in"
    g.stub.time += 300
    go_in(36, (-190.0, -480.0))
    g.ns.InsideOpen(36)
    g.frames(5)
    assert looks(g)["ink"] == more["ink"], (looks(g), more)
    # started over by hand, and taken back
    g.menu("tools")["Start Over: Rooms Been In"].click()
    g.frames(3)
    assert "light ink" not in looks(g) or looks(g)["ink"] < more["ink"]
    g.ns.Undo()
    g.frames(3)
    assert looks(g)["ink"] == more["ink"]
    g.enter()
    g.event("PLAYER_ENTERING_WORLD")
    g.frames(30)
    g.stub.time += 2400
    go_in(36, (-14.6, -385.5))
    g.ns.InsideOpen(36)
    g.frames(5)
    assert looks(g)["ink"] < more["ink"], "a new visit has the last one's rooms"
    # no place given: nothing is lighter until a room is known by its name
    go_in(230)
    g.ns.InsideOpen(230)
    g.frames(5)
    assert set(looks(g)) == {"ink"}, looks(g)
    g.stub.minimapZone = "The Grim Guzzler"
    g.lua.execute("PatchwerkForever_Thread_GlobeDB.rooms = PatchwerkForever_Thread_GlobeDB.rooms or {} PatchwerkForever_Thread_GlobeDB.rooms[230] = { ['The Grim Guzzler'] = { 865, -200, 0 } }")
    g.frames(60)
    assert looks(g)["ink"] >= 1 and looks(g)["light ink"] > 30, looks(g)


def spot(g, x0=100, y0=60):
    """A point of the picture with a room under it and no mark near."""
    marks = [m for m in g.ns.Marks.Shown().values()]
    return next((x, y) for x in range(x0, 801, 20) for y in range(y0, 401, 20)
        if g.lua.eval("function(ns, x, y) local n, w = ns.InsidePlace(x, y) return ns.InsideRoomAt(ns.FlatNow().inside, n, w, 0) ~= nil end")(g.ns, x, y)
        and all(abs(m.sx - x) > 50 or abs(m.sy - y) > 50 for m in marks))


def pick(g, what):
    """The line of the menu that is up."""
    [k for k in g.stub.menu.kids.values() if k.text and what in k.text][0].click()
    g.frames(3)


def c60():
    """your own marks on a dungeon's map: a boss by its target's name or one written, a chest, a note, a place to meet, by mouse, by keys and by gamepad; kept; named anew, moved, taken off, and each taken back"""
    g = Maps(230)
    def put(what, at=None):
        x, y = at or spot(g)
        g.stub.menu = None
        g.click(x, y)
        lines = [k.text for k in g.stub.menu.kids.values() if k.text]
        pick(g, what)
        return x, y, lines
    x, y, lines = put("Chest")
    assert lines == ["Show Me The Way", "A Boss ...", "A Chest", "A Note ...", "A Place To Meet"], lines
    m = names(g, "own")["A Chest"]
    assert abs(m.sx - x) < 1 and abs(m.sy - y) < 1 and m.icon.endswith("mark_chest")
    # a click beside the rooms is nothing's; one with a boss targeted has its name
    off = next((x, y) for x in range(-800, 801, 40) for y in range(-400, 401, 40)
        if not g.lua.eval("function(ns, x, y) local n, w = ns.InsidePlace(x, y) return ns.InsideRoomAt(ns.FlatNow().inside, n, w, 8) ~= nil end")(g.ns, x, y))
    g.stub.menu = None
    g.click(*off)
    assert g.stub.menu is None and g.flat
    g.lua.execute("ZZ1, ZZ2 = UnitExists, UnitName UnitExists = function(u) return u == 'target' or ZZ1(u) end UnitName = function(u) if u == 'target' then return 'Plugger Spazzring' end return ZZ2(u) end")
    _, _, lines = put("Plugger")
    assert "A Boss: Plugger Spazzring" in lines
    assert "Plugger Spazzring" in g.words() and names(g, "own")["Plugger Spazzring"].icon.endswith("mark_boss")
    g.lua.execute("UnitExists, UnitName = ZZ1, ZZ2")
    # a note written: typed as it is, and Enter
    put("Note")
    box = g.ns.FindBox()
    assert g.ns.FindShown() and box.hint.GetText(box.hint) == "What does it say?"
    box.edit.SetText(box.edit, "the bar's back door")
    box.List()
    assert box.list[1].name == "The bar's back door", box.list[1].name
    box.Go()
    g.frames(3)
    assert "The bar's back door" in g.words(), g.words()
    # Find A Place is itself again after
    g.ns.FindAPlace()
    assert box.hint.GetText(box.hint).startswith("Place, item") and not box.ask
    box.Hide(box)
    # by keys: the cross, Enter, the list; the pin's key does the same
    g.mouse(0, 0)
    g.down("DOWN")
    g.frames(12)
    g.up("DOWN")
    x, y = spot(g)
    g.ns.InsideGo(*g.lua.eval("function(ns, x, y) local n, w = ns.InsidePlace(x, y) return { n, w } end")(g.ns, x, y).values())
    g.frames(40)
    g.key("ENTER")
    assert g.ns.ListOn(), "Enter offered nothing"
    for _ in range(12):
        if "Meet" in (g.ns.HereLine().text or ""):
            break
        g.key("DOWN")
    g.key("ENTER")
    g.frames(4)
    flag = names(g, "own").get("Meet Here")
    assert flag and abs(flag.sx) < 1 and abs(flag.sy) < 1, "by keys the mark is not at the cross"
    # by gamepad: letters pressed, any of them
    g.pad("PADDRIGHT", hold=2)            # (the D-pad steps through What Is Here, as on the globe; the second button leaves it)
    if g.ns.HereLine():
        g.pad("PAD2")
    assert g.flat and not g.ns.HereLine()
    at = spot(g)
    g.ns.InsideGo(*g.lua.eval("function(ns, x, y) local n, w = ns.InsidePlace(x, y) return { n, w } end")(g.ns, *at).values())
    g.frames(40)
    g.pad("PAD1")
    assert g.ns.ListOn(), (g.ns.Using(), g.ns.Marks.Hot() and g.ns.Marks.Hot().name, at, g.ns.HereState().title, g.ns.BackSays(), g.ns.HereLine() and g.ns.HereLine().text)
    for _ in range(12):
        if "Boss" in (g.ns.HereLine().text or ""):
            break
        g.pad("PADDDOWN")
    g.pad("PAD1")
    g.frames(4)
    assert g.ns.LettersOn() and all(g.ns.LettersState().live[i] for i in range(1, 27)), "not every letter can be pressed"
    g.pad("PAD1")
    g.pad("PADDRIGHT")
    g.pad("PAD1")
    wrote = box.list[1].name
    assert len(wrote) == 2 and wrote[0].isupper(), wrote
    assert g.lua.eval("function(ns) return (select(3, ns.LettersSay())) end")(g.ns) == "Call it " + wrote
    g.pad("PAD3")
    g.frames(4)
    if wrote not in names(g, "own"):
        g.ns.LettersStep("next")
        g.frames(4)
    assert wrote in names(g, "own"), (wrote, list(names(g, "own")))
    # pressed: named anew, moved, taken off; each taken back
    g.mouse(0, 0)
    for _ in range(2):                    # (the way in, then the whole)
        g.ns.CenterOnMe()
        g.frames(40)
    def menu(name, what):
        m = names(g, "own")[name]
        g.stub.menu = None
        g.click(m.sx, m.sy)
        pick(g, what)
    menu("A Chest", "Another Name")
    box.edit.SetText(box.edit, "The Vault")
    box.List()
    box.Go()
    g.frames(3)
    assert "The Vault" in g.words() and "A Chest" not in names(g, "own")
    menu("The Vault", "Take It Off")
    assert "The Vault" not in names(g, "own")
    g.ns.Undo()
    g.frames(3)
    assert "The Vault" in names(g, "own")
    g.ns.Undo()
    g.frames(3)
    assert "A Chest" in names(g, "own") and "The Vault" not in names(g, "own")
    menu("A Chest", "Somewhere Else")
    x, y = spot(g)
    g.click(x, y, n=4)
    m = names(g, "own")["A Chest"]
    assert abs(m.sx - x) < 1 and abs(m.sy - y) < 1
    # there from outside too, and not in another dungeon
    g.enter()
    g.ns.InsideOpen(230)
    g.frames(4)
    assert "Plugger Spazzring" in names(g, "own")
    g.ns.InsideOpen(36)
    g.frames(4)
    assert not names(g, "own")
    # where you stand, shown by the same press
    g.enter(230)
    g.stub.minimapZone = "The Grim Guzzler"
    g.event("ZONE_CHANGED_INDOORS")
    g.ns.InsideOpen(230)
    g.frames(5)
    put("I Am Here")
    g.frames(40)
    assert "You: The Grim Guzzler" in g.words()


def c61():
    """what is here, in a dungeon: its levels, your quests for it and how far, who has what they ask for, those to pick up, what is on its map; the map is laid beside it; by mouse and by keys"""
    g = Maps(43)
    g.lua.execute(globe_shot.CAVERNS)
    g.event("QUEST_ACCEPTED")
    g.lua.execute("PatchwerkForever_Thread_GlobeDB.marks = { [43] = { { kind = 'boss', name = 'Lord Cobrahn', north = -90, west = 20 } } }")
    g.ns.Marks.AllChanged()
    before = g.ns.FlatNow().cw
    scroll = g.ns.ChartState().scroll
    assert g.scroll()[2] == "Your place is not given"
    scroll.scripts["OnMouseUp"](scroll, "LeftButton")
    g.frames(250)
    st = g.ns.HereState()
    assert st.shown and st.title == "What Is Here", st.title
    plain = lambda s: re.sub(r"[|]c\w{8}|[|]r", "", s or "")
    assert plain(st.levels) == "About levels 17-24, above you", st.levels
    lines = [(plain(l.text), l.far) for l in st.lines.values()]
    assert lines == [("Leaders of the Fang, to hand in", ""), ("Deviate Eradication", "1 of 2"), ("Deviate Hides", "5 of 20"), ("2 quests to pick up, 1 later", ""),
        ("Bosses", ""), ("Lord Cobrahn", ""), ("On This Map", ""), ("Way in", "")], lines
    # none of the zone's quests is among them; who has the hides is said
    row = st.lines[3].row
    row.scripts["OnEnter"](row)
    assert "from Deviate Ravager, Deviate Coiler" in g.tip() and "5/20" in g.tip(), g.tip()
    row.scripts["OnLeave"](row)
    # the map lies beside the list and not under it
    now = g.ns.FlatNow()
    right = 10 + g.ns.FloorsWide() + st.panel.GetWidth(st.panel) - now.w / 2
    fit = now.inside.fit
    assert (now.cw - fit[2] - fit[5]) * now.k >= right - 1, "the rooms lie under the list"
    at = names(g, "own")["Lord Cobrahn"]
    row, k = st.lines[6].row, now.k
    row.scripts["OnClick"](row, "LeftButton")
    g.frames(40)
    assert abs(names(g, "own")["Lord Cobrahn"].sx) < 220 and g.ns.FlatNow().k > k
    # those to pick up: a list of their own, and one shown on the globe
    row = g.ns.HereState().lines[4].row
    row.scripts["OnClick"](row, "LeftButton")
    g.frames(5)
    st = g.ns.HereState()
    assert st.title == "Quests For Wailing Caverns" and [plain(l.text) for l in st.lines.values()] == ["Smart Drinks", "Trouble at the Docks", "Serpentbloom, later"], [l.text for l in st.lines.values()]
    row = st.lines[1].row
    row.scripts["OnClick"](row, "LeftButton")
    g.frames(90)
    assert not g.flat, "its giver is not on the globe"
    # closed again, the map has the whole picture; by keys the same list
    g.ns.InsideOpen(43)
    g.ns.HereShow(None)
    g.frames(10)
    assert g.ns.HereState().shown
    g.key("H", ctrl=True)
    g.frames(40)
    assert not g.ns.HereState().shown and abs(g.ns.FlatNow().cw - before) < 40, (g.ns.FlatNow().cw, before)
    g.key("UP", n=2)
    g.key("H", ctrl=True)
    g.frames(5)
    assert g.ns.HereLine() and "Leaders" in g.ns.HereLine().text
    # a quest pressed opens the log at it
    g.key("ENTER")
    g.frames(10)
    assert g.ns.GlobeCovered() and g.ns.QuestPageId() == 914
    # a dungeon with nothing for you says so
    g.ns.QuestLogClose()
    g.ns.InsideOpen(34)
    g.frames(5)
    assert "None of your quests" in g.ns.HereState().lines[1].text


def here(g):
    """What Is Here as it reads: (words, on the right, the icon) a line."""
    plain = lambda s: re.sub(r"[|]c\w{8}|[|]r", "", s or "")
    return [(plain(l.text), l.far or "", l.row.line.icon) for l in g.ns.HereState().lines.values()]


def c62():
    """the bosses: from the game's own journal where it has one, from what you are saved to, and as they fall; the fallen crossed out on the map and in the list, for this visit"""
    g = Maps(36)
    g.lua.execute(globe_shot.JOURNAL)
    g.ns.JournalForget()
    g.ns.Marks.AllChanged()
    g.ns.HereToggle()
    g.frames(10)
    lines = here(g)
    assert ("Bosses", "", None) in lines and [w for w, _, i in lines if i == "boss"] == ["Rhahk'Zor", "Sneed", "Gilnid", "Edwin VanCleef"], lines
    on = names(g, "bosses")
    assert set(on) == {"Rhahk'Zor", "Edwin VanCleef"} and on["Rhahk'Zor"].icon.endswith("mark_boss"), "a boss with no place is on the map, or one with a place is not"
    # one falls: crossed out in both; told twice, it is one
    g.event("BOSS_KILL", 502, "Sneed")
    g.event("ENCOUNTER_END", 502, "Sneed", 1, 5, 1)
    g.event("ENCOUNTER_END", 503, "Gilnid", 1, 5, 0)       # (a wipe is no kill)
    g.event("BOSS_KILL", 501, "Rhahk'Zor")
    g.frames(60)
    lines = here(g)
    assert ("Bosses, 2 of 4 fallen", "", None) in lines and [w for w, _, i in lines if i == "fallen"] == ["Rhahk'Zor, fallen", "Sneed, fallen"], lines
    assert names(g, "bosses")["Rhahk'Zor"].icon.endswith("mark_fallen") and names(g, "bosses")["Edwin VanCleef"].icon.endswith("mark_boss")
    # a line goes to its place; one with no place asks for it, and the press puts it there
    row = lambda words: next(l.row for l in g.ns.HereState().lines.values() if words in l.text)
    row("Edwin").scripts["OnClick"](row("Edwin"), "LeftButton")
    g.frames(40)
    m = names(g, "bosses")["Edwin VanCleef"]
    assert abs(m.sx) < 220 and abs(m.sy) < 220
    row("Gilnid").scripts["OnClick"](row("Gilnid"), "LeftButton")
    assert g.ns.NextPressWaits() and g.ns.BackSays() == "Never mind"
    x, y = spot(g)
    g.click(x, y, n=4)
    assert abs(names(g, "own")["Gilnid"].sx - x) < 1, "the boss is not where the map was shown"
    g.event("BOSS_KILL", 503, "Gilnid")
    g.frames(5)
    assert names(g, "own")["Gilnid"].icon.endswith("mark_fallen")
    # a reload keeps them; another visit has them all standing again
    assert g.lua.eval("function(ns) return ns.Mine().been.fallen.Sneed ~= nil end")(g.ns)
    g.enter()
    g.event("PLAYER_ENTERING_WORLD")
    g.stub.time += 2400
    g.ns.InsideOpen(36)
    g.ns.Marks.AllChanged()
    g.ns.HereStale()
    g.frames(60)
    assert not [w for w, _, i in here(g) if i == "fallen"] and names(g, "own")["Gilnid"].icon.endswith("mark_boss")
    # saved to a raid: how many, for how long, and who; asked of the game once
    g.ns.InsideOpen(409)
    g.frames(10)
    lines = here(g)
    assert ("Saved, 1 of 3 fallen", "2 days", "fallen") in lines and ("Lucifron, fallen", "", "fallen") in lines and ("Magmadar", "", "boss") in lines, lines
    assert g.stub.askedRaid == 1, g.stub.askedRaid
    # (one you are not saved to says nothing of it, and nobody has told of its boss)
    g.ns.InsideOpen(249)
    g.frames(10)
    assert not [l for l in here(g) if "Saved" in l[0] or "Boss" in l[0]], here(g)


def c63():
    """where a boss fell is learned: the spot where the game gives your place, else its room by name, marked the next visit; once told twice it counts once; put right, forgotten, and forgotten taken back"""
    at = lambda g, name: names(g, "bosses").get(name)
    place = lambda g, id, name: g.lua.eval("function(ns, id, name) local a = (ns.Kept().fell[id] or {})[name] if a then return a[1] or false, a[2] or false, a[3] or false, a.room or false end end")(g.ns, id, name)
    # the game gives your place
    g = Maps(43, at=(-90, 20))
    g.event("BOSS_KILL", 1, "Lord Cobrahn")
    g.event("ENCOUNTER_END", 1, "Lord Cobrahn", 1, 5, 1)
    n, w, times, room = place(g, 43, "Lord Cobrahn")
    assert (round(n), round(w), times, room) == (-90, 20, 1, False), (n, w, times, room)
    g.frames(5)
    assert at(g, "Lord Cobrahn").icon.endswith("mark_fallen")
    # the next visit it stands there, not fallen, and is in the list
    g.stub.time += 2400
    g.event("PLAYER_ENTERING_WORLD")
    g.ns.Marks.AllChanged()
    g.frames(60)
    assert at(g, "Lord Cobrahn").icon.endswith("mark_boss")
    if not g.ns.HereState().shown:
        g.ns.HereToggle()
    g.frames(10)
    assert ("Lord Cobrahn", "", "boss") in here(g), here(g)
    # pressed: put somewhere else it is a mark of yours, and there is one of it
    m = at(g, "Lord Cobrahn")
    g.click(m.sx, m.sy)
    pick(g, "It Stands Somewhere Else")
    assert g.ns.NextPressWaits()
    x, y = spot(g)
    g.click(x, y, n=4)
    assert at(g, "Lord Cobrahn") is None and abs(names(g, "own")["Lord Cobrahn"].sx - x) < 1
    g.ns.Undo()
    g.frames(4)
    m = at(g, "Lord Cobrahn")
    g.click(m.sx, m.sy)
    pick(g, "Forget Where It Fell")
    g.frames(4)
    assert at(g, "Lord Cobrahn") is None and place(g, 43, "Lord Cobrahn") is None
    g.ns.Undo()
    g.frames(4)
    assert at(g, "Lord Cobrahn") is not None
    # the game does not give it: the room, by its name; the map does not know that room yet, so it says which it was
    g = Maps(36)
    g.event("PLAYER_ENTERING_WORLD")
    g.lua.execute("GetSubZoneText = function() return 'Mast Room' end")
    g.event("BOSS_KILL", 2, "Sneed")
    assert place(g, 36, "Sneed") == (False, False, False, "Mast Room"), place(g, 36, "Sneed")
    g.frames(5)
    assert at(g, "Sneed") is None
    g.ns.HereToggle()
    g.frames(10)
    row = next(l.row for l in g.ns.HereState().lines.values() if "Sneed" in l.text)
    row.scripts["OnEnter"](row)
    assert "It fell in Mast Room" in g.tip(), g.tip()
    row.scripts["OnLeave"](row)
    # that room shown to the map, it stands there
    g.ns.IAmHere()
    x, y = spot(g)
    g.click(x, y, n=80)
    assert at(g, "Sneed") is not None and at(g, "Sneed").icon.endswith("mark_fallen")
    # and one that falls where the game has no name for the room is listed, with no place
    g.lua.execute("GetSubZoneText = function() return '' end GetMinimapZoneText = GetSubZoneText")
    g.event("BOSS_KILL", 3, "Gilnid")
    g.frames(5)
    assert at(g, "Gilnid") is None and place(g, 36, "Gilnid") == (False, False, False, False)
    # names in letters that are not English ones are each their own; and the rooms started over, the fallen stay fallen
    g.event("BOSS_KILL", 4, "\u041a\u0440\u0435\u0441\u0442\u043d\u0438\u043a")
    g.event("BOSS_KILL", 5, "\u041a\u0443\u043a\u0438\u0441")
    g.frames(5)
    assert len(list(g.ns.DungeonBosses(36)[0].values())) == 4, "two bosses are one"
    [b for words, b in g.menu("tools").items() if "Start Over" in words][0].click()
    g.frames(3)
    assert g.ns.DungeonBosses(36)[1] == 4, "the fallen are forgotten with the rooms"
    # a dungeon opened in one of its parts, then the whole: the whole is what it is fitted to again
    g = Maps(189)
    d = g.ns.FlatNow()
    g.ns.InsidePart(d.parts[2])
    g.frames(40)
    g.ns.InsidePart(None)
    g.frames(40)
    k = g.ns.FlatNow().k
    g.ns.HereToggle()
    g.frames(20)
    g.ns.HereToggle()
    g.frames(20)
    assert abs(g.ns.FlatNow().k - k) < 0.02 * k, (g.ns.FlatNow().k, k)
    # and with the zone's scroll turned off, the map is still laid beside What Is Here
    g = Maps(43)
    g.ns.Set("globeCartouche", False)
    g.frames(5)
    g.ns.HereToggle()
    g.frames(10)
    now, st = g.ns.FlatNow(), g.ns.HereState()
    assert (now.cw - now.inside.fit[2] - now.inside.fit[5]) * now.k >= 10 + g.ns.FloorsWide() + st.panel.GetWidth(st.panel) - now.w / 2 - 1, "the rooms lie under the list"


def c64():
    """which dungeon now: those for your level and those you have quests for first, then later, then behind you; saved ones said; pressed, its map; from Go To, from the zones for your level, by keys, and on a flat map too"""
    g = Maps(43)
    g.lua.execute(globe_shot.CAVERNS)
    g.lua.execute(globe_shot.JOURNAL)
    g.event("QUEST_ACCEPTED")
    g.ns.JournalForget()
    g.stub.level = 30
    g.frames(120)
    g.ns.WhichDungeon()
    g.frames(5)
    st = g.ns.HereState()
    assert st.title == "Dungeons" and st.shown, st.title
    every = g.ns.DungeonsForMe()
    names_ = lambda k: [one.name for one in every[k].values()]
    # a quest brings one to the top though you are past its levels; the rest by how near their middle is
    assert names_("now")[0] == "Wailing Caverns" and "Blackfathom Deeps" in names_("now") and "Deadmines" in names_("behind"), names_("now")
    assert [one.least for one in every.later.values()] == sorted(one.least for one in every.later.values()) and every.later[1].least > 30
    assert max(one.most for one in every.behind.values()) < 30
    ids = [one.id for k in ("now", "later", "behind", "other") for one in every[k].values()]
    assert len(ids) == len(set(ids)) == g.lua.eval("function(ns) local n = 0 for _, mp in pairs(ns.ROOMS.maps) do if mp.fit and (mp.kind == 1 or mp.kind == 2) then n = n + 1 end end return n end")(g.ns)
    lines = here(g)
    assert lines[0][0] == "For You Now" and lines[1][0].startswith("Wailing Caverns  17-24") and lines[1][1] == "3 quests", lines[:3]
    # pointed at: your quests, those to pick up
    row = next(l.row for l in st.lines.values() if "Wailing" in l.text)
    row.scripts["OnEnter"](row)
    assert "You have 3 quests for it, 1 to hand in" in g.tip() and "3 quests to pick up for it" in g.tip(), g.tip()
    row.scripts["OnLeave"](row)
    # saved to one: said, and by its icon
    core = [l for l in g.lua.eval("function(ns) return ns.HereShowing().Lines() end")(g.ns).values() if l.id == 409][0]
    assert ", saved" in core.text and core.icon == "fallen" and "Saved to it, 1 of 3 fallen" in list(core.tip.values()), list(core.tip.values())
    # parts of one that are for you
    g.stub.level = 31
    lines = g.lua.eval("function(ns) return ns.HereShowing().Lines() end")(g.ns)
    tip = [l for l in lines.values() if l.id == 189][0].tip
    assert "For your level: Graveyard, Library" in list(tip.values()), list(tip.values())
    # pressed, its map is up and the list has gone
    row = next(l.row for l in g.ns.HereState().lines.values() if "Blackfathom" in l.text)
    row.scripts["OnClick"](row, "LeftButton")
    g.frames(10)
    assert g.ns.FlatNow().name == "Blackfathom Deeps" and g.ns.HereShowing() is None
    # from Go To; by keys its first dungeon is lit, and Enter opens it
    assert "Dungeons For Your Level" in g.menu("goto")
    g.key("UP", n=2)
    g.ns.WhichDungeon()
    g.frames(3)
    assert "Wailing" in g.ns.HereLine().text, g.ns.HereLine().text
    g.key("ENTER")
    g.frames(10)
    assert g.ns.FlatNow().name == "Wailing Caverns"


def c65():
    """a dungeon's door in the world: from its map (What Is Here, the way in, Tools) to the door with its card, and by the card's button back to the map; from QuestieDB where the game has no journal; said where nobody knows"""
    g = Maps(43)
    g.lua.execute(globe_shot.CAVERNS)
    g.event("QUEST_ACCEPTED")
    g.enter()                                              # (looked at from outside)
    g.stub.time += 60
    g.ns.InsideOpen(43)
    g.ns.Marks.AllChanged()
    g.ns.HereToggle()
    g.frames(10)
    door = g.ns.DungeonDoor(43)
    assert door is not None and door.name == "Wailing Caverns" and door.old, "the door is not known"
    lines = here(g)
    assert lines[0][0] == "Its Door" and "yards" in lines[0][1], lines[0]
    row = g.ns.HereState().lines[1].row
    row.scripts["OnClick"](row, "LeftButton")
    g.frames(120)
    card = g.ns.CardState()
    assert not g.flat and card.name == "Wailing Caverns" and card.shown and "map" in dict(card.buttons.items()), card and card.name
    b = card.buttons.map
    assert b.GetText(b) == "Its Map"
    b.scripts["OnClick"](b)
    g.frames(5)
    assert g.ns.FlatNow().name == "Wailing Caverns" and g.ns.CardState() is None
    # the way in goes to it too, and Tools; by a gamepad the card's button is one of those stepped along
    w = names(g, "waysin")["Way in"]
    g.click(w.sx, w.sy, n=120)
    assert not g.flat and g.ns.CardState().name == "Wailing Caverns"
    g.ns.InsideOpen(43)
    g.frames(3)
    g.menu("tools")["Its Door On The Globe"].click()
    g.frames(120)
    assert not g.flat and g.ns.CardState().name == "Wailing Caverns"
    g.pad("PADDRIGHT")
    # its mark is on the globe where the game's journal has none, and a press on it opens the map
    marks = names(g, "places")
    assert "Wailing Caverns" in marks and marks["Wailing Caverns"].click, list(marks)
    # a place that is no door has no such button
    g.ns.GoToPlace(g.lua.eval("function(p) return { name = 'Somewhere', kind = 'Place', p = p } end")(door.p), True)
    g.frames(60)
    assert "map" not in dict(g.ns.CardState().buttons.items())
    # nobody knows this one
    g.ns.InsideOpen(429)
    g.frames(3)
    g.menu("tools")["Its Door On The Globe"].click()
    g.frames(3)
    assert g.flat and "Nobody has told" in g.ns.SayState().words, "nothing is said"


GROUP = """STUB.group = {
    party1 = { name = 'Tessa', class = 'MAGE', className = 'Mage', x = %s, y = %s, map = %d },
    party2 = { name = 'Kargal', class = 'WARRIOR', className = 'Warrior', x = %s, y = %s, map = %d, dead = true },
    party3 = { name = 'Mira', class = 'MAGE', className = 'Mage' },
    party4 = { name = 'Olin', class = 'MAGE', className = 'Mage', x = -442, y = -2598, map = 1 } }
STUB.near, STUB.offline = {}, {}
function UnitIsConnected(unit) return not STUB.offline[unit] end
function UnitInRange(unit) return STUB.near[unit] == true, STUB.near[unit] ~= nil end
"""


def c66():
    """your group by name on every flat map, the dead said and first in the list, and what else is known of those the game does not place"""
    for full in (True, False):
        g = Maps(36, at=(-100.0, -400.0), full=full)
        g.lua.execute(GROUP % (-160, -400, 36, -100, -480, 36))
        g.event("GROUP_ROSTER_UPDATE")
        g.frames(5)
        ms = names(g, "people")
        assert set(ms) == {"Tessa", "Kargal"}, list(ms)
        assert ms["Kargal"].tint and "Kargal, dead" in g.words() and "Tessa" in g.words(), g.words()
        d = g.ns.FlatNow()
        assert abs(ms["Tessa"].sy - (-160 - d.cn) * d.k) < 0.1 and abs(ms["Tessa"].sx - (d.cw + 400) * d.k) < 0.1, "not where they stand"
        g.mouse(ms["Tessa"].sx, ms["Tessa"].sy)
        g.frames(5)
        assert "Tessa" in g.tip() and "Mage, In Your Group" in g.tip() and "60 yards south" in g.tip(), g.tip()
    # What Is Here: who is down first, then how far; and the two who have no place here
    g = Maps(36, at=(-100.0, -400.0))
    g.lua.execute(GROUP % (-160, -400, 36, -100, -480, 36))
    g.event("GROUP_ROSTER_UPDATE")
    g.ns.HereToggle()
    g.frames(5)
    rows = [(w, far) for w, far, _ in here(g)]
    at = rows.index(("Your Group", ""))
    assert rows[at + 1:at + 5] == [("Kargal, dead", "80 yards E"), ("Tessa", "60 yards S"), ("Mira", "place not known"), ("Olin", "in The Barrens")], rows
    # (one far off comes into the middle by a press)
    g.lua.execute("STUB.group.party1.x, STUB.group.party1.y = -230, -700")
    g.walk(-100.0, -400.0, 150)
    rows = [w for w, _, _ in here(g)]
    row = g.ns.HereState().lines[rows.index("Tessa") + 1].row
    row.scripts["OnClick"](row, "LeftButton")
    g.frames(80)
    m = names(g, "people")["Tessa"]
    assert abs(m.sx) < 5 and abs(m.sy) < 5, (m.sx, m.sy)
    # with no place given at all: near by the game's other words, or not in the game
    g.lua.execute("for _, one in pairs(STUB.group) do one.x, one.y, one.map = nil, nil, nil end STUB.near.party1, STUB.offline.party4 = true, true")
    g.frames(150)
    rows = [(w, far) for w, far, _ in here(g)]
    assert ("Tessa", "within 40 yards") in rows and ("Olin", "offline") in rows and ("Mira", "place not known") in rows, rows
    assert not names(g, "people")
    # in a raid: named are those of your own party and whoever is down; one in another zone by the raid's list
    g.lua.execute("""STUB.raid = true
        STUB.group = { raid1 = { name = 'Me', me = true }, raid2 = { name = 'Tessa', class = 'MAGE', x = -160, y = -400, map = 36 },
            raid3 = { name = 'Kargal', class = 'WARRIOR', x = -100, y = -480, map = 36 }, raid4 = { name = 'Olin', class = 'MAGE', x = -60, y = -400, map = 36, dead = true },
            raid5 = { name = 'Mira', class = 'MAGE' } }
        function GetRaidRosterInfo(i) return 'x', 0, i == 3 and 2 or 1, 60, 'Mage', 'MAGE', i == 5 and 'Ironforge' or 'Deadmines', true end""")
    g.event("GROUP_ROSTER_UPDATE")
    g.ns.InsideGo(-100, -400, 200)
    g.frames(150)
    assert set(names(g, "people")) == {"Tessa", "Kargal", "Olin"}
    assert "Tessa" in g.words() and "Olin, dead" in g.words() and "Kargal" not in g.words(), g.words()
    assert ("Mira", "in Ironforge") in [(w, far) for w, far, _ in here(g)], here(g)
    # on a battleground and in a city, by name too
    for k, at in ((dict(field=1460), (1500, 1600, 489)), (dict(city=1454), (1700, -4350, 1))):
        g = Maps(**k)
        g.lua.execute(GROUP % (at + (at[0] + 60, at[1] + 60, at[2])))
        g.event("GROUP_ROSTER_UPDATE")
        g.frames(5)
        assert {"Tessa", "Kargal, dead"} <= set(g.words()), (k, g.words())
    # the group's menu goes there in a dungeon too
    g = Maps(36, at=(-100.0, -400.0))
    g.lua.execute(GROUP % (-230, -700, 36, -100, -480, 36))
    g.event("GROUP_ROSTER_UPDATE")
    g.ns.GlobeGroupMenu(g.view)
    line = [k for k in g.stub.menu.kids.values() if k.text and "Tessa" in k.text][0]
    line.click()
    g.frames(80)
    m = names(g, "people")["Tessa"]
    assert abs(m.sx) < 5 and abs(m.sy) < 5


def c67():
    """a ping on a dungeon's or a battleground's map: by Alt-click, by a press on a room, from the Group menu by mouse and by keys; sent as the same place, and one that comes is seen there or opened"""
    sent = lambda g: [m for m in g.stub.sent.values()]
    g = Maps(36, at=(-100.0, -400.0))
    g.lua.execute(GROUP % (-160, -400, 36, -100, -480, 36))
    g.event("GROUP_ROSTER_UPDATE")
    g.frames(5)
    d = g.ns.FlatNow()
    x, y = (d.cw + 430) * d.k, (-120 - d.cn) * d.k
    g.lua.execute("function IsAltKeyDown() return true end")
    g.click(x, y, n=10)
    g.lua.execute("function IsAltKeyDown() return false end")
    assert sent(g) == ["P:36:-120:-430"] or [abs(int(a) - b) <= 1 for a, b in zip(sent(g)[0].split(":")[2:], (-120, -430))] == [True, True], sent(g)
    m = [m for n, m in names(g, "pings").items()][0]
    assert abs(m.sx - x) < 2 and abs(m.sy - y) < 2 and any("pinged" in w for w in g.words()), (m.sx, x, g.words())
    # off the rooms, nothing is pinged
    g.frames(100)
    n = len(sent(g))
    g.lua.execute("function IsAltKeyDown() return true end")
    right, low, _ = g.ns.G.Edges()
    g.click(right - 6, low + 6)
    g.lua.execute("function IsAltKeyDown() return false end")
    assert len(sent(g)) == n, "the ground was pinged"
    # (the ping itself pressed is gone to; a second press lets it go)
    g.click(x, y, n=3)
    assert g.ns.Walking().name.endswith("'s ping"), g.ns.Walking() and g.ns.Walking().name
    g.click(x, y, n=3)
    assert not g.ns.Walking()
    # a press on a room offers it
    g.frames(600)
    g.click(x, y, n=3)
    pick(g, "Ping It For Your Group")
    assert len(sent(g)) == n + 1
    # the Group menu: the next press, or the cross with keys
    def menu(words):
        g.ns.GlobeGroupMenu(g.view)
        [k for k in g.stub.menu.kids.values() if k.text and words in k.text][0].click()
    menu("Ping A Place")
    assert g.ns.NextPressSays() == "Ping this place"
    g.click(x, y, n=3)
    assert len(sent(g)) == n + 2
    menu("Ping Where I Am")
    assert sent(g)[-1] == "P:36:-100:-400"
    g.stub.noPlace = True
    menu("Ping Where I Am")
    g.frames(3)
    assert len(sent(g)) == n + 3 and "does not say where you are" in g.ns.SayState().words
    # one that comes for the map that is up is seen there; for another map, it is said how, and the menu opens that
    g.stub.noPlace = False
    g.frames(800)
    g.event("CHAT_MSG_ADDON", "PWFGlobe", "P:36:-160:-400", "PARTY", "Tessa-Realm")
    g.frames(3)
    assert "Tessa pinged here" in names(g, "pings") and "Tessa pinged" in g.words() and "Deadmines" in g.ns.SayState().words
    g.event("CHAT_MSG_ADDON", "PWFGlobe", "P:43:-90:20", "PARTY", "Tessa-Realm")
    g.frames(3)
    assert "Wailing Caverns" in g.ns.SayState().words and "Show The Last Ping" in g.ns.SayState().words
    menu("Show The Last Ping")
    g.frames(60)
    assert g.flat.name == "Wailing Caverns" and abs(names(g, "pings")["Tessa pinged here"].sx) < 5
    g.event("CHAT_MSG_ADDON", "PWFGlobe", "P:489:1500:1600", "PARTY", "Tessa-Realm")
    menu("Show The Last Ping")
    g.frames(10)
    assert g.flat.name == "Warsong Gulch" and "Tessa pinged here" in names(g, "pings")
    # a land there is no map of is not heard
    was = g.ns.SayState().words
    g.event("CHAT_MSG_ADDON", "PWFGlobe", "P:9999:1:1", "PARTY", "Tessa-Realm")
    g.frames(3)
    assert g.ns.SayState().words == was
    # with Reduce Motion the ring stays still
    g.set("globeStill", True)
    g.frames(5)
    # by keys, at the cross
    g = Maps(36, at=(-100.0, -400.0))
    g.lua.execute(GROUP % (-160, -400, 36, -100, -480, 36))
    g.event("GROUP_ROSTER_UPDATE")
    g.key("RIGHT")
    g.frames(40)
    g.ns.InsideGo(-100, -400, 200)
    g.frames(60)
    g.ns.GlobeGroupMenu(g.view)
    g.frames(5)
    line = [l for l in g.ns.HereState().lines.values() if l.text and "Ping A Place" in l.text][0]
    line.row.scripts["OnClick"](line.row, "LeftButton")
    assert sent(g)[-1].startswith("P:36:-") , sent(g)


def c68():
    """a mark of yours, or all on a map, sent to your group: theirs to see on the same map with your name, to keep or to take off; and what the game holds back is sent later, on a battleground by its own channel"""
    sent = lambda g: [m for m in g.stub.sent.values()]
    g = Maps(43)
    g.lua.execute("PatchwerkForever_Thread_GlobeDB.marks = { [43] = { { kind = 'boss', name = 'Lord Cobrahn', north = -90, west = 20 }, { kind = 'note', name = 'jump: here', north = -60, west = 220 }, { kind = 'chest', name = 'A Chest', north = 40, west = 220 } } }")
    g.lua.execute(GROUP % (-160, -400, 36, -100, -480, 36))
    g.event("GROUP_ROSTER_UPDATE")
    g.ns.DungeonChanged()
    g.frames(5)
    m = names(g, "own")["Lord Cobrahn"]
    g.click(m.sx, m.sy, n=3)
    pick(g, "Share With Your Group")
    assert sent(g) == ["M:1:1:43:-90:20:boss:Lord Cobrahn"], sent(g)
    # all of them; the game takes two at once, and the third goes a second later
    g.lua.execute("STUB.takes, STUB.timers = 2, {} C_Timer = { After = function(s, fn) STUB.timers[#STUB.timers + 1] = fn end }")
    g.ns.GlobeGroupMenu(g.view)
    pick(g, "Share My Marks Here")
    assert len(sent(g)) == 3 and len(g.stub.timers) == 1, sent(g)
    g.stub.timers[1]()
    assert len(sent(g)) == 3 and len(g.stub.timers) == 2
    g.stub.takes = 5
    g.stub.timers[2]()
    assert sent(g)[1:] == ["M:1:3:43:-90:20:boss:Lord Cobrahn", "M:2:3:43:-60:220:note:jump: here", "M:3:3:43:40:220:chest:A Chest"] and len(g.stub.timers) == 2, sent(g)
    # with the one who gets them
    h = Maps(43)
    h.lua.execute(GROUP % (-160, -400, 36, -100, -480, 36))
    h.event("GROUP_ROSTER_UPDATE")
    for m in sent(g)[1:]:
        h.event("CHAT_MSG_ADDON", "PWFGlobe", m, "PARTY", "Tessa-Realm")
    h.frames(5)
    assert "Tessa shared 3 marks in Wailing Caverns" in h.ns.SayState().words, h.ns.SayState().words
    ms = names(h, "given")
    assert set(ms) == {"Lord Cobrahn", "jump: here", "A Chest"} and "Lord Cobrahn (Tessa)" in h.words(), (list(ms), h.words())
    # (sent once more, they are not there twice; and what is no mark, or for no such map, is left alone)
    for m in ("M:1:1:43:-88:22:boss:Lord Cobrahn", "M:1:1:43:1:1:nonsense:x", "M:1:1:9999:1:1:boss:x", "M:1:1:43:1:1:boss:", "M:x"):
        h.event("CHAT_MSG_ADDON", "PWFGlobe", m, "PARTY", "Tessa-Realm")
    h.frames(5)
    assert len(names(h, "given")) == 3
    h.event("CHAT_MSG_ADDON", "PWFGlobe", "M:1:1:43:0:100:note:|Hx|hbad|h|cffff0000red", "PARTY", "Tessa-Realm")
    h.frames(5)
    assert not [n for n in names(h, "given") if "|" in n]
    h.ns.HereToggle()
    h.frames(5)
    assert "A Chest (Tessa)" in [w for w, _, _ in here(h)], here(h)
    # kept, it is one's own, and Undo gives it back; taken off, it is gone
    m = names(h, "given")["Lord Cobrahn"]
    h.click(m.sx, m.sy, n=3)
    pick(h, "Keep It As Mine")
    h.frames(5)
    assert "Lord Cobrahn" in names(h, "own") and "Lord Cobrahn" not in names(h, "given")
    h.ns.Undo()
    h.frames(5)
    assert "Lord Cobrahn" not in names(h, "own") and "Lord Cobrahn" in names(h, "given")
    m = names(h, "given")["A Chest"]
    h.click(m.sx, m.sy, n=3)
    pick(h, "Take It Off")
    h.frames(5)
    assert "A Chest" not in names(h, "given")
    # the group left, they go; what was kept stays
    m = names(h, "given")["Lord Cobrahn"]
    h.click(m.sx, m.sy, n=3)
    pick(h, "Keep All That Are Shared")
    h.lua.execute("STUB.group = {}")
    h.event("GROUP_ROSTER_UPDATE")
    h.frames(5)
    assert not names(h, "given") and {"Lord Cobrahn", "jump: here"} <= set(names(h, "own"))
    # on a battleground it goes by the battleground's own channel
    b = Maps(field=1460)
    b.lua.execute("LE_PARTY_CATEGORY_INSTANCE = 2")
    b.lua.execute(GROUP % (1500, 1600, 489, 1520, 1620, 489))
    b.event("GROUP_ROSTER_UPDATE")
    b.ns.PingPlace(489, 1500, 1600)
    assert [t for t in b.stub.told.values()] == ["INSTANCE_CHAT P:489:1500:1600"]


def c69():
    """the dividers on every map: Alt-drag in a dungeon, on a battleground and in a city, on foot indoors; and by keys with two presses, the dividers going with the cross"""
    def drag(g, x0, y0, x1, y1, alt=True):
        g.mouse(x0, y0)
        g.lua.execute("function IsAltKeyDown() return %s end" % ("true" if alt else "false"))
        g.view.scripts["OnMouseDown"](g.view, "LeftButton")
        for i in range(1, 6):
            g.mouse(x0 + (x1 - x0) * i / 5, y0 + (y1 - y0) * i / 5)
            g.frames(2)
        g.view.scripts["OnMouseUp"](g.view, "LeftButton")
        g.lua.execute("function IsAltKeyDown() return false end")
        g.frames(5)
    said = lambda g: (g.ns.MeasureState().first, g.ns.MeasureState().second)
    lines = lambda g: [s for s in g.stub.textures.values() if s.source == "measure" and s.shown] if g.stub.textures else None
    g = Maps(36, at=(-100.0, -400.0))
    d = g.ns.FlatNow()
    at = lambda n, w: ((d.cw - w) * d.k, (n - d.cn) * d.k)
    k, cn, cw = d.k, d.cn, d.cw
    drag(g, *at(-100, -400), *at(-160, -400))
    first, second = said(g)
    assert first in ("60 yards south", "59 yards south", "61 yards south") and second in ("8 sec on foot", "9 sec on foot"), (first, second)
    assert (d.k, d.cn, d.cw) == (k, cn, cw), "the map went with it"
    assert any("60 yards" in w or "59 yards" in w or "61 yards" in w for w in g.words()), g.words()
    ends = [m for m in g.ns.Marks.State().marks.values() if m.source == "measure"]
    assert len(ends) == 3, len(ends)
    # (it stays at its places as the map is moved, one end out of the picture)
    x0 = [m.x for m in ends]
    g.ns.InsideGo(-100, -500, 60)
    g.frames(60)
    assert g.ns.MeasureState().first == first
    # its middle pressed, it goes
    g.ns.InsideGo(-130, -400, 200)
    g.frames(60)
    mid = [m for m in g.ns.Marks.State().marks.values() if m.source == "measure" and m.mark.measureMiddle][0]
    g.click(mid.x, mid.y, n=3)
    assert not g.ns.MeasureOn()
    # with no Alt the map is dragged, as before
    cw = d.cw
    drag(g, 0, 0, 60, 0, alt=False)
    assert abs(d.cw - cw) > 1 and not g.ns.MeasureOn()
    # from Tools: armed, and then a drag without Alt
    g.menu("tools")["Measure"].click()
    d.cw = -400
    g.ns.InsideGo(-130, -400, 200)
    g.frames(60)
    drag(g, *at(-100, -400), *at(-160, -400), alt=False)
    assert said(g)[0], "Measure in Tools did nothing"
    # another map up, it is not drawn there; back, it is
    g.ns.InsideOpen(43)
    g.frames(5)
    assert not [m for m in g.ns.Marks.State().marks.values() if m.source == "measure"]
    # by keys: a press, on to the second place, a press
    g = Maps(36, at=(-100.0, -400.0))
    g.key("RIGHT")
    g.ns.InsideGo(-100, -400, 200)
    g.frames(60)
    g.ns.MeasureArm()
    assert g.ns.NextPressSays() == "Measure from here"
    g.key("ENTER")
    assert g.ns.NextPressSays() == "To here", g.ns.NextPressSays()
    g.ns.InsideGo(-160, -400, 200)
    g.frames(60)
    assert said(g)[0] == "60 yards south", said(g)
    g.key("ENTER")
    g.ns.InsideGo(-100, -400, 200)
    g.frames(60)
    assert said(g)[0] == "60 yards south" and not g.ns.NextPressWaits(), "it went on after the second press"
    # on a battleground and in a city, on foot and riding
    for kind in (dict(field=1460), dict(city=1454)):
        g = Maps(**kind)
        drag(g, 0, 0, 100, 0)
        first, second = said(g)
        assert "yards east" in first and "riding" in second, (kind, first, second)


def c70():
    """the way to a place on a dungeon's or a battleground's map: a ring, how far, a line from you, an arrow at the edge while it is out of the picture; one of the group followed; gone when there, pressed again, or left"""
    g = Maps(36, at=(-100.0, -400.0))
    g.lua.execute("PatchwerkForever_Thread_GlobeDB.marks = { [36] = { { kind = 'boss', name = 'Edwin VanCleef', north = -160, west = -400 } } }")
    g.lua.execute(GROUP % (-100, -470, 36, -300, -700, 36))
    g.event("GROUP_ROSTER_UPDATE")
    g.ns.DungeonChanged()
    g.ns.InsideGo(-130, -430, 200)
    g.frames(60)
    walk = lambda: [m for m in g.ns.Marks.State().marks.values() if m.source == "walk"]
    m = names(g, "own")["Edwin VanCleef"]
    g.click(m.sx, m.sy, n=3)
    pick(g, "Show Me The Way")
    g.frames(5)
    assert len(walk()) == 1 and abs(walk()[0].x - m.sx) < 1 and abs(walk()[0].y - m.sy) < 1 and "60 yards south" in g.words(), g.words()
    assert (g.ns.Marks.State().lines.walk or 0) > 2, "no line runs to it"
    assert "shows the way to Edwin VanCleef" in g.ns.SayState().words
    # nearer, it says so; in What Is Here it is the first line; there, it goes
    g.walk(-120.0, -400.0, 60)
    assert "40 yards south" in g.words(), g.words()
    g.ns.HereToggle()
    g.frames(5)
    assert here(g)[0][:2] == ("To Edwin VanCleef", "40 yards S"), here(g)[0]
    g.ns.HereToggle()
    # out of the picture an arrow at the edge points to it, and a press on that goes there
    g.ns.InsideGo(20, -400, 60)
    g.frames(60)
    ps = {k: p for k, p in g.ns.NextState().pointers.items() if p.IsShown(p)}
    assert "walk" in ps and ps["walk"].name == "Edwin VanCleef", list(ps)
    ps["walk"].scripts["OnClick"](ps["walk"])
    g.frames(60)
    assert "Edwin VanCleef" in names(g, "own") and not g.ns.NextState().pointers.walk.IsShown(g.ns.NextState().pointers.walk)
    g.walk(-155.0, -400.0, 60)
    assert not walk() and "You are here: Edwin VanCleef" in g.ns.SayState().words
    # one of the group, by a press on them: followed as they walk, and let go by another press
    g.ns.InsideGo(-130, -430, 200)
    g.frames(60)
    m = names(g, "people")["Tessa"]
    g.mouse(m.sx, m.sy)
    g.frames(5)
    assert "show the way there" in g.tip(), g.tip()
    g.click(m.sx, m.sy, n=5)
    assert g.ns.Walking().name == "Tessa"
    g.lua.execute("STUB.group.party1.x = -60")
    g.frames(100)
    d = g.ns.FlatNow()
    assert abs(walk()[0].y - (-60 - d.cn) * d.k) < 1, "not followed"
    m = names(g, "people")["Tessa"]
    g.click(m.sx, m.sy, n=5)
    assert not g.ns.Walking() and not walk()
    # those of the party out of the picture are pointed to, in a dungeon too
    g.ns.InsideGo(-130, -430, 60)
    g.frames(120)
    ps = [p.name for p in g.ns.NextState().pointers.values() if p.IsShown(p)]
    assert "Kargal" in ps, ps
    # a room, by keys; and where the game gives no place it is ringed all the same, with no way
    g = Maps(36)
    g.lua.execute("function IsInRaid() return false end")
    g.key("RIGHT")
    g.ns.InsideGo(-100, -400, 200)
    g.frames(60)
    g.key("ENTER")
    g.frames(5)
    line = [l for l in g.ns.HereState().lines.values() if l.text and "Show Me The Way" in l.text][0]
    line.row.scripts["OnClick"](line.row, "LeftButton")
    g.frames(5)
    assert g.ns.Walking().name == "the place you pressed" and "does not say where you are" in g.ns.SayState().words
    assert len([m for m in g.ns.Marks.State().marks.values() if m.source == "walk"]) == 1
    # on a battleground, a mark of the game's own; back in the world it is gone
    g = Maps(field=1460)
    g.lua.execute("STUB.PoiAt(1460, 71, 'Silverwing Hold', 1520, 1470, 6)")
    g.event("AREA_POIS_UPDATED")
    g.frames(5)
    m = names(g, "poi")["Silverwing Hold"] if "Silverwing Hold" in names(g, "poi") else [m for m in g.ns.Marks.Shown().values() if m.name == "Silverwing Hold"][0]
    g.click(m.sx, m.sy, n=60)
    assert g.ns.Walking().name == "Silverwing Hold" and any("yards" in w for w in g.words()), g.words()
    g.enter()
    g.event("PLAYER_ENTERING_WORLD", False, False)
    g.frames(120)
    assert not g.ns.Walking()


def c71():
    """the house a building's map is of is clear; the ground and the houses round it are quieter, in the land's own colours with either Map Style"""
    for style, own, beside, ground in (("parchment", "plain", "beside", "half ground"), ("minimap", "plain", "beside", "half ground")):
        g = Maps(inside=INN, style=style)
        d = g.ns.FlatNow()
        d.k = 1.2
        g.ns.InsideAgain()
        d.moved = True
        g.ns.G.Changed()
        g.frames(5)
        state = g.ns.InsideState()
        looks = list(g.ns.InsideLooks().values())
        assert set(looks) == {own, beside}, (style, set(looks))
        mine = d.inside.list[d.index].model.n
        assert looks.count(own) == mine, (looks.count(own), mine)
        assert state.ground > 0 and state.groundLook == ground, (style, state.groundLook)
        assert not g.ns.InsideState().ink, "in a building, the land outside is gray"
        # (a floor picked: the house's own others are faint, the neighbours still quiet)
        g.ns.InsideFloorTo(2)
        g.frames(3)
        looks = set(g.ns.InsideLooks().values())
        assert looks == {own, beside, "faint"}, looks


SPOTS = """function(ns, id, index, steps)
    local mp = ns.InsideMapOf(id)
    local place = mp.list[index]
    local m = place.model
    local of, many = ns.FloorsOf(m)
    local out = {}
    for i = 0, m.n - 1 do
        for a = 1, 7 do for b = 1, 7 do
            local x, y = m[i * 7 + 2] + m[i * 7 + 4] * a / 8, m[i * 7 + 3] + m[i * 7 + 5] * b / 8
            local n, w = place.n + place.c * x - place.s * y, place.w + place.s * x + place.c * y
            local set, count, key = {}, 0, {}
            ns.InsideEachOver({ list = { place } }, n, w, function(_, _, j) if not set[of[j]] then set[of[j]] = true count = count + 1 end end)
            for f = 1, many do if set[f] then key[#key + 1] = f end end
            key = table.concat(key, ' ')
            out[key] = out[key] or { n, w }
        end end
    end
    return out
end"""


def c72():
    """a building's map opens on the floor you are on, where your place says which that is, and goes with you; a floor picked by hand stays until the globe is closed; nothing known, all are shown"""
    g = Maps(inside=INN)
    d = g.ns.FlatNow()
    at = g.lua.eval(SPOTS)(g.ns, 0, d.index)
    at = {k: (v[1], v[2]) for k, v in at.items()}
    only = [k for k in at if " " not in k]
    both = [k for k in at if " " in k]
    assert len(only) >= 2 and both, at
    lo, hi = min(only), max(only)
    more = [k for k in both if lo in k.split()][0]
    you = lambda: [b.floor for b in g.ns.FloorsState().list.values() if b.you.shown and b.shown]
    # where only one floor is, that is it: shown, marked, and told
    g.walk(*at[lo], n=60)
    assert g.ns.FloorsState().picked == int(lo) and you() == [int(lo)], (g.ns.FloorsState().picked, you())
    b = [b for b in g.ns.FloorsState().list.values() if b.floor == int(lo)][0]
    b.scripts["OnEnter"](b)
    assert "You are on this floor" in g.tip(), g.tip()
    # where there are more, you are taken to be on the one you were on, and it is not marked as certain
    g.walk(*at[more], n=60)
    assert g.ns.FloorsState().picked == int(lo) and you() == [], (g.ns.FloorsState().picked, you())
    g.walk(*at[hi], n=60)
    assert g.ns.FloorsState().picked == int(hi) and you() == [int(hi)]
    # picked by hand, it stays as you walk; the globe closed and opened, it is yours again
    g.ns.InsideFloorTo(None)
    g.walk(*at[lo], n=60)
    assert g.ns.FloorsState().picked is None and you() == [int(lo)]
    g.ns.Toggle(False)
    g.frames(5)
    g.ns.Toggle(True)
    g.frames(5)
    assert g.ns.FloorsState().picked == int(lo)
    # it is kept up with the globe closed: in at the door, then to where there are two
    g.ns.Toggle(False)
    g.enter()
    g.frames(60)
    g.enter(inside=(0, *at[hi], "Lion's Pride Inn"))
    g.frames(60)
    g.stub.player.x, g.stub.player.y = at[[k for k in both if hi in k.split()][0]]
    g.frames(60)
    g.ns.Toggle(True)
    g.frames(5)
    assert g.ns.FloorsState().picked == int(hi), g.ns.FloorsState().picked
    # nothing known: all of them
    more = at[both[0]]
    g = Maps(inside=(0, *more, "Lion's Pride Inn"))
    assert g.ns.FloorsState().picked is None and not [b for b in g.ns.FloorsState().list.values() if b.you.shown]


# Those who work at places of a land, as QuestieDB would have them: { name, trade, 'A' or 'H', land, north, west }.
WORKS = """
    local folk = { %s }
    for i = #folk + 1, 900 do folk[i] = { 'Beast ' .. i } end
    local db = PatchwerkForever.QuestDB
    local field = { name = 1, subName = 2, friendlyToFaction = 3 }
    LibQuestieDB.Npc = setmetatable({ GetAllIds = function() local out = {} for i in pairs(folk) do out[#out + 1] = i end return out end },
        { __index = function(_, f) return function(id) return folk[id] and field[f] and folk[id][field[f]] or nil end end })
    function db.NpcSpots(id) local n = folk[id] return n and n[4] and { { n[4], n[5], n[6] } } or {} end
    function db.Friendly(id) return folk[id][3] == UnitFactionGroup('player'):sub(1, 1) end
"""


def c73():
    """a house is called by the game's word for it, kept once heard, or by who works in it; its list has your quests there and those who work there, and they are on its map"""
    g = Maps(inside=INN)
    assert g.scroll()[:2] == ("Lion's Pride Inn", "In Goldshire"), g.scroll()
    index = g.ns.FlatNow().index
    # the word is kept: the same house zoomed in on from outside. A neighbour nobody knows goes by the place it is in
    others = [tuple(v.values()) for v in g.lua.eval("""function(ns, mine)
        local mp, out = ns.InsideMapOf(0), {}
        local me = mp.list[mine]
        for i, one in ipairs(mp.list) do
            if i ~= mine and one.reach < 60 and (one.mn - me.mn) ^ 2 + (one.mw - me.mw) ^ 2 < 250 ^ 2 and select(2, ns.InsideRoomAt(mp, one.mn, one.mw, 3)) == i then
                out[#out + 1] = { i, one.mn, one.mw }
            end
        end
        return out end""")(g.ns, index).values()]
    assert len(others) >= 2, others

    def zoom(n, w):
        g.ns.FlatClose()
        assert g.ns.InsideAt(g.ns.Marks.Where(0, n, w), 0, 0)
        g.frames(12)
        return g.scroll()
    g.enter()
    assert zoom(INN[1], INN[2])[0] == "Lion's Pride Inn" and g.ns.FlatNow().index == index
    (_, n1, w1), (_, n2, w2) = others[:2]
    assert zoom(n1, w1)[:2] == ("Goldshire", "In Elwynn Forest"), g.scroll()
    # with QuestieDB: by who works there, of your own side; the inn keeps its own name
    g = Maps()
    g.lua.execute(WORKS % f"""{{ 'Innkeeper Farley', 'Innkeeper', 'H', 0, {INN[1]}, {INN[2]} }}, {{ 'Tomas', 'Cook', 'H', 0, {INN[1] + 2}, {INN[2] - 10} }},
        {{ 'Their Spy', 'Rogue Trainer', 'A', 0, {INN[1]}, {INN[2]} }}, {{ 'Smith Argus', 'Blacksmithing Trainer', 'H', 0, {n1}, {w1} }},
        {{ 'Zaldimar', 'Mage Trainer', 'H', 0, {n2}, {w2} }}, {{ 'Somebody', 'Baker', 'H', 0, {n2 + 900}, {w2} }}""")
    assert zoom(n1, w1)[0] == "Smithy", g.scroll()
    assert zoom(n2, w2)[0] == "Mage Trainer's House", g.scroll()
    g.enter(inside=INN)
    g.ns.FlatClose()
    g.ns.Toggle(False)
    g.ns.Toggle(True)
    g.frames(12)
    assert g.scroll()[0] == "Lion's Pride Inn"
    # its list, and its marks
    g.ns.HereToggle()
    g.frames(12)
    state = g.ns.HereState()
    texts = [text for text, _, _ in here(g)]
    assert texts[-3:] == ["Who Works Here", "Tomas", "Innkeeper Farley"], texts
    assert state.title == "What Is Here" and state.lines[len(texts)].far == "Innkeeper"
    marks = names(g, "folk")
    assert set(marks) == {"Tomas", "Innkeeper Farley"} and marks["Tomas"].what == "Cook", list(marks)
    row = state.lines[len(texts)].row
    row.scripts["OnClick"](row, "LeftButton")
    g.frames(60)
    d = g.ns.FlatNow()
    assert abs(d.cn - INN[1]) < 0.5 and abs(d.cw - INN[2]) < 0.5, (d.cn, d.cw)
    # the words of a town, a zone or a camp are no house's
    g = Maps(inside=(0, n1, w1, "Goldshire"))
    assert g.scroll()[:2] == ("Goldshire", "In Elwynn Forest") and not list((g.ns.Kept().houses or {}).keys()), g.scroll()


def c74():
    """next door: on a building's map a press on another house goes on to that one's map, by mouse and by keys; it is lit as you point at it, named where it is known, and nothing else is a house"""
    g = Maps(inside=INN)
    houses = lambda: [m for m in g.ns.Marks.Shown().values() if m.source == "houses"]
    d = g.ns.FlatNow()
    inn, k0 = d.index, d.k
    d.k = 1.5
    g.ns.FlatDrag(1, 0)
    g.frames(12)
    marks = [m for m in houses() if m.sx and abs(m.sx) < 700 and abs(m.sy) < 350]
    assert marks and all(m.name == "Another House" for m in marks), len(marks)
    m = min(marks, key=lambda m: m.sx ** 2 + m.sy ** 2)
    x, y = m.sx, m.sy

    def at(x, y):
        n, w = g.ns.InsidePlace(x, y)
        got = g.ns.InsideRoomAt(d.inside, n, w, 0)
        return got and got[1] if isinstance(got, tuple) else None
    # a spot of it with no mark on it
    beside = [(x + dx, y + dy) for dx in range(-60, 61, 4) for dy in range(-60, 61, 4)
        if at(x + dx, y + dy) not in (None, inn) and not g.ns.Marks.At(x + dx, y + dy)]
    assert beside
    x, y = beside[0]
    other = at(x, y)
    before = looks(g)
    g.mouse(x, y)
    g.frames(8)
    lit = looks(g)
    assert lit.get("lit", 0) == d.inside.list[other].model.n and lit["plain"] == before["plain"], (before, lit)
    g.mouse(x + 900, y)
    g.frames(8)
    assert looks(g) == before
    # pressed: its map, no closer than it was, its own floors
    g.click(x, y, n=60)
    assert g.ns.FlatNow().index == other and g.ns.FlatNow().k <= 1.6 + 1e-6, (g.ns.FlatNow().index, g.ns.FlatNow().k)
    place = d.inside.list[other]
    assert abs(d.cn - place.mn) < 1 and abs(d.cw - place.mw) < 1
    assert looks(g).get("plain") == place.model.n and g.scroll()[0] != "Lion's Pride Inn", (looks(g), g.scroll())
    # the open ground is no house: the map stays
    empty = next((a, b) for a in range(-700, 701, 50) for b in range(-300, 301, 50) if at(a, b) is None and not g.ns.Marks.At(a, b))
    g.click(*empty, n=20)
    assert g.ns.FlatNow().index == other
    # its name is written now that it is not the one the map is of; by keys: stepped to, and in
    assert "Lion's Pride Inn" in [m.name for m in houses()]
    for _ in range(40):
        g.ns.GlobeKey("next")
        g.frames(60)
        hot = g.ns.Marks.Hot()
        if hot and hot.name == "Lion's Pride Inn":
            break
    assert hot and hot.name == "Lion's Pride Inn", hot and hot.name
    g.ns.GlobeKey("fit")
    g.frames(60)
    assert g.ns.FlatNow().index == inn and g.scroll()[0] == "Lion's Pride Inn", g.scroll()


def c75():
    """in and out without a jump: zoomed in on from the globe a house's map begins as large as the globe had it, in the same place, and the wheel eases it closer; closed, the globe has it so again and goes on out from there; with Reduce Motion at once"""
    g = Maps()
    g.go(-9465.0, 24.0, 40000, 0)
    g.frames(30)
    place = lambda dn=0, dw=0: (0, -9465.0 + dn, 24.0 + dw)
    seen = lambda *a: g.ns.PlaceSeen(*place(*a))
    spots = [(0, 0), (60, 40), (-50, 90)]
    before = [seen(*s) for s in spots]
    assert all(before), before
    g.mouse(80, -60)
    g.frames(3)
    under = g.ns.PlaceUnder(80, -60)
    g.view.scripts["OnMouseWheel"](g.view, 1)
    assert g.flat and g.ns.FlatNow().map == 0, "no map opened"
    after = [seen(*s) for s in spots]
    assert all(abs(a[0] - b[0]) < 3 and abs(a[1] - b[1]) < 3 for a, b in zip(before, after)), (before, after)
    k0 = g.ns.FlatNow().k
    ks = []
    for _ in range(40):
        g.frames(1)
        ks.append(g.ns.FlatNow().k)
    assert all(b >= a for a, b in zip(ks, ks[1:])) and k0 < ks[2] < ks[-1] and abs(ks[-1] / k0 - 1.25) < 0.01, (k0, ks)
    still = g.ns.PlaceUnder(80, -60)
    assert abs(still[1] - under[1]) < 2 and abs(still[2] - under[2]) < 2, (under, still)
    # out again, by the wheel past its end and by a right-click: the globe begins as the map was
    for how in ("wheel", "press"):
        d = g.ns.FlatNow()
        for _ in range(40):
            was, k, r = [seen(*s) for s in spots], d.k, g.ns.FlatNow().r
            if how == "press":
                g.view.scripts["OnMouseUp"](g.view, "RightButton")
            else:
                g.view.scripts["OnMouseWheel"](g.view, -1)
            if not g.flat:
                break
            g.frames(30)
        assert not g.flat, how
        look = g.ns.G.look
        assert abs(look.r / min(r, g.ns.G.Most()) - 1) < 0.01, (how, look.r, r)
        now = [seen(*s) for s in spots]
        if r <= g.ns.G.Most():
            assert all(a and b and abs(a[0] - b[0]) < 3 and abs(a[1] - b[1]) < 3 for a, b in zip(was, now)), (how, was, now)
        rs = []
        for _ in range(60):
            g.frames(1)
            rs.append(look.r)
        assert rs[0] > rs[20] >= rs[-1] > r / 2, (how, r, rs[0], rs[-1])
        if how == "wheel":
            g.go(-9465.0, 24.0, 40000, 0)
            g.frames(30)
            g.mouse(0, 0)
            g.view.scripts["OnMouseWheel"](g.view, 1)
            g.frames(30)
            assert g.flat
    g.set("globeStill", True)
    g.go(-9465.0, 24.0, 40000, 0)
    g.frames(30)
    g.view.scripts["OnMouseWheel"](g.view, 1)
    k = g.ns.FlatNow().k
    g.frames(10)
    assert g.ns.FlatNow().k == k > k0


def c76():
    """closer still, anywhere: past the globe's closest it is the ground itself, by the wheel, the keys, the gamepad's stick and the + button; every house on it alike, one pressed is that house's map; the zone's list and marks stay; back out it is the globe again; no ground on the open sea"""
    def close(g, n, w, keys=False):
        g.go(n, w, 40000, 0)
        g.frames(30)
        if not keys:
            g.mouse(0, 0)
            g.frames(2)
    g = Maps()
    field = (-9560.0, -100.0)
    close(g, *field)
    g.view.scripts["OnMouseWheel"](g.view, 1)
    d = g.ns.FlatNow()
    assert d and d.ui == "ground:0" and d.index is None, d and d.ui
    g.frames(30)
    assert g.ns.InsideState().ground > 0 and g.scroll()[0] == "Elwynn Forest" and d.k > 2.6, (g.scroll(), d.k)
    # every house alike; one pressed is its own map
    d.k = 2.6
    g.ns.InsideGo(INN[1], INN[2], None)
    g.frames(40)
    assert set(looks(g)) == {"plain"}, looks(g)
    # in the land's own colours, as the globe had it, on parchment too: nothing of it gray
    assert g.ns.Get("globeStyle") == "parchment" and g.ns.InsideState().groundLook == "open ground", g.ns.InsideState().groundLook
    # the zone's own list is there, and what the globe marks
    g.ns.HereToggle()
    g.frames(20)
    state = g.ns.HereState()
    assert state.shown and state.title == "What Is Here" and "Levels 1-10" in state.levels, (state.shown, state.title, state.levels)
    g.ns.HereToggle()
    g.frames(3)
    assert g.scroll()[2] == "What Is Here"
    g.ns.Marks.AllChanged()
    g.frames(3)
    spot = next((x, y) for x in range(-300, 301, 10) for y in range(-200, 201, 10)
        if g.lua.eval("function(ns, x, y) local n, w = ns.InsidePlace(x, y) return ns.InsideRoomAt(ns.FlatNow().inside, n, w, 0) ~= nil end")(g.ns, x, y) and not g.ns.Marks.At(x, y))
    g.click(*spot, n=60)
    assert g.ns.FlatNow().ui.startswith("inside:0:") and g.ns.FlatNow().index, g.ns.FlatNow().ui
    # out: one notch from the ground is as large as the globe, the next is the globe
    g.ns.FlatClose()
    close(g, *field)
    g.view.scripts["OnMouseWheel"](g.view, 1)
    g.frames(30)
    n = 0
    while g.flat:
        g.view.scripts["OnMouseWheel"](g.view, -1)
        g.frames(30)
        n += 1
    assert n == 2, n
    # the keys: held closer, on through to the ground; held out, back on the globe and further
    close(g, *field, keys=True)
    g.ns.GlobeKey("in", True)
    g.frames(30)
    assert g.ns.FlatNow() and g.ns.FlatNow().ui == "ground:0" and g.ns.FlatNow().k > 3
    g.ns.GlobeKey("in", False)
    g.ns.GlobeKey("out", True)
    g.frames(60)
    g.ns.GlobeKey("out", False)
    assert not g.flat and g.ns.G.look.r < g.ns.G.Most() * 0.8, g.ns.G.look.r
    rs = g.ns.G.look.r
    g.frames(30)
    assert g.ns.G.look.r <= rs * 1.01, "it came back in by itself"
    # the + and - buttons
    close(g, *field, keys=True)
    g.ns.GlobeZoom(1.3)
    g.frames(30)
    assert g.ns.FlatNow() and g.ns.FlatNow().ui == "ground:0"
    k = g.ns.FlatNow().k
    g.ns.GlobeZoom(1.3)
    g.frames(30)
    assert g.ns.FlatNow().k > k
    # where the land has no picture, the globe stays as it is
    g.ns.FlatClose()
    close(g, -9500.0, 6000.0)
    g.view.scripts["OnMouseWheel"](g.view, 1)
    g.frames(10)
    assert not g.flat, g.ns.FlatNow() and g.ns.FlatNow().ui


def c77():
    """towns have houses: on parchment, close in, every building's rooms are drawn on the globe where they stand, as the ground's own map has them; not from far, not with the game's pictures, not on a flat map; no more than so many at once"""
    g = Maps()
    state = g.ns.HousesState
    g.go(INN[1], INN[2], 600 * 12, 0)
    g.frames(30)
    assert state().used == 0
    g.go(INN[1], INN[2], 600 * 40, 0)
    g.frames(30)
    assert state().used > 8 and state().alpha == 1, (state().used, state().alpha)
    # where they are seen is where they stand: the four corners of a room of the inn, against the ground's own map
    index = g.lua.eval("function(ns, n, w) return (select(2, ns.InsideRoomAt(ns.InsideMapOf(0), n, w, 2))) end")(g.ns, INN[1], INN[2])
    place = g.ns.InsideMapOf(0).list[index]
    m = place.model
    want = []
    for i in range(int(m.n)):
        x, y, w, h = (m[i * 7 + j] for j in (2, 3, 4, 5))
        quad = []
        for a, b in ((x, y), (x + w, y), (x, y + h), (x + w, y + h)):
            seen = g.ns.PlaceSeen(0, place.n + place.c * a - place.s * b, place.w + place.s * a + place.c * b)
            quad.append(seen)
        if all(quad):
            want.append(sorted(quad))
    got = [sorted(q) for q in ([(p[1], p[2]) for p in room.values()] for room in g.ns.HousesState(True).quads.values())]
    off = [min(max(abs(a[0] - b[0]) + abs(a[1] - b[1]) for a, b in zip(q, k)) for k in got) for q in want]
    assert len(want) > 5 and max(off) < 2.5, (len(want), off)
    # turning draws no more, and the pictures are used again
    made = state().made
    for i in range(12):
        g.go(INN[1] + i * 60, INN[2] - i * 40, 600 * 40, 0)
        g.frames(2)
    g.go(INN[1], INN[2], 600 * 40, 0)
    g.frames(5)
    assert state().made < made + 120 and state().used <= 260
    g.set("globeStyle", "minimap")
    g.frames(5)
    assert state().used == 0
    g.set("globeStyle", "parchment")
    g.frames(5)
    assert state().used > 8
    g.go(INN[1] + 200, INN[2], 40000, 0)
    g.frames(30)
    g.ns.GlobeZoom(1.3)
    g.frames(5)
    assert g.flat and state().used == 0


def c78():
    """it walks with you: zoomed in on you the land from close up keeps you in its middle, in and out of houses, whose map it then is, with no jump; the button is lit; a drag ends it, Where I Am begins it again, and once more goes to the globe; a house's map that opened by itself lies still until you leave the house"""
    g = Maps()
    d = lambda: g.ns.FlatNow()
    lit = lambda: bool(g.ns.BarState().buttons["me"].lit)
    n, w = INN[1] + 60, INN[2] + 5
    g.stub.player.map = 0
    g.walk(n, w)
    g.go(n, w, 40000, 0)
    g.frames(30)
    assert not lit()
    g.mouse(5, 5)
    g.view.scripts["OnMouseWheel"](g.view, 1)
    g.frames(40)
    assert d().kind == "ground" and d().follow and lit(), (d().kind, d().follow, lit())
    # on foot: with you, a little at a time
    last, far = d().cn, 0
    for i in range(30):
        g.walk(n - i, w, 3)
        far = max(far, abs(d().cn - last) * d().k)
        last = d().cn
    g.frames(10)
    assert abs(d().cn - (n - 29)) < 0.5 and abs(d().cw - w) < 0.5 and far < 12, (d().cn, n - 29, far)
    # the wheel closes in on you, wherever the pointer is
    g.mouse(300, -150)
    g.view.scripts["OnMouseWheel"](g.view, 1)
    g.frames(40)
    assert abs(d().cn - (n - 29)) < 0.5 and abs(d().cw - w) < 0.5 and d().follow
    # into the inn: its map now, as close as before, you still in the middle; and out again
    k = d().k
    g.stub.indoors = True
    g.event("ZONE_CHANGED_INDOORS")
    g.walk(INN[1], INN[2], 90)
    assert d().kind == "house" and d().index and abs(d().k - k) < 1e-6 and abs(d().cn - INN[1]) < 0.5, (d().kind, d().cn)
    assert g.ns.HereFlat().Lines, "no list of the house"
    g.stub.indoors = False
    g.event("ZONE_CHANGED")
    g.walk(n, w, 90)
    assert d() and d().kind == "ground" and abs(d().cn - n) < 0.5 and abs(d().k - k) < 1e-6, d() and d().kind
    # a drag: it stays; Where I Am: back to you, as close; once more: the globe
    g.ns.FlatDrag(200, 80)
    g.frames(10)
    at = d().cn
    assert not d().follow and not lit()
    g.walk(n + 10, w, 60)
    assert d().cn == at
    g.ns.CenterOnMe()
    g.frames(60)
    assert d().follow and lit() and abs(d().cn - n - 10) < 0.5 and abs(d().k - k) < 1e-6
    g.ns.CenterOnMe()
    g.frames(60)
    assert not g.flat and not lit()
    # zoomed in on somewhere else: that place, and you walk on without it
    g.go(n + 300, w, 40000, 0)
    g.frames(30)
    g.mouse(0, 0)
    g.view.scripts["OnMouseWheel"](g.view, 1)
    g.frames(40)
    assert d().kind == "ground" and not d().follow
    # opened inside: the whole house, lying still while you are in it, and with you out of the door
    g = Maps(inside=INN)
    g.frames(60)
    assert d().kind == "house" and d().fitted
    at = d().cn, d().cw
    g.walk(INN[1] + 6, INN[2] + 4, 60)
    assert (d().cn, d().cw) == at
    g.stub.indoors = False
    g.event("ZONE_CHANGED")
    g.walk(INN[1] + 70, INN[2], 90)
    assert d() and d().kind == "ground" and abs(d().cn - INN[1] - 70) < 0.5, d() and (d().kind, d().cn)


def c79():
    """who works where: on the globe from close by, and on the ground's map, each house somebody works in has the picture of what is done there (an inn's tankard, a smith's anvil), with who that is; those in the open have theirs; a press opens the house's map; not with Places off, not from far, not the other side's"""
    g = Maps()
    n, w = INN[1], INN[2]
    n2, w2 = [tuple(v.values()) for v in g.lua.eval("""function(ns, n, w)
        local mp, out = ns.InsideMapOf(0), {}
        local _, me = ns.InsideRoomAt(mp, n, w, 2)
        for i, one in ipairs(mp.list) do
            if i ~= me and one.reach < 60 and (one.mn - n) ^ 2 + (one.mw - w) ^ 2 < 250 ^ 2 and select(2, ns.InsideRoomAt(mp, one.mn, one.mw, 3)) == i then out[#out + 1] = { one.mn, one.mw } end
        end
        return out end""")(g.ns, n, w).values()][0]
    g.lua.execute(WORKS % f"""{{ 'Innkeeper Farley', 'Innkeeper', 'H', 0, {n}, {w} }}, {{ 'Tomas', 'Cook', 'H', 0, {n + 2}, {w - 10} }},
        {{ 'Their Spy', 'Rogue Trainer', 'A', 0, {n + 80}, {w} }}, {{ 'Smith Argus', 'Blacksmithing Trainer', 'H', 0, {n2}, {w2} }},
        {{ 'Bernie', 'Trade Supplies', 'H', 0, {n + 110}, {w - 60} }}, {{ 'Marshal', 'Hero', 'H', 0, {n + 100}, {w + 40} }}""")
    signs = lambda: {m.name: m.icon.split("mark_")[-1] for m in g.ns.Marks.Shown().values() if m.source == "houses" and not m.icon.endswith("door")}

    def press(what):
        m = names(g, "houses")[what]
        g.click(m.sx, m.sy)
    g.go(n, w, 600 * 16, 0)
    g.frames(60)
    assert not signs()
    g.go(n, w, 600 * 50, 0)
    g.frames(90)
    want = {"Inn": "inn", "Smithy": "smith", "Bernie": "shop"}
    assert signs() == want, signs()
    inn = names(g, "houses")["Inn"]
    lines = inn.lines
    assert [str(v) for v in lines().values()] == ["Tomas, Cook", "Innkeeper Farley, Innkeeper"], list(lines().values())
    g.set("globePlaces", False)
    g.frames(5)
    assert not signs()
    g.set("globePlaces", True)
    g.frames(5)
    # pressed: its map; from there to the smith's; and on the ground's own map they are the same
    press("Inn")
    g.frames(40)
    assert g.flat and g.ns.FlatNow().kind == "house" and g.scroll()[0] == "Inn", g.scroll()
    def wide():
        g.ns.FlatNow().k = 1.5
        g.ns.FlatDrag(1, 0)
        g.frames(12)
    wide()
    assert signs().get("Smithy") == "smith" and "Inn" not in signs(), signs()
    press("Smithy")
    g.frames(40)
    wide()
    assert g.scroll()[0] == "Smithy" and signs().get("Inn") == "inn"
    g.ns.FlatClose()
    g.go(n + 55, w - 40, 40000, 0)
    g.frames(30)
    g.mouse(0, 0)
    g.view.scripts["OnMouseWheel"](g.view, 1)
    g.frames(40)
    assert g.ns.FlatNow().kind == "ground" and signs() == want, (g.ns.FlatNow().kind, signs())


def c80():
    """ways in: caves, mines and towers have a sign at their mouth, by name where the place has theirs, from about a zone's zoom; pressed, their map, whole, with the way in; where you walk in or out yourself is kept, and is on that building's map from then on; a hearthstone is no door"""
    g = Maps()
    lua = g.lua
    # every kind is of a model there is, and has its word and its picture
    bad = lua.eval("""function(ns) local out = {}
        for id, kind in pairs(ns.KINDS) do if not (ns.ROOMS.models[id] and ns.KIND_WORDS[kind]) then out[#out + 1] = id end end
        return out end""")(g.ns)
    assert not list(bad.values()), list(bad.values())
    for kind, words in g.ns.KIND_WORDS.items():
        assert os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "addons", "PatchwerkForever_Thread_Globe", "Media", "mark_%s.tga" % words[2])), kind
    find = lua.eval("""function(ns, id, name) for i, one in ipairs(ns.InsideMapOf(0).list) do if one.id == id and ns.HouseName(0, i) == name then return i, one.n, one.w, one.mn, one.mw end end end""")
    index, n, w, mn, mw = find(g.ns, 84, "Jangolode Mine")
    signs = lambda: {m.name: m for m in g.ns.Marks.Shown().values() if m.source == "ways"}
    g.go(n, w, 600 * 3, 0)
    g.frames(30)
    assert not signs()
    g.go(n, w, 600 * 9, 0)
    g.frames(30)
    mine = signs()["Jangolode Mine"]
    assert mine.icon.endswith("mark_mine") and abs(mine.sx) < 3 and "Fargodeep Mine" in signs() and mine.what == "Mine", signs().keys()
    assert not [m for m in signs().values() if m.icon.endswith("tower")]
    g.set("globePlaces", False)
    g.frames(3)
    assert not signs()
    g.set("globePlaces", True)
    g.frames(3)
    # pressed: its own map, whole, by its name, with the way in about where it is taken to be
    m = signs()["Jangolode Mine"]
    g.click(m.sx, m.sy)
    g.frames(150)
    assert g.ns.FlatNow().index == index and g.scroll()[0] == "Jangolode Mine", g.scroll()
    door = signs()["The Way In"]
    at = g.ns.InsidePlace(door.sx, door.sy)
    assert abs(at[0] - n) < 1 and abs(at[1] - w) < 1 and list(door.lines.values())
    # walked in by a door of the inn, half a second a look: that is where it is, on the inn's map and kept
    ways = lambda: lua.eval("function(ns) local o = {} for k, v in pairs(ns.Kept().ways or {}) do o[#o + 1] = { k, #v, v[1][1], v[1][2] } end return o end")(g.ns)
    g.ns.Toggle(False)
    p = g.stub.player
    p.map = 0
    g.walk(INN[1] + 40, INN[2], 80)
    g.walk(INN[1] + 6, INN[2], 80)
    assert not list(ways().values())
    g.stub.indoors = True
    g.walk(INN[1] + 2, INN[2], 80)
    [one] = [tuple(v.values()) for v in ways().values()]
    assert one[1] == 1 and abs(one[2] - INN[1] - 4) < 0.2 and abs(one[3] - INN[2]) < 0.2, one
    # out by the same, and in again by hearthstone: no more of them
    g.stub.indoors = False
    g.walk(INN[1] + 7, INN[2], 80)
    g.walk(INN[1] + 500, INN[2], 80)
    g.stub.indoors = True
    g.walk(INN[1], INN[2], 80)
    assert [tuple(v.values()) for v in ways().values()] == [one]
    g.stub.minimapZone = INN[3]
    g.ns.Toggle(True)
    g.frames(40)
    door = signs()["The Way In"]
    at = g.ns.InsidePlace(door.sx, door.sy)
    assert abs(at[0] - INN[1] - 4) < 0.5 and not door.lines and g.scroll()[0] == INN[3]
    # the largest caves are caves, and no towns
    big = lua.eval("function(ns) local o = {} for i, one in ipairs(ns.InsideMapOf(0).list) do if one.town and one.kind then o[#o + 1] = i end end return o end")(g.ns)
    assert not list(big.values())


def c81():
    """towns by name: with a zone in the picture its towns and its larger places are named on the land, towns first and larger, more of them closer in; clear of each other and of the marks; not from far, not with Names off; on the ground's own map too"""
    g = Maps()
    n, w = -9600.0, 200.0
    state = lambda: [t for t in g.ns.TownsState().values()]
    near = lambda r, *a: (g.go(*(a or (n, w)), r, 0), g.frames(20), {t.name for t in state()})[2]
    assert not near(600 * 1.9)
    assert not any(name.endswith(" Sea") for name in near(600 * 2.2))
    far, mid, close = near(600 * 4), near(600 * 7), near(600 * 12)
    assert "Goldshire" in far and "The Stonefield Farm" not in far, far
    assert "Goldshire" in mid and "Goldshire" in close and "The Stonefield Farm" in close, (mid, close)
    towns = {t.name: t for t in state()}
    assert towns["Goldshire"].town and not towns["The Stonefield Farm"].town and towns["Goldshire"].h > towns["The Stonefield Farm"].h
    # clear of one another, and of the marks
    boxes = [(t.x, t.y, t.w, t.h, t.name) for t in state()]
    for i, a in enumerate(boxes):
        for b in boxes[i + 1:]:
            assert abs(a[0] - b[0]) >= a[2] + b[2] - 1 or abs(a[1] - b[1]) >= a[3] + b[3] - 1, (a, b)
    assert len(boxes) <= 26
    # a name does not hop about as the globe is turned a little
    tried = {t.name: (t.x, t.y) for t in state()}
    for i in range(6):
        near(600 * 12, n + i, w)
        for t in state():
            x, y = t.x, t.y
            # (but one that comes to the scroll, the scale or a panel makes way for it)
            at = []
            if t.name in tried:
                u, v = tried[t.name]
                g.ns.EachOver(lambda l, r, b, h: at.append(u + t.w > l - 6 and u - t.w < r + 6 and v + t.h > b - 6 and v - t.h < h + 6))
            if t.name in tried and not any(at):
                assert abs(x - tried[t.name][0]) < 6 and abs(y - tried[t.name][1]) < 6, (t.name, x, y, tried[t.name])
            tried[t.name] = (x, y)
    g.set("globeNames", False)
    g.frames(3)
    assert not state()
    g.set("globeNames", True)
    near(40000, -9440.0, 60.0)
    g.ns.GlobeZoom(1.3)
    g.frames(40)
    assert g.ns.FlatNow().kind == "ground" and "Goldshire" in {t.name for t in state()}, [t.name for t in state()]
    # a dungeon has none
    g.ns.InsideOpen(36)
    g.frames(10)
    assert not state()


def c82():
    """what is over there: with a zone in the picture, the zones across its edges are pointed to by name and levels; pressed, the globe goes to that one and fits it; none for a zone whose name is in the picture, from far, with Names off or on a flat map"""
    g = Maps()
    def over():
        return {b.name: b for k, b in g.ns.NextState().pointers.items() if k.startswith("zone") and b.IsShown(b)}
    g.go(-9600.0, 200.0, 600 * 1.5, 0)
    g.frames(20)
    assert not over()
    g.go(-9600.0, 200.0, 600 * 9, 0)
    g.frames(20)
    got = over()
    assert {"Duskwood", "Stormwind City"} <= set(got) and "Elwynn Forest" not in got and len(got) <= 6, got.keys()
    label = {l.text: l for l in g.ns.G.Labels().values() if l.kind == "zone"}
    for name in got:
        assert not (name in label and label[name].shown and abs(label[name].x) < 300), name
    b = got["Duskwood"]
    b.scripts["OnEnter"](b)
    b.scripts["OnLeave"](b)
    b.scripts["OnClick"](b)
    g.frames(150)
    here = g.ns.G.ZoneAt(g.ns.G.Under(0, 0))[1]
    assert here.name == "Duskwood" and g.scroll()[0] == "Duskwood" and "Duskwood" not in over(), here.name
    assert {"Stranglethorn Vale", "Stormwind City"} <= set(over()), over().keys()
    g.set("globeNames", False)
    g.frames(3)
    assert not over()
    g.set("globeNames", True)
    g.go(1300.0, -4400.0, 40000)
    g.frames(5)
    g.ns.InsideOpen(36)
    g.frames(10)
    assert not over()


def explored(g, ui, keep):
    """The game tells that these many pieces of a zone are discovered (the first of them by their keys)."""
    g.lua.eval("function(ns) for art, e in pairs(ns.COVERS) do STUB.artOf[e.ui] = art end end")(g.ns)
    keys = next(sorted(e.pieces.keys()) for e in g.ns.COVERS.values() if e.ui == ui)
    got = [k for k in keys if keep(k)]
    g.lua.execute("local ui = ... STUB.explored = STUB.explored or {} STUB.explored[ui] = {}", ui)
    for k in got:
        g.lua.execute("local ui, x, y = ... table.insert(STUB.explored[ui], { x, y })", ui, k // 4096, k % 4096)
    g.event("MAP_EXPLORATION_UPDATED")
    return keys, got


def c83():
    """the places you miss: a part of a zone not discovered is told by its places' names, on the globe (grey, with a question mark) and in a list; discovered, it is a place like the others"""
    g = Maps()
    g.set("globeDiscover", True)
    towns = lambda: {t.name: t for t in g.ns.TownsState().values()}
    g.go(-1000.0, -2700.0, 600 * 6)
    g.frames(20)
    assert towns() and not any(t.missed for t in towns().values()), "told as missed though the game has said nothing"
    keys, _ = explored(g, 1413, lambda k: False)
    g.frames(120)
    assert not any(t.missed for t in towns().values())
    keys, got = explored(g, 1413, lambda k: k == min_key(g, 1413))
    g.frames(120)
    parts = [p for p in g.ns.PartsMissed(1413).values()]
    assert len(parts) == len(keys) - 1 and sum(1 for p in parts if p.name) > len(parts) * 0.6, [p.name for p in parts]
    missed = {k for k, t in towns().items() if t.missed}
    assert missed and all(g.ns.PlaceMissed(k) for k in missed), towns().keys()
    # the marks: at the places, by name
    marks = names(g, "discover")
    assert set(p.name for p in parts if p.name) >= {m for m in marks if m != "Not Discovered Yet"} and len(marks) >= 3, marks
    # the list, from What Is Here
    g.ns.HereToggle()
    g.frames(5)
    pick = [l for l in g.ns.HereState().lines.values() if "not discovered" in l.text]
    assert pick, here(g)
    pick[0].row.line.click()
    g.frames(5)
    st = g.ns.HereState()
    assert st.title == "Not Discovered In The Barrens", st.title
    lines = [l for l in st.lines.values()]
    first = next(p.name for p in parts if p.name)
    assert lines[0].text == first, lines[0].text
    lines[0].row.line.click()
    g.frames(150)
    assert first in towns(), (first, towns().keys())
    # discovered, it is a place like the others
    explored(g, 1413, lambda k: True)
    g.frames(120)
    # (names of the zone beside it, where nothing is discovered, may be in the picture too)
    zone = lambda name: g.lua.eval("""function(ns, name) for _, p in ipairs(ns.NamedPlaces()) do
        if p.name == name then return ns.G.ZoneName(select(2, ns.G.ZoneAt(p.p))) end end end""")(g.ns, name)
    own = {k for k in towns() if zone(k) == "The Barrens"}
    assert first in own and len(own) > 2 and not any(towns()[k].missed for k in own) and not names(g, "discover") and not len(g.ns.PartsMissed(1413))
    assert any("All of it is discovered." in w for w, _, _ in here(g)), here(g)


def min_key(g, ui):
    return min(next(e.pieces.keys() for e in g.ns.COVERS.values() if e.ui == ui))


def c84():
    """from zone to zone: Ctrl with an arrow goes to the zone on that side, again and again; the zones around are a list, by the gamepad's D-pad up and from What Is Here, that goes along; on a dungeon's map the same keys are its floors"""
    g = Maps()
    at = lambda: g.ns.G.ZoneName(g.ns.G.ZoneAt(g.ns.G.Under(0, 0))[1])
    def key(k, n=150):
        g.ns.GlobeKey(k)
        g.frames(n)
    g.go(-9600.0, 200.0, 600 * 5, 0)
    g.frames(20)
    assert at() == "Elwynn Forest"
    r = g.ns.G.look.r
    key("zoneleft")
    assert at() == "Westfall" and g.scroll()[0] == "Westfall", at()
    key("zoneright")
    assert at() in ("Elwynn Forest", "Duskwood"), at()
    g.go(-9600.0, 200.0, 600 * 5, 0)
    g.frames(20)
    key("floordown")
    assert at() == "Duskwood", at()
    # twice, before the globe is there
    g.go(-9600.0, 200.0, 600 * 5, 0)
    g.frames(20)
    key("floordown", 5)
    key("floordown")
    assert at() == "Stranglethorn Vale", at()
    key("floordown")
    assert at() == "Stranglethorn Vale" and "No zone borders" in g.ns.SayState().words, (at(), g.ns.SayState().words)
    # the list, by gamepad
    g.go(-9600.0, 200.0, 600 * 5, 0)
    g.frames(20)
    pad = g.ns.PadState().catcher
    pad.scripts["OnGamePadButtonDown"](pad, "PADDUP")
    pad.scripts["OnGamePadButtonUp"](pad, "PADDUP")
    g.frames(3)
    st = g.ns.HereState()
    assert st.title == "Around Elwynn Forest", st.title
    lines = here(g)
    words = {w.split("  ")[0]: far for w, far, _ in lines}
    assert words["Westfall"] == "south-west" and "south" in words["Duskwood"] and "Stranglethorn Vale" not in words, words
    first = lines[0][0].split("  ")[0]
    pad.scripts["OnGamePadButtonDown"](pad, "PAD1")
    g.frames(150)
    assert at() == first and g.ns.HereState().title == "Around " + first, (at(), g.ns.HereState().title)
    g.ns.HereShow(None)
    # from What Is Here
    g.ns.HereToggle()
    g.frames(3)
    [l for l in g.ns.HereState().lines.values() if l.text == "The Zones Around"][0].row.line.click()
    g.frames(3)
    assert g.ns.HereState().title == "Around " + first
    g.ns.HereShow(None)
    # from far there is none; on a dungeon's map the keys are its floors
    g.go(-9600.0, 200.0, 500, 0)
    g.frames(5)
    assert not g.ns.AroundHere()
    g.ns.InsideOpen(230)
    g.frames(5)
    assert not g.ns.AroundHere()
    key("floorup", 5)
    assert g.ns.FloorsState().picked


def c85():
    """a place's own page: a press on a town's dot, or on any place's name, lists what is there: the way, the flight point, quests, who works there; each line goes to it; the same press puts it away; from the card, and by keys"""
    g = Maps()
    g.stub.player.map = 0
    g.lua.execute(WORKS % f"""{{ 'Innkeeper Farley', 'Innkeeper', 'H', 0, {INN[1]}, {INN[2]} }}, {{ 'Tomas', 'Cook', 'H', 0, {INN[1] + 2}, {INN[2] - 10} }},
        {{ 'Far Smith', 'Blacksmith', 'H', 0, -10500, 1050 }}""")
    g.go(-9440.0, 60.0, 600 * 9, 0)
    g.frames(30)
    dots = names(g, "towns")
    assert "Goldshire" in dots and "The Stonefield Farm" not in dots, dots.keys()
    m = dots["Goldshire"]
    g.click(m.sx, m.sy)
    g.frames(150)
    st = g.ns.HereState()
    lines = here(g)
    words = [w for w, _, _ in lines]
    assert st.title == "Goldshire" and "Take Me There" in words and "Innkeeper Farley" in words and "Tomas" in words and "Far Smith" not in words, (st.title, lines)
    line = lambda what: [l for l in g.ns.HereState().lines.values() if l.text == what][0].row.line
    assert "Who Works There" in words and dict((w, f) for w, f, _ in lines)["Innkeeper Farley"] == "Innkeeper"
    line("Take Me There").click()
    g.frames(3)
    assert g.ns.PinIsAt(*g.ns.Marks.Place(m.p)), "no pin"
    line("Innkeeper Farley").click()
    g.frames(120)
    assert g.ns.CardShown() and "Innkeeper Farley" in g.ns.CardWords()
    # the same press again puts it away; a name with no dot has its page too
    g.go(-9440.0, 60.0, 600 * 12, 0)
    g.frames(20)
    t = [t for t in g.ns.TownsState().values() if t.name == "Goldshire"][0]
    g.click(t.x, t.y)
    g.frames(3)
    assert not g.ns.HereState().shown or g.ns.HereState().title != "Goldshire"
    t = [t for t in g.ns.TownsState().values() if not t.town][0]
    g.click(t.x, t.y)
    g.frames(3)
    assert g.ns.HereState().title == t.name, (t.name, g.ns.HereState().title)
    # pointed at, a name says so
    g.ns.HereShow(None)
    t = [t for t in g.ns.TownsState().values() if not t.town][0]
    g.mouse(t.x, t.y)
    g.frames(3)
    assert g.ns.TownsLit() == t.name
    g.mouse(t.x, t.y + 60)
    g.frames(3)
    assert g.ns.TownsLit() != t.name
    # from the card of a place gone to by name
    g.ns.HereShow(None)
    town = g.ns.TownNamed("Goldshire")
    g.ns.GoToPlace(g.lua.table_from({"name": "Goldshire", "kind": "Place", "p": town.p, "reach": 0.002}))
    g.frames(150)
    b = g.ns.CardState().buttons.page
    assert b and b.GetText(b) == "What Is There"
    b.scripts["OnClick"](b)
    g.frames(5)
    assert g.ns.HereState().title == "Goldshire"
    g.ns.HereShow(None)
    # by keys: with the cross on it
    _, n, w = g.ns.Marks.Place(g.ns.TownNamed("Sentinel Hill").p)
    g.go(n, w, 600 * 12, 0)
    g.frames(5)
    g.ns.GlobeKey("fit")
    g.frames(5)
    assert g.ns.HereState().title == "Sentinel Hill" and g.ns.HereLine(), g.ns.HereState().title


def c86():
    """closer in a city, and on a battleground: the wheel zooms about the pointer, a drag moves the map and never off the picture, keys and sticks do both; the marks and what is under the pointer go with it; it follows you until you move it, and Where I Am has it follow again; back from the whole of it, the map is left"""
    g = Maps(city=1454)
    ns = g.ns
    def wheel(g, by, x=0, y=0):
        g.mouse(x, y)
        g.view.scripts["OnMouseWheel"](g.view, by)
    fd = lambda: ns.FlatNow()
    assert fd().z == 1
    w0 = fd().w
    # you are followed as you come closer
    for _ in range(5):
        wheel(g, 1, 200, 100)
        g.frames(30)
    assert abs(fd().w / w0 - 1.25 ** 5) < 0.01, fd().w / w0
    me = g.flat.me
    vw, vh = ns.G.Size()
    assert me and abs(me[1]) < 2 and abs(me[2]) < 2 or fd().cu * fd().w - vw / 2 < 100, me
    assert ns.FlatFollows()
    # moved by hand: it stays there, and the place under the pointer goes with it
    u, v = ns.FlatSpot(0, 0)
    ns.FlatDrag(-150, 60)
    g.frames(3)
    x, y = ns.FlatPoints(u, v)
    assert abs(x + 150) < 1 and abs(y - 60) < 1 and not ns.FlatFollows(), (x, y)
    # the wheel leaves what is under the pointer there
    u, v = ns.FlatSpot(120, -80)
    wheel(g, 1, 120, -80)
    g.frames(40)
    x, y = ns.FlatPoints(u, v)
    assert abs(x - 120) < 1.5 and abs(y + 80) < 1.5, (x, y)
    # never off the picture
    for _ in range(40):
        ns.FlatDrag(-400, 400)
    g.frames(3)
    assert ns.FlatSpot(0, 0), "dragged off the picture"
    # no more than so close; and back by Where I Am
    for _ in range(12):
        wheel(g, 1, 0, 0)
    g.frames(60)
    assert abs(fd().z - 4) < 0.01
    ns.GlobeKey("me")
    g.frames(120)
    me = g.flat.me
    assert ns.FlatFollows() and abs(me[1]) < 3 and abs(me[2]) < 3, me
    # by a stick, and with Reduce Motion at once
    ns.GlobePad(0.8, 0, 0)
    g.frames(20)
    ns.GlobePad(0, 0, 0)
    assert not ns.FlatFollows() and g.flat.me[1] < -20, g.flat.me
    # all the way out: the whole of it, and then the globe
    for _ in range(7):
        wheel(g, -1, 0, 0)
        g.frames(30)
    assert fd() and fd().z == 1, fd() and fd().z
    wheel(g, -1, 0, 0)
    g.frames(5)
    assert not fd(), "not left"
    # a battleground the same
    g = Maps(field=1460)
    g.set("globeStill", True)
    wheel(g, 1, 0, 0)
    wheel(g, 1, 0, 0)
    g.frames(2)
    assert abs(g.ns.FlatNow().z - 1.25 ** 2) < 0.01
    g.said()


def c87():
    """a city's quarters: learned by name as you walk, for all your characters; written on its map once that is closer in, clear of the marks; the scroll says the one you are in, the plate the one pointed at; a press on one goes closer; found by name; an inn is none"""
    g = Maps(city=1454)
    ns = g.ns
    g.lua.execute("STUB.sub = '' function GetSubZoneText() return STUB.sub end")
    def at(name, n, w):
        g.stub.sub = name
        g.event("ZONE_CHANGED")
        for i in range(4):
            for j in range(4):
                g.stub.player.x, g.stub.player.y = n + i * 20, w - j * 20
                g.frames(66)
    assert g.scroll()[1] == "City of the Horde", g.scroll()
    at("Valley of Strength", 1560, -4380)
    assert g.scroll()[1] == "Valley of Strength", g.scroll()
    at("Valley of Honor", 1900, -4560)
    g.stub.sub = "The Broken Tusk"
    g.event("ZONE_CHANGED")
    g.stub.player.x, g.stub.player.y = 1640, -4440
    g.frames(140)
    known = lambda: sorted(q.name for q in ns.Quarters(1454).values())
    assert known() == ["Valley of Honor", "Valley of Strength"], known()
    # (walked while the globe is closed, as well)
    ns.Toggle(False)
    at("The Drag", 1800, -4400)
    ns.Toggle(True)
    g.frames(10)
    assert "The Drag" in known()
    # not on the whole of it; closer in they are written, where they are
    written = lambda: {t.name: t for t in ns.TownsState().values()}
    assert not written(), written().keys()
    assert ns.QuarterGo("Valley of Honor")
    g.frames(80)
    got = written()
    assert "Valley of Honor" in got and abs(got["Valley of Honor"].x) < 40 and abs(got["Valley of Honor"].y) < 60, dict(got)
    assert ns.FlatNow().z >= 2.4
    # the plate says the one pointed at
    g.mouse(0, 0)
    g.frames(12)
    assert "Valley of Honor, " in (ns.PlacesState().coords or ""), ns.PlacesState().coords
    # a press on another's name goes there
    ns.QuarterGo("The Drag")
    g.frames(80)
    ns.FlatDrag(-160, 60)
    g.frames(20)
    t = written()["The Drag"]
    g.click(t.x, t.y)
    g.frames(80)
    t = written()["The Drag"]
    assert abs(t.x) < 40 and abs(t.y) < 60, (t.x, t.y)
    # found by its name, from the globe
    ns.FlatClose()
    g.frames(30)
    found = [q for q in ns.QuartersKnown().values() if q.name == "Valley of Strength"]
    assert found and found[0].kind == "Part of Orgrimmar", found
    ns.GoToPlace(found[0])
    g.frames(80)
    assert ns.FlatNow() and ns.FlatNow().ui == 1454 and abs(written()["Valley of Strength"].x) < 40
    # the scroll has room for the longest
    g.stub.sub = "Craftsmen's Terrace"
    g.event("ZONE_CHANGED")
    g.frames(5)
    more = ns.ChartState().scroll.more
    assert ns.TextWide(more) <= more.rec.w + 0.5
    g.said()


def c88():
    """what is here, in a city: bank, auction house, mailbox, inn, the trainers with your class's first, the shops by what they sell, the nearest first; a line goes to it, pressed again to the next; marked on the map, more of them closer in; the map lies beside the list; without QuestieDB from those you have dealt with, kept, and on a town's page as well"""
    folk = [("Karus", "Banker", "H", 1, 1627.0, -4376.0), ("Koma", "Banker", "H", 1, 1631.0, -4380.0), ("Other", "Banker", "H", 1, 1631.0, -4580.0), ("Wabang", "Auctioneer", "H", 1, 1687.0, -4464.0),
            ("Innkeeper Gryshka", "Innkeeper", "H", 1, 1640.0, -4440.0), ("Grezz", "Warrior Trainer", "H", 1, 1970.0, -4800.0), ("Pephredo", "Mage Trainer", "H", 1, 1470.0, -4220.0),
            ("Saru", "Blacksmithing Trainer", "H", 1, 2050.0, -4740.0), ("Horthus", "Reagent Vendor", "H", 1, 1660.0, -4360.0), ("Doras", "Wind Rider Master", "H", 1, 1677.6, -4315.7),
            ("Sumi", "Blacksmith", "H", 1, 2060.0, -4830.0), ("Guard", None, "H", 1, 1500.0, -4400.0), ("Far Away", "Banker", "H", 1, 1250.0, -4400.0), ("Olvia", "Banker", "A", 1, 1600.0, -4400.0)]
    rows = ", ".join("{ '%s', %s, '%s', %d, %.1f, %.1f }" % (n, "nil" if t is None else "'%s'" % t, f, m, x, y) for n, t, f, m, x, y in folk)
    g = Maps()
    g.lua.execute(WORKS % rows)
    g.ns.Toggle(False)
    g.enter(city=1454)
    g.ns.Toggle(True)
    g.frames(20)
    ns = g.ns
    wide = ns.FlatNow().w
    ns.HereToggle(True)
    g.frames(40)
    lines = here(g)
    words = [l[0] for l in lines]
    assert words[:4] == ["Flight Master", "Bank (2)", "Inn", "Auction House"] or words[:3] == ["Bank (2)", "Inn", "Auction House"], words
    assert words.index("Trainers") < words.index("Warrior Trainer") < words.index("Blacksmithing Trainer") < words.index("Mage Trainer") < words.index("Shops"), words
    assert "Reagents" in words and "Repairs" in words and "Wind Rider Master" not in words, words
    # the map lies beside the list
    left = ns.FlatPoints(0, 0)[0]
    vw = ns.G.Size()[0]
    assert ns.FlatNow().w < wide and left > -vw / 2 + ns.HereBox()[0], (left, ns.HereBox()[0])
    # only the first of them are marked on the whole of it; closer in the others
    marked = lambda: names(g, "city").keys()
    assert "Karus" in marked() and "Wabang" in marked() and "Grezz" not in marked(), marked()
    [l.row.line.click() for l in ns.HereState().lines.values() if l.text == "Bank (2)"]
    g.frames(80)
    m = names(g, "city")["Karus"]
    assert abs(m.sx) < 40 and abs(m.sy) < 40 and ns.CardState().shown, (m.sx, m.sy)
    assert "Grezz" in names(g, "city") and "Horthus" in names(g, "city")
    [l.row.line.click() for l in ns.HereState().lines.values() if l.text == "Bank (2)"]
    g.frames(80)
    m = names(g, "city")["Other"]
    assert "Koma" not in names(g, "city")
    assert abs(m.sx) < 40 and abs(m.sy) < 40, "the second press did not go on to the next"
    # by keys, too
    g.said()

    # without QuestieDB: nothing but how it comes; then those you deal with
    g = Maps(city=1454)
    g.lua.execute("PatchwerkForever.QuestDB:SetEnabled(false)")
    ns = g.ns
    ns.HereToggle(True)
    g.frames(10)
    assert any("Those you deal with" in l[0] for l in here(g)), here(g)
    g.lua.execute("""C_TooltipInfo = { GetUnit = function(unit) return { lines = { { leftText = STUB.npc }, { leftText = STUB.under } } } end }
        local was = UnitName function UnitName(unit) if unit == 'npc' then return STUB.npc end return was(unit) end""")
    def meet(kind, npc, under, n, w):
        g.stub.npc, g.stub.under = npc, under
        g.stub.player.x, g.stub.player.y = n, w
        g.event("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", kind)
        g.frames(3)
    meet(8, "Karus", "Banker", 1627.0, -4376.0)
    meet(17, None, None, 1640.0, -4390.0)
    meet(17, None, None, 1645.0, -4392.0)
    meet(7, "Grezz", "Warrior Trainer", 1970.0, -4800.0)
    meet(5, "Nobody", "Level 30", 1900.0, -4700.0)
    meet(3, "Gossip", "Guard", 1900.0, -4700.0)
    ns.Toggle(False)
    ns.Toggle(True)
    g.frames(30)
    words = [l[0] for l in here(g)]
    for one in ("Bank", "Mailbox", "Warrior Trainer", "Shop"):
        assert one in words, (one, words)
    assert "Gossip" not in str(words)
    # a town's page has them as well
    g.stub.bestMap = None
    ns.FlatClose()
    town = ns.TownNamed("The Crossroads")
    _, x, y = ns.Marks.Place(town.p)
    meet(20, "Boorand Plainswind", "Innkeeper", x, y)
    ns.TownPage("The Crossroads")
    g.frames(10)
    assert any("Boorand" in l[0] for l in here(g)), here(g)
    g.said()


def c89():
    """every way out of a city, and where it leads: the gates the game tells of and those you have gone out by, kept; a portal of the city's own, but no hearthstone and no flight; boats, zeppelins, the tram and the lifts; listed and marked, a press goes there"""
    g = Maps(city=1454)
    ns = g.ns
    ns.HereToggle(True)
    g.lua.execute("function UnitOnTaxi() return STUB.taxi end")
    was = g.lua.eval("C_Map.GetMapInfo")
    g.lua.execute("""local was = C_Map.GetMapInfo C_Map.GetMapInfo = function(id) if id == 1411 then return { mapID = 1411, name = 'Durotar' } end return was(id) end
        C_Map.GetMapLinksForMap = function(ui) return ui == 1454 and STUB.links or {} end""")
    ways = lambda: [l[0] for l in here(g)]
    def leave(n, w, n2, w2, taxi=False, cast=False):
        g.stub.bestMap = 1454
        g.stub.player.x, g.stub.player.y = n, w
        g.event("ZONE_CHANGED_NEW_AREA")
        g.frames(80)
        g.stub.taxi = taxi
        if cast:
            g.event("UNIT_SPELLCAST_SUCCEEDED", "player")
        g.stub.bestMap = 1411
        g.stub.player.x, g.stub.player.y = n2, w2
        g.event("ZONE_CHANGED_NEW_AREA")
        g.frames(5)
        g.stub.taxi = False
        g.stub.bestMap = 1454
        g.stub.player.x, g.stub.player.y = n, w
        g.event("ZONE_CHANGED_NEW_AREA")
        g.frames(30)
    known = lambda: [(k.to, k.portal) for k in ns.KeptFor("gates", 1454).values()]
    leave(1520.0, -4410.0, 1200.0, -4410.0, taxi=True)
    leave(1520.0, -4410.0, 900.0, -4410.0, cast=True)
    leave(1520.0, -4410.0, -9000.0, 200.0)
    assert not known(), known()
    leave(1440.0, -4420.0, 1425.0, -4421.0)
    leave(1450.0, -4425.0, 1430.0, -4430.0)
    assert known() == [("Durotar", None)], known()
    g.frames(12)
    ns.FlatOpen(1454)
    g.frames(40)
    assert "Ways Out" in ways() and "To Durotar" in ways(), ways()
    m = names(g, "city")["To Durotar"]
    assert m.icon.endswith("door") and m.words == "To Durotar"
    leave(1900.0, -4300.0, 1300.0, -4300.0)
    ns.FlatOpen(1454)
    g.frames(40)
    assert "Portal to Durotar" in ways(), ways()
    # what the game's own map tells of
    g.lua.execute("""C_Map.GetMapInfo = (function(was) return function(id) if id == 1440 then return { mapID = id, name = 'Ashenvale' } end return was(id) end end)(C_Map.GetMapInfo)
        STUB.links = { { linkedUiMapID = 1440, name = 'West', position = CreateVector2D(0.2, 0.4) }, { linkedUiMapID = 1454, position = CreateVector2D(0.5, 0.5) } }""")
    ns.WorkersNew()
    g.frames(40)
    assert "To Ashenvale" in ways() and "To Orgrimmar" not in ways(), ways()
    [l.row.line.click() for l in ns.HereState().lines.values() if l.text == "To Ashenvale"]
    g.frames(80)
    m = names(g, "city")["To Ashenvale"]
    assert abs(m.sx) < 60 and abs(m.sy) < 40, (m.sx, m.sy)
    # what sails from there, and the lifts
    d = ns.FlatNow()
    all = [(w.name, w.icon) for w in ns.WaysOut(d).values()]
    docks = [s for s in ns.Docks().values() if s.map == 1 and d.wx1 <= s.x <= d.wx0 and d.wy1 <= s.y <= d.wy0]
    assert len([a for a in all if a[1] in ("zeppelin", "boat", "tram")]) == len(docks), (all, len(docks))
    g.said()


def c90():
    """two looks of a city: painted on parchment; with Minimap Pictures from above, its ground and its houses where they stand, closer in than the painted one goes, the quarters named from the first; the marks lie alike on both; changed while it is up; one drawing of rooms for all"""
    g = Maps(city=1454)
    ns = g.ns
    painted = lambda: [t for t in g.stub.allTextures.values() if t.shown and t.icon in range(9201, 9213)]
    rooms = lambda: [t for t in g.stub.allTextures.values() if t.shown and t.globePass]
    assert painted() and not rooms()
    at = ns.FlatProject(ns.Marks.Where(1, 1627.0, -4376.0))[:2]
    g.set("globeStyle", "minimap")
    g.frames(5)
    assert not painted() and len(rooms()) > 20, (len(painted()), len(rooms()))
    now = ns.FlatProject(ns.Marks.Where(1, 1627.0, -4376.0))[:2]
    assert abs(at[0] - now[0]) < 0.5 and abs(at[1] - now[1]) < 0.5, (at, now)
    # the ground lies where the marks do: a tile's corner, by the globe's own reckoning
    d = ns.FlatNow()
    ground = [t for t in g.stub.allTextures.values() if t.shown and t.globeFile and not t.globePass]
    assert ground
    # closer than the painted one
    for _ in range(14):
        ns.FlatWheel(1, 0, 0)
        g.frames(20)
    assert 7.9 < d.z < 8.1, d.z
    x, y = ns.FlatProject(ns.Marks.Where(1, 1627.0, -4376.0))[:2]
    n, w = ns.PlaceUnder(x, y)[1:]
    assert abs(n - 1627.0) < 1 and abs(w + 4376.0) < 1, (n, w)
    g.set("globeStyle", "parchment")
    g.frames(5)
    assert painted() and not rooms()
    # left, nothing of it stays; a dungeon after it is as it was
    g.set("globeStyle", "minimap")
    g.frames(5)
    ns.FlatClose()
    g.frames(60)
    assert not rooms()
    g.said()


def basin(g, **now):
    """places of a battleground, as the game gives Arathi Basin's: name -> the number of its picture"""
    at = {"Stables": (71, 1700, 1700), "Blacksmith": (72, 1500, 1500), "Farm": (73, 1350, 1450), "Gold Mine": (74, 1560, 1300), "Lumber Mill": (75, 1400, 1700), "Watch": (76, 1370, 1100)}
    say = {None: "Uncontrolled", 1: "In Conflict", 3: "In Conflict", 2: "Alliance Controlled", 4: "Horde Controlled"}
    first = {"Stables": 36, "Blacksmith": 26, "Farm": 31, "Gold Mine": 16, "Lumber Mill": 21}
    for name, how in now.items():
        name = name.replace("_", " ")
        number, x, y = at[name]
        picture = first[name] + how if name in first else 199
        # (each state of a place has a number of its own)
        g.lua.execute("for id, one in pairs(STUB.pois[1460] or {}) do if one.name == '%s' then STUB.pois[1460][id] = nil end end" % name)
        g.lua.execute("STUB.PoiAt(1460, %d, '%s', %d, %d, %s, nil, '%s')" % (number * 10 + how, name, x, y, picture, say[how or None]))
    g.stub.Fire("AREA_POIS_UPDATED")
    g.frames(70)


def c91():
    """on a battleground's map every place has its name and a sign of its holder's shape and color, hollow while it is being taken, from the start; What Is Here has them by side, those being taken first, then yours; a line goes there; a picture we do not know goes by its words; and it changes as the game says so"""
    g = Maps(field=1460)
    ns = g.ns
    basin(g, Stables=2, Blacksmith=3, Farm=4, Gold_Mine=0, Watch=4)
    held = lambda: {m.name: (m.icon.split("mark_")[-1], m.what) for m in g.ns.Marks.Shown().values() if m.source == "held"}
    assert held() == {"Stables": ("ally", "Held by the Alliance"), "Blacksmith": ("hordetake", "The Horde is taking it"), "Farm": ("horde", "Held by the Horde"),
                      "Gold Mine": ("nobody", "Uncontrolled"), "Watch": ("horde", "Held by the Horde")}, held()
    assert not [m for m in ns.Marks.State().marks.values() if m.source == "places"]
    assert all(n in g.words() for n in ("Stables", "Blacksmith", "Farm")), g.words()
    ns.HereToggle()
    g.frames(5)
    assert [l[0] for l in here(g)] == ["Being Taken (1)", "Blacksmith", "Horde (2)", "Farm", "Watch", "Alliance (1)", "Stables", "Nobody (1)", "Gold Mine"] or \
        [l[0] for l in here(g)] == ["Being Taken (1)", "Blacksmith", "Horde (2)", "Watch", "Farm", "Alliance (1)", "Stables", "Nobody (1)", "Gold Mine"], here(g)
    assert "yards" in here(g)[1][1], here(g)
    [l for l in ns.HereState().lines.values() if l.text == "Farm"][0].row.line.click()
    g.frames(60)
    assert ns.FlatNow().z > 1.5 and ns.Walking().name == "Farm"
    # what is not held at all (a flag's room) has the game's own picture, and is said to be nobody's nowhere
    g.lua.execute("STUB.PoiAt(1460, 90, 'Silverwing Hold', 1800, 1500, 6)")
    g.event("AREA_POIS_UPDATED")
    g.frames(70)
    assert held()["Silverwing Hold"] == ("Interface\\Minimap\\POIIcons", "Place") and [l[0] for l in here(g)][-2:] == ["Places (1)", "Silverwing Hold"], (held(), here(g))
    basin(g, Blacksmith=4)
    assert held()["Blacksmith"] == ("horde", "Held by the Horde") and [l[0] for l in here(g)][0] == "Horde (3)", here(g)
    g.said()


SCORE = """
    STUB.board = { %s }
    C_UIWidgetManager = { GetTopCenterWidgetSetID = function() return 1 end,
        GetAllWidgetsBySetID = function() local out = {} for id, w in pairs(STUB.board) do out[#out + 1] = { widgetID = id, widgetType = w.type or 0 } end return out end,
        GetIconAndTextWidgetVisualizationInfo = function(id) local w = STUB.board[id] return { state = w.state or 1, text = w.text, textureKit = w.kit or '', orderIndex = w.order or 0 } end,
        GetDoubleStatusBarWidgetVisualizationInfo = function(id) return STUB.board[id] end }
    GetBattlefieldInstanceRunTime = function() return STUB.runs end
    GetBattlefieldWinner = function() return STUB.won end
"""


def c92():
    """the score on the scroll of the battleground you are in, your side first, with how long it has gone on; both sides at the top of What Is Here, as the game says it; who wins at this rate, and about when; it counts on by itself; who has won; a picture's name or the order tells whose line it is; no score on a map of one you are not in, nor out of it"""
    g = Maps(field=1460, before=SCORE % "[7] = { text = 'Bases: 3  Resources: 1,340/2000', order = 2, kit = 'ffx-Horde' }, [8] = { text = 'Bases: 2  Resources: 600/2000', order = 1 }" + "STUB.runs = 750000")
    ns = g.ns
    g.frames(70)
    sides = lambda: re.sub(r"\|T\S*mark_(\w+):0\|t", r"\1", g.scroll()[1])
    assert sides() == "horde 1,340  ally 600  12 min", g.scroll()
    ns.HereToggle()
    g.frames(5)
    assert here(g)[:4] == [("The Score", "", None), ("Horde", "1,340 of 2,000", "horde"), ("Alliance", "600 of 2,000", "ally"), ("It has gone on for", here(g)[3][1], None)], here(g)
    # 10 points a second against 5
    h, a, t = 1340, 600, g.lua.eval("GetTime()")
    while g.lua.eval("GetTime()") - t < 40:
        g.lua.execute("STUB.board[7].text = 'Resources: %d/2000'; STUB.board[8].text = 'Resources: %d/2000'" % (1340 + 10 * int(g.lua.eval("GetTime()") - t), 600 + 5 * int(g.lua.eval("GetTime()") - t)))
        g.frames(10)
    g.frames(70)
    line = [l for l in here(g) if "wins" in l[0]]
    assert line and line[0][0] == "The Horde wins" and "in about" in line[0][1], here(g)
    assert "horde 1,7" in sides(), g.scroll()
    g.lua.execute("STUB.won = 0")
    g.frames(140)
    assert g.scroll()[1] == "The Horde has won", g.scroll()
    # flags: fewer points are not reckoned; bars; none of it out of there
    g.lua.execute("STUB.won = nil; STUB.board = { [3] = { type = 3, leftBarValue = 2, leftBarMax = 3, rightBarValue = 1, rightBarMax = 3 } }")
    g.frames(140)
    assert sides() == "horde 1  ally 2  12 min" and not [l for l in here(g) if "wins" in l[0]], (g.scroll(), here(g))
    g.enter()
    g.event("PLAYER_ENTERING_WORLD", False, False)
    g.frames(70)
    ns.FlatOpen(1460)
    g.frames(70)
    assert g.scroll()[1] == "Battleground, 10 a side", g.scroll()
    g.said()


def c93():
    """how long until a place that is being taken is held: from when it was seen to be assaulted, the globe open or not, counting down on the map and in What Is Here; the time one took is kept for the next; the game's own word goes first; none for one that was being taken when you came"""
    g = Maps(field=1460)
    ns = g.ns
    basin(g, Stables=2, Blacksmith=3)
    ns.HereToggle()
    g.frames(5)
    first = lambda what: [l[0] for l in here(g) if l[0].startswith(what)][0]
    assert first("Blacksmith") == "Blacksmith" and "Blacksmith" in g.words(), (here(g), g.words())
    now = lambda: g.lua.eval("GetTime()")
    # the first time here nobody knows how long: seen through, it is known
    basin(g, Stables=3)
    began = now()
    assert first("Stables") == "Stables"
    while now() - began < 41:
        g.frames(20)
    basin(g, Stables=4)
    took = g.ns.KeptFor("turns", 1460).secs
    assert 38 <= took <= 48, took
    # with the globe closed it is seen too
    ns.Toggle()
    g.frames(60)
    basin(g, Stables=1)
    ns.Toggle()
    g.frames(80)
    a = re.match(r"Stables 0:(\d\d)$", first("Stables"))
    assert a and int(a[1]) < took, here(g)
    assert [w for w in g.words() if re.match(r"Stables 0:\d\d$", w)], g.words()
    g.frames(80)
    b = re.match(r"Stables 0:(\d\d)$", first("Stables"))
    assert int(b[1]) < int(a[1]), (a[0], b[0])
    said = [m.what for m in ns.Marks.Shown().values() if m.name == "Stables"][0]
    assert re.match(r"The Alliance holds it in 0:\d\d$", said), said
    # as the game says it, where it does
    g.lua.execute("C_AreaPoiInfo.GetAreaPOISecondsLeft = function(id) return id == 711 and 125 or 0 end")
    g.frames(80)
    assert first("Stables") == "Stables 2:05", here(g)
    g.lua.execute("C_AreaPoiInfo.GetAreaPOISecondsLeft = nil")
    # given back before it turned: nothing is learned of that
    basin(g, Stables=4)
    assert g.ns.KeptFor("turns", 1460).secs == took and first("Stables") == "Stables"
    g.said()


def c94():
    """who has the flag, by name, on the map and at the top of What Is Here with which way: by the game's unit for it, by the buff on one of your group, by the chat's word; one of yours is walked to as they go; the other side's is out of sight unless the game shows it; dropped, taken home or left, it is over"""
    before = SCORE % "[7] = { text = '1/3', order = 2, state = 1 }, [8] = { text = '0/3', order = 1 }" + """
        C_UnitAuras = { GetUnitAuraBySpellID = function(unit, id) if unit == STUB.carrier and id == 23335 then return { spellId = id } end end }
        local side = UnitFactionGroup
        function UnitFactionGroup(unit) if unit == 'arena1' then return STUB.arena and STUB.arena[2] end return side(unit) end
        local name = UnitName
        function UnitName(unit) if unit == 'arena1' then return STUB.arena and STUB.arena[1] end return name(unit) end"""
    g = Maps(field=1460, before=before)
    ns = g.ns
    ns.HereToggle()
    flags = lambda: {m.name: m.what for m in ns.Marks.Shown().values() if m.source == "field"}

    def rows():
        g.frames(140)
        got = here(g)
        names = [l[0] for l in got]
        return [tuple(l) for l in got[names.index("Flags") + 1:]] if "Flags" in names else []
    assert not rows() and not flags()
    # the chat tells of the other side's
    g.event("CHAT_MSG_BG_SYSTEM_ALLIANCE", "The Horde Flag was picked up by Brann!", "Brann")
    assert rows() == [("Brann", "out of sight", "ally")], rows()
    # one of your own, by the buff: where they are, on the map and in words
    g.lua.execute("""STUB.group = { party1 = { name = 'Tessa', class = 'MAGE', className = 'Mage', x = 1600, y = 1450, map = 489 } }
        STUB.carrier = 'party1'
        local u, v = STUB.ToMap(1460, 1605, 1455)
        STUB.flags = { { 1460, u, v, 4411 } }""")
    g.event("GROUP_ROSTER_UPDATE")
    got = rows()
    assert [r[0] for r in got] == ["Brann", "Tessa"] and "yards" in got[1][1] and got[1][2] == "horde", got
    assert flags() == {"Tessa": "Carries the Alliance's flag"}, flags()
    [l for l in ns.HereState().lines.values() if l.text == "Tessa"][0].row.line.click()
    g.frames(5)
    assert ns.Walking().name == "Tessa" and ns.Walking().unit == "party1"
    ns.WalkStop()
    # dropped
    g.event("CHAT_MSG_BG_SYSTEM_HORDE", "The Horde Flag was dropped by Brann!", "Brann")       # (on the other side's channel)
    g.lua.execute("STUB.carrier = nil; STUB.flags = {}")
    assert not rows() and not flags(), (rows(), flags())
    # in another language: by the flag beside that side's score
    g.event("CHAT_MSG_BG_SYSTEM_ALLIANCE", "Brann hat die Flagge aufgenommen!", "Brann")
    assert not rows()
    g.lua.execute("STUB.board[8].state = 3")
    assert rows() == [("Brann", "out of sight", "ally")], rows()
    # by the game's own unit, and a flag it shows
    g.lua.execute("STUB.arena = { 'Varok', 'Alliance' }; local u, v = STUB.ToMap(1460, 1700, 1300); STUB.flags = { { 1460, u, v, 4411 } }")
    got = rows()
    assert got[0][0] == "Varok" and "yards" in got[0][1] and flags() == {"Varok": "Carries the Horde's flag"}, (got, flags())
    g.lua.execute("STUB.arena = nil; STUB.flags = {}")
    g.event("CHAT_MSG_BG_SYSTEM_ALLIANCE", "Brann captured the Horde flag!", "Brann")
    assert [r[0] for r in rows()] == ["|cffb8ad98Somebody of the Alliance|r"] or "Somebody of the Alliance" in rows()[0][0], rows()
    g.said()


def c95():
    """before you go in: a battleground's map from outside has what it is about, how many a side, from which level and yours where that is too low, whether you are signed up and for how long, the nearest battlemasters for it, one a city, and the places it had when you were last in; pressed, the globe goes to who signs you up; in it, none of that"""
    folk = [("Karus", "Warsong Gulch Battlemaster", "H", 1, 1627.0, -4376.0), ("Koma", "Warsong Gulch Battlemaster", "H", 1, 1631.0, -4380.0), ("Basin", "Arathi Basin Battlemaster", "H", 1, 1631.0, -4380.0),
            ("Kurden", "Warsong Gulch Battlemaster", "H", 0, 1600.0, 240.0)]
    rows = ", ".join("{ '%s', '%s', '%s', %d, %.1f, %.1f }" % r for r in folk)
    g = Maps(field=1460)
    ns = g.ns
    basin(g, Stables=2, Farm=4)
    ns.HereToggle()
    g.frames(5)
    assert here(g)[0][0] != "What It Is About", here(g)
    g.lua.execute("STUB.pois[1460] = nil")
    g.lua.execute(WORKS % rows)
    ns.Toggle(False)
    g.enter()
    g.event("PLAYER_ENTERING_WORLD", False, False)
    g.lua.execute("""STUB.level = 8; STUB.battle = { 'queued', 'Warsong Gulch' }
        function GetBattlefieldStatus(i) if i == 1 then return STUB.battle[1], STUB.battle[2] end return 'none' end
        function GetBattlefieldTimeWaited() return 120000 end
        function GetBattlefieldEstimatedWaitTime() return 300000 end""")
    ns.Toggle(True)
    ns.FlatOpen(1460)
    g.frames(400)
    got = here(g)
    words = [l[0] for l in got]
    assert words[:4] == ["What It Is About", "Bring home three flags", "Players", "From level"] and got[2][1] == "10 a side" and got[3][1] == "10, you are 8", got
    assert words[4:6] == ["Signing Up", "You are signed up"] and got[5][1] == "2 min", got
    assert words[6] == "Orgrimmar" and got[7][1] == "another continent", got
    assert "yards" in got[6][1], got
    assert "Farm" in words and "Stables" in words and "Nobody" not in " ".join(words), words
    g.lua.execute("STUB.battle[1] = 'confirm'")
    g.frames(80)
    assert here(g)[5][0] == "You can go in now", here(g)
    [l for l in ns.HereState().lines.values() if l.text == "Orgrimmar"][0].row.line.click()
    g.frames(120)
    assert not ns.FlatOn() or ns.FlatNow().ui != 1460
    g.said()
    # nobody known: how to find one
    g = Maps()
    g.ns.FlatOpen(1461 if g.ns.FlatDescribe(1461) else 1460)
    g.ns.HereToggle()
    g.frames(40)
    assert [l for l in here(g) if "A battlemaster, in a city" in l[0]], here(g)


def c96():
    """every map in one list, in Go To: those looked at last first, the houses with a name near you, the dungeons by level with the parts of those that have any, the raids, the cities with your side's first, the battlegrounds; a press opens it, a part too; by keys and a gamepad from Go To's menu; kept for the next time"""
    g = Maps(inside=INN)
    ns = g.ns
    ns.HereShow(None)
    ns.AllMaps()
    g.frames(5)
    everything = lambda: list(ns.HereState().all.values())
    words = lambda: [l.text for l in everything()]
    heads = lambda: [l.text for l in everything() if l.head]
    assert ns.HereState().title == "All Maps", ns.HereState().title
    assert [h for h in heads() if h not in ("Looked At Last", "Near You")][:4] == ["Dungeons", "Raids", "Cities", "Battlegrounds"], heads()
    bare = lambda w: re.sub(r"\|c\w{8}|\|r", "", w)
    all_ = [bare(w) for w in words()]
    dungeons = all_[all_.index("Dungeons") + 1:all_.index("Raids")]
    assert dungeons[0].startswith("Ragefire Chasm") and any(w.startswith("Library") for w in dungeons), dungeons
    i = [n for n, w in enumerate(dungeons) if w.startswith("Scarlet Monastery")][0]
    assert dungeons[i + 1].startswith(("Graveyard", "Library", "Armory", "Cathedral")), dungeons[i:i + 5]
    # a part opens at that part
    [l for l in everything() if bare(l.text).startswith("Library")][0].click()
    g.frames(20)
    assert ns.FlatNow().part.name == "Library" and not ns.HereShowing(), ns.FlatNow().name
    ns.InsideOpen(36)
    g.frames(5)
    ns.FlatOpen(1454)
    g.frames(5)
    # looked at last: without the one that is up
    ns.AllMaps()
    g.frames(5)
    all_ = [bare(w) for w in words()]
    last = all_[1:all_.index("Dungeons") if "Near You" not in all_ else all_.index("Near You")]
    assert all_[0] == "Looked At Last" and last[0].startswith("Deadmines") and last[1].startswith("Scarlet Monastery") and not any("Orgrimmar" in w for w in last), last
    n = len(last)
    [l for l in everything() if l.text == last[0] or bare(l.text) == last[0]][0].click()
    g.frames(5)
    assert ns.FlatNow().inside.id == 36
    # by keys and a gamepad: from Go To
    ns.HereShow(None)
    g.pad("PADDDOWN")
    ns.GlobeKey("goto")
    g.frames(3)
    [l for l in ns.HereState().all.values() if l.text == "All Maps"][0].click()
    g.frames(5)
    assert ns.HereState().title == "All Maps", ns.HereState().title
    for _ in range(12):
        g.pad("PADDDOWN")
        g.frames(2)
    line = ns.HereLine()
    assert line and line.click, line
    g.said()


def c97():
    """what the marks mean, on the map that is up: every sign in the picture as it is drawn, in words, with how many; a press rings them, pressed again no longer; the arrows at the edge and the names with a question mark too; it goes with the map; every picture of ours a mark has is said"""
    g = Maps(field=1460)
    ns = g.ns
    basin(g, Stables=2, Blacksmith=3, Farm=4, Watch=4)
    ns.MarksMean()
    g.frames(5)
    lines = lambda: {l.text: (l.icon, l.far) for l in ns.HereState().all.values()}
    got = lines()
    assert got["Held by the Alliance"] == ("ally", "") and got["Held by the Horde"] == ("horde", "2") and got["The Horde is taking it"] == ("hordetake", ""), got
    press = lambda what: [l for l in ns.HereState().all.values() if l.text == what][0].click()
    rings = lambda: [m for m in ns.Marks.State().marks.values() if m.source == "signs"]
    press("Held by the Horde")
    g.frames(5)
    assert len(rings()) == 2, len(rings())
    press("Held by the Horde")
    g.frames(5)
    assert not rings()
    # another map: what that has; a dungeon with its bosses, the land with its names and arrows
    press("Held by the Horde")
    ns.InsideOpen(36)
    g.frames(90)
    got = lines()
    assert "Held by the Horde" not in got and not rings() and ("A boss" in got or "A way in or out" in got or "A room" in got), got
    ns.FlatClose()
    g.enter()
    g.event("PLAYER_ENTERING_WORLD", False, False)
    g.go(-9600.0, 200.0, 600 * 5, 0)
    g.frames(120)
    got = lines()
    assert "The next zone that way" in got and got["The next zone that way"][0] == "point", got
    ns.HereShow(None)
    g.frames(5)
    # nothing goes without words: every picture of ours that a mark can have
    import glob, os
    here_ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "addons", "PatchwerkForever_Thread_Globe")
    signs = open(os.path.join(here_, "Signs.lua"), encoding="utf-8").read()
    ours = {os.path.basename(p)[5:-4] for p in glob.glob(os.path.join(here_, "Media", "mark_*.tga"))}
    words = set(re.findall(r"\b(\w+) = '", signs[signs.index("local PICTURE"):signs.index("local SPECIAL")]))
    assert ours - words == {"ring", "next", "point", "done", "sun", "moon", "star", "cloud", "clock"}, ours - words
    g.said()


def c98():
    """by any hands: every new map and list of these fifty cycles by a gamepad, by keys and by one mouse button, each with its presses counted"""
    folk = "{ 'Karus', 'Banker', 'H', 1, 1627.0, -4376.0 }, { 'Wabang', 'Auctioneer', 'H', 1, 1687.0, -4464.0 }"
    counted = {}
    for hands in ("gamepad", "keys", "one button"):
        g = Maps()
        ns = g.ns
        g.lua.execute(WORKS % folk)
        g.lua.execute("function IsUsingGamepad() return %s end" % ("true" if hands == "gamepad" else "false"))
        n = [0]

        def press(button, key):
            n[0] += 1
            if hands == "gamepad":
                g.pad(button)
            else:
                name = {"menu": "SPACE", "down": "DOWN", "up": "UP", "fit": "ENTER", "back": "BACKSPACE", "pagedown": "PAGEDOWN", "here": "H"}[key]
                g.key(name, ctrl=name == "H")

        def lines():
            return [l for l in ns.HereState().all.values()] if ns.HereState().shown else []

        def go(words):
            """to the line with these words, and pressed"""
            if hands == "one button":
                n[0] += 1
                if ns.HereState().shown and [l for l in lines() if words in l.text and l.click]:
                    [l for l in lines() if words in l.text and l.click][0].click()
                else:
                    pick(g, words)
                g.frames(6)
                return
            for _ in range(80):
                line = ns.HereLine()
                if line and words in line.text and line.click:
                    return press("PAD1", "fit")
                # (a page on, as one does who sees that it is not among those shown)
                rows = [l for l in ns.HereState().lines.values() if words in l.text] if line else []
                if line and not rows and ns.HerePages():
                    press("PADRSHOULDER", "pagedown")
                    if ns.HereLine() is not None and ns.HereLine().text != line.text:
                        continue
                if rows:
                    texts = [l.text for l in ns.HereState().all.values()]
                    where = [i for i, t in enumerate(texts) if words in t][0]
                    if where < texts.index(line.text):
                        press("PADDUP", "up")
                        continue
                press("PADDDOWN" if line else "PADDRIGHT" if ns.HereUp() else "PADDDOWN", "down" if line else "here" if ns.HereUp() else "down")
            raise AssertionError((hands, words, "is not reached", [l.text for l in lines()]))

        def menu(*words):
            if hands == "one button":
                n[0] += 1
                g.stub.menu = None
                (ns.GoToMenu if words[0] == "Go To" else ns.GlobeTools)(ns.G.Frames()[0])
                g.frames(3)
                words = words[1:]
            else:
                press("PADDDOWN", "menu")
            for w in words:
                go(w)

        def back():
            if hands == "one button":
                n[0] += 1
                ns.GlobeKey("back")          # (the knob at the foot does the same)
                g.frames(6)
            else:
                press("PAD2", "back")

        def did(what, most):
            counted.setdefault(what, {})[hands] = n[0]
            assert n[0] <= most, (hands, what, n[0], "presses")
            n[0] = 0

        if hands == "keys":
            g.key("LEFT")               # (space and enter are the globe's once keys are used)
        menu("Go To", "All Maps")
        assert ns.HereState().title == "All Maps", (hands, ns.HereState().title)
        go("Deadmines")
        assert ns.FlatNow().inside.id == 36
        did("a dungeon's map", 16)
        ns.HereToggle(True)
        g.frames(6)
        n[0] = 1
        go("Way in")
        did("the way in, shown on it", 4)
        ns.HereToggle(True)
        ns.HereShow(None)
        g.frames(6)
        n[0] = 0
        menu("Tools", "What The Marks Mean")
        go("way in or out")
        assert [m for m in ns.Marks.State().marks.values() if m.source == "signs"]
        did("what its marks mean", 18)
        back()
        back()
        g.frames(60)
        for _ in range(3):
            if ns.FlatOn():
                back()
                g.frames(30)
        assert not ns.FlatOn(), hands
        did("back to the globe", 4)
        menu("Go To", "All Maps")
        go("Orgrimmar")
        g.frames(300)
        did("a city's map", 25)
        g.said()


OPS = r"""
function STUB.Ops(run)
    local n = 0
    debug.sethook(function() n = n + 1 end, '', 100)
    run()
    debug.sethook()
    return n / 10                     -- thousands of the machine's steps
end
"""


def c99():
    """quick: what each kind of map costs a frame, standing still and dragged, has a limit; over a city the world's ways and marks are not worked out anew at every drawing, and all that is in the picture is where it was"""
    for words, how, ui, still, moved in (
            ("a dungeon", dict(dungeon=36), None, 16, 80), ("the largest dungeon", dict(dungeon=230), None, 16, 110), ("a city", dict(city=1454), 1454, 18, 120),
            ("a city from above", dict(city=1454, style="minimap"), 1454, 18, 200), ("a battleground", dict(field=1460), None, 16, 80)):
        g = Maps(**how)
        g.lua.execute(OPS)
        if ui:
            g.ns.FlatOpen(ui)
        assert g.ns.FlatOn(), words
        g.frames(120)
        got = g.stub.Ops(lambda: g.frames(100)) / 100
        assert got < still, (words, "still", got)

        def drag():
            for i in range(40):
                g.ns.GlobeKey("left" if i % 20 < 10 else "right")
                g.frames(3)
        got = g.stub.Ops(drag) / 120
        assert got < moved, (words, "dragged", got)
        # each mark of the world's stands where its place is
        for m in g.ns.Marks.Shown().values():
            if not m.on:
                x, y, on = g.ns.FlatProject(m.p)
                assert on and abs(x - m.sx) < 1e-6 and abs(y + (m.dy or 0) - m.sy) < 1e-6, (words, m.name)
        g.said()


def c100():
    """the run as one: what was asked at its start, asked of every kind of map as it opens: what it is and for whom, how large, which way is north, what is here, what the marks mean, closer and moved about, back to the globe; a city says what it is on the globe too"""
    for words, how, ui, line in (("a dungeon", dict(dungeon=36), None, "levels"), ("a building", dict(inside=(0, -9462.0, 16.0, "Lion's Pride Inn")), None, "In "),
                                 ("a city", dict(city=1454), 1454, "City of the Horde"), ("a battleground", dict(field=1460), None, "")):
        g = Maps(**how)
        ns = g.ns
        if ui:
            ns.FlatOpen(ui)
        if words == "a building":
            ns.InsideShow(0, None)
        g.frames(60)
        assert ns.FlatOn(), words
        name, more, here_ = g.scroll()
        assert name and more and line in more and here_, (words, name, more, here_)
        c = ns.ChartState()
        assert c.bar and c.bar.yards > 0 and "on foot" in c.bar.text, (words, "no scale")
        if not ns.HereUp():
            ns.HereToggle()
        g.frames(5)
        assert ns.HereState().shown and ns.HereState().count > 0, (words, "nothing is here")
        ns.MarksMean()
        g.frames(5)
        assert ns.HereState().title == "What The Marks Mean" and ns.HereState().count > 0, words
        ns.HereShow(None)
        at = lambda: g.lua.eval("function(ns) local a, b = ns.FlatGround(0.5, 0.5) return { a or 0, b or 0 } end")(ns)
        k = ns.FlatYard()
        for _ in range(3):
            ns.GlobeKey("in")
            g.frames(8)
            ns.GlobeKey("in", False)
        g.frames(60)
        assert ns.FlatYard() > k * 1.2, (words, "no closer", k, ns.FlatYard())
        ns.FlatClose()
        g.frames(60)
        assert not ns.FlatOn(), words
        g.said()
    # what is stepped to stays lit as the list goes round it, and the panel gets no narrower
    g = Maps(field=1460)
    ns = g.ns
    basin(g, Stables=2, Blacksmith=3, Farm=4)
    ns.HereToggle(True)
    g.frames(20)
    while not ns.HereLine().text.startswith("Farm"):
        ns.HereStep(1)
    wide = ns.HereState().panel.GetWidth(ns.HereState().panel)
    basin(g, Blacksmith=2, Stables=4, Farm=0)
    g.walk(1350.0, 1450.0, 200)
    assert ns.HereLine().text.startswith("Farm"), ns.HereLine().text
    assert ns.HereState().panel.GetWidth(ns.HereState().panel) >= wide - 0.5
    # from house to house, each is among the maps looked at last
    g = Maps(inside=(0, -9462.0, 16.0, "Lion's Pride Inn"))
    ns = g.ns
    ns.InsideShow(0, None)
    g.frames(30)
    first = len(list(ns.Kept().atlas.values()))
    houses = g.lua.eval("""function(ns)
        local mp, out, d = ns.InsideMapOf(0), {}, ns.FlatNow()
        for i, one in ipairs(mp.list) do if i ~= d.index and one.reach < 60 and (one.mn + 9462) ^ 2 + (one.mw - 16) ^ 2 < 400 ^ 2 then out[#out + 1] = i end end
        return out end""")(ns)
    assert ns.InsideHouse(houses[1]), 'not next door'
    g.frames(30)
    assert len(list(ns.Kept().atlas.values())) == first + 1, [(o.kind, o.name, o.index) for o in ns.Kept().atlas.values()]
    # (a city from the globe: whose it is, where a zone has its levels)
    g = Maps()
    g.go(1677.6, -4315.7, 600 * 40, 1)
    g.frames(90)
    assert g.scroll()[0] == "Orgrimmar" and g.scroll()[1].startswith("City of the Horde"), g.scroll()
    g.said()


def main(only=()):
    globe_hands.main(only, "globe_maps", "its maps")


if __name__ == "__main__":
    main(sys.argv[1:])
