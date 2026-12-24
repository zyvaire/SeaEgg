--!strict
-- How a diver takes, carries and puts down an egg. Client only: nothing here moves the real character, the egg's
-- weld, the inventory or a remote. The server's egg stays welded to the diver but hidden, and a local copy of it
-- is drawn between the hands. For a nest or the sand the diver's drawn body dips to the egg and comes back, so
-- the egg is in the hands the whole way; the character itself, its hitbox and the camera stay where they are.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local ItemModels = require(shared:WaitForChild("ItemModels"))
local SizeConfig = require(shared:WaitForChild("SizeConfig"))
local ArmSolve = require(script.Parent:WaitForChild("ArmSolve"))
local EggMotion = require(script.Parent:WaitForChild("EggMotion"))
local EggWater = require(script.Parent:WaitForChild("EggWater"))

local LEAN = math.rad(65) -- how far the chest tips over an egg on the ground
local CARRY = CFrame.Angles(-0.15, 0, 0)
local MAX_DIP = 10.5 -- studs the drawn body may leave the character
local NEAR = 9 -- farther than this the egg is let go and drifts to its place
local LIFT = 0.6
local BRACE = 0.24 -- share of a lift spent settling onto the egg before it comes free
local TOUCH = 0.8 -- share of a landing after which the egg is on the sand; it rocks to rest in what is left
local SWAY = 0.24 -- studs an egg may lag behind the hands' resting place
local TURN = 0.35 -- share of a far landing spent turning toward it, egg in hand
local SEEN_WITHIN = 155

type Joints = { [string]: any }
type Landing = { start: number, duration: number, goal: CFrame, near: boolean, from: CFrame?, height: number, touched: boolean }
type Carry = {
	character: Model,
	model: Instance?, -- the server's egg
	key: string,
	kind: string,
	copy: Model,
	full: number, -- height on the ground
	small: number, -- height in the hands
	fullScale: number,
	hold: EggMotion.Grip,
	ground: EggMotion.Grip,
	age: number, -- seconds in the hands
	source: CFrame?, -- the egg's middle in its nest, until it has been lifted
	grab: number?, -- when the lift began
	from: CFrame?, -- where the egg was between the hands then
	weight: number, -- how far the body dips now
	fromWeight: number,
	at: CFrame, -- the egg's middle, torso space
	world: CFrame?, -- instead of `at` once it has left the hands
	height: number,
	amount: number,
	lean: number, -- into a turn, -1 to 1
	speed: Vector3?, -- the diver's, last step
	push: Vector3, -- acceleration felt, root space, smoothed
	sway: Vector3, -- how far the egg lags, root space
	drift: Vector3, -- and how fast that changes
	quick: boolean, -- already in hand when first seen: no growing out of the bag
	loosened: boolean,
	leak: EggWater.Leak,
	lostAt: number?,
	landing: Landing?,
}
-- What is left of a movement after the egg is gone: hands open, body comes back.
type After = { start: number, goal: CFrame, height: number, kind: string, ground: EggMotion.Grip, near: boolean, weight: number, amount: number }
type Reach = {
	model: Model, prompt: ProximityPrompt, start: number, ended: number?, fired: boolean, weight: number, amount: number,
	at: CFrame?, height: number, kind: string, -- the egg as last seen
}

local EggHandling = {}
local carries: { [Model]: Carry } = {}
local afters: { [Model]: After } = {}
local loose: { [Carry]: { from: CFrame, height: number, at: number } } = {} -- landings going on without their diver
local spent: { [string]: boolean } = {}
local masked: { [Instance]: { [BasePart]: number } } = {}
local posed: { [Model]: number } = {} -- when each diver was last posed
local taken: { [Instance]: number } = {} -- when an egg came into the hands of a diver already on show
local reach: Reach? = nil
local ease = EggMotion.ease

local function quiet(): boolean
	local mode = Players.LocalPlayer:GetAttribute("SeaEggHatchFX")
	return GuiService.ReducedMotionEnabled or mode == "Reduced" or mode == "Off"
end

local function seen(at: Vector3): boolean
	return (at - workspace.CurrentCamera.CFrame.Position).Magnitude < SEEN_WITHIN
end

------------------------------------------------------------------ the server's egg
local function mask(model: Instance)
	local parts = masked[model] or {}
	masked[model] = parts
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and not parts[part] then
			parts[part] = part.LocalTransparencyModifier
			part.LocalTransparencyModifier = 1
		elseif part:IsA("Beam") or part:IsA("ParticleEmitter") or part:IsA("Light") then
			(part :: any).Enabled = false -- the light on an exotic egg; the copy in hand has its own
		end
	end
end

local function unmask(model: Instance?)
	local parts = if model then masked[model] else nil
	if model and parts then
		masked[model] = nil
		for part, before in parts do
			part.LocalTransparencyModifier = before
		end
		for _, thing in model:GetDescendants() do
			if thing:IsA("Beam") or thing:IsA("ParticleEmitter") or thing:IsA("Light") then
				(thing :: any).Enabled = true
			end
		end
	end
end

-- Called as each part of a diver streams in, so the server's egg is never drawn for even one frame.
function EggHandling.arrived(instance: Instance)
	local model = instance.Parent
	if instance:IsA("BasePart") and model and model:GetAttribute("EggKey") and not quiet() and seen(instance.Position) then
		local since = if model.Parent then posed[model.Parent :: Model] else nil
		if since and os.clock() - since < 0.25 then
			taken[model] = os.clock()
		end
		mask(model)
	end
end

------------------------------------------------------------------ reaching, for this player only
ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, player)
	local model = prompt:FindFirstAncestorOfClass("Model")
	if player == Players.LocalPlayer and model and model:HasTag("SeaEggWildEgg") then
		local old = reach
		reach = { model = model, prompt = prompt, start = os.clock(), ended = nil, fired = false, weight = 0, amount = 0, at = nil, height = 0, kind = "" }
		if old and old.model == model and reach then
			reach.start -= old.weight * 0.3 -- a quick second try goes on from where the hands are
		end
	end
end)
local function stop(prompt: ProximityPrompt)
	if reach and reach.prompt == prompt and not reach.ended then
		reach.ended = os.clock()
	end
end
ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
	if player == Players.LocalPlayer and reach and reach.prompt == prompt then
		reach.fired = true -- wait on the egg for the server's answer
		reach.ended = os.clock()
	end
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(stop)
ProximityPromptService.PromptHidden:Connect(stop)

------------------------------------------------------------------ body and arms
local function chest(root: BasePart, joints: Joints): CFrame?
	local h0, h1 = ArmSolve.frames(joints.Root)
	local w0, w1 = ArmSolve.frames(joints.Waist)
	if not (h0 and h1 and w0 and w1) then
		return nil
	end
	return root.CFrame * h0 * joints.Root.Transform * h1:Inverse() * w0 * joints.Waist.Transform * w1:Inverse()
end

-- Tips the drawn body toward an egg on the ground so that the hands come down on it. Returns where the chest is.
local function dip(root: BasePart, joints: Joints, egg: Vector3, grip: EggMotion.Grip, weight: number): CFrame?
	local h0, h1 = ArmSolve.frames(joints.Root)
	if weight > 0.001 and h0 and h1 and joints.Waist then
		local away = (egg - root.Position) * Vector3.new(1, 0, 1)
		local facing = if away.Magnitude > 0.4 then CFrame.lookAt(Vector3.zero, away) else root.CFrame.Rotation
		local want = facing * CFrame.Angles(-LEAN, 0, 0)
		local base = (root.CFrame * h0).Rotation:Inverse()
		local now = joints.Root.Transform
		joints.Root.Transform = CFrame.new(now.Position) * now.Rotation:Lerp(base * want * h1.Rotation, weight)
		joints.Waist.Transform = joints.Waist.Transform:Lerp(CFrame.identity, weight)
		local torso = chest(root, joints)
		if torso then
			local shift = egg - want * grip.centre - torso.Position
			if shift.Magnitude > MAX_DIP then
				shift = shift.Unit * MAX_DIP
			end
			joints.Root.Transform = CFrame.new(base * (shift * weight)) * joints.Root.Transform
		end
	end
	return chest(root, joints)
end

-- Turns the drawn body toward somewhere out of reach, so an egg sent there never passes through its diver.
local function face(root: BasePart, joints: Joints, target: Vector3, weight: number)
	local h0 = ArmSolve.frames(joints.Root)
	local way = root.CFrame:VectorToObjectSpace((target - root.Position) * Vector3.new(1, 0, 1))
	if h0 and weight > 0.001 and way.Magnitude > 0.4 then
		local base = (root.CFrame * h0).Rotation
		local turn = CFrame.Angles(0, math.atan2(-way.X, -way.Z) * weight, 0)
		local now = joints.Root.Transform
		joints.Root.Transform = CFrame.new(now.Position) * base:Inverse() * turn * base * now.Rotation
	end
end

local function hands(joints: Joints, kind: string, egg: CFrame, height: number, palm: Vector3, amount: number, open: number, up: Vector3?)
	for side, sign in { Left = -1, Right = 1 } do
		local arm = ArmSolve.read(joints, side)
		if arm and amount > 0.001 then
			local point, normal = EggMotion.surface(kind, egg, height, palm * Vector3.new(sign, 1, 1))
			-- A touch into the shell, because a flat palm meets a round one. Letting go, the wrists roll palms-down.
			local facing = if up and open > 0 then (normal + up * open * 0.8).Unit else normal
			ArmSolve.apply(arm, ArmSolve.solve(arm, point + normal * (open * 0.55 - 0.03), facing), amount)
		end
	end
end

-- Brings an egg a little closer to the shoulders where an arm would otherwise fall short of it.
local function within(joints: Joints, kind: string, egg: CFrame, height: number, palm: Vector3): CFrame
	for _ = 1, 3 do
		local pull, most = Vector3.zero, 0
		for side, sign in { Left = -1, Right = 1 } do
			local arm = ArmSolve.read(joints, side)
			if arm then
				local point, normal = EggMotion.surface(kind, egg, height, palm * Vector3.new(sign, 1, 1))
				local wrist = if arm.flat then point + normal * (arm.palm.Magnitude - 0.03) else point
				local line = arm.a.Position - wrist
				local over = line.Magnitude - arm.reach * 0.96
				if arm.flat and over > most then
					pull, most = line.Unit * over, over
				end
			end
		end
		if most <= 0 then
			break
		end
		egg += pull * 1.15
	end
	return egg
end

local function bodyOf(character: Model, joints: Joints): EggMotion.Body?
	local right = ArmSolve.read(joints, "Right")
	local torso, head = character:FindFirstChild("UpperTorso"), character:FindFirstChild("Head")
	local n0, n1 = ArmSolve.frames(joints.Neck)
	if not (right and ArmSolve.read(joints, "Left") and torso and torso:IsA("BasePart") and head and head:IsA("BasePart") and n0 and n1) then
		return nil
	end
	local s = torso.Size
	return {
		right = right, torso = s, head = (n0 * n1:Inverse()).Position, skull = math.max(head.Size.X, head.Size.Y) / 2,
		key = string.format("%.2f %.2f %.2f %.2f %.2f %s", s.X, s.Y, s.Z, right.reach, right.thick, tostring(right.flat)),
	}
end

local function groundGrip(body: EggMotion.Body, kind: string, height: number): EggMotion.Grip
	return EggMotion.fit(body, kind, height, CFrame.Angles(LEAN, 0, 0), "ground", true)
end

-- Keeps a tipped egg from dipping into the sand it is leaving or meeting.
local function above(egg: CFrame, height: number, floor: number): CFrame
	local tall = egg.UpVector.Y * height * 0.5
	local wide = math.sqrt(math.max(0, 1 - egg.UpVector.Y ^ 2)) * height * 0.385
	local low = math.sqrt(tall * tall + wide * wide)
	return egg + Vector3.yAxis * math.max(0, floor + low - egg.Position.Y)
end

------------------------------------------------------------------ taking hold and letting go
local function start(character: Model, model: Instance, key: string, joints: Joints): Carry?
	local kind, size = model:GetAttribute("EggKind") :: string?, model:GetAttribute("EggSize") :: string?
	local body = bodyOf(character, joints)
	if not (kind and size and body and chest(character:FindFirstChild("HumanoidRootPart") :: BasePart, joints)) then
		return nil
	end
	local copy = ItemModels.egg(kind, size)
	copy.Name = "LocalSwimEgg"
	local full = (copy.PrimaryPart :: BasePart).Size.Y
	local small = SizeConfig.ById[size].carryHeight
	local hold = EggMotion.fit(body, kind, small, CARRY, "carry", false)
	local source: CFrame? = nil
	local lifted = model:GetAttribute("LiftTime") :: number?
	local nest = model:GetAttribute("EggSource") :: CFrame?
	if nest and lifted and workspace:GetServerTimeNow() - lifted < 0.8 then
		source = nest * CFrame.new(0, full / 2, 0)
	end
	local fresh = taken[model]
	taken[model] = nil
	local quick = source == nil and not (fresh and os.clock() - fresh < 0.5)
	local carry: Carry = {
		character = character, model = model, key = key, kind = kind, copy = copy,
		full = full, small = small, fullScale = copy:GetScale(),
		hold = hold, ground = groundGrip(body, kind, full),
		age = 0, source = source, grab = nil, from = nil, weight = 0, fromWeight = 0,
		at = CFrame.new(hold.centre) * CARRY, world = nil, height = if source then full elseif quick then small else small * 0.3,
		amount = if quick then 1 else 0, lean = 0, lostAt = nil, landing = nil,
		speed = nil, push = Vector3.zero, sway = Vector3.zero, drift = Vector3.zero, quick = quick,
		loosened = false, leak = EggWater.leak(),
	}
	local mine = character == Players.LocalPlayer.Character
	if mine and reach and source then
		carry.weight, carry.amount = reach.weight, reach.amount
	end
	if mine then
		reach = nil
	end
	if source then
		afters[character] = nil
	end
	carries[character] = carry
	mask(model)
	return carry
end

local function finish(carry: Carry)
	loose[carry] = nil
	if carries[carry.character] == carry then
		carries[carry.character] = nil
	end
	carry.leak.stop()
	carry.copy:Destroy()
end

function EggHandling.clear(character: Model)
	local carry = carries[character]
	if carry then
		finish(carry)
		if not spent[carry.key] then
			unmask(carry.model)
		end
	end
	afters[character] = nil
	posed[character] = nil
end

-- How heavy a load this diver has in hand, 0 none or Small to 1 Titanic, for the legs and the tilt of the body.
function EggHandling.burden(character: Model): number
	local carry = carries[character]
	return if carry then math.clamp((carry.small - 2.1) / 1.9, 0, 1) * carry.amount else 0
end

-- True for an egg that is already on its way to the sand, though the server's copy may still be in hand.
function EggHandling.released(model: Instance?): boolean
	local key = model and model:GetAttribute("EggKey") :: string?
	return key ~= nil and spent[key] == true
end

------------------------------------------------------------------ every physics step, after the swim pose
local function lift(carry: Carry, root: BasePart, joints: Joints, dt: number): CFrame?
	local source = carry.source :: CFrame
	local now = os.clock()
	if not carry.grab then
		-- Down to the egg. This player's diver is already there; others are seen to dip first.
		carry.weight = math.min(1, carry.weight + dt / 0.18)
		if carry.weight > 0.7 then -- the arms wait for the body to turn, or one would swing through the shell
			carry.amount = math.min(1, carry.amount + dt / 0.1)
		end
		local torso = dip(root, joints, source.Position, carry.ground, ease(carry.weight))
		if torso then
			carry.at = torso:ToObjectSpace(source)
			if carry.weight >= 1 and carry.amount >= 1 then
				carry.grab, carry.from = now, carry.at
			end
		end
		hands(joints, carry.kind, carry.at, carry.full, carry.ground.palm, carry.amount, 1 - carry.amount)
		return torso
	end
	local t = (now - (carry.grab :: number)) / (LIFT + (carry.small - 2.1) * 0.1)
	local floor = (source * CFrame.new(0, -carry.full / 2, 0)).Position
	if t < BRACE then
		-- The chest sinks toward the egg, elbows bending, and the egg rocks loose before it moves.
		local press = math.sin(t / BRACE * math.pi)
		if not carry.loosened then
			carry.loosened = true
			EggWater.loosen(floor, carry.full)
		end
		local grip = table.clone(carry.ground)
		grip.centre *= 1 - 0.07 * press
		local torso = dip(root, joints, source.Position, grip, 1)
		if torso then
			local rock = CFrame.fromAxisAngle(torso.RightVector, 0.075 * press)
			local foot = source * CFrame.new(0, -carry.full / 2, 0)
			carry.at = torso:ToObjectSpace(CFrame.new(foot.Position) * rock * foot.Rotation * CFrame.new(0, carry.full / 2, 0))
			carry.from = carry.at
		end
		hands(joints, carry.kind, carry.at, carry.full, carry.ground.palm, 1, 0)
		return torso
	end
	if carry.weight >= 1 then
		EggWater.lift(floor, carry.full)
	end
	-- Slow to come free, then the water helps it up.
	local u = math.clamp((t - BRACE) / (1 - BRACE), 0, 1)
	local k = ease(u ^ (1.12 + 0.2 * (carry.small - 2.1) / 1.9))
	carry.weight = math.min(0.9999, 1 - k)
	local torso = dip(root, joints, source.Position, carry.ground, carry.weight)
	carry.height = carry.full + (carry.small - carry.full) * k
	carry.at = (carry.from :: CFrame):Lerp(CFrame.new(carry.hold.centre) * CARRY, k)
	if torso then
		carry.at = torso:ToObjectSpace(above(torso * carry.at, carry.height, (source * CFrame.new(0, -carry.full / 2, 0)).Position.Y - 0.1))
	end
	hands(joints, carry.kind, carry.at, carry.height, carry.ground.palm:Lerp(carry.hold.palm, k), 1, 0)
	if t >= 1 then
		carry.source, carry.age, carry.weight = nil, 1, 0
		carry.drift = Vector3.yAxis * 0.9 -- it is still floating up when the arms have stopped
	end
	return torso
end

-- The diver has taken out something else before the last egg was down. It finishes its own way to the sand while
-- the body comes back.
local function release(carry: Carry, root: BasePart, joints: Joints)
	local landing, torso = carry.landing :: Landing, chest(root, joints)
	local drawn = if carry.copy.PrimaryPart then (carry.copy.PrimaryPart :: BasePart).CFrame else nil
	local from = carry.world or drawn or (if torso then torso * carry.at else landing.goal)
	loose[carry] = { from = from, height = carry.height, at = math.clamp((os.clock() - landing.start) / landing.duration, 0, 1) }
	carry.world = from
	carries[carry.character] = nil
	afters[carry.character] = {
		start = os.clock(), goal = landing.goal, height = carry.full, kind = carry.kind, ground = carry.ground,
		near = landing.near, weight = carry.weight, amount = 0,
	}
end

-- A small rock on its base that dies away, flat again exactly when the hatch takes over.
local function settle(carry: Carry, landing: Landing, whole: number): CFrame
	if not landing.touched then
		landing.touched = true
		EggWater.contact(landing.goal.Position - Vector3.yAxis * carry.full / 2, carry.full)
	end
	local s = (whole - TOUCH) / (1 - TOUCH)
	local rock = math.sin(s * math.pi * 2) * (1 - s) * 0.07
	local base = CFrame.new(0, -carry.full / 2, 0)
	return landing.goal * base * CFrame.Angles(rock * 0.5, 0, rock) * base:Inverse()
end

local function land(carry: Carry, landing: Landing, root: BasePart, joints: Joints)
	local whole = math.clamp((os.clock() - landing.start) / landing.duration, 0, 1)
	local u = math.min(1, whole / TOUCH)
	local k = ease(u ^ 0.9)
	local goal = landing.goal
	if u >= 1 then
		goal = settle(carry, landing, whole)
	end
	carry.height = landing.height + (carry.full - landing.height) * k
	local floor = goal.Position.Y - carry.full / 2
	if landing.near then
		carry.weight = k
		local torso = dip(root, joints, goal.Position, carry.ground, k)
		if not torso then
			return
		end
		carry.from = carry.from or carry.at
		local held = torso * (carry.from :: CFrame):Lerp(CFrame.new(carry.ground.centre) * torso.Rotation:Inverse() * goal.Rotation, k)
		local palm = carry.hold.palm:Lerp(carry.ground.palm, k)
		local path = above(held:Lerp(goal, k ^ 6), carry.height, floor)
		carry.at = torso:ToObjectSpace(path)
		if u < 1 then
			carry.at = within(joints, carry.kind, carry.at, carry.height, palm)
		end
		if joints.Neck then
			joints.Neck.Transform = joints.Neck.Transform:Lerp(CFrame.Angles(0.15, 0, 0), k) -- eyes on the egg
		end
		hands(joints, carry.kind, carry.at, carry.height, palm, 1, 0)
		return
	end
	-- Too far to reach: the hands push it off and a current carries it. No arm stretches after it.
	face(root, joints, goal.Position, ease(u / TURN))
	local torso = chest(root, joints)
	if torso and u < TURN then
		carry.height = landing.height
		hands(joints, carry.kind, carry.at, carry.height, carry.hold.palm, 1, 0)
	elseif torso then
		k = ease((u - TURN) / (1 - TURN))
		carry.height = landing.height + (carry.full - landing.height) * k
		landing.from = landing.from or torso * carry.at
		local from = landing.from :: CFrame
		local rise = math.clamp((from.Position - goal.Position).Magnitude * 0.055, 0.1, 1.25)
		local world = from:Lerp(goal, k) + Vector3.yAxis * (16 * rise * k * k * (1 - k) * (1 - k))
		carry.world = above(world, carry.height, floor)
		carry.amount = 1 - ease((k - 0.15) / 0.85)
		-- The palms follow through a little way behind it, then open.
		local gone = torso:PointToObjectSpace((carry.world :: CFrame).Position) - carry.at.Position
		local push = ease((u - TURN) / 0.35)
		local follow = if gone.Magnitude > 0.01 then gone.Unit * math.min(gone.Magnitude, 0.6 * push) else Vector3.zero
		hands(joints, carry.kind, carry.at + follow, landing.height, carry.hold.palm, carry.amount, push * 0.5)
	end
end

local function carryOn(carry: Carry, root: BasePart, joints: Joints, dt: number, phase: number, effort: number)
	carry.age += dt
	carry.amount = math.min(1, carry.amount + dt / 0.13)
	local weight = math.clamp((carry.small - 2.1) / 1.9, 0, 1) -- 0 Small to 1 Titanic
	local speed = root.AssemblyLinearVelocity
	-- What the diver's own speeding up, stopping and turning does to the egg: it lags, then swings back once.
	if dt > 0 then
		local gain = (speed - (carry.speed or speed)) / dt
		if gain.Magnitude > 160 then
			gain = gain.Unit * 160
		end
		carry.push = carry.push:Lerp(root.CFrame:VectorToObjectSpace(gain), 1 - math.exp(-14 * dt))
	end
	carry.speed = speed
	local along = root.CFrame:VectorToObjectSpace(speed)
	local drag = Vector3.new(along.X, along.Y * 1.3, along.Z) / 22
	local want = -carry.push * (0.0022 + 0.0014 * weight) - drag * (0.045 + 0.03 * weight)
	-- Held up by the water: a slow float, slower and deeper for a big one, which also hangs lower.
	want += Vector3.yAxis * (math.sin(os.clock() * (2.5 - 1.1 * weight)) * (0.035 + 0.025 * weight) - 0.09 * weight)
	local rate = 15 - 7 * weight
	local left = math.min(dt, 0.1)
	while left > 0 do
		local step = math.min(left, 1 / 90)
		left -= step
		carry.drift += ((want - carry.sway) * rate * rate - carry.drift * rate * 1.05) * step
		carry.sway += carry.drift * step
	end
	if carry.sway.Magnitude > SWAY then
		carry.sway = carry.sway.Unit * SWAY
		carry.drift *= 0.5
	end
	carry.lean += (math.clamp(-along.X / 22 - root.AssemblyAngularVelocity.Y * 0.12, -1, 1) - carry.lean) * (1 - math.exp(-dt * (8 - 4 * weight)))
	if joints.Waist then
		joints.Waist.Transform *= CFrame.Angles(-0.07 * weight - carry.sway.Z * 0.2, 0, carry.lean * 0.07)
	end
	local torso = chest(root, joints)
	local shift = if torso then torso:VectorToObjectSpace(root.CFrame:VectorToWorldSpace(carry.sway)) else Vector3.zero
	local breath = math.sin(phase * 0.5) * (0.015 + effort * 0.02) -- each kick is felt a little
	-- Out of the bag it grows between the closing hands.
	carry.height = if carry.quick then carry.small else carry.small * (0.3 + 0.7 * ease(carry.age / 0.24))
	if carry.lostAt then -- taken away: it shrinks out of hands that stay on it
		carry.height *= 1 - ease((os.clock() - carry.lostAt - 0.08) / 0.14) * 0.95
	end
	-- While it is smaller than it should be it is held closer in, where both palms can still meet round it.
	local near = 1 - 0.3 * (1 - carry.height / carry.small)
	carry.at = CFrame.new(carry.hold.centre * near + shift + Vector3.yAxis * breath) * CARRY
		* CFrame.Angles(-carry.sway.Z * 0.45 + breath * 0.6, carry.lean * 0.1, -carry.lean * (0.1 + 0.05 * weight) - carry.sway.X * 0.5)
	if torso and not carry.lostAt then
		carry.leak.step((torso * carry.at).Position, carry.height, math.clamp(speed.Magnitude / 22 - 0.6, 0, 1))
	end
	carry.at = within(joints, carry.kind, carry.at, carry.height, carry.hold.palm)
	hands(joints, carry.kind, carry.at, carry.height, carry.hold.palm, ease(carry.amount), 0)
end

local function reachFor(now: Reach, root: BasePart, joints: Joints, character: Model)
	local egg = now.model.PrimaryPart
	local body = bodyOf(character, joints)
	if egg and now.model.Parent then
		now.at, now.height, now.kind = egg.CFrame, egg.Size.Y, now.model:GetAttribute("Egg") :: string
	elseif now.fired or not now.ended then
		now.fired, now.ended = false, os.clock() -- someone else has it: come back without it
	end
	local at = now.at
	if not at or not body then
		reach = nil
		return
	end
	local want = ease((os.clock() - now.start) / 0.5)
	local closed = ease((os.clock() - now.start - 0.3) / 0.22)
	if now.ended then
		local since = os.clock() - now.ended - (if now.fired then 0.45 else 0)
		local back = 1 - ease(since / 0.3)
		want, closed = want * back, closed * back
		if back <= 0 then
			reach = nil
		end
	end
	now.weight, now.amount = want, math.min(1, want * 1.6)
	local grip = groundGrip(body, now.kind, now.height)
	local torso = dip(root, joints, at.Position, grip, want)
	if torso then
		hands(joints, now.kind, torso:ToObjectSpace(at), now.height, grip.palm, now.amount, 1 - closed)
	end
end

function EggHandling.pose(character: Model, held: Instance?, joints: Joints, dt: number, phase: number, effort: number)
	local root = character:FindFirstChild("HumanoidRootPart")
	local key = held and held:GetAttribute("EggKey") :: string?
	local carry = carries[character]
	if not root or not root:IsA("BasePart") or quiet() or not seen(root.Position) then
		EggHandling.clear(character)
		unmask(held)
		return
	end
	posed[character] = os.clock()
	if held and key and not spent[key] then
		if carry and carry.key == key then
			if carry.model ~= held then
				carry.model = held -- the same egg, now owned
				mask(held)
			end
			carry.lostAt = nil
		else
			local grip = if carry then carry.amount else 0
			if carry and carry.landing then
				release(carry, root, joints)
			elseif carry then
				finish(carry)
			end
			carry = start(character, held, key, joints) :: any
			if carry then
				carry.amount = math.max(carry.amount, grip) -- from one egg to the next the hands stay up
				if grip > 0.3 then
					carry.age = math.max(carry.age, 0.12) -- and it comes out already part grown
				end
			end
			if not carry then
				unmask(held)
				return
			end
		end
	elseif carry and not carry.landing then
		-- Gone from the hands: put down, handed over or lost. News of a landing may be a moment behind.
		carry.lostAt = carry.lostAt or os.clock()
		if held or os.clock() - (carry.lostAt :: number) > 0.22 then
			if carry.source and not held then -- lost while still lifting: the body comes back smoothly
				afters[character] = {
					start = os.clock(), goal = carry.source, height = carry.full, kind = carry.kind, ground = carry.ground,
					near = true, weight = carry.weight, amount = 0,
				}
			end
			finish(carry)
			carry = nil :: any
		end
	end
	local after = afters[character]
	if carry then
		if after and not carry.source and not carry.landing then
			local t = os.clock() - after.start
			if t > 0.5 then
				afters[character] = nil
			else -- another egg in hand already: the body still comes back smoothly
				local left = 1 - ease((t - 0.04) / 0.44)
				if after.near then
					dip(root, joints, after.goal.Position, after.ground, after.weight * left)
				else
					face(root, joints, after.goal.Position, left)
				end
			end
		end
		if carry.landing then
			land(carry, carry.landing, root, joints)
		elseif carry.source then
			lift(carry, root, joints, dt)
		else
			carryOn(carry, root, joints, dt, phase, effort)
		end
		return
	end
	if after then
		local t = os.clock() - after.start
		if t > 0.5 then
			afters[character] = nil
			return
		end
		local left = 1 - ease((t - 0.04) / 0.44)
		local torso = dip(root, joints, after.goal.Position, after.ground, if after.near then after.weight * left else 0)
		if not after.near then
			face(root, joints, after.goal.Position, left)
		elseif torso and not held then
			hands(joints, after.kind, torso:ToObjectSpace(after.goal), after.height, after.ground.palm,
				after.amount * (1 - ease((t - 0.1) / 0.34)), ease(t / 0.24), torso:VectorToObjectSpace(Vector3.yAxis))
		end
	elseif reach and character == Players.LocalPlayer.Character and not held then
		reachFor(reach, root, joints, character)
	end
end

------------------------------------------------------------------ every drawn frame, once the camera has moved
RunService:BindToRenderStep("SeaEggCarryVisual", Enum.RenderPriority.Character.Value + 2, function()
	for model, parts in masked do
		if model.Parent then
			local carry = carries[model.Parent :: Model]
			local key = model:GetAttribute("EggKey") :: string?
			if not (carry and carry.model == model) and not (key and spent[key]) then
				unmask(model) -- nothing is drawn in its place, such as while a diver is still streaming in
				continue
			end
			for part in parts do
				part.LocalTransparencyModifier = 1
			end
		else
			masked[model] = nil
		end
	end
	for carry, flight in loose do
		local landing = carry.landing :: Landing
		local whole = math.clamp((os.clock() - landing.start) / landing.duration, 0, 1)
		if whole >= TOUCH then
			carry.world, carry.height = settle(carry, landing, whole), carry.full
		else
			local k = ease((whole - flight.at) / math.max(0.01, TOUCH - flight.at))
			carry.height = flight.height + (carry.full - flight.height) * k
			carry.world = above(flight.from:Lerp(landing.goal, k), carry.height, landing.goal.Position.Y - carry.full / 2)
		end
		carry.copy:ScaleTo(carry.fullScale * carry.height / carry.full)
		carry.copy:PivotTo((carry.world :: CFrame) * CFrame.new(0, -carry.height / 2, 0))
	end
	for character, carry in carries do
		local torso = character:FindFirstChild("UpperTorso")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not character.Parent or not torso or not torso:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
			EggHandling.clear(character)
			continue
		end
		local copy = carry.copy
		local scale = carry.fullScale * carry.height / carry.full
		if math.abs(copy:GetScale() - scale) > 0.0005 then
			copy:ScaleTo(scale)
		end
		copy:PivotTo((carry.world or torso.CFrame * carry.at) * CFrame.new(0, -carry.height / 2, 0))
		copy.Parent = workspace
	end
end)

------------------------------------------------------------------ the server has accepted a placement
local function wake(egg: Model)
	local body = egg.PrimaryPart :: BasePart
	local trail = Instance.new("Trail")
	for i, x in { -0.15, 0.15 } do
		local side = Instance.new("Attachment")
		side.Position = Vector3.new(x, 0, 0)
		side.Parent = body
		if i == 1 then
			trail.Attachment0 = side
		else
			trail.Attachment1 = side
		end
	end
	trail.Color = ColorSequence.new(Color3.fromRGB(174, 242, 255))
	trail.Transparency = NumberSequence.new(0.45, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Lifetime = 0.12
	trail.FaceCamera = true
	trail.Parent = body
end

-- Puts the egg on the sand and returns when it is there, for the hatch to begin in the same frame. Returns at once
-- if this client was not showing that egg in a diver's hands.
function EggHandling.land(hatch: any)
	local key = hatch.eggKey
	local player = Players:GetPlayerByUserId(hatch.owner)
	local character = player and player.Character
	local carry = if character then carries[character] else nil
	if type(key) ~= "string" or quiet() then
		return
	end
	spent[key] = true
	task.delay(3, function()
		spent[key] = nil
	end)
	if not character or not carry or carry.key ~= key or carry.landing then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		finish(carry)
		return
	end
	local goal = hatch.at * CFrame.new(0, carry.full / 2, 0)
	local distance = (goal.Position - root.Position).Magnitude
	local near = distance - carry.ground.centre.Magnitude < NEAR
	local landing: Landing = {
		start = os.clock(),
		duration = EggMotion.duration(distance, carry.small, near),
		goal = goal,
		near = near,
		height = carry.height,
		touched = false,
	}
	carry.from, carry.source, carry.lostAt = nil, nil, nil
	carry.landing = landing
	Debris:AddItem(carry.copy, 2)
	if distance > 10 and not landing.near then
		wake(carry.copy)
	end
	while os.clock() - landing.start < landing.duration and (carries[character] == carry or loose[carry]) and carry.copy.PrimaryPart do
		RunService.PreRender:Wait()
	end
	if carries[character] == carry then
		afters[character] = {
			start = os.clock(), goal = goal, height = carry.full, kind = carry.kind, ground = carry.ground,
			near = landing.near, weight = 1, amount = 1,
		}
	end
	finish(carry)
end

return EggHandling
