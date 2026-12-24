# Sea Egg | Handoff

Current task: 12L, economy and upgrades. Awaiting owner and ChatGPT review. Art direction is not finished.

Available: 16 concept sheets, art direction, four static GLB prototypes, editable Blender scene. Art/15 and Art/16 supersede older plot layouts.

## 12L | Economy, upgrades, first steps · 2026-12-24

Branch `task/12l-economy-progression`. Pull request base: `task/12k-expanded-collections`. Started from **version 291**, which is also the **rollback point**. Saved as **version 308**. Not published, not merged. Use only 291 or 308: the versions between them may hold test tools.

### What changed

- **Shells buy things.** Reef Room 6 to 20 creatures, Swim Speed up to +20%, Carry Strength up to half of the slowdown gone. The server checks every purchase. **Buying works in Studio only.** The clearer names and collecting numbers are not behind that switch.
- **Both stations work**, with one panel for computer, phone and controller.
- **First steps:** eight short steps for new players, can be skipped.
- **Names over creatures:** fewer, clearer, none on top of each other, none while placing or hatching.
- **Collecting:** shows what is waiting and adds up quick collections.
- **Saving:** levels and steps are in the same record as the Shells. The save version did not change.
- **Not changed:** creature income, multipliers, chances, guardians, art, light, map. Nothing was uploaded.
- **Documents:** [how it works](Docs/Economy/Progression.md), [prices](Docs/Economy/Upgrade-Prices.md), [simulation](Docs/Economy/Balance-Simulation.md), [art needed](Docs/ArtDirection/Upgrade-Station-Requirements.md).

Changed scripts: listed in [INSTALL.md](src/INSTALL.md) under Task 12L.

### Observed

- A first player without gifts bought the first upgrade after **3:00**, 3:46 and 4:16. A script steered.
- 60 frames a second in every run. Eight reefs of 20: 676,000 triangles and 768 draw calls on the swim home, as in 12K.
- With a Titanic egg and no upgrades, Ember Lion is escaped, King Puffer and Moon Manta catch the diver. With everything bought all three are escaped.

### Simulated, not real players

- First upgrade after 2.8 to 6.5 minutes. First extra room after 8.3 to 18.7.
- Everything bought after 1.6 to 3.6 hours, 8.7 for an unlucky player.

### Tests

| Check | Result |
|---|---|
| `TestProgression`, two real clients | 33 of 33 |
| `TestTwoCollections`, two real clients | All passed |
| `TestTwoPlayers`, two real clients | 26 of 26 on the second run; the first had 1 failure while the computer was busy |
| `TestPlayerData`, `TestReefLayouts`, `CheckReefRoutes` | 51 of 51, PASS, PASS |
| Studio scripts equal to the repository | 151 of 151 |

[All numbers and limits](Captures/12l-economy-progression/Measurements.md), [pictures and recordings](Captures/12l-economy-progression).

### Still open

- The bag of 40 fills after 1.4 to 3.1 hours (simulated) and creatures cannot be sold or let go. Collecting then stops.
- Everything is bought within a few hours. After that Shells have no use.
- The Beginner gets the first extra room after 18.7 minutes. The aim was 15.
- With everything bought, King Puffer and Moon Manta stay about 30 studs behind.
- Eight reefs of 20 are still 16,000 triangles over the aim.
- Icons are words for now.

### Not tested, needs a person or real equipment

A real phone or tablet, a real controller, saving upgrades to the real data store, more than two real players, hours of real play.

**Next task:** the owner and ChatGPT review the prices and decide what a full bag should lead to.

## 12K | Larger collections, free placement · 2026-12-24

Branch `task/12k-expanded-collections`. Pull request base: `task/12j-performance-scalability`. Started from **version 280**, which is also the **rollback point**. Saved as **version 291**. Not published, not merged. Use only 280 or 291: the versions between them may hold test tools.

### What changed

- **Capacity:** new `ReefCapacity`. Real players still get **6**. Studio gets **20**, up to 30 for stress tests. One switch goes back.
- **Room:** each creature takes its real width and length, and turns with it. More fit, and they still do not touch.
- **Placing:** a see-through preview of the real model, an outline that fits its body, an arrow for its front, turn, cancel, and the reason when a spot is refused.
- **Moving** a placed creature directly, also with a full bag. New RemoteFunction `MoveCreature`; the server checks everything again. Storing while moving.
- **Crowds:** one prompt, for the creature pointed at.
- **Light art:** `<Name>_Medium` and `<Name>_Far` are used as soon as they exist. None exists yet.
- **Not changed:** income, multipliers, chances, offline income, the save format, art, light, environment. Nothing was uploaded.
- **Documents:** [capacity](Docs/Architecture/Collection-Capacity.md), [economy](Docs/Architecture/Collection-Economy-Impact.md), [light art needed](Docs/ArtDirection/Creature-LOD-Requirements.md).

Changed scripts: `CreatureConfig`, `ItemModels`, `Items`, `PlacementRules`, `ReefCapacity` (new), `ReefConfig`, `CreatureService`, `InventoryService`, `PlacementService`, `CollectRings`, `CreatureView`, `Hotbar`, `Placement`, the start script of `Collection`, `ExoticView`, `ExoticTypes`, `Lunara`, `LunaraBody`, `Plain`, `Riftfang`, `Tidecrown`, `Veilwing`. Tests: `CrowdTest`, `TestReefLayouts`, `TestTwoPlayers`, `TestTwoCollections` (new).

### Observed

One desktop PC, Medium, **simulated crowds**, 60 frames a second in every run. Swimming home, most triangles / draw calls:

| | |
|---|---:|
| 8 reefs, 6 each | 657,000 / 681 |
| 8 reefs, 10 each | 654,000 / 714 |
| 8 reefs, 20 each | 677,000 / 747 |
| 8 reefs, 30 each, stress only | 691,000 / 942 |

Income with 20 places against 6, simulated: the same for a beginner, +38% after 40 eggs, +84% after 500.

[All numbers](Captures/12k-expanded-collections/Measurements.md), [18 pictures and 8 clips](Captures/12k-expanded-collections).

### Tests

| Check | Result |
|---|---|
| Two real clients, full reefs, test storage | [18 of 18](Captures/12k-expanded-collections/Two-Player-Test.md) |
| `TestReefLayouts` 3,300 reefs, `TestPlayerData`, `CheckReefRoutes` | PASS, 51 of 51, PASS |
| Leave with 20, come back | 20 of 20 identical |
| Prompt for the creature pointed at, reef of 20 | 20 of 20 |
| Drag, turn, place on an emulated phone | Pass |
| Studio scripts equal to the repository | 144 of 144 |

### Still open

- 8 reefs of 20 are 17,000 triangles over the aim on the swim home, and turning round inside a full reef reaches 800,000. The light creature art is the way to fix this.
- Only 2 to 4 Titanic giants fit in one reef. The water runs out, not the sand.
- Shells buy nothing yet, so the right price of extra places cannot be judged.
- The preview of a small Silver Tidecrown looks nearly solid.
- `TestTwoPlayers` got one line (limit 6) and was not run again.

### Not tested

A real phone or tablet, a real controller, memory in the Roblox app, more than two real players, real saving, sound by ear.

**Next task:** the owner and ChatGPT decide the limit for real players (recommended: 10 first, 20 once the light creature art is in).

## 12J | Speed and scale · 2026-12-24

Branch `task/12j-performance-scalability`. Pull request base: `task/12i-environment-completion`. Started from **version 261**, which is also the **rollback point**. Saved as **version 280**. Not published, not merged. Use only 261 or 280: the versions between them were made while testing and may hold test tools.

### What changed

- **Creatures by distance.** New `CreatureDetail`. Near ones look and move as before. Further away they move less often, then lose shadow and small effects, then fade out. Your own come first. Guardians, carried eggs and anything close enough to use are never touched. Ownership, income and rarity stay on the server, unchanged.
- **One graphics level for everything.** New `GraphicsLevel` with Low, Medium, High and Ultra.
- **Light on the sand** needs far fewer draw calls and looks the same.
- **Rainbow creatures** change colour 15 times a second, not every frame.
- **Test tools:** `CrowdTest`, `TestTwoPlayers`, `RemoveCrowdTest`. They refuse to run outside Studio, the development place and test storage. They are not in the saved place.
- **Documents:** [growing to 15 biomes](Docs/Architecture/Biome-Scalability.md), [Blender budgets](Docs/ArtDirection/Blender-Performance-Budgets.md).

Changed scripts: `CreatureView`, `ExoticView`, `MutationFx`, `ReefAmbience`, `ReefDetail`, `ReefEvents`, `ReefGarden`, `ReefLife`, `ReefSunlight`. No server script, art, upload or saved data changed.

### Observed

Swimming home on Medium, one desktop PC in Studio. The crowds are **simulated**. Most triangles / most draw calls:

| | Before | After |
|---|---:|---:|
| Nobody home | 652,000 / 724 | 651,000 / 599 |
| Fullest server the game allows: 8 reefs, 6 each, 16 giants | 906,000 / 808 | **657,000 / 680** |
| 8 reefs, 10 each | 987,000 / 833 | 675,000 / 689 |
| 8 reefs, 20 each | 1,229,000 / 960 | 667,000 / 663 |

- 60 frames a second in every run. Worst frame 21 ms.
- Fullest server on High: 947,000 to 743,000. Ultra: up to 917,000, on purpose.
- Memory: no lasting growth after 9 full loops and 10,080 creatures placed and removed. The rise from 132 to 196 MB in 12I came from long Studio sessions, not from the reef.
- [All numbers](Captures/12j-performance-scalability/Measurements.md), [16 picture boards and 6 recordings](Captures/12j-performance-scalability).

### Tests

| Check | Result |
|---|---|
| Two real clients, test storage | [26 of 26](Captures/12j-performance-scalability/Two-Player-Test.md) |
| `CheckReefRoutes`, `TestPlayerData`, `TestReefLayouts` | PASS, 51 of 51, PASS |
| Touch: steal, place, hatch, collect on emulated phones and tablet | Pass |
| Script errors | 0 |

### Still open

- Reefs with 10 or 20 creatures go up to 15,000 triangles over the target. The game allows six.
- With a full server only about 3,000 triangles are free. New art has to replace weight.
- Far giants fade out on Low, Medium and High, because there is no lighter model. The light versions are requested in the Blender document.
- Low reaches 599,000 on the way home. The aim is 500,000.
- One slow frame of 62.5 ms was seen once, at the first Lunara hatch before the change. It did not come back.
- In the boards creatures swim, so they stand in different places. The Heartbloom board shows empty reefs, because a giant blocked the view, and its left picture is from 12I.

### Not tested

A real phone or tablet, memory in the Roblox app, more than two real players, real saving, gamepad, sound by ear.

**Was proposed next:** measure on a real phone. This needs the owner to allow a private publish of the development place first, because a phone cannot open a version that is only saved.

## 12I | Environment completion, speed and polish · 2026-12-23

Branch `task/12i-environment-completion`. Pull request base: `task/12h-reef-cliffs`. Started from **version 245**, which is also the **rollback point**. Saved as **version 261**. Not published, not merged. The look awaits the owner's approval, and **it does not match the references yet**.

### What changed

- **Colours.** The approved slate, terracotta and purple now also dress the 39 older cliffs, the arches, 329 boulders and 8 hanging islands. Shared pictures were not changed and nothing was uploaded. `Tool.Stone = false` builds the old rock.
- **Swim home.** Each far cliff turns into a simple shape in its own colours, one cliff at a time. Small growth is drawn less far. Heartbloom is always drawn.
- **Sunlight on the sand** is back, in warm colours, and fades with distance.
- **Home:** closed corners, coral in groups of different heights along walls, fences and gate, low rock beside the gate.
- **Route:** coral and vines on bare rock, coral at the feet of the arch, no more white shelves like snow.
- **Nests:** red coral and dark stones for Ember; small crystals, darker stones and slow sparks for the Moon Manta; higher gold and seaweed for King Puffer. Guardians, eggs and their rules are the same.
- **For the artist:** [Heartbloom 04B](Docs/ArtDirection/Heartbloom-04B-Requirements.md), [Collection 04](Docs/ArtDirection/Collection-04-Asset-Audit.md), and squares 44, 48 and 52 in [Cliff-Request](Docs/ArtDirection/Cliff-Request.md). Heartbloom itself is unchanged.

Changed: `tools/BuildReefArt.luau`, `tools/BuildHabitats.luau`, `ReefDetail`, `ReefAmbience`, `ReefSunlight`, `ReefLifeConfig`. The reef has 1,923 parts (1,360 before). The new ones are not solid, not inside a player's reef and not in the free lane.

### Observed: swimming home

Same camera on the lane, looking home, Medium (10), 1920 x 1080. Thousands of triangles:

| Distance along the route (z) | 860 | 830 | 800 | 770 | 740 | 720 | 700 | 660 | 620 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Version 245 | 991 | 1,008 | 992 | 931 | 773 | 725 | 642 | 486 | 557 |
| Version 261 | 604 | 621 | 640 | 624 | 515 | 487 | 444 | 390 | 406 |

- Highest found: **647,000** standing still (z 785) and **653,000** while swimming. The limit of 660,000 is met on Medium. The stretch target of 600,000 is met only from about z 760 onward.
- With **six creatures at home**, among them a Large Veilwing and a Golden Tidecrown, one swim showed a peak of 768,000 at its very start, just after a jump to that place. This was before the last trim, and it was not measured again.
- Frames while swimming: half within 16.7 ms, 99% within 18.2 ms, worst 19.0 ms.

### Observed: speed

CPU / GPU ms, draw calls, triangles in thousands. GPU time differs between sessions, so small differences mean nothing.

| View | Graphics | Version 245 | Version 261 |
|---|---|---|---|
| Home | Medium | 5.95 / 4.01, 537, 550 | 6.31 / 2.43, 613, 552 |
| Spawn | Medium | 5.66 / 4.10, 399, 432 | 6.13 / 2.33, 548, 480 |
| Entrance | Medium | 5.29 / 4.81, 530, 602 | 6.30 / 2.55, 651, 576 |
| Swim out | Medium | 5.13 / 4.79, 491, 489 | 6.33 / 2.70, 583, 481 |
| Under the arch | Medium | 5.46 / 5.07, 373, 488 | 6.88 / 2.76, 438, 388 |
| Swim home | Medium | 5.65 / 5.11, 478, 683 | 6.96 / 2.92, 585, 474 |
| Swim home, further out | Medium | 5.80 / 5.77, 576, 883 | 7.15 / 3.48, 682, 567 |
| Ember Lion | Medium | 5.44 / 5.29, 459, 397 | 6.41 / 3.08, 593, 395 |
| Moon Manta | Medium | 5.10 / 3.00, 327, 188 | 6.04 / 2.74, 429, 182 |
| King Puffer | Medium | 5.08 / 3.80, 393, 410 | 6.31 / 2.68, 509, 397 |
| Home | Lowest | not kept, 252, 353 | 4.80 / 1.06, 215, 351 |
| Swim home | Lowest | not kept, 241, 529 | 5.53 / 1.23, 273, 409 |
| Swim home, further out | Lowest | not kept, 305, 678 | 5.24 / 1.13, 338, 506 |
| Home | Highest | 7.06 / 6.38, 820, 759 | 8.97 / 5.02, 1,035, 743 |
| Swim home, further out | Highest | 7.08 / 7.06, 856, 1,048 | 9.35 / 5.13, 1,107, 744 |

- All views ran at 60 frames a second. The slowest 1% of frames stayed under 20 ms.
- **Draw calls rose by 14 to 37% on Medium**, and processor time by 0.4 to 1.4 ms, because there are more pieces.
- **Highest graphics** still draws up to 744,000 triangles on the way home. The limit was set for normal play.
- Phone emulation (Galaxy A16), before the last trim: 422,000 swimming home (613,000 before), 555,000 further out (788,000).

### Observed: memory

- The part that belongs to the reef, `BaseParts`, rose from **132 to 196 MB**. Meshes and textures stayed the same (41 and 80 MB).
- The total is not a fair comparison: 2,960 to 3,436 MB for version 245, 4,071 to 4,090 MB late in the same Studio session, 4,626 MB right after opening version 260 again. Most of it is not in any group we can tie to the reef. **The rise in the total is not explained.** It should be measured in the Roblox app.

### Observed: light

Average brightness over 14 views is 0.3% below version 245. Largest differences: under the arch 8% darker, Moon Manta 5% darker, because white stone and pale rock became darker. The sky, fog and water were not changed.

### Tests

The automatic checks and play tests ran before the last trim of drawing distances. That trim changes no part, position or script used in play.

| Check | Result |
|---|---|
| `CheckReefRoutes` on a Play server | PASS, 14,400 samples |
| `TestPlayerData` | 51 of 51 |
| `TestReefLayouts`, 3 x 1,000 reefs | PASS |
| Steal and return from Ember, Puffer and Moon | Egg saved at home each time |
| Titanic Riftfang egg, carried slower | Home in 16.7 s, saved |
| Caught by the guardian | Egg lost, bag unchanged, diver back home |
| Hatch, pick up, put back, collect shells | Pass. Worst frame in a hatch 20 ms |
| Two players: same egg, other's eggs, two hatches, one leaves | Pass, 0 errors, no camera taken over |
| Four repaired Veilwing skins | Shown correctly |
| Keyboard, and touch buttons in the phone emulator | Work |
| Script errors in one-player sessions | 0 |
| Economy, prices, rarity, chances, guardians, speeds, saved data | Not touched |

Saving was tested with test storage only.

### Three looks at the pictures

1. Open corners at home, magenta coral at Ember, bright mounds. Repaired.
2. White shelves, thin lines of coral at the fences, lumps, orange coral. Repaired.
3. Lowest, highest and phone: a bare blue mound beside the gate. Repaired.

[19 comparison boards](Captures/12i-environment-completion/boards) and [5 recordings](Captures/12i-environment-completion/recordings). Left is concept art, not the game. The phone board was taken before the last trim. In the populated board the creatures stand in different places.

### Still different from the references

- Heartbloom: flat canopy, thick trunk, small heart, blue ledge. Waits for the new model.
- The light is darker and bluer than in the art, on purpose.
- One blue band stays in the older rock until square 44 is delivered.
- Far trees make the skyline mostly pink.
- The red coral at Ember looks lumpy close up.
- Trainer tubes, gate posts, signs and planters are still the old ones.
- The middle of each home reef is open sand, which players need for creatures.
- On the lowest graphics the light on the sand ends visibly near the player, and the corners of the water walls show.

### Not tested

A real phone, sound by ear, leaving and rejoining on this build, a full server of eight.


## 12H | Reef cliffs in slate, terracotta and purple · 2026-12-23

Branch `task/12h-reef-cliffs`. Pull request base: `task/12g-ocean-overhaul`. Started from **version 241**, which is also the **rollback point**. Place saved as **version 243**, and as **version 245** with the skin packs. Not published, not merged. The art awaits the owner's approval.

### What changed

- The 58 large cliffs (`Bluff1` to `Bluff3`) wear the three palettes of `Art/Cliffs-04`: **26 slate, 17 terracotta, 15 purple** (45, 29 and 26%). Only `tools/BuildReefArt.luau` changed.
- The order is fixed. No two next to each other in a row are alike. Slate stands behind Heartbloom, most terracotta along the way out, most purple in the tall and far rows.
- Each rock keeps its first picture in the attribute `FirstTexture`. `Tool.Cliffs = false` builds the blue rock again. A palette that cannot be loaded leaves that rock blue, and the builder's report says so.
- Uploaded once each, to the place owner's account, as approved: Slate `95167332517069`, Terracotta `84480342509124`, Purple `125522873827764`.
- Light, water, game scripts, sizes, places, collision, shadows and drawing distances are those of version 241. A checksum over all 1,360 parts is the same before and after, and two builds in a row gave the same rock.

### Observed: the look

Pictures were taken in Play mode with the old and the new rock swapped in the same session, from the same camera.

- Tops are warm sandstone, no longer white. Pink trees and coral on the cliffs kept their colour.
- The picture is as dark as version 241: 0.7% darker on average over 22 views.
- The change is clear close up and along the way out. **From far away the water still turns most cliffs blue-violet**, so the wide home view differs less than the artist's picture. The light was not changed to make up for it, as instructed.

### Observed: speed

Old and new rock swapped back and forth in one session, three times each per view, desktop 1920 x 1080. CPU / GPU ms, draw calls:

| View | Graphics | Old rock | New rock |
|---|---|---|---|
| Home | Medium (10) | 6.11 / 4.56, 539 | 6.14 / 4.65, 536 |
| Home with Veilwing | Medium | 6.02 / 3.86, 443 | 6.01 / 3.67, 448 |
| Lane | Medium | 5.63 / 4.26, 427 | 5.64 / 4.34, 433 |
| Swim out | Medium | 5.20 / 2.82, 482 | 5.10 / 3.00, 484 |
| Swim home | Medium | 5.64 / 5.77, 465 | 5.62 / 5.20, 475 |
| Ember Lion | Medium | 5.30 / 5.46, 462 | 5.30 / 5.38, 464 |
| Moon Manta | Medium | 5.05 / 4.55, 334 | 5.04 / 4.72, 338 |
| King Puffer | Medium | 5.10 / 4.75, 388 | 5.09 / 4.97, 389 |
| Whole reef from above | Medium | 5.07 / 4.41, 351 | 5.18 / 4.63, 356 |
| Heartbloom | Medium | 4.87 / 4.08, 347 | 4.88 / 4.24, 347 |
| Home | Lowest (1) | 4.85 / 2.42, 245 | 4.94 / 1.98, 245 |
| Swim home | Lowest | 4.60 / 2.60, 238 | 4.62 / 2.55, 244 |
| Home | Highest (21) | 7.35 / 6.63, 787 | 7.32 / 6.82, 789 |
| Swim home | Highest | 7.11 / 6.84, 667 | 7.01 / 6.84, 675 |

Triangles are the same. All views ran at 60 frames a second; the slowest 1% of frames stayed under 20 ms. **The new rock costs up to 10 draw calls and nothing else that can be measured.**

### Task 12G's open questions

- **Two-player errors: read, and not from our scripts.** All of them say `Failed to upload TexturePack ... 429 Rate limit exceeded`. Studio tries to pack creature skins (SurfaceAppearances) when a test starts. The server and both clients each try, and Roblox refuses. A normal one-player session logged no errors. The game rules all held in the repeat test: one player gets the egg, others' eggs and creatures stay theirs, both hatch at once (worst frames 23 and 25 ms), a player who leaves leaves nothing behind.
- **Repaired, with the owner's approval.** Only four of the 35 skins had no saved pack: the `Veil` of the Diamond, Silver, Rainbow and Abyssal Veilwing. Studio made one for each in Edit mode, uploaded to the owner's account: `122110408925008`, `75781220998510`, `118534184422200`, `108040775033467`. All 35 now have one. Two more two-player runs with these four colours shown and two hatches each: **no errors on either client or the server**. The four skins were looked at in Play and show correctly (`Captures/12h-reef-cliffs/veilwing-packed-skins.jpg`). A published game has not been tested.
- **"ContentId ... failed" warnings:** false alarms for the pictures checked. The same pictures loaded when shown.
- **Memory:** fresh sessions measured 3,427 MB with the old rock and 3,351, 3,383 and 3,411 MB with the new. The 3,759 MB reported for version 241 came late in a long Studio session. The same reef in a fresh one is **below** the 3,480 MB noted for version 231, so 12G's rise was mostly or wholly Studio. Version 231 itself was not measured again.
- **GPU time** differs a lot between sessions for the same picture (swim home 2.5 ms in 12G, 5.2 to 5.8 now). Only numbers swapped within one session can be compared.
- **Swim home, 734,000 triangles, is still over our limit of 660,000.** The home cliffs make 247,000 of them, mostly far behind the arch. Drawing them later would solve it. Drawing distances were to stay as they are in this task, so nothing was changed.

### Tests

| Check | Result |
|---|---|
| `CheckReefRoutes`, `TestPlayerData`, `TestReefLayouts` (3 x 1,000) on a Play server | PASS, 51 of 51, PASS |
| Two clients, Mock storage | As above |
| Rebuild twice | Same rock, same parts |
| Script copies | `BuildReefArt` changed, all others as in 12G |

A first run of the three checks in Edit mode failed, because Edit keeps old copies of modules. They must run on a Play server.

### Still different from the references

- **The cliffs at the arch and in the deep reef are still blue with white tops.** They are the older `Cliff1` to `Cliff8`, 26 copies, left alone as instructed. Their file was now checked: they use the same rock squares plus square 44 (#7480EC). With the present palettes one thin band would stay blue.
- The hanging islands and small boulders are blue too.
- Everything listed under 12G about Heartbloom, Ember, trainer tubes and signs.

### Not tested

Physical phones, sound by ear, leaving and rejoining on this build. Phone emulators were not run again.

The older cliffs were given these palettes in 12I. Square 44 is still open.

## 12G | Ocean and atmosphere overhaul · 2026-12-23

Branch `task/12g-ocean-overhaul`. Pull request base: `task/12f-environment-quality`. Started from **version 231**, which is also the **rollback point**. Place saved as **version 241**. Not published, not merged. The art direction is **not** declared finished, and the reference pictures are **not** fully matched.

### Files changed

| Path | Change |
|---|---|
| `ReefLifeConfig` | Darker, bluer water for home, reef and deep end; own mood for each guardian; more bubble rocks; a quiet sound bed at Heartbloom |
| `ReefSunlight` | Rewritten: 19 to 20 places, each with one broad and 2 to 3 narrow shafts, one common slant |
| `ReefAmbience` | Rippling surface, softer and patchy sand light that fades under rock and in the deep, a top quality level |
| `ReefLife` | Slow change in sunlight, falling petals, rare plankton, glow of the heart, far water |
| `ReefDetail` | The top quality level |
| `tools/BuildHabitats` | Light, sand and surface values; the far walls of water lean outward |
| `tools/BuildReefArt` | Larger Heartbloom with its own light and smaller trees round it, stepped cliffs, giant far bluffs, more Ember, Moon and Puffer pieces, coral at the lane corners |
| `tools/ReefTerrain09B` | Midnight blue ground round the Moon Manta |

No server script, saved data, price, chance, speed or creature changed. Nothing was uploaded.

### Light settings

| | Home | Reef | Deep end | Ember | Puffer | Moon |
|---|---|---|---|---|---|---|
| Sun brightness | 2.45 | 2.5 | 2.4 | 2.25 | 2.6 | 1.65 |
| Air colour | 22,113,167 | 26,123,177 | 20,92,158 | 24,66,128 | 18,104,142 | 24,54,138 |
| Air decay | 7,53,119 | 9,65,134 | 7,39,105 | 16,20,72 | 6,50,104 | 14,14,78 |
| Air density | 0.335 | 0.35 | 0.38 | 0.36 | 0.34 | 0.39 |
| Ambient | 83,96,132 | 84,97,135 | 79,93,135 | 92,76,104 | 92,96,118 | 64,68,130 |
| Outdoor ambient | 111,122,153 | 111,120,155 | 103,116,153 | 118,98,122 | 120,118,132 | 80,86,148 |
| Tint | 244,249,255 | 245,250,255 | 232,243,255 | 255,243,232 | 255,249,234 | 238,238,255 |

Everywhere: exposure -0.08, shadow softness 0.24, haze 1.65, glare 0.12, contrast 0.11, saturation 0.055, colour brightness -0.015, bloom 0.18 / 24 / 1.15. The sun also drifts by up to 5% very slowly.

### Observed results

All in Studio, with Mock storage unless stated.

| Check | Result |
|---|---|
| Brightness against version 231, 23 fixed views | 17.5% darker on average. The usual home camera 18%, the reef route 13 to 16%, King Puffer 11%, Moon Manta 18%, looking up 23 to 27%. The plot view in that average was a wrong frame, so read it as about 17% |
| Light comparison, same camera | B 10%, C 15% and D 22% darker (18% and 25% were asked for). The final setting lies between B and C: 12% in that view |
| Titanic Veilwing egg home from Ember, Puffer, Moon | 12.8, 12.4 and 16.0 s, always stored. The Ember swim ended 30 studs further than in 12F; to the 12F end point an ordinary egg took 11.4 s |
| Staying at the nest: Ember, Puffer, Moon | Egg lost after 2.7, 2.0 and 1.5 s (12F: 2.7, 2.0, 1.6) |
| Two clients | One gets the egg; the other cannot hatch or pick up what is not theirs; both hatch at once, worst frames 20 and 21 ms; leaving mid-hatch leaves nothing behind. The test clients logged 2 and 4 error lines that were not read |
| Hatches: Large twice, then Titanic | Worst frames 20.5, 20.6 and 20.4 ms. The very first one after a graphics change showed a single 55 ms frame |
| Place, pick up, collect Shells | Works |
| `TestPlayerData` / `TestReefLayouts` / `CheckReefRoutes` | 51 of 51 / PASS / PASS |
| `CheckExoticStorage` | **Real development store**, own test key, removed after: PASS |
| Touch buttons, stealing and swimming home | Work on the iPhone 7 emulator |
| Script copies | Every live script matches this branch |

Desktop, 1920 x 1080, quality 10, same views, both measured this session. CPU / GPU ms, draw calls, triangles:

| View | Version 231 | New |
|---|---|---|
| Home, player camera | 6.48 / 1.69, 578, 590k | 6.90 / 1.73, 521, 566k |
| Home with Veilwing | 6.39 / 1.52, 487, 549k | 6.68 / 1.84, 433, 524k |
| Lane | 5.86 / 1.50, 474, 527k | 6.42 / 1.65, 427, 555k |
| Swim out | 5.46 / 1.70, 528, 473k | 5.99 / 1.89, 488, 488k |
| Swim home | 5.99 / 2.28, 470, 655k | 6.32 / 2.48, 463, **732k** |
| Ember Lion | 5.58 / 1.98, 460, 383k | 5.79 / 2.28, 457, 400k |
| Moon Manta | 5.59 / 1.71, 347, 194k | 5.96 / 1.64, 326, 189k |
| King Puffer | 5.59 / 1.85, 385, 392k | 5.05 / 2.50, 389, 410k |
| Whole reef from above | 5.64 / 1.72, 433, 540k | 5.26 / 2.57, 368, 565k |
| Heartbloom | 5.25 / 1.30, 380, 307k | 4.91 / 2.56, 342, 385k |
| Memory | 3,480 MB | 3,759 MB |

Every view kept 60 frames a second; the slowest 1% of frames stayed under 20 ms. **Swimming home draws more than the 660,000 triangles our standard allows**, by about 70,000 on Medium and 170,000 on Ultra. **Memory did not come down.** Meshes, textures and terrain together take about 165 MB of it; most of the rest is Studio itself, and it grows with each play session, so the two totals were not taken under equal conditions. How much this task added was not separated out. GPU readings moved between 1.7 and 4.4 ms for the same picture during the session, probably because of other programs on this PC.

The four levels, CPU / GPU ms and triangles:

| View | Low (1) | Medium (10) | High (14) | Ultra (21) | iPhone 7 emulator, low | Galaxy A16 emulator, lowest |
|---|---|---|---|---|---|---|
| Home | 5.81 / 1.00, 361k | 6.90 / 1.73, 566k | 6.77 / 3.30, 615k | 7.31 / 5.43, 781k | 5.98 / 0.88 | 5.75 / 0.82 |
| Swim out | 4.91 / 0.99, 445k | 5.99 / 1.89, 488k | 7.14 / 4.00, 526k | 6.83 / 5.82, 596k | 4.68 / 0.69 | 4.80 / 0.56 |
| Swim home | 5.22 / 1.22, 547k | 6.32 / 2.48, 732k | 7.27 / 4.30, 743k | 7.43 / 5.68, 828k | 5.34 / 0.94 | 5.22 / 0.81 |
| Moon Manta | 4.56 / 1.15, 184k | 5.96 / 1.64, 189k | 6.53 / 3.29, 193k | 5.94 / 3.86, 207k | 4.66 / 0.70 | 4.65 / 0.59 |

The numbers in brackets are Studio's own quality steps, 1 to 21. Step 10 is what earlier tasks called "quality 10"; in the game's own setting that is level 5, so all earlier desktop numbers were for Medium. **An emulator uses this PC's processor and does not show how a real phone will run.**

### Differences from the reference pictures that remain

- The cliffs are still strong blue with white tops. The reference has slate, terracotta and purple. A plain colour setting does not tint them, but a new palette picture does (tested after version 241). The request is in `Docs/ArtDirection/Cliff-Request.md`.
- The home cliffs are lower and look more alike than in the reference, and the open sand still takes up much of the picture. It has to stay clear for creatures.
- Heartbloom is about a third of the picture height by calculation from the Veilwing camera. The crown is flat and blocky where the reference is round and full, with thinner roots.
- Ember has less tall coral close to the camera than the reference. The old rocks round the nest remain.
- Trainer tubes, upgrade pads, signs and lantern posts are still the older models.
- On Low the heart of the tree is dull gold, because Roblox leaves out its light. On the lowest step the far cliffs past 500 studs are missing; plain dark water stands there instead.
- A hanging island blocks part of the view from above, and one tree crown fills a corner of the sun shaft picture.
- Small pieces under about 6 studs have no shadow of their own.

### Not tested

Physical phones. Listening to sound: the new Heartbloom sound bed and every other sound need a person to listen. Leaving and rejoining on this build.

**Decision, 2026-12-23:** the owner chose the recoloured cliffs as the next art job.

The palettes were delivered and installed in 12H.

## 12F | Environment quality correction · 2026-12-23

Branch `task/12f-environment-quality`. Pull request base: `task/12b2-12e-visual-overhaul`. Place saved as **version 231**. **Version 219 is the rollback point.** Not published, not merged. The art direction is **not** declared finished.

### Files changed

| Path | Change |
|---|---|
| `Art/Habitats-03` (new) | Official art, copied unchanged from 8cde600 |
| `Models/Habitats03` (new) | The exact file uploaded, once |
| `tools/HabitatShape`, `BuildHabitats` (new) | Templates, new fences, clams and gate on the live reefs, light and sand |
| `tools/BuildReefArt` | New layout: stepped skyline, larger and nearer Heartbloom, denser route, volcano, gold and ice; distance limits |
| `ReefSunlight` (new) | Slanted sun rays, fewer on phones and low graphics |
| `ReefLifeConfig`, `ReefAmbience`, `ReefLife`, `ReefEvents`, `ReefDetail` | Deeper water, stronger light net on the sand, vent bubbles, open clams, distance swaps |
| `tools/ReefTerrain09B` | Ember sand colour |

No server script, saved data, price or creature changed.

### Observed results

All in Studio, with Mock storage unless stated.

| Check | Result |
|---|---|
| Titanic Veilwing egg from Ember Lion, through both arches, home | Stored in 11.8 s |
| Titanic Veilwing egg from King Puffer and Moon Manta | Home in 11.9 and 15.4 s |
| Staying at the nest: Ember, Puffer, Moon | Egg lost after 2.7, 2.0 and 1.6 s |
| Two clients | One gets the egg; the other cannot hatch or pick up what is not theirs; both hatch at once, worst frames 25 and 27 ms; a player leaving mid-hatch leaves nothing behind |
| Hatches alone: Large Normal, then Titanic Diamond | Worst frame since the previous reading 20.1 ms |
| `TestPlayerData` / `TestReefLayouts` / `CheckReefRoutes` | 51 of 51 / PASS / PASS |
| `CheckExoticStorage` | **Real development store**, own test key, removed after: PASS |
| Fish against rock | At least 5.5 studs from solid boxes |
| Script copies | Every live script matches this branch |

Desktop, 1920 x 1080, quality 10, same views. CPU / GPU ms, draw calls, triangles:

| View | Version 219 | New |
|---|---|---|
| Spawn | 5.12 / 3.15, 541, 765k | 6.30 / 1.78, 510, 569k |
| Home, player camera | 5.06 / 3.58, 568, 764k | 6.99 / 2.02, 580, 590k |
| Gate | 5.04 / 4.79, 510, 628k | 5.37 / 2.03, 530, 507k |
| Swim out | 4.97 / 4.27, 546, 541k | 5.48 / 1.82, 528, 474k |
| Swim home | 5.48 / 5.14, 508, 490k | 6.17 / 2.55, 471, **655k** |
| Ember Lion | 5.07 / 4.49, 463, 344k | 5.59 / 2.66, 457, **383k** |
| Moon Manta | 4.85 / 4.03, 394, 189k | 5.12 / 2.38, 356, 196k |
| King Puffer | 4.97 / 4.90, 414, 389k | 5.26 / 2.58, 396, 391k |
| Four Veilwings at home | 7.42 / 3.42 | 6.98 / 1.65 |
| Memory | 3,148 MB | 3,670 MB |

Other settings, new version, CPU / GPU ms:

| View | Medium | Low | iPhone 7 emulator, low | Galaxy A16 emulator, low | iPad emulator, medium |
|---|---|---|---|---|---|
| Spawn | 5.73 / 1.03 | 4.96 / 0.96 | 4.87 / 0.46 | 5.43 / 0.77 | 5.34 / 0.90 |
| Gate | 4.53 / 1.03 | 3.92 / 2.49 | 4.63 / 0.46 | 4.62 / 0.80 | 4.43 / 0.71 |
| Reef | 4.69 / 1.17 | 4.53 / 0.69 | 5.12 / 0.68 | 4.76 / 0.60 | 4.89 / 0.89 |
| Deep | 4.64 / 1.00 | 4.12 / 0.89 | 4.61 / 0.62 | 4.59 / 0.64 | 4.48 / 0.76 |

Everything held 60 frames a second. **CPU cost is higher than version 219 in almost every view, by 0.3 to 1.9 ms.** With all the new reef art hidden, the home view still cost 6.33 ms against 6.8 to 7.1, so the art itself explains only part of it; the rest was not traced. GPU readings move between sessions, so read them as "not worse". **An emulator uses this PC's processor and does not show how a real phone will run.**

### Differences from the reference pictures that remain

- The home cliffs are smaller in the picture than in the target, and the sand is emptier. The sand must stay clear for creatures.
- Heartbloom fills about a quarter of the picture height from the usual home camera, not a third. The water ceiling limits its height. It is much larger from the reefs beside it.
- Bluffs are strong blue, not slate and terracotta. Pinks are hotter.
- Ember has the walls, lava, vents and bubbles, but less tall coral close to the camera, and old rocks round the nest.
- Trainer tubes, upgrade pads, signs and lantern posts are still the older models. Fence rails look thin.
- The water surface has a light net but no visible ripples or bright broken highlights.
- The far water still meets the seabed in a faint straight line.
- On the lowest graphics Roblox stops drawing the furthest bluffs.

### Not tested

Physical phones, listening to sound, a player leaving and rejoining on this build. The mobile and low pictures of version 219 come from the earlier 12E captures, with a different emulated device from the new ones.

Captures: `Captures/12f-environment-quality/`: `boards` (13 three-way comparisons), `v219`, `after`, `low`, `phone`, and three unedited recordings in `video`.

Its next task was the review of the comparison boards; 12G followed.

## 12B.2 to 12E | Official reef art, water, light and Veilwing corrections · 2026-12-23

Branch `task/12b2-12e-visual-overhaul`. Pull request base: `task/12b1-veilwing`. Place saved as **version 219**. **Version 199 is the rollback point.** Not published, not merged. No new creature or place started.

### Files changed

| Path | Change |
|---|---|
| `Art/Heartbloom-01`, `Art/Reef-02` | Official art, copied unchanged from c656785 |
| `tools/BuildReefArt`, `ReefArtShape`, `tools/art/*` (new) | Pack, measure and place the 47 assets |
| `ReefEvents` (new) | Kelp, vines and canopy sway; five small reef events |
| `ReefLifeConfig`, `ReefLife`, `ReefAmbience`, `ReefDetail` | Brighter water, golden sand light, a middle quality level, fish loops moved clear of rock |
| `EggService` | Guardians swim round the new rock. The only server change |
| `HatchVeil`, `VeilFlight`, `VeilAura`, `Veilwing`, `VeilwingConfig`, `HatchExotic`, `HatchStage`, `PromptView` | Deeper colours, portal depth, tail kept inside the fence, clearer hatch start |
| `HatchTitle` (new) | Name, size and rarity during a giant's hatch. Raised on small phones, where it overlapped the item name |
| `Docs/ArtDirection/SeaEgg-Visual-Standard.md`, `Reef-Asset-Manifest.md` (new) | Standard, and every id |

Economy, saving rules, data schema, ownership and prices were not changed.

### Observed results

All in Studio. Storage was Mock unless stated. Some checks ran before the final brightness trim, which changed only light.

| Check | Result |
|---|---|
| Import of 47 assets | 65 meshes, 183,314 triangles, no warnings |
| Steal and return: King Puffer, Ember Lion, Moon Manta | Home in 9.5, 8.4 and 12.6 s; nearest the guardian came: 29, 23 and 23 studs |
| Staying at the nest | Caught after 2.5, 3.2 and 2.0 s |
| Lane | 13 to 16 studs clear on every side. Largest nest egg model 7.5 studs |
| Fish against rock | 1,143 samples over the route, nearest 5.6 studs |
| Home reefs | Nothing from the new reef inside any of the eight |
| Two clients | One gets the egg; carrying seen by both; ownership holds; only the owner's camera moves; two hatches at once; leaving mid-hatch cleans up |
| `TestPlayerData` | 51 of 51 |
| `TestReefLayouts`, 1,000 reefs, three ways | PASS |
| `CheckReefRoutes` | PASS, 14,400 samples |
| `CheckExoticStorage` | **Real development store**, own test key, removed after: PASS |
| Hatches: Small Abyssal, Titanic Rainbow, Large Golden | Worst frame 21.0 ms |
| Reef events | Passing fish and falling blossom seen. Current, clam and crystals not seen in 110 s |

Frame cost in Studio on this PC, CPU / GPU ms:

| View | Before, desktop | After, desktop | Medium | iPhone 7 emulator | Galaxy A16 emulator | iPad emulator |
|---|---|---|---|---|---|---|
| Spawn | 5.31 / 2.71 | 5.36 / 2.03 | 4.07 / 1.81 | 3.85 / 1.59 | 4.25 / 0.97 | 3.97 / 1.47 |
| Gate | 5.71 / 5.02 | 5.57 / 5.40 | 3.93 / 2.39 | 4.00 / 1.75 | 4.09 / 1.81 | 3.94 / 2.48 |
| Reef | 5.89 / 6.06 | 5.84 / 5.21 | 3.96 / 1.90 | 4.07 / 1.29 | 4.12 / 2.23 | 4.12 / 1.46 |
| Deep | 5.81 / 5.91 | 5.91 / 4.80 | 3.92 / 2.32 | 3.86 / 2.21 | 4.17 / 1.38 | not measured |

Four Veilwings at home: 7.42 / 3.42 ms. Everything held 60 frames a second. Memory rose from 3,620 to 3,926 MB. Triangles at spawn rose from 478,000 to 825,000. **An emulator uses this PC's own processor, so it does not show how a real phone will run.**

### Remaining issues

- **Ember Lion's nest is the furthest from its target picture.** The kit has small basalt pieces, no volcano wall or vents.
- Moon and King Puffer nests, shell gate, fences and home stations still use older models.
- The two art notes ask for the heart to face the plots and to be seen through the arch. One tree cannot do both, so there are two. `Tool.RouteTree = false` removes the second.
- The arch is 83 studs wide, not the suggested 64, so the largest egg and the camera fit. Many cliffs are larger than suggested. `Arch2` is not used.
- Cliffs are deeper blue and coral stronger pink than in the Blender render.
- A straight line where far water meets the seabed shows faintly, most on low graphics.
- The current event needs the older kelp, which is far from the route, so it is rarely seen.
- Not tested: physical phones, listening to sound, a player leaving and rejoining on this build.
- During tests Studio itself tried to upload "TexturePack" files for older creatures' surfaces and was refused (429). Some may have gone through. The reef does not use them.
- One Play was started without Mock, so the owner's real **development** save loaded. Offline earnings of 49.06M were shown and its last-seen time moved. Production was not touched.

Captures: `Captures/12e-visual-overhaul/`: `before`, `after` (37 pictures, four videos) and `compare`.

**Next task:** the owner and ChatGPT review the reef in the development place and either approve it or ask the artist for the Ember volcano wall.

## 12B.1 | Veilwing, the Celestial Abyss Wyvern · 2026-12-23

Branch `task/12b1-veilwing`, on top of `art/12b-veilwing` (60a0b72). Pull request base: `task/12a1-riftfang-polish`. Place saved as **version 199**. **Version 184 is the rollback point.** Not published, not merged. No other creature started. Its egg is in **no spawn table**: only the Studio switch `SeaEggForceEgg = "VeilwingEgg"` lays it, and that is unset in the saved place.

### Files changed

| Path | Change |
|---|---|
| `Models.Creatures.Veilwing`, `Models.Eggs.VeilwingEgg`, `VeilwingSkins` | The supplied meshes and pictures: 8,712 and 4,930 triangles, 14 bones, three clips |
| `VeilwingConfig` (new) | Light, crystals, timings and sounds |
| `EggConfig`, `CreatureConfig`, `ExoticConfig` | Veilwing rows |
| `Collection.Exotics.Veilwing`, `VeilAura` (new) | Swimming, gliding and banking; the Celestial Veil |
| `Collection.HatchVeil`, `VeilFlight` (new) | The Celestial Rift; where it moves and where its owner's camera stands |
| `EggClient.VeilEgg` (new), `EggClient` | Crystals and star threads round the egg, in the nest, in hands and on the sand |
| `ItemModels` | A mutation can have one picture for each part of a model |
| `HatchStage`, `HatchRift`, `RiftFlight`, `HatchExotic` | Helpers moved so both shows use them; the `Veil` style |
| `HatchSupernova` | **Bug fix for every giant:** after a reset in the middle of a hatch, the camera went on watching the old body |
| `PromptView` | **Fix for every giant:** the "Pick up" button no longer lies over the hatch being filmed. It comes back afterwards |
| `tools/PlaceVeilwing` (new), `TestPlayerData`, `TestReefLayouts`, `CheckExoticStorage` | Builds it; Veilwing added to the tests |
| `src/INSTALL.md`, `Docs/EXOTIC-CREATURES.md` | Paths, asset ids, how to add a model with several materials |

No server script, saving rule, route, guardian or reef was changed. The data schema is the same.

### Import corrections

- Each file arrives as three meshes, one for each material. The creature's three share one skeleton; none is loose.
- The nose arrives on +Z, so the pivot is turned to look the other way. The clips needed **no** correction, unlike Riftfang's and Tidecrown's.
- Wings are two-sided and show from below. The model was not redrawn, resampled or reduced.
- Plain colours were given to the parts so that they are not white while pictures load.
- Under the game's light the body is a little paler and more lilac than in the Blender render.

### Sizes and provisional values

| | Small | Normal | Large | Huge | Titanic |
|---|---|---|---|---|---|
| Wingspan at rest, studs | 30 | 40 | 50 | 60 | 70 |
| Widest while moving, measured | 32.3 | 42.3 | 52.8 | 63.4 | 74.0 |
| Shells a second, without mutation | 160 | 200 | 300 | 600 | 1,200 |

Mythical, 200 Shells/s and weight 3,800 before size, the same income as Riftfang. **Provisional: the owner has not approved them.** Size and mutation multipliers are the game's own.

### Observed results

| Check | Storage | Result |
|---|---|---|
| Real keys and mouse: hold E, swim home in 10.4 s, secure, place egg, hatch, place creature, +300 Shells/s, collect, pick up | Mock | Works. Same id and weight throughout |
| Rejoin from the record the game saved | Mock | Same ids, sizes, mutations, weights, spots and lanes; offline pay given |
| 25 hatches: five sizes, centre and four corners | Mock | Head and both wings in the picture 100%, blocked 0%, 7.9–8.0 s, 6.9–16.1 studs over the sand |
| Titanic hatched in a reef with four other giants; six giants swimming together | Mock | Not blocked in the pictures; others faded and came back |
| Interruptions: death, reset, show destroyed, same egg placed five times, three eggs at once, creature carried away | Mock | Camera and field of view restored, nothing left behind, one creature for each egg |
| Two clients: same egg, B on A's egg and creature, both hatch at once, A leaves mid-hatch | Mock | One owner for each. B refused. Each camera moved only for its own hatch. B unaffected |
| All six appearances: reef, bag, hotbar, index, hatch | Mock | Right colours |
| "Pick up" button beside a creature during a hatch | Mock | Hidden in 469 of 477 frames (it goes as the camera leaves), back afterwards |
| iPhone 7, iPhone 16, Galaxy A16 at the lowest graphics, iPad (10th gen.), 1080p at the highest setting | Mock | Studio's **simulator** only. iPhone 16: one Large hatch, watched. The others: six hatches each, head and wings 100%, blocked 0%, slowest frame 25 ms |
| Reduced Motion through `SeaEggHatchFX` | Mock | Camera taken in 0 frames of 511 |
| `TestPlayerData` | Mock | 52 of 52 |
| `TestReefLayouts`, 1,000 reefs, three ways | None | PASS |
| `CheckReefRoutes` | None | PASS, 14,400 samples |
| `CheckExoticStorage`, four giants | **Real development store**, own test key, removed after | PASS |

The four automated tests ran on a play server. After them only scripts on the player's side changed.

**Speed, on this PC only,** 1920 × 1080, held at 60 frames a second:

| | CPU / GPU ms | Slowest frame |
|---|---|---|
| Empty reef, before | 5.29 / 4.26 | – |
| One Veilwing | 5.99 / 5.41 | – |
| Five Veilwings | 8.90 / 5.30 | – |
| Six mixed giants | 7.75 / 6.26 | – |
| Hatches | 5.8–6.9 / 3.1–6.5 | 21–30 ms |
| Two clients hatching at once | – | 34–39 ms |
| Empty again | 5.32 / 4.02 | – |

Parts and memory return to where they were (78,509 to 78,506; 3,290 to 3,278 MB). Five Veilwings cost about 3 ms more processor time than five Riftfangs did in 12A.1.

**Loudness, measured at the listener,** full scale is 1: Veilwing's hatch 0.60, Riftfang 0.82, Tidecrown 0.37, Lunara 0.29. Two Veilwings at once 0.59; five swimming 0.71. This says nothing about how it sounds.

### Remaining issues

- **Nobody has listened to it.** Its call, chimes and rift need a person's ears.
- Physical phone or tablet: not tested. The device's own Reduced Motion setting: not switched.
- Rejoining was tested with Mock storage. The real store was tested by `CheckExoticStorage`, not by a player leaving and coming back.
- With two clients, "B cannot collect A's Shells" was not shown again: the test stood too far away. The server's code for it did not change.
- In the two front corners, the star of its tail is past the fence for an instant as it comes through, high up behind the rift: 4 studs (Small) to 10 (Titanic).
- Studio prints "No asset content representation found" when some pictures and meshes first load, also for older eggs. They do show.
- Beside a creature, the "Pick up" button still overlaps the open bag. It did before.
- Video 3 and the visitor's part of the tests: the video shows a hatch owned by someone else, played on one client by a test script. The real two-client run was measured, not filmed.

Captures: `Captures/12b1-veilwing/`, 30 screenshots and ten videos.

**Next task:** the owner hatches a Veilwing in the development place with sound on, and says whether its sound, rift, camera and provisional values are approved.

## 12A.1 | Riftfang, final cinematic polish · 2026-12-23

Branch `task/12a1-riftfang-polish`, on top of `task/12a-riftfang`. Pull request base: `task/12a-riftfang`. Place saved as **version 184**. **Version 171 is the rollback point.** Not published, not merged. No other creature started.

### Files changed

| Path | Change |
|---|---|
| `Collection.RiftFlight` (new) | Where Riftfang rises, faces and swims off, and where its owner's camera stands. The distance is worked out from the outline of its body and the shape of the screen |
| `Collection.FilmSet` (new) | Lets a hatch ask for a clear view, on its owner's screen only. It ends by itself a quarter of a second after the last request, so an error cannot leave anything hidden |
| `Collection.HatchRift` | The show itself, rewritten |
| `Collection.HatchStage`, `HatchExotic` | A show may set the field of view, ask for a clear view, and bring its own Reduced Motion version. Someone else's hatch uses fewer effects while several run |
| `Collection.CreatureView`, `Exotics.ExoticView` | Creatures between the camera and the hatch fade out and come back. Name labels are hidden while filming |
| `Exotics.RiftAura`, `Exotics.Riftfang` | Vents breathe out of step; embers and bubbles follow swimming speed; roar jaw curve |
| `EggClient` | The "hatched" banner waits until the camera is finished. It used to cover the face on phones |
| `RiftfangConfig` | Jaw, roar, embers, sounds and overall hatch loudness |
| `src/INSTALL.md`, `Docs/EXOTIC-CREATURES.md` | The two new modules; how a show uses them |

### Improved

| | Version 171 | Version 184 |
|---|---|---|
| Facing the camera (1 = straight at it, below 0 = its back) | −0.79 to 0.40 | 0.55 on average, never under 0.25 |
| Head in the picture | 29–100% | 100% in all 25 |
| Whole body in the picture | 87–100% | 100% in all 25 |
| Hidden behind others in a full reef (70 / 50 / 30 studs) | 100% / 0% / 43% of the reveal | 0% / 0% / 0% |
| Fastest turn | 137–762° a second | 165–229°, as it levels out of the burst |
| Length of the hatch | 7.1–8.8 s | 7.9–8.1 s |

The windows differ a little: "facing" was measured 0.45–2 s after the burst in the old version, 0.7–1.85 s in the new one, because the new one holds its pose there.

The hatch now has five parts: heartbeat and first cracks; cracks through shell and sand with lifting basalt and water drawn inwards; a short silence; the burst with one shock wave; the roar at the camera and a calm swim off. Reduced Motion shows the whole creature, still and roaring, inside the view the diver already has.

### Preserved

Meshes, textures, proportions, income, saving, inventory, placing, routes, guardian, reefs. No server script was changed. The egg is still in no spawn table: only `SeaEggForceEgg = "RiftfangEgg"` in Studio lays it. Tidecrown's and Lunara's shows are unchanged; both were hatched again and looked right.

### Observed results

| Check | Storage | Result |
|---|---|---|
| 25 real hatches: 30, 40, 50, 60, 70 studs, in the middle and near four corners | Mock | All in the picture, unblocked, inside the fence (closest 1.3 studs), camera never in the ground or scenery |
| 180 calculated flights: five sizes, nine places, four viewing sides | None | None over the fence (closest 1.5 studs) |
| Full reef of six giants of all three kinds, hatching 70, 50 and 30 studs | Mock | Never blocked; every faded creature came back |
| Two clients: B tries A's egg and A's hatching creature; both hatch at once; A leaves mid-hatch | Mock | B refused both times. Only the owner's camera moved. Right owners in both bags. Nothing left behind |
| Death at 2.5 s, reset at 4.2 s, show destroyed at 4 s, three hatches at once | Mock | Camera, field of view, diver and other creatures restored each time; no parts left; memory 3,144 to 3,147 MB |
| Key pressed during the show | Mock | Camera handed back at once |
| All six appearances, full hatch | Mock | See captures |
| iPhone 7, iPhone 16, Galaxy A16 at the lowest graphics, iPad (10th gen.) | Mock | Studio's **simulator** only. Whole body in the picture on each |
| Reduced Motion through `SeaEggHatchFX`: 30, 50 and 70 studs, three places | Mock | No camera movement, head always in view |
| `TestPlayerData` | Mock | 51 of 51 |
| `TestReefLayouts`, 1,000 reefs, three ways | None | PASS |
| `CheckReefRoutes` | None | PASS |
| `CheckExoticStorage` | **Real development store**, own test key, removed after | PASS |

The first three automated tests failed when run in Edit mode, because Studio keeps old copies of modules there. On a fresh server, with the same code, they pass. Run them on a server.

**Speed, on this PC only,** 1920 × 1080. The frame rate is held at 60, so the time the processor and graphics card worked is the useful number.

| | Before: CPU / GPU ms | After: CPU / GPU ms | Slowest frame, before / after |
|---|---|---|---|
| Empty reef | 5.22 / 5.93 | 5.12 / 5.97 | 19.1 / 19.0 ms |
| One Riftfang | 5.50 / 5.94 | 5.39 / 5.94 | – / 19.1 |
| Five Riftfangs | 6.02 / 6.26 | 5.79 / 6.26 | – / 19.2 |
| Full mixed reef | 6.49 / 6.34 | 6.28 / 6.44 | – / 19.1 |
| Hatch, four in a row | 5.59–5.66 / 6.08–6.13 | 5.48–5.61 / 6.06–6.15 | 20.8–21.8 / 23.9–25.3 |
| Hatch in a full reef | 6.25–6.68 / 3.3–4.8 | 5.95–6.49 / 3.2–4.8 | 22–23 / 23–28 |
| Empty again | 5.12 / 5.98 | 5.17 / 5.91 | – |

**Loudness, measured at the listener:** the hatch peaks at 0.88 of full scale. The first mix went over (1.60) and was turned down. Tidecrown's hatch peaks at 0.37 and Lunara's at 0.29. This says nothing about how it sounds.

### Remaining issues

- **Nobody has listened to it.** The roar, burst and hum use Roblox's own recordings. Character, balance and comfort need a person's ears. It is the loudest of the three hatches.
- Physical phone or tablet: not tested. The device's own Reduced Motion setting: not switched.
- One frame in a hatch is a little slower than before (about 4 ms; up to 40 ms was seen once in earlier runs), while the camera looks for its place.
- In Reduced Motion the diver can stand in front of part of a 30-stud body. The head stays clear.
- Two loud hatches close together were not measured for loudness.
- Heated water is still drawn as wavering ribbons; it does not bend the picture behind it.

Captures: `Captures/12a1-riftfang-polish/`, 19 screenshots and five videos. The iPad and Galaxy pictures were taken just before the last change to how bright pale glows light the sand.

**Next task:** the owner hatches a Riftfang in the development place with sound on, and says whether the roar, eruption and camera are approved.

## 12A | Riftfang, the volcanic leviathan · 2026-12-23

Branch `task/12a-riftfang`, on top of `art/12a-riftfang`. Pull request base: `task/11f3-permanent-saving`. Place saved as **version 171**. **Version 162 is the rollback point.** Not published, not merged. No other creature started. Its egg is in **no spawn table**: only the Studio switch `SeaEggForceEgg = "RiftfangEgg"` lays it.

### Changed

| Path | Change |
|---|---|
| `Models.Creatures.Riftfang`, `Models.Eggs.RiftfangEgg` | The supplied meshes and textures, geometry untouched: 11,572 and 4,220 triangles, ten bones, one 4 s clip |
| `EggConfig`, `CreatureConfig`, `ExoticConfig` | Riftfang rows: Mythical, 200 Shells/s before size and mutation, 30 / 40 / 50 / 60 / 70 studs, five mutation pictures |
| `RiftfangConfig` (new) | Embers, steam, heat, sounds and hatch settings |
| `Collection.Exotics.Riftfang` (new) | The supplied renderer, plus three calls: aura, voice, and the wide jaw while hatching |
| `Collection.Exotics.RiftAura` (new) | Embers from five vents, steam bubbles from the gills, wavering hot water over the back |
| `Collection.HatchRift` (new) | The volcanic hatch |
| `Collection.HatchStage` (new) | Types and helpers moved unchanged out of `HatchExotic`, so both can use them |
| `HatchExotic` | Knows the `Rift` style. `Tide` and `Celestial` are unchanged |
| `TidecrownSound` | Can be given other sounds. Tidecrown still uses its own |
| `tools/PlaceRiftfang` (new), `tools/PlaceExotics` | Build the creature; build one named egg without touching anything else |
| `tools/TestPlayerData`, `TestReefLayouts`, `CheckExoticStorage` | Riftfang added |

The saving system was not changed.

**Swim clip.** Studio's importer turned the mesh and bones half a turn but not the clip, as it did for Tidecrown. `PlaceRiftfang.straighten` turns the keys to match. Checked against the GLB at three frames: at most 0.00004 studs off.

### Hatch

Shaking, orange fractures up the shell and across the sand, a magma pool, black rocks lifting, rings of water closing in, burst at 3.4 s, jaws wide open, a round wave along the sand, then the magma fades into the normal aura. The owner's camera follows; nobody else's camera moves. Reduced Motion gets a quiet version without camera or shaking. Phones get fewer rocks, jets and embers.

### Observed results

| Check | Storage | Result |
|---|---|---|
| Theft with real key presses: hold E, swim home past the guardian, "Egg secured" | Mock | Works. The start point beside the nest was set by the test |
| Hatch and placing by mouse click, 200 Shells/s, collecting, pick-up, index | Mock | Works |
| Two clients: theft, hatch, Large Golden, place, collect 7,660 Shells, everyone leaves, **rejoin** | **Real development store** | Same id, size, mutation, weight, spot and lane. The other player saw it swim and could not pick it up. The test pet was then removed |
| `CheckExoticStorage`, three giants | **Real development store**, own test key | PASS |
| `TestPlayerData` | Mock | 51 of 51 |
| `TestReefLayouts`, 1,000 mixed reefs, three ways | None | 0 to the bag, lost, doubled, moved or touching |
| `CheckReefRoutes` | None | PASS |
| All six looks | None | Pictures load and show; see captures |

**Inside its owner's reef.** The outermost points of every bone, in poses from the whole swim clip with banking, at 240 places on both lanes:

| Length | Closest to the edge of the reef |
|---|---|
| 30 | 5.7 studs inside |
| 40 | 7.4 |
| 50 | 9.1 |
| 60 | 10.8 |
| 70 | 11.6 |

Hatching, on the saved version: 25 real hatches (five sizes, four corners and the middle, mock storage), measured in every drawn frame. All stayed inside; the closest came to 2.7 studs from the edge. An earlier run had one 60-stud hatch 0.5 studs over, so the way out was given more margin and all 25 were run again.

**Speed, on this PC only:** an empty reef and one with five Riftfangs in view both ran at 16.7 ms a frame, 95% within 17.8. That is Studio's 60 frames cap, so spare time is unknown.

Also seen working: iPhone 7 and Galaxy A16 in Studio's simulator, the second at the lowest graphics. Reduced Motion while swimming: clip, embers, steam, heat, wakes and lights stop; the gills keep a steady glow. No script errors in any run.

### Remaining issues

- **Sound was not listened to.** The hum, rush and growl were seen playing at the right moments. Volume and character need a person's ears.
- Heated water is drawn as wavering light ribbons. It does not bend the picture behind it.
- Physical phone: not tested. The device's own Reduced Motion setting: not switched; the hatch was tested with the `SeaEggHatchFX` attribute and the swimmer by passing the same flag.
- During a hatch in a full reef another giant can swim in front of the owner's camera.
- In a hatch the shark can come up with its back to the camera, depending on where its route starts.
- Weight (4,600 KG base) and income (200) are placeholders, like the other two giants'.

Captures: `Captures/12a-riftfang/`, 23 screenshots and three videos.

**Next task:** the owner hatches a Riftfang in the development place with sound on, and says whether the roar, eruption and camera feel right.

## 11F.3 | Permanent saving, proven on real storage · 2026-12-23

Branch `task/11f3-permanent-saving`. Pull request base: `task/11f2-saving-placement`. Place saved as **version 162**. **Version 157 is the rollback point.** Not published, not merged. No new creatures, biomes, models or uploaded assets.

**Setting changed, on the owner's order:** "Enable Studio Access to API Services" is on for SeaEggDev. Checked first: the experience is private, holds only this one place, and had no data stores. No other setting was touched. A place version does not contain this setting; switch it off in File > Experience Settings > Security.

### Changed

| Path | Change |
|---|---|
| `InventoryService`, `ProfileSchema`, `Items` | `inventory.hotbar` is saved: an item id per slot, "" for an empty one. The server keeps only items in the player's own bag, each once |
| `Hotbar`, `Collection` | The bar starts as it was left and reports changes with `Inventory:FireServer("Arrange", slots)` |
| `CreatureView`, `Labels` | Labels are kept apart, on screen and off the buttons every frame, as they are drawn |
| `BaseMarker` | "YOUR REEF" is hidden while you are in it, and labels avoid it elsewhere |
| `tools/TestPlayerData` | Four hotbar checks |
| `tools/CheckExoticStorage` | Unchanged, now also in `ServerStorage.SeaEggTools` |

### Results on the REAL data store

Full list: `Captures/11f3-permanent-saving/real-datastore-results.txt`.

| Check | Result |
|---|---|
| `CheckExoticStorage` | **PASS** |
| Nine completely separate Play sessions, one player | Creatures, ids, eggs, sizes, mutations, weights, spots, turns, lanes, index, Shells and uncollected Shells came back the same |
| Offline earnings | Exact both times checked: 215,008 for 132.0 s, 548,386 for 321.9 s with the "Welcome back" window |
| Hotbar | Came back slot for slot, with its gap |
| Save made by the older code | Opened whole; hotbar filled in bag order |
| Play stopped during a hatch | One creature, no egg left, nothing doubled |
| Two real clients over six servers, quitting while hatching, placing, picking up and collecting | 0 lost, 0 doubled |
| Final saves that failed three times, or arrived but were reported as failed | Nothing lost |
| Second server while the first has the player; a server that died | Kept out; cannot overwrite newer data |
| Two players, final code | Neither could touch the other's things. Forged hotbars were ignored |

"Player progression" today means Shells, items, reef and index. There is no level or training to save yet.

### Results with MOCK storage or none

- `TestPlayerData` **51 of 51** (47 before). `TestReefLayouts` 1,000 reefs, 4,157 giants, three ways: 0 to the bag, lost, doubled, moved or touching. `CheckReefRoutes` PASS.
- A load that fails for good was tested only with mock storage. The real store cannot be made to fail on demand; the failures in the real tests were added around it.

### Labels

**Causes of the leftovers:** places were worked out every eighth frame while labels slid past each other; the Shell icon was left out of the width; and a label folding open counted as smaller than its letters.

Measured in every drawn frame while the camera circled, dived and spun round a reef with six creatures:

| Screen | Labels drawn | Overlapping | Past the edge | Over buttons |
|---|---|---|---|---|
| Small phone, 667 x 375 (iPhone 7) | 4,175 | 0 | 0 | 0 |
| Phone, 685 x 338 (Galaxy A16) | 2,219 | 0 | 0 | 0 |
| 1080p | 5,971 | 0 | 0 | 0 |

On phones far labels no longer shrink below 86%. A label with nowhere to go disappears for half a second. Speed with six creatures: 16.66 ms a frame, 95% within 18.04.

### Remaining issues

- **Physical phone: not tested.** Both phones were simulated in Studio.
- A giant swimming in front of a label still hides part of it.
- Not repeated, because their code did not change: guardian chases, hatch boundaries, eight reefs, low graphics. Not tested: eight real players, a gamepad.
- Test records left in the development store: `User_9225804016` (the owner's test account: 8 test items, about 1.2 million Shells), `User_-1` and `User_-2` (made-up ids that Studio's test clients reuse, so later multi-client tests start with 5 items each). Workspace attribute `SeaEggStore = "Mock"` avoids them.
- Before launch, add the live PlaceId to `DataConfig.LivePlaces`.

**Next task:** the owner plays the development place on a physical phone and reports how labels, prompts and the first chase feel.

## 11F.2 | Saving, placement and final gameplay corrections · 2026-12-23

Branch `task/11f2-saving-placement`. Pull request base: `task/11f1-polish-studio`. Place saved as **version 157**. **Version 141 is the rollback point.** Not published, not merged. No new creatures, biomes, models or uploaded assets.

**Real saving was not proven in this task (it is since 11F.3).** The data store answers "Studio access to APIs is not allowed" (502, code 7), checked at the start and the end. `CheckExoticStorage` and the real cross-session test were **not run**. Every saving result below uses mock storage.

To unblock it, the owner does this in the development place only:

1. Open SeaEggDev in Studio.
2. File > Game Settings > Security (called Experience Settings in newer versions).
3. Turn on **Enable Studio Access to API Services**, then Save.

Studio then writes to `SeaEggPlayers_Dev_v1`, and `CheckExoticStorage` to `SeaEgg_QA_ExoticRoundTrip_v1`. `DataConfig.LivePlaces` is empty and Studio always uses the development store, so no live record can be reached.

### Changed

| Path | Change |
|---|---|
| `Items`, `ExoticRoute`, `PlacementService`, `CreatureService`, `ProfileSchema` | A giant's lane is saved with its spot as `placement.lane`. Older saves get a lane on their next visit. A damaged one is replaced |
| `HatchExotic`, `TidecrownBody` | The hatching Tidecrown joins its circle where its whole body, tail included, stays inside the fence |
| `EggConfig`, `GuardianBrain` | Each guardian has its own warning, speed, first attack and reach |
| `GuardianVisual`, `EggClient`, `EggHud` | Guardians pull back and shudder before lunging. "X is waking up!", "DODGE!", "DODGED!" |
| `Labels`, `CreatureView`, `UiKit`, `Hotbar`, `ShellHud`, `Placement`, `TouchControls` | Labels: two letter sizes, thick outlines, no overlaps, never over buttons or past the screen edge |
| **New** `Collection.PromptView`, `EggService` | Steal and pick-up prompts in the game's style, always in one clear place |
| **New** `tools/TestReefLayouts`; `tools/TestPlayerData` | 1,000 random reefs; three new lane checks |

### Creatures on rejoin

**Cause:** the lane was not saved. On rejoin all lanes were handed out again, biggest first, not in the order the player had placed them. Some reefs that fitted before then did not.

**Result:** 1,000 random full reefs (4,117 giants) on the final code, each reloaded with saved lanes, as an older save, and with damaged lanes: **0 to the bag, 0 lost, 0 doubled, 0 moved, 0 touching.** An earlier run of 10,000 reefs gave the same. Slowest reload 4 ms.

### Saving, with mock storage

- `TestPlayerData`: **47 of 47**.
- Four real test clients quit while hatching, collecting, placing and picking up, in three rounds: at once; with the first three saves refused; with a save that arrived but was reported as failed. 12 of 12 kept every item once, none lost or doubled, and 12 of 12 came back identical.
- A load that kept failing: the player was sent away, never let in, and the record stayed untouched.
- Rapid reconnects, two servers and expired locks are part of the 47 checks, not a live test.
- List: `Captures/11f2-saving-placement/saving-test-results.txt`.

### Giants inside the reef

Measured in studs past ±56; the fence stands at 56.6.

| | Before | After |
|---|---|---|
| Titanic Tidecrown hatching, worst | 3.0 over | at most 0.1 |
| Large Tidecrown at the back, worst | 1.9 over | at most 0.1 |

After: 150 Tidecrown hatches (5 sizes, 15 spots with gate, corners, sides, centre and every station, both water layers). Nothing touches the clam or trainer. Lunara (5 sizes, 6 spots, both layers) and all swimming laps of both were already inside. Nothing was shrunk or raised.

### Guardians

Order from home: **Ember Lion** (162 studs from safety), **King Puffer** (212), **Moon Manta** (278). Diver: speed 22, dash 44 for 0.3 s every 2 s. Carrying slows it 5% Small, 15% Normal, 20% Large.

Scripted diver with starting stats. "Wait" is seconds before leaving the nest.

| Guardian, warning before > after | Before | After |
|---|---|---|
| Ember Lion, 1.5 > 2.2 s | Wait 0: home. Wait 2: Small, Normal and Normal dodging all caught, without a visible attack | Wait 0 and 2: Small, Normal, Large home. Wait 3: Normal and Large home, closest 13. Wait 4: all three **caught**, always by a lunge |
| King Puffer, 1.85 > 1.7 s | Wait 2: Normal and Large home. Wait 3: Normal caught | Wait 0 and 2: Small, Normal, Large home. Wait 3: Normal **caught**, Large caught even dodging |
| Moon Manta, 1.5 s | Wait 0: Small, Normal, Large home. Wait 2: Normal caught | Wait 0: Small and Normal home, Large **caught** unless dashing. Wait 1.5: Normal caught swimming straight, home when dodging; Large home when dashing. Wait 2: Small caught |

The lion is now the kindest and the manta clearly the hardest. A Large egg dodging the manta was caught in one run. **Whether it feels right needs a person.**

### Labels and prompts

- Two letter sizes instead of four, both larger. Dark purples are lifted so they stand out. 10,000 and up is shortened (180.3K).
- Near creatures show everything, farther ones name and Shells, the farthest only the name. A phone shows fewer.
- Until three collections the nearest label says "SWIM CLOSE TO COLLECT".
- 24 camera views each: phone 98 labels, 0 over buttons, 0 overlapping, 1 slightly past the edge. Desktop 134 labels, 0 over buttons, 2 briefly overlapping while moving, 1 past the edge.
- Collecting starts 10 studs before the creature and answered 0.27 to 0.48 s after arrival. The label now drops to zero and bounces at once.
- Steal and pick-up work with a held key and a held button.

### Other checks

| Check | Result |
|---|---|
| Two real clients, **final code** | The other player could not pick up, place, hatch or collect in the reef. Both saw the same giants. Both hatched at once, own cameras only, no errors. The one who left came back with items and index identical |
| Eight reefs | 39 giants drawn on all eight, on one client. **Eight real players were not run**: it would need about 28 GB of memory. Four real clients was the most |
| Rapid placing and picking up | 80 quick requests and 60 at once: 6 of 6 items, none doubled |
| Four exotic hatches at once, twice | Inside the fence, 60 frames a second, one frame of 32 ms |
| Reduced Motion, 4 giant hatches | Inside the fence. Uses the project's own switch, not the system setting |
| Memory | 16 hatches: same number of parts, 3,553 to 3,526 MB |

| Speed, 1080p, capped at 60 | Frame | 95% within | CPU | GPU | Draw calls |
|---|---|---|---|---|---|
| 11F.1, six giants | 16.64 ms | 17.99 | 8.09 | 4.02 | 834 |
| Four giants | 16.65 | 17.82 | 6.69 | 5.24 | 787 |
| Four hatches at once | 16.72 | 17.85 | 7.77 | 6.47 | 1256 |
| 39 giants, eight reefs | 16.65 | 17.78 | 6.46 | 5.68 | 560 |
| Lowest graphics, four giants | 16.64 | 17.83 | - | - | 344 |
| Simulated Galaxy A16 | 16.68 | 17.94 | 5.19 | - | 311 |

The scenes differ from 11F.1's, so this shows the frame rate holds, not that it became faster.

**Physical phone: not tested.** The Galaxy A16 was simulated on this computer, which checks layout, not a phone's speed or touch.

### Remaining issues

- Real saving, see above.
- The hotbar's order is not saved. (Fixed in 11F.3.)
- A full reef can refuse one more giant ("Water"). It stays in the bag.
- Not tested: a real phone, eight players, a gamepad, how the chases feel to a person.

Captures: `Captures/11f2-saving-placement/`, all from Studio. In the chase videos a script steers the diver and turns the camera towards the guardian. For the rejoin pictures, Play was stopped and started again with the record the game had saved in mock storage. Asset ids are unchanged, see `src/INSTALL.md`.

**Next task:** the owner allows Studio API access on the development place, then `CheckExoticStorage` and a real cross-session rejoin are run.

## 11F.1 | Polish and quality control · 2026-12-23

Branch `task/11f1-polish-studio`, from ChatGPT's `task/11f-reef-polish`. Pull request base: `task/11f-exotic-creatures`. Place saved as **version 141**. **Version 134 is the rollback point.** Not published, not merged. No new creatures or biomes. The eggs are still in no spawn table.

Everything in `Docs/11F-Polish.md` was installed and the three supplied Blender models imported as they are. **The real saving test is blocked, see below.**

### Changed on top of the supplied version

| Path | Change | Why |
|---|---|---|
| `ExoticConfig` | Upper layer 66 to 120, was 70 to 124 | A Titanic Lunara measured 4 studs above the water surface |
| `Collection.HatchExotic` | New `clear`: Tidecrown's whirlpool moves in front of the clam and trainer | Hatched in a back corner, the body went through them |
| `ExoticRoute.assign` | When someone does not fit, tries again with that one first | A full reef could lose a giant to the bag on rejoin. Older than this task |
| `tools/PlaceExotics` | Two back clumps moved; light ring width capped | Clumps cut into the clam's stone and the trainer; Lunara's ring sank into the sand |

`EggConfig`, `CheckReefRoutes`, `TestPlayerData` and `CheckExoticStorage` are as supplied. The first three tools are now stored in `ServerStorage.SeaEggTools`; `CheckExoticStorage` is not in the place.

### Tested in Studio (mock storage)

| Check | Result |
|---|---|
| `TestPlayerData`, whole file in one run | **44 of 44**, repeated on the final code |
| `CheckReefRoutes` | Pass, 7200 height samples, repeated on the final code |
| `PlaceExotics` twice | 8 plots, 6 clumps each, 1 shell per egg. No clump touches anything; all stand on the sand |
| Swimming, all sizes, one lap each | Inside the fence, 9 to 15 studs above the sand, nothing touched. Highest point about level with the surface (123.6 against 123.5; the measuring box is a little larger than the wing) |
| Hatching, Tidecrown at 5 sizes and Lunara Normal and Titanic, 8 spots each | Nothing crosses at fence height. Worst: a Titanic tail tip 2.6 studs over the side, 80 studs up |
| Same with Reduced Motion: Tidecrown Normal, Huge, Titanic and Lunara Titanic, 4 spots | Nothing crosses |
| Back corners after the fix, 5 sizes | Clear of clam and trainer |
| New shells | Seen in nest, hands, hotbar, bag and breaking open. The index shows creatures, not eggs |
| Six giants in one reef | Pass, each in its own lane |
| 160 random reefs, filled then rejoined | 21 lost a giant to the bag before the fix, 1 after. The 11F rules lost 22. The giant is never deleted |
| A reef that used to lose one | All 5 came back |
| Two real clients | The other player could not pick up, place or hatch. Their camera was left alone. Both saw the same giants |
| Leaving and coming back | 6 of 6 items, ids and index kept, no duplicates. Studio gives new player ids, so the new client was handed the saved record |

The two-client run was made **before** the `ExoticRoute.assign` fix and not repeated. The fix changes only which lane a giant gets.

### King Puffer chase

Scripted diver, same speed and route. "Wait" is how long it stays after taking the egg. Numbers are the closest the guardian came, in studs.

| Wait | Old: Small / Normal / Large | New: Small / Normal / Large |
|---|---|---|
| 0 s | 59 / 43 / 30 | 66 / 58 / 46 |
| 1.5 s | 31 / 18 / 17 | 35 / 33 / 20 |
| 2.2 s | - / **caught** / - | 27 / 22 / 20 |
| 3 s | not run | **caught / caught / caught** |

- Warning time: 1.50 s before, 1.85 s now. Catches came about 3.3 s after the steal began.
- Dodging adds 3 to 5 studs. Dashing with a Large egg doubled the gap at 1.5 s, from 20 to 42.
- With real keys (camera turned by script): Large home with 20 studs to spare, Normal with dashes 30, Small after a 2.7 s wait caught.
- Not tuned again: quick divers get home, slow ones are caught. **Whether it feels right needs a person.**
- Ember Lion unchanged. A Large egg after 1.5 s: caught swimming straight, home when dodging.

**Correction to 11F below:** the failed runs it calls King Puffer were at Ember Garden, so the guardian was the **Ember Lion**. That nest is nearer home than the Puffer's, so the first nest a diver meets keeps the harder chase.

### Speed

Frames are capped at 60 a second, 10 s each.

| | Frame | 95% within | CPU | GPU | Draw calls |
|---|---|---|---|---|---|
| 1080p, no giants | 16.61 ms | 18.00 | 6.81 ms | 3.43 ms | 587 |
| 1080p, six giants, phone budget | 16.69 ms | 17.94 | 7.69 ms | 3.96 ms | 745 |
| 1080p, six giants, full | 16.64 ms | 17.99 | 8.09 ms | 4.02 ms | 834 |
| Simulated Galaxy A16, five giants, from the gate | 16.67 ms | 17.94 | 5.93 ms | - | 419 |
| Same, Titanic hatch | 16.67 ms | 18.08 | - | - | - |

The simulated phone runs on this computer. It checks the layout and the phone budget, not a phone's speed.

### Blocked and not tested

- **Real saving: blocked.** The data store answers "Studio access to APIs is not allowed" (502, code 7). `CheckExoticStorage` and the real rejoin test need the owner to allow Studio API access. It was not switched on.
- Not tested: a real phone, more than two players, a gamepad, the sounds.

### Remaining issues

- After rejoining, a giant may swim in another lane.
- Rarely (1 in 160 random reefs) a giant still goes to the bag on rejoin.

Captures: `Captures/11f1-polish/`, all from Studio. `before-` and `after-` pictures share a viewpoint for gate, inside, side, eggs and corner. Videos are of the new version only.

**Next task:** the owner allows Studio API access on the development place, then `CheckExoticStorage` and a real rejoin are run.

## 11F | Tidecrown and Lunara, owned giant creatures · 2026-12-23

Branch `task/11f-exotic-creatures`, on top of `task/11e-tidecrown-studio`. Place saved as **version 134**. **Version 127 is the rollback point.** Not published, not merged.

Tidecrown and Lunara are now hatched, owned, placed, earning and saved like every other creature. The showcase stages, their prompts and their two scripts are gone. Models, animations, sounds and effects were kept and moved into renderers for owned items. **The check against the real data store is still outstanding.**

### What is there

- **Own eggs.** `TidecrownEgg` hatches only Tidecrown, `LunaraEgg` only Lunara. Size and mutation stay random. They reuse two supplied reef egg shapes with new pictures and light rings. **They are in no spawn table**: only the Studio switch `SeaEggForceEgg` lays them.
- **Sizes in studs.** Tidecrown (length) 32, 48, 64, 80, 90. Lunara (width) 30, 45, 60, 75, 90. Small to Titanic.
- **Swimming.** Each giant circles inside its owner's fence, in one of two layers of water, sized for its whole moving body. The server picks a lane where bodies cannot meet, and refuses a giant that does not fit.
- **Hatch shows.** Tidecrown: ropes of water, golden lightning, burst. Lunara: moons, stars, eclipse. Both happen where the egg stands. The owner gets the item after the show (4 s and 5 s).
- **Collection index.** A button in the bag. Saved with the player, filled from existing items for old saves.
- **Effects.** Nearest first: one full, two good, five simple. Less on phones. Bodies only beyond that or beyond 320 studs.
- **New giants.** Settings and steps in `Docs/EXOTIC-CREATURES.md`. A model alone is enough with the `Plain` renderer.

Rarity and income equal the best reef creature. That is a placeholder, not balancing.

| Path | Job |
|---|---|
| `ExoticConfig`, `ExoticRoute` | Settings; routes and lanes inside a reef |
| `CollectionIndex` (server) | Which species, sizes and mutations a player has found |
| `Collection.Exotics.*` | `ExoticView` picks levels; `Tidecrown`, `Lunara`, `Plain` draw |
| `Collection.HatchExotic`, `Collection.IndexView` | Hatch shows; index panel |
| `EggHandling` | Glow of a carried egg is hidden with its shell (it showed twice) |
| `tools/PlaceExotics.luau`, `tools/MakeExoticTextures.pl` | Stills and eggs; the seven new pictures |
| Also changed | `EggConfig`, `CreatureConfig`, `Items`, `ItemModels`, `PlacementRules`, `LunaraConfig`, `TidecrownConfig`, `BaseServer`, `CreatureService`, `HatchService`, `HeldItem`, `PlacementService`, `PlayerDataService`, `ProfileSchema`, `CreatureView`, `HatchView`, `HatchSupernova` (one export), `Hotbar`, `Placement`, `Collection` |

### Tested in Studio (mock storage)

| Check | Result |
|---|---|
| Whole loop with real keys: steal, carry, safe, bag, place, hatch, place, earn, collect, pick up, place again | Pass in one run. Its video was lost; the stills remain |
| Income a second | Tidecrown 160 Small, 200 Normal, 300 Large, 600 Huge. Lunara 200 Normal, 600 Huge |
| 5 hatches at once, 6 places at once, 5 pick-ups at once | 1 of each counted |
| Placing a placed one, forged ids, used ids | Refused |
| Tidecrown at 32, 48, 64, 80 | Pass, pictures of each |
| Inside the fence while swimming, all sizes | Bodies within ±56 of the middle, never past the gate. Thin glow trails reach 57.7 |
| Five giants in one reef | Pass. A sixth was refused for lack of water |
| Two real clients | Both saw the same giants in the same places. The other player could not pick up, place or hatch them. Their camera was left alone during the owner's hatch |
| Leaving and coming back | 6 of 6 items, ids, index and Shells kept; no duplicates. Studio gives new player ids, so the new client was handed the saved record |
| Reduced Motion (temporary switch) | Giants still, hatch leaves the camera alone |
| `Plain` renderer | Drew Lunara without her own code |
| `tools/TestPlayerData.luau` | 43 of 44. The other was a wrong expectation in the test; corrected and passed alone. The corrected file was not run again in one piece |
| All 99 scripts in the saved place against `src/` | Equal |

**The King Puffer (corrected in 11F.1: the Ember Lion) beat the scripted diver in every attempt to film the steal again**: several with a Large egg and three with a Small one, each swimming one straight line. The Large run on video ends 15 studs before safety. One earlier run got home, so it is possible. The guardian was not changed.

### Speed

1080p, high graphics, 12 s each, frames capped at 60 a second.

| | Frame | 95% within | CPU | GPU | Draw calls |
|---|---|---|---|---|---|
| Five giants, no effects | - | - | 6.35 ms | 3.17 ms | 515 |
| Five giants, phone budget | - | - | 7.55 ms | 3.56 ms | 688 |
| Five giants, full budget | 16.67 ms | 17.92 | 7.83 ms | 3.89 ms | 758 |
| 40 giants, all eight reefs | 16.69 ms | 18.18 | 8.62 ms | 4.69 ms | - |

- The 40 were made on one client for this test only. Worst frame 28.1 ms.
- Simulated phone with two giants: 60 frames a second. That is this computer, not a phone.

### Remaining issues

- A Huge Tidecrown hatched right at the gate leans about 2 studs over it for a moment.
- After rejoining, a giant keeps its spot but may swim in another lane.
- On a small phone the creature's label sits close to the hint text.

**Not tested:** the real data store, a real phone, more than two players, a gamepad. **I cannot hear the sounds, so please judge them.**

Captures: `Captures/11f-exotic-creatures/`, all from Studio. `v1` is the steal and chase, ending in a catch; `v2` and `v3` the hatches; `v4` five giants in one reef.

**Next task:** owner and ChatGPT review of 11F.

## 11E | Tidecrown, giant mythical sea dragon · 2026-12-23

Branch `task/11e-tidecrown-studio`, on top of `art/tidecrown-v1`. Place saved as **version 127**. **Version 118 is the rollback point.** Not published, not merged.

An isolated visual test. No existing creature was replaced. Economy, saves, hatching, mutations, guardian AI, swimming and progression were not touched. **Task 11's check against the real data store is still outstanding.**

### What is there

- One 96-stud Tidecrown swimming a slow figure of eight over the shared lane, between the plots. The server only holds one invisible part tagged `TidecrownStage`; every client draws the dragon itself.
- Attributes on that part: `Length` (10 to 120), `Aura` (true or false), `Path` (`Swim` or `Hover`), `Span`, `Quality` (`Auto`, `Full`, `Phone`).
- Two test prompts in the lane near spawn, at (16, 65, 44): **T** aura on or off, **Y** next size (32, 64, 96). They change only your own screen.

| Path | Job |
|---|---|
| `TidecrownConfig` | Every number, colour and id |
| `TidecrownShowcase` | One shared update, distance and phone levels, prompts, removal |
| `TidecrownShowcase.TidecrownBody` | Model, clip, route, spine bend in turns |
| `TidecrownShowcase.TidecrownAura` | Spine energy, antler lightning, eyes, trails, glints, pushed water, shockwaves, light |
| `TidecrownShowcase.TidecrownSound` | Low flute call, rush of water, hum |
| `tools/PlaceTidecrown.luau` | Corrects the clip, builds model and stage in Edit. Safe to run again |

### Import

| Part | Result |
|---|---|
| Mesh | One skinned mesh, 11,516 triangles, 18.975 long, supplied texture. Id 122652995858051 |
| Texture | Id 104530946605938 |
| Bones | All 19: Skull, Jaw, Spine01 to Spine15, ClawL, ClawR |
| Swim clip | 97 keys, 4.0 s, first and last the same. Id 116667190374595 |

**One import fault, found and corrected.** Studio's importer turned the mesh and bones half a turn but left the clip in the file's own direction. The dragon played upside down and folded up. Each key is now turned to match its bone. Nothing was resampled or redrawn: 57 bone keys compared with the GLB were within 0.0001° and 0.000001 studs. The clip as imported is kept in `ServerStorage.TidecrownImport`. Picture: `import-clip-fixed-above-as-imported-below.jpg`.

Two smaller notes. The importer warned about scale keys; all are exactly 1, so nothing is lost. It also turned off the file's double-sided setting; the tool turns it back on.

### Movement

- The clip drives every joint. While it swims, the script also bends the resting spine so the body follows where the head has been. No bone, weight or key was changed for this.
- The bigger, the slower: one stroke takes 6.9 s at 96 studs. A lap takes about 52 s. It leans into turns, and climbs and sinks slightly.

### Aura

Cyan current along the crest, golden lightning between the antlers, turquoise eye gleam, ribbons from the tail and whiskers, a few glints, ripples and claw bubbles in turns, two soft lights, and a double shockwave every 13 to 27 seconds. The pictures are the ones already uploaded for Lunara. No new picture was uploaded.

Sounds, all by Pro Sound Effects from Roblox's library: voice 9125927601 and 9125927369, hum 9116389698, water 9113605893.

### Tested in Studio

| Check | Result |
|---|---|
| Jaw, claws, spine and tail | Pass: joints read while playing, and seen moving |
| 32, 64, 96 studs with a diver | Pass, pictures from one spot |
| Route | Head stays within 45 studs of the lane's middle, Z 94 to 336. The 96-stud body does pass over plot fronts, well above them |
| Made or removed during 22 s of swimming | 0 and 0 |
| 10 aura switches, 9 size changes | 0 made by the switches; always one dragon, 232 objects |
| Aura off | Nothing left on, sound included |
| Stage removed and returned | 0 dragons, then 1. It would then have been watched twice; fixed and checked |
| Absurd sizes (−5, one billion) | Held to 10 and 120 |
| Reduced Motion (temporary switch, taken out) | Body, clip, trails and lightning stop. A shockwave ring could freeze on screen when the level changed; fixed, then checked again: no ring in 24 s, even when switched on mid-wave |
| Swimming through it | Pass, not pushed aside |
| Prompts T and Y | Did not appear at first, because the stage loads after the script. Fixed, then pressed for real. The server's values did not change |
| Phone, simulated | Pass: touch chose the lighter level by itself |
| Install tool run twice | Pass: 9,940 objects both times |
| Sound | Loads and plays. **I cannot hear it, so please judge how it sounds** |

Not tested: a real phone, two real clients side by side, a gamepad on the two prompts.

### Speed

Hovering in full view, Automatic graphics, 8 s each, two rounds.

| | Frame | Worst | Triangles | Draw calls | GPU, 1st round | GPU, 2nd round |
|---|---|---|---|---|---|---|
| No dragon | 16.67 ms | 19.3 | 385k to 390k | 547 to 560 | 0.84 ms | 2.80 ms |
| Dragon, aura off | 16.67 ms | 18.8 | 401k to 402k | 568 to 586 | 1.32 ms | 2.93 ms |
| Aura, phone level | 16.67 ms | 19.1 | 400k to 402k | 603 to 635 | 1.65 ms | 2.96 ms |
| Aura, full | 16.66 ms | 18.8 | 402k to 403k | 639 to 640 | 2.49 ms | 3.01 ms |

Lowest graphics, swimming:

| | Frame | Worst | Triangles | Draw calls |
|---|---|---|---|---|
| No dragon | 16.67 ms | 18.8 | 97k | 187 |
| Dragon, aura off | 16.67 ms | 18.5 | 108k | 186 |
| Aura on | 16.67 ms | 18.9 | 108k | 232 |

- Frames are capped at 60 a second. No frame passed 20 ms in these runs.
- GPU time climbed through the first round whatever was shown, so trust the second. There, the full aura costs about 0.1 ms.
- Scripts: about 0.08 ms a frame for the body and 0.02 to 0.04 ms for the aura.
- One 8 s swimming run had 17 slow frames, the worst 249 ms. The Studio view changed size at some point during that measuring, which is the likely cause. Three repeats of 17 s had one slow frame in all, 20.0 ms. They ran at graphics level 10 in the smaller view.
- Simulated phone: 16.67 ms, worst 18.9, 108k triangles, 152 draw calls. That is this computer, not a phone.

### Remaining issues

- The importer fault will come back if the GLB is imported again. Run the tool's `straighten` on the new clip.
- Roblox runs beam pictures up the picture, not across it. Lunara's `Soft` beams may therefore fade at their ends instead of their sides. Seen while building this; Lunara was not changed.
- Between strikes the antlers have no lightning, on purpose.
- Bright water makes glow look paler than on a dark background.
- The dragon and Lunara are both on show, so the lobby is busier than the real game would be.

Captures: `Captures/11e-tidecrown/`, all from Studio's simulated 1080p screen except `phone.jpg` and the import picture. High graphics and the full aura were set for the 1080p ones. The side, rear and aura-off pictures were taken before the eye gleam moved inward to the iris. The prompts are not visible in captures.

**Next task:** owner and ChatGPT review of 11E.

## 11B | Lunara, premium creature showcase · 2026-12-23

Branch `task/11b-lunara-studio`, on top of `task/11b-lunara-kit`. Place saved as **version 118**. **Version 111 is the rollback point.** Not published, not merged.

A display prototype. It is not an egg result, a species or a size anyone can own. Odds, income, ownership, saves and the Moon Manta guardian were not touched. **Task 11's check against the real data store is still outstanding.**

### What is there

- One 90-stud Abyssal Lunara above Plot 8, the last plot to be given out. The server only holds one invisible part tagged `LunaraStage`; every client draws the creature itself.
- Attributes on that part: `Width` (10 to 120), `Look` (a mutation name), `Path` (`Hover` or `Glide`), `Radius`. Changing one rebuilds it live.
- All three supplied models, unchanged: 10,586 + 780 + 240 triangles, eight separate body sections. No stand-in parts.

| Path | Job |
|---|---|
| `LunaraPose` | ChatGPT's swimming pose, exact copy |
| `LunaraConfig` | Every number and colour |
| `LunaraShowcase` | One shared update for all of them, distance levels, removal |
| `LunaraShowcase.LunaraBody` | Body, stroke speed, lean, tail, wing flare |
| `LunaraShowcase.LunaraAura` | Halo, crystals, currents, wakes, ripples, stars, bubbles, surge |
| `LunaraShowcase.LunaraArt` | Picture ids |
| `tools/PlaceLunara.luau` | Builds models, skins and stage in Edit. Safe to run again |
| `tools/MakeLunaraTextures.pl` | Draws the 14 pictures in `Models/Lunara/Textures` |

### Movement

- Bigger is slower: about 4 s a stroke at 30 studs, 7 s at 90. Tips follow late, the tail in three steps.
- Every 15 to 29 s the wings gather, open flat, and the aura surges with them. All clients work out the same times.
- Joints: bending up opened a dark gap under the wingtip. The tip now turns about its belly. Looked at from front, below, above and behind at the strongest poses. **A hairline can still show under the tip at the deepest bend.**

### Looks

| Look | What sets it apart |
|---|---|
| Normal | Supplied colours, white crescent, one thin ring, no crystals |
| Silver | Pale steel plates, white currents, four crystals |
| Golden | Gold plates, white bracelets, two crossed sets of gold rings |
| Diamond | Ice blue plates, ring of long crystals |
| Rainbow | Colours flow through body, wings and tail, six-colour band |
| Abyssal | Violet plates, magenta crescent, braided cyan and violet currents, six crystals, turning vortex on the sand |

### Tested in Studio

| Check | Result |
|---|---|
| 30, 60, 90 studs with a diver | Pass, pictures taken from one spot |
| Largest stays inside the 112-stud plot | Pass: 56.0 of 56 from the middle, crystals included, over 60 s. Before a fix it was 59.8 |
| Lowest point | 4.9 studs above the plot's origin |
| Swimming | Pass: a diver swam straight through at full speed |
| Camera | Pass: distance stayed 12.6 to 13.1 on the way through |
| Reduced Motion (temporary switch, taken out) | Body and crystals still, no particles. Currents kept flowing at first; fixed, and their speed read back as zero |
| Phone, simulated | Pass: touch gets the middle level, 60 beams instead of 83 |
| Removal | Six creatures 1,156 objects, one 192, none 0. After 10 off/on and 12 look changes still 192 |
| Objects made while running | 0 in 25 s with six |
| Install tool run twice | Pass: 9,939 objects both times |

Not tested: pressing an incubator or upgrade prompt beside it (its parts ignore queries and touches), two real clients side by side, a real phone.

### Speed

Same view over the arch, all six plots in sight, 1523×764, desktop.

| Graphics | Creatures | Frame | 99th percentile | GPU | Triangles | Draw calls |
|---|---|---|---|---|---|---|
| Automatic | 0 | 16.67 ms | 17.95 | 2.88 ms | 236,382 | 339 |
| Automatic | 1 | 16.67 ms | 18.11 | 3.11 ms | 250,107 | 436 |
| Automatic | 6 | 16.66 ms | 18.44 | 3.49 ms | 315,618 | 817 |
| Level 1 | 0 | 16.67 ms | 18.38 | 0.49 ms | 144,554 | 142 |
| Level 1 | 1 | 16.67 ms | 18.38 | 0.70 ms | 157,552 | 210 |
| Level 1 | 6 | 16.66 ms | 18.09 | 0.78 ms | 223,497 | 583 |

Frames are capped at 60 a second, so only the GPU time shows the difference. Draw calls are the real cost: about 80 each. "Level 1" changed Studio's drawing level only; the script's own low-graphics rule was seen working on the simulated phone.

### Against the Blender picture

Matched: face, diadem, bracelets, plates, crescent, braided currents and six tilted crystals. Refined after comparing: violet instead of blue plates, thicker currents, larger crystals, more light round the crescent, gentler wing fold.

Still different:

- Studio's light is flatter. The render has softer shading between plates.
- The sea tints everything blue, and the bright sand makes the aura paler than on the render's dark background.
- The glow is strongest close up. From across the lobby (about 260 studs) it is clear and colourful but not overwhelming. The plot, not the model, limits its width.
- The crystals pass in front of the face now and then.
- Silver and Golden look painted more than mirror-like: there is little around them to reflect.

Captures: `Captures/11b-lunara/`. The six look pictures, the size pictures and the two swimming videos were taken before the last joint and skin rebuild; colours did not change. The aura video, close-up, view from behind and phone are from the final version.

**Next task:** owner and ChatGPT review of 11B.

## 11 | Permanent saving and offline earnings · 2026-12-22

Branch `task/11-data-saving`, on top of `task/10-creature-income`. Place saved as **version 111**. **Version 105 is the rollback point.** Not published, not merged.

**Saving to Roblox's real data store is untested.** Studio is not allowed to reach it (error `StudioAccessToApisNotAllowed`), and that setting is the owner's. Everything below ran on mock storage that keeps the same JSON text in memory. Until the setting is on, Studio forgets progress when a playtest ends.

### How it works

| Part | Job |
|---|---|
| `PlayerDataService` | One visit: load, hand out, autosave, last save. The only part that knows about players |
| `ProfileStore` | Loads and saves whole records with a lock, retries and growing waits |
| `ProfileSchema` | Shape of a record, checks, repairs, version upgrades |
| `OfflineEarnings` | The arithmetic |
| `StoreAdapters` | Roblox's store, or the mock in Studio |
| `DataConfig` | Every number and name |

- Inventory, Shells and income keep their existing services. They do not know a player until the profile is in, so nothing can be owned, stolen, placed or earned before then. The avatar is held still meanwhile.
- One record per player, `User_<UserId>`, always changed with `UpdateAsync`. Only the server whose lock is in the record may write. A crashed server's lock ends after 5 minutes.
- Saved about every 90 s (spread out), within 20 s of gaining, losing or moving an item, on leaving, and on shutdown. Never on each collection.
- Items, Shells and earnings are copied in one step, before the services forget a leaving player.
- Clients send nothing. They only see `DataReady` and `DataState`.

### What is saved

- Schema version, first visit, time up to which everything is counted.
- Shells, and Shells owed (fractions, or more than the wallet holds).
- Uncollected Shells of every creature, with fractions.
- Every creature and secured egg, in bag order: id, kind, species, rarity, size, weight, owner, date. Creatures also: mutation, level, egg id, placed or not, spot and direction from the gate. Eggs also: egg type and biome.
- Items that cannot be used right now, with the reason.
- Any section this version does not know is kept. Speed, training, rebirths, upgrades, index, trails, settings, quests and so on can each add one.

Not saved: wild eggs, carried eggs that are not safe yet, guardian anger. Hotbar slots are saved since 11F.3.

### Store names

- `SeaEggPlayers_Dev_v1`: Studio always, and every place not listed in `DataConfig.LivePlaces`, which is empty.
- `SeaEggPlayers_v1`: listed places only. **Before launch, add the live PlaceId.**

### Offline earnings

Income of the creatures placed at the last save × seconds away (at most 8 hours) × 25%. Example: 100 × 3600 × 0.25 = 90,000. It is added in the same write that takes the lock and moves the time forward, so it cannot be paid twice. The card appears after 5 minutes away; shorter absences still pay. COLLECT asks the server for nothing.

### Results

A = automated, fake clock and mock storage (`tools/TestPlayerData.luau`). S = played in Studio, mock storage. 2 = separate clients on one Studio server.

| # | Test | Result |
|---|---|---|
| 1 | New player | Pass A S: 0 Shells, empty bag, no card |
| 2 | Existing profile loads | Pass A S |
| 3 | Balance after rejoining | Pass A 2: 94,413 saved, loaded again plus the offline pay |
| 4 | Creatures after rejoining | Pass A 2 |
| 5 | Secured eggs after rejoining | Pass A 2 |
| 6 | Mutation, size, weight identical | Pass A 2, to the last decimal |
| 7 | Spots on another plot | Pass 2: plot 1 to plot 3, all four creatures |
| 8 | Uncollected Shells restored | Pass A S |
| 9 | Bag earns nothing offline | Pass A S |
| 10 | Offline amount | Pass A S: card showed +90,000 for one hour at 100/s |
| 11 | 8-hour cap | Pass A |
| 12 | Quick rejoining pays once | Pass A: 20 rejoins |
| 13 | Repeated loading, no copies | Pass A: 20 loads, 3 items |
| 14 | Failed load changes nothing | Pass A S: sent away after 36 s, record identical |
| 15 | Failed saves are tried again | Pass A: also when the write arrived but was reported as failed |
| 16 | Two servers | Pass A: second kept out, old one cannot write. Not tried with two real servers |
| 17 | Leaving while loading | Pass A 2: nothing lost, lock given up |
| 18 | Shutdown | Pass S: last write on ending the test had the full balance and no lock |
| 19 | Respawn | Pass S |
| 20 | Stealing and hatching | Pass S: stole an egg, brought it home, saved by itself within 22 s. Saved mid-hatch: one creature, no egg |
| | Real data store | **Untested** |
| | Tapping COLLECT on a phone | **Untested**: the card fits and reads well, but the simulated tap did not register. The mouse works |

The first automated run gave 32 of 38: my test egg used a size that does not exist. The six affected checks passed with a real size in a second, shorter run. The corrected full file has not been run again in one piece.

For the rejoin test a new client was given the first player's saved record, because Studio gives every joining test client a new id.

Reduced Motion (forced by a temporary edit, taken back): card appears at once, nothing drifts, no flying shells.

### Task 10 leftovers

- DIVE, RISE and DASH sit above the hotbar when a phone is held upright.
- At the wallet limit only what fits is taken; the rest stays with the creature. Seen: 10 taken from a pile of 3,065.
- Labels in a crowd move up over each other instead of hiding. Four in a row were all readable.

### Known limits

- After a server crash a player may have to wait up to 5 minutes, and loses what happened since the last save.
- An item that cannot be used is kept in the record, but the player is not told.
- Roblox's own data store limits were not measured. By count, 8 players need well under the allowance.

Recovery: `Docs/DATA-RECOVERY.md`. Captures: `Captures/11-data-saving/`.

### Artwork that would help (optional)

- Loading picture: wide underwater reef, 1920×1080, calm middle, no lettering.
- Game logo with a clear background, about 1024×512.
- A finer golden shell for the card, 512×512, clear background. The one there now is drawn from plain frames.

### Next task

Owner: switch on **Game Settings → Security → Enable Studio Access to API Services** for SeaEggDev, then have the saving checks repeated against `SeaEggPlayers_Dev_v1`.

## 10 | Creature income and Shell collection · 2026-12-22

Branch `task/10-creature-income`, on top of `task/09c-tidegarden-studio`. Place saved as **version 105**. **Version 99 is the rollback point.** Not published, not merged.

### What the player sees

- Placed creatures earn Shells. Each has its own pile, a soft gold ring on the sand and a label: name, rarity, Shells per second, uncollected Shells.
- Swimming past collects. The ring closes, shells pop out and fly to the counter, the counter runs up and the creature hops.
- The Shell counter sits top right, in the strip beside Roblox's own buttons.
- The egg countdown now stands beside the counter while you are near the nests (under it on a narrow screen).

### Rules, all decided by the server

- Income per second = species × size × mutation. `CreatureIncomeService.rateOf` is the one place to add bonuses.
- Species: SunnyPuff 2, Clownfish 4, Butterflyfish 8, SeaTurtle 15, Stingray 35, RoyalPuffer 75, CrystalPuffer 200. Size ×0.8 / 1 / 1.5 / 3 / 6. Mutation ×1 / 1.5 / 2.5 / 5 / 10 / 25. These values already existed.
- Earnings come from the time passed. Nothing ticks per creature.
- Collection reach: the creature's radius + 10 studs, from 8 below it to 24 above. To collect again, swim 4 studs beyond that and come back.
- Whole Shells are paid and the fraction stays with the creature, so nothing is lost or invented.
- Picking a creature up pays its pile once. A creature in the bag earns nothing.
- Clients can only say "Ready". There is no collect request to fake.

Paths: new `CurrencyConfig`, `CurrencyFormatter` (shared), `EconomyService`, `CreatureIncomeService` (server), `Shells`, `ShellIcon`, `ShellHud`, `CollectRings`, `CollectSound`, `CollectEffects` (client). Changed `UiKit`, `InventoryService`, `BaseServer`, `Collection`, `Collection.Labels`, `Collection.CreatureView`, `EggClient.WildEggView`. One new remote: `Shells`.

### Income measured in Studio

| Creature | Time | Earned | Per second | Expected |
|---|---|---|---|---|
| SunnyPuff, Normal | 20.448 s | 40.895 | 2.000 | 2 |
| Royal Puffer, Large, Golden | 20.232 s | 5690.442 | 281.253 | 281.25 |
| Sea Turtle, Huge, Diamond | 20.016 s | 4503.620 | 225.002 | 225 |
| Crystal Puffer, Titanic, Abyssal, in the bag | same run | 0 | 0 | 0 |

### Passed (observed in Studio)

| Check | Result |
|---|---|
| Collect once | Pile 6149.60 plus 103.22 earned meanwhile = 6154 paid + 98.81 left |
| No duplicates | Standing still 3 s, moving about at the edge, and 40 studs above: 0 extra |
| Leave and return | Paid again, only the new earnings |
| Two creatures in reach | Both paid in one pass |
| Six in one swim, keyboard | Piles reset, counter reached the server's balance |
| Pick up | Paid 17 of 17.66 once; a second request was refused; 0 earned in the bag |
| Place again elsewhere | Earning restarted |
| Real egg | Hatched, earned 0 in the bag, 6.03 after 3 s placed |
| Respawn | Balance and piles kept; a dead diver collects nothing |
| Two clients | The visitor got 0 from the other's creature, could not pick it up and never received its pile. Forged messages did nothing. The owner beside them was paid in full |
| A player leaving | The other kept earning |
| Save and load | Exported, turned to JSON, cleared, loaded: same balance, piles and rate |
| Phone emulation (Galaxy A06), both ways up | Counter and countdown clear of the swim buttons |
| Reduced Motion, forced by a temporary test edit | No flying shells, the text stays still, the counter jumps to the amount |
| Abyssal hatch cinematic | Counter hidden while it films, back afterwards |
| Leaks | 20 sweeps of six creatures: 79,714 instances before and after |
| Speed | 60 fps on this PC with 6 and with 48 creatures at lowest graphics. The other 42 were test copies on one client |
| Output | No errors or warnings in any run |

### Found and fixed on the way

- On a phone the DASH button covered the counter.
- With two players, Roblox's player list opened on top of the counter. It now sits above that list.
- Shells burst out behind the camera at swimming speed. Reach went from 7 to 10 studs and the burst stays in view.
- The first pickup sound was silent when measured, so it was replaced.

### Known limits

- Shells and creatures are lost on leaving. Saving is Task 11.
- The counter's shell is drawn from frames until artwork arrives.
- Moving a creature means picking it up and placing it again. That pays the pile first, so no pile travels with the creature.
- Held upright, the DIVE button covers part of the bag bar. That is older than this task and was left alone.

### Pending, needs a person

- A real phone: speed, touch and heat. The emulator runs on this PC's graphics card.
- Listening to the sounds. They loaded and their levels were measured, but nobody has judged them by ear.
- More than two real players.

### What Task 11 must save

| Data | From | Shape |
|---|---|---|
| Shells | `EconomyService.export` | `{ version = 1, shells }` |
| Uncollected Shells | `CreatureIncomeService.export` | `{ version = 1, earned = { [creature id] = amount } }`, fractions included |
| Eggs and creatures | `InventoryService.export` | `{ version = 1, items }`: id, species, size, weight, mutation, rarity, level, placement and the rest |

- Load in this order: inventory, economy, income. Load before the player can act.
- Save all three together, in one record under the user id. Otherwise a crash between them could pay a pile twice.
- Do not save rates or positions of divers. Rates are worked out from config.
- Undecided: whether creatures earn while the player is away. Today they do not.

### Artwork wanted from ChatGPT

All PNG with transparency, no text, no outer glow, light from the upper left.

| File | Size | What |
|---|---|---|
| `shell-icon.png` | 512 × 512 | Golden scallop, seven ribs, dark brown outline 20 px, 24 px empty margin. Must read at 24 px. Used in the counter, labels and flight |
| `shell-icon-side.png` | 512 × 512 | The same shell turned three quarters, for the flying shells |
| `counter-panel.png` | 688 × 240 | Navy glass panel, corners 72 px, thin cyan rim 6 px, faint light along the top. Middle plain so it can stretch: slice 80 px from each side |
| `ring.png` | 1024 × 1024 | Seen from above: thin turquoise rim, fine gold line inside, eight small pearls. Centre fully transparent. White-to-grey version welcome so code can tint it |
| `ring-glow.png` | 512 × 512 | Soft round gold glow, fading to nothing at the edge |
| `shell-spark.png` | 128 × 128 | One small four-point glint, white |

Nothing depends on these. The game works with the drawn versions.

Captures: `Captures/10-creature-income/` (six earning creatures, one income display, the counter, three phone views, two players, one swim recording).

**Next task:** owner review of Task 10.

## 09C | Tidegarden: custom wildlife and reef scenery · 2026-12-22

Branch `task/09c-tidegarden-studio`, on top of `task/09c-tidegarden`. Place saved as **version 99**. **Version 84 is the rollback point**, version 78 is untouched. Not published, not merged.

### What the player sees

- **Whale and shark:** a whale about 90 studs long crosses the deep end with slow tail strokes and passes over the reef. The shark cruises, turns and glides between beats. Both bank into turns.
- **Fish:** striped angelfish, blue tangs and slim darts in schools and pairs. Every fish has its own place, pace and tail beat. All 122 old block fish are replaced.
- **Golden Reef (King Puffer):** golden coral crowns behind him, warm fans and stone.
- **Ember Garden (Ember Lion):** basalt spires, black shelves with orange edges, rust kelp, deep red coral. The purple shelves are gone.
- **Moon Basin (Moon Manta):** a 25-stud pale crystal cluster between two dark coral fans, blue kelp, calm blue sand.
- **Everywhere:** uneven table corals replace the stacked discs. The 44-stud middle lane stays open.

Paths: new `tools/InstallTidegarden`, `ValidateTidegarden`, `TuneReef09C`, `PlaceTidegarden`, `ProfileReef`; changed `ReefLife`, `ReefLifeConfig`, `ReefAmbience`, `ReefDetail`, `ReefGarden`, `WildEggView` (all on the client). Asset numbers and install order are in `src/INSTALL.md`. No server script, remote, guardian, swim, economy or hatch script changed. Everything new is anchored and does not collide.

All ten supplied models are in the game: BlueWhale, ReefShark, ReefTang, SunAngel, FlashDart, EmberShelf, EmberKelp, MoonCrystal, GoldenCrown, TableCoral. Upload copies were turned to face -Z, had thin texture strips widened, and EmberKelp was inside out and is repaired. Shapes are unchanged.

### Passed (observed in Studio)

| Check | Result |
|---|---|
| Steal and escape at each nest | King Puffer, Ember Lion, Moon Manta: woke, chased, gave up at the safe line, egg in the bag |
| Place and hatch | One egg from each of the three nests hatched. The full Abyssal hatch also played, with a test egg |
| Phone emulation, lowest graphics | Egg taken by touch, guardian woke, one catch. Separate escape with the touch stick alone |
| Quality switching | Automatic, lowest, highest and back: nothing doubled, water colour kept |
| Two clients | 11 eggs and 3 guardians for both, separate water colours, two nests robbed at once, the watcher saw the carried egg and the chase. Still fine after one left |
| Reduce Motion | The code path holds all 187 animals still and lets them go again. Switched by a temporary test hook |
| Respawn | One copy of the wildlife, still moving |
| 24 trips between nests and home | Object count, script memory and total memory level out |
| Place tool | Remove and apply twice gives the same result |
| Clean Play before saving | 11 eggs, 3 guardians, Output empty |

### Performance, same ten cameras, same PC, same day

| | Desktop, automatic | Desktop, lowest | Phone size, lowest |
|---|---:|---:|---:|
| Triangles, average: 09B → 09C | 424k → 350k (−17%) | 350k → 236k (−33%) | 372k → 248k (−33%) |
| Triangles, busiest | 639k → 548k | 489k → 342k | 496k → 350k |
| Draw calls | 663 → 639 | 330 → 248 | 337 → 262 |
| GPU time | 3.6 → 2.1 to 3.5 ms | 1.4 → 0.7 ms | 1.0 → 0.7 ms |
| Worst frame | 18.9 → 19.3 ms | 19.9 → 19.4 ms | not noted → 19.7 ms |
| Memory (Studio) | 3,151 → 3,272 MB | not noted → 3,255 MB | 3,243 → 3,173 MB |

The target of 15% fewer triangles on low graphics is met. Average frame time is 16.67 ms, Studio's cap, and no frame passed 20 ms. Studio memory varies by about 100 MB between runs. GPU time varied between two automatic runs. Terrain alone is about 91k triangles on lowest. Client scripts, standing in the reef: wildlife about 0.26 ms a frame, water and plants about 0.85 ms.

### Not tested, or needs a person

- A real phone, a gamepad, sound by ear, and the device's own Reduce Motion switch.
- With two clients, both thieves were caught, so an egg brought home by two players at once is not proven.
- Dropping an egg on purpose and joining late were not replayed. Their scripts are untouched.
- Studio's own Script Analysis window was not read. A separate syntax check of the 09C scripts was clean.

### Remaining visual issues

- The new models are 136 to 2,458 triangles. The shark and shelves look plain from very close.
- The supplied EmberShelf texture is slightly purple. It is tinted charcoal in the game; a corrected texture would be cleaner.
- A faint line is still visible where the water surface ends in the distance, a little stronger on low graphics.
- The old ribbon kelp in the background has visible steps up close.
- Whale and shark positions follow each player's own clock, so two players do not see them in the same place.
- The sanctuary keeps its old block corals.

An independent reviewer scored each round: 09B 4.1, then 7.0, then 7.7 out of 10. It approved the last round on condition of the final Moon and phone fixes, which are in. It did not see them itself.

### Captures, `Captures/09c-tidegarden`

`before-after-1.jpg` and `before-after-2.jpg` (twelve matching cameras, full size in `before/` and `after/`), `models/` (all ten), `wildlife-whale`, `wildlife-shark`, `wildlife-fish`, `play-1-swim-out-steal-escape` and `play-2-home-place-hatch` (the same egg; Studio's recorder stops at 30 seconds, so there are two clips and the diver was moved back to the safe line between them), `play-ember-steal`, `play-moon-steal`, `phone-steal-escape`. In the play clips a test script steered; keys and touches were sent to the game. The play-1, play-2 and wildlife clips were filmed just before the last small colour fixes.

**Next task:** owner review of 09C.

## 09B | Underwater environment polish · 2026-12-22

Branch `task/09b-environment-polish`, on top of `task/09-coral-reef-studio`. Place saved as version 84; **version 78 is the rollback point**. Not published, not merged.

### What the player sees

- **Seabed:** rolling dunes, ripples, hollows, worn limestone and eroded cliffs instead of flat white slabs. Five sand tones blend into each other and change colour towards each nest. 18 arranged beds of grass, pebbles, shells, starfish and coral line the route. The middle stays open.
- **Water:** turquoise near home, deeper blue further out, blended for each player along the swim. Real water overhead, longer sun shafts, softer light strands that follow the dunes, a little haze.
- **Golden Reef (King Puffer):** golden stone, tall yellow tube coral, orange fans, warm light.
- **Ember Garden (Ember Lion):** dark volcanic rock, black spires, red and orange coral, red-brown sand, slow embers.
- **Moon Basin (Moon Manta):** deep blue sand, pale crystals, blue kelp, violet coral, cool light.
- **Life:** schools that bank through turns, small reef fish around each nest, distant shapes, bubbles from rocks, drifting specks, swaying fans and grass.
- **Sound:** quiet ocean beds, rare distant calls, bubbles from the rocks, a different murmur at each nest. All use existing Roblox library sounds. Nothing was uploaded.

Paths: new `ReefLifeConfig`, `ReefLife`, `ReefSound`, `tools/ReefTerrain09B`, `tools/ReefPolish09B`; changed `ReefAmbience`, `ReefGarden`. Everything new is drawn on each client or is non-colliding scenery. The dunes are solid Terrain. No server script, remote, guardian, egg, swim, economy or UI script changed.

Rebuild in Edit mode: run a clone of `ReefTerrain09B`, then a clone of `ReefPolish09B`. Old sand and stone parts are kept but invisible, because guardians still steer by them. Original colours are kept in `Was09B` attributes.

### Passed (observed in Studio)

| Check | Result |
|---|---|
| Steal, chase, escape at each nest | King Puffer, Ember Lion, Moon Manta: egg reached the bag each time |
| Guardians and the new ground | 3,213 samples while chasing, none inside the terrain |
| Phone emulation, lowest graphics | Taken by touch, one catch, one escape. 60 fps, colours and route still clear |
| Sounds | All looping beds load; the near ones play |
| Clean Play from the saved place | 11 eggs, 3 guardians, Output empty |

### Performance, same ten cameras, same PC, same day

| | Task 09 | 09B | 09B, lowest graphics, phone size |
|---|---:|---:|---:|
| Frame time | 16.67 ms | 16.67 ms | 16.67 ms |
| Worst frame | 19.4 ms | 19.2 ms | 18.6 ms |
| GPU time | 2.24 ms | 3.07 ms | 1.04 ms |
| Triangles, average / busiest | 303k / 503k | 424k / 635k | 372k / 496k |
| Draw calls | 530 | 663 | 337 |
| Memory (Studio) | 3,160 MB | 3,237 MB | 3,243 MB |

60 fps is Studio's cap. The added triangles are about 40% and come mostly from the terrain; new planting is about 39k. Lowest graphics removes few triangles, so a real phone is the open question. The 09B column was measured just before one last change, which moved the drifting specks further from the camera.

### Remaining visual issues

- Reef fish and distant silhouettes are simple shapes. Up close, or against bright water, they look plain.
- The supplied purple Ember shelves and green ribbon kelp cannot be recoloured, so the shelves stay purple in the Ember Garden.
- Table corals and some old coral pieces are blocky next to the new ground.
- A few bubbles can still pass close to the lens.
- The sanctuary side keeps its flat floor. Only its water, light and edge changed.

### Custom models needed from ChatGPT

GLB, one mesh each unless noted, same clean low-poly style as the current creatures, soft bevels, matte base-colour texture, no glow, pivot at floor centre (fish: body centre, nose towards -Z).

| Asset | Size in studs | Purpose | Budget |
|---|---|---|---:|
| Whale silhouette, body and tail separate | 60 long | Slow distant shape in deep water | 1,500 tris |
| Large ray or shark silhouette, tail separate | 24 long | Second distant shape | 800 tris |
| Three reef fish: tang, angelfish, slim dart | 1.2 to 2 long | Schools and nest fish; must not resemble a pet | 150 tris each |
| Ember shelf, dark basalt with orange rim | 9 x 7 x 6 | Replaces the purple shelf in the Ember Garden | 1,200 tris |
| Ember kelp, rust to orange | 3 x 12 x 3 | Warm kelp for the Ember Garden | 600 tris |
| Moon crystal cluster, pale blue, matte | 8 x 12 x 8 | Main landmark behind Moon Manta | 900 tris |
| Giant golden coral crown | 22 x 18 x 14 | Main landmark behind King Puffer | 2,500 tris |
| Table coral, uneven organic edge | 18 x 9 x 18 | Replaces the disc-shaped table corals | 1,500 tris |

### Pending, needs a person

- A real phone and a gamepad.
- Listening to the sound balance during a chase and a hatch.
- The device's own Reduce Motion switch. The code holds the scenery still, but Studio cannot turn it on from a script.
- Two or more players in the new scene. No shared system changed, but it was not run with two clients.
- Hatching and placing were not replayed after this change. Their scripts are untouched.

### Captures, `Captures/09b-environment-polish`

`before-after-1.jpg` and `before-after-2.jpg` put all twelve matching cameras side by side; full-size stills are in `before/` and `after/`. After-stills 09 and 11 were taken on a simulated 1080p screen, so they show slightly less at the sides.

| File | Shows |
|---|---|
| `swim-out.mp4` | Out of the sanctuary, into the reef, along the central route |
| `king-approach.mp4`, `ember-approach.mp4`, `moon-approach.mp4` | Swimming up to each nest |
| `king-escape.mp4`, `ember-escape.mp4`, `moon-escape.mp4` | Steal, chase, safe line |
| `fish-and-plants.mp4`, `seabed-and-caustics.mp4` | Fish and plants; seabed close-up, light and shafts |
| `overhead-map.mp4` | The reef from just under the surface |
| `phone-lowest-graphics-escape.mp4`, `phone-lowest-graphics-caught.mp4` | Phone screen, lowest graphics |

Eggs and swimming used real key and touch input; a script steered the camera.

**Next task:** owner and ChatGPT review of 09B.

## 09 | Coral Reef expansion · 2026-12-22

Branch `task/09-coral-reef-studio`, from `task/09-coral-reef`, on top of 08B. Brief: `Tasks/09-CORAL-REEF.md`. Place saved as version 78; version 69 is the 08B rollback point. Not published, not merged.

### What is in the reef now

- **Seven eggs, seven creatures:** all 19 supplied GLB models are imported and used. No placeholders. SunnyPuff, its egg and King Puffer are unchanged.
- **Ember Garden**, guarded by Ember Lion, on the outbound left at (66, 672). **Moon Basin**, guarded by Moon Manta, further in at (79, 787). Three eggs each, so 11 wild eggs instead of 5.
- **Nests:** each egg has a sand cup with a worn stone rim and short coral, the guardian has a swept bed, and rocks and coral form a pocket behind it. Built from the existing reef kits plus the supplied shelves, kelp and fan coral. The lane side is open.
- **Life:** two schools of sun darts, swaying kelp and fans, light shafts, sleeping guardians that settle onto the sand and breathe.

Paths: new `ReefGuardianPose`, `ReefGarden`, `tools/InstallReef09`, `tools/DressReef09`; changed `CreatureConfig`, `EggConfig`, `EggService`, `GuardianVisual`, `SwimClient/EggMotion`. No new remote.

### Differences from the supplied files

- **Ember Garden moved** from (67, 660) to (66, 672). At 660 it stood inside the large table coral.
- **`tools/DressReef09` is new.** It also moved five existing pieces that stood inside a nest or hid its eggs: three coral clusters and two kelp groups. Nothing was deleted.
- **`GuardianVisual`** waits for both rigs on a slow join, so a new guardian can never appear as King Puffer.
- **`ReefGuardianPose`** lets a sleeping guardian rest on the sand. It hovered before.
- **`ReefGarden`** also does less work at low graphics levels, not only on touch.
- **`EggMotion`** measures each shell all the way round. The new shells are ribbed, and measuring one side only left palms up to 0.32 studs inside the Titanic Sting Egg and uneven on the Coral Egg. Now at most 0.06 for every egg. The hold itself is the same.

### Passed (observed in Studio)

| Check | Result |
|---|---|
| Spawn table | 7 entries. 40,000 rolls: 40.1, 25.0, 15.0, 10.1, 5.9, 2.9, 1.0 % |
| Config tables | Egg and creature configs agree, all finished |
| Hands on shell | All 7 eggs at Small, Normal, Titanic: within 0.06 studs |
| Hatching | All 7 on normal timing. Full Abyssal for Sea Turtle and Crystal Puffer. `Reduced` setting for the 6 new species, Normal and Abyssal, camera never moved |
| Mutations | All 42 looks side by side, eyes clear in each |
| Both guardians | Sleep, wake, anger, chase, lunge, catch, return, sleep. Ember Lion's lunge was dodged, Moon Manta's hit |
| Drawn guardian and real body | Within 1.6 studs while chasing. Up to 4.9 asleep, by design: it rests on the sand under the hidden body |
| Eyes | Never open and closed together in 2,341 frames |
| Sockets | Titanic eggs fit all 6. Each was stolen and returned |
| Ways out | Two from each nest, swum to the safe line or the open lane |
| Drop, death, early placement | Egg back in its nest, back in its nest, refused with the egg kept |
| King Puffer | Steal, chase, safe line as before |
| Two clients | Two nests robbed at once, each guardian kept its own thief. Four simultaneous grabs at one nest under a 3G-like delay: one winner each time |
| Phone emulation, lowest graphics | Stolen by touch, two lunges dodged, egg secured. 60 fps |
| Streaming | Swim home and back: rigs, nests and garden return, no duplicates |
| Clean Play from the saved place | 11 eggs, 3 guardians, Output empty |

**Performance**, ten fixed cameras, same path as 08B: 60 fps at every view (capped), worst frame 19.0 ms. Triangles 220k to 284k on average, busiest view 413k to 518k. Draw calls 506 to 519.

### Limits and remaining issues

- **Economy:** 11 wild eggs instead of 5, and rarer species in the pool, mean more income per trip. Income, chances and cooldowns were not touched.
- In the two-nest test the second diver was caught because the swim key did not reach that window. Both chases did overlap.
- During the two-client test Roblox logged that optimized copies of the new textures did not exist yet. The textures drew correctly.
- The nest sign and warnings use King Puffer's distances for all three. The numbers are the same today.
- Movement in the recordings was steered by a script with real key and touch input. Creatures for the base clip were placed by script.

### Pending, needs a person

- A real phone and a gamepad.
- The device's own Reduce Motion switch with the new garden. Studio cannot turn it on from a script.
- Owner's eye on guardian size and difficulty.

### Captures, `Captures/09-coral-reef`

| File | Shows |
|---|---|
| `overhead-full-biome-map.jpg`, `overhead-full-biome.mp4` | The whole reef from above. Water surface, haze, caustics and light shafts hidden for this view only |
| `overhead-lane-ingame-water.jpg` | From just under the surface, haze thinned |
| `reef-flythrough.mp4` | Gate, arch, all three nests, real in-game look |
| `ember-escape.mp4`, `ember-caught.mp4`, `ember-lunge-dodged.mp4` | Ember Lion |
| `moon-escape.mp4`, `moon-caught.mp4`, `moon-lunge-hit.mp4` | Moon Manta |
| `seven-hatches-side.mp4` | Every species hatching, from the side |
| `abyssal-turtle-and-crystal-puffer.mp4` | Two full Abyssal hatches |
| `creatures-on-base.mp4` | The six new creatures living on a reef |
| `phone-lowest-graphics-escape.mp4` | Touch controls, lowest graphics |
| `two-players-race.mp4` | Two divers, one egg |

Stills show the nests, the awake guardians, Titanic eggs and all species in all mutations. `frames-*.jpg` are key-moment sheets.

**Next task:** owner review of 09.

## 08B | Premium egg handling polish · 2026-12-22

Branch `task/08b-animation-polish`, on top of `task/08-egg-handling-studio`. Brief: `Tasks/08B-PREMIUM-EGG-HANDLING.md`. Place saved as version 69. Not published, not merged.

### What the player sees

- **Pickup:** the chest settles onto the egg and the egg rocks loose before it rises. It comes free slowly, then the water helps it up. Sand puffs out beneath it and bubbles rise from the nest.
- **Carry:** the egg lags a little when the diver speeds up, stops, turns or climbs, then swings back. Bigger eggs swing slower, hang lower, slow the body's tilt and lengthen the kicks. The body banks in turns and flattens in a dash. A few bubbles slip out now and then. Speed and controls are the same.
- **Placement:** the egg touches down, rocks once and is flat when the hatch starts. A ring of sand, small bubbles and a muffled bump mark the contact. Palms roll downward as the hands open, then the body returns to swimming.
- **Rapid use:** an egg still on its way down finishes its landing when the next item comes out. Before, it was cut short.
- `Reduced`, `Off` and the device's reduced-motion setting use the plain handling, without sand, bubbles or sway.

Paths: new `src/StarterPlayerScripts/SwimClient/EggWater`; changed `SwimClient/EggHandling`, `EggMotion`, `SwimPose`, `EggClient/init`, `EggClient/EggEffects`. No server script, remote, hatch script, probability or uploaded asset changed. Sounds and textures ship with Roblox.

### The 31 frames without an egg

- Repeating the run with a better meter showed an egg in every frame. The Task 08 meter counted only the drawn copy.
- The watcher was 617 studs from the diver for part of that run. Beyond 155 studs the game shows the server's own egg instead of the copy, so the old meter wrote "no egg".
- Reading the code turned up a real risk: the server's egg could stay hidden if a diver was still loading in. It is now shown whenever no copy is drawn in its place.

### Bugs found and fixed while testing

- On small and wide bodies an arm fell up to 0.11 studs short of the shell during a landing. The egg now comes slightly closer.
- Palms were off the shell for a moment while an egg grew out of the bag.
- Rapid placement cut landings short.
- Other players could see a forearm pass through the shell when the thief faced away from the egg. The arms now wait for the body to turn.
- Sand and bubbles could not be seen on the bright floor, so both were given darker colours.

### Passed (observed in Studio, Output empty)

"No egg" means a frame where a held egg was not drawn at all. It was 0 in every run below.

| Test | Observed |
|---|---|
| All five sizes carried, 948 frames | Palms 0.03 studs into the shell once the hands had closed |
| Titanic: turns, dive, climb, two dashes, 621 frames | Palms constant |
| Pickup from front, rear and side | Reach, settle, lift and swim run together |
| Steal, escape and safe line in one take, 1,413 frames | Palms constant, one egg throughout, no second pickup |
| Same egg placed by mouse click | Lands, hatches |
| Close placement: own, tiny, wide and blocky body, three sizes, ahead and to the side | Palms on the shell to the sand, egg rests at 0.00 |
| Tall and Rthro bodies | Palms constant |
| Placement from 73.9 studs (limit is 70 plus 6 allowed for delay) | Accepted and lands. 78 studs is refused and the egg stays in hand |
| Four eggs placed one after another, 0.1 s apart | Four landings, four creatures |
| 12 hotbar swaps, 0.1 s apart | Never two eggs or none. Palms off the shell in 4 of 144 frames |
| Forced 15 frames a second, Small and Titanic | Palms constant |
| Titanic Abyssal hatch after a landing | Full cinematic, camera back at 6.4 s, one reward |
| `Reduced`, `Off` | Hatch works, no sand or bubbles |
| Phone emulation, 705 × 338: touch steal, swim, dash, PLACE | Pass |
| Frame time, phone emulation on this PC | 16.7 ms empty-handed, carrying and landing; at most 4 water emitters |

Two clients, watched from the second player:

| Test | Observed |
|---|---|
| Both reach for one egg, 0.15 s apart | One gets it, the other eases back |
| Delayed network: 3G preset, about 0.37 s ping, 0.5 % loss | Used for the next four rows |
| Steal, dashes and safe line | One egg throughout, 725 frames |
| Egg dropped 0.05, 0.3 and 0.55 s into the lift | Egg leaves, body eases back |
| Switching items, 13 times | One egg or none, as held |
| Close, far and three rapid placements | Five landings seen |
| A client joins while another holds an egg | Egg in hand at once |
| Watcher leaves to 1,400 studs and returns | Egg in hand at once |
| Death and respawn with an egg | Egg back in hand, still in the bag |

### Limits and remaining issues

- A close landing now takes 0.37 to 0.42 s, to leave room for the settle. At 8 studs with a Small egg it was 0.35 s. The reward still arrives at 0.9 s and the server timing is the same.
- The forced 15 frames a second, the 73.9 and 78 stud placements and the Rthro body were measured before the last landing edit. They were not repeated after it. All other sizes and bodies were.
- R15 hands have no finger joints. Wrists, palms and elbows are posed; fingers cannot be.
- Reconnect was tested by one client leaving and a new one joining. Studio gives it a new player, so the same account returning was not tested. Bags are not saved yet.
- On a slow network another player's hands need about 0.1 s to reach an egg that has already been taken. The news arrives late.
- After the arm fix, the spectator steal was repeated without added delay. The slow-network runs and the two-player race came before it.
- An egg caught by the guardian during the lift itself was not staged. Dropping during the lift was, and being caught while carrying was.
- The contact sound plays without errors, but I cannot hear it. Please judge it by ear.
- Motor6D bodies: arithmetic only, as in 08.
- Pending by hand: a real phone, a gamepad, more than two players.

### Captures, `Captures/08b-animation-polish`

| File | Shows |
|---|---|
| `01-steal-to-home.mp4` | One take: steal, escape, safe line |
| `02-home-place-hatch.mp4` | The same egg: into the reef, mouse placement, hatch. A second clip because the recorder stops at 30 s |
| `03-pickup-front.mp4`, `04-pickup-rear.mp4`, `05-pickup-side.mp4` | Pickup from three sides. 03 and 04 end with the guardian catching the diver |
| `06-sand-and-bubbles.mp4` | Nest close-up |
| `07-all-sizes.mp4` | Small to Titanic |
| `08-turn-dive-dash.mp4` | Titanic: turns, dive, climb, dashes |
| `09-place-close-and-far.mp4` | Huge close by, then Large far away |
| `10-abyssal.mp4` | Titanic placement into the Abyssal hatch |
| `11-phone-place.mp4`, `12-phone-steal.mp4` | Phone emulation, by touch |
| `13-spectator-steal.mp4`, `14-spectator-place.mp4` | What another player sees |
| `15-two-players-one-egg.mp4`, `16-spectator-slow-network.mp4` | The race, and the 3G run. Both before the last arm fix |

Twelve `frames-*.jpg` sheets show key moments. Forced sizes and mutations, fixed camera angles and starting positions used temporary test helpers, since removed.


## 08 | Realistic egg handling · 2026-12-22

Branch `task/08-egg-handling-studio`, on top of `task/08-egg-handling` and Task 07D. Brief: `Tasks/08-EGG-HANDLING.md`. Place saved as version 63. Not published, not merged.

### What the player sees

- **Pickup:** holding the prompt makes the diver dip and reach for the real egg. Letting go eases back. The lift starts only when the server approves the theft.
- **Carry:** both palms stay on the shell, elbows bent and pointing out. Bigger eggs sit farther forward and trail a little in turns. Crossing the safe line does not start a second pickup.
- **Placement, close:** the diver lowers the egg to the sand by hand. **Farther away:** the diver turns to the spot, pushes the egg off, and a short current with a fading wake carries it.
- Then the hatch from 07D plays. Its scripts, the odds, the reward clock (0.9 s), the chase and the speeds are unchanged.
- Only the drawn body dips. The character, hitbox and camera do not move.

### Differences from the supplied files

- `EggHandling` and `EggMotion` were rewritten. The supplied poses did not keep the hands on the shell for every size and body.
- New `ArmSolve` works out shoulder, elbow and wrist from the avatar's own arm lengths, for either joint type. Arms never stretch.
- The egg's shape is measured from its mesh, so palms meet the real shell.

Paths: `src/StarterPlayerScripts/SwimClient/` new `ArmSolve`, `EggMotion`, `EggHandling`; changed `SwimPose`, `Collection/HatchView`; server `EggService`, `HatchService`, `HeldItem` (cosmetic attributes only). No remote and no asset was added.

### Bugs found and fixed while testing

- When another player won the egg mid-reach, the diver snapped upright. It now eases back.
- A far placement behind the diver sent the egg through the body. The diver now turns first.
- Hands opened while a dropped or caught egg was still shrinking, and let go when swapping eggs.
- Palms drifted off the shell near the end of a close landing.

### Passed (observed in Studio, Output empty)

| Test | Observed |
|---|---|
| Hold, Small to Titanic | Palms 0.03 studs into the shell, forearm centre about 0.48 outside it, elbows bent about 100° |
| Steal, escape with dashes and turns, safe line, home | 957 and 1,627 frames measured, palms constant, never two eggs or none |
| Titanic hard turns, climb, dive, dash | 583 frames, palms constant |
| Tiny, wide, tall and Rthro bodies, Small and Titanic | Palms constant, elbows 79 to 105° |
| Placement at about 3 studs (refused), 10 and 64; ahead, side, behind | Refused egg stays in hand; accepted egg rests on the sand; one creature each |
| Cancel, drop, caught, death, respawn, quick hotbar changes, place and swap | Hands and egg follow, nothing left behind |
| 60 and forced 15 frames a second | Pass |
| Ordinary hatch; full Titanic Abyssal after a landing | Played once, one reward, camera returned |
| Swim key during the Abyssal hatch | Camera back after 0.23 s, one reward |
| Creature placed right after its egg | Accepted, no egg left over |
| Creature in hand | Held as before |
| `Reduced`, `Off` | Previous handling, hatch works |
| Phone emulation 705 × 338 | Steal by touch and Huge placement pass |
| Two clients | Watcher sees dip, lift, carry and landing with palms on the shell; one reward |
| Two players reach for one egg | One gets it. The loser snapped upright: failed, then fixed |

### Limits of these tests

- The fix for the lost race was checked by removing the egg mid-reach with one player, not by repeating the two-player race. Steals and placements in all sizes were repeated after it.
- The same edit eases the body back when an egg is lost during the lift. That case was not tested on its own.
- Clips 01 to 09 were recorded before that last edit.
- In the two-client run the watcher had 31 frames with no egg drawn. That is probably the switch from the stolen egg to one from the bag, before the landing, but it was not traced. The part of the landing that was logged had no gap.
- Motor6D: Studio only built AnimationConstraint bodies here, so Motor6D was checked as arithmetic only.

### Not tested

- Reconnect.
- Added network delay (the two clients had only Studio's own).
- Far placement at a full 70 studs (64 was the farthest tried).
- By hand: a real phone, a gamepad, more than two players.

### Captures, `Captures/08-egg-handling`

| File | Shows |
|---|---|
| `01-steal-to-home.mp4` | Uncut, normal speed: steal, escape, turns, safe line, home |
| `02-home-place-hatch.mp4` | The same egg: swim in, turn, dive, close placement, hatch. A second clip because the recorder stops at 30 s |
| `03-pickup-behind.mp4`, `04-pickup-front.mp4` | Pickup from two sides |
| `05-turns-side.mp4` | Titanic turns, climb, dive, dash |
| `06-all-sizes.mp4` | Camera circling all five sizes |
| `07-place-close.mp4` | Close placement and silver hatch |
| `08-abyssal.mp4` | Far Titanic placement and the full Abyssal hatch |
| `09-titanic-caught.mp4` | Titanic steal, then caught; earlier build |
| `10-phone-place.mp4`, `11-phone-steal.mp4` | Phone emulation. In 10 the first steal does not start because the prompt was off screen |
| `12-player2-steal.mp4`, `13-player2-place.mp4` | What another player sees |

Six `frames-*.jpg` sheets show key moments. Clips that start at home, and the forced sizes and mutations, used temporary test helpers, since removed.

Followed by 08B.

## 07D | Complete hatching system · 2026-12-22

Branch `task/07-hatch-complete`, on top of 07B, with `task/07-hatch-handoff` merged in. Brief: `Tasks/07D-START-HERE.md`. Not published, not merged.

### What a hatch looks like now

- **Seven egg hatches (your own eggs):** Sunstripe sunburst, Anemone tentacles, Coral branches, Shell fan, Sting lightning, Crown, Prism crystals. Each has its own build-up and hit time, 0.5 to 2 s, and the creature stays readable for about 1.5 s after.
- **Mutation layers on top:** Silver crescents, Golden rain, Diamond facets, Rainbow ribbons.
- **Abyssal: the 5.4 s Supernova.** Cracks, blade of light, growing black hole with disk and lightning, collapse, one empty beat, column, five shockwaves, portrait with a broken halo, then the camera returns.
- **Other players see Collapse**, a 2.45 s black hole, from their own camera. It is also the fallback.
- **Reduced, Off and reduced-motion** keep the short reveal from 07B and never take the camera.
- The server, hatch time (0.9 s), odds, rewards and swimming are unchanged.

### Differences from the supplied files

- Lines are solid colour on sand, because added light turns white there. A dark blue disc behind the creature gives contrast. The Supernova uses added light on its own dark stage.
- The dark stage fades nearby parts and labels on the owner's screen only, and puts them back afterwards.
- The Supernova camera starts only if the diver is at rest. Any key, click, movement or respawn gives it back in about 0.25 s.

### Bugs found and fixed while testing

- A second Abyssal egg hatched during the first lost its camera.
- A click to skip the Supernova also put the new creature down, far from where the player meant. Placing now waits until the camera is back.
- Rainbow ribbons and Sting's lightning crossed the creature's face.
- The "YOUR REEF" label showed over the Supernova.

Paths, all in `src/StarterPlayerScripts/Collection/`: new `HatchLines`, `HatchMoves`, `HatchDirector`, `HatchSupernova`, `HatchCollapse`; changed `HatchView`, `HatchSpectacle` (cleanup after 7 s), `Placement`. No asset was uploaded.

### Live gameplay tests (real server hatch of a Sunstripe egg)

| Test | Observed | Result |
|---|---|---|
| Hatch and place with real key and click, Normal | One creature in the hotbar, then placed | Pass |
| Abyssal with a real key and click (mutation forced by a Studio-only switch) | Full Supernova, camera back, one creature | Pass |
| Five hatches in a row | Five creatures, no shows left | Pass |
| Abyssal then Abyssal; Abyssal, Golden, Abyssal | One show at a time, camera restored, one creature each | Pass after fix |
| Creature placed during the show: Golden, Rainbow, Abyssal early and late, Titanic Rainbow, Titanic Abyssal | Show gone within 0.1 s, camera normal | Pass |
| Swim key during the Supernova | Camera back 0.23 s later, diver moved | Pass |
| Click during the Supernova | Camera back 0.24 s later, nothing placed | Pass after fix |
| Reset during the Supernova | Creature kept, camera and hidden parts restored | Pass |
| `Reduced` and `Off`, Rainbow and Abyssal | No new show, camera never taken | Pass |
| Two clients, one Golden and two Abyssal | Owner 3 creatures, watcher 0. Watcher's camera did not move | Pass |

### Temporary previews (client only, stand-ins for the six unfinished eggs and creatures)

All 42 combinations ran on the final code in phone emulation, with no errors in the output. On desktop the 35 non-Abyssal ones and all seven Abyssal ones also ran, before the last small fixes; 11 non-Abyssal ones were recorded again after them. Frames of each egg were looked at. Titanic Abyssal was previewed too. The preview scripts have been removed and no production config was changed.

### Cost, measured in Studio

| Case | Peak beams | Frame time, mean / 95% / worst |
|---|---|---|
| Desktop, stage one | 211 (Rainbow Coral) | 16.7 / 18.2 / 20.0 ms |
| Desktop, Supernova | 302 | 16.7 / 17.9 / 21.2 ms (worst: Titanic) |
| Desktop, watching Collapse | not counted | 16.7 / 17.8 / 19.2 ms |
| Phone emulation 705 × 338, stage one, 35 in view | 129 | 16.7 / 17.8 / 19.8 ms |
| Phone emulation, Supernova | 146 | 16.7 / 17.8 / 19.1 ms |

- Beam peaks are **above** the brief's offline figures (208 desktop, 115 touch). Coral and the Supernova are the heavy ones.
- Frame rate is capped at 60 and phone emulation uses this PC's hardware, so this does not show how a real phone performs.
- In the two-client test the watcher's window ran at about 15 frames a second for part of the time. That looks like Studio slowing a window in the background, but it was not proven. The same view alone in the main window held 60.

### Captures, `Captures/07-hatch-system`

- Live: `live-hatch.mp4`, `live-abyssal.mp4` (owner view), `two-players.mp4` (watcher view, partly behind their own diver).
- Previews: `mutations.mp4` (Sunstripe × 5, then Anemone, Coral, Shell), `eggs-watcher.mp4` (Sting, Crown, Prism, then Collapse as a watcher sees it), `phone.mp4`.
- Frame sheets: `live-abyssal`, `mutations`, `eggs-watcher`, `phone-eggs`, `abyssal-other-eggs`. `grid-normal-silver` and `grid-golden-diamond` were taken before the lightning fix.

### Still needed

- `AbyssalSupernova.wav` and `AbyssalCollapse.wav` are in the repository but not uploaded; that needs the owner's approval. Existing sounds play instead. Once uploaded, a Sound with that name inside `Collection` is picked up.
- Real egg and creature models for the other six species.
- By hand: a real phone, how the sound feels, a gamepad, touch to skip, more than two players.

**Next task:** owner review of 07D.

## 07B | Hatching effects · 2026-12-22

Branch `task/07-hatch-vfx`, on top of Task 07. Brief: `Tasks/07B-HATCH-VFX.md`. Awaiting owner review. Not published.

### What changed from the supplied files

The supplied `HatchSpectacle` and `HatchView` were installed as written and tested first. All six hatches ran without errors, but the effect was hardly visible: its beams use added light, which turns white on the pale sand. The drawing was therefore rebuilt, keeping the design, timing and limits of the brief.

- **Solid colour instead of added light**, so purple, cyan and gold stay that colour on sand and sky.
- **From Diamond or Epic up:** a dark portal behind the creature, a light or deep glow that sets the creature off, and colour staining the sand inside the first shockwave.
- **Abyssal:** black portal, violet and cyan ribbons, crystals, six lightning bolts, four shockwaves. **Rainbow:** a full spectrum round the portal, with crystals and rays in every hue.
- Ribbons are tapered and whirl off the rim. Crystals have a lit side. Silver and Golden have rings, ribbons and crystals but no portal, so each step up is clearly stronger.
- Shell pieces that would fly at the camera go sideways, so the face stays clear.
- The creature is lifted to the middle of the portal for rare hatches.
- **Preview:** while your own reveal runs, the see-through placement preview hides and only its ring shows. You can still place at once.
- **Announcement banner:** moved to the top edge. On a phone it lay across the creature. It keeps its old place while an egg is being carried.
- **Hatching in a hurry:** at most two of your own shows run at once and the plainest gives way, so a Normal hatch cannot cut off an Abyssal one.

Paths: `src/StarterPlayerScripts/Collection/HatchSpectacle.luau`, `HatchView.luau`, `Placement.luau` and `src/StarterPlayerScripts/EggClient/EggHud.luau`. No server script, chance, income, inventory rule or camera was changed. No asset was uploaded.

### Tests, observed in Studio

| Test | Observed | Result |
|---|---|---|
| Six mutations, Normal size, same framing | All hatched, face visible in the frames checked, strength rises with rarity | Pass |
| Titanic Abyssal and Titanic Rainbow, placed with a real click | Recorded. The Abyssal one was then placed again with a second click | Pass |
| Titanic at the side fence and in the back corner | Hatched and stayed readable; spots over the edge were refused as before | Pass |
| Legendary rarity without a mutation | Gold version of the portal, seen as a held test frame only | Pass, dev only |
| Six eggs placed 0.2 s apart, mixed mutations | 6 creatures, never more than 2 shows, no shells left | Pass |
| Same egg placed twice | Second refused | Pass |
| Bag full at 40 | Egg swapped for its creature, still 40 | Pass |
| Reset in the middle of a reveal | One creature kept, nothing left behind | Pass |
| `SeaEggHatchFX` = `Reduced` | One thin still ring, 4 beams | Pass |
| `SeaEggHatchFX` = `Off` | No effect, hatch works | Pass |
| Two clients close together | Watcher saw the lighter version, their camera did not move, only the owner got the creature | Pass |
| No `AbyssalBloom` sound present | Existing sounds are used, no errors | Pass |
| Output during all runs | Empty | Pass |

The fence, bag, reset, Reduced and Off tests ran before the last small change (two shows at once). The hurry test was repeated after it.

### Cost

| Case | Objects | Frame time, mean / 95% / worst |
|---|---|---|
| Desktop, six hatches in a row | up to 662 | 16.67 / 18.13 / 22.49 ms |
| Desktop, two shows at once | 1,025 | 16.67 / 18.06 / 20.16 ms |
| Phone emulation, 705 × 338, lighter version | 364 | 16.66 / 18.06 / 19.00 ms |

Script time on this PC per frame: Normal 0.05 ms, Diamond 0.16, Abyssal 0.18, Rainbow 0.24. Building a show takes 0.7 to 3 ms once. Frame rate is capped at 60, and phone emulation uses this PC's processor and graphics, so these numbers do not show how a real phone performs.

### Captures, `Captures/07-hatch-vfx`

- `titanic-abyssal.mp4`, `titanic-rainbow.mp4`: real clicks, normal camera, normal speed.
- `six-mutations.mp4`: all six in order, eggs placed by a test script.
- `phone-emulated.mp4`, `02-phone-emulated.jpg`: Studio's phone emulation, not a real device.
- `01-abyssal-corner.jpg` (taken before the banner moved), `03-watcher-view.jpg`, `04-reduced-motion.jpg`.
- `05-legendary-dev.jpg`: a frozen test frame, not gameplay. No Legendary species is finished yet.

Mutations and sizes were forced with the Studio-only switches. They are unset and the place is saved in Edit mode.

### Pending

- `Models/HatchFX/AbyssalBloom.wav` is not uploaded. It needs the owner's approval. The code picks it up when a Sound named `AbyssalBloom` is added under `HatchView`.
- Frame rate on a real phone, how the sounds feel, and more than two players.

## 07 | Dynamic eggs, free placement, instant hatching, mutations and collection · 2026-12-22

Branch `task/07-creature-collection`, from main after egg stealing was merged. Awaiting owner review. Not published. No currency collection, trading, monetization or new biome.

### What changed

- **Wild eggs (07A):** five positions in the Coral Reef nest, each rolled on its own by the server with a unique ID. All players see the same eggs. New eggs every 5 minutes, a secured egg's position refills after 30 s. A carried egg is never rerolled. Approaching shows name, rarity, size, weight and the steal prompt. Rare and better eggs send up a glow in their rarity colour. `WildEggs` handles any number of nests; a nest is one entry in `EggConfig`.
- **Seven species:** all configured with the brief's chances and income. Only SunnyPuff is `finished`, so normal play rolls 100% Sunstripe Eggs until artwork arrives. The other six are plain translucent balls named "(DEV)", reachable only in Studio with a test switch.
- **Inventory and hotbar (07B):** crossing the boundary secures the egg, restores speed, ends the chase and puts the egg in hand. 40 bag slots, six hotbar slots with pictures, keys 1 to 6, B for the bag. The clam delivery from Task 06 is gone.
- **Placement (07C):** see-through preview with a green or red ring, R to turn, click, tap or button to confirm. Client and server use the same `PlacementRules`; the server decides.
- **Hatching (07C):** at once on placing, about 0.9 s to the creature. The shell is cut from the real egg model. Stronger effects for rarer mutations. Combinations at 0.2% or rarer are announced. No camera is moved.
- **Creatures (07D):** six active at once, pick up with E, move freely, extra ones stay in the bag. They swim near their spot on each client; the server only stores where they belong. The space between neighbours is shared, so paths cannot cross.
- **Mutations (07D):** Silver, Golden, Diamond, Rainbow and Abyssal tint the body and leave eyes, smile and cheeks alone. Three small texture images were uploaded for this with the owner's approval.
- **Pose:** a diver holding something now leans over it when hovering, so a Titanic egg stays below the camera's sightline. Swim speed and controls are unchanged.
- Income is shown only. Data is held in server memory for the session. `InventoryService.export` and `import` give a plain, savable table for later.

### Rolls, 200,000 on the server module

| Species | Got | Set | | Size | Got | Set | | Mutation | Got | Set |
|---|---|---|---|---|---|---|---|---|---|---|
| Sunstripe | 39.94% | 40 | | Small | 24.98% | 25 | | Normal | 80.06% | 80 |
| Anemone | 24.92% | 25 | | Normal | 49.87% | 50 | | Silver | 9.94% | 10 |
| Coral | 15.01% | 15 | | Large | 18.20% | 18 | | Golden | 5.97% | 6 |
| Shell | 10.10% | 10 | | Huge | 5.94% | 6 | | Diamond | 3.03% | 3 |
| Sting | 5.99% | 6 | | Titanic | 1.01% | 1 | | Rainbow | 0.92% | 0.9 |
| Crown | 3.01% | 3 | | | | | | Abyssal | 0.09% | 0.1 |
| Prism | 1.03% | 1 | | | | | | | | |

### Escape with every size

A test script swam straight home through the real swim controller. "Late" waited 1 s first and then dashed. One run each. Closest is centre to centre in studs.

| Size | No dash | Late, with dash | Dash |
|---|---|---|---|
| Small | Safe, 34.4 | Safe, 34.9 | Safe, 27.2 |
| Normal | Safe, 32.6 | Safe, 27.8 | Safe, 34.3 |
| Large | Safe, 34.0 | Safe, 30.9 | Safe, 30.4 |
| Huge | Safe, 15.0 | Safe, 26.0 | Safe, 32.4 |
| Titanic | **Caught**, 13.2 | Safe, 18.6 | Safe, 30.3 |

A Titanic egg needs dashing. That is 1 egg in 100. The escape runs and both recordings were made before the final hover-lean pose, which changes only how the diver looks.

### Other tests

| Test | Observed | Result |
|---|---|---|
| Refresh while an egg is carried, then drop it | The carried egg came back with the same ID, size and weight; the other four were new | Pass |
| Position refills | 29.9 s after securing | Pass |
| 25 repeated hatch requests for one egg | 1 accepted, 1 creature, weight and size kept | Pass |
| Invalid placement: outside, fence, gate, upgrade pad, too far, overlapping, NaN, infinity, wrong types, invented ID | All refused, item kept | Pass |
| Six active, then hatch a seventh | Hatched and stored; placing it refused | Pass |
| 30 quick pick-up and place moves | 30 worked, still 6 placed and 1 in the bag | Pass |
| Every mutation and every size | Hatched and displayed; mutation incomes match Base × Size × Mutation | Pass |
| Character reset with items | Export identical before and after; held item returned | Pass |
| Importing a save that is already loaded | Nothing duplicated | Pass |
| Two clients: same nest | Both saw the same five eggs | Pass |
| Two clients steal at the same moment | One got it, no duplicate IDs | Pass |
| Player 2 uses player 1's IDs through the remotes | All refused | Pass |
| A player leaves | Their creatures were removed | Pass |
| Six creatures for 25 s | Closest gap 4.3 studs, none touched the sand | Pass |
| 48 creatures, eight full bases | 60 fps on this PC, 0.05 ms of script per frame | Pass |
| Phone emulation, 705 × 338, touch | Select, move, PLACE, hatch and bag worked, nothing overlapped | Pass |
| Complete loop, steal to creature in the base | Worked with natural rolls, recorded in two parts | Pass |

Test sizes, mutations and species were forced with Studio-only switches (`SeaEggDevSpecies`, `SeaEggForceEgg`, `SeaEggForceSize`, `SeaEggForceMutation` on Workspace). They are ignored outside Studio and are unset in the saved place.

### Found and fixed

- Held creatures looked straight up while hovering.
- A creature placed on its own hatching spot overlapped the reveal for up to 2 s.
- The held-item text showed behind the open bag on a phone.
- The first creature of each mutation could be invisible for a moment; skins now load at the start.

### Known limits

- SunnyPuff and the Sunstripe Egg are single meshes, so fins and tail cannot move separately. The whole body sways instead.
- Leaving the game loses the collection until saving exists.
- Studio logs "No asset content representation found" for Roblox's own generated texture packs. The skins still draw.

### Captures

`Captures/07-creatures/`: 15 screenshots and `loop-1-steal.mp4`, `loop-2-hatch.mp4`. The files with "dev" in the name show test placeholders. The mutation and size shots used forced rolls; the two recordings did not.

### Missing artwork

- Creatures: Clownfish, Butterflyfish, Sea Turtle, Stingray, Royal Puffer, Crystal Puffer.
- Eggs: Anemone, Coral, Shell, Sting, Crown, Prism.
- SunnyPuff again with fins, tail and eyes as separate meshes.
- Please keep the same 4 × 4 colour-swatch texture layout, so the mutations work without new images.

### Pending, needs a person

- A real gamepad. Studio's test tool cannot send controller buttons; the actions behind L1, R1 and D-pad up were run directly and work, and no button clashes with swimming.
- A real phone, the sounds by ear, more than two players, and whether hatching feels exciting enough.

### Next task

Task 08: collect the Shells that placed creatures earn. Wait for the owner's review first.

## 06 | Egg stealing, guardian chase and escape · 2026-12-22

Branch `task/06-egg-stealing`, from main after the King Puffer was merged. Chase feel approved by the owner on 2026-12-22. Not published. No hatching, income or new biome.

### What changed

- **Stealing:** hold E, touch or gamepad Y for 0.6 s at any of the three Sunstripe Eggs. The server checks the hold time, distance, player state, base ownership and that the nest is free. One egg per player, one theft per nest.
- **Carrying:** the egg is held ahead of the diver with both arms, 15% slower through `SwimSpeedMultiplier`. Rise, dive and dash still work. Drop with the button, Q or gamepad B. A dropped egg goes straight back to its nest.
- **King Puffer:** runs on the server: Sleeping, Waking, Angry, Chasing, Lunging, Recovering, Returning. 1.5 s before it chases, chase speed 20, a 0.55 s shudder before each lunge, then a slow recovery. It steers and finds paths round rock in 3D. Every client draws the same guardian with the supplied pose module.
- **Escape display:** egg name, danger badge, distance to safety, arrow home, drop button and a soft edge glow. Other players see "NEST BUSY" over the nest.
- **Caught:** the egg goes back, speed is restored, the player returns to their own base and the guardian goes home to sleep. Nothing else the player owns is touched.
- **Safe:** crossing `SafeLine` (Z 508) ends the chase. The guardian's centre stops at Z 534, outside the shell arch. The egg is placed in the player's own clam. The wild egg returns after 30 s.
- **Storage:** delivered eggs live in server memory for the session (`EggService.getStored`). A full clam refuses another egg.
- Changed files: `BaseServer` (starts `EggService`), `GuardianVisual` (follows the server guardian), `SwimPose` (carry pose), `BaseMarker` (hidden while carrying). New files are in `src/INSTALL.md`. All tuning is in `EggConfig`. The map, models, swim movement and touch controls are unchanged.

### Choices made where the brief was silent

- Rarity shown is "Common".
- A player with a full clam can still steal, and is told the clam is full, but cannot deliver.
- After 30 s of chasing, the guardian slowly speeds up to at most 28, so a chase cannot last forever.
- An egg carried for 120 s outside or 180 s inside the sanctuary goes back to its nest.
- The server checks movement for plausibility instead of using Roblox Server Authority, which would have replaced the approved swim controller.
- Sounds are ones that ship with the Roblox player, so nothing was bought or uploaded.

### Escape attempts, final tuning

Real key input in Studio Play. A test script placed the diver at the nest approach and aimed the camera. Speeds are averages in studs/s, distance is centre to centre in studs, a catch happens at 10.5.

| # | What the diver did | Result | Time | Player | Guardian | Closest | Lunges |
|---|---|---|---|---|---|---|---|
| 1 | Hesitated about 2 s, then straight home | Safe | 13.7 s | 16.5 | 18.3 | 14.5 | 2 |
| 2 | Left at once | Safe | 11.9 s | 17.5 | 19.3 | 34.6 | 0 |
| 3 | Stayed still | Caught | 3.0 s | 0 | – | 10.8 | 0 |
| 4 | Swam outward, then back into it | Caught | 5.4 s | 15.4 | 18.9 | 10.6 | 1 |
| 5 | Side route behind the broken arch | Safe | 13.8 s | 17.6 | 18.6 | 17.7 | 1 |
| 6 | Waited 1 s, rose for 5 s | Safe | 14.5 s | 15.5 | 17.8 | 12.1 | 2 |
| 7 | Waited 1 s, held dive against the sand | Caught | 7.5 s | 10.8 | 17.0 | 10.6 | 1 |
| 8 | Waited 2.2 s, dashed every 2 s | Safe | 12.1 s | 17.3 | 18.4 | 12.0 | 1 |
| 9 | Stopped midway | Caught | 9.7 s | 14.4 | 17.8 | 10.8 | 1 |
| 10 | Hid in a rock corner | Caught | 5.7 s | 13.0 | 17.7 | 10.7 | 1 |
| 11 | Waited 0.7 s, home, delivered | Safe | 12.4 s | 16.8 | 19.4 | 26.0 | 0 |
| 12 | Same again with a full clam | Safe | 12.4 s | 16.9 | 19.4 | 27.3 | 0 |
| 13 | Recorded run, looking back at the guardian, delivered | Safe | 13.6 s | 15.4 | 17.6 | 13.9 | 2 |
| 14 | Turned and stopped for a screenshot | Caught | 8.0 s | 12.0 | 16.8 | 11.0 | 2 |

8 safe, 6 caught. No catch looked unfair with the final tuning. Earlier tuning did give unfair catches: the guardian coasted into the diver after a lunge, and lunges at speed 44 caught a full-speed swimmer. It now brakes after a lunge and lunges at 40. Attempts 1 to 12 ran before the last path-finding, sign and message-position changes; 13 and 14 ran after the first two.

The guardian touched solid rock 0 times in every attempt. Frame rate was 60 fps on this PC; the worst frame during the attempts was 36 ms.

### Other tests

| Test | Observed | Result |
|---|---|---|
| Two clients grab the same egg at the same moment | One got it, one did not | Pass |
| Two clients watch the chase | Drawn position follows the server on both, roughly 0.1 s behind | Pass |
| Busy nest | Other prompts off, "NEST BUSY" visible to the second player | Pass |
| Player disconnects while carrying | Egg back, guardian asleep, prompt open again | Pass |
| Nest removed on one client, standing in for streaming | Guardian still drawn, within 0.4 studs of the server | Pass |
| Teleport to the sanctuary with an egg | Rejected, egg returned | Pass |
| Death, reset, respawn while carrying | Egg back, speed restored, no leftover model | Pass |
| Drop by Q and by phone button | Egg back, guardian returns | Pass |
| Deliver, then again with a full clam | One egg in the clam; second refused | Pass |
| Someone else's clam | Prompt hidden on my screen when switched on by the server; mine stayed | Pass, forced state |
| Wild egg returns | About 30 s after delivery | Pass |
| Idle in the sanctuary with an egg | Returned at 180 s, speed restored | Pass |
| Path home from 131 random points | All found, worst 1.4 ms | Pass, after a fix |
| Emulated Galaxy A06 landscape | Hold to steal and tap to drop work; clear of swim buttons | Pass, emulated |
| Studio Output | No errors from game scripts. Test clients log the known failed load of texture 103658652497683; the model still shows it | Note |

Fixed while testing: the busy sign did not draw as a billboard, and "SWIM HOME!" covered the egg bar on a phone.

### Pending, needs a person

- Listen to the sounds. Claude cannot hear them.
- A real phone and a real gamepad.
- Not tested: the 120 s limit outside the sanctuary, and more than two players.

### Captures

`Captures/06-egg-stealing/`: nine screenshots and one continuous run in two back-to-back recordings, `recording-1-theft-chase-safe.mp4` and `recording-2-home-delivery.mp4`. The recorder stops at 30 s, so the run is split, with a short gap between the parts. The diver swam by key input with a scripted camera. `04-safe.jpg` is a frame from the first recording.

## 05 | King Puffer guardian · 2026-12-22

Branch `task/05-king-puffer`. Look and motion approved by the owner on 2026-12-22. No guardian AI, targeting, egg stealing or remotes. Not published.

- **Asset:** `Models/KingPuffer/KingPuffer.glb` uploaded once to the kxcxine account as Model **91902915124377** (approved). Roblox made ten meshes and one texture from it: texture 103658652497683, Body 71673892386621, Crest 79531408656775, Quills 88351950716006, FinL 113011467294554, FinR 125868472051708, Tail 94837580349723, Eyes 91581446289070, Frown 75629148882321, Lids 134872464200071, Roar 82508093841909.
- **Import:** all ten meshes kept their names, centres and texture. The model arrived facing −Z, half a turn from the glTF. `KingPufferPose` cancels that, so nothing was rotated by hand.
- **Template:** `ReplicatedStorage.SeaEgg.KingPuffer`, built by `tools/PrepareKingPuffer.luau`, 23 studs across the fins, parts separate. Never edited at run time.
- **Pose module:** `ReplicatedStorage.SeaEgg.KingPufferPose`, installed exactly as supplied. No changes were needed.
- **Client script:** `StarterPlayerScripts.GuardianVisual` clones the template once per client at any attachment tagged `SeaEggGuardian` and keeps it asleep. It holds still beyond 260 studs or behind the camera, hides beyond 520, and is destroyed if the anchor streams out.
- **Demo, Studio only:** set the Workspace attribute `KingPufferPreview` on a client. `true` loops the supplied 8-second demo, a number from 0 to 8 holds that moment, nil sleeps. It is not set in the saved place.
- **Placement:** 2 studs forward of `GuardianAnchor`, because at the anchor the tail touched the rock behind. Body centre 7.9 studs above the bed asleep, rising to the suggested 11 awake.
- **Stand-in:** the oversized SunnyPuff is gone. `SHOW_STAND_IN` in `BuildCoralReef` brings it back.
- Map, swimming, bases and lighting are unchanged.

| Test | Observed | Result |
|---|---|---|
| Sleeping, waking, inflating, charging, recovering, looping | Checked at 16 moments and in a two-loop recording | Pass |
| Eyes, lids, frown and roar | Exactly one eye mesh and one mouth mesh visible at every moment. Nothing floating | Pass |
| Spikes, fins, tail | Spikes extend and retract, fins and tail swing, faster when awake | Pass |
| Space | At most 24.6 studs wide and 25.9 long, inside the reserved 26. Lunge moves it 6 studs | Pass |
| Clearance | Touches no reef part at any of the 16 moments, including the lunge. Spikes stay at least 0.4 studs above the anchor height | Pass |
| Key-driven swim, base to nest and back | 65.1 s, 60 fps, worst frame 20 ms, no slow frames, camera never blocked. At most 322k triangles and 474 draw calls | Pass, same as Task 04 |
| Cost of one pose update | 0.025 ms | Pass |
| Demo loop running | 60 fps, worst frame 19 ms | Pass |
| Lowest graphics, phone-size view | 183k to 331k triangles, 212 to 256 draw calls at four fixed views | Pass |
| Emulated Galaxy A06 landscape | Controls clear of the guardian and eggs | Pass, emulated only |
| Respawn from the nest | Returned to base, no duplicate guardian | Pass |
| Two clients | One guardian each, none on the server, preview affects only its own client | Pass |
| Leaving and returning, anchor removed and restored | Guardian removed, then exactly one back, already asleep | Pass |
| Rebuilding the reef | One reef, one tagged anchor, no stand-in | Pass |
| Studio Output | No errors from game scripts. Some sessions log one failed load of texture 103658652497683, like the existing 71374899723207 line. The models still show their textures | Note |

Known limits:

- Divers and the camera pass through the guardian. It has no collision, as the pose module sets.
- It does not show in Edit mode, because each client draws its own.
- Asleep it hovers slightly and bobs. It does not rest on the sand.
- The charge is the supplied demo lunge. It has no target.

Pending: a real phone, gamepad.

Captures: `Captures/05-king-puffer/`, ten screenshots and `animation-loop.mp4`. The screenshots of awake poses hold one moment of the demo, some with a free camera.

## 04 | Coral Reef environment · 2026-12-22

Branch `task/04-coral-reef`, from main after the bases were merged. Look approved by the owner on 2026-12-22. No guardian AI, stealing, currency, hatching or further biomes.

- **Place:** `Workspace.SeaEggCoralReef`, 300 × 300 studs from the shell arch (Z 524) to Z 824, with 16 more swimmable studs before an invisible end wall at Z 840. Swimming height is still 100 studs. The swim scripts were not changed.
- **Route:** open sand down the middle, at least 44 studs wide through the broken arch, with low swells up to 3.2 studs high. Banks up to 11 studs carry the reef into layered limestone cliffs on both sides.
- **Broken arch:** 95 studs past the shell arch. Outbound it frames the nest, inbound it frames the shell arch.
- **Nest:** 60 studs right of the route's centre, 202 past the shell arch. A coral ring holds three `SunstripeEgg` copies (one large, two smaller) in a sandy clearing with three gaps: toward home, outbound, and along the cliff. Attachments on `GuardianNest.Origin` mark the eggs, guardian, approach and escapes for later work.
- **Guardian:** `PLACEHOLDER_GuardianScale` is the owner's SunnyPuff enlarged to 24 studs, awake and still. It shows size only. Delete that one model to remove it.
- **Kelp Forest hint:** tall kelp and dark stone behind the end wall, not reachable.
- **Light on sand:** `ReefAmbience` now lays the moving light over raised sand.
- **Detail:** `ReefDetail` also stops drawing small far shapes at about 70 times their size, sooner across the shell arch. The shell arch uses a lighter smooth ball beyond 110 studs. This also changes how the sanctuary draws at a distance.
- **Sanctuary changes:** its floor, water, ceiling and distant ridges extend over the reef. The short stub past the arch is gone. Plots and bases are unchanged.

| Test | Observed | Result |
|---|---|---|
| Base to nest and back, keys held | 65.1 s. Base to eggs 33 s, eggs to shell arch 9.6 s, eggs to home 32 s | Pass |
| Frame rate on that swim | 60 fps, worst frame 20 ms, no slow frames | Pass on this PC |
| Triangles and draw calls on that swim | At most 327k and 467. Before the savings 470k and 479 | Improved |
| Fixed views, lowest graphics | 207k to 304k triangles, 344 to 442 draw calls | Measured |
| Fixed views, automatic graphics | 220k to 400k triangles, 377 to 498 draw calls. The highest is the far end looking home | Measured |
| Low and high swims, keys held | Dive held at Y 61 to 64 and rise held at Y 100 to 159. No snags. Key time ran out on the last leg of each | Pass |
| Camera | Nothing in the reef came between the camera and diver on any swim | Pass |
| Return view | Shell arch and pearl visible from the nest through the broken arch | Pass |
| Two clients | Bases 1 and 2, each saw the other in the reef, reset at the nest returned home | Pass |
| Emulated Galaxy A06 landscape | Controls clear of the nest | Pass, emulated only |
| Studio Output | No errors or warnings from the game. Both client windows again logged one failed load of texture 71374899723207, and the models still showed it | Note |

Known limits:

- Looking home from the far end is still the heaviest view, about a third more than the sanctuary's old peak of 293k on automatic graphics.
- The reef has the same lighting as the sanctuary. There is no separate reef colour change yet.
- `09-phone-emulated` was taken just before the two small eggs were moved apart. Studio was minimized for the retake.
- `03-reef-from-above` is the highest a diver can see. The outer cliffs fall outside the frame.
- The base marker floats over the shell arch when looking home.

Pending: a real phone, gamepad, and the owner's look at the scene and at pop-in.

Captures: `Captures/04-coral-reef/`.

## 03 | Base ownership and personal sanctuaries · 2026-12-22

Branch `task/03-base-ownership`, from the latest `task/02-sanctuary`. Approved by the owner on 2026-12-22. No economy, stealing, hatching or biome work.

- **Ownership:** `BaseService` gives each joining player the first free base, sets their respawn there, and empties and releases it when they leave. Only the server writes ownership. There are no remotes.
- **Full server:** an extra player starts in the lane as a visitor with a short note, and gets the next base that opens.
- **Signs:** the owner's display name, portrait and reef number. Free bases say "Unclaimed" and show the carved coral. Studio test players have no portrait, so they show an initial.
- **Marker:** "YOUR REEF" is seen only by the owner. It is screen UI that follows the base, so it stays one size at any distance.
- **Stations:** `BaseLayout` places Incubator, Income, Trainer, Upgrade, Spawn, Delivery, Gate and Sign attachments, plus six creature positions with 16 studs of free space around each. Add entries there for more creatures, then rebuild. Income, Delivery and Spawn are attachment points only and have no visible model yet.
- **Rules:** future actions should call `BaseStations.canUse(player, base, station)` on the server first. It checks owner, alive and distance.
- **Preview mode:** set the Workspace attribute `SeaEggPreview` to true before Play to fill every base with demo creatures and eggs. Live bases start empty.
- **Distant arch:** its shells now swap at 420 studs instead of 300 and match the outline better, because the old swap looked chunky.

| Test | Observed | Result |
|---|---|---|
| Two clients | Different bases, correct signs, both spawn inside their own | Pass |
| Stations | All 8 usable by the owner, all 8 refused at the other player's base, refused when too far | Pass |
| Client tampering | A client changed its own base number, another base's owner and sign. The server and other client saw no change | Pass |
| Reset | Both players, twice, returned to their own base with one mover | Pass |
| Leaving | Base emptied, clean-up ran, sign back to Unclaimed | Pass |
| Joining after a leave | New player got the freed base | Pass |
| Full server | Third real client with the other bases marked taken by a test script: became a visitor, then got the freed base and respawned in it | Pass, partly simulated |
| Creature positions | Six placed, a seventh refused | Pass |
| Paths | 8-stud sweep from the lane through each gate to its clam and trainer: clear | Pass |
| Full swim with keys | Base, lane, arch, back to the base gate at 60 fps, worst frame 22 ms | Pass on this PC |
| Pop-in | 431 on-screen swaps in that swim, the largest about 90 px. Arch adjusted afterwards and checked in stills only | Owner check |
| Emulated Galaxy A06 | Spawn, camera and marker correct | Pass, emulated only |
| Studio Output | No script errors or warnings from the game. The two-client windows each logged one failed load of texture 71374899723207; the models still showed their texture | Note |

Known limits:

- The place allows 60 players but has eight bases. The owner needs to set the maximum to 8 in the experience settings. Until then, extra players are visitors.
- Eight real clients were not run, because the PC had about 6 GB of memory free with two.
- This Studio version did not draw always-on-top BillboardGuis, even in a bare test, which is why the marker is screen UI.

Pending: a real phone, gamepad, eight real players, and the owner's own look at pop-in.

Captures: `Captures/03-base-ownership/`. The creatures in `full-server-visitor` and `visitor-gets-freed-base` were placed by the test.

## 02 | Phone performance and distant arch · 2026-12-22

- New cosmetic client script `ReefDetail`. Fences, coral, sponges, sea grass, starfish, clams, puffers and arch shells swap to simple shapes at a distance. The swap is at 115 studs for most pieces, 130 for clams, 230 for puffers and 300 for the arch. Low graphics swap at 65% of that.
- `BuildReefKit` makes the simple `...Far` shapes. `BuildSanctuary` places them invisibly beside the detailed parts. They have no collision, touch or query.
- Roblox stopped drawing the arch about 500 studs away on lowest graphics. While the camera is more than 440 studs from it, `ReefDetail` shows a copy scaled to 80% toward the camera, so it has the same apparent size and position.
- `ExitArch` now streams as Persistent, so every client has it from the start.

| Triangles | Before | After |
|---|---|---|
| Spawn, Automatic | 919k | 397k |
| Return, Automatic | 893k | 424k |
| Mid lane, Automatic | 429k | 239k |
| Spawn, lowest graphics | 705k | 315k |
| Return, lowest graphics | 724k | 345k |

The mid-lane and lowest-graphics "after" figures were taken before the puffer swap moved from 115 to 230 studs, so they may now be slightly higher. That change added about 14k to 19k on Automatic. Draw calls did not improve: 444 to 580 across the views.

| Test | Observed | Result |
|---|---|---|
| Swapping | 4,172 tagged parts correct at spawn, mid lane, inside a plot, and back at spawn | Pass |
| Arch on lowest graphics | Visible from spawn, also on an emulated Galaxy A06 | Pass, emulated only |
| Arch handover | Copy and real arch look the same on either side of the swap | Pass in stills |
| Frame rate | 60 fps, worst frame 20 ms | Pass on this PC |
| 8-stud sphere sweep | Lane to Z 500 and all eight gates clear | Pass |
| Reset twice | One mover, one sanctuary, one arch copy | Pass |
| Studio Output | No game errors or warnings | Pass |

Known limits: on lowest graphics the far rocks around the arch are still not drawn, so it stands against open water from spawn. Swaps were checked in stills, not by watching for popping during a swim.

Pending: a real phone, gamepad, and two clients with this scene.

Captures: `Captures/02-phone-performance/`. `spawn-lowest-graphics` and `gate` were taken before the puffer change.

## 02 | Eight finished plots · 2026-12-22

The owner approved the finished plot and asked for it on all seven other sites.

- `BuildSanctuary` now builds every plot in full. The outline version is gone. Sections below that call Plot01 the only finished plot are out of date.
- Plot01's sign still says "My Reef". The others say "Reef 2" to "Reef 8" as placeholders until plots have owners. The plots have no working ownership yet.
- Every plot has the same layout, turned to face the lane, with one still Sunny Puff and one egg on show.

| Test | Observed | Result |
|---|---|---|
| Plot contents | Eight plots, 318 parts and 12 lights each | Pass |
| 8-stud sphere sweep | Lane centre, both lane sides, and in through all eight gates: clear | Pass |
| Reset twice | One mover, one sanctuary | Pass |
| Five views on this PC | 60 fps, worst frame 19 ms, 436 to 571 draw calls | Pass on this PC |
| Studio Output | No game errors or warnings | Pass |
| Triangles from spawn | About 919k, up from 357k. About 705k on lowest graphics | Open: heavy for phones |
| Lowest graphics from spawn | Plots readable, but the shell arch is too far away to be drawn | Open |

Cheaper mesh fidelity on the plants, signs and clams was tried and did not lower the triangle count, so it was undone. The phone view was not rechecked with eight plots.

Captures: `Captures/02-eight-plots/`.

## 02 | Custom models · 2026-12-22

The four GLBs from `Models/` replaced every `TEMP_` stand-in. The owner approved uploading them to the kxcxine account, and approved the plot size.

| Model | Roblox asset ID | Size in Studio |
|---|---|---|
| ReefFence | 113579656587541 | 8 studs between posts, 4 high |
| UpgradePad | 139766192302755 | 5 studs across |
| SunnyPuff | 102213305201433 | 4 studs wide |
| SunstripeEgg | 82113099587354 | 3 studs high |

- Roblox also made one shared texture image, 71374899723207. All four models passed moderation.
- `ServerStorage.SeaEggTools.PrepareAssets` loads and sizes them into `ServerStorage.SeaEggAssets`. They are local copies, not linked packages.
- The fence has its own post caps, so the old amber lanterns stay only on the gate. The warm post lights remain.
- Studio refused to share the repo's `Models` folder, so identical copies are in the owner's Documents, in `SeaEgg Models`. The repo files are unchanged.

| Test | Observed | Result |
|---|---|---|
| Stand-ins left | 0 | Pass |
| Texture, size and facing | All four correct after the texture loads | Pass |
| Lane and plot sweep, 8-stud sphere | Clear | Pass |
| Reset twice | One mover, one sanctuary | Pass |
| Four main views | 60 fps, worst frame 19 ms, up to 403k triangles and 564 draw calls | Pass on this PC |
| Lowest graphics and emulated Galaxy A06 | Fence, sign and pad readable | Pass, emulated only |
| Studio Output | No game errors or warnings | Pass |

Pending: a real phone, gamepad, and two clients with this scene. Neighbouring fence modules overlap at shared posts, with no flicker seen in the captures.

Captures: `Captures/02-custom-models/`.

## 02 | Bigger plots · 2026-12-22

The owner asked for more room because the animals will be big. These dimensions replace the ones in the older sections below.

| Item | Was | Now |
|---|---|---|
| Plot | 80 × 80 | 112 along the lane × 144 deep, about 2.5 times the area |
| Gates (Z) | 74, 160, 246, 332 | 90, 208, 326, 444, still at X ±50 and 16 wide |
| Safe line / arch / stub end | Z 380 / 396 / 486 | Z 508 / 524 / 614 |
| Swimmable half width | 136 | 200 |

- All eight footprints grew. Plot01 is still the only finished one.
- The clam and trainer moved into the back corners. `IncubatorAnchor`, `TrainerAnchor` and `PetAreaAnchor` moved with them.
- Reef scenes, home wall, arch wall, ridges, light, fish and caustics were refitted. The lane, gate width, swim height and swim scripts are unchanged.
- Size is set by `PLOT_W` and `PLOT_D` at the top of `BuildSanctuary`. Keep both multiples of 8.

| Test | Observed | Result |
|---|---|---|
| Spawn past the arch and home with held keys | 22 studs/s at Y 69.6, about 24 s from spawn to the arch | Pass |
| Six test animals, each 37 × 20 × 24 studs | All fit, with a clear path down the middle. Temporary, not saved in the place | Pass |
| 8-stud sphere sweep of the lane, plot and stations | Nothing solid in the way | Pass |
| Reset twice | One mover, one sanctuary, one character | Pass |
| Four main views | 60 fps, 83k to 373k triangles, 507 to 561 draw calls | Pass on this PC |
| Studio Output | No game errors or warnings | Pass |

One earlier held-key run stopped at Z 151. A logged repeat of the same run did not stop, so it was probably lost key input. Phone and lowest graphics were not rechecked at this size.

Captures: `Captures/02-bigger-plots/`.

## 02 | Visual refinement · 2026-12-22

Owner-approved pass on the sanctuary below. The swim scripts, route, plot positions, gates and collision were not changed. Dimensions in the next section still apply.

### What changed

- **Water:** bright surface with moving ripples and a soft sun glow, light shafts beside the lane, and a blue-green horizon. No water blocks or terrain water.
- **Caustics:** the straight sand lines are gone. A drifting net of soft, curved light follows the camera within 74 studs. It needs no uploaded image and no security setting.
- **Motion:** 82 swaying kelp blades, 6 fish schools, drifting specks, sparse bubbles. All in `ReefAmbience`, a cosmetic client script. It does less work at low graphics levels and holds still with Reduce Motion.
- **Reef:** new boulders, shelves and spires in four hand-arranged scenes, coral gardens with one dominant shape and two supports, plate coral, staghorn, sea grass, two receding ridges.
- **Arch:** one open pearl shell round the opening, with a stone rim and the amber pearl at the top. The opening is still about 48 wide.
- **Plot01, from Art/15 and Art/16:** a lantern on every post, rope wraps, a carved sign with a coral emblem beside the gate, planted rocks at the entrance, a fluted clam with a warm heart, and a banded trainer with a console and flow bubbles.
- **Moved to match Art/16:** the sign is now left of the gate. The upgrade pad is on the lane side of the fence, 4.6 studs into the lane edge. `SignAnchor` and `UpgradeAnchor` moved with them.
- Plots 02 to 08 are still outlines.

### Tests

Studio Play on the owner's desktop.

| Test | Observed | Result |
|---|---|---|
| 8-stud sphere swept along the lane (centre and X ±40), out past the arch and back, into the plot, between the stations | Nothing solid in the way | Pass |
| W then S held between about Z 200 and 364 | Steady 22 studs/s both ways at Y 69.6 | Pass |
| Full route with real keys in one run | Interrupted twice by other mouse and key input in the Studio window | Not completed |
| Reset twice | One mover, one sanctuary, one character | Pass |
| Kelp sway | Nearest blade tip moved up to 1.1 studs in 2 s | Pass |
| Frame rate at spawn, gate, exit and return views | 60 fps, worst frame 33 ms | Pass on this PC |
| Triangles at those views | 99k to 352k (561k and 679k at spawn and return before the coral was simplified) | Improved |
| Draw calls at those views | 506 to 573 | Watch on phones |
| Lowest graphics level | Route, sign, stations and arch still readable | Pass |
| Emulated Galaxy A06 landscape | Buttons and thumbstick clear, plot and arch readable | Pass |
| Studio Output | No game errors or warnings | Pass |

One long session showed a second client-side copy of the sanctuary and the character, after an input freeze. The server and the saved place had one copy. A fresh session with two resets and a trip along the route did not repeat it. Cause unknown.

Two clients were not retested. `RemoveSanctuary.luau` now also removes `ReefAmbience` and was not rerun.

### Pending

- **Model import, still blocked.** Studio refuses `Models/*.glb`: its shared folder list does not contain the Models folder. Fence, pad, pet and egg are still `TEMP_` stand-ins. No assets uploaded, no IDs exist.
- Frame rate on a real phone, two-finger steering, Roblox menu while holding keys, gamepad.
- Owner review of the art before Plot01 is repeated.
- Owner save confirmation and a local backup file.

### Open art problems

- Caustics fade out past 74 studs, so the far sand looks plain from high up.
- A faint pale band shows between the water surface and the far ridge.

### Captures

`Captures/02-sanctuary-refined/` uses the same viewpoints as `Captures/02-sanctuary/` for spawn, gate, inside, exit and return. The overhead view is from a new position under the water surface. Phone and low-graphics views were taken just before the coral was simplified. The diver was placed by script.

## 02 | Sanctuary lobby, first build · 2026-12-22

**Place:** SeaEggDev, place ID 94619572429072. Not published. Studio reported no unsaved changes before this task began. The sanctuary itself has not been explicitly saved by Claude. The owner has not confirmed a local backup file.

### What changed

- `Workspace.SeaEggSanctuary`, `ServerStorage.SeaEggKit` and `ServerStorage.SeaEggTools`. See `src/INSTALL.md`.
- `SwimMover`: both review fixes from Task 01.
- `Workspace.SeaEggTestLane` removed. Before removal, the whole lane was found about 350 studs from where it was built. Cause unknown; nothing else had moved.

### Dimensions (studs)

| Item | Value |
|---|---|
| Sand height / spawn swim height | Y 60 / Y 69.6 |
| Lane | 100 wide, centred on X 0 |
| Plots | 80 × 80, four rows, 6 between rows, first row Z 34 to 114 |
| Gates | 16 between post centres, 14.1 clear, at X ±50 and Z 74, 160, 246, 332 |
| Finished plot | Plot01, east side, gate faces −X |
| Safe line / arch / stub end | Z 380 / Z 396 / Z 486 |
| Arch opening | about 48 wide |
| Swim space | 100 high |

Plots 02 to 08 are low grey outlines. Only the sand, invisible perimeter and arch pillars are solid. Fences and props do not collide.

### Swim changes

- A menu, text box or lost window now blocks a new dash and ends one in progress. The cooldown keeps running.
- Steering and depth share one input budget: 22 horizontal, 15 vertical, 18.8 combined (was 26.6).
- Dash is horizontal only. Rise and dive pause until it ends. It peaks at 44, briefly 44.1 when started while rising.

### Tests

Simulated key presses in Studio Play on desktop, unless noted.

| Test | Observed | Result |
|---|---|---|
| Forward, forward + rise, forward + right + dive, rise only | 22.0, 18.8, 18.8, 15.0 studs/s | Pass |
| Text box takes focus during a dash | Braked from 44 to 0 at steady depth | Pass |
| Dash fired while typing | No movement | Pass |
| W held through the interruption | Swimming resumed afterwards | Pass |
| Speed multiplier 0.5 | 11.0 forward, 9.4 combined | Pass |
| Spawn, lane, gate, both stations, out, past the arch, home | Completed at Y 69.6 without rise or dive | Pass |
| 8-stud carry ball through the gate | At least 3.0 clear of each post | Pass |
| Along the sand, up the side wall, under the ceiling | Slid along each, stayed upright | Pass |
| Reset twice | One mover, one input context, one button set, camera on diver | Pass |
| Two clients | Remote movement smooth; other diver and camera did not move | Pass |
| Emulated Galaxy A06 landscape, one finger | Controls clear of each other; thumbstick swims | Pass |
| Lowest graphics level (editor view) and neutral light | Gate, stations and sign still readable | Pass |
| `RemoveSanctuary.luau` | Original settings restored, then rebuilt | Pass |
| Studio Output | No errors or warnings when checked | Pass |

The gameplay captures use the real game camera, but the diver was placed at each viewpoint by script. The overhead, neutral-light and low-graphics captures are editor views.

### Captures

`Captures/02-sanctuary/`: spawn-facing-exit, overhead-eight-plots, gate-approach, inside-plot, exit-from-safe-side, return-view, phone-landscape-emulated, neutral-light, low-graphics, carry-size-check (taken before the final amber colour).

## 01 | First swim · 2026-12-22

**Place:** SeaEggDev, place ID 94619572429072. It was an untouched Baseplate, which is still there. Not published. Not saved by Claude: the owner needs to save it.

An earlier session used a different SeaEggDev on the wrong Roblox account (91218565078434). Results below come only from the place above.

### What changed

- Swim controller, touch buttons and swim pose. Paths are in `src/INSTALL.md`.
- `Workspace.SeaEggTestLane`: 90 × 200 × 60 studs, sand at Y 60, normal route at Y 74, running along +Z.
- Lighting and two place settings, with originals saved. See `src/INSTALL.md`.

### Design choices

- `Humanoid.PlatformStand` with ground states off stops walking and jumping. LinearVelocity, VectorForce and AlignOrientation move the diver with finite limits.
- The root part stays upright and only yaws. The prone look is applied to joints by each client for every diver, so it needs no animation assets or remotes.
- Steering reads `Humanoid.MoveDirection`, which the stock keyboard, thumbstick and gamepad controls feed. Requiring `PlayerModule` was dropped because this Studio version moved it.
- Movement is client-owned, as the task asked. It does not stop speed cheats. Roblox Server Authority or server checks should be considered before eggs have value.

### Tests

Desktop tests used simulated key presses in Studio Play. Touch tests used the emulated Samsung Galaxy A06 in landscape with one simulated finger.

| Test | Observed | Result |
|---|---|---|
| Hover 10 s at spawn | Height change 0.000 studs, no drift, no footsteps | Pass |
| Hover 5 s in open water after rising | No measurable drift | Pass |
| Swim to the marker, camera at +50° and −65° | 22 studs/s, no depth change | Pass |
| Turn 180° and return through hoop and arch | Reached home at the same depth | Pass |
| Rise, bonus hoop, dive, release | 15 studs/s; stops about 0.9 studs after release | Pass |
| Side obstacle, ceiling, floor | Slides along each. No sticking, spinning or tilt | Pass |
| Diagonal speed | 22 studs/s, same as straight | Pass |
| Dash and repeated taps | Peaks at 44, ends itself; three taps during cooldown ignored | Pass |
| Text box focus | No movement while typing; normal after | Pass |
| Lost window focus | Diver brakes to a stop | Pass |
| Reset twice | One mover, one input context, one button set, working camera | Pass |
| Two clients | Remote diver smooth and prone (about 70°); the other diver and camera did not move | Pass |
| Touch rise, dive, dash, thumbstick | All work. Lifting a finger off the button stops the dive. No overlap | Pass |
| Studio Output | No errors or warnings in the final version | Pass |

### Pending, needs a person

- Steer and rise with two fingers at once, on a real phone. Emulation used one finger.
- Drag the camera with a second finger while swimming.
- A call or notification interrupting a held button on a real phone.
- Open the Roblox menu (Esc) while holding W and Space. The diver should stop.
- Gamepad: R2 rise, L2 dive, X dash.
- `SwimSpeedMultiplier` attribute on the Player, for the future carried egg.
- `tools/RemoveTestLane.luau`.
- Whether the speed, dash and pose feel right.

### Captures

Real Studio screenshots in `Captures/01-swim/`: `outbound.jpg`, `return.jpg`, `pose-side.jpg`, `touch-galaxy-a06.jpg`.

### Open problems

- The lighting makes the gold arch look slightly green. Cosmetic, test lane only.
- On touch, Roblox's stock camera slowly follows the swim direction. Left as is.

## Next task

Owner check still open for Task 06: listen to the sounds and try it on a real phone. Do not start hatching, income or another biome without an owner brief.

## Report after each session

- Task and Studio place
- Changes and script locations
- Test / device / observed outcome / pass, fail or pending
- Capture names and Output errors
- Open problems and next task
