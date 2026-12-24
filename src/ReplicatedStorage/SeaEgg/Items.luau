--!strict
-- The two kinds of thing a player can own. Both hold only strings, numbers, booleans and plain tables, so
-- they can be saved as they are. Only the server creates or changes them; clients receive copies.
local RunService = game:GetService("RunService")

local CreatureConfig = require(script.Parent.CreatureConfig)
local EggConfig = require(script.Parent.EggConfig)
local ExoticConfig = require(script.Parent.ExoticConfig)
local MutationConfig = require(script.Parent.MutationConfig)
local SizeConfig = require(script.Parent.SizeConfig)

export type Egg = {
	kind: "Egg",
	id: string,
	egg: string, -- key in EggConfig.Eggs
	species: string, -- key in CreatureConfig.Species
	biome: string,
	rarity: string,
	size: string,
	weight: number,
	owner: number, -- UserId; 0 while wild
	created: number, -- Unix seconds
}
-- Where a creature lives, measured from the middle of its owner's gate: x to the right on entering, z into the
-- base, yaw in degrees. It fits any plot, so it survives moving to another one. `lane` is where a giant swims, a berth
-- of ExoticRoute; saves from before it was kept have none.
export type Placement = { x: number, z: number, yaw: number, lane: number? }
export type Creature = {
	kind: "Creature",
	id: string,
	species: string,
	eggId: string,
	rarity: string,
	mutation: string,
	size: string,
	weight: number,
	level: number,
	income: number, -- Shells per second
	owner: number,
	created: number,
	placed: boolean,
	placement: Placement?,
}
export type Item = Egg | Creature

local Items = {}

-- Unfinished species exist only in Studio, and only with the Workspace attribute SeaEggDevSpecies on.
function Items.devSpecies(): boolean
	return RunService:IsStudio() and workspace:GetAttribute("SeaEggDevSpecies") == true
end

function Items.income(species: string, size: string, mutation: string): number
	local raw = CreatureConfig.Species[species].income * SizeConfig.ById[size].income * MutationConfig.ById[mutation].income
	return math.round(raw * 100) / 100
end

-- 1.6, 12, 12,000
function Items.number(value: number): string
	local rounded = math.round(value * 10) / 10
	local whole = string.format("%d", math.floor(rounded))
	local grouped = whole:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	local tenths = math.round((rounded - math.floor(rounded)) * 10)
	return if tenths > 0 then `{grouped}.{tenths}` else grouped
end

function Items.weightText(weight: number): string
	return `{Items.number(weight)} KG`
end

function Items.eggName(egg: string): string
	local kind = EggConfig.Eggs[egg]
	return if kind.finished then kind.name else kind.name .. " (DEV)"
end

function Items.creatureName(species: string, mutation: string): string
	local kind = CreatureConfig.Species[species]
	local name = if mutation == "Normal" then kind.name else `{mutation} {kind.name}`
	return if kind.finished then name else name .. " (DEV)"
end

function Items.name(item: Item): string
	return if item.kind == "Egg" then Items.eggName(item.egg) else Items.creatureName(item.species, item.mutation)
end

-- Half the width and half the length of the space it takes on the sand. A giant takes only its mooring there: its real body is
-- kept clear of others in the water above by ExoticRoute.
function Items.body(kind: string, species: string, size: string): (number, number)
	if kind == "Creature" then
		local body = CreatureConfig.Species[species].body
		local scale = if ExoticConfig.Kinds[species] then 1 else SizeConfig.ById[size].scale
		return body[1] * scale, body[2] * scale
	end
	local round = EggConfig.EggRadius * SizeConfig.ById[size].scale
	return round, round
end

-- How far round it counts as near, in studs from the middle.
function Items.radius(item: Item): number
	if item.kind == "Creature" and ExoticConfig.Kinds[item.species] then
		return CreatureConfig.Species[item.species].radius -- its mooring; the body swims above
	end
	local scale = SizeConfig.ById[item.size].scale
	return scale * (if item.kind == "Egg" then EggConfig.EggRadius else CreatureConfig.Species[item.species].radius)
end

-- A hotbar arrangement: one id per slot, "" for an empty one. Keeps only items `mayHold` accepts, each of them once.
-- Anything may be passed in; what comes back always has exactly `count` slots.
function Items.arrangement(from: unknown, count: number, mayHold: (id: string) -> boolean): { string }
	local slots = table.create(count, "")
	if type(from) == "table" then
		for i = 1, count do
			local id = (from :: any)[i]
			if type(id) == "string" and id ~= "" and not table.find(slots, id) and mayHold(id) then
				slots[i] = id
			end
		end
	end
	return slots
end

return Items
