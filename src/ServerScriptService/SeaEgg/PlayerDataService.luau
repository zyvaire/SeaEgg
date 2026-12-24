--!strict
-- One player's visit from joining to leaving: load the profile, hand each service its part, save now and then, and
-- save and give the record up at the end. The services keep the live values; this only collects and stores them.
-- Nobody can own, earn, steal or place anything before their profile is in, because the services do not know them yet.
-- Clients send nothing here. They see the attributes DataReady and DataState on their Player.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local ReefCapacity = require(game:GetService("ReplicatedStorage"):WaitForChild("SeaEgg"):WaitForChild("ReefCapacity"))
local BaseService = require(script.Parent.BaseService)
local CollectionIndex = require(script.Parent.CollectionIndex)
local Config = require(script.Parent.DataConfig)
local CreatureIncomeService = require(script.Parent.CreatureIncomeService)
local EconomyService = require(script.Parent.EconomyService)
local GuideService = require(script.Parent.GuideService)
local InventoryService = require(script.Parent.InventoryService)
local PlacementService = require(script.Parent.PlacementService)
local ProfileSchema = require(script.Parent.ProfileSchema)
local ProfileStore = require(script.Parent.ProfileStore)
local StoreAdapters = require(script.Parent.StoreAdapters)
local UpgradeService = require(script.Parent.UpgradeService)

type Welcome = { amount: number, away: number, share: number, limit: number? }
type Visit = {
	player: Player,
	session: ProfileStore.Session,
	state: "Loading" | "Playing" | "Over",
	data: ProfileSchema.Data?, -- as loaded; keeps the parts no service looks after yet
	changed: boolean, -- gained, lost or moved an item since the last save
	shells: number, -- at the last save
	savedAt: number,
	nextAt: number,
	saving: boolean,
	welcome: Welcome?,
}

local PlayerDataService = {}
local visits: { [Player]: Visit } = {}
local asked: { [Player]: boolean } = {} -- players whose screen is ready, which can be before their visit begins
local store: ProfileStore.Store
local leaving = 0 -- visits still being closed
local deadline = math.huge -- when a server that is shutting down must be done

local KICK = {
	Failed = "We couldn't load your reef safely, so we didn't let you start without it. Nothing was lost. Please try again in a minute.",
	Locked = "Your last visit is still being saved. Nothing was lost. Please try again in a few minutes.",
	Newer = "This server is running an older version of the game. Please join again to get the new one.",
	Corrupt = "Something is wrong with your saved reef, so we left it untouched. Please contact the creator of the game.",
	Lost = "Your reef was opened on another server, so this visit has ended.",
}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function outOfTime(): boolean
	return os.clock() > deadline
end

-- Everything worth keeping, taken in one step so items, Shells and earnings always belong together. nil when the
-- services no longer know the player, so an empty profile can never be written over a full one.
local function snapshot(visit: Visit): ProfileSchema.Data?
	local player, before = visit.player, visit.data
	if not before or not InventoryService.loaded(player) or not EconomyService.loaded(player) or not CreatureIncomeService.loaded(player) or not UpgradeService.loaded(player) or not GuideService.loaded(player) then
		return nil
	end
	local at = now()
	local data = ProfileSchema.copy(before)
	for section, saved in {
		inventory = InventoryService.export(player) :: any,
		economy = EconomyService.export(player) :: any,
		income = CreatureIncomeService.export(player, at) :: any,
		index = CollectionIndex.export(player) :: any,
		upgrades = UpgradeService.export(player) :: any,
		guide = GuideService.export(player) :: any,
	} do
		for key, value in saved do
			data[section][key] = value
		end
	end
	data.accounted = at
	return data
end

local function finish(visit: Visit, why: string)
	if visit.player.Parent == Players then
		visit.player:Kick((KICK :: any)[why])
	end
end

local function save(visit: Visit): boolean
	local at = now()
	local idle = not visit.changed and visit.shells == EconomyService.balance(visit.player) and CreatureIncomeService.totalRate(visit.player) == 0
	local data = if idle then nil else snapshot(visit)
	visit.nextAt = at + Config.AutoSave * (0.9 + 0.2 * math.random())
	if idle then
		if at - visit.session.renewed < Config.LockExpiry / 2 then
			return true
		end
	elseif not data then
		return false
	else
		visit.changed, visit.shells = false, data.economy.shells
	end
	visit.saving, visit.savedAt = true, at
	local ok, why = store.save(visit.session, data, false, function()
		return visit.state == "Over" -- the last save is waiting, and has everything this one had
	end)
	visit.saving = false
	if not ok and visit.state == "Playing" then
		visit.changed = true
		visit.savedAt = now() + Config.AfterFailure - Config.SoonAfter
		visit.nextAt = now() + Config.AfterFailure
		if why == "Lost" then
			visit.state = "Over"
			visits[visit.player] = nil
			finish(visit, "Lost")
		end
	end
	return ok
end

-- Saves soon after something important, such as a future purchase. Yields; true once it is stored.
function PlayerDataService.flush(player: Player): boolean
	local visit = visits[player]
	if not visit or visit.state ~= "Playing" then
		return false
	end
	visit.changed = true
	return save(visit)
end

function PlayerDataService.isReady(player: Player): boolean
	local visit = visits[player]
	return visit ~= nil and visit.state == "Playing"
end

local function greet(visit: Visit)
	local welcome = visit.welcome
	if welcome and asked[visit.player] and visit.state == "Playing" then
		visit.welcome = nil
		EconomyService.tell(visit.player, "Welcome", welcome :: any)
	end
end

-- Keeps the avatar still while there is nothing to play with yet.
local function hold(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root and root:IsA("BasePart") and visits[player] and visits[player].state == "Loading" then
		root.Anchored = true
	end
end

local function begin(visit: Visit, loaded: ProfileStore.Loaded)
	local player, data = visit.player, loaded.data
	visit.data = data
	PlacementService.settle(player, data.inventory.items, ReefCapacity.of(data.upgrades.levels))
	InventoryService.import(player, data.inventory :: any)
	UpgradeService.import(player, data.upgrades)
	GuideService.import(player, data.guide, data.inventory.items)
	CollectionIndex.import(player, data.index)
	EconomyService.import(player, data.economy)
	CreatureIncomeService.import(player, data.income, data.accounted)
	local award = loaded.award
	if award and award.away >= Config.Offline.PopupAfter and award.amount >= 1 then
		visit.welcome = { amount = math.floor(award.amount + 1e-6), away = award.away, share = award.share, limit = if award.counted < award.away then award.counted else nil }
	end
	visit.shells = EconomyService.balance(player)
	visit.changed = false
	visit.savedAt = now()
	visit.nextAt = now() + Config.AutoSave * (0.3 + 0.7 * math.random()) -- spreads players who joined together
	visit.state = "Playing"
	PlacementService.restore(player)
	player:SetAttribute("DataState", "Ready")
	player:SetAttribute("DataReady", true)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = false
	end
	greet(visit)
end

local function join(player: Player)
	if visits[player] then
		return
	end
	local visit: Visit = {
		player = player,
		session = store.session(player.UserId, HttpService:GenerateGUID(false)),
		state = "Loading",
		data = nil,
		changed = false,
		shells = 0,
		savedAt = 0,
		nextAt = math.huge,
		saving = false,
		welcome = nil,
	}
	visits[player] = visit
	player:SetAttribute("DataReady", false)
	player:SetAttribute("DataState", "Loading")
	player.CharacterAdded:Connect(function(character)
		hold(player, character)
	end)
	if player.Character then
		task.spawn(hold, player, player.Character)
	end
	local loaded, why = store.load(visit.session, function()
		return visit.state == "Over"
	end, function(trouble)
		player:SetAttribute("DataState", trouble)
	end)
	if loaded and visit.state == "Loading" then
		local ok, problem = pcall(begin, visit, loaded)
		if ok then
			return
		end
		warn(`Could not start {visit.session.key}: {problem}`)
		why = "Failed"
	end
	-- No visit after all. Whatever is stored stays as it is; only our claim on it, if we got one, is given up.
	leaving += 1
	visit.state = "Over"
	visits[player] = nil
	finish(visit, why or "Failed")
	store.save(visit.session, nil, true, outOfTime)
	leaving -= 1
end

local function leave(player: Player)
	asked[player] = nil
	local visit = visits[player]
	if not visit or visit.state ~= "Playing" then
		if visit then
			visit.state = "Over" -- join notices and cleans up
		end
		return
	end
	local data = snapshot(visit) -- before anything waits: the services forget the player right after this
	visit.state = "Over"
	visits[player] = nil
	leaving += 1
	-- Nobody else can open the record until this works, so keep at it for a while.
	for _ = 1, 10 do
		local ok, why = store.save(visit.session, data, true, outOfTime)
		if ok or why == "Lost" or outOfTime() then
			break
		end
		task.wait(Config.AfterFailure)
	end
	leaving -= 1
end

-- `adapter` is for tests; normally the right one is chosen here.
function PlayerDataService.start(adapter: ProfileStore.Adapter?)
	EconomyService.onReady(function(player)
		asked[player] = true
		if visits[player] then
			greet(visits[player])
		end
	end)
	local kept = adapter or StoreAdapters.pick() -- may take a moment in Studio
	PlayerDataService.adapter = kept
	store = ProfileStore.new(kept, {
		now = now,
		wait = function(seconds: number)
			task.wait(seconds)
		end,
		random = math.random :: any,
	})
	local function touched(player: Player)
		if visits[player] then
			visits[player].changed = true
		end
	end
	InventoryService.onChanged(touched)
	UpgradeService.onChanged(touched)
	GuideService.onChanged(touched)
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(leave)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end
	game:BindToClose(function()
		deadline = os.clock() + Config.ShutdownTime
		for player in table.clone(visits) do
			task.spawn(leave, player)
		end
		while leaving > 0 and not outOfTime() do
			task.wait(0.1)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local at = now()
			for _, visit in table.clone(visits) do
				local due = at >= visit.nextAt or (visit.changed and at - visit.savedAt >= Config.SoonAfter)
				local urgent = at - visit.session.renewed > Config.LockExpiry * 0.6
				if visit.state == "Playing" and not visit.saving and due and (urgent or kept.budget() >= Config.SpareRequests) then
					task.spawn(save, visit)
				end
			end
		end
	end)
end

PlayerDataService.adapter = nil :: ProfileStore.Adapter?

return PlayerDataService
