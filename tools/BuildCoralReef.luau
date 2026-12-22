-- Edit-mode builder for Workspace.SeaEggCoralReef, the first biome past the sanctuary arch. Needs
-- SeaEggKit, SeaEggCoralKit, SeaEggAssets and a built sanctuary, whose floor, water and bounds it shares.
-- Rebuilding replaces the previous reef only. Facing outbound (+Z), +X is on the left.
local ServerStorage = game:GetService("ServerStorage")

local rgb = Color3.fromRGB
local rad = math.rad

-- Studs. Must agree with BuildSanctuary.
local FLOOR = 60
local ARCH = 524
local V = Vector3.new
-- The guardian is the King Puffer, drawn by GuardianVisual. true brings back the old SunnyPuff stand-in
-- as well, as a fallback; remove the SeaEggGuardian tag from GuardianAnchor to hide the King Puffer.
local SHOW_STAND_IN = false

local C = {
	sand = rgb(255, 210, 150),
	-- Limestone, light to deep. Layers alternate, so the strata read from far away.
	rocks = { rgb(142, 160, 184), rgb(104, 126, 164), rgb(170, 180, 194), rgb(118, 118, 168), rgb(84, 104, 150) },
	pale = { rgb(226, 214, 206), rgb(204, 196, 204), rgb(238, 224, 204) },
	deep = { rgb(58, 104, 116), rgb(46, 88, 104), rgb(72, 124, 124) },
	pink = rgb(240, 84, 150), rose = rgb(255, 122, 142), purple = rgb(168, 104, 226), lilac = rgb(202, 148, 238),
	orange = rgb(255, 138, 58), amber = rgb(255, 184, 84), salmon = rgb(255, 146, 122), teal = rgb(84, 200, 188), gold = rgb(236, 206, 104),
	kelp = { rgb(92, 196, 84), rgb(46, 158, 100), rgb(132, 208, 78) },
	forest = { rgb(40, 132, 88), rgb(28, 108, 84), rgb(70, 156, 84) },
	shell = { rgb(255, 226, 206), rgb(255, 190, 196), rgb(250, 236, 214) },
	star = { rgb(255, 128, 66), rgb(236, 84, 110), rgb(255, 176, 70) },
}

return function()
	local kit = assert(ServerStorage:FindFirstChild("SeaEggKit"), "Run BuildReefKit first")
	local coral = assert(ServerStorage:FindFirstChild("SeaEggCoralKit"), "Run BuildCoralKit first")
	local assets = assert(ServerStorage:FindFirstChild("SeaEggAssets"), "Run PrepareAssets first")
	assert(workspace:FindFirstChild("SeaEggSanctuary"), "Run BuildSanctuary first")

	local root = Instance.new("Model")
	root.Name = "SeaEggCoralReef"
	local function group(parent, name, class)
		local g = Instance.new(class or "Model")
		g.Name = name
		g.Parent = parent
		return g
	end
	local function part(parent, name, size, cframe, color, props)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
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

	---------------------------------------------------------------- sand
	-- `d` is always the distance past the sanctuary arch.
	local ground = group(root, "Sand", "Folder")
	local dunes = {}
	for _, s in {
		-- Low swells across the route, never high enough to force a climb.
		{ 14, 42, 78, 2.2, 46 }, { -18, 78, 70, 2.6, 40 }, { 20, 128, 84, 3, 50 }, { -8, 176, 64, 2.2, 44 }, { 16, 226, 88, 3.2, 56 }, { -22, 274, 80, 2.6, 46 },
		-- Banks that carry the reef up into the cliffs.
		{ 92, 58, 92, 8, 110 }, { 104, 150, 110, 11, 120 }, { 96, 250, 96, 8, 120 },
		{ -98, 46, 100, 9, 104 }, { -104, 128, 84, 7, 84 }, { -112, 212, 96, 7, 110 }, { -92, 284, 96, 7, 70 },
	} do
		local p = coral.Dune:Clone()
		p.Name = "SandRise"
		p.Color = C.sand
		p.Material = Enum.Material.Sand
		p.Size = V(s[3], s[4], s[5])
		p.CFrame = CFrame.new(s[1], FLOOR + s[4] / 2 - 0.05, ARCH + s[2])
		p.CanCollide = true
		p.CanQuery = true
		p.CastShadow = false
		p:AddTag("SeaEggDune") -- ReefAmbience lays the moving light over it
		p.Parent = ground
		table.insert(dunes, p)
	end
	local function sandAt(x, d)
		local high = 0
		for _, p in dunes do
			local u, v = (x - p.Position.X) / (p.Size.X / 2), (ARCH + d - p.Position.Z) / (p.Size.Z / 2)
			local r = u * u + v * v
			if r < 1 then
				high = math.max(high, p.Size.Y * (math.sqrt(100 - 51 * r) - 7) / 3)
			end
		end
		return FLOOR + high
	end

	---------------------------------------------------------------- placing
	-- A solid stone standing on the sand, or with its base at `y`. Its foot always sinks a little.
	local function stone(parent, kind, x, d, size, color, yaw, lean, y)
		local p = coral[kind]:Clone()
		p.Name = "Limestone"
		p.Size = size
		p.Color = color
		p.CFrame = CFrame.new(x, (y or sandAt(x, d) - size.Y * 0.14) + size.Y / 2, ARCH + d)
			* CFrame.Angles(0, yaw or 0, 0) * CFrame.Angles(lean or 0, 0, (lean or 0) * 0.6)
		p.CanCollide = true
		p.CanQuery = true
		p.CastShadow = size.Magnitude > 16
		p.Parent = parent
		return p
	end

	-- Small things with no simple version just stop being drawn once they are a few pixels tall.
	local function small(p, reach)
		p.CastShadow = false
		p:SetAttribute("FarAt", reach)
		p:AddTag("SeaEggNear")
	end

	local function plant(parent, kind, at, scale, color, stretch)
		local source = kit:FindFirstChild(kind) or coral[kind]
		local far = kit:FindFirstChild(kind .. "Far") or coral:FindFirstChild(kind .. "Far")
		local p = source:Clone()
		p.Name = kind
		p.Size = source.Size * scale * (stretch or Vector3.one)
		p.Color = color
		p.CFrame = at * CFrame.new(0, p.Size.Y * 0.45, 0)
		p.CastShadow = scale > 1.2
		if far then
			-- Bigger pieces keep their detail for longer, so the swap stays small on screen.
			local limit = math.clamp(95 * math.max(1, scale * 0.85), 95, 260)
			local simple = far:Clone()
			simple.Name = kind .. "Far"
			simple.Size, simple.CFrame, simple.Color = p.Size, p.CFrame, p.Color
			simple.CastShadow = false
			simple.Transparency = 1
			simple:SetAttribute("FarAt", limit)

			p:SetAttribute("FarAt", limit)
			p:AddTag("SeaEggNear")
			simple:AddTag("SeaEggFar")
			simple.Parent = parent
		end
		p.Parent = parent
		return p
	end

	-- An arrangement: { kind, across, along, scale, colour, turn }, one dominant shape first.
	-- `yaw` turns the whole group so its low accents face the viewer; `y` puts it on a ledge.
	local RECIPES = {
		fans = {
			{ "FanCoral1", 0, 0, 1.9, "purple", 0.2 }, { "FanCoral2", 5.5, -4, 1.25, "pink", -0.35 }, { "BrainCoral", -6.5, -3.5, 0.75, "lilac", 0 },
			{ "Staghorn", -3, -7, 0.8, "rose", 1 }, { "SeaGrass", 4, -8, 0.8, "g1", 0 }, { "SeaGrass", -9, -5, 0.6, "g3", 2 },
		},
		sponges = {
			{ "TubeSponge", 0, 0, 2.3, "orange", 0.5 }, { "TubeSponge", 7.5, -3, 1.3, "amber", 2.2 }, { "PlateCoral", -8, -2, 1.25, "salmon", 0.4 },
			{ "Staghorn", 3, -7.5, 0.85, "pink", 0.2 }, { "SeaGrass", -4, -7, 0.7, "g2", 1 },
		},
		tables = {
			{ "PlateCoral", 0, 0, 2.7, "lilac", 0.3 }, { "PlateCoral", 10, -4, 1.5, "teal", 1.7 }, { "PillarCoral", -9, 1, 1.05, "gold", 0 },
			{ "BrainCoral", 3, -9, 0.7, "rose", 0 }, { "Starfish", -4, -9, 0.7, "star", 0 },
		},
		trees = {
			{ "TreeCoral", 0, 0, 1.5, "pink", 0 }, { "TreeCoral", -8.5, -2, 0.9, "salmon", 2 }, { "BrainCoral", 7.5, -3, 1.15, "teal", 0.6 },
			{ "FanCoral2", 4, 4.5, 1.3, "purple", 0.3 }, { "SeaGrass", 0, -7.5, 0.75, "g1", 0 }, { "Staghorn", -5, -7.5, 0.6, "amber", 0 },
		},
		pillars = {
			{ "PillarCoral", 0, 0, 1.75, "lilac", 0.3 }, { "PillarCoral", 7, -2.5, 1.05, "purple", 1.6 }, { "TubeSponge", -7, -1, 1.35, "orange", 0 },
			{ "FanCoral1", -2, 5, 1.2, "rose", -0.2 }, { "SeaGrass", 4, -6.5, 0.7, "g3", 0 },
		},
		low = {
			{ "BrainCoral", 0, 0, 1.2, "salmon", 0 }, { "Staghorn", 5.5, -2, 0.9, "purple", 1 }, { "BrainCoral", -5.5, 2, 0.65, "gold", 1 }, { "SeaGrass", -4, -4, 0.65, "g1", 0 },
		},
	}
	local function colour(name)
		if name == "g1" or name == "g2" or name == "g3" then
			return C.kelp[tonumber(string.sub(name, 2))]
		end
		return if name == "star" then C.star[1] else C[name]
	end
	local function cluster(parent, recipe, x, d, yaw, scale, y)
		local m = group(parent, "Coral_" .. recipe)
		local frame = CFrame.new(x, 0, d) * CFrame.Angles(0, yaw, 0)
		for _, s in RECIPES[recipe] do
			local at = frame * V(s[2] * scale, 0, s[3] * scale)
			plant(m, s[1], CFrame.new(at.X, y or sandAt(at.X, at.Z), ARCH + at.Z) * CFrame.Angles(0, yaw + s[6], 0), s[4] * scale, colour(s[5]))
		end
		return m
	end

	-- Kelp blade: three jointed sections, swayed by ReefAmbience through the SeaEggKelp tag.
	local turn = 0
	local function blade(parent, x, d, tall, color, y, slim)
		local scale = V(slim or 1, 1, slim or 1) * tall
		turn += 1
		local kind = ({ "KelpA", "KelpB", "KelpC" })[turn % 3 + 1]
		local base = CFrame.new(x, (y or sandAt(x, d)) - 0.4, ARCH + d) * CFrame.Angles(0, turn * 2.4, 0)
		local model = group(parent, "Kelp")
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
			p.CastShadow = false
			p.Parent = model
		end
		model:SetAttribute("Phase", (x * 0.05 + (ARCH + d) * 0.08) % 6.28)
		model:AddTag("SeaEggKelp")
	end
	local function kelpBed(parent, x, d, count, scale, colors, y)
		for i = 1, count do
			local a, r = i * 2.4, 1.5 * math.sqrt(i) * scale
			blade(parent, x + math.cos(a) * r, d + math.sin(a) * r * 1.4, scale * ({ 1, 0.72, 0.86, 0.55, 0.66 })[(i - 1) % 5 + 1], (colors or C.kelp)[i % 3 + 1], y)
		end
	end

	-- Layered cliff: flat strata stepping back from the route. Each layer is { back, along, width, height,
	-- length, tone, planting }, listed from the sand up. `back` is measured away from the route.
	local function cliff(name, side, x, d, layers)
		local m = group(root, name)
		local y = sandAt(side * x, d) - 4
		for i, s in layers do
			local at = side * (x + s[1] + s[3] / 2)
			stone(m, "Slab" .. (i % 2 + 1), at, d + s[2], V(s[3], s[4], s[5]), C.rocks[s[6]], i * 1.571 * (i % 2) + i * 0.09 * side, 0, y)
			y += s[4] * 0.9
			local grow = s[7]
			if grow then
				local px = side * (x + s[1] + grow[3])
				if grow[1] == "kelp" then
					kelpBed(m, px, d + grow[2], 4, grow[4], nil, y)
				else
					cluster(m, grow[1], px, d + grow[2], side * -math.pi / 2, grow[4], y - 0.2)
				end
			end
		end
		return m, y
	end

	---------------------------------------------------------------- left side: ledges and the sponge hollow
	cliff("EastEntryCliff", 1, 104, 40, {
		{ 0, 0, 62, 11, 66, 2, { "fans", -14, 8, 0.8 } }, { 9, 5, 56, 9, 54, 1, { "low", 14, 7, 0.9 } }, { 19, -4, 50, 13, 48, 4, { "trees", 4, 8, 0.85 } },
		{ 30, 3, 44, 10, 40, 3 }, { 36, -5, 40, 16, 36, 2, { "kelp", -4, 9, 0.8 } },
	})
	-- The scalloped ledge reaches furthest toward the route: broad, low and easy to cross.
	cliff("EastScallopedLedge", 1, 76, 136, {
		{ 0, 0, 60, 8, 62, 3, { "tables", -12, 10, 0.85 } }, { 14, 10, 60, 8, 56, 1, { "sponges", 14, 9, 0.8 } }, { 30, -4, 56, 10, 60, 2, { "fans", -10, 8, 0.95 } },
		{ 45, 6, 52, 15, 50, 4, { "pillars", 8, 8, 0.9 } }, { 56, -2, 46, 14, 44, 1, { "trees", 0, 9, 0.9 } }, { 64, 4, 40, 20, 38, 5 },
	})
	cliff("EastFarCliff", 1, 108, 226, {
		{ 0, 0, 60, 14, 70, 5, { "pillars", -16, 8, 0.9 } }, { 7, -7, 54, 10, 50, 2, { "kelp", 12, 8, 0.9 } }, { 13, 3, 50, 18, 54, 1, { "low", -10, 7, 1 } },
		{ 26, -3, 44, 13, 40, 4, { "fans", 2, 8, 0.85 } }, { 32, 2, 40, 20, 34, 2 },
	})
	---------------------------------------------------------------- right side: entry bluff and the nest amphitheatre
	cliff("WestEntryCliff", -1, 100, 56, {
		{ 0, 0, 64, 13, 74, 4, { "trees", 12, 9, 0.9 } }, { 12, -8, 56, 9, 56, 3, { "sponges", -12, 8, 0.75 } }, { 18, 6, 52, 16, 50, 2, { "fans", 8, 8, 0.9 } },
		{ 32, -2, 44, 12, 44, 1, { "kelp", -6, 8, 0.8 } }, { 38, 3, 40, 22, 34, 5 },
	})
	cliff("WestNestWall", -1, 106, 186, {
		{ 0, 0, 60, 12, 88, 2, { "pillars", -28, 8, 0.8 } }, { 10, 8, 56, 12, 72, 1, { "fans", 20, 8, 1 } }, { 17, -6, 50, 17, 66, 4, { "tables", -12, 9, 0.8 } },
		{ 29, 5, 46, 12, 52, 3, { "trees", 6, 8, 0.9 } }, { 34, -3, 42, 24, 44, 2 },
	})
	cliff("WestFarCliff", -1, 112, 262, {
		{ 0, 0, 56, 10, 56, 5, { "kelp", -8, 9, 1 } }, { 13, 6, 50, 14, 48, 2, { "low", 6, 8, 1 } }, { 22, -3, 46, 19, 42, 4 }, { 32, 2, 40, 16, 34, 1 },
	})

	-- Tall stones between the cliffs break the skyline. Boulders at their feet hide the joins.
	local stones = group(root, "Stones", "Folder")
	for _, s in {
		{ "Spire1", 134, 86, 30, 78, 30, 5, 0.6, 0.05 }, { "Spire2", 146, 184, 34, 92, 34, 2, 2, -0.04 }, { "Spire1", 142, 280, 34, 70, 32, 5, 3, 0.05 },
		{ "Spire2", -138, 112, 34, 84, 32, 2, 1.1, 0.05 }, { "Spire1", -146, 236, 30, 96, 32, 5, 2.7, -0.05 }, { "Spire2", -138, 8, 34, 62, 30, 4, 0.2, 0.04 }, { "Boulder3", 132, 4, 44, 40, 30, 2, 1.4, 0 },
		{ "Boulder2", 101, 80, 22, 15, 24, 1, 0.4 }, { "Boulder1", 88, 101, 14, 9, 13, 4, 1.8 }, { "Boulder3", 93, 184, 24, 17, 22, 2, 0.9 }, { "Boulder1", 104, 262, 22, 16, 24, 4, 2.2 },
		{ "Boulder2", -97, 101, 22, 14, 20, 1, 0.8 }, { "Boulder1", -84, 95, 13, 8, 14, 3, 2.4 }, { "Boulder3", -101, 240, 20, 13, 22, 1, 1.3 },
		-- Stepping stones of the entry, unequal on purpose.
		{ "Slab1", 66, 24, 30, 6, 24, 3, 0.3 }, { "Boulder1", 60, 20, 14, 10, 13, 2, 1 }, { "Boulder2", -62, 30, 20, 12, 18, 4, 0.5 }, { "Slab2", -72, 34, 28, 5, 28, 1, 1.1 },
	} do
		stone(stones, s[1], s[2], s[3], V(s[4], s[5], s[6]), C.rocks[s[7]], s[8], s[9])
	end

	---------------------------------------------------------------- gardens on the sand
	local gardens = group(root, "Gardens", "Folder")
	local LEFT, RIGHT = -math.pi / 2, math.pi / 2 -- low side turned toward the route
	for _, s in {
		{ "sponges", 62, 40, LEFT + 0.5, 1.6 }, { "low", 45, 62, LEFT, 0.95 }, { "fans", 84, 66, LEFT + 0.2, 1.4 },
		{ "fans", -62, 48, RIGHT - 0.5, 1.8 }, { "low", -44, 24, RIGHT, 0.9 }, { "trees", -88, 74, RIGHT - 0.1, 1.4 },
		{ "tables", 68, 116, LEFT + 0.3, 1.7 }, { "trees", 66, 164, LEFT, 1.6 }, { "low", 46, 186, LEFT - 0.4, 0.95 },
		{ "sponges", 78, 208, LEFT, 1.8 }, { "pillars", 62, 238, LEFT - 0.2, 1.7 }, { "low", 42, 258, LEFT, 0.9 }, { "fans", 74, 284, LEFT, 1.6 },
		{ "tables", -84, 140, RIGHT, 1.3 }, { "pillars", -74, 262, RIGHT + 0.3, 1.6 }, { "fans", -48, 280, RIGHT + 0.2, 1.2 }, { "low", -36, 256, RIGHT, 0.8 },
	} do
		cluster(gardens, s[1], s[2], s[3], s[4], s[5])
	end
	for _, s in { { 84, 32, 5, 1 }, { 88, 88, 4, 1.2 }, { 90, 196, 6, 1.2 }, { 82, 246, 6, 1.4 }, { -86, 28, 4, 1 }, { -92, 86, 5, 1.1 }, { -98, 146, 4, 1.1 }, { -86, 246, 5, 1.25 }, { -66, 284, 5, 1.4 }, { 62, 276, 5, 1.4 } } do
		kelpBed(gardens, s[1], s[2], s[3], s[4])
	end

	---------------------------------------------------------------- the broken coral arch
	-- Spans the route, so outbound it frames the nest and inbound it frames the shell arch.
	local arch = group(root, "BrokenArch")
	arch.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local AX, AD, WIDE, TALL = -9, 95, 50, 55
	local function archFrame(angle)
		local a = rad(angle)
		-- X runs along the curve and Y points out of it.
		return CFrame.new(AX + math.cos(a) * WIDE, FLOOR + math.sin(a) * TALL - 1, ARCH + AD + math.sin(a * 2) * 3) * CFrame.Angles(0, 0, a - math.pi / 2)
	end
	local kinds = { "Boulder1", "Boulder3", "Boulder2" }
	for i, s in {
		{ 0, 21, 20, 20 }, { 11, 18, 18, 17 }, { 22, 17, 15, 17 }, { 33, 16, 14, 15 }, { 43, 15, 13, 15 }, { 52, 13, 11, 13 }, { 59, 9, 8, 10 },
		{ 88, 10, 8, 10 }, { 96, 14, 11, 14 }, { 106, 16, 12, 15 }, { 117, 16, 13, 16 }, { 128, 17, 14, 16 }, { 139, 17, 15, 17 }, { 150, 18, 16, 18 }, { 161, 18, 18, 18 }, { 171, 20, 19, 20 }, { 180, 24, 22, 23 },
	} do
		local p = stone(arch, kinds[i % 3 + 1], 0, 0, V(s[2], s[3], s[4]), C.pale[i * 2 % 3 + 1], 0, 0, 0)
		p.CFrame = archFrame(s[1]) * CFrame.Angles(i * 1.3, 0, math.sin(i * 2) * 0.18)
		p.Name = "ArchStone"
	end
	-- The missing piece lies outside the left foot, clear of the route.
	for i, s in { { 60, 86, 15, 11, 13 }, { 70, 94, 10, 8, 10 }, { 57, 98, 7, 5, 7 }, { -78, 98, 11, 7, 11 } } do
		stone(arch, kinds[i % 3 + 1], s[1], s[2], V(s[3], s[4], s[5]), C.pale[i % 3 + 1], i * 1.2, 0.2)
	end
	-- Living coral on the crown and feet: { angle, along z, kind, scale, colour, turn }.
	for _, s in {
		{ 47, -2, "FanCoral1", 1.15, "pink", 0.2 }, { 37, 2, "Staghorn", 1.1, "salmon", 0 }, { 57, 0, "Staghorn", 0.7, "purple", 1 }, { 26, -3, "FanCoral2", 1.2, "purple", 0.5 },
		{ 92, 0, "Staghorn", 0.85, "pink", 0 }, { 101, 1, "FanCoral2", 1.25, "purple", 0.1 }, { 112, -3, "PillarCoral", 0.8, "gold", 0 }, { 121, 2, "FanCoral1", 1.35, "pink", -0.2 },
		{ 133, -2, "TubeSponge", 1.1, "orange", 0 }, { 145, 2, "FanCoral2", 1.3, "rose", 0.4 }, { 156, -2, "PlateCoral", 1.1, "lilac", 0 },
	} do
		local outward = archFrame(s[1])
		local thick = if s[1] > 80 and s[1] < 135 or s[1] < 60 and s[1] > 30 then 5 else 7
		local at = outward * V(0, thick - 0.8, s[2])
		local up = outward.UpVector:Lerp(Vector3.yAxis, 0.55).Unit
		plant(arch, s[3], CFrame.new(at) * CFrame.fromMatrix(Vector3.zero, up:Cross(Vector3.zAxis).Unit, up) * CFrame.Angles(0, s[6], 0), s[4], colour(s[5]))
	end
	cluster(arch, "sponges", -70, 86, math.pi + 0.5, 0.9)
	cluster(arch, "trees", 50, 84, math.pi - 0.4, 0.75)
	cluster(arch, "low", -68, 108, 0.4, 0.8)

	---------------------------------------------------------------- the guardian's nest
	local nest = group(root, "GuardianNest")
	local NX, ND = -60, 202
	local function around(angle, reach)
		return NX + math.cos(rad(angle)) * reach, ND + math.sin(rad(angle)) * reach
	end
	-- 0 degrees faces the route, 270 faces home. Three gaps stay open: 285 to 340 (the approach),
	-- 25 to 60 (outbound) and 212 to 262 (along the cliff).
	for i, s in {
		{ 72, 31, 17, 11, 16, 1 }, { 92, 34, 20, 17, 19, 4 }, { 114, 35, 22, 22, 20, 2 }, { 137, 36, 22, 25, 22, 1 }, { 160, 36, 23, 22, 20, 4 }, { 182, 35, 20, 17, 19, 2 }, { 200, 35, 15, 11, 15, 3 },
		{ 274, 31, 12, 7, 12, 1 }, { 5, 32, 11, 4.5, 12, 3 },
	} do
		local x, d = around(s[1], s[2])
		stone(nest, kinds[i % 3 + 1], x, d, V(s[3], s[4], s[5]), C.rocks[s[6]], i * 1.1)
	end
	for _, s in {
		{ "FanCoral1", 82, 27, 1.7, "pink" }, { "TreeCoral", 104, 27, 1.1, "salmon" }, { "FanCoral2", 128, 28, 2, "purple" }, { "TubeSponge", 150, 27, 1.7, "orange" },
		{ "FanCoral1", 172, 28, 1.6, "rose" }, { "PillarCoral", 194, 27, 1.1, "lilac" }, { "Staghorn", 203, 27, 0.9, "pink" },
		{ "BrainCoral", 281, 30, 0.9, "teal" }, { "TubeSponge", 267, 28, 1, "amber" }, { "PlateCoral", 274, 25, 0.8, "salmon" },
		{ "BrainCoral", 356, 30, 0.95, "lilac" }, { "Staghorn", 12, 29, 0.85, "rose" }, { "PlateCoral", 4, 27, 0.8, "teal" }, { "SeaGrass", 20, 30, 0.8, "g1" }, { "SeaGrass", 284, 29, 0.7, "g3" }, { "SeaGrass", 66, 28, 0.9, "g2" },
	} do
		local x, d = around(s[2], s[3])
		plant(nest, s[1], CFrame.new(x, sandAt(x, d), ARCH + d) * CFrame.Angles(0, rad(-s[2]) + math.pi / 2, 0), s[4], colour(s[5]))
	end

	-- The coral ring that holds the eggs: two woven rows leaning outward, lowest toward the approach.
	local EX, ED, RING = NX + 11, ND - 6, 8.6
	local mound = coral.Dune:Clone()
	mound.Name = "EggSand"
	mound.Color, mound.Material = C.sand:Lerp(rgb(255, 255, 255), 0.18), Enum.Material.Sand
	mound.Size = V(18, 1.8, 18)
	mound.CFrame = CFrame.new(EX, sandAt(EX, ED) + 0.8, ARCH + ED)
	mound.CastShadow = false
	mound.Parent = nest
	-- A low rim of worn stone ties the coral together.
	for i = 1, 17 do
		local a = i / 17 * math.pi * 2
		local low = 1 - 0.35 * math.max(0, math.cos(a - rad(-50)))
		local x, d = EX + math.cos(a) * (RING + 1), ED + math.sin(a) * (RING + 1)
		local rim = stone(nest, kinds[i % 3 + 1], x, d, V(3.6, (2.5 + i % 3 * 0.4) * low, 4.6), C.pale[i % 3 + 1]:Lerp(C.pink, 0.12), -a, 0.1)
		rim.Name = "NestRim"
		rim.CanCollide = false
	end
	local ringColours = { "pink", "lilac", "salmon", "purple", "rose" }
	for row = 1, 2 do
		local count = if row == 1 then 16 else 21
		for i = 1, count do
			local a = (i + row * 0.5) / count * math.pi * 2
			local front = math.max(0, math.cos(a - rad(-50))) -- 1 at the approach
			local reach = RING + (row - 1) * 2.4
			local x, d = EX + math.cos(a) * reach, ED + math.sin(a) * reach
			local size = (if row == 1 then 0.7 else 0.95) * (1 - front * 0.32) * (0.92 + i % 3 * 0.08)
			plant(nest, "Staghorn", CFrame.new(x, sandAt(x, d) - 0.3, ARCH + d) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -0.42) * CFrame.Angles(0, i * 1.7, 0),
				size, colour(ringColours[(i + row) % 5 + 1]), V(1.25, 0.85, 1.25)).CastShadow = false
		end
	end
	local origin = part(nest, "Origin", Vector3.one, CFrame.new(NX, FLOOR, ARCH + ND), C.sand, { Transparency = 1 })
	local function anchor(name, x, y, d, towardX, towardD)
		local a = Instance.new("Attachment")
		a.Name = name
		a.Parent = origin
		a.WorldCFrame = CFrame.lookAt(V(x, y, ARCH + d), V(towardX, y, ARCH + towardD))
		return a
	end
	-- One hero egg and two smaller ones, apart enough to read as three. Uses the owner's model unchanged.
	local top = sandAt(EX, ED) + 1.2
	for i, s in { { 0, 0.8, 1.95, 0.05 }, { -3.5, -3.5, 1.45, -0.14 }, { 4.6, 1.5, 1.4, 0.13 } } do
		local egg = assets.SunstripeEgg:Clone()
		egg.Name = "SunstripeEgg" .. i
		egg:ScaleTo(s[3])
		egg:PivotTo(CFrame.new(EX + s[1], top - 0.35 - i % 2 * 0.1, ARCH + ED + s[2]) * CFrame.Angles(0, i * 1.3, s[4]))
		egg.Parent = nest
		anchor("EggAnchor" .. i, EX + s[1], top, ED + s[2], 0, ED)
	end

	-- Reserved for the guardian: 26 studs across, behind the eggs and facing them.
	local GX, GD = NX - 11, ND + 7
	local bed = coral.Dune:Clone()
	bed.Name = "GuardianBed"
	bed.Color, bed.Material = C.sand, Enum.Material.Sand
	bed.Size = V(34, 2.2, 32)
	bed.CFrame = CFrame.new(GX, sandAt(GX, GD) + 0.9, ARCH + GD)
	bed.CastShadow = false
	bed.Parent = nest
	local guard = anchor("GuardianAnchor", GX, sandAt(GX, GD) + 1.6, GD, EX, ED)
	origin:SetAttribute("GuardianSpace", 26)
	guard:AddTag("SeaEggGuardian") -- GuardianVisual draws the King Puffer here on each client
	if SHOW_STAND_IN then
		local stand = assets.SunnyPuff:Clone()
		stand.Name = "PLACEHOLDER_GuardianScale"
		stand:ScaleTo(6)
		stand:PivotTo(guard.WorldCFrame)
		stand.Parent = nest
	end
	anchor("Approach", NX + 26, FLOOR + 9, ND - 26, EX, ED)
	anchor("EscapeHome", NX + 30, FLOOR + 9, ND - 34, 0, 0)
	anchor("EscapeOutbound", NX + 32, FLOOR + 9, ND + 26, 0, ND + 40)
	anchor("EscapeCliff", NX - 22, FLOOR + 9, ND - 38, NX - 22, 0)

	---------------------------------------------------------------- small finds
	local finds = group(root, "ShellsAndStars", "Folder")
	-- They gather beside stones and along the way in to the nest, never in an even spread.
	for i, s in {
		{ 44, 30, "Scallop", 0.9 }, { 47, 34, "Spiral", 1 }, { 41, 37, "Starfish", 0.8 }, { -43, 36, "Starfish", 1 }, { -47, 58, "Spiral", 1.1 }, { -40, 62, "Scallop", 0.8 },
		{ 48, 110, "Starfish", 0.9 }, { 52, 124, "Scallop", 1.2 }, { 49, 128, "Scallop", 0.8 }, { -30, 158, "Scallop", 1 }, { -34, 163, "Spiral", 0.9 }, { -33, 170, "Starfish", 0.9 }, { -39, 173, "Scallop", 0.75 },
		{ 52, 196, "Spiral", 1.3 }, { 48, 202, "Starfish", 0.75 }, { 50, 240, "Scallop", 1 }, { -44, 244, "Starfish", 1 }, { -39, 250, "Spiral", 0.9 }, { 36, 270, "Scallop", 0.9 },
	} do
		local source = kit:FindFirstChild(s[3]) or coral[s[3]]
		local p = source:Clone()
		p.Size = source.Size * s[4]
		p.Color = if s[3] == "Starfish" then C.star[i % 3 + 1] else C.shell[i % 3 + 1]
		p.CFrame = CFrame.new(s[1], sandAt(s[1], s[2]) + p.Size.Y * 0.4, ARCH + s[2]) * CFrame.Angles(0, i * 1.9, 0)
		small(p, 150)
		p.Parent = finds
	end

	---------------------------------------------------------------- bubble vents
	local vents = group(root, "Vents", "Folder")
	for i, s in { { 52, 140 }, { 72, 222 }, { -88, 62 }, { -100, 186 } } do
		local y = sandAt(s[1], s[2])
		for k = 1, 3 do
			local a = k * 2.1 + i
			stone(vents, kinds[k], s[1] + math.cos(a) * 1.8, s[2] + math.sin(a) * 1.8, V(3, 2.2 + k * 0.5, 3), C.rocks[5], a).CanCollide = false
		end
		local mouth = part(vents, "Vent", V(1.2, 0.2, 1.2), CFrame.new(s[1], y + 1, ARCH + s[2]), C.rocks[5], { Transparency = 1 })
		local bubbles = Instance.new("ParticleEmitter")
		bubbles.Texture = "rbxasset://textures/glow.png"
		bubbles.Color = ColorSequence.new(rgb(214, 250, 255))
		bubbles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.95) })
		bubbles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.8, 0.45), NumberSequenceKeypoint.new(1, 1) })
		bubbles.Rate = 5
		bubbles.Lifetime = NumberRange.new(4, 6)
		bubbles.Speed = NumberRange.new(4, 6)
		bubbles.SpreadAngle = Vector2.new(7, 7)
		bubbles.LightInfluence = 0
		bubbles.LightEmission = 0.6
		bubbles.Parent = mouth
	end

	---------------------------------------------------------------- fish
	-- Moved by ReefAmbience. { x, height, d, reach x, reach z, count, speed, size, colour }
	local fish = group(root, "Fish", "Folder")
	for i, s in {
		{ 66, 19, 48, 13, 9, 9, 3, 0.5, C.amber }, { -62, 22, 60, 14, 9, 9, 2.8, 0.5, rgb(120, 220, 230) }, { -9, 34, 100, 26, 9, 10, 3.4, 0.55, rgb(255, 120, 150) },
		{ 78, 26, 150, 15, 12, 9, 3, 0.55, rgb(255, 210, 80) }, { -84, 34, 206, 20, 13, 10, 2.6, 0.55, rgb(130, 150, 255) }, { 8, 60, 214, 70, 34, 14, 5, 0.9, rgb(44, 98, 140) }, { 66, 20, 244, 14, 10, 8, 3, 0.5, rgb(120, 230, 170) },
	} do
		local school = group(fish, "School" .. i)
		local centre = V(s[1], FLOOR + s[2], ARCH + s[3])
		school:SetAttribute("Centre", centre)
		school:SetAttribute("Reach", Vector2.new(s[4], s[5]))
		school:SetAttribute("Speed", s[7])
		school:AddTag("SeaEggSchool")
		for f = 1, s[6] do
			local p = kit.ReefFish:Clone()
			p.Name = "Fish"
			p.Color = s[9]
			p.Size = kit.ReefFish.Size * V(0.42, 0.72, 1) * s[8] * (0.85 + f % 3 * 0.12)
			small(p, s[8] * 440)
			p.CFrame = CFrame.new(centre + V(s[4] + f % 4 * 2, f % 3 * 1.5, f * 2))
			p.Parent = school
		end
	end

	---------------------------------------------------------------- sunlight and drifting specks
	local rays = part(root, "SunShafts", Vector3.one, CFrame.new(0, FLOOR, ARCH), C.sand, { Transparency = 1, CastShadow = false })
	for _, s in {
		{ 72, 40, 22 }, { -70, 66, 24 }, { 58, 118, 18 }, { -44, 128, 20 }, { 92, 170, 30 }, { -66, 196, 30 }, { -92, 236, 20 }, { 52, 226, 22 },
		{ -46, 300, 26, true }, { 40, 312, 24, true }, { 0, 344, 36, true },
	} do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = V(s[1] - 16, 122, s[2] + 34), V(s[1], -6, s[2])
		a.Parent, b.Parent = rays, rays
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Width0, beam.Width1 = s[3] * 0.9, s[3] * 2.1
		beam.Texture = "rbxasset://textures/shadowblurmask.png"
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 0.02
		beam.TextureSpeed = 0
		beam:SetTextureOffset(0.5)
		beam.Segments = 8
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(if s[4] then rgb(130, 230, 170) else rgb(160, 230, 236))
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.28, 0.6), NumberSequenceKeypoint.new(0.6, 0.72), NumberSequenceKeypoint.new(1, 1) })
		beam.FaceCamera = true
		beam.Parent = rays
	end
	local drift = part(root, "Drift", V(240, 40, 280), CFrame.new(0, FLOOR + 28, ARCH + 150), C.sand, { Transparency = 1, CastShadow = false })
	local specks = Instance.new("ParticleEmitter")
	specks.Texture = "rbxasset://textures/glow.png"
	specks.Color = ColorSequence.new(rgb(220, 255, 250))
	specks.Size = NumberSequence.new(0.35)
	specks.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1) })
	specks.Rate = 18
	specks.Lifetime = NumberRange.new(9, 14)
	specks.Speed = NumberRange.new(0.3, 0.9)
	specks.SpreadAngle = Vector2.new(180, 180)
	specks.LightInfluence = 0
	specks.LightEmission = 0.6
	specks.Parent = drift

	---------------------------------------------------------------- a hint of the Kelp Forest, out of reach
	local forest = group(root, "KelpForestHint")
	for _, s in {
		{ "Spire2", 74, 344, 40, 86, 38, 1, 0.5 }, { "Spire1", -80, 350, 44, 96, 40, 2, 2 }, { "Boulder3", 46, 338, 34, 24, 30, 2, 1 }, { "Boulder2", -46, 340, 32, 19, 28, 3, 0.3 },
		{ "Spire1", 122, 336, 40, 74, 40, 2, 1.7 }, { "Spire2", -128, 334, 42, 80, 40, 1, 0.9 }, { "Spire1", 24, 396, 40, 70, 34, 2, 2.2 }, { "Spire2", -30, 402, 44, 62, 36, 1, 0.1 },
	} do
		stone(forest, s[1], s[2], s[3], V(s[4], s[5], s[6]), C.deep[s[7]], s[8], 0.04).CastShadow = false
	end
	-- Rows of giant blades either side of a darker passage that keeps to the route's line.
	for i = 1, 46 do
		local side = if i % 2 == 0 then 1 else -1
		local row = math.floor((i - 1) / 2)
		local x = side * (19 + (row * 37 % 101))
		blade(forest, x, 334 + (row * 23 % 58), 3.3 + (row * 7 % 5) * 0.36, C.forest[i % 3 + 1], nil, 0.6)
	end

	local previous = workspace:FindFirstChild("SeaEggCoralReef")
	if previous then
		previous:Destroy()
	end
	root.Parent = workspace
	return root
end
