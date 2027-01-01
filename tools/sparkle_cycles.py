"""The checks of Sparkle (Thread)'s cycles (SPARKLE-CYCLES.md): one a cycle, each in a game of its own.

    python sparkle_cycles.py            all of them
    python sparkle_cycles.py 3 17       only those

Each would fail without its cycle. They run on the stand-in for the game (wowstub.lua, with what
lua_sparkle.py adds and what is added here). What they prove: the code runs, and does the right thing
with the stand-in's answers. What they cannot: how it looks, or that the game answers so.
"""
import os
import sys
import time
import traceback

import lua_sparkle as base
from lua_sparkle import ADDONS, BASE, HERE, SPARKLE, LuaRuntime, toc_files

# what this run asks of the game, besides: pictures that remember their place, size and light
MORE = r"""
date, time = os.date, function() return 1800000000 + math.floor(STUB.time) end
local Create = CreateFrame
function CreateFrame(...)
    local frame = Create(...)
    local Make = frame.CreateTexture
    function frame:CreateTexture(...)
        local tex = Make(self, ...)
        local Size, Alpha, Turn = tex.SetSize, tex.SetAlpha, tex.SetRotation
        function tex:SetSize(w, h) Size(self, w, h) self.w, self.h = w, h end
        function tex:SetAlpha(a) Alpha(self, a) self.alpha = a end
        local File, Coord = tex.SetTexture, tex.SetTexCoord
        function tex:SetTexture(path, ...) File(self, path, ...) self.path = path end
        function tex:SetTexCoord(...) if Coord then Coord(self, ...) end self.coord = { ... } end
        function tex:SetAllPoints() end
        function tex:GetAlpha() return self.alpha or 1 end
        function tex:SetPoint(p, to, rel, x, y) self.at = { p, to, rel, x, y } end
        function tex:SetRotation(a) Turn(self, a) self.turn = a end
        return tex
    end
    if frame.kind == 'EditBox' or frame.kind == 'Button' then
        function frame:SetText(text) assert(type(text) == 'string') self.text = text end
        for _, fn in ipairs({ 'HighlightText', 'SetFocus', 'SetFontObject' }) do frame[fn] = frame[fn] or function() end end
    end
    local Font = frame.CreateFontString
    function frame:CreateFontString(...)
        local fs = Font(self, ...)
        local At = fs.SetPoint
        function fs:SetPoint(p, to, rel, x, y) At(self, p, to, rel, x, y) self.y = y end
        function fs:GetStringWidth() return #(self.text or '') * (self.size or 12) * 0.5 end
        return fs
    end
    return frame
end
STUB.bag, STUB.free = { [2901] = 1, [7005] = 1 }, 20      -- (a mining pick and a skinning knife)
C_Item.GetItemCount = function(id) return STUB.bag[id] or 0 end
C_Container = { GetContainerNumFreeSlots = function(bag) return bag == 0 and STUB.free or 0, 0 end, GetContainerNumSlots = function(bag) return bag == 0 and 20 or 0 end }
function UnitLevel(unit) if unit == 'player' then return STUB.level or 20 end return STUB.soft and STUB.soft.level or 5 end
function UnitCastingInfo(unit)
    local c = unit == 'player' and STUB.cast
    if not c then return nil end
    return c.name, c.name, 136245, c.start, c.ends, false, 'cast', false, c.id
end
function GetWeaponEnchantInfo() local l = STUB.lure if not l then return false end return true, l, 0, 263 end
function GetFramerate() return STUB.fps or 60 end
function GetLocale() return STUB.locale or 'enUS' end
local Guid = UnitGUID
function UnitGUID(unit) if unit == 'player' then return 'Player-1-1' end return Guid(unit) end
STUB.spoken = {}
C_VoiceChat = { GetTtsVoices = function() return { { voiceID = 0, name = 'Voice' } } end,
    SpeakText = function(voice, text, rate, volume, overlap) assert(type(voice) == 'number' and type(text) == 'string' and type(rate) == 'number' and type(volume) == 'number') STUB.spoken[#STUB.spoken + 1] = text end }
C_DateAndTime = C_DateAndTime or {}
C_DateAndTime.IsDayTime = function() return STUB.night ~= true end
function GetRealZoneText() return STUB.zone or 'The Barrens' end
"""
HERBS = "Cursor_Crosshair_GatherHerbs_64"
MINE = "Cursor_Crosshair_Mine_64"


class Game:
    """Sparkle on its base in a game of its own, logged in."""

    def __init__(self, settings=None, before=None, login=True, saved=None):
        lua = self.lua = LuaRuntime(unpack_returned_tuples=True)
        lua.execute(open(os.path.join(HERE, "wowstub.lua"), encoding="utf-8").read())
        lua.execute(base.MORE)
        lua.execute(MORE)
        lua.execute("""
            function print(...)
                local out = {}
                for i = 1, select('#', ...) do out[#out + 1] = tostring((select(i, ...))) end
                STUB.messages[#STUB.messages + 1] = table.concat(out, ' ')
            end
            tinsert = table.insert
        """)
        self.G, self.stub = lua.globals(), lua.globals().STUB
        meta = {}
        for addon in (BASE, SPARKLE):
            meta[addon] = {}
            for line in open(os.path.join(ADDONS, addon, addon + ".toc"), encoding="utf-8"):
                if line.startswith("## ") and ":" in line:
                    key, value = line[3:].split(":", 1)
                    meta[addon][key.strip()] = value.strip()
        self.G.C_AddOns.GetAddOnMetadata = lambda name, field: meta.get(name, {}).get(field)
        if before:
            lua.execute(before)
        if settings or saved:
            db = lua.eval(saved) if saved else lua.table()
            if settings:
                db.settings = lua.table_from(settings)
            self.G.PatchwerkForever_Thread_SparkleDB = db
        load = lua.eval("function(code, name, addon, ns) return assert(loadstring(code, name))(addon, ns) end")
        self.tables = {}
        for addon in (BASE, SPARKLE):
            self.tables[addon] = lua.table()
            for path in toc_files(os.path.join(ADDONS, addon), addon):
                load(open(path, encoding="utf-8").read(), "@" + addon + "/" + os.path.basename(path), addon, self.tables[addon])
            self.stub.Fire("ADDON_LOADED", addon)
        self.ns = self.tables[SPARKLE]
        assert self.ns.linked
        self.said = 0
        self.plate = self.G.CreateFrame("Frame")
        self.plate.cx, self.plate.cy = 500, 300
        if login:
            self.stub.Fire("PLAYER_LOGIN")
            self.stub.Fire("PLAYER_ENTERING_WORLD", True, False)
            self.chat()

    def chat(self):
        new = list(self.stub.messages.values())[self.said:]
        self.said += len(new)
        wrong = [t for t in new if "a problem in" in t.lower()]
        assert not wrong, wrong
        return " / ".join(new).replace("|cffffe680", "").replace("|r", "")

    def slash(self, text):
        self.chat()
        self.G.SlashCmdList.PATCHWERKFOREVER_SPARKLE(text)
        return self.chat()

    def point(self, name=None, entry=1617, cursor=HERBS, kind="GameObject", serial="0", **more):
        """The game points at this (nothing without a name)."""
        if name:
            guid = "%s-0-1-1-1-%d-%s" % (kind, entry, serial)
            soft = {"name": name, "guid": guid, "cursor": cursor, "plate": self.plate}
            soft.update(more)
            if isinstance(soft.get("tips"), list):
                soft["tips"] = self.lua.table_from([self.lua.table_from(t) for t in soft["tips"]])
            self.stub.soft = self.lua.table_from(soft)
        else:
            self.stub.soft = None
        self.stub.Fire("PLAYER_SOFT_INTERACT_CHANGED", "old", name and self.stub.soft.guid or "")
        return self.mark()

    def corpse(self, name="Mottled Boar", entry=3098, **more):
        return self.point(name, entry, None, "Creature", dead=True, **more)

    def mark(self):
        m = self.ns.SparkleMark()
        return m if m and m.shown else None

    def words(self):
        """The name and the line under it, as shown."""
        m = self.mark()
        if not m:
            return None, None
        return (m.name.text if m.name.shown else None), (m.detail.text if m.detail.shown else None)

    def run(self, seconds, step=0.05):
        for _ in range(int(seconds / step + 0.5)):
            self.stub.time += step
            self.lua.execute("for _, f in ipairs(STUB.frames) do if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, %f) end end" % step)
        self.chat()

    def afters(self):
        self.stub.RunAfters()

    def skills(self, **ranks):
        """Professions by rank: herb=75, ore=20, skin=5."""
        line = {"herb": 182, "ore": 186, "skin": 393, "fish": 356}
        self.stub.profs = self.lua.table_from([line[k] for k in ranks])
        self.G.GetProfessionInfo = self.lua.eval("function(r) return function(i) local one = r[i] return one[3], 136246, one[1], 300, 2, 0, one[2], 0 end end")(
            self.lua.table_from([self.lua.table_from([v, line[k], k.capitalize() + " craft"]) for k, v in ranks.items()]))
        self.lua.execute("function GetProfessions() local p = STUB.profs return p[1] and 1 or nil, p[2] and 2 or nil, nil, p[3] and 3 or nil, nil end")
        self.stub.Fire("SKILL_LINES_CHANGED")

    def drawn(self, effect, seconds=12, step=0.05):
        """An effect on an herb, moment by moment: [{ piece: (x, y, w, h, alpha, turn) }], sizes in shares of the mark's."""
        self.ns.Set("look.herb.effect", effect)
        m = self.point("Peacebloom", 1618)
        out, s = [], m.look.size
        for file in {p.path.split("\\")[-1] for p in m.parts.values()}:
            assert os.path.exists(os.path.join(ADDONS, SPARKLE, "Media", file + ".tga")), file
        for _ in range(int(seconds / step)):
            self.run(step, step)
            now = {}
            for key, p in m.parts.items():
                at = list(p.at.values()) if p.at else ["CENTER", None, None, 0, 0]
                now[key] = ((at[3] or 0) / s, (at[4] or 0) / s, p.w / s, p.h / s, p.alpha or 0, p.turn or 0)
                assert abs(now[key][0]) < 0.9 and abs(now[key][1]) < 0.9 and 0 < p.w < 2.6 * s and 0 < p.h < 2.6 * s, (effect, key, now[key])
            out.append(now)
        return out[10:]

    def gather(self, name, ends="SUCCEEDED", seconds=0):
        """Gathers the thing pointed at: the cast is sent, runs, and ends so."""
        self.stub.cast = self.lua.table_from({"name": "Gathering", "start": self.stub.time * 1000, "ends": (self.stub.time + 3) * 1000, "id": "c"})
        self.stub.Fire("UNIT_SPELLCAST_SENT", "player", name)
        self.stub.Fire("UNIT_SPELLCAST_START", "player")
        self.run(seconds)
        self.stub.cast = None
        self.stub.Fire("UNIT_SPELLCAST_" + ends, "player")

    def cast(self, catch=None, seconds=12):
        """One cast of the line; what is caught: a list of { icon, name, n }."""
        self.stub.Fire("UNIT_SPELLCAST_CHANNEL_START", "player", None, 7620)
        self.stub.time += seconds
        self.stub.Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", None, 7620)
        if catch is not None:
            self.stub.loot = self.lua.table_from([self.lua.table_from(c) for c in catch])
            self.stub.fished = True
            for event in ("LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED"):
                self.stub.Fire(event)
            self.stub.fished = False

    def press(self, name):
        found = [b for b in self.stub.buttons.values() if b.name == name]
        assert found, "no button " + name
        found[0].click()
        return self.chat()

    def setting(self, key):
        found = [d for d in self.ns.settings.values() if d.key == key]
        assert found, "no setting " + key
        return found[0]


# ---------------------------------------------------------------- the cycles


def c1():
    """a thing is known by its number: in German, with a cursor that says nothing; a number not in the table is learned from the cursor; a quest's herb is the quest's"""
    g = Game()
    g.point("Silberblatt", 1617, "Cursor_Point")
    assert g.mark().kind == "herb", g.mark() and g.mark().kind
    g.point("Zinnader", 1732, None)
    assert g.mark().kind == "ore"
    g.point("Sternsilberader", 999001, None)
    assert g.mark().kind == "other"
    g.point("Sternsilberader", 999001, MINE)
    assert g.mark().kind == "ore"
    g.point()
    g.point("Sternsilberader", 999001, None)
    assert g.mark().kind == "ore" and g.G.PatchwerkForever_Thread_SparkleDB.things[999001] == "ore"
    g.point("Silberblatt", 1617, "Cursor_Quest_64")
    assert g.mark().kind == "quest"


def c2():
    """the skill a thing asks for under its name, in the color your skill gives it; nothing for a thing without one; switched off, no line"""
    g = Game()
    g.point("Tin Vein", 1732, MINE)
    assert g.words() == ("Tin Vein", "|cffff6a5cMining 65|r"), g.words()
    for rank, want in ((40, "|cffff6a5cOre craft 65 (you have 40)|r"), (65, "|cffff9a4dOre craft 65|r"), (100, "|cffffe14dOre craft 65|r"), (130, "|cff6fd06fOre craft 65|r"), (200, "|cffb4aea4Ore craft 65|r")):
        g.skills(ore=rank)
        assert g.words()[1] == want, (rank, g.words())
    g.ns.Set("nameDetail", "need")
    assert g.words() == ("Tin Vein", None)
    g.skills(ore=40)
    assert "you have 40" in g.words()[1]
    g.ns.Set("nameDetail", "off")
    assert g.words()[1] is None
    g.ns.Set("nameDetail", "all")
    g.point("Battered Chest", 2843, "Cursor_LootAll")
    assert g.words() == ("Battered Chest", None)


def c3():
    """too little skill is dimmed or hidden as no profession is, and status says what it needs; enough skill, or a skill not known, shows"""
    g = Game({"sparkleCannot": "hide"})
    g.skills(ore=40)
    assert g.point("Tin Vein", 1732, MINE) is None
    assert "it needs Ore craft 65, you have 40, and Herbs And Ore I Cannot Gather is set to Hide" in g.slash("status")
    g.ns.Set("sparkleCannot", "dim")
    g.run(1)
    assert abs(g.mark().dim - 0.3) < 1e-6
    g.skills(ore=65)
    assert g.mark().dim == 1
    g.ns.Set("sparkleCannot", "hide")
    assert g.mark() and g.point("Starsilver Vein", 999001, MINE)
    assert g.point("Peacebloom", 1618) is None and "does not have Herbalism" in g.slash("status")


def c4():
    """a red line of the tooltip is believed before the table, and told in the game's words; not the name's own line, not a white one, not a secret"""
    g = Game({"sparkleCannot": "dim"})
    g.skills(ore=300)
    red = {"r": 1, "g": 0.13, "b": 0.13}
    tip = lambda *lines: [{"leftText": t, "leftColor": g.lua.table_from(c)} for t, c in lines]
    g.point("Tin Vein", 1732, MINE, tips=tip(("Tin Vein", red), ("Requires Mining (310)", red)))
    assert g.words()[1] == "|cffff6a5cRequires Mining (310)|r", g.words()
    assert abs(g.mark().dim - 0.3) < 1e-6 and 'the game says "Requires Mining (310)"' in g.slash("status")
    g.point("Tin Vein", 1732, MINE, tips=tip(("Tin Vein", red), ("Mining", {"r": 1, "g": 1, "b": 1})))
    assert "Ore craft 65" in g.words()[1] and g.mark().dim == 1
    g.point("Battered Chest", 2843, "Cursor_LootAll", tips=tip(("Battered Chest", red), ("Requires Key", red)))
    assert g.words()[1] == "|cffff6a5cRequires Key|r"
    g.lua.execute("C_TooltipInfo.GetUnit = function() return STUB.SECRET end")
    g.point("Tin Vein", 1732, MINE)
    assert "Ore craft 65" in g.words()[1]


def c5():
    """a corpse to skin says the Skinning its level asks for, red where you have less; a level the game keeps (-1, or secret) says nothing"""
    g = Game()
    g.skills(skin=60)
    for level, want in ((8, "Skin craft 1"), (15, "Skin craft 50"), (20, "Skin craft 100 (you have 60)"), (40, "Skin craft 200 (you have 60)")):
        g.corpse(skin=True, level=level)
        assert g.mark().kind == "skin" and want + "|r" in g.words()[1], (level, g.words())
    assert "ffff6a5c" in g.words()[1]
    g.corpse(skin=True, level=-1)
    assert g.words()[1] is None
    g.corpse(skin=True, level=g.stub.SECRET)
    assert g.words()[1] is None


def c6():
    """no mining pick in the bags is said on a vein, for a miner only; gathering without one shows another does, and it is not said again"""
    g = Game()
    g.stub.bag[2901], g.stub.bag[7005] = None, None
    g.point("Copper Vein", 1731, MINE)
    assert "No Mining Pick" not in g.words()[1]
    g.skills(ore=10, skin=10)
    assert "No Mining Pick" in g.words()[1], g.words()
    g.stub.bag[2901] = 1
    g.stub.Fire("PLAYER_SOFT_INTERACT_CHANGED")
    assert "No Mining Pick" not in g.words()[1]
    g.stub.bag[2901] = None
    g.corpse(skin=True, level=5)
    assert "No Skinning Knife" in g.words()[1]
    g.point("Copper Vein", 1731, MINE)
    g.stub.Fire("UNIT_SPELLCAST_SENT", "player", "Copper Vein")
    g.stub.Fire("UNIT_SPELLCAST_SUCCEEDED", "player")
    assert "No Mining Pick" not in g.words()[1] and g.G.PatchwerkForever_Thread_SparkleDB.toolless.ore
    g.corpse(skin=True, level=5)
    assert "No Skinning Knife" in g.words()[1]


def c7():
    """a locked chest says so, once, by the tooltip's word or the lockpicking cursor; a rogue is told it can be picked"""
    g = Game()
    red = {"r": 1, "g": 0.13, "b": 0.13}
    tips = [{"leftText": "Battered Footlocker"}, {"leftText": "Locked", "leftColor": g.lua.table_from(red)}]
    g.point("Battered Footlocker", 179486, "Cursor_LootAll", tips=tips)
    assert g.words()[1] == "|cffff6a5cLocked|r", g.words()
    g.point("Battered Footlocker", 179486, "Cursor_PickLock_64")
    assert g.words()[1] == "|cffff6a5cLocked|r"
    g.lua.execute("function IsPlayerSpell(id) return id == 1804 end")
    g.point("Battered Footlocker", 179486, "Cursor_PickLock_64")
    assert g.words()[1] == "|cffffe14dLocked: you can pick it|r"
    g.point("Battered Chest", 2843, "Cursor_LootAll")
    assert g.words()[1] is None


def c8():
    """a quest object and a quest corpse say what they count toward, from the tooltip or the quest log, green when it is enough; other things do not"""
    g = Game()
    g.point("Milly's Harvest", 161557, "Cursor_Quest_64", tips=[{"leftText": "Milly's Harvest"}, {"leftText": "Milly's Harvest"}, {"leftText": " - Milly's Harvest: 3/8"}])
    assert g.words()[1] == "|cffffe14dMilly's Harvest: 3/8|r", g.words()
    g.corpse("Kobold Worker", 257, loot=True, related=True, tips=[{"leftText": "Kobold Worker"}, {"leftText": "- Large Candle: 8/8"}])
    assert g.mark().kind == "questcorpse" and g.words()[1] == "|cff6fd06fLarge Candle: 8/8|r", g.words()
    g.lua.execute("""
        C_QuestLog.GetNumQuestLogEntries = function() return 2 end
        C_QuestLog.GetInfo = function(i) return i == 1 and { isHeader = true } or { questID = 5 } end
        C_QuestLog.GetQuestObjectives = function() return { { text = 'Wolf slain: 1/4' }, { text = "Milly's Harvest: 2/8", finished = false } } end
    """)
    g.point("Milly's Harvest", 161557, "Cursor_Quest_64")
    assert "2/8" in g.words()[1]
    g.point("Battered Chest", 2843, "Cursor_LootAll")
    assert g.words()[1] is None


def c9():
    """the bobber is a kind of its own, with a look of its own, in any language; it can be turned off; ten previews fit on the screen"""
    g = Game()
    g.point("Schwimmer", 35591, "Cursor_Interact_64")
    m = g.mark()
    assert m.kind == "bobber" and m.look.effect == "ripple" and m.look.size == 90
    g.ns.Set("look.bobber.show", False)
    assert g.mark() is None and "Show is off for Fishing Bobber" in g.slash("status")
    g.ns.Set("look.bobber.show", True)
    g.press("Preview All Types")
    xs = [f.px for f in g.stub.frames.values() if f.px and f.py == 160]
    assert len(xs) == 10 and max(xs) - min(xs) < g.G.UIParent.width, xs


def c10():
    """/sparkle status says what the second line knows, also with the line off; debug says the number"""
    g = Game({"nameDetail": "off"})
    g.stub.bag[2901] = None
    g.skills(ore=40)
    g.point("Tin Vein", 1732, MINE)
    said = g.slash("status")
    assert "Tin Vein (Ore): sparkling." in said and "Ore craft 65 (you have 40); No Mining Pick." in said, said
    assert "(number 1732)" in g.slash("debug")
    g.point("Battered Chest", 2843, "Cursor_LootAll")
    assert g.slash("status").endswith("Battered Chest (Chest): sparkling."), g.slash("status")


def c11():
    """Name Backdrop: a dark patch as wide as the wider line, coming in with the name; none when off or without a name"""
    g = Game()
    m = g.point("Tin Vein", 1732, MINE)
    assert not m.shade.shown
    g.ns.Set("nameShade", True)
    g.run(1)
    assert m.shade.shown and m.shade.w > m.name.GetStringWidth(m.name) and m.shade.w > m.detail.GetStringWidth(m.detail) and m.shade.alpha == 0.75
    assert tuple(m.shade.colour.values()) == (0, 0, 0) and m.shade.blend == "BLEND"
    g.ns.Set("sparkleName", False)
    assert not m.shade.shown


def c12():
    """a name over 32 letters is cut with dots, by letters and not by bytes; one of 32 is whole"""
    g = Game()
    g.point("A" * 32, 9, "Cursor_LootAll")
    assert g.words()[0] == "A" * 32
    g.point("Sar'theris Striker Fishing Location Of The North", 9, "Cursor_LootAll")
    assert g.words()[0] == "Sar'theris Striker Fishing Locat...", g.words()
    g.lua.execute("LONGNAME = ('\\195\\132'):rep(40)")
    m = g.point(g.G.LONGNAME, 9, "Cursor_LootAll")
    assert g.lua.eval("function(s) return #s end")(m.name.text) == 32 * 2 + 3


def c13():
    """a font without the language's letters is not used; in others the one picked is"""
    for locale, want in (("enUS", "MORPHEUS"), ("deDE", "MORPHEUS"), ("ruRU", None), ("koKR", None)):
        g = Game({"nameFont": "morpheus"}, before="STUB.locale = '%s'" % locale)
        m = g.point("Tin Vein", 1732, MINE)
        assert ("MORPHEUS" in m.name.font) == bool(want) and m.name.font == m.detail.font, (locale, m.name.font)


def c14():
    """Color Mode By Skill: a vein's name red, then orange, then gray as the skill grows; a chest keeps its kind's color"""
    g = Game({"nameColour": "skill"})
    m = g.point("Tin Vein", 1732, MINE)
    hexed = lambda: "".join("%02x" % round(v * 255) for v in m.name.colour.values())
    assert hexed() == "ff6a5c"
    g.skills(ore=70)
    assert hexed() == "ff9a4d"
    g.skills(ore=200)
    assert hexed() == "b4aea4"
    g.point("Battered Chest", 2843, "Cursor_LootAll")
    assert hexed() == "80ccff"


def c15():
    """ten colors apart from each other for three kinds of color blindness, at one press; a second press brings your own back, a changed one starts over"""
    g = Game({"look.herb.colour": "ff123456"})
    assert "Press the button again" in g.press("Color Blind Friendly Colors")
    kinds = [k[1] for k in g.ns.KINDS.values()]
    rgb = [[int(g.ns.Get("look.%s.colour" % k)[i:i + 2], 16) / 255 for i in (2, 4, 6)] for k in kinds]
    # (Machado 2009, at full strength: red, green and blue blind)
    eyes = ([[.152, 1.053, -.205], [.115, .786, .099], [-.004, -.048, 1.052]], [[.367, .861, -.228], [.280, .673, .047], [-.012, .043, .969]], [[1.256, -.077, -.179], [-.078, .931, .148], [.005, .691, .304]])
    for eye in eyes:
        seen = [[sum(a * b for a, b in zip(row, c)) for row in eye] for c in rgb]
        least = min(sum((a - b) ** 2 for a, b in zip(seen[i], seen[j])) ** 0.5 for i in range(10) for j in range(i))
        assert least > 0.35, least
    assert "Your own colors are back" in g.press("Color Blind Friendly Colors")
    assert g.ns.Get("look.herb.colour") == "ff123456" and g.ns.Get("look.ore.colour") == "ffff9e33"


def c16():
    """Show Object Type begins the second line with the kind in words, for every kind there is"""
    g = Game({"nameKind": True})
    g.skills(ore=70)
    g.point("Tin Vein", 1732, MINE)
    assert g.words()[1].startswith("|cffe8e0d0Ore|r  |cffff9a4d"), g.words()
    assert all(g.ns.TYPES[k[1]] for k in g.ns.KINDS.values())
    g.corpse(loot=True)
    assert "Corpse With Loot" in g.words()[1]


def c17():
    """yards to a node Routes remembers, counting down as you walk, also with Brighter When Near off; not within five, and not for a node it does not know"""
    g = Game({"sparkleNear": False}, before="PatchwerkForever_Thread_RoutesDB = { nodes = { [1] = { { 130, 100, 'Peacebloom' } } }, nodeKinds = {} }")
    g.stub.player.x, g.stub.player.y, g.stub.player.map = 100.0, 100.0, 1
    g.point("Peacebloom", 1618)
    g.run(0.5)
    assert g.words()[1].endswith("|cffc8d4e030 yd|r"), g.words()
    g.stub.player.x = 118.0
    g.run(0.5)
    assert "12 yd" in g.words()[1] and g.mark().near == 1
    g.stub.Fire("PLAYER_SOFT_INTERACT_CHANGED")
    assert "12 yd" in g.words()[1]
    g.stub.player.x = 128.0
    g.run(0.5)
    assert "yd" not in g.words()[1]
    g.point("Silverleaf", 1617)
    g.run(0.5)
    assert "yd" not in g.words()[1]


def c18():
    """the preview has a second line for each kind that has one, by the settings, and never says you lack a tool"""
    g = Game()
    g.stub.bag[2901] = None
    g.skills(ore=300)
    for kind, want in (("herb", "Herbalism 1"), ("ore", "Ore craft 1"), ("quest", "Quest Object: 3/8"), ("questcorpse", "2/5"), ("loot", None)):
        g.ns.SparkleTest(kind)
        d = g.ns.SparkleMark(True).detail
        assert (want in d.text if want else not d.shown) if d.shown or want else True, (kind, d.text)
        assert "No " not in (d.text or "")
    g.ns.Set("nameDetail", "off")
    g.ns.SparkleTest("ore")
    assert not g.ns.SparkleMark(True).detail.shown
    g.press("Preview All Types")


def c19():
    """above the icon the name moves up by the height of its second line, and back down without one; below, nothing moves"""
    g = Game({"namePlace": "above", "nameOffset": 10})
    m = g.point("Battered Chest", 2843, "Cursor_LootAll")
    assert m.name.point == "BOTTOM" and m.name.y == 10
    g.point("Tin Vein", 1732, MINE)
    assert m.name.y == 10 + 10 + 4 and m.detail.point == "TOP" and g.lua.eval("function(a, b) return a == b end")(m.detail.to, m.name), m.name.y
    g.ns.Set("nameDetail", "off")
    assert m.name.y == 10
    g.ns.Set("nameDetail", "all")
    g.ns.Set("namePlace", "below")
    assert m.name.point == "TOP" and m.name.y == -10


def c20():
    """no line says a thing twice or more than three things; a vein of unknown skill asks for Mining from who has none"""
    g = Game({"nameKind": True}, before="PatchwerkForever_Thread_RoutesDB = { nodes = { [1] = { { 130, 100, 'Tin Vein' } } }, nodeKinds = {} }")
    g.stub.player.x, g.stub.player.y, g.stub.player.map = 100.0, 100.0, 1
    g.stub.bag[2901] = None
    g.skills(ore=40)
    red = g.lua.table_from({"r": 1, "g": 0.13, "b": 0.13})
    g.point("Tin Vein", 1732, MINE)
    g.run(1)
    assert g.words()[1].count("|r") == 3 and "you have 40" in g.words()[1] and "No Mining Pick" in g.words()[1], g.words()
    g.point("Tin Vein", 1732, MINE, tips=[{"leftText": "Tin Vein"}, {"leftText": "Requires Mining Pick", "leftColor": red}])
    assert g.words()[1].count("Mining Pick") == 1, g.words()
    g.skills(herb=5)
    g.point("Starsilver Vein", 999001, MINE)
    assert "|cffff6a5cMining|r" in g.words()[1], g.words()
    g.skills(ore=5)
    assert "Mining" not in g.words()[1].replace("No Mining Pick", "")


def c21():
    """a blossom: five petals round a middle, each pointing outward, all gone before the next one opens"""
    import math
    seen = Game().drawn("petals")
    full = max(seen, key=lambda now: sum(now[k][4] for k in "abcde"))
    for k in "abcde":
        x, y, w, h, alpha, turn = full[k]
        assert alpha > 0.7 and abs(math.hypot(x, y) - 0.14) < 0.02, (k, full[k])
        assert abs(math.remainder(math.atan2(y, x) - math.pi / 2 - turn, 2 * math.pi)) < 0.05, (k, full[k])
    assert min(sum(now[k][4] for k in "abcde") for now in seen) < 0.1


def c22():
    """crystals stand still and light up one after the other, all five in turn, never two at once"""
    seen = Game().drawn("crystals", 10)
    order = []
    for now in seen:
        lit = [k for k in "abcde" if now[k][4] > 0.6]
        assert len(lit) <= 1, lit
        if lit and (not order or order[-1] != lit[0]):
            order.append(lit[0])
    assert "abcde" in "".join(order), order
    assert all(len({now[k][:4] for now in seen}) == 1 for k in "abcde")


def c23():
    """the ring of runes lies flat and turns in its own plane: its corners stay a square round the middle; the lights only rise"""
    import math
    g = Game()
    seen = g.drawn("runes", 4)
    assert all(abs(now["r"][3] / now["r"][2] - 0.36) < 1e-6 for now in seen)
    at = list(g.mark().parts.r.coord.values())
    corners = [(at[i] - 0.5, at[i + 1] - 0.5) for i in range(0, 8, 2)]
    assert all(abs(math.hypot(x, y) - 0.5 ** 0.5) < 1e-6 for x, y in corners), corners
    (ax, ay), (bx, by), (cx, cy), (dx, dy) = corners
    assert abs(ax + dx) < 1e-6 and abs(by + cy) < 1e-6 and abs(ax * bx + ay * by) < 1e-6
    before = math.atan2(ay, ax)
    g.run(1)
    now = list(g.mark().parts.r.coord.values())
    assert abs(math.remainder(math.atan2(now[1] - 0.5, now[0] - 0.5) - before, 2 * math.pi)) > 0.3


def c24():
    """bubbles rise and burst: each grows in its last moment while it fades; the themed preset puts them on the bobber"""
    g = Game()
    seen = g.drawn("bubbles", 12)
    for k in "abcde":
        pairs = [(a[k], b[k]) for a, b in zip(seen, seen[1:])]
        assert sum(b[1] > a[1] for a, b in pairs) > 0.9 * len(pairs)
        assert any(b[2] > a[2] * 1.05 and b[4] < a[4] - 0.08 for a, b in pairs), k
    assert "bubbles on the fishing bobber" in g.press("Apply Themed Preset")
    assert g.ns.Get("look.bobber.effect") == "bubbles"


def c25():
    """the arrow bounces over the thing, always in sight, and its tip never goes below the middle"""
    seen = [now["a"] for now in Game().drawn("arrow", 6)]
    ys = [a[1] for a in seen]
    assert max(ys) - min(ys) > 0.15 and min(a[4] for a in seen) > 0.99
    assert min(a[1] - a[3] / 2 for a in seen) > 0


def c26():
    """stardust: six lights evenly on a spiral that narrows upward; something is always lit"""
    seen = Game().drawn("stardust", 8)
    low = [abs(now[k][0]) for now in seen for k in "abcdef" if now[k][1] < 0]
    high = [abs(now[k][0]) for now in seen for k in "abcdef" if now[k][1] > 0.35]
    assert max(low) > 0.3 and max(high) < 0.2, (max(low), max(high))
    assert min(sum(now[k][4] for k in "abcdef") for now in seen) > 2


def c27():
    """Dimmer At Night: two thirds as bright by night, as ever by day, where it is off, and where the game does not say"""
    g = Game({"look.herb.bright": 80})
    bright = lambda: round(g.point("Peacebloom", 1618).look.bright, 3)
    g.stub.night = True
    assert bright() == 0.8
    g.ns.Set("sparkleNight", True)
    assert bright() == 0.52
    g.stub.night = False
    assert bright() == 0.8
    g.stub.night = True
    g.lua.execute("C_DateAndTime.IsDayTime = nil")
    assert bright() == 0.8


def c28():
    """a set of looks saved and brought back whole, by button and by command; sounds stay; an empty place says so; it is kept in the saved file"""
    g = Game({"look.herb.effect": "petals", "look.ore.size": 200})
    assert "Look 2 is empty" in g.slash("look 2")
    assert "saved as look 2" in g.slash("look save 2")
    g.press("Apply Subtle Preset")
    g.ns.Set("look.ore.size", 60)
    g.ns.Set("look.herb.sound", "ping")
    assert "Look 2 applied" in g.press("Use Look 2")
    assert (g.ns.Get("look.herb.effect"), g.ns.Get("look.ore.size"), g.ns.Get("look.herb.sound")) == ("petals", 200, "ping")
    assert "what you have now" in g.slash("look 2")
    assert g.G.PatchwerkForever_Thread_SparkleDB.looks[2]["ore.size"] == 200
    assert "Type /sparkle look 1, 2 or 3" in g.slash("look 7") and "Type /sparkle look" in g.slash("look save")


def c29():
    """looks as text, there and back; nonsense, wrong numbers and unknown effects do no harm"""
    g = Game({"look.herb.effect": "petals", "look.ore.size": 200, "look.loot.colour": "ff123456"})
    g.press("Share Your Looks")
    box = g.G.PatchwerkForeverSparkleLooks
    text = box.edit.text
    assert text.startswith("PFS1;herb=petals,73ff73,110,100,-40,100;ore=star,ff9e33,200,") and box.shown, text
    other = Game()
    other.press("Use Shared Looks")
    box = other.G.PatchwerkForeverSparkleLooks
    box.edit.text = " " + text + "\n"
    box.edit.scripts.OnEnterPressed(box.edit)
    assert "applied to 10 object types" in other.chat() and not box.shown
    assert (other.ns.Get("look.herb.effect"), other.ns.Get("look.ore.size"), other.ns.Get("look.loot.colour")) == ("petals", 200, "ff123456")
    assert other.ns.LookText() == text
    for bad in ("", "hello", "PFS1;", "PFS1;dragon=star,ffffff", "PFS2;herb=star"):
        assert other.ns.LookFrom(bad) is None, bad
    other.press("Use Shared Looks")
    box.edit.text = "PFS1;herb=dragon,zzzzzz,99999,nan,-1e9;ore=glow"
    box.edit.scripts.OnEnterPressed(box.edit)
    assert "applied to 2" in other.chat()
    assert (other.ns.Get("look.herb.effect"), other.ns.Get("look.herb.colour"), other.ns.Get("look.herb.size"), other.ns.Get("look.herb.bright"), other.ns.Get("look.herb.height")) == ("petals", "ff73ff73", 260, 100, -160)
    assert other.ns.Get("look.ore.effect") == "glow"


def c30():
    """every effect there is, at the smallest and the largest size, keeps within its bounds; the Bright preset names only effects there are"""
    g = Game()
    for name in list(g.ns.EFFECTS.keys()):
        for size in (40, 260):
            g.ns.Set("look.herb.size", size)
            seen = g.drawn(name, 2, 0.1)
            assert name == "none" or max(p[4] for now in seen for p in now.values()) > 0.1, (name, size)
    offered = [c[1] for d in g.ns.settings.values() if d.key == "look.herb.effect" for c in d.choices.values()]
    assert sorted(offered) == sorted(g.ns.EFFECTS.keys())
    assert "Bright preset applied" in g.press("Apply Bright Preset")
    for kind in g.ns.KINDS.values():
        assert g.ns.EFFECTS[g.ns.Get("look.%s.effect" % kind[1])] and g.ns.Get("look.%s.size" % kind[1]) == 160


def c31():
    """a sparkle let go of is gone at once, and another like it fades out where it stood; where its place is not known, it is just gone"""
    g = Game()
    m = g.point("Peacebloom", 1618)
    m.cx, m.cy = 640, 400
    g.run(1)
    g.point()
    ghost = g.ns.Moments.ghost
    assert g.mark() is None and ghost.shown and ghost.look.effect == m.look.effect and ghost.alpha == 1
    g.run(0.1)
    assert 0.3 < ghost.alpha < 0.9, ghost.alpha
    g.run(0.3)
    assert not ghost.shown
    g.point("Peacebloom", 1618)
    m.cx = g.stub.SECRET
    g.run(2)
    g.point()
    assert not ghost.shown


def c32():
    """let go for a blink and back: the sparkle goes on as bright as it was; longer, or another thing, and it comes in anew"""
    g = Game()
    m = g.point("Peacebloom", 1618)
    m.cx, m.cy = 640, 400
    g.run(1)
    g.point()
    g.run(0.1)
    g.point("Peacebloom", 1618)
    assert m.age > 0.9 and not g.ns.Moments.ghost.shown
    g.point()
    g.run(0.5)
    g.point("Peacebloom", 1618)
    assert m.age == 0
    g.run(1)
    g.point()
    g.point("Silverleaf", 1617)
    assert m.age == 0


def c33():
    """a burst in the kind's color where the thing stood, once it is gathered: not when the cast is broken off, or with the setting off"""
    def go(ends, **settings):
        g = Game(settings)
        m = g.point("Peacebloom", 1618)
        m.cx, m.cy = 640, 400
        g.run(1)
        g.gather("Peacebloom", ends)
        return g, g.ns.Moments.burst
    g, b = go("SUCCEEDED")
    assert b.shown and round(b.look.g, 2) == 1.0 and b.look.r < 0.5
    before = b.parts.r.w
    g.run(0.3)
    assert b.parts.r.w > before and b.shown
    g.run(0.6)
    assert not b.shown
    assert go("INTERRUPTED")[1] is None
    assert go("SUCCEEDED", sparkleBurst=False)[1] is None


def c34():
    """a ring that closes as the cast goes on, gone when it ends or is broken off; none when off, or when the game keeps the times"""
    g = Game({"sparkleRing": True})
    m = g.point("Peacebloom", 1618)
    m.cx, m.cy = 640, 400
    g.run(0.5)
    wide = []
    Every = g.run
    def watch(seconds):
        for _ in range(5):
            Every(0.5)
            wide.append(g.ns.Moments.ring.parts.r.w / m.look.size)
    g.run = watch
    g.gather("Peacebloom", "STOP", 2.5)
    assert wide == sorted(wide, reverse=True) and abs(wide[0] - (1.5 - 1.15 / 6)) < 0.02 and abs(wide[-1] - (1.5 - 1.15 * 5 / 6)) < 0.02, wide
    assert not g.ns.Moments.ring.shown
    g = Game({"sparkleRing": True}, before="UnitCastingInfo = function() return STUB.SECRET, STUB.SECRET, STUB.SECRET, STUB.SECRET, STUB.SECRET end")
    m = g.point("Peacebloom", 1618)
    m.cx, m.cy = 640, 400
    g.run(0.5)
    g.gather("Peacebloom", "STOP", 0.2)
    assert g.ns.Moments.ring is None


def c35():
    """Reduce Motion: every effect stands still, and is not caught at a moment when it is dark"""
    g = Game({"sparkleStill": True})
    for name in list(g.ns.EFFECTS.keys()):
        seen = g.drawn(name, 1.5)
        assert all(now == seen[0] for now in seen), name
        assert name == "none" or max(p[4] for p in seen[0].values()) > 0.25, (name, seen[0])
    m = g.mark()
    m.cx, m.cy = 640, 400
    g.run(0.2)
    g.gather("Peacebloom")
    assert g.ns.Moments.burst is None


def c36():
    """Hide While Mounted: gone as you mount, back as you get off, and status says why"""
    g = Game({"sparkleMounted": True})
    g.point("Peacebloom", 1618)
    assert g.mark()
    g.lua.execute("function IsMounted() return STUB.riding == true end")
    g.stub.riding = True
    g.stub.Fire("PLAYER_MOUNT_DISPLAY_CHANGED")
    assert g.mark() is None and "you are mounted and Hide While Mounted is enabled" in g.slash("status")
    g.stub.riding = False
    g.stub.Fire("PLAYER_MOUNT_DISPLAY_CHANGED")
    assert g.mark()


def c37():
    """Scale With Camera: half as large from far out, half again as large close by, its own size at 15 yards, off, or where the game does not say"""
    g = Game({"sparkleZoom": True, "look.herb.effect": "brackets"})
    def size(zoom):
        g.lua.execute("function GetCameraZoom() return %s end" % zoom)
        m = g.point("Peacebloom", 1618)
        g.run(2)
        return round(m.parts.a.w / m.look.size / 0.26, 2)
    assert [size(z) for z in (15, 30, 50, 10, 2, "nil")] == [1.0, 0.5, 0.5, 1.5, 1.5, 1.0]
    g.ns.Set("sparkleZoom", False)
    assert size(30) == 1.0


def c38():
    """under 25 frames a second an effect is drawn every second frame, and runs as fast as ever; over it, every frame"""
    def drawn(fps):
        g = Game(before="STUB.fps = %d" % fps)
        m = g.point("Peacebloom", 1618)
        g.run(1.5)
        g.lua.execute("DRAWN = 0")
        g.lua.eval("function(d) local was = d.tick d.tick = function(...) DRAWN = DRAWN + 1 return was(...) end end")(m.look["def"])
        before = m.time
        g.run(2)
        return g.G.DRAWN, round(m.time - before, 1)
    assert drawn(60) == (40, 2.0)
    assert drawn(15) == (20, 2.0), drawn(15)


def c39():
    """a crowd of nameplates coming and going costs nothing while nothing is pointed at, and little while a sparkle shows; the thing's own plate still counts"""
    g = Game()
    g.lua.execute("LOOKS = 0 local was = C_TooltipInfo and C_TooltipInfo.GetUnit C_TooltipInfo = C_TooltipInfo or {} C_TooltipInfo.GetUnit = function(...) LOOKS = LOOKS + 1 if was then return was(...) end end")
    def crowd():
        before = g.G.LOOKS
        for i in range(40):
            g.stub.Fire("NAME_PLATE_UNIT_ADDED", "nameplate%d" % i)
        return g.G.LOOKS - before
    assert crowd() == 0
    g.point("Peacebloom", 1618)
    assert crowd() == 0 and g.mark()
    g.point("Peacebloom", 1618, plate=None)
    g.stub.soft.plate = None
    g.stub.Fire("PLAYER_SOFT_INTERACT_CHANGED")
    assert g.mark() is None
    g.stub.soft.plate = g.plate
    g.stub.Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
    assert g.mark()


def c40():
    """one walk: up to an herb, gathered, gone; a second one, left; on a mount; in a fight: never two sparkles for one thing, and nothing left behind"""
    g = Game({"sparkleRing": True, "sparkleMounted": True, "sparkleCombat": True})
    for name, entry, taken in (("Peacebloom", 1618, True), ("Silverleaf", 1617, False), ("Earthroot", 1619, True)):
        m = g.point(name, entry)
        m.cx, m.cy = 640, 400
        g.run(0.6)
        if taken:
            g.gather(name, seconds=1)
            g.stub.Fire("LOOT_OPENED")
            g.stub.Fire("LOOT_CLOSED")
        g.point()
        moments = g.ns.Moments
        assert g.mark() is None and not (moments.ring and moments.ring.shown)
        g.run(1)
        assert not moments.ghost.shown and not (moments.burst and moments.burst.shown)
    g.point("Peacebloom", 1618)
    g.stub.Fire("PLAYER_REGEN_DISABLED")
    assert g.mark() is None
    g.stub.Fire("PLAYER_REGEN_ENABLED")
    assert g.mark()


def tally(g):
    """{ name: count } of the character played."""
    return {k: v.n for k, v in g.ns.TallyOf().items()}


def c41():
    """counted once it is yours: not when broken off, once for a vein struck three times, a skin apart from the corpse's loot; each character its own; off, nothing"""
    g = Game()
    for serial in "12":
        g.point("Peacebloom", 1618, serial=serial)
        g.gather("Peacebloom", "INTERRUPTED")
        g.gather("Peacebloom")
    g.point("Copper Vein", 1731, MINE)
    for _ in range(3):
        g.gather("Copper Vein")
        g.stub.Fire("LOOT_OPENED")
        g.stub.Fire("LOOT_CLOSED")
    g.skills(skin=300)
    g.corpse(loot=True)
    g.stub.Fire("LOOT_OPENED")
    g.stub.Fire("LOOT_CLOSED")
    g.corpse(skin=True)
    g.gather("Mottled Boar")
    g.corpse(loot=True)
    g.stub.Fire("LOOT_OPENED")
    assert tally(g) == {"Peacebloom": 2, "Copper Vein": 1, "Corpses": 1, "Skins": 1}, tally(g)
    g.lua.execute("local was = UnitGUID function UnitGUID(u) if u == 'player' then return 'Player-1-2' end return was(u) end")
    assert tally(g) == {}
    g.ns.Set("tally", False)
    g.point("Peacebloom", 1618, serial="9")
    g.gather("Peacebloom")
    assert tally(g) == {}


def c42():
    """/sparkle today: by kind, the most first; kept over a reload, begun anew at login"""
    g = Game()
    assert "Nothing gathered since you logged in" in g.slash("today")
    for i, (name, entry) in enumerate([("Peacebloom", 1618), ("Silverleaf", 1617), ("Silverleaf", 1617)]):
        g.point(name, entry, serial=str(i))
        g.gather(name)
    g.corpse(loot=True)
    g.stub.Fire("LOOT_OPENED")
    said = g.slash("today")
    assert "3 herbs: Silverleaf 2, Peacebloom 1" in said and said.endswith("1 corpse"), said
    g.stub.Fire("PLAYER_ENTERING_WORLD", False, True)
    assert "3 herbs" in g.slash("today")
    g.stub.Fire("PLAYER_ENTERING_WORLD", True, False)
    assert "Nothing gathered" in g.slash("today") and tally(g)["Silverleaf"] == 2


def c43():
    """the page lists the most first, and Empty The Tally asks before it empties this character's alone"""
    g = Game(saved="{ tally = { ['Player-9'] = { Peacebloom = { kind = 'herb', n = 5 } } } }")
    mine = g.ns.TallyOf()
    for name, kind, n in (("Silverleaf", "herb", 3), ("Tin Vein", "ore", 12), ("Corpses", "corpse", 7)):
        mine[name] = g.lua.table_from({"kind": kind, "n": n})
    rows = [r.text for r in g.ns.TallyRows().values()]
    assert rows == ["Tin Vein (Ore): 12", "Corpses: 7", "Silverleaf (Herb): 3"], rows
    g.lua.execute("ASKED = nil function StaticPopup_Show(which) ASKED = which end StaticPopupDialogs = {}")
    g.press("Empty The Tally")
    assert tally(g)["Corpses"] == 7
    g.G.StaticPopupDialogs[g.G.ASKED].OnAccept()
    assert tally(g) == {} and g.G.PatchwerkForever_Thread_SparkleDB.tally["Player-9"].Peacebloom.n == 5


def c44():
    """so many an hour, counting only the time spent gathering; nothing said before ten minutes of it"""
    g = Game()
    for i in range(21):
        g.point("Peacebloom", 1618, serial=str(i))
        g.gather("Peacebloom")
        if i == 5:
            assert "an hour" not in g.slash("today")
        g.stub.time += 3000 if i == 10 else 60          # (fifty minutes at the auction house)
    said = g.slash("today")
    assert "About 66 herbs, veins and skins an hour, over 19 minutes" in said, said


def c45():
    """skill gained since login, by profession; a glove's five points are not learning, nor is what you had at login"""
    g = Game()
    g.skills(herb=75, ore=20)
    g.skills(herb=76, ore=20)
    g.skills(herb=77, ore=25)
    said = g.slash("today")
    assert "Herb craft +2, now 77" in said and "Ore craft" not in said, said


def c46():
    """what is gray to you is dimmed if you like, and status says so; one that still teaches is not"""
    g = Game({"sparkleGray": "dim"})
    g.skills(ore=165)
    g.point("Tin Vein", 1732, MINE)
    assert abs(g.mark().dim - 0.3) < 1e-6 and "it teaches you nothing" in g.slash("status")
    g.point("Iron Deposit", 1735, MINE)
    assert g.mark().dim == 1 and g.slash("status").count("teaches") == 0
    g.ns.Set("sparkleGray", "show")
    g.point("Tin Vein", 1732, MINE)
    assert g.mark().dim == 1


def c47():
    """the first of a kind is said once and bursts larger; the second is an ordinary one"""
    g = Game()
    def take(serial):
        m = g.point("Black Lotus", 176589, serial=serial)
        m.cx, m.cy = 640, 400
        g.run(0.5)
        g.gather("Black Lotus", seconds=0.1)
        size = g.ns.Moments.burst.look.size
        return size / m.look.size
    g.lua.execute("STUB.messages = {}")
    g.said = 0
    assert abs(take("1") - 1.8) < 1e-6 and sum("the first in your tally" in t for t in g.stub.messages.values()) == 1
    assert abs(take("2") - 1) < 1e-6 and sum("the first in your tally" in t for t in g.stub.messages.values()) == 1


def c48():
    """each line says where: the one zone, or the best of several"""
    g = Game()
    for i, zone in enumerate(["Durotar", "The Barrens", "The Barrens"]):
        g.stub.zone = zone
        g.point("Peacebloom", 1618, serial=str(i))
        g.gather("Peacebloom")
        if i == 0:
            assert g.ns.TallyRows()[1].text == "Peacebloom (Herb): 1, in Durotar"
    assert g.ns.TallyRows()[1].text == "Peacebloom (Herb): 3, most in The Barrens (2)", g.ns.TallyRows()[1].text


def c49():
    """Bags full is said before you gather, and goes as soon as there is room; not on a mailbox, and not where the game does not say"""
    g = Game({"sparkleAll": True})
    g.stub.free = 0
    g.point("Peacebloom", 1618)
    assert "|cffff6a5cBags full|r" in g.words()[1]
    g.stub.free = 1
    g.stub.Fire("BAG_UPDATE_DELAYED")
    assert "Bags full" not in (g.words()[1] or "")
    g.stub.free = 0
    g.point("Mailbox", 32349, "Cursor_Interact_64")
    assert g.words()[1] is None
    g.G.C_Container = None
    g.point("Peacebloom", 1618)
    assert "Bags full" not in (g.words()[1] or "")


def c50():
    """a broken saved file is mended; 300 names at most, the smallest go; a thousand things taken take no time"""
    g = Game(saved="(function() local t = { [5] = 1, a = 'x', b = { n = 'y' }, c = { kind = 'herb', n = 0 } } for i = 1, 400 do t['Thing ' .. i] = { kind = 'herb', n = i } end return { tally = { Broken = 7, ['Player-9'] = t }, today = 5, looks = 3, things = false } end)()")
    t = g.G.PatchwerkForever_Thread_SparkleDB.tally["Player-9"]
    assert len(list(t.keys())) == 300 and t["Thing 400"] and t["Thing 100"] is None and g.G.PatchwerkForever_Thread_SparkleDB.tally.Broken is None
    start = time.time()
    for i in range(1000):
        g.ns.Tally(g.lua.table_from({"name": "Peacebloom", "kind": "herb", "guid": "G%d" % i}))
    assert tally(g)["Peacebloom"] == 1000 and time.time() - start < 1
    assert "1000 herbs" in g.slash("today")


def passing(g, name, entry, x, cursor=HERBS, seconds=2, **more):
    """Walks up to a thing at x, and away again without taking it."""
    g.stub.player.x, g.stub.player.y, g.stub.player.map = x, 0.0, 1
    g.point(name, entry, cursor, **more)
    g.stub.time += seconds
    g.point()


def c51():
    """near, in yards; over a thousand yards or on another continent, the zone; an old entry without one as before"""
    g = Game(saved="{ passed = { { name = 'Old Chest', kind = 'loot', map = 0, x = 1, y = 1, at = 1799999990 } } }")
    passing(g, "Silverleaf", 1617, 0.0)
    said = g.slash("passed")
    assert "Silverleaf (Herb), 0 yd" in said and "Old Chest (Chest), on another map" in said, said
    g.stub.player.x = 1500.0
    assert "Silverleaf (Herb), The Barrens" in g.slash("passed")
    g.stub.player.map = 0
    assert "Silverleaf (Herb), The Barrens" in g.slash("passed")


def c52():
    """how long ago: nothing while it is fresh, then minutes, hours, yesterday, days"""
    g = Game()
    passing(g, "Silverleaf", 1617, 0.0)
    at = g.G.PatchwerkForever_Thread_SparkleDB.passed[1].at
    for past, want in ((60, "0 yd"), (600, "0 yd, 10 min ago"), (7300, "0 yd, 2 h ago"), (90000, "0 yd, yesterday"), (3 * 86400 + 5, "0 yd, 3 days ago")):
        g.stub.time = at - 1800000000 + past
        assert g.ns.PassedRows()[1].text == "Silverleaf (Herb), " + want, (past, g.ns.PassedRows()[1].text)


def c53():
    """what you could not take says what it asked for: too little skill, no profession, a lock; what you left by choice says nothing"""
    g = Game()
    g.skills(ore=40)
    passing(g, "Iron Deposit", 1735, 0.0, MINE)
    passing(g, "Silverleaf", 1617, 30.0)
    passing(g, "Copper Vein", 1731, 60.0, MINE)
    passing(g, "Battered Footlocker", 179486, 90.0, "Cursor_PickLock_64")
    rows = {r.text.split(" (")[0]: r.text for r in g.ns.PassedRows().values()}
    assert rows["Iron Deposit"].endswith(", needs Ore craft 125") and rows["Silverleaf"].endswith(", needs Herbalism 1"), rows
    assert rows["Copper Vein"].endswith("30 yd") and rows["Battered Footlocker"].endswith(", locked"), rows


def c54():
    """told once when your skill reaches what you passed, with how many; not before, and not again"""
    g = Game()
    g.skills(ore=124)
    passing(g, "Iron Deposit", 1735, 0.0, MINE)
    passing(g, "Iron Deposit", 1735, 300.0, MINE)
    passing(g, "Mithril Deposit", 2040, 600.0, MINE)
    g.chat()
    said = lambda rank: (g.chat(), g.skills(ore=rank), g.chat())[2]
    assert said(124) == ""
    assert "You can gather Iron Deposit now. You passed 2 of them" in said(125)
    assert said(126) == "" and "You can gather Mithril Deposit now. You passed one" in said(175)


def c55():
    """only chests, or only what you can take, when you say so"""
    for which, want in (("all", {"Silverleaf", "Iron Deposit", "Battered Chest"}), ("chests", {"Battered Chest"}), ("can", {"Silverleaf", "Battered Chest"})):
        g = Game({"passedKinds": which})
        g.skills(herb=50, ore=40)
        passing(g, "Silverleaf", 1617, 0.0)
        passing(g, "Iron Deposit", 1735, 50.0, MINE)
        passing(g, "Battered Chest", 2843, 100.0, "Cursor_LootAll")
        got = {e.name for e in (g.G.PatchwerkForever_Thread_SparkleDB.passed or {}).values()}
        assert got == want, (which, got)


def c56():
    """everything near onto My Route, nearest next, 15 at most; not what is far, nor what you could not take; twice adds nothing"""
    g = Game()
    g.skills(herb=50, ore=40)
    for x in (400.0, 100.0, 250.0, 5000.0):
        passing(g, "Silverleaf", 1617, x)
    passing(g, "Iron Deposit", 1735, 150.0, MINE)
    g.stub.player.x = 0.0
    route = g.G.PatchwerkForever.MyRoute
    assert "3 places added to My Route" in g.slash("passed all")
    assert [s.x for s in route.Entries(route).values()] == [100, 250, 400]
    assert "0 places added to My Route (3 already on it)" in g.press("Add All Nearby To My Route")
    for i in range(20):
        passing(g, "Peacebloom", 1618, 500.0 + 20.5 * i)
    g.stub.player.x = 0.0
    said = g.slash("passed all")
    assert "15 places added" in said, said


def c57():
    """kept a week as ever, or as long as you say"""
    for keep, want in (("7", 1), ("1", 0), ("3", 0), ("30", 2)):
        g = Game({"passedKeep": keep}, saved="{ passed = { { name = 'A', kind = 'loot', map = 1, x = 1, y = 1, at = 1800000000 - 5 * 86400 }, { name = 'B', kind = 'loot', map = 1, x = 1, y = 1, at = 1800000000 - 20 * 86400 } } }")
        assert len(list(g.ns.PassedRows().values())) == want, keep


def c58():
    """a chest no longer there comes off after a few seconds where it stood, and it is said; not while you run past, for an herb, or while the game points at nothing at all"""
    def stand(seconds, settings=None, name="Battered Chest", entry=2843, cursor="Cursor_LootAll"):
        g = Game(settings)
        passing(g, name, entry, 0.0, cursor)
        g.chat()
        for _ in range(int(seconds)):
            g.stub.time += 1
            g.lua.execute("for _, f in ipairs(STUB.frames) do if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, 1) end end")
        return len(list(g.G.PatchwerkForever_Thread_SparkleDB.passed.values())), g.chat()
    left, said = stand(6)
    assert left == 0 and '"Battered Chest" is no longer there' in said, (left, said)
    assert stand(2)[0] == 1
    assert stand(6, None, "Silverleaf", 1617, HERBS)[0] == 1
    assert stand(6, {"sparkleKeyboard": False})[0] == 1


def c59():
    """passed twice on two walks says so; the same walk, back and forth, counts once"""
    g = Game()
    passing(g, "Silverleaf", 1617, 0.0)
    passing(g, "Silverleaf", 1617, 4.0)
    assert "times" not in g.slash("passed")
    g.stub.time += 1000
    passing(g, "Silverleaf", 1617, 0.0)
    assert "Silverleaf (Herb), 0 yd, passed 2 times" in g.slash("passed"), g.slash("passed")


def c60():
    """a line is never longer than it can be read: what it is, where, and two things more, what stops you first; a hundred passed leave eighty"""
    g = Game()
    g.skills(ore=40)
    passing(g, "Iron Deposit", 1735, 0.0, MINE)
    g.stub.time += 8000
    passing(g, "Iron Deposit", 1735, 0.0, MINE)
    g.stub.time += 8000
    assert g.ns.PassedRows()[1].text == "Iron Deposit (Ore), 0 yd, needs Ore craft 125, 2 h ago", g.ns.PassedRows()[1].text
    for i in range(100):
        passing(g, "Silverleaf", 1617, 100.0 + 30 * i)
    rows = [r.text for r in g.ns.PassedRows().values()]
    assert len(rows) == 80 and max(map(len, rows)) < 70


LOOT = """
    STUB.loot = {}
    function GetNumLootItems() return #STUB.loot end
    function GetLootSlotInfo(i) local l = STUB.loot[i] return l.icon, l.name, l.n or 1, nil, l.quality or 1, false, l.quest or false, l.questID, true end
    C_Item.GetItemQualityColor = nil
    LootFrame = CreateFrame('Frame') LootFrame.cx, LootFrame.cy = 300, 400
    MainMenuBarBackpackButton = CreateFrame('Frame') MainMenuBarBackpackButton.cx, MainMenuBarBackpackButton.cy = 960, 40
"""


def loot(g, *items):
    """The loot window opens on these ({ icon, name, n, quality, quest }), and each goes into the backpack."""
    g.stub.loot = g.lua.table_from([g.lua.table_from(i) for i in items])
    g.stub.Fire("LOOT_OPENED")
    for i in items:
        g.stub.Fire("ITEM_PUSH", 0, i["icon"])
    g.stub.Fire("LOOT_CLOSED")
    return [w for w in (g.ns.WispsAll() or {}).values() if w.flying]


def c61():
    """the number on the icon that flies, for more than one; none for one, and none without the icon"""
    g = Game(before=LOOT)
    a, b = loot(g, {"icon": 1, "name": "Linen Cloth", "n": 3}, {"icon": 2, "name": "Kobold Candle"})
    g.run(0.3)
    assert a.count.shown and a.count.text == "x3" and not b.count.shown
    g.run(2)
    assert not a.count.shown
    g.ns.Set("wispIcon", False)
    a, = loot(g, {"icon": 1, "name": "Linen Cloth", "n": 3})
    g.run(0.3)
    assert not a.count.shown


def c62():
    """ten of one thing at once are one wisp that says x10; a quest item keeps its own, and so does what comes later"""
    g = Game(before=LOOT)
    linen = {"icon": 1, "name": "Linen Cloth", "n": 2}
    one, = loot(g, *[linen] * 5)
    assert one.n == 10 and one.count.text == "x10"
    g.run(0.6)
    assert len(loot(g, linen)) == 2
    g.run(3)
    assert len(loot(g, *[{"icon": 3, "name": "Large Candle", "quest": True}] * 2)) == 2


def c63():
    """Skip Poor Items: gray ones stay on the ground, white ones fly"""
    g = Game(before=LOOT)
    both = ({"icon": 1, "name": "Ruined Pelt", "quality": 0}, {"icon": 2, "name": "Linen Cloth"})
    assert len(loot(g, *both)) == 2
    g.run(3)
    g.ns.Set("wispJunk", True)
    flying = loot(g, *both)
    assert [w.what for w in flying] == [2]


def c64():
    """the name over the bag as it lands, in its quality's color and with how many; two together stand one over the other; off, nothing"""
    g = Game({"wispName": True}, before=LOOT)
    a, b = loot(g, {"icon": 1, "name": "Linen Cloth", "n": 3}, {"icon": 2, "name": "Shadowfang", "quality": 3})
    g.run(0.5)
    assert not a.words.shown
    g.run(0.9)
    assert a.words.shown and a.words.text == "|cffffffffLinen Cloth x3|r" and b.words.text == "|cff0070ddShadowfang|r", (a.words.text, b.words.text)
    assert a.words.y != b.words.y
    g.run(3)
    assert not a.words.shown and not a.flying and not b.flying
    g.ns.Set("wispName", False)
    a, = loot(g, {"icon": 1, "name": "Linen Cloth"})
    g.run(1.2)
    assert not a.words.shown


def c65():
    """three free slots or fewer are said as a wisp lands, each number once; coins say nothing, nor does a bag with room"""
    g = Game(before=LOOT)
    def land(free, icon=1):
        g.stub.free = free
        w, = loot(g, {"icon": icon, "name": "Linen Cloth"})
        g.run(1.2)
        text = w.words.text if w.words.shown else None
        g.run(3)
        return text
    assert [land(n) for n in (4, 3, 3, 0)] == [None, "|cffffb84d3 free|r", None, "|cffff6a5cBags full|r"]
    assert land(9) is None and land(2) == "|cffffb84d2 free|r"


def c66():
    """a sound of its own for a Rare item, once; none for an Uncommon one, and none to begin with"""
    g = Game(before=LOOT)
    g.stub.sounds = g.lua.table()
    blue, green = {"icon": 1, "name": "Shadowfang", "quality": 3}, {"icon": 2, "name": "Green Hat", "quality": 2}
    loot(g, blue)
    assert len(list(g.stub.sounds.values())) == 0
    g.run(3)
    g.ns.Set("wispRareSound", "ping")
    loot(g, blue, green)
    assert list(g.stub.sounds.values()) == [3175]


def c67():
    """specks, stardust or no tail at all"""
    for kind, file in (("specks", "mote"), ("stardust", "glint"), ("none", None)):
        g = Game({"wispTail": kind}, before=LOOT)
        w, = loot(g, {"icon": 1, "name": "Linen Cloth"})
        g.run(0.5)
        shown = [s for s in w.tail.values() if s.shown]
        assert bool(shown) == (file is not None) and all(s.path.endswith(file) for s in shown), kind


def c68():
    """a straight flight keeps to the line; with Reduce Motion nothing flies and the bag glows at once"""
    g = Game({"wispStraight": True}, before=LOOT)
    w, = loot(g, {"icon": 1, "name": "Linen Cloth"})
    for _ in range(12):
        g.run(0.05)
        x, y = w.core.at[4], w.core.at[5]
        cross = (w.bx - w.ax) * (y - w.ay) - (w.by - w.ay) * (x - w.ax)
        assert abs(cross) / 700 < 0.01, (x, y)
    g = Game({"sparkleStill": True}, before=LOOT)
    w, = loot(g, {"icon": 1, "name": "Linen Cloth"})
    g.run(0.1)
    assert w.land.shown and not w.glow.shown and not w.core.shown


def c69():
    """Land At: the bag's button, or the place you pick; the preview goes there too"""
    for to, want in (("bag", 960), ("left", 60), ("middle", None), ("right", None)):
        g = Game({"wispTo": to}, before=LOOT)
        wide = g.G.UIParent.GetWidth(g.G.UIParent)
        want = {"middle": wide / 2, "right": wide - 60}.get(to, want)
        loot(g, {"icon": 1, "name": "Linen Cloth"})
        assert abs(g.ns.lastWisp.bx - want) < 1e-6, to
        g.press("Preview Wisp")
        assert abs(g.ns.lastWisp.bx - want) < 1e-6, to


def c70():
    """twelve things at once in every mix of tail, flight, motion, name and place: all land, all go, nothing is left showing"""
    for tail in ("specks", "stardust", "none"):
        for mix in range(8):
            g = Game({"wispTail": tail, "wispStraight": bool(mix & 1), "sparkleStill": bool(mix & 2), "wispName": bool(mix & 4), "wispTo": "left" if mix & 1 else "bag"}, before=LOOT)
            g.stub.free = 2
            loot(g, *[{"icon": i, "name": "Thing %d" % i, "n": i + 1, "quality": i % 5} for i in range(12)])
            g.run(0.4, 0.1)
            g.run(7, 0.1)
            assert g.ns.WispsInAir() == (0, 0), (tail, mix)
            for w in g.ns.WispsAll().values():
                assert not any(p.shown for p in (w.glow, w.core, w.land, w.icon, w.count, w.words, *w.tail.values())), (tail, mix)


def c71():
    """every sound offered is one the game has: each plays its number, or the one the game's own table gives"""
    g = Game()
    g.stub.sounds = g.lua.table()
    offered = [s[1] for s in g.ns.SOUNDS.values()]
    assert len(offered) == 11
    for key in offered[1:]:
        assert g.ns.CuePlay(key), key
    assert list(g.stub.sounds.values()) == [3175, 3081, 120, 875, 1212, 8960, 8959, 878, 12889, 18019]
    g.lua.execute("SOUNDKIT = { READY_CHECK = 5 }")
    g.ns.CuePlay("ready")
    assert list(g.stub.sounds.values())[-1] == 5 and not g.ns.CuePlay("none") and not g.ns.CuePlay("bagpipes")


def c72():
    """Alert Volume goes to the game as the sound's own volume; at 100% nothing is asked for"""
    g = Game()
    g.lua.execute("HEARD = {} function PlaySound(...) HEARD = { n = select('#', ...), ... } return true end")
    g.ns.CuePlay("ping")
    assert g.G.HEARD.n == 1
    g.ns.Set("cueVolume", 40)
    g.ns.CuePlay("ping")
    assert g.G.HEARD[1] == 3175 and abs(g.G.HEARD[6] - 0.4) < 1e-9 and g.G.HEARD[2] is None


def c73():
    """the name is spoken, once an object, for the types you chose; a game without voices says nothing and nothing breaks"""
    g = Game({"cueSpeak": "alert", "look.ore.sound": "ping"})
    g.point("Peacebloom", 1618)
    g.point("Tin Vein", 1732, MINE)
    g.point()
    g.point("Tin Vein", 1732, MINE)
    assert list(g.stub.spoken.values()) == ["Tin Vein"]
    g.ns.Set("cueSpeak", "all")
    g.stub.time += 60
    g.point("Peacebloom", 1618)
    assert list(g.stub.spoken.values()) == ["Tin Vein", "Peacebloom"]
    g.lua.execute("C_VoiceChat.GetTtsVoices = function() return {} end")
    assert g.ns.Speak("x") is False


def c74():
    """herbs, ore, chests and quests rumble each in their own way; off, all alike"""
    def felt(on, name, entry, cursor):
        g = Game({"cueRumble": True, "cueRumbleFor": "all", "cuePattern": on})
        g.stub.pad = True
        g.point(name, entry, cursor)
        for _ in range(4):
            g.afters()
        return len(list(g.stub.rumbles.values())) - (1 if g.stub.rumbles.stopped is not None else 0), round(g.stub.rumbles[1][2], 2)
    things = (("Peacebloom", 1618, HERBS), ("Tin Vein", 1732, MINE), ("Battered Chest", 2843, "Cursor_LootAll"), ("Milly's Harvest", 161557, "Cursor_Quest"))
    assert [felt(True, *t) for t in things] == [(1, 0.3), (2, 0.5), (3, 0.5), (1, 0.5)], [felt(True, *t) for t in things]
    assert [felt(False, *t) for t in things] == [(1, 0.5)] * 4


def c75():
    """the same herb keeps quiet for as long as you say"""
    for again, rings in (("10", 4), ("30", 2), ("300", 1)):
        g = Game({"cueAgain": again, "look.herb.sound": "ping"})
        g.stub.sounds = g.lua.table()
        for _ in range(4):
            g.point("Peacebloom", 1618)
            g.point()
            g.stub.time += 16
        assert len(list(g.stub.sounds.values())) == rings, (again, list(g.stub.sounds.values()))


def c76():
    """No Alerts In Combat: quiet while you fight, and the same thing may ring once it is over"""
    g = Game({"cueCombat": True, "look.herb.sound": "ping"})
    g.stub.sounds = g.lua.table()
    g.lua.execute("function InCombatLockdown() return STUB.fight == true end")
    g.stub.fight = True
    g.point("Peacebloom", 1618)
    assert g.mark() and len(list(g.stub.sounds.values())) == 0
    g.point()
    g.stub.fight = False
    g.stub.time += 1
    g.point("Peacebloom", 1618)
    assert list(g.stub.sounds.values()) == [3175]


def c77():
    """no ring for what you cannot take: no profession, too little skill, a lock; the rest rings"""
    g = Game({"cueTake": True, "look.herb.sound": "ping", "look.ore.sound": "ping", "look.loot.sound": "ping"})
    g.skills(ore=70)
    g.stub.sounds = g.lua.table()
    def rings(*thing):
        before = len(list(g.stub.sounds.values()))
        g.point()
        g.point(*thing)
        return len(list(g.stub.sounds.values())) - before
    assert [rings("Peacebloom", 1618), rings("Iron Deposit", 1735, MINE), rings("Battered Footlocker", 179486, "Cursor_PickLock"),
            rings("Tin Vein", 1732, MINE), rings("Battered Chest", 2843, "Cursor_LootAll")] == [0, 0, 0, 1, 1]


def c78():
    """a seldom thing rings with its own sound each time, also in a fight and where its type is silent; an ordinary one does not"""
    g = Game({"cueRare": "ready", "cueCombat": True, "look.herb.sound": "ping"})
    g.lua.execute("function InCombatLockdown() return true end")
    g.stub.sounds = g.lua.table()
    for name, entry, cursor in (("Black Lotus", 176589, HERBS), ("Schwarzer Lotus", 176589, HERBS), ("Silver Vein", 1733, MINE), ("Peacebloom", 1618, HERBS), ("Tin Vein", 1732, MINE)):
        g.point(name, entry, cursor)
        g.point()
        g.stub.time += 5
    assert list(g.stub.sounds.values()) == [8960] * 3, list(g.stub.sounds.values())


def c79():
    """the edge of the screen lights up once in the type's color, rises and falls, and never blinks"""
    g = Game({"cueFlash": "all"})
    g.point("Tin Vein", 1732, MINE)
    f = g.ns.ScreenFlash
    assert f.shown and round(f.light.colour[2], 2) == 0.62
    seen = []
    for _ in range(25):
        g.run(0.04, 0.04)
        seen.append(f.alpha if f.shown else 0)
    top = seen.index(max(seen))
    assert 0.6 < max(seen) < 0.8 and seen[:top] == sorted(seen[:top]) and seen[top:] == sorted(seen[top:], reverse=True) and not f.shown
    g.ns.Set("cueFlash", "alert")
    g.point("Peacebloom", 1618)
    assert not f.shown


def c80():
    """everything at once: one thing, one alert of each sort; a second thing a moment later keeps quiet, and may ring afterwards"""
    g = Game({"cueFlash": "all", "cueSpeak": "all", "cueRumble": True, "cueRumbleFor": "all", "look.herb.sound": "ping", "look.ore.sound": "chime"})
    g.stub.pad = True
    g.stub.sounds = g.lua.table()
    felt = lambda: (len(list(g.stub.sounds.values())), len(list(g.stub.spoken.values())), sum(1 for k in g.stub.rumbles.keys() if isinstance(k, int)))
    g.point("Peacebloom", 1618)
    assert felt() == (1, 1, 1)
    g.run(0.2)
    g.point("Tin Vein", 1732, MINE)
    assert felt() == (1, 1, 1)
    g.run(1)
    g.point("Peacebloom", 1618)
    g.point("Tin Vein", 1732, MINE)
    assert felt() == (2, 2, 2), felt()


def c81():
    """the lure: told once as its last minute begins, and once when it has run out; nothing without one, for an old one, or switched off"""
    g = Game()
    def cast(left):
        g.stub.lure = left and left * 1000
        g.chat()
        g.cast()
        return g.chat()
    assert [cast(s) for s in (None, 300, 70)] == ["", "", ""]
    assert "Your lure runs out in 45 seconds" in cast(45) and cast(20) == ""
    assert "Your lure has run out" in cast(None) and cast(None) == ""
    cast(300)
    g.stub.time += 3000
    assert cast(None) == ""
    g.ns.Set("fishLure", False)
    assert cast(30) == ""


FISHING = """
    STUB.loot = {}
    function GetNumLootItems() return #STUB.loot end
    function GetLootSlotInfo(i) local l = STUB.loot[i] return l.icon, l.name, l.n or 1, nil, 1, false, false, nil, true end
    function IsFishingLoot() return STUB.fished == true end
"""


def c82():
    """what the line brings in is counted, once though the window speaks twice, with coins left out; a corpse's loot is not fish"""
    g = Game(before=FISHING)
    fish = {"icon": 1, "name": "Raw Brilliant Smallfish"}
    g.cast([fish])
    g.cast([dict(fish, n=2), {"icon": 2, "name": "12 Copper", "n": 0}])
    g.cast()
    g.stub.Fire("LOOT_READY")
    assert tally(g) == {"Raw Brilliant Smallfish": 3}, tally(g)
    assert "3 fished up: Raw Brilliant Smallfish 3" in g.slash("today")
    assert g.ns.TallyRows()[1].text == "Raw Brilliant Smallfish (Fishing): 3, in The Barrens", g.ns.TallyRows()[1].text


def c83():
    """casts, and how many brought something"""
    g = Game(before=FISHING)
    for catch in ([{"icon": 1, "name": "Raw Longjaw Mud Snapper"}], None, None, [{"icon": 1, "name": "Raw Longjaw Mud Snapper"}]):
        g.cast(catch)
    assert "4 casts, 2 with a catch." in g.slash("today")
    g.stub.Fire("PLAYER_ENTERING_WORLD", True, False)
    g.cast()
    assert "1 cast, 0 with a catch." in g.slash("today")


THREAT = """
    STUB.mobs, STUB.group, STUB.role = {}, true, 'DAMAGER'
    local guid, name, level, class = UnitGUID, UnitName, UnitLevel, UnitClassification
    function UnitGUID(u) local m = STUB.mobs[u] if m then return m.guid end return guid(u) end
    function UnitName(u) local m = STUB.mobs[u] if m then return m.name end return name(u) end
    function UnitLevel(u) local m = STUB.mobs[u] if m then return m.level or 20 end return level(u) end
    function UnitClassification(u) local m = STUB.mobs[u] return m and m.elite and 'elite' or 'normal' end
    function UnitThreatSituation(_, u) local m = STUB.mobs[u] return m and m.status end
    function UnitExists(u) return STUB.mobs[u] ~= nil end
    function IsInGroup() return STUB.group end
    function UnitGroupRolesAssigned() return STUB.role end
"""


def threat(g, n, status, name="Kobold Vermin", **more):
    """Enemy n's threat is this now."""
    g.stub.mobs["nameplate%d" % n] = g.lua.table_from({"guid": "Creature-0-1-1-1-6-%d" % n, "name": name, "status": status, **more})
    g.stub.Fire("UNIT_THREAT_LIST_UPDATE", "nameplate%d" % n)


def felt(g):
    """Rumbles so far, and sounds."""
    return sum(1 for k in g.stub.rumbles.keys() if isinstance(k, int)), len(list(g.stub.sounds.values()))


def c84():
    """one light rumble as you come near to pulling it, before the two that say you have; not as the tank, not alone, not when it has just left you"""
    g = Game({"threatSoon": True}, before=THREAT)
    g.stub.pad = True
    threat(g, 1, 0)
    assert felt(g)[0] == 0
    threat(g, 1, 1)
    threat(g, 1, 1)
    assert felt(g)[0] == 1 and abs(g.stub.rumbles[1][2] - 0.32) < 1e-6
    g.stub.time += 5
    threat(g, 1, 3)
    threat(g, 1, 1)
    assert felt(g)[0] == 1
    for role, group in (("TANK", True), ("DAMAGER", False)):
        g.stub.Fire("PLAYER_REGEN_ENABLED")
        g.stub.time += 5
        g.stub.role, g.stub.group = role, group
        threat(g, 1, 1)
        assert felt(g)[0] == 1, role


def c85():
    """the enemy's name on the screen for a moment; one whose name the game keeps is an enemy"""
    g = Game({"threatName": True}, before=THREAT)
    threat(g, 1, 3)
    s = g.ns.ScreenShout
    assert s.shown and s.words.text == "Kobold Vermin attacks you"
    g.run(0.5)
    assert s.alpha == 1
    g.run(1.5)
    assert not s.shown
    threat(g, 2, 3, g.stub.SECRET)
    assert s.words.text == "An enemy attacks you" and felt(g) == (0, 0)


def c86():
    """a tank is told when an enemy turns to another; not when it dies, and nobody else is"""
    def lose(role, status):
        g = Game({"threatLost": True, "threatSound": "ping", "threatName": True}, before=THREAT)
        g.stub.role = role
        g.stub.sounds = g.lua.table()
        threat(g, 1, 3)
        g.stub.time += 5
        g.stub.sounds = g.lua.table()
        threat(g, 1, status)
        return felt(g)[1], g.ns.ScreenShout and g.ns.ScreenShout.words.text
    assert lose("TANK", 0) == (1, "Kobold Vermin has turned from you") and lose("TANK", 1)[0] == 1
    assert lose("TANK", None)[0] == 0 and lose("DAMAGER", 0)[0] == 0


def c87():
    """the edge flashes red with the alert, alone if it is all you want; the preview shows it and does not complain of a gamepad"""
    g = Game({"threatFlash": True}, before=THREAT)
    threat(g, 1, 3)
    f = g.ns.ScreenFlash
    assert f.shown and tuple(f.light.colour.values()) == (1, 0.15, 0.1)
    g.run(2)
    assert not f.shown
    assert "No gamepad" not in g.press("Preview Threat Alert") and f.shown


def c88():
    """no alert for one ten levels below you; an elite, a boss whose level is hidden, and one nearer your level still alert"""
    def alerts(**mob):
        g = Game({"threatWeak": True, "threatSound": "ping"}, before=THREAT + "STUB.level = 40")
        g.stub.sounds = g.lua.table()
        threat(g, 1, 3, **mob)
        return felt(g)[1]
    assert [alerts(level=30), alerts(level=31), alerts(level=5, elite=True), alerts(level=-1)] == [0, 1, 1, 1]


def c89():
    """speech goes down with the music if you like, and is put back; off, it is left alone"""
    for speech, want in ((True, "0.00"), (False, "0.9")):
        g = Game({"fishLoud": True, "fishSpeech": speech}, before="""
            CV = { Sound_DialogVolume = '0.9', Sound_MusicVolume = '0.8', Sound_SFXVolume = '0.5', Sound_AmbienceVolume = '0.4', Sound_EnableSFX = '1' }
            local get, set = GetCVar, SetCVar
            function GetCVar(n) if CV[n] then return CV[n] end return get(n) end
            function SetCVar(n, v) if CV[n] then CV[n] = v return end return set(n, v) end
        """)
        g.stub.Fire("UNIT_SPELLCAST_CHANNEL_START", "player", None, 7620)
        assert g.G.CV.Sound_DialogVolume == want and g.G.CV.Sound_MusicVolume == "0.00"
        g.stub.Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", None, 7620)
        g.afters()
        assert g.G.CV.Sound_DialogVolume == "0.9" and g.G.CV.Sound_MusicVolume == "0.8"


def c90():
    """an hour's fishing and a fight in between: every cast counted, the volumes as they were, one alert for a pack, and no problem said"""
    g = Game({"fishLoud": True, "threatSound": "ping", "threatName": True, "threatFlash": True, "threatSoon": True}, before=FISHING + THREAT)
    g.stub.pad = True
    for i in range(150):
        g.stub.lure = (600 - (i * 24) % 620) * 1000 if (i * 24) % 620 < 600 else None
        g.cast([{"icon": 1, "name": "Raw Smallfish"}] if i % 3 else None, 20)
        g.stub.time += 4
        g.afters()
        if i == 70:
            g.stub.sounds = g.lua.table()
            for n in range(1, 9):
                threat(g, n, 1)
                threat(g, n, 3)
            assert felt(g)[1] == 1
            for n in range(1, 9):
                threat(g, n, None)
            g.stub.Fire("PLAYER_REGEN_ENABLED")
    said = g.slash("today")
    assert "100 fished up" in said and "150 casts, 100 with a catch" in said, said
    assert len(list(g.G.PatchwerkForever_Thread_SparkleDB.fishWas.values())) == 0


def c91():
    """where the game closes the waypoint from the start there are no settings for it, no frame looks for it, nine previews stand in the row, and a shared look from a game that has it still fits"""
    g = Game(before="C_Navigation = nil")
    assert not [d.key for d in g.ns.settings.values() if d.key and "waypoint" in d.key]
    assert "Waypoint" not in list(g.stub.headers.values()) and "Waypoint: not available: from patch 1.60.2" in g.slash("status")
    g.press("Preview All Types")
    assert len([f for f in g.stub.frames.values() if f.px is not None and f.py == 160]) == 9
    for button in ("Apply Bright Preset", "Apply Themed Preset", "Apply Subtle Preset", "Color Blind Friendly Colors", "Save Look 1", "Use Look 1", "Share Your Looks"):
        g.press(button)
    text = Game(before="C_Navigation = { GetFrame = function() end }").ns.LookText()
    assert "waypoint=" in text and g.ns.LookFrom(text)
    g.run(2)


def c92():
    """/sparkle off and on, and the key for both; the game's own settings are put back with it"""
    g = Game(before="CV0 = GetCVar('SoftTargetNameplateInteract')")
    g.point("Peacebloom", 1618)
    assert "Sparkles are off" in g.slash("off") and g.mark() is None and g.G.GetCVar("SoftTargetNameplateInteract") == g.G.CV0
    assert "Sparkles are on." in g.slash("on") and g.mark() and g.G.GetCVar("SoftTargetNameplateInteract") == "1"
    g.G.PatchwerkForever_Thread_Sparkle_Switch()
    assert g.mark() is None
    g.G.PatchwerkForever_Thread_Sparkle_Switch()
    assert g.mark()


def c93():
    """two more keys: the nearest passed chest onto My Route, and what is in front of you, in chat and aloud"""
    g = Game()
    passing(g, "Battered Chest", 2843, 0.0, "Cursor_LootAll")
    g.chat()
    g.G.PatchwerkForever_Thread_Sparkle_Route()
    assert '"Chest: Battered Chest" added to My Route.' in g.chat()
    g.G.PatchwerkForever_Thread_Sparkle_Say()
    assert "Nothing in front of you" in g.chat()
    g.skills(ore=40)
    g.point("Tin Vein", 1732, MINE)
    g.G.PatchwerkForever_Thread_Sparkle_Say()
    assert "Tin Vein, Ore. Ore craft 65 (you have 40)." in g.chat() and g.stub.spoken[1] == "Tin Vein, Ore. Ore craft 65 (you have 40)."


def c94():
    """/sparkle check: nothing in the way, or each thing that is, with what to do; a game setting found off is turned on"""
    g = Game()
    assert "Nothing is in the way" in g.slash("check")
    g.G.SetCVar("SoftTargetNameplateInteract", "0")
    assert "SoftTargetNameplateInteract was off. It is on again now." in g.slash("check") and g.G.GetCVar("SoftTargetNameplateInteract") == "1"
    for key, value, want in (("sparkle", False, "Type /sparkle on."), ("sparkleKeyboard", False, "for a gamepad only"), ("look.ore.show", False, "Turned off: Ore."),
                             ("sparkleCorpse", False, "Turned off: Corpses With Loot."), ("look.herb.effect", "none", "the name only: Herbs."), ("sparkleCannot", "hide", "cannot gather them: herbs.")):
        g = Game({key: value})
        g.skills(ore=5)
        said = g.slash("check")
        assert want in said, (key, said)
    g = Game()
    g.point("Mailbox", 32349, "Cursor_Interact_64")
    g.slash("ignore")
    said = g.slash("check")
    assert "1 object on the ignore list" in said and "Mailbox (Other Object): not sparkling" in said, said


def c95():
    """one line at the very first login, never again, and never to who had Sparkle before"""
    def greeted(saved=None):
        g = Game(saved=saved, login=False)
        g.stub.Fire("PLAYER_LOGIN")
        said = g.chat()
        g.stub.Fire("PLAYER_LOGIN")
        assert g.chat() == ""
        return "Come up to an herb" in said
    assert greeted() is True
    assert greeted("{ greeted = true }") is False and greeted("{ settings = { nameSize = 14 } }") is False and greeted("{ passed = {} }") is False


def c96():
    """a German game: kinds by number, professions, tools and locks in German, passed and counted by their German names"""
    g = Game(before="""
        STUB.locale = 'deDE'
        LOCKED = 'Verschlossen'
        C_Spell = C_Spell or {}
        C_Spell.GetSpellName = function(id) return ({ [2366] = 'Kraeutersammeln', [2575] = 'Bergbau', [8613] = 'Kuerschnerei' })[id] end
        C_Item.GetItemNameByID = function(id) return ({ [2901] = 'Spitzhacke', [7005] = 'Kuerschnermesser' })[id] end
    """)
    g.stub.bag[2901] = None
    g.point("Friedensblume", 1618, None)
    assert g.mark().kind == "herb" and g.words() == ("Friedensblume", "|cffff6a5cKraeutersammeln 1|r"), g.words()
    g.lua.execute("GetProfessionInfo = function() return 'Bergbau', 1, 40, 300, 2, 0, 186, 0 end function GetProfessions() return 1 end")
    g.stub.Fire("SKILL_LINES_CHANGED")
    g.point("Zinnader", 1732, None)
    assert "Bergbau 65 (you have 40)" in g.words()[1] and "No Spitzhacke" in g.words()[1], g.words()
    g.point("Ramponierte Schliesskiste", 179486, "Cursor_LootAll", tips=[{"leftText": "Ramponierte Schliesskiste"}, {"leftText": "Verschlossen"}])
    assert "Verschlossen" in g.words()[1]
    passing(g, "Eisenvorkommen", 1735, 0.0, None)
    assert "Eisenvorkommen (Ore), 0 yd, needs Bergbau 125" in g.slash("passed"), g.slash("passed")


def c97():
    """every key in Bindings.xml has a name and a function that runs; every setting and button a name and a description; each page a heading line; the text box a button to press"""
    import re
    g = Game()
    xml = open(os.path.join(ADDONS, SPARKLE, "Bindings.xml"), encoding="utf-8").read()
    names = re.findall(r'<Binding name="(\w+)"', xml)
    assert len(names) == 4 and xml.count('category="BINDING_CATEGORY_PatchwerkForever"') == 4
    for name, fn in zip(names, re.findall(r"then (\w+)\(\) end", xml)):
        assert g.G["BINDING_NAME_" + name] and g.G[fn], name
        g.G[fn]()
        g.chat()
    voiced = {d.page for d in g.ns.settings.values() if d.voice}
    for d in g.ns.settings.values():
        if not (d.voice or d.header):
            assert d.name and d.desc and len(d.desc) > 12, (d.key, d.name)
            assert not d.page or d.page in voiced, d.page
    g.press("Share Your Looks")
    box = g.G.PatchwerkForeverSparkleLooks
    box.done.scripts.OnClick(box.done)
    assert not box.shown


def c98():
    """an evening: a thousand things come upon and a quarter gathered; the memory it holds grows by little, and a frame of any effect makes no garbage to speak of"""
    g = Game({"wispName": True, "look.herb.effect": "stardust", "sparkleRing": True}, before=LOOT + "collectgarbage('collect')")
    held = lambda: g.lua.eval("(function() collectgarbage('collect') collectgarbage('collect') return collectgarbage('count') end)()")
    def hour(n, first):
        for i in range(n):
            g.stub.player.x, g.stub.player.y, g.stub.player.map = float((first + i) % 97) * 50, 0.0, 1
            name, entry, cursor = (("Peacebloom", 1618, HERBS), ("Tin Vein", 1732, MINE), ("Battered Chest", 2843, "Cursor_LootAll"))[i % 3]
            g.point(name, entry, cursor, serial=str(first + i))
            g.stub.time += 2
            if i % 4 == 0:
                g.gather(name)
                loot(g, {"icon": i % 9, "name": "Thing"})
                g.run(0.3, 0.1)
            g.point()
            g.stub.time += 10
        g.afters()
        g.lua.execute("STUB.messages, STUB.spoken, STUB.sounds = {}, {}, {}")
        g.said = 0
    start = time.time()
    hour(500, 0)
    before = held()
    hour(500, 500)
    grown = held() - before
    assert grown < 60, "%d KB more after the second half" % grown
    assert time.time() - start < 20
    for effect in list(g.ns.EFFECTS.keys()):
        g.ns.Set("look.herb.effect", effect)
        g.point("Peacebloom", 1618)
        used = g.lua.eval("""function(m)
            -- (the pictures' own functions here write down what they are told; the game's do not)
            for _, p in pairs(m.parts) do
                for _, fn in ipairs({ 'SetPoint', 'ClearAllPoints', 'SetTexCoord', 'SetSize', 'SetAlpha', 'SetRotation', 'SetVertexColor', 'Show', 'Hide' }) do
                    if p[fn] then p[fn] = function() end end
                end
            end
            m.scripts.OnUpdate(m, 0.016)
            collectgarbage('collect') collectgarbage('stop')
            local was = collectgarbage('count')
            for i = 1, 200 do m.scripts.OnUpdate(m, 0.016) end
            local used = collectgarbage('count') - was
            collectgarbage('restart')
            return used
        end""")(g.mark())
        assert used < 8, "%s: %.0f KB of garbage in 200 frames" % (effect, used)


def c99():
    """the README tells of every command the addon lists and every key and page, names no setting there is not, and counts the effects right"""
    import re
    g = Game()
    readme = open(os.path.join(ADDONS, SPARKLE, "README.md"), encoding="utf-8").read()
    listed = set(re.findall(r"/sparkle (\w+)", g.slash(""))) - {"or"}
    told = set(re.findall(r"/sparkle (\w+)", readme)) | set(re.findall(r" / `(\w+)", readme))
    assert listed <= told, listed - told
    for word in told - {"passed", "look", "ignore"}:
        assert "Sparkle commands" not in g.slash(word), word
        g.ns.Set("sparkle", True)
    names = {str(d.name) for d in g.ns.settings.values() if d.name} | {str(d.page) for d in g.ns.settings.values() if d.page}
    for page in {str(d.page) for d in g.ns.settings.values() if d.page}:
        assert "**" + page + "**" in readme, page
    for key in (v for k, v in g.G.items() if str(k).startswith("BINDING_NAME_PATCHWERKFOREVER_SPARKLE")):
        assert "**" + str(key) + "**" in readme, key
    assert len([e for e in g.ns.EFFECTS.keys() if e != "none"]) == 21 and "Twenty-two effects" in readme
    lower = {n.lower() for n in names}
    elsewhere = {"enable interact key", "mark the way ahead", "waypoint", "quest corpse", "show", "dim", "hide", "motion", "alerts", "fishing", "threat", "corpses", "hiding", "the name", "ooh. shiny."}
    unknown = [b for b in re.findall(r"\*\*([A-Z][^*]+)\*\*", readme) if re.fullmatch(r"([A-Z][\w']*)( [A-Z/][\w']*){2,}", b)
               and b.lower() not in lower and b.lower() not in elsewhere and b not in {str(v) for k, v in g.G.items() if str(k).startswith("BINDING_NAME")}]
    import glob
    code = "".join(open(f, encoding="utf-8").read() for f in glob.glob(os.path.join(ADDONS, SPARKLE, "*.lua")))
    unknown = [u for u in unknown if u not in code]      # (a button in a list, a choice in a menu)
    assert not unknown, unknown


def c100():
    """one sitting, with everything turned on: login, walking, gathering, a dungeon, a fight, fishing, a broken-off cast, full bags, options and every button, off and on, logout; no problem said, nothing left showing, the game's settings as they were"""
    before = "CV0 = { GetCVar('SoftTargetNameplateInteract'), GetCVar('SoftTargetIconGameObject'), GetCVar('SoftTargetInteract') }"
    g = Game(before=FISHING + THREAT + before)
    on = [d for d in g.ns.settings.values() if d.key and not d.key.startswith(("look.", "fontless"))]
    for d in on:
        if d.default is False:
            g.ns.Set(d.key, True)
        elif d.choices:
            g.ns.Set(d.key, list(d.choices.values())[-1][1])
    g.ns.Set("sparkleCannot", "dim")
    g.stub.pad = True
    g.skills(herb=40, ore=70)
    effects = sorted(g.ns.EFFECTS.keys())
    for i in range(len(effects) * 3):
        g.stub.player.x, g.stub.player.y, g.stub.player.map = float(i * 30), 0.0, 1
        name, entry, cursor = (("Peacebloom", 1618, HERBS), ("Iron Deposit", 1735, MINE), ("Battered Chest", 2843, "Cursor_LootAll"), ("Mailbox", 32349, "Cursor_Interact_64"))[i % 4]
        g.ns.Set("look.herb.effect", effects[i % len(effects)])
        g.point(name, entry, cursor, serial=str(i))
        g.run(0.3, 0.05)
        if i % 3 == 0:
            g.gather(name, ends="SUCCEEDED" if i % 2 == 0 else "INTERRUPTED")
        g.stub.free = i % 5
        # (every tenth in a dungeon, where Hide In Instances keeps it dark)
        g.stub.instance = i % 10 == 9
        if g.stub.instance:
            g.point(name, entry, cursor, serial="in%d" % i)
            assert g.mark() is None, "a sparkle in a dungeon"
        g.point()
        g.stub.instance = False
        g.run(0.4, 0.1)
        g.stub.time += 3
    g.cast([{"icon": 1, "name": "Raw Smallfish"}])
    threat(g, 1, 1)
    threat(g, 1, 3)
    g.stub.time += 5
    threat(g, 1, 0)
    for b in list(g.stub.buttons.values()):
        g.press(b.name)
        g.run(0.1, 0.05)
    for word in ("", "status", "check", "debug", "today", "passed", "passed all", "list", "wisp", "off", "on"):
        g.slash(word)
    assert g.ns.Get("sparkle")
    g.point("Peacebloom", 1618)
    g.point()
    for _ in range(4):
        g.afters()
    g.run(12, 0.1)
    assert g.mark() is None and g.ns.WispsInAir()[0] == 0
    assert not (g.ns.ScreenFlash and g.ns.ScreenFlash.shown) and not (g.ns.ScreenShout and g.ns.ScreenShout.shown)
    g.stub.Fire("PLAYER_LOGOUT")
    now = [g.G.GetCVar(n) for n in ("SoftTargetNameplateInteract", "SoftTargetIconGameObject", "SoftTargetInteract")]
    assert now == list(g.G.CV0.values()), now


def main(only):
    todo = sorted((int(n[1:]), f) for n, f in globals().items() if n[0] == "c" and n[1:].isdigit())
    if only:
        todo = [t for t in todo if t[0] in only]
    failed, start = 0, time.time()
    for n, check in todo:
        try:
            check()
            if only:
                print("  cycle %d, %s" % (n, check.__doc__))
        except Exception:
            failed += 1
            print("  cycle %d FAILED, %s" % (n, check.__doc__))
            traceback.print_exc()
    print("Sparkle's cycles: %s  (%d checks, %.0f s)" % ("%d failed." % failed if failed else "all passed.", len(todo), time.time() - start))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main([int(a) for a in sys.argv[1:]]))
