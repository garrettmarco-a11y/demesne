# Order 7: Spec: events and their data format

- Type: spec
- Maker: analyst-1

- Type: spec
- Writes: hub/specs/events.md

## Goal
A builder can write the event rules and the file `assets/data/events.json` from this spec, and a later event can be added by changing only that file.

Read first: hub/reference/stage-1-events.md (texts, ids, effects, order) and hub/decisions.md (Events, The end of a waking moon).

Cover:
- When events are checked: after every action and at step 7 of the end of a moon. `gates_of_trajan` is checked only at step 4. Say when events caused by waking, or by the result of another event, are checked.
- Each event happens at most once per game. If several are due, they come one at a time in the order of the data file.
- An event stops play until the player chooses.
- The JSON format: id, title, text, when it is checked, condition, and choices with check, modifier, costs, success effects and failure effects.
- A small fixed list of condition types and effect types that is enough for all ten events, each with its exact meaning. Include the targets: that province, the home province, the province with the highest Suspicion (say how ties break), every held province, and the weakest province as the reference file defines it.
- A check is 40 + 5 × attribute + modifier, and its parts are shown before the player chooses.
- A choice whose cost cannot be paid is shown as unavailable with the reason. Every event always has at least one choice that can be made.
- Effects stay within every limit. Say what happens when an effect wounds a lord who is already Wounded, takes Tether to 0, or changes who holds a province.
- The ending texts live in the same file, with `{year}` filled in for Ataraxia.
- How a badly formed data file is reported.
- What the log says.

## Shared words and boundaries
Nine specs are being written side by side and you cannot read the others. Use these names exactly. For a rule another spec owns, name that spec and do not restate the rule.
- Owners: `time-and-moon.md` (engine, calendar, order of a moon, endings); `lord-and-actions.md` (attributes, Blood, Tether, hunt, study, meditate, wait, how chances are shown); `provinces.md` (held, Grip, bind, income, growth); `suspicion-and-hunters.md` (Suspicion, rumour, fading, fortify, bounty, hunters, wounds); `stillness.md` (sleep); `events.md` (events and their data); `map.md` (province data, picking, drawing); `play-screen.md` (interface, names, font); `simulation.md` (the 500-game test).
- Code: `scripts/sim/balance.gd`, `engine.gd`, `lord.gd`, `map.gd`, `events.gd`, with class names `SimBalance`, `SimEngine`, `SimLord`, `SimMap`, `SimEvents` (`Engine` is already taken by Godot). Interface code is in `scripts/ui/`.
- Data: `assets/data/provinces.json`, `assets/data/events.json` (events and ending texts), `assets/data/names.json` (display names), `assets/map/regions.png`.
- State: lord `body`, `mind`, `soul`, `blood`, `tether`, `wounded`, `starving_moons`; game `iron`, `food`, `fortification`, `months_passed`, `waking_moons_ended`, `actions_left`; province `id`, `people`, `grip`, `suspicion`. Held is worked out from Grip, not stored.
- Actions: `hunt_gentle`, `hunt_kill`, `study`, `meditate`, `bind_fear`, `bind_bargain`, `bind_awe`, `fortify`, `bounty`, `stillness`, `wait`.
- Engine calls: `new_game(rng, lord_name)`, `options()` (every action with its availability, reason and chance), `act(action_id, args)`, `choose(index)`. `pending` is `""`, `"event"` or `"hunters"`; while it is not empty only `choose` is accepted. For an event, the index is the position of the choice in the data file, from 0.
- Endings: `ending_demesne`, `ending_time`, `ending_destroyed`, `ending_sleep`.
- Rolls: one `rng.randi_range(1, 100)` per roll, success if it is equal to or below the chance, and no draw when nothing is uncertain. The limits of 5 and 95 apply to rolls the lord makes (actions, hunters, event checks), not to background chances (rumour, discovery, Tether loss). List this reading under Open questions if your spec uses it.
- Every change to a number adds a log entry saying what changed, by how much and why.
- Rules code holds no province names and no event text. The home province is the one with `home: true` in the data.

## Scope
hub/specs/events.md only.

## Done when
- The file exists, and it is the only file changed.
- All ten events and all thirty choices can be written with the listed condition and effect types. A table maps each event to its condition, and each choice to its check, costs, success and failure, matching hub/reference/stage-1-events.md.
- It contains at least two complete events as valid JSON, one of them with a check, a cost and a failure effect.
- Its worked examples include a chance of 55 for the starting lord to answer the priest truthfully, and 75 to leave the first victim for the wolves.
- It covers these cases: two events due at once; `first_death` and `mirror_night` caused by the same kill; `pecheneg_riders` when the lord is already Wounded; the weakest province when only Severin is held; `waking_strange` after a sleep that was cut short.
- It describes a headless test that resolves every choice of every event, with both success and failure where there is a check.
- It describes a test that adds an event using data alone.
- Nothing contradicts hub/decisions.md, and every choice the analyst made is under Open questions.
