--!strict
-- What Shells buy. Every upgrade, level, value, price and requirement is decided here, and nowhere else. The client reads the
-- same table to show it; only the server's own look at it counts (UpgradeService).
-- ON TRIAL: it works in Studio only. Outside Studio nobody can buy anything, saved levels do nothing and the reef holds
-- ReefConfig.ActiveCreatures. To switch it off in Studio too: TrialOn = false. Levels already bought stay saved.
-- Prices come from tools/SimulateEconomy.luau; see Docs/Economy.
local RunService = game:GetService("RunService")

export type Upgrade = {
	name: string,
	order: number,
	station: string, -- key in BaseLayout.Stations: where it is bought
	about: string,
	from: number, -- the level written on the screen before anything is bought
	values: { number }, -- [1] is what everybody starts with, [n + 1] what n bought levels give
	first: number, -- price of the first level to buy, in Shells
	growth: number, -- each next level costs this many times more
	needs: { [string]: number }?, -- other upgrades, and how many levels of them, before the first can be bought
	found: number?, -- species in the player's index before the first level can be bought
	trialFrom: number?, -- levels from here on stay experimental until speed has been approved
}
export type Levels = { [string]: number } -- how many levels of each have been bought; 0 is where everybody starts

local UpgradeConfig = {
	Version = 1, -- of the economy; saved with the levels
	TrialOn = true,

	-- Training counts in full while swimming freely, and only this share of it with a stolen egg in hand. In full it would
	-- carry a Normal egg faster than the last guardian can swim, and the chase would be over.
	CarryShare = 0.2,
	-- How much of what Strength gives each size of egg gets. A Small egg weighs next to nothing.
	StrengthShare = { Small = 0, Normal = 0.4, Large = 0.7, Huge = 0.9, Titanic = 1 } :: { [string]: number },

	BuyGap = 0.25, -- fastest a player can buy, seconds
}

UpgradeConfig.Upgrades = {
	Capacity = {
		name = "Reef Room",
		order = 1,
		station = "Upgrade",
		about = "More creatures can live in your reef",
		from = 1,
		values = { 6, 8, 10, 12, 15, 20 },
		first = 2000,
		growth = 7,
		trialFrom = 5,
	},
	Swim = {
		name = "Swim Speed",
		order = 2,
		station = "Trainer",
		about = "Swim faster everywhere",
		from = 0,
		values = { 0, 0.02, 0.04, 0.06, 0.08, 0.1, 0.12, 0.14, 0.16, 0.18, 0.2 }, -- added to normal speed
		first = 500,
		growth = 2.7,
	},
	Strength = {
		name = "Carry Strength",
		order = 3,
		station = "Trainer",
		about = "Heavy eggs slow you down less",
		from = 0,
		values = { 0, 0.1, 0.2, 0.3, 0.4, 0.5 }, -- share of the slowdown that is gone, for a Titanic egg
		first = 4000,
		growth = 5,
		needs = { Swim = 2 },
		found = 2,
	},
} :: { [string]: Upgrade }

-- In Studio the Workspace attribute SeaEggUpgrades = false switches everything off for a test.
function UpgradeConfig.on(): boolean
	return UpgradeConfig.TrialOn and RunService:IsStudio() and workspace:GetAttribute("SeaEggUpgrades") ~= false
end

function UpgradeConfig.max(id: string): number
	return #UpgradeConfig.Upgrades[id].values - 1
end

-- A level the game can use, whatever was saved: never below 0 or above the highest there is.
function UpgradeConfig.level(id: string, levels: Levels): number
	local level = levels[id]
	return if type(level) == "number" and level == level then math.clamp(math.floor(level), 0, UpgradeConfig.max(id)) else 0
end

function UpgradeConfig.value(id: string, level: number): number
	return UpgradeConfig.Upgrades[id].values[level + 1]
end

-- What the next level costs somebody who has `level`, or nil at the highest. Two leading digits, so that the short way of
-- writing it is exact. In Studio the Workspace attribute SeaEggPriceScale makes everything cheaper or dearer for a test.
function UpgradeConfig.price(id: string, level: number): number?
	if level >= UpgradeConfig.max(id) then
		return nil
	end
	local upgrade = UpgradeConfig.Upgrades[id]
	local scale = if RunService:IsStudio() then workspace:GetAttribute("SeaEggPriceScale") else nil
	local raw = upgrade.first * upgrade.growth ^ level * (if type(scale) == "number" and scale > 0 then scale else 1)
	local step = 10 ^ math.max(0, math.floor(math.log10(raw)) - 1)
	return math.max(1, math.round(raw / step) * step)
end

-- What is still missing before the next level can be bought, in words, or nil. `found` is the number of species discovered.
function UpgradeConfig.lacking(id: string, levels: Levels, found: number): string?
	local upgrade = UpgradeConfig.Upgrades[id]
	for other, level in upgrade.needs or {} do
		if UpgradeConfig.level(other, levels) < level then
			return `Needs {UpgradeConfig.Upgrades[other].name} level {level + UpgradeConfig.Upgrades[other].from}`
		end
	end
	if upgrade.found and found < upgrade.found then
		return `Discover {upgrade.found} kinds of creature first`
	end
	return nil
end

------------------------------------------------------------------ what the levels do
function UpgradeConfig.capacity(levels: Levels): number
	return UpgradeConfig.value("Capacity", UpgradeConfig.level("Capacity", levels))
end

-- Times the normal swimming speed.
function UpgradeConfig.swim(levels: Levels): number
	return 1 + UpgradeConfig.value("Swim", UpgradeConfig.level("Swim", levels))
end

-- Times the normal swimming speed with a stolen egg of this size, which costs `penalty` of it without any upgrade.
function UpgradeConfig.carry(levels: Levels, size: string, penalty: number): number
	local trained = 1 + (UpgradeConfig.swim(levels) - 1) * UpgradeConfig.CarryShare
	local eased = UpgradeConfig.value("Strength", UpgradeConfig.level("Strength", levels)) * (UpgradeConfig.StrengthShare[size] or 0)
	return trained * (1 - penalty * (1 - eased))
end

return UpgradeConfig
