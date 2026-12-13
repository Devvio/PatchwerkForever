# Icon prompts

Prompts for an image generator, one for each addon's icon, in the style of the art made for the first Patchwerk Forever listing (the stitched ogre's head, the cog on a patch of hide, the workshop banner).

## The style, in words

- **Painting:** hand-painted, stylised fantasy game art. Chunky, faceted shapes; thick, visible, square-edged brushstrokes; a bold dark outline round everything; hard highlights along the edges.
- **Colours:** sickly olive-green hide, plum-purple hide, grey stone-like hide, rust-orange leather stitches, bone-white, and one accent that glows: teal-cyan. A teal rim light on the edges of the main object.
- **Background:** deep violet-purple, painterly, darker toward the corners.
- **The icon's own pattern** (from the cog icon): a ragged square patch of hide, pinned at its four corners by big cross-stitches, with one large glowing teal emblem set into its middle.

## How the family is told apart

| Track | The patch | The corner stitches |
|---|---|---|
| The parent | olive-green hide | rust-orange leather |
| Stitch (for other people's addons) | two hides sewn together down the middle, olive-green and plum-purple, with a seam of copper stitches | rust-orange leather |
| Thread (our own tools) | warm tan parchment-leather, like an old map | glowing teal thread |

Only the emblem in the middle changes within a track.

## Using them

1. Give the generator the prompt, and attach `02-addon-icon.png` (the cog icon) as a style reference if it takes one. That does more for matching the style than any wording.
2. Ask for a square picture, 1024 x 1024.
3. Look at it small before keeping it: the game shows it at about 32 to 64 pixels. If the emblem does not read at that size, ask again for a "bolder, simpler emblem".
4. Save it as `art/<addon folder>/icon.png`. The next `python build.py` makes it the addon's icon; `python art.py` makes the CurseForge logo from it.

## The prompts

### Patchwerk Forever (the parent): `art/PatchwerkForever/icon.png`

The cog icon made for the first listing already is this one. To make it again:

```text
Hand-painted stylised fantasy game icon. A ragged square patch of thick olive-green hide, its edges torn and slightly curled, a few small holes in it, pinned at each of its four corners by a big chunky cross-stitch of rust-orange leather cord. Set into the middle of the patch, a large glowing teal-cyan cog wheel, like an inlaid gem with fine cracks and a soft inner glow. Chunky faceted shapes, thick visible square brushstrokes, bold dark outline, hard edge highlights, teal rim light on the patch. Deep violet-purple painterly background, darker at the corners. Square 1:1, one centred object filling most of the frame, bold and simple enough to read at tiny size. No text, no letters, no border, no watermark.
```

### Console Port (Stitch): `art/PatchwerkForever_Stitch_ConsolePort/icon.png`

```text
Hand-painted stylised fantasy game icon. A ragged square patch made of two thick hides sewn together down the middle, olive-green on the left and plum-purple on the right, joined by a vertical seam of chunky copper stitches; edges torn and slightly curled; pinned at each of its four corners by a big cross-stitch of rust-orange leather cord. Set into the middle, across the seam, a large glowing teal-cyan game controller: a simple gamepad silhouette with two grips, a plus-shaped directional pad and two round buttons, like an inlaid gem with a soft inner glow. Chunky faceted shapes, thick visible square brushstrokes, bold dark outline, hard edge highlights, teal rim light on the patch. Deep violet-purple painterly background, darker at the corners. Square 1:1, one centred object filling most of the frame, bold and simple enough to read at tiny size. No text, no letters, no border, no watermark.
```

### MelloUI (Stitch): `art/PatchwerkForever_Stitch_MelloUI/icon.png`

```text
Hand-painted stylised fantasy game icon. A ragged square patch made of two thick hides sewn together down the middle, olive-green on the left and plum-purple on the right, joined by a vertical seam of chunky copper stitches; edges torn and slightly curled; pinned at each of its four corners by a big cross-stitch of rust-orange leather cord. Set into the middle, across the seam, a large glowing teal-cyan emblem of a game menu: a rounded window frame holding three thick horizontal bars stacked one above the other, like an inlaid gem with a soft inner glow. Chunky faceted shapes, thick visible square brushstrokes, bold dark outline, hard edge highlights, teal rim light on the patch. Deep violet-purple painterly background, darker at the corners. Square 1:1, one centred object filling most of the frame, bold and simple enough to read at tiny size. No text, no letters, no border, no watermark.
```

### MelloUI Route (Stitch): `art/PatchwerkForever_Stitch_MelloUIRoute/icon.png`

```text
Hand-painted stylised fantasy game icon. A ragged square patch made of two thick hides sewn together down the middle, olive-green on the left and plum-purple on the right, joined by a vertical seam of chunky copper stitches; edges torn and slightly curled; pinned at each of its four corners by a big cross-stitch of rust-orange leather cord. Set into the middle, across the seam, a large glowing teal-cyan signpost: one upright post with two arrow-shaped boards pointing opposite ways, like an inlaid gem with a soft inner glow. Chunky faceted shapes, thick visible square brushstrokes, bold dark outline, hard edge highlights, teal rim light on the patch. Deep violet-purple painterly background, darker at the corners. Square 1:1, one centred object filling most of the frame, bold and simple enough to read at tiny size. No text, no letters, no border, no watermark.
```

### Routes (Thread): `art/PatchwerkForever_Thread_Routes/icon.png`

```text
Hand-painted stylised fantasy game icon. A ragged square patch of warm tan parchment-leather, like a scrap of an old map, its edges torn and slightly curled, pinned at each of its four corners by a big cross-stitch of glowing teal-cyan thread. Across the middle of the patch, a large glowing teal-cyan trail: a winding dotted line that starts at a small round dot in the lower left and ends at a bold X in the upper right, stitched into the leather with a soft glow. A bone sewing needle trailing a loop of glowing teal thread is tucked through one edge. Chunky faceted shapes, thick visible square brushstrokes, bold dark outline, hard edge highlights, teal rim light on the patch. Deep violet-purple painterly background, darker at the corners. Square 1:1, one centred object filling most of the frame, bold and simple enough to read at tiny size. No text, no letters, no border, no watermark.
```

### Sparkle (Thread): `art/PatchwerkForever_Thread_Sparkle/icon.png`

```text
Hand-painted stylised fantasy game icon. A ragged square patch of warm tan parchment-leather, its edges torn and slightly curled, pinned at each of its four corners by a big cross-stitch of glowing teal-cyan thread. Set into the middle of the patch, a large glowing teal-cyan four-pointed sparkle, a twinkling star with long thin points, with two much smaller sparkles beside it, like inlaid gems with a bright inner glow and a few tiny motes of light drifting off them. Chunky faceted shapes, thick visible square brushstrokes, bold dark outline, hard edge highlights, teal rim light on the patch. Deep violet-purple painterly background, darker at the corners. Square 1:1, one centred object filling most of the frame, bold and simple enough to read at tiny size. No text, no letters, no border, no watermark.
```

### Tracker (Thread): `art/PatchwerkForever_Thread_Tracker/icon.png`

```text
Hand-painted stylised fantasy game icon. A ragged square patch of warm tan parchment-leather, its edges torn and slightly curled, pinned at each of its four corners by a big cross-stitch of glowing teal-cyan thread. Set into the middle of the patch, a large glowing teal-cyan checklist: three thick horizontal bars stacked one above the other, each with a small mark at its left end, the top two marks bold ticks and the bottom one an empty ring, like inlaid gems with a soft inner glow. Chunky faceted shapes, thick visible square brushstrokes, bold dark outline, hard edge highlights, teal rim light on the patch. Deep violet-purple painterly background, darker at the corners. Square 1:1, one centred object filling most of the frame, bold and simple enough to read at tiny size. No text, no letters, no border, no watermark.
```

### Dungeon Journal (Stitch): `art/PatchwerkForever_Stitch_DungeonJournal/icon.png`

```text
Hand-painted stylised fantasy game icon. A ragged square patch made of two thick hides sewn together down the middle, olive-green on the left and plum-purple on the right, joined by a vertical seam of chunky copper stitches; edges torn and slightly curled; pinned at each of its four corners by a big cross-stitch of rust-orange leather cord. Set into the middle, across the seam, a large glowing teal-cyan open book seen from the front, its two pages fanned, and rising out of the pages a short dotted trail that bends once and ends in a bold exclamation mark, like inlaid gems with a soft inner glow. Chunky faceted shapes, thick visible square brushstrokes, bold dark outline, hard edge highlights, teal rim light on the patch. Deep violet-purple painterly background, darker at the corners. Square 1:1, one centred object filling most of the frame, bold and simple enough to read at tiny size. No text, no letters, no border, no watermark.
```

### Immersive Plainsrunning (Thread): `art/PatchwerkForever_Thread_Plainsrunning/icon.png`

```text
Hand-painted stylised fantasy game icon. A ragged square patch of warm tan parchment-leather, its edges torn and slightly curled, pinned at each of its four corners by a big cross-stitch of glowing teal-cyan thread. Set into the middle of the patch, a large glowing teal-cyan cloven hoofprint, two bold rounded halves, leaning forward as if mid-stride, with three long speed streaks trailing behind it to the left and two short gusts of wind curling past it, like inlaid gems with a soft inner glow. Chunky faceted shapes, thick visible square brushstrokes, bold dark outline, hard edge highlights, teal rim light on the patch. Deep violet-purple painterly background, darker at the corners. Square 1:1, one centred object filling most of the frame, bold and simple enough to read at tiny size. No text, no letters, no border, no watermark.
```

### Globe (Thread): `art/PatchwerkForever_Thread_Globe/icon.png`

```text
Hand-painted stylised fantasy game icon. A ragged square patch of warm tan parchment-leather, like a scrap of an old map, its edges torn and slightly curled, pinned at each of its four corners by a big cross-stitch of glowing teal-cyan thread. Set into the middle of the patch, a large glowing teal-cyan desk globe on a small round stand: a round ball crossed by a few bold curved lines of latitude and longitude, tilted a little on its axis, held in a half ring, like inlaid gems with a soft inner glow. Chunky faceted shapes, thick visible square brushstrokes, bold dark outline, hard edge highlights, teal rim light on the patch. Deep violet-purple painterly background, darker at the corners. Square 1:1, one centred object filling most of the frame, bold and simple enough to read at tiny size. No text, no letters, no border, no watermark.
```

## If a result drifts

- **Too detailed to read small:** add "flat, bold emblem, no small details inside the emblem".
- **Wrong colours:** name them again at the start: "olive-green, plum-purple, rust-orange, glowing teal-cyan, violet background".
- **It wrote letters:** add "absolutely no writing or runes".
- **The patch became a shield or a badge:** add "a soft, floppy, torn piece of hide, not metal, not a shield".
- **The whole family should match:** make them all in one sitting with the same reference picture, and keep the first good one as the reference for the rest.

---

# Globe (Thread): the globe's own art

Not icons: the pieces the globe's world picture is made of, laid over the land and sea that `tools/globe_art.py` draws from the game's terrain. The look is the **world map on parchment**, not the icons' look: an old hand-drawn map, warm parchment, sepia and dark-brown ink. Until a piece is there, the tool draws a plain stand-in.

Save each as `art/PatchwerkForever_Thread_Globe/globe/<name>.png`, then run `python globe_art.py world` in `tools/`. They go in the `globe` folder, not beside the icon: a PNG beside the icon is made into a picture in the addon as it is, and these are only what the tool works from.

## How each is used

- **Ink pieces** (the compass rose, the serpent, the ship, the Maelstrom) become pictures of their own on the open sea: the darker the drawing, the more ink shows, and **white is clear**. So they must be dark ink on **pure white**, with no paper colour, shading or vignette of their own. The tool fades the ink a little and lays a pale wash under the drawing's body by itself: what the outlines close in, and where the hatching is dense. So keep the outlines closed, and keep stray marks away from the drawing.
- **Variations** of an ink piece: where the same kind stands twice on the globe, the second is drawn from `<kind>2.png` and the third from `<kind>3.png`. See Variations below.
- **The paper** is laid over the whole world as its grain and stains: mostly its light and dark, with a little of its colour. It should **tile**: its left edge continuing into its right and its top into its bottom (the tool blends the edges to hide what join is left).
- **The ring and stand** sit round the ball in the window, on **flat magenta (#FF00FF)**, which the tool cuts away. The tool finds the ring's hole and makes it a true circle.
- **A ring border** with no stand can take the ring and stand's place: saved as `border.png`, the tool uses it before `ring.png`, and the globe lays itself out by it (with no stand under it, the ball sits in the middle of the window). Take `border.png` away again and the stand is back.

## The prompts

### Paper: `art/PatchwerkForever_Thread_Globe/globe/paper.png`

```text
Seamless tileable texture of old parchment paper, seen flat from straight above, filling the whole frame. Warm cream and pale tan, with soft uneven blotches, faint stains, fine fibres and grain, very subtle darker mottling. Even lighting, no shadows, no vignette, no edges, no folds, no creases, no writing, no drawings. The left edge continues seamlessly into the right edge and the top into the bottom. Square 1:1, 2048 x 2048 if possible.
```

### Compass rose: `art/PatchwerkForever_Thread_Globe/globe/compass.png`

```text
An ornate compass rose drawn in dark brown ink, in the style of an old hand-drawn fantasy world map: a sixteen-point star with long thin points, fine hatched shading on one side of each point, a thin double ring round it with small tick marks, and a fleur-de-lis on the north point. Pen-and-ink line art only, on a pure white background. No paper texture, no colour, no letters, no shadow, no border. Centred, filling most of a square 1:1 frame.
```

### Sea serpent: `art/PatchwerkForever_Thread_Globe/globe/serpent.png`

```text
A sea serpent rising out of waves, drawn in dark brown ink in the style of the sea monsters on old hand-drawn maps: three coils of its long scaled body arching above stylised curling waves, a finned head with an open toothy mouth, fine hatching for shading. Pen-and-ink line art only, on a pure white background. No paper texture, no colour, no letters, no shadow, no border. Seen from the side, centred, square 1:1.
```

### The Maelstrom: `art/PatchwerkForever_Thread_Globe/globe/maelstrom.png` (optional)

The tool draws a plain ink whirlpool itself, in the middle of the Great Sea. A picture saved under this name is used in its place.

```text
A great ocean whirlpool seen from straight above, drawn in dark brown ink in the style of an old hand-drawn sea chart: long curling arms of water winding in to a small dark eye at the centre, heavy pen strokes with finer broken strokes and flecks of foam between them, short curling waves flung off round its rim. Pen-and-ink line art only, on a pure white background. No paper texture, no colour, no letters, no ships, no shadow, no border. Round, centred, filling most of a square 1:1 frame.
```

### Ship: `art/PatchwerkForever_Thread_Globe/globe/ship.png`

```text
A small three-masted sailing ship on stylised curling waves, drawn in dark brown ink in the style of the ships on old hand-drawn maps: full billowing sails, a pennant on the main mast, fine hatching for shading. Pen-and-ink line art only, on a pure white background. No paper texture, no colour, no letters, no shadow, no border. Seen from the side, centred, square 1:1.
```

### Variations

So that no two drawings on the globe are the same. Save each under the name given and run `python globe_art.py world`; a drawing that is not there is left off, or, for the second of a kind, the first is used in its place.

- Give the image tool the **first drawing as a reference** (`serpent.png`, `ship.png`), so the ink's colour, the line weight and the richness of the hatching match. Each prompt says so in words too.
- Draw each **facing the same way as the first** (head or bow to the right). The addon turns every second one of a kind to face the other way.
- The same rules as every ink piece: dark ink on pure white, outlines closed.

| File | What it is | Where on the globe |
|---|---|---|
| `serpent2.png` | The second sea serpent (there is one now, close to the first: this prompt gives another pose) | The far sea, north |
| `ship2.png` | The second ship | Between the Maelstrom and the Eastern Kingdoms |
| `ship3.png` | A third ship, only once drawn | East of the Eastern Kingdoms, south |
| `kraken.png` | Only once drawn | The far sea, south-west |
| `whale.png` | Only once drawn | North-west of Kalimdor |
| `wind.png` | A wind's head blowing, only once drawn | The far north-east |

#### Second sea serpent: `art/PatchwerkForever_Thread_Globe/globe/serpent2.png`

```text
A sea serpent diving back into the sea, drawn in dark brown ink in the style of the sea monsters on old hand-drawn maps, by the same hand as the reference drawing: its long scaled body in one high loop above stylised curling waves, the fanned tail lashing up behind at the left, the finned head plunging down toward the water at the right with its jaws closed, a spray of foam where it goes under, fine hatching for shading. The same warm dark-brown ink, the same line weight and the same richness of hatching as the reference. Pen-and-ink line art only, on a pure white background. No paper texture, no colour, no letters, no shadow, no border. Seen from the side, centred, square 1:1.
```

#### Second ship: `art/PatchwerkForever_Thread_Globe/globe/ship2.png`

```text
A single-masted trading cog on stylised curling waves, drawn in dark brown ink in the style of the ships on old hand-drawn maps, by the same hand as the reference drawing: a round clinker-built hull with a high castle at the stern and a small one at the bow, one great square sail full of wind with a simple cross of stitching on it, a long forked pennant streaming from the masthead, a steering oar at the stern, fine hatching for shading. Sailing to the right. The same warm dark-brown ink, the same line weight and the same richness of hatching as the reference. Pen-and-ink line art only, on a pure white background. No paper texture, no colour, no letters, no shadow, no border. Seen from the side, centred, square 1:1.
```

#### Third ship: `art/PatchwerkForever_Thread_Globe/globe/ship3.png`

```text
A long war galley under oars on stylised curling waves, drawn in dark brown ink in the style of the ships on old hand-drawn maps, by the same hand as the reference drawing: a low slender hull with a ram at the bow, a single row of oars all swept back together, one striped lateen sail on a slanting yard, a small awning at the stern, fine hatching for shading. Moving to the right. The same warm dark-brown ink, the same line weight and the same richness of hatching as the reference. Pen-and-ink line art only, on a pure white background. No paper texture, no colour, no letters, no shadow, no border. Seen from the side, centred, square 1:1.
```

#### Kraken: `art/PatchwerkForever_Thread_Globe/globe/kraken.png`

```text
A kraken rising out of the sea, drawn in dark brown ink in the style of the sea monsters on old hand-drawn maps, by the same hand as the reference drawing: the great domed head and one round staring eye breaking the surface among stylised curling waves, eight long tentacles curling up out of the water round it, their undersides lined with suckers, two of them coiled into spirals at the tips, fine hatching for shading. The same warm dark-brown ink, the same line weight and the same richness of hatching as the reference. Pen-and-ink line art only, on a pure white background. No paper texture, no colour, no letters, no ships, no shadow, no border. Centred, filling most of a square 1:1 frame.
```

#### Whale: `art/PatchwerkForever_Thread_Globe/globe/whale.png`

```text
A spouting whale as drawn on old sea charts, in dark brown ink, by the same hand as the reference drawing: a great blunt-headed whale half out of stylised curling waves, a small fierce eye, a wide mouth with a row of teeth, two curling jets of water rising from its head and falling to either side, its forked tail raised out of the water behind at the left, fine hatching for shading. Facing right. The same warm dark-brown ink, the same line weight and the same richness of hatching as the reference. Pen-and-ink line art only, on a pure white background. No paper texture, no colour, no letters, no ships, no shadow, no border. Seen from the side, centred, square 1:1.
```

#### Wind: `art/PatchwerkForever_Thread_Globe/globe/wind.png`

```text
A wind's head as drawn in the corners of old maps, in dark brown ink, by the same hand as the reference drawing: the face of a full-cheeked old man with wild curling hair and beard, coming out of a bank of rolling cloud at the left, cheeks puffed and lips pursed, blowing a long widening stream of wind to the right drawn as a fan of fine curved lines with small curls at their ends, fine hatching for shading. The same warm dark-brown ink, the same line weight and the same richness of hatching as the reference. Pen-and-ink line art only, on a pure white background. No paper texture, no colour, no letters, no shadow, no border. Seen from the side, centred, square 1:1.
```

### Brass ring and stand: `art/PatchwerkForever_Thread_Globe/globe/ring.png`

```text
The brass meridian ring and wooden stand of an antique desk globe, but with no globe in it: a thick polished brass ring standing upright, engraved with fine degree markings, held at its top and bottom by small brass pins, on a carved dark wooden stand with a round base below it. Seen straight from the front. The inside of the ring is completely empty and filled with flat magenta (#FF00FF), and so is the whole background. The ring is a perfect circle centred left to right, its centre a little above the middle of the picture; its inner edge is about 70 percent of the picture's width across. Warm lamplight from the upper left, hand-painted fantasy game art. Square 1:1, 2048 x 2048 if possible. No text, no shadow on the background.
```

### Ring border, in place of the ring and stand: `art/PatchwerkForever_Thread_Globe/globe/border.png`

A heavy golden ring round the world, in the manner of the ring the world sits in on the game's logo, with no stand. It is a ring of our own in that manner, not a copy of the logo's: the addon ships only pictures of our own. Nothing of the logo's lettering, and no globe in it.

```text
A heavy ornate ring of antique gold, seen straight from the front, with nothing inside it: a thick round frame for a globe, in the manner of the great golden ring that circles the world in a classic fantasy game logo. A broad bevelled band of hammered, weathered gold with a raised rounded rim along its outer edge and a narrower raised rim along its inner edge, and between them a recessed channel of darker bronze set with large round domed studs evenly spaced all the way round. Fine engraved knotwork between the studs, small nicks and worn edges, the gold deep and warm with bright highlights at the upper left and rich brown shadow at the lower right, a thin dark line where the inner rim meets the hole. Hand-painted fantasy game art, rich and saturated, crisp edges. The inside of the ring is completely empty and filled with flat magenta (#FF00FF), and so is the whole background. The ring is a perfect circle, centred in the picture left to right and top to bottom; its inner edge is about 72 percent of the picture's width across and its outer edge about 94 percent. Square 1:1, 2048 x 2048 if possible. No globe, no map, no letters, no gems, no stand, no base, no chains, no shadow on the background.
```

If the tool gets it wrong: the hole must be clear magenta at the middle of the picture, and the band must be closed all the way round (a gap lets the magenta inside join the magenta outside, which is fine, but a band that fades out is not).

## Globe 1.3.0: the furniture, the desk and the marks

Globe 1.3.0 draws plain stand-ins for these itself (`tools/globe_more.py`). Save a picture under the name given, in the same `globe` folder, and run `python globe_more.py` in `tools/`: it takes the place of the stand-in, made the size the globe needs (bigger is fine; 1024 or 2048 on the long side is plenty). Then build.

- **On magenta**: all but two are drawn on **flat magenta (#FF00FF)**, which the tool cuts away. Keep magenta out of the drawing itself, and keep the object whole and **centred**, with a little magenta all round it.
- **No shadow** on the magenta: a shadow cannot be cut away cleanly.
- `desk_wood.png` is used as it is, and must **tile**. `frost.png` is drawn on **pure black**: the brighter a pixel, the more of it shows.
- Where a prompt gives a shape (2:1, square), keep to it: the globe lays each in a box of that shape.

| File | What it is | Shape |
|---|---|---|
| `cartouche.png` | The frame for a zone's name, upper left of the picture | 2:1 |
| `dial.png` | The hour circle on top of the ring | square |
| `dial_hand.png` | Its hand, turned about the picture's middle | square |
| `north_arrow.png` | The cartouche's arrow to the north | square |
| `plaque.png` | The dock board, and the backing of names | 2:1 |
| `hearth.png` | Your hearthstone's mark | square |
| `death_cross.png` | Where you died | square |
| `dividers.png`, `quill.png`, `letter.png` | The things on the desk, in full screen | square |
| `desk_wood.png` | The desk, in full screen | square, tiles |
| `frost.png` | Frost at the corners, in winter | square |

### Cartouche: `art/PatchwerkForever_Thread_Globe/globe/cartouche.png`

```text
An empty ornate cartouche from an old hand-drawn fantasy world map: a wide frame for a title, drawn in dark brown ink, with scrolled curling ends at the left and right, a fine double line border with small flourishes at the corners, and a plain flat area of warm cream parchment inside, left completely blank for writing. Pen-and-ink line work with light hatching on the scrolls, the parchment inside clean and evenly lit. Centred, landscape 2:1, filling most of the frame, on a flat magenta (#FF00FF) background. No letters, no text, no shadow, no other objects.
```

### Hour circle: `art/PatchwerkForever_Thread_Globe/globe/dial.png`

```text
The brass hour circle of an antique desk globe, seen straight from the front: a round dial with a thick polished brass rim, its face divided into 24 hours by fine engraved ticks, longer ticks every six hours. The upper half of the face is a pale day sky with a small golden sun at the very top; the lower half is a deep night blue with a small silver crescent moon at the very bottom. A small brass boss at the centre. No hand, no numbers, no letters. Hand-painted fantasy game art, warm lamplight from the upper left. A perfect circle, centred, filling 90 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow.
```

### Its hand: `art/PatchwerkForever_Thread_Globe/globe/dial_hand.png`

```text
A single ornate clock hand of dark blued steel with brass trim, pointing straight up: a slender pointed blade above, a small round pivot ring, and a short counterweight tail below. The centre of the pivot ring is exactly at the centre of the picture, the blade reaching nearly to the top edge and the tail a quarter of the way down. Hand-painted fantasy game art. Square 1:1, on a flat magenta (#FF00FF) background. No dial, no shadow, nothing else.
```

### North arrow: `art/PatchwerkForever_Thread_Globe/globe/north_arrow.png`

```text
A small north arrow from an old hand-drawn map, pointing straight up: a slim four-sided arrowhead, one half filled with dark brown ink and the other half with faded red, with a short tail. Pen-and-ink style, crisp. Centred, upright, filling most of a square 1:1 frame, on a flat magenta (#FF00FF) background. No letters, no ring, no shadow.
```

### Brass plate: `art/PatchwerkForever_Thread_Globe/globe/plaque.png`

```text
A plain engraved brass nameplate, seen straight from the front: a rectangle with softly bevelled edges, a thin engraved border line inset from the edge, and a small round rivet in each corner. The face is smooth polished brass with soft warm highlights, left blank for writing. Hand-painted fantasy game art, warm lamplight from the upper left. Centred, landscape 2:1, filling the frame, on a flat magenta (#FF00FF) background. No letters, no shadow.
```

### Hearthstone: `art/PatchwerkForever_Thread_Globe/globe/hearth.png`

```text
A map mark for an inn's hearthstone: a round badge of cream parchment with a dark brown ink rim, and in it a smooth oval grey hearthstone with a softly glowing pale blue rune carved in its face. Hand-painted fantasy game icon, crisp and readable when small. Centred, round, filling most of a square 1:1 frame, on a flat magenta (#FF00FF) background. No letters, no shadow.
```

### Death cross: `art/PatchwerkForever_Thread_Globe/globe/death_cross.png`

```text
A small X mark as drawn on an old treasure map: two short crossed strokes of dark red ink with slightly rough brushed ends, outlined thinly in cream so it reads on any ground. Centred, filling most of a square 1:1 frame, on a flat magenta (#FF00FF) background. No letters, no skull, no shadow.
```

### Dividers: `art/PatchwerkForever_Thread_Globe/globe/dividers.png`

```text
A pair of antique brass navigator's dividers lying open on their side, seen from straight above: two long tapering brass legs joined at a round hinge at the top, opened to about forty degrees, with fine steel points at the bottom. Polished brass with warm highlights. Hand-painted fantasy game art, warm lamplight from the upper left. Centred, filling most of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow, no desk, no paper.
```

### Quill and inkpot: `art/PatchwerkForever_Thread_Globe/globe/quill.png`

```text
A white goose-feather quill standing in a small round black glass inkpot, seen from a little above, the feather leaning to the upper right. Hand-painted fantasy game art, warm lamplight from the upper left. Centred, filling most of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow, no desk, no paper, no spilled ink.
```

### Letter: `art/PatchwerkForever_Thread_Globe/globe/letter.png`

```text
A folded letter of warm cream parchment lying at a slight angle, seen from straight above: the flap folded down to a point and sealed with a round blob of red sealing wax pressed with a simple stamp. Hand-painted fantasy game art, warm lamplight from the upper left. Centred, filling most of a square 1:1 frame, on a flat magenta (#FF00FF) background. No writing, no shadow, no desk.
```

### Desk: `art/PatchwerkForever_Thread_Globe/globe/desk_wood.png`

Not used since Globe 1.6.0: the table's painting (`globe/table/table.png`, under **Globe (Thread): the table** below) took its place.

```text
Seamless tileable texture of a dark polished walnut desk top, seen flat from straight above, filling the whole frame: long straight grain running left to right, rich warm browns with darker streaks, a soft even sheen, faint fine scratches. Even lighting, no vignette, no objects, no edges, no planks' seams. The left edge continues seamlessly into the right edge and the top into the bottom. Square 1:1, 2048 x 2048 if possible.
```

### Frost: `art/PatchwerkForever_Thread_Globe/globe/frost.png`

```text
Delicate white and pale blue frost crystals creeping in from all four corners of the frame, as frost forms on a window pane: dense feathery fern-like ice in each corner thinning to fine branching needles toward the middle, the whole centre of the picture left completely clear. On a pure black background, the frost bright, nothing else. Square 1:1, 2048 x 2048 if possible. No window frame, no text.
```

---

# Globe (Thread): the table

**What is still to paint, with its prompts and nothing else: `art/PROMPTS-OUTSTANDING.md`.** (Since 2026-12-11: nothing. The table, the mat, the board's side, the four scenes, the candle, the fittings, the zone's scroll and the dock board are all painted.)

The pictures for the table the globe sits on: see `GLOBE-TABLE-BLUEPRINT.md`. Save each as `art/PatchwerkForever_Thread_Globe/globe/table/<name>.png` (a folder of its own, so `compass` and `letter` there do not clash with the globe's). Then run `python globe_table.py` in `tools/`: it cuts them, makes their shadows, writes the addon's pictures and `tools/world/look_table.png`, the whole scene to look at. Until a picture is there it draws a plain stand-in. (So far it takes `table.png`, `mat.png`, the fittings `tab.png`, `knob.png`, `folio.png` and `frame.png`, and the tools `atlas.png`, `folded_map.png`, `pins.png`, `spool.png`, `spyglass.png`, `toolroll.png`, `pocket_compass.png`, `ledger.png`, `letter.png`, `dividers.png` and `inkpot_quill.png`, and the candle's `candlestick.png` and `candle_wax.png`; the others as their milestones are built. It turns each tool a little and makes its shadow, so paint them lying square. The compass's needle is not laid on it yet: until the tell-tales are built, a painted `pocket_compass.png` shows without one. `tools/world/look_table_night.png` is the scene by night, the candle lit; `tools/world/look_window.png` shows a window with the fittings.)

## The style: Hearthstone's game boards

Since 2026-12-11 every prompt here asks for the look of the game boards of the card game Hearthstone. (Not to be mixed up with the hearthstone that lies on the table, the stone that takes you to your inn: that is one of the things, further down.) What that look is, in words, so a prompt can be mended when a picture misses it:

- **Chunky and a little squashed.** Everything is thicker, rounder and shorter than the real thing: a book is a fat slab, a candle is stout, a rim is as thick as a finger. Proportions are exaggerated so a thing reads at the size of a coin.
- **Thick bevels with painted edge highlights.** Every edge is a wide bevel, and along it runs a bright, crisp stroke of light. Wood, stone and metal are chipped and nicked at their edges, and each chip catches the light.
- **Painted, not rendered.** Smooth gradients, a few crisp brush strokes, big swirling wood grain painted as shapes. No photograph, no 3D render, no thin ink outline.
- **Saturated jewel colours.** Deep blues, warm golds, reds, teals and greens, where the first prompts asked for "rich but muted". Gold is yellow and bright, not dull brass.
- **Warm light, cool edge.** A warm golden light from the upper left, and a faint cool blue light on the lower right edges, which sets a thing off from the dark table. Creases and the places where two parts meet are deep and soft.
- **A dark table round it.** The boards sit on big dark planks that fall away into shadow. That suits us: the table and the mat stay darker and quieter than the globe.

What we do not take: the board itself. Ours is a cartographer's table with a globe on a mat, and nothing on it is a card, a card frame, a hero's picture, a mana crystal, a logo or a character of that game. **Nothing from a real board goes into the addon**: no crop, no traced piece. A screenshot of a board may be given to the image tool beside the prompt for the guide picture, for its style only; say so in the prompt ("style reference only: do not copy its layout, its frame or its objects").

One thing the style brings that we cannot have: **purple, violet and pink**. The tool cuts each thing out of flat magenta, and it takes purple for the background and eats holes in the thing. So every thing's prompt says no purple, violet or pink, and the cool light is blue. The table is not cut out, so it may shade into purple-brown.

## How to make them match

- **Make the guide first.** `concept.png` is the whole scene in one picture. It never goes into the addon. Pick the result you like best and give it to the image tool as the **reference picture with every other prompt**, so one hand seems to have painted them all. Give the globe's ring (`globe/border.png`) as a second reference where the tool takes two.
- **One warm light, from the upper left**, and the cool blue edge at the lower right. Every prompt says so.
- **No shadow on the background.** The tool makes every shadow itself, so they all fall the same way. A painted shadow cannot be cut from the magenta. (The deep shading inside a thing, in its creases, is wanted: only the shadow it throws on the ground is not.)
- **On flat magenta (#FF00FF)**, all but the table. Keep the thing whole, centred, with magenta all round it, and free of purple, violet and pink.
- **Two views only.** A thing that lies down (a book, a letter) is seen from **almost straight above and a touch from the front**, so a sliver of its near edge shows how thick it is: that sliver is most of what makes it chunky. A thing that stands (the candlestick, the hourglass) is seen from **a high angle, about 65 degrees above, from the front**: its top and a little of its front show. The table, the mat and the fittings are seen exactly straight on. Do not let the tool tilt a thing to the side.
- **Square, not turned.** The tool turns each tool a little by itself, and makes the shadow after turning.
- **Unlit, empty, still.** The flame, smoke, steam, dust, the light on the table and the rain on the window are drawn by the tool, because they have to loop. So the candle is painted unlit and the mug without steam. Nothing glows by itself.
- **Any size the tool gives is fine** (the pictures so far came out 1254 x 1254 and 1774 x 887); keep to the shape each prompt names.
- **The three painted already** (`letter`, `dividers`, the quill) were made in the earlier, quieter style: paint them again with these prompts so all match.

## What is needed, and when

| File | What it is | Shape | For |
|---|---|---|---|
| `concept.png` | The whole scene: the guide, never shipped | 16:9 | first |
| `table.png` | The bare table top | 2:1, not a tile | T1 |
| `mat.png` | The cloth mat under the globe | square | T1 |
| `tab.png` | A blank gold button | 4:1 | T2 |
| `knob.png` | The round close button | square | T2 |
| `folio.png` | The quest log's leather backing | 1:2, upright | T2 |
| `frame.png` | The window's frame | square | T2 |
| `atlas.png`, `folded_map.png`, `pins.png`, `spool.png`, `spyglass.png`, `toolroll.png`, `dividers.png`, `pocket_compass.png`, `compass_needle.png`, `letter.png`, `ledger.png`, `inkpot_quill.png` | The tools | square | T3 |
| `candlestick.png`, `candle_wax.png` | The candle, in two parts | square | T4 |
| `concept_board.png` | The board with its four corner scenes: the second guide, never shipped | 16:9 | T5, first |
| `wing.png` | The board's border beside the mat. **`side.png` takes its place**: it need not be painted again | 1:2, upright | T5 |
| `scene_study.png`, `scene_post.png`, `scene_lookout.png`, `scene_workshop.png` | The four corner scenes, each with its icons painted in. **They take the place of the tools' row above and of `candlestick.png`**: those need not be painted any more | square | T5 |
| `side.png` | The diorama's left side: a slab of stone with its rim and its sunken field, on green. The tool cuts it in three and mirrors it for the right. Its guide is `concept_board.png` | 1:2, upright | the diorama |
| `mat.png` | The mat again, as in `concept_board.png`, on green (the prompt under **The diorama**, not T1's) | square | the diorama |
| `hearthstone.png`, `stormglass.png`, `hourglass.png`, `mug.png`, `mug_empty.png`, `pawn.png`, `inkpot.png`, `quill_lying.png` | The tell-tales | square | T6 |
| `skull.png`, `die.png`, `coin_a.png`, `coin_b.png` | The toys | square | T7 |

## The guide

### The whole scene: `art/PatchwerkForever_Thread_Globe/globe/table/concept.png`

```text
A cartographer's table at night, seen from directly above as by someone leaning over it, painted as a game board in the art style of the boards of the card game Hearthstone: stylized, chunky, hand-painted fantasy game art. Big thick dark wooden planks run left to right, with deep gaps between them, bold swirling painted grain and chipped edges that catch the light, shading from warm brown into deep purple-brown shadow. In the exact middle lies a square mat of thick royal-blue cloth with a heavy border of bright gold embroidered knotwork, and on the mat stands a heavy ornate golden ring with four compass points, holding a globe of an imaginary world painted on warm parchment. The globe is the brightest thing in the picture. To the left of the mat, loosely arranged, each thing fat, squat and exaggerated: at the upper left a stout gold candlestick with a lit cream candle, then a fat leather atlas with thick gold corners, a folded map, a small wooden tray of round-headed map pins, a spool of bright red thread with a needle, two letters sealed with big red wax seals, a smooth grey rune stone. To the right of the mat: an open ledger with a big white quill standing in a squat inkpot, a glass storm glass in a gold cradle, a small hourglass, a dented mug, a gold spyglass, a half-unrolled leather tool roll, gold dividers, a round pocket compass. Thick bevelled edges with crisp bright highlights, small chips and nicks, rich saturated jewel colours, smooth painted gradients, deep soft shading where things meet. A warm golden pool of candlelight spreads from the upper left, a cool blue light touches the lower right edges of things, every object casts a soft shadow to the lower right, and the corners of the table fall into deep blue-purple shadow. An original design: no playing cards, no card frames, no hero portraits, no crystals, no logos, no characters. Not a photograph, not a 3D render. Landscape 16:9. No text, no people, no hands, no table edge, no room.
```

Look for: the table dark, the globe and ring clearly the centre, the things fat and readable when small, gold that is yellow and bright. If the tool gives a slanted view of the table, ask again for "directly above, top-down, flat like a board game". If it paints cards or a card game's frame round the middle, ask again with "no cards, no board frame: only a table with things on it".

## The table and the mat (T1)

### Table: `art/PatchwerkForever_Thread_Globe/globe/table/table.png`

The game lays the light on it, so it is painted in flat, even light. It is scaled to cover the window and cut at its edges, and its middle lies under the mat.

```text
The bare top of an old wooden table, seen flat from straight above, filling the whole frame edge to edge, painted in the art style of the game boards of the card game Hearthstone, by the same painter as the reference picture: seven big thick dark planks running left to right, with deep dark gaps between them, bold swirling painted wood grain drawn as large soft shapes, a few big knots, plank edges chipped and nicked with a thin warm highlight along each upper edge, a few chunky dark iron nail heads, two faint ring stains left by cups, a few fat drops of old cream candle wax and specks of dried ink toward the left side. Stylized and chunky, hand-painted, smooth gradients with crisp brush strokes. Dark and calm: deep warm browns shading into purple-brown in the gaps and grain, low contrast, nothing bright. The middle third of the picture is plainer than the sides. Completely flat, even lighting: no pool of light, no vignette, no cast shadows. No objects, no table edge, no cloth, no cards, no text. Not a photograph, not a 3D render. Landscape 2:1, 2048 x 1024 if possible.
```

### Mat: `art/PatchwerkForever_Thread_Globe/globe/table/mat.png`

**Since 2026-12-11 the mat's prompt is the one under The diorama, further down**: use that one. This one is the first, for a mat on a bare table.

It is laid by its edges, so it must stay a plain square: nothing may stick out of it but the fringe at its left and right.

```text
A square mat of thick, heavy royal-blue cloth lying flat, seen from exactly straight above, painted in the art style of the game boards of the card game Hearthstone, by the same painter as the reference picture. Its edge is a fat rolled hem. A little in from the edge, along all four sides, runs a wide raised border of chunky interlaced knotwork embroidered in bright gold thread between two thick gold cords, with a bold eight-pointed star in each corner of the border. A short thick fringe of blue and gold threads along the left and right sides. The whole middle of the mat is plain deep blue cloth with a soft painted weave and one or two fat soft wrinkles, left empty. Stylized and chunky, hand-painted, smooth gradients, the gold bright along its upper left edges and deep in its creases. The blue is a true deep blue, not purple. Flat, even lighting, no cast shadows. The mat is perfectly square and straight, not turned, centred, filling 90 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No tassels, no emblem, no crest, no letters, no objects on it, no purple, violet or pink.
```

## The fittings (T2)

**Since 2026-12-11 the fittings' prompts are the ones under The rest of the window, in the board's style, further down**: use those. These are the first, in brass, leather and wood.

The game writes each button's word on it in dark ink, so a button's face is light, warm and plain. The fittings are drawn small (a button is 22 points high, the frame 10 points across): bold shapes, no fine ornament.

### Button: `art/PatchwerkForever_Thread_Globe/globe/table/tab.png`

Cut into a left end, a middle and a right end, and stretched to any width: so the ends must be alike and the middle plain.

```text
A blank game button seen straight from the front, painted in the art style of the interface of the card game Hearthstone, by the same painter as the reference picture: a long chunky plate of bright yellow gold with fat rounded corners and a thick raised rim all the way round, the rim bevelled, with a crisp bright highlight along its upper edge, a deep warm shade along its lower edge, and two or three small nicks. The face inside the rim is a smooth, plain, light warm gold, a little lighter at the top than at the bottom, left completely blank for a word. The left and right ends are exactly alike and the middle is plain. Stylized, hand-painted, smooth gradients. Landscape 4:1, filling the frame, on a flat magenta (#FF00FF) background. No rivets, no gems, no letters, no ornament in the middle, no shadow, no purple, violet or pink.
```

### Close button: `art/PatchwerkForever_Thread_Globe/globe/table/knob.png`

```text
A small round game button seen straight from the front, painted in the art style of the interface of the card game Hearthstone, by the same painter as the reference picture: a fat ring of bright yellow gold, bevelled and a little nicked, round a domed boss of deep red enamel, with a bold cross of two thick gold strokes on the red. A crisp bright highlight at the upper left of the ring and of the dome, a deep warm shade at the lower right. Stylized, chunky, hand-painted. A perfect circle, centred, filling 85 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No letters, no chain, no shadow, no purple, violet or pink.
```

### Quest log's folio: `art/PatchwerkForever_Thread_Globe/globe/table/folio.png`

Stretched to the quest log's height, its corners kept: so the border must be the same all the way round, each corner's ornament small (within the outer eighth of the width), and the inside plain.

```text
A tall panel of thick dark brown leather lying flat, seen from exactly straight above, painted in the art style of the game boards of the card game Hearthstone, by the same painter as the reference picture: one upright panel with fat rounded corners and a thick rolled edge, a row of chunky pale tan stitches close to the edge, and inside the stitching one bold line of bright gold tooling all the way round, with a small gold stud in each corner. Everything inside the gold line is plain dark leather with a soft painted grain and two or three scuffs, left empty. Dark overall, so gold and pale lettering read clearly on it. Stylized, hand-painted, a soft highlight along the upper and left edges. Flat, even lighting. Upright 1:2 (twice as tall as wide), filling the frame, on a flat magenta (#FF00FF) background. No buckle, no strap, no paper, no letters, no emblem, no shadow, no purple, violet or pink.
```

### Window frame: `art/PatchwerkForever_Thread_Globe/globe/table/frame.png`

Cut into four corners and four sides; a side's picture repeats along the side. It is drawn only 10 points across, so it wants one bold shape and no fine carving.

```text
An empty square frame seen straight from the front, painted in the art style of the game boards of the card game Hearthstone, by the same painter as the reference picture: a slim chunky moulding of dark carved wood with a fat rounded outer edge and a bright yellow gold lip along its inner edge, plain along its length with only a soft painted grain and a few small nicks, and a bold gold corner cap with one round stud on each of the four corners. All four sides exactly alike and perfectly straight. A crisp highlight on the upper and left sides, a deep shade on the lower and right. The opening inside the frame is completely filled with flat magenta (#FF00FF), and so is the background outside it. The frame's outer edge fills 96 percent of a square 1:1 picture, and the moulding is about 6 percent of the picture's width across. No picture, no glass, no hook, no gems, no letters, no shadow, no purple, violet or pink.
```

## The tools (T3)

**Not needed any more, since 2026-12-11**: the tools are painted into the corner scenes (see **The board and its corner scenes (T5)** below). These prompts are kept for the stand-in scenes, which are built from the tools' pictures, and for what each tool looks like.

Each prompt ends the same way; it is written out in each so a prompt can be copied alone.

### Atlas (Go To): `art/PatchwerkForever_Thread_Globe/globe/table/atlas.png`

```text
A fat, heavy atlas lying closed: a thick slab of a book bound in deep green leather, with big gold corner caps, a chunky gold clasp, a round gold boss with a compass star in the middle of its cover, the edges of its many pages cream, and a red silk ribbon marker hanging out at the bottom. Lying flat and square, not turned, seen from almost straight above and a touch from the front, so a sliver of its near edge shows how thick it is. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick bevelled edges with crisp bright highlights, a few small chips and nicks, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow on the background, no table, no letters, no purple, violet or pink.
```

### Folded map (World Map): `art/PatchwerkForever_Thread_Globe/globe/table/folded_map.png`

```text
A map of thick parchment folded in four, one corner of the top fold curled up a little so a part of the drawing inside shows: a bold coastline, three fat hills and a small compass star in brown ink on warm cream parchment. The folds are fat and soft, the edges a little torn. Lying flat and square, not turned, seen from almost straight above and a touch from the front, so a sliver of its near edge shows how thick it is. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick edges with crisp bright highlights, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow on the background, no table, no letters, no place names, no purple, violet or pink.
```

### Pin tray (Show): `art/PatchwerkForever_Thread_Globe/globe/table/pins.png`

```text
A small shallow tray of thick chipped wood with a fat rim and three compartments, holding map pins with big round shiny heads of red, blue, yellow and green, and two tiny red and blue flags on pins; two pins lie loose over its rim. Lying flat and square, not turned, seen from almost straight above and a touch from the front, so a sliver of its near rim shows how thick it is. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick bevelled edges with crisp bright highlights, a few small chips and nicks, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow on the background, no table, no letters, no purple, violet or pink.
```

### Spool of thread (Route): `art/PatchwerkForever_Thread_Globe/globe/table/spool.png`

The thread drawn out toward the globe is the tool's: the spool's own loose end must be short.

```text
A stout wooden spool wound fat with bright red thread, standing on its end, its wooden ends thick and chipped, with a big steel needle stuck slantwise through the thread and a short loose end of thread curling from it. Seen from a high angle, about 65 degrees above and from the front, so its top and a little of its front show. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick bevelled edges with crisp bright highlights, a few small chips and nicks, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow on the background, no table, no letters, no purple, violet or pink.
```

### Spyglass (Find): `art/PatchwerkForever_Thread_Globe/globe/table/spyglass.png`

```text
A stubby spyglass of three fat sliding tubes of bright yellow gold, half drawn out, with a thick ring at each joint, the widest tube wrapped in dark brown leather, and a big blue glass lens at its wide end catching one crisp highlight. Lying on its side along the diagonal from the lower left to the upper right, seen from almost straight above. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick bevelled edges with crisp bright highlights, a few small chips and nicks, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 85 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow on the background, no table, no letters, no purple, violet or pink.
```

### Tool roll (Tools): `art/PatchwerkForever_Thread_Globe/globe/table/toolroll.png`

```text
A cartographer's tool roll of thick brown leather with chunky pale stitches, half unrolled: the open half shows a row of five fat pockets holding a short gold ruler, a steel pen, a folding gold protractor, a fat brush and a stub of red chalk; the other half is still rolled up in a fat roll, with its leather tie hanging loose. Lying flat and square, not turned, seen from almost straight above and a touch from the front, so the roll's roundness and a sliver of the near edge show. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick edges with crisp bright highlights, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow on the background, no table, no letters, no numbers, no purple, violet or pink.
```

### Dividers (Measure): `art/PatchwerkForever_Thread_Globe/globe/table/dividers.png`

Painted again, so they match the rest.

```text
A pair of navigator's dividers lying open: two thick tapering legs of bright yellow gold joined at a big round hinge with a fat turned knob, opened to about forty degrees, ending in short steel points. Lying flat, seen from almost straight above, the hinge toward the upper left. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick bevelled edges with crisp bright highlights, a few small nicks, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow on the background, no table, no paper, no letters, no purple, violet or pink.
```

### Pocket compass (Where I Am): `art/PatchwerkForever_Thread_Globe/globe/table/pocket_compass.png`

Without its needle: the game turns the needle.

```text
A round pocket compass with a fat case of bright yellow gold, its hinged lid open and lying back flat beside it: inside, a cream compass card with a bold eight-pointed star and a few thick tick marks round its rim, a small gold pin at its exact centre, under a thick ring of glass with one crisp highlight. There is no needle. Lying flat, seen from almost straight above and a touch from the front, so a sliver of the case's near side shows how thick it is, the open lid toward the top. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick bevelled edges with crisp bright highlights, a few small nicks, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow on the background, no table, no letters, no needle, no purple, violet or pink.
```

### Its needle: `art/PatchwerkForever_Thread_Globe/globe/table/compass_needle.png`

```text
A single compass needle seen from exactly straight above, pointing straight up: a fat diamond-shaped needle, its upper half bright red, its lower half pale polished steel, each half bevelled with a crisp highlight along its left edge, with a round gold cap at its middle. The centre of the gold cap is exactly at the centre of the picture, and the needle reaches from a quarter of the way down the picture to three quarters. Stylized hand-painted fantasy game art in the look of the card game Hearthstone, chunky and crisp. Square 1:1, on a flat magenta (#FF00FF) background. No compass, no card, no shadow, nothing else, no purple, violet or pink.
```

### Letter (Quest Log): `art/PatchwerkForever_Thread_Globe/globe/table/letter.png`

One letter: the game lays up to three in a loose pile. Painted again, so it matches the rest.

```text
A folded letter of thick warm cream parchment, its flap folded down to a point and sealed with a big fat round blob of bright red sealing wax pressed with a plain round stamp. The paper thick, a little creased at its folds, its corners soft. Lying flat and square, not turned, seen from almost straight above and a touch from the front, so a sliver of its near edge shows how thick it is. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick edges with crisp bright highlights, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow on the background, no table, no writing, no purple, violet or pink.
```

### Ledger (Explorer's Ledger): `art/PatchwerkForever_Thread_Globe/globe/table/ledger.png`

```text
An open ledger: a fat book bound in dark brown leather with gold corner caps, lying open at its middle, the two thick stacks of cream pages bulging in soft curves, the left page with a few lines of bold scribbled marks that are not real writing and a small ink sketch of a coastline, the right page nearly empty, a blue ribbon marker lying down the middle. Lying flat and square, not turned, seen from almost straight above and a touch from the front, so the near edges of its pages show how thick it is. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick bevelled edges with crisp bright highlights, a few small nicks, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 85 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow on the background, no table, no readable letters, no quill, no purple, violet or pink.
```

### Inkpot with the quill in it: `art/PatchwerkForever_Thread_Globe/globe/table/inkpot_quill.png`

```text
A squat round inkpot of thick dark blue glass with a fat gold collar, and standing in it a big white goose-feather quill with a thick shaft, the feather leaning to the upper right. Seen from a high angle, about 65 degrees above and from the front, so the pot's top and a little of its front show. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick bevelled edges with crisp bright highlights, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow on the background, no table, no paper, no spilled ink, no purple, violet or pink.
```

## The candle (T4)

In two parts, so the candle can burn down: the game stands the candle in the stick, makes it shorter as you play, and puts the flame on its wick. The flame, its light and the smoke are the tool's.

The tool has to know where in the stick's picture the candle stands. It takes the socket to be two fifths of the way across what is drawn and three tenths of the way down (`CANDLE_SOCKET` in `tools/globe_table.py`), which fits a pan with its handle at the right. Look at `tools/world/look_table_night.png` after running the tool: if the candle stands beside the socket, change those two numbers and run it again.

### Candlestick: `art/PatchwerkForever_Thread_Globe/globe/table/candlestick.png`

```text
An empty chamber candlestick of bright yellow gold: a wide round drip pan with a fat raised rim, a short stout stem with an empty socket for a candle in its middle, and a thick ring handle at its right side; a few fat drops and one run of old cream wax in the pan. There is no candle in it. Seen from a high angle, about 65 degrees above and from the front, so its top and a little of its front show. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick bevelled edges with crisp bright highlights, a few small dents and nicks, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow on the background, no table, no candle, no flame, no purple, violet or pink.
```

### The candle itself: `art/PatchwerkForever_Thread_Globe/globe/table/candle_wax.png`

It is made shorter by pressing its middle together: its top three tenths (the melted rim, the wick, the runs of wax) and its lowest three twentieths (its round foot) are kept as they are. So it must be the same width all the way down, however stout, the runs of wax must end within its top third, and nothing may be drawn on its middle that would look wrong squeezed.

```text
A single stout cream-coloured wax candle standing perfectly upright with nothing round it: a plain straight cylinder of the same width all the way down, its top a little hollowed and melted, with two fat short runs of wax just below the rim, ending well within its top third, the rest of its side plain, and a short dark unlit wick. Seen from a high angle, about 65 degrees above and from the front, so the melted top shows as a flat oval. The candle is centred left to right and reaches from near the top of the picture to near the bottom. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky, smooth painted gradients, a crisp highlight down its left side, a faint cool blue light down its right. Square 1:1, on a flat magenta (#FF00FF) background. No flame, no glow, no smoke, no candlestick, no shadow, no purple, violet or pink.
```

## The board and its corner scenes (T5)

Since 2026-12-11 the things you click are not laid on the table one by one: they are painted into four small scenes, one for each corner of a board, as the corners of that card game's boards are small places. See **The board: scenes in its corners** in `GLOBE-TABLE-BLUEPRINT.md`. These six pictures take the place of the tools' pictures of T3 and of the candlestick; the candle itself (`candle_wax.png`) is still wanted.

What is different from a thing's prompt:

- **A scene is painted whole, with its icons in it.** That is the point of it: they stand on its ground and are lit with it. So here the things do throw shadows, on the slab they stand on. Only the slab throws none on the magenta.
- **One view for all four**: from a high angle, about 65 degrees above, from the front. If one scene comes out seen from the side or flat from above, it will not sit with the others: ask again.
- **Each icon large, whole and apart.** The game lights the icon you point at by its outline, so an icon half hidden behind another cannot be told from it. About a third of the picture's width each, none overlapping another icon. Scenery may stand behind them.
- **Where each icon stands is in the prompt** (front left, back right). The outlines are set afterwards by looking at the painting, so a little off does no harm; an icon missing or doubled does.
- **A clear patch of floor** is left in each scene for a thing of a later milestone.
- **Make the board's guide first** and give it with each of the five others, as the first guide was.

After a painting is saved, say so: the icons' outlines in it have to be set in `tools/globe_table.py` (`OUTLINES`, and for the study `SPOTS`: where the candle stands) before the game can light them. Until then the tool takes each icon to be where the stand-in's was, and says so when it runs. It writes each scene as the game will have it to `tools/world/scene_<name>.png`, and the whole board to `tools/world/look_table.png` and `look_table_night.png`.

### The board, as a guide: `art/PatchwerkForever_Thread_Globe/globe/table/concept_board.png`

Never put in the addon. A screenshot of one of that game's boards may be given beside it, for its style and for how its corners are built: say "style reference only: do not copy its layout, its frame or its objects".

```text
A fantasy game board lying on a dark wooden table, seen from above and a little from the front, painted in the art style of the boards of the card game Hearthstone: stylized, chunky, hand-painted fantasy game art. The board is wide, 16:9, and fills the picture. In its exact middle is a plain square field: a mat of thick royal-blue cloth with a border of bright gold embroidered knotwork, and on it a heavy ornate golden ring with four compass points holding a globe of an imaginary world painted on warm parchment. The globe is the brightest thing in the picture. Left and right of the field the board's border is a wide panel of dark carved walnut with a thick raised rim of bright yellow gold along the field. In each of the four corners of the board, built into the border, stands a small diorama on its own slab, each a little place of a map maker's trade, fat, squat and exaggerated like toys. Upper left, a study: a curved wall of fat books and rolled maps, a reading stand with a thick green atlas on it, a map on a drawing board, a gold candlestick. Lower left, a courier's post: a squat cabinet of pigeonholes stuffed with scrolls, a fat letter with a big red wax seal, a spool of bright red thread on a crate, a cork board stuck with round-headed pins. Upper right, a lookout: the top of a small round stone tower with a wooden rail, a gold spyglass on a stand, a pocket compass on a barrel, an open ledger on a writing slope with an inkpot and a white quill. Lower right, an instrument maker's workshop: a sturdy bench with a small vice, a leather roll of tools half unrolled, gold dividers stuck upright in a block of wood. Between the upper and the lower diorama on each side the border is plain and quiet. Thick bevelled edges with crisp bright highlights, small chips and nicks, rich saturated jewel colours, smooth painted gradients, deep soft shadows. One warm golden light from the upper left, a faint cool blue light on the lower right edges. An original board: no cards, no card frame, no crystals, no characters, no creatures, no logos, no letters or runes.
```

Look for: four corners that are clearly four different small places; the middle plain and calm; the border between the corners quiet; the icons large enough to tell apart at the size of the picture on your screen.

### The border beside the mat: `art/PatchwerkForever_Thread_Globe/globe/table/wing.png`

**Not needed any more: `side.png` under The diorama takes its place.** The one painted is used until that is there.

The left one. The tool mirrors it for the right side, so it must not be lit from one side.

```text
One tall upright panel of the border of a fantasy game board, seen exactly straight on from directly above, flat, filling the whole picture from edge to edge with no background: dark carved walnut with a quiet low relief of long flowing lines like the rhumb lines and waves of an old sea chart, framed by a narrow bead of gold along its top, bottom and left edges, and along its whole right edge a thick, raised, rounded rim of bright yellow gold with a fat stud every so often. Dark, deep and low in contrast in its middle, because things will stand on it; only the gold rim is bright. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky, thick bevels with crisp painted highlights, small chips and nicks, big swirling wood grain painted as shapes, smooth painted gradients. Not a photograph, not a 3D render. Lit softly and evenly from straight above, no light from one side. A 1:2 upright frame. Nothing standing on it: no objects, no cards, no crystals, no letters or runes, no shadows of things.
```

### The study (upper left): `art/PatchwerkForever_Thread_Globe/globe/table/scene_study.png`

Its icons: the atlas (Go To), the map on the drawing board (World Map), the candlestick (the candle; the game stands the candle in it and lights it).

```text
A small diorama that is one corner of a fantasy game board, seen from a high angle, about 65 degrees above, from the front, so the tops of things and a little of their fronts show: a map maker's study. It is built on one thick, roughly square slab of dark carved walnut with rounded corners and a fat rim of bright yellow gold, like a toy set on a base. Along the back and the left side of the slab runs a low curved wall of shelves crammed with fat leather books, rolled maps and a small brass-bound chest. In front of it stand three things, each large, whole, clearly apart from the others and not hidden behind anything, each about a third of the picture wide. At the front left, a stout wooden reading stand with a fat closed atlas lying on its slope: a thick slab of a book in deep green leather with big gold corner caps, a gold clasp and a round gold boss with a compass star on its cover, a red ribbon hanging from its pages. At the back right, a tilted wooden drawing board on short legs with a big cream map pinned to it, showing the coast of an imaginary land in brown ink with a dotted red route and a small compass star, its corners curling. At the front right, on the floor of the slab, a chamber candlestick of bright yellow gold with a wide drip pan, a ring handle at its right side and an empty socket: there is no candle in it. The middle of the front of the slab is a clear, empty patch of floor. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed like a toy, exaggerated proportions, thick bevelled edges with crisp bright highlights, small chips and nicks, bold shapes that read when small, rich saturated colours, bright yellow gold, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. One warm golden light from the upper left, a faint cool blue light on the lower right edges. The things throw soft shadows on the slab they stand on, but the slab itself floats on the background and throws no shadow on it. Unlit: nothing glows, no flame, no smoke, no magic light. The whole slab centred, complete, nothing cut off, filling about 90 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. An original scene: no cards, no card frame, no crystals, no characters, no creatures, no logos, no letters or runes, no purple, violet or pink.
```

### The post (lower left): `art/PatchwerkForever_Thread_Globe/globe/table/scene_post.png`

Its icons: the letter (Quest Log), the spool (Route), the board of pins (Show). The small bell is for a later click.

```text
A small diorama that is one corner of a fantasy game board, seen from a high angle, about 65 degrees above, from the front, so the tops of things and a little of their fronts show: a courier's post. It is built on one thick, roughly square slab of dark carved walnut with rounded corners and a fat rim of bright yellow gold, like a toy set on a base. At the back left of the slab stands a squat wooden cabinet of pigeonholes, each hole stuffed with rolled scrolls and tied bundles of paper, with a small gold bell hanging from a hook at its side and a leather satchel slumped against it. In front of it stand three things, each large, whole, clearly apart from the others and not hidden behind anything, each about a third of the picture wide. At the front left, leaning against the cabinet's foot, a fat cream letter folded shut and sealed with a big round red wax seal. At the front right, on top of a small wooden crate, a big wooden spool wound thick with bright red thread, a chunky gold needle stuck through the thread and a loose end of thread trailing down the crate. At the back right, on a short wooden post, a cork board in a thick wooden frame, stuck with big round-headed pins of red, blue, yellow, green and white, and one small red flag on a pin. The middle of the front of the slab is a clear, empty patch of floor. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed like a toy, exaggerated proportions, thick bevelled edges with crisp bright highlights, small chips and nicks, bold shapes that read when small, rich saturated colours, bright yellow gold, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. One warm golden light from the upper left, a faint cool blue light on the lower right edges. The things throw soft shadows on the slab they stand on, but the slab itself floats on the background and throws no shadow on it. Unlit: nothing glows, no flame, no smoke, no magic light. The whole slab centred, complete, nothing cut off, filling about 90 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. An original scene: no cards, no card frame, no crystals, no characters, no creatures, no logos, no letters or runes, no purple, violet or pink.
```

### The lookout (upper right): `art/PatchwerkForever_Thread_Globe/globe/table/scene_lookout.png`

Its icons: the spyglass (Find A Place), the compass (Where I Am; the game draws its needle), the ledger (Explorer's Ledger). The weathercock is for a later click.

```text
A small diorama that is one corner of a fantasy game board, seen from a high angle, about 65 degrees above, from the front, so the tops of things and a little of their fronts show: a lookout. It is built on one thick, roughly square slab of dark carved walnut with rounded corners and a fat rim of bright yellow gold, like a toy set on a base. On the slab stands the flat round top of a small squat stone tower, its floor of thick wooden boards, ringed by a low wall of big chipped grey stones at the back and the right with a short wooden rail, and at the back right corner a short pole with a gold weathercock. On the tower's floor stand three things, each large, whole, clearly apart from the others and not hidden behind anything, each about a third of the picture wide. At the back left, a fat spyglass of bright yellow gold with three stout tubes and a big blue-green lens, mounted on a short wooden stand and pointing up toward the upper left. At the front left, lying on the top of a small barrel, a round pocket compass of gold with its lid open, its cream face painted with a compass star and no needle at all. At the front right, a small slanted writing slope of dark wood with a thick ledger lying open on it, its cream pages ruled with short lines of brown ink, and beside the ledger a squat glass inkpot with a big white feather quill standing in it. The middle of the front of the floor is a clear, empty patch. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed like a toy, exaggerated proportions, thick bevelled edges with crisp bright highlights, small chips and nicks, bold shapes that read when small, rich saturated colours, bright yellow gold, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. One warm golden light from the upper left, a faint cool blue light on the lower right edges. The things throw soft shadows on the slab they stand on, but the slab itself floats on the background and throws no shadow on it. Unlit: nothing glows, no flame, no smoke, no magic light. The whole slab centred, complete, nothing cut off, filling about 90 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. An original scene: no cards, no card frame, no crystals, no characters, no creatures, no logos, no letters or runes, no purple, violet or pink.
```

### The workshop (lower right): `art/PatchwerkForever_Thread_Globe/globe/table/scene_workshop.png`

Its icons: the tool roll (Tools), the dividers (Measure). The left part of the bench's front is kept clear for the hourglass and the mug.

```text
A small diorama that is one corner of a fantasy game board, seen from a high angle, about 65 degrees above, from the front, so the tops of things and a little of their fronts show: an instrument maker's workshop. It is built on one thick, roughly square slab of dark carved walnut with rounded corners and a fat rim of bright yellow gold, like a toy set on a base. Along the back of the slab stands a sturdy workbench of thick scarred planks on fat legs, with a small iron vice at its right end, a rack of little hammers and files on the wall board behind it, a few curled wood shavings and two small gold gear wheels. In front of the bench stand two things, each large, whole, clearly apart from the other and not hidden behind anything, each about a third of the picture wide. At the front right, lying on the floor of the slab, a roll of thick brown leather, half unrolled, with a row of stitched pockets holding fat gold-handled tools (a small rule, a graver, a pair of pliers, a brush), its strap and gold buckle lying loose. At the back left, on the bench top, a big pair of dividers of bright yellow gold standing upright with its two steel points stuck in a block of pale wood, its legs spread, a round gold knob at its hinge. The front left of the slab is a clear, empty patch of floor, a quarter of the slab. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed like a toy, exaggerated proportions, thick bevelled edges with crisp bright highlights, small chips and nicks, bold shapes that read when small, rich saturated colours, bright yellow gold, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. One warm golden light from the upper left, a faint cool blue light on the lower right edges. The things throw soft shadows on the slab they stand on, but the slab itself floats on the background and throws no shadow on it. Unlit: nothing glows, no flame, no smoke, no magic light. The whole slab centred, complete, nothing cut off, filling about 90 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. An original scene: no cards, no card frame, no crystals, no characters, no creatures, no logos, no letters or runes, no purple, violet or pink.
```

If a scene comes out wrong, besides what **If a picture comes out wrong** says:

- **An icon is missing, doubled or half hidden**: ask again and name it first ("Most important: the spyglass, whole and in front of everything").
- **Too crowded**: take scenery out of the prompt (the chest, the satchel, the gear wheels), never an icon.
- **The slab is cut off by the picture's edge**: ask again with "the whole slab inside the picture, magenta all round it".
- **It has a painted background** (a room, a sky): ask again with "only the slab and what stands on it, floating on flat magenta".
- **A candle, a flame or a compass needle is painted in**: ask again without it; the game draws those.

## The diorama: the board the scenes are set into

Asked for on 2026-12-11, once the four scenes were painted and in the game: the scenes are liked, but what lies behind them does not fit them. They are to be **insets of one diorama**, and the example given for it is the board's guide, **`concept_board.png`**: one slab of dusky purple-grey stone with a fat rounded rim, the corner scenes set into it with gold only round the scenes and on the mat, a plain sunken field between the upper and the lower scene, and a violet-blue mat with a gold knot in each corner. See **The diorama** in `GLOBE-TABLE-BLUEPRINT.md`.

What is wrong now, against that picture: each scene lies on a wooden panel with gold rails of its own, so there is gold round gold and wood on wood, and nothing holds the scene. In the example the board is stone and plain, the only gold near a scene is the scene's own rim, and the stone's rim runs round the outside of each corner.

**The four scenes are not painted again**, and **no new guide is needed: `concept_board.png` is the guide.** Two pictures are wanted:

| File | What it is | Where it goes |
|---|---|---|
| `side.png` | The board's left side: one tall slab of stone with its rim and its plain sunken field, nothing on it | Left of the mat, and mirrored right of it. It takes `wing.png`'s place |
| `mat.png` | The mat, as in the example | The middle, under the ring and the globe |

The table (`table.png`, under **The table and the mat (T1)**) shows past the board's shaped rim and in a window too narrow for scenes. Its prompt stands as it is, and it can wait.

What is different from the other prompts:

- **On flat green (#00FF00), not magenta.** Both have purple in them, as the example has, and the tool takes purple for magenta and eats holes in it. These two it cuts out of green. So here purple and violet are wanted, and **green is what must not be in them**.
- **Give `concept_board.png` with both prompts**, as the reference picture: the stone, the rim and the mat are described from it.
- **No gold on the stone.** The scenes bring their own gold rims, and the mat its own. Gold on the board as well is what is wrong now.
- **No wells painted for the scenes.** The whole field inside the rim is sunk, and the game sets a scene into each corner of it, snug against the rim, with a dark seam round it that the tool makes. (A painted well never has the shape of the slab that goes in it; the first prompts of this section asked for wells, and are replaced by these.)
- **Lit evenly from straight above**, with no light from one side: the side is mirrored for the right half of the board.
- **Exactly straight on**, flat like a plan. The tool cuts the slab straight across in three (the upper corner, the middle, the lower corner) and draws the middle longer or shorter as the window is higher or lower. So the middle of the slab must be plain: only the rim at its left and the lip at its right run straight through it.

The board is built with a stand-in side drawn by the tool. After `side.png` is saved, say so: the two cuts and where the scenes sit in it (`SIDE_CUT`, `SIDE_SCENE` in `tools/globe_table.py`) are set again by looking at the painting.

### The diorama's side: `art/PatchwerkForever_Thread_Globe/globe/table/side.png`

The left one. The tool mirrors it for the right side.

```text
The left side of the stone game board in the reference picture, alone: one tall upright slab of carved stone, seen exactly straight on from directly above, flat like a plan, with none of the small scenes, the mat, the ring or the globe on it. The stone is the same dusky purple-grey as in the reference picture. Along the slab's left edge, its top and its bottom runs a fat, rounded, raised rim as thick as a thumb, lighter lavender-grey along its top and darker on its flanks, chipped and nicked here and there. The rim's outer edge is shaped as in the reference picture: it swells outward in one broad rounded lobe round the upper left corner and in another round the lower left corner, and between the two lobes it runs perfectly straight, set a little further in, with a small pointed cusp where each lobe ends. Along the slab's right edge runs a slimmer raised lip of the same stone, perfectly straight from top to bottom. Inside the rim and the lip the whole slab is one flat sunken field of darker, smoother stone, a dusky mauve-grey: completely plain and empty, with only faint soft mottling, and a soft even shadow along the foot of the rim so that the field looks sunk. The middle third of the slab's height is the plainest part: nothing there but the straight rim at the left, the straight lip at the right and the bare field between them. No gold anywhere on it. Dark, quiet and low in contrast: the stone is a setting for brighter things. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky, thick rounded bevels with crisp painted highlights, small chips and nicks, smooth painted gradients. Not a photograph, not a 3D render. Lit softly and evenly from straight above, with no light from one side and no cast shadows. The whole slab complete, centred, upright and not turned, filling about 92 percent of the height of a 1:2 upright frame, on a flat bright green (#00FF00) background. Nothing stands on it: no objects, no scenes, no cards, no crystals, no gold, no letters or runes, no carving in the field, no green.
```

Look for: stone of the example's colour; a rim that is clearly raised and a field that is clearly sunk; the middle third plain; the right lip straight; no gold; no light from one side (the rim as bright at the bottom as at the top).

### The mat, for the diorama: `art/PatchwerkForever_Thread_Globe/globe/table/mat.png`

It lies in the board's middle between the two sides, whose lips lie over its left and right edges. The ring and the globe cover its middle: what shows is its border and its corners.

```text
The square cloth mat from the middle of the game board in the reference picture, alone, lying flat, seen from exactly straight above, with no ring and no globe on it: thick, heavy cloth of deep violet-blue, the same colour as in the reference picture, with a soft painted weave and a few fat, soft folds. Its edge is a fat rolled hem, slightly uneven as cloth is. A little in from the edge, along all four sides, runs a border of one thick twisted cord of bright yellow gold. In each of the four corners the cord ties into one large interlaced knot of three rounded loops, as in the reference picture, each knot about a sixth of the mat's width and lying wholly inside its corner. Inside the border the whole middle of the mat, two thirds of its width, is plain violet-blue cloth, a little darker toward the border: it is left empty, because a ring and a globe will stand on it. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky, the cord and the knots fat and raised from the cloth, the gold bright along its upper edges and deep in its creases, smooth painted gradients. Not a photograph, not a 3D render. Flat, even lighting from straight above, no light from one side, no cast shadows. The mat is square and straight, not turned, centred, filling 90 percent of a square 1:1 frame, on a flat bright green (#00FF00) background. No fringe, no tassels, no emblem, no crest, no letters, no objects on it, no green.
```

Look for: a plain square; the four knots whole and alike; the middle empty; the example's violet-blue.

If one comes out wrong, besides what **If a picture comes out wrong** says:

- **Scenes, a mat or a globe are painted on the slab** (the tool copied the whole reference): ask again with "only the bare stone slab: no scenes, no objects, nothing on it".
- **Wells or panels are carved into the field**: ask again with "one plain flat field inside the rim, no recesses, no panels".
- **Gold on the stone**: ask again with "stone only, no gold, no metal".
- **The slab is seen at a slant**: ask again with "a flat plan seen from exactly above, the right lip parallel to the picture's edge".
- **Lit from one side** (the rim bright at the top and dark at the bottom): ask again with "even light from straight above; the picture will be mirrored".
- **The middle of the slab is decorated or cracked**: ask again with "the middle third only bare smooth stone".
- **The outer edge will not keep its lobes**: a straight rim is good enough. Ask for "a straight rim along the left edge", still on green.
- **Green in the stone or the cloth**: ask again with "no green, no teal".
- **The mat has a fringe, or is not square**: ask again with "a plain square with hemmed edges, nothing hanging from it".

## The rest of the window, in the board's style

Asked for on 2026-12-11: the buttons, the panels and the window's frame are to match the board in `concept_board.png`. The addon draws them so since 2026-12-11, with stand-ins of the tool's making until these are painted; the tool takes each of these pictures, on magenta or on green, by the name given. Three materials, all from that picture:

| Material | What is made of it | Picture |
|---|---|---|
| Bright yellow gold, as the scenes' rims and the ring | Buttons, the close button, the scroll bar's thumb, the corner the window is sized by, the coordinates' plate, the dock board | `tab.png`, `knob.png`, `plaque.png` |
| The board's dusky purple-grey stone | The quest log, the legend, the level colors' key, the search box, the ledger's rim, the window's frame | `panel.png`, `frame.png` |
| Warm parchment, as the maps in the scenes | The zone's name (the ledger's page is a plain parchment colour, with no picture) | `cartouche.png` |

Give `concept_board.png` as the reference picture with each. The two of stone are on **flat green (#00FF00)**, because they have purple in them; the others stay on magenta. `panel.png` takes `folio.png`'s place (the leather is not wanted any more). `cartouche.png` and `plaque.png` are saved in the `globe` folder, not `globe/table`, over the ones there, and it is `python globe_more.py` that takes them. Tooltips and menus stay the game's own.

### Button: `art/PatchwerkForever_Thread_Globe/globe/table/tab.png`

```text
A blank game button seen straight from the front, by the same painter as the reference picture, in the look of the interface of the card game Hearthstone: a long chunky plate of the same bright yellow gold as the rims of the small scenes in the reference picture, with fat rounded corners and a thick raised bevelled rim all the way round, a crisp bright highlight along the rim's upper edge, a deep warm orange shade along its lower edge, and two or three small nicks. The face inside the rim is smooth, plain, light warm gold, a little lighter at the top, left completely blank for a word. The left and right ends are exactly alike and the middle is plain. Stylized, hand-painted, smooth gradients. Landscape 4:1, filling the frame, on a flat magenta (#FF00FF) background. No rivets, no gems, no letters, no ornament, no shadow, no purple, violet or pink.
```

### Close button: `art/PatchwerkForever_Thread_Globe/globe/table/knob.png`

```text
A small round game button seen straight from the front, by the same painter as the reference picture, in the look of the interface of the card game Hearthstone: a fat ring of the same bright yellow gold as the rims in the reference picture, bevelled and a little nicked, round a domed boss of deep red enamel, with a bold cross of two thick gold strokes on the red. A crisp highlight at the top of the ring and of the dome, a deep warm shade at the bottom. Stylized, chunky, hand-painted. A perfect circle, centred, filling 85 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No letters, no shadow, no purple, violet or pink.
```

### Panel: `art/PatchwerkForever_Thread_Globe/globe/table/panel.png`

Stretched to any size with its corners kept: so the rim must be the same all the way round, within the outer eighth of the width, and the inside plain and dark, because gold and white words are written on it.

```text
A tall blank tablet cut from the same stone as the game board in the reference picture, alone, seen exactly straight on, flat like a plan: an upright slab with fat rounded corners and a thick, rounded, raised rim of dusky lavender-grey stone all the way round, the same rim as the board's, chipped and nicked here and there, as wide as a finger. Inside the rim the whole tablet is one flat sunken field of very dark, smooth, dusky purple-slate stone with only faint soft mottling, completely plain and empty, with a soft even shadow along the foot of the rim. The rim is exactly alike on all four sides and all four corners are alike. Dark overall, so gold and white lettering read clearly on it. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone: chunky, thick rounded bevels with crisp painted highlights, smooth gradients. Lit softly and evenly from straight above, no light from one side, no cast shadows. Upright 1:2 (twice as tall as wide), filling the frame, on a flat bright green (#00FF00) background. No gold, no carving, no cracks across the field, no letters or runes, no objects, no green.
```

### Window frame: `art/PatchwerkForever_Thread_Globe/globe/table/frame.png`

Cut into four corners and four sides; a side's picture repeats along the side. It is drawn only 10 points across: one bold shape.

```text
An empty square frame cut from the same stone as the rim of the game board in the reference picture, seen exactly straight on: a slim, fat, rounded moulding of dusky lavender-grey stone, lighter along its top and darker on its flanks, plain along its length with only faint mottling and a few small chips, its four corners plain and softly rounded on the outside. All four sides exactly alike and perfectly straight. Lit softly and evenly from straight above, no light from one side. The opening inside the frame is completely filled with flat bright green (#00FF00), and so is the background outside it. The frame's outer edge fills 96 percent of a square 1:1 picture, and the moulding is about 6 percent of the picture's width across. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone. No gold, no corner caps, no carving, no letters, no picture, no shadow, no green.
```

### Zone's name: `art/PatchwerkForever_Thread_Globe/globe/cartouche.png`

```text
An empty title scroll for a fantasy game board, seen straight from the front, by the same painter as the reference picture, in the look of the card game Hearthstone: a wide, thick sheet of warm cream parchment, like the maps in the small scenes of the reference picture, with a fat rolled curl at its left end and another at its right, a thick bevelled edge with crisp highlights and two or three small tears, and a slim rod of bright yellow gold with a round knob showing in each curl. The flat middle, three quarters of its width, is plain clean parchment, evenly lit, left completely blank for writing. Chunky, hand-painted, smooth gradients. Centred, landscape 2:1, filling most of the frame, on a flat magenta (#FF00FF) background. No letters, no ink drawing, no ribbon, no shadow, no purple, violet or pink.
```

### Dock board: `art/PatchwerkForever_Thread_Globe/globe/plaque.png`

Dark words are written on it, and it is stretched to its text: plain inside, the rim alike all round.

```text
A blank nameplate for a fantasy game board, seen straight from the front, by the same painter as the reference picture, in the look of the card game Hearthstone: a chunky rectangle of the same bright yellow gold as the rims in the reference picture, with fat rounded corners, a thick raised bevelled rim, a crisp highlight along the rim's upper edge and a deep warm shade along its lower edge, and one small round stud in each corner. The face inside the rim is smooth, plain, light warm gold, left completely blank for writing. Hand-painted, smooth gradients. Centred, landscape 2:1, filling the frame, on a flat magenta (#FF00FF) background. No letters, no ornament, no shadow, no purple, violet or pink.
```

## The tell-tales (T6)

### Hearthstone: `art/PatchwerkForever_Thread_Globe/globe/table/hearthstone.png`

The stone that takes you to your inn. The glow is the game's, so the rune is painted dull. A rune of our own: a plain spiral.

```text
A smooth, fat oval river stone of cool blue-grey, worn round, with a bold spiral rune carved deep into its upper face; the carved line is dark and unlit, with a thin highlight along one side of the groove. Lying flat, seen from almost straight above and a touch from the front, so a sliver of its near side shows how thick it is. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, crisp bright highlights, a few small chips, a bold shape that reads when small, smooth painted gradients, deep soft shading. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edge. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No glow, no shadow on the background, no table, no letters, no purple, violet or pink.
```

### Storm glass: `art/PatchwerkForever_Thread_Globe/globe/table/stormglass.png`

The weather inside it is the game's, so the glass is painted clear.

```text
A storm glass: a sealed fat pear-shaped vessel of thick clear glass with a gold cap, held upright in a stout gold cradle on a round wooden foot. The liquid inside is perfectly clear and empty, the glass pale blue-white and see-through with one big crisp highlight at its upper left. Seen from a high angle, about 65 degrees above and from the front, so its top and a little of its front show. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick bevelled edges with crisp bright highlights, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No clouds or crystals inside, no shadow on the background, no table, no letters, no purple, violet or pink.
```

### Hourglass: `art/PatchwerkForever_Thread_Globe/globe/table/hourglass.png`

It is turned upside down by the game, so its top and bottom must be alike.

```text
A small stout hourglass: two fat glass bulbs joined at a narrow neck, each half full of bright gold sand, held between two thick round plates of dark turned wood joined by three stout gold posts. Its top and its bottom are exactly alike. Standing perfectly upright, seen straight from the front and only a very little from above. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick bevelled edges with crisp bright highlights, a few small nicks, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow on the background, no table, no letters, no purple, violet or pink.
```

### Mug, full and empty: `art/PatchwerkForever_Thread_Globe/globe/table/mug.png`, `mug_empty.png`

Make the full one first, then give it as the reference for the empty one, so only what is in it changes.

```text
A squat, fat tankard of dark wooden staves bound with two thick gold hoops, with a sturdy handle at its right side, a few dents and chips, filled nearly to the rim with dark amber tea. Seen from a high angle, about 65 degrees above and from the front, so the round surface of the tea and a little of the mug's front show. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick bevelled edges with crisp bright highlights, bold shapes that read when small, rich saturated colours, smooth painted gradients, deep soft shading in the creases. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No steam, no foam, no shadow on the background, no table, no letters, no purple, violet or pink.
```

```text
The very same tankard as in the reference picture, in the same place, at the same size and from the same angle, but empty: the inside of the mug shows, dark, with a thin brown ring of dried tea near its bottom. Nothing else changed. On a flat magenta (#FF00FF) background. No steam, no shadow on the background, no table, no letters, no purple, violet or pink.
```

### Pawn: `art/PatchwerkForever_Thread_Globe/globe/table/pawn.png`

Painted pale: the game tints it in each group member's class color.

```text
A small fat turned playing piece like a chess pawn: a big round ball of a head on a short waisted body and a wide thick foot, of pale ivory-white wood with a soft sheen and one crisp highlight on the head. Seen from a high angle, about 65 degrees above and from the front, so its top and a little of its front show. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, a bold shape that reads when small, smooth painted gradients, the light from the upper left. Nearly white and grey only, no colour. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No shadow on the background, no table, no face, no letters.
```

### The inkpot alone, and the quill lying: `art/PatchwerkForever_Thread_Globe/globe/table/inkpot.png`, `quill_lying.png`

For when you have discovered a place: the quill lies across the ledger and the pot stands empty. Give `inkpot_quill.png` as the reference for both.

```text
The very same squat round inkpot of dark blue glass with a fat gold collar as in the reference picture, in the same place, at the same size and from the same angle, but with no quill in it: the round mouth of the pot shows, with dark ink inside. On a flat magenta (#FF00FF) background. No quill, no shadow on the background, no table, no spilled ink, no purple, violet or pink.
```

```text
The same big white goose-feather quill as in the reference picture, alone, lying flat, seen from straight above: lying along the diagonal from the lower left, where its cut nib is, wet with a little black ink, to the upper right, where the feather ends. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, in the same style, colours and light as the reference picture. Centred, whole, filling about 85 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No inkpot, no shadow on the background, no table, no paper, no ink drops, no purple, violet or pink.
```

## The toys (T7)

### Skull: `art/PatchwerkForever_Thread_Globe/globe/table/skull.png`

```text
A chunky cartoon skull of old yellowed bone with a big round brow, large dark eye sockets and its lower jaw with a few fat teeth, a stub of cream candle stuck to the top of it with fat runs of melted wax down its brow, the wick dark and unlit. Seen from a high angle, about 65 degrees above and from the front, turned a little to the right. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, by the same painter as the reference picture: chunky and a little squashed, exaggerated proportions, thick shapes with crisp bright highlights, a few small chips and cracks, a bold shape that reads when small, smooth painted gradients, deep soft shading in the hollows, playful, not gruesome. Not a photograph, not a 3D render. Warm golden light from the upper left, a faint cool blue light on the lower right edges. Centred, whole, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No flame, no glow in the eyes, no shadow on the background, no table, no letters, no purple, violet or pink.
```

### Die: `art/PatchwerkForever_Thread_Globe/globe/table/die.png`

Blank: the tool puts the pips on, one picture for each number.

```text
One fat six-sided die carved of old yellowed bone, its corners and edges worn round and a little chipped, lying with one face up. That upper face is completely blank: no pips, no dots, no marks. Lying flat, seen from exactly straight above, so only the one blank square face shows, straight and not turned. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, in the same style, colours and light as the reference picture: a thick bevel round the face with a crisp highlight along its upper and left edges, smooth painted gradients. Centred, filling about 70 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No pips, no shadow on the background, no table, no purple, violet or pink.
```

### Coin, both sides: `art/PatchwerkForever_Thread_Globe/globe/table/coin_a.png`, `coin_b.png`

Coins of our own: no head of state, no crest from any game.

```text
A fat old coin of bright yellow gold, a little worn and not quite round, with a thick raised rim, seen from exactly straight above: on its face a bold raised eight-pointed compass star inside a ring of fat dots. Stylized hand-painted fantasy game art in the look of the game boards of the card game Hearthstone, in the same style, colours and light as the reference picture: chunky, crisp bright highlights along the upper left of every raised part, deep warm shade at the lower right, a few small nicks. A circle, centred, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No letters, no numbers, no shadow on the background, no table, no purple, violet or pink.
```

```text
The other side of the very same fat gold coin as in the reference picture, at the same size, seen from exactly straight above: on its face a bold raised sailing ship on three curling waves inside a ring of fat dots. The same gold, the same wear, the same light. A circle, centred, filling about 80 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No letters, no numbers, no shadow on the background, no table, no purple, violet or pink.
```

## The quest journal (1.13.0)

The quest log is a book that opens over the globe (`QuestLog.lua`). Its pictures are made by `tools/globe_journal.py`: until these are painted, it makes stand-ins from the base addon's parchment and leather. Save each one in `art/PatchwerkForever_Thread_Globe/globe/journal/` on flat magenta and run `python globe_journal.py` in `tools`: it cuts them out and writes them into `Art/Journal`. The words on the pages are dark ink and red-brown, so the pages must stay light and plain; the cover is seen only while the book opens and shuts, so it may be rich. Give the board's guide picture as the reference for each, so the book is of the board's world.

### Cover: `art/PatchwerkForever_Thread_Globe/globe/journal/cover.png`

The front of the shut book. It swings open over the spine, so its left edge is the spine's edge.

```text
The front cover of a thick fantasy journal, seen exactly straight on and flat, by the same painter as the reference picture, in the look of the game boards of the card game Hearthstone: rich dark red-brown leather over chunky boards, worn and soft at the edges, with a raised gold-tooled border a little in from the edge, fat gold corner pieces with a round stud in each, and in the middle a bold raised gold eight-pointed compass star inside a ring. Its left edge is straight and plain, where the spine would be; the other three edges are softly rounded. Hand-painted, chunky, thick bevels, crisp bright highlights along the upper left of every raised part, deep warm shade at the lower right, smooth painted gradients. Not a photograph, not a 3D render. Upright, portrait 3:4, filling the whole frame edge to edge, on a flat magenta (#FF00FF) background. No letters, no title, no lock, no straps, no shadow, no purple, violet or pink.
```

### Inside of the cover: `art/PatchwerkForever_Thread_Globe/globe/journal/cover_inside.png`

What shows of the cover as it swings past upright and lands on the left: paint it as the left half of the open book, its right edge at the spine.

```text
The inside of a fantasy journal's front cover, seen exactly straight on and flat, by the same painter as the reference picture, in the look of the card game Hearthstone's game boards: a marbled endpaper of swirling deep blue, teal and gold, pasted down inside a narrow turned-in rim of the same dark red-brown leather all round, the rim a little worn. Its right edge is straight and plain, where the spine would be. Hand-painted, smooth gradients, soft and low in contrast so it sits behind the page. Not a photograph. Upright, portrait 3:4, filling the whole frame edge to edge, on a flat magenta (#FF00FF) background. No letters, no shadow, no purple, violet or pink.
```

### Pages: `art/PatchwerkForever_Thread_Globe/globe/journal/pages.png`

The two pages of the open book side by side, as one picture: the tool cuts it down the middle. Keep them plain: the quest log is written on them.

```text
The two facing pages of an open fantasy journal, seen exactly from straight above and flat, by the same painter as the reference picture, in the look of the card game Hearthstone's game boards: warm cream parchment, a little uneven and aged, darker and warmer toward the outer edges, the two pages meeting at a soft shaded fold down the exact middle where the paper curves into the spine. Blank: completely empty pages. Hand-painted, smooth gradients, very low contrast and light, so dark writing reads well on every part of it. Not a photograph. Landscape 3:2, the two pages filling the whole frame edge to edge, on a flat magenta (#FF00FF) background. No writing of any kind, no lines, no stains, no shadow, no purple, violet or pink.
```

### Boards: `art/PatchwerkForever_Thread_Globe/globe/journal/boards.png`

The open book's leather under its pages, showing as a narrow rim round them.

```text
The open covers of a thick fantasy journal lying flat, seen exactly from straight above, by the same painter as the reference picture, in the look of the card game Hearthstone's game boards: dark red-brown leather over chunky boards, with a raised gold-tooled border running round the outer edges of both covers and fat gold corner pieces at the four outer corners, and the rounded leather spine running down the exact middle between them. Nothing lies on the covers: the inside is plain leather. Hand-painted, chunky, crisp highlights on the gold, deep warm shade, smooth painted gradients. Not a photograph. Landscape 2:1, filling the whole frame edge to edge, on a flat magenta (#FF00FF) background. No pages, no letters, no shadow, no purple, violet or pink.
```

### Ribbon: `art/PatchwerkForever_Thread_Globe/globe/journal/ribbon.png`

The bookmark that hangs over the top of the right page. The lower part of it marks the quest selected in the list.

```text
A single bookmark ribbon of rich red silk, hanging straight down, seen exactly from the front, by the same painter as the reference picture, in the look of the card game Hearthstone's game boards: a soft sheen along its middle, slightly darker edges, a little fold near its top, its lower end cut in a swallowtail notch. Hand-painted, smooth gradients. Not a photograph. Upright, very tall and narrow, portrait 1:4, filling the frame from top to bottom, on a flat magenta (#FF00FF) background. No shadow, no letters, no purple, violet or pink.
```

### Portrait ring: `art/PatchwerkForever_Thread_Globe/globe/journal/ring.png`

The gold ring round the creature a quest asks you to slay. The creature turns inside it, so its middle must be empty.

```text
A round gold frame for a portrait, seen exactly straight on, by the same painter as the reference picture, in the look of the card game Hearthstone's game boards: a chunky ring of bright yellow gold with a thick raised bevelled rim, a crisp highlight along its upper left and a deep warm shade at its lower right, four small round studs at the top, bottom, left and right. The whole middle inside the ring is empty, flat magenta. Hand-painted, smooth gradients. Not a photograph, not a 3D render. A perfect circle, centred, filling about 90 percent of a square 1:1 frame, on a flat magenta (#FF00FF) background. No portrait inside, no letters, no shadow, no purple, violet or pink.
```

## If a picture comes out wrong

- **Too real, too thin or too fine**: put the style first in the prompt and say it harder: "Stylized, chunky, squashed and exaggerated like a toy, thick bevels, hand-painted: not realistic". Give the guide and one thing that came out right as references.
- **Cards, a card frame, a crystal or a character of the card game appears**: add "an original object alone: no cards, no card frame, no crystals, no characters, no logos".
- **Purple, violet or pink in a thing**: the tool will eat it. Ask again with "no purple, violet or pink: the cool light is blue", or name the colour you want in its place.
- **It glows**: add "unlit, nothing glows, no magic light". The game adds what glows.
- **A shadow under the thing**: ask again with "floating on the flat magenta, casting no shadow at all". A faint one the tool can clean; a dark one it cannot.
- **A slanted or side view**: name the view first in the prompt ("Top-down view, almost straight from above:").
- **Too bright**: the things may be bright; the table and the mat must stay darker than the globe. For those, add "dark, deep, low contrast".
- **It does not match the others**: give the guide and one finished thing as references, and add "by the same painter as the references".
- **Letters or runes appear**: add "completely blank, no writing of any kind".

---

# Patchwerk Forever: the options window's art (base 2.10.0)

The family's options window is dressed in two pictures: the **parchment** the pages are written on, and the **leather** of the left column, where the parts are listed. Until yours are there, `tools/options_art.py` makes plain stand-ins of its own. The words on the page are dark ink and a rust red, so the parchment must stay light; the column's words are gold and cream, so the leather must stay dark.

Save each as `art/PatchwerkForever/<name>.png`. `build.py` (through `art.py`) makes it `addons/PatchwerkForever/Media/<name>.tga` on the next build, in place of the stand-in, at the nearest power of two on each side (keep it square). Both are stretched over their area, the parchment over 920 x 640 and the leather over a column 232 wide and 526 tall, so neither needs to tile, and anything drawn near the edges shows at the window's edges.

### Parchment: `art/PatchwerkForever/parchment.png`

```text
A sheet of old parchment seen flat from straight above, filling the whole frame. Warm light cream, gently uneven: soft pale-tan blotches, faint water stains, fine fibres and grain, the edges a little darker and worn as on an old page that has been handled. Light and even overall, so dark ink written on it reads clearly everywhere. Even lighting, no shadows, no folds, no tears, no writing, no drawings, no border. Square 1:1, 1024 x 1024.
```

### Leather: `art/PatchwerkForever/leather.png`

```text
A panel of dark brown tooled leather seen flat from straight above, filling the whole frame: the cover of an old, well-used book. Rich dark brown with a fine natural grain, a few soft creases and darker scuffs, slightly lighter wear in the middle. A single line of pale tan stitching runs down each long side, close to the edge. Dark overall, so gold and cream lettering read clearly on it. Even lighting, no shadows, no buckles, no studs, no lettering, no emblem. Square 1:1, 1024 x 1024.
```
