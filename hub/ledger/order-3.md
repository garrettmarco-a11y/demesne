# Order 3: Spec: the lord, hunting, study and meditation

- Type: spec
- Maker: analyst-1

- Type: spec
- Writes: hub/specs/lord-and-actions.md

## Goal
A builder can write the lord's numbers and the actions Hunt, Study, Meditate and Wait from this spec, along with the common way every action reports its chance and availability.

Read first: hub/decisions.md (The lord, Actions) and hub/reference/prototype-notes.md.

Cover:
- Limits and starting values of Body, Mind, Soul, Blood and Tether, and the three names for Blood. Say what happens when a change would pass a limit.
- Hunting gently and to the death: where it is allowed, chance, success and failure. Include the lord with 0 Blood, who cannot hunt gently.
- The Tether cost of killing: always 1 while Tether is above 4, and a quarter of the time at 4 or below. Say how that roll is made and in what order it comes.
- Study, including its cap of 70 and an attribute already at 10.
- Meditate, including its cap of 80 and why it is unavailable at Tether 7 or more.
- Wait.
- The Blood part of the end of a moon: losing 1, counting starving moons, the 10% chance of losing Tether, and resetting the count.
- The general form of an action option: available or not, the reason in plain words when not, the final chance, and the list of parts that add up to it, including any cap or limit applied. The other specs use this form for their own actions.
- What the log says for each outcome.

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
hub/specs/lord-and-actions.md only.

## Done when
- The file exists, and it is the only file changed.
- Its worked examples include the starting lord's chances: Hunt 65, Study 60, and Meditate 75 once Tether is below 7. They also show Study stopping at 70 and Meditate at 80.
- It lists every reason each of its actions can be unavailable, with the text the player sees.
- It covers these cases: a kill at Tether 4; a kill at Tether 1; hunting at 5 Blood; hunting in a province with no people left.
- It gives the order of random draws inside one hunt.
- It names every number that belongs in `balance.gd`.
- Every rule has a headless test described, including how the test fixes the outcome.
- Nothing contradicts hub/decisions.md, and every choice the analyst made is under Open questions.
