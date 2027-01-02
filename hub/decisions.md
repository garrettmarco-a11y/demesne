# Decisions and open questions

The owner's word on anything a spec could get wrong. This file overrides every
spec. Add a dated line whenever you settle something.

## Working decisions

- **Engine:** Godot 4.8, GDScript. The design document's Pygame plan is replaced by the pipeline's engine; its structure is kept.
- **Development style:** a small complete playable loop first, then systems added in stages.
- **Rules and interface are separate.** Rules live in `scripts/sim/` as `RefCounted` classes and never need a scene. Interface code in `scripts/ui/` calls the rules and shows the result; it does not implement rules. The document's four managers become rules classes: engine, lord, map, events.
- **Randomness is injected.** One `RandomNumberGenerator` is passed into the rules, so a test can fix the seed.
- **Balance numbers live in one script** (`scripts/sim/balance.gd`) as named constants, so the owner can tune them after playing.
- **Display names and internal ids are distinct.** The words Tether, Nemișcarea, Ataraxia and the province names come from one place, so they can be renamed in minutes. In code the first two are `tether` and `stillness`.
- **Events and provinces are data,** in JSON, as the design document asks. Saves will be JSON too.
- **The map is picked by colour.** The design document left open whether to use a colour-keyed image or polygons; the original map files settle it, because they are a colour-keyed pair. The game looks up the clicked pixel in `regions.png`. Use that cleaned file and not the original logic image, whose edges are blended into thousands of in-between colours. Import it without compression or filtering.
- **The font must include** Romanian letters: ă, â, î, and ș and ț with a comma below.
- **Dependencies:** no addons without a concrete need.

## Decisions for this game

Where each rule comes from: **[owner]** said by Garrett, **[draft]** Garrett's
Demesne design document or map, **[prototype]** the *Blood Suckers* code,
**[proposed]** suggested by Claude on 2026-12-30 to fill a gap. Garrett
approved everything marked [proposed] in this file on 2026-12-30, so the tag now
only records where a rule came from.

- 2026-12-30 [owner] Demesne and *Blood Suckers* become one game.
- [proposed] It is called *Demesne*.

The Stage 1 numbers were tried in a quick simulation of 2,000 games per
strategy, with event choices made at random. Games that ended with all six
provinces: cruel with long sleeps 81%, gentle bargainer 69%, cruel without long
sleeps 42%, spends Blood freely 35%, cautious builder 2%, random 0%. Binding by
fear and nothing else was destroyed 89% of the time. Treat them as a sensible
start, not as balance. The cruel sleeper is probably too strong, and hunters
rarely trouble a player who watches Suspicion.

### Time

- 2026-12-30 [owner] A turn is one month, for now. The game calls it a moon. This is the main change made by the merge: *Blood Suckers* counts nights and Demesne counts turns of no stated length. Months let feeding stay a constant concern while centuries stay reachable.
- [prototype] The game starts in June 986.
- [draft] Three actions a moon. The prototype had two.
- [proposed] Stage 1 ends after 36 waking moons. Moons spent asleep do not count, but the calendar moves.
- [proposed] It ends at once when all six provinces are held.

### The lord

- 2026-12-30 [owner] The lord has three attributes: Body, Mind and Soul. Any of them can be split into narrower abilities later if needed; Stage 1 does not. They replace the design document's nine.
- [prototype] They start at 5. [proposed] The maximum is 10.
- [prototype] Blood has three states and starts at Hungry. [proposed] It runs from 0 to 5 so that it can also be spent: 0 is Starving, 1 and 2 Hungry, 3 to 5 Satiated.
- [prototype] Tether runs from 0 to 10 and starts at 7.
- [proposed] Iron and Food start at 0 and have no upper limit.

### Actions

Every chance is a percentage roll: roll 1 to 100 and succeed if the roll is
equal to or below the chance. Chances are never below 5 or above 95.

| Action | Chance | Effect |
|---|---|---|
| Hunt gently, in a held or bordering province | 40 + 5 × Body [proposed] | Success: +1 Blood. Failure: +1 Suspicion there |
| Hunt to the death, same places | the same | Success: +3 Blood, +2 Suspicion there, 1 person fewer, and Tether falls (below). Failure: +1 Suspicion there |
| Study one attribute | 40 + 4 × Mind, at most 70 [prototype] | Success: +1 to that attribute |
| Meditate, if Tether is below 7 | 50 + 5 × Soul, at most 80 [prototype] | Success: +1 Tether |
| Bind by fear | binding chance with Body [proposed] | +2 Suspicion there either way. Success: +2 Grip |
| Bind by bargain | binding chance with Mind [proposed] | Costs 2 Iron or 2 Food, the player's choice. Success: +1 Grip |
| Bind by awe | binding chance with Soul [proposed] | Costs 1 Blood. Success: +2 Grip. Failure: +1 Suspicion there |
| Fortify the hall | always works [proposed] | Costs 6 Iron. +1 fortification, at most 3 |
| Give bounty to a held or bordering province | always works [proposed] | Costs 3 Food. 3 less Suspicion there |
| Enter Nemișcarea | always works [prototype] | See Nemișcarea. Ends the moon at once |
| Wait | always works | Nothing. The prototype's Rest cost Blood and gave nothing |

- [proposed] Binding chance = 20 + 5 × attribute − 5 × the province's defence. With Tether 3 or lower, fear gets +10 and bargain −10. Costs are paid whether or not it works.
- [proposed] A lord with 0 Blood always hunts to the death. In the prototype any very good hunt killed by accident; here the player chooses, until hunger chooses for them.
- [prototype] Killing costs 1 Tether while Tether is above 4. [proposed] At 4 or below it costs 1 only a quarter of the time. The prototype stopped charging there, so long sleeps were almost never reached.
- [prototype] Meditation cannot raise Tether above 7. [proposed] Events can.

### Provinces

- [draft] The map, its names, borders, resources, yields and defences are from the original Walachia images. The full table is in `hub/reference/map-notes.md`.
- [proposed] Stage 1 uses Severin, Gorj, Mehedinți, Oltenia Plains, Dolj and Olt. Severin is home and holds the hall.
- [proposed] The shield number is the province's defence. A province is held when Grip reaches 3 + 2 × defence: Severin 9, Gorj 9, Mehedinți 7, Dolj 5, Olt 5, Oltenia Plains 3. Grip can go 3 above that. Severin's never falls below 9.
- [draft] Resources are Iron and Food. [proposed] Mehedinți's icon is a third kind, read here as trade goods; they arrive as half Iron and half Food, the odd one as Iron.
- [proposed] At the end of each waking moon a held province pays its yield, plus 1 for every full 50 people above 100.
- [draft] Each province starts with 100 people and grows by 5%. [proposed] It grows once a year, rounded down, because 5% every month would double a village in 15 months.

### Suspicion and hunters

- [proposed] Each province has Suspicion from 0 to 10.
- [proposed] It falls by 1 everywhere every third moon of the calendar, awake or asleep.
- [proposed] Rumour: at the end of each waking moon, each held province has a 15% chance, for every held province beyond the first, to gain 1.
- 2027-01-01 [owner] Hunters are judged on Suspicion before it fades. In the order first written, fading came first, so hunters could never come at the end of every third moon.
- [proposed] When a waking moon ends with any province at 10, hunters come to the hall. Only the highest sends them; if several are equal, the first in the province list. The player picks an attribute: fight (Body), hide (Mind) or face them down (Soul). Chance = 30 + 5 × attribute + 10 × fortification, less 10 if Wounded.
- [proposed] Win or lose, that province falls to 5. A loss also costs 2 Blood and leaves the lord Wounded.
- [proposed] Being Wounded again while Wounded, from any cause, destroys the lord.

### Nemișcarea, the Stillness

- [prototype] Tether decides its length. The prototype's days are rounded to moons:

| Tether | 10 to 6 | 5 | 4 | 3 | 2 | 1 | 0 |
|---|---|---|---|---|---|---|---|
| Moons | 1 | 3 | 6 | 12 | 60 | 600 | 12,000 |

- [proposed] Tether 0 puts the lord to sleep at once for a thousand years, and that is an ending, called Ataraxia. The prototype's own number happens to wake them in about 1986.
- [prototype] Blood drains at a seventh of the usual rate: 1 every seventh moon of the sleep.
- [prototype] The lord can be discovered. [proposed] Each moon asleep, the chance in percent is Severin's Suspicion. Then hunters come as above, but nobody chooses: the chance is 40 + 10 × fortification. The province affected is still the one with the highest Suspicion. If the lord survives, they wake.
- [proposed] Every 24 moons of a sleep, Grip falls by 1 in every province.
- [proposed] No income and no rumour while asleep. Growth and fading go on.
- [proposed] Waking costs 1 Blood and resets the starvation count. An undisturbed sleep heals a wound. A new moon with three actions begins.
- [prototype] Starving three times in a row is the limit. [proposed] The third moon in a row that ends at 0 Blood forces Nemișcarea.

### Events

- [draft] "Capital E" events are checked after every action. [proposed] Also at the end of each moon. Each happens once per game. They are in `hub/reference/stage-1-events.md`.
- [proposed] Stage 1 has ten. An event check is 40 + 5 × attribute + the event's modifier.
- [draft] "Little e" events are the end of the moon.

### The end of a waking moon [proposed]

1. Blood falls by 1. If it is now 0, add one to the starvation count, and there is a 10% chance [prototype] of losing 1 Tether. Otherwise the count returns to 0.
2. Income.
3. Rumour.
4. The event of August 986, if this was that moon.
5. Note whether any province is at 10 Suspicion, and which one would send hunters. Then the calendar moves on one month. If the months passed since the start divide by three, Suspicion fades. If they divide by twelve, the people grow.
6. Hunters, if one was noted in step 5, even if Suspicion there has just faded to 9.
7. Other events, if due. The game ends here if an ending has been reached.
8. Forced Nemișcarea, if due.

A moon asleep is the calendar part of step 5, then the loss of Grip and Blood if due, then the roll for discovery.

### Setting and names

- [draft] The place is Walachia, spelled as on the original map. [prototype] The year is 986.
- [proposed] The mismatch is deliberate. Wallachia became a principality in the 14th century, and Ploiești is later still. The lord is telling this story from later on and uses the names they ended up with. In a later stage, provinces can carry older names at first.
- 2026-12-30 [owner] Tether replaces the prototype's Humanity: what still ties the lord to the living.
- [proposed] Nemișcarea replaces the prototype's torpor. It is Romanian for "the Stillness", which is the plain-English gloss. Garrett liked "stillness" and offered *nemișcare* and the Greek *ataraxia*.
- [proposed] Ataraxia is the name of the thousand-year ending at Tether 0. The word means freedom from being troubled.
- [proposed] The game keeps clear of names that belong to *Vampire: The Masquerade*. A ten-point Humanity track that sets how long torpor lasts is close to that game (compared from memory), which is why both words are gone, along with the design document's nine attributes. Never use its clans, disciplines or titles.

## Corrections the specs need

Written 2027-01-01, after the first specs were merged. Each needs a spec order,
merged before any code order that depends on it. The specs named are to be made to agree with these rulings.

- [proposed] **One form for options, choices and log entries:** the one in `time-and-moon.md` (R18 to R20), with ids and not finished sentences, and -1 for an action or choice without a roll. A change that a limit stops completely has no entry. `lord-and-actions.md`, `provinces.md` and `stillness.md` are brought in line. The sentences they give are kept as the text the interface shows for those ids. A note is added to the log for a province gained and for one lost.
- [proposed] **The fewest people a province can have is 1,** as `provinces.md` says. `lord-and-actions.md` and `events.md` say 0.

## Not yet decided

The planner plans nothing listed here. None of it is needed for Stage 1.

- **What the seven unnamed regions are.** The map draws them and gives no name, resource or defence. Suggestions are in `hub/reference/map-notes.md`.
- **What the lord wants.** Six provinces is a goal for a first stage, not for a thousand years.
- **Who the rival is.**
- **Is a strong Tether worth keeping high for its own sake?** At present it mainly shortens sleep, and long sleep is useful. Later stages should give a lord with a strong Tether something the cruel cannot have.
- **What happens after Ataraxia.** It could be an ending, or the start of a modern game.
- **Whether the lord can make other vampires.**
- **Platforms** beyond a Windows desktop build.
