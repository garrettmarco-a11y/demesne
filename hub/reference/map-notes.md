# Map notes

Read from Garrett's two map images on 2026-12-30. The coloured logic image and
the drawn map line up exactly once the drawn one is enlarged by half. There are
24 regions, of which the drawn map names 17.

- `map/regions.png`: the logic image, cleaned: flat colours and no gaps between neighbours. 1536 by 1024. Black is outside the map.
- `map/provinces.json`: every region's id, colour, neighbours, label position and numbers, in the shape of the original `map_data.txt` with fields added. `home` marks Severin. Stage 1 loads only regions with `stage_1` true and ignores neighbours outside them.
- `map/walachia_visual.jpg`: the drawn map. 1024 by 682, so enlarge it by half to match. Its labels are part of the picture and several have wrong accents, so Stage 1 draws the regions itself and Stage 3 needs a version without text.

The original `map_data.txt` held only two test provinces, Lyon and Burgundy, and is not used.

How the icons were read, which Garrett should correct if wrong: the grey block
is Iron, the sacks are Food, the number beside them is the yield, and the shield
is the defence. Mehedinți has crates, read as trade goods. Oltenia Plains has
chevrons in place of a number, read as 0. Danube Crossing and Brăila have no
shield.

Names with a star are suggestions; the map leaves those regions blank.

| Province | Id | Resource | Yield | Defence | Neighbours |
|---|---|---|---|---|---|
| Dolj | `dolj` | food | 1 | 1 | Mehedinți, Olt, Oltenia Plains, Vidin Shore* |
| Gorj | `gorj` | iron | 2 | 3 | Argeș, Făgăraș Pass, Severin, Hațeg*, Lotru*, Loviștea*, Jiu*, Vâlcea* |
| Mehedinți | `mehedinti` | goods | 2 | 2 | Dolj, Oltenia Plains, Severin, Jiu* |
| Olt | `olt` | food | 1 | 1 | Dolj, Oltenia Plains, Teleorman, Vidin Shore* |
| Oltenia Plains | `oltenia_plains` | food | 0 | 0 | Dolj, Ilfov, Mehedinți, Olt, Teleorman, Jiu*, Vâlcea* |
| Severin | `severin` | iron | 3 | 3 | Gorj, Mehedinți, Hațeg*, Jiu* |
| Argeș | `arges` | food | 2 | 2 | Făgăraș Pass, Gorj, Ilfov, Târgoviște, Vâlcea* |
| Brăila | `braila` | food | 1 |  | Danube Crossing, Râmnicu Sărat, Vlașca |
| Carpathian Bend | `carpathian_bend` | iron | 2 | 7 | Făgăraș Pass, Loviștea*, Buzău* |
| Danube Crossing | `danube_crossing` | iron | 2 |  | Brăila, Ilfov, Teleorman, Vidin Shore*, Vlașca |
| Făgăraș Pass | `fagaras_pass` | iron | 4 | 4 | Argeș, Carpathian Bend, Gorj, Ploiești, Târgoviște, Loviștea*, Buzău* |
| Ilfov | `ilfov` | food | 1 | 1 | Argeș, Danube Crossing, Oltenia Plains, Târgoviște, Teleorman, Vâlcea*, Vlașca |
| Ploiești | `ploiesti` | iron | 1 | 1 | Făgăraș Pass, Râmnicu Sărat, Târgoviște, Buzău* |
| Râmnicu Sărat | `ramnicu_sarat` | food | 1 | 1 | Brăila, Ploiești, Târgoviște, Vlașca |
| Târgoviște | `targoviste` | food | 2 | 2 | Argeș, Făgăraș Pass, Ilfov, Ploiești, Râmnicu Sărat, Vlașca |
| Teleorman | `teleorman` | food | 0 | 1 | Danube Crossing, Ilfov, Olt, Oltenia Plains, Vidin Shore* |
| Vlașca | `vlasca` | food | 0 | 0 | Brăila, Danube Crossing, Ilfov, Râmnicu Sărat, Târgoviște |
| Hațeg* | `unnamed_1` |  |  |  | Gorj, Severin, Lotru* |
| Lotru* | `unnamed_2` |  |  |  | Gorj, Hațeg*, Loviștea* |
| Loviștea* | `unnamed_3` |  |  |  | Carpathian Bend, Făgăraș Pass, Gorj, Lotru* |
| Jiu* | `unnamed_4` |  |  |  | Gorj, Mehedinți, Oltenia Plains, Severin, Vâlcea* |
| Vâlcea* | `unnamed_5` |  |  |  | Argeș, Gorj, Ilfov, Oltenia Plains, Jiu* |
| Buzău* | `unnamed_6` |  |  |  | Carpathian Bend, Făgăraș Pass, Ploiești |
| Vidin Shore* | `unnamed_7` |  |  |  | Danube Crossing, Dolj, Olt, Teleorman |
