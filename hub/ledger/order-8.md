# Order 8: Spec: the map, its data, picking and drawing

- Type: spec
- Maker: analyst-1

- Type: spec
- Writes: hub/specs/map.md

## Goal
A builder can write the province data loading, the clickable map and its drawing from this spec.

Read first: hub/reference/map-notes.md, hub/reference/map/provinces.json, the image hub/reference/map/regions.png, hub/decisions.md (Working decisions, Provinces) and hub/gdd.md (The screen).

Cover:
- Copying `provinces.json` and `regions.png` from hub/reference/map/ into `assets/`. The game reads only the copies.
- The fields the game uses, which regions are loaded (`stage_1` true), and that neighbours outside them are ignored. The order of the file is the province list order used elsewhere.
- What makes the data invalid, and how that is reported: for example a neighbour that does not point back, or two regions with one colour.
- Import settings for `regions.png`: no compression, no filtering, no mipmaps, and how the code reads its pixels.
- Picking: from a point on screen to a pixel of the 1536 by 1024 image, at any scale and offset, then to a province by exact colour. Black, and regions outside Stage 1, select nothing.
- Drawing: the game draws the regions itself and does not use the labelled picture `walachia_visual.jpg`. Fill by Grip, with a clear difference between not held and held; a mark for Suspicion; outlines for the hovered and the selected province; the names at `label_point`; and how the regions outside Stage 1 look.
- Keep picking and drawing apart: picking is a function that can be tested without a window.
- Showing Grip and Suspicion must not rely on colour alone.
- Which part of the map is in view in Stage 1, since the six provinces are in the west.

## Shared words and boundaries
Nine specs are being written side by side and you cannot read the others. Use these names exactly. For a rule another spec owns, name that spec and do not restate the rule.
- Owners: `time-and-moon.md` (engine, calendar, order of a moon, endings); `lord-and-actions.md` (attributes, Blood, Tether, hunt, study, meditate, wait, how chances are shown); `provinces.md` (held, Grip, bind, income, growth); `suspicion-and-hunters.md` (Suspicion, rumour, fading, fortify, bounty, hunters, wounds); `stillness.md` (sleep); `events.md` (events and their data); `map.md` (province data, picking, drawing); `play-screen.md` (interface layout, names, font); `simulation.md` (the 500-game test).
- Code: `scripts/sim/map.gd` (`SimMap`) holds province data and state and never needs a scene. The map view and the picking function are in `scripts/ui/`. The other rules classes are `SimBalance`, `SimEngine`, `SimLord` and `SimEvents`.
- Data: `assets/data/provinces.json`, `assets/data/events.json` (events and ending texts), `assets/data/names.json` (display names of things that are not provinces), `assets/map/regions.png`. Province names come from `provinces.json`.
- State of a province: `id`, `people`, `grip`, `suspicion`. Held is worked out from Grip, not stored.
- The map view tells the rest of the interface which province was hovered or selected by its id. `play-screen.md` decides what is then shown.
- Rules code holds no province names. The home province is the one with `home: true` in the data.

## Scope
hub/specs/map.md only.

## Done when
- The file exists, and it is the only file changed.
- It lists the six Stage 1 provinces with id, colour and label point, matching hub/reference/map/provinces.json.
- It describes a headless test that checks picking against `regions.png` for all six provinces, using many pixels of each and not only the label points, and at more than one scale and offset.
- It covers these cases: a click on black; on a region outside Stage 1; outside the image; on a pixel at the border of two provinces.
- It describes a test that adds a province using data alone.
- It states the exact import settings, and how a test would notice that they are wrong.
- Nothing contradicts hub/decisions.md, and every choice the analyst made is under Open questions.
