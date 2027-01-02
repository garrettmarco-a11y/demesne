# Nemișcarea, the Stillness

The lord's sleep: how it starts, how each moon of it passes, how it is cut
short, and how the lord wakes. `hub/decisions.md` wins over this file.

Code: the rules are called by `scripts/sim/engine.gd` (`SimEngine`) and change
the lord through `SimLord` and the provinces through `SimMap`. Numbers are in
`SimBalance` (section 9). In code the sleep is `stillness`; the words
"Nemișcarea", "the Stillness" and "Ataraxia" come from `assets/data/names.json`
and appear nowhere in the rules.

Owned elsewhere, and only named here:

| Subject | Spec |
|---|---|
| The calendar, the eight steps, when a sleep begins, endings, `reign`, the form of options and of the log | `time-and-moon.md` |
| Limits of Blood and Tether, `starving_moons` while awake | `lord-and-actions.md` |
| Held, limits of Grip, growth | `provinces.md` |
| Fading, which province sends hunters, what winning and losing do, wounds | `suspicion-and-hunters.md` |
| The event `waking_strange` and the ending texts | `events.md` |
| How the sleep is drawn and worded | `play-screen.md` |

"Home" is the province with `home: true` in the data. "List order" is the order
of the Stage 1 provinces in `assets/data/provinces.json`.

## 1. What the player sees and does

- The player always sees how long they would sleep if they slept now, and the chance of being found.
- They choose Nemișcarea, or hunger chooses it for them. Actions they had left are lost, and the waking moon ends as usual.
- The moons of the sleep go by on the calendar. The people multiply, Suspicion fades, Grip loosens and Blood runs low. The player is asked nothing.
- Either the sleep runs its length, or hunters find the lord. If the lord lives through that, they wake early.
- On waking the player sees what changed while they slept. Then a new moon begins with three actions.

## 2. How a sleep starts

### S1. Chosen: the action `stillness`

- It takes no arguments, always works and makes no roll. Its option has `chance` -1 and `parts` `[]`, in the form of `time-and-moon.md` (R18).
- It is unavailable only for the reasons that apply to every action, `game_over` and `choice_pending`. Blood, Tether, a wound and Suspicion never prevent it.
- It uses all the actions left. The waking moon then ends in the normal order, and the sleep begins after step 8 (`time-and-moon.md`, R6 and R8).
- If the game ends during that moon end, the sleep never begins. This includes the 36th waking moon.

### S2. Forced: three starving moons in a row

At step 8, if `starving_moons` is 3 or more, a sleep is forced. The count is the
one step 1 left. Blood gained later in the same moon end does not prevent the
sleep.

If the lord chose to sleep on the same moon, there is one sleep, and it counts
as chosen. After it starts, a forced sleep is the same as a chosen one in every
way.

### S3. The length

The length is read from this table once, when the sleep begins, from Tether at
that moment. It does not change afterwards. Nothing in a sleep changes Tether.

| Tether | 10 | 9 | 8 | 7 | 6 | 5 | 4 | 3 | 2 | 1 | 0 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Moons | 1 | 1 | 1 | 1 | 1 | 3 | 6 | 12 | 60 | 600 | 12,000 |

The moment the sleep begins is after step 8, not when the action is chosen.
Hunger at step 1 or an event in the moon end can change Tether in between, and
then the length is not the one the player was shown (S12 covers the warning).

### S4. Tether 0: Ataraxia

Tether 0 is the ending `ending_sleep`, at the checks listed in
`time-and-moon.md` (R14), whether or not the lord chose to sleep.

- No sleep begins. None of the 12,000 moons is played: the calendar does not move for them, nothing fades or grows, and nothing is drawn.
- `reign.sleeps` does not rise and `last_sleep` (S11) does not change.
- The year the lord fell asleep is the `year` of `account()`, which is the date when the ending is reached. It fills `{year}` in the ending text.

The 12,000 is in the table so the interface can show it. The rules never count it
down.

## 3. One moon asleep

### S5. The order

Number the moons of this sleep `k` = 1, 2, 3 and so on up to the length. In each:

| Part | What happens |
|---|---|
| a | The calendar moves on one month. Then fading, if `months_passed` now divides by 3. Then growth, if it divides by 12 |
| b1 | If `k` divides by 24: Grip falls by 1 in every province, in list order |
| b2 | If `k` divides by 7: Blood falls by 1 |
| c | The roll for discovery (S7) |

Parts b1 and b2 count the moons of **this sleep**. Fading and growth count the
calendar. A new sleep starts again at `k` = 1, and nothing is carried over from
the one before.

There is no income, no rumour, no event and no `starving_moons` count, and the
ordinary loss of 1 Blood a moon does not happen. A province at 10 Suspicion does
not bring hunters by itself. Only discovery does.

### S6. What is lost

**Grip** falls in every province, held or not.

- It stops at 0, and at home it stops at its lower limit of 9 (`provinces.md`).
- A province whose Grip falls below what it needs is no longer held, from that moment. The log has the note `province_lost` (S13). Home can never be lost.
- Nothing else happens to a lost province. Its people, Suspicion and remaining Grip stay.

**Blood** stops at 0. Being at 0 asleep does no further harm: it does not count as
a starving moon, costs no Tether and does not wake the lord.

What an undisturbed sleep brings due, before limits:

| Length | Grip | Blood | Times Suspicion fades | Times people grow |
|---|---|---|---|---|
| 1 | 0 | 0 | 0 or 1 | 0 or 1 |
| 3 | 0 | 0 | 1 | 0 or 1 |
| 6 | 0 | 0 | 2 | 0 or 1 |
| 12 | 0 | 1 | 4 | 1 |
| 60 | 2 | 8 | 20 | 5 |
| 600 | 25 | 85 | 200 | 50 |

Blood for waking (S9) comes on top of this.

## 4. Discovery

### S7. The roll

Every moon asleep, after parts a and b:

1. The chance in percent is home's Suspicion at that moment, so a fading in part a of the same moon already counts.
2. If it is 0, the lord cannot be found and nothing is drawn.
3. Otherwise draw `rng.randi_range(1, 100)`. Equal to or below the chance: found.

This is a background chance. The limits of 5 and 95 do not apply: at Suspicion 1
the chance is 1. Because there is no rumour asleep, the chance only falls. From
any starting value it is 0 after at most 30 moons of sleep.

### S8. The hunters

If the lord is found, hunters come in the same moon. The player is not asked
anything and `pending` stays `""`.

1. **The province affected** is the one with the highest Suspicion; if several are equal, the first in list order. It need not be home, and need not be held. Home's Suspicion decides only whether the lord is found.
2. **The chance** is 40 + 10 × fortification: 40, 50, 60 or 70. No attribute counts, and a wound does not lower it.
3. Draw once. Equal to or below the chance: the lord wins.
4. The results of winning and losing are those in `suspicion-and-hunters.md`, for the province affected. That includes the fall of Suspicion to 5, the Blood and the wound of a loss, and the end of a lord who was already Wounded.

One case can happen only here, because awake hunters come only at 10: the province
affected may be at 5 or less. Suspicion *falls* to 5, so it then stays as it is.
It is never raised.

Then:

- **The lord is destroyed:** the game ends at once with `ending_destroyed`. They do not wake, and S9 does not happen.
- **The lord survives, by winning or losing:** they wake now (S9). The rest of the sleep does not happen.

There is at most one discovery in a sleep.

## 5. Waking

### S9. What waking does

The lord wakes after the last moon of the sleep, or after the moon in which they
were found and survived. In this order:

1. Blood falls by 1, not below 0. This is a loss and not a price: a lord with 0 Blood still wakes, with 0 Blood.
2. `starving_moons` becomes 0, whatever Blood is.
3. If the sleep was **undisturbed**, `wounded` becomes false.

Then `time-and-moon.md` (R12) takes over: endings, due events, and a new moon
with three actions.

**Undisturbed** means the lord was not found. Being found disturbs the sleep even
if the lord won, and even if it happened on the last moon. A sleep of one moon
can heal a wound.

A lord who wakes with 0 Blood is Starving and cannot feed gently. The count
starts again, so the end of that first moon, if Blood is still 0, is the first
starving moon and not the fourth.

### S10. How many moons count as slept

`moons_slept` is the number of moons asleep whose part a has happened. A moon in
which the lord is found counts in full.

| The sleep | `moons_slept` |
|---|---|
| Undisturbed | Its length |
| Found in moon `k`, survived or destroyed | `k` |
| Found in the last moon | Its length, though the sleep was disturbed |

`waking_strange` needs a sleep of 12 moons or more. The number it looks at is
`last_sleep.moons_slept`, **not** the length the sleep was going to have:

- 60 moons, found in moon 11: 11 slept, not due.
- 60 moons, found in moon 12: 12 slept, due on waking.
- 12 moons, found in moon 12: 12 slept, due on waking.

The 12 belongs to the event's data (`events.md`).

## 6. What the interface is given

### S11. The sleep that has just passed

The whole sleep passes inside one call to `act` or `choose`. To show the moons
going by, the interface replays what the call returned. It works out no rule.

The engine keeps a field `last_sleep`. It is `{}` after `new_game`, is filled by
the time the call that ran the sleep returns, and stays until the next sleep
replaces it. It is readable while an event on waking is pending and after the
game is over. It is part of `snapshot()`.

| Key | Value |
|---|---|
| `cause` | `"chosen"` or `"forced"` |
| `tether` | Tether when the sleep began |
| `length` | The length from S3 |
| `moons_slept` | S10 |
| `from_months_passed` | `months_passed` when the sleep began |
| `to_months_passed` | `months_passed` at the end: `from_months_passed + moons_slept` |
| `discovered` | bool |
| `hunters_province` | Id of the province affected, or `""` if not found |
| `hunters_beaten` | bool. False if not found |
| `survived` | bool. False only if the lord was destroyed asleep |
| `before`, `after` | The state when the sleep began, and straight after S9 (or at the destruction). Form below |
| `provinces_lost` | Ids of provinces held in `before` and not in `after`, in list order |
| `log_from`, `log_to` | The entries of this sleep are `log[log_from]` up to, not including, `log[log_to]` |

`before` and `after` are each `{"blood": int, "wounded": bool,
"starving_moons": int, "provinces": {id: {"people": int, "grip": int,
"suspicion": int, "held": bool}}}`. Both are copies; changing one does not change
the game.

**The summary** the player sees is made from this: the two dates (from
`months_passed`, by R3 of `time-and-moon.md`), `moons_slept`, whether hunters
came and how it ended, Blood before and after, whether a wound closed, each
province's people, Grip and Suspicion before and after, and the provinces lost by
name.

**The passing moons** are shown by walking through the entries from `log_from` to
`log_to`. Each carries `months_passed`, so entries with the same value belong to
the same moon. Every moon has at least its calendar entry. How fast they pass,
and whether the player can skip, is for `play-screen.md`.

### S12. What the player is told before choosing

`SimEngine` has a call `sleep_preview()`. It changes nothing and draws nothing.
It returns `{}` before the first `new_game`, and otherwise:

| Key | Value |
|---|---|
| `tether` | Tether now |
| `length` | The length from S3 for Tether now |
| `chance` | The chance of discovery now: home's Suspicion, 0 to 10 |

It answers at any time, including while a choice is pending, because the lord's
panel always shows the length. Beside the action the player is shown both
numbers. Suggested text, which `play-screen.md` may reword:

| Case | Text |
|---|---|
| Length | `At your present Tether you would sleep {length} moons.` (`1 moon` for one) |
| Chance above 0 | `Chance of being found: {chance}% each moon, falling as Suspicion fades.` |
| Chance 0 | `Nobody suspects where you sleep. As things stand you cannot be found.` |
| Always | `This moon ends first, and what happens in it can change both.` |

The chance is for **one** moon and must be shown as that, not as the chance for
the whole sleep.

### S13. The log

Entries have the form in `time-and-moon.md` (R20). A change that a limit stops
completely adds no entry, so a long sleep at 0 Blood does not fill the log. In
order:

| When | Entry | `why` |
|---|---|---|
| The sleep begins | note `sleep_began` | `"stillness"` if chosen, `"moon_end"` if forced |
| Part a | `months_passed` +1, then Suspicion and people | `"calendar"`, `"fading"`, `"growth"` |
| Part b1 | `grip` -1, one for each province that changed | `"sleep"` |
| Part b1, a province is no longer held | note `province_lost` with that province, straight after its `grip` change and before the next province's | `"sleep"` |
| Part b2 | `blood` -1 | `"sleep"` |
| Part c, chance above 0 | roll, with home as `province`, found or not | `"sleep"` |
| Found | note `hunters_came`, with the province affected | `"sleep"` |
| The defence | roll, with the province affected; then its changes | `"hunters"` |
| The lord wakes | note `woke` | `"waking"` |
| Waking | `blood`, `starving_moons`, `wounded`, for each that changed | `"waking"` |

`log_from` is the index of `sleep_began`. `log_to` is one past the last entry of
the last row that applies. `game_over`, event and `new_moon` entries come after
`log_to`.

The engine updates `reign` as `time-and-moon.md` (R11, R16) says; `longest_sleep`
uses `moons_slept`.

## 7. Worked examples

### Example A: 60 moons, undisturbed

The sleep begins in February 987, with `tether` 2, `blood` 4, `wounded` true,
`starving_moons` 0, `months_passed` 8. Home's Suspicion is 0, so nothing is
drawn in any moon.

| | Needs | Grip before | After moon 24 | After moon 48 | Suspicion before, after | People before, after |
|---|---|---|---|---|---|---|
| Severin (home) | 9 | 10 | 9 | 9, its limit | 0, 0 | 100, 126 |
| Mehedinți | 7 | 9 | 8 | 7, still held | 4, 0 | 100, 126 |
| Dolj | 5 | 6 | 5 | **4, lost** | 0, 0 | 100, 126 |
| Olt | 5 | 1 | 0 | 0, its limit | 0, 0 | 100, 126 |
| Gorj | 9 | 0 | 0 | 0 | 0, 0 | 100, 126 |
| Oltenia Plains | 3 | 0 | 0 | 0 | 0, 0 | 100, 126 |

- **Grip** is due to fall by **2** everywhere, at moons 24 and 48 (`months_passed` 32 and 56).
- **Blood** is due to fall by **8**, at moons 7, 14, 21, 28, 35, 42, 49 and 56. From 4 it reaches 0 at moon 28, and the last four change nothing.
- **Suspicion** fades when `months_passed` is 9, 12, 15 and so on to 66: 20 times. Mehedinți reaches 0 at moon 10.
- **People** grow when `months_passed` is 12, 24, 36, 48 and 60: 105, 110, 115, 120, 126.
- **Waking** costs 1 Blood more. Without limits that would be 4 - 8 - 1 = -5; with them Blood is 0 and stays 0. The wound heals. `starving_moons` is 0.
- It is February 992, `months_passed` 68. `moons_slept` is 60, `provinces_lost` is Dolj, and `waking_strange` is due.

The cost of waking is easier to see in a sleep of 12 moons: Blood 4 falls to 3 at
moon 7, and waking makes it 2.

### Example B: found, and it was not home they came from

The sleep begins in October 986, with `tether` 4 (6 moons), `blood` 4, not
wounded, `fortification` 1, `months_passed` 4. Severin's Suspicion is 6, Gorj's
is 8, and only Severin is held.

- Moon 1: `months_passed` 5. Chance 6, roll **50**: not found.
- Moon 2: `months_passed` 6, so Suspicion fades: Severin 5, Gorj 7. Chance 5, roll **5**: found.
- Gorj is highest. The chance to hold them off is 40 + 10 = 50, roll **51**: lost. Gorj falls from 7 to 5. Blood falls from 4 to 2. The lord is Wounded.
- The lord wakes: Blood 1, `starving_moons` 0. The sleep was disturbed, so the wound stays.
- It is December 986, `months_passed` 6, `moons_slept` 2. Severin's Suspicion is still 5. Three draws were made.

## 8. Edge cases

- **Found while Wounded, and the defence fails.** The lord is destroyed in that moon. `ending_destroyed`; no waking. `last_sleep.survived` is false.
- **Found while Wounded, and the defence works.** The lord wakes, still Wounded.
- **Found on the first moon.** One moon counts as slept. Nothing is lost by part b, since 1 divides by neither 7 nor 24.
- **Found on the last moon.** All the moons count as slept, and everything due in them has happened, but a wound does not heal.
- **Found in a moon when Grip or Blood falls.** Those losses come first, so a loss to the hunters is taken from what is left of Blood.
- **The sleep starts at 0 Blood.** It passes as usual and Blood stays 0. The lord wakes with 0 Blood and a count of 0.
- **The lord wakes with 0 Blood, in any sleep.** They wake Starving, as in S9. No sleep is forced until three more waking moons end at 0.
- **A held province is lost in a sleep.** It stops being held in the moon its Grip falls below its need, and is in `provinces_lost`. The note `province_lost` follows its `grip` change in the log. It pays nothing and makes no rumour when the lord is awake again. `reign.most_held` keeps the earlier number.
- **Tether is 1, and hunger takes it at step 1 of the moon in which the lord chose to sleep.** Ataraxia, and no sleep.
- **Two provinces were at 10 when the last waking moon ended.** One visit has been dealt with. The other stays at 10 in the sleep until it fades, without bringing hunters.
- **Two sleeps with one waking moon between them.** Separate sleeps. Both counts of `k` start at 1, and two sleeps of 6 moons are not a sleep of a year.

## 9. Numbers in `balance.gd`

| Constant | Value |
|---|---|
| `STILLNESS_LENGTHS` | `[12000, 600, 60, 12, 6, 3, 1, 1, 1, 1, 1]`, the index being Tether |
| `STILLNESS_STARVING_LIMIT` | 3 |
| `STILLNESS_GRIP_EVERY` | 24 |
| `STILLNESS_GRIP_LOSS` | 1 |
| `STILLNESS_BLOOD_EVERY` | 7 |
| `STILLNESS_BLOOD_LOSS` | 1 |
| `STILLNESS_FOUND_PER_SUSPICION` | 1 |
| `STILLNESS_DEFENCE_BASE` | 40 |
| `STILLNESS_DEFENCE_PER_FORTIFICATION` | 10 |
| `WAKING_BLOOD_LOSS` | 1 |

Used here but listed by their own specs: the limits of Blood and Tether, the
limits of Grip including home's 9, the intervals of 3 and 12 for fading and
growth, the 5 that Suspicion falls to after hunters, what a loss to hunters
costs, and three actions a moon.

## 10. Headless tests

In `tests/test_stillness.gd`, run by `tests/run_tests.gd`, with the real data
files.

**Fixing the outcome**

- **State:** call `new_game`, then set the fields the case names. Everything else has its starting value: Blood 2, Tether 7, home Grip 9, every Suspicion 0, `months_passed` 0. When a test sets `months_passed`, it sets `waking_moons_ended` to the same number.
- **Rolls:** the seed helper `rng_for` in `time-and-moon.md` (Fixing chance) finds a seed whose draws fall in the given ranges. `[1, 9]` is a success against 9 and `[10, 100]` a failure. `n × [a, b]` means `n` such draws in a row. Put the seeded `rng` in place after the setup.
- **Number of draws:** compare `rng.state` with a second generator, as described there. "No draws" means the state did not change.
- **Quiet:** every event is marked as having happened, except those a test names.
- **The moon that ends first:** `act("stillness", {})` also ends the waking moon. It lowers Blood by 1 and moves the calendar by 1 before the sleep begins. With only home held it draws nothing unless Blood falls to 0, which takes one draw for Tether. Two provinces held take two rumour draws of 15, and three take three of 30.

"Sleep" below means `act("stillness", {})`.

| # | Rule | Set up | Do | Expect |
|---|---|---|---|---|
| 1 | S1 | New game; then again with Blood 0, `wounded` true, home Suspicion 9, Tether 1 | `options()` | `stillness` is available both times, with `reason` `""`, `chance` -1 and `parts` `[]` |
| 2 | S1 | An event pending; hunters pending; the game over | `options()`, sleep | Unavailable and refused with `choice_pending`, `choice_pending` and `game_over`; equal snapshots |
| 3 | S1 | Blood 5 | One wait, then sleep | One moon asleep: `months_passed` 2, `waking_moons_ended` 1, `actions_left` 3, Blood 3, `cause` `chosen`. No draws |
| 4 | S2 | Blood 1, `starving_moons` 2; draw `[11, 100]` | Three waits | A sleep of 1 moon, `cause` `forced`; Blood 0, `starving_moons` 0, `actions_left` 3 |
| 5 | S2 | As 4 with `starving_moons` 1 | Three waits | No sleep. `last_sleep` is `{}`, `starving_moons` 2 |
| 6 | S2 | As 4 | Sleep | Exactly one sleep, `cause` `chosen`, `reign.sleeps` 1 |
| 7 | S3 | Blood 5; each Tether from 10 down to 1 in turn | Sleep | `length` and `moons_slept` are 1, 1, 1, 1, 1, 3, 6, 12, 60, 600; `months_passed` is 1 more than that; Tether unchanged; no draws |
| 8 | S3 | Tether 4, Blood 1; draw `[1, 10]` | `sleep_preview()`, then sleep | The preview says 6. Tether falls to 3 at step 1 and the sleep is 12 moons |
| 9 | S4 | Tether 1, Blood 1, `months_passed` 6; draw `[1, 10]` | Sleep | `ending_sleep`; `months_passed` 7; `account().year` 987; `reign.sleeps` 0; `last_sleep` `{}`; no `sleep_began`; one draw |
| 10 | S5, S6, S9 | **Example A:** `months_passed` 7, Blood 5, Tether 2, `wounded` true, the Grips and Suspicions of its table; draws 3 × `[31, 100]` for rumour | Sleep | Every "after" value of Example A; `provinces_lost` `["dolj"]`; exactly 3 draws |
| 11 | S5 | The log of 10 | | Grip entries only at `months_passed` 32 and 56, Blood entries with `why` `sleep` only at 15, 22, 29 and 36. Exactly one note `province_lost`, for `dolj` with `why` `sleep`, straight after the Grip entry of Dolj at 56. In each moon the calendar entry is first, then fading, growth, Grip, Blood. At 12 the fading entry (Mehedinți, to 2) comes before the growth entries; at 36 the growth entries come before the Blood entry |
| 12 | S5 | Iron 0, Food 0, otherwise as 10 | Sleep | Iron 4, Food 2, which is the income of the waking moon only. No `income` or `rumour` entries after `sleep_began` |
| 13 | S5 | Blood 5, Tether 4 | Sleep, then sleep again | 6 moons each. Blood 5 to 4 (moon end), 3 (waking), 2, 1. No entry with `why` `sleep` changes Blood: 12 moons in two sleeps never reach a 7th moon |
| 14 | S5 | Dolj and Gorj Suspicion 10; draw `[1, 55]` | Sleep, then `choose(0)` | Hunters come at step 6 for Dolj. Gorj is 10 before and after the one moon asleep; no second visit; one draw |
| 15 | S6 | Tether 1, Blood 5, home and Gorj Grip 12; draws 2 × `[16, 100]` | Sleep | Home 9 and held; Gorj 0 and in `provinces_lost`, its Grip passing from 9 to 8 at moon 96, where the note `province_lost` for `gorj` follows at once and is the only one; people 1054 everywhere; Blood 0; 2 draws |
| 16 | S7 | Home Suspicion 9, Blood 5; first draw exactly 9, then `[1, 40]`; again with first draw exactly 10 | Sleep | Found, two draws. Not found, one draw |
| 17 | S7 | Home Suspicion 1; first draw exactly 1, then `[1, 40]`; again exactly 2 | Sleep, with Blood 5 | Found. Not found. So the chance is 1 and not 5 |
| 18 | S7 | Home Suspicion 0, Gorj 9, Blood 5 | Sleep | Not found, no draws |
| 19 | S7 | Home Suspicion 1, `months_passed` 1, Blood 5 | Sleep | `months_passed` reaches 3 in the moon asleep and Suspicion fades to 0 first: no draws |
| 20 | S8 | **Example B:** `months_passed` 3, Blood 5, Tether 4, `fortification` 1, home Suspicion 6, Gorj 8; draws `[7, 100]`, `[1, 5]`, `[51, 100]` | Sleep | Every final value of Example B; `hunters_province` `gorj`; `pending` was never `hunters`; 3 draws |
| 21 | S8 | Home Suspicion 9, Blood 5, `fortification` 0, 1, 2, 3; first draw `[1, 9]`, second exactly 40, 50, 60, 70; then exactly 41, 51, 61, 71 | Sleep | Won each time; lost each time. Repeat the first set with `wounded` true and with Body, Mind and Soul 10: the same results |
| 22 | S8 | Home Suspicion 1, Dolj 8, Gorj 8, Blood 5; draws `[1, 1]`, `[1, 40]` | Sleep | Dolj 5, Gorj 8, home 1 |
| 23 | S8 | Home Suspicion 3, Blood 5; draws `[1, 3]`, `[1, 40]` | Sleep | Won; home is still 3, not 5 |
| 24 | S8 | **Wounded and loses:** `wounded` true, home Suspicion 9, Tether 3, Blood 5; draws `[1, 9]`, `[41, 100]` | Sleep | `ending_destroyed`; `survived` false; `moons_slept` 1; no `woke` entry; `actions_left` 0; 2 draws |
| 25 | S8, S9 | **Found on the first moon:** as 24 with the second draw `[1, 40]` | Sleep | Awake, `months_passed` 2, `moons_slept` 1, still `wounded`, Blood 3, home Suspicion 5 |
| 26 | S8, S9, S10 | **Found on the last moon:** Tether 3, Blood 5, `wounded` true, home Suspicion 9; `waking_strange` not marked; draws 11 × `[10, 100]`, `[1, 5]`, `[1, 40]` | Sleep | `moons_slept` 12, `discovered` true, still `wounded`, Blood 2, `months_passed` 13, home Suspicion 5; `waking_strange` is pending; 13 draws |
| 27 | S10 | As 26 with draws 10 × `[10, 100]`, `[1, 5]`, `[1, 40]` | Sleep | `length` 12, `moons_slept` 11, no event pending, `actions_left` 3 |
| 28 | S9 | `wounded` true, Blood 5 | Sleep | One moon, undisturbed: `wounded` false |
| 29 | S9 | **Starts at 0 Blood:** Blood 0, Tether 3, `starving_moons` 1; draw `[11, 100]` | Sleep | 12 moons; Blood 0, `starving_moons` 0, `actions_left` 3. No Blood entry after `sleep_began`. Then set a new `rng` with draw `[11, 100]` and wait three times: `starving_moons` 1 and no new sleep |
| 30 | S9 | **Wakes with 0 Blood:** Blood 2, Tether 7 | Sleep | Blood 1 when the sleep begins, 0 after waking; `starving_moons` 0; `hunt_gentle` at home unavailable, `hunt_kill` available |
| 31 | S11 | The sleeps of 10, 20 and 24 | Read `last_sleep` | All the keys, with the types in S11. `to - from` is `moons_slept`. Starting from `before` and adding the `change` entries between `log_from` and `log_to` gives `after`. There is one `months_passed` entry for each moon slept. The notes `province_lost` between them name exactly the provinces in `provinces_lost`. The first entry is `sleep_began`; the last is before any `game_over`, event or `new_moon` entry |
| 32 | S11 | After 10 | Change a value inside `last_sleep.after`; then `new_game` | Lord and provinces unchanged; then `last_sleep` is `{}` |
| 33 | S12 | Each Tether from 10 to 1; home Suspicion 0, 4 and 10 | `sleep_preview()` | `length` from the table, `chance` 0, 4 and 10; equal snapshots before and after. Gorj at 9 does not change it. Before any `new_game`, `{}` |
| 34 | S13 | The log of 20, from `log_from` | | Notes, rolls and changes in the order of S13 with its `why` values; the discovery rolls name home, the defence roll names Gorj |

## Open questions

Each is settled here with the simplest option, so nothing waits on an answer.

From the order:

1. **When a chosen sleep begins.** The waking moon ends in the normal order and the sleep begins after step 8. So choosing to sleep still costs the moon's 1 Blood, and hunters or events can come first.
2. **Rolls.** The limits of 5 and 95 do not apply to discovery, which is a background chance. The defence, from 40 to 70, never meets them.

Chosen by the analyst:

3. **When the length is fixed.** When the sleep begins, not when it is chosen. A lord who goes to sleep with 1 or 0 Blood has a 10% chance of losing 1 Tether first, and so may sleep longer than they were shown.
4. **A sleep disturbed on its last moon** does not heal a wound, though every moon of it was slept.
5. **The moon of discovery counts as slept,** because its calendar step has happened.
6. **Suspicion already at 5 or less when hunters find the lord** stays as it is. The decisions say the province "falls to 5", which was written with 10 in mind.
7. **A wound does not lower the defence asleep.** The decisions give the chance as 40 + 10 × fortification and mention the 10 for a wound only for hunters met awake.
8. **Waking at 0 Blood** is allowed and costs nothing more. The alternative is that a lord without Blood cannot wake, which could end the game without a choice.
9. **Grip also falls in provinces that are not held.** The decisions say "every province".
10. **The chance shown is for one moon,** as things stand now. The chance over the whole sleep would be more honest for long sleeps, but it depends on the month and is harder to explain.
11. **`last_sleep` and `sleep_preview()`** are additions of this spec to the engine. `time-and-moon.md` lists them (R2, R18).
12. **A forced sleep has no warning of its own.** `starving_moons` is in the state, so `play-screen.md` can show how close it is.
