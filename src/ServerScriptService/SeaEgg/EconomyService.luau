--!strict
-- Every player's Shells. The only place a balance is stored or changed, always in whole Shells. Clients are told
-- their own balance and nobody else's, and can ask for nothing except a fresh copy.
-- A player has no wallet until PlayerDataService has imported their profile.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("CurrencyConfig"))

export type Saved = { version: number, shells: number, owed: number }
type Listener = (player: Player) -> ()

local EconomyService = {}
local wallets: { [Player]: number } = {}
local owed: { [Player]: number } = {} -- earned, but not in the wallet: part of a Shell, or more than fits
local ready: { Listener } = {}
local remote: RemoteEvent

local function whole(value: unknown): number?
	if type(value) ~= "number" or value ~= value or value < 0 or value == math.huge then
		return nil
	end
	return math.min(math.floor(value), Config.MaxBalance)
end

function EconomyService.balance(player: Player): number
	return wallets[player] or 0
end

function EconomyService.loaded(player: Player): boolean
	return wallets[player] ~= nil
end

-- How many Shells still fit. Whoever pays a pile out takes no more than this from it, so the rest is not lost.
function EconomyService.room(player: Player): number
	return if wallets[player] then Config.MaxBalance - wallets[player] else 0
end

-- Moves what is owed into the wallet as far as it fits. For loading, and for anything that later spends Shells.
function EconomyService.settle(player: Player)
	local whole = math.min(math.floor((owed[player] or 0) + 1e-6), EconomyService.room(player))
	if whole > 0 then
		owed[player] = math.max(0, owed[player] - whole)
		wallets[player] += whole
	end
end

-- Tells one player something about their own Shells. The balance always goes along.
function EconomyService.tell(player: Player, kind: string, detail: { [string]: any })
	if wallets[player] and player.Parent == Players then
		detail.balance = wallets[player]
		remote:FireClient(player, kind, detail)
	end
end

-- Adds whole Shells and returns how many really went in. `receipt` tells the owner's client what they were for.
function EconomyService.add(player: Player, amount: number, receipt: { [string]: any }?): number
	local extra = whole(amount)
	local before = wallets[player]
	if not before or not extra or extra == 0 then
		return 0
	end
	wallets[player] = math.min(before + extra, Config.MaxBalance)
	EconomyService.tell(player, if receipt then "Collect" else "Balance", receipt or {})
	return wallets[player] - before
end

-- Takes the whole price, or nothing at all. What was waiting for room in a full wallet moves in afterwards.
function EconomyService.spend(player: Player, price: number, what: string): boolean
	local cost = whole(price)
	local before = wallets[player]
	if not before or not cost or cost ~= price or cost <= 0 or before < cost then
		return false
	end
	wallets[player] = before - cost
	EconomyService.settle(player)
	EconomyService.tell(player, "Spend", { amount = cost, what = what })
	return true
end

-- Runs when a player's screen is ready, so other services can send what belongs next to the balance.
function EconomyService.onReady(listener: Listener)
	table.insert(ready, listener)
end

------------------------------------------------------------------ saving
function EconomyService.export(player: Player): Saved
	return { version = 1, shells = EconomyService.balance(player), owed = owed[player] or 0 }
end

-- Opens the wallet of a player who has just been loaded. Works once per visit.
function EconomyService.import(player: Player, saved: Saved)
	if wallets[player] then
		return
	end
	wallets[player] = whole(saved.shells) or 0
	owed[player] = math.max(0, saved.owed) + math.max(0, saved.shells - wallets[player])
	EconomyService.settle(player)
	EconomyService.tell(player, "Balance", {})
end

------------------------------------------------------------------ setup
function EconomyService.start(remotes: Instance)
	remote = Instance.new("RemoteEvent")
	remote.Name = "Shells"
	remote.Parent = remotes
	local askedAt: { [Player]: number } = {}
	remote.OnServerEvent:Connect(function(player, ask: unknown)
		if ask ~= "Ready" or os.clock() - (askedAt[player] or -10) < 1 then
			return
		end
		askedAt[player] = os.clock()
		EconomyService.tell(player, "Balance", {})
		for _, listener in ready do
			listener(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		task.defer(function() -- other services finish with the player first
			wallets[player] = nil
			owed[player] = nil
			askedAt[player] = nil
		end)
	end)
end

return EconomyService
