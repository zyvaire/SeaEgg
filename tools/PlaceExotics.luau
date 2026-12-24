-- Studio command, Edit mode only. Run a required clone; safe to run again. It
--   1. takes away the two showcase stages of Tasks 11B and 11E,
--   2. makes the still models of the exotics that hands, hotbar, preview and index use, in SeaEgg.Models.Creatures,
--   3. makes their eggs in SeaEgg.Models.Eggs, from supplied reef eggs with palettes of their own and light round them.
-- The supplied meshes, imports and the models that swim are only read, never changed.
local CollectionService = game:GetService("CollectionService")
local shared = game.ReplicatedStorage.SeaEgg
local rgb = Color3.fromRGB

local EGGS = {
	TidecrownEgg = { from = "StingEgg", picture = "rbxassetid://99152750101492", main = rgb(0, 190, 255), second = rgb(255, 186, 30), rings = 2 },
	LunaraEgg = { from = "PrismEgg", picture = "rbxassetid://119960163598598", main = rgb(168, 116, 255), second = rgb(255, 236, 190), rings = 2 },
}

local function replace(folder: Instance, model: Model)
	local old = folder:FindFirstChild(model.Name)
	if old then
		old:Destroy()
	end
	model.Parent = folder
end

local function still(part: BasePart)
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
end

local function tidecrown()
	local model = shared.TidecrownModel:Clone()
	model.Name = "Tidecrown"
	for _, thing in model:GetChildren() do
		if not thing:IsA("BasePart") then
			thing:Destroy() -- it only swims as a living creature
		end
	end
	local mesh = model.PrimaryPart
	mesh.CFrame = CFrame.identity
	mesh.PivotOffset = CFrame.Angles(0, -math.pi / 2, 0) -- its nose is on +X; every creature faces -Z
	still(mesh)
	replace(shared.Models.Creatures, model)
end

local function lunara()
	local Config = require(shared.LunaraConfig)
	local Pose = require(shared.LunaraPose)
	local source = shared.LunaraModels
	local model = Instance.new("Model")
	model.Name = "Lunara"
	local frames = {}
	Pose.sample(CFrame.identity, Config.Mesh, 0, 0, frames)
	for _, name in { "Body", "LWing", "LTip", "RWing", "RTip", "Tail1", "Tail2", "Tail3", "MoonHalo" } do
		local part = source[name]:Clone()
		local grow = if name == "MoonHalo" then Config.HaloScale else 1
		part.Size *= grow
		part.CFrame = frames[name] * CFrame.new(Config.Rest[name] * grow) * CFrame.Angles(0, math.pi, 0)
		if name == "MoonHalo" then
			part.TextureID = ""
			part.Material = Enum.Material.Neon
			part.Color = Config.Looks.Normal.halo
			part.CastShadow = false
		end
		still(part)
		part.Parent = model
	end
	model.PrimaryPart = model.Body
	model.Body.PivotOffset = model.Body.CFrame:Inverse()
	replace(shared.Models.Creatures, model)
end

-- Two thin rings of light and slow glints. They ride on the shell, so they follow it into anyone's hands.
local function egg(name: string)
	local look = EGGS[name]
	local model = shared.Models.Eggs[look.from]:Clone()
	model.Name = name
	local shell = model.PrimaryPart
	shell.TextureID = look.picture
	for r = 1, look.rings do
		local tilt = CFrame.Angles(if r == 1 then 0.42 else -0.5, r * 1.1, if r == 1 then 0.2 else -0.3)
		local radius, points, count = shell.Size.X * (if r == 1 then 0.74 else 0.82), {}, 4
		for i = 1, count do
			local a = i / count * 2 * math.pi
			local point = Instance.new("Attachment")
			point.Name = "Ring"
			point.CFrame = tilt * CFrame.Angles(0, -a, 0) * CFrame.new(radius, 0, 0) * CFrame.Angles(0, math.pi / 2, 0) -- X runs along the ring
			point.Parent = shell
			points[i] = point
		end
		for i = 1, count do
			local a, b = points[i], points[i % count + 1]
			local line = Instance.new("Beam")
			line.Attachment0, line.Attachment1 = a, b
			local bend = 4 / 3 * math.tan(math.pi / 2 / count) * radius
			local along = (b.CFrame.Position - a.CFrame.Position):Dot(a.CFrame.RightVector)
			line.CurveSize0, line.CurveSize1 = if along > 0 then bend else -bend, if along > 0 then bend else -bend
			line.Width0, line.Width1 = 0.07, 0.07
			line.FaceCamera = true
			line.Segments = 8
			line.LightInfluence, line.LightEmission = 0, 0.4
			line.Color = ColorSequence.new(if r == 1 then look.main else look.second)
			line.Transparency = NumberSequence.new(0.1)
			line.Parent = shell
		end
	end
	local glints = Instance.new("ParticleEmitter")
	glints.Name = "Glints"
	glints.Texture = "rbxassetid://82610478246309" -- the star drawn for Lunara
	glints.Color = ColorSequence.new(look.second, look.main)
	glints.LightInfluence, glints.LightEmission = 0, 0.7
	glints.Rate = 3
	glints.Lifetime = NumberRange.new(1, 1.8)
	glints.Speed = NumberRange.new(0.1, 0.4)
	glints.SpreadAngle = Vector2.new(180, 180)
	glints.Shape = Enum.ParticleEmitterShape.Sphere
	glints.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	glints.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.42, 0.15), NumberSequenceKeypoint.new(1, 0) })
	glints.Parent = shell
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = look.main, 9, 0.8, false
	light.Parent = shell
	replace(shared.Models.Eggs, model)
end

return function(): string
	local gone = 0
	for _, tag in { "TidecrownStage", "LunaraStage" } do
		for _, stage in CollectionService:GetTagged(tag) do
			gone += 1
			stage:Destroy()
		end
	end
	tidecrown()
	lunara()
	for name in EGGS do
		egg(name)
	end
	return `{gone} stages removed, 2 creatures and 2 eggs ready`
end
