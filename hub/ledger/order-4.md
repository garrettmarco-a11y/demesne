# Order 4: Spec: provinces, binding, income and growth

- Type: spec
- Maker: analyst-1

- Type: spec
- Writes: hub/specs/provinces.md

## Goal
A builder can write the province rules from this spec: what is held, how binding works, and what provinces pay and how they grow.

Read first: hub/decisions.md (Actions, Provinces) and hub/reference/map-notes.md.

Cover:
- The Grip needed to hold a province, 3 + 2 × defence, the maximum of 3 above that, and the minimum of 0. Severin never falls below 9 and is never lost.
- A province can stop being held when Grip falls. Say what changes at that moment.
- Which provinces can be acted on: held, or bordering a held one, using only neighbours that are in Stage 1.
- The three ways to bind: chance, costs, success and failure, including the changes to fear and bargain at Tether 3 or lower. The player chooses whether a bargain costs 2 Iron or 2 Food. Costs are paid either way.
- Income at the end of a waking moon, including the extra for people and how trade goods split into Iron and Food.
- Yearly growth of 5%, rounded down.
- The smallest number of people a province can have, and what that does to income and growth.
- What the log says for each outcome.

## Shared words and boundaries
Nine specs are being written side by side and you cannot read the others. Use these names exactly. For a rule another spec owns, name that spec and do not restate the rule.
- Owners: `time-and-moon.md` (engine, calendar, order of a moon, endings); `lord-and-actions.md` (attributes, Blood, Tether, hunt, study, meditate, wait, how chances are shown); `provinces.md` (held, Grip, bind, income, growth); `suspicion-and-hunters.md` (Suspicion, rumour, fading, fortify, bounty, hunters, wounds); `stillness.md` (sleep); `events.md` (events and their data); `map.md` (province data, picking, drawing); `play-screen.md` (interface, names, font); `simulation.md` (the 500-game test).
- Code: `scripts/sim/balance.gd`, `engine.gd`, `lord.gd`, `map.gd`, `events.gd`, with class names `SimBalance`, `SimEngine`, `SimLord`, `SimMap`, `SimEvents` (`Engine` is already taken by Godot). Interface code is in `scripts/ui/`.
- Data: `assets/data/provinces.json`, `assets/data/events.json` (events and ending texts), `assets/data/names.json` (display names), `assets/map/regions.png`.
- State: lord `body`, `mind`, `soul`, `blood`, `tether`, `wounded`, `starving_moons`; game `iron`, `food`, `fortification`, `months_passed`, `waking_moons_ended`, `actions_left`; province `id`, `people`, `grip`, `suspicion`. Held is worked out from Grip, not stored.
- Actions: `hunt_gentle`, `hunt_kill`, `study`, `meditate`, `bind_fear`, `bind_bargain`, `bind_awe`, `fortify`, `bounty`, `stillness`, `wait`.
- Engine calls: `new_game(rng, lord_name)`, `options()` (every action with its availability, reason and chance), `act(action_id, args)`, `choose(index)`. `pending` is `""`, `"event"` or `"hunters"`; while it is not empty only `choose` is accepted.
- Each option reports: available or not, the reason when not, the final chance, and the parts that add up to it.
- Rolls: one `rng.randi_range(1, 100)` per roll, success if it is equal to or below the chance, and no draw when nothing is uncertain. The limits of 5 and 95 apply to rolls the lord makes (actions, hunters, event checks), not to background chances (rumour, discovery, Tether loss). List this reading under Open questions if your spec uses it.
- Every change to a number adds a log entry saying what changed, by how much and why.
- Rules code holds no province names and no event text. The home province is the one with `home: true` in the data.

## Scope
hub/specs/provinces.md only.

## Done when
- The file exists, and it is the only file changed.
- A table gives all six provinces with resource, yield, defence, Grip needed, maximum Grip and Stage 1 neighbours, matching hub/reference/map/provinces.json. Grip needed is Severin 9, Gorj 9, Mehedinți 7, Dolj 5, Olt 5, Oltenia Plains 3.
- Its worked examples include the starting lord's binding chances, Mehedinți 35 and Gorj 30, and at Tether 3 in Mehedinți, fear 45 and bargain 25.
- Its worked examples include Mehedinți with 150 people paying 2 Iron and 1 Food, and 100 people growing to 105, 110 and 115 over three years.
- It lists every reason each way of binding can be unavailable, with the text the player sees, including a province already at maximum Grip and awe with no Blood.
- It covers the loss of a province that was the only link to another held province.
- It names every number that belongs in `balance.gd`.
- Every rule has a headless test described, including how the test fixes the outcome.
- Nothing contradicts hub/decisions.md, and every choice the analyst made is under Open questions.
