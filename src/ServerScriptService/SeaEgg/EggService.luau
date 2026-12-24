--!strict
-- Stealing, carrying, losing and securing wild eggs. The server decides everything here; clients only send
-- "drop my egg" and hold prompts. Egg states never change across a yield, so two players cannot claim one.
-- Crossing the safe line puts the egg in the thief's inventory. Clients read the results from Player attributes:
-- CarriedEgg (its name), CarriedSize and SwimSpeedMultiplier.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("EggConfig"))
local Items = require(shared:WaitForChild("Items"))
local SizeConfig = require(shared:WaitForChild("SizeConfig"))
local SwimConfig = require(shared:WaitForChild("SwimConfig"))
local BaseService = require(script.Parent.BaseService)
local GuardianBrain = require(script.Parent.GuardianBrain)
local GuideService = require(script.Parent.GuideService)
local HeldItem = require(script.Parent.HeldItem)
local InventoryService = require(script.Parent.InventoryService)
local UpgradeService = require(script.Parent.UpgradeService)
local WildEggs = require(script.Parent.WildEggs)

type Nest = { brain: GuardianBrain.GuardianBrain, eggs: WildEggs.WildEggs, middle: Vector3, thief: Player? }
type Carry = {
	player: Player,
	nest: Nest,
	place: WildEggs.Place,
	egg: Items.Egg,
	character: Model,
	root: BasePart,
	shown: Model?,
	since: number,
	speedBefore: any,
	last: Vector3,
	allowance: number,
	checkedAt: number,
	connections: { RBXScriptConnection },
}

local EggService = {}

local nests: { Nest } = {}
local carries: { [Player]: Carry } = {}
local holding: { [Player]: { prompt: ProximityPrompt, at: number } } = {}
local events: RemoteEvent
local refreshAt = 0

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
	prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by the client's PromptView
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
	nest.eggs.setOpen(nest.brain:isAsleep() and nest.thief == nil)
end

------------------------------------------------------------------ carrying
-- Ends a carry for any reason and gives the diver their speed back. Safe to call once per carry.
local function endCarry(carry: Carry)
	carries[carry.player] = nil
	for _, connection in carry.connections do
		connection:Disconnect()
	end
	if carry.shown then
		carry.shown:Destroy()
	end
	carry.player:SetAttribute(SwimConfig.MultiplierAttribute, carry.speedBefore)
	carry.player:SetAttribute("CarriedSize", nil)
	carry.player:SetAttribute("CarriedEgg", nil)
	carry.nest.thief = nil
	carry.nest.brain:release()
end

-- The egg goes home to its nest. `reason` is what the player is told: Dropped, Caught, Lost or TooFast.
local function lose(player: Player, reason: string)
	local carry = carries[player]
	if not carry then
		return
	end
	local at = if carry.root.Parent then carry.root.Position else carry.last
	endCarry(carry)
	carry.nest.eggs.putBack(carry.place)
	refreshNest(carry.nest)
	burst(at, if reason == "Caught" then 3 else 1.4, if reason == "Caught" then "Caught" else "Drop")
	say(player, reason)
	GuideService.happened(player, "Lost")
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

local function steal(player: Player, nest: Nest, place: WildEggs.Place)
	local base = BaseService.getBase(player)
	local character, root = living(player)
	local egg = place.egg
	if not InventoryService.loaded(player) then
		return -- still behind the loading screen
	elseif carries[player] then
		return say(player, "Refused", "You can only carry one wild egg")
	elseif not base then
		return say(player, "Refused", "You need a reef of your own first")
	elseif not character or not root then
		return
	elseif not egg or not place.model or nest.thief or not nest.brain:isAsleep() then
		return say(player, "Refused", "This nest is guarded. Wait for the guardian to sleep")
	elseif (root.Position - place.at.Position).Magnitude > Config.StealReach + Config.ReachSlack + 4 then
		return say(player, "Refused", "Swim closer to the egg")
	elseif not InventoryService.hasRoom(player) then
		return say(player, "Refused", "Your bag is full. Hatch or place something first")
	end
	-- Claimed from here on. Nothing above or below yields.
	nest.thief = player
	nest.eggs.take(place)
	InventoryService.equip(player, nil) -- both hands are needed
	local before = player:GetAttribute(SwimConfig.MultiplierAttribute)
	local now = os.clock()
	local carry: Carry = {
		player = player,
		nest = nest,
		place = place,
		egg = egg,
		character = character,
		root = root,
		shown = HeldItem.attach(character, egg, "CarriedEgg", place.at),
		since = now,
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
	local speed = UpgradeService.carry(player, if type(before) == "number" then before else SwimConfig.DefaultMultiplier, egg.size, SizeConfig.ById[egg.size].penalty)
	player:SetAttribute(SwimConfig.MultiplierAttribute, speed)
	player:SetAttribute("CarriedSize", egg.size)
	player:SetAttribute("CarriedEgg", Items.eggName(egg.egg))
	nest.brain:provoke(player, root)
	refreshNest(nest)
	burst(place.at.Position, 1.6, "Pickup")
	say(player, "Stolen")
	GuideService.happened(player, "Stolen")
end

-- Past the safe line the egg belongs to the thief for good.
local function secure(carry: Carry)
	local player = carry.player
	endCarry(carry)
	carry.nest.eggs.secured(carry.place)
	refreshNest(carry.nest)
	InventoryService.add(player, carry.egg)
	InventoryService.equip(player, carry.egg.id)
	say(player, "Secured", { name = Items.eggName(carry.egg.egg), size = carry.egg.size })
	GuideService.happened(player, "Secured")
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
		elseif now - carry.since > Config.OutsideLimit then
			lose(player, "Lost")
		elseif carry.root.Position.Z < Config.SafeZ then
			secure(carry)
		end
	end
	for _, nest in nests do
		local asleep = nest.brain:isAsleep()
		nest.brain:step(dt)
		nest.eggs.step(now)
		if nest.brain:isAsleep() ~= asleep then
			refreshNest(nest)
		end
	end
	if workspace:GetServerTimeNow() >= refreshAt then
		refreshAt = workspace:GetServerTimeNow() + Config.RefreshTime
		shared:SetAttribute("EggRefreshAt", refreshAt) -- clients count down to this
		for _, nest in nests do
			nest.eggs.refresh()
			burst(nest.middle, 2, "Drop")
		end
	end
end

------------------------------------------------------------------ setup
local function addNest(anchor: Attachment, solids: { Instance })
	local origin = anchor.Parent :: Instance
	local model = origin.Parent :: Instance
	local kind = Config.Nests[(model:GetAttribute("NestKind") or "CoralReef") :: string]
	local spots: { CFrame } = {}
	local middle = Vector3.zero
	for _, spot in origin:GetChildren() do
		if spot:IsA("Attachment") and string.match(spot.Name, "^EggAnchor%d+$") then
			local turn = #spots * 1.3
			-- A little into the sand, each leaning its own way.
			table.insert(spots, CFrame.new(spot.WorldPosition - Vector3.yAxis * 0.4) * CFrame.Angles(0, turn, 0.05 + #spots % 3 * 0.04))
			middle += spot.WorldPosition
		end
	end
	middle /= math.max(1, #spots)
	local nest: Nest
	nest = {
		middle = middle,
		thief = nil,
		brain = GuardianBrain.new(anchor, kind.guardian, solids, function()
			if nest.thief then
				catch(nest.thief)
			end
		end),
		eggs = WildEggs.new(model, kind.biome, spots, function(place, part)
			local prompt = addPrompt(part, "Steal Egg", "", Config.StealTime, Config.StealReach)
			prompt.Triggered:Connect(function(player)
				if held(player, prompt) then
					steal(player, nest, place)
				end
			end)
			return prompt
		end),
	}
	nest.brain.body:SetAttribute("GuardianName", kind.guardian.name)
	nest.brain.body:SetAttribute("NestAt", middle)
	table.insert(nests, nest)
	refreshNest(nest)
end

function EggService.start(sanctuary: Instance, remotes: Instance): RemoteEvent
	assert(#nests == 0, "EggService is already running")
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
	local cliffs = workspace:FindFirstChild("SeaEggHeartbloom") -- the rock guardians have to swim round
	if cliffs then
		table.insert(solids, cliffs)
	end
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

	refreshAt = workspace:GetServerTimeNow() + Config.RefreshTime
	shared:SetAttribute("EggRefreshAt", refreshAt)
	Players.PlayerRemoving:Connect(function(player)
		lose(player, "Lost")
		holding[player] = nil
	end)
	RunService.Heartbeat:Connect(step)
	return events
end

return EggService
