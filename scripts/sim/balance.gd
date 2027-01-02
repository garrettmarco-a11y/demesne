class_name SimBalance
extends RefCounted
## Every balance number of the game, in one place to tune. Constants only.
## Chances are percentages. Yields, defences and event amounts are data, not here.

# --- Time ---
const START_YEAR: int = 986
const START_MONTH: int = 6
const ACTIONS_PER_MOON: int = 3
## Stage 1 ends after this many moons awake. Moons asleep do not count.
const WAKING_MOONS_LIMIT: int = 36

# --- Rolls: 1 to ROLL_MAX, a success at or below the chance ---
const ROLL_MAX: int = 100
## Limits of every chance the lord rolls against, whatever the action.
const CHANCE_MIN: int = 5
const CHANCE_MAX: int = 95

# --- The lord: Body, Mind and Soul, Blood, Tether ---
const ATTRIBUTE_START: int = 5
const ATTRIBUTE_MIN: int = 0
const ATTRIBUTE_MAX: int = 10
const BLOOD_START: int = 2
const BLOOD_MIN: int = 0
const BLOOD_MAX: int = 5
## Lowest Blood that counts as Hungry; below it the lord is Starving.
const BLOOD_HUNGRY_FROM: int = 1
## Lowest Blood that counts as Satiated.
const BLOOD_SATIATED_FROM: int = 3
const TETHER_START: int = 7
const TETHER_MIN: int = 0
const TETHER_MAX: int = 10

# --- Stores and the hall at the start ---
const IRON_START: int = 0
const FOOD_START: int = 0
const FORTIFICATION_START: int = 0

# --- Hunting: chance = base + per Body ---
const HUNT_BASE: int = 40
const HUNT_PER_BODY: int = 5
const HUNT_GENTLE_BLOOD: int = 1
const HUNT_KILL_BLOOD: int = 3
const HUNT_KILL_SUSPICION: int = 2
## People lost to a hunt to the death.
const HUNT_KILL_PEOPLE: int = 1
const HUNT_FAIL_SUSPICION: int = 1
const KILL_TETHER_LOSS: int = 1
## Above this Tether a kill always costs Tether; at or below it, only by chance.
const KILL_TETHER_ALWAYS_ABOVE: int = 4
const KILL_TETHER_LOW_CHANCE: int = 25

# --- Study: chance = base + per Mind, at most the cap ---
const STUDY_BASE: int = 40
const STUDY_PER_MIND: int = 4
const STUDY_CAP: int = 70
const STUDY_GAIN: int = 1

# --- Meditation: chance = base + per Soul, at most the cap ---
const MEDITATE_BASE: int = 50
const MEDITATE_PER_SOUL: int = 5
const MEDITATE_CAP: int = 80
const MEDITATE_GAIN: int = 1
## Meditation is possible only below this Tether. Events can go higher.
const MEDITATE_TETHER_LIMIT: int = 7

# --- Hunger at the end of a waking moon ---
const MOON_BLOOD_LOSS: int = 1
## Chance to lose Tether when a waking moon ends at 0 Blood.
const STARVING_TETHER_CHANCE: int = 10
const STARVING_TETHER_LOSS: int = 1

# --- Grip: a province is held at base + per defence ---
const GRIP_NEEDED_BASE: int = 3
const GRIP_NEEDED_PER_DEFENCE: int = 2
## How far Grip can go above what is needed to hold.
const GRIP_ABOVE_NEEDED_MAX: int = 3
## Lowest Grip anywhere but at home, which never falls below what it needs.
const GRIP_MIN: int = 0

# --- Binding: chance = base + per attribute - per defence ---
const BIND_CHANCE_BASE: int = 20
const BIND_CHANCE_PER_ATTRIBUTE: int = 5
## Subtracted.
const BIND_CHANCE_PER_DEFENCE: int = 5
## At this Tether or lower, the next two are added to the chance.
const BIND_LOW_TETHER: int = 3
const BIND_LOW_TETHER_FEAR: int = 10
const BIND_LOW_TETHER_BARGAIN: int = -10
const BIND_FEAR_GRIP: int = 2
## Gained whether or not the binding works.
const BIND_FEAR_SUSPICION: int = 2
const BIND_BARGAIN_GRIP: int = 1
## Of Iron or of Food, the player's choice.
const BIND_BARGAIN_COST: int = 2
const BIND_AWE_GRIP: int = 2
const BIND_AWE_BLOOD_COST: int = 1
const BIND_AWE_FAIL_SUSPICION: int = 1

# --- Income ---
## People above this number bring extra income.
const INCOME_PEOPLE_FREE: int = 100
## Each full step of this many people brings INCOME_PER_STEP more.
const INCOME_PEOPLE_STEP: int = 50
const INCOME_PER_STEP: int = 1

# --- People and growth ---
const PEOPLE_START: int = 100
const PEOPLE_MIN: int = 1
const PEOPLE_MAX: int = 1000000000
const GROWTH_PERCENT: int = 5
## Calendar months between two growths.
const GROWTH_MONTHS: int = 12

# --- Suspicion ---
const SUSPICION_MIN: int = 0
const SUSPICION_MAX: int = 10
## Suspicion fades on every third moon of the calendar, awake or asleep.
const FADE_EVERY_MOONS: int = 3
const FADE_AMOUNT: int = 1
## For each held province beyond the free ones.
const RUMOUR_CHANCE_PER_PROVINCE: int = 15
const RUMOUR_FREE_PROVINCES: int = 1
const RUMOUR_GAIN: int = 1

# --- Hunters: chance = base + per attribute + per fortification - penalty ---
## Suspicion that brings them.
const HUNTERS_COME_AT: int = 10
const HUNTERS_BASE: int = 30
const HUNTERS_PER_ATTRIBUTE: int = 5
const HUNTERS_PER_FORTIFICATION: int = 10
## Subtracted when the lord is Wounded.
const HUNTERS_WOUNDED_PENALTY: int = 10
## What Suspicion falls to in the province that sent them, win or lose.
const HUNTERS_SUSPICION_AFTER: int = 5
## Lost when the hunters win.
const HUNTERS_BLOOD_LOSS: int = 2

# --- Fortifying the hall, and bounty ---
const FORTIFY_IRON_COST: int = 6
const FORTIFY_GAIN: int = 1
const FORTIFICATION_MAX: int = 3
const BOUNTY_FOOD_COST: int = 3
const BOUNTY_SUSPICION_LOSS: int = 3

# --- The stillness (the long sleep) ---
## Length in moons. The index is Tether, 0 to 10.
const STILLNESS_LENGTHS: Array[int] = [12000, 600, 60, 12, 6, 3, 1, 1, 1, 1, 1]
## Waking moons in a row ending at 0 Blood that force a sleep.
const STILLNESS_STARVING_LIMIT: int = 3
## Moons of a sleep between two losses of Grip.
const STILLNESS_GRIP_EVERY: int = 24
const STILLNESS_GRIP_LOSS: int = 1
## Moons of a sleep between two losses of Blood.
const STILLNESS_BLOOD_EVERY: int = 7
const STILLNESS_BLOOD_LOSS: int = 1
## Chance of discovery each moon, for each point of Suspicion at home.
const STILLNESS_FOUND_PER_SUSPICION: int = 1
## Chance to survive discovery = base + per fortification.
const STILLNESS_DEFENCE_BASE: int = 40
const STILLNESS_DEFENCE_PER_FORTIFICATION: int = 10
const WAKING_BLOOD_LOSS: int = 1

# --- Event checks: chance = base + per attribute + the event's modifier ---
const EVENT_CHECK_BASE: int = 40
const EVENT_CHECK_PER_ATTRIBUTE: int = 5
