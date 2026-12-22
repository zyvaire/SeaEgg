-- Paste into the Studio command bar (Edit mode) to remove only the Task 01 test lane.
-- Lighting and other settings are left alone; RemoveSanctuary.luau restores the originals.
local lane = workspace:FindFirstChild("SeaEggTestLane")
if lane then
	lane:Destroy()
end
