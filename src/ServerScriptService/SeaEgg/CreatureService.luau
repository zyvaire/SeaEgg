--!strict
-- Creatures living in bases. The server keeps one small invisible part per creature, holding what it is and where
-- it belongs. Each client draws the creature round that part and does all the swimming.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local ExoticConfig = require(shared:WaitForChild("ExoticConfig"))
local ExoticRoute = require(shared:WaitForChild("ExoticRoute"))
local Items = require(shared:WaitForChild("Items"))
local PlacementRules = require(shared:WaitForChild("PlacementRules"))
local BaseService = require(script.Parent.BaseService)
local InventoryService = require(script.Parent.InventoryService)

local CreatureService = {}
local parts: { [string]: BasePart } = {}

function CreatureService.origin(base: BaseService.Base): CFrame
	return (base.model:FindFirstChild("Origin") :: BasePart).CFrame
end

function CreatureService.placed(player: Player): { Items.Creature }
	local list = {}
	for _, item in InventoryService.list(player) do
		if item.kind == "Creature" and item.placed then
			table.insert(list, item)
		end
	end
	return list
end

-- The space taken by the creatures already living there.
function CreatureService.circles(player: Player): { PlacementRules.Circle }
	local circles = {}
	for _, creature in CreatureService.placed(player) do
		local spot = creature.placement :: Items.Placement
		table.insert(circles, { x = spot.x, z = spot.z, r = Items.radius(creature) })
	end
	return circles
end

-- The giants swimming in a player's reef now, for finding open water.
function CreatureService.swimmers(player: Player): { ExoticRoute.Swimmer }
	local list = {}
	for _, creature in CreatureService.placed(player) do
		local part = parts[creature.id]
		local berth = part and part:GetAttribute("Berth") :: number?
		if berth then
			table.insert(list, { species = creature.species, size = creature.size, berth = berth })
		end
	end
	return list
end

-- `berth` is where a giant swims (ExoticRoute). It keeps it until it is picked up or its owner leaves.
function CreatureService.show(base: BaseService.Base, creature: Items.Creature, berth: number?)
	local spot = creature.placement
	if not spot or parts[creature.id] then
		return
	end
	local part = Instance.new("Part")
	part.Name = "Creature"
	part.Size = Vector3.one
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.CFrame = PlacementRules.toWorld(CreatureService.origin(base), spot.x, spot.z, spot.yaw, 0)
	part:SetAttribute("ItemId", creature.id)
	part:SetAttribute("Species", creature.species)
	part:SetAttribute("Size", creature.size)
	part:SetAttribute("Mutation", creature.mutation)
	part:SetAttribute("Rarity", creature.rarity)
	part:SetAttribute("Weight", creature.weight)
	part:SetAttribute("Income", creature.income)
	part:SetAttribute("Owner", creature.owner)
	part:SetAttribute("Radius", Items.radius(creature))
	part:SetAttribute("X", spot.x)
	part:SetAttribute("Z", spot.z)
	if ExoticConfig.Kinds[creature.species] then
		part:SetAttribute("Berth", berth or 0)
	end
	part:AddTag("SeaEggCreature")
	parts[creature.id] = part
	part.Destroying:Once(function()
		parts[creature.id] = nil
	end)
	part.Parent = base.contents -- cleared by BaseService when the owner leaves
end

function CreatureService.hide(id: string)
	local part = parts[id]
	if part then
		part:Destroy()
	end
end

return CreatureService
