# Order 6: Spec: Nemișcarea, the Stillness

- Type: spec
- Maker: analyst-1

- Type: spec
- Writes: hub/specs/stillness.md

## Goal
A builder can write the lord's sleep from this spec: how it starts, how each moon of it passes, how it is cut short, and how the lord wakes.

Read first: hub/decisions.md (Nemișcarea, The end of a waking moon) and hub/gdd.md (Nemișcarea).

Cover:
- The two ways in: the action `stillness`, and the third moon in a row that ends at 0 Blood.
- The table of lengths by Tether. The length is fixed by Tether when the sleep begins.
- One moon asleep, in order: the calendar step (with fading and growth), then the loss of Grip every 24th moon and of Blood every 7th moon of this sleep, then the roll for discovery. There is no income and no rumour.
- Discovery: the chance in percent is the home province's Suspicion, so at 0 it cannot happen. The defence is 40 + 10 × fortification. The province affected is the one with the highest Suspicion, which may not be the home province.
- After discovery: the lord wakes if they survive, and the results of winning and losing follow the hunters' rules.
- Waking: it costs 1 Blood, resets `starving_moons`, heals a wound only if the sleep was not disturbed, and begins a new moon with three actions.
- Grip lost in sleep can lose provinces, but never Severin.
- Tether 0: the thousand-year sleep is the ending Ataraxia. It is an ending as soon as it is due, so its 12,000 moons are not played out one by one. Keep the year the lord fell asleep for the ending text.
- What the sleep hands to the interface so that the passing moons can be shown, including a summary of what changed.
- What the player is told before choosing to sleep: the length, and the chance of discovery now.

Default to use, and to list under Open questions: when the lord chooses Nemișcarea, the waking moon ends in the normal order and the sleep begins after step 8.

## Shared words and boundaries
Nine specs are being written side by side and you cannot read the others. Use these names exactly. For a rule another spec owns, name that spec and do not restate the rule.
- Owners: `time-and-moon.md` (engine, calendar, order of a moon, endings); `lord-and-actions.md` (attributes, Blood, Tether, hunt, study, meditate, wait, how chances are shown); `provinces.md` (held, Grip, bind, income, growth); `suspicion-and-hunters.md` (Suspicion, rumour, fading, fortify, bounty, hunters, wounds); `stillness.md` (sleep); `events.md` (events and their data); `map.md` (province data, picking, drawing); `play-screen.md` (interface, names, font); `simulation.md` (the 500-game test).
- Code: `scripts/sim/balance.gd`, `engine.gd`, `lord.gd`, `map.gd`, `events.gd`, with class names `SimBalance`, `SimEngine`, `SimLord`, `SimMap`, `SimEvents` (`Engine` is already taken by Godot). In code the sleep is called `stillness`. Interface code is in `scripts/ui/`.
- Data: `assets/data/provinces.json`, `assets/data/events.json` (events and ending texts), `assets/data/names.json` (display names), `assets/map/regions.png`.
- State: lord `body`, `mind`, `soul`, `blood`, `tether`, `wounded`, `starving_moons`; game `iron`, `food`, `fortification`, `months_passed`, `waking_moons_ended`, `actions_left`; province `id`, `people`, `grip`, `suspicion`. Held is worked out from Grip, not stored.
- Actions: `hunt_gentle`, `hunt_kill`, `study`, `meditate`, `bind_fear`, `bind_bargain`, `bind_awe`, `fortify`, `bounty`, `stillness`, `wait`.
- Engine calls: `new_game(rng, lord_name)`, `options()` (every action with its availability, reason and chance), `act(action_id, args)`, `choose(index)`. `pending` is `""`, `"event"` or `"hunters"`; while it is not empty only `choose` is accepted.
- Rolls: one `rng.randi_range(1, 100)` per roll, success if it is equal to or below the chance, and no draw when nothing is uncertain. The limits of 5 and 95 apply to rolls the lord makes (actions, hunters, event checks), not to background chances (rumour, discovery, Tether loss). List this reading under Open questions if your spec uses it.
- Every change to a number adds a log entry saying what changed, by how much and why.
- Rules code holds no province names and no event text. The home province is the one with `home: true` in the data.

## Scope
hub/specs/stillness.md only.

## Done when
- The file exists, and it is the only file changed.
- The table of lengths matches hub/decisions.md: 1 moon at Tether 6 to 10, then 3, 6, 12, 60, 600 and 12,000.
- A worked example of an undisturbed sleep of 60 moons shows Grip falling by 2, Blood falling by 8 before its lower limit applies, and then the cost of waking.
- It covers these cases: a lord who is discovered while Wounded and loses; discovery on the first and on the last moon of a sleep; a sleep that starts at 0 Blood; waking with 0 Blood; a sleep in which a held province is lost.
- It says how many moons count as slept when the sleep is cut short, because the event `waking_strange` depends on a sleep of 12 moons or more.
- It names every number that belongs in `balance.gd`.
- Every rule has a headless test described, including how the test fixes the outcome.
- Nothing contradicts hub/decisions.md, and every choice the analyst made is under Open questions.
