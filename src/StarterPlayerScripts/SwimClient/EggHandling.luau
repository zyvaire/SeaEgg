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

local LEAN = math.rad(65) -- how far the chest tips over an egg on the ground
local CARRY = CFrame.Angles(-0.15, 0, 0)
local MAX_DIP = 10.5 -- studs the drawn body may leave the character
local NEAR = 9 -- farther than this the egg is let go and drifts to its place
local LIFT = 0.5
local TURN = 0.35 -- share of a far landing spent turning toward it, egg in hand
local SEEN_WITHIN = 155

type Joints = { [string]: any }
type Landing = { start: number, duration: number, goal: CFrame, near: boolean, from: CFrame?, height: number }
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
	lean: number,
	climb: number,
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
local spent: { [string]: boolean } = {}
local masked: { [Instance]: { [BasePart]: number } } = {}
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
	end
end

-- Called as each part of a diver streams in, so the server's egg is never drawn for even one frame.
function EggHandling.arrived(instance: Instance)
	local model = instance.Parent
	if instance:IsA("BasePart") and model and model:GetAttribute("EggKey") and not quiet() and seen(instance.Position) then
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

local function hands(joints: Joints, kind: string, egg: CFrame, height: number, palm: Vector3, amount: number, open: number)
	for side, sign in { Left = -1, Right = 1 } do
		local arm = ArmSolve.read(joints, side)
		if arm and amount > 0.001 then
			local point, normal = EggMotion.surface(kind, egg, height, palm * Vector3.new(sign, 1, 1))
			-- A touch into the shell, because a flat palm meets a round one.
			ArmSolve.apply(arm, ArmSolve.solve(arm, point + normal * (open * 0.55 - 0.03), normal), amount)
		end
	end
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
	local carry: Carry = {
		character = character, model = model, key = key, kind = kind, copy = copy,
		full = full, small = small, fullScale = copy:GetScale(),
		hold = hold, ground = groundGrip(body, kind, full),
		age = 0, source = source, grab = nil, from = nil, weight = 0, fromWeight = 0,
		at = CFrame.new(hold.centre) * CARRY, world = nil, height = if source then full else small * 0.3,
		amount = 0, lean = 0, climb = 0, lostAt = nil, landing = nil,
	}
	local mine = character == Players.LocalPlayer.Character
	if mine and reach and source then
		carry.weight, carry.amount = reach.weight, reach.amount
	end
	if mine then
		reach = nil
	end
	afters[character] = nil
	carries[character] = carry
	mask(model)
	return carry
end

local function finish(carry: Carry)
	if carries[carry.character] == carry then
		carries[carry.character] = nil
	end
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
		carry.amount = math.min(1, carry.amount + dt / 0.14)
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
	local t = (now - (carry.grab :: number)) / (LIFT + (carry.small - 2.1) * 0.08)
	local k = ease(t)
	carry.weight = 1 - k
	local torso = dip(root, joints, source.Position, carry.ground, carry.weight)
	carry.height = carry.full + (carry.small - carry.full) * k
	carry.at = (carry.from :: CFrame):Lerp(CFrame.new(carry.hold.centre) * CARRY, k)
	if torso then
		carry.at = torso:ToObjectSpace(above(torso * carry.at, carry.height, (source * CFrame.new(0, -carry.full / 2, 0)).Position.Y - 0.1))
	end
	hands(joints, carry.kind, carry.at, carry.height, carry.ground.palm:Lerp(carry.hold.palm, k), 1, 0)
	if t >= 1 then
		carry.source, carry.age, carry.weight = nil, 1, 0
	end
	return torso
end

local function land(carry: Carry, landing: Landing, root: BasePart, joints: Joints)
	local u = math.clamp((os.clock() - landing.start) / landing.duration, 0, 1)
	local k = ease(u)
	local goal = landing.goal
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
		carry.at = torso:ToObjectSpace(above(held:Lerp(goal, k ^ 6), carry.height, floor))
		hands(joints, carry.kind, carry.at, carry.height, carry.hold.palm:Lerp(carry.ground.palm, k), 1, 0)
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
	carry.amount = math.min(1, carry.amount + dt / 0.18)
	local weight = (carry.small - 2.1) / 1.9 -- 0 Small to 1 Titanic
	local turn = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
	local f = 1 - math.exp(-dt * (8 - 3.5 * weight)) -- a heavy egg answers late
	carry.lean += (math.clamp(-turn.X / 22 - root.AssemblyAngularVelocity.Y * 0.12, -1, 1) - carry.lean) * f
	carry.climb += (math.clamp(root.AssemblyLinearVelocity.Y / 15, -1, 1) - carry.climb) * f
	local breath = math.sin(phase * 0.5) * (0.03 + effort * 0.03)
	local drag = 0.13 + 0.07 * weight
	local centre = carry.hold.centre + Vector3.new(carry.lean * drag, breath - effort * 0.05, carry.climb * 0.07)
	carry.at = CFrame.new(centre) * CARRY * CFrame.Angles(breath * 0.6, carry.lean * 0.1, -carry.lean * (0.12 + 0.05 * weight))
	-- Out of the bag it grows between the closing hands.
	carry.height = carry.small * (0.3 + 0.7 * ease(carry.age / 0.24))
	if carry.lostAt then -- taken away: it shrinks out of hands that stay on it
		carry.height *= 1 - ease((os.clock() - carry.lostAt - 0.08) / 0.14) * 0.95
	end
	if joints.Waist then
		joints.Waist.Transform *= CFrame.Angles(-0.05 * weight, 0, carry.lean * 0.07)
	end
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
	if held and key and not spent[key] then
		if carry and carry.key == key then
			if carry.model ~= held then
				carry.model = held -- the same egg, now owned
				mask(held)
			end
			carry.lostAt = nil
		else
			local grip = if carry then carry.amount else 0
			if carry then
				finish(carry)
			end
			carry = start(character, held, key, joints) :: any
			if carry then
				carry.amount = math.max(carry.amount, grip) -- from one egg to the next the hands stay up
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
	if carry then
		if carry.landing then
			land(carry, carry.landing, root, joints)
		elseif carry.source then
			lift(carry, root, joints, dt)
		else
			carryOn(carry, root, joints, dt, phase, effort)
		end
		return
	end
	local after = afters[character]
	if after then
		local t = os.clock() - after.start
		if t > 0.5 or held then
			afters[character] = nil
			return
		end
		local left = 1 - ease((t - 0.04) / 0.44)
		local torso = dip(root, joints, after.goal.Position, after.ground, if after.near then after.weight * left else 0)
		if not after.near then
			face(root, joints, after.goal.Position, left)
		elseif torso then
			hands(joints, after.kind, torso:ToObjectSpace(after.goal), after.height, after.ground.palm, after.amount * (1 - ease((t - 0.1) / 0.3)), ease(t / 0.2))
		end
	elseif reach and character == Players.LocalPlayer.Character and not held then
		reachFor(reach, root, joints, character)
	end
end

------------------------------------------------------------------ every drawn frame, once the camera has moved
RunService:BindToRenderStep("SeaEggCarryVisual", Enum.RenderPriority.Character.Value + 2, function()
	for model, parts in masked do
		if model.Parent then
			for part in parts do
				part.LocalTransparencyModifier = 1
			end
		else
			masked[model] = nil
		end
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
	local landing: Landing = {
		start = os.clock(),
		duration = EggMotion.duration(distance, carry.small),
		goal = goal,
		near = distance - carry.ground.centre.Magnitude < NEAR,
		height = carry.height,
	}
	carry.from, carry.source, carry.lostAt = nil, nil, nil
	carry.landing = landing
	Debris:AddItem(carry.copy, 2)
	if distance > 10 and not landing.near then
		wake(carry.copy)
	end
	while os.clock() - landing.start < landing.duration and carries[character] == carry and carry.copy.PrimaryPart do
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
