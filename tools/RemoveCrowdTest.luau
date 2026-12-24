-- Takes everything tools/CrowdTest.luau put in the place out again. Run in EDIT; the number left over has to be 0.
local simulator = game:GetService("StudioDeviceSimulatorService")
simulator:SetSimulatorControlAsync("Performance", "graphics-play-quality", "Automatic")
simulator:SetDeviceAsync("default")
simulator:StopSimulationAsync()
workspace:SetAttribute("SeaEggStore", nil)
for _, name in { "SeaEggForceEgg", "SeaEggForceSize", "SeaEggForceMutation" } do
	workspace:SetAttribute(name, nil)
end
local left = 0
for _, service in { game.ServerScriptService, game.StarterPlayer, game.ReplicatedStorage, game.ServerStorage, workspace, game.ReplicatedFirst, game.StarterGui } do
	for _, thing in service:GetDescendants() do
		if string.sub(thing.Name, 1, 3) == "ZZ_" then
			thing:Destroy()
		end
	end
	for _, thing in service:GetDescendants() do
		left += if string.sub(thing.Name, 1, 3) == "ZZ_" then 1 else 0
	end
end
return left .. " test pieces left"
