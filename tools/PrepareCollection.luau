-- Edit-mode builder for ReplicatedStorage.SeaEgg.Models: the egg and creature templates that server and clients
-- copy, and the mutation skins. Needs ServerStorage.SeaEggAssets (PrepareAssets). When a new species is ready,
-- load its two models in PrepareAssets, add their names here, and set `finished` in CreatureConfig and EggConfig.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local EGGS = { "SunstripeEgg" }
local CREATURES = { "SunnyPuff" }
-- Uploaded from Models/Mutations, made by tools/MakeMutationTextures.ps1.
local OVERLAY = "rbxassetid://94522541062837"
local METAL = "rbxassetid://97173759469439"
local GLOW = "rbxassetid://116129884939919"
local SKINS = {
	Silver = { metal = true },
	Golden = { metal = true },
	Diamond = {},
	Rainbow = {},
	Abyssal = { glow = Color3.fromRGB(170, 80, 255) },
}

return function()
	local assets = assert(ServerStorage:FindFirstChild("SeaEggAssets"), "Run PrepareAssets first")
	local folder = Instance.new("Folder")
	folder.Name = "Models"
	for name, list in { Eggs = EGGS, Creatures = CREATURES } do
		local group = Instance.new("Folder")
		group.Name = name
		for _, model in list do
			assets[model]:Clone().Parent = group
		end
		group.Parent = folder
	end
	local mutations = Instance.new("Folder")
	mutations.Name = "Mutations"
	for name, skin in SKINS do
		local surface = Instance.new("SurfaceAppearance")
		surface.Name = name
		surface.AlphaMode = Enum.AlphaMode.Overlay -- the part's own colour shows where the overlay is clear
		surface.ColorMap = OVERLAY
		if skin.metal then
			surface.MetalnessMap = METAL
		end
		if skin.glow then
			surface.EmissiveMaskContent = Content.fromUri(GLOW)
			surface.EmissiveTint = skin.glow
			surface.EmissiveStrength = 2
		end
		surface.Parent = mutations
	end
	mutations.Parent = folder
	local shared = ReplicatedStorage:WaitForChild("SeaEgg")
	local old = shared:FindFirstChild("Models")
	if old then
		old:Destroy()
	end
	folder.Parent = shared
	return folder
end
