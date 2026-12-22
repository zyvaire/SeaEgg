# Sea Egg | Handoff

Current task: 01 — first swim. Implemented and tested in Studio. Awaiting owner review.

Available: 16 concept sheets, art direction, four static GLB prototypes, editable Blender scene. Art/15 and Art/16 supersede older plot layouts. No GLB was imported for this task.

## 01 | First swim · 2026-12-22

**Place:** SeaEggDev, place ID 94619572429072. It was an untouched Baseplate, which is still there. Not published. Not saved by Claude: the owner needs to save it.

An earlier session used a different SeaEggDev on the wrong Roblox account (91218565078434). Results below come only from the place above.

### What changed

- Swim controller, touch buttons and swim pose. Paths are in `src/INSTALL.md`.
- `Workspace.SeaEggTestLane`: 90 × 200 × 60 studs, sand at Y 60, normal route at Y 74, running along +Z.
- Lighting and two place settings, with originals saved. See `src/INSTALL.md`.

### Design choices

- `Humanoid.PlatformStand` with ground states off stops walking and jumping. LinearVelocity, VectorForce and AlignOrientation move the diver with finite limits.
- The root part stays upright and only yaws. The prone look is applied to joints by each client for every diver, so it needs no animation assets or remotes.
- Steering reads `Humanoid.MoveDirection`, which the stock keyboard, thumbstick and gamepad controls feed. Requiring `PlayerModule` was dropped because this Studio version moved it.
- Movement is client-owned, as the task asked. It does not stop speed cheats. Roblox Server Authority or server checks should be considered before eggs have value.

### Tests

Desktop tests used simulated key presses in Studio Play. Touch tests used the emulated Samsung Galaxy A06 in landscape with one simulated finger.

| Test | Observed | Result |
|---|---|---|
| Hover 10 s at spawn | Height change 0.000 studs, no drift, no footsteps | Pass |
| Hover 5 s in open water after rising | No measurable drift | Pass |
| Swim to the marker, camera at +50° and −65° | 22 studs/s, no depth change | Pass |
| Turn 180° and return through hoop and arch | Reached home at the same depth | Pass |
| Rise, bonus hoop, dive, release | 15 studs/s; stops about 0.9 studs after release | Pass |
| Side obstacle, ceiling, floor | Slides along each. No sticking, spinning or tilt | Pass |
| Diagonal speed | 22 studs/s, same as straight | Pass |
| Dash and repeated taps | Peaks at 44, ends itself; three taps during cooldown ignored | Pass |
| Text box focus | No movement while typing; normal after | Pass |
| Lost window focus | Diver brakes to a stop | Pass |
| Reset twice | One mover, one input context, one button set, working camera | Pass |
| Two clients | Remote diver smooth and prone (about 70°); the other diver and camera did not move | Pass |
| Touch rise, dive, dash, thumbstick | All work. Lifting a finger off the button stops the dive. No overlap | Pass |
| Studio Output | No errors or warnings in the final version | Pass |

### Pending, needs a person

- Steer and rise with two fingers at once, on a real phone. Emulation used one finger.
- Drag the camera with a second finger while swimming.
- A call or notification interrupting a held button on a real phone.
- Open the Roblox menu (Esc) while holding W and Space. The diver should stop.
- Gamepad: R2 rise, L2 dive, X dash.
- `SwimSpeedMultiplier` attribute on the Player, for the future carried egg.
- `tools/RemoveTestLane.luau`.
- Whether the speed, dash and pose feel right.

### Captures

Real Studio screenshots in `Captures/01-swim/`: `outbound.jpg`, `return.jpg`, `pose-side.jpg`, `touch-galaxy-a06.jpg`.

### Open problems

- The lighting makes the gold arch look slightly green. Cosmetic, test lane only.
- On touch, Roblox's stock camera slowly follows the swim direction. Left as is.

## Next task

Owner review of 01, including the two-finger phone check. Do not start 02 before that.

## Report after each session

- Task and Studio place
- Changes and script locations
- Test / device / observed outcome / pass, fail or pending
- Capture names and Output errors
- Open problems and next task
