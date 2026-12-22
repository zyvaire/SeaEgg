-- Edit-mode builder for Workspace.SeaEggTestLane. Paste into the Studio command bar to rebuild.
-- Saves the original lighting once in ServerStorage.SeaEggOriginalSettings before changing it.
-- RemoveTestLane.luau removes the lane; RemoveSanctuary.luau restores the original settings.
local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local FLOOR = 60 -- top of the sand
local LEVEL = FLOOR + 14 -- depth of the normal trip
local WIDTH, LENGTH, HEIGHT = 90, 200, 60

local rgb = Color3.fromRGB
local SAND, ROCK, DEEP = rgb(226, 205, 160), rgb(74, 104, 128), rgb(38, 96, 126)
local GOLD, AMBER, BLUE, CORAL = rgb(240, 180, 60), rgb(255, 190, 90), rgb(40, 130, 255), rgb(240, 110, 130)

local old = workspace:FindFirstChild("SeaEggTestLane")
if old then
	old:Destroy()
end
local lane = Instance.new("Model")
lane.Name = "SeaEggTestLane"

local function group(name)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = lane
	return folder
end

local function part(parent, name, size, cframe, color, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props or {} do
		p[key] = value
	end
	p.Parent = parent
	return p
end

-- A ring (or arc) of blocks in the XY plane, facing along Z.
local function ring(parent, name, center, radius, thickness, color, fromDeg, toDeg, count)
	local step = (toDeg - fromDeg) / count
	local length = 2 * (radius + thickness / 2) * math.tan(math.rad(step / 2)) + 0.05
	for i = 1, count do
		local angle = math.rad(fromDeg + (i - 0.5) * step)
		part(parent, name, Vector3.new(length, thickness, thickness),
			CFrame.new(center) * CFrame.Angles(0, 0, angle) * CFrame.new(0, radius, 0), color)
	end
end

local bounds = group("Bounds")
part(bounds, "SandFloor", Vector3.new(WIDTH, 4, LENGTH), CFrame.new(0, FLOOR - 2, LENGTH / 2), SAND,
	{ Material = Enum.Material.Sand })
local glass = { Transparency = 0.8, CastShadow = false }
for _, side in { -1, 1 } do
	part(bounds, "SideWall", Vector3.new(4, HEIGHT, LENGTH),
		CFrame.new(side * (WIDTH / 2 + 2), FLOOR + HEIGHT / 2, LENGTH / 2), rgb(70, 170, 210), glass)
	-- Rocky feet keep the border readable at swim level.
	for z = 8, LENGTH, 16 do
		local tall = 9 + (z * 7 + side * 3) % 11
		part(bounds, "BorderRock", Vector3.new(7, tall, 17),
			CFrame.new(side * (WIDTH / 2 - 1), FLOOR + tall / 2 - 1, z) * CFrame.Angles(0, side * math.rad(z % 14), 0),
			ROCK, { Material = Enum.Material.Slate })
	end
end
part(bounds, "HomeWall", Vector3.new(WIDTH + 8, HEIGHT, 4), CFrame.new(0, FLOOR + HEIGHT / 2, -2), rgb(70, 170, 210), glass)
part(bounds, "FarWall", Vector3.new(WIDTH + 8, HEIGHT, 4), CFrame.new(0, FLOOR + HEIGHT / 2, LENGTH + 2), rgb(70, 170, 210), glass)
part(bounds, "Ceiling", Vector3.new(WIDTH + 8, 4, LENGTH + 8), CFrame.new(0, FLOOR + HEIGHT + 2, LENGTH / 2),
	rgb(150, 230, 245), { Transparency = 0.55, CastShadow = false })

local course = group("Course")
part(course, "HomePad", Vector3.new(16, LEVEL - 3 - FLOOR, 12), CFrame.new(0, (FLOOR + LEVEL - 3) / 2, 12), ROCK,
	{ Material = Enum.Material.Slate })
local spawn = Instance.new("SpawnLocation")
spawn.Name = "SafeSpawn"
spawn.Anchored = true
spawn.CanCollide = false
spawn.Neutral = true
spawn.Duration = 0
spawn.Size = Vector3.new(10, 0.4, 8)
spawn.CFrame = CFrame.new(0, LEVEL - 3, 12) * CFrame.Angles(0, math.pi, 0) -- faces +Z
spawn.Color = rgb(60, 210, 200)
spawn.Material = Enum.Material.SmoothPlastic
spawn.Parent = course

-- Gold home arch: 32 studs clear, with a split amber shell on top.
for _, side in { -1, 1 } do
	part(course, "ArchPillar", Vector3.new(5, 18, 5), CFrame.new(side * 18.5, FLOOR + 9, 34), GOLD)
	part(course, "ArchShell", Vector3.new(6, 9, 2), CFrame.new(side * 3, FLOOR + 42, 34) * CFrame.Angles(0, 0, side * math.rad(-28)), AMBER,
		{ Material = Enum.Material.Neon })
end
ring(course, "ArchCurve", Vector3.new(0, FLOOR + 18, 34), 18.5, 5, GOLD, -90, 90, 14)

ring(course, "BlueHoop", Vector3.new(0, LEVEL, 100), 10, 2, BLUE, 0, 360, 20)
ring(course, "BonusHoop", Vector3.new(-22, FLOOR + 44, 130), 8, 1.6, CORAL, 0, 360, 18)

part(course, "SideObstacle", Vector3.new(16, 36, 14), CFrame.new(24, FLOOR + 17, 68) * CFrame.Angles(0, math.rad(18), 0), ROCK,
	{ Material = Enum.Material.Slate })
part(course, "SideObstacleLedge", Vector3.new(12, 14, 12), CFrame.new(15, FLOOR + 6, 73) * CFrame.Angles(0, math.rad(-24), 0), ROCK,
	{ Material = Enum.Material.Slate })

-- Egg marker: stacked discs following an egg profile, alternating stripe colours.
local EGG_HEIGHT, SLICES = 18, 18
for i = 1, SLICES do
	local t = (i - 0.5) / SLICES
	local radius = 6.6 * math.sqrt(math.max(0, 1 - (2 * t - 1) ^ 2)) * (1.12 - 0.3 * t)
	local color = if i % 4 < 2 then rgb(250, 190, 50) else rgb(255, 245, 205)
	part(course, "EggMarker", Vector3.new(EGG_HEIGHT / SLICES, radius * 2, radius * 2),
		CFrame.new(0, LEVEL - EGG_HEIGHT / 2 + t * EGG_HEIGHT, 180) * CFrame.Angles(0, 0, math.pi / 2), color,
		{ Shape = Enum.PartType.Cylinder })
end
part(course, "EggNest", Vector3.new(5, 18, 18), CFrame.new(0, FLOOR + 2.5, 180) * CFrame.Angles(0, 0, math.pi / 2), CORAL,
	{ Shape = Enum.PartType.Cylinder })

-- Depth: big quiet shapes beyond the glass. No collision, queries or shadows.
local backdrop = group("Backdrop")
local ghost = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
part(backdrop, "OuterSeabed", Vector3.new(900, 1, 900), CFrame.new(0, FLOOR - 5, 100), rgb(120, 160, 160), ghost)
local random = Random.new(7)
for i = 1, 26 do
	local side = if i % 2 == 0 then 1 else -1
	local size = Vector3.new(random:NextNumber(24, 50), random:NextNumber(35, 95), random:NextNumber(24, 50))
	local at = if i <= 20
		then Vector3.new(side * random:NextNumber(85, 150), 0, i * 14 - 40)
		else Vector3.new((i - 23.5) * 44, 0, random:NextNumber(265, 330))
	part(backdrop, "Silhouette", size,
		CFrame.new(at.X, FLOOR + size.Y / 2 - 8, at.Z) * CFrame.Angles(0, random:NextNumber(0, 3), math.rad(random:NextNumber(-8, 8))),
		DEEP, ghost)
end
lane.Parent = workspace

-- Save originals exactly once, then apply the underwater look.
local lightingValues = {
	Ambient = rgb(96, 140, 160),
	OutdoorAmbient = rgb(110, 160, 180),
	Brightness = 2.4,
}
local effectValues = {
	Atmosphere = { Density = 0.36, Offset = 0, Color = rgb(150, 215, 225), Decay = rgb(60, 140, 170), Glare = 0, Haze = 1.4 },
	DepthOfField = { Enabled = false },
	SunRays = { Enabled = false },
}
local saved = ServerStorage:FindFirstChild("SeaEggOriginalSettings")
if not saved then
	saved = Instance.new("Configuration")
	saved.Name = "SeaEggOriginalSettings"
	for key in lightingValues do
		saved:SetAttribute("Lighting_" .. key, Lighting[key])
	end
	for name, values in effectValues do
		local effect = Lighting:FindFirstChild(name)
		for key in values do
			if effect then
				saved:SetAttribute(name .. "_" .. key, effect[key])
			end
		end
	end
	saved:SetAttribute("StarterPlayer_EnableMouseLockOption", StarterPlayer.EnableMouseLockOption)
	local baseSpawn = workspace:FindFirstChild("SpawnLocation")
	if baseSpawn then
		saved:SetAttribute("BaseplateSpawn_Enabled", baseSpawn.Enabled)
	end
	saved.Parent = ServerStorage
end
for key, value in lightingValues do
	Lighting[key] = value
end
for name, values in effectValues do
	local effect = Lighting:FindFirstChild(name)
	for key, value in values do
		if effect then
			effect[key] = value
		end
	end
end
local tint = Lighting:FindFirstChild("SeaEggTint") or Instance.new("ColorCorrectionEffect")
tint.Name = "SeaEggTint"
tint.TintColor = rgb(228, 248, 255)
tint.Saturation = 0.08
tint.Parent = Lighting

StarterPlayer.EnableMouseLockOption = false -- Shift is dash
local baseSpawn = workspace:FindFirstChild("SpawnLocation")
if baseSpawn then
	baseSpawn.Enabled = false -- kept in place, just not used for spawning
end
print("SeaEggTestLane built:", #lane:GetDescendants(), "instances")
