# Order 29: SimEngine plays a whole game: act, choose, the moon's eight steps, sleep and endings

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/time-and-moon.md (R6 to R15, R16, R18 to R23, sections 8 to 10)

## Goal
A whole game can be played from `new_game` to any of the four endings by calling only `options`, `act` and `choose`. The parts are merged already (`SimActions`, `SimEvents`, `SimHunters`, `SimStillness`, `SimLord`, `SimMap`). This order joins them in `scripts/sim/engine.gd`.

## Build
Add these public calls to `SimEngine`, as in R18 and R21:

| Call | Does |
|---|---|
| `options() -> Array[Dictionary]` | `SimActions.options(self)` |
| `act(action_id: String, args: Dictionary) -> Dictionary` | Refuses with the reason of `SimActions.refusal`; otherwise R6 and R7 |
| `choose(index: int) -> Dictionary` | Refuses by the `choose` rows of R21; otherwise resolves the choice and goes on as in R10 |
| `sleep_preview() -> Dictionary` | `SimStillness.preview(self)` |
| `snapshot() -> Dictionary` | R18, a deep copy. It includes `events.happened`, `events.last_kill_province` and `rng.state`. It must also work before the first `new_game` |

What the engine has to do itself, because the merged parts leave it to the engine:

- `new_game` also calls `events.start_game()`.
- `actions_left` is lowered and logged, with the action id as `why`, before the action is resolved. A new moon sets it back to 3 with `why` `new_moon`. A change of 0 logs nothing.
- After a successful `hunt_kill`, `events.last_kill_province` is set to that province.
- `note_held()` is called after every action and every choice, before the endings are checked.
- An event is asked for with `events.next_due(self, place)`. The places are `action` (R7), `step_4`, `step_7` and `waking` (R12). `events.open` gives the value for `pending_info`.
- An answered event is recorded in `reign.events` (R16).
- Hunters met awake: `SimHunters.sender` is asked before `move_calendar(false)`. At step 6 the engine adds the note `hunters_came` with that province and `why` `hunters`, and stops with `SimHunters.choices`. `choose` calls `SimHunters.resolve` with the chance that was shown.
- A sleep is `SimStillness.sleep(self, "chosen" or "forced")`. If the lord is destroyed in it, the game ends at once (R11). Otherwise go on with R12.
- The place to resume is held only in `phase`, `step`, `sleep_chosen`, `pending` and `pending_info`. Use no `await` and no coroutine.

## Not in this order
- Do not change what the merged parts do. If a case below shows a fault in one of them, make the smallest fix there, add a test for it, and name it in the report.
- The whole-engine cases in the other specs' test tables, and the 500-game test. Later orders do those.
- `scripts/ui/`, `scenes/`, `project.godot`, `assets/`, `scripts/main.gd`, the `Counter` script and its test, `tests/sim_strategies.gd` and `tests/test_simulation.gd`. Other orders are working on these now.

## Scope
scripts/sim/, tests/test_engine.gd, a new tests/test_engine_play.gd for the cases below, and the files Godot makes beside them. tests/test_engine.gd may be extended, but its present tests must still pass.

## Done when
- These cases of time-and-moon.md section 10 are tested through the public calls, each with its number in the name of the test: T3 to T29, T31 to T40 and T42. Each has the values, entries and number of draws given there.
- T10 is the worked example of section 8. Every stop and every value in its "After" table is compared, `reign` included.
- T34 reaches all four endings through `act` and `choose` alone, after the setup the table gives.
- T38 covers every row of the R21 table for `act` and `choose`, each with equal snapshots before and after.
- T37 and T39 also check after every call that no number is outside its limits and that the home province is held.
- `snapshot()` is a copy: changing a value inside it changes nothing in the engine.
- After `new_game`, `events.happened` is empty and `events.last_kill_province` is `""`, also when the game before had events.
- The tests T41 (no other source of chance), V30 (no event id, title or text in `scripts/sim/`) and the one that an engine is freed with its last reference still pass.
- No province name and no display name of Tether, Nemișcarea or Ataraxia is in a quoted string of `engine.gd`.
- The README's import and test commands pass, and their output is in the report.
