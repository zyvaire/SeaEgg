# Measurements, Task 12J

24 December 2026. One desktop PC, Roblox Studio, 1920 x 1080. "Before" is version 261's drawing: the same place with the new limits switched off. Triangles in thousands. CPU and GPU in milliseconds for one frame.

**The crowds are simulated.** `tools/CrowdTest.luau` fills the player's own reef through the real bag and shows creatures in the other seven reefs with made-up owners. They draw exactly like a neighbour's, but they are not real players: no second person's network, input or avatar. Real players are covered by `tools/TestTwoPlayers.luau`, with two clients.

## Swimming home, Medium

From z 802 to z 330 around the big tree, at 40 studs a second. **This is faster than a diver swims (24)**, so that a run stays short; what is in view at each point is the same.

| Crowd | Most triangles, before | after | Most draw calls, before | after | Average triangles, before | after | CPU, before | after | GPU, before | after |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Nobody home | 652 | 651 | 724 | 599 | 427 | 426 | 5.08 | 4.86 | 5.16 | 4.82 |
| A: 1 reef, 5 creatures | 678 | 652 | 737 | 595 | 448 | 427 | 5.18 | 4.85 | 5.28 | 4.90 |
| B: 1 reef, 20 | 742 | 655 | 752 | 603 | 500 | 427 | 5.23 | 4.97 | 5.26 | 5.02 |
| C: 4 reefs, 10 each | 845 | 657 | 796 | 610 | 601 | 446 | 5.80 | 5.46 | 5.53 | 4.96 |
| D: 8 reefs, 10 each | 987 | **675** | 833 | 689 | 721 | 509 | 7.06 | 6.89 | 5.94 | 5.38 |
| E: 8 reefs, 20 each | 1,229 | **667** | 960 | 663 | 931 | 537 | 7.58 | 7.35 | 6.11 | 5.67 |
| F: many Large and Titanic | 806 | **663** | 830 | 735 | 648 | 495 | 7.13 | 6.96 | 5.93 | 5.66 |
| **Today's fullest server: 8 reefs, 6 each, 16 giants** | 906 | **657** | 808 | 680 | 656 | 492 | 7.12 | 6.83 | 5.89 | 5.44 |

Every run: 60 frames a second, 99% of frames within 19.6 ms, worst 21 ms.

D, E and F go up to 15,000 over the target of 660,000. The game allows six creatures in a reef, so D and E cannot happen today.

## Standing still in the sanctuary, Medium

| Crowd | Home view: triangles, draw calls, CPU before | after | Looking home before | after |
|---|---|---|---|---|
| A | 522, 731, 5.42 | 521, 615, 5.17 | 370, 529 | 344, 392 |
| B | 574, 948, 6.68 | 577, 832, 6.40 | 428, 534 | 347, 396 |
| C | 646, 937, 6.97 | 609, 786, 6.76 | 533, 662 | 360, 540 |
| D | 835, 1,096, 8.11 | 644, 869, 7.45 | 661, 710 | 493, 577 |
| E | 1,082, 1,251, 9.93 | 713, 1,044, 8.58 | 900, 886 | 521, 622 |
| F | 728, 977, 9.08 | 592, 803, 7.64 | 606, 812 | 440, 555 |
| Today's fullest | 750, 954, 7.61 | 631, 823, 7.24 | 575, 686 | 466, 555 |

## Other movements, today's fullest server, Medium

Most triangles / draw calls.

| | Before | After |
|---|---|---|
| Standing in the lane | 651 / 784 | 595 / 632 |
| Turning round | 597 / 796 | 584 / 654 |
| Walking past the reefs | 731 / 843 | 620 / 733 |
| Swimming away | 630 / 665 | 630 / 546 |
| In your own reef | 445 / 743 | 431 / 580 |

## Graphics levels, today's fullest server

| Level | View | Before: triangles, draw calls | After |
|---|---|---|---|
| Ultra | Home | 904, 1,312, CPU 9.60 | 917, 1,015, CPU 9.25 |
| Ultra | Lane | 825, 1,148 | 823, 851 |
| Ultra | Coming home | 965, 1,279 | 884, 895 |
| High | Most while swimming home | 947, 1,049, CPU 8.04 | 743, 790, CPU 7.73 |
| Low | Home | 667, 486 | 508, 421 |
| Low | Lane | 567, 381 | 454, 326 |
| Low | Coming home | 753, 474 | 526, 341 |

**Ultra is still above 660,000**, on purpose: it shows nearly everything.

## Phones and tablet, EMULATED in Studio

Same PC, only the screen size, touch and graphics level of the device. **These say nothing about the speed of a real phone.**

| Device | Level | View | Before | After |
|---|---|---|---|---|
| Galaxy A06, 705 x 338 | Low | Home | 710, 523 | 538, 438 |
| | | Lane | 616, 390 | 494, 318 |
| | | Coming home | 799, 471 | 562, 386 |
| | | Far end | 870, 465 | 594, 387 |
| | | Most while swimming home | not measured | 649, 390 |
| iPhone 16, 733 x 391 | Low | Home | not measured | 549, 479 |
| | | Most while swimming home | not measured | 645, 432 |
| iPad 10, 1179 x 819 | Medium | Home | not measured | 576, 711 |
| | | Most while swimming home | not measured | 627, 669 |

## Hatching with 40 creatures around, Medium

| Egg | Before: 99% of frames, worst | After |
|---|---|---|
| Shell, Normal | 18.5 ms, 19.3 | 18.7 ms, 19.3 |
| Lunara, Large | 19.1 ms, **62.5** (one frame) | 19.1 ms, 20.1 |
| Tidecrown, Large | not measured | 19.0 ms, 19.4 |

The single slow frame came once, at the first Lunara of a session. It did not come back in one run after the change. That is not proof that it is gone.

## Memory

- **The reef is not why `BaseParts` rose from 132 to 196 MB in 12I.** In a fresh Studio session, with all of 12I's parts, it is 53 to 55 MB, and taking the whole reef out changed it by about 0.1 MB. The higher numbers came from long Studio sessions with many rebuilds.
- **Playing the loop nine times** (steal, swim home, hatch, pick up, put back, refill): objects in the world after rounds 4, 6 and 8 were 16,387 each time.
- **210 times filling and emptying all reefs, 10,080 creatures:** counted over the first 40 rounds, objects were 79,365 every time. Objects held only by scripts stayed at 2,503, then 2,437. `BaseParts` rose slowly to 76 MB and fell back to 61 by itself when Roblox cleaned up. The same for buttons and labels: 126 MB, then 62.
- So creatures, hatches, labels and effects are all given back. **No lasting growth was found.** The rises are rubbish waiting to be collected.
- Studio's total rose from 3,974 to 4,232 MB over about 25 minutes. Most of it is Studio's own. **This has to be repeated in the Roblox app** before anything is promised. Doing that needs a private place to be published, which this task did not allow.
- Script memory of the game: about 10 MB. `ReefDetail` 3.8, `ReefAmbience` 2.4, `ReefLife` 0.4.
- Pictures 84 MB, meshes 12 to 14, animation 14 to 21, sounds 14 to 29, terrain 38.

## What costs the most

Before the change, on Medium with a full server.

| | What | Cost |
|---:|---|---|
| 1 | Creatures | Up to 254,000 triangles on the way home. Their models have no simpler shape |
| 2 | Light net on the sand | 310 to 323 draw calls of about 600 |
| 3 | Sun shadows | About 1.45 ms GPU and 0.67 ms CPU, 3,054 casters |
| 4 | `Route` coral and trees | 65,000 triangles at the heaviest point |
| 5 | Volcano rocks | 59,000 |
| 6 | The two Heartblooms | 47,000 and 28,000 |
| 7 | The tester's own avatar | About 40,000, and up to 197,000 in shadow |
| 8 | Older gilded rock | 34,000 |
| 9 | Guardian nests and their frames | 30,000 and 21,000 |
| 10 | Creature scripts | 1.17 ms a frame with 160 creatures, of 2.2 ms for all scripts |

Why 12I was heavier than 12H: 563 more parts of coral, ledges and corner cliffs (draw calls 478 to 585), and creatures standing in view in the runs that reached 744,000 and 768,000.

Physics 0 to 0.7 ms. Network 0.4 kB a second in and 0.5 out when quiet, about 1 in during a hatch. With 160 creatures after the change: 95 sources of sparks giving 302 a second, 19 animated bodies with 25 movements. **The number of script connections cannot be read from Roblox**, so it is not given; the counts of objects above are the replacement.

## Last check of the finished build

The rule for who is drawn first changed slightly after most of the tables above: the largest on the screen now goes first, not the nearest. The final build was measured again with today's fullest server on Medium, during the recordings:

| | Triangles, most | Draw calls, most | CPU | GPU | Worst frame |
|---|---:|---:|---:|---:|---:|
| Swimming home | 654 | 670 | 7.01 | 5.56 | 19.4 ms |
| Past and through the reefs | 634 | 740 | 7.41 | 5.32 | 20.1 ms |

High, Ultra and tables A to F were not repeated after that small change.

Scripts with 160 creatures, home view: `Collection` **0.91 ms** a frame (1.17 before), `ReefAmbience` 0.28, `ReefEvents` 0.11, `ReefDetail` 0.02.
