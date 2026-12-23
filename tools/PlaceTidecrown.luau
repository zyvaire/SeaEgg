--!strict
-- Run in Edit mode: require(clone).build() builds ReplicatedStorage.SeaEgg.TidecrownModel from the import. Safe to run twice.
-- It never uploads anything. Run tools/PlaceExotics.luau afterwards.
--
-- Before: import Models/Tidecrown/Tidecrown.glb with Studio's 3D importer (one unit = one stud, "Keep Zero Influence
-- Bones" and "Anchored" ticked) and move the result into ServerStorage.TidecrownImport, with its clip Tidecrown_Swim.
--
-- Studio's importer turns the mesh and its bones half a turn but writes the clip in the file's own direction, so every
-- key is off by twice its bone's rest offset and the dragon folds up. `straighten` turns the keys to match. Nothing is
-- resampled or redrawn: 97 keys in, 97 keys out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local HALF = CFrame.fromMatrix(Vector3.zero, -Vector3.xAxis, Vector3.yAxis, -Vector3.zAxis)
local BONES, TRIANGLES_LONG = 19, 18.975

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
	for _, pose in fixed:GetDescendants() do
		if pose:IsA("Pose") and rests[pose.Name] then
			local rest = if pose.Name == "Skull" then skullRest else rests[pose.Name]
			pose.CFrame = (rest:Inverse() * HALF * rest * pose.CFrame * HALF):Orthonormalize()
		end
	end
	return fixed
end

function Tool.build(): string
	local shared = ReplicatedStorage:FindFirstChild("SeaEgg") :: Instance
	local Config = require(shared:FindFirstChild("TidecrownConfig") :: ModuleScript) :: any

	local import = ServerStorage:FindFirstChild("TidecrownImport")
	assert(import, "Import Tidecrown.glb into ServerStorage.TidecrownImport first")
	local source = import:FindFirstChild("Tidecrown", true) :: MeshPart
	local bones = 0
	for _, d in source:GetDescendants() do
		if d:IsA("Bone") then
			bones += 1
		end
	end
	assert(source.HasSkinnedMesh and bones == BONES, "The import lost its bones: found " .. bones)
	assert(math.abs(source.Size.X - TRIANGLES_LONG) < 0.01, "The import is not the supplied size")

	local old = shared:FindFirstChild("TidecrownModel")
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "TidecrownModel"
	local mesh = source:Clone()
	mesh.Anchored, mesh.CanCollide, mesh.CanTouch, mesh.CanQuery = true, false, false, false
	mesh.CFrame = CFrame.identity
	mesh.DoubleSided = true -- as in the file's material
	mesh.Parent = model
	model.PrimaryPart = mesh
	local controller = Instance.new("AnimationController")
	Instance.new("Animator").Parent = controller
	controller.Parent = model
	local swim = Instance.new("Animation")
	swim.Name = "Swim"
	swim.AnimationId = Config.Swim
	swim.Parent = model
	model.Parent = shared
	return "ready: " .. bones .. " bones"
end

return Tool
