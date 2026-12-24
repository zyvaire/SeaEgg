--!strict
-- Builds the starter world of 12D: stepped cliffs, coral gardens, the Heartbloom, the stone arch and hanging reef.
-- Studio only, Edit mode. Run as a ModuleScript next to HeartbloomShape. Everything it makes is in workspace.SeaEggHeartbloom.
--
-- HOW TO SWAP A PIECE. The world is laid out by name. The pieces are in ServerStorage.SeaEggReefKit, one MeshPart or Model for
-- each name. Put a better one there under the same name (origin on the ground in the middle, front toward +Z, one unit a stud)
-- and call Tool.swap("CliffA"): every CliffA in the world becomes the new one, where it stands. Tool.build() lays out all of it.
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local Shape = require(script.Parent.HeartbloomShape) :: any
local V, rgb = Vector3.new, Color3.fromRGB
local Tool = {}

local SKINS = { Main = "rbxassetid://79196139066725", Blue = "rbxassetid://108345212750533", Ember = "rbxassetid://85416101297955" }
-- Pieces of light. Neon has no picture, so each gets one colour. HeartGlow keeps its picture.
local LIGHTS = { VentGlow = rgb(255, 112, 14), LavaA = rgb(255, 92, 10), Drops = rgb(72, 226, 236) }
-- The sheet of colours is shared, so a piece that wants a warmer look gets a wash over it.
-- Never a SurfaceAppearance: Studio uploads a texture pack for each new one.
local WASH = { Arch = V(1.02, 0.88, 0.72) }
-- Too small to see from far away: no longer drawn past this many studs.
local SMALL = { Starfish = 110, ConchA = 110, ConchB = 110, ScallopA = 110, ScallopB = 110, ScallopC = 110, Pearls = 100, Pebbles = 110, TuftA = 150, TuftB = 170, TuftC = 150, BoulderD = 170, AntlerD = 190, Anemone = 170,
	AntlerA = 330, AntlerB = 330, AntlerC = 330, PipesA = 330, PipesB = 260, PipesC = 330, TableA = 340, TableB = 340, TableC = 300, WallTable = 340,
	BoulderA = 330, BoulderB = 340, BoulderC = 300, Moss = 300, SailA = 330, SailB = 330, Brain = 260, VineA = 300, VineB = 300, CrystalsB = 340 }
local NO_SHADOW = { FarCliff = true, WeedA = true, WeedB = true, WeedC = true, TuftA = true, TuftB = true, TuftC = true, VineA = true, VineB = true, Drops = true, HeartGlow = true, VentGlow = true, LavaA = true }

-------------------------------------------------------------------- the kit
-- `scene` is what the importer made of Models/Heartbloom/ReefSet.glb.
function Tool.install(scene: Instance): number
	local old = ServerStorage:FindFirstChild("SeaEggReefKit")
	if old then
		old:Destroy()
	end
	local kit = Instance.new("Folder")
	kit.Name = "SeaEggReefKit"
	local n = 0
	for _, d in scene:GetDescendants() do
		if d:IsA("MeshPart") and not d.Name:find("^Swatch") then
			local p = d:Clone()
			-- The origin it was drawn round. The importer turns a file half round, and this turns it back: front is +Z again.
			p.PivotOffset = p.CFrame:ToObjectSpace(CFrame.Angles(0, math.pi, 0))
			-- Stairs stay whole. The rest may get simpler with distance.
			p.RenderFidelity = if p.Name:find("Cliff") or p.Name:find("Ledge") then Enum.RenderFidelity.Precise else Enum.RenderFidelity.Automatic
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
			p.Material, p.Color = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
			p.CastShadow = true
			if LIGHTS[p.Name] then
				p.Material, p.Color, p.TextureID = Enum.Material.Neon, LIGHTS[p.Name], ""
			end
			p.DoubleSided = p.Name:find("^Weed") ~= nil or p.Name:find("^Vine") ~= nil or p.Name:find("^Tuft") ~= nil or p.Name:find("^Sail") ~= nil or p.Name:find("^Scallop") ~= nil or p.Name:find("^WallTable") ~= nil or p.Name:find("^Clam") ~= nil or p.Name:find("^LavaA") ~= nil or p.Name:find("^HeartGlow") ~= nil or p.Name:find("^Starfish") ~= nil
			p.Parent = kit
			n += 1
		end
	end
	kit.Parent = ServerStorage
	return n
end

local root: Instance, group: Instance
local function folder(name: string): Instance
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = root
	group = f
	return f
end
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
local function floorAt(x: number, z: number): number
	ground.FilterDescendantsInstances = { workspace.Terrain, workspace.SeaEggSanctuary.Ground }
	local hit = workspace:Raycast(V(x, 100, z), V(0, -80, 0), ground)
	return if hit then hit.Position.Y else 60
end
Tool.floorAt = floorAt

local rng = Random.new(7)
local function dress(p: BasePart, name: string, skin: string?)
	if p:IsA("MeshPart") and p.TextureID ~= "" and skin and skin ~= "Main" then
		p.TextureID = SKINS[skin]
	end
	if NO_SHADOW[name] or (SMALL[name] and SMALL[name] < 200) then
		p.CastShadow = false
	end
	if SMALL[name] then
		p:SetAttribute("FarAt", SMALL[name])
		p:AddTag("SeaEggNear")
	end
end
-- Sets one piece down. Its name, skin and size stay on it, so it can be exchanged later.
local function make(name: string, at: CFrame, size: number, skin: string?): Instance?
	local kit = ServerStorage.SeaEggReefKit
	if kit:FindFirstChild(name .. "1") then -- a plant in three lengths
		local m = Instance.new("Model")
		m.Name = name
		for i = 1, 3 do
			local p = (kit:FindFirstChild(name .. i) :: BasePart):Clone()
			local joint = V(0, 0, 0)
			p.Size *= size
			p.PivotOffset = CFrame.new(p.PivotOffset.Position * size) * p.PivotOffset.Rotation
			p:PivotTo(at)
			if i > 1 then
				joint = V(0, -p.Size.Y / 2, 0)
			else
				joint = p.CFrame:PointToObjectSpace(at.Position)
			end
			p.Name = "Section" .. i
			p:SetAttribute("Joint", joint)
			dress(p, name, skin)
			p.Parent = m
		end
		m:SetAttribute("Phase", rng:NextNumber(0, 6))
		m:SetAttribute("Skin", skin)
		m:AddTag("SeaEggKelp")
		m.Parent = group
		return m
	end
	local template = kit:FindFirstChild(name)
	if not template then
		warn("No piece named " .. name)
		return nil
	end
	local piece = template:Clone()
	if WASH[name] and piece:IsA("MeshPart") then
		local plain = Instance.new("Part")
		plain.Name, plain.Size, plain.CFrame, plain.PivotOffset, plain.Color = name, piece.Size, piece.CFrame, piece.PivotOffset, piece.Color
		plain.Anchored, plain.CanCollide, plain.CanTouch, plain.CanQuery = true, false, false, false -- its box would fill the opening
		local shape = Instance.new("SpecialMesh")
		shape.MeshType, shape.MeshId, shape.TextureId = Enum.MeshType.FileMesh, piece.MeshId, piece.TextureID
		shape.Scale, shape.VertexColor = piece.Size * size / piece.MeshSize, WASH[name]
		shape.Parent = plain
		piece = plain
	end
	if piece:IsA("Model") then
		piece:ScaleTo(piece:GetScale() * size)
		piece:PivotTo(at)
		for _, p in piece:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
				dress(p, name, skin)
			end
		end
	else
		local p = piece :: BasePart
		p.Size *= size
		p.PivotOffset = CFrame.new(p.PivotOffset.Position * size) * p.PivotOffset.Rotation
		p:PivotTo(at)
		dress(p, name, skin)
	end
	piece:SetAttribute("Skin", skin)
	piece:SetAttribute("Size", size)
	piece.Parent = group
	return piece
end
-- On the sea floor at x, z. `turn` in degrees: 0 looks toward +Z, 90 toward +X. `up`: studs above the floor.
local function put(name: string, x: number, z: number, turn: number?, size: number?, skin: string?, up: number?): Instance?
	return make(name, CFrame.new(x, floorAt(x, z) + (up or 0), z) * CFrame.Angles(0, math.rad(turn or 0), 0), size or 1, skin)
end
-- BuildReefArt lays out the world now and borrows single pieces from here.
function Tool.into(model: Instance, parent: Instance)
	root, group = model, parent
end
function Tool.swap(name: string): number
	root = workspace.SeaEggHeartbloom
	local n = 0
	for _, old in root:GetDescendants() do
		if old.Name == name and old:GetAttribute("Size") and old:IsA("PVInstance") then
			group = old.Parent :: Instance
			make(name, old:GetPivot(), old:GetAttribute("Size") :: number, old:GetAttribute("Skin") :: string?)
			old:Destroy()
			n += 1
		end
	end
	return n
end
-- Something solid that nobody sees, where a diver could otherwise swim through stone.
local function solid(at: CFrame, size: Vector3)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = "Solid", size, at
	p.Anchored, p.CanTouch, p.CanQuery, p.CastShadow, p.Transparency = true, false, true, false, 1
	p.Parent = group
end

-------------------------------------------------------------------- gardens
local function pick(list: { any }): any
	return list[rng:NextInteger(1, #list)]
end
local function tree(x: number, y: number, z: number, size: number, skin: string?)
	local at = CFrame.new(x, y, z) * CFrame.Angles(0, rng:NextNumber(0, 6.3), 0)
	make("Sapling", at, size, skin)
	make("PuffB", at * CFrame.new(0, 12.5 * size, 0), size * 0.62, skin)
	for _, a in { 0.3, 2.4, 4.3 } do
		make("PuffC", at * CFrame.new(math.cos(a) * 6.6 * size, 11 * size, -math.sin(a) * 6.6 * size) * CFrame.Angles(0, a * 2, 0), size * 0.6, skin)
	end
end
-- What grows on the ledges. Low ledges near the eye have the broad corals, high ones the things that make an outline.
local LOW = { "TableA", "AntlerA", "PipesA", "TableB", "AntlerB", "PipesC", "WeedC", "AntlerC", "SailA", "TuftB", "Moss" }
local HIGH = { "AntlerB", "WeedA", "Tree", "TableA", "WeedA", "AntlerC", "Moss", "WeedB", "PipesA" }
-- A cliff with its corals. turn as in `put`. thick: the share of its ledges that something grows on.
local function cliff(name: string, x: number, z: number, turn: number, size: number, skin: string?, thick: number, up: number?)
	local at = CFrame.new(x, 60 + (up or -1), z) * CFrame.Angles(0, math.rad(turn), 0)
	make(name, at, size, skin)
	for _, ledge in Shape.Ledges[name] do
		if rng:NextNumber() > thick then
			continue
		end
		local high = ledge[2] * size
		local what = pick(if high < 20 then LOW else HIGH)
		local spot = at * CFrame.new(ledge[1] * size + rng:NextNumber(-1, 1), high - 0.3, ledge[3] * size + 1.2)
		if what == "Tree" then
			tree(spot.X, spot.Y, spot.Z, rng:NextNumber(0.9, 1.5), skin)
		else
			local tone = if skin == "Ember" then "Ember" elseif skin == "Blue" and rng:NextNumber() < 0.6 then "Blue" else nil
			make(what, spot * CFrame.Angles(0, rng:NextNumber(-0.7, 0.7), 0), rng:NextNumber(1.25, 1.9), tone)
			if rng:NextNumber() < 0.45 then
				make(pick({ "TuftB", "AntlerD", "PipesB", "TuftA", "Moss" }), spot * CFrame.new(rng:NextNumber(-3, 3), 0, 2), rng:NextNumber(1, 1.5), tone)
			end
		end
	end
end
-- Molten stone that runs down the stairs of a cliff, in the column of ledges at `column`.
local function lava(name: string, x: number, z: number, turn: number, size: number, column: number, up: number?)
	local at = CFrame.new(x, 60 + (up or -1), z) * CFrame.Angles(0, math.rad(turn), 0)
	local low, front, side = 0, nil :: number?, 0
	local function strip(c: CFrame, s: Vector3)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Material, p.Color = "Lava", s, at * c, Enum.Material.Neon, LIGHTS.LavaA
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Parent = group
	end
	for _, ledge in Shape.Ledges[name] do
		if ledge[1] == column then
			local high, face = ledge[2] * size, (ledge[3] + 4) * size
			local wide = 2.4 + rng:NextNumber(0, 1.2)
			if front then
				strip(CFrame.new(column * size + side, low + 0.1, (front + face) / 2), V(wide, 0.5, front - face + 0.6))
			end
			side = rng:NextNumber(-1.4, 1.4)
			strip(CFrame.new(column * size + side, (low + high) / 2, face + 0.45), V(wide, high - low + 0.5, 0.5))
			low, front = high, face
		end
	end
	if front then
		strip(CFrame.new(column * size + side, low + 0.1, front - 3), V(3, 0.5, 6.5))
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = rgb(255, 120, 40), 34, 1.4
		light.Parent = group:FindFirstChild("Lava")
	end
end
-- A giant clam. ReefEvents opens one now and then.
local function clam(x: number, z: number, turn: number, size: number)
	local m = Instance.new("Model")
	m.Name = "Clam"
	local home = group
	m.Parent = home
	group = m :: any
	put("ClamBase", x, z, turn, size, nil, 0.4)
	put("ClamLid", x, z, turn, size, nil, 0.4)
	group = home
	m.WorldPivot = CFrame.new(x, 62, z)
	m:AddTag("SeaEggClam")
end
-- A garden on the sand: one big thing, what leans against it, and small things round the edge. Each list is a recipe.
local RECIPES: { [string]: { { any } } } = {
	table = { { "TableBig", 0, 0, 1 }, { "BoulderB", 7, 5, 1 }, { "PipesA", -8, 5, 1.2 }, { "AntlerA", 11, 0, 1.1 }, { "TuftB", 5, 10, 1.2 }, { "AntlerD", -4, 9, 1.1 }, { "WeedC", -10, -3, 1.4 }, { "Starfish", 9, 11, 1 }, { "Pebbles", -7, 11, 1 } },
	antler = { { "TreeCoral", 0, 0, 0.85 }, { "BoulderA", -5, 4, 1 }, { "TableC", 6, 5, 1.4 }, { "PipesB", 2, 8, 1.2 }, { "TuftA", -8, 7, 1.2 }, { "AntlerC", 9, -2, 1 }, { "ScallopA", -3, 10, 1.2 }, { "WeedA", -9, -3, 1 } },
	pipes = { { "PipesBig", 0, 0, 0.8 }, { "BoulderC", 8, 5, 1.3 }, { "AntlerC", -8, 3, 1.2 }, { "TuftB", 3, 9, 1.2 }, { "PipesB", -5, 8, 1.1 }, { "SailA", 9, -2, 1.1 }, { "ConchB", 4, 12, 1 }, { "TableC", -10, -4, 1.5 } },
	low = { { "BoulderC", 0, 0, 1.1 }, { "AntlerD", 4, 3, 1.2 }, { "PipesB", -4, 2, 1 }, { "TuftA", 0, 5, 1.1 }, { "Anemone", 6, -1, 1 }, { "ScallopC", -3, 6, 1.1 } },
	weed = { { "WeedB", 0, 0, 1 }, { "WeedA", 5, 3, 1.2 }, { "WeedC", -4, 4, 1.4 }, { "BoulderD", 3, -4, 1.6 }, { "TuftC", 1, 7, 1.3 }, { "Brain", -6, -2, 1 } },
	ember = { { "TreeCoral", 0, 0, 0.8 }, { "SailA", 7, 4, 1.2 }, { "BoulderB", -6, 5, 1 }, { "PipesC", 4, 9, 0.9 }, { "TableB", -9, -1, 1.4 }, { "AntlerD", 0, 7, 1.2 }, { "ConchB", 8, 10, 1 }, { "Pebbles", -4, 11, 1.1 } },
	crystal = { { "CrystalsA", 0, 0, 1 }, { "CrystalsB", 6, 3, 1 }, { "AntlerC", -5, 4, 1 }, { "BoulderC", 5, -4, 1.2 }, { "PipesB", -2, 7, 1 }, { "TuftC", 3, 7, 1.1 }, { "ScallopC", -6, 8, 1.1 } },
}
Tool.Kept = {} :: { any } -- rings that stay open: { x, z, radius }
local function open(x: number, z: number, room: number): boolean
	for _, ring in Tool.Kept do
		if (Vector2.new(x, z) - Vector2.new(ring[1], ring[2])).Magnitude < ring[3] + room then
			return false
		end
	end
	return true
end
local BIG = { TableBig = 9, TreeCoral = 5, PipesBig = 6, CrystalsA = 3, BoulderB = 4, BoulderA = 3.5 }
local function garden(kind: string, x: number, z: number, turn: number, size: number?, skin: string?)
	local s, a = size or 1, math.rad(turn)
	for _, item in RECIPES[kind] do
		local ox, oz = item[2] * s, item[3] * s
		local px, pz = x + ox * math.cos(a) + oz * math.sin(a), z - ox * math.sin(a) + oz * math.cos(a)
		if open(px, pz, (BIG[item[1]] or 1.5) * s) then
			put(item[1], px, pz, turn + rng:NextNumber(-40, 40), item[4] * s * rng:NextNumber(0.92, 1.1), skin, -0.15)
		end
	end
end
Tool.garden, Tool.put, Tool.cliff, Tool.tree, Tool.make, Tool.solid, Tool.clam = garden, put, cliff, tree, make, solid, clam

-------------------------------------------------------------------- the world
function Tool.home()
	-- Both sides of the sanctuary, behind the walls nobody can pass.
	folder("HomeCliffs")
	local row = { { "CliffA", 6 }, { "CliffC", 68 }, { "CliffB", 130 }, { "CliffA", 200 }, { "CliffD", 254 }, { "CliffC", 300 }, { "CliffB", 362 }, { "CliffC", 424 }, { "CliffA", 486 } }
	for i, c in row do
		cliff(c[1], 226, c[2], -90, 1, nil, 0.42)
		cliff(row[#row + 1 - i][1], -226, 494 - c[2] + 6, 90, 1, nil, 0.42)
	end
	for i, x in { -186, -118, -56, 10, 76, 144, 200 } do
		cliff(({ "CliffB", "CliffC", "CliffA", "CliffC", "CliffB", "CliffC", "CliffA" })[i], x, -47, 0, 1, nil, 0.35)
	end
	task.wait()
	-- The way out: low ledges by the gate, higher to the sides, all turned toward home.
	folder("GateCliffs")
	for _, s in { -1, 1 } do
		cliff("LedgeA", s * 78, 540, 180, 1, nil, 0.45)
		cliff("CliffC", s * 126, 547, 180, if s < 0 then 0.8 else 1, nil, 0.45)
		cliff("CliffA", s * 184, 548, 180, 1, nil, 0.45)
	end
	task.wait()
	-- Far shapes in the haze.
	folder("FarCliffs")
	for i = 0, 5 do
		make("FarCliff", CFrame.new(300, 56, 20 + i * 116) * CFrame.Angles(0, -math.pi / 2, 0), 0.8 + 0.12 * (i % 3), "Blue")
		make("FarCliff", CFrame.new(-300, 56, 70 + i * 116) * CFrame.Angles(0, math.pi / 2, 0), 0.8 + 0.12 * ((i + 1) % 3), "Blue")
	end
	for i = -2, 2 do
		make("FarCliff", CFrame.new(i * 118, 54, -112) * CFrame.identity, 1 + 0.12 * (i % 2), "Blue")
		make("FarCliff", CFrame.new(i * 124, 54, 985 + 20 * math.abs(i)) * CFrame.Angles(0, math.pi, 0), 1.1 + 0.2 * (i % 2), "Blue")
	end
end

function Tool.heartbloom()
	local f = folder("Heartbloom")
	local base = CFrame.new(-124, 66, 582) * CFrame.Angles(0, math.rad(8), 0)
	local size = 1.1
	-- The tree looks both ways: one heart for home, one for the reef.
	make("HeartTrunk", base, size)
	for _, t in Shape.Tree do
		local at = base * CFrame.new(t[2] * size, t[3] * size, t[4] * size) * CFrame.Angles(0, t[6], 0)
		local p = make(t[1], at, t[5] * size)
		if t[1] == "HeartGlow" and p then
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Shadows = rgb(255, 214, 120), 40, 1.1, false
			light.Parent = p
		end
		if t[1]:find("^Puff") and p then
			p:AddTag("SeaEggSway") -- ReefEvents moves it
		end
	end
	f:SetAttribute("Base", base.Position)
	solid(base * CFrame.new(0, 24, 0), V(15, 56, 15))
	cliff("LedgeA", -124, 564, 180, 1.15, nil, 0.3)
	cliff("LedgeA", -124, 598, 0, 1.25, nil, 0.5)
	cliff("LedgeB", -98, 584, 90, 1.2, nil, 0.6)
	solid(CFrame.new(-124, 62, 582), V(58, 14, 50))
	-- Its smaller sister, across the lane.
	local at = CFrame.new(128, 68, 574)
	make("Sapling", at, 3.6)
	make("PuffA", at * CFrame.new(0, 48, 0), 1.1)
	for i, a in { 0.3, 2.4, 4.3 } do
		local p = at * CFrame.new(math.cos(a) * 25, 39 + i, -math.sin(a) * 25) * CFrame.Angles(0, a, 0)
		make("PuffB", p, 1.15)
		make("Drops", p * CFrame.new(3, -4, 0), 0.7)
	end
	cliff("LedgeA", 128, 588, 0, 1.2, nil, 0.5)
	cliff("LedgeB", 106, 574, -90, 1.2, nil, 0.6)
	solid(CFrame.new(130, 62, 576), V(50, 14, 48))
end

function Tool.arch()
	folder("StoneArch")
	local z, size = 624, 1.2
	local at = CFrame.new(-2, 59, z) * CFrame.Angles(0, math.rad(-4), 0)
	make("Arch", at, size)
	for _, s in { -1, 1 } do
		solid(at * CFrame.new(s * 27 * size, 14 * size, 0), V(19 * size, 32 * size, 16 * size))
		local function on(name, x, y, dz, turn, k)
			make(name, at * CFrame.new(s * x * size, y * size, dz * size) * CFrame.Angles(0, math.rad(turn), 0), k)
		end
		for _, side in { -1, 1 } do
			local t = if side > 0 then 0 else 180
			on("WallTable", 27, 17, side * 8.6, t, 1.5)
			on("Moss", 31, 6.4, side * 8, 20, 1)
			on("PipesA", 35, 5.5, side * 5, 0, 1)
			on("VineA", 17, 41, side * 5.6, t, 1.2)
			on("VineB", 5, 43, side * 5.8, t, 1)
		end
		on("Moss", 13, 47, 0, 0, 1.5)
		on("AntlerB", 24, 42, 0, 40 * s, 1.5)
		on("TableB", 21, 45, 2, 0, 1.4)
		on("Moss", 28, 32, 0, 0, 1.6)
	end
	solid(at * CFrame.new(0, 46 * size, 0), V(34 * size, 9 * size, 11 * size))
	for _, s in { -1, 1 } do
		solid(at * CFrame.new(s * 21 * size, 38 * size, 0) * CFrame.Angles(0, 0, math.rad(-45 * s)), V(16 * size, 9 * size, 11 * size))
	end
end

function Tool.reef()
	folder("ReefCliffs")
	-- Left of the way out is +X: the fire garden. Right is −X: the golden reef, then deep water.
	cliff("CliffB", 148, 634, -90, 1, "Blue", 0.45)
	-- The fire garden: black stairs close behind the nest, with molten stone running down them.
	cliff("CliffA", 126, 690, -90, 0.95, "Ember", 0.32)
	cliff("CliffD", 122, 734, -120, 0.75, "Ember", 0.3)
	cliff("LedgeA", 74, 730, 186, 0.95, "Ember", 0.35)
	cliff("LedgeB", 100, 658, -70, 1, "Ember", 0.4)
	-- Low black steps right round the back of the nest, in place of smooth spikes.
	for _, c in { { 97, 694, -78, 0.55 }, { 92, 712, -110, 0.6 }, { 62, 722, 170, 0.5 }, { 103, 664, -60, 0.6 } } do
		cliff("LedgeB", c[1], c[2], c[3], c[4], "Ember", 0.2)
	end
	for _, c in { { 104, 702, -90, 0.42 }, { 86, 722, -140, 0.36 }, { 106, 680, -80, 0.34 } } do
		cliff("CliffD", c[1], c[2], c[3], c[4], "Ember", 0.12)
		lava("CliffD", c[1], c[2], c[3], c[4], 0)
	end
	for _, l in { { "CliffA", 126, 690, -90, 0.95, -32 }, { "CliffA", 126, 690, -90, 0.95, -8 }, { "CliffA", 126, 690, -90, 0.95, 16 }, { "CliffD", 122, 734, -120, 0.75, 0 }, { "LedgeA", 74, 730, 186, 0.95, 6 } } do
		lava(l[1], l[2], l[3], l[4], l[5], l[6])
	end
	cliff("CliffB", 158, 786, -90, 1, "Blue", 0.45)
	cliff("CliffD", 128, 832, -130, 0.9, "Blue", 0.5)
	cliff("CliffA", -140, 652, 90, 0.95, nil, 0.45)
	cliff("CliffB", -134, 722, 90, 1, nil, 0.45)
	cliff("CliffC", -144, 790, 90, 1, "Blue", 0.45)
	cliff("CliffD", -122, 834, 130, 1, "Blue", 0.5)
	task.wait()
	for _, b in { { 148, 634, 72, 28 }, { 128, 690, 68, 32 }, { 124, 734, 32, 26 }, { 74, 730, 34, 14 }, { 158, 786, 72, 26 }, { -140, 652, 68, 30 }, { -134, 722, 72, 34 }, { -144, 790, 56, 30 } } do
		solid(CFrame.new(b[1], 72, b[2]), V(b[4], 30, b[3]))
	end
	-- Beyond the end of the reef: stairs of blue rock on both sides, open water between them.
	for _, s in { -1, 1 } do
		cliff("CliffB", s * 92, 872, 180, 1.1, "Blue", 0.4)
		cliff("CliffA", s * 152, 880, 180, 1.2, "Blue", 0.4)
		cliff("LedgeA", s * 46, 868, 180, 1.2, "Blue", 0.5)
	end
	folder("HangingReef")
	for i, h in { { "IslandA", 104, 134, 716, 0.9 }, { "IslandB", 60, 134, 744, 1 }, { "IslandB", -46, 128, 664, 1.1 }, { "IslandA", -30, 134, 812, 1 }, { "IslandB", 96, 128, 610, 1.1 } } do
		local at = CFrame.new(h[2], h[3], h[4]) * CFrame.Angles(0, i, 0)
		local size, big = h[5], h[1] == "IslandA"
		make(h[1], at, size)
		local w = if big then 11 else 5.5
		solid(at * CFrame.new(0, -4 * size, 0), V(w * 2 * size, (if big then 16 else 9) * size, w * 1.5 * size))
		make("AntlerB", at * CFrame.new(-w * 0.4, 5 * size, 1), 1.1)
		make("TableB", at * CFrame.new(w * 0.5, 3.4 * size, 2), 1.1)
		make("TuftB", at * CFrame.new(0, 4 * size, w * 0.5), 1.2)
		make("WeedC", at * CFrame.new(w * 0.2, 4.5 * size, -w * 0.4), 1.2)
		if big then
			tree(at.X, at.Y + 5.4 * size, at.Z - 2, 1.05)
		end
		for k = 0, 3 do
			local a = k * 1.7 + i
			make("VineB", at * CFrame.new(math.cos(a) * w * 0.9, -1, math.sin(a) * w * 0.7) * CFrame.Angles(0, a, 0), 0.9)
		end
	end
end

function Tool.gardens()
	folder("Gardens")
	-- The lane winds. Gardens stand on the outside of each bend, so there is always one ahead and never one in the way.
	for _, g in {
		{ "table", -58, 560, 20, 1.1 }, { "antler", 62, 566, -30, 1.1 }, { "low", -36, 552, 0, 1 }, { "low", 38, 548, 40, 1 },
		{ "pipes", 74, 604, -60, 1.2 }, { "table", -78, 616, 60, 1 }, { "low", 44, 590, 0, 1.1 }, { "antler", -50, 588, 30, 0.8 },
		{ "table", 56, 634, -50, 0.9 }, { "pipes", -60, 644, 60, 1.1 }, { "weed", -96, 640, 60, 1.2 }, { "weed", 100, 616, -60, 1.2 },
		{ "low", 24, 668, 20, 1 }, { "low", -24, 690, 0, 1 }, { "antler", 24, 712, -30, 0.8 }, { "table", 28, 748, -70, 0.9 },
		{ "pipes", -34, 764, 60, 0.9 }, { "weed", -72, 780, 70, 1.3 }, { "table", -84, 800, 60, 1.1, "Blue" }, { "crystal", -52, 812, 40, 1.2, "Blue" },
		{ "crystal", 28, 806, -30, 1.1, "Blue" }, { "antler", 116, 760, -90, 1, "Blue" }, { "crystal", 118, 800, -90, 1.3, "Blue" }, { "crystal", -8, 832, 180, 1.3, "Blue" },
		{ "table", -98, 690, 80, 1 }, { "pipes", -100, 748, 100, 1 }, { "antler", -92, 664, 60, 0.9 }, { "pipes", -30, 652, 80, 0.7 }, { "antler", -32, 734, 90, 0.7 }, { "table", -28, 792, 60, 0.7, "Blue" },
		{ "weed", 60, 838, 180, 1.4 }, { "weed", -88, 836, 160, 1.4 }, { "low", 0, 786, 90, 1, "Blue" },
	} do
		garden(g[1], g[2], g[3], g[4], g[5], g[6])
	end
	folder("FireGarden")
	for _, g in { { "table", 97, 668, -80, 0.9 }, { "ember", 36, 716, 120, 0.8 }, { "ember", 38, 650, 20, 0.8 }, { "ember", 72, 652, 0, 0.9 }, { "table", 28, 688, 80, 0.7 } } do
		garden(g[1], g[2], g[3], g[4], g[5], "Ember")
	end
	for _, v in { { 100, 706, 1 }, { 33, 700, 0.6 }, { 52, 652, 0.7 }, { 101, 677, 0.8 }, { 50, 722, 0.7 } } do
		if open(v[1], v[2], 6 * v[3]) then
			put("Vent", v[1], v[2], 0, v[3], "Ember")
			local glow = put("VentGlow", v[1], v[2], 0, v[3])
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = rgb(255, 130, 40), 26, 1.6
			light.Parent = glow
			solid(CFrame.new(v[1], 64, v[2]), V(11, 12, 11) * v[3])
		end
	end
	for _, c in { { -30, 574, 60, 1 }, { 30, 604, -70, 0.9 }, { -28, 676, 100, 1.1 }, { 30, 776, -60, 1 }, { -36, 800, 40, 0.9 }, { 24, 640, -110, 0.9 } } do
		clam(c[1], c[2], c[3], c[4])
	end
	for _, p in workspace.SeaEggHeartbloom:GetDescendants() do
		if p.Name:find("^Crystals") then
			p:AddTag("SeaEggCrystal")
		end
	end
	-- Small finds on the open sand.
	folder("SmallFinds")
	local NAMES = { "Starfish", "ScallopA", "ScallopB", "ConchA", "ConchB", "Pebbles", "Pearls", "ScallopC", "Pebbles", "BoulderD", "TuftA" }
	for i = 1, 90 do
		local x, z = rng:NextNumber(-88, 92), rng:NextNumber(536, 836)
		if open(x, z, 2) then
			put(NAMES[i % #NAMES + 1], x, z, rng:NextNumber(0, 360), rng:NextNumber(0.9, 1.5), nil, -0.05)
		end
	end
end

-- Round the plots, never inside one: BaseLayout says where animals may be put, and all of that stays bare.
function Tool.plots()
	folder("HomeGardens")
	for _, z in { 32, 149, 267, 385, 503 } do
		for _, s in { -1, 1 } do
			for k, d in { 200, 188 } do
				if k == 1 or z == 32 or z == 503 then
					garden("low", s * d, z, -90 * s, 0.75)
				end
			end
		end
	end
	for _, s in { -1, 1 } do
		garden("table", s * 172, 10, 0, 0.9)
		garden("pipes", s * 122, 4, 0, 0.8)
		garden("antler", s * 70, 0, 0, 0.8)
		garden("table", s * 60, 517, 180, 0.7)
		garden("pipes", s * 104, 516, 180, 0.7)
		garden("weed", s * 150, 514, 180, 0.9)
	end
	garden("low", 0, -16, 0, 1.1)
end

function Tool.build(keep: { any }?): string
	assert(not game:GetService("RunService"):IsRunning(), "Edit mode only")
	rng = Random.new(7)
	Tool.Kept = keep or Tool.Kept
	local old = workspace:FindFirstChild("SeaEggHeartbloom")
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "SeaEggHeartbloom"
	model.Parent = workspace
	root = model
	for _, step in { "home", "heartbloom", "arch", "reef", "gardens", "plots" } do
		Tool[step]()
		task.wait()
	end
	local n, t = 0, {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
			t[(d.Parent :: Instance).Name] = (t[(d.Parent :: Instance).Name] or 0) + 1
		end
	end
	return n .. " parts"
end
return Tool
