--!strict
-- Server entry point for player bases, wild eggs, inventories, creatures and Shells.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BasePreview = require(script.Parent.BasePreview)
local BaseService = require(script.Parent.BaseService)
local BaseSign = require(script.Parent.BaseSign)
local CreatureIncomeService = require(script.Parent.CreatureIncomeService)
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local HatchService = require(script.Parent.HatchService)
local InventoryService = require(script.Parent.InventoryService)
local PlacementService = require(script.Parent.PlacementService)

local sanctuary = workspace:FindFirstChild("SeaEggSanctuary")
if sanctuary then
	local remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	BaseService.start(sanctuary)
	if workspace:GetAttribute("SeaEggPreview") == true then
		BasePreview.start()
	end
	BaseSign.start()
	InventoryService.start(remotes)
	EconomyService.start(remotes)
	CreatureIncomeService.start()
	HatchService.start(EggService.start(sanctuary, remotes))
	PlacementService.start(remotes)
	remotes.Parent = ReplicatedStorage:WaitForChild("SeaEgg")
else
	warn("SeaEggSanctuary is missing, so no bases were assigned")
end
