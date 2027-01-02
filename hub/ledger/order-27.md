# Order 27: The log in plain words: UiLog and its sentences

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/play-screen.md P12, with P1 to P3 and Open questions 17 and 18; the sentences it takes from hub/specs/lord-and-actions.md section 9, hub/specs/provinces.md section 8, hub/specs/suspicion-and-hunters.md section 4 and hub/specs/events.md section 6; hub/specs/time-and-moon.md R20 for the form of entries

## Goal
The entries of any call to the engine become the lines the player reads, saying what changed and why. This is the part of part C of play-screen.md that needs no engine and no scene, so it can be built now.

## Build
- `scripts/ui/ui_log.gd`, class `UiLog`, a `RefCounted`, with the static function `lines(entries: Array, names: UiNames, map: SimMap) -> Array` exactly as in P12: runs, the order in which keys are looked for, leads, the values, the two causes put together differently (`income` and `growth`), `log.rolled`, and the adding up of a long sleep.
- In `assets/data/names.json`, every key that P12 needs: the `roll.`, `change.`, `note.`, `lead.`, `income.` and `growth.` keys, and `log.rolled`, `log.last` and `log.opening` (its text is in P5). Sentences are copied word for word from the spec P12 names. Rule numbers are written as `SimBalance` constants and display names as `{term:...}`.
- Commit the `.uid` files Godot makes for the new scripts.

A key whose text is meant to be empty is in the file with an empty text, because a missing key is a fault.

## Not in this order
- `LogText`, `LastActionLabel`, date headings, colours and scrolling, the action cards, and the line that says which choice was made. They come with the play screen.
- Keys used only by other parts: `start.`, `top.`, `province.`, `lord.`, `tip.`, `action.`, `card.`, `part.`, `hunters.`, `event.`, `sleep.`, `end.` and `reign.`.
- C10, C11 and C12 of play-screen.md play games on the engine, which other orders are building now. A later order adds C10 to C12.
- Do not change `scripts/ui/ui_names.gd`, `map_view.gd`, `map_style.gd`, anything in `scripts/sim/`, any existing test, `scenes/`, or the `Counter` script and its test.

## Scope
scripts/ui/ui_log.gd, assets/data/names.json, tests/test_ui_log.gd, and the files Godot makes beside them.

## Done when
The tests are in tests/test_ui_log.gd. The entries given to `UiLog.lines` are written out in the test in the form of R20, in the order the specs give for each outcome. The expected lines are written out too, and not built from `names.json`.

- C8: a case for every outcome in the table "The keys for each cause" and for every row of "The general keys", with the sentences C8 quotes word for word.
- C9: the example of P12 up to the event, word for word, and the lines after the event for the roll, the end of the moon and the income. The line with the title and the choice is not made by `UiLog`.
- A killing at Tether 4 that costs Tether, and one that does not: one line each, ending with the roll of the hunt and not the one for Tether.
- Hunters met awake, won, lost and lost while Wounded. The line for an event whose effects make a province held, and one that loses a province.
- A gentle hunt with Blood already full is the roll's sentence and `log.rolled`.
- A sleep: entries made in the test for 60 moons as in Example A of hub/specs/stillness.md give one line each for fading, growth and sleep, in that order, with the sums of the changes. The note for Dolj is at the end of the line for sleep, then comes "You wake.". All have the `months_passed` of the last `calendar` entry. The entries of Example B give the hunters' lines after them.
- `lines` changes neither the entries it was given nor the map, and gives `[]` for no entries.
- No line in any test has `{`, `}`, `[` or `]` in it.
- No sentence or display name is in a quoted string of `ui_log.gd`.
- tests/test_ui_names.gd passes unchanged with the new keys, so every letter of them is in the font and every constant and term they name exists.
- The README's import and test commands pass, and their output is in the report.
