# Order 2: Spec: time, the end of a moon, and the endings

- Type: spec
- Maker: analyst-1

- Type: spec
- Writes: hub/specs/time-and-moon.md

## Goal
A builder can write the game's engine from this spec: starting a game, spending actions, ending a moon, and ending the game.

Read first: hub/decisions.md (Time, The end of a waking moon), hub/roadmap.md (Stage 1), and Endings in hub/reference/stage-1-events.md.

Cover:
- The starting state of the ready-made lord and the six provinces, as listed in the roadmap.
- Three actions a moon, and what happens when the last is spent.
- The eight steps that end a waking moon, in order, and the shorter order for a moon asleep. For each step, name the spec that owns its rule.
- How the engine stops partway through the end of a moon for an event or the hunters, and resumes at the right place.
- The calendar: June 986 is the first moon. State how month and year follow from `months_passed`, and which moons trigger fading (every 3) and growth (every 12).
- The limit of 36 waking moons. Moons asleep do not count.
- The four endings, when each is checked, and what the closing account contains: ending, date, provinces held, and a short account of the reign. Say which facts the engine must record for that account.
- The engine's public calls, with arguments, return values, and what an invalid call does.
- Determinism: the same seed and the same choices give the same state. State the order of random draws across the end of a moon.

Defaults to use, and to list under Open questions:
- When the lord chooses Nemișcarea, the waking moon ends in the normal order and the sleep begins after step 8. If sleep is also forced that moon, there is only one sleep.
- If two endings are true together, the order is destroyed, Ataraxia, all six provinces, time.
- Outside the end of a moon, an ending is checked as soon as an action or choice is resolved, before any new event is shown. Inside it, the check is at step 7, but a destroyed lord is shown no further event.

## Shared words and boundaries
Nine specs are being written side by side and you cannot read the others. Use these names exactly. For a rule another spec owns, name that spec and do not restate the rule.
- Owners: `time-and-moon.md` (engine, calendar, order of a moon, endings); `lord-and-actions.md` (attributes, Blood, Tether, hunt, study, meditate, wait, how chances are shown); `provinces.md` (held, Grip, bind, income, growth); `suspicion-and-hunters.md` (Suspicion, rumour, fading, fortify, bounty, hunters, wounds); `stillness.md` (sleep); `events.md` (events and their data); `map.md` (province data, picking, drawing); `play-screen.md` (interface, names, font); `simulation.md` (the 500-game test).
- Code: `scripts/sim/balance.gd`, `engine.gd`, `lord.gd`, `map.gd`, `events.gd`, with class names `SimBalance`, `SimEngine`, `SimLord`, `SimMap`, `SimEvents` (`Engine` is already taken by Godot). Interface code is in `scripts/ui/`.
- Data: `assets/data/provinces.json`, `assets/data/events.json` (events and ending texts), `assets/data/names.json` (display names), `assets/map/regions.png`.
- State: lord `body`, `mind`, `soul`, `blood`, `tether`, `wounded`, `starving_moons`; game `iron`, `food`, `fortification`, `months_passed`, `waking_moons_ended`, `actions_left`; province `id`, `people`, `grip`, `suspicion`. Held is worked out from Grip, not stored.
- Actions: `hunt_gentle`, `hunt_kill`, `study`, `meditate`, `bind_fear`, `bind_bargain`, `bind_awe`, `fortify`, `bounty`, `stillness`, `wait`.
- Engine calls: `new_game(rng, lord_name)`, `options()` (every action with its availability, reason and chance), `act(action_id, args)`, `choose(index)`. `pending` is `""`, `"event"` or `"hunters"`; while it is not empty only `choose` is accepted.
- Rolls: one `rng.randi_range(1, 100)` per roll, success if it is equal to or below the chance, and no draw when nothing is uncertain. The limits of 5 and 95 apply to rolls the lord makes (actions, hunters, event checks), not to background chances (rumour, discovery, Tether loss). List this reading under Open questions if your spec uses it.
- Every change to a number adds a log entry saying what changed, by how much and why.
- Rules code holds no province names and no event text. The home province is the one with `home: true` in the data.

## Scope
hub/specs/time-and-moon.md only.

## Done when
- The file exists, and it is the only file changed.
- It gives the steps of a waking moon and of a moon asleep in the order written in hub/decisions.md, with none missing or moved.
- It has a worked example of one complete moon end, from a stated starting state and stated rolls to the final state.
- It states that August 986 is the third moon, that Suspicion fades when `months_passed` reaches 3, and that people grow when it reaches 12.
- It covers these cases: the 36th moon ends with hunters due; the sixth province is taken with the first action of a moon; an event and the hunters fall in the same moon end; Nemișcarea is chosen on the 36th moon.
- Every rule has a headless test described, including how the test fixes the outcome.
- Nothing contradicts hub/decisions.md, and every choice the analyst made is under Open questions.
