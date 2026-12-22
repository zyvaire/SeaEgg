-- Edit-mode builder, run after ReefTerrain09B: require(a clone of this module)(). Materials, a colour family for each
-- nest, landmarks, composed planting along the lane, and the base lighting. Safe to run again: colours are worked out
-- from the originals kept in the Was09B attributes, and everything new sits in SeaEggCoralReef.Polish09B.
-- Nothing added here can be bumped into, and nothing stands within 22 studs of the middle of the lane.
local ServerStorage = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")
local kit, coral = ServerStorage.SeaEggKit, ServerStorage.SeaEggCoralKit
local reef, home = workspace.SeaEggCoralReef, workspace.SeaEggSanctuary
local V, rgb, rad = Vector3.new, Color3.fromRGB, math.rad
local M = Enum.Material

------------------------------------------------------------------ colour families
-- Every coral in the kit has one of seven colours. Each place answers them with its own.
local FAMILIES = {
	pink = { "f05496", "ff7a8e", "ec546e", "d63060", "e24a68" }, salmon = { "ff927a", "ffbec4" }, purple = { "a868e2" }, lilac = { "ca94ee" },
	yellow = { "ecce68" }, teal = { "54c8bc" }, orange = { "ff8a3a", "ffb854" }, green = { "5cc454", "84d04e", "2e9e64" },
}
local familyOf = {}
for family, list in FAMILIES do
	for _, hex in list do
		familyOf[hex] = family
	end
end
local PLACES = {
	{ x = -62, z = 728, reach = 54, look = {
		pink = rgb(255, 152, 62), salmon = rgb(255, 188, 98), purple = rgb(240, 118, 44), lilac = rgb(255, 206, 122),
		yellow = rgb(255, 216, 92), teal = rgb(52, 208, 200), orange = rgb(250, 136, 36), green = rgb(150, 168, 58) } },
	{ x = 70, z = 686, reach = 50, look = {
		pink = rgb(204, 36, 54), salmon = rgb(232, 78, 42), purple = rgb(150, 26, 58), lilac = rgb(196, 62, 48),
		yellow = rgb(246, 132, 40), teal = rgb(238, 98, 34), orange = rgb(226, 88, 26), green = rgb(176, 84, 36) } },
	{ x = 80, z = 797, reach = 52, look = {
		pink = rgb(128, 92, 232), salmon = rgb(96, 146, 244), purple = rgb(104, 78, 214), lilac = rgb(152, 142, 246),
		yellow = rgb(122, 212, 236), teal = rgb(64, 208, 232), orange = rgb(82, 116, 222), green = rgb(34, 122, 142) } },
}
local OPEN = {
	pink = rgb(228, 84, 110), salmon = rgb(246, 136, 108), purple = rgb(146, 100, 190), lilac = rgb(196, 158, 214),
	yellow = rgb(224, 190, 96), teal = rgb(66, 176, 166), orange = rgb(238, 132, 60), green = rgb(66, 150, 84),
}
local SKIN = {
	Plate = M.Limestone, Tube = M.Sandstone, Pillar = M.Sandstone, Brain = M.Limestone, Tree = M.Limestone, Staghorn = M.Limestone, FanCoral = M.Fabric,
}

local function original(p: BasePart): Color3
	local was = p:GetAttribute("Was09B")
	if not was then
		was = p.Color
		p:SetAttribute("Was09B", was)
	end
	return was :: Color3
end
local function placeOf(at: Vector3)
	for _, place in PLACES do
		if math.sqrt((at.X - place.x) ^ 2 + (at.Z - place.z) ^ 2) < place.reach then
			return place.look
		end
	end
	return OPEN
end
local function repaint(p: BasePart, look)
	local hex = original(p):ToHex()
	local family = familyOf[hex]
	if family then
		p.Color = look[family]
	end
	if string.match(p.Name, "^Section%d") and look ~= OPEN then
		-- Kelp keeps its light and dark sections, moved into the nest's own green.
		local was = original(p)
		local light = (was.R + was.G + was.B) / 1.5
		p.Color = Color3.new(math.min(1, look.green.R * light), math.min(1, look.green.G * light), math.min(1, look.green.B * light))
	end
	for word, material in SKIN do
		if string.find(p.Name, word) then
			p.Material = material
		end
	end
end

return function()
	for _, root in { reef, home.ReefEdges, home.ExitArch } do
		for _, p in root:GetDescendants() do
			if not p:IsA("BasePart") or p:FindFirstAncestor("Fish") or p:FindFirstAncestor("Polish09B") then
				continue
			end
			local model = p.Parent :: Instance
			-- A coral garden is one plant bed: it keeps one family even across a border.
			local at = if model:IsA("Model") and #model:GetChildren() < 60 then model:GetBoundingBox().Position else p.Position
			if p.Name == "Limestone" or p.Name == "ArchStone" or p.Name == "NestRim" then
				local was = original(p)
				local grey = was:Lerp(rgb(112, 122, 132), 0.5)
				local king = math.sqrt((p.Position.X + 62) ^ 2 + (p.Position.Z - 728) ^ 2) < 50
				if king then
					p.Color, p.Material = was:Lerp(rgb(204, 156, 92), 0.9), M.Limestone
				elseif p.Name == "ArchStone" then
					p.Color, p.Material = was:Lerp(rgb(170, 160, 142), 0.75), M.Slate
				elseif p:FindFirstAncestor("Vents") and p.Position.X > 40 and p.Position.Z < 700 then
					p.Color, p.Material = rgb(84, 54, 62), M.Basalt
				elseif not p:FindFirstAncestor("Dressing") then
					p.Color, p.Material = grey, M.Slate
				else
					p.Color, p.Material = was:Lerp(if p.Position.Z < 740 then rgb(96, 52, 58) else rgb(110, 132, 178), 0.5), M.Slate
				end
			else
				repaint(p, placeOf(at))
			end
			if p.Name == "GuardianBed" or p.Name == "EggSand" then
				original(p)
				p.Material = M.Sand
				p.Color = if p.Position.X < 0 then rgb(238, 196, 122) elseif p.Position.Z < 740 then rgb(206, 132, 92) else rgb(112, 132, 180)
			end
		end
	end
	-- Two of the King's old fans were half inside his boulders.
	if not reef:GetAttribute("Fans09B") then
		for _, p in reef.GuardianNest:GetChildren() do
			if string.find(p.Name, "FanCoral") then
				p.CFrame += (V(-62, p.Position.Y, 728) - p.Position).Unit * 4.5
			end
		end
		reef:SetAttribute("Fans09B", true)
	end
	local ground = home.Ground.SandFloor
	original(ground)
	ground.Color = rgb(238, 190, 136)
	for _, p in home.Distance:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "FarRidge" then
			local deep = original(p)
			p.Color, p.Material = deep:Lerp(rgb(34, 92, 132), 0.68), M.Slate
			-- The reef has its own cliffs now.
			p.Transparency = if p.Position.Z > 540 then 1 else 0
		end
	end

	-- The surface takes light like everything else instead of glowing, and four far walls carry its colour down to the
	-- horizon, so there is water behind the last cliffs and not a pale edge.
	local surface = home.Water.Surface
	surface.Material, surface.Color, surface.CastShadow = M.SmoothPlastic, rgb(40, 150, 180), false
	for i = 1, 4 do
		local name = "FarWater" .. i
		local wall = home.Water:FindFirstChild(name) or Instance.new("Part")
		wall.Name, wall.Size = name, V(2000, 150, 2)
		wall.CFrame = CFrame.new(0, 110, surface.Position.Z) * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, -996)
		wall.Material, wall.Color = M.SmoothPlastic, rgb(40, 150, 180)
		wall.Anchored, wall.CastShadow = true, false
		wall.CanCollide, wall.CanTouch, wall.CanQuery = false, false, false
		wall.Parent = home.Water
	end

	-- The standing shafts of light, a little stronger now that the water behind them is darker.
	for _, beam in reef.SunShafts:GetDescendants() do
		if beam:IsA("Beam") then
			local was = beam:GetAttribute("Was09B") or beam.Transparency
			beam:SetAttribute("Was09B", was)
			local keys = {}
			for _, k in was.Keypoints do
				table.insert(keys, NumberSequenceKeypoint.new(k.Time, 1 - (1 - k.Value) * 1.9))
			end
			beam.Transparency = NumberSequence.new(keys)
		end
	end

	local before = reef:FindFirstChild("Polish09B")
	if before then
		before:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "Polish09B"
	local random = Random.new(909)
	local on = RaycastParams.new()
	on.FilterType = Enum.RaycastFilterType.Include
	on.FilterDescendantsInstances = { workspace.Terrain }
	local function groundAt(x: number, z: number): number
		local hit = workspace:Raycast(V(x, 178, z), V(0, -130, 0), on)
		return if hit then hit.Position.Y else 60
	end
	local folder: Folder
	local function open(name: string)
		folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = root
	end
	local function ready(p: BasePart, limit: number, shadow: boolean)
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p.CastShadow = shadow
		p:SetAttribute("FarAt", limit)
		p:AddTag("SeaEggNear")
		p.Parent = folder
	end
	-- A coral, with its simple far shape.
	local function plant(kind: string, x: number, z: number, scale: number, color: Color3, yaw: number, lean: number?)
		local source = kit:FindFirstChild(kind) or coral[kind]
		local far = kit:FindFirstChild(kind .. "Far") or coral:FindFirstChild(kind .. "Far")
		local at = CFrame.new(x, groundAt(x, z) - 0.25 * scale, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(lean or 0, 0, 0) * CFrame.new(0, source.Size.Y * scale * 0.46, 0)
		local limit = math.clamp(58 * scale, 46, 220)
		for _, from in { source, far or false } do
			if from then
				local p = from:Clone()
				p.Name = from.Name
				p.Size, p.Color, p.CFrame = source.Size * scale, color, at
				for word, material in SKIN do
					if string.find(kind, word) then
						p.Material = material
					end
				end
				ready(p, limit, from == source and scale > 1.8)
				if from == far then
					p:RemoveTag("SeaEggNear")
					p:AddTag("SeaEggFar")
					p.Transparency = 1
				end
			end
		end
	end
	local function rock(kind: string, x: number, z: number, size: Vector3, color: Color3, material: Enum.Material, yaw: number, lean: number?, sink: number?): BasePart
		local p = coral[kind]:Clone()
		p.Name = "Rock"
		p.Size, p.Color, p.Material = size, color, material
		p.CFrame = CFrame.new(x, groundAt(x, z), z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(lean or 0, 0, 0) * CFrame.new(0, size.Y * (0.5 - (sink or 0.22)), 0)
		ready(p, math.clamp(size.Magnitude * 14, 44, 400), size.Y > 9)
		return p
	end
	-- Pebbles gather on one side of whatever stopped them.
	local function pebbles(x: number, z: number, toward: number, count: number, colors)
		for i = 1, count do
			local a = toward + (random:NextNumber() - 0.5) * 1.5
			local r = 0.6 + (i / count) ^ 1.4 * 5.5
			local big = (1.5 - i / count) * (0.55 + random:NextNumber() * 0.5)
			rock("Boulder" .. (i % 3 + 1), x + math.cos(a) * r, z + math.sin(a) * r, V(big * 1.3, big * 0.75, big), colors[i % #colors + 1], M.Slate, random:NextNumber() * 6, 0, 0.3)
		end
	end
	local function find(kind: string, x: number, z: number, scale: number, color: Color3, yaw: number, tip: number?)
		local source = kit:FindFirstChild(kind) or coral[kind]
		local p = source:Clone()
		p.Name = kind
		p.Size, p.Color, p.Material = source.Size * scale, color, M.Limestone
		local hit = workspace:Raycast(V(x, 178, z), V(0, -130, 0), on)
		local up = if hit then hit.Normal else V(0, 1, 0)
		local at = if hit then hit.Position else V(x, 60, z)
		local side = up:Cross(V(math.cos(yaw), 0, math.sin(yaw))).Unit
		p.CFrame = CFrame.fromMatrix(at + up * p.Size.Y * 0.3, side:Cross(up), up) * CFrame.Angles(tip or 0, 0, 0)
		ready(p, 60, false)
	end
	local function glow(x: number, y: number, z: number, color: Color3, reach: number, strength: number)
		local pin = Instance.new("Part")
		pin.Name, pin.Size, pin.Transparency = "Glow", V(1, 1, 1), 1
		pin.Anchored, pin.CanCollide, pin.CanTouch, pin.CanQuery, pin.CastShadow = true, false, false, false, false
		pin.Position = V(x, y, z)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = color, reach, strength, false
		light.Parent = pin
		pin.Parent = folder
	end

	------------------------------------------------------------------ along the lane
	-- Each bed is one shape, two that lean on it, and what collected around them. { x, z, recipe, turn }
	local STONE = { rgb(150, 140, 124), rgb(176, 160, 134), rgb(116, 122, 128) }
	local GRASS = { rgb(64, 146, 86), rgb(96, 164, 78), rgb(48, 124, 96) }
	open("Lane")
	local recipes = {
		-- a half-buried slab with grass in its lee
		function(x, z, a)
			rock("Slab1", x, z, V(8.5, 3.2, 6), STONE[2], M.Limestone, a, 0.12, 0.45)
			rock("Boulder2", x + 3.4 * math.cos(a), z + 3.4 * math.sin(a), V(3.4, 2.6, 3), STONE[1], M.Slate, a + 1)
			plant("SeaGrass", x - 3.2, z + 2.2, 0.75, GRASS[1], a)
			plant("SeaGrass", x - 4.4, z + 0.4, 0.55, GRASS[2], a + 2)
			plant("Staghorn", x + 1.2, z - 3, 0.5, OPEN.salmon, a + 1)
			pebbles(x + 3, z + 2, a + 0.6, 7, STONE)
			find("Scallop", x - 1.5, z + 4.4, 0.55, rgb(246, 222, 196), a)
		end,
		-- a young fan garden
		function(x, z, a)
			rock("Boulder1", x, z, V(5.2, 3.4, 4.6), STONE[3], M.Slate, a)
			plant("FanCoral2", x + 0.6, z + 1.6, 0.95, OPEN.pink, a, -0.1)
			plant("FanCoral1", x - 2.6, z - 0.4, 0.62, OPEN.salmon, a + 0.5, 0.12)
			plant("TubeSponge", x + 3.2, z - 1.2, 0.42, OPEN.yellow, a)
			pebbles(x - 2, z - 2.4, a + 2.4, 6, STONE)
			find("Starfish", x + 3.6, z + 2.8, 0.5, rgb(236, 120, 62), a + 1)
		end,
		-- shells gathered in a hollow
		function(x, z, a)
			rock("Boulder3", x, z, V(3, 1.8, 2.6), STONE[2], M.Limestone, a)
			find("Scallop", x + 2.2, z + 0.6, 0.72, rgb(250, 226, 204), a)
			find("Scallop", x + 2.9, z + 2.3, 0.42, rgb(240, 176, 160), a + 1.4)
			find("Spiral", x + 1.2, z + 2.5, 0.8, rgb(238, 214, 178), a + 2.2)
			find("Starfish", x - 2, z + 1.2, 0.34, rgb(226, 92, 84), a + 0.4)
			pebbles(x + 0.5, z - 1.6, a - 1.2, 9, STONE)
			plant("SeaGrass", x - 2.2, z - 1.4, 0.45, GRASS[3], a)
		end,
		-- brain coral and its grass skirt
		function(x, z, a)
			plant("BrainCoral", x, z, 0.72, OPEN.teal, a)
			plant("BrainCoral", x + 3.6, z + 1.8, 0.4, OPEN.yellow, a + 1)
			plant("Staghorn", x - 3, z + 1.4, 0.7, OPEN.purple, a)
			plant("SeaGrass", x - 0.8, z - 3.6, 0.6, GRASS[2], a + 0.7)
			plant("SeaGrass", x + 2.4, z - 3, 0.45, GRASS[1], a + 2)
			pebbles(x + 3.8, z - 1, a, 5, STONE)
		end,
	}
	for _, b in {
		{ -31, 543, 1, 0.3 }, { 33, 556, 2, 2.6 }, { -27, 571, 3, 1.1 }, { 27, 584, 3, 4 }, { -47, 590, 4, 0.6 }, { 34, 612, 1, 3.4 },
		{ -36, 634, 2, 0.4 }, { -29, 652, 3, 2.8 }, { 27, 640, 4, 5.2 }, { -46, 676, 1, 1.9 }, { 26, 706, 3, 0.2 }, { 33, 728, 2, 3.7 },
		{ -27, 762, 4, 2.2 }, { 29, 756, 1, 5.5 }, { -40, 800, 2, 1 }, { 28, 803, 3, 3 }, { -28, 828, 1, 4.4 }, { 30, 832, 4, 0.9 },
	} do
		(recipes :: any)[b[3]](b[1], b[2], b[4])
	end

	------------------------------------------------------------------ King Puffer: the golden reef
	open("GoldenReef")
	local GOLD, AMBER, HONEY, TURQ = rgb(255, 188, 54), rgb(248, 134, 34), rgb(255, 218, 120), rgb(46, 214, 204)
	local WARM = { rgb(206, 160, 98), rgb(188, 140, 82), rgb(220, 182, 122) }
	plant("TreeCoral", -82, 759, 4.3, GOLD, 0.4) -- the landmark: one great golden tree behind the bed
	plant("TreeCoral", -101, 738, 2.1, AMBER, 2)
	plant("FanCoral1", -66, 771, 2.3, AMBER, 0.2)
	plant("FanCoral2", -48, 766, 1.8, HONEY, -0.3)
	plant("PillarCoral", -96, 757, 1.5, HONEY, 1)
	plant("TubeSponge", -43, 757, 1.25, AMBER, 1.2)
	plant("PlateCoral", -88, 709, 1.6, GOLD, 2)
	for i, s in { { -80, 749 }, { -88, 741 }, { -91, 731 }, { -67, 752 }, { -57, 752 } } do
		plant(if i % 2 == 0 then "Staghorn" else "BrainCoral", s[1], s[2], 0.75 + i % 3 * 0.12, if i % 2 == 0 then GOLD else TURQ, i * 1.4)
	end
	plant("FanCoral1", -42, 742, 0.9, GOLD, 0.8)
	plant("BrainCoral", -38, 731, 0.6, TURQ, 0)
	plant("Staghorn", -36, 712, 0.7, AMBER, 1)
	plant("Staghorn", -63, 706, 0.8, GOLD, 2)
	plant("TubeSponge", -66, 700, 0.7, HONEY, 1)
	rock("Boulder1", -41, 747, V(6, 4.4, 5.4), WARM[1], M.Limestone, 1)
	rock("Boulder2", -34, 740, V(3.6, 2.4, 3.2), WARM[3], M.Limestone, 2)
	rock("Boulder3", -66, 703, V(6.4, 4, 5), WARM[2], M.Limestone, 0.4)
	pebbles(-36, 737, -1, 8, WARM)
	pebbles(-60, 706, 1.2, 8, WARM)
	pebbles(-83, 722, 2.6, 7, WARM)
	for i, s in { { -34, 720 }, { -37, 726 }, { -40, 708 }, { -58, 737 } } do
		find(if i % 2 == 0 then "Starfish" else "Scallop", s[1], s[2], 0.5, if i % 2 == 0 then rgb(255, 138, 52) else rgb(255, 232, 190), i)
	end
	glow(-58, 72, 727, rgb(255, 206, 128), 34, 0.7)

	------------------------------------------------------------------ Ember Lion: the ember garden
	open("Ember")
	local RED, FLAME, CINDER = rgb(196, 26, 44), rgb(240, 92, 28), { rgb(74, 46, 58), rgb(98, 56, 62), rgb(54, 38, 52) }
	-- A crown of broken basalt around the outer edge, every blade leaning away from the bed.
	for i, s in {
		{ 88, 700, 5.5, 20 }, { 94, 692, 6.5, 27 }, { 96, 682, 5, 19 }, { 80, 710, 6, 23 }, { 71, 719, 5.5, 26 }, { 60, 718, 4.6, 17 }, { 92, 706, 4.4, 15 },
		{ 97, 671, 5.6, 22 }, { 94, 661, 4.4, 15 }, { 54, 715, 3.4, 11 }, { 85, 716, 5, 18 },
	} do
		local yaw = math.atan2(s[1] - 68, s[2] - 684)
		rock("Spire" .. (i % 2 + 1), s[1], s[2], V(s[3], s[4], s[3] * 0.8), CINDER[i % 3 + 1], M.Basalt, yaw, 0.2 + i % 3 * 0.09, 0.14)
	end
	plant("FanCoral1", 79, 705, 2.2, RED, 0.3, 0.1)
	plant("FanCoral2", 66, 711, 1.9, rgb(228, 52, 40), -0.2, 0.1)
	plant("FanCoral1", 91, 688, 1.7, rgb(170, 22, 56), 1.4)
	plant("FanCoral2", 53, 706, 1.2, RED, -0.5)
	plant("Staghorn", 84, 697, 1.4, FLAME, 1)
	plant("Staghorn", 48, 694, 0.8, FLAME, 2)
	plant("Staghorn", 45, 676, 0.7, RED, 0.5)
	plant("TubeSponge", 58, 709, 1, rgb(214, 74, 28), 1)
	for i, s in { { 44, 684 }, { 51, 659 }, { 87, 676 }, { 60, 703 }, { 74, 702 }, { 81, 663 } } do
		plant("SeaGrass", s[1], s[2], 0.75 + i % 3 * 0.12, if i % 2 == 0 then FLAME else rgb(196, 58, 32), i * 1.7)
	end
	rock("Boulder2", 43, 680, V(5, 3, 4), CINDER[2], M.Basalt, 1)
	rock("Boulder1", 48, 656, V(6, 4, 5), CINDER[1], M.Basalt, 2)
	pebbles(42, 676, 3.4, 9, CINDER)
	pebbles(52, 655, 3, 7, CINDER)
	pebbles(82, 690, 0.4, 7, CINDER)
	glow(74, 73, 703, rgb(255, 116, 52), 30, 1.5)
	glow(88, 78, 680, rgb(255, 84, 48), 24, 1.1)

	------------------------------------------------------------------ Moon Manta: the moon basin
	open("Moon")
	local ICE = { rgb(176, 222, 246), rgb(150, 190, 244), rgb(206, 232, 252) }
	local BLUE, VIOLET, CYAN = rgb(66, 108, 232), rgb(134, 92, 236), rgb(74, 220, 238)
	-- Pale crystal stands. Every stand has one tall blade; the rest lean out from it.
	local function crystals(x: number, z: number, tall: number, count: number)
		for i = 1, count do
			local a = i * 2.4
			local high = if i == 1 then tall else tall * (0.3 + random:NextNumber() * 0.34)
			local wide = 0.9 + high * 0.17
			local r = if i == 1 then 0 else 0.8 + tall * 0.13
			local p = rock("Spire" .. (i % 2 + 1), x + math.sin(a) * r, z + math.cos(a) * r, V(wide, high, wide), ICE[i % 3 + 1], M.Glacier, a, if i == 1 then 0.05 else 0.34, 0.1)
			p.Reflectance = 0.06
		end
	end
	crystals(98, 818, 30, 7) -- the landmark
	crystals(110, 800, 19, 6)
	crystals(64, 824, 15, 6)
	crystals(99, 779, 11, 5)
	crystals(56, 806, 7, 5)
	crystals(52, 777, 5, 4)
	plant("FanCoral2", 86, 821, 2.1, VIOLET, 0.1)
	plant("FanCoral1", 73, 820, 1.7, BLUE, -0.3)
	plant("TreeCoral", 105, 789, 1.7, VIOLET, 1)
	plant("PillarCoral", 104, 809, 1.2, BLUE, 2)
	plant("Staghorn", 99, 796, 0.9, CYAN, 1)
	plant("Staghorn", 58, 796, 0.75, VIOLET, 1)
	plant("BrainCoral", 60, 772, 0.7, BLUE, 1)
	plant("BrainCoral", 54, 801, 0.6, CYAN, 1)
	for i, s in { { 50, 790 }, { 63, 770 }, { 91, 774 }, { 97, 803 }, { 68, 812 }, { 47, 783 } } do
		plant("SeaGrass", s[1], s[2], 0.8 + i % 3 * 0.15, if i % 2 == 0 then rgb(52, 158, 182) else rgb(70, 112, 206), i * 1.3)
	end
	local PALE = { rgb(120, 144, 190), rgb(158, 182, 218), rgb(92, 112, 168) }
	pebbles(50, 794, 3.6, 8, PALE)
	pebbles(58, 770, 4.2, 8, PALE)
	pebbles(94, 788, 0.6, 7, PALE)
	glow(80, 72, 812, rgb(96, 214, 255), 32, 0.75)
	glow(99, 76, 792, rgb(140, 124, 255), 26, 0.8)
	glow(62, 68, 790, rgb(84, 206, 255), 20, 0.5)
	root.Parent = reef
	-- Small coral that stood on the old sand need not throw a shadow map's worth of triangles.
	for _, p in reef:GetDescendants() do
		if p:IsA("BasePart") and p.CastShadow and (p:HasTag("SeaEggNear") or p:HasTag("SeaEggFar")) and p.Size.Magnitude < 9 then
			p.CastShadow = false
		end
	end
	-- Everything thin enough to move in the current.
	for _, p in reef:GetDescendants() do
		if p:IsA("BasePart") and (string.find(p.Name, "^FanCoral") or p.Name == "SeaGrass") and not string.find(p.Name, "Far") then
			p:AddTag("SeaEggSway")
		end
	end

	------------------------------------------------------------------ light
	Lighting.Ambient, Lighting.OutdoorAmbient = rgb(70, 104, 126), rgb(92, 124, 142)
	Lighting.Brightness, Lighting.ExposureCompensation = 2.5, 0
	Lighting.ShadowSoftness = 0.55
	local air = Lighting:FindFirstChildOfClass("Atmosphere") :: Atmosphere
	air.Density, air.Offset, air.Haze, air.Glare = 0.34, 0.05, 1.8, 0
	air.Color, air.Decay = rgb(76, 180, 206), rgb(18, 88, 142)
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect") :: BloomEffect
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.3, 20, 1.7
	local tint = Lighting.SeaEggTint
	tint.TintColor, tint.Saturation, tint.Contrast = rgb(244, 253, 255), 0.12, 0.05
	return #root:GetDescendants()
end
