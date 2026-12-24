--!strict
-- What each player has bought with Shells, and buying more. A client only says which upgrade it wants and which level it sees;
-- price, money, requirements, place and result are all decided here, in one step that never waits. So two quick requests can
-- buy one level at most once each, and Shells and level are always saved together.
-- Clients read their own levels from Player attributes: "Upgrade" followed by the id. While the trial is off there are none.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("UpgradeConfig"))
local ReefCapacity = require(shared:WaitForChild("ReefCapacity"))
local SwimConfig = require(shared:WaitForChild("SwimConfig"))
local BaseService = require(script.Parent.BaseService)
local BaseStations = require(script.Parent.BaseStations)
local CollectionIndex = require(script.Parent.CollectionIndex)
local EconomyService = require(script.Parent.EconomyService)
local GuideService = require(script.Parent.GuideService)
local InventoryService = require(script.Parent.InventoryService)

export type Saved = { version: number, levels: Config.Levels, spent: number }

local UpgradeService = {}
local books: { [Player]: Saved } = {}
local askedAt: { [Player]: number } = {}
local changed: { (player: Player) -> () } = {}

-- Runs after a purchase.
function UpgradeService.onChanged(listener: (player: Player) -> ())
	table.insert(changed, listener)
end

function UpgradeService.loaded(player: Player): boolean
	return books[player] ~= nil
end

function UpgradeService.levels(player: Player): Config.Levels
	return if books[player] then books[player].levels else {}
end

-- Times the normal swimming speed with a stolen egg of this size. `before` is the diver's speed with empty hands.
function UpgradeService.carry(player: Player, before: number, size: string, penalty: number): number
	return if Config.on() then Config.carry(UpgradeService.levels(player), size, penalty) else before * (1 - penalty)
end

local function apply(player: Player)
	local levels = UpgradeService.levels(player)
	local on = Config.on()
	for id in Config.Upgrades do
		player:SetAttribute("Upgrade" .. id, if on then Config.level(id, levels) else nil)
	end
	InventoryService.setCapacity(player, ReefCapacity.of(levels))
	local speed = if on then Config.swim(levels) else 1
	player:SetAttribute(SwimConfig.MultiplierAttribute, if speed ~= 1 then speed else nil)
end

-- Returns true and the new level, or false, why not, and how many Shells are missing if that is the reason.
function UpgradeService.buy(player: Player, id: unknown, seen: unknown): (boolean, (string | number)?, number?)
	local book = books[player]
	if not Config.on() or not book or type(id) ~= "string" or type(seen) ~= "number" then
		return false, "Closed"
	end
	local upgrade = Config.Upgrades[id]
	if not upgrade then
		return false, "Closed"
	end
	local now = os.clock()
	if now - (askedAt[player] or -10) < Config.BuyGap then
		return false, "Wait"
	end
	askedAt[player] = now
	local level = Config.level(id, book.levels)
	if seen ~= level then
		return false, "Changed" -- they pressed for a level they already have
	elseif player:GetAttribute("CarriedEgg") then
		return false, "Hands"
	end
	local base = BaseService.getBase(player)
	if not base then
		return false, "Far"
	end
	local near, why = BaseStations.canUse(player, base, upgrade.station)
	if not near then
		return false, if why == "TooFar" then "Far" else "Closed"
	end
	local price = Config.price(id, level)
	if not price then
		return false, "Max"
	elseif Config.lacking(id, book.levels, CollectionIndex.kinds(player)) then
		return false, "Locked"
	elseif not EconomyService.spend(player, price, id) then
		return false, "Short", price - EconomyService.balance(player)
	end
	book.levels[id] = level + 1
	book.spent += price
	apply(player)
	for _, listener in changed do
		listener(player)
	end
	return true, level + 1
end

------------------------------------------------------------------ saving
function UpgradeService.export(player: Player): Saved
	local book = books[player]
	return { version = Config.Version, levels = table.clone(book.levels), spent = book.spent }
end

-- After InventoryService.import. Works once per visit. Levels this version cannot use are kept as they were saved.
function UpgradeService.import(player: Player, saved: Saved)
	if books[player] then
		return
	end
	books[player] = { version = saved.version, levels = table.clone(saved.levels), spent = saved.spent }
	apply(player)
end

------------------------------------------------------------------ setup
function UpgradeService.start(remotes: Instance)
	local buy = Instance.new("RemoteFunction")
	buy.Name = "BuyUpgrade"
	buy.OnServerInvoke = UpgradeService.buy
	buy.Parent = remotes
	local visit = Instance.new("RemoteEvent")
	visit.Name = "VisitStation"
	visit.Parent = remotes
	visit.OnServerEvent:Connect(function(player, station: unknown)
		local base = BaseService.getBase(player)
		if Config.on() and base and type(station) == "string" and BaseStations.canUse(player, base, station) then
			GuideService.happened(player, "Visited")
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		task.defer(function() -- the last save comes first
			books[player] = nil
			askedAt[player] = nil
		end)
	end)
end

return UpgradeService
