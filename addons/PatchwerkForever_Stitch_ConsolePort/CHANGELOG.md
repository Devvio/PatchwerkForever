# Patchwerk Forever: Console Port (Stitch)

## 2.4.2

- Ready for patch 1.60.2: the game no longer lists this addon as out of date there. Console Port itself lists only 1.60.1 so far, so until it is updated, 1.60.2 needs **Load out of date AddOns** ticked in the game's addon list for it.
- Checked against Console Port 3.3.22: nothing needed changing.

## 2.4.1

Brought up to Console Port 3.3.20.

- **The two targeting modifiers are no longer listed twice** in Console Port's binding list. Console Port 3.3.19 moved its targeting bindings (Target Friendly, Target Hostile, Interact and the rest) into a Targeting list of their own, where this addon did not look, so it added the two modifiers a second time.
- **Interact (tap) is listed right after Interact**, which Console Port 3.3.19 moved into the Targeting list.
- The rest was checked against 3.3.20 and still holds: the menu ring, the game menu, the bag bar and micro menu, the item menu and the Extra Action Button.

## 2.4.0

Brought up to Console Port 3.3.16.

- **Clear Native Conflicts no longer takes every native binding for a conflict.** Console Port 3.3.16 changed how it looks up a button's binding: asked for the regular binding, it now answers with the native one when there is none. Read that way, every native gamepad binding (Switch to Cursor, the radial menu, ping, the targeting modifiers, the native action bar) looked as if a Console Port binding blocked it, and the sweep would have removed them. The bindings are now asked of the game itself, one context at a time. The same lookup is used when Console Port binds a button and by `/patchwerk consoleport`, whose regular and native columns showed the same action.
- **The Target Friendly / Target Hostile fix is gone.** Console Port 3.3.16 replaced those buttons with the game's own targeting modifiers, which pick a target on release without the blocked-action error.
- **The two targeting modifiers are no longer listed twice** in Console Port's binding list: since 3.3.16 Console Port lists them itself (Target Friendly, Target Hostile). The conflict sweep still covers them.
- Console Port 3.3.16 mended the menu ring that opened without its buttons, and clears the other kind of binding from a button itself when you bind it. The fixes for both stay for an older Console Port and do nothing on 3.3.16. Keep The Menu Ring is still needed.

## 2.3.0

- **Patchwerk Forever's options window** (Patchwerk Forever 2.10.0) is known to Console Port's interface cursor, so a gamepad moves through it as through the game's own windows. `/patchwerk consoleport` lists it with the other fixes.

## 2.2.1

- **Now named Patchwerk Forever: Console Port (Stitch)**: the name comes first and what kind of addon it is after it, in brackets (it was Stitch (Console Port)). The options page is named the same way.

## 2.2.0

- **Open Game Menu Directly says so** when it turns off the game's automatic gamepad cursor, and when it puts it back. It stays on by default.
- **The binding-change lines** (Report Binding Changes) are said through Patchwerk, as "Patchwerk Console Port: ...", like every other line of this addon, instead of through Console Port's own log.
- **`/patchwerk consoleport` lists which fixes took hold and which did not** (not needed here, or Console Port has changed), and `/patchwerk` shows how many are applied.
- With a Patchwerk Forever too old for it, it now names itself and the version it needs.

## 2.1.0

- **Keep The Menu Ring** (on at first): since Console Port 3.3.14 its large game menu ring opens only while its Game Menu setting is on and the game's own gamepad interface is off, so a ring bound to a button stopped opening. It opens from its binding again, as up to 3.3.13. Console Port's game menu itself is left as Console Port has it. Turn it off to have Console Port's own behaviour.
- **The menu ring has its buttons again.** Console Port 3.3.14 closes the ring while setting it up when it starts out shut, with a call (RunAttribute) that Forever's frames lack outside the secure environment; the setup failed there ("attempt to call a nil value", Ring.lua:209) before adding the buttons, so the ring opened empty. The ring is given that call, done through its own secure Execute, and a setup that failed is finished. This part is always on.
- `/patchwerk consoleport` says whether the menu ring opens and what it holds.

## 2.0.1

- Its options page opens with its picture and a line from Patchwerk, on Patchwerk Forever 2.2.0. Nothing changes in what it does.

## 2.0.0

First release as an addon of its own. Until Patchwerk Forever 1.0.1, the Console Port fixes were part of that addon; its history up to then is in Patchwerk Forever's changelog.

- Needs **Patchwerk Forever 2.0.0** or later (the base), which holds the settings page and the saved data.
- Nothing changed in what it does. Your settings and saved data from 1.x are used as they are.
- An icon in the game's addon list.
