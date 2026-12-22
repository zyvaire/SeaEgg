--!strict
-- Stealing, carrying, losing and delivering eggs. The server decides everything here; clients only send
-- "drop my egg" and hold prompts. Egg states never change across a yield, so two players cannot claim one.
-- Clients read the results from Player attributes: CarriedEgg (its name), CarrySafe, and SwimSpeedMultiplier.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("EggConfig"))
local SwimConfig = require(shared:WaitForChild("SwimConfig"))
local BaseService = require(script.Parent.BaseService)
local BaseStations = require(script.Parent.BaseStations)
local GuardianBrain = require(script.Parent.GuardianBrain)

type Egg = { model: Model, home: Instance, at: Vector3, prompt: ProximityPrompt, inNest: boolean, nest: Nest }
type Nest = { kind: Config.Nest, brain: GuardianBrain.GuardianBrain, eggs: { Egg }, thief: Player? }
type Carry = {
	player: Player,
	egg: Egg,
	character: Model,
	root: BasePart,
	shown: Model,
	since: number,
	safe: boolean,
	speedBefore: any,
	last: Vector3,
	allowance: number,
	checkedAt: number,
	connections: { RBXScriptConnection },
}
export type Stored = { eggName: string, rarity: string, deliveredAt: number }

local EggService = {}

local nests: { Nest } = {}
local carries: { [Player]: Carry } = {}
local stored: { [BaseService.Base]: Stored } = {} -- what is in each clam, for this server session only
local clamPrompts: { [BaseService.Base]: ProximityPrompt } = {}
local holding: { [Player]: { prompt: ProximityPrompt, at: number } } = {}
local events: RemoteEvent

function EggService.getStored(base: BaseService.Base): Stored?
	return stored[base]
end

local function say(player: Player, kind: string, detail: any?)
	if player.Parent == Players then
		events:FireClient(player, kind, detail)
	end
end

local function burst(at: Vector3, size: number, sound: string)
	events:FireAllClients("Burst", { at = at, size = size, sound = sound })
end

local function living(player: Player): (Model?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return character, root
	end
	return nil, nil
end

------------------------------------------------------------------ prompts
local function addPrompt(parent: Instance, action: string, object: string, hold: number, reach: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = hold
	prompt.MaxActivationDistance = reach
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY -- X is dash
	prompt.PromptButtonHoldBegan:Connect(function(player)
		holding[player] = { prompt = prompt, at = os.clock() }
	end)
	prompt.Parent = parent
	return prompt
end

-- A prompt can be fired without holding it. This checks the hold really took about that long.
local function held(player: Player, prompt: ProximityPrompt): boolean
	local hold = holding[player]
	holding[player] = nil
	return hold ~= nil and hold.prompt == prompt and os.clock() - hold.at >= prompt.HoldDuration * 0.6
end

local function refreshNest(nest: Nest)
	local open = nest.brain:isAsleep() and nest.thief == nil
	for _, egg in nest.eggs do
		egg.prompt.Enabled = open and egg.inNest
	end
end

local function refreshClam(base: BaseService.Base)
	local prompt = clamPrompts[base]
	local carry = base.owner and carries[base.owner]
	prompt.Enabled = carry ~= nil and carry.safe
	prompt.ActionText = if stored[base] then "Clam is full" else "Place Egg"
	prompt.ObjectText = if carry then carry.egg.nest.kind.eggName else ""
end

------------------------------------------------------------------ carrying
local function carriedCopy(egg: Egg, character: Model, root: BasePart): Model
	local copy = egg.model:Clone()
	copy.Name = "CarriedEgg"
	for _, item in copy:GetDescendants() do
		if item:IsA("ProximityPrompt") then
			item:Destroy()
		end
	end
	copy:ScaleTo(copy:GetScale() * Config.CarryHeight / copy:GetExtentsSize().Y)
	local torso = character:FindFirstChild("UpperTorso")
	local holder = if torso and torso:IsA("BasePart") then torso else root
	for _, part in copy:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			part.Massless = true
			part.CFrame = holder.CFrame * Config.CarryOffset
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = holder, part
			weld.Parent = part
			part.Anchored = false
		end
	end
	copy.Parent = character
	return copy
end

local function putBack(egg: Egg)
	egg.inNest = true
	egg.model.Parent = egg.home
	refreshNest(egg.nest)
end

-- Ends a carry for any reason and gives the diver their speed back. Safe to call once per carry.
local function endCarry(carry: Carry)
	carries[carry.player] = nil
	for _, connection in carry.connections do
		connection:Disconnect()
	end
	carry.shown:Destroy()
	carry.player:SetAttribute(SwimConfig.MultiplierAttribute, carry.speedBefore)
	carry.player:SetAttribute("CarrySafe", nil)
	carry.player:SetAttribute("CarriedEgg", nil)
	local nest = carry.egg.nest
	if nest.thief == carry.player then
		nest.thief = nil
		nest.brain:release()
	end
	local base = BaseService.getBase(carry.player)
	if base then
		refreshClam(base)
	end
end

-- The egg goes home to its nest. `reason` is what the player is told: Dropped, Caught, Lost or TooFast.
local function lose(player: Player, reason: string)
	local carry = carries[player]
	if not carry then
		return
	end
	local at = if carry.root.Parent then carry.root.Position else carry.last
	endCarry(carry)
	putBack(carry.egg)
	burst(at, if reason == "Caught" then 3 else 1.4, if reason == "Caught" then "Caught" else "Drop")
	say(player, reason)
end

local function catch(player: Player)
	local carry = carries[player]
	if not carry then
		return
	end
	local character = carry.character
	lose(player, "Caught")
	task.delay(Config.CatchPause, function()
		local base = BaseService.getBase(player)
		if base and player.Character == character and living(player) then
			for _, part in character:GetDescendants() do
				if part:IsA("BasePart") then
					part.AssemblyLinearVelocity = Vector3.zero
				end
			end
			character:PivotTo(base.spawn.CFrame * CFrame.new(0, 3.6, 0))
		end
	end)
end

local function steal(player: Player, egg: Egg)
	local nest = egg.nest
	local base = BaseService.getBase(player)
	local character, root = living(player)
	if carries[player] then
		return say(player, "Refused", "You can only carry one egg")
	elseif not base then
		return say(player, "Refused", "You need a reef of your own first")
	elseif not character or not root then
		return
	elseif not egg.inNest or nest.thief or not nest.brain:isAsleep() then
		return say(player, "Refused", "King Puffer is awake. Wait for it to sleep")
	elseif (root.Position - egg.at).Magnitude > Config.StealReach + Config.ReachSlack then
		return say(player, "Refused", "Swim closer to the egg")
	end
	-- Claimed from here on. Nothing above or below yields.
	egg.inNest = false
	nest.thief = player
	egg.model.Parent = nil
	local before = player:GetAttribute(SwimConfig.MultiplierAttribute)
	local now = os.clock()
	local carry: Carry = {
		player = player,
		egg = egg,
		character = character,
		root = root,
		shown = carriedCopy(egg, character, root),
		since = now,
		safe = false,
		speedBefore = before,
		last = root.Position,
		allowance = Config.PlausibleBurst,
		checkedAt = now,
		connections = {},
	}
	carries[player] = carry
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	table.insert(carry.connections, humanoid.Died:Connect(function()
		lose(player, "Lost")
	end))
	table.insert(carry.connections, player.CharacterRemoving:Connect(function()
		lose(player, "Lost")
	end))
	player:SetAttribute(SwimConfig.MultiplierAttribute, (if type(before) == "number" then before else SwimConfig.DefaultMultiplier) * Config.CarrySpeed)
	player:SetAttribute("CarrySafe", false)
	player:SetAttribute("CarriedEgg", nest.kind.eggName)
	nest.brain:provoke(player, root)
	refreshNest(nest)
	burst(egg.at, 1.6, "Pickup")
	say(player, "Stolen", if stored[base] then "Your clam is already full" else nil)
end

local function deliver(player: Player, base: BaseService.Base)
	local carry = carries[player]
	local _, root = living(player)
	local anchor = base.stations.Incubator
	if not carry or not carry.safe or not root or base.owner ~= player then
		return
	elseif stored[base] then
		return say(player, "Refused", "Your clam is already full")
	elseif not BaseStations.canUse(player, base, "Incubator") or math.abs(root.Position.Y - anchor.WorldPosition.Y) > 24 then
		return say(player, "Refused", "Swim closer to your clam")
	end
	local egg = carry.egg
	stored[base] = { eggName = egg.nest.kind.eggName, rarity = egg.nest.kind.rarity, deliveredAt = os.time() }
	endCarry(carry)
	local shown = egg.model:Clone()
	shown.Name = "IncubatorEgg"
	for _, item in shown:GetDescendants() do
		if item:IsA("ProximityPrompt") then
			item:Destroy()
		end
	end
	shown:PivotTo(anchor.WorldCFrame * CFrame.new(0, 4.6, -0.9))
	shown.Parent = base.contents
	burst(shown:GetPivot().Position + Vector3.yAxis * 2, 1.6, "Deliver")
	say(player, "Delivered")
	task.delay(Config.RespawnTime, putBack, egg)
end

------------------------------------------------------------------ every step
-- False when the carrier moved farther than swimming and dashing allow, such as a teleport.
local function plausible(carry: Carry, now: number): boolean
	local elapsed = now - carry.checkedAt
	if elapsed < Config.CheckEvery then
		return true
	end
	local at = carry.root.Position
	carry.allowance = math.min(Config.PlausibleBurst, carry.allowance + elapsed * Config.PlausibleSpeed) - (at - carry.last).Magnitude
	carry.last = at
	carry.checkedAt = now
	return carry.allowance >= 0
end

local function step(dt: number)
	local now = os.clock()
	for player, carry in carries do
		if not carry.root.Parent then
			lose(player, "Lost")
		elseif not plausible(carry, now) then
			lose(player, "TooFast")
		elseif now - carry.since > (if carry.safe then Config.InsideLimit else Config.OutsideLimit) then
			lose(player, "Lost")
		elseif not carry.safe and carry.root.Position.Z < Config.SafeZ then
			carry.safe = true
			carry.since = now
			local nest = carry.egg.nest
			nest.thief = nil
			nest.brain:release()
			player:SetAttribute("CarrySafe", true)
			local base = BaseService.getBase(player)
			if base then
				refreshClam(base)
			end
			say(player, "Safe")
		end
	end
	for _, nest in nests do
		local asleep = nest.brain:isAsleep()
		nest.brain:step(dt)
		if nest.brain:isAsleep() ~= asleep then
			refreshNest(nest)
		end
	end
end

------------------------------------------------------------------ setup
local function addNest(anchor: Attachment, solids: { Instance })
	local model = (anchor.Parent :: Instance).Parent :: Instance
	local kind = Config.Nests[(model:GetAttribute("NestKind") or "CoralReef") :: string]
	local nest: Nest
	nest = {
		kind = kind,
		eggs = {},
		thief = nil,
		brain = GuardianBrain.new(anchor, kind.guardian, solids, function()
			if nest.thief then
				catch(nest.thief)
			end
		end),
	}
	local middle = Vector3.zero
	for _, egg in model:GetChildren() do
		if egg:IsA("Model") and string.match(egg.Name, kind.eggPattern) then
			local part = egg:FindFirstChildWhichIsA("BasePart", true) :: BasePart
			local item: Egg = {
				model = egg,
				home = model,
				at = part.Position,
				prompt = addPrompt(part, "Steal Egg", `{kind.eggName} · {kind.rarity}`, Config.StealTime, Config.StealReach),
				inNest = true,
				nest = nest,
			}
			item.prompt.Triggered:Connect(function(player)
				if held(player, item.prompt) then
					steal(player, item)
				end
			end)
			table.insert(nest.eggs, item)
			middle += item.at
		end
	end
	nest.brain.body:SetAttribute("GuardianName", kind.guardian.name)
	nest.brain.body:SetAttribute("NestAt", middle / math.max(1, #nest.eggs))
	table.insert(nests, nest)
	refreshNest(nest)
end

function EggService.start(sanctuary: Instance)
	assert(#nests == 0, "EggService is already running")
	local remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	events = Instance.new("RemoteEvent")
	events.Name = "EggEvent"
	events.Parent = remotes
	local drop = Instance.new("RemoteEvent")
	drop.Name = "DropEgg"
	drop.Parent = remotes
	drop.OnServerEvent:Connect(function(player)
		lose(player, "Dropped") -- does nothing unless they are carrying
	end)

	local solids: { Instance } = { sanctuary }
	local anchors = CollectionService:GetTagged("SeaEggGuardian")
	for _, anchor in anchors do
		local region = anchor:FindFirstAncestorWhichIsA("Model")
		while region and region.Parent ~= workspace do
			region = region:FindFirstAncestorWhichIsA("Model")
		end
		if region and not table.find(solids, region) then
			table.insert(solids, region)
		end
	end
	for _, anchor in anchors do
		addNest(anchor :: Attachment, solids)
	end

	for _, base in BaseService.getBases() do
		local prompt = addPrompt(base.stations.Incubator, "Place Egg", "", Config.DeliverTime, Config.DeliverReach)
		prompt.Name = "PlaceEgg"
		prompt:AddTag("SeaEggClamPrompt")
		prompt.Enabled = false
		clamPrompts[base] = prompt
		prompt.Triggered:Connect(function(player)
			if held(player, prompt) then
				deliver(player, base)
			end
		end)
	end
	BaseService.onReleased(function(base)
		stored[base] = nil -- the clam itself was emptied with base.contents
		refreshClam(base)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lose(player, "Lost")
		holding[player] = nil
	end)
	RunService.Heartbeat:Connect(step)
	remotes.Parent = shared
end

return EggService
