--!strict
-- The first steps of a new player, in order. The words are for the screen; what ends each step is in GuideService.
-- On trial together with the upgrades: outside Studio nobody sees it.
local UpgradeConfig = require(script.Parent.UpgradeConfig)

export type Step = { title: string, hint: string, touch: string? } -- `touch`: the hint on a phone, where it differs

local steps: { Step } = {
	{ title = "Find the first guardian", hint = "Follow the marker out of the gate" },
	{ title = "Steal an egg", hint = "Swim close and hold E", touch = "Swim close and hold the button" },
	{ title = "Swim home", hint = "Get past the shell arch before it catches you" },
	{ title = "Place the egg", hint = "Go to your reef and click the sand", touch = "Go to your reef and tap PLACE" },
	{ title = "Watch it hatch", hint = "Something is moving inside" },
	{ title = "Give it a home", hint = "Click the sand to place your creature", touch = "Tap PLACE to set your creature down" },
	{ title = "Collect your Shells", hint = "Swim away, then back past your creature" },
	{ title = "Visit an upgrade station", hint = "Spend Shells to grow. Follow the marker" },
}

return table.freeze({
	Steps = steps,
	Done = #steps + 1,
	FoundWithin = 75, -- studs from a guardian that count as having found it
	on = UpgradeConfig.on,
})
