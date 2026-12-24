--!strict
-- What each biome's nests can hold. Chances are percentages of the full table. While some species are
-- unfinished, the chances of the finished ones are scaled up to fill the gap.
export type Spawn = { egg: string, chance: number }
export type Biome = { name: string, spawns: { Spawn } }

local biomes: { [string]: Biome } = {
	CoralReef = {
		name = "Coral Reef",
		spawns = {
			{ egg = "SunstripeEgg", chance = 40 },
			{ egg = "AnemoneEgg", chance = 25 },
			{ egg = "CoralEgg", chance = 15 },
			{ egg = "ShellEgg", chance = 10 },
			{ egg = "StingEgg", chance = 6 },
			{ egg = "CrownEgg", chance = 3 },
			{ egg = "PrismEgg", chance = 1 },
		},
	},
}

return table.freeze({ Biomes = biomes })
