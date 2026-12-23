--!strict
-- Draws and moves every creature living in a base. The server only says what it is and where it belongs; the
-- swimming is made up on each client. Far creatures are updated less often, and very far ones not at all.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local CreatureConfig = require(shared:WaitForChild("CreatureConfig"))
local ExoticConfig = require(shared:WaitForChild("ExoticConfig"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local Items = require(shared:WaitForChild("Items"))
local PlacementRules = require(shared:WaitForChild("PlacementRules"))
local UiKit = require(shared:WaitForChild("UiKit"))
local ExoticView = require(script.Parent:WaitForChild("Exotics"):WaitForChild("ExoticView"))
local Labels = require(script.Parent.Labels)
local MutationFx = require(script.Parent.MutationFx)
local Shells = require(script.Parent.Shells)

local player = Players.LocalPlayer
local pickRemote = shared:WaitForChild("Remotes"):WaitForChild("PickUpCreature") :: RemoteFunction

local FULL_WITHIN = 130 -- moved every frame
local SEEN_WITHIN = 320 -- moved every third frame; farther ones wait
local DETAIL_WITHIN = 46 -- the whole label
local EARNED_WITHIN = 75 -- the name and what is waiting; farther out only the name
local NAME_WITHIN = 110
local DETAIL_MOST = 3 -- whole labels at once; the rest keep a name
local NAME_MOST = 8
local DETAIL_MOST_SMALL, NAME_MOST_SMALL = 2, 5 -- the same on a phone
local HINTS = 3 -- collections after which nobody needs telling how
local LIFT_MOST = 110 -- pixels a name may move up to stay clear of its neighbours
local CHEER_FOR = 0.9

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
	cheered: number, -- when it was last collected from
}

local CreatureView = {}
CreatureView.onRefused = nil :: ((message: string) -> ())?
CreatureView.onPickedUp = nil :: ((at: Vector3) -> ())?

local living: { [Instance]: Living } = {}
local grounds: { [Instance]: PlacementRules.Ground } = {}
local frame = 0
local collections = 0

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
	-- A giant swims round the whole reef (ExoticView), so only its mooring is here: label, prompt and collecting.
	local giant = ExoticConfig.Kinds[read("Species")] ~= nil
	local model = if giant then ExoticView.mooring() else ItemModels.creature(read("Species"), read("Size"), read("Mutation"))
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
	bubbles.Rate = if giant then 0 else 1.5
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
		pick.ObjectText = Items.creatureName(read("Species"), read("Mutation"))
		pick.Style = Enum.ProximityPromptStyle.Custom -- drawn by PromptView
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
			size = read("Size"), income = read("Income"), own = read("Owner") == player.UserId,
		}, body.Size.Y / 2 + 0.6, NAME_WITHIN),
		bubbles = bubbles,
		sparks = if giant then nil else MutationFx.apply(model, read("Mutation"), 1),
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
		cheered = -10,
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
	local joy = (now - creature.cheered) / CHEER_FOR
	if joy < 1 and not calm then -- a little hop and a wriggle
		local fade = (1 - joy) ^ 2
		bob += math.sin(math.min(1, joy * 1.6) * math.pi) * 0.9
		sway += math.sin(joy * 26) * math.rad(13) * fade
		nose += math.sin(joy * math.pi * 2) * 0.2 * fade
	end
	creature.model:PivotTo(
		CFrame.new(creature.home.Position + creature.offset + Vector3.yAxis * bob)
			* CFrame.Angles(0, creature.heading + sway, 0)
			* CFrame.Angles(nose, 0, creature.bank - sway * 0.5)
	)
end

------------------------------------------------------------------ labels
-- Close creatures, and the one being looked at, get the whole label. One that would cover a more important label
-- shrinks to its name, then moves up until it is clear. Only one with no room at all is left out. The same goes for the
-- buttons and counters on the screen.
local function rankLabels(camera: Camera, scale: number)
	local eye = camera.CFrame
	local ranked = {}
	for _, creature in living do
		local body = creature.model:GetPivot().Position
		local gap = body - eye.Position
		local away = gap.Magnitude
		local facing = if away > 1 then gap.Unit:Dot(eye.LookVector) else 1
		if away < NAME_WITHIN and facing > 0.2 then
			local rank = away * (2.2 - 1.2 * facing) * (if creature.label.level >= 3 then 0.85 else 1)
			table.insert(ranked, { creature = creature, rank = rank, away = away, at = body })
		else
			creature.label.level = 0
		end
	end
	table.sort(ranked, function(a, b)
		return a.rank < b.rank
	end)
	local taken = UiKit.controls()
	local small = UiKit.compact()
	local names, details = if small then NAME_MOST_SMALL else NAME_MOST, if small then DETAIL_MOST_SMALL else DETAIL_MOST
	local shown, whole, wide = 0, 0, camera.ViewportSize.X
	for _, entry in ranked do
		local label = entry.creature.label
		local top = camera:WorldToViewportPoint(entry.at + label.gui.StudsOffsetWorldSpace)
		local size = scale * CreatureView.labelScale(entry.away)
		local function fits(level: number, most: number): (Rect?, number)
			local half, height = label.width(level) * size / 2, label.height(level) * size
			if top.X < -half or top.X > wide + half then
				return nil, 0 -- its creature is out of sight
			end
			local middle = math.clamp(top.X, half, math.max(half, wide - half))
			label.slide = middle - top.X
			local lift = 0
			for _ = 1, #taken + 1 do
				local bottom = top.Y - lift
				local box = Rect.new(middle - half, bottom - height, middle + half, bottom)
				local blocker: Rect? = nil
				for _, other in taken do
					if box.Min.X < other.Max.X and box.Max.X > other.Min.X and box.Min.Y < other.Max.Y and box.Max.Y > other.Min.Y then
						blocker = other
						break
					end
				end
				if not blocker then
					return box, lift
				end
				lift = top.Y - blocker.Min.Y + 3 -- just above it, and look again
				if lift > most then
					break
				end
			end
			return nil, 0
		end
		local level = if shown >= names then 0 elseif entry.away < DETAIL_WITHIN and whole < details then 3 elseif entry.away < EARNED_WITHIN then 2 else 1
		if level == 3 and whole == 0 and collections < HINTS and (Shells.earned(entry.creature.part:GetAttribute("ItemId") :: string) or 0) >= 1 then
			level = 4
		end
		local box, lift = nil, 0
		while level > 0 and not box do
			box, lift = fits(level, if level >= 3 then 0 else LIFT_MOST)
			level -= if box then 0 else 1
		end
		if box then
			label.lift = lift
			table.insert(taken, box)
			shown += 1
			whole += if level >= 3 then 1 else 0
		end
		label.level = level
	end
end

function CreatureView.labelScale(away: number): number
	return math.clamp(1.12 - away / 150, 0.72, 1)
end

-- The server's part for one creature, and where its body is now.
function CreatureView.find(id: string): (BasePart?, Vector3?)
	for part, creature in living do
		if part:GetAttribute("ItemId") == id then
			return creature.part, creature.model:GetPivot().Position
		end
	end
	return nil, nil
end

function CreatureView.cheer(part: BasePart)
	local creature = living[part]
	if creature then
		creature.cheered = os.clock()
		collections += 1
		creature.label.setEarned(Shells.earned(part:GetAttribute("ItemId") :: string) or 0) -- at once, not at its next turn
		creature.label.pop()
	end
end

function CreatureView.update(dt: number)
	frame += 1
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame.Position
	local scale = if UiKit.compact() then 0.88 else 1
	if frame % 8 == 0 then
		rankLabels(camera, scale)
	end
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
		creature.label.update(dt, scale * CreatureView.labelScale(away), calm)
		if (frame + index) % 10 == 0 then
			local near = away < FULL_WITHIN
			creature.bubbles.Enabled = near
			if creature.sparks then
				creature.sparks.Enabled = away < SEEN_WITHIN
			end
			local waiting = if creature.label.level > 0 then Shells.earned(creature.part:GetAttribute("ItemId") :: string) else nil
			if waiting then
				creature.label.setEarned(waiting)
			end
			if creature.prompt then
				creature.prompt.Enabled = not carrying
			end
		end
	end
end

function CreatureView.start()
	ExoticView.start()
	CollectionService:GetInstanceAddedSignal("SeaEggCreature"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("SeaEggCreature"):Connect(remove)
	for _, part in CollectionService:GetTagged("SeaEggCreature") do
		add(part)
	end
end

return CreatureView
