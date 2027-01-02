# Provinces, binding, income and growth

What it means to hold a province, how the lord binds one, what provinces pay
and how their people grow. The rules follow "Actions" and "Provinces" in
`hub/decisions.md`, which wins over this file.

The rules live in `scripts/sim/map.gd` (`SimMap`) and are driven by
`scripts/sim/engine.gd` (`SimEngine`). They need no scene. Every number is a
constant in `scripts/sim/balance.gd` (`SimBalance`), listed in section 9.

Other specs own these, and this one does not restate them:

| Subject | Spec |
|---|---|
| Order of a moon, calendar, actions left, the form of options, results and log entries, endings | `time-and-moon.md` |
| Attributes, Blood, Tether, and how a chance is split into parts | `lord-and-actions.md` |
| Suspicion limits, rumour, fading, bounty | `suspicion-and-hunters.md` |
| Loss of Grip during a sleep | `stillness.md` |
| Event conditions and effects | `events.md` |
| Province data, loading, drawing | `map.md` |

## 1. The six provinces

| Province | Id | Resource | Yield | Defence | Grip needed | Maximum Grip | Stage 1 neighbours |
|---|---|---|---|---|---|---|---|
| Dolj | `dolj` | food | 1 | 1 | 5 | 8 | Mehedinți, Olt, Oltenia Plains |
| Gorj | `gorj` | iron | 2 | 3 | 9 | 12 | Severin |
| Mehedinți | `mehedinti` | goods | 2 | 2 | 7 | 10 | Dolj, Oltenia Plains, Severin |
| Olt | `olt` | food | 1 | 1 | 5 | 8 | Dolj, Oltenia Plains |
| Oltenia Plains | `oltenia_plains` | food | 0 | 0 | 3 | 6 | Dolj, Mehedinți, Olt |
| Severin (home) | `severin` | iron | 3 | 3 | 9 | 12 | Gorj, Mehedinți |

- This is also the **province list order** (the order of the data file). Wherever
  this spec goes through provinces one by one, it uses this order.
- Grip needed and maximum Grip are computed from defence. They are not in the data.
- Neighbours that are not in Stage 1 are ignored everywhere in this spec.
- The home province is the one with `home: true`. Rules code never names a province.

At the start of a game every province has 100 people. The home province's Grip
equals its Grip needed (9); every other province's Grip is 0.

## 2. Grip and holding

**What the player sees.** The chosen province shows its Grip against what it
needs, for example "Grip 6 of 7", and whether it is held. `play-screen.md` owns
the layout.

**Rules**

1. Grip needed = 3 + 2 × defence.
2. Maximum Grip = Grip needed + 3.
3. Minimum Grip = 0. For the home province the minimum is its Grip needed, so
   Severin is never below 9 and is never lost.
4. A province is **held** when its Grip is equal to or above its Grip needed.
   Held is worked out each time it is asked for. It is never stored.
5. Every change to Grip, whatever its cause, goes through one function in
   `SimMap` that takes the province, the amount and the `why` of the log entry.
   It applies the limits, adds the log entries, and returns the amount really
   changed. Binding, events and sleep all use it.
6. A change stopped by a limit is cut short, not refused: +2 at one below the
   maximum gives +1.
7. When a change makes the province held, or makes it stop being held, the
   function adds the note `province_gained` or `province_lost` straight after the
   `grip` change, with the same `why` and the same `province` (`time-and-moon.md`,
   R20). The start of a game adds neither. The home province never has either.

### When a province becomes held

At the moment Grip reaches what is needed, the province counts as held for
everything: its neighbours come within reach, it pays at the next income, and it
counts in the number of provinces held. Whether that ends the game is for
`time-and-moon.md`; whether it starts an event is for `events.md`.

### When a province stops being held

At the moment Grip falls below what is needed:

| Changes at once | Does not change |
|---|---|
| It pays nothing at the next income | Its Grip: it keeps what is left and can be rebuilt from there |
| It no longer counts in the number of provinces held | Its people and its Suspicion |
| It makes no rumour of its own (`suspicion-and-hunters.md`) | Growth and the fading of Suspicion, which go on in every province |
| Its neighbours are no longer within reach because of it | Iron and Food already paid |
| It is itself within reach only if it borders a held province | Whether any other province is held |

Nothing is delayed to the end of the moon, and regaining it later takes effect at
once too.

### Losing the only link

Holding depends only on a province's own Grip. It never depends on a path back to
Severin.

- If a province that was the only link to another held province is lost, the far
  province **stays held**, still pays, and still brings its own neighbours within reach.
- The lost link borders the held province on either side of it, so it is still
  within reach and can be bound again.
- If the far province is then lost as well, it may go out of reach until a
  neighbour of it is held. It keeps its remaining Grip meanwhile.
- When several provinces lose Grip in the same step, each is judged on its own
  Grip, in list order. One loss never causes another.

## 3. Which provinces are within reach

A province is **within reach** when it is held, or when at least one of its Stage 1
neighbours is held. Binding works only within reach. Hunting and bounty use the
same test ("held or bordering"); their own specs own the rest of their rules.

- Reach is worked out when asked for, and never stored.
- It is one step only: a neighbour of a province that is merely within reach is not.
- Severin is always held, so Severin, Gorj and Mehedinți are always within reach.
  At the start of a game they are the only three.
- Gorj's one Stage 1 neighbour is Severin, so holding Gorj opens nothing new.

## 4. Binding

**What the player sees.** They choose a province, and see three ways to bind it.
Each shows its chance with its parts, its cost and what it will do, or the reason
it is unavailable. Under bargain there are two choices, pay Iron or pay Food.

| | `bind_fear` | `bind_bargain` | `bind_awe` |
|---|---|---|---|
| Attribute | Body | Mind | Soul |
| Cost, paid whether or not it works | none | 2 Iron or 2 Food | 1 Blood |
| Success | +2 Grip | +1 Grip | +2 Grip |
| Failure | nothing more | nothing more | +1 Suspicion there |
| Either way | +2 Suspicion there | nothing more | nothing more |
| At Tether 3 or lower | chance +10 | chance −10 | no change |

Arguments to `act`: `{"province": id}` for fear and awe, and
`{"province": id, "pay": "iron"}` or `{"province": id, "pay": "food"}` for
bargain. The player always makes the choice of payment, even when only one can be
afforded; the rules never pick for them.

A province that is already held can still be bound, up to its maximum Grip, as a
reserve against losing it. This includes Severin.

### Chance

Chance = 20 + 5 × attribute − 5 × defence, then +10 for fear or −10 for bargain
if Tether is 3 or lower, then held between 5 and 95.

The option reports these parts, in this order, and they always add up to the final
chance. Their form is that of `lord-and-actions.md` section 3.

| Label | Value | Listed |
|---|---|---|
| `Base` | +20 | always |
| The attribute with its value, such as `Body 5` | +5 × attribute | always |
| Defence with its value, such as `Defence 2` | −5 × defence | always, even when it is 0 |
| `low_tether` | +10 or −10 | only for fear and bargain at Tether 3 or lower |
| `At most 95` or `At least 5` | what was removed or added to stay within 5 and 95 | only when it is not 0 |

`low_tether` is an id, because rules code may not hold the display name of Tether.
Its words are `part.low_tether` in `assets/data/names.json`: "Low {term:tether}".

The chance and its parts are also reported when the option is unavailable, so
that the player can plan.

With Stage 1 data and attributes of at most 10 the chance cannot go above 80, so
the limit of 95 is never met in play. The rule still applies.

### Order of one attempt

1. Check the arguments and availability (section 5). If the call is refused, nothing
   changes: no cost, no draw, no action used, no log entry. Otherwise the action is
   used: `actions_left` falls by 1 (`time-and-moon.md`, R6).
2. Work out the chance, from the values before the cost is paid.
3. Pay the cost.
4. Draw once: `rng.randi_range(1, 100)`. It succeeds if the roll is equal to or
   below the chance. A bind always draws exactly once.
5. Log the roll.
6. Apply Suspicion: +2 for fear, or +1 for awe that failed.
7. On success, apply Grip. If the province is now held and was not, the note
   `province_gained` follows.
8. What comes after (event checks, the end of the moon) is for `time-and-moon.md`.

### Limits

- Fear or awe at one below the maximum gives +1 Grip. The full cost and the full
  Suspicion still apply.
- Suspicion stops at its own maximum (`suspicion-and-hunters.md`). Fear stays
  available in a province whose Suspicion is full.
- Awe with 1 Blood is allowed and leaves 0. `time-and-moon.md` says what follows
  at the end of the moon.
- Being Wounded or Starving does not change a binding chance.

## 5. When binding is unavailable

The first reason that applies, from the top, is the one given. The rules give the
id; the text is what the interface shows for it. `{province}` is the display name
from the data.

| # | Applies to | Reason id | Condition | Text the player sees |
|---|---|---|---|---|
| 1 | all three | `game_over` | The game is over | "The reign is over." |
| 2 | all three | `choice_pending` | `pending` is `"event"` or `"hunters"` | "Something is waiting for your answer first." |
| 3 | all three | `out_of_reach` | The province is not within reach | "Out of reach. {province} is not yours and borders nothing you hold." |
| 4 | all three | `grip_full` | Grip is at the maximum | "Your Grip on {province} is as strong as it can be ({grip})." |
| 5 | bargain | `not_enough_either` | Less than 2 Iron and less than 2 Food | "A bargain costs 2 Iron or 2 Food. You have {iron} Iron and {food} Food." |
| 6 | bargain | `not_enough_iron` | `pay` is `"iron"`, with less than 2 Iron | "Not enough Iron. A bargain costs 2 and you have {iron}." |
| 7 | bargain | `not_enough_food` | `pay` is `"food"`, with less than 2 Food | "Not enough Food. A bargain costs 2 and you have {food}." |
| 8 | awe | `not_enough_blood` | Blood is 0 | "Awe costs 1 Blood and you have none." |

- **Invalid calls.** A missing or unknown province, and for bargain a missing or
  unknown `pay`, is not a reason in this table. It is the invalid call `bad_args`
  (`time-and-moon.md`, R21), checked after rows 1 and 2 and before row 3. An
  unknown province is one that is not in Stage 1.
- An interface that has no province or payment yet says so itself, without asking the
  rules: "Choose a province first." or "Choose whether to pay in Iron or in Food."
  The play screen needs only the first (`reason.no_province`), because it has a
  button for each payment.
- Rows 1 and 2 stop every action in the game. The texts here are those for the three
  binds.
- Having no actions left is not a reason, because the moon ends as soon as the last
  one is spent.
- The costs in the texts come from `SimBalance`.
- In `options()`, each province has its own entry for each way, and bargain has one
  for each payment, so Iron can be available while Food is not.

## 6. Income

Income is step 2 of the end of a waking moon. There is none for a moon asleep.
`time-and-moon.md` says when the step runs. It uses no chance.

For each held province, in list order:

1. Extra = 1 for every full 50 people above 100. At 100 people or fewer it is 0;
   it is never negative.
2. Total = yield + extra.
3. An iron province pays the total in Iron, and a food province pays it in Food.
   A goods province pays half of each, and the odd one is Iron: Iron = the total
   halved and rounded up, Food = the total halved and rounded down. The split is
   made after the extra is added.

Each province is split by itself. The number of people is the number at that step,
so growth later in the same moon counts from the next income. Iron and Food have
no upper limit. Having few people never reduces the yield.

## 7. People and growth

1. Once a year, in the calendar step of a moon, awake or asleep, when
   `months_passed` divides by 12, every Stage 1 province grows, held or not.
   `time-and-moon.md` owns that step.
2. People gain 5% of their present number, and the gain is rounded down. Use whole
   numbers throughout: gain = people × 5 ÷ 100, rounded down. Do not multiply by
   1.05, because a fraction can round the wrong way.
3. A province never has fewer than **1** person. A loss that would go below is cut
   short at 1, and at 1 nothing changes. Every loss of people, from a hunt or an
   event, goes through one function in `SimMap` that applies the limits, as for Grip.
4. A province never has more than **1,000,000,000** people. Growth stops there.
   This only keeps very long games within what the computer can count. It takes
   333 years of growth from 100 people to reach it.

What a small population does:

- **Income:** the extra is 0 and the yield is paid in full, even with 1 person.
- **Growth:** with 19 people or fewer, 5% is less than one person, so the province
  does not grow again by itself. At 20 it gains 1 a year.

## 8. What the log says

The rules add entries in the form of `time-and-moon.md` (R20). The interface makes
the sentences. **If a limit means that nothing changed, there is no entry,** and no
sentence.

### Entries

**P** is the id of the province concerned. Entries are in the order given, each as
its kind, its `what` and its `province`. A roll has no `what`; the table gives its
`success`.

| Outcome | Entries, in order | `why` |
|---|---|---|
| Fear works | change `actions_left` `""`; roll (true) P; change `suspicion` P; change `grip` P | `bind_fear` |
| Fear fails | change `actions_left` `""`; roll (false) P; change `suspicion` P | `bind_fear` |
| Bargain works | change `actions_left` `""`; change `iron` or `food` `""`; roll (true) P; change `grip` P | `bind_bargain` |
| Bargain fails | change `actions_left` `""`; change `iron` or `food` `""`; roll (false) P | `bind_bargain` |
| Awe works | change `actions_left` `""`; change `blood` `""`; roll (true) P; change `grip` P | `bind_awe` |
| Awe fails | change `actions_left` `""`; change `blood` `""`; roll (false) P; change `suspicion` P | `bind_awe` |
| A province becomes held, any cause | straight after the `grip` change that did it: note `province_gained` P | the same as that change |
| A province stops being held, any cause | straight after the `grip` change that did it: note `province_lost` P | the same as that change |
| Income of an iron province | change `iron` P | `income` |
| Income of a food province | change `food` P | `income` |
| Income of a goods province | change `iron` P; change `food` P | `income` |
| Yearly growth | change `people` P, one for each province that grew, in list order | `growth` |
| People lost | change `people` P | that of the cause: `hunt_kill` or the event id |

- Costs and the lord's own numbers have `province` `""`. Income has the province that
  pays, also for Iron and Food.
- Income goes through the held provinces in list order, and has one change for each
  resource paid, Iron before Food. A province whose income is 0 has no entry. A goods
  province paying only 1 pays 1 Iron and has no `food` entry.
- A province that did not grow has no entry. If none grew there is none at all.

### Texts

The interface shows these for the entries. `{grip}`, `{people}` and `{suspicion}`
are the values after the change. Amounts are the amounts really changed after
limits. Every sentence names the province through its display name.

| Entry | Text |
|---|---|
| Bargain: change `iron` | "Iron -2: offered to {province} in bargain." |
| Bargain: change `food` | "Food -2: offered to {province} in bargain." |
| Awe: change `blood` | "Blood -1: spent to awe {province}." |
| Fear: roll, true | "{province} bends to fear. Rolled {roll}, needed {chance} or less." |
| Fear: roll, false | "{province} does not bend to fear. Rolled {roll}, needed {chance} or less." |
| Bargain: roll, true | "{province} takes your bargain. Rolled {roll}, needed {chance} or less." |
| Bargain: roll, false | "{province} keeps your gift and promises nothing. Rolled {roll}, needed {chance} or less." |
| Awe: roll, true | "{province} kneels in awe. Rolled {roll}, needed {chance} or less." |
| Awe: roll, false | "{province} is not awed. Rolled {roll}, needed {chance} or less." |
| Fear: change `suspicion` | "Suspicion in {province} +{n}, now {suspicion}: you ruled by fear." |
| Awe that failed: change `suspicion` | "Suspicion in {province} +1, now {suspicion}: they saw what you are." |
| Change `grip`, any cause | "Grip on {province} {+n or -n}, now {grip} ({needed} needed): {reason}." |
| Note `province_gained` | "{province} is yours." |
| Note `province_lost` | "{province} is no longer yours. It pays nothing until you hold it again." |
| Income in one resource | "{province} pays {n} Iron." or "{province} pays {n} Food." |
| Income in both | "{province} pays {n} Iron and {m} Food." |
| Income with an extra | The same, ending " ({extra} of it because {people} people live there)." in place of the full stop |
| Yearly growth | "A year has passed and the people have grown: {province} +{n}, now {people}; …" |
| People lost | "People in {province} -{n}, now {people}: {reason}." |

- The `actions_left` change of a bind has no text.
- `{reason}` for a bind is "bound by fear", "bound by bargain" or "bound by awe".
  The entry has only the id in `why`. Where the interface has no words for that id,
  `play-screen.md` says what it shows. For people killed in a hunt the text is in
  `lord-and-actions.md` section 9.
- An entry does not say how much of an income comes from the number of people, so
  the text with an extra is not shown for now (`play-screen.md`).
- Joining several entries into one sentence is the interface's work (`play-screen.md`,
  P12): the two changes of a goods province, and the whole growth of a year. That
  sentence lists, in list order, only the provinces that grew, separated by "; " and
  ending with a full stop. `play-screen.md` may shorten how the years of a long sleep
  are shown.

## 9. Numbers for `balance.gd`

| Constant | Value | Meaning |
|---|---|---|
| `GRIP_NEEDED_BASE` | 3 | Grip needed at defence 0 |
| `GRIP_NEEDED_PER_DEFENCE` | 2 | added for each point of defence |
| `GRIP_ABOVE_NEEDED_MAX` | 3 | how far Grip can go above what is needed |
| `GRIP_MIN` | 0 | lowest Grip, other than at home |
| `BIND_CHANCE_BASE` | 20 | |
| `BIND_CHANCE_PER_ATTRIBUTE` | 5 | |
| `BIND_CHANCE_PER_DEFENCE` | 5 | subtracted |
| `BIND_LOW_TETHER` | 3 | at this Tether or lower the next two apply |
| `BIND_LOW_TETHER_FEAR` | 10 | |
| `BIND_LOW_TETHER_BARGAIN` | -10 | |
| `BIND_FEAR_GRIP` | 2 | |
| `BIND_FEAR_SUSPICION` | 2 | either way |
| `BIND_BARGAIN_GRIP` | 1 | |
| `BIND_BARGAIN_COST` | 2 | of Iron or of Food |
| `BIND_AWE_GRIP` | 2 | |
| `BIND_AWE_BLOOD_COST` | 1 | |
| `BIND_AWE_FAIL_SUSPICION` | 1 | |
| `INCOME_PEOPLE_FREE` | 100 | people above this bring an extra |
| `INCOME_PEOPLE_STEP` | 50 | people for each extra |
| `INCOME_PER_STEP` | 1 | |
| `PEOPLE_START` | 100 | |
| `PEOPLE_MIN` | 1 | |
| `PEOPLE_MAX` | 1000000000 | |
| `GROWTH_PERCENT` | 5 | |
| `GROWTH_MONTHS` | 12 | shared with `time-and-moon.md` |
| `CHANCE_MIN`, `CHANCE_MAX` | 5, 95 | shared with every roll the lord makes |

Where another spec names a shared number, keep one constant and not two. Yields and
defences are data, not balance constants. Halving goods is a rule, not a constant.

## 10. Worked examples

**Binding with the starting lord** (Body, Mind and Soul 5, Tether 7), all three ways:

| Province | Sum | Chance | Within reach at the start |
|---|---|---|---|
| Mehedinți | 20 + 25 − 10 | 35 | yes |
| Gorj | 20 + 25 − 15 | 30 | yes |
| Severin | 20 + 25 − 15 | 30 | yes |
| Dolj, Olt | 20 + 25 − 5 | 40 | no |
| Oltenia Plains | 20 + 25 − 0 | 45 | no |

**The same lord at Tether 3, in Mehedinți:** fear 35 + 10 = 45, bargain
35 − 10 = 25, awe 35. At Tether 4 all three are 35.

**Fear in Mehedinți at the start, roll 35:** success. Grip 0 to 2, Suspicion 0 to 2.
After the `actions_left` change, the entries are: the roll in `mehedinti` with
`chance` 35, `roll` 35 and `success` true; `suspicion` +2, now 2; `grip` +2, now 2;
each with `province` `mehedinti` and `why` `bind_fear`. The interface shows:

1. "Mehedinți bends to fear. Rolled 35, needed 35 or less."
2. "Suspicion in Mehedinți +2, now 2: you ruled by fear."
3. "Grip on Mehedinți +2, now 2 (7 needed): bound by fear."

With a roll of 36 it fails: Grip stays 0 and Suspicion still goes to 2.

**Income from one province**

| Province | People | Total | Pays |
|---|---|---|---|
| Mehedinți | 100 | 2 | 1 Iron, 1 Food |
| Mehedinți | 149 | 2 | 1 Iron, 1 Food |
| Mehedinți | 150 | 3 | 2 Iron, 1 Food |
| Mehedinți | 200 | 4 | 2 Iron, 2 Food |
| Severin | 100 | 3 | 3 Iron |
| Severin | 1 | 3 | 3 Iron |
| Oltenia Plains | 100 | 0 | nothing, and no log entry |
| Oltenia Plains | 150 | 1 | 1 Food |

All six held with 100 people each pay 6 Iron and 3 Food.
Mehedinți with 150 people adds two entries: `iron` +2, then `food` +1, both with
`province` `mehedinti` and `why` `income`. The text for them, with the extra, is
"Mehedinți pays 2 Iron and 1 Food (1 of it because 150 people live there)."

**Growth:** 100 people become 105, then 110 (5.25 rounded down), then 115 (5.5
rounded down) over three years. 19 stays 19; 20 becomes 21; 39 becomes 40; 40 becomes 42.

**A lost link:** Severin has 9 Grip, Mehedinți 7 and Dolj 5, so all three are held
and all six provinces are within reach. Mehedinți is the only link to Dolj.

1. Mehedinți loses 1 Grip, has 6, and is lost. Dolj is still held. Income is now
   3 Iron and 1 Food. Mehedinți is still within reach. Olt and Oltenia Plains are
   too, because they border Dolj.
2. Dolj then loses 1 Grip, has 4, and is lost. Only Severin, Gorj and Mehedinți
   are within reach. Dolj keeps its 4.
3. Mehedinți gains 1 and is held again. Dolj and Oltenia Plains are back within
   reach; Olt is not. One point in Dolj makes it held again.

## 11. Headless tests

Tests go in `tests/` and run with the README's command. None needs a scene.

**Fixing a roll.** Do not override `randi_range`. Use a real
`RandomNumberGenerator` and a helper that finds a seed giving the wanted number:
for each seed from 1 up, set `rng.seed`, draw `randi_range(1, 100)`, and return the
first seed that gives it. (Checked in Godot 4.8: every number from 1 to 100 is
found by seed 474.) Set the game's `rng.seed` to it immediately before `act`.

**Counting draws.** Give a second generator the same seed, draw from it the
expected number of times, and compare `state`. For no draws, compare `state` before
and after.

**Setting up.** Start with `new_game`, then set state fields directly (Tether,
Blood, Iron, Food, `grip`, `people`). Test a bind as the first action of a moon, so
that the end of the moon adds no draws. Taking a second, third or fourth province
may leave an event pending; that is expected.

| # | Rule | Test and how the outcome is fixed |
|---|---|---|
| T1 | Grip needed and maximum | No chance. Compare all six with the table in section 1, and check defence 0 and 7 (17 and 20) on made-up provinces |
| T2 | Grip limits | No chance. Through the Grip function: Gorj at 11, +2 gives 12 and returns 1; Dolj at 1, −2 gives 0 and returns −1; the home province at 9, −5 stays 9, returns 0 and logs nothing; at 10, −5 gives 9 |
| T3 | Held is worked out | No chance. Mehedinți at 6 is not held, at 7 is, at 6 again is not |
| T4 | Losing a province | No chance. From held, take Grip below what is needed: people, Suspicion, Iron, Food and remaining Grip are unchanged, the number held is one fewer, the next income leaves it out, and the log has the `grip` change and then the note `province_lost`, with the same `why` and `province` |
| T5 | Lost link | No chance. Play the lost link example of section 10 through the Grip function, checking held, reach and income after each step |
| T6 | Reach | No chance. At the start exactly Severin, Gorj and Mehedinți. With Gorj also held, the same three. With Mehedinți also held, all but Olt. No province outside Stage 1 is ever within reach |
| T7 | Chances and parts | No roll. Every line of the binding examples, at Tether 7, 4 and 3, including the labels of section 4 and parts that add up to the chance. `low_tether` is there only for fear and bargain at Tether 3 |
| T8 | Chance limits | No roll. Call the chance function with attribute 5, defence 7, Tether 3: bargain is 5 with the last part `At least 5`, +5. With attribute 16 and defence 0: 95 with the last part `At most 95`, −5 |
| T9 | Success at the limit of the roll | For each way in Mehedinți, seed for a roll of 35: success, and the exact Grip, Suspicion and cost. Seed for 36: failure, and the exact Suspicion and cost |
| T10 | Cost paid either way | As T9, for bargain with Iron, bargain with Food, and awe. Only the chosen resource falls |
| T11 | One draw | After each bind in T9, compare `rng.state` with a second generator that drew once |
| T12 | Near the maximum | Mehedinți at 9, fear, seed for a roll of 1: Grip 10, Suspicion +2, and the `grip` entry has `change` 1 |
| T13 | Becoming held | Mehedinți at 5, fear, seed for a roll of 1: Grip 7, held, Dolj and Oltenia Plains within reach, the note `province_gained` for `mehedinti` with `why` `bind_fear` straight after the `grip` entry |
| T14 | Unavailable | No chance. Set up each row of section 5 and check the id in `options()` and in the refusal of `act`. Then check that `act` changed no state, no `rng.state`, no actions left and no log. Include every way at maximum Grip, and awe at 0 Blood. A missing and an unknown province, and a missing and an unknown `pay`, give `bad_args` from `act`, also with no Iron, Food or Blood |
| T15 | Order of reasons | No chance. Dolj at the start with no Iron, Food or Blood gives `out_of_reach` for all three ways. Mehedinți at 10 with no Blood gives `grip_full` for awe |
| T16 | Payment | No chance. With 2 Iron and 1 Food, paying Iron is available and paying Food is not, with `not_enough_food`. With 1 and 2, paying Iron is not, with `not_enough_iron`. With both at 1, both give `not_enough_either`. With both at 2, both are available. With `pay` missing, `act` refuses with `bad_args` and takes nothing |
| T17 | Income | No draw (compare `rng.state`). Run the income step alone with each line of the income table, and all six held for 6 Iron and 3 Food. A province not held pays nothing |
| T18 | Growth | No draw. Run the yearly growth step alone three times: 105, 110, 115. Also 1, 19, 20, 39 and 40. Provinces not held grow as well |
| T19 | Growth once a year | Ending moons through the engine involves other rolls, so check only people: unchanged at `months_passed` 11, grown at 12, unchanged at 13. Alternatively call the calendar step alone |
| T20 | Limits of people | No chance. At 10, a loss of 15 leaves 1, with an entry of −9. At 1, a loss of 1 leaves 1, with no entry. At 1,000,000,000 growth changes nothing |
| T21 | Log | For each row of the Entries table in section 8, cause it as in the tests above and compare the entries in order: kind, `what` or `success`, `province`, `why`. The texts are checked by the tests in `play-screen.md` |
| T22 | No names in the rules | Search `scripts/sim/*.gd` for the six ids and the six display names, as whole words (so that "bolt" does not match `olt`), and find none |
| T23 | Starting state | No chance. After `new_game`: 100 people in all six, Grip 9 in the home province and 0 in the others, and only the home province held |
| T24 | Wounded and Starving do not matter | For each way in Mehedinți, at the starting attributes and Tether 7: set `wounded` true, then separately Blood 0, then both. The chance and parts in `options()` equal those with neither (35), awe's included although it is unavailable at 0 Blood. Then with `wounded` true and with Blood 0, fear with a seed for a roll of 35 succeeds and with a seed for 36 fails |
| T25 | Fear at full Suspicion | Mehedinți with Suspicion 10. Fear is available. Seed for a roll of 35: Grip +2, Suspicion still 10, and no Suspicion entry. Seed for 36: Grip and Suspicion unchanged, and the only entries of the bind are the `actions_left` change and the roll |
| T26 | Awe with the last Blood | Blood 1, Mehedinți. Awe is available. Seed for a roll of 35: Blood 0, Grip +2. Seed for 36: Blood 0, Suspicion +1 |
| T27 | Binding a held province | The home province at 9 (chance 30), fear, seed for a roll of 30: Grip 11, and no `province_gained` note. Seed for 31: Grip 9 |
| T28 | Near the maximum, by awe and bargain | Mehedinți at 9, seed for a roll of 1. Awe: Grip 10, Blood −1, and the `grip` entry has `change` 1. Bargain: Grip 10, full cost |
| T29 | Order of one attempt | Filter the log to the entries whose `why` is the action. The first is always the `actions_left` change. Then, for fear that makes Mehedinți held (Grip 5, seed for 1): roll, `suspicion`, `grip`, `province_gained`. Awe that works (seed for 35): `blood`, roll, `grip`. Awe that fails (seed for 36): `blood`, roll, `suspicion`. Bargain that works (seed for 35): cost, roll, `grip` |
| T30 | Chance fixed before the cost | For bargain with exactly 2 Iron and awe with exactly 1 Blood, the `chance` in the roll entry equals the chance `options()` gave just before `act`. Any seed |
| T31 | Several losses in one step | No chance. Dolj 5, Gorj 9, Mehedinți 7, home 9. Take 1 from every province in list order through the Grip function. Dolj, Gorj and Mehedinți are lost, each judged on its own Grip, and the log has a `grip` change and then the note `province_lost` for each, in that order. The home province stays 9 with no entry |
| T32 | Income details | No draw. Run the income step alone. With all six held, the entries are in list order and Oltenia Plains has none. A made-up goods province with yield 1 and 100 people pays 1 Iron, with one `iron` entry and no `food` entry. Mehedinți has an `iron` entry and then a `food` entry. With 1,000,000 Iron and only the home province held, Iron becomes 1,000,003 |
| T33 | Asleep: growth but no income | Set `months_passed` 10, Tether 10 and Blood 5, with only the home province held and its Suspicion 0. Seed 1, then `stillness`: one waking moon ends, and one moon is slept. While `pending` is not empty, `choose` the first available choice. At `months_passed` 12 the log has exactly six entries with `why` `growth`, one for each province, and exactly one with `why` `income`, the `iron` change of the home province. Compare only these, because events may change other numbers whatever the seed |
| T34 | Numbers | No chance. Every constant in section 9 exists in `SimBalance` with the value given |

## Open questions

Each is the analyst's choice where the owner's words leave room.

1. **Fewest people: 1.** Settled by the owner on 2027-01-01. A province always pays and
   can always be hunted, with no special rules for an empty one. Killing the last
   person leaves the number at 1.
2. **Most people: 1,000,000,000.** Added only to prevent an overflow in games with
   many long sleeps. Without it, growth goes wrong in year 771, when
   people × 5 no longer fits.
3. **Income for the people is not otherwise capped.** A province reaches 1,054
   people after 50 years of growth and then pays 19 extra each moon. That follows
   from the rules as written. The owner may want to look at it after playing.
4. **A province at maximum Grip cannot be bound,** so the player does not waste an
   action and a cost. One below the maximum can be.
5. **A province cut off from Severin stays held.** The alternative, losing it or its
   income, would need a rule the owner has not asked for.
6. **Lost provinces keep their remaining Grip** and do not decay while awake.
7. **Goods are split after the extra for people,** and by province.
8. **Few people do not reduce the yield.**
9. **The limits of 5 and 95** apply to rolls the lord makes, which includes binding,
   and not to background chances such as rumour, discovery and the loss of Tether.
10. **The chance is fixed before the cost is paid.** Today no cost changes a chance,
    so this matters only if that changes.
11. **Names of arguments,** `province` and `pay`. Settled by the owner on 2027-01-01,
    with the common form in `time-and-moon.md` (R18).
12. **All player texts** in sections 5 and 8 are drafts that the owner
    may rewrite.
13. **Fear stays available at full Suspicion,** where it costs the player no further
    Suspicion. A province that suspicious already risks bringing hunters at the end
    of the moon, so no special rule is added. The alternative is to refuse it, as at
    maximum Grip.
14. **Suspicion is applied and logged before Grip,** so the log ends with what was
    won. Nothing else depends on the order.
15. **Only one reason is shown** when several apply: the first in the order of the
    table in section 5. That order goes from the game, to the province, to the cost.
16. **Any held province can be bound further, Severin included,** up to its maximum.
17. **Limits cut a change short and do not refuse it.** One below the maximum, fear
    and awe give +1 for the full cost and the full Suspicion.
18. **Starting Grip** is exactly what is needed at home, and 0 elsewhere.
    `hub/decisions.md` gives only Severin's minimum.
19. **Gaining or losing a province takes effect at once,** not at the end of the moon.
20. **The player always names the payment** for a bargain, even when only one can be
    afforded.
21. **Awe may spend the last Blood,** and being Wounded or Starving changes no
    binding chance.
22. **The chance is shown even when a way is unavailable,** with its parts, and the
    part `At least 5` or `At most 95` when a limit applies.
23. **Every Stage 1 province grows,** held or not.
24. **What has no entry.** Settled by the owner on 2027-01-01: a change that a limit stops
    completely. Nor has a province that pays nothing, or one that did not grow.
