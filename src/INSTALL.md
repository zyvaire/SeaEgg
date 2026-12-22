# Install map

Files do not auto-sync. Copy each file into the script at the listed Studio path. Compare the live script first if it may have changed.

| Local file | Studio path | Type |
|---|---|---|
| `src/ReplicatedStorage/SeaEgg/SwimConfig.luau` | `ReplicatedStorage.SeaEgg.SwimConfig` (SeaEgg is a Folder) | ModuleScript |
| `src/StarterPlayerScripts/SwimClient/init.client.luau` | `StarterPlayer.StarterPlayerScripts.SwimClient` | LocalScript |
| `src/StarterPlayerScripts/SwimClient/SwimInput.luau` | `...SwimClient.SwimInput` | ModuleScript |
| `src/StarterPlayerScripts/SwimClient/TouchControls.luau` | `...SwimClient.TouchControls` | ModuleScript |
| `src/StarterPlayerScripts/SwimClient/SwimMover.luau` | `...SwimClient.SwimMover` | ModuleScript |
| `src/StarterPlayerScripts/SwimClient/SwimPose.luau` | `...SwimClient.SwimPose` | ModuleScript |

There are no server scripts or remotes.

## Command-bar tools (not installed in the place)

- `tools/BuildTestLane.luau` builds `Workspace.SeaEggTestLane` and applies the underwater look. Original values are saved once in `ServerStorage.SeaEggOriginalSettings`.
- `tools/RemoveTestLane.luau` removes the lane and restores those values. Not yet run in Studio.

## Place settings changed

- `StarterPlayer.EnableMouseLockOption` is off, because Shift is dash.
- The Baseplate's own `SpawnLocation` is disabled, not deleted.
- Lighting Ambient, OutdoorAmbient, Brightness; Atmosphere; SunRays off; added `Lighting.SeaEggTint`.

## Created at run time on each client

- `ReplicatedStorage.SwimContext` (InputContext) and `PlayerGui.SwimTouchControls`: once per session.
- `SwimAttachment`, `SwimDrive`, `SwimBuoyancy`, `SwimAlign` under HumanoidRootPart: once per character.
