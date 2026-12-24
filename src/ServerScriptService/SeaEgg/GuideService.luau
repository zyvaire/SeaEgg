--!strict
-- How far a new player has come with the first steps. Other services say what really happened; a step is only ever ended by
-- that, never by a client. The one thing a client can ask is to be left alone. The step is saved with the profile, so nobody
-- sees the same step twice. Clients read it from the Player attribute GuideStep, which is gone when there is nothing to show.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local Config = require(shared:WaitForChild("GuideConfig"))

export type Saved = { version: number, step: number }
export type Moment = "Found" | "Stolen" | "Lost" | "Secured" | "Placed" | "Hatched" | "Settled" | "Collected" | "Visited"

-- [step] = what ends it, and which step comes then.
local NEXT: { { [string]: number } } = {
	{ Found = 2, Stolen = 3 },
	{ Stolen = 3 },
	{ Secured = 4, Lost = 2 },
	{ Placed = 5 },
	{ Hatched = 6 },
	{ Settled = 7 },
	{ Collected = 8 },
	{ Visited = Config.Done },
}

local GuideService = {}
local steps: { [Player]: number } = {}
local changed: { (player: Player) -> () } = {}

function GuideService.onChanged(listener: (player: Player) -> ())
	table.insert(changed, listener)
end

local function show(player: Player)
	local step = steps[player]
	player:SetAttribute("GuideStep", if step and step < Config.Done and Config.on() then step else nil)
end

local function go(player: Player, step: number)
	steps[player] = step
	show(player)
	for _, listener in changed do
		listener(player)
	end
end

function GuideService.happened(player: Player, what: Moment)
	local step = steps[player]
	local rule = if step then NEXT[step] else nil
	if rule and rule[what] and Config.on() then
		go(player, rule[what])
	end
end

------------------------------------------------------------------ saving
function GuideService.loaded(player: Player): boolean
	return steps[player] ~= nil
end

function GuideService.export(player: Player): Saved
	return { version = 1, step = steps[player] or Config.Done }
end

-- `items` are what the player owns now: a visit that ended halfway through a step goes on from what is really there.
function GuideService.import(player: Player, saved: Saved, items: { any })
	if steps[player] then
		return
	end
	local egg, loose, placed = false, false, false
	for _, item in items do
		egg = egg or item.kind == "Egg"
		loose = loose or (item.kind == "Creature" and not item.placed)
		placed = placed or (item.kind == "Creature" and item.placed)
	end
	local step = saved.step
	if step >= 3 and step <= 6 then
		step = if placed then 7 elseif loose then 6 elseif egg then 4 else 2
	end
	steps[player] = step
	show(player)
end

------------------------------------------------------------------ setup
function GuideService.start(remotes: Instance)
	local first: Vector3? = nil -- the nest nearest home, for the marker: it may not have streamed in on the client
	for _, anchor in CollectionService:GetTagged("SeaEggGuardian") do
		local at = (anchor :: Attachment).WorldPosition
		first = if not first or at.Z < first.Z then at else first
	end
	shared:SetAttribute("FirstNest", first)
	local skip = Instance.new("RemoteEvent")
	skip.Name = "SkipGuide"
	skip.Parent = remotes
	skip.OnServerEvent:Connect(function(player)
		if steps[player] and steps[player] < Config.Done then
			go(player, Config.Done)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		task.defer(function() -- the last save comes first
			steps[player] = nil
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			for player, step in steps do
				local character = if step == 1 then player.Character else nil
				if character then
					local at = character:GetPivot().Position
					for _, anchor in CollectionService:GetTagged("SeaEggGuardian") do
						if ((anchor :: Attachment).WorldPosition - at).Magnitude < Config.FoundWithin then
							GuideService.happened(player, "Found")
							break
						end
					end
				end
			end
		end
	end)
end

return GuideService
