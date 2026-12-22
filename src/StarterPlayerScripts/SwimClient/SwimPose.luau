--!strict
-- Procedural swim pose for every visible character. Joint transforms do not replicate, so each
-- client poses all divers from their replicated velocity. No animation assets or remotes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Handling = require(script.Parent:WaitForChild("EggHandling"))
local Config = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("SwimConfig"))

type Diver = {
	root: BasePart?,
	humanoid: Humanoid?,
	joints: { [string]: any }, -- AnimationConstraint or Motor6D; both expose Transform
	pitch: number,
	tip: number, -- degrees per second the pitch is changing by
	bank: number, -- radians rolled into a turn, only with something in hand
	effort: number,
	phase: number,
	hold: number, -- 0 to 1, how far the arms have closed round it
	connection: RBXScriptConnection,
}

local SwimPose = {}
local divers: { [Model]: Diver } = {}

local function register(diver: Diver, instance: Instance)
	if instance:IsA("AnimationConstraint") or instance:IsA("Motor6D") then
		diver.joints[instance.Name] = instance
	elseif instance:IsA("Humanoid") then
		diver.humanoid = instance
	elseif instance:IsA("BasePart") and instance.Name == "HumanoidRootPart" then
		diver.root = instance
	elseif instance:IsA("LocalScript") and instance.Name == "Animate" then
		instance.Enabled = false -- walk/idle tracks would only be overwritten below
	end
	Handling.arrived(instance)
end

local function untrack(character: Model)
	local diver = divers[character]
	if diver then
		Handling.clear(character)
		diver.connection:Disconnect()
		divers[character] = nil
	end
end

local function track(character: Model)
	untrack(character)
	local diver: Diver
	diver = {
		root = nil,
		humanoid = nil,
		joints = {},
		pitch = Config.HoverPitch,
		tip = 0,
		bank = 0,
		effort = 0,
		phase = 0,
		hold = 0,
		connection = character.DescendantAdded:Connect(function(instance)
			register(diver, instance)
		end),
	}
	divers[character] = diver
	for _, instance in character:GetDescendants() do
		register(diver, instance)
	end
end

local function set(diver: Diver, name: string, transform: CFrame)
	local joint = diver.joints[name]
	if joint and joint.Parent then
		joint.Transform = transform
	end
end

local function pose(diver: Diver, dt: number)
	local root, humanoid = diver.root, diver.humanoid
	if not root or not humanoid or humanoid.Health <= 0 or not root.Parent then
		return
	end

	local velocity = root.AssemblyLinearVelocity
	local forward = math.clamp((velocity * Vector3.new(1, 0, 1)).Magnitude / Config.Speed, 0, 1)
	local climb = math.clamp(velocity.Y / Config.VerticalSpeed, -1, 1)
	-- With something in hand the diver stays leaning over it, or it would rise into the middle of the view.
	local hover = Config.HoverPitch + (Config.CarryHoverPitch - Config.HoverPitch) * diver.hold
	local targetPitch = math.clamp(
		hover + (Config.CruisePitch - hover) * forward - climb * 28,
		0,
		Config.MaxPitch
	)
	local character = root.Parent :: Model
	local burden = Handling.burden(character) -- a big egg makes the body slower to tip and the kicks longer
	local rush = math.clamp(velocity.Magnitude / Config.Speed - 1, 0, 1) * diver.hold -- dashing with something in hand
	targetPitch += (Config.MaxPitch - targetPitch) * rush * 0.6
	local blend = 1 - math.exp(-8 * dt)
	local rate = 14 - 5 * burden
	local left = math.min(dt, 0.1)
	while left > 0 do -- eases in as well as out, so hover, swim, dive and dash run into each other
		local step = math.min(left, 1 / 90)
		left -= step
		diver.tip += ((targetPitch - diver.pitch) * rate * rate - diver.tip * 2 * rate) * step
		diver.pitch += diver.tip * step
	end
	diver.pitch = math.clamp(diver.pitch, 0, Config.MaxPitch)
	local turn = math.clamp(root.AssemblyAngularVelocity.Y * 0.05, -0.22, 0.22) * forward * diver.hold
	diver.bank += (turn - diver.bank) * (1 - math.exp(-(7 - 3 * burden) * dt))
	diver.effort += (math.clamp(math.max(forward, math.abs(climb)), 0, 1) - diver.effort) * blend
	diver.phase += dt * (2.5 + 9 * diver.effort) * (1 - 0.22 * burden + 0.35 * rush)

	local pitch = math.rad(diver.pitch)
	local effort = diver.effort
	local wave = math.sin(diver.phase)

	-- Pivot the body about the root's centre rather than the hip, so it stays in the hitbox.
	local hip = diver.joints.Root
	if hip and hip.Parent then
		local anchor = if hip:IsA("AnimationConstraint")
			then (if hip.Attachment0 then hip.Attachment0.Position else Vector3.zero)
			else hip.C0.Position
		local rotation = CFrame.Angles(0, 0, diver.bank) * CFrame.Angles(-pitch, 0, 0)
		hip.Transform = CFrame.new(rotation * anchor - anchor) * rotation
	end

	-- Carrying: both arms reach out ahead to the egg and the legs do the work.
	local held = character:FindFirstChild("CarriedEgg") or character:FindFirstChild("HeldItem")
	local carrying = held ~= nil and not Handling.released(held)
	diver.hold += ((if carrying then 1 else 0) - diver.hold) * (1 - math.exp(-10 * dt))
	local hold = diver.hold

	local kick = (0.12 + 0.3 * effort) * (1 + 0.3 * burden)
	for side, sign in { Left = 1, Right = -1 } do
		local swing = wave * sign
		set(diver, side .. "Hip", CFrame.Angles(swing * kick, 0, 0))
		set(diver, side .. "Knee", CFrame.Angles(-0.12 - 0.35 * effort * math.max(0, -swing), 0, 0))
		set(diver, side .. "Ankle", CFrame.Angles(-0.5 - 0.4 * effort, 0, 0))
		local spread = 0.45 + 0.3 * effort + 0.06 * math.sin(diver.phase * 0.5)
		local free = CFrame.Angles(0.2 + 0.25 * effort, 0, -sign * spread)
		set(diver, side .. "Shoulder", free:Lerp(CFrame.Angles(2.65, 0, sign * 0.05), hold))
		set(diver, side .. "Elbow", CFrame.Angles(0.3 + 0.1 * hold, 0, 0))
		set(diver, side .. "Wrist", CFrame.identity)
	end
	set(diver, "Waist", CFrame.Angles(0.12 * effort, 0, 0))
	set(diver, "Neck", CFrame.Angles(pitch * 0.55, 0, 0))
	Handling.pose(character, held, diver.joints, dt, diver.phase, effort) -- an egg in reach or in hand
end

function SwimPose.start()
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(track)
		player.CharacterRemoving:Connect(untrack)
		if player.Character then
			track(player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end

	-- PreSimulation runs after the Animator, so these absolute transforms win every frame.
	RunService.PreSimulation:Connect(function(dt)
		for _, diver in divers do
			pose(diver, dt)
		end
	end)
end

return SwimPose
