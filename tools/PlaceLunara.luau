-- Studio command, Edit mode only. Builds ReplicatedStorage.SeaEgg.LunaraModels from the three imports in
-- ServerStorage.LunaraImports, and puts one display stage in Plot08, the last plot to be given out. Safe to run again.
-- "remove" takes the stage away and leaves the models. The imports are never changed.
local CollectionService = game:GetService("CollectionService")
local shared = game.ReplicatedStorage.SeaEgg
-- Exact box of each mesh in the GLBs. An import that differs is reported, not stretched.
local SIZES = {
	Body = Vector3.new(9.8032, 7.2746, 11.541), LWing = Vector3.new(8.5496, 4.799, 9.8574), RWing = Vector3.new(8.5496, 4.799, 9.8574),
	LTip = Vector3.new(6.3559, 7.295, 6.2353), RTip = Vector3.new(6.3559, 7.295, 6.2353),
	Tail1 = Vector3.new(1.9598, 2.4244, 4.6751), Tail2 = Vector3.new(1.0187, 1.6586, 4.6325), Tail3 = Vector3.new(2.5038, 1.851, 5.595),
	MoonHalo = Vector3.new(10.8615, 9.4181, 1.42), Satellite = Vector3.new(1.6617, 2, 1.662),
}
-- Pictures from Models/Lunara/Textures. A client script may not set these maps, so the finished skins are stored here.
local SHEETS = {
	Normal = 118615054578257, Silver = 102286715604964, Golden = 117101597514638,
	Diamond = 112223872079130, Rainbow = 82985919151011, Abyssal = 108858117737990,
}
local GLOW, METAL, POLISH = 73388909463339, 77555097249510, 90627744441426
return function(mode: string?)
	local plot = workspace.SeaEggSanctuary.Plots.Plot08
	local old = plot:FindFirstChild("LunaraStage")
	if old then
		old:Destroy()
	end
	if mode == "remove" then
		return "stage removed"
	end
	local meshes: { [string]: MeshPart } = {} -- the importer names some models like the mesh inside them
	for _, item in game.ServerStorage.LunaraImports:GetDescendants() do
		if item:IsA("MeshPart") then
			meshes[item.Name] = item
		end
	end
	local models = Instance.new("Folder")
	models.Name = "LunaraModels"
	for name, size in SIZES do
		local found = meshes[name]
		assert(found, "missing " .. name)
		assert((found.Size - size).Magnitude < 0.01, name .. " has the wrong size: " .. tostring(found.Size))
		local part = found:Clone()
		part.Name = name
		part.CFrame = CFrame.identity
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.Parent = models
	end
	local skins = Instance.new("Folder")
	skins.Name = "Skins"
	for name, sheet in SHEETS do
		local skin = Instance.new("SurfaceAppearance")
		skin.Name = name
		skin.ColorMap = "rbxassetid://" .. sheet
		skin.EmissiveMaskContent = Content.fromAssetId(GLOW)
		if name == "Silver" or name == "Golden" then
			skin.MetalnessMap = "rbxassetid://" .. METAL
		end
		if name ~= "Normal" then
			skin.RoughnessMap = "rbxassetid://" .. POLISH
		end
		-- The rainbow plates are light and shade only, so the colour of each part shows through.
		skin.AlphaMode = if name == "Rainbow" then Enum.AlphaMode.Overlay else Enum.AlphaMode.Opaque
		if name == "Abyssal" then
			skin.Color = Color3.new(1, 0.92, 0.84) -- against the blue light of the sea
		end
		skin.Parent = skins
	end
	skins.Parent = models
	if shared:FindFirstChild("LunaraModels") then
		shared.LunaraModels:Destroy()
	end
	models.Parent = shared
	local stage = Instance.new("Part")
	stage.Name = "LunaraStage"
	stage.Size = Vector3.new(4, 0.2, 4)
	stage.Transparency = 1
	stage.Anchored = true
	stage.CanCollide, stage.CanTouch, stage.CanQuery, stage.CastShadow = false, false, false, false
	stage.CFrame = plot.Origin.CFrame * CFrame.new(0, 0, -66) * CFrame.Angles(0, math.pi, 0) -- facing the gate
	stage:SetAttribute("Width", 90)
	stage:SetAttribute("Look", "Abyssal")
	stage:SetAttribute("Path", "Hover")
	stage.Parent = plot
	CollectionService:AddTag(stage, "LunaraStage")
	return "ready"
end
