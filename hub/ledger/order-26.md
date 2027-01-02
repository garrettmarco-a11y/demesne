# Order 26: The map shows Grip and Suspicion: fill, names and marks on every province

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/map.md, M14 (layer 6), M15 to M18, and "To look at once, by a person"

## Goal
Every loaded province on the map has the colour of its Grip, its name, its Grip numbers with the tower if it is held, and its Suspicion mark. All of it follows the state after `refresh()`.

## Build
In `scripts/ui/map_view.gd`:

- **Fill by Grip.** `_fill_color` takes its colour from `MapStyle.province`, with the Grip, Suspicion, Grip needed and maximum Grip of `SimMap` and the maximum Suspicion of `SimBalance`. The view works out none of these itself.
- **Layer 6** for every loaded province, as in M16: three centred lines at the label point, the tower, and the Suspicion mark on its plate. The tower and the three marks are drawn shapes, not letters. Sizes do not change with the scale.
- **The word for Grip** is `term.grip` of `UiNames`. Give `setup` a third argument, `names: UiNames = null`. Without it, line 2 has only the numbers, so the existing calls and tests stay as they are. The word is read again at each `refresh()`.
- **What a label shows can be read by a test:** a read-only member gives, for each loaded id, the texts of its three lines, its point on the screen, and the Dictionary of `MapStyle.province` used for it. Drawing uses the same values.
- Godot's built-in font, as P20 of hub/specs/play-screen.md says. No font file and no theme.

Colours and sizes that are still missing go at the top of `map_style.gd` as named constants. What `MapStyle.province` returns does not change.

## Not in this order
- Placing the map in a scene, the hover panel and the province panel: they belong to part B of play-screen.md.
- Do not change `scenes/`, `project.godot`, `assets/`, `scripts/ui/ui_names.gd`, `map_picker.gd`, anything in `scripts/sim/`, or the `Counter` script and its test. Another order is adding keys to `names.json` and building `scripts/ui/ui_log.gd` now.

## Scope
scripts/ui/map_view.gd, scripts/ui/map_style.gd, tests/test_map_view.gd, and the files Godot makes beside them.

## Done when
- The tests now in tests/test_map_view.gd still pass.
- After `SimMap.start_game()` and `setup` with names, every label has the name from the data. Severin has the tower and "Grip 9/9", Gorj has no tower and "Grip 0/9", and every Suspicion is "0/10" with the closed eye.
- After Mehedinți's Grip is set to 6, then 7, then 10, with `refresh()` each time, its fill, text colour, tower and numbers are those of M15 and M16. Suspicion 1 and 10 change the mark to the open eye and the triangle.
- At sizes 1000 x 820 and 645 x 615 each label's point is the middle of the pixel `label_point`, placed by `MapPicker.fit`.
- The `MapView` sentence of test A1 in map.md is now whole: with `teleorman` loaded through changed data, the view has a label for it, with no change to a script.
- `setup`, `refresh` and the labels change no province's state.
- Test D7 passes: no `map*.gd` file holds a province id or name.
- Run the view once in a window with a temporary scene that is not committed, with some provinces held and with Suspicion 0, 5 and 10. Report on points 1 to 4 of "To look at once, by a person". If no window can be opened where you work, say so in the report.
- The README's import and test commands pass, and their output is in the report.
