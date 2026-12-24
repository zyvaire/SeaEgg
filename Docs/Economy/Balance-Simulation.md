# Balance simulation, Task 12L

24 December 2026. **These are not real players.** `tools/SimulateEconomy.luau` plays the economy on paper with the game's own tables for eggs, sizes, mutations, income and prices. How long a trip takes, how often it fails and how long somebody plays are my assumptions. Nobody has tested these prices by playing for hours.

- 100 runs for each player, fixed seeds. The same version always gives the same numbers.
- Every cell is the **middle run**, with the range from the 10th to the 90th run in brackets.
- The four giants are left out. They are in no egg table.
- Time is time **played**, not days.
- Run it: put the file in ServerStorage as a ModuleScript, in Edit, and call `require(copy)({ seeds = 100 })`. **Restart Studio, or load a copy of `UpgradeConfig`, after changing a price.** Edit mode remembers the old table. This gave a wrong total once in this task and was corrected.

## Targets

| Aim in the brief | Result | |
|---|---|---|
| First upgrade after 3 to 7 minutes | 2.8 to 6.5 | Met. The two fastest players are just under 3 |
| First extra room after 8 to 15 minutes | 8.3 to 15.8 for six players, **18.7 for the Beginner** | Beginner missed, Lucky just over |
| Several upgrades within 30 minutes | 7 to 14 | Met |

Three real test runs without gifts, in Studio, bought the first upgrade after 3:00, 3:46 and 4:16. A script steered them, so they waste less time than a person.

## Minutes until

| Player | First upgrade | Second | Fifth | First room | Tenth | All 20 | Bag full |
|---|---|---|---|---|---|---|---|
| Beginner | 6.5 (4.2–9.6) | 9.1 (5.1–14.3) | 17.2 (12.1–25.0) | 18.7 (14.2–24.4) | 33.4 (26.9–34.6) | 157.7 (99.5–192.0) | 186.6 (166.4–205.5) |
| Casual collector | 4.2 (2.2–6.4) | 6.0 (3.6–9.3) | 12.7 (8.0–16.8) | 14.7 (11.3–19.4) | 30.4 (20.2–41.3) | 139.8 (95.1–186.7) | 154.6 (138.7–166.0) |
| Efficient collector | 2.9 (1.5–4.0) | 3.3 (1.9–5.6) | 8.1 (5.0–10.8) | 9.5 (7.9–11.6) | 20.3 (13.4–26.9) | 124.1 (122.7–194.2) | 89.2 (85.5–94.1) |
| Highly active collector | 2.8 (1.6–4.0) | 3.9 (2.5–5.7) | 8.1 (4.8–10.5) | 8.3 (7.2–10.7) | 19.8 (12.9–26.7) | 212.9 (143.7–243.9) | 82.4 (77.1–86.0) |
| Lucky player | 3.8 (2.1–6.7) | 5.2 (2.4–8.0) | 9.6 (4.9–14.5) | 15.8 (12.7–20.2) | 22.3 (16.5–29.0) | 94.0 (50.5–95.9) | 162.4 (150.7–173.8) |
| Unlucky player | 5.5 (3.9–7.8) | 8.8 (6.2–11.4) | 18.5 (13.9–23.1) | 14.8 (11.6–19.0) | 48.1 (46.6–49.0) | 522.2 (372.5–651.7) | 137.4 (127.3–151.5) |
| Returning player | 4.2 (2.2–6.4) | 6.0 (3.6–9.3) | 12.7 (8.0–16.8) | 14.7 (11.3–19.4) | 23.2 (20.2–24.4) | 105.7 (65.7–129.9) | 157.1 (149.1–168.4) |

## Who they are

| Player | Share of full speed | Pause between trips | Lost eggs, at first → later | Guardians dared | Plays / stays away |
|---|---:|---:|---|---:|---|
| Beginner | 70% | 60 s | 45% → 25% | 1 | 30 min / 24 h |
| Casual collector | 80% | 45 s | 35% → 18% | 2 | 45 min / 23 h |
| Efficient collector | 95% | 15 s | 25% → 8% | 2 | 2 h / 22 h |
| Highly active collector | 100% | 8 s | 20% → 6% | 3 | 4 h / 20 h |
| Lucky / Unlucky player | as Casual | | as Casual, with better or worse rolls | 2 | 45 min / 23 h |
| Returning player | as Casual | | as Casual | 2 | 20 min / 72 h |

All buy the cheapest useful upgrade as soon as they can. Room is bought only when the reef is nearly full.

## What the numbers say

1. **The start works.** The first upgrade comes soon and the next ones follow every 1 to 4 minutes.
2. **The end comes too soon.** Everything is bought after 1.6 to 3.6 hours of play, except by the Unlucky player (8.7 hours). After that Shells only pile up: hundreds of millions after 50 hours, with nothing to spend them on.
3. **The bag fills up** after 82 to 187 minutes. A creature cannot be sold or let go, so collecting stops there. This is the largest gap in the long run. It is not part of this task.
4. **Being away pays a lot.** Once the first night has passed, 30 to 86% of all Shells come from offline earnings, most for players with short sessions. Those rules were already there and did not change.
5. **Luck matters more than upgrades.** After three hours the Lucky player earns about 20 times as much as the Unlucky one.
6. **Mutations** bring 1 to 18% of all Shells in the long run, up to half of them early after a lucky roll. **Titanic** brings about 1%, but up to 21% in lucky runs.

Without any upgrades, income after 50 hours is about 53 to 65% of what it is with them (60 runs; the Casual collector gets 723 a second instead of 1,200). So upgrades are worth having, and nobody is stuck without them.

## All numbers

"Per creature" is the average income of one creature living in the reef. "Room" is the level, 1 to 6. "Away", "Mutations" and "Titanic" are shares of all Shells earned so far.

### Beginner

| Played | Earned | Spent | Left | Shells/s | Per creature | Living in reef | Room | Swim | Carry | Bought | Minutes between | Away | Mutations | Titanic |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 5m | 858 (120–5.3K) | 500 | 411 | 9 (2–41) | 5 | 2 | 1 | 1 | 0 | 1 (0–2) | 0.0 | 0% | 0% (0–21) | 0.0% (0–0) |
| 15m | 15K (3.6K–57K) | 12K | 3.3K | 39 (12–138) | 9 | 4 | 1 | 3 | 1 | 5 (2–7) | 2.5 | 0% | 0% (0–36) | 0.0% (0–0) |
| 30m | 88K (28K–241K) | 82K | 15K | 121 (42–294) | 13 | 8 | 3 | 5 | 2 | 9 (6–10) | 3.1 | 0% | 6% (0–42) | 0.0% (0–0) |
| 1h | 1.3M (500K–3.0M) | 1.0M | 219K | 234 (126–599) | 19 | 12 | 4 | 7 | 4 | 14 (12–16) | 2.7 | 68% | 5% (0–14) | 0.0% (0–3) |
| 3h | 17.0M (11.2M–35.8M) | 14.8M | 3.7M | 706 (414–1.5K) | 40 | 20 | 6 | 10 | 5 | 20 (19–20) | 7.9 | 78% | 4% (1–10) | 0.0% (0–3) |
| 10h | 119.5M (75.8M–235.2M) | 14.8M | 104.7M | 829 (506–1.6K) | 41 | 20 | 6 | 10 | 5 | 20 (20–20) | 7.9 | 80% | 4% (1–9) | 0.2% (0–2) |
| 25h | 332.1M (203.0M–658.7M) | 14.8M | 317.4M | 829 (506–1.6K) | 41 | 20 | 6 | 10 | 5 | 20 (20–20) | 7.9 | 79% | 4% (1–9) | 0.2% (0–3) |
| 50h | 691.0M (421.2M–1.36B) | 14.8M | 676.3M | 829 (506–1.6K) | 41 | 20 | 6 | 10 | 5 | 20 (20–20) | 7.9 | 79% | 4% (1–9) | 0.2% (0–3) |

### Casual collector

| Played | Earned | Spent | Left | Shells/s | Per creature | Living in reef | Room | Swim | Carry | Bought | Minutes between | Away | Mutations | Titanic |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 5m | 3.2K (667–15K) | 1.9K | 1.2K | 21 (5–120) | 12 | 2 | 1 | 2 | 0 | 2 (1–4) | 0.8 | 0% | 0% (0–69) | 0.0% (0–0) |
| 15m | 36K (14K–120K) | 21K | 8.1K | 88 (41–316) | 17 | 5 | 2 | 4 | 1 | 6 (5–8) | 2.1 | 0% | 6% (0–52) | 0.0% (0–0) |
| 30m | 178K (79K–454K) | 154K | 36K | 199 (88–500) | 20 | 10 | 3 | 6 | 2 | 10 (8–12) | 2.7 | 0% | 14% (0–49) | 0.0% (0–7) |
| 1h | 3.3M (1.6M–6.8M) | 2.3M | 538K | 455 (220–922) | 33 | 15 | 5 | 8 | 4 | 16 (15–18) | 3.0 | 75% | 5% (1–14) | 0.0% (0–3) |
| 3h | 21.7M (13.4M–40.7M) | 14.8M | 6.9M | 1.2K (631–2.1K) | 59 | 20 | 6 | 10 | 5 | 20 (19–20) | 7.1 | 67% | 7% (2–16) | 0.4% (0–8) |
| 10h | 136.3M (89.3M–249.8M) | 14.8M | 121.5M | 1.2K (770–2.1K) | 58 | 20 | 6 | 10 | 5 | 20 (20–20) | 7.1 | 73% | 7% (2–13) | 0.4% (0–7) |
| 25h | 363.5M (244.4M–661.5M) | 14.8M | 348.7M | 1.2K (770–2.1K) | 58 | 20 | 6 | 10 | 5 | 20 (20–20) | 7.1 | 73% | 7% (2–13) | 0.4% (0–7) |
| 50h | 737.3M (496.8M–1.34B) | 14.8M | 722.5M | 1.2K (770–2.1K) | 58 | 20 | 6 | 10 | 5 | 20 (20–20) | 7.1 | 73% | 7% (2–13) | 0.4% (0–7) |

### Efficient collector

| Played | Earned | Spent | Left | Shells/s | Per creature | Living in reef | Room | Swim | Carry | Bought | Minutes between | Away | Mutations | Titanic |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 5m | 10K (2.8K–31K) | 9.5K | 2.3K | 70 (20–172) | 22 | 3 | 1 | 3 | 1 | 4 (2–5) | 1.1 | 0% | 0% (0–59) | 0.0% (0–0) |
| 15m | 97K (42K–259K) | 82K | 16K | 230 (103–567) | 28 | 8 | 3 | 5 | 2 | 9 (7–11) | 1.6 | 0% | 13% (0–56) | 0.0% (0–16) |
| 30m | 410K (204K–828K) | 352K | 62K | 499 (276–820) | 42 | 12 | 4 | 6 | 3 | 12 (10–13) | 2.4 | 0% | 15% (2–48) | 0.0% (0–12) |
| 1h | 1.8M (1.1M–2.9M) | 1.6M | 292K | 930 (570–1.5K) | 76 | 12 | 4 | 8 | 4 | 15 (14–16) | 3.8 | 0% | 22% (7–49) | 0.7% (0–15) |
| 3h | 22.8M (14.0M–33.9M) | 14.8M | 8.1M | 1.7K (888–2.5K) | 83 | 20 | 6 | 10 | 5 | 20 (19–20) | 6.4 | 45% | 14% (6–26) | 1.2% (0–8) |
| 10h | 101.4M (60.5M–146.3M) | 14.8M | 86.6M | 1.7K (1.0K–2.5K) | 83 | 20 | 6 | 10 | 5 | 20 (20–20) | 6.4 | 46% | 13% (6–25) | 1.3% (0–10) |
| 25h | 286.3M (172.4M–420.1M) | 14.8M | 271.6M | 1.7K (1.0K–2.5K) | 83 | 20 | 6 | 10 | 5 | 20 (20–20) | 6.4 | 50% | 13% (6–23) | 1.2% (0–9) |
| 50h | 578.6M (350.9M–852.6M) | 14.8M | 563.8M | 1.7K (1.0K–2.5K) | 83 | 20 | 6 | 10 | 5 | 20 (20–20) | 6.4 | 49% | 12% (6–24) | 1.2% (0–10) |

### Highly active collector

| Played | Earned | Spent | Left | Shells/s | Per creature | Living in reef | Room | Swim | Carry | Bought | Minutes between | Away | Mutations | Titanic |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 5m | 8.4K (3.0K–30K) | 5.5K | 2.2K | 62 (20–212) | 17 | 3 | 1 | 3 | 0 | 3 (2–5) | 1.0 | 0% | 3% (0–39) | 0.0% (0–12) |
| 15m | 94K (41K–311K) | 82K | 17K | 244 (109–603) | 27 | 9 | 3 | 5 | 2 | 9 (7–11) | 1.6 | 0% | 13% (0–45) | 0.0% (0–12) |
| 30m | 482K (231K–995K) | 352K | 77K | 570 (267–1.0K) | 48 | 12 | 4 | 6 | 3 | 12 (10–13) | 2.3 | 0% | 17% (2–43) | 0.0% (0–17) |
| 1h | 1.9M (1.2M–3.5M) | 1.6M | 351K | 1.0K (646–1.9K) | 78 | 12 | 4 | 8 | 4 | 15 (14–16) | 3.7 | 0% | 20% (6–49) | 1.0% (0–21) |
| 3h | 12.0M (8.2M–20.9M) | 10.0M | 3.0M | 1.4K (954–2.9K) | 94 | 15 | 5 | 10 | 5 | 19 (18–20) | 8.0 | 0% | 27% (10–52) | 1.4% (0–16) |
| 10h | 76.1M (52.0M–133.2M) | 14.8M | 61.3M | 1.7K (1.2K–2.9K) | 83 | 20 | 6 | 10 | 5 | 20 (20–20) | 11.1 | 30% | 18% (7–35) | 1.7% (0–12) |
| 25h | 214.9M (148.9M–372.1M) | 14.8M | 200.1M | 1.7K (1.2K–2.9K) | 83 | 20 | 6 | 10 | 5 | 20 (20–20) | 11.1 | 33% | 18% (7–33) | 1.7% (0–13) |
| 50h | 437.1M (303.4M–756.5M) | 14.8M | 422.3M | 1.7K (1.2K–2.9K) | 83 | 20 | 6 | 10 | 5 | 20 (20–20) | 11.1 | 33% | 18% (7–33) | 1.7% (0–13) |

### Lucky player

| Played | Earned | Spent | Left | Shells/s | Per creature | Living in reef | Room | Swim | Carry | Bought | Minutes between | Away | Mutations | Titanic |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 5m | 7.0K (929–40K) | 5.5K | 2.2K | 59 (6–256) | 34 | 2 | 1 | 3 | 0 | 3 (1–6) | 0.9 | 0% | 0% (0–89) | 0.0% (0–0) |
| 15m | 101K (34K–233K) | 68K | 19K | 219 (81–613) | 52 | 5 | 2 | 5 | 2 | 8 (6–10) | 1.7 | 0% | 18% (0–59) | 0.0% (0–0) |
| 30m | 398K (215K–946K) | 352K | 82K | 492 (274–1.3K) | 49 | 10 | 4 | 6 | 3 | 12 (10–13) | 2.4 | 0% | 25% (3–54) | 0.0% (0–16) |
| 1h | 7.9M (4.7M–15.3M) | 6.2M | 1.8M | 1.2K (704–2.3K) | 77 | 15 | 5 | 9 | 5 | 18 (17–20) | 2.7 | 75% | 8% (2–14) | 0.0% (0–5) |
| 3h | 56.8M (37.4M–96.3M) | 14.8M | 42.0M | 3.1K (2.0K–5.1K) | 156 | 20 | 6 | 10 | 5 | 20 (20–20) | 4.7 | 67% | 12% (6–18) | 1.2% (0–9) |
| 10h | 357.0M (230.9M–610.1M) | 14.8M | 342.2M | 3.1K (2.0K–5.1K) | 156 | 20 | 6 | 10 | 5 | 20 (20–20) | 4.7 | 73% | 10% (6–17) | 0.9% (0–7) |
| 25h | 973.6M (626.4M–1.64B) | 14.8M | 958.8M | 3.1K (2.0K–5.1K) | 156 | 20 | 6 | 10 | 5 | 20 (20–20) | 4.7 | 73% | 10% (6–17) | 0.9% (0–7) |
| 50h | 1.99B (1.28B–3.31B) | 14.8M | 1.98B | 3.1K (2.0K–5.1K) | 156 | 20 | 6 | 10 | 5 | 20 (20–20) | 4.7 | 73% | 10% (6–18) | 0.9% (0–7) |

### Unlucky player

| Played | Earned | Spent | Left | Shells/s | Per creature | Living in reef | Room | Swim | Carry | Bought | Minutes between | Away | Mutations | Titanic |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 5m | 1.0K (226–2.6K) | 500 | 466 | 8 (3–17) | 4 | 2 | 1 | 1 | 0 | 1 (0–2) | 0.0 | 0% | 0% (0–0) | 0.0% (0–0) |
| 15m | 10K (5.2K–20K) | 7.5K | 2.2K | 22 (13–47) | 4 | 5 | 2 | 3 | 0 | 4 (3–5) | 3.1 | 0% | 0% (0–6) | 0.0% (0–0) |
| 30m | 38K (26K–78K) | 35K | 6.5K | 42 (28–83) | 5 | 10 | 3 | 4 | 1 | 7 (6–8) | 4.0 | 0% | 0% (0–7) | 0.0% (0–0) |
| 1h | 589K (387K–967K) | 542K | 105K | 78 (56–111) | 6 | 12 | 4 | 7 | 3 | 13 (12–13) | 3.7 | 74% | 0% (0–2) | 0.0% (0–0) |
| 3h | 3.2M (2.3M–4.8M) | 2.3M | 681K | 146 (110–221) | 10 | 15 | 5 | 8 | 4 | 16 (16–17) | 9.0 | 68% | 1% (0–4) | 0.0% (0–0) |
| 10h | 17.1M (12.7M–27.7M) | 14.8M | 4.3M | 180 (112–245) | 9 | 20 | 6 | 10 | 5 | 20 (19–20) | 25.3 | 73% | 1% (0–3) | 0.0% (0–0) |
| 25h | 52.8M (39.5M–76.4M) | 14.8M | 38.0M | 180 (138–245) | 9 | 20 | 6 | 10 | 5 | 20 (20–20) | 27.2 | 73% | 1% (0–3) | 0.0% (0–0) |
| 50h | 111.5M (85.7M–156.6M) | 14.8M | 96.8M | 180 (138–245) | 9 | 20 | 6 | 10 | 5 | 20 (20–20) | 27.2 | 73% | 1% (0–3) | 0.0% (0–0) |

### Returning player

| Played | Earned | Spent | Left | Shells/s | Per creature | Living in reef | Room | Swim | Carry | Bought | Minutes between | Away | Mutations | Titanic |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 5m | 3.2K (667–15K) | 1.9K | 1.2K | 21 (5–120) | 12 | 2 | 1 | 2 | 0 | 2 (1–4) | 0.8 | 0% | 0% (0–69) | 0.0% (0–0) |
| 15m | 36K (14K–120K) | 21K | 8.1K | 88 (41–316) | 17 | 5 | 2 | 4 | 1 | 6 (5–8) | 2.1 | 0% | 6% (0–52) | 0.0% (0–0) |
| 30m | 1.1M (544K–3.0M) | 1.0M | 202K | 201 (91–497) | 18 | 10 | 4 | 7 | 4 | 14 (12–16) | 1.8 | 85% | 2% (0–8) | 0.0% (0–1) |
| 1h | 3.8M (2.0M–8.4M) | 3.7M | 833K | 498 (232–942) | 34 | 15 | 5 | 9 | 4 | 17 (15–18) | 2.6 | 80% | 4% (1–12) | 0.0% (0–2) |
| 3h | 48.6M (29.3M–79.4M) | 14.8M | 33.9M | 1.2K (735–2.1K) | 61 | 20 | 6 | 10 | 5 | 20 (20–20) | 5.3 | 85% | 3% (1–7) | 0.1% (0–2) |
| 10h | 267.7M (162.3M–435.4M) | 14.8M | 253.0M | 1.2K (735–2.2K) | 61 | 20 | 6 | 10 | 5 | 20 (20–20) | 5.3 | 86% | 3% (1–7) | 0.2% (0–3) |
| 25h | 719.8M (434.9M–1.22B) | 14.8M | 705.1M | 1.2K (735–2.2K) | 61 | 20 | 6 | 10 | 5 | 20 (20–20) | 5.3 | 85% | 4% (1–7) | 0.2% (0–3) |
| 50h | 1.48B (892.6M–2.57B) | 14.8M | 1.47B | 1.2K (735–2.2K) | 61 | 20 | 6 | 10 | 5 | 20 (20–20) | 5.3 | 86% | 4% (1–7) | 0.2% (0–3) |
