# 05 | King Puffer art and motion in Coral Reef

This branch supplies the character assets for Studio integration. Work from a checkout that includes this file and Models/KingPuffer. Read the live place and compare it with the Task 04 build before changing anything. Use the correct SeaEggDev account and place. Keep the current sanctuary, reef and player systems intact.

## Files

- Art/17-King-Puffer.png is concept artwork. The actual mesh is shown in pose1.png (sleep), pose79.png (inflated) and pose111.png (lunge) in Models/KingPuffer.
- KingPuffer.glb is the **Studio import**. Ten rigid mesh objects, 9,656 triangles total, one embedded PNG palette. Keep them separate. The face has two alternate meshes recessed in the head. KingPalette.png is a texture fallback.
- KingPufferMotion.glb is a reference clip for a glTF viewer. KingPuffer.blend is the editable Blender 4.3 source with object transforms keyed at 24 fps and timeline markers. SwimCycle.mp4 shows a rendered eight-second loop. These are object transforms, not a Roblox skeletal animation. There is no animation ID. build.py regenerates the two GLBs, source scene, palette and pose renders using Blender 4.3.2 in background mode. Run on a copy to preserve hand edits.
- src/ReplicatedStorage/SeaEgg/KingPufferPose.luau supplies a procedural visual pose function. It has not been run in Studio. Use a ModuleScript named KingPufferPose in ReplicatedStorage.SeaEgg. There is no automatic startup script.

## Studio integration

1. Preview the static GLB through Studio's importer, retain model hierarchy and individual mesh centers. Use the intended Roblox creator for any owner-authorized uploads. Verify the texture, names and scale in Studio. If imported names differ, normalize them once. Save a pristine reusable template outside Workspace in ReplicatedStorage.SeaEgg. Never put a separate live copy on the server as well as a local visual clone.
2. Expect Body, Crest, Quills, FinL, FinR, Tail, Eyes, Frown, Lids and Roar. Body is symmetrical around its mesh center. Mesh front is glTF +Z, up +Y. Preserve transforms. Size the static model uniformly to about 23 studs across the fins. Check its maximum animated silhouette against the 26-stud guardian space. Keep the quills above the sand.
3. Find Workspace.SeaEggCoralReef.GuardianNest.Origin.GuardianAnchor. Its height marks the bed. Start with the body CENTER 11 studs above it, using its LookVector toward the eggs. Adjust visually. Keep the nest and three escape gaps clear. Only hide PLACEHOLDER_GuardianScale after verifying the new asset. Retain a reversible fallback and update the reef builder so rebuilds do not duplicate the guardian.
4. For a local visual preview, clone the pristine template once, anchor it before parenting to Workspace, then bind once. The returned function owns individual mesh transforms. Do not PivotTo or ScaleTo the clone afterwards. Drive just one active connection per visible guardian. Disconnect and clean up on removal or streaming out. Check for loading flashes and test two clients.

~~~lua
local pose = require(game.ReplicatedStorage.SeaEgg.KingPufferPose).bind(clone)
local center = anchor.WorldCFrame + Vector3.yAxis * 11
local function ramp(t, lo, hi)
    local v = math.clamp((t-lo)/(hi-lo),0,1)
    return v*v*(3-2*v)
end
-- Call from a Studio-only preview loop with elapsed seconds.
local function sample(elapsed)
    local t = elapsed % 8
    local alert = ramp(t,1.65,2.3)-ramp(t,5.9,7.35)
    local lunge = ramp(t,4.2,4.6)-ramp(t,4.6,5.4)
    pose(center,t,alert,t>=2.05 and t<=5.2,lunge)
end
~~~

Keep the normal game in a sleeping idle using pose(center, elapsed, 0, false, 0). The demo lunge is visual only. The active chase, player targeting, egg reservation, safe return, catch logic, rewards and remote validation belong to a future task. Do not ship an automatic attack loop.

## Acceptance

- Check sleeping, waking, inflation, fins and tail, charge, recovery and looping. Verify eyes and mouth swap without floating geometry. Check the profile, nose orientation and clearance during the lunge. Look at the nest from the approach and both sides.
- Check phone emulation, low graphics, two clients, respawn and a full outbound and return swim. Profile the visual update cost. Cull distant updates if needed. Verify the three eggs and route home stay readable.
- Save real Studio screenshots under Captures/05-king-puffer and record actual asset IDs, script paths, issues and test results in PROGRESS.md. The Blender previews are not Studio evidence. Stop for owner review. Do not publish or merge automatically.
