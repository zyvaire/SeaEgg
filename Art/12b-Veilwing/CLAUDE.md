# SeaEgg 12B.1 | Integrate the supplied Veilwing in development

Work as a single Claude Code agent. The Blender work is supplied. Keep the original geometry, rig, colours and animation. Do not generate a substitute model. Inspect the extracted folder and compare the GLBs to Previews/Hero.png and Egg.png before editing.

## Start safely
Check zyvaire/SeaEgg, PROGRESS.md (newest entry first), Docs/EXOTIC-CREATURES.md, place identity, working tree and latest Riftfang PR. The last reviewed baseline was PR 25, task/12a1-riftfang-polish, Studio 184. Preserve newer work and record a recovery checkpoint. Use an isolated task/12b1-veilwing branch from the latest compatible development state. No swarming, publishing, merging, production data, paid uploads or spawn table changes. If an asset requires manual upload, give exact filenames and instructions. Never invent IDs.

## Asset contract
- Exports/Veilwing.glb, 8,712 triangles, 14 bones. Root Spine0, chains Spine1 through Spine5, Head and Jaw, L0 through L2 and R0 through R2. Three materials share one 1024 square colour atlas. Wings and fins use two-sided Veil. Preserve those surfaces when viewed from below. Check colour, alpha, normals and emissive behaviour in Studio. If split into pieces, bind every skinned piece to the same skeleton and verify no detached surfaces.
- Exports/VeilwingEgg.glb, 4,930 triangles. Static mesh with a central star on both sides. Set its PrimaryPart to the main shell. Parent any carry effects to the shell. Check the bottom rests on the floor and horns clear hands.
- Source coordinates are Blender X across, +Y toward nose, Z up. GLB target nose -Z and Y up. Verify importer axes with a real pose at multiple times before applying any correction. Check scale before mapping units to studs.
- Verification.json gives sampled min/max points in Blender axes per clip. Use wingspan for scale. Across all clips allow at least ±9.85 laterally, 6.12 forward, 8.06 behind, 1.32 down and 7.51 up in source units before adding margins for banking, turning, VFX and boundaries. Never rely on a rest-pose box alone.
- IdleSwim 6 s and ForwardSwim 4 s loop. HatchReveal 5 s once. Crossfade to swim. Bank the root gently during turns. Never translate the player via the rig.
- Textures/Veilwing.png is the base colour. Silver, Golden, Diamond, Rainbow and Abyssal PNGs share UVs. Swap the colour map for all three materials consistently, including glow where supported. Keep mutation identity in the normal game pipeline.

## Build
Install under ReplicatedStorage.SeaEgg.Models.Creatures and Eggs using the established project conventions. Wire VeilwingEgg to Veilwing, Mythical, using EggConfig, CreatureConfig and ExoticConfig. Follow the existing exotic ownership, inventory, size, placement, Shell income and save path. Use provisional values consistent with existing Mythicals and list them in the report. Keep it Studio-only through SeaEggForceEgg = "VeilwingEgg" and mock storage. Remove test attributes before saving.

Use HatchStage, HatchExotic and FilmSet. Make a distinctive eight-second reveal. First two seconds, the egg pulses and stars connect across the floor. At two seconds a narrow vertical rift opens behind it and bubbles stream inward. At three seconds start HatchReveal with folded wings and bring the nose through the portal. At the jaw opening hold a front three-quarter view with both wing tips visible. Let the portal collapse into stars behind the tail. By eight seconds hand back control and swim away. Only the owner gets camera changes. Respect Reduced Motion and interruption cleanup. Preserve other cinematics. Add restrained orbiting crystal effects, crown pulses and a trail from the star tip. Use only verified authorised sounds.

## Verify
Run the complete steal, escape, carry, floor hatch, placement, income, pickup and rejoin loop. Test all five sizes at centre and four corners, folded and extended wing clearance, all six appearances, nearby giants, two simultaneous clients, cancellation, death, mobile framing, Reduced Motion and repeated hatch cleanup. Check existing route, layout and data tests. Report simulated devices separately. Capture actual gameplay in Captures/12b1-veilwing/. Update PROGRESS.md with exact files, build version, rollback, metrics, issues and tests actually run. Leave for review. Do not release.
