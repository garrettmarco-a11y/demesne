# The 500-game test and its three strategies

A headless test that plays 500 full games with each of three simple strategies,
**gentle**, **cruel** and **random**, and prints how often each takes all six
provinces. `hub/decisions.md` wins over this file.

The test fails if a game breaks: an error, a number outside its limits, Severin
lost, or a game that never ends. The percentages are information for the owner.
**No percentage passes or fails the test.** The figures in `hub/decisions.md` came
from other strategies and a quick simulation, so they are not targets.

The player sees none of this. The game's rules are in the other specs; this one
adds none.

## 1. Files

| File | Holds |
|---|---|
| `tests/test_simulation.gd` | The `test_*` methods, the loop that plays a game, the checks, the printed lines |
| `tests/sim_strategies.gd` | The three strategies. Its name does not start with `test_`, so `tests/run_tests.gd` does not run it as a test |

Both are `RefCounted`. Nothing in `scripts/` changes for this test, and
`tests/run_tests.gd` does not change. Each `test_*` method returns `""` to pass or
a message to fail.

## 2. What a strategy is given

A strategy answers two questions. It changes nothing.

| Asked | Given | Answers |
|---|---|---|
| Which action? (`pending` is `""`) | facts, the available options, its generator | One of those options. Its `action` and `args` go to `act` unchanged |
| Which choice? (`pending` is not `""`) | facts, `pending`, `pending_info`, its generator | An index for `choose` |

**The available options** are those of `options()` with `available` true, in the
order `options()` gives them (`time-and-moon.md`, R18). `chance` is -1 for an
action without a roll.

**Facts** is a Dictionary made by one function in the test, the only place that
reads the game's state. It holds only what a player can see:

- `body`, `mind`, `soul`, `blood`, `tether`, `wounded`, `starving_moons`, `iron`, `food`, `fortification`, `actions_left`;
- for each province, in list order: `id`, `home`, `people`, `grip`, `suspicion`, `held`, and the Grip it needs and its maximum Grip, asked of `SimMap` (`provinces.md`).

A strategy never gets the engine, the game's generator or an event's effects. It
names actions, and events by id, but never a province.

### Words used in the rules

- **List order:** the order of the provinces in the data file.
- **Quietest:** among the provinces for which the named action is available, the one with the lowest Suspicion. Ties: first in list order.
- **Loudest:** the same with the highest Suspicion. Ties: first in list order.
- **The next province** for a way of binding: among the provinces that are **not held** and for which that way is available, the one that needs the fewest more Grip to be held. Ties: the higher `chance`, then first in list order.

## 3. Choosing an action

Gentle and cruel go down their list and take **the first rule whose condition is
true and whose action is available**. A rule whose action is not available, or for
which there is no province, is passed over. The last rule is `wait`, which is
always available when an action is asked for, so there is always exactly one move.
Neither draws from its generator.

### Gentle

| # | Condition | Move |
|---|---|---|
| G1 | `hunt_gentle` is available nowhere (so Blood is 0) | `hunt_kill` in the quietest province |
| G2 | Some province has Suspicion 7 or more and can be given bounty | `bounty` in the loudest |
| G3 | Wounded, Blood 3 or more, and `actions_left` is 1 | `stillness` |
| G4 | Blood 2 or less | `hunt_gentle` in the quietest province |
| G5 | Tether 5 or less | `meditate` |
| G6 | Mind below 8 | `study` with `attribute` `"mind"` |
| G7 | always | `bind_bargain` in the next province. Pay with whichever of Iron and Food there is more of, among those the option allows; if equal, Iron |
| G8 | always | `study` with `attribute` `"mind"` |
| G9 | always | `wait` |

G1 is the only rule that kills, so gentle never chooses to kill while it can feed
another way. In G2 "loudest" looks only at provinces where `bounty` is available,
and that province must itself have 7 or more.

### Cruel

"Hot" means that some province, held or not, has Suspicion 7 or more. "A long
sleep" is one of 6 moons or more, which is Tether 4 or less (`stillness.md`).

| # | Condition | Move |
|---|---|---|
| C1 | Blood 1 or less | `hunt_kill` in the quietest province |
| C2 | Tether 2 or less | `meditate` |
| C3 | Wounded, or hot with Tether 4 or less; and Blood 4 or more | `stillness` |
| C4 | Wounded, or hot with Tether 4 or less; and Blood 3 or less | `hunt_kill` in the quietest province |
| C5 | always | `bind_fear` in the next province |
| C6 | always | `wait` |

Cruel never uses `hunt_gentle`. C2 keeps it from sleeping for 60 moons or more,
which would cost most of what it holds, and from Ataraxia. C4 feeds it before a
sleep. C3 uses no check of `actions_left`: the actions left are lost.

### Random

Count the available options, `n`. Draw once, `randi_range(0, n - 1)`, from the
strategy's own generator, and take the option at that position. Every option counts
once, so an action with six possible provinces is six times as likely as one
without any. The draw is made even when `n` is 1.

## 4. Answering hunters and events

**Hunters.** Gentle and cruel take the choice with the highest `chance`. Ties: the
lowest index. All three answers are always available.

**Events.** Gentle and cruel take the first index in this table whose choice is
available. If the event is not in the table, or none of those listed is available,
they take the lowest available index.

| Event | Gentle | Cruel |
|---|---|---|
| `gates_of_trajan` | 0, 2 | 1 |
| `first_death` | 0 | 2 |
| `second_province` | 0 | 0 |
| `the_priest` | 1, 0 | 2 |
| `the_steward` | 0, 1 | 1 |
| `mirror_night` | 2, 0 | 1 |
| `the_starving` | 0, 1 | 1 |
| `pecheneg_riders` | 0, 2 | 1 |
| `waking_strange` | 0 | 1 |
| `the_rival` | 0 | 2 |

**Random,** for both: list the available indexes in rising order, draw once as in
section 3, and take that one.

Every event has a choice without a cost (`events.md`), so there is always an
answer.

## 5. Seeds

Games are numbered `i` = 1 to 500, the same for each strategy.

| Generator | Seed | Used by |
|---|---|---|
| The game's | `hash(i)` | Given to `new_game`. Nothing in the test draws from it |
| The strategy's | `hash(1000000 + i)` | The random strategy only |

They are two separate `RandomNumberGenerator` objects, both seeded afresh for each
game. So a strategy's own choices never use up a draw of the game's, and any game
can be played again alone from its strategy and number. `hash` is used because
neighbouring seeds can give similar numbers; `time-and-moon.md` does the same.

The lord's name is `"Test"`. One `SimEngine` is made for each strategy and used
for its 500 games, with `new_game` before each.

## 6. Playing one game

1. Seed both generators and call `new_game`. It must return `ok` true. Make the checks of section 7.
2. While `ending` is `""`: ask the strategy, make the one call to `act` or `choose`, and make the checks. This is one **step**.
3. If the game has not ended after **200 steps**, it fails as a game that never ends.
4. When it ends, count its ending.

A game cannot need 200. At most 36 waking moons of 3 actions are 108 steps, one
visit by hunters in each moon end is 36, and ten events are 10: 154 together. The
rest is room for events added later.

## 7. Checks after every step

The call must return a result with `ok` true. Then every number must be a whole
number within these limits, both ends included:

| Value | Least | Most |
|---|---|---|
| `body`, `mind`, `soul` | 0 | 10 |
| `blood` | 0 | 5 |
| `tether` | 0 | 10 |
| `grip`, in every province but the home one | 0 | 3 + 2 × defence + 3 |
| `grip`, in the home province (Severin) | 3 + 2 × defence, which is 9 | 3 + 2 × defence + 3, which is 12 |
| `suspicion`, in every province | 0 | 10 |
| `iron`, `food` | 0 | no limit |
| `people`, in every province | 1 | 1,000,000,000 (`provinces.md`) |
| `fortification` | 0 | 3 |
| `actions_left` | 0 | 3 |
| `waking_moons_ended` | 0 | 36 |

And:

- The home province is held, as `SimMap` reports it.
- `pending` is `""`, `"event"` or `"hunters"`. If the game goes on, at least one option is available when it is `""`, and at least one choice when it is not.
- `ending` is `""` or one of the four ending ids.
- If gentle used `hunt_kill`, no `hunt_gentle` was available. Cruel never used `hunt_gentle`.

The limits are written in the test as numbers. They are **not** read from
`SimBalance`, or a wrong constant there would pass. Defence is read from the
province data.

**Errors.** A script error in Godot stops only the function it happens in, and the
test would go on. So for as long as a strategy's games run, the test listens with a
`Logger` added by `OS.add_logger` and removed again at the end. Any error it
receives, script error or `push_error`, fails the game; warnings
(`ERROR_TYPE_WARNING`) do not. Tried in Godot 4.8 with `--headless`: both kinds of
error and the warning reach `_log_error`, and nothing does after the removal.

**Failing.** The first fault ends that test method at once. The message names the
strategy, the game, the step, the move and the fault:

```
cruel, game 212, step 47, bind_fear {"province": "gorj"}: suspicion in gorj is 11, limit 0 to 10
```

A game that never ends gives `cruel, game 212: no ending after 200 steps`. A name
of a province in such a message comes from the game's state.

## 8. What is printed

Each strategy has its own method, `test_gentle_500_games`, `test_cruel_500_games`
and `test_random_500_games`. When all 500 of its games have ended without a fault,
it prints exactly one line with `print`, in this form:

```
SIMULATION <strategy>: 500 games, ending_demesne <n>, ending_time <n>, ending_destroyed <n>, ending_sleep <n>, all six <p>%
```

- `<strategy>` is `gentle`, `cruel` or `random`.
- `<n>` is a whole number without padding. All four are always there, also when 0. They add up to 500.
- `<p>` is the share of games that ended with `ending_demesne`, in percent, with exactly one decimal and a full stop.

With invented numbers:

```
SIMULATION gentle: 500 games, ending_demesne 123, ending_time 370, ending_destroyed 7, ending_sleep 0, all six 24.6%
```

A test that fails prints no such line. No time, date or speed is printed, so the
lines are the same on every run.

## 9. The same result every run

**The same seeds give the same three lines on every run,** because all chance comes
from the seeded generators. This is tested in two ways:

- `test_same_seeds_same_games` plays games 1 to 25 of each strategy on one engine, in rising order. Then it plays them again on a **new** engine in falling order. For each game the number of steps and the whole `snapshot()` at the end must be equal. Playing in the other order also shows that nothing leaks from one game into the next.
- The builder runs the whole test command twice and compares the three `SIMULATION` lines. Both outputs go in the order's report.

## 10. Time limit

| Test | Limit |
|---|---|
| Each of the three 500-game tests | 100 seconds |
| `test_same_seeds_same_games` | 30 seconds |

Together that is at most 5 and a half minutes of the 15 the GitHub checks allow,
which leaves the rest for the download, the import and the other tests. The time is
read with `Time.get_ticks_msec()` after each game. Past the limit the test fails
with `gentle: over 100 seconds after 312 games`. If it is too slow, make the rules
or the test faster; do not play fewer games.

`snapshot()` is not called after every step, because it copies the whole log.

## 11. Testing the test

In the same file, all headless.

### The strategies choose as written

Each row: `new_game`, set the fields named, ask the strategy once. Nothing else is
set, so Blood is 2, Tether 7, Mind 5, Iron and Food 0 unless the row says so. No
roll is made, so there is no chance to fix. "Home" is Severin.

| # | Strategy | Set | Expect |
|---|---|---|---|
| P1 | gentle | nothing | G4: `hunt_gentle` in Gorj |
| P2 | gentle | Blood 0 | G1: `hunt_kill` in Gorj |
| P3 | gentle | Gorj Suspicion 1 | G4: `hunt_gentle` in Mehedinți |
| P4 | gentle | Home Suspicion 7, Food 3 | G2: `bounty` at home |
| P5 | gentle | Home Suspicion 7, Food 2, Blood 3, Mind 8 | G7: `bind_bargain` in Mehedinți, `pay` `food` |
| P6 | gentle | Wounded, Blood 3, `actions_left` 1; then `actions_left` 2 | G3: `stillness`; then G6: `study` Mind |
| P7 | gentle | Blood 3, Tether 5 | G5: `meditate` |
| P8 | gentle | Blood 3, Mind 8, Iron 2, Food 2; then Food 3 | G7: Mehedinți, `pay` `iron`; then `food` |
| P9 | gentle | Blood 3, Mind 8; then Mind 10 | G8: `study` Mind; then G9: `wait` |
| P10 | cruel | nothing | C5: `bind_fear` in Mehedinți |
| P11 | cruel | Blood 1; then Blood 0 | C1: `hunt_kill` in Gorj, both times |
| P12 | cruel | Tether 2 | C2: `meditate` |
| P13 | cruel | Home Suspicion 7, Tether 4, Blood 4; then Blood 3 | C3: `stillness`; then C4: `hunt_kill` in Gorj |
| P14 | cruel | Home Suspicion 7, Tether 5, Blood 4 | C5: `bind_fear` in Mehedinți |
| P15 | cruel | Wounded, Blood 4 | C3: `stillness` |
| P16 | cruel | Mehedinți Grip 7 | C5: `bind_fear` in Oltenia Plains, which needs only 3 |
| P17 | gentle, cruel | Hunters waiting; then the same with Mind 7 set before they came | 0; then 1 |
| P18 | gentle, cruel | For each event of section 4, a made-up `pending_info`: all three choices available; then, for gentle where two are listed, the first one unavailable; then an unknown event id with only 1 and 2 available | The first listed; the second listed; 1 |
| P19 | random | New game; 1,000 picks with the strategy's generator seeded `hash(1)`, without acting | Every available option is picked at least once, never an unavailable one. The game's generator has not moved |
| P20 | random | An event with choices 0 and 2 available, 100 picks, same seed | Only 0 and 2, each at least once |

P9 sets Iron and Food to 0, so that no bargain can be paid. In P1 to P16 the
engine's own `options()` is used, so each answer is also given to `act`, which must
accept it.

### The checks can fail

| # | Do | Expect |
|---|---|---|
| F1 | Give the check function good facts, then a copy with one value just outside each limit of section 7, one at a time, and one with the home province not held | `""` for the good facts; a message naming the value for each other |
| F2 | Play a game with the limit of 200 steps replaced by 5 | `no ending after 5 steps` |
| F3 | The function that makes the line of section 8, with the counts 123, 370, 7, 0; then 0, 500, 0, 0; then 500, 0, 0, 0 | The example exactly; `all six 0.0%`; `all six 100.0%` |
| F4 | With the `Logger` on, call `push_error("expected by the test")` once; then `push_warning` once | One error noticed; the warning not. This prints one error in the output, which is expected |

## 12. Measured results

Filled in by a later spec order from the three printed lines. For information only.

| Strategy | `ending_demesne` | `ending_time` | `ending_destroyed` | `ending_sleep` | All six, percent |
|---|---|---|---|---|---|
| Gentle | PENDING: after order for the 500-game test | PENDING: after order for the 500-game test | PENDING: after order for the 500-game test | PENDING: after order for the 500-game test | PENDING: after order for the 500-game test |
| Cruel | PENDING: after order for the 500-game test | PENDING: after order for the 500-game test | PENDING: after order for the 500-game test | PENDING: after order for the 500-game test | PENDING: after order for the 500-game test |
| Random | PENDING: after order for the 500-game test | PENDING: after order for the 500-game test | PENDING: after order for the 500-game test | PENDING: after order for the 500-game test | PENDING: after order for the 500-game test |

When a rule or a number in `SimBalance` changes, the lines change too. That is not
a fault; the table is then out of date until a spec order renews it.

## Open questions

Each is settled here with the simplest option, so nothing waits on an answer.

1. **The strategies themselves.** Every threshold in section 3 (Suspicion 7, Blood 2, 3 and 4, Tether 2, 4 and 5, Mind 8) and every event answer in section 4 is the analyst's. They are meant to be simple and recognisable, not the best play.
2. **Gentle kills at 0 Blood.** No other way to hunt is left then. It could wait for an event or sleep instead, but neither is a way to feed that it can choose.
3. **Gentle binds only by bargain.** Awe is not cruel, but it spends the Blood that gentle gathers slowly.
4. **Cruel binds only by fear,** never fortifies and never gives bounty. Long sleeps are its only answer to Suspicion.
5. **Random counts options, not actions,** so hunting and binding are more likely than waiting or sleeping.
6. **All three strategies play the same 500 game seeds.** The games still differ as soon as the moves do.
7. **Strategies name events by id.** An event added later is answered with its first available choice until someone adds it to the table.
8. **200 steps, and the time limits,** are the analyst's. The time limits have not been measured, because the rules are not built yet.
9. **Form of an option.** This spec uses `action`, `args` and -1 from `time-and-moon.md`, as `hub/decisions.md` rules under "Corrections the specs need". Fewest people is 1 for the same reason.
10. **Any engine error fails a game,** even one that leaves the numbers right. The alternative is to count only script errors.
