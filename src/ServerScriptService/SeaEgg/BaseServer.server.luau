--!strict
-- Server entry point for player bases, wild eggs, inventories, creatures, Shells and saving.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BasePreview = require(script.Parent.BasePreview)
local BaseService = require(script.Parent.BaseService)
local BaseSign = require(script.Parent.BaseSign)
local CollectionIndex = require(script.Parent.CollectionIndex)
local CreatureIncomeService = require(script.Parent.CreatureIncomeService)
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local GuideService = require(script.Parent.GuideService)
local HatchService = require(script.Parent.HatchService)
local InventoryService = require(script.Parent.InventoryService)
local PlacementService = require(script.Parent.PlacementService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local UpgradeService = require(script.Parent.UpgradeService)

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
	CollectionIndex.start(remotes)
	EconomyService.start(remotes)
	CreatureIncomeService.start()
	HatchService.start(EggService.start(sanctuary, remotes))
	PlacementService.start(remotes)
	UpgradeService.start(remotes)
	GuideService.start(remotes)
	remotes.Parent = ReplicatedStorage:WaitForChild("SeaEgg")
	PlayerDataService.start() -- last: it fills all of the above
else
	warn("SeaEggSanctuary is missing, so no bases were assigned")
end
