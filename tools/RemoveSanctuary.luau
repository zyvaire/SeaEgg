-- Paste into the Studio command bar (Edit mode) to remove the sanctuary, the coral reef and restore the
-- original lighting and place settings. Also removes ReefAmbience and ReefDetail. The snapshot, kit, tools and swim scripts stay.
local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local saved = ServerStorage:FindFirstChild("SeaEggOriginalSettings")
assert(saved, "No saved settings found; nothing was changed")
for name, value in saved:GetAttributes() do
	local target, property = string.match(name, "^(%w+)_(%w+)$")
	local instance = if target == "Lighting" then Lighting
		elseif target == "StarterPlayer" then StarterPlayer
		elseif target == "BaseplateSpawn" then workspace:FindFirstChild("SpawnLocation")
		else Lighting:FindFirstChild(target)
	if instance then
		instance[property] = value
	end
end
for _, instance in { workspace:FindFirstChild("SeaEggSanctuary") or false, workspace:FindFirstChild("SeaEggCoralReef") or false, Lighting:FindFirstChild("SeaEggTint") or false, StarterPlayer.StarterPlayerScripts:FindFirstChild("ReefAmbience") or false, StarterPlayer.StarterPlayerScripts:FindFirstChild("ReefDetail") or false } do
	if instance then
		instance:Destroy()
	end
end
