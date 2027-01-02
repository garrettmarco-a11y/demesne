# Order 25: Playing events: what is due, choices, costs, checks and effects in SimEvents

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/events.md (sections 1 to 3, E14, E16 and section 6); hub/specs/time-and-moon.md R19 and R20

## Goal
`SimEvents` can say which event is due, open it, offer its choices with costs and chances, and carry out every one of the 41 outcomes, all tested without the real engine. The engine is being built by another order now; a later order joins the two.

## Build
Add to `scripts/sim/events.gd`. Loading and its checks stay as they are. Numbers come from `SimBalance`, and the chance goes through `SimLord.work_out_chance`.

**The engine** is passed in without a type and is never stored. Use only these members of it, which the other order builds under the same names:

| Member | Meaning |
|---|---|
| `lord: SimLord`, `map: SimMap`, `rng` | The lord, the provinces, the generator |
| `iron`, `food`, `reign`, `pending_info` | As in time-and-moon.md R1, R2, R16 and R19 |
| `date() -> Dictionary` | `{"year": int, "month": int}` of the present moon |
| `roll(chance: int, why: String, province: String = "") -> bool` | Draws once, adds the roll entry, returns whether it succeeded |
| `note(what: String, province: String, why: String)` | Adds a note entry |
| `change_store(what: String, amount: int, why: String, province: String = "") -> int` | Changes `"iron"` or `"food"` within its limits, logs the real change, returns it |

`lord.log_entry` and `map.log_entry` already lead to the engine's log.

**State and calls**

- The fields `happened` and `last_kill_province` of E4, and `start_game()`, which empties both. The loaded data stays. The engine will call it in `new_game` and will set `last_kill_province` after a kill.
- `next_due(engine, place)`, `open(engine, id)`, `choices(engine, id)` and `resolve(engine, index)`, as in E14. `open` returns the Dictionary for `pending_info` (R19) and does not set it. `resolve` reads the event and "that province" from `engine.pending_info`, expects an available choice, and does parts 1 to 4 of E7.
- A function a test can call that gives the provinces a target stands for (E10). `SimMap` already has `home_id`, `most_suspected`, `held_ids` and `weakest_held`; use them.

Recording the choice in `reign.events`, refusing a bad index or an unavailable choice, clearing `pending`, checking endings and asking again are the engine's work.

## Not in this order
- `SimEngine`, the actions, hunters and the sleep. Do not create `engine.gd`, `actions.gd`, `hunters.gd` or `stillness.gd` in `scripts/sim/`; other orders are making them now.
- Do not change `assets/data/events.json`, `lord.gd`, `map.gd`, `balance.gd`, `tests/test_events_data.gd`, `tests/sim_helper.gd`, `scenes/`, or the `Counter` script and its test.

## Scope
scripts/sim/events.gd, tests/test_events.gd, and the files Godot makes beside them. The test has its own small stand-in for the engine, as an inner class with exactly the members above and a log, and uses the real `SimLord`, `SimMap` and data.

## Done when
- **All 41 outcomes** of "Every choice of every event" in events.md section 9 are tested in tests/test_events.gd. Make each event due by setting the state its condition reads, check it with `next_due` at the right place, `open` it, then follow parts 3 to 5 there, without `reign.events`. The expected entries are written out in the test from E16 and not read from `events.json`. They include the note `province_lost` when "Answer it" fails.
- Places (E3): every event is due at each place its `checked` value names and at no other, for the four places and the ten events.
- Conditions (E8): each type is tested at its limit and one short of it. The date is due only in August 986.
- These cases of section 9 are covered by calling the functions directly, leaving out waits, endings and refusals: V2, V11 to V16, V20, V21, V22, and the order of V3 (the priest before the steward, and the steward after the priest is answered).
- The two cases of "One kill, two events" in section 7: `mirror_night` is due after the failed burial and no longer due after the successful one, and is then not in `happened`.
- The entries of V19: `grip` -1, the note `province_lost`, `people` -15, all for `dolj`.
- A `wound` on a Wounded lord sets `destroyed`, and the effects after it in a made-up event are still applied.
- The test event `test_granary`, added to a parsed copy of the data, works as the spec says, with no change to a script.
- `next_due` and `choices` change and draw nothing. A choice with a check makes exactly one draw, and one without makes none.
- tests/test_events_data.gd passes unchanged, V30 included: no event id, title or text is in `scripts/sim/`.
- The README's import and test commands pass, and their output is in the report.
