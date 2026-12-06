"""The game's own pictures of the insides of buildings and dungeons, for the Globe: Rooms.lua.

    python globe_rooms.py                                   write Rooms.lua
    python globe_rooms.py picture MAP NORTH WEST SPAN OUT   draw SPAN yards round a place, as the Globe will
    python globe_rooms.py picture MAP all OUT               the same, of everything the map has

The game has a minimap picture for each room of a building model that has an inside: an inn, a mine, a
keep, a whole dungeon (WMOMinimapTexture: the model, the room, which block of the room, the picture).
A picture is drawn two pixels a yard and stands upright in the model's own plan (x to the right, y up),
its lower left corner at the room's low corner plus 128 yards for each block. So with where each model
stands in the world (and turned how), the pictures can be laid out as a map: of a dungeon, which this
game has no map of, and of the inside of any building out in the world.

What is written, for each model: its pictures from the lowest room to the highest (the picture's file,
its lower left corner and size in the model's yards, its floor, and how high it lies among the
model's rooms, for drawing the higher over the lower), and how many floors it has. For each map: its name and kind, the models
standing on it (where the model's own middle is in the world, its turn and scale), and for a dungeon
with ground of its own (Zul'Farrak, the cove under the Deadmines) that ground's minimap pictures.

Only numbers are written: the pictures themselves stay in the game.
"""
import collections
import math
import os
import struct
import sys

from casc import Storage
from db2 import Table, texts, find_column
from terrain import _chunks
from world import MAP_TABLE
import globe
import globe_art
import wmo

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "addons", "PatchwerkForever_Thread_Globe", "Rooms.lua")
PICTURES = 1323241            # WMOMinimapTexture.db2: room, block across, block up + 256, picture; by model
BLOCK = 128.0                 # yards a block of a room's pictures is apart from the next
YARD = 2.0                    # pixels a yard
EDGE = 32 * 1600.0 / 3        # yards from a map's north-west corner to its middle
STOREY = 3.5                  # rooms whose floors are less than this apart (yards), in a chain, are one floor
LAYERS = 14                   # the heights told apart when one picture is drawn over another
OWN_GROUND = 16               # a dungeon's terrain tile is its own ground with this many of its 256 squares in the dungeon
BLANK = 6.0                   # a ground picture whose colours spread less than this is a blank stand-in, and is left out
APART = 100.0                 # buildings of a dungeon nearer than this (yards) are one place, for what its map opens on
# Where a dungeon is mostly open ground, its rooms do not say where it lies: the part to fit (north, west, yards across).
FITS = {
    209: (1670, 980, 1100),           # Zul'Farrak: the city, not the sands copied in round it
    309: (-11920, -1630, 1300),       # Zul'Gurub
    509: (-9075, 1625, 1450),         # Ruins of Ahn'Qiraj
}
KIND, WORLD_FILE = 8, 21      # the map table's fields: 1 a dungeon, 2 a raid; its world file
SKIP = ("test", "unused", "development", "transport")


def pictures_by_model(store):
    """{model id: [(room, block across, block up, picture file)]}"""
    table = Table(store.read_fdid(PICTURES))
    model_of = table.relations()
    out = collections.defaultdict(list)
    for row, f in table.rows():
        out[model_of[row]].append((f[0], f[1], f[2] - 256, f[3]))
    return out


def model_rooms(store, fdid):
    """(the model's id, its rooms' boxes [(x0, y0, z0, x1, y1, z1)]) from its root file; (None, []) if it is not there."""
    root = store.read_fdid(fdid)
    wid, rooms = None, []
    for tag, at, size in _chunks(root or b""):
        if tag == b"MOHD":
            wid = struct.unpack_from("<7I4sI6f", root, at)[8]
        elif tag == b"MOGI":
            rooms = [struct.unpack_from("<I6fi", root, at + 32 * i)[1:7] for i in range(size // 32)]
    return wid, rooms


def picture_size(store, fdid):
    """A picture's width and height in pixels; None if the game does not have it."""
    data = store.read_fdid(fdid)
    if not data or data[:4] != b"BLP2":
        return None
    return struct.unpack_from("<2I", data, 12)


def floors_of(heights):
    """A floor number (from 1) for each height: heights in a chain of steps under STOREY are one floor."""
    order = sorted(set(heights))
    floor, number = {}, 0
    for i, z in enumerate(order):
        if i == 0 or z - order[i - 1] > STOREY:
            number += 1
        floor[z] = number
    return [floor[z] for z in heights]


_laid = {}


def lay_out(store, fdid, pictures):
    """A model's pictures as a plan: (model id, [(file, x, y, w, h, floor, layer)], floors); None with none."""
    if fdid in _laid:
        return _laid[fdid]
    wid, rooms = model_rooms(store, fdid)
    found = []
    for room, bx, by, picture in pictures.get(wid, ()):
        size = room < len(rooms) and picture_size(store, picture)
        if size:
            x0, y0, z0 = rooms[room][:3]
            found.append((z0, room, by, bx, picture, x0 + bx * BLOCK, y0 + by * BLOCK, size[0] / YARD, size[1] / YARD))
    result = None
    if found:
        found.sort()
        heights = [f[0] for f in found]
        floors = floors_of(heights)
        low, high = heights[0], heights[-1]
        plan = []
        for f, floor in zip(found, floors):
            layer = 1 + int((f[0] - low) / (high - low + 0.001) * LAYERS)
            plan.append((f[4], f[5], f[6], f[7], f[8], floor, layer))
        result = (wid, plan, max(floors))
    _laid[fdid] = result
    return result


def standing(store, wdt_fdid):
    """Every building model on a map: [(model file, north, west, turn in degrees, scale)], and whether the map
    is one model and nothing else (a dungeon with no ground, counted from the world's middle, not its corner)."""
    wdt = store.read_fdid(wdt_fdid)
    tags = {tag: (at, size) for tag, at, size in _chunks(wdt)}
    if b"MODF" in tags and tags[b"MODF"][1] >= 64:           # (the one model is named in the world file itself)
        e = struct.unpack_from("<II3f3f3f3f4H", wdt, tags[b"MODF"][0])
        # (it stands at the world's own middle, turned as any other: Molten Core's known places, Ragnaros at
        # 838 north, 831 east, are then where its rooms are)
        return [(e[0], -e[4], -e[2], (e[6] + 180.0) % 360.0, 1.0)], True
    out = []
    for _, piece in sorted(wmo.placements(store, wdt_fdid).items()):
        fdid, pos, turn, scale = piece[0], piece[7], piece[8], piece[9]
        out.append((fdid, EDGE - pos[2], EDGE - pos[0], (turn[1] + 180.0) % 360.0, scale))
    return out, False


def to_world(place, x, y):
    """A point of a model's plan as north, west in the world."""
    _, north, west, turn, scale = place
    a = math.radians(turn)
    return north + scale * (math.cos(a) * x - math.sin(a) * y), west + scale * (math.sin(a) * x + math.cos(a) * y)


def own_ground(store, map_id, wdt_fdid, continent_of):
    """{tile index: minimap picture} of a dungeon's own ground: the tiles with enough squares in an area of that map."""
    minimap = globe.minimap_tiles(store, wdt_fdid)
    if not minimap:
        return {}
    areas = globe_art.chunk_areas(store, wdt_fdid, list(minimap))
    out = {}
    for (tx, ty), grid in areas.items():
        own = sum(1 for a in grid.flatten() if a and continent_of.get(int(a)) == map_id)
        if own >= OWN_GROUND and not blank(store, minimap[(tx, ty)]):
            out[ty * 64 + tx] = minimap[(tx, ty)]
    return out


def blank(store, fdid):
    """Whether a ground picture is one flat colour (the stand-in the game keeps where a dungeon has no ground)."""
    data = store.read_fdid(fdid)
    if not data:
        return True
    return float(decode(data)[::4, ::4, :3].astype("float32").std(axis=(0, 1)).mean()) < BLANK


def fit_of(models, map_id, places, tiles):
    """What a dungeon's map is fitted to when it opens: (north, west of its middle, yards across). The box round
    its largest building and every building that touches it, or the next, and so on: not the huts far off."""
    if map_id in FITS:
        return FITS[map_id]
    boxes = []
    for place in places:
        norths, wests, area = [], [], 0.0
        for p in models[place[0]][0]:
            for x, y in ((p[1], p[2]), (p[1] + p[3], p[2]), (p[1], p[2] + p[4]), (p[1] + p[3], p[2] + p[4])):
                north, west = to_world(place, x, y)
                norths.append(north)
                wests.append(west)
            area += p[3] * p[4]
        boxes.append([min(norths), max(norths), min(wests), max(wests), area])
    first = max(boxes, key=lambda b: b[4])
    n0, n1, w0, w1 = first[:4]
    left = [b for b in boxes if b is not first]
    grown = True
    while grown:
        grown = False
        for b in list(left):
            if b[0] <= n1 + APART and b[1] >= n0 - APART and b[2] <= w1 + APART and b[3] >= w0 - APART:
                n0, n1, w0, w1 = min(n0, b[0]), max(n1, b[1]), min(w0, b[2]), max(w1, b[3])
                left.remove(b)
                grown = True
    return (n0 + n1) / 2, (w0 + w1) / 2, max(n1 - n0, w1 - w0, 60.0)


def gather(store, say=print):
    """(models {id: (plan, floors)}, maps [[id, name, kind, places [(model id, north, west, turn, scale)], tiles, fit]])"""
    pictures = pictures_by_model(store)
    table = Table(store.read_fdid(MAP_TABLE))
    names = texts(table, 1)
    areas = Table(store.read_fdid(globe_art.AREA_TABLE))
    column = find_column(areas, {440: 1, 1176: 209})
    assert column, "the area table's map column was not found"
    continent_of = {area: f[column[0]] for area, f in areas.rows()}
    continents = dict(globe.CONTINENTS)
    models, maps = {}, []
    for map_id, f in sorted(table.rows()):
        name, kind, wdt = names.get(map_id) or "", f[KIND], f[WORLD_FILE]
        if map_id in continents:
            name, kind = continents[map_id], 0
        elif kind not in (0, 1, 2) or any(word in name.lower() for word in SKIP):
            continue
        if not (wdt and store.read_fdid(wdt)):
            continue
        stand, alone = standing(store, wdt)
        places = []
        for place in stand:
            plan = lay_out(store, place[0], pictures)
            if plan:
                models[plan[0]] = plan[1:]
                places.append((plan[0],) + place[1:])
        if not places:
            continue
        if kind == 0 and map_id not in continents and not alone:
            continue                  # (some other world: not a dungeon, and not on the globe)
        tiles = {} if (alone or map_id in continents) else own_ground(store, map_id, wdt, continent_of)
        count = sum(len(models[p[0]][0]) for p in places)
        say("%5d %-28s %s  %d models, %d pictures, %d tiles of ground"
            % (map_id, name, ("world", "dungeon", "raid")[kind] if map_id in continents or kind else "place",
               len(places), count, len(tiles)))
        maps.append([map_id, name, kind, places, tiles, None])
    used = {p[0] for m in maps for p in m[3]}
    models = {k: v for k, v in models.items() if k in used}
    for one in maps:
        if one[0] not in continents:
            one[5] = fit_of(models, one[0], one[3], one[4])
    return models, maps


def number(v):
    text = "%.1f" % v
    return text[:-2] if text.endswith(".0") else text


def write(models, maps):
    lines = ["-- Globe (Thread): the game's own pictures of the insides of buildings and dungeons, and where they",
             "-- go. Written by tools/globe_rooms.py from the game's own files; only numbers are here.",
             "--",
             "--   models  by model: floors (how many it has), then seven numbers a picture, lowest first: its file,",
             "--           its lower left corner (x, y) and size (w, h) in the model's own yards, its floor, and its",
             "--           layer (1 to %d by height: a higher is drawn over a lower)" % LAYERS,
             "--   maps    by the game's map number: name, kind (0 the world, 1 a dungeon, 2 a raid), places (five",
             "--           numbers a model standing there: the model, where its own middle is (north, west, as",
             "--           UnitPosition counts), its turn in degrees and its scale), tiles (a dungeon's own ground:",
             "--           minimap pictures by tile, as in Tiles.lua) and fit (the part of a dungeon its map opens on:",
             "--           north and west of its middle, and how many yards across)",
             "local _, ns = ...", "", "ns.ROOMS = { models = {"]
    for wid in sorted(models):
        plan, floors = models[wid]
        row = ", ".join("%d,%s,%s,%s,%s,%d,%d" % (p[0], number(p[1]), number(p[2]), number(p[3]), number(p[4]), p[5], p[6])
                        for p in plan)
        lines.append("\t[%d] = { floors = %d, %s }," % (wid, floors, row))
    lines.append("}, maps = {")
    for map_id, name, kind, places, tiles, fit in maps:
        row = ", ".join("%d,%s,%s,%s,%s" % (p[0], number(p[1]), number(p[2]), ("%.2f" % p[3]).rstrip("0").rstrip("."),
                                            ("%.3f" % p[4]).rstrip("0").rstrip(".")) for p in places)
        text = "\t[%d] = { name = %s, kind = %d, places = { %s }" % (map_id, '"%s"' % name.replace('"', '\\"'), kind, row)
        if fit:
            text += ", fit = { %d, %d, %d }" % (round(fit[0]), round(fit[1]), math.ceil(fit[2]))
        if tiles:
            text += ", tiles = { %s }" % ", ".join("[%d]=%d" % (i, tiles[i]) for i in sorted(tiles))
        lines.append(text + " },")
    lines.append("} }")
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print("wrote %s: %d models, %d maps, %d bytes" % (os.path.normpath(OUT), len(models), len(maps), os.path.getsize(OUT)))


# ---- a picture, to look at what was gathered ----------------------------------------------------------------------
def decode(data):
    """A game picture (BLP, DXT1 with one bit of see-through, or DXT3/5, or plain) as an RGBA array."""
    import numpy as np
    import blp
    _, enc, abits, atype, _, w, h = struct.unpack_from("<I4B2I", data, 4)
    offset, size = struct.unpack_from("<I", data, 20)[0], struct.unpack_from("<I", data, 84)[0]
    raw = data[offset:offset + size]
    bw, bh = (w + 3) // 4, (h + 3) // 4
    n = bw * bh
    if enc == 3:
        return np.frombuffer(raw, dtype=np.uint8).reshape(h, w, 4)[:, :, [2, 1, 0, 3]].copy()
    assert enc == 2, "a picture kept in a way this does not read (%d)" % enc
    if abits > 1:
        both = np.frombuffer(raw, dtype=np.uint8).reshape(n, 16)
        if atype == 7:
            alpha = blp._decode_alpha(both[:, :8].tobytes(), n)
        else:
            a = both[:, :8]
            alpha = np.stack([a & 15, a >> 4], axis=-1).reshape(n, 16).astype(np.float32) * 17
        colour = blp._decode_colour(both[:, 8:].tobytes(), n)
    else:
        b = np.frombuffer(raw[:n * 8], dtype=np.uint8).reshape(n, 8)
        c0 = b[:, 0].astype(np.uint32) | (b[:, 1].astype(np.uint32) << 8)
        c1 = b[:, 2].astype(np.uint32) | (b[:, 3].astype(np.uint32) << 8)
        e0, e1 = blp._from565(c0), blp._from565(c1)
        four = (c0 > c1)[:, None]
        palette = np.stack([e0, e1, np.where(four, (2 * e0 + e1) / 3, (e0 + e1) / 2), np.where(four, (e0 + 2 * e1) / 3, 0)], axis=1)
        bits = (b[:, 4].astype(np.uint32) | (b[:, 5].astype(np.uint32) << 8) | (b[:, 6].astype(np.uint32) << 16)
                | (b[:, 7].astype(np.uint32) << 24))
        idx = (bits[:, None] >> (2 * np.arange(16, dtype=np.uint32))) & 3
        colour = np.take_along_axis(palette, idx[:, :, None].astype(np.int64), axis=1)
        alpha = np.where((idx == 3) & ~four & (abits > 0), 0, 255).astype(np.float32)
    px = np.concatenate([colour, alpha[:, :, None]], axis=-1)
    px = px.reshape(bh, bw, 4, 4, 4).transpose(0, 2, 1, 3, 4).reshape(bh * 4, bw * 4, 4)
    return np.floor(px[:h, :w] + 0.5).astype(np.uint8)


def extent(models, one):
    """The box round everything a map has: (north0, west0, north1, west1), low to high."""
    norths, wests = [], []
    for i in one[4]:
        tx, ty = i % 64, i // 64
        norths += [EDGE - ty * globe_art.TILE, EDGE - (ty + 1) * globe_art.TILE]
        wests += [EDGE - tx * globe_art.TILE, EDGE - (tx + 1) * globe_art.TILE]
    for place in one[3]:
        for p in models[place[0]][0]:
            for x, y in ((p[1], p[2]), (p[1] + p[3], p[2]), (p[1], p[2] + p[4]), (p[1] + p[3], p[2] + p[4])):
                north, west = to_world(place, x, y)
                norths.append(north)
                wests.append(west)
    return min(norths), min(wests), max(norths), max(wests)


def picture(store, models, maps, map_id, north, west, span, out, floor=None, size=1000):
    """Draw span yards round north, west of a map, north up: its ground, then its rooms, lowest first."""
    from PIL import Image
    one = next(m for m in maps if m[0] == map_id)
    k = size / span                                       # pixels a yard
    img = Image.new("RGBA", (size, size), (26, 24, 30, 255))

    def at(n, w):                                         # the world on the picture: north up, west to the left
        return size / 2 - (w - west) * k, size / 2 - (n - north) * k

    tiles = one[4]
    if not tiles and map_id in dict(globe.CONTINENTS):
        files = dict(Table(store.read_fdid(MAP_TABLE)).rows())[map_id]
        tiles = {ty * 64 + tx: f for (tx, ty), f in globe.minimap_tiles(store, files[WORLD_FILE]).items()}
    for i, fdid in tiles.items():
        tx, ty = i % 64, i // 64
        x0, y0 = at(EDGE - ty * globe_art.TILE, EDGE - tx * globe_art.TILE)
        x1, y1 = at(EDGE - (ty + 1) * globe_art.TILE, EDGE - (tx + 1) * globe_art.TILE)
        if x1 < 0 or y1 < 0 or x0 > size or y0 > size:
            continue
        data = store.read_fdid(fdid)
        if data:
            tile = Image.fromarray(decode(data)).resize((max(1, int(x1 - x0 + 1)), max(1, int(y1 - y0 + 1))))
            img.alpha_composite(tile, (int(x0), int(y0))) if 0 <= x0 and 0 <= y0 else img.paste(tile, (int(x0), int(y0)))
    drawn = []
    for place in one[3]:
        for p in models[place[0]][0]:
            if floor is None or p[5] <= floor:
                drawn.append((p[6], place, p))
    count = 0
    for _, place, p in sorted(drawn, key=lambda d: d[0]):
        fdid, x, y, w, h = p[:5]
        corners = [at(*to_world(place, cx, cy)) for cx, cy in ((x, y + h), (x, y), (x + w, y), (x + w, y + h))]
        if all(c[0] < 0 for c in corners) or all(c[0] > size for c in corners) \
                or all(c[1] < 0 for c in corners) or all(c[1] > size for c in corners):
            continue
        data = store.read_fdid(fdid)
        if not data:
            continue
        src = Image.fromarray(decode(data))
        # (the source's corners, top left, bottom left, bottom right, top right, go to those four places)
        sw, sh = src.size
        coeffs = _perspective(corners, [(0, 0), (0, sh), (sw, sh), (sw, 0)])
        laid = src.transform((size, size), Image.PERSPECTIVE, coeffs, Image.BILINEAR)
        img.alpha_composite(laid)
        count += 1
    if one[5]:
        from PIL import ImageDraw
        fn, fw, across = one[5]
        (x0, y0), (x1, y1) = at(fn + across / 2, fw + across / 2), at(fn - across / 2, fw - across / 2)
        ImageDraw.Draw(img).rectangle([x0, y0, x1, y1], outline=(255, 220, 60, 255), width=2)
    img.convert("RGB").save(out)
    print("%s: %d room pictures, %d yards across, middle %d north %d west" % (out, count, span, north, west))


def _perspective(to, src):
    """The eight numbers PIL wants to take the picture's points `to` from the source's points `src`."""
    import numpy as np
    rows, right = [], []
    for (x, y), (u, v) in zip(to, src):
        rows.append([x, y, 1, 0, 0, 0, -u * x, -u * y])
        rows.append([0, 0, 0, x, y, 1, -v * x, -v * y])
        right += [u, v]
    return np.linalg.solve(np.array(rows, dtype=float), np.array(right, dtype=float)).tolist()


def main():
    store = Storage(globe.GAME, "wowf")
    if len(sys.argv) > 1 and sys.argv[1] == "picture":
        models, maps = gather(store, say=lambda *_: None)
        map_id = int(sys.argv[2])
        if sys.argv[3] == "all":
            n0, w0, n1, w1 = extent(models, next(m for m in maps if m[0] == map_id))
            floor = int(sys.argv[5]) if len(sys.argv) > 5 else None
            picture(store, models, maps, map_id, (n0 + n1) / 2, (w0 + w1) / 2, max(n1 - n0, w1 - w0) * 1.05, sys.argv[4], floor)
        else:
            floor = int(sys.argv[7]) if len(sys.argv) > 7 else None
            picture(store, models, maps, map_id, float(sys.argv[3]), float(sys.argv[4]), float(sys.argv[5]), sys.argv[6], floor)
        return
    models, maps = gather(store)
    write(models, maps)


if __name__ == "__main__":
    main()
