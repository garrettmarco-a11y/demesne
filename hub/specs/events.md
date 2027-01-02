# Events and their data format

The ten "Capital E" events of Stage 1: when they come, what the player can
answer, what each answer does, and the file they live in. An event can be added
by changing only `assets/data/events.json`. `hub/decisions.md` wins over this file.
The texts, ids, effects and order come from `hub/reference/stage-1-events.md`.

Code: `scripts/sim/events.gd`, class `SimEvents`, a `RefCounted`. Data:
`assets/data/events.json`, which also holds the ending texts.

| Spec | What this spec takes from it |
|---|---|
| `time-and-moon.md` | when the engine asks for events, stopping and resuming, endings, calls, the log format |
| `lord-and-actions.md` | limits of the lord's numbers, how a chance and its parts are built, feeding to the death |
| `provinces.md` | held, the Grip a province needs, limits of Grip and people |
| `suspicion-and-hunters.md` | limits of Suspicion, wounds |
| `stillness.md` | length of a sleep, waking |
| `map.md` | province data |
| `play-screen.md` | how an event and an ending are drawn |

"List order" is the order of the Stage 1 provinces in
`assets/data/provinces.json`: now Dolj, Gorj, Mehedinți, Olt, Oltenia Plains,
Severin. "The home province" is the one with `home: true`. Steps are those of
the end of a moon in `time-and-moon.md`.

## What the player sees

- Play stops. A title, a short text and three choices appear. Nothing else can be done until one is chosen, and there is no way to decline.
- Each choice shows its text and its cost. If it has a check, it also shows the chance and the parts that add up to it, before the player chooses.
- A choice the lord cannot pay for is still shown, but cannot be chosen, and says why: "This costs 3 Food. You have 1."
- After the choice, the log says what was chosen, what was rolled, and what changed. If another event is due, it appears next.

## 1. When an event happens

### E1. Due

An event is **due** when all three are true at the moment the engine asks:

1. It has not happened in this game.
2. Its `checked` value (E3) includes the place where the engine is asking.
3. Its condition (E8) is true of the state **as it is now**.

Nothing remembers that a condition was true earlier. If Suspicion rises to 5 in
step 3 and fades to 4 in step 5, `the_priest` is not due in step 7. It can still
come later.

### E2. Once, and one at a time

- If several events are due, the first in the order of the data file is shown. The others wait.
- An event has happened from the moment it is **shown**. It is never shown again in that game, whatever is chosen.
- After each choice the engine checks the endings (not in step 4) and then asks again at the same place, with the state as the choice left it. So a choice can make another event due, and it can also make a waiting one no longer due.
- Showing an event draws nothing and changes no number.

### E3. Where events are checked

The engine asks at four places. `checked` in the data says which of them count.

| Place | When | `"any"` | `"step_7"` | `"step_4"` |
|---|---|---|---|---|
| `action` | After every action, and again after each event answered there | yes | no | no |
| `step_4` | Step 4 of the end of a waking moon | no | no | yes |
| `step_7` | Step 7 of the end of a waking moon | yes | yes | no |
| `waking` | After waking from a sleep, before the new moon's first action | yes | no | no |

- `"step_4"` is for events tied to a date. Only `gates_of_trajan` uses it.
- `"step_7"` is for something that is true only of a moon that has ended. Only `the_starving` uses it.
- The other eight use `"any"`.

What follows from this:

| Cause | Checked |
|---|---|
| An action, including the third of a moon | After that action, before the moon ends |
| Steps 1 to 6: hunger, income, rumour, `gates_of_trajan`, fading, hunters | At step 7 |
| The result of another event | At once, at the same place. After `gates_of_trajan` only other dated events are asked for; anything else it caused waits for step 7 |
| Something that happened during a sleep, or waking itself | At `waking`. Nothing is asked during the sleep |

Endings are checked first at every place but `step_4`, so an event is not shown
if the game has just ended (`time-and-moon.md`).

### E4. State

`SimEvents` keeps two things that change during a game. `new_game` empties both,
and both are in the engine's `snapshot()`.

| Field | Meaning |
|---|---|
| `happened` | Array of event ids, in the order shown. A test makes an event quiet by adding its id |
| `last_kill_province` | Id of the province of the latest successful `hunt_kill`, or `""`. The engine sets it in the same action, before events are checked |

The open event and "that province" are in the engine's `pending_info`.

## 2. Answering

### E5. Checks

Chance = 40 + 5 × attribute + modifier, then kept within 5 and 95.

The parts, in order, are `Base`, the attribute with its value (`Soul 5`), and
`This choice` for the modifier. A part worth 0 is listed, and a limit adds its own
part, as `lord-and-actions.md` says. The shared function described there is used.
Nothing else affects the chance: not Blood, not a wound, not fortification.

| Choice | Lord | Parts | Chance |
|---|---|---|---|
| `the_priest`, Answer him truthfully | Starting lord | 40 + 25 (Soul 5) − 10 | **55** |
| `first_death`, Leave them for the wolves | Starting lord | 40 + 25 (Mind 5) + 10 | **75** |
| `pecheneg_riders`, Walk into their camp at night | Starting lord | 40 + 25 (Body 5) + 0 | 65 |
| `the_rival`, Answer it | Mind 8 | 40 + 40 − 10 | 70 |
| `first_death`, Leave them for the wolves | Mind 10 | 40 + 50 + 10 = 100, At most 95: −5 | 95 |

A roll is one `rng.randi_range(1, 100)`, a success if it is equal to or below the
chance. A choice without a check always works: it draws nothing, its `chance` is
-1 and its `parts` are `[]`.

### E6. Costs

- A cost is an amount of `iron`, `food` or `blood`. The lord must have all of it. Having exactly enough is enough: 1 Blood can be spent at Blood 1.
- A choice whose cost cannot be paid is unavailable. If it has several costs, the first one in the data that cannot be paid gives the reason.
- A cost is paid whether or not the check succeeds.
- A loss listed under an effect is not a cost. "-1 Tether" never makes a choice unavailable, even at Tether 1.
- Every event has at least one choice without a cost. The loader insists on it (E13), so the player can always answer.

| Reason id | Text |
|---|---|
| `not_enough_iron` | "This costs {n} Iron. You have {iron}." |
| `not_enough_food` | "This costs {n} Food. You have {food}." |
| `not_enough_blood` | "This costs {n} Blood. You have {blood}." |

Choosing an unavailable choice is refused as `time-and-moon.md` says: nothing
changes, nothing is drawn, and the event stays open. `choose` works out
availability and chance again from the state at that moment, with the same code
that filled `pending_info`. In play the two are always equal, since nothing can
change while an event is open; a test may set the state in between.

### E7. What `choose` does, in order

1. Work out the provinces that every target (E10) in this choice stands for. They stay fixed for the whole choice.
2. Pay the costs, in data order.
3. If there is a check, make the roll against the chance that was shown. A failure uses the `failure` effects. In every other case use `success`.
4. Apply the effects one by one, in data order. `every_held` goes through its provinces in list order.
5. Hand back to the engine, which records the choice, checks the endings and asks for the next event.

All the effects are applied even if one of them has made an ending true.

## 3. Conditions, effects and targets

These lists are complete. The rules code knows the types, never an event's id.

### E8. Condition types

An event has exactly one condition.

| `type` | Other keys | True when |
|---|---|---|
| `date` | `year`, `month` | The moon now ending is that month of that year. August 986 is 986 and 8. Only with `checked` `"step_4"` |
| `killed` | `at_least` | `reign.killed`, the number of successful `hunt_kill`, is at least that |
| `held` | `at_least` | At least that many provinces are held. The home province counts |
| `suspicion` | `at_least` | Any province, held or not, has at least that much Suspicion |
| `value` | `name`, and either `at_least` or `at_most` | The number called `name` is at least, or at most, that. Names: `body`, `mind`, `soul`, `blood`, `tether`, `starving_moons`, `iron`, `food` |
| `slept` | `at_least` | `reign.longest_sleep` is at least that. It counts only moons that really passed, and is brought up to date on waking, before events are asked for |

Only `hunt_kill` counts as feeding to the death. A death told in an event, such
as the priest's, does not count.

### E9. Effect types

| `type` | Other keys | Meaning |
|---|---|---|
| `change` | `what`, `amount` | Add `amount` to `body`, `mind`, `soul`, `blood`, `tether`, `iron` or `food` |
| `change_province` | `what`, `target`, `amount` | Add `amount` to `grip`, `suspicion` or `people` in each province the target stands for |
| `wound` | none | The lord is wounded, by the same function as for hunters |

`amount` is a whole number, not 0, and may be negative. "Nothing" is an empty
list.

### E10. Targets

| `target` | Provinces |
|---|---|
| `that_province` | The province where the event's cause took place: `last_kill_province` when the event was shown. Only for events with the condition `killed` |
| `home` | The home province |
| `highest_suspicion` | The one province with the highest Suspicion, held or not. If several are equal, the first in list order, the same rule as for hunters |
| `every_held` | Every province held, the home province included |
| `weakest_held` | Among the held provinces other than the home province, the one with the least Grip above what it needs to be held. If several are equal, the first in list order. If there is none, no province |

If a target stands for no province, that effect does nothing and logs nothing.
Other effects of the choice still happen.

Example: Dolj has Grip 7 and needs 5, Mehedinți has 8 and needs 7. They are 2 and
1 above. The weakest is Mehedinți, though Dolj has less Grip.

### E11. Limits

Every change goes through the function of the spec that owns the number, and
stops at that number's limit. What passes the limit is lost.

- Tether can rise to 10 through events; the limit of 7 is only for meditation.
- The home province's Grip never falls below 9. No other Grip falls below 0.
- People do not fall below 1. Iron and Food have no upper limit.

**The lord is already Wounded.** `wound` destroys them, as any second wound does
(`suspicion-and-hunters.md`). The remaining effects are applied, and then the game
ends with `ending_destroyed`.

**Tether becomes 0.** The remaining effects are applied. The ending is
`ending_sleep`. After an action, on waking and in step 7 it comes before any other
event is shown. In step 4 the moon end runs on to step 7 first.

**Who holds a province changes.** Held is worked out from Grip, so it changes at
once.

- A province that falls below what it needs is lost, and the note `province_lost` follows the `grip` change in the log. It keeps its remaining Grip, its people and its Suspicion. Events that have happened stay so.
- A province that reaches what it needs is held, and the note `province_gained` follows the `grip` change. It counts when the engine asks again. This can make `second_province` due, or be the sixth province and end the game with `ending_demesne`.
- Targets were fixed at the start of the choice. When "Let them take what they want" costs the weakest province its hold, the 15 people are still taken from that same province.

## 4. The data file

### E12. Format

`assets/data/events.json` is one object with exactly two keys: `events`, an array
in the order in which due events are shown, and `endings`.

**An event.** All keys are required.

| Key | Type | Meaning |
|---|---|---|
| `id` | String | Lower-case letters, digits and `_`, starting with a letter. Used nowhere else in the file |
| `title` | String | Shown as the heading |
| `text` | String | Shown under it |
| `checked` | String | `"any"`, `"step_7"` or `"step_4"` (E3) |
| `condition` | Object | `type` and the keys of that type (E8) |
| `choices` | Array | Exactly three choices. The position, from 0, is the index for `choose` |

**A choice.**

| Key | Required | Meaning |
|---|---|---|
| `text` | yes | Shown on the choice |
| `check` | no | `{"attribute": "body", "mind" or "soul", "modifier": whole number}`. Both keys are required. Leave `check` out for a choice that always works |
| `costs` | no | Array of `{"what": "iron", "food" or "blood", "amount": 1 or more}`, each `what` at most once. Left out means no cost |
| `success` | yes | Array of effects (E9). May be empty |
| `failure` | only with `check`, and then always | Array of effects. May be empty |

**Endings.** `endings` maps each of the four ending ids to its text. `{year}` in an
ending text is replaced by `year` from the engine's `account()`, as plain digits.
For `ending_sleep` that is the year the lord fell asleep. `{year}` is the only
thing replaced, and event texts may not contain `{` or `}`. The headings of the
endings are not in this file: Ataraxia is a display name and comes from
`assets/data/names.json`.

Two complete events and the endings, as a valid file:

```json
{
  "events": [
    {
      "id": "gates_of_trajan",
      "title": "News from the South",
      "text": "A pedlar says the Bulgarians have broken the Emperor's army in a mountain pass. Armed men are walking home by every road.",
      "checked": "step_4",
      "condition": {"type": "date", "year": 986, "month": 8},
      "choices": [
        {
          "text": "Take in the deserters",
          "check": {"attribute": "mind", "modifier": 0},
          "costs": [{"what": "food", "amount": 2}],
          "success": [{"type": "change", "what": "iron", "amount": 4}],
          "failure": [{"type": "change_province", "what": "suspicion", "target": "home", "amount": 2}]
        },
        {
          "text": "Feed on the stragglers",
          "success": [
            {"type": "change", "what": "blood", "amount": 2},
            {"type": "change", "what": "tether", "amount": -1}
          ]
        },
        {
          "text": "Bar the gate",
          "success": []
        }
      ]
    },
    {
      "id": "pecheneg_riders",
      "title": "Riders from the East",
      "text": "Pecheneg horsemen are camped on your border. They want tribute, or a reason to leave.",
      "checked": "any",
      "condition": {"type": "held", "at_least": 3},
      "choices": [
        {
          "text": "Pay them",
          "costs": [{"what": "iron", "amount": 5}],
          "success": []
        },
        {
          "text": "Walk into their camp at night",
          "check": {"attribute": "body", "modifier": 0},
          "success": [
            {"type": "change", "what": "blood", "amount": 3},
            {"type": "change_province", "what": "suspicion", "target": "every_held", "amount": -1}
          ],
          "failure": [{"type": "wound"}]
        },
        {
          "text": "Let them take what they want",
          "success": [
            {"type": "change_province", "what": "grip", "target": "weakest_held", "amount": -1},
            {"type": "change_province", "what": "people", "target": "weakest_held", "amount": -15}
          ]
        }
      ]
    }
  ],
  "endings": {
    "ending_demesne": "From the mountains to the river, every hearth is lit by your leave. You are not finished. You have only stopped being hungry.",
    "ending_time": "Thirty-six moons. You know the names of their children now, and which of them will be buried by the time you learn the next.",
    "ending_destroyed": "They were afraid of you, and they came anyway. You had forgotten people could do that.",
    "ending_sleep": "You close your eyes in the year {year}. When you open them there is a road through your hall, and lights on it that are not fire."
  }
}
```

### E13. A badly formed file

The file is checked in full when it is loaded, before a game can start.

- Every problem is reported, not only the first. Each is one line: the file name, where, and what is wrong.
  - `events.json: events[3] (the_priest).choices[0].check.attribute: "souls" is not one of body, mind, soul`
  - `events.json: line 41: ` followed by the JSON parser's own message. If the file is not valid JSON this is the only line.
  - `events.json: cannot be opened`
- If there is any problem, **nothing** from the file is used. No event is skipped or guessed at.
- Loading from the file also prints each line with `push_error`.
- `new_game` is then refused with the reason `bad_event_data`, and the lines are in `SimEvents.errors`. The interface shows them where the game would start. It does not crash.

What is a problem:

| Group | Problem |
|---|---|
| Shape | A required key is missing; a value has the wrong type; **a key is not in E8, E9 or E12** (this catches misspelt keys); an unknown `checked`, condition type, effect type, target, `what`, `name` or attribute |
| Numbers | A number that is not whole; an effect `amount` of 0; a cost below 1; `at_least` below 1; `at_most` below 0; `month` outside 1 to 12. Godot reads JSON numbers as floats, so 2.0 counts as whole and is turned into an int |
| Ids | A repeated event id; an id with other characters than E12 allows; an id that the log already uses as a `why` (an action id, `hunters`, or one of the words listed in `time-and-moon.md`) |
| Pairs | `date` without `"step_4"`, or `"step_4"` without `date`; `value` with both or neither of `at_least` and `at_most`; `failure` without `check`, or `check` without `failure`; `that_province` in an event whose condition is not `killed` |
| Choices | Not exactly three; no choice without a cost; the same `what` twice in `costs` |
| Texts | An empty title, text or ending; `{` or `}` in an event's words; in an ending text, any brace other than in `{year}` |
| Endings | One of the four missing, or an id that is not one of the four |

### E14. Calls

The engine holds one `SimEvents` in its field `events` and loads the real file
when it is created. `new_game` empties the fields in E4 but does not load the file
again, so a test can load other data into `engine.events` before `new_game`. The
engine is passed in and never stored, so the two objects do not keep each other
alive.

| Call | Does |
|---|---|
| `load_file(path: String) -> Array` | Reads, checks and keeps the file. Returns `errors`, empty if all is well |
| `load_text(text: String) -> Array` | The same from a string, and prints nothing |
| `next_due(engine, place: String) -> String` | The id of the first due event at that place (E3), or `""`. Changes nothing |
| `open(engine, id: String) -> Dictionary` | Marks the event as happened, logs it, and returns `pending_info` |
| `choices(engine, id: String) -> Array` | The choices of that event in the form used in `pending_info`, worked out from the state now. Changes nothing |
| `resolve(engine, index: int)` | Parts 1 to 4 of E7 |
| `event(id: String) -> Dictionary` | A copy of the event's data, for the interface: title, texts, costs |
| `ending_text(ending_id: String, year: int) -> String` | The text with `{year}` filled in |

`pending_info`, and the form of a choice in it, are in `time-and-moon.md`. Its
`province` is "that province" for the condition `killed`, and `""` for all others.

Two numbers go in `SimBalance`: `EVENT_CHECK_BASE` 40 and
`EVENT_CHECK_PER_ATTRIBUTE` 5. The limits are the shared `CHANCE_MIN` and
`CHANCE_MAX`. Modifiers, costs, amounts and conditions are in the data.

## 5. The ten events

In this order in the file. Titles and texts are copied exactly from
`hub/reference/stage-1-events.md`.

### E15. Conditions

| # | Id | Title | `checked` | Condition |
|---|---|---|---|---|
| 1 | `gates_of_trajan` | News from the South | `step_4` | `date`, `year` 986, `month` 8 |
| 2 | `first_death` | The First One | `any` | `killed`, `at_least` 1 |
| 3 | `second_province` | A Second Hearth | `any` | `held`, `at_least` 2 |
| 4 | `the_priest` | The Priest at the Door | `any` | `suspicion`, `at_least` 5 |
| 5 | `the_steward` | The Steward Asks | `any` | `value`, `name` `iron`, `at_least` 10 |
| 6 | `mirror_night` | No One You Know | `any` | `value`, `name` `tether`, `at_most` 4 |
| 7 | `the_starving` | What Hunger Says | `step_7` | `value`, `name` `starving_moons`, `at_least` 1 |
| 8 | `pecheneg_riders` | Riders from the East | `any` | `held`, `at_least` 3 |
| 9 | `waking_strange` | A Change of Voices | `any` | `slept`, `at_least` 12 |
| 10 | `the_rival` | A Letter Without a Seal | `any` | `held`, `at_least` 4 |

`gates_of_trajan` never comes if August 986 was slept through.

`the_starving` looks at `starving_moons` as step 1 left it. Blood lost to hunters
in step 6 does not make it due, and Blood gained in step 4 does not prevent it.

### E16. Choices

Each effect is `what amount`, followed by its target if it is a
`change_province`. "Nothing" is `[]`. A dash means the key is left out. "Start" is
the chance for the starting lord.

| Event | Index | Choice | Check | Start | Costs | Success | Failure |
|---|---|---|---|---|---|---|---|
| `gates_of_trajan` | 0 | Take in the deserters | `mind` 0 | 65 | `food` 2 | `iron` +4 | `suspicion` +2 `home` |
| | 1 | Feed on the stragglers | – | – | – | `blood` +2, `tether` -1 | – |
| | 2 | Bar the gate | – | – | – | nothing | – |
| `first_death` | 0 | Bury them with the proper words | `soul` 0 | 65 | – | `tether` +1 | `suspicion` +1 `that_province` |
| | 1 | Leave them for the wolves | `mind` +10 | **75** | – | `suspicion` -1 `that_province` | `suspicion` +1 `that_province` |
| | 2 | Leave them where they will be found | – | – | – | `grip` +1 `that_province`, `suspicion` +2 `that_province` | – |
| `second_province` | 0 | Ask for iron | – | – | – | `iron` +4 | – |
| | 1 | Ask for grain | – | – | – | `food` +4 | – |
| | 2 | Ask for nothing | – | – | – | `suspicion` -1 `every_held` | – |
| `the_priest` | 0 | Answer him truthfully | `soul` -10 | **55** | – | `suspicion` -3 `highest_suspicion`, `tether` +1 | `suspicion` +2 `highest_suspicion` |
| | 1 | Give to his church | – | – | `food` 3 | `suspicion` -2 `highest_suspicion` | – |
| | 2 | See that he does not walk down again | – | – | – | `blood` +2, `tether` -1, `suspicion` +1 `highest_suspicion` | – |
| `the_steward` | 0 | Let them rest, with land | – | – | `iron` 3 | `tether` +1 | – |
| | 1 | Keep them working | – | – | – | `iron` +2 | – |
| | 2 | Give them a little of your blood | – | – | `blood` 1 | `mind` +1 | – |
| `mirror_night` | 0 | Sit with it until dawn is close | `soul` 0 | 65 | – | `tether` +1 | nothing |
| | 1 | Let her go | – | – | – | `body` +1, `tether` -1 | – |
| | 2 | Have someone paint her as you describe | – | – | `iron` 3 | `tether` +1 | – |
| `the_starving` | 0 | Drink from the livestock | – | – | `food` 2 | `blood` +1 | – |
| | 1 | Drink from a servant who offers | `mind` 0 | 65 | – | `blood` +2 | `blood` +2, `tether` -1 |
| | 2 | Endure | `soul` 0 | 65 | – | `soul` +1 | `tether` -1 |
| `pecheneg_riders` | 0 | Pay them | – | – | `iron` 5 | nothing | – |
| | 1 | Walk into their camp at night | `body` 0 | 65 | – | `blood` +3, `suspicion` -1 `every_held` | `wound` |
| | 2 | Let them take what they want | – | – | – | `grip` -1 `weakest_held`, `people` -15 `weakest_held` | – |
| `waking_strange` | 0 | Learn how they speak now | – | – | – | `mind` +1 | – |
| | 1 | Correct them | `body` +10 | 75 | – | `grip` +1 `every_held` | `suspicion` +1 `every_held` |
| | 2 | Listen a while before you go down | – | – | – | `suspicion` -2 `every_held` | – |
| `the_rival` | 0 | Burn it | – | – | – | nothing | – |
| | 1 | Answer it | `mind` -10 | 55 | – | `iron` +5, `food` +5 | `grip` -2 `weakest_held` |
| | 2 | Hang it where visitors will see | `soul` 0 | 65 | – | `grip` +1 `every_held` | `suspicion` +1 `every_held` |

Eleven choices have a check and nineteen do not, so there are 41 outcomes.

## 6. The log

The entries are in the format of `time-and-moon.md`. For one event, in order:

1. When it is shown: the note `event_shown`, with the event id as `why` and "that province", or `""`, as `province`.
2. One `change` entry for each cost.
3. If there is a check, one `roll` entry with its chance, the number rolled and whether it succeeded. Its `province` is the same as in 1.
4. One `change` entry for each number an effect changed, with the province if it has one. A wound is logged as `suspicion-and-hunters.md` says. If a `grip` change makes a province held, or makes it stop being held, the note `province_gained` or `province_lost` comes straight after that change, with the same province (`time-and-moon.md`, R20).

Each has the event id as `why`. A change that a limit reduced to nothing has no
entry.

The interface makes the sentences. What was chosen is in `reign.events`, where an
event id appears at most once, so no entry is needed for it.

| Happening | What the player reads |
|---|---|
| Shown and answered | "{title}: {choice text}." |
| The roll | "It works ({chance}%, rolled {roll})." or "It fails ({chance}%, rolled {roll})." |
| A change | "{name} {change}, now {now}." For a province: "{province}: {name} {change}, now {now}." |
| A province gained or lost | The sentence for the note in `provinces.md` section 8 |
| No number changed | "Nothing changes." |

Example:

```
The Priest at the Door: Answer him truthfully.
It works (55%, rolled 40).
Gorj: Suspicion -3, now 2.
Tether +1, now 8.
```

## 7. Worked examples

**Two events due at once.** June 986, the starting lord with 10 Iron and Severin
at Suspicion 5. The player waits.

- `the_priest` and `the_steward` are both due. The priest is earlier in the file and is shown. "Give to his church" is unavailable: "This costs 3 Food. You have 0."
- `choose(2)`: Blood 2 to 4, Tether 7 to 6, Severin's Suspicion 5 to 6. No draw.
- The engine asks again. Iron is still 10, so the same call returns with `the_steward` open.
- `choose(1)`: Iron 10 to 12. Nothing else is due. Two actions are left.

**One kill, two events.** June 986, Tether 5. The player feeds to the death in
Gorj and succeeds.

- Blood 2 to 5, Gorj's Suspicion 0 to 2, its people 100 to 99, Tether 5 to 4.
- `first_death` and `mirror_night` are both due. `first_death` is shown, with Gorj as "that province".
- The player buries them: chance 65.
  - Roll 80 fails: Gorj's Suspicion 2 to 3. Tether is still 4, so `mirror_night` is shown next.
  - Roll 30 succeeds: Tether 4 to 5. `mirror_night` is **no longer due**. It has not happened, and comes the next time Tether is 4 or lower at a check.
- With either of the other two choices Tether stays 4, and `mirror_night` follows.

**An event that causes another.** Only Severin is held; Gorj has Grip 8 and needs
9. The player kills in Gorj and leaves the body where it will be found. Gorj's
Grip is 9 and it is held. `second_province` is due at once.

**`pecheneg_riders` when already Wounded.** The chance to walk into their camp is
still 65; a wound does not change it.

- Roll 65: Blood +3, and 1 less Suspicion in every held province. The lord stays Wounded.
- Roll 66: destroyed. The game ends with `ending_destroyed` and no other event is shown.
- Paying them, or letting them take what they want, carries no such risk.

**The weakest province when only Severin is held.** `weakest_held` stands for no
province. "Let them take what they want" changes nothing and logs no change, and
Severin is never taken in its place. In ordinary play `pecheneg_riders` and
`the_rival` come while at least three and four provinces are held, so this is
met only in tests and in events added later.

**`waking_strange` after a sleep that was cut short.** What counts is how long the
lord slept, not how long the sleep should have been.

- Tether 2, a sleep of 60 moons, discovered in the 11th: 11 moons passed. It is not due. It has not happened, and a later sleep can bring it.
- The same, discovered in the 12th: 12 moons passed. It is due on waking, if the lord survived.
- Two sleeps of 6 moons do not add up to a year.

## 8. Other edge cases

- **The third action causes an event.** It is answered with `actions_left` 0, before step 1.
- **The action that takes the sixth province also kills for the first time, or makes another event due.** The game ends; no event is shown.
- **`gates_of_trajan` brings Iron to 10.** `the_steward` comes at step 7 of the same moon end.
- **An event at the end of the 36th waking moon.** It is shown and counts, and then time runs out.
- **Blood at 5.** "Feed on the stragglers" gains nothing and still costs 1 Tether.
- **The steward at Blood 1.** The third choice can be paid, and leaves Blood 0. `starving_moons` does not change until the next step 1.
- **Suspicion at 10 through an event.** Hunters come at the next step 6, not at once.
- **`first_death` in a province not held.** The Grip and Suspicion go to that province all the same.
- **Two provinces share the highest Suspicion.** The first in list order is taken. Afterwards the other may be at 5 or more; the priest still comes only once.

## 9. Tests

Headless, in `tests/test_events.gd`, run by `tests/run_tests.gd`. They use the
helpers in the Tests section of `time-and-moon.md`: `rng_for(ranges)` finds a seed
whose draws fall in the ranges given, and draws are counted by comparing
`rng.state`. "Quiet but X" puts every event id except X in `happened`. To hold a
province, set its Grip to what `provinces.md` requires. Unless a row says
otherwise, a test starts with `new_game`, uses the real data, and sets `blood` to 5
before a moon ends so that step 1 draws nothing.

### Every choice of every event

One test goes through all 41 outcomes: each choice without a check once, and each
choice with a check once for success and once for failure. For each outcome:

1. Start a new game, quiet but this event, and make it due:

| Condition | Set up and do |
|---|---|
| `date` | `months_passed` and `waking_moons_ended` 2, `blood` 5; three waits |
| `killed` | `hunt_kill` in Gorj, draw `[1, 65]` |
| `held` | Hold provinces from the list until the number is reached; one wait |
| `suspicion` | That much Suspicion at home; one wait |
| `value` with `checked` `"any"` | That value; one wait |
| `value` with `checked` `"step_7"` | `blood` 1, `starving_moons` 0; three waits, draw `[11, 100]` |
| `slept` | `tether` 3, `blood` 5, no Suspicion anywhere; `stillness` |

2. Check that this event is open, and was not open earlier.
3. Now set the state so that no limit gets in the way: all attributes 5, `blood` 2, `tether` 5, `iron` 20, `food` 20, not Wounded. Hold exactly Severin with Grip 10, Dolj with Grip 7 and Mehedinți with Grip 8. Gorj has Grip 2. Suspicion is 6 in Gorj and 4 everywhere else. People are 100 everywhere.
4. Set the seed so that the first draw is in `[1, chance]` for success or `[chance + 1, 100]` for failure, and call `choose`.
5. Take the entries in the result whose `why` is the event id. They must be exactly the costs, the roll if there is a check, and the effects in E16, in that order, with the right province and the full amount. One outcome also has a note: when "Answer it" in `the_rival` fails, Mehedinți falls from Grip 8 to 6 and is lost, so the note `province_lost` for `mehedinti` comes straight after its `grip` change. In no other outcome is a province gained or lost. Exactly one draw was made with a check, none without. `reign.events` ends with this event and index.

With that state `that_province` and `highest_suspicion` are Gorj, `weakest_held` is
Mehedinți, and `every_held` is Dolj, Mehedinți, Severin in that order. Only entries
of the event are compared, because the same call may go on to move the calendar.

The expected outcomes are written out in the test from E16. They are **not** read
from `events.json`, or a mistake in the data would pass.

### An event added with data alone

The test reads the real file, adds this event at the end of `events`, and gives the
result to `engine.events.load_text` before `new_game`:

```json
{
  "id": "test_granary",
  "title": "A Full Granary",
  "text": "There is more grain than the hall can eat.",
  "checked": "any",
  "condition": {"type": "value", "name": "food", "at_least": 6},
  "choices": [
    {
      "text": "Feast the village",
      "costs": [{"what": "food", "amount": 4}],
      "success": [{"type": "change_province", "what": "suspicion", "target": "every_held", "amount": -1}]
    },
    {
      "text": "Sell it",
      "check": {"attribute": "mind", "modifier": 5},
      "success": [{"type": "change", "what": "iron", "amount": 3}],
      "failure": [{"type": "change_province", "what": "suspicion", "target": "highest_suspicion", "amount": 1}]
    },
    {"text": "Keep it", "success": []}
  ]
}
```

Expect: no errors. With `food` 5, a wait opens nothing. With `food` 6, a wait opens
`test_granary`, with its title from `event()`. "Sell it" shows 70, and a draw in
`[1, 70]` gives 3 Iron. It does not come a second time. No script is changed for
this test.

### Other cases

| # | Rules | Set up | Do | Expect |
|---|---|---|---|---|
| V1 | E12, E15, E16 | | Load the real file | No errors. Ten events with the ids, order, `checked` and conditions of E15; three choices each; the titles and texts of the reference file, written out in the test |
| V2 | E1, E4 | | `new_game` | `happened` empty, `last_kill_province` `""`, `pending` `""`, no draws |
| V3 | E2 | `iron` 10, home Suspicion 5 | One wait, `choose(2)`, `choose(1)` | The first worked example, every value; `actions_left` 2; no draws |
| V4 | E2, E7 | `tether` 5; draws `[1, 65]`, `[66, 100]` | `hunt_kill` in Gorj, `choose(0)` | `first_death` with `province` `gorj`, then `mirror_night`. Gorj Suspicion 3, Tether 4 |
| V5 | E1, E2 | As V4 with draws `[1, 65]`, `[1, 65]` | The same, then set `tether` 4 and wait | After `choose`: Tether 5, `pending` `""`, `mirror_night` not in `happened`. After the wait it is open |
| V6 | E2, E11 | Gorj Grip 8; draw `[1, 65]` | `hunt_kill` in Gorj, `choose(2)` | Gorj Grip 9, Suspicion 4, the note `province_gained` for `gorj` with `why` `first_death` straight after the `grip` change, and `second_province` open |
| V7 | E1 | `months_passed` and `waking_moons_ended` 2, home and Dolj held, Dolj Suspicion 4; quiet but `the_priest`; draws `[1, 15]`, `[16, 100]` | Three waits | Dolj reached 5 and faded to 4: no event, not in `happened` |
| V8 | E3 | `months_passed` and `waking_moons_ended` 2, `iron` 4; quiet but `gates_of_trajan` and `the_steward`; `food` 2 | Three waits, draw `[1, 65]`, `choose(0)` | `gates_of_trajan` at `step` 4 with Iron 7; then Iron 11 and `the_steward` at `step` 7 with `months_passed` 3 |
| V9 | E3 | `starving_moons` 1, `blood` 2; quiet but `the_starving` | One wait; two more | Not open after the first. Not open at the end of the moon, where the count returned to 0 |
| V10 | E15 | `blood` 2, home Suspicion 10; quiet but `the_starving`; draw `[56, 100]` | Three waits, `choose(0)` to the hunters | Blood 0, `the_starving` not open |
| V11 | E5 | `first_death` and `the_priest` open in turn, starting lord | Read `pending_info` | 65, 75, -1 and 55, -1, -1. Parts as in E5, adding up to the chance |
| V12 | E5 | `first_death` open, Mind 10 before it opened. Then, in a new game, the test event above with the modifier of "Sell it" at -80, `food` 6 | Read `pending_info` | 95 with the last part `At most 95`, -5. Then 5 with the last part `At least 5`, +20 |
| V13 | E5 | `the_priest` open; roll exactly 55, again exactly 56 | `choose(0)` | Success; failure |
| V14 | E6 | For each of the seven choices with a cost: the event open, then the number it costs set to one less than the cost | `choices()`, then `choose` that index | Unavailable, with the reason of E6. Refused with that reason and equal snapshots, the event still open. With exactly the cost it is available |
| V15 | E6 | `food` 2, `gates_of_trajan` open; draw `[66, 100]` | `choose(0)` | Available. Food 0, home Suspicion +2, no Iron from the event |
| V16 | E6 | Each event open, with `iron` and `food` 0 and `blood` 0 where its condition allows | Read `pending_info` | At least one choice is available |
| V17 | E11 | `wounded` true, three provinces held; quiet but `pecheneg_riders` and `the_steward`; `iron` 10 | One wait. `the_steward` opens first: `choose(1)`. Then `choose(1)`, draw `[66, 100]` | `destroyed`, `ending_destroyed`. With `[1, 65]` instead: Blood up, still Wounded, the game goes on |
| V18 | E11 | `tether` 1, home Suspicion 5, `iron` 10; quiet but `the_priest` and `the_steward` | One wait, `choose(2)` | Tether 0, Suspicion 6, `ending_sleep`, `the_steward` never shown |
| V19 | E10, E11 | Home, Dolj (Grip 5) and Mehedinți (Grip 8) held; quiet but `pecheneg_riders` | One wait, `choose(2)` | Dolj is the weakest: Grip 4, people 85, no longer held. The entries of the event are `grip` -1, the note `province_lost` and `people` -15, all for `dolj`. Mehedinți unchanged |
| V20 | E10 | `pecheneg_riders` open; then every Grip but home's set to 0 | `choose(2)` | No change entries from the event. Home's Grip and people unchanged |
| V21 | E10 | Dolj and home held, both 2 above their need; then Mehedinți and Dolj both 1 above | The target function | Dolj; Dolj. Home is never the answer |
| V22 | E10 | Gorj and home Suspicion 5; quiet but `the_priest`; `food` 3 | One wait, `choose(1)` | Gorj 3, home 5 |
| V23 | E8 | `tether` 2, `blood` 5, `months_passed` 0, home Suspicion 9; quiet but `waking_strange`. Draws: `[10, 100]`; `[9, 100]` three times; `[8, 100]` three times; `[7, 100]` three times; `[6, 100]`; `[1, 5]`; `[1, 40]` | `stillness` | Discovered in the 12th moon asleep. `longest_sleep` 12, `waking_strange` open |
| V24 | E8 | As V23 without the `[6, 100]` | `stillness` | Discovered in the 11th. `longest_sleep` 11, no event, not in `happened` |
| V25 | E12 | | `ending_text` for the four ids with year 1036 | The texts of the reference file. `ending_sleep` contains "in the year 1036". No `{` in any |
| V26 | E13 | The real data with one thing broken, once for each problem in the E13 table, and text that is not JSON | `load_text` | At least one error, naming the place. No event is kept |
| V27 | E13 | Two separate mistakes in two events | `load_text`, then `new_game` | Two errors. `new_game` refused with `bad_event_data` |
| V28 | E13 | A path that does not exist | `load_file` | One error, "cannot be opened" |
| V29 | E1 to E11 | 20 games, seeds 1 to 20, random available actions and choices from a second seeded `rng`, at most 1,000 calls | After every call | No event is shown twice; at every event at least one choice is available; no number leaves its limits |
| V30 | E8 | | Read the text of every file in `scripts/sim/` | No event id, title or text from the data appears in it |

In V23 Suspicion fades in the 2nd, 5th, 8th and 11th moon asleep, which is why the
ranges change. A draw just above the chance means not discovered.

## Open questions

Each is settled here with the simplest option, so nothing waits on an answer.

From the order:

1. **Rolls.** One draw from 1 to 100 per roll, and none when nothing is uncertain. The limits of 5 and 95 apply to event checks, because the lord makes them.

Chosen by the analyst:

2. **A condition is judged as things are when it is checked.** The reference file says "first reaches" and "first falls". Here a value that reached the mark and went back before the check does not count, and burying the first victim well can put off `mirror_night`. The other way is to remember every mark once reached.
3. **`the_starving` is checked only at step 7,** since it is about a moon that has ended. Blood lost to hunters does not bring it. This answers the question left open in `suspicion-and-hunters.md`.
4. **A year of sleep means twelve moons that really passed,** in one sleep.
5. **Ties** for the highest Suspicion and for the weakest province go to the first in list order, as for hunters.
6. **Targets are fixed before anything changes,** so both losses in "Let them take what they want" fall on the same province.
7. **Costs are paid before the roll,** and are lost if it fails, as with binding.
8. **The priest's death does not count as feeding to the death.** Only the action does.
9. **Effects are not shown before the choice,** only costs and chances. This includes the risks: nothing warns that a choice could bring Tether to 0 or a second wound. The data is there if `play-screen.md` or the owner wants them shown.
10. **Exactly three choices,** as the game design says. The loader would be easy to loosen.
11. **One condition for each event.** None of the ten needs two.
12. **A bad file stops the game from starting,** instead of leaving out the bad event. The reason `bad_event_data` for `new_game` is listed in `time-and-moon.md` (R21).
13. **The form of a choice and of the log.** Settled by the owner on 2027-01-01: every spec uses the form of `time-and-moon.md` (R18 to R20), as this one does.
14. **The wording** of reasons, log lines and the part `This choice` is the analyst's and can be changed freely. If `play-screen.md` words a line differently, that wording is used.
