--!strict
-- Run a required clone in Edit mode. `build()` makes, from the import, ReplicatedStorage.SeaEgg.Models.Creatures.Veilwing,
-- its five other colours in SeaEgg.VeilwingSkins and SeaEgg.Models.Eggs.VeilwingEgg. Safe to run twice; it uploads nothing.
--
-- Before: import Veilwing.glb and VeilwingEgg.glb from Art/12b-Veilwing/Exports with Studio's 3D importer (one unit = one
-- stud) and move the results into ServerStorage.VeilwingImport as `Creature` and `Egg`, with the three clips beside them.
--
-- Unlike Riftfang's and Tidecrown's, these clips need no turning: bone for bone they match the file as they come. The file's
-- one mesh arrives as three, one for each material, that share the skeleton under RootPart. Its nose is on +Z, so the pivot
-- looks the other way. Nothing is redrawn or resampled.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local rgb = Color3.fromRGB
local BONES = 14
local PIECES = { Veilwing = "Scales", Veilwing2 = "Stars", Veilwing3 = "Veil" }
local EGG = { VeilwingEgg = "Shell", VeilwingEgg2 = "Stars", VeilwingEgg3 = "Veil" }
local SIZES = { Scales = Vector3.new(18.247, 3.7, 13.522), Shell = Vector3.new(2.329, 3.377, 2.552) } -- of the file's meshes
local CLIPS = { Idle = "rbxassetid://84768744908236", Swim = "rbxassetid://74190777084916", Reveal = "rbxassetid://75739611739651" }
local ATLAS = "rbxassetid://139060494775444"
local SKINS = { -- the artist's atlases, all with the same UVs
	Silver = "rbxassetid://118732237836590", Golden = "rbxassetid://97854741882588", Diamond = "rbxassetid://88508110627712",
	Rainbow = "rbxassetid://85178201081028", Abyssal = "rbxassetid://133381831126190",
}
local STAR, GLOW = "rbxassetid://82610478246309", "rbxasset://textures/particles/smoke_main.dds" -- the star was drawn for Lunara
local PLAIN = { Scales = rgb(118, 98, 214), Veil = rgb(72, 58, 184), Stars = rgb(190, 240, 255) }
-- The picture is painted for a dark studio with narrow lights. In a bright reef the same paint comes out as pale lavender, so
-- each colour is held back by this much, body first and wings after, until it matches the artist's own pictures.
local rgb01 = Color3.new
local DEPTH = {
	Normal = { rgb01(0.64, 0.63, 0.8), rgb01(0.68, 0.68, 0.9) }, Silver = { rgb01(0.72, 0.77, 0.88), rgb01(0.78, 0.84, 0.94) },
	Golden = { rgb01(0.96, 0.76, 0.5), rgb01(1, 0.84, 0.62) }, Diamond = { rgb01(0.6, 0.8, 0.95), rgb01(0.7, 0.88, 1) },
	Rainbow = { rgb01(0.8, 0.74, 0.86), rgb01(0.86, 0.8, 0.92) }, Abyssal = { rgb01(0.62, 0.5, 0.72), rgb01(0.72, 0.58, 0.84) },
}
local CRYSTALS = 4
local LAVENDER, CYAN, WHITE = rgb(186, 160, 255), rgb(130, 226, 255), rgb(240, 246, 255)

local Tool = {}

local function replace(folder: Instance, thing: Instance)
	local old = folder:FindFirstChild(thing.Name)
	if old then
		old:Destroy()
	end
	thing.Parent = folder
end

local function still(part: BasePart)
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
end

-- One picture for every piece; the glowing parts keep the file's own glow.
local function skin(piece: MeshPart, picture: string): SurfaceAppearance
	local own = piece:FindFirstChildOfClass("SurfaceAppearance")
	local new = if own then own:Clone() else Instance.new("SurfaceAppearance")
	new.Name = piece.Name;
	(new :: any).ColorMap = picture
	return new
end

local function pieces(source: Instance, names: { [string]: string }): { [string]: MeshPart }
	local found = {}
	for from, to in names do
		local part = source:FindFirstChild(from, true)
		assert(part and part:IsA("MeshPart"), "The import lost " .. from)
		assert(not SIZES[to] or (part.Size - SIZES[to]).Magnitude < 0.02, from .. " is not the supplied size")
		found[to] = part
	end
	return found
end

local function creature(import: Instance): string
	local source = import:FindFirstChild("Creature") :: Model
	local model = source:Clone()
	model.Name = "Veilwing"
	local root = model.PrimaryPart :: BasePart
	local bones = 0
	for _, thing in model:GetDescendants() do
		bones += if thing:IsA("Bone") then 1 else 0
	end
	assert(bones == BONES, "The import lost its bones: found " .. bones)
	local skins = Instance.new("Folder")
	skins.Name = "VeilwingSkins"
	for look in SKINS do
		local folder = Instance.new("Folder")
		folder.Name = look
		folder.Parent = skins
	end
	for name, part in pieces(model, PIECES) do
		assert(part.HasSkinnedMesh, name .. " has no skin")
		part.Name = name
		part.Color = PLAIN[name] -- seen only until the picture has come
		part.DoubleSided = name ~= "Scales" -- as in the file: only the wings and fins are seen from both sides
		still(part)
		for look, picture in SKINS do
			skin(part, picture).Parent = skins:FindFirstChild(look)
		end
		if not part:FindFirstChildOfClass("SurfaceAppearance") then
			part.TextureID = ATLAS
		end
	end
	still(root)
	root.PivotOffset = CFrame.Angles(0, math.pi, 0)
	model:PivotTo(root.PivotOffset) -- the root to the origin, and its pieces with it
	for _, child in model:GetDescendants() do
		if child.Name == "InitialPoses" or child.Name == "AnimSaves" then
			child:Destroy()
		end
	end
	local controller = model:FindFirstChildOfClass("AnimationController") or Instance.new("AnimationController")
	if not controller:FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = controller
	end
	controller.Parent = model
	for name, id in CLIPS do
		local clip = Instance.new("Animation")
		clip.Name, clip.AnimationId = name, id
		clip.Parent = model
	end
	local shared = ReplicatedStorage:FindFirstChild("SeaEgg") :: Instance
	replace(shared:FindFirstChild("Models"):FindFirstChild("Creatures"), model)
	replace(shared, skins)
	return `{bones} bones`
end

local function particles(name: string, picture: string, parent: Instance): ParticleEmitter
	local new = Instance.new("ParticleEmitter")
	new.Name, new.Texture = name, picture
	new.LightInfluence = 0
	new.Parent = parent
	return new
end

-- Everything that moves round the egg rides on its shell, so it follows it into anyone's hands.
local function egg(import: Instance)
	local source = import:FindFirstChild("Egg") :: Model
	local model = Instance.new("Model")
	model.Name = "VeilwingEgg"
	local found = pieces(source, EGG)
	local shell = found.Shell:Clone()
	local turn = CFrame.Angles(0, math.pi, 0) * (found.Shell.CFrame.Rotation):Inverse()
	for name, part in found do
		local copy = if name == "Shell" then shell else part:Clone()
		copy.Name = name
		copy.Color = Color3.new(1, 1, 1)
		copy.DoubleSided = name == "Veil"
		copy.CFrame = turn * (part.CFrame - found.Shell.Position)
		if not copy:FindFirstChildOfClass("SurfaceAppearance") then
			copy.TextureID = ATLAS
		end
		still(copy)
		copy.Parent = model
	end
	shell.PivotOffset = CFrame.identity
	model.PrimaryPart = shell

	-- Four small crystals of light on two orbits, and the threads that join them now and then. EggClient.VeilEgg carries them
	-- round; without it they stand still.
	local middles: { Attachment } = {}
	for i = 1, CRYSTALS do
		local spot = CFrame.Angles(0, i * math.pi / 2, 0) * Vector3.new(1.7, 0, 0)
		local points = {}
		for k, name in { "Top", "Middle", "Foot" } do
			local point = Instance.new("Attachment")
			point.Name = name .. i
			point.Position = spot + Vector3.new(0, (2 - k) * 0.2, 0)
			point.Parent = shell
			points[k] = point
		end
		middles[i] = points[2]
		for k = 1, 2 do
			local shard = Instance.new("Beam")
			shard.Name = "Crystal"
			shard.Attachment0, shard.Attachment1 = points[k], points[k + 1]
			shard.Width0, shard.Width1 = if k == 1 then 0 else 0.13, if k == 1 then 0.13 else 0
			shard.FaceCamera = true
			shard.Segments = 1
			shard.LightInfluence, shard.LightEmission = 0, 0.6
			shard.Color = ColorSequence.new(if i % 2 == 0 then CYAN else LAVENDER, WHITE)
			shard.Transparency = NumberSequence.new(0.1)
			shard.Parent = shell
		end
	end
	for i, middle in middles do
		local thread = Instance.new("Beam")
		thread.Name = "Thread" .. i
		thread.Attachment0, thread.Attachment1 = middle, middles[i % CRYSTALS + 1]
		thread.Width0, thread.Width1 = 0, 0
		thread.FaceCamera = true
		thread.Segments = 1
		thread.LightInfluence, thread.LightEmission = 0, 0.6
		thread.Color = ColorSequence.new(WHITE, CYAN)
		thread.Transparency = NumberSequence.new(0.35)
		thread.Parent = shell
	end
	shell:AddTag("VeilwingShell")
	local dust = particles("Dust", STAR, shell)
	dust.Color = ColorSequence.new(WHITE, LAVENDER)
	dust.LightEmission = 0.7
	dust.Rate = 4
	dust.Lifetime = NumberRange.new(1.2, 2.4)
	dust.Speed = NumberRange.new(0.05, 0.3)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Shape, dust.ShapeStyle = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.3, 0.12), NumberSequenceKeypoint.new(1, 0) })
	-- The gem on each side swells with light and dims again.
	for side = -1, 1, 2 do
		local gem = Instance.new("Attachment")
		gem.Name = "Gem"
		gem.Position = Vector3.new(0, -0.1, side * 1.18)
		gem.Parent = shell
		local pulse = particles("Pulse", GLOW, gem)
		pulse.Color = ColorSequence.new(CYAN, LAVENDER)
		pulse.LightEmission = 1
		pulse.LockedToPart = true
		pulse.Rate = 0.5
		pulse.Lifetime = NumberRange.new(1.9)
		pulse.Speed = NumberRange.new(0)
		pulse.ZOffset = 0.1
		pulse.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.5, 1.3), NumberSequenceKeypoint.new(1, 0.4) })
		pulse.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.66), NumberSequenceKeypoint.new(1, 1) })
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = LAVENDER, 9, 0.8, false
	light.Parent = shell
	replace((ReplicatedStorage:FindFirstChild("SeaEgg") :: Instance):FindFirstChild("Models"):FindFirstChild("Eggs"), model)
end

-- Gives every colour of the creature its depth. Its stars, eyes and edges stay as bright as they were painted. Safe to run
-- twice, and needs no import: it can be run on what is already in the place.
function Tool.deepen(): number
	assert(not game:GetService("RunService"):IsRunning(), "Edit mode only")
	local shared = ReplicatedStorage:FindFirstChild("SeaEgg") :: Instance
	local model = shared:FindFirstChild("Models"):FindFirstChild("Creatures"):FindFirstChild("Veilwing") :: Model
	local count = 0
	for i, name in { "Scales", "Veil" } do
		local part = model:FindFirstChild(name) :: MeshPart
		if not part:FindFirstChildOfClass("SurfaceAppearance") then
			skin(part, ATLAS).Parent = part
		end
		(part:FindFirstChildOfClass("SurfaceAppearance") :: SurfaceAppearance).Color = DEPTH.Normal[i]
		count += 1
		for look in SKINS do
			local own = (shared:FindFirstChild("VeilwingSkins") :: Instance):FindFirstChild(look):FindFirstChild(name) :: SurfaceAppearance
			own.Color = DEPTH[look][i]
			count += 1
		end
	end
	return count
end

function Tool.build(): string
	assert(not game:GetService("RunService"):IsRunning(), "Edit mode only")
	local import = ServerStorage:FindFirstChild("VeilwingImport")
	assert(import, "Import the two GLB files into ServerStorage.VeilwingImport first")
	local done = creature(import)
	Tool.deepen()
	egg(import)
	return "ready: " .. done
end

return Tool
