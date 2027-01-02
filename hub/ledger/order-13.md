# Order 13: Map data and picking: provinces.json, SimMap loading, MapPicker

- Type: code
- Maker: builder-1

- Type: code
- Spec: hub/specs/map.md, sections 1 to 4 (M1 to M11)

## Goal
The province data loads and is checked, and any point on the map gives the right province, proved against the pixels of `regions.png`. No drawing yet.

## Build
- `assets/data/provinces.json` and `assets/map/regions.png`, copied byte for byte from hub/reference/map/. Let Godot make a new `regions.png.import`, set it as in M6, and commit it.
- `scripts/sim/map.gd`, class `SimMap`: the members of M4, the fields of M3 and every check of M5.
- `scripts/ui/map_picker.gd`, class `MapPicker`: M7 to M11, with the part in view and `fit`.
- Commit the `.uid` files Godot makes for the new scripts.

## Not in this order
- `MapView` and `MapStyle` (M12 to M18, tests V1 to V9) come in a later order. In test A1 leave out the sentence about `MapView`.
- Held, Grip needed, limits, income and growth (`provinces.md`) come in a later order. Each loaded province has the state keys `people`, `grip` and `suspicion`, all 0 after loading. The later order sets the starting values.
- Do not create `scripts/sim/balance.gd`; another order is making it now. Nothing here needs it.
- Do not change `scenes/`, the `Counter` script or its test.

## Scope
assets/, scripts/sim/map.gd, scripts/ui/map_picker.gd, tests/test_map_data.gd, tests/test_map_picker.gd, and the files Godot makes beside them. Do not touch assets/data/events.json; another order is making it now.

## Done when
- Tests D1 to D7, I1 to I5, P1 to P10, A1 (without the view) and A2 of hub/specs/map.md exist and pass.
- P1 compares 98,304 pixels in each of the five views, and checks the count for each province given in the spec.
- The picker tests take their expected answers from the PNG file itself, as the spec says, and not from the imported texture.
- Changing `compress/mode` in the `.import` file makes I1 fail.
- The two copied files are equal to the reference files, byte for byte. Say in the report how this was checked.
- No script in `scripts/` holds a province id, name, colour or label point.
- The README's import and test commands pass, and their output is in the report.
