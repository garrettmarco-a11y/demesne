# Order 17: The lord's rules: SimLord, chances, study, meditation, hunger and wounds

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/lord-and-actions.md (sections 2, 3 "Working out a chance" and "Making a roll", 5 to 10); hub/specs/suspicion-and-hunters.md S8; hub/specs/stillness.md S9; hub/specs/time-and-moon.md R20 for the form of log entries

## Goal
Everything that concerns only the lord works and is tested without an engine: the numbers and their limits, the shared chance function, study, meditation, the Tether cost of a kill, hunger at the end of a moon, wounds and waking. The engine comes in a later order and will call these functions.

## Build
`scripts/sim/lord.gd`, class `SimLord`, a `RefCounted`. Every number comes from `SimBalance`.

**State:** `body`, `mind`, `soul`, `blood`, `tether`, `wounded`, `starving_moons`, `destroyed`. All can be read and can be set by tests.

**The log.** The log belongs to the engine, which does not exist yet. So `SimLord` has `var log_entry: Callable`. Each time R20 asks for an entry, it is called with one Dictionary in the form of R20 **without** the key `months_passed`, which the engine will add. If the Callable is not valid, nothing is logged and the rule works the same. Another order gives `SimMap` the same member, so keep this name and form.

**Functions.** Use these names, because later orders call them:

| Call | Does |
|---|---|
| `start_game()` | Sets the starting values; `wounded` and `destroyed` false. Logs nothing |
| `change(what: String, amount: int, why: String) -> int` | The one function that changes `body`, `mind`, `soul`, `blood` or `tether`. Applies the limits, logs the real change unless it is 0, and returns it |
| `blood_state() -> String` | `"starving"`, `"hungry"` or `"satiated"`: ids. The display words are the interface's |
| `static work_out_chance(parts: Array, cap: int = SimBalance.CHANCE_MAX) -> Dictionary` | The shared function of section 3. Returns `{"chance": int, "parts": Array}` with the limit's own part added when it changes something. Does not change the array it was given |
| `hunt_chance()`, `study_chance()`, `meditate_chance()` | Each returns the Dictionary of `work_out_chance` |
| `study(attribute: String, rng: RandomNumberGenerator) -> bool` | The roll and its result |
| `meditate(rng: RandomNumberGenerator) -> bool` | The roll and its result |
| `pay_for_kill(rng: RandomNumberGenerator)` | The Tether cost of killing (section 5), with its draw only at Tether 1 to 4 |
| `end_moon_hunger(rng: RandomNumberGenerator)` | Step 1 of the end of a waking moon (section 8) |
| `wound(why: String)` | S8 of suspicion-and-hunters.md, including `destroyed` |
| `wake(undisturbed: bool)` | The three numbered parts of S9 of stillness.md, with `why` `waking`. The note `woke` is the engine's |

`study` and `meditate` expect the caller to have checked that the action is available.

The label of an attribute's part is its name and value, such as `Body 5`. `Body`, `Mind` and `Soul` may be written in the code, as the spec gives them. The display name of Tether may not.

**A test helper,** `tests/sim_helper.gd`. Its name does not start with `test_`, so it is not run as a test. It has `rng_for(wanted)` as described in time-and-moon.md under "Fixing chance", and a function that tells whether exactly `k` draws were made since a given seed, as under "Counting draws". Later orders will use it.

Commit the `.uid` files Godot makes for the new scripts.

## Not in this order
- `options()`, `act`, availability, reasons, `actions_left`, and the parts of a hunt that change a province. They belong to the engine order.
- Binding and hunters' chances. They will use `work_out_chance`.
- `scripts/sim/map.gd`: another order is changing it now. Do not change it, `balance.gd`, `events.gd`, `tests/run_tests.gd`, `scenes/`, or the `Counter` script and its test.

## Scope
scripts/sim/lord.gd, tests/test_lord.gd, tests/sim_helper.gd, and the files Godot makes beside them.

## Done when
- tests/test_lord.gd covers these tests of lord-and-actions.md section 11, calling `SimLord` directly and leaving out whatever needs provinces, options or actions left: 1 to 4, 6 (for the three chances here), 7, 9 to 11, 25, 27, 28, and 32 to 35.
- Killing: `pay_for_kill` at Tether 7 and at 5 costs 1 with no draw. At Tether 4 a roll of exactly 25 costs 1 and exactly 26 costs nothing. The same two rolls at Tether 1 give 0 and 1. At Tether 0 nothing is drawn.
- Each of these has its number of draws checked through the state of the generator.
- Wounds: the first `wound` sets `wounded` and logs it as 0 to 1. The second sets `destroyed`, leaves `wounded` true and logs `destroyed`.
- Waking: Blood 4 becomes 3 and Blood 0 stays 0 with no Blood entry; `starving_moons` becomes 0; the wound closes only when `undisturbed` is true.
- For study, meditation, the kill cost and hunger, the entries equal those in lord-and-actions.md section 9 in order, `actions_left` excepted: kind, `what` or `success`, `province`, `why`, and the numbers. No entry has `change` 0.
- With no `log_entry` set, every function gives the same state as with one.
- No quoted string in `lord.gd` contains the display name "Tether" or a province name.
- The README's import and test commands pass, and their output is in the report.
