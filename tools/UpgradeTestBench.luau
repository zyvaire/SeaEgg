-- Development only: puts a helper into a Studio playtest that hands out Shells, levels and creatures, so that upgrades can be
-- looked at and timed without playing for hours. Never part of the game.
-- In EDIT: put it in ServerStorage as ZZ_Upgrades and run require(ServerStorage.ZZ_Upgrades:Clone())(). In Play, on the client:
-- ReplicatedStorage.ZZ_Bench:InvokeServer("levels", { Swim = 10 }). Remove it with tools/RemoveCrowdTest.luau before saving.
-- Locks: it installs in Studio's Edit mode in the development place only, and does nothing unless storage is Mock.
local SERVER = [====[
if not game:GetService("RunService"):IsStudio() or workspace:GetAttribute("SeaEggStore") ~= "Mock" then
	script:Destroy()
	return
end
local folder = game.ServerScriptService:WaitForChild("SeaEgg")
local shared = game.ReplicatedStorage.SeaEgg
local Bag, Shells, Upgrades, Rolls, Bases, Creatures = require(folder.InventoryService), require(folder.EconomyService), require(folder.UpgradeService), require(folder.Rolls), require(folder.BaseService), require(folder.CreatureService)
local Rules, Config, Swim, Capacity, Eggs = require(shared.PlacementRules), require(shared.UpgradeConfig), require(shared.SwimConfig), require(shared.ReefCapacity), require(shared.EggConfig)
local biome
for name in require(shared.BiomeConfig).Biomes do
	biome = biome or name
end
local does = {}
function does.shells(player, amount)
	Shells.add(player, amount)
	return Shells.balance(player)
end
function does.levels(player, levels) -- without paying
	local own = Upgrades.levels(player)
	for id, level in levels do
		own[id] = level
		player:SetAttribute("Upgrade" .. id, level)
	end
	Bag.setCapacity(player, Capacity.of(own))
	player:SetAttribute(Swim.MultiplierAttribute, Config.swim(own))
	return own
end
function does.fill(player, count)
	local base = Bases.getBase(player)
	local ground, circles, random = Rules.survey(base.model), Creatures.circles(player), Random.new(5)
	local eggs = {}
	for id, egg in Eggs.Eggs do
		if egg.finished and not require(shared.ExoticConfig).Kinds[egg.species] then
			table.insert(eggs, id)
		end
	end
	table.sort(eggs)
	local sizes, looks = { "Normal", "Small", "Normal", "Large", "Normal", "Huge" }, { "Normal", "Normal", "Golden", "Normal", "Silver", "Rainbow", "Normal", "Diamond" }
	local done = 0
	for i = 1, count do
		workspace:SetAttribute("SeaEggForceEgg", eggs[i % #eggs + 1])
		workspace:SetAttribute("SeaEggForceSize", sizes[i % #sizes + 1])
		workspace:SetAttribute("SeaEggForceMutation", looks[i % #looks + 1])
		local item = Rolls.hatch(Rolls.egg(biome))
		for _, name in { "Egg", "Size", "Mutation" } do
			workspace:SetAttribute("SeaEggForce" .. name, nil)
		end
		item.owner = player.UserId
		for _ = 1, 600 do
			local x, z = random:NextNumber(-46, 46), random:NextNumber(18, 108)
			local yaw = random:NextNumber(120, 240)
			local body = Rules.body("Creature", item.species, item.size, x, z, yaw)
			if Rules.clearance(ground, x, z, circles, body.dx, body.dz) > body.r + 1 then
				table.insert(circles, body)
				Bag.add(player, item)
				Bag.setPlacement(player, item.id, { x = x, z = z, yaw = yaw })
				Creatures.show(base, item)
				done += 1
				break
			end
		end
	end
	return done
end
function does.to(player, x, z, y) -- in the player's own reef
	player.Character:PivotTo(Bases.getBase(player).model.Origin.CFrame * CFrame.new(x, y or 9, -z) * CFrame.Angles(0, 0, 0))
	return true
end
function does.at(player, cf)
	player.Character:PivotTo(cf)
	return true
end
function does.force(_, egg, size, mutation)
	workspace:SetAttribute("SeaEggForceEgg", egg)
	workspace:SetAttribute("SeaEggForceSize", size)
	workspace:SetAttribute("SeaEggForceMutation", mutation)
	return true
end
function does.spend(player)
	return Shells.spend(player, Shells.balance(player), "Test")
end
local call = Instance.new("RemoteFunction")
call.Name = "ZZ_Bench"
call.OnServerInvoke = function(player, what, ...)
	return does[what](player, ...)
end
call.Parent = game.ReplicatedStorage
]====]
return function()
	assert(game:GetService("RunService"):IsStudio() and not game:GetService("RunService"):IsRunning(), "Edit mode only")
	assert(game.PlaceId == 94619572429072, "the development place only")
	workspace:SetAttribute("SeaEggStore", "Mock")
	local old = game.ServerScriptService:FindFirstChild("ZZ_UpgradeBench")
	if old then
		old:Destroy()
	end
	local server = Instance.new("Script")
	server.Name = "ZZ_UpgradeBench"
	server.Source = SERVER
	server.Parent = game.ServerScriptService
	return "installed"
end
