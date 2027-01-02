# Hand-me-down 0.1.0

For World of Warcraft: Forever. It notices when spare gear in your bags would suit a player near you, and offers it with one press: you wave, they get a short note, and a trade opens with the item in it. You press Trade yourself. It needs no other addon.

## Install

1. Close the game.
2. Unzip `HandMeDownForever` into `_forever_\Interface\AddOns`, so that `AddOns\HandMeDownForever\HandMeDownForever.toc` exists.
3. Start the game and type `/hmd`.

To notice people walking past, friendly name plates must be showing. Without them, only people you target or point at are noticed.

## What it does

- **Spare gear** is offered with where it came from: "Found in Wailing Caverns, never worn."
- **Worn gear** that never bound to you is offered with its story: "Worn from level 14 to 19, it served me well."
- **Your own words** can replace either line, for any piece, in `/hmd`.
- **If they have the addon too**, the lines of every owner so far stay with the item and show on its tooltip. Their line is added when they pass it on.
- **Keep it** on the prompt, or in `/hmd`, means that item is never offered.

It stays quiet in fights, dungeons, battlegrounds and flights, and while a shop, the mail, the bank or a trade is open. Nobody is offered something twice in a day.

It is careful about what suits someone: only the heaviest armor their class wears, only the kind of weapon they already hold, no stats their class has no use for, and at least a few item levels better. Anything better than your own gear is held back.

## Commands

| Command | Does |
|---|---|
| `/hmd` | your spare gear, what to keep, your own words, and offering a piece to your target |
| `/hmd look` | looks at your target now and says what would suit them |
| `/hmd on`, `/hmd off` | starts or stops looking for people |
| `/hmd note` | turns the whispered note on or off |
| `/hmd test` | shows an example prompt, to drag where you want it |
| `/hmd reset` | puts the prompt back in its place |
| `/hmd given` | what you have handed on |
| `/hmd again` | forgets who has already been asked |
| `/hmd options` | the options page |
| `/hmd check` | what to report when something does not work |

A key for the Offer button can be set under Options > Keybindings > AddOns.
