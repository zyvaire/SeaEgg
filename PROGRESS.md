# Sea Egg | Handoff

Current task: 02 — sanctuary lobby and first plot. Built and tested in Studio with stand-ins for the four GLB models. Awaiting owner review and model import access.

Available: 16 concept sheets, art direction, four static GLB prototypes, editable Blender scene. Art/15 and Art/16 supersede older plot layouts.

## 02 | Sanctuary lobby · 2026-12-22

**Place:** SeaEggDev, place ID 94619572429072. Not published. Studio reported no unsaved changes before this task began. The sanctuary itself has not been explicitly saved by Claude. The owner has not confirmed a local backup file.

### What changed

- `Workspace.SeaEggSanctuary`, `ServerStorage.SeaEggKit` and `ServerStorage.SeaEggTools`. See `src/INSTALL.md`.
- `SwimMover`: both review fixes from Task 01.
- `Workspace.SeaEggTestLane` removed. Before removal, the whole lane was found about 350 studs from where it was built. Cause unknown; nothing else had moved.

### Dimensions (studs)

| Item | Value |
|---|---|
| Sand height / spawn swim height | Y 60 / Y 69.6 |
| Lane | 100 wide, centred on X 0 |
| Plots | 80 × 80, four rows, 6 between rows, first row Z 34 to 114 |
| Gates | 16 between post centres, 14.1 clear, at X ±50 and Z 74, 160, 246, 332 |
| Finished plot | Plot01, east side, gate faces −X |
| Safe line / arch / stub end | Z 380 / Z 396 / Z 486 |
| Arch opening | about 48 wide |
| Swim space | 100 high |

Plots 02 to 08 are low grey outlines. Only the sand, invisible perimeter and arch pillars are solid. Fences and props do not collide.

### Swim changes

- A menu, text box or lost window now blocks a new dash and ends one in progress. The cooldown keeps running.
- Steering and depth share one input budget: 22 horizontal, 15 vertical, 18.8 combined (was 26.6).
- Dash is horizontal only. Rise and dive pause until it ends. It peaks at 44, briefly 44.1 when started while rising.

### Tests

Simulated key presses in Studio Play on desktop, unless noted.

| Test | Observed | Result |
|---|---|---|
| Forward, forward + rise, forward + right + dive, rise only | 22.0, 18.8, 18.8, 15.0 studs/s | Pass |
| Text box takes focus during a dash | Braked from 44 to 0 at steady depth | Pass |
| Dash fired while typing | No movement | Pass |
| W held through the interruption | Swimming resumed afterwards | Pass |
| Speed multiplier 0.5 | 11.0 forward, 9.4 combined | Pass |
| Spawn, lane, gate, both stations, out, past the arch, home | Completed at Y 69.6 without rise or dive | Pass |
| 8-stud carry ball through the gate | At least 3.0 clear of each post | Pass |
| Along the sand, up the side wall, under the ceiling | Slid along each, stayed upright | Pass |
| Reset twice | One mover, one input context, one button set, camera on diver | Pass |
| Two clients | Remote movement smooth; other diver and camera did not move | Pass |
| Emulated Galaxy A06 landscape, one finger | Controls clear of each other; thumbstick swims | Pass |
| Lowest graphics level (editor view) and neutral light | Gate, stations and sign still readable | Pass |
| `RemoveSanctuary.luau` | Original settings restored, then rebuilt | Pass |
| Studio Output | No errors or warnings when checked | Pass |

The gameplay captures use the real game camera, but the diver was placed at each viewpoint by script. The overhead, neutral-light and low-graphics captures are editor views.

### Pending

- **Model import.** The owner approved uploading the four GLBs. Studio still needs the Models folder added under Assistant Settings, MCP Permissions, Local file access. Fence, pad, pet and egg are `TEMP_` stand-ins until then. No assets uploaded, no IDs exist.
- Real phone: two-finger steering plus rise, camera drag, interruptions, frame rate.
- Roblox menu while holding keys, gamepad.
- Performance has not been measured. The sanctuary has about 2,170 instances.
- Owner review of the art, and a local backup file.

### Open art problems

- The caustic lines still look a little like paving up close.
- The shell on the arch reads as two wings from far away.
- Seen from the ceiling, the distant rocks look like separate boulders.
- Nothing moves except bubbles. Kelp sway and fish are not built.

### Captures

`Captures/02-sanctuary/`: spawn-facing-exit, overhead-eight-plots, gate-approach, inside-plot, exit-from-safe-side, return-view, phone-landscape-emulated, neutral-light, low-graphics, carry-size-check (taken before the final amber colour).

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

Import the four GLB models, replace the stand-ins, and recapture the finished plot. Do not start the reef approach before owner approval.

## Report after each session

- Task and Studio place
- Changes and script locations
- Test / device / observed outcome / pass, fail or pending
- Capture names and Output errors
- Open problems and next task
