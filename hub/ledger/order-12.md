# Order 12: Spec: make the specs agree on options, reasons, the log and fewest people

- Type: spec
- Maker: analyst-1

- Type: spec
- Revises: hub/specs/lord-and-actions.md, hub/specs/provinces.md, hub/specs/stillness.md, hub/specs/events.md, hub/specs/time-and-moon.md, hub/specs/play-screen.md

## Goal
One builder can satisfy all the specs at once. Carry out the two rulings in hub/decisions.md, "Corrections the specs need". This is a revision: change only what the rulings and the list below require. No game rule, chance, cost or amount changes, except the fewest people.

Read first: hub/decisions.md, then all of hub/specs/.

## The common form
The form in `time-and-moon.md` R18 to R21 wins everywhere.

**Options and choices**
- Keys `action`, `args`, `available`, `reason`, `chance`, `parts`. `reason` is an id, never a sentence. `chance` is -1 and `parts` is `[]` when there is no roll. Remove `CHANCE_CERTAIN` from `lord-and-actions.md`.
- Parts keep the form of `lord-and-actions.md` section 3: `{"label", "value"}`, with a limit shown as `At most 95` or `At least 5`. `provinces.md` uses these labels instead of "Limit". Its other labels are `Base`, the attribute with its value (`Body 5`), `Defence 2`, and the id `low_tether`, because rules code may not hold the display name of Tether. The words for that id are `part.low_tether` in `names.json`: "Low {term:tether}".

**Reason ids.** The existing sentences stay in the specs as the text the interface shows for each id.

| Id | Used by |
|---|---|
| `game_over`, `choice_pending` | every action |
| `out_of_reach` | both hunts, the three binds, `bounty` |
| `starving` | `hunt_gentle` at 0 Blood |
| `attribute_full` | `study` at 10 |
| `tether_full` | `meditate` at Tether 7 or more |
| `grip_full` | the three binds at maximum Grip |
| `not_enough_either` | `bind_bargain` with less than 2 Iron and less than 2 Food |
| `not_enough_iron`, `not_enough_food` | `bind_bargain`, by `pay` |
| `not_enough_blood` | `bind_awe` at 0 Blood |

- The ids already in `suspicion-and-hunters.md` S11 and `events.md` E6 stay as they are.
- A missing or unknown province, attribute or `pay` is the invalid call `bad_args` of R21, and is checked before any reason of the action's own. It is no longer a reason in `provinces.md` section 5.
- The general reason "You have no actions left this moon." is removed from `lord-and-actions.md`: the moon ends by itself when the last action is spent, so it can never be given.

**The log**
- Entries are the dictionaries of R20. `why` is an id. A change that a limit stops completely has no entry, so "stays at 5, its limit" is never an entry.
- Add two notes to R20: `province_gained` and `province_lost`. Each comes straight after the `grip` change that caused it, with the same `why` and the same `province`. `new_game` adds neither.
- The sentences in `lord-and-actions.md` section 9 and `provinces.md` section 8 stay, as the interface's text for those entries. Beside each outcome, give the entries the rules add, in order: kind, `what`, `province`, `why`. Costs and the lord's own numbers have `province` `""`.
- `wait` adds only the `actions_left` change. Income adds one change for each resource paid, Iron before Food. Growth adds one change for each province that grew. Joining them into one sentence is the interface's work (`play-screen.md` P12).

**People.** The fewest people a province can have is 1. In `lord-and-actions.md` remove the "nobody left" reason, the worked cases with 0 people, the tests that depend on 0 people and that open question. A successful `hunt_kill` at 1 person leaves 1, adds no `people` entry, and hunting there stays possible. Correct E11 in `events.md`.

## What else to correct, by file
- `time-and-moon.md`: the two notes in R20. Also list the additions other specs made to the engine: the field `last_sleep` and the call `sleep_preview()` (`stillness.md`), and the reason `bad_event_data` for `new_game` (`events.md`). Add a short table of this spec's constants in `SimBalance`: `START_YEAR` 986, `START_MONTH` 6, `ACTIONS_PER_MOON` 3, `WAKING_MOONS_LIMIT` 36, `IRON_START` 0, `FOOD_START` 0, `FORTIFICATION_START` 0.
- `stillness.md`: S1, S13 (the `province_lost` notes), the tests that name either form, and open questions 13 and 14.
- `events.md`: E11, open question 13, and the test of all 41 outcomes. When "Answer it" in `the_rival` fails, Mehedinți falls from Grip 8 to 6 and is lost, so a `province_lost` note is expected there. Do not change E12 to E14 or the event data: another order is building them now.
- `play-screen.md`: only the places that say an id comes with this revision. Put in the keys `note.province_gained`, `note.province_lost` and `part.low_tether`, and the reason ids. Change no layout, no other text and no test that is still right.
- Every test in these files that expects a sentence, a chance of 100, `action_id`, or 0 people is rewritten to expect the common form. Keep the test numbers; where a test is removed, say so in its row.
- Settled points leave the Open questions lists, or are marked as settled by the owner on 2027-01-01.

## Scope
hub/specs/ only, and there only the six files named above. `map.md`, `suspicion-and-hunters.md` and `simulation.md` already agree; do not change them.

## Done when
- Only the six files are changed.
- Searching hub/specs/ finds no `action_id` as the key of an option (the parameter of `act(action_id, args)` may stay), no `CHANCE_CERTAIN`, no chance of 100 for an action without a roll, and no rule or test in which people reach 0.
- Every reason an action can give has one id and one sentence, and the ids are those above or already in `suspicion-and-hunters.md` and `events.md`.
- For each outcome of hunting, study, meditation, waiting, step 1 of the moon end, binding, income, growth, and gaining or losing a province, the entries and their order are given in the form of R20.
- `province_gained` and `province_lost` are defined in `time-and-moon.md` and used the same way in `provinces.md`, `stillness.md`, `events.md` and `play-screen.md`.
- The worked examples keep their numbers: Hunt 65, Study 60, Meditate 75, Mehedinți 35, Gorj 30.
- No sentence the player reads is lost, except the two removed above (no actions left, nobody left to hunt) and the "stays at" lines.
- Nothing contradicts hub/decisions.md.
