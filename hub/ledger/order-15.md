# Order 15: All balance numbers in one script: SimBalance

- Type: code
- Maker: builder-1

- Type: code
- Spec: the lists of numbers in hub/specs/lord-and-actions.md (section 10), hub/specs/provinces.md (section 9), hub/specs/suspicion-and-hunters.md (section 5), hub/specs/stillness.md (section 9) and hub/specs/events.md (E14)

## Goal
Every balance number of Stage 1 is a named constant in one script, so that the owner can tune the game in one place and the rules orders that follow can use them without changing the same file.

## Build
`scripts/sim/balance.gd`, class `SimBalance`, a `RefCounted` with constants only and no functions:

- Every constant in the five lists above, with exactly the name and value given there, with one exception: leave out `CHANCE_CERTAIN`. hub/decisions.md ("Corrections the specs need") rules that an action without a roll has the chance -1, and a spec order is removing that constant now.
- `EVENT_CHECK_BASE` 40 and `EVENT_CHECK_PER_ATTRIBUTE` 5, from `events.md`.
- These, for the rules in hub/specs/time-and-moon.md, which are being added to that spec now: `START_YEAR` 986, `START_MONTH` 6, `ACTIONS_PER_MOON` 3, `WAKING_MOONS_LIMIT` 36, `IRON_START` 0, `FOOD_START` 0, `FORTIFICATION_START` 0.
- A number that several specs share, such as `CHANCE_MIN` and `CHANCE_MAX`, is there once.
- Group the constants by subject, with a short comment for each group and for any name that does not explain itself.
- Values are whole numbers, and `STILLNESS_LENGTHS` is an array of whole numbers whose index is Tether.
- Commit the `.uid` files Godot makes for the new scripts.

## Not in this order
No rules, no other class, and no yields, defences or event amounts: those are data. Do not change `scenes/`, the `Counter` script or its test.

## Scope
scripts/sim/balance.gd, tests/test_balance.gd, and the files Godot makes beside them.

## Done when
- tests/test_balance.gd has every name and value written out, reads the script with `get_script_constant_map()`, and fails naming the constant when one is missing, has another value or is not of the right type.
- The test also checks that `CHANCE_CERTAIN` does not exist, and that `STILLNESS_LENGTHS` has 11 entries.
- Every value agrees with hub/decisions.md: for example `PEOPLE_MIN` 1, `HUNT_BASE` 40, `BIND_CHANCE_BASE` 20, `HUNTERS_BASE` 30, `STILLNESS_DEFENCE_BASE` 40, `FORTIFY_IRON_COST` 6, `BOUNTY_FOOD_COST` 3.
- The report lists how many constants came from each spec.
- The README's import and test commands pass, and their output is in the report.
