# Art budgets for Blender

For the artist. How heavy each kind of model may be, so that a full server stays smooth. Written during Task 12J, 24 December 2026.

**Measured** numbers were read from the models in the game or from the running game. Everything marked **E** is an estimate worked out from them. All speeds come from one desktop PC. **No real phone has been measured yet**, so treat the phone side as a careful guess.

## The most useful facts

1. **Our creatures never get simpler by themselves.** Roblox makes lighter shapes for most models, but not for these: a creature costs every one of its triangles at 20 studs and at 900. Measured on all of them.
2. **The number of pieces matters as much as triangles.** Each mesh is at least one draw call, and once more in the shadow.
3. **The whole picture may hold 660,000 triangles.** Swimming home with a full server now reaches 657,000. New art has to replace weight, not add to it.
4. Sixteen giants would cost about 170,000 triangles. The game now draws at most 7 far giants on Medium, so far ones disappear. **A light far version would let players see all of them again.**

## Requested first: light versions of the creatures

This is the largest gain open to us. Please deliver a second and third shape for each creature below. I have not made any myself.

| Creature | Triangles now | Medium version | Far version |
|---|---:|---:|---:|
| Riftfang | 11,572 | 4,500 | 1,200 |
| Tidecrown | 11,516 | 4,500 | 1,200 |
| Lunara | 11,366 in 9 meshes | 4,500 in the same 9 | 1,200 in 1 |
| Veilwing | 8,712 in 3 meshes | 3,500 in 2 | 1,000 in 1 |
| SunnyPuff | 4,456 | 1,500 | 400 |
| SeaTurtle | 3,888 | 1,500 | 400 |
| Butterflyfish | 3,172 | 1,200 | 350 |
| Clownfish | 3,144 | 1,200 | 350 |
| RoyalPuffer | 2,660 | 1,100 | 350 |
| Stingray | 2,524 | 1,000 | 300 |
| CrystalPuffer | 2,488 | 1,000 | 300 |

Rules for these files:

- Same origin, same front, same size, same outline. Swapping them must not move anything.
- Same picture and the same places on it, so that Silver, Golden, Diamond, Rainbow and Abyssal keep working.
- Names: `Tidecrown_Medium`, `Tidecrown_Far`, and so on.
- The medium giants keep the same skeleton and bone names, so the same movement plays. The far ones need no skeleton: one still mesh, in the middle of its swim.
- Keep, in this order: outline, main colours, glowing parts, face. Leave out scales, teeth, fingers and the inside of the mouth.
- The medium version is shown from about 95 studs, the far one from about 170, on Medium graphics.

What it would save: with today's fullest server about **60,000 to 90,000 triangles** in the views across home (E), and nothing would need to fade away in most views (E).

After the creatures, the same is worth doing for the **route trees** (`Route`, 65,000 triangles together at the heaviest point) and the **volcano rocks** (59,000).

## Creatures

| | Common | Rare | Legendary | Mythical | Divine |
|---|---|---|---|---|---|
| Triangles, recommended | 2,500 | 3,000 | 3,500 | 8,000 | 9,000 E |
| Triangles, most | 3,500 | 4,000 | 5,000 | 10,000 | 12,000 E |
| Meshes | 1 | 1 | 1 | 1 to 3 | 1 to 4 |
| Picture size | 512 | 512 | 512 | 1,024 | 1,024 |
| Materials | 1 | 1 | 1 | 2 | 2 to 3 |
| Shapes to deliver | Near, Medium, Far | Near, Medium, Far | Near, Medium, Far | Near, Medium, Far | Near, Medium, Far |
| Medium / Far triangles | 1,000 / 300 | 1,200 / 350 | 1,500 / 400 | 3,500 / 1,000 | 4,500 / 1,200 |
| Most drawn at once, Medium graphics | 24 far, all near | the same 24 | the same 24 | 7 far, all near | the same 7 |
| Shadow | Near and Medium | Near and Medium | Near and Medium | Nearest giants only | Nearest giants only |
| Movement | By script, no bones | The same | The same | 14 to 20 bones, 3 clips | 14 to 20 bones, 3 clips |
| Sparks a second, near | 2 to 4 | 4 | 6 | 15 | 25 |

- In the game now: small creatures 2,488 to 4,456 triangles, giants 8,712 to 11,572.
- Uncommon and Epic follow Common and Rare. The Mythical column is for giants. A small Mythical, such as the Crystal Puffer, follows Legendary.
- No Divine creature exists yet, so those numbers are estimates.

## Large and Titanic

Large and Titanic are the **same model made bigger**, not another one. That is good for memory and must stay so.

| | Large | Titanic |
|---|---|---|
| Triangles, recommended / most | As its rarity | As its rarity |
| Check in Blender | No visible corners at 1.5 times the normal view | A face and an outline that still look finished when it fills half the screen |
| Pictures | As its rarity | 1,024, also for small creatures that get a Titanic form |
| Meshes, materials | As its rarity | As its rarity |
| Far version | Needed most: it is seen from everywhere | Needed most |
| Most drawn at once | Inside the same limits of 24 and 7 | The same |
| Shadow | As its rarity | On, near only. Its shadow is large and costly |
| Movement and sparks | As its rarity | As its rarity. Sparks grow in size, not in number |

## Guardians

| | Recommended | Most | Now |
|---|---:|---:|---|
| Triangles | 8,000 | 12,000 | King Puffer 9,656, Ember Lion 6,164, Moon Manta 4,608 |
| Meshes | 6 | 10 | 10, 7, 7 |
| Picture | 1,024 | 1,024 | |
| Materials | 2 | 3 | |
| Shapes | Near, and one far of 2,000 | | Near only |
| At once | 3 in one biome | | 3 |
| Shadow | On | | |
| Movement | Separate named parts or up to 20 bones; sleep, wake, chase, lunge | | |
| Sparks a second | 15 | 30 | |

Guardians are never hidden while a player is near, so they get no help from the distance rules.

## Everything else

| | Eggs | Main landmarks | Coral arrangements | Trees | Rocks | Trainer equipment | Small decoration | Buildings |
|---|---|---|---|---|---|---|---|---|
| Triangles, recommended | 1,500 | 25,000 | 1,000 | 1,500 | 60 to 400 | 1,500 | 300 | 4,000 E |
| Triangles, most | 2,500, giants' eggs 5,000 | 40,000 | 1,500 | 2,500 | 1,500, big cliffs 3,000 | 3,000 | 800 | 8,000 E |
| Now | 960 to 4,930 | Heartbloom 47,360, arch 21,488 | 324 to 1,860 | | 36 to 3,318 | About 3,000 for a sign | | None yet |
| Meshes | 1 to 3 | 5 | 1 | 1 | 1 | 3 | 1 | 4 |
| Picture | 512 | 1,024 | Shared 1,024 | Shared | Shared | Shared | Shared | Shared 1,024 |
| Materials | 1 to 2 | 2 | 1 | 1 | 1 | 2 | 1 | 2 |
| Shapes | Near | Near and far, far at most 8,000 | Near and far of 200 | Near and far of 200 | Near and far of 30 to 200 | Near | Near | Near and far of 800 |
| Most in one view | 15 | 2 | 60 E | 40 E | 80 E | 8 | 100 E | 6 E |
| Shadow | On | Main shape only | Near only | On | Big ones only | On | Off | On |
| Movement | None | Hanging parts sway | Kelp sways by script | None | None | One moving part | None | None |
| Sparks a second | 0, giants' eggs 5 | 10 | 0 | 0 | 0 | 5 | 0 | 5 |

- Pieces that repeat should be **exactly the same mesh with the same picture and material**. Roblox then draws them together.
- Coral, rocks, trees and decoration of one biome share one 1,024 picture.
- Leave out faces that touch the sand or a wall.

## Is 40,000 still right for Heartbloom?

**Yes: aim for 40,000 or less, and never more than 47,360.** Measured at the heaviest point of the swim home, on Medium:

- The route's Heartbloom costs 47,000 triangles there, and the home one another 28,000 in its simpler shape. Together 75,000 of 651,000, more than any other object.
- With a full server the peak is 657,000. **Only 3,000 are free.** A heavier tree would go straight over the limit.
- A tree of 40,000 saves about 7,000 for the route copy, and probably 4,000 for the home one (E).

**One more wish:** a far version of **8,000 triangles or less** with the same outline, pictures and origin. It would save about 20,000 at the heaviest point (E) and make sure the far tree looks as you intend, not as Roblox simplifies it.

## Before you send a file

1. Triangles, meshes and pictures are inside the "most" columns, and written in a table.
2. Names, origin and front are the same as in the older version.
3. The outline can be read at 100 studs, about a thumbnail of 120 pixels.
4. No hidden faces, no doubled faces, no empty materials.
5. Near, medium and far fit exactly on top of each other.
