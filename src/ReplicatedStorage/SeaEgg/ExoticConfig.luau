--!strict
-- Giant creatures that swim round their owner's whole reef. One row here, one in CreatureConfig and one in EggConfig make a
-- new one; Docs/EXOTIC-CREATURES.md has the steps. How each is drawn is a module in Collection.Exotics, named by `renderer`:
-- "Plain" needs only a model, and moves, animates and lights it without any new code.
-- Sizes written as a share are of the creature's own length or width in studs.
local LunaraConfig = require(script.Parent.LunaraConfig)
local rgb = Color3.fromRGB

export type Kind = {
	renderer: string,
	mesh: number, -- how long or wide the supplied model is
	studs: { [string]: number }, -- how long or wide it swims, for each size
	body: string, -- "Long" follows its own head round every bend; "Solid" keeps its shape
	ahead: number, behind: number, -- Long: how far the body reaches before and after the point that follows the route
	across: number, -- share it needs to each side, wings, fins and aura included
	most: number?, -- studs to each side it never needs more than
	bends: { number }?, -- Long: share kept between its route and the fence at the sides and at the two ends, as its nose and tail swing wide there
	up: number, down: number, -- share it needs above and below
	held: number, -- studs along its longest side in a diver's hands
	ghost: number, -- the same in the placement preview
	skins: { [string]: string }?, -- a colour picture for each mutation
	skinFolder: { string }?, -- or SurfaceAppearances named after the mutations, by path from SeaEgg. A folder for a mutation has one for each part
	glow: { [string]: Color3 }?, -- colour of its neon parts for each mutation
	near: number, far: number, -- full effects within, simple ones beyond, in its own sizes
	hatch: { style: string, reveal: number, main: Color3, second: Color3, bright: Color3, dark: Color3 }, -- `reveal`: seconds until its owner gets it
}

local halo = {}
for name, look in LunaraConfig.Looks do
	halo[name] = look.halo
end

local kinds: { [string]: Kind } = {
	Tidecrown = {
		renderer = "Tidecrown", mesh = 18.975,
		studs = { Small = 32, Normal = 48, Large = 64, Huge = 80, Titanic = 90 },
		body = "Long", ahead = 0.24, behind = 0.8, across = 0.18, bends = { 0.235, 0.29 }, up = 0.25, down = 0.34,
		held = 6.5, ghost = 12,
		skins = {
			Silver = "rbxassetid://127165804470300", Golden = "rbxassetid://99900054766858", Diamond = "rbxassetid://87984466659385",
			Rainbow = "rbxassetid://123005614141388", Abyssal = "rbxassetid://134230276258800",
		},
		near = 4.5, far = 10,
		hatch = { style = "Tide", reveal = 4, main = rgb(0, 150, 255), second = rgb(255, 180, 20), bright = rgb(190, 250, 255), dark = rgb(4, 20, 58) },
	},
	Lunara = {
		renderer = "Lunara", mesh = 30,
		studs = { Small = 30, Normal = 45, Large = 60, Huge = 75, Titanic = 90 },
		body = "Solid", ahead = 0, behind = 0, across = 0.66, most = 50, up = 0.36, down = 0.22,
		held = 6.5, ghost = 13,
		skinFolder = { "LunaraModels", "Skins" }, glow = halo,
		near = 5, far = 13,
		hatch = { style = "Celestial", reveal = 5, main = rgb(150, 96, 255), second = rgb(255, 226, 150), bright = rgb(255, 248, 226), dark = rgb(14, 8, 44) },
	},
	Riftfang = {
		renderer = "Riftfang", mesh = 17.74,
		studs = { Small = 30, Normal = 40, Large = 50, Huge = 60, Titanic = 70 },
		body = "Solid", ahead = 0, behind = 0, across = 0.59, up = 0.37, down = 0.3,
		held = 6.5, ghost = 12,
		skins = {
			Silver = "rbxassetid://76681517806442", Golden = "rbxassetid://105483942798495", Diamond = "rbxassetid://80255285515594",
			Rainbow = "rbxassetid://118083211824446", Abyssal = "rbxassetid://84883902099715",
		},
		near = 4.5, far = 10,
		hatch = { style = "Rift", reveal = 4.8, main = rgb(255, 88, 12), second = rgb(255, 184, 44), bright = rgb(255, 240, 196), dark = rgb(14, 7, 9) },
	},
	Veilwing = {
		renderer = "Veilwing", mesh = 18.27, -- across its wings
		studs = { Small = 30, Normal = 40, Large = 50, Huge = 60, Titanic = 70 },
		body = "Solid", ahead = 0, behind = 0, across = 0.58, up = 0.34, down = 0.15,
		held = 6.5, ghost = 13,
		skinFolder = { "VeilwingSkins" },
		near = 5, far = 12,
		hatch = { style = "Veil", reveal = 5, main = rgb(142, 112, 255), second = rgb(110, 226, 255), bright = rgb(240, 246, 255), dark = rgb(10, 8, 40) },
	},
}

return table.freeze({
	Kinds = kinds,

	-- Every exotic goes once round its reef in the same time, so two that start apart stay apart.
	Lap = 40,
	-- The water inside a reef, from the middle of the gate: x to each side, z from the gate to the back fence.
	Water = { side = 54, front = 2.5, back = 141 },
	-- Two layers of water, studs above the sand: over the coral and the stations, and up to just under the water surface
	-- at 123.5. A Titanic Lunara reaches 3.6 above its layer as its wings tip.
	Layers = { { low = 13, high = 67 }, { low = 66, high = 120 } },
	Phases = 12, -- places to start from, round one lap
	Gap = 3, -- studs always kept between two bodies
	Climb = 5, -- the most one rises and sinks in a lap
	HoverUnder = 10, -- with less room than this to each side it hovers over the middle instead of swimming round

	-- How many may have which effects at once, nearest first. The rest are bodies only, with nothing else in memory.
	Budget = { Full = 1, Good = 2, Simple = 5, Voices = 2 },
	Modest = { Full = 0, Good = 1, Simple = 3, Voices = 1 }, -- phones and low graphics
	Quiet = 320, -- beyond this many studs, the body only
})
