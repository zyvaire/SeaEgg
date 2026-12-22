--!strict
-- Physics for one local character. The root stays upright and only yaws; the prone look is
-- cosmetic (SwimPose). Finite-force constraints move it, so walls and reset still work.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("SwimConfig"))
local SwimInput = require(script.Parent.SwimInput)

local SwimMover = {}
SwimMover.__index = SwimMover

type Fields = {
	root: BasePart,
	humanoid: Humanoid,
	input: SwimInput.SwimInput,
	attachment: Attachment,
	drive: LinearVelocity,
	buoyancy: VectorForce,
	align: AlignOrientation,
	connections: { RBXScriptConnection },
	horizontal: Vector3,
	vertical: number,
	yaw: number,
	dashDirection: Vector3,
	dashEndsAt: number,
	dashReadyAt: number,
	dashReady: boolean,
}
export type SwimMover = typeof(setmetatable({} :: Fields, SwimMover))

local GROUND_STATES = {
	Enum.HumanoidStateType.Jumping,
	Enum.HumanoidStateType.Running,
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.Freefall,
	Enum.HumanoidStateType.Landed,
	Enum.HumanoidStateType.GettingUp,
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Seated,
}

local function approach(current: Vector3, target: Vector3, maxChange: number): Vector3
	local delta = target - current
	return if delta.Magnitude <= maxChange then target else current + delta.Unit * maxChange
end

local function yawOf(direction: Vector3): number
	return math.atan2(-direction.X, -direction.Z)
end

local function makeSlippery(instance: Instance)
	if instance:IsA("BasePart") then
		local old = instance.CurrentPhysicalProperties
		instance.CustomPhysicalProperties = PhysicalProperties.new(old.Density, 0, 0, 100, 100)
	end
end

function SwimMover.new(
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	input: SwimInput.SwimInput
): SwimMover
	local attachment = Instance.new("Attachment")
	attachment.Name = "SwimAttachment"
	attachment.Parent = root

	local drive = Instance.new("LinearVelocity")
	drive.Name = "SwimDrive"
	drive.Attachment0 = attachment
	drive.RelativeTo = Enum.ActuatorRelativeTo.World
	drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	drive.ForceLimitsEnabled = true
	drive.VectorVelocity = Vector3.zero
	drive.Parent = root

	local buoyancy = Instance.new("VectorForce")
	buoyancy.Name = "SwimBuoyancy"
	buoyancy.Attachment0 = attachment
	buoyancy.RelativeTo = Enum.ActuatorRelativeTo.World
	buoyancy.ApplyAtCenterOfMass = true
	buoyancy.Parent = root

	local yaw = yawOf(root.CFrame.LookVector)
	local align = Instance.new("AlignOrientation")
	align.Name = "SwimAlign"
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.Responsiveness = Config.OrientationResponsiveness
	align.CFrame = CFrame.Angles(0, yaw, 0)
	align.Parent = root

	local self: SwimMover = setmetatable({
		root = root,
		humanoid = humanoid,
		input = input,
		attachment = attachment,
		drive = drive,
		buoyancy = buoyancy,
		align = align,
		connections = {},
		horizontal = Vector3.zero,
		vertical = 0,
		yaw = yaw,
		dashDirection = Vector3.zero,
		dashEndsAt = 0,
		dashReadyAt = 0,
		dashReady = true,
	} :: Fields, SwimMover)

	for _, state in GROUND_STATES do
		humanoid:SetStateEnabled(state, false)
	end
	humanoid.AutoRotate = false
	humanoid.PlatformStand = true

	for _, descendant in character:GetDescendants() do
		makeSlippery(descendant)
	end

	input.setDashReady(true)
	input.setDashHandler(function()
		return self:dash()
	end)

	table.insert(self.connections, character.DescendantAdded:Connect(makeSlippery))
	table.insert(self.connections, humanoid.Died:Connect(function()
		self:destroy()
	end))
	table.insert(self.connections, RunService.PreSimulation:Connect(function(dt)
		self:step(math.min(dt, 0.1))
	end))
	return self
end

-- Steering in world space, already relative to camera yaw. Flattened so depth never changes.
function SwimMover.getDirection(self: SwimMover): Vector3
	if not self.input.isActive() then
		return Vector3.zero
	end
	local move = self.humanoid.MoveDirection * Vector3.new(1, 0, 1)
	if move.Magnitude < 0.05 then
		return Vector3.zero
	end
	return if move.Magnitude > 1 then move.Unit else move
end

function SwimMover.dash(self: SwimMover): boolean
	local now = os.clock()
	if not self.input.isActive() or now < self.dashReadyAt or self.humanoid.Health <= 0 then
		return false
	end
	local direction = self:getDirection()
	self.dashDirection = if direction.Magnitude > 0 then direction.Unit else CFrame.Angles(0, self.yaw, 0).LookVector
	self.dashEndsAt = now + Config.DashDuration
	self.dashReadyAt = now + Config.DashCooldown
	self.dashReady = false
	self.input.setDashReady(false)
	return true
end

function SwimMover.step(self: SwimMover, dt: number)
	local now = os.clock()
	local multiplier = Players.LocalPlayer:GetAttribute(Config.MultiplierAttribute)
	local scale = if type(multiplier) == "number" then math.clamp(multiplier, 0, 4) else Config.DefaultMultiplier

	if not self.dashReady and now >= self.dashReadyAt then
		self.dashReady = true
		self.input.setDashReady(true)
	end

	-- A menu, text box or lost window ends the dash early. The cooldown still runs.
	if not self.input.isActive() then
		self.dashEndsAt = 0
	end
	local dashing = now < self.dashEndsAt

	-- Steering and depth share one input budget, so forward + rise is never faster than forward.
	-- Pure horizontal still reaches Speed and pure vertical still reaches VerticalSpeed.
	local direction = self:getDirection()
	local vertical = self.input.getVertical()
	local share = 1 / math.max(1, math.sqrt(direction.Magnitude ^ 2 + vertical ^ 2))
	local target = direction * share * Config.Speed * scale
	local rate = Config.Acceleration
	if dashing then
		direction = self.dashDirection
		target = direction * Config.DashSpeed * scale
		rate = Config.DashAcceleration
	elseif target.Magnitude < self.horizontal.Magnitude - 0.5 or target:Dot(self.horizontal) < 0 then
		rate = Config.Braking
	end
	self.horizontal = approach(self.horizontal, target, rate * dt)

	-- A dash is horizontal only: rise and dive pause until it ends.
	local verticalTarget = if dashing then 0 else vertical * share * Config.VerticalSpeed * scale
	local verticalRate = if verticalTarget == 0 or verticalTarget * self.vertical < 0
		then Config.Braking
		else Config.Acceleration
	self.vertical += math.clamp(verticalTarget - self.vertical, -verticalRate * dt, verticalRate * dt)

	-- Turn in small steps so the target is never opposite the body, which could flip it.
	if direction.Magnitude > 0.05 then
		local difference = (yawOf(direction) - self.yaw + math.pi) % (2 * math.pi) - math.pi
		local maxTurn = math.rad(Config.TurnSpeed) * dt
		self.yaw += math.clamp(difference, -maxTurn, maxTurn)
	end

	local mass = self.root.AssemblyMass
	self.drive.MaxForce = mass * Config.MaxForcePerMass
	self.align.MaxTorque = mass * Config.MaxTorquePerMass
	self.buoyancy.Force = Vector3.yAxis * mass * workspace.Gravity
	self.drive.VectorVelocity = self.horizontal + Vector3.yAxis * self.vertical
	self.align.CFrame = CFrame.Angles(0, self.yaw, 0)
end

function SwimMover.destroy(self: SwimMover)
	for _, connection in self.connections do
		connection:Disconnect()
	end
	table.clear(self.connections)
	self.input.setDashHandler(nil)
	self.drive:Destroy()
	self.buoyancy:Destroy()
	self.align:Destroy()
	self.attachment:Destroy()
end

return SwimMover
