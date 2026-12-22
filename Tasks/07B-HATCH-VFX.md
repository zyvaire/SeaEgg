# 07B | Instant floor hatches — effects pass

Base commit 406a85b on task/07-creature-collection. Work on task/07-hatch-vfx or a child branch with these files. This patch targets Task 07, not the old clam scripts on main. Compare against any local changes before syncing Studio. Preserve all unrelated work.

## What to install

- Inspect the correct SeaEggDev place in Edit mode. In StarterPlayerScripts.Collection add the ModuleScript HatchSpectacle and update the existing ModuleScript HatchView from this branch. Install both together. Leave the existing Collection event subscription and server scripts alone. Do not create another listener.
- Native Roblox beams and attachments draw the arcs. No new texture upload, camera control, post-processing change or server action is required. Exact shaders, sounds and intensity must be checked in Studio.
- Optional audio in Models/HatchFX/AbyssalBloom.wav is an original synthesized cue. Use only if the owner approves the Roblox audio upload and it is available to this experience. Insert a non-looping Sound named AbyssalBloom under HatchView, set the real SoundId and start at volume 0.45. The script preloads the template. Without a loaded Sound the existing EggEffects notes play. Do not invent IDs.
- Art/18-Abyssal-Hatch.png is an artistic target. Models/HatchFX/AbyssalHatch.mp4 is an offline timing preview, then a half-speed replay. It uses the project's GLB meshes and sampled VFX geometry in Blender with approximate fragment motion, palette, staging and glow. It is not a Studio capture. AbyssalFrame.png is a still from that preview.

## Timing and limits

The egg settles directly on the sand. Charge inward over the existing 0.28 s shake and 0.24 s crack. At 0.52 s the pressure rings spread, shards part and the guardian's baby appears. At 0.90 s the existing server reveal and equip still happen. The remaining cosmetics fade independently. No waits for a camera, extra click or timer. No changes to probabilities, income, species, inventory or placement.

The higher of mutation and rarity drives intensity. Abyssal gets the eclipse. Rainbow cycles through a spectrum of radial colour around the ring. The mobile/observer version has fewer elements. Faraway bystanders retain the ordinary hatch without spectacle. Reduced motion uses a quiet outline. Set the local player attribute SeaEggHatchFX to Reduced or Off for testing, clear it to restore defaults. Off disables the extra spectacle only. Avoid stacking duplicate bubbles and the old filled disc. The ordinary preview and hotbar still identify the pet. The floating duplicate hatch stats were removed for mobile legibility.

## QA before approval

1. Compare a Normal and an Abyssal at identical framing. Force mutations only with the existing Studio switches. Try all six mutations, normal and Titanic sizes, and hatching at a fence and at the back corner. Check the fish stays visible through the brightest frame. Tune ring sizes and depth from real cameras.
2. Test mobile landscape and desktop. Ensure placement controls and the preview no longer cover a second hatch label. Verify reduced motion, FX Off, rapid placement, multiple hatches, inventory full, reset mid-reveal and two nearby players. No duplicate reward or leftover local model. Ensure triggers still work with no sound uploaded.
3. Check mobile frame time on a real device where possible. Profile simultaneous effects, record Studio Output and instance count after cleanup. Reuse objects or lower ray count if measurements justify it. Do not make camera shake or scene-wide flashes mandatory.
4. Record real Studio video at normal speed, plus a phone screenshot, real device vs emulation, and measured frame times. Store under Captures/07-hatch-vfx. Log changes and pending checks in PROGRESS.md. Clear test overrides and leave in Edit mode. Do not auto-merge, publish, add a new biome or change the economy.
