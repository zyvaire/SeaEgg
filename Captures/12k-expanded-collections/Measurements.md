# Measurements, Task 12K

24 December 2026. One desktop PC, Roblox Studio, 1920 x 1080, Medium graphics unless noted. Triangles in thousands, CPU and GPU in milliseconds for one frame. Where two numbers stand together they are average / most.

**The crowds are simulated.** `tools/CrowdTest.luau` fills the player's own reef through the real bag and shows creatures with made-up owners in the other seven. They draw exactly like a neighbour's, but there is no second person's network, input or avatar. Two real clients are covered in [Two-Player-Test.md](Two-Player-Test.md).

**Every run held 60 frames a second.** Reefs of six were measured in the same way in 12J.

## One reef, turning round inside it

| Scenario | Triangles | Draw calls | CPU | GPU | 99% of frames within | Worst |
|---|---|---|---:|---:|---:|---:|
| A: 20 small creatures | 361 / 548 | 574 / 695 | 4.65 | 3.96 | 18.4 | 19.1 |
| B and I: 20 mixed, 4 giants | 389 / 587 | 633 / 801 | 5.80 | 4.30 | | 19.8 |
| C: 20 with 7 giants, as many as fit | 414 / 602 | 628 / 744 | 6.16 | 4.33 | 19.0 | 19.4 |
| C: 20 Huge and Titanic, 5 of them giants | 400 / 593 | 590 / 760 | 5.49 | | | 19.0 |

## Eight reefs

| Scenario | View | Triangles | Draw calls | CPU | GPU | Worst |
|---|---|---|---|---:|---:|---:|
| D: 6 each, 16 giants | Swim home | 495 / **657** | 537 / 681 | 6.79 | 4.71 | 20.0 |
| | Turning in own reef | most 676 | most 699 | | | 19.1 |
| | Lane | most 583 | most 633 | | | |
| E: 10 each, 16 giants | Swim home | 508 / **654** | 547 / 714 | 6.73 | 4.69 | 20.1 |
| | Turning in own reef | most 697 | most 764 | | | |
| | Lane | most 633 | most 678 | | | |
| F: 20 each, 32 giants | Swim home | 543 / **677** | 590 / 747 | 8.11 | 4.96 | 20.1 |
| | Turning in own reef | most 800 | most 913 | 8.10 | | 19.6 |
| | Lane | most 675 | most 649 | 8.51 | | |
| Stress: 30 each, 48 giants | Swim home | 563 / 691 | 733 / 942 | 8.46 | | 21.1 |
| | Turning in own reef | most 927 | most 1,127 | 10.15 | | 22.1 |

- On the swim home the aim of 660 is met with 6 and 10 each. **With 20 each it is missed by 17.**
- Turning round inside a full reef goes above 660 already with six each. Nothing near is hidden to improve the number.

## Compared with 12J, swimming home, most triangles / draw calls

| | 12J | 12K |
|---|---|---|
| 8 x 6 | 657 / 680 | 657 / 681 |
| 8 x 10 | 675 / 689 | 654 / 714 |
| 8 x 20 | 667 / 663 | 677 / 747 |

The crowds are not the same: 12K has more giants. Differences of 10 to 20 come from where creatures happen to swim.

## Busy moments

| Scenario | Triangles, most | Draw calls, most | CPU | Worst | Network in / out, kB/s |
|---|---:|---:|---:|---:|---|
| G: 4 neighbours hatch at once, 8 x 20 | 697 | 958 | 8.19 | 20.2 | |
| G: own hatch and 4 others | 697 | 1,011 | 9.53 | 23.1 | 2.2 / |
| H: steal, swim home, into the own reef, 8 x 14 | 696 | 1,833, once at the start | | 20.3 | |
| J: 38 moves in 12 seconds | 331 | 764 | 5.97 | 20.4 | 25.7 / 0.9 |

Network is otherwise 0.4 to 0.6 in and 0.5 out. Physics takes 0 to 0.7 ms.

## Graphics levels, eight reefs of 20

| Level | View | Triangles | Draw calls | CPU | GPU | Worst |
|---|---|---|---|---:|---:|---:|
| Low | Swim home | 449 / 640 | 309 / 432 | 5.48 | 1.11 | 19.6 |
| Low | Turning in own reef | most 690 | | | | |
| Ultra | Swim home | 972 / 1,209 | 786 / 980 | 9.52 | 6.09 | 21.9 |
| Ultra | Turning in own reef | most 1,324 | most 1,218 | | | 23.4 |

## Memory, after all runs with 160 creatures

Studio as a whole 3,474 MB, 82,235 instances. Parts 55.1, meshes 11.9, pictures 68.4, sounds 23.7, animation 17.4, interface 41.8 MB. 163 particle emitters, 91 running.

## Not measured

- **A real phone or tablet.** The phone picture is emulated in Studio and says nothing about speed.
- Script time by itself with 160 creatures. The CPU column includes it. In 12J it was 0.91 ms.
- More than two real players.
- A real controller. Studio sends its buttons as keyboard keys.

## About the pictures and recordings

- Straight from Studio with the game's own camera. No filters, nothing edited.
- Test storage throughout.
- 11 and 14 are single frames of recordings 1b and 5. 15 is an emulated phone.
- In recordings 1a and 5 the test tool steers the diver and a following camera at 26 to 27 studs a second. A real diver swims at 24.
- Recording 1 is in two parts, because Studio stops after 30 seconds. **1a and 1b are two runs:** in 1a the egg is stolen and brought home, in 1b a Large Coral Egg given by the test is placed.
- **Coming back (18, 6a, 6b):** the player was really disconnected and the record written by the game was loaded in a new session. Studio's test storage does not outlive a session, so the record was carried over by hand: the creatures with their spots and values as listed, unpaid Shells left out. All 20 were identical in id, kind, size, mutation, weight, spot, turn and lane.
