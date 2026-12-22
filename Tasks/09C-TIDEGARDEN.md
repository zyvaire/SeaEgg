# SeaEgg · Task 09C · Tidegarden

Swarm the whole pass. Work from task/09c-tidegarden (based on 09B at 2e71780). Read PROGRESS.md, src/INSTALL.md and the local project rules. Compare the actual dev place with the version 84 baseline. Preserve newer work. Work on task/09c-tidegarden-studio. Keep version 84 recoverable and version 78 untouched. No merge, live publishing or Task 10. Never run the terrain wipe or rebuild the map for this task.

## Team

One lead owns Studio, MCP, asset uploads, integration and saves. Run specialists concurrently in separate worktrees or with disjoint file ownership. No simultaneous writes to the place. Have each return concrete changes or annotated findings. If teams are unavailable, run the same passes sequentially and say so.

1. Import specialist owns tools/InstallTidegarden.luau and the asset inventory. Check scale, UVs, textures, orientation and tail seams.
2. Wildlife animator owns ReefLife and the cosmetic paths. Review swimming arcs, banking, tail stroke, sight distances and culling in motion.
3. Environment artist owns ReefGarden and a new reversible, repeatable landmark placement tool. Review all three guardian approaches.
4. Performance specialist owns profiling and a measured mobile optimization proposal. Route changes through the relevant file owner.
5. Independent reviewer owns the shot list, gameplay checks and defects. Compare first and second passes at phone size before signing off.

## Import contract

- Models/Tidegarden/Lineup.jpg is an offline render with each asset fitted separately. manifest.json has actual XYZ bounds in studs and counts. Optional rebuild with Python, NumPy and Pillow via forge.py. Run check.py to inspect GLBs. Use Blender in background with -P board.py for the sheet (DejaVu fonts on Linux).
- Use the verified owner of SeaEggDev and authorized asset import route only. Reuse matching IDs. Import ten GLBs with embedded base color, Y up, forward -Z, no axis baking that breaks relative rotations. Retain Body and Tail separately on BlueWhale and ReefShark. Store each under ServerStorage.TidegardenImports with the exact case-sensitive file stem. Validate IDs, moderation and load in a fresh session. Compare with Lineup. Never substitute a primitive or report an unverified upload.
- Run tools/InstallTidegarden.luau in Edit after inspecting it. It builds ReplicatedStorage.SeaEgg.Tidegarden only when complete. Verify ten templates, twelve MeshParts and dimensions against the manifest. Confirm Body local axes match world axes at rest. Stock 09B ReefLifeKit.ReefFish and Reef09Garden remain required for fallback. Update the two existing LocalScripts from src/StarterPlayerScripts in place. Avoid duplicate listeners.
- The importer may recenter meshes. Kit pivots are box centers. Place stationary scenery half its scaled height above the ground minus a small burial offset. Review tail hinge values against the actual import at both stroke extremes. Watch for reversed normals, gapped joints, detached fins or textures that turn white. Fix before saving.
- Keep a repeatable ID-to-template reconstruction record and archive staging copies outside the dev place after validation. Document all Studio-only changes. To revert, restore both 09B scripts, remove only 09C additions, restore replaced props or use the saved baseline in an isolated copy.

## Art direction from the swim camera

The eye should find the egg, then its guardian, then the reef behind them. Keep a quiet sand channel 44 studs wide. Preserve the long sightline home, open water above the route and existing colour transitions. No new bloom, lights, particles or floating labels to disguise geometry. Evaluate at normal FOV from far, pickup distance and on the escape turn.

- King Puffer sits against one branching GoldenCrown. Offset it to the outer side so a gap between branches frames the guardian. Keep tips below the guardian nameplate from the main approach.
- Moon Manta gets one pale MoonCrystal cluster in the back third of the basin, angled away from the glide path. Separate the silhouette from white eggs. Keep the cool ribbons.
- Ember gets dark EmberShelf with warm rims and alternating EmberKelp and red fans. Inspect for leftover purple shelves outside the local garden. Keep the warmest highlights near the eggs.
- Replace the largest visible disc corals with TableCoral. Try two or three carefully rotated clusters, varied in scale. Remove the replaced discs. Keep small accents sparse. Do not touch anything used for collision or guardian navigation.
- One BlueWhale left in the haze and one ReefShark right. Both should break the skyline occasionally. Small fish should form schools with clear gaps. Check ReefTang, SunAngel and FlashDart in motion. Tune distance cutoffs if fish pop in or freeze. Test Reduce Motion, including switching it during play.
- GoldenCrown, MoonCrystal and TableCoral are supplied for manual art direction in Studio. The two scripts use the other seven. Place the three remaining types with a scoped tool that can run twice without duplicates. Make all scenery cosmetic, anchored, non-colliding, non-touching and non-queryable.

## Acceptance

Capture the same ten 09B cameras before and after, same settings, warm-up and route. Report average and peak triangles, draws, GPU time and frame time including slow frames. Baseline desktop averages were 424k triangles, 663 draws and 3.07 ms GPU. Low averaged 372k triangles. Aim to reduce low by 15% without degrading the focal areas. Measure terrain separately before deciding how to proceed. Avoid any destructive terrain edit. Report actual numbers even if the target is missed. Emulator results do not establish real phone performance.

Run Studio script analysis and a fresh Play. Confirm 11 eggs and 3 guardians. Steal from each, carry home, place on the floor and hatch instantly. Verify chase, escape, rewards and hatch effects. Test two clients, respawn, quality switching, repeated bank entry, Reduce Motion, touch, gamepad, audio by ear and a physical phone where available. Separate pass, fail and untested. Check for leaks and output errors. Compare screenshots at phone size, fix the top three visible problems and repeat affected tests.

Deliver the saved dev version, commit, asset mapping, reproducible setup, before/after pairs and a continuous swim-to-hatch recording. Update PROGRESS.md. Open a review PR against task/09c-tidegarden if available. Keep 09B intact. State exactly what still needs a human or a device.
