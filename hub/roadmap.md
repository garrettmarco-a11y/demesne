# Roadmap

The planner works on the earliest stage that is not finished, and only that one.
A stage is finished when every acceptance line is covered by a merged order in
`hub/ledger/`. The owner opens each stage by writing it here.

## Stage 1: Thirty-six moons (current)

**Goal:** Take a ready-made lord from one province to six before 36 waking moons
run out. This proves that feeding, ruling and sleeping pull against each other,
before servants, rivals or history are built on top. One run should take about
15 to 25 minutes.

Order of work:

1. Specs first: time and the end of a moon; the lord, hunting, study and meditation; provinces, binding and income; Suspicion and hunters; Nemișcarea; events and their data format; the map; the play screen.
2. The rules, with no interface, covered by headless tests.
3. The data: provinces from `hub/reference/map/provinces.json`, events from `hub/reference/stage-1-events.md`.
4. The interface that shows them.
5. Remove the placeholder `Counter` script, its test and the placeholder scene.

The ready-made lord: Body 5, Mind 5, Soul 5, Blood 2, Tether 7, not wounded.
0 Iron, 0 Food, no fortification. Severin is held with 9 Grip. Every province
has 100 people and no Suspicion; the other five have no Grip. The date is June
986. The player types a name.

All rules and numbers are in `hub/decisions.md`.

Acceptance (each line is something a test or a person can check):

- With a fixed seed and the same choices, two runs end in the same state.
- Each waking moon has three actions. When they are spent the moon ends in the order written in `hub/decisions.md`.
- Hunt, Study, Meditate, Bind, Fortify, Give bounty, Enter Nemișcarea and Wait change the state as written, and one that cannot be used is shown as unavailable with the reason.
- A lord with no Blood cannot feed gently.
- Every chance is computed as written and shown to the player with its parts before they choose.
- Blood, Tether, attributes, Grip, Suspicion, Iron, Food and people never leave their limits.
- Bind is possible only in a province that is held or borders a held one. Severin is never lost.
- Nemișcarea lasts as long as the table says, passes each moon by the sleeping rules, can be cut short by discovery, and heals a wound only if it is not.
- The third moon in a row that ends without Blood forces Nemișcarea.
- Hunters come when a province reaches 10 Suspicion. A defeat wounds; a wound while wounded ends the game.
- Each event happens at most once per game, only when its condition is met, and stops play until the player chooses.
- Every choice of every event can be resolved in a headless test.
- The rules contain no event text and no province names: adding an event or a province means adding only data.
- Clicking anywhere inside a province on the map selects that province, checked against `regions.png`.
- All four endings can be reached in a headless test.
- A headless test plays 500 full games for each of three simple strategies (gentle, cruel, and random) without an error, and prints how often each takes all six provinces.
- The game launches to a screen where the owner can name the lord, play a whole game on the map, and read in the log why each number changed.
- Every letter in the province names and in Nemișcarea shows correctly in the game's font, including ș and ț with a comma below.
- When the game ends, the owner sees which ending it was, the date, the provinces held and a short account of the reign, and can start over.

Out of scope for this stage: the other eighteen regions, creating a lord,
servants, rivals, powers, dated history beyond the one event of August 986,
saving, sound, and final art.

## Later stages

- Stage 2: Those who serve (servants who act while you sleep, creating a lord, save and load)
- Stage 3: All of Walachia (the other regions, the drawn map without baked-in labels)
- Stage 4: The centuries (dated history, provinces that change while you sleep)
- Stage 5: These were mine (rivals)
- Stage 6: Old blood (powers that come with age)
- Stage 7: The long ending (what a thousand years was for)
