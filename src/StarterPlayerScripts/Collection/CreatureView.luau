--!strict
-- Draws and moves every creature living in a base. The server only says what it is and where it belongs; the
-- swimming is made up on each client. Far creatures are updated less often, and very far ones not at all.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local CreatureConfig = require(shared:WaitForChild("CreatureConfig"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local PlacementRules = require(shared:WaitForChild("PlacementRules"))
local Labels = require(script.Parent.Labels)
local MutationFx = require(script.Parent.MutationFx)

local player = Players.LocalPlayer
local pickRemote = shared:WaitForChild("Remotes"):WaitForChild("PickUpCreature") :: RemoteFunction

local FULL_WITHIN = 130 -- moved every frame
local SEEN_WITHIN = 320 -- moved every third frame; farther ones wait
local DETAIL_WITHIN = 42 -- the whole label
local NAME_WITHIN = 110

type Living = {
	part: BasePart,
	model: Model,
	label: Labels.Label,
	bubbles: ParticleEmitter,
	sparks: ParticleEmitter?,
	prompt: ProximityPrompt?,
	motion: CreatureConfig.Motion,
	home: CFrame, -- its middle, facing the way it was placed
	reach: number, -- how far it may stray without touching anything
	offset: Vector3, -- flat, from home
	velocity: Vector3,
	heading: number, -- radians
	bank: number,
	target: Vector3,
	nextTrip: number,
	phase: number,
	behind: number, -- time not yet simulated
}

local CreatureView = {}
CreatureView.onRefused = nil :: ((message: string) -> ())?
CreatureView.onPickedUp = nil :: ((at: Vector3) -> ())?

local living: { [Instance]: Living } = {}
local grounds: { [Instance]: PlacementRules.Ground } = {}
local frame = 0

------------------------------------------------------------------ room to move
-- Neighbours share the space between them, so their paths can never cross.
local function shareSpace(contents: Instance)
	local plot = contents.Parent
	if not plot then
		return
	end
	local ground = grounds[plot] or PlacementRules.survey(plot)
	grounds[plot] = ground
	local here = {}
	for part, creature in living do
		if part.Parent == contents then
			table.insert(here, creature)
		end
	end
	for _, creature in here do
		local x, z = creature.part:GetAttribute("X") :: number, creature.part:GetAttribute("Z") :: number
		local radius = creature.part:GetAttribute("Radius") :: number
		local reach = PlacementRules.clearance(ground, x, z, {}) - radius
		for _, other in here do
			if other ~= creature then
				local gap = (other.home.Position - creature.home.Position) * Vector3.new(1, 0, 1)
				reach = math.min(reach, (gap.Magnitude - radius - (other.part:GetAttribute("Radius") :: number)) / 2)
			end
		end
		creature.reach = math.clamp(reach, 0, creature.motion.wander)
	end
end

------------------------------------------------------------------ adding and removing
local function yawOf(cf: CFrame): number
	return math.atan2(-cf.LookVector.X, -cf.LookVector.Z)
end

local function add(part: Instance)
	if living[part] or not part:IsA("BasePart") or not part:IsDescendantOf(workspace) then
		return
	end
	local function read(name: string): any
		return part:GetAttribute(name)
	end
	local model = ItemModels.creature(read("Species"), read("Size"), read("Mutation"))
	local body = model.PrimaryPart :: BasePart
	local motion = CreatureConfig.Species[read("Species")].motion
	local home = part.CFrame + Vector3.yAxis * ItemModels.hover(read("Species"), model)
	model:PivotTo(home)
	model.Parent = workspace

	local trail = Instance.new("Attachment")
	trail.Position = Vector3.new(0, 0, body.Size.Z * 0.45)
	trail.Parent = body
	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Texture = "rbxasset://textures/whiteCircle.png"
	bubbles.Color = ColorSequence.new(Color3.fromRGB(214, 248, 255))
	bubbles.Size = NumberSequence.new(0.08 * body.Size.X / 4, 0.2 * body.Size.X / 4)
	bubbles.Transparency = NumberSequence.new(0.35, 1)
	bubbles.Lifetime = NumberRange.new(1.2, 2.4)
	bubbles.Rate = 1.5
	bubbles.Speed = NumberRange.new(0.2, 0.7)
	bubbles.SpreadAngle = Vector2.new(60, 60)
	bubbles.Acceleration = Vector3.new(0, 1.6, 0)
	bubbles.LightInfluence = 0
	bubbles.Parent = trail

	local prompt: ProximityPrompt? = nil
	if read("Owner") == player.UserId then
		local pick = Instance.new("ProximityPrompt")
		pick.Name = "PickUp"
		pick.ActionText = "Pick Up"
		pick.HoldDuration = 0.3
		pick.MaxActivationDistance = 12 + body.Size.X / 2
		pick.RequiresLineOfSight = false
		pick.KeyboardKeyCode = Enum.KeyCode.E
		pick.GamepadKeyCode = Enum.KeyCode.ButtonY
		pick.UIOffset = Vector2.new(0, 50)
		pick.Triggered:Connect(function()
			local at = body.Position
			local called, ok, why = pcall(function()
				return pickRemote:InvokeServer(read("ItemId"))
			end)
			if called and ok and CreatureView.onPickedUp then
				CreatureView.onPickedUp(at)
			elseif called and why and CreatureView.onRefused then
				CreatureView.onRefused(if why == "Bag" then "Your bag is full" else PlacementRules.Reasons[why])
			end
		end)
		pick.Parent = body
		prompt = pick
	end

	living[part] = {
		part = part,
		model = model,
		label = Labels.creature(body, {
			species = read("Species"), rarity = read("Rarity"), mutation = read("Mutation"),
			size = read("Size"), weight = read("Weight"), income = read("Income"),
		}, body.Size.Y / 2 + 0.6, NAME_WITHIN),
		bubbles = bubbles,
		sparks = MutationFx.apply(model, read("Mutation"), 1),
		prompt = prompt,
		motion = motion,
		home = home,
		reach = 0,
		offset = Vector3.zero,
		velocity = Vector3.zero,
		heading = yawOf(home),
		bank = 0,
		target = Vector3.zero,
		nextTrip = os.clock() + 1 + math.random() * 2,
		phase = math.random() * 10,
		behind = 0,
	}
	shareSpace(part.Parent :: Instance)
end

local function remove(part: Instance)
	local creature = living[part]
	if creature then
		living[part] = nil
		creature.label.gui:Destroy()
		creature.model:Destroy()
		for other in living do -- whoever is left gets the space
			local contents = other.Parent
			if contents then
				task.defer(shareSpace, contents)
				break
			end
		end
	end
end

------------------------------------------------------------------ swimming
local function swim(creature: Living, dt: number, now: number, calm: boolean)
	local motion = creature.motion
	local flying = motion.pattern
	if not calm and now >= creature.nextTrip then
		if creature.target == Vector3.zero or flying == "Glide" then
			local angle = math.random() * math.pi * 2
			-- Gliders sweep round their area; the others pick any point and come back to rest.
			if flying == "Glide" then
				angle = math.atan2(creature.offset.Z, creature.offset.X) + 0.7 + math.random() * 0.8
			end
			creature.target = Vector3.new(math.cos(angle), 0, math.sin(angle)) * creature.reach * (0.45 + math.random() * 0.55)
			creature.nextTrip = now + creature.reach * 2 / motion.speed + 0.5 + math.random()
		else
			creature.target = Vector3.zero
			creature.nextTrip = now + creature.reach / motion.speed + motion.rest * (0.5 + math.random())
		end
	end
	local gap = creature.target - creature.offset
	local want = if gap.Magnitude > 0.05 and not calm then gap.Unit * math.min(motion.speed, gap.Magnitude * 1.4) else Vector3.zero
	creature.velocity += (want - creature.velocity) * (1 - math.exp(-(if flying == "Dart" then 5 else 1.8) * dt))
	creature.offset += creature.velocity * dt
	if creature.offset.Magnitude > creature.reach then
		creature.offset = if creature.reach > 0 then creature.offset.Unit * creature.reach else Vector3.zero
	end

	local speed = creature.velocity.Magnitude
	local facing = if speed > 0.35 then math.atan2(-creature.velocity.X, -creature.velocity.Z) else yawOf(creature.home)
	local turn = (facing - creature.heading + math.pi) % (2 * math.pi) - math.pi
	local rate = math.clamp(turn * 3, -1, 1) * math.rad(if flying == "Dart" then 260 else 110)
	if math.abs(rate * dt) > math.abs(turn) then
		rate = turn / math.max(dt, 1e-3)
	end
	creature.heading += rate * dt
	creature.bank += (math.clamp(rate * 0.12, -0.3, 0.3) - creature.bank) * (1 - math.exp(-5 * dt))

	local effort = 0.35 + 0.65 * math.min(1, speed / motion.speed)
	creature.phase += dt * (2.4 + 5 * effort)
	-- The body itself does the finning: a sway from side to side, with a slight roll against it.
	local sway = if calm then 0 else math.sin(creature.phase) * math.rad(motion.wiggle) * effort
	local bob = if calm then 0 else math.sin(now * 1.5 + creature.home.X) * motion.bob
	local nose = if calm then 0 else math.cos(now * 1.5 + creature.home.X) * 0.05
	creature.model:PivotTo(
		CFrame.new(creature.home.Position + creature.offset + Vector3.yAxis * bob)
			* CFrame.Angles(0, creature.heading + sway, 0)
			* CFrame.Angles(nose, 0, creature.bank - sway * 0.5)
	)
end

function CreatureView.update(dt: number)
	frame += 1
	local eye = workspace.CurrentCamera.CFrame.Position
	local now = os.clock()
	local calm = GuiService.ReducedMotionEnabled
	local carrying = player:GetAttribute("CarriedEgg") ~= nil
	local index = 0
	for _, creature in living do
		index += 1
		creature.behind = math.min(creature.behind + dt, 0.1)
		local away = (creature.home.Position - eye).Magnitude
		if away < FULL_WITHIN or (away < SEEN_WITHIN and (frame + index) % 3 == 0) then
			swim(creature, creature.behind, now, calm)
			creature.behind = 0
		end
		if (frame + index) % 10 == 0 then
			local near = away < FULL_WITHIN
			creature.bubbles.Enabled = near
			if creature.sparks then
				creature.sparks.Enabled = away < SEEN_WITHIN
			end
			creature.label.setDetail(away < DETAIL_WITHIN)
			if creature.prompt then
				creature.prompt.Enabled = not carrying
			end
		end
	end
end

function CreatureView.start()
	CollectionService:GetInstanceAddedSignal("SeaEggCreature"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("SeaEggCreature"):Connect(remove)
	for _, part in CollectionService:GetTagged("SeaEggCreature") do
		add(part)
	end
end

return CreatureView
