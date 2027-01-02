# The play screen, names and font

The whole interface of Stage 1: naming the lord, playing on the map, answering
events and hunters, sleeping, and the end. Also every word the game shows and
the font it is shown in. `hub/decisions.md` wins over this file.

The interface calls the rules and shows the result. It works out no rule, no
chance and no reason.

| Spec | What this spec takes from it |
|---|---|
| `time-and-moon.md` | the calls, options, `pending_info`, the log format, the closing account |
| `lord-and-actions.md` | the names of Blood, the parts of a chance, sentences for the lord's actions |
| `provinces.md` | held, Grip needed, sentences for binding, income and growth |
| `suspicion-and-hunters.md` | the warning at full Suspicion, the words of the hunters, sentences |
| `stillness.md` | `sleep_preview()`, `last_sleep` |
| `events.md` | event data, costs, ending texts, sentences |
| `map.md` | the map view: how it looks, picking, hover and selection |

Statements marked *(measured)* were tried in Godot 4.8 with `--headless` when
this spec was written. Sizes are in canvas units (P4).

## What the player sees

1. A first screen asks for the lord's name and begins the reign.
2. The map fills the middle. The lord is on the left, the chosen province on the right, the date and stores on top, the log at the bottom.
3. Every action is always on the screen with its chance and what makes it up. One that cannot be used is greyed and says why.
4. An event or the hunters open a window over everything. After the choice the same place shows what came of it.
5. A sleep fills the screen while the moons go by, for six seconds at most. Then a summary says what changed.
6. At the end a last screen tells which ending it was and what the reign came to. From there the player can start over.

# The five parts

Each part is one code order. They are built in this order, because each uses the
one before.

| Part | Builds | Sections | Needs merged first |
|---|---|---|---|
| A | The words, the font check, a test runner that can test scenes | P1 to P3, P20 | `SimBalance` and `SimEngine`; `provinces.json` and `events.json` in `assets/data/` |
| B | The first screen, the layout, and everything that is only looked at | P4 to P9 | A; the map view of `map.md` |
| C | The actions and the log | P10 to P12 | B |
| D | The event window, the hunters window, the result | P13 to P15 | C |
| E | The sleep, the end, starting over, the whole-game test | P16 to P19 | D |

After part C a game can stop at an event that nobody can answer. That is
expected until part D.

| File | Class | Part |
|---|---|---|
| `assets/data/names.json` | | A, and each later part adds its own keys |
| `scripts/ui/ui_names.gd` | `UiNames`, a `RefCounted` | A |
| `scripts/ui/ui_log.gd` | `UiLog`, a `RefCounted`: entries to lines (P12) | C |
| `scenes/main.tscn`, `scripts/ui/main_screen.gd` | `MainScreen`, a `Control` | B |
| `scripts/ui/play_area.gd` | `PlayArea` | B, C |
| `scripts/ui/action_card.gd` | `ActionCard` | C |
| `scripts/ui/choice_window.gd` | `ChoiceWindow`, used for events and for hunters | D |
| `scripts/ui/sleep_window.gd`, `scripts/ui/end_screen.gd` | `SleepWindow`, `EndScreen` | E |

Part B replaces what is in `scenes/main.tscn` and deletes `scripts/main.gd`. The
`Counter` script and its test are removed by a separate order.

# Part A: words and font

## P1. `names.json`

Every word on the screen comes from data: province names from
`provinces.json`, events and ending texts from `events.json`, and **everything
else from `assets/data/names.json`**. Scenes and scripts hold no words to show.
The one exception is the heading of the error screen (P5), which must work when
`names.json` does not.

The file is one flat JSON object from key to text, both Strings. Keys are
written `group.name`. `UiNames` offers:

| Call | Does |
|---|---|
| `load_file(path := "res://assets/data/names.json") -> Array[String]` | Reads the file and returns the errors, empty if all is well. Also kept in `errors` |
| `load_text(text: String) -> Array[String]` | The same from a String |
| `has(key: String) -> bool` | |
| `text(key: String, values := {}) -> String` | The text with its placeholders filled in |
| `tip(key: String, values := {}) -> String` | The same for a tooltip: always with the gloss (P2) |
| `first(keys: Array, values := {}) -> String` | The text of the first key that exists |

- Errors: `names.json: cannot be read`; `names.json: not a list of texts`; `names.json: {key} is not a text`. With any error nothing is kept.
- A missing key gives the key in square brackets, such as `[term.iron]`, and a `push_error`. It never crashes.

**Placeholders**

| Written | Becomes |
|---|---|
| `{word}`, lower case | The value `word` given by the caller |
| `{WORD}`, upper case | The constant of that name in `SimBalance`, read with `get_script_constant_map()` *(measured)* |
| `{term:word}` | The text of the key `term.word` |

- All are replaced in **one** pass, so that a value which itself contains braces is shown as it is. Do not use `String.format`: it looks inside the values it has just put in *(measured)*. A lord may be called `{blood}`.
- A number that belongs to a rule is never typed into a text. It is written as its constant.
- A value for a change, `{change}`, is written with its sign, `+3` or `-2`, with a plain hyphen. `{n}` is its size without a sign.
- If the caller also gives the value `count` as 1, and the key with `.one` added exists, that text is used: `sleep.length` and `sleep.length.one`.

## P2. Fixed terms

| Key | Text | | Key | Text |
|---|---|---|---|---|
| `term.game` | Demesne | | `term.iron` | Iron |
| `term.body` | Body | | `term.food` | Food |
| `term.mind` | Mind | | `term.grip` | Grip |
| `term.soul` | Soul | | `term.suspicion` | Suspicion |
| `term.blood` | Blood | | `term.people` | People |
| `term.tether` | Tether | | `term.fortification` | Fortification |
| `term.stillness` | Nemișcarea | | `term.stillness_gloss` | the Stillness |
| `term.ataraxia` | Ataraxia | | `term.starving_moons` | Starving moons |

`term.<name>` exists for every number the log shows with its name, so the key can
be made from the state name. `month.1` to `month.12` are January to December. The names
of Blood are `blood.starving`, `blood.hungry` and `blood.satiated`: Starving,
Hungry, Satiated. Resources are `resource.iron` Iron, `resource.food` Food and
`resource.goods` Iron and Food.

**The gloss.** `{term:stillness}` becomes "Nemișcarea (the Stillness)" while the
gloss is on, and "Nemișcarea" when it is off.

- It is on when a game starts, and goes off when the player leaves the summary of their first sleep (P16). Until then every label with the word has it.
- In a tooltip it is always on.
- `new_game` turns it on again.

**A date** is `date`: "{month} {year}". A log entry and `last_sleep` carry only
`months_passed`, so `UiNames.date(months_passed: int) -> String` turns it into
month and year as `time-and-moon.md` (R3) says. It is the only place in
`scripts/ui/` that does.

## P3. Words that other specs give

Reasons, log sentences and window texts written in other specs are copied into
`names.json`, with their numbers as constants and their display names as
`{term:…}`. The specs hold them as follows.

| Keys | From |
|---|---|
| `reason.<id>` or `reason.<action>.<id>` | `lord-and-actions.md` 4 to 7; `provinces.md` 5; `suspicion-and-hunters.md` S11; `events.md` E6 |
| `roll.…`, `change.…`, `note.…` (P12) | `lord-and-actions.md` 9; `provinces.md` 8; `suspicion-and-hunters.md` 4; `events.md` 6 |
| `hunters.…` (P14) | `suspicion-and-hunters.md` S5 |
| `sleep.…` (P9) | `stillness.md` S12 |

`hub/decisions.md` ("Corrections the specs need") rules that options, choices
and log entries carry **ids**, in the form of `time-and-moon.md` (R18 to R20),
and that the sentences are the interface's. It also rules that the sentences in
`lord-and-actions.md`, `provinces.md` and `stillness.md` are **kept**. They are
copied word for word. Where an entry does not carry what a sentence needs, only
that part is left out; Open questions 17 lists every such place.

The reasons, by key. With these, every reason that an action, an event's choice or
the play screen itself can give has a text.

| Key | Text from |
|---|---|
| `reason.game_over`, `reason.choice_pending` | `lord-and-actions.md` 4 |
| `reason.<action>.game_over`, `reason.<action>.choice_pending`, for each of the three binds | `provinces.md` 5 |
| `reason.hunt_gentle.out_of_reach`, `reason.hunt_kill.out_of_reach` | `lord-and-actions.md` 5 |
| `reason.<action>.out_of_reach`, for each of the three binds | `provinces.md` 5 |
| `reason.bounty.out_of_reach` | `suspicion-and-hunters.md` S11 |
| `reason.starving` | `lord-and-actions.md` 5 |
| `reason.attribute_full` | `lord-and-actions.md` 6 |
| `reason.tether_full` | `lord-and-actions.md` 7 |
| `reason.grip_full` | `provinces.md` 5 |
| `reason.bind_bargain.not_enough_either`, `reason.bind_bargain.not_enough_iron`, `reason.bind_bargain.not_enough_food` | `provinces.md` 5 |
| `reason.bind_awe.not_enough_blood` | `provinces.md` 5 |
| `reason.fortification_full`, `reason.fortify.not_enough_iron` | `suspicion-and-hunters.md` S11 |
| `reason.no_suspicion`, `reason.bounty.not_enough_food` | `suspicion-and-hunters.md` S11 |
| `reason.not_enough_iron`, `reason.not_enough_food`, `reason.not_enough_blood` | `events.md` E6, for an event's choice |
| `reason.no_province` | P7 |

**Looking up a reason:** `reason.<action>.<id>`, then `reason.<id>`. Two actions
can share an id and word it differently, as `bounty` and the hunts do for a
province out of reach.

Three specs word the reasons for a game that is over and for a choice that is
waiting. `reason.game_over` and `reason.choice_pending` have the texts of
`lord-and-actions.md` 4. The three binds have those of `provinces.md` 5, under
`reason.<action>.<id>`.

Values a reason may use: `{iron}`, `{food}` and `{blood}` (what the lord has),
`{grip}` and `{province}` (the chosen province), `{attribute}` (the one
studied), and `{cost}` (for an event's choice: the amount, in the event's data,
of the cost the reason names).

# Part B: the first screen and the layout

## P4. The window

| Setting in `project.godot` | Value |
|---|---|
| `display/window/size/viewport_width`, `viewport_height` | 1440, 900 |
| `display/window/size/mode` | 2 (maximized) |
| `display/window/stretch/mode`, `aspect` | `"canvas_items"`, `"expand"` |

- The game opens maximised. Made smaller, the window is 1440 × 900 at first.
- `MainScreen` sets the window's `min_size` to 1152 × 720.
- On resizing, everything is scaled together, so text grows with the window. The scale is the smaller of width ÷ 1440 and height ÷ 900. The canvas is therefore never smaller than 1440 × 900, and what is over goes to the map.
- Resizing changes nothing in the game. Selection, open windows and the log's place are kept.

Text is 16, secondary text 14, headings 22. At the smallest window 14 becomes
about 11 pixels high.

### The layout

```
+------------------------------------------------------------------------------+
| June 986    Actions left: 3    Moons awake: 0 of 36        Iron 0    Food 0  | 48
+---------------+----------------------------------------------+---------------+
| LORD          |                                 +----------+ | PROVINCE      |
| Radu          |                                 | hovered  | | Severin       |
| Body 5        |                                 | province | | Held          |
| Mind 5        |                                 +----------+ | Grip 9 of 9   |
| Soul 5        |                                              | Suspicion 0   |
| Blood 2 Hungry|                                              | People 100 .. |
| Tether 7      |                   M A P                      |               |
| Not wounded   |                                              | Hunt gently   |
| Hall 0 of 3   |                                              | Hunt to death |
| Sleep: 1 moon |                                              | Bind by fear  | 692
|               |                                              | Bind: bargain |
| Study         |                                              |  [Iron][Food] |
| [Body][Mind]..|                                              | Bind by awe   |
| Meditate      |                                              | Give bounty   |
| Fortify       |                                              |               |
| Nemișcarea    |                                              |               |
| Wait          |                                              |               |
+---------------+----------------------------------------------+---------------+
| Last action: You feed gently in Severin. ...                                 |
| June 986                                                                     | 160
|   You feed gently in Severin. Blood +1, now 3. Rolled 40, needed 65 or less. |
+------------------------------------------------------------------------------+
      300                        780, takes the rest                  360
```

- Top 48 high, log 160 high, left panel 300 wide, right panel 360 wide. These do not change. The map has the rest: 780 × 692 at the smallest canvas, above the least that `map.md` asks for.
- **Actions that need a province are on the right. Actions that need none are on the left,** under the lord: study, meditate, fortify, stillness, wait.
- Each side panel is in a `ScrollContainer`, without a sideways bar, so nothing can be cut off.
- Text that is too long for its line wraps. The lord's name does not wrap: it is cut with "…" and the tooltip has it whole.

### The nodes of `main.tscn`

`MainScreen` fills its parent. Its children, from the back: `PlayArea`,
`WindowShade` (holding `EventWindow`, `HuntersWindow`, `ResultWindow`),
`SleepWindow`, `EndScreen`, `StartScreen`, `ErrorScreen`.

**Every node named in this spec has exactly that name, once in the whole scene,**
whether it is made in the scene or by code. `find_child(name, true, false)`
finds it. A control that is not in use is hidden, not removed.

`MainScreen` has these readable fields for tests: `engine` (`SimEngine`), `rng`
(the generator given to `new_game`), `names` (`UiNames`), `picker`
(`MapPicker`). It has two calls:

- `refresh()` shows the engine's state again, and sets every fixed word again from `names`.
- `check_data()` collects the errors of P5 and shows the error screen or the first screen. It is called once at launch. A test can load broken text into one of the loaders and call it again.

## P5. Starting

When the program starts, `MainScreen` loads the names, the engine with its data,
and the picker. It collects the errors of `UiNames`, `SimMap`, `MapPicker` and
`SimEvents`, in that order.

**With any error** only `ErrorScreen` is shown: the heading "The game data
cannot be used." and every error on a line of its own. They are also printed
with `printerr`. No game can be started. The same screen shows the reason if
`new_game` is refused.

**Otherwise** `StartScreen` is shown, with the cursor in the name field.

| The name | What happens |
|---|---|
| Empty, or only spaces | `BeginButton` is disabled and `NameHint` says `start.no_name`. Enter does nothing |
| 1 to 24 characters | `BeginButton` is enabled and `NameHint` is empty. The button and the Enter key do the same |
| Longer | The field takes no more than 24 characters (`max_length`). A longer name pasted in is cut after the 24th |
| Spaces at the ends | Count towards the 24 while typing, and are removed before the name is used |
| Any other character | Accepted and shown as typed. Names are never read as markup |

Beginning a game:

1. `rng` becomes a new `RandomNumberGenerator`, and `randomize()` is called on it.
2. `new_game(rng, name)`.
3. The log is emptied, then gets the heading of the first date and `log.opening`.
4. The home province (the one with `home`) is selected with the map's `select`.
5. Everything is refreshed, `StartScreen` is hidden and `PlayArea` is shown.

`new_game` draws nothing, so a test fixes the game by setting `main.rng.seed`
after this.

| Key | Text |
|---|---|
| `start.prompt` | What were you called? |
| `start.no_name` | A lord needs a name. |
| `start.begin` | Begin |
| `log.opening` | You wake in your hall. They already know to bar their doors. |

## P6. Top

| Key | Text |
|---|---|
| `top.actions` | Actions left: {actions} |
| `top.moons` | Moons awake: {moons} of {limit} |
| `top.iron`, `top.food` | {term:iron} {iron}, {term:food} {food} |

`{limit}` is the constant for the number of waking moons in Stage 1. The date
is from `engine.date()`.

## P7. Hover and choice

- Moving over a province shows `HoverPanel` in the top right corner of the map, with the same numbers as the right panel. It does not catch the mouse. Over nothing, or off the map, it is hidden.
- Clicking a province chooses it. The right panel then shows it until another is chosen.
- Clicking anything else on the map clears the choice, as `map.md` says. The right panel then says `province.none` in place of the numbers. Its actions stay, disabled, with the reason `reason.no_province`.
- Choosing uses no action and changes nothing in the game.
- After every refresh the view's `refresh()` is called, so the colours follow the numbers.

| Key | Text |
|---|---|
| `province.none` | Choose a province on the map. |
| `reason.no_province` | Choose a province first. |

## P8. The chosen province

| Node | Key and text | Value from |
|---|---|---|
| `ProvinceNameLabel` | the name | `provinces.json` |
| `ProvinceHeldLabel` | `province.held` Held; `province.not_held` Not held | `SimMap`'s function for held |
| `GripLabel` | `province.grip` {term:grip} {grip} of {needed} | `grip`; `SimMap`'s function for Grip needed |
| `SuspicionLabel` | `province.suspicion` {term:suspicion} {suspicion} of {SUSPICION_MAX} | `suspicion` |
| `PeopleLabel` | `province.people` {term:people} {people} | `people` |
| `PaysLabel` | `province.pays` Pays {yield} {resource} | `yield`, and `resource.<resource>`, from the data |
| `DefenceLabel` | `province.defence` Defence {defence} | `defence` |
| `HunterWarningLabel` | `province.warning`, the warning in `suspicion-and-hunters.md` ("What the player sees") | Shown only when `suspicion` is `SimBalance.HUNTERS_COME_AT` |

Tooltips:

| Node | Key | Text |
|---|---|---|
| `GripLabel` | `tip.grip` | Your hold on this province. It is yours at {needed}. |
| `SuspicionLabel` | `tip.suspicion` | How much they suspect you. At {HUNTERS_COME_AT} they send hunters. |
| `PaysLabel` | `tip.pays` | Paid when a moon ends and you are awake, if you hold it. {INCOME_PER_STEP} more for every {INCOME_PEOPLE_STEP} people above {INCOME_PEOPLE_FREE}. |
| `DefenceLabel` | `tip.defence` | The higher it is, the harder it is to bind, and the more {term:grip} it takes to hold. |

`HoverPanel` has the labels `HoverNameLabel`, `HoverHeldLabel`,
`HoverGripLabel`, `HoverSuspicionLabel`, `HoverPeopleLabel`, `HoverPaysLabel` and
`HoverDefenceLabel`, with the same texts.

## P9. The lord

| Node | Key and text | Value from |
|---|---|---|
| `LordNameLabel` | the name | `engine.lord_name` |
| `BodyLabel`, `MindLabel`, `SoulLabel` | `lord.number` {name} {value} of {ATTRIBUTE_MAX} | `body`, `mind`, `soul` |
| `BloodLabel` | `lord.blood` {term:blood} {blood} of {BLOOD_MAX}: {state} | `blood`; the state from `SimLord`'s function, shown through `blood.<state in lower case>` |
| `TetherLabel` | `lord.tether` {term:tether} {tether} of {TETHER_MAX} | `tether` |
| `WoundLabel` | `lord.not_wounded` Not wounded; `lord.wounded` Wounded | `wounded` |
| `StarvingLabel` | `lord.starving` {term:starving_moons}: {moons} of {STILLNESS_STARVING_LIMIT} | `starving_moons`. Hidden at 0 |
| `FortificationLabel` | `lord.fortification` Hall fortified: {value} of {FORTIFICATION_MAX} | `fortification` |
| `SleepLengthLabel` | `sleep.length`, and `sleep.length.one` | `sleep_preview().length`, with thousands written as 12,000 |
| `SleepChanceLabel` | `sleep.chance`, or `sleep.no_chance` at 0 | `sleep_preview().chance` |

The three `sleep.` texts are those of `stillness.md` S12 for length and chance,
word for word. Its fourth, "Always", ends the tooltip `tip.sleep`.

| Node | Key | Text |
|---|---|---|
| `BodyLabel` | `tip.body` | For hunting, binding by fear and fighting. |
| `MindLabel` | `tip.mind` | For study, binding by bargain and hiding. |
| `SoulLabel` | `tip.soul` | For meditation, binding by awe and facing them down. |
| `BloodLabel` | `tip.blood` | It falls every moon. With none you are Starving and cannot feed gently. |
| `TetherLabel` | `tip.tether` | What still ties you to the living. The less is left, the longer you sleep in {term:stillness}. With none you do not wake to anything you knew. |
| `WoundLabel` | `tip.wounded` | The tooltip in `suspicion-and-hunters.md` ("What the player sees"). None when not wounded |
| `StarvingLabel` | `tip.starving` | Moons in a row that ended without {term:blood}. At {STILLNESS_STARVING_LIMIT}, {term:stillness} takes you. |
| `SleepLengthLabel`, `SleepChanceLabel` | `tip.sleep` | How long {term:stillness} would last if it began now. This moon ends first, and what happens in it can change both. |

# Part C: the actions and the log

## P10. The action cards

Each action has one card, always on the screen. A card shows, from the top:

1. **Its button or buttons.** One for most actions; three for Study, one for each attribute; two for a bargain, one for each payment. Pressing one acts at once. There is nothing to choose first and nothing to confirm.
2. **What it costs and does** (`action.<id>.effect`), or why it cannot be used.
3. **The parts of its chance.**

| Card | Buttons | Panel | `args` |
|---|---|---|---|
| `HuntGentleCard` | `HuntGentleButton` | right | the chosen province |
| `HuntKillCard` | `HuntKillButton` | right | the chosen province |
| `BindFearCard` | `BindFearButton` | right | the chosen province |
| `BindBargainCard` | `BindBargainIronButton`, `BindBargainFoodButton` | right | the chosen province, `pay` |
| `BindAweCard` | `BindAweButton` | right | the chosen province |
| `BountyCard` | `BountyButton` | right | the chosen province |
| `StudyCard` | `StudyBodyButton`, `StudyMindButton`, `StudySoulButton` | left | `attribute` |
| `MeditateCard` | `MeditateButton` | left | none |
| `FortifyCard` | `FortifyButton` | left | none |
| `StillnessCard` | `StillnessButton` | left | none |
| `WaitCard` | `WaitButton` | left | none |

In each card the two lines are named after it: `HuntGentleText` and
`HuntGentleParts`, and so on. The cards are in the panels in the order of this
table. `BindBargainCard` and `StudyCard` also have a heading, `BindBargainTitle`
and `StudyTitle`.

**Filling a card.** `options()` is called once for each refresh. A button takes
the option with its `action` and with the `args` above. Nothing is worked out
from anything else.

| The option | The card |
|---|---|
| `chance` is 0 or more | The button reads `card.chance`: "{name}: {chance}%" |
| `chance` is -1 | The button reads `card.certain`: "{name}: always works". The parts line is hidden |
| `available` is true | The button is enabled |
| `available` is false | The button is disabled, its chance and parts are still shown, and the text line gives the reason in place of the effect |
| Several buttons | Each is enabled or not by its own option. The text line has the effect if at least one is available, then each different reason once. The parts line has each different list once |
| No province is chosen | The buttons on the right are disabled and read only the name. The text is `reason.no_province`, and the parts line is hidden |

**The parts** are written in the order given: `label value`, separated by commas.
The first value has no sign and the others have one, 0 included:
"Base 40, Mind 8 +32, At most 70 -2". A label is shown as it is, unless
`names.json` has the key `part.<label>`; then that text is shown.

| Key | Text |
|---|---|
| `action.hunt_gentle` | Hunt gently |
| `action.hunt_gentle.effect` | {term:blood} +{HUNT_GENTLE_BLOOD}. If it fails, {term:suspicion} +{HUNT_FAIL_SUSPICION}. |
| `action.hunt_kill` | Hunt to the death |
| `action.hunt_kill.effect` | {term:blood} +{HUNT_KILL_BLOOD}, {term:suspicion} +{HUNT_KILL_SUSPICION}, and someone dies. |
| `tip.hunt_kill` | A death costs {KILL_TETHER_LOSS} {term:tether}. At {KILL_TETHER_ALWAYS_ABOVE} or below it does so only {KILL_TETHER_LOW_CHANCE} times in 100. If the hunt fails, nobody dies and {term:suspicion} rises by {HUNT_FAIL_SUSPICION}. |
| `action.bind_fear` | Bind by fear |
| `action.bind_fear.effect` | {term:grip} +{BIND_FEAR_GRIP} if it works. {term:suspicion} +{BIND_FEAR_SUSPICION} either way. |
| `action.bind_bargain` | Bind by bargain |
| `action.bind_bargain.iron`, `action.bind_bargain.food` | {BIND_BARGAIN_COST} {term:iron}, {BIND_BARGAIN_COST} {term:food} |
| `action.bind_bargain.effect` | {term:grip} +{BIND_BARGAIN_GRIP} if it works. The price is paid either way. |
| `action.bind_awe` | Bind by awe |
| `action.bind_awe.effect` | Costs {BIND_AWE_BLOOD_COST} {term:blood}. {term:grip} +{BIND_AWE_GRIP}, or {term:suspicion} +{BIND_AWE_FAIL_SUSPICION} if it fails. |
| `action.bounty` | Give bounty |
| `action.bounty.effect` | Costs {BOUNTY_FOOD_COST} {term:food}. {term:suspicion} here falls by {BOUNTY_SUSPICION_LOSS}. |
| `action.study` | Study |
| `action.study.effect` | +{STUDY_GAIN} to the one you choose, if it works. |
| `action.meditate` | Meditate |
| `action.meditate.effect` | {term:tether} +{MEDITATE_GAIN} if it works. |
| `action.fortify` | Fortify the hall |
| `action.fortify.effect` | Costs {FORTIFY_IRON_COST} {term:iron}. Hunters are {HUNTERS_PER_FORTIFICATION} easier to withstand. |
| `action.stillness` | {term:stillness} |
| `action.stillness.effect` | Sleep. This moon ends first, and the actions you have left are lost. |
| `action.wait` | Wait |
| `action.wait.effect` | Let one action go. |
| `card.chance`, `card.certain` | {name}: {chance}%, {name}: always works |
| `part.low_tether` | Low {term:tether} |

`StillnessButton` has the tooltip `tip.sleep` (P9). On `StudyCard` the buttons
are named `term.body`, `term.mind` and `term.soul`.

## P11. What happens after a press

Everything the player does to the game is one call, `act` or `choose`. After it
the interface shows, in this order:

1. **The result window,** if the call was `choose` (P15).
2. **The sleep,** if `entries` has the note `sleep_began` (P16).
3. **What the engine is at now,** exactly one of:
   - `phase` is `"over"`: the end screen (P17);
   - `pending` is `"event"`: the event window (P13);
   - `pending` is `"hunters"`: the hunters window (P14);
   - otherwise the play area, ready for the next action.

Each waits until the player has left the one before. What is not in the list for
this call is passed over.

- The log gets the call's entries, and the play area is refreshed once, when step 3 is reached. So a result window or a sleep never gives away what follows it.
- No call to the engine is made between the press and step 3.
- While a result window, a sleep or any other window is open, no handler of the play area does anything.
- If a call returns `ok` false, its reason is put in `LastActionLabel` and everything is refreshed. This should not happen, because such a button is disabled.

### The last action of a moon

There is no button to end a moon. The third `act` ends it, and its entries
already hold the whole end of the moon. In the play area the date changes and
`Actions left` is full again. The log shows the action, then everything the end
of the moon did. `LastActionLabel` keeps the action's own line in sight.

If the third action or the end of the moon stops for an event or hunters,
`Actions left` shows 0 and the date shows whatever `engine.date()` gives at that
point. The interface does not hide that the moon is half ended.

## P12. The log

`LogText` is a `RichTextLabel` with `bbcode_enabled` false. It holds every line
of the game, oldest first.

- After new lines it scrolls to the end, so the newest are visible. Older ones are reached with the wheel or the bar.
- The lines of the latest call are bright (`#F2EFE6`), older ones dim (`#A8A8A8`).
- A heading with the date comes before the first line of each different `months_passed`.
- `LastActionLabel`, above it, shows `log.last` "Last action: {line}", where the line is the first line of the latest `act`. It is empty until there is one.

### From entries to lines

`UiLog.lines(entries: Array, names: UiNames, map: SimMap) -> Array` is a static
function: one call's entries in, an Array of `{"months_passed": int, "text":
String}` out. It takes only display names and Grip needed from `map`, and
changes nothing.

1. **A line is a run** of entries one after another with the same `why`. Their sentences are joined by spaces. Different calls never share a line.
2. Each entry gives the text of the **first key that exists**, as below. `n` is 2 for the second roll in a run, 3 for the third.
3. **An empty text means "show nothing".** A missing key is a fault (P1).
4. A run with no sentence makes no line. If it has one and the key `lead.<why>` exists, that text is put in front.
5. If the `why` is a hunt, `study` or `meditate`, the line ends with `log.rolled`, "Rolled {roll}, needed {chance} or less.", with the numbers of the **first** roll in the run. It comes last so that the sentences before it stay as their spec gives them. The other sentences have the roll in their own text.
6. The line's `months_passed` is that of its last entry. The added-up lines of a sleep are the one exception (below).

| Entry | Keys, first to last |
|---|---|
| `roll` | `roll.<why>.<n>.<result>` (from `n` 2), `roll.<why>.<result>`, `roll.<result>`. The result is `success` or `failure` |
| `change` | `change.<why>.<what>.<result>`, with the result of the last roll before it in the run, if there is one; `change.<why>.<what>.<up or down>`, by the sign of the change; `change.<why>.<what>`; `change.<what>`; then `change.province` if `province` is not empty, otherwise `change.lord` |
| `note` | `note.<why>.<what>`, `note.<what>` |

Values: `{name}` (the text of `term.<what>`), `{change}` with its sign, `{n}`
without it, `{now}`, `{province}` (display name), and from the last roll in the
run `{chance}` and `{roll}`. For Grip also `{needed}`, from `SimMap`'s function.
If an entry has no province, `{province}` is that of the first entry in the run
that has one; this serves costs and leads. Which of the `change` keys is used
still depends on the entry's own `province`. An income entry always has its own.

**Two causes are put together differently,** because their sentences in
`provinces.md` 8 join several entries:

- `income`: an Iron entry followed at once by a Food entry of the same province makes one sentence, `income.both`, with `{iron}` and `{food}`, the sizes of the two changes.
- `growth`, outside a sleep: the whole run is one sentence, `growth.line`. Its `{list}` has one `growth.item` for each entry, in order, separated by "; ".

### The general keys

| Key | Text |
|---|---|
| `change.lord` | {name} {change}, now {now}. |
| `change.province` | {province}: {name} {change}, now {now}. |
| `change.grip` | Grip on {province} {change}, now {now} ({needed} needed). |
| `change.people` | People in {province} {change}, now {now}. |
| `change.months_passed`, `change.waking_moons_ended`, `change.actions_left` | empty |
| `roll.success`, `roll.failure` | The two sentences for a roll in `events.md` 6 |
| `note.event_shown`, `note.game_over` | empty |
| `note.hunters_came` | As in `suspicion-and-hunters.md` 4 |
| `note.sleep.hunters_came` | You are found asleep. Hunters have come from {province}. |
| `note.stillness.sleep_began` | You lie down in {term:stillness}. |
| `note.moon_end.sleep_began` | You have starved too long. {term:stillness} takes you. |
| `note.woke` | You wake. |
| `note.province_gained` | {province} is yours. |
| `note.province_lost` | {province} is no longer yours. It pays nothing until you hold it again. |
| `change.wounded` | You are Wounded. |
| `change.waking.wounded` | Your wound has closed. |
| `change.destroyed` | You were already Wounded. You are destroyed. |

### The keys for each cause

Where another spec has a sentence, it is used. "Its sentences" are those of the
spec named in the row. In them `<Blood change>` and the like are
"{name} {change}, now {now}.", and with a province
"{name} in {province} {change}, now {now}.", as `lord-and-actions.md` 9 writes them.

| `why` | Keys | Shown |
|---|---|---|
| `hunt_gentle`, `hunt_kill` | `roll.<why>.success`, `.failure` | The first sentence of the outcome in `lord-and-actions.md` 9: "You feed gently in {province}.", "You feed to the death in {province}." or "Your prey gets away and talks." |
| `hunt_gentle`, `hunt_kill` | `change.<why>.suspicion.failure` | Suspicion in {province} {change}, now {now}. |
| `hunt_kill` | `change.hunt_kill.suspicion.success`, `change.hunt_kill.people`, `change.hunt_kill.tether` | Its sentences for Suspicion, people and Tether |
| `hunt_kill` | `roll.hunt_kill.2.success` | empty; the Tether change says it |
| `hunt_kill` | `roll.hunt_kill.2.failure` | You have taken a life and feel little. |
| `study` | `roll.study.success` | empty; the change says it |
| `study` | `change.study.body`, `.mind`, `.soul` | Your study of {name} bears fruit. {name} {change}, now {now}. |
| `study` | `roll.study.failure` | You study and learn nothing new. |
| `meditate` | `roll.meditate.success`, `.failure` | Its two sentences in `lord-and-actions.md` 9. The Tether change has the general form, which is the same as its own |
| `wait` | `change.wait.actions_left` | You wait and do nothing. |
| `stillness` | `change.stillness.actions_left` | You make ready to sleep. |
| `bind_fear`, `bind_bargain`, `bind_awe` | `roll.…`, `change.<why>.iron`, `.food`, `.blood`, `.suspicion`, `.grip` | The sentences in `provinces.md` 8, with its reasons, such as "bound by fear" |
| `fortify` | `lead.fortify` | You fortify the hall. |
| `bounty` | `lead.bounty`, `change.bounty.suspicion` | You give bounty in {province}. / {name} {change}, now {now}. |
| `moon_end` | `change.moon_end.blood`, `.starving_moons.up`, `.starving_moons.down`, `.tether` | The sentences in `lord-and-actions.md` 9. "Up" is ending a moon Starving, "down" is being Starving no longer |
| `moon_end` | `roll.moon_end.success`, `.failure` | empty |
| `income` | `change.income.iron`, `.food` | {province} pays {n} {name}. |
| `income` | `income.both` | {province} pays {iron} {term:iron} and {food} {term:food}. |
| `rumour` | `roll.rumour.success`, `.failure` | empty |
| `rumour` | `change.rumour.suspicion` | The sentence in `suspicion-and-hunters.md` 4 |
| `fading` | `lead.fading` | Time passes and people forget. |
| `growth` | `growth.line` | A year has passed and the people have grown: {list}. |
| `growth` | `growth.item` | {province} {change}, now {now} |
| `hunters` | `roll.hunters.success`, `.failure` | Its two sentences in `suspicion-and-hunters.md` 4 |
| `sleep` | `roll.sleep.success`, `.failure` | empty |
| `waking` | `change.waking.starving_moons` | empty. The line is "You wake.", then the Blood and the wound |
| an event id | none | The general keys |

If nothing at all is left of a hunt but the roll, for example a gentle hunt with
Blood already full, the line is the roll's sentence and `log.rolled`.

An income sentence does not give the new total, because its spec does not. The
totals are at the top of the screen.

### A long sleep

600 moons make some thousands of entries. Between `sleep_began` and `woke` (or
the end of the entries), the `change` entries with the `why` `calendar`,
`fading`, `growth` or `sleep` are first added together:

- Those with the same `why`, `what` and `province` become one, with the sum of their changes and the last `now`. It stands where the first one stood among its kind.
- They make one line for each `why`, in the order fading, growth, sleep, with the lead below and the general keys. The growth sentence above is not used here; `provinces.md` 8 leaves the years of a long sleep to be shortened. The notes `province_lost` are put at the end of the line for `sleep`.
- The leads are `lead.asleep.fading` "While you slept, people forgot.", `lead.asleep.growth` "While you slept, the people multiplied." and `lead.asleep.sleep` "While you slept, the years took their share.".
- **All these lines have one date: the last moon of the sleep,** in which the lord wakes or is destroyed. It is the `months_passed` of the last `calendar` entry in the stretch. The dates of the entries that were added up are not used, because each kind stops at a different moon and the headings would run backwards.
- Everything else, such as hunters, is left as it is and comes after these. It happens in that same last moon, so it stands under the same heading, and so does "You wake.".

This only adds up what the log already says. The entries in `engine.log` are not
changed.

### Example

The starting lord waits twice and then feeds to the death in Severin, in June.
Only Severin is held. `first_death` comes before the moon ends, and the player
leaves them for the wolves. The log then reads:

```
June 986
You wake in your hall. They already know to bar their doors.
You wait and do nothing.
You wait and do nothing.
You feed to the death in Severin. Blood +3, now 5. Someone is missed. Suspicion in Severin +2, now 2. The one you fed on is dead. People in Severin -1, now 99. You have taken a life. Tether -1, now 6. Rolled 40, needed 65 or less.
The First One: Leave them for the wolves.
It works (75%, rolled 12). Severin: Suspicion -1, now 1.
Another moon passes and you grow hungrier. Blood -1, now 4.
Severin pays 3 Iron.
```

"July 986" follows as a heading when July has its first line.

# Part D: events and hunters

## P13. The event window

`WindowShade` covers the whole screen, half dark, so the numbers behind can still
be read. In its middle is a window 760 wide.

```
+----------------------------------------------------------+
| The Priest at the Door                                   |
| A priest has walked up from the valley alone. He asks    |
| whether you were baptised, and when.                     |
|                                                          |
| [ Answer him truthfully: 55%         ]                   |
|   Base 40, Soul 5 +25, This choice -10                   |
| [ Give to his church                 ]                   |
|   This costs 3 Food. You have 1.                         |
| [ See that he does not walk down ... ]                   |
|                                                          |
|                                            (nothing here)|
+----------------------------------------------------------+
```

- Title, text, choices and costs are from `engine.events.event(id)`, with the id in `pending_info`. Availability, reason, chance and parts are from `pending_info.choices`.
- `EventPlaceLabel` shows `event.place` "In {province}." if `pending_info.province` is not empty, otherwise it is hidden.
- A choice with a roll reads "{text}: {chance}%". One without (`chance` -1) reads only its text.
- Under a choice: its cost, `event.cost` "Costs {cost}.", with the costs as "3 Food, 1 Blood"; then its parts. If it is unavailable, the reason takes the place of the cost. A line with nothing to say is hidden.
- A choice's effect is **not** shown. `events.md` leaves that to the player to find out.
- There is no way to close the window but by choosing.

### Stopping everything else

While `WindowShade`, `SleepWindow` or `EndScreen` is shown:

- It fills the screen with `mouse_filter` `STOP`. The mouse reaches nothing behind: no action, no map, no hover, no log.
- `PlayArea.focus_behavior_recursive` is `FOCUS_BEHAVIOR_DISABLED`. Without this a button that had the focus can still be pressed with Enter through the shade; with it the focus is dropped and Tab stays in the window *(both measured)*. It is set back to `FOCUS_BEHAVIOR_INHERITED` afterwards.
- No control in a window has the focus when it opens, so an Enter meant for something else chooses nothing.

## P14. The hunters window

`HuntersWindow` has the same form. Its title, its text with the province from
`pending_info`, its three choices and the line below them (`HuntersRiskLabel`)
are the texts of `suspicion-and-hunters.md` S5: `hunters.title`, `hunters.text`,
`hunters.choice.0` to `hunters.choice.2`, `hunters.risk` and
`hunters.risk_wounded`. The last is used when `wounded` is true. Chances and
parts are from `pending_info.choices`.

Hunters who find the lord asleep open no window. They are told in the summary
of the sleep (P16) and in the log.

## P15. The result

After a choice, `ResultWindow` takes the place of the window:

- The title of the event, or of the hunters.
- What was chosen: for an event `event.answered` "{title}: {choice}."; for hunters `hunters.answered` "{choice}."
- What came of it: the line that `UiLog.lines` makes of the run at the very **start** of the call's `entries`, if the `why` of that run is this event's id (for hunters: `"hunters"`). Otherwise, or if it makes no line, `event.nothing` "Nothing changes."
- `ResultContinueButton`, `window.continue` "Continue".

What was chosen also goes into the log as a line of its own, before the lines of
the call. Its date is the `months_passed` from before the call.

**Two clicks in a row must not answer twice.** All three windows have the same
place and width. The choices are in the left 520 of it. `ResultContinueButton` is
at the right edge, in the last 200, where no choice ever is. So the second click
of a double click lands on nothing.

### Cases

| Case | What the player sees |
|---|---|
| **An event right after an event** | Result of the first; Continue; the event window again, with the new title, text and choices. Nothing of the old one is left. The play area behind is refreshed between them |
| **Hunters at the end of a moon** | The log already shows the end of the moon up to then, and `Actions left` is 0. The hunters window opens. After the choice: the result; then an event if one is due; then the new moon |
| August 986, hunters and an event in one moon end | Three windows one after another, each followed by its result |
| **The choice ends the game** | The result, so that the player sees what did it; Continue; the end screen. The event or hunters window does not come back |
| The choice is followed by a sleep | The result; Continue; the sleep; then an event on waking, the end, or the new moon |
| An action ends the game | The end screen at once. No window was open |

# Part E: sleep and the end

## P16. The sleep

`SleepWindow` covers the whole screen and cannot be seen through. Everything it
shows comes from `engine.last_sleep`. The sleep is already over in the engine;
this only shows it.

**The moons go by.**

- It lasts `seconds = clampf(moons_slept × 0.25, 1.0, 6.0)`. A sleep of 1 moon takes 1 second, 12 take 3, and 24 or more take 6: 600 moons pass at 100 a second.
- After `t` seconds the moons shown are the whole part of `moons_slept × t ÷ seconds`, at most `moons_slept`.
- `SleepTitle` is `sleep.title` "{term:stillness}". `SleepDateLabel` has the date of `from_months_passed` plus the moons shown. `SleepCountLabel` is `sleep.count` "Moon {shown} of {length}". `SleepMoon` is a drawn disc that waxes and wanes once for each moon; above 4 moons a second it stays full, so that it does not flicker.
- `{length}` is the length the sleep was to have. If the lord is found, the count stops early.
- `SleepSkipButton`, `sleep.skip` "Skip", goes to the summary at once.

`SleepWindow.advance(seconds: float)` moves it on. `_process` calls it with its
`delta`. Tests call it themselves and wait for nothing.

**The summary** then takes the place of the moons. From the top:

| Node | Shows |
|---|---|
| `SleepCauseLabel` | `sleep.chosen` "You chose to sleep." or `sleep.forced` "Hunger put you to sleep." by `cause` |
| `SleepSpanLabel` | `sleep.span` "You slept {moons} moons, from {from} to {to}." and `sleep.span.one` "You slept 1 moon, from {from} to {to}." |
| `SleepHuntersLabel` | Only if `discovered`: `sleep.found_won` "Hunters from {province} found you, and you drove them off.", `sleep.found_lost` "Hunters from {province} found you. You lived, Wounded." or `sleep.found_destroyed` "Hunters from {province} found you. You did not wake." by `survived` and `hunters_beaten` |
| `SleepBloodLabel` | `sleep.blood` "{term:blood}: {before} to {after}" |
| `SleepWoundLabel` | `sleep.healed` "Your wound has closed.", only if `wounded` is true in `before` and false in `after` |
| `SleepTable` | One row for each province in list order: its name, then {term:people}, {term:grip} and {term:suspicion}, each as `sleep.from_to` "{before} to {after}", or only the number if it is the same |
| `SleepLostLabel` | `sleep.lost` "No longer yours: {provinces}.", with the names from `provinces_lost`. Hidden if none |
| `SleepContinueButton` | `window.continue` |

`SleepContinueButton` closes the window, and the gloss goes off (P2). Then comes
step 3 of P11.

Ataraxia has no `sleep_began`, so it goes straight to the end screen.

## P17. The end

`EndScreen` covers everything. It is filled from `engine.account()`.

| Node | Shows |
|---|---|
| `EndTitle` | `end.<ending id>`, below |
| `EndText` | `engine.events.ending_text(ending, year)` |
| `EndDateLabel` | `end.date` "{name}, {date}" |
| `EndHeldLabel` | `end.held` "Provinces held ({count}): {provinces}", the names in the order given |
| `EndReign` | The account, one row for each line below |
| `EndLog` | The lines of the call that ended the game, so that the reason can be read |
| `StartOverButton` | `end.again` "Start over" |

| Key | Text |
|---|---|
| `end.ending_demesne` | All six provinces |
| `end.ending_time` | Time runs out |
| `end.ending_destroyed` | Destroyed |
| `end.ending_sleep` | {term:ataraxia} |

**The account of the reign.** All rows are shown, also those at 0, except that
the last two are left out when their list is empty.

| Key | Text | From |
|---|---|---|
| `reign.awake` | Moons awake: {waking_moons_ended} | `account()` |
| `reign.asleep` | Moons asleep: {moons_asleep}, in {sleeps} sleeps. The longest: {longest_sleep} | `reign` |
| `reign.fed` | Fed gently: {fed_gently}. Killed: {killed} | `reign` |
| `reign.hunters` | Visits by hunters: {hunters_faced}. Beaten: {hunters_beaten} | `reign` |
| `reign.most` | Most provinces at once: {most_held} | `reign` |
| `reign.taken` | Taken: {list} | `provinces_taken`, each as "{province} ({date})" |
| `reign.choices` | What you chose: {list} | `events`, each as "{title}: {choice}" |

Lists are separated by "; ". `EndReign` and `EndLog` scroll if they are long.

## P18. Starting over

`StartOverButton` hides the end screen and shows `StartScreen`, with the last
name already in the field and selected. Beginning works as in P5. Nothing of the
old game remains: not the log, `LastActionLabel`, the selection, the gloss, an
open window or the sleep. The next game has its own `rng`.

## P19. The end and open windows

- The engine empties `pending` when the game ends. The interface never shows a choice window then, whatever was open before.
- The end screen comes after the result window or the sleep that led to it, and never under them.
- At the 36th moon's end, hunters and events are still answered, each in its window, before the end screen.
- A lord destroyed in their sleep: the moons go by up to that moon, the summary says so, then the end screen.

# Every control

"Press" is a click, or Enter with the focus on it. Labels and cards are in the
tables of P6 to P17; the rest are here.

| Node | Shows | Value from | Pressing it |
|---|---|---|---|
| `NameEdit` | The name typed | the player | Enter: as `BeginButton` |
| `NamePrompt`, `NameHint` | `start.prompt`, `start.no_name` | `names.json` | |
| `BeginButton` | `start.begin` | `names.json` | Starts the game (P5) |
| `ErrorTitle`, `ErrorList` | The heading and the errors | the loaders | |
| `DateLabel` | The date | `engine.date()` | |
| `ActionsLabel`, `MoonsLabel` | P6 | `actions_left`, `waking_moons_ended` | |
| `IronLabel`, `FoodLabel` | P6 | `iron`, `food` | |
| `MapView` | The map | `map.md` | Chooses the province there, or none |
| `HoverPanel` | P8 | the hovered province | |
| The labels of the lord | P9 | P9 | |
| The labels of the province | P8 | P8 | |
| `HuntGentleButton` | Name and chance | the option `hunt_gentle` | `act("hunt_gentle", option.args)` |
| `HuntKillButton` | the same | `hunt_kill` | `act` with `hunt_kill` |
| `BindFearButton` | the same | `bind_fear` | `act` with `bind_fear` |
| `BindBargainIronButton`, `BindBargainFoodButton` | Price and chance | `bind_bargain`, `pay` `iron` or `food` | `act` with `bind_bargain` |
| `BindAweButton` | Name and chance | `bind_awe` | `act` with `bind_awe` |
| `BountyButton` | Name, always works | `bounty` | `act` with `bounty` |
| `StudyBodyButton`, `StudyMindButton`, `StudySoulButton` | Attribute and chance | `study`, `attribute` | `act` with `study` |
| `MeditateButton` | Name and chance | `meditate` | `act` with `meditate` |
| `FortifyButton` | Name, always works | `fortify` | `act` with `fortify` |
| `StillnessButton` | Name, always works | `stillness` | `act` with `stillness` |
| `WaitButton` | Name, always works | `wait` | `act` with `wait` |
| `LastActionLabel` | The latest action's line | P12 | |
| `LogText` | The log | the entries of every call | Scrolls |
| `EventTitle`, `EventText`, `EventPlaceLabel` | P13 | `event(id)`, `pending_info` | |
| `EventChoice0Button` to `EventChoice2Button` | Text and chance | `event(id)`, `pending_info.choices` | `choose(0)` to `choose(2)` |
| `EventChoice0Text`, `EventChoice0Parts`, and for 1 and 2 | Cost or reason; parts | the same | |
| `HuntersTitle`, `HuntersText`, `HuntersRiskLabel` | P14 | `names.json`, `pending_info`, `wounded` | |
| `HuntersChoice0Button` to `HuntersChoice2Button` | Text and chance | `names.json`, `pending_info.choices` | `choose(0)` to `choose(2)` |
| `HuntersChoice0Parts`, and for 1 and 2 | Parts | `pending_info.choices` | |
| `ResultTitle`, `ResultChosen`, `ResultText` | P15 | the call's `entries` | |
| `ResultContinueButton` | `window.continue` | `names.json` | Goes on (P11) |
| `SleepTitle`, `SleepDateLabel`, `SleepCountLabel`, `SleepMoon` | The moons going by | `last_sleep` | |
| `SleepSkipButton` | `sleep.skip` | `names.json` | To the summary |
| The labels and table of the summary | P16 | `last_sleep` | |
| `SleepContinueButton` | `window.continue` | `names.json` | Goes on (P11) |
| `EndTitle`, `EndText`, `EndDateLabel`, `EndHeldLabel`, `EndReign`, `EndLog` | P17 | `account()`, `events` | |
| `StartOverButton` | `end.again` | `names.json` | To the first screen (P18) |

# P20. The font

**Godot's built-in font is used, and no font file is added.** It is Open Sans
SemiBold. With fonts of the computer switched off it has ă, â, î, ș and ț and
their capitals, and its ș and ț (U+0219, U+021B) and Ș and Ț (U+0218, U+021A) are
different glyphs from the ones with a cedilla (U+015F, U+0163, U+015E, U+0162)
*(measured)*.

- No theme, scene or script sets another font. Sizes may be set.
- It has the dash "–", "…", the curly quotes and "×". It has **no** arrows, moon, circle, triangle or warning sign *(measured)*. Such marks are drawn, not written.
- In the game the font may still borrow from the computer's fonts. Only a typed name can need that.

**The test must not borrow.** A plain `has_char` asks only the font itself, but
text drawn on the screen does borrow. The test uses:

```gdscript
var font: FontFile = ThemeDB.fallback_font.duplicate()
font.allow_system_fallback = false
```

# Tests

Run by `tests/run_tests.gd`: `tests/test_ui_names.gd` (A), `tests/test_ui_start.gd`
(B), `tests/test_ui_actions.gd` and `tests/test_ui_log.gd` (C),
`tests/test_ui_windows.gd` (D), `tests/test_ui_game.gd` (E).

## Testing scenes without a window

**The runner (part A).** Today the tests run inside `_initialize`. There the root
is not yet in the tree, and `_ready` of an added node does not run *(measured)*.
Two changes to `tests/run_tests.gd`:

- `_initialize` only calls the present body, moved to its own function, with `call_deferred()`.
- A test method is called with `await instance.call(method_name)`. This works for tests that wait for frames and for those that do not *(measured)*.

All existing tests must still be found and give the same result.

**The helper,** `tests/ui_helper.gd` (not named `test_`, so it is not run):

| Call | Does |
|---|---|
| `open() -> MainScreen` | Makes a `SubViewport` of 1440 × 900 under the root, puts `scenes/main.tscn` in it and waits one frame. The headless root window is only 64 × 64 *(measured)* |
| `click(name: String) -> bool` | Finds the control, scrolls it into view, and sends a mouse move, press and release at its centre with `push_input(event, true)` to the `SubViewport`. Returns whether its `pressed` signal fired |
| `click_at(point: Vector2)` | The same at a point, for the map |
| `type(text: String)` | Clicks `NameEdit` and sends one key event for each character, with `unicode` set |
| `start(name := "Radu")` | Types the name, clicks `BeginButton`, waits one frame |
| `shown(name) -> bool`, `text(name) -> String` | Whether it is visible in the tree; its text |

A real click is needed. `pressed.emit()` fires even on a disabled button
*(measured)*, and it would pass through a window. Clicks, typing and Enter all
work headless in this way, and a disabled or covered button does not fire
*(measured)*.

**Fixing chance.** After `start`, set `main.rng.seed`. The helper `rng_for` of
`time-and-moon.md` finds a seed; take the seed it found. State is set directly in
`main.engine`, followed by `main.refresh()`. "Quiet" means that every event is
marked as having happened. Tests are quiet unless a row says otherwise. Free the
`SubViewport` at the end of each test.

## Part A

| # | Rule | Test |
|---|---|---|
| A1 | P20 | **Every letter is in the font.** Collect every character of: each `name` and `suggested_name` in `provinces.json`; every text in `names.json`; every `title`, `text` and ending in `events.json`; the 95 characters from U+0020 to U+007E; and ă â î ș ț Ă Â Î Ș Ț. With the font above (no borrowing), `has_char` is true for each. The message names the character, its code and where it is from |
| A2 | P20 | The test in A1 can fail: with the same font `has_char(0x4E2D)` is false |
| A3 | P20 | None of U+015E, U+015F, U+0162, U+0163 is in the three files. In the font, the glyph index of each of the four letters with a comma differs from that of its partner with a cedilla (`font_get_glyph_index` of the primary `TextServer`) |
| A4 | P1 | The real file loads without errors, and every term, month, Blood and resource key of P2 exists. Broken JSON, an array, and a number as a value each give the error of P1, and nothing is kept |
| A5 | P1 | Placeholders: a value, a constant and a term in one text. A value of `{blood}` stays `{blood}`. `count` 1 takes the `.one` text and 2 does not. A missing key gives the key in brackets |
| A6 | P2 | A text that is only `{term:stillness}` gives "Nemișcarea (the Stillness)" with the gloss on and "Nemișcarea" with it off. `tip` gives the gloss both times |
| A7 | P2 | `date` for 0, 1, 2, 6, 7, 12 and 605 equals the table in `time-and-moon.md` R3, and equals `engine.date()` for every number from 0 to 1,300 |
| A8 | P1 | In every text of `names.json`, each upper-case placeholder is a constant of `SimBalance` and each `{term:…}` exists |

## Part B

| # | Rule | Test |
|---|---|---|
| B1 | P5 | The first screen is shown, the play area is not. `BeginButton` is disabled and the hint is shown. Three spaces: the same, and Enter starts nothing |
| B2 | P5 | Typing 30 letters leaves 24. A name of 24 letters W is cut in `LordNameLabel`, and its tooltip has all of it |
| B3 | P5 | "  Radu " and Enter: `engine.lord_name` is "Radu", and the play area is shown. `{blood}` and `[b]x[/b]` are shown as typed |
| B4 | P6, P8, P9 | After `start`: June 986, 3 actions, 0 Iron, 0 Food; every label of P8 and P9 has the value of the starting state; Severin is chosen; `StarvingLabel` and `HunterWarningLabel` are hidden |
| B5 | P9 | For Tether 10 to 1, `SleepLengthLabel` has the number in `sleep_preview()`; "1 moon" and not "1 moons" for one. Home Suspicion 4 shows 4% and "each moon"; 0 shows the other text |
| B6 | P7 | Find the label points on the screen with the `fit` of `map.md` and the data, and click each of the six provinces: the right panel has its name and numbers. Move over Dolj with Severin chosen: `HoverPanel` shows Dolj, the right panel Severin. Click outside: `province.none` |
| B7 | P8 | Suspicion 10 in the chosen province shows the warning, 9 does not |
| B8 | P4 | With the `SubViewport` at 1440 × 900, 1600 × 900 and 1440 × 1100: the side panels, top and log keep their sizes and the map has the rest. The choice is kept. Nothing visible reaches outside the canvas |
| B9 | P5 | Load broken text into the names, the provinces or the events in turn and call `check_data()`: only `ErrorScreen` is shown, with the loader's own lines. With good text again, the first screen |
| B10 | P1 | No `.tscn` under `scenes/` has a `text`, `tooltip_text` or `placeholder_text` that is not empty. Then load a copy of `names.json` with `#` put after every text and call `refresh()`: every visible label and button that has a letter in it has a `#`, except those that show only the lord's or a province's name |

## Part C

| # | Rule | Test |
|---|---|---|
| C1 | P10 | All eleven action ids have a card, visible in the tree, and every one of the 14 buttons exists. With each of the six provinces chosen, every button's text, state and lines equal its option from `options()` |
| C2 | P10 | The parts shown add up to the chance shown, for every button with a chance, with attributes of 0, 5, 8 and 10 |
| C3 | P10 | For each action, one state in which it is unavailable: the button is disabled and visible, the reason is a sentence (not an id, no braces or brackets), and `click` returns false with equal snapshots before and after |
| C4 | P10 | Iron 2 and Food 1: the Iron button is enabled, the Food button is not, and the card has both the effect and the reason. Body 10: only `StudyBodyButton` is disabled |
| C5 | P10 | For each of the 14 buttons, a state in which it is available: a click spends one action (all of them for `stillness`), and `engine` equals a second engine with the same seed on which `act` was called with the same id and `args` |
| C6 | P7, P10 | With no province chosen, the six cards on the right are visible and disabled with `reason.no_province`, and those on the left are unchanged |
| C7 | P11 | **The last action of a moon.** Three clicks on `WaitButton` with Blood 2: July 986, 3 actions left, Iron 3. The log has the third wait, then Blood, then the income. `LastActionLabel` has the wait |
| C8 | P12 | `UiLog.lines` for the entries of each outcome in P12, made by playing it with fixed rolls: the lines in the tables. The expected lines are written out in the test, not built from `names.json`. Among them, word for word: |
| | | "Your prey gets away and talks. Suspicion in Severin +1, now 1. Rolled 66, needed 65 or less." for both hunts |
| | | "Your study of Body bears fruit. Body +1, now 6. Rolled 60, needed 60 or less." and the same for Mind and Soul |
| | | The three lines of "Fear in Mehedinți" in `provinces.md` 10, as one line |
| | | "Severin pays 3 Iron." and, with Mehedinți held, "Mehedinți pays 1 Iron and 1 Food.", in one line in list order |
| | | "A year has passed and the people have grown: Dolj +5, now 105; Gorj +5, now 105; Mehedinți +5, now 105; Olt +5, now 105; Oltenia Plains +5, now 105; Severin +5, now 105." |
| | | "You give bounty in Gorj. Food -3, now 0. Suspicion -3, now 4." |
| C9 | P12 | The example of P12, up to the event, word for word |
| C10 | P12 | Two games with random available moves, seeds 1 and 2, not quiet, played on the engine alone to their end, each call's entries given to `UiLog.lines`: no key is missing, and no line has `{`, `}`, `[` or `]`. The `months_passed` of the lines never falls from one line to the next in the whole game. Outside sleeps, every change entry has its `now` in the line made from its run, with these exceptions, whose texts in P12 do not give it. Only the size of the change is in the line: `income`; `iron` and `food` of `bind_bargain`; `blood` of `bind_awe`. Only words: `wounded`, `destroyed`, and `actions_left` of `wait` and `stillness`. Nothing: the changes whose text is empty |
| C11 | P12 | A sleep of 600 moons, chosen in June 986 (Tether 1, Blood 5, home Suspicion 0, Gorj with Grip 9 and Suspicion 4, both rumour rolls failing): at most 10 lines for the call. The log has the headings June 986, July 986 and July 1036, each once and in that order, and no others. The lines for fading, growth and sleep and "You wake." are all under July 1036. The change shown for each province equals the difference between `before` and `after` in `last_sleep` |
| C12 | P12 | After 20 moons of waiting, with Blood put back to 5 each moon, the log is at its end, and the first line is still in it and can be scrolled to |

## Part D

| # | Rule | Test |
|---|---|---|
| D1 | P13 | For each of the ten events, opened by setting a state that makes it due and then acting: title, text, three choices, costs and chances are those of the data and of `pending_info` |
| D2 | P13 | The priest with 1 Food: the second choice is visible, disabled and says what it costs and what the lord has |
| D3 | P13 | **Nothing else works.** With the event window open, and again with the hunters, the result: `click` on each of the 14 action buttons returns false; clicking a province on the map does not choose it; Enter and Tab reach nothing in `PlayArea`, also when an action button had the focus before. Equal snapshots |
| D4 | P14 | Home Suspicion 10, three waits: the hunters window, 0 actions left, the three chances of `pending_info`, the province's name. Wounded: the other risk line |
| D5 | P15 | **An event right after an event.** Iron 10 and home Suspicion 5, only those two not quiet, one wait (the first worked example of `events.md`): the priest; choose the third; the result has Blood +2; Continue; the steward, with no word of the priest left; choose the second; Continue; the play area with 2 actions left. `engine` has recorded both choices |
| D6 | P15 | **A double click.** Two clicks at the same point on a choice make one call to `choose`. So do two clicks on `ResultContinueButton` with a second event waiting: that event is still unanswered |
| D7 | P15 | **Hunters during the end of a moon, then an event.** The worked example of `time-and-moon.md` 8, by clicks: hunters, result, event, result, October 986 with 3 actions |
| D8 | P15 | A choice without any effect, such as "Burn it", gives "Nothing changes." |
| D9 | P11 | While the result of the first choice in D5 is open, the log and the left panel do not yet show anything after it |

## Part E

| # | Rule | Test |
|---|---|---|
| E1 | P16 | For sleeps of 1, 12, 60 and 600 moons (Tether 7, 3, 2, 1): `advance` by the seconds of P16 less 0.01 is still on the moons, by 0.02 more on the summary. Halfway, the date is between the two dates. 600 moons take 6.0 seconds |
| E2 | P16 | `SleepSkipButton` goes to the summary. The summary of Example A of `stillness.md` has its numbers, Dolj as lost, and the wound healed. Continue then gives the event on waking if it is not quiet |
| E3 | P16 | Example B of `stillness.md`: the count stops at 2 of 6, and the summary names Gorj. No hunters window is ever shown |
| E4 | P2, P16 | Before the first sleep the button for it reads "Nemișcarea (the Stillness): always works"; after Continue "Nemișcarea: always works". Its tooltip has the gloss both times. After starting over the gloss is back |
| E5 | P17 | Each of the four endings, from the states of T19, T20, T26 and T28 in `time-and-moon.md`, by clicks: the title, the text from `events.json` with the year filled in, the date, the provinces held, and every row of the account as in `account()` |
| E6 | P19 | **An ending while a window is open.** Wounded, home Suspicion 10, a roll that loses: after the choice the result is shown and the end screen is not; after Continue the end screen is shown and no window is |
| E7 | P19 | Wounded, Tether 3, home Suspicion 9, found and beaten in the first moon asleep: the moon, the summary, the end screen, in that order |
| E8 | P17, P18 | **A whole game by clicks,** below |

**E8.** Not quiet. `open()`, `start("Radu")`, `main.rng.seed = 986`. Then up to
2,000 times, until `EndScreen` is shown:

1. If `ResultWindow` is shown, click `ResultContinueButton`.
2. Otherwise, if `SleepWindow` is shown, click `SleepSkipButton` if it is shown, or else `SleepContinueButton`.
3. Otherwise, if `EventWindow` or `HuntersWindow` is shown, click its first choice that is enabled.
4. Otherwise choose Severin on the map, if it is not chosen, and click the first enabled of `HuntGentleButton`, `HuntKillButton` and `WaitButton` if Blood is below 3, or else the first enabled of `BindFearButton` and `WaitButton`.

Every click must return true, and after each at most one of the windows is
shown. The test reads only the screen to decide, except for the Blood, which it
may take from `engine`. At the end:

- `EndTitle` and `EndText` fit `engine.ending`, and the date and provinces are those of `account()`.
- Click `StartOverButton`: the first screen, with "Radu" in the field. Click `BeginButton`: June 986, 3 actions, the starting state, a log with only its opening, no window, Severin chosen.
- Play one more action, to show that the second game works.

Run it once more with seed 987, clicking only `WaitButton` in step 4.

## To look at once, by a person

Headless Godot draws nothing. The builder of each part runs the game and reports:

1. Every letter is right in Mehedinți and Nemișcarea, in the panels, on the map and in tooltips.
2. At 1152 × 720, 1366 × 768 and 1920 × 1080 nothing overlaps and no text is cut, with all cards showing reasons.
3. The sleep of 600 moons can be followed and does not flicker.
4. In an event, the numbers behind the shade can still be read.

# Open questions

Each is settled here with the simplest option, so nothing waits on an answer.

**The font needs no file.** Godot's built-in font passed the check, so nothing
has to be supplied.

Chosen by the analyst:

1. **An empty name does not start the game.** The alternative is a name given by the game.
2. **Names have at most 24 characters.**
3. **The game opens maximised, and text grows with the window.** There is no setting for text size.
4. **Study has a button for each attribute, and a bargain one for each payment.** So there is no separate choice to make first, and every chance is in sight.
5. **No action asks for confirmation,** not even a sleep of 600 moons. Its length is always on the screen.
6. **Home is chosen at the start of a game.** `map.md` starts with nothing chosen; the play screen chooses right after.
7. **The gloss goes off after the first sleep.** "The first time" could also mean only the very first label. Tooltips always have it.
8. **Each choice is followed by a result and a Continue button.** It costs one more click for each event, shows what the choice did, and keeps a double click from answering the next event.
9. **What a choice will do is not shown,** only its cost and chance, as the events were written. This includes that a failed visit to the riders' camp wounds. For the hunters it is shown.
10. **Everything stops while a window is open,** also looking at other provinces and scrolling the log.
11. **A sleep takes 1 to 6 seconds** and can be skipped. Both numbers are in `sleep_window.gd`, because they are not rules.
12. **In the log a sleep is added up** to a few lines, all dated to its last moon. The full entries stay in the engine.
13. **The log is not saved** and cannot be searched.
14. **There is no button to give up a game** before it ends. Closing the window does.
15. **The end screen hides the map.** The last log lines are on it, so that the cause can be read.
16. **All texts** given here are drafts that the owner may rewrite in `names.json`.
17. **What the entries cannot carry is left out of a kept sentence,** and nothing else in it is changed. These are all the places:
    - "You study and learn nothing new." does not name the attribute, because a roll does not say what was studied.
    - "You have taken a life and feel little." is not followed by "Tether stays at …", because nothing changed and so there is no entry.
    - A change that a limit stopped completely has no entry (`hub/decisions.md`), so its sentence, such as "Blood stays at 5, its limit.", is not shown.
    - ", its limit" is missing after a change that was cut short.
    - Income does not say how much of it comes from the number of people. The tooltip of `PaysLabel` explains it.
    - A change of Grip or people by an event or a sleep has no reason at its end, because the entry has only an id. The line before it, or the lead, gives the cause.

    They can come back if the entries ever carry them.
18. **Where the interface's words differ from specs that allow it,** or add to them:
    - "Rolled …, needed … or less." is added at the end of the line for a hunt, study or meditation, whose own sentences do not give the roll.
    - Fading gives its cause once, before the provinces, and not after each (`suspicion-and-hunters.md` 4).
    - Grip and people changed by an event have the form of `provinces.md` 8 and not the one in `events.md` 6, because the first is kept for any cause.
    - Every action but the three binds uses the texts of `lord-and-actions.md` 4 when the game is over or a choice is waiting, also `fortify` and `bounty`, for which `suspicion-and-hunters.md` S11 has others.
19. **The label of a part** is shown as the rules give it. Only `low_tether` is an id, and `part.low_tether` in `names.json` holds its words (`provinces.md` 4).
20. **The interface works out month and year** from `months_passed` for log headings and for the passing moons, because `date()` takes no number. If the engine gets a call that does, it is used instead.
21. **Number keys and other shortcuts** are left out. Tab and Enter work.
22. **The window is designed at 1440 × 900 and can be made no smaller than 1152 × 720.** Below that the small text would be hard to read. The sizes of the panels and of the text (P4) were chosen to fit it.
23. **Actions that need no province are on the left, under the lord,** because they are about the lord or the hall. They could also have a bar of their own.
24. **Starting over fills in the last lord's name,** selected, so that typing replaces it and Enter keeps it. The field could also be empty.
25. **Spaces at the ends of a name are removed,** and any other character is allowed.
26. **With no province chosen, its actions stay visible** but disabled, and show no chance.
27. **An action that cannot be used still shows its chance;** the reason takes the place of what it does.
28. **Hovering opens a small panel on the map** and leaves the right panel on the chosen province.
29. **"Pays" shows the province's basic yield,** not what it will pay this moon. The extra for its people is in the tooltip.
30. **The latest action has a line of its own above the log,** so that a long end of a moon does not push it out of sight. The log has a heading for each date and shows the newest lines brighter.
31. **The summary of a sleep lists all six provinces,** also those not held.
32. **The account of the reign** has the rows of P17. Numbers at 0 are shown too; empty lists are not.
33. **Data that cannot be used stops the game** at a screen with the errors.
34. **The interface is built in five parts.** The order asked for at least two.
