# Order 31: The three strategies and the checks of the 500-game test, without the games

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/simulation.md (sections 1 to 4, 7, 8 and 11)

## Goal
The gentle, cruel and random strategies choose exactly as written. The facts they are given, the checks made after every step, the error listener and the printed line all exist and are tested. Another order is building `act` and `choose` now, so no game is played here. A later order adds the loop.

## Build
- `tests/sim_strategies.gd`: the three strategies of sections 3 and 4. Each answers the two questions of section 2, which action and which choice, and changes nothing.
- `tests/test_simulation.gd`, with these parts as functions that the later loop can call:
  - the one function that reads the engine's state and makes the facts of section 2;
  - the check of section 7, which takes the facts and whatever else it needs from the engine, and returns `""` or a message naming the value and its limit. Its limits are typed as numbers and not read from `SimBalance`; defence is read from the province data;
  - the `Logger` of section 7, which notices script errors and `push_error` but not warnings;
  - the function that makes the line of section 8 from the four counts.

**What can be used now.** `SimEngine` has `new_game`, its fields, `lord`, `map` and `events`. It does not have `options`, `act` or `choose` yet, so:

- take the options from `SimActions.options(engine)`, which is what `engine.options()` will return;
- where section 11 says that `act` must accept the answer, check that `SimActions.refusal(engine, action, args)` is `""`;
- for hunters waiting (P17), set `pending` to `"hunters"` and `pending_info` to the form of time-and-moon.md R19, with the choices from `SimHunters.choices(engine)`.

Commit the `.uid` files Godot makes for the new scripts.

## Not in this order
- Playing games: sections 5, 6, 9 and 10, the three `test_*_500_games` methods, `test_same_seeds_same_games`, and F2. Do not add empty versions of them and print no `SIMULATION` line.
- Do not change anything in `scripts/`, `scenes/`, `assets/` or `project.godot`, nor `tests/run_tests.gd`, `tests/sim_helper.gd` or any existing test.

## Scope
tests/sim_strategies.gd, tests/test_simulation.gd, and the files Godot makes beside them.

## Done when
- P1 to P20 of section 11 are tested in tests/test_simulation.gd, each with its number in the name or the message of the test, with the three replacements above.
- F1: good facts give `""`. For every limit of section 7, a copy with one value just outside it gives a message naming that value, at both ends where there are two. So does a copy with the home province not held.
- F3: the three lines, character for character.
- F4: one error noticed and the warning not, and nothing is noticed after the `Logger` is removed. The one error this prints in the output is expected; say so in the report.
- Gentle and cruel draw nothing: the `state` of their generator is the same before and after every question in P1 to P18. Random draws exactly once for each question, also when there is only one option.
- Asking a strategy changes neither the facts, the options nor the engine.
- No strategy names a province, and `tests/sim_strategies.gd` does not use the engine.
- The README's import and test commands pass, and their output is in the report.
