--!strict
-- Every random decision about eggs and creatures, made on the server only.
-- For tests in Studio, the Workspace attributes SeaEggForceEgg, SeaEggForceSize and SeaEggForceMutation fix a
-- result. They do nothing in a live game.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local BiomeConfig = require(shared:WaitForChild("BiomeConfig"))
local CreatureConfig = require(shared:WaitForChild("CreatureConfig"))
local EggConfig = require(shared:WaitForChild("EggConfig"))
local Items = require(shared:WaitForChild("Items"))
local MutationConfig = require(shared:WaitForChild("MutationConfig"))
local SizeConfig = require(shared:WaitForChild("SizeConfig"))

local Rolls = {}
local random = Random.new()

local function forced(name: string): string?
	return if RunService:IsStudio() then workspace:GetAttribute(name) :: string? else nil
end

local function pick<T>(list: { T & { chance: number } }): T
	local total = 0
	for _, entry in list do
		total += entry.chance
	end
	local at = random:NextNumber() * total
	for _, entry in list do
		at -= entry.chance
		if at < 0 then
			return entry
		end
	end
	return list[#list]
end

-- The biome's table without the species that have no models yet.
function Rolls.spawns(biome: string): { BiomeConfig.Spawn }
	local open = {}
	for _, spawn in BiomeConfig.Biomes[biome].spawns do
		local kind = EggConfig.Eggs[spawn.egg]
		if Items.devSpecies() or (kind.finished and CreatureConfig.Species[kind.species].finished) then
			table.insert(open, spawn)
		end
	end
	return open
end

function Rolls.species(biome: string): string
	return forced("SeaEggForceEgg") or pick(Rolls.spawns(biome)).egg
end

function Rolls.size(): string
	return forced("SeaEggForceSize") or pick(SizeConfig.List).id
end

function Rolls.mutation(): string
	return forced("SeaEggForceMutation") or pick(MutationConfig.List).id
end

function Rolls.egg(biome: string): Items.Egg
	local egg = Rolls.species(biome)
	local size = SizeConfig.ById[Rolls.size()]
	local species = EggConfig.Eggs[egg].species
	local kind = CreatureConfig.Species[species]
	return {
		kind = "Egg",
		id = HttpService:GenerateGUID(false),
		egg = egg,
		species = species,
		biome = biome,
		rarity = kind.rarity,
		size = size.id,
		weight = math.round(kind.weight * random:NextNumber(size.weightFrom, size.weightTo) * 10) / 10,
		owner = 0,
		created = os.time(),
	}
end

function Rolls.hatch(egg: Items.Egg): Items.Creature
	local mutation = Rolls.mutation()
	return {
		kind = "Creature",
		id = HttpService:GenerateGUID(false),
		species = egg.species,
		eggId = egg.id,
		rarity = egg.rarity,
		mutation = mutation,
		size = egg.size,
		weight = egg.weight,
		level = 1,
		income = Items.income(egg.species, egg.size, mutation),
		owner = egg.owner,
		created = os.time(),
		placed = false,
		placement = nil,
	}
end

-- How unlikely a creature was, from 0 to 1, by the full design table.
function Rolls.odds(biome: string, creature: Items.Creature): number
	local chance = 0
	for _, spawn in BiomeConfig.Biomes[biome].spawns do
		if EggConfig.Eggs[spawn.egg].species == creature.species then
			chance += spawn.chance
		end
	end
	return chance / 100 * SizeConfig.ById[creature.size].chance / 100 * MutationConfig.ById[creature.mutation].chance / 100
end

return Rolls
