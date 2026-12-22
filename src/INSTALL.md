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
| `src/StarterPlayerScripts/ReefAmbience.luau` | `StarterPlayer.StarterPlayerScripts.ReefAmbience` (cosmetic only) | LocalScript |
| `src/StarterPlayerScripts/ReefDetail.luau` | `StarterPlayer.StarterPlayerScripts.ReefDetail` (cosmetic only) | LocalScript |
| `src/StarterPlayerScripts/BaseMarker.luau` | `StarterPlayer.StarterPlayerScripts.BaseMarker` (cosmetic only) | LocalScript |
| `src/StarterPlayerScripts/GuardianVisual.client.luau` | `StarterPlayer.StarterPlayerScripts.GuardianVisual` (cosmetic only) | LocalScript |
| `src/StarterPlayerScripts/EggClient/init.client.luau` | `StarterPlayer.StarterPlayerScripts.EggClient` | LocalScript |
| `src/StarterPlayerScripts/EggClient/EggHud.luau` | `...EggClient.EggHud` | ModuleScript |
| `src/StarterPlayerScripts/EggClient/EggEffects.luau` | `...EggClient.EggEffects` | ModuleScript |
| `src/ReplicatedStorage/SeaEgg/EggConfig.luau` | `ReplicatedStorage.SeaEgg.EggConfig` (all egg and guardian tuning) | ModuleScript |
| `src/ServerScriptService/SeaEgg/EggService.luau` | `ServerScriptService.SeaEgg.EggService` | ModuleScript |
| `src/ServerScriptService/SeaEgg/GuardianBrain.luau` | `ServerScriptService.SeaEgg.GuardianBrain` | ModuleScript |
| `src/ServerScriptService/SeaEgg/GuardianNav.luau` | `ServerScriptService.SeaEgg.GuardianNav` | ModuleScript |
| `src/ReplicatedStorage/SeaEgg/KingPufferPose.luau` | `ReplicatedStorage.SeaEgg.KingPufferPose` | ModuleScript |
| `src/ReplicatedStorage/SeaEgg/BaseLayout.luau` | `ReplicatedStorage.SeaEgg.BaseLayout` | ModuleScript |
| `src/ServerScriptService/SeaEgg/BaseServer.server.luau` | `ServerScriptService.SeaEgg.BaseServer` (SeaEgg is a Folder) | Script |
| `src/ServerScriptService/SeaEgg/BaseService.luau` | `ServerScriptService.SeaEgg.BaseService` | ModuleScript |
| `src/ServerScriptService/SeaEgg/BaseStations.luau` | `ServerScriptService.SeaEgg.BaseStations` | ModuleScript |
| `src/ServerScriptService/SeaEgg/BaseSign.luau` | `ServerScriptService.SeaEgg.BaseSign` | ModuleScript |
| `src/ServerScriptService/SeaEgg/BasePreview.luau` | `ServerScriptService.SeaEgg.BasePreview` | ModuleScript |

`BaseServer` starts `EggService`, which makes two remotes at run time. Do not add them by hand. `BuildSanctuary` also reads `BaseLayout`, so install it before rebuilding.

## Edit-mode tools

The six builders are ModuleScripts that never run in game. Each returns a function.

| Local file | Studio path | Type |
|---|---|---|
| `tools/BuildReefKit.luau` | `ServerStorage.SeaEggTools.BuildReefKit` | ModuleScript |
| `tools/BuildSanctuary.luau` | `ServerStorage.SeaEggTools.BuildSanctuary` | ModuleScript |
| `tools/BuildCoralKit.luau` | `ServerStorage.SeaEggTools.BuildCoralKit` | ModuleScript |
| `tools/BuildCoralReef.luau` | `ServerStorage.SeaEggTools.BuildCoralReef` | ModuleScript |
| `tools/PrepareAssets.luau` | `ServerStorage.SeaEggTools.PrepareAssets` | ModuleScript |
| `tools/PrepareKingPuffer.luau` | `ServerStorage.SeaEggTools.PrepareKingPuffer` | ModuleScript |

To rebuild, run this in the command bar. It replaces `Workspace.SeaEggSanctuary` and `Workspace.SeaEggCoralReef`, so manual edits inside them are lost. To change only the reef, run just the last line.

```lua
local t = game.ServerStorage.SeaEggTools
require(t.BuildReefKit:Clone())()
require(t.PrepareAssets:Clone())() -- loads the four uploaded models
require(t.PrepareKingPuffer:Clone())() -- loads the guardian template
require(t.BuildSanctuary:Clone())()
```

Command-bar scripts, not installed: `RemoveSanctuary.luau` (restores the original look), `BuildTestLane.luau` and `RemoveTestLane.luau` (Task 01 lane, now removed from the place).

## Studio hierarchy

- `Workspace.SeaEggSanctuary`: Ground, Bounds, Water, ReefEdges, Distance, Fish, ExitArch, SafeLine, Plots, Home
- `Workspace.SeaEggCoralReef`: Sand, six cliffs, Stones, Gardens, BrokenArch, GuardianNest, ShellsAndStars, Vents, Fish, SunShafts, Drift, KelpForestHint
- `ServerStorage.SeaEggCoralKit`: extra reef pieces (sand rise, brain, pillar and tree coral, two seashells) and solid copies of the kit stones
- `ReplicatedStorage.SeaEgg.KingPuffer`: the guardian template, ten separate meshes. Each client clones it and follows the server part tagged `SeaEggGuardianBody`
- `Plots.Plot01` to `Plot08`: each has an `Origin` part holding one `<Station>Anchor` per station and `CreatureAnchor1` to `6`, a `BaseSpawn`, and at run time a `Contents` folder that is emptied when the owner leaves
- `ServerStorage.SeaEggKit`: reusable reef pieces (3 boulders, 2 slabs, 2 spires, 2 fan corals, staghorn, plate coral, tube sponge, 3 kelps in three sections, sea grass, fish, starfish), plus simple `...Far` versions for distance
- `ServerStorage.SeaEggOriginalSettings`: original lighting and place settings
- `ServerStorage.SeaEggAssets`: the imported `ReefFence`, `UpgradePad`, `SunnyPuff` and `SunstripeEgg`, sized and pivoted at floor centre. Without them the builder makes `TEMP_` stand-ins

## Place settings changed

- `StarterPlayer.EnableMouseLockOption` is off, because Shift is dash.
- The Baseplate's own `SpawnLocation` is disabled, not deleted.
- Lighting Ambient, OutdoorAmbient, Brightness, ClockTime, ShadowSoftness; Atmosphere; Bloom; SunRays off; added `Lighting.SeaEggTint`.

## Created at run time by the server

- `ReplicatedStorage.SeaEgg.Remotes`: `EggEvent` (server to client) and `DropEgg` (client to server).
- `Workspace.KingPuffer.Body`: the invisible guardian. Attributes `State`, `StateAt`, `TargetUserId`, `GuardianName`, `NestAt`.
- Steal prompts on the nest eggs and a `PlaceEgg` prompt at each clam.
- Player attributes `CarriedEgg`, `CarrySafe`, `SwimSpeedMultiplier`.

## Created at run time on each client

- `ReplicatedStorage.SwimContext` (InputContext) and `PlayerGui.SwimTouchControls`: once per session.
- `ReplicatedStorage.EggContext` (InputContext for dropping) and `PlayerGui` screens `EggHud`, `EggArrow`, `EggWarning`, `NestSigns`: once per session.
- `SwimAttachment`, `SwimDrive`, `SwimBuoyancy`, `SwimAlign` under HumanoidRootPart: once per character.
- Light strands inside `SeaEggSanctuary.Water`: added and removed by `ReefAmbience` as the camera moves.
- `Workspace.DistantArch`: a local copy of the arch, shown by `ReefDetail` only when the camera is far from it.
