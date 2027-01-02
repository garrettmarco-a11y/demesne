# The lord, hunting, study and meditation

Authority: `hub/decisions.md` (The lord; Actions; The end of a waking moon). If
this file and that one disagree, that one wins.

This spec covers:

- the lord's numbers and their limits;
- the actions `hunt_gentle`, `hunt_kill`, `study`, `meditate` and `wait`;
- step 1 of the end of a waking moon (Blood and starvation);
- how **every** chance in the game is worked out and split into parts, and the
  reasons that apply to every action.

Code: `scripts/sim/lord.gd` (`SimLord`), called by `scripts/sim/engine.gd`
(`SimEngine`). Numbers: `scripts/sim/balance.gd` (`SimBalance`), listed in
section 10.

Owned elsewhere, and only named here:

| Subject | Spec |
|---|---|
| Actions left, when a moon ends, the order of its steps, endings, the form of options, results and log entries | `time-and-moon.md` |
| Held, Grip, people growing, the Bind actions | `provinces.md` |
| Suspicion's limits, hunters, wounds, `fortify`, `bounty` | `suspicion-and-hunters.md` |
| What happens at Tether 0, forced sleep, waking | `stillness.md` |
| Events that follow an action | `events.md` |
| How options and the log are drawn, and the sentences put together | `play-screen.md` |

The rules hand over ids and numbers, never a sentence. The sentences in this spec
are the text the interface shows for those ids.

## 1. What the player sees and does

The player sees Body, Mind, Soul, Blood (with its name) and Tether. They choose
a province and hunt there, gently or to the death; or study one attribute; or
meditate; or wait. Before choosing they see each action's chance and the parts
that add up to it, or one plain sentence saying why it cannot be used. Each of
these actions uses one action, whether it succeeds or fails. The log then says
what changed, by how much and why.

## 2. The lord's numbers

| Field | Start | Least | Most |
|---|---|---|---|
| `body` | 5 | 0 | 10 |
| `mind` | 5 | 0 | 10 |
| `soul` | 5 | 0 | 10 |
| `blood` | 2 | 0 | 5 |
| `tether` | 7 | 0 | 10 |
| `wounded` | false | | |
| `starving_moons` | 0 | 0 | no limit of its own |

All are whole numbers except `wounded`.

Blood has three names, worked out from the number and never stored:

| Blood | Name |
|---|---|
| 0 | Starving |
| 1, 2 | Hungry |
| 3, 4, 5 | Satiated |

### Passing a limit

A change that would pass a limit stops at the limit. The excess is lost: it is
not stored, refused or turned into something else. The rest of the action
happens as normal. This holds for every source of change, including events and
hunters.

- Blood 4, +3: Blood becomes 5. The actual change is +1.
- Blood 5, +1: Blood stays 5. The actual change is 0.
- Blood 1, -2: Blood becomes 0. The actual change is -1.

`SimLord` has one function that makes such a change and returns the **actual**
change. The log always has the actual change, and no entry when that is 0
(section 9). Nothing else writes to `body`, `mind`, `soul`, `blood` or `tether`, except the start of a game and a
test's setup.

A **cost** is different from a loss. An action with a cost the lord cannot pay in
full is unavailable, so a cost never stops at a limit. None of the actions in
this spec has a cost beyond the action itself.

## 3. The form of an action option

`options()` returns an array of dictionaries, one for each action **and each
target it could have**. The form is the one in `time-and-moon.md` (R18), and every
action in the game uses it.

| Key | Type | Meaning |
|---|---|---|
| `action` | String | The action, such as `"hunt_gentle"` |
| `args` | Dictionary | Exactly what to pass to `act`. `{}` if there is nothing to choose |
| `available` | bool | Whether `act` would accept it now |
| `reason` | String | `""` when available. Otherwise the id of the reason, never a sentence |
| `chance` | int | The final chance in percent, or -1 when the action always works and makes no roll |
| `parts` | Array | What adds up to the chance, in order. `[]` when `chance` is -1 |

Each part is `{"label": String, "value": int}`.

Argument keys: `province` holds a province id; `attribute` holds `"body"`,
`"mind"` or `"soul"`.

| Action | One option for each | `args` |
|---|---|---|
| `hunt_gentle`, `hunt_kill` | province in the game, reachable or not | `{"province": id}` |
| `study` | attribute, in the order Body, Mind, Soul | `{"attribute": id}` |
| `meditate`, `wait` | (one option only) | `{}` |

Provinces come in the order of the province list. Options come in this order of
action: `hunt_gentle`, `hunt_kill`, `study`, `meditate`, `bind_fear`,
`bind_bargain`, `bind_awe`, `fortify`, `bounty`, `stillness`, `wait`.

### Rules

1. **An unavailable option is still listed,** with the id of its reason. Its
   `chance` and `parts` are still filled in as usual.
2. **One reason only.** If several apply, the first in the order given for that
   action is used.
3. **The parts always add up to the chance,** exactly.
4. **A limit is a part.** When a limit changes the total, the last part is
   labelled `At most 70` or `At least 5` (with the limit's number), and its value
   is the difference it made. When a limit changes nothing there is no such part.
5. **Other parts are always listed,** even when worth 0. The first is `Base`. An
   attribute's label is its name and present value, such as `Body 5`. A label that
   would need the display name of Tether is an id instead (`low_tether` in
   `provinces.md`), and the interface has the words.
6. `options()` **changes nothing and draws nothing** from the generator.
7. `act` works out availability and chance with the same code as `options()`, so
   the player never rolls against a number they were not shown.
8. `act` on an unavailable option, or with an action or argument that is not in
   the list, is **refused**: no number changes, no action is used, nothing is
   drawn and nothing is logged. What the call returns is in `time-and-moon.md`
   (R21). A missing or unknown province or attribute is the invalid call
   `bad_args`, and is checked before any reason of the action's own.

### Working out a chance

1. Add `Base` and the other parts.
2. If the total is above the action's cap, lower it to the cap. An action without
   a cap of its own uses 95.
3. If the total is below 5, raise it to 5.

One shared function does this for every roll the lord makes, including those in
other specs. It takes the list of parts and the cap, and returns the chance and
the finished list.

Example with made-up parts: 20 + 25 - 75 = -30 becomes 5, and the last part is
`At least 5`, +35.

### Making a roll

Draw `rng.randi_range(1, 100)` once. It succeeds if the number is equal to or
below the chance. Nothing is drawn when there is no roll (`chance` -1).

## 4. Reasons that apply to every action

These come before any action's own reasons, in this order. `time-and-moon.md`
decides when each is true.

| Reason id | When | Text |
|---|---|---|
| `game_over` | The game has ended | `The story has ended.` |
| `choice_pending` | `pending` is not empty | `Something else needs your answer first.` |

"The general reasons" below means these two. The three binds have their own words
for them, in `provinces.md` section 5; `play-screen.md` says which text is shown
for the other actions.

Having no actions left is not a reason: the moon ends by itself when the last
action is spent.

In all texts in this spec, `{province}` is replaced by the province's name from
the province data and `{tether}` by the display name of `tether` from
`assets/data/names.json`. The interface does this. Neither name, and none of these
texts, is written in the rules code. The examples below show `{tether}` as
"Tether".

## 5. Hunting

### Where

A province that is held, or that borders a held one. Borders with regions that
are not in the game do not count. Held is defined in `provinces.md`. At the
start the lord can hunt in Severin, Gorj and Mehedinți, and not in Oltenia
Plains, Dolj or Olt.

### Chance

Both kinds of hunt: 40 + 5 × Body. No cap of its own.

| Body | Parts | Chance |
|---|---|---|
| 0 | Base 40, Body 0 +0 | 40 |
| **5 (start)** | Base 40, Body 5 +25 | **65** |
| 10 | Base 40, Body 10 +50 | 90 |

Nothing about the province, and nothing about Blood, changes the chance.

### When it is unavailable

Checked in this order.

| Applies to | Reason id | When | Text |
|---|---|---|---|
| both | the general reasons | section 4 | section 4 |
| both | `out_of_reach` | The province is neither held nor next to a held one | `{province} is not yours and does not border anything you hold.` |
| `hunt_gentle` | `starving` | Blood is 0 | `You are starving. You could not stop before they were dead.` |

A starving lord can still choose `hunt_kill`. A call to `hunt_gentle` at 0 Blood
is refused like any other unavailable action; it does not turn into a killing.

Blood 5 does **not** make hunting unavailable. The Blood is wasted and everything
else about the hunt still happens.

The number of people never makes hunting unavailable. The fewest a province can
have is 1 (`provinces.md`).

### What happens

Changes are made, and logged, in the order written.

**Failure, either kind:** Suspicion +1 in that province. Nothing else.

**Success, `hunt_gentle`:** Blood +1. Nothing else. No Tether is lost and nobody
dies.

**Success, `hunt_kill`:**

1. Blood +3.
2. Suspicion +2 in that province.
3. People -1 in that province, not below 1. At 1 person the number stays 1.
4. Tether, as below.

Suspicion stops at its own limit, by the rule in `suspicion-and-hunters.md`.

A successful `hunt_kill` is what "feed to the death" means in `events.md`, and
the province hunted in is that event's "that province". A failed one kills nobody
and does not count.

### The Tether cost of killing

Look at Tether as it is after step 3 (nothing earlier in the hunt changes it).

| Tether | Cost |
|---|---|
| 5 to 10 | Always 1. Nothing is drawn |
| 1 to 4 | Draw `rng.randi_range(1, 100)`. 1 to 25: lose 1. 26 to 100: lose nothing |
| 0 | Nothing to lose, and nothing is drawn. The game has already ended by then |

The 25 is a background chance: it has no parts, and the limits of 5 and 95 do not
apply to it. The player is not shown this roll among the hunt's parts, because it
does not affect whether the hunt succeeds.

### Order of random draws inside one hunt

1. The hunt roll. Always drawn.
2. The Tether roll. Drawn only if the hunt was `hunt_kill`, it succeeded, and
   Tether is 1 to 4.

There are no others. A hunt makes one draw or two.

### Worked cases

| Before | Action and draws | After |
|---|---|---|
| Starting lord, Severin | `hunt_gentle`, 65 | Blood 3. Everything else the same |
| Starting lord, Severin | `hunt_gentle`, 66 | Severin Suspicion 1. Blood still 2 |
| Starting lord, Severin | `hunt_kill`, 65 | Blood 5, Suspicion 2, people 99, Tether 6 |
| Tether 5 | `hunt_kill` succeeds; no second draw | Tether 4 |
| **Tether 4** | `hunt_kill` succeeds, then 25 | Tether 3 |
| **Tether 4** | `hunt_kill` succeeds, then 26 | Tether 4. Blood, Suspicion and people change as usual |
| **Tether 1** | `hunt_kill` succeeds, then 25 | Tether 0. Blood, Suspicion, people and Tether all change and are logged, then `stillness.md` takes over |
| **Tether 1** | `hunt_kill` succeeds, then 26 | Tether 1. Play goes on |
| Tether 4 | `hunt_kill` fails | Suspicion +1 only. No second draw |
| **Blood 5** | `hunt_gentle` succeeds | Blood stays 5. The action is used |
| **Blood 5** | `hunt_kill` succeeds | Blood stays 5. Suspicion +2, people -1 and the Tether cost all happen |
| Blood 0 | `hunt_kill` succeeds | Blood 3 |
| **People 1** | `hunt_kill` succeeds | People stay 1, with no `people` entry. Blood, Suspicion and the Tether cost as usual. Both hunts there stay possible |

## 6. Study

The player chooses Body, Mind or Soul.

**Chance:** 40 + 4 × Mind, at most 70. Mind is used whichever attribute is being
studied.

| Mind | Parts | Chance |
|---|---|---|
| 0 | Base 40, Mind 0 +0 | 40 |
| **5 (start)** | Base 40, Mind 5 +20 | **60** |
| 7 | Base 40, Mind 7 +28 | 68 |
| 8 | Base 40, Mind 8 +32, At most 70 -2 | **70** |
| 10 | Base 40, Mind 10 +40, At most 70 -10 | **70** |

**Success:** +1 to the chosen attribute. **Failure:** nothing changes.

A success in Mind raises the chance of the next study, not of the one just made.

**Unavailable,** in this order:

| Reason id | When | Text |
|---|---|---|
| the general reasons | section 4 | section 4 |
| `attribute_full` | The chosen attribute is 10 | `Your {attribute} is already 10, as high as it can go.` |

`{attribute}` is Body, Mind or Soul. Each attribute is judged alone: Body at 10
does not stop the lord studying Mind.

**Draws:** one, the study roll.

## 7. Meditate

**Chance:** 50 + 5 × Soul, at most 80.

| Soul | Parts | Chance |
|---|---|---|
| 0 | Base 50, Soul 0 +0 | 50 |
| **5 (start)** | Base 50, Soul 5 +25 | **75** |
| 6 | Base 50, Soul 6 +30 | 80 (the cap changes nothing, so it is not listed) |
| 7 | Base 50, Soul 7 +35, At most 80 -5 | **80** |
| 10 | Base 50, Soul 10 +50, At most 80 -20 | **80** |

**Success:** Tether +1. **Failure:** nothing changes.

**Unavailable,** in this order:

| Reason id | When | Text |
|---|---|---|
| the general reasons | section 4 | section 4 |
| `tether_full` | Tether is 7 or more | `Meditation cannot strengthen your {tether} any further.` |

Meditation cannot raise Tether above 7, so at 7 or more it could only waste an
action. Events can raise Tether to 8, 9 or 10; meditation does not lower it
again. The starting lord has Tether 7, so Meditate is unavailable until the first
loss, and then shows 75.

**Draws:** one, the meditation roll.

## 8. Wait, and the Blood part of the end of a moon

### Wait

Always works (`chance` -1, `parts` `[]`). It uses one action and changes nothing
else. Nothing is drawn. It is unavailable only for the general reasons.

### Step 1 of the end of a waking moon

`time-and-moon.md` says when this step happens. Inside it, in order:

1. Blood -1, not below 0.
2. If Blood is now 1 or more: `starving_moons` becomes 0. The step is over.
3. If Blood is now 0: `starving_moons` +1.
4. Then, if Tether is 1 or more, draw `rng.randi_range(1, 100)`. 1 to 10: lose 1
   Tether. 11 to 100: nothing.

The 10 is a background chance, so the limits of 5 and 95 do not apply.

What counts is Blood **after** the loss:

- Blood 1 before the step becomes 0, and this is a starving moon.
- Blood 0 before the step stays 0, and this is a starving moon.
- Blood 2 before the step becomes 1, and the count returns to 0.

Feeding during a moon does not change `starving_moons` when it happens. Only this
step does, and waking (`stillness.md`). Blood lost in any other way, for example
to hunters, never adds to the count.

When the count reaches 3 the lord is forced to sleep at a later step; that rule is
in `time-and-moon.md` and `stillness.md`. Tether reaching 0 here is handled by
`stillness.md`.

This step does not happen in a moon spent asleep.

Example: the starting lord only waits, and no roll costs Tether.

| End of moon | Blood | `starving_moons` |
|---|---|---|
| 1 | 1 | 0 |
| 2 | 0 | 1 |
| 3 | 0 | 2 |
| 4 | 0 | 3 (forced sleep follows) |

## 9. What the log says

The rules add entries in the form of `time-and-moon.md` (R20), in the order things
happen. They hold ids and numbers. This section gives the entries for each outcome
and, beside each entry, the text the interface shows for it.

### The change phrase

The text for a change ends with one of these. `{name}` is the number's name, `{n}`
the entry's `change` with its sign, `{new}` its `now`.

| Case | Phrase |
|---|---|
| The whole change was made | `{name} {n}, now {new}.` |
| A limit stopped part of it | `{name} {n}, now {new}, its limit.` |

A change that a limit stops completely has no entry, and so no text. An entry does
not say that a limit cut it short, so `play-screen.md` leaves out ", its limit".

Names: `Body`, `Mind`, `Soul`, `Blood`, `{tether}`, `Starving moons`,
`Suspicion in {province}`, `People in {province}`. The minus sign is a plain
hyphen.

### Entries

- **P** is the id of the province hunted in.
- A roll has no `what`. The table gives its `success` in that column.
- `<change>` is the change phrase for the number named. A dash means that the interface shows nothing for the entry.
- An entry that a limit leaves out takes its text with it. The others stay, in the same order.

| Outcome | Kind | `what` | `province` | `why` | Text |
|---|---|---|---|---|---|
| **Hunt fails,** either kind | change | `actions_left` | `""` | the action id | – |
| | roll | false | P | the action id | `Your prey gets away and talks.` |
| | change | `suspicion` | P | the action id | `<Suspicion change>` |
| **`hunt_gentle` succeeds** | change | `actions_left` | `""` | `hunt_gentle` | – |
| | roll | true | P | `hunt_gentle` | `You feed gently in {province}.` |
| | change | `blood` | `""` | `hunt_gentle` | `<Blood change>` |
| **`hunt_kill` succeeds** | change | `actions_left` | `""` | `hunt_kill` | – |
| | roll | true | P | `hunt_kill` | `You feed to the death in {province}.` |
| | change | `blood` | `""` | `hunt_kill` | `<Blood change>` |
| | change | `suspicion` | P | `hunt_kill` | `Someone is missed. <Suspicion change>` |
| | change | `people` | P | `hunt_kill` | `The one you fed on is dead. <People change>` |
| and then, Tether 5 to 10 | change | `tether` | `""` | `hunt_kill` | `You have taken a life. <Tether change>` |
| or, Tether 1 to 4 and 1 is lost | roll | true | `""` | `hunt_kill` | – |
| | change | `tether` | `""` | `hunt_kill` | `You have taken a life. <Tether change>` |
| or, Tether 1 to 4 and nothing is lost | roll | false | `""` | `hunt_kill` | `You have taken a life and feel little.` |
| **Study succeeds** | change | `actions_left` | `""` | `study` | – |
| | roll | true | `""` | `study` | – |
| | change | `body`, `mind` or `soul` | `""` | `study` | `Your study of {attribute} bears fruit. <attribute change>` |
| **Study fails** | change | `actions_left` | `""` | `study` | – |
| | roll | false | `""` | `study` | `You study {attribute} and learn nothing new.` |
| **Meditate succeeds** | change | `actions_left` | `""` | `meditate` | – |
| | roll | true | `""` | `meditate` | `You sit in silence and remember who you were.` |
| | change | `tether` | `""` | `meditate` | `<Tether change>` |
| **Meditate fails** | change | `actions_left` | `""` | `meditate` | – |
| | roll | false | `""` | `meditate` | `You sit in silence and nothing comes.` |
| **Wait** | change | `actions_left` | `""` | `wait` | `You wait and do nothing.` |

The roll for Tether after a killing has `chance` 25, and the one for hunger below
has `chance` 10. In both, `success` true means that 1 Tether is lost.

Step 1 of the end of a waking moon. Every entry has `province` `""` and `why`
`moon_end`.

| Outcome | Kind | `what` | Text |
|---|---|---|---|
| **Blood is 1 or more after the loss** | change | `blood` | `Another moon passes and you grow hungrier. <Blood change>` |
| and the count was 1 or more | change | `starving_moons`, back to 0 | `You are no longer Starving. <Starving moons change>` |
| **Blood is 0 after the loss** | change | `blood`, only if it was 1 | `Another moon passes and you grow hungrier. <Blood change>` |
| | change | `starving_moons`, +1 | `You end the moon Starving. <Starving moons change>` |
| and then, Tether lost | roll | true | – |
| | change | `tether` | `Hunger wears at you. <Tether change>` |
| or, nothing lost | roll | false | – |
| or, Tether was already 0 | no entry | | |

If the count was already 0 and stays 0, it has no entry.

Example: the starting lord kills in Severin with a roll of 40. The entries, without
`months_passed`, which is 0 in each:

| Kind | `what` | `province` | `why` | Values |
|---|---|---|---|---|
| change | `actions_left` | `""` | `hunt_kill` | `change` -1, `now` 2 |
| roll | | `severin` | `hunt_kill` | `chance` 65, `roll` 40, `success` true |
| change | `blood` | `""` | `hunt_kill` | `change` 3, `now` 5 |
| change | `suspicion` | `severin` | `hunt_kill` | `change` 2, `now` 2 |
| change | `people` | `severin` | `hunt_kill` | `change` -1, `now` 99 |
| change | `tether` | `""` | `hunt_kill` | `change` -1, `now` 6 |

Their text:

```
You feed to the death in Severin. Blood +3, now 5.
Someone is missed. Suspicion in Severin +2, now 2.
The one you fed on is dead. People in Severin -1, now 99.
You have taken a life. Tether -1, now 6.
```

With Blood 4 before the same killing, the `blood` entry has `change` 1 and `now` 5.
With Blood 5 there is no `blood` entry, and the first line is only "You feed to the
death in Severin."

## 10. Numbers in `balance.gd`

Every number these rules use is a named constant in `SimBalance`. Formulas and
label numbers (such as the 70 in `At most 70`) read the constant.

| Constant | Value |
|---|---|
| `ATTRIBUTE_START` | 5 |
| `ATTRIBUTE_MIN` | 0 |
| `ATTRIBUTE_MAX` | 10 |
| `BLOOD_START` | 2 |
| `BLOOD_MIN` | 0 |
| `BLOOD_MAX` | 5 |
| `BLOOD_HUNGRY_FROM` | 1 |
| `BLOOD_SATIATED_FROM` | 3 |
| `TETHER_START` | 7 |
| `TETHER_MIN` | 0 |
| `TETHER_MAX` | 10 |
| `ROLL_MAX` | 100 |
| `CHANCE_MIN` | 5 |
| `CHANCE_MAX` | 95 |
| `HUNT_BASE` | 40 |
| `HUNT_PER_BODY` | 5 |
| `HUNT_GENTLE_BLOOD` | 1 |
| `HUNT_KILL_BLOOD` | 3 |
| `HUNT_KILL_SUSPICION` | 2 |
| `HUNT_KILL_PEOPLE` | 1 |
| `HUNT_FAIL_SUSPICION` | 1 |
| `KILL_TETHER_LOSS` | 1 |
| `KILL_TETHER_ALWAYS_ABOVE` | 4 |
| `KILL_TETHER_LOW_CHANCE` | 25 |
| `STUDY_BASE` | 40 |
| `STUDY_PER_MIND` | 4 |
| `STUDY_CAP` | 70 |
| `STUDY_GAIN` | 1 |
| `MEDITATE_BASE` | 50 |
| `MEDITATE_PER_SOUL` | 5 |
| `MEDITATE_CAP` | 80 |
| `MEDITATE_GAIN` | 1 |
| `MEDITATE_TETHER_LIMIT` | 7 |
| `MOON_BLOOD_LOSS` | 1 |
| `STARVING_TETHER_CHANCE` | 10 |
| `STARVING_TETHER_LOSS` | 1 |

The three starving moons that force sleep, Suspicion's limits and the three
actions a moon belong to the other specs' lists.

## 11. Headless tests

### How a test fixes an outcome

- **State:** start a new game, then set the fields the case needs directly (for
  example Tether 4).
- **Rolls:** a test helper takes a list of ranges, such as `[[1, 65], [26, 100]]`,
  and tries seeds 1, 2, 3 and so on with a fresh `RandomNumberGenerator` until
  the first draws of `randi_range(1, 100)` fall in those ranges in turn. The test
  sets `rng.seed` to that seed **after** the setup and straight before the call.
  For an exact roll use a range of one number, such as `[65, 65]`. Do not
  override `randi_range` in a subclass: Godot does not promise to call it.
- **Number of draws:** give a second generator the same seed, call
  `randi_range(1, 100)` on it as many times as the rule says, and check that both
  generators have the same `state`. For "nothing is drawn", `state` is the same
  before and after.
- **Events:** an event may become pending after an action and change nothing until
  it is answered, so check the lord and province before answering it. For step 1
  of the end of a moon, call that step alone, not the whole end of the moon.

"Hunt succeeds" below means a first draw in `[1, 65]` with Body 5, and "fails"
one in `[66, 100]`.

### Tests

| # | Rule | Setup and call | Expect |
|---|---|---|---|
| 1 | Starting values | New game | The Start column of section 2 |
| 2 | Names of Blood | Blood 0 to 5 | Starving, Hungry, Hungry, Satiated, Satiated, Satiated |
| 3 | Upper limits | For Body, Mind, Soul, Tether at 9 and Blood at 4: change by +3 | The maximum; actual change +1. Again by +1: no change, actual 0 |
| 4 | Lower limits | For the same five at 1: change by -2 | 0; actual change -1. Again by -1: no change, actual 0 |
| 5 | Option form | `options()` on a new game | Every option has the six keys with the types in section 3; `reason` is `""` exactly when `available`, and otherwise an id of this or the owning spec; `chance` is -1 exactly when `parts` is `[]`; one option for each action and target; order as written |
| 6 | Parts add up | `options()` with each attribute set to 0, 5, 8 and 10 in turn | For every option with a `chance` other than -1, the part values sum to `chance`, and `chance` is 5 to 95 |
| 7 | General limits | Shared chance function with parts 20, 25, -75, and with 60, 50 | 5 with last part `At least 5` +35; 95 with last part `At most 95` -15 |
| 8 | `options()` is harmless | Call it twice | Same result; lord, provinces, log and `rng.state` unchanged |
| 9 | Starting chances | New game; then Tether 6 | Hunt 65, all three studies 60; Meditate unavailable; at Tether 6 available with 75. Parts as in sections 5 to 7 |
| 10 | Study cap | Mind 7, 8, 10 | 68, 70, 70; the `At most 70` part is absent, -2, -10 |
| 11 | Meditate cap | Tether 6 and Soul 6, 7, 10 | 80, 80, 80; the `At most 80` part is absent, -5, -20 |
| 12 | Edge of a roll | Starting lord, `hunt_gentle` at home, roll exactly 65; then a new game with exactly 66 | Success; failure |
| 13 | Where hunting is allowed | New game | Both hunts available in `severin`, `gorj`, `mehedinti`; the other three unavailable with `out_of_reach`. Set Grip so `mehedinti` is held: `dolj` and `oltenia_plains` become available, `olt` does not |
| 14 | Gentle success | Hunt succeeds | Blood 3; nothing else on the lord or any province changed; one draw; one action used |
| 15 | Either kind fails | Hunt fails, once for each kind | Suspicion +1 there; Blood, people and Tether unchanged; one draw; one action used |
| 16 | Kill above 4 | Hunt succeeds, `hunt_kill`, Tether 7 and again Tether 5 | Blood 5, Suspicion 2, people 99; Tether 6 and 4; one draw each |
| 17 | Kill at Tether 4 | `hunt_kill` with draws `[1, 65]` then exactly 25; again then exactly 26 | Tether 3; Tether 4. Two draws each. Blood, Suspicion and people change both times |
| 18 | Kill at Tether 1 | The same two draws | Tether 0, with changes to `blood`, `suspicion`, `people` and `tether` logged; Tether 1 and the game goes on |
| 19 | Failed kill at Tether 4 | Hunt fails | Tether 4; one draw |
| 20 | Hunting at 5 Blood | Blood 5; each kind succeeds | Both were available. Blood 5. Gentle: nothing else changes. Kill: Suspicion 2, people 99, Tether 6. Neither adds a `blood` entry |
| 21 | Starving hunter | Blood 0 | `hunt_gentle` unavailable in every province within reach, with `starving`; `hunt_kill` available; success gives Blood 3 |
| 22 | The last person | People 1, `hunt_kill` succeeds, Tether 7 | People 1 and no `people` entry; Blood 5, Suspicion 2, Tether 6; both hunts there still available |
| 23 | Order of reasons | Blood 0 | `hunt_gentle` in `severin` gives `starving`; in `olt` gives `out_of_reach` |
| 24 | Refusal | `act` with: `hunt_gentle` at Blood 0; `meditate` at Tether 7; `study` of an attribute at 10; an unknown province, also at Blood 0; an unknown attribute | `ok` false with `starving`, `tether_full`, `attribute_full`, `bad_args`, `bad_args`. Each time lord, provinces, actions left, log and `rng.state` are unchanged |
| 25 | Study works | For each attribute: roll exactly 60, then a new game with exactly 61 | That attribute 6 and the other two 5; all still 5. One draw and one action used each time |
| 26 | Study at 10 | Body 10 | Studying Body unavailable with `attribute_full`; Mind and Soul available |
| 27 | Study from 9 | Mind 9, study Mind, roll in `[1, 70]` | Mind 10; studying Mind is now unavailable |
| 28 | Meditate works | Tether 6, roll exactly 75, then a new game with exactly 76 | Tether 7 and Meditate now unavailable; Tether 6. One draw each |
| 29 | Meditate limit | Tether 7, 8, 9, 10 | Unavailable with `tether_full` each time |
| 30 | Wait | `wait` on a new game | `chance` was -1 and `parts` `[]`; one action used; lord and provinces unchanged; nothing drawn; exactly one entry, the `actions_left` change with `why` `wait` |
| 31 | General reasons | The game ended; an event pending; hunters pending | Every option unavailable with `game_over`; `choice_pending`; `choice_pending` |
| 32 | End of moon, fed | Step 1 with Blood 2 and `starving_moons` 2 | Blood 1, count 0, nothing drawn, both changes logged |
| 33 | End of moon, starving | Step 1 with Blood 1, then again with Blood 0; rolls in `[11, 100]` | Blood 0 both times; count 1, then 2; Tether unchanged; one draw each |
| 34 | Hunger and Tether | Step 1 with Blood 0, Tether 7: roll exactly 10; again exactly 11 | Tether 6; Tether 7 |
| 35 | Hunger at Tether 1 | Step 1 with Blood 0, Tether 1, roll in `[1, 10]` | Tether 0, count 1 |
| 36 | Count only moves at step 1 | `starving_moons` 2, Blood 0; `hunt_kill` succeeds | Count still 2. Step 1 then leaves Blood 2 and count 0 |
| 37 | Log entries | Each outcome in section 9, with rolls fixed as above | The entries whose `why` is the action, or `moon_end` for step 1, are exactly these, in order: kind, `what` or `success`, `province`, `why`. No entry has `change` 0. The texts are checked by the tests in `play-screen.md` |
| 38 | Log at a limit | `hunt_kill` succeeds with Blood 4 and with Blood 5 | A `blood` entry with `change` 1 and `now` 5; no `blood` entry |
| 39 | No names in the rules | Read `lord.gd` and `engine.gd` as text | No province name from the data and no display name of `tether` appears inside a quoted string |

## Open questions

Each is the simplest reading and can be built as written.

1. **Lowest attribute.** The decisions give a maximum of 10 and no minimum. This
   spec uses 0. Nothing in Stage 1 lowers an attribute.
2. **Hunting at 5 Blood** is allowed and wastes the Blood. The alternative is to
   make the gentle hunt unavailable, since it can then gain nothing.
3. **A gentle hunt while starving** is refused, not turned into a killing. The
   decisions say a lord with 0 Blood "always hunts to the death"; the roadmap asks
   that such a lord "cannot feed gently". Refusing keeps the player from killing
   by mistake.
4. **The limits of 5 and 95** apply to rolls the lord makes. They do not apply to
   the two background chances here: 25% for a kill at low Tether, and 10% for
   hunger.
5. **A kill at Tether 5** always costs 1, because Tether is above 4 before the
   kill. The quarter chance starts with the next one.
6. **The 25% Tether risk** is not part of the option form, so the player learns of
   it from the log or from a tooltip if `play-screen.md` has one.
7. **Unavailable options keep their chance and parts.** `play-screen.md` decides
   whether to show them.
8. **Limits as parts.** A cap is shown as a negative part so that the list always
   adds up to the chance.
9. **The hunger roll for Tether** is in the log's entries, but the interface shows
   nothing for it when nothing is lost, so the text does not repeat itself each
   starving moon. A kill at low Tether does say so, because the player chose it.
10. **All wording** of reasons and of the texts for log entries is the analyst's
    and can be changed freely by the owner.
