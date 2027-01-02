# The map: its data, picking and drawing

Loading the provinces, finding the province under the mouse, and drawing the
map. `hub/decisions.md` wins over this file.

Picking and drawing are separate. Picking reads the pixels of `regions.png` and
can be tested without a window. Drawing never decides what was clicked.

| Code | Class | Does |
|---|---|---|
| `scripts/sim/map.gd` | `SimMap`, a `RefCounted` | Loads and checks `provinces.json`; holds province data and state. Never touches the image |
| `scripts/ui/map_picker.gd` | `MapPicker`, a `RefCounted` | Checks the image, turns a point into a province id, works out the part in view |
| `scripts/ui/map_style.gd` | `MapStyle`, static functions | Turns numbers into colours, texts and marks |
| `scripts/ui/map_view.gd` | `MapView`, a `Control` | Draws, and reports hover and selection |

| Other spec | Owns |
|---|---|
| `provinces.md` | held, Grip needed, maximum Grip, starting state, reach |
| `suspicion-and-hunters.md` | Suspicion and its limits |
| `time-and-moon.md` | when a game starts; the engine |
| `play-screen.md` | where the map sits and how large it is, the font, the words in `names.json`, what is shown about a hovered or selected province |

Statements marked *(measured)* were checked against the two reference files, or
tried in Godot 4.8 with `--headless`, when this spec was written.

## What the player sees

- The six western provinces fill the middle of the screen. Each carries its name, its Grip against what it needs, and its Suspicion.
- Held provinces are gold with a small tower. The others are slate grey without one.
- Around them, darker and nameless, lies the land they cannot reach yet.
- Pointing at a province outlines it thinly. Clicking anywhere inside it selects it, with a heavy outline that stays.
- Clicking anything else clears the selection.

## 1. Files

### M1. The copies in `assets/`

| From | To |
|---|---|
| `hub/reference/map/provinces.json` | `assets/data/provinces.json` |
| `hub/reference/map/regions.png` | `assets/map/regions.png` |

- Both are copied byte for byte.
- Do **not** copy `regions.png.import`: it holds the `uid` and path of the reference file. Let Godot make a new one, set it as in M6, and commit it.
- The game reads only the copies. No file in `scripts/` or `scenes/` mentions `hub/` or `walachia_visual`.

### M2. The six provinces of Stage 1

In file order. Colours are red, green, blue from 0 to 255. Points are image
pixels, x then y, from the top left.

| Name | Id | Colour | Label point | Pixels in the image *(measured)* |
|---|---|---|---|---|
| Dolj | `dolj` | 0, 183, 255 | 200, 668 | 57,882 |
| Gorj | `gorj` | 0, 255, 187 | 651, 333 | 44,585 |
| Mehedinți | `mehedinti` | 255, 242, 0 | 269, 469 | 41,931 |
| Olt | `olt` | 102, 0, 255 | 409, 745 | 33,867 |
| Oltenia Plains | `oltenia_plains` | 225, 97, 97 | 441, 587 | 72,236 |
| Severin (home) | `severin` | 0, 17, 255 | 210, 215 | 97,051 |

The table is for readers and tests. No script in `scripts/` holds these ids,
names, colours or points.

## 2. Province data

### M3. Fields

The file is an object with `map_size` (width, height) and `provinces`, an array.

| Field | Needed for | Type | Used for |
|---|---|---|---|
| `id` | every region | text, not empty | the key everywhere |
| `stage_1` | every region | true or false | whether it is loaded |
| `color_key` | every region | three whole numbers, 0 to 255 | picking |
| `label_point` | every region | two whole numbers inside `map_size` | where the name goes |
| `neighbors` | every region | array of ids, may be empty | reach |
| `name` | loaded regions | text, not empty | display |
| `resource` | loaded regions | `"iron"`, `"food"` or `"goods"` | income |
| `yield` | loaded regions | whole number, 0 or more | income |
| `defence` | loaded regions | whole number, 0 or more | Grip and binding |
| `home` | one loaded region | true; absent means false | the hall |

- Fields needed only for loaded regions are not checked in the others, where they may be `null`.
- `suggested_name` and any unknown field are ignored.
- Godot reads every JSON number as a float *(measured)*. A whole number is one with no fraction; store it as `int`.

### M4. What is loaded

- **Loaded** provinces are those with `stage_1` true. Only they have state.
- **List order** is their order in the file. Every spec that says "list order" means this.
- A loaded province's neighbours are its `neighbors` that are also loaded, in the order written. The rest are dropped once the file has been checked. Gorj is left with Severin only.
- All regions, loaded or not, are kept in a second list with `id`, `color_key`, `label_point` and `stage_1`, because the view draws them and the picker must know their colours.

`SimMap` offers:

| Member | Meaning |
|---|---|
| `load_file(path: String = "res://assets/data/provinces.json") -> Array[String]` | Reads the file and calls `load_text`. Returns the errors |
| `load_text(text: String) -> Array[String]` | Replaces everything held. Returns the errors, empty if the data is good |
| `errors: Array[String]` | The result of the last load |
| `map_size: Vector2i` | |
| `ids: Array[String]` | Loaded ids, in list order |
| `provinces: Dictionary` | id to a Dictionary: the fields of M3 under the same names, plus the state `people`, `grip`, `suspicion` |
| `regions: Array[Dictionary]` | Every region, in file order |

Starting values of the state are in `provinces.md`. `SimEngine` makes its
`SimMap` with `load_file()` when the engine is created, so the data can be
checked before a game starts.

### M5. Invalid data

Every check runs on the whole file, loaded regions and others alike, except
where M3 says a field is needed only for loaded ones. All problems are
collected, not only the first. Checks 1 and 2 stop the load. A region that fails
check 3 is left out of the later checks, except that its id, if readable, still
counts as known. Another region that names it as a neighbour gets no error 10 for it.

`{region}` is the id, or `#` and the position in the array (from 0) if the id is unreadable.

| # | Wrong | Error text |
|---|---|---|
| 1 | The file cannot be read | `provinces.json: cannot be read` |
| 2 | Not JSON; or not an object; or `map_size` is not two whole numbers above 0; or `provinces` is not an array | `provinces.json: not a map file ({what})` |
| 3 | A needed field is missing, of the wrong type, or out of range | `{region}: bad or missing {field}` |
| 4 | Two regions with one id | `{region}: id used twice` |
| 5 | Two regions with one colour | `{region}: same colour as {other}` |
| 6 | The colour is 0, 0, 0, which means "outside the map" | `{region}: black cannot be a region's colour` |
| 7 | A neighbour that is no region in the file | `{region}: unknown neighbour {other}` |
| 8 | A region that is its own neighbour | `{region}: is its own neighbour` |
| 9 | A neighbour listed twice | `{region}: neighbour {other} listed twice` |
| 10 | A neighbour that does not point back | `{region}: {other} does not list it as a neighbour` |
| 11 | No region has `stage_1` true | `provinces.json: no province to load` |
| 12 | The number of regions with `home` true is not 1, or that region is not loaded | `provinces.json: needs exactly one home among the loaded provinces` |

- Errors are listed in the order of the table, and within one check in file order. Checks 4 and 5 name the later region as `{region}`.
- Check 12 is skipped when check 11 fails.
- With any error, `ids`, `provinces` and `regions` are empty. A half-loaded map is never used.
- `SimMap` prints nothing. The main screen asks for the errors of `SimMap` and then of `MapPicker` (M7) before it starts a game. If there are any, it shows "The map data cannot be used." with the errors under it, prints them with `printerr`, and does not call `new_game`. `play-screen.md` decides the layout.

## 3. The image

### M6. Import settings

`assets/map/regions.png.import` is committed, with `importer="texture"` and:

| Key under `[params]` | Value | Why |
|---|---|---|
| `compress/mode` | `0` (Lossless) | 1 (Lossy), 2 (VRAM compressed) and 4 (Basis Universal) change colours *(measured)*. 3 (VRAM uncompressed) keeps them, but is not used |
| `mipmaps/generate` | `false` | no smaller, blended copies |
| `process/size_limit` | `0` | a limit shrinks the image |
| `process/fix_alpha_border` | `false` | the pixels are left alone |
| `process/premult_alpha` | `false` | the same |
| `detect_3d/compress_to` | `0` (Disabled) | the editor can never switch it to compressed by itself |

Everything else stays at Godot's default.

**Filtering is not an import setting in Godot 4.** It belongs to the node that
draws the texture. The game never draws this texture (M14), so nothing filters
it. Any debug view that does must set `texture_filter` to
`TEXTURE_FILTER_NEAREST`.

### M7. Reading the pixels

1. `load("res://assets/map/regions.png")` gives a `Texture2D`.
2. `get_image()` gives its `Image`. This works with `--headless` *(measured)*.
3. Check the image (below), then convert it to `Image.FORMAT_RGB8`.
4. Keep `get_data()`. The pixel at x, y is the three bytes from `3 * (y * width + x)`.

Do not use `Image.load_from_file` in the game: it fails in an exported build.
Colours are compared as whole bytes, never as floats and never as "nearest".

`MapPicker.new(image: Image, sim_map: SimMap)` checks the image once and fills
its own `errors: Array[String]`:

| # | Wrong | Error text |
|---|---|---|
| 1 | The image is null or empty | `regions.png: cannot be read` |
| 2 | `is_compressed()` is true | `regions.png: imported with compression` |
| 3 | `has_mipmaps()` is true | `regions.png: imported with mipmaps` |
| 4 | Its size is not `map_size` | `regions.png: is {w} by {h}, should be {w} by {h}` |
| 5 | Some pixels are neither black nor the colour of a region in the file | `regions.png: {n} pixels of unknown colour, the first at {x}, {y}` |
| 6 | A region has no pixel | `{region}: not in regions.png` |
| 7 | A region's `label_point` is not on its own colour | `{region}: label point is outside it` |

- Checks 1 to 4 each stop the checking. Checks 5 to 7 are all reported. "First" is the topmost, then leftmost. Check 7 skips a region that failed check 6.
- With any error, every pick returns `""`.
- If `sim_map.errors` is not empty, the picker checks nothing and has the one error `regions.png: not checked, the province data is invalid`.
- One pass over all pixels does these checks and also finds each region's bounds. It took 0.7 seconds *(measured)*. It happens once, at launch, and never on a click.

## 4. Picking

### M8. From a point to a pixel

The map is shown with one **scale** (screen pixels for each image pixel, the
same in both directions) and one **offset** (where the top left corner of image
pixel 0, 0 falls). "Screen" means the map view's own coordinates, the ones
`_gui_input` gives; Godot has already undone any stretching of the window.

`static func screen_to_pixel(point: Vector2, scale: float, offset: Vector2) -> Vector2i`

- x = floor((point.x − offset.x) ÷ scale), and the same for y.
- Use `floori`, not `int()`. `int()` rounds −0.5 to 0 and would make a strip outside the image count as inside.
- If the scale is 0, negative or not finite, or the point or offset is not finite, the result is −1, −1.

The centre of image pixel p is on screen at offset + (p + 0.5) × scale.

### M9. From a pixel to a province

`func province_at(pixel: Vector2i) -> String` and
`func pick(point: Vector2, scale: float, offset: Vector2) -> String`, which is
one after the other. Both return a loaded province's id, or `""` for nothing.

| The pixel is | Result |
|---|---|
| outside the image: x or y below 0, x ≥ 1536, y ≥ 1024 | `""` |
| black, including the small black gaps where some regions meet | `""` |
| the exact colour of a region that is not loaded | `""` |
| the exact colour of a loaded province | its id |

The limits come from the image's size, not from constants.

### M10. Borders

Every pixel has one colour, so it belongs to one province or none. There is no
tolerance and no search nearby. A pixel's area on screen includes its left and
top edges and not its right and bottom ones. With scale 1 and offset 0, 0, the
point 285.75, 740.5 is Dolj and 286.0, 740.5 is Olt.

Neighbouring pixels to test with *(measured)*:

| Pixel | Gives | Next to it | Gives |
|---|---|---|---|
| 285, 740 | `dolj` | 286, 740 | `olt` |
| 290, 618 | `dolj` | 291, 618 | `oltenia_plains` |
| 362, 551 | `mehedinti` | 362, 552 | `oltenia_plains` |
| 424, 353 | `severin` | 424, 354 | `""` (`unnamed_4`, not loaded) |
| 139, 420 | `mehedinti` | 138, 420 | `""` (black) |

The drawn outline is slightly smoothed (M14), so at a border it can differ from
the picked province by about one image pixel. The pick is right.

### M11. The part in view

Stage 1 has no panning and no zooming. The whole part in view always fits.

1. Take the smallest rectangle around every pixel of the loaded provinces.
2. Grow it by 24 image pixels on each side.
3. Cut it to the image.

With the six provinces the first step gives x 53 to 864 and y 65 to 836
*(measured)*, so the part in view is **`Rect2i(29, 41, 860, 820)`**: the left
58% of the image. It is worked out from the data and never written in code, so
that Stage 3 needs no change here.

`static func fit(part: Rect2i, area: Vector2) -> Dictionary` gives
`{"scale": float, "offset": Vector2}` for a map view of size `area`:

- scale = the smaller of area.x ÷ part width and area.y ÷ part height
- offset = (area − part size × scale) ÷ 2 − part position × scale, so the part is centred

| Area | Scale | Offset |
|---|---|---|
| 1000 × 820 | 1.0 | 41, −41 |
| 645 × 615 | 0.75 | −21.75, −30.75 |
| 1720 × 1700 | 2.0 | −58, −52 |

- Parts of the image beyond the part in view are still drawn and can be picked if the area has room for them. Nothing is drawn outside the control (`clip_contents` true).
- It is worked out again whenever the control changes size. Selection is kept.
- An area with a side of 0 or less gives scale 0, so nothing is drawn or picked.
- `play-screen.md` should give the map at least 602 × 574 (scale 0.7).

## 5. Hover and selection

### M12. What `MapView` offers

| Member | Meaning |
|---|---|
| `setup(sim_map: SimMap, picker: MapPicker)` | Called once, when neither has errors |
| `refresh()` | Draw again from the present state. Called after every call to the engine |
| `hovered: String`, `selected: String` | A loaded id, or `""` |
| `select(id: String)` | Selects from outside, by the rules of M13. An id that is not loaded counts as `""` |
| signal `province_hovered(id: String)` | `hovered` changed |
| signal `province_selected(id: String)` | `selected` changed |

The view never changes the state of a province and never calls an action.

### M13. Rules

1. When the mouse moves over the control, `hovered` becomes the pick at that point. When the mouse leaves the control it becomes `""`.
2. When the left button is **pressed**, `selected` becomes the pick at that point. If that is `""`, the selection is cleared. Other buttons do nothing.
3. A signal is sent only when the value really changes. Clicking the selected province again does nothing and sends nothing.
4. Names and marks drawn on the map do not catch the mouse. A click on a name picks the pixel beneath it.
5. Hover and selection work at all times, also while an event or the hunters wait for an answer and after the game is over, because looking is not an action. If a window lies over the map it gets the mouse and the map does not.
6. At the start nothing is hovered or selected.

## 6. Drawing

### M14. Shapes

The game draws the regions itself, from shapes made once at launch out of
`regions.png`:

- For each region, make a `BitMap` of its bounds with its own pixels set, and call `opaque_to_polygons(rect, 1.0)`. Move the result by the position of the bounds.
- Each of the 24 regions gives exactly one polygon, which triangulates, contains its label point, and has an area within 1% of the region's number of pixels *(measured; 0.25 seconds for all)*.
- If a region ever gives several polygons, all are drawn.
- Scale and offset are those of M11, the same as for picking.

Widths and text sizes below are in screen pixels and do not change with the
scale. Order, from the back:

| # | What | How |
|---|---|---|
| 1 | Background | `#0B0C0E` |
| 2 | Regions not loaded | fill `#191B1F`, outline 1 wide `#2A2D33`. No name, no mark, no hover |
| 3 | Loaded provinces | fill from M15, then outline 2 wide `#0B0C0E` |
| 4 | Hovered province, unless it is also the selected one | outline 5 wide `#16130D`, and on it 2 wide `#FFFFFF` |
| 5 | Selected province | outline 9 wide `#16130D`, and on it 5 wide `#FFFFFF` |
| 6 | Labels of every loaded province | M16 |

A province both hovered and selected shows only the outline for selected.
Outlines follow the whole border of the province and are closed.

### M15. Fill by Grip

| | Lowest | Highest | Position between them |
|---|---|---|---|
| Not held | `#33373E` at Grip 0 | `#4F5661` (never quite reached) | Grip ÷ Grip needed |
| Held | `#C9A227` at Grip needed | `#F0CC55` at maximum Grip | (Grip − needed) ÷ (maximum − needed) |

The colour is `low.lerp(high, position)`. Nothing is between slate and gold: the
fill jumps when the province becomes held. The brightest slate against the
darkest gold is a contrast of 3.06 to 1 *(measured)*, so the two differ in a
grey picture as well.

Dolj needs 5 and has a maximum of 8: at Grip 4 its position is 0.8 on the slate
range, at 5 it is 0 on the gold range, at 8 it is 1.

### M16. Labels and marks

Three lines, centred together on the middle of the pixel `label_point`:

| Line | Content | Size |
|---|---|---|
| 1 | The province's `name`, as written in the data | 18 |
| 2 | On held provinces only, the tower; then "{Grip word} {grip}/{needed}" | 14 |
| 3 | The Suspicion mark, then "{suspicion}/10" | 14 |

- Text in lines 1 and 2 is `#F2EFE6` on provinces not held and `#16130D` on held ones. Contrast is at least 6.4 to 1 *(measured)*.
- **The tower** is a drawn shape 12 wide and 14 high: a rectangle with three teeth on top, in the text's colour. It is not a letter of the font.
- **Line 3** sits on its own rounded plate of `#16130D`, so it reads the same on slate and on gold.
- The word for Grip comes from `names.json`, whose keys `play-screen.md` defines. The 10 is the maximum Suspicion in `SimBalance`.

**The Suspicion mark** is a drawn shape 14 wide:

| Suspicion | Shape | Colour of shape and number |
|---|---|---|
| 0 | a closed eye: one curved line | `#A8A8A8` |
| 1 to 9 | an open eye: an almond outline with a filled pupil | `#FFB347` |
| 10 | a filled triangle, point up, with a `!` cut out of it | `#FF7A6B` |

It is shown on every loaded province, held or not.

### M17. Not by colour alone

| Shown | By colour | And by |
|---|---|---|
| Held or not | gold or slate | the tower; the two numbers; lightness |
| Amount of Grip | shade | the number |
| Amount of Suspicion | colour of the mark | the number |
| Suspicion none, some, full | colour of the mark | three different shapes |
| Hovered, selected | none | width of the outline |
| Not loaded | darker | no name and no marks |

### M18. `MapStyle`

So that M15 to M17 can be tested without a window:

`static func province(grip: int, needed: int, maximum: int, suspicion: int, suspicion_max: int) -> Dictionary`

returns `{"fill": Color, "text": Color, "tower": bool, "grip_numbers": String, "mark": String, "mark_numbers": String, "mark_color": Color}`.
`mark` is `"closed"`, `"open"` or `"alarm"`. `grip_numbers` is like `"6/7"`.
Held, needed and maximum come from the functions of `provinces.md`; the view
works out none of them. Colours and sizes are named constants at the top of
`map_style.gd`. They are not rules, so they do not belong in `SimBalance`.

## 7. Headless tests

In `tests/test_map_data.gd`, `tests/test_map_picker.gd` and
`tests/test_map_view.gd`, run by `tests/run_tests.gd`. Nothing here uses chance,
so there is no seed to fix. Tests use the real files unless a row says
otherwise. Bad data is made by changing a parsed copy of the real file and
passing `JSON.stringify` of it to `load_text`; no broken file is stored.

**The independent source.** Picker tests must not trust the import they check.
They read the PNG itself: `FileAccess.get_file_as_bytes` on
`res://assets/map/regions.png`, then `Image.load_png_from_buffer`
*(measured: gives RGB8 and no warning)*. This is the "true image". The expected
id of a pixel is the `id` whose `color_key` matches it in `provinces.json`, if
`stage_1` is true, and otherwise `""`.

### Data

| # | Rule | Test |
|---|---|---|
| D1 | M1, M2 | The real file loads with no error. `ids` are the six of M2 in that order, and name, colour and label point of each match M2 |
| D2 | M4 | Neighbours after loading: Dolj: Mehedinți, Olt, Oltenia Plains. Gorj: Severin. Mehedinți: Dolj, Oltenia Plains, Severin. Olt: Dolj, Oltenia Plains. Oltenia Plains: Dolj, Mehedinți, Olt. Severin: Gorj, Mehedinți. `regions` has 24 entries |
| D3 | M3 | `yield`, `defence`, the colour and the label point are `int`. Mehedinți's name ends in U+021B (ț with a comma) and `i` |
| D4 | M5 | One case for each of the 12 rows. The whole expected text is among the errors; some faults rightly cause others too. For row 10, remove `dolj` from Olt's neighbours: `dolj: olt does not list it as a neighbour`. For row 5, give `gorj` Dolj's colour: `gorj: same colour as dolj`. For row 3, one case for each field of M3, `home` excepted, and one each for a yield of 1.5 and a colour of 256 |
| D5 | M5 | Two faults at once give both errors, in the order of the table. After any error `ids`, `provinces` and `regions` are empty, and loading the good text afterwards works |
| D6 | M3 | The `null` names and defences of regions not loaded give no error. The same `null` in a loaded one does |
| D7 | M1, M2 | No `.gd` or `.tscn` file under `scripts/` or `scenes/` contains `hub/` or `walachia_visual`. No `map*.gd` file there contains any of the six ids or names as a whole word |

### Import settings

| # | Rule | Test |
|---|---|---|
| I1 | M6 | Open `res://assets/map/regions.png.import` with `ConfigFile`. `remap/importer` is `texture`, and every key of M6 is present under `params` with its exact value. **This is the only test that notices VRAM uncompressed**, which leaves every pixel right |
| I2 | M6, M7 | The image from `load(...).get_image()` is not compressed, has no mipmaps, is 1536 × 1024, and after conversion to RGB8 its `get_data()` equals the true image's. This notices Lossy, VRAM compressed, Basis Universal, mipmaps and a size limit *(each measured)* |
| I3 | M7 | The imported image has exactly 25 colours: black and the 24 of the file. Each of the six has the number of pixels in M2 |
| I4 | M7 | `MapPicker` with the imported image has no errors |
| I5 | M7 | The checks can fail. Change copies of the true image: `compress(Image.COMPRESS_S3TC)` gives error 2; `generate_mipmaps()` error 3; resized to 768 × 512 error 4; resized to 768 × 512 and back with `INTERPOLATE_BILINEAR` error 5; Olt's pixels painted black error 6 for `olt`; one pixel of another colour at Olt's label point error 7. A null image gives error 1. In each case the picker has that error and a pick at Dolj's label point gives `""` |

### Picking

Used below: **five views**, as scale and offset: 1.0 and (0, 0); 0.5 and (13, 7);
0.73 and (−21.3, 40.6); 1.7 and (−300.25, −80.5); 2.0 and (5, −9).

| # | Rule | Test |
|---|---|---|
| P1 | M8, M9 | **The main test.** For each of the five views, take every pixel whose x and y both divide by 4, in the whole image (98,304 of them). Pick at its centre on screen, and compare with the expected id. All must match, `""` included. Count the matches for each province, so that the test cannot pass by testing nothing: Dolj 3,620, Gorj 2,784, Mehedinți 2,615, Olt 2,113, Oltenia Plains 4,517, Severin 6,061 in each view *(measured)* |
| P2 | M9 | Each label point gives its own province, in all five views |
| P3 | M9, black | Pixels 10, 10; 1535, 1023; and 740, 263, a gap between regions: `""`, in all five views |
| P4 | M9, not loaded | The label points of all 18 other regions, among them 427, 417 (`unnamed_4`) and 672, 763 (`teleorman`): `""`, in all five views |
| P5 | M8, M9, outside | `province_at` with x −1, y −1, x 1536 and y 1024, each with the other number inside: `""` and no error printed. `screen_to_pixel` at scale 2 and offset (5, −9): point (4.5, 0) has x −1, not 0. So that black cannot hide a mistake, repeat on a made-up 2 × 2 image in one loaded colour: pixels −1 and 2 in each direction give `""`, and the four pixels give the id |
| P6 | M10 | The ten pixels of the table in M10, at their centres, in all five views. Then the two points in the text of M10 |
| P7 | M8 | Scale 0, −1, `NAN` and `INF`, and a point with `NAN`: `""` and no error printed |
| P8 | M11 | The part in view is `Rect2i(29, 41, 860, 820)`. `fit` gives the three rows of the table, within 0.001. For each, the four corners of the part are inside the area, within 0.001 |
| P9 | M11 | With `fit` for 1000 × 820, a pick at (241.5, 627.5) gives `dolj`. An area of 0 × 0 gives scale 0 and every pick is `""` |
| P10 | M2, map data | The neighbours in the file are exactly the regions that touch in the true image, for all 24. Two regions touch when a pixel of one is directly left of, right of, above or below a pixel of the other *(measured: they agree)* |

### Adding a province with data alone

No script is changed in either test, and the real files stay as they are.

| # | Test |
|---|---|
| A1 | **A region already drawn.** In a copy of the data set `stage_1` of `teleorman` to true. It loads without errors. `ids` has seven entries with `teleorman` last. Olt and Oltenia Plains now have it as a neighbour, and its own are Olt and Oltenia Plains. A picker on the real image gives `teleorman` at 672, 763 and still `""` at 427, 417. The part in view becomes `Rect2i(29, 41, 860, 858)`. A `MapView` set up with these has a shape and a label for it |
| A2 | **A region that is new.** In a copy of the true image fill `Rect2i(1495, 400, 30, 30)`, which is all black *(measured)*, with the colour 1, 2, 3. Append to the data: id `testland`, name "Testland", resource `food`, yield 1, defence 1, `stage_1` true, colour 1, 2, 3, label point 1510, 415, no neighbours. Everything loads without errors, `testland` is seventh, all 900 pixels pick it, pixel 1494, 415 gives `""`, and the part in view becomes `Rect2i(29, 41, 1507, 820)` |

### View

`MapView` is created in the test, given a `size` of 1000 × 820, and set up.
Events are made by hand and passed to `_gui_input`; no window is needed
*(measured)*. Free the view at the end of each test.

| # | Rule | Test |
|---|---|---|
| V1 | M13 | Move to (241.5, 627.5): `province_hovered("dolj")` once. Move one pixel further inside Dolj: nothing. Move to (5, 5): `province_hovered("")`. Move back, then send `NOTIFICATION_MOUSE_EXIT`: `""` again |
| V2 | M13 | Press the left button at the same point: `province_selected("dolj")` once. Press again: nothing. The right button over Olt: nothing. The left button at (5, 5): `province_selected("")`. Releasing the button never sends anything |
| V3 | M12 | `select("olt")` sends the signal once; `select("teleorman")` and `select("nonsense")` clear the selection |
| V4 | M11 | Select Olt, change the size to 645 × 615: Olt is still selected, and a press at the new place of Dolj's label point, (128.625, 470.625), selects Dolj |
| V5 | M14 | Each of the 24 regions has one polygon. It contains the region's label point, its area is within 1% of the region's pixels, and `Geometry2D.triangulate_polygon` gives a result |
| V6 | M15, M16 | `MapStyle.province` with needed 7 and maximum 10: Grip 0 is exactly `#33373E`, no tower, "0/7"; 6 has no tower and light text; 7 is exactly `#C9A227` with the tower, dark text and "7/7"; 10 is exactly `#F0CC55` and "10/7" |
| V7 | M16 | Suspicion 0 `"closed"`; 1, 5 and 9 `"open"`; 10 `"alarm"`, with their colours and "0/10" to "10/10" |
| V8 | M17 | For every needed and maximum that occurs in the six provinces, every Grip not held has a contrast of at least 3 to 1 with every Grip held, by the WCAG formula. `tower` is true exactly when held |
| V9 | M12 | The state of every province is the same before and after V1 to V4 |

### To look at once, by a person

Headless Godot draws nothing, so the builder runs the game and reports on:

1. Every name is whole, with ț right in Mehedinți, and no two labels overlap.
2. Held and not held, and the three Suspicion shapes, can be told apart in a screenshot turned grey.
3. Hover and selection look different from each other on slate and on gold.
4. Outlines follow the borders with no visible gaps between provinces.
5. The two copies of M1 are equal to the reference files (compare the bytes once, when they are made).

## Open questions

Each is the analyst's choice where the owner's words leave room.

1. **A click on nothing clears the selection.** The alternative is to leave it as it was.
2. **No panning or zooming in Stage 1.** The six provinces always fit in view, with a margin of 24 image pixels.
3. **Selection happens when the button is pressed,** not when it is released.
4. **Looking is always allowed,** also during an event and after the end.
5. **Gold for held and slate for not held,** and every other colour, width and text size. All are first choices to adjust after seeing them.
6. **Grip and Suspicion are always written on the map as numbers,** not only on hover. It is the simplest way not to rely on colour.
7. **Suspicion is an eye:** closed at 0, open from 1, a warning triangle at 10. There is no middle step, for example at 7.
8. **Maximum Grip is shown against what is needed,** so a full Dolj reads "8/5". The alternative is "5/5 +3".
9. **Labels can cross a border on a small screen.** A block of 140 × 66 stays inside all six provinces from scale 0.92, which is a map of about 790 × 755. Below that it can reach over a border, most of all in Olt and Oltenia Plains. Picking is not affected.
10. **Regions outside Stage 1 are drawn dark and nameless.** The alternative is to leave them out, which would make Gorj look like an island.
11. **The player cannot tell why such a region does nothing.** There is no tooltip for it.
12. **All 24 regions are checked when the file loads,** not only the six, so that mistakes show before Stage 3. An error in an unused region therefore stops the game from starting.
13. **Any error in the map data stops the game,** rather than playing on with what could be read.
14. **Outlines are smoothed by up to about one image pixel,** because exact ones look like stairs when enlarged.
15. **Names of files, classes and functions** under `scripts/ui/`, and the members of `SimMap` in M4, are proposed here because the shared list does not give them.
16. **All error texts** are drafts. They are in English and meant for whoever edits the data.
