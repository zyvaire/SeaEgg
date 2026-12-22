-- Edit-mode builder for ReplicatedStorage.SeaEgg.KingPuffer: the pristine King Puffer template, from
-- Models/KingPuffer/KingPuffer.glb uploaded to the kxcxine account. Its ten meshes stay separate, because
-- KingPufferPose moves each one. GuardianVisual clones it on each client; never place it in Workspace.
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ASSET_ID = 91902915124377
local WIDTH = 23 -- studs across the fins
local NAMES = { "Body", "Crest", "Quills", "FinL", "FinR", "Tail", "Eyes", "Frown", "Lids", "Roar" }
local SHADOWS = { Body = true, Tail = true, FinL = true, FinR = true }

return function()
	local loaded = InsertService:LoadAsset(ASSET_ID)
	for _, d in loaded:GetDescendants() do
		assert(not d:IsA("LuaSourceContainer"), "KingPuffer contains a script")
	end
	local model = Instance.new("Model")
	model.Name = "KingPuffer"
	model:SetAttribute("AssetId", ASSET_ID)
	for _, name in NAMES do
		local found
		for _, d in loaded:GetDescendants() do
			if d:IsA("MeshPart") and d.Name == name then
				assert(not found, "Two meshes named " .. name)
				found = d
			end
		end
		assert(found, "Missing mesh " .. name)
		assert(found.TextureID ~= "", name .. " has no texture")
		found.Anchored = true
		found.CanCollide = false
		found.CanTouch = false
		found.CanQuery = false
		found.CastShadow = SHADOWS[name] == true
		found.Material = Enum.Material.SmoothPlastic
		found.Parent = model
	end
	-- Uniform size, keeping every mesh's own centre.
	local left, right = model.FinL, model.FinR
	local across = math.abs(right.Position.X - left.Position.X) + (left.Size.X + right.Size.X) / 2
	local factor = WIDTH / across
	for _, part in model:GetChildren() do
		part.Size *= factor
		part.CFrame = part.CFrame.Rotation + part.Position * factor
	end
	model.PrimaryPart = model.Body
	loaded:Destroy()

	local home = ReplicatedStorage.SeaEgg
	local old = home:FindFirstChild("KingPuffer")
	if old then
		old:Destroy()
	end
	model.Parent = home
	return model
end
