--!strict
-- Cosmetic only, on this client. Kelp and vines lean, and now and then something small happens nearby: a school
-- passes overhead, blossom drifts down, crystals glow, a clam opens, or a current leans on the kelp.
-- One thing at a time, only what is close enough to see. Reduce Motion stops all of it.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local UserSettings = UserSettings():GetService("UserGameSettings")

local WAIT, WAIT_LITE = NumberRange.new(14, 30), NumberRange.new(26, 50) -- seconds between two events
local SWAY_REACH = 260 -- studs
local PLANT_REACH = 120 -- kelp and vines lean this close
local OPEN = -0.62 -- radians a clam's lid lifts

-- The same rule in every reef script: a touch device, or saved level 1 to 3. On Automatic the saved level is 0.
local function lite(): boolean
	local level = UserSettings.SavedQualityLevel.Value
	return UserInputService.TouchEnabled or (level > 0 and level <= 3)
end
local rng = Random.new()
local function eye(): Vector3
	return workspace.CurrentCamera.CFrame.Position
end
local function nearest(tag: string, reach: number, most: number): { PVInstance }
	local at, found = eye(), {}
	for _, item in CollectionService:GetTagged(tag) do
		if item:IsA("PVInstance") and item:IsDescendantOf(workspace) then
			local away = (item:GetPivot().Position - at).Magnitude
			if away < reach then
				table.insert(found, { item = item, away = away })
			end
		end
	end
	table.sort(found, function(a, b)
		return a.away < b.away
	end)
	local list = {}
	for i = 1, math.min(most, #found) do
		list[i] = found[i].item
	end
	return list
end
-- Calls `each` with 0 to 1 on every frame for so many seconds. Reduce Motion ends it at once, at 1.
local function play(seconds: number, each: (number, number) -> ())
	local t = 0
	while t < seconds and not GuiService.ReducedMotionEnabled do
		each(t / seconds, t)
		t += RunService.PreRender:Wait()
	end
	each(1, seconds)
end
local function swell(k: number): number
	return math.sin(math.clamp(k, 0, 1) * math.pi) ^ 2
end

------------------------------------------------------------------ the crown
type Bough = { part: BasePart, rest: CFrame, phase: number, root: CFrame?, back: CFrame } -- root: where it is held, for plants that lean
local boughs: { [Instance]: Bough } = {}
local function addBough(part: Instance)
	if part:IsA("BasePart") then
		boughs[part] = {
			part = part, rest = part.CFrame, phase = (part.Position.X + part.Position.Z) * 0.05,
			root = if part:GetAttribute("Rooted") then part:GetPivot() else nil, back = part.PivotOffset:Inverse(),
		}
	end
end
CollectionService:GetInstanceAddedSignal("SeaEggSway"):Connect(addBough)
CollectionService:GetInstanceRemovedSignal("SeaEggSway"):Connect(function(part)
	boughs[part] = nil
end)
for _, part in CollectionService:GetTagged("SeaEggSway") do
	addBough(part)
end
local clock, since = 0, 0
RunService.PreRender:Connect(function(dt)
	since += dt
	if since < 1 / 30 then
		return
	end
	if not GuiService.ReducedMotionEnabled then
		clock += math.min(since, 0.2)
		local at = eye()
		local parts, frames = {}, {}
		local near = if lite() then PLANT_REACH * 0.5 else PLANT_REACH
		for _, b in boughs do
			local root = b.root
			if (b.rest.Position - at).Magnitude < (if root then near else SWAY_REACH) then
				local a = clock * (if root then 1.1 else 0.55) + b.phase
				table.insert(parts, b.part)
				table.insert(frames, if root
					then root * CFrame.Angles(math.sin(a) * 0.05, 0, math.sin(a * 0.7 + 1) * 0.07) * b.back
					else b.rest * CFrame.new(0, math.sin(a) * 0.35, 0) * CFrame.Angles(math.sin(a * 0.8) * 0.014, 0, math.cos(a) * 0.014))
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
	since = 0
end)

------------------------------------------------------------------ events
-- Each returns false when there is nothing of its kind nearby.
local Events: { [string]: () -> boolean } = {}

-- A school follows the lane, high above it: over the arch and between the hanging islands.
function Events.school()
	local kit = (ReplicatedStorage:WaitForChild("SeaEgg") :: any):FindFirstChild("Tidegarden")
	local model = kit and kit:FindFirstChild("FlashDart")
	local at = eye()
	if not (model and model:IsA("Model") and model.PrimaryPart) or at.Z < 330 then
		return false
	end
	local main = model.PrimaryPart :: BasePart
	local turn = main:GetPivot():ToObjectSpace(main.CFrame).Rotation
	local home = Instance.new("Folder")
	home.Name = "PassingSchool"
	local fish, frames, own = {}, {}, {}
	for i = 1, if lite() then 9 else 18 do
		local p = main:Clone()
		p.Size *= 1.7
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Parent = home
		fish[i] = p
		own[i] = Vector3.new(rng:NextNumber(-5, 5), rng:NextNumber(-3, 3), rng:NextNumber(-14, 14))
	end
	local way = if rng:NextNumber() < 0.5 then 1 else -1
	home.Parent = workspace
	play(17, function(k, t)
		local z = at.Z - way * 130 + way * 260 * k
		local clear = math.max(math.abs(k - 0.5) * 2 - 0.84, 0) / 0.16 -- fades in and out at the two ends
		for i, p in fish do
			local o = own[i]
			local a = (z + o.Z) * 0.035
			local wag = math.sin(t * 9 + i) * 0.13
			local ahead = Vector3.new(math.cos(a) * 0.32, 0, 1) * way
			local spot = Vector3.new(math.sin(a) * 9 + o.X, 125 + o.Y + math.sin(t * 0.8 + i) * 0.5, z + o.Z)
			frames[i] = CFrame.lookAlong(spot, ahead) * CFrame.Angles(0, wag, 0) * turn
			p.Transparency = clear
		end
		workspace:BulkMoveTo(fish, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
	home:Destroy()
	return true
end

-- Blossom lets go of the crown and sinks.
function Events.blossom()
	local crown = nearest("SeaEggCrown", 260, if lite() then 2 else 5)
	if #crown == 0 then
		return false
	end
	for _, part in crown do
		local p = Instance.new("ParticleEmitter")
		p.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		p.Color = ColorSequence.new(Color3.fromRGB(255, 176, 220), Color3.fromRGB(255, 112, 215))
		p.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.15, 0.9), NumberSequenceKeypoint.new(1, 0.3) })
		p.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.15), NumberSequenceKeypoint.new(1, 1) })
		p.Lifetime, p.Speed, p.SpreadAngle = NumberRange.new(7, 11), NumberRange.new(0.4, 1.4), Vector2.new(180, 180)
		p.Acceleration, p.RotSpeed, p.LightEmission, p.Rate = Vector3.new(0.15, -0.5, 0.1), NumberRange.new(-40, 40), 0.5, if part.Size.X > 40 then 30 else 7
		p.Parent = part
		task.delay(6, function()
			p.Enabled = false
			task.wait(11)
			p:Destroy()
		end)
	end
	task.wait(6)
	return true
end

-- One crystal cluster after another lights up.
function Events.crystals()
	local list = nearest("SeaEggCrystal", 150, if lite() then 2 else 4)
	if #list == 0 then
		return false
	end
	local lights = {}
	for i, item in list do
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(134, 255, 247), 24, 0, false
		light.Parent = if item:IsA("Model") then item:FindFirstChildWhichIsA("BasePart", true) else item
		lights[i] = light
	end
	play(4.5, function(_, t)
		for i, light in lights do
			light.Brightness = 3.2 * swell((t - i * 0.5) / 2.4)
		end
	end)
	for _, light in lights do
		light:Destroy()
	end
	return true
end

-- What a clam breathes out.
local function puff(from: BasePart, spot: Vector3)
	local mouth = Instance.new("Attachment")
	mouth.Parent = from
	mouth.WorldPosition = spot
	local p = Instance.new("ParticleEmitter")
	p.Texture = "rbxasset://textures/whiteCircle.png"
	p.Color = ColorSequence.new(Color3.fromRGB(214, 250, 255))
	p.Size, p.Transparency = NumberSequence.new(0.18, 0.5), NumberSequence.new(0.35, 1)
	p.Lifetime, p.Speed, p.SpreadAngle = NumberRange.new(2, 4), NumberRange.new(2, 5), Vector2.new(22, 22)
	p.Acceleration, p.Rate, p.LightEmission = Vector3.new(0, 1.5, 0), 0, 0.4
	p.Parent = mouth
	p:Emit(14)
	task.delay(5, mouth.Destroy, mouth)
end
-- An open clam: the pearl glows and it breathes out. One with a lid lifts it first.
function Events.clam()
	local clam = nearest("SeaEggClam", 120, 1)[1]
	local lid = clam and clam:FindFirstChild("ClamLid")
	if not (lid and lid:IsA("BasePart")) then
		local body = clam and clam:FindFirstChildWhichIsA("BasePart")
		if not body then
			return false
		end
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness, glow.Shadows = Color3.fromRGB(255, 236, 206), 12, 0, false
		glow.Parent = body
		puff(body, body.Position)
		play(5, function(k)
			glow.Brightness = 1.6 * swell(k)
		end)
		glow:Destroy()
		return true
	end
	local shut = lid:GetPivot()
	local puffed = false
	play(8, function(k)
		local lift = math.clamp(math.min(k * 5, (1 - k) * 9), 0, 1)
		lift = lift * lift * (3 - 2 * lift)
		lid:PivotTo(shut * CFrame.Angles(OPEN * lift, 0, 0))
		if k > 0.12 and not puffed then
			puffed = true
			puff(lid, lid.Position)
		end
	end)
	return true
end

-- A current passes. ReefAmbience reads Gust and leans the kelp further.
function Events.current()
	local ambience = script.Parent:FindFirstChild("ReefAmbience")
	if not ambience or #nearest("SeaEggKelp", 110, 1) == 0 then
		return false
	end
	play(9, function(k)
		ambience:SetAttribute("Gust", if k >= 1 then nil else swell(k))
	end)
	return true
end

local ORDER = { "current", "school", "clam", "blossom", "crystals" }
local turn = rng:NextInteger(1, #ORDER)
task.spawn(function()
	while true do
		local pause = if lite() then WAIT_LITE else WAIT
		task.wait(rng:NextNumber(pause.Min, pause.Max))
		if not GuiService.ReducedMotionEnabled then
			for _ = 1, #ORDER do -- the next one that has something nearby
				turn = turn % #ORDER + 1
				if Events[ORDER[turn]]() then
					break
				end
			end
		end
	end
end)
