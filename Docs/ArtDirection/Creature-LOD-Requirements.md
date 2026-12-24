# Light creature art: what to deliver

For the artist. Task 12K, 24 December 2026. **No replacement art was made.** The game is ready for these files: put a model with the right name in the right folder and it is used, with no script to change.

Tested with stand-ins that were removed again. Sizes and names below were read from the models in the game.

## Why

A creature costs all its triangles at any distance, because Roblox makes no simpler shape for these models. With eight reefs of 20, the swim home reaches 677,000 triangles (aim: 660,000), and far creatures already fade out to keep it there. Light art lets players see them all.

## The three levels

| Level | Shown from, on Medium graphics | Low | High | Ultra |
|---|---|---|---|---|
| Near: today's model | 0 | 0 | 0 | 0 |
| Medium | 95 studs | 70 | 110 | 150 |
| Far | 170 studs | 120 | 200 | 280 |

It changes back 8% later than it came, so nothing flickers. The game keeps place, turn, size, colours, name, prompt and owner.

## Budgets

| File name | Near now | Medium | Far | Meshes Medium / Far |
|---|---:|---:|---:|---|
| `Riftfang_Medium`, `Riftfang_Far` | 11,572 | 4,500 | 1,200 | 1 / 1 |
| `Tidecrown_…` | 11,516 | 4,500 | 1,200 | 1 / 1 |
| `Lunara_…` | 11,366 | 4,500 | 1,200 | 9 / 1, see below |
| `Veilwing_…` | 8,712 | 3,500 | 1,000 | 2 / 1 |
| `SunnyPuff_…` | 4,456 | 1,500 | 400 | 1 / 1 |
| `SeaTurtle_…` | 3,888 | 1,500 | 400 | 1 / 1 |
| `Butterflyfish_…` | 3,172 | 1,200 | 350 | 1 / 1 |
| `Clownfish_…` | 3,144 | 1,200 | 350 | 1 / 1 |
| `RoyalPuffer_…` | 2,660 | 1,100 | 350 | 1 / 1 |
| `Stingray_…` | 2,524 | 1,000 | 300 | 1 / 1 |
| `CrystalPuffer_…` | 2,488 | 1,000 | 300 | 1 / 1 |

**Order of value:** the four Far giants, then the four Medium giants, then Far for the small ones, then Medium for the small ones. Each file helps on its own. Without a Far file the Medium one is used, and without that the Near one.

**Lunara:** an earlier version of the budget document asked for 3 meshes. The code that moves her wings needs the same nine named meshes, so please keep nine in Medium. Far is one.

## Coordinates, size and pivot

- 1 Blender unit is 1 stud. Export as GLB, scale applied.
- In the game: +Y up, the nose towards **-Z**. Small creatures may keep the front of their Near file, but Medium and Far must have the same one.
- **Same pivot and same outer size as Near.** Put them on top of each other in Blender: no visible jump.

| Creature | Size X, Y, Z of the Near model |
|---|---|
| SunnyPuff | 4.0, 3.0, 3.5 |
| Clownfish | 3.5, 2.6, 4.0 |
| Butterflyfish | 3.5, 3.7, 4.0 |
| SeaTurtle | 4.0, 1.5, 3.3 |
| Stingray | 3.7, 0.9, 4.0 |
| RoyalPuffer | 4.0, 3.3, 3.4 |
| CrystalPuffer | 4.0, 3.4, 3.6 |
| Tidecrown | 19.0, 9.3, 5.9 (mesh before it is turned) |
| Riftfang | 12.7, 8.4, 17.8 |
| Veilwing | 18.2, 3.7, 13.5 |
| Lunara | 30 across the wings when put together |

Large and Titanic are the same files made bigger. Please do not send separate ones.

## Model hierarchy

Everything goes into `ReplicatedStorage.SeaEgg.Models.Creatures`.

| | Medium | Far |
|---|---|---|
| Small creature | `Clownfish_Medium` (Model) with one MeshPart, set as PrimaryPart | The same |
| Tidecrown | MeshPart `Tidecrown`, its bones, the `Swim` clip | One MeshPart, no bones |
| Riftfang | MeshPart `Riftfang`, its bones, the `Swim` clip | The same as above |
| Veilwing | `RootPart`, `Scales` with the stars painted on, `Veil`, its bones, the same clips | One MeshPart |
| Lunara | `Body`, `LWing`, `LTip`, `RWing`, `RTip`, `Tail1`, `Tail2`, `Tail3`, `MoonHalo` | One MeshPart |

## Bones and movement

Names, places and parents of the bones must be exactly those of Near. Then the same clip plays, and the effects find their places.

| Creature | Bones |
|---|---|
| Tidecrown, 19 | `Skull`, `Jaw`, `Spine01` to `Spine15`, `ClawL`, `ClawR` |
| Riftfang, 10 | `Skull`, `Jaw`, `Peduncle01` to `Peduncle05`, `Scythe`, `FinL`, `FinR` |
| Veilwing, 14 | `Spine0` to `Spine5`, `Head`, `Jaw`, `L0` to `L2`, `R0` to `R2` |
| Lunara and all small ones | None. Script moves the parts |

- **Medium:** swim clip as Near. Mouth and finger movement can be left out, but the bones must stay.
- **Far:** a still pose from the middle of the swim, wings a little raised. The game still moves and turns it along its route.
- Hatching always uses Near.

## Attachment names

**None is needed.** The files hold no Attachments today: the game makes them by script and hangs them on the bones above. Only a missing or renamed bone would break an effect. Far giants have no effects.

## Pictures and mutations

- Use **the same picture and the same places on it (UV)** as Near. No new picture for Medium or Far.
- Silver, Golden, Diamond, Rainbow and Abyssal then work without more files.
- Veilwing in two meshes: its mutation pictures exist for `Scales`, `Stars` and `Veil`. Keep the names `Scales` and `Veil`. Leave `Stars` out.
- Glowing parts that change colour (Lunara's `MoonHalo`) stay a mesh of their own in Medium. In Far, paint them bright.
- Keep, in this order: outline, main colours, glowing parts, face.

## Heartbloom 04B

The present tree stays until the approved new one is here. Full measurements are in [Heartbloom-04B-Requirements.md](Heartbloom-04B-Requirements.md).

| | Near | Far |
|---|---|---|
| Triangles | 40,000 or fewer | 8,000 or fewer |
| Name | `Heartbloom` | `Heartbloom_Far` |
| Meshes | `Canopy`, `Braid`, `Heart`, `Pendants`, `Reef` | `Canopy`, `Braid`, `Heart`. Paint pendants and ledge into them or leave them out |
| Origin | Base in the middle, on the sand, heart towards -Z | Exactly the same |
| Pictures | One shared | The same one |
| Movement | Pendants sway | None |

- Far must keep the outline, the pink heart and the split between dark trunk and bright canopy.
- **Not built yet:** the tree is scenery, so it uses `ReefDetail`, which can already swap near and far scenery by distance. Connecting `Heartbloom_Far` and choosing its distance (about 400 studs as a first try) is a small step once the file is here.

## Before you send a file

1. Triangles and meshes are inside the table.
2. Name, front, pivot, size and bones match Near.
3. Near, Medium and Far lie on top of each other.
4. The outline can be read as a thumbnail of 120 pixels.
5. No hidden or doubled faces.

The files need an upload to Roblox. The owner is asked first.
