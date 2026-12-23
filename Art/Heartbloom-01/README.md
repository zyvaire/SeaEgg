# SeaEgg · Heartbloom Reef 01 · Revision 2

![Blender front](Previews/Heartbloom.jpg)
![Four standalone models](Previews/Garden.jpg)
![Side detail](Previews/Side.jpg)
![Rear detail](Previews/Reverse.jpg)

## Studio handoff

This revision supersedes b98b37f. If the old models are already in Studio, replace their mesh and palette references in place and preserve placements. Use the existing development checkout. Keep all local changes. Fetch origin art/heartbloom-01 and bring in only Art/Heartbloom-01 from that branch into the active development branch. Check for conflicting local files first. The art branch starts from main and does not contain the latest gameplay work. Do not switch the game to this branch, merge or publish.

1. Import Exports/Heartbloom.fbx as a single model with five separate anchored meshes and shared origin. Preserve relative transforms. Use the embedded palette with white tint. If missing, apply Exports/Palette.png as the colour texture to each mesh. Preserve the authored UVs. The Blender front faces negative Y with Z up.
2. Start at 80 studs total height, uniform scale. Place once on the outer sanctuary ledge, upper right of the Veilwing swimming shot, golden heart facing plots. Leave the scallop gate visible. Sink the lowest rocks just into terrain. Keep the entire footprint outside fences, swimming lanes and placement zones.
3. Reef, Braid and Canopy stay matte. Give Heart a restrained amber light centred on the actual shell, preserving the gold fan. Pendants should read as mint highlights. Keep bloom local in effect and avoid changing global lighting for this asset. This is static geometry with no baked animation or live glow.
4. Garden preview order from left to right is PlateCoral, Staghorn, TubeSponge and Kelp. Import their FBXs individually. Start at widths of 4–7 studs for shelves and heights of 3–5, 2–4 and 4–8 studs respectively for the other three. Group shelves along arch edges, pink staghorn near basalt, tubes beside the return route and kelp behind rocks. Seat roots into terrain. Vary yaw and uniform scale. Use existing shared ambient movement for nearby kelp only if appropriate.
5. Keep dressing nonblocking. Reuse mesh and texture IDs. Inspect clipping, colour and draw cost on the normal gameplay camera and mobile settings. Verify walking or swimming routes, floor placement and prompts. Compare against Captures/12b1-veilwing shots 03, 04 and 17. Return screenshots, asset IDs, frame times and import warnings before any release.

## Source and checks

Open Heartbloom.blend in Blender 4.3.2. The camera frames the landmark. Standalone meshes are arranged to its right. Use material preview or rendered shading. The palette is packed.

Run from this directory in a clean copy. Rebuilding overwrites the blend, exports, counts and previews.

    blender -b --factory-startup --python-exit-code 1 -P build.py
    blender -b --factory-startup --python-exit-code 1 -P verify.py

Triangles.json lists per-mesh counts. Blender FBX re-import verified topology counts, UV presence and palette loading. Studio import, device performance, animation and lighting remain to be checked. The renders show Blender geometry, not Studio captures.
