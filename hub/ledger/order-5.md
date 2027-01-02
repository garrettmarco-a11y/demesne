# Order 5: Spec: Suspicion, hunters and wounds

- Type: spec
- Maker: analyst-1

- Type: spec
- Writes: hub/specs/suspicion-and-hunters.md

## Goal
A builder can write Suspicion, the hunters, wounds, and the actions Fortify and Give bounty from this spec.

Read first: hub/decisions.md (Actions, Suspicion and hunters, The end of a waking moon).

Cover:
- Suspicion from 0 to 10 in each province, and what happens when a change would pass a limit.
- Fading by 1 everywhere every third moon of the calendar, awake or asleep.
- Rumour in each held province at the end of a waking moon, and the order in which provinces roll.
- When hunters come, and which province sends them when several are at 10. "Province list" means the order of the data file.
- The player's three answers (Body, Mind, Soul), the chance of each with its parts, and the result of winning and losing.
- Being Wounded: its effect on the chance, and that a second wound from any cause destroys the lord.
- One shared rule for resolving hunters that the sleeping case can also use. `stillness.md` owns the sleeping chance and what happens to the sleep.
- Fortify: cost, effect, and its maximum of 3.
- Give bounty: cost, effect, and where it is allowed.
- What the player is shown when hunters come, and what the log says for each outcome.

## Shared words and boundaries
Nine specs are being written side by side and you cannot read the others. Use these names exactly. For a rule another spec owns, name that spec and do not restate the rule.
- Owners: `time-and-moon.md` (engine, calendar, order of a moon, endings); `lord-and-actions.md` (attributes, Blood, Tether, hunt, study, meditate, wait, how chances are shown); `provinces.md` (held, Grip, bind, income, growth); `suspicion-and-hunters.md` (Suspicion, rumour, fading, fortify, bounty, hunters, wounds); `stillness.md` (sleep); `events.md` (events and their data); `map.md` (province data, picking, drawing); `play-screen.md` (interface, names, font); `simulation.md` (the 500-game test).
- Code: `scripts/sim/balance.gd`, `engine.gd`, `lord.gd`, `map.gd`, `events.gd`, with class names `SimBalance`, `SimEngine`, `SimLord`, `SimMap`, `SimEvents` (`Engine` is already taken by Godot). Interface code is in `scripts/ui/`.
- Data: `assets/data/provinces.json`, `assets/data/events.json` (events and ending texts), `assets/data/names.json` (display names), `assets/map/regions.png`.
- State: lord `body`, `mind`, `soul`, `blood`, `tether`, `wounded`, `starving_moons`; game `iron`, `food`, `fortification`, `months_passed`, `waking_moons_ended`, `actions_left`; province `id`, `people`, `grip`, `suspicion`. Held is worked out from Grip, not stored.
- Actions: `hunt_gentle`, `hunt_kill`, `study`, `meditate`, `bind_fear`, `bind_bargain`, `bind_awe`, `fortify`, `bounty`, `stillness`, `wait`.
- Engine calls: `new_game(rng, lord_name)`, `options()` (every action with its availability, reason and chance), `act(action_id, args)`, `choose(index)`. `pending` is `""`, `"event"` or `"hunters"`; while it is not empty only `choose` is accepted. For hunters, index 0 is fight (Body), 1 is hide (Mind), 2 is face them down (Soul).
- Each option reports: available or not, the reason when not, the final chance, and the parts that add up to it.
- Rolls: one `rng.randi_range(1, 100)` per roll, success if it is equal to or below the chance, and no draw when nothing is uncertain. The limits of 5 and 95 apply to rolls the lord makes (actions, hunters, event checks), not to background chances (rumour, discovery, Tether loss). List this reading under Open questions if your spec uses it.
- Every change to a number adds a log entry saying what changed, by how much and why.
- Rules code holds no province names and no event text. The home province is the one with `home: true` in the data.

## Scope
hub/specs/suspicion-and-hunters.md only.

## Done when
- The file exists, and it is the only file changed.
- Its worked examples include a chance against hunters of 55 for the starting lord, 45 if Wounded, and 75 with fortification 2 and no wound.
- Its worked examples give the rumour chance as 0, 15, 30, 45 and 60 for one to five held provinces.
- It covers these cases: two provinces at 10 in the same moon; a province that reaches 10 and then fades to 9 in the same moon end, before the hunters step; hunters sent by a province that is not held; losing to hunters with 1 Blood left.
- It lists every reason Fortify and Give bounty can be unavailable, with the text the player sees.
- It names every number that belongs in `balance.gd`.
- Every rule has a headless test described, including how the test fixes the outcome.
- Nothing contradicts hub/decisions.md, and every choice the analyst made is under Open questions.
