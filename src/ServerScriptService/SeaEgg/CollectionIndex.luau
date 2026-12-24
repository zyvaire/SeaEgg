--!strict
-- Which creatures a player has ever hatched, with which mutations. It outlives the creatures themselves, is saved with the
-- profile, and only the server writes it. Clients get a copy of their own.
local Players = game:GetService("Players")

local InventoryService = require(script.Parent.InventoryService)

type Found = { [string]: { [string]: boolean } } -- species, then mutation
export type Saved = { version: number, found: Found }

local CollectionIndex = {}
local books: { [Player]: Found } = {}
local remote: RemoteEvent

local function write(found: Found, species: string, mutation: string)
	local page = found[species] or {}
	found[species] = page
	page[mutation] = true
end

function CollectionIndex.push(player: Player)
	if books[player] and player.Parent == Players then
		remote:FireClient(player, books[player])
	end
end

-- Written the moment an egg hatches. `push` follows when the reveal is over, so the index never gives it away.
function CollectionIndex.record(player: Player, species: string, mutation: string)
	if books[player] then
		write(books[player], species, mutation)
	end
end

-- How many different species a player has ever hatched.
function CollectionIndex.kinds(player: Player): number
	local count = 0
	for _ in books[player] or {} do
		count += 1
	end
	return count
end

function CollectionIndex.export(player: Player): Saved
	local copy: Found = {}
	for species, page in books[player] or {} do
		copy[species] = table.clone(page)
	end
	return { version = 1, found = copy }
end

-- After InventoryService.import. Creatures owned since before there was an index are entered now.
function CollectionIndex.import(player: Player, saved: Saved)
	if books[player] then
		return
	end
	local found: Found = {}
	for species, page in saved.found do
		found[species] = table.clone(page)
	end
	for _, item in InventoryService.list(player) do
		if item.kind == "Creature" then
			write(found, item.species, item.mutation)
		end
	end
	books[player] = found
	CollectionIndex.push(player)
end

function CollectionIndex.start(remotes: Instance)
	remote = Instance.new("RemoteEvent")
	remote.Name = "Index"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(CollectionIndex.push) -- a client that has just started asks once
	Players.PlayerRemoving:Connect(function(player)
		task.defer(function() -- the last save comes first
			books[player] = nil
		end)
	end)
end

return CollectionIndex
