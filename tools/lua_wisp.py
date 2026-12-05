"""Run Sparkle (Thread)'s loot wisp outside the game, on the base, against the stand-in for the game
(wowstub.lua) with what it needs added to it.

    python lua_wisp.py

Plays: items going into your bags from a loot window, from a herb you were sparkling on, from a
merchant (no wisp), and many at once; the wisp disabled, its preview and /sparkle wisp. It fails loudly
on any Lua error.

What this proves: the addon's own code runs and does sensible things with the stand-in's answers.
What it cannot prove: that the wisp looks right. That is for the game.
"""
import os

try:
    from lupa.lua51 import LuaRuntime
except ImportError:
    from lupa import LuaRuntime

HERE = os.path.dirname(os.path.abspath(__file__))
ADDONS = os.path.normpath(os.path.join(HERE, "..", "addons"))
BASE = "PatchwerkForever"
SPARKLE = "PatchwerkForever_Thread_Sparkle"

# what the stand-in lacks for this
MORE = r"""
date = os.date
STUB.sounds = 0
SOUNDKIT = { READY_CHECK = 8960, RAID_WARNING = 8959, IG_QUEST_LIST_COMPLETE = 619, LEVELUPSOUND = 888 }
function PlaySound(id) assert(type(id) == 'number') STUB.sounds = STUB.sounds + 1 end
"""


def toc_files(folder, name):
    for line in open(os.path.join(folder, name + ".toc"), encoding="utf-8"):
        line = line.strip()
        if line.endswith(".lua"):
            yield os.path.join(folder, *line.split("\\"))


def main():
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(open(os.path.join(HERE, "wowstub.lua"), encoding="utf-8").read())
    lua.execute(MORE)
    meta = {}
    for addon in (BASE, SPARKLE):
        meta[addon] = {}
        for line in open(os.path.join(ADDONS, addon, addon + ".toc"), encoding="utf-8"):
            if line.startswith("## ") and ":" in line:
                key, value = line[3:].split(":", 1)
                meta[addon][key.strip()] = value.strip()
    lua.globals().C_AddOns.GetAddOnMetadata = lambda name, field: meta.get(name, {}).get(field)
    lua.execute("""
        function print(...)
            local out = {}
            for i = 1, select('#', ...) do out[#out + 1] = tostring((select(i, ...))) end
            STUB.messages[#STUB.messages + 1] = table.concat(out, ' ')
        end
        tinsert = table.insert
    """)
    load = lua.eval("function(code, name, addon, ns) return assert(loadstring(code, name))(addon, ns) end")
    stub = lua.globals().STUB
    tables = {}
    for addon in (BASE, SPARKLE):
        tables[addon] = lua.table()
        for path in toc_files(os.path.join(ADDONS, addon), addon):
            load(open(path, encoding="utf-8").read(), "@" + addon + "/" + os.path.basename(path), addon, tables[addon])
        stub.Fire("ADDON_LOADED", addon)
    sparkle = tables[SPARKLE]
    assert sparkle.linked, "Sparkle did not join the base"
    sparkle_slash = lua.globals().SlashCmdList.PATCHWERKFOREVER_SPARKLE
    said = [0]

    def chat():
        new = list(stub.messages.values())[said[0]:]
        said[0] += len(new)
        for text in new:
            print("      chat: " + text.replace("|cff4dd2ff", "").replace("|cffffe680", "").replace("|cff66ff80", "")
                  .replace("|cffff6666", "").replace("|r", ""))
        problems = [t for t in new if "a problem" in t.lower() or "error" in t.lower()]
        assert not problems, problems
        return " / ".join(new)

    def run(seconds):                  # that long of the game, frame by frame
        for _ in range(int(seconds / 0.016) + 1):
            stub.time += 0.016
            stub.Frame()

    def step(label):
        print("  " + label)

    stub.player.x, stub.player.y, stub.player.map = -442.0, -2598.0, 1
    stub.Fire("PLAYER_LOGIN")
    stub.Fire("PLAYER_ENTERING_WORLD", True, False)
    chat()
    pages = sorted(stub.pages.keys())
    assert "Sparkle (Thread) > Loot Wisps" in pages, pages
    on = lambda page: [s for s in stub.settings.values() if s.page == page]
    assert len(on("Sparkle (Thread) > Loot Wisps")) == 11, len(on("Sparkle (Thread) > Loot Wisps"))

    # ------------------------------------------------------------------ the loot wisp
    step("an item from a loot window flies from the window to its bag, and the bag glows")
    G = lua.globals()
    G.LootFrame = G.CreateFrame("Frame")
    G.LootFrame.cx, G.LootFrame.cy = 300, 400
    G.CharacterBag1Slot = G.CreateFrame("Frame")
    G.CharacterBag1Slot.cx, G.CharacterBag1Slot.cy = 900, 40
    G.MainMenuBarBackpackButton = G.CreateFrame("Frame")
    G.MainMenuBarBackpackButton.cx, G.MainMenuBarBackpackButton.cy = 960, 40
    stub.Fire("LOOT_OPENED")
    stub.Fire("ITEM_PUSH", 2, 134400)
    assert sparkle.WispsInAir() == (1, 0), sparkle.WispsInAir()
    run(0.3)
    run(1.2)
    assert sparkle.WispsInAir() == (0, 0), "the wisp did not land and go: %s" % (sparkle.WispsInAir(),)
    stub.Fire("LOOT_CLOSED")
    chat()

    step("from the herb the sparkle was on, in the herb's colour; none from a merchant")
    stub.time += 10                                         # (the loot window is long closed)
    sparkle.spot = lua.table_from({"x": 520.0, "y": 300.0, "kind": "herb", "time": stub.time - 1})
    stub.Fire("ITEM_PUSH", 0, 134401)
    assert sparkle.WispsInAir() == (1, 0)
    run(1.5)
    stub.time += 10
    stub.Fire("MERCHANT_SHOW")
    stub.Fire("ITEM_PUSH", 0, 134402)
    assert sparkle.WispsInAir() == (0, 0), "a wisp for an item bought"
    sparkle.Set("wispWhen", "all")
    stub.Fire("ITEM_PUSH", 0, 134402)
    assert sparkle.WispsInAir() == (1, 0), "no wisp for an item bought with Every item"
    run(1.5)
    sparkle.Set("wispWhen", "loot")
    stub.Fire("MERCHANT_CLOSED")
    stub.Fire("ITEM_PUSH", 0, 134402)
    assert sparkle.WispsInAir() == (0, 0), "a wisp for an item that came from nowhere"

    step("twelve items at once: eight fly, four wait their turn, all land")
    stub.Fire("LOOT_OPENED")
    for i in range(12):
        stub.Fire("ITEM_PUSH", i % 5, 134400 + i)
    assert sparkle.WispsInAir() == (8, 4), sparkle.WispsInAir()
    run(4)
    assert sparkle.WispsInAir() == (0, 0), sparkle.WispsInAir()
    stub.Fire("LOOT_CLOSED")

    step("disabled: none; the preview and /sparkle wisp still work")
    stub.time += 10
    sparkle.Set("wisp", False)
    stub.Fire("LOOT_OPENED")
    stub.Fire("ITEM_PUSH", 0, 134400)
    assert sparkle.WispsInAir() == (0, 0)
    stub.Fire("LOOT_CLOSED")
    sparkle_slash("wisp")
    assert "disabled" in chat()
    run(1.5)
    sparkle.Set("wisp", True)
    G.MainMenuBarBackpackButton.shown = False               # (a UI with no bag bar: the corner)
    sparkle.WispTest()
    run(1.5)
    assert sparkle.WispsInAir() == (0, 0)
    chat()
    print("all steps ran")


if __name__ == "__main__":
    main()
