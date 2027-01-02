# Order 30: Play screen part B: naming the lord, the layout, and everything that is only looked at

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/play-screen.md, part B (P4 to P9), with P1 to P3, P20 and "Testing scenes without a window"; hub/specs/map.md for the map view

## Goal
The game opens on a screen where the player names the lord. Beginning shows the map in the middle, the lord on the left, the chosen province on the right, the date and stores on top and the log area at the bottom. Hovering and clicking on the map work. There are no actions yet. The placeholder is gone.

## Build
- `scenes/main.tscn` with `scripts/ui/main_screen.gd` (`MainScreen`) and `scripts/ui/play_area.gd` (`PlayArea`), as in P4. The window settings of P4 go in `project.godot`.
- The first screen and the error screen (P5), the top line (P6), hover and choice (P7), the province panel and the hover panel (P8), and the lord's panel (P9), with their tooltips. Use the node names of the spec.
- The map is the merged `MapView` with `MapPicker`, given the names as its third argument.
- **The log area:** `LastActionLabel`, empty, and `LogText`, which at the start of a game gets the heading of the first date and `log.opening` (P5). `LogText` is a `RichTextLabel` with `bbcode_enabled` false.
- **Keys** in `assets/data/names.json` for P5 to P9: the `start.`, `top.`, `province.` and `lord.` keys, the `tip.` keys of P8 and P9, and `sleep.length`, `sleep.length.one`, `sleep.chance` and `sleep.no_chance`. Texts that P8 and P9 take from another spec are copied word for word, with rule numbers as `SimBalance` constants and display names as `{term:...}`.
- `tests/ui_helper.gd` with every call in the spec's table, because parts C to E use it too.
- **The sleep's length and chance:** another order is adding `sleep_preview()` to `SimEngine` now. Until it is merged, call `SimStillness.preview(engine)`, which returns the same Dictionary.
- **Removing the placeholder:** delete `scripts/main.gd`, `scripts/counter.gd`, `tests/test_counter.gd` and their `.uid` files. The spec leaves `Counter` to a separate order. This order does it instead, because `main.gd` is the only script that uses it.

Commit the `.uid` files Godot makes for the new scripts.

## Not in this order
- Parts C, D and E: the action cards, filling the log from entries, `WindowShade` and its windows, `SleepWindow` and `EndScreen`. Do not add empty versions of these nodes. Leave room in the two side panels for the cards.
- Any change in `scripts/sim/`. Another order is changing `engine.gd` now, so do not call `act`, `choose`, `options`, `snapshot` or `sleep_preview`.
- `scripts/ui/map_picker.gd`, `map_style.gd`, `ui_log.gd`, `provinces.json`, `events.json`, `tests/sim_strategies.gd` and `tests/test_simulation.gd`. `map_view.gd` and `ui_names.gd` may change only if something in this order cannot work without it. Name any such change in the report.
- `README.md`, which still describes the placeholder. The owner changes it.

## Scope
scenes/, scripts/ui/, scripts/main.gd and scripts/counter.gd (to delete), assets/data/names.json, project.godot, tests/ui_helper.gd, tests/test_ui_start.gd, tests/test_counter.gd (to delete), and the files Godot makes beside them.

## Done when
- tests/test_ui_start.gd covers B1 to B10 of play-screen.md, each with its number in the name of the test, using real clicks and keys through `tests/ui_helper.gd`. In B10 the marked names are checked on every visible `Label` and `Button`. `LogText` is left out of that check.
- Hovering over and choosing a province, and `refresh()`, change nothing in the lord, the provinces, the stores, the engine's log or `rng.state`.
- After a second game is begun in the same `MainScreen`, the log has only its heading and opening, and the home province is chosen.
- No script or scene holds a word to show, except the heading of the error screen (P1). No script in `scripts/ui/` holds a province id or name.
- Nothing in `scenes/`, `scripts/` or `tests/` names the class `Counter`, `counter.gd` or `scripts/main.gd` any more.
- tests/test_ui_names.gd, tests/test_ui_log.gd and tests/test_map_view.gd pass unchanged.
- The game is run once in a window. The report covers points 1 and 2 of "To look at once, by a person", for what exists so far, at the three window sizes named there. If no window can be opened where you work, say so in the report.
- The README's import and test commands pass, and their output is in the report.
