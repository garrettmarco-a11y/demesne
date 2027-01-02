# Suspicion, hunters and wounds

How much each province suspects the lord, what makes that rise and fall, and
what happens when people come to the hall to end them. Also the two actions that
answer it, Fortify and Give bounty. `hub/decisions.md` wins over this file.

| Spec | What this spec takes from it |
|---|---|
| `time-and-moon.md` | when each rule runs, the calls, the log format, how refusals work, the endings |
| `lord-and-actions.md` | attributes, Blood, and how a chance and its parts are shown |
| `provinces.md` | which provinces are held |
| `map.md` | the province list and who borders whom |
| `stillness.md` | the chance of discovery, the sleeping chance against hunters, what happens to the sleep, healing a wound |
| `events.md` | events that change Suspicion or wound the lord |
| `play-screen.md` | where and how all of this is drawn |

Hunting and binding also raise Suspicion. By how much is in the specs that own
those actions; they apply it through S1.

"List order" is the order of the Stage 1 provinces in
`assets/data/provinces.json`. Now that is: Dolj, Gorj, Mehedinți, Olt, Oltenia
Plains, Severin. "Step 3" and the like are the steps of the end of a moon in
`time-and-moon.md`.

## What the player sees

- Every province shows its Suspicion as a number out of 10, held or not.
- A province at 10 carries a warning: "Hunters will come from here when the moon ends, unless you bring this below 10 first."
- When hunters come, play stops. The player picks one of three answers, each with its chance and what makes it up. There is no way to decline.
- A Wounded lord is marked Wounded, with the tooltip: "10 less against hunters. Another wound destroys you. A sleep that nobody disturbs heals it."
- Iron strengthens the hall for good. Food quiets a province.
- The log says what changed, by how much and why.

## 1. Suspicion

### S1. From 0 to 10

Each province has its own `suspicion`, a whole number from 0 to 10. It starts at
0. It does not depend on whether the province is held, and taking or losing a
province does not change it.

Every change goes through one function, whoever asks for it:

- The new value is the old one plus the change, then kept within 0 and 10. What passes a limit is lost; it is not saved up and does not spill into another province.
- The log entry carries the real change. +2 at 9 gives 10 and is logged as +1.
- If the limit leaves the number as it was, there is no change entry. A cost or a roll belonging to the same action still stands.
- Several changes are applied one at a time, in the order their own rule gives.

Reaching 10 does nothing at that moment. Who sends hunters is settled only at the start of step 5.

### S2. Fading

When the calendar moves and `months_passed` then divides by 3, every province,
held or not, loses 1 Suspicion, in list order. It is the same awake and asleep.
Provinces at 0 stay at 0. No roll is made.

### S3. Rumour

In step 3 of a waking moon. Never in a moon asleep.

1. Count the held provinces once, before any roll.
2. The chance is 15 × (held provinces − 1).
3. If the chance is 0, nothing is drawn or logged.
4. Otherwise each held province, in list order, makes its own roll against that chance. Success: +1 Suspicion there. Failure: nothing.

| Held provinces | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Chance in each, percent | 0 | 15 | 30 | 45 | 60 |

- This is a background chance. The limits of 5 and 95 do not apply.
- Six held would give 75, but the game is over before then.
- A held province already at 10 still rolls. A success there changes nothing.
- Provinces that are not held do not roll and do not count.

## 2. Hunters

### S4. When they come, and who sends them

At the start of step 5, before the calendar moves and anything fades:

1. If no province is at 10, nobody comes this moon.
2. Otherwise **the sender** is the province with the highest Suspicion. If several are equal, it is the first of them in list order. It need not be held, nor border a held one.
3. In step 6, after any fading, the sender's hunters come, even if its Suspicion has just faded to 9. The engine adds the note `"hunters_came"` with the sender as `province` and `"hunters"` as `why`, sets `pending` to `"hunters"`, and stops. Nothing has been drawn yet.

There is one visit at most in one moon end. Any other province at 10 is left as
it is, and sends hunters at the next moon end if it is at 10 at the start of step 5.
If this moon end faded it to 9, it does not, unless something raises it again.

If Nemișcarea was chosen that moon, the hunters still come first. The lord is
awake, and answers them, before the sleep begins.

### S5. What the player is shown

> **Hunters at the hall**
> They have come from {province}, with torches and a priest's blessing.

| Index | Choice | Attribute |
|---|---|---|
| 0 | Fight them | Body |
| 1 | Hide until they go | Mind |
| 2 | Face them down | Soul |

Each choice shows its final chance and its parts. Below them is one line, the
same for all three:

- Not Wounded: "If you lose: 2 Blood, and you are Wounded."
- Wounded: "You are Wounded. If you lose, you are destroyed."

All three are always available. The three differ only in the attribute used;
winning and losing mean the same for each. The words belong to the interface,
not to the rules code. {province} is the display name.

### S6. The chance

Chance = 30 + 5 × attribute + 10 × fortification, less 10 if Wounded. Then it is
kept within 5 and 95.

| Part | Value |
|---|---|
| Base | 30 |
| Body, Mind or Soul | 5 × its value |
| Fortification | 10 × `fortification` |
| Wounded | −10, only if Wounded |

How a part of 0 is shown, and how a chance cut off by a limit is shown so that
the parts still add up, is in `lord-and-actions.md`.

| Lord | Sum | Chance |
|---|---|---|
| Starting lord, any answer | 30 + 25 | **55** |
| The same, Wounded | 30 + 25 − 10 | **45** |
| Attribute 5, fortification 2, no wound | 30 + 25 + 20 | **75** |
| Attribute 5, fortification 2, Wounded | 30 + 25 + 20 − 10 | 65 |
| Attribute 8, fortification 1, no wound | 30 + 40 + 10 | 80 |
| Attribute 10, fortification 3, no wound | 30 + 50 + 30 = 110 | 95 |
| Attribute 10, fortification 3, Wounded | 110 − 10 = 100 | 95 |

The chance is worked out from the state at the moment of the visit, so a
Fortify earlier in the same moon counts. In Stage 1 the lower limit is never
reached.

### S7. One rule for resolving hunters

Awake and asleep use the same function. It takes **the sender** and **the
chance**, and nothing in it asks whether the lord is awake:

1. Make one roll against the chance, logged with `why` `"hunters"` and the sender as `province`.
2. `reign.hunters_faced` rises by 1. If the lord won, so does `reign.hunters_beaten`.
3. Won or lost, the sender's Suspicion falls to 5. If it is 5 or less already, it stays as it is; hunters never raise it.
4. If the lord lost: Blood falls by 2, but not below 0. Then the lord is wounded (S8).

Every change here has `why` `"hunters"`. No other province changes, and neither
do Grip, people, Iron, Food or fortification.

| | Who finds the sender | The chance | What comes after |
|---|---|---|---|
| Awake | S4 | S6, from the answer given in `choose` | Step 7 |
| Asleep | The same way: the highest, then the first in list order. It need not be at 10 | `stillness.md` | `stillness.md` |

Whether hunters come at all during a sleep is also in `stillness.md`. When they
do, that case adds the same `"hunters_came"` note before the roll.

### S8. Wounds

`wounded` is true or false. One function wounds the lord, whatever the cause:
hunters awake, hunters asleep, or an event.

- Not Wounded: `wounded` becomes true.
- Wounded already: the lord is **destroyed**. `wounded` stays true.

To remember this, the lord has one more field, `destroyed`, false at the start.
It is what makes `ending_destroyed` true. It is logged like `wounded`, as 0
or 1. When the game stops because of it is in `time-and-moon.md`.

Being Wounded does two things and no more: 10 less in S6, and the next wound
destroys. It does not change any other action. Only an undisturbed sleep heals
it (`stillness.md`); time, Blood and winning against hunters do not.

Losing the last Blood to hunters does not destroy the lord. They are Starving,
with what that means in `lord-and-actions.md`. `starving_moons` and Tether do
not change in step 6: those belong to step 1, which is already past.

## 3. Actions

Both take one action, always work, make no roll, and report a chance of -1 with
no parts. The cost is paid and logged first, then the effect.

### S9. Fortify (`fortify`)

- Costs 6 Iron.
- `fortification` rises by 1, to at most 3. All of it together costs 18 Iron.
- It is for the hall, so no province is chosen. It never wears away.
- It may be done more than once in a moon.
- Text on the button: "Fortify the hall: 6 Iron. Hunters are 10 easier to withstand." Fortification is shown as a number out of 3.

### S10. Give bounty (`bounty`)

- Takes a `province`, which must be held or border a held one.
- Costs 3 Food.
- Suspicion there falls by 3, but not below 0. At 1 or 2 the full price is paid.
- It may be done more than once in a moon, in the same province or others.
- It changes no Grip.
- Text on the button: "Give bounty: 3 Food. Suspicion here falls by 3."

### S11. When they are unavailable

The first reason that applies, from the top, is the one given. Numbers in braces
are filled in by the interface.

| Action | Reason id | When | Text the player sees |
|---|---|---|---|
| Both | `game_over` | The game is over | "The game is over." |
| Both | `choice_pending` | An event or the hunters wait for an answer | "Answer what is in front of you first." |
| `fortify` | `fortification_full` | `fortification` is 3 | "The hall is as strong as it can be made." |
| `fortify` | `not_enough_iron` | `iron` is below 6 | "This costs 6 Iron. You have {iron}." |
| `bounty` | `out_of_reach` | The province is not held and borders no held one | "You can give bounty only in a province you hold, or one beside it." |
| `bounty` | `no_suspicion` | Suspicion there is 0 | "Nobody here suspects you." |
| `bounty` | `not_enough_food` | `food` is below 3 | "This costs 3 Food. You have {food}." |

There are no other reasons. The first two come from the engine and hold for
every action. A province id that is not in the game is an invalid call
(`bad_args`), not an unavailable action. A refused action costs nothing, not
even the action.

## 4. The log

The rules add entries in the format of `time-and-moon.md`. The interface turns
them into sentences. In these, {n} is the size of the change and {now} the new
value.

| Happening | Entries, in order | What the player reads |
|---|---|---|
| Fading | One `suspicion` change for each province that fell, `why` `fading` | "{province}: Suspicion -1, now {now}. Time passes and people forget." |
| Rumour, success | Roll `rumour`, then `suspicion` +1 | "{province}: Suspicion +1, now {now}. People are talking ({chance}%, rolled {roll})." |
| Rumour, failure, or success at 10 | Roll `rumour` | Nothing needs to be shown |
| Hunters come | Note `hunters_came` | "Hunters have come to the hall from {province}." |
| Won | Roll `hunters`, `suspicion` | "The hunters are beaten ({chance}%, rolled {roll}). {province}: Suspicion -{n}, now {now}." |
| Lost, not Wounded before | Roll `hunters`, `suspicion`, `blood`, `wounded` | "The hunters win ({chance}%, rolled {roll}). {province}: Suspicion -{n}, now {now}. Blood -{n}, now {now}. You are Wounded." |
| Lost, Wounded before | Roll `hunters`, `suspicion`, `blood`, `destroyed` | The same, ending: "You were already Wounded. You are destroyed." |
| Fortify | `iron` -6, `fortification` +1, both `why` `fortify` | "You fortify the hall. Iron -6, now {now}. Fortification +1, now {now}." |
| Give bounty | `food` -3, then `suspicion`, both `why` `bounty` | "You give bounty in {province}. Food -3, now {now}. Suspicion -{n}, now {now}." |

A change that a limit reduced to nothing has no entry, and its part of the
sentence is left out. This happens to Blood when the lord loses with 0 Blood,
and to Suspicion when hunters find a sleeper and the sender is at 5 or less.

## 5. Numbers for `balance.gd`

| Constant in `SimBalance` | Value | Rule |
|---|---|---|
| `SUSPICION_MIN` | 0 | S1 |
| `SUSPICION_MAX` | 10 | S1 |
| `FADE_EVERY_MOONS` | 3 | S2 |
| `FADE_AMOUNT` | 1 | S2 |
| `RUMOUR_CHANCE_PER_PROVINCE` | 15 | S3 |
| `RUMOUR_FREE_PROVINCES` | 1 | S3 |
| `RUMOUR_GAIN` | 1 | S3 |
| `HUNTERS_COME_AT` | 10 | S4 |
| `HUNTERS_BASE` | 30 | S6 |
| `HUNTERS_PER_ATTRIBUTE` | 5 | S6 |
| `HUNTERS_PER_FORTIFICATION` | 10 | S6 |
| `HUNTERS_WOUNDED_PENALTY` | 10 | S6 |
| `HUNTERS_SUSPICION_AFTER` | 5 | S7 |
| `HUNTERS_BLOOD_LOSS` | 2 | S7 |
| `FORTIFY_IRON_COST` | 6 | S9 |
| `FORTIFY_GAIN` | 1 | S9 |
| `FORTIFICATION_MAX` | 3 | S9 |
| `BOUNTY_FOOD_COST` | 3 | S10 |
| `BOUNTY_SUSPICION_LOSS` | 3 | S10 |
| `CHANCE_MIN` | 5 | S6, shared with every roll the lord makes |
| `CHANCE_MAX` | 95 | S6, shared with every roll the lord makes |

If another order has already added a shared number under another name, use that
one. Each number exists once. The sleeping chance has its own constants, named
in `stillness.md`.

## 6. Worked examples

**A loss with 1 Blood left.** The starting lord, June 986, Severin at Suspicion
10. Three waits, then `choose(0)`. Roll: 80.

- Step 1: Blood 2 to 1. Step 2: Iron 0 to 3. Step 3: one province held, no roll. Step 5: `months_passed` 1, no fading.
- Step 6: Severin is at 10. The hunters come. The player fights at 55.
- Roll 80: lost. Severin 10 to 5. Blood falls by 2 but stops at 0, logged as -1. The lord is Wounded.
- Nothing more is drawn. `starving_moons` is still 0, because Blood was 1 in step 1. The game goes on.
- If nothing feeds the lord, Blood is still 0 in the next step 1, and `starving_moons` becomes 1.

**Two provinces at 10.** June 986. Dolj (not held) and Severin both at 10. Three
waits.

- Step 6: both are at 10. Dolj is first in the list and sends the hunters.
- Roll 20 against 55: won. Dolj falls to 5. Severin stays at 10.
- At the end of July `months_passed` becomes 2, so nothing fades. Severin is at 10 and sends hunters of its own.
- Had the first visit been at the end of August instead, `months_passed` would become 3 in the same step 5. Dolj is noted, both fade to 9, and Dolj's hunters come. Won or lost, Dolj then falls to 5. Severin is left at 9 and sends nobody at the end of September, unless something raises it again.

**Ten, then nine, and they still come.** August 986. Dolj and Severin held, Dolj at 9.

- Step 3: the chance is 15. Dolj rolls 7: 9 to 10. Severin rolls 60: no change.
- Step 5: Dolj is at 10 and is noted as the sender. `months_passed` becomes 3. Dolj fades from 10 to 9.
- Step 6: Dolj's hunters come. The log shows both changes, then `hunters_came`. Won or lost, Dolj falls from 9 to 5.

## 7. Edge cases

- **The sender is not held.** Nothing is different. Failed hunts in a bordering province can bring this about, and so can losing a province.
- **Hunters, and the lord has 0 Blood.** A loss takes no Blood. The wound is the same.
- **A Wounded lord loses.** Suspicion and Blood change first, then the lord is destroyed. Both show in the log and in the closing state.
- **A Wounded lord wins.** They stay Wounded.
- **An event wounds a Wounded lord.** Destroyed, as with hunters. No Blood is lost unless the event says so.
- **Bounty before the moon ends.** 10 to 7. Rumour adds 1 at most, so nobody comes from there unless the lord stirs it up again with the actions that are left.
- **Nemișcarea is chosen with a province at 10.** Hunters come in step 6, then the sleep begins. If the lord was wounded there and the sleep is undisturbed, the wound heals at once.
- **Discovered asleep while every province is at 5 or less.** The sender is still the highest. Its Suspicion stays as it is.
- **The sixth rumour.** Rumour is never rolled with six held provinces; the game ended when the sixth was taken.

## 8. Tests

Headless, in `tests/test_suspicion.gd` (GDScript, run by `tests/run_tests.gd`),
with the real data files. They use the helpers in the Tests section of
`time-and-moon.md`: `rng_for(ranges)` finds a seed whose draws fall in the
ranges given, draws are counted by comparing `rng.state`, and "quiet" marks
events as having happened so that none shows.

Unless a row says otherwise: a test starts with `new_game`, is quiet, and sets
`blood` to 5 so that step 1 draws nothing. "Three waits" is `act("wait", {})`
three times, which ends the moon. To hold a province, set its Grip to what
`provinces.md` requires. Ranges in brackets are the draws, in order; "no draws"
is checked too.

The functions in S1, S3 (the chance), S6 (the chance), S7 and S8 must be
callable by a test. Their names are the builder's choice.

| # | Rules | Set up | Do | Expect |
|---|---|---|---|---|
| H1 | S1 | Gorj at 9 | S1 function: +2, then +1 | 10 and 10. One entry, +1. No hunters yet, `pending` `""` |
| H2 | S1 | Gorj at 1 | -3, then -1 | 0 and 0. One entry, -1 |
| H3 | S1 | Gorj at 4 | +2 | Gorj 6, every other province unchanged |
| H4 | S2 | `months_passed` and `waking_moons_ended` 2; Dolj 4, Gorj 1, Severin 0 | Three waits | Dolj 3, Gorj 0, Severin 0. Two `fading` entries, Dolj then Gorj. No draws |
| H5 | S2 | `months_passed` 0, then again with 1; Dolj 4 | Three waits | Dolj still 4, no `fading` entry |
| H6 | S2, S3 | `tether` 4, `months_passed` 0; Gorj 5, Dolj 1, home 0 | `stillness` | `months_passed` 7 after six moons asleep. Gorj 3, Dolj 0. Two `fading` entries for Gorj, one for Dolj. No draws |
| H7 | S3 | | The chance for 1, 2, 3, 4, 5 held | 0, 15, 30, 45, 60 |
| H8 | S3 | Only home held | Three waits | No draws, no `rumour` entry |
| H9 | S3 | All held but Gorj. `[1, 60]`, `[61, 100]`, `[1, 60]`, `[61, 100]`, `[1, 60]` | Three waits | Five rolls with chance 60, in the order Dolj, Mehedinți, Olt, Oltenia Plains, Severin. +1 in Dolj, Olt and Severin only. Gorj 0 |
| H10 | S3 | Home and Dolj held, Dolj 10. `[1, 15]`, `[16, 100]` | Three waits | Two draws. Dolj's roll is a success with no `rumour` change after it. `pending` `hunters` |
| H11 | S4 | Home at 9 | Three waits | `pending` `""`, `actions_left` 3 |
| H12 | S4 | Dolj 10, Grip 0 | Three waits | `pending` `hunters`, `pending_info.province` `dolj`. One `hunters_came` note. No draws |
| H13 | S4 | For each of the 15 pairs of Stage 1 provinces: both at 10 | Three waits | The sender is the one that comes first in `provinces.json`, as read by the test |
| H14 | S4 | Dolj and home 10, `months_passed` 0. `[1, 55]`, `[1, 55]` | Three waits, `choose(0)`, three waits | After `choose`: Dolj 5, home 10, `pending` `""`. At the next moon end `pending` is `hunters` from home; after `choose(0)` home is 5 |
| H15 | S4, S2 | As H14 with `months_passed` and `waking_moons_ended` 1. `[1, 55]` | The same, without a second `choose` | After the second moon home has faded to 9 and `pending` is `hunters` from home |
| H16 | S4, S2, S3 | `months_passed` and `waking_moons_ended` 2; home and Dolj held, Dolj 9. `[1, 15]`, `[16, 100]` | Three waits | Dolj 9, with entries +1 `rumour`, then -1 `fading`, then the note `hunters_came` from Dolj. `pending` `hunters`, 2 draws |
| H17 | S4, S8 | Home 10, `tether` 7. `[56, 100]`, `[6, 100]` | `stillness`, `choose(0)` | `pending` is `hunters` before any sleep. After `choose`: a `wounded` entry of +1, then `sleep_began`, then `wounded` -1. Awake and not Wounded |
| H18 | S5, S6 | Home 10; once plain, once `wounded`, once `fortification` 2 | Three waits | All three choices available. Chances all 55, all 45, all 75. The parts add up to each |
| H19 | S6 | Home 10, `body` 5, `mind` 7, `soul` 10, `fortification` 1 | Three waits | Chances 65, 75, 90 for indexes 0, 1, 2 |
| H20 | S6 | | The chance for every row of the S6 table | As in the table |
| H21 | S6, S7 | Home 10. `[55, 55]`, then again with `[56, 56]` | Three waits, `choose(0)` | 55 wins, 56 loses. One draw each |
| H22 | S6, S7 | Home 10, `soul` 10, `fortification` 3. `[96, 100]` | Three waits, `choose(2)` | Lost, with the chance logged as 95 |
| H23 | S5, S7 | Home 10. For each index 0, 1, 2, once `[1, 55]` and once `[56, 100]` | Three waits, `choose(index)` | Won: home 5, Blood 4, not Wounded, `hunters_faced` 1, `hunters_beaten` 1. Lost: home 5, Blood 2, Wounded, `hunters_faced` 1, `hunters_beaten` 0. Grip, people, fortification and the other provinces are the same before and after `choose` |
| H24 | S7 | Gorj 3. `[1, 40]`, then again with `[41, 100]` | S7 function with Gorj and chance 40 | Gorj stays 3 and has no change entry. The loss takes 2 Blood and wounds |
| H25 | S7 | `tether` 3, home 3, `months_passed` 0. `[1, 3]`, `[1, 40]` | `stillness` | Discovered in the first moon asleep. One `hunters_came` note from home. Home still 3, `hunters_beaten` 1, not Wounded, 2 draws |
| H26 | S7, S8 | `blood` 2, home 10. `[56, 100]` | Three waits, `choose(0)` | Blood 0 with an entry of -1, Wounded, `ending` `""`, `starving_moons` 0, Tether 7, `actions_left` 3, 1 draw |
| H27 | S7 | `blood` 1, home 10. `[11, 100]`, `[56, 100]` | Three waits, `choose(0)` | Blood was 0 after step 1. The loss adds no `blood` entry with `why` `hunters`. Wounded, `starving_moons` 1 |
| H28 | S8 | `wounded` true, home 10. `[46, 100]` | Three waits, `choose(0)` | `destroyed` true, `wounded` true, home 5, Blood 2, `ending` `ending_destroyed` |
| H29 | S8 | `wounded` true, home 10. `[1, 45]` | Three waits, `choose(0)` | Still Wounded, not destroyed, `ending` `""` |
| H30 | S8 | Quiet but `pecheneg_riders`; home, Mehedinți and Dolj held. `[66, 100]`. Once not Wounded, once `wounded` true | One wait, `choose(1)` | First: Wounded, Blood unchanged, game goes on. Second: `ending_destroyed` |
| H31 | S8 | `wounded` true | `options()` in this state and with `wounded` false | The two are equal: no action's chance or availability depends on the wound |
| H32 | S9 | `iron` 6 | `fortify` | `ok`, `iron` 0, `fortification` 1, `actions_left` 2. Entries `iron` -6 then `fortification` +1. No draws |
| H33 | S9, S6 | `iron` 12, home 10 | `fortify`, `fortify`, `wait` | `fortification` 2, and the hunters' chances are 75 |
| H34 | S9, S11 | `iron` 5; then `fortification` 3 with `iron` 20; then `fortification` 3 with `iron` 0 | `options()`, then `fortify` | Unavailable and refused: `not_enough_iron`, `fortification_full`, `fortification_full`. Equal snapshots. Chance -1 |
| H35 | S10 | `food` 3, Gorj 7, Grip 0 | `bounty` in Gorj | `ok`, `food` 0, Gorj 4, Grip 0, `actions_left` 2. Entries `food` -3 then `suspicion` -3. No draws |
| H36 | S10 | `food` 3, home 2 | `bounty` at home | Home 0, `food` 0, `suspicion` entry -2 |
| H37 | S10, S4 | `food` 3, home 10 | `bounty` at home, two waits | Home 7. No hunters |
| H38 | S10, S11 | `food` 3, Dolj 5; then again with Mehedinți held | `bounty` in Dolj | First refused with `out_of_reach`, equal snapshots. Then `ok`, Dolj 2 |
| H39 | S11 | `food` 2, home 5; then `food` 3, home 0; then `food` 0, home 0; then `food` 0, Dolj 0 | `bounty` at home, in the last case in Dolj | `not_enough_food`, `no_suspicion`, `no_suspicion`, `out_of_reach`. Equal snapshots |
| H40 | S11 | `iron` 6, `food` 3, home 10. `[46, 100]` with `wounded` true | Three waits; `options()`; `choose(0)`; `options()` | `fortify` and `bounty` give `choice_pending`, then `game_over` |
| H41 | Log | The games of H23, H28, H32 and H35 | Read `log` | Entries in the order of section 4, with the `why` given there |
| H42 | S1, S8, S9 | Not quiet. 20 games with seeds 1 to 20, each playing random available actions and choices from a second seeded `rng` until it ends, at most 1,000 calls | After every call | Every `suspicion` is 0 to 10, `fortification` 0 to 3, `iron` and `food` at least 0. `destroyed` is true exactly when the ending is `ending_destroyed` |
| H43 | Numbers | | Read `SimBalance` | Every number in section 5 exists and has its value |

The wording in S5, S11 and section 4 is checked with the interface, by the tests
in `play-screen.md`.

## Open questions

Each is settled here with the simplest option, so nothing waits on an answer.

From the order:

1. **Rolls.** One draw from 1 to 100 per roll, and none when nothing is uncertain. The limits of 5 and 95 apply to the lord's answer to hunters, not to rumour.

Chosen by the analyst:

2. **Hunters never raise Suspicion.** The decision says the province "falls to 5". A sleeper can be found while the highest province is below 5, so there it stays as it is.
3. **Bounty at 0 Suspicion is unavailable.** The decision says only that bounty always works. Blocking it keeps a player from paying 3 Food and an action for nothing.
4. **Bounty at 1 or 2 costs the full 3 Food.**
5. **Rumour is rolled even in a province at 10.** The roll has no effect there. It keeps the draws the same whatever the Suspicion is.
6. **Two provinces at 10** mean one visit now. The other stays at 10 and may send its own next moon.
7. **Fading never turns hunters away.** Settled by the owner on 2027-01-01.
8. **A new lord field, `destroyed`.** Something must record that a second wound happened, and the shared list of state has no name for it.
9. **Order of a loss:** Suspicion, Blood, wound. A lord who is destroyed still shows the first two.
10. **Blood lost to hunters does not count as starving** until the next step 1. Whether it makes the event `the_starving` due is for `events.md`.
11. **The three answers differ only in their attribute.** The owner may later want hiding or facing them down to win or lose something different.
12. **All the texts** in S5, S11 and section 4 are first drafts. If `play-screen.md` words a line differently, that wording is used.
