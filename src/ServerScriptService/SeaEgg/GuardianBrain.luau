--!strict
-- One guardian's state machine and position, run only on the server. Clients draw it from the Body part:
-- its CFrame, and the attributes State, StateAt (server time) and TargetUserId.
-- Body lives in a persistent model, so it never streams out while the nest around it can.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("EggConfig"))
local GuardianNav = require(script.Parent.GuardianNav)

export type State = "Sleeping" | "Waking" | "Angry" | "Chasing" | "Lunging" | "Recovering" | "Returning"

local GuardianBrain = {}
GuardianBrain.__index = GuardianBrain

local FORWARD, ASLEEP = 2, 7.9 -- where the sleeping body rests from GuardianAnchor, as fitted in Task 05
local REPATH = 0.35
local RETURN_LIMIT = 30 -- then it stops looking for a way round and swims straight home

type Fields = {
	tuning: Config.Guardian,
	nav: GuardianNav.GuardianNav,
	body: Part,
	home: CFrame,
	perch: Vector3,
	at: Vector3,
	facing: CFrame,
	velocity: Vector3,
	state: State,
	since: number,
	chaseStarted: number,
	lungeReadyAt: number,
	lunge: Vector3,
	target: BasePart?,
	path: { Vector3 }?,
	pathAt: number,
	direct: boolean,
	settleFrom: CFrame?,
	onCaught: () -> (),
}
export type GuardianBrain = typeof(setmetatable({} :: Fields, GuardianBrain))

function GuardianBrain.new(anchor: Attachment, tuning: Config.Guardian, solids: { Instance }, onCaught: () -> ()): GuardianBrain
	local home = anchor.WorldCFrame * CFrame.new(0, ASLEEP, -FORWARD)
	local model = Instance.new("Model")
	model.Name = tuning.name:gsub("%s", "")
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.one
	body.Transparency = 1
	body.Anchored = true
	body.CanCollide, body.CanTouch, body.CanQuery = false, false, false
	body.CFrame = home
	body:AddTag("SeaEggGuardianBody")
	body.Parent = model
	model.PrimaryPart = body

	local self: GuardianBrain = setmetatable({
		tuning = tuning,
		nav = GuardianNav.new(solids, tuning.Radius, Config.GuardianMinZ),
		body = body,
		home = home,
		perch = home.Position + Vector3.yAxis * tuning.Rise,
		at = home.Position,
		facing = home.Rotation,
		velocity = Vector3.zero,
		state = "Sleeping",
		since = 0,
		chaseStarted = 0,
		lungeReadyAt = 0,
		lunge = Vector3.zero,
		target = nil,
		path = nil,
		pathAt = 0,
		direct = false,
		settleFrom = nil,
		onCaught = onCaught,
	} :: Fields, GuardianBrain)
	self:enter("Sleeping")
	model.Parent = workspace
	return self
end

function GuardianBrain.enter(self: GuardianBrain, state: State)
	self.state = state
	self.since = os.clock()
	self.body:SetAttribute("State", state)
	self.body:SetAttribute("StateAt", workspace:GetServerTimeNow())
end

function GuardianBrain.isAsleep(self: GuardianBrain): boolean
	return self.state == "Sleeping"
end

-- Starts the wake-up. The caller decides who the thief is and calls release when the theft is over.
function GuardianBrain.provoke(self: GuardianBrain, player: Player, target: BasePart)
	self.target = target
	self.body:SetAttribute("TargetUserId", player.UserId)
	self:enter("Waking")
end

function GuardianBrain.release(self: GuardianBrain)
	self.target = nil
	self.path = nil
	self.pathAt = 0
	self.direct = false
	self.settleFrom = nil
	self.body:SetAttribute("TargetUserId", nil)
	if self.state ~= "Sleeping" and self.state ~= "Returning" then
		self:enter("Returning")
	end
end

local function flat(v: Vector3): Vector3
	return v * Vector3.new(1, 0, 1)
end

function GuardianBrain.turn(self: GuardianBrain, toward: Vector3, dt: number)
	if flat(toward).Magnitude < 0.5 then
		return
	end
	local unit = toward.Unit
	local pitch = math.clamp(math.asin(unit.Y), -0.55, 0.55)
	local goal = CFrame.Angles(0, math.atan2(-unit.X, -unit.Z), 0) * CFrame.Angles(pitch, 0, 0)
	local _, angle = self.facing:ToObjectSpace(goal):ToAxisAngle()
	local most = math.rad(self.tuning.TurnSpeed) * dt
	self.facing = if math.abs(angle) <= most then goal else self.facing:Lerp(goal, most / math.abs(angle))
end

-- Swims toward a point at up to `speed`, going round rock when the straight line is blocked.
function GuardianBrain.swim(self: GuardianBrain, goal: Vector3, speed: number, near: number, dt: number)
	local now = os.clock()
	if now >= self.pathAt then
		self.pathAt = now + REPATH
		self.direct = self.nav:isClear(self.at, goal, near)
		self.path = if self.direct then nil else self.nav:findPath(self.at, goal)
	end
	local aim = goal
	local path = self.path
	if path then
		-- Skip ahead to the farthest of the next waypoints it can see.
		while #path > 1 and ((path[1] - self.at).Magnitude < 5 or self.nav:isClear(self.at, path[2], 1)) do
			table.remove(path, 1)
		end
		aim = path[1]
	end
	local offset = aim - self.at
	local want = if offset.Magnitude > 0.1 then offset.Unit * speed else Vector3.zero
	local change = want - self.velocity
	local most = self.tuning.Acceleration * dt
	self.velocity += if change.Magnitude > most then change.Unit * most else change
	self:drift(dt)
	self:turn(offset, dt)
end

function GuardianBrain.drift(self: GuardianBrain, dt: number)
	local before = self.at
	self.at = self.nav:move(before, self.velocity * dt)
	self.velocity = (self.at - before) / dt -- loses whatever a rock stopped
end

function GuardianBrain.step(self: GuardianBrain, dt: number)
	if self.state == "Sleeping" then
		return
	end
	local t = self.tuning
	local now = os.clock()
	local age = now - self.since
	local target = self.target
	if self.state == "Returning" then
		self:goHome(age, dt)
	elseif not target or not target.Parent then
		self:release()
	else
		local there = target.Position
		local goal = self.nav:aim(there)
		local away = (there - self.at).Magnitude
		if self.state == "Waking" or self.state == "Angry" then
			local total = t.WakeTime + t.AngryTime
			local progress = (if self.state == "Waking" then age else t.WakeTime + age) / total
			self.at = self.home.Position:Lerp(self.perch, math.clamp(progress, 0, 1))
			if self.state == "Angry" then
				self:turn(there - self.at, dt)
				if age >= t.AngryTime then
					self.velocity = Vector3.zero
					self.pathAt = 0
					self.chaseStarted = now
					self.lungeReadyAt = now + t.FirstLunge
					self:enter("Chasing")
				end
			elseif age >= t.WakeTime then
				self:enter("Angry")
			end
		elseif self.state == "Chasing" then
			local over = math.max(0, now - self.chaseStarted - t.TireAfter)
			local speed = math.max(t.ChaseSpeed, math.min(t.TireMax, t.ChaseSpeed + over * t.TireGain))
			if t.Sprint and away > t.Sprint.beyond then
				speed = math.max(speed, t.Sprint.speed)
			elseif t.Keep and away < t.Keep then
				speed = t.RecoverSpeed / 2
			end
			self:swim(goal, speed, 6, dt)
			if away < t.LungeRange and now >= self.lungeReadyAt and self.nav:isClear(self.at, goal, 6) then
				self.lunge = Vector3.zero
				self:enter("Lunging")
			end
		elseif self.state == "Lunging" then
			if age < t.LungeWindup then
				if age >= t.LungeAimTime and self.lunge == Vector3.zero then
					self.lunge = if (goal - self.at).Magnitude > 0.1 then (goal - self.at).Unit else self.facing.LookVector
				end
				self.velocity *= math.exp(-3 * dt)
				self:drift(dt)
				self:turn(if self.lunge == Vector3.zero then there - self.at else self.lunge, dt)
			else
				self.velocity = self.lunge * t.LungeSpeed
				self:drift(dt)
				if age >= t.LungeWindup + t.LungeTime then
					self.lungeReadyAt = now + t.LungeCooldown
					self.velocity *= 0.2 -- it stops short, so a dodged lunge really is a miss
					self.pathAt = 0
					self:enter("Recovering")
				end
			end
		elseif self.state == "Recovering" then
			self:swim(goal, t.RecoverSpeed, 6, dt)
			if age >= t.RecoverTime then
				self:enter("Chasing")
			end
		end
		if self.state == "Chasing" or self.state == "Lunging" or self.state == "Recovering" then
			local reach = if self.state == "Lunging" then t.CatchRadius else t.TouchRadius or t.CatchRadius
			if (there - self.at).Magnitude <= reach then
				self.onCaught()
			end
		end
	end
	self.body.CFrame = CFrame.new(self.at) * self.facing
end

function GuardianBrain.goHome(self: GuardianBrain, age: number, dt: number)
	local settle = self.settleFrom
	if settle then
		local progress = math.clamp(age / self.tuning.SettleTime, 0, 1)
		local eased = progress * progress * (3 - 2 * progress)
		local now = settle:Lerp(self.home, eased)
		self.at, self.facing = now.Position, now.Rotation
		if progress >= 1 then
			self.settleFrom = nil
			self:enter("Sleeping")
		end
		return
	end
	local offset = self.perch - self.at
	if offset.Magnitude < 3 then
		self.settleFrom = CFrame.new(self.at) * self.facing
		self.since = os.clock()
		return
	end
	if age > RETURN_LIMIT then
		self.at += offset.Unit * math.min(offset.Magnitude, self.tuning.ReturnSpeed * dt)
		self:turn(offset, dt)
	else
		self:swim(self.perch, math.min(self.tuning.ReturnSpeed, 4 + offset.Magnitude * 1.5), 1, dt)
	end
end

return GuardianBrain
