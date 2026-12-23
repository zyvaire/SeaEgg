# Tidecrown • SeaEgg art review

![Model from Blender](Review.jpg)

This is a single mythical showcase prototype. Keep it separate from the playable roster. No prior creature kit is needed.

## Studio review

1. Use an isolated dev scene. Import Tidecrown.glb as one skinned mesh with its rig, animation and texture. This file faces local -X with Y up. If the importer preserves these axes, a -90 degree yaw on a wrapper aligns it with -Z. Check which way the nose points before applying any rotation.
2. Preserve flat face normals. The embedded palette is also included as Tidecrown.png. Keep the UVs. Confirm white fangs, turquoise whiskers, navy flanks, gold antlers and the forked tail. Do not auto-rig or run the previous rigid fish animation script.
3. Inspect Skull, Jaw, Spine01 through Spine15, ClawL and ClawR. Play Tidecrown_Swim as a repeating four-second cycle with an AnimationController and Animator on the preview rig if needed. Source keys are at frames 1 through 97 at 24 fps with identical endpoints. Use 1 through 96 for rendering. If the clip is missing, import animation separately from the supplied file in the animation editor. Report any import issue before changing art. Never invent an animation ID.
4. Keep the root anchored in the preview. Disable collisions, touch and queries. Test approximately 32 and 64 studs nose to tail next to an avatar. Capture a front three-quarter shot, broadside and a video of two cycles. Check low graphics, transparent sorting if adding effects later, tail clearance, and any mesh or animation warnings. Return evidence before game integration. No changes to slots, save data, economy, eggs, gameplay or published places.

## Source

Tidecrown.blend is editable. In Blender 4.3.2 press Space to play. The armature is hidden for viewing. Use Alt-H in Object mode and enable overlays to edit the bones. Render setup is in show.py. Use a scratch copy for scripts. tide.py regenerates and overwrites the blend, GLB and palette. verify.py reimports the GLB and checks skinning, connected geometry and loop closure. show.py expects the supplied Models/Tidecrown folder layout, with a writable output directory one level above the kit root.

One mesh, 11,516 triangles, 19 bones, one material. The jaw, claws and spine are animated. Fins, whiskers and antlers follow their parent sections. No particles, attack clip or Roblox scripts are baked into this asset.
