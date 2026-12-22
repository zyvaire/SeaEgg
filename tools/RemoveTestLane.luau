-- Paste into the Studio command bar (Edit mode) to remove the test lane and restore the
-- settings saved by BuildTestLane.luau. Leaves the swim scripts installed.
local Lighting = game:GetService("Lighting")
local StarterPlayer = game:GetService("StarterPlayer")
local saved = game:GetService("ServerStorage"):FindFirstChild("SeaEggOriginalSettings")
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
for _, instance in { workspace:FindFirstChild("SeaEggTestLane"), Lighting:FindFirstChild("SeaEggTint") } do
	instance:Destroy()
end
saved:Destroy()
print("Test lane removed and original settings restored")
