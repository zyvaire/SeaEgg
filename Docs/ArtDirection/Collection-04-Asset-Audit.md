# Collection 04: which objects still need artwork

For the artist. Read from the development place on 23 December 2026. **Nothing here was redesigned.** Sizes in studs, X x Y x Z. "Each" is for one copy. There are eight reefs.

Triangles of shapes joined in Studio ("unions") and of plain blocks are counted from their built form and are close, not exact.

**Priority:** P0 very visible and hurts the look. P1 important. P2 later.

## Order of work

| Priority | Object | Main problem |
|---|---|---|
| **P0** | Current trainer tube | Plain blocks, large, in every reef and every wide view |
| **P0** | Gate posts of each reef | Plain blocks at the point every player passes |
| **P0** | Tall red coral for Ember | No model exists. An old small one is enlarged and looks lumpy |
| **P0** | Older cliffs, boulders, islands: colour pictures only | One strong blue band stays |
| **P1** | Name sign | Older style, and 3,000 triangles for a board |
| **P1** | Entrance planting | Smooth pink pipes on pale rock, 7,100 triangles |
| **P1** | Upgrade pad and arrow | Flat disc, plain arrow |
| **P1** | Nest stones, three kinds | Older rocks round the eggs |
| **P1** | Old planting at the reef walls | 18,200 triangles per reef in an older style |
| **P1** | Fence rail | Reads as thin rope from the player's camera |
| P2 | Background cliffs from far | Plain shapes made in Studio |
| P2 | Fence post lantern, safe line, small shells, seaweed, clam, shell gate | Small matters |

Not in the game, so nothing to replace: **shops, egg pedestals, and currency lying in the world.** Shells are a number on screen, and creatures show what they have earned as a label. Eggs lie straight in the nests.

---

## P0

### Current trainer tube

![Trainer tube](Collection-04/trainer-tube.jpg)

| | |
|---|---|
| Now | 113 parts, 111 of them plain blocks and 2 cylinders. No mesh |
| Size | 25.1 x 12.0 x 13.6 |
| Triangles, copies | About 1,524 each, 8 |
| Purpose | Where players train their swimming speed |
| Must have | An opening a diver fits through, 7 or more across. Middle of the base at 0, 0, 0. A place for the small screen. Three arrows that show the direction |
| Depends on | `BaseLayout` station `Trainer`: 34, 0, 126 inside the reef, turned 180°, usable from 18 studs. `BaseStations` measures from an anchor, not from the model |
| At most | 3,000 triangles, 3 meshes: body, clear shell, glowing arrows |
| Problem | Toy-like straight parts beside sculpted coral. It is the largest man-made thing in a reef |

### Gate posts of each reef

![Gate posts](Collection-04/plot-gate.jpg)

| | |
|---|---|
| Now | 14 plain blocks, orange block as lamp |
| Size | 18.3 x 7.5 x 2.3 for the pair |
| Triangles, copies | 168 for the pair, 8 pairs |
| Purpose | Marks the entrance to a player's reef |
| Must have | 14 studs or more free between the posts. A point for the lamp light |
| Depends on | Nothing reads the model. The entrance itself is set in `BaseLayout` |
| At most | 900 triangles for a pair. One post, used twice |
| Problem | Does not match the fence posts or the shell gate |

### Tall red coral for Ember

![Nest](Collection-04/nest-stones.jpg)

| | |
|---|---|
| Now | The old distant coral shape (`StaghornFar`), enlarged to 9 to 14 studs high, coloured 204, 36, 54 |
| Purpose | Frames the Ember Lion as in the approved picture |
| Must have | Foot at 0, 0, 0. Two shapes, about 1 stud high at size 1, used from 9 to 14 studs high |
| Depends on | Nothing. Decoration without collision |
| At most | 1,200 triangles near, 300 far |
| Problem | Lumpy close up. The branching coral of the kit is magenta in its colour picture and cannot be turned red with a colour setting |

### Colour pictures for the older cliffs, boulders and islands

![Boulders](Collection-04/small-rocks.jpg) ![Island](Collection-04/hanging-island.jpg)

The rock already wears the approved slate, terracotta and purple. What is missing is written out in [Cliff-Request.md](Cliff-Request.md#addition-after-task-12i-square-44-and-the-sand-shelves). **No new meshes, only three pictures.**

| Object | Copies | Triangles each |
|---|---|---|
| `Cliff1` to `Cliff8` | 39 | 2,300 to 3,300 |
| `Rock01` to `Rock12` | 329 | 36 to 60 |
| `Island1` to `Island3`, hanging | 8 | 3,300 to 5,500 |

---

## P1

### Name sign

![Name sign](Collection-04/plot-sign.jpg)

| | |
|---|---|
| Now | 8 blocks and the carved coral, a union |
| Size | 11.6 x 7.4 x 1.4 |
| Triangles, copies | About 3,028 each, most of it the carved coral, 8 |
| Must have | A flat face at least 10 x 4 named `SignFace`, for the text. The carved coral as its own mesh named `CoralEmblem` |
| Depends on | `BaseSign` writes the owner's name and picture on `SignFace` and takes `CoralEmblem` and `CoralEmblemFar` away when a reef has an owner. **These names must stay** |
| At most | 900, of which 500 for the emblem |
| Problem | Straight brown boards. Heavy for what it shows |

### Entrance planting

![Entrance planting](Collection-04/entrance-planter.jpg)

| | |
|---|---|
| Now | 8 unions: pale blue rock with pink tubes |
| Triangles, copies | About 7,138 for one reef, 8 reefs |
| Purpose | Softens the entrance |
| Depends on | Nothing |
| At most | 1,500 for one reef |
| Problem | Smooth pipes without colour changes. Large on screen when a player enters |

### Upgrade pad and its arrow

![Upgrade pad](Collection-04/upgrade-pad.jpg)

| | |
|---|---|
| Now | One mesh, 216 triangles. The green arrow is 1 block and 2 wedges |
| Size, copies | 5 x 0.6 x 5, 8 |
| Must have | Flat top, middle at 0, 0, 0. Arrow as its own mesh |
| Depends on | `BaseLayout` station `Upgrade`, usable from 10 studs. The invisible `UpgradeHitbox` (6 x 6 x 6) and the light `PadGlow` stay as they are |
| At most | 600 with arrow |
| Problem | Reads as a button from an older set. The arrow is a bright plain shape |

### Nest stones

![Puffer nest](Collection-04/puffer-nest.jpg)

| | |
|---|---|
| Now | Unions. All nest pieces together: about 91,600 triangles in the main set, not all visible at once |
| Copies | One ring for each of the three guardians |
| Must have | Single stones, 4 to 5 shapes in each kind, flat under side. **Leave the middle free: 9 studs across or more** for the eggs |
| Depends on | Eggs are placed by `EggConfig` around `GuardianAnchor`. The anchor and the eggs do not touch the stones |
| At most | 120 for a stone, 3,000 for a ring |
| Problem | Smooth, older rocks. Wanted: dark basalt for Ember, moon rock for Moon Manta, gold-tinted coral stones for King Puffer |

### Old planting at the reef walls

![Plants](Collection-04/decorative-plants.jpg)

| | |
|---|---|
| Now | 25 unions in each reef, and 48 `ReefGarden` meshes of 1,052 triangles |
| Triangles, copies | About 18,228 of unions for each reef, 8 reefs |
| Depends on | `PlacementRules` reads the folder `Planting` in a reef: **every piece in it blocks the ground for creatures.** New pieces must not cover more ground than the old |
| At most | 5,000 for one reef |
| Problem | Older, smoother style next to the new coral. The best place to save triangles at home |

### Fence rail

![Fence](Collection-04/fence.jpg)

| | |
|---|---|
| Now | Mesh `FenceRails`, 120 triangles |
| Size, copies | 8.1 x 2.3 x 0.7, 496 |
| Must have | Same length and ends, so that it meets the posts |
| Depends on | Nothing reads the model |
| At most | 120. There are 496 of them |
| Problem | Reads as thin rope. Wanted: flat square planks, crossed as in the approved picture |

---

## P2

| Object | Now | Size | Triangles each, copies | At most | Note |
|---|---|---|---|---:|---|
| [Lantern post](Collection-04/lantern-post.jpg) of the fence | Mesh, lamp included | 1.3 x 4.0 x 1.3 | 436, 496 | 300 | Looks right. Lighter would save the most: 496 copies. The light is made by separate invisible parts |
| [Background cliffs](Collection-04/background-cliffs.jpg) seen from far | Simple shapes made in Studio from Bluff1 to 3 | 60 to 100 high | A few hundred, 71 bluffs | 400 | A drawn far version would look better on low graphics |
| [Clam incubator](Collection-04/clam-incubator.jpg) | Mesh | 13.4 x 9.5 x 13.4 | 1,630, 8 | 1,800 | Fits. Station `Incubator`, usable from 18 studs. The shown egg sits 4.6 above its anchor |
| [Shell gate](Collection-04/shell-gate.jpg) | Mesh | 84.7 x 73.3 x 17.1 | 3,644, 1 | 4,000 | Fits. `ReefDetail` looks for the names `ExitArch` and `HomePearl` |
| [Safe line](Collection-04/safe-line.jpg) | 3 plain blocks | 96 x 0.1 x 3.9 | 36, 1 | 200 | A row of small lights or shells would suit it |
| Direction signs | Screen labels: "YOUR REEF" and the egg arrow | | | | Interface, no model |
| Seaweed near King Puffer | Mesh `EmberKelp` | | 540, 3 | 540 | Fits |
| Shells, starfish, clams | Kit meshes | | 456 to 1,212 | 500 | Fit. The clam could be lighter |
| Branching coral, table coral, tube sponge | Kit meshes | | 1,108, 1,496, 324 | 1,000 | Fit. Used the most, so far versions of 200 triangles would help |

## For every new object

- GLB or FBX, one object for each mesh, triangulated, transforms applied, origin where the table says.
- Flat colours from one shared 256 x 256 PNG. No SurfaceAppearance.
- No collision meshes, lights, bones or scripts. We add those.
- A table with the triangles and the outer size of each object.
- Upload only after the owner agrees.

If all P0 and P1 objects stay within these numbers, one reef needs about 18,000 triangles fewer than now.
