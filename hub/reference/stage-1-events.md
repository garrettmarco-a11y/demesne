# Stage 1 events

Written by Claude and approved by Garrett, 2026-12-30. Garrett can rewrite any text freely;
the names in `code style` are ids and should stay the same. The effects are the
ones used in the simulation mentioned in `hub/decisions.md`.

These are the "Capital E" events of the original design document: each has a
condition, is checked after every action and at the end of every moon, and
happens once per game. If several are due, they happen in the order below.

- A choice with no check always works, and its effect is under Success.
- An event check succeeds on 40, plus 5 for each point of the attribute, plus the modifier shown.
- "Your weakest province" is the held province, other than Severin, with the least Grip above what it needs. If there is none, nothing happens.
- "That province" is the one where the event's cause took place.
- All values stay within the limits in `hub/decisions.md`.

## News from the South

`gates_of_trajan`, at the end of August 986, if you are awake

> A pedlar says the Bulgarians have broken the Emperor's army in a mountain pass. Armed men are walking home by every road.

| Choice | Check | Costs | Success | Failure |
|---|---|---|---|---|
| Take in the deserters | Mind | 2 Food | +4 Iron | +2 Suspicion in Severin |
| Feed on the stragglers | none | nothing | +2 Blood, -1 Tether |  |
| Bar the gate | none | nothing | nothing |  |

## The First One

`first_death`, after you first feed to the death

> They weigh less than you expected. Someone will come looking by morning.

| Choice | Check | Costs | Success | Failure |
|---|---|---|---|---|
| Bury them with the proper words | Soul | nothing | +1 Tether | +1 Suspicion in that province |
| Leave them for the wolves | Mind +10 | nothing | -1 Suspicion in that province | +1 Suspicion in that province |
| Leave them where they will be found | none | nothing | +1 Grip in that province, +2 Suspicion in that province |  |

## A Second Hearth

`second_province`, when you first hold two provinces

> The headmen come together, which they have never done, to ask what you will want from them.

| Choice | Check | Costs | Success | Failure |
|---|---|---|---|---|
| Ask for iron | none | nothing | +4 Iron |  |
| Ask for grain | none | nothing | +4 Food |  |
| Ask for nothing | none | nothing | -1 Suspicion in every held province |  |

## The Priest at the Door

`the_priest`, when any province first reaches 5 Suspicion

> A priest has walked up from the valley alone. He asks whether you were baptised, and when.

| Choice | Check | Costs | Success | Failure |
|---|---|---|---|---|
| Answer him truthfully | Soul -10 | nothing | -3 Suspicion where it is highest, +1 Tether | +2 Suspicion where it is highest |
| Give to his church | none | 3 Food | -2 Suspicion where it is highest |  |
| See that he does not walk down again | none | nothing | +2 Blood, -1 Tether, +1 Suspicion where it is highest |  |

## The Steward Asks

`the_steward`, when you first have 10 Iron

> Your steward has grown old in your service. You had not noticed until tonight.

| Choice | Check | Costs | Success | Failure |
|---|---|---|---|---|
| Let them rest, with land | none | 3 Iron | +1 Tether |  |
| Keep them working | none | nothing | +2 Iron |  |
| Give them a little of your blood | none | 1 Blood | +1 Mind |  |

## No One You Know

`mirror_night`, when your Tether first falls to 4 or lower

> You try to recall your mother's face and find you have been picturing a stranger.

| Choice | Check | Costs | Success | Failure |
|---|---|---|---|---|
| Sit with it until dawn is close | Soul | nothing | +1 Tether | nothing |
| Let her go | none | nothing | +1 Body, -1 Tether |  |
| Have someone paint her as you describe | none | 3 Iron | +1 Tether |  |

## What Hunger Says

`the_starving`, when you first end a moon Starving

> The whole house can hear you walking.

| Choice | Check | Costs | Success | Failure |
|---|---|---|---|---|
| Drink from the livestock | none | 2 Food | +1 Blood |  |
| Drink from a servant who offers | Mind | nothing | +2 Blood | +2 Blood, -1 Tether |
| Endure | Soul | nothing | +1 Soul | -1 Tether |

## Riders from the East

`pecheneg_riders`, when you first hold three provinces

> Pecheneg horsemen are camped on your border. They want tribute, or a reason to leave.

| Choice | Check | Costs | Success | Failure |
|---|---|---|---|---|
| Pay them | none | 5 Iron | nothing |  |
| Walk into their camp at night | Body | nothing | +3 Blood, -1 Suspicion in every held province | you are Wounded |
| Let them take what they want | none | nothing | -1 Grip in your weakest province, -15 people in your weakest province |  |

## A Change of Voices

`waking_strange`, when you first wake from a sleep of a year or more

> The people below still say your name, but they say it wrong.

| Choice | Check | Costs | Success | Failure |
|---|---|---|---|---|
| Learn how they speak now | none | nothing | +1 Mind |  |
| Correct them | Body +10 | nothing | +1 Grip in every held province | +1 Suspicion in every held province |
| Listen a while before you go down | none | nothing | -2 Suspicion in every held province |  |

## A Letter Without a Seal

`the_rival`, when you first hold four provinces

> It is addressed to you by the name you had when you were alive. It says only: these were mine.

| Choice | Check | Costs | Success | Failure |
|---|---|---|---|---|
| Burn it | none | nothing | nothing |  |
| Answer it | Mind -10 | nothing | +5 Iron, +5 Food | -2 Grip in your weakest province |
| Hang it where visitors will see | Soul | nothing | +1 Grip in every held province | +1 Suspicion in every held province |

## Endings

- **All six provinces** `ending_demesne`: "From the mountains to the river, every hearth is lit by your leave. You are not finished. You have only stopped being hungry."
- **Time runs out** `ending_time`: "Thirty-six moons. You know the names of their children now, and which of them will be buried by the time you learn the next."
- **Destroyed** `ending_destroyed`: "They were afraid of you, and they came anyway. You had forgotten people could do that."
- **Ataraxia** `ending_sleep`, the thousand-year sleep: "You close your eyes in the year {year}. When you open them there is a road through your hall, and lights on it that are not fire." `{year}` is the year you fell asleep.
