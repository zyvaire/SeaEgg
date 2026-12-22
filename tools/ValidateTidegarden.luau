--!strict
-- Studio command, Edit mode only. Checks the kit that InstallTidegarden built and changes nothing.
-- Returns a plain table: ok, problems (fix these), warnings (look at these), duplicates and models. The mesh and texture
-- ids in models are the record of which upload became which template.
local AssetService = game:GetService("AssetService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local V = Vector3.new

-- Written out again on purpose, from Models/Tidegarden/manifest.json and the GLB vertices, so that a slip in the
-- installer shows up here. Studs, nose at -Z, measured from the middle of the body.
type Piece = { name: string, size: Vector3, at: Vector3, triangles: number, top: Vector3? }
type Want = { name: string, size: Vector3, pieces: { Piece }, joint: Vector3? }

local function single(name: string, size: Vector3, triangles: number, topX: number, topZ: number): Want
	return { name = name, size = size, pieces = { { name = "Body", size = size, at = Vector3.zero, triangles = triangles, top = V(topX, 0, topZ) } } }
end

local WANT: { Want } = {
	{
		name = "BlueWhale",
		size = V(39.96, 16.56, 60),
		pieces = {
			{ name = "Body", size = V(39.96, 16.56, 52.8), at = Vector3.zero, triangles = 678, top = V(0, 0, 0.2227) },
			{ name = "Tail", size = V(24, 6.36, 10.5), at = V(0, 3.48, 28.35), triangles = 40 },
		},
		joint = V(0, 0.84, 24.12),
	},
	{
		name = "ReefShark",
		size = V(12.144, 8.928, 24),
		pieces = {
			{ name = "Body", size = V(12.144, 8.736, 20.16), at = Vector3.zero, triangles = 380 },
			{ name = "Tail", size = V(1.2, 7.896, 4.92), at = V(0, -0.612, 11.46), triangles = 24, top = V(0, 0, 0.5) },
		},
		joint = V(0, -1.608, 9.36),
	},
	single("ReefTang", V(0.561, 1.013, 1.66), 148, 0, -0.18),
	single("SunAngel", V(0.608, 2.16, 1.8), 148, 0, 0.311),
	single("FlashDart", V(0.45, 0.458, 1.33), 136, 0, 0.086),
	single("EmberShelf", V(9, 7, 6), 1168, -0.0713, 0.383),
	single("EmberKelp", V(3, 12, 3), 540, 0.0838, 0.0777),
	single("MoonCrystal", V(8, 12, 8), 900, 0.1603, 0.0704),
	single("GoldenCrown", V(22, 18, 14), 2458, 0.0132, 0.0752),
	single("TableCoral", V(18, 9, 18), 1492, 0.1595, 0.4103),
}
local FLAGS: { [string]: any } = {
	Anchored = true,
	CanCollide = false,
	CanTouch = false,
	CanQuery = false,
	CastShadow = false,
	DoubleSided = false,
	Transparency = 0,
}
local NOSE = { "-Z", "+X", "+Z", "-X" } -- where the nose points when a mesh still needs 0, 1, 2 or 3 quarter turns
local NEAR = 0.01 -- one percent

local problems: { string } = {}
local warnings: { string } = {}
local unread: { string } = {}
local meshSeen: { [string]: string } = {}
local parts: { Instance } = {}

local function numbers(v: Vector3): { number }
	local function short(n: number): number
		return math.round(n * 1000) / 1000
	end
	return { short(v.X), short(v.Y), short(v.Z) }
end

local function close(a: Vector3, b: Vector3): boolean
	local off = (a - b) / b
	return math.max(math.abs(off.X), math.abs(off.Y), math.abs(off.Z)) <= NEAR
end

-- Triangles, volume (below zero when the mesh is inside out) and the highest vertex in the mesh's own box.
type Shape = { triangles: number, volume: number, top: Vector3 }
local function measure(part: MeshPart): Shape?
	local ok, shape = pcall(function(): Shape
		local mesh = AssetService:CreateEditableMeshAsync(part.MeshContent)
		local spots: { [number]: Vector3 } = {}
		local best = V(0, -math.huge, 0)
		for _, id in mesh:GetVertices() do
			local at = mesh:GetPosition(id)
			spots[id] = at
			if at.Y > best.Y then
				best = at
			end
		end
		local faces, volume = mesh:GetFaces(), 0
		for _, face in faces do
			local corner = mesh:GetFaceVertices(face)
			volume += spots[corner[1]]:Dot(spots[corner[2]]:Cross(spots[corner[3]])) / 6
		end
		local top = (best - mesh:GetCenter()) / mesh:GetSize()
		mesh:Destroy()
		return { triangles = #faces, volume = volume, top = V(top.X, 0, top.Z) }
	end)
	return if ok then shape else nil
end

local function checkPiece(label: string, part: MeshPart, want: Piece, pivot: CFrame): { [string]: any }
	local before = #problems
	local function need(good: boolean, text: string)
		if not good then
			table.insert(problems, `{label}: {text}`)
		end
	end
	table.insert(parts, part)
	local frame = pivot:ToObjectSpace(part.CFrame)
	local turned = frame.Rotation * part.Size
	local size = V(math.abs(turned.X), math.abs(turned.Y), math.abs(turned.Z))
	need(close(size, want.size), `size {size}, should be {want.size}`)
	need((frame.Position - want.at).Magnitude < 0.05, `sits at {frame.Position}, should be {want.at}`)

	need(string.match(part.MeshId, "%d%d%d%d%d") ~= nil, `mesh is not uploaded ({part.MeshId})`)
	need(string.match(part.TextureID, "%d%d%d%d%d") ~= nil, `texture is not uploaded ({part.TextureID})`)
	need(meshSeen[part.MeshId] == nil, `same mesh as {meshSeen[part.MeshId]}`)
	meshSeen[part.MeshId] = label
	need(#part:GetChildren() == 0 and #part:GetTags() == 0, "carries children or tags")
	for flag, value in FLAGS do
		need((part :: any)[flag] == value, `{flag} is {(part :: any)[flag]}`)
	end

	local shape = measure(part)
	local facing = "not measured"
	if shape then
		need(shape.volume > 0, "is inside out, upload the corrected copy")
		if shape.triangles ~= want.triangles then
			table.insert(warnings, `{label}: {shape.triangles} triangles, the file has {want.triangles}`)
		end
		if want.top then
			facing = "unknown"
			for turn = 0, 3 do
				if (CFrame.Angles(0, turn * math.pi / 2, 0) * frame.Rotation * shape.top - want.top).Magnitude < 0.05 then
					facing = NOSE[turn + 1]
				end
			end
			need(facing == "-Z", `faces {facing}`)
		end
	else
		table.insert(unread, label)
	end
	return {
		name = part.Name,
		size = numbers(size),
		want = numbers(want.size),
		meshId = part.MeshId,
		textureId = part.TextureID,
		facing = facing,
		-- False when the turn is in the pivot. Code that writes CFrame must then apply PivotOffset.
		ownAxesMatch = (frame.LookVector - V(0, 0, -1)).Magnitude < 0.01,
		collision = part.CollisionFidelity.Name,
		detail = part.RenderFidelity.Name,
		ok = #problems == before,
	}
end

local function checkModel(want: Want, kit: Instance): { [string]: any }
	local before = #problems
	local result: { [string]: any } = { name = want.name, want = numbers(want.size), parts = {}, ok = false }
	local found: { Instance } = {}
	for _, item in kit:GetChildren() do
		if item.Name == want.name then
			table.insert(found, item)
		end
	end
	local model = found[1]
	if #found ~= 1 or not model:IsA("Model") then
		table.insert(problems, `{want.name}: {#found} templates with this name, needs 1 Model`)
		return result
	end
	if #model:GetDescendants() ~= #want.pieces then
		table.insert(problems, `{want.name}: holds {#model:GetDescendants()} things, should be {#want.pieces} meshes and nothing else`)
	end
	if not model.PrimaryPart or model.PrimaryPart.Name ~= "Body" then
		table.insert(problems, `{want.name}: PrimaryPart is not Body`)
	end

	local pivot = model:GetPivot()
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, piece in want.pieces do
		local part = model:FindFirstChild(piece.name)
		if part and part:IsA("MeshPart") then
			local row = checkPiece(`{want.name}.{piece.name}`, part, piece, pivot)
			table.insert(result.parts, row)
			if not row.ownAxesMatch then
				table.insert(warnings, `{want.name}.{piece.name}: turned through its pivot. Code that writes CFrame must apply PivotOffset`)
			end
			local at, half = pivot:PointToObjectSpace(part.Position), V(row.size[1], row.size[2], row.size[3]) / 2
			low, high = low:Min(at - half), high:Max(at + half)
		else
			table.insert(problems, `{want.name}: no MeshPart called {piece.name}`)
		end
	end
	if #result.parts > 0 then
		result.size = numbers(high - low)
		if not close(high - low, want.size) then
			table.insert(problems, `{want.name}: {high - low} overall, the manifest says {want.size}`)
		end
	end

	local joint = model:GetAttribute("Joint")
	if typeof(joint) == "Vector3" then
		result.joint = numbers(joint)
	end
	if want.joint then
		if typeof(joint) ~= "Vector3" or (joint - want.joint).Magnitude > 0.01 then
			table.insert(problems, `{want.name}: Joint is {joint}, should be {want.joint}`)
		end
	elseif joint ~= nil then
		table.insert(problems, `{want.name}: has a Joint but no tail`)
	end
	result.ok = #problems == before
	return result
end

------------------------------------------------------------------ one kit, and no strays
assert(not RunService:IsRunning(), "Stop Play first")
local shared = assert(ReplicatedStorage:FindFirstChild("SeaEgg"), "ReplicatedStorage.SeaEgg is missing")
local kit = shared:FindFirstChild("Tidegarden")
local known: { [string]: boolean } = {}
for _, want in WANT do
	known[want.name] = true
end

local duplicates: { string } = {}
for _, place in { "Workspace", "ReplicatedStorage", "ReplicatedFirst", "ServerStorage", "ServerScriptService", "StarterPlayer", "StarterGui", "StarterPack", "Lighting" } do
	for _, item in game:GetService(place :: any):GetDescendants() do
		local path = item:GetFullName()
		local allowed = string.find(path, "TidegardenImports", 1, true) or string.find(path, "TidegardenArchive", 1, true)
		local stray = known[item.Name] and item:IsA("Model") and item:FindFirstChild("Body") and not (kit and item:IsDescendantOf(kit))
		if not allowed and (stray or (item.Name == "Tidegarden" and item ~= kit)) then
			table.insert(duplicates, path)
			table.insert(problems, `another copy of the kit: {path}`)
		end
	end
end

local models: { any } = {}
if kit then
	for _, want in WANT do
		table.insert(models, checkModel(want, kit))
	end
	if #kit:GetChildren() ~= #WANT then
		table.insert(problems, `the kit holds {#kit:GetChildren()} things, should be {#WANT} templates`)
	end
	-- Downloads can fail for a moment, and this place has logged false texture failures. So these are only warnings.
	pcall(function()
		ContentProvider:PreloadAsync(parts, function(id: string, status: Enum.AssetFetchStatus)
			if status ~= Enum.AssetFetchStatus.Success then
				table.insert(warnings, `{id} did not load ({status.Name})`)
			end
		end)
	end)
else
	table.insert(problems, "ReplicatedStorage.SeaEgg.Tidegarden is missing, run InstallTidegarden")
end
if #unread > 0 then
	table.insert(warnings, `Studio would not let the script read these meshes, check facing and inside-out by eye: {table.concat(unread, ", ")}`)
end

for _, text in problems do
	warn("Tidegarden PROBLEM: " .. text)
end
for _, text in warnings do
	warn("Tidegarden warning: " .. text)
end
print(`Tidegarden check: {if #problems == 0 then "PASS" else "FAIL"}, {#models} templates, {#parts} meshes, {#problems} problems, {#warnings} warnings`)
return { ok = #problems == 0, problems = problems, warnings = warnings, duplicates = duplicates, models = models }
