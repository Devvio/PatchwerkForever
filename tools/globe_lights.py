"""The places that are lit at night, for Globe (Thread) to show on the night side (Sky.lua: the lights).

    python globe_lights.py      writes addons/PatchwerkForever_Thread_Globe/Lights.lua

What it reads: world/globe_areas_<map>.npz, the game's area of each 33-yard chunk of a continent (as
tools/globe_art.py keeps them), and the areas' English names from the addon's Zones.lua. Nothing of the game's
own files is read here.

What it writes: for each place in PLACES below, the middle of its chunks (world x, y) and how far it reaches
(yards: the radius of a circle as large as it), with its kind. The places are chosen by hand, by name: what is
lit and in what colour is a matter of knowing the world, not of anything in its files. A name the areas do not
have stops the run, so a misspelt one cannot pass.

    city     a capital: a wide, bright glow
    town     a town, a village, a keep or a camp people live in: a lamp-lit glow
    fire     lava, a volcano, a burning place: red and orange
    fel      demon fire and the scars it left: a sick green
    arcane   magic that shines of itself: violet
    dream    the Great Trees' portals to the Emerald Dream: a green of leaves
"""
import math
import os
import re

import numpy as np

from globe_art import ADDON, TILE, WORLD

EDGE = 32 * TILE              # the world's edge, yards from its middle (64 tiles across)
CHUNK = TILE / 16             # yards to a chunk
NEAR = 40                     # chunks: areas of one name further apart than this are places of their own
REACH = {                     # the least and the most a place of each kind reaches (yards)
    "city": (260, 620), "town": (90, 230), "fire": (130, 520), "fel": (120, 480), "arcane": (110, 300),
    "dream": (110, 260),
}

# By continent, by kind: each place an area's name, a zone's number (the chunks of it that are of no smaller
# place), or (name to write, [names and numbers]) for one place made of several areas.
PLACES = {
    0: {
        "city": [("Stormwind City", [1519]), ("Ironforge", ["Gates of Ironforge"]),
                 ("Undercity", ["Ruins of Lordaeron"]), "Gilneas City"],
        "town": ["Goldshire", "Lakeshire", "Darkshire", "Sentinel Hill", "Moonbrook", "Westfall Lighthouse",
                 "Eastvale Logging Camp", "Raven Hill", "Booty Bay", "Grom'gol Base Camp", "Rebel Camp",
                 "Nesingwary's Expedition", "Stonard", "The Harborage", "Nethergarde Keep", "Kargath",
                 "Thorium Point", "Morgan's Vigil", "Kharanos", "Brewnall Village", "Steelgrill's Depot",
                 "Thelsamar", "Algaz Station", "Menethil Harbor", "Dun Modr", "Southshore", "Tarren Mill",
                 "Durnholde Keep", "Ravenholdt Manor", "Strahnbrad", "Hammerfall", "Refuge Pointe",
                 "Stromgarde Keep", "Aerie Peak", "Wildhammer Keep", "Quel'Danil Lodge", "Revantusk Village",
                 "Brill", "Deathknell", "The Sepulcher", "Pyrewood Village", "Ambermill", "The Bulwark",
                 "Chillwind Camp", "Hearthglen", "Light's Hope Chapel", "Tyr's Hand", "New Avalon",
                 "The Farstrider Lodge", "Powderfuse Port"],
        "fire": ["The Cauldron", "Blackrock Mountain", "The Sea of Cinders", "Firewatch Ridge",
                 "Ruins of Thaurissan", "The Pillar of Ash", "Draco'dar", "Flame Crest", "Blackrock Stronghold",
                 "Stratholme"],
        "fel": ["The Tainted Scar", "The Dark Portal", "Rise of the Defiler"],
        "arcane": ["Dalaran", "Karazhan"],
        "dream": ["Twilight Grove", "Seradane"],
    },
    1: {
        "city": [("Orgrimmar", [1637]),
                 ("Thunder Bluff", [1638, "Elder Rise", "Spirit Rise", "Hunter Rise"]),
                 ("Darnassus", [1657, "Cenarion Enclave", "Craftsmen's Terrace", "Tradesmen's Terrace",
                                "Warrior's Terrace", "The Temple Gardens"])],
        "town": ["Razor Hill", "Sen'jin Village", "Tiragarde Keep", "Far Watch Post", "The Crossroads", "Ratchet",
                 "Camp Taurajo", "Northwatch Hold", "Honor's Stand", "Bael Modan", "Mor'shan Base Camp",
                 "Bloodhoof Village", "Camp Narache", "Sun Rock Retreat", "Stonetalon Peak", "Malaka'jin",
                 "Astranaar", "Splintertree Post", "Zoram'gar Outpost", "Forest Song", "Raynewood Retreat",
                 "Silverwind Refuge", "Maestra's Post", "Warsong Lumber Camp", "Warsong Labor Camp", "Auberdine",
                 "Dolanaar", "Aldrassil", "Rut'theran Village", "Nijel's Point", "Shadowprey Village",
                 "Ghost Walker Post", "Freewind Post", "Whitereach Post", "Thalanaar", "Gadgetzan",
                 "Steamwheedle Port", "Mirage Raceway", "Theramore Isle", "Brackenwall Village", "Shady Rest Inn",
                 "Swamplight Manor", "Camp Mojache", "Feathermoon Stronghold", "Marshal's Refuge", "Cenarion Hold",
                 "Valor's Rest", "Everlook", "Starfall Village", "Nighthaven", "Bloodvenom Post",
                 "Talonbranch Glade", "Emerald Sanctuary", "Timbermaw Hold", "Valormok", "Talrendis Point",
                 "Thalassian Base Camp"],
        "fire": ["Fire Plume Ridge", "Scalding Ridge", "The Den of Flame", "The Charred Vale"],
        "fel": ["Jaedenar", "Shatter Scar Vale", "Felfire Hill", "Demon Fall Canyon", "Demon Fall Ridge",
                "Fire Scar Shrine", "Felblood Scar", "Mannoroc Coven", "Darkwhisper Gorge"],
        "arcane": ["Moonwell", "Mazthoril", "The Crystal Vale"],
        "dream": ["Bough Shadow", "Dream Bough"],
    },
    2991: {
        "city": ["Valanaar"],
        "town": ["Valanaar Skydocks", "Shen'dar Village", "Thendal Village", "Falaath Village",
                 "Fairweather Stables"],
        "arcane": ["Sanctum of Storms"],
    },
}
KINDS = ("city", "town", "fire", "fel", "arcane", "dream")


def area_names():
    """The areas' numbers by English name (a name may be of several areas), from the addon's Zones.lua."""
    with open(os.path.join(ADDON, "Zones.lua"), encoding="utf-8") as f:
        text = f.read()
    text = text[text.rindex("ns.AREAS"):]
    by_name = {}
    for number, name in re.findall(r"\[(\d+)\] = '((?:[^'\\]|\\.)*)'", text):
        by_name.setdefault(name.replace("\\'", "'").strip(), []).append(int(number))
    return by_name


def groups_of(area, numbers):
    """The chunks of these areas (rows, columns), in groups NEAR apart at most: one place each."""
    groups = []
    for number in numbers:
        ys, xs = np.nonzero(area == number)
        if len(ys) == 0:
            continue
        for g in groups:
            if math.hypot(g[0].mean() - ys.mean(), g[1].mean() - xs.mean()) <= NEAR:
                g[0], g[1] = np.concatenate([g[0], ys]), np.concatenate([g[1], xs])
                break
        else:
            groups.append([ys, xs])
    return groups


def lights_of(map_id, by_name):
    area = np.load(os.path.join(WORLD, "globe_areas_%d.npz" % map_id))["area"]
    lights = []
    for kind in KINDS:
        for place in PLACES[map_id].get(kind, []):
            name, parts = place if isinstance(place, tuple) else (place, [place])
            numbers = []
            for part in parts:
                assert isinstance(part, int) or part in by_name, "no area is named %r" % (part,)
                numbers += [part] if isinstance(part, int) else by_name[part]
            groups = groups_of(area, numbers)
            assert groups, "%r has no chunks on continent %d" % (name, map_id)
            for ys, xs in groups:
                # (a chunk's middle, in tiles; the world's x runs north and its y west, from the middle)
                wx = EDGE - (ys.mean() + 0.5) / 16 * TILE
                wy = EDGE - (xs.mean() + 0.5) / 16 * TILE
                reach = math.sqrt(len(ys) / math.pi) * CHUNK
                least, most = REACH[kind]
                lights.append((kind, name, wx, wy, min(most, max(least, reach)), len(ys)))
    return lights


def main():
    by_name = area_names()
    lines = ["-- Globe (Thread): the places that are lit at night. Written by tools/globe_lights.py",
             "-- (python globe_lights.py), from the area of each terrain chunk and a list of places kept there.",
             "local _, ns = ...", "",
             "-- By continent (the game's map number), each: world x, world y (the middle of the place), how far",
             "-- it reaches (yards), and its kind: city, town, fire (lava, a volcano, a burning place), fel (demon",
             "-- fire), arcane (magic that shines of itself) or dream (a portal to the Emerald Dream).",
             "ns.LIGHTS = {"]
    count = 0
    for map_id in PLACES:
        lights = lights_of(map_id, by_name)
        lines.append("\t[%d] = {" % map_id)
        for kind, name, wx, wy, reach, chunks in lights:
            lines.append("\t\t{ %d, %d, %d, '%s' },%s-- %s"
                         % (round(wx), round(wy), round(reach), kind, " " * max(1, 9 - len(kind)), name))
        lines.append("\t},")
        count += len(lights)
        print("  %d: %d lights (%s)" % (map_id, len(lights), ", ".join(
            "%d %s" % (sum(1 for l in lights if l[0] == k), k) for k in KINDS if any(l[0] == k for l in lights))))
    lines.append("}")
    path = os.path.join(ADDON, "Lights.lua")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print("written Lights.lua: %d lights (%.1f KB)" % (count, os.path.getsize(path) / 1e3))


if __name__ == "__main__":
    main()
