--!strict
-- What placed creatures earn, and collecting it by swimming past. Nothing ticks per creature: earnings are worked
-- out from the time passed whenever someone needs them. One loop checks where owners are. Clients send nothing, so
-- there is no collect request to fake; they only hear about their own creatures.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("CurrencyConfig"))
local Items = require(shared:WaitForChild("Items"))
local PlacementRules = require(shared:WaitForChild("PlacementRules"))
local BaseService = require(script.Parent.BaseService)
local CreatureService = require(script.Parent.CreatureService)
local EconomyService = require(script.Parent.EconomyService)
local GuideService = require(script.Parent.GuideService)
local InventoryService = require(script.Parent.InventoryService)

type Earner = {
	rate: number, -- Shells per second
	banked: number, -- earned up to `since`
	since: number, -- server time
	x: number, -- from the middle of the gate, like Items.Placement
	z: number,
	radius: number,
	visited: boolean, -- the owner has collected or placed it and not swum away yet
}
type Ledger = {
	earners: { [string]: Earner },
	crumbs: { [string]: number }, -- left over by a creature now in the bag: part of a Shell, or what no wallet had room for
	queued: boolean,
}
export type Saved = { version: number, earned: { [string]: number } }

local CreatureIncomeService = {}
local ledgers: { [Player]: Ledger } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

-- The one place income is decided. Species, size and mutation come from config; new bonuses multiply in here.
function CreatureIncomeService.rateOf(creature: Items.Creature): number
	return Items.income(creature.species, creature.size, creature.mutation)
end

local function earned(earner: Earner, at: number): number
	return earner.banked + earner.rate * math.max(0, at - earner.since)
end

function CreatureIncomeService.totalRate(player: Player): number
	local total = 0
	local ledger = ledgers[player]
	for _, earner in if ledger then ledger.earners else {} do
		total += earner.rate
	end
	return total
end

-- Uncollected Shells of one creature, for other services and tests.
function CreatureIncomeService.earned(player: Player, id: string): number
	local ledger = ledgers[player]
	local earner = ledger and ledger.earners[id]
	return if earner then earned(earner, now()) else 0
end

local function report(player: Player)
	local ledger = ledgers[player]
	if not ledger or ledger.queued then
		return
	end
	ledger.queued = true
	task.defer(function() -- several changes in one step send one update
		ledger.queued = false
		if ledgers[player] ~= ledger then
			return
		end
		local list = {}
		for id, earner in ledger.earners do
			list[id] = { rate = earner.rate, banked = earner.banked, since = earner.since }
		end
		EconomyService.tell(player, "Income", { rate = CreatureIncomeService.totalRate(player), earners = list })
	end)
end

-- Takes the whole Shells out of a pile, up to `room`, and leaves the rest. Taken before it is paid, in one step, so the
-- same Shells can never be paid twice.
local function empty(earner: Earner, at: number, room: number): number
	local pile = earned(earner, at)
	local whole = math.min(math.floor(pile + 1e-6), room)
	earner.banked, earner.since = math.max(0, pile - whole), at
	return whole
end

------------------------------------------------------------------ placed, moved, picked up
local function onPlacement(player: Player, creature: Items.Creature, owned: boolean)
	local ledger = ledgers[player]
	if not ledger then
		return
	end
	local id, spot = creature.id, creature.placement
	local earner = ledger.earners[id]
	if creature.placed and spot and owned then
		if earner then -- moved: its pile stays
			earner.x, earner.z, earner.visited = spot.x, spot.z, true
		else
			ledger.earners[id] = {
				rate = CreatureIncomeService.rateOf(creature),
				banked = ledger.crumbs[id] or 0,
				since = now(),
				x = spot.x,
				z = spot.z,
				radius = Items.radius(creature),
				visited = true, -- putting it down beside you is not a visit
			}
			ledger.crumbs[id] = nil
		end
	elseif earner then
		ledger.earners[id] = nil
		local at = now()
		local amount = empty(earner, at, EconomyService.room(player))
		ledger.crumbs[id] = if owned then earner.banked else nil
		if amount > 0 then
			EconomyService.add(player, amount, { reason = "PickUp", at = at, from = { { id = id, amount = amount, kept = 0 } } })
		end
	end
	report(player)
end

------------------------------------------------------------------ collecting
local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then root else nil
end

local function check(player: Player, ledger: Ledger)
	if next(ledger.earners) == nil then
		return
	end
	local base = BaseService.getBase(player)
	local root = rootOf(player)
	if not base or base.owner ~= player or not root then
		return
	end
	local at = now()
	local x, z = PlacementRules.toLocal(CreatureService.origin(base), root.Position)
	local height = root.Position.Y - CreatureService.origin(base).Position.Y
	local from, total, room = {}, 0, EconomyService.room(player)
	for id, earner in ledger.earners do
		local reach = earner.radius + Config.Margin
		local away = math.sqrt((x - earner.x) ^ 2 + (z - earner.z) ^ 2)
		local slack = if earner.visited then Config.LeaveBy else 0
		local near = away <= reach + slack and height >= -Config.Below - slack and height <= Config.Above + slack
		if not near then
			earner.visited = false
		elseif not earner.visited then
			local amount = empty(earner, at, room - total)
			if amount > 0 then
				earner.visited = true
				total += amount
				table.insert(from, { id = id, amount = amount, kept = earner.banked })
			end
		end
	end
	if total > 0 then -- everything in reach at once is one payment and one message
		EconomyService.add(player, total, { reason = "Swim", at = at, from = from })
		GuideService.happened(player, "Collected")
	end
end

------------------------------------------------------------------ saving
function CreatureIncomeService.loaded(player: Player): boolean
	return ledgers[player] ~= nil
end

function CreatureIncomeService.export(player: Player, at: number): Saved
	local list = {}
	local ledger = ledgers[player]
	if ledger then
		for id, earner in ledger.earners do
			list[id] = earned(earner, at)
		end
		for id, crumb in ledger.crumbs do
			list[id] = crumb
		end
	end
	return { version = 1, earned = list }
end

-- Puts the placed creatures of a player who has just been loaded back to work, each with its own pile. `since` is the
-- moment up to which everything has been counted, so no second is paid twice. After InventoryService.import.
function CreatureIncomeService.import(player: Player, saved: Saved, since: number)
	if ledgers[player] then
		return
	end
	local ledger: Ledger = { earners = {}, crumbs = table.clone(saved.earned), queued = false }
	ledgers[player] = ledger
	for _, creature in CreatureService.placed(player) do
		onPlacement(player, creature, true)
		local earner = ledger.earners[creature.id]
		earner.since, earner.visited = since, false
	end
	report(player)
end

------------------------------------------------------------------ setup
function CreatureIncomeService.start()
	Players.PlayerRemoving:Connect(function(player)
		task.defer(function()
			ledgers[player] = nil
		end)
	end)
	InventoryService.onPlacement(onPlacement)
	EconomyService.onReady(report)
	task.spawn(function()
		while true do
			task.wait(Config.CheckEvery)
			for player, ledger in ledgers do
				check(player, ledger)
			end
		end
	end)
end

return CreatureIncomeService
