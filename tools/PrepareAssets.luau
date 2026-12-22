-- Edit-mode builder for ServerStorage.SeaEggAssets: the owner's four reef kit GLBs, uploaded to the
-- kxcxine account. Each becomes a Model with one anchored, non-colliding MeshPart at its Studio size,
-- pivoted at floor centre. Run before BuildSanctuary. These are local copies, not linked packages.
local InsertService = game:GetService("InsertService")
local ServerStorage = game:GetService("ServerStorage")

-- scale = target size from Models/README.md divided by the source size.
local ASSETS = {
	ReefFence = { id = 113579656587541, scale = 8 / 7.2 }, -- 8 studs between post centres
	UpgradePad = { id = 139766192302755, scale = 5 / 3.44 }, -- 5 studs across
	SunnyPuff = { id = 102213305201433, scale = 4 / 4.306426 }, -- 4 studs wide
	SunstripeEgg = { id = 82113099587354, scale = 1 }, -- 3 studs high
}

return function()
	local folder = Instance.new("Folder")
	folder.Name = "SeaEggAssets"
	for name, spec in ASSETS do
		local loaded = InsertService:LoadAsset(spec.id)
		local mesh = assert(loaded:FindFirstChildWhichIsA("MeshPart", true), name .. " has no mesh")
		for _, d in loaded:GetDescendants() do
			assert(not d:IsA("LuaSourceContainer"), name .. " contains a script")
		end
		mesh.Name = name
		mesh.Size *= spec.scale
		mesh.Anchored = true
		mesh.CanCollide = false
		mesh.CanTouch = false
		mesh.CanQuery = false
		mesh.Material = Enum.Material.SmoothPlastic
		mesh.CFrame = CFrame.new(0, mesh.Size.Y / 2, 0)
		local model = Instance.new("Model")
		model.Name = name
		model:SetAttribute("AssetId", spec.id)
		mesh.Parent = model
		model.PrimaryPart = mesh
		mesh.PivotOffset = CFrame.new(0, -mesh.Size.Y / 2, 0)
		model.Parent = folder
		loaded:Destroy()
	end
	local old = ServerStorage:FindFirstChild("SeaEggAssets")
	if old then
		old:Destroy()
	end
	folder.Parent = ServerStorage
	return folder
end
