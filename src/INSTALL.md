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

## Edit-mode tools

The two builders are ModuleScripts that never run in game. Each returns a function.

| Local file | Studio path | Type |
|---|---|---|
| `tools/BuildReefKit.luau` | `ServerStorage.SeaEggTools.BuildReefKit` | ModuleScript |
| `tools/BuildSanctuary.luau` | `ServerStorage.SeaEggTools.BuildSanctuary` | ModuleScript |

To rebuild, run this in the command bar. It replaces `Workspace.SeaEggSanctuary`, so manual edits inside it are lost.

```lua
local t = game.ServerStorage.SeaEggTools
require(t.BuildReefKit:Clone())()
require(t.BuildSanctuary:Clone())()
```

Command-bar scripts, not installed: `RemoveSanctuary.luau` (restores the original look), `BuildTestLane.luau` and `RemoveTestLane.luau` (Task 01 lane, now removed from the place).

## Studio hierarchy

- `Workspace.SeaEggSanctuary`: Ground, Bounds, Caustics, ReefEdges, Distance, ExitArch, SafeLine, ReefApproachStub, Plots, Home
- `Plots.Plot01` to `Plot08`: each has an `Origin` part holding GateAnchor, SignAnchor, UpgradeAnchor, PetAreaAnchor, IncubatorAnchor and TrainerAnchor
- `ServerStorage.SeaEggKit`: nine reusable reef pieces (4 rocks, 2 fan corals, tube sponge, 2 kelps)
- `ServerStorage.SeaEggOriginalSettings`: original lighting and place settings
- `ServerStorage.SeaEggAssets`: reserved for the imported GLBs, not created yet. The builder uses Models named `ReefFence`, `UpgradePad`, `SunnyPuff` and `SunstripeEgg` from here, pivoted at floor centre. Without them it builds `TEMP_` stand-ins

## Place settings changed

- `StarterPlayer.EnableMouseLockOption` is off, because Shift is dash.
- The Baseplate's own `SpawnLocation` is disabled, not deleted.
- Lighting Ambient, OutdoorAmbient, Brightness, ClockTime, ShadowSoftness; Atmosphere; Bloom; SunRays off; added `Lighting.SeaEggTint`.

## Created at run time on each client

- `ReplicatedStorage.SwimContext` (InputContext) and `PlayerGui.SwimTouchControls`: once per session.
- `SwimAttachment`, `SwimDrive`, `SwimBuoyancy`, `SwimAlign` under HumanoidRootPart: once per character.
