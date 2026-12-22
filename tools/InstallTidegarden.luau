--!strict
-- Studio command, Edit mode only. Builds ReplicatedStorage.SeaEgg.Tidegarden from the ten imported Tidegarden models.
-- Put each import in ServerStorage.TidegardenImports under its file name (BlueWhale, ReefShark ...), then run this.
--
-- An importer may nest or rename meshes, scale or stretch them, or turn them round. That is put right here: meshes are
-- recognised by their proportions, then get their exact size, place and facing. Whatever cannot be put right is listed,
-- and then nothing in the place changes. The imports themselves are never touched.
-- Safe to run again: the old kit moves to ServerStorage.TidegardenArchive. Scenery that is already placed keeps the old
-- meshes until PlaceTidegarden runs again. Run ValidateTidegarden afterwards.
local AssetService = game:GetService("AssetService")
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local V = Vector3.new

-- Uploaded model ids by name. An id here is loaded instead of the staged import, so the kit can be rebuilt later.
local MODEL_IDS: { [string]: number } = {}

type Piece = { name: string, size: Vector3, at: Vector3 }
type Spec = {
	name: string,
	pieces: { Piece }, -- in studs with the nose at -Z, measured from the middle of the body
	joint: Vector3?, -- where the tail bends
	top: Vector3?, -- where the highest vertex sits in the mesh's box, -0.5 to 0.5. Shows which way round it arrived
}

local function single(name: string, size: Vector3, topX: number, topZ: number): Spec
	return { name = name, pieces = { { name = "Body", size = size, at = Vector3.zero } }, top = V(topX, 0, topZ) }
end

-- Read from the vertices of the GLBs. The whale and the shark come first: their tails show how the importer turns things.
local SPECS: { Spec } = {
	{
		name = "BlueWhale",
		pieces = {
			{ name = "Body", size = V(39.96, 16.56, 52.8), at = Vector3.zero },
			{ name = "Tail", size = V(24, 6.36, 10.5), at = V(0, 3.48, 28.35) },
		},
		joint = V(0, 0.84, 24.12),
	},
	{
		name = "ReefShark",
		pieces = {
			{ name = "Body", size = V(12.144, 8.736, 20.16), at = Vector3.zero },
			{ name = "Tail", size = V(1.2, 7.896, 4.92), at = V(0, -0.612, 11.46) },
		},
		joint = V(0, -1.608, 9.36),
	},
	single("ReefTang", V(0.5611, 1.0126, 1.66), 0, -0.18),
	single("SunAngel", V(0.6084, 2.16, 1.8), 0, 0.311),
	single("FlashDart", V(0.4495, 0.4583, 1.33), 0, 0.086),
	single("EmberShelf", V(9, 7, 6), -0.0713, 0.383),
	single("EmberKelp", V(3, 12, 3), 0.0838, 0.0777),
	single("MoonCrystal", V(8, 12, 8), 0.1603, 0.0704),
	single("GoldenCrown", V(22, 18, 14), 0.0132, 0.0752),
	single("TableCoral", V(18, 9, 18), 0.1595, 0.4103),
}

local problems: { string } = {}
local notes: { string } = {}

------------------------------------------------------------------ recognising a mesh
-- 0 when a mesh has these proportions, at any scale. A quarter turn swaps X and Z, so both ways count.
local function misfit(mesh: MeshPart, size: Vector3): number
	-- MeshSize is the shape as modelled, Size may have been stretched since. MeshSize is 0 until the mesh has loaded.
	local own = if mesh.MeshSize.Magnitude > 0 then mesh.MeshSize else mesh.Size
	local function off(box: Vector3): number
		local ratio = box / size
		return math.max(ratio.X, ratio.Y, ratio.Z) / math.min(ratio.X, ratio.Y, ratio.Z) - 1
	end
	return math.min(off(own), off(V(own.Z, own.Y, own.X)))
end

local function quarters(turn: number): CFrame
	return CFrame.Angles(0, turn * math.pi / 2, 0)
end

-- The number of quarter turns that brings a point closest to where it belongs, and how far off it still is then.
local function nearestTurn(at: Vector3, want: Vector3): (number, number)
	local turn, gap = 0, math.huge
	for try = 0, 3 do
		local off = (quarters(try) * at - want).Magnitude
		if off < gap then
			turn, gap = try, off
		end
	end
	return turn, gap
end

-- Where the highest vertex sits in the mesh's own box. Nil when Studio does not let this script read meshes.
local function highest(mesh: MeshPart): Vector3?
	local ok, found = pcall(function(): Vector3
		local shape = AssetService:CreateEditableMeshAsync(mesh.MeshContent)
		local best = V(0, -math.huge, 0)
		for _, id in shape:GetVertices() do
			local at = shape:GetPosition(id)
			if at.Y > best.Y then
				best = at
			end
		end
		local place = (best - shape:GetCenter()) / shape:GetSize()
		shape:Destroy()
		return V(place.X, 0, place.Z)
	end)
	return if ok then found else nil
end

local function textureOf(mesh: MeshPart): string
	if mesh.TextureID ~= "" then
		return mesh.TextureID
	end
	local skin = mesh:FindFirstChildOfClass("SurfaceAppearance")
	return if skin then skin.ColorMap else ""
end

-- Meshes and images that only live in this Studio session have no asset number, and players would not see them.
local function isUploaded(id: string): boolean
	return string.match(id, "%d%d%d%d%d") ~= nil
end

------------------------------------------------------------------ building a template
local function findImport(name: string): Instance?
	local id = MODEL_IDS[name]
	if id then
		return InsertService:LoadAsset(id)
	end
	local folder = ServerStorage:FindFirstChild("TidegardenImports")
	local found: { Instance } = {}
	for _, item in if folder then folder:GetChildren() else {} do
		if item.Name == name then
			table.insert(found, item)
		end
	end
	if #found ~= 1 then
		table.insert(problems, `{name}: {#found} imports with this name in ServerStorage.TidegardenImports, needs 1`)
		return nil
	end
	return found[1]
end

local function dress(mesh: MeshPart, piece: Piece, turn: number, whole: boolean): MeshPart
	local part = mesh:Clone()
	part:ClearAllChildren()
	for name in part:GetAttributes() do
		part:SetAttribute(name, nil)
	end
	for _, tag in part:GetTags() do
		part:RemoveTag(tag)
	end
	part.Name = piece.name
	part.TextureID = textureOf(mesh)
	-- Plastic, not SmoothPlastic: the smooth one puts a grey shine on the whale and the fish.
	part.Material, part.Color, part.Transparency = Enum.Material.Plastic, Color3.new(1, 1, 1), 0
	part.DoubleSided = false -- every mesh is closed. Showing back faces brings out the far side of the kelp blades
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	pcall(function()
		part.CollisionFidelity = Enum.CollisionFidelity.Box -- nothing touches the kit, so keep its physics shape tiny
		-- Simplified on its own, a body or a tail can shrink away from the other and open the joint.
		part.RenderFidelity = if whole then Enum.RenderFidelity.Automatic else Enum.RenderFidelity.Precise
	end)
	local size = piece.size
	part.Size = if turn % 2 == 1 then V(size.Z, size.Y, size.X) else size
	-- The turn goes into the pivot, so GetPivot and PivotTo always mean nose at -Z.
	part.CFrame = CFrame.new(piece.at) * quarters(turn)
	part.PivotOffset = quarters(-turn)
	return part
end

local importTurn = 0
local function build(spec: Spec): Model?
	local source = findImport(spec.name)
	if not source then
		return nil
	end
	local meshes: { MeshPart } = {}
	if source:IsA("MeshPart") then
		table.insert(meshes, source)
	end
	for _, item in source:GetDescendants() do
		if item:IsA("MeshPart") then
			table.insert(meshes, item)
		end
	end
	if #meshes ~= #spec.pieces then
		local hint = if #meshes == 1 then ". Import it again with Merge Meshes off" else ""
		table.insert(problems, `{spec.name}: {#meshes} meshes, needs {#spec.pieces}{hint}`)
		return nil
	end

	local before = #problems
	local chosen: { MeshPart } = {}
	for i, piece in spec.pieces do
		table.sort(meshes, function(a, b)
			return misfit(a, piece.size) < misfit(b, piece.size)
		end)
		local mesh = table.remove(meshes, 1) :: MeshPart
		chosen[i] = mesh
		local label = `{spec.name}.{piece.name}`
		local off = misfit(mesh, piece.size)
		if off > 0.3 then
			table.insert(problems, `{label}: size {mesh.Size} does not have the proportions of {piece.size}. Wrong file, or World Up was not Top`)
		elseif off > 0.02 then
			table.insert(notes, `{label}: arrived stretched ({mesh.Size}), put back to {piece.size}`)
		end
		if not isUploaded(mesh.MeshId) then
			table.insert(problems, `{label}: the mesh is not uploaded ({mesh.MeshId})`)
		end
		if not isUploaded(textureOf(mesh)) then
			table.insert(problems, `{label}: no uploaded texture ({textureOf(mesh)})`)
		end
	end
	if #problems > before then
		return nil
	end

	local turn, gap = importTurn, 0
	if spec.top then
		local at = highest(chosen[1])
		if at then
			turn, gap = nearestTurn(at, spec.top)
		else
			table.insert(notes, `{spec.name}: Studio would not let the script read the mesh. Taken to face the same way as the whale and the shark, check it by eye`)
		end
	else
		local tail = chosen[1].CFrame:PointToObjectSpace(chosen[2].Position)
		turn, gap = nearestTurn(V(tail.X, 0, tail.Z).Unit, Vector3.zAxis)
		importTurn = turn
	end
	if gap > 0.05 then
		table.insert(problems, `{spec.name}: {if spec.top then "the highest point" else "the tail"} is not where it belongs. Is this the right file?`)
		return nil
	end
	if turn ~= 0 then
		table.insert(notes, `{spec.name}: arrived {turn * 90} degrees round. Its pivot is right, but code that writes CFrame instead of using PivotTo must apply PivotOffset`)
	end

	local model = Instance.new("Model")
	model.Name = spec.name
	for i, piece in spec.pieces do
		dress(chosen[i], piece, turn, #spec.pieces == 1).Parent = model
	end
	model.PrimaryPart = model:FindFirstChild("Body") :: BasePart
	model:SetAttribute("Joint", spec.joint)
	return model
end

------------------------------------------------------------------ all or nothing
assert(not RunService:IsRunning(), "Stop Play first")
local shared = assert(ReplicatedStorage:FindFirstChild("SeaEgg"), "ReplicatedStorage.SeaEgg is missing")
local kit = Instance.new("Folder")
kit.Name = "Tidegarden"
for _, spec in SPECS do
	local model = build(spec)
	if model then
		model.Parent = kit
	end
end
if #problems > 0 then
	kit:Destroy()
	error("Tidegarden was NOT installed, nothing changed:\n- " .. table.concat(problems, "\n- "), 0)
end

local archived = 0
for _, old in shared:GetChildren() do
	if old.Name == "Tidegarden" then
		local archive = ServerStorage:FindFirstChild("TidegardenArchive")
		if not archive then
			archive = Instance.new("Folder")
			archive.Name = "TidegardenArchive"
			archive.Parent = ServerStorage
		end
		archived += 1
		old.Name = `Kit {os.date("%Y-%m-%d %H.%M.%S")} no {archived}`
		old.Parent = archive
	end
end
kit.Parent = shared

for _, note in notes do
	warn("Tidegarden note: " .. note)
end
print(`Tidegarden installed: {#kit:GetChildren()} templates, {archived} old kits archived, {#notes} notes. Run ValidateTidegarden next.`)
return { installed = #kit:GetChildren(), archived = archived, notes = notes }
