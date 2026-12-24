--!strict
-- Putting eggs and creatures down, moving creatures, and picking them up. The client only says which item and where; the
-- server checks who, where, how far and how often, using the same PlacementRules as the preview.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local ExoticConfig = require(shared:WaitForChild("ExoticConfig"))
local ExoticRoute = require(shared:WaitForChild("ExoticRoute"))
local Items = require(shared:WaitForChild("Items"))
local PlacementRules = require(shared:WaitForChild("PlacementRules"))
local ReefCapacity = require(shared:WaitForChild("ReefCapacity"))
local ReefConfig = require(shared:WaitForChild("ReefConfig"))
local BaseService = require(script.Parent.BaseService)
local CreatureService = require(script.Parent.CreatureService)
local GuideService = require(script.Parent.GuideService)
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
-- `room` is how many may live there.
function PlacementService.settle(player: Player, items: { Items.Item }, room: number?)
	local base = BaseService.getBase(player) or BaseService.getBases()[1]
	local ground = groundOf(base)
	local circles: { PlacementRules.Circle } = {}
	local giants: { Items.Creature } = {}
	local most = room or ReefCapacity.limit()
	for _, item in items do
		if item.kind == "Creature" and item.placed then
			local spot = item.placement :: Items.Placement
			local body = PlacementRules.body("Creature", item.species, item.size, spot.x, spot.z, spot.yaw)
			local free = PlacementRules.clearance(ground, spot.x, spot.z, circles, body.dx, body.dz)
			if free < body.r - 0.05 or #circles >= most then
				item.placed, item.placement = false, nil
			else
				table.insert(circles, body)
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
-- Why a diver cannot reach that spot in this reef, or nil.
local function outOfReach(base: BaseService.Base, root: BasePart, x: number, z: number): string?
	local rx, rz = PlacementRules.toLocal(CreatureService.origin(base), root.Position)
	if math.abs(rx) > 62 or rz < -6 or rz > 152 then
		return "Outside"
	end
	return if math.sqrt((rx - x) ^ 2 + (rz - z) ^ 2) > ReefConfig.PlaceReach + ReefConfig.ReachSlack then "Far" else nil
end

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
	local far = outOfReach(base, root, px, pz)
	if far then
		return false, far
	end
	local body = PlacementRules.body(item.kind, item.species, item.size, px, pz, turn)
	local free, why = PlacementRules.clearance(groundOf(base), px, pz, CreatureService.circles(player), body.dx, body.dz)
	if free < body.r then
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
	GuideService.happened(player, "Settled")
	return true, nil
end

-- Another spot or another turn for a creature already living there. Until this succeeds nothing about it changes, so a player
-- who cancels or leaves halfway finds it where it was. A giant keeps its lane; only its mooring moves.
function PlacementService.move(player: Player, id: unknown, x: unknown, z: unknown, yaw: unknown): (boolean, string?)
	if type(id) ~= "string" or not (finite(x) and finite(z) and finite(yaw)) or tooSoon(player) then
		return false, nil
	end
	local px, pz, turn = x :: number, z :: number, (yaw :: number) % 360
	local base = BaseService.getBase(player)
	local root = rootOf(player)
	local item = InventoryService.get(player, id)
	if not base or not root or not item or item.kind ~= "Creature" or not item.placed or player:GetAttribute("CarriedEgg") then
		return false, nil
	end
	local far = outOfReach(base, root, px, pz)
	if far then
		return false, far
	end
	local body = PlacementRules.body("Creature", item.species, item.size, px, pz, turn)
	local free, why = PlacementRules.clearance(groundOf(base), px, pz, CreatureService.circles(player, id), body.dx, body.dz)
	if free < body.r then
		return false, why
	end
	InventoryService.setPlacement(player, id, { x = px, z = pz, yaw = turn, lane = (item.placement :: Items.Placement).lane })
	CreatureService.move(base, item)
	return true, nil
end

-- Returns a creature to the inventory and puts it in the owner's hands, ready to place again. With `store` it stays in the bag.
function PlacementService.pickUp(player: Player, id: unknown, store: unknown): (boolean, string?)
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
	-- One being stored was chosen from near by, but its owner may have swum on while looking for another spot.
	local reach = if store == true then ReefConfig.PlaceReach else ReefConfig.PickUpReach + 12
	if math.sqrt((rx - spot.x) ^ 2 + (rz - spot.z) ^ 2) > reach + ReefConfig.ReachSlack then
		return false, "Far"
	elseif not InventoryService.hasRoom(player) then
		return false, "Bag"
	end
	InventoryService.setPlacement(player, id, nil)
	CreatureService.hide(id)
	if store ~= true then
		InventoryService.equip(player, id)
	end
	return true, nil
end

function PlacementService.start(remotes: Instance)
	local place = Instance.new("RemoteFunction")
	place.Name = "PlaceItem"
	place.OnServerInvoke = PlacementService.place
	place.Parent = remotes
	local move = Instance.new("RemoteFunction")
	move.Name = "MoveCreature"
	move.OnServerInvoke = PlacementService.move
	move.Parent = remotes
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
