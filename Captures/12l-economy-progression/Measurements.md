# Tests and measurements, Task 12L

24 December 2026. One desktop PC, Roblox Studio, **test storage throughout**. No real player record was opened or written.

## Automatic tests

| Test | What it is | Result |
|---|---|---|
| `TestProgression`, new | One server, two real clients | **33 of 33** |
| `TestTwoCollections` | One server, two real clients, 20 creatures each | All passed, 0 failed |
| `TestTwoPlayers` | One server, two real clients, steal, chase, hatch, leave | **26 of 26** on the second run. See below |
| `TestPlayerData` | Saved records, damaged and old ones | 51 of 51 |
| `TestReefLayouts` | 1,100 made-up reefs, up to 30 creatures each | Pass, none lost, doubled, moved or touching |
| `CheckReefRoutes` | Way to the nests | Pass |
| Scripts in Studio against the repository | | 151 of 151 equal |

**The first run of `TestTwoPlayers` had 1 failure:** a second egg was not picked up. Videos were being converted on the same computer at that moment. The rules for stealing did not change in this task, and the run without that load passed. The slow computer is the likely cause, not a proven one.

### Upgrades and saving, two clients

| Check | Result |
|---|---|
| One Shell short | Refused, says 1 is missing |
| Too far away, at somebody else's station, nonsense requests, not unlocked, egg in hand | Refused, nothing paid |
| 12 requests at once | One level, paid once |
| Both players buy at the same moment | Each pays and gets their own |
| Room for 8 | 8 placed, the ninth refused |
| Buy and leave at once, come back in another reef | Level, Shells and 9 of 9 creatures the same |
| Leave during a purchase, 3 times | Shells and level always agree |
| Three more visits | Nothing changes |
| Older profile without upgrades | Starts at the lowest levels, keeps everything else |
| Damaged levels in the record | Never above the highest or below zero |
| Highest level | Nothing is charged |
| Less room than creatures | The rest goes to the bag, none lost |
| 20 creatures, another reef | 20 of 20 the same |
| Switched off | Nothing can be bought, levels stay saved |

**How real is this?** The game's own code for saving and loading ran, and the storage was a stand-in in memory. A Studio test client never comes back as the same player, so the record of the one who left was given to a new client. **Saving to the real Roblox data store with upgrades has not been tested.**

By hand as well: one player bought Swim Speed 3, was disconnected, and the record the game wrote was loaded in a new session. All 9 creatures came back with the same id, kind, size, mutation, spot and turn. All three levels were right, and the first steps stayed finished (18, 6a, 6b).

## A first player, in one go

No gifts, normal prices, real keys and clicks. A script steered the camera.

| | Time |
|---|---:|
| Guardian found | 0:47 |
| Large Coral Egg stolen | 0:50 |
| Past the safe line | 1:06 |
| Placed on the sand, hatched | 1:28, 1:29 |
| Butterflyfish placed, 12 a second | 1:36 |
| Shells collected | 2:17 |
| Station visited, 16 Shells short | 2:20 |
| Swim Speed 1 bought | **3:00** |

An earlier run took two trips (a 1.6-a-second creature first, then a lucky Diamond one) and bought at 4:16. Another took 3:46. No script errors in any of them.

## Speed

`CrowdTest` crowds: the player's reef is real, the other seven are filled by script. Medium graphics, 1920 × 1080, average / most. 12K values in brackets.

| Eight reefs | View | Triangles, thousands | Draw calls | CPU ms | GPU ms | Worst frame ms |
|---|---|---|---|---:|---:|---:|
| 6 each | Swim home | 494 / 652 (657) | 533 / 678 (681) | 7.25 (6.79) | 3.60 (4.71) | 19.5 (20.0) |
| | Turning in own reef | most 633 (676) | most 654 (699) | 6.73 | 2.53 | 19.1 |
| 10 each | Swim home | 506 / 655 (654) | 539 / 653 (714) | 7.44 (6.73) | 3.82 (4.69) | 19.6 (20.1) |
| | Turning in own reef | most 689 (697) | most 696 (764) | 7.01 | 3.11 | 18.9 |
| 20 each | Swim home | 531 / 676 (677) | 567 / 768 (747) | 8.13 (8.11) | 4.55 (4.96) | 20.3 (20.1) |
| | Turning in own reef | most 807 (800) | most 811 (913) | 8.06 (8.10) | 3.01 | 19.2 (19.6) |

- **60 frames a second in every run.** Triangles are as in 12K. CPU is 0.5 to 0.7 ms higher with 6 and 10 each and the same with 20. Runs differ by about that much, so this cannot be put down to one change.
- 8 reefs of 20 are still about 16,000 triangles over the aim of 660,000 on the swim home, as before.

What our own scripts take in one frame, in milliseconds:

| | 6 each | 10 each | 20 each |
|---|---:|---:|---:|
| Creatures **with their names**, swim home / turning | 0.12 / 0.21 | 0.17 / 0.35 | 0.28 / 0.75 |
| First steps | 0.011 | 0.012 | 0.014 |
| Effects of collecting | 0.003 | 0.003 | 0.003 |
| Upgrade panel, closed | 0.002 | 0.002 | 0.002 |
| Balance on the screen | 0.001 | 0.001 | 0.001 |

Names were not measured apart from the creatures. Network stays at 0.4 in and 0.5 out.

## Names over creatures

Swimming through a reef of 20: at most **6** names at once, and none overlapped in 76 looks. None is shown while something is being placed or hatched (about 100 looks). They came back when the item was put away.

## Not tested

- **A real phone or tablet.** 16, 16b and 17 are emulated in Studio and say nothing about speed.
- A real controller.
- Saving upgrades to the real data store.
- More than two real players.
- Hours of play by real people. The prices rest on a simulation.
- Chases with Small, Large and Huge eggs. Their speeds are calculated.
- The speed of the open panel and of a purchase by themselves.

## About the pictures and recordings

- Straight from Studio, no filters. Videos were only made smaller.
- **Recording 1 is one unbroken run in six clips, 1a to 1f.** Studio stops recording after 30 seconds, so there are gaps of about a second. Recording 2 is the end of the same run.
- 01 to 06 and 10 come from other runs. 04 is from the run with two trips: the egg is opening while the creature, a Diamond SunnyPuff, is already in the player's hands.
- 07, 08, 11 to 18 and recordings 3 to 6: Shells, levels and creatures were handed out by the test bench.
- In 4 a script steers; the key and the speed are real.
