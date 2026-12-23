--!strict
-- Run a required clone in Edit mode. `build()` makes ReplicatedStorage.SeaEgg.Models.Creatures.Riftfang from the import.
-- Safe to run twice; it uploads nothing. Run tools/PlaceExotics.luau with "RiftfangEgg" for the egg.
--
-- Before: import Models/Riftfang/Riftfang.glb with Studio's 3D importer (one unit = one stud, "Keep Zero Influence Bones"
-- and "Anchored" ticked), move the result into ServerStorage.RiftfangImport as `Scene` and its clip beside it.
--
-- Studio's importer turns the mesh and its bones half a turn but leaves the clip in the file's own direction. `straighten`
-- turns the keys to match, as for Tidecrown, and lets the clip begin at 0 so that it loops without a pause. No key is
-- resampled or redrawn, and the mesh is never changed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local HALF = CFrame.fromMatrix(Vector3.zero, -Vector3.xAxis, Vector3.yAxis, -Vector3.zAxis)
local BONES = 10
local SIZE = Vector3.new(12.6545, 8.374, 17.7607) -- of the file's mesh
local SWIM = "rbxassetid://77809372147317" -- the straightened clip

local Tool = {}

function Tool.straighten(clip: KeyframeSequence, scene: Instance): KeyframeSequence
	local skullRest = (scene:FindFirstChild("Skull_Composited", true) :: CFrameValue).Value
	local rests: { [string]: CFrame } = {}
	for _, bone in scene:GetDescendants() do
		if bone:IsA("Bone") then
			rests[bone.Name] = bone.CFrame
		end
	end
	local fixed = clip:Clone()
	local first = math.huge
	for _, frame in fixed:GetKeyframes() do
		first = math.min(first, (frame :: Keyframe).Time)
	end
	for _, frame in fixed:GetKeyframes() do
		(frame :: Keyframe).Time -= first
	end
	for _, pose in fixed:GetDescendants() do
		if pose:IsA("Pose") and rests[pose.Name] then
			local rest = if pose.Name == "Skull" then skullRest else rests[pose.Name]
			pose.CFrame = (rest:Inverse() * HALF * rest * pose.CFrame * HALF):Orthonormalize()
		end
	end
	fixed.Loop = true
	return fixed
end

function Tool.build(): string
	local creatures = ReplicatedStorage:FindFirstChild("SeaEgg"):FindFirstChild("Models"):FindFirstChild("Creatures")
	local import = ServerStorage:FindFirstChild("RiftfangImport")
	assert(import, "Import Riftfang.glb into ServerStorage.RiftfangImport first")
	local source = import:FindFirstChild("Riftfang", true) :: MeshPart
	local bones = 0
	for _, thing in source:GetDescendants() do
		bones += if thing:IsA("Bone") then 1 else 0
	end
	assert(source.HasSkinnedMesh and bones == BONES, "The import lost its bones: found " .. bones)
	assert((source.Size - SIZE).Magnitude < 0.01, "The import is not the supplied size")
	assert(source.TextureID ~= "", "The import lost its palette")

	local old = creatures:FindFirstChild("Riftfang")
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "Riftfang"
	local mesh = source:Clone()
	mesh.Anchored, mesh.CanCollide, mesh.CanTouch, mesh.CanQuery = true, false, false, false
	mesh.Color = Color3.new(1, 1, 1) -- the palette's own colours
	mesh.DoubleSided = true -- as in the file's material
	mesh.CFrame = CFrame.identity
	mesh.Parent = model
	-- The pivot is the file's origin, half a stud from the skull bone, and looks the way the nose points.
	local rest = (import:FindFirstChild("Skull_Composited", true) :: CFrameValue).Value
	local skull = mesh:FindFirstChild("Skull") :: Bone
	mesh.PivotOffset = CFrame.new((skull.CFrame * rest:Inverse()).Position) * CFrame.Angles(0, math.pi, 0)
	model.PrimaryPart = mesh
	local controller = Instance.new("AnimationController")
	Instance.new("Animator").Parent = controller
	controller.Parent = model
	local swim = Instance.new("Animation")
	swim.Name = "Swim"
	swim.AnimationId = SWIM
	swim.Parent = model
	model.Parent = creatures
	return `ready: {bones} bones, pivot {mesh.PivotOffset.Position}, clip {SWIM}`
end

return Tool
