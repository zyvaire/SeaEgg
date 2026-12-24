# Upgrade stations: what is there and what is needed

For ChatGPT, who makes all original art. Task 12L, 24 December 2026. Read from version 308. **No new model, picture or icon was made or uploaded.** Both stations below are the ones that were already in the game.

Sizes are studs. Coordinates are measured from the plot's `Origin`: x to the side, y up, **z negative = into the reef**. Every plot has the same two stations, so there are 8 of each.

## Pictures of today

| | Front | Side | Back | Player's camera |
|---|---|---|---|---|
| Trainer | [front](../../Captures/12l-economy-progression/station-trainer-front.jpg) | [side](../../Captures/12l-economy-progression/station-trainer-side.jpg) | [back](../../Captures/12l-economy-progression/station-trainer-back.jpg) | [player](../../Captures/12l-economy-progression/station-trainer-player-camera.jpg) |
| Upgrade pad | [front](../../Captures/12l-economy-progression/station-pad-front.jpg) | [side](../../Captures/12l-economy-progression/station-pad-side.jpg) | [back](../../Captures/12l-economy-progression/station-pad-back.jpg) | [player](../../Captures/12l-economy-progression/station-pad-player-camera.jpg) |

Front, side and back were taken in the editor without the game running, so their light is flatter than in the game.

## 1. Upgrade pad: more room for creatures

| | |
|---|---|
| Model | `UpgradePad`, 6 × 6 × 6 with its invisible box |
| Middle | (-25, 3, 4.6), **outside** the fence, beside the gate and the reef's sign |
| Mesh | `UpgradePad`, 5 × 0.63 × 5, 216 triangles, middle at y 0.32 |
| Parts | `ArrowStem`, 2 `ArrowHead` (Neon green, 78EC5A), `PadGlow` with a PointLight, `UpgradeHitbox` |
| Prompt | `Origin.UpgradeAnchor` (-25, 0, 4.6), turned 180°. The prompt sits 5 above it and works within 10 |
| Collision | None. Divers swim through |
| Movement | None |

What a new model has to do:

- Say "more creatures fit here" without words. Today it looks like any pad with an arrow.
- Footprint at most **6 × 6**, height at most 6. The sign and a rock with tube sponges stand right next to it.
- Readable from the lane, over 40 studs away, and from inside the reef over the fence.
- The arrow may stay a separate piece, so that a script can move it.

## 2. Trainer: swim speed and carry strength

| | |
|---|---|
| Model | `CurrentTrainer`, 25.1 × 12.0 × 13.6 |
| Middle | (33.8, 6.0, -125.8), turned about 6° |
| Made of | About 113 plain parts, no mesh: 32 `Collar`, 32 `CollarBand`, 32 `CollarEdge`, 6 `FlowArrow`, 2 `Foot`, `Base` 25 × 1.2 × 10, `BaseStep`, `BaseGlow`, `FlowTube` 19 × 8.6 × 8.6 of glass, `FlowCore`, `ConsoleStem`, `ConsoleHead`, `ConsoleBezel`, `ConsoleScreen`, `FlowSource` with sparks, `TubeLight` |
| Prompt | `Origin.TrainerAnchor` (34, 0, -126), turned 180°. The prompt sits 5 above it and works within 18 |
| Collision | None. Divers swim through the tube |
| Movement | Sparks only |

It works as it is. It would gain most from being **a few meshes instead of 113 parts**.

## If new models are made

These budgets are my proposal, in line with [Blender budgets](Blender-Performance-Budgets.md). They were not measured, because no such model exists yet.

| | Upgrade pad | Trainer |
|---|---:|---:|
| Triangles, recommended / most | 900 / 1,500 | 3,000 / 4,500 |
| Meshes | 1 to 2 | 3 to 5 |
| Copies in the world | 8 | 8 |
| Materials | 1, plus one glowing | 1, one glowing, one glass |
| Picture | 512, shared by both | the same |
| Far version | 250 triangles | 700 triangles |

- **Origin** in the middle of the bottom, at y = 0. Front of the model toward **-Z in Roblox**. The builder turns it to its place.
- Keep the model names `UpgradePad` and `CurrentTrainer`. Keep the anchors where they are; the game finds the stations by them.
- Parts that move or change colour: separate meshes named `Arrow`, `Screen`, `Glow`, `Glass`.
- Keep the trainer's opening at least **8 wide and 8 high**.
- Nice to have: a loop of 2 to 4 seconds for the water in the tube, and a short flash of 0.6 seconds after buying. Both can be done by script on separate pieces.
- Colours: navy, turquoise, gold, a little coral pink. No strong bloom.

## Icons needed

Only the golden Shell has an icon, already approved. The rest is **words and simple shapes for now**, as placeholders.

| File | For | Now |
|---|---|---|
| `Icon_ReefRoom` | Reef Room: a creature inside a ring or a small reef | Words |
| `Icon_SwimSpeed` | Swim Speed: a fin with two water lines | Words |
| `Icon_CarryStrength` | Carry Strength: two hands holding an egg | Words |
| `Icon_Locked` | An upgrade that is not open yet | Words |
| `Icon_Max` | Highest level reached: star or crown shell | The word MAX |
| `Icon_Arrow` | From now to next | A plain arrow |
| `Icon_Guide_1` to `Icon_Guide_8` | One for each first step: guardian, steal, home, place, hatch, settle, collect, station | The number of the step |

PNG, 256 × 256, see-through background, 16 pixels free at each side, one bold outline. They must be readable at **24 × 24** on a phone, on dark navy.

## Pictures for the panel

Optional, not needed for the panel to work.

| File | Size | Shows |
|---|---|---|
| `Panel_ReefRoom` | 640 × 200 | A reef filling up with creatures |
| `Panel_Trainer` | 640 × 200 | A diver in the tube |

The panel is 330 wide on a computer. Keep the lower third quiet, because words stand near it. No words inside the pictures.
