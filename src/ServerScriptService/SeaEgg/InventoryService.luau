--!strict
-- What every player owns: secured eggs, stored creatures and placed creatures. It belongs to the player, not the
-- character, so a reset loses nothing. A player is unknown here until PlayerDataService has imported their profile.
-- Clients only ever receive copies, and can only ask to equip, or to arrange their hotbar with what they own.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Items = require(shared:WaitForChild("Items"))
local ReefCapacity = require(shared:WaitForChild("ReefCapacity"))
local ReefConfig = require(shared:WaitForChild("ReefConfig"))
local HeldItem = require(script.Parent.HeldItem)

type Profile = {
	items: { [string]: Items.Item },
	order: { string }, -- oldest first
	secret: { [string]: boolean }, -- hatched, but still being revealed
	equipped: string?,
	hotbar: { string }, -- an item id per slot, as the player's screen last arranged it
	shown: Model?,
	capacity: number, -- creatures living in the base
	queued: boolean,
}
export type Saved = { version: number, items: { Items.Item }, hotbar: { string }? }

local InventoryService = {}
local profiles: { [Player]: Profile } = {}
local remote: RemoteEvent

-- Runs in the same step whenever a creature is placed, moved, picked up, or leaves the game while placed.
-- `owned` is false once the item no longer belongs to the player.
type Listener = (player: Player, creature: Items.Creature, owned: boolean) -> ()
local placing: { Listener } = {}
local changed: { (player: Player) -> () } = {}

function InventoryService.onPlacement(listener: Listener)
	table.insert(placing, listener)
end

-- Runs when a player gains, loses or moves an item.
function InventoryService.onChanged(listener: (player: Player) -> ())
	table.insert(changed, listener)
end

local function touched(player: Player)
	for _, listener in changed do
		listener(player)
	end
end

function InventoryService.loaded(player: Player): boolean
	return profiles[player] ~= nil
end

local function announce(player: Player, item: Items.Item, owned: boolean)
	if item.kind == "Creature" then
		for _, listener in placing do
			listener(player, item, owned)
		end
	end
end

local function push(player: Player)
	local profile = profiles[player]
	if not profile or profile.queued then
		return
	end
	profile.queued = true
	task.defer(function() -- several changes in one step send one update
		profile.queued = false
		if profiles[player] ~= profile or player.Parent ~= Players then
			return
		end
		local list = {}
		for _, id in profile.order do
			if not profile.secret[id] then
				table.insert(list, profile.items[id])
			end
		end
		remote:FireClient(player, {
			items = list,
			equipped = profile.equipped,
			hotbar = profile.hotbar, -- read once, when the screen starts
			slots = ReefConfig.InventorySlots,
			capacity = profile.capacity,
		})
	end)
end

local function inBag(item: Items.Item): boolean
	return item.kind == "Egg" or not item.placed
end

function InventoryService.get(player: Player, id: string): Items.Item?
	local profile = profiles[player]
	return if profile and not profile.secret[id] then profile.items[id] else nil
end

function InventoryService.list(player: Player): { Items.Item }
	local list = {}
	local profile = profiles[player]
	for _, id in if profile then profile.order else {} do
		table.insert(list, profile.items[id])
	end
	return list
end

function InventoryService.count(player: Player): number
	local total = 0
	for _, item in InventoryService.list(player) do
		total += if inBag(item) then 1 else 0
	end
	return total
end

function InventoryService.hasRoom(player: Player): boolean
	return profiles[player] ~= nil and InventoryService.count(player) < ReefConfig.InventorySlots
end

function InventoryService.capacity(player: Player): number
	local profile = profiles[player]
	return if profile then profile.capacity else 0
end

-- For UpgradeService. Creatures already living there stay, also when it is less than before.
function InventoryService.setCapacity(player: Player, capacity: number)
	local profile = profiles[player]
	if profile and profile.capacity ~= capacity then
		profile.capacity = capacity
		push(player)
	end
end

local function refreshHeld(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	if profile.shown then
		profile.shown:Destroy()
		profile.shown = nil
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local item = if profile.equipped then profile.items[profile.equipped] else nil
	if item and character and humanoid and humanoid.Health > 0 and character.Parent then
		profile.shown = HeldItem.attach(character, item, "HeldItem")
	end
end

-- Puts an owned item in the player's hands, or empties them. Refused while they carry a stolen egg.
function InventoryService.equip(player: Player, id: string?): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	if id then
		local item = InventoryService.get(player, id)
		if not item or not inBag(item) or player:GetAttribute("CarriedEgg") then
			return false
		end
	end
	if profile.equipped ~= id then
		profile.equipped = id
		refreshHeld(player)
	end
	push(player)
	return true
end

function InventoryService.add(player: Player, item: Items.Item, secret: boolean?): boolean
	local profile = profiles[player]
	if not profile or profile.items[item.id] then
		return false
	end
	item.owner = player.UserId
	profile.items[item.id] = item
	table.insert(profile.order, item.id)
	profile.secret[item.id] = secret or nil
	if item.kind == "Creature" and item.placed then
		announce(player, item, true)
	end
	touched(player)
	push(player)
	return true
end

-- Ends a hatch reveal: the owner may now see and use the item.
function InventoryService.reveal(player: Player, id: string)
	local profile = profiles[player]
	if profile and profile.secret[id] then
		profile.secret[id] = nil
		push(player)
	end
end

-- Takes an item away for good and returns it. A second call for the same id returns nil.
function InventoryService.take(player: Player, id: string): Items.Item?
	local item = InventoryService.get(player, id)
	if not item then
		return nil
	end
	local profile = profiles[player]
	profile.items[id] = nil
	table.remove(profile.order, table.find(profile.order, id) :: number)
	if profile.equipped == id then
		InventoryService.equip(player, nil)
	end
	if item.kind == "Creature" and item.placed then
		announce(player, item, false)
	end
	touched(player)
	push(player)
	return item
end

-- Moves a creature between the bag and the base. nil brings it back to the bag.
function InventoryService.setPlacement(player: Player, id: string, placement: Items.Placement?): boolean
	local item = InventoryService.get(player, id)
	if not item or item.kind ~= "Creature" then
		return false
	end
	item.placed = placement ~= nil
	item.placement = placement
	announce(player, item, true)
	if placement and profiles[player].equipped == id then
		InventoryService.equip(player, nil)
	end
	touched(player)
	push(player)
	return true
end

-- The slots as this player's screen shows them. Ids that are not in their bag are left out, so nothing is gained by
-- sending others.
local function arrange(player: Player, wanted: unknown)
	local profile = profiles[player]
	if not profile then
		return
	end
	local slots = Items.arrangement(wanted, ReefConfig.HotbarSlots, function(id)
		local item = InventoryService.get(player, id)
		return item ~= nil and inBag(item)
	end)
	if table.concat(slots, "\n") ~= table.concat(profile.hotbar, "\n") then
		profile.hotbar = slots
		touched(player)
	end
end

------------------------------------------------------------------ saving
function InventoryService.export(player: Player): Saved
	local list = {}
	for _, item in InventoryService.list(player) do
		local copy = table.clone(item) :: any
		copy.placement = if copy.placement then table.clone(copy.placement) else nil
		table.insert(list, copy)
	end
	local profile = profiles[player]
	local slots = Items.arrangement(profile and profile.hotbar, ReefConfig.HotbarSlots, function(id)
		local item = profile.items[id]
		return item ~= nil and inBag(item)
	end)
	return { version = 1, items = list, hotbar = slots }
end

-- Opens the inventory of a player who has just been loaded, with items ProfileSchema has checked. Works once per
-- visit. A bag with more than its slots is fine: everything stays, there is just no room for more.
function InventoryService.import(player: Player, saved: Saved)
	if profiles[player] then
		return
	end
	profiles[player] = {
		items = {},
		order = {},
		secret = {},
		equipped = nil,
		hotbar = {},
		shown = nil,
		capacity = ReefCapacity.of({}), -- UpgradeService raises it
		queued = false,
	}
	for _, item in saved.items do
		InventoryService.add(player, item)
	end
	profiles[player].hotbar = Items.arrangement(saved.hotbar, ReefConfig.HotbarSlots, function(id)
		local item = profiles[player].items[id]
		return item ~= nil and inBag(item)
	end)
	push(player)
end

------------------------------------------------------------------ setup
function InventoryService.start(remotes: Instance)
	remote = Instance.new("RemoteEvent")
	remote.Name = "Inventory"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(function(player, id: unknown, slots: unknown)
		if id == "Ready" then
			push(player)
		elseif id == "Arrange" then
			arrange(player, slots)
		elseif id == nil or type(id) == "string" then
			InventoryService.equip(player, id :: string?)
		end
	end)
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("UpperTorso", 10)
			task.wait() -- after the avatar has been assembled and scaled
			if player.Character == character then
				refreshHeld(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(function(player)
		task.defer(function() -- other services finish with the player first
			profiles[player] = nil
		end)
	end)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
end

return InventoryService
