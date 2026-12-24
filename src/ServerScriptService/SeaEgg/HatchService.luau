--!strict
-- Turns one egg into one creature. The egg leaves the inventory before anything is rolled, in the same step, so
-- no amount of repeated or simultaneous requests can hatch it twice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local ExoticConfig = require(shared:WaitForChild("ExoticConfig"))
local Items = require(shared:WaitForChild("Items"))
local ReefConfig = require(shared:WaitForChild("ReefConfig"))
local CollectionIndex = require(script.Parent.CollectionIndex)
local GuideService = require(script.Parent.GuideService)
local InventoryService = require(script.Parent.InventoryService)
local Rolls = require(script.Parent.Rolls)

local HatchService = {}
local events: RemoteEvent

function HatchService.hatch(player: Player, eggId: string, at: CFrame): boolean
	local held = InventoryService.get(player, eggId)
	if not held or held.kind ~= "Egg" then
		return false
	end
	local egg = InventoryService.take(player, eggId) :: Items.Egg
	local creature = Rolls.hatch(egg)
	InventoryService.add(player, creature, true)
	CollectionIndex.record(player, creature.species, creature.mutation)
	GuideService.happened(player, "Placed")
	events:FireAllClients("Hatch", {
		at = at,
		owner = player.UserId,
		egg = egg.egg,
		eggKey = egg.id, -- lets clients match the release despite replication order
		species = creature.species,
		size = creature.size,
		mutation = creature.mutation,
		rarity = creature.rarity,
		weight = creature.weight,
		income = creature.income,
	})
	local name = player.DisplayName
	local exotic = ExoticConfig.Kinds[creature.species]
	task.delay(if exotic then exotic.hatch.reveal else ReefConfig.HatchTime, function()
		InventoryService.reveal(player, creature.id)
		CollectionIndex.push(player)
		GuideService.happened(player, "Hatched")
		InventoryService.equip(player, creature.id) -- does nothing if they have picked up a wild egg meanwhile
		if Rolls.odds(egg.biome, creature) <= ReefConfig.AnnounceChance then
			events:FireAllClients("Announce", {
				who = name,
				what = `{if creature.size == "Normal" then "" else creature.size .. " "}{Items.creatureName(creature.species, creature.mutation)}`,
				mutation = creature.mutation,
			})
		end
	end)
	return true
end

function HatchService.start(eggEvents: RemoteEvent)
	events = eggEvents
end

return HatchService
