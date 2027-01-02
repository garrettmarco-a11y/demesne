# Order 18: The provinces' rules: Grip, held, reach, income, growth and Suspicion in SimMap

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/provinces.md (sections 1 to 3, 6, 7 and the entries of section 8); hub/specs/suspicion-and-hunters.md S1 to S3 and the choice of the sender in S4; hub/specs/events.md E10 for `weakest_held`; hub/specs/time-and-moon.md R20 for the form of log entries

## Goal
Everything that concerns only the provinces works and is tested without an engine: what is held and within reach, every change to Grip, people and Suspicion with its limits, what the provinces pay, yearly growth, and fading. The engine comes in a later order and will call these functions.

## Build
Add to `scripts/sim/map.gd`, class `SimMap`. Loading and its checks stay as they are. Every number comes from `SimBalance`, and yields and defences from the data.

**The log.** The log belongs to the engine, which does not exist yet. So `SimMap` has `var log_entry: Callable`. Each time R20 asks for an entry, it is called with one Dictionary in the form of R20 **without** the key `months_passed`, which the engine will add. If the Callable is not valid, nothing is logged and the rule works the same. Another order gives `SimLord` the same member, so keep this name and form.

**Functions.** Use these names, because later orders call them:

| Call | Does |
|---|---|
| `start_game()` | Starting people, Grip and Suspicion of every loaded province. Logs nothing. After loading alone the three stay 0, as now |
| `home_id() -> String` | The province with `home` true |
| `grip_needed(id: String) -> int`, `grip_max(id: String) -> int` | provinces.md section 2 |
| `is_held(id: String) -> bool` | Worked out from Grip each time, never stored |
| `held_ids() -> Array[String]` | In list order |
| `in_reach(id: String) -> bool` | Section 3. False for an id that is not loaded |
| `change_grip(id, amount, why) -> int` | Applies the limits, logs, adds the note `province_gained` or `province_lost` straight after the change, and returns the real change |
| `change_people(id, amount, why) -> int` | The same for people, from 1 to 1,000,000,000 |
| `change_suspicion(id, amount, why) -> int` | The same for Suspicion, S1 |
| `income() -> Array[Dictionary]` | One `{"province": id, "iron": int, "food": int}` for each held province that pays something, in list order. Changes and logs nothing: Iron and Food belong to the engine, which will add and log them |
| `grow()` | One yearly growth of every loaded province, with `why` `growth` |
| `fade()` | S2 once for every loaded province, with `why` `fading` |
| `rumour_chance() -> int` | S3, parts 1 and 2, from the number held now. The rolls belong to the engine order |
| `most_suspected() -> String` | The province with the highest Suspicion, the first in list order if several are equal. Whether it is at 10 is for the caller |
| `weakest_held() -> String` | The target `weakest_held` of events.md E10, or `""` |

Nothing in this order draws a random number. When to grow and fade is the engine's business.

## Not in this order
- Binding, its chances and its reasons (provinces.md sections 4 and 5). They need the shared chance function that another order is building in `scripts/sim/lord.gd` now.
- Rumour rolls, hunters, bounty and fortify.
- Do not change `balance.gd`, `events.gd`, anything in `scripts/ui/`, `tests/run_tests.gd`, `tests/test_map_data.gd`, `tests/test_map_picker.gd`, `scenes/`, or the `Counter` script and its test. Do not create `scripts/sim/lord.gd` or `tests/sim_helper.gd`; another order is making them.

## Scope
scripts/sim/map.gd, tests/test_provinces.gd, and the files Godot makes beside them.

## Done when
- tests/test_provinces.gd covers these tests of provinces.md section 11, calling `SimMap` directly: T1 to T6, T18, T20, T22, T31, the province part of T23, and T17 and T32 through what `income()` returns. Leave out whatever needs Iron, Food, an engine or a roll.
- It covers H1, H2 and H3 of suspicion-and-hunters.md through `change_suspicion`, without the sentence about `pending`, and H7 through `rumour_chance()`.
- Fading: Dolj 4, Gorj 1 and Severin 0 become 3, 0 and 0, with two `fading` entries, Dolj then Gorj.
- `most_suspected()`: for each of the 15 pairs of provinces both at 10, the answer is the one that comes first in the data file, as the test reads it.
- `weakest_held()`: both cases of V21 in events.md, the example in E10 (Dolj 7 and Mehedinți 8 gives Mehedinți), and `""` when only home is held.
- The entries of every change are compared whole, and the notes `province_gained` and `province_lost` have the same `why` and `province` as the change before them. No entry has `change` 0.
- With no `log_entry` set, every function gives the same state as with one.
- A province added with data alone, `teleorman` with `stage_1` true as in test A1 of map.md, is counted by held, reach, income and growth with no change to a script.
- The existing tests in tests/test_map_data.gd and tests/test_map_picker.gd pass unchanged.
- The README's import and test commands pass, and their output is in the report.
