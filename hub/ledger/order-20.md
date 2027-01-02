# Order 20: The map view: region shapes, hover, selection and MapStyle

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/map.md, sections 5 and 6 (M12 to M15, M17, M18), with the table of marks in M16 for `MapStyle`

## Goal
The map is a control that draws the regions from `regions.png`, outlines the province under the mouse and the chosen one, and reports both by id. The colours, texts and marks for Grip and Suspicion are worked out by a function that is tested. Filling the provinces by Grip and writing on them comes in the next map order, because the rules for held are being built now.

## Build
- `scripts/ui/map_style.gd`, class `MapStyle`: `province(...)` exactly as in M18, with the values of M15 and M16. Colours and sizes of M14 to M16 are named constants at the top.
- `scripts/ui/map_view.gd`, class `MapView`, a `Control`:
  - every member of M12 and every rule of M13;
  - the shapes of M14, made once in `setup` from the pixels of `regions.png`. Keep them readable by a test, for each region id;
  - layers 1 to 5 of the table in M14, at the scale and offset of `MapPicker.fit`, worked out again when the size changes, with `clip_contents` true.
- For now every loaded province is filled with the slate of Grip 0, `#33373E`, whatever its Grip. Keep the fill in one small function, so that the next order changes only that.
- If the shapes need something from `MapPicker` that it does not give yet, such as the checked image, add a read-only member to it. Its present behaviour and tests do not change.
- Commit the `.uid` files Godot makes for the new scripts.

## Not in this order
- Layer 6, the names and marks (M16), and the fill by Grip inside `MapView`. They need `SimMap`'s functions for held and Grip needed, and the word for Grip in `names.json`. Other orders are building both now. Do not work out held or Grip needed here.
- Placing the map in a scene. Do not change `scenes/`, `project.godot`, anything in `scripts/sim/`, `tests/run_tests.gd`, `assets/`, or the `Counter` script and its test.

## Scope
scripts/ui/map_view.gd, scripts/ui/map_style.gd, scripts/ui/map_picker.gd (only an added read-only member, if needed), tests/test_map_view.gd, and the files Godot makes beside them.

## Done when
- Tests V1 to V9 of hub/specs/map.md exist in tests/test_map_view.gd and pass. For V8 the test takes each province's defence from the data and writes out needed as 3 + 2 × defence and maximum as 3 more.
- The `MapView` sentence of test A1 is tested for the shape: with `teleorman` loaded through changed data, the view has a shape for it and a click on its label point selects it. Its label comes in the next order.
- A test adds a region as in test A2 and finds a shape for it, with no change to a script.
- `setup` is timed once, and the time is in the report. The spec measured 0.25 seconds for the shapes.
- No `map*.gd` file holds a province id or name; test D7 still passes.
- Run the view once in a window with a temporary scene that is not committed. Report on points 3 and 4 of "To look at once, by a person" in the spec: hover and selection look different from each other on slate, and outlines follow the borders without gaps. If no window can be opened where you work, say so in the report.
- The README's import and test commands pass, and their output is in the report.
