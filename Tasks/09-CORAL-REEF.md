# Task 09 • Coral Reef expansion

Start on zyvaire/SeaEgg branch `task/09-coral-reef`, based on 08B at 8e95e91. Work in the correct SeaEggDev development place. Check for local changes and newer Studio saves before starting. Preserve the working version. Make a separate implementation branch. No live publishing, merge, account changes or purchases.

## Goal

Complete the seven-species Coral Reef. Keep the King Puffer route and the bright arch visible from the open central channel. Add two side encounters using the existing AI and server checks. Save the existing egg lift, carry, contact, 07D cinematics and mutation effects. Do not add another swim controller or move the safe line. The existing Z 524–824 reef stays the same size.

The 19 new source meshes are in Models/CoralReef. Lineup.jpg is an offline render of the actual GLBs. The generator is optional. Run build.py only in a clean background Blender 4.3 session, since it resets that session. render.py uses DejaVu Sans Bold on Linux. Studio imports and live camera angles still need checking.

| Egg | Hatch | Rarity | Existing chance per slot |
|---|---|---|---|
| SunstripeEgg | SunnyPuff | Common | 40% |
| AnemoneEgg | Clownfish | Common | 25% |
| CoralEgg | Butterflyfish | Uncommon | 15% |
| ShellEgg | SeaTurtle | Rare | 10% |
| StingEgg | Stingray | Epic | 6% |
| CrownEgg | RoyalPuffer | Legendary | 3% |
| PrismEgg | CrystalPuffer | Mythical | 1% |

All three nests share the existing CoralReef spawn table. King Puffer retains five slots. Each additional guardian has three. This raises concurrent wild slots from five to eleven and makes rare eggs more available. Check the effect on the economy before release. Keep size and mutation probabilities, cooldowns, chance per slot, capacity, movement, reward timing and income unchanged. Do not invent additional species.

## Install in Edit mode

1. Read PROGRESS.md, src/INSTALL.md, CLAUDE.md and ART_DIRECTION.md. Confirm the existing scripts match 08B. Record the current place version, account, original nest location, floor heights and a baseline frame-time capture. Check local file access for Models/CoralReef. Use only authorized asset uploads under the correct experience owner. If authorization is missing, ask once for the specific import batch and continue independent code and map checks. Never guess an asset ID.
2. Import the GLBs individually. Stage them under ServerStorage.Reef09Imports with direct child names equal to file stems. Import each egg, pet, FanCoral, RibbonKelp, SunDart, EmberShelf and MoonShelf as one textured MeshPart, optionally wrapped in a Model with that name. Keep Y up and confirm the pets and dart face Roblox local -Z in game. If the imported nose faces the wrong direction, correct mesh orientation in the import or source before staging. A model PivotTo can override a mere world rotation. Verify the textured face is visible. Use a convex collision hull for each egg so the 08B grip raycasts sample the shell. Keep the existing SunstripeEgg, SunnyPuff and KingPuffer unchanged.
3. Keep EmberLion and MoonManta separate. Each contains Body, WingL, WingR, Tail, Eyes, Lids and Bite. Preserve seven distinct MeshParts and their relative positions. Keep the mesh centres, embedded textures, original proportions and names. Inspect palette texture IDs. Do not combine the guardian parts.
4. Sync the six Luau sources under src to their matching services. ReplicatedStorage.SeaEgg gets EggConfig, CreatureConfig and new ModuleScript ReefGuardianPose. ServerScriptService.SeaEgg gets EggService. StarterPlayerScripts gets GuardianVisual and the new ReefGarden LocalScript. Keep one copy of each. No new remotes. The current KingPufferPose and GuardianBrain stay installed.
5. Review tools/InstallReef09.luau and run it once from Studio in Edit mode. It stages changes before parenting them. It will stop on a missing asset, a duplicate name or a failed floor check. Correct the source of the issue first. It expects the original tagged GuardianAnchor in Workspace.SeaEggCoralReef and checks both the reef and SeaEggSanctuary for ground. Confirm the ray hits real sand, not a decorative top, and adjust the floor filter if needed. Do not bypass checks or clear unrelated content. Preserve the pre-task place in case rollback is needed.
6. The installer measures the side of King Puffer and suggests two clearings on the opposite bank at Z 660 and 787. Survey them in Studio and move the proposed coordinates before installation if needed. Retain at least 44 studs of clear centre lane, two usable ways out per nest and good guardian clearance. Test all six sockets against the largest eggs. Keep garden shelves embedded slightly in the sand. Adjust the banks if they hide prompts, cover eggs or make the player swim through a rock. The local garden uses noncolliding decorative meshes, moving kelp and fan coral, small schools and soft light shafts. Retain the existing caustics, water surface, fog, lighting and biome transitions.
7. After a successful install, ReplicatedStorage.SeaEgg.CoralReef09Ready is a boolean attribute set to true. Start a new Play session after setting it. Confirm the two configuration tables agree and Rolls.spawns returns seven choices. Stop and inspect the saved Edit state. Do not leave forced-roll attributes or test harnesses behind.

## Playtest and return evidence

- Show every pair in motion. Use Studio-only SeaEggForceEgg, SeaEggForceMutation and SeaEggForceSize for deterministic checks. Compare all seven identities, especially new mesh pivots, shell cuts, grips, scales, facing and eyes under each mutation. Check Common and full Abyssal hatch timing. Clear the attributes and retest ordinary server rolls.
- Record each guardian sleeping, waking, chasing, lunging, catching and returning. Verify the actual body stays close to the visual rig. Check never seeing open and closed eyes together. Test stealing, return, safe-line ownership, respawn and early placement. Two players should be able to steal from different nests simultaneously. Race two players on the same nest as well.
- Check Studio Output, phone emulation, low graphics, Reduced motion, delayed replication and streaming out and back. Compare frame time, triangles and draw calls against 08B on the same camera path. Reduce decorative counts before changing gameplay. Save new recordings, screenshots including an overhead map, real asset IDs, edited source and install notes. Update PROGRESS.md with passed, failed and pending cases. Return commit and capture links. Leave Task 10 untouched.
