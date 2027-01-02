# Order 23: The eleven actions: options, reasons, chances and results in SimActions

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/lord-and-actions.md (sections 3 to 9); hub/specs/provinces.md (sections 4, 5 and 8); hub/specs/suspicion-and-hunters.md S9 to S11; hub/specs/stillness.md S1; hub/specs/time-and-moon.md R18, R20 and R21

## Goal
Every action of the game can be listed with its chance, parts and reason, refused for the right reason, and carried out, all tested without the real engine. The engine is being built by another order now; a later order joins the two.

## Build
`scripts/sim/actions.gd`, class `SimActions`, a `RefCounted` with static functions and no state. Having a file of its own is intended, although the specs name `engine.gd` and `map.gd` as the home of these rules. Numbers come from `SimBalance`, and every chance goes through `SimLord.work_out_chance`.

**The engine** is passed in as the first argument, without a type, and is never stored. Use only these members of it, which the other order builds under the same names:

| Member | Meaning |
|---|---|
| `lord: SimLord`, `map: SimMap`, `rng` | The lord, the provinces, the generator |
| `iron`, `food`, `fortification`, `phase`, `pending`, `ending`, `reign` | As in time-and-moon.md R1, R2 and R16 |
| `roll(chance: int, why: String, province: String = "") -> bool` | Draws once, adds the roll entry, returns whether it succeeded |
| `change_store(what: String, amount: int, why: String, province: String = "") -> int` | Changes `"iron"`, `"food"` or `"fortification"` within its limits, logs the real change, returns it |

`lord.log_entry` and `map.log_entry` already lead to the engine's log.

**Functions.** Use these names, because the engine will call them:

| Call | Does |
|---|---|
| `options(engine) -> Array[Dictionary]` | R18: one option for every action and every value of its keys, in the order of R18. `[]` while `phase` is `"none"`. Changes and draws nothing |
| `refusal(engine, action_id: String, args: Dictionary) -> String` | `""` if the action can be done now. Otherwise the first reason in the `act` rows of R21, from `not_started` down to the action's own reason. `options` uses the same code for availability |
| `resolve(engine, action_id: String, args: Dictionary) -> bool` | Carries out an action that `refusal` allows: costs, roll, changes, in the order of the specs. Returns whether its roll succeeded, or true if it has none. The roll for Tether after a kill is not counted |
| `bind_chance(way: String, attribute: int, defence: int, tether: int) -> Dictionary` | provinces.md section 4, for `bind_fear`, `bind_bargain` and `bind_awe`. Needs no engine |

- Study, meditation, the hunt's chance and the Tether cost of a kill are already in `SimLord`; call them.
- A successful hunt adds 1 to `reign.fed_gently` or `reign.killed`.
- `wait` and `stillness` change nothing in `resolve`. Lowering `actions_left`, logging that, and starting the sleep are the engine's work. So is remembering the province of the last kill.

Commit the `.uid` files Godot makes for the new scripts.

## Not in this order
- `SimEngine`, events, hunters, rumour and the sleep. Do not create `engine.gd`, `hunters.gd` or `stillness.gd` in `scripts/sim/`; other orders are making them now.
- Do not change `lord.gd`, `map.gd`, `events.gd`, `balance.gd`, `tests/sim_helper.gd`, any existing test, `scenes/`, or the `Counter` script and its test.

## Scope
scripts/sim/actions.gd, tests/test_actions.gd, and the files Godot makes beside them. The test has its own small stand-in for the engine, as an inner class with exactly the members above and a log, and uses the real `SimLord`, `SimMap` and province data.

## Done when
- tests/test_actions.gd covers the tests below through `options`, `refusal` and `resolve`. Where a test speaks of actions left or the `actions_left` entry, leave that part out.
  - lord-and-actions.md section 11: 5, 6, 8, 9, 12 to 24, 26, 29 to 31, 37 (without step 1 of the moon end) and 38.
  - provinces.md section 11: T7 to T16, and T24 to T30.
  - suspicion-and-hunters.md section 8: H31, H32, H34, H35, H36, H38, H39, and the reasons of H40.
- `options` gives 49 entries in the order of R18. For every one of them, in at least five different states, `refusal` gives exactly the option's `reason`.
- Every reason id in the specs for an action is caused at least once, and a missing or unknown province, attribute or `pay` gives `bad_args` ahead of the action's own reasons.
- For each outcome of each action the log entries are compared whole and in order, and the number of draws is checked through the state of the generator.
- A province added with data alone (`teleorman` with `stage_1` true, as in test A1 of map.md) gets its eight options with no change to a script.
- No quoted string in `actions.gd` holds a province name or the display name of Tether.
- The README's import and test commands pass, and their output is in the report.
