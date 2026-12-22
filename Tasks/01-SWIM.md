# 01 | First swim

Deliver one playable round trip in a private Studio development place. Confirm SeaEggDev is the intended target. If unsure which place is connected, work locally until the owner identifies it. Do not clear Workspace.

## Build

1. Create a removable SeaEggTestLane model in clear space above the Baseplate. Use a horizontal sandy corridor 90 studs wide, 200 long and 60 high. Set a safe spawn near its home end, a distinctive gold arch, a blue hoop halfway and a striped egg-shaped marker at the far end. Add a side obstacle and high bonus hoop. The normal trip works on one level. Tint the environment gently and suggest underwater depth with background silhouettes. Keep borders readable. Use temporary primitives. Save the original lighting settings before changing them.
2. Implement one respawn-safe client controller for the standard R15 avatar. A dry test volume with buoyancy simulation is fine. Do not make the controller depend on a water region. Prevent default ground movement and jumping from taking over. Preserve character health, reset and respawn. Use current mover constraints with finite forces and orientation control or document another choice. Never anchor the swimmer or force the root CFrame each frame.
3. Read camera yaw for horizontal travel. W goes toward the view, even though the course uses +Z. Spawn facing +Z. Keep horizontal travel independent of camera pitch. Space rises, Ctrl descends, Shift gives one short dash. Support mobile thumbstick and separate hold-to-rise, hold-to-dive and tap-to-dash controls. Preserve free camera dragging. Respect menus, text entry, touch cancellation and lost focus. Normalize diagonal input.
4. Start with speed 22 studs/s, vertical speed 15, dash 44 for 0.30 s and cooldown 2 s. Tune after testing. Ease into speed, brake quickly and hold depth on release. Turn toward travel, use a prone swimming pose, avoid vertical flips. Keep the camera upright and smooth. Do not start a second camera controller on respawn. No unowned animation dependencies.
5. Keep a small configurable movement multiplier for a future carried egg. Do not make a carry system yet. Exclude guardian AI, commerce, data saving, final assets and elaborate UI.

## Acceptance test

- From spawn, wait 10 seconds. No falling, ground footsteps or persistent drift. Record the height change after settling. Target less than 1 stud.
- Swim through the middle hoop to the marker without touching vertical input. Look up and down while moving. The diver maintains depth. Turn 180 degrees and return through the arch.
- Swim up to the bonus hoop, descend and release. Check that diving stops. Test the ceiling, floor and side obstacle for sticking or spinning.
- Compare normal and diagonal speeds. Try repeated dash taps. Check that dash ends and cooldown holds.
- Reset twice. Verify one input response, one set of buttons and a working camera. Check Studio Output.
- Test two players if available. Verify remote movement and independent cameras. Check landscape phone controls for overlap and simultaneous steering plus ascent. Name the emulated or physical device.
- Capture the outbound and return views if possible. For anything unverified, list the exact test still needed. Record observations, scripts and install mapping. Stop at this checkpoint.
