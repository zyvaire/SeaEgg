--!strict
-- How many creatures may live in one reef. Players get ReefConfig.ActiveCreatures. The larger number is on trial and works in
-- Studio only, until its effect on the economy has been approved (Docs/Architecture/Collection-Economy-Impact.md).
-- To go back: TrialOn = false. Creatures over the limit then wait in the bag at the next visit; none are lost.
local RunService = game:GetService("RunService")
local ReefConfig = require(script.Parent.ReefConfig)

local ReefCapacity = {
	TrialOn = true,
	Trial = 20,
	Most = 30, -- for stress tests
}

-- In Studio the Workspace attribute SeaEggCapacity sets any number, for tests.
function ReefCapacity.limit(): number
	if not RunService:IsStudio() then
		return ReefConfig.ActiveCreatures
	end
	local asked = workspace:GetAttribute("SeaEggCapacity")
	if type(asked) == "number" and asked == asked then
		return math.clamp(math.floor(asked), 1, ReefCapacity.Most)
	end
	return if ReefCapacity.TrialOn then ReefCapacity.Trial else ReefConfig.ActiveCreatures
end

return ReefCapacity
