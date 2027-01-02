# Order 9: Spec: the play screen, names and font

- Type: spec
- Maker: analyst-1

- Type: spec
- Writes: hub/specs/play-screen.md

## Goal
A builder can write the whole interface of Stage 1 from this spec: naming the lord, playing on the map, answering events and hunters, sleeping, and the end of the game. Divide it into parts that can be built as separate orders.

Read first: hub/gdd.md (The screen, Nemișcarea), hub/roadmap.md (Stage 1 acceptance), hub/decisions.md, and hub/reference/stage-1-events.md.

Cover:
- The start: the player types a name. Say what happens with an empty or very long name.
- The layout: map in the centre, lord on the left, chosen province on the right, date, actions left, Iron and Food at the top, log at the bottom. Give the window size and what happens when it is resized.
- The left panel: attributes, Blood with its state in words, Tether, wounds, and how long the lord would sleep now.
- The right panel: the province's numbers and the actions possible there. Say where the actions that need no province go.
- Every action shows its chance and the parts that make it up before the player chooses. An action that cannot be used stays visible with its reason.
- Hovering over and choosing a province, and choosing the attribute for Study and the payment for a bargain.
- The event window and the hunters window. Both stop all other input, and both show the chance of each choice.
- Sleep: the moons are seen going by, at a speed that keeps a sleep of 600 moons short, and then a summary of what changed.
- The log: newest entries visible, older ones reachable, and each number's change explained in plain words.
- The end: which ending, its text, the date, the provinces held, a short account of the reign, and a way to start over.
- Names: everything shown comes from data. `assets/data/names.json` holds Tether, Nemișcarea, Ataraxia and the other fixed terms. Nemișcarea has "the Stillness" beside it the first time and in every tooltip.
- The font: it must show ă, â, î, ș and ț, the last two with a comma below (U+0219 and U+021B, with capitals U+0218 and U+021A), not a cedilla. Prefer Godot's built-in font if a test shows that it has these letters, because that adds no file. Otherwise say which freely licensed font is needed, and under Open questions that the file must be supplied.
- The interface calls the rules and shows the result. It works out no rule, chance or reason itself.
- Controls have fixed node names, so that a headless test can find and press them.

## Shared words and boundaries
Nine specs are being written side by side and you cannot read the others. Use these names exactly. For a rule another spec owns, name that spec and do not restate the rule.
- Owners: `time-and-moon.md` (engine, calendar, order of a moon, endings); `lord-and-actions.md` (attributes, Blood, Tether, hunt, study, meditate, wait, how chances are shown); `provinces.md` (held, Grip, bind, income, growth); `suspicion-and-hunters.md` (Suspicion, rumour, fading, fortify, bounty, hunters, wounds); `stillness.md` (sleep); `events.md` (events and their data); `map.md` (province data, picking, drawing); `play-screen.md` (interface, names, font); `simulation.md` (the 500-game test).
- Code: rules are in `scripts/sim/` with class names `SimBalance`, `SimEngine`, `SimLord`, `SimMap`, `SimEvents`. Interface code is in `scripts/ui/`, scenes in `scenes/`.
- Data: `assets/data/provinces.json`, `assets/data/events.json` (events and ending texts), `assets/data/names.json` (display names), `assets/map/regions.png`.
- State: lord `body`, `mind`, `soul`, `blood`, `tether`, `wounded`, `starving_moons`; game `iron`, `food`, `fortification`, `months_passed`, `waking_moons_ended`, `actions_left`; province `id`, `people`, `grip`, `suspicion`.
- Actions: `hunt_gentle`, `hunt_kill`, `study`, `meditate`, `bind_fear`, `bind_bargain`, `bind_awe`, `fortify`, `bounty`, `stillness`, `wait`.
- Engine calls: `new_game(rng, lord_name)`, `options()` (every action with its availability, reason, chance and the parts of the chance), `act(action_id, args)`, `choose(index)`. `pending` is `""`, `"event"` or `"hunters"`; while it is not empty only `choose` is accepted.
- Endings: `ending_demesne`, `ending_time`, `ending_destroyed`, `ending_sleep`.
- The map view reports the hovered and the selected province by id. `map.md` owns how the map itself looks.
- The rules give log entries saying what changed, by how much and why. The screen only shows them.

## Scope
hub/specs/play-screen.md only.

## Done when
- The file exists, and it is the only file changed.
- It has a layout sketch and a table of every control: node name, what it shows, where the value comes from, and what pressing it does.
- All eleven action ids have a place on the screen.
- It is divided into at least two parts that can be built one after the other, each with its own checks.
- It describes a headless test that starts a game from the first screen, plays it to an ending through the controls, and starts over.
- It describes a test that every character in the province names, `names.json` and the event texts exists in the font used, without relying on fonts installed on the computer.
- It covers these cases: an event that comes right after an event; hunters during the end of a moon; an ending while a window is open; the last action of a moon.
- No rule or number from another spec is redefined.
- Nothing contradicts hub/decisions.md, and every choice the analyst made is under Open questions.
