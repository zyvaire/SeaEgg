--!strict
-- Cosmetic only, on this client: the colour of the water around the camera, fish that thread through the coral, large
-- shapes in the haze, swaying fans and grass, drifting specks and stray bubbles. It never touches the diver, the camera
-- or anything a player can use. Phones and low graphics get less of it. Reduce Motion holds the scenery still.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local UserSettings = UserSettings():GetService("UserGameSettings")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("ReefLifeConfig") :: ModuleScript) :: any
local fishShape = shared:WaitForChild("ReefLifeKit"):WaitForChild("ReefFish") :: BasePart

local function lite(): boolean
	local level = UserSettings.SavedQualityLevel.Value
	return UserInputService.TouchEnabled or (level > 0 and level <= 3)
end

local folder = Instance.new("Folder")
folder.Name = "ReefLifeLocal"
folder.Parent = workspace

------------------------------------------------------------------ the colour of the water
local air = Lighting:WaitForChild("Atmosphere") :: Atmosphere
local tint = Lighting:WaitForChild("SeaEggTint") :: ColorCorrectionEffect
local COLOURS, NUMBERS = { "air", "decay", "ambient", "outdoor", "tint", "water" }, { "density", "bright" }
local waters: { BasePart } = {}
task.spawn(function()
	local water = workspace:WaitForChild("SeaEggSanctuary"):WaitForChild("Water")
	table.insert(waters, water:WaitForChild("Surface") :: BasePart)
	for i = 1, 4 do
		table.insert(waters, water:WaitForChild("FarWater" .. i) :: BasePart)
	end
end)
local wanted: { [string]: any } = table.clone(Config.Route[1].mood)
local current: { [string]: any } = table.clone(wanted)
local fresh = true

local function blend(into: { [string]: any }, other: { [string]: any }, amount: number)
	for _, key in COLOURS do
		into[key] = into[key]:Lerp(other[key], amount)
	end
	for _, key in NUMBERS do
		into[key] += (other[key] - into[key]) * amount
	end
end
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function updateMood(eye: Vector3, dt: number)
	local route = Config.Route
	for key, value in route[1].mood do
		wanted[key] = value
	end
	for i = 2, #route do
		blend(wanted, route[i].mood, smooth((eye.Z - route[i - 1].z) / (route[i].z - route[i - 1].z)))
	end
	for _, nest in Config.Nests do
		local amount = smooth((nest.outer - (nest.at - eye).Magnitude) / (nest.outer - nest.inner))
		if amount > 0 then
			blend(wanted, nest.mood, amount)
		end
	end
	blend(current, wanted, if fresh then 1 else 1 - math.exp(-dt * 3 / Config.MoodSeconds))
	fresh = false
	air.Color, air.Decay, air.Density = current.air, current.decay, current.density
	Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness = current.ambient, current.outdoor, current.bright
	tint.TintColor = current.tint
	for _, part in waters do
		part.Color = current.water
	end
end

------------------------------------------------------------------ fish on closed paths
-- Each path is walked by distance, so nobody speeds up on long stretches. Fish lean into the turns.
type Path = { points: { Vector3 }, marks: { number }, spots: { Vector3 }, long: number, middle: Vector3, reach: number }
local STEPS = 14
local function newPath(points: { Vector3 }): Path
	local spots, marks, long, middle = {}, {}, 0, Vector3.zero
	local n = #points
	for i = 1, n do
		local a, b, c, d = points[(i - 2) % n + 1], points[i], points[i % n + 1], points[(i + 1) % n + 1]
		middle += b / n
		for k = 0, STEPS - 1 do
			local f = k / STEPS
			local at = 0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f * f * f)
			if #spots > 0 then
				long += (at - spots[#spots]).Magnitude
			end
			table.insert(spots, at)
			table.insert(marks, long)
		end
	end
	long += (spots[1] - spots[#spots]).Magnitude
	local reach = 0
	for _, at in points do
		reach = math.max(reach, (at - middle).Magnitude)
	end
	return { points = points, marks = marks, spots = spots, long = long, middle = middle, reach = reach }
end
local function along(path: Path, distance: number): Vector3
	distance %= path.long
	local lo, hi = 1, #path.marks
	while lo < hi do
		local mid = (lo + hi + 1) // 2
		if path.marks[mid] <= distance then
			lo = mid
		else
			hi = mid - 1
		end
	end
	local from, to = path.spots[lo], path.spots[lo % #path.spots + 1]
	local stop = path.marks[lo + 1] or path.long
	return from:Lerp(to, (distance - path.marks[lo]) / math.max(stop - path.marks[lo], 0.001))
end

type Swimmer = { part: BasePart, tail: BasePart?, rest: CFrame, joint: CFrame, whale: boolean, path: Path, start: number, speed: number, side: number, up: number, seed: number, ahead: number, sight: number, wag: number }
local swimmers: { Swimmer } = {}
local kit = shared:FindFirstChild("Tidegarden")
local species = {"SunAngel","FlashDart","ReefTang"}
local function addFish(name: string, path: Path, count: number, size: Vector3, colour: Color3, speed: number, spread: number, sight: number, big: boolean)
	for i = 1, count do
		local template = kit and kit:FindFirstChild(name)
		local seed = i * 2.399 + path.long
		local scale = 1 + 0.09 * math.sin(seed * 7)
		local part: BasePart
		local tail: BasePart? = nil
		local joint = CFrame.identity
		local rest = CFrame.identity
		if template and template:IsA("Model") and template.PrimaryPart then
			part = template.PrimaryPart:Clone()
			if big then
				local fin = template:FindFirstChild("Tail")
				if fin and fin:IsA("BasePart") then
					tail = fin:Clone()
					joint = CFrame.new(template:GetAttribute("Joint"))
					rest = joint:Inverse() * part.CFrame:ToObjectSpace(fin.CFrame)
				end
			else
				part.Size *= scale
			end
		else
			part = fishShape:Clone()
			part.Size = size * scale
			part.Color = colour
			part.Transparency = if big then 0.4 else 0
		end
		table.insert(swimmers, {
			part = part, tail = tail, joint = joint, rest = rest, whale = name == "BlueWhale", path = path, start = -i * spread * 1.3 * (0.8 + 0.4 * math.sin(seed)), speed = speed, seed = seed,
			side = math.sin(seed * 3) * spread, up = math.cos(seed * 5) * spread * 0.6, ahead = math.max(1.2, size.Z), sight = sight, wag = if big then 1.4 else 7,
		})
	end
end
local stockedLite = lite()
local function stock()
	for _, s in swimmers do
		s.part:Destroy()
		if s.tail then s.tail:Destroy() end
	end
	table.clear(swimmers)
	local few = lite()
	stockedLite = few
	kit = shared:FindFirstChild("Tidegarden")
	for i, loop in Config.Loops do
		addFish(species[(i-1)%3+1], newPath(loop.points), if few then math.ceil(loop.count / 2) else loop.count, fishShape.Size * loop.size, loop.colour, loop.speed, 1.5, if few then 90 else 150, false)
	end
	for i, shape in Config.Shapes do
		if i <= 2 then
			addFish(if i == 1 then "BlueWhale" else "ReefShark", newPath(shape.points), 1, shape.size, Color3.fromRGB(30, 96, 136), shape.speed, 11, if few then 325 else 420, true)
		end
	end
end
stock()

local parts: { BasePart }, frames: { CFrame } = {}, {}
local function updateFish(eye: Vector3, now: number)
	for _, s in swimmers do
		local tail = s.tail
		-- Unhurried: each one drifts a little ahead of and behind its place.
		local d = now * s.speed + s.start + math.sin(now * 0.31 + s.seed) * s.ahead * 0.8
		local a, b, c = along(s.path, d - s.ahead), along(s.path, d), along(s.path, d + s.ahead)
		if (b-eye).Magnitude > s.sight + (if s.part.Parent then 14 else 0) then
			if s.part.Parent then
				s.part.Parent = nil
				if tail then tail.Parent = nil end
			end
			continue
		end
		local forward = (c - a).Unit
		local right = forward:Cross(Vector3.yAxis).Unit
		local turn = ((c - b).Unit - (b - a).Unit):Dot(right)
		local at = b + right * (s.side + math.sin(now * 0.47 + s.seed * 2) * 0.5) + Vector3.new(0, s.up + math.sin(now * 0.6 + s.seed) * 0.4, 0)
		local phase = now * s.wag + s.seed
		local world = CFrame.lookAlong(at, forward) * CFrame.Angles(0, math.sin(phase) * (if tail then 0.025 else 0.12), -math.clamp(turn * 1.6, -0.75, 0.75))
		if not s.part.Parent then s.part.Parent = folder end
		table.insert(parts, s.part)
		table.insert(frames, world)
		if tail then
			if not tail.Parent then tail.Parent = folder end
			local swing = math.sin(phase - 0.55) * 0.19
			local bend = if s.whale then CFrame.Angles(swing,0,0) else CFrame.Angles(0,swing,0)
			table.insert(parts,tail)
			table.insert(frames,world * s.joint * bend * s.rest)
		end
	end
end

------------------------------------------------------------------ fans and grass
type Frond = { part: BasePart, foot: CFrame, rest: CFrame, seed: number, soft: number }
local fronds: { [Instance]: Frond } = {}
local nearFronds: { Frond } = {}
local function addFrond(part: Instance)
	if part:IsA("BasePart") then
		local foot = part.CFrame * CFrame.new(0, -part.Size.Y / 2, 0)
		fronds[part] = {
			part = part, foot = foot, rest = CFrame.new(0, part.Size.Y / 2, 0), seed = part.Position.X * 0.13 + part.Position.Z * 0.09,
			soft = if part.Name == "SeaGrass" then 0.11 else 0.045,
		}
	end
end
CollectionService:GetInstanceAddedSignal("SeaEggSway"):Connect(addFrond)
CollectionService:GetInstanceRemovedSignal("SeaEggSway"):Connect(function(part)
	fronds[part] = nil
end)
for _, part in CollectionService:GetTagged("SeaEggSway") do
	addFrond(part)
end
local function findFronds(eye: Vector3, reach: number)
	table.clear(nearFronds)
	for _, f in fronds do
		if (f.foot.Position - eye).Magnitude < reach then
			table.insert(nearFronds, f)
		end
	end
end
local function updateFronds(now: number)
	for _, f in nearFronds do
		-- One slow surge crosses the reef; each plant answers it in its own time.
		local surge = math.sin(now * 0.62 + f.seed) + 0.35 * math.sin(now * 1.37 + f.seed * 3.1)
		table.insert(parts, f.part)
		table.insert(frames, f.foot * CFrame.Angles(surge * f.soft, 0, math.cos(now * 0.53 + f.seed * 1.7) * f.soft * 0.5) * f.rest)
	end
end

------------------------------------------------------------------ specks and bubbles
local function pin(name: string, at: Vector3, size: Vector3): BasePart
	local p = Instance.new("Part")
	p.Name, p.Size, p.Position, p.Transparency = name, size, at, 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = folder
	return p
end
local function fade(peak: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, peak), NumberSequenceKeypoint.new(0.7, peak), NumberSequenceKeypoint.new(1, 1) })
end
local specks = pin("Specks", Vector3.new(0, 80, 500), Vector3.new(70, 34, 70))
local drift = Instance.new("ParticleEmitter")
drift.Texture = "rbxasset://textures/whiteCircle.png"
drift.Size = NumberSequence.new(0.07, 0.05)
drift.Transparency = fade(0.45)
drift.Color = ColorSequence.new(Color3.fromRGB(226, 248, 238))
drift.LightEmission, drift.LightInfluence = 0.5, 0.6
drift.Lifetime = NumberRange.new(6, 10)
drift.Speed = NumberRange.new(0.2, 0.7)
drift.SpreadAngle = Vector2.new(180, 180)
drift.Acceleration = Vector3.new(0.05, -0.02, 0.03)
drift.Rate = if lite() then 5 else 14
drift.Parent = specks

local moon = Config.Nests[3].at
local motes = pin("MoonMotes", moon + Vector3.new(2, 4, 4), Vector3.new(52, 20, 48))
local glimmer = Instance.new("ParticleEmitter")
glimmer.Texture = "rbxasset://textures/glow.png"
glimmer.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 0.42), NumberSequenceKeypoint.new(1, 0.1) })
glimmer.Transparency = fade(0.25)
glimmer.Color = ColorSequence.new(Color3.fromRGB(120, 226, 255), Color3.fromRGB(168, 150, 255))
glimmer.LightEmission, glimmer.LightInfluence = 1, 0
glimmer.Lifetime = NumberRange.new(5, 9)
glimmer.Speed = NumberRange.new(0.3, 0.9)
glimmer.SpreadAngle = Vector2.new(60, 60)
glimmer.Rate = if lite() then 3 else 8
glimmer.Parent = motes

local ember = pin("EmberMotes", Config.Nests[2].at + Vector3.new(6, 2, 10), Vector3.new(44, 12, 36))
local flecks = glimmer:Clone()
flecks.Size = NumberSequence.new(0.16, 0.04)
flecks.Color = ColorSequence.new(Color3.fromRGB(255, 150, 70), Color3.fromRGB(226, 52, 40))
flecks.Rate = if lite() then 2 else 5
flecks.Parent = ember

local vent = pin("Bubbles", Vector3.zero, Vector3.new(1.4, 0.2, 1.4))
local bubbles = Instance.new("ParticleEmitter")
bubbles.Texture = "rbxasset://textures/whiteCircle.png"
bubbles.Size = NumberSequence.new(0.12, 0.34)
bubbles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.8, 0.65), NumberSequenceKeypoint.new(1, 1) })
bubbles.Color = ColorSequence.new(Color3.fromRGB(206, 246, 255))
bubbles.Lifetime = NumberRange.new(3.5, 6)
bubbles.Speed = NumberRange.new(2.5, 4.5)
bubbles.SpreadAngle = Vector2.new(9, 9)
bubbles.EmissionDirection = Enum.NormalId.Top
bubbles.Enabled = false
bubbles.Parent = vent

local bubbleIn = 2
local function updateBubbles(eye: Vector3, dt: number)
	bubbleIn -= dt
	if bubbleIn > 0 then
		return
	end
	bubbleIn = if lite() then 4 + math.random() * 5 else 1.5 + math.random() * 3.5
	local rocks = Config.BubbleRocks
	local at = rocks[math.random(#rocks)]
	if (at - eye).Magnitude < 90 then
		vent.Position = at
		bubbles:Emit(math.random(3, 8))
	end
end

------------------------------------------------------------------ loop
local held, clock, look = 0, 0, 0
RunService.PreRender:Connect(function(dt)
	held += dt
	local few = lite()
	if held < (if few then 1 / 20 else 1 / 45) then
		return
	end
	local step = math.min(held, 0.25)
	held = 0
	local still = GuiService.ReducedMotionEnabled
	if not still then
		clock += step
	end
	local eye = workspace.CurrentCamera.CFrame.Position
	updateMood(eye, step)
	look -= step
	if look <= 0 then
		look = 0.5
		if few ~= stockedLite or kit ~= shared:FindFirstChild("Tidegarden") then stock() end
		findFronds(eye, if few then 45 else 85)
		specks.Position = eye + workspace.CurrentCamera.CFrame.LookVector * 48
		drift.Enabled = not still
		glimmer.Enabled = not still and (eye - moon).Magnitude < 170
		flecks.Enabled = not still and (eye - ember.Position).Magnitude < 150
	end
	if not still then
		updateBubbles(eye, step)
	end
	table.clear(parts)
	table.clear(frames)
	updateFish(eye, clock)
	updateFronds(clock)
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end)
