# Growing to fifteen biomes

How the game works today, what stops it from growing, and in which order to change it. Written during Task 12J, 24 December 2026. **No new biome was started and no progression was changed.**

**Measured** means read from the running game in Studio on one desktop PC at 1920 x 1080. **Estimate** means worked out from measured numbers, not tested.

## In short

1. The game draws one biome well: with today's fullest server, 657,000 triangles at most on the way home on Medium.
2. **Home alone uses most of that budget.** So a second biome must never be drawn together with home. The route has to bend, or something large has to stand between them.
3. Two things have to change before a second biome: the world must **load in pieces**, and the **light and nests must belong to a biome**, not to fixed positions.
4. Saving, eggs, hatching, reefs and creatures are ready for more biomes as they are.

## Today

| Part | How it works now | Ready for 15 biomes? |
|---|---|---|
| World | One map, z 0 to 842. Home up to z 508, the reef after it | No, one piece |
| Loading | Roblox streaming is on, but its target is 1,024 studs, more than the whole map. **Every player loads everything** | No |
| Drawing distance | `ReefDetail` hides small growth and swaps far cliffs, from numbers stored on each part | Yes, the numbers travel with the part |
| Creatures | `CreatureDetail` decides Near, Medium, Far or Very far | Yes |
| Graphics level | `GraphicsLevel`, one shared rule since 12J | Yes |
| Light on sand, shafts, bubbles | A fixed pool that follows the camera. The cost does not grow with the map | Yes |
| Nests and guardians | Found by the tag `SeaEggGuardian` | Mostly. All nests use the biome `CoralReef` |
| Egg chances | `BiomeConfig`, one table for each biome | Yes |
| Light, fog, water colour | One setting for the whole place, plus coloured sand at the nests | No |
| Saving | One record for each player, no biome in it | Yes |

## How it should be built

### Map

- Each biome is a stretch of the route, about **350 to 450 studs** long, like the reef now (z 508 to 842).
- Between two biomes: a **gate stretch of 80 to 120 studs** with a bend, a tunnel or tall rock. From inside one biome, the next must not be visible past the gate. This is the most important rule in this document.
- The route stays continuous along +Z, without loading screens. Fifteen biomes are about 6,000 studs. At 24 studs a second that is over four minutes one way, so the owner will want a fast way home. That is a gameplay decision and is not made here.
- Roblox positions stay exact enough at 6,000 studs.

### Loading the world

- Put everything of a biome in **one model for each 128 to 256 studs**, with `ModelStreamingMode = Atomic` only where halves would look broken: arches, landmarks, nests. Nothing should be `Persistent` except the gate shapes seen from afar.
- Lower `StreamingTargetRadius` from 1,024 to about **512**, `StreamingMinRadius` to about 256. *Estimate; has to be tried with the second biome.* It cannot be lowered now: home would lose its far cliffs.
- Client scripts must accept parts that come and go. `ReefDetail` already listens for this. `ReefLife`, `ReefEvents` and `ReefGarden` have to be checked.
- After fast travel, call `Player:RequestStreamAroundAsync` before the diver is moved.
- A biome's templates belong in `ServerStorage`, never in `ReplicatedStorage`, or every phone loads all fifteen.

### Light from one biome to the next

- Give each biome a small table: fog, water colour, light, sand, ambience sound.
- Each client blends between two tables by its own position in the gate stretch, over 80 to 120 studs. Other players are not affected.
- Blend at most ten times a second, and only while inside a gate. Outside, nothing is written.
- Keep the shared dark blue as the base, so that biomes read as one ocean.

### Guardians

- On the server, a guardian thinks only while a player is within about **250 studs** of its nest. Three guardians cost almost nothing now. Forty-five should sleep unless someone is near.
- On the client, a guardian is always drawn within 300 studs. It is never subject to the creature limits.
- A guardian never leaves its own biome. Its limits (`GuardianMinZ`, `SafeZ`) must move from one shared number to its nest.

### Eggs

- Each nest names its biome, and its eggs come from that biome's table in `BiomeConfig`. The rolls stay on the server.
- Wild eggs exist only in biomes with a player in them or in the neighbouring biome. The refresh timer keeps running, so nobody gains by waiting outside.
- Five eggs a nest and three nests a biome give 225 eggs in all if everything were awake. With the rule above it is 15 to 45. *Estimate.*

### Creatures

- Creatures live only at home, so more biomes do not add any. What grows is variety: more kinds means more meshes and pictures in memory.
- Load a creature's model the first time that kind is needed, not all kinds at the start.
- Kinds with the same body should share meshes and pictures.
- **Near-by copies with fewer triangles are the biggest gain left.** Roblox makes no simpler version of our creatures, so each costs the same at 20 and at 900 studs. See [the art budgets](../ArtDirection/Blender-Performance-Budgets.md).

## Budgets

For one view on Medium, 1920 x 1080. The "now" column is measured with eight reefs of six creatures, 16 of them giants.

| | Now | For any new biome |
|---|---:|---:|
| Triangles, most in any view | 657,000 | **600,000** |
| Triangles, normal view | 492,000 | 400,000 |
| Draw calls, most | 680 | **600** |
| Draw calls, normal | 541 | 450 |
| Drawn by scripts each frame | 0.5 ms or less in busy moments | 0.5 ms |
| Parts in one biome | 1,923 | 1,500 |
| Sparks and bubbles in the air | About 300 a second | 300 |
| Shadow casters | 3,054 in the whole place | 1,200 near the player |

On Low: 500,000 triangles and 400 draw calls at most. Now: 599,000 on the way home, so **Low is still above this aim.** The missing part is art: simpler shapes for the route trees and older cliffs.

### Memory

Studio's own total is 3 to 4 GB, mostly Studio itself, so only the parts we can tie to the game are useful. These have to be measured again in the real app.

| Group | Now | For 15 biomes with loading in pieces |
|---|---:|---:|
| Pictures | 84 MB | 150 MB: two biomes loaded, the rest not. *Estimate* |
| Meshes | 12 to 14 MB | 25 MB. *Estimate* |
| Parts | 55 to 76 MB | 90 MB. *Estimate* |
| Terrain | 38 MB | 60 MB. *Estimate* |
| Game scripts | About 10 MB | 15 MB. *Estimate* |

Without loading in pieces, 15 biomes would need about 15 times the reef's share of pictures and parts. Phones could not hold that.

- At most **four new 1,024-pixel pictures for a biome**, plus the shared ones. Reuse the stone, sand and coral sets.

### Network

- Now: 0.4 kB a second in, 0.5 to 0.8 out for one quiet player; about 1 during a hatch.
- The server never sends creature movement: each client works it out. Keep it that way.
- New biomes must not add messages sent every frame to everybody. Send guardian movement only to players in the same or the next biome.
- Aim: under 20 kB a second in for a full server. *Estimate, to be measured with eight real players.*

### Phones

- The phone layout and all controls were tested in Studio's emulator only. **No real phone has been measured.** This is the largest unknown.
- Aim: 30 frames a second on a phone with 3 GB of memory.
- Low removes far creatures, shadows and sparks. It never removes landmarks, guardians, eggs, buttons, or creatures close by.

### Server

- Creatures cost the server almost nothing: it stores them, and earnings are worked out from time.
- Guardians, eggs and saving are counted for each player and each awake nest. With sleeping nests, a full server with 15 biomes should cost about as much as three to eight awake biomes now. *Estimate.*

## What to change first

| Order | Work | Why now |
|---:|---|---|
| 1 | Measure on a real phone, and in the Roblox app instead of Studio | All limits here rest on one desktop PC |
| 2 | Simpler far shapes for creatures, route trees and old cliffs (art) | Frees 100,000 to 200,000 triangles. *Estimate* |
| 3 | Cut the reef into stretches and lower the streaming radius | Everything else depends on it |
| 4 | Light and water colours in a table for each biome, blended in the gate | Second biome needs its own look |
| 5 | Nests name their biome; guardian limits belong to the nest | Second biome needs its own eggs |
| 6 | Guardians and wild eggs sleep when nobody is near | From about the third biome |
| 7 | Load creature kinds when first needed | From about 25 kinds |

Steps 3 to 6 change scripts and grouping only. They need no new art and no change to saved data.

## Rules that keep it fast

- One script moves many things. No script or frame event inside a single creature, plant or light.
- Nothing is written that has not changed.
- What follows the camera comes from a pool of fixed size.
- What a player owns, earns or can touch never depends on what is drawn.
- Every biome is measured on the way home with eight full reefs before it is accepted. `tools/CrowdTest.luau` does this.
