# Game design: Demesne

Written by the owner. The planner reads this before every plan. Exact rules and
numbers are in `hub/decisions.md`, which wins over this file. The two sources
this game merges are in `hub/reference/`: the Demesne design document and the
*Blood Suckers* prototype.

## Premise

June 986. You are a vampire in a ruined hall above the Danube, and the people of
the valley already know to bar their doors. You mean to rule them, province by
province, for as long as there is a province to rule.

It is a turn-based province game about one immortal lord. The moons you are awake are spent
hunting, studying and binding people to you. The years you sleep through happen
without you, and the less human you have become, the longer you sleep.

The feeling to aim for: patience as power, and the cost of it. You wake, and the
map is still yours, and nobody on it is anyone you knew.

## Core loop

1. **Wake:** read the map, your Blood and what people suspect.
2. **Act:** spend three actions on hunting, study, prayer or your provinces.
3. **Answer:** an event interrupts when something you did has a consequence.
4. **End the moon:** you grow hungrier, the provinces pay, rumours travel.
5. **Or sleep:** Nemișcarea, the Stillness, lets suspicion fade and wounds close, while your hold loosens and the world moves on.

Three things pull against each other. **Blood** keeps you awake, and the quick
way to get it is to kill. Killing frays your **Tether** to the living, and a low Tether makes
every sleep longer. Taking it carefully is slow, and **Suspicion** grows with
every province you hold.

## Pillars

- **Nights and centuries.** The same game holds one careful evening and fifty years of sleep. Neither is a cutscene.
- **You are never safe, only quiet.** The larger the demesne, the more people talk.
- **Monstrousness works.** Cruelty is a strong way to play, and it changes you. The game does not scold.
- **The map is the memory.** What you did shows in who lives there, what they pay and what they say.

## Systems

### Time (in the first playable)

- A turn is one moon, which is one calendar month. You have three actions in it.
- Sleeping passes many moons at once and shows them going by.

### The lord (in the first playable)

- **Attributes:** Body, Mind and Soul. Each is used by its own actions. They can be split into narrower abilities later if the game needs it.
- **Blood:** Starving, Hungry or Satiated. It falls every moon.
- **Tether:** what still ties you to the living. At 10 you could pass for one of them; at 0 nothing holds you. It decides how long you sleep.
- **Powers** that grow with age (later).

### Actions (in the first playable)

The design document asked what a lord can do. These are the eight:

- **Hunt:** feed gently, or to the death.
- **Study:** improve an attribute.
- **Meditate:** mend your Tether.
- **Bind:** strengthen your hold on a province, by fear, bargain or awe.
- **Fortify:** spend Iron on your hall.
- **Give bounty:** spend Food to quiet a province.
- **Enter Nemișcarea:** sleep.
- **Wait:** let an action go.

### Provinces (in the first playable, six of them)

- Each has people, a resource it pays, a defence, your Grip on it and its Suspicion of you.
- You can bind only provinces next to one you hold. The map is the original Walachia map.
- The first playable uses the six western provinces, with Severin as your home. The other eighteen regions come later.

### Hunters (in the first playable, simplest form)

- When a province's Suspicion is full, people come to your hall to end you. You fight, hide or face them down.
- The first defeat wounds you. A second before you have slept it off destroys you.
- Later they become orders and families with long memories (later).

### Nemișcarea, the Stillness (in the first playable)

- Your kind's sleep. The name is Romanian. The game shows "Nemișcarea" with "the Stillness" beside it the first time and in every tooltip.
- At Tether 0 the sleep lasts a thousand years. That ending is called **Ataraxia**: nothing ties you to the living, and nothing troubles you.
- Chosen, or forced by starvation. Its length comes from your Tether: one moon while it is strong, fifty years at 1.
- The people multiply, Suspicion fades and your Grip loosens. Severin stays yours.

### Events (in the first playable)

- "Capital E" events have a condition, such as your first killing or your third province. Each is a short text and three choices.
- "Little e" events are the quiet arithmetic at the end of each moon: growth, income, rumour, decay.
- Events are data, so adding one needs no new code.

### Servants (later)

- Mortal servants who act while you sleep, age, and have to be replaced. They are why a long sleep can be survived.

### The centuries (later)

- History arrives on its own dates: Pechenegs, Mongols, the founding of Wallachia, the Ottomans. You can use it or outlast it. You cannot stop it.
- Provinces change name, faith and ruler while you sleep.

### Rivals (later)

- Other old things hold provinces too. One of them writes to you in the first playable.

### Save and load (later)

## The screen

- **Centre:** the map. Provinces are coloured by your Grip, and a mark shows Suspicion. Hover for numbers, click to act there.
- **Left:** the lord: attributes, Blood, Tether, wounds, and how long you would sleep if you slept now.
- **Right:** the chosen province and the actions possible there, each with its chance and what makes it up.
- **Top:** date, actions left, Iron, Food.
- **Bottom:** a plain-language log of what happened and why.

## What the game is not

- Not a map-painting war game. There are no armies to move.
- Not a historical simulation. The dates are real and the lord is not.
- Not a vampire power fantasy without a bill. Every strong act has a price.
- Not an adaptation of *Vampire: The Masquerade*. See "Setting and names" in `hub/decisions.md`.
- Not real time, and not multiplayer.
