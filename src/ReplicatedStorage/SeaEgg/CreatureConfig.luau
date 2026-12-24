--!strict
-- Expanded species enter the spawn pool only after the Edit-mode asset installer runs.
-- Palettes use the same 4 x 4 mutation layout as SunnyPuff.
export type Motion = {
	pattern: string, -- Hover, Dart or Glide; see CreatureView
	speed: number, -- studs per second
	wander: number, -- farthest it strays from where it was placed
	rest: number, -- average seconds between trips
	bob: number, -- studs up and down
	wiggle: number, -- degrees of side-to-side body movement
}
export type Species = {
	name: string,
	rarity: string,
	income: number, -- Shells per second before size and mutation
	model: string, -- in SeaEgg.Models.Creatures
	finished: boolean,
	weight: number, -- KG of a middling Normal one
	scale: number, -- model scale at Normal size
	radius: number, -- how far round it its owner collects, and the size of its patch of light, at Normal size, studs
	body: { number }, -- half its width and half its length at Normal size, fins and tail in motion included: the space it takes
	hover: number, -- studs of clear water under it
	motion: Motion,
}

local puffer: Motion = { pattern = "Hover", speed = 2.8, wander = 8, rest = 1.8, bob = 0.45, wiggle = 5 }
local reefFish: Motion = { pattern = "Dart", speed = 6, wander = 9, rest = 1.6, bob = 0.25, wiggle = 9 }
local glider: Motion = { pattern = "Glide", speed = 3.4, wander = 10, rest = 0.6, bob = 0.6, wiggle = 3 }
local moored: Motion = { pattern = "Hover", speed = 1, wander = 0, rest = 60, bob = 0, wiggle = 0 }

-- Written in Edit mode by the asset installer after validating both model folders.
local expanded = script.Parent:GetAttribute("CoralReef09Ready") == true
local species: { [string]: Species } = {
	SunnyPuff = { name = "SunnyPuff", rarity = "Common", income = 2, model = "SunnyPuff", finished = true, weight = 11.5, scale = 1.3, radius = 2.9, body = { 2.7, 2.4 }, hover = 2.2, motion = puffer },
	Clownfish = { name = "Clownfish", rarity = "Common", income = 4, model = "Clownfish", finished = expanded, weight = 6, scale = 1.3, radius = 2.6, body = { 2.35, 2.6 }, hover = 2.6, motion = reefFish },
	Butterflyfish = { name = "Butterflyfish", rarity = "Uncommon", income = 8, model = "Butterflyfish", finished = expanded, weight = 7.5, scale = 1.3, radius = 2.6, body = { 2.35, 2.6 }, hover = 3, motion = reefFish },
	SeaTurtle = { name = "Sea Turtle", rarity = "Rare", income = 15, model = "SeaTurtle", finished = expanded, weight = 48, scale = 1.3, radius = 3.4, body = { 2.7, 2.3 }, hover = 2.6, motion = glider },
	Stingray = { name = "Stingray", rarity = "Epic", income = 35, model = "Stingray", finished = expanded, weight = 36, scale = 1.3, radius = 3.6, body = { 2.5, 2.7 }, hover = 1.6, motion = glider },
	RoyalPuffer = { name = "Royal Puffer", rarity = "Legendary", income = 75, model = "RoyalPuffer", finished = expanded, weight = 22, scale = 1.3, radius = 3.1, body = { 2.7, 2.35 }, hover = 2.4, motion = puffer },
	CrystalPuffer = { name = "Crystal Puffer", rarity = "Mythical", income = 200, model = "CrystalPuffer", finished = expanded, weight = 30, scale = 1.3, radius = 3.1, body = { 2.7, 2.5 }, hover = 2.6, motion = puffer },
	-- Exotics: ExoticConfig says how big they are and how they swim. `radius` is their mooring on the sand, the same for every
	-- size. Rarity and income are those of the best reef creature until the economy is balanced.
	Tidecrown = { name = "Tidecrown", rarity = "Mythical", income = 200, model = "Tidecrown", finished = true, weight = 5200, scale = 1, radius = 5, body = { 5, 5 }, hover = 4, motion = moored },
	Lunara = { name = "Lunara", rarity = "Mythical", income = 200, model = "Lunara", finished = true, weight = 3400, scale = 1, radius = 5, body = { 5, 5 }, hover = 4, motion = moored },
	Riftfang = { name = "Riftfang", rarity = "Mythical", income = 200, model = "Riftfang", finished = true, weight = 4600, scale = 1, radius = 5, body = { 5, 5 }, hover = 4, motion = moored },
	Veilwing = { name = "Veilwing", rarity = "Mythical", income = 200, model = "Veilwing", finished = true, weight = 3800, scale = 1, radius = 5, body = { 5, 5 }, hover = 4, motion = moored },
}

export type Rarity = { order: number, colour: Color3 }
local rarities: { [string]: Rarity } = {
	Common = { order = 1, colour = Color3.fromRGB(255, 255, 255) },
	Uncommon = { order = 2, colour = Color3.fromRGB(104, 232, 120) },
	Rare = { order = 3, colour = Color3.fromRGB(92, 172, 255) },
	Epic = { order = 4, colour = Color3.fromRGB(196, 118, 255) },
	Legendary = { order = 5, colour = Color3.fromRGB(255, 160, 60) },
	Mythical = { order = 6, colour = Color3.fromRGB(255, 126, 206) },
	Secret = { order = 7, colour = Color3.fromRGB(196, 32, 48) },
	Divine = { order = 8, colour = Color3.fromRGB(255, 236, 170) }, -- white and gold; labels add the gradient
}

return table.freeze({ Species = species, Rarities = rarities })
