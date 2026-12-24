--!strict
-- Moving parts of the mutation looks: sparkles round the body, and the slow colour shift of a Rainbow creature.
-- The colours themselves are set by ItemModels, for every viewer.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local MutationConfig = require(shared:WaitForChild("MutationConfig"))

local MutationFx = {}
local cycling: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any

local function hue(phase: number): Color3
	return Color3.fromHSV((os.clock() * 0.09 + phase) % 1, 0.62, 1)
end

-- `strength` 1 suits a creature at rest. Returns the emitter, or nil for Normal.
function MutationFx.apply(model: Model, mutationId: string, strength: number): ParticleEmitter?
	local mutation = MutationConfig.ById[mutationId]
	local body = model.PrimaryPart
	if not body or mutation.sparkles <= 0 then
		return nil
	end
	if mutation.cycle then
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				cycling[part] = math.random()
			end
		end
	end
	local size = body.Size.X
	local abyssal = mutationId == "Abyssal"
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Mutation"
	sparks.Texture = if abyssal then "rbxasset://textures/whiteCircle.png" else "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = if mutation.cycle
		then ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 140, 140)),
			ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 240, 130)),
			ColorSequenceKeypoint.new(0.7, Color3.fromRGB(130, 230, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(230, 150, 255)),
		})
		else ColorSequence.new(mutation.colour)
	local peak = size * (if abyssal then 0.035 else 0.075)
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, peak, peak * 0.4),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparks.Lifetime = NumberRange.new(1, if abyssal then 3 else 1.8)
	sparks.Rate = mutation.sparkles * strength
	sparks.Speed = NumberRange.new(0.1, 0.5)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Acceleration = Vector3.new(0, if abyssal then 0.6 else 0.2, 0)
	sparks.LightEmission = if abyssal then 0.6 else 0.8
	sparks.LightInfluence = 0
	sparks.Shape = Enum.ParticleEmitterShape.Sphere
	sparks.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	sparks.Parent = body
	return sparks
end

-- Creatures in divers' hands are built by the server, so their moving effects are added here.
local function watchCharacter(character: Model)
	local function check(child: Instance)
		if child.Name == "HeldItem" and child:IsA("Model") then
			local mutation = child:GetAttribute("Mutation") :: string?
			if mutation then
				if not child.PrimaryPart then
					child:GetPropertyChangedSignal("PrimaryPart"):Wait()
				end
				MutationFx.apply(child, mutation, 0.7)
			end
		end
	end
	character.ChildAdded:Connect(check)
	for _, child in character:GetChildren() do
		task.spawn(check, child)
	end
end

function MutationFx.start()
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(watchCharacter)
		if player.Character then
			watchCharacter(player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	-- One turn of the rainbow takes eleven seconds, so fifteen small steps a second look the same as sixty.
	local last = 0
	RunService.PreRender:Connect(function()
		if os.clock() - last < 1 / 15 then
			return
		end
		last = os.clock()
		for part, phase in cycling do
			if part.LocalTransparencyModifier < 1 then
				part.Color = hue(phase)
			end
		end
	end)
end

return MutationFx
