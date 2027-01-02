# Order 33: Play screen part C: the action cards and the log

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/play-screen.md, part C (P10 to P12), with P1 to P3, P7, the table "Every control" and "Testing scenes without a window"

## Goal
The player can act. Every action is always on the screen with its chance, its parts and its effect or the reason it cannot be used. One press does it, and the log says in plain words what changed and why.

## Build
- `scripts/ui/action_card.gd` (`ActionCard`) and the eleven cards with their 14 buttons in the two side panels, in the order and with the node names of P10. They go below the labels that are there now, inside the same scrolling lists.
- **Filling the cards** as in the tables of P10. `engine.options()` is called once for each refresh, and every chance, part, state and reason comes from it. The interface works out nothing. Choosing another province on the map fills the cards on the right again.
- **A press** is one call to `engine.act`, with the `action` and `args` of the option the button shows. Then the log gets the lines of the call's `entries` and everything is refreshed once (P11). If `ok` is false, the reason goes in `LastActionLabel`.
- **The log** (P12): `LogText` is filled from `UiLog.lines`, which is merged and tested. Add the date headings, the bright lines of the latest call and the dim older ones, the scrolling to the end, and `LastActionLabel` with `log.last`. `bbcode_enabled` stays false, so colours are set with the calls of `RichTextLabel`. The heading and opening that a new game writes now stay as they are, and the first line of June 986 does not get a second heading.
- **Keys** in `assets/data/names.json`: the `action.` and `card.` keys, `tip.hunt_kill` and `part.low_tether`, word for word from P10. The `reason.` keys are there already. Add one only if an action's reason from the specs has no text.
- `play_area.gd` calls `SimStillness.preview(engine)` now. Use `engine.sleep_preview()` instead, which is merged.
- Keep what happens after a call in one function of `MainScreen`, in the order of P11, because part D puts the windows in there.

Commit the `.uid` files Godot makes for the new scripts.

## Not in this order
- Parts D and E: `WindowShade`, `ChoiceWindow`, `ResultWindow`, `SleepWindow`, `EndScreen`, starting over, and the `event.`, `hunters.`, `window.`, `end.` and `reign.` keys. Do not add empty versions of them. Until they exist a game can stop at an event or at hunters: the cards are then disabled with their reason. A sleep and an ending are only seen in the log, the numbers and the cards. That is expected.
- Any change in `scripts/sim/`, `provinces.json`, `events.json`, `map_picker.gd`, `map_style.gd` or `map_view.gd`. Other orders are working on `scripts/sim/` and on `tests/test_simulation.gd`, `tests/test_events_play.gd` and `tests/test_rules_play.gd` now.
- `ui_log.gd` and `ui_names.gd` change only if a case below shows a fault in them. Make the smallest fix, add a test for it, and name it in the report.
- `README.md` and anything in `hub/`.

## Scope
scenes/, scripts/ui/, assets/data/names.json, tests/test_ui_actions.gd, tests/test_ui_log.gd (only to add cases), tests/ui_helper.gd (only to add calls), and the files Godot makes beside them.

## Done when
- tests/test_ui_actions.gd covers C1 to C7 and C10 to C12 of play-screen.md, each with its number in the name of the test, with real clicks through `tests/ui_helper.gd`. C8 and C9 are in tests/test_ui_log.gd already and still pass.
- A test shows the gentle hunt's card at the start of a game: the button reads "Hunt gently: 65%" and the parts read "Base 40, Body 5 +25".
- A test plays the first three actions of the example in P12 by clicks with fixed rolls, with every event marked as having happened. The log has the heading, the opening and the lines of P12 for those actions, word for word, with one heading for June 986.
- With an event pending, and again with the game over, all 14 buttons are visible and disabled, each card gives its reason as a sentence, and a click changes nothing.
- Beginning a second game in the same `MainScreen` leaves no line of the first one in the log, and `LastActionLabel` is empty.
- A lord called `[b]x[/b]` and one called `{blood}` are still shown as typed.
- tests/test_ui_start.gd, tests/test_ui_names.gd and tests/test_map_view.gd pass unchanged, so B8 (nothing outside the canvas) and B10 (no word outside the data) hold with the cards in place.
- No script in `scripts/ui/` holds a province id or name, or a sentence to show, except the heading of the error screen.
- The game is run once in a window. The report covers points 1 and 2 of "To look at once, by a person" at the three window sizes named there, with all cards showing reasons. If no window can be opened where you work, say so in the report.
- The README's import and test commands pass, and their output is in the report.
