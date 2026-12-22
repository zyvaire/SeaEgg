# 07C | Abyssal Collapse

Use task/07-abyssal-collapse, built on 07B and Task 07. This replaces the full Abyssal timing and sound in 07B. The older video in Models/HatchFX shows the previous effect.

## Install in SeaEggDev

1. Check the correct place and account. Compare local edits before syncing. Install both Collection ModuleScripts from src/StarterPlayerScripts/Collection together, HatchView and HatchSpectacle. Preserve existing event wiring. Leave server rewards, probabilities, equip, movement, camera and saves alone.
2. With owner approval for an audio upload, use Models/HatchFX/AbyssalCollapse.wav. Grant this experience access and add a Sound named AbyssalCollapse under HatchView. Use its real approved SoundId, Volume 0.45, Looped false. Keep AbyssalBloom for the short version. Existing EggEffects are the fallback if a cue is missing or loading.
3. Run a local Studio test using a temporary client-only call to the existing initialized HatchView.play with a valid Sunstripe egg and Abyssal SunnyPuff payload from the project. Never change live odds. Remove the harness afterwards.

## What to see

The floor egg shakes and opens by 0.52 s. Shards spiral around a black core. The luminous disk tilts, thin cracks spread across the seabed and streaks fall inward. At 1.96 s the disk starts collapsing. Leave a breath of quiet before the 2.45 s hit. The pet shoots out through expanding pressure rings and settles in front of a dark halo. By about 4.18 s it flies to the owner. No forced camera. The existing 0.9 s reward can appear before the big reveal. If a new pet is placed right there during the buildup the local preview can end early.

## Acceptance

Record a close side view and a normal swimming view. Check face readability, floor height, audio sync and any Output errors. Verify the fast reveal for normal hatches, Reduced and Off. Check touch, two nearby players, rapid repeated hatches, early placement, large sizes and cleanup after seven seconds. Check client frame times under load. Reduce outer bands and rays first if needed. Confirm one reward per real hatch. Report what was actually tested, with footage and any remaining issues. Do not publish or merge.
