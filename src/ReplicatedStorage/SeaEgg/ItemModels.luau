--!strict
-- Builds the model for any egg or creature, at its real size, from the templates in SeaEgg.Models. Server and
-- client share it, so previews, thumbnails, carried eggs and living creatures always match. Every part comes
-- back anchored and out of the way of physics. Eggs pivot at the floor, creatures at their middle.
local CreatureConfig = require(script.Parent.CreatureConfig)
local EggConfig = require(script.Parent.EggConfig)
local ExoticConfig = require(script.Parent.ExoticConfig)
local MutationConfig = require(script.Parent.MutationConfig)
local SizeConfig = require(script.Parent.SizeConfig)
local Items = require(script.Parent.Items)

local ItemModels = {}
local templates = script.Parent:WaitForChild("Models")

-- Development only: a plain ball with a sign, so an unfinished species can never pass for real art.
local function placeholder(title: string, rarity: string, size: Vector3): Model
	assert(Items.devSpecies(), `{title} has no model yet`)
	local ball = Instance.new("Part")
	ball.Name = "Placeholder"
	ball.Size = size
	ball.Color = CreatureConfig.Rarities[rarity].colour
	ball.Material = Enum.Material.SmoothPlastic
	ball.Transparency = 0.35
	local shape = Instance.new("SpecialMesh")
	shape.MeshType = Enum.MeshType.Sphere
	shape.Parent = ball
	local nose = ball:Clone()
	nose.Name = "Front"
	nose.Size = size * 0.3
	nose.Material = Enum.Material.SmoothPlastic
	nose.CFrame = CFrame.new(0, 0, -size.Z / 2)
	local sign = Instance.new("BillboardGui")
	sign.Name = "DevSign"
	sign.Size = UDim2.fromOffset(130, 34)
	sign.MaxDistance = 90
	sign.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(255, 220, 0)
	label.TextColor3 = Color3.new(0, 0, 0)
	label.Font = Enum.Font.Code
	label.TextSize = 13
	label.Text = "DEV PLACEHOLDER\n" .. title
	label.Parent = sign
	sign.Parent = ball
	local model = Instance.new("Model")
	model.Name = "Placeholder"
	ball.Parent = model
	nose.Parent = model
	model.PrimaryPart = ball
	return model
end

local function copy(folder: string, name: string): Model?
	local template = templates:WaitForChild(folder):FindFirstChild(name)
	return if template and template:IsA("Model") then template:Clone() else nil
end

local function settle(model: Model)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		end
	end
end

-- `body` picks the parts a mutation recolours: every textured mesh in the model.
function ItemModels.mutate(model: Model, mutationId: string)
	local mutation = MutationConfig.ById[mutationId]
	local skin = templates:WaitForChild("Mutations"):FindFirstChild(mutationId)
	model:SetAttribute("Mutation", mutationId)
	if not mutation.body then
		return
	end
	for _, part in model:GetDescendants() do
		if part:IsA("MeshPart") then
			part.Color = mutation.body
			if skin then
				skin:Clone().Parent = part
			end
		elseif part:IsA("BasePart") then
			part.Color = mutation.body
		end
	end
end

-- Puts a mutation's picture on a part. A folder of them has one for each part by name, which takes the place of its own.
local function wear(part: MeshPart, skin: Instance)
	local new = if skin:IsA("Folder") then skin:FindFirstChild(part.Name) else skin
	if new then
		local old = if new ~= skin then part:FindFirstChildOfClass("SurfaceAppearance") else nil
		if old then
			old:Destroy()
		end
		new:Clone().Parent = part
	end
end

-- An exotic has its own colours for every mutation. The parts of a Rainbow one take a colour each under its picture.
function ItemModels.dress(model: Model, species: string, mutationId: string)
	local kind = ExoticConfig.Kinds[species]
	local skin: Instance? = if kind.skinFolder then script.Parent else nil
	for _, name in kind.skinFolder or {} do
		skin = skin and skin:FindFirstChild(name)
	end
	skin = skin and skin:FindFirstChild(mutationId)
	if not kind.skins and not kind.skinFolder then
		ItemModels.mutate(model, mutationId) -- no art of its own: the tint every reef creature uses
		return
	end
	model:SetAttribute("Mutation", mutationId)
	local picture = kind.skins and kind.skins[mutationId]
	local i = 0
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Material == Enum.Material.Neon then
			part.Color = if kind.glow then kind.glow[mutationId] or part.Color else part.Color
		elseif part:IsA("MeshPart") then
			i += 1
			if skin then
				wear(part, skin)
				if mutationId == "Rainbow" then
					part.Color = Color3.fromHSV(i * 0.13 % 1, 0.7, 1)
				elseif skin:IsA("Folder") then
					part.Color = MutationConfig.ById[mutationId].body or part.Color -- until its picture has come
				end
			elseif picture then
				part.TextureID = picture
			end
		end
	end
end

function ItemModels.egg(eggId: string, size: string): Model
	local kind = EggConfig.Eggs[eggId]
	local model = copy("Eggs", kind.model)
		or placeholder(kind.name, CreatureConfig.Species[kind.species].rarity, Vector3.new(2.3, 3, 2.3))
	settle(model)
	model.Name = eggId
	local part = model.PrimaryPart :: BasePart
	part.PivotOffset = CFrame.new(0, -part.Size.Y / 2, 0)
	model:ScaleTo(EggConfig.EggScale * SizeConfig.ById[size].scale)
	return model
end

-- Lighter art of the same creature for looking at from afar, when its artist has made some: templates beside the usual one with
-- "_Medium" or "_Far" after its name. This says which one suits a stage (1 Near, 2 Medium, 3 Far; see CreatureDetail). "" is the
-- usual one, so a species without lighter art looks as it always did. Docs/ArtDirection/Creature-LOD-Requirements.md has the rules.
function ItemModels.shape(speciesId: string, stage: number): string
	local folder, name = templates:WaitForChild("Creatures"), CreatureConfig.Species[speciesId].model
	if stage >= 3 and folder:FindFirstChild(name .. "_Far") then
		return "_Far"
	end
	return if stage >= 2 and folder:FindFirstChild(name .. "_Medium") then "_Medium" else ""
end
function ItemModels.lighter(speciesId: string, shape: string?): Model?
	local found = if shape and shape ~= "" then templates:WaitForChild("Creatures"):FindFirstChild(CreatureConfig.Species[speciesId].model .. shape) else nil
	return found :: Model?
end

function ItemModels.creature(speciesId: string, size: string, mutation: string, shape: string?): Model
	local kind = CreatureConfig.Species[speciesId]
	local model = copy("Creatures", kind.model .. (shape or "")) or placeholder(kind.name, kind.rarity, Vector3.new(3.4, 3, 4))
	settle(model)
	model.Name = speciesId
	local exotic = ExoticConfig.Kinds[speciesId]
	if exotic then -- its template already faces the right way
		ItemModels.dress(model, speciesId, mutation)
		model:ScaleTo(exotic.studs[size] / exotic.mesh)
		return model
	end
	local part = model.PrimaryPart :: BasePart
	part.PivotOffset = CFrame.identity
	ItemModels.mutate(model, mutation)
	model:ScaleTo(kind.scale * SizeConfig.ById[size].scale)
	return model
end

function ItemModels.build(item: Items.Item): Model
	return if item.kind == "Egg"
		then ItemModels.egg(item.egg, item.size)
		else ItemModels.creature(item.species, item.size, item.mutation)
end

-- An exotic small enough to hold or to preview. Everything else is left as it is.
function ItemModels.fit(model: Model, species: string, use: "held" | "ghost")
	local exotic = ExoticConfig.Kinds[species]
	if exotic then
		local size = model:GetExtentsSize()
		model:ScaleTo(model:GetScale() * (if use == "held" then exotic.held else exotic.ghost) / math.max(size.X, size.Y, size.Z))
	end
end

-- How high a creature's middle floats above the sand.
function ItemModels.hover(species: string, model: Model): number
	return CreatureConfig.Species[species].hover + model:GetExtentsSize().Y / 2
end

return ItemModels
