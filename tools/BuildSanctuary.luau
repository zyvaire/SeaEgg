-- Edit-mode builder for Workspace.SeaEggSanctuary. Needs ServerStorage.SeaEggKit (BuildReefKit).
-- Imported models are used from ServerStorage.SeaEggAssets when present; otherwise a simple
-- stand-in named TEMP_<asset> is built. Rebuilding replaces the previous sanctuary only.
local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")

local rgb = Color3.fromRGB
local rad = math.rad

-- Dimensions in studs. +Z is outbound, home is toward -Z.
local FLOOR = 60 -- top of the sand
local LANE = 100
local PLOT = 80
local ROW_GAP = 6
local GATE = 16
local FIRST_ROW = 34 -- near edge of row 1
local LAST_EDGE = FIRST_ROW + PLOT * 4 + ROW_GAP * 3 -- 372
local SAFE_LINE = LAST_EDGE + 8
local ARCH = LAST_EDGE + 24
local STUB_END = ARCH + 90
local HOME_END = -24
local HALF = LANE / 2 + PLOT + 6 -- swimmable half width
local CEILING = 100
local HERO = 1

local C = {
	sand = rgb(255, 213, 146),
	caustic = rgb(255, 240, 190),
	rocks = { rgb(98, 132, 156), rgb(82, 114, 144), rgb(118, 152, 168) },
	far = rgb(66, 142, 170),
	coral = { rgb(238, 92, 158), rgb(250, 128, 122), rgb(186, 128, 224) },
	sponge = { rgb(255, 146, 74), rgb(240, 104, 150) },
	kelp = { rgb(84, 190, 92), rgb(52, 160, 104) },
	wood = rgb(140, 88, 52),
	woodDark = rgb(104, 62, 38),
	rope = rgb(44, 206, 200),
	amber = rgb(240, 112, 28),
	stone = rgb(142, 152, 172),
	stoneDark = rgb(108, 118, 144),
	lavender = rgb(180, 122, 226),
	pink = rgb(255, 138, 178),
	blush = rgb(255, 206, 196),
	navy = rgb(34, 54, 96),
	teal = rgb(70, 224, 232),
	yellow = rgb(255, 200, 60),
	green = rgb(120, 236, 90),
}

return function()
	local kit = assert(ServerStorage:FindFirstChild("SeaEggKit"), "Run BuildReefKit first")
	local assets = ServerStorage:FindFirstChild("SeaEggAssets")
	local random = Random.new(2026)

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

	-- Kit piece standing on `at` (its base), scaled per axis.
	local function piece(parent, kind, at, scale, color, name, sink)
		local p = kit[kind]:Clone()
		p.Name = name or kind
		p.Size = kit[kind].Size * scale
		p.Color = color
		p.CFrame = at * CFrame.new(0, p.Size.Y * (0.5 - (sink or 0)), 0)
		p.Parent = parent
		return p
	end

	local function rock(parent, x, z, width, height, depth, tone, name)
		return piece(parent, "Rock" .. random:NextInteger(1, 4),
			CFrame.new(x, FLOOR, z) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0),
			Vector3.new(width, height, depth) / 20, C.rocks[tone], name or "Limestone", 0.16)
	end

	---------------------------------------------------------------- floor, bounds and water
	local ground = group(root, "Ground")
	local solid = { CanCollide = true, CanQuery = true }
	local length = STUB_END + 20 - (HOME_END - 20)
	part(ground, "SandFloor", Vector3.new(HALF * 2 + 60, 4, length),
		CFrame.new(0, FLOOR - 2, (STUB_END + HOME_END) / 2), C.sand,
		{ CanCollide = true, CanQuery = true, Material = Enum.Material.Sand, CastShadow = false })
	part(ground, "OuterSeabed", Vector3.new(1600, 1, 1600), CFrame.new(0, FLOOR - 2, 200), rgb(72, 140, 160),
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

	-- Caustic net: a jittered honeycomb of thin pale strokes just above the sand.
	local caustics = group(root, "Caustics")
	do
		local cell = 11
		local points = {}
		local function corner(px, pz)
			local key = ("%d:%d"):format(math.round(px * 2), math.round(pz * 2))
			if not points[key] then
				points[key] = Vector3.new(px + random:NextNumber(-3, 3), FLOOR + 0.12, pz + random:NextNumber(-3, 3))
			end
			return points[key], key
		end
		local drawn = {}
		local stepX, stepZ = cell * math.sqrt(3), cell * 1.5
		for row = 0, math.floor((ARCH - 10) / stepZ) do
			for column = -7, 7 do
				local cx = column * stepX + (row % 2) * stepX / 2
				local cz = row * stepZ
				local inLane = math.abs(cx) < LANE / 2 - 2
				local inHero = cx > 50 and cx < 126 and cz > FIRST_ROW + 4 and cz < FIRST_ROW + PLOT - 4
				if inLane or inHero then
					for k = 0, 5 do
						local a0, a1 = rad(60 * k + 30), rad(60 * k + 90)
						local a, ka = corner(cx + cell * math.cos(a0), cz + cell * math.sin(a0))
						local b, kb = corner(cx + cell * math.cos(a1), cz + cell * math.sin(a1))
						local key = if ka < kb then ka .. "|" .. kb else kb .. "|" .. ka
						if not drawn[key] then
							drawn[key] = true
							local stroke = (b - a).Magnitude
							ellipsoid(caustics, "Caustic", Vector3.new(random:NextNumber(0.35, 0.8), 0.06, stroke * 1.12),
								CFrame.lookAt((a + b) / 2, b), C.caustic,
								{ Material = Enum.Material.Neon, Transparency = random:NextNumber(0.8, 0.9), CastShadow = false })
						end
					end
				end
			end
		end
	end

	---------------------------------------------------------------- reef edges
	local reef = group(root, "ReefEdges")
	local coralTurn = 0
	local function coral(parent, x, z, scale, kind)
		coralTurn += 1
		local which = kind or ({ "FanCoral1", "TubeSponge", "FanCoral2" })[coralTurn % 3 + 1]
		local colors = if which == "TubeSponge" then C.sponge else C.coral
		local facing = math.atan2(-x, 0.001) + random:NextNumber(-0.5, 0.5)
		piece(parent, which, CFrame.new(x, FLOOR, z) * CFrame.Angles(0, facing, 0),
			Vector3.new(scale, scale, scale * 1.2), colors[coralTurn % #colors + 1], nil, 0.04)
	end
	local function kelp(parent, x, z, scale)
		coralTurn += 1
		piece(parent, if coralTurn % 2 == 0 then "RibbonKelp1" else "RibbonKelp2",
			CFrame.new(x, FLOOR, z) * CFrame.Angles(0, random:NextNumber(0, 6), 0), Vector3.new(1.35, 1, 1.35) * scale,
			C.kelp[coralTurn % 2 + 1], nil, 0.03)
	end

	-- Each cluster has one dominant rock, two supports, then small living accents on the open side.
	for _, side in { -1, 1 } do
		local i = 0
		for z = HOME_END + 10, ARCH - 8, 34 do
			i += 1
			local cluster = group(reef, ("%sCluster%d"):format(if side > 0 then "East" else "West", i), "Model")
			local tall = ({ 58, 40, 70, 48 })[i % 4 + 1]
			local x = side * (HALF + 24)
			rock(cluster, x + side * random:NextNumber(0, 8), z, 46, tall, 44, i % 3 + 1)
			rock(cluster, side * (HALF + 10), z + 15, 27, tall * 0.48, 25, (i + 1) % 3 + 1)
			rock(cluster, side * (HALF + 5), z - 9, 17, tall * 0.26, 17, (i + 2) % 3 + 1)
			if i % 2 == 0 then
				kelp(cluster, side * (HALF + 1), z + 4, 1.25)
				kelp(cluster, side * (HALF + 3), z + 8, 0.95)
				coral(cluster, side * (HALF - 3), z - 14, 0.9)
			else
				coral(cluster, side * (HALF - 2), z + 2, 1.35)
				coral(cluster, side * (HALF - 3), z + 11, 0.8)
			end
		end
	end
	-- Home end: a calm backing wall.
	for i = -5, 5 do
		rock(reef, i * 28, HOME_END - 16 - math.abs(i % 2) * 6, 38, 34 + (i * i) % 23, 32, (i + 6) % 3 + 1)
	end
	for _, spot in { { -112, -14, 1.4 }, { -72, -17, 1 }, { 66, -17, 1.2 }, { 108, -13, 1.5 } } do
		coral(reef, spot[1], spot[2], spot[3])
		kelp(reef, spot[1] + 9, spot[2] - 2, 1.1)
	end

	-- Beyond the walls: soft distant shapes only.
	local distance = group(root, "Distance")
	for i = 1, 22 do
		local side = if i % 2 == 0 then 1 else -1
		local tall = random:NextNumber(70, 150)
		local x, z
		if i <= 14 then
			x, z = side * random:NextNumber(225, 300), i * 34 - 40
		else
			x, z = (i - 18.5) * 62, random:NextNumber(620, 700)
		end
		local p = rock(distance, x, z, random:NextNumber(60, 95), tall, random:NextNumber(60, 95), 1, "FarRock")
		p.Color = C.far
		p.CastShadow = false
	end

	---------------------------------------------------------------- exit arch and stub
	local exit = group(root, "ExitArch", "Model")
	local RADIUS, SPRING = 27, 16 -- inner opening is 48 wide
	for _, side in { -1, 1 } do
		for level = 0, 3 do
			part(exit, "Pillar", Vector3.new(8 - level % 2 * 0.7, SPRING / 4 + 0.05, 9 - level % 2 * 0.7),
				CFrame.new(side * (RADIUS + 1), FLOOR + SPRING / 4 * (level + 0.5), ARCH), if level % 2 == 0 then C.stone else C.stoneDark)
		end
		part(exit, "PillarFoot", Vector3.new(11, 2.4, 12), CFrame.new(side * (RADIUS + 1), FLOOR + 1, ARCH), C.stoneDark)
		part(exit, "PillarCap", Vector3.new(10, 1.6, 11), CFrame.new(side * (RADIUS + 1), FLOOR + SPRING + 0.6, ARCH), C.stone)
		part(exit, "PillarCollision", Vector3.new(8, 60, 9), CFrame.new(side * (RADIUS + 2), FLOOR + 30, ARCH), C.stone, wall)
	end
	local VOUSSOIRS = 13
	for i = 1, VOUSSOIRS do
		local angle = rad(-90 + (i - 0.5) * 180 / VOUSSOIRS)
		part(exit, "ArchStone", Vector3.new(7.9, 6.4 + i % 2 * 0.7, 7.6 + i % 2 * 0.6),
			CFrame.new(0, FLOOR + SPRING + 1, ARCH) * CFrame.Angles(0, 0, angle) * CFrame.new(0, RADIUS + 1.6, 0),
			if i % 2 == 0 then C.stone else C.stoneDark)
	end

	-- Scalloped fan: ribs spread round a hinge. `cframe` is the hinge, ribs rise along +Y, inside faces -Z.
	local function scallop(parent, cframe, radius, ribs, spread, depth)
		for i = 1, ribs do
			local t = (i - 0.5) / ribs * 2 - 1
			local angle = -t * rad(spread)
			local long = radius * (1 - 0.16 * t * t)
			local wide = 2 * radius * math.sin(rad(spread) / ribs) * 1.5
			local rib = cframe * CFrame.Angles(0, 0, angle)
			ellipsoid(parent, "ShellBack", Vector3.new(wide, long * 1.06, depth), rib * CFrame.new(0, long * 0.53, 0), C.lavender)
			ellipsoid(parent, "ShellInner", Vector3.new(wide * 0.86, long * 0.94, depth * 0.8), rib * CFrame.new(0, long * 0.48, -depth * 0.2), C.pink)
			ellipsoid(parent, "ShellHeart", Vector3.new(wide * 0.62, long * 0.62, depth * 0.72), rib * CFrame.new(0, long * 0.33, -depth * 0.34), C.blush,
				{ CastShadow = false })
		end
	end

	-- Split shell with the amber home pearl, readable from both directions.
	local crown = CFrame.new(0, FLOOR + SPRING + RADIUS + 5, ARCH)
	for _, facing in { 0, math.pi } do
		local front = crown * CFrame.Angles(0, facing, 0)
		for _, side in { -1, 1 } do
			scallop(exit, front * CFrame.new(side * 1.6, -1, 1) * CFrame.Angles(0, 0, side * rad(-37)), 20, 5, 31, 3)
		end
	end
	local pearl = part(exit, "HomePearl", Vector3.one * 7, crown * CFrame.new(0, 4.5, 0), C.amber, { Material = Enum.Material.Neon, Shape = Enum.PartType.Ball, CastShadow = false })
	pearl.Size = Vector3.one * 9
	light(pearl, C.amber, 48, 1.6)

	-- Rock shoulders carry the arch into the reef edges.
	for _, side in { -1, 1 } do
		for i, spec in { { 46, 30, 34 }, { 72, 44, 40 }, { 102, 34, 38 }, { 128, 52, 40 } } do
			rock(exit, side * spec[1], ARCH + 8 + i % 2 * 5, spec[3], spec[2], 32, (i + side) % 3 + 1)
		end
		coral(exit, side * 41, ARCH - 9, 1.4, if side > 0 then "FanCoral2" else "FanCoral1")
		coral(exit, side * 60, ARCH - 10, 1.1, "TubeSponge")
		kelp(exit, side * 52, ARCH - 8, 1.2)
		kelp(exit, side * 84, ARCH - 9, 1.4)
		coral(exit, side * 96, ARCH - 10, 1.5)
	end

	local safe = group(root, "SafeLine", "Model")
	for _, offset in { -1.7, 1.7 } do
		part(safe, "Line", Vector3.new(LANE - 4, 0.12, 0.5), CFrame.new(0, FLOOR + 0.2, SAFE_LINE + offset), C.teal,
			{ Material = Enum.Material.Neon, CastShadow = false })
	end
	part(safe, "Band", Vector3.new(LANE - 4, 0.08, 3), CFrame.new(0, FLOOR + 0.18, SAFE_LINE), C.teal,
		{ Material = Enum.Material.Neon, Transparency = 0.72, CastShadow = false })

	local stub = group(root, "ReefApproachStub", "Model")
	for _, side in { -1, 1 } do
		for i = 1, 4 do
			local z = ARCH + 12 + i * 20
			rock(stub, side * (62 + i % 2 * 6), z, 30, 20 + i * 7, 28, i % 3 + 1)
			if i % 2 == 0 then
				coral(stub, side * 46, z - 6, 1.1)
			else
				kelp(stub, side * 48, z - 4, 1.2)
			end
		end
	end

	---------------------------------------------------------------- plots
	local function lantern(parent, cframe, lit)
		part(parent, "LanternBase", Vector3.new(1.5, 0.3, 1.5), cframe * CFrame.new(0, 0.15, 0), C.woodDark)
		local glow = part(parent, "LanternGlow", Vector3.new(1.1, 1.1, 1.1), cframe * CFrame.new(0, 0.85, 0), C.amber, { Material = Enum.Material.Neon, CastShadow = false })
		part(parent, "LanternCap", Vector3.new(1.6, 0.3, 1.6), cframe * CFrame.new(0, 1.55, 0), C.woodDark)
		if lit then
			light(glow, C.amber, 14, 0.9)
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
		if imported(parent, "ReefFence", cframe) then
			return
		end
		local m = group(parent, "TEMP_ReefFence", "Model")
		local wood = { Material = Enum.Material.WoodPlanks }
		for _, side in { -1, 1 } do
			part(m, "Post", Vector3.new(1.1, 4, 1.1), cframe * CFrame.new(side * 4, 2, 0), C.wood, wood)
			part(m, "Rope", Vector3.new(1.3, 0.7, 1.3), cframe * CFrame.new(side * 4, 3.1, 0), C.rope)
		end
		for _, y in { 0.9, 3.3 } do
			part(m, "Rail", Vector3.new(7.4, 0.55, 0.5), cframe * CFrame.new(0, y, 0), C.wood, wood)
		end
		for _, side in { -1, 1 } do
			part(m, "Brace", Vector3.new(7.2, 0.42, 0.32), cframe * CFrame.new(0, 2.1, side * 0.12) * CFrame.Angles(0, 0, side * rad(17)), C.woodDark, wood)
		end
	end

	local plots = group(root, "Plots")
	for index = 1, 8 do
		local row = (index + 1) // 2
		local side = if index % 2 == 1 then 1 else -1
		local model = group(plots, ("Plot%02d"):format(index), "Model")
		model:SetAttribute("Row", row)
		model:SetAttribute("GateFaces", if side > 0 then "-X" else "+X")
		model:SetAttribute("Finished", index == HERO)

		-- Local frame: origin at the gate centre on the sand, -Z runs into the plot, +X is to the right.
		local middle = FIRST_ROW + (row - 1) * (PLOT + ROW_GAP) + PLOT / 2
		local gate = Vector3.new(side * LANE / 2, FLOOR, middle)
		local frame = CFrame.lookAt(gate, gate + Vector3.new(side, 0, 0))
		local function at(x, y, depth)
			return frame * CFrame.new(x, y, -depth)
		end

		local origin = part(model, "Origin", Vector3.new(1, 0.2, 1), frame, C.teal, { Transparency = 1, CastShadow = false })
		model.PrimaryPart = origin
		for name, spot in {
			GateAnchor = { 0, 0, 0 },
			SignAnchor = { 15, 0, 0 },
			UpgradeAnchor = { -15, 0, 7 },
			PetAreaAnchor = { 0, 0, 36 },
			IncubatorAnchor = { -20, 0, 66 },
			TrainerAnchor = { 20, 0, 66 },
		} do
			local a = Instance.new("Attachment")
			a.Name = name
			a.CFrame = CFrame.new(spot[1], spot[2], -spot[3])
			a.Parent = origin
		end

		if index ~= HERO then
			-- Reserved footprint: low, plain and unfinished on purpose.
			local grey = rgb(176, 170, 158)
			local function curb(x0, d0, x1, d1)
				part(model, "ReservedEdge", Vector3.new(math.abs(x1 - x0) + 1, 1.4, math.abs(d1 - d0) + 1),
					at((x0 + x1) / 2, 0.7, (d0 + d1) / 2), grey)
			end
			curb(-PLOT / 2, 0, -GATE / 2, 0)
			curb(GATE / 2, 0, PLOT / 2, 0)
			curb(-PLOT / 2, PLOT, PLOT / 2, PLOT)
			curb(-PLOT / 2, 0, -PLOT / 2, PLOT)
			curb(PLOT / 2, 0, PLOT / 2, PLOT)
			for _, x in { -GATE / 2, GATE / 2 } do
				part(model, "ReservedGatePost", Vector3.new(1.6, 3.6, 1.6), at(x, 1.8, 0), grey)
			end
			continue
		end

		------------------------------------------------------------ the finished plot
		local fences = group(model, "Fence", "Model")
		for i = 0, 9 do
			local along = -PLOT / 2 + 4 + i * 8
			fence(fences, at(along, 0, PLOT))
			fence(fences, at(-PLOT / 2, 0, i * 8 + 4) * CFrame.Angles(0, math.pi / 2, 0))
			fence(fences, at(PLOT / 2, 0, i * 8 + 4) * CFrame.Angles(0, math.pi / 2, 0))
			if math.abs(along) > GATE / 2 then
				fence(fences, at(along, 0, 0))
			end
		end

		local gateModel = group(model, "Gate", "Model")
		for _, x in { -GATE / 2, GATE / 2 } do
			part(gateModel, "GatePost", Vector3.new(1.9, 5, 1.9), at(x, 2.5, 0), C.wood, { Material = Enum.Material.WoodPlanks })
			part(gateModel, "GateRope", Vector3.new(2.15, 0.9, 2.15), at(x, 3.7, 0), C.rope)
			lantern(gateModel, at(x, 5, 0), true)
		end
		for _, corner in { { -40, 0 }, { 40, 0 }, { -40, 80 }, { 40, 80 }, { 0, 80 }, { -40, 40 }, { 40, 40 } } do
			lantern(gateModel, at(corner[1], 4.05, corner[2]), false)
		end

		-- Sign: uneven planks on two stakes, facing the lane, low enough to see over.
		local sign = group(model, "Sign", "Model")
		local board = at(15.5, 4.3, -1.5) * CFrame.Angles(rad(6), math.pi, 0)
		for i, plank in { { 1.35, 11, 1.1 }, { 0, 11.6, -1.3 }, { -1.35, 10.8, 0.7 } } do
			part(sign, "Plank", Vector3.new(plank[2], 1.42, 0.55), board * CFrame.new(0, plank[1], 0) * CFrame.Angles(0, 0, rad(plank[3])),
				if i == 2 then C.wood else rgb(154, 98, 58), { Material = Enum.Material.Wood })
		end
		for _, x in { -3.8, 3.8 } do
			part(sign, "Stake", Vector3.new(0.9, 6.2, 0.7), at(15.5 + x, 2.9, -0.95), C.woodDark, { Material = Enum.Material.Wood })
			part(sign, "StakeRope", Vector3.new(1.05, 0.5, 1.5), at(15.5 + x, 5.2, -1.2), C.rope)
		end
		local face = part(sign, "SignFace", Vector3.new(10.4, 3.6, 0.1), board * CFrame.new(0, 0, -0.42), C.wood, { Transparency = 1, CastShadow = false })
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0.4
		gui.Parent = face
		local label = Instance.new("TextLabel")
		label.Name = "PlotName"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = "My Reef"
		label.TextColor3 = rgb(255, 246, 226)
		label.TextScaled = true
		label.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		label.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Color = C.woodDark
		stroke.Thickness = 5
		stroke.Parent = label
		piece(sign, "FanCoral1", at(23.5, 0, -2.2), 0.42, C.coral[1], "SignCoral")
		piece(sign, "Rock2", at(24, 0, -1.6), Vector3.new(0.2, 0.1, 0.17), C.rocks[1], "SignRock", 0.2)

		-- Upgrade pad with its own simple hitbox.
		local pad = group(model, "UpgradePad", "Model")
		local padAt = at(-15, 0, 7)
		if not imported(pad, "UpgradePad", padAt) then
			local temp = group(pad, "TEMP_UpgradePad", "Model")
			disc(temp, "Base", 0.5, 5, padAt * CFrame.new(0, 0.25, 0) * UPRIGHT, C.stoneDark)
			disc(temp, "Ring", 0.12, 4.2, padAt * CFrame.new(0, 0.52, 0) * UPRIGHT, C.green, { Material = Enum.Material.Neon, CastShadow = false })
			disc(temp, "Plate", 0.12, 3.5, padAt * CFrame.new(0, 0.58, 0) * UPRIGHT, rgb(60, 130, 76))
		end
		disc(pad, "UpgradeHitbox", 6, 6, padAt * CFrame.new(0, 3, 0) * UPRIGHT, C.green, { Transparency = 1, CastShadow = false })
		light(part(pad, "PadGlow", Vector3.one * 0.2, padAt * CFrame.new(0, 1.4, 0), C.green, { Transparency = 1, CastShadow = false }), C.green, 9, 0.7)

		-- Clam incubator: stone nest, open scallop, warm heart.
		local clam = group(model, "ClamIncubator", "Model")
		local clamAt = at(-20, 0, 66) * CFrame.Angles(0, math.pi + rad(16), 0) -- its -Z faces the gate
		for i = 0, 8 do
			local a = rad(i * 40)
			local s = 0.34 + (i * 5 % 4) * 0.035
			piece(clam, "Rock" .. (i % 4 + 1), clamAt * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 6.6) * CFrame.Angles(0, i * 1.7, 0),
				Vector3.new(s, s * 0.42, s), C.rocks[i % 3 + 1], "NestStone", 0.2)
		end
		disc(clam, "NestPlinth", 2.2, 13.5, clamAt * CFrame.new(0, 1.1, 0) * UPRIGHT, C.stoneDark)
		-- `clamAt` looks toward the gate, so its hinge sits behind the egg.
		local hinge = clamAt * CFrame.new(0, 2.6, 4.2)
		scallop(clam, hinge * CFrame.Angles(rad(16), 0, 0), 11.5, 9, 74, 2.3)
		scallop(clam, hinge * CFrame.new(0, 0.2, 0.4) * CFrame.Angles(rad(-83), 0, 0) , 10.5, 9, 72, 2)
		ellipsoid(clam, "Hinge", Vector3.new(7, 2.4, 2.6), hinge * CFrame.new(0, 0.2, 0.7), C.lavender)
		local cushion = ellipsoid(clam, "WarmCushion", Vector3.new(6.4, 1.8, 5.4), clamAt * CFrame.new(0, 4.4, -1.6), rgb(255, 224, 190))
		local glow = light(cushion, rgb(255, 176, 150), 15, 1.1)
		glow.Name = "IncubatorGlow"
		local eggAt = clamAt * CFrame.new(0, 5, -1.8)
		if not imported(clam, "SunstripeEgg", eggAt) then
			local egg = group(clam, "TEMP_SunstripeEgg", "Model")
			ellipsoid(egg, "Shell", Vector3.new(2.3, 3, 2.3), eggAt * CFrame.new(0, 1.5, 0), rgb(255, 238, 200))
			for _, band in { { 0.9, 2.12 }, { 1.7, 2.32 } } do
				disc(egg, "Stripe", 0.42, band[2], eggAt * CFrame.new(0, band[1], 0) * UPRIGHT, C.yellow)
			end
		end
		for i, spot in { { -5.6, -4.4, 0.75 }, { 5.8, -3.6, 0.6 } } do
			piece(clam, "FanCoral" .. i, clamAt * CFrame.new(spot[1] * 1.45, 0.3, spot[2]), spot[3], C.coral[i], "NestCoral")
		end

		-- Current trainer: a glass flow tube between two heavy collars. Swimmers face along local X.
		local trainer = group(model, "CurrentTrainer", "Model")
		local tr = at(20, 0, 66) * CFrame.Angles(0, rad(10), 0)
		local LONG, TUBE, MID = 17, 8.6, 6.2
		part(trainer, "Base", Vector3.new(LONG + 5, 1.1, 9.5), tr * CFrame.new(0, 0.55, 0), C.stoneDark)
		part(trainer, "BaseStep", Vector3.new(LONG + 3, 0.9, 7.4), tr * CFrame.new(0, 1.5, 0), C.navy)
		part(trainer, "BaseGlow", Vector3.new(LONG + 3.1, 0.22, 7.5), tr * CFrame.new(0, 1.35, 0), C.teal, { Material = Enum.Material.Neon, CastShadow = false })
		disc(trainer, "FlowTube", LONG, TUBE, tr * CFrame.new(0, MID, 0), rgb(120, 226, 255), { Material = Enum.Material.Glass, Transparency = 0.62, CastShadow = false })
		disc(trainer, "FlowCore", LONG - 0.4, TUBE * 0.5, tr * CFrame.new(0, MID, 0), rgb(120, 236, 255), { Material = Enum.Material.Neon, Transparency = 0.86, CastShadow = false })
		for _, x in { -1, 1 } do
			local collar = tr * CFrame.new(x * (LONG / 2), MID, 0)
			-- Collars are rings of blocks, so the tube stays visibly hollow.
			for i = 1, 12 do
				local turn = CFrame.Angles(rad(i * 30), 0, 0)
				part(trainer, "Collar", Vector3.new(2.6, 1.7, 2.75), collar * turn * CFrame.new(0, TUBE / 2 + 0.45, 0), C.navy)
				part(trainer, "CollarTrim", Vector3.new(0.7, 1.9, 2.85), collar * CFrame.new(-x * 1.2, 0, 0) * turn * CFrame.new(0, TUBE / 2 + 0.45, 0), C.yellow)
			end
			part(trainer, "Foot", Vector3.new(3, 2.6, 6), tr * CFrame.new(x * (LONG / 2), 2.2, 0), C.navy)
		end
		for _, y in { 0.98, -0.98 } do
			part(trainer, "SpineRail", Vector3.new(LONG - 2.4, 0.5, 1), tr * CFrame.new(0, MID + y * (TUBE / 2 + 0.2), 0), C.navy)
		end
		for i = -1, 1 do
			for _, tilt in { -1, 1 } do
				-- Drawn on the gate side of the tube, pointing with the current.
				part(trainer, "FlowArrow", Vector3.new(2.6, 0.72, 0.3),
					tr * CFrame.new(i * 3.6, MID, TUBE / 2 - 0.2) * CFrame.new(0, tilt * 0.8, 0) * CFrame.Angles(0, 0, -tilt * rad(42)),
					rgb(236, 255, 255), { Material = Enum.Material.Neon, CastShadow = false })
			end
		end
		local console = tr * CFrame.new(-LONG / 2 - 1.2, 0, 5.8) * CFrame.Angles(0, rad(-14), 0)
		part(trainer, "ConsoleStem", Vector3.new(1.5, 4, 1.3), console * CFrame.new(0, 2, 0), C.navy)
		part(trainer, "ConsoleHead", Vector3.new(3, 2.3, 1.2), console * CFrame.new(0, 4.7, 0) * CFrame.Angles(rad(-18), 0, 0), C.yellow)
		part(trainer, "ConsoleScreen", Vector3.new(2.3, 1.5, 0.2), console * CFrame.new(0, 4.7, 0) * CFrame.Angles(rad(-18), 0, 0) * CFrame.new(0, 0, 0.6), C.teal, { Material = Enum.Material.Neon, CastShadow = false })
		light(part(trainer, "TubeLight", Vector3.one * 0.2, tr * CFrame.new(0, MID, 3), C.teal, { Transparency = 1, CastShadow = false }), C.teal, 14, 0.7)

		-- One stationary pet shows scale. Not a gameplay pet.
		local pets = group(model, "PetPreview", "Model")
		local petAt = at(4, 5, 34) * CFrame.Angles(0, math.pi + rad(24), 0)
		if not imported(pets, "SunnyPuff", petAt) then
			local puff = group(pets, "TEMP_SunnyPuff", "Model")
			ellipsoid(puff, "Body", Vector3.new(4, 3.4, 3.8), petAt * CFrame.new(0, 1.7, 0), C.yellow)
			ellipsoid(puff, "Belly", Vector3.new(3.4, 2.5, 3.4), petAt * CFrame.new(0, 1.25, -0.35), rgb(255, 244, 214))
			for _, x in { -1, 1 } do
				ellipsoid(puff, "Eye", Vector3.new(0.5, 0.7, 0.4), petAt * CFrame.new(x * 0.85, 2.2, -1.75), rgb(30, 30, 50))
				ellipsoid(puff, "Fin", Vector3.new(1.5, 1, 0.4), petAt * CFrame.new(x * 2.2, 1.7, 0) * CFrame.Angles(0, 0, x * 0.4), rgb(255, 160, 60))
			end
		end

		-- Planting stays against the fence. The middle is open for pets and large eggs.
		local plants = group(model, "Planting", "Model")
		for _, spec in {
			{ "RibbonKelp1", -34, 74, 0.62, C.kelp[1] }, { "RibbonKelp2", -31, 76, 0.48, C.kelp[2] },
			{ "FanCoral1", 35, 74, 0.95, C.coral[1] }, { "TubeSponge", 36, 66, 0.8, C.sponge[1] },
			{ "FanCoral2", -36, 30, 0.7, C.coral[3] }, { "TubeSponge", 36, 24, 0.62, C.sponge[2] },
			{ "RibbonKelp2", 2, 77, 0.55, C.kelp[1] },
		} do
			piece(plants, spec[1], at(spec[2], 0, spec[3]) * CFrame.Angles(0, random:NextNumber(-0.5, 0.5), 0), spec[4], spec[5])
			piece(plants, "Rock" .. random:NextInteger(1, 4), at(spec[2] + 1.5, 0, spec[3] + 1.2), Vector3.new(0.24, 0.13, 0.22), C.rocks[random:NextInteger(1, 3)], "PlantRock", 0.2)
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
	for i, spot in { Vector3.new(-128, FLOOR + 1, 40), Vector3.new(128, FLOOR + 1, 150), Vector3.new(-46, FLOOR + 1, ARCH - 14) } do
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
