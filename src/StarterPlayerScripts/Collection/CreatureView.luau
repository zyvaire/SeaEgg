--!strict
-- Draws and moves every creature living in a base. The server only says what it is and where it belongs; the
-- swimming is made up on each client. How much of a far one is drawn is up to CreatureDetail.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local CreatureConfig = require(shared:WaitForChild("CreatureConfig"))
local ExoticConfig = require(shared:WaitForChild("ExoticConfig"))
local ItemModels = require(shared:WaitForChild("ItemModels"))
local Items = require(shared:WaitForChild("Items"))
local PlacementRules = require(shared:WaitForChild("PlacementRules"))
local UiKit = require(shared:WaitForChild("UiKit"))
local ExoticView = require(script.Parent:WaitForChild("Exotics"):WaitForChild("ExoticView"))
local CreatureDetail = require(script.Parent:WaitForChild("CreatureDetail"))
local FilmSet = require(script.Parent:WaitForChild("FilmSet"))
local Labels = require(script.Parent.Labels)
local MutationFx = require(script.Parent.MutationFx)
local Shells = require(script.Parent.Shells)

local player = Players.LocalPlayer

local EVERY = { 1, 2, 4 } -- frames between two moves, by stage
local UNSEEN = 8 -- the same while it is out of the picture
local JUDGE = 0.2 -- seconds between two looks at who is drawn
local GONE_IN, BACK_IN = 0.6, 0.45 -- seconds a creature takes to fade away and to come back
-- Labels: everything about the one the diver means, the name and what is waiting for a few close by, only the name for a few
-- farther out, nothing for the rest. Aiming at any creature brings its whole label.
local TARGET_WITHIN, TARGET_ASIDE = 75, 0.24 -- studs, and radians from the mouse or the middle of the view
local CLOSE_WITHIN, NAME_WITHIN = 34, 70
local CLOSE_MOST, NAME_MOST = 2, 3
local CLOSE_MOST_SMALL, NAME_MOST_SMALL = 1, 1 -- on a phone
local SIGHT_MOST = 12 -- looks per ranking at whether a cliff is in between
local HINTS = 3 -- collections after which nobody needs telling how
local LIFT_MOST = 110 -- pixels a name may move up to stay clear of its neighbours
local TARGET_LIFT = 280 -- the same for the whole label of the one meant, which may have to clear the diver
local CHEER_FOR = 0.9
local EDGE = 4 -- pixels between a label and the edge of the screen, and between two labels
local FOLLOW_MOST = 90 -- pixels a creature may be past the top or bottom of the screen and keep its label in sight
local FOCUS = 0.1 -- seconds between two looks at which creature the player means
local LIFTED = 0.7 -- how see-through a creature is while its owner looks for another spot for it
local REST = 0.5 -- seconds before a label that found no room is tried again

type Living = {
	part: BasePart,
	model: Model,
	label: Labels.Label,
	bubbles: ParticleEmitter,
	sparks: ParticleEmitter?,
	prompt: ProximityPrompt?,
	motion: CreatureConfig.Motion,
	home: CFrame, -- its middle, facing the way it was placed
	homeFloor: number, -- the sand there
	reach: number, -- how far it may stray without touching anything
	offset: Vector3, -- flat, from home
	velocity: Vector3,
	heading: number, -- radians
	bank: number,
	target: Vector3,
	nextTrip: number,
	phase: number,
	beat: number, -- its own pace and place in rising and sinking, so that neighbours never keep time
	beatFrom: number,
	behind: number, -- time not yet simulated
	cheered: number, -- when it was last collected from
	veil: number, -- 1 while it is faded out of the way of a hatch camera
	giant: boolean,
	contents: Instance?, -- of the reef it lives in
	solid: BasePart?, -- its body, when that is all there is of it: then it can be moved together with the others
	stand: BasePart?, -- its lighter art, drawn in place of `solid` from afar; see ItemModels.shape
	stands: { [string]: BasePart },
	shape: string, -- which art is drawn now
	stage: number, -- 1 Near, 2 Medium, 3 Far; see CreatureDetail
	gone: number, -- how far it has faded for being Very far: 0 there, 1 not drawn
	clear: number, -- how see-through its parts were made last
	sparkles: number, -- its full rate
	view: CreatureDetail.Candidate,
	resting: number, -- its label found no room; not before then
}

local CreatureView = {}
CreatureView.onMove = nil :: ((part: BasePart) -> ())? -- its owner wants to move it

local living: { [Instance]: Living } = {}
local grounds: { [Instance]: PlacementRules.Ground } = {}
local frame = 0
local collections = 0
local focused: Living? = nil -- the one its owner means now
local holding = false -- its prompt is being held, so it must not change hands
local lifted: string? = nil -- the one being moved
CreatureView.placing = false -- a preview is out
CreatureView.atStation = false -- its prompt comes first
local target: Living? = nil -- the one with the whole label, anybody's
local quiet: { { at: Vector3, till: number } } = {} -- places where something else is to be looked at

------------------------------------------------------------------ room to move
-- Neighbours share the space between them, so their paths can never cross. Out on a trip a creature turns every way, so its
-- longer side counts here. One with close neighbours stays where it is.
local function halfOf(part: BasePart): number
	return math.max(Items.body("Creature", part:GetAttribute("Species") :: string, part:GetAttribute("Size") :: string))
end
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
		local radius = halfOf(creature.part)
		local reach = PlacementRules.clearance(ground, x, z, {}) - radius
		for _, other in here do
			if other ~= creature then
				local gap = (other.home.Position - creature.home.Position) * Vector3.new(1, 0, 1)
				reach = math.min(reach, (gap.Magnitude - radius - halfOf(other.part)) / 2)
			end
		end
		creature.reach = math.clamp(reach, 0, creature.motion.wander)
	end
end

------------------------------------------------------------------ adding and removing
local function yawOf(cf: CFrame): number
	return math.atan2(-cf.LookVector.X, -cf.LookVector.Z)
end

-- Its owner gave it another spot. It is there at once, where the preview was.
local function rehome(creature: Living)
	local home = creature.part.CFrame + Vector3.yAxis * (creature.home.Position.Y - creature.homeFloor)
	creature.home, creature.homeFloor = home, creature.part.Position.Y
	creature.offset, creature.velocity, creature.target = Vector3.zero, Vector3.zero, Vector3.zero
	creature.heading = yawOf(home)
	creature.nextTrip = os.clock() + 1 + math.random() * 2
	creature.model:PivotTo(home)
	if creature.contents then
		shareSpace(creature.contents)
	end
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
		pick.ActionText = "Move"
		pick.Enabled = false -- until it is the one its owner means
		pick.HoldDuration = 0.3
		pick.MaxActivationDistance = 28 + body.Size.X / 2 -- only one prompt shows, so a long reach is no clutter
		pick.RequiresLineOfSight = false
		pick.KeyboardKeyCode = Enum.KeyCode.E
		pick.GamepadKeyCode = Enum.KeyCode.ButtonY
		pick.ObjectText = Items.creatureName(read("Species"), read("Mutation"))
		pick.Style = Enum.ProximityPromptStyle.Custom -- drawn by PromptView
		pick.PromptButtonHoldBegan:Connect(function()
			holding = true
		end)
		pick.PromptButtonHoldEnded:Connect(function()
			holding = false
		end)
		pick.Triggered:Connect(function()
			if CreatureView.onMove then
				CreatureView.onMove(part)
			end
		end)
		pick.Parent = body
		prompt = pick
	end

	local sparks = if giant then nil else MutationFx.apply(model, read("Mutation"), 1)
	local pieces = 0
	for _, piece in model:GetDescendants() do
		pieces += if piece:IsA("BasePart") then 1 else 0
	end
	living[part] = {
		part = part,
		contents = part.Parent,
		solid = if pieces == 1 and not giant then body else nil,
		stands = {},
		shape = "",
		stage = 0,
		gone = 0,
		clear = 0,
		sparkles = if sparks then sparks.Rate else 0,
		view = { away = 0, long = math.max(body.Size.X, body.Size.Y, body.Size.Z), giant = false, own = read("Owner") == player.UserId, inView = true, drawn = true, rank = 0 },
		model = model,
		label = Labels.creature(body, {
			species = read("Species"), rarity = read("Rarity"), mutation = read("Mutation"),
			size = read("Size"), weight = read("Weight") or 0, income = read("Income"), own = read("Owner") == player.UserId,
		}, body.Size.Y / 2 + 0.6, TARGET_WITHIN + 20),
		bubbles = bubbles,
		sparks = sparks,
		prompt = prompt,
		motion = motion,
		home = home,
		homeFloor = part.Position.Y,
		reach = 0,
		offset = Vector3.zero,
		velocity = Vector3.zero,
		heading = yawOf(home),
		bank = 0,
		target = Vector3.zero,
		nextTrip = os.clock() + 1 + math.random() * 2,
		phase = math.random() * 10,
		beat = 1.3 + math.random() * 0.4,
		beatFrom = math.random() * 2 * math.pi,
		behind = 0,
		cheered = -10,
		resting = 0,
		veil = 0,
		giant = giant,
	}
	local mine = living[part]
	part:GetPropertyChangedSignal("CFrame"):Connect(function()
		if living[part] == mine then
			rehome(mine)
		end
	end)
	shareSpace(part.Parent :: Instance)
end

local function remove(part: Instance)
	local creature = living[part]
	if creature then
		living[part] = nil
		if creature == focused then
			focused, holding = nil, false
		end
		if creature == target then
			target = nil
		end
		creature.label.gui:Destroy()
		creature.model:Destroy()
		for _, stand in creature.stands do
			stand:Destroy()
		end
		if creature.contents then -- its neighbours get the space
			task.defer(shareSpace, creature.contents)
		end
	end
end

------------------------------------------------------------------ swimming
-- Bodies made of one part are moved all together at the end of the frame. The lists are reused.
local moving: { BasePart }, places: { CFrame } = {}, {}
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
	local wave = now * creature.beat + creature.beatFrom
	local bob = if calm then 0 else math.sin(wave) * motion.bob
	local nose = if calm then 0 else math.cos(wave) * 0.05
	local joy = (now - creature.cheered) / CHEER_FOR
	if joy < 1 and not calm then -- a little hop and a wriggle
		local fade = (1 - joy) ^ 2
		bob += math.sin(math.min(1, joy * 1.6) * math.pi) * 0.9
		sway += math.sin(joy * 26) * math.rad(13) * fade
		nose += math.sin(joy * math.pi * 2) * 0.2 * fade
	end
	local at = CFrame.new(creature.home.Position + creature.offset + Vector3.yAxis * bob)
		* CFrame.Angles(0, creature.heading + sway, 0)
		* CFrame.Angles(nose, 0, creature.bank - sway * 0.5)
	if creature.solid then
		table.insert(moving, creature.solid)
		table.insert(places, at)
		if creature.stand then
			table.insert(moving, creature.stand)
			table.insert(places, at)
		end
	else
		creature.model:PivotTo(at)
	end
end

------------------------------------------------------------------ how much is drawn
local function paint(creature: Living, clear: number)
	creature.clear = clear
	if creature.solid then
		local stand = creature.stand
		creature.solid.LocalTransparencyModifier = if stand then 1 else clear
		if stand then
			stand.LocalTransparencyModifier = clear
		end
		return
	end
	for _, part in creature.model:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = clear
		end
	end
end

-- Puts lighter art in the place of the usual one, or takes it away again. The usual body stays, unseen, for the label and prompt.
local function reshape(creature: Living)
	local species = creature.part:GetAttribute("Species") :: string
	local solid, shape = creature.solid, ItemModels.shape(species, creature.stage)
	if not solid or shape == creature.shape then
		return
	end
	if creature.stand then
		creature.stand.Parent = nil
	end
	creature.shape, creature.stand = shape, nil
	if shape ~= "" then
		local stand = creature.stands[shape]
		if not stand then
			local model = ItemModels.creature(species, creature.part:GetAttribute("Size") :: string, creature.part:GetAttribute("Mutation") :: string, shape)
			stand = model.PrimaryPart :: BasePart
			stand.Parent = nil
			model:Destroy()
			creature.stands[shape] = stand
		end
		stand.CFrame = solid.CFrame
		stand.Parent = creature.model
		creature.stand = stand
	end
	paint(creature, creature.clear)
end

local crowd: { CreatureDetail.Candidate } = {}
local judged = 0
local function judge(camera: Camera, filming: boolean)
	local view = camera.CFrame
	local edge = math.tan(math.rad(camera.FieldOfView / 2)) * camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
	local level = CreatureDetail.level()
	table.clear(crowd)
	for _, creature in living do
		local at, one = creature.home.Position + creature.offset, creature.view
		one.away = (at - view.Position).Magnitude
		one.inView = CreatureDetail.inView(view, edge, at, one.long)
		local stage = CreatureDetail.stage(level, one.away, creature.stage)
		if stage ~= creature.stage then
			creature.stage = stage
			reshape(creature)
			local drawn = creature.stand or creature.solid
			if drawn then
				drawn.CastShadow = stage < 3
			end
			if creature.sparks then
				creature.sparks.Rate = creature.sparkles * (if stage == 1 then 1 else 0.5)
			end
		end
		if not creature.giant then
			CreatureDetail.rank(one)
			table.insert(crowd, one)
		end
	end
	CreatureDetail.choose(level, crowd)
	if filming then
		return
	end
	-- A hatch hides things on this screen and puts back what it found, which may be out of date by then.
	for _, creature in living do
		local body = creature.stand or creature.solid
		if body and body.LocalTransparencyModifier ~= creature.clear then
			creature.clear = body.LocalTransparencyModifier
		end
	end
end

-- For tests and reviews: how many creatures are at each stage now, and how many are not drawn.
function CreatureView.census(): { near: number, medium: number, far: number, hidden: number }
	local count = { near = 0, medium = 0, far = 0, hidden = 0 }
	for _, creature in living do
		if not creature.giant then
			local key = if creature.gone >= 1 then "hidden" elseif creature.stage == 1 then "near" elseif creature.stage == 2 then "medium" else "far"
			count[key] += 1
		end
	end
	return count
end

-- A small one swimming across a hatch being filmed fades on this screen until the camera is done. ExoticView does the giants.
local function veil(creature: Living, dt: number, filming: boolean)
	local size = (creature.model.PrimaryPart :: BasePart).Size.Magnitude / 2
	local goal = if filming and not creature.giant and FilmSet.hides(creature.model:GetPivot().Position, size) then 1 else 0
	if creature.veil == goal then
		return
	end
	creature.veil += math.clamp(goal - creature.veil, -dt / 0.6, dt / 0.35)
	if goal == 1 then
		creature.bubbles.Enabled = false
		if creature.sparks then
			creature.sparks.Enabled = false
		end
	end
end

------------------------------------------------------------------ the one its owner means
-- In a crowd many of the player's own creatures are in reach at once. Only one has a prompt: the one under the mouse, or in
-- the middle of the view, among those near the diver.
local looked = 0
local function aiming(camera: Camera): Ray
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		return camera:ViewportPointToRay(mouse.X, mouse.Y)
	end
	return Ray.new(camera.CFrame.Position, camera.CFrame.LookVector)
end

local function focus(camera: Camera)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local best: Living?, least = nil, math.huge
	-- A phone has no room for this prompt next to the buttons for placing.
	local crowded = CreatureView.placing and UserInputService.PreferredInput == Enum.PreferredInput.Touch
	if root and not lifted and not crowded and not CreatureView.atStation and not player:GetAttribute("CarriedEgg") then
		local ray = aiming(camera)
		for _, creature in living do
			local prompt = creature.prompt
			if prompt then
				local at = creature.model:GetPivot().Position
				local away = (at - root.Position).Magnitude
				if away <= prompt.MaxActivationDistance then
					local aside = math.acos(math.clamp(ray.Direction.Unit:Dot((at - ray.Origin).Unit), -1, 1))
					local score = aside * 40 + away * 0.35 - (if creature == focused then 2.5 else 0)
					if score < least then
						best, least = creature, score
					end
				end
			end
		end
	end
	if best == focused or holding then
		return
	end
	local before = focused
	focused = best
	if before and before.prompt then
		before.prompt.Enabled = false
	end
	if best and best.prompt then
		best.prompt.Enabled = true
	end
end

-- While it is being moved the creature itself stays faintly in its old place. nil when that is over.
function CreatureView.lift(id: string?)
	lifted = id
end

function CreatureView.focused(): string?
	return if focused then focused.part:GetAttribute("ItemId") :: string else nil
end

------------------------------------------------------------------ labels
-- The one being looked at gets the whole label. One that would cover a more important label shrinks to its name, then moves up
-- until it is clear. Only one with no room at all is left out. The same goes for the
-- buttons and counters on the screen.
local blocked: { Rect } = {} -- the controls, a little wider than they are
local queue: { Living } = {} -- the labels in sight, most important first

local function crossing(box: Rect, taken: { Rect }): Rect?
	for _, other in taken do
		if box.Min.X < other.Max.X and box.Max.X > other.Min.X and box.Min.Y < other.Max.Y and box.Max.Y > other.Min.Y then
			return other
		end
	end
	return nil
end

-- Where a label of this size can go: whole on the screen and clear of everything in `taken`. `x` and `y` are the middle
-- of its lower edge. Gives nil when it would have to rise more than `most`, or past the top.
local function room(view: Vector2, x: number, y: number, width: number, height: number, most: number, taken: { Rect }): Rect?
	local half = width / 2
	if x < -half or x > view.X + half or y < -FOLLOW_MOST or y - height > view.Y + FOLLOW_MOST or width > view.X - 2 * EDGE then
		return nil -- its creature is out of sight
	end
	local middle = math.clamp(x, half + EDGE, view.X - half - EDGE)
	local bottom = math.clamp(y, math.min(height + EDGE, view.Y - EDGE), view.Y - EDGE)
	local start = bottom
	for _ = 1, #taken + 1 do
		local box = Rect.new(middle - half, bottom - height, middle + half, bottom)
		local blocker = crossing(box, taken)
		if not blocker then
			return if box.Min.Y >= EDGE - 0.01 then box else nil
		end
		bottom = blocker.Min.Y - EDGE -- just above it, and look again
		if start - bottom > most then
			return nil
		end
	end
	return nil
end

-- Whether a cliff or a fence is between the eye and a place. Fish, plants and divers do not count.
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude
sight.RespectCanCollide = true
local function hidden(eye: Vector3, at: Vector3): boolean
	return workspace:Raycast(eye, at - eye, sight) ~= nil
end

local function hushed(at: Vector3): boolean
	for _, place in quiet do
		if (at - place.at).Magnitude < 45 then
			return true
		end
	end
	return false
end

-- The one meant most, of anybody's. The one with the prompt if nothing is aimed at.
local function aimedAt(camera: Camera): Living?
	local ray = aiming(camera)
	local way = ray.Direction.Unit
	local best, least = nil :: Living?, math.huge
	for _, creature in living do
		local gap = creature.model:GetPivot().Position - ray.Origin
		local away = gap.Magnitude
		if away < TARGET_WITHIN and away > 1 then
			local aside = math.acos(math.clamp(way:Dot(gap.Unit), -1, 1))
			local score = aside * 40 + away * 0.35 - (if creature == target then 2.5 else 0)
			if score < least and aside < TARGET_ASIDE + creature.view.long / 2 / away then
				best, least = creature, score
			end
		end
	end
	return best or focused
end

local function rankLabels(camera: Camera, scale: number)
	local eye = camera.CFrame
	local ranked = {}
	local now = os.clock()
	for i = #quiet, 1, -1 do
		if now > quiet[i].till then
			table.remove(quiet, i)
		end
	end
	if CreatureView.placing then -- the one being placed is what matters
		target = nil
		table.clear(queue)
		for _, creature in living do
			creature.label.level = 0
		end
		return
	end
	target = aimedAt(camera)
	for _, creature in living do
		local body = creature.model:GetPivot().Position
		local gap = body - eye.Position
		local away = gap.Magnitude
		local facing = if away > 1 then gap.Unit:Dot(eye.LookVector) else 1
		local within = if creature == target then TARGET_WITHIN + 20 else NAME_WITHIN * (if creature.label.level > 0 then 1.08 else 1)
		if away < within and facing > 0.2 and now >= creature.resting and not hushed(body) then
			-- One that has a label keeps it unless another is clearly closer, so they do not take turns.
			local rank = if creature == target then 0 else away * (2.2 - 1.2 * facing) * (if creature.label.level > 0 then 0.85 else 1)
			table.insert(ranked, { creature = creature, rank = rank, away = away, at = body })
		else
			creature.label.level = 0
		end
	end
	table.sort(ranked, function(a, b)
		return a.rank < b.rank
	end)
	table.clear(queue)
	local taken = table.clone(blocked)
	local small = UiKit.compact()
	local names, closest = if small then NAME_MOST_SMALL else NAME_MOST, if small then CLOSE_MOST_SMALL else CLOSE_MOST
	local close, named, looks, view = 0, 0, 0, camera.ViewportSize
	-- The diver keeps clear too.
	local character = player.Character
	sight.FilterDescendantsInstances = if character then { character } else {}
	if character then
		local middle = character:GetPivot().Position
		local top, bottom = camera:WorldToViewportPoint(middle + Vector3.yAxis * 2.2), camera:WorldToViewportPoint(middle - Vector3.yAxis * 2.2)
		if top.Z > 1 then
			local half = math.abs(bottom.Y - top.Y) * 0.45
			table.insert(taken, Rect.new(top.X - half, math.min(top.Y, bottom.Y), top.X + half, math.max(top.Y, bottom.Y)))
		end
	end
	for _, entry in ranked do
		local label = entry.creature.label
		local top = camera:WorldToViewportPoint(entry.at + label.gui.StudsOffsetWorldSpace)
		local size = scale * CreatureView.labelScale(entry.away)
		local function fits(level: number, most: number): Rect?
			return room(view, top.X, top.Y, label.width(level) * size, label.height(level) * size, most, taken)
		end
		local mine = entry.creature == target
		local level = if mine then 3 elseif entry.away < CLOSE_WITHIN and close < closest then 2 elseif named < names then 1 else 0
		if level > 0 and not mine then
			looks += 1
			if looks > SIGHT_MOST or hidden(eye.Position, entry.at + label.gui.StudsOffsetWorldSpace) then
				level = 0
			end
		end
		if level == 3 and collections < HINTS and (Shells.earned(entry.creature.part:GetAttribute("ItemId") :: string) or 0) >= 1 then
			level = 4
		end
		local box: Rect? = nil
		while level > 0 and not box do
			box = fits(level, if mine then TARGET_LIFT else LIFT_MOST)
			level -= if box then 0 else 1
		end
		if box then
			label.slide, label.lift = (box.Min.X + box.Max.X) / 2 - top.X, top.Y - box.Max.Y
			table.insert(queue, entry.creature)
			table.insert(taken, box)
			close += if level == 2 then 1 else 0
			named += if level == 1 then 1 else 0
		end
		label.level = level
	end
end

-- Every frame, with the labels as they are drawn right now: while they fold open, slide or follow their creatures, the
-- less important one makes way at once, and one with nowhere to go disappears instead of covering something.
local function keepApart(camera: Camera)
	local view = camera.ViewportSize
	local taken = table.clone(blocked)
	local function place(creature: Living)
		local label = creature.label
		local width, height = label.size()
		if height <= 0 then
			return
		end
		local at = camera:WorldToViewportPoint(creature.model:GetPivot().Position + label.gui.StudsOffsetWorldSpace)
		local slide, lift = label.at()
		local box = if at.Z > 0 then room(view, at.X + slide, at.Y - lift, width, height, if creature == target then TARGET_LIFT else LIFT_MOST, taken) else nil
		if box then
			label.move((box.Min.X + box.Max.X) / 2 - at.X, at.Y - box.Max.Y)
			table.insert(taken, box)
		else
			label.hide()
			creature.resting = os.clock() + REST
		end
	end
	for _, creature in queue do
		if creature.label.level > 0 and living[creature.part] then
			place(creature)
		end
	end
	for _, creature in living do -- the ones folding away
		if creature.label.level == 0 and creature.label.gui.Enabled then
			place(creature)
		end
	end
end

-- No names near this place for a while: an egg is opening there.
function CreatureView.hush(at: Vector3, seconds: number)
	table.insert(quiet, { at = at, till = os.clock() + seconds })
end

-- For tests and reviews: how many labels are out, by how much they say.
function CreatureView.labels(): { [number]: number }
	local count = { [1] = 0, [2] = 0, [3] = 0, [4] = 0 }
	for _, creature in living do
		if creature.label.level > 0 then
			count[creature.label.level] += 1
		end
	end
	return count
end

function CreatureView.labelScale(away: number): number
	return math.clamp(1.12 - away / 150, if UiKit.compact() then 0.86 else 0.72, 1) -- a phone has fewer, not smaller ones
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
	table.clear(blocked)
	for _, control in UiKit.controls() do
		table.insert(blocked, Rect.new(control.Min - Vector2.one * EDGE, control.Max + Vector2.one * EDGE))
	end
	local filming = FilmSet.filming()
	if filming then -- no names over a hatch
		table.clear(queue)
		for _, creature in living do
			if creature.label.gui.Enabled then
				creature.label.hide()
			end
			creature.label.level = 0
		end
	elseif frame % 8 == 0 then
		rankLabels(camera, scale)
	end
	local now = os.clock()
	if now - judged > JUDGE then
		judged = now
		judge(camera, filming)
	end
	if now - looked > FOCUS then
		looked = now
		focus(camera)
	end
	table.clear(moving)
	table.clear(places)
	local calm = GuiService.ReducedMotionEnabled
	local index = 0
	for _, creature in living do
		index += 1
		creature.behind = math.min(creature.behind + dt, 0.2)
		local away = (creature.home.Position - eye).Magnitude
		local seen = creature.view
		if not creature.giant then
			local goal = if seen.drawn then 0 else 1
			if creature.gone ~= goal then
				-- Out of the picture there is nothing to fade.
				creature.gone = if seen.inView then creature.gone + math.clamp(goal - creature.gone, -dt / BACK_IN, dt / GONE_IN) else goal
			end
			if creature.gone < 1 and (frame + index) % (if seen.inView or away < 30 then EVERY[math.max(1, creature.stage)] else UNSEEN) == 0 then
				swim(creature, creature.behind, now, calm)
				creature.behind = 0
			end
			if filming or creature.veil > 0 then
				veil(creature, dt, filming)
			end
			local clear = math.max(creature.gone, creature.veil, if lifted and creature.part:GetAttribute("ItemId") == lifted then LIFTED else 0)
			if clear ~= creature.clear then
				paint(creature, clear)
			end
		end
		if creature.label.level > 0 or creature.label.gui.Enabled then
			creature.label.update(dt, scale * CreatureView.labelScale(away), calm)
		end
		if (frame + index) % 10 == 0 and creature.veil == 0 then
			local bubbling = creature.stage == 1 and creature.gone == 0 and not creature.giant
			if creature.bubbles.Enabled ~= bubbling then
				creature.bubbles.Enabled = bubbling
			end
			local sparks, sparkling = creature.sparks, creature.stage <= 2 and creature.gone == 0
			if sparks and sparks.Enabled ~= sparkling then
				sparks.Enabled = sparkling
			end
			local waiting = if creature.label.level > 0 then Shells.earned(creature.part:GetAttribute("ItemId") :: string) else nil
			if waiting then
				creature.label.setEarned(waiting)
			end
		end
	end
	if #moving > 0 then
		workspace:BulkMoveTo(moving, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
	keepApart(camera)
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
