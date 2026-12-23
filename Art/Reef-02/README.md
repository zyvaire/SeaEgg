# SeaEgg · Reef Architecture 02

![Swim home layout study](Previews/Route.jpg)

Blender layout study with Heartbloom V2. The water, sand shader, particles and lights are for the preview. No gameplay or place changes are included.

![Arch](Previews/Arch.jpg)
![Other modules](Previews/Modules.jpg)

## Handoff to Claude

Fetch origin art/reef-architecture-02. Stay on the active gameplay branch. Check for local edits first and bring in only Art/Reef-02. The sibling Art/Heartbloom-01 folder on this branch is revision dcab391. If the active branch already has those assets, preserve local work and check versions before replacing anything. Do not merge this art branch or publish.

Extract FBX.zip into a clean staging folder. Exports contains 42 FBXs plus Palette.png. Import each model once and reuse its IDs. Keep the named children together with their original relative transforms. Use a white tint with the embedded palette. If a texture fails to resolve, assign this collection's Palette.png to its colour channel. Do not substitute the first collection's palette.

| Files | Count | Triangles per complete asset | First placement |
|---|---:|---:|---|
| Arch1–3 | 3 | 21,332–21,488 | Main route, wide passage, narrow side pass |
| Cliff1–8 | 8 | 2,274–3,318 | Starter boundary beyond the plots |
| Sand1–6 | 6 | 2,070–3,098 | Transition from sand to blue cliff |
| Rock01–12 | 12 | 36–60 | Foreground edges and transitions |
| Island1–3 | 3 | 4,670–7,218 | Upper water away from swim lanes |
| Vine1–5 | 5 | 184–712 | Undersides of ledges |
| Ember1–5 | 5 | 1,448 | Ember Lion nest perimeter |

### Placement and performance

- Start with one Arch1 framing the swim home. Use the first image as the composition guide. Preserve the existing sanctuary marker and shell gate. From carrying height the gold heart should be visible clear of the central vine. Leave the sandy corridor open.
- Start at 64 studs overall arch width and scale the whole model uniformly to fit the existing route. Use cliffs at 24–40 studs wide, sand at 10–18, rocks at 1–6, islands at 15–24, vines at 3–8 studs long, basalt at 8–14 wide. These are initial art settings. Test with the largest carried egg.
- Arch meshes are separated into Stone, Garden and Fronds. Avoid merging them. Garden is the expensive part. Omit it on distant arches first and retain the stone silhouette. Use a single hero arch close to the camera. Never fill the opening with a box collider.
- Island pivots mark the shelf surface, vine pivots mark the attachment height. The other origins lie at base height. Seat rock edges slightly below the seabed. Blender is Z up and the hero front faces negative Y.
- Keep Fronds fixed at the attachment point if adding subtle client movement. Lava is separate for a restrained amber glow. FBX does not guarantee Blender emission will transfer. Verify in Studio. Keep basalt matte.
- Anchor scenery, disable incidental collisions, touch and queries on decorative pieces, and use simple separate collision where gameplay needs it. Preserve base floor placement, escape routes, guardian logic, mobile prompts, economy and save data.
- Capture matching views for 03, 04 and 17 from Task 12B.1, desktop and mobile. Test egg pickup, return, escape clearance and placement. Report frame cost and actual device or emulator. Keep changes in development for review.

## Files and verification

Catalogue.json maps exact FBX names to dimensions in Blender XYZ, pivot convention and per-mesh triangles. Reference.png is the concept sheet. All images in Previews are Blender renders. The inventory reads left to right in catalogue order with sizes normalised for comparison.

![Full inventory](Previews/Inventory.jpg)

Open Reef02.blend and use material preview. The scene is a display grid with presentation scales. Use the FBXs for native model sizes. Rebuild in a clean copy with Blender 4.3.2. The build rewrites the blend, renders and exports. Run verify after extraction or a rebuild. Route requires the sibling Heartbloom-01 source.

    blender -b --python-exit-code 1 -P build.py
    blender -b --python-exit-code 1 -P verify.py
    blender -b --python-exit-code 1 -P route.py

All 42 FBXs passed isolated Blender re-import with mesh validation, finite coordinates, triangle counts, texture loading, UV presence and dimensional checks. The largest single mesh is 17,492 triangles. Roblox Studio import, visual matching, collisions and mobile performance remain unverified.
