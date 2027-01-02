# Order 14: Event data and its loader: events.json and SimEvents loading

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/events.md, sections 3 to 5 (E8 to E16) for the data and its format, and E14 for the calls named below

## Goal
The ten events and four ending texts of Stage 1 are in a data file, and a loader accepts it, refuses every kind of bad file with a clear message, and hands out the texts. Playing events comes in a later order.

## Build
- `assets/data/events.json`: the ten events in the order of E15, their choices exactly as in E16, and the four endings. Titles and texts are copied exactly from hub/reference/stage-1-events.md.
- `scripts/sim/events.gd`, class `SimEvents`, a `RefCounted`, with:
  - `load_file(path)`, `load_text(text)` and `errors`, with every check in the table of E13 and the message form given there;
  - `event(id)`, which returns a copy;
  - `ending_text(ending_id, year)`.
- The ids reserved by E13 are the eleven action ids, `hunters`, and the words listed for `why` in R20 of hub/specs/time-and-moon.md.
- Commit the `.uid` files Godot makes for the new scripts.

## Not in this order
- `next_due`, `open`, `choices`, `resolve`, and the fields of E4. They need the engine.
- `SimEngine`. In V27 check only that two errors are reported; leave out `new_game`.
- Do not create `scripts/sim/balance.gd`; another order is making it now. Nothing here needs it.
- Do not change `scenes/`, the `Counter` script or its test.

## Scope
assets/data/events.json, scripts/sim/events.gd, tests/test_events_data.gd, and the files Godot makes beside them. Do not touch assets/data/provinces.json or assets/map/; another order is making them now.

## Done when
- Tests V1, V25, V26, V27 (without `new_game`), V28 and V30 of hub/specs/events.md exist in tests/test_events_data.gd and pass. The tests that play events will go in tests/test_events.gd later.
- V1 has the titles, texts, conditions, checks, costs and effects of all ten events written out in the test. They are not read from the file under test.
- V26 has at least one case for every problem named in the table of E13, and after each of them no event is kept.
- The test event `test_granary` from the spec, added to a parsed copy of the real data, loads without errors and `event("test_granary")` gives its title.
- Changing what `event(id)` returned does not change what the next call returns.
- No event id, title or text appears in `scripts/`.
- The README's import and test commands pass, and their output is in the report.
