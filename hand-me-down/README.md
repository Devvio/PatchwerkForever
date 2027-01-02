# Hand-me-down

An addon of its own for World of Warcraft: Forever. It is **not** part of the Patchwerk Forever family: it does not need the base, it is neither a Stitch nor a Thread, and the tools in `tools/` do not build, release or upload it.

| Folder | What it is |
|---|---|
| `HandMeDownForever` | the addon. Copy this folder into `_forever_\Interface\AddOns`. Its own README says what it does. |
| `test` | a pretend game with several players in it, and a session played through it |
| `art` | the icon and the script that draws it |

Run the tests from this folder, with Lua 5.1:

```
lua5.1 test/run.lua HandMeDownForever
```

Passing them says the code runs; only playing says it works. **Version 0.1.0 has not been tried in the game as a whole yet.**
