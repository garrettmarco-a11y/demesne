# Order 10: Spec: the 500-game test and its three strategies

- Type: spec
- Maker: analyst-1

- Type: spec
- Writes: hub/specs/simulation.md

## Goal
A builder can write the headless test that plays 500 full games with each of three simple strategies, gentle, cruel and random, and prints how often each takes all six provinces. Keep this spec short.

Read first: hub/roadmap.md (Stage 1 acceptance) and hub/decisions.md.

Cover:
- Each strategy as an ordered list of simple rules that choose among the available actions, so that two builders would write the same player. Say how each picks a province, an attribute and a payment, when it sleeps, and how it answers hunters and events.
- Gentle never chooses to kill while it can feed another way. Cruel feeds by killing and uses long sleeps. Random picks evenly among everything available.
- The strategies use only the engine's public calls and what a player can see.
- Seeds: which seeds the 500 games use, and that a strategy's own random choices come from a separate generator, so that they do not disturb the game's.
- What is checked after every step: no error, every value within its limits, and Severin held. Every game must reach an ending within a stated number of steps, so that a game that never ends is a failure.
- What is printed: for each strategy, how many games reached each of the four endings, and the percentage that took all six provinces.
- The percentages are information for the owner. No particular percentage passes or fails the test. The figures in hub/decisions.md came from other strategies and a quick simulation, so they are not targets.
- Where the file goes in `tests/`, how it fits tests/run_tests.gd (each method named `test_*` returns "" to pass), and a time limit that leaves room in the 15-minute limit of the GitHub checks.
- A table for the measured results, with its cells marked `PENDING: after order for the 500-game test`. A later spec order fills it in.

## Shared words and boundaries
Nine specs are being written side by side and you cannot read the others. Use these names exactly. For a rule another spec owns, name that spec and do not restate the rule.
- Owners: `time-and-moon.md` (engine, calendar, order of a moon, endings); `lord-and-actions.md` (attributes, Blood, Tether, hunt, study, meditate, wait, how chances are shown); `provinces.md` (held, Grip, bind, income, growth); `suspicion-and-hunters.md` (Suspicion, rumour, fading, fortify, bounty, hunters, wounds); `stillness.md` (sleep); `events.md` (events and their data); `map.md` (province data, picking, drawing); `play-screen.md` (interface, names, font); `simulation.md` (the 500-game test).
- Code: rules are in `scripts/sim/` with class names `SimBalance`, `SimEngine`, `SimLord`, `SimMap`, `SimEvents`.
- State: lord `body`, `mind`, `soul`, `blood`, `tether`, `wounded`, `starving_moons`; game `iron`, `food`, `fortification`, `months_passed`, `waking_moons_ended`, `actions_left`; province `id`, `people`, `grip`, `suspicion`. Held is worked out from Grip, not stored.
- Actions: `hunt_gentle`, `hunt_kill`, `study`, `meditate`, `bind_fear`, `bind_bargain`, `bind_awe`, `fortify`, `bounty`, `stillness`, `wait`.
- Engine calls: `new_game(rng, lord_name)`, `options()` (every action with its availability, reason and chance), `act(action_id, args)`, `choose(index)`. `pending` is `""`, `"event"` or `"hunters"`; while it is not empty only `choose` is accepted. For hunters, index 0 is fight (Body), 1 is hide (Mind), 2 is face them down (Soul). For an event, the index is the position of the choice in the data file, from 0.
- Endings: `ending_demesne`, `ending_time`, `ending_destroyed`, `ending_sleep`.
- A strategy may name actions, but no province names, so that it still works when provinces are added.

## Scope
hub/specs/simulation.md only.

## Done when
- The file exists, and it is the only file changed.
- Each strategy's rules always give exactly one legal move, including when the lord has 0 Blood, when nothing can be paid for, and when an event or the hunters are waiting.
- The limits checked after every step are listed with their numbers, matching hub/decisions.md: attributes, Blood, Tether, Grip, Suspicion, Iron, Food, people and fortification.
- It gives the exact form of the printed result.
- It states that the same seeds give the same printed result on every run, and how that is tested.
- The results table exists with its cells marked PENDING.
- Nothing contradicts hub/decisions.md, and every choice the analyst made is under Open questions.
