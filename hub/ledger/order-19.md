# Order 19: Words and font: names.json, UiNames, and a test runner that can test scenes

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/play-screen.md, Part A (P1 to P3), P20, and "The runner (part A)" under Tests

## Goal
Every fixed word of the game comes from one data file, filled in by one class. A test proves that every letter the game shows is in its font, including ș and ț with a comma below. The test runner can run tests that wait for a frame, which the screen tests of later orders need.

## Build
- `assets/data/names.json` with all the keys of P2, and every `reason.` key in the table of P3, `reason.no_province` included. The sentences are copied word for word from the specs that table names. Rule numbers in them are written as `SimBalance` constants and display names as `{term:...}`, as P1 and P3 say. The values a reason may use are those at the end of P3.
- `scripts/ui/ui_names.gd`, class `UiNames`, a `RefCounted`: the calls of P1, the placeholders, the `.one` texts, the gloss of P2 that can be switched on and off and is on at first, and `date(months_passed)`.
- `tests/run_tests.gd`: the two changes described under "The runner (part A)", and no others.
- Commit the `.uid` files Godot makes for the new scripts.

The spec says that part A needs `SimEngine`. Only one half of test A7 does, and it is left out here (see below), so this order can be built now.

## Not in this order
- Keys used only by later parts: `start.`, `top.`, `province.`, `lord.`, `tip.`, `action.`, `card.`, `part.`, `roll.`, `change.`, `note.`, `lead.`, `hunters.`, `event.`, `sleep.`, `end.`, `reign.` and the like. Each part adds its own.
- `tests/ui_helper.gd`, which needs the main scene of part B.
- The comparison with `engine.date()` in A7. The engine order or a later one adds it.
- No font file, no theme, no scene. Do not change `project.godot`, `scenes/`, anything in `scripts/sim/`, any existing test, or the `Counter` script and its test. Other orders are working on `scripts/sim/lord.gd`, `scripts/sim/map.gd` and `scripts/ui/map_view.gd` now.

## Scope
assets/data/names.json, scripts/ui/ui_names.gd, tests/run_tests.gd, tests/test_ui_names.gd, and the files Godot makes beside them.

## Done when
- Tests A1 to A6 and A8 of hub/specs/play-screen.md exist in tests/test_ui_names.gd and pass.
- A7: `date` gives the table of R3 in hub/specs/time-and-moon.md for 0, 1, 2, 6, 7, 12 and 605. For every number from 0 to 1,300 it equals a date the test finds by stepping one month at a time from June 986.
- A1 uses the font with `allow_system_fallback` false, and its message names the character, its code and where it is from.
- A test has the list of reason keys from P3 written out, and fails naming the key if one is missing. With sample values for every placeholder, no reason comes out with a brace or a square bracket in it.
- Terms are checked against P2 written out in the test, with ț and ș as U+021B and U+0219.
- A lord's name of `{blood}` or `{term:iron}` given as a value is shown as typed.
- A test that waits for one frame with `await` passes under the new runner. The report shows that such a test returning a message is counted as failed and gives exit code 1; try this with a temporary test and do not commit it.
- Every test that existed before is still found and has the same result. The report gives the number of tests before and after.
- The README's import and test commands pass, and their output is in the report.
