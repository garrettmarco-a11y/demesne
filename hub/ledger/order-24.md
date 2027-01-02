# Order 24: Hunters, rumour and the sleep: SimHunters and SimStillness

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/suspicion-and-hunters.md (S3 to S8 and section 4); hub/specs/stillness.md (S3 to S13); hub/specs/time-and-moon.md R11, R16, R19 and R20

## Goal
Rumour is rolled, hunters are sent, answered and resolved, and a whole sleep passes moon by moon with discovery and waking, all tested without the real engine. The engine is being built by another order now; a later order joins them.

## Build
Two classes, both `RefCounted` with static functions and no state. Having files of their own is intended, although the specs name `engine.gd`. Numbers come from `SimBalance`, and the lord's chance goes through `SimLord.work_out_chance`.

**The engine** is passed in without a type and is never stored. Use only these members of it, which the other order builds under the same names:

| Member | Meaning |
|---|---|
| `lord: SimLord`, `map: SimMap`, `rng` | The lord, the provinces, the generator |
| `fortification`, `months_passed`, `phase`, `reign`, `last_sleep`, `log` | As in time-and-moon.md R1, R2 and R16 |
| `roll(chance: int, why: String, province: String = "") -> bool` | Draws once, adds the roll entry, returns whether it succeeded |
| `note(what: String, province: String, why: String)` | Adds a note entry |
| `move_calendar(asleep: bool)` | Moves the calendar one month, counts `reign.moons_asleep` when asleep, then fades and grows if due |

`lord.log_entry` and `map.log_entry` already lead to the engine's log.

**`scripts/sim/hunters.gd`, class `SimHunters`**

| Call | Does |
|---|---|
| `rumour(engine)` | Step 3: S3. The count of held provinces is taken once, before any roll |
| `sender(engine) -> String` | S4: the province that will send hunters, or `""` if none is at `HUNTERS_COME_AT` |
| `chance(attribute_name: String, attribute: int, fortification: int, wounded: bool) -> Dictionary` | S6. The parts are labelled `Base`, the attribute with its value (`Body 5`), `Fortification`, and `Wounded` only if wounded |
| `choices(engine) -> Array` | The three answers in the form of R19: Body, Mind, Soul, always available |
| `resolve(engine, province: String, chance: int) -> bool` | S7 and S8, the one rule for awake and asleep. Returns whether the lord won |

**`scripts/sim/stillness.gd`, class `SimStillness`**

| Call | Does |
|---|---|
| `length(tether: int) -> int` | S3 |
| `preview(engine) -> Dictionary` | S12. `{}` while `phase` is `"none"` |
| `sleep(engine, cause: String)` | One whole sleep, `cause` being `"chosen"` or `"forced"`: from the note `sleep_began` to waking (S9) or destruction. Fills `last_sleep` (S11), and `reign.sleeps` and `reign.longest_sleep` (R16) |

Deciding that a sleep begins, Tether 0, `sleep_chosen`, `phase`, and what follows waking (R12) belong to the engine. So do the note `hunters_came` and the stop for hunters met **awake**. Asleep, `sleep` adds that note itself.

Commit the `.uid` files Godot makes for the new scripts.

## Not in this order
- `SimEngine`, the actions and the events. Do not create `engine.gd` or `actions.gd` in `scripts/sim/`; other orders are making them now.
- Do not change `lord.gd`, `map.gd`, `events.gd`, `balance.gd`, `tests/sim_helper.gd`, any existing test, `scenes/`, or the `Counter` script and its test.

## Scope
scripts/sim/hunters.gd, scripts/sim/stillness.gd, tests/test_suspicion.gd, tests/test_stillness.gd, and the files Godot makes beside them. Each test file has its own small stand-in for the engine, as an inner class with exactly the members above, and uses the real `SimLord`, `SimMap` and province data.

## Done when
- tests/test_suspicion.gd covers these tests of suspicion-and-hunters.md section 8, calling the functions directly and leaving out waits, `pending` and endings: H7 to H10 (the rolls), H13 (through `sender`), H18 to H24, H26 to H29 (the results of a win or a loss), and the hunters' and rumour's rows of section 4 for H41. `sender` gives `""` with the highest at 9.
- tests/test_stillness.gd starts each case in the state **at the moment the sleep begins**, since the waking moon before it belongs to the engine. It covers, from stillness.md section 10:
  - 7, 15 to 25, 28, and 30 (Blood 1 when the sleep begins, 0 after waking);
  - 26 and 27 without the event;
  - 31 to 34;
  - Examples A and B with every number in them (tests 10, 11 and 20).
- For a sleep of 600 moons started at `months_passed` 1, people are 1,054 everywhere.
- For every case the number of draws is checked through the state of the generator. Example A makes none and Example B three.
- Found while Wounded and losing: destroyed, no note `woke`, no waking changes, `last_sleep.survived` false, `longest_sleep` counted.
- Starting from `last_sleep.before` and adding the entries between `log_from` and `log_to` gives `last_sleep.after`. Changing a value inside `last_sleep` changes neither the lord nor a province.
- `preview` changes and draws nothing.
- The entries have the order and the `why` of S13 and of section 4, compared whole for Example B and for one win and one loss awake.
- No province name and no display name of Tether, Nemișcarea or Ataraxia is in a quoted string of the two scripts.
- The README's import and test commands pass, and their output is in the report, with the time a sleep of 600 moons takes.
