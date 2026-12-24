--!strict
-- Putting eggs and creatures down, and picking creatures up. The client only says which item and where; the
-- server checks who, where, how far and how often, using the same PlacementRules as the preview.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local ExoticConfig = require(shared:WaitForChild("ExoticConfig"))
local ExoticRoute = require(shared:WaitForChild("ExoticRoute"))
local Items = require(shared:WaitForChild("Items"))
local PlacementRules = require(shared:WaitForChild("PlacementRules"))
local ReefConfig = require(shared:WaitForChild("ReefConfig"))
local BaseService = require(script.Parent.BaseService)
local CreatureService = require(script.Parent.CreatureService)
local HatchService = require(script.Parent.HatchService)
local InventoryService = require(script.Parent.InventoryService)

local PlacementService = {}
local grounds: { [BaseService.Base]: PlacementRules.Ground } = {}
local actedAt: { [Player]: number } = {}

local function tooSoon(player: Player): boolean
	local now = os.clock()
	if now - (actedAt[player] or 0) < ReefConfig.ActionGap then
		return true
	end
	actedAt[player] = now
	return false
end

local function finite(value: unknown): boolean
	return type(value) == "number" and value == value and math.abs(value) < 1e5
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then root else nil
end

local function groundOf(base: BaseService.Base): PlacementRules.Ground
	local ground = grounds[base] or PlacementRules.survey(base.model)
	grounds[base] = ground
	return ground
end

------------------------------------------------------------------ coming back
-- Checks saved spots before anything else sees the items. Every reef has the same layout, so any will do for a player who
-- is still waiting for theirs. A creature whose spot no longer works goes to the bag, however full that is.
function PlacementService.settle(player: Player, items: { Items.Item })
	local base = BaseService.getBase(player) or BaseService.getBases()[1]
	local ground = groundOf(base)
	local circles: { PlacementRules.Circle } = {}
	local giants: { Items.Creature } = {}
	for _, item in items do
		if item.kind == "Creature" and item.placed then
			local spot = item.placement :: Items.Placement
			local radius = Items.radius(item)
			local free = PlacementRules.clearance(ground, spot.x, spot.z, circles)
			if free < radius - 0.05 or #circles >= ReefConfig.ActiveCreatures then
				item.placed, item.placement = false, nil
			else
				table.insert(circles, { x = spot.x, z = spot.z, r = radius })
				if ExoticConfig.Kinds[item.species] then
					table.insert(giants, item)
				end
			end
		end
	end
	local guests = {}
	for i, item in giants do
		guests[i] = { id = item.id, species = item.species, size = item.size, lane = (item.placement :: Items.Placement).lane }
	end
	local berths = ExoticRoute.assign(guests)
	for _, item in giants do
		local berth = berths[item.id]
		if berth then
			(item.placement :: Items.Placement).lane = berth
		else
			item.placed, item.placement = false, nil
		end
	end
end

-- Shows a player's placed creatures in their reef, whichever one it is this time. Safe to call again.
function PlacementService.restore(player: Player)
	local base = BaseService.getBase(player)
	if base then
		for _, creature in CreatureService.placed(player) do
			CreatureService.show(base, creature)
		end
	end
end

------------------------------------------------------------------ requests
-- Returns true, or false and a key of PlacementRules.Reasons (or nil when there is nothing useful to say).
function PlacementService.place(player: Player, id: unknown, x: unknown, z: unknown, yaw: unknown): (boolean, string?)
	if type(id) ~= "string" or not (finite(x) and finite(z) and finite(yaw)) or tooSoon(player) then
		return false, nil
	end
	local px, pz, turn = x :: number, z :: number, (yaw :: number) % 360
	local base = BaseService.getBase(player)
	local root = rootOf(player)
	local item = InventoryService.get(player, id)
	if not base or not root or not item or player:GetAttribute("CarriedEgg") then
		return false, nil
	elseif item.kind == "Creature" and item.placed then
		return false, nil
	end
	local origin = CreatureService.origin(base)
	local rx, rz = PlacementRules.toLocal(origin, root.Position)
	if math.abs(rx) > 62 or rz < -6 or rz > 152 then
		return false, "Outside"
	elseif math.sqrt((rx - px) ^ 2 + (rz - pz) ^ 2) > ReefConfig.PlaceReach + ReefConfig.ReachSlack then
		return false, "Far"
	end
	local free, why = PlacementRules.clearance(groundOf(base), px, pz, CreatureService.circles(player))
	if free < Items.radius(item) then
		return false, why
	end
	if item.kind == "Egg" then
		return HatchService.hatch(player, id, PlacementRules.toWorld(origin, px, pz, turn, 0)), nil
	elseif #CreatureService.placed(player) >= InventoryService.capacity(player) then
		return false, "Full"
	end
	local berth: number? = nil
	if ExoticConfig.Kinds[item.species] then
		berth = ExoticRoute.find(item.species, item.size, CreatureService.swimmers(player))
		if not berth then
			return false, "Water"
		end
	end
	InventoryService.setPlacement(player, id, { x = px, z = pz, yaw = turn, lane = berth })
	CreatureService.show(base, item)
	return true, nil
end

-- Returns a creature to the inventory and puts it in the owner's hands, ready to place again.
function PlacementService.pickUp(player: Player, id: unknown): (boolean, string?)
	if type(id) ~= "string" or tooSoon(player) then
		return false, nil
	end
	local base = BaseService.getBase(player)
	local root = rootOf(player)
	local item = InventoryService.get(player, id)
	if not base or not root or not item or item.kind ~= "Creature" or not item.placed or player:GetAttribute("CarriedEgg") then
		return false, nil
	end
	local spot = item.placement :: Items.Placement
	local rx, rz = PlacementRules.toLocal(CreatureService.origin(base), root.Position)
	-- The client's creature may have wandered from its spot, so its own reach is added.
	if math.sqrt((rx - spot.x) ^ 2 + (rz - spot.z) ^ 2) > ReefConfig.PickUpReach + ReefConfig.ReachSlack + 12 then
		return false, "Far"
	elseif not InventoryService.hasRoom(player) then
		return false, "Bag"
	end
	InventoryService.setPlacement(player, id, nil)
	CreatureService.hide(id)
	InventoryService.equip(player, id)
	return true, nil
end

function PlacementService.start(remotes: Instance)
	local place = Instance.new("RemoteFunction")
	place.Name = "PlaceItem"
	place.OnServerInvoke = PlacementService.place
	place.Parent = remotes
	local pick = Instance.new("RemoteFunction")
	pick.Name = "PickUpCreature"
	pick.OnServerInvoke = PlacementService.pickUp
	pick.Parent = remotes
	BaseService.onClaimed(function(_, player)
		PlacementService.restore(player) -- for a player who was loaded before a reef came free
	end)
	Players.PlayerRemoving:Connect(function(player)
		actedAt[player] = nil
	end)
end

return PlacementService
