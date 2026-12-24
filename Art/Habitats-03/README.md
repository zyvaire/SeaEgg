# SeaEgg · Habitats 03 · Studio implementation brief

This branch starts at PR 27, 086d0a7, development place 219. Copy just Art/Habitats-03 into the active development checkout. Keep local edits, work alone and stay in development. Do not merge or publish. Keep a new rollback point before changing Studio. Use mock save data.

## Visual targets

These are Blender environment studies. They isolate the scenery for art review. The live map has different dimensions. Keep the actual eight usable plots, interface, swimming, guardian routes, triggers and game cameras. Compare against the original approved pictures in Captures/12e-visual-overhaul/compare as well as these studies.

![Home](Previews/Home.jpg)

Home needs a stepped skyline behind the entire playable area. The current 12E wide shot frames a distant tree about a tenth of the image height. At the matching Veilwing view aim for roughly a third, to the right of the shell gate. Frame it with pink satellite trees at varied heights. Keep the heart and both main branches against open water. If viewing from the far plots makes that physically impossible at the current water ceiling, place a nearer visual landmark on a side ledge beyond the plot boundary. Check all plots. Do not use a forced zoom to fake the change. Keep sand in the centre usable. Add coral, grass and shells against the outside of fences.

![Return](Previews/Return.jpg)

While carrying, the sanctuary opening must read through the crest of the arch. Keep a clean path beyond the gate. Alternate tall sponges, kelp and low table corals on each side of the sand. Avoid evenly spaced rows. Preserve the 83 stud arch and the largest egg clearance. Test the actual carry camera in both directions.

![Ember](Previews/Ember.jpg)

From the steal prompt, fill most of the background on the left with warm basalt. Keep a cooler window on the right. Rotate the two wall sections to frame the existing guardian, preserve the egg positions, put one vent on either side and attach a small local stream of rising amber bubbles to each vent mouth. Use low-intensity warm light within the nest only. Keep the outer glow orange with a yellow core. Keep the guardian and eggs the brightest subjects.

## Implementation order

1. Unzip Studio.zip into staging. Import Habitats03.glb once using the PR 27 import path. It holds 30 named meshes for 25 templates. Preserve names, white tint and embedded palette. FBX.zip is the fallback with per-model files. No need to import both. Store the raw import outside Workspace. Do not run the earlier Tool.install on this pack as that replaces the previous library.
2. Put Stage03.luau into a Studio ModuleScript. In Edit mode call require(module).build(importRoot) with the raw model. It creates a separate SeaEggHabitats03Preview with horizon, route, guardian and detail groups. It validates the mesh names and reuses PR 27 axis conversion. Calling require(module).clear() removes only this preview. The staging layer deliberately leaves existing objects alone. It creates no gameplay collision. It is a first placement pass, not a final build. Resettle each base at the actual floor, check for hovering, rotate faces toward gameplay and remove redundant dressing from the final generator. Avoid leaving two sets permanently stacked.
3. Update the existing world builder with the selected placements. Replace the old small background FireRocks only where the walls cover them. Keep the existing guardian navigation boxes until collision and route tests pass. The new wall fronts should sit behind existing barriers. Keep nest discs, movement space, egg pickups and camera lanes clear. Replace old moon crystals with Moon1–3 and old gold placeholders with Crown1–2. Preserve any tags and references used by current effects.
4. These functional replacements must be aligned to the actual game objects separately. Swap only the visible shell gate mesh with ShellGate. Its opening is about 5.5 model units wide. Match the existing opening, place the feet on the floor and retain the trigger. Replace station cosmetics with Station and open Clam, keeping prompts and attachments. Rail spans 3 model units, Post is about 1.65 tall. Align to the live fence endpoints. Instance the meshes. Keep signs, entrance gaps, collision, ownership and placement rules intact. Use the existing low-cost fence for distant plots.
5. ArchLite is an alternative to the Garden child of Arch1. It uses Arch1's original pivot, not the centre of the garden mesh. Use Bounds.json for the offset. At distance or on low graphics hide the original garden and use this one instead, leaving Stone and Fronds untouched. Do not draw both together. Test a swap around 115 studs with hysteresis. The garden drops from 17,492 to 2,536 triangles. This saving only applies to the child, not the whole world.
6. Check Lighting.patch against the active tree with git apply --check first. It adjusts existing caustic opacity, water colour, ambient fill and Ember tint. Integrate Sunshafts.client.luau once under StarterPlayerScripts. Inspect on low, medium and high settings. Watch for visible flat bands, excessive bloom and clipping. Compare the same camera before and after. No gameplay changes.
7. Budget the scene. Replace distant detailed cliffs with skyline pieces instead of drawing both at all distances. Profile spawn, gate, Ember and simultaneous hatches. Compare against version 219 at the same camera, quality and viewport. Report triangle counts, memory, CPU and GPU. Do not describe an emulator as physical phone testing.

## Evidence before review

Return side by side captures including the original target, 219 baseline and current Studio frame. Match camera position, vertical field of view, creature size, player position and viewport. Include raw normal play pictures for home with Veilwing, carrying toward sanctuary, Ember stealing, Moon and King Puffer. Show a continuous swim home with the largest carried egg. Run route, plot, guardian catch and escape, two client hatch and mobile UI regressions. Report unresolved differences. Do not approve your own art pass.

## Reproduce and verify

![Guardian pieces](Previews/Guardians.jpg)
![Sanctuary pieces](Previews/Sanctuary.jpg)

Habitats03.blend is an editable display grid. Use build.py in a clean copy with Blender 4.3.2 to recreate source, FBXs, catalogue and studio renders. Run verify.py after extraction or generation. Run pack.py to create the GLB and Bounds.json. Stage03 embeds those bounds. Refresh them when geometry changes. Run scenes.py with -- Home, -- Return or -- Ember using both previous collection folders alongside this one.

The Blender re-import checks cover all 25 FBXs. The GLB node names, dimensions, UV presence and triangle counts were checked separately. The staging script has a Lua syntax and mocked placement smoke test only. Roblox import, visuals, collisions, lighting, runtime performance and playtests require Studio.
