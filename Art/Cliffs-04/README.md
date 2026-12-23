# SeaEgg • Collection 04A • Reef cliffs

![Three Blender meshes under identical lighting with each of the three palettes](Cliffs.jpg)

Blender 4.3 comparison, using the original Habitats 03 meshes. Check in Studio under the darker version 241 lighting before accepting the colours. Only rock slots 41, 42, 43, 45, 46, 50 and 51 change. The other 57 squares including blossom and coral are identical. See [colours in sRGB hex](colors.txt).

## Claude Code • Task 12H • Development only

1. Start from the current 12G checkout with local work preserved. Bring in just Art/Cliffs-04. Save a development rollback point and capture Home, Heartbloom, route and swim home with fixed camera transforms, FOV and quality. Keep version 241 lighting and gameplay unchanged.
2. Once the owner approves Roblox uploads, upload the three Palette-*.png textures once under the experience owner, verify access and record actual IDs. Never replace the shared Habitats03 palette. Try each texture on a copy of Bluff1 first. Verify that vegetation remains pink and caps stay warm under the runtime lighting.
3. In tools/BuildReefArt.luau apply the verified texture IDs only to Bluff1, Bluff2 and Bluff3 rock MeshParts at construction, including rebuilt copies. Keep original IDs available for rollback. Use a stable order along each cliff run. Start with Slate, Terracotta, Slate, Purple, Terracotta, Slate, Purple. Offset adjacent rows and resolve repeated neighbours at joins. Prefer slate immediately behind Heartbloom, terracotta along sunlit approach bends, purple in receding tiers. Aim for roughly 45/30/25 percent. Keep the original texture if an ID fails. Check the actual copy count against the expected 58. Leave older Cliff1–8 alone pending UV verification.
4. Keep all transforms, sizes, mesh IDs, pivots, collision and streaming settings. No light changes to compensate for textures. If tops wash out, capture a close-up for a palette revision.
5. Verify a second rebuild gives identical assignments. Compare same-camera Play mode images to 241 and Docs/ArtDirection/References/2-home-reef.jpg. Include low and high graphics, draw calls, frame times and memory in comparable fresh sessions. Investigate the unread multiplayer errors from 12G in a repeat test. Report any outstanding errors. Commit evidence and implementation on a separate development branch. Do not merge or publish.

## Rebuild the art

From this folder run `bash generate.sh` with ImageMagick 6 installed. Optionally pass the original Palette.png path. For the comparison run `blender -b -t 8 -P preview.py -- /absolute/path/to/Habitats03.blend`, then `bash board.sh` on Linux with DejaVu Sans Bold. Only the three 256×256 palette PNGs go into Roblox.
