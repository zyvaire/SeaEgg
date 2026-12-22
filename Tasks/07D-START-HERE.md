# SeaEgg | Task 07D • Complete the hatch system in Studio

Use this handoff from zyvaire/SeaEgg branch `task/07-hatch-handoff`. It includes Task 07 through 07C. Compare existing local work and Studio edits before integrating. Preserve any newer changes. Work on a separate implementation branch and verify the correct SeaEggDev place. No merge or live publish.

## Deliver both stages in order

1. Inspect Tasks/07C-ABYSSAL.md, HatchView, HatchSpectacle, EggConfig, CreatureConfig and MutationConfig. Keep the server and its reward timing intact. An egg placed on the seabed hatches immediately. No incubator, second click, new timer or loss of swimming controls.
2. Follow Stage A below. The new HatchDirector and HatchMoves are in src/StarterPlayerScripts/Collection. Wire them once, test and fix issues. Use Models/HatchFX/SeaEgg-Hatches.mp4 to compare the seven openings and mutation layers. Its six unfinished egg designs are concept stand-ins. The last panel shows a sped-up target.
3. Continue directly to Stage B. Build the full 5.4-second Supernova for the owner's full-effects Abyssal route. Use the full-speed Models/HatchFX/SeaEgg-Supernova.mp4 and Models/HatchFX/AbyssalSupernova.wav. Models/HatchFX/Abyssal-Collapse.mp4 shows the older fallback. The two new modules alone do not implement Supernova. Retain Collapse as a fallback. Never run both reveals at once. If uploads are unavailable, proceed with local effects and fallback sounds. Only upload audio with owner authorization.
4. Use temporary local fixtures to preview all seven egg identities across six mutations and keep unfinished content disabled. Check the live flow with the real Sunstripe egg. Offline motion sampling covered the 35 non-Abyssal paths with 7 routes to the Abyssal fallback. Peak line counts were 208 desktop and 115 touch. Measure actual Studio performance. Never report offline results as Studio tests.
5. Return a branch and commit, actual gameplay recordings or screenshots, a short test report with any failures, and a precise list of anything still needed. Separate live gameplay tests from fixtures. Keep the place private.

## Stage A • Egg movements, rarities and mutations

Use the two modules on this handoff branch. Preserve local work and keep unfinished species disabled.

### Wire once

Install HatchDirector and HatchMoves as sibling ModuleScripts of HatchView in StarterPlayerScripts.Collection. In HatchView, alongside the Spectacle require, add

```lua
local Director = require(script.Parent:WaitForChild("HatchDirector"))
```

Inside HatchView.play after its initial distance guard and before making the egg, insert

```lua
if Director.play(hatch) then return end
```

Keep the existing event subscription. This is a client visual adapter. Server reward timing, species, RNG, equip, inventory, placement and swimming stay intact. Do not add a new wait or remote. The owner uses the new choreography. Spectators, Reduced, Off, unrecognized eggs and Abyssal use the 07C path. The Abyssal clip in the reel is the Supernova art target. 07C currently plays Collapse. Keep Collapse until the separate Supernova work is ready. The included kit does not implement Supernova.

### Direction

Read egg, rarity and mutation from the existing payload. Each egg's species fixes rarity. Never roll rarity or mutation on the client. Sunstripe bounces with a sunburst. Anemone sways through tentacles. Coral grows branch by branch. Shell turns under a fan of pearls. Sting zigzags along lightning wings. Crown spins under a descending gold crown. Prism draws six rotating diamonds. The creature should face the diver and remain readable through the finish.

Common through Mythical have progressively stronger bursts. The two reserved tiers Secret and Divine have sample paths but no assigned eggs. Silver crescents, gold rain, diamond frames and rainbow ribbons layer over the base movement. Normal adds no layer. The preview compares poses using temporary art. Use actual project assets in Studio. The adapter shrinks the shell on opening. If the old shell fragments are available, combine their split with this movement without running two pet reveals. Restore mutation fanfares and sparkles from 07C when integrating.

### Test before approval

Start with finished Sunstripe and all six mutations via temporary client-only Studio previews. Use local stand-ins for the other eggs and remove them afterwards. Do not change production configs. Check floor alignment, creature pivot and orientation, and that the hotbar receives exactly one pet at the existing time. Verify early placement, rapid hatches including transitions into and out of Abyssal, respawn, Reduced, Off, a spectator and touch performance. Profile Beam and Attachment counts. Clean up any overlapping 07C previews or stale props. Record desktop and phone views and report observed performance, errors and unresolved issues. This kit has been sampled offline, not run in Studio.

## Stage B • Abyssal Supernova

Use the full-speed reference and stereo cue under Models/HatchFX on this branch.

Implement the full sequence on the client for the owner's Abyssal hatch. Keep instant floor hatching, current reward timing, RNG, inventory, equip, swimming, save data and server code intact. Cosmetic time must never delay play. If the pet is placed early or a new hatch starts, retire the previous preview and its audio. Keep the short version for Reduced, Off and distant viewers.

### Choreography at 30 fps

- 0.00–0.50 • Start tight on the actual egg. Hairline fractures crawl out across the seabed. At frame 15, split the shell with a horizontal blade of white light and a bass punch.
- 0.50–1.20 • Pull wide as a dark sphere grows to about twice the egg's diameter and rises to roughly 6 studs. Spiral fragments and broken slate up from a 14-stud radius, leaving a clear sightline. Use anchored local props without collision, touch or query. Never break the actual plot.
- 1.20–2.60 • Tilt a dense elliptical disk around the sphere. Layer thin streaks of violet, pink and pearl white rotating at different speeds, faster near the core. Wrap a white-hot rim around the silhouette. Draw branching arcs from the outer field into the sphere. Keep the core black. In the lagoon use local lighting on nearby sand and rising bubbles for depth.
- 2.60–3.10 • Accelerate inward. Compress disk, shards and rocks to one tiny point. Drop the rumble. Hold that empty space until the hit.
- 3.30 • Frame 99 is the main impact. Release a vertical white-violet column first, five expanding waves staggered 66 ms apart and radial speed streaks. The outer rings reach 21 studs. Recoil the view once. The brightest part clears in about 0.25 s.
- 3.55–5.40 • Spin the real pet through the column and settle into a close face-first portrait with a broken halo behind it. Clear foreground streaks, then return smoothly to swimming view.

Use a single elapsed-time clock for cue and geometry. Start the 5.4 s sound at time zero, with a real experience-authorized ID only after owner-approved upload. Keep fallback sounds if unavailable. Use a local optional cinematic camera for the owner only. Cancel camera motion on movement, respawn, skip or interruption. Restore previous camera state, clean up objects, connections and sound on every exit. Avoid repeated full-screen flashes. Use pooled beams, particles and low-poly rocks. Lower counts on touch and for spectators. Preserve the collapse, blast and portrait even on low quality.

Test in the correct SeaEggDev place with temporary local preview data, never changing odds. Capture one owner view, one nearby spectator and one mobile test. Check early placement, back-to-back hatches, camera restoration, one reward and no lingering effects. Report measured frame times, actual Studio footage and any missing assets. Remove the test harness.
