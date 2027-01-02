# Time, the end of a moon, and the endings

The engine: starting a game, spending actions, ending a moon, passing a sleep,
and ending the game. It decides **when** each rule runs. What a rule does
belongs to the spec named beside it. `hub/decisions.md` wins over this file.

Code: `scripts/sim/engine.gd`, class `SimEngine`, a `RefCounted`. It holds one
`SimLord`, one `SimMap`, one `SimEvents` and the `RandomNumberGenerator` it was
given. Its numbers are named constants in `SimBalance` (R24).

| Spec | What this spec takes from it |
|---|---|
| `lord-and-actions.md` | attributes, Blood, Tether, hunt, study, meditate, wait, how chances are shown |
| `provinces.md` | held, Grip, bind, income, growth |
| `suspicion-and-hunters.md` | Suspicion, rumour, fading, fortify, bounty, hunters, wounds |
| `stillness.md` | Nemișcarea: length, a moon asleep, discovery, waking, when it is forced |
| `events.md` | events, their conditions, choices and data, the ending texts |
| `map.md` | province data and the province list |
| `play-screen.md` | everything shown, month names, wording of the log |
| `simulation.md` | the 500-game test |

"List order" below is the order of the Stage 1 provinces in
`assets/data/provinces.json`. "The home province" is the one with `home: true`.

## What the player sees

- The game opens in June 986 with three actions. Each action takes one. The date, the actions left and the log change as it resolves.
- When the third action is spent the moon ends by itself; there is no "end moon" button. The log tells what changed and why, in the order it happened.
- An event or the hunters stop everything until the player chooses. Then the game goes on from where it stopped.
- Nemișcarea ends the moon at once. Unused actions are lost. The moons of the sleep pass, then a new moon begins with three actions.
- When the game ends, the player sees the closing account and can start over.

## 1. State

### R1. Starting state

`new_game` sets exactly this. It makes no random draw and shows no event.

| Part | Values |
|---|---|
| Lord | `body` 5, `mind` 5, `soul` 5, `blood` 2, `tether` 7, `wounded` false, `starving_moons` 0 |
| Game | `iron` 0, `food` 0, `fortification` 0, `months_passed` 0, `waking_moons_ended` 0, `actions_left` 3 |
| Home province (Severin) | `people` 100, `grip` 9, `suspicion` 0 |
| The other five (Gorj, Mehedinți, Oltenia Plains, Dolj, Olt) | `people` 100, `grip` 0, `suspicion` 0 |
| Events | none has happened |

The six are the provinces with `stage_1: true` in the data. The names are here
for the reader; the rules code finds the home province by its `home` field.

### R2. What else the engine keeps

The engine's own fields, all readable, and settable by tests:

| Field | Meaning |
|---|---|
| `lord_name` | String, as typed, with spaces at both ends removed |
| `pending` | `""`, `"event"` or `"hunters"` |
| `pending_info` | Dictionary describing the open choice (R19); `{}` when `pending` is `""` |
| `phase` | `"none"` before the first `new_game`, `"acting"`, `"moon_end"`, `"waking"` or `"over"` |
| `step` | 4, 6 or 7 while stopped inside the end of a moon; otherwise 0 |
| `sleep_chosen` | true from the action `stillness` until its sleep begins or the game ends |
| `ending` | `""` while the game goes on, then one of the four ids in R13 |
| `reign` | Dictionary of facts for the closing account (R16) |
| `last_sleep` | Dictionary about the sleep that has just passed; `{}` until there is one. Its keys are in `stillness.md` (S11) |
| `log` | Array of log entries (R20) |

`phase`, `step` and `sleep_chosen` are plain values, so the place to resume can
be saved in a later stage. Do not hold it in an `await` or a coroutine.

Starting values: `pending` `""`, `pending_info` `{}`, `phase` `"acting"`,
`step` 0, `sleep_chosen` false, `ending` `""`, `log` empty, `reign` as in R16,
`last_sleep` `{}`.

## 2. The calendar

### R3. Month and year

`months_passed` counts calendar moons since the start, awake or asleep. The moon
being played is:

- `n = 5 + months_passed`
- `month = n % 12 + 1` (1 is January)
- `year = 986 + n / 12`, whole-number division

| `months_passed` | 0 | 1 | 2 | 3 | 6 | 7 | 12 | 36 | 605 |
|---|---|---|---|---|---|---|---|---|---|
| Date | June 986 | July 986 | August 986 | September 986 | December 986 | January 987 | June 987 | June 989 | November 1036 |

June 986 is the first moon, so **August 986 is the third moon**. It is played
while `months_passed` is 2.

### R4. What the calendar triggers

`months_passed` rises by 1 in step 5 of a waking moon and in the first part of a
moon asleep. Straight after it rises:

1. If it divides by 3, Suspicion fades. This first happens **when `months_passed` reaches 3**, which is the end of August 986.
2. If it divides by 12, the people grow. This first happens **when `months_passed` reaches 12**, which is the end of May 987.

When both are due, fading is first. Nothing fades or grows at 0.

### R5. Counting waking moons

`waking_moons_ended` rises by 1 in step 5 of a waking moon, together with
`months_passed`, and never in a moon asleep. The limit is 36. At all times
`months_passed = waking_moons_ended + reign.moons_asleep`.

## 3. Actions

### R6. Three actions a moon

Each moon awake begins with `actions_left` 3. An accepted `act` does this:

1. `actions_left` falls by 1. For `stillness` it falls to 0 and `sleep_chosen` becomes true.
2. The action is resolved by the spec that owns it. Success or failure, the action is spent.
3. Settle (R7).

### R7. Settling outside the end of a moon

1. Check the endings (R14). If one is true, the game ends here. No event is shown and the moon does not end.
2. Ask the event rules for the first event that is due. If there is one, stop with `pending` `"event"`. When it is answered, apply the choice and go back to 1. So several due events come one at a time, and each choice can end the game or make another event due.
3. If `actions_left` is above 0, wait for the next `act`. If it is 0, end the moon (R8).

An event caused by the third action, or by entering Nemișcarea, is therefore
answered **before** step 1 of the end of the moon.

## 4. The end of a waking moon

### R8. The eight steps

Always in this order. A step with nothing to do is passed over.

| Step | What happens | Owner of the rule |
|---|---|---|
| 1 | Blood falls by 1. If it is now 0, `starving_moons` rises by 1 and there is a 10% chance of losing 1 Tether. Otherwise `starving_moons` returns to 0 | `lord-and-actions.md` |
| 2 | Income | `provinces.md` |
| 3 | Rumour | `suspicion-and-hunters.md` |
| 4 | The event of August 986, if this was that moon | `events.md` |
| 5 | If any province is at 10 Suspicion, the one that will send hunters is noted. Then the calendar moves on one month: `months_passed` and `waking_moons_ended` rise by 1. Then fading, then growth, if due (R4) | this spec; fading `suspicion-and-hunters.md`; growth `provinces.md` |
| 6 | Hunters, if a sender was noted in step 5 | `suspicion-and-hunters.md` |
| 7 | Other events, if due. The game ends here if an ending has been reached | `events.md`; endings this spec |
| 8 | Forced Nemișcarea, if due | `stillness.md` |

After step 8: if `sleep_chosen` is true or a sleep is forced, one sleep begins
(R11). Otherwise a new moon begins (R12).

Details the engine must get right:

- **Step 4** runs before the calendar moves, so the event of August 986 is due while `months_passed` is 2. The engine asks the event rules only for events tied to a date. No other event is asked for here, and events tied to a date are asked for nowhere else. The engine does not name the event; the date is in the data. If August 986 was a moon asleep, the event never happens. If the lord enters Nemișcarea during August, that moon is a waking moon and the event does happen.
- **Step 5** chooses the sender before anything fades, so fading never turns hunters away. Nothing stops play between steps 5 and 6, so the sender need not be kept in the state; while the hunters wait it is in `pending_info`.
- **Step 6** does not look at Suspicion again. There is at most one visit in one moon end, even if more than one province is at 10.
- **Step 8** reads `starving_moons` as step 1 left it. Blood gained in steps 4, 6 or 7 does not cancel a forced sleep.

### R9. Step 7 in full

1. Check the endings **other than time** (R14). If one is true, the game ends.
2. Ask for the first due event that is not tied to a date. If there is one, stop with `pending` `"event"`. When it is answered, apply the choice and go back to 1.
3. No event is left. Check all four endings. If one is true, the game ends.

So events due at the end of the 36th waking moon are still shown, and what they
do counts. A lord who is destroyed or whose Tether is 0 is shown none of them.

Endings are not checked in steps 1 to 6. If Tether reaches 0 in step 1, steps 2
to 6 still run and the game ends at step 7. The one shortcut: once the lord is
destroyed, no more events or hunters come. If that happens in step 4, step 5
still runs, step 6 is passed over and the game ends at step 7.

### R10. Stopping and resuming

When an event or the hunters need a choice, the engine sets `pending`,
`pending_info`, `phase` and `step`, and the call returns. Nothing after that
point has happened yet. `choose` resolves the choice, clears `pending` and
`pending_info`, and carries on in the same call until the next stop, the next
moon's first action, or the end of the game.

| Stopped at | `pending` | `phase`, `step` | After `choose`, go on with |
|---|---|---|---|
| After an action | `event` | `acting`, 0 | R7 part 1 |
| Step 4 | `event` | `moon_end`, 4 | Another event tied to this date, if due; then step 5 |
| Step 6 | `hunters` | `moon_end`, 6 | Step 7. Hunters are not looked for again |
| Step 7 | `event` | `moon_end`, 7 | R9 part 1 |
| After waking | `event` | `waking`, 0 | R12 part 1 |

A step already done is never done again. One `choose` can return with a new
`pending`: answering the hunters may lead straight to an event.

If an event and the hunters fall in the same moon end, the order is: the event
of August 986 (step 4), the hunters (step 6), every other event (step 7). All
three can happen in one moon end.

### R11. A sleep and a moon asleep

One sleep begins after step 8. `sleep_chosen` becomes false and `reign.sleeps`
rises by 1. The length is worked out once, from Tether at that moment
(`stillness.md`). The whole sleep passes inside the call that started it; the
player is asked nothing until they wake.

Each moon asleep, in this order:

| Part | What happens | Owner of the rule |
|---|---|---|
| a | The calendar part of step 5, with no sender noted: `months_passed` and `reign.moons_asleep` rise by 1. Then fading, then growth, if due (R4) | this spec; `suspicion-and-hunters.md`; `provinces.md` |
| b | The loss of Grip, if due, then the loss of Blood, if due | `stillness.md` |
| c | The roll for discovery. If discovered, hunters come and are resolved without a choice | `stillness.md` |

There is no step 1, 2, 3, 4, 6, 7 or 8 in a moon asleep.

- If part c destroys the lord, the game ends at once. They do not wake.
- If they are discovered and survive, they wake after that moon. The rest of the sleep does not happen.
- Otherwise they wake after the last moon of the sleep.
- Waking itself (Blood, starvation count, wound) is in `stillness.md`. Then R12.

### R12. Waking, and a new moon

After a sleep, `phase` is `"waking"`:

1. Check the endings (R14). If one is true, the game ends.
2. Ask for the first due event that is not tied to a date. If there is one, stop. When it is answered, go back to 1.
3. A new moon begins.

After a moon end without a sleep, go straight to 3; step 7 has done the rest.
A new moon sets `actions_left` to 3, `phase` to `"acting"` and `step` to 0.

## 5. The endings

### R13. The four endings

| Order | Id | True when |
|---|---|---|
| 1 | `ending_destroyed` | The lord was Wounded while already Wounded (`suspicion-and-hunters.md`) |
| 2 | `ending_sleep` (Ataraxia) | `tether` is 0 |
| 3 | `ending_demesne` | All six provinces are held (`provinces.md`) |
| 4 | `ending_time` | `waking_moons_ended` is 36 |

If more than one is true at the same check, the lowest order number is the
ending.

### R14. When each is checked

| Ending | After an action or choice outside a moon end | Step 7 | After part c of a moon asleep | After waking |
|---|---|---|---|---|
| Destroyed | yes | yes, before each event and at the end | yes | yes |
| Ataraxia | yes | yes, before each event and at the end | no | yes |
| All six | yes | yes, before each event and at the end | no | yes |
| Time | no | only when no event is left | no | no |

Time needs no other check, because the count moves only in step 5. Nothing in
part a or b of a moon asleep can make an ending true.

### R15. What ending does

`ending` is set, `phase` becomes `"over"`, `step` becomes 0, `pending` `""`,
`pending_info` `{}` and `sleep_chosen` false. Everything else stays as it was:
the calendar does not move, unused actions stay unused, and no further step or
draw is made. Only `new_game` is accepted afterwards.

The Ataraxia sleep is never played out moon by moon. Its account carries the
date on which the lord fell asleep.

### R16. What the engine records

`reign` starts with every number at 0 and both lists empty, except `most_held`,
which starts at 1.

| Key | What it counts | Changes when |
|---|---|---|
| `moons_asleep` | Calendar moons asleep | Part a of a moon asleep |
| `sleeps` | Sleeps begun | A sleep begins |
| `longest_sleep` | Most moons passed in one sleep, counting only those that passed | The lord wakes or is destroyed asleep |
| `fed_gently` | Successful `hunt_gentle` | The action |
| `killed` | Successful `hunt_kill` | The action |
| `hunters_faced` | Visits by hunters, awake or asleep | The visit is resolved |
| `hunters_beaten` | Visits the lord won | The visit is resolved |
| `most_held` | The most provinces held at once | See below |
| `provinces_taken` | List of `{"province": id, "months_passed": int}`, one for the first time each province is held. The home province is never in it | See below |
| `events` | List of `{"event": id, "choice": index, "months_passed": int}`, in the order answered | An event choice is resolved |

`most_held` and `provinces_taken` are brought up to date after every action and
every choice, before the endings are checked. Provinces first held in the same
moment are added in list order. One lost and taken again is not added again.

### R17. The closing account

`account()` returns `{}` until the game is over, then a new Dictionary:

| Key | Value |
|---|---|
| `ending` | The id from R13. Its text is in `assets/data/events.json` |
| `lord_name` | String |
| `months_passed`, `year`, `month` | The date at the end, by R3. `year` also fills `{year}` in the Ataraxia text |
| `provinces_held` | Ids of the provinces held at the end, in list order |
| `waking_moons_ended` | 0 to 36 |
| `reign` | A copy of everything in R16 |

The "short account of the reign" is made from these facts by the interface. The
engine writes no sentences. Because the calendar moves at step 5, a game that
ends at step 7 carries the date of the month that was about to begin: 36 waking
moons with no sleep end in June 989.

## 6. Public calls

### R18. The calls

| Call | Returns |
|---|---|
| `new_game(rng: RandomNumberGenerator, lord_name: String)` | A result. Allowed at any time; drops the game in progress. Keeps the `rng` as given and does not seed it |
| `options()` | An Array of options, described below |
| `act(action_id: String, args: Dictionary)` | A result |
| `choose(index: int)` | A result |
| `account()` | R17 |
| `date()` | `{"year": int, "month": int}` for `months_passed`, by R3 |
| `sleep_preview()` | A Dictionary: how long a sleep would be now, and the chance of being found. Its keys are in `stillness.md` (S12) |
| `snapshot()` | A deep copy, as a Dictionary, of the whole state: lord, game, provinces, which events have happened, every field in R2, and `rng.state`. Two equal snapshots mean two equal games |

`options`, `account`, `date`, `sleep_preview` and `snapshot` change nothing and draw
nothing.

**A result** is `{"ok": bool, "reason": String, "entries": Array}`. `entries` is
what the call added to `log`, in order. Whether a roll succeeded is in the
entries; `ok` means only that the call was accepted, so a failed hunt is
`ok: true`.

**`args`:**

| Actions | Keys |
|---|---|
| `hunt_gentle`, `hunt_kill`, `bind_fear`, `bind_awe`, `bounty` | `province`: a province id |
| `bind_bargain` | `province`, and `pay`: `"iron"` or `"food"` |
| `study` | `attribute`: `"body"`, `"mind"` or `"soul"` |
| `meditate`, `fortify`, `stillness`, `wait` | none |

Keys an action does not use are ignored.

**An option** is `{"action", "args", "available", "reason", "chance", "parts"}`.
`args` can be passed to `act` unchanged. `reason` is `""` when `available` is
true, and otherwise an id, never a sentence. `chance` is a whole number, or -1
when the action makes no roll. `parts` is what makes up the chance
(`lord-and-actions.md`), and `[]` when there is no roll. The chance is given even
when the action is unavailable. Availability, reasons and chances come from the
spec that owns the action.

There is one option for every action with every possible value of its keys,
including provinces out of reach: 49 in Stage 1. The order is: actions
`hunt_gentle`, `hunt_kill`, `study`, `meditate`, `bind_fear`, `bind_bargain`,
`bind_awe`, `fortify`, `bounty`, `stillness`, `wait`; within one, provinces in
list order, attributes body, mind, soul, and for each province iron before food.

While `pending` is not empty, or the game is over, every option is there with
`available` false and the reason `choice_pending` or `game_over`. Before the
first `new_game` the Array is empty.

### R19. What is being asked

`pending_info` while `pending` is not empty:

- `"event"`: `{"event": id, "province": id or "", "choices": Array}`. `province` is "that province" in the event's text, if it has one.
- `"hunters"`: `{"province": id, "choices": Array}`. `province` is the one that sent them. The choices are 0 fight (Body), 1 hide (Mind), 2 face them down (Soul).

Each choice is `{"available", "reason", "chance", "parts"}`, with the same
meanings as in an option. What a choice costs and when it is unavailable is in
`events.md`; all three answers to hunters are always available.

### R20. The log

Every change to a number adds one entry, at the moment it happens:

`{"kind": "change", "months_passed": int, "what": String, "province": id or "", "change": int, "now": int, "why": String}`

- `what` is the state name, such as `"blood"` or `"grip"`. `change` is the real change after limits. If a limit leaves the number as it was, there is no entry.
- `province` is the province whose `grip`, `suspicion` or `people` changed, and for income the province that pays. Costs, other changes of Iron and Food, and the lord's own numbers have `""`.
- `wounded` counts as 0 or 1.
- The calendar and counters (`months_passed`, `waking_moons_ended`, `actions_left`, `starving_moons`) are logged too. Keeping the log readable is the interface's work. `reign` is a record of other changes and is not logged.
- `months_passed` is its value after the change.
- `why` is an id, never a sentence: the action id (also for the `actions_left` the action uses), the event id, `"hunters"`, or one of `"moon_end"`, `"income"`, `"rumour"`, `"calendar"`, `"fading"`, `"growth"`, `"sleep"`, `"waking"`, `"new_moon"`.

Each roll adds `{"kind": "roll", "months_passed", "province", "chance", "roll", "success", "why"}`
before the changes it causes. Things that are not numbers add
`{"kind": "note", "months_passed", "what", "province", "why"}`, where `what` is
one of `"event_shown"`, `"hunters_came"`, `"sleep_began"`, `"woke"`,
`"game_over"`, `"province_gained"`, `"province_lost"`. For `"event_shown"`, `why` is
the event id; for `"game_over"` it is the ending id. `new_game` empties the log and
adds nothing.

- `"province_gained"`: a `grip` change has made a province held that was not.
- `"province_lost"`: a `grip` change has made a province stop being held.

Each of these two comes straight after the `grip` change that caused it, before any
other entry, with the same `why` and the same `province`. A `grip` change that leaves
held as it was adds neither, and `new_game` adds neither, also for the home province.

### R21. Invalid calls

An invalid call returns `{"ok": false, "reason": <id>, "entries": []}`. It
changes nothing, logs nothing, draws nothing and prints no error. Every call uses
the first reason that applies, from top to bottom:

| Call | Reason | When |
|---|---|---|
| `new_game` | `no_rng` | `rng` is null. A game in progress is kept |
| `new_game` | `bad_event_data` | The event file has a problem (`events.md`, E13). A game in progress is kept |
| `act` | `not_started` | No game has been started |
| `act` | `game_over` | The game is over |
| `act` | `choice_pending` | `pending` is not empty |
| `act` | `unknown_action` | The id is not one of the eleven |
| `act` | `bad_args` | A key it needs is missing or holds a value not in the table in R18 |
| `act` | the option's own `reason` | The action is not available |
| `choose` | `not_started`, `game_over` | As above |
| `choose` | `nothing_pending` | `pending` is `""` |
| `choose` | `bad_index` | Below 0, or not below the number of choices |
| `choose` | the choice's own `reason` | The choice is not available |

An empty `lord_name` is accepted; whether the player may leave it empty is for
`play-screen.md`.

## 7. Determinism

### R22. The same seed and choices give the same state

- All chance comes from the `rng` given to `new_game`. Rules code never calls `randi`, `randf`, `randomize`, `shuffle` or `pick_random`, and never reads the clock.
- A roll is one `rng.randi_range(1, 100)`, a success if equal to or below the chance. There is no draw when nothing is uncertain.
- Anything done "for each province" is done in list order.
- `options()` and reading the state never draw.

### R23. Order of draws

| When | Draws, in order |
|---|---|
| The action | As the action's own spec says |
| An event choice, whenever it is made | One if it has a check, otherwise none |
| Step 1 | One for the loss of Tether, only if Blood is 0 after it fell |
| Step 2 | None |
| Step 3 | One for each held province that rolls for rumour, in list order. None if only one province is held |
| Step 4 | The event choice |
| Step 5 | None |
| Step 6 | One, when the player has chosen an answer to the hunters |
| Step 7 | One for each event choice that has a check, in the order the events are shown |
| Step 8 | None |
| Each moon asleep | Part c: one for discovery, only if the chance is above 0. Then, if discovered, one for the hunters |
| Waking | None, then event choices as in step 7 |

Showing an event or the hunters draws nothing; the draw is made in `choose`.

### R24. Numbers in `balance.gd`

| Constant in `SimBalance` | Value | Rule |
|---|---|---|
| `START_YEAR` | 986 | R3 |
| `START_MONTH` | 6 | R3. The 5 in the formula is this less 1 |
| `ACTIONS_PER_MOON` | 3 | R1, R6, R12 |
| `WAKING_MOONS_LIMIT` | 36 | R5, R13 |
| `IRON_START` | 0 | R1 |
| `FOOD_START` | 0 | R1 |
| `FORTIFICATION_START` | 0 | R1 |

The other numbers used here are listed by the specs that own them.

## 8. Worked example: one complete moon end

**Before the last action.** September 986.

| | Value |
|---|---|
| Lord | `body` 5, `mind` 5, `soul` 5, `blood` 1, `tether` 7, `wounded` false, `starving_moons` 0 |
| Game | `iron` 2, `food` 1, `fortification` 0, `months_passed` 3, `waking_moons_ended` 3, `actions_left` 1 |
| Severin | `people` 100, `grip` 9, `suspicion` 1 |
| Mehedinți | `people` 100, `grip` 7 (held), `suspicion` 9 |
| The other four | `people` 100, `grip` 0, `suspicion` 0 |
| Events that have happened | `gates_of_trajan`, `second_province`, `the_priest` |

**Rolls, in order:** 42, 12, 63, 38.

**`act("wait", {})`**

- `actions_left` 1 to 0. No ending, no event due. The moon ends.
- Step 1: Blood 1 to 0. `starving_moons` 0 to 1. Chance 10, roll **42**: Tether stays 7.
- Step 2: Mehedinți pays 1 Iron and 1 Food, Severin pays 3 Iron. Iron 2 to 6, Food 1 to 2.
- Step 3: two provinces are held, so the chance is 15 in each. Mehedinți is first in the list: roll **12**, Suspicion 9 to 10. Severin: roll **63**, no change.
- Step 4: not August. Nothing.
- Step 5: `months_passed` 3 to 4, `waking_moons_ended` 3 to 4. It is October 986. 4 divides by neither 3 nor 12.
- Step 6: Mehedinți is at 10. The call returns with `pending` `"hunters"`, `phase` `"moon_end"`, `step` 6.

**`choose(0)`**, fight

- Chance 30 + 5 × 5 + 0 = 55, roll **38**: won. Mehedinți's Suspicion 10 to 5.
- Step 7: no ending. The lord has ended a moon Starving for the first time, so `the_starving` is due. The call returns with `pending` `"event"`, `step` 7.

**`choose(0)`**, drink from the livestock

- Food 2 to 0, Blood 0 to 1. No check, so no draw.
- Step 7 again: no ending, no other event due; 4 waking moons are not 36.
- Step 8: `starving_moons` is 1, so no sleep is forced, and none was chosen.
- A new moon: `actions_left` 0 to 3.

**After.** October 986.

| | Value |
|---|---|
| Lord | `body` 5, `mind` 5, `soul` 5, `blood` 1, `tether` 7, `wounded` false, `starving_moons` 1 |
| Game | `iron` 6, `food` 0, `fortification` 0, `months_passed` 4, `waking_moons_ended` 4, `actions_left` 3 |
| Severin | `people` 100, `grip` 9, `suspicion` 1 |
| Mehedinți | `people` 100, `grip` 7, `suspicion` 5 |
| The other four | unchanged |
| Engine | `pending` `""`, `phase` `"acting"`, `step` 0, `ending` `""` |
| `reign` | `hunters_faced` 1, `hunters_beaten` 1; `events` gains `the_starving`, choice 0, `months_passed` 4 |
| Draws made | 4 |

## 9. Edge cases

- **The 36th waking moon ends with hunters due.** Step 5 makes the count 36. Step 6 still runs: the hunters come and the player answers. If the lord is destroyed, the ending is `ending_destroyed`. If not, due events are shown and then the ending is `ending_time`.
- **The sixth province is taken with the first action of a moon.** The game ends inside that `act` with `ending_demesne`. `actions_left` stays 2, no event is shown, no step of the moon end runs, and the date and `waking_moons_ended` do not move.
- **An event and the hunters in the same moon end.** Hunters first, at step 6, then the event, at step 7. Each is its own stop. If the hunters destroy the lord, the event is not shown.
- **Nemișcarea is chosen on the 36th waking moon.** The moon ends in the normal order. At step 7 the count is 36 and the game ends with `ending_time`. The sleep never begins and `reign.sleeps` does not change. A forced sleep on that moon is the same.
- **Nemișcarea is chosen on the moon that also forces it.** One sleep.
- **The last action drops Tether to 0.** The game ends before step 1.
- **Tether is 0 after step 1 of the 36th moon.** Ataraxia, not time.
- **The lord is asleep through a third or twelfth calendar moon.** Fading and growth happen in that moon asleep.

## 10. Tests

Headless, in `tests/test_engine.gd` (GDScript, run by `tests/run_tests.gd`).
They use the real data files. A test starts with `new_game`, then sets the
fields it needs.

### Fixing chance

- **Seeds.** A helper `rng_for(wanted)` takes a list of `[low, high]` ranges, one for each draw. It tries seeds `hash(i)` for `i` from 0 to 99,999: set `rng.seed`, draw once for each range, and keep the first seed where every draw is in its range. It sets that seed again, so the draws start over, and returns the `rng`. If none fits, the test fails. Give ranges that decide the outcome, not exact numbers: roll 12 against a chance of 15 is `[1, 15]`. Do not override `randi_range` in a subclass; the built-in one would still be called from typed code.
- **Counting draws.** To show that exactly `k` draws were made, seed a second generator the same way, call `randi_range(1, 100)` on it `k` times, and compare `state`.
- **Quiet.** A helper marks every event as having happened, or every one but those named, in the record `events.md` defines. Tests below are quiet unless they say otherwise.
- "Three waits" means calling `act("wait", {})` three times.

### Cases

| # | Rules | Set up | Do | Expect |
|---|---|---|---|---|
| T1 | R1, R2 | Nothing set, not quiet | `new_game` | Every value in R1, R2 and R16. No draws. Log empty |
| T2 | R3 | | Set each `months_passed` in the R3 table | `date()` gives the month and year in the table; 2 gives month 8, year 986 |
| T3 | R4 | Severin and Dolj `suspicion` 3, `blood` 5, `months_passed` 1, `waking_moons_ended` 1 | Three waits, twice | After the first moon Suspicion is still 3 and `months_passed` 2. After the second it is 2 in both and `months_passed` 3 |
| T4 | R4 | `months_passed` 10, `waking_moons_ended` 10, `blood` 5 | Three waits, twice | At 11 people are 100 everywhere. At 12 they are 105. With Suspicion 3 somewhere, the fading entry comes before the growth entries |
| T5 | R5, R11 | `tether` 7 | `stillness` | `months_passed` 2, `waking_moons_ended` 1, `reign.moons_asleep` 1 |
| T6 | R6 | | Two waits, then a third | `actions_left` 2, then 1 with `months_passed` 0; after the third, 3 with `months_passed` 1 |
| T7 | R6 | `hunt_gentle` at home, draw `[66, 100]` against the chance of 65 | That action | `ok` true, `actions_left` 2, Suspicion at home 1 |
| T8 | R7, R10 | `iron` 10; quiet but `the_steward` | Three waits | The event already shows after the first wait, with `actions_left` 2, `phase` `acting`. Any `act` is refused. `choose(1)`, then two waits: the moon ends, Blood has fallen once |
| T9 | R7, R10 | As T8, but `actions_left` 1 | One wait | `pending` `event`, `months_passed` 0, Blood 2. `choose(1)`: Iron 12 and then income makes 15, Blood 1, `months_passed` 1 |
| T10 | R8, R9, R10, R20, R23 | The worked example, with draws `[11, 100]`, `[1, 15]`, `[16, 100]`, `[1, 55]` | The three calls | Each stop and every final value as written; exactly 4 draws; the log entries follow the order of the example |
| T11 | R8 | `months_passed` 2, `waking_moons_ended` 2, `blood` 5, home Suspicion 3; quiet but `gates_of_trajan` | Three waits | Stopped at step 4 with `months_passed` 2, Iron 3, Suspicion 3. `choose(2)`: `months_passed` 3, Suspicion 2, and the event is not shown again |
| T12 | R8 | `months_passed` 1, `waking_moons_ended` 1, `tether` 7; quiet but `gates_of_trajan` | `stillness` | August passes asleep: `months_passed` 3, the event is never shown |
| T13 | R8 | As T12 with `months_passed` 2, `waking_moons_ended` 2 | `stillness` | The event shows at step 4. `choose(2)`: the sleep follows, `months_passed` 4 |
| T14 | R8 | `blood` 5. Home Suspicion 10: once with `months_passed` and `waking_moons_ended` 2, once with both 0 | Three waits | `pending` `hunters` both times. With 2, home has faded to 9, and the `fading` entry comes before `hunters_came`. With 0, home is 10 |
| T15 | R8, R11 | `blood` 1, `starving_moons` 2, `tether` 7, draw `[11, 100]` | Three waits | A sleep of one moon: `months_passed` 2, `reign.sleeps` 1, `actions_left` 3 |
| T16 | R8, R11 | As T15 | `stillness` with the first action | The same: exactly one sleep |
| T17 | R8 | `blood` 1, `starving_moons` 2, `tether` 7; quiet but `the_starving`; draw `[11, 100]` | Three waits, `choose(0)` with `food` 2 | The sleep still happens, though Blood rose to 1 at step 7 |
| T18 | R9, R13 | `waking_moons_ended` 35, `months_passed` 35, `blood` 1; quiet but `the_starving`; draw `[11, 100]` | Three waits | The event shows. `choose(2)` (one more draw, any): `ending_time` |
| T19 | R9, R14 | `tether` 1, `blood` 1; quiet but `the_starving`; draw `[1, 10]` | Three waits | `ending_sleep`, no event shown, Iron 3 and `months_passed` 1, so steps 2 to 5 ran |
| T20 | R9, R13 | `wounded` true, `blood` 1, home Suspicion 10; quiet but `the_starving`; draws `[11, 100]`, `[46, 100]` | Three waits, `choose(0)` | `ending_destroyed`, no event shown |
| T21 | R10 | As T20 with `wounded` false and the second draw `[1, 55]` | The same | After `choose(0)`, `pending` is `event` at step 7. Iron rose once, by 3 |
| T22 | R11, R12 | `tether` 3, `blood` 5; quiet but `waking_strange` | `stillness` | 12 moons asleep: `months_passed` 13, people 105, `pending` `event`, `phase` `waking`, `actions_left` 0, no draws. `choose(0)`: Mind 6, `actions_left` 3 |
| T23 | R11, R14, R23 | `tether` 3, `blood` 5, `wounded` true, home Suspicion 9; draws `[1, 9]`, `[41, 100]` | `stillness` | Found in the first moon asleep and destroyed: `ending_destroyed`, `months_passed` 2, `reign.longest_sleep` 1, 2 draws |
| T24 | R11, R12 | As T23 with `wounded` false and the second draw `[1, 40]` | `stillness` | Awake after one moon: `months_passed` 2, `actions_left` 3, `ending` `""` |
| T25 | R11, R20 | `tether` 4, `blood` 5 | `stillness` | 6 moons asleep. In each, the calendar entry comes before any other; there are no income or rumour entries after `sleep_began` |
| T26 | R13, R14, R15 | Every province held but Oltenia Plains, which has `grip` 2. Not quiet. Draw `[1, 45]` | `bind_fear` there, first action | `ending_demesne`, `actions_left` 2, `months_passed` 0, `waking_moons_ended` 0, no event shown, 1 draw. The last three entries are the `grip` change, the note `province_gained` for `oltenia_plains` with `why` `bind_fear`, and the note `game_over` |
| T27 | R13 | `waking_moons_ended` 35, `months_passed` 36, `reign.moons_asleep` 1, `blood` 5, home Suspicion 10 | Three waits | `pending` `hunters`, `months_passed` 37, `waking_moons_ended` 36. With draw `[1, 55]`, `choose(0)`: `ending_time`. Again with `wounded` true and `[46, 100]`: `ending_destroyed` |
| T28 | R5, R13 | `waking_moons_ended` 35, `months_passed` 35, `blood` 5, `tether` 7 | `stillness` | `ending_time`, `months_passed` 36, `reign.sleeps` 0, `reign.moons_asleep` 0 |
| T29 | R5 | `waking_moons_ended` 34, `months_passed` 34, `blood` 5, `tether` 7 | `stillness` | The game goes on: `waking_moons_ended` 35, `months_passed` 36, `actions_left` 3 |
| T30 | R13 | Set each pair of ending conditions true together by hand, then run the ending check | | The ending is the one with the lower order number in R13, for all six pairs |
| T31 | R15, R21 | The game from T26 | `act`, `choose` | Both refused with `game_over`, equal snapshots. `new_game` then gives the state of T1 |
| T32 | R16, R17 | Dolj `grip` 4, Mehedinți held, `blood` 5; draw `[1, 40]` against the fear chance of 40 | `account()`, then `bind_fear` in Dolj | `account()` is `{}`. `reign.provinces_taken` lists `dolj`, then `mehedinti`, both with `months_passed` 0, `most_held` is 3 |
| T33 | R16 | One success each of `hunt_gentle` and `hunt_kill` at home, draws `[1, 65]`, `[1, 65]`, `tether` 7 | Both | `fed_gently` 1, `killed` 1 |
| T34 | R17 | The games from T19, T20, T26, T28 | `account()` | Each of the four endings; date by R3; held provinces in list order; changing the result does not change the engine |
| T35 | R18 | New game | `options()` | 49 options in the order of R18; equal snapshots before and after. Every `available` one is accepted by `act` in a fresh game; every other is refused with the same reason |
| T36 | R18, R19 | The stops in T8 and T10 | `options()`, `pending_info` | No option is available, reason `choice_pending`. `pending_info` has the keys in R19, three choices, and hunters' chance for fight 55 |
| T37 | R20 | A game of 20 moons taking random available actions and choices from a second, seeded `rng` | | For every number, its starting value plus the sum of its `change` entries is its value now. No entry has `change` 0 |
| T38 | R21 | For each row of the R21 table, the state it names | The call | The reason in the table, `entries` empty, equal snapshots. A missing `pay`, an unknown province and attribute `"blood"` all give `bad_args` |
| T39 | R22 | Two engines, seed 986 each; choices made by two more generators, seed 7 each | Play both to the end, at most 1,000 calls | Equal snapshots after every call, and both games end |
| T40 | R22 | Two engines as in T39; one also calls `options`, `account`, `date` and `snapshot` between moves | The same | Equal snapshots |
| T41 | R22 | | Read the text of every file in `scripts/sim/` | No `randf`, `randomize`, `shuffle`, `pick_random`, `Time.`, and no `randi` other than `randi_range` called on an `rng` |
| T42 | R23 | Gorj, Mehedinți and Severin held, `blood` 5; draws `[1, 30]`, `[31, 100]`, `[1, 30]` | Three waits | Rumour in Gorj and Severin only, in that order in the log; 3 draws |

Two notes on the table. In T32, provinces set by hand are first noticed at the next
action and are added in list order.
T30 needs the ending check to be a function a test can call on the
current state; its name is the builder's choice.

## Open questions

Each is settled here with the simplest option, so nothing waits on an answer.

From the order:

1. **When a chosen sleep begins.** The waking moon ends in the normal order and the sleep begins after step 8. If sleep is also forced that moon, there is one sleep.
2. **Two endings at once.** Destroyed, Ataraxia, all six, time.
3. **When endings are checked.** Outside a moon end, as soon as an action or choice is resolved and before a new event is shown. Inside it, at step 7. A destroyed lord is shown no further event.
4. **Rolls.** One draw from 1 to 100 per roll, and none when nothing is uncertain. The limits of 5 and 95 apply to rolls the lord makes, not to the background chances of rumour, discovery and losing Tether.

Chosen by the analyst:

5. **Tether 0 inside a moon end.** The sleep is meant to come "at once", yet the moon's steps are fixed. Here steps 2 to 6 still run, and at step 7 the lord is shown no event. Otherwise `mirror_night` could give back the Tether that had already run out.
6. **Events at the end of the 36th moon** are shown before time runs out, because step 7 puts events before the ending.
7. **Hunters and fading.** Settled by the owner on 2027-01-01: hunters are judged before Suspicion fades.
8. **A forced sleep is not cancelled** by Blood gained later in the same moon end.
9. **Events during a sleep.** None is asked for until the lord wakes. Then the due ones are shown before the new moon's first action.
10. **The closing date** is the month about to begin when the game ends at step 7, and the current month otherwise. For Ataraxia it is the date of falling asleep.
11. **When a waking moon counts as ended.** In step 5, with the calendar, so a lord destroyed at step 6 has that moon counted.
12. **The facts in the closing account** (R16) are a first choice. The owner may want others.
13. **Calls beyond the four the order names:** `account()`, `date()`, `snapshot()` and the field `pending_info`. The interface and the tests need them. `sleep_preview()` and the field `last_sleep` come from `stillness.md`, and the reason `bad_event_data` from `events.md`.
