# Heartbloom 04B: what the replacement tree must fit

For the artist. Everything here was read from place version 261 or measured in Play mode on 23 December 2026. No new tree has been modelled. The present tree is unchanged.

Studs unless noted. **Size 1** means the template before it is enlarged.

## In short

- Five meshes, **47,360 triangles**. The replacement should aim for **40,000 or less** and must not pass 47,360, rock ledge included.
- The same model is placed **twice**: at home (19.5 times) and on the route (7.75 times). Both can be in view while swimming home, where only about 13,000 triangles are left under our limit of 660,000. Each triangle added to the model can cost two.
- Keep the names `Canopy`, `Braid`, `Heart`, `Pendants` and `Reef`, the base at the same point, and the heart facing the same way. Then **no script needs to change**.

## Pictures

![Front](Heartbloom-04B/01-front.jpg)

| | | |
|---|---|---|
| [1 Front](Heartbloom-04B/01-front.jpg) | [2 Left](Heartbloom-04B/02-left.jpg) | [3 Right](Heartbloom-04B/03-right.jpg) |
| [4 Back](Heartbloom-04B/04-back.jpg) | [5 Top](Heartbloom-04B/05-top.jpg) | [6 Heart close-up](Heartbloom-04B/06-heart.jpg) |
| [7 Roots](Heartbloom-04B/07-roots.jpg) | [8 Canopy](Heartbloom-04B/08-canopy.jpg) | [9 From the player spawn](Heartbloom-04B/09-player-spawn.jpg) |
| [10 From the returning route](Heartbloom-04B/10-returning-route.jpg) | [11 From the opposite side](Heartbloom-04B/11-opposite-side.jpg) | |

In picture 2 the neighbouring cliffs were taken away on the test screen only, and in picture 5 the water, because they stood in front of the tree. The players see them. Left and right are as seen when facing the heart.

## Where it stands

| | Home tree | Route tree |
|---|---|---|
| Studio path | `Workspace.SeaEggHeartbloom.Heartbloom.Heartbloom` | Same folder, second model |
| Pivot (base, middle) | -290, 61, 290 | -3, 59.4, 776 |
| Turn about the upright axis | -62° | 0° |
| Scale | 19.5 | 7.75 |
| Outer size X, Y, Z | 195.5 x 162.0 x 135.8 | 77.7 x 64.4 x 54.0 |
| Middle of that box | -280.7, 141, 284.6 | |
| Heart light reach | 58 | 26.35 |
| Solid trunk | None | One invisible box, 20.2 x 27.9 x 15.5 |

- The pivot lies at the foot of the ledge, on the sand. The model has no PrimaryPart.
- The heart faces the model's own **-Z**, which is the front.
- Sizes of single meshes below are in the model's own directions, before the turn.

## The meshes

All five are plain MeshParts: SmoothPlastic, white, no SurfaceAppearance, no collision, no touch, no query, anchored, RenderFidelity Automatic. All wear one colour picture, `rbxassetid://71439826175091` (256 x 256, 8 x 8 flat squares).

| Mesh | Mesh ID | Triangles | Size at home | Size 1 | Shadow | Drawn up to |
|---|---|---:|---|---|---|---|
| `Braid` trunk and roots | 106231517047990 | 6,582 | 158.5 x 155.3 x 82.0 | 8.1 x 8.0 x 4.2 | Yes | Always |
| `Canopy` | 133873199843636 | 16,940 | 195.5 x 66.0 x 86.2 | 10.0 x 3.4 x 4.4 | Yes | Always |
| `Heart` | 96873335751324 | 1,298 | 52.2 x 38.0 x 24.1 | 2.7 x 1.9 x 1.2 | Yes | Always |
| `Pendants` hanging crystals | 102017205828774 | 3,864 | 160.6 x 75.7 x 61.4 | 8.2 x 3.9 x 3.1 | No | 460 |
| `Reef` rock ledge | 125883633369323 | 18,676 | 168.9 x 63.9 x 135.8 | 8.7 x 3.3 x 7.0 | No | 700 |
| **Together** | | **47,360** | | | | |

Middle of each mesh in the world, home tree: Braid -292.7, 137.6, 291.7. Canopy -290, 189, 289.5. Heart -272.7, 179.7, 265.6. Pendants -290.7, 158.3, 283.3. Reef -281.8, 93, 282.5.

## Budget for the new tree

| | Aim | At most |
|---|---:|---:|
| Canopy | 16,000 | 18,000 |
| Trunk and roots | 9,000 | 12,000 |
| Heart | 1,500 | 2,000 |
| Hanging crystals | 3,500 | 4,000 |
| Rock ledge | 10,000 | 18,700 |
| **Together** | **40,000** | **47,360** |

- The single limits add up to more than the total on purpose. The total wins.
- **Meshes:** five is best, six at most. Each one costs a draw call for each tree, and again in the shadow.
- Triangles taken from the ledge are the best place to pay for more roots: the ledge is the heaviest mesh and mostly hidden by cliffs and coral.
- Roblox accepts at most 20,000 triangles in one mesh.
- One colour picture for all, please. A second one for the heart is fine if it needs to be brighter.

## How much of the screen it fills

Measured by drawing the tree in one flat colour and counting its pixels. Game camera, 70° field of view, 1280 x 720. "Alone" means with nothing in front of it.

| Camera | Visible | Alone | Width x height on screen |
|---|---:|---:|---|
| Player spawn | 3.9% | 4.7% | 19% x 29% |
| Inside a home reef | 5.7% | 6.6% | 24% x 34%, cut by the screen edge |
| Home, wider view | 5.9% | 6.9% | 25% x 37%, cut by the screen edge |
| Coming home, at the shell gate | 5.7% | 7.4% | 22% x 45%, cut by the screen edge |
| Opposite side of the sanctuary | 2.1% | 2.5% | About 15% x 25%, read from the picture |

At spawn the whole tree is about 250 pixels wide on a 1280 pixel screen, and one canopy block about 10 to 15. **The outline, the heart and the split between dark trunk and bright canopy matter more than small detail.**

## The heart's glow

- The heart is a normal mesh coloured yellow in the picture. It does **not** light up by itself.
- The glow comes from one `PointLight` in an `Attachment` under `Heart`: colour #FFC460, brightness 7 at home and 3 on the route, no shadows.
- The attachment is placed by the builder, at size 1: **-0.69, 6.0, -1.37** from the pivot, then 16 studs further to the front. Keep the middle of the new heart close to that point, or tell us the new one.
- The tag `SeaEggHeartLight` lets `ReefLife` make the light breathe, one slow breath in eight seconds.
- On the lowest graphics the light does little and the heart looks flat. A **separate heart mesh with a plain bright colour** is welcome: it can then be made of Roblox's Neon material without a new script. Leave the glow out of the picture; do not paint it on the trunk.

## Hanging crystals

- One mesh with all strings. No bones, no movement, no light, no shadow.
- Because of the name `Pendants` they fade out beyond 460 studs and get the tag `SeaEggNear`.
- Keep them off the front of the heart. From below the lowest one hangs about 55 studs over the ledge at home.

## Particles and effects

No particle has to be attached to the model. Attachments in the file are thrown away on installation.

| Effect | How it finds the tree | What you must keep |
|---|---|---|
| Petals of light sinking from the heart | Fixed point in `ReefLifeConfig.Heart`: -252, 180, 254 | The heart near its present place |
| Blossom falling now and then | Tag `SeaEggCrown`, put on `Canopy` by the builder | The name `Canopy` |
| Warm pool of sunlight, soft sound | Fixed points in `ReefLifeConfig` | The heart near its present place |
| Light breathing | Tag `SeaEggHeartLight` | The name `Heart` |

## Collision

- The home tree has none. It stands outside the area where players swim.
- The route tree has one invisible box as its trunk, made by the builder. At size 1 it is 2.6 wide, 3.6 high and 2 deep, its middle 4.4 above the pivot.
- If the new trunk is wider than that at the bottom, tell us, and the box is changed. Do not send collision meshes.

## Scripts that depend on it

| Script | What it needs |
|---|---|
| `tools/BuildReefArt.luau`, `heartbloom()` | Template `ServerStorage.SeaEggReefArt.Heartbloom` with children `Heart` and `Canopy` |
| `tools/BuildReefArt.luau`, `Tool.finish()` | `Reef`, to set its drawing distance |
| `ReefLife` | Tag `SeaEggHeartLight` |
| `ReefEvents` | Tag `SeaEggCrown` |
| `ReefDetail` | Tag `SeaEggNear` and `FarAt` on `Pendants` |
| `ReefAmbience`, `EggService` | Only the outer folder's name, `Workspace.SeaEggHeartbloom` |

No script reads a mesh ID, a triangle count or an exact size.

### What can be replaced without touching game scripts

| Part | Free to change | Note |
|---|---|---|
| Braid, Canopy, Pendants, Reef | Yes, each on its own | Same name, same pivot |
| Heart | Yes | Same place, within about 1 stud at size 1 |
| Colour picture | Yes | One line in the template |
| An extra mesh, such as a second canopy layer | Yes | Any new name works. It is drawn at every distance |
| Height, width | Within about 10% | A larger tree would cut into its neighbours |
| Names, pivot, front | **No** | The builder or an effect would miss it |

## File requirements

- GLB or FBX with separate objects named `Heartbloom__Canopy`, `Heartbloom__Braid`, `Heartbloom__Heart`, `Heartbloom__Pendants` and `Heartbloom__Reef`.
- **At size 1**: about 10.0 wide, 8.3 high, 7.0 deep, ledge included. One Blender metre must arrive as one stud.
- Origin at the foot of the ledge, middle. All transforms applied: the builder drops any turn of a single mesh. Heart toward -Z in Studio, which is the same way round as `Models/Heartbloom`.
- Triangulated, no doubled faces, normals outward, no bones, no lights, no cameras, no empties needed.
- Flat colours from one 256 x 256 PNG, hard edges. No normal, metal or roughness pictures: we do not use SurfaceAppearance here.
- Please send a table with the triangles and the outer size of each object.

## Replacing it, step by step

1. Save the place and write down the version.
2. The owner agrees to the upload. The file is imported once in Studio.
3. Compare each mesh with the artist's table.
4. Keep the old template: move `ServerStorage.SeaEggReefArt.Heartbloom` to a folder `HeartbloomBefore04B`.
5. Put the new meshes in a Model named `Heartbloom` with its pivot at 0, 0, 0. Set the properties listed under "The meshes".
6. Run the builder from a fresh clone of `ServerStorage.ReefTools`, as in `src/INSTALL.md`. It places both trees and adds light, tags and box.
7. Take the eleven pictures again from the same cameras and count triangles from z 860 to z 620 on the way home. The most allowed is 660,000. Now it is 647,000 to 653,000.
8. To go back: put the old template back and run the builder again.

Do not run `BuildReefArt.install`: it replaces every template, not only this one.

## What we would like to see change

From the approved picture, most important first:

1. A rounder canopy in layered clumps, lighter on top. Now it is flat blocks.
2. A thicker heart opening that reads from spawn. Now the yellow shape looks like a fan or a shell.
3. More and thinner roots, twisted round each other, spreading over the rock.
4. A ledge in slate and sandstone, like the cliffs beside it. Now it is strong blue: squares 41 to 44 of the tree's own colour picture.
