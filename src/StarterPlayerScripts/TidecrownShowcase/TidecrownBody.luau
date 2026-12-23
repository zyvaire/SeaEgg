--!strict
-- The supplied model, its swim clip and the route. The clip moves the bones; this only bends the resting spine, so that
-- each part of the body passes through the place where the head was, as a real swimmer's does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("TidecrownConfig"))
local Route = Config.Route

local Body = {}
local TAU = 2 * math.pi
local STEPS = 160
local SPINE = 15
local AHEAD = CFrame.Angles(0, math.pi / 2, 0) -- the model's nose is on its +X
local BONE = CFrame.Angles(math.pi / 2, 0, 0) -- how every bone lies in the model
local BONE_BACK = BONE:Inverse()

export type Rig = {
	model: Model, mesh: MeshPart, scale: number, length: number, span: number, home: CFrame,
	bones: { Bone }, rests: { Vector3 }, behind: { number }, bent: { CFrame },
	skull: Vector3, places: { [string]: CFrame }, route: { Vector3 }, track: AnimationTrack?, stroke: number,
}

-- A spot in the Blender file's axes, in the imported mesh's.
local function convert(p: Vector3, scale: number): Vector3
	local d = p - Config.Middle
	return Vector3.new(-d.X, d.Z, d.Y) * scale
end

function Body.new(template: Model, length: number, home: CFrame, swims: boolean, span: number?, folder: Instance): Rig
	local model = template:Clone()
	local scale = length / Config.Mesh
	model.Name = "Dragon"
	model:ScaleTo(scale)
	local mesh = model.PrimaryPart :: MeshPart
	local rig: Rig = {
		model = model, mesh = mesh, scale = scale, length = length, span = if swims then span or Route.Span * length else 0, home = home,
		bones = {}, rests = {}, behind = {}, bent = {}, skull = Vector3.zero, places = {}, route = {}, track = nil, stroke = -1,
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
	-- Once round, for a route one stud long.
	local spot = Vector3.zero
	for i = 0, STEPS do
		rig.route[i] = spot
		local yaw = Route.Swing * math.sin(TAU * (i + 0.5) / STEPS)
		spot += Vector3.new(-math.sin(yaw), 0, -math.cos(yaw)) / STEPS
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

-- Which way the body points at `along` studs of the route, and how hard it is turning, -1 to 1.
local function facing(rig: Rig, along: number): (CFrame, number)
	if rig.span == 0 then
		return CFrame.identity, 0
	end
	local a = TAU * along / rig.span
	local turn = math.cos(a)
	local climb = Route.Rise * rig.length * 2 * TAU / rig.span * math.cos(2 * a + 1)
	return CFrame.Angles(0, Route.Swing * math.sin(a), 0) * CFrame.Angles(climb, 0, Route.Bank * turn), turn
end

-- Where a point of the body `behind` studs from the skull is.
function Body.at(rig: Rig, along: number, behind: number): CFrame
	local s = along - behind
	local turned = facing(rig, s)
	if rig.span == 0 then
		return rig.home * CFrame.new(0, 0, behind - rig.skull.X)
	end
	local u = (s / rig.span) % 1
	local k = u * STEPS
	local i = math.floor(k)
	local spot = rig.route[i]:Lerp(rig.route[math.min(i + 1, STEPS)], k - i) * rig.span
	local rise = Route.Rise * rig.length * math.sin(2 * TAU * u + 1)
	return rig.home * CFrame.new(spot.X + 0.1875 * rig.span, rise, spot.Z) * turned
end

-- Moves the dragon `along` its route and bends its spine to the water it has swum through. Returns how hard it turns.
function Body.pose(rig: Rig, along: number): number
	local head = Body.at(rig, along, 0)
	rig.mesh.CFrame = head * AHEAD * CFrame.new(-rig.skull)
	if rig.span == 0 then
		return 0
	end
	local before, turn = facing(rig, along)
	for i, bone in rig.bones do
		local now = facing(rig, along - rig.behind[i])
		bone.CFrame = CFrame.new(rig.rests[i]) * BONE_BACK * AHEAD:Inverse() * before:Inverse() * now * AHEAD * BONE
		before = now
	end
	return turn
end

function Body.stroke(rig: Rig, speed: number)
	if rig.track and rig.stroke ~= speed then
		rig.stroke = speed
		rig.track:AdjustSpeed(speed)
	end
end

return Body
