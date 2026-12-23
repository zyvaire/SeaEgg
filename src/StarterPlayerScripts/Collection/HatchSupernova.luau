--!strict
-- The Abyssal reveal for the player who hatched it: 5.4 seconds on one clock. The egg cracks the seabed, a black
-- hole eats it, falls in on itself, goes supernova, and the creature spins out of the light into a portrait.
-- The camera is borrowed only while the diver stays still; any key, click, tap or swimming gives it straight
-- back and the show carries on in the world. Everything is local and cosmetic. Design by ChatGPT (Tasks/07D).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local ItemModels = require(shared:WaitForChild("ItemModels"))
local SizeConfig = require(shared:WaitForChild("SizeConfig"))
local EggEffects = require(script.Parent.Parent:WaitForChild("EggClient"):WaitForChild("EggEffects"))
local HatchLines = require(script.Parent:WaitForChild("HatchLines"))
local MutationFx = require(script.Parent:WaitForChild("MutationFx"))

export type Hatch = {
	at: CFrame, owner: number, egg: string, species: string, size: string, mutation: string,
	rarity: string, weight: number, income: number,
}
export type Piece = { part: BasePart, offset: CFrame, out: Vector3 }

-- The clock, in seconds. AbyssalSupernova.wav is cut to the same times.
local SPLIT, PULL, HIT, SPIN, LENGTH = 0.5, 2.6, 3.3, 3.55, 5.4
local RETURN = 0.45 -- back to the swimming view after that

local rgb = Color3.fromRGB
local VIOLET, PINK, PEARL = rgb(140, 48, 255), rgb(255, 48, 176), rgb(255, 232, 255)
local TEAL, LILAC, WHITE = rgb(20, 224, 214), rgb(186, 128, 255), Color3.new(1, 1, 1)
local MIX = { VIOLET, PINK, TEAL, LILAC, PEARL }
local SLATE = { rgb(46, 60, 96), rgb(70, 60, 120), rgb(38, 96, 116), rgb(120, 104, 160) }
local TAU = 2 * math.pi
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local sin, cos = math.sin, math.cos

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function out(t: number): number
	return 1 - (1 - math.clamp(t, 0, 1)) ^ 3
end
local function mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local HatchSupernova = { filming = false }
local letGo: (() -> ())? = nil -- hands back the camera and the world of the show that is running

------------------------------------------------------------------ camera
type Lens = {
	step: (t: number, wanted: CFrame, fov: number, leaving: boolean) -> number, -- 0 swimming view, 1 cinematic
	release: () -> (),
}

local function newLens(): Lens
	local player = Players.LocalPlayer
	local camera = workspace.CurrentCamera
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local pivot = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local held = false
	local over = false
	local leftAt: number? = nil
	local heldAt = 0
	local quick = false
	local home, homeAt, fovBefore = camera.CFrame, Vector3.zero, camera.FieldOfView
	local kindBefore = camera.CameraType
	local connections: { RBXScriptConnection } = {}

	local function hide(amount: number)
		if character then
			for _, part in character:GetDescendants() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = amount
				end
			end
		end
	end
	local function release()
		if over then
			return
		end
		over = true
		for _, connection in connections do
			connection:Disconnect()
		end
		if held then
			held = false
			HatchSupernova.filming = false
			local moved = if pivot and pivot.Parent then pivot.Position - homeAt else Vector3.zero
			camera.CFrame = home + moved
			camera.FieldOfView = fovBefore
			camera.CameraType = kindBefore
			hide(0)
		end
	end
	local function skip()
		if held and not leftAt then
			leftAt = os.clock()
			quick = true
		end
	end
	table.insert(connections, UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Focus then
			skip()
		end
	end))
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		local stick = input.UserInputType == Enum.UserInputType.Gamepad1 and input.Position.Magnitude > 0.3
		if stick or input.UserInputType == Enum.UserInputType.MouseWheel then
			skip()
		end
	end))
	table.insert(connections, player.CharacterRemoving:Connect(function()
		release()
		-- Roblox gives a new body no camera while the view is borrowed, so after a reset it would go on watching the old one.
		for _ = 1, 50 do
			local body = player.Character
			local alive = body and body ~= character and body:FindFirstChildOfClass("Humanoid")
			if alive then
				local subject = camera.CameraSubject
				if camera.CameraType == Enum.CameraType.Custom and not (subject and subject:IsDescendantOf(workspace)) then
					camera.CameraSubject = alive
				end
				return
			end
			task.wait(0.1)
		end
	end))

	local function step(t: number, wanted: CFrame, fov: number, leaving: boolean): number
		if over then
			return 0
		end
		local still = humanoid ~= nil and humanoid.Health > 0 and humanoid.MoveDirection.Magnitude < 0.1
		if not held then
			-- Only from a diver at rest, and only near the start; nobody loses the camera mid-swim.
			if t > 0.45 or not pivot or camera.CameraType ~= Enum.CameraType.Custom then
				release()
			elseif still and pivot.AssemblyLinearVelocity.Magnitude < 6 then
				held, heldAt = true, os.clock()
				HatchSupernova.filming = true
				home, homeAt = camera.CFrame, pivot.Position
				fovBefore, kindBefore = camera.FieldOfView, camera.CameraType
				camera.CameraType = Enum.CameraType.Scriptable
			end
			return 0
		end
		if not still or camera.CameraType ~= Enum.CameraType.Scriptable then
			skip()
		end
		if leaving and not leftAt then
			leftAt = os.clock()
		end
		local weight = smooth((os.clock() - heldAt) / 0.32)
		if leftAt then
			weight *= 1 - smooth((os.clock() - leftAt) / (if quick then 0.22 else RETURN))
			if weight <= 0.001 then
				release()
				return 0
			end
		end
		local back = home + ((pivot :: BasePart).Position - homeAt)
		camera.CFrame = back:Lerp(wanted, weight)
		camera.FieldOfView = mix(fovBefore, fov, weight)
		hide(if weight > 0.5 then 1 else 0)
		return weight
	end
	return { step = step, release = release }
end

HatchSupernova.newLens = newLens -- HatchExotic films with the same rules and the same `filming`

-- The open side to film from: near the diver's own side, with nothing solid and no creature in the way.
local function openSide(centre: Vector3, from: Vector3, reach: number): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Players.LocalPlayer.Character :: Instance }
	local creatures = {}
	for _, part in CollectionService:GetTagged("SeaEggCreature") do
		if part:IsA("BasePart") then
			table.insert(creatures, (part.Position - centre) * Vector3.new(1, 0, 1))
		end
	end
	local best, bestCost = from, math.huge
	for i = 0, 11 do
		local turn = (if i % 2 == 0 then 1 else -1) * math.ceil(i / 2) * TAU / 12
		local way = CFrame.Angles(0, turn, 0):VectorToWorldSpace(from)
		local cost = math.abs(turn)
		local hit = workspace:Raycast(centre + Y * 2, (way + Y * 0.22) * reach, params)
		if hit then
			cost += 3 + 6 * (1 - hit.Distance / reach)
		end
		for _, creature in creatures do
			local ahead = creature:Dot(way)
			if ahead > 1 and ahead < reach + 3 and (creature - way * ahead).Magnitude < 4.5 then
				cost += 2.5
			end
		end
		if cost < bestCost then
			best, bestCost = way, cost
		end
	end
	return best
end

------------------------------------------------------------------ the dark stage
-- Fades everything standing round the egg out of this player's view, so only the show is lit. The world itself
-- is never changed: parts use their local fade, and signs and bubbles are switched back on afterwards.
type Curtain = { set: (dark: number) -> (), restore: () -> () }

local function newCurtain(root: BasePart, centre: Vector3, reach: number): Curtain
	local mine = Players.LocalPlayer.Character
	local parts: { [BasePart]: number } = {}
	local extras: { Instance } = {}
	for _, thing in workspace:GetDescendants() do
		local part = if thing:IsA("BasePart") then thing else thing.Parent
		if not part or not part:IsA("BasePart") or part:IsA("Terrain") or part.Size.Magnitude > 90 then
			continue
		elseif ((part.Position - centre) * Vector3.new(1, 0, 1)).Magnitude > reach or part:IsDescendantOf(root) or part == root or (mine and part:IsDescendantOf(mine)) then
			continue
		elseif thing == part then
			parts[part] = part.LocalTransparencyModifier
		elseif (thing:IsA("LayerCollector") or thing:IsA("ParticleEmitter")) and thing.Enabled then
			table.insert(extras, thing)
		end
	end
	-- The "YOUR REEF" pointer is screen UI, so it would float over the dark stage.
	local marker = Players.LocalPlayer.PlayerGui:FindFirstChild("BaseMarker")
	if marker and marker:IsA("ScreenGui") and marker.Enabled then
		table.insert(extras, marker)
	end
	local shut = false
	local function switch(on: boolean)
		if shut == on then
			shut = not on
			for _, thing in extras do
				(thing :: any).Enabled = on
			end
		end
	end
	local function set(dark: number)
		for part, before in parts do
			part.LocalTransparencyModifier = math.max(before, dark)
		end
		switch(dark < 0.5)
	end
	return { set = set, restore = function()
		set(0)
	end }
end

------------------------------------------------------------------ the show
-- Returns once it is over. False means nothing was shown.
function HatchSupernova.play(root: Part, hatch: Hatch, pieces: { Piece }, alive: () -> boolean, arrived: () -> boolean): boolean
	local lite = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local scale = SizeConfig.ById[hatch.size].scale
	local unit = scale ^ 0.8 -- the stage grows a little less than the egg does
	local random = Random.new(7)
	local ground = hatch.at.Position
	root.CFrame = CFrame.new(ground)
	local eye = workspace.CurrentCamera.CFrame.Position
	local toward = (eye - ground) * Vector3.new(1, 0, 1)
	local side = openSide(ground, if toward.Magnitude > 0.1 then toward.Unit else Z, 22 * unit)
	local painter = HatchLines.new(root)

	local egg = ItemModels.egg(hatch.egg, hatch.size)
	egg:PivotTo(hatch.at)
	local body = egg.PrimaryPart :: BasePart
	local middle = body.CFrame
	local lift = middle.Y - ground.Y
	local wide = body.Size.X
	local pet = ItemModels.creature(hatch.species, hatch.size, hatch.mutation)
	local full = pet:GetScale()
	local extents = pet:GetExtentsSize()
	local petRadius = math.max(extents.X, extents.Y) / 2
	local rest = math.max(ItemModels.hover(hatch.species, pet) + 1, petRadius + 1.6 * unit)
	egg.Parent = root

	------------------------------------------------ stage: dark water, so light reads as light
	local walls: { Part } = {}
	local far, high = 48 * unit, 60 * unit
	for i = 0, 4 do
		local wall = HatchLines.part(root, "Dark", Enum.PartType.Block, rgb(4, 2, 12))
		if i < 4 then
			wall.Size = Vector3.new(far * 2, high + 8, 1)
			wall.CFrame = CFrame.new(ground + Y * (high / 2 - 4)) * CFrame.Angles(0, i * TAU / 4, 0) * CFrame.new(0, 0, -far)
		else
			wall.Size = Vector3.new(far * 2, 1, far * 2)
			wall.CFrame = CFrame.new(ground + Y * high)
		end
		walls[i + 1] = wall
	end
	local bed = HatchLines.part(root, "Bed", Enum.PartType.Block, rgb(13, 8, 34), Enum.Material.Sand)
	bed.Size = Vector3.new(far * 2, 0.32, far * 2) -- tall enough to cover the light rippling over the sand
	bed.CFrame = CFrame.new(ground + Y * 0.05)
	local stain = HatchLines.part(root, "Stain", Enum.PartType.Cylinder, rgb(20, 6, 52))
	local hole = HatchLines.part(root, "Hole", Enum.PartType.Ball, Color3.new())
	local flash = HatchLines.part(root, "Flash", Enum.PartType.Ball, WHITE)
	local core = HatchLines.part(root, "Core", Enum.PartType.Ball, PEARL)
	core.CFrame = middle
	local lamp = HatchLines.part(root, "Lamp", Enum.PartType.Ball, WHITE)
	lamp.Size = Vector3.one * 0.05
	local light = Instance.new("PointLight")
	light.Color = LILAC
	light.Range = 34 * unit
	light.Brightness = 0
	light.Parent = lamp
	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Texture = "rbxasset://textures/whiteCircle.png"
	bubbles.Color = ColorSequence.new(LILAC, TEAL)
	bubbles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.3, 0.16 * unit, 0.1 * unit), NumberSequenceKeypoint.new(1, 0) })
	bubbles.Lifetime = NumberRange.new(1.2, 2.4)
	bubbles.Speed = NumberRange.new(2, 6)
	bubbles.Acceleration = Y * 3
	bubbles.LightEmission = 0.6
	bubbles.LightInfluence = 0
	bubbles.Rate = if lite then 14 else 40
	bubbles.Enabled = false
	bubbles.EmissionDirection = Enum.NormalId.Top
	bubbles.SpreadAngle = Vector2.new(20, 20)
	local vents = HatchLines.part(root, "Vents", Enum.PartType.Block, WHITE)
	vents.Size = Vector3.new(24 * unit, 0.1, 24 * unit)
	vents.CFrame = CFrame.new(ground + Y * 0.2)
	bubbles.Parent = vents

	------------------------------------------------ everything that is random is decided here
	type Crack = { points: { Vector3 }, fork: { Vector3 }, colour: Color3 }
	local cracks: { Crack } = {}
	for i = 1, if lite then 8 else 15 do
		local angle = i * TAU / (if lite then 8 else 15) + random:NextNumber(-0.12, 0.12)
		local way, across = X * cos(angle) + Z * sin(angle), Z * cos(angle) - X * sin(angle)
		local points = { Y * 0.27 }
		for j = 1, 6 do
			points[j + 1] = Y * 0.27 + (way * (j ^ 1.25 * 1.45) + across * random:NextNumber(-0.8, 0.8) * (0.3 + j * 0.2)) * unit
		end
		local from = points[4]
		local bend = way * 0.8 + across * (if i % 2 == 0 then 1 else -1)
		cracks[i] = { points = points, fork = { from, from + bend * 1.7 * unit, from + (bend * 2.9 + way) * unit }, colour = MIX[1 + i % 3] }
	end
	type Streak = { r: number, phase: number, span: number, width: number, colour: Color3, tip: number }
	local streaks: { Streak } = {}
	local many = if lite then 26 else 54
	for i = 1, many do
		local x = (i - 1) / (many - 1)
		streaks[i] = {
			r = 1.2 + 1.35 * x ^ 1.15 + random:NextNumber(-0.02, 0.02), phase = random:NextNumber(0, TAU), span = random:NextNumber(0.9, 2),
			width = random:NextNumber(0.08, 0.22) * (1.25 - 0.5 * x), colour = if x < 0.2 then PEARL else ({ VIOLET, PINK, LILAC, PEARL, PINK, VIOLET, LILAC })[1 + i % 7],
			tip = random:NextNumber(0.1, 1),
		}
	end
	type Rock = { part: Part, angle: number, r: number, height: number, spin: Vector3, size: Vector3, late: number }
	local rocks: { Rock } = {}
	for i = 1, if lite then 14 else 32 do
		local part = HatchLines.part(root, "Slate", if i % 3 == 0 then Enum.PartType.Wedge else Enum.PartType.CornerWedge, SLATE[1 + i % 4], Enum.Material.Slate)
		local size = random:NextNumber(0.5, 1.7) * unit
		rocks[i] = {
			part = part, angle = random:NextNumber(0.75, TAU - 2.1), r = random:NextNumber(8.5, 14) * unit, height = random:NextNumber(1, 11) * unit,
			spin = random:NextUnitVector() * random:NextNumber(1, 3), size = Vector3.new(size, size * random:NextNumber(0.6, 1.2), size * random:NextNumber(0.7, 1.3)), late = random:NextNumber(0, 0.35),
		}
	end
	local rays: { { way: Vector3, phase: number, long: number, colour: Color3 } } = {}
	for i = 1, if lite then 26 else 64 do
		rays[i] = { way = random:NextUnitVector(), phase = random:NextNumber(), long = random:NextNumber(0.6, 1.5), colour = MIX[1 + i % 5] }
	end
	local shards: { { part: BasePart, offset: CFrame, out: Vector3, size: Vector3 } } = {}
	for i, piece in pieces do
		local part = piece.part:Clone()
		part.Size *= scale
		shards[i] = { part = part, offset = CFrame.new(piece.offset.Position * scale) * piece.offset.Rotation, out = piece.out, size = part.Size }
	end
	local sideAngle = math.atan2(side.Z, side.X)

	------------------------------------------------ sound: the real cue when it exists, shipped sounds otherwise
	local cue = script.Parent:FindFirstChild("AbyssalSupernova", true)
	local custom = cue ~= nil and cue:IsA("Sound") and cue.SoundId ~= "" and cue.IsLoaded
	local calls: { { at: number, run: () -> () } } = {}
	if custom then
		local sound = (cue :: Sound):Clone()
		sound.Looped = false
		sound.Parent = root
		sound:Play()
	else
		for _, note in { { 0, "Crack" }, { SPLIT, "Crack" }, { SPLIT, "Hatch" }, { 0.7, "Wake" }, { 1.7, "Lunge" }, { PULL - 0.1, "Wake" }, { HIT, "Fanfare3" }, { HIT, "Hatch" }, { SPIN + 0.2, "Fanfare2" } } do
			table.insert(calls, { at = note[1] :: number, run = function()
				EggEffects.play(note[2] :: string, root)
			end })
		end
	end

	local lens = newLens()
	local curtain: Curtain? = nil
	local opened, revealed = false, false
	local nextCheck = 0.8
	local ended = false
	local function giveBack()
		lens.release()
		if curtain then
			curtain.restore()
			curtain = nil
		end
	end
	letGo = giveBack
	local shownDark = 0
	local start = os.clock()

	local function frame(t: number)
		while calls[1] and t >= calls[1].at do
			table.remove(calls, 1).run()
		end
		local grow = out((t - 0.55) / 0.75)
		local fall = smooth((t - PULL) / 0.44) ^ 1.4
		local alive01 = grow * (1 - fall) -- how much of the hole there is
		local since = t - HIT
		local blast = if since >= 0 then 1 else 0
		local hold = 1 - smooth((t - 3.0) / 0.06)

		-------------------------------------------- where the camera wants to be
		local height = mix(lift, 6 * unit, grow)
		local radius = wide * (1 + 0.04 * sin(t * 9)) * alive01
		local rise = if since < 0 then height else mix(6 * unit, rest, smooth((t - HIT) / 0.75))
		local pull = smooth((t - SPLIT) / 0.6)
		local push = smooth((t - 1.2) / 1.3)
		local gone = smooth((t - PULL) / 0.4)
		local close = smooth((t - SPIN) / 0.75)
		local camera = workspace.CurrentCamera
		local ratio = math.min(1, camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y) / 1.3)
		local distance = mix(8.2 * scale, 7 * scale, smooth(t / 0.5))
		distance = mix(distance, 20 * unit, pull)
		distance = mix(distance, 15 * unit, push)
		distance = mix(distance, 22 * unit, gone)
		distance += 3 * unit * (if since > 0 then math.exp(-since * 6) * smooth(since / 0.05) else 0) -- one recoil
		distance = mix(distance, petRadius * mix(4, 3.1, smooth((t - 4.2) / 1.2)), close) / ratio
		local up = mix(lift * 1.25, 7.4 * unit, pull)
		up = mix(up, 4.6 * unit, gone)
		up = mix(up, rest + petRadius * 0.12, close)
		local look = mix(lift, 5.1 * unit, pull)
		look = mix(look, 5.6 * unit, gone)
		look = mix(look, rest, close)
		local orbit = 0.2 * push - 0.14 * gone - 0.06 * close
		local way = CFrame.Angles(0, orbit, 0):VectorToWorldSpace(side)
		local shake = 0.09 * smooth((t - SPLIT) / 0.03) * math.exp(-math.max(0, t - SPLIT) * 9) + 0.035 * gone * (1 - blast) + 0.4 * blast * math.exp(-math.max(0, since) * 7)
		local wobble = Vector3.new(sin(t * 71), sin(t * 83 + 1), sin(t * 59 + 2)) * shake * unit
		local wanted = CFrame.lookAt(ground + way * distance + Y * up + wobble, ground + Y * look + wobble * 0.4)
			* CFrame.Angles(0, 0, 0.07 * push * (1 - gone))
		local filmed = lens.step(t, wanted, 58, t >= LENGTH)
		-- The dark closes in behind the first cracks and lifts before the swimming view returns.
		local dark = filmed * smooth((t - 0.08) / 0.34) * (1 - smooth((t - LENGTH + 0.1) / 0.4))
		if math.abs(dark - shownDark) > 0.004 then
			shownDark = dark
			curtain = curtain or newCurtain(root, ground, far * 1.5);
			(curtain :: Curtain).set(dark)
			for _, wall in walls do
				wall.Transparency = 1 - dark
			end
			bed.Transparency = 1 - dark
		end
		HatchLines.disc(stain, ground + Y * 0.04, Y, mix(3, 13, pull) * unit, 0.8 * smooth(t / 0.3) * (1 - dark) * (1 - smooth((t - 4) / 0.8)))

		-------------------------------------------- directions as seen right now
		local view = camera.CFrame
		local centre = Y * height
		local dir = (view.Position - ground - centre).Unit
		local right = dir:Cross(Y)
		right = -(if right.Magnitude > 0.05 then right.Unit else X)
		local upward = dir:Cross(right).Unit
		if upward.Y < 0 then
			upward = -upward
		end
		painter.begin(dark)

		-- Cracks crawl out over the sand, flare at the blast and cool.
		local crawl = 0.42 * smooth(t / 0.5) + 0.58 * smooth((t - 0.45) / 0.8)
		local heat = (0.62 + 0.38 * smooth((t - 0.3) / 0.3)) * (1 - 0.45 * gone) + 0.55 * blast * math.exp(-math.max(0, since) * 3)
		heat *= 1 - smooth((t - 4) / 0.7)
		for i, crack in cracks do
			local reach = crawl * 6
			for j = 1, 6 do
				local x = math.clamp(reach - j + 1, 0, 1)
				if x > 0 then
					local p, q = crack.points[j], crack.points[j + 1]
					local w = (0.24 - 0.03 * j) * unit
					painter.line(p, p:Lerp(q, x), w, w * 0.8, if j == 1 then PEARL else crack.colour, heat * (0.82 + 0.18 * sin(t * 13 + i * 2 + j)))
				end
			end
			if reach > 4 and not lite then
				painter.line(crack.fork[1], crack.fork[2], 0.12 * unit, 0.09 * unit, crack.colour, heat)
				painter.line(crack.fork[2], crack.fork[3], 0.09 * unit, 0.03 * unit, crack.colour, heat)
			end
		end

		-- A blade of light splits the shell, and again just before the blast.
		local blade = math.max(0, 1 - math.abs(t - SPLIT - 0.06) / 0.2)
		local second = smooth((t - 2.92) / 0.08) * (1 - blast)
		if blade > 0 then
			painter.line(Y * lift - right * 34 * unit, Y * lift, 0.02, 0.75 * blade * unit, WHITE, blade * 1.4, 3)
			painter.line(Y * lift, Y * lift + right * 34 * unit, 0.75 * blade * unit, 0.02, WHITE, blade * 1.4, 3)
		end
		if second > 0 then
			painter.line(centre - right * 34 * unit * second, centre, 0.01, 0.16 * unit, WHITE, second)
			painter.line(centre, centre + right * 34 * unit * second, 0.16 * unit, 0.01, WHITE, second)
		end

		-- The disk. Near streaks run faster. The part in front of the hole crosses it; the hole hides the rest.
		local lean = 0.16 + 0.34 * smooth((t - 1.1) / 1.4) + 0.05 * sin(t * 2)
		local u = right * cos(lean) + upward * sin(lean)
		local v = (dir * 0.93 - (upward * cos(lean) - right * sin(lean)) * 0.37).Unit
		local spin = t * 3.4 + 7 * smooth((t - 2.3) / 0.7)
		if alive01 > 0.01 then
			for _, streak in streaks do
				local r = radius * streak.r
				local w = streak.width * unit * (0.5 + 0.5 * alive01)
				painter.arc(centre, u, v, r, streak.phase + spin * 2.4 / streak.r ^ 1.5, streak.span, w * streak.tip, w, streak.colour, 0.35 + 0.65 * alive01)
			end
			-- White-hot rim, sized to the outline the camera really sees.
			local away = (view.Position - ground - centre).Magnitude
			local outline = radius / math.sqrt(math.max(0.2, 1 - (radius / away) ^ 2))
			painter.ring(centre, right, upward, outline * 1.1, 0, 0, radius * 0.2, LILAC, 0.6 * alive01 ^ 0.3)
			painter.ring(centre, right, upward, outline * 1.02, 0, 0, radius * 0.075, WHITE, 1)
		end

		-- Lightning from the dark into the hole.
		local storm = smooth((t - 0.6) / 0.15) * hold
		if storm > 0 then
			local roll = math.floor(t * 16)
			for i = 1, if lite then 3 else 6 do
				local pick = Random.new(roll // (1 + i % 3) * 31 + i)
				local spread = (i - (if lite then 2 else 3.5)) / (if lite then 1.5 else 3) + pick:NextNumber(-0.12, 0.12)
				local from = centre + (right * spread * 15 + upward * (13 - math.abs(spread) * 5)) * unit - dir * 3 * unit
				local to = centre + ((right * spread * 0.9 + upward).Unit * radius * 0.98)
				local last = from
				local steps = if lite then 6 else 9
				for j = 1, steps do
					local x = j / steps
					local jag = (right * pick:NextNumber(-1, 1) + upward * pick:NextNumber(-1, 1)) * 1.5 * unit * (1 - x)
					local p = from:Lerp(to, x) + jag
					painter.line(last, p, 0.17 * unit, 0.17 * unit, if i % 2 == 0 then PEARL else LILAC, storm * (0.7 + 0.3 * sin(roll * 5 + i)))
					if j == 3 and not lite then
						local side1 = p + (right * pick:NextNumber(-2.6, 2.6) + upward * pick:NextNumber(-0.5, 2)) * unit
						painter.line(p, side1, 0.09 * unit, 0.06 * unit, VIOLET, storm)
						painter.line(side1, side1 + (right * pick:NextNumber(-1.6, 1.6) + upward * pick:NextNumber(-1, 1)) * unit, 0.06 * unit, 0.01, VIOLET, storm)
					end
					last = p
				end
			end
		end

		-- Light falling in, then thrown out.
		if since < 0 then
			local load = smooth((t - 0.45) / 0.4) * hold
			local speed = 0.9 + 1.4 * smooth((t - 2.3) / 0.6)
			for i, ray in rays do
				if load > 0 and (not lite or i % 2 == 0) then
					local x = (t * speed * ray.long + ray.phase) % 1
					local r = mix(17, 1, x ^ 1.6) * unit
					local at = centre + ray.way * r
					if at.Y > 0.3 then
						painter.line(at, at + ray.way * ray.long * 1.1 * unit, 0.02, 0.12 * unit, ray.colour, load * sin(x * math.pi))
					end
				end
			end
		else
			local x = since / 0.62
			if x < 1 then
				for _, ray in rays do
					local flat = (ray.way - dir * ray.way:Dot(dir) * 0.8).Unit -- mostly across the view
					local r = mix(1.5, 24, out(x) * (0.55 + 0.45 * ray.phase)) * unit
					painter.line(centre + flat * r, centre + flat * (r + ray.long * 11 * unit * (1 - x)), 0.08 * unit, 0.6 * unit * (1 - x), ray.colour, 1.3 * (1 - x))
				end
			end
		end

		-- The column comes first, then five waves 66 ms apart.
		if since >= 0 and since < 1 then
			local thin = 1 - smooth((since - 0.05) / 0.75)
			local top = Y * 48 * unit
			for i = -4, 4 do
				local lane = right * i * 0.62 * unit * (0.5 + 0.7 * smooth(since / 0.3))
				local colour = if i == 0 then WHITE elseif math.abs(i) == 1 then PEARL else MIX[1 + (i + 4) % 4]
				local w = (if math.abs(i) < 2 then 1.5 else 0.5) * unit * thin
				painter.line(lane + Y * 0.1, lane + top * smooth(since / 0.07), w, w, colour, thin * (if math.abs(i) < 2 then 1.6 - since * 5 else 1))
			end
		end
		for i = 0, 4 do
			local x = (since - 0.04 - i * 0.066) / 0.95
			if x > 0 and x < 1 then
				local r = 21 * out(x) * unit
				local colour = ({ PEARL, TEAL, PINK, VIOLET, TEAL })[i + 1]
				local w = (0.95 * (1 - x) + 0.1) * unit
				local strength = 1 - smooth((x - 0.55) / 0.45)
				painter.ring(Y * (0.3 + i * 0.03), X, Z, r, i, 0, w, colour, strength, 6)
				painter.ring(centre - dir * (2 + i) * unit, right, upward, r * 0.72, i, 0, w * 0.6, colour, strength * 0.9, 6)
			end
		end

		-- A broken halo behind the portrait.
		local halo = smooth((t - 3.75) / 0.35) * (1 - smooth((t - LENGTH) / 0.25))
		if halo > 0 then
			local at = Y * rise - dir * petRadius * 0.9
			local r = petRadius * mix(2.3, 1.62, smooth((t - 3.75) / 0.6))
			for i = 0, 2 do
				painter.arc(at, right, upward, r, t * 0.9 + i * TAU / 3, 1.5, 0.02, 0.17 * unit, if i % 2 == 0 then TEAL else PINK, halo)
				painter.arc(at, right, upward, r * 1.1, -t * 0.7 + i * TAU / 3, 1.1, 0.1 * unit, 0.02, if i == 1 then PEARL else VIOLET, halo)
			end
		end
		painter.finish()

		-------------------------------------------- solid things
		hole.Transparency = if radius > 0.05 then 0 else 1
		hole.Size = Vector3.one * math.max(0.05, radius * 2)
		hole.Position = ground + centre
		local ball = if since < 0 then 0.34 * second else 5 * smooth(since / 0.05) * (1 - smooth((since - 0.07) / 0.17))
		flash.Transparency = if ball > 0.02 then 0 else 1
		flash.Size = Vector3.one * math.max(0.05, ball * 2 * unit)
		flash.Position = ground + centre
		lamp.Position = ground + Y * math.max(height, 2) + (if close > 0 then dir * petRadius * 2.6 * close else Vector3.zero)
		light.Color = if close > 0.5 then PEARL else LILAC
		light.Brightness = if since < 0 then 3.2 * alive01 + 2 * blade else 9 * math.exp(-since * 9) + 1.5 * close * (1 - smooth((t - LENGTH) / 0.4))
		bubbles.Enabled = t > 0.6 and t < HIT

		if t < SPLIT then
			local sway = sin(t * 38) * 0.05 * (t / SPLIT) ^ 2 * 2
			body.CFrame = middle * CFrame.Angles(sway * 0.5, 0, sway)
		else
			if not opened then
				opened = true
				egg:Destroy()
				for _, shard in shards do
					shard.part.Parent = root
				end
			end
			local wander = smooth((t - SPLIT - 0.05) / 0.75)
			for i, shard in shards do
				if t > HIT - 0.15 then
					shard.part.Transparency = 1
				else
					local angle = i * TAU / #shards + t * 2.3 + 4 * fall
					local target = centre + (u * cos(angle) + v * sin(angle)) * (radius * 1.7 + 1.2 * unit) + upward * sin(i * 2.4) * 1.3 * unit
					local from = CFrame.new(Y * lift) * middle.Rotation * (shard.offset + shard.out * 0.3 * scale)
					local at = from.Position:Lerp(target, wander):Lerp(centre, fall)
					shard.part.CFrame = CFrame.new(ground + at) * from.Rotation * CFrame.Angles(t * wander * 3, t * wander * 2 + i, 0)
					shard.part.Size = shard.size * (1 - 0.45 * wander) * math.max(0.04, 1 - fall)
				end
			end
		end
		local glow = smooth((t - SPLIT + 0.04) / 0.05) * (1 - smooth((t - 0.6) / 0.22))
		core.Transparency = if glow > 0.02 then 0 else 1
		core.Size = Vector3.one * math.max(0.05, wide * 0.8 * glow)
		core.CFrame = CFrame.new(ground + centre)

		for i, rock in rocks do
			local x = out((t - 0.55 - rock.late) / 1.1)
			if x <= 0 or t > HIT - 0.12 then
				rock.part.Transparency = 1
			else
				local angle = sideAngle + rock.angle + t * 0.42 + fall * 3
				local r = mix(14 * unit, rock.r, x)
				local at = (X * cos(angle) + Z * sin(angle)) * r + Y * (rock.height * x + 0.3 * sin(t * 2 + i))
				at = at:Lerp(centre, fall)
				rock.part.Transparency = 0
				rock.part.Size = rock.size * math.max(0.05, smooth(x * 3) * (1 - fall * 0.9))
				rock.part.CFrame = CFrame.new(ground + at) * CFrame.Angles(rock.spin.X * t, rock.spin.Y * t, rock.spin.Z * t)
			end
		end

		if since >= 0.1 then
			if not revealed then
				revealed = true
				pet:ScaleTo(full * 0.05)
				pet.Parent = root
				local sparks = MutationFx.apply(pet, hatch.mutation, 1.5)
				if sparks then
					sparks:Emit(8)
				end
			end
			local x = math.clamp((since - 0.1) / 0.5, 0, 1)
			local grown = 1 + 2.2 * (x - 1) ^ 3 + 1.2 * (x - 1) ^ 2
			local leave = math.clamp((t - LENGTH) / RETURN, 0, 1)
			local at = ground + Y * (rise + 0.12 * sin(t * 2.6) * close)
			local turn = -TAU * 2.5 * (1 - out((since - 0.1) / 0.85)) + 0.14 * sin((t - 4.3) * 2.2) * close
			local facing = CFrame.lookAt(at, Vector3.new(view.Position.X, mix(at.Y, view.Position.Y, 0.35), view.Position.Z)) * CFrame.Angles(0, turn, 0)
			local character = Players.LocalPlayer.Character
			if leave > 0 and character then
				facing = facing:Lerp(CFrame.new(character:GetPivot().Position) * facing.Rotation, leave * leave)
			end
			pet:ScaleTo(full * math.max(0.05, grown * (1 - smooth(leave))))
			pet:PivotTo(facing)
		end
	end

	local ok, problem = pcall(function()
		while alive() do
			local t = os.clock() - start
			if t >= LENGTH + RETURN then
				break
			end
			if t >= nextCheck then
				nextCheck = t + 0.1
				if arrived() then
					break
				end
			end
			frame(t)
			RunService.PreRender:Wait()
		end
		ended = true
	end)
	giveBack()
	if letGo == giveBack then
		letGo = nil
	end
	root:SetAttribute("Peak", painter.peak())
	egg:Destroy()
	pet:Destroy()
	if not ok then
		warn("Supernova stopped:", problem)
	end
	-- Before the shell has opened the shorter reveal can still take over.
	return ended or os.clock() - start > SPLIT
end

-- Gives the camera and the world back at once, so the next show starts from a clean view.
function HatchSupernova.release()
	if letGo then
		letGo()
		letGo = nil
	end
end

return HatchSupernova
