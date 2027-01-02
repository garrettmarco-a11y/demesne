# Order 22: SimEngine's ground: state, calendar, stores, log, endings and the closing account

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/time-and-moon.md (R1 to R5, R13 to R17, R20, R22, R24, and the `new_game` rows of R21); hub/specs/provinces.md section 6 for income

## Goal
The engine class exists with its whole state, and everything in it that needs no action, event, hunter or sleep works and is tested. Three other orders are building those parts now, in files of their own, against the members listed here. A later order joins them.

## Build
`scripts/sim/engine.gd`, class `SimEngine`, a `RefCounted`. Numbers come from `SimBalance`.

**Fields:** `lord: SimLord`, `map: SimMap`, `events: SimEvents`, `rng`, `iron`, `food`, `fortification`, `months_passed`, `waking_moons_ended`, `actions_left`, and every field of R2. All can be read, and set by tests. The real event and province files are loaded once, when the engine is created. Before the first `new_game`, `phase` is `"none"`.

**Functions.** Use these names, because the other orders call them:

| Call | Does |
|---|---|
| `new_game(rng, lord_name) -> Dictionary` | R1, R2, R16, R18. Refused with `no_rng` or `bad_event_data` (`events.errors` not empty), keeping the game in progress. Logs and draws nothing |
| `date() -> Dictionary` | R3 |
| `account() -> Dictionary` | R17 |
| `add_entry(entry: Dictionary)` | Adds the key `months_passed` and puts the entry at the end of `log`. It is the `log_entry` of `lord` and of `map` |
| `note(what: String, province: String, why: String)` | Adds a note entry (R20) |
| `roll(chance: int, why: String, province: String = "") -> bool` | One `rng.randi_range(1, SimBalance.ROLL_MAX)`, its roll entry, and whether it is equal to or below the chance |
| `change_store(what: String, amount: int, why: String, province: String = "") -> int` | The one way `"iron"`, `"food"` and `"fortification"` change. Never below 0; fortification at most `FORTIFICATION_MAX`. Logs the real change unless it is 0, and returns it |
| `move_calendar(asleep: bool)` | The calendar part of step 5, and part a of a moon asleep: `months_passed` +1 with `why` `calendar`; awake, `waking_moons_ended` +1, logged after it with the same `why`; asleep, `reign.moons_asleep` +1, not logged. Then `map.fade()` and `map.grow()` when due (R4). It does not look for a sender of hunters |
| `pay_income()` | Step 2: adds what `map.income()` gives through `change_store`, Iron before Food, with `why` `income` and the province that pays |
| `note_held()` | Brings `reign.most_held` and `reign.provinces_taken` up to date (R16) |
| `ending_now(with_time: bool) -> String` | The ending that is true now, by the order of R13, or `""`. `ending_time` only if `with_time` |
| `finish(ending_id: String)` | R15, and the note `game_over` with the ending id as `why` |

The engine is a `RefCounted` that hands `lord` and `map` a Callable to itself. It must still be freed when its last reference goes, so use a plain method and not a lambda that captures it.

Commit the `.uid` files Godot makes for the new scripts.

## Not in this order
- `options`, `act`, `choose`, `sleep_preview`, `snapshot`, the order of the moon's steps, stopping and resuming, and waking. Do not add empty versions of them.
- `happened` and `last_kill_province` of `SimEvents`: another order is adding them to `events.gd` now, and the joining order will empty them in `new_game`. Do not name them.
- Problems in the province data: `MapPicker` and the main screen deal with those. Add no reason for them.
- Do not change `lord.gd`, `map.gd`, `events.gd`, `balance.gd`, any existing test, `scenes/`, or the `Counter` script and its test. Do not create `actions.gd`, `hunters.gd` or `stillness.gd` in `scripts/sim/`.

## Scope
scripts/sim/engine.gd, tests/test_engine.gd, and the files Godot makes beside them.

## Done when
- tests/test_engine.gd covers T1 (every value of R1, R2 and R16, without the events' own record), T2 and T30 of time-and-moon.md section 10.
- Calendar, through `move_calendar`: nothing fades or grows when `months_passed` reaches 1 or 2; Suspicion fades at 3; at 12 fading comes before growth in the log. Awake and asleep each move the right counter, and `months_passed = waking_moons_ended + reign.moons_asleep` holds after a mix of 30 calls. Each entry has the `months_passed` after the change.
- Income, through `pay_income`: the income part of T17 and T32 of provinces.md, entries compared whole, and no draw.
- `change_store`: a loss past 0 stops at 0 and logs the real change; fortification stops at 3; a change of 0 logs nothing.
- `roll`: a roll equal to the chance succeeds and one above it fails, each with exactly one draw and the entry of R20.
- `note_held`: Mehedinți and Dolj, held by setting Grip, are added once each in list order with `months_passed`. Home is never added. One lost and taken again is not added again. `most_held` stays at its highest.
- `account()` is `{}` before the end. After `finish` it is right for each of the four endings, and changing the result does not change the engine.
- `new_game(null, "x")` and `new_game` after broken event text are refused with their reasons and keep the game in progress. A `new_game` after `finish` gives the state of T1. The lord's name loses the spaces at its ends.
- T41: no file in `scripts/sim/` uses a forbidden source of chance or the clock.
- A test shows through a `WeakRef` that an engine is freed when its last reference goes.
- The README's import and test commands pass, and their output is in the report.
