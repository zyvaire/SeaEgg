--!strict
-- The shape of one player's saved data: a new one, checking an old one, and bringing older versions up to date.
-- Nothing here touches a data store. Items the game cannot use are never thrown away: they go to `recovery` as they
-- were saved, and come back by themselves if the config knows them again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("SeaEgg")
local BiomeConfig = require(shared:WaitForChild("BiomeConfig"))
local CreatureConfig = require(shared:WaitForChild("CreatureConfig"))
local EggConfig = require(shared:WaitForChild("EggConfig"))
local GuideConfig = require(shared:WaitForChild("GuideConfig"))
local Items = require(shared:WaitForChild("Items"))
local MutationConfig = require(shared:WaitForChild("MutationConfig"))
local ReefConfig = require(shared:WaitForChild("ReefConfig"))
local SizeConfig = require(shared:WaitForChild("SizeConfig"))

export type Recovered = { why: string, at: number, item: any }
export type Data = {
	schema: number,
	joined: number, -- Unix time of the first visit
	accounted: number, -- everything up to here has been earned and counted
	economy: { version: number, shells: number, owed: number },
	income: { version: number, earned: { [string]: number } },
	-- The order of the list is the order of the bag. `hotbar` has an item id per slot, "" for an empty one.
	inventory: { version: number, items: { Items.Item }, hotbar: { string }? },
	index: { version: number, found: { [string]: { [string]: boolean } } }, -- species ever hatched, and with which mutations
	upgrades: { version: number, levels: { [string]: number }, spent: number }, -- levels bought with Shells
	guide: { version: number, step: number }, -- the first steps of a new player; GuideConfig.Done once they are over
	recovery: { Recovered },
	-- Later systems add their own sections beside these. A section this code does not know is kept as it is.
	[string]: any,
}

local ProfileSchema = {}
ProfileSchema.Version = 1
-- [n] turns a version n profile into version n + 1. Never edit one that has been live; add the next.
ProfileSchema.Migrations = {} :: { [number]: (data: any) -> any }

local function finite(value: unknown): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function ProfileSchema.copy<T>(value: T): T
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for key, inner in value :: any do
		out[key] = ProfileSchema.copy(inner)
	end
	return out :: any
end

function ProfileSchema.fresh(now: number): Data
	return {
		schema = ProfileSchema.Version,
		joined = math.floor(now),
		accounted = now,
		economy = { version = 1, shells = 0, owed = 0 },
		income = { version = 1, earned = {} },
		inventory = { version = 1, items = {} },
		index = { version = 1, found = {} },
		upgrades = { version = 1, levels = {}, spent = 0 },
		guide = { version = 1, step = 1 },
		recovery = {},
	} :: any
end

-- Says what is wrong with one saved item, or nil. Repairs what can only have one right value.
local function repair(item: any, userId: number): string?
	if type(item) ~= "table" then
		return "NotAnItem"
	elseif type(item.id) ~= "string" or item.id == "" then
		return "NoId"
	elseif item.kind ~= "Egg" and item.kind ~= "Creature" then
		return "UnknownKind"
	elseif not CreatureConfig.Species[item.species] then
		return "UnknownSpecies"
	elseif not SizeConfig.ById[item.size] then
		return "UnknownSize"
	elseif not finite(item.weight) or item.weight <= 0 then
		return "BadWeight"
	elseif item.kind == "Egg" and not (EggConfig.Eggs[item.egg] and BiomeConfig.Biomes[item.biome]) then
		return "UnknownEgg"
	elseif item.kind == "Creature" and not MutationConfig.ById[item.mutation] then
		return "UnknownMutation"
	end
	item.owner = userId
	if not CreatureConfig.Rarities[item.rarity] then
		item.rarity = CreatureConfig.Species[item.species].rarity
	end
	if not finite(item.created) then
		item.created = 0
	end
	if item.kind == "Creature" then
		item.income = Items.income(item.species, item.size, item.mutation) -- never the saved number
		item.level = if finite(item.level) and item.level >= 1 then math.floor(item.level) else 1
		local spot = item.placement
		if item.placed ~= true or type(spot) ~= "table" or not (finite(spot.x) and finite(spot.z) and finite(spot.yaw)) then
			item.placed, item.placement = false, nil -- safe in the bag
		elseif not (finite(spot.lane) and spot.lane >= 0 and spot.lane < 1000 and spot.lane % 1 == 0) then
			spot.lane = nil -- none yet, or damaged: PlacementService gives it one
		end
	end
	return nil
end

-- Turns a saved profile into one the game can use. nil and a reason when it must not be touched: "Newer" was written
-- by a later version of the game, "Corrupt" has lost its shape and needs the owner (see Docs/DATA-RECOVERY.md).
function ProfileSchema.read(saved: any, userId: number, now: number): (Data?, string?)
	if type(saved) ~= "table" or not finite(saved.schema) then
		return nil, "Corrupt"
	elseif saved.schema > ProfileSchema.Version then
		return nil, "Newer"
	end
	local data = ProfileSchema.copy(saved)
	while data.schema < ProfileSchema.Version do
		local step = ProfileSchema.Migrations[data.schema]
		local ok, moved = pcall(step or error, data)
		if not ok or type(moved) ~= "table" then
			return nil, "Corrupt"
		end
		moved.schema = data.schema + 1
		data = moved
	end

	local economy, income, inventory = data.economy, data.income, data.inventory
	if type(economy) ~= "table" or type(income) ~= "table" or type(inventory) ~= "table" then
		return nil, "Corrupt"
	elseif not finite(economy.shells) or economy.shells < 0 or type(income.earned) ~= "table" or type(inventory.items) ~= "table" then
		return nil, "Corrupt"
	end
	economy.shells = math.floor(economy.shells)
	economy.owed = if finite(economy.owed) then math.max(0, economy.owed) else 0
	data.joined = if finite(data.joined) then data.joined else math.floor(now)
	-- Clocks differ by moments between servers. More than that is damage, and would stop all earning.
	data.accounted = if finite(data.accounted) and data.accounted < now + 300 then data.accounted else now
	local recovery: { Recovered } = {}
	local waiting = if type(data.recovery) == "table" then data.recovery else {}

	local items, seen = {}, {}
	local function adopt(item: any, before: Recovered?)
		local original = ProfileSchema.copy(item)
		local why = if before and before.why == "DuplicateId" then "DuplicateId" else repair(item, userId)
		if not why and seen[item.id] then
			why = "DuplicateId"
		end
		if why then
			table.insert(recovery, before or { why = why, at = math.floor(now), item = original })
		else
			seen[item.id] = true
			table.insert(items, item)
		end
	end
	local highest = 0 -- a list with a hole in it comes back with its places as keys
	for place in inventory.items do
		highest = math.max(highest, tonumber(place) or 0)
	end
	for place = 1, highest do
		local item = inventory.items[place] or inventory.items[tostring(place)]
		if item ~= nil then
			adopt(item)
		end
	end
	for _, entry in waiting do
		if type(entry) == "table" and entry.item ~= nil then
			adopt(entry.item, entry)
		end
	end
	inventory.items = items
	data.recovery = recovery
	-- Saves from before the hotbar was kept have none, and get empty slots: the player's screen fills them in bag order.
	inventory.hotbar = Items.arrangement(inventory.hotbar, ReefConfig.HotbarSlots, function(id)
		return seen[id] == true
	end)

	-- Profiles from before there was an index have none; CollectionIndex fills it from what they own. A creature the game
	-- does not know stays in it, like in `recovery`.
	if type(data.index) ~= "table" or type(data.index.found) ~= "table" then
		data.index = { version = 1, found = {} }
	end
	for species, page in data.index.found do
		if type(species) ~= "string" or type(page) ~= "table" then
			data.index.found[species] = nil
		end
	end

	-- Profiles from before there were upgrades have none, and start at the lowest level of each. A damaged level counts as none
	-- bought. One too high, or of an upgrade the game does not know, stays as it is: UpgradeConfig.level never uses more than
	-- there is. An older version of the game keeps the whole section untouched, so going back loses nothing.
	if type(data.upgrades) ~= "table" or type(data.upgrades.levels) ~= "table" then
		data.upgrades = { version = 1, levels = {}, spent = 0 }
	end
	local upgrades = data.upgrades
	for id, level in upgrades.levels do
		if type(id) ~= "string" or not finite(level) or level < 0 or level % 1 ~= 0 then
			upgrades.levels[id] = nil
		end
	end
	upgrades.version = if finite(upgrades.version) then upgrades.version else 1
	upgrades.spent = if finite(upgrades.spent) then math.max(0, upgrades.spent) else 0
	-- Whoever has played before gets no beginner's help.
	local guide = data.guide
	if type(guide) ~= "table" or not finite(guide.step) or guide.step < 1 or guide.step % 1 ~= 0 then
		local new = #items == 0 and #recovery == 0 and economy.shells == 0 and economy.owed == 0 and next(data.index.found) == nil
		data.guide = { version = 1, step = if new then 1 else GuideConfig.Done }
	end

	for id, amount in income.earned do
		if not finite(amount) or amount < 0 then
			income.earned[id] = nil
			table.insert(recovery, { why = "BadEarnings", at = math.floor(now), item = { id = id } })
		end
	end
	return data, nil
end

-- A last look before writing, so a fault in play can never replace good data with nonsense.
function ProfileSchema.sound(data: Data): boolean
	if not (finite(data.accounted) and finite(data.economy.shells) and finite(data.economy.owed)) or data.economy.shells < 0 then
		return false
	end
	for _, amount in data.income.earned do
		if not finite(amount) or amount < 0 then
			return false
		end
	end
	local seen = {}
	for _, item in data.inventory.items do
		if type(item.id) ~= "string" or seen[item.id] then
			return false
		end
		seen[item.id] = true
	end
	return true
end

return ProfileSchema
