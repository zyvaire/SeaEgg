--!strict
-- Lays out the starter reef with the official art: Art/Heartbloom-01 and Art/Reef-02. Studio only, Edit mode.
-- Tool.install(scene) turns what the importer made of Models/ReefArt/SeaEggReefArt.glb into ServerStorage.SeaEggReefArt: one Model
-- for each FBX, its named meshes together, its origin where the artist put it and its front toward −Z. Tool.build() lays out
-- workspace.SeaEggHeartbloom. To exchange a piece, put the new one into SeaEggReefArt under the same name and build again.
local ServerStorage = game:GetService("ServerStorage")
local Shape = require(script.Parent.ReefArtShape) :: any
local Old = require(script.Parent.BuildHeartbloom) :: any -- crystals, clams and shells: the official set has none yet
local V, rgb = Vector3.new, Color3.fromRGB
local Tool = {}

-- The second Heartbloom stands at the end of the lane, framed by the arch as in Route.jpg. false leaves only the one by the plots.
Tool.RouteTree = true

local FLOOR = 60
local PLANTS = { Kelp = true, PlateCoral = true, Staghorn = true, TubeSponge = true }
local FLAT = { Fronds = true, Kelp = true, Pendants = true } -- thin things: no shadow

function Tool.install(scene: Instance): string
	local old = ServerStorage:FindFirstChild("SeaEggReefArt")
	if old then
		old:Destroy()
	end
	local art = Instance.new("Folder")
	art.Name = "SeaEggReefArt"
	local n, off = 0, 0
	for name, asset in Shape.Assets do
		local model = Instance.new("Model")
		model.Name = name
		model.WorldPivot = CFrame.identity
		for child, m in asset.Parts do
			local found = scene:FindFirstChild(name .. "__" .. child, true)
			while found and not found:IsA("MeshPart") do
				found = found:FindFirstChildWhichIsA("MeshPart", true)
			end
			assert(found, "Missing " .. name .. " " .. child)
			local p = (found :: MeshPart):Clone()
			p:ClearAllChildren()
			p.Name = child
			local c, s = m[1], m[2]
			off = math.max(off, (p.Size - V(s.X, s.Z, s.Y)).Magnitude)
			p.CFrame = CFrame.new(-c.X, c.Z, c.Y)
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
			p.Material, p.Color, p.CastShadow = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), not FLAT[child]
			p.CollisionFidelity, p.RenderFidelity = Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic
			p.Parent = model
			n += 1
		end
		model.Parent = art
	end
	art.Parent = ServerStorage
	return `{n} meshes, largest size difference {off}`
end

local root: Instance, group: Instance
local rng = Random.new(91)
local function folder(name: string)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = root
	group = f
	Old.into(root, f)
end
-- turn in degrees: 0 looks home (−Z), 90 toward −X, −90 toward +X, 180 away from home.
local function facing(x: number, y: number, z: number, turn: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(turn), 0)
end
local function box(at: CFrame, size: Vector3)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = "Solid", size, at
	p.Anchored, p.CanTouch, p.CanQuery, p.CastShadow, p.Transparency = true, false, true, false, 1
	p.Parent = group
end
-- Sets one asset down whole. solid: divers and guardians cannot swim through its rock.
local function make(name: string, at: CFrame, size: number, solid: boolean?): Model
	local template = ServerStorage.SeaEggReefArt:FindFirstChild(name)
	assert(template, "No art named " .. name)
	local model = (template :: Model):Clone()
	model.WorldPivot = at
	for _, p in model:GetChildren() do
		if not p:IsA("MeshPart") then
			continue
		end
		local rest = p.CFrame
		p.Size *= size
		p.CFrame = at * CFrame.new(rest.Position * size)
		local big = math.max(p.Size.X, p.Size.Y, p.Size.Z)
		if PLANTS[name] or name:find("^Rock") or p.Name == "Fronds" or p.Name == "Pendants" then
			-- Too small to see from far away: no longer drawn past this many studs.
			p:SetAttribute("FarAt", math.floor(math.clamp(big * 30, 120, 460)))
			p:AddTag("SeaEggNear")
			if big < 7 then
				p.CastShadow = false
			end
		elseif p.Name == "Garden" then
			p:SetAttribute("FarAt", 420)
			p:AddTag("SeaEggNear")
		elseif p.Name == "Lava" then
			local glow = Instance.new("PointLight")
			glow.Color, glow.Range, glow.Brightness = rgb(255, 128, 40), math.clamp(big * 1.2, 9, 26), 0.6
			glow.Parent = p
		end
		if name == "Kelp" or name:find("^Vine") then
			-- Moves about the point where it is attached.
			p.PivotOffset = p.CFrame:ToObjectSpace(at)
			p:SetAttribute("Rooted", true)
			p:AddTag("SeaEggSway")
		end
	end
	if name:find("^Cliff") and not solid then
		-- Nobody comes near these: no shadow, and the simpler mesh for the outermost row.
		local rock = model:FindFirstChild("Reef") :: MeshPart
		rock.CastShadow = false
		if size > 12.5 then
			rock.RenderFidelity = Enum.RenderFidelity.Performance
		end
	end
	if solid then
		for _, b in Shape.Solids[name] or {} do
			box(at * CFrame.new(-b[1] * size, b[3] * size, b[2] * size), V(b[4], b[6], b[5]) * size)
		end
	end
	model:SetAttribute("Size", size)
	model.Parent = group
	return model
end
Tool.Kept = {} :: { any } -- rings that stay open: { x, z, radius }
local function open(x: number, z: number, room: number): boolean
	for _, ring in Tool.Kept do
		if (Vector2.new(x, z) - Vector2.new(ring[1], ring[2])).Magnitude < ring[3] + room then
			return false
		end
	end
	return true
end
-- On the sand, its roots a little below it.
local function plant(name: string, x: number, z: number, size: number, turn: number?)
	if open(x, z, size * 0.7) then
		make(name, facing(x, Old.floorAt(x, z) - 0.05 * size, z, turn or rng:NextNumber(0, 360)), size)
	end
end
local function between(a: number, b: number): number
	return rng:NextNumber(a, b)
end
local CLIFFS = { "Cliff1", "Cliff6", "Cliff3", "Cliff4", "Cliff7", "Cliff2", "Cliff5", "Cliff8" }
local step = 0
-- A row of cliffs from one point to another, `gap` studs apart, all turned the same way give or take a little.
local function row(x0: number, z0: number, x1: number, z1: number, gap: number, small: number, large: number, turn: number, solid: boolean?, sink: number?)
	local a, b = V(x0, 0, z0), V(x1, 0, z1)
	local n = math.max(1, math.round((b - a).Magnitude / gap))
	for i = 0, n do
		step += 1
		local p = a:Lerp(b, i / n) + V(between(-2.5, 2.5), 0, between(-2.5, 2.5))
		make(CLIFFS[step % 8 + 1], facing(p.X, FLOOR - 1.5 - (sink or 0), p.Z, turn + between(-16, 16)), between(small, large), solid)
	end
end
local function sands(list: { { number } }, solid: boolean?)
	for i, s in list do
		make("Sand" .. (i % 6 + 1), facing(s[1], FLOOR - 1.2, s[2], s[4]), s[3], solid)
	end
end
-- Corals that grow together: one large, a rock it leans on, smaller ones round the edge.
local BEDS: { [string]: { { any } } } = {
	plate = { { "PlateCoral", 0, 0, 7.5 }, { "Rock01", 7, 4, 5.5 }, { "Staghorn", -8, 3, 5 }, { "Kelp", 9, -4, 6.5 }, { "Kelp", -6, -5, 5 }, { "TubeSponge", 4, 8, 3.6 }, { "Rock05", -4, 8, 3 }, { "PlateCoral", 10, 9, 3.4 } },
	stag = { { "Staghorn", 0, 0, 8 }, { "Rock03", -6, 3, 5.5 }, { "Rock06", -2, 6, 4 }, { "Kelp", -10, -2, 8 }, { "PlateCoral", 6, 5, 4.5 }, { "TubeSponge", 9, -1, 4 }, { "Kelp", 5, -6, 5.5 } },
	tube = { { "TubeSponge", 0, 0, 9 }, { "Rock04", 7, 4, 4.5 }, { "Staghorn", 9, -3, 5.5 }, { "PlateCoral", -7, 4, 4.4 }, { "Kelp", -8, -4, 7 }, { "TubeSponge", 3, 7, 4 }, { "Rock10", -3, 8, 3 } },
	low = { { "Rock02", 0, 0, 4 }, { "Rock07", 3, 2, 3 }, { "TubeSponge", -4, 1, 3 }, { "Staghorn", 3, -3, 3.4 }, { "PlateCoral", -2, 5, 2.8 }, { "Kelp", 6, 0, 3.6 } },
	kelp = { { "Kelp", 0, 0, 10 }, { "Kelp", 5, 3, 7.5 }, { "Kelp", -5, 2, 8.5 }, { "Kelp", 1, -5, 6 }, { "Rock08", 4, -3, 5 }, { "Rock11", -4, 6, 4 }, { "Staghorn", 8, 5, 3.6 } },
}
local function bed(kind: string, x: number, z: number, turn: number, k: number?)
	local s, a = k or 1, math.rad(turn)
	for _, item in BEDS[kind] do
		local ox, oz = item[2] * s, item[3] * s
		plant(item[1], x + ox * math.cos(a) + oz * math.sin(a), z - ox * math.sin(a) + oz * math.cos(a), item[4] * s * between(0.85, 1.15))
	end
end
Tool.make, Tool.bed, Tool.plant, Tool.facing, Tool.row = make, bed, plant, facing, row

local function heartbloom(at: CFrame, size: number)
	local tree = make("Heartbloom", at, size, true)
	local heart = tree:FindFirstChild("Heart") :: BasePart
	-- In front of the heart, so that its face is lit and not its back.
	local spot = Instance.new("Attachment")
	spot.Parent = heart
	spot.WorldPosition = (at * CFrame.new(-0.69 * size, 6.1 * size, -2.6 * size)).Position
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = rgb(255, 196, 96), 2.6 * size, 1.6, false
	light.Parent = spot
	;(tree:FindFirstChild("Canopy") :: BasePart):AddTag("SeaEggCrown")
	box(at * CFrame.new(0, 4.4 * size, 0.2 * size), V(2.6, 3.6, 2) * size) -- the trunk
end

-------------------------------------------------------------------- the world
-- Behind the walls nobody can pass, all round the sanctuary.
function Tool.home()
	folder("HomeCliffs")
	for _, s in { -1, 1 } do
		row(s * 237, -30, s * 237, 535, 42, 8.6, 10, s * 90)
		row(s * 284, -50, s * 284, 560, 68, 14, 16.5, s * 90, false, 4)
		local list = {}
		for i = 0, 11 do
			table.insert(list, { s * between(211, 215), i * 47 - 8 + between(-8, 8), between(4.2, 5.4), s * 90 + between(-25, 25) })
		end
		sands(list)
	end
	row(-200, -56, 200, -56, 42, 8, 9.4, 180)
	row(-240, -104, 240, -104, 68, 14, 15.5, 180, false, 4)
	sands({ { -150, -36, 4.8, 170 }, { -84, -35, 5.2, 190 }, { 92, -35, 5, 175 }, { 160, -37, 4.6, 190 } })
	task.wait()
	-- Either side of the gate, turned toward home.
	folder("GateCliffs")
	for _, s in { -1, 1 } do
		local tree = s < 0 -- the Heartbloom stands behind this side
		for _, c in { { 68, 556, 8 }, { 104, 552, 8.6 }, { 140, 554, 8.4 }, { 178, 553, 9.2 }, { 212, 556, 9 } } do
			if not (tree and c[1] > 90 and c[1] < 170) then
				step += 1
				make(CLIFFS[step % 8 + 1], facing(s * c[1], FLOOR - 1.5, c[2], between(-14, 14)), c[3], true)
			end
		end
	end
	sands({ { 50, 540, 4.4, 10 }, { -50, 541, 4.6, -12 }, { 86, 537, 4.8, 0 }, { 122, 536, 4.6, 8 }, { -88, 538, 5, 6 }, { -124, 536, 5.4, -8 }, { -160, 538, 5, 4 }, { 160, 536, 4.6, -10 } }, true)
end

function Tool.heartblooms()
	folder("Heartbloom")
	-- On the ledge beyond the fences, its heart toward the plots. 80 studs tall.
	heartbloom(facing(-126, 62, 584, -14), 9.6)
	if Tool.RouteTree then
		-- Closes the view along the lane, clear of all three nests and behind anyone who swims home. 64 studs tall.
		heartbloom(facing(-3, FLOOR - 0.6, 776, 0), 7.75)
	end
end

function Tool.route()
	folder("Route")
	-- Two of the hero arch, back to back: its gardens are all on one side, and this one is seen going out and coming home.
	local k = 7.2
	make("Arch1", facing(0, FLOOR - 0.6, 624, 0), k, true)
	make("Arch1", facing(0, FLOOR - 0.6, 624, 180), k * 0.985, false)
	-- The rock that leads up to it, as in route.py: sand shelves in front of blue cliffs, corals at their feet.
	for _, s in { -1, 1 } do
		for i, z in { 574, 610, if s > 0 then 632 else 646 } do -- the Ember Lion's nest needs its way out
			if not (s < 0 and i == 1) then
				step += 1
				make(CLIFFS[(i + (s + 1) * 2) % 8 + 1], facing(s * between(65, 69), FLOOR - 1.5, z, s * 90 + between(-18, 18)), between(8.6, 10), true)
			end
		end
		for i, z in { 566, 588, 642, 662 } do
			if not (s > 0 and i == 4) then
				make("Sand" .. ((i + (s + 1) * 2) % 6 + 1), facing(s * between(43, 47), FLOOR - 1.2, z, s * 90 + between(-30, 30)), between(5, 6), true)
			end
		end
		for i = 0, 6 do
			for _, n in { "Staghorn", "Kelp", "PlateCoral", "TubeSponge", "Rock02", "Rock05" } do
				plant(n, s * between(26, 36), 556 + i * 15 + between(0, 14), between(3, 6.6))
			end
		end
		for _ = 1, 14 do
			plant(string.format("Rock%02d", rng:NextInteger(1, 12)), s * between(19, 29), 624 + between(-46, 46), between(0.7, 2.8))
		end
	end
	-- What frames the picture close to the eye.
	for _, p in { { "PlateCoral", 27, 580, 9.6 }, { "Kelp", 35, 585, 11.6 }, { "TubeSponge", -28, 584, 9 }, { "Staghorn", -25, 579, 7 }, { "Rock01", 21, 578, 4.6 }, { "Rock04", -22, 577, 5.4 } } do
		plant(p[1], p[2], p[3], p[4], between(-25, 25))
	end
	task.wait()
	-- Tall rock at the edge of the picture, on the side of the lane where the Heartbloom does not stand behind it.
	make("Cliff6", facing(62, FLOOR - 1.5, 576, 80), 11.5, true)
	make("Cliff2", facing(-64, FLOOR - 1.5, 588, -80), 9.6, true)
	-- Higher rock behind both sides.
	row(108, 592, 108, 640, 46, 10.5, 12, 90, true)
	row(146, 580, 146, 640, 50, 12, 13.5, 90, true)
	make("Cliff3", facing(-92, FLOOR - 1.5, 646, -90), 9.4, true)
	make("Cliff4", facing(-134, FLOOR - 1.5, 640, -70), 11, true)
end

function Tool.reef()
	folder("ReefCliffs")
	-- −X: King Puffer. +X: Ember Lion, then Moon Manta.
	row(-148, 680, -148, 836, 36, 9, 10.5, -90, true)
	row(-198, 580, -198, 850, 54, 13, 15.5, -90, false, 3)
	row(150, 776, 146, 838, 36, 9, 10, 90, true)
	row(200, 580, 200, 850, 54, 13, 15.5, 90, false, 3)
	row(-165, 874, 165, 874, 37, 9, 11, 0, true)
	row(-230, 918, 230, 918, 56, 14, 17, 0, false, 3)
	sands({ { -117, 690, 5.6, -80 }, { -119, 716, 6.4, -100 }, { -116, 752, 6, -85 }, { -112, 792, 6.2, -70 }, { -92, 838, 6, -30 }, { -52, 848, 5.4, 10 }, { 50, 850, 5.4, -10 }, { 94, 850, 6, 20 } }, true)
	-- Golden shelves behind King Puffer.
	sands({ { -57, 759, 5.2, 8 }, { -75, 760, 6.6, -18 }, { -92, 746, 7.2, -62 }, { -96, 724, 6.4, -92 } }, true)
	-- The arch over the way round behind King Puffer.
	make("Arch3", facing(-102, FLOOR - 0.8, 664, -24), 5, true)
	folder("FireRocks")
	for i, e in {
		-- close round the nest, 11 to 15 studs wide
		{ 101, 672, 2.6, 74 }, { 104, 690, 3, 92 }, { 100, 709, 2.7, 118 }, { 86, 724, 2.9, 150 }, { 66, 729, 2.6, 178 }, { 46, 725, 2.4, 205 }, { 88, 657, 2.3, 40 }, { 75, 715, 2.9, 160 }, { 47, 703, 1.9, 230 }, { 90, 697, 2.2, 100 },
		-- the black wall behind it
		{ 127, 676, 8, 84 }, { 128, 712, 8.6, 98 }, { 118, 746, 7.4, 128 }, { 78, 748, 6, 186 },
	} do
		make("Ember" .. ((i * 2) % 5 + 1), facing(e[1], FLOOR - 0.6, e[2], e[4]), e[3], true)
	end
	task.wait()
	folder("HangingReef")
	for i, h in { { 58, 132, 696, 4.7 }, { -58, 129, 730, 4.2 }, { 104, 130, 640, 4.4 }, { -96, 134, 806, 4.6 }, { 40, 134, 836, 4.2 }, { -60, 128, 652, 3.8 }, { 122, 133, 768, 4.4 } } do
		local at = facing(h[1], h[2], h[3], i * 50)
		make("Island" .. (i % 3 + 1), at, h[4])
		box(at * CFrame.new(0, -0.55 * h[4], 0), V(4.4, 1.2, 2.2) * h[4])
	end
	-- Vines under the arches and the islands.
	for i, v in { { 15, 95, 617, 2.2 }, { -14, 95, 631, 2.4 }, { 15, 94, 632, 2 }, { -103, 94, 662, 2.2 }, { -99, 95, 666, 2.4 } } do
		make("Vine" .. (i % 5 + 1), facing(v[1], v[2], v[3], i * 70), v[4])
	end
end

function Tool.gardens()
	folder("Gardens")
	for _, g in {
		{ "low", 24, 674, 20 }, { "low", -26, 690, 0 }, { "stag", 26, 716, -30, 0.8 }, { "plate", 32, 742, -70, 0.9 }, { "tube", -40, 772, 60, 0.9 },
		{ "kelp", -74, 784, 70, 1.1 }, { "plate", -86, 806, 60, 1.1 }, { "stag", -56, 818, 40 }, { "stag", 122, 768, -90 }, { "tube", 120, 800, -90, 1.1 },
		{ "plate", -102, 700, 80 }, { "tube", -103, 742, 100 }, { "stag", -90, 676, 60, 0.9 }, { "tube", -36, 668, 80, 0.8 }, { "stag", -34, 740, 90, 0.8 },
		{ "kelp", 62, 842, 180, 1.2 }, { "kelp", -84, 842, 160, 1.2 }, { "low", 36, 800, 90 }, { "plate", 34, 820, 90, 0.9 }, { "stag", -30, 838, 0 },
		{ "stag", 36, 658, 20, 0.9 }, { "stag", 78, 654, 0, 0.9 }, { "plate", 112, 700, -80, 0.8 }, { "stag", 98, 736, 160, 0.9 }, { "plate", 30, 690, 80, 0.7 },
		{ "low", -44, 800, 0, 1.1 }, { "kelp", 112, 838, 200, 1.1 }, { "low", -30, 716, 60 },
	} do
		bed(g[1], g[2], g[3], g[4], g[5])
	end
	-- No official crystals, clams or shells yet: these stay from the first kit.
	folder("Placeholders")
	for _, c in { { "CrystalsA", 32, 812, -30, 1.1 }, { "CrystalsA", 118, 806, -90, 1.3 }, { "CrystalsB", 110, 790, -60, 1.2 }, { "CrystalsA", 60, 836, 180, 1.1 }, { "CrystalsB", 92, 838, 170, 1.4 }, { "CrystalsB", 40, 786, 0, 1 } } do
		if open(c[2], c[3], 3) then
			local p = Old.put(c[1], c[2], c[3], c[4], c[5], "Blue", -0.15)
			if p then
				p:AddTag("SeaEggCrystal")
			end
		end
	end
	for _, c in { { -22, 566, 60, 1 }, { 22, 600, -70, 0.9 }, { -28, 676, 100, 1.1 }, { 36, 764, -60, 1 }, { -38, 786, 40, 0.9 }, { 22, 650, -110, 0.9 } } do
		Old.clam(c[1], c[2], c[3], c[4])
	end
	local NAMES = { "Starfish", "ScallopA", "ScallopB", "ConchA", "ConchB", "Pebbles", "Pearls", "ScallopC", "Pebbles" }
	for i = 1, 70 do
		local x, z = between(-88, 92), between(536, 836)
		if open(x, z, 2) and (z > 670 or math.abs(x) < 30) then
			Old.put(NAMES[i % #NAMES + 1], x, z, between(0, 360), between(0.9, 1.5), nil, -0.05)
		end
	end
end

-- Round the plots, never inside one: BaseLayout says where animals may be put, and all of that stays bare.
function Tool.plots()
	folder("HomeGardens")
	for _, z in { 28, 149, 267, 385, 503 } do
		for _, s in { -1, 1 } do
			bed("low", s * 200, z, -90 * s, 0.75)
			if z == 28 or z == 503 then
				bed("low", s * 188, z, 90 * s, 0.75)
			end
		end
	end
	for _, s in { -1, 1 } do
		bed("plate", s * 172, 8, 0, 0.8)
		bed("tube", s * 122, 3, 0, 0.75)
		bed("stag", s * 70, -2, 0, 0.8)
		bed("plate", s * 58, 518, 180, 0.6)
		bed("tube", s * 104, 517, 180, 0.6)
		bed("kelp", s * 150, 516, 180, 0.8)
	end
	bed("low", 0, -16, 0, 1.1)
end

function Tool.build(keep: { any }?): string
	assert(not game:GetService("RunService"):IsRunning(), "Edit mode only")
	rng, step = Random.new(91), 0
	Tool.Kept = keep or Tool.Kept
	local old = workspace:FindFirstChild("SeaEggHeartbloom")
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "SeaEggHeartbloom" -- EggService looks for the rock under this name
	model.Parent = workspace
	root = model
	for _, part in { "home", "heartblooms", "route", "reef", "gardens", "plots" } do
		Tool[part]()
		task.wait()
	end
	local n, solids = 0, 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
			solids += if d.Name == "Solid" then 1 else 0
		end
	end
	return `{n} parts, {solids} of them plain boxes`
end
return Tool
