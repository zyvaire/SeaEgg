# SeaEgg • Task 11D • Reef Seven

Use one agent. Import only the supplied art from Models/ReefSeven. No replacement meshes, generation, recolouring of base textures or joining parts. Work on a fresh integration branch from the latest compatible dev work. Bring over only this kit and brief. Keep any later save work, Lunara and existing Studio edits intact. Record the dev place ID, owner and rollback version first. Never merge or publish as part of this task.

![Blender lineup](../Models/ReefSeven/Lineup.jpg)

## Staging

1. Start with Stingray. Its two tail joints will expose a bad import fastest. Use the GLB in a private staging folder in Edit mode. Preserve node names and separate anchored MeshParts. No physics, collisions, touch, query, welds or extra animators. Body is PrimaryPart. Check orientation with the eyes facing local -Z, Y up, Body axes aligned to model space. Verify the importer kept flat facets, palette UVs and the light dots in both eyes. Use the included species PNG as the base texture if needed. Preserve existing mutation skin handling and avoid stacking a second SurfaceAppearance. Check all mutations.
2. Authoring units are studs. Canonical template GetScale() must be 1 before ItemModels scales it. Use rig.json to verify center offsets. For an axis-aligned, centered import the child center relative to Body equals child.box minus Body.box. Coordinates are already in Roblox axes. If importer bakes an extra scale or rotation, correct the import settings before continuing. Keep node names exactly as exported even if the side labels seem reversed. The labels identify specific meshes. Check side-by-side against the Blender still. No guessing asset IDs.
3. Stage all seven only after the ray works. Maintain the original names under ReplicatedStorage.SeaEgg.Models.Creatures and keep a reversible backup outside the active folder. Gate the new templates behind a dev toggle until checks pass. Existing configs own species IDs, tier, size, radius, hover, odds, eggs, saves and income. Leave all unchanged. No changes to active guardians.
4. Copy ReefSevenPose.luau into a client-accessible ModuleScript. Bind only opted-in models, once after final ScaleTo and before any pose. In CreatureView keep the existing body movement. Right after the model PivotTo in swim, call Pose.step with elapsed seconds plus a stable individual offset. Use the existing distance throttle. Release state with the model. Rebind only from a fresh neutral template when changing scale. No per-animal connections.

~~~lua
local joints = Pose.bind(model, speciesId) -- store on this creature
-- inside the existing update after moving this creature
Pose.step(joints, now + phaseSeconds, calm)
~~~

The GLBs are neutral by design. Each Blender file has an editable four-second action cycle at 24 fps. Pose supplies the joint motion, while CreatureView supplies body travel and bob. Avoid double bobbing. Blender 4.3.2 was used. build.py overwrites generated assets, so keep it for archival use only. inspect7.py reimports each GLB. A PIECES result with multiple counts indicates disconnected geometry. pose.py emits the Lua module from rig.json. reel.py is an optional Linux preview renderer using DejaVu Sans Bold and a three-level output path.

## Art direction for a separate effects pass

| Species | Motion and focus | Suggested effect |
|---|---|---|
| SunnyPuff | Rapid paddles, sunburst spines | One warm glint moving along the sun tips |
| Clownfish | Quick tail flick, orange fan | Two tiny bubbles on the fastest kick |
| Butterflyfish | Folding wings, blue eyespots | Cyan dust from the outer tips as wings open |
| SeaTurtle | Slow flippers, nodding head | A drifting green spore from the coral garden |
| Stingray | Banking fins and delayed whip | A cyan pulse down the zigzag tail |
| RoyalPuffer | Measured strokes, trailing cape | One gold arc travelling between crown jewels |
| CrystalPuffer | Sweeping fins, crystal fan | A refracted violet ribbon behind the crystals |

These are future cues. Keep the first review clear of new particles. Existing mutations should stay readable.

## Evidence before sign-off

- Capture all seven swimming at player height with one avatar for scale. Include a rear view and side view of the articulated ray. Test an isolated oversized showcase clone with the existing display system if available. Do not persist that override. The lineup image scales each creature individually.
- Test each species in Normal and the largest supported size at plot edges. Check animated extremities, spacing, nameplates and floor clearance. Inspect mutation colours, hatching, carry, placement, income, rejoin and cleanup. Test two clients and reduced motion. Do not touch live player data.
- Compare frame time, triangles and draw calls before and after at the same camera with a full plot. Label emulation honestly. Report any actual device tests separately. If something fails, keep the old set enabled and report the exact import or playback failure. Save dev work separately, document rollback and share captures and branch for review.
