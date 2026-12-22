# Reef kit 01

These are static prototypes with embedded palette textures. The Blender file is a staged preview with lights and a ground plane. Use the four individual GLBs for Studio. No rig, scripts or animations are included. ReefSwatches.png is a fallback copy of the embedded texture.

| Asset | Triangles | Initial target size in Studio |
|---|---:|---|
| SunnyPuff | 4456 | 4 studs wide for the pet |
| SunstripeEgg | 960 | 3 studs high |
| ReefFence | 376 | 8 studs post centre to post centre |
| UpgradePad | 216 | 5 studs diameter |

In Studio use the 3D Importer to preview one GLB at a time. Check material, facing and bounds. Adjust size uniformly. The fence post spacing in source units is 7.2, total width 8.256. For 8-stud spacing use a total width of 9.173 studs. When repeating, overlap shared posts deliberately or use one end post per module in Blender to avoid doubled faces. Use a separate simple hitbox for the upgrade pad. Keep decorative geometry non-colliding. Place imported prototypes in a named asset folder. Record final Studio names and IDs. Do not hardcode guessed IDs.

Tested by reimporting GLBs into Blender 4.3.2. Roblox import, scale and materials still need a Studio check.
