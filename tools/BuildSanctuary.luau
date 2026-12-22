-- Edit-mode builder for Workspace.SeaEggSanctuary. Needs ServerStorage.SeaEggKit (BuildReefKit).
-- Imported models are used from ServerStorage.SeaEggAssets when present; otherwise a simple
-- stand-in named TEMP_<asset> is built. Rebuilding replaces the previous sanctuary only.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local rgb = Color3.fromRGB
local rad = math.rad

-- Dimensions in studs. +Z is outbound, home is toward -Z.
local FLOOR = 60 -- top of the sand
local LANE = 100
local PLOT_W = 112 -- along the lane
local PLOT_D = 144 -- away from the lane; both must be multiples of the 8-stud fence
local ROW_GAP = 6
local GATE = 16
local FIRST_ROW = 34 -- near edge of row 1
local LAST_EDGE = FIRST_ROW + PLOT_W * 4 + ROW_GAP * 3 -- 500
local SAFE_LINE = LAST_EDGE + 8
local ARCH = LAST_EDGE + 24
local STUB_END = ARCH + 90
local HOME_END = -24
local HALF = LANE / 2 + PLOT_D + 6 -- swimmable half width
local MID_Z = (HOME_END + STUB_END) / 2
local CEILING = 100

local C = {
	sand = rgb(255, 210, 150),
	rocks = { rgb(96, 128, 160), rgb(84, 108, 150), rgb(116, 148, 172), rgb(112, 116, 164) },
	far = { rgb(70, 146, 176), rgb(92, 176, 200) },
	fan = { rgb(240, 84, 150), rgb(255, 122, 118), rgb(182, 116, 226) },
	sponge = { rgb(255, 142, 66), rgb(236, 96, 146), rgb(255, 196, 84) },
	plate = { rgb(196, 132, 232), rgb(255, 140, 128), rgb(92, 200, 190) },
	stag = { rgb(255, 176, 92), rgb(255, 112, 158), rgb(150, 132, 240) },
	kelp = { rgb(92, 196, 84), rgb(46, 158, 100), rgb(132, 208, 78) },
	wood = rgb(150, 94, 56),
	woodLight = rgb(180, 120, 74),
	woodDark = rgb(108, 64, 40),
	rope = rgb(44, 206, 200),
	amber = rgb(240, 112, 28),
	stone = rgb(150, 156, 178),
	stoneDark = rgb(112, 120, 150),
	lavender = rgb(180, 122, 226),
	pink = rgb(255, 138, 178),
	blush = rgb(255, 206, 196),
	navy = rgb(34, 54, 96),
	teal = rgb(70, 224, 232),
	yellow = rgb(255, 188, 48),
	green = rgb(120, 236, 90),
	cream = rgb(255, 244, 222),
}

return function()
	local kit = assert(ServerStorage:FindFirstChild("SeaEggKit"), "Run BuildReefKit first")
	local assets = ServerStorage:FindFirstChild("SeaEggAssets")
	local random = Random.new(2026)
	-- A fresh copy, so edits to the layout apply without restarting Studio.
	local layout = require(ReplicatedStorage.SeaEgg.BaseLayout:Clone())

	local root = Instance.new("Model")
	root.Name = "SeaEggSanctuary"

	local function group(parent, name, class)
		local g = Instance.new(class or "Folder")
		g.Name = name
		g.Parent = parent
		return g
	end

	-- Decoration by default: no collision, touch, query or shadow unless asked for.
	local function part(parent, name, size, cframe, color, props)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = Enum.Material.SmoothPlastic
		p.Color = color
		for key, value in props or {} do
			p[key] = value
		end
		p.Size = size
		p.CFrame = cframe
		p.Parent = parent
		return p
	end

	-- Cylinder whose round faces point along the given frame's X axis.
	local function disc(parent, name, thickness, diameter, cframe, color, props)
		local p = part(parent, name, Vector3.new(thickness, diameter, diameter), cframe, color, props)
		p.Shape = Enum.PartType.Cylinder
		return p
	end

	local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- stands a disc flat on the floor

	local function ellipsoid(parent, name, size, cframe, color, props)
		local p = part(parent, name, size, cframe, color, props)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end

	local function light(parent, color, range, brightness)
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = range
		l.Brightness = brightness
		l.Shadows = false
		l.Parent = parent
		return l
	end

	-- Pairs a detailed part with a simple one of the same size, place and colour. The simple one is
	-- invisible in the saved place; ReefDetail swaps them on each client by distance.
	local function addFar(near, simple, farAt)
		local far = simple:Clone()
		far.Name = near.Name .. "Far"
		far.Size = near.Size
		far.CFrame = near.CFrame
		far.Color = near.Color
		far.Material = near.Material
		far.CastShadow = false
		far.Transparency = 1
		far:SetAttribute("FarAt", farAt)
		near:SetAttribute("FarAt", farAt)
		near:AddTag("SeaEggNear")
		far:AddTag("SeaEggFar")
		far.Parent = near.Parent
		return far
	end

	-- Kit piece standing on `at` (its base), scaled per axis.
	local function piece(parent, kind, at, scale, color, name, sink)
		local p = kit[kind]:Clone()
		p.Name = name or kind
		p.Size = kit[kind].Size * scale
		p.Color = color
		p.CFrame = at * CFrame.new(0, p.Size.Y * (0.5 - (sink or 0)), 0)
		p.Parent = parent
		if kit:FindFirstChild(kind .. "Far") then
			addFar(p, kit[kind .. "Far"])
		end
		return p
	end

	-- One stone with an explicit size, turn and lean. Its base sinks into whatever it stands on.
	local function stone(parent, kind, x, z, size, tone, yaw, lean, y)
		local p = kit[kind]:Clone()
		p.Name = "Limestone"
		p.Size = size
		p.Color = C.rocks[tone]
		p.CFrame = CFrame.new(x, (y or FLOOR) + size.Y * (if y then 0.5 else 0.36), z)
			* CFrame.Angles(0, yaw or 0, 0) * CFrame.Angles(lean or 0, 0, (lean or 0) * 0.6)
		p.Parent = parent
		return p
	end

	---------------------------------------------------------------- floor, bounds and water
	local ground = group(root, "Ground")
	local solid = { CanCollide = true, CanQuery = true }
	local length = STUB_END + 20 - (HOME_END - 20)
	part(ground, "SandFloor", Vector3.new(HALF * 2 + 60, 4, length),
		CFrame.new(0, FLOOR - 2, (STUB_END + HOME_END) / 2), C.sand,
		{ CanCollide = true, CanQuery = true, Material = Enum.Material.Sand, CastShadow = false })
	part(ground, "OuterSeabed", Vector3.new(2000, 1, 2000), CFrame.new(0, FLOOR - 2, MID_Z), rgb(72, 140, 160),
		{ Material = Enum.Material.Sand, CastShadow = false })

	local bounds = group(root, "Bounds")
	local wall = { CanCollide = true, Transparency = 1, CastShadow = false }
	local function barrier(name, x0, x1, z0, z1)
		part(bounds, name, Vector3.new(math.max(4, x1 - x0), CEILING, math.max(4, z1 - z0)),
			CFrame.new((x0 + x1) / 2, FLOOR + CEILING / 2, (z0 + z1) / 2), C.teal, wall)
	end
	for _, side in { -1, 1 } do
		barrier("SideWall", side * (HALF + 2), side * (HALF + 2), HOME_END, ARCH)
		barrier("StubWall", side * 52, side * 52, ARCH, STUB_END)
		barrier("ExitShoulder", math.min(side * 25, side * HALF), math.max(side * 25, side * HALF), ARCH, ARCH)
	end
	barrier("HomeWall", -HALF, HALF, HOME_END, HOME_END)
	barrier("StubEnd", -52, 52, STUB_END, STUB_END)
	part(bounds, "SwimCeiling", Vector3.new(HALF * 2 + 8, 4, length), CFrame.new(0, FLOOR + CEILING + 2, (STUB_END + HOME_END) / 2), C.teal, wall)

	---------------------------------------------------------------- water
	-- ReefAmbience draws moving light onto CausticSheet and Surface on each client.
	local water = group(root, "Water", "Model")
	water.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	part(water, "CausticSheet", Vector3.new(HALF * 2, 0.05, STUB_END - HOME_END),
		CFrame.new(0, FLOOR + 0.1, (STUB_END + HOME_END) / 2), C.cream, { Transparency = 1, CastShadow = false })
	local SURFACE = FLOOR + CEILING + 24
	part(water, "Surface", Vector3.new(2000, 1, 2000), CFrame.new(0, SURFACE, MID_Z), rgb(14, 104, 150),
		{ Material = Enum.Material.Neon, CastShadow = false })
	-- The surface melts into the distance instead of ending in a hard line.
	local far = part(water, "Horizon", Vector3.one, CFrame.new(0, SURFACE - 0.8, MID_Z), C.cream, { Transparency = 1, CastShadow = false })
	for _, turn in { 0, 90, 180, 270 } do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		local out = CFrame.Angles(0, rad(turn), 0) * CFrame.Angles(math.pi / 2, 0, 0) -- beams spread along local Y
		a.CFrame, b.CFrame = out * CFrame.new(250, 0, 0), out * CFrame.new(1000, 0, 0)
		a.Parent, b.Parent = far, far
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Width0, beam.Width1 = 500, 2000
		beam.Segments = 6
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(rgb(112, 196, 224))
		beam.Transparency = NumberSequence.new(1, 0)
		beam.Parent = far
	end
	-- Soft light, drawn additively through a mask that ships with Roblox.
	local function softLight(parent, a, b, width0, width1, color, alpha, whole)
		local from, to = Instance.new("Attachment"), Instance.new("Attachment")
		from.CFrame, to.CFrame = a, b
		from.Parent, to.Parent = parent, parent
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = from, to
		beam.Width0, beam.Width1 = width0, width1
		beam.Texture = "rbxasset://textures/shadowblurmask.png"
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = if whole then 1 else 0.02
		beam.TextureSpeed = 0
		if not whole then
			beam:SetTextureOffset(0.5) -- only the middle of the mask: soft across, even along
		end
		beam.Segments = if whole then 1 else 8
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(color)
		beam.Transparency = alpha
		beam.Parent = parent
		return beam
	end
	local sun = part(water, "SunGlow", Vector3.one, CFrame.new(-20, SURFACE - 2.5, 380), C.cream, { Transparency = 1, CastShadow = false })
	for i, spec in { { 620, 0.35 }, { 230, 0.35 } } do
		local half = CFrame.new(0, -i * 0.5, 0) * CFrame.Angles(math.pi / 2, 0, 0) -- lie flat
		softLight(sun, half * CFrame.new(-spec[1] / 2, 0, 0), half * CFrame.new(spec[1] / 2, 0, 0), spec[1], spec[1], rgb(150, 236, 255), NumberSequence.new(spec[2]), true)
	end

	-- Slanting light shafts. They stay beside the lane so the route is never hazy.
	local rays = part(water, "SunShafts", Vector3.one, CFrame.new(0, FLOOR, 0), C.cream, { Transparency = 1, CastShadow = false })
	for _, spec in {
		{ -78, 60, 20 }, { 84, 24, 26 }, { 96, 112, 18 }, { -104, 130, 28 }, { 70, 178, 24 }, { -66, 214, 18 },
		{ 112, 250, 30 }, { -112, 290, 26 }, { 62, 322, 20 }, { -58, 356, 24 }, { 40, 430, 26 }, { -36, 452, 18 },
	} do
		softLight(rays, CFrame.new(spec[1] * 1.45 - 16, CEILING + 22, spec[2] * 1.3 + 34), CFrame.new(spec[1] * 1.45, -8, spec[2] * 1.3), spec[3] * 0.9, spec[3] * 2.1, rgb(150, 226, 240),
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 1) })).FaceCamera = true
	end

	-- Slow drifting specks give the open water scale.
	local drift = part(water, "Drift", Vector3.new(HALF * 1.6, 40, 440), CFrame.new(0, FLOOR + 26, 260), C.cream, { Transparency = 1, CastShadow = false })
	local specks = Instance.new("ParticleEmitter")
	specks.Texture = "rbxasset://textures/glow.png"
	specks.Color = ColorSequence.new(rgb(220, 255, 250))
	specks.Size = NumberSequence.new(0.35)
	specks.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1) })
	specks.Rate = 24
	specks.Lifetime = NumberRange.new(9, 14)
	specks.Speed = NumberRange.new(0.3, 0.9)
	specks.SpreadAngle = Vector2.new(180, 180)
	specks.LightEmission = 0.4
	specks.Parent = drift

	---------------------------------------------------------------- reef edges
	local reef = group(root, "ReefEdges")
	local turn = 0

	-- Kelp blade: three jointed sections, swayed by ReefAmbience through the SeaEggKelp tag.
	local function blade(parent, base, scale, color)
		turn += 1
		local kind = ({ "KelpA", "KelpB", "KelpC" })[turn % 3 + 1]
		local model = group(parent, "Kelp", "Model")
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		for section = 1, 3 do
			local source = kit[kind .. section]
			local p = source:Clone()
			p.Name = "Section" .. section
			p.Size = source.Size * scale
			p.Color = color:Lerp(rgb(190, 240, 120), (section - 1) * 0.13)
			p.CFrame = base * CFrame.new(source:GetAttribute("Centre") * scale)
			p:SetAttribute("Centre", nil)
			p:SetAttribute("Joint", source:GetAttribute("Joint") * scale)
			p.CastShadow = section == 1
			p.Parent = model
		end
		model:SetAttribute("Phase", (base.X * 0.05 + base.Z * 0.08) % 6.28)
		model:AddTag("SeaEggKelp")
	end
	local function kelpBed(parent, x, z, count, scale, y)
		for i = 1, count do
			local a = i * 2.4
			local r = 1.5 * math.sqrt(i) * scale
			blade(parent, CFrame.new(x + math.cos(a) * r, (y or FLOOR) - 0.4, z + math.sin(a) * r * 1.4) * CFrame.Angles(0, a, 0),
				scale * ({ 1, 0.72, 0.86, 0.55, 0.66 })[(i - 1) % 5 + 1], C.kelp[i % 3 + 1])
		end
	end

	-- A coral garden: one dominant shape, two supports, then low accents toward the viewer.
	local function grown(parent, kind, x, y, z, scale, color, facing)
		return piece(parent, kind, CFrame.new(x, y, z) * CFrame.Angles(0, facing, 0), Vector3.new(scale, scale, scale * 1.25), color, nil, 0.05)
	end
	local function garden(parent, x, z, scale, theme, y)
		y = y or FLOOR
		local side = if x >= 0 then 1 else -1
		local facing = side * math.pi / 2
		local toLane = -side
		if theme == 1 then
			grown(parent, "FanCoral1", x, y, z, 1.25 * scale, C.fan[1], facing + 0.25)
			grown(parent, "TubeSponge", x + toLane * 1.5, y, z + 7 * scale, 0.85 * scale, C.sponge[1], 1)
			grown(parent, "PlateCoral", x + toLane * 3.4 * scale, y, z - 5 * scale, 0.62 * scale, C.plate[1], 2)
		elseif theme == 2 then
			grown(parent, "PlateCoral", x, y, z, 1.5 * scale, C.plate[2], 0.6)
			grown(parent, "Staghorn", x + toLane * 3, y, z - 7 * scale, 1.05 * scale, C.stag[1], 1.4)
			grown(parent, "FanCoral2", x + side * 1.5, y, z + 8 * scale, 0.85 * scale, C.fan[3], facing - 0.3)
		else
			grown(parent, "TubeSponge", x, y, z, 1.6 * scale, C.sponge[2], 0.4)
			grown(parent, "FanCoral2", x + side, y, z - 7.5 * scale, 1.05 * scale, C.fan[2], facing + 0.2)
			grown(parent, "Staghorn", x + toLane * 3.2, y, z + 6 * scale, 0.8 * scale, C.stag[3], 0.2)
		end
		grown(parent, "SeaGrass", x + toLane * 4.5 * scale, y, z + 3 * scale, 0.75 * scale, C.kelp[3], 0.4)
		grown(parent, "SeaGrass", x + toLane * 3.5 * scale, y, z - 9 * scale, 0.6 * scale, C.kelp[2], 1.9)
	end

	-- Hand-arranged scenes. `side` is +1 east or -1 west, `z` is the centre along the route.
	local E = HALF
	local scenes = {
		-- Three spires over a kelp hollow.
		Spires = function(m, side, z)
			stone(m, "Spire1", side * (E + 34), z + 2, Vector3.new(36, 82, 34), 1, 0.4, side * 0.05)
			stone(m, "Spire2", side * (E + 22), z + 22, Vector3.new(27, 50, 26), 3, 1.9, -0.08)
			stone(m, "Spire1", side * (E + 27), z - 21, Vector3.new(26, 54, 28), 2, 3.4, 0.1)
			stone(m, "Boulder2", side * (E + 11), z + 13, Vector3.new(17, 13, 20), 4, 0.8)
			stone(m, "Boulder1", side * (E + 9), z - 15, Vector3.new(13, 9, 15), 3, 2.1)
			kelpBed(m, side * (E + 9), z - 1, 5, 1.25)
			garden(m, side * (E + 1), z + 9, 0.8, 1)
		end,
		-- Stepped limestone shelves, each carrying its own planting.
		Shelves = function(m, side, z)
			local y = FLOOR - 1.5
			for i, spec in { { 23, 0, 40, 9, 58, 1 }, { 28, 3, 34, 10, 46, 3 }, { 34, -3, 29, 9, 35, 4 }, { 38, 4, 24, 12, 26, 1 } } do
				stone(m, "Slab" .. (i % 2 + 1), side * (E + spec[1]), z + spec[2], Vector3.new(spec[3], spec[4], spec[5]), spec[6], i * 0.35, 0, y)
				y += spec[4] - 0.8
				if i == 1 then
					garden(m, side * (E + 8.5), z - 13, 0.85, 2, y - 0.3)
				elseif i == 2 then
					garden(m, side * (E + 15.5), z + 9, 0.8, 1, y - 0.3)
				elseif i == 3 then
					kelpBed(m, side * (E + 25), z - 9, 3, 0.75, y)
				end
			end
			stone(m, "Spire2", side * (E + 54), z - 14, Vector3.new(40, 66, 38), 2, 0.9, 0.05)
			stone(m, "Boulder3", side * (E + 7), z + 26, Vector3.new(16, 14, 17), 2, 1.2)
			garden(m, side * (E - 0.5), z + 13, 0.7, 3)
		end,
		-- Two leaning stones and a lintel frame a view of the deeper water.
		Window = function(m, side, z)
			stone(m, "Spire2", side * (E + 21), z - 17, Vector3.new(26, 54, 28), 1, 0.3, 0.1)
			stone(m, "Boulder1", side * (E + 22), z + 17, Vector3.new(22, 46, 23), 4, 1.2, -0.08)
			stone(m, "Slab1", side * (E + 21), z + 1, Vector3.new(22, 11, 54), 3, 0.06, 0.05, FLOOR + 29)
			stone(m, "Boulder3", side * (E + 20), z + 5, Vector3.new(14, 11, 20), 2, 2, 0, FLOOR + 37)
			stone(m, "Boulder2", side * (E + 9), z + 27, Vector3.new(17, 17, 18), 1, 0.4)
			kelpBed(m, side * (E + 25), z - 1, 3, 0.8)
			garden(m, side * (E + 3), z - 9, 0.95, 3)
			grown(m, "FanCoral2", side * (E + 12), FLOOR + 38.5, z - 6, 0.9, C.fan[3], side * math.pi / 2)
		end,
		-- Low sleeping boulders leave the horizon open.
		Boulders = function(m, side, z)
			stone(m, "Boulder3", side * (E + 27), z - 4, Vector3.new(44, 34, 42), 3, 0.7)
			stone(m, "Boulder1", side * (E + 17), z + 22, Vector3.new(28, 21, 25), 1, 2.2)
			stone(m, "Boulder2", side * (E + 9), z - 23, Vector3.new(17, 12, 19), 4, 1.1)
			stone(m, "Boulder1", side * (E + 5), z + 10, Vector3.new(9, 6, 10), 2, 0.2)
			garden(m, side * (E + 1.5), z - 6, 1.1, 2)
			kelpBed(m, side * (E + 7), z + 29, 3, 0.85)
		end,
	}
	for side, order in {
		[1] = { "Boulders", "Shelves", "Spires", "Window", "Boulders", "Spires", "Shelves", "Boulders", "Window" },
		[-1] = { "Spires", "Window", "Boulders", "Shelves", "Spires", "Boulders", "Window", "Shelves", "Boulders" },
	} do
		for i, name in order do
			local m = group(reef, (if side > 0 then "East" else "West") .. i .. name, "Model")
			scenes[name](m, side, 8 + (i - 1) * 58)
		end
	end

	-- Home end: one calm composition, tallest off-centre.
	local WIDER = HALF / 136 -- these rows were composed for a 136-stud half width
	local back = group(reef, "HomeWall", "Model")
	for _, s in {
		{ "Boulder3", -128, -44, 46, 40, 40, 2 }, { "Spire1", -96, -56, 34, 82, 32, 1 }, { "Slab2", -62, -40, 46, 13, 30, 3 },
		{ "Boulder1", -58, -52, 34, 34, 30, 4 }, { "Boulder2", -22, -50, 44, 27, 32, 1 }, { "Slab1", 14, -42, 50, 11, 30, 3 },
		{ "Spire2", 34, -62, 38, 98, 34, 2 }, { "Spire1", 58, -54, 24, 60, 24, 1 }, { "Boulder3", 88, -46, 38, 29, 34, 4 }, { "Boulder1", 124, -44, 44, 45, 38, 3 },
	} do
		stone(back, s[1], s[2] * WIDER, s[3], Vector3.new(s[4] * 1.35, s[5], s[6]), s[7], s[2] * 0.02)
	end
	kelpBed(back, -84 * WIDER, -30, 5, 1.1)
	kelpBed(back, 66 * WIDER, -31, 4, 1)
	for _, g in { { -112, -24, 1.2, 1 }, { -38, -27, 1, 2 }, { 104, -24, 1.2, 3 }, { 20, -26, 0.8, 1 } } do
		garden(back, g[1] * WIDER, g[2], g[3], g[4])
	end

	-- Two receding ridges. Colour, not detail, carries the distance.
	local distance = group(root, "Distance")
	for layer = 1, 2 do
		for i = 1, 26 do
			local a = i / 26 * math.pi * 2 + layer * 0.12
			local reach = if layer == 1 then 1 else 1.42
			local tall = random:NextNumber(46, 92) * (0.8 + layer * 0.25)
			local kind = ({ "Boulder2", "Boulder3", "Spire2", "Boulder1", "Boulder3" })[i % 5 + 1]
			local wide = random:NextNumber(80, 130)
			local p = stone(distance, kind, math.sin(a) * 350 * reach, MID_Z + math.cos(a) * 480 * reach, Vector3.new(wide, tall, wide), 1, i * 1.3)
			p.Name = "FarRidge"
			p.Color = C.far[layer]
			p.CastShadow = false
		end
	end

	-- Fish schools, moved by ReefAmbience. They keep above and beside the route.
	local fish = group(root, "Fish")
	for i, s in {
		{ Vector3.new(-20, 52, 330), 100, 52, 16, 5, 0.9, rgb(44, 98, 140) }, { Vector3.new(50, 60, 120), 110, 46, 14, 6, 1, rgb(50, 110, 150) },
		{ Vector3.new(172, 24, 150), 16, 9, 6, 3, 0.55, rgb(255, 170, 60) }, { Vector3.new(-176, 25, 268), 15, 10, 6, 3, 0.55, rgb(120, 220, 230) },
		{ Vector3.new(-178, 23, 90), 13, 9, 5, 2.6, 0.5, rgb(250, 120, 160) }, { Vector3.new(34, 20, 532), 22, 12, 6, 3.2, 0.6, rgb(255, 210, 80) },
	} do
		local school = group(fish, "School" .. i, "Model")
		school:SetAttribute("Centre", Vector3.new(0, FLOOR, 0) + s[1])
		school:SetAttribute("Reach", Vector2.new(s[2], s[3]))
		school:SetAttribute("Speed", s[5])
		school:AddTag("SeaEggSchool")
		for f = 1, s[4] do
			local p = kit.ReefFish:Clone()
			p.Name = "Fish"
			p.Color = s[7]
			p.Size = kit.ReefFish.Size * Vector3.new(0.42, 0.66, 1) * s[6] * (0.85 + f % 3 * 0.12)
			p.CastShadow = false
			p.CFrame = CFrame.new(school:GetAttribute("Centre") + Vector3.new(s[2] + f % 4 * 2, f % 3 * 1.5, f * 2))
			p.Parent = school
		end
	end

	---------------------------------------------------------------- exit arch and stub
	local exit = group(root, "ExitArch", "Model")
	local RADIUS, SPRING = 27, 16 -- inner opening is about 48 wide
	for _, side in { -1, 1 } do
		for level = 0, 3 do
			part(exit, "Pillar", Vector3.new(8 - level % 2 * 0.7, SPRING / 4 + 0.05, 9 - level % 2 * 0.7),
				CFrame.new(side * (RADIUS + 1), FLOOR + SPRING / 4 * (level + 0.5), ARCH), if level % 2 == 0 then C.stone else C.stoneDark)
		end
		part(exit, "PillarFoot", Vector3.new(11, 2.4, 12), CFrame.new(side * (RADIUS + 1), FLOOR + 1, ARCH), C.stoneDark)
		part(exit, "PillarCap", Vector3.new(10, 1.6, 11), CFrame.new(side * (RADIUS + 1), FLOOR + SPRING + 0.6, ARCH), C.stone)
		part(exit, "PillarCollision", Vector3.new(8, 60, 9), CFrame.new(side * (RADIUS + 2), FLOOR + 30, ARCH), C.stone, wall)
	end

	-- Scalloped fan: ribs spread round a hinge. Ribs rise along +Y and the pearly inside faces -Z.
	local function scallop(parent, cframe, radius, ribs, spread, depth)
		for i = 1, ribs do
			local t = (i - 0.5) / ribs * 2 - 1
			local long = radius * (1 - 0.16 * t * t)
			local wide = 2 * radius * math.sin(rad(spread) / ribs) * 1.5
			local rib = cframe * CFrame.Angles(0, 0, -t * rad(spread))
			ellipsoid(parent, "ShellBack", Vector3.new(wide, long * 1.06, depth), rib * CFrame.new(0, long * 0.53, 0), C.lavender)
			ellipsoid(parent, "ShellInner", Vector3.new(wide * 0.86, long * 0.94, depth * 0.8), rib * CFrame.new(0, long * 0.48, -depth * 0.2), C.pink)
			ellipsoid(parent, "ShellHeart", Vector3.new(wide * 0.62, long * 0.62, depth * 0.72), rib * CFrame.new(0, long * 0.33, -depth * 0.34), C.pink:Lerp(rgb(255, 170, 120), 0.6), { CastShadow = false })
		end
	end

	-- The whole arch is the raised valve of an open shell: ribs fan out round the opening.
	local heart = CFrame.new(0, FLOOR + SPRING + 1, ARCH)
	local RIBS = 9
	for i = 1, RIBS do
		local t = (i - 0.5) / RIBS * 2 - 1
		local spoke = heart * CFrame.Angles(0, 0, -t * rad(88))
		local reach = 52 - 13 * math.abs(t) ^ 1.6
		local from = RADIUS - 5
		local long, mid = reach - from, (reach + from) / 2
		part(exit, "ShellWeb", Vector3.new(14.5, long - 7, 3.4), spoke * CFrame.new(0, mid - 3.5, 0), C.lavender)
		ellipsoid(exit, "ShellLobe", Vector3.new(18.5, 18, 6.6), spoke * CFrame.new(0, reach - 8.4, 0), C.lavender)
		ellipsoid(exit, "ShellRib", Vector3.new(15.5, long * 1.1, 6), spoke * CFrame.new(0, mid, 0), C.lavender)
		for _, face in { -1, 1 } do
			ellipsoid(exit, "ShellPearlLobe", Vector3.new(14.6, 14, 4.4), spoke * CFrame.new(0, reach - 9.2, face * 1.6), C.pink)
			ellipsoid(exit, "ShellPearl", Vector3.new(12.8, long * 0.98, 4.2), spoke * CFrame.new(0, mid - 0.6, face * 1.3), C.pink)
			ellipsoid(exit, "ShellGlow", Vector3.new(8.6, long * 0.8, 3.2), spoke * CFrame.new(0, from + long * 0.42, face * 2.6), C.pink:Lerp(C.blush, 0.6), { CastShadow = false })
		end
	end
	-- A slim stone rim keeps the opening crisp.
	local RIM = 21
	for i = 1, RIM do
		part(exit, "RimStone", Vector3.new(4.7, 3.4, 10 + i % 2 * 0.7), heart * CFrame.Angles(0, 0, rad(-90 + (i - 0.5) * 180 / RIM)) * CFrame.new(0, RADIUS - 1.6, 0),
			if i % 2 == 0 then C.stone else C.stoneDark)
	end
	-- The home pearl rests in a small lip at the top of the opening, visible from both sides.
	local pearlAt = heart * CFrame.new(0, RADIUS + 6.5, 0)
	local pearl = part(exit, "HomePearl", Vector3.one * 13, pearlAt, C.amber, { Material = Enum.Material.Neon, Shape = Enum.PartType.Ball, CastShadow = false })
	light(pearl, rgb(255, 170, 90), 56, 1.8)
	for _, facing in { 0, math.pi } do
		for i = -2, 2 do
			ellipsoid(exit, "PearlLip", Vector3.new(4.6, 6, 2.4), pearlAt * CFrame.Angles(0, facing, 0) * CFrame.new(0, -5, -5.4)
				* CFrame.Angles(0, 0, rad(i * -26)) * CFrame.Angles(rad(-24), 0, 0) * CFrame.new(0, -2.4 + math.abs(i) * 0.5, 0), if i % 2 == 0 then C.lavender else C.pink)
		end
	end

	-- Spreads the wall outward but keeps everything near the opening where it was.
	local function out(x)
		return math.sign(x) * (45 + math.max(0, math.abs(x) - 45) * (HALF - 45) / 91)
	end
	-- Rock shoulders carry the arch into the reef edges, unequal on purpose.
	for _, s in {
		{ "Boulder1", 45, 9, 27, 29, 28, 3 }, { "Spire2", 66, 18, 30, 74, 30, 1 }, { "Slab1", 78, 6, 40, 14, 26, 4 }, { "Boulder3", 98, 14, 40, 38, 32, 2 }, { "Spire1", 126, 16, 30, 66, 30, 3 },
		{ "Slab2", -47, 7, 34, 13, 26, 4 }, { "Boulder2", -56, 13, 30, 36, 28, 1 }, { "Boulder1", -84, 12, 38, 26, 30, 3 }, { "Spire1", -104, 20, 34, 88, 32, 2 }, { "Boulder3", -128, 14, 34, 40, 32, 4 },
	} do
		stone(exit, s[1], out(s[2]), ARCH + s[3], Vector3.new(if math.abs(s[2]) > 60 then s[4] * 1.5 else s[4], s[5], s[6]), s[7], s[2] * 0.13, 0.03)
	end
	garden(exit, 41, ARCH - 9, 0.95, 1)
	garden(exit, -42, ARCH - 9, 0.95, 3)
	garden(exit, out(88), ARCH - 11, 1.2, 2)
	garden(exit, out(-96), ARCH - 11, 1.1, 1)
	kelpBed(exit, out(62), ARCH - 5, 4, 1)
	kelpBed(exit, out(-68), ARCH - 5, 5, 1.15)
	kelpBed(exit, out(116), ARCH - 6, 3, 1.1)

	local safe = group(root, "SafeLine", "Model")
	for _, offset in { -1.7, 1.7 } do
		part(safe, "Line", Vector3.new(LANE - 4, 0.12, 0.5), CFrame.new(0, FLOOR + 0.2, SAFE_LINE + offset), C.teal,
			{ Material = Enum.Material.Neon, CastShadow = false })
	end
	part(safe, "Band", Vector3.new(LANE - 4, 0.08, 3), CFrame.new(0, FLOOR + 0.18, SAFE_LINE), C.teal,
		{ Material = Enum.Material.Neon, Transparency = 0.72, CastShadow = false })

	local stub = group(root, "ReefApproachStub", "Model")
	for _, s in {
		{ "Boulder2", 64, 34, 28, 26, 30, 1 }, { "Spire1", 74, 62, 30, 70, 30, 2 }, { "Boulder1", 60, 84, 24, 20, 26, 3 },
		{ "Slab1", -68, 30, 36, 14, 34, 3 }, { "Boulder3", -74, 58, 34, 40, 34, 4 }, { "Spire2", -64, 86, 24, 58, 26, 1 },
	} do
		stone(stub, s[1], s[2], ARCH + s[3], Vector3.new(s[4], s[5], s[6]), s[7], s[2] * 0.2, 0.04)
	end
	garden(stub, 48, ARCH + 48, 1, 3)
	garden(stub, -48, ARCH + 40, 1, 2)
	kelpBed(stub, 50, ARCH + 70, 4, 1.1)
	kelpBed(stub, -50, ARCH + 68, 4, 1)

	---------------------------------------------------------------- plots
	-- Amber cap that sits on a post: a wooden tray, a glowing block and a small lid.
	local function lantern(parent, cframe, size, lit)
		part(parent, "LanternTray", Vector3.new(1.35, 0.22, 1.35) * size, cframe * CFrame.new(0, 0.11 * size, 0), C.woodDark)
		local glow = part(parent, "LanternGlow", Vector3.new(1, 0.8, 1) * size, cframe * CFrame.new(0, 0.6 * size, 0), rgb(226, 98, 20), { Material = Enum.Material.Neon, CastShadow = false })
		part(parent, "LanternLid", Vector3.new(1.2, 0.2, 1.2) * size, cframe * CFrame.new(0, 1.08 * size, 0), rgb(255, 186, 96))
		if lit then
			light(glow, rgb(255, 176, 90), 15, 0.8)
		end
	end

	-- The imported fence has its own post caps, so only the light is added there.
	local capped = assets ~= nil and assets:FindFirstChild("ReefFence") ~= nil
	local function postLamp(parent, cframe, size, lit)
		if not capped then
			lantern(parent, cframe, size, lit)
		elseif lit then
			light(part(parent, "PostLight", Vector3.one * 0.2, cframe * CFrame.new(0, 0.6, 0), C.cream, { Transparency = 1, CastShadow = false }), rgb(255, 176, 90), 15, 0.8)
		end
	end

	-- Imported asset at `cframe` (its floor centre), or nil when it has not been imported yet.
	local function imported(parent, name, cframe)
		local source = assets and assets:FindFirstChild(name)
		if not source then
			return nil
		end
		local copy = source:Clone()
		copy:PivotTo(cframe)
		copy.Parent = parent
		return copy
	end

	-- One 8-stud fence module centred on `cframe`, posts at each end, running along its X axis.
	local function fence(parent, cframe)
		local module = imported(parent, "ReefFence", cframe)
		if module then
			module.PrimaryPart:SetAttribute("FarAt", 115)
			module.PrimaryPart:AddTag("SeaEggNear")
			local function simple(p)
				p.CastShadow = false
				p.Transparency = 1
				p:SetAttribute("FarAt", 115)
				p:AddTag("SeaEggFar")
				p.Parent = module
			end
			local rails = kit.FenceRailsFar:Clone()
			rails.CFrame = cframe * CFrame.new(0, 1.9, 0)
			rails.Color = rgb(176, 84, 44)
			simple(rails)
			simple(part(module, "PostFar", Vector3.new(0.95, 3.5, 0.95), cframe * CFrame.new(-4, 1.75, 0), rgb(126, 54, 34)))
			simple(part(module, "RopeFar", Vector3.new(1.15, 0.5, 1.15), cframe * CFrame.new(-4, 2.95, 0), C.rope))
			simple(part(module, "CapFar", Vector3.new(1, 0.55, 1), cframe * CFrame.new(-4, 3.72, 0), rgb(236, 204, 120)))
			return
		end
		local m = group(parent, "TEMP_ReefFence", "Model")
		local wood = { Material = Enum.Material.Wood }
		part(m, "Post", Vector3.new(1.25, 4, 1.25), cframe * CFrame.new(-4, 2, 0), C.wood, wood)
		for _, y in { 0.85, 3.3 } do
			part(m, "Rail", Vector3.new(6.9, 0.72, 0.6), cframe * CFrame.new(0, y, 0), C.woodLight, wood)
			for _, x in { -3.05, 3.05 } do
				part(m, "Rope", Vector3.new(0.62, 1, 0.86), cframe * CFrame.new(x, y, 0) * CFrame.Angles(0, 0, x * 0.03), C.rope)
			end
		end
		for _, side in { -1, 1 } do
			part(m, "Brace", Vector3.new(6.6, 0.46, 0.34), cframe * CFrame.new(0, 2.08, side * 0.1) * CFrame.Angles(0, 0, side * rad(19)), C.wood, wood)
		end
		part(m, "BraceRope", Vector3.new(0.7, 0.8, 0.72), cframe * CFrame.new(0, 2.08, 0) * CFrame.Angles(0, 0, rad(45)), C.rope)
	end

	local plots = group(root, "Plots")
	for index = 1, 8 do
		local row = (index + 1) // 2
		local side = if index % 2 == 1 then 1 else -1
		local model = group(plots, ("Plot%02d"):format(index), "Model")
		model:SetAttribute("Row", row)
		model:SetAttribute("GateFaces", if side > 0 then "-X" else "+X")
		model:SetAttribute("Finished", true)

		-- Local frame: origin at the gate centre on the sand, -Z runs into the plot, +X is to the right.
		local middle = FIRST_ROW + (row - 1) * (PLOT_W + ROW_GAP) + PLOT_W / 2
		local gate = Vector3.new(side * LANE / 2, FLOOR, middle)
		local frame = CFrame.lookAt(gate, gate + Vector3.new(side, 0, 0))
		local function at(x, y, depth)
			return frame * CFrame.new(x, y, -depth)
		end

		local origin = part(model, "Origin", Vector3.new(1, 0.2, 1), frame, C.teal, { Transparency = 1, CastShadow = false })
		model.PrimaryPart = origin
		-- Attachment points for gameplay, from ReplicatedStorage.SeaEgg.BaseLayout.
		local function anchor(name, spot)
			local a = Instance.new("Attachment")
			a.Name = name
			a.CFrame = CFrame.new(spot.at * Vector3.new(1, 1, -1)) * CFrame.Angles(0, rad(spot.yaw), 0)
			a.Parent = origin
			return a
		end
		for name, spot in layout.Stations do
			anchor(name .. "Anchor", spot)
		end
		-- Smoothed sand marks where creatures will rest.
		local spots = group(model, "CreatureSpots", "Model")
		for i, spot in layout.Creatures do
			anchor("CreatureAnchor" .. i, spot)
			disc(spots, "Spot" .. i, 0.12, layout.CreatureRadius * 2 - 4, at(spot.at.X, -0.02, spot.at.Z) * UPRIGHT,
				C.sand:Lerp(rgb(150, 120, 100), 0.22), { Material = Enum.Material.Sand, CastShadow = false })
		end
		-- The server enables this while the base has an owner.
		local spawnSpot = layout.Stations.Spawn
		local baseSpawn = Instance.new("SpawnLocation")
		baseSpawn.Name = "BaseSpawn"
		baseSpawn.Anchored = true
		baseSpawn.CanCollide = false
		baseSpawn.CanTouch = false
		baseSpawn.CanQuery = false
		baseSpawn.Neutral = true
		baseSpawn.Enabled = false
		baseSpawn.Duration = 0
		baseSpawn.Transparency = 1
		baseSpawn.Size = Vector3.new(6, 0.4, 6)
		baseSpawn.CFrame = at(spawnSpot.at.X, spawnSpot.at.Y, spawnSpot.at.Z) * CFrame.Angles(0, rad(spawnSpot.yaw), 0)
		baseSpawn.Parent = model
		for _, child in baseSpawn:GetChildren() do
			child:Destroy()
		end

		------------------------------------------------------------ the finished plot
		-- Art/15 and Art/16: lantern on every post, sign beside the gate, pad next to it on the lane side.
		local fences = group(model, "Fence", "Model")
		local lamps = group(model, "Lanterns", "Model")
		for i = 0, PLOT_W / 8 - 1 do
			local along = -PLOT_W / 2 + 4 + i * 8
			fence(fences, at(along, 0, PLOT_D))
			postLamp(lamps, at(along - 4, 4, PLOT_D), 1, false)
			if math.abs(along) > GATE / 2 then
				fence(fences, at(along, 0, 0))
			end
			if i > 0 and math.abs(along - 4) > GATE / 2 then
				postLamp(lamps, at(along - 4, 4, 0), 1, false)
			end
		end
		for i = 0, PLOT_D / 8 - 1 do
			local deep = i * 8 + 4
			fence(fences, at(-PLOT_W / 2, 0, deep) * CFrame.Angles(0, math.pi / 2, 0))
			fence(fences, at(PLOT_W / 2, 0, deep) * CFrame.Angles(0, -math.pi / 2, 0))
			-- Only a few posts carry a real light, so the plot glows cheaply.
			postLamp(lamps, at(-PLOT_W / 2, 4, deep - 4), if i == 0 then 1.25 else 1, i % 6 == 0)
			postLamp(lamps, at(PLOT_W / 2, 4, deep + 4), 1, i % 6 == 5)
		end
		for _, corner in if capped then {} else { { PLOT_W / 2, 0 }, { -PLOT_W / 2, PLOT_D }, { PLOT_W / 2, PLOT_D } } do
			part(fences, "CornerPost", Vector3.new(1.5, 4, 1.5), at(corner[1], 2, corner[2]), C.wood, { Material = Enum.Material.Wood })
		end
		postLamp(lamps, at(PLOT_W / 2, 4, 0), 1.25, true)

		local gateModel = group(model, "Gate", "Model")
		for _, x in { -GATE / 2, GATE / 2 } do
			part(gateModel, "GatePost", Vector3.new(1.9, 5.6, 1.9), at(x, 2.8, 0), C.wood, { Material = Enum.Material.Wood })
			part(gateModel, "GateFoot", Vector3.new(2.3, 0.8, 2.3), at(x, 0.4, 0), C.woodDark, { Material = Enum.Material.Wood })
			part(gateModel, "GateRope", Vector3.new(2.15, 0.45, 2.15), at(x, 4.75, 0), C.rope)
			part(gateModel, "GateRope", Vector3.new(2.15, 0.45, 2.15), at(x, 4.15, 0) * CFrame.Angles(0, 0, 0.06), C.rope)
			lantern(gateModel, at(x, 5.6, 0), 1.6, true)
		end

		-- Sign: a broad carved board on two legs, close to the gate and facing the lane.
		local sign = group(model, "Sign", "Model")
		local board = at(-14.8, 4.2, -1.9) * CFrame.Angles(rad(6), math.pi, 0)
		local carved = { Material = Enum.Material.Wood }
		for i, plank in { { 1.25, 11, 0.9 }, { 0, 11.5, -0.6 }, { -1.25, 11.1, 0.5 } } do
			part(sign, "Plank", Vector3.new(plank[2], 1.34, 0.6), board * CFrame.new(0, plank[1], 0) * CFrame.Angles(0, 0, rad(plank[3])),
				if i == 2 then C.wood else C.wood:Lerp(C.woodLight, 0.35), carved)
		end
		part(sign, "TopTrim", Vector3.new(11.6, 0.42, 0.95), board * CFrame.new(0, 2.05, 0) * CFrame.Angles(0, 0, rad(1.6)), rgb(222, 176, 118), carved)
		for _, x in { -3.7, 3.7 } do
			part(sign, "Stake", Vector3.new(1.1, 4.4, 0.8), at(-14.8 + x, 2, -1.45), C.woodDark, carved)
			part(sign, "StakePeg", Vector3.new(1.2, 0.5, 1.1), board * CFrame.new(x, 2.4, 0), C.wood, carved)
		end
		local face = part(sign, "SignFace", Vector3.new(10.6, 3.5, 0.1), board * CFrame.new(0, 0, -0.42), C.wood, { Transparency = 1, CastShadow = false })
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0.2
		gui.Parent = face
		local label = Instance.new("TextLabel")
		label.Name = "OwnerName" -- BaseSign fills in the owner
		label.Position = UDim2.fromScale(0.32, 0.12)
		label.Size = UDim2.fromScale(0.65, 0.5)
		label.BackgroundTransparency = 1
		label.Text = "Unclaimed"
		label.TextColor3 = rgb(255, 250, 236)
		label.TextScaled = true
		label.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		label.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Color = C.woodDark
		stroke.Thickness = 5
		stroke.Parent = label
		local caption = label:Clone()
		caption.Name = "ReefNumber"
		caption.Position = UDim2.fromScale(0.32, 0.64)
		caption.Size = UDim2.fromScale(0.65, 0.24)
		caption.Text = "Reef " .. index
		caption.TextColor3 = rgb(255, 222, 168)
		caption.UIStroke.Thickness = 3
		caption.Parent = gui
		local portrait = Instance.new("ImageLabel")
		portrait.Name = "Portrait"
		portrait.AnchorPoint = Vector2.new(0.5, 0.5)
		portrait.Position = UDim2.fromScale(0.165, 0.5)
		portrait.Size = UDim2.fromOffset(112, 112)
		portrait.BackgroundColor3 = rgb(196, 236, 240)
		portrait.Visible = false
		portrait.Parent = gui
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = portrait
		local rim = Instance.new("UIStroke")
		rim.Color = C.rope
		rim.Thickness = 6
		rim.Parent = portrait
		local initial = label:Clone()
		initial.Name = "Initial"
		initial.Position = UDim2.fromScale(0.15, 0.2)
		initial.Size = UDim2.fromScale(0.7, 0.6)
		initial.Text = ""
		initial.Parent = portrait
		-- Front face looks along board -Z, so its left edge is board +X.
		local emblem = piece(sign, "FanCoral1", board * CFrame.new(3.75, -1.2, -0.42), Vector3.new(0.24, 0.34, 0.2), C.cream, "CoralEmblem")
		emblem.CastShadow = false

		-- Planted rocks frame the entrance on both sides without narrowing it.
		local function plantedRock(parent, x, depth, scale, sponge, kind)
			local top = piece(parent, "Boulder" .. kind, at(x, 0, depth), Vector3.new(0.3, 0.13, 0.24) * scale, C.rocks[4], "PlanterRock", 0.22)
			piece(parent, "Slab2", at(x - 1.6 * scale, 0, depth - 0.5) * CFrame.Angles(0, 1, 0), Vector3.new(0.13, 0.13, 0.12) * scale, C.rocks[1], "PlanterRock", 0.2)
			piece(parent, "TubeSponge", at(x, top.Size.Y * 0.58, depth), 0.55 * scale, sponge, "PlanterSponge")
		end
		local entrance = group(model, "EntrancePlanting", "Model")
		plantedRock(entrance, -30.6, -3, 1.05, C.fan[1], 1)
		plantedRock(entrance, 12.5, -2.6, 0.95, C.fan[1], 2)
		piece(entrance, "SeaGrass", at(15.6, 0, -2) * CFrame.Angles(0, 0.4, 0), 0.42, C.kelp[1])
		piece(entrance, "Starfish", at(18.6, 0.05, -4.4), 0.62, C.sponge[1])

		-- Upgrade pad with its own simple hitbox.
		local pad = group(model, "UpgradePad", "Model")
		local padAt = at(-25, 0, -4.6)
		if not imported(pad, "UpgradePad", padAt * CFrame.Angles(0, math.pi, 0)) then
			local temp = group(pad, "TEMP_UpgradePad", "Model")
			disc(temp, "Base", 0.7, 6, padAt * CFrame.new(0, 0.35, 0) * UPRIGHT, C.stoneDark)
			for i = 1, 10 do
				part(temp, "RimStone", Vector3.new(1.75, 0.85, 1), padAt * CFrame.Angles(0, rad(i * 36), 0) * CFrame.new(0, 0.42, 2.75), if i % 2 == 0 then C.stone else C.stoneDark)
			end
			disc(temp, "Ring", 0.1, 4.6, padAt * CFrame.new(0, 0.74, 0) * UPRIGHT, C.green, { Material = Enum.Material.Neon, CastShadow = false })
			disc(temp, "Plate", 0.1, 3.7, padAt * CFrame.new(0, 0.79, 0) * UPRIGHT, rgb(56, 168, 76))
		end
		-- Floating arrow, readable from the lane.
		local arrow = padAt * CFrame.Angles(0, math.pi, 0) * CFrame.new(0, 3.6, 0)
		local bright = { Material = Enum.Material.Neon, CastShadow = false }
		part(pad, "ArrowStem", Vector3.new(0.75, 1.5, 0.45), arrow * CFrame.new(0, -0.6, 0), C.green, bright)
		for _, x in { -1, 1 } do
			local head = part(pad, "ArrowHead", Vector3.new(0.45, 1.15, 1.15), arrow * CFrame.new(x * 0.575, 0.7, 0) * CFrame.Angles(0, x * -math.pi / 2, 0), C.green, bright)
			head.Shape = Enum.PartType.Wedge
		end
		disc(pad, "UpgradeHitbox", 6, 6, padAt * CFrame.new(0, 3, 0) * UPRIGHT, C.green, { Transparency = 1, CastShadow = false })
		light(part(pad, "PadGlow", Vector3.one * 0.2, padAt * CFrame.new(0, 1.6, 0), C.green, { Transparency = 1, CastShadow = false }), C.green, 11, 0.9)

		-- Clam incubator: stone nest, a tall pearly fan, a fluted lower lip and a warm heart.
		local clam = group(model, "ClamIncubator", "Model")
		local clamAt = at(-37, 0, 124) * CFrame.Angles(0, math.pi + rad(14), 0) -- its -Z faces the gate
		for i = 0, 10 do
			local s = 0.3 + (i * 5 % 4) * 0.045
			piece(clam, if i % 3 == 0 then "Slab1" else "Boulder" .. (i % 3), clamAt * CFrame.Angles(0, rad(i * 360 / 11), 0) * CFrame.new(0, 0, 7) * CFrame.Angles(0, i * 1.7, 0),
				Vector3.new(s, if i % 3 == 0 then s else s * 0.42, s * 0.86), C.rocks[if i % 2 == 0 then 4 else 1], "NestStone", 0.2)
		end
		disc(clam, "NestPlinth", 2, 13.5, clamAt * CFrame.new(0, 1, 0) * UPRIGHT, C.rocks[2])
		local hinge = clamAt * CFrame.new(0, 2.6, 3.6)
		scallop(clam, hinge * CFrame.Angles(rad(15), 0, 0), 13, 9, 84, 2.4)
		-- Lower valve: a shallow dish with lobes curling up round the rim.
		local dish = clamAt * CFrame.new(0, 2.7, -0.6)
		ellipsoid(clam, "DishOuter", Vector3.new(15.5, 3, 12.5), dish, C.lavender)
		ellipsoid(clam, "DishInner", Vector3.new(13.4, 2.4, 10.4), dish * CFrame.new(0, 0.62, 0), C.blush)
		for i = 0, 12 do
			local a = rad(-108 + i * 18)
			local lobe = dish * CFrame.new(math.sin(a) * 6.9, 0.5, -math.cos(a) * 5.5) * CFrame.Angles(0, -a, 0) * CFrame.Angles(rad(-34), 0, 0)
			ellipsoid(clam, "LipLobe", Vector3.new(2.7, 3, 1.5), lobe, C.lavender)
			ellipsoid(clam, "LipPearl", Vector3.new(2.1, 2.5, 1.2), lobe * CFrame.new(0, 0.1, 0.36), C.pink, { CastShadow = false })
		end
		local cushion = ellipsoid(clam, "WarmHeart", Vector3.new(6.6, 1.7, 5.4), clamAt * CFrame.new(0, 4, -0.7), rgb(255, 150, 120), { CastShadow = false })
		light(cushion, rgb(255, 150, 130), 16, 0.7).Name = "IncubatorGlow"

		-- Current trainer: a glowing glass flow tube held by banded collars. Swimmers face along local X.
		local trainer = group(model, "CurrentTrainer", "Model")
		local tr = at(34, 0, 127) * CFrame.Angles(0, rad(-6), 0)
		local LONG, TUBE, MID = 19, 8.6, 6.4
		local steel, steelDark = rgb(150, 170, 192), rgb(92, 110, 140)
		part(trainer, "Base", Vector3.new(LONG + 6, 1.2, 10), tr * CFrame.new(0, 0.6, 0), steelDark)
		part(trainer, "BaseStep", Vector3.new(LONG + 3.6, 0.9, 7.8), tr * CFrame.new(0, 1.6, 0), steel)
		part(trainer, "BaseGlow", Vector3.new(LONG - 2, 0.3, 8), tr * CFrame.new(0, 1.6, 0), C.teal, bright)
		disc(trainer, "FlowTube", LONG, TUBE, tr * CFrame.new(0, MID, 0), rgb(96, 214, 255), { Material = Enum.Material.Glass, Transparency = 0.5, CastShadow = false })
		disc(trainer, "FlowCore", LONG - 0.4, TUBE * 0.72, tr * CFrame.new(0, MID, 0), rgb(60, 190, 255), { Material = Enum.Material.Neon, Transparency = 0.7, CastShadow = false })
		for _, x in { -1, 1 } do
			local collar = tr * CFrame.new(x * (LONG / 2), MID, 0)
			-- Collars are rings of blocks, so the tube stays visibly hollow.
			for i = 1, 16 do
				local segment = CFrame.Angles(rad(i * 22.5), 0, 0) * CFrame.new(0, TUBE / 2 + 0.4, 0)
				part(trainer, "Collar", Vector3.new(3.4, 1.5, 2.1), collar * segment, steel)
				part(trainer, "CollarBand", Vector3.new(1.3, 1.75, 2.2), collar * CFrame.new(x * 0.5, 0, 0) * segment, C.yellow)
				part(trainer, "CollarEdge", Vector3.new(0.5, 1.75, 2.2), collar * CFrame.new(-x * 1.5, 0, 0) * segment, steelDark)
			end
			part(trainer, "Foot", Vector3.new(4.2, 2.6, 7.4), tr * CFrame.new(x * (LONG / 2), 2.2, 0), steelDark)
		end
		for i = -1, 1 do
			for _, tilt in { -1, 1 } do
				-- Drawn on the gate side of the tube, pointing with the current.
				part(trainer, "FlowArrow", Vector3.new(2.5, 0.78, 0.3),
					tr * CFrame.new(i * 3.2, MID + tilt * 0.72, TUBE / 2 + 0.1) * CFrame.Angles(0, 0, -tilt * rad(45)),
					rgb(240, 255, 255), bright)
			end
		end
		local console = tr * CFrame.new(-LONG / 2 - 1.2, 0, 6.6) * CFrame.Angles(0, rad(-10), 0)
		part(trainer, "ConsoleStem", Vector3.new(2.2, 3.2, 1.8), console * CFrame.new(0, 1.6, 0), C.yellow)
		local head = console * CFrame.new(0, 4.4, 0) * CFrame.Angles(rad(-18), 0, 0)
		part(trainer, "ConsoleHead", Vector3.new(3.4, 2.8, 1.5), head, C.yellow)
		part(trainer, "ConsoleBezel", Vector3.new(2.8, 2.1, 0.2), head * CFrame.new(0, 0, 0.72), C.navy)
		part(trainer, "ConsoleScreen", Vector3.new(2.3, 1.6, 0.2), head * CFrame.new(0, 0, 0.8), C.teal, bright)
		light(part(trainer, "TubeLight", Vector3.one * 0.2, tr * CFrame.new(0, MID - 2, 6), C.teal, { Transparency = 1, CastShadow = false }), C.teal, 16, 0.9)
		local flow = part(trainer, "FlowSource", Vector3.new(0.4, 5, 5), tr * CFrame.new(-LONG / 2 + 1, MID, 0), C.teal, { Transparency = 1, CastShadow = false })
		local stream = Instance.new("ParticleEmitter")
		stream.EmissionDirection = Enum.NormalId.Right
		stream.Texture = "rbxasset://textures/whiteCircle.png"
		stream.Color = ColorSequence.new(rgb(225, 252, 255))
		stream.Size = NumberSequence.new(0.28)
		stream.Transparency = NumberSequence.new(0.35)
		stream.Rate = 7
		stream.Lifetime = NumberRange.new(1.5)
		stream.Speed = NumberRange.new(LONG / 1.6)
		stream.SpreadAngle = Vector2.zero
		stream.Parent = flow

		-- Planting stays in the back corners. The middle is open for pets and large eggs.
		local plants = group(model, "Planting", "Model")
		plantedRock(plants, -50.5, 137, 1.3, C.sponge[1], 3)
		plantedRock(plants, 51, 140, 1.1, C.fan[2], 1)
		piece(plants, "PlateCoral", at(-51, 0, 60), 0.75, C.plate[1])
		piece(plants, "SeaGrass", at(-51.5, 0, 66), 0.6, C.kelp[3])
		piece(plants, "Staghorn", at(51.5, 0, 44), 0.9, C.stag[2])
		piece(plants, "SeaGrass", at(51.5, 0, 38), 0.6, C.kelp[1])
		piece(plants, "Starfish", at(48, 0.05, 50), 0.6, C.sponge[1])
		piece(plants, "FanCoral2", at(-52, 0, 26) * CFrame.Angles(0, 1.2, 0), 0.7, C.fan[3])
		plantedRock(plants, 51, 92, 0.9, C.fan[1], 2)
		piece(plants, "SeaGrass", at(-51.5, 0, 98), 0.6, C.kelp[1])
		for i, x in { -3, 0.5, 3.5 } do
			blade(plants, at(x, -0.3, PLOT_D - 3 - i % 2) * CFrame.Angles(0, i, 0), 0.5 + i % 2 * 0.14, C.kelp[i])
		end
	end

	---------------------------------------------------------------- spawn
	local home = group(root, "Home", "Model")
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SanctuarySpawn"
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanTouch = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	spawn.Size = Vector3.new(24, 0.4, 12)
	spawn.CFrame = CFrame.new(0, FLOOR + 6, 2) * CFrame.Angles(0, math.pi, 0) -- faces +Z
	spawn.Parent = home
	for _, child in spawn:GetChildren() do
		child:Destroy()
	end

	-- Sparse bubbles from three vents beside the route.
	for i, spot in { Vector3.new(-HALF + 6, FLOOR + 1, 40), Vector3.new(HALF - 6, FLOOR + 1, 150), Vector3.new(-46, FLOOR + 1, ARCH - 14) } do
		local vent = part(home, "BubbleVent" .. i, Vector3.new(2, 0.4, 2), CFrame.new(spot), C.stoneDark, { Transparency = 1, CastShadow = false })
		local bubbles = Instance.new("ParticleEmitter")
		bubbles.Texture = "rbxasset://textures/whiteCircle.png"
		bubbles.Color = ColorSequence.new(rgb(214, 246, 255))
		bubbles.Size = NumberSequence.new(0.25, 0.7)
		bubbles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.8, 0.6), NumberSequenceKeypoint.new(1, 1) })
		bubbles.Rate = 2
		bubbles.Lifetime = NumberRange.new(6, 9)
		bubbles.Speed = NumberRange.new(4, 6)
		bubbles.SpreadAngle = Vector2.new(7, 7)
		bubbles.LightInfluence = 0.5
		bubbles.Parent = vent
	end

	-- Smooth shells: simple gems beyond 130 studs on clams and 420 on the much larger arch.
	for _, d in root:GetDescendants() do
		local mesh = d:IsA("SpecialMesh") and d.Parent
		if mesh and (mesh.Parent == exit or mesh.Parent.Name == "ClamIncubator") then
			-- Slightly smaller, because the gem's flat sides sit outside the round shape.
			addFar(mesh, kit.OrbFar, if mesh.Parent == exit then 420 else 130).Size *= 0.94
		end
	end
	-- Every client needs the arch at once, because it is the landmark from spawn.
	exit.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local previous = workspace:FindFirstChild("SeaEggSanctuary")
	if previous then
		previous:Destroy()
	end
	root.Parent = workspace

	---------------------------------------------------------------- light
	-- Any setting not already in the snapshot is saved before it is changed.
	local saved = ServerStorage:FindFirstChild("SeaEggOriginalSettings") or Instance.new("Configuration")
	saved.Name = "SeaEggOriginalSettings"
	saved.Parent = ServerStorage
	local function set(target, prefix, values)
		if not target then
			return
		end
		for key, value in values do
			local name = prefix .. "_" .. key
			if saved:GetAttribute(name) == nil then
				saved:SetAttribute(name, target[key])
			end
			target[key] = value
		end
	end
	set(Lighting, "Lighting", {
		Ambient = rgb(112, 140, 160),
		OutdoorAmbient = rgb(140, 158, 168),
		Brightness = 2.7,
		ClockTime = 13.4,
		ShadowSoftness = 0.45,
	})
	set(Lighting:FindFirstChildOfClass("Atmosphere"), "Atmosphere", {
		Density = 0.3, Offset = 0.1, Color = rgb(110, 214, 240), Decay = rgb(40, 150, 200), Glare = 0, Haze = 1.2,
	})
	set(Lighting:FindFirstChildOfClass("BloomEffect"), "Bloom", { Intensity = 0.35, Size = 18, Threshold = 1.6 })
	set(Lighting:FindFirstChildOfClass("SunRaysEffect"), "SunRays", { Enabled = false })
	set(Lighting:FindFirstChildOfClass("DepthOfFieldEffect"), "DepthOfField", { Enabled = false })
	set(game:GetService("StarterPlayer"), "StarterPlayer", { EnableMouseLockOption = false }) -- Shift is dash
	set(workspace:FindFirstChild("SpawnLocation"), "BaseplateSpawn", { Enabled = false })
	local tint = Lighting:FindFirstChild("SeaEggTint") or Instance.new("ColorCorrectionEffect")
	tint.Name = "SeaEggTint"
	tint.TintColor = rgb(246, 252, 255)
	tint.Saturation = 0.1
	tint.Parent = Lighting
	return root
end
