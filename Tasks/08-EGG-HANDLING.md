# SeaEgg | Task 08 • Reach, cradle and release

Start with zyvaire/SeaEgg branch task/08-egg-handling, based on the completed 07D commit a446926. Check the correct local SeaEggDev place, compare uncommitted work, and preserve newer edits. Implement and tune this in Roblox Studio on a separate work branch. Keep the place private. Do not merge or publish.

## Install together in Edit mode

- In ServerScriptService.SeaEgg update HeldItem, EggService and HatchService. They attach cosmetic identity, pickup position and time to the existing model and match its ID in the existing Hatch event. Keep server validation, hatch odds, egg consumption, reward clock, guardian chase, speed penalties and safe-line transitions intact.
- In StarterPlayerScripts.SwimClient add ModuleScripts EggMotion and EggHandling as siblings of SwimPose. Update SwimPose. In StarterPlayerScripts.Collection update HatchView. No new remote or event subscriber for hatching. Do not replace the completed HatchDirector, HatchMoves, HatchSupernova or HatchCollapse.
- Stop and restart Play so both sides are the same version. Check Output for strict typing warnings and runtime errors. Fix and verify any issues, especially attachment ordering, rig axes and hands at different body scales.

## What the player should feel

During the existing steal hold the local diver dips and reaches for the actual egg. Cancelling should ease back. Only an approved theft starts the 0.36 s lift. The egg rises from its nest rather than blinking to the torso. Carry it with hands below its widest point, forearms around the sides and elbows slightly out. Let kicks drive swimming. Keep the face, camera and escape route clear. Turns should show a little drag with the wrists following the shell. A large egg should feel heavier. Cross the safe line without picking up the same egg again.

On a successful placement the hands extend, open and fall back. Close up, lower the egg gently until its bottom meets the sand. A distant placement uses a short current and fading wake beyond 10 studs because ReefConfig permits 70 studs. Never stretch arms or move the player. Local release takes 0.22–0.42 s before the existing visual hatch. The 0.9 s server reward still begins on acceptance. No extra click, timer, camera takeover or server wait. Reduced motion and Off retain the previous handling path. A missing pose, stale snapshot or streamed-out player should leave the ordinary hatch usable.

## Studio acceptance

1. Record an uncut normal-speed steal, escape, safe-line crossing and placement in the actual reef. Capture close front and side views, plus the usual behind-the-diver view. Step through the frames at first grip and floor contact. Correct popping, duplicate eggs, palms entering the shell, elbows bending backwards, visible gaps, floor clipping or a ghost preview reappearing too early. Compare the rendered shell centre with both palms on the real rig. Tune EggMotion.grip and EggHandling.hands to the actual proportions.
2. Test Small through Titanic, R15 body scales, Motor6D and AnimationConstraint rigs where available. Check hover, dash, climb, dive, hard turns, cancellation, refused theft, caught, drop, death, respawn, reconnect and hotbar changes. Check normal creature holding is unaffected.
3. Test on a phone emulator and with two players. Show the spectator view. Test delayed replication, 15 and 60 fps, approved and refused placement at 3, 10 and 70 studs, rapid changes, and early creature placement. Verify the local proxy cleans up and the inventory receives exactly one reward. Confirm the existing ordinary and full Abyssal hatch animations still play once, with camera skip and controls intact. Verify Reduced and Off.
4. Keep any temporary forced sizes or mutations in local tests only. Remove fixtures afterwards. Commit fixes and upload recordings to the work branch with the list of passed, failed and untested cases. Return the commit and links. Never claim Studio validation based on offline checks.

## Offline scope

A Lua harness with mocked vectors, translation-only transforms and instance stubs checked 140 interpolation cases (five sizes, seven distances and four frame rates), and four ordering cases (model removed before or after notification, near and far). These checks do not exercise Roblox rendering, joint transforms, network latency or Studio. The visual pass remains to be verified.
