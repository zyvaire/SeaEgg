--!strict
-- How many creatures may live in one reef. Players get ReefConfig.ActiveCreatures. In Studio it grows with the Reef Room upgrade
-- (UpgradeConfig), up to the larger number on trial, until its effect has been approved (Docs/Architecture/Collection-Capacity.md).
-- To go back: TrialOn = false here and in UpgradeConfig. Creatures over the limit then wait in the bag at the next visit; none
-- are lost.
local RunService = game:GetService("RunService")
local ReefConfig = require(script.Parent.ReefConfig)
local UpgradeConfig = require(script.Parent.UpgradeConfig)

local ReefCapacity = {
	TrialOn = true,
	Trial = 20,
	Most = 30, -- for stress tests
}

-- In Studio the Workspace attribute SeaEggCapacity sets any number, for tests.
local function forced(): number?
	local asked = if RunService:IsStudio() then workspace:GetAttribute("SeaEggCapacity") else nil
	return if type(asked) == "number" and asked == asked then math.clamp(math.floor(asked), 1, ReefCapacity.Most) else nil
end

-- The most anybody can have now.
function ReefCapacity.limit(): number
	return forced() or if ReefCapacity.TrialOn and RunService:IsStudio() then ReefCapacity.Trial else ReefConfig.ActiveCreatures
end

-- What a player with these upgrades has.
function ReefCapacity.of(levels: UpgradeConfig.Levels): number
	return forced() or if UpgradeConfig.on() then math.min(UpgradeConfig.capacity(levels), ReefCapacity.limit()) else ReefCapacity.limit()
end

return ReefCapacity
