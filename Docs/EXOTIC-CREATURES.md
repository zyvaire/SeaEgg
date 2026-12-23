# Adding a giant (exotic) creature

A giant is a normal owned item: egg, steal, bag, hatch, place, income, save and index all come from the shared code. A new one needs a model, three rows of settings and, if wanted, its own drawing code.

## What to supply

| Thing | Needed? | Notes |
|---|---|---|
| Creature mesh, original Blender source and GLB | Yes | Textured. Say how long (or wide) it is in studs and which way its nose points |
| Swim clip | No | Without one it glides and sways |
| Colour picture for each mutation | No | Without them it gets the tint every reef creature uses |
| Egg | Yes | A model of its own, or a supplied reef egg with a new picture |
| Sounds | No | Approved Roblox audio ids only |

## Steps

1. **Creature model.** Put it in `ReplicatedStorage.SeaEgg.Models.Creatures`, named after the species. It needs a `PrimaryPart`, and its pivot must face -Z, the way it swims. `tools/PlaceExotics.luau` shows how the first two were made.
2. **Egg model.** Put it in `ReplicatedStorage.SeaEgg.Models.Eggs`. One shell as `PrimaryPart`; lights and glints go inside the shell so they follow it into anyone's hands. Add it to `EGGS` in `tools/PlaceExotics.luau`; all three giants use their own shells from `ServerStorage.ReefPolish`. `PlaceExotics("NameEgg")` makes one egg and touches nothing else.
3. **`EggConfig.Eggs`**: name, `species`, model. This is what makes the egg decide the species.
4. **`CreatureConfig.Species`**: name, rarity, income, weight. Copy the Tidecrown row, `radius` and `motion = moored` included.
5. **`ExoticConfig.Kinds`**: see below.
6. **Test in Studio** with the Workspace attributes `SeaEggForceEgg`, `SeaEggForceSize`, `SeaEggForceMutation`, and `SeaEggStore = "Mock"`. They do nothing outside Studio. Remove them before saving.
7. Only when the owner approves: add the egg to a spawn table. No giant is in one yet.

## `ExoticConfig.Kinds`

| Field | Meaning |
|---|---|
| `renderer` | Module in `Collection.Exotics` that draws it. `"Plain"` needs no new code |
| `mesh` | Length or width of the supplied model |
| `studs` | Length or width it swims at, for each of the five sizes |
| `body` | `"Long"` bends along its route, `"Solid"` keeps its shape |
| `ahead`, `behind` | Long only: how much of the body is before and after the point on the route |
| `across`, `most` | Room to each side, wings and aura included, and its limit in studs |
| `bends` | Long only: extra room at the sides and at the ends, where nose and tail swing wide |
| `up`, `down` | Room above and below |
| `held`, `ghost` | Size in the hands and in the placement preview |
| `skins`, `skinFolder`, `glow` | Mutation pictures, or SurfaceAppearances, and the colour of glowing parts |
| `near`, `far` | Where full and simple effects end, in its own lengths |
| `hatch` | `style` (`"Tide"`, `"Celestial"` or `"Rift"`), seconds until its owner gets it, and four colours |

`ahead`, `behind`, `across`, `bends`, `up` and `down` are shares of its own length. **They keep it inside the fence.** Measure the moving body, not the resting one, and check every size in a corner reef.

## Drawing code of its own

Copy `Collection/Exotics/Tidecrown.luau`. A renderer has one function, `new(spec)`, and returns `start`, `draw`, `detail` and `loud`; `ExoticTypes.luau` explains each. Rules:

- Put everything it makes in `spec.folder`. Destroying that folder must remove all of it.
- If `spec.rich` is false, make the body only.
- `calm` is Reduced Motion: no swaying, flashing or waves.
- `ExoticView` decides who gets which effects. A renderer never raises its own level.
- Aura and sound are modules the renderer uses. Leave out what the creature lacks.

## Hatch show of its own

Add a function to `STYLES` in `Collection/HatchExotic.luau` and name it in `hatch.style`. `HatchRift.luau` shows one in a module of its own, built on `HatchStage`. It returns the egg's movement, the light, the creature's way out and the camera. Shell, shards, clean-up, Reduced Motion and other players' cameras are already handled.

Three things a show may add, all optional:

- A third value from `camera`: the field of view (62 otherwise).
- `keep(t, since)`: what the owner's camera must see, as `{ eye, middle, radius }`. `FilmSet` hands it to `ExoticView` and `CreatureView`, which fade anything in the way **on the owner's screen only**. It has to be named every frame and runs out after 0.25 s, so nothing stays faded after an error, a reset or a skip. `Tide` and `Celestial` do not use it yet.
- `still`: its own Reduced Motion version, where nothing moves and the camera is left alone. Without it, the shared quiet one plays.

For a face-to-face reveal, keep the pose apart from the swimming route as `RiftFlight` does. It picks the direction, fits the camera to the real outline and the shape of the screen, and swims off in one gentle bend.

`HatchVeil` and `VeilFlight` show a second way in: out of an upright opening behind the egg, with the clip's own opening of the wings timed to the film. A model with more than one material keeps its mutation pictures in a folder for each mutation, one `SurfaceAppearance` named after each part.

## Limits for all of them

`Budget`, `Modest` (phones) and `Quiet` in `ExoticConfig`: nearest giants first, the rest are bodies without effects. A reef holds at most as many as fit without touching; the server refuses more ("Water"). A giant's lane is saved with its spot, so a reef comes back as it was left. After changing sizes, routes or `Phases`, run `tools/TestReefLayouts.luau`: lanes that no longer fit are handed out again.
