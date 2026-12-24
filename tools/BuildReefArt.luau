--!strict
-- Lays out the starter reef with the official art: Art/Heartbloom-01, Art/Reef-02 and Art/Habitats-03. Studio only, Edit mode.
-- Tool.install(scene) turns what the importer made of Models/ReefArt/SeaEggReefArt.glb into ServerStorage.SeaEggReefArt: one Model
-- for each FBX, its named meshes together, its origin where the artist put it and its front toward −Z. Tool.build() lays out
-- workspace.SeaEggHeartbloom. To exchange a piece, put the new one into SeaEggReefArt under the same name and build again.
local ServerStorage = game:GetService("ServerStorage")
local Shape = require(script.Parent.ReefArtShape) :: any
local Old = require(script.Parent.BuildHeartbloom) :: any -- finds the floor, and small shells
local Habitats = require(script.Parent.BuildHabitats) :: any
local HabitatShape = require(script.Parent.HabitatShape) :: any
local V, rgb = Vector3.new, Color3.fromRGB
local Tool = {}

-- The second Heartbloom stands at the end of the lane, framed by the arch as in Route.jpg. false leaves only the one at home.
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
-- The rock in three colours: Art/Cliffs-04. Only the picture is exchanged; coral and trees on the rock look the same in all three.
-- Tool.Cliffs = false builds the blue rock of version 241 again, Tool.Stone = false keeps it only on everything but the bluffs.
Tool.Cliffs, Tool.Stone = true, true
local ROCK: { [string]: { any } } = {
	S = { "Slate", "rbxassetid://95167332517069" },
	T = { "Terracotta", "rbxassetid://84480342509124" },
	P = { "Purple", "rbxassetid://125522873827764" },
}
local loaded: { [string]: boolean } = {}
local function tint(rock: MeshPart, letter: string, wanted: boolean)
	local kind = ROCK[letter]
	rock:SetAttribute("FirstTexture", rock.TextureID) -- the way back
	if wanted and loaded[kind[2]] then
		rock.TextureID = kind[2]
		rock:SetAttribute("Rock", kind[1])
	end
end
-- Everything smaller than a bluff: slate, with a few warm stones by the way out and by King Puffer, and shaded purple in the deep end
-- and under the hanging reef. Picked by place, so every build is the same and no two rows repeat. The older cliffs never take
-- terracotta: a blue band in their mesh (square 44) has the same blue in all three pictures, and it clashes with red rock.
local function stone(name: string, at: Vector3): string
	local pick = math.floor(math.abs(at.X) * 3.7 + at.Z * 1.9) % 12
	if name:find("^Cliff") then
		return if at.Z > 800 and pick % 3 == 0 then "P" else "S"
	elseif name:find("^Island") then
		return if pick < 5 then "S" elseif at.Z > 760 or at.X > 90 then "P" elseif pick < 9 then "T" else "S"
	elseif name:find("^Rock") then
		return if at.Z > 770 then (if pick < 6 then "P" else "S") elseif pick < 4 then "T" else "S"
	end
	return "S"
end
local STONE = { Reef = true, Blue = true, Stone = true, Coral = true, GardenFar = true }
local function dress(name: string, model: Instance)
	if name:find("^Cliff") or name:find("^Island") or name:find("^Rock%d") or name:find("^Arch") or name:find("^Bed%d") then
		for _, p in model:GetChildren() do
			if p:IsA("MeshPart") and (STONE[p.Name] or name == "ArchLite") and p.Name ~= "Fronds" then
				tint(p, stone(name, p.Position), Tool.Cliffs and Tool.Stone)
			end
		end
	end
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
			if big < 4.5 then
				p.CastShadow = false
			end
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
	dress(name, model)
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
		-- The pale shelves suit King Puffer's gold. Further on they looked like snow, so small cliffs stand there.
		local deep = s[2] > 780
		make(if deep then "Cliff" .. (i * 3 % 8 + 1) else "Sand" .. (i % 6 + 1), facing(s[1], FLOOR - 1.2, s[2], s[4]), if deep then s[3] * 0.88 else s[3], solid)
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

local function heartbloom(at: CFrame, size: number, solid: boolean)
	local tree = make("Heartbloom", at, size, solid)
	local heart = tree:FindFirstChild("Heart") :: BasePart
	-- In front of the heart, so that its face is lit and not its back.
	local spot = Instance.new("Attachment")
	spot.Parent = heart
	spot.WorldPosition = (at * CFrame.new(-0.69 * size, 6 * size, -1.37 * size - 16)).Position
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = rgb(255, 196, 96), math.min(3.4 * size, 58), if size > 12 then 7 else 3, false
	light:AddTag("SeaEggHeartLight") -- ReefLife lets it breathe
	light.Parent = spot
	;(tree:FindFirstChild("Canopy") :: BasePart):AddTag("SeaEggCrown")
	if solid then
		box(at * CFrame.new(0, 4.4 * size, 0.2 * size), V(2.6, 3.6, 2) * size) -- the trunk
	end
end

-- One of the habitat pieces. turn as in facing(). far: no longer drawn past this many studs.
local function piece(name: string, x: number, y: number, z: number, size: number, turn: number, far: number?): Model
	local model = Habitats.put(name, facing(x, y, z, turn), size, group, far)
	dress(name, model)
	return model
end
-- On the sand and out of the nests.
local function lay(name: string, x: number, z: number, size: number, turn: number, far: number?): Model?
	if open(x, z, size * 0.9) then
		return piece(name, x, Old.floorAt(x, z) - 0.06 * size, z, size, turn, far)
	end
	return nil
end
-- One letter for each bluff, in the order they are built, so that every build gives the same rock. No two next to each other in
-- a row are alike. In all 26 slate, 17 terracotta, 15 purple.
local tones, tone = "", 0
local function rocks(letters: string)
	assert(tone == #tones, `{#tones - tone} rock colours too many`)
	tones, tone = letters, 0
end
local function paint(rock: MeshPart)
	tone += 1
	assert(ROCK[tones:sub(tone, tone)], "No rock colour for this bluff")
	tint(rock, tones:sub(tone, tone), Tool.Cliffs)
end
-- A bluff from far away: twelve plain columns with cut front corners where the boxes that already follow its rock stand, in the colours of
-- its palette, joined into one shape and used for every bluff of that kind. A fraction of the triangles, and through that much
-- water it looks the same.
local SHADES: { [string]: { Color3 } } = {
	S = { rgb(41, 45, 75), rgb(80, 80, 109), rgb(236, 181, 115) },
	T = { rgb(53, 45, 72), rgb(110, 74, 95), rgb(239, 169, 97) },
	P = { rgb(50, 38, 77), rgb(97, 70, 126), rgb(238, 191, 136) },
}
local BANDS = { 0, 0.4, 0.945, 1 } -- where one colour gives way to the next, as a share of the height of each step
local MOULD = 8
local shapes: { [string]: PartOperation } = {}
local function farShape(n: number, letter: string): PartOperation
	local key = n .. letter
	if not shapes[key] then
		local boxes: { PartOperation } = {}
		local square = Instance.new("Part")
		square.Size, square.Material, square.Anchored, square.Parent = V(8, 8, 8), Enum.Material.SmoothPlastic, true, root
		local turned = square:Clone()
		-- The front of the model is −Z. Large enough to leave the two corners at the back alone.
		turned.Size, turned.CFrame, turned.Parent = V(12, 8, 12), CFrame.new(0, 0, 2.2) * CFrame.Angles(0, math.pi / 4, 0), root
		local column = square:IntersectAsync({ turned }) :: PartOperation
		square:Destroy()
		turned:Destroy()
		for _, b in HabitatShape.Solids["Bluff" .. n] do
			for i, colour in SHADES[letter] do
				local low, high = BANDS[i] * b[6], BANDS[i + 1] * b[6]
				local p = column:Clone()
				local lip = if i == 3 then 0.14 else 0
				-- The front row is as deep as it is wide, half of it inside the row behind.
				local back = if b[5] < 1.5 then 0.4 else 0
				p.Size = V(b[4] + lip, high - low, b[5] + back * 2 + lip) * MOULD
				p.CFrame = CFrame.new(V(-b[1], (low + high) / 2, b[2] + back) * MOULD)
				p.UsePartColor, p.Color, p.Anchored = true, colour, true
				p.Parent = root
				table.insert(boxes, p)
			end
		end
		column:Destroy()
		local first = table.remove(boxes, 1) :: PartOperation
		local whole = first:UnionAsync(boxes, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Performance) :: PartOperation
		first:Destroy()
		for _, p in boxes do
			p:Destroy()
		end
		whole.UsePartColor, whole.Name = false, "RockFar"
		whole.Anchored, whole.CanCollide, whole.CanTouch, whole.CanQuery, whole.CastShadow = true, false, false, false, false
		shapes[key] = whole
	end
	return shapes[key]:Clone()
end
local TREES = { 0.82, 1.05, 0.68, 0.94, 0.75 } -- small trees next to each other are never the same height
-- A bluff with small pink trees on its flat tops. trees: how many of the three places are used.
local function bluff(n: number, x: number, z: number, size: number, turn: number, trees: number, solid: boolean?, y: number?)
	local name = "Bluff" .. n
	local model = piece(name, x, y or FLOOR - 0.4 * size, z, size, turn)
	local at = model.WorldPivot
	for i = 1, trees do
		step += 1
		local p = HabitatShape.Perches[name][i]
		Habitats.put("Blossom", at * CFrame.new(-p[1] * size, p[3] * size - 0.3, p[2] * size) * CFrame.Angles(0, step * 2.1, 0), size * TREES[step % 5 + 1], group)
	end
	local rock = model:FindFirstChild("Rock") :: MeshPart
	paint(rock)
	local far = farShape(n, tones:sub(tone, tone))
	local rest = far.CFrame
	far.Size *= size / MOULD
	far.CFrame = at * CFrame.new(rest.Position * size / MOULD) * rest.Rotation
	far.Transparency = 1 -- ReefDetail shows it when the rock itself is left out
	far:SetAttribute("Spot", rock.Position)
	far:AddTag("SeaEggFar")
	far.Parent = model
	if solid then
		for _, b in HabitatShape.Solids[name] do
			box(at * CFrame.new(-b[1] * size, b[3] * size, b[2] * size), V(b[4], b[6], b[5]) * size)
		end
	else
		rock.CastShadow = false -- nobody comes near
	end
end

-------------------------------------------------------------------- the world
-- Behind the walls nobody can pass, all round home: a lower step in front, a tall one behind it. The water stays open only
-- behind the Heartbloom, so that its heart and both branches stand clear.
function Tool.home()
	folder("HomeCliffs")
	rocks("STSPTSPSPS")
	for i, c in { { 2, 236, 22, 8.4 }, { 1, 238, 118, 7.8 }, { 3, 236, 214, 8.8 }, { 2, 238, 312, 7.7 }, { 1, 235, 408, 8.7 }, { 3, 238, 504, 8.1 } } do
		bluff(c[1], c[2], c[3], c[4], 90 + (i % 3 - 1) * 5, 1 + i % 2)
	end
	for i, c in { { 1, 292, 62, 13 }, { 3, 296, 214, 12.4 }, { 2, 292, 366, 13.4 }, { 1, 296, 520, 12.6 } } do
		bluff(c[1], c[2], c[3], c[4], 90 + (i % 2) * 6, 2)
	end
	task.wait()
	rocks("TPSTPPST")
	for i, c in { { 3, -236, 24, 8.6 }, { 2, -238, 116, 7.6 }, { 1, -240, 392, 7.2 }, { 2, -236, 470, 8.4 }, { 1, -237, 548, 8 } } do
		bluff(c[1], c[2], c[3], c[4], -90 + (i % 3 - 1) * 5, 1 + i % 2)
	end
	for i, c in { { 2, -294, 56, 13.2 }, { 3, -300, 420, 12.8 }, { 1, -294, 556, 12.6 } } do
		bluff(c[1], c[2], c[3], c[4], -90 - (i % 2) * 6, 2)
	end
	task.wait()
	rocks("STSTSPS")
	for i, c in { { 1, -150, -62, 8.2 }, { 3, -52, -64, 7.6 }, { 2, 48, -62, 8.4 }, { 1, 148, -64, 7.8 } } do
		bluff(c[1], c[2], c[3], c[4], 180 + (i % 3 - 1) * 5, 1 + i % 2)
	end
	for _, c in { { 2, -158, -122, 13 }, { 3, 4, -126, 12.4 }, { 1, 166, -122, 13.2 } } do
		bluff(c[1], c[2], c[3], c[4], 180, 2)
	end
	task.wait()
	-- A low step in front of the walls of rock, so that the ground climbs from the fences up to the skyline.
	rocks("TPTSTSTS")
	for i, c in { { 3, 223, 62, 4.4 }, { 2, 224, 168, 4 }, { 1, 222, 262, 4.6 }, { 3, 224, 360, 3.9 }, { 2, 222, 456, 4.5 }, { 1, -224, 70, 4.2 }, { 3, -223, 432, 4.4 }, { 2, -222, 508, 4 } } do
		bluff(c[1], c[2], c[3], c[4], (if c[2] > 0 then 90 else -90) + (i % 3 - 1) * 9, 1)
	end
	-- Giants far out. The water turns them into blue shapes, and the reef goes on behind everything else.
	folder("FarReef")
	rocks("SPSPSPS")
	for i, c in { { 1, 560, 120, 33 }, { 3, 548, 640, 35 }, { 2, -560, 640, 35 }, { 3, -540, -60, 32 }, { 1, 40, -440, 34 }, { 1, -250, 1190, 34 }, { 3, 210, 1200, 35 } } do
		bluff(c[1], c[2], c[3], c[4], math.deg(math.atan2(c[2], c[3] - 408)) - 180 + (i % 3 - 1) * 8, if i % 2 == 0 then 2 else 1)
	end
	task.wait()
	-- The way out. Low steps toward home on both sides of the shell gate, taller ones behind that look toward the reef.
	folder("GateCliffs")
	rocks("TPTSSTPT")
	for _, s in { -1, 1 } do
		bluff(if s < 0 then 3 else 2, s * 106, 564, 8, s * -4, 2, true)
		bluff(1, s * 190, 566, 8.6, s * 6, 2)
		bluff(if s < 0 then 2 else 3, s * 242, 616, 13, s * 8, 2)
		bluff(if s < 0 then 1 else 3, s * 116, 600, 9.6, 180 + s * 5, 3, true)
	end
end

function Tool.heartblooms()
	folder("Heartbloom")
	-- On its own ledge past the walls, beside the middle plots, where every home sees it. 161 studs tall: about a third of the
	-- picture from the first plot, as in Art/Habitats-03/Previews/Home.jpg. Its branches stay behind the wall, over nobody's reef.
	heartbloom(facing(-290, FLOOR + 1, 290, -62), 19.5, false)
	-- Smaller trees round it, each at another height: on the sand, on its own ledge, on the rock beside it. Quiet slate behind it.
	rocks("SPSS")
	for _, b in { { -216, 172, 14, 0 }, { -213, 372, 15, 0 }, { -232, 206, 10, 9 }, { -226, 352, 9, 7 }, { -262, 150, 22, 24 }, { -276, 420, 24, 20 }, { -352, 128, 30, 34 }, { -372, 470, 32, 30 } } do
		if b[4] > 15 then
			bluff(1 + b[2] % 3, b[1], b[2], b[4] / 5, -80, 0, false, FLOOR - 2)
		end
		piece("Blossom", b[1], FLOOR - 0.5 + b[4], b[2], b[3], b[2] * 3)
	end
	-- Coral at its foot.
	for i, c in { { -216, 236, 8 }, { -214, 262, 6.4 }, { -217, 292, 9 }, { -215, 320, 7 } } do
		piece(if i % 2 == 0 then "Bed1" else "Bed2", c[1], FLOOR - 0.6, c[2], c[3], -90 + i * 9 - 22, 420)
	end
	if Tool.RouteTree then
		-- Closes the view along the lane, clear of all three nests and behind anyone who swims home. 64 studs tall.
		heartbloom(facing(-3, FLOOR - 0.6, 776, 0), 7.75, true)
	end
end

-- The arch, twice, back to back: its gardens are all on one side, and this one is seen going out and coming home. Near by it
-- wears its whole Garden, further off and on low graphics the light one. ReefDetail changes them over.
local function archway(at: CFrame, k: number, solid: boolean)
	local arch = make("Arch1", at, k, solid)
	local garden = arch:FindFirstChild("Garden") :: BasePart
	local lite = Habitats.put("ArchLite", at, k, arch)
	dress("ArchLite", lite)
	local far = lite:FindFirstChild("Body") :: BasePart
	far.Name, far.Transparency, far.Parent = "GardenFar", 1, arch
	lite:Destroy()
	garden:AddTag("SeaEggNear")
	far:AddTag("SeaEggFar")
	garden:SetAttribute("NotOnLow", true)
	for _, p in { garden, far } do
		p:SetAttribute("FarAt", 115)
		p:SetAttribute("Spot", at.Position + at.LookVector) -- one place for both, so they are never drawn together
	end
end

function Tool.route()
	folder("Route")
	local k = 7.2
	archway(facing(0, FLOOR - 0.6, 624, 0), k, true)
	archway(facing(0, FLOOR - 0.6, 624, 180), k * 0.985, false)
	-- The narrow part before the arch: rock close on both sides and reef overhead, so that the water opens up behind it.
	for i, c in { { 48, 603, 8.8 }, { -48, 600, 9.4 } } do
		make(CLIFFS[i * 3], facing(c[1], FLOOR - 1.5, c[2], (if c[1] > 0 then 90 else -90) + i * 7), c[3], true)
	end
	-- Middle distance: the rock the arch grows out of, one side lower than the other.
	for _, s in { -1, 1 } do
		for i, z in { 612, if s > 0 then 634 else 648 } do -- the Ember Lion's nest needs its way out
			step += 1
			make(CLIFFS[(i + (s + 1) * 2) % 8 + 1], facing(s * between(65, 69), FLOOR - 1.5, z, s * 90 + between(-18, 18)), between(8.6, 10), true)
		end
		for i, z in { 566, 588, 642, 662 } do
			if not (s > 0 and i == 4) then
				-- Small slate cliffs. The sand shelves that stood here have white tops, and their picture has no other colour for them.
				make("Cliff" .. ((i * 3 + (s + 1) * 2) % 8 + 1), facing(s * between(45, 49), FLOOR - 1.5, z, s * 90 + between(-30, 30)), between(5, 6) * 0.88, true)
			end
		end
	end
	task.wait()
	-- Close to the eye, at both edges of the picture: a different thing each time, never a hedge.
	for _, p in {
		{ "Bed1", 35, 549, 5.6, 70 }, { "Bed2", -36, 556, 6.2, -110 }, { "Bed2", 34, 580, 5.4, 100 }, { "Bed1", -35, 584, 5.8, -80 },
		{ "Bed1", 37, 606, 4.6, 64 }, { "Bed2", -37, 607, 4.8, -62 }, { "Bed2", 36, 642, 5.6, 118 }, { "Bed1", -36, 645, 6, -112 }, { "Bed1", 33, 662, 4.6, 80 }, { "Bed2", -34, 668, 5.2, -70 },
	} do
		lay(p[1], p[2], p[3], p[4], p[5], 260)
	end
	for _, b in { { 44, 562, 13.5 }, { -43, 570, 11.5 }, { -52, 662, 11 }, { -50, 596, 8 } } do
		piece("Blossom", b[1], FLOOR - 0.6, b[2], b[3], b[2] * 7)
	end
	for _, p in {
		{ "TubeSponge", -31, 572, 11.5 }, { "TubeSponge", 29, 652, 11 }, { "TubeSponge", 32, 592, 8.6 }, { "TubeSponge", -29, 657, 7.4 }, { "Kelp", 40, 568, 12.5 }, { "Kelp", -39, 566, 11 },
		{ "Kelp", -42, 636, 13 }, { "Kelp", -30, 596, 7.4 }, { "Kelp", 30, 556, 8 }, { "PlateCoral", 27, 634, 9.4 }, { "PlateCoral", -27, 575, 8.8 }, { "PlateCoral", -28, 634, 7 },
		{ "PlateCoral", 28, 672, 8.4 }, { "Staghorn", -26, 662, 8.4 }, { "Staghorn", 27, 568, 7.6 }, { "Staghorn", 26, 612, 6 }, { "Staghorn", -27, 611, 7 }, { "Staghorn", -29, 544, 7.4 },
	} do
		plant(p[1], p[2], p[3], p[4], between(-40, 40))
	end
	for i = 1, 22 do
		local s = if i % 2 == 0 then 1 else -1
		plant(string.format("Rock%02d", i % 12 + 1), s * between(21, 30), 540 + i * 6.4, between(1.2, 4.6))
	end
	for i = 1, 16 do
		lay(({ "Grass", "Star", "Grass", "Scallop" })[i % 4 + 1], (if i % 2 == 0 then 1 else -1) * between(17, 27), 536 + i * 9, if i % 2 == 0 then 2.6 else 3, i * 71, 150)
	end
end

function Tool.reef()
	folder("ReefCliffs")
	rocks("STTSPS")
	-- -X: King Puffer. +X: Ember Lion, then Moon Manta. Tall steps far out, the smaller cliffs in front of them.
	row(-148, 684, -148, 836, 38, 9, 10.5, -90, true)
	bluff(2, -206, 690, 12, -90, 3)
	row(-198, 780, -198, 850, 54, 13, 15, -90, false, 3)
	row(150, 800, 146, 838, 38, 9, 10, 90, true)
	bluff(3, 206, 836, 12, 90, 3)
	row(-165, 874, 165, 874, 41, 9, 11, 0, true)
	for i, c in { { 1, -180, 938, 11.4 }, { 3, -44, 942, 11 }, { 2, 92, 940, 11.4 }, { 1, 222, 936, 11.2 } } do
		bluff(c[1], c[2], c[3], c[4], (i % 2) * 4, 2)
	end
	make("Cliff3", facing(-92, FLOOR - 1.5, 646, -90), 9.4, true)
	make("Cliff4", facing(-134, FLOOR - 1.5, 640, -70), 11, true)
	-- Honey rock: King Puffer's side, and the deep end.
	sands({ { -119, 692, 6.6, -80 }, { -124, 716, 8, -96 }, { -122, 748, 8.6, -80 }, { -104, 776, 7.6, -52 }, { -112, 806, 6.2, -70 }, { -78, 788, 6.6, -14 }, { -46, 790, 5, 12 }, { -92, 838, 6, -30 }, { -52, 848, 5.4, 10 }, { 30, 852, 5.4, -10 } }, true)
	-- The arch over the way round behind King Puffer.
	make("Arch3", facing(-102, FLOOR - 0.8, 664, -24), 5, true)
	task.wait()
	folder("HangingReef")
	for i, h in { { 58, 134, 706, 4.7 }, { -58, 129, 730, 4.2 }, { -96, 134, 806, 4.6 }, { 40, 134, 836, 4.2 }, { -60, 128, 652, 3.8 }, { 112, 133, 786, 4.4 }, { 40, 141, 588, 5 }, { -38, 143, 604, 5.6 } } do
		local at = facing(h[1], h[2], h[3], i * 50)
		make("Island" .. (i % 3 + 1), at, h[4])
		box(at * CFrame.new(0, -0.55 * h[4], 0), V(4.4, 1.2, 2.2) * h[4])
	end
	-- Vines under the arches and the islands.
	for i, v in { { 15, 95, 617, 2.2 }, { -14, 95, 631, 2.4 }, { 15, 94, 632, 2 }, { -103, 94, 662, 2.2 }, { -99, 95, 666, 2.4 } } do
		make("Vine" .. (i % 5 + 1), facing(v[1], v[2], v[3], i * 70), v[4])
	end
end

local function lamp(name: string, at: Vector3, colour: Color3, range: number, bright: number)
	local spot = Instance.new("Attachment")
	spot.Name, spot.Parent = name, group:FindFirstAncestorOfClass("Model"):FindFirstChildWhichIsA("BasePart", true)
	spot.WorldPosition = at
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = colour, range, bright, false
	light.Parent = spot
end
-- Dark stepped rock with falling lava. From where an egg is taken the walls fill the left and the middle of the view; the
-- gap on the right looks through to the cold blue of the Moon Manta.
local function caldera(n: number, x: number, z: number, size: number, turn: number)
	local name = "Caldera" .. n
	local model = piece(name, x, FLOOR - 0.3 * size, z, size, turn)
	local at = model.WorldPivot
	for _, b in HabitatShape.Solids[name] do
		box(at * CFrame.new(-b[1] * size, b[3] * size, b[2] * size), V(b[4], b[6], b[5]) * size)
	end
end
local function vent(n: number, x: number, z: number, size: number, turn: number)
	local name = "Vent" .. n
	local model = piece(name, x, Old.floorAt(x, z) - 0.08 * size, z, size, turn)
	local at = model.WorldPivot
	local b = HabitatShape.Solids[name][1]
	box(at * CFrame.new(-b[1] * size, b[3] * size, b[2] * size), V(b[4], b[6], b[5]) * size)
	-- ReefLife sends amber bubbles up from here when somebody is near.
	local mouth = Instance.new("Attachment")
	mouth.Name, mouth.Parent = "VentMouth", model:FindFirstChild("Lava")
	mouth.WorldCFrame = at * CFrame.new(0, 1.68 * size, 0)
	mouth:AddTag("SeaEggVent")
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = rgb(255, 146, 52), 5 * size, 1.1, false
	glow.Parent = mouth
end
function Tool.volcano()
	folder("Volcano")
	caldera(1, 150, 688, 10.4, 84)
	caldera(2, 122, 748, 5.8, 14)
	caldera(2, 126, 642, 5.2, 132)
	vent(1, 96, 662, 4.6, 65)
	vent(2, 36, 712, 4.4, 209)
	vent(3, 96, 722, 4, 89)
	-- Loose basalt at the foot of the walls, so that they grow out of the ground.
	for i, e in { { 108, 676, 2.6, 80 }, { 108, 702, 3, 96 }, { 84, 736, 3, 160 }, { 62, 734, 2.4, 184 }, { 82, 650, 2.2, 40 }, { 44, 730, 1.8, 210 } } do
		make("Ember" .. ((i * 2) % 5 + 1), facing(e[1], FLOOR - 0.6, e[2], e[4]), e[3], true)
	end
	for i, t in { { 104, 650, 5, 60 }, { 106, 712, 4.8, 96 }, { 76, 731, 5, 176 }, { 50, 724, 4.4, 200 }, { 30, 696, 4.4, 250 }, { 66, 651, 4.2, 10 }, { 104, 736, 5.4, 130 }, { 34, 674, 4.8, 292 }, { 84, 648, 4.6, 24 }, { 112, 690, 6, 84 } } do
		lay(if i % 3 == 0 then "Bed1" else "Bed2", t[1], t[2], t[3], t[4], 220)
	end
	for _, p in { { "Staghorn", 34, 690, 8 }, { "Staghorn", 100, 690, 10 }, { "Staghorn", 88, 728, 9 }, { "TubeSponge", 32, 703, 6 }, { "PlateCoral", 101, 682, 8.6 }, { "PlateCoral", 70, 728, 7 }, { "PlateCoral", 36, 680, 6.6 }, { "TubeSponge", 102, 706, 8 }, { "Staghorn", 54, 652, 7 } } do
		plant(p[1], p[2], p[3], p[4], between(-30, 30) + 60)
	end
	-- Warm, and only inside the nest.
	local lamp = Instance.new("Attachment")
	lamp.Name, lamp.Parent = "NestWarmth", group:FindFirstChildWhichIsA("BasePart", true)
	lamp.WorldPosition = V(72, 82, 692)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = rgb(255, 150, 70), 40, 0.7, false
	light.Parent = lamp
end

-- King Puffer: everything gold. Moon Manta: everything blue ice.
function Tool.habitats()
	folder("Gilded")
	for i, t in { { -106, 722, 8.6, -92 }, { -100, 748, 7.4, -62 }, { -80, 768, 8.8, -28 }, { -52, 771, 7, 4 }, { -103, 698, 6, -112 }, { -30, 762, 5, 30 }, { -124, 738, 12.5, -88 }, { -96, 786, 11, -36 }, { -112, 690, 9, -120 } } do
		lay("Crown" .. (1 + i % 2), t[1], t[2], t[3], t[4])
	end
	for i, t in { { -101, 734, 4.6, -90 }, { -88, 758, 4.4, -50 }, { -64, 768, 4.8, -10 }, { -36, 766, 4, 24 } } do
		lay(if i % 2 == 0 then "Bed1" else "Bed2", t[1], t[2], t[3], t[4], 220)
		plant("Kelp", t[1] - 4, t[2] + 5, 7 + i)
	end
	folder("Moon")
	-- A pool of cold light in the nest, so that the guardian stands out from the ice behind it.
	lamp("MoonPool", V(76, 86, 798), rgb(120, 190, 255), 38, 0.9)
	for i, t in { { 122, 803, 9.4, 88 }, { 114, 831, 10.4, 44 }, { 84, 846, 9, 12 }, { 54, 845, 10, -14 }, { 34, 826, 6.4, -50 }, { 124, 778, 7, 104 }, { 36, 790, 5, -80 }, { 108, 858, 16, 24 }, { 66, 862, 15, -4 }, { 38, 808, 3.6, -70 }, { 116, 814, 4, 80 }, { 98, 838, 4.4, 30 }, { 62, 839, 4, -10 } } do
		local ice = lay("Moon" .. (i % 3 + 1), t[1], t[2], t[3], t[4])
		if ice then
			(ice:FindFirstChild("Ice") :: BasePart):AddTag("SeaEggCrystal")
		end
	end
end

function Tool.gardens()
	folder("Gardens")
	for _, g in {
		{ "low", 24, 678, 20 }, { "low", -26, 690, 0 }, { "stag", 24, 722, -30, 0.8 }, { "plate", 26, 748, -70, 0.9 }, { "tube", -34, 792, 60, 0.9 },
		{ "kelp", -74, 802, 70, 1.1 }, { "stag", -56, 822, 40 }, { "plate", -100, 676, 80, 0.8 }, { "tube", -36, 672, 80, 0.8 },
		{ "kelp", 66, 852, 180, 1.2 }, { "kelp", -84, 842, 160, 1.2 }, { "low", 30, 806, 90 }, { "stag", -30, 838, 0 },
		{ "low", -44, 806, 0, 1.1 }, { "kelp", 104, 846, 200, 1.1 }, { "low", -28, 716, 60 }, { "kelp", 26, 772, 30, 0.9 },
	} do
		bed(g[1], g[2], g[3], g[4], g[5])
	end
	-- Giant clams, open, and small finds on the sand.
	folder("SmallFinds")
	for _, c in { { -22, 550, 60, 5.4 }, { 22, 598, 70, 4.6 }, { -24, 680, -100, 5 }, { 30, 764, 60, 5.4 }, { -30, 780, -40, 4.6 }, { 21, 640, 110, 4.4 } } do
		local m = lay("Clam", c[1], c[2], c[4], c[3], 200)
		if m then
			m:AddTag("SeaEggClam")
		end
	end
	for i = 1, 54 do
		local x, z = between(-88, 92), between(536, 836)
		if z > 670 or math.abs(x) < 26 then
			lay(({ "Star", "Scallop", "Grass" })[i % 3 + 1], x, z, between(1.6, 2.8), between(0, 360), 130)
		end
	end
end

-- Round the plots, never inside one: BaseLayout says where animals may be put, and all of that stays bare.
function Tool.plots()
	folder("HomeGardens")
	-- Between two plots there are six studs of sand: low plants lean on both fences, with bare stretches between them.
	for r, z in { 149, 267, 385, 503 } do
		for _, s in { -1, 1 } do
			for i = 0, 11 do
				local x, kind = s * (56 + i * 12 + between(-3, 3)), (i * 5 + r * 3 + s) % 7
				if kind == 0 then
					lay("Bed1", x, z, 2.5, if i % 2 == 0 then 0 else 180, 150)
				elseif kind == 1 then
					lay("Bed2", x, z, 2.5, if i % 2 == 0 then 180 else 0, 150)
				elseif kind == 2 then
					plant("Staghorn", x, z, between(2.6, 4), between(-20, 20))
				elseif kind == 3 then
					plant("TubeSponge", x, z, between(2.6, 4))
				elseif kind < 6 then
					lay("Grass", x, z, between(2, 2.8), i * 50, 110)
					lay(if i % 2 == 0 then "Star" else "Scallop", x + 5, z + 0.6, 1.9, i * 80, 90)
				end
			end
		end
	end
	-- Between the outer fence and the first rock, on both long sides.
	for i = 0, 8 do
		for _, s in { -1, 1 } do
			local z = 20 + i * 59 + s * 9
			piece(if (i + s) % 2 == 0 then "Bed1" else "Bed2", s * 203, FLOOR - 0.4, z, between(4.4, 6.4), s * 90 + between(-14, 14), 330)
			piece("Bed2", s * 211, FLOOR - 0.4, z + 27, between(6.6, 8.4), s * 90 + between(-20, 20), 420)
			plant("Kelp", s * 205, z + 14, between(7, 11))
			plant("TubeSponge", s * 204, z + 38, between(5, 8))
			lay("Grass", s * 198, z + 20, 3, i * 40, 130)
			if i % 3 == 1 then
				piece("Blossom", s * 212, FLOOR - 0.5, z - 16, between(9, 12), i * 80)
			end
		end
	end
	-- The end of home behind the first two plots, and both sides of the gate.
	for i, x in { -184, -146, -112, -74, 74, 112, 146, 184 } do
		lay(if i % 2 == 0 then "Bed1" else "Bed2", x, 10 + (i % 3) * 4, between(5.4, 7.2), 180 + between(-16, 16), 330)
		plant("Kelp", x + 15, 6, between(7, 10.5))
		plant("TubeSponge", x - 13, 9, between(4, 6.6))
		lay("Grass", x + 9, 20, 3, x, 130)
	end
	for _, s in { -1, 1 } do
		lay("Bed1", s * 56, 512, 5, 0, 330)
		lay("Bed2", s * 92, 515, 5.6, 8, 330)
		lay("Bed1", s * 132, 514, 5, -6, 330)
		lay("Bed2", s * 170, 514, 6, 4, 330)
		plant("Kelp", s * 74, 516, 9)
		plant("Kelp", s * 112, 517, 10)
		plant("TubeSponge", s * 150, 515, 6.6)
		piece("Blossom", s * 60, FLOOR - 0.5, 534, 11.5, s * 60)
		-- Along the lane, by the corner posts.
		for i, z in { 149, 267, 385 } do
			lay("Grass", s * 46.5, z, 2.8, i * 70, 130)
			lay("Star", s * 44, z + 5, 2, i * 40, 100)
			-- One group of coral at each corner where two reefs meet. The middle of the lane stays free, 70 studs wide.
			bed(({ "plate", "tube", "stag", "kelp", "tube", "plate" })[i * 2 - (if s > 0 then 1 else 0)], s * 43, z, s * 90 + i * 25, 0.72)
		end
	end
	for _, s in { -1, 1 } do
		bed(if s > 0 then "stag" else "plate", s * 43, 506, s * 60, 0.95)
		bed(if s > 0 then "tube" else "stag", s * 45, 22, s * 90, 0.85)
	end
	lay("Bed1", -22, -14, 5.6, 180, 330)
	lay("Bed2", 20, -14, 6, 170, 330)
	piece("Clam", 0, FLOOR - 0.2, -12, 6.4, 180)
end

-- The last layer: groups set by hand, each at another height, where the picture was empty or ran in a straight line. All of it stands
-- outside the plots, the nests and the middle of the lane, and none of it stops anybody.
-- far: no longer drawn past this many studs.
local function grow(name: string, x: number, y: number, z: number, size: number, turn: number, far: number?)
	local model = if name:find("^Rock") or PLANTS[name] or name:find("^Vine") then make(name, facing(x, y, z, turn), size) else piece(name, x, y, z, size, turn)
	for _, p in model:GetChildren() do
		if far and p:IsA("BasePart") then
			p:SetAttribute("FarAt", far)
			p:AddTag("SeaEggNear")
		end
	end
	return model
end
-- name, across, up, along, size, turn. Across and along are turned with the group, up is above the sand.
local STANDS: { [string]: { { any } } } = {
	-- Table coral on a boulder, over a smaller one
	tables = { { "Rock01", 0, -1, 0, 8, 20 }, { "PlateCoral", 0.5, 5, 0.5, 8, 0 }, { "Rock05", 7, -0.6, 2, 5, 80 }, { "PlateCoral", 7, 1.8, 3, 4.6, 40 }, { "Kelp", -7, -0.3, 1, 8, 10 } },
	-- Tall sponges behind low stones
	pipes = { { "TubeSponge", 0, -0.5, 0, 12.5, 15 }, { "TubeSponge", 6, -0.4, 3, 7.5, 70 }, { "Rock03", -6, -0.8, 3, 6.5, 40 }, { "Rock06", 2, -0.5, 6, 4, 10 }, { "Rock09", -9, -0.4, 6, 3, 0 } },
	-- A thicket of kelp
	weeds = { { "Kelp", 0, -0.4, 0, 14, 0 }, { "Kelp", 4, -0.4, 3, 10.5, 60 }, { "Kelp", -5, -0.4, 2, 8.5, 130 }, { "Rock07", 2, -0.8, 5, 6, 30 }, { "Rock10", -5, -0.6, 6, 4, 75 } },
	-- One large branching coral with a foot of rock
	branch = { { "Staghorn", 0, 1.5, 0, 12.5, 0 }, { "Rock02", 1, -1.4, 1, 8, 50 }, { "Rock08", -6, -0.6, 3, 5, 15 }, { "TubeSponge", 6, -0.3, 4, 4.6, 0 } },
	-- Only stones: where rock meets sand
	stones = { { "Rock04", 0, -1.4, 0, 9, 10 }, { "Rock11", 8, -1, 1, 6.5, 65 }, { "Rock12", -7, -0.9, 2, 5, 120 }, { "Rock06", 3, -0.5, 6, 3.4, 40 } },
}
local function stand(kind: string, x: number, z: number, turn: number, k: number?, far: number?)
	local s, a = k or 1, math.rad(turn)
	local ground = Old.floorAt(x, z)
	for _, item in STANDS[kind] do
		local ox, oz = item[2] * s, -item[4] * s
		grow(item[1], x + ox * math.cos(a) + oz * math.sin(a), ground + item[3] * s, z - ox * math.sin(a) + oz * math.cos(a), item[5] * s, item[6] + turn, far)
	end
end
-- On top of the rock at this place, found by its boxes. A little over the edge looks best.
local seen = RaycastParams.new()
seen.FilterType = Enum.RaycastFilterType.Include
local function ledge(name: string, x: number, z: number, size: number, turn: number, far: number?)
	seen.FilterDescendantsInstances = { root }
	local hit = workspace:Raycast(V(x, 118, z), V(0, -62, 0), seen)
	if hit then
		grow(name, x, hit.Position.Y - 0.12 * size, z, size, turn, far)
	end
end
-- The Ember Lion's own red coral, grown tall. The branching coral of the kit is magenta, and turns pink in that light.
local function redCoral(x: number, z: number, size: number, turn: number)
	local garden = workspace.SeaEggCoralReef.EmberGarden
	local from = garden:FindFirstChild("StaghornFar", true) :: BasePart -- the lighter of its two shapes, plenty at this size
	local p = from:Clone() :: PartOperation
	p:ClearAllChildren()
	for _, tag in p:GetTags() do
		p:RemoveTag(tag)
	end
	for name in p:GetAttributes() do
		p:SetAttribute(name, nil)
	end
	local k = size / math.max(from.Size.X, from.Size.Y, from.Size.Z)
	p.Name, p.Transparency, p.CastShadow = "RedCoral", 0, true
	p.UsePartColor, p.Color = true, rgb(204, 36, 54)
	p.Size *= k
	p.CFrame = facing(x, Old.floorAt(x, z) - 0.05 * size + p.Size.Y / 2, z, turn)
	p:SetAttribute("FarAt", 170)
	p:AddTag("SeaEggNear")
	p.Parent = group
end
-- Another colour for old parts, which keep their first one in an attribute.
local function shade(where: Instance, name: string, colour: Color3)
	for _, p in where:GetDescendants() do
		if p:IsA("BasePart") and p.Name:gsub("%d+$", "") == name then
			if not p:GetAttribute("FirstColor") then
				p:SetAttribute("FirstColor", p.Color)
			end
			local first = p:GetAttribute("FirstColor") :: Color3
			local _, _, light = first:ToHSV()
			p.Color = colour:Lerp(Color3.new(), (1 - light) * 0.5)
		end
	end
end
function Tool.finish()
	-- The two far corners of home, where open water showed between the walls of rock.
	folder("CornerCliffs")
	rocks("STSPSTTSPSTTS")
	for _, s in { -1, 1 } do
		bluff(if s < 0 then 1 else 3, s * 214, -44, 7.4, s * 135, 2)
		bluff(if s < 0 then 3 else 2, s * 252, -66, 11.6, s * 128, 2)
		bluff(2, s * 207, -20, 3.4, s * 118, 1)
	end
	-- A low step behind the first two plots, over the end of the sand.
	for i, c in { { 1, -104, 3.8 }, { 3, -2, 4.3 }, { 2, 98, 3.6 } } do
		bluff(c[1], c[2], -47, c[3], 180 + (i - 2) * 6, 1)
	end
	-- A low step in front of the bare mound on both sides of the gate.
	for _, s in { -1, 1 } do
		bluff(if s < 0 then 2 else 1, s * 158, 556, 4.4, s * 14, 0)
		bluff(if s < 0 then 1 else 3, s * 196, 551, 5, s * 40, 1)
	end
	folder("HomeStands")
	-- Along both long sides: never the same thing twice in a row, never the same distance apart, never opposite each other.
	for _, g in {
		{ "branch", -207, 40, -90 }, { "stones", -211, 66, -80, 1.1 }, { "pipes", -207, 100, -96 }, { "weeds", -206, 149, -90, 0.9 }, { "tables", -209, 196, -84, 1.1 }, { "stones", -212, 224, -100 },
		{ "stones", -211, 338, -70, 1.1 }, { "pipes", -207, 358, -90, 0.85 }, { "branch", -208, 396, -98, 1.1 }, { "weeds", -207, 440, -90 }, { "stones", -211, 468, -85, 1.2 }, { "tables", -206, 500, -76, 0.95 },
		{ "pipes", 206, 26, 90, 0.9 }, { "stones", 211, 52, 84, 1.2 }, { "tables", 208, 88, 98 }, { "branch", 207, 134, 90, 1.1 }, { "stones", 212, 158, 100 }, { "weeds", 206, 206, 90, 1.05 }, { "pipes", 208, 262, 84, 1.05 }, { "stones", 211, 290, 80, 1.1 },
		{ "branch", 206, 322, 96, 0.9 }, { "tables", 209, 380, 86, 1.15 }, { "stones", 212, 412, 100 }, { "weeds", 206, 446, 90, 0.95 }, { "pipes", 208, 498, 90 },
		-- The end of home, behind the wall nobody passes
		{ "stones", -172, -31, 180, 1.2 }, { "tables", -128, -30, 172 }, { "weeds", -92, -32, 180, 1.1 }, { "stones", -48, -31, 186 }, { "branch", -30, -29, 180 }, { "pipes", 32, -30, 188, 1.05 }, { "stones", 62, -32, 175, 1.2 }, { "tables", 100, -30, 184, 1.1 }, { "weeds", 138, -31, 180 }, { "branch", 176, -30, 178, 1.1 },
	} do
		stand(g[1], g[2], g[3], g[4], g[5], 360)
	end
	-- Between two fences, in the strip that belongs to no plot: a few taller groups, each line different, with quiet stretches between.
	for _, g in {
		{ "weeds", -47, 149, 0, 0.62 }, { "tables", -88, 149, 0, 0.55 }, { "branch", -148, 149, 180, 0.56 }, { "pipes", -186, 149, 0, 0.6 },
		{ "branch", 48, 149, 0, 0.6 }, { "stones", 82, 149, 180, 0.6 }, { "weeds", 126, 149, 0, 0.6 }, { "tables", 178, 149, 180, 0.62 },
		{ "tables", -49, 267, 180, 0.6 }, { "pipes", -106, 267, 0, 0.55 }, { "stones", -132, 267, 0, 0.6 }, { "weeds", -176, 267, 180, 0.66 },
		{ "pipes", 47, 267, 0, 0.56 }, { "weeds", 96, 267, 180, 0.6 }, { "branch", 158, 267, 0, 0.58 }, { "stones", 190, 267, 0, 0.66 },
		{ "stones", -48, 385, 0, 0.66 }, { "branch", -80, 385, 180, 0.55 }, { "weeds", -138, 385, 0, 0.62 }, { "tables", -184, 385, 0, 0.62 },
		{ "tables", 48, 385, 0, 0.6 }, { "pipes", 114, 385, 180, 0.58 }, { "stones", 142, 385, 0, 0.6 }, { "branch", 182, 385, 0, 0.62 },
	} do
		stand(g[1], g[2], g[3], g[4], g[5], 210)
	end
	-- Both sides of the shell gate: rock and tall coral that belong to its pillars, one side higher than the other.
	stand("branch", -38, 530, -12, 0.95, 330)
	stand("stones", -48, 524, 8, 0.8, 330)
	stand("pipes", 39, 530, 14, 0.95, 330)
	stand("tables", 50, 526, -6, 0.8, 330)
	stand("weeds", -82, 527, 0, 0.95, 330)
	stand("stones", 78, 528, 0, 1, 330)
	stand("tables", -118, 526, 6, 0.9, 330)
	stand("branch", 122, 527, -8, 0.95, 330)
	stand("stones", -156, 531, 0, 1.6, 330)
	stand("branch", -174, 532, 10, 1.1, 330)
	stand("weeds", -140, 530, 0, 0.9, 330)
	stand("stones", 158, 531, 0, 1.4, 330)
	stand("tables", 178, 530, -8, 1.1, 330)

	folder("RouteLedges")
	-- Coral on the rock itself, over its edges, so that the walls of the lane are grown over and no step runs on in a straight line.
	for _, p in {
		{ "PlateCoral", 38, 566, 5.6, 80 }, { "Staghorn", 45, 570, 5.4, 60 }, { "Kelp", 47, 560, 7, 0 }, { "PlateCoral", -38, 588, 6, -96 }, { "Kelp", -46, 570, 8, 0 }, { "TubeSponge", -44, 562, 5, 0 }, { "Staghorn", -45, 592, 6, -70 },
		{ "TubeSponge", 45, 589, 5.4, 0 }, { "PlateCoral", 42, 602, 6.4, 100 }, { "Staghorn", 50, 606, 7, 80 }, { "PlateCoral", -42, 602, 7, -80 }, { "Kelp", -50, 604, 9, 0 },
		{ "Staghorn", 45, 642, 6.4, 110 }, { "PlateCoral", 39, 645, 5, 90 }, { "PlateCoral", -39, 642, 5.6, -110 }, { "Staghorn", -47, 646, 7, -90 }, { "TubeSponge", -45, 662, 6, 0 }, { "Kelp", -48, 666, 8, 0 },
		{ "PlateCoral", 58, 613, 7, 90 }, { "Staghorn", 64, 616, 8, 90 }, { "PlateCoral", -58, 612, 7, -90 }, { "Staghorn", -63, 650, 8, -90 },
	} do
		ledge(p[1], p[2], p[3], p[4], p[5], 150)
	end
	for i, v in { { 37, 588, 2.6 }, { -37, 567, 2.4 }, { 40, 601, 3 }, { -40, 599, 3.2 }, { 38, 643, 2.4 }, { -38, 645, 2.8 } } do
		seen.FilterDescendantsInstances = { root }
		local hit = workspace:Raycast(V(v[1] * 1.12, 118, v[2]), V(0, -62, 0), seen)
		if hit then
			grow("Vine" .. (i % 5 + 1), v[1], hit.Position.Y + 0.3, v[2], v[3], i * 70, 190)
		end
	end
	-- At the feet of the stone arch
	stand("tables", -36, 618, -100, 0.72, 165)
	stand("branch", 37, 620, 84, 0.62, 165)
	stand("stones", 35, 632, 96, 0.66, 165)
	stand("weeds", -37, 634, -80, 0.66, 165)
	-- Between the arch and the nests
	stand("stones", -38, 688, -90, 0.8, 165)
	stand("pipes", -40, 762, -120, 0.7, 165)
	stand("tables", 32, 752, 100, 0.75, 165)

	folder("NestFrames")
	-- Ember Lion: tall red coral against the basalt, orange sponges and dark rock with glowing cracks round the edge of the nest.
	for _, p in {
		{ "TubeSponge", 101, 672, 9.5, 0 }, { "TubeSponge", 82, 727, 8.4, 0 }, { "TubeSponge", 52, 727, 7.6, 0 }, { "TubeSponge", 32, 688, 7, 0 }, { "PlateCoral", 100, 712, 9, 100 }, { "PlateCoral", 44, 727, 7.4, 200 }, { "PlateCoral", 74, 653, 7, 10 },
	} do
		if open(p[2], p[3], 2) then
			grow(p[1], p[2], Old.floorAt(p[2], p[3]) - 0.05 * p[4], p[3], p[4], p[5], 165)
		end
	end
	for _, p in { { 102, 697, 19, 84 }, { 91, 727, 16, 130 }, { 66, 732, 13, 178 }, { 95, 655, 14, 40 }, { 103, 678, 12, 70 }, { 47, 731, 13, 200 } } do
		if open(p[1], p[2], 3) then
			redCoral(p[1], p[2], p[3], p[4])
		end
	end
	for i, e in { { 32, 668, 1.9, 300 }, { 34, 706, 2.1, 240 }, { 56, 651, 1.8, 350 }, { 99, 664, 2.3, 62 }, { 74, 729, 2.2, 176 } } do
		if open(e[1], e[2], 1) then
			make("Ember" .. (i % 5 + 1), facing(e[1], FLOOR - 0.7, e[2], e[4]), e[3])
		end
	end
	shade(workspace.SeaEggCoralReef.MoonBasin, "NestRim", rgb(70, 78, 134))
	shade(workspace.SeaEggCoralReef.MoonBasin, "Limestone", rgb(62, 68, 124))
	-- Moon Manta: shaded rock under the ice, small crystals where it runs out into the sand.
	for _, g in { { 44, 822, -40, 1 }, { 112, 822, 50, 1.1 }, { 118, 794, 90, 1 }, { 88, 841, 10, 0.9 }, { 64, 842, -6, 1 }, { 42, 786, -80, 0.7 } } do
		stand("stones", g[1], g[2], g[3], g[4], 165)
	end
	for i, m in { { 50, 830, 3, -30 }, { 74, 839, 2.6, 0 }, { 104, 832, 3.4, 36 }, { 114, 806, 2.8, 80 }, { 40, 800, 2.4, -78 }, { 46, 776, 2, -100 }, { 112, 784, 2.6, 100 } } do
		if open(m[1], m[2], 1) then
			local ice = grow("Moon" .. (i % 3 + 1), m[1], Old.floorAt(m[1], m[2]) - 0.1, m[2], m[3], m[4], 200)
			;(ice:FindFirstChild("Ice") :: BasePart):AddTag("SeaEggCrystal")
		end
	end
	-- A few slow sparks of cold light over the nest.
	local air = Instance.new("Part")
	air.Name, air.Size, air.CFrame, air.Transparency = "MoonAir", V(64, 16, 56), CFrame.new(78, 74, 806), 1
	air.Anchored, air.CanCollide, air.CanTouch, air.CanQuery, air.CastShadow, air.Parent = true, false, false, false, false, group
	local sparks = Instance.new("ParticleEmitter")
	local key = NumberSequenceKeypoint.new
	sparks.Name, sparks.Texture, sparks.Color = "MoonSparks", "rbxasset://textures/whiteCircle.png", ColorSequence.new(rgb(150, 236, 255), rgb(130, 160, 255))
	sparks.Size, sparks.Transparency = NumberSequence.new({ key(0, 0.05), key(0.5, 0.2), key(1, 0.05) }), NumberSequence.new({ key(0, 1), key(0.3, 0.25), key(0.7, 0.35), key(1, 1) })
	sparks.LightEmission, sparks.LightInfluence, sparks.Rate, sparks.Lifetime, sparks.Speed = 1, 0, 9, NumberRange.new(5, 9), NumberRange.new(0.2, 0.7)
	sparks.SpreadAngle, sparks.Parent = Vector2.new(180, 180), air
	-- King Puffer: gold higher up behind him, turquoise kelp between, warm stones in front.
	for _, p in { { "Crown1", -121, 708, 7.5, -90 }, { "Crown2", -121, 752, 7, -70 }, { "PlateCoral", -114, 720, 7, -90 }, { "PlateCoral", -108, 774, 6.4, -50 } } do
		ledge(p[1], p[2], p[3], p[4], p[5], 165)
	end
	for _, g in { { "weeds", -103, 712, -95, 0.9 }, { "weeds", -88, 768, -40, 0.85 }, { "stones", -101, 742, -84, 0.75 }, { "stones", -72, 767, -12, 0.7 }, { "pipes", -99, 692, -110, 0.7 }, { "weeds", -42, 772, 20, 0.7 } } do
		stand(g[1], g[2], g[3], g[4], g[5], 165)
	end
end

-- What is far away costs less. The skyline uses Roblox's lighter version of each mesh. What stands deep in the reef is not drawn
-- from the other end of home, and the other way round: the water hides it there. The big trees and both arches always stay.
-- Bluffs give way to their far shape 300 studs away. The ones at home and by the gate only do so while the diver is out in the reef: ReefDetail
-- brings their distance down from FarAt to Deep, little by little. Soonest: never nearer than this on low graphics.
local LIGHT = { FarReef = true, HomeCliffs = true, GateCliffs = true, ReefCliffs = true, HangingReef = true, Gilded = true, CornerCliffs = true }
local function thrift(model: Instance)
	for _, f in model:GetChildren() do
		for _, d in f:GetDescendants() do
			if not d:IsA("MeshPart") then
				continue
			end
			local whole = d:FindFirstAncestorWhichIsA("Model")
			local name = if whole then whole.Name else ""
			if LIGHT[f.Name] or name == "Blossom" or name:find("^Caldera") or name:find("^Sand%d") or name:find("^Cliff") then
				d.RenderFidelity = Enum.RenderFidelity.Performance
			end
			if name:find("^Island") or f.Name:find("Cliffs$") and name == "Blossom" or name == "Heartbloom" and d.Name == "Reef" and d.Position.Z < 600 then
				d.CastShadow = false -- high up or behind the walls: nobody misses these shadows
			end
			if f.Name == "GateCliffs" and name == "Blossom" then
				d:SetAttribute("FarAt", 470)
				d:SetAttribute("Deep", 215)
				d:AddTag("SeaEggNear")
				continue
			elseif f.Name == "HangingReef" and (name:find("^Vine") or name:find("^Island")) and d.Name ~= "Rock" then
				d:SetAttribute("FarAt", 210) -- the greenery under the islands; their rock stays
				d:AddTag("SeaEggNear")
				continue
			elseif name:find("^Bluff") then
				local home = f.Name ~= "ReefCliffs" -- seen from home, the gate cliffs too
				local far = d.Parent:FindFirstChild("RockFar") :: BasePart
				if f.Name == "FarReef" and d.Position.Z > 600 then
					far:Destroy() -- behind the deep end: a plain wall of haze looks better there
					d:SetAttribute("FarAt", 390)
					d:AddTag("SeaEggNear")
					continue
				end
				for _, shape in { d, far } do
					shape:SetAttribute("FarAt", if home then 1100 else 300)
					shape:SetAttribute("Deep", if f.Name == "GateCliffs" then 195 elseif home then 300 else nil)
					shape:SetAttribute("Soonest", if home then 700 else 220)
				end
				d:AddTag("SeaEggNear")
				continue
			elseif name == "Arch3" and d.Name == "Garden" then
				d:SetAttribute("FarAt", 185)
				d:AddTag("SeaEggNear")
				continue
			elseif name == "Heartbloom" and d.Name == "Reef" and d.Position.Z < 600 then
				-- The ledge under the big tree is behind the cliffs for anyone out in the reef. The tree itself always stays.
				d:SetAttribute("FarAt", 700)
				d:SetAttribute("Soonest", 700)
				d:AddTag("SeaEggNear")
				continue
			end
			if name == "Arch1" or d:HasTag("SeaEggNear") or d:HasTag("SeaEggFar") or name == "Heartbloom" and d.Position.Z < 600 then
				continue
			end
			-- Small growth along the lane: what covers the low rocks goes first, the rocks themselves stay.
			local small = f.Name == "Route" and (name:find("^Bed") or name:find("^Cliff") and d.Name == "Reef")
			d:SetAttribute("FarAt", if small then 190 elseif name == "Heartbloom" then 480 elseif d.Position.Z > 636 then 390 elseif LIGHT[f.Name] and name ~= "Blossom" then 1100 elseif name:find("^Bed") then 260 else 470)
			d:AddTag("SeaEggNear")
		end
	end
end

-- The same for older scenery that other tools built. May run any number of times.
local function thriftOld()
	for _, d in workspace.SeaEggSanctuary.Plots:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "PlanterRock" or d.Name == "Body" and (d.Parent :: Instance).Name == "Station") then
			d:SetAttribute("FarAt", 470)
			d:AddTag("SeaEggNear")
		end
	end
	-- The coral rim of King Puffer's nest: the lighter shape sooner, and from outside the nest every second piece is enough.
	local i = 0
	for _, d in workspace.SeaEggCoralReef.GuardianNest:GetChildren() do
		if d.Name == "Staghorn" or d.Name == "StaghornFar" then
			d:SetAttribute("FarAt", 60)
		end
		if d.Name == "StaghornFar" then
			i += 1
			d:SetAttribute("Gone", if i % 2 == 0 then 90 else nil)
		end
	end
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
	tones, tone, loaded, shapes = "", 0, {}, {}
	-- A picture that cannot be loaded is left out, and that rock keeps the one it came with. Asked for through a Decal: a bare id
	-- can report a failure for a picture that is fine.
	for _, kind in ROCK do
		local test = Instance.new("Decal")
		test.Texture = kind[2]
		game:GetService("ContentProvider"):PreloadAsync({ test }, function(_, status: Enum.AssetFetchStatus)
			loaded[kind[2]] = status == Enum.AssetFetchStatus.Success
		end)
	end
	for _, part in { "home", "heartblooms", "route", "reef", "volcano", "habitats", "gardens", "plots", "finish" } do
		Tool[part]()
		task.wait()
	end
	rocks("")
	for _, shape in shapes do
		shape:Destroy()
	end
	thrift(model)
	thriftOld()
	local n, solids = 0, 0
	local count: { [string]: number } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
			solids += if d.Name == "Solid" then 1 else 0
			if d:GetAttribute("FirstTexture") then
				local kind = `{d:GetAttribute("Rock") or "first picture"} {if d.Name == "Rock" then "bluffs" else "other rock"}`
				count[kind] = (count[kind] or 0) + 1
			end
		end
	end
	local cliffs = {}
	for kind, k in count do
		table.insert(cliffs, `{k} {kind}`)
	end
	table.sort(cliffs)
	return `{n} parts, {solids} of them plain boxes. {table.concat(cliffs, ", ")}`
end
return Tool
