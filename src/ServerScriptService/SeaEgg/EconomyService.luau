--!strict
-- Every player's Shells. The only place a balance is stored or changed, always in whole Shells. Clients are told
-- their own balance and nobody else's, and can ask for nothing except a fresh copy.
-- This lasts for the server session; `export` and `import` are ready for saving in Task 11.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("CurrencyConfig"))

export type Saved = { version: number, shells: number }
type Listener = (player: Player) -> ()

local EconomyService = {}
local wallets: { [Player]: number } = {}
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

-- Runs when a player's screen is ready, so other services can send what belongs next to the balance.
function EconomyService.onReady(listener: Listener)
	table.insert(ready, listener)
end

------------------------------------------------------------------ saving, for later
function EconomyService.export(player: Player): Saved
	return { version = 1, shells = EconomyService.balance(player) }
end

-- For loading a player's own save before they play. Replaces the balance.
function EconomyService.import(player: Player, saved: Saved)
	local shells = whole(saved.shells)
	if wallets[player] and shells then
		wallets[player] = shells
		EconomyService.tell(player, "Balance", {})
	end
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
	local function onPlayer(player: Player)
		wallets[player] = wallets[player] or 0
	end
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(function(player)
		task.defer(function() -- other services finish with the player first
			wallets[player] = nil
			askedAt[player] = nil
		end)
	end)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
end

return EconomyService
