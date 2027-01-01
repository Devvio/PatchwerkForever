"""The QuestieDB addon as it is installed in the game, for the checks that ask the real one (globe_world.py).

A released QuestieDB keeps its data in its TOC, packed (base64, zlib, CBOR), and unpacks it with the game's own
C_EncodingUtil. This lends a Lua session that much of the game, and the addon loads as it is. Only read, never
changed; nothing of it is kept in this folder.

    folder()               where it is installed, or None
    load(lua, folder)      loads it into a session (LibQuestieDB and GetLibQuestieDB are there afterwards)
    bounds()               every zone's map as the game's tables have it: [{ ui, land, left, right, top, bottom, name }]
"""
import base64
import os
import struct
import zlib

GAME = os.environ.get("PATCHWERK_ADDONS") or r"G:/Games/World of Warcraft/_forever_/Interface/AddOns"
ASSIGNED, AREAS, AREA_NAME = 1957219, 1353545, 1      # UiMapAssignment; AreaTable and its names' column


def folder():
    at = os.path.join(GAME, "QuestieDB")
    return at if os.path.exists(os.path.join(at, "QuestieDB_Forever.toc")) else None


def cbor(data):
    """What a CBOR value says, as Python has it: maps as dicts, lists as lists."""
    def value(i):
        first = data[i]
        kind, n = first >> 5, first & 31
        i += 1
        if kind == 7:
            if n == 25:
                half = struct.unpack_from(">H", data, i)[0]
                e, m = half >> 10 & 31, half & 1023
                number = (m / 1024 * 2 ** -14 if e == 0 else (1 + m / 1024) * 2 ** (e - 15)) * (-1 if half >> 15 else 1)
                return number, i + 2
            if n == 26:
                return struct.unpack_from(">f", data, i)[0], i + 4
            if n == 27:
                return struct.unpack_from(">d", data, i)[0], i + 8
            return {20: False, 21: True}.get(n), i
        if n == 31:                                     # (of no told length: until a break)
            out = {} if kind == 5 else []
            while data[i] != 255:
                one, i = value(i)
                if kind == 5:
                    out[one], i = value(i)
                else:
                    out.append(one)
            i += 1
            return (out if kind in (4, 5) else type(data)().join(out) if kind == 2 else "".join(out)), i
        if n >= 24:
            size = 1 << (n - 24)
            n = int.from_bytes(data[i:i + size], "big")
            i += size
        if kind == 0:
            return n, i
        if kind == 1:
            return -1 - n, i
        if kind in (2, 3):
            return data[i:i + n].decode("utf-8", "replace"), i + n
        if kind == 4:
            out = []
            for _ in range(n):
                one, i = value(i)
                out.append(one)
            return out, i
        if kind == 5:
            out = {}
            for _ in range(n):
                key, i = value(i)
                out[key], i = value(i)
            return out, i
        return value(i)                                 # (a tag: what it is laid on)
    return value(0)[0]


def load(lua, at):
    meta, files = {}, []
    for line in open(os.path.join(at, "QuestieDB_Forever.toc"), encoding="utf-8"):
        line = line.strip()
        if line.startswith("## "):
            key, _, text = line[3:].partition(": ")
            meta[key] = text
        elif line and not line.startswith("#"):
            files.append(line.replace("\\", "/"))

    def table(v):
        if isinstance(v, dict):
            out = lua.table()
            for k, one in v.items():
                out[k] = table(one)
            return out
        if isinstance(v, list):
            out = lua.table()
            for k, one in enumerate(v, 1):
                if one is not None:
                    out[k] = table(one)
            return out
        return v

    # (bytes go through Lua as text, a letter for each byte)
    packed = lambda s: s.encode("latin-1")
    lua.globals().QDB = lua.table_from({
        "meta": lambda key: meta.get(key),
        "b64": lambda s: base64.b64decode(s).decode("latin-1"),
        "unzip": lambda s, how=None: zlib.decompress(packed(s), {0: -15, 1: 15, 2: 31}.get(how, 47)).decode("latin-1"),
        "cbor": lambda s: table(cbor(packed(s)))})
    lua.execute("""
        local was = C_AddOns.GetAddOnMetadata
        C_AddOns.GetAddOnMetadata = function(name, field) if name == 'QuestieDB' then return QDB.meta(field) end return was(name, field) end
        C_EncodingUtil = C_EncodingUtil or {}
        UnitClassBase = UnitClassBase or function(unit) local _, file, n = UnitClass(unit) return file, n end
        UnitClass = UnitClass or function() return 'Warrior', 'WARRIOR', 1 end
        C_EncodingUtil.DecodeBase64, C_EncodingUtil.DecompressString, C_EncodingUtil.DeserializeCBOR = QDB.b64, QDB.unzip, QDB.cbor
    """)
    run = lua.eval("function(code, name, ns) return assert(loadstring(code, name))('QuestieDB', ns) end")
    ns = lua.table()
    for file in files:
        run(open(os.path.join(at, file), encoding="utf-8-sig").read(), "@QuestieDB/" + file, ns)
    lua.globals().STUB.Fire("ADDON_LOADED", "QuestieDB")


def bounds():
    from casc import Storage
    from db2 import Table, texts
    store = Storage(os.path.normpath(os.path.join(GAME, "../../..")), "wowf")
    areas = Table(store.read_fdid(AREAS))
    names = texts(areas, AREA_NAME)
    out = []
    for _, f in Table(store.read_fdid(ASSIGNED)).rows():
        low_n, low_w, _, high_n, high_w, _ = struct.unpack("<6f", struct.pack("<6I", *f[2]))
        out.append({"ui": f[4], "land": f[6], "left": high_w, "right": low_w, "top": high_n, "bottom": low_n, "name": names.get(f[7], "")})
    return out


if __name__ == "__main__":
    print(folder())
    for one in bounds():
        print(one)
