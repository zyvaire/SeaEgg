--!strict
-- Who owns which base. The server is the only writer; clients only see the results as attributes.
-- Other systems read bases from here, keep a base's objects in base.contents, and register
-- anything else that must be undone with BaseService.addCleanup.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("SeaEgg"):WaitForChild("BaseLayout"))

export type Base = {
	index: number,
	model: Model,
	spawn: SpawnLocation,
	stations: { [string]: Attachment },
	creatures: { Attachment },
	contents: Folder, -- emptied when the owner leaves
	owner: Player?,
	cleanup: { () -> () },
}
type Listener = (base: Base, player: Player) -> ()

local BaseService = {}

local bases: { Base } = {}
local baseOf: { [Player]: Base } = {}
local waiting: { Player } = {}
local lobbySpawn: SpawnLocation
local claimed: { Listener }, released: { Listener } = {}, {}

function BaseService.getBases(): { Base }
	return bases
end

function BaseService.getBase(player: Player): Base?
	return baseOf[player]
end

-- Runs after a base gets an owner.
function BaseService.onClaimed(listener: Listener)
	table.insert(claimed, listener)
end

-- Runs after an owner has left and the base is empty.
function BaseService.onReleased(listener: Listener)
	table.insert(released, listener)
end

-- Runs once, when the current owner leaves.
function BaseService.addCleanup(base: Base, callback: () -> ())
	table.insert(base.cleanup, callback)
end

local function notify(listeners: { Listener }, base: Base, player: Player)
	for _, listener in listeners do
		task.spawn(listener, base, player)
	end
end

local function claim(base: Base, player: Player)
	base.owner = player
	baseOf[player] = base
	base.spawn.Enabled = true
	player.RespawnLocation = base.spawn
	base.model:SetAttribute("OwnerUserId", player.UserId)
	player:SetAttribute("BaseMarkerAt", (base.model:GetPivot() * CFrame.new(Layout.Marker * Vector3.new(1, 1, -1))).Position)
	player:SetAttribute("BaseIndex", base.index)
	notify(claimed, base, player)
end

local function assign(player: Player)
	if baseOf[player] or table.find(waiting, player) or player.Parent ~= Players then
		return
	end
	for _, base in bases do
		if not base.owner then
			claim(base, player)
			return
		end
	end
	-- Full: they start in the lane, can visit every base, and get the next one that opens.
	table.insert(waiting, player)
	player.RespawnLocation = lobbySpawn
	player:SetAttribute("BaseIndex", 0)
end

local function release(player: Player)
	local place = table.find(waiting, player)
	if place then
		table.remove(waiting, place)
	end
	local base = baseOf[player]
	if not base then
		return
	end
	baseOf[player] = nil
	base.owner = nil
	base.spawn.Enabled = false
	base.model:SetAttribute("OwnerUserId", nil)
	local cleanup = base.cleanup
	base.cleanup = {}
	for _, callback in cleanup do
		task.spawn(callback)
	end
	base.contents:ClearAllChildren()
	notify(released, base, player)

	while #waiting > 0 and not base.owner do
		local nextPlayer = table.remove(waiting, 1) :: Player
		if nextPlayer.Parent == Players then
			claim(base, nextPlayer)
		end
	end
end

-- Covers a character that spawned before its base was assigned, which can happen at server start.
local function checkSpawn(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	task.wait()
	local base = baseOf[player]
	if not root or not base or player.Character ~= character then
		return
	end
	if (character:GetPivot().Position - base.spawn.Position).Magnitude > 40 then
		character:PivotTo(base.spawn.CFrame * CFrame.new(0, 3.6, 0))
	end
end

local function onPlayer(player: Player)
	assign(player)
	player.CharacterAdded:Connect(function(character)
		checkSpawn(player, character)
	end)
	if player.Character then
		task.spawn(checkSpawn, player, player.Character)
	end
end

function BaseService.start(sanctuary: Instance)
	assert(#bases == 0, "BaseService is already running")
	lobbySpawn = sanctuary:WaitForChild("Home"):WaitForChild("SanctuarySpawn") :: SpawnLocation
	local plots = sanctuary:WaitForChild("Plots"):GetChildren()
	table.sort(plots, function(a, b)
		return a.Name < b.Name
	end)
	for index, plot in plots do
		local origin = plot:FindFirstChild("Origin") :: BasePart
		local stations, creatures = {}, {}
		for name in Layout.Stations do
			stations[name] = origin:FindFirstChild(name .. "Anchor") :: Attachment
		end
		for i in Layout.Creatures do
			creatures[i] = origin:FindFirstChild("CreatureAnchor" .. i) :: Attachment
		end
		local contents = Instance.new("Folder")
		contents.Name = "Contents"
		contents.Parent = plot
		bases[index] = {
			index = index,
			model = plot :: Model,
			spawn = plot:FindFirstChild("BaseSpawn") :: SpawnLocation,
			stations = stations,
			creatures = creatures,
			contents = contents,
			owner = nil,
			cleanup = {},
		}
	end
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(release)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
end

return BaseService
