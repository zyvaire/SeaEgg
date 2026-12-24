--!strict
-- The supplied model and its swim clip, on any path. The clip moves the bones; this only bends the resting spine, so that
-- each part of the body passes through the place where the head was, as a real swimmer's does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("TidecrownConfig"))

local Body = {}
local SPINE = 15
local AHEAD = CFrame.Angles(0, math.pi / 2, 0) -- the model's nose is on its +X
local BONE = CFrame.Angles(math.pi / 2, 0, 0) -- how every bone lies in the model
local BONE_BACK = BONE:Inverse()

export type Path = (along: number) -> (CFrame, number) -- a place facing -Z along the path, and its bend in radians a stud
export type Rig = {
	model: Model, mesh: MeshPart, scale: number, length: number, path: Path?,
	bones: { Bone }, rests: { Vector3 }, behind: { number },
	skull: Vector3, places: { [string]: CFrame }, track: AnimationTrack?, stroke: number,
}

-- A spot in the Blender file's axes, in the imported mesh's.
local function convert(p: Vector3, scale: number): Vector3
	local d = p - Config.Middle
	return Vector3.new(-d.X, d.Z, d.Y) * scale
end

function Body.new(template: Model, length: number, folder: Instance): Rig
	local model = template:Clone()
	local scale = length / Config.Mesh
	model.Name = "Dragon"
	model:ScaleTo(scale)
	local mesh = model.PrimaryPart :: MeshPart
	local rig: Rig = {
		model = model, mesh = mesh, scale = scale, length = length, path = nil,
		bones = {}, rests = {}, behind = {}, skull = Vector3.zero, places = {}, track = nil, stroke = -1,
	}
	local skull = mesh:FindFirstChild("Skull") :: Bone
	rig.skull = skull.Position
	rig.places.Skull = skull.CFrame
	local at = skull.CFrame
	for i = 1, SPINE do
		local bone = mesh:FindFirstChild(string.format("Spine%02d", i), true) :: Bone
		at *= bone.CFrame
		rig.bones[i], rig.rests[i] = bone, bone.Position
		rig.behind[i] = rig.skull.X - at.X
		rig.places[bone.Name] = at
	end
	for _, name in { "ClawL", "ClawR" } do
		rig.places[name] = rig.places.Spine04 * (mesh:FindFirstChild(name, true) :: Bone).CFrame
	end

	model.Parent = folder
	return rig
end

-- Begins the clip. The model has to be in the world first.
function Body.play(rig: Rig)
	local animator = rig.model:FindFirstChildWhichIsA("Animator", true) :: Animator
	local track = animator:LoadAnimation(rig.model:FindFirstChild("Swim") :: Animation)
	track.Looped = true
	track:Play(0)
	rig.track = track
end

function Body.attach(rig: Rig, bone: string, spot: Vector3, turn: CFrame?): Attachment
	local point = Instance.new("Attachment")
	local parent = rig.mesh:FindFirstChild(bone, true) :: Bone
	point.CFrame = rig.places[bone]:Inverse() * CFrame.new(convert(spot, rig.scale)) * (turn or CFrame.identity)
	point.Parent = parent
	return point
end

function Body.mark(rig: Rig, name: string): Attachment
	local mark = Config.Marks[name]
	return Body.attach(rig, mark[1], mark[2])
end

-- Where a point of the body `behind` studs from the skull is, leaning into the turn, and how hard it turns, -1 to 1.
function Body.at(rig: Rig, along: number, behind: number): (CFrame, number)
	local spot, bend = (rig.path :: Path)(along - behind)
	local turn = math.clamp(bend * rig.length / Config.Hard, -1, 1)
	return spot * CFrame.Angles(0, 0, Config.Lean * turn), turn
end

-- Moves the dragon `along` its path and bends its spine to the water it has swum through. Returns how hard it turns.
function Body.pose(rig: Rig, along: number): number
	local head, turn = Body.at(rig, along, 0)
	rig.mesh.CFrame = head * AHEAD * CFrame.new(-rig.skull)
	local before = head.Rotation
	for i, bone in rig.bones do
		local now = Body.at(rig, along, rig.behind[i]).Rotation
		bone.CFrame = CFrame.new(rig.rests[i]) * BONE_BACK * AHEAD:Inverse() * before:Inverse() * now * AHEAD * BONE
		before = now
	end
	return turn
end

-- Where the spine and the tail fin are `along` a path, for a dragon this long, worked out without making one. The body keeps
-- its length and only turns, so in a hard turn it swings wider than the path it follows.
function Body.trace(length: number, path: Path, along: number): { Vector3 }
	local mesh = (ReplicatedStorage.SeaEgg:FindFirstChild("TidecrownModel") :: Model).PrimaryPart :: MeshPart
	local bone = mesh:FindFirstChild("Skull") :: Bone
	local skull, scale = bone.Position, length / Config.Mesh
	local function at(behind: number): CFrame
		local spot, bend = path(along - behind * scale)
		return spot * CFrame.Angles(0, 0, Config.Lean * math.clamp(bend * length / Config.Hard, -1, 1))
	end
	local head = at(0)
	local rest, body = bone.CFrame, head * AHEAD * bone.CFrame.Rotation
	local before = head.Rotation
	local trace = { head.Position }
	for i = 1, SPINE do
		bone = bone:FindFirstChild(string.format("Spine%02d", i)) :: Bone
		rest *= bone.CFrame
		local now = at(skull.X - rest.X).Rotation
		body *= CFrame.new(bone.Position * scale) * BONE_BACK * AHEAD:Inverse() * before:Inverse() * now * AHEAD * BONE
		before = now
		trace[i + 1] = body.Position
	end
	for _, name in { "TailL", "TailR", "TailM" } do
		table.insert(trace, body * (rest:Inverse() * convert(Config.Marks[name][2], 1) * scale))
	end
	return trace
end

function Body.stroke(rig: Rig, speed: number)
	if rig.track and rig.stroke ~= speed then
		rig.stroke = speed
		rig.track:AdjustSpeed(speed)
	end
end

return Body
